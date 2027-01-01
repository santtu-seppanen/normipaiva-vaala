extends RefCounted
## Rallin ohjaamo pelaajan silmistä (ralli_game.gd): kojelauta mittaristoineen, kääntyvä ratti, soitin, taustapeili ja siinä heiluvat
## nopat ja tuoksukuusi. Jokaisella autolla on oma kojelauta esikuvansa mukaan: Lada 2105/2107 (kromirenkaiset mittarit ja
## liukusäätimet), Volvo 240 (kulmikas kotelo ja puulista) ja Saab 900 (ajajaa kohti kääntyvä taulu ja pyöreät säätimet).
## Painatukset ovat yhdessä kuvassa (tools/ralli/mittarit.py); nopeusmittarin ja kierroslukumittarin neulat ovat verkkoja ja liikkuvat.
## Kojelauta rakennetaan vyölinjan yläpuolelle, koska kori on umpinainen siihen asti (vehicles.gd _cabin).
## Mitat: x auton poikki, d = etäisyys mittaritaulun tasosta kuljettajaa kohti, y = korkeus vyölinjasta (_p).
## Kuvat: tools/testit/ohjaamo_kuvat.tscn.

const B := preload("res://scripts/build.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Koristeet := preload("res://scripts/auto_koristeet.gd")
const Muoto := preload("res://scripts/auto_muoto.gd")
const Osat := preload("res://scripts/auto_osat.gd")
const KUVA := "res://assets/ralli/mittarit.png"  # load, ei preload: assets/ralli puuttuu selaimen kokeiluversiosta

const TAULU := 0.18  # mittaritaulu on näin paljon ratin navan edessä (m)
const KASIEN_KAANTO := 0.5  # rad, näin pitkälle kädet kulkevat ratin mukana
const KALLISTUS := 30.0  # ratin tason kallistus (°), sama akseli kuin Vehicles.kadet_rattiin
const RATTI_R := 0.1775
const KEHA := 0.0145  # ratin kehän paksuuden puolikas
const PX := 1024.0  # taulun leveys kuvassa
const TAULU_W := 0.334
const TAULU_H := TAULU_W * 346.0 / PX

## Mittarit: kohta = taulun yläreuna kuvassa (px), neulat [x, y, pituus (px), kulma nollassa ja täydessä (°)]. Samat luvut kuin
## tools/ralli/mittarit.py:ssä. kotelo = taulun polku ylhäältä katsottuna (x, d), soitin = soittimen keskikohdan x.
const MITTARIT := {
	"lada": {"kohta": 0, "nopeus": [700, 173, 118, -126.0, 126.0, 180.0], "kierros": [300, 173, 118, -126.0, 126.0], "neula": Color(0.95, 0.93, 0.88),
		"kotelo": [Vector2(-0.53, 0), Vector2(0.21, 0)], "soitin": -0.052, "muovi": Color(0.075, 0.073, 0.072), "ala": Color(0.06, 0.058, 0.057),
		"noppa": Color(0.86, 0.1, 0.42), "tapla": Color(0.95, 0.95, 0.92)},
	"volvo": {"kohta": 348, "nopeus": [512, 178, 132, -122.0, 122.0, 220.0], "kierros": [196, 172, 108, -122.0, 122.0], "neula": Color(1.0, 0.42, 0.06),
		"kotelo": [Vector2(-0.6, 0), Vector2(0.16, 0)], "soitin": 0.04, "muovi": Color(0.07, 0.074, 0.082), "ala": Color(0.055, 0.058, 0.064),
		"noppa": Color(0.93, 0.92, 0.88), "tapla": Color(0.04, 0.04, 0.045)},
	"saab": {"kohta": 696, "nopeus": [512, 180, 104, -128.0, 128.0, 200.0], "neula": Color(1.0, 0.78, 0.08),
		"kotelo": [Vector2(-0.615, 0.05), Vector2(-0.535, 0), Vector2(0.03, 0), Vector2(0.125, 0.06)], "soitin": -0.075, "muovi": Color(0.085, 0.09, 0.098),
		"ala": Color(0.07, 0.074, 0.08), "noppa": Color(0.2, 0.55, 0.85), "tapla": Color(0.95, 0.95, 0.92)},
}
const KOTELO := [Vector2(-0.14, 0.055), Vector2(-0.085, 0.14), Vector2(-0.02, 0.176), Vector2(0.062, 0.182), Vector2(0.069, 0.172), Vector2(0.058, 0.163),
	Vector2(-0.017, 0.156), Vector2(0.0165, 0.041), Vector2(0.062, 0.035), Vector2(0.071, 0.02), Vector2(0.066, -0.04), Vector2(-0.14, -0.04)]
const POSKI := [Vector2(-0.14, 0.055), Vector2(-0.085, 0.14), Vector2(-0.02, 0.176), Vector2(0.062, 0.182), Vector2(0.071, 0.168), Vector2(0.077, 0.02),
	Vector2(0.066, -0.04), Vector2(-0.14, -0.04)]

static var _aineet := {}

var malli := ""
var hytti: Node3D  # näkyy vain ohjaamokuvassa
var ratti: Node3D  # kehä: kääntyy oman Z-akselinsa ympäri
var napa := Vector3.ZERO  # ratin navan paikka auton kehyksessä
var naytto: Label3D  # soittimen rullaava näyttö
var _vyo := 0.0
var _z := 0.0  # mittaritaulun taso
var _polku := PackedVector2Array()
var _nopeus: Node3D
var _kierros: Node3D
var _heiluri: Node3D
var _heilu := Vector2.ZERO
var _heilu_v := Vector2.ZERO
var _ed_v := 0.0


func _init(korin: Node3D, avain: String) -> void:
	malli = avain
	var m: Dictionary = Vehicles.TUUNAUS_MITAT[malli]
	var t: Dictionary = MITTARIT[malli]
	_vyo = m.belt
	var r: Vector3 = Vehicles.ISTUIMET[malli].ratti
	napa = Vector3(r.x, maxf(r.y, _vyo + 0.065) + 0.03, r.z + 0.01)  # Volvon vyölinja on korkealla: ratti kojelaudan yläpuolelle
	_z = napa.z - TAULU
	_polku = PackedVector2Array(t.kotelo)
	hytti = Node3D.new()
	korin.add_child(hytti)
	_kojelauta(m, t)
	_mittaritaulu(t)
	_soitin_tee(float(t.soitin))
	_ratinvarsi()
	match malli:
		"lada":
			_lada()
		"volvo":
			_volvo(m)
		"saab":
			_saab()
	_verhoilu(m)
	_peili(m, t)
	Vehicles._merge_parts(hytti, 0, "ralliohjaamo/" + malli)
	_ratti_tee(korin)


# --- Mitat ja aineet ---------------------------------------------------------------------------------------------------------------

func _p(x: float, d: float, y: float) -> Vector3:
	return Vector3(x, _vyo + y, _z + d)


## Ohjaamon puolileveys vyölinjalla korin taivutuksen jälkeen (auto_muoto.gd).
func _puoli(m: Dictionary) -> float:
	var x: float = float(m.glass_w) / 2.0
	return Muoto.taivuta(Vector3(x, _vyo + 0.05, _z), Muoto.osan(malli, "x")).x if not Muoto.osan(malli, "x").is_empty() else x


static func _rosoinen(vari: Color, karheus: float, rakeet := 26.0) -> StandardMaterial3D:
	var avain := "r%s/%.2f/%.0f" % [vari.to_html(), karheus, rakeet]
	if not _aineet.has(avain):
		if not _aineet.has("rakeet"):
			var kohina := FastNoiseLite.new()
			kohina.seed = 5
			kohina.noise_type = FastNoiseLite.TYPE_CELLULAR
			kohina.frequency = 0.11
			var im := kohina.get_seamless_image(128, 128)
			im.bump_map_to_normal_map(1.6)
			im.generate_mipmaps()
			_aineet.rakeet = ImageTexture.create_from_image(im)
		var a := StandardMaterial3D.new()
		a.albedo_color = vari
		a.roughness = karheus
		a.metallic_specular = 0.35
		a.normal_enabled = true
		a.normal_texture = _aineet.rakeet
		a.normal_scale = 0.55
		a.uv1_triplanar = true
		a.uv1_scale = Vector3.ONE * rakeet
		_aineet[avain] = a
	return _aineet[avain]


static func _sile(vari: Color, karheus: float, metalli := 0.0) -> StandardMaterial3D:
	var avain := "s%s/%.2f/%.2f" % [vari.to_html(), karheus, metalli]
	if not _aineet.has(avain):
		var a := StandardMaterial3D.new()
		a.albedo_color = vari
		a.roughness = karheus
		a.metallic = metalli
		_aineet[avain] = a
	return _aineet[avain]


## Kuvan aine: painatus hohtaa hieman, jotta mittarit erottuvat myös varjossa.
static func _painatus() -> StandardMaterial3D:
	if not _aineet.has("kuva"):
		var a := StandardMaterial3D.new()
		a.albedo_texture = load(KUVA)
		a.roughness = 0.4
		a.emission_enabled = true
		a.emission_texture = load(KUVA)
		a.emission_energy_multiplier = 0.22
		_aineet.kuva = a
	return _aineet.kuva


func _osa(m: Mesh, aine: Material, xf: Transform3D, isanta: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = aine
	mi.transform = xf
	(hytti if isanta == null else isanta).add_child(mi)
	return mi


## Suorakaide kuvan alueesta (px): etupinta xf:n +Z.
func _kuva(xf: Transform3D, w: float, h: float, alue: Rect2) -> void:
	var kuva: Texture2D = load(KUVA)
	var koko := Vector2(kuva.get_width(), kuva.get_height())
	var pts := PackedVector2Array([Vector2(-w, -h) / 2.0, Vector2(w, -h) / 2.0, Vector2(w, h) / 2.0, Vector2(-w, h) / 2.0])
	_osa(Koristeet.levy(pts, 0.001, Rect2(alue.position / koko, alue.size / koko)), _painatus(), xf)


## Pyöristetty laatta: etupinta xf:n tasossa +Z, paksuus taaksepäin.
func _laatta(xf: Transform3D, w: float, h: float, paksu: float, r: float, aine: Material) -> void:
	var pts := Muoto.pyorista(PackedVector2Array([Vector2(-w, -h) / 2.0, Vector2(w, -h) / 2.0, Vector2(w, h) / 2.0, Vector2(-w, h) / 2.0]), r, 4)
	_osa(Koristeet.levy(pts, paksu), aine, xf)


## Pursote: profiili (d, y) kulkee polkua (x, d) pitkin. Loivat taitteet (alle 45°) ovat sileitä, terävät jäävät särmiksi.
func _pursote(polku: PackedVector2Array, prof: PackedVector2Array, aine: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := prof.size()
	var ala := 0.0
	for i in n:
		ala += prof[i].cross(prof[(i + 1) % n])
	var reuna: Array[Vector2] = []
	for i in n:
		var e := (prof[(i + 1) % n] - prof[i]).normalized()
		reuna.append(Vector2(e.y, -e.x) * signf(ala))
	var sivut: Array[Vector2] = []  # polun normaali kuljettajaa kohti; taitteessa jiiriin
	for i in polku.size():
		var a := (polku[i] - polku[i - 1]).normalized() if i > 0 else (polku[1] - polku[0]).normalized()
		var b := (polku[i + 1] - polku[i]).normalized() if i < polku.size() - 1 else a
		var t := (a + b).normalized()
		sivut.append(Vector2(-t.y, t.x) / maxf(t.dot(a), 0.5))
	var kohta := func(i: int, q: Vector2) -> Vector3:
		var v: Vector2 = polku[i] + sivut[i] * q.x
		return _p(v.x, v.y, q.y)
	var suunta := func(i: int, q: Vector2) -> Vector3:
		var s := sivut[i].normalized()
		return Vector3(s.x * q.x, q.y, s.y * q.x).normalized()
	for k in n:
		var ed := reuna[(k + n - 1) % n]
		var seur := reuna[(k + 1) % n]
		var na := (reuna[k] + ed).normalized() if reuna[k].dot(ed) > 0.7 else reuna[k]
		var nb := (reuna[k] + seur).normalized() if reuna[k].dot(seur) > 0.7 else reuna[k]
		var pa := prof[k]
		var pb := prof[(k + 1) % n]
		for i in polku.size() - 1:
			var p: Array = [kohta.call(i, pa), kohta.call(i + 1, pa), kohta.call(i + 1, pb), kohta.call(i, pb)]
			var nn: Array = [suunta.call(i, na), suunta.call(i + 1, na), suunta.call(i + 1, nb), suunta.call(i, nb)]
			Koristeet.kolmio(st, [p[0], p[1], p[2]], [nn[0], nn[1], nn[2]], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE])
			Koristeet.kolmio(st, [p[0], p[2], p[3]], [nn[0], nn[2], nn[3]], [Vector2.ZERO, Vector2.ONE, Vector2.DOWN])
	var idx := Geometry2D.triangulate_polygon(prof)
	for i: int in [0, polku.size() - 1]:
		var s := sivut[i].normalized() * (-1.0 if i == 0 else 1.0)
		var ulos := Vector3(s.y, 0, -s.x)
		for k in range(0, idx.size(), 3):
			Koristeet.kolmio(st, [kohta.call(i, prof[idx[k]]), kohta.call(i, prof[idx[k + 1]]), kohta.call(i, prof[idx[k + 2]])], [ulos, ulos, ulos],
				[Vector2.ZERO, Vector2.RIGHT, Vector2.ONE])
	_osa(Koristeet.valmis(st), aine, Transform3D.IDENTITY)


## Mittaritaulun pinnan kehys kohdassa x: origo taulun keskellä, +Z kuljettajaa kohti ja hieman ylös, +Y taulua pitkin ylös.
func _taulu(x: float, y := 0.0, nosto := 0.0) -> Transform3D:
	var i := 0
	while i < _polku.size() - 2 and x > _polku[i + 1].x:
		i += 1
	var a := _polku[i]
	var b := _polku[i + 1]
	var t := (b - a).normalized()
	var k := a + t * ((x - a.x) / t.x)
	var vaaka := Basis(Vector3(t.x, 0, t.y), Vector3.UP, Vector3(-t.y, 0, t.x))
	var kallio := vaaka * Basis(Vector3.RIGHT, -atan2(0.0335, 0.115))
	return Transform3D(kallio, _p(k.x, k.y, 0.0985)) * Transform3D(Basis(), Vector3(0, y, nosto))


## Kojelaudan etupinta matkustajan puolella: +Z taaksepäin.
func _etu(x: float, y: float, nosto := 0.0) -> Transform3D:
	return Transform3D(Basis(), _p(x, 0.0565 + nosto, y))


# --- Kojelauta ---------------------------------------------------------------------------------------------------------------------

func _kojelauta(m: Dictionary, t: Dictionary) -> void:
	var muovi := _rosoinen(t.muovi, 0.72)
	var puoli := _puoli(m) - 0.02
	var ds: float = float(m.ws0) - _z + 0.012  # tuulilasin alareuna
	var runko := PackedVector2Array([Vector2(ds, -0.04), Vector2(ds, 0.002), Vector2(ds + 0.1, 0.066), Vector2(-0.03, 0.098), Vector2(0.034, 0.1), Vector2(0.057, 0.086),
		Vector2(0.056, -0.04)])
	# Tuulilasi kaartuu taaksepäin kulmissa: laudan päät kapenevat sen mukana.
	# Mittariston kohdalla lauta on matalampi: täysikorkuinen etureuna peittäisi kuljettajalta mittarien alaosan.
	var x0m := _polku[0].x
	var x1m := _polku[_polku.size() - 1].x
	var matala := PackedVector2Array([Vector2(ds, -0.04), Vector2(ds, 0.002), Vector2(ds + 0.1, 0.05), Vector2(-0.03, 0.036), Vector2(0.05, 0.03), Vector2(0.056, -0.04)])
	for j: Array in [[-puoli + 0.1, x0m, runko], [maxf(x0m, -puoli + 0.1), x1m, matala], [x1m, puoli - 0.1, runko]]:
		if float(j[1]) - float(j[0]) > 0.004:
			_pursote(PackedVector2Array([Vector2(j[0], 0), Vector2(j[1], 0)]), Muoto.pyorista(j[2], 0.022, 5), muovi)
	var paa := runko.duplicate()
	for i in 4:
		paa[i].x += 0.05 if i < 3 else 0.0
	for s: float in [-1.0, 1.0]:
		var x0 := s * (puoli - 0.1)
		_pursote(PackedVector2Array([Vector2(minf(x0, s * puoli), 0), Vector2(maxf(x0, s * puoli), 0)]), Muoto.pyorista(paa, 0.022, 5), muovi)
	# Mittariston kotelo: katos, taulu ja kynnys samana profiilina, umpinaiset posket päissä.
	_pursote(_polku, Muoto.pyorista(PackedVector2Array(KOTELO), 0.009, 4), muovi)
	var poski := Muoto.pyorista(PackedVector2Array(POSKI), 0.012, 4)
	for i: int in [0, _polku.size() - 1]:
		var a := _polku[i]
		var ulos := (a - _polku[1 if i == 0 else i - 1]).normalized() * 0.016
		_pursote(PackedVector2Array([a + ulos, a] if i == 0 else [a, a + ulos]), poski, muovi)
	# Ovien yläreunat ja lukkotapit.
	for s: float in [-1.0, 1.0]:
		var x := s * (_puoli(m) - 0.028)
		_osa(_laatikko(Vector3(0.045, 0.03, 0.9), 0.01), muovi, Transform3D(Basis(), Vector3(x, _vyo + 0.012, napa.z + 0.32)))
		_osa(B.cyl(0.0045, 0.0035, 0.022, 10), _sile(Color(0.05, 0.05, 0.05), 0.4), Transform3D(Basis(), Vector3(x, _vyo + 0.037, napa.z + 0.62)))


## Viistetty laatikko omana verkkonaan (vehicles.gd _bevel_box lisää solmun; tässä tarvitaan vain verkko).
static func _laatikko(koko: Vector3, viiste: float) -> ArrayMesh:
	var avain := "l%s/%.3f" % [koko, viiste]
	if not _aineet.has(avain):
		var n := Node3D.new()
		_aineet[avain] = Vehicles._bevel_box(n, koko, Vector3.ZERO, viiste, null).mesh
		n.free()
	return _aineet[avain]


func _mittaritaulu(t: Dictionary) -> void:
	var xf := _taulu(napa.x, 0.0, 0.0015)
	_kuva(xf, TAULU_W, TAULU_H, Rect2(0, float(t.kohta), PX, 346))
	var mitta := TAULU_W / PX
	var tee := func(q: Array) -> Node3D:
		var n := Node3D.new()
		n.transform = xf * Transform3D(Basis(), Vector3((float(q[0]) - PX / 2.0) * mitta, (173.0 - float(q[1])) * mitta, 0.004))
		hytti.add_child(n)
		var l := float(q[2]) * mitta
		var pts := PackedVector2Array([Vector2(-0.0011, -l * 0.2), Vector2(0.0011, -l * 0.2), Vector2(0.0008, l * 0.9), Vector2(0, l), Vector2(-0.0008, l * 0.9)])
		var aine := B.unshaded(t.neula)
		_osa(Koristeet.levy(pts, 0.0008), aine, Transform3D.IDENTITY, n)
		_osa(B.cyl(0.0048, 0.0055, 0.003, 16), _sile(Color(0.03, 0.03, 0.03), 0.4), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.0008)), n)
		n.set_meta("kulmat", Vector2(q[3], q[4]))
		return n
	_nopeus = tee.call(t.nopeus)
	if t.has("kierros"):
		_kierros = tee.call(t.kierros)


## Suutin: kehys, musta tausta, kallistetut säleet, pystysäleet niiden takana ja säätönuppi.
func _suutin(xf: Transform3D, w: float, h: float, pysty := false) -> void:
	var musta := _sile(Color(0.012, 0.012, 0.013), 0.9)
	var sale := _sile(Color(0.055, 0.055, 0.058), 0.5)
	_laatta(xf * Transform3D(Basis(), Vector3(0, 0, 0.0005)), w, h, 0.001, 0.004, musta)
	for s: float in [-1.0, 1.0]:
		_osa(B.boxm(Vector3(w + 0.006, 0.004, 0.009)), sale, xf * Transform3D(Basis(), Vector3(0, s * h / 2.0, 0.004)))
		_osa(B.boxm(Vector3(0.004, h + 0.006, 0.009)), sale, xf * Transform3D(Basis(), Vector3(s * w / 2.0, 0, 0.004)))
	var pitka := h if not pysty else w
	var n := maxi(3, roundi(pitka / 0.0095))
	for i in n:
		var c := (float(i) + 0.5) / n * pitka - pitka / 2.0
		if pysty:
			_osa(B.boxm(Vector3(0.0014, h, 0.008)), sale, xf * Transform3D(Basis(Vector3.UP, 0.35), Vector3(c, 0, 0.004)))
		else:
			_osa(B.boxm(Vector3(w, 0.0014, 0.008)), sale, xf * Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, c, 0.004)))
	_osa(B.boxm(Vector3(0.004, 0.011, 0.006) if pysty else Vector3(0.011, 0.004, 0.006)), _sile(Color(0.5, 0.5, 0.5), 0.4), xf * Transform3D(Basis(), Vector3(0, 0, 0.009)))


## Nuppi: uritettu kartio, kiiltävä kansi ja valkoinen viiru.
func _nuppi(xf: Transform3D, r: float, kork: float, kansi: Material, kulma := 0.0) -> void:
	var x := xf * Transform3D(Basis(Vector3.BACK, kulma) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, kork / 2.0))
	_osa(B.cyl(r * 0.9, r, kork, 20), _sile(Color(0.035, 0.035, 0.037), 0.5), x)
	_osa(B.cyl(r * 0.72, r * 0.76, 0.0012, 20), kansi, x * Transform3D(Basis(), Vector3(0, kork / 2.0 + 0.0006, 0)))
	_osa(B.boxm(Vector3(0.0014, 0.0008, r * 0.6)), _sile(Color(0.9, 0.9, 0.88), 0.5), x * Transform3D(Basis(), Vector3(0, kork / 2.0 + 0.0016, -r * 0.42)))


## Jälkiasennettu kasettisoitin mittariston vieressä. Näyttö on oikeaa hieman isompi, jotta biisin nimi on luettavissa ajaessa.
func _soitin_tee(x: float) -> void:
	var w := 0.196
	var h := w * 240.0 / 512.0
	var xf := _taulu(x, 0.0, 0.012)
	_laatta(xf * Transform3D(Basis(), Vector3(0, 0, -0.0012)), w + 0.007, h + 0.007, 0.014, 0.006, _sile(Color(0.03, 0.03, 0.032), 0.35, 0.3))
	_kuva(xf, w, h, Rect2(0, 1208, 512, 240))
	var kromi := _sile(Color(0.7, 0.7, 0.72), 0.25, 0.9)
	for s: float in [-1.0, 1.0]:
		_nuppi(xf * Transform3D(Basis(), Vector3(s * w * 0.41, h * 0.21, 0)), 0.0095, 0.012, kromi, s * 0.7)
	naytto = B.label(hytti, "0:00,0", Vector3.ZERO, 48, Color(1.0, 0.42, 0.18))
	naytto.transform = xf * Transform3D(Basis(), Vector3(0, h * (0.5 - 62.0 / 240.0), 0.0012))
	naytto.pixel_size = 0.00046
	naytto.outline_size = 0
	naytto.shaded = false


## Ohjauspylvään suojus, vilkun ja pyyhkijöiden vivut sekä virta-avain.
func _ratinvarsi() -> void:
	var akseli := Vector3(0, 0.5, 0.866)
	var k := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-KALLISTUS)), napa)
	var muovi := _rosoinen(MITTARIT[malli].ala, 0.65)
	_osa(_laatikko(Vector3(0.082, 0.062, 0.15), 0.014), muovi, k * Transform3D(Basis(), Vector3(0, -0.012, -0.135)))
	var musta := _sile(Color(0.03, 0.03, 0.032), 0.45)
	for s: float in [-1.0, 1.0]:
		var a := napa - akseli * 0.085 + Vector3(s * 0.036, 0.004, 0)
		var b := a + Vector3(s * 0.112, 0.036, -0.006)
		Koristeet.naru(hytti, a, b, 0.0036, musta)
		var y := (b - a).normalized()
		_osa(B.capsule(0.0062, 0.036), musta, Transform3D(Basis(Quaternion(Vector3.UP, y)), b))
		_osa(B.cyl(0.0064, 0.0064, 0.002, 12), _sile(Color(0.85, 0.85, 0.83), 0.5), Transform3D(Basis(Quaternion(Vector3.UP, y)), b - y * 0.004))


func _hansikaslokero(x: float, w: float, lukko: Material) -> void:
	_laatta(_etu(x, 0.036, 0.004), w, 0.076, 0.006, 0.008, _rosoinen(MITTARIT[malli].ala, 0.7))
	_osa(B.cyl(0.011, 0.012, 0.006, 20), lukko, _etu(x, 0.052, 0.006) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	_osa(B.boxm(Vector3(0.0016, 0.007, 0.001)), _sile(Color(0.02, 0.02, 0.02), 0.6), _etu(x, 0.052, 0.0095))


func _lada() -> void:
	# Kaksi suutinta ja lämmittimen liukusäätimet soittimen vieressä, hopealista hansikaslokerossa.
	for s: float in [-1.0, 1.0]:
		_suutin(_taulu(0.128 + s * 0.037, 0.028, 0.001), 0.066, 0.05)
	var xf := _taulu(0.128, -0.031, 0.0015)
	_kuva(xf, 0.142, 0.142 * 160.0 / 512.0, Rect2(0, 1044, 512, 160))
	for i in 3:
		_osa(B.boxm(Vector3(0.009, 0.006, 0.01)), _sile(Color(0.78, 0.78, 0.76), 0.4),
			xf * Transform3D(Basis(), Vector3([-0.024, 0.018, 0.006][i], 0.0122 - i * 0.0122, 0.005)))
	_hansikaslokero(0.4, 0.33, _sile(Color(0.6, 0.6, 0.62), 0.3, 0.9))
	_osa(B.boxm(Vector3(0.16, 0.009, 0.002)), _sile(Color(0.62, 0.62, 0.64), 0.3, 0.9), _etu(0.31, 0.052, 0.005))
	_suutin(_etu(-0.578, 0.045, 0.001), 0.05, 0.05)


func _volvo(m: Dictionary) -> void:
	# Kello omassa kentässään mittariston vieressä.
	var musta := _sile(Color(0.03, 0.03, 0.032), 0.5)
	var valko := _sile(Color(0.9, 0.9, 0.86), 0.5)
	var kello := _taulu(-0.13, 0.024, 0.001)
	_osa(B.cyl(0.0245, 0.026, 0.005, 28), musta, kello * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	for i in 12:
		var a := i * TAU / 12.0
		_osa(B.boxm(Vector3(0.0012, 0.005 if i % 3 == 0 else 0.0028, 0.0006)), valko, kello * Transform3D(Basis(Vector3.BACK, -a), Vector3(sin(a), cos(a), 0) * 0.0195 + Vector3(0, 0, 0.0028)))
	for q: Array in [[0.6, 0.011, 0.0018], [-2.3, 0.0165, 0.0013]]:
		_osa(B.boxm(Vector3(q[2], q[1], 0.0006)), _sile(Color(0.95, 0.2, 0.1), 0.5), kello * Transform3D(Basis(Vector3.BACK, q[0]), Basis(Vector3.BACK, q[0]) * Vector3(0, float(q[1]) * 0.42, 0.0036)))
	_nuppi(_taulu(-0.13, -0.034, 0.001), 0.009, 0.01, musta, 0.5)
	# Puulista kojelaudan poikki ja hansikaslokero, suuttimet molemmissa päissä.
	var puoli := _puoli(m) - 0.03
	var x := 0.18
	var k := 0
	while x < puoli - 0.01:
		var w := minf(0.13, puoli - x)
		_kuva(_etu(x + w / 2.0, 0.009, 0.004), w, 0.017, Rect2(768.0 if k % 2 == 0 else 1023.0, 1211, 255.0 if k % 2 == 0 else -255.0, 26))
		x += w
		k += 1
	_laatta(_etu(0.37, 0.05, 0.004), 0.35, 0.056, 0.006, 0.006, _rosoinen(MITTARIT.volvo.ala, 0.7))
	_osa(B.cyl(0.013, 0.014, 0.007, 22), _sile(Color(0.03, 0.03, 0.03), 0.3), _etu(0.37, 0.05, 0.006) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	_osa(B.cyl(0.0075, 0.0075, 0.009, 18), _sile(Color(0.7, 0.7, 0.72), 0.25, 0.9), _etu(0.37, 0.05, 0.007) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	_suutin(_etu(0.605, 0.052, 0.002), 0.075, 0.052)
	_suutin(_etu(-0.655, 0.05, 0.002), 0.05, 0.05)


func _saab() -> void:
	# Pystyt suuttimet ajajaa kohti kääntyvissä päissä, soittimen alla ei ole tilaa: ilmastoinnin nupit matkustajan puolella.
	_suutin(_taulu(-0.578, 0.0, 0.001), 0.058, 0.1)
	_suutin(_taulu(0.078, 0.0, 0.001), 0.078, 0.1)
	var lista := _sile(Color(0.72, 0.73, 0.75), 0.25, 0.9)  # ohut vaalea reunalista taulun ympäri
	for y: float in [0.0405, 0.1555]:
		var d := 0.0165 if y < 0.1 else -0.0165
		for i in _polku.size() - 1:
			var a := _taulu(_polku[i].x + 0.0005, y - 0.098, 0.002).origin
			var b := _taulu(_polku[i + 1].x - 0.0005, y - 0.098, 0.002).origin
			Koristeet.naru(hytti, a, b, 0.0011 + absf(d) * 0.0, lista)
	var xf := _etu(0.245, 0.046, 0.002)
	_kuva(xf, 0.205, 0.064, Rect2(512, 1044, 512, 160))
	for i in 3:
		_nuppi(xf * Transform3D(Basis(), Vector3((-168.0 + i * 168.0) * 0.205 / 512.0, 0, 0)), 0.0155, 0.014, _sile(Color(0.05, 0.05, 0.053), 0.3), [0.9, -0.5, 1.6][i])
	_hansikaslokero(0.47, 0.2, _sile(Color(0.05, 0.05, 0.05), 0.35))


## Tuulilasin kehys sisältä: pilarien ja yläpalkin verhoilu (muuten kehyksessä näkyy korin maali) ja kaksi häikäisysuojaa katossa.
func _verhoilu(m: Dictionary) -> void:
	var muoto := Muoto.osan(malli, "x")
	var top: float = float(m.roof) - 0.05
	var taivuta := func(p: Vector3) -> Vector3:
		return Muoto.taivuta(p, muoto) if not muoto.is_empty() else p
	var vaalea := _rosoinen(Color(0.5, 0.48, 0.44), 0.95, 40.0)
	var musta := _rosoinen(MITTARIT[malli].ala, 0.8)
	var gx: float = float(m.glass_w) / 2.0
	for s: float in [-1.0, 1.0]:
		var a: Vector3 = taivuta.call(Vector3(s * gx, _vyo + 0.01, float(m.ws0) + 0.03)) + Vector3(-s * 0.035, 0, 0.045)
		var b: Vector3 = taivuta.call(Vector3(s * gx, top - 0.01, float(m.ws1))) + Vector3(-s * 0.035, 0, 0.045)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.BACK).normalized()
		_osa(_laatikko(Vector3(0.058, a.distance_to(b) + 0.04, 0.02), 0.007), musta, Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0))
		_osa(_laatikko(Vector3(0.4, 0.017, 0.13), 0.007), vaalea, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(s * 0.31, top - 0.026, float(m.ws1) + 0.115)))
	_osa(_laatikko(Vector3(gx * 2.0 - 0.1, 0.034, 0.05), 0.01), vaalea, Transform3D(Basis(), Vector3(0, top - 0.018, float(m.ws1) + 0.028)))


# --- Taustapeili, nopat ja tuoksukuusi ---------------------------------------------------------------------------------------------

func _peili(m: Dictionary, t: Dictionary) -> void:
	var y: float = float(m.roof) - 0.05 - 0.052
	var z: float = float(m.ws1) + 0.075
	var k := Transform3D(Basis(Vector3.UP, -0.24) * Basis(Vector3.RIGHT, 0.1), Vector3(0, y, z))  # kohti kuljettajaa ja takalasia
	var musta := _sile(Color(0.03, 0.03, 0.032), 0.45)
	_osa(_laatikko(Vector3(0.235, 0.062, 0.026), 0.012), musta, k)
	_laatta(k * Transform3D(Basis(), Vector3(0, 0, 0.0136)), 0.222, 0.05, 0.001, 0.012, Osat.peili())
	Koristeet.naru(hytti, k * Vector3(0, 0, -0.012), Vector3(0, y + 0.055, z - 0.045), 0.006, musta)
	_heiluri = Node3D.new()
	_heiluri.position = Vector3(0, y - 0.026, z + 0.012)
	hytti.add_child(_heiluri)
	var lanka := _sile(Color(0.06, 0.06, 0.06), 0.8)
	var kangas := _rosoinen(t.noppa, 0.98, 60.0)
	var tapla := _sile(t.tapla, 0.9)
	var koko := 0.052
	for q: Array in [[Vector3(-0.031, -0.105, 0.0), Vector3(0.25, 0.5, 0.12)], [Vector3(0.03, -0.142, 0.012), Vector3(-0.2, -0.75, -0.1)]]:
		var xf := Transform3D(Basis.from_euler(q[1]), q[0])
		Koristeet.noppa(_heiluri, xf, koko, kangas, tapla)
		Koristeet.naru(_heiluri, Vector3((q[0] as Vector3).x * 0.15, 0, 0), xf * Vector3(0, koko / 2.0, 0), 0.0011, lanka)
	var alue := Rect2(520.0 / 1024.0, 1208.0 / 1536.0, 240.0 / 1024.0, 320.0 / 1536.0)
	var kuusi := Transform3D(Basis(Vector3.UP, -0.35), Vector3(0.122, -0.05, 0.004))
	Koristeet.kuusi(_heiluri, kuusi, _painatus(), null, alue)
	Koristeet.naru(_heiluri, Vector3(0.012, 0, 0), kuusi.origin, 0.0008, _sile(Color(0.9, 0.88, 0.8), 0.8))
	Vehicles._merge_parts(_heiluri, 0, "rallikoristeet/" + malli)


# --- Ratti --------------------------------------------------------------------------------------------------------------------------

func _ratti_tee(korin: Node3D) -> void:
	var alusta := Node3D.new()
	korin.add_child(alusta)
	alusta.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-KALLISTUS)), napa)  # kehän taso, +Z kuljettajaa kohti
	ratti = Node3D.new()
	alusta.add_child(ratti)
	var puinen := malli == "saab"
	var keha := _sile(Color(0.3, 0.13, 0.05), 0.22) if puinen else _rosoinen(Color(0.035, 0.034, 0.034), 0.62, 60.0)
	var puola := _sile(Color(0.62, 0.63, 0.65), 0.28, 0.9) if malli != "volvo" else _sile(Color(0.05, 0.05, 0.052), 0.35, 0.4)
	var musta := _sile(Color(0.02, 0.02, 0.021), 0.6)
	var ring := TorusMesh.new()
	ring.inner_radius = RATTI_R - KEHA
	ring.outer_radius = RATTI_R + KEHA
	ring.rings = 56
	ring.ring_segments = 12
	_osa(ring, keha, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), ratti)
	if puinen:  # niitit kehän etupinnassa
		for i in 18:
			var a := (i + 0.5) * TAU / 18.0
			_osa(B.sphere(0.0022, 8), puola, Transform3D(Basis(), Vector3(cos(a) * RATTI_R, sin(a) * RATTI_R, KEHA - 0.0006)), ratti)
	else:  # nahan sauma kehän sisäreunassa
		var lanka := _sile(Color(0.55, 0.55, 0.53), 0.8)
		var sauma := 84
		for i in sauma:
			var a := i * TAU / sauma
			var r := Vector3(cos(a), sin(a), 0)
			var ulos := (-r * 0.7 + Vector3(0, 0, 0.714)).normalized()
			var y := Vector3(-r.y, r.x, 0).rotated(ulos, 0.5)
			_osa(B.boxm(Vector3(0.001, 0.0062, 0.0012)), lanka, Transform3D(Basis(y.cross(ulos), y, ulos), r * RATTI_R + ulos * KEHA), ratti)
	# Keltainen teippi keskiasennon merkkinä.
	_osa(B.cyl(KEHA + 0.0008, KEHA + 0.0008, 0.024, 16), _sile(Color(0.93, 0.7, 0.05), 0.55), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, RATTI_R, 0)), ratti)
	# Kolme reiällistä puolaa: napa on kehää syvemmällä.
	var syvyys := 0.026
	for kulma: float in [0.0, 180.0, 270.0]:
		var ulos := Vector3(cos(deg_to_rad(kulma)), sin(deg_to_rad(kulma)), 0)
		var a := ulos * 0.028 + Vector3(0, 0, -syvyys)
		var b := ulos * (RATTI_R - KEHA * 0.5) + Vector3(0, 0, -0.003)
		var y := (b - a).normalized()
		var x := Vector3(-ulos.y, ulos.x, 0) * -1.0
		var k := Transform3D(Basis(x, y, x.cross(y)), a)
		var l := a.distance_to(b)
		_osa(Koristeet.levy(PackedVector2Array([Vector2(-0.021, 0), Vector2(0.021, 0), Vector2(0.0125, l), Vector2(-0.0125, l)]), 0.0032), puola, k, ratti)
		for i in 3:
			_osa(B.cyl(0.0078 - i * 0.0014, 0.0078 - i * 0.0014, 0.001, 16), musta, k * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.044 + i * 0.027, 0.0002)), ratti)
	var eteen := Basis(Vector3.RIGHT, PI / 2.0)
	_osa(B.cyl(0.038, 0.044, 0.05, 28), musta, Transform3D(eteen, Vector3(0, 0, -syvyys - 0.022)), ratti)
	_osa(B.cyl(0.036, 0.038, 0.005, 28), puola, Transform3D(eteen, Vector3(0, 0, -syvyys + 0.0045)), ratti)
	for i in 6:
		var a := (i + 0.5) * TAU / 6.0
		_osa(B.cyl(0.0032, 0.0032, 0.003, 6), _sile(Color(0.25, 0.25, 0.26), 0.35, 0.8), Transform3D(eteen, Vector3(cos(a) * 0.0305, sin(a) * 0.0305, -syvyys + 0.0085)), ratti)
	_osa(B.cyl(0.0225, 0.024, 0.009, 26), _rosoinen(Color(0.03, 0.03, 0.031), 0.6, 60.0), Transform3D(eteen, Vector3(0, 0, -syvyys + 0.011)), ratti)
	_osa(B.cyl(0.0085, 0.0085, 0.0012, 18), _sile(Color(0.8, 0.12, 0.08), 0.4), Transform3D(eteen, Vector3(0, 0, -syvyys + 0.016)), ratti)
	Vehicles._merge_parts(ratti, 0, "ralliratti/" + malli)


# --- Pelin aikana -------------------------------------------------------------------------------------------------------------------

## Ratti (kulma rad, + vasemmalle), kädet sen kehällä, neulat ja koristeiden heilunta. kierros 0..1, sivu = sivukiihtyvyys m/s².
func paivita(delta: float, kulma: float, v: float, kierros: float, sivu: float, kuski: Node3D) -> void:
	ratti.rotation.z = kulma
	if is_instance_valid(kuski):
		# Isossa käännössä ratti liukuu käsien läpi: pidemmälle käsi irtoaisi kehältä, kun ranne ja kyynärpää tulevat rajoihinsa.
		Vehicles.kadet_rattiin(kuski, napa, RATTI_R, clampf(kulma, -KASIEN_KAANTO, KASIEN_KAANTO), KEHA)
	var q: Array = MITTARIT[malli].nopeus
	_neula(_nopeus, absf(v) * 3.6 / float(q[5]))
	if _kierros != null:
		_neula(_kierros, kierros)
	if not hytti.visible or delta <= 0.0:
		_ed_v = v
		return
	# Heiluri: lanka hakeutuu näennäisen painovoiman suuntaan ja vaimenee muutamassa heilahduksessa.
	var tavoite := Vector2(clampf((v - _ed_v) / delta, -9.0, 9.0), clampf(sivu, -9.0, 9.0)) / 9.81 * 0.7
	_ed_v = v
	var askelia := clampi(ceili(delta / 0.02), 1, 8)
	var dt := minf(delta, 0.16) / askelia
	for i in askelia:
		_heilu_v += ((tavoite - _heilu) * 52.0 - _heilu_v * 2.6) * dt
		_heilu += _heilu_v * dt
	_heiluri.rotation = Vector3(-_heilu.x, 0, -_heilu.y)


func _neula(n: Node3D, osuus: float) -> void:
	var k: Vector2 = n.get_meta("kulmat")
	n.basis = _taulu(napa.x).basis * Basis(Vector3.BACK, -deg_to_rad(lerpf(k.x, k.y, clampf(osuus, 0.0, 1.03))))


## Ohjaamokuvassa kuljettaja on pelaaja itse: pää kutistetaan piiloon (kuten oma_kadet.gd), kädet ja hihat näkyvät.
func nayta(sisalla: bool, kuski: Node3D) -> void:
	hytti.visible = sisalla
	if not is_instance_valid(kuski):
		return
	var sk: Skeleton3D = kuski.skeleton
	var i := sk.find_bone("neck_01")
	sk.set_bone_pose_scale(i, Vector3.ONE * (0.001 if sisalla else 1.0))
	sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * (-0.4 if sisalla else 1.0))
