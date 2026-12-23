extends Node3D
## Esan yövahti (docs/tarinarunko.md "Laavun porukka", rikos/porukka_yo.gd): yö Keskimmäisen laavun nuotiolla. Pelaaja istuu
## vapaalla hirsipenkillä lamppu kädessä, Esa valvoo vastapäätä ja Joni nukkuu laavussa. Metsästä kuuluu eläimiä: ääni kertoo
## suunnan, lampun valossa näkyvät silmät, ja niiden korkeus, väli ja väri kertovat lajin (Esan opit). Oikea tapa:
##   susi ja kettu   huuda ja kolistele valo sutta kohti
##   karhu           puhu rauhallisesti valo karhua kohti (kaksi kertaa), ei huutoa
##   hirvi ja jänis  ole hiljaa: menevät itse
##   Korpi-Kalle     kulkee yöllä asioillaan; ei silmien kiiltoa, lyhty kädessä
## Tuli pitää sudet loitolla ja kuluu; halkoja on rajallisesti. Virheet kuluttavat leirin rauhaa. Aamulla vahti päättyy.
## Peli rakentaa oman leirinsä (laavu_porukka.gd yo) samaan kehykseen kuin oikea: origo nuotiossa, +Z järvelle, +X saunalle.
## Suunnat lasketaan maastosta (aukot): eläin tulee aina linjaa, jossa rungot, laavu ja sauna eivät peitä sitä.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Leiri := preload("res://scripts/laavu_porukka.gd")
const Beast := preload("res://scripts/beast.gd")
const Hunt := preload("res://scripts/hunt_game.gd")
const MG := preload("res://scripts/mg_draw.gd")

signal finished(r: Dictionary)

const KESTO := 205.0  # yö sekunteina
const KELLO := Vector2(22.5 * 60.0, 28.5 * 60.0)  # klo 22.30 - 4.30
const SENS := 0.0026
const FOV := 62.0
const FOV_TARKKA := 34.0
const KEILA := 0.19  # valokeilan puolikas (rad), jossa silmät kiiltävät täysin
const OSUU := 0.40  # huuto ja puhe tehoavat, kun eläin on näin lähellä katseen suuntaa (rad)
const HALKOJA := 9
const PALAA := 62.0  # täysi tuli hiillokseksi (s)
const SILMA := Vector3(-1.66, 1.17, 0.30)  # katsojan silmät penkillä

## tulo = vauhti (m/s), loppu = kuinka lähelle (m), viipy = kuinka kauan katselee ennen lähtöä (s), h = silmien korkeus
## (arvio kyltin piirrosta varten), kiilto = silmien väri, koko = kiillon halkaisija (m).
const LAJIT := {
	"janis": {"nimi": "jänis", "tulo": 1.3, "loppu": 9.0, "viipy": 5.0, "kiilto": Color(1.0, 0.42, 0.24), "koko": 0.075, "askel": [2.0, 3.2]},
	"kettu": {"nimi": "kettu", "tulo": 1.7, "loppu": 8.0, "viipy": 6.0, "kiilto": Color(0.95, 1.0, 0.75), "koko": 0.085, "askel": [1.8, 3.0]},
	"susi": {"nimi": "susi", "tulo": 1.35, "loppu": 4.6, "viipy": 0.0, "kiilto": Color(0.62, 1.0, 0.36), "koko": 0.11, "askel": [1.5, 2.4]},
	"hirvi": {"nimi": "hirvi", "tulo": 1.0, "loppu": 11.0, "viipy": 7.0, "kiilto": Color(1.0, 0.93, 0.78), "koko": 0.13, "askel": [1.3, 2.0]},
	"karhu": {"nimi": "karhu", "tulo": 0.85, "loppu": 6.2, "viipy": 0.0, "kiilto": Color(1.0, 0.66, 0.22), "koko": 0.12, "askel": [1.5, 2.3]},
	"kalle": {"nimi": "Korpi-Kalle", "tulo": 1.15, "loppu": 8.0, "viipy": 6.5, "kiilto": Color.WHITE, "koko": 0.0, "askel": [0.9, 1.3]},
}
## Yön kulku: [aika s, laji]. Kolme ensimmäistä ovat Esan opetusta (yksi kerrallaan), loput limittyvät.
const OHJELMA := [[6.0, "janis"], [27.0, "hirvi"], [49.0, "susi"], [72.0, "kalle"], [88.0, "karhu"], [110.0, "kettu"], [117.0, "hirvi"],
	[132.0, "susi"], [141.0, "janis"], [152.0, "karhu"], [172.0, "susi"], [178.0, "susi"]]
const ESAN_OPIT := {
	"janis": ["Kuulitko? Kuuntele ensin, valo sitten.", "Matalalla ja vieretysten: jänis. Ole hiljaa, se menee itse."],
	"hirvi": ["Oksa katkes. Se on iso.", "Silmät korkealla ja harvassa: hirvi. Hirvelle ei huudeta."],
	"susi": ["Nyt on hiljaa. Liian hiljaa.", "Polven korkeudella, vihreät: susi. Valo silmiin ja huuda."],
	"karhu": ["Raskas askel. Ota rauhassa.", "Leveät, kellertävät: karhu. Älä huuda. Puhu sille."],
	"kalle": ["Askeleet. Kaks jalkaa.", "Lyhty, ei silmiä. Se on Kalle. Se ei oo täällä."],
	"kettu": ["Kevyt askel.", "Pienet ja vaaleat: kettu. Huuto riittää, tai anna olla."],
}
const OIKEIN := {
	"janis": ["Meni. Hyvä.", "Jänis ei tarvi neuvoja."], "hirvi": ["Se meni omia teitään.", "Oikein. Iso menee, ku saa mennä."],
	"susi": ["Kääntyi. Hyvä ääni.", "Se kuuli. Koko pitäjä kuuli."], "karhu": ["Se ymmärsi.", "Noin. Karhu ei tykkää huudosta."],
	"kettu": ["Kettu lähti.", "Se tuli makkaran takia."], "kalle": ["Kalle meni. Kukaan ei nähny mitään.", "Hyvä. Ei kysytty."],
}
const HUUDOT := ["HEI! MENE POIS!", "HUS! KOTIA!", "HEI! TÄÄ ON VARATTU!", "MENE SIITÄ!"]
const PUHEET := ["Iltaa, iltaa. Mää vaan istun tässä.", "Ei hätää. Mennään kumpiki kotia.", "Rauhassa vaan. Tässä ei oo hillaa."]
const PUU := Color(0.36, 0.25, 0.15)
const LUU := Color(0.98, 0.94, 0.84)

var vl: Node3D  # vaala.gd (Neittävä)
var metsat: Array = []  # forest.gd-solmut
var ymparisto: Environment  # pelin ympäristö: tästä tehdään yön kopio
var aurinko: DirectionalLight3D
var siemen := 0
var uusinta := false  # vahti on jo kerran pidetty: ei opetusta, enemmän liikettä
var nopeus := 1.0  # testi

var rauha := 1.0
var tuli := 0.85
var halot := HALKOJA
var elaimet: Array = []  # {laji, solmu, runko, suunta, r, tila, ...}
var tilasto := {"oikein": 0, "virheet": 0, "tunnistettu": {}, "huudot": 0}
var suunnat: Array = []  # avoimet tulosuunnat: [{"yaw", "vapaa"}]
var yaw := 0.0
var pitch := -0.04

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _vaihe := "alku"  # alku, vahti, loppu
var _leiri: Node3D
var _cam: Camera3D
var _ed_cam: Camera3D
var _env: Environment
var _taivas: ShaderMaterial
var _lamppu: Node3D
var _valo: SpotLight3D
var _keila: MeshInstance3D
var _kattila: Node3D
var _hehku: OmniLight3D
var _kipina: CPUParticles3D
var _kolina_t := 0.0
var _huuto_cd := 0.0
var _puhe_cd := 0.0
var _halko_cd := 0.0
var _tarina := 0.0
var _tarkka := 0.0
var _jono: Array = []
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _teksti := ""
var _teksti_t := 0.0
var _tekstit: Array = []
var _sana := ""  # huuto isolla
var _sana_t := 0.0
var _vihjeet: Array = []  # äänen suunnat reunoilla: {"yaw", "t"}
var _loppu_t := 0.0
var _tulos := {}
var _saved_cam: Array = []
var _halko_lento: Array = []
var _opetettu := {}


# --- Rakennus ---------------------------------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("esc_lopettaa")
	if siemen != 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	_leiri = Leiri.new()
	_leiri.yo = true
	vl.add_child(_leiri)
	_leiri.setup(vl)
	_leiri.quiet = true
	global_transform = _leiri.global_transform
	_hehku = _leiri.tuli.get_node("Hehku")
	suunnat = aukot()
	_ed_cam = get_viewport().get_camera_3d()
	_yo()
	_kamera()
	_kipinat()
	_rakenna_hud()
	Sfx.loop_on(self, "tausta_yo_1", -6.0)
	_jono = _ohjelma()
	yaw = float((suunnat[0] as Dictionary).yaw) if not suunnat.is_empty() else 0.0
	_saved_cam = [CamCtl.yaw, CamCtl.pitch]
	CamCtl.need_mouse = true
	if Touch.active:
		Touch.look.connect(_kaanna)
		Touch.set_extra([[KEY_Q, "Halko"]])
	elif DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_puhu("Esa", "Vahti alkaa. Kuuntele, katso, ja vasta sitten avaa suus." if not uusinta else "Sun vuoro. Mää istun ja katon.")
	Sfx.play_at(to_global(Vector3(-60, 8, -90)), "susi_ulvonta", -4.0)


func _exit_tree() -> void:
	CamCtl.need_mouse = false
	if not _saved_cam.is_empty():
		CamCtl.yaw = _saved_cam[0]
		CamCtl.pitch = _saved_cam[1]
	if Touch.active:
		if Touch.look.is_connected(_kaanna):
			Touch.look.disconnect(_kaanna)
		Touch.set_extra([])
	if is_instance_valid(_leiri):
		_leiri.queue_free()
	if is_instance_valid(_ed_cam):
		_ed_cam.current = true


func maa(x: float, z: float) -> float:
	return _leiri.maa(x, z)


static func suunta(y: float) -> Vector3:
	return Vector3(-sin(y), 0, -cos(y))


## Avoimet tulosuunnat: 4 asteen välein suora silmistä ulos, kunnes runko (alle 0,5 m linjasta), laavu, sauna, vesi tai liian
## jyrkkä maa katkaisee sen. Pisimmät ensin; suunnat pidetään vähintään 14 asteen päässä toisistaan.
func aukot() -> Array:
	var rungot: Array = []
	for f in metsat:
		if is_instance_valid(f) and (f as Node3D).is_visible_in_tree():
			for q: Vector4 in f.trunks_near(global_position, 48.0, 1.2):
				var l := to_local(Vector3(q.x, q.y, q.z))
				rungot.append(Vector3(l.x, l.z, 0.10 + q.w * 0.012))
	var este := [Rect2(-3.0, -5.6, 6.0, 4.2), Rect2(3.2, -3.4, 4.6, 6.2), Rect2(1.2, -1.2, 1.2, 2.4)]  # laavu, tynnyrisauna, Esan penkki
	var wl: float = to_local(vl.to_global(Vector3(0, vl._keskimmainen_wl(), 0))).y
	var kaikki: Array = []
	for k in 90:
		var y := k * TAU / 90.0
		var d := suunta(y)
		var r := 3.0
		while r < 33.0:
			var p := SILMA + d * r
			var ok := true
			for e: Rect2 in este:
				ok = ok and not e.has_point(Vector2(p.x, p.z))
			var g := maa(p.x, p.z)
			ok = ok and g > wl + 0.12 and absf(g - maa(p.x - d.x, p.z - d.z)) < 0.7
			if ok:
				for q: Vector3 in rungot:
					if absf(q.x - p.x) < 1.2 and absf(q.y - p.z) < 1.2 and Vector2(q.x - p.x, q.y - p.z).length() < 0.45 + q.z:
						ok = false
						break
			if not ok:
				break
			r += 0.5
		kaikki.append({"yaw": wrapf(y, -PI, PI), "vapaa": r - 0.5})
	kaikki.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.vapaa > b.vapaa)
	var out: Array = []
	for e: Dictionary in kaikki:
		if e.vapaa < 13.0:
			break
		if out.all(func(o: Dictionary) -> bool: return absf(angle_difference(o.yaw, e.yaw)) > deg_to_rad(14.0)):
			out.append(e)
	return out


## Yön ympäristö kameraan: kopio pelin ympäristöstä, tumma taivas ja usva; aamulla _valaistus vaalentaa sen.
func _yo() -> void:
	_env = ymparisto.duplicate() if ymparisto != null else Environment.new()
	if _env.sky != null:
		_env.sky = _env.sky.duplicate()
		_taivas = _env.sky.sky_material.duplicate() as ShaderMaterial
		_env.sky.sky_material = _taivas
	_env.glow_enabled = true


func _valaistus() -> void:
	var u := clampf(_t / KESTO, 0.0, 1.0)
	var yo := smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.86, 1.02, u))  # 0 = hämärä, 1 = yö
	if _taivas != null:
		var aamu := smoothstep(0.84, 1.0, u)
		_taivas.set_shader_parameter("top_color", Color(0.09, 0.13, 0.3).lerp(Color(0.012, 0.02, 0.055), yo).lerp(Color(0.2, 0.3, 0.55), aamu * 0.8))
		_taivas.set_shader_parameter("horizon_color", Color(0.4, 0.33, 0.4).lerp(Color(0.055, 0.08, 0.15), yo).lerp(Color(0.95, 0.6, 0.42), aamu * 0.85))
		_taivas.set_shader_parameter("ground_color", Color(0.05, 0.06, 0.08))
		_taivas.set_shader_parameter("cloud_light", Color(0.3, 0.3, 0.42).lerp(Color(0.05, 0.065, 0.11), yo).lerp(Color(1.0, 0.7, 0.55), aamu * 0.7))
		_taivas.set_shader_parameter("cloud_coverage", 0.42)
		_env.ambient_light_energy = lerpf(0.42, 0.24, yo) + aamu * 0.2
		_env.fog_light_color = Color(0.2, 0.22, 0.32).lerp(Color(0.03, 0.045, 0.08), yo).lerp(Color(0.6, 0.45, 0.42), aamu * 0.7)
	_env.tonemap_exposure = lerpf(1.15, 1.3, yo)
	if is_instance_valid(aurinko):  # main.gd _day_rhythm asettaa auringon kellosta; täällä se on kuu ja aamulla nouseva aurinko
		var a := smoothstep(0.88, 1.0, u)
		aurinko.light_color = Color(0.5, 0.62, 0.95).lerp(Color(1.0, 0.6, 0.4), a)
		aurinko.light_energy = lerpf(lerpf(0.2, 0.11, yo), 0.7, a)
		aurinko.rotation_degrees = Vector3(lerpf(-38.0, -6.0, a), 40.0, 0)


func _kamera() -> void:
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.05
	_cam.far = 900.0
	_cam.environment = _env
	add_child(_cam)
	_cam.position = SILMA + Vector3(0, maa(SILMA.x, SILMA.z), 0)
	_cam.current = true
	# Käsilamppu: musta 90-luvun retkilamppu oikeassa alakulmassa ja sen valokeila.
	_lamppu = Node3D.new()
	_cam.add_child(_lamppu)
	_lamppu.position = Vector3(0.23, -0.2, -0.46)
	_lamppu.rotation_degrees = Vector3(4.0, 5.0, 0)
	var musta := Color(0.07, 0.07, 0.08)
	B.mesh(_lamppu, B.cyl(0.026, 0.026, 0.2, 18), Vector3(0, 0, 0.06), musta, Vector3(90, 0, 0))
	for k in 5:
		B.mesh(_lamppu, B.cyl(0.0275, 0.0275, 0.008, 18), Vector3(0, 0, 0.02 + k * 0.022), musta.lightened(0.09), Vector3(90, 0, 0))
	B.mesh(_lamppu, B.cyl(0.03, 0.046, 0.07, 22), Vector3(0, 0, -0.075), musta.lightened(0.04), Vector3(90, 0, 0))
	B.mesh(_lamppu, B.cyl(0.048, 0.048, 0.018, 22), Vector3(0, 0, -0.118), Color(0.75, 0.13, 0.1), Vector3(90, 0, 0))
	B.mesh(_lamppu, B.boxm(Vector3(0.014, 0.01, 0.034)), Vector3(0, 0.028, -0.01), Color(0.75, 0.13, 0.1))
	var lasi := B.mesh(_lamppu, B.cyl(0.041, 0.041, 0.004, 22), Vector3(0, 0, -0.128), Color.WHITE, Vector3(90, 0, 0))
	lasi.material_override = B.unshaded(Color(2.4, 2.2, 1.7))
	_valo = SpotLight3D.new()
	_valo.spot_range = 46.0
	_valo.spot_angle = 11.5
	_valo.spot_angle_attenuation = 0.7
	_valo.spot_attenuation = 0.55
	_valo.light_energy = 5.0
	_valo.light_color = Color(1.0, 0.94, 0.8)
	_valo.shadow_enabled = true
	_cam.add_child(_valo)
	_valo.position = Vector3(0.12, -0.12, -0.3)
	_keila = MeshInstance3D.new()  # usvassa näkyvä keila: lisäävä, kärjestä haalistuva kartio
	var c := CylinderMesh.new()
	c.top_radius = 0.035
	c.bottom_radius = 2.6
	c.height = 15.0
	c.radial_segments = 40
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	_keila.mesh = c
	_keila.material_override = _keilamateriaali()
	_keila.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamppu.add_child(_keila)
	_keila.rotation_degrees = Vector3(90, 0, 0)
	_keila.position = Vector3(0, 0, -0.13 - 7.5)
	# Nokipannu ja puukauha: esiin huudon ajaksi.
	_kattila = Node3D.new()
	_cam.add_child(_kattila)
	_kattila.position = Vector3(-0.16, -0.5, -0.55)
	_kattila.visible = false
	var noki := Color(0.09, 0.085, 0.08)
	var pannu := Node3D.new()
	pannu.name = "Pannu"
	_kattila.add_child(pannu)
	B.mesh(pannu, B.cyl(0.062, 0.088, 0.15, 22), Vector3.ZERO, noki)
	B.mesh(pannu, B.cyl(0.066, 0.066, 0.01, 22), Vector3(0, 0.078, 0), Color(0.42, 0.42, 0.42))
	B.mesh(pannu, B.sphere(0.012, 10), Vector3(0, 0.095, 0), Color(0.45, 0.28, 0.14))
	B.mesh(pannu, B.cyl(0.012, 0.022, 0.1, 10), Vector3(-0.09, 0.03, 0), noki, Vector3(0, 0, 38))
	var sanka := TorusMesh.new()
	sanka.inner_radius = 0.075
	sanka.outer_radius = 0.083
	B.mesh(pannu, sanka, Vector3(0, 0.07, 0), Color(0.3, 0.3, 0.3), Vector3(90, 0, 0))
	var kauha := Node3D.new()
	kauha.name = "Kauha"
	_kattila.add_child(kauha)
	kauha.position = Vector3(0.17, 0.02, 0.03)
	B.mesh(kauha, B.cyl(0.011, 0.014, 0.3, 10), Vector3(0, -0.03, 0), Color(0.62, 0.45, 0.27))
	B.mesh(kauha, B.sphere(0.036, 14), Vector3(0, 0.13, 0), Color(0.62, 0.45, 0.27)).scale = Vector3(0.8, 1.2, 0.5)


func _keilamateriaali() -> ShaderMaterial:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float voima = 1.0;
void fragment() {
	float pituus = 1.0 - UV.y * 2.0;  // sylinterin kylki: UV.y 0..0,5 ylhäältä alas
	float reuna = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	ALBEDO = vec3(1.0, 0.92, 0.74);
	ALPHA = voima * 0.05 * reuna * pow(clamp(pituus, 0.0, 1.0), 1.7);
}
"""
	var m := ShaderMaterial.new()
	m.shader = s
	return m


func _kipinat() -> void:
	_kipina = CPUParticles3D.new()
	_kipina.amount = 46
	_kipina.lifetime = 1.6
	_kipina.one_shot = true
	_kipina.explosiveness = 0.85
	_kipina.emitting = false
	_kipina.direction = Vector3.UP
	_kipina.spread = 26.0
	_kipina.initial_velocity_min = 1.2
	_kipina.initial_velocity_max = 3.2
	_kipina.gravity = Vector3(0.2, -0.4, 0)
	_kipina.mesh = B.sphere(0.011, 6)
	_kipina.material_override = B.unshaded(Color(3.0, 1.4, 0.4))
	add_child(_kipina)
	_kipina.position = Vector3(0, maa(0, 0) + 0.3, 0)


func _ohjelma() -> Array:
	var l: Array = OHJELMA.duplicate(true)
	if uusinta:  # sama rakenne, lajit sekaisin (viimeiset sudet paikallaan) ja vähän tiheämmin
		var lajit: Array = l.slice(0, 10).map(func(e: Array) -> String: return e[1])
		for i in range(lajit.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var v: String = lajit[i]
			lajit[i] = lajit[j]
			lajit[j] = v
		for i in 10:
			l[i] = [7.0 + i * 15.5, lajit[i]]
	return l


# --- Eläimet ----------------------------------------------------------------------------------------------------------

## Uusi tulija avoimeen suuntaan, joka on vapaana ja mieluiten sivussa nykyisestä katseesta.
func tuo(laji: String, pakko_yaw := INF) -> Dictionary:
	var paras: Dictionary = {}
	var pisteet := -INF
	for s: Dictionary in suunnat:
		var p := _rng.randf() * 0.9 + minf(float(s.vapaa), 24.0) * 0.03 + absf(angle_difference(s.yaw, yaw)) * 0.35
		for e: Dictionary in elaimet:
			if absf(angle_difference(s.yaw, e.suunta)) < 0.7:
				p -= 5.0
		if pakko_yaw != INF:
			p = -absf(angle_difference(s.yaw, pakko_yaw))
		if p > pisteet:
			pisteet = p
			paras = s
	if paras.is_empty():
		return {}
	var tiedot: Dictionary = LAJIT[laji]
	var e := {"laji": laji, "suunta": float(paras.yaw), "r": minf(float(paras.vapaa), 27.0), "tila": "tulee", "t": 0.0, "aani": 0.5,
		"valossa": 0.0, "nahty": 0.0, "rauhoitettu": 0, "rapsy": _rng.randf_range(1.5, 4.0), "silmat": [], "etu": -1.0, "vauhti": 0.0, "opetus": 0}
	e.r0 = e.r
	e.solmu = _malli(laji, e)
	elaimet.append(e)
	_paikka(e)
	var _tiedot := tiedot
	return e


## Eläimen malli ja silmien kiilto. etu: mallin keula (-1 = -Z, 1 = +Z).
func _malli(laji: String, e: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	match laji:
		"susi", "kettu", "karhu":
			var b := Beast.new()
			b.kind = "karhu" if laji == "karhu" else "susi"
			n.add_child(b)
			b.set_physics_process(false)
			e.runko = b
			if laji == "karhu":
				_kiilto(e, b._head, [Vector3(-0.13, 0.1, -0.41), Vector3(0.13, 0.1, -0.41)])
			else:
				if laji == "kettu":
					b.scale = Vector3.ONE * 0.62
					for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
						for i in mi.mesh.get_surface_count():
							var m := mi.get_active_material(i) as StandardMaterial3D
							if m != null and m.resource_name in ["Main", "Main_Light"]:
								m.albedo_color = Color(0.6, 0.25, 0.08) if m.resource_name == "Main" else Color(0.7, 0.34, 0.14)  # suden kirjo olisi ketulla tiikerin raitoja
				_silmat_verkosta(e, b, ["Eyes_Black", "Eyes_Pupil"])
		"hirvi", "janis":
			var h := Hunt.new()
			var g: Node3D = h._model(laji)
			h.free()
			n.add_child(g)
			e.runko = g
			e.etu = 1.0
			if laji == "hirvi":
				g.get_meta("anim").play("Walk")
				_silmat_verkosta(e, g, ["Material.011"])
			else:
				g.scale = Vector3.ONE * 1.5
				_kiilto(e, g.get_node("Body"), [Vector3(-0.062, 0.427, 0.362), Vector3(0.062, 0.427, 0.362)])
		"kalle":
			var c := Looks.make(n, Korpikeittaja.KALLE)
			c.play("Walk", 0.0)
			e.runko = c
			var kasi := Node3D.new()  # lyhty roikkuu pystyssä kädestä: paikka kädestä, asento maailmasta (_liikuta)
			c.attach("hand_l", kasi, Vector3(0, -0.07, 0))
			var lyhty := _lyhty()
			n.add_child(lyhty)
			lyhty.set_meta("kasi", kasi)
			e.lyhty = lyhty
			e.kupla = B.bubble(n, Vector3(0, 2.05, 0))
	return n


## Kallen myrskylyhty: lasi, liekki, runko ja sanka; origo sangassa.
func _lyhty() -> Node3D:
	var n := Node3D.new()
	var pelti := Color(0.28, 0.1, 0.08)
	B.mesh(n, B.cyl(0.055, 0.06, 0.05, 16), Vector3(0, -0.31, 0), pelti)
	B.mesh(n, B.cyl(0.045, 0.045, 0.02, 16), Vector3(0, -0.12, 0), pelti)
	B.mesh(n, B.cyl(0.02, 0.035, 0.03, 12), Vector3(0, -0.095, 0), pelti)
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.006, 0.006, 0.2, 8), Vector3(s * 0.058, -0.2, 0), pelti)
	var liekki := B.mesh(n, B.sphere(0.03, 12), Vector3(0, -0.21, 0), Color.WHITE)
	liekki.scale = Vector3(0.7, 1.4, 0.7)
	liekki.material_override = B.unshaded(Color(3.0, 1.7, 0.6))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.35)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = Vector3(0, -0.2, 0)
	n.add_child(l)
	return n


## Silmät mallin silmäpintojen (materiaalin nimi) pisteistä: pään luun kehyksessä keskipiste kummallekin puolelle.
func _silmat_verkosta(e: Dictionary, juuri: Node3D, nimet: Array) -> void:
	for mi: MeshInstance3D in juuri.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null:
			continue
		var sk := mi.get_node(mi.skeleton) as Skeleton3D
		var bind := -1
		for i in mi.skin.get_bind_count():
			if mi.skin.get_bind_name(i) == "Head" or (mi.skin.get_bind_bone(i) >= 0 and sk.get_bone_name(mi.skin.get_bind_bone(i)) == "Head"):
				bind = i
		if bind < 0:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m == null or not m.resource_name in nimet:
				continue
			var v: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var s := [Vector3.ZERO, Vector3.ZERO]
			var n := [0, 0]
			for p in v:
				var k := 0 if p.x < 0.0 else 1
				s[k] += p
				n[k] += 1
			if n[0] == 0 or n[1] == 0:
				continue
			var kiinni := BoneAttachment3D.new()
			sk.add_child(kiinni)
			kiinni.bone_name = "Head"
			var bp: Transform3D = mi.skin.get_bind_pose(bind)
			_kiilto(e, kiinni, [bp * (s[0] / n[0]), bp * (s[1] / n[1])])
			return


## Kiilto: kameraan kääntyvä pehmeä hehku kummassakin silmässä, koko maailman metreinä (vanhemman skaala kumotaan _silmat).
func _kiilto(e: Dictionary, parent: Node3D, paikat: Array) -> void:
	for p: Vector3 in paikat:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		q.mesh = qm
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform vec4 vari : source_color = vec4(1.0);
uniform float voima = 0.0;
void vertex() {
	mat4 m = VIEW_MATRIX * MODEL_MATRIX;
	float k = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mat4(vec4(k, 0.0, 0.0, 0.0), vec4(0.0, k, 0.0, 0.0), vec4(0.0, 0.0, k, 0.0), m[3] + vec4(0.0, 0.0, 0.06, 0.0));
}
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float ydin = smoothstep(0.46, 0.30, d);
	float hehku = pow(clamp(1.0 - d, 0.0, 1.0), 2.4) * 0.55;
	ALBEDO = mix(vari.rgb, vec3(1.0), smoothstep(0.2, 0.0, d) * 0.6) * (0.9 + 0.5 * ydin);
	ALPHA = clamp(ydin + hehku, 0.0, 1.0) * voima;
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("vari", (LAJIT[e.laji] as Dictionary).kiilto)
		q.material_override = m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(q)
		q.position = p
		e.silmat.append(q)


func _paikka(e: Dictionary) -> void:
	var d := suunta(e.suunta)
	var p := SILMA + d * float(e.r)
	var n: Node3D = e.solmu
	n.position = Vector3(p.x, maa(p.x, p.z), p.z)
	var poispain: bool = e.tila in ["poistuu", "pakenee"]
	var f := d if poispain else -d  # kulkusuunta
	if e.laji == "hirvi" and e.tila in ["tulee", "poistuu"]:
		f = f.rotated(Vector3.UP, 0.35)
	var y := B.yaw_to(f) + (PI if e.etu > 0.0 else 0.0)
	n.rotation.y = y if e.t < 0.05 and e.tila == "tulee" else lerp_angle(n.rotation.y, y, 0.12)


## Askel, oksa tai ähkäisy eläimen paikasta; reunavihje näyttää suunnan myös ilman kuulokkeita.
func _aani(e: Dictionary) -> void:
	var p: Vector3 = (e.solmu as Node3D).global_position + Vector3(0, 0.3, 0)
	match e.laji:
		"janis":
			Sfx.play_at(p, "askel_nurmi", 0.0, _rng.randf_range(1.25, 1.5))
		"kettu":
			Sfx.play_at(p, "askel_metsa", -3.0, _rng.randf_range(1.2, 1.4))
		"susi":
			Sfx.play_at(p, "askel_metsa", 0.0, _rng.randf_range(0.95, 1.1))
			if _rng.randf() < 0.3:
				Sfx.play_at(p, "oksa", -10.0, 1.25)
		"hirvi":
			Sfx.play_at(p, "oksa", -1.0, _rng.randf_range(0.75, 0.9))
			if _rng.randf() < 0.25:
				Sfx.play_at(p, "hirvi", -6.0)
		"karhu":
			Sfx.play_at(p, "askel_metsa", 5.0, _rng.randf_range(0.6, 0.7))
			if _rng.randf() < 0.4:
				Sfx.play_at(p, "karhu", -8.0, _rng.randf_range(0.8, 0.9))
			else:
				Sfx.play_at(p, "oksa", -3.0, 0.7)
		"kalle":
			Sfx.play_at(p, "askel_metsa", 3.0, _rng.randf_range(0.85, 1.0))
	_vihjeet.append({"yaw": e.suunta, "t": 1.3})


func _elain(e: Dictionary, delta: float) -> void:
	var tiedot: Dictionary = LAJIT[e.laji]
	e.t += delta
	var ero := absf(angle_difference(yaw, e.suunta))
	var pero := absf(pitch - _kohdekulma(e))
	var kulma := Vector2(ero, pero * 0.8).length()
	var valo := 1.0 - smoothstep(KEILA * 0.75, KEILA * 1.55, kulma)
	e.valossa = lerpf(e.valossa, valo, 1.0 - exp(-9.0 * delta))
	var vauhti := 0.0
	match e.tila:
		"tulee":
			vauhti = tiedot.tulo
			if e.laji == "susi":  # hiipuva tuli rohkaisee suden, valo hidastaa
				vauhti *= lerpf(1.9, 0.9, clampf(tuli * 1.6, 0.0, 1.0)) * (0.55 if valo > 0.5 else 1.0)
			elif valo > 0.5:
				vauhti *= 0.5
			e.r = maxf(float(e.r) - vauhti * delta, float(tiedot.loppu))
			if e.r <= float(tiedot.loppu) + 0.01:
				e.tila = "katsoo"
				e.t = 0.0
				if e.laji == "kalle":
					_kallen_repliikki(e, ["Iltaa. En oo täällä.", "Lyhty on lainassa. Mää en.", "Kuutamokävelyllä. Selkä vaatii."].pick_random())
		"katsoo":
			if e.laji == "susi":
				_vahinko(e, 0.34, "Susi nappasi makkarapussin nuotion reunalta!", "Makkarat meni. Ens kerralla huuda.")
				e.tila = "pakenee"
			elif e.laji == "karhu":
				_vahinko(e, 0.34, "Karhu nousi takajaloilleen ja karjui!", "Mää hoidan. Iltaa, kontio. Mene nukkumaan.")
				Sfx.play_at((e.solmu as Node3D).global_position, "karhu", 6.0)
				e.tila = "karjuu"
				e.t = 0.0
			elif e.t > float(tiedot.viipy):
				_onnistui(e)
				e.tila = "poistuu"
		"karjuu":
			if e.t > 3.0:
				e.tila = "poistuu"
		"poistuu":
			vauhti = float(tiedot.tulo) * 1.5
			e.r += vauhti * delta
		"pakenee":
			vauhti = 7.0 if e.laji != "kalle" else 3.4
			e.r += vauhti * delta
	e.vauhti = vauhti
	if e.tila in ["poistuu", "pakenee"] and e.r > minf(float(e.r0) + 3.0, 30.0):
		(e.solmu as Node3D).queue_free()
		elaimet.erase(e)
		return
	_paikka(e)
	_liikuta(e, delta)
	if e.tila != "katsoo":
		e.aani -= delta
		if e.aani <= 0.0:
			var a: Array = tiedot.askel
			e.aani = _rng.randf_range(a[0], a[1]) * (0.35 if e.tila == "pakenee" else 1.0)
			_aani(e)
	if valo > 0.5 and e.tila != "pakenee":
		e.nahty += delta
		if e.nahty > 0.7:
			tilasto.tunnistettu[e.laji] = true
	# Esan opetus: ensin kuuntelu, ja kun silmät ovat olleet valossa hetken, lajin tuntomerkit.
	if not uusinta and not _opetettu.has(e.laji):
		if e.opetus == 0 and e.t > 1.0:
			e.opetus = 1
			_puhu("Esa", ESAN_OPIT[e.laji][0])
		elif e.opetus == 1 and e.nahty > 0.8:
			e.opetus = 2
			_opetettu[e.laji] = true
			_puhu("Esa", ESAN_OPIT[e.laji][1])
	_silmat(e, delta)


## Katseen pystykulma, jossa eläimen silmät ovat (rad).
func _kohdekulma(e: Dictionary) -> float:
	var p: Vector3 = (e.solmu as Node3D).position + Vector3(0, {"janis": 0.6, "kettu": 0.5, "susi": 0.8, "hirvi": 1.9, "karhu": 1.1, "kalle": 1.4}[e.laji], 0)
	var d := p - _cam.position
	return atan2(d.y, Vector2(d.x, d.z).length())


func _silmat(e: Dictionary, delta: float) -> void:
	e.rapsy -= delta
	var kiinni: bool = e.rapsy < 0.0
	if e.rapsy < -0.13:
		e.rapsy = _rng.randf_range(1.6, 4.5)
	var poispain: bool = e.tila in ["poistuu", "pakenee"]
	var tulesta := tuli * 0.16 * (1.0 - smoothstep(9.0, 20.0, float(e.r)))  # nuotion loimu antaa lähellä heikon kiillon
	var k := 0.0 if kiinni or poispain else clampf(float(e.valossa) + tulesta, 0.0, 1.0)
	for q: MeshInstance3D in e.silmat:
		(q.material_override as ShaderMaterial).set_shader_parameter("voima", k)
		var ks := (q.get_parent() as Node3D).global_basis.get_scale().x
		q.scale = Vector3.ONE * float((LAJIT[e.laji] as Dictionary).koko) * lerpf(1.0, 1.7, smoothstep(8.0, 26.0, float(e.r))) / maxf(ks, 0.0001)
		q.visible = k > 0.01


func _liikuta(e: Dictionary, delta: float) -> void:
	var v: float = e.vauhti
	match e.laji:
		"susi", "kettu", "karhu":
			var b: Node3D = e.runko
			b._speed = v
			b.phase = "standoff" if e.tila in ["katsoo", "karjuu"] else "leave" if e.tila in ["poistuu", "pakenee"] else "approach"
			b._t = e.t
			if e.tila == "karjuu" and b._roar_anim <= 0.0:
				b._roar_anim = 1.0
			b._animate(delta)
		"hirvi":
			var ap: AnimationPlayer = (e.runko as Node3D).get_meta("anim")
			var a := "Gallop" if v > 3.0 else "Walk" if v > 0.1 else "Idle"
			if ap.current_animation != a:
				ap.play(a, 0.3)
			ap.speed_scale = 0.8 if a == "Walk" else 1.0
		"janis":
			var hyppy := absf(sin(float(e.t) * (9.0 if v > 3.0 else 5.0))) if v > 0.1 else 0.0
			((e.runko as Node3D).get_node("Body") as Node3D).position.y = hyppy * 0.11
		"kalle":
			var c: Node3D = e.runko
			var a := "Sprint" if v > 2.5 else "Walk" if v > 0.1 else "Idle"
			if c._current != a:
				c.play(a, 0.25)
			var l: Node3D = e.lyhty
			l.global_position = (l.get_meta("kasi") as Node3D).global_position
			l.rotation = Vector3(0.12 * sin(float(e.t) * 5.0) * float(v > 0.1), 0, 0)


func _onnistui(e: Dictionary) -> void:
	tilasto.oikein += 1
	rauha = minf(1.0, rauha + 0.05)
	_puhu("Esa", (OIKEIN[e.laji] as Array).pick_random())
	Sfx.palaute("mittari_ylos", -6.0)


func _vahinko(e: Dictionary, maara: float, kuvaus: String, esa := "") -> void:
	tilasto.virheet += 1
	rauha -= maara
	_tarina = 1.0
	_puhu("", kuvaus)
	if esa != "":
		_puhu("Esa", esa)
	Sfx.palaute("virhe", -3.0)
	if rauha <= 0.0:
		_paata(false)
	var _e := e


func _kallen_repliikki(e: Dictionary, t: String) -> void:
	(e.kupla as Label3D).text = t
	_puhu("Kalle", t)


# --- Pelaajan teot ----------------------------------------------------------------------------------------------------

func _katseessa(laji := "") -> Array:
	return elaimet.filter(func(e: Dictionary) -> bool:
		return absf(angle_difference(yaw, e.suunta)) < OSUU and e.tila in ["tulee", "katsoo"] and (laji == "" or e.laji == laji))


## Huuto ja pannun kolistelu: susi ja kettu pakenevat, hirvi ryntää leirin läpi, karhu suuttuu, ja Joni herää vähän joka kerta.
func huuda() -> void:
	if _huuto_cd > 0.0 or _vaihe != "vahti":
		return
	_huuto_cd = 2.0
	_kolina_t = 1.15
	tilasto.huudot += 1
	_sana = HUUDOT.pick_random()
	_sana_t = 1.3
	for k in 4:
		get_tree().create_timer(0.08 + k * 0.24).timeout.connect(func() -> void:
			Sfx.play("vasara_metalli", 0.0, _rng.randf_range(1.05, 1.25)))
	var osui := false
	for e: Dictionary in _katseessa():
		osui = true
		match e.laji:
			"susi", "kettu":
				_onnistui(e)
				_pakenee(e)
			"janis":
				tilasto.virheet += 1
				rauha -= 0.05
				_puhu("Esa", "Se oli jänis.")
				_pakenee(e)
			"hirvi":
				_pakenee(e)
				_vahinko(e, 0.2, "Hirvi säikähti ja rynni leirin ohi niin, että lautaset lensi.", "Hirvelle ei huudeta.")
				Sfx.play_at((e.solmu as Node3D).global_position, "hirvi", 2.0)
			"karhu":
				e.rauhoitettu = 0
				e.r = maxf(float(e.r) - 3.0, float(LAJIT.karhu.loppu))
				_vahinko(e, 0.14, "Karhu murahti ja tuli lähemmäs.", "Ei huutoa. Puhu sille.")
				Sfx.play_at((e.solmu as Node3D).global_position, "karhu", 4.0)
			"kalle":
				_pakenee(e)
				_kallen_repliikki(e, "ÄLÄ AMMU! Se on marjamehua!")
				Sfx.play_at((e.solmu as Node3D).global_position, "kilahdus", 4.0)
				_vahinko(e, 0.1, "", "Se oli Kalle.")
	if not osui:
		rauha -= 0.06
		_puhu("Joni", ["Mitä nyt!?", "FORE! ...Ai. Mää näin unta.", "Kuka huutaa?"].pick_random())
		if rauha <= 0.0:
			_paata(false)


## Rauhallinen puhe: karhu kääntyy toisesta kerrasta, muut eivät välitä.
func puhu_rauhassa() -> void:
	if _puhe_cd > 0.0 or _vaihe != "vahti":
		return
	_puhe_cd = 2.3
	_puhu("Sinä", PUHEET.pick_random())
	for e: Dictionary in _katseessa():
		match e.laji:
			"karhu":
				e.rauhoitettu += 1
				if e.rauhoitettu >= 2:
					_onnistui(e)
					e.tila = "poistuu"
					e.t = 0.0
				else:
					_puhu("Esa", "Se kuuntelee. Vielä.")
			"susi":
				_puhu("Esa", "Susi ei keskustele.")
			"kalle":
				_kallen_repliikki(e, ["No iltaa.", "Komia yö. En nähny teitä."].pick_random())


func lisaa_halko() -> void:
	if _halko_cd > 0.0 or _vaihe != "vahti":
		return
	if halot <= 0:
		_puhu("Esa", "Halot loppu. Lampulla mennään.")
		_halko_cd = 1.5
		return
	_halko_cd = 0.9
	halot -= 1
	var h := B.mesh(self, B.cyl(0.05, 0.06, 0.46, 9), Vector3.ZERO, Color(0.72, 0.62, 0.46))
	_halko_lento.append({"n": h, "t": 0.0, "a": _cam.position + suunta(yaw) * 0.4 + Vector3(0, -0.4, 0), "b": Vector3(0.05, maa(0, 0) + 0.22, 0.0)})


func _pakenee(e: Dictionary) -> void:
	e.tila = "pakenee"
	e.t = 0.0
	e.aani = 0.0


# --- Joka ruutu -------------------------------------------------------------------------------------------------------

func _kaanna(rel: Vector2) -> void:
	if get_tree().paused or _vaihe == "loppu":
		return
	var s: float = SENS * Settings.get_v("mouse_sens") * lerpf(1.0, 0.5, _tarkka)
	yaw = wrapf(yaw - rel.x * s, -PI, PI)
	pitch = clampf(pitch - rel.y * s * (-1.0 if Settings.get_v("invert_y") else 1.0), -0.5, 0.45)


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused or Touch.active:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_kaanna(ev.relative)


func _process(delta: float) -> void:
	delta *= nopeus
	if _vaihe == "alku":
		_vaihe = "vahti"
	_huuto_cd -= delta
	_puhe_cd -= delta
	_halko_cd -= delta
	_sana_t -= delta
	_tarina = maxf(0.0, _tarina - delta * 1.8)
	if _vaihe == "vahti":
		_t += delta
		if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
			_lopeta({"voitto": false, "luovutti": true})
			return
		var kaanto := Input.get_axis("right", "left")
		if kaanto != 0.0:
			yaw = wrapf(yaw + kaanto * delta * lerpf(1.7, 0.6, _tarkka), -PI, PI)
		var nyokka := Input.get_axis("back", "forward")
		if nyokka != 0.0:
			pitch = clampf(pitch + nyokka * delta * 0.7, -0.5, 0.45)
		if Input.is_action_just_pressed("jump"):
			huuda()
		if Input.is_action_just_pressed("interact"):
			puhu_rauhassa()
		if Input.is_action_just_pressed("bell"):
			lisaa_halko()
		while not _jono.is_empty() and _t >= float(_jono[0][0]):
			tuo(_jono.pop_front()[1])
		if _t > 168.0 and _t - delta <= 168.0:
			Sfx.play_at(to_global(suunta(yaw + 2.0) * 45.0 + Vector3(0, 3, 0)), "susi_ulvonta", 3.0)
			_puhu("Esa", "Nyt ne tulee. Kaks. Eri puolilta.")
		elif _t > 104.0 and _t - delta <= 104.0:
			Sfx.play_at(to_global(Vector3(-70, 6, 50)), "susi_ulvonta", -3.0)
		tuli = maxf(0.0, tuli - delta / PALAA * (0.55 if tuli < 0.3 else 1.0))
		if tuli < 0.24 and tuli + delta / PALAA * 0.55 >= 0.24:
			_puhu("Esa", "Tuli hiipuu. Halko." if halot > 0 else "Tuli hiipuu. Annetaan hiipua.")
		if _t >= KESTO and elaimet.is_empty():
			_paata(true)
	else:
		_loppu_t += delta
		if _vaihe == "loppu" and _loppu_t > 3.4:
			_lopeta(_tulos)
			return
	for e: Dictionary in elaimet.duplicate():
		_elain(e, delta)
	_tekstijono(delta)
	for v: Dictionary in _vihjeet.duplicate():
		v.t -= delta
		if v.t <= 0.0:
			_vihjeet.erase(v)
	_paivita_tuli(delta)
	_paivita_kamera(delta)
	_valaistus()
	_nappaimet()
	_hud_c.queue_redraw()


func _paivita_tuli(delta: float) -> void:
	for h: Dictionary in _halko_lento.duplicate():
		h.t += delta * 1.9
		var u: float = minf(h.t, 1.0)
		var n: Node3D = h.n
		n.position = (h.a as Vector3).lerp(h.b, u) + Vector3(0, sin(u * PI) * 0.45, 0)
		n.rotation = Vector3(1.2 + u * 5.0, 0.6, 0.3)
		if u >= 1.0:
			n.queue_free()
			_halko_lento.erase(h)
			tuli = minf(1.0, tuli + 0.42)
			_kipina.restart()
			_kipina.emitting = true
			Sfx.play_at(_kipina.global_position, "halko", -2.0)
	var t: Node3D = _leiri.tuli
	var k := lerpf(0.42, 1.25, tuli)
	t.scale = t.scale.lerp(Vector3(lerpf(0.7, 1.1, tuli), k, lerpf(0.7, 1.1, tuli)), 1.0 - exp(-3.0 * delta))
	_hehku.light_energy = (1.0 + 4.2 * tuli) * (1.0 + 0.13 * sin(_t * 9.0) + 0.08 * sin(_t * 23.0))
	_hehku.omni_range = lerpf(6.0, 15.0, tuli)


func _paivita_kamera(delta: float) -> void:
	# Tarkkuus: kun valo on lähellä silmiä, kuva tarkentuu niihin (pieni eläin erottuu kaukaa).
	var tahto := 0.0
	for e: Dictionary in elaimet:
		if e.tila in ["tulee", "katsoo", "karjuu"] and float(e.r) > 7.0:
			tahto = maxf(tahto, e.valossa)
	if _vaihe != "vahti":
		tahto = 0.0
	_tarkka = lerpf(_tarkka, tahto, 1.0 - exp(-2.6 * delta))
	_cam.fov = lerpf(FOV, FOV_TARKKA, smoothstep(0.35, 1.0, _tarkka))
	var h := Vector3(sin(_t * 1.3) * 0.004, sin(_t * 1.9) * 0.006, 0)
	var tar := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02 * _tarina
	_cam.rotation = Vector3(pitch + h.y + tar.x, yaw + h.x + tar.y, 0)
	if _vaihe == "loppu" and _tulos.get("voitto", false):  # aamu: katse järvelle nousevaan aurinkoon
		var u := smoothstep(0.0, 2.6, _loppu_t)
		_cam.rotation = Vector3(lerp_angle(pitch, 0.03, u), lerp_angle(yaw, PI + 0.25, u), 0)
	var nyt := smoothstep(0.0, 0.18, _kolina_t) * smoothstep(1.15, 0.95, _kolina_t)
	if _kolina_t > 0.0:
		_kolina_t -= delta
		nyt = smoothstep(0.0, 0.2, _kolina_t) * (1.0 - smoothstep(0.98, 1.15, _kolina_t))
		_kattila.visible = true
		_kattila.position = Vector3(-0.17, lerpf(-0.5, -0.17, nyt), -0.55)
		var isku := absf(sin((1.15 - _kolina_t) * PI / 0.24))
		(_kattila.get_node("Kauha") as Node3D).rotation = Vector3(0, 0, lerpf(0.75, 0.12, isku))
		(_kattila.get_node("Pannu") as Node3D).rotation = Vector3(0, 0, -0.08 * isku)
	else:
		_kattila.visible = false
	_lamppu.position = Vector3(0.23, -0.2 - 0.02 * nyt, -0.46) + h * 0.6
	_valo.light_energy = 5.0 * (1.0 - 0.75 * smoothstep(0.94, 1.0, _t / KESTO))
	((_keila.material_override as ShaderMaterial)).set_shader_parameter("voima", 1.0 - 0.8 * smoothstep(0.9, 1.0, _t / KESTO))
	if is_instance_valid(_leiri) and _leiri.yo:  # Joni hengittää
		var p := _leiri.get_node_or_null("Nukkuja/Pussi") as Node3D
		if p != null:
			p.scale = Vector3(1, 1, 1.0 + 0.03 * sin(_t * 1.5))


func _paata(voitto: bool) -> void:
	if _vaihe == "loppu":
		return
	_vaihe = "loppu"
	_loppu_t = 0.0
	for e: Dictionary in elaimet:
		if not e.tila in ["pakenee", "poistuu"]:
			e.tila = "poistuu"
	_tulos = {"voitto": voitto, "luovutti": false, "rauha": maxf(rauha, 0.0), "oikein": tilasto.oikein, "virheet": tilasto.virheet,
		"lajeja": (tilasto.tunnistettu as Dictionary).size(), "halot": halot}
	_tekstit.clear()
	_teksti_t = 0.0
	if voitto:
		_puhu("Esa", "Aamu. Se kääntyi pohjoiseen. Kaisuan hiehot saa nukkua.")
		Sfx.palaute("onnistuminen")
	else:
		_puhu("Esa", "Vahti vaihtuu. Mää katon loput.")
		Sfx.palaute("havio")


func _lopeta(r: Dictionary) -> void:
	if _vaihe == "valmis":
		return
	_vaihe = "valmis"
	set_process(false)
	finished.emit(r)
	queue_free()


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------

func _rakenna_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_piirra)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _nappaimet() -> void:
	_keys.set_text("%s valo   %s huuda   %s puhu rauhassa   %s halko tuleen   %s lopeta" % ["[Hiiri]", Settings.cap("jump"),
		Settings.cap("interact"), Settings.cap("bell"), Settings.cap("mount")])


func _puhu(kuka: String, t: String) -> void:
	if t == "":
		return
	_tekstit.append([kuka, t])
	if _tekstit.size() > 3:
		_tekstit.pop_front()


func _tekstijono(delta: float) -> void:
	_teksti_t -= delta
	if _teksti_t <= 0.0:
		_teksti = ""
		if not _tekstit.is_empty():
			var r: Array = _tekstit.pop_front()
			_teksti = ("%s: \"%s\"" % [r[0], r[1]]) if r[0] != "" else r[1]
			_teksti_t = maxf(1.9, 0.9 + String(r[1]).length() * 0.05)
			if r[0] == "Esa":
				var paa: Vector3 = _leiri.esa.to_global(_leiri.esa.bone_position("Head")) + Vector3(0, 0.3, 0)
				var q := _cam.unproject_position(paa) / _hud_c.size
				if not _cam.is_position_behind(paa) and Rect2(0.12, 0.05, 0.76, 0.7).has_point(q):  # puhuja näkyy: kupla riittää
					_leiri.quiet = false
					_leiri.say(r[1], "Esa")
					_teksti = ""


func _kirj(p: Vector2, t: String, koko: int, vari := LUU, w := -1.0, tas := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var f := ThemeDB.fallback_font
	_hud_c.draw_string_outline(f, p, t, tas, w, koko, 5, Color(0.05, 0.03, 0.02, 0.85))
	_hud_c.draw_string(f, p, t, tas, w, koko, vari)


func _piirra() -> void:
	var s := _hud_c.size
	_piirra_kyltti()
	_piirra_rauha(s)
	_piirra_tuli(s)
	_piirra_opit(s)
	_piirra_vihjeet(s)
	var f := ThemeDB.fallback_font
	if _teksti != "":
		var w := minf(f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 46.0, s.x * 0.5)
		var rivit := ceili(f.get_string_size(_teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x / (w - 40.0))
		var r := Rect2((s.x - w) / 2.0, s.y - 96.0 - 27.0 * rivit, w, 20 + 27 * rivit)
		MG.box(_hud_c, r, Color(0.98, 0.94, 0.82, 0.94), 10, 4, Color(0.35, 0.25, 0.15), 2)
		_hud_c.draw_multiline_string(f, r.position + Vector2(20, 29), _teksti, HORIZONTAL_ALIGNMENT_CENTER, w - 40.0, 21, -1, Color(0.2, 0.14, 0.08))
	if _sana_t > 0.0:
		var a := clampf(_sana_t * 3.0, 0.0, 1.0)
		var k := 1.0 + 0.15 * sin(_sana_t * 38.0) * a
		var p := Vector2(0, s.y * 0.36)
		_hud_c.draw_string_outline(f, p, _sana, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(50 * k), 14, Color(0.15, 0.06, 0.02, a))
		_hud_c.draw_string(f, p, _sana, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(50 * k), Color(1.0, 0.82, 0.3, a))


## Kyltti: kellonaika ja yön kulku kuusta aurinkoon.
func _piirra_kyltti() -> void:
	var r := Rect2(18, 16, 252, 92)
	MG.wood(_hud_c, r, PUU, 31.0, 4)
	_hud_c.draw_rect(r, Color(0.16, 0.1, 0.05), false, 3.0)
	for q: Vector2 in [Vector2(9, 9), Vector2(r.size.x - 9, 9), Vector2(9, r.size.y - 9), Vector2(r.size.x - 9, r.size.y - 9)]:
		_hud_c.draw_circle(r.position + q, 3.5, Color(0.7, 0.7, 0.68))
	var m := lerpf(KELLO.x, KELLO.y, clampf(_t / KESTO, 0.0, 1.0))
	_kirj(r.position + Vector2(18, 32), "ESAN YÖVAHTI", 19)
	_kirj(r.position + Vector2(0, 32), "%d.%02d" % [int(m / 60.0) % 24, int(m) % 60], 21, Color(1.0, 0.86, 0.5), r.size.x - 18, HORIZONTAL_ALIGNMENT_RIGHT)
	var a := r.position + Vector2(38, 62)
	var b := r.position + Vector2(r.size.x - 38, 62)
	_hud_c.draw_line(a, b, Color(0.13, 0.08, 0.04), 7.0)
	var u := clampf(_t / KESTO, 0.0, 1.0)
	_hud_c.draw_line(a, a.lerp(b, u), Color(0.95, 0.72, 0.35), 4.0)
	_kuu(a - Vector2(19, 0), 10.0)
	var c := b + Vector2(19, 0)
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		_hud_c.draw_line(c + d * 9.0, c + d * 13.0, Color(1.0, 0.8, 0.3), 2.0)
	_hud_c.draw_circle(c, 7.0, Color(1.0, 0.78, 0.28))
	_hud_c.draw_circle(a.lerp(b, u), 6.0, LUU)


func _kuu(c: Vector2, r: float) -> void:
	# Sirppi: iso kaari ja sen läpi kulkeva pienempi (keskipiste 0,5 r, säde 0,85 r), päät samoissa leikkauspisteissä.
	var p := PackedVector2Array()
	for k in 13:
		p.append(Vector2.from_angle(lerpf(deg_to_rad(58.2), deg_to_rad(301.8), k / 12.0)) * r)
	for k in range(1, 12):
		p.append(Vector2(r * 0.5, 0) + Vector2.from_angle(lerpf(deg_to_rad(271.9), deg_to_rad(88.1), k / 12.0)) * r * 0.85)
	_hud_c.draw_colored_polygon(Transform2D(-0.35, c) * p, Color(0.93, 0.93, 0.82))


## Leirin rauha: nukkuva Joni makuupussissa; pussi täyttyy rauhasta ja z-kirjaimet vähenevät.
func _piirra_rauha(s: Vector2) -> void:
	var r := Rect2(s.x - 262, 16, 244, 74)
	MG.box(_hud_c, r, Color(0.08, 0.09, 0.12, 0.72), 10, 0, Color(0.8, 0.76, 0.62, 0.5), 2)
	_kirj(r.position + Vector2(14, 24), "Leirin rauha", 17)
	var y := r.position.y + 50
	var x0 := r.position.x + 40
	var w := 168.0
	var tausta := StyleBoxFlat.new()
	tausta.bg_color = Color(0.12, 0.16, 0.13)
	tausta.set_corner_radius_all(13)
	_hud_c.draw_style_box(tausta, Rect2(x0, y - 12, w, 24))
	var vari := Color(0.36, 0.62, 0.36).lerp(Color(0.85, 0.3, 0.16), smoothstep(0.6, 0.15, rauha))
	var tayte := StyleBoxFlat.new()
	tayte.bg_color = vari
	tayte.set_corner_radius_all(11)
	_hud_c.draw_style_box(tayte, Rect2(x0 + 2, y - 10, maxf((w - 4) * clampf(rauha, 0.0, 1.0), 22.0), 20))
	for k in 7:
		_hud_c.draw_line(Vector2(x0 + 24 + k * 22, y - 9), Vector2(x0 + 24 + k * 22, y + 9), Color(0, 0, 0, 0.16), 2.0)
	_hud_c.draw_circle(Vector2(x0 - 6, y - 1), 13.5, Color(0.07, 0.05, 0.04))  # Jonin pää: tukka, kasvot, silmäviivat
	_hud_c.draw_circle(Vector2(x0 - 4, y + 1), 11.0, Color(0.96, 0.8, 0.68))
	for sy: float in [-4.0, 4.0]:
		_hud_c.draw_arc(Vector2(x0 - 3, y + 1 + sy), 2.6, -PI * 0.5, PI * 0.5, 8, Color(0.15, 0.1, 0.08), 1.6)
	var z := ceili(clampf(rauha, 0.0, 1.0) * 3.0)
	for k in z:
		var o := fmod(_t * 0.4 + k * 0.33, 1.0)
		_kirj(Vector2(r.end.x - 78 + k * 17 + o * 5.0, r.position.y + 30 - o * 12.0), "z", 12 + k * 3, Color(0.85, 0.9, 1.0, 1.0 - o * 0.7))


## Nuotio ja halot vasemmassa alakulmassa.
func _piirra_tuli(s: Vector2) -> void:
	var r := Rect2(18, s.y - 128, 212, 92)
	MG.box(_hud_c, r, Color(0.08, 0.09, 0.12, 0.72), 10, 0, Color(0.8, 0.76, 0.62, 0.5), 2)
	var c := r.position + Vector2(44, 74)
	for k: float in [-1.0, 1.0]:
		_hud_c.draw_line(c + Vector2(-20 * k, 5), c + Vector2(20 * k, -3), Color(0.32, 0.2, 0.11), 7.0)
	var h := lerpf(10.0, 56.0, tuli)
	for kerros in [[1.0, Color(0.95, 0.38, 0.1)], [0.7, Color(1.0, 0.62, 0.15)], [0.38, Color(1.0, 0.92, 0.55)]]:
		var k: float = kerros[0]
		var p := PackedVector2Array()
		for i in 15:
			var u := i / 14.0
			var x := lerpf(-17.0, 17.0, u) * k
			var kaari := sin(u * PI)
			var lie := pow(kaari, 1.4) * h * k + sin(_t * 11.0 + u * 9.0 + k * 3.0) * 2.5 * kaari
			p.append(c + Vector2(x + sin(_t * 7.0 + u * 4.0) * 2.0 * kaari, -lie))
		p.append(c + Vector2(12.0 * k, 3))
		p.append(c + Vector2(-12.0 * k, 3))
		if Geometry2D.triangulate_polygon(p).size() > 0:
			_hud_c.draw_colored_polygon(p, kerros[1])
	_kirj(r.position + Vector2(92, 26), "Halkoja %d" % halot, 17, LUU if halot > 0 else Color(1.0, 0.5, 0.35))
	for k in HALKOJA:
		var q := r.position + Vector2(100 + (k % 5) * 21, 46 + (k / 5) * 21)
		var on := k < halot
		_hud_c.draw_circle(q, 9.0, Color(0.36, 0.24, 0.13) if on else Color(0.2, 0.19, 0.18, 0.6))
		if on:
			_hud_c.draw_circle(q, 7.0, Color(0.86, 0.7, 0.46))
			_hud_c.draw_arc(q, 4.2, 0, TAU, 14, Color(0.6, 0.43, 0.25), 1.2)
			_hud_c.draw_circle(q, 1.4, Color(0.5, 0.34, 0.2))


## Esan opit tuohella: silmäparit oikeilla korkeuksilla ja oikea teko.
func _piirra_opit(s: Vector2) -> void:
	var r := Rect2(s.x - 262, s.y - 222, 244, 186)
	_hud_c.draw_set_transform(r.position + r.size / 2.0, -0.018)
	var q := Rect2(-r.size / 2.0, r.size)
	MG.box(_hud_c, q, Color(0.9, 0.84, 0.72, 0.93), 5, 4, Color(0.6, 0.48, 0.34), 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for k in 16:  # tuohen viirut
		var a := q.position + Vector2(rng.randf_range(6, q.size.x - 60), rng.randf_range(6, q.size.y - 6))
		_hud_c.draw_line(a, a + Vector2(rng.randf_range(14, 50), 0), Color(0.45, 0.34, 0.24, 0.28), rng.randf_range(1.0, 2.2))
	var muste := Color(0.17, 0.12, 0.09)
	var f := ThemeDB.fallback_font
	_hud_c.draw_string(f, q.position + Vector2(14, 24), "SILMÄT", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, muste)
	_hud_c.draw_line(q.position + Vector2(66, 164), q.position + Vector2(66, 34), Color(muste, 0.35), 1.2)
	var rivit := [["hirvi", 48.0, 13.0, 4.0, "hirvi: ole hiljaa"], ["karhu", 82.0, 11.0, 4.6, "karhu: puhu rauhassa"], ["susi", 112.0, 7.5, 3.8, "susi: huuda"],
		["kettu", 136.0, 5.5, 3.0, "kettu: huuda"], ["janis", 158.0, 4.2, 2.8, "jänis: ole hiljaa"]]
	for v: Array in rivit:
		var c := q.position + Vector2(38, v[1])
		var vk: Color = (LAJIT[v[0]] as Dictionary).kiilto
		_hud_c.draw_circle(c, v[2] + 7.0, Color(0.13, 0.12, 0.13))
		for sx: float in [-1.0, 1.0]:
			_hud_c.draw_circle(c + Vector2(sx * v[2], 0), v[3] + 1.6, Color(vk, 0.35))
			_hud_c.draw_circle(c + Vector2(sx * v[2], 0), v[3], vk)
		_hud_c.draw_string(f, q.position + Vector2(74, float(v[1]) + 5.0), v[4], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, muste)
	_hud_c.draw_set_transform(Vector2.ZERO)


## Äänen suunta: kaaret ruudun reunassa (sivulla tai takana) tai heikko rengas suunnassa, joka on kuvassa.
func _piirra_vihjeet(s: Vector2) -> void:
	for v: Dictionary in _vihjeet:
		var d := angle_difference(yaw, v.yaw)  # + = vasemmalla
		var a := clampf(float(v.t) / 0.7, 0.0, 1.0)
		var kaari := (1.3 - float(v.t)) * 16.0
		var puoli := deg_to_rad(_cam.fov) * 0.5 * s.x / maxf(s.y, 1.0) * 0.9
		if absf(d) < puoli:
			continue
		var vas := d > 0.0
		var x := 10.0 if vas else s.x - 10.0
		var y := s.y * lerpf(0.46, 0.60, smoothstep(PI * 0.5, PI, absf(d)))
		for k in 3:
			var rr := 14.0 + k * 11.0 + kaari
			_hud_c.draw_arc(Vector2(x, y), rr, -0.75 if vas else PI - 0.75, 0.75 if vas else PI + 0.75, 14, Color(0.98, 0.9, 0.66, a * (0.8 - k * 0.2)), 3.0, true)
		if absf(d) > PI * 0.62:
			_kirj(Vector2(14.0 if vas else s.x - 84.0, y + 62.0), "takana", 15, Color(0.98, 0.9, 0.66, a), 70, HORIZONTAL_ALIGNMENT_LEFT if vas else HORIZONTAL_ALIGNMENT_RIGHT)
