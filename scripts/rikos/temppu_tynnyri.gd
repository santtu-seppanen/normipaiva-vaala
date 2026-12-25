extends RefCounted
## T7 Tynnyrissä alas mäkeä (#110): VHS-temppu Neittävällä. Paikka on Nuojuankoskentien ja Pikku-Salmisen välinen rinne
## (mokki.gd TYNNYRIMAKI, MML:n korkeusmalli): harjalta maaliin n. 6,6 m pudotusta 23 m:n matkalla, maalin takana
## rantapenkka ja järvi. Pelaaja makaa selällään ukin tervatynnyrissä (pää ja hattu näkyvät suusta, sääret toisesta
## päästä), tynnyri vierii rinnettä alas akselinsa ympäri, kannot ja kivet väistetään ohjaamalla (vasen/oikea) ja
## seipäiden väliin pysähdytään kantapäillä jarruttaen (Väli pohjassa, rinne jatkuu maalissa); kengänpohjia riittää vain yhteen kunnon
## jarrutukseen. Osuma kantoon tai kiveen, linjalta metsään tai järveen = otto pieleen. Salmisen Sepi (keksitty hahmo)
## kuvaa maalin alapuolelta pelaajan kameralla.
## temput.gd kutsuu: tick (Neittävän kartalla), hello/options/choose (puhuja "sepi"), alku, otto_tick, ui_draw,
## pelaaja_takaisin, toisto_tick ja testi (--scene=temput_tynnyri).
## Linjan kehys (kartan kehys = Neittävän vaala.gd-solmun paikallinen): s = matka harjalta alas (m), x = sivuun,
## + = kuvassa oikealle, kun katsotaan alhaalta ylös (Sepin suunta). Tynnyrin pää (suu) on +x-puolella.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Mokki := preload("res://scripts/mokki.gd")

const LEVEYS := 3.2  # linjan puolileveys: sen yli tynnyri karkaa metsään
const S_ALKU := 1.0
const VYOHYKE := Vector2(22.6, 27.8)  # pysähtymisalue seipäiden välissä (rinne jatkuu: jarru pidetään pohjassa)
const SEPI_AT := Vector2(4.4, 29.6)  # kuvaaja (x, s): maalin alapuolella linjan oikealla puolella
# Tynnyri: iso tervatynnyri, molemmat pohjat pois (sääret tulevat toisesta päästä ulos).
const TL := 0.86  # pituus
const TR_PAA := 0.365  # ulkosäde päissä
const TR_KESKI := 0.42  # ulkosäde keskellä (maata vasten)
const TW := 0.028  # kimmen paksuus
# Vieriminen: laskettu liike linjan kehyksessä, ei fysiikkamoottoria.
const G_RINNE := 4.9  # ontto sylinteri: a = g sin(th) / 2
const VASTUS := 0.22  # 1/s
const JARRU := 6.0  # m/s2 kantapäät maassa
const KENKA := 2.2  # s: kengänpohjien kesto
const OHJAUS := 2.2  # m/s sivuun täydellä ohjauksella
const LAHTO_V := 1.2  # m/s: heilautus liikkeelle harjalta
const OSUMA_PAA := 0.7  # tynnyrin keskeltä pään puolelle (+x): tynnyrin puolikas ja pää
const OSUMA_JALAT := 0.6  # jalkojen puolelle (-x): sääret menevät kannon yli
## Esteet [x, s, säde, laji]: kannot ja kivet hakatulla kaistalla. Suoraan laskeva tynnyri osuu ensimmäiseen kantoon.
const ESTEET := [[-0.4, 6.0, 0.28, "kanto"], [1.9, 10.5, 0.4, "kivi"], [-1.3, 14.5, 0.26, "kanto"], [2.5, 14.5, 0.28, "kanto"],
	[0.8, 19.0, 0.45, "kivi"]]
const SEPI_LOOK := {"kuka": "sepi", "shirt": Color(0.5, 0.16, 0.13), "pants": Color(0.24, 0.27, 0.2), "shoes": Color(0.1, 0.16, 0.1), "shoe": "saapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.42, 0.38, 0.32), "beard": true, "height": 1.72, "belly": 0.35}
const ASKEL1 := "Sepi: \"Tämä pittää viiä Vaalaan. Zabukin ovella on Hannu-Matti, se kopioi nauhoja videokerholle.\""

var t: Object  # temput.gd
var _s := {}  # paikan solmut: root, vl, sepi, tynnyri, vesi_y


func _d() -> Vector3:
	var v: Vector2 = Mokki.TYNNYRIMAKI[1]
	return Vector3(v.x, 0, v.y)


func _oik() -> Vector3:
	var v: Vector2 = Mokki.TYNNYRIMAKI[1]
	return Vector3(v.y, 0, -v.x)


func _xz(x: float, s: float) -> Vector2:
	var v: Vector2 = Mokki.TYNNYRIMAKI[1]
	return (Mokki.TYNNYRIMAKI[0] as Vector2) + v * s + Vector2(v.y, -v.x) * x


func _maa(x: float, s: float) -> float:
	var q := _xz(x, s)
	return (_s.vl as Node3D).h(q.x, q.y)


## Linjan piste kartan kehyksessä maan pinnalla (+ up).
func _p(x: float, s: float, up := 0.0) -> Vector3:
	var q := _xz(x, s)
	return Vector3(q.x, (_s.vl as Node3D).h(q.x, q.y) + up, q.y)


func _normaali(x: float, s: float) -> Vector3:
	var e := 0.6
	var hx := (_maa(x + e, s) - _maa(x - e, s)) / (2.0 * e)
	var hs := (_maa(x, s + e) - _maa(x, s - e)) / (2.0 * e)
	return (Vector3.UP - _oik() * hx - _d() * hs).normalized()


func _vedessa(x: float, s: float) -> bool:
	return _maa(x, s) < float(_s.vesi_y) - 0.2


# --- Paikka ---------------------------------------------------------------------------------------------------------------

static func _sade(y: float) -> float:
	var u := clampf(2.0 * y / TL, -1.0, 1.0)
	return TR_PAA + (TR_KESKI - TR_PAA) * (1.0 - u * u)


## Nelikulmio pintaan, jonka etupuoli osoittaa suuntaan ulos (kiertosuunta valitaan normaalin mukaan).
static func _nelio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ulos: Vector3, col: Color) -> void:
	var fn := (b - a).cross(c - a)
	var n := fn.normalized() if fn.dot(ulos) > 0.0 else -fn.normalized()
	var k: Array = [a, c, b, a, d, c] if fn.dot(ulos) > 0.0 else [a, b, c, a, c, d]
	for v: Vector3 in k:
		st.set_color(col)
		st.set_normal(n)
		st.add_vertex(v)


static func _rp(r: float, y: float, a: float) -> Vector3:
	return Vector3(r * cos(a), y, r * sin(a))


## Tervatynnyri: 16 pullistuvaa kimpeä tummine saumoineen (yksi uusittu vaalea kimpi: pyöriminen näkyy), sisäpinta,
## päiden reunat, neljä rautavannetta ja tappi kyljessä. Umpinainen kuori (ulko- ja sisäpinta + reunat), akseli = Y.
func _tynnyri(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Tervatynnyri"
	parent.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puu := [Color(0.42, 0.27, 0.14), Color(0.35, 0.21, 0.1), Color(0.47, 0.31, 0.17), Color(0.39, 0.24, 0.12)]
	var sauma := Color(0.1, 0.07, 0.04)
	var kaaret: Array = []
	var ns := 16
	for k in ns:
		var a0 := TAU * k / ns
		var a1 := TAU * (k + 1) / ns
		var col: Color = puu[(k * 7 + 3) % 4]
		if k == 5:
			col = Color(0.74, 0.62, 0.4)
		kaaret.append([a0, a0 + 0.03, sauma])
		kaaret.append([a0 + 0.03, a1, col])
	var ny := 8
	for i in ny:
		var y0 := -TL / 2.0 + TL * i / ny
		var y1 := -TL / 2.0 + TL * (i + 1) / ny
		for kr: Array in kaaret:
			var a0: float = kr[0]
			var a1: float = kr[1]
			var col: Color = kr[2]
			var ulos := _rp(1.0, 0.0, (a0 + a1) / 2.0)
			_nelio(st, _rp(_sade(y0), y0, a0), _rp(_sade(y1), y1, a0), _rp(_sade(y1), y1, a1), _rp(_sade(y0), y0, a1), ulos, col)
			_nelio(st, _rp(_sade(y0) - TW, y0, a0), _rp(_sade(y1) - TW, y1, a0), _rp(_sade(y1) - TW, y1, a1), _rp(_sade(y0) - TW, y0, a1),
				-ulos, col.darkened(0.5))
	for ys: float in [-1.0, 1.0]:
		var y := ys * TL / 2.0
		for kr: Array in kaaret:
			_nelio(st, _rp(TR_PAA, y, kr[0]), _rp(TR_PAA - TW, y, kr[0]), _rp(TR_PAA - TW, y, kr[1]), _rp(TR_PAA, y, kr[1]),
				Vector3(0, ys, 0), (kr[2] as Color).lightened(0.12))
	# Vanteet: litteä rautanauha kimpien päällä (oma suljettu kuorensa).
	var rauta := Color(0.17, 0.16, 0.16)
	for hy: float in [-0.44 * TL, -0.2 * TL, 0.2 * TL, 0.44 * TL]:
		var ya := hy - 0.024
		var yb := hy + 0.024
		for k in 32:
			var a0 := TAU * k / 32
			var a1 := TAU * (k + 1) / 32
			var ulos := _rp(1.0, 0.0, (a0 + a1) / 2.0)
			var ru0 := _sade(ya) + 0.014  # sisäpinta 2 mm kimpien ulkopinnan päällä (ei päällekkäisiä pintoja)
			var ru1 := _sade(yb) + 0.014
			_nelio(st, _rp(ru0, ya, a0), _rp(ru1, yb, a0), _rp(ru1, yb, a1), _rp(ru0, ya, a1), ulos, rauta.lightened(0.08 if k % 2 == 0 else 0.0))
			_nelio(st, _rp(ru0 - 0.012, ya, a0), _rp(ru1 - 0.012, yb, a0), _rp(ru1 - 0.012, yb, a1), _rp(ru0 - 0.012, ya, a1), -ulos, rauta)
			_nelio(st, _rp(ru0, ya, a0), _rp(ru0 - 0.012, ya, a0), _rp(ru0 - 0.012, ya, a1), _rp(ru0, ya, a1), Vector3.DOWN, rauta)
			_nelio(st, _rp(ru1, yb, a0), _rp(ru1 - 0.012, yb, a0), _rp(ru1 - 0.012, yb, a1), _rp(ru1, yb, a1), Vector3.UP, rauta)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.85
	mi.material_override = m
	n.add_child(mi)
	# Tappi (tulppa) keskellä kylkeä: akseli säteen suuntaan.
	B.mesh(n, B.cyl(0.026, 0.034, 0.05, 8), _rp(TR_KESKI + 0.012, 0.0, TAU * 5.5 / 16.0 + PI), Color(0.8, 0.7, 0.5),
		Vector3(0, -rad_to_deg(TAU * 5.5 / 16.0 + PI), -90))
	return n


func _kanto(parent: Node3D, r: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var kaarna := Color(0.27, 0.2, 0.14)
	B.mesh(n, B.cyl(r * 0.9, r * 1.1, 0.4, 12), Vector3(0, 0.16, 0), kaarna)
	B.mesh(n, B.cyl(r * 0.84, r * 0.84, 0.012, 12), Vector3(0, 0.362, 0), Color(0.84, 0.7, 0.44))  # tuore sahauspinta
	B.mesh(n, B.cyl(r * 0.55, r * 0.55, 0.013, 10), Vector3(0.02, 0.363, 0.01), Color(0.76, 0.6, 0.35))  # vuosirenkaat
	B.mesh(n, B.cyl(r * 0.22, r * 0.22, 0.014, 8), Vector3(0.03, 0.364, 0.015), Color(0.6, 0.42, 0.24))  # sydänpuu
	for i in 4:
		var a := TAU * i / 4.0 + 0.5
		B.mesh(n, B.boxm(Vector3(r * 0.9, 0.12, 0.1)), Vector3(cos(a) * r * 1.05, 0.03, sin(a) * r * 1.05), kaarna.darkened(0.1),
			Vector3(0, -rad_to_deg(a), -22))  # juurenniska
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 0.4
	cs.shape = sh
	cs.position = Vector3(0, 0.17, 0)
	body.add_child(cs)
	n.add_child(body)
	return n


func _kivi(parent: Node3D, r: float) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var harmaa := Color(0.5, 0.5, 0.48)
	var a := B.mesh(n, B.sphere(r, 10), Vector3(0, r * 0.3, 0), harmaa)
	a.scale = Vector3(1.0, 0.7, 0.85)
	var b := B.mesh(n, B.sphere(r * 0.62, 8), Vector3(r * 0.45, r * 0.22, r * 0.3), harmaa.darkened(0.12))
	b.scale = Vector3(1.0, 0.75, 1.1)
	var c := B.mesh(n, B.sphere(r * 0.45, 8), Vector3(-r * 0.2, r * 0.62, -r * 0.1), Color(0.42, 0.5, 0.33))  # sammal
	c.scale = Vector3(1.2, 0.3, 1.0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r * 0.85
	cs.shape = sh
	cs.position = Vector3(0, r * 0.2, 0)
	body.add_child(cs)
	n.add_child(body)
	return n


## Solmu linjan pisteeseen, suunta linjan mukaan (paikallinen +Z alas rinnettä, +X kuvassa oikealle).
func _linjalle(n: Node3D, x: float, s: float, up := 0.0, yaw := 0.0) -> void:
	n.transform = Transform3D(Basis(_oik(), Vector3.UP, _d()) * Basis(Vector3.UP, yaw), _p(x, s, up))


func _rakenna(vl: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Tynnyrimaki"
	vl.add_child(root)
	_s = {"root": root, "vl": vl}
	var qv := _xz(0.0, float(Mokki.TYNNYRIMAKI[2]) - 2.0)
	_s["vesi_y"] = float(vl.lake_level_at(qv.x, qv.y))
	var ranta := float(Mokki.TYNNYRIMAKI[2])
	for si in range(int(VYOHYKE.y), int(ranta)):
		if _vedessa(0.0, si):
			ranta = si
			break
	_s["ranta"] = ranta
	for e: Array in ESTEET:
		var n: Node3D = _kanto(root, e[2]) if e[3] == "kanto" else _kivi(root, e[2])
		_linjalle(n, e[0], e[1], 0.0, float(e[0]) * 1.7)
	# Pysähtymisalue: sahanpuruviiva alueen molemmin päin ja seipäät, joissa punainen merkkinauha.
	for sv: float in [VYOHYKE.x, VYOHYKE.y]:
		for i in 8:
			var x := -LEVEYS - 0.4 + (i + 0.5) * (2.0 * LEVEYS + 0.8) / 8.0
			var pala := Node3D.new()
			root.add_child(pala)
			_linjalle(pala, x, sv, 0.02)
			var nn := _normaali(x, sv)
			pala.basis = Basis(_oik(), nn, _oik().cross(nn)).orthonormalized()
			B.mesh(pala, B.boxm(Vector3((2.0 * LEVEYS + 0.8) / 8.0 + 0.04, 0.016, 0.2)), Vector3.ZERO, Color(0.9, 0.8, 0.52))
		for sx: float in [-1.0, 1.0]:
			var seivas := Node3D.new()
			root.add_child(seivas)
			_linjalle(seivas, sx * (LEVEYS + 0.55), sv)
			B.mesh(seivas, B.cyl(0.02, 0.028, 1.45, 8), Vector3(0, 0.7, 0), Color(0.62, 0.5, 0.33))
			B.mesh(seivas, B.boxm(Vector3(0.012, 0.16, 0.3)), Vector3(0, 1.32, 0.16), Color(0.85, 0.1, 0.08))
			B.mesh(seivas, B.boxm(Vector3(0.016, 0.05, 0.302)), Vector3(0, 1.32, 0.16), Color(0.95, 0.95, 0.92))
	_s["tynnyri"] = _tynnyri(root)
	_tynnyri_lepoon()
	var sp := _p(SEPI_AT.x, SEPI_AT.y, 0.05)
	var sepi: Node3D = t._kuvaaja(root, SEPI_LOOK, vl.to_global(sp), vl.global_basis * -_d())
	sepi.name = "Sepi"
	_s["sepi"] = sepi
	if B.diag():
		print("TYNNYRI paikka: harja %s, pudotus maaliin %.1f m (s %.0f), järven pinta %.2f, Sepi %s" % [_p(0, 0).round(),
			_maa(0, 0) - _maa(0, VYOHYKE.x), VYOHYKE.x, float(_s.vesi_y), sp.round()])


## Tynnyrin ja makaajan kehykset linjan pisteessä: [tynnyrin Transform3D, makaajan kehys (ilman omaa siirtoa)] kartan
## kehyksessä. Tynnyrin akseli (paikallinen Y, suu +Y) on sivuttain (+x, käännetty yaw rinteen normaalin ympäri),
## pyöriminen spin akselin ympäri. Makaaja: pää (+Y) suulle, kasvot (-Z) rinteen normaalin suuntaan (selällään).
func _kehys(x: float, s: float, spin: float, yaw: float, hop: float) -> Array:
	var n := Vector3.UP if _vedessa(x, s) else _normaali(x, s)
	var a := (_oik() - n * _oik().dot(n)).normalized().rotated(n, yaw)
	var f := a.cross(n)
	var c := _p(x, s) + n * TR_KESKI
	c.y = maxf(c.y, float(_s.vesi_y) + 0.1) + hop
	return [Transform3D(Basis(-n, a, f) * Basis(Vector3.UP, spin), c), Transform3D(Basis(-f, a, -n), c)]


func _tynnyri_lepoon() -> void:
	var tn: Node3D = _s.tynnyri
	tn.transform = _kehys(0.0, S_ALKU, 0.6, 0.0, 0.0)[0]


# --- Tikki ja puhe ------------------------------------------------------------------------------------------------------

## Neittävän kartalla mopomatkalla (temput.gd tick): paikka rakennetaan, kun pelaaja on 400 m:n sisällä, ja Sepin
## puhevihje näkyy vieressä.
func tick(_e: bool) -> void:
	var game: Node = t.game
	var mt: Node = game.mopo_trip
	var vl: Node3D = mt.neittava
	if vl == null or not vl.built:
		return
	var walk: Node3D = mt.on_foot if mt.on_foot != null else mt.mopo
	var wp: Vector3 = vl.to_local(walk.global_position)
	if _s.is_empty() or not is_instance_valid(_s.root) or _s.vl != vl:
		var yla: Vector2 = Mokki.TYNNYRIMAKI[0]
		if Vector2(wp.x - yla.x, wp.z - yla.y).length() > 400.0:
			return
		_rakenna(vl)
	var gw: Object = t._gw()
	if t.kuvaamassa() or (gw != null and gw.katsomassa()):
		return
	if game._talk_box.is_open():
		return
	var sepi: Node3D = _s.sepi
	var sp: Vector3 = vl.to_local(sepi.global_position)
	if Vector2(wp.x - sp.x, wp.z - sp.z).length() < 2.6:
		game._talk_hint("sepi", sepi, mt.on_foot != null)


func hello() -> String:
	var gw: Object = t._gw()
	if not _s.is_empty() and is_instance_valid(_s.sepi):
		(_s.sepi as Node3D).play("Idle_Talking", 0.3)
	if gw == null or not gw.kamera:
		return "Salmisen Sepi. Tuo on ukin tervatynnyri tuolla mäen päällä. Sillä on laskettu tämä rinne ennenki, mutta kukkaan ei oo saanu sitä filmille."
	if t.tehdyt.has("t7"):
		return "Se nauha pittää näyttää Zabukissa. Uusinta käy, tynnyri kestää kyllä."
	return "Sulla on videokamera! Kuule: sää meet tynnyriin ja mää kuvaan. Kannot ja kivet kierrät, ja kantapäillä jarrutat " + \
		"seipäitten väliin ja piät jarrun pohjassa. Kengänpohjat kestää yhen kunnon jarrutuksen. Jos et pysähy, oot Pikku-Salmisessa."


func options(o: Array) -> void:
	var gw: Object = t._gw()
	if gw == null or not gw.kamera:
		return
	o.append(t.game._opt("temput_t7_rec", "REC! Tynnyrissä alas mäkeä (Sepi kuvaa)", t._asu(), "tarvitaan temppuasu: hupihattu päähän", true))


# --- Otto ---------------------------------------------------------------------------------------------------------------

func alku() -> bool:
	var game: Node = t.game
	var mt: Node = game.mopo_trip
	if _s.is_empty() or not is_instance_valid(_s.root) or mt == null or mt.on_foot == null:
		return false
	var vl: Node3D = _s.vl
	var w: Node3D = mt.on_foot
	w.set("controls_enabled", false)
	w.set("speed", 0.0)
	w.visible = false
	# Linjalle parkkeerattu mopo sivuun Sepin taakse.
	var mp: Node3D = mt.mopo
	var ml: Vector3 = vl.to_local(mp.global_position)
	var yla: Vector2 = Mokki.TYNNYRIMAKI[0]
	var rel := Vector2(ml.x, ml.z) - yla
	var ms := rel.dot(Mokki.TYNNYRIMAKI[1] as Vector2)
	var mx := rel.dot(Vector2(_oik().x, _oik().z))
	if absf(mx) < LEVEYS + 1.5 and ms > -3.0 and ms < float(Mokki.TYNNYRIMAKI[2]):
		mp.global_position = vl.to_global(_p(SEPI_AT.x + 3.0, (VYOHYKE.x + VYOHYKE.y) / 2.0, 0.5))
	var hy := Looks.make(_s.root, Looks.player())
	Looks.add_cap(hy)
	hy.play("Idle", 0.0)
	hy.refresh_pose()
	var o: Dictionary = t._otto
	o["kaupunki"] = "neittava"
	o["kuvaaja"] = _s.sepi
	o["hyppaaja"] = hy
	o["vapauta"] = [hy]
	o.merge({"s": S_ALKU, "x": 0.0, "v": 0.0, "vx": 0.0, "spin": 0.6, "yaw": 0.0, "hop": 0.0, "jarru": 0.0, "kenka": KENKA,
		"vaihe": "vierii", "jarrut": [], "seis": 0.0, "lahti": false}, true)
	# Makaajan paikka tynnyrissä: suun reuna juuri hartioiden yläpuolella, polvet toisen pään ulkopuolella.
	var hartia: float = hy.bone_position("upperarm_l").y
	o["yc"] = hartia + 0.07 - TL / 2.0
	o["polvi_y"] = hy.bone_position("calf_l").y
	_s["polvi_y"] = o.polvi_y
	var a: Dictionary = t._nayttelija(hy, hy)
	a.anim = "Idle"
	t._nayttelija(_s.tynnyri)
	o["keski"] = vl.to_global(_p(0.0, 14.0, 2.0))
	_kadet(hy)
	_aseta(o)
	var live := Camera3D.new()
	live.far = 3000.0
	game.add_child(live)
	live.current = true
	o["live"] = live
	(o.vapauta as Array).append(live)
	o["kohde"] = _kohde(o)
	o["puoli"] = 1.7
	o["info"] = "TYNNYRIMÄKI"
	return true


## Kädet rinnan päälle: lepoasennon sivuilla roikkuvat kädet eivät mahdu kimpien sisään.
func _kadet(hy: Node3D) -> void:
	var rinta: float = hy.bone_position("upperarm_l").y - 0.2
	for lr: String in ["_l", "_r"]:
		var sx := signf(hy.bone_position("upperarm" + lr).x)
		hy.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, Vector3(sx * 0.06, rinta - (0.0 if lr == "_l" else 0.09), -0.2),
			Vector3(sx * 0.3, rinta - 0.6, 0.0))


## Jalat: b = 0 suorina tynnyrin päästä ulos (nilkat yhdessä), b = 1 sääret alas ja kantapäät maahan (jarru). Makaajan
## avaruudessa +Z = maata kohti, joten polvi taipuu oikeaan suuntaan (reisi akselin suuntaan, sääri alas). Kantapään
## korkeus mitataan maasta jalan kohdalla.
func _jalat(hy: Node3D, b: float) -> void:
	var vl: Node3D = _s.vl
	var foot_h: float = Pose.FOOT_H + float(hy.get("shoe_sole") if hy.get("shoe_sole") != null else 0.0)
	var polvi_y: float = _s.get("polvi_y", 0.5)
	for lr: String in ["_l", "_r"]:
		var sx := signf(hy.bone_position("thigh" + lr).x)
		var suora := Vector3(sx * 0.1, foot_h, 0.0)
		var alas := Vector3(sx * 0.12, polvi_y - 0.04, TR_KESKI - foot_h)
		# Maan etäisyys jalan kohdalla: kaksi tarkennusta (rinne ei ole taso).
		for _i in 2:
			var g: Vector3 = vl.to_local(hy.to_global(alas))
			# 0,05 m varaa: piirretty maasto (kolmiot) poikkeaa h():n bilineaarisesta pinnasta muutaman sentin.
			var rako: float = g.y - float(vl.h(g.x, g.z)) - foot_h - 0.05
			alas.z += rako / maxf(-(vl.global_basis.inverse() * hy.global_basis.z).y, 0.5)
		var kohde := suora.lerp(alas, b)
		hy.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, kohde, Vector3(sx * 0.12, 0.5, -1.0))
		var lepo: Basis = Pose.Contact.foot_basis(hy, lr, true)
		hy.set_ik_orient("leg" + lr, lepo.slerp(Basis(Vector3.RIGHT, -PI / 2.0) * lepo, b), 1.0)


func _kohde(o: Dictionary) -> Vector3:
	return (_s.vl as Node3D).to_global(_p(float(o.x) * 0.6, float(o.s) + 1.2, TR_KESKI))


func _aseta(o: Dictionary) -> void:
	var vl: Node3D = _s.vl
	var k := _kehys(float(o.x), float(o.s), float(o.spin), float(o.yaw), float(o.hop))
	(_s.tynnyri as Node3D).global_transform = vl.global_transform * (k[0] as Transform3D)
	var hy: Node3D = o.hyppaaja
	var hk: Transform3D = k[1]
	var keinu := 0.07 * sin(float(o.spin) * 0.5) * clampf(float(o.v) / 3.0, 0.0, 1.0)
	hy.global_transform = vl.global_transform * Transform3D(hk.basis * Basis(Vector3.UP, keinu), hk.origin - hk.basis.y * float(o.yc))
	_jalat(hy, float(o.jarru))


func _poly(p: Vector3, vari: Color, maara := 40) -> void:
	var pp := CPUParticles3D.new()
	pp.amount = maara
	pp.lifetime = 0.8
	pp.one_shot = true
	pp.explosiveness = 0.9
	pp.direction = Vector3.UP
	pp.spread = 60.0
	pp.initial_velocity_min = 1.0
	pp.initial_velocity_max = 3.0
	pp.gravity = Vector3(0, -6.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.material = B.unshaded(vari)
	pp.mesh = sm
	t.game.add_child(pp)
	pp.global_position = p
	pp.emitting = true
	t.game.get_tree().create_timer(2.0).timeout.connect(pp.queue_free)


func otto_tick(tt: float, dt: float) -> void:
	var game: Node = t.game
	var mt: Node = game.mopo_trip
	var o: Dictionary = t._otto
	if mt == null or not mt.active or game.state != "ulkona" or mt.alue != "neittava":
		t._pieleen("Kuvaus katkesi.")
		return
	var vl: Node3D = _s.vl
	o["kohde"] = _kohde(o)
	if o.has("live") and is_instance_valid(o.live) and o.kuvaaja != null:
		var ct: Array = t._kuvaaja_kamera(o.kuvaaja, o.kohde, 0.0, float(o.puoli))
		(o.live as Camera3D).global_transform = ct[0]
		(o.live as Camera3D).fov = ct[1]
	if tt < 0.0:
		return
	var s: float = o.s
	var x: float = o.x
	var v: float = o.v
	match o.vaihe:
		"vierii":
			if not o.lahti:
				o.lahti = true
				v = LAHTO_V
				Sfx.play("whoosh", -8.0, 0.8)
			var jarruttaa: bool = Input.is_action_pressed("jump") and float(o.kenka) > 0.0
			o.jarru = move_toward(float(o.jarru), 1.0 if jarruttaa else 0.0, dt / 0.15)
			var b: float = o.jarru
			var kalt := _maa(x, s - 0.5) - _maa(x, s + 0.5)
			v += (G_RINNE * kalt - VASTUS * v) * dt
			if b > 0.5 and v < 0.3:
				v = 0.0  # kantapäät pitävät tynnyrin paikallaan rinteessä (ei kuluta pohjia)
			elif b > 0.0:
				o.kenka = maxf(float(o.kenka) - b * dt, 0.0)
				v -= JARRU * b * dt
				if randf() < 12.0 * dt:
					_poly((o.hyppaaja as Node3D).to_global(Vector3(0, float(o.polvi_y) - 0.3, TR_KESKI - 0.05)), Color(0.5, 0.4, 0.28, 0.8), 8)
			v = maxf(v, 0.0)
			var ohj := Input.get_axis("left", "right")
			o.vx = lerpf(float(o.vx), ohj * OHJAUS * clampf(v / 2.0, 0.0, 1.0), minf(1.0, 6.0 * dt))
			x += float(o.vx) * dt
			s += v * dt
			o.yaw = lerpf(float(o.yaw), clampf(-float(o.vx) / maxf(v, 2.0), -0.5, 0.5), minf(1.0, 8.0 * dt))
			o.spin = float(o.spin) + v / TR_KESKI * dt
			o.s = s
			o.x = x
			o.v = v
			(o.jarrut as Array).append([tt, b])
			var maaliin := VYOHYKE.x - s
			o.info = "TYNNYRIMÄKI   %d km/h   %s" % [roundi(v * 3.6), ("maaliin %d m" % ceili(maaliin)) if maaliin > 0.0 else
				("JARRUTA JA PIDÄ!" if s < VYOHYKE.y else "OHI MENI!")]
			# Esteet, linjan reuna ja järvi.
			for e: Array in ESTEET:
				var r: float = e[2]
				if absf(s - float(e[1])) < TR_KESKI + r * 0.8 and float(e[0]) - x < OSUMA_PAA + r and x - float(e[0]) < OSUMA_JALAT + r:
					_osuma(o, "Tynnyri osui %s. Ohjaa ajoissa esteiden ohi." % ("kantoon" if e[3] == "kanto" else "kiveen"))
					break
			if o.vaihe == "vierii" and absf(x) > LEVEYS:
				_osuma(o, "Tynnyri karkasi linjalta metsään. Pysy hakatulla kaistalla.")
			if o.vaihe == "vierii" and _vedessa(x, s):
				o.vaihe = "jarvi"
				o["vt"] = 0.0
				var rp: Vector3 = vl.to_global(Vector3(_p(x, s).x, float(_s.vesi_y), _p(x, s).z))
				t._roiske(rp)
				Sfx.play("body_fall", -6.0, 0.8)
			# Pysähdys: alueella = purkissa, sen ohi = pieleen; ylempänä jarrun voi päästää ja jatkaa.
			if o.vaihe == "vierii":
				o.seis = float(o.seis) + dt if v <= 0.0 else 0.0
				if float(o.seis) > 0.5:
					if s >= VYOHYKE.x and s <= VYOHYKE.y:
						o.vaihe = "voitto"
						o["vt"] = 0.0
						Sfx.palaute("onnistuminen")
						o.info = "TYNNYRIMÄKI   PYSÄHTYI MAALIIN!"
					elif s > VYOHYKE.y:
						_aseta(o)
						t._pieleen("Tynnyri pysähtyi vasta rantapenkkaan. Jarruta jo seipäiden välissä.")
						return
					elif float(o.kenka) <= 0.0 and absf(kalt) < 0.02:
						_aseta(o)
						t._pieleen("Kengänpohjat loppuivat, ja tynnyri jäi kesken mäen.")
						return
				if tt > 60.0:
					t._pieleen("Nauha loppui kesken.")
					return
			_aseta(o)
		"voitto":
			o.vt += dt
			_aseta(o)
			if float(o.vt) > 1.5:
				_s["jarru_rata"] = o.jarrut
				_s["toisto_hy"] = o.hyppaaja
				t._valmis()
		"osuma":
			# Tynnyri ponnahtaa esteestä takaisin ja kääntyy poikittain.
			o.vt += dt
			var u := clampf(float(o.vt) / 0.7, 0.0, 1.0)
			o.s = float(o.s0) - 0.7 * sin(u * PI * 0.5)
			o.hop = 0.35 * sin(u * PI)
			o.yaw = float(o.yaw0) + float(o.kierto) * u
			o.spin = float(o.spin) - (1.0 - u) * 4.0 * dt
			o.v = 0.0
			o.jarru = move_toward(float(o.jarru), 0.0, dt / 0.15)
			_aseta(o)
			if float(o.vt) > 2.0:
				t._pieleen(str(o.syy))
		"jarvi":
			# Tynnyri kelluu: vauhti hiipuu, tynnyri keinuu pinnassa.
			o.vt += dt
			v = maxf(v - 3.0 * v * dt, 0.0)
			o.s = s + v * dt
			o.v = v
			o.spin = float(o.spin) + v / TR_KESKI * dt
			o.hop = 0.05 * sin(float(o.vt) * 4.0)
			o.jarru = move_toward(float(o.jarru), 0.0, dt / 0.15)
			_aseta(o)
			o.info = "TYNNYRIMÄKI   PIKKU-SALMINEN"
			if float(o.vt) > 2.4:
				t._pieleen("Tynnyri vieri Pikku-Salmiseen. Jarruta kantapäillä seipäiden väliin ja pidä jarru pohjassa.")


func _osuma(o: Dictionary, syy: String) -> void:
	o.vaihe = "osuma"
	o["vt"] = 0.0
	o["s0"] = o.s
	o["yaw0"] = o.yaw
	o["kierto"] = 0.6 if float(o.x) < 0.0 else -0.6
	o["syy"] = syy
	Sfx.play("rattle_hard", -2.0, 0.7)
	Sfx.play("grunt", -4.0)
	_poly((_s.tynnyri as Node3D).global_position, Color(0.55, 0.42, 0.25, 0.9), 50)


## Oton jälkeen (temput.gd _siivoa): pelaaja takaisin jalan Sepin viereen ja tynnyri harjalle.
func pelaaja_takaisin(paikalla: bool) -> void:
	_s.erase("jarru_rata")
	_s.erase("toisto_hy")
	if _s.is_empty() or not is_instance_valid(_s.root):
		return
	_tynnyri_lepoon()
	var mt: Node = t.game.mopo_trip
	if mt == null or mt.on_foot == null:
		return
	var w: Node3D = mt.on_foot
	var vl: Node3D = _s.vl
	if paikalla:
		w.global_position = vl.to_global(_p(SEPI_AT.x - 1.6, SEPI_AT.y - 1.2, 0.3))
		w.global_rotation.y = vl.global_rotation.y + B.yaw_to(-_d())
	w.visible = true
	w.set("controls_enabled", true)
	if paikalla and w.has_method("activate_camera"):
		w.activate_camera()


## VHS-toiston aikana (temput.gd _toisto_tick): jalkojen jarruasento nauhan ajan mukaan (asento ei ole nauhalla).
func toisto_tick() -> void:
	var rata: Array = _s.get("jarru_rata", [])
	var hy: Variant = _s.get("toisto_hy")
	var gw: Object = t._gw()
	if rata.is_empty() or hy == null or not is_instance_valid(hy) or gw == null or not gw.katsomassa():
		return
	var u: float = maxf(float(gw._toisto.t), 0.0) * float(gw._toisto.k)
	var i: int = _s.get("jarru_i", 0)
	if i >= rata.size() or float(rata[i][0]) > u:
		i = 0
	while i < rata.size() - 1 and float(rata[i + 1][0]) < u:
		i += 1
	_s["jarru_i"] = i
	_jalat(hy, float(rata[i][1]))


# --- Etsimen mittarit (temput.gd _ui_draw) ----------------------------------------------------------------------------------

func ui_draw(ci: Control, s: Vector2, m: float) -> void:
	var o: Dictionary = t._otto
	if float(o.t) < 0.0 or not o.has("kenka"):
		return
	var f := ThemeDB.fallback_font
	var white := Color(1, 1, 1, 0.92)
	# Mäen jana: rinne, pysähtymisalue (vihreä) ja järvi (sininen), esteet pisteinä ja tynnyrin paikka.
	var mw := 460.0
	var mc := Vector2(s.x / 2.0, s.y - m - 96.0)
	var ranta: float = _s.get("ranta", VYOHYKE.y + 12.0)
	var x0 := mc.x - mw / 2.0
	var sk := mw / (ranta + 4.0)
	ci.draw_rect(Rect2(x0 - 3, mc.y - 13, mw + 6, 26), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(x0, mc.y - 10, mw, 20), Color(0.5, 0.38, 0.22, 0.9))
	ci.draw_rect(Rect2(x0 + VYOHYKE.x * sk, mc.y - 10, (VYOHYKE.y - VYOHYKE.x) * sk, 20), Color(0.25, 0.7, 0.25, 0.95))
	ci.draw_rect(Rect2(x0 + ranta * sk, mc.y - 10, mw - ranta * sk, 20), Color(0.2, 0.45, 0.8, 0.95))
	for e: Array in ESTEET:
		ci.draw_circle(Vector2(x0 + float(e[1]) * sk, mc.y), 4.0, Color(0.15, 0.12, 0.1))
	var mx: float = x0 + clampf(float(o.s), 0.0, ranta + 4.0) * sk
	ci.draw_rect(Rect2(mx - 4, mc.y - 17, 8, 34), white)
	ci.draw_rect(Rect2(mx - 4, mc.y - 17, 8, 34), Color(0, 0, 0, 0.8), false, 2.0)
	ci.draw_string_outline(f, Vector2(x0 + VYOHYKE.x * sk, mc.y - 18), "MAALI", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0, 0, 0, 0.6))
	ci.draw_string(f, Vector2(x0 + VYOHYKE.x * sk, mc.y - 18), "MAALI", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, white)
	# Kengänpohjat: jarrun kesto.
	var kw := 200.0
	var kc := Vector2(s.x - m - 20.0 - kw, s.y - m - 80.0)
	var osa := clampf(float(o.kenka) / KENKA, 0.0, 1.0)
	ci.draw_string_outline(f, kc + Vector2(0, -8), "KENGÄNPOHJAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0, 0, 0, 0.6))
	ci.draw_string(f, kc + Vector2(0, -8), "KENGÄNPOHJAT", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, white)
	ci.draw_rect(Rect2(kc.x - 3, kc.y - 3, kw + 6, 22), Color(0, 0, 0, 0.55))
	ci.draw_rect(Rect2(kc.x, kc.y, kw * osa, 16), Color(0.85, 0.7, 0.15, 0.95) if osa > 0.3 else Color(0.8, 0.15, 0.1, 0.95))


# --- Testi: --scene=temput_tynnyri ----------------------------------------------------------------------------------------

var _botti := ""  # "" = ei paina mitään, "ohjaa" = väistää esteet, "kaikki" = väistää ja jarruttaa maaliin


## Säädin painaa näppäimiä kuten pelaaja: reittipisteet esteiden ohi ja jarru, kun pysähtymismatka riittää alueen keskelle.
func _botti_tick() -> void:
	var o: Dictionary = t._otto
	if _botti == "" or o.is_empty() or str(o.get("id", "")) != "t7" or str(o.get("vaihe", "")) != "vierii":
		for a in ["left", "right", "jump"]:
			Input.action_release(a)
		return
	var s: float = o.s
	var tx := -1.1
	for wp: Array in [[6.9, 1.1], [11.4, 0.15], [15.3, 0.1]]:
		if s < float(wp[0]):
			tx = wp[1]
			break
	var dx: float = tx - float(o.x)
	if dx > 0.12:
		Input.action_press("right")
		Input.action_release("left")
	elif dx < -0.12:
		Input.action_press("left")
		Input.action_release("right")
	else:
		Input.action_release("left")
		Input.action_release("right")
	var v: float = o.v
	var matka: float = (VYOHYKE.x + VYOHYKE.y) / 2.0 - s
	if _botti == "kaikki" and (v * v / (2.0 * 5.0) >= matka or bool(o.get("botti_jarru", false))) and s > 12.0:
		o["botti_jarru"] = true
		Input.action_press("jump")
	else:
		Input.action_release("jump")


func testi() -> void:
	var game: Node = t.game
	var gw: Object = t._gw()
	game.money = 100.0
	game.mokki.ensure_built()
	game._start_mopo()
	await t._tf(20)
	var mt: Node3D = game.mopo_trip
	var vl: Node3D = mt.neittava
	var alas := Vector3(_xz(SEPI_AT.x + 2.5, 25.2).x, 0, _xz(SEPI_AT.x + 2.5, 25.2).y)
	alas.y = vl.h(alas.x, alas.z)
	mt.siirra("neittava", alas, 0.0)
	game._vaala_rakenna_taustalla()  # osat tikittävät Neittävällä vasta, kun Vaalan kartta on rakennettu
	var n := 0
	while (not game._vaala_valmis() or _s.is_empty()) and n < 9000:
		await t._tf(1)
		n += 1
		if mt.vaala_tausta_valmis():
			mt.vaala_viimeistele()  # pelissä rajan välianimaatio liittää taustalla rakennetun kartan
	t._eristys()
	if _s.is_empty() or not _s.has("sepi"):
		t._vika("tynnyrimäkeä ei rakennettu (Vaala valmis %s, alue %s)" % [game._vaala_valmis(), mt.alue])
		return
	var sepi: Node3D = _s.sepi
	# Rinteen profiili: korkeus linjalla, maaston törmäyspinta (säde) ja maankäyttö; puut ja pensaat linjalla.
	var tila: PhysicsDirectSpaceState3D = vl.get_world_3d().direct_space_state
	var rivi := []
	var ero_max := 0.0
	for si in range(0, 49, 2):
		var p := _p(0.0, si)
		var hit: Dictionary = tila.intersect_ray(PhysicsRayQueryParameters3D.create(vl.to_global(p + Vector3(0, 6, 0)), vl.to_global(p - Vector3(0, 6, 0)), 16))
		var ero: float = (vl.to_local(hit.position).y - p.y) if not hit.is_empty() else NAN
		if not is_nan(ero) and not _vedessa(0.0, si):
			ero_max = maxf(ero_max, absf(ero))
		rivi.append("%d:%.1f%s" % [si, p.y - float(_s.vesi_y), "v" if _vedessa(0.0, si) else ""])
	print("TYNNYRI profiili (s: korkeus järven pinnasta): %s" % " ".join(rivi))
	print("TYNNYRI maaston törmäyspinnan ero h():sta enintään %.3f m; pudotus harjalta maaliin %.1f m, maali %.1f..%.1f: pudotus %.2f m" % [
		ero_max, _maa(0, 0) - _maa(0, VYOHYKE.x), VYOHYKE.x, VYOHYKE.y, _maa(0, VYOHYKE.x) - _maa(0, VYOHYKE.y)])
	if ero_max > 0.08:
		t._vika("maaston törmäyspinta poikkeaa linjalla h():sta %.2f m" % ero_max)
	if _maa(0, 0) - _maa(0, VYOHYKE.x) < 4.0:
		t._vika("rinteen pudotus alle 4 m")
	# Puut linjalla: törmäyskappaleet (rungot) 1 m:n korkeudella linjan poikki.
	var puita := 0
	for si in range(1, 44):
		var a := vl.to_global(_p(-LEVEYS, si, 1.0))
		var b := vl.to_global(_p(LEVEYS, si, 1.0))
		var hit: Dictionary = tila.intersect_ray(PhysicsRayQueryParameters3D.create(a, b))
		if not hit.is_empty() and not (_s.root as Node).is_ancestor_of(hit.collider):
			puita += 1
			print("TYNNYRI linjalla este s %d: %s" % [si, (hit.collider as Node).get_path()])
	if puita > 0:
		t._vika("linjalla on %d törmäyskappaletta (puu?)" % puita)
	# Ehdot: ilman kameraa ei valintaa, ilman hattua harmaa.
	gw.kamera = false
	var ei_kameraa: Dictionary = t._valinta("sepi", "temput_t7_rec")
	var hello0: String = game._talk_hello("sepi")
	gw.kamera = true
	game.hatut_omat = []
	game._set_hat("")
	var ei_hattua: Dictionary = t._valinta("sepi", "temput_t7_rec")
	game.hatut_omat = ["kaljakypara"]
	game._set_hat("kaljakypara")
	var ok: Dictionary = t._valinta("sepi", "temput_t7_rec")
	print("TYNNYRI valinta: ilman kameraa %s ('%s'), ilman hattua %s, asussa %s" % [not ei_kameraa.is_empty(), hello0.left(40),
		ei_hattua.get("enabled"), ok.get("enabled")])
	if not ei_kameraa.is_empty() or ei_hattua.get("enabled") != false or ok.get("enabled") != true:
		t._vika("tynnyritempun ehdot (kamera, hattu) eivät päde")
	if mt.on_foot == null:
		game._mopo_dismount()
	await t._tf(3)
	var w: Node3D = mt.on_foot
	w.global_position = vl.to_global(_p(SEPI_AT.x - 1.4, SEPI_AT.y - 1.0, 0.3))
	await t._tf(20)
	print("TYNNYRI vihje Sepin vieressä: '%s', puhe '%s'" % [game._hint.text, game._talk_hello("sepi").left(60)])
	if game._hint.text == "":
		t._vika("Sepin puhevihje ei näy vieressä")
	var pg := func(x: float, s: float, up: float) -> Vector3: return vl.to_global(_p(x, s, up))
	await t._lahikuva("_01_maki_alhaalta", pg.call(-1.0, 33.0, 2.2), pg.call(0.0, 12.0, 0.5), 50.0)
	await t._lahikuva("_02_maki_sivulta", pg.call(-16.0, 16.0, 7.0), pg.call(0.0, 14.0, 0.0), 60.0)
	await t._lahikuva("_03_maki_ylhaalta", pg.call(0.0, 15.0, 42.0), pg.call(0.0, 15.01, 0.0), 55.0)
	await t._lahikuva("_04_tynnyri_harjalla", pg.call(1.6, S_ALKU + 2.4, 1.1), pg.call(0.0, S_ALKU, 0.4), 40.0)
	await t._lahikuva("_05_esteet", pg.call(-2.5, 3.0, 1.8), pg.call(0.5, 12.0, 0.2), 55.0)
	await t._lahikuva("_06_tie_ja_sepi", pg.call(-4.5, 21.0, 2.4), pg.call(1.5, 27.5, 0.6), 55.0)
	await t._kolme("_07_sepi", sepi, 1.0, 2.6)
	game.get_tree().process_frame.connect(_botti_tick)
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	for koe in ["osuma", "jarvi", "onnistuu"]:
		_botti = ""
		game._talk_open("sepi", sepi)
		await t._tf(3)
		game._talk_choose("temput_t7_rec")
		await t._tf(2)
		if not t.kuvaamassa():
			t._vika("tynnyrimäki ei alkanut (%s)" % koe)
			break
		var o: Dictionary = t._otto
		var hy: Node3D = o.hyppaaja
		var tn: Node3D = _s.tynnyri
		if koe == "osuma":
			o.t = -60.0  # lähtölaskenta seis kuvien ja mittausten ajaksi
			await t._tf(12)
			await t._kuva("_08_rec_alku")
			t._kuvaaja_mittaa(sepi, vl, "Sepi")
			var c := tn.global_position
			var ax := tn.global_basis.y.normalized()
			var alas_g: Vector3 = vl.global_basis * _d()
			await t._lahikuva("_09_tynnyri_suulta", c + ax * 2.6 + Vector3(0, 0.5, 0), c, 35.0)
			await t._lahikuva("_10_tynnyri_edesta", c + alas_g * 2.8 + Vector3(0, 0.6, 0), c, 40.0)
			await t._lahikuva("_11_tynnyri_ylhaalta", c + Vector3(0, 3.2, 0) + alas_g * 0.05, c, 45.0)
			await t._lahikuva("_12_tynnyri_jaloista", c - ax * 2.6 + Vector3(0, 0.5, 0), c, 35.0)
			# Makaaja mahtuu kimpien sisään: suurin säde akselista tynnyrin pituudella (kimmen sisäpinta päissä TR_PAA - TW).
			var sade := -INF
			var luut := []
			for i in hy.skeleton.get_bone_count():
				luut.append(hy.skeleton.get_bone_name(i))
			for q in Pose.limb_points(hy, hy, luut):
				var ly: float = q.y - float(o.yc)
				if absf(ly) < TL / 2.0:
					sade = maxf(sade, Vector2(q.x, q.z).length() - (_sade(ly) - TW))
			var lh: int = Asento.solids(hy, vl, 2.0)
			print("TYNNYRI makaaja: läpimenot %d, lähin kohta kimmen sisäpinnasta %.3f m (negatiivinen = sisällä), polvi tynnyrin päästä %.3f m ulkona" % [
				lh, sade, float(o.yc) - TL / 2.0 - float(o.polvi_y)])
			if lh > 0:
				t._vika("makaajan läpimenoja %d" % lh)
			if sade > -0.01:
				t._vika("makaaja ei mahdu tynnyriin (%.3f m)" % sade)
			# Jarruasento paikallaan: kantapäät maassa.
			o.jarru = 1.0
			_aseta(o)
			await t._tf(3)
			await t._lahikuva("_13_jarru_jaloista", c - ax * 2.4 + alas_g * 1.2 + Vector3(0, 0.3, 0), c - ax * 0.7 - Vector3(0, 0.2, 0), 35.0)
			await t._lahikuva("_14_jarru_edesta", c + alas_g * 2.6 - ax * 0.6 + Vector3(0, 0.2, 0), c - ax * 0.7 - Vector3(0, 0.2, 0), 35.0)
			var lj: int = Asento.solids(hy, vl, 2.0)
			var pohja := INF
			for q in Pose.limb_points(hy, vl, ["foot_l", "foot_r", "ball_l", "ball_r"]):
				pohja = minf(pohja, q.y - float(vl.h(q.x, q.z)))
			print("TYNNYRI jarruasento: läpimenot %d, jalkaterän alin kohta maasta %.3f m" % [lj, pohja])
			if lj > 0:
				t._vika("jarruasennon läpimenoja %d" % lj)
			if pohja > 0.11 or pohja < -0.02:
				t._vika("kantapäät eivät ole maassa jarrussa (%.3f m)" % pohja)
			o.jarru = 0.0
			_aseta(o)
			o.t = -1.0
		_botti = {"osuma": "", "jarvi": "ohjaa", "onnistuu": "kaikki"}[koe]
		var k := 0
		var kuvat := {}
		var v_max := 0.0
		while t.kuvaamassa() and k < 6000:
			var vaihe: String = o.get("vaihe", "")
			v_max = maxf(v_max, float(o.get("v", 0.0)))
			if koe == "osuma" and not kuvat.has("vierii") and float(o.get("s", 0.0)) > 3.5:
				kuvat["vierii"] = 1
				await t._kuva("_15_vierii")
			if koe == "osuma" and not kuvat.has("osuma") and vaihe == "osuma" and float(o.get("vt", 0.0)) > 0.3:
				kuvat["osuma"] = 1
				print("TYNNYRI osuma: s %.1f, x %.2f, t %.1f s" % [float(o.s), float(o.x), float(o.t)])
				await t._kuva("_16_osuma")
				await t._lahikuva("_17_osuma_lahelta", pg.call(float(o.x) + 2.2, float(o.s) + 2.6, 1.2), tn.global_position, 40.0)
			if koe == "jarvi" and not kuvat.has("esteet") and float(o.get("s", 0.0)) > 12.5:
				kuvat["esteet"] = 1
				await t._kuva("_18_esteiden_valissa")
			if koe == "jarvi" and not kuvat.has("ohi") and float(o.get("s", 0.0)) > VYOHYKE.y + 2.0:
				kuvat["ohi"] = 1
				await t._kuva("_19_ohi_tien")
			if koe == "jarvi" and not kuvat.has("jarvi") and vaihe == "jarvi" and float(o.get("vt", 0.0)) > 0.25:
				kuvat["jarvi"] = 1
				print("TYNNYRI järveen: s %.1f, t %.1f s, suurin vauhti %.1f m/s" % [float(o.s), float(o.t), v_max])
				await t._kuva("_20_jarvessa")
			if koe == "jarvi" and not kuvat.has("kelluu") and vaihe == "jarvi" and float(o.get("vt", 0.0)) > 1.6:
				kuvat["kelluu"] = 1
				await t._lahikuva("_21_kelluu", pg.call(float(o.x) + 3.0, float(o.s) - 3.5, 1.5) + Vector3(0, 1.0, 0), tn.global_position, 40.0)
			if koe == "onnistuu" and not kuvat.has("jarru") and float(o.get("jarru", 0.0)) > 0.9 and float(o.get("v", 0.0)) > 1.0:
				kuvat["jarru"] = 1
				await t._kuva("_22_jarruttaa")
				await t._lahikuva("_23_jarru_lahelta", pg.call(float(o.x) - 2.6, float(o.s) + 2.4, 0.9), tn.global_position, 40.0)
			if koe == "onnistuu" and not kuvat.has("voitto") and vaihe == "voitto" and float(o.get("vt", 0.0)) > 0.6:
				kuvat["voitto"] = 1
				print("TYNNYRI pysähtyi: s %.1f (alue %.1f..%.1f), x %.2f, t %.1f s, kengänpohjia %.1f s, suurin vauhti %.1f m/s" % [
					float(o.s), VYOHYKE.x, VYOHYKE.y, float(o.x), float(o.t), float(o.kenka), v_max])
				await t._kuva("_24_pysahtyi")
				await t._lahikuva("_25_pysahtyi_sivulta", pg.call(float(o.x) - 0.5, float(o.s) + 3.2, 1.3), tn.global_position, 40.0)
				var lv: int = Asento.solids(hy, vl, 2.0)
				if lv > 0:
					t._vika("pysähtyneen makaajan läpimenoja %d" % lv)
			await t._tf(1)
			k += 1
		print("TYNNYRI %s: kuvat %s, katsomassa %s, viesti '%s'" % [koe, kuvat.keys(), gw.katsomassa(), game._msg.text.left(80)])
		if koe == "osuma" and (not game._msg.text.contains("osui kantoon") or kuvat.size() < 2):
			t._vika("ohjaamaton tynnyri ei osunut kantoon")
		if koe == "jarvi" and (not game._msg.text.contains("Pikku-Salmiseen") or kuvat.size() < 4):
			t._vika("jarruttamaton tynnyri ei päätynyt järveen")
		if koe != "onnistuu" and (not w.visible or w.get("controls_enabled") != true or t.kuvaamassa()):
			t._vika("pieleen menneen oton jälkeen pelaaja ei palannut (%s)" % koe)
		if koe != "onnistuu":
			await t._tf(8)
			if koe == "osuma":
				await t._kuva("_17b_pieleen_jalkeen")
		if koe == "onnistuu" and (not gw.katsomassa() or kuvat.size() < 2):
			t._vika("ohjattu ja jarrutettu tynnyri ei onnistunut")
	_botti = ""
	game.get_tree().process_frame.disconnect(_botti_tick)
	for a in ["left", "right", "jump"]:
		Input.action_release(a)
	if not gw.katsomassa():
		return
	var nay: Array = gw._toisto.nayttelijat
	var hy2: Node3D = nay[0].node if not nay.is_empty() else null
	print("TYNNYRI toiston näyttelijöitä %d" % nay.size())
	if nay.size() < 2:
		t._vika("tynnyri puuttuu toistosta")
	await t._testi_toisto("_26_t7", func() -> Vector3: return hy2.to_global(Vector3(0, 1.65, 0)) if is_instance_valid(hy2) else Vector3.ZERO, 5.0)
	await t._tf(10)
	var wl: Vector3 = vl.to_local(w.global_position)
	print("TYNNYRI: tehdyt %s, kasetti %s, askel %d, pelaaja näkyy %s (Sepistä %.1f m), viesti '%s'" % [t.tehdyt.keys(), t.kasetti_vaala, t.askel,
		w.visible, wl.distance_to(vl.to_local(sepi.global_position)), game._msg.text.left(160)])
	if not t.tehdyt.has("t7") or not t.kasetti_vaala or not w.visible or w.get("controls_enabled") != true:
		t._vika("tynnyrimäki: palkinto tai pelaajan paluu puuttuu")
	if not game._msg.text.contains("Kaljakypärä"):
		t._vika("kaljakypärän lisärepliikki puuttuu")
	var tl: Vector3 = vl.to_local((_s.tynnyri as Node3D).global_position)
	if tl.distance_to(_p(0.0, S_ALKU, TR_KESKI)) > 0.5:
		t._vika("tynnyri ei palannut harjalle")
	await t._lahikuva("_27_lopuksi", pg.call(-3.0, 33.0, 2.4), pg.call(1.5, 26.0, 0.8), 50.0)
