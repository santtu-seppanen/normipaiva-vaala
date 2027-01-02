extends CanvasLayer
## Rynnäkkökivääriammunnan kertausharjoitus (Kainuun prikaati, Hoikankangas; main.gd _start_ammunta). Oma 3D-lavastus
## SubViewportissa (CLAUDE.md malli 2): ampumarata kuten varuskunnan radalla KASARMI 1:n takana (retki_varuskunta.gd
## _build_rata): hiekkakenttä, ampumapaikat 300, 150 ja 50 metrissä, maalialue esikuvan (käyttäjän kuva, 2026-12-15)
## mukaan: hiekkainen taustavalli, puinen palkkikehikko ratanumeroineen (vuorotellen musta ja valkoinen kyltti), valkoiset
## paperitaulut vaaleissa puukehyksissä metallijalkojen päällä (musta keskiö, renkaat ja tähtäysviivat).
## Kulku: varustus (vääpelin INTRO, M91-puku, kypärä ja kuulosuojaimet),
## sitten kolme tulitehtävää: 300 m makuulta, 150 m makuulta ja 50 m pystystä, kukin viisi laukausta. Komennot: PAIKOILLENNE,
## LATAA, TULTA, LOPETA TULI. Tähtäys RK 62:n diopterin ja jyvän läpi (jyvä 3D:nä kameran edessä, diopterin reikä
## ruudulla), hengitys ja käden huojunta, Välilyönti pidättää hengitystä, sivutuuli siirtää osumaa (liput radan varrella).
## Vääpeli katsoo osumat kaukoputkella ("kasi, kello kolmessa"). Sarjan jälkeen "Taululle!": osumat taulussa yksi kerrallaan
## ja pisteet. Tehtävien välissä ruotu, lopuksi loppuruotu: hyvästä ammunnasta mitali rintaan,
## huonosta (ohi ammuttu) huuti. Turvallisuusrikkeet (laukaus ilman kuulosuojaimia, laukaus ennen TULTA-komentoa tai
## LOPETA TULI -komennon jälkeen) keskeyttävät.
## Akselit: taulut z = -TAULU_Z, ampumalinja kulloisenkin tehtävän matkan päässä (_line), -Z = ampumasuunta ja hahmojen etu.
## finished(r): {quit, rike, grade, pass, score, mitali, completed}.

signal finished(r: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Looks := preload("res://scripts/looks.gd")
const Sotilas := preload("res://scripts/sotilas.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Ampumarata := preload("res://scripts/ampumarata.gd")
const Forest := preload("res://scripts/forest.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
## Peliohjaimen poikkeukset (syote.gd): vasen tatti on portaaton.
const OHJAIN := {"analogi": true}

const GROUND_LAYER := 16  # terrain.gd COLLISION_LAYER (Asento.solids tarkistaa maan tällä kerroksella)
const VALLI_GL := 0.76  # maalialueen pintojen himmennys OpenGL:llä (selain)
const METSA_X := 230.0  # metsän puolileveys radan keskeltä
const TAULU_Z := 300.0  # taulujen etäisyys 300 m:n ampumapaikalta
const RATA_DX := Ampumarata.RATA_DX
const RADAT := Ampumarata.RADAT
const OMA_RATA := 5  # pelaajan rata
const PAPER_W := Ampumarata.PAPER_W
const PAPER_H := Ampumarata.PAPER_H
const RING := Ampumarata.RING
const BLACK_R := Ampumarata.BLACK_R
const TAULU_Y := Ampumarata.TAULU_Y
## Tulitehtävät: matka, asento, laukaukset, tähtäinkuvan kuvakulma (astetta: kohde vähintään n. 40 px) ja huojunnan kerroin.
const TEHTAVAT := [
	{"m": 300.0, "asento": "makuu", "n": 5, "fov": 2.3, "huoj": 1.0, "nimi": "300 metriä makuulta"},
	{"m": 150.0, "asento": "makuu", "n": 5, "fov": 3.8, "huoj": 1.0, "nimi": "150 metriä makuulta"},
	{"m": 50.0, "asento": "pysty", "n": 5, "fov": 8.5, "huoj": 2.6, "nimi": "50 metriä pystystä"},
]
## Sivutuulen siirtymä (m) metriä sekunnissa kohden matkan mukaan (pelin arvio 7,62 × 39:lle).
const TUULI_K := {300.0: 0.08, 150.0: 0.02, 50.0: 0.002}
const NPC_NAMES := {"a1": "Huotari", "a2": "Pasanen", "a3": "Korhonen", "valvoja": "Vääpeli Kyllönen"}
const RESERVISTS := {
	"a1": {"skin": Color(1.0, 0.86, 0.76), "hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.65, 0.4), "height": 1.76, "belly": 0.5, "beard": false},
	"a2": {"skin": Color(0.93, 0.76, 0.66), "hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.86, "belly": 0.7, "beard": true},
	"a3": {"skin": Color(0.98, 0.82, 0.72), "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.4, 0.25), "height": 1.72, "belly": 0.2, "beard": false},
	"valvoja": {"skin": Color(0.9, 0.72, 0.62), "hair": "Hair_Buzzed", "iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "height": 1.8, "belly": 0.9, "beard": false},
}
const RADAT_NPC := {"a1": 3, "a2": 4, "a3": 6}
## Vääpeli ampumalinjan takana pelaajan radan vasemmalla (linjan avaruus).
const VALVOJA_AT := Vector3(-0.2, 0, 2.6)
const PELAAJA_VARUSTUS := Vector3(-1.25, 0, 2.3)  # varustuksessa vääpelin edessä
const INTRO := [
	"Tervetuloa kertaukseen! Kertaus on kuin luokkakokous, mutta kypärä päässä.",
	"Varusvarastosta: M91-maastopuku, kypärä ja kuulosuojaimet. Takasin ne tuuaan, ei oo lahja.",
	"Suojaimet päähän ennen ku mikään paukkuu. Ilman niitä ei ammuta, ei edes Kainuussa.",
]
const role := "ampuja"  # pelaajan hahmon avain (ruodut ja kamerat)

var drunk := 0.0  # käden huojunta (main.gd _hand_shake)
var auto := false  # testi: ei Input-lukua
var alone := false  # /sota (main.gd _sota_start): pelkkä harjoitus ilman pelimaailmaa, lopetus ja loppu aloittavat alusta
var rng := RandomNumberGenerator.new()
var force_wind := INF  # testi: tuuli (m/s), INF = arvotaan

var _vp: SubViewport
var _stage: Node3D
var _line: Node3D  # ampumalinja (hahmot ja vääpeli sen lapsina)
var _cam: Camera3D
var _view: Control
var _keys: Control
var _people := {}
var _guns := {}  # hahmon avain -> RK 62
var _muffs: Node3D
var _papers: Array = []  # rata (1..) -> paperin solmu (indeksi rata - 1)
var _holes: Array = []  # pelaajan taulun reiät tässä sarjassa (solmut)
var _flags: Array = []
var _sight: Node3D  # jyvä ja suojarengas kameran edessä
var _puffs: Array = []
var _t := 0.0
var _seq: Array = []
var _bubbles: Array = []
var _note := ""
var _note_t := 0.0
var _shake := 0.0
var phase := "varustus"
var _line_i := 0
var _done := false
var _cam_mode := "wide"
var _cam_eye := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 46.0
var _wear_muffs := false
var _uniform := false
var _rike := ""
var _bubble_rects: Array = []

# Tehtävä ja tähtäys.
var tehtava := 0
var wind := 0.0  # m/s, + = vasemmalta oikealle (osuma siirtyy +X)
const HIIRI := 0.008  # mrad/px: hiirellä tähtäys
var _hiiri := Vector2.ZERO  # hiiren liike edellisen ruudun jälkeen (px)
var aim := Vector2.ZERO  # tähtäyspiste taulun keskeltä (mrad, +x oikealle, +y ylös)
var sway := Vector2.ZERO  # huojunta (mrad)
var hold := false  # hengitys pidätetty
var hold_t := 0.0
var _recover := 0.0  # hengästys pidätyksen jälkeen (s)
var _breath := 0.0
var _jerk_t := 0.0  # aikaa viimeisestä tähtäysliikkeestä (s)
var _kick := 0.0  # rekyyli (mrad ylös, palautuu)
var ladattu := false
var shots: Array = []  # tämän tehtävän laukaukset: {"p": Vector2 (m taulun keskeltä), "ring": int}
var results: Array = []  # per tehtävä: {"rings": [..], "sum": int}
var _noise := FastNoiseLite.new()
var _taulu_shown := 0
var _cut_id := 0
var _ruotu_id := 0
var _mitali := ""


func _ready() -> void:
	add_to_group("minipeli")
	CamCtl.free_mouse = false
	Syote.hiiri_peliin(self, true)  # hiiri tähtää, vasen laukaisee ja oikea pidättää hengitystä
	layer = 7
	if rng.seed == 0:
		rng.randomize()
	_noise.frequency = 0.35
	_noise.seed = rng.randi()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.world_3d = World3D.new()  # oma maailma: pelin aurinko, sumu ja maasto eivät näy lavastuksessa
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
	_keys.oma_hiiri = {"interact": "Hiiri vasen", "jump": "Hiiri oikea"}
	add_child(_keys)
	_build_world()
	_line = Node3D.new()
	_stage.add_child(_line)
	_line.position = Vector3(0, 0, -(TAULU_Z - float(TEHTAVAT[0].m)))
	_build_people()
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_stage.add_child(_cam)
	_cam.current = true
	_build_sight()
	_set_cam("wide")
	_say("valvoja", INTRO[0])


# --- Lavastus -------------------------------------------------------------------------------------------------------

## Ampumarata: taivas, aurinko, hiekkakenttä ampumapaikoilla ja maalialueella, nurmi välissä, mäntymetsä sivuilla, taustavalli,
## palkkikehikko ratanumeroineen, taulut, tuulilippuja ja ampumapaikkojen merkit (300, 150, 50 m).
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
	env.fog_density = 0.00025
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -25, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.95, 0.86)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# OpenGL (selain) lisää varjostavan valon sRGB-arvona taivaan valon päälle: sama aurinko polttaisi hiekan valkoiseksi ja nurmen
		# neonvihreäksi. Arvot laskettu niin, että varjoton hiekka on samanvärinen kuin lineaarisella summalla.
		sun.light_energy = 0.32
		sun.light_color = Color(1.0, 0.76, 0.58)  # lineaarisena (1; 0,54; 0,30)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	_stage.add_child(sun)
	# Maa: hiekka ampumapaikoilla ja maalialueella, nurmi välissä; sivuilla kangas.
	var w := RADAT * RATA_DX + 12.0
	var maa := func(koko: Vector3, p: Vector3, va: Color, vb: Color, k: float) -> void:
		B.mesh(_stage, B.boxm(koko), p, va).material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": va, "color_b": vb, "scale": k, "bump": 0.35})
	maa.call(Vector3(METSA_X * 2.0 + 60.0, 0.2, 800), Vector3(0, -0.1, -150), Color(0.25, 0.29, 0.15), Color(0.42, 0.40, 0.26), 0.16)  # kangasmetsän pohja
	maa.call(Vector3(w, 0.02, TAULU_Z + 20.0), Vector3(0, 0.0, -TAULU_Z * 0.5 + 5.0), Color(0.355, 0.43, 0.21), Color(0.43, 0.49, 0.26), 0.12)
	for m: float in [300.0, 150.0, 50.0]:
		var ap := Node3D.new()
		ap.position = Vector3(0, 0, -(TAULU_Z - m))
		_stage.add_child(ap)
		Ampumarata.ampumapaikka(ap, int(m))
	var floor_body := StaticBody3D.new()  # ampumapaikkojen maa (läpimenotarkistus: vartalo, kyynärpäät ja varpaat)
	floor_body.collision_layer = GROUND_LAYER
	floor_body.collision_mask = 0
	floor_body.add_child(B.box_shape(Vector3(w, 1, TAULU_Z + 30.0), Vector3(0, -0.5, -TAULU_Z * 0.5 + 10.0)))
	_stage.add_child(floor_body)
	var ma := Node3D.new()
	ma.position = Vector3(0, 0, -TAULU_Z)
	_stage.add_child(ma)
	_papers = Ampumarata.maalialue(ma)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Valli on kallellaan aurinkoon päin: OpenGL:n sRGB-summa (aurinko + taivas) polttaa sen puhki, joten pinnat ovat tummemmat.
		for mi: MeshInstance3D in ma.find_children("*", "MeshInstance3D", true, false):
			var m := mi.material_override as StandardMaterial3D
			if m and not mi in _papers and mi.mesh is not QuadMesh:
				m = m.duplicate()
				m.albedo_color = Color(m.albedo_color.r * VALLI_GL, m.albedo_color.g * VALLI_GL, m.albedo_color.b * VALLI_GL)
				mi.material_override = m
	_build_forest()
	for z: float in [-60.0, -170.0, -260.0]:  # tuulilippuja radan reunoilla
		for sx: float in [-1.0, 1.0]:
			_flags.append(_tuulilippu(Vector3(sx * (w * 0.5 + 1.5), 0, z)))
	# Punainen lippu ampumapaikalla (ammunta käynnissä) ja ampumaradan kyltti.
	var pole := Vector3(-w * 0.5 - 2.5, 0, 4.0)
	B.mesh(_stage, B.cyl(0.04, 0.05, 6.0, 8), pole + Vector3(0, 3.0, 0), Color(0.85, 0.85, 0.82))
	B.mesh(_stage, B.boxm(Vector3(1.2, 0.8, 0.02)), pole + Vector3(0.62, 5.5, 0), Color(0.85, 0.08, 0.06))
	var kyltti := B.sign_plate(_stage, "AMPUMARATA\nAMMUNTA KÄYNNISSÄ, PUNAINEN LIPPU", Color(0.85, 0.08, 0.06), Color(0.98, 0.97, 0.94), 0.3,
			54, Color(0.97, 0.96, 0.93), "lihava", {"otsikko": true})
	kyltti.position = Vector3(w * 0.5 + 2.0, 1.4, 3.0)
	kyltti.rotation.y = -0.5
	for sx in [-0.5, 0.5]:
		B.mesh(_stage, B.cyl(0.05, 0.05, 1.7, 8), Vector3(w * 0.5 + 2.0, 0.85, 3.0) + Vector3(cos(0.5), 0, sin(0.5)) * sx * (float(kyltti.get_meta("width")) - 0.2) + Vector3(0, 0, -0.03), Color(0.42, 0.32, 0.2))


static func _rata_x(r: int) -> float:
	return Ampumarata.rata_x(r)


## Mäntymetsä radan molemmin puolin (ei radalle eikä vallin eteen): pelin yhteiset puumallit (forest.gd), seassa kuusia ja koivuja.
func _build_forest() -> void:
	var puut: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 6213
	var half := RADAT * RATA_DX * 0.5 + 9.0
	var tries := 0
	while puut.size() < 1100 and tries < 9000:
		tries += 1
		var reuna := tries % 3 == 0  # tiheämpi reuna radan molemmin puolin
		var p := Vector3(r.randf_range(-METSA_X, METSA_X), -0.05, r.randf_range(-420.0, 60.0))
		if reuna:
			p.x = (half + pow(r.randf(), 1.6) * 30.0) * (1.0 if r.randf() < 0.5 else -1.0)
		elif tries % 7 == 0:  # metsän reuna ampumapaikkojen takana
			p = Vector3(r.randf_range(-half - 30.0, half + 30.0), -0.05, 26.0 + pow(r.randf(), 1.5) * 34.0)
		if absf(p.x) < half and p.z > -TAULU_Z - 24.0 and p.z < 26.0:
			continue
		if absf(p.x) < half + 6.0 and p.z > -12.0 and p.z < 26.0:
			continue
		var a := r.randf()
		var sp: int = Forest.PINE if a < 0.86 else (Forest.SPRUCE if a < 0.94 else Forest.BIRCH)
		puut.append({"pos": p, "h": r.randf_range(14.0, 21.0) if sp == Forest.PINE else r.randf_range(6.0, 13.0), "sp": sp})
	for i in 260:  # taimikkoa ja pajukkoa metsän reunassa
		var p := Vector3((half + r.randf_range(-1.0, 7.0)) * (1.0 if r.randf() < 0.5 else -1.0), -0.05, r.randf_range(-TAULU_Z - 20.0, 30.0))
		if i % 4 == 0:
			p = Vector3(r.randf_range(-half - 8.0, half + 8.0), -0.05, r.randf_range(24.0, 32.0))
		if p.z > -14.0 and p.z < 22.0 and absf(p.x) < half + 6.0:
			continue
		var pensas := r.randf() < 0.5
		puut.append({"pos": p, "h": r.randf_range(0.9, 1.9) if pensas else r.randf_range(1.2, 3.4), "sp": Forest.BUSH if pensas else (Forest.PINE if r.randf() < 0.6 else Forest.SPRUCE)})
		if pensas:
			puut[-1].pos.y -= float(puut[-1].h) * 0.32  # lehvistö alkaa maasta eikä rungon päästä
	var f := Forest.new()
	f.name = "Metsa"
	f.process_priority = 10  # oma maailma: tarkkuustason katsojan paikka tästä kamerasta, ei pelikartan metsästä
	_stage.add_child(f)
	f.load_list(puut, 6213, 80.0)


## Tuulilippu (kartiopussi tangossa): pussin suunta ja täyteys tuulen mukaan (_step_flags).
func _tuulilippu(at: Vector3) -> Node3D:
	B.mesh(_stage, B.cyl(0.03, 0.04, 3.2, 8), at + Vector3(0, 1.6, 0), Color(0.9, 0.9, 0.88))
	var sock := Node3D.new()
	sock.position = at + Vector3(0, 3.1, 0)
	_stage.add_child(sock)
	for i in 4:
		var seg := B.mesh(sock, B.cyl(0.14 - i * 0.025, 0.16 - i * 0.025, 0.22, 10), Vector3(0, 0, 0), Color(0.95, 0.45, 0.1) if i % 2 == 0 else Color(0.97, 0.97, 0.95))
		seg.rotation.z = PI / 2.0
		seg.position = Vector3(0.11 + i * 0.22, 0, 0)
	return sock


func _step_flags() -> void:
	for f: Node3D in _flags:
		var s := clampf(absf(wind) / 3.0, 0.15, 1.0)
		f.rotation = Vector3(0, 0 if wind >= 0.0 else PI, -(1.0 - s) * 1.3 + sin(_t * 3.1 + f.position.z) * 0.06)


# --- Hahmot ---------------------------------------------------------------------------------------------------------

func _look(r: String, uniform := true) -> Dictionary:
	if r == role and not uniform:
		return Looks.player()  # oma asu ennen varusvarastoa
	var base: Dictionary = RESERVISTS.get(r, RESERVISTS.a1).duplicate()
	if r in ["a1", "a2", "a3"]:
		base["kuka"] = String(NPC_NAMES[r]).to_lower()  # nimetyt reserviläiset (Huotari, Pasanen, Korhonen) saavat kasvot (ilmeet.gd)
	elif r == "valvoja":
		base["kuka"] = "kyllonen"  # vääpeli Kyllönen puhuu loppuruodun lähikuvassa
	if r == role:
		base = {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75,
			"sag": 1.0}
		base.merge(Looks.PLAYER_PARTA, true)
	return Sotilas.look(base)


func _build_people() -> void:
	for r: String in ["a1", "a2", "a3", "valvoja", role]:
		_spawn(r)


func _spawn(r: String) -> void:
	if _people.has(r):
		_people[r].queue_free()
	var mine := r == role
	var ch: Node3D = Looks.make(_line, _look(r, _uniform or not mine))
	ch.name = r
	ch.set_meta("rooli", r)
	_people[r] = ch
	if not mine or _uniform:
		var mf := Sotilas.dress(ch, true, true)
		if mine:
			_muffs = mf
			mf.visible = _wear_muffs
	if r == "valvoja":
		ch.position = VALVOJA_AT
		ch.rotation.y = 0.35
	elif mine and phase == "varustus":
		ch.position = PELAAJA_VARUSTUS
		ch.rotation.y = 0.98 + PI
	else:
		_stand_at_lane(ch, r)
	ch.play.call_deferred("Idle", 0.0)
	if r != "valvoja" and (not mine or _uniform):
		var g := Sotilas.rk62()
		_line.add_child(g)
		_guns[r] = g
		_carry(r)
	if mine:
		_oma_kerros.call_deferred(ch)


## Oma hahmo ja oma kivääri kerrokselle OMA_KERROS: tähtäinkamera ei piirrä niitä (kamera on kypärän ja diopterin kohdalla),
## jyvä näkyy kameran omana lapsena (_build_sight).
const OMA_KERROS := 1 << 11


func _oma_kerros(ch: Node3D) -> void:
	for n: Node in [ch, _guns.get(role)]:
		if n != null and is_instance_valid(n):
			_set_layer(n)


func _set_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = OMA_KERROS
	for c in n.get_children():
		_set_layer(c)


func _lane(r: String) -> int:
	return OMA_RATA if r == role else int(RADAT_NPC.get(r, 1))


## Seisoo oman radan ampumapaikan takana kasvot tauluille.
func _stand_at_lane(ch: Node3D, r: String) -> void:
	ch.rotation = Vector3.ZERO
	ch.position = Vector3(_rata_x(_lane(r)), 0, 1.4)
	ch.clear_overrides()
	ch.clear_ik()


## Kivääri olalla hihnassa (ruotu, siirtymä): selässä piippu ylös vinosti.
func _carry(r: String) -> void:
	var g: Node3D = _guns.get(r)
	var ch: Node3D = _people.get(r)
	if g == null or ch == null:
		return
	g.set_meta("kanto", true)
	g.visible = true


## Kantokivääri seuraa selkää (ruudun lopussa luiden päivityksen jälkeen): piippu ylöspäin oikean olan takana.
func _place_carried() -> void:
	for r: String in _guns:
		var g: Node3D = _guns[r]
		if not g.get_meta("kanto", false):
			continue
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		var back := ch.global_basis.z.normalized()
		var up := ch.global_basis.y.normalized()
		var right := ch.global_basis.x.normalized()
		var sh := ch.to_global(ch.bone_position("spine_03"))
		var at := sh + back * 0.17 + right * 0.06
		var dirv := (up * 0.92 - right * 0.38).normalized()  # piippu ylös vasemmalle
		var z := -dirv
		var x := back.cross(z).normalized()
		g.global_transform = Transform3D(Basis(x, z.cross(x), z), at - dirv * 0.1)


## Makuulle omalle radalle: jalat ampumapaikan takaosassa, pää tauluja kohti, kivääri silmän eteen.
func _prone(r: String) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null:
		return
	ch.clear_ik()
	ch.clear_overrides()
	Sotilas.prone(ch, Vector3(_rata_x(_lane(r)) + 0.12, 0, 1.55), 0.0)
	var g: Node3D = _guns.get(r)
	if g != null:
		g.set_meta("kanto", false)
	ch.set_meta("asento", "makuu")
	ch.set_meta("poskituki", false)


## Pystyasento (50 m): vartalo käännetty 50° oikealle, pää kääntyy tauluille, kivääri poskella.
const PYSTY_KAANTO := 0.87


func _standing(r: String) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null:
		return
	ch.clear_ik()
	ch.clear_overrides()
	ch.rotation = Vector3(0, -PYSTY_KAANTO, 0)
	ch.position = Vector3(_rata_x(_lane(r)), 0, 0.4)
	ch.play("Idle", 0.0, 0.0)
	# Pää kääntyy tauluille (kaula ja pää yhteensä n. vartalon käännön verran) ja kallistuu oikealle poskelle perää
	# vasten, hieman eteen. Yhdistetty kierto per luu (set_override pitää yhden kierron luuta kohden).
	_ovr(ch, "spine_03", Basis(Vector3.RIGHT, 0.12))  # yläselkä hieman eteen kiväärin taakse
	_ovr(ch, "neck_01", Basis(Vector3.UP, PYSTY_KAANTO * 0.5) * Basis(Vector3.FORWARD, -0.3) * Basis(Vector3.RIGHT, 0.15))
	_ovr(ch, "Head", Basis(Vector3.UP, PYSTY_KAANTO * 0.45) * Basis(Vector3.FORWARD, -0.25) * Basis(Vector3.RIGHT, 0.2))
	var g: Node3D = _guns.get(r)
	if g != null:
		g.set_meta("kanto", false)
	ch.set_meta("asento", "pysty")
	ch.set_meta("poskituki", false)


## Luun kierto yhdistettynä (akseli ja kulma Basisista).
static func _ovr(ch: Node3D, bone: String, b: Basis) -> void:
	var q := b.get_rotation_quaternion()
	var ang := q.get_angle()
	if ang > 0.0001:
		ch.set_override(bone, q.get_axis(), ang)


## Kiväärit ampuma-asennossa: perä oikean olan kuopassa (olkanivelestä sisään ja eteen), piippu kohti oman radan taulua
## (pelaajalla tähtäys, huojunta ja rekyyli). Silmä (tähtäinkamera) on tähtäyslinjalla diopterin takana (meta "silma").
func _aim_guns() -> void:
	for r: String in _guns:
		var g: Node3D = _guns[r]
		var ch: Node3D = _people.get(r)
		if g.get_meta("kanto", false) or ch == null or not ch.has_meta("asento"):
			continue
		var uusi: bool = not ch.get_meta("poskituki", false)
		if uusi:
			ch.set_meta("pera_siirto", Vector3.ZERO)
			ch.refresh_pose()  # olkapää oikealle paikalleen ennen perän sijoitusta
		# Pystyssä perä nousee olkakuopan yläosaan (kyynärpää ylhäällä), makuulla olan eteen; pää painuu perälle.
		var nosto := 0.1 if ch.get_meta("asento", "") == "pysty" else 0.05
		var anchor := ch.to_global(ch.bone_position("upperarm_r") + Vector3(-0.07, nosto, -0.07)) + (ch.get_meta("pera_siirto", Vector3.ZERO) as Vector3)
		var tgt := Vector3(_rata_x(_lane(r)), TAULU_Y, -TAULU_Z)
		var d := (tgt - anchor).normalized()
		if r == role:
			d = _aim_dir(anchor)
		var z := -d
		var x := Vector3.UP.cross(z).normalized()
		var bs := Basis(x, z.cross(x), z)
		var kick := _kick * 0.004 if r == role else 0.0
		bs = bs.rotated(x, kick)
		var origin := anchor - bs * Vector3(0, -0.08, 0.31)
		g.global_transform = Transform3D(bs, origin)
		g.set_meta("silma", origin + bs * Vector3(0, 0, 0.075))
		if uusi:  # kerran asentoa kohden: tähtäys liikuttaa asetta vain milliradiaaneja
			ch.set_meta("poskituki", true)
			Sotilas.poskituki(ch, g.get_meta("silma"), d)
			# Loppuero (vartalon mitat, kaulan nivelrajat) korjataan perän paikalla olkaa vasten, kuten oikea ampuja tekee.
			var ero: Vector3 = bs.inverse() * (Sotilas.silma(ch) - (g.get_meta("silma") as Vector3))
			var siirto := bs * Vector3(clampf(ero.x, -0.03, 0.03), clampf(ero.y, -0.06, 0.03), 0.0)
			ch.set_meta("pera_siirto", siirto)
			g.global_position += siirto
			g.set_meta("silma", (g.get_meta("silma") as Vector3) + siirto)
		Sotilas.aim_hands(ch, g)


## Silmän paikka (lavastuksen avaruus): ampuma-asennossa tähtäyslinjalla diopterin takana, muuten pään edessä.
func _eye(r: String) -> Vector3:
	var g: Node3D = _guns.get(r)
	if g != null and g.has_meta("silma") and not g.get_meta("kanto", false):
		return g.get_meta("silma")
	return head_eye(r)


## Oikean silmän paikka päästä: testi vertaa tätä tähtäyslinjaan (poskituki).
func head_eye(r: String) -> Vector3:
	return Sotilas.silma(_people[r])


## Tähtäyssuunta silmästä: taulun keskusta + tähtäys ja huojunta (mrad) + rekyyli.
func _aim_dir(eye: Vector3) -> Vector3:
	var tgt := Vector3(_rata_x(OMA_RATA), TAULU_Y, -TAULU_Z)
	var d := tgt - eye
	var dist := Vector2(d.x, d.z).length()
	var off := (aim + sway + Vector2(0, _kick)) * 0.001 * dist
	return (tgt + Vector3(off.x, off.y, 0) - eye).normalized()


## Jyvä ja suojarengas kameran lapsena tähtäinkuvassa (RK 62: tähtäinväli 0,47 m silmästä n. 0,55 m). Jyvän kärki kuvan
## keskellä. Jyvä on ohuempi kuin oikea (1,4 mm), jotta 300 m:n taulu näkyy sen vieressä.
func _build_sight() -> void:
	_sight = Node3D.new()
	_cam.add_child(_sight)
	var d := 0.55
	var metal := Color(0.05, 0.05, 0.05)
	B.mesh(_sight, B.cyl(0.0007, 0.0009, 0.03, 24), Vector3(0, -0.015, -d), metal)  # tappijyvä
	var suoja := TorusMesh.new()  # suojarengas: RK 62:ssa umpinainen
	suoja.inner_radius = 0.0094
	suoja.outer_radius = 0.0116
	suoja.rings = 96
	suoja.ring_segments = 12
	B.mesh(_sight, suoja, Vector3(0, -0.002, -d - 0.004), metal, Vector3(90, 0, 0))
	B.mesh(_sight, B.boxm(Vector3(0.03, 0.02, 0.02)), Vector3(0, -0.026, -d - 0.004), Color(0.1, 0.1, 0.1))  # jyvän jalka
	_sight.visible = false


# --- Kulku ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 2.2)
	_kick = maxf(0.0, _kick - delta * 9.0)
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
	_step_puffs(delta)
	_step_flags()
	_step_sway(delta)
	if not auto and not _done:
		_read_input(delta)
	if _done:
		return
	_aim_guns()
	_place_carried()
	_update_cam(delta)
	_update_hint()
	_view.queue_redraw()


func _say(r: String, text: String, t := 3.2) -> void:
	for b in _bubbles:
		if b[0] == r:
			_bubbles.erase(b)
			break
	_bubbles.append([r, text, t])
	if _bubbles.size() > 3:
		_bubbles.remove_at(0)
	var ch: Node3D = _people.get(r)
	Ilmeet.repliikki(ch, text)  # vääpelin, reserviläisten ja pelaajan suu liikkuu omasta kuplasta (ei Sfx.speak)
	if ch != null and r == "valvoja":
		ch.play("Idle_Talking", 0.2)


## Hiiri tähtää (oikea nappi = jump pidättää hengitystä ja hidastaa samalla hiirtä). Liike kootaan ruudun _read_input:lle.
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and phase == "ammunta" and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not get_tree().paused \
			and not Touch.active:
		var inv := -1.0 if Settings.get_v("invert_y") else 1.0
		_hiiri += CamCtl.liike(ev) * Vector2(1.0, inv) * float(Settings.get_v("mouse_sens_fps")) \
			* (0.5 if Syote.pohjassa("jump") or Input.is_action_pressed("sprint") else 1.0)


func _read_input(delta: float) -> void:
	if phase in ["taulu", "ruotu", "loppuruotu"]:  # E ohittaa, ei lopeta harjoitusta
		if Syote.painettu("interact"):
			advance()
		return
	if Lopetus.pyydetty(not phase in ["varustus", "tulos", "rike"]):
		_finish(true)
		return
	if Input.is_action_just_pressed("bell"):
		toggle_muffs()
	match phase:
		"varustus", "lataa", "tulos", "rike":
			if Syote.painettu("interact"):
				advance()
		"valmis", "lopeta":
			if Syote.painettu("interact"):
				shoot()  # ennen TULTA tai LOPETA TULI -komennon jälkeen: rike
		"ammunta":
			if _hiiri != Vector2.ZERO:
				_jerk_t = 0.0
				aim += Vector2(_hiiri.x, -_hiiri.y) * HIIRI * (1.0 + float(TEHTAVAT[tehtava].huoj) * 0.3)
				_hiiri = Vector2.ZERO
			var fine := 0.3 if Input.is_action_pressed("sprint") else 1.0
			var mv := Vector2(Input.get_axis("left", "right"), Input.get_axis("back", "forward"))
			if mv.length() > 0.01:
				_jerk_t = 0.0
			aim += mv * 2.2 * fine * delta * (1.0 + float(TEHTAVAT[tehtava].huoj) * 0.3)
			set_hold(Syote.pohjassa("jump"))
			if Syote.painettu("interact"):
				shoot()


## E: varustuksen repliikit, lataus, tulos ja rike; taulu ja ruodut ohitetaan.
func advance() -> void:
	match phase:
		"varustus":
			_line_i += 1
			if _line_i == 1:
				_uniform = true
				_spawn(role)
				Sfx.play("cloth", -2.0)
			if _line_i < INTRO.size():
				_say("valvoja", INTRO[_line_i], 6.0)
			else:
				_start_tehtava()
		"lataa":
			load_gun()
		"taulu":
			_end_taulu()
		"ruotu":
			_end_ruotu()
		"loppuruotu":
			_ruotu_id += 1  # keskeytä jäljellä olevat repliikit
			_show_result()
		"tulos", "rike":
			_finish(false)


func toggle_muffs() -> void:
	_wear_muffs = not _wear_muffs
	if _muffs != null and is_instance_valid(_muffs):
		_muffs.visible = _wear_muffs
	Sfx.play("cloth", -6.0, 1.2)


## Tulitehtävä alkaa: linja oikealle matkalle, PAIKOILLENNE (makuulle tai seisomaan), sitten LATAA.
func _start_tehtava() -> void:
	var t: Dictionary = TEHTAVAT[tehtava]
	_line.position = Vector3(0, 0, -(TAULU_Z - float(t.m)))
	shots.clear()
	for h in _holes:
		h.queue_free()
	_holes.clear()
	for r: String in ["a1", "a2", "a3", role]:
		var ch: Node3D = _people[r]
		_stand_at_lane(ch, r)
		ch.play("Idle", 0.2)
		_carry(r)
	var v: Node3D = _people.valvoja
	v.position = VALVOJA_AT
	v.rotation.y = 0.35
	wind = force_wind if force_wind != INF else snappedf(rng.randf_range(-3.0, 3.0), 0.5)
	aim = Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-4.0, 4.0)) * (300.0 / float(t.m)) * 0.5
	ladattu = false
	phase = "paikoillenne"
	_set_cam("wide")
	_say("valvoja", "Tulitehtävä %d: %s, %d laukausta. Ampujat, PAIKOILLENNE!" % [tehtava + 1, t.nimi, t.n], 4.0)
	_narrate("Tuuli: %s. Liput radan varrella näyttävät suunnan." % wind_text(), 6.0)
	_after(2.2, func() -> void:
		if _done:
			return
		for r: String in ["a1", "a2", "a3", role]:
			if t.asento == "makuu":
				_prone(r)
			else:
				_standing(r)
		Sfx.play("cloth", -4.0)
		phase = "lataa"
		_set_cam("ampuja")
		_say("valvoja", "LATAA!", 3.0))


func wind_text() -> String:
	if absf(wind) < 0.25:
		return "tyyntä"
	return "%s m/s %s" % [str(absf(wind)).replace(".", ","), "vasemmalta" if wind > 0.0 else "oikealta"]


## Lipas kiinni ja lataus: sitten vääpeli kysyy valmiutta ja antaa TULTA-käskyn.
func load_gun() -> void:
	if phase != "lataa":
		return
	ladattu = true
	Sfx.play("haulikko_lataus", 1.0)
	_after(0.25, func() -> void: Sfx.play("haulikko_lataus", -1.0))
	phase = "valmis"
	_after(1.2, func() -> void:
		if phase == "valmis":
			_say("valvoja", "Ampumavalmis? ...TULTA!", 3.0)
			_after(0.9, func() -> void:
				if phase == "valmis":
					phase = "ammunta"
					hold = false
					hold_t = 0.0
					_sight.visible = true
					_npc_fire_loop()))


## Hengityksen pidätys: huojunta pienenee, mutta yli 7 s pidätys alkaa vapista ja päästää hengen pois.
func set_hold(on: bool) -> void:
	if on and not hold and _recover <= 0.0:
		hold = true
		hold_t = 0.0
	elif not on and hold:
		hold = false
		_recover = clampf(hold_t * 0.35, 0.5, 2.5)


## Huojunta (mrad): hengitys pystysuunnassa, hidas kohina molempiin suuntiin, syke ja humala. Pystyasennossa moninkertainen.
func _step_sway(delta: float) -> void:
	if phase != "ammunta":
		sway = sway.lerp(Vector2.ZERO, minf(1.0, delta * 3.0))
		return
	var k: float = TEHTAVAT[tehtava].huoj
	_jerk_t += delta
	_recover = maxf(0.0, _recover - delta)
	if hold:
		hold_t += delta
		if hold_t > 9.0:
			set_hold(false)
	var bamp := 0.95
	if hold:
		bamp = 0.08 + maxf(0.0, hold_t - 7.0) * 0.4
	elif _recover > 0.0:
		bamp = 1.4
	_breath += delta * TAU / (3.0 if _recover > 0.0 else 4.2)
	var shaky := 1.0 + (maxf(0.0, hold_t - 6.0) * 0.8 if hold else 0.0)
	var n := Vector2(_noise.get_noise_1d(_t * 1.0), _noise.get_noise_1d(_t * 1.0 + 500.0)) * 0.6 * k * shaky
	var pulse := Vector2(0.0, sin(_t * TAU * 1.15) * 0.05 * k)
	var dr := Vector2(sin(_t * 1.7), cos(_t * 1.3)) * drunk * 2.0
	sway = Vector2(n.x, n.y + sin(_breath) * bamp * (0.6 + 0.4 * k)) + pulse + dr


## Laukaus: osuma tähtäyspisteestä (tähtäys + huojunta) + tuuli + hajonta (ase ja patruuna) + nykäisy, jos tähtäystä on
## juuri liikutettu. Vääpeli kertoo osuman kaukoputkesta. Ilman kuulosuojaimia tai luvatta = rike.
func shoot() -> void:
	if _done:
		return
	if phase in ["valmis", "lopeta"]:
		_rikos("Laukaus ilman tulikomentoa" if phase == "valmis" else "Laukaus LOPETA TULI -komennon jälkeen")
		return
	if phase != "ammunta":
		return
	if not _wear_muffs:
		_rikos("Laukaus ilman kuulosuojaimia")
		return
	var t: Dictionary = TEHTAVAT[tehtava]
	var m: float = t.m
	var mr := aim + sway
	var disp := Vector2(rng.randfn(0.0, 0.14), rng.randfn(0.0, 0.14))
	if _jerk_t < 0.2:
		disp += Vector2(rng.randfn(0.0, 0.35), rng.randfn(-0.2, 0.3))
	var p := (mr + disp) * 0.001 * m + Vector2(wind * float(TUULI_K[m]), 0.0)
	var ring := ring_of(p)
	shots.append({"p": p, "ring": ring})
	_kick = 7.0
	_shake = 0.25
	Sfx.play("haulikko", -1.0, 1.35)
	_muzzle_fx(role)
	_after(m / 715.0, func() -> void: _hole(p))
	var n := shots.size()
	print("RK laukaus %d/%d (%d m): osuma (%.3f, %.3f) m, %d" % [n, int(t.n), int(m), p.x, p.y, ring])
	_after(0.9, func() -> void:
		if phase in ["ammunta", "lopeta"]:
			_say("valvoja", _call_hit(p, ring), 2.6))
	if n >= int(t.n):
		phase = "lopeta"
		_sight.visible = false
		set_hold(false)
		_after(1.8, func() -> void:
			if phase == "lopeta":
				_say("valvoja", "LOPETA TULI! Varmista, lipas irti, tarkasta ase. Taululle!", 3.5)
				_after(2.4, _start_taulu))


## Rengas osumasta (m taulun keskeltä): 10 keskellä, 1 uloimmassa, 0 = ohi renkaista.
static func ring_of(p: Vector2) -> int:
	var r := p.length()
	if r >= 10.0 * RING:
		return 0
	return clampi(10 - int(floor(r / RING)), 1, 10)


## Vääpelin kaukoputkihavainto: "kasi, kello kolmessa" (suunta kellotauluna), "ohi" tai "kymppi!".
func _call_hit(p: Vector2, ring: int) -> String:
	const NIMET := ["Ohi taulusta", "Ykkönen", "Kakkonen", "Kolmonen", "Nelonen", "Vitonen", "Kutonen", "Seiska", "Kasi", "Ysi", "KYMPPI"]
	if ring == 10:
		return "KYMPPI! Lisää samaa."
	var a := atan2(p.x, p.y)
	var hour := int(roundf(fposmod(a, TAU) / TAU * 12.0))
	if hour == 0:
		hour = 12
	return "%s, kello %s." % [NIMET[ring], ["kahdessatoista", "yhdessä", "kahdessa", "kolmessa", "neljässä", "viidessä", "kuudessa",
		"seitsemässä", "kahdeksassa", "yhdeksässä", "kymmenessä", "yhdessätoista", "kahdessatoista"][hour]]


## Reikä paperiin (pieni musta kiekko, valkoisessa keskiössä vaalea reuna).
func _hole(p: Vector2) -> void:
	if absf(p.x) > PAPER_W * 0.5 or absf(p.y) > PAPER_H * 0.5:
		return
	var paper: MeshInstance3D = _papers[OMA_RATA - 1]
	var col := Color(0.92, 0.92, 0.9) if p.length() < BLACK_R else Color(0.03, 0.03, 0.03)
	var h := B.mesh(paper, B.cyl(0.0075, 0.0075, 0.002, 10), Vector3(p.x, p.y, 0.002), col)
	h.rotation.x = PI / 2.0
	_holes.append(h)


## Suuliekki ja savu piipun päässä.
func _muzzle_fx(r: String) -> void:
	var g: Node3D = _guns.get(r)
	if g == null:
		return
	var mz := g.to_global(Sotilas.MUZZLE)
	_puff(mz, Color(1.0, 0.75, 0.3, 0.95), 0.05, 0.07, 0.04, Vector3.ZERO, true)
	_puff(mz, Color(0.8, 0.8, 0.78, 0.45), 0.06, 1.2, 0.35, Vector3(0, 0.2, -0.3))


## Muut ampujat ampuvat omaan tahtiinsa, kunnes tuli lopetetaan.
func _npc_fire_loop() -> void:
	for r: String in ["a1", "a2", "a3"]:
		_npc_shot(r, rng.randf_range(1.5, 4.5), 5)


func _npc_shot(r: String, wait: float, left: int) -> void:
	_after(wait, func() -> void:
		if phase != "ammunta" or left <= 0:
			return
		Sfx.play("haulikko", -12.0, rng.randf_range(1.28, 1.42))
		_muzzle_fx(r)
		_npc_shot(r, rng.randf_range(3.0, 6.0), left - 1))


# --- Taululle: osumat ja pisteet -------------------------------------------------------------------------------------

func _start_taulu() -> void:
	if _done:
		return
	phase = "taulu"
	_cut_id += 1
	_taulu_shown = 0
	var rings: Array = []
	var sum := 0
	for s: Dictionary in shots:
		rings.append(int(s.ring))
		sum += int(s.ring)
	results.append({"rings": rings, "sum": sum, "m": TEHTAVAT[tehtava].m, "asento": TEHTAVAT[tehtava].asento})
	print("RK tehtävä %d: %s = %d" % [tehtava + 1, rings, sum])
	for h in _holes:
		h.visible = false
	_set_cam("taulu")
	var id := _cut_id
	for i in shots.size():
		_after(0.7 + i * 0.8, func() -> void:
			if id != _cut_id:
				return
			if i < _holes.size():
				pass
			_reveal(i))
	_after(0.9 + shots.size() * 0.8 + 2.4, func() -> void:
		if id == _cut_id and phase == "taulu":
			_end_taulu())


## Reiät näkyviin järjestyksessä (reiättömät = ohi taulusta).
func _reveal(i: int) -> void:
	_taulu_shown = i + 1
	var k := 0
	for j in shots.size():
		var p: Vector2 = shots[j].p
		if absf(p.x) > PAPER_W * 0.5 or absf(p.y) > PAPER_H * 0.5:
			continue
		if j <= i and k < _holes.size():
			_holes[k].visible = true
		k += 1
	Sfx.nappi("puhe")


func _end_taulu() -> void:
	if phase != "taulu" or _done:
		return
	_cut_id += 1
	for h in _holes:
		h.visible = true
	_taulu_shown = shots.size()
	tehtava += 1
	if tehtava >= TEHTAVAT.size():
		_after(0.3, _start_loppuruotu)
	else:
		_after(0.3, _start_ruotu)


func score() -> int:
	var s := 0
	for r: Dictionary in results:
		s += int(r.sum)
	return s


func max_score() -> int:
	var s := 0
	for t: Dictionary in TEHTAVAT:
		s += int(t.n) * 10
	return s


func grade() -> String:
	if _rike != "":
		return "Hylätty"
	var s := score()
	return "Kiitettävä" if s >= 120 else "Hyvä" if s >= 100 else "Tyydyttävä" if s >= 75 else "Uusinta ensi kertauksessa"


const COMMENTS := {
	"Kiitettävä": "Ei moitittavaa. Kainuussa osataan muutakin kuin odottaa bussia.",
	"Hyvä": "Hyvä! Ensi kertauksessa vähän tiiviimpi kasa, niin kerkiää hernekeitolle ensimmäisenä.",
	"Tyydyttävä": "Tyydyttävä. Taulu on vielä ehjä, ja niin oot säkin.",
	"Uusinta ensi kertauksessa": "Uusintaan. Ei se mitään, ensi kerralla on taas kypärä päässä ja sama taulu odottaa.",
	"Hylätty": "Ammunta hylätty. Turvallisuus ensin, sitten vasta paukut.",
}


func _show_result() -> void:
	phase = "tulos"
	_note_t = 0.0
	_set_cam("wide")
	_people.valvoja.position = VALVOJA_AT + Vector3(-1.0, 0, 0.2)
	_people.valvoja.rotation.y = 0.5
	_bubbles.clear()
	print("RK tulos: arvosana %s, pisteet %d/%d" % [grade(), score(), max_score()])
	Sfx.palaute("onnistuminen" if grade() != "Uusinta ensi kertauksessa" else "havio")


func _rikos(why: String) -> void:
	if _done or phase in ["rike", "tulos"]:
		return
	_rike = why
	phase = "rike"
	_note_t = 0.0
	_seq.clear()
	_sight.visible = false
	set_hold(false)
	Sfx.palaute("havio")
	_shake = 0.4
	var me: Node3D = _people[role]
	_people.valvoja.position = Vector3(me.position.x - 0.9, 0, 2.2)
	_people.valvoja.rotation.y = 0.4
	_people.valvoja.play("Idle_Talking", 0.2)
	var line := "Suojaimet päähän! Korvat on sulla vain kaks, eikä varusvarastossa oo uusia." if why.contains("kuulosuoj") else \
		"Kuka käski ampumaan? Täällä ammutaan käskystä, ei omasta päästä!"
	_say("valvoja", line, 99.0)
	_set_cam("rike")
	print("RK RIKE: " + why)


func _finish(quit: bool) -> void:
	if _done:
		return
	_done = true
	var g := grade()
	finished.emit({"quit": quit, "rike": _rike, "grade": g, "score": score(), "mitali": _mitali,
		"pass": not quit and _rike == "" and phase == "tulos" and g in ["Kiitettävä", "Hyvä", "Tyydyttävä"],
		"completed": not quit and phase == "tulos"})
	queue_free()


# --- Ruotu: harjoituksen johto puhuttaa ryhmän -------------------------------------------------------------------
## Jokaisen tulitehtävän jälkeen ryhmä nousee ja menee riviin ampumapaikan taakse, ja vääpeli sanoo sanottavansa; kolmannen
## jälkeen loppuruotu, jossa hyvin mennyt ammunta palkitaan mitalilla ja huono päättyy huutoon.
## Rivi on ampumalinjan takana hiekalla (linjan avaruus): hahmojen etusuunta on -Z, joten rivi kääntyy PI (kasvot +Z,
## vääpeliin päin) ja vääpeli 0 (kasvot riviin päin).
const RUOTU_Z := 5.2
const RUOTU_DX := 0.95
const RUOTU_VALVOJA := Vector3(0.0, 0.0, 7.6)
const RUOTU_LAHELLA := 1.15
const MITALI_RAJA := "Hyvä"
const MITALI_AT := Vector3(-0.085, 0.052, -0.016)
const MITALI_GAP := 0.85


func _ruotu_order() -> Array:
	return ["a1", "a2", "a3", role]


func _line_up() -> void:
	var order := _ruotu_order()
	for i in order.size():
		var ch: Node3D = _people.get(order[i])
		if ch == null:
			continue
		_release_hands(ch)
		ch.clear_overrides()
		ch.remove_meta("asento")
		ch.position = Vector3(_ruotu_x(i, order.size()), 0.0, RUOTU_Z)
		ch.rotation = Vector3(0, PI, 0)
		ch.play("Idle", 0.3)
		_carry(order[i])
	var v: Node3D = _people.get("valvoja")
	if v != null:
		_release_hands(v)
		v.position = RUOTU_VALVOJA
		v.rotation.y = 0.0
		v.play("Idle", 0.3)


func _last_pts() -> int:
	return int(results[-1].sum) if not results.is_empty() else 0


func _start_ruotu() -> void:
	if _done:
		return
	phase = "ruotu"
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_line_up()
	_set_cam("ruotu")
	var pts := _last_pts()
	var n: int = int(TEHTAVAT[tehtava - 1].n)
	var line := ""
	if pts >= n * 8:
		line = "Tulitehtävä %d: %d pistettä. Noin se tehdään, pojat." % [tehtava, pts]
	elif pts >= n * 5:
		line = "Tulitehtävä %d: %d pistettä. Menee, mutta ei kehuta vielä." % [tehtava, pts]
	else:
		line = "Tulitehtävä %d... %d pistettä. Ryhdistäytykää, tämä ei ole kalastusretki!" % [tehtava, pts]
	_say("valvoja", line, 99.0)
	_narrate("Ruotu: vääpeli puhuttaa ryhmän tulitehtävien välissä. Seuraavaksi %s." % TEHTAVAT[tehtava].nimi, 99.0)
	var id := _ruotu_id
	_after(5.0, func() -> void:
		if id == _ruotu_id and phase == "ruotu":
			_end_ruotu())


func _end_ruotu() -> void:
	if phase != "ruotu" or _done:
		return
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_start_tehtava()


## Harjoituksen päätös: ryhmä riviin, vääpeli astuu pelaajan eteen ja joko kiinnittää mitalin rintaan (arvosana
## vähintään MITALI_RAJA) tai huutaa niin että tukka pölisee. Lopuksi tulosruutu (_show_result). E ohittaa.
func _start_loppuruotu() -> void:
	if _done:
		return
	phase = "loppuruotu"
	_ruotu_id += 1
	_bubbles.clear()
	_note_t = 0.0
	_line_up()
	_set_cam("ruotu")
	var id := _ruotu_id
	var hyva := grade() in ["Kiitettävä", MITALI_RAJA]
	_say("valvoja", "Ammunta päättynyt! Ryhmä riviin, katse eteen.", 4.0)
	_narrate("Loppuruotu: harjoituksen johto puhuttaa ampujat.", 99.0)
	_after(2.6, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen()
		_set_cam("ruotu_lahi")
		if hyva:
			_mitali_seremonia(id)
		else:
			_huuti(id))


func _mitali_seremonia(id: int) -> void:
	_mitali = "ammunta"
	_say("valvoja", "Reserviläinen! Kertausharjoitus %s, %d pistettä. Mitali ammunnasta." % [grade().to_lower(), score()], 6.0)
	_after(1.8, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen(MITALI_GAP)  # kädenmitan päähän, muuten mitalia ei ylettyisi kiinnittämään
		var v: Node3D = _people.get("valvoja")
		if v != null:
			v.play("Interact", 0.2)
		_kiinnita_mitali()
		Sfx.palaute("onnistuminen"))
	_after(2.2, func() -> void:
		if id == _ruotu_id:
			_set_cam("ruotu_mitali"))
	_after(4.4, func() -> void:
		if id != _ruotu_id:
			return
		_valvoja_pelaajan_eteen()
		_set_cam("ruotu_lahi")
		_say("valvoja", "Kainuun prikaati kiittää. Hernekeittoa on, ja sinä saat ottaa ensimmäisenä.", 5.0))
	_after(8.0, func() -> void:
		if id == _ruotu_id:
			_show_result())


## Huuti: vääpeli astuu kiinni pelaajaan, huutaa isoilla kirjaimilla, kamera tärisee ja sylki lentää.
func _huuti(id: int) -> void:
	var huudot := [
		"MITÄ TÄMÄ OLI, RESERVILÄINEN?!",
		"MINÄ EN KUULE! KOVEMPAA!",
		"TAULU ON YHÄ EHJÄ JA NIIN OOT SÄKIN!",
	]
	_valvoja_pelaajan_eteen(RUOTU_LAHELLA)
	_set_cam("huuti")
	for i in huudot.size():
		_after(0.2 + i * 2.1, func() -> void:
			if id != _ruotu_id:
				return
			_say("valvoja", huudot[i], 2.4)
			_shake = 0.9
			Sfx.play("alert", -6.0, 1.3 + 0.1 * i)
			_sylki()
			var me: Node3D = _people.get(role)
			if me != null and i > 0:
				me.restart("Hit_Head", 0.08)
			_after(0.9, func() -> void:
				if id == _ruotu_id and me != null and phase == "loppuruotu":
					me.play("Idle", 0.25)))
	_after(0.2 + huudot.size() * 2.1 + 1.6, func() -> void:
		if id != _ruotu_id:
			return
		var me: Node3D = _people.get(role)
		if me != null:
			me.play("Idle", 0.3)
		_set_cam("ruotu_lahi")
		_say("valvoja", "Ei mitalia tällä kertaa. Ase puhtaaksi ja ensi kertauksessa uudestaan.", 4.0))
	_after(0.2 + huudot.size() * 2.1 + 5.0, func() -> void:
		if id == _ruotu_id:
			_show_result())


# --- Kamera ---------------------------------------------------------------------------------------------------------

func _set_cam(mode: String) -> void:
	_cam_mode = mode
	match mode:
		"wide":  # ampumalinja takaviistosta: ampujat, vääpeli ja rata tauluineen
			var pts: Array = []
			for r: String in _people:
				var ch: Node3D = _people[r]
				pts.append(ch.global_position)
				pts.append(ch.global_position + Vector3(0, 1.9, 0))
			_fit(Vector3(0.55, 0.55, 1.0), _line.global_position + Vector3(0.6, 0.8, 0.4), pts, 0.8, 46.0, true)
		"ampuja":  # oma ampuja sivulta takaa, taulurivi taustalla
			var me: Node3D = _people[role]
			var p := _eye(role)
			var pts := [p + Vector3(0, 0.25, 0), p + Vector3(0, -0.45, 0), p + Vector3(0.0, 0.0, -0.7), me.global_position + Vector3(0, 0, 0.2)]
			_fit(Vector3(1.0, 0.45, 0.9), p + Vector3(0, -0.15, 0.2), pts, 0.55, 40.0, true, 0.8, 6.0)
		"ruotu":
			_fit(Vector3(1.0, 0.42, 0.75), _ruotu_keskus(), _ruotu_points(), 0.78, 42.0, true)
		"ruotu_lahi":
			_fit(Vector3(1.0, 0.16, 0.06), _ruotu_parin_keskus(), _ruotu_parin_pisteet(), 0.86, 38.0, true)
		"huuti":
			var mh := _ruotu_paa(role)
			var vh := _ruotu_paa("valvoja")
			var taakse := (vh - mh).normalized()
			var sivu := taakse.cross(Vector3.UP).normalized()
			_cam_eye = vh + taakse * 0.26 + sivu * 0.52 + Vector3(0, 0.07, 0)
			_cam_look = mh
			_cam_fov = 42.0
		"ruotu_mitali":
			var mp := _mitali_pos()
			_fit(Vector3(1.0, 0.12, 0.8), mp, [mp + Vector3(0, 0.16, 0), mp - Vector3(0, 0.16, 0),
				mp + Vector3(0.16, 0, 0), mp - Vector3(0.16, 0, 0)], 0.8, 35.0, true)
		"rike":
			var p: Vector3 = _people.valvoja.global_position
			var me: Vector3 = _people[role].global_position
			_fit(Vector3(0.6, 0.4, 1.0), p.lerp(me, 0.5) + Vector3(0, 0.9, 0), [p + Vector3(0, 1.9, 0), p, me, me + Vector3(0, 0.5, -1.6)], 0.8, 45.0, true)
		"taulu":  # oma taulu edestä vähän sivusta, paperi ja kehys ruudun keskellä
			var c := Vector3(_rata_x(OMA_RATA), TAULU_Y, -TAULU_Z + 0.03)
			var w := PAPER_W * 0.5 + 0.08
			_fit(Vector3(0.18, 0.05, 1.0), c, [c + Vector3(-w, -PAPER_H * 0.5 - 0.06, 0), c + Vector3(w, PAPER_H * 0.5 + 0.06, 0)], 0.72, 35.0, true, 0.3, 5.0)


func _sight_view() -> bool:
	return phase == "ammunta" and not _done


func _update_cam(_delta: float) -> void:
	if _sight_view():
		var eye := _eye(role)
		var d := _aim_dir(eye)
		_cam.near = 0.02
		_cam.cull_mask = 0xFFFFF & ~OMA_KERROS
		_cam.fov = float(TEHTAVAT[tehtava].fov)
		_cam.look_at_from_position(eye, eye + d)
		return
	_cam.near = 0.05
	_cam.cull_mask = 0xFFFFF
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.03
	_cam.fov = _cam_fov
	_cam.look_at_from_position(_cam_eye + jolt, _cam_look)


# --- Ruutu ----------------------------------------------------------------------------------------------------------

func _update_hint() -> void:
	var muff := "%s kuulosuojaimet %s" % [Settings.cap("bell"), "pois" if _wear_muffs else "päähän"]
	var quit := "%s %s" % [Lopetus.cap(), "alusta" if alone else "lopeta"]
	var t := ""
	match phase:
		"varustus":
			t = "%s jatka   %s   %s" % [Settings.cap("interact"), muff, quit]
		"paikoillenne", "valmis", "lopeta":
			t = "%s   %s" % [muff, quit]
		"lataa":
			t = "%s lataa (lipas kiinni, lataus)   %s   %s" % [Settings.cap("interact"), muff, quit]
		"ammunta":
			t = "[Hiiri] tai %s tähtää   %s hitaasti   %s pidätä hengitystä   %s laukaise   %s   %s" % [Settings.pair("forward", "back") + Settings.pair("left", "right"),
				Settings.cap("sprint"), Settings.cap("jump"), Settings.cap("interact"), muff, quit]
		"taulu", "ruotu", "loppuruotu":
			t = "%s ohita" % Settings.cap("interact")
		"tulos", "rike":
			t = "%s %s" % [Settings.cap("interact"), "uusi harjoitus" if alone else "takaisin ampumaradalle"]
	_keys.set_text(t)


func _panel_shown() -> bool:
	return false


func _draw_ui() -> void:
	var s := _size()
	var k := s.y / 720.0
	_bubble_rects.clear()
	if _sight_view():
		_draw_sight(s, k)
	if _note_t > 0.0 and _note != "":
		var nw := s.x - 560.0 * k
		var nl := _wrap_lines(_note, nw - 32 * k, int(19 * k)).size()
		_bubble_rects.append(Rect2(280.0 * k, 0, nw, 14 * k + (nl * 19 * 1.3 + 22) * k))
	if phase in ["paikoillenne", "lataa", "valmis", "ammunta", "lopeta"]:
		_bubble_rects.append(Rect2(0, 0, 270.0 * k, 160.0 * k))
	if not _sight_view():
		for b in _bubbles:
			_draw_bubble(b[0], b[1], s, k)
	elif not _bubbles.is_empty():  # tähtäimessä vääpelin ääni laatikossa alhaalla
		var b: Array = _bubbles[-1]
		_draw_box(Rect2(s.x * 0.5 - 300 * k, s.y - 210 * k, 600 * k, 0), "%s: %s" % [_speaker(b[0]), b[1]], k, 18)
	if phase in ["paikoillenne", "lataa", "valmis", "ammunta", "lopeta"]:
		_draw_status(s, k)
	if _note_t > 0.0 and _note != "":
		var nx := 280.0 * k
		_draw_box(Rect2(nx, 14 * k, s.x - nx * 2.0, 0), _note, k)
	if phase == "taulu":
		_draw_taulu(s, k)
	if phase == "rike":
		_draw_rike(s, k)
	if phase == "tulos":
		_draw_result(s, k)


## Diopteri: tumma rengas, jonka keskellä kirkas reikä (reunat pehmeät), jyvä ja suojarengas ovat 3D:nä kameran edessä.
## Hengityksen pidätys palkkina.
func _draw_sight(s: Vector2, k: float) -> void:
	var c := s * 0.5
	var rad := s.y * 0.36
	var dark := Color(0.02, 0.02, 0.02)
	# Maski: ruutu ympyrän ulkopuolelta kahtena monikulmiona (ylä- ja alapuolisko), reuna pehmeänä renkaina sisäpuolella.
	for half: float in [-1.0, 1.0]:
		var poly := PackedVector2Array([Vector2(0, c.y), Vector2(0, 0 if half < 0.0 else s.y), Vector2(s.x, 0 if half < 0.0 else s.y), Vector2(s.x, c.y)])
		for i in 65:
			var a := half * PI * i / 64.0
			poly.append(c + Vector2(cos(a), sin(a)) * rad)
		_view.draw_colored_polygon(poly, dark)
	for i in 8:
		_view.draw_arc(c, rad - (i + 0.5) * 3.0 * k, 0, TAU, 128, Color(dark.r, dark.g, dark.b, 0.55 * (1.0 - i / 8.0)), 3.2 * k)
	var font := ThemeDB.fallback_font
	var hb := Rect2(c.x - 120 * k, s.y - 96 * k, 240 * k, 12 * k)
	var f := 1.0 - clampf(hold_t / 9.0, 0.0, 1.0) if hold else (1.0 - _recover / 2.5)
	_view.draw_rect(hb, Color(0.2, 0.2, 0.2, 0.9))
	_view.draw_rect(Rect2(hb.position, Vector2(hb.size.x * f, hb.size.y)), Color(0.4, 0.75, 1.0) if f > 0.3 else Color(1.0, 0.4, 0.3))
	_view.draw_string(font, hb.position + Vector2(0, -6 * k), "HENGITYS PIDÄTETTY" if hold else ("HENGÄSTYNYT" if _recover > 0.0 else "hengitys"),
		HORIZONTAL_ALIGNMENT_CENTER, hb.size.x, int(14 * k), Color(0.92, 0.92, 0.86))


func _draw_status(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var t: Dictionary = TEHTAVAT[mini(tehtava, TEHTAVAT.size() - 1)]
	var rings: Array = []
	for sh: Dictionary in shots:
		rings.append(str(sh.ring))
	var rows := ["TEHTÄVÄ %d/3: %s" % [tehtava + 1, String(t.nimi).to_upper()], "Laukaukset: %d/%d  %s" % [shots.size(), t.n, " ".join(rings)],
		"Tuuli: %s" % wind_text(), ("Suojaimet: PÄÄSSÄ" if _wear_muffs else "Suojaimet: EI PÄÄSSÄ!"), "Pisteet yhteensä: %d" % (score() + _sum_now())]
	var r := Rect2(14 * k, 14 * k, 250 * k, 140 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.85), int(10 * k), int(4 * k), Color(0.6, 0.6, 0.45), 1)
	for i in rows.size():
		var col := Color(0.95, 0.93, 0.85)
		if i == 3:
			col = Color(0.5, 1.0, 0.5) if _wear_muffs else Color(1.0, 0.4, 0.3)
		var koko := int(15 * k)  # pitkä rivi pienemmällä: "300 METRIÄ MAKUULTA" katkesi
		while koko > 8 and font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x > r.size.x - 22 * k:
			koko -= 1
		_view.draw_string(font, r.position + Vector2(12 * k, (24 + i * 24) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, koko, col)


func _sum_now() -> int:
	if phase == "taulu" or results.size() > tehtava:
		return 0
	var s := 0
	for sh: Dictionary in shots:
		s += int(sh.ring)
	return s


## Taululla: otsikko ylhäällä, laukaukset numeroina ja summa alhaalla.
func _draw_taulu(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var res: Dictionary = results[-1] if not results.is_empty() else {"rings": [], "sum": 0}
	var t: Dictionary = TEHTAVAT[mini(tehtava, TEHTAVAT.size() - 1)]
	var r := Rect2(s.x * 0.5 - 330 * k, 14 * k, 660 * k, 46 * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(12 * k), int(5 * k), Color(0.8, 0.75, 0.45), 2)
	_view.draw_string(font, r.position + Vector2(0, 31 * k), "TAULULLE: RATA %d, %s" % [OMA_RATA, String(t.nimi).to_upper()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
		int(20 * k), Color(1.0, 0.88, 0.5))
	var shown: Array = []
	var sum := 0
	for i in mini(_taulu_shown, res.rings.size()):
		shown.append(str(res.rings[i]) if int(res.rings[i]) > 0 else "ohi")
		sum += int(res.rings[i])
	var br := Rect2(s.x * 0.5 - 300 * k, s.y - 130 * k, 600 * k, 56 * k)
	MG.box(_view, br, Color(0.07, 0.08, 0.06, 0.9), int(12 * k), int(5 * k), Color(0.9, 0.8, 0.4), 2)
	_view.draw_string(font, br.position + Vector2(0, 36 * k), "%s   =   %d" % ["  ".join(shown) if not shown.is_empty() else "…", sum],
		HORIZONTAL_ALIGNMENT_CENTER, br.size.x, int(24 * k), Color(0.97, 0.95, 0.88))


func _draw_result(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.2, s.y * 0.08, s.x * 0.6, (250 + 28 * maxi(results.size(), 1)) * k)
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.92), int(14 * k), int(6 * k), Color(0.9, 0.8, 0.4), 3)
	_view.draw_string(font, r.position + Vector2(0, 46 * k), "KERTAUSHARJOITUS: RYNNÄKKÖKIVÄÄRIAMMUNTA", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(24 * k), Color(1.0, 0.88, 0.5))
	_view.draw_string(font, r.position + Vector2(0, 90 * k), "Arvosana: %s  (%d / %d)" % [grade(), score(), max_score()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(30 * k),
		Color(0.6, 1.0, 0.55) if grade() in ["Kiitettävä", "Hyvä", "Tyydyttävä"] else Color(1.0, 0.6, 0.5))
	var y := r.position.y + 132 * k
	for i in results.size():
		var res: Dictionary = results[i]
		var rs: Array = []
		for v in res.rings:
			rs.append(str(v))
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y), "%s: %s = %d" % [String(TEHTAVAT[i].nimi), " ".join(rs), int(res.sum)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k), Color(0.95, 0.94, 0.88))
		y += 28 * k
	_view.draw_string(font, Vector2(r.position.x + 30 * k, y + 8 * k), reward_text(), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 60 * k, int(17 * k), Color(1.0, 0.9, 0.55))
	var cl := _wrap_lines("%s: \"%s Kuulosuojaimet pois ja ase puhtaaksi, sitte saa hernekeittoa.\"" % [NPC_NAMES.valvoja, COMMENTS[grade()]],
		r.size.x - 60 * k, int(17 * k))
	for j in cl.size():
		_view.draw_string(font, Vector2(r.position.x + 30 * k, y + (40 + j * 23) * k), cl[j], HORIZONTAL_ALIGNMENT_LEFT, -1, int(17 * k), Color(0.85, 0.95, 1.0))


## Palkintorivi (main.gd kirjaa saman: _on_ammunta_finished).
func reward_text() -> String:
	var g := grade()
	if g == "Hylätty":
		return "Ei palkkaa. Maine −2."
	var pay := 20 if g == "Kiitettävä" else 15
	var fame := 5 if g == "Kiitettävä" else 3 if g in ["Hyvä", "Tyydyttävä"] else 0
	var mit := " Mitali ammunnasta." if _mitali != "" else ""
	return "Reserviläispalkka %d mk, maine +%d.%s Varusteet palautetaan varusvarastoon." % [pay, fame, mit]


# --- Hiukkaset ------------------------------------------------------------------------------------------------------

static var _soft: GradientTexture2D = null
static var _clouds: Array[ImageTexture] = []


func _step_puffs(delta: float) -> void:
	for i in range(_puffs.size() - 1, -1, -1):
		var pf: Array = _puffs[i]
		pf[2] += delta
		var kk: float = pf[2] / pf[3]
		var n: Node3D = pf[0]
		if kk >= 1.0:
			n.queue_free()
			_puffs.remove_at(i)
			continue
		n.scale = Vector3.ONE * (pf[6] + pf[4] * sqrt(kk))
		if float(pf[10]) > 0.0:
			pf[5] = (pf[5] as Vector3) * exp(-float(pf[10]) * delta)
		n.position += pf[5] * delta
		var a: float = (1.0 - kk * kk * kk) if pf[11] else (1.0 - kk) * (1.0 - kk)
		var c: Color = (pf[8] as Color).lerp(pf[9], clampf(kk * 1.4, 0.0, 1.0))
		(pf[1] as StandardMaterial3D).albedo_color = Color(c.r, c.g, c.b, a * float(pf[7]))


# --- Apufunktiot: ruodut, puhekuplat, kameran rajaus, hiukkaset ---------------------------------------------------

func _after(t: float, f: Callable) -> void:
	_seq.append([t, f])


func _narrate(text: String, t := 4.0) -> void:
	_note = text
	_note_t = t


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


func _draw_box(r: Rect2, text: String, k: float, size := 19) -> void:
	var font := ThemeDB.fallback_font
	var lines := _wrap_lines(text, r.size.x - 32 * k, int(size * k))
	r.size.y = (lines.size() * size * 1.3 + 22) * k
	MG.box(_view, r, Color(0.07, 0.08, 0.06, 0.88), int(12 * k), int(5 * k), Color(0.8, 0.75, 0.45), 2)
	for i in lines.size():
		_view.draw_string(font, r.position + Vector2(16 * k, (14 + size + i * size * 1.3) * k), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(size * k), Color(0.97, 0.95, 0.88))


## Puhekupla puhujan pään yläpuolella, nokka kohti päätä. Ruudun ulkopuolinen puhuja: kupla reunaan, nokka sinne päin.
func _draw_bubble(r: String, text: String, s: Vector2, k: float) -> void:
	var ch: Node3D = _people.get(r)
	if ch == null or phase == "cutscene" or (_sight_view()):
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
	var who := _speaker(r)
	w = maxf(w, font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * k)).x)  # nimi voi olla repliikkiä leveämpi (V-751)
	var bw := w + 28 * k
	var bh := lines.size() * fs * 1.3 + 30 * k
	var rr := Rect2(tip.x - bw * 0.5, tip.y - bh - 26 * k, bw, bh)
	var right_edge := s.x - (400.0 * k if _panel_shown() else 0.0)  # oikean reunan komento- tai mittaripaneeli
	tip.x = minf(tip.x, right_edge - 20 * k)
	rr.position.x = clampf(rr.position.x, 8 * k, right_edge - bw - 8 * k)
	if rr.position.y < 8 * k:
		rr.position.y = tip.y + 26 * k
	# Ei toisen kuplan eikä ruutulaatikon päälle: ehdokkaat (oma paikka, kunkin varatun yläpuolelle, alle, vasemmalle ja
	# oikealle) ja niistä lähin, joka ei osu mihinkään varattuun ja mahtuu ruutuun (yksi siirto saattoi viedä kolmannen päälle).
	var area := Rect2(8 * k, 8 * k, right_edge - 16 * k, s.y - 60 * k)
	var cands: Array = [rr.position]
	for other: Rect2 in _bubble_rects:
		cands.append(Vector2(rr.position.x, other.position.y - rr.size.y - 10 * k))
		cands.append(Vector2(rr.position.x, other.end.y + 10 * k))
		cands.append(Vector2(other.position.x - rr.size.x - 10 * k, rr.position.y))
		cands.append(Vector2(other.end.x + 10 * k, rr.position.y))
	var best_d := INF
	var best_p: Vector2 = rr.position
	for cp: Vector2 in cands:
		var cr := Rect2(cp, rr.size)
		if not area.encloses(cr):
			continue
		var free := true
		for other: Rect2 in _bubble_rects:
			if cr.grow(4 * k).intersects(other):
				free = false
				break
		if free and cp.distance_to(rr.position) < best_d:
			best_d = cp.distance_to(rr.position)
			best_p = cp
	rr.position = best_p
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


func _speaker(r: String) -> String:
	if r == role:
		return "Sinä"
	return NPC_NAMES.get(r, r)


## Kamera suunnasta dir (katsepisteestä poispäin) etäisyydelle, jolla pts:n projisoitu korkeus tai leveys on frac ruudusta.
## contain: mitta keskipisteestä (kaikki pisteet kuvassa, vaikka ne eivät ole symmetrisesti katsepisteen ympärillä).
func _fit(dir: Vector3, look: Vector3, pts: Array, frac: float, fov: float, contain := false, lahin := 0.6, kauin := 15.35) -> void:
	var size := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	_cam.fov = fov
	var best := lahin
	var best_err := INF
	var askel := (kauin - lahin) / 59.0
	for i in 60:
		var dist := lahin + i * askel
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
		if contain:
			var c := size * 0.5
			ext = maxf(maxf(c.x - lo.x, hi.x - c.x) * 2.0 / size.x, maxf(c.y - lo.y, hi.y - c.y) * 2.0 / size.y)
		var err := absf(ext - frac)
		if err < best_err:
			best_err = err
			best = dist
	_cam_eye = look + dir.normalized() * best
	_cam_look = look
	_cam_fov = fov


## Kameran paikka lasketaan suoraan: pienin etäisyys, jolla kaikki pts mahtuvat kuvaan, ja katsepiste keskitetään
## sivu- ja pystysuunnassa. Iteroiva _fit osaa siirtää kameraa vain katseakselilla, joten viistossa kuvassa joukko jäi
## ruudun kulmaan ja kamera peruutti kauas kattamaan tyhjää maata.
## Kameran kehyksessä piste p: s = etäisyys katseakselilla, x = sivu, y = korkeus. Kun kamera on etäisyydellä d ja
## sivussa (a, b), pisteen ruutukoordinaatit ovat (x - a) / (s + d) ja (y - b) / (s + d); nämä pitää mahtua
## kuvakulman tangentteihin. Kullekin d:lle sallittu a on väli [max(x - th(s+d)), min(x + th(s+d))]: jos väli on
## olemassa, d kelpaa, ja a otetaan sen keskeltä. Palauttaa valitun etäisyyden.
func _fit_tiukka(dir: Vector3, origo: Vector3, pts: Array, frac: float, fov: float, lahin: float, kauin: float) -> float:
	var koko := Vector2(_vp.size) if _vp.size.x > 10 else Vector2(1280, 720)
	var f := -dir.normalized()
	var oikea := f.cross(Vector3.UP).normalized()
	if oikea.length() < 0.5:
		oikea = Vector3.RIGHT
	var yla := oikea.cross(f).normalized()
	var tv := tan(deg_to_rad(fov) * 0.5) * frac
	var th := tv * koko.x / koko.y
	var sl := PackedFloat32Array()
	var xl := PackedFloat32Array()
	var yl := PackedFloat32Array()
	for p: Vector3 in pts:
		var v: Vector3 = p - origo
		sl.append(v.dot(f))
		xl.append(v.dot(oikea))
		yl.append(v.dot(yla))
	var paras := kauin
	var pa := 0.0
	var pb := 0.0
	for i in 80:
		var d: float = lahin + (kauin - lahin) * i / 79.0
		var a_lo := -INF
		var a_hi := INF
		var b_lo := -INF
		var b_hi := INF
		var kelpaa := true
		for j in sl.size():
			var z: float = sl[j] + d
			if z < 1.0:  # piste kameran takana tai kiinni linssissä
				kelpaa = false
				break
			a_lo = maxf(a_lo, xl[j] - th * z)
			a_hi = minf(a_hi, xl[j] + th * z)
			b_lo = maxf(b_lo, yl[j] - tv * z)
			b_hi = minf(b_hi, yl[j] + tv * z)
		if kelpaa and a_lo <= a_hi and b_lo <= b_hi:
			paras = d
			pa = (a_lo + a_hi) * 0.5
			pb = (b_lo + b_hi) * 0.5
			break
	_cam_fov = fov
	_cam_look = origo + oikea * pa + yla * pb
	_cam_eye = _cam_look - f * paras
	return paras


func _ruotu_x(i: int, n: int) -> float:
	return (i - (n - 1) * 0.5) * RUOTU_DX


func _release_hands(ch: Node3D) -> void:
	Sotilas.laske_kivaari(ch)


## Rivin ja vääpelin pisteet kameran rajaukseen (jalat ja päälaki).
func _ruotu_points(only: Array = []) -> Array:
	var pts: Array = []
	for r: String in (only if not only.is_empty() else _ruotu_order() + ["valvoja"]):
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		pts.append(ch.global_position)
		pts.append(ch.global_position + Vector3(0, 1.95, 0))
	return pts


## Vääpeli astuu rivin eteen pelaajan kohdalle, kasvot pelaajaan.
func _valvoja_pelaajan_eteen(gap := 1.9) -> void:
	var v: Node3D = _people.get("valvoja")
	var me: Node3D = _people.get(role)
	if v == null or me == null:
		return
	v.position = me.position + Vector3(0, 0, gap)
	v.rotation.y = 0.0
	v.play("Idle_Talking", 0.3)


## Sylkipisarat vääpelin suusta pelaajaa kohti (pienet vaaleat pilvet, lyhyt elinikä).
func _sylki() -> void:
	var v: Node3D = _people.get("valvoja")
	var me: Node3D = _people.get(role)
	if v == null or me == null:
		return
	var mouth := v.to_global(v.bone_position("Head")) + Vector3(0, 0.02, 0)
	var dir := (me.global_position + Vector3(0, 1.6, 0) - mouth).normalized()
	for i in 7:
		var spread := Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.12, 0.12))
		_puff(mouth + dir * 0.12, Color(0.95, 0.97, 1.0, 0.5), 0.018, 0.45, 1.6, (dir + spread) * rng.randf_range(0.9, 1.8))


## Mitali pelaajan rintaan: nauha ja pyöreä messinkimitali vasempaan rinnukseen (hahmon vasen = -X). Kiinnitetään
## rintarangan luuhun ja suoristetaan samalla tavalla kuin maastopuvun rintataskut (Looks._align_chest), jotta se
## pysyy rinnan pinnalla eikä käänny luun lepoasennon mukana.
func _kiinnita_mitali() -> void:
	var me: Node3D = _people.get(role)
	if me == null or me.has_meta("mitali"):
		return
	var root := Node3D.new()
	var chest := Node3D.new()
	root.add_child(chest)
	var ribbon := Color(0.12, 0.25, 0.6)
	B.mesh(chest, B.boxm(Vector3(0.044, 0.03, 0.006)), MITALI_AT + Vector3(0, 0.035, 0.002), ribbon)
	for sx in [-1.0, 1.0]:
		B.mesh(chest, B.boxm(Vector3(0.008, 0.031, 0.007)), MITALI_AT + Vector3(sx * 0.013, 0.035, 0.001), Color(0.92, 0.92, 0.9))
	var disc := B.mesh(chest, B.cyl(0.019, 0.019, 0.005, 16), MITALI_AT, Color(0.83, 0.68, 0.22))
	disc.rotation.x = PI / 2.0
	var rim := B.mesh(chest, B.cyl(0.021, 0.021, 0.003, 16), MITALI_AT + Vector3(0, 0, 0.002), Color(0.62, 0.48, 0.14))
	rim.rotation.x = PI / 2.0
	me.attach("spine_03", root, Vector3.ZERO)
	me.set_meta("mitali", root)
	chest.visible = false
	# Suoristus (sama kuin maastopuvun rintataskuilla) vasta seuraavilla ruuduilla: BoneAttachment3D saa muunnoksensa
	# vasta luuston päivityksessä, ja heti asetettu global_transform siirtyisi sen mukana pois rinnan pinnalta.
	_after(0.2, func() -> void:
		if is_instance_valid(me) and is_instance_valid(chest):
			Looks._align_chest(me, chest)
			_mitali_pinnalle(me, chest))


## Mitali rinnan pinnalle laskemalla, ei kiinteällä syvyydellä: Looks._align_chest antaa rintataskujen kehyksen, mutta
## hahmon paksuus vaihtelee (vatsa, koko), joten mitali jäi vartalon sisään. Etsitään paistetusta verkosta mitalin
## kohdalta uloin piste ja siirretään mitalia sen eteen.
func _mitali_pinnalle(me: Node3D, chest: Node3D) -> void:
	var pts := Pose.limb_points(me, _stage, ["spine_02", "spine_03"])
	if pts.is_empty():
		print("RK mitali: ei paistettua verkkoa (headless?), syvyys laskematta")
		return
	var at := chest.to_global(MITALI_AT)
	var fwd := -me.global_basis.z.normalized()  # hahmon etusuunta
	var ulos := -INF
	for p: Vector3 in pts:
		var d := p - at
		var side := d - fwd * d.dot(fwd)
		if side.length() > 0.07:  # vain mitalin kohdalta, ei hartioista tai kyljestä
			continue
		ulos = maxf(ulos, d.dot(fwd))
	if ulos == -INF:
		print("RK mitali: pintaa ei löytynyt mitalin kohdalta, syvyys laskematta")
		return
	chest.global_position += fwd * (ulos + 0.006)  # mitali kiinni kankaassa, ei kellu sen edessä
	print("RK mitali: rinnan pinta %.3f m kehyksestä eteen, mitali siirretty %.3f m" % [ulos, ulos + 0.006])


## Rivin keskikohta rintakorkeudella (kameran katsepiste).
func _ruotu_keskus() -> Vector3:
	var order := _ruotu_order()
	var n := 0
	var sum := Vector3.ZERO
	for r: String in order + ["valvoja"]:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		sum += ch.global_position
		n += 1
	return (sum / maxf(1.0, n)) + Vector3(0, 1.15, 0)


## Hahmon pään korkeus (silmien taso) maailmassa.
func _ruotu_paa(r: String) -> Vector3:
	var ch: Node3D = _people.get(r)
	if ch == null:
		return Vector3(0, 1.6, RUOTU_Z)
	return ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.06, 0)


## Pelaajan ja vääpelin pään välinen kohta (lähikuvan katsepiste).
func _ruotu_parin_keskus() -> Vector3:
	var me: Node3D = _people.get(role)
	var v: Node3D = _people.get("valvoja")
	if me == null or v == null:
		return _ruotu_keskus()
	return (me.global_position + v.global_position) * 0.5 + Vector3(0, 1.62, 0)  # päiden korkeus


## Vain päät ja hartiat: kahden kuva rajautuu tiukaksi, jolloin rivin muut (pelaajan takana) jäävät kuvan ulkopuolelle.
func _ruotu_parin_pisteet() -> Array:
	var pts: Array = []
	for r: String in [role, "valvoja"]:
		var ch: Node3D = _people.get(r)
		if ch == null:
			continue
		pts.append(ch.global_position + Vector3(0, 1.42, 0))
		pts.append(ch.global_position + Vector3(0, 1.9, 0))
	return pts


## Mitalin keskipiste maailmassa (kameran rajaus ja testi).
func _mitali_pos() -> Vector3:
	var me: Node3D = _people.get(role)
	if me == null or not me.has_meta("mitali"):
		return Vector3.ZERO
	return ((me.get_meta("mitali") as Node3D).get_child(0) as Node3D).to_global(MITALI_AT)


## Kohinareunainen pilvi (kolme muunnelmaa): säteittäinen vaimennus kerrottuna fraktaalikohinalla, jotta tuli ja savu eivät ole
## pyöreitä palloja (pelien savulehdyköiden tapaan).
static func _cloud_tex(v: int) -> ImageTexture:
	if _clouds.is_empty():
		for s in 3:
			var n := FastNoiseLite.new()
			n.seed = 17 + s * 31
			n.frequency = 0.045
			n.fractal_octaves = 4
			var img := Image.create(128, 128, true, Image.FORMAT_RGBA8)
			for y in 128:
				for x in 128:
					var d := Vector2(x - 63.5, y - 63.5).length() / 63.5
					var fall := clampf(1.0 - d, 0.0, 1.0)
					var nz := n.get_noise_2d(x, y) * 0.5 + 0.5
					var a := clampf(fall * 1.6 * (0.35 + nz * 1.1) - 0.08, 0.0, 1.0)
					var sh := 0.75 + 0.25 * nz  # sisäinen sävy: kohina näkyy myös värissä
					img.set_pixel(x, y, Color(sh, sh, sh, a))
			img.generate_mipmaps()
			_clouds.append(ImageTexture.create_from_image(img))
	return _clouds[v % _clouds.size()]


static func _soft_tex() -> GradientTexture2D:
	if _soft == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = g
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 128
		_soft.height = 128
	return _soft


## Savu- ja tulipilvi: pehmeäreunainen billboard (säteittäinen häivytys), ei kova pallo. glow = tuli (itsevalaiseva).
func _puff(at: Vector3, col: Color, size: float, life: float, grow: float, vel: Vector3, glow := false) -> void:
	_fx(at, col, col, size, life, grow, vel, glow and col.a > 0.5 and col.r > 0.8, 0.0, false, col.a * (0.95 if glow else 0.85), false)


## Hiukkaspilvi (billboard): väri c0 -> c1 elinkaaren aikana, kasvu, nopeus ja vastus (drag 1/s). add = additiivinen (tuli),
## muuten tavallinen sekoitus (savu, multa). late = alfa pysyy pitkään ja hiipuu lopussa (tulipallo), muuten hiipuu alusta.
## alpha < 0: alfa c0:sta. cloud = kohinareunainen pilvitekstuuri (pehmeä pallo, jos false).
func _fx(at: Vector3, c0: Color, c1: Color, size: float, life: float, grow: float, vel: Vector3, add := false, drag := 0.0,
		late := false, alpha := -1.0, cloud := true) -> void:
	var col := c0
	var a0 := alpha if alpha >= 0.0 else (c0.a if c0.a > 0.0 else 0.85)
	var glow := add
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, a0)
	m.albedo_texture = _cloud_tex(rng.randi() % 3) if cloud else _soft_tex()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_receive_shadows = true
	if glow:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.z = rng.randf() * TAU
	mi.scale = Vector3.ONE * size
	_stage.add_child(mi)
	_puffs.append([mi, m, 0.0, life, grow, vel, size, a0, c0, c1, drag, late])


func _draw_rike(s: Vector2, k: float) -> void:
	var font := ThemeDB.fallback_font
	var r := Rect2(s.x * 0.18, s.y - 250 * k, s.x * 0.64, 120 * k)  # alhaalla: vääpelin kupla jää näkyviin
	MG.box(_view, r, Color(0.55, 0.04, 0.03, 0.92), int(14 * k), int(6 * k), Color(1.0, 0.85, 0.3), 3)
	_view.draw_string(font, r.position + Vector2(0, 52 * k), "SEIS! AMMUNTA KESKEYTETTY", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(38 * k), Color(1, 0.97, 0.9))
	var ls := _wrap_lines("%s. Tulitoiminnan valvoja tulee paikalle: harjoitus hylätään, maine −." % _rike, r.size.x - 40 * k, int(17 * k))
	for i in ls.size():
		_view.draw_string(font, r.position + Vector2(0, (84 + i * 22) * k), ls[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(17 * k), Color(1, 0.9, 0.75))


func _size() -> Vector2:
	return _view.size if _view.size.x > 10.0 else Vector2(1280, 720)
