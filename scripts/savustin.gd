extends Node3D
## Kesäkeittiön offset-savustin (mokki.gd _build_summer_kitchen): kotona hitsattu malli, jossa makaava tynnyrikammio, sen
## päässä alempana laatikkotulipesä paksulla kannella, piippu vastakkaisessa päässä katoksen katon läpi, luukku
## puukahvalla, lämpömittari, etuhylly ja kaksi pyörää. Tulipesän kannella on valurautapannu, jossa sienet paistetaan
## (main.gd _sieni_paista): viipaleet ruskistuvat, voi pirisee ja höyry nousee, ja pannussa näkyy syömättä oleva sieniruoka.
##
## Esikuva: kuvat kotitekoisista offset-savustimista (tulipesän päällä ritilä tai levy keittoastialle, luukku raollaan
## vedon vuoksi). Akselit: +X = piipun pää, −X = tulipesä, −Z = etupuoli (kokki seisoo siellä), origo maassa.

const B := preload("res://scripts/build.gd")
const Sorvi := preload("res://scripts/metsan_antimet.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const Ote := preload("res://scripts/ote.gd")

const TERAS := Color(0.105, 0.105, 0.11)
const TERAS_VAALEA := Color(0.2, 0.2, 0.205)
const PALANUT := Color(0.2, 0.135, 0.1)  # tulipesän kuumuudesta ruostunut teräs
const PUU := Color(0.5, 0.35, 0.2)

const KAMMIO_Y := 0.98
const KAMMIO_R := 0.26
const KAMMIO_X0 := -0.22
const KAMMIO_X1 := 0.7
const PESA := Rect2(-0.68, 0.5, 0.46, 0.4)  # tulipesä edestä: x, y, leveys, korkeus
const PESA_Z := 0.23  # puolisyvyys
const KANSI_Y := 0.915  # tulipesän kannen yläpinta: pannu seisoo tässä
const PIIPPU := Vector3(0.58, 2.88, 0.0)  # piipun suu (savu)
const KATTO_Y := 2.33  # katoksen katto piipun kohdalla
const PANNU := Vector3(-0.45, KANSI_Y, -0.02)
const PANNU_KULMA := 24.0  # varren suunta: suoraan eteen (−Z) ja hieman ulos päin (astetta)
const PALOJA := 18
const PAISTO := 4.5  # paistokohtauksen kesto (s)
const KOKKI := Vector3(-0.3, 0.0, -0.5)  # kokin paikka pannun edessä, kasvot +Z:aan: 1,8 m hahmon käsi yltää varteen

var tuli: Node3D  # mokki.gd _make_fire
var paistaa := false

var _viisari: Node3D
var _luukku: Node3D
var _hiillos: Array[StandardMaterial3D] = []
var _pannu: Node3D
var _palat: Array[MeshInstance3D] = []
var _kypsyys: StandardMaterial3D
var _voi: MeshInstance3D
var _hoyry: CPUParticles3D
var _pirske: CPUParticles3D
var _aani: AudioStreamPlayer3D
var _t := 0.0
var _kohdat: Array[Vector3] = []
var _maara := -1
var _kokki: Node3D  # character.gd: oikea käsi pannun varressa


func _ready() -> void:
	set_process(false)


func rakenna() -> void:
	_runko()
	_pesa()
	_pannun_malli()
	set_process(false)


# --- Savustin ---------------------------------------------------------------------------------------------------------

static func _aine(kiilto: float, metalli: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = B.vcol_srgb_mat().duplicate()
	m.roughness = kiilto
	m.metallic = metalli
	return m


static func _boksi(st: SurfaceTool, keski: Vector3, koko: Vector3, vari: Color, kanta := Basis()) -> void:
	var h := koko / 2.0
	for akseli in 3:
		for s: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[akseli] = s
			var u := Vector3.ZERO
			u[(akseli + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(akseli + 2) % 3] = 1.0
			var p := []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				p.append(keski + kanta * ((n + u * q.x + v * q.y) * h))
			var nn: Vector3 = kanta * n
			var c := vari.lightened(0.05) if nn.y > 0.7 else (vari.darkened(0.12) if nn.y < -0.7 else vari)
			Sorvi._tri(st, [p[0], p[1], p[2]], [nn, nn, nn], [c, c, c])
			Sorvi._tri(st, [p[0], p[2], p[3]], [nn, nn, nn], [c, c, c])


## Putki tai tanko pisteestä a pisteeseen b, päät umpeen.
static func _tanko(st: SurfaceTool, a: Vector3, b: Vector3, r: float, vari: Color, seg := 10) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var tf := Transform3D(Basis(x, y, x.cross(y)), a)
	var l := a.distance_to(b)
	Sorvi._sorvi(st, [Vector2(0, 0), Vector2(r, 0)], tf, func(_k: float, _i: int) -> Color: return vari, seg)
	Sorvi._sorvi(st, [Vector2(r, 0), Vector2(r, l)], tf, func(_k: float, _i: int) -> Color: return vari, seg)
	Sorvi._sorvi(st, [Vector2(r, l), Vector2(0, l)], tf, func(_k: float, _i: int) -> Color: return vari, seg)


## Kammion ympäri kaartuva levy x0..x1, säteet r0..r1, kulmat a0..a1 (0 = eteen −Z, 90 = ylös).
static func _kaari(st: SurfaceTool, x0: float, x1: float, r0: float, r1: float, a0: float, a1: float, vari: Color) -> void:
	var n := maxi(2, ceili((a1 - a0) / 8.0))
	var suunta := func(k: int) -> Vector3:
		var a := deg_to_rad(lerpf(a0, a1, k / float(n)))
		return Vector3(0, sin(a), -cos(a))
	var nelio := func(p: Array, m: Array) -> void:
		Sorvi._tri(st, [p[0], p[1], p[2]], [m[0], m[1], m[2]], [vari, vari, vari])
		Sorvi._tri(st, [p[0], p[2], p[3]], [m[0], m[2], m[3]], [vari, vari, vari])
	var o := Vector3(0, KAMMIO_Y, 0)
	for k in n:
		var d0: Vector3 = suunta.call(k)
		var d1: Vector3 = suunta.call(k + 1)
		var vx := Vector3(x0, 0, 0) + o
		var ox := Vector3(x1, 0, 0) + o
		nelio.call([vx + d0 * r1, ox + d0 * r1, ox + d1 * r1, vx + d1 * r1], [d0, d0, d1, d1])
		nelio.call([vx + d0 * r0, ox + d0 * r0, ox + d1 * r0, vx + d1 * r0], [-d0, -d0, -d1, -d1])
		for q: Array in [[vx, Vector3.LEFT], [ox, Vector3.RIGHT]]:
			nelio.call([q[0] + d0 * r0, q[0] + d0 * r1, q[0] + d1 * r1, q[0] + d1 * r0], [q[1], q[1], q[1], q[1]])
	for k: int in [0, n]:
		var d: Vector3 = suunta.call(k)
		var t := d.cross(Vector3.RIGHT) * (1.0 if k == 0 else -1.0)
		if (t.dot(suunta.call(1) - suunta.call(0)) > 0.0) == (k == 0):
			t = -t
		nelio.call([Vector3(x0, 0, 0) + o + d * r0, Vector3(x1, 0, 0) + o + d * r0, Vector3(x1, 0, 0) + o + d * r1, Vector3(x0, 0, 0) + o + d * r1],
			[t, t, t, t])


func _runko() -> void:
	var st := Sorvi._aloita()
	# Kammio: tynnyri, päädyt hieman kuperat ja hitsisaumat päissä.
	var vari := func(_k: float, _i: int) -> Color: return TERAS
	var tf := Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(KAMMIO_X0, KAMMIO_Y, 0))
	var l := KAMMIO_X1 - KAMMIO_X0
	Sorvi._sorvi(st, [Vector2(0, -0.03), Vector2(0.14, -0.024), Vector2(0.23, -0.008), Vector2(KAMMIO_R, 0.0)], tf, vari, 28)
	Sorvi._sorvi(st, [Vector2(KAMMIO_R, 0.0), Vector2(KAMMIO_R, l)], tf, vari, 28)
	Sorvi._sorvi(st, [Vector2(KAMMIO_R, l), Vector2(0.23, l + 0.008), Vector2(0.14, l + 0.024), Vector2(0, l + 0.03)], tf, vari, 28)
	_kaari(st, KAMMIO_X0 - 0.004, KAMMIO_X0 + 0.012, KAMMIO_R - 0.01, KAMMIO_R + 0.006, 0.0, 360.0, TERAS_VAALEA)
	_kaari(st, KAMMIO_X1 - 0.012, KAMMIO_X1 + 0.004, KAMMIO_R - 0.01, KAMMIO_R + 0.006, 0.0, 360.0, TERAS_VAALEA)
	# Luukku: kaareva levy, reunoilla lattarauta, saranat takana.
	_kaari(st, -0.13, 0.61, KAMMIO_R - 0.002, KAMMIO_R + 0.007, -12.0, 108.0, TERAS.lightened(0.04))
	_kaari(st, -0.145, -0.115, KAMMIO_R, KAMMIO_R + 0.013, -14.0, 108.0, TERAS_VAALEA)
	_kaari(st, 0.595, 0.625, KAMMIO_R, KAMMIO_R + 0.013, -14.0, 108.0, TERAS_VAALEA)
	_kaari(st, -0.145, 0.625, KAMMIO_R, KAMMIO_R + 0.013, -18.0, -11.0, TERAS_VAALEA)
	for x: float in [0.0, 0.48]:
		var a := deg_to_rad(110.0)
		var d := Vector3(0, sin(a), -cos(a))
		_tanko(st, Vector3(x - 0.04, KAMMIO_Y, 0) + d * (KAMMIO_R + 0.014), Vector3(x + 0.04, KAMMIO_Y, 0) + d * (KAMMIO_R + 0.014), 0.012, TERAS_VAALEA)
	# Kahva: kaksi rautaa ja puinen tanko.
	var ka := deg_to_rad(14.0)
	var kd := Vector3(0, sin(ka), -cos(ka))
	for x: float in [0.02, 0.46]:
		_tanko(st, Vector3(x, KAMMIO_Y, 0) + kd * KAMMIO_R, Vector3(x, KAMMIO_Y, 0) + kd * (KAMMIO_R + 0.075), 0.007, TERAS_VAALEA)
	_tanko(st, Vector3(-0.01, KAMMIO_Y, 0) + kd * (KAMMIO_R + 0.075), Vector3(0.49, KAMMIO_Y, 0) + kd * (KAMMIO_R + 0.075), 0.015, PUU, 12)
	# Piippu kammion yläpinnasta katoksen katon läpi, kaulus katolla ja sadehattu.
	_tanko(st, Vector3(PIIPPU.x, KAMMIO_Y + KAMMIO_R - 0.03, 0), Vector3(PIIPPU.x, PIIPPU.y - 0.07, 0), 0.05, TERAS, 14)
	_kaari_kaulus(st, Vector3(PIIPPU.x, KAMMIO_Y + KAMMIO_R - 0.004, 0), 0.075, TERAS_VAALEA)
	_kaari_kaulus(st, Vector3(PIIPPU.x, KATTO_Y + 0.055, 0), 0.12, TERAS_VAALEA)
	for k in 3:
		var a := TAU * k / 3.0
		_tanko(st, Vector3(PIIPPU.x + cos(a) * 0.046, PIIPPU.y - 0.09, sin(a) * 0.046), Vector3(PIIPPU.x + cos(a) * 0.046, PIIPPU.y + 0.03, sin(a) * 0.046), 0.004, TERAS_VAALEA, 5)
	Sorvi._sorvi(st, [Vector2(0, 0.022), Vector2(0.095, 0.022), Vector2(0.097, 0.026), Vector2(0, 0.075)], Transform3D(Basis(), PIIPPU),
		func(_k: float, _i: int) -> Color: return TERAS_VAALEA, 14)
	# Vetopelti: vipu piipun kyljessä.
	_tanko(st, Vector3(PIIPPU.x, 1.45, -0.04), Vector3(PIIPPU.x, 1.45, -0.12), 0.005, TERAS_VAALEA, 6)
	# Jalat, alahylly ja pyörät tulipesän päässä.
	for sz: float in [-1.0, 1.0]:
		_tanko(st, Vector3(0.58, 0.79, sz * 0.17), Vector3(0.61, 0.0, sz * 0.27), 0.02, TERAS, 8)
		_tanko(st, Vector3(-0.32, PESA.position.y + 0.02, sz * 0.2), Vector3(-0.32, 0.17, sz * 0.27), 0.02, TERAS, 8)
		_boksi(st, Vector3(0.14, 0.3, sz * 0.235), Vector3(0.93, 0.03, 0.03), TERAS)
		_pyora(st, Vector3(-0.32, 0.17, sz * 0.32), 0.17)
	_tanko(st, Vector3(-0.32, 0.17, -0.34), Vector3(-0.32, 0.17, 0.34), 0.011, TERAS_VAALEA, 8)
	for k in 7:
		_boksi(st, Vector3(-0.22 + k * 0.13, 0.322, 0), Vector3(0.05, 0.014, 0.5), TERAS.lightened(0.03))
	# Etuhylly: kaksi lautaa kulmaraudoilla.
	for k in 2:
		_boksi(st, Vector3(0.35, 0.8, -0.335 - k * 0.105), Vector3(0.6, 0.024, 0.1), PUU.darkened(0.06 * k), Basis())
	for x: float in [0.12, 0.58]:
		_boksi(st, Vector3(x, 0.778, -0.33), Vector3(0.03, 0.02, 0.24), TERAS)
		_tanko(st, Vector3(x, 0.77, -0.42), Vector3(x, 0.735, -0.1), 0.008, TERAS, 6)
	var mi := Sorvi._valmis(st, self, "Runko")
	mi.material_override = _aine(0.55, 0.25)
	# Halkoja alahyllyllä.
	for k in 3:
		var h := Halkopino.halko(70 + k, 0.11, 0.42)
		add_child(h)
		h.position = Vector3(0.12 + k * 0.14, 0.385, 0.0)
		h.rotation.y = 0.05 * (k - 1)
	_mittari()


static func _kaari_kaulus(st: SurfaceTool, p: Vector3, r: float, vari: Color) -> void:
	Sorvi._sorvi(st, [Vector2(0.0, -0.006), Vector2(r, -0.006), Vector2(r, 0.004), Vector2(0.055, 0.02), Vector2(0.0, 0.02)],
		Transform3D(Basis(), p), func(_k: float, _i: int) -> Color: return vari, 16)


static func _pyora(st: SurfaceTool, p: Vector3, r: float) -> void:
	var tf := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), p)
	var vari := func(_k: float, _i: int) -> Color: return TERAS_VAALEA
	Sorvi._sorvi(st, [Vector2(r - 0.014, -0.016), Vector2(r, -0.016), Vector2(r, 0.016), Vector2(r - 0.014, 0.016), Vector2(r - 0.014, -0.016)], tf, vari, 24)
	Sorvi._sorvi(st, [Vector2(0, -0.026), Vector2(0.026, -0.026), Vector2(0.026, 0.026), Vector2(0, 0.026)], tf, vari, 10)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(cos(a), sin(a), 0)
		_tanko(st, p + d * 0.02, p + d * (r - 0.008), 0.007, TERAS_VAALEA, 5)


## Lämpömittari luukussa: valkoinen taulu, asteikko 0–200 °C ja viisari, joka seuraa oikeaa lämpöä (lampo).
func _mittari() -> void:
	var a := deg_to_rad(52.0)
	var n := Vector3(0, sin(a), -cos(a))
	var m := Node3D.new()
	# +Z ulos päin, +Y taulun ylöspäin.
	var y := (Vector3.UP - n * n.y).normalized()
	m.transform = Transform3D(Basis(y.cross(n), y, n), Vector3(0.24, KAMMIO_Y, 0) + n * (KAMMIO_R + 0.007))
	add_child(m)
	B.mesh(m, B.cyl(0.056, 0.056, 0.018, 24), Vector3(0, 0, 0.009), Color(0.62, 0.62, 0.6), Vector3(90, 0, 0))
	B.mesh(m, B.cyl(0.049, 0.049, 0.004, 24), Vector3(0, 0, 0.0185), Color(0.95, 0.94, 0.88), Vector3(90, 0, 0))
	for k in 11:
		var q := _taulukulma(k * 20.0)
		var c := Color(0.1, 0.5, 0.15) if k in [4, 5, 6] else (Color(0.75, 0.1, 0.08) if k > 6 else Color(0.1, 0.1, 0.1))
		B.mesh(m, B.boxm(Vector3(0.004, 0.011, 0.001)), Vector3(sin(q) * 0.039, cos(q) * 0.039, 0.021), c, Vector3(0, 0, -rad_to_deg(q)))
	_viisari = Node3D.new()
	_viisari.position.z = 0.0225
	m.add_child(_viisari)
	B.mesh(_viisari, B.boxm(Vector3(0.004, 0.036, 0.001)), Vector3(0, 0.012, 0), Color(0.75, 0.08, 0.06))
	B.mesh(_viisari, B.cyl(0.006, 0.006, 0.003, 10), Vector3.ZERO, Color(0.15, 0.15, 0.15), Vector3(90, 0, 0))


static func _taulukulma(aste: float) -> float:
	return deg_to_rad(lerpf(-130.0, 130.0, clampf(aste / 200.0, 0.0, 1.0)))


# --- Tulipesä ---------------------------------------------------------------------------------------------------------

func _pesa() -> void:
	var st := Sorvi._aloita()
	var x0 := PESA.position.x
	var x1 := PESA.end.x
	var y0 := PESA.position.y
	var y1 := PESA.end.y
	var cx := (x0 + x1) / 2.0
	var cy := (y0 + y1) / 2.0
	var s := 0.014
	var pal := PALANUT
	_boksi(st, Vector3(cx, y0 + s / 2.0, 0), Vector3(PESA.size.x, s, PESA_Z * 2.0), pal.darkened(0.3))
	_boksi(st, Vector3(cx, cy, PESA_Z - s / 2.0), Vector3(PESA.size.x, PESA.size.y, s), pal)
	_boksi(st, Vector3(x0 + s / 2.0, cy, 0), Vector3(s, PESA.size.y, PESA_Z * 2.0), pal)
	_boksi(st, Vector3(x1 - s / 2.0, cy, 0), Vector3(s, PESA.size.y, PESA_Z * 2.0), pal)
	# Etuseinä luukun aukon ympärillä.
	var a0 := Vector2(x0 + 0.07, y0 + 0.07)
	var a1 := Vector2(x1 - 0.07, y1 - 0.08)
	var z := -PESA_Z + s / 2.0
	_boksi(st, Vector3(cx, (y0 + a0.y) / 2.0, z), Vector3(PESA.size.x, a0.y - y0, s), pal)
	_boksi(st, Vector3(cx, (y1 + a1.y) / 2.0, z), Vector3(PESA.size.x, y1 - a1.y, s), pal)
	_boksi(st, Vector3((x0 + a0.x) / 2.0, cy, z), Vector3(a0.x - x0, a1.y - a0.y, s), pal)
	_boksi(st, Vector3((x1 + a1.x) / 2.0, cy, z), Vector3(x1 - a1.x, a1.y - a0.y, s), pal)
	# Kansi: paksu levy, joka on hieman pesää isompi. Pannu seisoo tässä.
	_boksi(st, Vector3(cx, KANSI_Y - 0.0075, 0), Vector3(PESA.size.x + 0.03, 0.015, PESA_Z * 2.0 + 0.03), TERAS.lerp(PALANUT, 0.35))
	# Arina.
	for k in 6:
		_boksi(st, Vector3(x0 + 0.07 + k * 0.064, y0 + 0.055, 0), Vector3(0.014, 0.014, PESA_Z * 2.0 - 0.04), TERAS)
	var mi := Sorvi._valmis(st, self, "Tulipesa")
	mi.material_override = _aine(0.8, 0.15)
	# Hiillos arinalla: alla hehkuvia paloja kolmessa sävyssä, päällä mustaa ja tuhkaista hiiltä ja kaksi hiiltynyttä halkoa.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for vari: Color in [Color(0.95, 0.2, 0.02), Color(1.0, 0.36, 0.05), Color(0.6, 0.07, 0.01)]:
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(0.07, 0.06, 0.055)
		hm.roughness = 1.0
		hm.emission_enabled = true
		hm.emission = vari
		hm.emission_energy_multiplier = 0.0
		_hiillos.append(hm)
		var hs := Sorvi._aloita()
		for k in 13:
			_boksi(hs, Vector3(rng.randf_range(x0 + 0.06, x1 - 0.06), y0 + 0.068 + rng.randf() * 0.012, rng.randf_range(-0.17, 0.17)),
				Vector3(rng.randf_range(0.022, 0.042), rng.randf_range(0.016, 0.026), rng.randf_range(0.022, 0.04)), Color.WHITE, _satunnainen(rng))
		Sorvi._valmis(hs, self, "Hiillos").material_override = hm
	var ms := Sorvi._aloita()
	for k in 22:
		var tuhka := rng.randf()
		_boksi(ms, Vector3(rng.randf_range(x0 + 0.06, x1 - 0.06), y0 + 0.08 + rng.randf() * 0.014, rng.randf_range(-0.17, 0.17)),
			Vector3(rng.randf_range(0.02, 0.045), rng.randf_range(0.014, 0.024), rng.randf_range(0.02, 0.04)),
			Color(0.05, 0.045, 0.045).lerp(Color(0.42, 0.4, 0.38), tuhka * tuhka * 0.8), _satunnainen(rng))
	_tanko(ms, Vector3(x0 + 0.09, y0 + 0.115, 0.12), Vector3(x1 - 0.08, y0 + 0.125, 0.03), 0.032, Color(0.07, 0.055, 0.05), 7)
	_tanko(ms, Vector3(x0 + 0.1, y0 + 0.12, -0.02), Vector3(x1 - 0.12, y0 + 0.17, 0.1), 0.027, Color(0.09, 0.07, 0.06), 7)
	Sorvi._valmis(ms, self, "Hiilet").material_override = _aine(1.0, 0.0)
	# Luukku saranoilla: auki, kun pesässä palaa.
	_luukku = Node3D.new()
	_luukku.position = Vector3(a0.x - 0.012, 0, -PESA_Z - 0.008)
	add_child(_luukku)
	var ls := Sorvi._aloita()
	var w := a1.x - a0.x + 0.03
	var hk := a1.y - a0.y + 0.03
	_boksi(ls, Vector3(w / 2.0, (a0.y + a1.y) / 2.0, 0), Vector3(w, hk, 0.012), PALANUT.darkened(0.1))
	for k in 3:  # ilmaraot vedon säätölevyssä
		_boksi(ls, Vector3(w / 2.0 + (k - 1) * 0.055, a0.y + 0.035, -0.007), Vector3(0.03, 0.018, 0.004), Color(0.03, 0.03, 0.03))
	for y: float in [a0.y + 0.03, a1.y - 0.03]:
		_tanko(ls, Vector3(0, y - 0.025, 0), Vector3(0, y + 0.025, 0), 0.01, TERAS_VAALEA, 8)
	_tanko(ls, Vector3(w - 0.03, (a0.y + a1.y) / 2.0 - 0.045, -0.035), Vector3(w - 0.03, (a0.y + a1.y) / 2.0 + 0.045, -0.035), 0.008, TERAS_VAALEA, 8)
	for sy: float in [-0.035, 0.035]:
		_tanko(ls, Vector3(w - 0.03, (a0.y + a1.y) / 2.0 + sy, 0), Vector3(w - 0.03, (a0.y + a1.y) / 2.0 + sy, -0.035), 0.005, TERAS_VAALEA, 6)
	var lm := Sorvi._valmis(ls, _luukku, "Luukku")
	lm.material_override = _aine(0.75, 0.2)


static func _satunnainen(rng: RandomNumberGenerator) -> Basis:
	return Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * PI, rng.randf_range(-0.5, 0.5)))


## Tulen paikka pesässä (mokki.gd _make_fire).
func tulen_paikka() -> Vector3:
	return Vector3(PESA.get_center().x, PESA.position.y + 0.08, 0.0)


## Lämpötila (°C) joka ruutu: mittarin viisari, hiillos ja luukku.
func lampo(t: float) -> void:
	if _viisari == null:
		return
	_viisari.rotation.z = -_taulukulma(t)
	var h := clampf((t - 45.0) / 40.0, 0.0, 1.0)
	for m in _hiillos:
		m.emission_energy_multiplier = h
	_luukku.rotation.y = lerp_angle(_luukku.rotation.y, deg_to_rad(105.0) if t > 45.0 else 0.0, 0.06)


# --- Pannu ja sienet --------------------------------------------------------------------------------------------------

func _pannun_malli() -> void:
	_pannu = Node3D.new()
	_pannu.name = "Pannu"
	_pannu.position = PANNU
	_pannu.rotation_degrees.y = PANNU_KULMA
	add_child(_pannu)
	var st := Sorvi._aloita()
	var rauta := Color(0.075, 0.075, 0.08)
	var nokka := func(k: float, i: int) -> float:  # kaatonokat kahdella puolella (varren suunta −Z)
		return 1.0 + (0.055 * maxf(0.0, 1.0 - absf(absf(wrapf(k, -PI, PI)) - (0.0 if absf(wrapf(k, -PI, PI)) < 1.5 else PI)) / 0.22) if i in [3, 4, 5] else 0.0)
	Sorvi._sorvi(st, [Vector2(0, 0), Vector2(0.112, 0.0), Vector2(0.12, 0.004), Vector2(0.139, 0.043), Vector2(0.1415, 0.0465), Vector2(0.136, 0.0455),
		Vector2(0.118, 0.010), Vector2(0.11, 0.0065), Vector2(0, 0.006)], Transform3D(), func(_k: float, i: int) -> Color:
			return rauta.lightened(0.06) if i in [4] else (rauta.darkened(0.2) if i >= 7 else rauta), 36, nokka)
	# Varsi −Z:n suuntaan, hieman ylös, päässä ripustusreikä (rengas).
	var ylos := Basis(Vector3.RIGHT, 0.16)
	_boksi(st, Vector3(0, 0.043, -0.152), Vector3(0.036, 0.01, 0.04), rauta, ylos)
	_tanko(st, Vector3(0, 0.044, -0.165), Vector3(0, 0.061, -0.272), VARSI_R, rauta.lightened(0.03), 12)
	Sorvi._sorvi(st, [Vector2(0.008, -0.006), Vector2(0.017, -0.006), Vector2(0.017, 0.006), Vector2(0.008, 0.006), Vector2(0.008, -0.006)],
		Transform3D(ylos, Vector3(0, 0.0635, -0.286)), func(_k: float, _i: int) -> Color: return rauta.lightened(0.03), 14)
	var mi := Sorvi._valmis(st, _pannu, "Rauta")
	mi.material_override = _aine(0.42, 0.35)
	# Voi: ohut läpikuultava lätäkkö pohjalla, reunat epätasaiset ja pinnassa vaahtokuplia.
	var vm := StandardMaterial3D.new()
	vm.albedo_texture = _voikuva()
	vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vm.roughness = 0.12
	vm.metallic_specular = 0.7
	var taso := PlaneMesh.new()
	taso.size = Vector2(0.226, 0.226)
	_voi = B.mesh(_pannu, taso, Vector3(0, 0.0085, 0), Color.WHITE)
	_voi.material_override = vm
	_voi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kypsyys = B.vcol_srgb_mat().duplicate()
	_kypsyys.roughness = 0.45
	# Höyry: pehmeäreunaisia pilviä, jotka kasvavat ja haihtuvat noustessaan.
	_hoyry = _hiukkaset(14, 1.7, Color.WHITE, 0.04)
	var pilvi := QuadMesh.new()
	pilvi.size = Vector2(0.11, 0.11)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED  # BILLBOARD_PARTICLES piirtäisi syntymättömät hiukkaset mustina kiekkoina
	hm.billboard_keep_scale = true
	hm.vertex_color_use_as_albedo = true
	var pehmea := GradientTexture2D.new()
	pehmea.width = 64
	pehmea.height = 64
	pehmea.fill = GradientTexture2D.FILL_RADIAL
	pehmea.fill_from = Vector2(0.5, 0.5)
	pehmea.fill_to = Vector2(1.0, 0.5)
	pehmea.gradient = Gradient.new()
	pehmea.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	pehmea.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	hm.albedo_texture = pehmea
	pilvi.material = hm
	_hoyry.mesh = pilvi
	var haihdu := Gradient.new()
	haihdu.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	haihdu.colors = PackedColorArray([Color(0.95, 0.95, 0.95, 0.0), Color(0.95, 0.95, 0.95, 0.17), Color(0.95, 0.95, 0.95, 0.0)])
	_hoyry.color_ramp = haihdu
	_hoyry.position.y = 0.065
	_hoyry.direction = Vector3.UP
	_hoyry.spread = 14.0
	_hoyry.gravity = Vector3(0.06, 0.12, 0)
	_hoyry.initial_velocity_min = 0.1
	_hoyry.initial_velocity_max = 0.22
	_hoyry.scale_amount_min = 0.7
	_hoyry.scale_amount_max = 1.9
	_pirske = _hiukkaset(22, 0.32, Color(1.0, 0.86, 0.42, 0.9), 0.0016)
	_pirske.direction = Vector3.UP
	_pirske.spread = 38.0
	_pirske.gravity = Vector3(0, -4.5, 0)
	_pirske.initial_velocity_min = 0.35
	_pirske.initial_velocity_max = 0.75
	annokset(0, 0)


const VARSI_R := 0.0125  # pannun varren säde (käden ote)


func _hiukkaset(maara: int, ika: float, vari: Color, r: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maara
	p.lifetime = ika
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.075
	p.position.y = 0.02
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 8
	m.rings = 4
	m.material = B.unshaded(vari)
	p.mesh = m
	_pannu.add_child(p)
	return p


## Voilätäkön kuva (96 × 96): kullankeltainen, keskeltä ohuempi ja reunasta paksumpi, vaaleita kuplia.
static func _voikuva() -> ImageTexture:
	var n := 96
	var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var kuplat: Array[Vector3] = []
	for k in 46:
		var a := rng.randf() * TAU
		var kr := sqrt(rng.randf()) * 0.86
		kuplat.append(Vector3(cos(a) * kr, sin(a) * kr, rng.randf_range(0.02, 0.055)))
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5, y + 0.5) / n * 2.0 - Vector2.ONE
			var a := p.angle()
			var reuna := 0.9 + 0.05 * sin(a * 3.0 + 1.0) + 0.035 * sin(a * 7.0) + 0.02 * sin(a * 13.0 + 2.0)
			var d := p.length() / reuna
			var c := Color(0.8, 0.55, 0.2, (0.2 + 0.3 * smoothstep(0.35, 0.95, d)) * (1.0 - smoothstep(0.94, 1.0, d)))
			for q in kuplat:
				var e := Vector2(q.x, q.y).distance_to(p) / q.z
				if e < 1.0 and d < 0.97:
					c = c.lerp(Color(0.98, 0.9, 0.66, 0.75 if e > 0.6 else 0.35), 0.8)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Tattiviipale: sienen siluetti (lakki ja jalka) 5 mm paksuna. Reuna ruskea, leikkauspinta vaalea.
static func _viipale(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var w := rng.randf_range(0.021, 0.027)
	var h := rng.randf_range(0.019, 0.024)
	var j := rng.randf_range(0.0075, 0.0105)
	var pts := PackedVector2Array()
	for k in 9:  # lakin kaari vasemmalta oikealle
		var a := PI - PI * k / 8.0
		pts.append(Vector2(cos(a) * w, sin(a) * h))
	pts.append_array([Vector2(w * 0.8, -0.005), Vector2(j, -0.004), Vector2(j * 1.25, -0.026), Vector2(0, -0.03), Vector2(-j * 1.25, -0.026), Vector2(-j, -0.004),
		Vector2(-w * 0.8, -0.005)])
	var liha := Color(0.95, 0.88, 0.7)
	var kuori := Color(0.5, 0.3, 0.14)
	var pak := 0.0028
	var kolm := Geometry2D.triangulate_polygon(pts)
	for sy: float in [-1.0, 1.0]:
		var n := Vector3(0, sy, 0)
		for i in range(0, kolm.size(), 3):
			var p := []
			var c := []
			for q in 3:
				var v := pts[kolm[i + q]]
				p.append(Vector3(v.x, sy * pak, v.y))
				c.append(liha.lerp(kuori, 0.28 if kolm[i + q] < 9 else 0.1))
			Sorvi._tri(st, p, [n, n, n], c)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var t := (b - a).normalized()
		var n := Vector3(-t.y, 0, t.x)
		if n.dot(Vector3((a.x + b.x) / 2.0, 0, (a.y + b.y) / 2.0 + 0.004)) < 0.0:
			n = -n
		var c := kuori if i < 8 else liha.darkened(0.12)
		var p := [Vector3(a.x, -pak, a.y), Vector3(b.x, -pak, b.y), Vector3(b.x, pak, b.y), Vector3(a.x, pak, a.y)]
		Sorvi._tri(st, [p[0], p[1], p[2]], [n, n, n], [c, c, c])
		Sorvi._tri(st, [p[0], p[2], p[3]], [n, n, n], [c, c, c])


## Syömättä oleva sieniruoka pannussa: litroja kantarelleja ja tatteja (main.gd joka ruutu; verkot vaihtuvat vain, kun määrä
## muuttuu). Palat kehissä pohjalla ja ylimääräiset niiden päällä.
func annokset(kant: int, tatti: int) -> void:
	var avain := kant * 1000 + tatti
	if avain == _maara or _pannu == null or paistaa:
		return
	_maara = avain
	for p in _palat:
		p.queue_free()
	_palat.clear()
	_kohdat.clear()
	_voi.visible = kant + tatti > 0
	if kant + tatti <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var n := clampi(4 + (kant + tatti) * 4, 6, PALOJA)
	for i in n:
		var kanttis := tatti == 0 or (kant > 0 and i % (kant + tatti) < kant)
		var st := Sorvi._aloita()
		var y := 0.0125
		var pos: Vector3
		if i < 4:
			pos = Vector3(cos(i * PI / 2.0 + 0.5) * 0.034, y, sin(i * PI / 2.0 + 0.5) * 0.034)
		elif i < 12:
			var a := TAU * (i - 4) / 8.0
			pos = Vector3(cos(a) * 0.082, y, sin(a) * 0.082)
		else:
			var a := TAU * (i - 12) / 6.0 + 0.3
			pos = Vector3(cos(a) * 0.052, y + 0.0125, sin(a) * 0.052)
		var k := Basis(Vector3.UP, rng.randf() * TAU)
		if kanttis:  # kyljellään, suppilo sivulle
			k = k * Basis(Vector3.RIGHT, PI / 2.0 + rng.randf_range(-0.12, 0.12))
			Sorvi.kantarelli(st, Transform3D(Basis.from_scale(Vector3(0.5, 0.62, 0.34)), Vector3(0, -0.022, 0)), rng)
			pos.y += 0.0085
		else:
			k = k * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
			_viipale(st, rng)
		var mi := Sorvi._valmis(st, _pannu, "Pala%d" % i)
		mi.material_override = _kypsyys
		mi.transform = Transform3D(k, pos)
		_palat.append(mi)
		_kohdat.append(pos)
	_vari(1.0)


## Kypsyys 0 = raaka, 1 = ruskistunut.
func _vari(k: float) -> void:
	_kypsyys.albedo_color = Color.WHITE.lerp(Color(0.86, 0.66, 0.42), k)


## Paisto: raa'at sienet pannulle, PAISTO sekuntia pirinää ja ruskistumista. Kutsuja antaa valmiin ruoan määrän.
func paista(kant: int, tatti: int, kokki: Node3D = null) -> void:
	paistaa = false
	_maara = -1
	annokset(kant, tatti)
	if _palat.is_empty():
		return
	paistaa = true
	_kokki = kokki if kokki != null and not kokki.has_grip("_r") else null
	_t = 0.0
	_vari(0.0)
	_hoyry.emitting = true
	_pirske.emitting = true
	if _aani == null:
		_aani = AudioStreamPlayer3D.new()
		_aani.stream = _pirina()
		_aani.unit_size = 2.5
		_aani.max_distance = 25.0
		if AudioServer.get_bus_index("Sfx") >= 0:
			_aani.bus = "Sfx"
		_pannu.add_child(_aani)
	_aani.volume_db = -4.0
	_aani.play()
	set_process(true)


func _process(delta: float) -> void:
	if not paistaa:
		set_process(false)
		return
	_t += delta
	var k := clampf(_t / PAISTO, 0.0, 1.0)
	_vari(smoothstep(0.1, 0.95, k))
	# Pannun ravistus kahdesti: palat liukuvat hetken jäljessä.
	var rav := ravistus(_t)
	_pannu.position = PANNU + _pannu.basis.z * rav
	for i in _palat.size():
		var p: Vector3 = _kohdat[i]
		p += Vector3(0, absf(sin(_t * 21.0 + i * 1.7)) * 0.0007, -rav * (0.35 + 0.3 * fmod(i * 0.37, 1.0)))
		_palat[i].position = p
	_ote()
	if _aani != null:
		_aani.volume_db = lerpf(-4.0, -14.0, smoothstep(0.75, 1.0, k))
	if k >= 1.0:
		lopeta()


## Paisto loppuu (valmis tai keskeytys): pannu paikalleen ja kokin käsi irti.
func lopeta() -> void:
	paistaa = false
	_pannu.position = PANNU
	_hoyry.emitting = false
	_pirske.emitting = false
	if _aani != null:
		_aani.stop()
	for i in _palat.size():
		_palat[i].position = _kohdat[i]
	if _kokki != null and is_instance_valid(_kokki):
		_kokki.clear_ik_chain("arm_r")
		_kokki.clear_grip("_r")
	_kokki = null


## Kokin oikea käsi varressa: sylinteriote varren akselille, kämmen oikealta ja hieman ylhäältä, kyynärpää sivulla.
func _ote() -> void:
	if _kokki == null or not is_instance_valid(_kokki):
		return
	var v := varsi()
	var inv := _kokki.global_transform.affine_inverse()
	var p: Vector3 = v.p
	var ylos: Vector3 = _kokki.global_basis.y
	var oikea: Vector3 = _kokki.global_basis.x
	var eteen := global_basis.z
	Ote.tartu(_kokki, "_r", VARSI_R, inv * p, inv.basis * (v.akseli as Vector3), inv.basis * (-ylos * 0.4 - oikea).normalized(),
		inv.basis * (eteen * 0.5 - ylos * 0.85).normalized(), inv * (p + oikea * 0.4 + ylos * 0.1 - eteen * 0.1))


## Pannun liike varren suunnassa hetkellä t (m).
static func ravistus(t: float) -> float:
	for alku: float in [1.4, 2.9]:
		var u := t - alku
		if u > 0.0 and u < 0.7:
			return sin(u / 0.7 * TAU * 2.0) * 0.012 * sin(u / 0.7 * PI)
	return 0.0


## Pannun varren otekohta ja suunnat maailmassa (main.gd: kokin käsi varressa).
func varsi() -> Dictionary:
	var g := _pannu.global_transform
	return {"p": g * Vector3(0, 0.0535, -0.225), "akseli": (g.basis * Vector3(0, 0.157, -0.988)).normalized()}


func pannun_paikka() -> Vector3:
	return to_global(PANNU)


## Voin pirinä: tasainen kohina ja satunnaiset napsaukset (44,1 kHz, 1,5 s silmukka).
static var _pirina_aani: AudioStreamWAV


static func _pirina() -> AudioStreamWAV:
	if _pirina_aani != null:
		return _pirina_aani
	var hz := 44100
	var n := int(hz * 1.5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var data := PackedByteArray()
	data.resize(n * 2)
	var ed := 0.0
	var naps := 0.0
	for i in n:
		var v := rng.randf() * 2.0 - 1.0
		var kork := v - ed  # ylipäästö: kohinasta terävä
		ed = v
		if rng.randf() < 0.0011:
			naps = rng.randf_range(0.35, 1.0)
		naps *= 0.985
		var reuna := minf(1.0, minf(i, n - i) / 600.0)  # silmukan sauma pehmeäksi
		data.encode_s16(i * 2, int(clampf((kork * 0.1 + v * naps * 0.42) * lerpf(0.75, 1.0, reuna), -1.0, 1.0) * 21000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = hz
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = n
	_pirina_aani = w
	return w
