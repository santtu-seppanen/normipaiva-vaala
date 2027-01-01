extends RefCounted
## Santun vanha ruohonleikkuri (lawn.gd): 80-luvun bioleikkuri ilman keruusäkkiä. Esikuva: valokuvat vuoden 1987 Kliposta
## (docs/tekijanoikeudet.md): pyöreä valettu alumiinikuori, aallotetut huulet edessä ja takana, Briggs & Stratton -moottori mustan
## suojakuoren alla, vasemmalla korkeudensäädön tangot, oikealla äänenvaimennin ja keltainen putkiaisa, joka kapenee niveleen.
## Kehys: eteen -Z, +Y ylös, maa y = 0, kuoren keskipiste origossa. Verkot ovat välimuistissa.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lukko := preload("res://scripts/lukko.gd")

const PYORA_R := 0.1
const PYORAT := Vector2(0.262, 0.25)  # pyörän keskitason x ja akselin z
const SARANA := Vector3(0, 0.155, 0.205)  # aisan alaputkien pultit takapyörien korvakoissa (x = ±SARANA_X)
const SARANA_X := 0.224
const NIVEL := Vector3(0, 0.43, 0.315)  # aisan keskinivel leikkurin kehyksessä, kun kahva on kohdassa LEPO
const LEPO := Vector3(0, 1.02, 0.64)  # kahvan keskikohta levossa (lawn.gd AISA)
const KAHVA_R := 0.018  # kanto.gd AISA_R
const YLA := 0.6735861  # nivelestä kahvaan levossa

## Kuoren ulkopinta (säde, korkeus) keskeltä reunaan ja helmaan.
const KUPU := [Vector2(0.0, 0.206), Vector2(0.112, 0.206), Vector2(0.118, 0.203), Vector2(0.150, 0.194), Vector2(0.185, 0.182),
	Vector2(0.212, 0.171), Vector2(0.223, 0.165), Vector2(0.229, 0.157), Vector2(0.231, 0.147), Vector2(0.232, 0.138), Vector2(0.246, 0.134),
	Vector2(0.251, 0.130), Vector2(0.252, 0.122), Vector2(0.248, 0.118), Vector2(0.248, 0.112), Vector2(0.252, 0.108), Vector2(0.253, 0.092),
	Vector2(0.249, 0.088), Vector2(0.249, 0.066), Vector2(0.255, 0.062), Vector2(0.255, 0.052), Vector2(0.250, 0.048), Vector2(0.243, 0.050),
	Vector2(0.240, 0.120), Vector2(0.205, 0.150), Vector2(0.0, 0.160)]

static var _verkot := {}
static var _aineet := {}


static func _aine(nimi: String) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_aineet, nimi)
	if m == null:
		var o: Dictionary = {
			"maali": {"vari": Color(0.66, 0.065, 0.045), "karheus": 0.4, "lika": 0.5, "lohkeama": 0.1, "reuna": 1.0, "ruoho": 1.0},
			"vanne": {"vari": Color(0.58, 0.06, 0.045), "karheus": 0.5, "lika": 0.8, "lohkeama": 0.1},
			"kelta": {"vari": Color(0.80, 0.50, 0.035), "karheus": 0.4, "lika": 0.4, "lohkeama": 0.42, "pohja": Color(0.20, 0.10, 0.06)},
			"muovi": {"vari": Color(0.075, 0.076, 0.082), "karheus": 0.42, "lika": 0.45},
			"kumi": {"vari": Color(0.07, 0.069, 0.067), "karheus": 0.75, "lika": 0.7, "ruoho": 0.25},
			"kahva": {"vari": Color(0.46, 0.05, 0.05), "karheus": 0.55, "lika": 0.3},
			"alu": {"vari": Color(0.42, 0.42, 0.41), "karheus": 0.5, "metalli": 0.45, "lika": 0.8},
			"pelti": {"vari": Color(0.66, 0.64, 0.60), "karheus": 0.42, "metalli": 0.35, "lika": 0.55, "ruoste": 0.12},
			"teras": {"vari": Color(0.50, 0.51, 0.51), "karheus": 0.4, "metalli": 0.65, "lika": 0.4, "ruoste": 0.08},
			"ritila": {"vari": Color(0.10, 0.055, 0.035), "karheus": 0.8, "lika": 0.5, "ruoste": 0.55},
			"vipu": {"vari": Color(0.80, 0.42, 0.28), "karheus": 0.5, "lika": 0.3},
		}[nimi]
		m = B.shader_mat("res://shaders/leikkuri.gdshader", o)
		Lukko.aseta(_aineet, nimi, m)
	return m


static func _verkko(nimi: String, tee: Callable) -> ArrayMesh:
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	return v


static func _osa(p: Node3D, nimi: String, tee: Callable, kantama := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = _verkko(nimi, tee)
	mi.visibility_range_end = kantama
	p.add_child(mi)
	return mi


## Leikkuri solmuun p. Palauttaa liikkuvat osat: runko (tärisee käydessä), pyorat, ala (aisan alaosa), kahva (yläosa, origo kahvan
## keskellä ja x kahvan suuntaan).
static func rakenna(p: Node3D) -> Dictionary:
	var runko := Node3D.new()
	runko.name = "Runko"
	p.add_child(runko)
	_osa(runko, "Kuori", _kuori)
	_osa(runko, "Moottori", _moottori)
	_osa(runko, "Pikkuosat", _pikkuosat, 14.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_osa(p, "Saadot", _saadot)
	var pyorat: Array[Node3D] = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var kaanto := Node3D.new()
			kaanto.position = Vector3(sx * PYORAT.x, PYORA_R, sz * PYORAT.y)
			kaanto.rotation.y = 0.0 if sx > 0.0 else PI
			p.add_child(kaanto)
			var py := _osa(kaanto, "Pyora", _pyora)
			_osa(py, "NapaTaka" if sz > 0.0 else "NapaEtu", _napa.bind(sz > 0.0), 14.0)
			py.rotation.x = 0.7 * sz + sx
			pyorat.append(py)
	var ala := _osa(p, "AisaAla", _aisa_ala)
	var kahva := _osa(p, "Kahva", _aisa_yla)
	var d := {"runko": runko, "pyorat": pyorat, "ala": ala, "kahva": kahva}
	aisa(d, LEPO, Vector3.RIGHT)
	return d


## Aisa niin, että kahvan keskikohta on pisteessä q ja kahva suuntaan x (leikkurin kehys). Alaosa kääntyy pulttiensa ja yläosa nivelen
## ympäri; pieni pituusero venyy putkiin.
static func aisa(d: Dictionary, q: Vector3, x: Vector3) -> void:
	var l0 := LEPO - SARANA
	var l := q - SARANA
	var lepo := Basis(Vector3.RIGHT, l0, Vector3.RIGHT.cross(l0).normalized())
	var nyt := Basis(Vector3.RIGHT, l, Vector3.RIGHT.cross(l).normalized())
	var b := nyt * lepo.inverse()
	(d.ala as Node3D).transform = Transform3D(b, SARANA - b * SARANA)
	var nivel := SARANA + b * (NIVEL - SARANA)
	var y := (q - nivel) / YLA
	x = (x - y * x.dot(y) / y.length_squared()).normalized()
	(d.kahva as Node3D).transform = Transform3D(Basis(x, y, x.cross(y).normalized()), q)


## Pyörät pyörivät ajetun matkan verran (m, eteen positiivinen).
static func vierita(d: Dictionary, matka: float) -> void:
	for i in 4:
		(d.pyorat[i] as Node3D).rotate_object_local(Vector3.RIGHT, (-matka if i >= 2 else matka) / PYORA_R)


static func _kuvun_y(r: float) -> float:
	for i in range(1, 7):
		if r <= KUPU[i].x:
			return lerpf(KUPU[i - 1].y, KUPU[i].y, clampf((r - KUPU[i - 1].x) / (KUPU[i].x - KUPU[i - 1].x), 0.0, 1.0))
	return KUPU[6].y


# --- Kuori -------------------------------------------------------------------------------------------------------------

static func _kuori(m: Muoto) -> void:
	var maali := _aine("maali")
	m.sorvi(Vector3.ZERO, Vector3.UP, KUPU, maali, 56, 32.0)
	# Säteittäiset valusaumat kuvun päällä.
	for a in [0.62, 1.05, 2.09, 2.52, 3.76, 4.19, 5.23, 5.66]:
		var pts := []
		for r: float in [0.12, 0.15, 0.185, 0.212, 0.222]:
			pts.append(Vector3(sin(a) * r, _kuvun_y(r) - 0.0004, cos(a) * r))
		m.putki(pts, 0.0021, maali, 6, 1)
	# Aallotettu huuli edessä (sz -1) ja takana: kuperat harjanteet kulkusuuntaan, reuna taipuu alas.
	var lev := 0.205
	var harjoja := 10
	var jako := 6  # pisteitä harjannetta kohden
	for sz: float in [-1.0, 1.0]:
		var rivit := []
		for s: Array in [[0.150, 0.150, 0.0], [0.200, 0.151, 0.5], [0.236, 0.147, 1.0], [0.262, 0.139, 1.0], [0.282, 0.127, 1.0], [0.294, 0.111, 1.0],
				[0.299, 0.092, 0.9], [0.301, 0.066, 0.6], [0.301, 0.058, 0.4], [0.297, 0.058, 0.0], [0.293, 0.095, 0.0], [0.27, 0.125, 0.0]]:
			var rivi := PackedVector3Array()
			var i := rivit.size()
			var ulos := clampf((float(i) - 2.0) / 4.0, 0.0, 1.0) if i < 9 else 0.0  # harjanteen suunta kääntyy ylhäältä eteen
			for k in harjoja * jako + 1:
				var u := float(k) / (harjoja * jako)
				var kork := 0.0115 * float(s[2]) * pow(absf(sin(PI * u * harjoja)), 0.62)
				rivi.append(Vector3((u * 2.0 - 1.0) * lev, float(s[1]) + kork * cos(ulos * PI / 2.0), sz * (float(s[0]) + kork * sin(ulos * PI / 2.0))))
			rivit.append(rivi)
		m.avoin(rivit, maali, Vector3(0, 1, sz * 0.6), 55.0)
		for sx: float in [-1.0, 1.0]:  # huulen päätylevyt ja korvakot kuoressa
			var piiri := PackedVector2Array()
			for v: Vector2 in [Vector2(0.15, 0.150), Vector2(0.236, 0.149), Vector2(0.272, 0.139), Vector2(0.296, 0.110), Vector2(0.302, 0.058),
					Vector2(0.293, 0.058), Vector2(0.24, 0.088), Vector2(0.15, 0.1)]:
				piiri.append(Vector2(v.x * sz, v.y))
			m.levy(piiri, 0.003, 0.001, maali, sx * lev, 1)


# --- Pyörät ja säädöt ----------------------------------------------------------------------------------------------------

## Pyörä omassa kehyksessään: akseli x, +x ulospäin. Renkaassa kaksi riviä lomittaisia paloja, vanne on prässätty lautanen.
static func _pyora(m: Muoto) -> void:
	var kumi := _aine("kumi")
	var paloja := 30
	var nk := paloja * 4
	var renkaat := []
	# [x, säde, kuvio 0..1, puoli]: kuvio 1 = palojen välit täyteen syvyyteen.
	for s: Array in [[0.0145, 0.072, 0.0, 0], [0.0185, 0.077, 0.0, 0], [0.0195, 0.089, 0.0, 0], [0.0185, 0.0945, 0.7, 0], [0.0160, 0.0992, 1.0, 0],
			[0.0020, 0.1000, 1.0, 0], [0.0, 0.0962, 0.0, 0], [-0.0020, 0.1000, 1.0, 1], [-0.0160, 0.0992, 1.0, 1], [-0.0185, 0.0945, 0.7, 1],
			[-0.0195, 0.089, 0.0, 1], [-0.0185, 0.077, 0.0, 1], [-0.0145, 0.072, 0.0, 1]]:
		var q := PackedVector3Array()
		for k in nk:
			var vaihe := (k + (2 if s[3] == 1 else 0)) % 4
			var r: float = s[1] - (0.0048 * float(s[2]) if vaihe >= 2 else 0.0)
			var a := TAU * (k + (0.28 if vaihe == 1 or vaihe == 3 else 0.0)) / nk
			q.append(Vector3(s[0], cos(a) * r, sin(a) * r))
		renkaat.append(q)
	m.hila(renkaat, kumi, false, 35.0)
	var vanne := _aine("vanne")
	m.sorvi(Vector3.ZERO, Vector3.RIGHT, [Vector2(0.0725, 0.0145), Vector2(0.0745, 0.0165), Vector2(0.0725, 0.0180), Vector2(0.0695, 0.0160), Vector2(0.0665, 0.0060),
		Vector2(0.060, 0.0035), Vector2(0.040, 0.0050), Vector2(0.026, 0.0085), Vector2(0.0245, 0.0135), Vector2(0.0225, 0.0150), Vector2(0.018, 0.0150),
		Vector2(0.0165, 0.0135), Vector2(0.0, 0.0135)], vanne, 32)
	m.sorvi(Vector3.ZERO, Vector3.LEFT, [Vector2(0.0725, 0.0145), Vector2(0.0665, 0.0070), Vector2(0.030, 0.0060), Vector2(0.020, 0.0200), Vector2(0.0, 0.0200)], vanne, 24)


static func _napa(m: Muoto, taka: bool) -> void:
	var teras := _aine("teras")
	if taka:  # iso pölykapseli
		m.sorvi(Vector3(0.0135, 0, 0), Vector3.RIGHT, [Vector2(0.0158, 0.0), Vector2(0.0158, 0.003), Vector2(0.0135, 0.0055), Vector2(0.007, 0.0070), Vector2(0, 0.0074)], teras, 24)
	else:  # kapseli pudonnut: akselin pää, aluslevy ja mutteri
		m.sorvi(Vector3(0.0136, 0, 0), Vector3.RIGHT, [Vector2(0.0125, 0.0), Vector2(0.0125, 0.0014), Vector2(0, 0.0014)], teras, 20)
		m.sorvi(Vector3(0.0148, 0, 0), Vector3.RIGHT, [Vector2(0.0082, 0.0), Vector2(0.0082, 0.0045), Vector2(0.0068, 0.0055), Vector2(0, 0.0055)], teras, 6, 20.0)
		m.tanko(Vector3(0.018, 0, 0), Vector3(0.0235, 0, 0), 0.0042, teras, -1.0, 12)


static func _pultti(m: Muoto, c: Vector3, d: Vector3, r: float, mat: Material) -> void:
	m.sorvi(c, d, [Vector2(r * 1.5, 0), Vector2(r * 1.5, r * 0.3), Vector2(r, r * 0.3)], mat, 14, 20.0)
	m.sorvi(c + d.normalized() * r * 0.3, d, [Vector2(r, 0), Vector2(r, r * 0.7), Vector2(r * 0.85, r * 0.85), Vector2(0, r * 0.85)], mat, 6, 20.0)


## Poikittaistangot pyörien välissä, pyörien kampivarret, korvakot ja vasemman kyljen korkeudensäätö.
static func _saadot(m: Muoto) -> void:
	var teras := _aine("teras")
	for sz: float in [-1.0, 1.0]:
		var tanko := Vector3(0, 0.166, sz * 0.236)
		m.tanko(tanko + Vector3(-0.238, 0, 0), tanko + Vector3(0.238, 0, 0), 0.0062, teras, -1.0, 12)
		for sx: float in [-1.0, 1.0]:
			# Kampivarsi tangolta pyörän akselille.
			var piiri := PackedVector2Array()
			var a := Vector2(tanko.z, tanko.y)
			var b := Vector2(sz * PYORAT.y, PYORA_R)
			var s := (b - a).normalized()
			var n := Vector2(-s.y, s.x)
			for k in 7:
				piiri.append(a + (n * cos(PI * k / 6.0) - s * sin(PI * k / 6.0)) * 0.0125)
			for k in 7:
				piiri.append(b + (-n * cos(PI * k / 6.0) + s * sin(PI * k / 6.0)) * 0.0125)
			m.levy(piiri, 0.0022, 0.0006, teras, sx * 0.2325, 1)
			m.tanko(Vector3(sx * 0.2325, b.y, b.x), Vector3(sx * 0.245, b.y, b.x), 0.0075, teras, -1.0, 12)
			# Korvakko kuoren nurkassa: pystylevy ja kaksi pulttia.
			var kz := sz * 0.212
			m.levy(Muoto.pyorista([Vector2(kz - 0.034, 0.128), Vector2(kz + 0.034, 0.128), Vector2(kz + 0.034, 0.158), Vector2(kz + 0.014, 0.180), Vector2(kz - 0.034, 0.166)], 0.006, 3),
				0.0022, 0.0006, teras, sx * 0.2105, 1)
			for dz: float in [-0.02, 0.02]:
				_pultti(m, Vector3(sx * 0.2127, 0.142, kz + dz), Vector3(sx, 0, 0), 0.0052, teras)
	# Säätölevy, jonka kaaressa on reikärivi, vipu mustalla nupilla ja kaksi lattarautaa pyörien kampiin.
	var x := -0.216
	var kaari := PackedVector2Array([Vector2(0.036, 0.166), Vector2(-0.046, 0.166)])
	for k in 9:
		var a := lerpf(2.75, 1.05, k / 8.0)
		kaari.append(Vector2(0.004 + cos(a) * 0.054, 0.186 + sin(a) * 0.054))
	m.levy(kaari, 0.0016, 0.0004, teras, x, 1)
	m.levy(Muoto.pyorista([Vector2(-0.046, 0.163), Vector2(0.036, 0.163), Vector2(0.036, 0.168), Vector2(-0.046, 0.168)], 0.001, 1), 0.014, 0.0006, teras, x + 0.012, 1)
	for k in 6:
		var a := lerpf(2.6, 1.55, k / 5.0)
		var c := Vector3(x - 0.0017, 0.186 + sin(a) * 0.0455, 0.004 + cos(a) * 0.0455)
		m.sorvi(c, Vector3.LEFT, [Vector2(0.0034, 0.0), Vector2(0.0, 0.0003)], _aine("muovi"), 10)
	var ylos := Vector3(0, 0.93, 0.37).normalized()
	var juuri := Vector3(x - 0.004, 0.180, 0.004)
	var vipu := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.008, -0.016), Vector2(0.008, -0.016), Vector2(0.006, 0.105), Vector2(-0.006, 0.105)]:
		var w := juuri + ylos * v.y + Vector3(0, -ylos.z, ylos.y) * v.x
		vipu.append(Vector2(w.z, w.y))
	m.levy(vipu, 0.0016, 0.0004, teras, x - 0.0038, 1)
	var nuppi := []
	for s: Array in [[0.082, 0.010, 0.006], [0.086, 0.0125, 0.0075], [0.104, 0.0120, 0.0070], [0.124, 0.0165, 0.0085], [0.137, 0.0165, 0.0085], [0.144, 0.0125, 0.0062], [0.146, 0.007, 0.003]]:
		nuppi.append(Muoto.soikio(juuri + ylos * float(s[0]) + Vector3(-0.001, 0, 0), Vector3(0, -ylos.z, ylos.y) * float(s[1]), Vector3(float(s[2]), 0, 0), 20, 3.4))
	m.loft(nuppi, _aine("muovi"))
	for s: Array in [[-1.0, juuri + ylos * -0.008, Vector3(x - 0.008, 0.171, -0.236)], [1.0, juuri + ylos * 0.024, Vector3(x - 0.008, 0.172, 0.236)]]:
		var a: Vector3 = s[1]
		var b: Vector3 = s[2]
		var su := Vector2(b.z - a.z, b.y - a.y).normalized()
		var no := Vector2(-su.y, su.x) * 0.0068
		var e := su * 0.009
		m.levy(Muoto.pyorista([Vector2(a.z, a.y) - e - no, Vector2(b.z, b.y) + e - no, Vector2(b.z, b.y) + e + no, Vector2(a.z, a.y) - e + no], 0.006, 3), 0.0014, 0.0004, teras, x - 0.0072, 1)
		for q: Vector3 in [a, b]:
			m.sorvi(Vector3(x - 0.0084, q.y, q.z), Vector3.LEFT, [Vector2(0.0056, 0), Vector2(0.0052, 0.0018), Vector2(0.0030, 0.0032), Vector2(0, 0.0036)], teras, 14)


# --- Moottori ------------------------------------------------------------------------------------------------------------

const KANSI_Y := 0.372  # suojakuoren kannen yläpinta
const TUULETIN := Vector3(0.022, KANSI_Y, -0.036)

static func _moottori(m: Muoto) -> void:
	var alu := _aine("alu")
	var muovi := _aine("muovi")
	# Laippa, kampikammio ja jäähdytysrivat kuoren ja suojan välissä.
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0, 0.204), Vector2(0.112, 0.204), Vector2(0.112, 0.211), Vector2(0.096, 0.214), Vector2(0.090, 0.244), Vector2(0.0, 0.244)], alu, 40)
	for k in 36:
		var a := TAU * k / 36.0
		var u := Vector3(sin(a), 0, cos(a))
		m.tanko(u * 0.088 + Vector3(0, 0.217, 0), u * 0.111 + Vector3(0, 0.215, 0), 0.0019, alu, -1.0, 5)
	for s: Array in [[Vector3(0.075, 0.206, -0.092), 0.013, 0.038], [Vector3(-0.07, 0.206, -0.098), 0.011, 0.03], [Vector3(0.105, 0.206, -0.05), 0.010, 0.034],
			[Vector3(0.100, 0.206, 0.088), 0.012, 0.034], [Vector3(-0.09, 0.206, 0.092), 0.011, 0.03]]:
		m.sorvi(s[0], Vector3.UP, [Vector2(s[1] * 1.15, 0), Vector2(s[1], s[2] * 0.3), Vector2(s[1], s[2]), Vector2(0, s[2])], alu, 14)
		_pultti(m, s[0] + Vector3(0, s[2], 0), Vector3.UP, 0.0055, _aine("teras"))
	# Suojakuoren alaosa: oikealla lyhyempi, jotta vaimennin mahtuu. Rengas = pyöristetty suorakaide.
	var rengas := func(y: float, x0: float, x1: float, z: float, eks := 7.0) -> PackedVector3Array:
		return Muoto.soikio(Vector3((x0 + x1) / 2.0, y, 0.004), Vector3((x1 - x0) / 2.0, 0, 0), Vector3(0, 0, z), 48, eks)
	m.loft([rengas.call(0.238, -0.119, 0.078, 0.134), rengas.call(0.242, -0.122, 0.081, 0.138), rengas.call(0.292, -0.125, 0.084, 0.143)], muovi, true, 35.0)
	m.loft([rengas.call(0.286, -0.124, 0.122, 0.142), rengas.call(0.290, -0.126, 0.124, 0.144), rengas.call(0.318, -0.127, 0.126, 0.146)], muovi, true, 35.0)
	# Kansi: ulkoneva sauma, kaartuva olka ja tasainen päällys.
	m.loft([rengas.call(0.314, -0.131, 0.130, 0.150), rengas.call(0.317, -0.1335, 0.1325, 0.1525), rengas.call(0.323, -0.1335, 0.1325, 0.1525), rengas.call(0.326, -0.131, 0.130, 0.150),
		rengas.call(0.348, -0.129, 0.128, 0.148), rengas.call(0.359, -0.125, 0.124, 0.144), rengas.call(0.366, -0.117, 0.116, 0.136), rengas.call(0.3695, -0.106, 0.105, 0.125)], muovi, true, 32.0)
	# Kannen koholevy, jossa tuulettimen aukko.
	var y0 := 0.3692
	m.loft([rengas.call(y0, -0.064, 0.108, 0.122, 12.0), rengas.call(y0 + 0.0024, -0.064, 0.108, 0.122, 12.0), rengas.call(KANSI_Y, -0.062, 0.106, 0.120, 12.0)], muovi, true, 35.0)
	# Tuulettimen aukko: reunus, tumma pohja ja napa (ritilä: _pikkuosat).
	m.sorvi(TUULETIN, Vector3.UP, [Vector2(0.071, 0.0), Vector2(0.0695, 0.0030), Vector2(0.0655, 0.0036), Vector2(0.0640, 0.0010), Vector2(0.0640, 0.0002)], muovi, 40)
	m.sorvi(TUULETIN, Vector3.UP, [Vector2(0.0640, 0.0002), Vector2(0.0, 0.0002)], _aine("ritila"), 40)
	m.sorvi(TUULETIN, Vector3.UP, [Vector2(0.0130, 0.0), Vector2(0.0130, 0.0032), Vector2(0.0110, 0.0044), Vector2(0.0, 0.0046)], muovi, 24)
	# Polttoainekorkki vasemmassa etukulmassa: kaulus, uurrettu kylki ja harjanne kannessa.
	var korkki := Vector3(-0.093, 0.3655, -0.088)
	m.sorvi(korkki, Vector3.UP, [Vector2(0.034, -0.004), Vector2(0.031, 0.0045), Vector2(0.021, 0.0050), Vector2(0.021, 0.009)], muovi, 28)
	var kr := []
	for s: Array in [[0.0085, 0.0255, 0.0], [0.0095, 0.0275, 1.0], [0.0245, 0.0265, 1.0], [0.0275, 0.0245, 0.3], [0.0285, 0.0220, 0.0], [0.0272, 0.0190, 0.0], [0.0272, 0.0030, 0.0]]:
		var q := PackedVector3Array()
		for k in 72:
			var a := TAU * k / 72.0
			q.append(korkki + Vector3(cos(a), 0, sin(a)) * (float(s[1]) - (0.0018 * float(s[2]) if k % 4 >= 2 else 0.0)) + Vector3(0, s[0], 0))
		kr.append(q)
	m.loft(kr, muovi, true, 35.0)
	m.loft([Muoto.soikio(korkki + Vector3(0, 0.027, 0), Vector3(0.017, 0, 0.006), Vector3(-0.0018, 0, 0.0052), 16, 3.0),
		Muoto.soikio(korkki + Vector3(0, 0.0318, 0), Vector3(0.016, 0, 0.0056), Vector3(-0.0014, 0, 0.004), 16, 3.0)], muovi)
	# Käynnistysnaru: läpivienti ja T-kahva kallellaan.
	var naru := Vector3(-0.091, 0.366, 0.004)
	var na := Vector3(-0.10, 0.97, 0.12).normalized()
	m.sorvi(naru, Vector3.UP, [Vector2(0.0175, 0.0), Vector2(0.0165, 0.0050), Vector2(0.0120, 0.0062), Vector2(0.0, 0.0062)], muovi, 24)
	m.sorvi(naru, na, [Vector2(0.0085, 0.004), Vector2(0.0080, 0.022), Vector2(0.0110, 0.030), Vector2(0.0, 0.034)], muovi, 16)
	var ns := Vector3(0.45, 0.10, 0.9).normalized()
	var kahva := []
	for s: Array in [[-0.031, 0.004], [-0.0295, 0.0075], [-0.024, 0.0098], [-0.010, 0.0088], [0.0, 0.0092], [0.010, 0.0088], [0.024, 0.0098], [0.0295, 0.0075], [0.031, 0.004]]:
		var nx := ns.cross(Vector3.UP).normalized()
		kahva.append(Muoto.soikio(naru + na * 0.036 + ns * float(s[0]), nx * float(s[1]) * 1.05, nx.cross(ns) * float(s[1]), 16, 2.6))
	m.loft(kahva, muovi)
	# Äänenvaimennin oikealla: puristettu peltikotelo, reikäinen ulostulo, laippa ja pultit.
	var teras := _aine("teras")
	m.levy(Muoto.pyorista([Vector2(-0.044, 0.238), Vector2(0.105, 0.232), Vector2(0.112, 0.276), Vector2(0.080, 0.286), Vector2(-0.038, 0.286)], 0.012, 5), 0.021, 0.007, _aine("pelti"), 0.110, 4)
	m.levy(Muoto.pyorista([Vector2(-0.047, 0.258), Vector2(0.112, 0.254), Vector2(0.112, 0.260), Vector2(-0.047, 0.264)], 0.002, 2), 0.0225, 0.001, _aine("pelti"), 0.110, 1)
	var ulos := Vector3(0.130, 0.259, 0.050)
	m.sorvi(ulos, Vector3.RIGHT, [Vector2(0.0205, 0.0), Vector2(0.0205, 0.0050), Vector2(0.0180, 0.0085), Vector2(0.0135, 0.0095), Vector2(0.0125, 0.0060), Vector2(0.0, 0.0050)], _aine("ritila"), 24)
	for k in 12:
		var a := TAU * k / 12.0
		m.sorvi(ulos + Vector3(0.0088, sin(a) * 0.0165, cos(a) * 0.0165), Vector3.RIGHT, [Vector2(0.0015, 0.0), Vector2(0.0, 0.0006)], muovi, 6)
	m.levy(Muoto.pyorista([Vector2(0.018, 0.246), Vector2(0.082, 0.252), Vector2(0.082, 0.270), Vector2(0.018, 0.264)], 0.007, 3), 0.0012, 0.0004, teras, 0.1318, 1)
	for dz: float in [-0.026, 0.026]:
		_pultti(m, Vector3(0.1328, 0.259 + dz * 0.1, 0.050 + dz), Vector3.RIGHT, 0.0050, teras)
	# Sytytystulppa ja paksu johto takana.
	m.sorvi(Vector3(-0.02, 0.262, 0.140), Vector3.BACK, [Vector2(0.011, 0.0), Vector2(0.011, 0.008), Vector2(0.007, 0.009), Vector2(0.006, 0.026), Vector2(0.0, 0.026)], alu, 14)
	m.sorvi(Vector3(-0.02, 0.262, 0.160), Vector3.BACK, [Vector2(0.0095, 0.0), Vector2(0.0095, 0.018), Vector2(0.006, 0.022), Vector2(0.0, 0.023)], muovi, 14)
	m.putki([Vector3(-0.02, 0.268, 0.174), Vector3(-0.022, 0.290, 0.178), Vector3(-0.040, 0.303, 0.170), Vector3(-0.056, 0.300, 0.146)], 0.0035, muovi, 8, 5)


## Pienet osat, jotka piirretään vain läheltä: valukirjaimet, tuulettimen ritilä, ruuvit, kannen salvat, ryypyn vipu ja jäähdytysaukot.
static func _pikkuosat(m: Muoto) -> void:
	var alu := _aine("alu")
	var muovi := _aine("muovi")
	_valuteksti(m, "KLIPPO", 0.026, 0.158, alu)
	_valuteksti(m, "1987", 0.013, 0.132, _aine("maali"))
	var viiva := []  # kirjainten alleviivaus kuvun pintaa pitkin
	for k in 9:
		var x := lerpf(-0.054, 0.054, k / 8.0)
		var z := -0.1775
		viiva.append(Vector3(x, _kuvun_y(Vector2(x, z).length()) + 0.0004, z))
	m.putki(viiva, 0.0013, alu, 6, 1)
	var ritila := _aine("ritila")  # tuulettimen ritilä: sisäkkäiset kehät ja pinnat
	for k in 8:
		var r := 0.0125 + k * 0.0068
		m.sorvi(TUULETIN, Vector3.UP, [Vector2(r - 0.0010, 0.0006), Vector2(r - 0.0010, 0.0022), Vector2(r + 0.0010, 0.0022), Vector2(r + 0.0010, 0.0006)], ritila, 32)
	for k in 32:
		var a := TAU * k / 32.0
		var u := Vector3(sin(a), 0, cos(a))
		m.tanko(TUULETIN + u * (0.012 if k % 2 == 0 else 0.032) + Vector3(0, 0.0014, 0), TUULETIN + u * 0.0645 + Vector3(0, 0.0014, 0), 0.0009, ritila, -1.0, 4)
	for c: Vector2 in [Vector2(-0.052, -0.102), Vector2(0.094, -0.102), Vector2(-0.052, 0.110), Vector2(0.094, 0.110)]:  # kannen ruuvit
		m.sorvi(Vector3(c.x, KANSI_Y, c.y), Vector3.UP, [Vector2(0.0068, 0.0), Vector2(0.0062, 0.0008), Vector2(0.0052, 0.0008), Vector2(0.0048, 0.0024), Vector2(0.0, 0.0030)], _aine("ritila"), 14)
		m.tanko(Vector3(c.x - 0.0036, KANSI_Y + 0.0029, c.y - 0.001), Vector3(c.x + 0.0036, KANSI_Y + 0.0029, c.y + 0.001), 0.0005, muovi, -1.0, 4)
	for s: Array in [[-0.129, -0.072], [-0.129, 0.056], [0.128, -0.05]]:  # kannen salvat
		m.levy(Muoto.pyorista([Vector2(s[1] - 0.008, 0.304), Vector2(s[1] + 0.008, 0.304), Vector2(s[1] + 0.008, 0.330), Vector2(s[1] - 0.008, 0.330)], 0.002, 2), 0.005, 0.0012, muovi, s[0], 1)
	# Ryypyn vipu vasemmassa kyljessä urassaan.
	m.levy(Muoto.pyorista([Vector2(-0.022, 0.2995), Vector2(0.026, 0.2995), Vector2(0.026, 0.3060), Vector2(-0.022, 0.3060)], 0.002, 2), 0.001, 0.0003, _aine("ritila"), -0.1262, 1)
	m.levy(Muoto.pyorista([Vector2(-0.012, 0.296), Vector2(-0.001, 0.296), Vector2(-0.002, 0.3115), Vector2(-0.011, 0.3115)], 0.003, 3), 0.007, 0.002, _aine("vipu"), -0.132, 2)
	for k in 7:  # ilmaraot etuseinässä
		m.tanko(Vector3(-0.09 + k * 0.022, 0.252, -0.1385), Vector3(-0.09 + k * 0.022, 0.280, -0.1398), 0.0018, _aine("ritila"), -1.0, 5)
	# Niitit vasemman olkapään päällä.
	for k in 7:
		var a := lerpf(-1.70, -1.38, k / 6.0)
		m.sorvi(Vector3(sin(a) * 0.217, 0.1685, cos(a) * 0.217 + 0.02), Vector3.UP, [Vector2(0.0036, -0.001), Vector2(0.0030, 0.0010), Vector2(0, 0.0016)], alu, 10)


## Koholla olevat valukirjaimet kuvun etuosassa, luettavissa leikkurin edestä. kork = kirjaimen korkeus, sade = rivin keskikohdan säde.
static func _valuteksti(m: Muoto, t: String, kork: float, sade: float, mat: Material) -> void:
	var tm := TextMesh.new()
	tm.text = t
	tm.font = Kyltit.fontti("virallinen")
	tm.font_size = 48
	tm.pixel_size = kork / 35.0
	tm.depth = 0.0022
	tm.curve_step = 2.0
	var o := m._pinta(mat)
	for si in tm.get_surface_count():
		var ar := tm.surface_get_arrays(si)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
		for i in ix:
			var x := -v[i].x
			var z := -sade + v[i].y
			o[0].append(Vector3(x, _kuvun_y(Vector2(x, z).length()) + v[i].z + 0.0007, z))
			o[1].append(Vector3(-n[i].x, n[i].z, n[i].y).normalized())


# --- Aisa ----------------------------------------------------------------------------------------------------------------

## Alaputket takapyörien korvakoista keskiniveleen (leikkurin kehys, kahva levossa).
static func _aisa_ala(m: Muoto) -> void:
	var kelta := _aine("kelta")
	var teras := _aine("teras")
	var suunta := (LEPO - NIVEL).normalized()
	for sx: float in [-1.0, 1.0]:
		var pts := [Vector3(sx * SARANA_X, 0.150, 0.186), Vector3(sx * SARANA_X, 0.156, 0.208), Vector3(sx * 0.219, 0.172, 0.236), Vector3(sx * 0.196, 0.214, 0.258),
			Vector3(sx * 0.120, 0.312, 0.284), Vector3(sx * 0.036, 0.420, 0.312)]
		m.putki(pts, func(t: float) -> float: return lerpf(0.0095, 0.0125, smoothstep(0.05, 0.3, t)), kelta, 14, 6)
		_pultti(m, Vector3(sx * (SARANA_X - 0.009), SARANA.y, SARANA.z), Vector3(-sx, 0, 0), 0.0058, teras)
	# Nivel: kaksi kiekkoa, läpipultti ja lukitusvipu mustalla nupilla.
	var etu := Vector3.RIGHT.cross(suunta).normalized()  # kiekkojen akseli (taakse alas)
	for s: float in [-1.0, 1.0]:
		m.sorvi(NIVEL + etu * 0.0135 * s, etu * s, [Vector2(0.0, 0.0), Vector2(0.043, 0.0), Vector2(0.0445, 0.0015), Vector2(0.0445, 0.0035), Vector2(0.043, 0.005), Vector2(0.024, 0.0055),
			Vector2(0.022, 0.0040), Vector2(0.0, 0.0040)], kelta, 32)
		_pultti(m, NIVEL + etu * 0.0178 * s, etu * s, 0.0085, teras)
	m.sorvi(NIVEL - etu * 0.0135, etu, [Vector2(0.0395, 0.0), Vector2(0.0395, 0.027)], teras, 28)
	var v0 := NIVEL - etu * 0.026
	var v1 := v0 + Vector3(0.012, 0.045, -0.012)
	var v2 := v1 + Vector3(0.002, 0.075, 0.004)
	m.putki([v0, v0 + Vector3(0.010, 0.012, -0.010), v1, v2], 0.0040, teras, 10, 5)
	m.sorvi(v2 - Vector3(0, 0.006, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.0085, 0.001), Vector2(0.0125, 0.026), Vector2(0.0115, 0.031), Vector2(0.0, 0.033)], _aine("muovi"), 18)


## Yläosa: kahvan keskikohta origossa, x kahvan suuntaan ja nivel kohdassa (0, -YLA, 0). Putket leviävät nivelestä ja kaartuvat
## U-kahvaksi, jonka yläosassa on punainen kumi. Suora osa ulottuu kämmenten yli (kanto.gd: kädet x ±0,17).
static func _aisa_yla(m: Muoto) -> void:
	var kelta := _aine("kelta")
	var kulma := 0.062  # taivutussäde
	var x1 := 0.282
	# Putken suunta nivelestä ylös ja kulman sivuamispisteet.
	var alas := Vector2(0.030, -YLA)
	var s := (Vector2(x1, 0) - alas).normalized()
	var kaanto := PI / 2.0 + asin(s.x)  # suunnan muutos kahvan suuntaan
	var t := kulma * tan(kaanto / 2.0)
	var kaari := []  # kaaren pisteet sivuputkesta kahvaan (x, y)
	var kesk := Vector2(x1 - t, -kulma)
	for k in 9:
		var a := lerpf(PI / 2.0 - kaanto, PI / 2.0, k / 8.0)
		kaari.append(kesk + Vector2(cos(a), sin(a)) * kulma)
	for sx: float in [-1.0, 1.0]:
		m.putki([Vector3(sx * alas.x, alas.y, 0), Vector3(sx * kaari[0].x, kaari[0].y, 0)], 0.0125, kelta, 14, 1)
		m.sorvi(Vector3(sx * alas.x, alas.y, 0), Vector3(sx * -s.x, -s.y, 0), [Vector2(0.0125, 0.0), Vector2(0.010, 0.006), Vector2(0.0, 0.008)], kelta, 14)
	var kumi := []
	var alku: Vector2 = kaari[0] - s * 0.105
	kumi.append(Vector3(-alku.x, alku.y, 0))
	for q: Vector2 in kaari:
		kumi.append(Vector3(-q.x, q.y, 0))
	for k in range(1, 6):
		kumi.append(Vector3(lerpf(-kesk.x, kesk.x, k / 6.0), 0, 0))
	for k in 9:
		kumi.append(Vector3(kaari[8 - k].x, kaari[8 - k].y, 0))
	kumi.append(Vector3(alku.x, alku.y, 0))
	m.putki(kumi, KAHVA_R, _aine("kahva"), 18, 1)
	for sx: float in [-1.0, 1.0]:  # kumin suut
		m.sorvi(Vector3(sx * alku.x, alku.y, 0), Vector3(sx * s.x, s.y, 0), [Vector2(0.0126, -0.0015), Vector2(0.0190, -0.0015), Vector2(0.0196, 0.003), Vector2(0.0180, 0.008)], _aine("kahva"), 18)
