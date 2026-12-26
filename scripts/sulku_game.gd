extends CanvasLayer
## Sulkuvahdin apulaisena Tervakanavalla (#111 idea 12, main.gd _start_sulku): kesän tervansoutunäytöksessä kaksi
## tervavenettä sulutetaan Ämmäkosken sulusta, ensin lastissa alavirtaan ja sitten paluukuormassa ylävirtaan.
## Oma 3D-lavastus SubViewportissa (pelimaailman kanava on rinteessä ja sen kaivannossa on vanhoja vikoja, V-244, joten
## toimivaa sulkua ei saa sinne siististi). Esikuvat Commonsista: Ämmäkoski_tar_canal_01–03.jpg, Kajaani_tar_boat_canal.JPG
## ja _2.JPG ja Tar_boat_in_Kajaani.JPG: kapea lautavuorattu sulkukammio, valkoiset säleaidat, tervatut puuportit, joiden
## päällä hammastanko ja pitkä vipu, graniittilohkoinen kanava ja musta kapea tervavene tynnyrit poikittain kahdessa
## kerroksessa. Keksittyä: yksilehtiset portit kääntöpuomilla (kuvista ei näe lehtien määrää), mitat, sulkuvahti,
## soutajat, paluukuorma ja se, että apulainen saa käyttää sulkua. Etelän (pelaajan) puolelta aita on jätetty pois, ettei
## se peitä kammiota kameralta.
## Kehys: +X = alavirta, +Z = etelä (pelaajan puoli), kansi y = 0. Yläportti x = -9, alaportti x = +9, molemmat
## saranoitu etelän puolelle ja aukeavat ylävirtaan; kääntöpuomi on lehden jatke saranan yli maalle.
## Ohjaus: vasen/oikea juoksee kantta pitkin, toiminto = portin puomi, hyppy = luukun vipu. Portti liikkuu vain, kun vesi
## on sen molemmin puolin samalla tasolla; luukkua käytetään portti kiinni.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")

const GX: Array[float] = [-9.0, 9.0]  # porttien x: [ylä, ala]
const CH := 1.8         # sulkukammion puolileveys
const TH := 2.6         # kanavan puolileveys
const Y_UP := -0.9      # ylävesi
const Y_LO := -3.1      # alavesi
const BED_UP := -1.7
const BED_LO := -4.3
const HINGE_Z := 1.72
const LEAF := 3.7       # portin lehden pituus
const BEAM := 4.4       # kääntöpuomin pituus saranasta maalle
const BEAM_R := 4.15    # työntöpaikka puomilla
const Z_RUN := 7.3      # juoksulinja kannella (puomin pään ulkopuolella)
const RUN := 5.6
const GATE_T := 2.4     # portin kääntö (s)
const SLUICE_T := 1.5   # luukun veivaus (s)
const FLOW := 0.42      # pinnan nopeus luukku auki (m/s): 2,2 m noin 5 s
const BOAT_LEN := 11.0
const BOAT_HALF := 5.5
const V_ROW := 2.6
const V_LOCK := 2.1
const KIITETTAVA_S := 130.0
const HYVA_S := 175.0
const MAX_S := 300.0
const PALKKA := {"Kiitettävä": 25, "Hyvä": 18, "Välttävä": 10}
const VAHTI_Z := 3.0     # sulkuvahdin linja etelän kannella, puomien kaarien välissä (x -3,5..8)
const VAHTI := {"shirt": Color(0.2, 0.25, 0.33), "pants": Color(0.2, 0.19, 0.18), "hair": "Hair_SimpleParted",
	"old": true, "hair_color": Color(0.7, 0.7, 0.68), "height": 1.76, "belly": 0.55}
const TAR := Color(0.085, 0.07, 0.06)
const WOOD_OLD := Color(0.33, 0.3, 0.27)
const WOOD_NEW := Color(0.5, 0.33, 0.2)
const STONE := Color(0.5, 0.49, 0.47)
const WHITE := Color(0.93, 0.93, 0.9)

var bot := false

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _cam_x := 6.0
var _hud_c: Control
var _keys: Control
var _me: Node3D
var _katsojat: Array = []  # näytöksen yleisö pohjoisen aidan takana
var _vahti: Node3D
var _water: MeshInstance3D
var _pivot: Array[Node3D] = []    # porttien saranat
var _rack: Array[Node3D] = []     # hammastangot (nousevat luukun mukana)
var _lever: Array[Node3D] = []    # vivut
var _jet: Array[CPUParticles3D] = []
var _gate: Array[float] = [0.0, 1.0]  # 0 = kiinni, 1 = auki
var _sl: Array[float] = [0.0, 0.0]
var _level := Y_LO
var _boats: Array = []  # {node, dir, x, z, tila, oars, crew, sisalla}
var _bi := 0            # sulutettava vene
var _t := 0.0
var _virheet := 0
var _done := false
var _lopussa := false
var _busy := 0.0
var _mode := "vapaa"    # vapaa | reitti | tyo | paluu
var _route: Array[Vector3] = []
var _job := {}          # {laji: portti|luukku, g, from, to, t}
var _move := 0.0        # liikesuunta (-1, 0, 1)
var _ext_move := 0.0    # testin liikesuunta (ohittaa näppäimet)
var _both_t := 0.0
var _hint_t := 0.0
var _last_want := ""
var _bubble := ""
var _bubble_t := 0.0
var _shake := 0.0
var _flow_snd := 0.0
var _viesti := ""
var _viesti_t := 0.0
var _cam_fix: Array[Vector3] = []  # testin lähikuvakamera [paikka, kohde]


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_vp.size = Vector2i(get_viewport().get_visible_rect().size)
	svc.add_child(_vp)
	_stage = Node3D.new()
	_vp.add_child(_stage)
	_build_stage()
	_build_gates()
	_boats.append(_build_boat(1.0, -34.0, 0.0))
	_boats.append(_build_boat(-1.0, 21.0, -1.3))
	_build_people()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 400.0
	_stage.add_child(_cam)
	_cam.current = true
	_apply()
	_place_cam(1.0)
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_say("Tervavene tulee ylävirrasta. Kammio on alaveden tasossa ja alaportti auki: sulje se ensin puomista.", 8.0)
	_update_keys()


# --- Lavastus -----------------------------------------------------------------------------------------------------

func _m(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _bx(parent: Node3D, size: Vector3, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	return B.mesh(parent, B.boxm(size), pos, c, rot)


## Laatikko kahden x:n ja kahden z:n väliin, yläpinta y1 ja alapinta y0.
func _slab(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, c: Color) -> MeshInstance3D:
	return _bx(_stage, Vector3(x1 - x0, y1 - y0, z1 - z0), Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0), c)


func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.3, 0.5, 0.82)
	sm.sky_horizon_color = Color(0.72, 0.82, 0.9)
	sm.ground_horizon_color = Color(0.5, 0.62, 0.45)
	sm.ground_bottom_color = Color(0.3, 0.42, 0.25)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.0005
	env.fog_light_color = Color(0.75, 0.83, 0.9)
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 150, 0)  # aurinko etelästä ja hieman alavirrasta: valo osuu kammion pohjoisseinään
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	_stage.add_child(sun)
	var grass := Color(0.2, 0.32, 0.13)
	var deck := Color(0.44, 0.38, 0.3)
	# Maa kanavan molemmin puolin (kanavan kohta jää auki) ja lankkukansi sulun kohdalla.
	_slab(-70, 70, -60, -3.4, -0.6, -0.02, grass)
	_slab(-70, 70, 3.4, 60, -0.6, -0.02, grass)
	_slab(-70, -50, -3.4, 3.4, -0.6, -0.02, grass)
	_slab(50, 70, -3.4, 3.4, -0.6, -0.02, grass)
	var grng := RandomNumberGenerator.new()
	grng.seed = 7
	for k in 60:  # nurmen sävylaikut
		var gx := grng.randf_range(-66.0, 66.0)
		var gz := grng.randf_range(10.5, 56.0) * (1.0 if k % 2 == 0 else -1.0)
		var gw := grng.randf_range(3.0, 9.0)
		_slab(gx - gw, gx + gw, gz - gw * 0.6, gz + gw * 0.6, -0.02, -0.012, grass.lightened(grng.randf_range(0.03, 0.12)) if k % 3 else grass.darkened(0.15))
	_slab(-15.5, 16.0, 1.8, 9.2, -0.3, 0.0, deck)
	_slab(-15.5, 16.0, -6.4, -1.8, -0.3, 0.0, deck)
	var x := -15.2
	while x < 16.0:  # lankkujen saumat
		_slab(x, x + 0.025, 1.8, 9.2, -0.01, 0.004, deck.darkened(0.35))
		_slab(x, x + 0.025, -6.4, -1.8, -0.01, 0.004, deck.darkened(0.35))
		x += 0.34
	_slab(-50, -15.5, 4.6, 6.2, -0.05, 0.005, Color(0.6, 0.56, 0.48))  # sorapolku kanavan vartta
	_slab(16.0, 50, 4.6, 6.2, -0.05, 0.005, Color(0.6, 0.56, 0.48))
	# Kanavan graniittiseinät (ylä- ja alaosa) ja kansikivet; saumat tummina vaakaraitoina.
	for s: float in [-1.0, 1.0]:
		_slab(-50, -13.2, minf(s * TH, s * 3.4), maxf(s * TH, s * 3.4), BED_UP - 0.5, 0.0, STONE)
		_slab(10.2, 50, minf(s * TH, s * 3.4), maxf(s * TH, s * 3.4), BED_LO - 0.5, 0.0, STONE)
		_slab(-50, -15.5, minf(s * (TH - 0.05), s * 3.9), maxf(s * (TH - 0.05), s * 3.9), 0.0, 0.12, STONE.lightened(0.08))
		_slab(16.0, 50, minf(s * (TH - 0.05), s * 3.9), maxf(s * (TH - 0.05), s * 3.9), 0.0, 0.12, STONE.lightened(0.08))
		var y := -0.5
		while y > BED_LO:
			if y > BED_UP:
				_slab(-50, -13.2, s * TH - 0.012, s * TH + 0.012, y, y + 0.04, STONE.darkened(0.35))
			_slab(10.2, 50, s * TH - 0.012, s * TH + 0.012, y, y + 0.04, STONE.darkened(0.35))
			y -= 0.55
		# Sulkukammion lautavuoraus (pystylaudat, vaakapalkit) portin taskuineen ylävirran puolella.
		_slab(-13.2, 10.2, minf(s * CH, s * 3.4), maxf(s * CH, s * 3.4), BED_LO - 0.5, 0.0, WOOD_OLD)
		var px := -13.0
		while px < 10.2:
			_slab(px, px + 0.03, s * CH - 0.012, s * CH + 0.012, BED_LO, -0.02, WOOD_OLD.darkened(0.4))
			px += 0.42
		for wy: float in [-0.35, -2.0, -3.6]:
			_slab(-8.6, 8.7, s * CH - 0.07, s * CH + 0.07, wy - 0.09, wy + 0.09, WOOD_OLD.darkened(0.2))
		_slab(-13.2, 10.2, minf(s * (CH - 0.04), s * 2.15), maxf(s * (CH - 0.04), s * 2.15), 0.0, 0.09, WOOD_NEW.darkened(0.25))  # reunapalkki
	# Pohjat: yläosan pohja ja kynnys yläportin alla, kammio ja alaosa syvemmällä.
	_slab(-50, -8.55, -TH, TH, BED_UP - 0.5, BED_UP, Color(0.32, 0.29, 0.24))
	_slab(-9.4, -8.55, -CH, CH, BED_LO, BED_UP, WOOD_OLD.darkened(0.25))  # kynnyksen otsa
	_slab(-8.55, 50, -TH, TH, BED_LO - 0.5, BED_LO, Color(0.28, 0.26, 0.22))
	# Vedet: ylävesi, kammio (pinta liikkuu) ja alavesi.
	var wmat := B.shader_mat("res://shaders/water.gdshader")
	_slab(-50, -9.0, -TH, TH, Y_UP - 0.06, Y_UP, Color(0.14, 0.17, 0.18)).material_override = wmat
	_slab(9.0, 50, -TH, TH, Y_LO - 0.06, Y_LO, Color(0.14, 0.17, 0.18)).material_override = wmat
	_water = _bx(_stage, Vector3(18.0, 0.06, CH * 2.0), Vector3(0, _level - 0.03, 0), Color(0.14, 0.17, 0.18))
	_water.material_override = wmat
	# Valkoinen säleaita pohjoisreunalla (kuvissa molemmilla; etelästä jätetty pois kameran takia).
	_fence(-13.0, 10.0, -2.2)
	_fence(-13.0, -4.0, 9.0)
	_fence(4.0, 15.8, 9.0)
	# Kyltti, pollarit, penkki ja taustan puut, Lussitupa ja Linnansilta ylävirrassa.
	for pp: Vector3 in [Vector3(-11.0, 0, 9.0 - 0.1), Vector3(-11.0 + 3.2, 0, 9.0 - 0.1)]:
		_bx(_stage, Vector3(0.1, 2.3, 0.1), pp + Vector3(0, 1.15, 0), WOOD_NEW.darkened(0.3))
	var plate := B.sign_plate(_stage, "TERVAKANAVA  ·  ÄMMÄKOSKEN SULKU", Color(0.36, 0.22, 0.12), Color(0.96, 0.92, 0.82), 0.3,
			44, Color(0.96, 0.92, 0.82), "funkis", {"laji": Kyltit.PUU})
	Kyltit.skaalaa(plate, 0.55 / float(plate.get_meta("height")))
	plate.position = Vector3(-9.4, 1.95, 8.86)
	plate.rotation.y = PI
	for bx: float in [-6.0, 0.0, 6.0]:
		for s2: float in [-1.0, 1.0]:
			B.mesh(_stage, B.cyl(0.11, 0.13, 0.5, 10), Vector3(bx, 0.25, s2 * 2.45), TAR.lightened(0.08))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1846
	for k in 26:
		var tx := rng.randf_range(-62.0, 62.0)
		var tz := rng.randf_range(11.0, 40.0) * (1.0 if k % 3 == 0 else -1.0)
		if tz < 0.0:
			tz -= 2.0
		_birch(Vector3(tx, 0, tz), rng.randf_range(6.0, 10.0), rng)
	# Lussitupa (sulunvartijan tupa: vaaleanharmaa puutalo graniittisokkelilla, satulakatto) pohjoisrannalla.
	var tupa := Node3D.new()
	tupa.position = Vector3(-24.0, 0, -15.0)
	tupa.rotation.y = 0.25
	_stage.add_child(tupa)
	_bx(tupa, Vector3(9.2, 0.5, 6.2), Vector3(0, 0.25, 0), STONE)
	_bx(tupa, Vector3(9.0, 2.6, 6.0), Vector3(0, 1.8, 0), Color(0.78, 0.78, 0.74))
	for sx: float in [-1.0, 1.0]:
		_bx(tupa, Vector3(9.6, 0.14, 3.9), Vector3(0, 4.05, sx * 1.6), Color(0.25, 0.24, 0.23), Vector3(sx * 32.0, 0, 0))
	for gx2: float in [-4.5, 4.5]:  # päätykolmiot
		for k in 6:
			_bx(tupa, Vector3(0.02, 0.33, 6.0 - k * 1.0), Vector3(gx2, 3.26 + k * 0.33, 0), Color(0.78, 0.78, 0.74))
	for wx: float in [-2.8, 0.0, 2.8]:
		_bx(tupa, Vector3(0.9, 1.1, 0.06), Vector3(wx, 1.9, 3.02), Color(0.16, 0.2, 0.26))
		_bx(tupa, Vector3(1.06, 0.08, 0.08), Vector3(wx, 2.5, 3.03), WHITE)
		_bx(tupa, Vector3(1.06, 0.08, 0.08), Vector3(wx, 1.3, 3.03), WHITE)
	# Linnansilta kaukana ylävirrassa: kansi, kaide ja pilarit.
	_slab(-58.5, -55.0, -50, 50, 2.6, 3.0, Color(0.55, 0.55, 0.54))
	_slab(-55.2, -55.05, -50, 50, 3.0, 3.9, Color(0.3, 0.32, 0.33))
	for pz: float in [-22.0, -6.5, 6.5, 22.0]:
		_slab(-58.0, -55.5, pz - 1.0, pz + 1.0, -1.7, 2.6, STONE.lightened(0.05))


func _fence(x0: float, x1: float, z: float) -> void:
	var n := int((x1 - x0) / 1.9)
	for k in n + 1:
		_bx(_stage, Vector3(0.11, 1.08, 0.11), Vector3(x0 + (x1 - x0) * k / n, 0.54, z), WHITE)
	_bx(_stage, Vector3(x1 - x0 + 0.1, 0.07, 0.14), Vector3((x0 + x1) / 2.0, 1.1, z), WHITE)
	for ry: float in [0.22, 0.86]:
		_bx(_stage, Vector3(x1 - x0, 0.07, 0.05), Vector3((x0 + x1) / 2.0, ry, z), WHITE)
	var x := x0 + 0.12
	while x < x1:
		_bx(_stage, Vector3(0.055, 0.78, 0.03), Vector3(x, 0.56, z + 0.03), WHITE)
		x += 0.17


func _birch(p: Vector3, hgt: float, rng: RandomNumberGenerator) -> void:
	B.mesh(_stage, B.cyl(0.07, 0.14, hgt, 7), p + Vector3(0, hgt / 2.0, 0), Color(0.9, 0.9, 0.86))
	for k in 5:
		var r := rng.randf_range(1.1, 1.9)
		var lm := B.mesh(_stage, B.sphere(r, 8), p + Vector3(rng.randf_range(-1.0, 1.0), hgt * rng.randf_range(0.6, 1.0), rng.randf_range(-1.0, 1.0)),
			Color(0.3, 0.55, 0.2).lerp(Color(0.42, 0.62, 0.25), rng.randf()))
		lm.scale.y = 0.8


## Portit: sarana (pivot) etelän puolella, lehti -Z:aan (kiinni) ja kääntöpuomi +Z:aan. Auki = kierto +90° (lehti
## ylävirtaan seinää vasten, puomi alavirtaan reunan suuntaisesti). Lehden päällä luukun hammastanko ja vipu.
func _build_gates() -> void:
	for g in 2:
		var pv := Node3D.new()
		pv.position = Vector3(GX[g], 0, HINGE_Z)
		_stage.add_child(pv)
		_pivot.append(pv)
		var bottom := (BED_UP if g == 0 else BED_LO) + 0.03
		var top := 0.72
		_bx(pv, Vector3(0.22, top - bottom, LEAF), Vector3(0, (top + bottom) / 2.0, -LEAF / 2.0), TAR)
		var yy := bottom + 0.35
		while yy < top - 0.1:  # vaakajuoksut ja vinotuki
			_bx(pv, Vector3(0.3, 0.14, LEAF), Vector3(0, yy, -LEAF / 2.0), TAR.lightened(0.05))
			yy += 0.85
		_bx(pv, Vector3(0.3, top - bottom, 0.2), Vector3(0, (top + bottom) / 2.0, -0.02), TAR.lightened(0.04))  # kantapylväs
		# Kääntöpuomi: uusi punaruskea hirsi lehden päällä ja saranan yli maalle.
		_bx(pv, Vector3(0.3, 0.3, LEAF + BEAM), Vector3(0, top + 0.15, (BEAM - LEAF) / 2.0), WOOD_NEW)
		_bx(pv, Vector3(0.34, 0.34, 0.5), Vector3(0, top + 0.15, BEAM - 0.2), WOOD_NEW.darkened(0.2))
		# Luukun koneisto 0,62 m saranasta: valurautarunko, hammastanko (nousee) ja vipu maalle päin.
		var gz := -0.62
		_bx(pv, Vector3(0.42, 0.2, 0.36), Vector3(0, top + 0.4, gz), Color(0.6, 0.62, 0.62))
		for bz: float in [-0.1, 0.1]:
			B.mesh(pv, B.cyl(0.04, 0.04, 0.05, 6), Vector3(0.22, top + 0.4, gz + bz), Color(0.3, 0.3, 0.3), Vector3(0, 0, 90))
		var rack := Node3D.new()
		rack.position = Vector3(0.0, top + 0.5, gz - 0.08)
		pv.add_child(rack)
		_bx(rack, Vector3(0.07, 1.5, 0.05), Vector3(0, 0.0, 0), Color(0.2, 0.19, 0.18))
		for k in 9:
			_bx(rack, Vector3(0.05, 0.035, 0.04), Vector3(0, -0.6 + k * 0.15, 0.04), Color(0.2, 0.19, 0.18))
		_rack.append(rack)
		var lever := Node3D.new()
		lever.position = Vector3(0, top + 0.4, gz + 0.1)
		pv.add_child(lever)
		B.tube(lever, Vector3.ZERO, Vector3(0, 0.0, 1.15), 0.028, Color(0.45, 0.46, 0.47))
		B.mesh(lever, B.sphere(0.045, 8), Vector3(0, 0, 1.15), Color(0.45, 0.46, 0.47))
		_lever.append(lever)
		# Kuohu luukusta portin alavirran puolelle.
		var jet := CPUParticles3D.new()
		jet.emitting = false
		jet.amount = 40
		jet.lifetime = 0.9
		jet.direction = Vector3(1, 0.25, 0)
		jet.spread = 28.0
		jet.initial_velocity_min = 1.6
		jet.initial_velocity_max = 3.2
		jet.gravity = Vector3(0, -3.0, 0)
		jet.scale_amount_min = 0.12
		jet.scale_amount_max = 0.3
		var qm := SphereMesh.new()
		qm.radius = 0.5
		qm.height = 1.0
		qm.radial_segments = 6
		qm.rings = 3
		qm.material = B.unshaded(Color(0.95, 0.97, 1.0, 0.85))
		jet.mesh = qm
		_stage.add_child(jet)
		_jet.append(jet)


## Tervavene: pitkä, kapea ja musta, keula ja perä kohoavat. Paikallinen +X = keula. dir = kulkusuunta lavastuksessa.
func _build_boat(dir: float, x: float, z: float) -> Dictionary:
	var n := Node3D.new()
	_stage.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	var segs := 16
	for i in segs + 1:
		var u := float(i) / segs
		var w := 0.6 * pow(sin(PI * u), 0.6)
		var e := absf(2.0 * u - 1.0)
		var yk := -0.22 + 0.62 * pow(e, 3.0)
		var yg := 0.3 + 0.5 * pow(e, 2.5)
		var bx := (u - 0.5) * BOAT_LEN
		rings.append([Vector3(bx, yg, -w), Vector3(bx, lerpf(yk, yg, 0.45), -w * 0.72), Vector3(bx, yk, 0), Vector3(bx, lerpf(yk, yg, 0.45), w * 0.72),
			Vector3(bx, yg, w)])
	for i in segs:
		for j in 4:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i + 1][j]
			var c: Vector3 = rings[i + 1][j + 1]
			var d: Vector3 = rings[i][j + 1]
			for v: Vector3 in [a, b, c, a, c, d]:
				st.add_vertex(v)
	st.generate_normals()
	var hull := MeshInstance3D.new()
	hull.mesh = st.commit()
	var hm := _m(TAR, 0.6)
	hm.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = hm
	n.add_child(hull)
	_bx(n, Vector3(7.6, 0.03, 0.62), Vector3(0, -0.06, 0), WOOD_OLD.darkened(0.2))  # pohjalaudat
	var crew: Array = []
	var oars: Array = []
	# Lasti: alavirtaan tervatynnyrit poikittain kahdessa kerroksessa, ylävirtaan suola- ja jauhosäkit.
	if dir > 0.0:
		for layer_i in 2:
			for k in 8 - layer_i:
				var by := 0.2 + layer_i * 0.44
				var bxp := -2.7 + k * 0.56 + layer_i * 0.28
				B.mesh(n, B.cyl(0.21, 0.21, 0.74, 12), Vector3(bxp, by, 0), Color(0.42, 0.36, 0.28), Vector3(90, 0, 0))
				B.mesh(n, B.cyl(0.255, 0.255, 0.42, 12), Vector3(bxp, by, 0), Color(0.45, 0.39, 0.3), Vector3(90, 0, 0))
				for hz: float in [-0.3, -0.12, 0.12, 0.3]:
					B.mesh(n, B.cyl(0.262 if absf(hz) < 0.2 else 0.226, 0.262 if absf(hz) < 0.2 else 0.226, 0.03, 12), Vector3(bxp, by, hz), Color(0.16, 0.14, 0.12), Vector3(90, 0, 0))
	else:
		# Säkit umpinaisina paloina kahdessa kerroksessa: juuttia (suola) ja valkoista kangasta (jauho), suu sidottuna.
		for k in 10:
			var ylempi := k >= 7
			var kx := -3.1 + k * 0.7 if not ylempi else -2.4 + (k - 7) * 1.4  # päät -3,5…1,5: irti soutajan polvista
			var sp := Vector3(kx, 0.62 if ylempi else 0.3, 0.06 * (1.0 if k % 2 == 0 else -1.0))
			var col := Color(0.66, 0.55, 0.36) if k % 3 != 0 else Color(0.88, 0.86, 0.8)
			var sk := B.mesh(n, B.sphere(0.5, 10), sp, col)
			sk.scale = Vector3(0.78, 0.52, 0.62)
			B.mesh(n, B.cyl(0.05, 0.09, 0.14, 8), sp + Vector3(0.4, 0.06, 0), col.darkened(0.12), Vector3(0, 0, -70))
			_bx(n, Vector3(0.5, 0.012, 0.02), sp + Vector3(0, 0.262, 0), col.darkened(0.3))
	# Soutajat keulaosassa selkä menosuuntaan ja perämies perässä; tuhdot istuimina.
	var paidat := [Color(0.84, 0.82, 0.74), Color(0.62, 0.66, 0.7), Color(0.78, 0.7, 0.58)]
	for k in 2:
		var sx := 2.35 + k * 1.05
		var u2 := sx / BOAT_LEN + 0.5
		var w2 := 0.6 * pow(sin(PI * u2), 0.6)
		var yg2 := 0.3 + 0.5 * pow(absf(2.0 * u2 - 1.0), 2.5)
		_bx(n, Vector3(0.24, 0.035, w2 * 2.0), Vector3(sx, 0.16, 0), WOOD_OLD)
		var r := Looks.make(n, {"shirt": paidat[k], "pants": Color(0.22, 0.2, 0.18), "hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.25, 0.15),
			"height": 1.74, "belly": 0.15, "muscle": 0.4})
		Looks.add_felt_hat(r, Color(0.2, 0.18, 0.16) if k == 0 else Color(0.36, 0.3, 0.22))
		r.play("Sitting_Idle", 0.0)
		Pose.seat(r, Vector3(-1, 0, 0), Vector3(sx, 0.18, 0))
		Pose.feet_to_floor(r, -0.045, Vector3(-1, 0, 0))
		crew.append(r)
		for s: float in [-1.0, 1.0]:
			var op := Node3D.new()
			op.position = Vector3(sx - 0.42, yg2 + 0.04, s * w2)
			n.add_child(op)
			B.tube(op, Vector3(0, 0.05, -s * 0.48), Vector3(0, -0.42, s * 1.75), 0.024, WOOD_NEW.lightened(0.15))
			_bx(op, Vector3(0.14, 0.02, 0.5), Vector3(0, -0.47, s * 1.95), WOOD_NEW.lightened(0.15), Vector3(-s * 15.0, 0, 0))
			oars.append({"p": op, "s": s, "r": r})
	_bx(n, Vector3(0.24, 0.035, 0.6), Vector3(-4.25, 0.3, 0), WOOD_OLD)
	var pm := Looks.make(n, {"shirt": paidat[2], "pants": Color(0.2, 0.2, 0.22), "hair": "Hair_SimpleParted", "iakas": true, "hair_color": Color(0.6, 0.58, 0.55),
		"height": 1.7, "belly": 0.4})
	Looks.add_felt_hat(pm, Color(0.14, 0.13, 0.13))
	pm.play("Sitting_Idle", 0.0)
	Pose.seat(pm, Vector3(1, 0, 0), Vector3(-4.25, 0.32, 0))
	Pose.feet_to_floor(pm, 0.05, Vector3(1, 0, 0))
	crew.append(pm)
	# Perämela perän yli.
	var mela_a := Vector3(-4.35, 0.78, 0.34)
	var mela_b := Vector3(-6.55, -0.32, 0.42)
	B.tube(n, mela_a, mela_b, 0.026, WOOD_NEW.lightened(0.1))
	_bx(n, Vector3(0.7, 0.02, 0.16), mela_b + Vector3(0.1, 0.03, 0), WOOD_NEW.lightened(0.1), Vector3(0, 0, 26.0))
	var inv := pm.transform.affine_inverse()
	pm.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * mela_a, inv * (pm.position + Vector3(0, 0.3, 0.7)))
	n.position = Vector3(x, 0, z)
	if dir < 0.0:
		n.rotation.y = PI
	return {"node": n, "dir": dir, "x": x, "z": z, "tila": "tulee" if dir > 0.0 else "laiturissa", "oars": oars, "crew": crew, "sisalla": false,
		"row_t": 0.0, "v": 0.0}


func _build_people() -> void:
	_me = Looks.make(_stage, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_me.position = Vector3(6.0, 0, Z_RUN)
	_me.rotation.y = PI / 2.0
	_me.play("Idle", 0.0)
	_vahti = Looks.make(_stage, VAHTI)
	Looks.add_felt_hat(_vahti, Color(0.16, 0.15, 0.14))
	_vahti.position = Vector3(5.0, 0, VAHTI_Z)
	_vahti.rotation.y = PI  # kasvot etelään (+Z), pelaajaan päin
	_vahti.play("Idle", 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var vari := [Color(0.9, 0.3, 0.3), Color(0.3, 0.5, 0.8), Color(0.95, 0.9, 0.5), Color(0.5, 0.75, 0.55), Color(0.92, 0.92, 0.9), Color(0.6, 0.4, 0.7)]
	for k in 7:  # näytöksen katsojat pohjoisen aidan takana
		var look := {"shirt": vari[rng.randi() % vari.size()], "pants": [Color(0.2, 0.25, 0.45), Color(0.75, 0.72, 0.6), Color(0.3, 0.3, 0.32)][rng.randi() % 3],
			"hair": ["Hair_SimpleParted", "Hair_Long", "Hair_Buzzed", "Hair_Buns"][rng.randi() % 4],
			"hair_color": [Color(0.3, 0.2, 0.1), Color(0.75, 0.75, 0.72), Color(0.85, 0.75, 0.45), Color(0.15, 0.12, 0.1)][rng.randi() % 4],
			"height": rng.randf_range(1.2, 1.84), "belly": rng.randf_range(0.0, 0.6)}
		if rng.randf() < 0.5:
			look["model"] = "female"
		var c := Looks.make(_stage, look)
		c.position = Vector3(-7.5 + k * 1.55 + rng.randf_range(-0.3, 0.3), 0, -3.1 - rng.randf_range(0.0, 0.7))
		c.rotation.y = PI + rng.randf_range(-0.3, 0.3)
		c.play("Idle_Talking" if k % 3 == 0 else "Idle", 0.0)
		c.anim.advance(rng.randf_range(0.0, 2.0))
		_katsojat.append(c)


# --- Kulku --------------------------------------------------------------------------------------------------------

func _say(t: String, secs := 4.5) -> void:
	_bubble = t
	_bubble_t = secs
	if is_instance_valid(_vahti):
		_vahti.play("Idle_Talking", 0.2)


func _note(t: String, secs := 3.0) -> void:
	_viesti = t
	_viesti_t = secs


func _side_level(g: int) -> float:
	return Y_UP if g == 0 else Y_LO


## Portti, jonka luona hahmo on (-1 = ei kummankaan).
func near_gate() -> int:
	if _mode != "vapaa":
		return -1
	for g in 2:
		if absf(_me.position.x - GX[g]) < 6.0:
			return g
	return -1


func _update_keys() -> void:
	if not _hud_c.visible:
		_keys.set_text("")
		return
	if _lopussa:
		_keys.set_text("%s jatka" % Settings.cap("interact"))
		return
	var g := near_gate()
	var osat: Array[String] = ["%s juokse" % Settings.pair("left", "right")]
	if g >= 0:
		var nimi := "ylä" if g == 0 else "ala"
		osat.append("%s %s %sportti" % [Settings.cap("interact"), "sulje" if _gate[g] > 0.5 else "avaa", nimi])
		osat.append("%s %s %sluukku" % [Settings.cap("jump"), "sulje" if _sl[g] > 0.5 else "avaa", nimi])
	osat.append("%s poistu" % Settings.cap("mount"))
	_keys.set_text("   ".join(osat))


func _process(delta: float) -> void:
	_bubble_t -= delta
	_viesti_t -= delta
	_shake = maxf(0.0, _shake - delta)
	if _bubble_t <= 0.0 and is_instance_valid(_vahti) and _vahti.current() == "Idle_Talking":
		_vahti.play("Idle", 0.3)
	if _done:
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	if bot:
		delta = 1.0 / 60.0
		_tick_bot()
	elif not _lopussa:
		_move = _ext_move if absf(_ext_move) > 0.01 else Input.get_axis("left", "right")
		for a in ["interact", "jump"]:
			if Input.is_action_just_pressed(a):
				press(a)
	elif Input.is_action_just_pressed("interact"):
		press("interact")
	_busy = maxf(0.0, _busy - delta)
	if not _lopussa:
		_t += delta
		_tick_player(delta)
		_tick_lock(delta)
		_tick_boats(delta)
		_tick_hint(delta)
		if _t > MAX_S:
			_finish_show()
	_apply()
	_place_cam(delta)
	_update_keys()
	_hud_c.queue_redraw()


## Näppäin (pelaaja, botti ja testi): interact = portin puomi, jump = luukun vipu.
func press(action: String) -> void:
	if _done:
		return
	if _lopussa:
		if action == "interact" and _busy <= 0.0:
			_end(false)
		return
	var g := near_gate()
	if g < 0 or _busy > 0.0:
		return
	if action == "interact":
		_try_gate(g)
	elif action == "jump":
		_try_sluice(g)


func set_move(d: float) -> void:
	_ext_move = d


func _mistake(t: String) -> void:
	_virheet += 1
	_shake = 0.35
	_busy = 0.9
	Sfx.palaute("virhe")
	_say(t, 6.0)


func _boat_in_gate(g: int) -> bool:
	for b: Dictionary in _boats:
		if absf(float(b.x) - GX[g]) < BOAT_HALF + 0.9 and absf(float(b.z)) < 1.0:
			return true
	return false


func _try_gate(g: int) -> void:
	if _boat_in_gate(g):
		_note("Vene on portin kohdalla: odota, että se on ohi.")
		_busy = 0.4
		return
	if absf(_level - _side_level(g)) > 0.12:
		_mistake("Portti ei hievahdakaan: vesi painaa sitä. Tasaa pinnat ensin %s." % ("yläluukusta" if g == 0 else "alaluukusta"))
		return
	var to := 0.0 if _gate[g] > 0.5 else 1.0
	_job = {"laji": "portti", "g": g, "from": _gate[g], "to": to, "t": 0.0}
	var sp := _push_pos(g, _gate[g])
	_route = [Vector3(sp.x, 0, Z_RUN), sp]
	_mode = "reitti"


func _try_sluice(g: int) -> void:
	if _gate[g] > 0.0:
		_note("Luukku on portin lehdessä: sitä käytetään portti kiinni.")
		_busy = 0.4
		return
	var to := 0.0 if _sl[g] > 0.5 else 1.0
	if to > 0.5 and _gate[1 - g] > 0.0:
		_mistake("Seis! %s on auki: vesi syöksyisi sulun läpi ja veisi veneen. Sulje portti ensin." % ("Alaportti" if g == 0 else "Yläportti"))
		return
	_job = {"laji": "luukku", "g": g, "from": _sl[g], "to": to, "t": 0.0}
	var sp := Vector3(GX[g] + 0.72, 0, HINGE_Z + 0.85)
	_route = [Vector3(sp.x, 0, Z_RUN), sp]
	_mode = "reitti"


## Työntöpaikka puomin päässä portin asennolla a (0 kiinni, 1 auki): puomin takana avaussuuntaan nähden.
func _push_pos(g: int, a: float) -> Vector3:
	var ang := a * PI / 2.0
	var end := Vector3(GX[g] + sin(ang) * BEAM_R, 0, HINGE_Z + cos(ang) * BEAM_R)
	var tan := Vector3(cos(ang), 0, -sin(ang))
	return end - tan * 0.44


func _face(dir: Vector3) -> void:
	if dir.length() > 0.001:
		_me.rotation.y = atan2(-dir.x, -dir.z)


func _tick_player(delta: float) -> void:
	match _mode:
		"vapaa":
			var d := clampf(_move, -1.0, 1.0)
			if absf(d) > 0.1 and _busy <= 0.0:
				_me.position.x = clampf(_me.position.x + d * RUN * delta, -14.5, 15.0)
				_me.position.z = Z_RUN
				_face(Vector3(d, 0, 0))
				if _me.current() != "Jog_Fwd":
					_me.play("Jog_Fwd", 0.12, 1.15)
			elif _me.current() != "Idle":
				_me.play("Idle", 0.15)
		"reitti", "paluu":
			if _route.is_empty():
				if _mode == "paluu":
					_mode = "vapaa"
				else:
					_mode = "tyo"
					_me.play("Walk" if _job.laji == "portti" else "Idle", 0.15, (1.0 if float(_job.to) > float(_job.from) else -1.0) * 0.9)
					Sfx.play("door" if _job.laji == "portti" else "rattle", -8.0, 0.6)
				return
			var to: Vector3 = _route[0]
			var step := RUN * delta
			var dv := to - _me.position
			if dv.length() <= step:
				_me.position = to
				_route.remove_at(0)
			else:
				_me.position += dv.normalized() * step
				_face(dv)
				if _me.current() != "Jog_Fwd":
					_me.play("Jog_Fwd", 0.12, 1.15)
		"tyo":
			var g: int = _job.g
			var dur := GATE_T if _job.laji == "portti" else SLUICE_T
			_job.t = minf(1.0, float(_job.t) + delta / dur)
			var k := smoothstep(0.0, 1.0, float(_job.t))
			var v := lerpf(float(_job.from), float(_job.to), k)
			var inv := _me.transform.affine_inverse()
			if _job.laji == "portti":
				_gate[g] = v
				var ang := v * PI / 2.0
				var tan := Vector3(cos(ang), 0, -sin(ang))
				var rad := Vector3(sin(ang), 0, cos(ang))
				_me.position = _push_pos(g, v)
				_face(tan)
				var hinge := Vector3(GX[g], 0, HINGE_Z)
				for s: float in [-1.0, 1.0]:
					# Kädet puomin kyljessä hahmon puolella (vasen ja oikea vierekkäin puomin pituussuunnassa).
					var veto := float(_job.to) < float(_job.from)
					var hp := hinge + rad * (BEAM_R - s * 0.2) - tan * (0.06 if veto else 0.17) + Vector3(0, 1.05 if veto else 0.9, 0)
					var lr := "_l" if s < 0.0 else "_r"
					_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * hp, Vector3(s * 0.5, 0.75, 0.05))
			else:
				_sl[g] = v
				# Kasvot kahvaan päin ja molemmat kädet vivulla peräkkäin (vasen ja oikea peilikuvina).
				var kahva: Vector3 = _stage.to_local(_lever[g].to_global(Vector3(0, 0, 1.0)))
				_face(Vector3(kahva.x - _me.position.x, 0, kahva.z - _me.position.z))
				inv = _me.transform.affine_inverse()
				for s: float in [-1.0, 1.0]:
					var hp2: Vector3 = _stage.to_local(_lever[g].to_global(Vector3(0, 0.03, 1.0 + s * 0.11)))
					var lr := "_l" if s < 0.0 else "_r"
					_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * hp2, Vector3(s * 0.5, 0.75, 0.05))
			if float(_job.t) >= 1.0:
				if _job.laji == "portti":
					_gate[g] = float(_job.to)
					Sfx.play("step_wood", -6.0, 0.7)
				else:
					_sl[g] = float(_job.to)
				_me.clear_ik()
				_route = [Vector3(_me.position.x, 0, Z_RUN)]
				_mode = "paluu"
				_hint_t = 0.0


func _tick_lock(delta: float) -> void:
	# Pinta: auki oleva portti pitää kammion sen puolen tasossa; muuten luukut täyttävät tai tyhjentävät.
	if _gate[0] > 0.0:
		_level = Y_UP
	elif _gate[1] > 0.0:
		_level = Y_LO
	else:
		var before := _level
		_level = clampf(_level + FLOW * (_sl[0] - _sl[1]) * delta, Y_LO, Y_UP)
		if absf(_level - before) > 0.0001:
			_flow_snd -= delta
			if _flow_snd <= 0.0:
				_flow_snd = 0.9
				Sfx.play("tausta_koski", -10.0, randf_range(0.85, 1.0))
	if _sl[0] > 0.6 and _sl[1] > 0.6:
		_both_t += delta
		if _both_t > 2.5:
			_both_t = -6.0
			_mistake("Molemmat luukut ovat auki: vesi valuu sulun läpi eikä pinta liiku. Sulje toinen.")
	else:
		_both_t = maxf(_both_t, 0.0) if _both_t > 0.0 else minf(_both_t + delta, 0.0)
		if _sl[0] <= 0.6 or _sl[1] <= 0.6:
			_both_t = minf(_both_t, 0.0)


## Veneen tavoite (mitä sulun pitää tehdä seuraavaksi): [laji, portti, teksti] tai tyhjä, kun odotetaan.
func want() -> Array:
	if _bi >= _boats.size():
		return []
	var b: Dictionary = _boats[_bi]
	var gin := 0 if float(b.dir) > 0.0 else 1
	var gout := 1 - gin
	var nimet := ["ylä", "ala"]
	if not b.sisalla:
		if b.tila == "sisaan":
			return []
		if _gate[gin] >= 1.0:
			return []
		if _gate[gout] > 0.0:
			return ["portti", gout, "Sulje %sportti puomista." % nimet[gout]]
		if _sl[gout] > 0.0:
			return ["luukku", gout, "Sulje %sluukku vivusta." % nimet[gout]]
		if absf(_level - _side_level(gin)) > 0.12:
			if _sl[gin] < 1.0:
				return ["luukku", gin, "Avaa %sluukku: %s." % [nimet[gin], "kammio täyttyy yläveden tasoon" if gin == 0 else "kammio laskee alaveden tasoon"]]
			return []
		return ["portti", gin, "Pinnat ovat tasan: avaa %sportti veneelle." % nimet[gin]]
	if b.tila == "ulos":
		return []
	if _gate[gout] >= 1.0:
		return []
	if _gate[gin] > 0.0:
		return ["portti", gin, "Vene on kammiossa: sulje %sportti sen takaa." % nimet[gin]]
	if _sl[gin] > 0.0:
		return ["luukku", gin, "Sulje %sluukku, ettei vesi valu läpi." % nimet[gin]]
	if absf(_level - _side_level(gout)) > 0.12:
		if _sl[gout] < 1.0:
			return ["luukku", gout, "Avaa %sluukku: %s." % [nimet[gout], "vesi laskee" if gout == 1 else "vesi nousee"]]
		return []
	return ["portti", gout, "Pinnat ovat tasan: avaa %sportti ja päästä vene." % nimet[gout]]


func _tick_hint(delta: float) -> void:
	var w := want()
	var key := "" if w.is_empty() else "%s%d" % [w[0], w[1]]
	if key != _last_want:
		_last_want = key
		_hint_t = 0.0
	if key == "" or _mode != "vapaa":
		return
	_hint_t += delta
	if _hint_t > 7.0 and _bubble_t <= 0.0:
		_hint_t = -6.0
		_say(String(w[2]), 5.5)


func _tick_boats(delta: float) -> void:
	for i in _boats.size():
		var b: Dictionary = _boats[i]
		var dir: float = b.dir
		var gin := 0 if dir > 0.0 else 1
		var gout := 1 - gin
		var target: float = b.x
		var vmax := V_ROW
		var tz := 0.0
		match String(b.tila):
			"laiturissa":
				tz = -1.3
				# Toinen vene lähtee, kun ensimmäinen on ohittanut sen alakanavassa.
				if _bi == i:
					b.tila = "tulee"
					_say("Paluukuorma Oulusta: suolaa ja jauhoja. Sama toisin päin: vene sisään, alaportti kiinni ja vesi ylös.", 8.0)
			"tulee":
				target = GX[gin] - dir * (BOAT_HALF + 1.6)
				if absf(float(b.x) - target) < 0.05:
					b.tila = "odottaa"
			"odottaa":
				target = GX[gin] - dir * (BOAT_HALF + 1.6)
				if _gate[gin] >= 1.0 and absf(_level - _side_level(gin)) < 0.12:
					b.tila = "sisaan"
			"sisaan":
				target = 0.0
				vmax = V_LOCK
				if dir * (float(b.x) - GX[gin]) > BOAT_HALF + 0.9:
					b.sisalla = true
				if absf(float(b.x)) < 0.05:
					b.tila = "kammiossa"
			"kammiossa":
				target = 0.0
				b.sisalla = true
				if _gate[gout] >= 1.0 and absf(_level - _side_level(gout)) < 0.12:
					b.tila = "ulos"
					Sfx.palaute("onnistuminen")
			"ulos":
				target = dir * 44.0
				vmax = V_LOCK if absf(float(b.x)) < 9.0 + BOAT_HALF + 1.0 else V_ROW
				tz = 1.3 if dir > 0.0 and float(b.x) > 12.0 else 0.0
				if _bi == i and dir * (float(b.x) - GX[gout]) > BOAT_HALF + (9.0 if i == 0 else 4.0):
					_bi += 1
					if _bi >= _boats.size():
						_finish_show()
		var dx := target - float(b.x)
		var want_v := signf(dx) * minf(vmax, absf(dx) * 1.2 + 0.05) if absf(dx) > 0.02 else 0.0
		b.v = move_toward(float(b.v), want_v, 2.2 * delta)
		b.x = float(b.x) + float(b.v) * delta
		if absf(dx) <= 0.02:
			b.x = target
			b.v = 0.0
		b.z = move_toward(float(b.z), tz, 0.7 * delta)
		b.row_t = float(b.row_t) + delta


func _finish_show() -> void:
	if _lopussa:
		return
	_lopussa = true
	_busy = 1.2
	_mode = "vapaa"
	_me.clear_ik()
	_me.play("Idle", 0.2)
	Riemu.juhli(self, _katsojat, {"Kiitettävä": 3, "Hyvä": 2}.get(_grade(), 1), 4.0)
	Sfx.palaute("voitto" if _grade() == "Kiitettävä" else "onnistuminen")
	_say("Siinä meni molemmat. Kiitos avusta, tässä vähän vaivanpalkkaa." if _bi >= _boats.size() else "Aika loppui kesken: hoidan loput itse. Kiitos kuitenkin.", 8.0)


func _grade() -> String:
	if _bi < _boats.size():
		return "Välttävä"
	if _t <= KIITETTAVA_S and _virheet <= 1:
		return "Kiitettävä"
	if _t <= HYVA_S and _virheet <= 3:
		return "Hyvä"
	return "Välttävä"


func result() -> Dictionary:
	var gr := _grade()
	return {"quit": false, "aika": _t, "virheet": _virheet, "veneet": mini(_bi, _boats.size()), "arvosana": gr, "palkka": int(PALKKA[gr]), "valmis": _lopussa}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	if q:
		r.palkka = 0
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


## Botti: tekee sulun seuraavan vaiheen (want) juoksemalla oikean portin luo.
func _tick_bot() -> void:
	if _lopussa:
		if _busy <= 0.0:
			_end(false)
		return
	_move = 0.0
	if _mode != "vapaa" or _busy > 0.0:
		return
	var w := want()
	if w.is_empty():
		return
	var g: int = w[1]
	var dx := GX[g] - _me.position.x
	if absf(dx) > 3.0:
		_move = signf(dx)
		return
	press("interact" if w[0] == "portti" else "jump")


# --- Näkymä -------------------------------------------------------------------------------------------------------

func _water_y(x: float) -> float:
	if x < GX[0]:
		return Y_UP
	if x > GX[1]:
		return Y_LO
	return _level


func _apply() -> void:
	_water.position.y = _level - 0.03
	for g in 2:
		_pivot[g].rotation.y = _gate[g] * PI / 2.0
		_rack[g].position.y = 0.72 + 0.5 + _sl[g] * 0.55
		var pump := 0.0
		if _mode == "tyo" and _job.get("laji", "") == "luukku" and int(_job.g) == g:
			pump = sin(float(_job.t) * TAU * 3.0) * 0.22
		_lever[g].rotation.x = -0.1 + pump  # vipu maalle päin, kahva vyötärön ja rinnan välillä (1,0–1,5 m)
		var down := _level if g == 0 else Y_LO
		var up := Y_UP if g == 0 else _level
		_jet[g].emitting = _sl[g] > 0.05 and up - down > 0.06 and _gate[g] <= 0.0
		_jet[g].position = Vector3(GX[g] + 0.3, down + 0.15, HINGE_Z - 0.7)
	for b: Dictionary in _boats:
		var n: Node3D = b.node
		var x: float = b.x
		# Portin kohdalla veneen keskikohta voi olla eri puolella kuin keula: korkeus veneen keskeltä.
		n.position = Vector3(x, _water_y(x), float(b.z))
		var lined := x > -13.2 - BOAT_HALF - 1.5 and x < 10.2 + BOAT_HALF + 1.5
		var moving := absf(float(b.v)) > 0.25
		for o: Dictionary in b.oars:
			var op: Node3D = o.p
			var s: float = o.s
			var r: Node3D = o.r
			if lined or b.tila == "laiturissa":
				op.rotation.y = lerp_angle(op.rotation.y, s * 1.42, 0.08)  # airot sisään laitaa pitkin (sulku on kapea)
				op.rotation.x = lerpf(op.rotation.x, -s * 0.22, 0.08)
				r.clear_ik_chain("arm_l" if s < 0.0 else "arm_r")
			else:
				var pull := sin(float(b.row_t) * TAU / 2.2)
				op.rotation.y = lerp_angle(op.rotation.y, s * (pull * 0.45 if moving else 0.1), 0.2)
				op.rotation.x = lerpf(op.rotation.x, s * (0.1 * maxf(cos(float(b.row_t) * TAU / 2.2), 0.0) if moving else 0.0), 0.2)
				var grip: Vector3 = op.position + (op.transform.basis * Vector3(0, 0.03, -s * 0.44))
				var inv := r.transform.affine_inverse()
				# Soutaja katsoo perään (-X): hahmon oikea käsi on veneen -Z-puolella.
				var lr := "_r" if s < 0.0 else "_l"
				r.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * grip, Vector3(0.55 if lr == "_r" else -0.55, 0.7, 0.1))
	# Sulkuvahti kulkee etelän kannella kanavan reunaa pelaajan kohdalle (ei puomien kaarille).
	if is_instance_valid(_vahti) and not _lopussa:
		var tx := clampf(_me.position.x, -3.5, 8.0)
		var dx := tx - _vahti.position.x
		if absf(dx) > 1.5 and _bubble_t <= 0.0:
			_vahti.position.x += signf(dx) * minf(absf(dx), 2.4 / 60.0)
			_vahti.rotation.y = -signf(dx) * PI / 2.0
			if _vahti.current() != "Walk":
				_vahti.play("Walk", 0.2)
		else:
			_vahti.rotation.y = PI
			if _vahti.current() == "Walk":
				_vahti.play("Idle", 0.2)


## Kamera kanavan akselin yllä alavirran puolella: seuraa pelaajaa akselia pitkin. Rajaus: portti, jonka luona ollaan,
## on ruudun keskellä ja kammio sen edessä.
func _place_cam(delta: float) -> void:
	if _cam_fix.size() == 2:
		_cam.look_at_from_position(_cam_fix[0], _cam_fix[1])
		return
	var tx := clampf(_me.position.x, -10.0, 10.0)
	_cam_x = lerpf(_cam_x, tx, clampf(delta * 2.2, 0.0, 1.0))
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.25
	_cam.look_at_from_position(Vector3(_cam_x + 14.5, 9.2, 2.2) + sh, Vector3(_cam_x - 4.0, -1.2, 1.3))


func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.84), radius := 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(1, 1, 1, 0.16)
	sb.set_border_width_all(1)
	_hud_c.draw_style_box(sb, r)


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


## Sulun leikkauskuva: ylävesi, kammio ja alavesi, portit pylväinä (auki = nostettu ja vihreä), luukut nuolina ja veneet.
func _draw_scheme(r: Rect2) -> void:
	_panel(r)
	var x0 := r.position.x + 14.0
	var w := r.size.x - 28.0
	var ytop := r.position.y + 30.0
	var hh := r.size.y - 44.0
	var sx := func(x: float) -> float: return x0 + (x + 24.0) / 48.0 * w
	var sy := func(y: float) -> float: return ytop + (0.3 - y) / 4.9 * hh
	var water := Color(0.25, 0.5, 0.75)
	var bed := Color(0.35, 0.3, 0.25)
	_hud_c.draw_rect(Rect2(sx.call(-24.0), sy.call(BED_UP), sx.call(GX[0]) - sx.call(-24.0), sy.call(-4.6) - sy.call(BED_UP)), bed)
	_hud_c.draw_rect(Rect2(sx.call(GX[0]), sy.call(BED_LO), sx.call(24.0) - sx.call(GX[0]), sy.call(-4.6) - sy.call(BED_LO)), bed)
	_hud_c.draw_rect(Rect2(sx.call(-24.0), sy.call(Y_UP), sx.call(GX[0]) - sx.call(-24.0), sy.call(BED_UP) - sy.call(Y_UP)), water)
	_hud_c.draw_rect(Rect2(sx.call(GX[0]), sy.call(_level), sx.call(GX[1]) - sx.call(GX[0]), sy.call(BED_LO) - sy.call(_level)), water.lightened(0.12))
	_hud_c.draw_rect(Rect2(sx.call(GX[1]), sy.call(Y_LO), sx.call(24.0) - sx.call(GX[1]), sy.call(BED_LO) - sy.call(Y_LO)), water)
	for g in 2:
		var gx: float = sx.call(GX[g])
		var gb: float = sy.call(BED_UP if g == 0 else BED_LO)
		var gt: float = sy.call(0.3)
		var open: float = _gate[g]
		var col := Color(0.2, 0.16, 0.12).lerp(Color(0.3, 0.75, 0.35), open)
		_hud_c.draw_rect(Rect2(gx - 3.0, gt - open * 14.0, 6.0, (gb - gt) * (1.0 - open * 0.8)), col)
		if _sl[g] > 0.05:
			var ay: float = gb - 7.0
			_hud_c.draw_line(Vector2(gx - 9, ay), Vector2(gx + 12, ay), Color(1, 1, 1), 2.0)
			_hud_c.draw_colored_polygon(PackedVector2Array([Vector2(gx + 12, ay - 5), Vector2(gx + 12, ay + 5), Vector2(gx + 19, ay)]), Color(1, 1, 1))
	for b: Dictionary in _boats:
		var bx: float = sx.call(clampf(float(b.x), -18.0, 18.0))
		var by: float = sy.call(_water_y(float(b.x)))
		var bw := 11.0 / 48.0 * w
		var bc := Color(0.08, 0.07, 0.06)
		_hud_c.draw_colored_polygon(PackedVector2Array([Vector2(bx - bw / 2.0, by - 7), Vector2(bx + bw / 2.0, by - 7), Vector2(bx + bw / 2.0 - 5, by + 2),
			Vector2(bx - bw / 2.0 + 5, by + 2)]), bc)
		var d: float = b.dir
		_hud_c.draw_colored_polygon(PackedVector2Array([Vector2(bx + d * 4, by - 16), Vector2(bx + d * 4, by - 9), Vector2(bx + d * 11, by - 12.5)]), Color(1, 0.85, 0.4))
	_hud_c.draw_string(_font(), Vector2(x0, r.position.y + 20), "YLÄVESI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.85, 0.85, 0.85))
	_hud_c.draw_string(_font(), Vector2(x0, r.position.y + 20), "KAMMIO", HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(1, 0.9, 0.6))
	_hud_c.draw_string(_font(), Vector2(x0, r.position.y + 20), "ALAVESI", HORIZONTAL_ALIGNMENT_RIGHT, w, 12, Color(0.85, 0.85, 0.85))
	# Pelaajan paikka.
	var mx: float = sx.call(_me.position.x)
	_hud_c.draw_circle(Vector2(mx, sy.call(0.3) - 5.0), 4.0, Color(0.3, 0.55, 1.0))


func _draw_hud() -> void:
	var sz := _hud_c.size
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.86), 8)
	_text("TERVAKANAVA: SULKUVAHDIN APULAINEN", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	_text("Vene %d/2" % mini(_bi + 1, 2), Vector2(sz.x - 420, 32), 17, Color(1, 1, 1))
	_text("Aika %d:%02d" % [int(_t) / 60, int(_t) % 60], Vector2(sz.x - 300, 32), 17, Color(1, 1, 1))
	_text("Virheet %d" % _virheet, Vector2(sz.x - 160, 32), 17, Color(1, 0.6, 0.5) if _virheet > 0 else Color(1, 1, 1))
	_draw_scheme(Rect2(16, 52, 380, 124))
	if _viesti_t > 0.0 and not _lopussa:
		var vw := 640.0
		_panel(Rect2((sz.x - vw) / 2.0, sz.y - 118.0, vw, 40.0), Color(0.06, 0.07, 0.09, 0.88), 8)
		_text(_viesti, Vector2((sz.x - vw) / 2.0, sz.y - 92.0), 18, Color(1, 0.95, 0.8), vw, HORIZONTAL_ALIGNMENT_CENTER)
	if _bubble_t > 0.0 and is_instance_valid(_vahti):
		var sp := _cam.unproject_position(_vahti.global_position + Vector3(0, 2.05, 0))
		var lines := _wrap("Sulkuvahti: " + _bubble, 18, 360.0)
		var bw := 384.0
		var bh := 14.0 + lines.size() * 22.0
		var brc := Rect2(clampf(sp.x - bw / 2.0, 12.0, sz.x - bw - 12.0), clampf(sp.y - bh - 22.0, 184.0, sz.y - 260.0), bw, bh)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.96, 0.96, 0.92)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0.1, 0.1, 0.12)
		sb.set_border_width_all(2)
		_hud_c.draw_style_box(sb, brc)
		var tip := Vector2(clampf(sp.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
		_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), Vector2(clampf(sp.x, 8.0, sz.x - 8.0), maxf(sp.y - 4.0, tip.y + 6.0))]),
			Color(0.96, 0.96, 0.92))
		for i in lines.size():
			_hud_c.draw_string(_font(), Vector2(brc.position.x + 12, brc.position.y + 22 + i * 22.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.1, 0.1, 0.12))
	if _lopussa:
		var cw := 560.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y * 0.56, cw, 176.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.93))
		var res := result()
		_text("SULUTUS: %s" % String(res.arvosana).to_upper(), Vector2(cr.position.x, cr.position.y + 40), 24, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var rows: Array[String] = ["Veneitä sulutettu %d/2, aika %d:%02d, virheitä %d" % [int(res.veneet), int(_t) / 60, int(_t) % 60, _virheet],
			"Sulkuvahdin vaivanpalkka %d mk" % int(res.palkka)]
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 84 + i * 30.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi --------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"gate": _gate.duplicate(), "sl": _sl.duplicate(), "level": _level, "mode": _mode, "bi": _bi, "t": _t, "virheet": _virheet, "lopussa": _lopussa,
		"x": _me.position.x, "boats": _boats.map(func(b: Dictionary) -> Array: return [b.tila, b.x, b.sisalla])}


func me() -> Node3D:
	return _me


func cam() -> Camera3D:
	return _cam


func busy() -> bool:
	return _busy > 0.0 or _mode != "vapaa"


func set_time(t: float) -> void:
	_t = t


## Testin lähikuva: kiinteä kamera (tyhjä = pelin kamera).
func set_cam(pos := Vector3.ZERO, target := Vector3.ZERO) -> void:
	_cam_fix.clear()
	if pos != target:
		_cam_fix.append(pos)
		_cam_fix.append(target)


func vahti() -> Node3D:
	return _vahti


func boat(i: int) -> Dictionary:
	return _boats[i]


func set_hud(v: bool) -> void:
	_hud_c.visible = v


## Hahmon pituus ruudulla (px).
func me_px() -> float:
	return _cam.unproject_position(_me.global_position).distance_to(_cam.unproject_position(_me.global_position + Vector3(0, 1.8, 0)))


func gate_px(g: int) -> float:
	var a := _cam.unproject_position(Vector3(GX[g], 0.8, HINGE_Z))
	var b := _cam.unproject_position(Vector3(GX[g], 0.8, HINGE_Z - LEAF))
	return a.distance_to(b)


func screen_points() -> Dictionary:
	return {"pelaaja": _cam.unproject_position(_me.global_position + Vector3(0, 0.9, 0)), "vahti": _cam.unproject_position(_vahti.global_position + Vector3(0, 0.9, 0)),
		"ylaportti": _cam.unproject_position(Vector3(GX[0], 0.8, 0)), "alaportti": _cam.unproject_position(Vector3(GX[1], 0.8, 0))}
