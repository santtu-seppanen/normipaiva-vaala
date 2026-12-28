extends Node3D
## Santun RC-helikopterin laskeutumislava mökin pihalla (drone_game.gd make_pad): vanerilevy vaakasuorassa kahden juoksun päällä, tolpat
## rinteeseen asti (maata ei tasoiteta), maalattu H, ja vieressä omalla maanpinnallaan bensakanisteri ja radio-ohjain lautalaatikon päällä.
## Origo levyn alapinnan keskellä. maahan(mokki) asettaa korkeuden näkyvän maan mukaan; maa(x, z) = maanpinta lavan omassa kehyksessä.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")

const PUOLI := 0.85  # levyn puolikas (m)
const VANERI := 0.018
const VARA := 0.045  # levyn alapinta korkeimman maan yllä: juoksu mahtuu väliin
const OHJAIN := Vector3(1.32, 0, -0.32)
const KANISTERI := Vector3(1.30, 0, 0.26)

static var _aineet := {}


static func _puu(vari: Color, akseli: Vector3, siemen: float) -> ShaderMaterial:
	return B.shader_mat("res://shaders/lauta.gdshader", {"vari": vari, "akseli": akseli, "karheus": 0.8, "siemen": siemen})


static func _aine(vari: Color, karheus: float, o := {}) -> ShaderMaterial:
	var p := {"vari": vari, "karheus": karheus}
	p.merge(o)
	return B.shader_mat("res://shaders/leikkuri.gdshader", p)


## Levyn alapinnan korkeus: korkein maa levyn alla + VARA. maa(x, z) = maanpinta samassa kehyksessä kuin keskipiste.
static func korkeus(keski: Vector3, maa: Callable) -> float:
	var y := -INF
	for i in 5:
		for j in 5:
			y = maxf(y, maa.call(keski.x + (i - 2) * PUOLI / 2.0, keski.z + (j - 2) * PUOLI / 2.0))
	return y + VARA


## Pihan rakennuksen lopussa (mokki.gd _rakennus_loppuun).
func maahan(mokki: Node3D) -> void:
	position = mokki.drone_pinta()
	rakenna(func(x: float, z: float) -> float:
		var p := transform * Vector3(x, 0, z)
		return mokki.pinta_h(p.x, p.z) - position.y)


func rakenna(maa: Callable) -> void:
	for c in get_children():
		c.free()
	_lava(maa)
	var o := _ohjain()
	o.position = OHJAIN + Vector3(0, _alin(maa, OHJAIN, 0.20), 0)
	o.rotation.y = 0.22
	add_child(o)
	var k := _kanisteri()
	k.position = KANISTERI + Vector3(0, _alin(maa, KANISTERI, 0.12), 0)
	k.rotation.y = -0.35
	add_child(k)


## Esineen pohja maan keskikorkeudelle (pohja painuu hiekkaan enintään rinteen verran, ei leiju).
static func _alin(maa: Callable, p: Vector3, r: float) -> float:
	var y := INF
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		y = minf(y, maa.call(p.x + s.x * r, p.z + s.y * r))
	return y + 0.004


func _lava(maa: Callable) -> void:
	var m := Muoto.new()
	var vaneri := _puu(Color(0.60, 0.46, 0.29), Vector3.BACK, 3.0)
	var viilu := _puu(Color(0.34, 0.24, 0.14), Vector3.RIGHT, 5.0)
	var maali := _aine(Color(0.86, 0.85, 0.79), 0.75, {"lika": 0.45})
	_laatikko(m, Vector3(0, VANERI / 2.0, 0), Vector3(PUOLI, VANERI / 2.0, PUOLI), vaneri)
	for y: float in [0.005, 0.0115]:  # vanerin ristiviilut levyn reunassa
		_laatikko(m, Vector3(0, y, 0), Vector3(PUOLI + 0.0008, 0.0013, PUOLI + 0.0008), viilu)
	# Maalattu rengas ja H levyn pinnassa.
	var ulko := PackedVector3Array()
	var sisa := PackedVector3Array()
	for i in 64:
		var a := TAU * i / 64.0
		var heitto := 0.004 * sin(a * 7.0) + 0.002 * sin(a * 17.0)  # sudin jälki
		ulko.append(Vector3(cos(a) * (0.78 + heitto), VANERI + 0.0012, sin(a) * (0.78 + heitto)))
		sisa.append(Vector3(cos(a) * (0.70 - heitto), VANERI + 0.0012, sin(a) * (0.70 - heitto)))
	ulko.append(ulko[0])
	sisa.append(sisa[0])
	m.avoin([ulko, sisa], maali, Vector3.UP)
	for x: float in [-0.22, 0.22]:
		_laatikko(m, Vector3(x, VANERI, 0), Vector3(0.045, 0.0012, 0.31), maali)
	_laatikko(m, Vector3(0, VANERI, 0), Vector3(0.18, 0.0012, 0.045), maali)
	# Juoksut (kakkosnelonen lappeellaan) ja tolpat, joiden pituus tulee rinteestä.
	var lankku := _puu(Color(0.44, 0.33, 0.21), Vector3.RIGHT, 8.0)
	var tolppa := _puu(Color(0.38, 0.28, 0.18), Vector3.UP, 11.0)
	for z: float in [-0.66, 0.66]:
		_laatikko(m, Vector3(0, -0.0215, z), Vector3(PUOLI - 0.01, 0.0210, 0.048), lankku)
		for x: float in [-0.74, 0.0, 0.74]:
			var g: float = maa.call(x, z)
			if g < -0.052:
				var ala := g - 0.10
				_laatikko(m, Vector3(x, (ala - 0.043) / 2.0, z), Vector3(0.048, (-0.043 - ala) / 2.0, 0.040), tolppa)
	# Ruuvien kannat juoksujen kohdalla.
	var ruuvi := _aine(Color(0.62, 0.60, 0.54), 0.4, {"metalli": 0.8, "ruoste": 0.3})
	for z: float in [-0.66, 0.66]:
		for k in 5:
			var p := Vector3((k - 2) * 0.39, VANERI, z + 0.012 * (k % 2))
			m.tanko(p, p + Vector3(0, 0.0014, 0), 0.0045, ruuvi, 0.0036, 8)
	m.solmu(self, "Lava")


static func _laatikko(m: Muoto, k: Vector3, p: Vector3, mat: Material) -> void:
	var g := []
	for s: float in [-1.0, 1.0]:
		g.append(PackedVector3Array([k + Vector3(-p.x, s * p.y, -p.z), k + Vector3(p.x, s * p.y, -p.z), k + Vector3(p.x, s * p.y, p.z), k + Vector3(-p.x, s * p.y, p.z)]))
	m.loft(g, mat, true, 0.3)


## Punainen 10 litran peltikanisteri: pyöristetty runko, kylkien prässäykset, saumat, kahva ja kaatonokan korkki.
func _kanisteri() -> Node3D:
	var n := Node3D.new()
	n.name = "Kanisteri"
	var m := Muoto.new()
	var pun := _aine(Color(0.62, 0.055, 0.04), 0.38, {"metalli": 0.15, "lika": 0.5, "ruoste": 0.35})
	var musta := _aine(Color(0.035, 0.035, 0.04), 0.5, {"lika": 0.3})
	var g := []
	for q: Array in [[0.0, 0.90], [0.006, 0.975], [0.014, 1.0], [0.250, 1.0], [0.268, 0.985], [0.282, 0.93], [0.288, 0.86]]:
		g.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(0.130 * q[1], 0, 0), Vector3(0, 0, 0.066 * lerpf(1.0, q[1], 1.6)), 48, 7.0))
	m.loft(g, pun)
	for y: float in [0.016, 0.262]:  # pohjan ja kannen saumaharjanteet
		var s := []
		for q: Array in [[-0.005, 1.0], [-0.0025, 1.022], [0.0025, 1.022], [0.005, 1.0]]:
			s.append(Muoto.soikio(Vector3(0, y + q[0], 0), Vector3(0.130 * q[1], 0, 0), Vector3(0, 0, 0.066 * lerpf(1.0, q[1], 1.5)), 48, 7.0))
		m.loft(s, pun, false)
	for z: float in [-1.0, 1.0]:  # prässätty X kyljissä
		for x: float in [-1.0, 1.0]:
			m.putki([Vector3(-0.085 * x, 0.055, z * 0.0640), Vector3(0, 0.139, z * 0.0650), Vector3(0.085 * x, 0.223, z * 0.0640)], 0.0065, pun, 10, 3)
	m.putki([Vector3(-0.085, 0.284, 0), Vector3(-0.080, 0.318, 0), Vector3(-0.050, 0.328, 0), Vector3(0.012, 0.328, 0), Vector3(0.040, 0.318, 0), Vector3(0.045, 0.284, 0)], 0.0075, pun, 10, 5)
	m.sorvi(Vector3(0.092, 0.280, 0), Vector3(0.18, 1.0, 0), [Vector2(0.0, 0), Vector2(0.024, 0), Vector2(0.024, 0.020), Vector2(0.021, 0.022), Vector2(0.0, 0.022)], pun, 20)
	var hammas := []  # korkin rihlat
	for q: Array in [[0.020, 0.92], [0.023, 1.0], [0.040, 1.0], [0.044, 0.88], [0.0445, 0.02]]:
		hammas.append(Vector2(0.0275 * float(q[1]), q[0]))
	m.sorvi(Vector3(0.092, 0.280, 0), Vector3(0.18, 1.0, 0), hammas, musta, 20)
	m.solmu(n)
	return n


## 90-luvun radio-ohjain selällään lautalaatikon päällä: kaksi sauvaa, mittari, virtakytkin, trimmit, kantolenkki ja teleskooppiantenni.
func _ohjain() -> Node3D:
	var n := Node3D.new()
	n.name = "Ohjain"
	var m := Muoto.new()
	var lauta := _puu(Color(0.47, 0.35, 0.22), Vector3.RIGHT, 21.0)
	var paaty := _puu(Color(0.43, 0.32, 0.20), Vector3.BACK, 17.0)
	const L := Vector3(0.22, 0.24, 0.16)  # laatikko: puolipituus, korkeus, puolileveys
	for k in 3:  # kyljet raollisista laudoista
		var y := 0.036 + k * 0.080
		for s: float in [-1.0, 1.0]:
			_laatikko(m, Vector3(0, y, s * (L.z - 0.007)), Vector3(L.x, 0.036, 0.007), lauta)
			_laatikko(m, Vector3(s * (L.x - 0.022), y, 0), Vector3(0.008, 0.036, L.z - 0.015), paaty)
	for k in 4:  # kansi
		_laatikko(m, Vector3(0, L.y - 0.001, (k - 1.5) * 0.082), Vector3(L.x + 0.006, 0.007, 0.0385), lauta)
	var pinta := L.y + 0.006
	var kuori := _aine(Color(0.055, 0.058, 0.065), 0.55, {"lika": 0.25})
	var levy := _aine(Color(0.50, 0.51, 0.53), 0.35, {"metalli": 0.7, "lika": 0.2})
	var kromi := _aine(Color(0.72, 0.73, 0.75), 0.2, {"metalli": 0.95})
	var valkoinen := _aine(Color(0.85, 0.84, 0.76), 0.5)
	var punainen := _aine(Color(0.7, 0.06, 0.04), 0.4)
	var g := []
	for q: Array in [[0.0, 0.94], [0.005, 1.0], [0.040, 1.0], [0.046, 0.975], [0.048, 0.94]]:
		g.append(Muoto.soikio(Vector3(0, pinta + q[0], 0), Vector3(0.093 * q[1], 0, 0), Vector3(0, 0, 0.090 * q[1]), 40, 6.0))
	m.loft(g, kuori)
	var y0 := pinta + 0.048
	g = []
	for q: Array in [[-0.001, 1.0], [0.0012, 1.0], [0.0016, 0.985]]:
		g.append(Muoto.soikio(Vector3(0, y0 + q[0], 0.004), Vector3(0.080 * q[1], 0, 0), Vector3(0, 0, 0.074 * q[1]), 40, 7.0))
	m.loft(g, levy)
	for sx: float in [-1.0, 1.0]:
		var p := Vector3(sx * 0.045, y0 + 0.0014, 0.012)
		m.sorvi(p, Vector3.UP, [Vector2(0.0265, 0), Vector2(0.0265, 0.003), Vector2(0.022, 0.0038), Vector2(0.014, 0.0010), Vector2(0, 0.0010)], kuori, 24)
		var k := (Vector3.UP + Vector3(sx * 0.05, 0, -0.10 if sx < 0.0 else 0.06)).normalized()
		m.sorvi(p, k, [Vector2(0.0, 0.0), Vector2(0.009, 0.001), Vector2(0.008, 0.006), Vector2(0.0025, 0.009), Vector2(0.0025, 0.026), Vector2(0.0045, 0.027), Vector2(0.0045, 0.037), Vector2(0.0035, 0.038), Vector2(0, 0.038)], kromi, 14)
		_laatikko(m, p + Vector3(0, 0.0012, 0.035), Vector3(0.016, 0.0012, 0.0035), kuori)  # trimmiliukujen urat
		_laatikko(m, p + Vector3(0.004 * sx, 0.003, 0.035), Vector3(0.0025, 0.0025, 0.0030), valkoinen)
	_laatikko(m, Vector3(0, y0 + 0.003, -0.046), Vector3(0.021, 0.003, 0.012), kuori)  # akkumittari
	_laatikko(m, Vector3(0, y0 + 0.0062, -0.046), Vector3(0.018, 0.0004, 0.009), valkoinen)
	m.tanko(Vector3(0.002, y0 + 0.0072, -0.039), Vector3(0.009, y0 + 0.0072, -0.053), 0.0006, punainen, 0.0004, 5)
	_laatikko(m, Vector3(0, y0 + 0.003, 0.046), Vector3(0.006, 0.003, 0.010), punainen)  # virtakytkin
	m.putki([Vector3(-0.012, y0, -0.070), Vector3(-0.012, y0 + 0.014, -0.074), Vector3(0.012, y0 + 0.014, -0.074), Vector3(0.012, y0, -0.070)], 0.0018, kromi, 8, 4)  # kantolenkki
	var a := Vector3(0.0, pinta + 0.030, -0.088)
	var d := Vector3(0.06, 0.62, -0.78).normalized()
	m.tanko(a, a + d * 0.022, 0.0065, kuori, 0.0055, 12)
	for i in 5:  # teleskooppiantenni: joka jatke edellistä ohuempi
		m.tanko(a + d * (0.02 + i * 0.17), a + d * (0.02 + (i + 1) * 0.17), 0.0038 - i * 0.0006, kromi, -1.0, 8)
	var nuppi := a + d * 0.87
	m.sorvi(nuppi, d, [Vector2(0, 0), Vector2(0.0035, 0.001), Vector2(0.0035, 0.006), Vector2(0, 0.007)], kromi, 10)
	m.solmu(n)
	return n
