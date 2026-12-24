extends CanvasLayer
## Keisarin kyyti Keisarintiellä (#111 idea 1, main.gd _start_keisarin_kyyti): legenda vuodelta 1819 pelattavana
## kohtauksena. Pelaaja on postimestarin apulainen, joka ohjaa keisari Aleksanteri I:n kiesejä metsätietä Oulujärven
## rantaan. Oma 3D-lavastus SubViewportissa (CLAUDE.md malli 2): vuoden 1819 tie ilman nykyajan taloja, linjoja ja
## päällysteitä, ja oma valo (pelin kellonaika ei vaikuta). Hevonen ja kiesit on rakennettu koodilla (pelissä ei ole
## hevosmallia).
## Ohjaus: vasen/oikea ohjaa, eteen hoputtaa, taakse pidättää. Kuopat, kannot ja kivet väistetään sivusuunnassa: pyörän
## osuma kallistaa kiesejä (kallistus yli rajan = kyyti kaatuu ojaan). Hevonen kiihdyttää itsestään (haistaa järven),
## kura hidastaa ja kapulasilta ylitetään hiljaa. Tasainen ravi (3,0–5,5 m/s) pitää keisarin mukavuuden.
## Kehys: tie kulkee -Z-suuntaan (s = matka), x = sivusuunta (oikea +), hevonen ja kiesit katsovat -Z.
## Keksittyä: koko kärrypeli, hahmot, tien esteet ja ranta. Lähteiden mukaan tie on 1600-luvun yhteystie ja
## Aleksanteri I matkusti seudulla 1819.
## finished(r): {quit, kaatui, mukavuus, arvosana, osumat, aika}.

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Ote := preload("res://scripts/ote.gd")
const Lakit := preload("res://scripts/lakit.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Univormu := preload("res://scripts/univormu.gd")

const LEN := 420.0             # matka lähtöpaikalta rantaan (m)
const ROAD_HALF := 2.3
const WHEEL_X := 0.74
const WHEEL_R := 0.62
const HORSE_Z := 3.25          # hevosen keskikohta akselin edellä
const X_MAX := 2.25
const DITCH_X := 1.7           # tätä sivummalla pyörä on ojan reunalla
const V_MIN := 0.8
const V_MAX := 7.5
const PACE := Vector2(3.0, 5.5)  # tasaisen ravin rajat (m/s)
const BRIDGE_V := 3.7          # kapulasillan suurin mukava vauhti
const CREEP := 0.12            # hevonen kiihdyttää itsestään (m/s²)
const GAS := 1.3
const BRAKE := 2.2
const MUD_DRAG := 1.3
const TILT_DECAY := 1.5
const SEAT_Y := 1.195
const KEISARIN_VIHREA := Color(0.08, 0.22, 0.14)
const OHJAS_R := 0.009         # ohjaksen säde (nahkahihna)
const NYRKKI := 0.05           # nyrkin puolikas ohjaksen suunnassa
const NOJA := 10.0             # selkänojan kallistus asteina (+ = yläreuna taakse)
const GRADES := [[0.8, "Kiitettävä"], [0.55, "Hyvä"], [0.3, "Välttävä"], [0.0, "Heikko"]]
## Esteet ovat viidellä kaistalla 0,75 m välein ja pyörät 1,48 m erillään: kaistalla j oleva este osuu pyörään, kun
## kiesit ovat viereisellä kaistalla, ja menee ohi samalla kaistalla (kuoppa pyörien välistä) tai kahden kaistan päässä.
## Osumasäde r < 0,75 m jättää jokaisen turvallisen paikan ympärille noin 0,35 m pelivaraa.
const KINDS := {"kuoppa": {"r": 0.4, "tilt": Vector2(0.1, 0.07), "comfort": 0.06, "name": "kuoppaan"},
	"kanto": {"r": 0.3, "tilt": Vector2(0.2, 0.1), "comfort": 0.12, "name": "kantoon"},
	"kivi": {"r": 0.33, "tilt": Vector2(0.18, 0.09), "comfort": 0.1, "name": "kiveen"}}
const CHESTNUT := Color(0.5, 0.27, 0.13)
const FLAXEN := Color(0.86, 0.73, 0.46)
const LEATHER := Color(0.14, 0.1, 0.07)

var bot := false
var auto := false
var test_steer := 0.0
var test_gas := 0.0

var _vp: SubViewport
var _stage: Node3D
var _cam: Camera3D
var _hud: Control
var _keys: Control
var _rig: Node3D               # hevonen + kiesit, paikka (x, 0, -s)
var _cart: Node3D              # kallistuva osa
var _horse: Node3D
var _legs: Array = []          # [lonkka, polvi, vaihe, etu]
var _tail: Node3D
var _head: Node3D
var _wheels: Array[Node3D] = []
var _driver: Node3D
var _tsar: Node3D
var _ajaja_istuu := false      # ajaja sovitettu penkille (_istuta), kädet ohjaksille
var _dh: Node3D                # ajajan pidike (kiesien kehyksessä)
var _reins: Array[MeshInstance3D] = []
var _ohjasote: Array[Dictionary] = []  # vasen ja oikea ote ohjaksesta (Ote.solve)
var _ohjaspaa: Array[Node3D] = []      # ohjaksen osa nyrkin läpi ja peukalon yli roikkuva pää (+Y = peukalon puoli)
var _obst: Array = []          # {kind, z, x, r, node, hit}
var _zones: Array = []         # {kind: "kura"/"silta", z0, z1, told}
var _phase := "alku"           # alku, ajo, kaatui, perilla, loppu
var _pt := 0.0
var _t := 0.0
var _s := 0.0
var _x := 0.0
var _xv := 0.0
var _v := 0.0
var _tilt := 0.0
var _roll := 0.0               # näytetty kallistus (rad)
var _bounce := 0.0
var _trot := 0.0
var _comfort := 1.0
var _loss := {}                # mukavuuden menetykset syittäin: osuma, oja, silta, vauhti
var _hits := 0
var _time := 0.0
var _tipped := false
var _narr := ""
var _narr_t := 0.0
var _pace_cd := 0.0
var _done := false
var _cam_fixed := false
var _cam_pose := Vector3(0, 3.6, 6.0)   # kamera kärryn takana (x, korkeus, etäisyys), lasketaan _frame_cam
var _shake := 0.0
var _dust: Array = []          # [node, ikä]
var _rng := RandomNumberGenerator.new()


var _kavio: AudioStreamPlayer


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 7
	_rng.seed = 1819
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
	_build_sky()
	_plan_obstacles()
	_build_scenery()
	_build_obstacles()
	_build_shore()
	_rig = Node3D.new()
	_stage.add_child(_rig)
	_build_horse()
	_build_cart()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 500.0
	_stage.add_child(_cam)
	_cam.current = true
	_frame_cam()
	var hud := CanvasLayer.new()
	hud.layer = 8
	add_child(hud)
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	hud.add_child(_hud)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	hud.add_child(_keys)
	_say("Vuosi 1819. Keisari Aleksanteri I on matkalla Oulujärven rantaan, ja postimestari antoi ohjakset sinulle.", 6.0)
	_sync(0.0)


# --- Apurit -----------------------------------------------------------------------------------------------------------

## Kanta, jonka Y-akseli osoittaa suuntaan dir (sylinterin akseli).
func _basis_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y).normalized())


## Kapeneva lieriö pisteestä a (säde r0) pisteeseen b (säde r1).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, segs := 10) -> MeshInstance3D:
	var mi := B.mesh(parent, B.cyl(r1, r0, a.distance_to(b), segs), (a + b) * 0.5, col)
	mi.basis = _basis_y(b - a)
	return mi


func _ball(parent: Node3D, pos: Vector3, radii: Vector3, col: Color, segs := 14) -> MeshInstance3D:
	var mi := B.mesh(parent, B.sphere(1.0, segs), pos, col)
	mi.scale = radii
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	return B.mesh(parent, B.boxm(size), pos, col, rot)


func _say(t: String, secs := 3.0) -> void:
	_narr = t
	_narr_t = secs


# --- Lavastus ---------------------------------------------------------------------------------------------------------

func _build_sky() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.22, 0.44, 0.8)
	sm.sky_horizon_color = Color(0.66, 0.8, 0.92)
	sm.ground_horizon_color = Color(0.45, 0.55, 0.4)
	sm.ground_bottom_color = Color(0.25, 0.35, 0.2)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.fog_light_color = Color(0.72, 0.8, 0.84)
	we.environment = env
	_stage.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 28, 0)  # valo kulkee menosuuntaan ja alas: kameraan päin olevat pinnat valossa
	sun.light_energy = 1.2
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	_stage.add_child(sun)


## Esteet ja vyöhykkeet siemenestä (sama rata joka kerta): kaksi kapulasiltaa, kolme kuraa ja niiden väliin kuoppia,
## kantoja ja kiviä. Jokaisen esterivin ohi pääsee: vapaa kaista jää aina.
func _plan_obstacles() -> void:
	_zones = [{"kind": "kura", "z0": 70.0, "z1": 79.0}, {"kind": "silta", "z0": 138.0, "z1": 144.5}, {"kind": "kura", "z0": 205.0, "z1": 214.0},
		{"kind": "silta", "z0": 286.0, "z1": 292.5}, {"kind": "kura", "z0": 345.0, "z1": 353.0}]
	var z := 26.0
	var lanes := [-1.5, -0.75, 0.0, 0.75, 1.5]
	while z < LEN - 34.0:
		var in_zone := false
		for zn: Dictionary in _zones:
			if z > float(zn.z0) - 9.0 and z < float(zn.z1) + 6.0:
				in_zone = true
		if in_zone:
			z += 4.0
			continue
		var roll := _rng.randf()
		var kind := "kuoppa" if roll < 0.56 else ("kanto" if roll < 0.8 else "kivi")
		var li := _rng.randi_range(0, 4)
		_obst.append({"kind": kind, "z": z, "x": float(lanes[li]) + _rng.randf_range(-0.12, 0.12), "r": float(KINDS[kind].r), "hit": false})
		if _rng.randf() < 0.38:  # pari: toinen este eri kaistalle niin, että väliin tai sivuun jää tilaa
			var lj := (li + (2 if _rng.randf() < 0.5 else 3)) % 5
			_obst.append({"kind": "kuoppa", "z": z + _rng.randf_range(-0.6, 0.6), "x": float(lanes[lj]), "r": float(KINDS.kuoppa.r), "hit": false})
		z += _rng.randf_range(9.5, 13.5) - minf(2.0, z / 200.0)


func _zone_at(s: float) -> String:
	for zn: Dictionary in _zones:
		if s >= float(zn.z0) and s <= float(zn.z1):
			return zn.kind
	return ""


func _build_scenery() -> void:
	var bt := B.Batch.new()
	var box := B.boxm(Vector3.ONE)
	var cyl := B.cyl(1.0, 1.0, 1.0, 8)
	var cone := B.cyl(0.0, 1.0, 1.0, 9)
	var sph := B.sphere(1.0, 8)
	var slab := func(x0: float, x1: float, z0: float, z1: float, y: float, col: Color) -> void:
		bt.add(box, Transform3D(Basis.from_scale(Vector3(x1 - x0, 0.2, z1 - z0)), Vector3((x0 + x1) / 2.0, y - 0.1, -(z0 + z1) / 2.0)), col)
	# Metsänpohja, tie, pyöränurat, keskinurmi ja ojat. Sillan kohdalla tie on poikki (puro).
	slab.call(-90.0, 90.0, -40.0, LEN - 2.0, 0.0, Color(0.2, 0.3, 0.13))
	var cuts: Array = [[-40.0, 0.0]]
	for zn: Dictionary in _zones:
		if zn.kind == "silta":
			cuts[cuts.size() - 1][1] = float(zn.z0)
			cuts.append([float(zn.z1), 0.0])
	cuts[cuts.size() - 1][1] = LEN + 4.0
	for c: Array in cuts:
		slab.call(-ROAD_HALF, ROAD_HALF, c[0], c[1], 0.012, Color(0.62, 0.52, 0.36))
		for sx: float in [-1.0, 1.0]:
			slab.call(sx * 0.65 - 0.2, sx * 0.65 + 0.2, c[0], c[1], 0.018, Color(0.5, 0.41, 0.28))
			slab.call(sx * 2.9 - 0.55, sx * 2.9 + 0.55, c[0], c[1], 0.008, Color(0.13, 0.2, 0.09))
	var z := -30.0
	while z < LEN - 6.0:
		var ln := _rng.randf_range(0.6, 2.2)
		if _zone_at(z) == "" and _zone_at(z + ln) == "":
			var gw := _rng.randf_range(0.1, 0.17)
			slab.call(-gw, gw, z, z + ln, 0.024, Color(0.42, 0.46, 0.24))
		z += ln + _rng.randf_range(0.3, 1.6)
	# Tien reunan heinätupot ja kivet.
	for i in 520:
		var sz := _rng.randf_range(-30.0, LEN - 4.0)
		var sx := (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(ROAD_HALF + 0.05, 4.2)
		if i % 9 == 0:
			var r := _rng.randf_range(0.15, 0.4)
			bt.add(sph, Transform3D(Basis.from_scale(Vector3(r, r * 0.6, r * 0.9)), Vector3(sx * 1.3, r * 0.2, -sz)), Color(0.47, 0.46, 0.44))
		else:
			var hh := _rng.randf_range(0.15, 0.4)
			bt.add(cone, Transform3D(Basis.from_scale(Vector3(0.12, hh, 0.12)), Vector3(sx, hh / 2.0, -sz)), Color(0.34, 0.47, 0.17).lerp(Color(0.5, 0.52, 0.2), _rng.randf()))
	# Metsä: kuusia, mäntyjä ja koivuja tien molemmin puolin; lähimmät rungot 7,2 m tien keskeltä.
	for i in 620:
		var tz := _rng.randf_range(-36.0, LEN + 2.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var tx := side * (7.2 + pow(_rng.randf(), 1.6) * 34.0)  # latvus (säde enintään 2,5 m) ei ulotu tien ja kameran väliin
		if tz > LEN - 26.0 and absf(tx) < 16.0:
			continue  # rannan aukea
		var p := Vector3(tx, 0, -tz)
		var kind := _rng.randf()
		var k := _rng.randf_range(0.75, 1.3)
		if kind < 0.45:  # kuusi
			var h := 9.0 * k
			bt.add(cyl, Transform3D(Basis.from_scale(Vector3(0.14 * k, h * 0.3, 0.14 * k)), p + Vector3(0, h * 0.15, 0)), Color(0.3, 0.22, 0.15))
			for c in 4:
				var cr := (1.9 - c * 0.4) * k
				var ch := h * 0.34
				bt.add(cone, Transform3D(Basis.from_scale(Vector3(cr, ch, cr)), p + Vector3(0, h * (0.26 + c * 0.19) + ch * 0.5 - 1.0, 0)),
					Color(0.1, 0.24, 0.12).lerp(Color(0.14, 0.3, 0.13), _rng.randf()))
		elif kind < 0.8:  # mänty
			var h := 12.0 * k
			bt.add(cyl, Transform3D(Basis.from_scale(Vector3(0.17 * k, h * 0.5, 0.17 * k)), p + Vector3(0, h * 0.25, 0)), Color(0.36, 0.27, 0.2))
			bt.add(cyl, Transform3D(Basis.from_scale(Vector3(0.13 * k, h * 0.4, 0.13 * k)), p + Vector3(0, h * 0.7, 0)), Color(0.66, 0.38, 0.2))
			for c in 3:
				var cr := _rng.randf_range(1.3, 2.0) * k
				bt.add(sph, Transform3D(Basis.from_scale(Vector3(cr, cr * 0.55, cr)), p + Vector3(_rng.randf_range(-0.8, 0.8), h * (0.84 + c * 0.07), _rng.randf_range(-0.8, 0.8))),
					Color(0.16, 0.32, 0.16).lerp(Color(0.2, 0.37, 0.17), _rng.randf()))
		else:  # koivu
			var h := 8.0 * k
			bt.add(cyl, Transform3D(Basis.from_scale(Vector3(0.09 * k, h * 0.8, 0.09 * k)), p + Vector3(0, h * 0.4, 0)), Color(0.9, 0.9, 0.86))
			for m in 4:
				bt.add(box, Transform3D(Basis.from_scale(Vector3(0.2 * k, 0.06, 0.2 * k)), p + Vector3(0, 0.6 + m * h * 0.16, 0)), Color(0.15, 0.14, 0.13))
			for c in 4:
				var cr := _rng.randf_range(0.9, 1.5) * k
				bt.add(sph, Transform3D(Basis.from_scale(Vector3(cr, cr * 0.9, cr)), p + Vector3(_rng.randf_range(-0.9, 0.9), h * (0.68 + c * 0.1), _rng.randf_range(-0.9, 0.9))),
					Color(0.36, 0.55, 0.2).lerp(Color(0.45, 0.62, 0.24), _rng.randf()))
	# Virstanpylväät (punamullattu tolppa ja valkea pää) 100 m:n välein tien oikealla puolella.
	for m in 5:
		var mz := 20.0 + m * 100.0
		bt.add(box, Transform3D(Basis.from_scale(Vector3(0.16, 1.3, 0.16)), Vector3(3.4, 0.65, -mz)), Color(0.55, 0.16, 0.1))
		bt.add(box, Transform3D(Basis.from_scale(Vector3(0.2, 0.22, 0.2)), Vector3(3.4, 1.4, -mz)), Color(0.92, 0.9, 0.84))
	# Riukuaita ja harmaa heinälato aukean laidalla (z 235–265 vasemmalla).
	for k in 12:
		var fz := 236.0 + k * 2.5
		for sd: float in [-0.18, 0.18]:
			bt.add(cyl, Transform3D(Basis.from_euler(Vector3(0, 0, sd * 0.6)) * Basis.from_scale(Vector3(0.03, 1.5, 0.03)), Vector3(-4.4 + sd, 0.75, -fz)), Color(0.5, 0.48, 0.44))
		for r in 4:
			bt.add(cyl, Transform3D(Basis.from_euler(Vector3(deg_to_rad(80.0), 0, 0)) * Basis.from_scale(Vector3(0.028, 3.4, 0.028)), Vector3(-4.4, 0.35 + r * 0.28, -fz - 1.0)), Color(0.55, 0.53, 0.48))
	for r in 9:
		bt.add(box, Transform3D(Basis.from_scale(Vector3(5.0, 0.26, 4.0)), Vector3(-12.0, 0.2 + r * 0.27, -252.0)), Color(0.5, 0.47, 0.43) if r % 2 == 0 else Color(0.45, 0.42, 0.38))
	for sd: float in [-1.0, 1.0]:
		bt.add(box, Transform3D(Basis.from_euler(Vector3(0, 0, sd * deg_to_rad(32.0))) * Basis.from_scale(Vector3(3.3, 0.1, 4.6)), Vector3(-12.0 + sd * 1.35, 3.35, -252.0)), Color(0.4, 0.38, 0.35))
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	_stage.add_child(mi)
	# Kansaa tien varressa aukealla: kolme kyläläistä hattu kourassa, kumarassa.
	var folk := [[Vector3(-3.5, 0, -243.0), Color(0.45, 0.43, 0.4), false], [Vector3(-3.7, 0, -244.4), Color(0.3, 0.33, 0.45), true], [Vector3(3.6, 0, -247.0), Color(0.4, 0.33, 0.25), false]]
	for f: Array in folk:
		_bystander(f[0], f[1], f[2], true)


## Tien varren katsoja: kasvot tielle, kumarrus (selkä eteen) ja hattu kädessä.
func _bystander(at: Vector3, col: Color, female: bool, bow: bool) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation.y = B.yaw_to(Vector3(-signf(at.x), 0, 0.35))
	_stage.add_child(holder)
	var look := {"model": "female" if female else "male", "shirt": col, "pants": col.darkened(0.25), "shoes": Color(0.2, 0.14, 0.1), "stripes": false,
		"hair": "Hair_Buns" if female else "Hair_SimpleParted", "hair_color": Color(0.5, 0.38, 0.22), "mpfb_shirt": "long", "mpfb_pants": "long"}
	if female:
		look["skirt"] = col.darkened(0.15)
		look["skirt_long"] = true
	var c: Node3D = Looks.make(holder, look)
	c.play("Idle", 0.0)
	if bow:
		c.set_override("spine_01", Vector3.RIGHT, -0.3)
		c.set_override("spine_02", Vector3.RIGHT, -0.22)
		c.set_override("neck_01", Vector3.RIGHT, -0.15)
	return c


func _build_obstacles() -> void:
	for o: Dictionary in _obst:
		var n := Node3D.new()
		n.position = Vector3(o.x, 0, -float(o.z))
		n.rotation.y = _rng.randf() * TAU
		_stage.add_child(n)
		o["node"] = n
		var r := float(o.r)
		match String(o.kind):
			"kuoppa":
				# Kuoppa: vaalea reunavalli, tumma monttu ja vesi pohjalla.
				_ball(n, Vector3(0, 0.0, 0), Vector3(r * 1.35, 0.05, r * 1.2), Color(0.72, 0.62, 0.44))
				_ball(n, Vector3(0, 0.03, 0), Vector3(r * 1.05, 0.035, r * 0.92), Color(0.2, 0.14, 0.08))
				var w := _ball(n, Vector3(r * 0.1, 0.05, 0), Vector3(r * 0.62, 0.02, r * 0.5), Color(0.3, 0.4, 0.5))
				var wm := B.mat(Color(0.33, 0.44, 0.55))
				wm.roughness = 0.1
				wm.metallic = 0.3
				w.material_override = wm
			"kanto":
				B.mesh(n, B.cyl(r * 0.86, r, 0.42, 12), Vector3(0, 0.21, 0), Color(0.33, 0.25, 0.17))
				B.mesh(n, B.cyl(r * 0.84, r * 0.84, 0.02, 12), Vector3(0, 0.425, 0), Color(0.78, 0.64, 0.42))
				B.mesh(n, B.cyl(r * 0.5, r * 0.5, 0.022, 12), Vector3(0, 0.427, 0), Color(0.66, 0.52, 0.33))
				B.mesh(n, B.cyl(r * 0.2, r * 0.2, 0.024, 10), Vector3(0, 0.429, 0), Color(0.5, 0.38, 0.24))
				for k in 4:
					var a := k * TAU / 4.0 + 0.4
					_limb(n, Vector3(cos(a) * r * 0.7, 0.16, sin(a) * r * 0.7), Vector3(cos(a) * r * 1.7, 0.0, sin(a) * r * 1.7), 0.08, 0.035, Color(0.3, 0.22, 0.15), 6)
			"kivi":
				_ball(n, Vector3(0, 0.1, 0), Vector3(r, r * 0.72, r * 0.86), Color(0.5, 0.5, 0.48), 10)
				_ball(n, Vector3(r * 0.7, 0.03, r * 0.4), Vector3(r * 0.4, r * 0.3, r * 0.36), Color(0.44, 0.44, 0.42), 8)
				_ball(n, Vector3(-r * 0.2, r * 0.6, 0.05), Vector3(r * 0.5, r * 0.2, r * 0.45), Color(0.42, 0.5, 0.3), 8)  # sammal
	for zn: Dictionary in _zones:
		var z0 := float(zn.z0)
		var z1 := float(zn.z1)
		var zc := -(z0 + z1) / 2.0
		if zn.kind == "kura":
			# Kura: märkä tumma kaistale koko tien leveydeltä, lätäköt ja uponneet pyöränurat.
			_box(_stage, Vector3(ROAD_HALF * 2.0 + 0.3, 0.03, z1 - z0), Vector3(0, 0.022, zc), Color(0.27, 0.19, 0.11))
			for k in 7:
				var pw := _ball(_stage, Vector3(_rng.randf_range(-1.8, 1.8), 0.04, -_rng.randf_range(z0 + 0.6, z1 - 0.6)),
					Vector3(_rng.randf_range(0.3, 0.7), 0.012, _rng.randf_range(0.25, 0.5)), Color(0.36, 0.33, 0.28))
				var pm := B.mat(Color(0.4, 0.38, 0.33))
				pm.roughness = 0.08
				pm.metallic = 0.25
				pw.material_override = pm
			for sx: float in [-0.65, 0.65]:
				_box(_stage, Vector3(0.26, 0.012, z1 - z0 - 0.4), Vector3(sx, 0.04, zc), Color(0.18, 0.12, 0.07))
		else:
			# Kapulasilta puron yli: puro, penkat, kantavat hirret, poikittaiset kapulat ja matalat reunapuut.
			var water := _box(_stage, Vector3(180.0, 0.05, z1 - z0 - 1.6), Vector3(0, -0.28, zc), Color(0.22, 0.36, 0.48))
			var wm := B.mat(Color(0.24, 0.38, 0.5))
			wm.roughness = 0.1
			wm.metallic = 0.3
			water.material_override = wm
			for sz: float in [-1.0, 1.0]:
				_box(_stage, Vector3(180.0, 0.5, 0.9), Vector3(0, -0.2, zc + sz * (z1 - z0 - 0.7) / 2.0), Color(0.26, 0.3, 0.14), Vector3(sz * -28.0, 0, 0))
			_box(_stage, Vector3(180.0, 0.4, z1 - z0 + 0.4), Vector3(0, -0.62, zc), Color(0.16, 0.2, 0.12))
			for sx: float in [-1.6, 0.0, 1.6]:
				_limb(_stage, Vector3(sx, -0.12, -z0 + 0.5), Vector3(sx, -0.12, -z1 - 0.5), 0.13, 0.13, Color(0.36, 0.28, 0.2), 8)
			var n := int((z1 - z0) / 0.2)
			for k in n:
				var kz := -z0 - 0.1 - k * 0.2
				var lg := _limb(_stage, Vector3(-ROAD_HALF - 0.1 + (0.08 if k % 3 == 0 else 0.0), 0.0, kz), Vector3(ROAD_HALF + 0.1 - (0.1 if k % 4 == 0 else 0.0), 0.0, kz), 0.095, 0.085,
					Color(0.56, 0.47, 0.36) if k % 2 == 0 else Color(0.5, 0.42, 0.32), 8)
				lg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sx: float in [-1.0, 1.0]:
				_limb(_stage, Vector3(sx * (ROAD_HALF - 0.05), 0.14, -z0), Vector3(sx * (ROAD_HALF - 0.05), 0.14, -z1), 0.08, 0.08, Color(0.4, 0.32, 0.23), 8)


## Oulujärven ranta: hiekka, vesi, laituri, pitkä tervavene ja vastaanottajat.
func _build_shore() -> void:
	_box(_stage, Vector3(180.0, 0.2, 14.0), Vector3(0, -0.085, -(LEN + 3.0)), Color(0.78, 0.7, 0.5))
	var water := _box(_stage, Vector3(900.0, 0.1, 500.0), Vector3(0, -0.12, -(LEN + 258.0)), Color(0.22, 0.4, 0.58))
	var wm := B.mat(Color(0.24, 0.42, 0.6))
	wm.roughness = 0.12
	wm.metallic = 0.25
	water.material_override = wm
	# Laituri tien jatkeena.
	var z0 := LEN + 6.0
	for k in 20:
		_box(_stage, Vector3(2.4, 0.06, 0.42), Vector3(0, 0.32, -(z0 + k * 0.45)), Color(0.6, 0.52, 0.4) if k % 2 == 0 else Color(0.55, 0.47, 0.36))
	for k in 4:
		for sx: float in [-1.1, 1.1]:
			B.mesh(_stage, B.cyl(0.09, 0.09, 1.2, 8), Vector3(sx, -0.1, -(z0 + 0.5 + k * 2.7)), Color(0.36, 0.3, 0.22))
	# Tervavene laiturin vieressä: pitkä, kapea ja tervattu, keula ja perä nousevat.
	var boat := Node3D.new()
	boat.position = Vector3(2.9, 0.0, -(z0 + 4.5))
	_stage.add_child(boat)
	_ball(boat, Vector3(0, 0.05, 0), Vector3(0.75, 0.42, 5.2), Color(0.2, 0.13, 0.08), 16)
	_ball(boat, Vector3(0, 0.2, 0), Vector3(0.62, 0.3, 4.9), Color(0.33, 0.24, 0.15), 16)
	for k in 5:
		_box(boat, Vector3(1.15, 0.04, 0.22), Vector3(0, 0.36, -3.0 + k * 1.5), Color(0.5, 0.4, 0.27))
	for sd: float in [-1.0, 1.0]:
		_limb(boat, Vector3(sd * 0.3, 0.42, 1.0), Vector3(sd * 2.3, 0.1, 1.6), 0.03, 0.025, Color(0.55, 0.45, 0.3), 6)  # airot
	# Vastaanottajat rannalla: nimismies ja kaksi soutajaa, kumarassa tien molemmin puolin.
	_bystander(Vector3(-3.0, 0, -(LEN - 6.0)), Color(0.12, 0.14, 0.25), false, true)
	_bystander(Vector3(3.1, 0, -(LEN - 4.5)), Color(0.5, 0.47, 0.42), false, true)
	_bystander(Vector3(3.3, 0, -(LEN - 2.8)), Color(0.42, 0.36, 0.28), false, true)


# --- Hevonen ----------------------------------------------------------------------------------------------------------

## Suomenhevonen (rautias, liinaharja) umpinaisista paloista; origo maassa rungon keskikohdan alla, katse -Z.
## Jalat: lonkka- ja polvinivel solmuina (ravi animoidaan _sync:ssä). Valjaat: länget, luokki, aisat, mahavyö ja suitset.
func _build_horse() -> void:
	_horse = Node3D.new()
	_horse.position = Vector3(0, 0, -HORSE_Z)
	_rig.add_child(_horse)
	var h := _horse
	_ball(h, Vector3(0, 1.15, 0.0), Vector3(0.31, 0.34, 0.76), CHESTNUT, 16)
	_ball(h, Vector3(0, 1.17, -0.5), Vector3(0.3, 0.36, 0.34), CHESTNUT, 14)
	_ball(h, Vector3(0, 1.2, 0.48), Vector3(0.33, 0.36, 0.38), CHESTNUT, 14)
	_limb(h, Vector3(0, 1.28, -0.66), Vector3(0, 1.86, -1.12), 0.21, 0.13, CHESTNUT, 12)
	# Pää omana solmunaan (nyökkää ravin tahdissa): kallo, turpa, korvat, silmät, läsi ja otsatukka.
	_head = Node3D.new()
	_head.position = Vector3(0, 1.88, -1.1)
	h.add_child(_head)
	_limb(_head, Vector3(0, 0.02, 0.0), Vector3(0, -0.3, -0.42), 0.14, 0.085, CHESTNUT, 12)
	_ball(_head, Vector3(0, 0.02, 0.02), Vector3(0.14, 0.15, 0.16), CHESTNUT, 12)
	_ball(_head, Vector3(0, -0.31, -0.43), Vector3(0.088, 0.085, 0.1), CHESTNUT.darkened(0.25), 10)
	_box(_head, Vector3(0.05, 0.02, 0.34), Vector3(0, -0.075, -0.2), Color(0.95, 0.93, 0.88), Vector3(-36.0, 0, 0))  # läsi
	for sd: float in [-1.0, 1.0]:
		B.mesh(_head, B.cyl(0.0, 0.04, 0.13, 8), Vector3(sd * 0.075, 0.19, 0.05), CHESTNUT, Vector3(-8.0, 0, sd * -12.0))
		_ball(_head, Vector3(sd * 0.115, -0.03, -0.12), Vector3(0.026, 0.03, 0.03), Color(0.06, 0.04, 0.03), 8)
		_ball(_head, Vector3(sd * 0.04, -0.34, -0.5), Vector3(0.016, 0.014, 0.014), Color(0.08, 0.05, 0.04), 6)  # sieraimet
	_ball(_head, Vector3(0, 0.1, -0.1), Vector3(0.05, 0.05, 0.09), FLAXEN, 8)  # otsatukka
	# Suitset: turpahihna, poskihihnat ja niskahihna.
	var nb := MeshInstance3D.new()
	var nbm := TorusMesh.new()
	nbm.inner_radius = 0.095
	nbm.outer_radius = 0.115
	nb.mesh = nbm
	nb.material_override = B.mat(LEATHER)
	nb.position = Vector3(0, -0.2, -0.28)
	nb.rotation_degrees = Vector3(54.0, 0, 0)
	_head.add_child(nb)
	for sd: float in [-1.0, 1.0]:
		_limb(_head, Vector3(sd * 0.11, -0.2, -0.27), Vector3(sd * 0.14, 0.08, 0.04), 0.012, 0.012, LEATHER, 6)
	# Harja niskasta säkään ja häntä omana solmunaan.
	# Harja kaulan yläpintaa pitkin (kaulan akseli nousee 52° eteen; yläpinta on akselista säteen verran ylös-taakse)
	# ja valuu hieman oikealle.
	for k in 8:
		var t := k / 7.0
		var ax := Vector3(0, 1.28, -0.66).lerp(Vector3(0, 1.86, -1.12), t)
		var rr := lerpf(0.21, 0.13, t)
		_box(h, Vector3(0.06, 0.07, 0.13), ax + Vector3(0, 0.62, 0.78) * (rr + 0.02), FLAXEN, Vector3(52.0, 0, 0))
		_box(h, Vector3(0.03, 0.14, 0.12), ax + Vector3(0, 0.62, 0.78) * (rr - 0.04) + Vector3(0.07, 0, 0), FLAXEN.darkened(0.06), Vector3(52.0, 0, 20.0))
	_tail = Node3D.new()
	_tail.position = Vector3(0, 1.4, 0.82)
	h.add_child(_tail)
	_limb(_tail, Vector3.ZERO, Vector3(0, -0.34, 0.2), 0.06, 0.075, FLAXEN, 8)
	_limb(_tail, Vector3(0, -0.34, 0.2), Vector3(0, -0.92, 0.26), 0.075, 0.03, FLAXEN, 8)
	# Jalat: [x, z, vaihe, etujalka]. Ravi: vastakkaiset parit samassa tahdissa.
	for l: Array in [[-0.2, -0.5, 0.0, true], [0.2, -0.5, PI, true], [-0.2, 0.52, PI, false], [0.2, 0.52, 0.0, false]]:
		var front: bool = l[3]
		var hip := Node3D.new()
		hip.position = Vector3(l[0], 1.02 if front else 1.06, l[1])
		h.add_child(hip)
		_limb(hip, Vector3.ZERO, Vector3(0, -0.5, 0), 0.105 if front else 0.13, 0.065, CHESTNUT, 10)
		_ball(hip, Vector3(0, 0.02, 0), Vector3(0.12, 0.2, 0.17) if front else Vector3(0.14, 0.24, 0.2), CHESTNUT, 10)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.5, 0)
		hip.add_child(knee)
		_ball(knee, Vector3.ZERO, Vector3(0.068, 0.068, 0.068), CHESTNUT, 8)
		_limb(knee, Vector3.ZERO, Vector3(0, -0.4, 0), 0.058, 0.048, CHESTNUT.darkened(0.12), 8)
		_ball(knee, Vector3(0, -0.4, 0.02), Vector3(0.06, 0.07, 0.075), FLAXEN, 8)  # vuohiskarvat
		B.mesh(knee, B.cyl(0.058, 0.072, 0.1, 10), Vector3(0, -0.47, -0.01), Color(0.16, 0.14, 0.12))
		_legs.append([hip, knee, float(l[2]), front])
	# Valjaat: länget kaulan tyvellä, mahavyö ja selkäremmi, luokki säkän yli ja aisakello.
	var col := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.24
	cm.outer_radius = 0.33
	col.mesh = cm
	col.material_override = B.mat(LEATHER)
	col.position = Vector3(0, 1.3, -0.68)
	col.rotation_degrees = Vector3(62.0, 0, 0)
	col.scale = Vector3(0.95, 1.0, 1.15)
	h.add_child(col)
	var girth := MeshInstance3D.new()
	var gm := TorusMesh.new()
	gm.inner_radius = 0.325
	gm.outer_radius = 0.36
	girth.mesh = gm
	girth.material_override = B.mat(LEATHER)
	girth.position = Vector3(0, 1.15, -0.2)
	girth.rotation_degrees = Vector3(90.0, 0, 0)
	girth.scale = Vector3(0.95, 1.6, 1.02)
	h.add_child(girth)
	_box(h, Vector3(0.3, 0.05, 0.22), Vector3(0, 1.5, -0.2), Color(0.5, 0.12, 0.1))  # selusta
	var prev := Vector3.ZERO
	for k in 13:
		var a := PI * k / 12.0
		var p := Vector3(cos(a) * 0.47, 1.12 + sin(a) * 0.98, -0.66)
		if k > 0:
			_limb(h, prev, p, 0.034, 0.034, Color(0.62, 0.16, 0.1) if k % 2 == 0 else Color(0.8, 0.62, 0.2), 8)
		prev = p
	_ball(h, Vector3(0, 1.97, -0.66), Vector3(0.055, 0.065, 0.055), Color(0.78, 0.62, 0.22), 8)  # aisakello
	# Aisat kiesien keulasta luokin tyveen (hevosen kehyksessä kiesien keula on z = HORSE_Z - 0.75).
	for sd: float in [-1.0, 1.0]:
		_limb(h, Vector3(sd * 0.47, 1.12, -0.66), Vector3(sd * 0.5, 0.95, HORSE_Z - 0.7), 0.035, 0.04, Color(0.42, 0.3, 0.18), 8)
		_limb(h, Vector3(sd * 0.36, 1.2, -0.3), Vector3(sd * 0.48, 1.08, -0.3), 0.015, 0.015, LEATHER, 6)
	for i in 2:
		var r := B.mesh(_rig, B.cyl(OHJAS_R, OHJAS_R, 1.0, 8), Vector3.ZERO, LEATHER)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_reins.append(r)


# --- Kiesit ja matkustajat --------------------------------------------------------------------------------------------

func _wheel(at: Vector3) -> Node3D:
	var w := Node3D.new()
	w.position = at
	_cart.add_child(w)
	var red := Color(0.6, 0.16, 0.1)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = WHEEL_R - 0.075
	tm.outer_radius = WHEEL_R
	tm.rings = 32
	rim.mesh = tm
	rim.material_override = B.mat(red)
	rim.rotation_degrees = Vector3(0, 0, 90.0)
	rim.scale = Vector3(1.0, 1.5, 1.0)
	w.add_child(rim)
	var tyre := MeshInstance3D.new()
	var ty := TorusMesh.new()
	ty.inner_radius = WHEEL_R - 0.012
	ty.outer_radius = WHEEL_R + 0.012
	ty.rings = 32
	tyre.mesh = ty
	tyre.material_override = B.mat(Color(0.2, 0.2, 0.21))
	tyre.rotation_degrees = Vector3(0, 0, 90.0)
	tyre.scale = Vector3(1.0, 2.2, 1.0)
	w.add_child(tyre)
	B.mesh(w, B.cyl(0.085, 0.085, 0.2, 12), Vector3.ZERO, red.darkened(0.2), Vector3(0, 0, 90.0))
	B.mesh(w, B.cyl(0.04, 0.04, 0.24, 8), Vector3.ZERO, Color(0.2, 0.2, 0.21), Vector3(0, 0, 90.0))
	for k in 10:
		var a := k * TAU / 10.0
		_box(w, Vector3(0.035, WHEEL_R - 0.14, 0.045), Vector3(0, cos(a), sin(a)) * (WHEEL_R * 0.5), red, Vector3(rad_to_deg(a), 0, 0))
	return w


## Kahden hengen kiesit: punaiset puolapyörät, vihreä kori kultaraidoin, punainen istuintyyny ja matka-arkku takana.
## Origo maassa akselin keskellä. Istujat: ajaja vasemmalla (x -0,28), keisari oikealla.
func _build_cart() -> void:
	_cart = Node3D.new()
	_rig.add_child(_cart)
	var green := Color(0.1, 0.22, 0.15)
	var gold := Color(0.8, 0.64, 0.22)
	for sd: float in [-1.0, 1.0]:
		_wheels.append(_wheel(Vector3(sd * WHEEL_X, WHEEL_R, 0)))
	_limb(_cart, Vector3(-WHEEL_X, WHEEL_R, 0), Vector3(WHEEL_X, WHEEL_R, 0), 0.04, 0.04, Color(0.2, 0.2, 0.21), 8)
	for sd: float in [-1.0, 1.0]:  # jouset akselilta korin alle
		_limb(_cart, Vector3(sd * 0.45, WHEEL_R, 0), Vector3(sd * 0.45, 0.7, -0.35), 0.022, 0.022, Color(0.22, 0.22, 0.23), 6)
		_limb(_cart, Vector3(sd * 0.45, WHEEL_R, 0), Vector3(sd * 0.45, 0.7, 0.35), 0.022, 0.022, Color(0.22, 0.22, 0.23), 6)
	_box(_cart, Vector3(1.16, 0.05, 1.36), Vector3(0, 0.72, -0.1), green.darkened(0.2))                # pohja (yläpinta 0,745)
	for sd: float in [-1.0, 1.0]:
		_box(_cart, Vector3(0.04, 0.42, 1.36), Vector3(sd * 0.58, 0.95, -0.1), green)
		_box(_cart, Vector3(0.012, 0.03, 1.3), Vector3(sd * 0.603, 1.1, -0.1), gold)
		_box(_cart, Vector3(0.012, 0.03, 1.3), Vector3(sd * 0.603, 0.8, -0.1), gold)
		_box(_cart, Vector3(0.05, 0.05, 0.5), Vector3(sd * 0.58, 1.36, 0.36), green.darkened(0.15), Vector3(-18.0, 0, 0))  # käsinoja
	_box(_cart, Vector3(1.16, 0.5, 0.04), Vector3(0, 0.98, 0.58), green)
	_box(_cart, Vector3(1.1, 0.03, 0.012), Vector3(0, 1.12, 0.605), gold)
	_box(_cart, Vector3(1.16, 0.5, 0.04), Vector3(0, 0.99, -0.8), green, Vector3(-14.0, 0, 0))           # keulalauta (yläreuna eteen, -Z)
	_box(_cart, Vector3(1.1, 0.03, 0.012), Vector3(0, 1.16, -0.87), gold, Vector3(-14.0, 0, 0))
	_box(_cart, Vector3(1.1, 0.4, 0.44), Vector3(0, 0.945, 0.3), green.darkened(0.1))                   # istuinlaatikko
	_box(_cart, Vector3(1.06, 0.05, 0.42), Vector3(0, SEAT_Y - 0.025, 0.3), Color(0.55, 0.1, 0.12))     # tyyny (yläpinta SEAT_Y)
	_box(_cart, Vector3(1.12, 0.5, 0.06), Vector3(0, 1.45, 0.56), green, Vector3(NOJA, 0, 0))          # selkänoja (yläreuna taakse, +Z)
	_box(_cart, Vector3(1.0, 0.36, 0.03), Vector3(0, 1.45, 0.525), Color(0.55, 0.1, 0.12), Vector3(NOJA, 0, 0))
	_box(_cart, Vector3(0.72, 0.3, 0.36), Vector3(0, 0.9, 0.8), Color(0.36, 0.24, 0.14))                # matka-arkku
	for sx: float in [-0.22, 0.22]:
		_box(_cart, Vector3(0.05, 0.31, 0.37), Vector3(sx, 0.9, 0.8), LEATHER)
	_box(_cart, Vector3(0.74, 0.03, 0.38), Vector3(0, 1.06, 0.8), Color(0.3, 0.2, 0.12))
	# Ajaja: pelaaja omana itsenään (tukka ja vartalo Looks.PLAYER) kyytimiehen harmaassa sarkatakissa ja huopahatussa.
	_dh = Node3D.new()
	_dh.position = Vector3(-0.28, SEAT_Y - 0.45, 0.28)
	_cart.add_child(_dh)
	_driver = Looks.make(_dh, {"model": "male", "shirt": Color(0.5, 0.48, 0.44), "pants": Color(0.34, 0.32, 0.29), "shoes": Color(0.14, 0.1, 0.07),
		"hair": Looks.PLAYER.hair, "hair_color": Looks.PLAYER_HAIR, "height": Looks.PLAYER.height, "belly": Looks.PLAYER.belly, "sag": Looks.PLAYER.sag,
		"bulk": Looks.PLAYER.bulk, "shoulders": Looks.PLAYER.shoulders, "stripes": false, "mpfb_shirt": "long", "mpfb_pants": "long"})
	_driver.play("Sitting_Idle", 0.0)
	Looks.add_felt_hat(_driver, Color(0.24, 0.21, 0.18))
	for lr: String in ["_l", "_r"]:
		var ote := {"sivuava": true}
		var grip: Dictionary = Ote.solve(_driver, lr, OHJAS_R, ote, Ote.fit(_driver, lr, OHJAS_R, ote))
		_driver.set_grip(lr, grip.rots)
		_ohjasote.append(grip)
		# Ohjas kulkee nyrkin läpi pikkurillin puolelta peukalon yli, ja pää roikkuu nyrkin edessä.
		var paa := Node3D.new()
		_driver.add_child(paa)
		var sis := -0.02 if lr == "_r" else 0.02
		var kaari := Curve3D.new()
		kaari.bake_interval = 0.012
		kaari.add_point(Vector3(0, NYRKKI - 0.004, 0), Vector3.ZERO, Vector3(0, 0.03, 0))
		kaari.add_point(Vector3(sis, NYRKKI - 0.004, -0.055), Vector3(0, 0.03, 0.004), Vector3(0, -0.05, -0.006))
		kaari.add_point(Vector3(sis * 1.6, -0.17, -0.048), Vector3(0, 0.06, -0.012))
		var prev := Vector3(0, -NYRKKI, 0)
		for q: Vector3 in kaari.get_baked_points():
			_limb(paa, prev, q, OHJAS_R, OHJAS_R, LEATHER, 8)
			_ball(paa, q, Vector3.ONE * OHJAS_R, LEATHER, 8)
			prev = q
		_ohjaspaa.append(paa)
	# Keisari: tummanvihreä univormu (kaulus, epoletit, napit ja olkanauha istumisen jälkeen, _istuta) ja kaksikolkka.
	var th := Node3D.new()
	th.position = Vector3(0.28, SEAT_Y - 0.45, 0.28)
	_cart.add_child(th)
	_tsar = Looks.make(th, {"model": "male", "shirt": KEISARIN_VIHREA, "pants": Color(0.93, 0.92, 0.88), "shoes": Color(0.06, 0.05, 0.05),
		"hair": "Hair_SimpleParted", "hair_color": Color(0.72, 0.56, 0.36), "height": 1.78, "stripes": false, "mpfb_shirt": "long", "mpfb_pants": "long"})
	_tsar.play("Sitting_Idle", 0.0)
	Lakit.kaksikolkka(_tsar)
	_istuta([[_driver, -0.3], [_tsar, 0.3]])


## Istujat kiesien penkille: lantio tyynylle, selkä nojaan, jalkapohjat pohjalautaan ja kädet reisille (Pose.sit). Ajajan
## kädet siirtyvät sen jälkeen ohjaksille (_sync). Verkko paistetaan vasta muutaman ruudun kuluttua.
func _istuta(parit: Array) -> void:
	var osat := Seat.collect(_cart)
	var nb := Basis(Vector3.RIGHT, deg_to_rad(NOJA))
	for i in 7:
		await get_tree().process_frame
	for par: Array in parit:
		var paikka := Node3D.new()
		paikka.position.x = par[1]
		_cart.add_child(paikka)
		var omat := []
		for o: Array in osat:
			omat.append([paikka.transform.affine_inverse() * (o[0] as Transform3D), o[1], o[2]])
		Seat.spot(paikka, {"seat": Vector3(0, SEAT_Y, 0.3), "front": Vector3.FORWARD, "depth": 0.42, "width": 0.5, "solids": omat,
			"back": {"p": Vector3(0, 1.45, 0.51), "n": nb * Vector3.FORWARD}})
		Pose.sit(par[0], paikka, Pose.RENTO)
	_ajaja_istuu = true
	await get_tree().process_frame  # luiden kiinnitykset uuteen asentoon
	Univormu.keisari(_tsar, KEISARIN_VIHREA)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _done:
		return
	tick(delta)


func tick(delta: float) -> void:
	_t += delta
	_pt += delta
	_narr_t -= delta
	if not bot and not auto and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		quit()
		return
	match _phase:
		"alku":
			if _pt > 3.0 or (_pt > 0.6 and not auto and not bot and Input.is_action_just_pressed("interact")):
				start_drive()
		"ajo":
			_time += delta
			_drive(delta)
		"kaatui":
			_v = move_toward(_v, 0.0, 9.0 * delta)
			if _pt > 3.0:
				_phase = "loppu"
				_pt = 0.0
				Sfx.palaute("havio", -4.0)
		"perilla":
			_v = move_toward(_v, 0.0, 2.6 * delta)
			_s = minf(_s + _v * delta, LEN - 9.0)
			_xv = move_toward(_xv, 0.0, 3.0 * delta)
			_x = move_toward(_x, 0.0, 0.8 * delta)
			_tilt = move_toward(_tilt, 0.0, delta)
			if _pt > 4.0:
				_phase = "loppu"
				_pt = 0.0
				Sfx.palaute("voitto" if _comfort >= float(GRADES[1][0]) else "onnistuminen")
		"loppu":
			if (bot and _pt > 0.8) or (not bot and not auto and _pt > 1.0 and Input.is_action_just_pressed("interact")):
				_end(false)
				return
	_sync(delta)
	_kaviot()
	_update_keys()
	_hud.queue_redraw()


func start_drive() -> void:
	if _phase != "alku":
		return
	_phase = "ajo"
	_pt = 0.0
	_v = 2.0
	_say("Hevonen lähtee raviin. Väistä kuopat ja kannot ja pidä ravi tasaisena.", 4.5)
	Sfx.play("bell", -10.0, 1.3)


func _drive(delta: float) -> void:
	var steer := test_steer
	var gas := test_gas
	if bot:
		var bm := _bot()
		steer = bm.x
		gas = bm.y
	elif not auto:
		steer = Input.get_action_strength("right") - Input.get_action_strength("left")
		gas = Input.get_action_strength("forward") - Input.get_action_strength("back")
	# Vauhti: hoputus, pidätys, hevosen oma kiihdytys, kura.
	var zone := _zone_at(_s)
	var hz := _zone_at(_s + HORSE_Z)
	if gas > 0.1:
		_v += GAS * gas * delta
	elif gas < -0.1:
		_v += BRAKE * gas * delta
	else:
		_v += CREEP * delta
	if zone == "kura" or hz == "kura":
		_v -= MUD_DRAG * delta
	_v = clampf(_v, V_MIN, V_MAX)
	# Sivusuunta.
	var want := steer * (0.9 + 0.32 * _v)
	_xv = move_toward(_xv, want, 7.0 * delta)
	_x += _xv * delta
	if absf(_x) > X_MAX:
		_x = signf(_x) * X_MAX
		_xv = 0.0
	var prev := _s
	_s += _v * delta
	# Esteet: pyörä tai hevonen osuu, kun akseli (pyörät) tai hevonen ylittää esteen kohdan.
	for o: Dictionary in _obst:
		var oz := float(o.z)
		var info: Dictionary = KINDS[o.kind]
		if prev + HORSE_Z < oz and _s + HORSE_Z >= oz and o.kind != "kuoppa" and absf(_x - float(o.x)) < float(o.r) + 0.15:
			# Hevonen ei astu kannon tai kiven päälle: se pysähtyy kuin seinään.
			o.hit = true
			_hits += 1
			_v = minf(_v, 1.2)
			_lose("osuma", 0.1)
			_bounce = 0.05
			_shake = 0.25
			_say("Hevonen säikähti ja pysähtyi: tiellä oli %s." % ("kanto" if o.kind == "kanto" else "kivi"), 3.0)
			Sfx.play("grunt", -6.0)
		if prev < oz and _s >= oz and not bool(o.hit):
			for sd: float in [-1.0, 1.0]:
				if absf(_x + sd * WHEEL_X - float(o.x)) < float(o.r):
					o.hit = true
					_hits += 1
					var tv: Vector2 = info.tilt
					_tilt += sd * (tv.x + tv.y * _v)
					_lose("osuma", float(info.comfort))
					_bounce = 0.1 if o.kind == "kuoppa" else 0.16
					_shake = 0.3
					if o.kind != "kuoppa":
						_v *= 0.65
					_puff(Vector3(_x + sd * WHEEL_X, 0.1, -oz))
					_say("%s pyörä osui %s!" % ["Oikea" if sd > 0.0 else "Vasen", info.name], 2.5)
					Sfx.play("punch" if o.kind != "kuoppa" else "rattle", -5.0, 0.8)
					break
	# Ojan reuna kallistaa jatkuvasti.
	if absf(_x) > DITCH_X:
		_tilt += signf(_x) * 1.9 * delta * (absf(_x) - DITCH_X) / (X_MAX - DITCH_X)
		_lose("oja", 0.08 * delta)
		if _narr_t <= 0.0:
			_say("Pyörä on ojan reunalla!", 1.5)
	# Kapulasilta: kovaa ajettuna tärisee.
	if (zone == "silta" or hz == "silta") and _v > BRIDGE_V:
		_lose("silta", 0.07 * (_v - BRIDGE_V) * delta)
		_tilt += sin(_t * 31.0) * 1.6 * (_v - BRIDGE_V) * delta
		_shake = maxf(_shake, 0.15)
		_bounce = maxf(_bounce, 0.03)
		if _narr_t <= 0.0:
			_say("Kapulat hakkaavat pyöriä: hiljennä sillalla!", 1.5)
	# Liian kova vauhti mutkittelussa ja tasaisen ravin rajat.
	if _v > PACE.y:
		_tilt += steer * (_v - PACE.y) * 0.3 * delta
	_pace_cd -= delta
	if (_v < PACE.x or _v > PACE.y) and zone == "" and hz == "":
		_lose("vauhti", (0.03 if _v < PACE.x else 0.05 * (_v - PACE.y + 0.4)) * delta)
		if _pace_cd <= 0.0 and _narr_t <= 0.0:
			_pace_cd = 7.0
			_say("Keisari: \"Emmekö ehdi rantaan ennen iltaa?\"" if _v < PACE.x else "Keisari tarttuu laitaan: \"Hiljempaa, hyvä mies!\"", 3.0)
	# Vyöhykkeen varoitus ennalta.
	for zn: Dictionary in _zones:
		if not zn.has("told") and float(zn.z0) - _s < 24.0 and float(zn.z0) > _s:
			zn["told"] = true
			_say("Edessä kapulasilta: pidätä hevosta." if zn.kind == "silta" else "Edessä kuraa: hoputa, ettei vauhti hyydy.", 3.5)
	_tilt -= _tilt * TILT_DECAY * delta
	if absf(_tilt) >= 1.0:
		_tipped = true
		_phase = "kaatui"
		_pt = 0.0
		_tilt = signf(_tilt)
		_shake = 0.6
		_puff(Vector3(_x + signf(_tilt) * WHEEL_X, 0.2, -_s))
		_say("Kiesit kallistuivat nurin tien sivuun. Kyyti päättyi tähän.", 5.0)
		Sfx.play("body_fall", -3.0)
		return
	if _s >= LEN - 22.0:
		_phase = "perilla"
		_pt = 0.0
		_say("Oulujärvi! Keisari nousee seisomaan ja katsoo selälle. Vene odottaa laiturissa.", 5.0)
		Sfx.palaute("onnistuminen")


## Mukavuuden menetys syyn mukaan (tulosruutu ja testi).
func _lose(why: String, amount: float) -> void:
	var a := minf(amount, _comfort)
	_comfort -= a
	_loss[why] = float(_loss.get(why, 0.0)) + a


## Pölypilvi pyörän alta (osuma).
func _puff(at: Vector3) -> void:
	for k in 6:
		var p := _ball(_stage, at + Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, 0.2), _rng.randf_range(-0.2, 0.2)), Vector3.ONE * 0.06, Color(0.72, 0.63, 0.47), 6)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dm := StandardMaterial3D.new()
		dm.albedo_color = Color(0.74, 0.66, 0.5, 0.55)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		p.material_override = dm
		_dust.append([p, 0.0, Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf_range(0.5, 1.2), _rng.randf_range(-0.2, 0.9))])


## Tekoäly: valitsee sivupaikan lähimmän esterivin mukaan (seuraava rivi ratkaisee tasatilanteen) ja pitää ravin.
func _bot() -> Vector2:
	var ahead: Array = []
	for o: Dictionary in _obst:
		if float(o.z) - _s > -0.5 and float(o.z) - _s < 30.0:
			ahead.append(o)
	var z0 := float(ahead[0].z) if not ahead.is_empty() else 0.0
	var z1 := -1.0
	for o: Dictionary in ahead:
		if float(o.z) > z0 + 3.0 and z1 < 0.0:
			z1 = float(o.z)
	var best := _x
	var bc := INF
	for i in 25:
		var cx := -1.5 + i * 0.125
		var cost := absf(cx - _x) * 0.4 + absf(cx) * 0.05
		for o: Dictionary in ahead:
			var w := 100.0 if float(o.z) < z0 + 3.0 else (8.0 if z1 > 0.0 and float(o.z) < z1 + 3.0 else 0.0)
			if w == 0.0:
				continue
			var m := 0.22  # pelivara osumasäteen päälle
			for sd: float in [-1.0, 1.0]:
				var d := absf(cx + sd * WHEEL_X - float(o.x))
				if d < float(o.r) + m:
					cost += w * (1.0 + (float(o.r) + m - d))
			if o.kind != "kuoppa" and absf(cx - float(o.x)) < float(o.r) + 0.15 + m:
				cost += w * 2.0
		if cost < bc:
			bc = cost
			best = cx
	var target := 4.4
	for zn: Dictionary in _zones:
		if zn.kind == "silta" and _s + HORSE_Z > float(zn.z0) - 9.0 and _s < float(zn.z1) + 0.5:
			target = 3.2
		if zn.kind == "kura" and _s + HORSE_Z > float(zn.z0) and _s < float(zn.z1):
			target = 4.6
	var gas := 1.0 if _v < target - 0.15 else (-1.0 if _v > target + 0.15 else 0.0)
	return Vector2(clampf((best - _x) * 3.0, -1.0, 1.0), gas)


# --- Näkymä -----------------------------------------------------------------------------------------------------------

## Kaviot ja kärryt (silmukka): tahti ja voimakkuus vauhdin mukaan, hiljaa ennen ajoa ja sen jälkeen.
func _kaviot() -> void:
	if _kavio == null:
		_kavio = AudioStreamPlayer.new()
		_kavio.bus = "SFX"
		_kavio.stream = Sfx.stream("hevonen")
		add_child(_kavio)
	var ajaa := _phase == "ajo" and _v > 0.3
	if ajaa and not _kavio.playing:
		_kavio.play()
	_kavio.stream_paused = not ajaa
	_kavio.pitch_scale = clampf(remap(_v, V_MIN, V_MAX, 0.75, 1.3), 0.75, 1.3)
	_kavio.volume_db = remap(_v, V_MIN, V_MAX, -14.0, -5.0)


func _sync(delta: float) -> void:
	_rig.position = Vector3(_x, 0, -_s)
	_rig.rotation.y = -atan2(_xv, maxf(_v, 1.0)) * 0.8
	# Kallistus: kiesit kääntyvät alemman pyörän kosketuskohdan ympäri (pyörä pysyy maassa).
	var want := _tilt * deg_to_rad(15.0)
	if _phase == "kaatui":
		want = signf(_tilt) * deg_to_rad(minf(40.0, 15.0 + _pt * 70.0))
	_roll = lerpf(_roll, want, minf(1.0, 10.0 * delta)) if delta > 0.0 else want
	_bounce = maxf(0.0, _bounce - delta * 0.45)
	var sd := 1.0 if _roll >= 0.0 else -1.0
	var pw := Vector2(sd * WHEEL_X, 0.0)
	var off := pw - pw.rotated(-_roll)
	_cart.rotation.z = -_roll
	_cart.position = Vector3(off.x, off.y + _bounce * absf(sin(_t * 22.0)), 0)
	for w in _wheels:
		w.rotation.x -= _v * delta / WHEEL_R
	# Ravi: jalat pareittain, rungon ja pään nyökkäys, häntä huiskii.
	var k := clampf(_v / 4.5, 0.0, 1.25)
	_trot += _v * delta * TAU / 2.5
	for l: Array in _legs:
		var ph := _trot + float(l[2])
		var hip: Node3D = l[0]
		var knee: Node3D = l[1]
		var flex := maxf(0.0, cos(ph)) * k
		if bool(l[3]):
			hip.rotation.x = 0.42 * k * sin(ph)
			knee.rotation.x = -0.95 * flex
		else:
			hip.rotation.x = -0.12 + 0.4 * k * sin(ph)
			knee.rotation.x = 0.2 + 0.55 * flex
	_horse.position.y = 0.035 * k * absf(sin(_trot))
	_head.rotation.x = 0.05 * k * sin(_trot * 2.0)
	_tail.rotation.z = 0.25 * sin(_t * 2.3)
	_tail.rotation.x = -0.12 * k
	# Ajajan kädet ohjaksilla (IK hahmon kehyksessä), ohjakset käsistä kuolaimiin. Ohjaus vetää toista ohjasta.
	var pull := clampf(_xv / 2.5, -1.0, 1.0)
	for i in 2:
		var lr: String = ["_l", "_r"][i]
		var s2 := -1.0 if i == 0 else 1.0
		# Nyrkit vatsan edessä kyynärpäät koukussa, peukalo ylöspäin: matka olkapäästä jää käsivarren mittaa lyhyemmäksi.
		# p = ohjaksen kohta nyrkin keskellä, akseli = pikkurillistä peukaloon.
		var sh: Vector3 = _driver.bone_position("upperarm" + lr)
		var p := Vector3(s2 * 0.12, sh.y - 0.19 + (0.04 if s2 * pull > 0.2 else 0.0), sh.z - 0.465 + 0.08 * maxf(0.0, s2 * pull) + (0.04 if _v < 1.0 else 0.0))
		var akseli := Vector3(-s2 * 0.2, 1.0, -0.15).normalized()
		if _ajaja_istuu:
			var kt := Ote.kasi(_ohjasote[i], p, akseli, Vector3(-s2, 0, 0), Vector3(0, -0.2, -1))
			_driver.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kt.origin, sh + Vector3(s2 * 0.35, -0.5, 0.1))
			_driver.set_ik_orient("arm" + lr, kt.basis, 1.0)
		_ohjaspaa[i].visible = _ajaja_istuu
		_ohjaspaa[i].position = p
		_ohjaspaa[i].quaternion = Quaternion(Vector3.UP, akseli)
		var a: Vector3 = _cart.transform * (_dh.transform * (_driver.transform * (p - akseli * NYRKKI)))
		var b: Vector3 = _horse.transform * (_head.transform * Vector3(s2 * 0.1, -0.24, -0.33))
		var bs := _basis_y(b - a)
		bs.y *= a.distance_to(b)
		_reins[i].transform = Transform3D(bs, (a + b) * 0.5)
	# Pöly.
	for d: Array in _dust.duplicate():
		d[1] = float(d[1]) + delta
		var n: Node3D = d[0]
		n.position += (d[2] as Vector3) * delta
		n.scale = Vector3.ONE * (0.06 + float(d[1]) * 0.28)
		((n as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.55 * (1.0 - float(d[1]) / 0.6)
		if float(d[1]) > 0.6:
			n.queue_free()
			_dust.erase(d)
	_shake = maxf(0.0, _shake - delta)
	if not _cam_fixed:
		_place_cam()


## Kamera kärryn takana ja yläpuolella; seuraa sivusuuntaa vain osittain, jotta väistöliike näkyy tietä vasten.
func _place_cam() -> void:
	var base := Vector3(_x * 0.55, 0, -_s)
	var pos := base + Vector3(0, _cam_pose.y, _cam_pose.z)
	var tgt := base + Vector3(0, 0.9, -7.0)
	if _phase == "alku":
		# Esittely edestä sivulta: hevonen, kiesit ja matkustajat.
		var t := smoothstep(1.6, 3.0, _pt)
		pos = Vector3(-3.6, 2.0, -HORSE_Z - 4.2).lerp(pos, t)
		tgt = Vector3(0, 1.2, -1.4).lerp(tgt, t)
	if _shake > 0.0:
		pos += Vector3(sin(_t * 47.0), cos(_t * 53.0), 0) * 0.04 * _shake
	_cam.look_at_from_position(pos, tgt, Vector3.UP)


## Rajaus lasketaan: kiesien istuin 70 % ruudun korkeudesta ja pyöräväli noin 170 px (kiesit ja lähimmät esteet isoina).
func _frame_cam() -> void:
	var h := float(_vp.size.y)
	var best := INF
	for hi in 30:
		for di in 30:
			var ch := 1.8 + hi * 0.1
			var cd := 3.0 + di * 0.2
			_cam.look_at_from_position(Vector3(0, ch, cd), Vector3(0, 0.9, -7.0), Vector3.UP)
			var seat_y := _cam.unproject_position(Vector3(0, 1.2, 0.3)).y
			var track := absf(_cam.unproject_position(Vector3(WHEEL_X, WHEEL_R, 0)).x - _cam.unproject_position(Vector3(-WHEEL_X, WHEEL_R, 0)).x)
			var err := absf(seat_y - h * 0.7) + absf(track - 170.0)
			if err < best:
				best = err
				_cam_pose = Vector3(0, ch, cd)
	_place_cam()


func _update_keys() -> void:
	if not _hud.visible:
		_keys.set_text("")
		return
	var e := Settings.cap("interact")
	match _phase:
		"alku":
			_keys.set_text("%s matkaan" % e)
		"ajo":
			_keys.set_text("%s ohjaa   %s hoputa   %s pidätä   %s lopeta" % [Settings.pair("left", "right"), Settings.cap("forward"), Settings.cap("back"), Settings.cap("mount")])
		"loppu":
			_keys.set_text("%s jatka" % e)
		_:
			_keys.set_text("")


func _panel(r: Rect2, border := Color(1, 1, 1, 0.16), bg := Color(0.06, 0.05, 0.05, 0.86)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.border_color = border
	sb.set_border_width_all(2)
	_hud.draw_style_box(sb, r)


func _draw_hud() -> void:
	var sz := _hud.size
	var f: Font = ThemeDB.fallback_font
	var cream := Color(0.96, 0.93, 0.85)
	var gold := Color(1.0, 0.86, 0.55)
	var good := Color(0.45, 0.8, 0.45)
	var warn := Color(0.95, 0.75, 0.3)
	var bad := Color(0.9, 0.35, 0.3)
	if _phase == "ajo" or _phase == "perilla" or _phase == "kaatui":
		# Matka rantaan.
		var pr := Rect2(sz.x * 0.5 - 210.0, 12.0, 420.0, 46.0)
		_panel(pr)
		_hud.draw_string(f, pr.position + Vector2(14, 20), "Keisarintie", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		_hud.draw_string(f, pr.position + Vector2(0, 20), "rantaan %d m" % int(maxf(0.0, LEN - 22.0 - _s)), HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 14.0, 14, cream)
		_hud.draw_rect(Rect2(pr.position + Vector2(14, 28), Vector2(pr.size.x - 28.0, 8)), Color(0.22, 0.2, 0.18))
		var k := clampf(_s / (LEN - 22.0), 0.0, 1.0)
		_hud.draw_rect(Rect2(pr.position + Vector2(14, 28), Vector2((pr.size.x - 28.0) * k, 8)), gold)
		for zn: Dictionary in _zones:  # sillat ja kurat matkapalkissa
			var zx := pr.position.x + 14.0 + (pr.size.x - 28.0) * float(zn.z0) / (LEN - 22.0)
			_hud.draw_rect(Rect2(zx, pr.position.y + 26.0, 4, 12), Color(0.6, 0.75, 1.0) if zn.kind == "silta" else Color(0.55, 0.4, 0.25))
		# Mittarit vasemmalla: kallistus, vauhti ja keisarin mukavuus.
		var mr := Rect2(16.0, 12.0, 270.0, 150.0)
		_panel(mr)
		var bx := mr.position.x + 14.0
		var bw := mr.size.x - 28.0
		_hud.draw_string(f, mr.position + Vector2(14, 22), "Kallistus", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		var ty := mr.position.y + 30.0
		_hud.draw_rect(Rect2(bx, ty, bw, 10), Color(0.22, 0.2, 0.18))
		_hud.draw_rect(Rect2(bx, ty, bw * 0.17, 10), bad.darkened(0.3))
		_hud.draw_rect(Rect2(bx + bw * 0.83, ty, bw * 0.17, 10), bad.darkened(0.3))
		_hud.draw_rect(Rect2(bx + bw * 0.5 - 1.0, ty - 2.0, 2, 14), cream.darkened(0.3))
		var at := absf(_tilt)
		_hud.draw_circle(Vector2(bx + bw * (0.5 + clampf(_tilt, -1.0, 1.0) * 0.5), ty + 5.0), 8.0, good if at < 0.4 else (warn if at < 0.7 else bad))
		_hud.draw_string(f, Vector2(bx, ty + 38.0), "Vauhti", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		var gait := "käynti" if _v < PACE.x else ("ravi" if _v <= PACE.y else "laukka")
		_hud.draw_string(f, Vector2(bx, ty + 38.0), gait, HORIZONTAL_ALIGNMENT_RIGHT, bw, 14, cream)
		var vy := ty + 46.0
		_hud.draw_rect(Rect2(bx, vy, bw, 10), Color(0.22, 0.2, 0.18))
		_hud.draw_rect(Rect2(bx + bw * PACE.x / V_MAX, vy, bw * (PACE.y - PACE.x) / V_MAX, 10), good.darkened(0.45))
		var in_bridge := _zone_at(_s) == "silta" or _zone_at(_s + HORSE_Z) == "silta"
		var okv := _v >= PACE.x and _v <= (BRIDGE_V if in_bridge else PACE.y)
		_hud.draw_rect(Rect2(bx + bw * clampf(_v / V_MAX, 0.0, 1.0) - 3.0, vy - 3.0, 6, 16), good if okv else warn)
		_hud.draw_string(f, Vector2(bx, vy + 34.0), "Keisarin mukavuus", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		var cy := vy + 42.0
		_hud.draw_rect(Rect2(bx, cy, bw, 10), Color(0.22, 0.2, 0.18))
		_hud.draw_rect(Rect2(bx, cy, bw * _comfort, 10), good if _comfort >= 0.55 else (warn if _comfort >= 0.3 else bad))
		for g: Array in GRADES:
			if float(g[0]) > 0.0:
				_hud.draw_rect(Rect2(bx + bw * float(g[0]) - 1.0, cy - 2.0, 2, 14), cream.darkened(0.2))
	if _narr_t > 0.0 and _narr != "" and _phase != "loppu":
		var nw := minf(sz.x - 80.0, f.get_string_size(_narr, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, sz.y - 112.0, nw, 38.0)
		_panel(nr, gold)
		_hud.draw_string(f, nr.position + Vector2(0, 25), _narr, HORIZONTAL_ALIGNMENT_CENTER, nw, 17, cream)
	if _phase == "loppu":
		var cw := 620.0
		var er := Rect2((sz.x - cw) * 0.5, sz.y * 0.26, cw, 230.0)
		_panel(er, gold)
		_hud.draw_string(f, er.position + Vector2(0, 42), "KEISARIN KYYTI 1819", HORIZONTAL_ALIGNMENT_CENTER, cw, 24, gold)
		var rows: Array[String] = []
		if _tipped:
			rows = ["Kyyti kaatui %d metrin päässä rannasta." % int(maxf(0.0, LEN - 22.0 - _s)), "Osumia %d · aika %d s" % [_hits, int(_time)], "",
				"Postimestari ottaa ohjakset takaisin. Taululta voi yrittää uudelleen."]
		else:
			rows = ["Arvosana: %s (keisarin mukavuus %d %%)" % [grade(), int(round(_comfort * 100.0))], "Osumia %d · aika %d s" % [_hits, int(_time)], "",
				"Keisari nyökkää ja astuu veneeseen. Tie saa tästä nimensä: Keisarintie."]
		for i in rows.size():
			_hud.draw_string(f, er.position + Vector2(0, 86 + i * 30.0), rows[i], HORIZONTAL_ALIGNMENT_CENTER, cw, 18 if i == 0 else 16, cream if i < 3 else Color(0.8, 0.88, 1.0))


func grade() -> String:
	for g: Array in GRADES:
		if _comfort >= float(g[0]):
			return String(g[1])
	return "Heikko"


func result() -> Dictionary:
	return {"quit": false, "kaatui": _tipped, "mukavuus": _comfort, "arvosana": grade(), "osumat": _hits, "aika": _time}


func _end(q: bool) -> void:
	if _done:
		return
	_done = true
	var r := result()
	r.quit = q
	finished.emit(r)
	queue_free()


func quit() -> void:
	_end(true)


# --- Testi ------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"phase": _phase, "s": _s, "x": _x, "v": _v, "tilt": _tilt, "comfort": _comfort, "hits": _hits, "tipped": _tipped, "narr": _narr,
		"grade": grade(), "zone": _zone_at(_s), "time": _time, "loss": _loss.duplicate()}


func obstacles() -> Array:
	return _obst


func zones() -> Array:
	return _zones


func cam() -> Camera3D:
	return _cam


func rig() -> Node3D:
	return _rig


func set_hud(v: bool) -> void:
	_hud.visible = v


func set_cam(pos: Vector3, target: Vector3, up := Vector3.UP) -> void:
	_cam_fixed = true
	_cam.look_at_from_position(pos, target, up)


func free_cam() -> void:
	_cam_fixed = false
	_place_cam()


func set_drive(s: float, x := 0.0, v := 4.4) -> void:
	_s = s
	_x = x
	_xv = 0.0
	_v = v
	_tilt = 0.0


func set_comfort(c: float) -> void:
	_comfort = c


func press_end() -> void:
	if _phase == "perilla" or _phase == "kaatui":
		_phase = "loppu"
		_pt = 0.0
	elif _phase == "loppu":
		_end(false)
