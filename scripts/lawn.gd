extends Node3D
## Mökin nurmikko: kasvaa joka päivä ja leikataan ruohonleikkurilla (main.gd: _start_mowing, _mow).
## Pituus tallentuu ruuduittain (CELL m), joten puoliksi leikattu nurmikko jää seuraavaksi päiväksi kesken.
## Kivet arvotaan aamulla nurmikolle. Pitkässä ruohossa ne jäävät korsien alle piiloon.

const B := preload("res://scripts/build.gd")
const T := preload("res://scripts/terrain.gd")
const Moottori := preload("res://scripts/moottori.gd")
const Malli := preload("res://scripts/leikkuri_malli.gd")

const CELL := 0.5
const POHJA_ASKEL := 0.125  # pohjan verkon ruutu: seuraa maaston taitteita, joten maa ei tule pohjan läpi
const POHJA_NOSTO := 0.02  # pohja maaston yllä (m)
const REUNA := 0.25  # uloin kaistale (m) on pihan hiekan päällä (hiekan aukko: vaala.gd _build_mokki_yard, korkeus: mokki.gd HIEKKA_NOSTO)
const REUNA_NOSTO := 0.03
const MAX_LEN := 0.8
const START_LEN := 0.3  # uusi peli: nurmikko kaipaa jo leikkuuta
const GROW := 0.1  # kasvu päivässä (m)
const CUT_LEN := 0.04
const SHORT := 0.1  # tätä lyhyempi lasketaan leikatuksi
const SPACING := 0.1  # ruohotupsujen väli
const HEAD := 1.0  # leikkurin keskipiste pelaajan edessä
const AISA := Vector3(0, 1.02, 0.64)  # työntöaisan keskikohta leikkurin kehyksessä (kädet: on_foot.gd tyonna)
const BLADE_R := 0.5  # terän säde

## Nurmikko omassa kehyksessään: rect on paikallinen (keskipiste origossa), pivot = keskipiste maailmassa ja
## angle = paikallisen x-akselin kulma maailmassa (nurmikko talon suuntaisesti).
var rect: Rect2
var pivot := Vector2.ZERO
var angle := 0.0
var mower_park: Vector3
var lengths := PackedFloat32Array()
var cols := 0
var rows := 0
var mower: Node3D
var _osat := {}  # leikkurin liikkuvat osat (leikkuri_malli.gd rakenna)
var _kahva: Node3D  # aisan kahva: origo keskellä, x kahvan suuntaan
## Nurmikon kivet: {kind: "kivi", pos: Vector2, r: float, node: Node3D}.
var objects: Array = []
## Maan korkeus maailman x/z:ssä: tyhjä = terrain.gd (korkeusmalli poistettu, tasainen 0). Mökin nurmikolla mökin oma maasto.
var height_fn: Callable

var _img: Image
var _tex: ImageTexture
var _dirty := false
var _engine: AudioStreamPlayer3D
var _cough := 0.0


func _ready() -> void:
	cols = ceili(rect.size.x / CELL)
	rows = ceili(rect.size.y / CELL)
	if lengths.size() != cols * rows:
		lengths.resize(cols * rows)
		lengths.fill(START_LEN)
	_img = Image.create(cols, rows, false, Image.FORMAT_R8)
	_tex = ImageTexture.create_from_image(_img)
	_build_ground()
	_build_grass()
	_build_mower()
	park_mower()
	_refresh()


func _gh(x: float, z: float) -> float:
	return height_fn.call(x, z) if height_fn.is_valid() else T.h(x, z)


var _kuorma := 0.0  # leikkurin moottorin kuorma 0..1 (ääni)
var _vaihe := 0.0  # moottorin tärinän vaihe


func _process(delta: float) -> void:
	if _dirty:
		_dirty = false
		_refresh()
	_tarina(delta)
	if _cough > 0.0:
		_cough -= delta
		_engine.pitch_scale = 0.72 + sin(_cough * 40.0) * 0.22
	elif _engine.playing:
		_kuorma = maxf(0.0, _kuorma - delta * 1.6)  # cut() nostaa: terä jarruttaa moottoria pitkässä ruohossa
		Moottori.kuorma(_engine, _kuorma)
		_engine.pitch_scale = move_toward(_engine.pitch_scale, 1.0 - 0.05 * _kuorma, delta)


## Käyvä moottori tärisyttää kuorta, yskivä heiluttaa sitä.
func _tarina(delta: float) -> void:
	var runko: Node3D = _osat.runko
	if not _engine.playing:
		runko.transform = Transform3D.IDENTITY
		return
	_vaihe = fmod(_vaihe + delta * (55.0 if _cough <= 0.0 else 26.0), TAU)
	var v := 0.0009 if _cough <= 0.0 else 0.0035
	runko.position = Vector3(sin(_vaihe) * v * 0.6, absf(sin(_vaihe * 1.0 + 0.7)) * v, 0)
	runko.rotation = Vector3(cos(_vaihe) * v * 1.2, 0, sin(_vaihe) * v * 1.6)


# --- Tila ------------------------------------------------------------------------

## Tallennus: pituudet senttimetreinä tavuina.
func save_state() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(lengths.size())
	for i in lengths.size():
		out[i] = clampi(roundi(lengths[i] * 100.0), 0, 255)
	return out


func load_state(data: PackedByteArray) -> void:
	if data.size() != lengths.size():
		return  # uusi peli tai nurmikon koko muuttui: aloitetaan oletuspituudesta
	for i in data.size():
		lengths[i] = data[i] / 100.0
	_dirty = true


## Uusi päivä: ruoho kasvaa.
func grow() -> void:
	for i in lengths.size():
		lengths[i] = minf(lengths[i] + GROW, MAX_LEN)
	_dirty = true


func avg_len() -> float:
	var s := 0.0
	for l in lengths:
		s += l
	return s / maxf(1.0, lengths.size())


## Leikatun osuus nurmikosta (0–1).
func cut_ratio() -> float:
	var n := 0
	for l in lengths:
		if l <= SHORT:
			n += 1
	return float(n) / maxf(1.0, lengths.size())


## Maailman x/z -> nurmikon paikallinen kehys ja takaisin.
func to_lawn(p: Vector2) -> Vector2:
	return (p - pivot).rotated(-angle)


func to_world(p: Vector2) -> Vector2:
	return p.rotated(angle) + pivot


func has_point(p: Vector3, margin := 0.0) -> bool:
	return rect.grow(margin).has_point(to_lawn(Vector2(p.x, p.z)))


func _refresh() -> void:
	for j in rows:
		for i in cols:
			_img.set_pixel(i, j, Color(lengths[j * cols + i] / MAX_LEN, 0, 0))
	_tex.update(_img)


# --- Leikkuu ---------------------------------------------------------------------

## Leikkaa ruudut, joiden keskipiste on säteellä r pisteestä p. Palauttaa, kuinka paljon ruohoa lähti (m).
func cut(pw: Vector2, r: float) -> float:
	var p := to_lawn(pw)
	var removed := 0.0
	var lo := ((p - Vector2(r, r) - rect.position) / CELL).floor()
	var hi := ((p + Vector2(r, r) - rect.position) / CELL).ceil()
	for j in range(maxi(0, int(lo.y)), mini(rows, int(hi.y))):
		for i in range(maxi(0, int(lo.x)), mini(cols, int(hi.x))):
			var c := rect.position + (Vector2(i, j) + Vector2(0.5, 0.5)) * CELL
			var k := j * cols + i
			if c.distance_to(p) < r and lengths[k] > CUT_LEN:
				removed += lengths[k] - CUT_LEN
				lengths[k] = CUT_LEN
	if removed > 0.0:
		_dirty = true
		_kuorma = minf(1.0, _kuorma + 0.35)
	return removed


## Leikkurin terän kohta (maailman x/z), kun sitä työnnetään.
func head_pos() -> Vector2:
	return Vector2(mower.global_position.x, mower.global_position.z)


## Osuuko terä kiveen? Palauttaa osuman tai tyhjän.
func hit_test(p: Vector2) -> Dictionary:
	for o in objects:
		if o.pos.distance_to(p) < BLADE_R + o.r:
			return o
	return {}


func remove_object(o: Dictionary) -> void:
	o.node.queue_free()
	objects.erase(o)


## Aamulla kivet uusiin paikkoihin. Pitkä ruoho kätkee kiviä.
func spawn_objects() -> void:
	for o in objects:
		o.node.queue_free()
	objects.clear()
	var avg := avg_len()
	var want: Array[String] = []
	for i in 2 + int(avg / 0.2):
		want.append("kivi")
	var inner := rect.grow(-0.6)
	var park := Vector2(mower_park.x, mower_park.z)
	for kind in want:
		for attempt in 30:
			var p := to_world(inner.position + Vector2(randf() * inner.size.x, randf() * inner.size.y))
			if p.distance_to(park) < 2.5 or objects.any(func(o: Dictionary) -> bool: return o.pos.distance_to(p) < 1.4):
				continue
			var node := _rock()
			node.position = Vector3(p.x, _gh(p.x, p.y), p.y)
			node.rotation.y = randf() * TAU
			add_child(node)
			objects.append({"kind": kind, "pos": p, "r": 0.18, "node": node})
			break


# --- Leikkuri --------------------------------------------------------------------

func park_mower() -> void:
	_maahan(mower_park, Vector3.FORWARD)
	Malli.aisa(_osat, AISA, Vector3.RIGHT)
	set_running(false)


## Leikkuri pelaajan edessä: kahva käsissä, terä HEAD metrin päässä. Leikkuri kallistuu maaston mukaan, mutta kahva pysyy samassa
## kohdassa pelaajaan nähden: rinteessä se ei karkaa käsien alta eikä nouse rinnalle (V-635).
func push_mower(walker: Node3D) -> void:
	var fwd := -walker.global_transform.basis.z
	fwd.y = 0.0
	var p := walker.global_position + fwd.normalized() * HEAD
	var matka := (p - mower.global_position).dot(fwd.normalized())
	if absf(matka) < 1.0:  # siirto toiseen paikkaan ei pyöritä pyöriä
		Malli.vierita(_osat, matka)
	fwd = fwd.normalized()
	_maahan(p, fwd)
	if walker.has_method("tyonna"):
		var kahva := Transform3D(Basis.looking_at(fwd, Vector3.UP), walker.global_position + fwd * (HEAD - AISA.z) + Vector3(0, AISA.y, 0))
		var inv := mower.global_transform.affine_inverse()
		Malli.aisa(_osat, inv * kahva.origin, inv.basis * kahva.basis.x)
		walker.tyonna(kahva)


## Leikkuri nurmen pinnalle kohtaan p, keula suuntaan fwd (vaakasuora) ja kallistus maaston mukaan.
func _maahan(p: Vector3, fwd: Vector3) -> void:
	mower.global_position = Vector3(p.x, _gh(p.x, p.z) + POHJA_NOSTO, p.z)
	var ylos := Vector3(-(_gh(p.x + 0.3, p.z) - _gh(p.x - 0.3, p.z)), 0.6, -(_gh(p.x, p.z + 0.3) - _gh(p.x, p.z - 0.3))).normalized()
	var x := fwd.cross(ylos).normalized()
	mower.global_basis = Basis(x, ylos, x.cross(ylos))


func set_running(on: bool) -> void:
	if on and not _engine.playing:
		_engine.play()
		_engine.pitch_scale = 0.55  # käynnistyy ja nousee kierroksille
	elif not on:
		_engine.stop()
		_cough = 0.0


## Kivi terään: moottori yskii hetken.
func cough() -> void:
	_cough = 1.2


func _build_mower() -> void:
	mower = Node3D.new()
	add_child(mower)
	_osat = Malli.rakenna(mower)
	_kahva = _osat.kahva
	_engine = Moottori.silmukka(mower, "leikkuri", -6.0)
	_engine.stop()


## Pohjan korkeus maaston yllä (p maailmassa): keskellä lähellä maata, reunakaistaleella hiekan päällä.
func _nosto(p: Vector2) -> float:
	var q := (to_lawn(p) - rect.get_center()).abs() - rect.size / 2.0
	return lerpf(REUNA_NOSTO, POHJA_NOSTO, smoothstep(REUNA, REUNA + POHJA_ASKEL * 2.0, -maxf(q.x, q.y)))


## Nurmikon pohja maaston myötäisenä ruudukkona: sävy kertoo, mistä on jo leikattu.
func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := cols * roundi(CELL / POHJA_ASKEL)
	var nz := rows * roundi(CELL / POHJA_ASKEL)
	st.set_normal(Vector3.UP)
	for j in nz + 1:
		for i in nx + 1:
			var p := to_world(rect.position + Vector2(i, j) * POHJA_ASKEL)
			st.add_vertex(Vector3(p.x, _gh(p.x, p.y) + _nosto(p), p.y))
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			for q: int in [k, k + 1, k + nx + 2, k, k + nx + 2, k + nx + 1]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.maa_mat("res://shaders/lawn_ground.gdshader", {
		"origin": rect.position, "size": rect.size, "pivot": pivot, "angle": angle, "cut": _tex, "max_len": MAX_LEN})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_grass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tupsu: yhdeksän kapeaa kortta eri suuntiin ja eri pitkinä, ulommat kaatuvat enemmän.
	for k in 9:
		var a := 2.4 * k
		var dir := Vector3(cos(a), 0, sin(a))
		var ulos := sqrt((k + 0.5) / 9.0)
		var off := Vector3(cos(a * 1.7 + 0.6), 0, sin(a * 1.7 + 0.6)) * 0.065 * ulos
		var lean := Vector3(-dir.z, 0, dir.x) * (0.03 + 0.09 * ulos)
		var tall := 1.0 - 0.45 * fposmod(k * 0.618, 1.0)
		st.add_vertex(off - dir * 0.0045)
		st.add_vertex(off + dir * 0.0045)
		st.add_vertex(off + lean * tall + Vector3.UP * tall)
	var gx := ceili(rect.size.x / SPACING)
	var gz := ceili(rect.size.y / SPACING)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = gx * gz
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = B.maa_mat("res://shaders/lawn.gdshader", {
		"origin": rect.position, "size": rect.size, "pivot": pivot, "angle": angle, "cols": gx, "spacing": SPACING,
		"cut": _tex, "max_len": MAX_LEN,
	})
	if height_fn.is_valid():
		_own_heights(mmi.material_override)
	else:
		var m: ShaderMaterial = mmi.material_override
		m.set_shader_parameter("terrain_h", T.texture())
		m.set_shader_parameter("terrain_origin", T.origin)
		m.set_shader_parameter("terrain_cells", Vector2(T.nx, T.nz))
		m.set_shader_parameter("terrain_cell", T.CELL)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var y := _gh(pivot.x, pivot.y)
	var rad := rect.size.length() / 2.0
	mmi.custom_aabb = AABB(Vector3(pivot.x - rad, y - 20.0, pivot.y - rad), Vector3(rad * 2.0, 40.0, rad * 2.0))
	add_child(mmi)


## Oma korkeuskartta korsien juurille (height_fn), 0,25 m ruudukko nurmikon ympäriltä.
func _own_heights(m: ShaderMaterial) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for c in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var w := to_world(c)
		lo = lo.min(w)
		hi = hi.max(w)
	var cell := 0.25
	lo -= Vector2.ONE * cell * 2.0
	var n := Vector2i(ceili((hi.x - lo.x) / cell) + 4, ceili((hi.y - lo.y) / cell) + 4)
	var img := Image.create(n.x, n.y, false, Image.FORMAT_RF)
	for j in n.y:
		for i in n.x:
			var p := lo + Vector2(i, j) * cell
			img.set_pixel(i, j, Color(_gh(p.x, p.y) + _nosto(p) - 0.005, 0, 0))
	m.set_shader_parameter("terrain_h", ImageTexture.create_from_image(img))
	m.set_shader_parameter("terrain_origin", lo)
	m.set_shader_parameter("terrain_cells", Vector2(n))
	m.set_shader_parameter("terrain_cell", cell)


func _rock() -> Node3D:
	var n := Node3D.new()
	var r := randf_range(0.13, 0.2)
	var h := randf_range(0.36, 0.5)
	var s := B.mesh(n, B.kivi_mesh(randi() % 40, r), Vector3(0, r * 0.35, 0), Color.WHITE)
	s.material_override = B.shader_mat("res://shaders/kallio.gdshader", {"savy": Color(h, h * 0.98, h * 0.94), "sammal": randf_range(0.0, 0.3)})
	s.rotation.y = randf() * TAU
	s.scale = Vector3(randf_range(1.0, 1.4), 0.6, randf_range(0.9, 1.2))
	return n
