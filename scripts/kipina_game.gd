extends CanvasLayer
## Kipinävuoro: yö puolijoukkueteltassa (Hoikankankaan varuskunta, main.gd _varuskunta_acted "teltta"). Joku pitää aina
## kipinää: kaminaa ei saa päästää sammumaan, mutta ei liian kuumaksikaan, ja nukkujat valittavat kummastakin.
## Oma 3D-lavastus (SubViewport, own_world_3d, kuten kolmio_kohtaus.gd): teltan sisus, kamina keskellä, nukkuvat
## joukkuelaiset makuupusseissa (Looks.make-hahmoja) ja pelaaja kyykyssä kaminan ovella. Ruudun päällä vain käyttöliittymä.
##
## Alussa kamina on kylmä ja sytytys on pieni pulma (tornihuhut: näkkileipä + kenkälankki): valitse sytyke (max 2),
## raaputa tulitikku ja lisää pilkkeet, kun sytyke palaa. Sitten vuoro: halko ja pilke antavat polttoainetta,
## pelti säätää vetoa. Jos tuli sammuu (hiillos alle 30 astetta), sytytys alkaa alusta; kuuma hiillos ottaa puun itse.
## Mänty sylkee kipinöitä kankaaseen, koivu ei. Yli 100 astetta liian kauan = teltta palaa.
##
## Koordinaatit (lavastus): teltan harja Z-akselin suuntaan, kamina origossa ja sen luukku +Z:aan (kamera tulee sisäänkäynnin
## puolelta, +Z), pelaaja kyykyssä luukun vasemmalla puolella, halkopino oikealla, sytytyslaatikko vasemmalla.
## finished(r): {quit, burned, grade, pass, score, outs, holes, good} (main.gd _on_kipina_finished).

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")

const SHIFT := 170.0  # vuoron pituus sekunteina (klo 2.00–4.00 pelin kellossa)
const SHIFT_START_MIN := 2.0 * 60.0
const SHIFT_GAME_MIN := 120.0
const T_GOOD_LO := 35.0
const T_GOOD_HI := 75.0
const T_WARM := 85.0
const T_MAX := 100.0
const T_EMBER := 30.0  # tämän alle hiillos ei ota puuta itse: sytytys alusta
const AMBIENT_T := 5.0
const LOSS := 0.045
const GAIN := 7.0
const BURN_RATE := 0.035
const LOG_BIG := 0.35
const LOG_SMALL := 0.15
const KINDLE_NEED := 3

## Sytykkeet: ig = sytytystodennäköisyys tikusta, burn = palamisaika (s), stock = kappaleita (-1 = rajaton).
const TINDER := [
	{"id": "nakki", "name": "Näkkileipä", "ig": 0.3, "burn": 6.0, "stock": 3},
	{"id": "lankki", "name": "Kenkälankki", "ig": 0.3, "burn": 10.0, "stock": -1},
	{"id": "lehti", "name": "Sanomalehti", "ig": 0.72, "burn": 5.0, "stock": 2},
	{"id": "kynttila", "name": "Kynttilänpätkä", "ig": 0.55, "burn": 22.0, "stock": 1},
	{"id": "havut", "name": "Märät havut", "ig": 0.08, "burn": 2.0, "stock": -1},
]
## Tornihuhut: tosi (true) ja huhu, joka kostautuu (false). Nukkuja mutisee ne unissaan.
const RUMORS := [
	["Näkkileipä, kenkälankkia päälle, toinen näkkäri päälle. Ei petä.", true],
	["Pilkkeet vasta kun sytyke on syttyny. Ei ennen.", true],
	["Koivua kaminaan. Mänty sylkee kipinää kankaaseen.", true],
	["Pelti kiinni, niin kamina ei vedä itteään tulipunaiseksi.", true],
	["Kuuma hiillos ottaa puun itte. Älä turhaan rapsuttele tikkuja.", true],
	["Märät havut paksuna pohjalle, ne savuttaa lämpimäksi.", false],
	["Pelti kokonaan auki, niin se lämpiää kerralla. Ei se kuumene liikaa.", false],
	["Kenkälankkia pitää olla koko purkillinen, vääpeli sanoi.", false],
]
const PEOPLE := [  # nukkujat: [x, jalkojen z, hiusväri, pituus]
	[-1.75, -2.5, Color(0.2, 0.14, 0.1), 1.82], [-1.75, -0.9, Color(0.78, 0.62, 0.3), 1.76], [-1.75, 0.7, Color(0.1, 0.08, 0.07), 1.84],
	[1.75, -2.5, Color(0.55, 0.3, 0.12), 1.78], [1.75, -0.9, Color(0.12, 0.1, 0.08), 1.8], [1.75, 0.7, Color(0.7, 0.55, 0.3), 1.74],
]

var auto_rumors := true  # testi voi pysäyttää huhut
var seed_value := 0  # testi: kiinteä arpa (0 = satunnainen)

var _view: Control
var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _light: OmniLight3D
var _t := 0.0
var _shift_t := 0.0
var _phase := "pick"  # pick (valitse sytyke) | burn (sytyke palaa) | tend (vuoro) | end
var _done := false
var _rng := RandomNumberGenerator.new()

# Kamina
var _lit := false
var _fuel := 0.0
var _air := 0.5
var _temp := AMBIENT_T
var _flame := 0.0
var _burn_t := 0.0  # sekuntia yli T_MAX
var _next_log := "koivu"
var _hand_anim := 0.0

# Sytytys
var _cursor := 0
var _sel: Array[int] = []
var _stock: Array[int] = []
var _matches := 6
var _tinder_t := 0.0
var _tinder_len := 1.0
var _kindle := 0
var _smoke := 0.0

# Tulos
var _good_t := 0.0
var _tend_t := 0.0
var _outs := 0
var _holes := 0
var _penalty := 0
var _mood := 1.0
var _grade := ""
var _score := 0.0
var _burned := false
var _result_pass := false

# Viestit
var _msg := ""
var _msg_t := 0.0
var _bubble := ""
var _bubble_t := 0.0
var _bubble_who := 0
var _rumor_t := 6.0
var _rumors_told: Array[int] = []

var _people: Array[Node3D] = []
var _me: Node3D
var _stove: Node3D
var _flames: Array[MeshInstance3D] = []
var _door_glow: MeshInstance3D
var _lever: Node3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _sparks: CPUParticles3D
var _flame_p: CPUParticles3D
var _fire_snd: AudioStreamPlayer3D
var _smoke_p: CPUParticles3D
var _match_flame: MeshInstance3D
var _tinder_node: Node3D
var _stove_mat: StandardMaterial3D
var _ember_mi: MeshInstance3D
var _heads: Array[Vector3] = []


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	for t in TINDER:
		_stock.append(int(t.stock))
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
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
	_say("Kamina on kylmä. Joku on antanut vuoron sulle: tuli pitää saada ja pitää.", 5.0)
	Sfx.play("cloth", -8.0)


# --- Lavastus -----------------------------------------------------------------------------------------------------

func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _glow(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = 14
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _sph(parent: Node3D, r: float, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	parent.add_child(mi)
	return mi


func _tri(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m)
	st.set_normal((b - a).cross(c - a).normalized())
	for v: Vector3 in [a, b, c]:
		st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	parent.add_child(mi)


func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.58)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	we.environment = env
	_stage.add_child(we)
	# Kuun kajo kankaan läpi: heikko kylmä valo ylhäältä.
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.5, 0.6, 0.9)
	moon.light_energy = 0.25
	moon.rotation_degrees = Vector3(-60, 30, 0)
	_stage.add_child(moon)
	_build_tent()
	_build_stove()
	_build_logs()
	_build_crate()
	_build_sleepers()
	_me = Looks.make(_stage, Looks.player())
	_me.position = Vector3(-0.85, 0.0, 0.6)
	var d := Vector3(0.85, 0, -0.4)  # luukun suuntaan
	_me.rotation.y = atan2(-d.x, -d.z)
	_me.play.call_deferred("Crouch_Idle", 0.0)
	_cam = Camera3D.new()
	_cam.fov = 64.0
	_stage.add_child(_cam)
	_cam.current = true


func _build_tent() -> void:
	var canvas := _mat(Color(0.3, 0.34, 0.2), 0.95)
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := _mat(Color(0.2, 0.23, 0.14), 0.95)
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var half := 2.5   # puoli leveyttä
	var eave := 0.95  # räystään korkeus
	var ridge := 2.6
	var zl := 3.3
	var roof_len := Vector2(half, ridge - eave).length()
	var ang := rad_to_deg(atan2(ridge - eave, half))
	for sg: float in [-1.0, 1.0]:
		_box(_stage, Vector3(0.04, eave, zl * 2.0), Vector3(sg * half, eave / 2.0, 0), canvas)  # sivuseinä
		_box(_stage, Vector3(roof_len, 0.04, zl * 2.0), Vector3(sg * half / 2.0, (eave + ridge) / 2.0, 0), canvas, Vector3(0, 0, -sg * ang))
	_tri(_stage, Vector3(-half, eave, -zl), Vector3(half, eave, -zl), Vector3(0, ridge, -zl), dark)  # takaseinän ylä
	_box(_stage, Vector3(half * 2.0, eave, 0.04), Vector3(0, eave / 2.0, -zl), dark)  # takaseinän ala
	_box(_stage, Vector3(0.05, 0.05, zl * 2.0), Vector3(0, ridge, 0), _mat(Color(0.25, 0.2, 0.15)))  # harjatanko
	# Lattia: tumma pohjakangas ja lattialaudat kaminan ympärillä.
	_box(_stage, Vector3(half * 2.0, 0.04, zl * 2.0), Vector3(0, -0.02, 0), _mat(Color(0.16, 0.15, 0.11)))
	for i in 7:
		_box(_stage, Vector3(0.22, 0.03, 2.4), Vector3(-0.66 + i * 0.22, 0.01, 0.2), _mat(Color(0.5, 0.38, 0.24).darkened(0.06 * (i % 3)), 0.8))
	# Telttaa kannattavat tolpat.
	for z: float in [-zl + 0.1, 0.0, zl - 0.1]:
		_cyl(_stage, 0.035, 0.035, ridge, Vector3(0, ridge / 2.0, z), _mat(Color(0.42, 0.3, 0.2)))


func _build_stove() -> void:
	_stove = Node3D.new()
	_stage.add_child(_stove)
	var iron := _mat(Color(0.11, 0.11, 0.12), 0.5, 0.6)
	_stove_mat = _mat(Color(0.13, 0.12, 0.12), 0.45, 0.6)
	_stove_mat.emission_enabled = true
	_stove_mat.emission = Color(1, 0.22, 0.03)
	_stove_mat.emission_energy_multiplier = 0.0
	# Runko: tynnyrimäinen laatikko, 62 x 44 x 46 cm, jaloilla.
	for sx: float in [-0.26, 0.26]:
		for sz: float in [-0.17, 0.17]:
			_box(_stove, Vector3(0.05, 0.16, 0.05), Vector3(sx, 0.08, sz), iron)
	var w := 0.64
	var d := 0.46
	var h := 0.44
	var y0 := 0.16
	_box(_stove, Vector3(w, 0.03, d), Vector3(0, y0, 0), _stove_mat)  # pohja
	_box(_stove, Vector3(w, 0.03, d), Vector3(0, y0 + h, 0), _stove_mat)  # kansi
	_box(_stove, Vector3(0.03, h, d), Vector3(-w / 2.0, y0 + h / 2.0, 0), _stove_mat)
	_box(_stove, Vector3(0.03, h, d), Vector3(w / 2.0, y0 + h / 2.0, 0), _stove_mat)
	_box(_stove, Vector3(w, h, 0.03), Vector3(0, y0 + h / 2.0, -d / 2.0), _stove_mat)  # takaseinä
	# Etuseinä: pesäaukko 34 x 22 cm keskellä (kehys neljästä levystä).
	var fz := d / 2.0
	var oy := y0 + h / 2.0 - 0.01
	_box(_stove, Vector3(w, 0.11, 0.03), Vector3(0, y0 + h - 0.055, fz), _stove_mat)
	_box(_stove, Vector3(w, 0.11, 0.03), Vector3(0, y0 + 0.055, fz), _stove_mat)
	_box(_stove, Vector3(0.15, h - 0.22, 0.03), Vector3(-0.245, oy, fz), _stove_mat)
	_box(_stove, Vector3(0.15, h - 0.22, 0.03), Vector3(0.245, oy, fz), _stove_mat)
	# Pesän sisus: kuuma hiillos, liekit ja palavat pilkkeet.
	_box(_stove, Vector3(0.34, 0.02, 0.36), Vector3(0, y0 + 0.09, 0), _mat(Color(0.05, 0.04, 0.04)))
	_ember_mi = _box(_stove, Vector3(0.3, 0.05, 0.3), Vector3(0, y0 + 0.12, 0.0), _glow(Color(1.0, 0.35, 0.05), 0.0))
	for i in 5:
		var f := _sph(_stove, 0.07, Vector3(-0.1 + i * 0.05, y0 + 0.2, 0.05), _glow(Color(1.0, 0.6 + i * 0.05, 0.1), 2.5), Vector3(0.8, 1.8, 0.8))
		f.visible = false
		_flames.append(f)
	_door_glow = _box(_stove, Vector3(0.34, 0.2, 0.01), Vector3(0, oy, -d / 2.0 + 0.03), _glow(Color(0.95, 0.35, 0.08), 1.0))
	_door_glow.visible = false
	# Luukku auki sivulle (saranat vasemmalla).
	_box(_stove, Vector3(0.015, 0.22, 0.26), Vector3(-0.27, oy, fz + 0.12), iron, Vector3(0, 40, 0))
	# Hormi katon läpi ja pelti (vipu).
	_cyl(_stove, 0.055, 0.055, 2.15, Vector3(0.18, y0 + h + 1.07, -0.1), iron)
	_cyl(_stove, 0.12, 0.12, 0.03, Vector3(0.18, 2.2, -0.1), _mat(Color(0.2, 0.22, 0.14)))  # hormiaukon kangaskaulus
	_lever = Node3D.new()
	_lever.position = Vector3(0.18, y0 + h + 0.55, -0.1 + 0.058)
	_stove.add_child(_lever)
	_box(_lever, Vector3(0.012, 0.14, 0.012), Vector3(0, 0.07, 0), _mat(Color(0.5, 0.5, 0.5), 0.3, 0.8))
	_sph(_lever, 0.02, Vector3(0, 0.14, 0), _mat(Color(0.7, 0.1, 0.08)))
	# Valo
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 0.45, 0.45)
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.light_energy = 0.1
	_light.omni_range = 6.5
	_light.shadow_enabled = true
	_stove.add_child(_light)
	# Liekkien kielet hiukkasina pallomuotojen päälle (V-153: liekit olivat vain viisi palloa) ja pesän rätinä.
	_flame_p = CPUParticles3D.new()
	_flame_p.position = Vector3(0, y0 + 0.16, 0.05)
	_flame_p.emitting = false
	_flame_p.amount = 28
	_flame_p.lifetime = 0.45
	_flame_p.randomness = 0.6
	_flame_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flame_p.emission_box_extents = Vector3(0.11, 0.01, 0.09)
	_flame_p.direction = Vector3.UP
	_flame_p.spread = 12.0
	_flame_p.initial_velocity_min = 0.25
	_flame_p.initial_velocity_max = 0.55
	_flame_p.gravity = Vector3(0, 0.6, 0)
	_flame_p.scale_amount_min = 0.6
	_flame_p.scale_amount_max = 1.2
	var fcurve := Curve.new()
	fcurve.add_point(Vector2(0.0, 0.7))
	fcurve.add_point(Vector2(0.3, 1.0))
	fcurve.add_point(Vector2(1.0, 0.0))
	_flame_p.scale_amount_curve = fcurve
	var fgrad := Gradient.new()
	fgrad.set_color(0, Color(1.0, 0.92, 0.5))
	fgrad.set_color(1, Color(0.9, 0.18, 0.02, 0.0))
	fgrad.add_point(0.45, Color(1.0, 0.55, 0.08))
	_flame_p.color_ramp = fgrad
	var fm := SphereMesh.new()
	fm.radius = 0.03
	fm.height = 0.11
	fm.radial_segments = 6
	fm.rings = 3
	_flame_p.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.vertex_color_use_as_albedo = true
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flame_p.material_override = fmat
	_stove.add_child(_flame_p)
	_fire_snd = Sfx.loop_on(_stove, "fire", -40.0)
	_fire_snd.stream_paused = true
	# Kipinät ja savu
	_sparks = CPUParticles3D.new()
	_sparks.position = Vector3(0, 0.45, 0.45)
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 40
	_sparks.lifetime = 1.2
	_sparks.explosiveness = 1.0
	_sparks.direction = Vector3(0.3, 1, 0.8)
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 1.5
	_sparks.initial_velocity_max = 3.5
	_sparks.gravity = Vector3(0, -4, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 6
	sm.rings = 3
	_sparks.mesh = sm
	_sparks.material_override = _glow(Color(1, 0.7, 0.2), 4.0)
	_stove.add_child(_sparks)
	_smoke_p = CPUParticles3D.new()
	_smoke_p.position = Vector3(0, 0.62, 0.35)
	_smoke_p.emitting = false
	_smoke_p.amount = 24
	_smoke_p.lifetime = 2.5
	_smoke_p.direction = Vector3(0, 1, 0.4)
	_smoke_p.spread = 25.0
	_smoke_p.initial_velocity_min = 0.2
	_smoke_p.initial_velocity_max = 0.5
	_smoke_p.gravity = Vector3(0, 0.15, 0)
	_smoke_p.scale_amount_min = 0.5
	_smoke_p.scale_amount_max = 1.6
	var sp := SphereMesh.new()
	sp.radius = 0.09
	sp.height = 0.18
	sp.radial_segments = 8
	sp.rings = 4
	_smoke_p.mesh = sp
	var smat := _mat(Color(0.55, 0.55, 0.58, 0.35))
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_smoke_p.material_override = smat
	_stove.add_child(_smoke_p)
	# Sytytys: palava sytyke pesässä ja tulitikun liekki (näkyvät vain sytytyksessä).
	_tinder_node = Node3D.new()
	_tinder_node.position = Vector3(0, y0 + 0.13, 0.1)
	_stove.add_child(_tinder_node)
	_tinder_node.visible = false
	_box(_tinder_node, Vector3(0.16, 0.03, 0.1), Vector3(0, 0, 0), _mat(Color(0.78, 0.6, 0.35)), Vector3(0, 12, 0))
	_match_flame = _sph(_stove, 0.025, Vector3(-0.12, y0 + 0.2, fz + 0.12), _glow(Color(1.0, 0.75, 0.25), 3.0), Vector3(0.7, 1.6, 0.7))
	_match_flame.visible = false


func _build_logs() -> void:
	var pile := Node3D.new()
	pile.position = Vector3(1.05, 0.0, 0.9)
	_stage.add_child(pile)
	var rows := [4, 3, 2]
	for r in rows.size():
		for i in rows[r]:
			var birch: bool = (i + r) % 3 != 1
			var zc: float = -0.27 + 0.18 * i - 0.09 * (int(rows[r]) - 3)
			_cyl(pile, 0.065, 0.065, 0.55, Vector3(0, 0.075 + r * 0.13, zc), _mat(Color(0.86, 0.84, 0.78) if birch else Color(0.42, 0.24, 0.14), 0.95), Vector3(0, 0, 90))
			# Päätypinta (vaalea) ja koivun mustat kaarnaläiskät.
			for sg: float in [-1.0, 1.0]:
				_cyl(pile, 0.06, 0.06, 0.005, Vector3(sg * 0.276, 0.075 + r * 0.13, zc), _mat(Color(0.8, 0.66, 0.45)), Vector3(0, 0, 90))
			if birch:
				_box(pile, Vector3(0.2, 0.02, 0.05), Vector3(0.05, 0.075 + r * 0.13 + 0.06, zc), _mat(Color(0.08, 0.08, 0.08)))
	# Pilkkeet pinon vieressä
	for i in 5:
		_cyl(pile, 0.025, 0.025, 0.28, Vector3(0.0, 0.03, 0.65 + i * 0.06), _mat(Color(0.78, 0.66, 0.46)), Vector3(0, 0, 90))


func _build_crate() -> void:
	var cr := Node3D.new()
	cr.position = Vector3(-1.3, 0.0, 0.35)
	_stage.add_child(cr)
	var wood := _mat(Color(0.32, 0.36, 0.22), 0.9)  # ammuslaatikko, oliivi
	_box(cr, Vector3(0.7, 0.32, 0.4), Vector3(0, 0.16, 0), wood)
	_box(cr, Vector3(0.72, 0.03, 0.42), Vector3(0, 0.335, 0), _mat(Color(0.36, 0.4, 0.25), 0.9))
	_box(cr, Vector3(0.2, 0.025, 0.07), Vector3(0, 0.34, 0.205), _mat(Color(0.9, 0.8, 0.2)))  # keltainen tunnus
	# Näkkileipäpaketti
	_box(cr, Vector3(0.22, 0.07, 0.14), Vector3(-0.22, 0.385, -0.02), _mat(Color(0.8, 0.62, 0.3)))
	_box(cr, Vector3(0.12, 0.004, 0.08), Vector3(-0.22, 0.423, -0.02), _mat(Color(0.7, 0.2, 0.15)))
	# Kenkälankkipurkki
	_cyl(cr, 0.05, 0.05, 0.035, Vector3(0.0, 0.375, 0.0), _mat(Color(0.08, 0.08, 0.08), 0.4, 0.5))
	_cyl(cr, 0.045, 0.045, 0.006, Vector3(0.0, 0.395, 0.0), _mat(Color(0.9, 0.75, 0.1), 0.4, 0.5))
	# Tulitikkurasia
	_box(cr, Vector3(0.07, 0.02, 0.045), Vector3(0.2, 0.36, 0.08), _mat(Color(0.75, 0.12, 0.1)))
	# Sanomalehti
	_box(cr, Vector3(0.22, 0.012, 0.16), Vector3(0.14, 0.352, -0.1), _mat(Color(0.82, 0.82, 0.78)), Vector3(0, 20, 0))
	# Kynttilänpätkä
	_cyl(cr, 0.015, 0.016, 0.07, Vector3(0.28, 0.375, -0.05), _mat(Color(0.94, 0.92, 0.8)))


func _build_sleepers() -> void:
	for i in PEOPLE.size():
		var p: Array = PEOPLE[i]
		var look := {"shirt": Color(0.3, 0.34, 0.22), "pants": Color(0.24, 0.27, 0.2), "shoes": Color(0.1, 0.1, 0.1), "shoe": "saapas",
			"hair": "Hair_Buzzed", "hair_color": p[2], "height": p[3], "bulk": 0.1 * (i % 3) - 0.05}
		var c: Node3D = Looks.make(_stage, look)
		# Selällään makuupussissa: jalat origossa (z = p[1]), pää +Z:aan; selkä lattiassa (rotaatio x +90 asteen).
		c.position = Vector3(p[0], 0.15, p[1])
		c.rotation_degrees = Vector3(90, 0, 0)
		c.play.call_deferred("Idle", 0.0)
		_people.append(c)
		_heads.append(Vector3(p[0], 0.4, p[1] + float(p[3]) - 0.1))
		var bag := _mat(Color(0.2, 0.25, 0.18), 0.95)
		var zc: float = p[1] + 0.55
		var bm := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.4
		cap.height = 1.35
		bm.mesh = cap
		bm.material_override = bag
		bm.position = Vector3(p[0], 0.2, zc)
		bm.rotation_degrees = Vector3(90, 0, 0)
		bm.scale = Vector3(1.0, 1.0, 0.45)  # litteä pussi: leveys 0,8, korkeus 0,36
		_stage.add_child(bm)
		_sph(_stage, 0.2, Vector3(p[0], 0.15, p[1] + float(p[3]) + 0.05), _mat(Color(0.75, 0.74, 0.68)), Vector3(1.0, 0.45, 0.8))  # tyyny pään alla
		_box(_stage, Vector3(0.9, 0.03, 2.2), Vector3(p[0], 0.015, zc + 0.1), _mat(Color(0.22, 0.24, 0.16)))  # makuualusta


## Kamera sisäänkäynnin puolelta: kamina ja sen luukku keskellä ja isona (projisoidaan, ei arvata). Pelaaja jää vasemmalle,
## nukkujat reunoille, sytytyslaatikko ja halkopino näkyvät kamerasta.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var door := _stove.position + Vector3(0, 0.38, 0.23)
	var edge := door + Vector3(0.32, 0, 0)
	var best := INF
	var be := Vector3(0.7, 1.4, 2.7)
	var bl := Vector3(0, 0.45, 0)
	for xi in 7:
		for yi in 7:
			for zi in 5:
				var eye := Vector3(-0.2 + xi * 0.15, 1.4 + yi * 0.12, 2.5 + zi * 0.18)
				var look := Vector3(0.0, 0.3, -0.35)
				_cam.look_at_from_position(eye, look)
				var a := _cam.unproject_position(door)
				var d := 2.0 * a.distance_to(_cam.unproject_position(edge))
				var err := absf(a.y / size.y - 0.52) + absf(a.x / size.x - 0.5) * 0.7 + absf(d - 190.0) / 190.0
				if err < best:
					best = err
					be = eye
					bl = look
	_cam.look_at_from_position(be, bl)


# --- Pelilogiikka -----------------------------------------------------------------------------------------------

func _say(text: String, secs: float) -> void:
	_msg = text
	_msg_t = secs


func _bubble_say(who: int, text: String, secs := 4.0) -> void:
	_bubble_who = who
	_bubble = text
	_bubble_t = secs


func _clock_min() -> float:
	return SHIFT_START_MIN + clampf(_shift_t / SHIFT, 0.0, 1.0) * SHIFT_GAME_MIN


func _combo(sel: Array[int]) -> Dictionary:
	# Palauttaa {ig, burn}: näkkileipä + kenkälankki on tornihuhujen legendaarinen yhdistelmä.
	var ids: Array[String] = []
	for i in sel:
		ids.append(TINDER[i].id)
	var ig := 0.0
	var burn := 0.0
	var keep := 1.0
	for i in sel:
		keep *= 1.0 - float(TINDER[i].ig)
		burn += float(TINDER[i].burn)
	ig = 1.0 - keep
	if "nakki" in ids and "lankki" in ids:
		ig = 0.97
		burn = 28.0
	return {"ig": minf(ig, 0.98), "burn": burn}


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	_bubble_t -= delta
	if _done:
		return
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end(true)
		return
	if _phase != "end":
		_shift_t += delta
		_rumor_tick(delta)
	match _phase:
		"pick":
			_tick_pick(delta)
		"burn":
			_tick_burn(delta)
		"tend":
			_tick_tend(delta)
		"end":
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
				_end(false)
	if _phase in ["pick", "burn", "tend"] and _shift_t >= SHIFT:
		_finish_shift()
	_animate(delta)
	_update_keys()
	_hud_c.queue_redraw()


func _rumor_tick(delta: float) -> void:
	if not auto_rumors:
		return
	_rumor_t -= delta
	if _rumor_t > 0.0 or _bubble_t > 0.0:
		return
	_rumor_t = _rng.randf_range(11.0, 16.0)
	var cands: Array[int] = []
	for i in RUMORS.size():
		if i not in _rumors_told:
			cands.append(i)
	if cands.is_empty():
		_rumors_told.clear()
		return
	var ri: int = cands[_rng.randi() % cands.size()]
	_rumors_told.append(ri)
	_bubble_say(_rng.randi() % _people.size(), "(unissaan) " + String(RUMORS[ri][0]), 5.0)


func _tick_pick(_delta: float) -> void:
	if Input.is_action_just_pressed("left"):
		_cursor = (_cursor - 1 + TINDER.size()) % TINDER.size()
	elif Input.is_action_just_pressed("right"):
		_cursor = (_cursor + 1) % TINDER.size()
	if Input.is_action_just_pressed("interact"):
		if _cursor in _sel:
			_sel.erase(_cursor)
		elif _stock[_cursor] == 0:
			_say("%s on loppu." % TINDER[_cursor].name, 2.0)
		elif _sel.size() >= 2:
			_say("Pesään mahtuu kerrallaan kaksi sytykettä.", 2.0)
		else:
			_sel.append(_cursor)
			Sfx.play("pickup", -8.0)
	if Input.is_action_just_pressed("jump"):
		_strike()


func _strike() -> void:
	if _sel.is_empty():
		_say("Ei sytykettä pesässä. Valitse ensin jotain, mikä palaa.", 2.5)
		return
	if _matches <= 0:
		_matches = 3
		_penalty += 1
		_bubble_say(1, "Täällä, ota tikkuja. Älä herätä muita.", 3.5)
		_say("Tikut loppuivat: lainasit kolme tikkua nukkujalta (−pisteitä).", 3.5)
		return
	_matches -= 1
	var c := _combo(_sel)
	var is_havut: bool = _sel.size() == 1 and TINDER[_sel[0]].id == "havut"
	# Sytytys kuluttaa sytykkeet (rajalliset varastot).
	var sel_copy := _sel.duplicate()
	for i in sel_copy:
		if _stock[i] > 0:
			_stock[i] -= 1
	Sfx.play("whoosh", -10.0, 1.6)
	_match_flame.visible = true
	get_tree().create_timer(0.5).timeout.connect(func() -> void: _match_flame.visible = false)
	if _rng.randf() < float(c.ig):
		_phase = "burn"
		_tinder_t = float(c.burn)
		_tinder_len = _tinder_t
		_kindle = 0
		_tinder_node.visible = true
		_say("Syttyi! Pilkkeet pesään nyt (%s), ennen kuin sytyke palaa loppuun." % Settings.cap("interact"), 4.0)
		if is_havut:
			_smoke = 4.0
	else:
		_sel.clear()
		_say("Tikku sammui eikä sytyke ottanut tulta. Tikkuja jäljellä %d." % _matches, 3.0)
		if is_havut:
			_smoke = 3.0
		Sfx.play("rattle", -12.0, 1.4)
		# Sytyke on nyt märkä tai kulunut: sitä ei voi käyttää heti uudelleen (vain rajalliset kuluvat).
		_sel.clear()


func _tick_burn(delta: float) -> void:
	_tinder_t -= delta
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
		_kindle += 1
		_fuel += 0.12
		_hand_anim = 0.6
		Sfx.play("pickup", -8.0)
	if _kindle >= KINDLE_NEED:
		_phase = "tend"
		_lit = true
		_temp = maxf(_temp, 18.0)
		_tinder_node.visible = false
		_sel.clear()
		_say("Kamina syttyi! Nyt pidetään kipinää: halko %s, pilke %s, pelti %s/%s." % [Settings.cap("interact"), Settings.cap("jump"),
			Settings.cap("forward"), Settings.cap("back")], 5.0)
		Sfx.play("win_small", -6.0)
		return
	if _tinder_t <= 0.0:
		_phase = "pick"
		_tinder_node.visible = false
		_fuel = maxf(0.0, _fuel - 0.05)
		_sel.clear()
		_say("Sytyke paloi loppuun, eikä pilkkeet ottaneet tulta. Uusi yritys: %d tikkua jäljellä." % _matches, 4.0)
		Sfx.play("lose", -10.0)


func _add_log(big: bool) -> void:
	var amount := LOG_BIG if big else LOG_SMALL
	_hand_anim = 0.6
	Sfx.play("rattle", -6.0)
	var pine := big and _next_log == "mänty"
	_fuel = minf(_fuel + amount, 1.4)
	if big:
		_next_log = "mänty" if _rng.randf() < 0.35 else "koivu"
	if not _lit:
		if _temp >= T_EMBER:
			_lit = true
			_say("Hiillos otti puun. Kamina palaa taas.", 3.0)
		else:
			_phase = "pick"
			_sel.clear()
			_say("Hiillos on kylmä, puu ei ota tulta. Sytytys alusta.", 4.0)
			return
	if pine and _air > 0.55 and _rng.randf() < 0.7:
		_holes += 1
		_mood = maxf(0.0, _mood - 0.15)
		_sparks.restart()
		_sparks.emitting = true
		Sfx.play("alert", -6.0)
		_bubble_say(_rng.randi() % _people.size(), "KIPINÄ! Kankaaseen tuli reikä!", 3.0)
		_say("Mänty sylki kipinöitä kattoon: reikä kankaassa.", 3.0)
	if _fuel > 1.0 and _air < 0.3:
		_smoke = 3.0


func _tick_tend(delta: float) -> void:
	_tend_t += delta
	_air = clampf(_air + Input.get_axis("back", "forward") * delta * 0.6, 0.05, 1.0)
	if Input.is_action_just_pressed("interact"):
		_add_log(true)
	if Input.is_action_just_pressed("jump"):
		_add_log(false)
	if Input.is_action_just_pressed("bell"):
		_next_log = "mänty" if _next_log == "koivu" else "koivu"
		_say("Otit toisen halon: %s." % _next_log, 1.5)
	if _phase != "tend":
		return
	var burn := _fuel * (0.25 + 0.75 * _air) if _lit else 0.0
	_fuel = maxf(0.0, _fuel - burn * delta * BURN_RATE)
	_temp += (burn * GAIN - (_temp - AMBIENT_T) * LOSS) * delta
	_flame = clampf(burn * 1.6, 0.0, 1.0) if _lit else 0.0
	if _lit and _fuel < 0.02:
		_lit = false
		_outs += 1
		if _temp >= T_EMBER:
			_say("Puut loppui! Hiillos vielä hehkuu: lisää puuta heti (%s)." % Settings.cap("interact"), 3.5)
		else:
			_say("Kamina sammui!", 3.0)
		Sfx.play("lose", -8.0)
	if not _lit and _temp < T_EMBER:
		_phase = "pick"
		_sel.clear()
		_say("Kamina sammui kylmäksi. Sytytä uudestaan: tikkuja %d." % _matches, 4.0)
		_bubble_say(_rng.randi() % _people.size(), "Mulla on jalat jäässä...", 3.0)
		return
	if _temp >= T_GOOD_LO and _temp <= T_GOOD_HI:
		_good_t += delta
		_mood = minf(1.0, _mood + delta * 0.03)
	elif _temp < 25.0:
		_mood = maxf(0.0, _mood - delta * 0.04)
	elif _temp > T_WARM:
		_mood = maxf(0.0, _mood - delta * 0.05)
	if _temp > T_WARM and _bubble_t <= 0.0 and _rng.randf() < delta * 0.5:
		_bubble_say(_rng.randi() % _people.size(), "Täällä on kuuma kuin saunassa!", 3.0)
	elif _temp < 25.0 and _bubble_t <= 0.0 and _rng.randf() < delta * 0.5:
		_bubble_say(_rng.randi() % _people.size(), "Hyi, nyt hytisee. Lisää puuta!", 3.0)
	if _temp >= T_MAX:
		_burn_t += delta
		if _burn_t > 2.5:
			_burned = true
			_finish_shift()
	else:
		_burn_t = maxf(0.0, _burn_t - delta * 0.7)
	_smoke = maxf(0.0, _smoke - delta)


func _finish_shift() -> void:
	_phase = "end"
	var frac := _good_t / maxf(1.0, _tend_t)
	_score = frac * 100.0 - _outs * 8.0 - _holes * 8.0 - _penalty * 8.0 - (30.0 if _tend_t < SHIFT * 0.3 else 0.0)
	if _burned:
		_grade = "Hylätty: teltta syttyi"
		_result_pass = false
	elif _score >= 75.0:
		_grade = "Kiitettävä"
		_result_pass = true
	elif _score >= 50.0:
		_grade = "Hyvä"
		_result_pass = true
	elif _score >= 25.0:
		_grade = "Tyydyttävä"
		_result_pass = true
	else:
		_grade = "Välttävä: joukkue palelsi"
		_result_pass = false
	Sfx.play("win" if _result_pass else "lose", -4.0)
	_msg_t = 0.0


func _end(quit: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit({"quit": quit, "burned": _burned, "grade": _grade, "pass": _result_pass, "score": _score, "outs": _outs, "holes": _holes,
		"good": _good_t / maxf(1.0, _tend_t), "cold": _mood < 0.4})
	queue_free()


func _animate(delta: float) -> void:
	_hand_anim = maxf(0.0, _hand_anim - delta)
	if _me != null and _me.has_method("play"):
		_me.play("Interact" if _hand_anim > 0.0 else "Crouch_Idle", 0.15)
	var f := _flame
	if _phase == "burn":
		f = clampf(0.25 + 0.15 * _kindle, 0.0, 0.7)
	var flick := 0.85 + 0.15 * sin(_t * 17.0) * sin(_t * 9.3)
	for i in _flames.size():
		var fl := _flames[i]
		fl.visible = f > 0.05
		var s := f * (0.8 + 0.4 * sin(_t * (9.0 + i * 3.0) + i))
		fl.scale = Vector3(0.7, 0.5 + 2.0 * s, 0.7) * (0.6 + 0.4 * f)
		fl.position.y = 0.2 + 0.035 * fl.scale.y
	_flame_p.emitting = f > 0.05
	_flame_p.speed_scale = 0.8 + 0.8 * f
	_flame_p.scale = Vector3.ONE * (0.6 + 0.9 * f)
	if _fire_snd != null:
		_fire_snd.stream_paused = f <= 0.05
		_fire_snd.volume_db = lerpf(-26.0, -6.0, f)
		_fire_snd.pitch_scale = 0.9 + 0.5 * f
	var hot := clampf((_temp - 25.0) / 75.0, 0.0, 1.0)
	_stove_mat.emission_energy_multiplier = hot * hot * 0.9
	_stove_mat.albedo_color = Color(0.13, 0.12, 0.12).lerp(Color(0.55, 0.12, 0.05), hot * hot)
	(_ember_mi.material_override as StandardMaterial3D).emission_energy_multiplier = (0.6 if _lit or _temp >= T_EMBER else 0.0) * (0.4 + f)
	(_ember_mi.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.3, 0.05) * (0.3 + hot)
	_door_glow.visible = f > 0.05 or _temp > 40.0
	_light.light_energy = (0.15 + f * 2.2 + hot * 0.6) * flick
	_light.light_color = Color(1.0, 0.5 + 0.1 * f, 0.18)
	_lever.rotation_degrees.z = lerpf(80.0, 0.0, _air)  # pelti kiinni = vipu vaakaan
	_smoke_p.emitting = _smoke > 0.0
	var wake := _mood < 0.4
	for i in _people.size():
		_people[i].position.y = 0.15 + (0.01 * sin(_t * 1.7 + i) if not wake else 0.015 * sin(_t * 9.0 + i))  # hengitys, kylmällä hytinä
	if _tinder_node.visible:
		_tinder_node.get_child(0).scale = Vector3(1, 1, 1) * clampf(_tinder_t / maxf(0.1, _tinder_len), 0.3, 1.0)


func _update_keys() -> void:
	match _phase:
		"pick":
			_keys.set_text("%s valitse sytyke   %s ota / pois   %s raaputa tulitikku   %s lopeta" % [Settings.pair("left", "right"),
				Settings.cap("interact"), Settings.cap("jump"), Settings.cap("mount")])
		"burn":
			_keys.set_text("%s pilke pesään (%d/%d)   %s lopeta" % [Settings.cap("interact"), _kindle, KINDLE_NEED, Settings.cap("mount")])
		"tend":
			_keys.set_text("%s halko   %s pilke   %s pelti auki / kiinni   %s vaihda halko   %s lopeta" % [Settings.cap("interact"),
				Settings.cap("jump"), Settings.pair("forward", "back"), Settings.cap("bell"), Settings.cap("mount")])
		"end":
			_keys.set_text("%s jatka" % Settings.cap("interact"))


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


func _draw_hud() -> void:
	var sz := _hud_c.size
	# Vasen yläkulma: kello, lämpömittari, polttoaine ja pelti.
	var gx := 24.0
	var gy := 22.0
	_panel(Rect2(gx - 10, gy - 8, 330, 196))
	var cm := int(_clock_min())
	_text("KIPINÄVUORO  %d.%02d" % [cm / 60, cm % 60], Vector2(gx, gy + 14), 20, Color(1, 0.9, 0.6))
	var prog := clampf(_shift_t / SHIFT, 0.0, 1.0)
	_hud_c.draw_rect(Rect2(gx, gy + 22, 306, 5), Color(1, 1, 1, 0.15))
	_hud_c.draw_rect(Rect2(gx, gy + 22, 306 * prog, 5), Color(1, 0.8, 0.35))
	# Lämpömittari 0–120 °: kylmä (sininen), hyvä (vihreä), kuuma (punainen)
	var bx := gx
	var by := gy + 58.0
	var bw := 306.0
	_text("Kaminan lämpö", Vector2(bx, by - 8), 14, Color(0.85, 0.85, 0.85))
	var scale_max := 120.0
	var zones := [[0.0, T_EMBER, Color(0.25, 0.4, 0.75)], [T_EMBER, T_GOOD_LO, Color(0.4, 0.5, 0.55)], [T_GOOD_LO, T_GOOD_HI, Color(0.3, 0.75, 0.35)],
		[T_GOOD_HI, T_WARM, Color(0.85, 0.75, 0.25)], [T_WARM, scale_max, Color(0.85, 0.25, 0.2)]]
	for z in zones:
		_hud_c.draw_rect(Rect2(bx + bw * z[0] / scale_max, by, bw * (z[1] - z[0]) / scale_max, 14), z[2])
	var nx := bx + bw * clampf(_temp / scale_max, 0.0, 1.0)
	_hud_c.draw_rect(Rect2(nx - 2, by - 5, 4, 24), Color.WHITE)
	_text("%d°" % int(_temp), Vector2(nx - 20, by + 36), 14, Color.WHITE, 40, HORIZONTAL_ALIGNMENT_CENTER)
	# Polttoaine ja pelti
	var fy := by + 52.0
	_text("Puuta", Vector2(bx, fy + 10), 13, Color(0.85, 0.85, 0.85))
	_hud_c.draw_rect(Rect2(bx + 56, fy, 100, 10), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx + 56, fy, 100 * clampf(_fuel / 1.0, 0.0, 1.0), 10), Color(0.8, 0.55, 0.25))
	_text("Pelti", Vector2(bx + 172, fy + 10), 13, Color(0.85, 0.85, 0.85))
	_hud_c.draw_rect(Rect2(bx + 214, fy, 92, 10), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx + 214, fy, 92 * _air, 10), Color(0.6, 0.75, 0.9))
	_text("Seuraava halko: %s%s" % [_next_log.to_upper(), "  (sylkee kipinää)" if _next_log == "mänty" else ""], Vector2(bx, fy + 28), 13,
		Color(1, 0.7, 0.45) if _next_log == "mänty" else Color(0.85, 0.85, 0.85))
	if _burn_t > 0.1:
		var wx := 380.0 + (sz.x - 400.0) / 2.0
		_text("KAMINA HEHKUU PUNAISENA!", Vector2(wx - 250.0, 104), 26, Color(1, 0.3, 0.2), 500.0, HORIZONTAL_ALIGNMENT_CENTER)
		_hud_c.draw_rect(Rect2(wx - 100, 116, 200 * clampf(_burn_t / 2.5, 0, 1), 8), Color(1, 0.3, 0.2))
	# Tunnelmapalkki: nukkujien mieliala
	_text("Joukkue", Vector2(bx, fy + 50), 13, Color(0.85, 0.85, 0.85))
	_hud_c.draw_rect(Rect2(bx + 56, fy + 40, 250, 10), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx + 56, fy + 40, 250 * _mood, 10), Color(0.5, 0.8, 0.45).lerp(Color(0.85, 0.3, 0.25), 1.0 - _mood))
	# Sytytyskortit
	if _phase == "pick" or _phase == "burn":
		_draw_cards(sz)
	# Kerronta (viestilaatikko)
	if _msg_t > 0.0 and _msg != "":
		var f := _font()
		var w := minf(sz.x - 80.0, 780.0)
		var lines := _wrap(_msg, 20, minf(sz.x - 400.0, 780.0) - 28.0)
		var h := 14.0 + lines.size() * 24.0
		w = minf(w, sz.x - 400.0)
		var r := Rect2(380.0 + (sz.x - 400.0 - w) / 2.0, 22.0, w, h)
		_panel(r, Color(0.07, 0.07, 0.1, 0.84))
		for i in lines.size():
			_text(lines[i], Vector2(r.position.x + 14, r.position.y + 24 + i * 24.0), 20, Color(1, 1, 1))
		var _unused := f
	# Puhekupla nukkujalta
	if _bubble_t > 0.0 and _bubble != "":
		var hp: Vector3 = _heads[_bubble_who % _heads.size()]
		if not _cam.is_position_behind(hp):
			var sp := _cam.unproject_position(hp)
			var lines2 := _wrap(_bubble, 18, 300.0)
			var bw2 := 320.0
			var bh := 12.0 + lines2.size() * 22.0
			var br := Rect2(clampf(sp.x - bw2 / 2.0, 10.0, sz.x - bw2 - 10.0), clampf(sp.y - bh - 70.0, 90.0, sz.y - 200.0), bw2, bh)
			_hud_c.draw_style_box(_bubble_box(), br)
			var tip := Vector2(clampf(sp.x, br.position.x + 20.0, br.end.x - 20.0), br.end.y)
			_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), sp + Vector2(0, -30)]), Color(0.96, 0.96, 0.92))
			for i in lines2.size():
				_text(lines2[i], Vector2(br.position.x + 10, br.position.y + 20 + i * 22.0), 18, Color(0.1, 0.1, 0.12))
	if _phase == "end":
		var cw := 460.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y * 0.22, cw, 230.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.92))
		_text("VUORO PÄÄTTYI", Vector2(cr.position.x, cr.position.y + 40), 26, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		_text(_grade, Vector2(cr.position.x, cr.position.y + 82), 24, Color(0.5, 1, 0.55) if _result_pass else Color(1, 0.45, 0.4), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows := ["Hyvässä lämmössä %d %%" % roundi(_good_t / maxf(1.0, _tend_t) * 100.0), "Sammunut %d kertaa" % _outs,
			"Kipinäreikiä kankaassa %d" % _holes, "Lainattuja tikkuja %d" % _penalty]
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 124 + i * 24.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)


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


func _draw_cards(sz: Vector2) -> void:
	var n := TINDER.size()
	var cw := 138.0
	var ch := 100.0
	var gap := 12.0
	var total := n * cw + (n - 1) * gap
	var x0 := (sz.x - total) / 2.0
	var y0 := sz.y - 128.0 - ch
	var cmb := _combo(_sel) if not _sel.is_empty() else {"ig": 0.0, "burn": 0.0}
	for i in n:
		var r := Rect2(x0 + i * (cw + gap), y0, cw, ch)
		var picked := i in _sel
		var cur := i == _cursor and _phase == "pick"
		var col := Color(0.1, 0.11, 0.14, 0.86)
		if picked:
			col = Color(0.22, 0.2, 0.08, 0.9)
		_panel(r, col)
		if cur:
			_hud_c.draw_rect(r, Color(1, 0.85, 0.3), false, 3.0)
		_draw_icon(TINDER[i].id, Vector2(r.position.x + cw / 2.0, r.position.y + 36.0))
		_text(TINDER[i].name, Vector2(r.position.x, r.position.y + 72.0), 15, Color.WHITE, cw, HORIZONTAL_ALIGNMENT_CENTER)
		var st := "∞" if _stock[i] < 0 else "%d kpl" % _stock[i]
		_text(st if _stock[i] != 0 else "loppu", Vector2(r.position.x, r.position.y + 90.0), 13, Color(0.7, 0.7, 0.7), cw, HORIZONTAL_ALIGNMENT_CENTER)
		if picked:
			_text("PESÄSSÄ", Vector2(r.position.x, r.position.y + 16.0), 12, Color(1, 0.85, 0.3), cw, HORIZONTAL_ALIGNMENT_CENTER)
	var ix := (sz.x - total) / 2.0 + total + 20.0
	if ix + 130.0 > sz.x:
		ix = x0
	var info_y := y0 - 26.0
	if _phase == "pick":
		_text("Tulitikkuja %d   Syttymisen todennäköisyys %d %%" % [_matches, roundi(float(cmb.ig) * 100.0)], Vector2(x0, info_y), 16, Color(0.95, 0.9, 0.7))
	else:
		_text("Sytyke palaa: pilkkeet pesään (%d/%d)" % [_kindle, KINDLE_NEED], Vector2(x0, info_y), 18, Color(1, 0.75, 0.3))
		var pr := clampf(_tinder_t / maxf(0.1, _tinder_len), 0.0, 1.0)
		_hud_c.draw_rect(Rect2(x0 + total - 220, info_y - 12, 220, 10), Color(1, 1, 1, 0.15))
		_hud_c.draw_rect(Rect2(x0 + total - 220, info_y - 12, 220 * pr, 10), Color(1, 0.6, 0.15))


func _draw_icon(id: String, c: Vector2) -> void:
	var d := _hud_c
	match id:
		"nakki":  # näkkileipä: pyöreä rei'itetty ruisleipä, reunat tummat
			d.draw_circle(c, 26, Color(0.55, 0.38, 0.17))
			d.draw_circle(c, 23, Color(0.8, 0.62, 0.32))
			d.draw_circle(c, 6, Color(0.55, 0.38, 0.17))
			for k in 8:
				d.draw_circle(c + Vector2(cos(k * TAU / 8.0), sin(k * TAU / 8.0)) * 15.0, 1.8, Color(0.55, 0.38, 0.17))
		"lankki":  # kenkälankkipurkki: musta purkki, keltainen kansi
			d.draw_rect(Rect2(c.x - 22, c.y - 6, 44, 22), Color(0.08, 0.08, 0.08))
			d.draw_rect(Rect2(c.x - 24, c.y - 14, 48, 10), Color(0.9, 0.75, 0.12))
			d.draw_rect(Rect2(c.x - 24, c.y - 14, 48, 3), Color(1, 0.92, 0.5))
			d.draw_rect(Rect2(c.x - 14, c.y + 2, 28, 6), Color(0.9, 0.75, 0.12))
		"lehti":  # sanomalehti: taitettu, rivit
			d.draw_rect(Rect2(c.x - 24, c.y - 22, 48, 44), Color(0.85, 0.85, 0.8))
			d.draw_rect(Rect2(c.x - 24, c.y - 22, 48, 44), Color(0.3, 0.3, 0.3), false, 1.5)
			d.draw_rect(Rect2(c.x - 19, c.y - 17, 38, 8), Color(0.25, 0.25, 0.25))
			for k in 4:
				d.draw_rect(Rect2(c.x - 19, c.y - 4 + k * 6, 38, 2), Color(0.5, 0.5, 0.5))
		"kynttila":  # kynttilänpätkä
			d.draw_rect(Rect2(c.x - 9, c.y - 8, 18, 30), Color(0.95, 0.93, 0.82))
			d.draw_rect(Rect2(c.x - 9, c.y - 8, 5, 30), Color(1, 1, 0.95))
			d.draw_line(c + Vector2(0, -8), c + Vector2(0, -14), Color(0.15, 0.1, 0.1), 2.0)
			d.draw_circle(c + Vector2(0, -20), 6, Color(1, 0.7, 0.2))
			d.draw_circle(c + Vector2(0, -19), 3, Color(1, 0.95, 0.6))
		"havut":  # märät havut: vihreä oksa, pisaroita
			d.draw_line(c + Vector2(-26, 14), c + Vector2(26, -14), Color(0.35, 0.25, 0.15), 3.0)
			for k in 7:
				var p := c + Vector2(-22 + k * 7.5, 11 - k * 4.2)
				d.draw_line(p, p + Vector2(-6, -12), Color(0.12, 0.4, 0.2), 3.0)
				d.draw_line(p, p + Vector2(7, 10), Color(0.12, 0.4, 0.2), 3.0)
			d.draw_circle(c + Vector2(10, 22), 3, Color(0.4, 0.6, 0.95))
			d.draw_circle(c + Vector2(-12, 24), 2.5, Color(0.4, 0.6, 0.95))
