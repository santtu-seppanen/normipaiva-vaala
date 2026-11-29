extends CanvasLayer
## Kevyen kranaatinheittimen kertausharjoitus (Kainuun prikaati, Hoikankangas; main.gd _start_kranaatinheitin). Oma 3D-lavastus
## SubViewportissa (CLAUDE.md malli 2, kuten kolmio_kohtaus.gd): heitinasema ampuma-alueella, mäntykangas, avoin rinne 400–900 m
## päässä ja kolme maalia (romuauto, tynnyrit, pressutaulu). Heitin on 81 KRH 71 -tyyppinen "kevyt heitin" (putki, kaksijalkainen
## tuki korotus- ja suuntaruuveineen, pyöreä vastin, suuntain kahden libellin kera ja kollimaattori kiintopisteenä), kranaatit
## harjoituskranaatteja. Hahmot Looks.make-hahmoja M91-tyylisessä maastopuvussa, kypärä ja kuulosuojaimet.
## Kulku: varustus (oma asu vaihtuu maastopukuun, kuulosuojaimet itse päähän) -> roolin valinta (heittimenjohtaja tai suuntaaja)
## -> pystytys -> kolme maalia (haarukointi, toinen suunta, kiireellinen) -> tulos. Johtaja antaa tulikomennon osat järjestyksessä
## valikosta, NPC-suuntaaja toistaa (joskus väärin: KORJAA); suuntaaja vääntää ruuveja NPC-johtajan komentojen mukaan.
## Turvallisuusrikkeet (lataus ennen TULI-komentoa, laukaus ilman kuulosuojaimia, suunta turvakulman ulkopuolelle) keskeyttävät.
## Komentosanat ja piiruluvut ovat pelin omia (docs/pelin-sisalto.md), eivät ammuntataulukoita.
## Akselit: heitin origossa, -Z = maalin suunta ja kaikkien hahmojen etusuunta, +X oikealle. Suunta piiruina (6000 = täysi ympyrä):
## BASE_S = -Z, suurempi = oikealle. Korotus piiruina, kantama pelin omalla kaavalla range_of (panos 2).
## finished(r): {quit, rike, role, grade, pass, score}.

signal finished(r: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const MIL := TAU / 6000.0
const BASE_S := 3000.0
const SECTOR := Vector2(2750.0, 3250.0)  # turvakulma (suuntaimen asteikossa punaisella sen ulkopuolella)
const E_MIN := 800.0
const E_MAX := 1400.0
const GROUND_LAYER := 16  # terrain.gd COLLISION_LAYER (Asento.solids tarkistaa maan tällä kerroksella)
const HIT_R := 30.0  # maalialue (m)
const MAX_SHOTS := 8  # kranaatteja maalia kohden ennen kuin "loppu"
const FLIGHT := 3.4  # lentoaika (s, pelin lyhennetty)
## Heitin (paikallinen, ennen suuntaa): kuulanivel vastimen keskellä, putki sen yläpuolella, tuen jalat edessä.
const PIVOT := Vector3(0, 0.075, 0)
const TUBE_L := 1.2
const TUBE_R := 0.05
const COLLAR_AT := 0.76  # kaulus putkea pitkin nivelestä
const HUB := Vector3(0, 0.3, -0.5)  # tuen jalkojen nivel (korotuskoneiston alapää)
const FEET := [Vector3(-0.36, 0.0, -0.68), Vector3(0.36, 0.0, -0.68)]
const CRANK_R := 0.06  # ruuvien käsipyörien säde
## Maalit: suunta ja etäisyys (oikeat), arviot kartalta (havainto johtajalle), aikaraja (s) ja suuntauksen aikaraja.
const TARGETS := [
	{"id": "romuauto", "desc": "romuauto rinteen juurella", "s": 3150.0, "r": 620.0, "est_s": 3130.0, "est_r": 680.0, "par": 150.0, "lay": 30.0},
	{"id": "tynnyrit", "desc": "tynnyriryhmä vasemmalla", "s": 2880.0, "r": 480.0, "est_s": 2900.0, "est_r": 440.0, "par": 120.0, "lay": 25.0},
	{"id": "taulu", "desc": "KIIREELLINEN: pressutaulu rinteen yläosassa", "s": 3040.0, "r": 760.0, "est_s": 3020.0, "est_r": 820.0, "par": 90.0, "lay": 16.0},
]
## Johtajan komento-osat: id, teksti, luokka. Järjestys alkukomennossa: ORDER.
const PARTS := [
	["varoitus", "HEITIN, TULITEHTÄVÄ!", "varoitus"],
	["ammus", "Harjoitus, panos 2", "ammus"],
	["yksi", "Yksi laukaus", "tulitapa"],
	["teho", "TEHOAMMUNTA, kolme laukausta", "tulitapa"],
	["suunta", "SUUNTA", "suunta"],
	["korotus", "KOROTUS", "korotus"],
	["tuli", "TULI!", "laukaisu"],
	["komennostani", "KOMENNOSTANI", "laukaisu"],
	["korjaa", "KORJAA!", "korjaa"],
	["lataa", "LATAA!", "lataa"],
]
const ORDER := ["varoitus", "ammus", "tulitapa", "suunta", "korotus", "laukaisu"]
## Hahmot: nimi, rooli. Pelaajan rooli korvaa NPC:n samassa paikassa.
const NPC_NAMES := {"johtaja": "Alikersantti Juntunen", "suuntaaja": "Huotari", "lataaja": "Pasanen", "ammusmies": "Korhonen",
	"valvoja": "Vääpeli Kyllönen"}
const M91 := [Color(0.5, 0.55, 0.34), Color(0.33, 0.41, 0.22), Color(0.17, 0.24, 0.13), Color(0.33, 0.25, 0.15), Color(0.07, 0.08, 0.06)]
const OLIVE := Color(0.27, 0.3, 0.19)
const STEEL := Color(0.2, 0.23, 0.18)
const RESERVISTS := {
	"johtaja": {"skin": Color(0.95, 0.78, 0.68), "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.82, "belly": 0.35, "beard": false},
	"suuntaaja": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.65, 0.4), "height": 1.76, "belly": 0.5, "beard": false},
	"lataaja": {"skin": Color(0.93, 0.76, 0.66), "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.86, "belly": 0.7, "beard": true},
	"ammusmies": {"skin": Color(0.98, 0.82, 0.72), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "belly": 0.2, "beard": false},
	"valvoja": {"skin": Color(0.9, 0.72, 0.62), "hair": "Hair_Buzzed", "hair_color": Color(0.6, 0.6, 0.58), "height": 1.8, "belly": 0.9, "beard": false},
}
## Paikat (heittimen avaruus; -Z = maali) ja asennot. Suuntaaja polvillaan suuntaimen vasemmalla puolella, lataaja putken oikealla
## puolella suun takana (ei koskaan suun edessä), ammusmies takana laatikoiden luona, johtaja takana oikealla kiikari silmillä.
const SPOTS := {
	"suuntaaja": [Vector3(-0.62, 0, -0.24), -PI / 2.0 + 0.15],
	"lataaja": [Vector3(0.4, 0, -0.32), PI / 2.0 - 0.25],
	"ammusmies": [Vector3(1.05, 0, 0.75), 0.6],
	"johtaja": [Vector3(-1.5, 0, 1.4), 0.15],
	"valvoja": [Vector3(0.9, 0, 2.2), 0.39],  # takana oikealla säkkirenkaan sisällä, ei latauskameran edessä
	"pelaaja": [Vector3(-1.25, 0, 2.3), 0.98],  # varustuksessa vääpelin edessä (ennen roolia), kasvot vääpeliin
}
const KIIKARI_EYE := Vector3(-1.5, 1.72, 1.0)  # johtajan silmien edestä (kamera ei saa olla kypärän sisällä)

var role := ""  # "johtaja" tai "suuntaaja" (valinnan jälkeen)
var drunk := 0.0  # käden huojunta (main.gd _hand_shake)
var misread_p := 0.3  # NPC-suuntaajan väärän toiston todennäköisyys maalin alkukomennossa (Normaali)
var forget_p := 0.12  # NPC-suuntaaja unohtaa libellin
var force_misread := -1  # testi: 1 = väärä toisto aina, 0 = ei koskaan
var force_forget := -1
var auto := false  # testi: ei Input-lukua
var rng := RandomNumberGenerator.new()

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _view: Control
var _keys: Control
var _heitin: Node3D  # suunta (yaw) nivelen ympäri
var _parts := {}  # osien solmut (pystytys näyttää vuorotellen)
var _tube: Node3D
var _round_mesh: Mesh
var _people := {}  # rooli -> hahmo
var _earmuffs := {}  # rooli -> kuulosuojaimet
var _held: Node3D  # kranaatti lataajan käsissä
var _flying: Array = []  # [solmu, alku, loppu, t, kesto, s, r]
var _puffs: Array = []  # [solmu, materiaali, ikä, kesto, kasvu, nousu, alkukoko]
var _flash: OmniLight3D
var _flash_t := 0.0
var _shake := 0.0
var _t := 0.0
var _seq: Array = []  # [aika, Callable]
var _bubbles: Array = []  # [rooli, teksti, aika]
var _note := ""  # kerrontalaatikko
var _note_t := 0.0
var phase := "varustus"
var _line := 0
var _sel := 0  # valikon rivi (rooli / komento)
var _done := false
var _cam_mode := "wide"
var _cam_eye := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 50.0
var _kiikari := false  # kiikarinäkymä ruudulla
var _kiikari_hold := false
var _wear_muffs := false  # pelaajan kuulosuojaimet päässä
var _rike := ""
var _uniform := false  # pelaajan hahmo maastopuvussa

# Heittimen tila: putken suunta ja korotus, kallistus (sivulibelli, piiruvastine) ja korotuslibellin vertailuarvo.
var tube_s := BASE_S
var tube_e := 1100.0
var tilt := 6.0
var sight_e := 1100.0  # suuntaimeen asetettu korotus (korotuslibelli keskellä, kun putki on tässä)
var _crank_a := Vector2.ZERO  # käsipyörien kulmat (suunta, korotus)

# Maali ja komento.
var target_i := 0
var val_s := BASE_S  # johtajan valikon luvut
var val_e := 1100.0
var ordered_s := BASE_S
var ordered_e := 1100.0
var heard_s := BASE_S  # NPC-suuntaajan toistama (voi olla väärin)
var _cmd: Array = []  # annetut luokat tässä komennossa
var _cmd_new := true  # maalin ensimmäinen (alku)komento
var _misread := false
var _laying := false
var _lay_t := 0.0
var _lay_from := Vector3.ZERO  # s, e, tilt
var _lay_to := Vector3.ZERO
var _valmis := false  # suuntaaja ilmoitti VALMIS
var _fire_wanted := false
var _hold := false  # KOMENNOSTANI
var _rounds := 1
var _spread := 1.0  # hajonnan kerroin (libelli tai liian aikainen VALMIS)
var _teho := false
var _hit := false  # maali haarukassa
var _shots := 0
var _tt := 0.0  # aika maalilla
var _order_err := 0
var _bad_shots := 0  # väärällä toistolla ammutut
var _impacts: Array = []  # tämän maalin osumat (paikka)
var _last_obs := ""
var _results: Array = []  # per maali: {shots, time, pts}
var _layings: Array = []  # suuntaajan suuntaukset: pisteet
# Suuntaaja-roolin kuuntelu: NPC-johtajan komento-osat jonossa, toisto E:llä.
var _queue: Array = []  # [luokka, teksti]
var _pending: Array = []  # odottaa toistoa
var _pending_t := 0.0
var _npc_bracket := Vector2.ZERO  # NPC-johtajan haarukka: viimeisin etäisyysvirhe
var _flight_cam_t := -1.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if rng.seed == 0:
		rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true  # oma maailma: pelin aurinko, sumu ja maasto eivät näy lavastuksessa
	_vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_view = Control.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_ui)
	add_child(_view)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_build_world()
	_build_heitin()
	_build_people()
	_cam = Camera3D.new()
	_cam.far = 2600.0
	_stage.add_child(_cam)
	_cam.current = true
	_set_cam("wide")
	_line = 0
	_say("valvoja", INTRO[0])


# --- Rakennus --------------------------------------------------------------------------------------------------

## Ampuma-alue: taivas, sumu, aurinko, maasto (tasainen kangas heitinasemalla, rinne 330 m:stä alkaen), mäntykangas
## (ei ampumasektorissa, jotta johtaja näkee rinteeseen), heitinkuoppa hiekkasäkkeineen, ampuma-alueen kyltti, kuorma-auto
## ja maalit. Maan törmäyslaatta (Asento.solids) heitinaseman alla.
func _build_world() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.55, 0.82)
	sm.sky_horizon_color = Color(0.74, 0.8, 0.86)
	sm.ground_horizon_color = Color(0.6, 0.64, 0.6)
	sm.ground_bottom_color = Color(0.25, 0.28, 0.22)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.78, 0.84)
	env.fog_density = 0.00035
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	_stage.add_child(sun)
	_build_ground()
	var floor_body := StaticBody3D.new()  # heitinaseman maa (läpimenotarkistus: jalat ja polvet)
	floor_body.collision_layer = GROUND_LAYER
	floor_body.collision_mask = 0
	floor_body.add_child(B.box_shape(Vector3(30, 1, 30), Vector3(0, -0.5, 0)))
	_stage.add_child(floor_body)
	_build_pit()
	_build_forest()
	_build_targets()
	_build_truck(Vector3(-9.0, 0, 9.0), 0.9)
	# Ampuma-alueen kyltti kahden tolpan varassa heitinaseman vasemmalla puolella, levy kohti asemaa.
	var sign_root := Node3D.new()
	sign_root.position = Vector3(2.6, 0, -1.2)  # oikealla, ampumasektorin ja kiikarin näkölinjan ulkopuolella
	sign_root.rotation.y = -0.2  # levy kohti yleiskameraa (takaa oikealta)
	_stage.add_child(sign_root)
	var plate: Node3D = B.sign_plate(sign_root, "AMPUMA-ALUE\nVAARA! PÄÄSY KIELLETTY", Color(0.78, 0.07, 0.06), Color(0.98, 0.97, 0.94),
		0.34, 64, Color(0.97, 0.96, 0.93))
	plate.position = Vector3(0, 1.35, 0)
	var pw: float = plate.get_meta("width")
	for sx in [-0.5, 0.5]:
		B.mesh(sign_root, B.cyl(0.05, 0.05, 1.7, 8), Vector3(sx * (pw - 0.15), 0.85, -0.04), Color(0.42, 0.32, 0.2))


static func _h(x: float, z: float) -> float:
	var d := -z
	var rise := clampf((d - 330.0) / 640.0, 0.0, 1.0)
	var near := smoothstep(30.0, 90.0, Vector2(x, z).length())
	return rise * rise * 40.0 + (sin(x * 0.011 + 1.0) * 2.0 * rise + sin(x * 0.07 + z * 0.05) * 0.35) * near


## Kantama (m) korotuksesta (piirua), pelin oma kaava panokselle 2: suurempi korotus = lyhyempi.
static func range_of(e: float) -> float:
	return 2200.0 - 1.5 * e


static func e_for(r: float) -> float:
	return (2200.0 - r) / 1.5


static func _dir(s: float) -> Vector3:
	var a := (s - BASE_S) * MIL
	return Vector3(sin(a), 0, -cos(a))


static func ground_at(s: float, r: float) -> Vector3:
	var p := _dir(s) * r
	p.y = _h(p.x, p.z)
	return p


static func _axis(v: float, n: int, near: float, far: float) -> float:
	var t := float(v) / n
	return signf(t) * (absf(t) * near + pow(absf(t), 3.0) * far)


func _build_ground() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 64
	var xs: Array[float] = []
	var zs: Array[float] = []
	for i in range(-n, n + 1):
		xs.append(_axis(i, n, 130.0, 1300.0))
		zs.append(_axis(i, n, 130.0, 1500.0) if i < 0 else _axis(i, n, 120.0, 400.0))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	for zi in zs.size() - 1:
		for xi in xs.size() - 1:
			var q := [Vector2(xs[xi], zs[zi]), Vector2(xs[xi + 1], zs[zi]), Vector2(xs[xi + 1], zs[zi + 1]), Vector2(xs[xi], zs[zi + 1])]
			for k in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = q[k]
				var y := _h(p.x, p.y)
				var nx := _h(p.x + 1.0, p.y) - _h(p.x - 1.0, p.y)
				var nz := _h(p.x, p.y + 1.0) - _h(p.x, p.y - 1.0)
				st.set_normal(Vector3(-nx, 2.0, -nz).normalized())
				var g := noise.get_noise_2d(p.x, p.y) * 0.5 + 0.5
				var heath := clampf((-p.y - 300.0) / 300.0, 0.0, 1.0)
				var col := Color(0.36, 0.44, 0.2).lerp(Color(0.48, 0.47, 0.25), g)
				col = col.lerp(Color(0.42, 0.36, 0.24).lerp(Color(0.3, 0.38, 0.18), g), heath * 0.7)  # kanerva ja varvikko rinteessä
				var dpit := p.length()
				col = col.lerp(Color(0.58, 0.5, 0.36), clampf((6.0 - dpit) / 3.0, 0.0, 1.0))  # tallattu hiekka kuopassa
				st.set_color(col)
				st.add_vertex(Vector3(p.x, y, p.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	mi.material_override = m
	mi.set_meta("draped", true)  # maasto: Asento.solids tarkistaa maan törmäyslaatalla
	_stage.add_child(mi)


## Heitinkuoppa: matala hiekkapohja ja kaksi kerrosta hiekkasäkkejä renkaana (takana kulkuaukko), ammuslaatikot.
func _build_pit() -> void:
	var sack := B.capsule(0.16, 0.62)
	for layer_i in 2:
		var n := 30
		for i in n:
			var a := TAU * (i + 0.5 * layer_i) / n
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.34:
				continue  # aukko takana (+Z)
			var r := 3.1
			var p := Vector3(cos(a) * r, 0.15 + layer_i * 0.27, sin(a) * r)
			var mi := B.mesh(_stage, sack, p, Color(0.62, 0.55, 0.38).darkened(0.08 * (i % 3)))
			mi.rotation = Vector3(0, -a, PI / 2.0)
			mi.scale = Vector3(1.0, 1.0, 0.75)
	# Ammuslaatikot ammusmiehen vieressä (oliivinvihreät puulaatikot, kahvat ja valkoinen merkintä).
	for i in 3:
		var bx := Node3D.new()
		bx.position = Vector3(1.75 + (i % 2) * 0.05, 0.13 + (i / 2) * 0.26, 0.35 + (i % 2) * 0.5)
		bx.rotation.y = 0.1 * i
		_stage.add_child(bx)
		B.mesh(bx, B.boxm(Vector3(0.36, 0.26, 0.46)), Vector3.ZERO, OLIVE)
		B.mesh(bx, B.boxm(Vector3(0.37, 0.03, 0.47)), Vector3(0, 0.12, 0), OLIVE.darkened(0.25))
		B.mesh(bx, B.boxm(Vector3(0.2, 0.06, 0.005)), Vector3(0, 0.02, 0.233), Color(0.9, 0.88, 0.8))
		for sx in [-1.0, 1.0]:
			B.mesh(bx, B.boxm(Vector3(0.012, 0.03, 0.12)), Vector3(sx * 0.186, 0.05, 0), Color(0.15, 0.15, 0.14))


## Mäntykangas: rungot ja latvukset MultiMeshinä (halpa). Ampumasektori (±22°) ja heitinasema jäävät avoimiksi.
func _build_forest() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 9171
	var tries := 0
	while trunks.size() < 900 and tries < 8000:
		tries += 1
		var a := r.randf() * TAU
		var d := lerpf(14.0, 1100.0, pow(r.randf(), 1.6))
		var p := Vector3(sin(a) * d, 0, -cos(a) * d)
		var ang := absf(wrapf(a, -PI, PI))
		if ang < 0.42 and d > 10.0:
			continue  # ampumasektori ja avoin rinne
		if p.distance_to(Vector3(-9, 0, 9)) < 6.0:
			continue  # kuorma-auto
		p.y = _h(p.x, p.z)
		var h := r.randf_range(13.0, 19.0)
		trunks.append(Transform3D(Basis().scaled(Vector3(1.0, h, 1.0) * r.randf_range(0.8, 1.1)), p + Vector3(0, h * 0.5, 0)))
		for k in 2:
			var cw := r.randf_range(2.6, 3.6) * (1.0 - 0.25 * k)
			var basis := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(cw, cw * 0.62, cw * r.randf_range(0.8, 1.0)))
			crowns.append(Transform3D(basis, p + Vector3(r.randf_range(-0.6, 0.6), h - 1.2 + k * 1.4, r.randf_range(-0.6, 0.6))))
	var trunk_mesh := B.cyl(0.11, 0.17, 1.0, 7)
	var crown_mesh := B.sphere(1.0, 10)
	for pair in [[trunk_mesh, trunks, Color(0.36, 0.25, 0.18)], [crown_mesh, crowns, Color(0.17, 0.27, 0.13)]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		var list: Array[Transform3D] = pair[1]
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, list[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = B.mat(pair[2])
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stage.add_child(mmi)


## Maalit rinteessä: romuauto (ruosteinen kori, ei pyöriä), tynnyriryhmä ja pressutaulu renkaineen kohti asemaa.
func _build_targets() -> void:
	for t: Dictionary in TARGETS:
		var root := Node3D.new()
		root.position = ground_at(t.s, t.r)
		root.rotation.y = atan2(root.position.x, root.position.z)  # +Z kohti heitintä
		_stage.add_child(root)
		match String(t.id):
			"romuauto":
				var rust := Color(0.45, 0.22, 0.12)
				B.mesh(root, B.boxm(Vector3(1.7, 0.7, 4.3)), Vector3(0, 0.55, 0), rust, Vector3(0, 55, 4))
				B.mesh(root, B.boxm(Vector3(1.5, 0.55, 2.1)), Vector3(0.05, 1.15, -0.2), Color(0.6, 0.18, 0.14), Vector3(0, 55, 4))
				B.mesh(root, B.boxm(Vector3(1.52, 0.35, 1.9)), Vector3(0.05, 1.18, -0.2), Color(0.12, 0.14, 0.16), Vector3(0, 55, 4))
				for k in 2:
					B.mesh(root, B.cyl(0.33, 0.33, 0.22, 12), Vector3(2.4 + k * 0.5, 0.11 + k * 0.22, 1.0), Color(0.06, 0.06, 0.06))
			"tynnyrit":
				var cols := [Color(0.12, 0.3, 0.6), Color(0.62, 0.12, 0.08), Color(0.45, 0.28, 0.14), Color(0.12, 0.3, 0.6), Color(0.8, 0.6, 0.1)]
				var at := [Vector3(-1.0, 0, 0), Vector3(-0.35, 0, 0.3), Vector3(0.3, 0, -0.2), Vector3(1.0, 0, 0.2), Vector3(0.2, 0, 1.0)]
				for i in 5:
					var mi := B.mesh(root, B.cyl(0.3, 0.3, 0.9, 14), at[i] + Vector3(0, 0.45, 0), cols[i])
					if i == 4:
						mi.rotation = Vector3(PI / 2.0, 0.6, 0)
						mi.position.y = 0.3
			"taulu":
				for sx in [-1.7, 1.7]:
					B.mesh(root, B.boxm(Vector3(0.14, 2.6, 0.14)), Vector3(sx, 1.3, 0), Color(0.45, 0.33, 0.2))
				B.mesh(root, B.boxm(Vector3(3.6, 2.3, 0.05)), Vector3(0, 1.5, 0), Color(0.92, 0.92, 0.88))
				for k in 3:
					var ring := B.mesh(root, B.cyl(0.95 - k * 0.32, 0.95 - k * 0.32, 0.02, 24), Vector3(0, 1.5, 0.03 + k * 0.01),
						Color(0.08, 0.08, 0.08) if k % 2 == 0 else Color(0.92, 0.92, 0.88))
					ring.rotation.x = PI / 2.0


## Sisu-tyyppinen maastokuorma-auto taustalla: ohjaamo, lavan pressukuomu ja pyörät.
func _build_truck(at: Vector3, yaw: float) -> void:
	var t := Node3D.new()
	t.position = at
	t.rotation.y = yaw
	_stage.add_child(t)
	var green := Color(0.24, 0.29, 0.18)
	B.mesh(t, B.boxm(Vector3(2.4, 0.35, 7.0)), Vector3(0, 0.95, 0), Color(0.12, 0.12, 0.1))
	B.mesh(t, B.boxm(Vector3(2.4, 1.6, 1.9)), Vector3(0, 1.95, -2.4), green)
	B.mesh(t, B.boxm(Vector3(2.2, 0.6, 0.05)), Vector3(0, 2.3, -3.36), Color(0.3, 0.38, 0.45))
	B.mesh(t, B.boxm(Vector3(2.45, 2.0, 4.6)), Vector3(0, 2.15, 1.05), Color(0.3, 0.33, 0.22))
	for z in [-2.4, 0.4, 2.0]:
		for sx in [-1.15, 1.15]:
			var w := B.mesh(t, B.cyl(0.55, 0.55, 0.4, 16), Vector3(sx, 0.55, z), Color(0.07, 0.07, 0.07))
			w.rotation.z = PI / 2.0


## 81 KRH 71 -tyyppinen heitin umpinaisista paloista. Suunta = _heitin.rotation.y (nivelen ympäri), korotus = putken kulma.
## Putken, kauluksen, tuen ja ruuvien paikat lasketaan yhdestä vektorista (_tube_dir) _apply_heitin:ssä.
func _build_heitin() -> void:
	_heitin = Node3D.new()
	_stage.add_child(_heitin)
	# Vastin: pyöreä teräslevy, keskellä kuulakuppi ja jäykisteripat, reuna maan tasossa.
	var base := Node3D.new()
	_heitin.add_child(base)
	B.mesh(base, B.cyl(0.3, 0.32, 0.04, 28), Vector3(0, 0.02, 0), STEEL)
	B.mesh(base, B.cyl(0.25, 0.27, 0.012, 28), Vector3(0, 0.046, 0), STEEL.lightened(0.12))
	for i in 6:
		var rib := B.mesh(base, B.boxm(Vector3(0.03, 0.03, 0.26)), Vector3(0, 0.05, 0), STEEL.darkened(0.15))
		rib.rotation.y = i * PI / 3.0
		rib.position = Vector3(sin(i * PI / 3.0), 0, cos(i * PI / 3.0)) * 0.14 + Vector3(0, 0.05, 0)
	B.mesh(base, B.cyl(0.07, 0.085, 0.05, 16), Vector3(0, 0.06, 0), STEEL.darkened(0.25))
	_parts["vastin"] = base
	# Putki: oma solmu nivelessä, paikallinen +Y putken suuntaan. Peräkappale, sileä putki ja suun vahvike.
	_tube = Node3D.new()
	_tube.position = PIVOT
	_heitin.add_child(_tube)
	B.mesh(_tube, B.sphere(0.06, 14), Vector3.ZERO, STEEL.darkened(0.2))
	B.mesh(_tube, B.cyl(TUBE_R + 0.006, 0.058, 0.13, 18), Vector3(0, 0.07, 0), STEEL.darkened(0.1))
	B.mesh(_tube, B.cyl(TUBE_R, TUBE_R, TUBE_L - 0.12, 20), Vector3(0, 0.12 + (TUBE_L - 0.12) * 0.5, 0), OLIVE.darkened(0.15))
	B.mesh(_tube, B.cyl(TUBE_R + 0.008, TUBE_R + 0.008, 0.06, 20), Vector3(0, TUBE_L - 0.03, 0), OLIVE.darkened(0.3))
	B.mesh(_tube, B.cyl(0.041, 0.041, 0.004, 16), Vector3(0, TUBE_L + 0.001, 0), Color(0.03, 0.03, 0.03))  # suun aukko
	B.mesh(_tube, B.boxm(Vector3(0.16, 0.03, 0.025)), Vector3(0, 0.55, TUBE_R + 0.01), Color(0.9, 0.88, 0.75))  # valkoinen suuntausviiva
	_parts["putki"] = _tube
	# Tuki: kaulus, poikittainen suuntakoneisto, korotuskoneiston putki ja kaksi jalkaa. Rakennetaan _apply_heitin:ssä.
	var tuki := Node3D.new()
	_heitin.add_child(tuki)
	_parts["tuki"] = tuki
	var suuntain := Node3D.new()
	_heitin.add_child(suuntain)
	_parts["suuntain"] = suuntain
	_round_mesh = _make_round_mesh()
	# Kollimaattori kiintopisteenä: lyhyt seiväs ja pieni optiikka heittimen vasemmalla edessä, kohti suuntainta.
	var col := Node3D.new()
	col.position = Vector3(-1.8, 0, -2.2)
	col.rotation.y = atan2(-1.8 - (-0.25), -2.2 - (-0.3))
	_stage.add_child(col)
	B.mesh(col, B.cyl(0.02, 0.025, 0.9, 8), Vector3(0, 0.45, 0), Color(0.15, 0.15, 0.14))
	B.mesh(col, B.boxm(Vector3(0.1, 0.1, 0.16)), Vector3(0, 0.95, 0), OLIVE.darkened(0.2))
	B.mesh(col, B.cyl(0.035, 0.035, 0.02, 12), Vector3(0, 0.95, 0.085), Color(0.45, 0.85, 0.5), Vector3(90, 0, 0))
	_parts["kollimaattori"] = col
	_apply_heitin()


func _tube_dir() -> Vector3:
	var th := tube_e * MIL
	return Vector3(0, sin(th), -cos(th))


## Heittimen osat yhdestä suuntavektorista: putki, kaulus, suuntakoneisto (vaaka), korotuskoneisto (kauluksesta jalkojen
## niveleen), jalat ja ruuvien käsipyörät. Suuntain libelleineen suuntakoneiston vasemmassa päässä.
var _built_key := ""


func _apply_heitin() -> void:
	var key := "%.2f/%.2f/%.2f/%.2f/%.2f/%.2f" % [tube_s, tube_e, tilt, sight_e, _crank_a.x, _crank_a.y]
	if key == _built_key:
		return
	_built_key = key
	_heitin.rotation.y = -(tube_s - BASE_S) * MIL
	var d := _tube_dir()
	_tube.basis = Basis(Vector3.RIGHT, atan2(d.z, d.y))  # paikallinen +Y putken suuntaan d
	var tuki: Node3D = _parts["tuki"]
	for c in tuki.get_children():
		c.free()
	var collar := PIVOT + d * COLLAR_AT
	var trav := collar + Vector3(0, -0.075, 0.0)
	# Kaulus ja iskunvaimentimet (kaksi lyhyttä sylinteriä kauluksen alla).
	var cm := B.mesh(tuki, B.cyl(TUBE_R + 0.022, TUBE_R + 0.022, 0.07, 18), collar, STEEL)
	cm.basis = _tube.basis
	for sx in [-0.06, 0.06]:
		B.tube(tuki, collar + Vector3(sx, -0.02, 0), trav + Vector3(sx, 0, 0), 0.016, STEEL.darkened(0.1))
	# Suuntakoneisto: vaakaputki X:n suuntaan, vasemmassa päässä suuntaruuvin käsipyörä (akseli X).
	var tm := B.mesh(tuki, B.cyl(0.024, 0.024, 0.42, 12), trav, STEEL.darkened(0.05))
	tm.rotation.z = PI / 2.0
	var wheel_c := trav + Vector3(-0.25, 0, 0)
	_crank(tuki, wheel_c, _crank_a.x, "suuntaruuvi")
	# Korotuskoneisto: putki suuntakoneistosta jalkojen niveleen, korotusruuvin käsipyörä sen vasemmalla kyljellä.
	B.tube(tuki, trav, HUB, 0.03, OLIVE.darkened(0.25))
	var e_c := HUB.lerp(trav, 0.55) + Vector3(-0.13, 0, 0)
	B.tube(tuki, HUB.lerp(trav, 0.55), e_c, 0.012, STEEL)
	_crank(tuki, e_c, _crank_a.y, "korotusruuvi")
	# Jalat: nivelestä maahan, jalkalevyt ja jalkojen välinen ketju.
	for f: Vector3 in FEET:
		B.tube(tuki, HUB, f + Vector3(0, 0.03, 0), 0.02, OLIVE.darkened(0.2))
		B.mesh(tuki, B.cyl(0.05, 0.05, 0.02, 10), f + Vector3(0, 0.01, 0), STEEL)
	var chain_y := lerpf(HUB.y, 0.03, 0.55)
	B.tube(tuki, FEET[0].lerp(HUB, 0.45) + Vector3(0, 0, 0), FEET[1].lerp(HUB, 0.45), 0.006, Color(0.3, 0.3, 0.3))
	tuki.set_meta("chain_y", chain_y)
	# Suuntain: runko, okulaari taaksepäin, asteikkorumpu ja kaksi libelliä (korotus Z:n suuntaan, sivu X:n suuntaan).
	var sn: Node3D = _parts["suuntain"]
	for c in sn.get_children():
		c.free()
	var sc := trav + Vector3(-0.17, 0.12, 0.02)
	B.tube(sn, trav + Vector3(-0.17, 0, 0), sc + Vector3(0, -0.05, 0), 0.012, STEEL)
	B.mesh(sn, B.boxm(Vector3(0.08, 0.1, 0.12)), sc, OLIVE.darkened(0.35))
	var ok := B.mesh(sn, B.cyl(0.022, 0.026, 0.1, 12), sc + Vector3(-0.02, 0.025, 0.1), Color(0.08, 0.08, 0.08))
	ok.rotation.x = PI / 2.0
	var drum := B.mesh(sn, B.cyl(0.04, 0.04, 0.035, 18), sc + Vector3(-0.058, -0.01, 0), Color(0.75, 0.72, 0.62))
	drum.rotation.z = PI / 2.0
	_vial(sn, sc + Vector3(0, 0.063, -0.01), Vector3(0, 0, 1), clampf((tube_e - sight_e) / 12.0, -1.0, 1.0))
	_vial(sn, sc + Vector3(0.0, 0.02, -0.075), Vector3(1, 0, 0), clampf(tilt / 8.0, -1.0, 1.0))


## Käsipyörä: kiekko (akseli X), puolat ja kahva kehällä kulmassa a. Kahvan paikka talteen metaan (kädet).
func _crank(parent: Node3D, c: Vector3, a: float, id: String) -> void:
	var w := B.mesh(parent, B.cyl(CRANK_R, CRANK_R, 0.016, 20), c, Color(0.12, 0.12, 0.11))
	w.rotation.z = PI / 2.0
	var hub := B.mesh(parent, B.cyl(0.016, 0.016, 0.03, 10), c + Vector3(-0.012, 0, 0), STEEL.lightened(0.2))
	hub.rotation.z = PI / 2.0
	var k := c + Vector3(-0.03, cos(a) * CRANK_R * 0.75, sin(a) * CRANK_R * 0.75)
	var knob := B.mesh(parent, B.cyl(0.011, 0.011, 0.045, 10), k, Color(0.55, 0.12, 0.08))
	knob.rotation.z = PI / 2.0
	_heitin.set_meta(id, c)  # kiekon keskipiste (heittimen avaruus): kämmen kiekon ulkopintaa vasten


## Libelli: lasiputki, jossa kupla siirtyy arvon (-1..1) mukaan; keskellä vihreä merkki.
func _vial(parent: Node3D, c: Vector3, axis: Vector3, v: float) -> void:
	var g := B.mesh(parent, B.cyl(0.012, 0.012, 0.07, 10), c, Color(0.75, 0.85, 0.55))
	g.basis = Basis(Vector3.RIGHT, PI / 2.0) if axis.z != 0.0 else Basis(Vector3.BACK, PI / 2.0)
	B.mesh(parent, B.sphere(0.009, 8), c + axis * v * 0.028 + Vector3(0, 0.004, 0), Color(0.95, 0.98, 0.9) if absf(v) > 0.15 else Color(0.3, 1.0, 0.35))


## Harjoituskranaatti umpinaisena pyörähdyskappaleena (akseli +Y, pyrstö alas): sytytin kärjessä, pisaramainen
## sininen runko, pyrstöputki ja lisäpanosrenkaat. Siivekkeet erillisinä levyinä (_round).
func _make_round_mesh() -> Mesh:
	var prof := [[0.0, 0.0], [0.012, 0.0], [0.014, 0.02], [0.016, 0.16], [0.03, 0.17], [0.03, 0.2], [0.016, 0.205], [0.032, 0.215],
		[0.041, 0.26], [0.0405, 0.31], [0.034, 0.35], [0.022, 0.38], [0.02, 0.385], [0.016, 0.41], [0.005, 0.43], [0.0, 0.432]]
	var cols := {0: Color(0.3, 0.3, 0.28), 3: Color(0.78, 0.72, 0.5), 7: Color(0.18, 0.36, 0.68), 12: Color(0.75, 0.62, 0.3)}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	var col := Color(0.3, 0.3, 0.28)
	for i in prof.size() - 1:
		if cols.has(i):
			col = cols[i]
		var a: Array = prof[i]
		var b: Array = prof[i + 1]
		for k in seg:
			var t0 := TAU * k / seg
			var t1 := TAU * (k + 1) / seg
			var p := [Vector3(cos(t0) * a[0], a[1], sin(t0) * a[0]), Vector3(cos(t1) * a[0], a[1], sin(t1) * a[0]),
				Vector3(cos(t1) * b[0], b[1], sin(t1) * b[0]), Vector3(cos(t0) * b[0], b[1], sin(t0) * b[0])]
			var nrm := Vector3(cos((t0 + t1) * 0.5), -(b[0] - a[0]) / maxf(0.001, b[1] - a[1]) * 0.3, sin((t0 + t1) * 0.5)).normalized()
			if a[0] == 0.0 and b[0] == 0.0:
				continue
			for idx in [0, 2, 1, 0, 3, 2]:
				st.set_color(col)
				st.set_normal(nrm)
				st.add_vertex(p[idx])
	return st.commit()


func _round() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _round_mesh
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.5
	m.metallic = 0.3
	mi.material_override = m
	n.add_child(mi)
	for i in 6:  # pyrstösiivekkeet
		var f := B.mesh(n, B.boxm(Vector3(0.004, 0.06, 0.03)), Vector3.ZERO, Color(0.35, 0.35, 0.32))
		f.rotation.y = i * TAU / 6.0
		f.position = Vector3(sin(i * TAU / 6.0), 0, cos(i * TAU / 6.0)) * 0.026 + Vector3(0, 0.04, 0)
	# Valkoinen merkintärengas runkoon (harjoitus).
	var band := B.mesh(n, B.cyl(0.0412, 0.0412, 0.012, 18), Vector3(0, 0.285, 0), Color(0.95, 0.95, 0.92))
	band.set_meta("round_band", true)
	return n


# --- Hahmot ----------------------------------------------------------------------------------------------------

func _look(r: String, uniform := true) -> Dictionary:
	var me := r == role or r == "pelaaja"
	if me and not uniform:
		return Looks.player()  # oma asu ennen varusvarastoa
	var base: Dictionary = RESERVISTS.get(r, RESERVISTS.suuntaaja).duplicate()
	if me:
		base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
			"sag": 1.0, "beard": true}
	base.merge({"model": "male", "shirt": M91[1], "pants": M91[1], "shoes": Color(0.06, 0.05, 0.05), "shoe": "saapas",
		"mpfb_shirt": "long", "mpfb_pants": "long"}, true)
	return base


func _build_people() -> void:
	for r: String in ["suuntaaja", "lataaja", "ammusmies", "johtaja", "valvoja", "pelaaja"]:
		_spawn(r)


func _spawn(r: String) -> void:
	if _people.has(r):
		_people[r].queue_free()
	var mine := r == role or r == "pelaaja"
	var ch: Node3D = Looks.make(_stage, _look(r, _uniform or not mine))
	ch.name = r
	ch.set_meta("rooli", r)
	for lr in ["_l", "_r"]:
		hand_goal.erase(r + lr)
	var sp: Array = SPOTS[r]
	ch.position = sp[0]
	ch.rotation.y = sp[1]
	_people[r] = ch
	if not mine or _uniform:
		_dress(ch, r)
	ch.play.call_deferred(_idle_anim(r), 0.0)


func _idle_anim(r: String) -> String:
	match r:
		"suuntaaja", "lataaja", "ammusmies":
			return "Crouch_Idle"
	return "Idle"


## Maastopuku M91-kuvioon (paita ja housut omalla varjostimella), kypärä ja kuulosuojaimet.
func _dress(ch: Node3D, r: String) -> void:
	var m := ShaderMaterial.new()
	m.shader = _camo_shader()
	for nm: String in ["Shirt_long", "Pants_long"]:
		var sk: Skeleton3D = ch.skeleton
		for mi in sk.get_children():
			if mi is MeshInstance3D and String(mi.name).trim_prefix("Human_") == nm:
				(mi as MeshInstance3D).material_override = m
	var helmet := Node3D.new()
	var shell := B.mesh(helmet, B.sphere(0.135, 18), Vector3.ZERO, OLIVE)
	shell.scale = Vector3(1.0, 0.78, 1.1)
	var rim := B.mesh(helmet, B.cyl(0.152, 0.152, 0.012, 22), Vector3(0, -0.035, 0.004), OLIVE.darkened(0.2))
	rim.scale = Vector3(1.0, 1.0, 1.1)
	ch.attach("Head", helmet, Vector3(0, 0.155, 0.0))
	var muffs := Node3D.new()
	for sx in [-1.0, 1.0]:
		var cup := B.mesh(muffs, B.cyl(0.045, 0.045, 0.04, 14), Vector3(sx * 0.093, 0, 0), Color(0.86, 0.78, 0.12))
		cup.rotation.z = PI / 2.0
		var pad := B.mesh(muffs, B.cyl(0.04, 0.04, 0.012, 14), Vector3(sx * 0.071, 0, 0), Color(0.06, 0.06, 0.06))
		pad.rotation.z = PI / 2.0
	ch.attach("Head", muffs, Vector3(0, 0.075, 0.01))
	_earmuffs[r] = muffs
	if r == role or r == "pelaaja":
		muffs.visible = _wear_muffs


static var _camo: Shader


## M91-tyylinen maastokuvio (kurkkusalaatti): vaalea- ja tummanvihreät ja ruskeat läiskät ja pienet mustat täplät,
## arvokohinasta UV-koordinaateissa (kuvio pysyy kankaassa, kun hahmo liikkuu).
static func _camo_shader() -> Shader:
	if _camo != null:
		return _camo
	_camo = Shader.new()
	_camo.code = """
shader_type spatial;
uniform vec3 c0 : source_color = vec3(%s);
uniform vec3 c1 : source_color = vec3(%s);
uniform vec3 c2 : source_color = vec3(%s);
uniform vec3 c3 : source_color = vec3(%s);
uniform vec3 c4 : source_color = vec3(%s);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.6 + vn(p * 2.3 + 7.1) * 0.3 + vn(p * 5.1 + 3.3) * 0.1; }
void fragment() {
	vec2 p = UV * vec2(26.0, 26.0);
	vec3 c = c0;
	if (fbm(p + 11.0) > 0.52) { c = c1; }
	if (fbm(p * 1.3 + 41.0) > 0.6) { c = c2; }
	if (fbm(p * 1.1 + 77.0) > 0.64) { c = c3; }
	if (vn(p * 4.0 + 5.0) > 0.86) { c = c4; }
	ALBEDO = c * (0.94 + 0.06 * vn(UV * 600.0));
	ROUGHNESS = 0.9;
	SPECULAR = 0.25;
}
""" % [_v3(M91[0]), _v3(M91[1]), _v3(M91[2]), _v3(M91[3]), _v3(M91[4])]
	return _camo


static func _v3(c: Color) -> String:
	return "%.3f, %.3f, %.3f" % [c.r, c.g, c.b]


## Kädet joka ruutu: suuntaajan kämmenet käsipyörien ulkopinnalla (kämmen kohti heitintä, sormet kyynärvarren jatkeena),
## lataajan kämmenet kranaatin kyljillä (kyljet hahmon oikealla ja vasemmalla) ja johtajan kämmenet kiikarin kyljillä silmien
## edessä. Tavoitteet talteen (hand_goal: ranteen paikka ja sormien suunta maailmassa) testin rakomittausta varten.
var hand_goal := {}


## Kämmen pintaa vasten: contact = kämmenen keskikohta pinnalla, into = kämmenestä pintaan. Sormet kyynärvarren jatkeena:
## suunta otetaan hahmon nykyisestä kyynärvarresta (kyynärpää -> ranne) pinnan tasoon projisoituna, joten ranne pysyy
## suorana (IK hakee asennon muutamassa ruudussa). fallback = alkuarvaus sormille.
func _hand(ch: Node3D, lr: String, contact: Vector3, into: Vector3, pole_side: float, fallback: Vector3, gap := PALM_GAP) -> void:
	var inv := ch.global_basis.inverse()
	var f := ch.to_global(ch.bone_position("hand" + lr)) - ch.to_global(ch.bone_position("lowerarm" + lr))
	var key := String(ch.get_meta("rooli", ch.name)) + lr
	if f.length() < 0.02 or not hand_goal.has(key):
		f = fallback - into * fallback.dot(into)
	f = f.normalized()
	# Kämmenen normaali kohtisuoraan kyynärvarteen nähden (ranne suora); kämmen kallistuu pinnalla sen verran.
	var n := into - f * into.dot(f)
	into = n.normalized() if n.length() > 0.3 else into
	var wrist := contact - f * PALM_FWD - into * gap
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ch.to_local(wrist),
		ch.bone_position("upperarm" + lr) + Vector3(pole_side * 0.45, -0.45, 0.1))
	ch.set_ik_orient("arm" + lr, Pose.palm_on(inv * f, inv * into, lr == "_l"), 1.0)
	ch.set_open_hand(lr, 1.0)
	hand_goal[key] = [wrist, f]


func _pose_hands() -> void:
	var sj: Node3D = _people.get("suuntaaja")
	if sj != null and sj.skeleton != null:
		var face := _heitin.global_basis * Vector3(-1, 0, 0)  # kiekkojen ulkopinta (heittimestä vasemmalle, suuntaajaa kohti)
		for pair in [["_l", "suuntaruuvi"], ["_r", "korotusruuvi"]]:
			var lr: String = pair[0]
			var c: Vector3 = _heitin.get_meta(pair[1], Vector3.ZERO)
			var cw := _heitin.to_global(c) + face * 0.008  # kiekon pinta
			_hand(sj, lr, cw, -face, 1.0 if lr == "_r" else -1.0, Vector3.UP)
	var lt: Node3D = _people.get("lataaja")
	if lt != null and _held != null and is_instance_valid(_held):
		var axis := _held.global_basis.y.normalized()
		var mid := _held.global_position + axis * 0.27
		var fwd := -lt.global_basis.z  # lataajan eteenpäin
		fwd = (fwd - axis * fwd.dot(axis)).normalized()
		var right := axis.cross(fwd).normalized()
		if right.dot(lt.global_basis.x) < 0.0:
			right = -right
		for lr in ["_r", "_l"]:
			var out: Vector3 = right if lr == "_r" else -right  # kranaatin keskeltä tämän käden puolelle
			_hand(lt, lr, mid + out * 0.041, -out, 1.0 if lr == "_r" else -1.0, fwd, PALM_GAP + 0.027)  # kaareva kylki: sormet eivät uppoa
	var jo: Node3D = _people.get("johtaja")
	if jo != null and jo.has_meta("kiikari"):
		var bino: Node3D = jo.get_meta("kiikari")
		var at: Vector3 = jo.bone_position("Head") + BINO_AT
		bino.position = at
		for lr in ["_r", "_l"]:
			var sd := 1.0 if lr == "_r" else -1.0
			var out := jo.global_basis.x * sd
			_hand(jo, lr, jo.to_global(at) + out * 0.064, -out, sd, Vector3.UP)


## Kämmenen keskikohta ranteen edessä ja kämmenen pinta luun yläpuolella (avoin käsi kosketuksessa).
const PALM_FWD := 0.06
const PALM_GAP := 0.024
const BINO_AT := Vector3(0, 0.045, -0.15)  # kiikarin keskikohta pääluusta (silmien edessä)


func _give_binoculars() -> void:
	var jo: Node3D = _people.get("johtaja")
	if jo == null or jo.has_meta("kiikari"):
		return
	var bino := Node3D.new()
	for sx in [-0.035, 0.035]:
		var tube := B.mesh(bino, B.cyl(0.024, 0.028, 0.12, 12), Vector3(sx, 0, 0), Color(0.1, 0.1, 0.09))
		tube.rotation.x = PI / 2.0
		var lens := B.mesh(bino, B.cyl(0.02, 0.02, 0.004, 12), Vector3(sx, 0, -0.061), Color(0.35, 0.5, 0.55))
		lens.rotation.x = PI / 2.0
	B.mesh(bino, B.boxm(Vector3(0.05, 0.03, 0.05)), Vector3(0, 0.005, 0.01), Color(0.14, 0.14, 0.12))
	jo.add_child(bino)
	jo.set_meta("kiikari", bino)


# --- Kulku ---------------------------------------------------------------------------------------------------

const INTRO := [
	"Tervetuloa kertaukseen! Kertaus on kuin luokkakokous, mutta kypärä päässä.",
	"Varusvarastosta: M91-maastopuku, kypärä ja kuulosuojaimet. Takasin ne tuuaan, ei oo lahja.",
	"Suojaimet päähän ennen ku mikään paukkuu. Ilman niitä ei ammuta, ei edes Kainuussa.",
]


func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 2.2)
	_note_t -= delta
	for i in range(_bubbles.size() - 1, -1, -1):
		_bubbles[i][2] -= delta
		if _bubbles[i][2] <= 0.0:
			_bubbles.remove_at(i)
	var qi := 0
	while qi < _seq.size():
		_seq[qi][0] -= delta
		if _seq[qi][0] <= 0.0:
			var f: Callable = _seq[qi][1]
			_seq.remove_at(qi)
			f.call()
			if _done:
				return
		else:
			qi += 1
	_step_world(delta)
	if not auto and not _done:
		_read_input(delta)
	if _done:
		return
	_apply_heitin()
	_pose_hands()
	_update_cam(delta)
	_update_hint()
	_view.queue_redraw()


func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


func _say(r: String, text: String, t := 3.2) -> void:
	for b in _bubbles:
		if b[0] == r:
			_bubbles.erase(b)
			break
	_bubbles.append([r, text, t])
	if _bubbles.size() > 3:
		_bubbles.remove_at(0)
	var ch: Node3D = _people.get(r)
	if ch != null and r in ["johtaja", "valvoja"] and not ch.has_meta("kiikari"):
		ch.play("Idle_Talking", 0.2)


func _narrate(text: String, t := 4.0) -> void:
	_note = text
	_note_t = t


func _read_input(delta: float) -> void:
	if Input.is_key_pressed(KEY_ESCAPE) or Input.is_action_just_pressed("mount"):
		_finish(true)
		return
	if Input.is_action_just_pressed("bell"):
		toggle_muffs()
	_kiikari_hold = Input.is_action_pressed("jump") and role == "johtaja" and phase in ["kasky", "havainto"]
	match phase:
		"varustus", "pystytys", "havainto_info", "tulos", "rike":
			if Input.is_action_just_pressed("interact"):
				advance()
		"rooli":
			if Input.is_action_just_pressed("forward") or Input.is_action_just_pressed("back"):
				_sel = 1 - _sel
			if Input.is_action_just_pressed("interact"):
				choose(["johtaja", "suuntaaja"][_sel])
		"kasky":
			if role == "johtaja":
				if Input.is_action_just_pressed("forward"):
					_sel = (_sel + PARTS.size() - 1) % PARTS.size()
				if Input.is_action_just_pressed("back"):
					_sel = (_sel + 1) % PARTS.size()
				var step := 1.0 if Input.is_action_pressed("sprint") else 10.0
				var ax := (1.0 if Input.is_action_just_pressed("right") else 0.0) - (1.0 if Input.is_action_just_pressed("left") else 0.0)
				if ax != 0.0:
					if PARTS[_sel][0] == "suunta":
						val_s = clampf(val_s + ax * step, 2500.0, 3500.0)
					elif PARTS[_sel][0] == "korotus":
						val_e = clampf(val_e + ax * step, E_MIN, E_MAX)
				if Input.is_action_just_pressed("interact"):
					give(PARTS[_sel][0])
			elif Input.is_action_just_pressed("interact"):
				repeat()
		"suuntaus":
			if role == "suuntaaja":
				var fine := 0.18 if Input.is_action_pressed("sprint") else 1.0
				var tr := Input.get_axis("left", "right") * 34.0 * fine * delta
				var el := Input.get_axis("back", "forward") * 30.0 * fine * delta
				var cl := ((1.0 if Input.is_action_pressed("kick") else 0.0) - (1.0 if Input.is_action_pressed("punch") else 0.0)) * 7.0 * fine * delta
				turn_screws(tr, el, cl)
				if Input.is_action_just_pressed("interact"):
					report_ready()


func _unhandled_key_input(ev: InputEvent) -> void:
	if auto or _done or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var k: int = (ev as InputEventKey).keycode
	if k >= KEY_0 and k <= KEY_9:
		var n := 9 if k == KEY_0 else k - KEY_1
		if phase == "rooli" and n < 2:
			_sel = n
			choose(["johtaja", "suuntaaja"][n])
		elif phase == "kasky" and role == "johtaja" and n < PARTS.size():
			_sel = n
			give(PARTS[n][0])


## E varustuksessa, pystytyksessä, havainnossa ja lopussa.
func advance() -> void:
	match phase:
		"varustus":
			_line += 1
			if _line == 1:
				_uniform = true
				_spawn_player_uniform()
				Sfx.play("cloth", -2.0)
			if _line < INTRO.size():
				_say("valvoja", INTRO[_line], 6.0)
			else:
				phase = "rooli"
				_sel = 0
				_set_cam("wide")
				_narrate("Valitse rooli: heittimenjohtaja antaa tulikomennot ja katsoo osumat kiikarilla, suuntaaja vääntää heittimen ruuveilla oikeaan suuntaan ja kulmaan.", 99.0)
		"pystytys":
			if _parts_shown >= 5:
				tilt = 0.0
				Sfx.play("rattle", -8.0, 1.4)
				_start_target()
		"havainto_info":
			_begin_command()
		"tulos", "rike":
			_finish(false)


func toggle_muffs() -> void:
	_wear_muffs = not _wear_muffs
	for r in [role, "pelaaja"]:
		if _earmuffs.has(r) and is_instance_valid(_earmuffs[r]):
			_earmuffs[r].visible = _wear_muffs
	Sfx.play("cloth", -6.0, 1.2)


## Varusvarasto: pelaajan hahmo vaihtuu omasta asusta maastopukuun (kypärä, suojaimet kädessä kunnes Q).
func _spawn_player_uniform() -> void:
	_spawn("pelaaja" if role == "" else role)


var _parts_shown := 0


func choose(r: String) -> void:
	if phase != "rooli":
		return
	role = r
	_sel = 0
	if _people.has("pelaaja"):
		_people["pelaaja"].queue_free()  # pelaaja siirtyy roolinsa paikalle
		_people.erase("pelaaja")
		_earmuffs.erase("pelaaja")
	_note_t = 0.0
	_spawn(r)  # pelaajan hahmo maastopuvussa NPC:n paikalle
	_give_binoculars()
	phase = "pystytys"
	_parts_shown = 0
	for k in ["vastin", "putki", "tuki", "suuntain", "kollimaattori"]:
		(_parts[k] as Node3D).visible = false
	for idx in 5:
		_after(0.5 + idx * 0.7, func() -> void:
			var key: String = ["vastin", "putki", "tuki", "suuntain", "kollimaattori"][idx]
			(_parts[key] as Node3D).visible = true
			_parts_shown = idx + 1
			Sfx.play("rattle", -6.0, 0.9 + idx * 0.1)
			if idx == 4:
				_narrate("Heitin pystyssä: vastin maahan, putki ja tuki kiinni, suuntain paikalleen ja kollimaattori kiintopisteeksi. Tasaa libellit.", 99.0))
	_say("valvoja", "Heitin pystyyn, pojat. %s: %s." % [_role_name(r), "sää johdat, muut tottelee" if r == "johtaja" else "sää suuntaat, älä nuku"], 4.0)
	_set_cam("wide")


func _role_name(r: String) -> String:
	return "Heittimenjohtaja" if r == "johtaja" else "Suuntaaja"


func _start_target() -> void:
	var t: Dictionary = TARGETS[target_i]
	phase = "havainto_info"
	_impacts.clear()
	_shots = 0
	_tt = 0.0
	_order_err = 0
	_bad_shots = 0
	_hit = false
	_teho = false
	_cmd_new = true
	_npc_bracket = Vector2.ZERO
	val_s = t.est_s
	val_e = roundf(e_for(t.est_r) / 10.0) * 10.0
	_narrate("Maali %d/3: %s. Kartalta suunta n. %d, etäisyys n. %d m." % [target_i + 1, t.desc, int(t.est_s), int(t.est_r)], 99.0)
	_set_cam("kiikari_target")
	if role == "suuntaaja":
		_say("johtaja", "Maali näkyy. Kohta tulee komento, ole valmiina.", 3.0)


func _begin_command() -> void:
	phase = "kasky"
	_note_t = 0.0
	_cmd.clear()
	_valmis = false
	_fire_wanted = false
	_hold = false
	_set_cam("johtaja" if role == "johtaja" else "suuntaaja")
	if role == "suuntaaja":
		_npc_command()


# --- Johtaja: komennot ------------------------------------------------------------------------------------------

func _cat(id: String) -> String:
	for p in PARTS:
		if p[0] == id:
			return p[2]
	return ""


func _digits(v: float) -> String:
	var s := "%04d" % int(roundf(v))
	return "%s-%s-%s-%s" % [s[0], s[1], s[2], s[3]]


func _expected() -> Array:
	if _cmd_new:
		return [ORDER[_cmd.size()]] if _cmd.size() < ORDER.size() else []
	if _cmd.has("korotus"):
		return ["laukaisu"] if not _cmd.has("laukaisu") else []
	if _cmd.has("suunta"):
		return ["korotus"]
	if _cmd.has("tulitapa"):
		return ["suunta", "korotus"]
	return ["tulitapa", "suunta", "korotus"]


## Johtajan komennon osa (valikko tai testi). Väärä järjestys = "Häh?" eikä laukausta.
func give(id: String) -> void:
	if role != "johtaja" or _done:
		return
	var cat := _cat(id)
	if cat == "lataa":
		_say("johtaja", "LATAA!", 2.0)
		_after(0.6, func() -> void: _rikos("Lataus ennen TULI-komentoa"))
		return
	if phase != "kasky":
		_say("suuntaaja", "Ootappa, ollaan vielä kesken.", 2.0)
		return
	_say("johtaja", _part_text(id), 2.4)
	if cat == "korjaa":
		if _misread:
			_misread = false
			heard_s = ordered_s
			_after(0.7, func() -> void: _say("suuntaaja", "Korjaan: SUUNTA %s." % _digits(heard_s), 2.8))
			if _laying or _valmis:
				_start_lay(0.4)
		else:
			_order_err += 1
			_tt += 3.0
			_after(0.7, func() -> void: _say("suuntaaja", "Häh? Mitä mää korjaan?", 2.4))
		return
	if id == "tuli" and _hold:
		_hold = false
		_fire_wanted = true
		_after(0.4, _try_fire)
		return
	if (cat == "varoitus" or cat == "ammus") and not _cmd_new:
		_tt += 3.0
		_after(0.7, func() -> void: _say("suuntaaja", "Samat ne on. Anna vaan muuttuneet, korotus aina.", 3.0))
		return
	if not (cat in _expected()):
		_order_err += 1
		_tt += 4.0
		var want: Array = _expected()
		_after(0.7, func() -> void: _say("suuntaaja", "Häh? Ei se mee noin. %s" % (("Ensin " + _cat_name(want[0]) + ".") if not want.is_empty() else ""), 3.0))
		return
	_cmd.append(cat)
	match cat:
		"varoitus":
			_after(0.7, func() -> void: _say("suuntaaja", "Heitin, tulitehtävä!", 2.2))
			_people.lataaja.play("Idle", 0.3)
		"ammus":
			_after(0.7, func() -> void: _say("ammusmies", "Harjoitus, panos kaks!", 2.2))
			_people.ammusmies.play("Interact", 0.2)
		"tulitapa":
			_rounds = 3 if id == "teho" else 1
			_teho = id == "teho"
			_after(0.7, func() -> void: _say("suuntaaja", "Kolme laukausta!" if _teho else "Yks laukaus!", 2.2))
		"suunta":
			if val_s < SECTOR.x or val_s > SECTOR.y:
				_after(0.5, func() -> void: _rikos("Suunta turvakulman ulkopuolella (%d)" % int(val_s)))
				return
			ordered_s = val_s
			heard_s = ordered_s
			_misread = false
			if _cmd_new and _misread_roll():
				heard_s = _swap(ordered_s)
				_misread = heard_s != ordered_s
			_after(0.7, func() -> void: _say("suuntaaja", "SUUNTA %s!" % _digits(heard_s), 3.0))
		"korotus":
			ordered_e = val_e
			sight_e = ordered_e
			_after(0.7, func() -> void: _say("suuntaaja", "KOROTUS %s!" % _digits(ordered_e), 3.0))
			_start_lay(1.0)
		"laukaisu":
			if id == "komennostani":
				_hold = true
				_after(0.7, func() -> void: _say("suuntaaja", "Komennosta!", 2.0))
			else:
				_fire_wanted = true
				_after(0.4, _try_fire)


func _cat_name(c: String) -> String:
	return {"varoitus": "varoitus", "ammus": "ammus", "tulitapa": "tulitapa", "suunta": "suunta", "korotus": "korotus",
		"laukaisu": "TULI tai KOMENNOSTANI"}.get(c, c)


func _part_text(id: String) -> String:
	match id:
		"suunta":
			return "SUUNTA %s!" % _digits(val_s)
		"korotus":
			return "KOROTUS %s!" % _digits(val_e)
	for p in PARTS:
		if p[0] == id:
			return p[1]
	return id


func _misread_roll() -> bool:
	if force_misread >= 0:
		return force_misread == 1
	return rng.randf() < misread_p


## Väärä toisto: keskimmäiset numerot väärin päin (3150 -> 3510); jos ne ovat samat, kymmenet heittävät.
func _swap(v: float) -> float:
	var s := "%04d" % int(v)
	var w := s[0] + s[2] + s[1] + s[3]
	if w == s:
		w = s[0] + s[1] + str((int(s[2]) + 3) % 10) + s[3]
	return float(w.to_int())


## NPC-suuntaaja suuntaa (johtaja-rooli): putki kohti toistettua suuntaa ja käskettyä korotusta, libellit keskelle (joskus
## unohtuu). Valmiina "VALMIS!", ja laukaus lähtee, kun TULI on annettu.
func _start_lay(delay: float) -> void:
	_laying = false
	_valmis = false
	_after(delay, func() -> void:
		_laying = true
		_lay_t = 0.0
		_lay_from = Vector3(tube_s, tube_e, tilt)
		var forget := (force_forget == 1) or (force_forget < 0 and rng.randf() < forget_p)
		_lay_to = Vector3(heard_s, ordered_e, (5.0 if rng.randf() < 0.5 else -5.0) if forget else 0.0)
		_spread = 3.0 if forget else 1.0)


func _step_world(delta: float) -> void:
	if phase in ["kasky", "suuntaus", "ammunta", "havainto"]:
		_tt += delta
	if _laying and role == "johtaja":
		_lay_t += delta
		var k := clampf(_lay_t / 3.0, 0.0, 1.0)
		var e := k * k * (3.0 - 2.0 * k)
		var prev := Vector2(tube_s, tube_e)
		tube_s = lerpf(_lay_from.x, _lay_to.x, e)
		tube_e = lerpf(_lay_from.y, _lay_to.y, e)
		tilt = lerpf(_lay_from.z, _lay_to.z, e)
		_crank_a += Vector2(tube_s - prev.x, tube_e - prev.y) * 0.25
		if k >= 1.0:
			_laying = false
			_valmis = true
			_say("suuntaaja", "VALMIS!", 2.0)
			if _fire_wanted:
				_after(0.5, _try_fire)
			elif _hold:
				_after(0.8, func() -> void: _narrate("Suuntaaja valmis. Anna TULI, kun haluat.", 3.0))
	if role == "suuntaaja" and not _pending.is_empty():
		_pending_t += delta
		if _pending_t > 4.5:
			_pending_t = 0.0
			_tt += 2.0
			_lay_pen += 5.0
			_say("johtaja", "Kuuluuko siellä? Toista: %s" % _pending[1], 3.0)
	if role == "suuntaaja" and phase == "suuntaus":
		_lay_clock += delta
		if drunk > 0.0:
			turn_screws(sin(_t * 1.7) * drunk * 2.0 * delta, cos(_t * 1.3) * drunk * 1.5 * delta, 0.0)
		var lim: float = TARGETS[target_i].lay
		if _lay_clock > lim and not _nagged:
			_nagged = true
			_say("johtaja", "Joko? Ei se kranaatti siitä parane, että sitä katellaan.", 3.0)
	# Lentävät kranaatit ja savut.
	for i in range(_flying.size() - 1, -1, -1):
		var fl: Array = _flying[i]
		fl[3] += delta
		var k := clampf(fl[3] / fl[4], 0.0, 1.0)
		var a: Vector3 = fl[1]
		var b: Vector3 = fl[2]
		var apex := a.distance_to(b) * 0.32
		var p := a.lerp(b, k) + Vector3.UP * apex * 4.0 * k * (1.0 - k)
		var n: Node3D = fl[0]
		var nxt := a.lerp(b, minf(1.0, k + 0.01)) + Vector3.UP * apex * 4.0 * minf(1.0, k + 0.01) * (1.0 - minf(1.0, k + 0.01))
		n.global_position = p
		if nxt.distance_to(p) > 0.001:
			var fd := (nxt - p).normalized()  # kärki (+Y) lentosuuntaan
			n.global_basis = Basis(_perp(fd), fd, _perp(fd).cross(fd)).orthonormalized()
		if k >= 1.0:
			n.queue_free()
			_flying.remove_at(i)
			_impact(b)
	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Array = _puffs[i]
		pf[2] += delta
		var k: float = pf[2] / pf[3]
		var n: Node3D = pf[0]
		if k >= 1.0:
			n.queue_free()
			_puffs.remove_at(i)
			continue
		n.scale = Vector3.ONE * (pf[6] + pf[4] * sqrt(k))
		n.position += pf[5] * delta
		(pf[1] as StandardMaterial3D).albedo_color.a = (1.0 - k) * (1.0 - k) * pf[7]
	if _flash != null:
		_flash_t -= delta
		_flash.visible = _flash_t > 0.0


func _perp(v: Vector3) -> Vector3:
	var u := v.cross(Vector3.UP)
	return u.normalized() if u.length() > 0.001 else Vector3.RIGHT


# --- Suuntaaja: kuuntelu ja ruuvit ---------------------------------------------------------------------------------

var _lay_pen := 0.0
var _lay_clock := 0.0
var _nagged := false


## NPC-johtajan komento jonoon: alkukomennossa kaikki osat, jatkokomennossa muuttuneet ja korotus aina. Laukaisu on aina
## KOMENNOSTANI: TULI tulee vasta suuntaajan VALMIS-ilmoituksen jälkeen.
func _npc_command() -> void:
	var t: Dictionary = TARGETS[target_i]
	_queue.clear()
	var new_s := ordered_s
	var new_e := ordered_e
	if _cmd_new:
		new_s = t.est_s
		new_e = roundf(e_for(t.est_r) / 10.0) * 10.0
		_queue.append(["varoitus", "HEITIN, TULITEHTÄVÄ!"])
		_queue.append(["ammus", "Harjoitus, panos 2!"])
		_queue.append(["tulitapa", "Yksi laukaus!"])
	else:
		var last: Vector3 = _impacts[-1]
		var tp := ground_at(t.s, t.r)
		var lat := _lateral_mils(last, tp)
		var dr := Vector2(last.x, last.z).length() - Vector2(tp.x, tp.z).length()
		if _hit:
			_queue.append(["tulitapa", "TEHOAMMUNTA, kolme laukausta!"])
		new_s = roundf(ordered_s - lat)
		new_e = clampf(roundf((ordered_e + dr / 1.5) / 5.0) * 5.0, E_MIN, E_MAX)
	if _cmd_new or absf(new_s - ordered_s) >= 1.0:
		_queue.append(["suunta", "SUUNTA %s!" % _digits(new_s)])
	_queue.append(["korotus", "KOROTUS %s!" % _digits(new_e)])
	_queue.append(["laukaisu", "KOMENNOSTANI!"])
	ordered_s = new_s
	ordered_e = new_e
	_rounds = 3 if _hit else 1
	_teho = _hit
	_next_part(0.8)


func _next_part(delay: float) -> void:
	_after(delay, func() -> void:
		if _queue.is_empty() or _done:
			return
		_pending = _queue.pop_front()
		_pending_t = 0.0
		_say("johtaja", _pending[1], 3.5))


## Suuntaaja toistaa (E). Korotuksen toiston jälkeen suuntaus alkaa.
func repeat() -> void:
	if role != "suuntaaja" or _pending.is_empty() or phase != "kasky":
		return
	var p: Array = _pending
	_pending = []
	_say("suuntaaja", p[1].replace("!", "") + "!", 2.2)
	if p[0] == "korotus":
		sight_e = ordered_e
	if p[0] == "laukaisu" or _queue.is_empty():
		phase = "suuntaus"
		_lay_clock = 0.0
		_nagged = false
		_lay_pen = maxf(0.0, _lay_pen)
		_narrate("Suuntaa: suunta %d ja korotus %d. Libellit keskelle ja VALMIS." % [int(ordered_s), int(ordered_e)], 3.0)
	else:
		_next_part(0.5)


## Ruuvit (suuntaaja-rooli tai testi): suunta ja korotus piiruina, kallistus. Suuntaruuvi kallistaa hieman (sivulibelli).
func turn_screws(ds: float, de: float, dt: float) -> void:
	tube_s = clampf(tube_s + ds, 2500.0, 3500.0)
	tube_e = clampf(tube_e + de, E_MIN, E_MAX)
	tilt = clampf(tilt + dt + ds * 0.06, -12.0, 12.0)
	_crank_a += Vector2(ds, de) * 0.25
	if (absf(ds) + absf(de) + absf(dt)) > 0.0 and fmod(_t, 0.18) < get_process_delta_time():
		Sfx.play("rattle", -16.0, 1.6)


## VALMIS (suuntaaja-rooli): virhe piiruina ja libellit -> pisteet; liian aikainen = hajonta (ei rike). Suunta
## turvakulman ulkopuolella on rike.
func report_ready() -> void:
	if role != "suuntaaja" or phase != "suuntaus":
		return
	if tube_s < SECTOR.x or tube_s > SECTOR.y:
		_rikos("Suunta turvakulman ulkopuolella (%d)" % int(tube_s))
		return
	var ds := tube_s - ordered_s
	var de := tube_e - sight_e
	var pts := 100.0 - 6.0 * absf(ds) - 6.0 * absf(de) - 8.0 * absf(tilt) - maxf(0.0, _lay_clock - TARGETS[target_i].lay) * 2.0 - _lay_pen
	var early := absf(ds) > 2.0 or absf(de) > 2.0 or absf(tilt) > 1.5
	_spread = 3.0 if early else 1.0
	if early:
		pts -= 10.0
	pts = clampf(pts, 0.0, 100.0)
	_layings.append({"pts": pts, "ds": ds, "de": de, "tilt": tilt, "t": _lay_clock})
	print("KRH suuntaus: suunta %.1f (käsky %.0f, virhe %.1f), korotus %.1f (virhe %.1f), kallistus %.1f, aika %.1f s, pisteet %.0f%s" % [
		tube_s, ordered_s, ds, tube_e, de, tilt, _lay_clock, pts, ", HAJONTA" if early else ""])
	_lay_pen = 0.0
	_say("suuntaaja", "VALMIS!", 2.0)
	phase = "kasky"
	_valmis = true
	if early:
		_after(0.8, func() -> void: _say("johtaja", "Libellit ei oo keskellä! No, ammutaan, mutta nyt hajoaa.", 3.0))
	_after(1.8 if early else 1.0, func() -> void:
		_say("johtaja", "TULI!", 2.0)
		_fire_wanted = true
		_after(0.4, _try_fire))


# --- Laukaus ja osuma ----------------------------------------------------------------------------------------------

func _try_fire() -> void:
	if _done or not _valmis or not _fire_wanted or phase == "ammunta":
		return
	if not _wear_muffs:
		_rikos("Laukaus ilman kuulosuojaimia")
		return
	phase = "ammunta"
	_fire_wanted = false
	_valmis = false
	if _misread:
		_bad_shots += 1
	for n in _rounds:
		_after(n * 2.2, _load_and_fire.bind(n == _rounds - 1))


func _load_and_fire(last: bool) -> void:
	if _done:
		return
	var am: Node3D = _people.ammusmies
	am.play("Interact", 0.15)
	_say("ammusmies", "Kranaatti!", 1.2)
	Sfx.play("pickup", -6.0, 0.8)
	var lt: Node3D = _people.lataaja
	lt.play("Idle", 0.25)
	_after(0.5, func() -> void:
		_held = _round()
		_stage.add_child(_held)
		var muzzle := _muzzle()
		var d := _heitin.global_basis * _tube_dir()
		_held.global_basis = Basis(_perp(d), d, _perp(d).cross(d)).orthonormalized()
		_held.global_position = muzzle + d * 0.03
		if _cam_mode != "lataus" and role == "johtaja" and _rounds == 1:
			_set_cam("lataus"))
	_after(1.4, func() -> void: _say("lataaja", "TULEE ULOS!", 1.4))
	_after(1.8, func() -> void:
		if _held != null:
			_held.queue_free()
			_held = null
		lt.clear_ik()
		lt.play("Crouch_Idle", 0.12)
		_shoot()
		if last:
			_after(FLIGHT + 2.8, _after_impacts))


func _muzzle() -> Vector3:
	return _heitin.to_global(PIVOT + _tube_dir() * (TUBE_L + 0.005))


## Laukaus: suuliekki ja valo, savu putken suulta, kameran tärähdys ja pamaus (kuulosuojaimet vaimentavat). Osuman paikka
## suunnasta ja korotuksesta: s_eff = suunta + kallistus (sivulibellin virhe) + hajonta, kantama range_of(korotus) + hajonta.
func _shoot() -> void:
	_shots += 1
	var d := _heitin.global_basis * _tube_dir()
	var m := _muzzle()
	Sfx.play("shotgun", -2.0 if not _wear_muffs else -9.0, 0.42)
	Sfx.play("punch_heavy", -4.0, 0.45)
	_shake = 1.0
	if _flash == null:
		_flash = OmniLight3D.new()
		_flash.light_color = Color(1.0, 0.75, 0.35)
		_flash.light_energy = 6.0
		_flash.omni_range = 6.0
		_stage.add_child(_flash)
	_flash.global_position = m + d * 0.2
	_flash_t = 0.16
	_puff(m + d * 0.15, Color(1.0, 0.78, 0.35), 0.15, 0.5, 0.12, Vector3.ZERO, true)
	for i in 6:
		_puff(m + d * (0.2 + i * 0.12), Color(0.78, 0.78, 0.75), 0.08, 1.1 + i * 0.15, 0.7, d * 1.0 + Vector3(rng.randf_range(-0.3, 0.3), 0.3, rng.randf_range(-0.3, 0.3)))
	for r: String in ["suuntaaja", "ammusmies"]:
		_people[r].play("Crouch_Idle", 0.12)
	var s_eff := tube_s + tilt * 0.9 + rng.randfn(0.0, 1.4 * _spread)
	var r_eff := range_of(tube_e) + rng.randfn(0.0, 5.0 * _spread)
	var to := ground_at(s_eff, r_eff)
	var rnd := _round()
	_stage.add_child(rnd)
	_flying.append([rnd, m, to, 0.0, FLIGHT, s_eff, r_eff])
	print("KRH laukaus %d maali %d: suunta %.1f korotus %.1f kallistus %.1f -> osuma suunta %.1f, kantama %.1f m, paikka %s" % [
		_shots, target_i + 1, tube_s, tube_e, tilt, s_eff, r_eff, to.snapped(Vector3.ONE * 0.1)])
	if role == "johtaja" or _rounds == 1:
		_set_cam("lataus")  # pamaus putken suulta (suuliekki ja savu), sitten kranaatin perään
		_after(0.45, func() -> void:
			if phase == "ammunta" and not _flying.is_empty():
				_set_cam("lento"))
	_after(1.3, func() -> void:
		if phase == "ammunta":
			_set_cam("kiikari_target")
		_people.suuntaaja.play(_idle_anim("suuntaaja"), 0.3)
		_people.ammusmies.play("Crouch_Idle", 0.3))


## Osuma: multa- ja savupilvi (harjoituskranaatti: pienempi), ääni viiveellä.
func _impact(at: Vector3) -> void:
	_impacts.append(at)
	for i in 7:
		_puff(at + Vector3(rng.randf_range(-1.5, 1.5), 0.5, rng.randf_range(-1.5, 1.5)), Color(0.24, 0.17, 0.1), 1.2, 2.2, 1.6,
			Vector3(rng.randf_range(-2, 2), rng.randf_range(5, 10), rng.randf_range(-2, 2)))
	for i in 6:
		_puff(at + Vector3(rng.randf_range(-2, 2), 1.5 + i * 0.6, rng.randf_range(-2, 2)), Color(0.5, 0.48, 0.45), 1.5, 7.0, 5.5,
			Vector3(1.2, 1.4, 0.2))
	_after(0.55, func() -> void: Sfx.play("punch_heavy", -10.0 if _wear_muffs else -4.0, 0.35))
	var tp := ground_at(TARGETS[target_i].s, TARGETS[target_i].r)
	var lat := _lateral_mils(at, tp)
	var dr := Vector2(at.x, at.z).length() - Vector2(tp.x, tp.z).length()
	var dist := Vector2(at.x - tp.x, at.z - tp.z).length()
	_last_obs = "Osuma %s, %s" % [("%d piirua %s" % [int(roundf(absf(lat) / 5.0) * 5.0), "vasemmalla" if lat < 0.0 else "oikealla"])
		if absf(lat) >= 2.5 else "suunnassa", ("PITKÄ, n. %d m" % int(roundf(dr / 10.0) * 10.0)) if dr > 0.0 else ("LYHYT, n. %d m" % int(roundf(-dr / 10.0) * 10.0))]
	if dist <= HIT_R:
		_last_obs = "MAALISSA! (%d m maalista)" % int(dist)
	print("KRH osuma maali %d: sivu %.1f piirua, etäisyysvirhe %.1f m, maalista %.1f m" % [target_i + 1, lat, dr, dist])


## Osuman sivupoikkeama maalista piiruina (+ = oikealla).
func _lateral_mils(at: Vector3, tp: Vector3) -> float:
	var a := atan2(at.x, -at.z)
	var b := atan2(tp.x, -tp.z)
	return wrapf(a - b, -PI, PI) / MIL


func _puff(at: Vector3, col: Color, size: float, life: float, grow: float, vel: Vector3, glow := false) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = B.sphere(1.0, 10)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if glow else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = 1.0
	if glow:
		m.emission_enabled = true
		m.emission = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.scale = Vector3.ONE * size
	_stage.add_child(mi)
	_puffs.append([mi, m, 0.0, life, grow, vel, size, col.a * (0.95 if glow else 0.85)])


## Osumien jälkeen: tehoammunta päättää maalin; maalialueella -> tehoammuntaan; muuten jatkokomento (haarukointi).
func _after_impacts() -> void:
	if _done:
		return
	phase = "havainto"
	var t: Dictionary = TARGETS[target_i]
	var tp := ground_at(t.s, t.r)
	var last: Vector3 = _impacts[-1]
	var dist := Vector2(last.x - tp.x, last.z - tp.z).length()
	_narrate("Havainto: " + _last_obs, 4.0)
	if _teho:
		_after(1.5, func() -> void:
			_say("johtaja" if role == "suuntaaja" else "valvoja", "TULI SEIS, TEHTÄVÄ PÄÄTTYI. Maali on pelästytetty, jos ei muuta.", 3.5)
			_end_target(false))
		return
	if dist <= HIT_R:
		_hit = true
		_after(1.2, func() -> void:
			_say("valvoja" if role == "johtaja" else "johtaja", "Maalissa! Nyt tehoammunta, kolme laukausta." if role == "johtaja" else "Maalissa! Tehoammunta tulee.", 3.0)
			_cmd_new = false
			_begin_command())
		return
	if _shots >= MAX_SHOTS:
		_after(1.2, func() -> void:
			_say("valvoja", "Kranaatit loppu tälle maalille. Ei se kranaatti siitä parane, että sitä katellaan.", 3.5)
			_end_target(true))
		return
	_after(1.4, func() -> void:
		_cmd_new = false
		_begin_command()
		if role == "johtaja":
			_narrate("Korjaa: anna vain muuttuneet osat (suunta), KOROTUS aina ja TULI. " + _last_obs, 6.0))


func _end_target(out: bool) -> void:
	var t: Dictionary = TARGETS[target_i]
	if role == "johtaja":
		var adj := maxi(0, _shots - (3 if _teho else 0))
		var pts := 100.0 - 15.0 * maxf(0.0, adj - 2.0) - 6.0 * _order_err - 0.4 * maxf(0.0, _tt - t.par) - 12.0 * _bad_shots - (25.0 if out else 0.0)
		_results.append({"shots": _shots, "time": _tt, "pts": clampf(pts, 0.0, 100.0), "out": out})
	else:
		_results.append({"shots": _shots, "time": _tt, "pts": 0.0, "out": out})
	print("KRH maali %d valmis: laukauksia %d, aika %.0f s, järjestysvirheitä %d%s" % [target_i + 1, _shots, _tt, _order_err, ", ammukset loppu" if out else ""])
	target_i += 1
	if target_i >= TARGETS.size():
		_after(2.0, _show_result)
	else:
		_after(2.5, _start_target)


func score() -> float:
	var list: Array = []
	if role == "suuntaaja":
		for l in _layings:
			list.append(l.pts)
	else:
		for r in _results:
			list.append(r.pts)
	if list.is_empty():
		return 0.0
	var s := 0.0
	for v in list:
		s += v
	return s / list.size()


func grade() -> String:
	if _rike != "":
		return "Hylätty"
	var s := score()
	return "Kiitettävä" if s >= 85.0 else "Hyvä" if s >= 65.0 else "Tyydyttävä" if s >= 45.0 else "Uusinta ensi kertauksessa"


const COMMENTS := {
	"Kiitettävä": "Ei moitittavaa. Kainuussa osataan muutakin kuin odottaa bussia.",
	"Hyvä": "Hyvä! Ensi kertauksessa vähän ripeämmin, niin kerkiää hernekeitolle ensimmäisenä.",
	"Tyydyttävä": "Tyydyttävä. Rinne on vielä pystyssä, ja niin oot säkin.",
	"Uusinta ensi kertauksessa": "Uusintaan. Ei se mitään, ensi kerralla on taas kypärä päässä ja sama rinne odottaa.",
	"Hylätty": "Ammunta hylätty. Turvallisuus ensin, sitten vasta paukut.",
}


func _show_result() -> void:
	phase = "tulos"
	_set_cam("wide")
	_people.valvoja.position = Vector3(-1.4, 0, 2.2)
	_people.valvoja.rotation.y = 0.5
	_bubbles.clear()  # vääpelin kommentti tulosruudussa
	print("KRH tulos: rooli %s, arvosana %s, pisteet %.0f" % [role, grade(), score()])
	Sfx.play("win_small" if grade() != "Uusinta ensi kertauksessa" else "lose", -4.0)


func _rikos(why: String) -> void:
	if _done or phase in ["rike", "tulos"]:
		return
	_rike = why
	phase = "rike"
	_note_t = 0.0
	_seq.clear()
	_flying.clear()
	_laying = false
	Sfx.play("alert", -2.0, 0.9)
	_shake = 0.4
	_people.valvoja.position = SPOTS[role][0] + Vector3(-0.9, 0, 1.3)
	_people.valvoja.rotation.y = 0.6
	_people.valvoja.play("Idle_Talking", 0.2)
	var line := "Kuka käski lataamaan? Täällä ei ladata omasta päästä!" if why.begins_with("Lataus") else \
		"Suojaimet päähän! Korvat on sulla vain kaks, eikä varusvarastossa oo uusia." if why.contains("kuulosuoj") else \
		"Turvakulma on punainen syystä! Rinteen takana on Kuhmon tie ja mustikkamättäät."
	_say("valvoja", line, 99.0)
	_set_cam("rike")
	print("KRH RIKE: " + why)


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	var g := grade()
	finished.emit({"quit": quit, "rike": _rike, "role": role, "grade": g, "score": score(),
		"pass": not quit and _rike == "" and phase == "tulos" and g in ["Kiitettävä", "Hyvä", "Tyydyttävä"],
		"completed": not quit and phase == "tulos"})
	queue_free()


# --- Kamera ---------------------------------------------------------------------------------------------------

## Kamerakulmat. Rajaus lasketaan projisoimalla: _fit hakee etäisyyden, jolla kohteen pisteet täyttävät halutun osan
## ruudusta (kohde keskellä). Kiikari: johtajan silmästä maaliin, kapea kuvakulma (piiruasteikko ruudun päällä).
func _set_cam(mode: String) -> void:
	_cam_mode = mode
	_kiikari = mode.begins_with("kiikari")
	match mode:
		"wide":
			_fit(Vector3(0.45, 0.8, 1.0), Vector3(-0.3, 0.6, 0.5), _crew_points(), 0.72, 46.0)
		"johtaja":
			_fit(Vector3(0.5, 0.75, 1.0), Vector3(-0.2, 0.6, -0.2), _heitin_points() + [Vector3(-1.5, 1.9, 1.4), Vector3(1.05, 0.0, 0.75)], 0.62, 50.0)
		"suuntaaja":
			var c := _heitin.to_global(_heitin.get_meta("suuntaruuvi", Vector3.ZERO))
			_fit(Vector3(-0.7, 0.55, -0.85), c + Vector3(0.06, -0.04, 0.0), [c + Vector3(0, -0.3, 0), c + Vector3(0, 0.25, 0),
				c + Vector3(0.3, 0, 0), c + Vector3(-0.3, 0, 0)], 0.45, 42.0)
		"lataus":
			var m := _muzzle()
			_fit(Vector3(-1.0, 0.3, 0.6), m + Vector3(0.15, -0.1, 0), [m + Vector3(0, 0.5, 0), m + Vector3(0, -0.9, 0), m + Vector3(0.6, 0, 0)], 0.6, 45.0)
		"rike":
			var p: Vector3 = _people.valvoja.position
			_fit(Vector3(0.6, 0.3, 1.0), p.lerp(SPOTS[role][0], 0.5) + Vector3(0, 1.1, 0), [p + Vector3(0, 1.9, 0), p, SPOTS[role][0]], 0.8, 45.0)
		"lento":
			pass
		"kiikari_target":
			_cam_fov = 4.5
			_cam_eye = KIIKARI_EYE
			_cam_look = ground_at(TARGETS[target_i].s, TARGETS[target_i].r) + Vector3(0, 1.5, 0)


## Kamera suunnasta dir (katsepisteestä poispäin) etäisyydelle, jolla pts:n projisoitu korkeus tai leveys on frac ruudusta.
func _fit(dir: Vector3, look: Vector3, pts: Array, frac: float, fov: float) -> void:
	var size := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	_cam.fov = fov
	var best := 3.0
	var best_err := INF
	for i in 60:
		var dist := 0.6 + i * 0.25
		var eye := look + dir.normalized() * dist
		_cam.look_at_from_position(eye, look)
		var lo := Vector2(INF, INF)
		var hi := -lo
		var behind := false
		for p: Vector3 in pts:
			if _cam.is_position_behind(p):
				behind = true
				break
			var q := _cam.unproject_position(p)
			lo = lo.min(q)
			hi = hi.max(q)
		if behind:
			continue
		var ext := maxf((hi.y - lo.y) / size.y, (hi.x - lo.x) / size.x)
		var err := absf(ext - frac)
		if err < best_err:
			best_err = err
			best = dist
	_cam_eye = look + dir.normalized() * best
	_cam_look = look
	_cam_fov = fov


func _heitin_points() -> Array:
	var pts: Array = [_heitin.to_global(PIVOT), _muzzle()]
	for f: Vector3 in FEET:
		pts.append(_heitin.to_global(f))
	return pts


func _crew_points() -> Array:
	var pts: Array = _heitin_points()
	for r: String in ["suuntaaja", "lataaja", "ammusmies", "johtaja"]:
		var p: Vector3 = SPOTS[r][0]
		pts.append(p)
		pts.append(p + Vector3(0, 1.9, 0))
	pts.append(SPOTS.valvoja[0] + Vector3(0, 1.9, 0))
	pts.append(SPOTS.pelaaja[0] + Vector3(0, 1.9, 0))
	return pts


func _update_cam(delta: float) -> void:
	if _kiikari_hold and not _kiikari:
		_cam.fov = 4.5
		_cam.look_at_from_position(KIIKARI_EYE, ground_at(TARGETS[target_i].s, TARGETS[target_i].r) + Vector3(0, 1.5, 0))
		return
	if _cam_mode == "lento" and not _flying.is_empty():
		var n: Node3D = _flying[-1][0]
		var p := n.global_position
		var back := (_muzzle() - p)
		back.y = 0.0
		var eye := p + (back.normalized() * 6.0 if back.length() > 0.1 else Vector3(0, 0, 6)) + Vector3(2.0, -1.0, 0)
		_cam.fov = 40.0
		_cam.look_at_from_position(eye, p)
		return
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * (0.03 if not _kiikari else 0.4)
	_cam.fov = _cam_fov
	_cam.look_at_from_position(_cam_eye + jolt, _cam_look)


# --- Ruutu ----------------------------------------------------------------------------------------------------

func _update_hint() -> void:
	var muff := "%s kuulosuojaimet %s" % [Settings.cap("bell"), "pois" if _wear_muffs else "päähän"]
	var quit := "%s lopeta" % Settings.cap("mount")
	var t := ""
	match phase:
		"varustus":
			t = "%s jatka   %s   %s" % [Settings.cap("interact"), muff, quit]
		"rooli":
			t = "%s [1/2] valitse   %s valitse rooli   %s" % [Settings.pair("forward", "back"), Settings.cap("interact"), quit]
		"pystytys":
			t = ("%s tasaa libellit   %s   %s" % [Settings.cap("interact"), muff, quit]) if _parts_shown >= 5 else "%s   %s" % [muff, quit]
		"havainto_info":
			t = "%s komentoon   %s   %s" % [Settings.cap("interact"), muff, quit]
		"kasky", "havainto", "ammunta":
			if role == "johtaja":
				t = "%s [1–0] komento   %s luku ±10   %s ±1   %s anna   %s kiikari   %s   %s" % [Settings.pair("forward", "back"),
					Settings.pair("left", "right"), Settings.cap("sprint"), Settings.cap("interact"), Settings.cap("jump"), muff, quit]
			else:
				t = "%s toista komento   %s   %s" % [Settings.cap("interact"), muff, quit]
		"suuntaus":
			t = "%s suuntaruuvi   %s korotusruuvi   %s kallistus   %s hienosäätö   %s VALMIS   %s" % [Settings.pair("left", "right"),
				Settings.pair("back", "forward"), Settings.pair("punch", "kick"), Settings.cap("sprint"), Settings.cap("interact"), quit]
		"tulos", "rike":
			t = "%s takaisin portille" % Settings.cap("interact")
	_keys.set_text(t)


func _size() -> Vector2:
	return _view.size if _view.size.x > 10.0 else Vector2(1280, 720)


func _draw_ui() -> void:
	var s := _size()
	var k := s.y / 720.0
	if _kiikari or _kiikari_hold:
		_draw_binoculars(s, k)
	_bubble_rects.clear()
	if _note_t > 0.0 and _note != "":
		_bubble_rects.append(Rect2(280.0 * k, 0, s.x - 560.0 * k, 90.0 * k))  # kerrontalaatikko
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_bubble_rects.append(Rect2(0, 0, 270.0 * k, 130.0 * k))  # tilanneruutu
	for b in _bubbles:
		_draw_bubble(b[0], b[1], s, k)
	if phase == "rooli":
		_draw_roles(s, k)
	if role != "" and phase in ["havainto_info", "kasky", "ammunta", "havainto", "suuntaus"]:
		_draw_status(s, k)
		if role == "johtaja" and phase in ["kasky", "havainto", "ammunta"] and not (_kiikari or _kiikari_hold):
			_draw_menu(s, k)
		if role == "suuntaaja" and phase in ["suuntaus", "kasky"] and not _kiikari:
			_draw_gauges(s, k)
	if _note_t > 0.0 and _note != "":
		var nx := 280.0 * k
		_draw_box(Rect2(nx, 14 * k, s.x - nx - (410.0 * k if _panel_shown() else nx), 0), _note, k)
	if phase == "rike":
		_draw_rike(s, k)
	if phase == "tulos":
		_draw_result(s, k)


func _draw_box(r: Rect2, text: String, k: float, size := 19) -> void:
	var font := ThemeDB.fallback_font
	var lines := _wrap_lines(text, r.size.x - 32 * k, int(size * k))
	r.size.y = (lines.size() * size * 1.3 + 22) * k
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(12 * k), int(5 * k), Color(0.8, 0.75, 0.45), 2)
	for i in lines.size():
		_view.draw_string(font, r.position + Vector2(16 * k, (14 + size + i * size * 1.3) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(size * k), Color(0.97, 0.95, 0.88))


func _wrap_lines(text: String, w: float, size: int) -> Array:
	var font := ThemeDB.fallback_font
	var out: Array = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var t := word if line == "" else line + " " + word
			if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w and line != "":
				out.append(line)
				line = word
			else:
				line = t
		out.append(line)
	return out


## Puhekupla puhujan pään yläpuolella, nokka kohti päätä. Ruudun ulkopuolinen puhuja: kupla reunaan, nokka sinne päin.
func _draw_bubble(r: String, text: String, s: Vector2, k: float) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null or ((_kiikari or _kiikari_hold or _cam_mode == "lento") and not phase in ["rike", "tulos"]):
		return
	var head := ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.3, 0)
	var tip := Vector2(s.x * 0.5, s.y * 0.3)
	var on := not _cam.is_position_behind(head)
	if on:
		tip = _cam.unproject_position(head) * (s / Vector2(_vp.size))
	tip = tip.clamp(Vector2(30, 30) * k, s - Vector2(30, 120) * k)
	var font := ThemeDB.fallback_font
	var fs := int(18 * k)
	var lines := _wrap_lines(text, 300 * k, fs)
	var w := 0.0
	for l in lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var bw := w + 28 * k
	var bh := lines.size() * fs * 1.3 + 30 * k
	var who := _speaker(r)
	var rr := Rect2(tip.x - bw * 0.5, tip.y - bh - 26 * k, bw, bh)
	var right_edge := s.x - (400.0 * k if _panel_shown() else 0.0)  # oikean reunan komento- tai mittaripaneeli
	tip.x = minf(tip.x, right_edge - 20 * k)
	rr.position.x = clampf(rr.position.x, 8 * k, right_edge - bw - 8 * k)
	if rr.position.y < 8 * k:
		rr.position.y = tip.y + 26 * k
	for other: Rect2 in _bubble_rects:  # ei toisen kuplan päälle: siirto ylös (tai alas, jos ylhäällä ei ole tilaa)
		if rr.grow(4 * k).intersects(other):
			var up := other.position.y - rr.size.y - 8 * k
			rr.position.y = up if up > 8 * k else other.end.y + 8 * k
	_bubble_rects.append(rr)
	var base := Vector2(clampf(tip.x, rr.position.x + 18 * k, rr.end.x - 18 * k), rr.end.y if rr.end.y < tip.y else rr.position.y)
	var ink := Color(0.12, 0.1, 0.08)
	_view.draw_colored_polygon(PackedVector2Array([base + Vector2(-10 * k, 0), base + Vector2(10 * k, 0), tip]), Color.WHITE)
	MG.box(_view, rr, Color.WHITE, int(12 * k), int(3 * k), ink, 2)
	_view.draw_line(base + Vector2(-10 * k, 0), tip, ink, 2.0)
	_view.draw_line(base + Vector2(10 * k, 0), tip, ink, 2.0)
	_view.draw_line(base + Vector2(-8 * k, 0), base + Vector2(8 * k, 0), Color.WHITE, 3.0)
	_view.draw_string(font, rr.position + Vector2(12 * k, 17 * k), who, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.45, 0.32, 0.12))
	for i in lines.size():
		_view.draw_string(font, rr.position + Vector2(14 * k, 20 * k + (i + 1) * fs * 1.25), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


func _panel_shown() -> bool:
	return role != "" and not (_kiikari or _kiikari_hold) and ((role == "johtaja" and phase in ["kasky", "havainto", "ammunta"]) or
		(role == "suuntaaja" and phase in ["suuntaus", "kasky"]))


var _bubble_rects: Array = []


func _speaker(r: String) -> String:
	if r == role:
		return "Sinä"
	return NPC_NAMES.get(r, r)


func _draw_roles(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	for i in 2:
		var r: String = ["johtaja", "suuntaaja"][i]
		var rect := Rect2(s.x * 0.5 + (i - 1) * 380 * k + 20 * k, s.y - 260 * k, 340 * k, 120 * k)
		MG.box(_view, rect, Color(0.12, 0.16, 0.1, 0.92) if _sel == i else Color(0.06, 0.07, 0.06, 0.8), int(12 * k), int(5 * k),
			Color(1.0, 0.85, 0.35) if _sel == i else Color(0.5, 0.5, 0.4), 3 if _sel == i else 1)
		_view.draw_string(font, rect.position + Vector2(16, 34) * k, "%d  %s" % [i + 1, _role_name(r).to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, int(24 * k),
			Color(1.0, 0.9, 0.55))
		var desc := "Tulikomennot järjestyksessä, havainnot kiikarilla ja haarukointi." if i == 0 else \
			"Suunta- ja korotusruuvi, libellit keskelle ja VALMIS ajallaan."
		var ls := _wrap_lines(desc, rect.size.x - 32 * k, int(17 * k))
		for j in ls.size():
			_view.draw_string(font, rect.position + Vector2(16 * k, (62 + j * 22) * k), ls[j], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.93, 0.92, 0.86))
		# Nuoli hahmon pään yläpuolelle (rooli näkyy lavastuksessa).
		var ch: Node3D = _people[r]
		var hp := ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.45, 0)
		if not _cam.is_position_behind(hp) and _sel == i:
			var q := _cam.unproject_position(hp) * (s / Vector2(_vp.size))
			_view.draw_colored_polygon(PackedVector2Array([q, q + Vector2(-16, -26) * k, q + Vector2(16, -26) * k]), Color(1.0, 0.85, 0.3))
			_view.draw_polyline(PackedVector2Array([q, q + Vector2(-16, -26) * k, q + Vector2(16, -26) * k, q]), Color(0.2, 0.12, 0.05), 2.0)


func _draw_status(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(14 * k, 14 * k, 250 * k, 112 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.85), int(10 * k), int(4 * k), Color(0.6, 0.6, 0.45), 1)
	var t: Dictionary = TARGETS[mini(target_i, TARGETS.size() - 1)]
	var rows := ["MAALI %d/3: %s" % [mini(target_i + 1, 3), String(t.id).to_upper()], "Laukauksia: %d   Aika: %d s" % [_shots, int(_tt)],
		("Suojaimet: PÄÄSSÄ" if _wear_muffs else "Suojaimet: EI PÄÄSSÄ!"), "Pisteet nyt: %d" % int(score())]
	for i in rows.size():
		var col := Color(0.95, 0.93, 0.85)
		if i == 2:
			col = Color(0.5, 1.0, 0.5) if _wear_muffs else Color(1.0, 0.4, 0.3)
		_view.draw_string(font, r.position + Vector2(12 * k, (24 + i * 24) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), col)


## Johtajan komentolista: numeroidut osat, valittu korostettuna, annetut tässä komennossa rastitettu, luvut ja kantama-arvio.
func _draw_menu(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x - 384 * k, 14 * k, 370 * k, (52 + PARTS.size() * 30) * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(10 * k), int(4 * k), Color(0.8, 0.75, 0.45), 2)
	_view.draw_string(font, r.position + Vector2(14, 28) * k, "TULIKOMENTO" if _cmd_new else "JATKOKOMENTO (muuttuneet + korotus)", HORIZONTAL_ALIGNMENT_LEFT, -1,
		int(17 * k), Color(1.0, 0.85, 0.45))
	for i in PARTS.size():
		var p: Array = PARTS[i]
		var y := r.position.y + (52 + i * 30) * k
		var given: bool = _cmd.has(p[2]) and p[2] != "tulitapa" or (p[2] == "tulitapa" and _cmd.has("tulitapa") and ((p[0] == "teho") == _teho))
		if i == _sel:
			MG.box(_view, Rect2(r.position.x + 6 * k, y - 21 * k, r.size.x - 12 * k, 28 * k), Color(0.35, 0.4, 0.2, 0.9), int(6 * k))
		var label: String = p[1]
		if p[0] == "suunta":
			label = "SUUNTA %s" % _digits(val_s)
			if val_s < SECTOR.x or val_s > SECTOR.y:
				label += "  (turvakulma!)"
		elif p[0] == "korotus":
			label = "KOROTUS %s  (≈ %d m)" % [_digits(val_e), int(range_of(val_e))]
		var col := Color(0.6, 0.62, 0.55) if given else Color(0.96, 0.95, 0.9)
		if p[0] == "lataa":
			col = Color(1.0, 0.55, 0.45)
		_view.draw_string(font, Vector2(r.position.x + 14 * k, y), "%d" % ((i + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(1.0, 0.85, 0.4))
		_view.draw_string(font, Vector2(r.position.x + 40 * k, y), ("✓ " if given else "") + label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), col)


## Suuntaajan mittarit: suuntaimen näkymä (kollimaattorin merkki), suunnan asteikko turvakulman rajoineen, korotus- ja
## sivulibelli (kupla vihreä keskellä) ja aikapalkki.
func _draw_gauges(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x - 330 * k, 14 * k, 316 * k, 430 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(10 * k), int(4 * k), Color(0.8, 0.75, 0.45), 2)
	_view.draw_string(font, r.position + Vector2(14, 26) * k, "SUUNTAIN  käsky %s / %s" % [_digits(ordered_s), _digits(ordered_e)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k), Color(1.0, 0.85, 0.45))
	# Suuntaimen näkymä: musta pyöreä okulaari, ristikko ja kollimaattorin vihreä merkki (paikka = suuntavirhe).
	var c := r.position + Vector2(r.size.x * 0.5, 104 * k)
	var rad := 62 * k
	_view.draw_circle(c, rad + 6 * k, Color(0.02, 0.02, 0.02))
	_view.draw_circle(c, rad, Color(0.14, 0.2, 0.16))
	_view.draw_line(c - Vector2(rad, 0), c + Vector2(rad, 0), Color(0.9, 0.9, 0.85), 1.5)
	_view.draw_line(c - Vector2(0, rad), c + Vector2(0, rad), Color(0.9, 0.9, 0.85), 1.5)
	var ds := tube_s - ordered_s
	var off := Vector2(clampf(-ds * 4.0 * k, -rad, rad), clampf(tilt * 2.0 * k, -rad, rad))
	_view.draw_circle(c + off, 9 * k, Color(0.3, 1.0, 0.4, 0.9))
	_view.draw_arc(c + off, 14 * k, 0, TAU, 20, Color(0.3, 1.0, 0.4), 2.0)
	_view.draw_string(font, c + Vector2(-rad, rad + 22 * k), "suunta %s  (%+.1f)" % [_digits(tube_s), ds], HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k),
		Color(0.4, 1.0, 0.5) if absf(ds) <= 2.0 else Color(1.0, 0.8, 0.4))
	# Suunnan asteikko 2600–3400, turvakulman ulkopuoli punaisella.
	var sr := Rect2(r.position.x + 14 * k, r.position.y + 206 * k, r.size.x - 28 * k, 18 * k)
	var lo := 2600.0
	var hi := 3400.0
	_view.draw_rect(sr, Color(0.85, 0.85, 0.8))
	var xa := sr.position.x + (SECTOR.x - lo) / (hi - lo) * sr.size.x
	var xb := sr.position.x + (SECTOR.y - lo) / (hi - lo) * sr.size.x
	_view.draw_rect(Rect2(sr.position, Vector2(xa - sr.position.x, sr.size.y)), Color(0.85, 0.12, 0.1))
	_view.draw_rect(Rect2(Vector2(xb, sr.position.y), Vector2(sr.end.x - xb, sr.size.y)), Color(0.85, 0.12, 0.1))
	for v in range(2600, 3401, 100):
		var x := sr.position.x + (v - lo) / (hi - lo) * sr.size.x
		_view.draw_line(Vector2(x, sr.position.y), Vector2(x, sr.end.y), Color(0.1, 0.1, 0.1), 1.0)
	var xo := sr.position.x + clampf((ordered_s - lo) / (hi - lo), 0, 1) * sr.size.x
	var xt := sr.position.x + clampf((tube_s - lo) / (hi - lo), 0, 1) * sr.size.x
	_view.draw_colored_polygon(PackedVector2Array([Vector2(xo, sr.position.y), Vector2(xo - 6 * k, sr.position.y - 9 * k), Vector2(xo + 6 * k, sr.position.y - 9 * k)]), Color(1.0, 0.85, 0.3))
	_view.draw_line(Vector2(xt, sr.position.y - 3 * k), Vector2(xt, sr.end.y + 3 * k), Color(0.05, 0.3, 0.05), 3.0)
	_view.draw_string(font, Vector2(sr.position.x, sr.end.y + 16 * k), "turvakulma %d–%d" % [int(SECTOR.x), int(SECTOR.y)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(1.0, 0.6, 0.5))
	# Libellit.
	_draw_vial(Rect2(r.position.x + 14 * k, r.position.y + 262 * k, r.size.x - 28 * k, 44 * k), clampf((tube_e - sight_e) / 12.0, -1, 1),
		"KOROTUSLIBELLI  korotus %s (%+.1f)" % [_digits(tube_e), tube_e - sight_e], k)
	_draw_vial(Rect2(r.position.x + 14 * k, r.position.y + 334 * k, r.size.x - 28 * k, 44 * k), clampf(tilt / 8.0, -1, 1), "SIVULIBELLI  kallistus %+.1f" % tilt, k)
	# Aikapalkki.
	var lim: float = TARGETS[target_i].lay if target_i < TARGETS.size() else 30.0
	var tr := Rect2(r.position.x + 14 * k, r.end.y - 26 * k, r.size.x - 28 * k, 12 * k)
	_view.draw_rect(tr, Color(0.2, 0.2, 0.18))
	var f := clampf(_lay_clock / lim, 0, 1) if phase == "suuntaus" else 0.0
	_view.draw_rect(Rect2(tr.position, Vector2(tr.size.x * f, tr.size.y)), Color(0.4, 0.85, 0.3).lerp(Color(0.95, 0.25, 0.15), f))
	_view.draw_string(font, tr.position + Vector2(0, -4 * k), "aika %d / %d s" % [int(_lay_clock), int(lim)], HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.9, 0.9, 0.85))


func _draw_vial(r: Rect2, v: float, label: String, k: float) -> void:
	var font := ThemeDB.fallback_font
	var tube := Rect2(r.position + Vector2(0, 18 * k), Vector2(r.size.x, 26 * k))
	_view.draw_string(font, r.position + Vector2(0, 13 * k), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * k), Color(0.92, 0.92, 0.86))
	MG.box(_view, tube, Color(0.62, 0.78, 0.35), int(13 * k), 0, Color(0.15, 0.2, 0.1), 2)
	MG.box(_view, Rect2(tube.position + Vector2(6, 3) * k, Vector2(tube.size.x - 12 * k, 7 * k)), Color(0.85, 0.95, 0.6, 0.7), int(4 * k))
	var cx := tube.position.x + tube.size.x * 0.5
	for sx in [-1.0, 1.0]:
		_view.draw_line(Vector2(cx + sx * 26 * k, tube.position.y + 2), Vector2(cx + sx * 26 * k, tube.end.y - 2), Color(0.1, 0.12, 0.08), 2.0)
	var centered := absf(v) <= 0.15
	var bx := cx + v * (tube.size.x * 0.5 - 30 * k)
	var bub := Rect2(bx - 22 * k, tube.position.y + 3 * k, 44 * k, tube.size.y - 6 * k)
	MG.box(_view, bub, Color(0.35, 1.0, 0.4) if centered else Color(0.98, 1.0, 0.92), int(10 * k), 0, Color(0.1, 0.2, 0.1), 1)


## Kiikarinäkymä: kaksi pyöreää näkökenttää mustan maskin sisällä ja piiruasteikko (10 piirun välein, numerot 20:n välein).
func _draw_binoculars(s: Vector2, k: float) -> void:
	var c := s * 0.5
	var rad := s.y * 0.47
	var ca := c + Vector2(-rad * 0.42, 0)
	var cb := c + Vector2(rad * 0.42, 0)
	# Maski: musta kaikkialla paitsi kahden ympyrän alueella (monikulmio reunasta).
	var n := 48
	var outline := PackedVector2Array()
	for i in n + 1:
		var a := PI * 0.5 + PI * i / n
		outline.append(ca + Vector2(cos(a), sin(a)) * rad)
	for i in n + 1:
		var a := -PI * 0.5 + PI * i / n
		outline.append(cb + Vector2(cos(a), sin(a)) * rad)
	_mask(outline, s)
	var fpx := (s.y * 0.5) / tan(deg_to_rad(4.5) * 0.5)
	var pm := fpx * MIL  # px / piiru
	var col := Color(0.05, 0.05, 0.05, 0.9)
	var font := ThemeDB.fallback_font
	var y := c.y + 40 * k
	_view.draw_line(Vector2(c.x - 60 * pm, y), Vector2(c.x + 60 * pm, y), col, 2.0)
	for v in range(-60, 61, 10):
		var x := c.x + v * pm
		var hh := (16.0 if v % 20 == 0 else 9.0) * k
		_view.draw_line(Vector2(x, y - hh), Vector2(x, y + hh * 0.4), col, 2.0)
		if v % 20 == 0 and v != 0:
			_view.draw_string(font, Vector2(x - 12 * k, y - hh - 4 * k), str(absi(v)), HORIZONTAL_ALIGNMENT_CENTER, 24 * k, int(14 * k), col)
	for v in range(-30, 31, 10):
		_view.draw_line(Vector2(c.x - 6 * k, c.y + v * pm), Vector2(c.x + 6 * k, c.y + v * pm), col, 2.0)
	_view.draw_line(Vector2(c.x, c.y - 30 * pm), Vector2(c.x, y), col, 1.5)
	_view.draw_string(font, Vector2(c.x - 200 * k, s.y - 70 * k), "KIIKARI  (piiruasteikko)", HORIZONTAL_ALIGNMENT_CENTER, 400 * k, int(15 * k), Color(0.95, 0.9, 0.7))
	if _last_obs != "" and phase in ["havainto", "kasky", "ammunta"] and not _impacts.is_empty():
		_view.draw_string_outline(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), 6, Color.BLACK)
		_view.draw_string(font, Vector2(0, s.y - 96 * k), _last_obs, HORIZONTAL_ALIGNMENT_CENTER, s.x, int(22 * k), Color(1.0, 0.92, 0.6))


## Musta maski kiikarin näkökentän ympärille: reunan monikulmio (outline, myötäpäivään) yhdistetään ruudun kehykseen.
func _mask(outline: PackedVector2Array, s: Vector2) -> void:
	# Ylä- ja alapuolisko erikseen: kumpikin on yksinkertainen monikulmio ruudun reunasta näkökentän reunaan.
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for p in outline:
		if p.y <= s.y * 0.5 + 0.01:
			up.append(p)
		if p.y >= s.y * 0.5 - 0.01:
			dn.append(p)
	up = _sorted_x(up)
	dn = _sorted_x(dn)
	var poly_up := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, s.y * 0.5)])
	for i in range(up.size() - 1, -1, -1):
		poly_up.append(up[i])
	var poly_dn := PackedVector2Array([Vector2(0, s.y * 0.5), Vector2(0, s.y), Vector2(s.x, s.y), Vector2(s.x, s.y * 0.5)])
	for i in range(dn.size() - 1, -1, -1):
		poly_dn.append(dn[i])
	_view.draw_colored_polygon(poly_up, Color(0.01, 0.01, 0.01))
	_view.draw_colored_polygon(poly_dn, Color(0.01, 0.01, 0.01))


## Näkökentän reunan pisteet vasemmalta oikealle: ylä- tai alapuoliskon kaari (uloin piste kullakin x:llä).
func _sorted_x(pts: PackedVector2Array) -> PackedVector2Array:
	var arr := Array(pts)
	arr.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return PackedVector2Array(arr)


func _draw_rike(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.18, s.y - 250 * k, s.x * 0.64, 120 * k)  # alhaalla: vääpelin kupla jää näkyviin
	MG.box(_view, r, Color(0.55, 0.04, 0.03, 0.92), int(14 * k), int(6 * k), Color(1.0, 0.85, 0.3), 3)
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "SEIS! AMMUNTA KESKEYTETTY", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(38 * k), Color(1, 0.97, 0.9))
	var ls := _wrap_lines("%s. Tulitoiminnan valvoja tulee paikalle: harjoitus hylätään, maine −." % _rike, r.size.x - 40 * k, int(17 * k))
	for i in ls.size():
		_view.draw_string(font, r.position + Vector2(0, (84 + i * 22) * k), ls[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(1, 0.9, 0.75))


func _draw_result(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.2, s.y * 0.08, s.x * 0.6, (250 + 28 * mini(maxi(_results.size(), 1) + (1 if role == "suuntaaja" else 0), 5)) * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.92), int(14 * k), int(6 * k), Color(0.9, 0.8, 0.4), 3)
	_view.draw_string(font, r.position + Vector2(0, 46 * k), "KERTAUSHARJOITUS: %s" % _role_name(role).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(26 * k), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 90 * k), "Arvosana: %s  (%d / 100)" % [grade(), int(score())], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(30 * k),
		Color(0.6, 1.0, 0.55) if grade() in ["Kiitettävä", "Hyvä", "Tyydyttävä"] else Color(1.0, 0.6, 0.5))
	var y := r.position.y + 132 * k
	for i in _results.size():
		var res: Dictionary = _results[i]
		var line := "Maali %d (%s): %d laukausta, %d s%s" % [i + 1, TARGETS[i].id, res.shots, int(res.time), ", ammukset loppu" if res.out else ""]
		if role == "johtaja":
			line += ", %d p" % int(res.pts)
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.95, 0.94, 0.88))
		y += 28 * k
	if role == "suuntaaja":
		var parts: Array = []
		for l in _layings:
			parts.append(str(int(l.pts)))
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), "Suuntaukset: " + ", ".join(parts) + " p", HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.95, 0.94, 0.88))
		y += 28 * k
	var rew := reward_text()
	_view.draw_string(font, Vector2(r.position.x + 30 * k, y + 8 * k), rew, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60 * k, int(17 * k), Color(1.0, 0.9, 0.55))
	var cl := _wrap_lines("%s: \"%s Kuulosuojaimet pois ja putki puhtaaksi, sitte saa hernekeittoa.\"" % [NPC_NAMES.valvoja, COMMENTS[grade()]],
		r.size.x - 60 * k, int(17 * k))
	for j in cl.size():
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y + (40 + j * 23) * k), cl[j], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.85, 0.95, 1.0))


## Palkintorivi (main.gd kirjaa saman: _on_kranaatinheitin_finished).
func reward_text() -> String:
	var g := grade()
	if g == "Hylätty":
		return "Ei palkkaa. Maine −2."
	var pay := 20 if g == "Kiitettävä" else 15
	var fame := 5 if g == "Kiitettävä" else 3 if g in ["Hyvä", "Tyydyttävä"] else 0
	return "Reserviläispalkka %d €, maine +%d. Varusteet palautetaan varusvarastoon." % [pay, fame]
