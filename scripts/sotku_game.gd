extends CanvasLayer
## Sotilaskotisisaren apuna (#111 idea 19): vuoro Hoikankankaan sotilaskodin linjastolla (retki_varuskunta.gd spot "sotku",
## main.gd _start_sotku). Oma 3D-lavastus (SubViewport, own_world_3d, kuten kipina_game.gd): linjasto teräskansineen ja
## tarjotinkiskoineen, lasivitriini (munkit, kinuskimunkit, munkkipossut, voileivät), kahvisäiliö hanoineen, kassa,
## takaseinällä SOTILASKOTI-kyltti, hinnasto ja keittiön luukku. Pelaaja (Looks.player) tiskin takana, sotilaskotisisar
## vihreässä työasussa kassalla, varusmiehet jonossa tiskin edessä. Ruudun päällä vain käyttöliittymä.
##
## Etumaisen varusmiehen tilaus näkyy puhekuplassa ja tilauslapussa. Vasen/oikea valitsee paikan linjastolla, E (interact)
## nostaa tuotteen tarjottimelle; kahvi kaadetaan hanasta pitämällä E pohjassa: irti, kun kuppi on täynnä (liian vähän =
## kaada lisää, yli = kuppi läikkyy ja uusi kuppi). Väärä tuote tulee takaisin ja maksaa kärsivällisyyttä. Kun tarjotin
## on valmis, sisar ottaa maksun ja varusmies lähtee. Odottaja lähtee pois, kun kärsivällisyys loppuu. Vuoron keskellä
## komppania tulee metsästä ja jono kasvaa. Vuoro on vapaaehtoistyötä: palkkana munkkikahvit (main.gd).
##
## Koordinaatit (lavastus): linjaston etureuna -Z:aan (asiakkaat), takaseinä +Z:aan. Kamera on asiakkaiden puolella ja
## katsoo +Z:aan, joten ruudun vasen = +X: kahvi vasemmalla, tarjotin ja kassa oikealla, jono jatkuu oikealle (-X).
## Hahmot katsovat oletuksena -Z:aan: henkilökunta rotation 0, asiakkaat PI.
## finished(r): {quit, palveltu, lahti, vaarin, kaatui, kassa, arvosana, pass} (main.gd _on_sotku_finished).
##
## Esikuva: Yle 11.6.2009 (Luonetjärven sotilaskoti): sisarten työasun vihreä väri, kahvi ja munkit, voileivät,
## kinuskimunkki varusmiesten suosikkina ja munkkipossu, "linjasto". Kajaanin Sotilaskotiyhdistys perustettu 1968,
## Hoikankankaan sotilaskoti valmistui 1967. Hinnat, sisustus ja tilaukset ovat arvioita (sisäkuvia ei löytynyt).

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const SHIFT := 150.0  # vuoron pituus sekunteina
const SHIFT_GAME_MIN := 90.0  # pelin kellossa
const RUSH_AT := 50.0  # komppania tulee metsästä
const RUSH_END := 112.0
const POUR_RATE := 0.55  # kupillista sekunnissa
const CUP_OK := 0.75  # tätä täydempi kuppi kelpaa
const PATIENCE := 26.0  # etumaisen kärsivällisyys (s)
const PATIENCE_RUSH := 19.0
const QUEUE_PATIENCE := 55.0  # jonossa (kolmas ja kauempana)
const MAX_QUEUE := 7
const WALK := 1.35

const COUNTER_Y := 0.92  # linjaston teräskannen pinta
const COUNTER_X0 := -2.5
const COUNTER_X1 := 1.65
const FRONT_Z := -0.36
const STAFF_Z := 0.66
const TRAY_AT := Vector3(-1.26, COUNTER_Y + 0.008, -0.2)
const CUST_AT := Vector3(-1.78, 0.0, -0.9)
const KASSA_AT := Vector3(-1.82, COUNTER_Y, 0.06)
const SISAR_AT := Vector3(-1.58, 0.0, STAFF_Z)
const DOOR_AT := Vector3(-5.6, 0.0, -2.6)
const CUP_AT := Vector3(0.98, COUNTER_Y + 0.028, -0.16)  # kuppi hanan alla tippa-altaan ritilällä
const SHOW_Y := COUNTER_Y + 0.035  # vitriinin tarjottimien pinta
const ITEM_K := 1.18  # tuotteet ja kuppi hieman oikeaa isompia, jotta ne näkyvät (n. 40 px)

const TUOTTEET := [
	{"id": "kahvi", "nimi": "kahvi", "x": 0.98, "hinta": 1.0},
	{"id": "munkki", "nimi": "munkki", "x": 0.5, "hinta": 1.0},
	{"id": "kinuski", "nimi": "kinuskimunkki", "x": 0.08, "hinta": 1.5},
	{"id": "possu", "nimi": "munkkipossu", "x": -0.34, "hinta": 1.5},
	{"id": "leipa", "nimi": "voileipä", "x": -0.76, "hinta": 2.0},
]
const TILAUKSET := [  # [repliikki, tuotteet, paino]
	["Munkkikahvit.", ["kahvi", "munkki"], 6],
	["Kahvi ja kinuskimunkki.", ["kahvi", "kinuski"], 5],
	["Kaks munkkia.", ["munkki", "munkki"], 2],
	["Yks possu, kiitos.", ["possu"], 2],
	["Voileipä ja kahvi.", ["leipa", "kahvi"], 3],
	["Pelkkä kahvi.", ["kahvi"], 2],
	["Munkkikahvit ja possu.", ["kahvi", "munkki", "possu"], 2],
	["Kaks kinuskimunkkia!", ["kinuski", "kinuski"], 2],
	["Voileipä ja munkki.", ["leipa", "munkki"], 2],
	["Kahvi, munkki ja voileipä.", ["kahvi", "munkki", "leipa"], 1],
]
const KIITOS := ["Kiitti!", "Kiitos, sisar.", "No nyt. Kiitti.", "Pelastit päivän.", "Kiitos!"]
const VAARIN := ["Ei mulle tota.", "Mää en tilannu tota.", "Väärä, sori.", "Ei ollu tilauksessa."]
const LAHTO := ["Ei tästä tuu mitään. Mennään Hoikanhoviin.", "No ei sitten.", "Iltavapaa menee jonottaessa..."]
const JONO_LAHTO := ["Liian pitkä jono. Huomenna.", "Ei jaksa. Mennään tupaan."]
const SISAR_RUSH := ["No niin, komppania tuli metsästä. Nyt mennään!", "Kahvia riittää, säiliö on täynnä. Ota kupit valmiiksi."]
const SISAR_HUOM := ["Kuppi vasta puolillaan.", "Vähän vielä, niin tulee täysi kuppi.", "Yli meni! Otetaan uusi kuppi.",
	"Rätti on tiskin alla.", "Hyvin menee!", "Kinuskimunkit ne aina loppuu ensin."]

var bot := false  # testi: pelaa itse
var bot_fill := 0.86
var bot_wrong := 0.0  # testi: väärän tuotteen todennäköisyys
var seed_value := 0
var clock0 := 16.0 * 60.0  # vuoron alku pelin kellossa (main antaa)

var _view: Control
var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _rng := RandomNumberGenerator.new()

var _t := 0.0
var _phase := "vuoro"  # vuoro | loppu
var _done := false
var _sel := 1
var _me_x := 0.5
var _me_moving := false
var _me: Node3D
var _sisar: Node3D
var _marker: Node3D
var _cup: Node3D
var _cup_fill: MeshInstance3D
var _fill := 0.0
var _pouring := false
var _stream: MeshInstance3D
var _lever: Node3D
var _spill: CPUParticles3D
var _spill_t := 0.0
var _vajaa_said := false
var _cooldown := 0.0
var _tray: Node3D
var _tray_items: Array[Node3D] = []
var _flying := 0
var _custs: Array[Dictionary] = []  # jono, etumainen ensin, + lähtijät
var _spawn_t := 3.0
var _rush := false
var _rush_spawn := 0
var _bubble := ""
var _bubble_t := 0.0
var _bubble_node: Node3D
var _bubble_h := 1.9
var _msg := ""
var _msg_t := 0.0
var _sisar_t := 0.0
var _r := {"quit": false, "palveltu": 0, "lahti": 0, "vaarin": 0, "kaatui": 0, "kassa": 0.0, "arvosana": "", "pass": false}
var _bot_t := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true  # oma maailma: varuskunnan aurinko ja maasto eivät näy sisätilassa
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_build_stage()
	_hud = CanvasLayer.new()
	_hud.layer = 8
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_frame_cam()
	_me_x = float(TUOTTEET[_sel].x)
	_me.position.x = _me_x
	_say("Sisar: \"Kiva kun tulit. Kahvi hanasta, munkit vitriinistä, minä otan rahat. Pojat on nälkäsiä.\"", 5.0)
	Sfx.play("door", -8.0)
	_spawn(false)
	_spawn(false)


# --- Lavastus -----------------------------------------------------------------------------------------------------

func _mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, energy := 1.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


func _glass(c := Color(0.85, 0.95, 1.0, 0.13)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.04
	m.metallic_specular = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO, segs := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _sph(parent: Node3D, r: float, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _torus(parent: Node3D, r: float, thick: float, pos: Vector3, m: Material, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - thick
	tm.outer_radius = r + thick
	tm.rings = 24
	tm.ring_segments = 10
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.1, 0.1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.9, 0.82)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.25
	we.environment = env
	_stage.add_child(we)
	# Loisteputket katossa ja lämmin täytevalo tiskin yllä.
	for p: Vector3 in [Vector3(0.3, 2.6, 0.2), Vector3(-1.9, 2.6, -0.4), Vector3(1.4, 2.6, -1.6), Vector3(-3.6, 2.6, -1.8)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(1.0, 0.95, 0.86)
		l.light_energy = 1.25
		l.omni_range = 5.5
		l.shadow_enabled = p.x > 0.0 and p.z > 0.0
		_stage.add_child(l)
	var sun := DirectionalLight3D.new()  # ikkunoista tuleva päivänvalo (vasemmalta)
	sun.light_color = Color(0.85, 0.9, 1.0)
	sun.light_energy = 0.35
	sun.rotation_degrees = Vector3(-35, 60, 0)
	_stage.add_child(sun)
	_build_room()
	_build_counter()
	_build_vitriini()
	_build_coffee()
	_build_kassa()
	_tray = _make_tray()
	_tray.position = TRAY_AT
	_stage.add_child(_tray)
	# Pelaaja tiskin takana, sisar kassalla.
	_me = Looks.make(_stage, Looks.player())
	_me.position = Vector3(0.5, 0.0, STAFF_Z)
	_me.play.call_deferred("Idle", 0.0)
	_sisar = Looks.make(_stage, {"kuka": "sotkusisar", "model": "female", "shirt": Color(0.24, 0.4, 0.26), "pants": Color(0.24, 0.4, 0.26),
		"shoes": Color(0.1, 0.09, 0.08), "shoe": "kavelykenka", "hair": "", "perm_col": Color(0.42, 0.28, 0.18),
		"hair_color": Color(0.42, 0.28, 0.18), "height": 1.64, "skin": Color(1.0, 0.88, 0.8), "bulk": 0.2, "belly": 0.15,
		"skirt": Color(0.24, 0.4, 0.26), "shorts_y": 0.62, "bare_skin": Color(0.9, 0.78, 0.7)})
	_sisar.position = SISAR_AT
	_sisar.play.call_deferred("Idle", 0.0)
	# Valintamerkki: hehkuva kärki linjaston yllä.
	_marker = Node3D.new()
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.045
	cm.bottom_radius = 0.0
	cm.height = 0.09
	cone.mesh = cm
	cone.material_override = _glow(Color(1.0, 0.8, 0.25), 2.2)
	_marker.add_child(cone)
	_stage.add_child(_marker)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_stage.add_child(_cam)
	_cam.current = true


## Sali: ruutukuvioinen muovimatto, vaalea seinä puupaneelein, takaseinällä SOTILASKOTI-kyltti, hinnasto, kello ja
## keittiön luukku (munkkipellit), vasemmalla ikkunat, katossa loisteputket.
func _build_room() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for ix in range(-14, 7):
		for iz in range(-12, 5):
			var c := Color(0.78, 0.74, 0.62) if (ix + iz) % 2 == 0 else Color(0.62, 0.55, 0.42)
			st.set_color(c)
			var x0 := ix * 0.4
			var z0 := iz * 0.4
			for v: Vector3 in [Vector3(x0, 0, z0), Vector3(x0 + 0.4, 0, z0), Vector3(x0 + 0.4, 0, z0 + 0.4),
					Vector3(x0, 0, z0), Vector3(x0 + 0.4, 0, z0 + 0.4), Vector3(x0, 0, z0 + 0.4)]:
				st.add_vertex(v)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.roughness = 0.5
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = st.commit()
	floor_mi.material_override = fm
	_stage.add_child(floor_mi)
	var wall := _mat(Color(0.9, 0.85, 0.7))
	var panel := _mat(Color(0.5, 0.33, 0.18), 0.6)
	# Takaseinä (z = 1.55) ja sivuseinät.
	_box(_stage, Vector3(9.0, 3.0, 0.1), Vector3(-1.5, 1.5, 1.6), wall)
	_box(_stage, Vector3(9.0, 1.0, 0.03), Vector3(-1.5, 0.5, 1.54), panel)
	_box(_stage, Vector3(0.1, 3.0, 7.0), Vector3(2.7, 1.5, -1.9), wall)
	_box(_stage, Vector3(0.1, 3.0, 7.0), Vector3(-6.2, 1.5, -1.9), wall)
	_box(_stage, Vector3(9.0, 0.1, 7.0), Vector3(-1.5, 2.95, -1.9), _mat(Color(0.93, 0.93, 0.9)))
	for lx: float in [1.4, -0.6, -2.6, -4.6]:  # loisteputkivalaisimet
		for lz: float in [-1.6, 0.2]:
			_box(_stage, Vector3(1.3, 0.06, 0.22), Vector3(lx, 2.9, lz), _mat(Color(0.85, 0.85, 0.85)))
			_box(_stage, Vector3(1.2, 0.03, 0.14), Vector3(lx, 2.865, lz), _glow(Color(1.0, 0.98, 0.92), 1.4))
	# Ikkunat vasemmalla (+X): karmit ja kirkas taivas.
	for wz: float in [-1.2, -3.2]:
		_box(_stage, Vector3(0.04, 1.2, 1.4), Vector3(2.64, 1.55, wz), _glow(Color(0.75, 0.85, 0.95), 1.0))
		for dz: float in [-0.7, 0.0, 0.7]:
			_box(_stage, Vector3(0.06, 1.28, 0.06), Vector3(2.62, 1.55, wz + dz), _mat(Color(0.95, 0.95, 0.93)))
		for dy: float in [-0.62, 0.62]:
			_box(_stage, Vector3(0.06, 0.06, 1.46), Vector3(2.62, 1.55 + dy, wz), _mat(Color(0.95, 0.95, 0.93)))
	# SOTILASKOTI-kyltti ja hinnasto takaseinällä (kyltit katsovat -Z:aan: kääntö PI).
	var sign_n := B.sign_plate(_stage, "SOTILASKOTI", Color(0.16, 0.3, 0.19), Color(0.98, 0.96, 0.88), 0.2, 52, Color(0.85, 0.75, 0.42), "funkis", {"laji": Kyltit.PUU})
	sign_n.position = Vector3(-0.15, 2.32, 1.53)
	sign_n.rotation.y = PI
	var hinnat := "HINNASTO\nMunkkikahvit  2,00\nKahvi  1,00\nMunkki  1,00\nKinuskimunkki  1,50\nMunkkipossu  1,50\nVoileipä  2,00"
	var board := B.sign_plate(_stage, hinnat, Color(0.12, 0.13, 0.12), Color(0.97, 0.95, 0.85), 0.07, 16, Color(0.45, 0.3, 0.16), "kapea", {"ruuvit": 0.0})
	board.position = Vector3(-1.72, 2.12, 1.53)
	board.rotation.y = PI
	# Kello
	_cyl(_stage, 0.17, 0.17, 0.04, Vector3(-2.35, 2.3, 1.53), _mat(Color(0.96, 0.96, 0.94)), Vector3(PI / 2, 0, 0))
	_torus(_stage, 0.17, 0.012, Vector3(-2.35, 2.3, 1.51), _mat(Color(0.15, 0.15, 0.15)), Vector3(PI / 2, 0, 0))
	for k in 12:
		var a := k * TAU / 12.0
		_box(_stage, Vector3(0.012, 0.03, 0.01), Vector3(-2.35 + sin(a) * 0.14, 2.3 + cos(a) * 0.14, 1.505),
			_mat(Color(0.1, 0.1, 0.1)), Vector3(0, 0, -a))
	_box(_stage, Vector3(0.012, 0.1, 0.01), Vector3(-2.35 - 0.02, 2.3 + 0.04, 1.5), _mat(Color(0.1, 0.1, 0.1)), Vector3(0, 0, 0.5))
	_box(_stage, Vector3(0.01, 0.13, 0.01), Vector3(-2.35 + 0.05, 2.3 - 0.03, 1.5), _mat(Color(0.1, 0.1, 0.1)), Vector3(0, 0, -2.0))
	# Keittiön luukku: aukko takaseinässä (valoisa keittiö: laatoitettu takaseinä ja hyllyt), teräksinen pöytätaso ja munkkipelti.
	_box(_stage, Vector3(1.5, 0.75, 0.12), Vector3(-0.35, 1.45, 1.6), _mat(Color(0.88, 0.89, 0.86), 0.4))
	for gx in 7:
		_box(_stage, Vector3(0.006, 0.75, 0.01), Vector3(-1.05 + gx * 0.233, 1.45, 1.535), _mat(Color(0.7, 0.71, 0.69)))
	for gy in 4:
		_box(_stage, Vector3(1.5, 0.006, 0.01), Vector3(-0.35, 1.12 + gy * 0.19, 1.535), _mat(Color(0.7, 0.71, 0.69)))
	_box(_stage, Vector3(1.6, 0.06, 0.03), Vector3(-0.35, 1.85, 1.53), _mat(Color(0.95, 0.95, 0.93)))
	for sx: float in [-1.12, 0.42]:
		_box(_stage, Vector3(0.05, 0.8, 0.03), Vector3(sx, 1.45, 1.53), _mat(Color(0.95, 0.95, 0.93)))
	_box(_stage, Vector3(1.6, 0.05, 0.35), Vector3(-0.35, 1.07, 1.45), _mat(Color(0.72, 0.73, 0.75), 0.35, 0.6))
	_box(_stage, Vector3(0.6, 0.02, 0.3), Vector3(-0.1, 1.105, 1.45), _mat(Color(0.55, 0.56, 0.58), 0.4, 0.6))
	for ix in 5:
		for iz in 3:
			_munkki(_stage, Vector3(-0.32 + ix * 0.11, 1.15, 1.37 + iz * 0.08), 0.85)
	# Hylly kuppipinoineen
	_box(_stage, Vector3(1.0, 0.03, 0.25), Vector3(1.5, 1.3, 1.45), _mat(Color(0.55, 0.38, 0.22), 0.6))
	for k in 4:
		for j in 4:
			_cup_mesh(_stage, Vector3(1.15 + k * 0.22, 1.33 + j * 0.065, 1.45), 0.0)


func _build_counter() -> void:
	var wood := _mat(Color(0.52, 0.33, 0.18), 0.55)
	var steel := _mat(Color(0.78, 0.79, 0.81), 0.3, 0.65)
	var w := COUNTER_X1 - COUNTER_X0
	var cx := (COUNTER_X0 + COUNTER_X1) / 2.0
	_box(_stage, Vector3(w, COUNTER_Y - 0.03, 0.72), Vector3(cx, (COUNTER_Y - 0.03) / 2.0, 0.0), wood)
	_box(_stage, Vector3(w + 0.04, 0.04, 0.78), Vector3(cx, COUNTER_Y - 0.02, 0.0), steel)  # teräskansi
	_box(_stage, Vector3(w, 0.1, 0.02), Vector3(cx, 0.05, FRONT_Z - 0.005), _mat(Color(0.1, 0.1, 0.1)))  # sokkeli
	var x := COUNTER_X0 + 0.2
	while x < COUNTER_X1:  # pystyurat etupaneelissa
		_box(_stage, Vector3(0.015, COUNTER_Y - 0.2, 0.01), Vector3(x, 0.5, FRONT_Z - 0.006), _mat(Color(0.36, 0.22, 0.12)))
		x += 0.3
	# Tarjotinkisko: kolme teräsputkea tiskin edessä kannattimineen.
	for k in 3:
		_cyl(_stage, 0.013, 0.013, w, Vector3(cx, COUNTER_Y - 0.06, FRONT_Z - 0.08 - k * 0.07), steel, Vector3(0, 0, PI / 2), 10)
	var bx := COUNTER_X0 + 0.2
	while bx < COUNTER_X1:
		_box(_stage, Vector3(0.02, 0.03, 0.24), Vector3(bx, COUNTER_Y - 0.075, FRONT_Z - 0.12), steel)
		bx += 0.8
	# Takatiski (henkilökunnan puoli): matalampi taso takaseinää vasten, tarjotinpino.
	_box(_stage, Vector3(w, 0.9, 0.5), Vector3(cx, 0.45, 1.3), _mat(Color(0.86, 0.86, 0.84), 0.6))
	for k in 6:
		_box(_stage, Vector3(0.45, 0.02, 0.34), Vector3(-2.2, 0.91 + k * 0.022, 1.3), _mat(Color(0.42, 0.24, 0.14), 0.5))


## Lasivitriini linjaston päällä: kalteva etulasi asiakkaiden puolelle, kansilasi, päätylasit ja teräksiset reunat;
## sisällä teräksiset tarjottimet tuotteittain. Henkilökunnan puoli on auki.
func _build_vitriini() -> void:
	var x0 := -0.98
	var x1 := 0.72
	var w := x1 - x0
	var cx := (x0 + x1) / 2.0
	var steel := _mat(Color(0.8, 0.81, 0.83), 0.25, 0.7)
	_box(_stage, Vector3(w, 0.03, 0.52), Vector3(cx, COUNTER_Y + 0.015, 0.0), _mat(Color(0.94, 0.94, 0.92), 0.4))
	var front := _box(_stage, Vector3(w, 0.38, 0.006), Vector3(cx, COUNTER_Y + 0.19, -0.18), _glass(), Vector3(-0.55, 0, 0))
	front.set_meta("lasi", true)
	_box(_stage, Vector3(w, 0.006, 0.3), Vector3(cx, COUNTER_Y + 0.36, 0.1), _glass())
	for ex: float in [x0, x1]:
		_box(_stage, Vector3(0.006, 0.36, 0.5), Vector3(ex, COUNTER_Y + 0.18, 0.0), _glass())
		_box(_stage, Vector3(0.02, 0.38, 0.02), Vector3(ex, COUNTER_Y + 0.19, -0.25), steel)
	_box(_stage, Vector3(w, 0.02, 0.02), Vector3(cx, COUNTER_Y + 0.36, -0.06), steel)
	_box(_stage, Vector3(w, 0.02, 0.02), Vector3(cx, COUNTER_Y + 0.03, -0.26), steel)
	for i in range(1, TUOTTEET.size()):
		var t: Dictionary = TUOTTEET[i]
		var tx: float = t.x
		_box(_stage, Vector3(0.4, 0.012, 0.32), Vector3(tx, SHOW_Y, 0.02), _mat(Color(0.7, 0.71, 0.73), 0.3, 0.7))
		for r in 2:
			for c in 3:
				var p := Vector3(tx - 0.125 + c * 0.125, SHOW_Y + 0.006, -0.065 + r * 0.14)
				_tuote(_stage, String(t.id), p)


func _tuote(parent: Node3D, id: String, p: Vector3) -> Node3D:
	var n: Node3D = null
	match id:
		"munkki":
			n = _munkki(parent, p, 1.0)
		"kinuski":
			n = _kinuski(parent, p)
		"possu":
			n = _possu(parent, p)
		"leipa":
			n = _leipa(parent, p)
	if n != null:
		n.scale = Vector3.ONE * ITEM_K
	return n


## Sokerimunkki: pyöreä, hieman litteä, kullanruskea, vaalea paistovyö keskellä ja sokerirakeet.
func _munkki(parent: Node3D, p: Vector3, k: float) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	var r := 0.052 * k
	_sph(n, r, Vector3(0, r * 0.78, 0), _mat(Color(0.72, 0.42, 0.16), 0.8), Vector3(1, 0.78, 1))
	_torus(n, r * 0.97, r * 0.11, Vector3(0, r * 0.78, 0), _mat(Color(0.95, 0.85, 0.6), 0.9), Vector3.ZERO, Vector3(1, 0.6, 1))
	var sugar := _mat(Color(0.99, 0.98, 0.95), 0.6)
	for s in 14:
		var a := s * 2.39996
		var u := 0.25 + 0.7 * fmod(s * 0.618, 1.0)
		var dir := Vector3(cos(a) * sqrt(1.0 - u * u), u, sin(a) * sqrt(1.0 - u * u))
		_box(n, Vector3(0.007, 0.006, 0.007) * k, Vector3(dir.x * r, r * 0.78 + dir.y * r * 0.78, dir.z * r), sugar)
	return n


## Kinuskimunkki: munkki, jonka päällä kiiltävä kinuskikuorrute (vaalean ruskea, valuva reuna).
func _kinuski(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	var r := 0.052
	_sph(n, r, Vector3(0, r * 0.78, 0), _mat(Color(0.72, 0.42, 0.16), 0.8), Vector3(1, 0.78, 1))
	var glaze := _mat(Color(0.5, 0.27, 0.08), 0.12)
	_sph(n, r * 1.05, Vector3(0, r * 0.9, 0), glaze, Vector3(1, 0.66, 1))
	for d in 5:
		var a := d * TAU / 5.0 + 0.4
		_sph(n, r * 0.17, Vector3(cos(a) * r * 0.9, r * 0.82, sin(a) * r * 0.9), glaze, Vector3(1, 1.3, 1))
	_sph(n, r * 0.35, Vector3(0, r * 1.33, 0), _glow(Color(0.85, 0.6, 0.3), 0.05), Vector3(1, 0.15, 1))  # kiilto
	return n


## Munkkipossu: litteä, pyöreäkulmainen suorakaide, sokeroitu, omenahillo sisällä (näkyy sivun saumasta).
func _possu(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.035
	cap.height = 0.13
	body.mesh = cap
	body.material_override = _mat(Color(0.78, 0.5, 0.22), 0.8)
	body.rotation = Vector3(0, 0, PI / 2)
	body.scale = Vector3(0.9, 1.0, 1.35)
	body.position = Vector3(0, 0.033, 0)
	n.add_child(body)
	_box(n, Vector3(0.1, 0.006, 0.07), Vector3(0, 0.034, 0), _mat(Color(0.93, 0.83, 0.58), 0.9))  # paistovyö
	var sugar := _mat(Color(0.99, 0.98, 0.95), 0.6)
	for s in 12:
		_box(n, Vector3(0.007, 0.005, 0.007), Vector3(-0.05 + fmod(s * 0.37, 1.0) * 0.1, 0.063, -0.03 + fmod(s * 0.61, 1.0) * 0.06), sugar)
	_box(n, Vector3(0.03, 0.008, 0.012), Vector3(0.0, 0.034, -0.044), _mat(Color(0.75, 0.25, 0.12), 0.3))  # hilloa saumassa
	return n


## Voileipä: tumma leipäviipale, voi, juusto, kinkku, kurkku ja tomaatti.
func _leipa(parent: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	_box(n, Vector3(0.1, 0.018, 0.085), Vector3(0, 0.009, 0), _mat(Color(0.36, 0.22, 0.12), 0.95))
	_box(n, Vector3(0.094, 0.004, 0.08), Vector3(0, 0.02, 0), _mat(Color(0.96, 0.88, 0.55), 0.5))
	_box(n, Vector3(0.09, 0.004, 0.075), Vector3(0.004, 0.024, 0.0), _mat(Color(0.98, 0.82, 0.3), 0.6), Vector3(0, 0.15, 0))
	_box(n, Vector3(0.085, 0.005, 0.07), Vector3(-0.004, 0.029, 0.002), _mat(Color(0.95, 0.6, 0.6), 0.5), Vector3(0, -0.2, 0))
	for k in 2:
		_cyl(n, 0.017, 0.017, 0.005, Vector3(-0.025 + k * 0.03, 0.034, -0.014), _mat(Color(0.35, 0.6, 0.25), 0.5))
		_cyl(n, 0.013, 0.013, 0.005, Vector3(-0.025 + k * 0.03, 0.035, -0.014), _mat(Color(0.82, 0.9, 0.7), 0.5))
	_cyl(n, 0.02, 0.02, 0.006, Vector3(0.02, 0.036, 0.02), _mat(Color(0.86, 0.15, 0.1), 0.35))
	return n


## Kahvikuppi lautasella (valkoinen posliini, korva). Täyttö = sisällä nouseva kahvikiekko.
func _cup_mesh(parent: Node3D, p: Vector3, fill: float) -> Node3D:
	var n := Node3D.new()
	n.position = p
	parent.add_child(n)
	var white := _mat(Color(0.97, 0.97, 0.95), 0.25)
	_cyl(n, 0.07, 0.055, 0.012, Vector3(0, 0.006, 0), white)
	_cyl(n, 0.042, 0.032, 0.075, Vector3(0, 0.05, 0), white)
	_torus(n, 0.02, 0.005, Vector3(0.045, 0.055, 0), white, Vector3(PI / 2, 0, 0))
	var coffee := _cyl(n, 0.039, 0.039, 0.004, Vector3(0, 0.02 + 0.065 * fill, 0), _mat(Color(0.18, 0.09, 0.04), 0.15))
	coffee.visible = fill > 0.02
	n.set_meta("coffee", coffee)
	return n


## Kahvisäiliö (teräksinen termossäiliö jalustalla): mittalasi edessä, hana ja vipu, tippa-allas ritilöineen.
func _build_coffee() -> void:
	var steel := _mat(Color(0.8, 0.81, 0.83), 0.25, 0.75)
	var cx: float = TUOTTEET[0].x
	_box(_stage, Vector3(0.3, 0.12, 0.3), Vector3(cx, COUNTER_Y + 0.06, 0.08), _mat(Color(0.12, 0.12, 0.12), 0.5))
	_cyl(_stage, 0.15, 0.15, 0.52, Vector3(cx, COUNTER_Y + 0.38, 0.08), steel, Vector3.ZERO, 28)
	_cyl(_stage, 0.155, 0.155, 0.04, Vector3(cx, COUNTER_Y + 0.66, 0.08), _mat(Color(0.1, 0.1, 0.1), 0.4))
	_sph(_stage, 0.03, Vector3(cx, COUNTER_Y + 0.69, 0.08), _mat(Color(0.1, 0.1, 0.1), 0.4))
	# Mittalasi
	_cyl(_stage, 0.012, 0.012, 0.34, Vector3(cx + 0.06, COUNTER_Y + 0.36, -0.067), _glass(Color(0.9, 0.95, 1.0, 0.3)))
	_cyl(_stage, 0.008, 0.008, 0.26, Vector3(cx + 0.06, COUNTER_Y + 0.32, -0.067), _mat(Color(0.2, 0.1, 0.05), 0.2))
	# Hana ja vipu
	# Hana kupin reunan (n. 0,13 m) yläpuolella.
	_box(_stage, Vector3(0.04, 0.04, 0.08), Vector3(cx, COUNTER_Y + 0.235, -0.1), steel)
	_cyl(_stage, 0.012, 0.015, 0.04, Vector3(cx, COUNTER_Y + 0.2, -0.14), steel)
	_lever = Node3D.new()
	_lever.position = Vector3(cx, COUNTER_Y + 0.265, -0.12)
	_stage.add_child(_lever)
	_box(_lever, Vector3(0.02, 0.09, 0.02), Vector3(0, 0.045, 0), _mat(Color(0.08, 0.08, 0.08), 0.4))
	_sph(_lever, 0.016, Vector3(0, 0.09, 0), _mat(Color(0.75, 0.1, 0.08), 0.3))
	# Tippa-allas
	_box(_stage, Vector3(0.18, 0.02, 0.14), Vector3(cx, COUNTER_Y + 0.01, -0.16), steel)
	for k in 5:
		_box(_stage, Vector3(0.16, 0.004, 0.006), Vector3(cx, COUNTER_Y + 0.022, -0.21 + k * 0.025), _mat(Color(0.4, 0.4, 0.42), 0.3, 0.6))
	_stream = _cyl(_stage, 0.007, 0.006, 1.0, Vector3.ZERO, _mat(Color(0.25, 0.12, 0.04), 0.1))
	_stream.visible = false
	# Kuppipino säiliön vieressä
	for k in 4:
		_cup_mesh(_stage, Vector3(cx + 0.3, COUNTER_Y + k * 0.015, 0.1), 0.0).scale = Vector3.ONE
	_cup = _cup_mesh(_stage, CUP_AT, 0.0)
	_cup.scale = Vector3.ONE * ITEM_K
	_spill = CPUParticles3D.new()
	_spill.emitting = false
	_spill.one_shot = true
	_spill.amount = 40
	_spill.lifetime = 0.7
	_spill.explosiveness = 0.8
	_spill.direction = Vector3(0, 1, 0)
	_spill.spread = 70.0
	_spill.initial_velocity_min = 0.4
	_spill.initial_velocity_max = 0.9
	_spill.gravity = Vector3(0, -6, 0)
	_spill.scale_amount_min = 0.6
	var dm := SphereMesh.new()
	dm.radius = 0.006
	dm.height = 0.012
	dm.material = _mat(Color(0.25, 0.12, 0.05), 0.1)
	_spill.mesh = dm
	_spill.position = CUP_AT + Vector3(0, 0.09, 0)
	_stage.add_child(_spill)


## Kassakone asiakkaiden puolelle: beige runko, näppäimistö, vihreä näyttö ja rahalaatikko.
func _build_kassa() -> void:
	var beige := _mat(Color(0.86, 0.82, 0.72), 0.5)
	var k := Node3D.new()
	k.position = KASSA_AT
	_stage.add_child(k)
	_box(k, Vector3(0.36, 0.09, 0.36), Vector3(0, 0.045, 0), beige)
	_box(k, Vector3(0.32, 0.08, 0.22), Vector3(0, 0.12, 0.03), beige, Vector3(0.45, 0, 0))
	for r in 4:
		for c in 5:
			_box(k, Vector3(0.035, 0.012, 0.028), Vector3(-0.1 + c * 0.05, 0.15 + r * 0.018, 0.08 - r * 0.04),
				_mat(Color(0.25, 0.25, 0.27) if c < 4 else Color(0.75, 0.2, 0.15), 0.4), Vector3(0.45, 0, 0))
	_box(k, Vector3(0.16, 0.06, 0.04), Vector3(0, 0.26, 0.12), beige)
	_box(k, Vector3(0.13, 0.035, 0.005), Vector3(0, 0.265, 0.098), _glow(Color(0.3, 0.95, 0.5), 0.8))
	_box(k, Vector3(0.36, 0.008, 0.005), Vector3(0, 0.05, -0.181), _mat(Color(0.3, 0.28, 0.25)))


func _make_tray() -> Node3D:
	var n := Node3D.new()
	var brown := _mat(Color(0.48, 0.27, 0.15), 0.45)
	_box(n, Vector3(0.44, 0.01, 0.32), Vector3(0, 0.005, 0), brown)
	for s: float in [-1.0, 1.0]:
		_box(n, Vector3(0.44, 0.022, 0.012), Vector3(0, 0.011, s * 0.155), brown)
		_box(n, Vector3(0.012, 0.022, 0.32), Vector3(s * 0.215, 0.011, 0), brown)
	return n


func _tray_slot(i: int) -> Vector3:
	var slots := [Vector3(-0.1, 0.01, 0.05), Vector3(0.1, 0.01, 0.05), Vector3(-0.1, 0.01, -0.07), Vector3(0.1, 0.01, -0.07)]
	return TRAY_AT + (slots[i % slots.size()] as Vector3)


## Kamera asiakkaiden puolelta: kahvisäiliö, linjasto, tarjotin, kassa, etumainen varusmies (pää ja vyötärö), sisar ja
## pelaaja kuvaan ja tuotteet mahdollisimman isoina. Projisoidaan ruudukosta (paikka ja polttoväli), ei arvata: ensin
## vähiten rajauksen yli meneviä pisteitä, sitten isoin munkki ja linjaston kansi n. 60 %:n korkeudella.
func _frame_cam() -> void:
	var size := Vector2(_vp.size)
	var mid_x: float = (float(TUOTTEET[1].x) + float(TUOTTEET[TUOTTEET.size() - 1].x)) / 2.0
	var pts: Array[Vector3] = [CUP_AT + Vector3(0.05, 0.05, 0), Vector3(float(TUOTTEET[0].x), COUNTER_Y + 0.7, 0.08), TRAY_AT,
		KASSA_AT + Vector3(-0.15, 0.1, 0), CUST_AT + Vector3(0, 1.82, 0), CUST_AT + Vector3(-0.2, 1.0, 0), CUST_AT + Vector3(0.2, 1.0, 0),
		SISAR_AT + Vector3(0, 1.66, 0), Vector3(mid_x, 1.8, STAFF_Z), Vector3(float(TUOTTEET[0].x), 1.8, STAFF_Z)]
	var best := Vector2(INF, INF)
	var be := Vector3(-0.3, 1.9, -2.8)
	var bl := Vector3(-0.4, COUNTER_Y + 0.2, 0.1)
	var bf := 45.0
	for fov: float in [40.0, 44.0, 48.0, 52.0]:
		_cam.fov = fov
		for xi in 9:
			for yi in 6:
				for zi in 9:
					var eye := Vector3(-0.9 + xi * 0.15, 1.55 + yi * 0.15, -1.9 - zi * 0.18)
					var look := Vector3(-0.35, COUNTER_Y + 0.25, 0.1)
					_cam.look_at_from_position(eye, look)
					var miss := 0
					for p: Vector3 in pts:
						if _cam.is_position_behind(p):
							miss += 3
							continue
						var sp := _cam.unproject_position(p)
						if sp.x < size.x * 0.02 or sp.x > size.x * 0.98 or sp.y < size.y * 0.05 or sp.y > size.y * 0.93:
							miss += 1
					var top := _cam.unproject_position(Vector3(mid_x, COUNTER_Y, FRONT_Z))
					var m0 := _cam.unproject_position(Vector3(float(TUOTTEET[1].x) - 0.052, SHOW_Y + 0.04, -0.06))
					var m1 := _cam.unproject_position(Vector3(float(TUOTTEET[1].x) + 0.052, SHOW_Y + 0.04, -0.06))
					var px := m0.distance_to(m1)
					var score := absf(top.y / size.y - 0.62) * 2.0 - minf(px, 60.0) / size.y * 20.0
					var key := Vector2(miss, score)
					if key.x < best.x or (key.x == best.x and key.y < best.y):
						best = key
						be = eye
						bl = look
						bf = fov
	_cam.fov = bf
	_cam.look_at_from_position(be, bl)


# --- Pelilogiikka -----------------------------------------------------------------------------------------------

func _say(text: String, secs: float) -> void:
	_msg = text
	_msg_t = secs


func _bubble_say(who: Node3D, text: String, h := 1.9, secs := 3.0) -> void:
	_bubble_node = who
	_bubble = text
	Ilmeet.repliikki(who, text)
	_bubble_t = secs
	_bubble_h = h


func _clock_min() -> float:
	return clock0 + _t / SHIFT * SHIFT_GAME_MIN


func _queue_pos(i: int) -> Vector3:
	if i == 0:
		return CUST_AT
	return CUST_AT + Vector3(-0.15 - 0.58 * i, 0.0, -0.32 * i)


func _queue() -> Array[Dictionary]:
	var q: Array[Dictionary] = []
	for c in _custs:
		if c.state != "leave":
			q.append(c)
	return q


func _spawn(rush: bool) -> void:
	if _queue().size() >= MAX_QUEUE:
		return
	var total := 0
	for o: Array in TILAUKSET:
		total += int(o[2])
	var pick := _rng.randi_range(0, total - 1)
	var order: Array = TILAUKSET[0]
	for o: Array in TILAUKSET:
		pick -= int(o[2])
		if pick < 0:
			order = o
			break
	var hair: Color = [Color(0.2, 0.14, 0.1), Color(0.78, 0.62, 0.3), Color(0.1, 0.08, 0.07), Color(0.55, 0.3, 0.12),
		Color(0.7, 0.55, 0.3)][_rng.randi_range(0, 4)]
	var hgt := _rng.randf_range(1.72, 1.9)
	var shirt := Color(0.4, 0.42, 0.32) if not rush else Color(0.33, 0.36, 0.25)
	var pants := Color(0.29, 0.31, 0.23) if not rush else Color(0.25, 0.26, 0.19)
	var look := {"shirt": shirt, "pants": pants, "shoes": Color(0.08, 0.08, 0.08), "shoe": "saapas", "hair": "Hair_Buzzed",
		"hair_color": hair, "height": hgt, "skin": Color(1.0, 0.86, 0.76).lerp(Color(0.92, 0.74, 0.62), _rng.randf()),
		"bulk": _rng.randf_range(-0.1, 0.2)}
	var c: Node3D = Looks.make(_stage, look)
	c.position = DOOR_AT + Vector3(0, 0, _rng.randf_range(-0.3, 0.3))
	if rush:  # metsästä tullut: baretti olalla ei, mutta kosteat housut ja havunneulasia (tummempi asu)
		pass
	c.play.call_deferred("Walk", 0.1)
	var all: Array[String] = []
	for s in order[1]:
		all.append(String(s))
	_custs.append({"node": c, "line": String(order[0]), "all": all, "left": all.duplicate(), "pat": 1.0, "wait": 0.0,
		"state": "walk", "h": hgt, "rush": rush, "anim": "Walk", "path": []})


func _process(delta: float) -> void:
	_msg_t -= delta
	_bubble_t -= delta
	if _done:
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	if _phase == "vuoro":
		_t += delta
		_tick_spawn(delta)
		if bot:
			_tick_bot(delta)
		else:
			_tick_input(delta)
		_tick_pour(delta)
		if _t >= SHIFT:
			_finish()
	elif _phase == "loppu":
		var press := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")
		if (bot and _t > SHIFT + 6.0) or (not bot and press and _t > SHIFT + 1.0):
			_end(false)
			return
		_t += delta
	_tick_custs(delta)
	_animate(delta)
	_update_keys()
	_hud_c.queue_redraw()


func _tick_spawn(delta: float) -> void:
	if not _rush and _t >= RUSH_AT:
		_rush = true
		_rush_spawn = 4
		_spawn_t = 0.4
		_say("Ovi paukkuu: komppania tuli metsästä! Jono kasvaa ovelle asti.", 4.5)
		Sfx.play("door", -4.0)
		_sisar_line(SISAR_RUSH[0])
	if _t > SHIFT - 14.0:
		return
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	if _rush_spawn > 0:
		_rush_spawn -= 1
		_spawn(true)
		_spawn_t = 0.8
	elif _rush and _t < RUSH_END:
		_spawn(true)
		_spawn_t = _rng.randf_range(5.0, 7.5)
	else:
		_spawn(false)
		_spawn_t = _rng.randf_range(9.0, 14.0)


func _tick_input(delta: float) -> void:
	_cooldown -= delta
	if Input.is_action_just_pressed("left"):
		_move_sel(-1)
	elif Input.is_action_just_pressed("right"):
		_move_sel(1)
	if _sel == 0:
		if Input.is_action_just_pressed("interact"):
			_set_pour(true)
		elif Input.is_action_just_released("interact"):
			_set_pour(false)
	elif Input.is_action_just_pressed("interact"):
		take()


## Botti (testi): hakee etumaisen tilauksen tuotteet, kaataa kahvin bot_fill-täyteen.
func _tick_bot(delta: float) -> void:
	_cooldown -= delta
	_bot_t -= delta
	var q := _queue()
	if q.is_empty() or q[0].state != "front" or _flying > 0:
		_set_pour(false)
		return
	var need: Array = q[0].left
	if need.is_empty():
		return
	var want: String = need[0]
	if bot_wrong > 0.0 and _rng.randf() < bot_wrong * delta * 3.0:
		want = String(TUOTTEET[_rng.randi_range(1, TUOTTEET.size() - 1)].id)
	var idx := 0
	for i in TUOTTEET.size():
		if TUOTTEET[i].id == want:
			idx = i
	if idx != _sel:
		_set_pour(false)
		if _bot_t <= 0.0:
			_move_sel(1 if idx > _sel else -1)
			_bot_t = 0.16
		return
	if _sel == 0:
		_set_pour(_fill < bot_fill and _spill_t <= 0.0)
	elif _cooldown <= 0.0 and _bot_t <= 0.0:
		take()
		_bot_t = 0.25


func _move_sel(d: int) -> void:
	var n := clampi(_sel + d, 0, TUOTTEET.size() - 1)
	if n != _sel:
		_set_pour(false)
		_sel = n
		Sfx.play("step_hard", -18.0, 1.2)


func _set_pour(on: bool) -> void:
	if on and (_sel != 0 or _cup == null or _spill_t > 0.0):
		on = false
	if on == _pouring:
		return
	_pouring = on
	if on:
		Sfx.play("kaato", -8.0)
		_me.play("Interact", 0.15)
	else:
		_me.play("Idle", 0.25)
		if _cup != null and _fill >= CUP_OK:  # yli 1,04 läikkyy jo kaadettaessa (_overflow)
			_send_cup()
		elif _cup != null and _fill > 0.05 and not _vajaa_said:
			_vajaa_said = true
			_sisar_line(SISAR_HUOM[0])


func _tick_pour(delta: float) -> void:
	_spill_t -= delta
	_lever.rotation.x = lerpf(_lever.rotation.x, 0.7 if _pouring else 0.0, minf(1.0, delta * 14.0))
	if _pouring and _cup != null:
		_fill += POUR_RATE * delta
		var coffee: MeshInstance3D = _cup.get_meta("coffee")
		coffee.visible = true
		coffee.position.y = 0.02 + 0.065 * minf(_fill, 1.0)  # kupin omassa (skaalatussa) koordinaatistossa
		if _fill > 1.04:
			_overflow()
	var tap := Vector3(TUOTTEET[0].x, COUNTER_Y + 0.18, -0.14)
	_stream.visible = _pouring
	if _pouring:
		var bottom := CUP_AT.y + (0.02 + 0.065 * minf(_fill, 1.0)) * ITEM_K
		_stream.position = Vector3(tap.x, (tap.y + bottom) / 2.0, -0.15)
		_stream.scale = Vector3(1.0, tap.y - bottom, 1.0)


## Kuppi läikkyi yli: roiske, kuppi pois ja uusi tilalle hetken päästä.
func _overflow() -> void:
	_r.kaatui += 1
	_spill.restart()
	_spill.emitting = true
	Sfx.play("glass", -6.0, 0.8)
	var old := _cup
	_cup = null  # ensin pois, ettei kaadon lopetus lähetä läikkynyttä kuppia tarjottimelle
	_set_pour(false)
	_spill_t = 0.9
	_sisar_line(SISAR_HUOM[2])
	var tw := create_tween()
	tw.tween_property(old, "scale", Vector3(0.01, 0.01, 0.01), 0.35)
	tw.tween_callback(old.queue_free)
	tw.tween_callback(_new_cup).set_delay(0.5)


func _new_cup() -> void:
	_fill = 0.0
	_vajaa_said = false
	_cup = _cup_mesh(_stage, CUP_AT, 0.0)
	_cup.scale = Vector3(0.2, 0.2, 0.2)
	create_tween().tween_property(_cup, "scale", Vector3.ONE * ITEM_K, 0.2)
	Sfx.play("kilahdus", -13.0, 1.2)


func _send_cup() -> void:
	var c := _cup
	_cup = null
	_fly(c, "kahvi")
	get_tree().create_timer(0.45).timeout.connect(func() -> void:
		if not _done:
			_new_cup())


## Ota valittu tuote vitriinistä tarjottimelle (testi kutsuu suoraan).
func take() -> void:
	if _sel == 0 or _cooldown > 0.0 or _phase != "vuoro":
		return
	_cooldown = 0.3
	var t: Dictionary = TUOTTEET[_sel]
	var n := _tuote(_stage, String(t.id), Vector3(float(t.x), SHOW_Y + 0.01, 0.1))
	_me.play("Interact", 0.1)
	Sfx.nappi("poiminta", -2.0)
	_fly(n, String(t.id))


func _fly(n: Node3D, id: String) -> void:
	_flying += 1
	var slot := _tray_slot(_tray_items.size())
	var from := n.position
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		n.position = from.lerp(slot, k) + Vector3(0, sin(k * PI) * 0.22, 0), 0.0, 1.0, 0.42)
	tw.tween_callback(func() -> void:
		_flying -= 1
		_arrive(n, id))
	_tray_items.append(n)


## Tuote osui tarjottimelle: kuuluuko etumaisen tilaukseen?
func _arrive(n: Node3D, id: String) -> void:
	if _done:
		return
	var q := _queue()
	var front: Dictionary = q[0] if not q.is_empty() and q[0].state == "front" else {}
	if not front.is_empty() and (front.left as Array).has(id):
		(front.left as Array).erase(id)
		Sfx.play("cloth", -14.0, 1.3)
		if (front.left as Array).is_empty():
			_serve(front)
		return
	# Väärä tuote tai ei asiakasta: takaisin.
	if not front.is_empty():
		_r.vaarin += 1
		front.pat = maxf(0.05, float(front.pat) - 0.12)
		_bubble_say(front.node, VAARIN[_rng.randi_range(0, VAARIN.size() - 1)], float(front.h))
		Sfx.palaute("virhe", -4.0)
	_tray_items.erase(n)
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
	tw.tween_callback(n.queue_free)


func _serve(c: Dictionary) -> void:
	_r.palveltu += 1
	var sum := 0.0
	for id: String in c.all:
		for t: Dictionary in TUOTTEET:
			if t.id == id:
				sum += float(t.hinta)
	_r.kassa += sum
	_bubble_say(c.node, KIITOS[_rng.randi_range(0, KIITOS.size() - 1)], float(c.h), 2.0)
	_sisar.play("Interact", 0.15)
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		if is_instance_valid(_sisar):
			_sisar.play("Idle", 0.3))
	Sfx.play("coin", -6.0)
	get_tree().create_timer(0.25).timeout.connect(func() -> void: Sfx.play("bell", -14.0, 1.6))
	if _r.palveltu % 6 == 3:
		_sisar_line(SISAR_HUOM[4] if _r.lahti == 0 else SISAR_HUOM[5])
	c.state = "leave"
	c.path = [CUST_AT + Vector3(-0.4, 0, -1.1), DOOR_AT + Vector3(0, 0, -0.8)]
	_clear_tray(0.5)


func _clear_tray(delay: float) -> void:
	var items := _tray_items.duplicate()
	_tray_items.clear()
	for n: Node3D in items:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
		tw.tween_callback(n.queue_free)
	if not items.is_empty():
		get_tree().create_timer(delay).timeout.connect(func() -> void: Sfx.nappi("poiminta", -5.0))


func _sisar_line(t: String) -> void:
	if _sisar_t > 0.0 and _bubble_node == _sisar:
		return
	_bubble_say(_sisar, t, 1.72, 3.0)
	_sisar_t = 3.0


func _tick_custs(delta: float) -> void:
	_sisar_t -= delta
	var q := _queue()
	for i in q.size():
		var c: Dictionary = q[i]
		var target := _queue_pos(i)
		var node: Node3D = c.node
		var d := Vector3(target.x - node.position.x, 0, target.z - node.position.z)
		if d.length() > 0.05:
			_walk(c, d, delta)
			if c.state == "front":
				c.state = "queue"
		else:
			_anim(c, "Idle")
			node.rotation.y = lerp_angle(node.rotation.y, PI, minf(1.0, delta * 8.0))
			if i == 0 and c.state != "front" and _phase == "vuoro":
				c.state = "front"
				c.pat = 1.0
				_bubble_say(node, String(c.line), float(c.h), 3.5)
			elif i > 0:
				c.state = "queue"
		if _phase != "vuoro":
			continue
		if c.state == "front":
			c.pat = float(c.pat) - delta / (PATIENCE_RUSH if c.rush else PATIENCE)
			if c.pat <= 0.0:
				_leave(c, LAHTO[_rng.randi_range(0, LAHTO.size() - 1)])
		elif c.state == "queue":
			c.wait = float(c.wait) + delta
			if i >= 2 and c.wait > QUEUE_PATIENCE:
				_leave(c, JONO_LAHTO[_rng.randi_range(0, JONO_LAHTO.size() - 1)])
	for c: Dictionary in _custs.duplicate():
		if c.state != "leave":
			continue
		var node: Node3D = c.node
		var path: Array = c.path
		if path.is_empty():
			_custs.erase(c)
			node.queue_free()
			continue
		var tgt: Vector3 = path[0]
		var d := Vector3(tgt.x - node.position.x, 0, tgt.z - node.position.z)
		if d.length() < 0.1:
			path.pop_front()
		else:
			_walk(c, d, delta)


func _walk(c: Dictionary, d: Vector3, delta: float) -> void:
	var node: Node3D = c.node
	var step := minf(d.length(), WALK * delta)
	node.position += d.normalized() * step
	node.rotation.y = lerp_angle(node.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 10.0))
	_anim(c, "Walk")


func _anim(c: Dictionary, a: String) -> void:
	if c.anim != a:
		c.anim = a
		(c.node as Node3D).play(a, 0.2)


func _leave(c: Dictionary, line: String) -> void:
	_r.lahti += 1
	_bubble_say(c.node, line, float(c.h), 3.0)
	Sfx.palaute("virhe", -8.0)
	var was_front: bool = c.state == "front"
	c.state = "leave"
	c.path = [(c.node as Node3D).position + Vector3(-0.3, 0, -1.0), DOOR_AT + Vector3(0, 0, -0.8)]
	if was_front:
		_clear_tray(0.0)


func _finish() -> void:
	_phase = "loppu"
	_set_pour(false)
	var s: int = _r.palveltu
	var l: int = _r.lahti
	if s >= 14 and l == 0:
		_r.arvosana = "Kiitettävä"
	elif s >= 10 and l <= 2:
		_r.arvosana = "Hyvä"
	elif s >= 5:
		_r.arvosana = "Tyydyttävä"
	else:
		_r.arvosana = "Välttävä"
	_r.pass = s >= 5
	if _r.pass:
		Riemu.juhli(self, [_sisar], 2 if _r.arvosana == "Kiitettävä" else 1, 3.0)
	Sfx.palaute("voitto" if _r.pass else "havio")
	_bubble_t = 0.0  # sisaren loppurepliikki on loppupaneelissa
	_msg_t = 0.0


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	_r.quit = q
	finished.emit(_r.duplicate())
	queue_free()


func quit() -> void:
	_end(true)


func _animate(delta: float) -> void:
	var tx: float = TUOTTEET[_sel].x
	var dx := tx - _me.position.x
	if absf(dx) > 0.02:
		_me.position.x += signf(dx) * minf(absf(dx), 2.2 * delta)
		_me.rotation.y = lerp_angle(_me.rotation.y, -PI / 2.0 * signf(dx), minf(1.0, delta * 14.0))
		if not _me_moving:
			_me_moving = true
			_me.play("Walk", 0.1)
	else:
		_me.rotation.y = lerp_angle(_me.rotation.y, 0.0, minf(1.0, delta * 12.0))
		if _me_moving:
			_me_moving = false
			_me.play("Idle", 0.2)
	var mp := Vector3(tx, COUNTER_Y + (0.86 if _sel == 0 else 0.5) + sin(_t * 5.0) * 0.015, 0.02 if _sel == 0 else 0.0)
	_marker.position = mp


func _update_keys() -> void:
	if _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("interact"))
	elif _sel == 0:
		_keys.set_text("%s valitse   %s pohjassa: kaada kahvia (irti, kun kuppi on täynnä)   %s lopeta" % [Settings.pair("left", "right"),
			Settings.cap("interact"), Settings.cap("mount")])
	else:
		_keys.set_text("%s valitse   %s tarjottimelle   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("interact"),
			Settings.cap("mount")])


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.78)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(10)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 5
	_hud_c.draw_style_box(sb, r)


func _nimi(id: String) -> String:
	for t: Dictionary in TUOTTEET:
		if t.id == id:
			return String(t.nimi)
	return id


func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


func _draw_hud() -> void:
	var sz := _hud_c.size
	# Vasen yläkulma: vuoro, kello, tilanne.
	var gx := 24.0
	var gy := 22.0
	_panel(Rect2(gx - 10, gy - 8, 330, 112))
	var cm := int(_clock_min())
	_text("SOTILASKOTI  %d.%02d" % [cm / 60, cm % 60], Vector2(gx, gy + 14), 20, Color(1, 0.9, 0.6))
	var prog := clampf(_t / SHIFT, 0.0, 1.0)
	_hud_c.draw_rect(Rect2(gx, gy + 22, 306, 5), Color(1, 1, 1, 0.15))
	_hud_c.draw_rect(Rect2(gx, gy + 22, 306 * prog, 5), Color(1, 0.8, 0.35))
	_text("Palveltu %d    Lähti %d    Kassassa %s mk" % [_r.palveltu, _r.lahti, _eur(_r.kassa)], Vector2(gx, gy + 50), 16, Color(0.92, 0.92, 0.92))
	var q := _queue()
	_text("Jonossa %d%s" % [q.size(), "   RUUHKA" if _rush and _t < RUSH_END else ""], Vector2(gx, gy + 76), 16,
		Color(1, 0.6, 0.4) if _rush and _t < RUSH_END else Color(0.92, 0.92, 0.92))
	# Tilauslappu: etumaisen tilaus, rastit ja kärsivällisyys.
	if not q.is_empty() and q[0].state == "front" and _phase == "vuoro":
		var c: Dictionary = q[0]
		var all: Array = c.all
		var r := Rect2(gx - 10, gy + 116, 330, 44 + all.size() * 24)
		_panel(r, Color(0.96, 0.94, 0.86, 0.94))
		_text("TILAUS", Vector2(gx, gy + 140), 16, Color(0.3, 0.25, 0.15))
		var left: Array = (c.left as Array).duplicate()
		var done_n := {}
		for id: String in all:
			done_n[id] = int(done_n.get(id, 0)) + 1
		for id: String in left:
			done_n[id] = int(done_n[id]) - 1
		var shown := {}
		for i in all.size():
			var id: String = all[i]
			shown[id] = int(shown.get(id, 0)) + 1
			var ok: bool = int(shown[id]) <= int(done_n[id])
			var y := gy + 166 + i * 24.0
			_hud_c.draw_rect(Rect2(gx + 2, y - 14, 16, 16), Color(0.25, 0.2, 0.12), false, 2.0)
			if ok:
				_hud_c.draw_polyline(PackedVector2Array([Vector2(gx + 4, y - 7), Vector2(gx + 9, y - 1), Vector2(gx + 20, y - 18)]),
					Color(0.15, 0.55, 0.2), 3.0)
			_hud_c.draw_string(_font(), Vector2(gx + 28, y), _nimi(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
				Color(0.45, 0.42, 0.35) if ok else Color(0.12, 0.1, 0.08))
		var pat := clampf(float(c.pat), 0.0, 1.0)
		_hud_c.draw_rect(Rect2(gx + 170, gy + 128, 140, 10), Color(0, 0, 0, 0.15))
		_hud_c.draw_rect(Rect2(gx + 170, gy + 128, 140 * pat, 10), Color(0.35, 0.7, 0.3).lerp(Color(0.85, 0.25, 0.2), 1.0 - pat))
	# Valitun paikan nimi linjaston etureunan alla.
	if _phase == "vuoro":
		var t: Dictionary = TUOTTEET[_sel]
		var sp := _cam.unproject_position(Vector3(float(t.x), COUNTER_Y - 0.12, FRONT_Z - 0.2))
		var label := "%s %s mk" % [String(t.nimi).to_upper(), _eur(float(t.hinta))]
		_text(label, Vector2(sp.x - 120, sp.y), 18, Color(1, 0.92, 0.55), 240.0, HORIZONTAL_ALIGNMENT_CENTER)
		# Kahvimittari kupin vieressä.
		if _sel == 0:
			var cp := _cam.unproject_position(CUP_AT + Vector3(-0.12, 0.05, 0))
			var bh := 90.0
			var br := Rect2(cp.x - 8, cp.y - bh / 2.0, 16, bh)
			_hud_c.draw_rect(br.grow(3), Color(0, 0, 0, 0.55))
			_hud_c.draw_rect(Rect2(br.position.x, br.end.y - bh * minf(_fill, 1.0), 16, bh * minf(_fill, 1.0)), Color(0.45, 0.25, 0.1))
			_hud_c.draw_rect(Rect2(br.position.x - 4, br.end.y - bh * 1.0, 24, bh * (1.0 - CUP_OK)), Color(0.3, 0.9, 0.4, 0.35))
			_hud_c.draw_rect(Rect2(br.position.x - 4, br.end.y - bh * 1.0 - 2, 24, 2), Color(1, 0.3, 0.25))
	# Kerronta
	if _msg_t > 0.0 and _msg != "":
		var w := minf(sz.x - 420.0, 760.0)
		var lines := _wrap(_msg, 20, w - 28.0)
		var h := 14.0 + lines.size() * 24.0
		var r := Rect2(360.0 + (sz.x - 380.0 - w) / 2.0, 22.0, w, h)
		_panel(r, Color(0.07, 0.07, 0.1, 0.84))
		for i in lines.size():
			_text(lines[i], Vector2(r.position.x + 14, r.position.y + 24 + i * 24.0), 20, Color(1, 1, 1))
	# Puhekupla puhujan pään yllä.
	if _bubble_t > 0.0 and _bubble != "" and is_instance_valid(_bubble_node):
		var hp: Vector3 = _bubble_node.global_position + Vector3(0, _bubble_h + 0.05, 0)
		if not _cam.is_position_behind(hp):
			var sp2 := _cam.unproject_position(hp)
			var lines2 := _wrap(_bubble, 18, 260.0)
			var bw2 := 280.0
			var bh2 := 12.0 + lines2.size() * 22.0
			var brc := Rect2(clampf(sp2.x - bw2 / 2.0, 10.0, sz.x - bw2 - 10.0), clampf(sp2.y - bh2 - 40.0, 150.0, sz.y - 200.0), bw2, bh2)
			_hud_c.draw_style_box(_bubble_box(), brc)
			var tip := Vector2(clampf(sp2.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
			var aim := Vector2(clampf(sp2.x, 0.0, sz.x), maxf(sp2.y, brc.end.y + 14.0))
			_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), aim]), Color(0.96, 0.96, 0.92))
			for i in lines2.size():
				_text(lines2[i], Vector2(brc.position.x + 10, brc.position.y + 20 + i * 22.0), 18, Color(0.1, 0.1, 0.12))
	if _phase == "loppu":
		var cw := 460.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y - 276.0 - 66.0, cw, 276.0)  # tiskin etulevyn päällä: hahmot näkyvät
		_panel(cr, Color(0.05, 0.06, 0.08, 0.92))
		_text("VUORO PÄÄTTYI", Vector2(cr.position.x, cr.position.y + 40), 26, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		_text(String(_r.arvosana), Vector2(cr.position.x, cr.position.y + 82), 24, Color(0.5, 1, 0.55) if _r.pass else Color(1, 0.45, 0.4),
			cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows := ["Palveltu %d varusmiestä" % _r.palveltu, "Lähti jonosta %d" % _r.lahti, "Vääriä tuotteita %d, läikkyneitä kuppeja %d" % [_r.vaarin, _r.kaatui],
			"Kassaan %s mk (sotilaskodin hyväksi)" % _eur(_r.kassa)]
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 124 + i * 26.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var thanks := "Sisar: \"Kiitos avusta! Ota munkkikahvit talon piikkiin.\"" if _r.pass else "Sisar: \"No, ensi kerralla menee paremmin.\""
		_text(thanks, Vector2(cr.position.x, cr.position.y + 240), 17, Color(1, 0.92, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)


var _bubble_sb: StyleBoxFlat


func _bubble_box() -> StyleBoxFlat:
	if _bubble_sb == null:
		_bubble_sb = StyleBoxFlat.new()
		_bubble_sb.bg_color = Color(0.96, 0.96, 0.92)
		_bubble_sb.set_corner_radius_all(14)
		_bubble_sb.border_color = Color(0.1, 0.1, 0.12)
		_bubble_sb.set_border_width_all(2)
	return _bubble_sb


func _wrap(s: String, size: int, width: float) -> Array[String]:
	var out: Array[String] = []
	var cur := ""
	for word in s.split(" "):
		var t := (cur + " " + word).strip_edges()
		if _font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


# --- Testi ------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	var q := _queue()
	return {"t": _t, "phase": _phase, "sel": _sel, "fill": _fill, "pouring": _pouring, "r": _r, "queue": q.size(),
		"front": q[0] if not q.is_empty() and q[0].state == "front" else {}, "rush": _rush, "tray": _tray_items.size(),
		"flying": _flying}


func select(i: int) -> void:
	_set_pour(false)
	i = clampi(i, 0, TUOTTEET.size() - 1)
	if i != _sel:
		Sfx.nappi("liike")
	_sel = i


func pour(on: bool) -> void:
	_set_pour(on)


func cam() -> Camera3D:
	return _cam


func skip_to(t: float) -> void:
	_t = t
