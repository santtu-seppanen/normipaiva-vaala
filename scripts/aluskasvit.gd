extends Node3D
## Metsän aluskasvillisuus kameran ympärillä: mustikkaa, puolukkaa, kanervaa, heinää, saniaisia ja kaatuneita oksia (V-987).
## Metsäsolmun (forest.gd) lapsi: `Aluskasvit.lisaa(metsa, maa, kelpaa)`. Laji määräytyy lähimmän puun mukaan (kuusen alla
## mustikka, männyn alla puolukka ja kanerva, koivun alla heinä), ja kasvi kasvaa vain puun lähellä, joten aukiot, tiet ja
## pihat pysyvät puhtaina. Kuorma on rajattu: kolme piirtokutsua ja enintään noin 30 000 kolmiota, ei varjoja.
##
## Kasvit ovat N x N ruudun (RUUTU m) taulukossa, joka kiertyy kameran mukana: vain reunan uudet ruudut lasketaan (yksi ruudussa).
## Paikka arvotaan ruudun tunnuksesta, joten samat kasvit ovat aina samoissa paikoissa.

const B := preload("res://scripts/build.gd")
const RUUTU := 6.0
const VARPUJA := 36  # varpukortteja ruudussa
const SANIAISIA := 3
const OKSIA := 1
const PUUN_LAHELLA := 2.6  # m rungosta
const RUNGON_VIERESSA := 0.3
const KORKEALLA := 22.0  # kamera näin paljon maan yllä (kopteri, torni): kasveja ei piirretä
enum { PINE, SPRUCE, BIRCH, ASPEN, BUSH }  # forest.gd
## Kuvakartan ruudut (tools/luonto/varvut.py), siirto vasemmasta yläkulmasta.
const MUSTIKKA := [Vector2(0.0, 0.0), Vector2(0.5, 0.0)]
const PUOLUKKA := Vector2(0.0, 0.25)
const HEINA := [Vector2(0.5, 0.25), Vector2(0.0, 0.5)]
const KANERVA := Vector2(0.5, 0.5)

static var _verkot := {}
static var _aineet := {}

var _metsa: Node3D
var _maa: Callable  # (x, z) -> maan korkeus metsän kehyksessä
var _kelpaa: Callable  # (x, z) -> onko kohta metsänpohjaa
var _n := 7
var _mm: Array[MultiMesh] = []  # varvut, saniaiset, oksat
var _nodet: Array[MultiMeshInstance3D] = []
var _ruudut := {}  # paikka taulukossa (Vector2i) -> ruutu, jonka kasvit siinä ovat
var _tyhja := PackedByteArray()
var _puut := {}  # ruutu -> [indeksi, ...] niiden lohkojen puista, joissa on käyty
var _lohkot := {}
var _jono: Array[Vector2i] = []
var _viime := Vector2i(1 << 20, 0)
var _laikut := FastNoiseLite.new()


## Kasvit metsään. maa ja kelpaa metsäsolmun kehyksessä. Matalin laatutaso jättää kasvit pois.
static func lisaa(metsa: Node3D, maa: Callable, kelpaa: Callable) -> void:
	if int(Settings.get_v("quality")) == 0 or metsa.count == 0:
		return
	var a := new()
	a.name = "Aluskasvit"
	a._metsa = metsa
	a._maa = maa
	a._kelpaa = kelpaa
	a._n = 5 if int(Settings.get_v("quality")) == 1 else 7
	metsa.add_child(a)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # myös päävalikon takana (forest.gd)
	_laikut.seed = 1987
	_laikut.frequency = 0.11


func _ready() -> void:
	set_meta("ground", true)
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _verkko(k)
		mm.instance_count = _n * _n * [VARPUJA, SANIAISIA, OKSIA][k]
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _aine(k, _n * RUUTU * 0.5 - RUUTU * 0.5)
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_meta("ground", true)
		add_child(mmi)
		_mm.append(mm)
		_nodet.append(mmi)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := _metsa.to_local(cam.global_position)
	var c := Vector2i(floori(p.x / RUUTU), floori(p.z / RUUTU))
	if c != _viime:
		_viime = c
		_jono.clear()
		var nakyy: bool = p.y - float(_maa.call(p.x, p.z)) < KORKEALLA
		for m in _nodet:
			m.visible = nakyy
			m.custom_aabb = AABB(Vector3((c.x - _n / 2) * RUUTU, p.y - 40.0, (c.y - _n / 2) * RUUTU), Vector3(_n * RUUTU, 60.0, _n * RUUTU))
		if not nakyy:
			return
		for j in range(-(_n / 2), _n / 2 + 1):
			for i in range(-(_n / 2), _n / 2 + 1):
				var r := c + Vector2i(i, j)
				if _ruudut.get(Vector2i(posmod(r.x, _n), posmod(r.y, _n))) != r:
					_jono.append(r)
		_jono.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - c).length_squared() < (b - c).length_squared())
	for _i in mini(_jono.size(), 6 if _jono.size() > _n * 2 else 1):  # kameran hyppy: täytetään nopeammin
		_tee_ruutu(_jono.pop_front())


## Puut ruuduittain siitä metsän lohkosta, jossa ruutu on (kerran lohkoa kohti).
func _puut_ruudussa(r: Vector2i) -> Array:
	var koko: float = _metsa.near_chunk
	var o: Vector2 = _metsa.origin
	for q: Vector2 in [Vector2(r) * RUUTU, Vector2(r + Vector2i.ONE) * RUUTU, Vector2(r.x + 1, r.y) * RUUTU, Vector2(r.x, r.y + 1) * RUUTU]:
		var k := Vector2i(floori((q.x - o.x) / koko), floori((q.y - o.y) / koko))
		if _lohkot.has(k) or k.x < 0 or k.y < 0 or k.x >= _metsa.nnx or k.y >= _metsa.nnz:
			continue
		_lohkot[k] = true
		var d: PackedFloat32Array = _metsa.data_a
		for sp in _metsa.SPECIES:
			var v: Vector2i = _metsa._range(_metsa.near_tab, k.y * _metsa.nnx + k.x, sp)
			for t in range(v.x, v.x + v.y):
				if d[t * 4 + 3] <= 0.0:
					continue  # raivattu
				var pr := Vector2i(floori(d[t * 4] / RUUTU), floori(d[t * 4 + 2] / RUUTU))
				if not _puut.has(pr):
					_puut[pr] = []
				(_puut[pr] as Array).append(Vector3(d[t * 4], sp, d[t * 4 + 2]))
	return _puut.get(r, [])


func _tee_ruutu(r: Vector2i) -> void:
	var paikka := Vector2i(posmod(r.x, _n), posmod(r.y, _n))
	_ruudut[paikka] = r
	var alku := paikka.y * _n + paikka.x
	var puut: Array = []
	for j in range(-1, 2):
		for i in range(-1, 2):
			puut.append_array(_puut_ruudussa(r + Vector2i(i, j)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r)
	var n := [0, 0, 0]
	if not puut.is_empty():
		for yritys in VARPUJA * 2:
			var x := (r.x + rng.randf()) * RUUTU
			var z := (r.y + rng.randf()) * RUUTU
			var a := rng.randf()
			var b := rng.randf()
			var kierto := rng.randf() * TAU
			if n[0] >= VARPUJA:
				break
			var lahin := PUUN_LAHELLA * PUUN_LAHELLA
			var laji := -1
			for t: Vector3 in puut:
				var dd := (t.x - x) * (t.x - x) + (t.z - z) * (t.z - z)
				if dd < lahin:
					lahin = dd
					laji = int(t.y)
			if laji < 0 or lahin < RUNGON_VIERESSA * RUNGON_VIERESSA or not _kelpaa.call(x, z):
				continue
			var laikku := _laikut.get_noise_2d(x, z)  # laikuittain: mustikkaa, puolukkaa ja paljaita kohtia
			if laikku < -0.32 + 0.2 * a:
				continue
			var y: float = _maa.call(x, z)
			var ruutu := _laji(laji, laikku, a, b)
			var kanta := _kanta(x, z, y, kierto)
			var k: float = rng.randf_range(0.75, 1.2) * (1.1 if laji == SPRUCE else 1.0)
			_aseta(0, alku, n, Transform3D(kanta.scaled(Vector3(k, k * rng.randf_range(0.8, 1.15), k)), Vector3(x, y - 0.05, z)), ruutu, b, a)
			# Saniainen kosteaan kohtaan kuusen ja lehtipuun alle, oksa sinne tänne.
			if n[1] < SANIAISIA and laji != PINE and laikku > 0.12 and a > 0.86:
				_aseta(1, alku, n, Transform3D(_kanta(x, z, y, kierto + 1.0) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.15)), Vector3(x, y - 0.02, z)), Vector2.ZERO, b, a)
			elif n[2] < OKSIA and a < 0.03 and laji != BUSH:
				_aseta(2, alku, n, Transform3D(_kanta(x, z, y, kierto) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.3)), Vector3(x, y + 0.01, z)), Vector2.ZERO, b, a)
	for l in 3:
		var kpl: int = [VARPUJA, SANIAISIA, OKSIA][l]
		for i in range(n[l], kpl):
			_mm[l].set_instance_transform(alku * kpl + i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))


func _aseta(l: int, alku: int, n: Array, t: Transform3D, ruutu: Vector2, savy: float, vaihe: float) -> void:
	var i: int = alku * [VARPUJA, SANIAISIA, OKSIA][l] + n[l]
	_mm[l].set_instance_transform(i, t)
	_mm[l].set_instance_custom_data(i, Color(ruutu.x, ruutu.y, savy, vaihe))
	n[l] += 1


static func _laji(puu: int, laikku: float, a: float, b: float) -> Vector2:
	match puu:
		SPRUCE:
			return PUOLUKKA if a < 0.14 else (HEINA[0] if a < 0.2 else MUSTIKKA[int(b * 1.999)])
		PINE:
			if laikku > 0.05:
				return MUSTIKKA[int(b * 1.999)] if a < 0.7 else PUOLUKKA
			return KANERVA if a < 0.35 else PUOLUKKA
		BUSH:
			return HEINA[int(b * 1.999)]
	return HEINA[int(b * 1.999)] if a < 0.5 else MUSTIKKA[int(b * 1.999)]


## Kanta maan kaltevuuden mukaan, kierto pystyakselin ympäri.
func _kanta(x: float, z: float, y: float, kierto: float) -> Basis:
	var ylos := Vector3(y - float(_maa.call(x + 0.5, z)), 0.5, y - float(_maa.call(x, z + 0.5))).normalized()
	return Basis(Quaternion(Vector3.UP, ylos)) * Basis(Vector3.UP, kierto)


static func _aine(k: int, kauas: float) -> ShaderMaterial:
	var avain := "%d/%.0f" % [mini(k, 1) if k < 2 else 2, kauas]
	if not _aineet.has(avain):
		if k < 2:
			_aineet[avain] = B.shader_mat("res://shaders/varvut.gdshader", {"kartta": load("res://assets/luonto/varvut.webp"), "kauas": kauas})
		else:
			_aineet[avain] = B.shader_mat("res://shaders/karike_oksa.gdshader", {"kaarna": load("res://assets/puut/kaarna_kuusi.jpg"), "kauas": kauas})
	return _aineet[avain]


static func _verkko(k: int) -> Mesh:
	if not _verkot.has(k):
		_verkot[k] = [_kortit, _saniainen, _oksa][k].call()
	return _verkot[k]


## Mätäs: kuusi pientä korttia (0,46 x 0,36 m) eri kohdissa, kulmissa ja kallistuksissa, kukin eri kohdasta ruutua. Ristikkäiset
## kortit näkyivät yläviistosta X-kuvioina.
static func _kortit() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 6:
		var a := i * 2.4 + 0.4
		var d := 0.27 * sqrt(i / 5.0)
		var keski := Vector3(cos(a) * d, 0.0, sin(a) * d)
		var k := i * 1.13 + 0.3
		var r := Vector3(cos(k), 0, sin(k)) * 0.23
		var ulos := Vector3(-sin(k), 0, cos(k)) * (0.11 if i % 2 else -0.11)
		var yla := ulos + Vector3(0, 0.33, 0)
		var u0 := 0.002 + 0.21 * fposmod(i * 0.41, 1.0)
		var u1 := u0 + 0.286
		if i % 3 == 1:
			var v := u0
			u0 = u1
			u1 = v
		var kulmat := [[keski - r, Vector2(u0, 0.249)], [keski + r, Vector2(u1, 0.249)], [keski + yla + r * 1.05, Vector2(u1, 0.024)], [keski + yla - r * 1.05, Vector2(u0, 0.024)]]
		for q: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(kulmat[q][1])
			st.add_vertex(kulmat[q][0])
	return st.commit()


## Saniainen: seitsemän lehteä suppilona, kärjet kaartuvat alas (0,75 m).
static func _saniainen() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in 7:
		var a := TAU * i / 7.0 + 0.25 * sin(i * 2.3)
		var ulos := Vector3(cos(a), 0, sin(a))
		var sivu := Vector3(-sin(a), 0, cos(a)) * 0.115
		var o := Vector2((i % 2) * 0.5, 0.75 + (i / 2 % 2) * 0.125)
		var pit := 0.72 + 0.1 * sin(i * 1.7)
		var p := Vector3.ZERO
		var kulma := 1.15
		var rivit := []
		for s in 5:
			rivit.append([p, s / 4.0, Vector3(0, 0.03 * sin(PI * s / 4.0), 0)])
			p += (ulos * cos(kulma) + Vector3.UP * sin(kulma)) * pit / 4.0
			kulma -= 0.42
		for s in 4:
			var kulmat := []
			for e: Array in [[s, -1.0], [s, 1.0], [s + 1, 1.0], [s + 1, -1.0]]:
				var rv: Array = rivit[e[0]]
				kulmat.append([rv[0] + sivu * e[1] + rv[2], o + Vector2(0.002 + 0.496 * rv[1], 0.0625 + 0.06 * e[1])])
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_uv(kulmat[q][1])
				st.add_vertex(kulmat[q][0])
	return st.commit()


## Kaatunut oksa: käyrä runko ja kaksi haaraa viisikulmaisina kartioina, päät umpinaiset.
static func _oksa() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var putki := func(pisteet: Array, r0: float, r1: float) -> void:
		for i in pisteet.size() - 1:
			var p0: Vector3 = pisteet[i]
			var p1: Vector3 = pisteet[i + 1]
			var d := (p1 - p0).normalized()
			var s := d.cross(Vector3.UP).normalized()
			var u := s.cross(d)
			var ra := lerpf(r0, r1, float(i) / (pisteet.size() - 1))
			var rb := lerpf(r0, r1, float(i + 1) / (pisteet.size() - 1))
			for k in 5:
				var n0 := s * cos(TAU * k / 5.0) + u * sin(TAU * k / 5.0)
				var n1 := s * cos(TAU * (k + 1) / 5.0) + u * sin(TAU * (k + 1) / 5.0)
				for v: Array in [[p0 + n0 * ra, n0, k, i], [p1 + n1 * rb, n1, k + 1, i + 1], [p1 + n0 * rb, n0, k, i + 1],
						[p0 + n0 * ra, n0, k, i], [p0 + n1 * ra, n1, k + 1, i], [p1 + n1 * rb, n1, k + 1, i + 1]]:
					st.set_normal(v[1])
					st.set_uv(Vector2(v[2] / 5.0, v[3] * 0.4))
					st.add_vertex(v[0])
	putki.call([Vector3(-0.75, 0.03, 0), Vector3(-0.3, 0.05, 0.05), Vector3(0.2, 0.05, 0.0), Vector3(0.75, 0.03, 0.12)], 0.034, 0.01)
	putki.call([Vector3(-0.1, 0.05, 0.03), Vector3(0.15, 0.13, 0.25), Vector3(0.4, 0.1, 0.5)], 0.016, 0.004)
	putki.call([Vector3(0.25, 0.05, 0.0), Vector3(0.45, 0.09, -0.2)], 0.012, 0.004)
	return st.commit()
