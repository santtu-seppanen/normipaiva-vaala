extends Node3D
## Muikkukeittokoju Kauppatorilla (#111 idea 13): lounasruuhka kojun keittäjänä. Peli on pelimaailmassa 3D:nä: koju
## seisoo torin rannan puoleisella reunalla (kajaani.gd _build_tori kutsuu build_stall), ja peli lisätään kojun lapseksi
## (kojun kehys: +Z = asiakkaiden puoli, -Z = ranta). Pelaajan hahmo seisoo kattilan ja perkuupöydän välissä, asiakkaat
## (mummo, lyseolainen, turisti, työmies) jonottavat tiskin eteen ja kertovat toiveensa.
## Kattila: lämpö T hakeutuu liekin tasoa (0–3) vastaavaan lämpöön TEQ, sakeus = kalaa annosta kohti, annoksia jäljellä.
## Toiminnot: liekki pienemmälle ja isommalle, perkaa muikku (kolme painallusta: pää, perkeet, huuhtelu), kalat kattilaan,
## lisää lientä (2 annosta: laimentaa ja jäähdyttää) ja annostele. Annos kelpaa, jos lämpö ja sakeus osuvat toiveeseen:
## liian kuuma polttaa, liian laiha on vettä. Yli 98 asteessa keitto kiehuu yli (annoksia hukkaan).
## Palkka: PALKKA mk myydystä annoksesta ja juomaraha nopeasta palvelusta. Keksittyä: koju, Aune, hinnat ja resepti.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const OHJAIN := {"hyppy": "back"}  # peliohjain: RB lisää lientä (tatti säätää liekkiä)
const Looks := preload("res://scripts/looks.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const SHIFT := 100.0  # ruuhkan pituus (s)
const MAX_CUSTOMERS := 10
const PATIENCE := 17.0
const PRICE := 12.0  # annos ja ruisleipä (mk), kyltissä
const PALKKA := 2.0  # pelaajan osuus myydystä annoksesta (mk)
const TIP := 1.0
const POT := Vector3(-0.62, 0.0, 0.12)  # kattila (kojun kehys)
const POT_R := 0.27
const POT_Y0 := 0.6  # kattilan pohja (polttimen päällä)
const POT_H := 0.4
const SERVE := Vector3(0.5, 0.905, 0.92)  # kulho tiskillä
const COOK := Vector3(0.1, 0.0, 0.26)  # tiskin takana kattilan vieressä
const BOARD := Vector3(-0.32, 0.912, 0.86)  # leikkuulauta tiskillä keittäjän edessä
const VATI := Vector3(-0.78, 0.9, 0.84)  # vati peratuille tiskillä
const KALA := 1.4  # muikut hieman oikeaa isompia, että perkaus näkyy
const QUEUE: Array[Vector3] = [Vector3(0.55, 0, 1.72), Vector3(0.75, 0, 2.55), Vector3(0.5, 0, 3.35)]
const TEQ: Array[float] = [18.0, 66.0, 84.0, 106.0]  # liekin tasoa vastaava lämpö
const HEAT_RATE := 0.2  # 1/s: lämpö hakeutuu tavoitteeseen noin viidessä sekunnissa
const MAX_PORTIONS := 12.0
const S_LAIHA := 0.45
const S_SAKEA := 0.9
const ASIAKKAAT := {
	"mummo": {"toive": "Saisko oikein kuumaa keittoa.", "lyhyt": "kuumaa", "tmin": 82.0, "tmax": 96.0, "smin": S_LAIHA,
		"look": {"model": "female", "shirt": Color(0.55, 0.42, 0.6), "pants": Color(0.3, 0.3, 0.34), "hair": "Hair_Buns",
			"old": true, "hair_color": Color(0.8, 0.8, 0.78), "height": 1.56, "belly": 0.4}},
	"lyseolainen": {"toive": "Ei liian kuumaa, ruokkis loppuu kohta!", "lyhyt": "ei liian kuumaa", "tmin": 58.0, "tmax": 76.0, "smin": S_LAIHA,
		"look": {"shirt": Color(0.2, 0.35, 0.7), "pants": Color(0.18, 0.25, 0.45), "hair": "Hair_SimpleParted",
			"hair_color": Color(0.75, 0.65, 0.4), "height": 1.68, "belly": 0.0}},
	"turisti": {"toive": "Paljon kalaa, please! Oikein sakeaa.", "lyhyt": "sakeaa", "tmin": 64.0, "tmax": 92.0, "smin": S_SAKEA,
		"look": {"shirt": Color(0.95, 0.8, 0.25), "pants": Color(0.82, 0.76, 0.6), "hair": "Hair_Buzzed",
			"hair_color": Color(0.3, 0.2, 0.1), "height": 1.84, "belly": 0.6}},
	"tyomies": {"toive": "Tavallinen annos ja leipä.", "lyhyt": "tavallinen", "tmin": 66.0, "tmax": 92.0, "smin": S_LAIHA,
		"look": {"shirt": Color(0.9, 0.5, 0.1), "pants": Color(0.2, 0.22, 0.3), "hair": "Hair_Buzzed",
			"hair_color": Color(0.15, 0.12, 0.1), "height": 1.8, "belly": 0.35}},
}
const AUNE := {"kuka": "aune", "model": "female", "shirt": Color(0.92, 0.92, 0.9), "pants": Color(0.2, 0.3, 0.5), "hair": "Hair_Buns",
	"hair_color": Color(0.5, 0.4, 0.3), "height": 1.62, "belly": 0.55}

var bot := false
var seed_value := 0

var _rng := RandomNumberGenerator.new()
var _cam: Camera3D
var _hud_c: Control
var _keys: Control
var _me: Node3D
var _aune: Node3D
var _t_left := SHIFT
var _temp := 62.0
var _flame := 1
var _fish := 4.0  # kalaa kattilassa
var _portions := 6.0
var _perattu := 2
var _gut_step := 0
var _boil := 0.0  # s kiehunut yli
var _busy := 0.0
var _spawned := 0
var _spawn_t := 1.0
var _order: Array = []  # testi: pakotettu asiakasjärjestys
var _cust: Array = []  # {node, tyyppi, tila (tulee | jonossa | lahtee), mieli, paikka}
var _sold := 0
var _lost := 0
var _tips := 0
var _over := false
var _done := false
var _bubble := ""
var _bubble_t := 0.0
var _bubble_node: Node3D
var _aune_line := ""
var _aune_t := 0.0
var _surface: MeshInstance3D
var _surface_mat: StandardMaterial3D
var _flames: Array[MeshInstance3D] = []
var _steam: CPUParticles3D
var _ladle: Node3D
var _raw: Node3D
var _raw_parts: Array[MeshInstance3D] = []
var _clean: Array[Node3D] = []
var _bowl: Node3D
var _bot_t := 0.5
var _warn_t := 0.0


# --- Koju (pysyvä osa, rakennetaan torille) -----------------------------------------------------------------------

static func _m(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, segs := 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _ball(parent: Node3D, scale: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	mi.scale = scale
	parent.add_child(mi)
	return mi


## Muikku: hopeinen kylki, tumma selkä, pyrstö. Pituus x-akselilla (n. 16 cm), pää +X:ssä.
static func _muikku(parent: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	parent.add_child(n)
	_ball(n, Vector3(0.15, 0.03, 0.04), Vector3.ZERO, _m(Color(0.78, 0.8, 0.82), 0.25, 0.7))
	_ball(n, Vector3(0.13, 0.014, 0.03), Vector3(0, 0.012, 0), _m(Color(0.25, 0.32, 0.36), 0.4, 0.3))
	_box(n, Vector3(0.03, 0.004, 0.05), Vector3(-0.085, 0, 0), _m(Color(0.5, 0.55, 0.58), 0.4, 0.4))
	return n


## Kulho (valkoinen posliini, sininen raita) ja keitto: pohja origossa.
static func _kulho(parent: Node3D, pos: Vector3, soup := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	_cyl(n, 0.085, 0.05, 0.06, Vector3(0, 0.03, 0), _m(Color(0.95, 0.95, 0.93), 0.3))
	_cyl(n, 0.087, 0.083, 0.012, Vector3(0, 0.052, 0), _m(Color(0.2, 0.35, 0.65), 0.3))
	if soup:
		var s := _cyl(n, 0.078, 0.078, 0.004, Vector3(0, 0.06, 0), _m(Color(0.9, 0.86, 0.7), 0.3))
		s.name = "Keitto"
	return n


## Pysyvä koju torille: katos, tiski, kaasupoltin ja kattila, perkuupöytä, kyltit ja kojun pitäjä Aune.
## n:n kehys: +Z = asiakkaiden puoli. Meta "aune" = Aunen hahmo, "liemi" = keiton pinta.
static func build_stall(n: Node3D) -> void:
	var pipe := _m(Color(0.75, 0.76, 0.78), 0.4, 0.6)
	var wood := _m(Color(0.62, 0.48, 0.32), 0.75)
	var steel := _m(Color(0.72, 0.73, 0.75), 0.3, 0.8)
	var W := 3.6
	var D := 2.6
	# Katos: neljä tolppaa, sinivalkoraitainen pulpettikatto (takaa matalampi) ja helma edessä.
	for x: float in [-W / 2.0, W / 2.0]:
		for z: float in [-D / 2.0, D / 2.0]:
			_cyl(n, 0.025, 0.025, 2.35, Vector3(x, 1.175, z), pipe, 8)
	var stripes := 9
	for k in stripes:
		var col := Color(0.18, 0.36, 0.66) if k % 2 == 0 else Color(0.96, 0.96, 0.94)
		var x := -W / 2.0 + (k + 0.5) * W / stripes
		var roof := _box(n, Vector3(W / stripes, 0.025, D + 0.3), Vector3(x, 2.42, 0), _m(col, 0.9))
		roof.rotation.x = -0.1  # etureuna ylempänä
		_box(n, Vector3(W / stripes, 0.22, 0.02), Vector3(x, 2.42, D / 2.0 + 0.16), _m(col, 0.9))
	var kyltti := B.sign_plate(n, "MUIKKUKEITTOA", Color(0.97, 0.96, 0.9), Color(0.12, 0.25, 0.5), 0.3, 60, Color(0.12, 0.25, 0.5), "cooper", {"laji": Kyltit.PUU})
	kyltti.position = Vector3(0, 2.53 + float(kyltti.get_meta("height")) / 2.0, D / 2.0 + 0.155)  # katoksen etulaudan (yläreuna 2,53 m) päällä
	# Tiski edessä: laudat, jalat, hintakyltti etulevyssä, kulhopino, leipäkori, lusikat ja rahalipas.
	for k in 3:
		_box(n, Vector3(2.9, 0.04, 0.2), Vector3(0.1, 0.88, 0.7 + k * 0.2), _m(Color(0.66, 0.52, 0.36).darkened(0.05 * (k % 2)), 0.75))
	for sx: float in [-1.25, 1.45]:
		for sz: float in [0.66, 1.14]:
			_box(n, Vector3(0.06, 0.86, 0.06), Vector3(sx, 0.43, sz), wood)
	_box(n, Vector3(2.9, 0.5, 0.02), Vector3(0.1, 0.6, 1.2), _m(Color(0.18, 0.36, 0.66), 0.85))
	var hinta := B.sign_plate(n, "Annos ja ruisleipä %d mk" % int(PRICE), Color(0.97, 0.96, 0.9), Color(0.1, 0.1, 0.12), 0.3,
			44, Color(0.1, 0.1, 0.12), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	Kyltit.skaalaa(hinta, 0.55)
	hinta.position = Vector3(0.1, 0.6, 1.225)
	for k in 5:
		_kulho(n, Vector3(1.27, 0.9 + k * 0.022, 0.8))
	var kori := _cyl(n, 0.16, 0.12, 0.09, Vector3(0.92, 0.945, 1.0), _m(Color(0.7, 0.55, 0.3), 0.9), 12)
	for k in 5:  # ruisleivän viipaleet pystyssä korissa (tumma kuori, vaaleampi leikkuupinta)
		var lv := _box(kori, Vector3(0.012, 0.085, 0.12), Vector3(-0.07 + k * 0.035, 0.055, 0.0), _m(Color(0.42, 0.3, 0.2), 0.95))
		lv.rotation.z = 0.25
		_box(lv, Vector3(0.014, 0.01, 0.124), Vector3(0, 0.043, 0), _m(Color(0.22, 0.14, 0.09), 0.95))
	_cyl(n, 0.045, 0.04, 0.11, Vector3(1.3, 0.955, 1.06), steel, 10)  # lusikkapurkki
	for k in 4:
		var ls := _box(n, Vector3(0.012, 0.13, 0.004), Vector3(1.285 + k * 0.012, 1.04, 1.06), steel)
		ls.rotation.z = -0.12 + k * 0.08
	_box(n, Vector3(0.2, 0.08, 0.14), Vector3(-1.12, 0.94, 1.02), _m(Color(0.3, 0.42, 0.3), 0.5, 0.4))  # rahalipas
	_box(n, Vector3(0.09, 0.012, 0.012), Vector3(-1.12, 0.985, 1.02), _m(Color(0.75, 0.75, 0.7), 0.4, 0.6))  # lippaan kahva
	_box(n, Vector3(0.4, 0.02, 0.28), Vector3(BOARD.x, BOARD.y - 0.012, BOARD.z), _m(Color(0.85, 0.75, 0.55), 0.7))  # leikkuulauta
	_cyl(n, 0.15, 0.1, 0.07, VATI + Vector3(0, 0.035, 0), steel, 16)  # vati peratuille
	# Kaasupoltin ja kattila: jalusta, poltinrengas, kaasupullo ja letku, 40 litran teräskattila kahvoineen.
	for a in 3:
		var ang := TAU * a / 3.0
		var leg := _box(n, Vector3(0.035, POT_Y0 - 0.02, 0.035), POT + Vector3(cos(ang) * 0.22, (POT_Y0 - 0.02) / 2.0, sin(ang) * 0.22), _m(Color(0.2, 0.2, 0.22), 0.5, 0.6))
		leg.rotation.y = -ang
	_cyl(n, 0.24, 0.24, 0.03, POT + Vector3(0, POT_Y0 - 0.03, 0), _m(Color(0.15, 0.15, 0.17), 0.5, 0.6))
	_cyl(n, 0.15, 0.15, 0.52, Vector3(-1.35, 0.26, -0.35), _m(Color(0.75, 0.2, 0.15), 0.5, 0.3), 14)  # kaasupullo
	_cyl(n, 0.05, 0.08, 0.08, Vector3(-1.35, 0.56, -0.35), _m(Color(0.6, 0.6, 0.62), 0.4, 0.6), 10)
	var runko := _cyl(n, POT_R, POT_R, POT_H, POT + Vector3(0, POT_Y0 + POT_H / 2.0, 0), steel, 28)
	(runko.mesh as CylinderMesh).cap_top = false  # avoin kattila: sisäseinä ja liemi näkyvät ylhäältä
	var sisa_m := _m(Color(0.5, 0.51, 0.53), 0.4, 0.6)
	sisa_m.cull_mode = BaseMaterial3D.CULL_FRONT
	var sisa := _cyl(n, POT_R - 0.008, POT_R - 0.008, POT_H - 0.01, POT + Vector3(0, POT_Y0 + POT_H / 2.0 + 0.005, 0), sisa_m, 28)
	(sisa.mesh as CylinderMesh).cap_top = false
	var reunus := MeshInstance3D.new()  # kattilan reunus: rengas
	var tm := TorusMesh.new()
	tm.inner_radius = POT_R - 0.012
	tm.outer_radius = POT_R + 0.014
	tm.rings = 28
	tm.ring_segments = 6
	reunus.mesh = tm
	reunus.material_override = steel
	reunus.position = POT + Vector3(0, POT_Y0 + POT_H, 0)
	reunus.scale.y = 0.6
	n.add_child(reunus)
	for sx: float in [-1.0, 1.0]:
		_box(n, Vector3(0.05, 0.02, 0.12), POT + Vector3(sx * (POT_R + 0.03), POT_Y0 + POT_H - 0.07, 0), _m(Color(0.1, 0.1, 0.1), 0.7))
	var liemi := _cyl(n, POT_R - 0.012, POT_R - 0.012, 0.01, POT + Vector3(0, POT_Y0 + POT_H - 0.07, 0), _m(Color(0.9, 0.86, 0.7), 0.3), 28)
	liemi.name = "Liemi"
	n.set_meta("liemi", liemi)
	# Apupöytä oikealla takana: muikkusaavi ja liemikanisteri; perkeämpäri maassa tiskin takana.
	_box(n, Vector3(1.0, 0.04, 0.6), Vector3(0.95, 0.83, -0.3), wood)
	for sx: float in [0.5, 1.4]:
		for sz: float in [-0.55, -0.05]:
			_box(n, Vector3(0.05, 0.81, 0.05), Vector3(sx, 0.405, sz), wood)
	_cyl(n, 0.16, 0.13, 0.2, Vector3(1.28, 0.95, -0.42), _m(Color(0.2, 0.35, 0.6), 0.5), 16)  # muikkusaavi
	for k in 6:
		_muikku(n, Vector3(1.28 + 0.05 * cos(k * 1.1), 1.045 + 0.004 * k, -0.42 + 0.05 * sin(k * 1.7)), k * 0.9)
	_cyl(n, 0.14, 0.11, 0.24, Vector3(0.5, 0.12, 0.3), _m(Color(0.25, 0.25, 0.27), 0.6), 14)  # perkeämpäri
	var kan := _box(n, Vector3(0.24, 0.32, 0.18), Vector3(0.72, 1.01, -0.3), _m(Color(0.92, 0.92, 0.88), 0.5))  # liemikanisteri
	_cyl(kan, 0.03, 0.03, 0.04, Vector3(-0.07, 0.18, 0), _m(Color(0.2, 0.35, 0.65), 0.5), 8)
	_box(kan, Vector3(0.1, 0.02, 0.03), Vector3(0.04, 0.175, 0), _m(Color(0.92, 0.92, 0.88), 0.5))
	# Aune kojun takakulmassa (kasvot asiakkaisiin, +Z).
	var aune := Looks.make(n, AUNE)
	aune.position = Vector3(-1.2, 0, -0.75)
	aune.rotation.y = PI
	aune.play.call_deferred("Idle", 0.0)
	n.set_meta("aune", aune)


# --- Peli ---------------------------------------------------------------------------------------------------------

func _ready() -> void:
	add_to_group("minipeli")
	Syote.hiiri_peliin(self)
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	var koju: Node3D = get_parent()
	_aune = koju.get_meta("aune")
	_surface = koju.get_meta("liemi")
	_surface_mat = _m(Color(0.9, 0.86, 0.7), 0.3)
	_surface.material_override = _surface_mat
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_me.position = COOK
	_me.rotation.y = PI  # kasvot asiakkaisiin (+Z)
	_me.play.call_deferred("Idle", 0.0)
	# Liekit polttimessa (kuusi sinistä kielekettä, koko liekin tason mukaan).
	var fm := B.unshaded(Color(0.35, 0.6, 1.0))
	for k in 8:
		var ang := TAU * k / 8.0
		var f := _cyl(self, 0.0, 0.035, 0.1, POT + Vector3(cos(ang) * 0.16, POT_Y0 - 0.0, sin(ang) * 0.16), fm, 6)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(f)
	# Höyry.
	_steam = CPUParticles3D.new()
	_steam.position = POT + Vector3(0, POT_Y0 + POT_H, 0)
	_steam.amount = 26
	_steam.lifetime = 1.6
	_steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_steam.emission_sphere_radius = 0.16
	_steam.direction = Vector3.UP
	_steam.spread = 14.0
	_steam.gravity = Vector3(0, 0.15, 0)
	_steam.initial_velocity_min = 0.25
	_steam.initial_velocity_max = 0.5
	_steam.scale_amount_min = 0.5
	_steam.scale_amount_max = 1.1
	var haipyy := Gradient.new()  # höyry tulee esiin ja hälvenee, ei katkea
	haipyy.set_color(0, Color(1, 1, 1, 0.0))
	haipyy.set_color(1, Color(1, 1, 1, 0.0))
	haipyy.add_point(0.25, Color.WHITE)
	_steam.color_ramp = haipyy
	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.24)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1, 1, 1, 0.2)
	sm.vertex_color_use_as_albedo = true
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	sm.albedo_texture = gt
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.billboard_keep_scale = true
	qm.material = sm
	_steam.mesh = qm
	add_child(_steam)
	# Kauha kattilassa: varsi ja kuppi.
	_ladle = Node3D.new()
	add_child(_ladle)
	_cyl(_ladle, 0.008, 0.008, 0.42, Vector3(0, 0.21, 0), _m(Color(0.72, 0.73, 0.75), 0.3, 0.8), 6)
	_cyl(_ladle, 0.055, 0.035, 0.045, Vector3(0, 0.0, 0), _m(Color(0.72, 0.73, 0.75), 0.3, 0.8), 12)
	_ladle_home()
	# Perattava muikku laudalla: runko, pää ja perkeet (osat katoavat vaiheittain).
	_raw = Node3D.new()
	_raw.position = BOARD + Vector3(0, 0.02, 0)
	_raw.scale = Vector3.ONE * KALA
	add_child(_raw)
	_raw_parts.append(_ball(_raw, Vector3(0.13, 0.03, 0.04), Vector3(-0.01, 0, 0), _m(Color(0.78, 0.8, 0.82), 0.25, 0.7)))
	_raw_parts.append(_ball(_raw, Vector3(0.045, 0.028, 0.036), Vector3(0.075, 0, 0), _m(Color(0.4, 0.46, 0.5), 0.3, 0.5)))
	_raw_parts.append(_ball(_raw, Vector3(0.06, 0.012, 0.02), Vector3(0.0, -0.004, 0.022), _m(Color(0.6, 0.25, 0.22), 0.6)))
	_raw_parts.append(_box(_raw, Vector3(0.03, 0.004, 0.05), Vector3(-0.085, 0, 0), _m(Color(0.5, 0.55, 0.58), 0.4, 0.4)))
	for k in 6:
		var c := _muikku(self, VATI + Vector3(0.04 * cos(k * 2.1), 0.075 + 0.014 * (k / 3), 0.04 * sin(k * 2.1)), k * 1.3)
		c.scale = Vector3(0.85, 1, 1) * KALA
		_clean.append(c)
	# Kamera asiakkaiden puolelta viistosti: kattila, keittäjä, tiski ja jonon kärki.
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.far = 600.0
	add_child(_cam)
	_frame_cam()
	_cam.current = true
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
	_aune_say("Lounasruuhka alkaa. Pidä keitto kuumana ja kysy, mitä kukin haluaa!", 5.0)
	_update_view()


## Kameran paikka lasketaan: kohde tiskin ja kattilan välissä ruudun keskellä, ja etäisyys valitaan niin, että kattilan
## halkaisija on ruudulla noin 150 px (toiminnan kohde isona), kamera katoksen helman alapuolella.
func _frame_cam() -> void:
	# Kamera kojun vasemmasta etukulmasta (kattilan puolelta): jono on oikealla (x >= 0.4) eikä peitä kattilaa.
	var target := Vector3(-0.12, 1.02, 0.5)
	var dir := Vector3(-0.72, 0.32, 1.0).normalized()
	var d := 5.2
	for i in 30:
		_cam.look_at_from_position(to_global(target + dir * d), to_global(target))  # kojun kehyksestä maailmaan
		_cam.force_update_transform()
		if pot_px() >= 150.0 or d < 2.9:
			break
		d -= 0.1


func _ladle_home() -> void:
	_ladle.position = POT + Vector3(0.1, POT_Y0 + POT_H - 0.12, -0.05)
	_ladle.rotation = Vector3(0.35, 0, -0.3)


func _sakeus() -> float:
	return _fish / maxf(_portions, 0.5) if _portions >= 0.5 else 0.0


func _front() -> Dictionary:
	for c: Dictionary in _cust:
		if c.tila == "jonossa" and int(c.paikka) == 0:
			return c
	return {}


func _aune_say(t: String, secs := 3.5) -> void:
	_aune_line = t
	_aune_t = secs
	Ilmeet.repliikki(_aune, t)  # Aunen suu liikkuu omasta kuplasta (kupla piirretään ruudulle, ei Sfx.speak)


func _say(who: Node3D, t: String, secs := 3.0) -> void:
	_bubble_node = who
	_bubble = t
	_bubble_t = secs


func _process(delta: float) -> void:
	_bubble_t -= delta
	_aune_t -= delta
	if _done:
		return
	if not bot and Lopetus.pyydetty(not _over):
		_end(not _over)
		return
	if _over:
		if not bot and (Input.is_action_just_pressed("interact") or Syote.klikattu()) and _busy <= 0.0:
			_end(false)
		elif bot and _busy <= 0.0:
			_end(false)
		_busy = maxf(0.0, _busy - delta)
		_hud_c.queue_redraw()
		return
	if bot:
		delta = 1.0 / 60.0
		_tick_bot(delta)
	else:
		for a in ["left", "right", "bell", "jump", "back", "interact"]:
			if Input.is_action_just_pressed(a):
				press(a)
		# Hiiri (need_mouse): vasen annostelee, oikea perkaa, rulla säätää liekkiä.
		if Syote.klikattu():
			press("interact")
		if Syote.klikattu("jump"):
			press("bell")
		if Syote.rulla() != 0:
			press("right" if Syote.rulla() > 0 else "left")
	_sim(delta)
	_update_view()
	_hud_c.queue_redraw()


func _sim(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	_warn_t = maxf(0.0, _warn_t - delta)
	_t_left = maxf(0.0, _t_left - delta)
	Sfx.aika(_t_left)
	# Lämpö hakeutuu liekin tasoon; tyhjä kattila kuumenee ja jäähtyy nopeammin.
	_temp += (TEQ[_flame] - _temp) * HEAT_RATE * delta * (1.6 if _portions < 2.0 else 1.0)
	if _temp >= 98.0 and _portions > 0.0:
		_boil += delta
		_portions = maxf(0.0, _portions - 0.22 * delta)
		_fish = minf(_fish, _portions * 1.6)
		if _warn_t <= 0.0:
			_warn_t = 3.0
			_aune_say("Se kiehuu yli! Liekki pienemmälle!", 2.5)
			Sfx.play("alert", -8.0)
	# Asiakkaat: uusi jonoon, kun on tilaa.
	_spawn_t -= delta
	var waiting := 0
	for c: Dictionary in _cust:
		if c.tila != "lahtee":
			waiting += 1
	if _spawn_t <= 0.0 and waiting < QUEUE.size() and _spawned < MAX_CUSTOMERS and _t_left > 6.0:
		_spawn()
		_spawn_t = _rng.randf_range(5.5, 8.5)
	for c: Dictionary in _cust.duplicate():
		_tick_customer(c, delta)
	if (_t_left <= 0.0 or (_spawned >= MAX_CUSTOMERS and waiting == 0)) and not _over:
		_finish()


func _spawn() -> void:
	var tyyppi: String = _order.pop_front() if not _order.is_empty() else ASIAKKAAT.keys()[_rng.randi_range(0, ASIAKKAAT.size() - 1)]
	var n := Looks.make(self, ASIAKKAAT[tyyppi].look)
	n.position = Vector3(4.2 + _rng.randf_range(-0.4, 0.4), 0, 5.2)
	n.play.call_deferred("Walk", 0.0)
	var slot := 0
	for c: Dictionary in _cust:
		if c.tila != "lahtee":
			slot += 1
	_cust.append({"node": n, "tyyppi": tyyppi, "tila": "tulee", "mieli": PATIENCE, "paikka": slot, "anim": "Walk"})
	_spawned += 1


func _walk(c: Dictionary, to: Vector3, delta: float, speed := 1.5) -> bool:
	var n: Node3D = c.node
	var d := to - n.position
	d.y = 0.0
	if d.length() < 0.06:
		return true
	n.position += d.normalized() * minf(d.length(), speed * delta)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
	if c.anim != "Walk":
		c.anim = "Walk"
		n.play("Walk", 0.2)
	return false


func _tick_customer(c: Dictionary, delta: float) -> void:
	var n: Node3D = c.node
	match String(c.tila):
		"tulee", "jonossa":
			var at: Vector3 = QUEUE[int(c.paikka)]
			if _walk(c, at, delta):
				n.rotation.y = lerp_angle(n.rotation.y, 0.0, minf(1.0, delta * 8.0))  # kasvot tiskiin (-Z)
				if c.anim != "Idle":
					c.anim = "Idle"
					n.play("Idle", 0.25)
				if c.tila == "tulee":
					c.tila = "jonossa"
					if int(c.paikka) == 0:
						_say(n, String(ASIAKKAAT[c.tyyppi].toive), 4.0)
			if c.tila == "jonossa":
				c.mieli = float(c.mieli) - delta * (1.0 if int(c.paikka) == 0 else 0.35)
				if float(c.mieli) <= 0.0:
					_say(n, "Ei tässä koko päivää jouda jonottaa.", 2.5)
					Sfx.palaute("virhe", -4.0)
					_lost += 1
					_leave(c)
		"lahtee":
			if _walk(c, Vector3(5.2, 0, 2.0), delta, 1.7):  # oikealle pois, ei kameran editse
				n.queue_free()
				_cust.erase(c)


func _leave(c: Dictionary) -> void:
	c.tila = "lahtee"
	var k := 0
	for o: Dictionary in _cust:
		if o.tila != "lahtee":
			o.paikka = k
			if k == 0 and o.tila == "jonossa":
				_say.call_deferred(o.node, String(ASIAKKAAT[o.tyyppi].toive), 4.0)
			k += 1


## Näppäin (pelaaja, botti ja testi): left, right, bell, jump, back, interact.
func press(action: String) -> void:
	if _done or _over:
		return
	match action:
		"left":
			_set_flame(_flame - 1)
		"right":
			_set_flame(_flame + 1)
		"bell":
			_gut()
		"jump":
			_add_fish()
		"back":
			_add_stock()
		"interact":
			_serve()


func _set_flame(f: int) -> void:
	f = clampi(f, 0, 3)
	if f == _flame:
		return
	_flame = f
	Sfx.play("whoosh", -16.0, 0.8 + 0.15 * f)


func _gut() -> void:
	if _busy > 0.0:
		return
	if _perattu >= _clean.size():
		_aune_say("Vati on täynnä. Kaada kalat kattilaan.", 2.5)
		return
	_gut_step += 1
	_busy = 0.16
	_me.play("Interact", 0.1)
	Sfx.play("cloth", -12.0, 1.2 + 0.1 * _gut_step)
	if _gut_step >= 3:
		_gut_step = 0
		_perattu += 1


func _add_fish() -> void:
	if _busy > 0.0:
		return
	if _perattu <= 0:
		_aune_say("Ei ole perattuja kaloja. Perkaa ensin.", 2.5)
		return
	if _portions < 0.5:
		_aune_say("Kattila on tyhjä. Lisää ensin lientä.", 2.5)
		return
	_fish += float(_perattu)
	_temp -= 1.5 * _perattu
	_perattu = 0
	_busy = 0.4
	_me.play("Interact", 0.1)
	Sfx.play("water", -14.0, 1.2, 0.7)


func _add_stock() -> void:
	if _busy > 0.0:
		return
	if _portions > MAX_PORTIONS - 2.0:
		_aune_say("Kattila on jo täynnä.", 2.0)
		return
	# Kaksi annosta perunalientä kanisterista: laimentaa ja jäähdyttää.
	_temp = (_temp * _portions + 30.0 * 2.0) / (_portions + 2.0)
	_portions += 2.0
	_busy = 0.5
	_me.play("Interact", 0.1)
	Sfx.play("whoosh", -10.0, 0.6)


## Annos jonon ensimmäiselle: arvio annostelun hetken lämmöstä ja sakeudesta.
func _serve() -> void:
	if _busy > 0.0:
		return
	var c := _front()
	if c.is_empty():
		return
	if _portions < 1.0:
		_aune_say("Kattila on tyhjä! Lisää lientä ja kalaa.", 2.5)
		Sfx.palaute("virhe", -4.0)
		return
	var s := _sakeus()
	var t := _temp
	_fish = maxf(0.0, _fish - s)
	_portions -= 1.0
	_busy = 1.0
	_me.play("Interact", 0.1)
	var w: Dictionary = ASIAKKAAT[c.tyyppi]
	var syy := ""
	if s < S_LAIHA:
		syy = "Tämähän on pelkkää vettä."
	elif t > float(w.tmax):
		syy = "Ai! Tämä polttaa suun." if t > 92.0 else "Liian kuumaa, en minä ehdi puhallella."
	elif t < float(w.tmin):
		syy = "Tämä on haaleaa." if t < 60.0 else "Minä pyysin kuumaa."
	elif s < float(w.smin):
		syy = "Missä kalat? Pyysin sakeaa."
	# Kauha kattilasta kulhoon, kulho tiskille.
	if _bowl != null and is_instance_valid(_bowl):
		_bowl.queue_free()
	_bowl = _kulho(self, SERVE, true)
	(_bowl.get_node("Keitto") as MeshInstance3D).material_override = _m(_soup_color(s), 0.3)
	var tw := create_tween()
	tw.tween_property(_ladle, "position", POT + Vector3(0, POT_Y0 + POT_H + 0.2, 0), 0.16)
	tw.tween_property(_ladle, "position", SERVE + Vector3(-0.05, 0.22, 0), 0.26)
	tw.tween_interval(0.14)
	tw.tween_callback(_ladle_home)
	Sfx.play("water", -16.0, 1.5, 0.6)
	var n: Node3D = c.node
	var tw2 := create_tween()
	tw2.tween_interval(0.6)
	tw2.tween_callback(func() -> void:
		if not is_instance_valid(n) or c.tila == "lahtee":
			return
		if syy == "":
			_sold += 1
			var nopea := float(c.mieli) > PATIENCE * 0.55
			if nopea:
				_tips += 1
			_say(n, "Kiitos, hyvää!" + (" Pidä vaihtorahat." if nopea else ""), 2.5)
			Sfx.play("coin", -6.0)
			if is_instance_valid(_bowl):
				_bowl.reparent(n)
				_bowl.position = Vector3(0, 1.0, -0.34)
				_bowl = null
		else:
			_lost += 1
			_say(n, syy, 3.0)
			Sfx.palaute("virhe")
			if is_instance_valid(_bowl):
				_bowl.queue_free()
				_bowl = null
		_leave(c))


func _soup_color(s: float) -> Color:
	return Color(0.78, 0.82, 0.8).lerp(Color(0.93, 0.87, 0.68), clampf(s / 1.1, 0.0, 1.0))


func _update_view() -> void:
	var s := _sakeus()
	_surface.visible = _portions > 0.05
	_surface.position.y = POT_Y0 + 0.1 + (POT_H - 0.15) * clampf(_portions / MAX_PORTIONS, 0.0, 1.0)
	_surface_mat.albedo_color = _soup_color(s)
	for k in _flames.size():
		var f := _flames[k]
		f.visible = _flame > 0
		var taso: float = [0.0, 0.6, 1.0, 1.5][_flame]
		var hgt: float = taso * (0.9 + 0.2 * sin(Time.get_ticks_msec() * 0.02 + k))
		f.scale = Vector3(1, maxf(hgt, 0.01), 1)
		f.position.y = POT_Y0 - 0.03 - 0.05 + 0.05 * hgt
		(f.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.6, 1.0).lerp(Color(1.0, 0.7, 0.25), 0.25 * _flame)
	_steam.emitting = _temp > 58.0 and _portions > 0.3
	_steam.speed_scale = clampf((_temp - 50.0) / 30.0, 0.4, 2.2)
	(_steam.mesh as QuadMesh).material.albedo_color.a = clampf((_temp - 55.0) / 140.0, 0.05, 0.32)
	# Perattava muikku: pää pois 1. painalluksella, perkeet 2., huuhdeltu kala siirtyy vatiin 3.
	_raw_parts[1].visible = _gut_step < 1
	_raw_parts[2].visible = _gut_step == 1
	for k in _clean.size():
		_clean[k].visible = k < _perattu
	_keys.set_text("%s tai [Rulla] liekki   %s perkaa   %s kalat kattilaan   %s lisää lientä   %s annostele   %s poistu" % [
		Settings.pair("left", "right"), Settings.cap("bell", "Hiiri oikea"), Settings.cap("jump"), Settings.cap("back"),
		Settings.cap("interact", "Hiiri vasen"), Lopetus.cap()] if not _over else "%s kojulta pois" % Settings.cap("interact", "Hiiri vasen"))


func _finish() -> void:
	_over = true
	_busy = 1.0
	_set_flame(0)
	Sfx.palaute("onnistuminen" if _sold >= 6 else "virhe")
	for c: Dictionary in _cust:
		if c.tila != "lahtee":
			_leave(c)


func _grade() -> String:
	if _sold >= 8 and _lost <= 1:
		return "Kiitettävä"
	if _sold >= 5:
		return "Hyvä"
	return "Välttävä"


func result() -> Dictionary:
	return {"quit": false, "myyty": _sold, "menetetty": _lost, "tipit": _tips, "palkka": _sold * PALKKA + _tips * TIP,
		"arvosana": _grade(), "kiehui": _boil}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	# Koju siistiksi: keitto ennalleen, pelin osat pois (peli on kojun lapsi).
	_surface.visible = true
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


func _tick_bot(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0 or _busy > 0.0:
		return
	_bot_t = 0.12
	var c := _front()
	var tmin := 70.0
	var tmax := 88.0
	var smin := 0.6
	if not c.is_empty():
		var w: Dictionary = ASIAKKAAT[c.tyyppi]
		tmin = float(w.tmin) + 1.5
		tmax = float(w.tmax) - 2.0
		smin = float(w.smin) + 0.05
	# Kattila: lientä ja kalaa riittävästi.
	if _portions < 3.0:
		press("back")
		return
	if _sakeus() < smin and _perattu > 0:
		press("jump")
		return
	if _sakeus() < smin + 0.25 and _perattu < 3:
		press("bell")
		return
	# Liekki: kohti toiveen lämpöä.
	var want := 2
	if _temp < tmin:
		want = 3
	elif _temp > tmax:
		want = 0
	else:
		var mid := (tmin + tmax) / 2.0
		want = 1 if mid < 75.0 else 2
	if want != _flame:
		press("right" if want > _flame else "left")
		return
	if not c.is_empty() and _temp >= tmin and _temp <= tmax and _sakeus() >= smin:
		press("interact")
		return
	if _perattu < 4:
		press("bell")


# --- Käyttöliittymä -----------------------------------------------------------------------------------------------

func _font() -> Font:
	return ThemeDB.fallback_font


func _text(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_hud_c.draw_string(_font(), pos + Vector2(1, 1), s, align, w, size, Color(0, 0, 0, 0.7))
	_hud_c.draw_string(_font(), pos, s, align, w, size, col)


func _panel(r: Rect2, col := Color(0.06, 0.07, 0.09, 0.82), radius := 10) -> void:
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


func _draw_bubble(text: String, head: Vector3, sz: Vector2, patience := -1.0) -> void:
	var sp := _cam.unproject_position(head)
	var lines := _wrap(text, 18, 250.0)
	var bw := 274.0
	var bh := 14.0 + lines.size() * 22.0 + (10.0 if patience >= 0.0 else 0.0)
	var brc := Rect2(clampf(sp.x - bw / 2.0, 170.0, sz.x - bw - 10.0), clampf(sp.y - bh - 20.0, 50.0, sz.y - 220.0), bw, bh)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.96, 0.96, 0.92)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(0.1, 0.1, 0.12)
	sb.set_border_width_all(2)
	_hud_c.draw_style_box(sb, brc)
	var tip := Vector2(clampf(sp.x, brc.position.x + 20.0, brc.end.x - 20.0), brc.end.y)
	_hud_c.draw_colored_polygon(PackedVector2Array([tip + Vector2(-9, -1), tip + Vector2(9, -1), Vector2(sp.x, maxf(sp.y - 4.0, tip.y + 6.0))]),
		Color(0.96, 0.96, 0.92))
	for i in lines.size():
		_hud_c.draw_string(_font(), Vector2(brc.position.x + 12, brc.position.y + 22 + i * 22.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
			Color(0.1, 0.1, 0.12))
	if patience >= 0.0:
		var pr := Rect2(brc.position.x + 12, brc.end.y - 13, bw - 24, 6)
		_hud_c.draw_rect(pr, Color(0, 0, 0, 0.15))
		_hud_c.draw_rect(Rect2(pr.position, Vector2(pr.size.x * clampf(patience, 0.0, 1.0), pr.size.y)),
			Color(0.3, 0.7, 0.35).lerp(Color(0.9, 0.3, 0.25), 1.0 - clampf(patience, 0.0, 1.0)))


func _draw_hud() -> void:
	var sz := _hud_c.size
	_panel(Rect2(12, 6, sz.x - 24, 38), Color(0.06, 0.07, 0.09, 0.86), 8)
	_text("MUIKKUKEITTOKOJU", Vector2(26, 32), 18, Color(1, 0.9, 0.6))
	var bx := 230.0
	var frac := clampf(_t_left / SHIFT, 0.0, 1.0)
	_hud_c.draw_rect(Rect2(bx, 18, 150, 12), Color(1, 1, 1, 0.14))
	_hud_c.draw_rect(Rect2(bx, 18, 150 * frac, 12), Color(0.4, 0.75, 0.4))
	_text("ruuhkaa %d s" % ceili(_t_left), Vector2(bx + 160, 32), 16, Color(0.92, 0.92, 0.92))
	_text("Myyty %d   Menetetty %d   Juomarahat %d mk" % [_sold, _lost, int(_tips * TIP)], Vector2(bx + 300, 32), 17, Color(1, 1, 1))
	# Kattilan mittarit vasemmalla: lämpö (alueet), sakeus, annokset, peratut ja liekki.
	var px := 14.0
	var py := 58.0
	_panel(Rect2(px, py, 150, 330))
	_text("KATTILA", Vector2(px + 12, py + 24), 16, Color(1, 0.9, 0.6))
	var tr := Rect2(px + 18, py + 40, 22, 190)
	var t_y := func(t: float) -> float: return tr.end.y - tr.size.y * clampf((t - 20.0) / 90.0, 0.0, 1.0)
	_hud_c.draw_rect(tr, Color(1, 1, 1, 0.1))
	for z: Array in [[20.0, 58.0, Color(0.35, 0.55, 0.85)], [58.0, 76.0, Color(0.45, 0.75, 0.45)], [76.0, 82.0, Color(0.75, 0.75, 0.4)],
			[82.0, 96.0, Color(0.9, 0.6, 0.25)], [96.0, 110.0, Color(0.9, 0.25, 0.2)]]:
		var y1: float = t_y.call(z[1])
		var y0: float = t_y.call(z[0])
		_hud_c.draw_rect(Rect2(tr.position.x, y1, tr.size.x, y0 - y1), Color(z[2], 0.85))
	var c := _front()
	if not c.is_empty():  # jonon kärjen toivealue kehyksenä
		var w: Dictionary = ASIAKKAAT[c.tyyppi]
		var wy1: float = t_y.call(float(w.tmax))
		var wy0: float = t_y.call(float(w.tmin))
		_hud_c.draw_rect(Rect2(tr.position.x - 4, wy1, tr.size.x + 8, wy0 - wy1), Color(1, 1, 1), false, 2.0)
	var my: float = t_y.call(_temp)
	_hud_c.draw_colored_polygon(PackedVector2Array([Vector2(tr.end.x + 3, my), Vector2(tr.end.x + 15, my - 7), Vector2(tr.end.x + 15, my + 7)]), Color(1, 1, 1))
	_text("%d °C" % roundi(_temp), Vector2(tr.end.x + 20, my + 6), 18, Color(1, 1, 1))
	for lb: Array in [["kuuma", 89.0], ["mieto", 67.0]]:  # alueiden nimet, ei lukeman päälle
		var ly: float = t_y.call(lb[1]) + 4.0
		if absf(ly - my) > 17.0:
			_text(lb[0], Vector2(tr.end.x + 20, ly), 12, Color(0.8, 0.8, 0.8))
	var s := _sakeus()
	var sr := Rect2(px + 14, py + 256, 122, 10)
	_text("sakeus: %s" % ("laiha" if s < S_LAIHA else ("sakea" if s >= S_SAKEA else "sopiva")), Vector2(px + 14, py + 250), 14,
		Color(1, 0.5, 0.45) if s < S_LAIHA else Color(0.92, 0.92, 0.92))
	_hud_c.draw_rect(sr, Color(1, 1, 1, 0.12))
	_hud_c.draw_rect(Rect2(sr.position, Vector2(sr.size.x * clampf(s / 1.4, 0.0, 1.0), sr.size.y)), Color(0.93, 0.87, 0.68))
	for mark: float in [S_LAIHA, S_SAKEA]:
		_hud_c.draw_rect(Rect2(sr.position.x + sr.size.x * mark / 1.4 - 1, sr.position.y - 3, 2, sr.size.y + 6), Color(1, 1, 1, 0.8))
	_text("annoksia %d" % int(floor(_portions)), Vector2(px + 14, py + 290), 14, Color(1, 0.5, 0.45) if _portions < 2.0 else Color(0.92, 0.92, 0.92))
	_text("perattuja %d" % _perattu, Vector2(px + 14, py + 308), 14, Color(0.92, 0.92, 0.92))
	_text("liekki", Vector2(px + 14, py + 324), 14, Color(0.92, 0.92, 0.92))
	for k in 3:
		_hud_c.draw_circle(Vector2(px + 70 + k * 18, py + 319), 6.0, Color(1.0, 0.65, 0.2) if k < _flame else Color(1, 1, 1, 0.18))
	# Puhekuplat: jonon kärjen toive ja kärsivällisyys, muut repliikit ja Aunen ohjeet.
	if not _over:
		if not c.is_empty() and (_bubble_t <= 0.0 or _bubble_node != c.node):
			_draw_bubble(String(ASIAKKAAT[c.tyyppi].toive), (c.node as Node3D).global_position + Vector3(0, 1.85, 0), sz, float(c.mieli) / PATIENCE)
		if _bubble_t > 0.0 and is_instance_valid(_bubble_node):
			var pat := -1.0
			if not c.is_empty() and _bubble_node == c.node:
				pat = float(c.mieli) / PATIENCE
			_draw_bubble(_bubble, _bubble_node.global_position + Vector3(0, 1.85, 0), sz, pat)
		if _aune_t > 0.0 and is_instance_valid(_aune):
			_draw_bubble("Aune: " + _aune_line, _aune.global_position + Vector3(0, 1.8, 0), sz)
	else:
		var cw := 520.0
		var cr := Rect2((sz.x - cw) / 2.0, sz.y * 0.24, cw, 214.0)
		_panel(cr, Color(0.05, 0.06, 0.08, 0.93))
		_text("RUUHKA OHI: %s" % _grade().to_upper(), Vector2(cr.position.x, cr.position.y + 40), 26, Color(1, 0.9, 0.6), cw, HORIZONTAL_ALIGNMENT_CENTER)
		var r := result()
		var rows: Array[String] = ["Annoksia myyty %d, asiakkaita menetetty %d" % [_sold, _lost],
			"Palkka %d mk (%d mk annokselta) ja juomarahat %d mk" % [int(_sold * PALKKA), int(PALKKA), int(_tips * TIP)],
			"Aune: \"Ota itsekin lautasellinen.\""]
		if float(r.kiehui) > 1.0:
			rows.append("Keitto kiehui yli %d s" % int(float(r.kiehui)))
		for i in rows.size():
			_text(rows[i], Vector2(cr.position.x, cr.position.y + 84 + i * 28.0), 18, Color(0.9, 0.9, 0.9), cw, HORIZONTAL_ALIGNMENT_CENTER)


# --- Testi ------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"t": _temp, "kala": _fish, "annokset": _portions, "perattu": _perattu, "liekki": _flame, "sakeus": _sakeus(),
		"myyty": _sold, "menetetty": _lost, "tipit": _tips, "aika": _t_left, "loppu": _over, "kiehui": _boil, "jonossa": _cust.size()}


func set_soup(t: float, fish: float, portions: float) -> void:
	_temp = t
	_fish = fish
	_portions = portions


func rig(order: Array) -> void:
	_order = order.duplicate()


func set_time(t: float) -> void:
	_t_left = t


func front_type() -> String:
	var c := _front()
	return "" if c.is_empty() else String(c.tyyppi)


func set_patience(v: float) -> void:
	var c := _front()
	if not c.is_empty():
		c.mieli = v


func busy() -> bool:
	return _busy > 0.0


func cam() -> Camera3D:
	return _cam


## Kattilan halkaisija ruudulla (px).
func pot_px() -> float:
	var c := to_global(POT + Vector3(0, POT_Y0 + POT_H, 0))
	var right := _cam.global_basis.x
	return _cam.unproject_position(c - right * POT_R).distance_to(_cam.unproject_position(c + right * POT_R))


## Ruudun pisteet tarkistukseen: kattila, keittäjän pää, tiskin kulho ja jonon kärki.
func screen_points() -> Dictionary:
	return {"kattila": _cam.unproject_position(to_global(POT + Vector3(0, POT_Y0 + POT_H, 0))),
		"keittaja": _cam.unproject_position(to_global(COOK + Vector3(0, 1.7, 0))),
		"kulho": _cam.unproject_position(to_global(SERVE)),
		"asiakas": _cam.unproject_position(to_global(QUEUE[0] + Vector3(0, 1.6, 0)))}
