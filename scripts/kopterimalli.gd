extends RefCounted
## Santun RC-helikopteri: 90-luvun 30-luokan bensakopteri (esikuvat: Kyosho Nexus 30 ja Commonsin 30-luokan kopterit, docs/pelin-sisalto.md).
## Punainen kuomu keltaisin raidoin ja iso tumma lasi, takaa avoin musta runko, jossa näkyvät hammaspyörä, moottorin jäähdytysrivat, valkoinen
## tankki ja äänenvaimennin, alumiininen pyrstöputki tukineen, siipiprofiiliset lavat, stabilointitanko meloineen ja taipuisat laskutelineet.
## -Z on eteen, sukset 0,14 m juuren alla. Verkot ovat välimuistissa: sama malli on lavalla ja lennossa.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")

const MASTO := Vector3(0, 0.205, 0.02)  # pääroottorin napa
const PYRSTO := Vector3(-0.030, 0.062, 0.668)  # pyrstöroottorin napa
const PUOMI_Y := 0.062
const LAPA := 0.565  # roottorin säde
const PYRSTOLAPA := 0.098
const EKS := 2.25  # kuomun poikkileikkauksen kulmikkuus
## Kuomun sivukuva keulasta taakse: [yläreuna z, y, alareuna z, y, puolileveys]. Takareuna on viisto: yläosa ulottuu mastoon, alaosa jää lyhyeksi.
const KUOMU := [[-0.320, -0.034, -0.320, -0.044, 0.006], [-0.308, -0.014, -0.311, -0.060, 0.027], [-0.278, 0.012, -0.288, -0.071, 0.046], [-0.228, 0.050, -0.248, -0.077, 0.062],
	[-0.172, 0.088, -0.200, -0.079, 0.071], [-0.115, 0.116, -0.152, -0.079, 0.075], [-0.064, 0.129, -0.110, -0.077, 0.074], [-0.024, 0.131, -0.080, -0.074, 0.070],
	[0.006, 0.126, -0.062, -0.070, 0.064]]

static var _verkot := {}


static func _aine(vari: Color, karheus: float, o := {}) -> ShaderMaterial:
	var p := {"vari": vari, "karheus": karheus, "lika": 0.12}
	p.merge(o, true)
	return B.shader_mat("res://shaders/leikkuri.gdshader", p)


## Malli solmuna. Pääroottorin metatieto "prop" (pyörii y:n ympäri) ja pyrstöroottorin "pyrsto" (pyörii x:n ympäri).
static func tee() -> Node3D:
	var n := Node3D.new()
	n.name = "RcHelikopteri"
	_osa(n, "Runko", _runko)
	var r := Node3D.new()
	r.position = MASTO
	r.set_meta("prop", true)
	n.add_child(r)
	_osa(r, "Roottori", _roottori)
	var p := Node3D.new()
	p.position = PYRSTO
	p.set_meta("pyrsto", true)
	n.add_child(p)
	_osa(p, "Pyrstoroottori", _pyrstoroottori)
	return n


static func _osa(n: Node3D, nimi: String, rakenna: Callable) -> void:
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		rakenna.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = v
	n.add_child(mi)


# --- Kuomu --------------------------------------------------------------------------------------------------------

## Kuomun käyrät tiheinä: [yläreuna, alareuna, puolileveys (x)].
static func _kuomukayrat() -> Array:
	var y := []
	var a := []
	var w := []
	for q: Array in KUOMU:
		y.append(Vector3(0, q[1], q[0]))
		a.append(Vector3(0, q[3], q[2]))
		w.append(Vector3(q[4], 0, 0))
	return [Muoto.kaari(y, 3), Muoto.kaari(a, 3), Muoto.kaari(w, 3)]


## Kuomun pinnan piste: t = 0 keula .. 1 takareuna, kulma 0 = oikea kylki, PI/2 = katto. irti = irti pinnasta (tarrat ja lasi).
static func _pinnalla(k: Array, t: float, kulma: float, irti := 0.0) -> Vector3:
	var n: int = (k[0] as PackedVector3Array).size() - 1
	var f := clampf(t, 0.0, 1.0) * n
	var i := mini(int(f), n - 1)
	var u := f - i
	var ya: Vector3 = (k[0][i] as Vector3).lerp(k[0][i + 1], u)
	var al: Vector3 = (k[1][i] as Vector3).lerp(k[1][i + 1], u)
	var lev: float = lerpf(k[2][i].x, k[2][i + 1].x, u)
	var c := cos(kulma)
	var s := sin(kulma)
	var suunta := Vector3(signf(c) * pow(absf(c), 2.0 / EKS), signf(s) * pow(absf(s), 2.0 / EKS), 0)
	var p := (ya + al) / 2.0 + (ya - al) / 2.0 * suunta.y + Vector3(lev * suunta.x, 0, 0)
	if irti > 0.0:
		var d := (k[0][mini(i + 1, n)] as Vector3) - (k[0][i] as Vector3)
		var nrm := Vector3(c / maxf(lev, 0.01), s / maxf((ya - al).length() / 2.0, 0.01), 0).normalized()
		if s > 0.0:
			nrm = (nrm + Vector3(0, d.z, -d.y).normalized() * s).normalized()
		p += nrm * irti
	return p


static func _kuomu(m: Muoto) -> void:
	var k := _kuomukayrat()
	var pun := _aine(Color(0.66, 0.035, 0.03), 0.22)
	var kel := _aine(Color(0.93, 0.62, 0.04), 0.25)
	var valk := _aine(Color(0.90, 0.89, 0.84), 0.28)
	var sisa := _aine(Color(0.10, 0.10, 0.11), 0.7)
	var g := []
	var g2 := []
	var n: int = (k[0] as PackedVector3Array).size() - 1
	for i in n + 1:
		var r := PackedVector3Array()
		var r2 := PackedVector3Array()
		for j in 32:
			var p := _pinnalla(k, float(i) / n, TAU * (j + 0.5) / 32.0)
			r.append(p)
			r2.append(p.lerp((k[0][i] + k[1][i]) / 2.0, 0.035))
		g.append(r)
		g2.append(r2)
	m.hila(g, pun)
	m.hila(g2.slice(n / 2), sisa, false, Muoto.TAITE, null, true)  # sisäpinta: takaa näkyy vain takaosa
	m.hila([g[-1], g2[-1]], pun)  # takareunan paksuus
	m.kansi(g[0], Vector3.FORWARD, pun)
	# Lasi: iso pisara katolta kyljille, musta tiiviste reunassa.
	var tiiviste := _aine(Color(0.03, 0.03, 0.035), 0.6)
	var lasi := _aine(Color(0.035, 0.045, 0.060), 0.05, {"lika": 0.05})
	for q: Array in [[0.0, 0.0008, tiiviste], [0.045, 0.0018, lasi]]:
		var w := []
		for i in 19:
			var c := -cos(PI * i / 18.0)  # tiheämmin päissä, jotta ne pyöristyvät
			var t := lerpf(0.215, 0.735, 0.5 + 0.5 * c * (1.0 - float(q[0])))
			var a := lerpf(0.95, 1.30, 0.5 + 0.5 * c) * pow(maxf(1.0 - pow(absf(c), 2.4), 0.0), 0.5) * (1.0 - float(q[0]))
			var rivi := PackedVector3Array()
			for j in 17:
				rivi.append(_pinnalla(k, t, PI / 2.0 + a * (j / 8.0 - 1.0), q[1]))
			w.append(rivi)
		m.avoin(w, q[2], Vector3(0, 0.75, -0.66))
	# Raidat kylkiä pitkin keulasta takareunaan: keltainen levenevä ja valkoinen ohut.
	for s: float in [-1.0, 1.0]:
		for q: Array in [[0.10, 1.0, -0.10, 0.10, 0.05, 0.34, kel], [0.12, 1.0, -0.22, -0.20, 0.03, 0.10, valk]]:
			var rivit := []
			for j in 5:  # viisi riviä: leveä raita seuraa kyljen kaarta
				var rivi := PackedVector3Array()
				for i in 25:
					var u := i / 24.0
					rivi.append(_pinnalla(k, lerpf(q[0], q[1], u), _puoli(lerpf(q[2], q[3], u * u) + lerpf(q[4], q[5], u) * (j / 4.0 - 0.5), s), 0.0009))
				rivit.append(rivi)
			m.avoin(rivit, q[6], Vector3(s, 0, 0))
	for s: float in [-1.0, 1.0]:  # kuomun kumitulpat kyljissä
		m.sorvi(_pinnalla(k, 0.80, _puoli(-0.55, s)), Vector3(s, -0.1, 0), [Vector2(0.0055, -0.001), Vector2(0.0055, 0.002), Vector2(0.004, 0.0035), Vector2(0, 0.004)], sisa, 12)


static func _puoli(a: float, s: float) -> float:
	return a if s > 0.0 else PI - a


# --- Runko --------------------------------------------------------------------------------------------------------

static func _laatikko(m: Muoto, k: Vector3, p: Vector3, mat: Material, eks := 7.0) -> void:
	var g := []
	for q: Array in [[-1.0, 0.94], [-0.94, 1.0], [0.94, 1.0], [1.0, 0.94]]:
		g.append(Muoto.soikio(k + Vector3(0, p.y * float(q[0]), 0), Vector3(p.x * float(q[1]), 0, 0), Vector3(0, 0, p.z * float(q[1])), 24, eks))
	m.loft(g, mat)


static func _runko(m: Muoto) -> void:
	_kuomu(m)
	var musta := _aine(Color(0.065, 0.066, 0.072), 0.5)
	var alu := _aine(Color(0.74, 0.75, 0.76), 0.30, {"metalli": 0.25})
	var teras := _aine(Color(0.50, 0.50, 0.52), 0.32, {"metalli": 0.35})
	var nailon := _aine(Color(0.86, 0.84, 0.74), 0.45)
	var pun := _aine(Color(0.70, 0.05, 0.03), 0.4)
	# Sivulevyt: alaosa (moottorin eteen asti) ja yläosa, välissä iso hammaspyörä.
	for x: float in [-0.029, 0.029]:
		m.levy(Muoto.pyorista([Vector2(-0.160, -0.060), Vector2(-0.160, 0.010), Vector2(-0.060, 0.034), Vector2(0.040, 0.034), Vector2(0.044, -0.030), Vector2(0.105, -0.058), Vector2(0.105, -0.074),
			Vector2(-0.120, -0.074)], 0.007, 3), 0.0022, 0.0008, musta, x, 2)
		m.levy(Muoto.pyorista([Vector2(-0.062, 0.053), Vector2(-0.034, 0.104), Vector2(0.066, 0.104), Vector2(0.134, 0.080), Vector2(0.134, 0.046), Vector2(0.100, 0.053)], 0.006, 3), 0.0022, 0.0008, musta, x, 2)
		for z: float in [-0.052, 0.088]:
			m.tanko(Vector3(x, 0.028 if z < 0.0 else -0.062, z), Vector3(x, 0.060, z), 0.0036, alu, -1.0, 8)
		for q: Vector2 in [Vector2(-0.030, 0.090), Vector2(0.058, 0.092), Vector2(0.112, 0.070), Vector2(-0.030, 0.022), Vector2(0.028, 0.022), Vector2(0.022, -0.060), Vector2(0.092, -0.066)]:
			m.sorvi(Vector3(x, q.y, q.x), Vector3(signf(x), 0, 0), [Vector2(0.0034, 0.001), Vector2(0.0034, 0.0036), Vector2(0.0014, 0.0040), Vector2(0.0014, 0.0028), Vector2(0, 0.0028)], teras, 8)
	for q: Array in [[0.100, 0.020], [0.060, 0.116]]:  # ylälevyn poikkituet
		m.tanko(Vector3(-0.029, q[0], q[1]), Vector3(0.029, q[0], q[1]), 0.004, alu, -1.0, 8)
	_laatikko(m, Vector3(0, 0.098, 0.020), Vector3(0.027, 0.006, 0.022), musta)  # maston laakeripesä
	# Hammaspyörä: hampaat kehällä, kevennysreiät tummina.
	var kehat := []
	for y: float in [0.0405, 0.0475]:
		var r := PackedVector3Array()
		for i in 96:
			var a := TAU * i / 96.0
			r.append(Vector3(0, y, 0.020) + Vector3(cos(a), 0, sin(a)) * (0.0545 if i % 2 == 0 else 0.0525))
		kehat.append(r)
	m.loft(kehat, nailon, true, 25.0)
	for i in 6:
		var a := TAU * i / 6.0
		for y: float in [1.0, -1.0]:
			m.sorvi(Vector3(cos(a) * 0.034, 0.044 + y * 0.0036, 0.020 + sin(a) * 0.034), Vector3(0, y, 0), [Vector2(0.0095, 0), Vector2(0.0095, 0.0003), Vector2(0, 0.0003)], musta, 12)
	m.sorvi(Vector3(0, 0.034, 0.020), Vector3.UP, [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.022), Vector2(0, 0.022)], alu, 16)
	_moottori(m, alu, teras, musta)
	# Pohjalevy ja sen päällä tankki.
	_laatikko(m, Vector3(0, -0.076, 0.030), Vector3(0.034, 0.003, 0.142), musta)
	var g := []
	for q: Array in [[-0.0735, 0.80], [-0.070, 0.95], [-0.060, 1.0], [-0.032, 1.0], [-0.022, 0.95], [-0.018, 0.78]]:
		g.append(Muoto.soikio(Vector3(0, q[0], 0.142), Vector3(0.030 * float(q[1]), 0, 0), Vector3(0, 0, 0.026 * float(q[1])), 28, 4.5))
	m.loft(g, _aine(Color(0.90, 0.89, 0.80), 0.35))
	m.sorvi(Vector3(0.010, -0.020, 0.142), Vector3.UP, [Vector2(0.007, 0), Vector2(0.007, 0.006), Vector2(0, 0.006)], pun, 12)
	m.putki([Vector3(0.010, -0.014, 0.142), Vector3(0.014, 0.000, 0.132), Vector3(0.020, -0.004, 0.108), Vector3(0.012, -0.016, 0.092)], 0.0016, _aine(Color(0.75, 0.45, 0.25), 0.4), 6, 4)  # polttoaineletku
	_pyrsto(m, musta, alu)
	_laskuteline(m, musta, alu, pun)
	_kamera(m, musta, alu)
	# Masto, kallistuslevy ja työntötangot servoilta.
	m.tanko(Vector3(0, 0.090, 0.020), Vector3(0, MASTO.y + 0.004, 0.020), 0.0048, teras, -1.0, 12)
	m.sorvi(Vector3(0, 0.139, 0.020), Vector3.UP, [Vector2(0.006, 0), Vector2(0.021, 0.001), Vector2(0.023, 0.003), Vector2(0.023, 0.007), Vector2(0.017, 0.008), Vector2(0.017, 0.014), Vector2(0.006, 0.015)], alu, 24)
	for q: Vector3 in [Vector3(-0.022, 0, 0.0), Vector3(0.022, 0, 0.0), Vector3(0, 0, 0.022)]:
		m.tanko(Vector3(q.x * 1.15, 0.100, 0.024 + q.z * 1.3), Vector3(q.x, 0.143, 0.020 + q.z), 0.0013, teras, -1.0, 6)


## Nelikulmainen kaksitahtimoottori sivulevyjen takana: kampikammio, jäähdytysrivat, hehkutulppa, kaasutin ja äänenvaimennin vasemmalla.
static func _moottori(m: Muoto, alu: Material, teras: Material, musta: Material) -> void:
	var o := Vector3(0, 0, 0.074)
	m.sorvi(o + Vector3(0, -0.073, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.020, 0), Vector2(0.021, 0.006), Vector2(0.021, 0.026), Vector2(0.015, 0.031), Vector2(0.015, 0.075), Vector2(0, 0.075)], alu, 20)
	for i in 7:
		var y := -0.040 + i * 0.0058
		_laatikko(m, o + Vector3(0, y, 0), Vector3(0.0235 + 0.0015 * sin(i * 0.9), 0.0011, 0.0215), alu, 5.0)
	m.sorvi(o + Vector3(0, 0.001, 0), Vector3.UP, [Vector2(0.015, 0), Vector2(0.013, 0.004), Vector2(0.004, 0.005), Vector2(0.004, 0.010), Vector2(0.0025, 0.011), Vector2(0.0025, 0.016), Vector2(0, 0.016)], teras, 12)
	m.tanko(o + Vector3(0.012, -0.052, -0.006), o + Vector3(0.040, -0.052, -0.010), 0.0080, alu, 0.0068, 14)  # kaasutin oikealla
	m.sorvi(o + Vector3(0.040, -0.052, -0.010), Vector3(1, 0, -0.14), [Vector2(0.0095, 0), Vector2(0.0120, 0.003), Vector2(0.0120, 0.012), Vector2(0.008, 0.015), Vector2(0, 0.015)], musta, 14)  # ilmanputsari
	m.putki([o + Vector3(-0.016, -0.022, 0), o + Vector3(-0.034, -0.022, 0.002), o + Vector3(-0.050, -0.030, -0.010), o + Vector3(-0.054, -0.040, -0.026)], 0.0072, teras, 12, 4)  # pakosarja
	var a := Vector3(-0.054, -0.043, -0.045)
	m.sorvi(a, Vector3(0, -0.03, 1), [Vector2(0, 0), Vector2(0.008, 0), Vector2(0.0165, 0.012), Vector2(0.0175, 0.016), Vector2(0.0175, 0.066), Vector2(0.0185, 0.067), Vector2(0.0185, 0.073), Vector2(0.0175, 0.074),
		Vector2(0.0175, 0.128), Vector2(0.0150, 0.136), Vector2(0.0060, 0.152), Vector2(0, 0.152)], alu, 22)
	m.putki([a + Vector3(0, -0.004, 0.148), a + Vector3(-0.002, -0.006, 0.170), a + Vector3(-0.010, -0.018, 0.186), a + Vector3(-0.018, -0.030, 0.192)], 0.0055, musta, 10, 4)  # silikoniletku
	for z: float in [0.020, 0.112]:  # vaimentimen kiinnikkeet pohjalevyyn
		m.putki([a + Vector3(0.012, -0.010, z), Vector3(-0.032, -0.074, a.z + z)], 0.0024, teras, 6, 1)


static func _pyrsto(m: Muoto, musta: Material, alu: Material) -> void:
	var valk := _aine(Color(0.90, 0.89, 0.84), 0.3)
	var pun := _aine(Color(0.66, 0.035, 0.03), 0.25)
	var kel := _aine(Color(0.93, 0.62, 0.04), 0.28)
	_laatikko(m, Vector3(0, PUOMI_Y, 0.118), Vector3(0.027, 0.016, 0.018), musta)
	m.tanko(Vector3(0, PUOMI_Y, 0.10), Vector3(0, PUOMI_Y, 0.655), 0.0105, alu, -1.0, 18)
	m.tanko(Vector3(0.013, PUOMI_Y + 0.006, 0.13), Vector3(0.013, PUOMI_Y + 0.006, 0.640), 0.0011, musta, -1.0, 6)  # pyrstön työntötanko ohjaimissaan
	for z: float in [0.22, 0.32, 0.53]:
		m.tanko(Vector3(0, PUOMI_Y, z), Vector3(0, PUOMI_Y, z + 0.008), 0.0122, musta, -1.0, 18)
		m.tanko(Vector3(0.012, PUOMI_Y + 0.006, z), Vector3(0.012, PUOMI_Y + 0.006, z + 0.008), 0.0034, musta, -1.0, 8)
	# Tuet pohjalevyltä vakaajan kiinnikkeeseen.
	const V := 0.428
	_laatikko(m, Vector3(0, PUOMI_Y - 0.001, V), Vector3(0.0135, 0.0150, 0.014), musta)
	for s: float in [-1.0, 1.0]:
		m.tanko(Vector3(s * 0.030, -0.066, 0.100), Vector3(s * 0.010, PUOMI_Y - 0.010, V), 0.0030, alu, -1.0, 8)
	# Vaakavakaaja kiinnikkeen päällä: taaksepäin viistot kärjet, punaiset päät.
	var tf := m.tf
	m.tf = tf * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, PUOMI_Y + 0.0155, 0))
	m.levy(Muoto.pyorista([Vector2(V - 0.030, -0.020), Vector2(V + 0.004, -0.108), Vector2(V + 0.034, -0.108), Vector2(V + 0.026, 0.0), Vector2(V + 0.034, 0.108), Vector2(V + 0.004, 0.108), Vector2(V - 0.030, 0.020)],
		0.006, 3), 0.0016, 0.0008, valk, 0.0, 2)
	for s: float in [-1.0, 1.0]:
		var pts := [Vector2(V - 0.0085, s * 0.075), Vector2(V + 0.0030, s * 0.1035), Vector2(V + 0.0325, s * 0.1035), Vector2(V + 0.0302, s * 0.075)]
		m.levy(PackedVector2Array(pts), 0.0021, 0.0002, pun, 0.0, 1)
	m.tf = tf
	# Pyrstövaihde, nuolen muotoinen pystyvakaaja oikealla puolella ja raidat.
	_laatikko(m, Vector3(0, PUOMI_Y, 0.660), Vector3(0.0125, 0.0130, 0.018), musta)
	m.tanko(Vector3(-0.010, PUOMI_Y, PYRSTO.z), Vector3(-0.034, PUOMI_Y, PYRSTO.z), 0.0040, alu, -1.0, 10)
	m.levy(Muoto.pyorista([Vector2(0.624, PUOMI_Y + 0.004), Vector2(0.694, PUOMI_Y + 0.094), Vector2(0.728, PUOMI_Y + 0.094), Vector2(0.692, PUOMI_Y), Vector2(0.722, PUOMI_Y - 0.104), Vector2(0.690, PUOMI_Y - 0.104)],
		0.006, 3), 0.0016, 0.0008, valk, 0.0146, 2)
	for q: Array in [[0.050, 0.066, kel], [0.070, 0.086, pun], [-0.058, -0.074, kel], [-0.078, -0.098, pun]]:
		var f := func(y: float, taka: bool) -> float:
			if y > 0.0:
				return 0.692 + 0.036 * y / 0.094 - 0.0035 if taka else 0.624 + 0.070 * (y - 0.004) / 0.090 + 0.0035
			return 0.692 - 0.030 * y / 0.104 - 0.0035 if taka else 0.624 - 0.066 * (y - 0.004) / 0.108 + 0.0035
		var pts2 := [Vector2(f.call(q[0], false), PUOMI_Y + q[0]), Vector2(f.call(q[1], false), PUOMI_Y + q[1]), Vector2(f.call(q[1], true), PUOMI_Y + q[1]), Vector2(f.call(q[0], true), PUOMI_Y + q[0])]
		m.levy(PackedVector2Array(pts2), 0.0021, 0.0002, q[2], 0.0146, 1)


## Kaksi muovikaarta ja alumiiniputket, joiden päissä punaiset tulpat. Putkien pohja y = -0,14.
static func _laskuteline(m: Muoto, musta: Material, alu: Material, pun: Material) -> void:
	for z: float in [-0.085, 0.088]:
		var pts := Muoto.kaari([Vector3(-0.108, -0.1345, z), Vector3(-0.096, -0.112, z), Vector3(-0.066, -0.088, z), Vector3(-0.030, -0.0805, z), Vector3(0.030, -0.0805, z), Vector3(0.066, -0.088, z),
			Vector3(0.096, -0.112, z), Vector3(0.108, -0.1345, z)], 4)
		var g := []
		for i in pts.size():
			var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var lev := lerpf(0.0075, 0.0125, smoothstep(0.1, 0.03, absf(pts[i].x)))
			g.append(Muoto.soikio(pts[i], Vector3(-d.y, d.x, 0) * 0.0028, Vector3(0, 0, lev), 12, 4.0))
		m.loft(g, musta)
		for s: float in [-1.0, 1.0]:
			m.tanko(Vector3(s * 0.108, -0.1333, z - 0.011), Vector3(s * 0.108, -0.1333, z + 0.011), 0.0067, musta, -1.0, 12)
	for s: float in [-1.0, 1.0]:
		var x := s * 0.108
		m.putki([Vector3(x, -0.1165, -0.236), Vector3(x, -0.1270, -0.222), Vector3(x, -0.1340, -0.200), Vector3(x, -0.1350, -0.170), Vector3(x, -0.1350, 0.0), Vector3(x, -0.1350, 0.170)], 0.0050, alu, 10, 4)
		m.sorvi(Vector3(x, -0.1350, 0.158), Vector3.BACK, [Vector2(0.0050, 0), Vector2(0.0056, 0.001), Vector2(0.0056, 0.016), Vector2(0.004, 0.019), Vector2(0, 0.019)], pun, 12)
		m.sorvi(Vector3(x, -0.1235, -0.2265), Vector3(0, 0.62, -0.78), [Vector2(0.0050, 0), Vector2(0.0062, 0.001), Vector2(0.0062, 0.016), Vector2(0.004, 0.019), Vector2(0, 0.019)], pun, 12)
	# Antenni muoviputkessa oikean suksen vieressä taakse.
	var oranssi := _aine(Color(0.90, 0.30, 0.06), 0.45)
	m.putki([Vector3(0.030, -0.074, 0.060), Vector3(0.080, -0.100, 0.066), Vector3(0.0995, -0.1245, 0.090), Vector3(0.0995, -0.1250, 0.180), Vector3(0.0995, -0.1230, 0.330)], 0.0017, oranssi, 6, 4)


## Kompakti filmikamera keulan alla alumiinilevyllä: kiinni ilmastointiteipillä, linssi eteenpäin.
static func _kamera(m: Muoto, musta: Material, alu: Material) -> void:
	_laatikko(m, Vector3(0, -0.0815, -0.160), Vector3(0.018, 0.0014, 0.066), alu)
	var o := Vector3(0, -0.1075, -0.200)
	var kuori := _aine(Color(0.085, 0.085, 0.092), 0.45)
	var g := []
	for q: Array in [[-0.0500, 0.90], [-0.0480, 1.0], [0.0480, 1.0], [0.0500, 0.90]]:
		g.append(Muoto.soikio(o + Vector3(q[0], 0, 0), Vector3(0, 0, 0.0155 * float(q[1])), Vector3(0, 0.0245 * float(q[1]), 0), 28, 6.0))
	m.loft(g, kuori)
	var e := o + Vector3(0.004, -0.003, -0.0150)
	m.sorvi(e, Vector3.FORWARD, [Vector2(0.0215, 0), Vector2(0.0215, 0.002), Vector2(0.0190, 0.0025)], alu, 24)
	m.sorvi(e, Vector3.FORWARD, [Vector2(0.0195, 0), Vector2(0.0195, 0.004), Vector2(0.0165, 0.005), Vector2(0.0165, 0.011), Vector2(0.0145, 0.0115), Vector2(0.0115, 0.006), Vector2(0, 0.006)], musta, 24)
	m.sorvi(e + Vector3(0, 0, -0.0062), Vector3.FORWARD, [Vector2(0.0100, 0), Vector2(0.0070, 0.0022), Vector2(0, 0.0030)], _aine(Color(0.04, 0.05, 0.12), 0.05), 18)
	for q: Array in [[Vector3(0.034, 0.0150, -0.0152), Vector3(0.0110, 0.0055, 0.0012), _aine(Color(0.86, 0.87, 0.88), 0.2)], [Vector3(0.010, 0.0180, -0.0152), Vector3(0.0065, 0.0035, 0.0010), musta],
			[Vector3(0.034, 0.0248, 0.0), Vector3(0.0060, 0.0014, 0.0060), alu]]:  # salama, etsin ja laukaisin
		_laatikko(m, o + (q[0] as Vector3), q[1], q[2])
	var teippi := _aine(Color(0.56, 0.57, 0.59), 0.42, {"metalli": 0.35, "lika": 0.3})
	g = []
	for q: Array in [[-0.0380, 1.0], [-0.0180, 1.0]]:
		g.append(Muoto.soikio(o + Vector3(q[0], 0.0022, 0), Vector3(0, 0, 0.0163), Vector3(0, 0.0275, 0), 28, 6.0))
	m.hila(g, teippi)


# --- Roottorit ----------------------------------------------------------------------------------------------------

## Siipiprofiili: etureuna -z, jänne l, paksuus h, kärki terävä takana.
static func _profiili(kesk: Vector3, l: float, h: float, nousu: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var kanta := Basis(Vector3.RIGHT, nousu)
	for k in 18:
		var a := TAU * (k + 0.5) / 18.0
		var u := (1.0 - cos(a)) / 2.0  # 0 etureuna, 1 jättöreuna
		var y := h * 1.35 * sqrt(u) * (1.0 - u) * (1.0 if a < PI else -1.0) + (0.0004 if a < PI else -0.0004)
		out.append(kesk + kanta * Vector3(0, y, (u - 0.30) * l))
	return out


static func _roottori(m: Muoto) -> void:
	var musta := _aine(Color(0.065, 0.066, 0.072), 0.45)
	var alu := _aine(Color(0.76, 0.77, 0.78), 0.28, {"metalli": 0.25})
	var teras := _aine(Color(0.50, 0.50, 0.52), 0.32, {"metalli": 0.35})
	var valk := _aine(Color(0.90, 0.89, 0.83), 0.3)
	var pun := _aine(Color(0.68, 0.035, 0.03), 0.3)
	var kel := _aine(Color(0.93, 0.62, 0.04), 0.3)
	_laatikko(m, Vector3(0, 0, 0), Vector3(0.017, 0.011, 0.013), alu)  # keskiö
	m.sorvi(Vector3(0, 0.010, 0), Vector3.UP, [Vector2(0.008, 0), Vector2(0.013, 0.003), Vector2(0.013, 0.006), Vector2(0.009, 0.008), Vector2(0, 0.009)], pun, 18)
	for kaanto: float in [0.0, PI]:
		m.tf = Transform3D(Basis(Vector3.UP, kaanto), Vector3.ZERO)
		m.tanko(Vector3(0.012, 0, 0), Vector3(0.052, 0, 0), 0.0045, teras, -1.0, 12)
		m.sorvi(Vector3(0.024, 0, 0), Vector3.RIGHT, [Vector2(0.004, 0), Vector2(0.0105, 0), Vector2(0.0105, 0.020), Vector2(0.008, 0.026), Vector2(0.004, 0.026)], musta, 16)
		for y: float in [-1.0, 1.0]:  # lapapitimen haarukka ja pultti
			_laatikko(m, Vector3(0.066, y * 0.0062, 0), Vector3(0.026, 0.0024, 0.0105), musta)
			m.sorvi(Vector3(0.080, y * 0.0084, 0), Vector3(0, y, 0), [Vector2(0.0045, 0), Vector2(0.0045, 0.003), Vector2(0, 0.003)], teras, 6)
		m.tanko(Vector3(0.046, 0, -0.008), Vector3(0.046, 0, -0.026), 0.0028, musta, -1.0, 8)  # nousukulman varsi ja tanko kallistuslevylle
		m.tanko(Vector3(0.046, 0, -0.024), Vector3(0.017, -0.053, -0.010), 0.0012, teras, -1.0, 6)
		# Lapa: tyvi kapenee pitimeen, kärjessä keltainen ja punainen nauha. Etureuna pyörimissuuntaan (-z).
		var osat := [[[0.070, 0.026, 0.0070], [0.095, 0.034, 0.0070], [0.120, 0.046, 0.0066], [0.440, 0.046, 0.0060]], [[0.440, 0.046, 0.0060], [0.490, 0.046, 0.0058]],
			[[0.490, 0.046, 0.0058], [LAPA - 0.006, 0.045, 0.0054], [LAPA, 0.040, 0.0030]]]
		for i in 3:
			var g := []
			for q: Array in osat[i]:
				g.append(_profiili(Vector3(q[0], 0.012 * pow(float(q[0]) / LAPA, 2.0) * -0.4, 0), q[1], q[2], 0.07))
			m.loft(g, [valk, kel, pun][i], i != 1)
	m.tf = Transform3D.IDENTITY
	# Stabilointitanko melat päissä, keinu ja painot.
	const Y := -0.030
	_laatikko(m, Vector3(0, Y, 0), Vector3(0.012, 0.0055, 0.016), musta)
	m.tanko(Vector3(0, Y, -0.180), Vector3(0, Y, 0.180), 0.0016, teras, -1.0, 8)
	for s: float in [-1.0, 1.0]:
		m.tanko(Vector3(0, Y, s * 0.096), Vector3(0, Y, s * 0.106), 0.0055, alu, -1.0, 12)
		m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0 if s < 0.0 else -PI / 2.0), Vector3.ZERO)
		var g := []
		for q: Array in [[0.150, 0.034, 0.0050], [0.154, 0.040, 0.0064], [0.206, 0.040, 0.0064], [0.212, 0.034, 0.0036]]:
			g.append(_profiili(Vector3(q[0], Y, 0), q[1], q[2], 0.0))
		m.loft(g, musta)
		m.tf = Transform3D.IDENTITY
		m.tanko(Vector3(s * 0.014, Y, 0), Vector3(s * 0.014, -0.052, 0), 0.0012, teras, -1.0, 6)


## Pyrstöroottori: pyörii x:n ympäri, lavat y:n suunnassa.
static func _pyrstoroottori(m: Muoto) -> void:
	var musta := _aine(Color(0.065, 0.066, 0.072), 0.45)
	var valk := _aine(Color(0.90, 0.89, 0.83), 0.3)
	var pun := _aine(Color(0.68, 0.035, 0.03), 0.3)
	m.sorvi(Vector3(0.006, 0, 0), Vector3.LEFT, [Vector2(0, 0), Vector2(0.0075, 0), Vector2(0.0075, 0.010), Vector2(0.004, 0.013), Vector2(0, 0.013)], musta, 14)
	for s: float in [-1.0, 1.0]:
		m.tf = Transform3D(Basis(Vector3.BACK, PI / 2.0 * s), Vector3.ZERO)
		m.tanko(Vector3(0.004, 0, 0), Vector3(0.026, 0, 0), 0.0050, musta, 0.0042, 10)
		for q: Array in [[[[0.018, 0.013, 0.0040], [0.030, 0.021, 0.0036], [0.078, 0.023, 0.0032]], valk], [[[0.078, 0.023, 0.0032], [PYRSTOLAPA - 0.003, 0.022, 0.0028], [PYRSTOLAPA, 0.018, 0.0018]], pun]]:
			var g := []
			for r: Array in q[0]:
				g.append(_profiili(Vector3(r[0], 0, 0), r[1], r[2], 0.12))
			m.loft(g, q[1])
	m.tf = Transform3D.IDENTITY
