extends CanvasLayer
## Kipinävuoro: yö puolijoukkueteltassa (Hoikankankaan varuskunta, main.gd _varuskunta_acted "teltta"). Joku pitää aina
## kipinää: kaminaa ei saa päästää sammumaan, mutta ei liian kuumaksikaan, ja nukkujat valittavat kummastakin.
## Oma 3D-lavastus (SubViewport, own_world_3d, kuten kolmio_kohtaus.gd): teltan sisus, kamina keskellä, nukkuvat
## joukkuelaiset makuupusseissa (Looks.make-hahmoja) ja pelaaja kyykyssä kaminan ovella. Ruudun päällä vain käyttöliittymä.
##
## Alussa kamina on kylmä ja sytytys on pieni pulma (tornihuhut: näkkileipä + kenkälankki): valitse sytyke (max 2),
## raaputa tulitikku ja lisää pilkkeet, kun sytyke palaa. Sitten vuoro: halko ja pilke antavat polttoainetta,
## alaosan venttiili säätää vetoa. Jos tuli sammuu (hiillos alle 30 astetta), sytytys alkaa alusta; kuuma hiillos ottaa puun itse.
## Mänty sylkee kipinöitä kankaaseen, koivu ei. Yli 100 astetta liian kauan = teltta palaa.
##
## Koordinaatit (lavastus): kahdeksankulmaisen teltan keskitolppa origossa, ovisivu +Z:aan (kamera tulee ovelta), kamiina
## tolpan edessä (STOVE_AT) syöttöluukku kannessa, pelaaja kyykyssä kamiinan vasemmalla edessä, halkopino oikealla,
## sytytyslaatikko vasemmalla, nukkujat säteittäin jalat kamiinaan päin.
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
	["Venttiili pienelle, niin kamina ei vedä itteään tulipunaiseksi. Kun piippu hehkuu, on liikaa vetoa.", true],
	["Kuuma hiillos ottaa puun itte. Älä turhaan rapsuttele tikkuja.", true],
	["Märät havut paksuna pohjalle, ne savuttaa lämpimäksi.", false],
	["Venttiili kokonaan auki, niin se lämpiää kerralla. Ei se kuumene liikaa.", false],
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
var _hatch: Node3D  # syöttöluukun kansi (sarana takana)
var _hatch_glow: MeshInstance3D
var _hatch_open := 0.0  # 0 kiinni – 1 auki (animoitu)
var _hatch_t := 0.0  # sekuntia, jotka luukku vielä pysyy auki
var _valve: Node3D
var _valve_slots: Array[MeshInstance3D] = []
var _pipe_mat: StandardMaterial3D
var _drop: Node3D
var _drop_t := -1.0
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
	_me.position = STOVE_AT + Vector3(-0.5, 0.0, 0.42)
	var d := Vector3(0.5, 0, -0.42)  # kamiinaan päin
	_me.rotation.y = atan2(-d.x, -d.z)
	_me.play.call_deferred("Crouch_Idle", 0.0)
	_cam = Camera3D.new()
	_cam.fov = 64.0
	_stage.add_child(_cam)
	_cam.current = true


## Puolustusvoimien puolijoukkueteltta (Takala 2014, Theseus: Ø 5,0 m, korkeus 2,85 m; fi.wikipedia: kahdeksan seinätolppaa ja
## keskitolppa): kahdeksankulmainen, keskitolppa origossa, sivu 0 (ovi) +Z:aan. Sisältä oliivinvihreä puuvillakangas
## saumoineen, seinätolpat kulmissa, havut ja pohjakangas lattialla, kynttilälyhty keskitolpassa.
const TENT_N := 8
const TENT_R := 2.5
const TENT_WALL := 1.05
const TENT_H := 2.85
const STOVE_AT := Vector3(0, 0, 0.36)  # kamiina keskitolpan edessä (ovelle päin), kiinni tolpassa
const STOVE_R := 0.2
const STOVE_Y0 := 0.18  # rungon pohja (lankajalusta alla)
const STOVE_H := 0.62
const HATCH := Vector3(0, 0, 0.07)  # syöttöluukun keskus kannessa (kamiinan avaruus, ovelle päin)
const HATCH_R := 0.085


func _build_tent() -> void:
	var canvas := _mat(Color(0.36, 0.4, 0.27), 0.95)
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var seam_m := _mat(Color(0.22, 0.25, 0.16), 0.95)
	var wood := _mat(Color(0.5, 0.38, 0.25), 0.85)
	var base: Array[Vector3] = []
	var top: Array[Vector3] = []
	var apex := Vector3(0, TENT_H, 0)
	for i in TENT_N:
		var a := TAU * (i - 0.5) / TENT_N
		var d := Vector3(sin(a), 0, cos(a))
		base.append(d * TENT_R)
		top.append(d * TENT_R + Vector3(0, TENT_WALL, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in TENT_N:
		var j := (i + 1) % TENT_N
		var shade := 1.0 - 0.07 * (i % 2)
		var cw := Color(shade, shade, shade)
		for tri: Array in [[base[i], base[j], top[j]], [base[i], top[j], top[i]], [top[i], top[j], apex]]:
			var n: Vector3 = ((tri[1] as Vector3) - tri[0]).cross((tri[2] as Vector3) - tri[0]).normalized()
			if n.dot(-((tri[0] as Vector3) + tri[1] + tri[2]) * Vector3(1, 0, 1)) < 0.0:
				n = -n  # normaali sisäänpäin: kamera ja valot ovat sisällä
			for v: Vector3 in tri:
				st.set_color(cw)
				st.set_normal(n)
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	canvas.vertex_color_use_as_albedo = true
	mi.material_override = canvas
	_stage.add_child(mi)
	for i in TENT_N:
		var j := (i + 1) % TENT_N
		_rod(top[i] * 0.995, apex, 0.018, seam_m)  # kattosaumat
		_rod(top[i] * 0.995, top[j] * 0.995, 0.015, seam_m)  # räystässauma
		_rod(base[i] * 0.985, top[i] * 0.985, 0.028, wood)  # seinätolppa
	_cyl(_stage, 0.045, 0.05, TENT_H, Vector3(0, TENT_H / 2.0, 0), wood)  # keskitolppa
	# Ovi (sivu 0, +Z): päällekkäiset kangasliepeet, pystysauma ja nauhat (kamera on oven puolella, näkyy kuvan reunalla).
	var dm := (base[0] + base[1]) / 2.0 * 0.99
	_rod(dm, dm + Vector3(0, 1.35, 0) - dm.normalized() * 0.16, 0.012, seam_m)
	# Lattia: tallattu metsänpohja, pohjakangas keskellä ja havuja nukkujien alla.
	_cyl(_stage, TENT_R, TENT_R, 0.02, Vector3(0, -0.01, 0), _mat(Color(0.24, 0.2, 0.13)))
	_cyl(_stage, 0.9, 0.9, 0.01, Vector3(0, 0.005, 0.25), _mat(Color(0.3, 0.27, 0.2)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 314
	var havu := _mat(Color(0.14, 0.24, 0.12), 0.95)
	for k in 70:
		var a := rng.randf_range(PI * 0.45, PI * 1.55)
		var r := rng.randf_range(1.0, 2.2)
		var sp := _box(_stage, Vector3(0.05, 0.02, rng.randf_range(0.25, 0.45)), Vector3(sin(a) * r, 0.01, cos(a) * r), havu, Vector3(0, rng.randf() * 180.0, 0))
		sp.scale.x = 2.5
	# Kynttilälyhty keskitolpassa: pieni lämmin valo, jotta nukkujat erottuvat (kamiinan hehku tulee lisäksi).
	var lan := Node3D.new()
	lan.position = Vector3(-0.08, 1.75, -0.06)
	_stage.add_child(lan)
	var lm := _mat(Color(0.15, 0.15, 0.14), 0.5, 0.6)
	_box(lan, Vector3(0.1, 0.015, 0.1), Vector3(0, 0.08, 0), lm)
	_box(lan, Vector3(0.1, 0.015, 0.1), Vector3(0, -0.08, 0), lm)
	_box(lan, Vector3(0.08, 0.15, 0.08), Vector3.ZERO, _glow(Color(1.0, 0.8, 0.45), 1.2))
	var ll := OmniLight3D.new()
	ll.light_color = Color(1.0, 0.75, 0.45)
	ll.light_energy = 0.35
	ll.omni_range = 4.0
	lan.add_child(ll)


func _rod(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	_rod_in(_stage, a, b, r, m)


func _rod_in(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	mi.mesh = cm
	mi.material_override = m
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	parent.add_child(mi)


func _torus(parent: Node3D, r: float, thick: float, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r - thick
	tm.outer_radius = r + thick
	tm.rings = 24
	tm.ring_segments = 6
	mi.mesh = tm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


## Puolustusvoimien telttakamiina (Takala 2014: sylinterinmuotoinen pystykamiina, irrotettava jalusta, polttoaine päällä olevasta
## luukusta, veto alaosan kierrettävästä venttiilistä; kuva käytetyistä kamiinoista): ruosteenruskea teräslieriö (Ø 40 cm,
## 62 cm) lankarengasjalustalla, kannessa saranoitu pyöreä syöttöluukku kahvoineen ja hormin kaulus takana, kyljissä
## taivutetut kantokahvat, edessä alhaalla pyöreä vetoventtiili (raot hehkuvat). Hormi suoraan katon läpi huipun vierestä.
## Kamiinan avaruus: origo lattialla kamiinan alla, +Z ovelle ja pelaajaan päin.
func _build_stove() -> void:
	_stove = Node3D.new()
	_stove.position = STOVE_AT
	_stage.add_child(_stove)
	var wire := _mat(Color(0.12, 0.11, 0.1), 0.6, 0.6)
	_stove_mat = _mat(Color(0.11, 0.085, 0.07), 0.85, 0.35)
	_stove_mat.emission_enabled = true
	_stove_mat.emission = Color(1, 0.22, 0.03)
	_stove_mat.emission_energy_multiplier = 0.0
	var y0 := STOVE_Y0
	var top_y := y0 + STOVE_H
	# Lankajalusta: kolme jalkaa ja kaksi rengasta.
	_torus(_stove, 0.24, 0.008, Vector3(0, 0.02, 0), wire)
	_torus(_stove, 0.19, 0.008, Vector3(0, y0, 0), wire)
	for k in 3:
		var a := TAU * k / 3.0 + 0.4
		var lo := Vector3(sin(a) * 0.24, 0.02, cos(a) * 0.24)
		var hi := Vector3(sin(a) * 0.19, y0, cos(a) * 0.19)
		_rod_in(_stove, lo, hi, 0.009, wire)
	# Runko, pohja- ja yläreunan vahvikevanteet, kansi.
	var body := _cyl(_stove, STOVE_R, STOVE_R, STOVE_H, Vector3(0, y0 + STOVE_H / 2.0, 0), _stove_mat)
	(body.mesh as CylinderMesh).radial_segments = 24
	_torus(_stove, STOVE_R + 0.004, 0.008, Vector3(0, y0 + 0.02, 0), _stove_mat)
	_torus(_stove, STOVE_R + 0.004, 0.008, Vector3(0, top_y - 0.01, 0), _stove_mat)
	_cyl(_stove, STOVE_R + 0.006, STOVE_R + 0.006, 0.012, Vector3(0, top_y + 0.006, 0), _stove_mat)
	# Ruostelaikut ja nokijuovat kyljessä (ohuet levyt pinnan päällä).
	var rust := _mat(Color(0.3, 0.14, 0.06), 0.95)
	for k in 5:
		var a := 0.6 + k * 1.15
		var rp := Vector3(sin(a) * (STOVE_R + 0.002), y0 + 0.12 + 0.09 * (k % 4), cos(a) * (STOVE_R + 0.002))
		var r := _box(_stove, Vector3(0.07 + 0.02 * (k % 2), 0.05 + 0.03 * (k % 3), 0.004), rp, rust)
		r.rotation.y = a
	# Syöttöluukku: aukon hehku (näkyy luukun ollessa auki), saranoitu kansi ja kahva.
	var hole := _cyl(_stove, HATCH_R, HATCH_R, 0.006, HATCH + Vector3(0, top_y + 0.013, 0), _glow(Color(1.0, 0.45, 0.08), 0.0))
	_hatch_glow = hole
	_hatch = Node3D.new()
	_hatch.position = HATCH + Vector3(0, top_y + 0.016, -HATCH_R)  # sarana takareunassa
	_stove.add_child(_hatch)
	var lid_m := _mat(Color(0.17, 0.13, 0.11), 0.7, 0.4)
	_cyl(_hatch, HATCH_R + 0.012, HATCH_R + 0.012, 0.012, Vector3(0, 0.006, HATCH_R), lid_m)
	var hm := _mat(Color(0.3, 0.3, 0.3), 0.4, 0.8)
	_box(_hatch, Vector3(0.012, 0.03, 0.012), Vector3(-0.03, 0.025, HATCH_R + 0.02), hm)
	_box(_hatch, Vector3(0.012, 0.03, 0.012), Vector3(0.03, 0.025, HATCH_R + 0.02), hm)
	_box(_hatch, Vector3(0.075, 0.012, 0.012), Vector3(0, 0.04, HATCH_R + 0.02), hm)
	_box(_stove, Vector3(0.05, 0.02, 0.02), HATCH + Vector3(0, top_y + 0.02, -HATCH_R - 0.01), hm)  # sarana
	# Hormin kaulus kannen takaosassa ja hormi suoraan ylös katon läpi (huipun vieressä, teräsrengas kankaassa).
	var pipe_m := _mat(Color(0.1, 0.085, 0.075), 0.75, 0.4)
	_pipe_mat = pipe_m
	pipe_m.emission_enabled = true
	pipe_m.emission = Color(1, 0.2, 0.03)
	pipe_m.emission_energy_multiplier = 0.0
	_cyl(_stove, 0.065, 0.065, 0.07, Vector3(0, top_y + 0.035, -0.1), _stove_mat)
	var pipe_h := TENT_H + 0.2 - top_y
	_cyl(_stove, 0.057, 0.057, pipe_h, Vector3(0, top_y + pipe_h / 2.0, -0.1), pipe_m)
	for k in 4:  # putkiosien saumat
		_torus(_stove, 0.059, 0.005, Vector3(0, top_y + 0.45 + k * 0.5, -0.1), pipe_m)
	var apo := TENT_R * cos(PI / TENT_N)
	var pz := absf(STOVE_AT.z - 0.1)
	_cyl(_stove, 0.12, 0.12, 0.02, Vector3(0, TENT_H - (TENT_H - TENT_WALL) * pz / apo, -0.1), _mat(Color(0.5, 0.5, 0.48), 0.4, 0.7),
		Vector3(rad_to_deg(atan2(TENT_H - TENT_WALL, apo)), 0, 0))  # hormin teräsrengas kankaassa
	# Kiinnityslanka keskitolppaan.
	_rod(STOVE_AT + Vector3(0, top_y - 0.05, -STOVE_R), Vector3(0, top_y - 0.03, 0.04), 0.004, wire)
	# Kantokahvat kyljissä (taivutettu rauta).
	for sx: float in [-1.0, 1.0]:
		var hx := sx * (STOVE_R + 0.035)
		_box(_stove, Vector3(0.012, 0.012, 0.12), Vector3(hx, top_y - 0.12, 0), hm)
		for sz: float in [-0.06, 0.06]:
			_box(_stove, Vector3(0.035, 0.012, 0.012), Vector3(sx * (STOVE_R + 0.018), top_y - 0.12, sz), hm)
	# Vetoventtiili edessä alhaalla: kiinteä levy, kiertyvä kiekko (raot ja nuppi), raot hehkuvat tulen mukaan.
	var vz := STOVE_R + 0.004
	var vy := y0 + 0.1
	_cyl(_stove, 0.06, 0.06, 0.008, Vector3(0, vy, vz), _stove_mat, Vector3(90, 0, 0))
	_valve = Node3D.new()
	_valve.position = Vector3(0, vy, vz + 0.008)
	_stove.add_child(_valve)
	_cyl(_valve, 0.055, 0.055, 0.006, Vector3.ZERO, lid_m, Vector3(90, 0, 0))
	_valve_slots = []
	for k in 4:
		var a := TAU * k / 4.0
		var sl := _box(_valve, Vector3(0.012, 0.03, 0.004), Vector3(cos(a) * 0.032, sin(a) * 0.032, 0.004), _glow(Color(1.0, 0.4, 0.06), 0.0))
		sl.rotation.z = a + PI / 2.0
		_valve_slots.append(sl)
	_cyl(_valve, 0.012, 0.012, 0.03, Vector3(0, 0, 0.015), hm, Vector3(90, 0, 0))  # nuppi
	_box(_valve, Vector3(0.05, 0.01, 0.01), Vector3(0, 0, 0.03), hm)  # nupin siipi (kertoo asennon)
	# Hiillos ja liekit syöttöluukun alla (näkyvät, kun luukku on auki).
	_ember_mi = _cyl(_stove, HATCH_R * 0.9, HATCH_R * 0.9, 0.004, HATCH + Vector3(0, top_y + 0.016, 0), _glow(Color(1.0, 0.35, 0.05), 0.0))
	_ember_mi.visible = false
	for i in 5:
		var f := _sph(_stove, 0.03, HATCH + Vector3(-0.04 + i * 0.02, top_y + 0.05, 0.01 * (i % 2)), _glow(Color(1.0, 0.6 + i * 0.05, 0.1), 2.5), Vector3(0.8, 1.8, 0.8))
		f.visible = false
		_flames.append(f)
	_door_glow = hole
	# Valo: kamiinan kyljen ja luukun hehku (kamiinan edessä ja yllä).
	_light = OmniLight3D.new()
	_light.position = Vector3(0, top_y + 0.15, 0.3)
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.light_energy = 0.1
	_light.omni_range = 5.0
	_light.shadow_enabled = true
	_stove.add_child(_light)
	# Liekkien kielet syöttöluukusta (vain luukku auki) ja rätinä.
	_flame_p = CPUParticles3D.new()
	_flame_p.position = HATCH + Vector3(0, top_y + 0.02, 0)
	_flame_p.emitting = false
	_flame_p.amount = 28
	_flame_p.lifetime = 0.4
	_flame_p.randomness = 0.6
	_flame_p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flame_p.emission_sphere_radius = HATCH_R * 0.7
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
	fm.radius = 0.025
	fm.height = 0.09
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
	_fire_snd = Sfx.loop_on(_stove, "puuhella", -40.0)
	_fire_snd.stream_paused = true
	# Kipinät (mänty sylkee luukusta) ja savu (luukusta, kun veto ei riitä).
	_sparks = CPUParticles3D.new()
	_sparks.position = HATCH + Vector3(0, top_y + 0.05, 0)
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 40
	_sparks.lifetime = 1.4
	_sparks.explosiveness = 1.0
	_sparks.direction = Vector3(0, 1, 0.3)
	_sparks.spread = 35.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 4.0
	_sparks.gravity = Vector3(0, -3, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 6
	sm.rings = 3
	_sparks.mesh = sm
	_sparks.material_override = _glow(Color(1, 0.7, 0.2), 4.0)
	_stove.add_child(_sparks)
	_smoke_p = CPUParticles3D.new()
	_smoke_p.position = HATCH + Vector3(0, top_y + 0.04, 0)
	_smoke_p.emitting = false
	_smoke_p.amount = 24
	_smoke_p.lifetime = 2.5
	_smoke_p.direction = Vector3(0, 1, 0.3)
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
	# Sytytys: sytyke luukun alla ja tulitikun liekki pelaajan kädessä luukun yllä.
	_tinder_node = Node3D.new()
	_tinder_node.position = HATCH + Vector3(0, top_y + 0.012, 0)
	_stove.add_child(_tinder_node)
	_tinder_node.visible = false
	_box(_tinder_node, Vector3(0.12, 0.012, 0.08), Vector3(0, 0, 0), _mat(Color(0.78, 0.6, 0.35)), Vector3(0, 12, 0))
	_match_flame = _sph(_stove, 0.022, HATCH + Vector3(-0.03, top_y + 0.09, 0.05), _glow(Color(1.0, 0.75, 0.25), 3.0), Vector3(0.7, 1.6, 0.7))
	_match_flame.visible = false
	# Pudotettava puu (animaatio: kädestä luukkuun).
	_drop = Node3D.new()
	_stove.add_child(_drop)
	_drop.visible = false
	_cyl(_drop, 0.035, 0.035, 0.28, Vector3.ZERO, _mat(Color(0.86, 0.84, 0.78), 0.95), Vector3(90, 0, 0))


func _build_logs() -> void:
	var pile := Node3D.new()
	pile.position = Vector3(0.78, 0.0, 0.62)
	pile.rotation.y = 0.5
	_stage.add_child(pile)
	var rows := [4, 3, 2]
	for r in rows.size():
		for i in rows[r]:
			var birch: bool = (i + r) % 3 != 1
			var zc: float = -0.27 + 0.18 * i - 0.09 * (int(rows[r]) - 3)
			_cyl(pile, 0.065, 0.065, 0.45, Vector3(0, 0.075 + r * 0.13, zc), _mat(Color(0.86, 0.84, 0.78) if birch else Color(0.42, 0.24, 0.14), 0.95), Vector3(0, 0, 90))
			for sg: float in [-1.0, 1.0]:  # päätypinta (vaalea)
				_cyl(pile, 0.06, 0.06, 0.005, Vector3(sg * 0.226, 0.075 + r * 0.13, zc), _mat(Color(0.8, 0.66, 0.45)), Vector3(0, 0, 90))
			if birch:
				_box(pile, Vector3(0.16, 0.02, 0.05), Vector3(0.05, 0.075 + r * 0.13 + 0.06, zc), _mat(Color(0.08, 0.08, 0.08)))
	for i in 5:  # pilkkeet pinon vieressä
		_cyl(pile, 0.025, 0.025, 0.26, Vector3(0.0, 0.03, 0.4 + i * 0.06), _mat(Color(0.78, 0.66, 0.46)), Vector3(0, 0, 90))


func _build_crate() -> void:
	var cr := Node3D.new()
	cr.position = Vector3(-0.95, 0.0, 0.95)
	cr.rotation.y = -0.4
	_stage.add_child(cr)
	var wood := _mat(Color(0.32, 0.36, 0.22), 0.9)  # ammuslaatikko, oliivi
	_box(cr, Vector3(0.7, 0.32, 0.4), Vector3(0, 0.16, 0), wood)
	_box(cr, Vector3(0.72, 0.03, 0.42), Vector3(0, 0.335, 0), _mat(Color(0.36, 0.4, 0.25), 0.9))
	_box(cr, Vector3(0.2, 0.025, 0.07), Vector3(0, 0.34, 0.205), _mat(Color(0.9, 0.8, 0.2)))  # keltainen tunnus
	_box(cr, Vector3(0.22, 0.07, 0.14), Vector3(-0.22, 0.385, -0.02), _mat(Color(0.8, 0.62, 0.3)))  # näkkileipäpaketti
	_box(cr, Vector3(0.12, 0.004, 0.08), Vector3(-0.22, 0.423, -0.02), _mat(Color(0.7, 0.2, 0.15)))
	_cyl(cr, 0.05, 0.05, 0.035, Vector3(0.0, 0.375, 0.0), _mat(Color(0.08, 0.08, 0.08), 0.4, 0.5))  # kenkälankki
	_cyl(cr, 0.045, 0.045, 0.006, Vector3(0.0, 0.395, 0.0), _mat(Color(0.9, 0.75, 0.1), 0.4, 0.5))
	_box(cr, Vector3(0.07, 0.02, 0.045), Vector3(0.2, 0.36, 0.08), _mat(Color(0.75, 0.12, 0.1)))  # tulitikkurasia
	_box(cr, Vector3(0.22, 0.012, 0.16), Vector3(0.14, 0.352, -0.1), _mat(Color(0.82, 0.82, 0.78)), Vector3(0, 20, 0))  # sanomalehti
	_cyl(cr, 0.015, 0.016, 0.07, Vector3(0.28, 0.375, -0.05), _mat(Color(0.94, 0.92, 0.8)))  # kynttilänpätkä


## Nukkujat puoliympyrässä jalat kamiinaan päin ja pää ulkoseinää kohti (fi.wikipedia), makuupussissa makuualustalla.
## Kulma +Z:sta (ovi ja kamiina) myötäpäivään; oven ja pelaajan puoli (+Z) jää vapaaksi. Jokaisella oma solmu, jonka +Z = pään suunta.
const SLEEP_ANG := [95.0, 140.0, 185.0, 230.0, 275.0]
const FEET_R := 0.52


func _build_sleepers() -> void:
	for i in SLEEP_ANG.size():
		var a := deg_to_rad(float(SLEEP_ANG[i]))
		var d := Vector3(sin(a), 0, cos(a))
		var hgt := [1.78, 1.74, 1.8, 1.72, 1.76][i] as float
		var hair: Color = [Color(0.2, 0.14, 0.1), Color(0.78, 0.62, 0.3), Color(0.1, 0.08, 0.07), Color(0.55, 0.3, 0.12), Color(0.7, 0.55, 0.3)][i]
		var spot := Node3D.new()
		spot.position = d * FEET_R
		spot.rotation.y = atan2(d.x, d.z)  # +Z = pää
		_stage.add_child(spot)
		var look := {"shirt": Color(0.3, 0.34, 0.22), "pants": Color(0.24, 0.27, 0.2), "shoes": Color(0.1, 0.1, 0.1), "shoe": "saapas",
			"hair": "Hair_Buzzed", "hair_color": hair, "height": hgt, "bulk": 0.1 * (i % 3) - 0.05}
		var c: Node3D = Looks.make(spot, look)
		c.position = Vector3(0, 0.15, 0)
		c.rotation_degrees = Vector3(90, 0, 0)  # selällään, jalat solmun origossa, pää +Z:aan
		c.play.call_deferred("Idle", 0.0)
		_people.append(c)
		_heads.append(d * (FEET_R + hgt - 0.1) + Vector3(0, 0.4, 0))
		var bm := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.3
		cap.height = 1.55
		bm.mesh = cap
		bm.material_override = _mat(Color(0.2, 0.25, 0.18) if i % 2 == 0 else Color(0.24, 0.28, 0.2), 0.95)
		bm.position = Vector3(0, 0.15, 0.7)
		bm.rotation_degrees = Vector3(90, 0, 0)
		bm.scale = Vector3(0.9, 1.0, 0.5)  # pussi kattaa jalat ja vartalon rintaan asti
		bm.set_meta("pehmea", true)  # makuupussi: hahmo on pussin sisällä tarkoituksella
		spot.add_child(bm)
		_sph(spot, 0.17, Vector3(0, 0.12, hgt + 0.0), _mat(Color(0.75, 0.74, 0.68)), Vector3(1.0, 0.45, 0.8))  # tyyny (reppu) pään alla
		_box(spot, Vector3(0.55, 0.02, hgt + 0.2), Vector3(0, 0.012, hgt / 2.0), _mat(Color(0.22, 0.24, 0.16)))  # makuualusta


## Kamera ovelta: kamiinan kansi ja syöttöluukku keskellä ja isona (projisoidaan, ei arvata). Kamera pysyy teltan sisällä
## (ovisivun apoteema 2,31 m), pelaaja vasemmalla, halkopino oikealla, nukkujat taustalla.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var top := STOVE_AT + HATCH + Vector3(0, STOVE_Y0 + STOVE_H, 0)
	var mid := STOVE_AT + Vector3(0, STOVE_Y0 + STOVE_H * 0.5, 0)
	var edge := mid + Vector3(STOVE_R, 0, 0)
	var best := INF
	var be := Vector3(0.3, 1.6, 2.0)
	var bl := mid
	for xi in 7:
		for yi in 7:
			for zi in 6:
				var eye := Vector3(-0.3 + xi * 0.1, 1.25 + yi * 0.1, 1.55 + zi * 0.12)
				var look := mid + Vector3(0, -0.05, -0.3)
				_cam.look_at_from_position(eye, look)
				var a := _cam.unproject_position(top)
				var m := _cam.unproject_position(mid)
				var d := 2.0 * m.distance_to(_cam.unproject_position(edge))
				var err := absf(m.y / size.y - 0.58) + absf(m.x / size.x - 0.5) * 0.7 + absf(d - 0.2 * size.y) / (0.2 * size.y) + absf(a.y - m.y) / size.y * 0.0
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
		Sfx.nappi("liike")
	elif Input.is_action_just_pressed("right"):
		_cursor = (_cursor + 1) % TINDER.size()
		Sfx.nappi("liike")
	if Input.is_action_just_pressed("interact"):
		if _cursor in _sel:
			_sel.erase(_cursor)
		elif _stock[_cursor] == 0:
			_say("%s on loppu." % TINDER[_cursor].name, 2.0)
		elif _sel.size() >= 2:
			_say("Pesään mahtuu kerrallaan kaksi sytykettä.", 2.0)
		else:
			_sel.append(_cursor)
			Sfx.nappi("poiminta", -3.0)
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
	Sfx.play("tulitikku", -4.0)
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
		_drop_t = 0.0
		Sfx.play("step_wood", -12.0, 1.3)
	if _kindle >= KINDLE_NEED:
		_phase = "tend"
		_lit = true
		_temp = maxf(_temp, 18.0)
		_tinder_node.visible = false
		_sel.clear()
		_say("Kamina syttyi! Nyt pidetään kipinää: halko %s, pilke %s, venttiili %s/%s." % [Settings.cap("interact"), Settings.cap("jump"),
			Settings.cap("forward"), Settings.cap("back")], 5.0)
		Sfx.palaute("onnistuminen")
		return
	if _tinder_t <= 0.0:
		_phase = "pick"
		_tinder_node.visible = false
		_fuel = maxf(0.0, _fuel - 0.05)
		_sel.clear()
		_say("Sytyke paloi loppuun, eikä pilkkeet ottaneet tulta. Uusi yritys: %d tikkua jäljellä." % _matches, 4.0)
		Sfx.palaute("virhe")


func _add_log(big: bool) -> void:
	var amount := LOG_BIG if big else LOG_SMALL
	_hand_anim = 0.6
	_hatch_t = 1.4  # luukku auki: puu pudotetaan kannen syöttöluukusta
	_drop_t = 0.0
	_drop.scale = Vector3.ONE * (1.4 if big else 0.8)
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
		Sfx.palaute("virhe")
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
		Sfx.palaute("virhe")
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
	Sfx.palaute("voitto" if _result_pass else "havio")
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
	# Syöttöluukku: auki sytytyksessä ja hetken puun lisäämisen jälkeen; kansi kääntyy saranasta taakse.
	_hatch_t = maxf(0.0, _hatch_t - delta)
	var want_open := 1.0 if (_phase in ["pick", "burn"] or _hatch_t > 0.0) else 0.0
	_hatch_open = move_toward(_hatch_open, want_open, delta * 4.0)
	_hatch.rotation.x = -deg_to_rad(105.0) * _hatch_open
	var open := _hatch_open > 0.3
	var flick := 0.85 + 0.15 * sin(_t * 17.0) * sin(_t * 9.3)
	var top_y := STOVE_Y0 + STOVE_H
	for i in _flames.size():
		var fl := _flames[i]
		fl.visible = f > 0.05 and open
		var s := f * (0.8 + 0.4 * sin(_t * (9.0 + i * 3.0) + i))
		fl.scale = Vector3(0.7, 0.5 + 2.0 * s, 0.7) * (0.6 + 0.4 * f)
		fl.position.y = top_y + 0.01 + 0.03 * fl.scale.y
	# Puu kädestä luukkuun.
	if _drop_t >= 0.0:
		_drop_t += delta
		var k := clampf(_drop_t / 0.35, 0.0, 1.0)
		var from := Vector3(-0.32, top_y + 0.25, 0.3)
		var to := HATCH + Vector3(0, top_y - 0.05, 0)
		_drop.visible = k < 1.0
		_drop.position = from.lerp(to, k) + Vector3(0, 0.12 * sin(k * PI), 0)
		_drop.rotation = Vector3(-0.6 * k, 0.4, 0)
		if k >= 1.0:
			_drop_t = -1.0
	# Venttiili kiertyy (nupin siipi pystyssä = auki), raot hehkuvat tulen ja vedon mukaan; hormi hehkuu kuumana.
	_valve.rotation.z = lerpf(0.0, PI / 2.0, _air)
	var glow_e := (f * (0.4 + _air) * 2.0 if _lit or _phase == "burn" else 0.0) * flick
	for sl in _valve_slots:
		(sl.material_override as StandardMaterial3D).emission_energy_multiplier = glow_e
		(sl.material_override as StandardMaterial3D).albedo_color = Color(0.08, 0.06, 0.05).lerp(Color(1.0, 0.45, 0.08), clampf(glow_e, 0.0, 1.0))
	_flame_p.emitting = f > 0.05 and open
	_flame_p.speed_scale = 0.8 + 0.8 * f
	_flame_p.scale = Vector3.ONE * (0.6 + 0.9 * f)
	if _fire_snd != null:
		_fire_snd.stream_paused = f <= 0.05
		_fire_snd.volume_db = lerpf(-14.0, 6.0, f)
		_fire_snd.pitch_scale = 0.95 + 0.15 * f
	var hot := clampf((_temp - 25.0) / 75.0, 0.0, 1.0)
	var red := clampf((_temp - 72.0) / 28.0, 0.0, 1.0)  # kylki punertuu vasta liian kuumana (yli 72 °)
	_stove_mat.emission_energy_multiplier = red * red * 0.45
	_stove_mat.albedo_color = Color(0.11, 0.085, 0.07).lerp(Color(0.42, 0.09, 0.04), red * red)
	var pipe_hot := clampf((_temp - 70.0) / 30.0, 0.0, 1.0)  # yli 70 °: hormin alaosa alkaa hehkua (varoitus)
	_pipe_mat.emission_energy_multiplier = pipe_hot * pipe_hot * 0.35
	_pipe_mat.albedo_color = Color(0.1, 0.085, 0.075).lerp(Color(0.4, 0.08, 0.03), pipe_hot)
	var em := (0.6 if _lit or _temp >= T_EMBER else 0.0) * (0.4 + f)
	_ember_mi.visible = open
	(_ember_mi.material_override as StandardMaterial3D).emission_energy_multiplier = em
	(_ember_mi.material_override as StandardMaterial3D).albedo_color = Color(0.04, 0.035, 0.03).lerp(Color(1.0, 0.3, 0.05), clampf(em, 0.0, 1.0))  # kylmä pesä on musta
	_hatch_glow.visible = open and (f > 0.05 or _temp > 40.0)
	(_hatch_glow.material_override as StandardMaterial3D).emission_energy_multiplier = 1.5 * maxf(f, 0.3)
	# Valo: luukku auki = kirkas kajo ylös telttaan, kiinni = vain kyljen ja venttiilin hehku.
	_light.light_energy = (0.12 + f * (2.2 if open else 0.7) + hot * 0.6) * flick
	_light.light_color = Color(1.0, 0.5 + 0.1 * f, 0.18)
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
			_keys.set_text("%s halko   %s pilke   %s venttiili auki / kiinni   %s vaihda halko   %s lopeta" % [Settings.cap("interact"),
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
	# Vasen yläkulma: kello, lämpömittari, polttoaine ja veto (venttiili).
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
	# Polttoaine ja veto
	var fy := by + 52.0
	_text("Puuta", Vector2(bx, fy + 10), 13, Color(0.85, 0.85, 0.85))
	_hud_c.draw_rect(Rect2(bx + 56, fy, 100, 10), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx + 56, fy, 100 * clampf(_fuel / 1.0, 0.0, 1.0), 10), Color(0.8, 0.55, 0.25))
	_text("Veto", Vector2(bx + 172, fy + 10), 13, Color(0.85, 0.85, 0.85))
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
