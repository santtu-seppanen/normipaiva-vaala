extends RefCounted
## Oulujärven lava (Vaalan Karhun tanssilava 1977–2010) ulkoa ja sisältä valokuvien ja ilmakuvan mukaan.
## Esikuvat (vain malliksi, ei pelissä): Kalevan galleria "Oulujärven lava rapistuu" 12.8.2009 (julkisivu, sali, juliste- ja nauhaikkunat,
## järvenpuoleinen huone) ja MML:n ortokuva 2010 (pohja, harja ja siivet). Mitat laskettu niistä: docs/pelin-sisalto.md "Oulujärven lava".
## Kehys: origo rakennuksen keskellä harjan alla (tie.json lava.x, lava.z), -Z = pihan ja portin puoli, +X = järvi idässä, y = 0
## lattian runko (lattian pinta LATTIA_Y). Kehys on kääntynyt kartan suhteen KULMA (kehys()). Tanssipeli (lava_game.gd) käyttää samaa
## kehystä ja alla olevia paikkoja.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const PINTA := preload("res://shaders/lavapinta.gdshader")
const PARKETTI := preload("res://shaders/sali_lattia.gdshader")

const KULMA := 0.2862  # 16,4° (ortokuva 2010)
const LATTIA_Y := 0.06
const HARJA := 5.6     # katon yläpinta harjalla (x = 0)
const KATTO_P := 0.20  # katon paksuus: otsalauta
const SEINA_P := 0.16

## Seinien ulkopinnat: pohja myötäpäivään luoteiskulmasta (metsän raivaus, kartat, törmäys).
const POHJA := [Vector2(-23.1, -17.4), Vector2(-16.1, -17.4), Vector2(-16.1, -24.7), Vector2(0, -24.7), Vector2(0, -25.7), Vector2(7.0, -25.7),
	Vector2(7.0, -17.4), Vector2(15.0, -17.4), Vector2(15.0, -1.7), Vector2(23.0, -1.7), Vector2(23.0, 13.9), Vector2(16.0, 13.9),
	Vector2(16.0, 21.4), Vector2(-7.6, 21.4), Vector2(-7.6, 13.9), Vector2(-23.1, 13.9)]
const OVI := Vector2(8.7, -17.4)   # punaiset pariovet pohjoisseinässä eteissiiven kulmassa
const OVI_L := 2.8

## Sisätilan paikat (lava_game.gd ja vaala.gd).
const LAVA_ST := Vector3(-8.0, 0, -20.6)      # esiintymislavan keskipiste, yleisö +Z
const TANSSI := Vector3(-8.0, LATTIA_Y, -4.5) # pelaajan parin paikka tanssipuolella
const DISKO := Vector3(9.8, 0.08, 6.4)        # ja diskossa
const DJ := Vector3(8.0, 0.36, 15.6)          # kopin takana seisoja 0,9 m etelään
const BAARI := Vector3(-21.0, 0, -4.5)        # tiskin keskikohta, asiakkaat +X-puolella
const SALI := Rect2(-22.9, -17.2, 22.7, 30.9) # tanssipuoli harjan länsipuolella (x, z)
const DISKOSALI := Rect2(0.2, -1.5, 22.6, 15.2)
const TOLPAT := [Vector2(-16.0, -9.6), Vector2(-16.0, -1.7), Vector2(-16.0, 6.1), Vector2(0, -9.6), Vector2(7.5, -9.6)]
## Penkit: [keskikohta, pituus, etusuunta (istujan kasvot), 1 = sininen selkänoja].
const PENKIT := [[Vector2(-0.55, 2.4), 3.0, Vector2(-1, 0)], [Vector2(-0.55, 6.2), 3.0, Vector2(-1, 0)], [Vector2(-0.55, 10.0), 3.0, Vector2(-1, 0)],
	[Vector2(-4.6, 13.2), 3.0, Vector2(0, -1), 1], [Vector2(-9.0, 13.2), 3.0, Vector2(0, -1), 1], [Vector2(-13.4, 13.2), 3.0, Vector2(0, -1), 1],
	[Vector2(-22.5, 5.5), 3.0, Vector2(1, 0)], [Vector2(-22.5, 9.5), 3.0, Vector2(1, 0)], [Vector2(14.3, -12.6), 3.0, Vector2(-1, 0), 1],
	[Vector2(14.3, -8.6), 3.0, Vector2(-1, 0), 1]]
const NARIKKA := [2.0, 5.2, 1.0, 2.05]  # luukku saliin: x0, x1, y0, y1
const KOJUT := [Vector2(7431.7, -5056.8), Vector2(7443.5, -5056.8)]  # pihan kopit kartalla (ortokuva 2010): käymälä ja grillikioski
const PIHA := [Vector2(7410.5, -5039.0), Vector2(7424, -5044.8), Vector2(7427, -5052.0), Vector2(7434.6, -5052.6), Vector2(7440.6, -5052.6), Vector2(7448, -5052.2),
	Vector2(7462, -5047.6), Vector2(7474, -5047.2), Vector2(7472, -5040), Vector2(7459, -5033.5), Vector2(7457.5, -5027), Vector2(7463, -5020), Vector2(7470, -5010),
	Vector2(7464, -5006), Vector2(7452, -5014), Vector2(7440, -5024), Vector2(7424, -5022), Vector2(7415, -5030.5), Vector2(7410.5, -5033.0)]  # sorapiha kartalla
const PENKKI_Y := 0.46 + LATTIA_Y

static var _m := {}
static var _piiri := PackedVector2Array()  # tekeillä olevan rakennuksen pohja: sisänurkan päättely (_seina)


## Rakennuksen kehys Vaalan solmussa: data = tie.json "lava", y = lattian korkeus.
static func kehys(lv: Dictionary, y := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, KULMA), Vector3(lv.x, y, lv.z))


## Pohja kartalla, reunat grow metriä ulompana.
static func pohja(lv: Dictionary, grow := 0.0) -> PackedVector2Array:
	var k := kehys(lv)
	var pts := PackedVector2Array()
	for p: Vector2 in POHJA:
		var q := k * Vector3(p.x, 0, p.y)
		pts.append(Vector2(q.x, q.z))
	if grow > 0.0:
		var g := Geometry2D.offset_polygon(pts, grow, Geometry2D.JOIN_ROUND)
		if not g.is_empty():
			return g[0]
	return pts


## Etäisyys seinistä (0 = sisällä).
static func etaisyys(poly: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var d := INF
	for i in poly.size():
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p))
	return d


# --- Materiaalit ----------------------------------------------------------------------------------------------------

static func _pinta(nimi: String, u: Dictionary) -> ShaderMaterial:
	if not _m.has(nimi):
		var m := ShaderMaterial.new()
		m.shader = PINTA
		for k: String in u:
			m.set_shader_parameter(k, u[k])
		_m[nimi] = m
	return _m[nimi]


static func _silea(nimi: String, c: Color, karheus := 0.8, metalli := 0.0, hehku := 0.0) -> StandardMaterial3D:
	if not _m.has(nimi):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic = metalli
		if hehku > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = hehku
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_m[nimi] = m
	return _m[nimi]


static func _harmaa() -> Material:  # haalistunut harmaa limilauta (kuva 2009)
	return _pinta("harmaa", {"vari": Color(0.44, 0.475, 0.50), "leveys": 0.125, "kuluma": 0.55})


static func _puna() -> Material:  # järven puoli: tumma punaruskea lauta (järvihuoneen kuvassa ikkunan takana)
	return _pinta("puna", {"vari": Color(0.40, 0.15, 0.11), "leveys": 0.125, "kuluma": 0.7})


static func _ovipuna() -> Material:
	return _pinta("ovipuna", {"vari": Color(0.38, 0.12, 0.10), "kulma": 90.0, "leveys": 0.115, "limi": 0.0, "rako": 0.06, "kuluma": 0.4})


static func _pelti() -> Material:
	return _pinta("pelti", {"vari": Color(0.62, 0.68, 0.73), "kulma": 90.0, "leveys": 0.13, "poimu": 1.0, "karheus": 0.5, "kuluma": 0.4})


static func _vino() -> Material:  # sisäpinta: maalaamaton vinolaudoitus koolausten välissä
	return _pinta("vino", {"vari": Color(0.62, 0.45, 0.26), "kulma": 45.0, "leveys": 0.10, "limi": 0.0, "syy": 1.0, "kuluma": 0.5})


static func _kattolauta() -> Material:
	return _pinta("kattolauta", {"vari": Color(0.46, 0.33, 0.20), "poikki": Vector3(0, 0, 1), "leveys": 0.10, "limi": 0.0, "syy": 1.0, "kuluma": 0.6})


## Höylätty puutavara: syyt palkin suuntaan (x = palkki x-suuntaan, z = z-suuntaan, y = tolppa).
static func _parru(suunta := "y") -> Material:
	var u := {"vari": Color(0.60, 0.44, 0.27), "leveys": 3.7, "rako": 0.0, "limi": 0.0, "syy": 1.0, "kuluma": 0.4}
	if suunta == "y":
		u["kulma"] = 90.0
	else:
		u["poikki"] = Vector3(0, 0.9, 1) if suunta == "x" else Vector3(1, 0.9, 0)
	return _pinta("parru" + suunta, u)


static func _valko() -> Material:
	return _silea("valko", Color(0.90, 0.90, 0.87), 0.75)


static func _valkoseina() -> Material:  # valkoiseksi maalattu levyseinä
	return _pinta("valkoseina", {"vari": Color(0.86, 0.84, 0.77), "kulma": 90.0, "leveys": 1.2, "rako": 0.008, "limi": 0.0, "kuluma": 0.35})


static func _tummaseina() -> Material:  # diskopuolen mustanruskea lauta
	return _pinta("tummaseina", {"vari": Color(0.16, 0.12, 0.11), "kulma": 90.0, "leveys": 0.12, "limi": 0.0, "kuluma": 0.4})


static func _betoni() -> Material:
	return _silea("betoni", Color(0.50, 0.50, 0.48), 0.95)


static func _musta() -> Material:
	return _silea("musta", Color(0.07, 0.07, 0.08), 0.6)


static func _teras() -> Material:
	return _silea("teras", Color(0.62, 0.63, 0.65), 0.4, 0.6)


# --- Perusosat ------------------------------------------------------------------------------------------------------

static func _laatikko(m: Muoto, c: Vector3, k: Vector3, mat: Material) -> void:
	var a := c - k / 2.0
	var b := c + k / 2.0
	for q: Array in [[Vector3.RIGHT, b.x], [Vector3.LEFT, a.x], [Vector3.UP, b.y], [Vector3.DOWN, a.y], [Vector3.BACK, b.z], [Vector3.FORWARD, a.z]]:
		var n: Vector3 = q[0]
		var v: float = q[1]
		var r: PackedVector3Array
		if n.x != 0.0:
			r = [Vector3(v, a.y, a.z), Vector3(v, b.y, a.z), Vector3(v, b.y, b.z), Vector3(v, a.y, b.z)]
		elif n.y != 0.0:
			r = [Vector3(a.x, v, a.z), Vector3(b.x, v, a.z), Vector3(b.x, v, b.z), Vector3(a.x, v, b.z)]
		else:
			r = [Vector3(a.x, a.y, v), Vector3(b.x, a.y, v), Vector3(b.x, b.y, v), Vector3(a.x, b.y, v)]
		_nelio(m, r, n, mat)


static func _nelio(m: Muoto, r: PackedVector3Array, n: Vector3, mat: Material) -> void:
	var o: Array = m._pinta(mat)
	var nn := (m.tf.basis * n).normalized()
	Muoto._kolmio(o, m.tf * r[0], m.tf * r[1], m.tf * r[2], nn, nn, nn)
	Muoto._kolmio(o, m.tf * r[0], m.tf * r[2], m.tf * r[3], nn, nn, nn)


## Palkki a -> b, leveys l vaakaan ja korkeus k pystyyn (yläpinta linjan a–b päällä).
static func _palkki(m: Muoto, a: Vector3, b: Vector3, l: float, k: float, mat: Material) -> void:
	var s := (b - a).cross(Vector3.UP).normalized() * l / 2.0
	var y := Vector3(0, -k, 0)
	var u := s.cross(b - a).normalized()
	if u.y < 0.0:
		u = -u
	_nelio(m, [a - s, b - s, b + s, a + s], u, mat)
	_nelio(m, [a - s + y, b - s + y, b + s + y, a + s + y], -u, mat)
	_nelio(m, [a + s, b + s, b + s + y, a + s + y], s, mat)
	_nelio(m, [a - s, b - s, b - s + y, a - s + y], -s, mat)
	_nelio(m, [a - s, a + s, a + s + y, a - s + y], a - b, mat)
	_nelio(m, [b - s, b + s, b + s + y, b - s + y], b - a, mat)


## Seinä a -> b (ulkopinnan linja, x ja z), ulos = ulkopuolen suunta. yla(t) = yläreunan korkeus, taitteet = kohdat, joissa yla taittuu.
## aukot: [t0, t1, y0, y1]. alla = sokkelin alareuna (0 = ei sokkelia).
static func _seina(m: Muoto, a: Vector2, b: Vector2, ulos: Vector2, yla: Callable, aukot: Array, ulko: Material, sisa: Material, taitteet := [], alla := -1.6) -> void:
	var len := a.distance_to(b)
	var d := (b - a) / len
	var pt := func(t: float, y: float, syv: float) -> Vector3:
		var q := a + d * t - ulos * syv
		return Vector3(q.x, y, q.y)
	var n := Vector3(ulos.x, 0, ulos.y)
	var ts: Array = [0.0, len]
	ts.append_array(taitteet)
	for k: Array in aukot:
		ts.append_array([k[0], k[1]])
	ts.sort()
	# Sisäpinta jatkuu sisänurkan yli (ei valorakoa), mutta ei ulkonurkassa eikä väliseinän päässä.
	var sisalla := func(q: Vector2) -> bool: return alla < 0.0 and _piiri.size() > 2 and Geometry2D.is_point_in_polygon(q - ulos * 0.08, _piiri)
	var jatko0 := SEINA_P if sisalla.call(a - d * 0.08) else 0.0
	var jatko1 := SEINA_P if sisalla.call(b + d * 0.08) else 0.0
	for i in ts.size() - 1:
		var t0: float = ts[i]
		var t1: float = ts[i + 1]
		if t1 - t0 < 0.001:
			continue
		var y := -0.05
		var omat := aukot.filter(func(k: Array) -> bool: return k[0] <= t0 + 0.001 and k[1] >= t1 - 0.001)
		omat.sort_custom(func(k: Array, q: Array) -> bool: return k[2] < q[2])
		var ylh := [yla.call(t0), yla.call(t1)]
		var valit: Array = []
		for k: Array in omat:
			valit.append([y, y, k[2], k[2]])
			y = k[3]
		valit.append([y, y, ylh[0], ylh[1]])
		for v: Array in valit:
			if v[2] - v[0] < 0.002 and v[3] - v[1] < 0.002:
				continue
			_nelio(m, [pt.call(t0, v[0], 0.0), pt.call(t1, v[1], 0.0), pt.call(t1, v[3], 0.0), pt.call(t0, v[2], 0.0)], n, ulko)
			var s0 := t0 - (jatko0 if i == 0 else 0.0)
			var s1 := t1 + (jatko1 if i == ts.size() - 2 else 0.0)
			_nelio(m, [pt.call(s0, v[0], SEINA_P), pt.call(s1, v[1], SEINA_P), pt.call(s1, v[3], SEINA_P), pt.call(s0, v[2], SEINA_P)], -n, sisa)
	var dv := Vector3(d.x, 0, d.y)
	for k: Array in aukot:
		var p := [pt.call(k[0], k[2], 0.0), pt.call(k[1], k[2], 0.0), pt.call(k[1], k[3], 0.0), pt.call(k[0], k[3], 0.0)]
		var q := [pt.call(k[0], k[2], SEINA_P), pt.call(k[1], k[2], SEINA_P), pt.call(k[1], k[3], SEINA_P), pt.call(k[0], k[3], SEINA_P)]
		var nn := [Vector3.UP, -dv, Vector3.DOWN, dv]
		for i in 4:
			_nelio(m, [p[i], p[(i + 1) % 4], q[(i + 1) % 4], q[i]], nn[i], _parru())
	if alla < 0.0:
		_nelio(m, [pt.call(0.03, alla, 0.03), pt.call(len - 0.03, alla, 0.03), pt.call(len - 0.03, -0.05, 0.03), pt.call(0.03, -0.05, 0.03)], n, _betoni())
		_nelio(m, [pt.call(0.0, -0.05, 0.0), pt.call(len, -0.05, 0.0), pt.call(len, -0.05, 0.05), pt.call(0.0, -0.05, 0.05)], Vector3.DOWN, ulko)


## Kattolape: piiri (x, z), y(x, z) = yläpinta. Vaalea pelti päällä, valkoinen otsalauta reunoilla, laudoitus alla.
static func _lape(m: Muoto, piiri: Array, y: Callable, otsat := []) -> void:
	var yl := PackedVector3Array()
	var al := PackedVector3Array()
	for q: Vector2 in piiri:
		yl.append(Vector3(q.x, y.call(q.x, q.y), q.y))
		al.append(yl[-1] - Vector3(0, KATTO_P, 0))
	var n := (yl[1] - yl[0]).cross(yl[2] - yl[1]).normalized()
	if n.y < 0.0:
		n = -n
	m.kansi(yl, n, _katto())
	m.kansi(al, -n, _kattolauta())
	for i in yl.size():
		if not otsat.is_empty() and not otsat[i]:
			continue
		var j := (i + 1) % yl.size()
		var e := yl[j] - yl[i]
		var u := Vector3(e.z, 0, -e.x).normalized()
		var kesk := (yl[i] + yl[j]) / 2.0 + u * 0.05
		if Geometry2D.is_point_in_polygon(Vector2(kesk.x, kesk.z), PackedVector2Array(piiri)):
			u = -u
		_nelio(m, [yl[i] + Vector3(0, 0.01, 0), yl[j] + Vector3(0, 0.01, 0), al[j], al[i]], u, _valko())


static func _katto() -> Material:
	return _pinta("katto", {"vari": Color(0.70, 0.75, 0.79), "poikki": Vector3(0, 0, 1), "leveys": 0.22, "poimu": 1.0, "karheus": 0.45, "kuluma": 0.5})


# --- Katon korkeus seinien kohdalla (yläpinta) ------------------------------------------------------------------------

static func _y_lansi(x: float, _z := 0.0) -> float:
	return HARJA + 0.118 * x


static func _y_etela(x: float, _z := 0.0) -> float:  # järvisiipi
	return HARJA - 0.037 * x


static func _y_ita(x: float, _z := 0.0) -> float:  # koillissiipi: jyrkempi harjalta 7 m, siitä lähes tasainen
	return HARJA - 0.193 * x if x < 7.0 else 4.25 - 0.03 * (x - 7.0)


static func _y_eteinen(x: float, _z := 0.0) -> float:  # päädyn jyrkkä itälape matalan eteisen päälle
	return maxf(HARJA - 0.43 * x, 3.12 - 0.03 * (x - 5.7))


# --- Ikkunat --------------------------------------------------------------------------------------------------------

## Matala nauhaikkuna yläseinässä: valkoinen kehys, tiheät punaruskeat pystypuitteet ja tumma lasi (kuva 2009).
static func _nauha(m: Muoto, lasit: Muoto, a: Vector2, d: Vector2, ulos: Vector2, k: Array) -> void:
	var pt := func(t: float, y: float, u: float) -> Vector3:
		var q := a + d * t + ulos * u
		return Vector3(q.x, y, q.y)
	var puite := _silea("puite", Color(0.36, 0.11, 0.08), 0.7)
	for y: float in [k[2] - 0.04, k[3] + 0.04]:
		_palkki(m, pt.call(k[0] - 0.09, y + 0.045, 0.02), pt.call(k[1] + 0.09, y + 0.045, 0.02), 0.05, 0.09, _valko())
	for t: float in [k[0] - 0.045, k[1] + 0.045]:
		_laatikko_d(m, pt.call(t, (k[2] + k[3]) / 2.0, 0.02), 0.09, k[3] - k[2] + 0.02, 0.05, d, _valko())
	var n := maxi(1, roundi((k[1] - k[0]) / 0.36))
	for i in n + 1:
		_laatikko_d(m, pt.call(lerpf(k[0] + 0.02, k[1] - 0.02, float(i) / n), (k[2] + k[3]) / 2.0, -0.06), 0.045, k[3] - k[2], 0.06, d, puite)
	_nelio(lasit, [pt.call(k[0], k[2], -0.07), pt.call(k[1], k[2], -0.07), pt.call(k[1], k[3], -0.07), pt.call(k[0], k[3], -0.07)], Vector3(ulos.x, 0, ulos.y), _lasi())


static func _lasi() -> Material:
	return _silea("lasi", Color(0.10, 0.13, 0.15, 0.42), 0.08)


## Laatikko seinän suuntaan: l seinää pitkin, k korkeus, s syvyys.
static func _laatikko_d(m: Muoto, c: Vector3, l: float, k: float, s: float, d: Vector2, mat: Material) -> void:
	_laatikko(m, c, Vector3(l, k, s) if absf(d.x) > 0.5 else Vector3(s, k, l), mat)


## Järvihuoneen ikkuna: 2 x 2 ruutua, punaruskeat puitteet, valkoinen vuorilauta ulkona.
static func _ruutu(m: Muoto, lasit: Muoto, a: Vector2, d: Vector2, ulos: Vector2, k: Array) -> void:
	var pt := func(t: float, y: float, u: float) -> Vector3:
		var q := a + d * t + ulos * u
		return Vector3(q.x, y, q.y)
	var puite := _silea("puite", Color(0.36, 0.11, 0.08), 0.7)
	var ky := (float(k[2]) + float(k[3])) / 2.0
	var kt := (float(k[0]) + float(k[1])) / 2.0
	for y: float in [k[2] - 0.04, k[3] + 0.04]:
		_laatikko_d(m, pt.call(kt, y, 0.02), k[1] - k[0] + 0.2, 0.09, 0.05, d, _valko())
	for t: float in [k[0] - 0.045, k[1] + 0.045]:
		_laatikko_d(m, pt.call(t, ky, 0.02), 0.09, k[3] - k[2] + 0.02, 0.05, d, _valko())
	for t: float in [k[0] + 0.03, kt, k[1] - 0.03]:
		_laatikko_d(m, pt.call(t, ky, -0.07), 0.055, k[3] - k[2], 0.06, d, puite)
	for y: float in [k[2] + 0.03, ky, k[3] - 0.03]:
		_laatikko_d(m, pt.call(kt, y, -0.07), k[1] - k[0], 0.055, 0.05, d, puite)
	_nelio(lasit, [pt.call(k[0], k[2], -0.08), pt.call(k[1], k[2], -0.08), pt.call(k[1], k[3], -0.08), pt.call(k[0], k[3], -0.08)], Vector3(ulos.x, 0, ulos.y), _lasi())


# --- Rakennus -------------------------------------------------------------------------------------------------------

## Koko lava solmuun root (kehys()). maa(x, z) = maan korkeus rakennuksen kehyksessä. Palauttaa {"ovet": [vasen, oikea] (saranat)}.
static func rakenna(root: Node3D, maa: Callable) -> Dictionary:
	var body := StaticBody3D.new()
	body.name = "LavanTormays"
	root.add_child(body)
	var kuori := Muoto.new()
	var lasit := Muoto.new()
	_piiri = PackedVector2Array(POHJA)
	_seinat(kuori, lasit, body)
	_piiri = PackedVector2Array()
	_katot(kuori)
	kuori.solmu(root, "LavanKuori")
	var lm := lasit.solmu(root, "LavanLasit")
	lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sisa := Muoto.new()
	_lattiat(sisa, body)
	_runko(sisa, body)
	_esiintymislava(sisa, body)
	_baari(sisa, body)
	_penkit(sisa)
	_narikka(sisa)
	sisa.solmu(root, "LavanSisus").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # katon alla: ei omaa varjoa auringosta
	var disko := Muoto.new()  # oma verkko: Compatibility-piirto laskee vain kahdeksan valoa verkkoa kohti
	_diskopuoli(disko, body)
	disko.solmu(root, "LavanDisko").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_varivalot(root)
	_sisakyltit(root)
	_diskomaalaukset(root)
	_ulkokyltit(root)
	_pihan_kalusteet(root, body, maa)
	for v: Array in [[Vector3(-8, 3.0, -11.0), 16.0], [Vector3(-9, 2.9, 5.0), 16.0], [Vector3(8, 3.0, -9.0), 13.0]]:
		var ol := OmniLight3D.new()
		ol.position = v[0]
		ol.omni_range = v[1]
		ol.light_energy = 0.9
		ol.light_color = Color(1.0, 0.86, 0.64)
		root.add_child(ol)
	return {"ovet": _ovet(root)}


static func _seinat(m: Muoto, l: Muoto, body: StaticBody3D) -> void:
	var P := KATTO_P - 0.03
	var N := Vector2(0, -1)
	var S := Vector2(0, 1)
	var E := Vector2(1, 0)
	var W := Vector2(-1, 0)
	var lansi := func(x: float) -> float: return _y_lansi(x) - P
	var etela := func(x: float) -> float: return _y_etela(x) - P
	var ita := func(x: float) -> float: return _y_ita(x) - P
	var h := _harmaa()
	var p := _puna()
	var v := _vino()
	# Etupääty: kirjainten alla kaksi pitkää nauhaikkunaa.
	var nauhat := [[2.6, 8.2, 1.85, 2.5], [9.3, 15.2, 1.85, 2.5]]
	_seina(m, Vector2(-16.1, -24.7), Vector2(0, -24.7), N, func(t: float) -> float: return lansi.call(-16.1 + t), nauhat, h, _musta())
	for k: Array in nauhat:
		_nauha(m, l, Vector2(-16.1, -24.7), Vector2(1, 0), N, k)
	# Päädyn itäpuoli eteisen yllä: poimupelti ja lappeen suuntainen yläikkuna.
	_ylaikkuna(m, l)
	# Eteissiipi: matala etuseinä ja nauhaikkuna, itäseinässä lippuluukku.
	_seina(m, Vector2(0, -25.7), Vector2(7.0, -25.7), N, func(_t: float) -> float: return 2.93, [[0.5, 6.4, 1.8, 2.45]], h, _valkoseina())
	_nauha(m, l, Vector2(0, -25.7), Vector2(1, 0), N, [0.5, 6.4, 1.8, 2.45])
	_seina(m, Vector2(0, -25.7), Vector2(0, -24.7), W, func(_t: float) -> float: return 2.93, [], h, _valkoseina())
	_seina(m, Vector2(7.0, -25.7), Vector2(7.0, -17.4), E, func(_t: float) -> float: return 2.93, [[4.6, 6.0, 1.05, 2.0]], h, _valkoseina())
	# Koillissiipi: pariovet, kaksi pientä nauhaikkunaa.
	var ov := [OVI.x - 7.0 - OVI_L / 2.0, OVI.x - 7.0 + OVI_L / 2.0, -0.05, 2.62]
	_seina(m, Vector2(7.0, -17.4), Vector2(15.0, -17.4), N, func(t: float) -> float: return ita.call(7.0 + t), [ov, [4.0, 6.1, 2.0, 2.62]], h, v)
	_nauha(m, l, Vector2(7.0, -17.4), Vector2(1, 0), N, [4.0, 6.1, 2.0, 2.62])
	_seina(m, Vector2(0, -17.4), Vector2(7.0, -17.4), N, func(t: float) -> float: return ita.call(t), [NARIKKA], h, _valkoseina(), [], 0.0)
	for q: Array in [[0.05, NARIKKA[0], 0.0, 2.95], [NARIKKA[1], 6.95, 0.0, 2.95], [NARIKKA[0], NARIKKA[1], 0.0, NARIKKA[2]], [NARIKKA[0], NARIKKA[1], NARIKKA[3], 2.95]]:
		_nelio(m, [Vector3(q[0], q[2], -17.42), Vector3(q[1], q[2], -17.42), Vector3(q[1], q[3], -17.42), Vector3(q[0], q[3], -17.42)], Vector3(0, 0, -1), _valkoseina())
	var it := [[1.6, 6.6, 1.95, 2.6], [8.2, 13.2, 1.95, 2.6]]
	_seina(m, Vector2(15.0, -17.4), Vector2(15.0, -1.7), E, func(_t: float) -> float: return ita.call(15.0), it, h, v)
	for k: Array in it:
		_nauha(m, l, Vector2(15.0, -17.4), Vector2(0, 1), E, k)
	# Järvisiipi: pohjoispääty (Karhun merkki), idässä ja etelässä isot ruutuikkunat ja ovi rantaan.
	_seina(m, Vector2(0, -1.7), Vector2(15.0, -1.7), N, func(t: float) -> float: return etela.call(t), [[4.2, 7.0, -0.05, 2.35]], _valkoseina(), _tummaseina(), [], 0.0)
	_seina(m, Vector2(15.0, -1.7), Vector2(23.0, -1.7), N, func(t: float) -> float: return etela.call(15.0 + t), [], h, _tummaseina())
	var ik: Array = []
	for t: float in [1.0, 2.35, 3.7, 5.05, 8.6, 9.95, 11.3, 12.65]:
		ik.append([t, t + 1.15, 0.95, 2.35])
	_seina(m, Vector2(23.0, -1.7), Vector2(23.0, 13.9), E, func(_t: float) -> float: return etela.call(23.0), ik + [[6.75, 7.95, -0.05, 2.15]], p, _tummaseina())
	for k: Array in ik:
		_ruutu(m, l, Vector2(23.0, -1.7), Vector2(0, 1), E, k)
	_laatikko(m, Vector3(22.95, 1.05, -1.7 + 7.35), Vector3(0.06, 2.2, 1.2), _ovipuna())
	var ie := [[1.0, 2.15, 0.95, 2.35], [2.4, 3.55, 0.95, 2.35], [4.4, 5.55, 0.95, 2.35]]
	_seina(m, Vector2(16.0, 13.9), Vector2(23.0, 13.9), S, func(t: float) -> float: return etela.call(16.0 + t), ie, p, _tummaseina())
	for k: Array in ie:
		_ruutu(m, l, Vector2(16.0, 13.9), Vector2(1, 0), S, k)
	_seina(m, Vector2(16.0, 13.9), Vector2(16.0, 21.4), E, func(_t: float) -> float: return etela.call(16.0), [], p, _tummaseina())
	var et := [[9.0, 13.5, 1.95, 2.6], [16.0, 21.0, 1.95, 2.6]]
	_seina(m, Vector2(-7.6, 21.4), Vector2(16.0, 21.4), S, func(t: float) -> float: return minf(lansi.call(-7.6 + t), etela.call(-7.6 + t)), et, p, _tummaseina(), [7.6])
	for k: Array in et:
		_nauha(m, l, Vector2(-7.6, 21.4), Vector2(1, 0), S, k)
	_seina(m, Vector2(-7.6, 13.9), Vector2(-7.6, 21.4), W, func(_t: float) -> float: return lansi.call(-7.6), [], p, _valkoseina())
	# Tanssipuolen etelä-, länsi- ja luoteisseinä.
	var es := [[2.0, 7.0, 1.9, 2.55]]
	_seina(m, Vector2(-23.1, 13.9), Vector2(-7.6, 13.9), S, func(t: float) -> float: return lansi.call(-23.1 + t), es, p, v)
	_nauha(m, l, Vector2(-23.1, 13.9), Vector2(1, 0), S, es[0])
	_seina(m, Vector2(-7.6, 13.9), Vector2(0, 13.9), S, func(t: float) -> float: return lansi.call(-7.6 + t), [], _valkoseina(), v, [], 0.0)
	var lw := [[2.0, 6.0, 1.75, 2.35], [21.0, 25.5, 1.75, 2.35]]
	_seina(m, Vector2(-23.1, -17.4), Vector2(-23.1, 13.9), W, func(_t: float) -> float: return lansi.call(-23.1), lw, h, v)
	for k: Array in lw:
		_nauha(m, l, Vector2(-23.1, -17.4), Vector2(0, 1), W, k)
	_seina(m, Vector2(-23.1, -17.4), Vector2(-16.1, -17.4), N, func(t: float) -> float: return lansi.call(-23.1 + t), [], h, v)
	_seina(m, Vector2(-16.1, -24.7), Vector2(-16.1, -17.4), W, func(_t: float) -> float: return lansi.call(-16.1), [], h, _musta())
	_seina(m, Vector2(0.0, -24.7), Vector2(0.0, -17.4), E, func(_t: float) -> float: return HARJA - P, [], _valkoseina(), _musta(), [], 0.0)
	# Väliseinä harjan alla: tanssipuoli lännessä valkoinen, disko idässä musta.
	_seina(m, Vector2(0.0, -1.7), Vector2(0.0, 21.4), W, func(_t: float) -> float: return HARJA - P, [], _valkoseina(), _tummaseina(), [], 0.0)
	# Nurkkalaudat.
	for q: Array in [[-16.1, -24.7, 3.5], [0.0, -25.7, 2.9], [7.0, -25.7, 2.9], [15.0, -17.4, 3.85], [23.0, -1.7, 4.55], [23.0, 13.9, 4.55], [16.0, 21.4, 4.8], [-7.6, 21.4, 4.5],
			[-23.1, 13.9, 2.7], [-23.1, -17.4, 2.7]]:
		var sx := 1.0 if q[0] > 0.0 else -1.0
		var sz := 1.0 if q[1] > 0.0 else -1.0
		if q[0] == 0.0:
			sx = -1.0
		_laatikko(m, Vector3(q[0] - sx * 0.04, q[2] / 2.0, q[1] + sz * 0.015), Vector3(0.14, q[2] + 0.06, 0.05), _valko())
		_laatikko(m, Vector3(q[0] + sx * 0.015, q[2] / 2.0, q[1] - sz * 0.04), Vector3(0.05, q[2] + 0.06, 0.14), _valko())
	# Törmäys: ulkoseinät, pariovilla syvennys (sisään mennään E:llä).
	for i in POHJA.size():
		var a: Vector2 = POHJA[i]
		var b: Vector2 = POHJA[(i + 1) % POHJA.size()]
		var c := (a + b) / 2.0
		var pit := a.distance_to(b)
		body.add_child(B.box_shape(Vector3(pit, 4.5, 0.3) if absf(a.x - b.x) > 0.01 else Vector3(0.3, 4.5, pit), Vector3(c.x, 1.4, c.y)))


## Päädyn itäpuolen poimupelti ja lappeen suuntainen yläikkuna matalan eteisen katon yllä (kuva 2009).
static func _ylaikkuna(m: Muoto, l: Muoto) -> void:
	var z := -24.7
	var yk := func(x: float) -> float: return _y_eteinen(x) - KATTO_P + 0.02
	var x1 := 4.3
	var ik := 0.52
	var n := Vector3(0, 0, -1)
	_nelio(m, [Vector3(0, 2.9, z), Vector3(x1, 2.9, z), Vector3(x1, yk.call(x1) - ik, z), Vector3(0, yk.call(0.0) - ik, z)], n, _pelti())
	_nelio(m, [Vector3(x1, 2.9, z), Vector3(6.0, 2.9, z), Vector3(6.0, yk.call(6.0), z), Vector3(x1, yk.call(x1), z)], n, _pelti())
	_nelio(m, [Vector3(0, 0, z + SEINA_P), Vector3(6.0, 0, z + SEINA_P), Vector3(6.0, 2.95, z + SEINA_P), Vector3(0, 2.95, z + SEINA_P)], -n, _valkoseina())
	_nelio(l, [Vector3(0, yk.call(0.0) - ik, z + 0.05), Vector3(x1, yk.call(x1) - ik, z + 0.05), Vector3(x1, yk.call(x1), z + 0.05), Vector3(0, yk.call(0.0), z + 0.05)], n, _lasi())
	for i in 10:
		var x := x1 * i / 9.0 + (0.03 if i == 0 else 0.0)
		_laatikko(m, Vector3(x, yk.call(x) - ik / 2.0, z), Vector3(0.05, ik + 0.04, 0.06), _valko())
	_palkki(m, Vector3(0, yk.call(0.0) - ik + 0.03, z - 0.01), Vector3(x1, yk.call(x1) - ik + 0.03, z - 0.01), 0.05, 0.07, _valko())


static func _katot(m: Muoto) -> void:
	var o := 0.45
	_lape(m, [Vector2(-23.1 - o, -17.4 - o), Vector2(-16.1 - o, -17.4 - o), Vector2(-16.1 - o, -24.7 - o), Vector2(0, -24.7 - o), Vector2(0, 21.4 + o),
		Vector2(-7.6 - o, 21.4 + o), Vector2(-7.6 - o, 13.9 + o), Vector2(-23.1 - o, 13.9 + o)], _y_lansi, [1, 1, 1, 0, 1, 1, 1, 1])
	_lape(m, [Vector2(0, -24.7 - o), Vector2(5.7, -24.7 - o), Vector2(5.7, -17.4), Vector2(0, -17.4)], func(x: float, _z: float) -> float: return HARJA - 0.43 * x, [1, 0, 0, 0])
	_lape(m, [Vector2(5.65, -24.7 - o), Vector2(7.0 + o, -24.7 - o), Vector2(7.0 + o, -17.4), Vector2(5.65, -17.4)], func(x: float, _z: float) -> float: return 3.15 - 0.03 * (x - 5.65), [0, 1, 0, 0])
	_lape(m, [Vector2(-0.6, -25.7 - 0.6), Vector2(7.0 + o, -25.7 - 0.6), Vector2(7.0 + o, -24.6), Vector2(-0.6, -24.6)], func(_x: float, z: float) -> float: return 3.17 + 0.05 * (z + 24.6), [1, 1, 0, 1])
	_lape(m, [Vector2(0, -17.4), Vector2(7.0, -17.4), Vector2(7.0, -1.7), Vector2(0, -1.7)], func(x: float, _z: float) -> float: return HARJA - 0.193 * x, [1, 0, 0, 0])
	_lape(m, [Vector2(7.0, -17.4 - o), Vector2(15.0 + o, -17.4 - o), Vector2(15.0 + o, -1.7), Vector2(7.0, -1.7)], func(x: float, _z: float) -> float: return 4.25 - 0.03 * (x - 7.0), [1, 1, 0, 1])
	_lape(m, [Vector2(0, -1.7 - 0.2), Vector2(23.0 + o, -1.7 - 0.2), Vector2(23.0 + o, 13.9 + o), Vector2(16.0 + o, 13.9 + o), Vector2(16.0 + o, 21.4 + o), Vector2(0, 21.4 + o)], _y_etela, [1, 1, 1, 1, 1, 0])
	# Harjapelti ja syöksytorvet.
	_palkki(m, Vector3(0, HARJA + 0.05, -24.7 - o), Vector3(0, HARJA + 0.05, 21.4 + o), 0.34, 0.06, _silea("harjapelti", Color(0.70, 0.75, 0.79), 0.45, 0.2))
	for q: Vector2 in [Vector2(7.09, -25.4), Vector2(15.09, -17.1), Vector2(23.09, 13.6)]:
		m.tanko(Vector3(q.x, -0.02, q.y), Vector3(q.x, 2.95 if q.x < 8.0 else 3.8, q.y), 0.045, _valko(), -1.0, 10)


# --- Sisäpuoli ------------------------------------------------------------------------------------------------------

static func _lattiat(m: Muoto, body: StaticBody3D) -> void:
	if not _m.has("parketti"):
		var pm := ShaderMaterial.new()
		pm.shader = PARKETTI
		pm.set_shader_parameter("v1", Color(0.60, 0.44, 0.27))
		pm.set_shader_parameter("v2", Color(0.46, 0.32, 0.19))
		pm.set_shader_parameter("koko", 0.30)
		_m["parketti"] = pm
	for q: Array in [[-23.0, -17.3, -0.1, 13.8, _m["parketti"]], [-0.1, -17.3, 14.9, -1.7, _m["parketti"]], [0.0, -25.6, 6.9, -17.3, _silea("muovimatto", Color(0.42, 0.42, 0.38), 0.6)], [-16.0, -24.6, 0.0, -17.3, _musta()],
			[-7.5, 13.8, 0.0, 21.3, _betoni()]]:
		_nelio(m, [Vector3(q[0], LATTIA_Y, q[1]), Vector3(q[2], LATTIA_Y, q[1]), Vector3(q[2], LATTIA_Y, q[3]), Vector3(q[0], LATTIA_Y, q[3])], Vector3.UP, q[4])
	body.add_child(B.box_shape(Vector3(46, 0.4, 47), Vector3(0, -0.3, -2)))


## Kantava runko näkyvissä: tolpat vinotukineen, umpilaudoitetut palkit, niskat ja koolaukset, loisteputket tolppien väleissä.
static func _runko(m: Muoto, body: StaticBody3D) -> void:
	var pa := _parru()
	var vl := _pinta("palkkilauta", {"vari": Color(0.66, 0.48, 0.28), "kulma": 45.0, "leveys": 0.11, "limi": 0.0, "syy": 1.0, "kuluma": 0.3})
	var alapinta := func(x: float) -> float: return (_y_lansi(x) if x <= 0.0 else _y_ita(x)) - KATTO_P
	# Palkit harjan suuntaan nähden poikittain tolppajaolla, niskat niiden päällä.
	for z: float in [-9.6, -1.7, 6.1]:
		var a := Vector3(-22.9, alapinta.call(-22.9) - 0.17, z)
		var b := Vector3(-0.1, alapinta.call(-0.1) - 0.17, z)
		_palkki(m, a, b, 0.05, 0.50, vl)
		for y: float in [0.0, 0.42]:  # paarteet palkin ylä- ja alareunassa
			_palkki(m, a - Vector3(0, y, 0), b - Vector3(0, y, 0), 0.16, 0.09, _parru("x"))
	_palkki(m, Vector3(0.1, alapinta.call(0.1) - 0.17, -9.6), Vector3(7.0, alapinta.call(7.0) - 0.17, -9.6), 0.10, 0.45, _parru("x"))
	_palkki(m, Vector3(7.0, alapinta.call(7.0) - 0.17, -9.6), Vector3(14.9, alapinta.call(14.9) - 0.17, -9.6), 0.10, 0.45, _parru("x"))
	var x := -22.5
	while x < 14.8:
		if absf(x) > 0.3:
			_palkki(m, Vector3(x, alapinta.call(x), -17.2), Vector3(x, alapinta.call(x), 13.7 if x < 0.0 else -1.9), 0.05, 0.17, _parru("z"))
		x += 0.9
	# Esiintymislavan aukon ylitys.
	_palkki(m, Vector3(-16.0, 3.62, -17.3), Vector3(0, 3.62, -17.3), 0.16, 0.42, vl)
	_nelio(m, [Vector3(-16.0, 3.6, -17.32), Vector3(-0.1, 3.6, -17.32), Vector3(-0.1, alapinta.call(-0.1), -17.32), Vector3(-16.0, alapinta.call(-16.0), -17.32)], Vector3(0, 0, 1), _vino())
	for q: Vector2 in TOLPAT:
		var y: float = alapinta.call(q.x) - 0.17
		_laatikko(m, Vector3(q.x, y / 2.0, q.y), Vector3(0.20, y, 0.20), pa)
		_laatikko(m, Vector3(q.x, 0.30, q.y), Vector3(0.24, 0.48, 0.24), _valko())
		body.add_child(B.box_shape(Vector3(0.24, 3.0, 0.24), Vector3(q.x, 1.5, q.y)))
		for s: float in [-1.0, 1.0]:
			if absf(q.x) < 0.1 and s > 0.0 or q.x > 7.0:
				continue
			_vinotuki(m, Vector3(q.x, y - 1.15, q.y), Vector3(q.x + s * 0.95, y - 0.42 + s * 0.11, q.y), pa)
	# Koolaukset vinolaudoituksen päällä länsi- ja eteläseinässä.
	for i in 25:
		var z := -16.6 + i * 1.22
		if z > -0.2 or z < -8.8:
			_laatikko(m, Vector3(-22.88, 1.35, z), Vector3(0.10, 2.6, 0.05), pa)
	for i in 18:
		var kx := -22.4 + i * 1.24
		_laatikko(m, Vector3(kx, alapinta.call(kx) / 2.0, 13.68), Vector3(0.05, alapinta.call(kx), 0.10), pa)
	# Loisteputkivalaisimet palkkien alla.
	var kupu := _silea("lampparunko", Color(0.86, 0.86, 0.84), 0.5)
	var putki := _silea("loisteputki", Color(1.0, 0.97, 0.88), 0.4, 0.0, 1.6)
	for q: Array in [[-19.5, -9.6], [-12.0, -9.6], [-4.0, -9.6], [-19.5, 6.1], [-12.0, 6.1], [-4.0, 6.1], [3.6, -9.6], [11.0, -9.6]]:
		var y: float = alapinta.call(q[0]) - 0.17 - 0.62
		_laatikko(m, Vector3(q[0], y + 0.03, q[1]), Vector3(1.25, 0.05, 0.12), kupu)
		m.tanko(Vector3(q[0] - 0.59, y - 0.015, q[1]), Vector3(q[0] + 0.59, y - 0.015, q[1]), 0.016, putki, -1.0, 8)


static func _vinotuki(m: Muoto, a: Vector3, b: Vector3, mat: Material) -> void:
	var s := Vector3(0, 0, 0.04)
	var u := (b - a).cross(s).normalized() * 0.05
	for r: Array in [[u, u], [-u, -u]]:
		_nelio(m, [a - s + r[0], b - s + r[0], b + s + r[0], a + s + r[0]], r[0], mat)
	for sg: float in [-1.0, 1.0]:
		_nelio(m, [a + s * sg - u, b + s * sg - u, b + s * sg + u, a + s * sg + u], s * sg, mat)


## Esiintymislava päätysyvennyksessä: 1 m korkea koroke, etuhelma ja mustavalkoinen raitaverho takana (sali 2009: raidat).
static func _esiintymislava(m: Muoto, body: StaticBody3D) -> void:
	var st := LAVA_ST
	var kansi := _pinta("lavankansi", {"vari": Color(0.30, 0.22, 0.16), "poikki": Vector3(1, 0, 0), "leveys": 0.12, "limi": 0.0, "syy": 0.6, "kuluma": 0.6, "karheus": 0.7})
	var z0 := st.z - 3.0
	var z1 := st.z + 3.0
	_nelio(m, [Vector3(-15.9, 1.0, z0), Vector3(-0.1, 1.0, z0), Vector3(-0.1, 1.0, z1), Vector3(-15.9, 1.0, z1)], Vector3.UP, kansi)
	_laatikko(m, Vector3(-8.0, 0.97, z1 + 0.02), Vector3(15.8, 0.07, 0.05), _valko())
	body.add_child(B.box_shape(Vector3(15.8, 1.0, 6.0), st + Vector3(0, 0.5, 0)))
	var vm := _musta()
	var va := _silea("raitavalko", Color(0.86, 0.85, 0.80), 0.9)
	# Etuhelma: raidat 0,33 m.
	for i in 48:
		var x := -15.9 + i * 15.8 / 48.0
		_nelio(m, [Vector3(x, 0.06, z1), Vector3(x + 15.8 / 48.0, 0.06, z1), Vector3(x + 15.8 / 48.0, 0.94, z1), Vector3(x, 0.94, z1)], Vector3(0, 0, 1), vm if i % 2 == 0 else va)
	# Takaverho laskoksilla: joka toinen raita musta.
	var n := 88
	for i in n:
		var a := Vector3(-15.8 + 15.6 * i / n, 0, z0 + 0.12 + 0.06 * sin(i * PI / 2.0))
		var b := Vector3(-15.8 + 15.6 * (i + 1) / n, 0, z0 + 0.12 + 0.06 * sin((i + 1) * PI / 2.0))
		var yl := minf(3.95, _y_lansi(a.x) - 0.45)
		_nelio(m, [a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), b + Vector3(0, yl, 0), a + Vector3(0, yl, 0)], Vector3(-(b.z - a.z), 0, b.x - a.x), vm if (i / 4) % 2 == 0 else va)
	# Portaat lavalle oikealla.
	for i in 3:
		_laatikko(m, Vector3(-1.0, 0.125 + i * 0.25, z1 + 0.86 - i * 0.28), Vector3(1.2, 0.25 + 0.0, 0.28), kansi)
		if i > 0:
			_laatikko(m, Vector3(-1.0, i * 0.125, z1 + 0.86 - i * 0.28), Vector3(1.2, i * 0.25, 0.28), kansi)


## Baari länsiseinällä: tiskin etulevy vinoraidoin (sali 2009), kansi, hyllyt ja jakkarat.
static func _baari(m: Muoto, body: StaticBody3D) -> void:
	var c := BAARI
	var puu := _pinta("tiskipuu", {"vari": Color(0.42, 0.26, 0.16), "poikki": Vector3(1, 0, 0), "leveys": 0.12, "limi": 0.0, "syy": 1.0, "kuluma": 0.4, "karheus": 0.5})
	_laatikko(m, c + Vector3(0, 0.57, 0), Vector3(0.70, 1.03, 8.0), _silea("tiskirunko", Color(0.80, 0.78, 0.72), 0.7))
	_laatikko(m, c + Vector3(0.04, 1.12, 0), Vector3(0.95, 0.06, 8.2), puu)
	body.add_child(B.box_shape(Vector3(0.95, 1.15, 8.2), c + Vector3(0, 0.57, 0)))
	var x := c.x + 0.353
	for i in 27:  # vinot mustat raidat etulevyssä
		var z := c.z - 4.4 + i * 0.36
		var p := PackedVector2Array([Vector2(z, 0.08), Vector2(z + 0.18, 0.08), Vector2(z + 1.08, 1.07), Vector2(z + 0.90, 1.07)])
		for q: PackedVector2Array in Geometry2D.intersect_polygons(p, PackedVector2Array([Vector2(c.z - 4.0, 0.0), Vector2(c.z + 4.0, 0.0), Vector2(c.z + 4.0, 2.0), Vector2(c.z - 4.0, 2.0)])):
			var r := PackedVector3Array()
			for v in q:
				r.append(Vector3(x, v.y, v.x))
			m.kansi(r, Vector3.RIGHT, _musta())
	for k in 2:
		_laatikko(m, Vector3(-22.70, 1.5 + k * 0.48, c.z), Vector3(0.36, 0.045, 6.4), puu)
		for z: float in [-3.1, 0.0, 3.1]:
			_laatikko(m, Vector3(-22.72, 1.40 + k * 0.48, c.z + z), Vector3(0.30, 0.16, 0.04), puu)
	_laatikko(m, Vector3(-22.88, 1.55, c.z), Vector3(0.05, 1.5, 6.8), _silea("hyllytausta", Color(0.72, 0.70, 0.62), 0.7))
	for k in 5:
		var z := c.z - 3.2 + k * 1.6
		m.sorvi(Vector3(c.x + 0.92, LATTIA_Y, z), Vector3.UP, [Vector2(0, 0), Vector2(0.20, 0.0), Vector2(0.20, 0.012), Vector2(0.03, 0.03), Vector2(0.022, 0.05), Vector2(0.022, 0.70), Vector2(0.17, 0.72)], _teras(), 18)
		m.sorvi(Vector3(c.x + 0.92, LATTIA_Y + 0.72, z), Vector3.UP, [Vector2(0, 0), Vector2(0.17, 0), Vector2(0.185, 0.02), Vector2(0.18, 0.055), Vector2(0.14, 0.07), Vector2(0, 0.075)], _silea("jakkara", Color(0.52, 0.10, 0.09), 0.45), 18)


## Pitkät valkoiset lankkupenkit seinien vieressä (sali 2009).
static func _penkit(m: Muoto) -> void:
	for p: Array in PENKIT:
		var c: Vector2 = p[0]
		var l: float = p[1]
		var f: Vector2 = p[2]
		var d := Vector2(-f.y, f.x).abs()
		for s: float in [-0.115, 0.115]:
			_laatikko_d(m, Vector3(c.x + f.x * s, PENKKI_Y - 0.02, c.y + f.y * s), l, 0.04, 0.215, d, _valko())
		for t: float in [-l / 2.0 + 0.3, l / 2.0 - 0.3]:
			var q := c + d * t
			for s: float in [-0.17, 0.17]:
				_laatikko(m, Vector3(q.x + f.x * s, 0.26, q.y + f.y * s), Vector3(0.06, 0.40, 0.06), _valko())
			_laatikko_d(m, Vector3(q.x, PENKKI_Y - 0.075, q.y), 0.06, 0.07, 0.42, d, _valko())
			if p.size() > 3:  # selkänojan tolppa kallistuu 10 astetta taakse
				_palkki(m, Vector3(q.x - f.x * 0.23, 0.30, q.y - f.y * 0.23), Vector3(q.x - f.x * 0.335, 0.94, q.y - f.y * 0.335), 0.06, 0.05, _valko())
		if p.size() > 3:
			var sininen := _silea("penkkisini", Color(0.17, 0.22, 0.45), 0.7)
			for y: float in [0.66, 0.84]:
				var tk := 0.23 + (y - 0.30) * 0.164 - 0.035
				_laatikko_d(m, Vector3(c.x - f.x * tk, y, c.y - f.y * tk), l, 0.13, 0.024, d, sininen)


## Narikka eteissiivessä: tiski luukussa, tangot ja takit; ulkoseinässä lippuluukun hylly.
static func _narikka(m: Muoto) -> void:
	_laatikko(m, Vector3((NARIKKA[0] + NARIKKA[1]) / 2.0, NARIKKA[2] + 0.02, -17.32), Vector3(NARIKKA[1] - NARIKKA[0] + 0.1, 0.045, 0.62), _parru("x"))
	var varit := [Color(0.20, 0.24, 0.34), Color(0.42, 0.30, 0.18), Color(0.15, 0.15, 0.16), Color(0.55, 0.14, 0.14), Color(0.32, 0.38, 0.28), Color(0.62, 0.56, 0.44), Color(0.24, 0.34, 0.50)]
	for r in 2:
		var z := -19.4 - r * 1.7
		m.tanko(Vector3(0.5, 1.72, z), Vector3(6.5, 1.72, z), 0.017, _teras(), -1.0, 8)
		for x: float in [0.5, 3.5, 6.5]:
			m.tanko(Vector3(x, 0.05, z), Vector3(x, 1.72, z), 0.017, _teras(), -1.0, 8)
		for i in 26:
			if (i * 7 + r * 3) % 9 == 0:
				continue  # tyhjä naula
			var k: int = (i * 5 + r * 2) % 7
			_takki(m, Vector3(0.75 + i * 0.22, 1.66, z), 0.78 + 0.07 * ((i * 3) % 4), _silea("takki%d" % k, varit[k], 0.95), 0.07 * sin(i * 2.3))
	_laatikko(m, Vector3(7.06, 1.04, -20.4), Vector3(0.42, 0.04, 1.5), _valko())
	_nelio(m, [Vector3(6.2, 0.05, -21.6), Vector3(6.2, 0.05, -19.2), Vector3(6.2, 2.7, -19.2), Vector3(6.2, 2.7, -21.6)], Vector3.RIGHT, _vino())  # kopin takaseinä


## Takki henkarissa sivuttain tangolla (tanko x-suuntaan): hartiat z-suuntaan, hihat kupeilla.
static func _takki(m: Muoto, p: Vector3, l: float, mat: Material, kaanto: float) -> void:
	var tf := m.tf
	m.tf = tf * Transform3D(Basis(Vector3.UP, kaanto), p)
	var renkaat: Array = []
	for q: Array in [[-0.03, 0.05, 0.035], [-0.07, 0.17, 0.045], [-0.13, 0.215, 0.055], [-0.35, 0.20, 0.06], [-l, 0.235, 0.065]]:
		var ren := PackedVector3Array()
		for i in 10:
			var a := TAU * i / 10.0
			ren.append(Vector3(sin(a) * q[2], q[0], cos(a) * q[1]))
		renkaat.append(ren)
	m.loft(renkaat, mat)
	for s: float in [-1.0, 1.0]:
		m.tanko(Vector3(0, -0.13, s * 0.205), Vector3(0.01, -0.62, s * 0.25), 0.052, mat, 0.04, 8)
	m.tanko(Vector3(0, -0.04, 0), Vector3(0, 0.075, 0), 0.004, _teras(), -1.0, 5)
	m.tf = tf


## Diskopuoli järvihuoneessa: porrastetut istuintasot ikkunoiden alla (kuva 2009), penkit ja DJ:n koroke etelässä.
static func _diskopuoli(m: Muoto, body: StaticBody3D) -> void:
	var maali := _pinta("maalilattia", {"vari": Color(0.36, 0.16, 0.12), "poikki": Vector3(1, 0, 0), "leveys": 0.12, "limi": 0.0, "kuluma": 0.8, "karheus": 0.55})
	for q: Array in [[0.0, -1.7, 22.9, 13.8], [0.0, 13.8, 15.9, 21.3]]:
		_nelio(m, [Vector3(q[0], LATTIA_Y, q[1]), Vector3(q[2], LATTIA_Y, q[1]), Vector3(q[2], LATTIA_Y, q[3]), Vector3(q[0], LATTIA_Y, q[3])], Vector3.UP, maali)
	# Diskopuolen niskat ja aukkopalkki DJ:n syvennyksen edessä: tummaksi maalattu.
	var tumma := _silea("tummapuu", Color(0.13, 0.10, 0.09), 0.8)
	var x := 0.9
	while x < 22.7:
		_palkki(m, Vector3(x, _y_etela(x) - KATTO_P, -1.5), Vector3(x, _y_etela(x) - KATTO_P, 21.2 if x < 15.8 else 13.7), 0.05, 0.17, tumma)
		x += 0.9
	_palkki(m, Vector3(0.2, _y_etela(0.2) - KATTO_P - 0.17, 13.9), Vector3(15.9, _y_etela(15.9) - KATTO_P - 0.17, 13.9), 0.14, 0.45, tumma)
	for px: float in [3.6, 12.4]:
		_laatikko(m, Vector3(px, 2.4, 13.9), Vector3(0.18, 4.2, 0.18), tumma)
		body.add_child(B.box_shape(Vector3(0.2, 3.0, 0.2), Vector3(px, 1.5, 13.9)))
	var reuna := _silea("tasonreuna", Color(0.78, 0.74, 0.66), 0.8)
	for q: Array in [[19.6, 0.20], [21.2, 0.40]]:
		var x0: float = q[0]
		var y: float = q[1]
		_nelio(m, [Vector3(x0, y, -1.5), Vector3(22.8, y, -1.5), Vector3(22.8, y, 13.7), Vector3(x0, y, 13.7)], Vector3.UP, maali)
		_nelio(m, [Vector3(x0, 0, -1.5), Vector3(x0, 0, 13.7), Vector3(x0, y - 0.05, 13.7), Vector3(x0, y - 0.05, -1.5)], Vector3.LEFT, _tummaseina())
		_laatikko(m, Vector3(x0 + 0.03, y - 0.022, 6.1), Vector3(0.08, 0.05, 15.2), reuna)
	for z: float in [0.6, 4.0, 9.0, 12.0]:
		_laatikko(m, Vector3(22.35, 0.84, z), Vector3(0.42, 0.05, 2.4), _tummaseina())
		for s: float in [-1.0, 1.0]:
			_laatikko(m, Vector3(22.35, 0.61, z + s * 1.0), Vector3(0.36, 0.42, 0.06), _musta())
	# DJ:n koroke eteläsyvennyksessä.
	_laatikko(m, Vector3(8.0, 0.18, 17.6), Vector3(15.6, 0.36, 7.4), _tummaseina())
	_laatikko(m, Vector3(8.0, 0.34, 13.92), Vector3(15.6, 0.05, 0.08), reuna)
	body.add_child(B.box_shape(Vector3(15.6, 0.36, 7.4), Vector3(8.0, 0.18, 17.6)))
	_djkoppi(m, body)


## DJ-koppi: raidallinen etulevy, kaksi levysoitinta, mikseri ja kaiutinpinot kartioineen.
static func _djkoppi(m: Muoto, body: StaticBody3D) -> void:
	var c := DJ
	var va := _silea("raitavalko", Color(0.86, 0.85, 0.80), 0.9)
	var harmaa := _silea("laiteharmaa", Color(0.24, 0.24, 0.26), 0.4, 0.3)
	_laatikko(m, c + Vector3(0, 0.50, 0), Vector3(3.2, 1.0, 0.05), _musta())
	for s: float in [-1.0, 1.0]:
		_laatikko(m, c + Vector3(s * 1.58, 0.50, 0.35), Vector3(0.05, 1.0, 0.70), _musta())
	for i in 9:  # vinoraidat etulevyyn
		var x := -1.75 + i * 0.42
		for q: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x, 0.0), Vector2(x + 0.2, 0.0), Vector2(x + 0.75, 1.0), Vector2(x + 0.55, 1.0)]),
				PackedVector2Array([Vector2(-1.6, 0.0), Vector2(1.6, 0.0), Vector2(1.6, 1.0), Vector2(-1.6, 1.0)])):
			var r := PackedVector3Array()
			for v in q:
				r.append(c + Vector3(v.x, v.y, -0.028))
			m.kansi(r, Vector3.FORWARD, va)
	_laatikko(m, c + Vector3(0, 0.87, 0.36), Vector3(3.1, 0.04, 0.66), _musta())
	for s: float in [-1.0, 1.0]:  # levysoittimet
		var p := c + Vector3(s * 0.62, 0.89, 0.36)
		_laatikko(m, p + Vector3(0, 0.05, 0), Vector3(0.45, 0.10, 0.36), harmaa)
		m.sorvi(p + Vector3(-0.04, 0.10, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.155, 0.0), Vector2(0.16, 0.018), Vector2(0, 0.02)], _teras(), 28)
		m.sorvi(p + Vector3(-0.04, 0.121, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.15, 0.0), Vector2(0.15, 0.003), Vector2(0, 0.004)], _musta(), 28)
		m.sorvi(p + Vector3(-0.04, 0.125, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.05, 0.0), Vector2(0, 0.001)], _silea("levynetiketti", Color(0.80, 0.25, 0.20), 0.7), 16)
		m.tanko(p + Vector3(0.18, 0.13, -0.12), p + Vector3(0.09, 0.13, 0.08), 0.006, _teras(), -1.0, 6)
	_laatikko(m, c + Vector3(0, 0.94, 0.36), Vector3(0.30, 0.09, 0.34), harmaa)
	for i in 8:
		m.tanko(c + Vector3(-0.10 + 0.066 * (i % 4), 0.985, 0.28 + 0.10 * (i / 4)), c + Vector3(-0.10 + 0.066 * (i % 4), 1.005, 0.28 + 0.10 * (i / 4)), 0.012, va, -1.0, 8)
	for s: float in [-1.0, 1.0]:  # kaiutinpinot: basso alla, kaksi elementtiä ja torvi päällä
		for y: float in [0.0, 0.95]:
			var k := c + Vector3(s * 2.7, y, 0.35)
			_laatikko(m, k + Vector3(0, 0.465, 0), Vector3(0.90, 0.93, 0.70), _musta())
			for e: Array in ([[Vector2(0, 0.46), 0.36]] if y < 0.5 else [[Vector2(-0.2, 0.30), 0.19], [Vector2(0.2, 0.30), 0.19], [Vector2(0, 0.70), 0.11]]):
				var o: Vector2 = e[0]
				var ra: float = e[1]
				m.sorvi(k + Vector3(o.x, o.y, -0.352), Vector3.FORWARD, [Vector2(0, -0.10 * ra / 0.36 - 0.02), Vector2(ra * 0.3, -0.10 * ra / 0.36), Vector2(ra * 0.86, 0.0), Vector2(ra * 0.92, 0.012), Vector2(ra, 0.0)], harmaa, 24)
	body.add_child(B.box_shape(Vector3(6.4, 1.6, 0.75), c + Vector3(0, 0.8, 0.35)))


## Värilamppuköynnökset tolppien välissä tanssilattian yllä: pienet hehkuvat polttimot MultiMeshinä.
static func _varivalot(root: Node3D) -> void:
	var varit := [Color(1.0, 0.25, 0.2), Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 0.35), Color(0.3, 0.55, 1.0), Color(1.0, 0.5, 0.15)]
	var pallo := SphereMesh.new()
	pallo.radius = 0.032
	pallo.height = 0.075
	pallo.radial_segments = 8
	pallo.rings = 4
	var paikat: Array = [[], [], [], [], []]
	var johto := Muoto.new()
	var i := 0
	for v: Array in [[Vector3(-16.0, 2.95, -16.9), Vector3(-0.3, 4.1, -16.9)], [Vector3(-16.0, 2.95, -9.4), Vector3(0, 4.1, -1.9)], [Vector3(0, 4.1, -9.4), Vector3(-16.0, 2.95, -1.9)],
			[Vector3(-16.0, 2.95, -1.5), Vector3(-0.3, 4.1, 6.0)], [Vector3(-0.3, 4.1, -1.5), Vector3(-16.0, 2.95, 6.0)]]:
		var pts := []
		for k in 37:
			var t := k / 36.0
			var p: Vector3 = (v[0] as Vector3).lerp(v[1], t) - Vector3(0, 0.5 * 4.0 * t * (1.0 - t), 0)
			if k % 3 == 0:
				pts.append(p)
			if k > 0 and k < 36:
				paikat[i % 5].append(p - Vector3(0, 0.045, 0))
				i += 1
		johto.putki(pts, 0.006, _musta(), 5, 1)
	johto.solmu(root, "Valoköynnökset").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 5:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pallo
		mm.instance_count = paikat[k].size()
		for j in paikat[k].size():
			mm.set_instance_transform(j, Transform3D(Basis(), paikat[k][j]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _silea("varilamppu%d" % k, varit[k], 0.3, 0.0, 1.8)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)


static func _seinalle(n: Node3D, p: Vector3, ulos: Vector3) -> void:
	n.position = p + ulos * Kyltit.seinasta(n)
	n.rotation.y = atan2(ulos.x, ulos.z)


static func _sisakyltit(root: Node3D) -> void:
	var W := Vector3.LEFT
	# Julisteet ja makkaramaalaus sinisissä kahdeksankulmaisissa kehyksissä valkoisella väliseinällä (kuva 2009).
	var jul := [["HUMPPA-\nVEIKOT\n15.7.", Color(0.16, 0.30, 0.60), Color(1.0, 0.86, 0.25)], ["KESÄILLAN\nVALSSI", Color(0.92, 0.88, 0.76), Color(0.55, 0.10, 0.10)],
		[], ["NUORISO-\nDISKO", Color(0.10, 0.08, 0.14), Color(1.0, 0.35, 0.80)], ["JUHANNUS-\nTANSSIT", Color(0.20, 0.45, 0.25), Color(0.98, 0.95, 0.80)]]
	var m := Muoto.new()
	var sini := _silea("sinikehys", Color(0.10, 0.28, 0.58), 0.6)
	var levy := _silea("kehyslevy", Color(0.93, 0.93, 0.90), 0.7)
	for i in jul.size():
		var z := 0.9 + i * 2.55
		var k := Vector3(-0.17, 1.98, z)
		var uk := PackedVector2Array()
		var si := PackedVector2Array()
		for q: Vector2 in [Vector2(-0.52, -1.0), Vector2(0.52, -1.0), Vector2(0.84, -0.66), Vector2(0.84, 0.66), Vector2(0.52, 1.0), Vector2(-0.52, 1.0), Vector2(-0.84, 0.66), Vector2(-0.84, -0.66)]:
			uk.append(q)
			si.append(q - Vector2(signf(q.x) * 0.12, signf(q.y) * 0.12))
		var tausta := PackedVector3Array()
		for q in si:
			tausta.append(Vector3(k.x - 0.006, k.y + q.y, z + q.x))
		m.kansi(tausta, W, levy)
		for j in 8:
			var a := uk[j]
			var b := uk[(j + 1) % 8]
			var c := si[(j + 1) % 8]
			var d := si[j]
			var x := k.x - 0.025
			_nelio(m, [Vector3(x, k.y + a.y, z + a.x), Vector3(x, k.y + b.y, z + b.x), Vector3(x, k.y + c.y, z + c.x), Vector3(x, k.y + d.y, z + d.x)], W, sini)
			for e: Array in [[a, b], [c, d]]:
				var r: Vector2 = (e[0] + e[1]) / 2.0
				var nn := Vector3(0, r.y, r.x).normalized() * (1.0 if e[0] == a else -1.0)
				_nelio(m, [Vector3(x, k.y + e[0].y, z + e[0].x), Vector3(x, k.y + e[1].y, z + e[1].x), Vector3(k.x + 0.01, k.y + e[1].y, z + e[1].x), Vector3(k.x + 0.01, k.y + e[0].y, z + e[0].x)], nn, sini)
		if jul[i].is_empty():
			var kinkku := _makkaramaalaus()
			root.add_child(kinkku)
			kinkku.position = k + Vector3(-0.012, 0, 0)
			kinkku.rotation.y = -PI / 2.0
		else:
			_seinalle(Kyltit.juliste(root, jul[i][0], jul[i][1], jul[i][2], Vector2(1.0, 1.42), {"siemen": i + 3}), k + Vector3(-0.004, 0, 0), W)
	m.solmu(root, "Julistekehykset")
	# Mainoslevyt ja opasteet.
	var pohjoinen := Vector3(0, 0, -1)
	var kyl := func(t: String, pv: Color, tv: Color, rivi: float, font: int, p: Vector3, ulos: Vector3, o := {}) -> void:
		var opts := {"laji": Kyltit.PUU, "kuluma": 0.25}
		opts.merge(o, true)
		_seinalle(B.sign_plate(root, t, pv, tv, rivi, font, tv, o.get("fontti", "funkis"), opts), p, ulos)
	kyl.call("Vaalan Tekstiili Ky", Color(0.90, 0.89, 0.85), Color(0.62, 0.10, 0.10), 0.34, 52, Vector3(-19.6, 2.0, -17.24), Vector3(0, 0, 1), {"fontti": "cooper"})
	kyl.call("BAARI", Color(0.25, 0.12, 0.06), Color(1.0, 0.92, 0.7), 0.40, 50, Vector3(-22.86, 2.52, BAARI.z), Vector3.RIGHT, {"fontti": "cooper"})
	kyl.call("NARIKKA", Color(0.90, 0.89, 0.85), Color(0.12, 0.20, 0.40), 0.30, 42, Vector3(3.4, 2.25, -17.24), Vector3(0, 0, 1))
	kyl.call("MAKKARAA · KAHVIA · LIMUA", Color(0.92, 0.90, 0.82), Color(0.62, 0.10, 0.10), 0.26, 36, Vector3(-3.7, 2.55, 13.74), pohjoinen)
	var neon := B.sign_plate(root, "DISKO", Color(0.08, 0.04, 0.1), Color(1.0, 0.3, 0.9), 0.5, 72, Color(1.0, 0.2, 0.8), "neon", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 1})
	_seinalle(neon, Vector3(5.6, 2.75, -1.7), pohjoinen)
	var dj := B.sign_plate(root, "DJ", Color(0.04, 0.06, 0.1), Color(0.3, 1.0, 1.0), 0.6, 110, Color(0.2, 0.9, 1.0), "lihava", {"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 1})
	_seinalle(dj, DJ + Vector3(0, 0.52, -0.03), pohjoinen)


## Seinään maalattu kinkku, luu ja makkarat (makkaratiskin mainos, kuva 2009).
static func _makkaramaalaus() -> Node3D:
	var n := Node3D.new()
	var d := Kyltit.Piirros.new()
	var soikio := func(c: Vector2, r: Vector2, k: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for i in 24:
			q.append(c + Vector2(cos(TAU * i / 24.0) * r.x, sin(TAU * i / 24.0) * r.y).rotated(k))
		return q
	var luu := Color(0.93, 0.88, 0.74)
	d.alue(PackedVector2Array([Vector2(-0.30, -0.42), Vector2(-0.22, -0.48), Vector2(-0.02, -0.12), Vector2(-0.10, -0.06)]), luu)
	for q: Vector2 in [Vector2(-0.32, -0.44), Vector2(-0.23, -0.51)]:
		d.alue(soikio.call(q, Vector2(0.055, 0.055), 0.0), luu)
	d.alue(soikio.call(Vector2(-0.02, 0.16), Vector2(0.25, 0.37), -0.25), Color(0.38, 0.17, 0.10))
	d.alue(soikio.call(Vector2(0.03, 0.02), Vector2(0.15, 0.19), -0.25), Color(0.86, 0.42, 0.40))
	d.alue(soikio.call(Vector2(0.03, 0.02), Vector2(0.05, 0.06), 0.0), luu)
	d.alue(soikio.call(Vector2(0.24, 0.10), Vector2(0.075, 0.33), 0.0), Color(0.78, 0.14, 0.10))
	d.alue(soikio.call(Vector2(0.10, -0.33), Vector2(0.24, 0.075), 0.15), Color(0.82, 0.24, 0.14))
	for i in 3:
		d.alue(soikio.call(Vector2(0.38, -0.30 + i * 0.07), Vector2(0.075, 0.075), 0.0), Color(0.72, 0.16, 0.14) if i % 2 == 0 else Color(0.94, 0.66, 0.60))
	d.alue(soikio.call(Vector2(0.02, 0.58), Vector2(0.05, 0.11), 0.5), Color(0.36, 0.58, 0.24))
	d.alue(soikio.call(Vector2(0.12, 0.56), Vector2(0.05, 0.12), -0.35), Color(0.42, 0.64, 0.28))
	d.valmis(n)
	return n


## Diskon seinämaalaukset loistevärein: tähtiä, salamoita ja nuotteja mustalla laudalla.
static func _diskomaalaukset(root: Node3D) -> void:
	var varit := [Color(1.0, 0.25, 0.65), Color(0.25, 0.95, 0.95), Color(0.75, 1.0, 0.2), Color(1.0, 0.62, 0.1)]
	var tahti := PackedVector2Array()
	for i in 10:
		tahti.append(Vector2.from_angle(PI / 2.0 + TAU * i / 10.0) * (1.0 if i % 2 == 0 else 0.42))
	var salama := PackedVector2Array([Vector2(0.1, 1.0), Vector2(-0.45, -0.1), Vector2(-0.05, -0.1), Vector2(-0.25, -1.0), Vector2(0.45, 0.2), Vector2(0.05, 0.2), Vector2(0.4, 1.0)])
	var i := 0
	for q: Array in [[Vector3(0.17, 2.5, 1.2), 0.45, 0], [Vector3(0.17, 1.9, 4.0), 0.6, 1], [Vector3(0.17, 2.9, 6.6), 0.35, 0], [Vector3(0.17, 2.2, 9.2), 0.55, 0], [Vector3(0.17, 2.4, 11.9), 0.6, 1],
			[Vector3(10.0, 2.6, -1.53), 0.5, 0], [Vector3(13.2, 2.1, -1.53), 0.6, 1], [Vector3(16.6, 2.7, -1.53), 0.4, 0]]:
		var d := Kyltit.Piirros.new()
		var pts := PackedVector2Array()
		for v in (tahti if q[2] == 0 else salama):
			pts.append(v.rotated(0.3 * sin(i * 2.1)) * q[1])
		d.alue(pts, varit[i % 4])
		var mi := d.valmis(root)
		mi.position = q[0]
		mi.rotation.y = PI / 2.0 if q[0].x < 1.0 else 0.0
		i += 1


static func _ulkokyltit(root: Node3D) -> void:
	var pohjoinen := Vector3(0, 0, -1)
	# Valkoiset irtokirjaimet päädyssä harjan länsipuolella (kuva 2009: 7 m, versaalikorkeus 0,65 m).
	var kirj := Kyltit.irtokirjaimet(root, "OULUJÄRVEN LAVA", Color(0.93, 0.93, 0.90), 0.60, {"fontti": "funkis", "syv": 0.05, "rako": 0.02, "kisko": false})
	kirj.position = Vector3(-4.7, 3.55, -24.7)
	kirj.rotation.y = PI
	karhumerkki(root, Vector3(20.0, 2.75, -1.7), pohjoinen, 1.1)
	var tick := B.sign_plate(root, "LIPUT", Color(0.93, 0.92, 0.88), Color(0.46, 0.13, 0.10), 0.26, 38, Color(0.46, 0.13, 0.10), "funkis", {"laji": Kyltit.PUU})
	_seinalle(tick, Vector3(7.0, 2.25, -20.4), Vector3.RIGHT)
	var pos := B.sign_plate(root, "TANSSIT TÄNÄÄN 20–01", Color(0.2, 0.25, 0.55), Color(1, 0.95, 0.6), 0.30, 40, Color(1, 0.95, 0.6), "lihava", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	_seinalle(pos, Vector3(12.4, 1.35, -17.4), pohjoinen)


## Vaalan Karhun pyöreä sininen merkki seinässä (kuva 2009): sininen kehä ja kiekko, vaalea kävelevä karhu ja seuran nimi.
static func karhumerkki(root: Node3D, p: Vector3, ulos: Vector3, r: float) -> Node3D:
	var n := Node3D.new()
	n.name = "KarhunMerkki"
	root.add_child(n)
	var sini := Color(0.20, 0.44, 0.62)
	var vaalea := Color(0.80, 0.84, 0.85)
	var ym := func(rr: float) -> PackedVector2Array:
		var q := PackedVector2Array()
		for i in 48:
			q.append(Vector2(cos(TAU * i / 48.0), sin(TAU * i / 48.0)) * rr)
		return q
	Kyltit._osa(n, Kyltit.levyverkko(Vector2(r, r) * 2.0, r, 0.05, ym.call(r)), Kyltit.pinta(Kyltit.PUU, sini, sini, Vector2(r, r) * 2.0, {"kuluma": 0.4, "ruuvit": 0.0, "pyoristys": r}))
	var d := Kyltit.Piirros.new()
	d.alue(ym.call(r * 0.93), vaalea)
	d.alue(ym.call(r * 0.85), sini)
	# Karhun sivukuva: kuono vasemmalle, selkä kumaralla.
	var karhu := PackedVector2Array()
	for q: Vector2 in [Vector2(-0.66, 0.26), Vector2(-0.56, 0.38), Vector2(-0.44, 0.44), Vector2(-0.40, 0.53), Vector2(-0.31, 0.50), Vector2(-0.18, 0.50), Vector2(-0.02, 0.60), Vector2(0.18, 0.57),
			Vector2(0.40, 0.50), Vector2(0.54, 0.34), Vector2(0.58, 0.10), Vector2(0.60, -0.14), Vector2(0.42, -0.14), Vector2(0.36, 0.04), Vector2(0.24, 0.08), Vector2(0.22, -0.14), Vector2(0.05, -0.14),
			Vector2(0.03, 0.10), Vector2(-0.12, 0.10), Vector2(-0.16, -0.14), Vector2(-0.34, -0.14), Vector2(-0.32, 0.10), Vector2(-0.42, 0.18), Vector2(-0.58, 0.19)]:
		karhu.append(q * r)
	d.alue(karhu, vaalea)
	d.valmis(n, 0.0).position.z = 0.025 + Kyltit.RAKO
	Kyltit.teksti(n, "KARHU", Vector3(0, -r * 0.45, 0.025 + 2.0 * Kyltit.RAKO), r * 0.42 / Kyltit.PX / 1.05, vaalea, Kyltit.fontti("lihava"), r * 1.25)
	n.position = p + ulos * 0.03
	n.rotation.y = atan2(ulos.x, ulos.z)
	return n


## Betoniset kukkalaatikot, rakennuksen vierustan penkit ja oven valaisin.
static func _pihan_kalusteet(root: Node3D, body: StaticBody3D, maa: Callable) -> void:
	var m := Muoto.new()
	var multa := _silea("multa", Color(0.16, 0.12, 0.08), 1.0)
	var kasvi := _silea("kukkavarsi", Color(0.22, 0.42, 0.16), 0.9)
	var i := 0
	for q: Vector2 in [Vector2(6.0, -27.6), Vector2(11.9, -18.6), Vector2(14.1, -18.6)]:
		var y: float = maa.call(q.x, q.y)
		var c := Vector3(q.x, y, q.y)
		var k := Vector3(1.5, 0.42, 0.55)
		_laatikko(m, c + Vector3(0, 0.05 + k.y / 2.0, 0), k, _betoni())
		for s: float in [-0.55, 0.55]:
			_laatikko(m, c + Vector3(s, 0.0, 0), Vector3(0.14, 0.14, 0.5), _betoni())
		_laatikko(m, c + Vector3(0, 0.05 + k.y + 0.002, 0), Vector3(k.x - 0.14, 0.01, k.z - 0.14), multa)
		body.add_child(B.box_shape(k, c + Vector3(0, 0.26, 0)))
		for j in 22:
			var a := j * 2.39996
			var p := c + Vector3(cos(a) * 0.6 * sqrt(j / 22.0), 0.47, sin(a) * 0.17 * sqrt(j / 22.0) + 0.0)
			var h := 0.14 + 0.05 * (j % 3)
			m.tanko(p, p + Vector3(0.02 * cos(a), h, 0.02 * sin(a)), 0.004, kasvi, -1.0, 4)
			var vk: Color = [Color(0.86, 0.14, 0.16), Color(0.95, 0.80, 0.20), Color(0.92, 0.90, 0.92)][(j + i) % 3]
			m.sorvi(p + Vector3(0.02 * cos(a), h - 0.01, 0.02 * sin(a)), Vector3.UP, [Vector2(0, 0), Vector2(0.03, 0.012), Vector2(0.034, 0.022), Vector2(0.012, 0.03), Vector2(0, 0.028)], _silea("kukka%d" % ((j + i) % 3), vk, 0.8), 7)
			if j % 2 == 0:
				_nelio(m, [p, p + Vector3(0.05, h * 0.5, 0.02), p + Vector3(0.02, h * 0.8, 0.03), p + Vector3(-0.03, h * 0.45, 0.01)], Vector3(0, 0.3, -1), kasvi)
				_nelio(m, [p, p + Vector3(0.05, h * 0.5, 0.02), p + Vector3(0.02, h * 0.8, 0.03), p + Vector3(-0.03, h * 0.45, 0.01)], Vector3(0, -0.3, 1), kasvi)
		i += 1
	# Lankkupenkit seinän vierellä.
	for x: float in [-13.0, -4.0]:
		var y: float = maa.call(x, -25.4)
		for s: float in [-0.11, 0.11]:
			_laatikko(m, Vector3(x, y + 0.44, -25.25 + s), Vector3(2.4, 0.045, 0.20), _parru())
		for s: float in [-0.95, 0.95]:
			_laatikko(m, Vector3(x + s, y + 0.20, -25.25), Vector3(0.08, 0.44, 0.38), _parru())
		body.add_child(B.box_shape(Vector3(2.4, 0.45, 0.42), Vector3(x, y + 0.23, -25.25)))
	# Porraslaatta oven edessä.
	var oy: float = maa.call(OVI.x, OVI.y - 0.8)
	_laatikko(m, Vector3(OVI.x, (oy - 0.3) / 2.0, OVI.y - 0.75), Vector3(3.4, -(oy - 0.3), 1.5), _betoni())
	body.add_child(B.box_shape(Vector3(3.4, -(oy - 0.3), 1.5), Vector3(OVI.x, (oy - 0.3) / 2.0, OVI.y - 0.75)))
	# Valaisin oven yllä.
	_laatikko(m, Vector3(OVI.x, 2.98, OVI.y - 0.10), Vector3(0.12, 0.10, 0.20), _musta())
	m.sorvi(Vector3(OVI.x, 2.98, OVI.y - 0.24), Vector3.DOWN, [Vector2(0, -0.04), Vector2(0.10, 0.0), Vector2(0.16, 0.09), Vector2(0.15, 0.09), Vector2(0, 0.03)], _silea("kupari", Color(0.30, 0.32, 0.30), 0.5, 0.4), 16)
	m.sorvi(Vector3(OVI.x, 2.93, OVI.y - 0.24), Vector3.DOWN, [Vector2(0, 0), Vector2(0.04, 0.02), Vector2(0.045, 0.05), Vector2(0.02, 0.09), Vector2(0, 0.095)], _silea("hehkulamppu", Color(1.0, 0.88, 0.62), 0.4, 0.0, 2.0), 12)
	m.solmu(root, "LavanPiha")
	var ol := OmniLight3D.new()
	ol.position = Vector3(OVI.x, 2.7, OVI.y - 0.8)
	ol.omni_range = 9.0
	ol.light_energy = 0.8
	ol.light_color = Color(1.0, 0.85, 0.6)
	root.add_child(ol)


## Punaiset lautaovet saranoiden varassa: [vasen, oikea] (sarana ulkoreunassa). ovet_auki() kääntää ne ulospäin.
static func _ovet(root: Node3D) -> Array:
	var out: Array = []
	for s: float in [-1.0, 1.0]:
		var sar := Node3D.new()
		sar.name = "LavanOvi"
		sar.position = Vector3(OVI.x + s * (OVI_L / 2.0 - 0.02), 0.0, OVI.y + 0.02)
		root.add_child(sar)
		var m := Muoto.new()
		var l := OVI_L / 2.0 - 0.03
		_laatikko(m, Vector3(-s * l / 2.0, 1.31, 0), Vector3(l, 2.56, 0.05), _ovipuna())
		for y: float in [0.35, 2.2]:
			_laatikko(m, Vector3(-s * l / 2.0, y, -0.035), Vector3(l - 0.08, 0.14, 0.03), _ovipuna())
			_laatikko(m, Vector3(-s * 0.18, y, -0.055), Vector3(0.36, 0.045, 0.012), _musta())
		m.putki([Vector3(-s * (l - 0.12), 0.95, -0.03), Vector3(-s * (l - 0.12), 0.97, -0.085), Vector3(-s * (l - 0.12), 1.15, -0.085), Vector3(-s * (l - 0.12), 1.17, -0.03)], 0.011, _teras(), 8, 3)
		m.solmu(sar)
		out.append(sar)
	return out


## Ovet auki (tanssit käynnissä) tai kiinni.
static func ovet_auki(ovet: Array, auki: bool) -> void:
	valaise(auki)
	for i in ovet.size():
		(ovet[i] as Node3D).rotation.y = (1.75 if i == 0 else -1.75) * (1.0 if auki else 0.0)


## Salin lamput: taivaan sininen täytevalo pois sisäpinnoista ja lämmin tilalle tanssien ajaksi.
static func valaise(on: bool) -> void:
	for k: String in ["vino", "kattolauta", "palkkilauta", "parketti", "lavankansi", "parrux", "parruz", "valkoseina"]:
		if _m.has(k):
			(_m[k] as ShaderMaterial).set_shader_parameter("tayte", 1.0 if on else 0.0)
	for k: String in ["tummaseina", "maalilattia"]:  # diskossa hämärämpää
		if _m.has(k):
			(_m[k] as ShaderMaterial).set_shader_parameter("tayte", 0.5 if on else 0.0)


## Tanssijoiden paikka lattialla: tanssipuoli tai diskon lattia, väljästi tolppien, penkkien, baarin ja parin (vapaa) ympärillä.
static func tanssipaikka(rng: RandomNumberGenerator, disko := false, vapaa := 4.2) -> Vector3:
	var y := 0.08 if disko else LATTIA_Y
	var kesk := DISKO if disko else TANSSI
	for yritys in 60:
		var p := Vector3(rng.randf_range(2.0, 18.4), y, rng.randf_range(0.2, 12.4)) if disko else Vector3(rng.randf_range(-18.6, -2.2), y, rng.randf_range(-14.6, 11.6))
		if not disko and rng.randf() < 0.2:
			p = Vector3(rng.randf_range(2.0, 12.6), y, rng.randf_range(-13.6, -3.6))  # koillissiiven lattia
		if Vector2(p.x - kesk.x, p.z - kesk.z).length() < vapaa:
			continue
		if not TOLPAT.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(p.x, p.z)) < 1.3):
			return p
	return kesk + Vector3(vapaa, 0, vapaa)


# --- Pihan kopit (ortokuva 2010) --------------------------------------------------------------------------------------

## Koppi solmuun n (pohja maassa, etuseinä -Z): grilli = grillikioski luukkuineen, muuten käymälä. Vaalea pulpettikatto, punaruskea
## lauta ja valkoiset nurkat kuten valokuvassa 2009 kentän laidalla.
static func koju(n: Node3D, grilli: bool) -> void:
	var body := StaticBody3D.new()
	n.add_child(body)
	var hx := 2.9 if grilli else 2.65
	var hz := 1.9
	body.add_child(B.box_shape(Vector3(hx * 2.0, 2.6, hz * 2.0), Vector3(0, 1.3, 0)))
	var m := Muoto.new()
	var l := Muoto.new()
	var p := _puna()
	var s := _valkoseina()
	var yl := func(z: float) -> float: return lerpf(2.66, 2.32, (z + hz) / (hz * 2.0))
	var aukot := [[hx - 1.75, hx + 1.75, 1.02, 2.12]] if grilli else [[0.75, 1.65, -0.05, 2.0], [hx * 2.0 - 1.65, hx * 2.0 - 0.75, -0.05, 2.0]]
	_seina(m, Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(0, -1), func(_t: float) -> float: return 2.66, aukot, p, s, [], -0.6)
	_seina(m, Vector2(-hx, hz), Vector2(hx, hz), Vector2(0, 1), func(_t: float) -> float: return 2.32, [], p, s, [], -0.6)
	for sx: float in [-1.0, 1.0]:
		var ik := [] if grilli else [[1.5, 2.3, 1.75, 2.05]]
		_seina(m, Vector2(sx * hx, -hz), Vector2(sx * hx, hz), Vector2(sx, 0), func(t: float) -> float: return yl.call(-hz + t), ik, p, s, [], -0.6)
		for k: Array in ik:
			_nauha(m, l, Vector2(sx * hx, -hz), Vector2(0, 1), Vector2(sx, 0), k)
		for sz: float in [-1.0, 1.0]:
			var y: float = yl.call(sz * hz)
			_laatikko(m, Vector3(sx * (hx - 0.04), y / 2.0, sz * (hz + 0.015)), Vector3(0.12, y, 0.045), _valko())
			_laatikko(m, Vector3(sx * (hx + 0.015), y / 2.0, sz * (hz - 0.04)), Vector3(0.045, y, 0.12), _valko())
	_nelio(m, [Vector3(-hx, 0.04, -hz), Vector3(hx, 0.04, -hz), Vector3(hx, 0.04, hz), Vector3(-hx, 0.04, hz)], Vector3.UP, _betoni())
	_lape(m, [Vector2(-hx - 0.3, -hz - 0.45), Vector2(hx + 0.3, -hz - 0.45), Vector2(hx + 0.3, hz + 0.25), Vector2(-hx - 0.3, hz + 0.25)], func(_x: float, z: float) -> float: return yl.call(z) + KATTO_P - 0.02)
	if grilli:
		_grillin_kalusteet(m)
	else:
		for i in 2:
			var x := -hx + 1.2 if i == 0 else hx - 1.2
			_laatikko(m, Vector3(x, 0.98, -hz + 0.05), Vector3(0.88, 1.98, 0.045), _ovipuna())
			for q: Array in [[Vector3(x - 0.49, 1.0, -hz - 0.012), Vector3(0.08, 2.08, 0.04)], [Vector3(x + 0.49, 1.0, -hz - 0.012), Vector3(0.08, 2.08, 0.04)], [Vector3(x, 2.05, -hz - 0.012), Vector3(1.06, 0.08, 0.04)]]:
				_laatikko(m, q[0], q[1], _valko())
			m.putki([Vector3(x + 0.33, 0.93, -hz + 0.02), Vector3(x + 0.33, 0.95, -hz - 0.04), Vector3(x + 0.33, 1.10, -hz - 0.04), Vector3(x + 0.33, 1.12, -hz + 0.02)], 0.009, _teras(), 8, 3)
			var k := B.sign_plate(n, "NAISET" if i == 0 else "MIEHET", Color(0.93, 0.92, 0.88), Color(0.10, 0.12, 0.16), 0.17, 26, Color(0.10, 0.12, 0.16), "funkis", {"laji": Kyltit.PUU})
			_seinalle(k, Vector3(x, 1.55, -hz + 0.027), Vector3(0, 0, -1))
	m.solmu(n, "Koppi")
	if not grilli:
		l.solmu(n, "Kopin lasit").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var valo := Kyltit.valolaatikko(n, "GRILLI · MAKKARAPERUNAT", Color(0.95, 0.82, 0.2), Color(0.6, 0.05, 0.05), {"font": 40, "fontti": "cooper", "syv": 0.14})
	valo.position = Vector3(0, 2.88 + float(valo.get_meta("height")) / 2.0, -hz - 0.30)
	valo.rotation.y = PI
	var hinnat := B.sign_plate(n, "MAKKARAPERUNAT 15,-\nLIHAPIIRAKKA 10,-\nMAKKARA 7,-\nKAHVI JA PULLA 8,-", Color(0.10, 0.14, 0.12), Color(0.94, 0.94, 0.88), 0.125, 22, Color(0.45, 0.32, 0.20), "kapea",
		{"laji": Kyltit.PUU})
	_seinalle(hinnat, Vector3(2.32, 1.55, -hz), Vector3(0, 0, -1))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.2, -hz + 0.5)
	lamp.light_color = Color(1.0, 0.85, 0.55)
	lamp.light_energy = 1.2
	lamp.omni_range = 7.0
	n.add_child(lamp)


## Grillikioskin luukku, raidallinen markiisi, tiski, parila makkaroineen, rasvakeitin, kahvinkeitin ja maustepullot.
static func _grillin_kalusteet(m: Muoto) -> void:
	var z := -1.9
	var puna := _silea("markiisipuna", Color(0.66, 0.12, 0.10), 0.9)
	var vaalea := _silea("markiisivalko", Color(0.92, 0.90, 0.84), 0.9)
	for q: Array in [[Vector3(-1.79, 1.57, z - 0.012), Vector3(0.08, 1.26, 0.04)], [Vector3(1.79, 1.57, z - 0.012), Vector3(0.08, 1.26, 0.04)], [Vector3(0, 2.16, z - 0.012), Vector3(3.66, 0.08, 0.04)]]:
		_laatikko(m, q[0], q[1], _valko())
	_laatikko(m, Vector3(0, 1.0, z - 0.06), Vector3(3.8, 0.05, 0.56), _parru("x"))
	for x: float in [-1.6, 0.0, 1.6]:
		_vinotuki(m, Vector3(x, 0.72, z - 0.01), Vector3(x, 0.96, z - 0.28), _valko())
	for i in 13:  # markiisi: kangas raidoittain, etureunassa helma
		var x0 := -1.95 + i * 0.3
		var mat := puna if i % 2 == 0 else vaalea
		var a := Vector3(x0, 2.30, z - 0.02)
		var b := Vector3(x0, 2.02, z - 0.82)
		var n := Vector3(0, 0.944, -0.330)
		for sg: float in [1.0, -1.0]:
			_nelio(m, [a, a + Vector3(0.3, 0, 0), b + Vector3(0.3, 0, 0), b], n * sg, mat)
			m.kansi(PackedVector3Array([b, b + Vector3(0.3, 0, 0), b + Vector3(0.3, -0.12, 0), b + Vector3(0.15, -0.17, 0), b + Vector3(0, -0.12, 0)]), Vector3(0, 0, -sg), mat)
	for x: float in [-1.93, 1.93]:
		m.tanko(Vector3(x, 1.75, z), Vector3(x, 2.01, z - 0.80), 0.010, _teras(), -1.0, 8)
	# Takatiski: parila, rasvakeitin ja kahvinkeitin.
	_laatikko(m, Vector3(0, 0.46, 1.38), Vector3(5.0, 0.84, 0.62), _silea("tiskirunko", Color(0.80, 0.78, 0.72), 0.7))
	_laatikko(m, Vector3(0, 0.90, 1.38), Vector3(5.04, 0.04, 0.66), _teras())
	_laatikko(m, Vector3(-0.9, 0.99, 1.36), Vector3(0.86, 0.14, 0.5), _teras())
	_laatikko(m, Vector3(-0.9, 1.065, 1.36), Vector3(0.80, 0.012, 0.44), _musta())
	for i in 7:
		m.tanko(Vector3(-1.24 + i * 0.11, 1.09, 1.24), Vector3(-1.24 + i * 0.11, 1.09, 1.42), 0.019, _silea("makkara", Color(0.52, 0.22, 0.12), 0.45), -1.0, 10)
	_laatikko(m, Vector3(0.35, 1.05, 1.38), Vector3(0.62, 0.26, 0.46), _teras())
	for x: float in [0.2, 0.5]:
		_laatikko(m, Vector3(x, 1.185, 1.38), Vector3(0.24, 0.02, 0.34), _silea("rasva", Color(0.60, 0.42, 0.14), 0.2))
		m.tanko(Vector3(x, 1.22, 1.24), Vector3(x, 1.30, 1.02), 0.012, _musta(), -1.0, 8)
	_laatikko(m, Vector3(1.5, 1.12, 1.45), Vector3(0.24, 0.40, 0.22), _musta())
	m.sorvi(Vector3(1.5, 0.93, 1.26), Vector3.UP, [Vector2(0, 0), Vector2(0.07, 0.0), Vector2(0.078, 0.05), Vector2(0.065, 0.12), Vector2(0.05, 0.15), Vector2(0, 0.15)], _silea("kahvi", Color(0.12, 0.06, 0.03), 0.15), 16)
	for q: Array in [[Vector3(-1.35, 1.026, z - 0.02), Color(0.74, 0.10, 0.08)], [Vector3(-1.23, 1.026, z + 0.02), Color(0.90, 0.70, 0.12)]]:
		m.sorvi(q[0], Vector3.UP, [Vector2(0, 0), Vector2(0.033, 0.0), Vector2(0.035, 0.12), Vector2(0.028, 0.15), Vector2(0.010, 0.165), Vector2(0.006, 0.20), Vector2(0, 0.20)], _silea("puristin%d" % int(q[1].g * 100.0), q[1], 0.5), 14)
	_laatikko(m, Vector3(1.35, 1.07, z - 0.02), Vector3(0.14, 0.09, 0.14), _teras())  # lautasliinateline
	_laatikko(m, Vector3(1.35, 1.10, z - 0.02), Vector3(0.11, 0.09, 0.11), vaalea)


## Makkaraperuna-annos kartonkilautasella pöydälle p.
static func annos(m: Muoto, p: Vector3, siemen: int) -> void:
	m.sorvi(p, Vector3.UP, [Vector2(0, 0.002), Vector2(0.075, 0.002), Vector2(0.105, 0.018), Vector2(0.107, 0.016), Vector2(0.077, 0.0), Vector2(0, 0.0)], _silea("kartonki", Color(0.93, 0.91, 0.85), 0.9), 20)
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var pe := _silea("ranskalainen", Color(0.88, 0.66, 0.24), 0.7)
	var ma := _silea("makkara", Color(0.52, 0.22, 0.12), 0.45)
	for i in 26:
		var a := rng.randf() * TAU
		var q := p + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.0, 0.055) + Vector3(0, 0.010 + 0.0012 * i, 0)
		var s := Vector3(cos(a * 2.7), rng.randf_range(-0.12, 0.25), sin(a * 2.7)) * 0.027
		m.tanko(q - s, q + s, 0.0045, pe if i % 4 != 3 else ma, -1.0, 4)
