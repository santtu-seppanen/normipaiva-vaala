extends MeshInstance3D
## Riisuttu bikinien yläosa rekvisiittana (kaarmetanssi.gd, docs/tupsut.md): kaksi kuperaa kolmiokuppia, keskinauha,
## niska- ja selkänauhat. Tanssija pitää sitä oikeassa kädessä (riippuu heilurina kädestä), pyörittää pään yllä ja heittää
## lavan reunalle yleisöä kohti; se lentää heittoliikkeen kaarta, putoaa lattialle lappeelleen ja jää siihen, kunnes
## esitys alkaa alusta (hide_prop). Kabinetissa (kabinetti_show.gd) se lentää istujan päähän (release land_y) ja jää
## sinne kiinni (pin: kutsuja siirtää solmun pään luuhun). Solmu on tanssijan vanhemman lapsi (ei tanssijan: jää paikalleen); kaikki
## koordinaatit vanhemman avaruudessa, joten kaukana origosta (Titty Twister -24000, 24000) ei tule float32-kohinaa.
## Paikallinen kehys: +Y kohti niskanauhoja, +Z kuppien kupera etupuoli, X sivulle. Väri kuin tanssijan bikineissä.

const COLOR := Color(0.05, 0.03, 0.05)
const CUP_X := 0.072  # kupin keskikohta sivulle
const CUP_W := 0.12  # kupin kolmion kanta
const CUP_H := 0.12  # kupin kolmion korkeus
const DOME := 0.03  # kupin kuperuus
const STRING_R := 0.0022
const HANG := 0.13  # m kädestä kappaleen keskelle pidettäessä
const G := 9.8

enum { HIDDEN, HELD, FLYING, LANDED, PINNED }

var state := HIDDEN
var hand := Vector3.ZERO  # pitävän käden paikka vanhemman avaruudessa (kaarmetanssi.gd päivittää)
var floor_y := 0.0
var _p := Vector3.ZERO  # keskikohta (heiluri)
var _pp := Vector3.ZERO
var _v := Vector3.ZERO
var _spin := Vector3.ZERO
var _t := 0.0
var _land := Vector3.ZERO
var _land_t := 0.0
var _rest_basis := Basis()


func setup(parent: Node3D) -> void:
	name = "BikiniRekvisiitta"
	parent.add_child(self)
	mesh = _build()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.22
	mat.metallic_specular = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	set_meta("pehmea", true)  # kangasta: ei läpimenotarkistukseen (Asento.solids)
	visible = false


## Otetaan käteen: paikka hand (vanhemman avaruudessa), riippuu käden alla.
func grab(at: Vector3) -> void:
	hand = at
	_p = at + Vector3.DOWN * HANG
	_pp = _p
	_t = 0.0
	state = HELD
	visible = true
	_orient_hanging()


## Irrotus heittoon: lentää paraabelia niin, että osuu kohtaan target ajassa fly_t. land_y = laskeutumiskorkeus
## (NAN: lattia floor_y; kabinetissa istujan pää).
func release(target: Vector3, fly_t: float, land_y := NAN) -> void:
	_land = Vector3(target.x, floor_y + 0.004 if is_nan(land_y) else land_y, target.z)
	var p0 := _p
	_v = (_land - p0 - 0.5 * Vector3(0, -G, 0) * fly_t * fly_t) / fly_t
	_spin = Vector3(randf_range(-4.0, 4.0), randf_range(6.0, 10.0), randf_range(-3.0, 3.0))
	state = FLYING
	_t = 0.0


func hide_prop() -> void:
	state = HIDDEN
	visible = false


## Kiinni muualla (kabinetti_show.gd: istujan päässä, kupera puoli ylös): ei omaa liikettä; vanhempi ja paikka
## kutsujalta. Nauhat roikkuvat (paikallinen -Z = alas): niskanauhat takaraivolle, selkänauhat korvien viereen.
func pin() -> void:
	state = PINNED
	visible = true
	mesh = _build(true)


## Lennon kulunut aika (s).
func flight_time() -> float:
	return _t if state == FLYING else 0.0


func landed() -> bool:
	return state == LANDED


func _process(delta: float) -> void:
	if state == HIDDEN or state == PINNED:
		return
	# Koko ruudun aika tasaisina osa-askelina (enintään 1/60 s): hitaalla koneella lento ei hidastu tanssin kelloon nähden.
	var n := clampi(ceili(delta * 60.0), 1, 30)
	for i in n:
		if state == HIDDEN or state == PINNED:
			return
		_step(delta / float(n))


func _step(dt: float) -> void:
	_t += dt
	match state:
		HELD:
			# Heiluri käden alla (verlet, vaimennus): kappale riippuu nauhoistaan ja lentää pyöritettäessä ulos.
			var v := (_p - _pp) * 0.985
			_pp = _p
			_p += v + Vector3(0, -G, 0) * dt * dt
			var d := _p - hand
			if d.length() > 0.0001:
				_p = hand + d.normalized() * HANG
			_orient_hanging()
		FLYING:
			_v += Vector3(0, -G, 0) * dt
			var np := _p + _v * dt
			basis = Basis.from_euler(_spin * dt) * basis
			basis = basis.orthonormalized()
			if np.y <= floor_y + 0.004 or _v.y < 0.0 and np.y <= _land.y:
				np.y = _land.y
				state = LANDED
				_land = np
				_land_t = 0.0
				# Lappeelleen: kupera puoli ylös, kierto pystyakselin ympäri säilyy.
				var yaw := atan2(basis.y.x, basis.y.z)
				_rest_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
			_p = np
			position = _p
		LANDED:
			_land_t += dt
			var k := clampf(_land_t / 0.18, 0.0, 1.0)
			basis = basis.slerp(_rest_basis, k).orthonormalized()
			position = _land


func _orient_hanging() -> void:
	var y := (hand - _p).normalized()
	var z := (_p - _pp)
	z = z - y * z.dot(y)
	if z.length() < 1e-5:
		z = basis.z - y * basis.z.dot(y)
	if z.length() < 1e-5:
		z = Vector3.FORWARD
	z = z.normalized()
	var x := y.cross(z).normalized()
	basis = Basis(x, y, x.cross(y)).orthonormalized()
	position = _p


## Kupit (kupera kolmio), keskinauha sekä niska- ja selkänauhat putkina XY-tasossa. roikkuu: nauhat taipuvat -Z:aan
## (pin: kupera puoli ylös, joten -Z on alas).
func _build(roikkuu := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(COLOR)
	for side: float in [-1.0, 1.0]:
		var cx := CUP_X * side
		# Kolmion kärjet: kärki ylhäällä hieman sisäänpäin, kanta alhaalla.
		var A := Vector3(cx - side * 0.012, CUP_H * 0.55, 0.0)
		var Bv := Vector3(cx - CUP_W * 0.5, -CUP_H * 0.45, 0.0)
		var C := Vector3(cx + CUP_W * 0.5, -CUP_H * 0.45, 0.0)
		var n := 7
		var pts := {}
		for i in n + 1:
			for j in n + 1 - i:
				var l1 := float(i) / n
				var l2 := float(j) / n
				var l0 := 1.0 - l1 - l2
				var q := A * l0 + Bv * l1 + C * l2
				q.z = DOME * pow(clampf(27.0 * l0 * l1 * l2, 0.0, 1.0), 0.5)
				pts[Vector2i(i, j)] = q
		for i in n:
			for j in n - i:
				var tri := [[Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i, j + 1)]]
				if i + j + 1 < n:
					tri.append([Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)])
				for t: Array in tri:
					var a: Vector3 = pts[t[0]]
					var b: Vector3 = pts[t[1]]
					var c: Vector3 = pts[t[2]]
					_tri(st, a, b, c)  # yksi pinta, materiaali kaksipuolinen (taustapuolen normaali kääntyy)
		# Nauhat: niskanauha kärjestä ylös ja kaartuen sivulle, selkänauha ulkokulmasta sivulle ja alas.
		var outer := C if side > 0.0 else Bv
		if roikkuu:
			_tube(st, [A, A + Vector3(side * 0.015, 0.04, 0.0), A + Vector3(side * 0.03, 0.08, -0.03), A + Vector3(side * 0.04, 0.105, -0.09),
				A + Vector3(side * 0.045, 0.11, -0.16)])
			_tube(st, [outer, outer + Vector3(side * 0.03, 0.0, -0.008), outer + Vector3(side * 0.05, 0.008, -0.05),
				outer + Vector3(side * 0.056, 0.016, -0.12), outer + Vector3(side * 0.056, 0.02, -0.19)])
		else:
			_tube(st, [A, A + Vector3(side * 0.02, 0.07, 0.0), A + Vector3(side * 0.07, 0.15, 0.0), A + Vector3(side * 0.13, 0.19, 0.0)])
			_tube(st, [outer, outer + Vector3(side * 0.08, 0.005, 0.0), outer + Vector3(side * 0.17, -0.02, 0.0), outer + Vector3(side * 0.24, -0.07, 0.0)])
	# Keskinauha kuppien välissä.
	var il := Vector3(-CUP_X + CUP_W * 0.5, -CUP_H * 0.45, 0.0)
	var ir := Vector3(CUP_X - CUP_W * 0.5, -CUP_H * 0.45, 0.0)
	_tube(st, [il, (il + ir) * 0.5 + Vector3(0, 0.008, 0.004), ir])
	st.generate_normals()
	return st.commit()


func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godotin etupinta on myötäpäivään katsojasta: ristitulo osoittaa katsojasta poispäin (+Z-puoli on etu).
	if (b - a).cross(c - a).z > 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


func _tube(st: SurfaceTool, pts: Array) -> void:
	var sides := 5
	var rings := []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := d.cross(Vector3.BACK)
		if u.length() < 0.1:
			u = d.cross(Vector3.UP)
		u = u.normalized()
		var v := d.cross(u)
		var ring := []
		for k in sides:
			var a := TAU * float(k) / float(sides)
			ring.append(p + (u * cos(a) + v * sin(a)) * STRING_R)
		rings.append(ring)
	for i in rings.size() - 1:
		for k in sides:
			var a: Vector3 = rings[i][k]
			var b: Vector3 = rings[i][(k + 1) % sides]
			var c: Vector3 = rings[i + 1][k]
			var d: Vector3 = rings[i + 1][(k + 1) % sides]
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(b)
			st.add_vertex(c)
			st.add_vertex(d)
