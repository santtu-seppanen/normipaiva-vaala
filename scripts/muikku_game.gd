extends Node3D
## Muikunverkot Vaalan satamasta (#111 idea 6): aamulla Aarnen soutuveneellä Oulujärvelle, verkot ylös ja muikut
## irti. Soudetaan (W/S airot, A/D käännös) verkon merkkipoijun luo (punainen lippu), E aloittaa noston: verkkoa
## vedetään vuorokäsin (A ja D vuorotellen, sama käsi kahdesti lipsauttaa), ja kun muikku tulee laidan yli,
## se irrotetaan E:llä laatikkoon. Jos vetää muikun ohi, se putoaa takaisin järveen. Pohjaan takertunut verkko
## löysätään S:llä; väkisin vetäminen repii verkon. Kolmen verkon jälkeen soudetaan laituriin (E).
## Vaala-kehyksen lapsi kuten muskelivene.gd: koordinaatit ovat Vaalan; vesi vaala.water_y, vapaa vesi vaala.boat_free.
## finished(r): {"muikut", "kg", "ahvenet", "kiisket", "lost", "nets", "torn", "home"} (home = soudettiin laituriin).

signal finished(r: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const FishGame := preload("res://scripts/fish_game.gd")

const MAX_SPEED := 2.8
const ROW_ACCEL := 1.7
const DRAG := 0.5
const TURN := 0.85
const NETS := 3
const NET_LEN := 12.0       # verkon pituus pelissä (oikea muikkuverkko 30–60 m; lyhennetty)
const PULL := 0.42          # yhden vedon matka
const U_GUN := 1.9          # verkon matka vedestä laidan yli (polun pituus)
const MUIKKU_KG := 0.025
const AHVEN_KG := 0.15
const PRICE_KG := 3.4       # mk / kg Aarnelle (90-luvulla n. 20 mk/kg, arvio; pelin hintataso on euroajan)
const BOAT_HW := 0.62       # laidan puoliväli (fish_game.build_boat)
const START_SLIDE := 1.2

var vaala: Object
var start := Transform3D.IDENTITY  # veneen paikka laiturin kyljessä
var dock := Vector3.ZERO           # laiturin kohta, jonka vieressä E rantautuu
var drunk := 0.0
var seed_day := 1
var bot := false                   # testi: ei näppäimiä, kutsuu pull()/pick()/loosen()/row_to()

var _boat: Node3D
var _oars: Array[Node3D] = []
var _me: Node3D
var _cam: Camera3D
var _pos := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _turn_v := 0.0
var _t := 0.0
var _row_t := 0.0
var _slide := 0.0
var _state := "row"          # row | lift | dock | end
var _nets: Array = []        # {a, b, dir, buoys: [Node3D, Node3D], floats: [[Node3D, f]], fish: [{f, kind, node}], snag, done}
var _cur := -1
var _s := 0.0                # nostettu matka nykyisessä verkossa
var _last_hand := 0          # -1 vasen, 1 oikea, 0 ei vielä
var _hand_t := 0.0           # käden vedon animaatio 0..1
var _hand_side := 1
var _tension := 0.0
var _snagged := false
var _slack_t := 0.0
var _pull_cd := 0.0
var _bot_row: Vector3 = Vector3.INF
var _r := {"muikut": 0, "kg": 0.0, "ahvenet": 0, "kiisket": 0, "lost": 0, "nets": 0, "torn": 0, "home": false}
var _net_strip: MeshInstance3D
var _strip_floats: Array[Node3D] = []
var _pile: MeshInstance3D
var _box_fish: Node3D
var _fish_mat: StandardMaterial3D
var _back_mat: StandardMaterial3D
var _net_mat: StandardMaterial3D
var _ui: CanvasLayer
var _hint: Control
var _msg: Label
var _count: Label
var _msg_t := 0.0
var _drip: CPUParticles3D


func _ready() -> void:
	seed(hash("muikku-%d" % seed_day))
	_fish_mat = StandardMaterial3D.new()
	_fish_mat.albedo_color = Color(0.86, 0.88, 0.9)
	_fish_mat.metallic = 0.6
	_fish_mat.roughness = 0.25
	_back_mat = StandardMaterial3D.new()
	_back_mat.albedo_color = Color(0.32, 0.4, 0.42)
	_back_mat.metallic = 0.4
	_back_mat.roughness = 0.35
	_net_mat = StandardMaterial3D.new()
	_net_mat.albedo_texture = _net_texture()
	_net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_net_mat.alpha_scissor_threshold = 0.4
	_net_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_net_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_boat = Node3D.new()
	add_child(_boat)
	_oars = FishGame.build_boat(_boat)
	_build_box()
	_me = Looks.make(_boat, Looks.player())
	Looks.add_cap(_me)
	_me.play("Sitting_Idle", 0.0)
	_me.position = Vector3(0, 0.05, 0.25)
	_yaw = start.basis.get_euler().y
	_pos = start.origin
	_pos.y = _wy(_pos.x, _pos.z)
	_place_nets()
	_net_strip = MeshInstance3D.new()
	_net_strip.material_override = _net_mat
	_net_strip.visible = false
	_boat.add_child(_net_strip)
	_pile = B.mesh(_boat, B.sphere(0.5, 10), Vector3(0.22, -0.06, 0.45), Color(0.82, 0.8, 0.72))
	_pile.material_override = _net_mat
	_pile.scale = Vector3.ZERO
	_drip = CPUParticles3D.new()
	_drip.emitting = false
	_drip.one_shot = true
	_drip.amount = 16
	_drip.lifetime = 0.7
	_drip.explosiveness = 0.8
	_drip.direction = Vector3(0, 1, 0)
	_drip.spread = 40.0
	_drip.initial_velocity_min = 0.6
	_drip.initial_velocity_max = 1.4
	_drip.gravity = Vector3(0, -6, 0)
	_drip.scale_amount_min = 0.02
	_drip.scale_amount_max = 0.04
	var dm := SphereMesh.new()
	dm.radius = 0.5
	dm.height = 1.0
	dm.material = B.unshaded(Color(0.8, 0.9, 1.0, 0.8))
	_drip.mesh = dm
	_boat.add_child(_drip)
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 1200.0
	add_child(_cam)
	_cam.current = true
	_build_ui()
	_apply_boat()
	_cam_row(1.0)
	_say("Aarnen verkot ovat järvellä punaisten lippujen kohdalla. %s soutu, %s käännös." % [
		Settings.pair("forward", "back"), Settings.pair("left", "right")], 4.0)


# ---------- Verkot ----------

## Kolme verkkoa avoveteen sataman edustalle: jokaisen koko pituus ja 4 m sivuille vapaata venevettä, ja verkot
## vähintään 25 m toisistaan ja laiturista. Siemen päivästä: samana päivänä samat paikat.
func _place_nets() -> void:
	# Haku alkaa T-pään edustalta avovedestä (venepaikan tasku on veneen levyistä väylää ahtaampi).
	var seed_p := dock
	if "satama_dock" in vaala and vaala.satama_dock != Vector3.ZERO:
		var sd3 := Vector3(vaala.satama_dir.x, 0, vaala.satama_dir.y)
		for k in [12.0, 16.0, 20.0, 25.0]:
			var q: Vector3 = vaala.satama_dock + sd3 * k
			if _cell_free(_cell(q)):
				seed_p = q
				break
	_flood(seed_p)
	var out := Vector3(-sin(_yaw), 0, -cos(_yaw))  # veneen keula laiturissa (kohti järveä tai rinnan)
	var sd := Vector2(vaala.satama_dir.x, vaala.satama_dir.y) if "satama_dir" in vaala else Vector2(out.x, out.z)
	var base := atan2(sd.x, sd.y)
	var tries := 0
	while _nets.size() < NETS and tries < 4000:
		tries += 1
		var ang := base + randf_range(-1.1, 1.1)
		var dist := randf_range(45.0, 150.0) + tries * 0.03
		var a := dock + Vector3(sin(ang), 0, cos(ang)) * dist
		var na := ang + PI / 2.0 + randf_range(-0.5, 0.5)
		var dir := Vector3(sin(na), 0, cos(na))
		var ok := true
		for k in 9:
			var p := a + dir * (NET_LEN * k / 8.0)
			for off in [Vector3.ZERO, dir.cross(Vector3.UP) * 4.0, -dir.cross(Vector3.UP) * 4.0, -dir * 4.0, dir * 4.0]:
				if not vaala.boat_free(p.x + off.x, p.z + off.z):
					ok = false
					break
			if not ok:
				break
		if not ok or not _reach.has(_cell(a)) or not _reach.has(_cell(a + dir * NET_LEN)):
			continue  # vain verkot, joille pääsee satamasta veneen levyistä väylää
		for n in _nets:
			if (n.a + n.b) / 2.0 - (a + dir * NET_LEN / 2.0) == Vector3.ZERO or ((n.a + n.b) / 2.0).distance_to(a + dir * NET_LEN / 2.0) < 25.0:
				ok = false
		if not ok:
			continue
		_nets.append(_make_net(a, dir))
	if _nets.size() < NETS:
		push_warning("muikku_game: vain %d verkkoa mahtui" % _nets.size())


## Venevesi 3 m:n ruudukkona: ruutu on vapaa, kun sen keskellä ja 3 m:n päässä ympärillä on vapaata vettä (veneen mitta).
const CELL := 3.0
const REACH_R := 220.0
var _reach := {}  # ruutu -> edellinen ruutu (leveyshaku satamasta)
var _reach_from := Vector2i.ZERO


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))


func _cell_free(c: Vector2i) -> bool:
	var x := c.x * CELL
	var z := c.y * CELL
	for o in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3), Vector2(2.1, 2.1), Vector2(-2.1, 2.1), Vector2(2.1, -2.1), Vector2(-2.1, -2.1)]:
		if not vaala.boat_free(x + o.x, z + o.y):
			return false
	return true


## Leveyshaku satamasta (from) REACH_R:n säteelle: _reach kertoo, mihin pääsee ja mitä kautta.
func _flood(from: Vector3) -> void:
	_reach.clear()
	_reach_from = _cell(from)
	_reach[_reach_from] = _reach_from
	var q: Array[Vector2i] = [_reach_from]
	var h := 0
	var rr := int(REACH_R / CELL)
	while h < q.size():
		var cur := q[h]
		h += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
			var n: Vector2i = cur + d
			if _reach.has(n) or (n - _reach_from).length() > rr:
				continue
			if not _cell_free(n):
				continue
			_reach[n] = cur
			q.append(n)


## Reitti satamasta tai mistä tahansa tavoitettavasta kohdasta pisteeseen p (testin soutaja): ruudut kohti satamaa
## ja satamasta kohteeseen, yhteinen alku karsittuna.
func route(from: Vector3, p: Vector3) -> Array:
	if not _reach.has(_cell(from)) or not _reach.has(_cell(p)):
		return [p]  # venepaikan tasku tai laiturin vierus: suoraan
	var up := func(c: Vector2i) -> Array:
		var out: Array[Vector2i] = []
		var k := c
		var guard := 0
		while _reach.has(k) and k != _reach_from and guard < 5000:
			out.append(k)
			k = _reach[k]
			guard += 1
		out.append(_reach_from)
		return out
	var a: Array = up.call(_cell(from))
	var b: Array = up.call(_cell(p))
	while a.size() > 1 and b.size() > 1 and a[-1] == b[-1] and a[-2] == b[-2]:
		a.pop_back()
		b.pop_back()
	b.pop_back()
	b.reverse()
	var cells: Array = a + b
	var pts: Array = []
	for i in cells.size():
		if i % 3 == 2 or i == cells.size() - 1:
			pts.append(Vector3(cells[i].x * CELL, 0, cells[i].y * CELL))
	pts.append(p)
	return pts


func _make_net(a: Vector3, dir: Vector3) -> Dictionary:
	var b := a + dir * NET_LEN
	var root := Node3D.new()
	add_child(root)
	var n := {"a": a, "b": b, "dir": dir, "root": root, "buoys": [], "floats": [], "fish": [], "done": false,
		"snag": randf_range(3.0, NET_LEN - 3.0) if randf() < 0.6 else -1.0}
	for p in [a, b]:
		n.buoys.append(_buoy(root, p))
	var k := 0.0
	while k < NET_LEN:
		k += 0.7
		var fp := a + dir * k
		var f := B.mesh(root, B.cyl(0.05, 0.05, 0.12, 8), Vector3(fp.x, _wy(fp.x, fp.z) + 0.02, fp.z), Color(0.95, 0.55, 0.15), Vector3(0, 0, 90))
		f.rotation.y = atan2(dir.x, dir.z)
		n.floats.append([f, k])
	# Saalis: muikkuja 9–16, joskus ahven tai kiiski.
	var cnt := randi_range(9, 16)
	for i in cnt:
		var kind := "muikku"
		var r := randf()
		if r < 0.08:
			kind = "ahven"
		elif r < 0.13:
			kind = "kiiski"
		n.fish.append({"f": randf_range(0.8, NET_LEN - 0.3), "kind": kind, "node": null, "state": "net"})
	n.fish.sort_custom(func(x, y): return x.f < y.f)
	# Kaksi kalaa ei samaan kohtaan (vähintään 0,5 m väli).
	for i in range(1, n.fish.size()):
		n.fish[i].f = maxf(n.fish[i].f, n.fish[i - 1].f + 0.5)
	n.fish = n.fish.filter(func(x): return x.f < NET_LEN - 0.1)
	return n


## Merkkipoiju: valkoinen pallo, salko ja punainen lippu (verkon päät).
func _buoy(parent: Node3D, p: Vector3) -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(p.x, _wy(p.x, p.z), p.z)
	parent.add_child(g)
	B.mesh(g, B.sphere(0.2, 12), Vector3(0, 0.05, 0), Color(0.95, 0.95, 0.92))
	B.mesh(g, B.cyl(0.025, 0.025, 1.6, 6), Vector3(0, 0.85, 0), Color(0.55, 0.42, 0.25))
	var flag := B.mesh(g, B.boxm(Vector3(0.02, 0.32, 0.45)), Vector3(0, 1.45, 0.23), Color(0.85, 0.1, 0.08))
	flag.set_meta("flag", true)
	return g


## Verkon kuvio: vaaleat solmulangat läpinäkyvällä taustalla (alpha scissor).
func _net_texture() -> ImageTexture:
	var img := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Color(0.9, 0.88, 0.8, 1)
	for i in 64:
		for k in [0, 1, 2, 32, 33, 34]:
			img.set_pixel(i, (i + k) % 64, c)
			img.set_pixel(i, (64 - i + k) % 64, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Kalalaatikko perätuhdon takana: puulaatikko, jäämurskaa pohjalla.
func _build_box() -> void:
	var wood := Color(0.55, 0.38, 0.22)
	var at := Vector3(-0.15, -0.02, 1.15)
	B.mesh(_boat, B.boxm(Vector3(0.6, 0.04, 0.42)), at, wood.darkened(0.2))
	for s in [-1.0, 1.0]:
		B.mesh(_boat, B.boxm(Vector3(0.6, 0.2, 0.03)), at + Vector3(0, 0.1, s * 0.2), wood)
		B.mesh(_boat, B.boxm(Vector3(0.03, 0.2, 0.42)), at + Vector3(s * 0.29, 0.1, 0), wood)
	var ice := B.mesh(_boat, B.boxm(Vector3(0.54, 0.05, 0.36)), at + Vector3(0, 0.04, 0), Color(0.88, 0.95, 1.0))
	ice.material_override = B.unshaded(Color(0.86, 0.93, 0.98))
	_box_fish = Node3D.new()
	_box_fish.position = at + Vector3(0, 0.08, 0)
	_boat.add_child(_box_fish)


## Kala: hopeinen vatsa, tumma selkä, pyrstö ja silmä (keula -Z). Ahven vihertävä raidoin, kiiski ruskea.
func _fish_node(kind: String) -> Node3D:
	var g := Node3D.new()
	var len := 0.2 if kind == "muikku" else (0.24 if kind == "ahven" else 0.15)
	var belly := MeshInstance3D.new()
	belly.mesh = B.sphere(0.5, 10)
	belly.scale = Vector3(len * 0.2, len * 0.24, len)
	belly.material_override = _fish_mat
	g.add_child(belly)
	var back := MeshInstance3D.new()
	back.mesh = B.sphere(0.5, 10)
	back.scale = Vector3(len * 0.17, len * 0.14, len * 0.9)
	back.position = Vector3(0, len * 0.07, 0)
	back.material_override = _back_mat
	g.add_child(back)
	if kind != "muikku":
		var col := Color(0.45, 0.55, 0.2) if kind == "ahven" else Color(0.45, 0.35, 0.2)
		belly.material_override = B.mat(col.lightened(0.3))
		back.material_override = B.mat(col)
		if kind == "ahven":
			for i in 4:
				B.mesh(g, B.boxm(Vector3(len * 0.21, len * 0.18, len * 0.05)), Vector3(0, len * 0.02, -len * 0.25 + i * len * 0.15), Color(0.15, 0.2, 0.08))
			B.mesh(g, B.boxm(Vector3(0.005, len * 0.18, len * 0.3)), Vector3(0, len * 0.16, -len * 0.05), Color(0.6, 0.25, 0.15))  # selkäevä
		else:
			B.mesh(g, B.boxm(Vector3(0.005, len * 0.16, len * 0.4)), Vector3(0, len * 0.14, 0), Color(0.3, 0.25, 0.15))
	B.mesh(g, B.boxm(Vector3(0.006, len * 0.3, len * 0.16)), Vector3(0, 0, len * 0.55), Color(0.4, 0.45, 0.48))  # pyrstö
	for s in [-1.0, 1.0]:
		B.mesh(g, B.sphere(len * 0.04, 6), Vector3(s * len * 0.08, len * 0.04, -len * 0.38), Color(0.05, 0.05, 0.05))
	return g


# ---------- Ohjaus ----------

func _wy(x: float, z: float) -> float:
	return vaala.water_y(x, z)


func _fwd() -> Vector3:
	return Vector3(-sin(_yaw), 0, -cos(_yaw))


func _side() -> Vector3:  # veneen oikea (+X) puoli
	return Vector3(cos(_yaw), 0, -sin(_yaw))


func _free(p: Vector3) -> bool:
	var f := _fwd()
	for q in [Vector3.ZERO, f * 2.0, -f * 1.6, _side() * 0.7, -_side() * 0.7]:
		if not vaala.boat_free(p.x + q.x, p.z + q.z):
			return false
	return true


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	_pull_cd -= delta
	if _msg_t <= 0.0:
		_msg.text = ""
	match _state:
		"row":
			_row(delta)
		"lift":
			_lift(delta)
	_apply_boat()
	_count.text = "Muikkuja %d%s   Verkkoja %d / %d" % [_r.muikut, ("  (+%d muuta)" % (_r.ahvenet + _r.kiisket)) if _r.ahvenet + _r.kiisket > 0 else "",
		_r.nets, _nets.size()]


func _row(delta: float) -> void:
	if _slide < START_SLIDE:
		# Laiturin kyljestä irti: vene liukuu sivuttain avoveteen.
		_slide += delta
		_pos += start.basis.x * (1.6 / START_SLIDE) * delta  # pääsillasta poispäin (vene on -X-kyljellä, kierretty PI)
		_pos.y = _wy(_pos.x, _pos.z)
		_cam_row(delta)
		return
	var fwd_in := 0.0
	var turn_in := 0.0
	if bot:
		if _bot_row != Vector3.INF:
			var to := _bot_row - _pos
			to.y = 0.0
			var want := atan2(-to.x, -to.z)
			var dy := wrapf(want - _yaw, -PI, PI)
			turn_in = clampf(dy * 2.0, -1.0, 1.0)
			fwd_in = clampf(to.length() / 4.0, 0.0, 1.0) * (1.0 if absf(dy) < 0.8 else 0.25)
	else:
		fwd_in = Input.get_axis("back", "forward")
		turn_in = Input.get_axis("right", "left")
	var wob := sin(_t * 0.8) * 0.35 * drunk
	_speed = move_toward(_speed, fwd_in * MAX_SPEED, (ROW_ACCEL if absf(fwd_in) > 0.1 else DRAG) * delta)
	_turn_v = lerpf(_turn_v, (turn_in + wob) * TURN, 1.0 - exp(-3.0 * delta))
	_yaw += _turn_v * delta
	var next := _pos + _fwd() * _speed * delta
	if _free(next):
		_pos = next
	else:
		if absf(_speed) > 0.8:
			Sfx.play("body_fall", -10.0, 1.4)
			_say("Kolahti.", 1.0)
		_speed = -_speed * 0.3
	_pos.y = _wy(_pos.x, _pos.z)
	var rowing := absf(fwd_in) > 0.1 or absf(turn_in) > 0.1
	if rowing:
		_row_t += delta * 2.4
	for i in _oars.size():
		var s := -1.0 if i == 0 else 1.0
		var pull := sin(_row_t * TAU / 2.4)
		var active := rowing and (absf(turn_in) < 0.1 or (turn_in > 0.0) == (s > 0.0) or absf(fwd_in) > 0.1)
		_oars[i].rotation.y = s * (pull * 0.5 if active else 0.1)
		_oars[i].rotation.z = s * (0.12 * maxf(pull, 0.0) if active else 0.0)
	if rowing and fmod(_row_t, 2.4) < delta * 2.4:
		Sfx.play("water", -12.0, randf_range(1.2, 1.5))
	var inv := _me.transform.affine_inverse()
	for side in [["_l", -1.0, 0], ["_r", 1.0, 1]]:
		var pv: Node3D = _oars[side[2]]
		var grip := pv.position + Vector3(-side[1] * 0.5, -0.1, 0).rotated(Vector3.UP, pv.rotation.y)
		_me.set_ik("arm" + side[0], "upperarm" + side[0], "lowerarm" + side[0], "hand" + side[0],
			inv * grip, inv * Vector3(0.6 * side[1], 0.6, 0.2))
	_cam_row(delta)
	# Lähin nostamaton verkon pää ja laituri.
	var ni := _near_net()
	var at_dock := Vector2(_pos.x - dock.x, _pos.z - dock.z).length() < 8.0  # venepaikan tasku on ahdas: riittää, että on laiturin kyljessä
	if ni >= 0:
		_hint.set_text("%s soutu   %s käännös   %s nosta verkko" % [Settings.pair("forward", "back"), Settings.pair("left", "right"),
			Settings.cap("interact")])
		if not bot and Input.is_action_just_pressed("interact"):
			start_lift(ni)
	elif at_dock:
		_hint.set_text("%s soutu   %s käännös   %s laituriin%s" % [Settings.pair("forward", "back"), Settings.pair("left", "right"),
			Settings.cap("interact"), "" if _r.nets >= _nets.size() else " (verkkoja vielä järvellä)"])
		if not bot and Input.is_action_just_pressed("interact") and _slide >= START_SLIDE and _t > 2.0:
			dock_in()
	else:
		_hint.set_text("%s soutu   %s käännös   soutele punaisen lipun luo" % [Settings.pair("forward", "back"), Settings.pair("left", "right")]
			if _r.nets < _nets.size() else "%s soutu   %s käännös   takaisin laituriin" % [Settings.pair("forward", "back"), Settings.pair("left", "right")])


## Nostamattoman verkon pää alle 4,5 m:n päässä (verkon indeksi) tai -1.
func _near_net() -> int:
	for i in _nets.size():
		var n: Dictionary = _nets[i]
		if n.done:
			continue
		for p in [n.a, n.b]:
			if Vector2(_pos.x - p.x, _pos.z - p.z).length() < 4.5:
				return i
	return -1


func _cam_row(delta: float) -> void:
	var fwd := _fwd()
	var want := _pos - fwd * 6.5 + Vector3(0, 3.4, 0)
	var look := _pos + fwd * 3.0 + Vector3(0, 0.6, 0)
	_cam.fov = 62.0
	_cam.position = _cam.position.lerp(want, 1.0 - exp(-3.0 * delta)) if _t > 0.1 and delta < 1.0 else want
	_cam.look_at(to_global(look), Vector3.UP)


# ---------- Nosto ----------

## Nosto alkaa verkon lähemmästä päästä: vene asettuu verkon viereen (verkko oikealla laidalla) keula verkon suuntaan.
func start_lift(i: int) -> void:
	var n: Dictionary = _nets[i]
	if Vector2(_pos.x - n.b.x, _pos.z - n.b.z).length() < Vector2(_pos.x - n.a.x, _pos.z - n.a.z).length():
		# Nostetaan b:stä a:han: käännetään verkko.
		var a: Vector3 = n.a
		n.a = n.b
		n.b = a
		n.dir = -n.dir
		for f in n.fish:
			f.f = NET_LEN - f.f
		n.fish.sort_custom(func(x, y): return x.f < y.f)
		for fl in n.floats:
			fl[1] = NET_LEN - fl[1]
		if n.snag >= 0.0:
			n.snag = NET_LEN - n.snag
		n.buoys.reverse()
	_cur = i
	_s = 0.0
	_last_hand = 0
	_tension = 0.0
	_snagged = false
	_state = "lift"
	_speed = 0.0
	_turn_v = 0.0
	_yaw = atan2(-n.dir.x, -n.dir.z)
	_pos = _lift_pos()
	n.buoys[0].visible = false  # poiju veneeseen
	Sfx.play("cloth", -6.0, 0.9)
	_fold_oars(true)
	_me.position = Vector3(0.12, -0.02, 0.3)
	_me.rotation.y = B.yaw_to(Vector3(1, 0, -0.25).normalized())
	_me.play("Crouch_Idle", 0.15)
	_net_strip.visible = true
	_frame_lift()
	_say("Verkko nousee. %s ja %s vuorotellen: vedä käsi kerrallaan." % [Settings.cap("left"), Settings.cap("right")], 3.0)


## Airot veneen sisään laitoja pitkin (nosto) tai takaisin hankaimiin (soutu); kuten FishGame.build_boat(folded).
func _fold_oars(folded: bool) -> void:
	for o in _oars:
		var sgn := signf(o.position.x)
		var oar: Node3D = o.get_child(0)
		o.position.y = 0.3 if folded else 0.42
		o.rotation = Vector3(0, -sgn * PI / 2.0, 0) if folded else Vector3.ZERO
		oar.rotation = Vector3.ZERO if folded else Vector3(0, 0, sgn * 0.35)


func _lift_pos() -> Vector3:
	var n: Dictionary = _nets[_cur]
	var side: Vector3 = n.dir.cross(Vector3.UP)  # veneen oikea puoli = verkon puoli, kun keula on verkon suuntaan
	var p: Vector3 = n.a + n.dir * (_s - 0.1) - side * 1.05
	p.y = _wy(p.x, p.z)
	return p


## Verkon polku veneen kehyksessä u = 0 (vedenpinnan alla, edessä) .. U_GUN (laidan yli).
func _path(u: float) -> Vector3:
	var w := Vector3(1.05, -0.45, -0.95)  # vedessä veneen edessä oikealla
	var s := Vector3(0.95, 0.12, -0.45)   # pinnassa
	var g := Vector3(BOAT_HW + 0.02, 0.36, 0.1)  # laidan yli
	var k := clampf(u / U_GUN, 0.0, 1.0)
	if k < 0.4:
		return w.lerp(s, k / 0.4)
	return s.lerp(g, (k - 0.4) / 0.6)


func _lift(delta: float) -> void:
	var n: Dictionary = _nets[_cur]
	var left := false
	var right := false
	var pick_in := false
	var loosen_in := false
	if not bot:
		left = Input.is_action_just_pressed("left")
		right = Input.is_action_just_pressed("right")
		pick_in = Input.is_action_just_pressed("interact")
		loosen_in = Input.is_action_just_pressed("back")
	if left:
		pull(-1)
	if right:
		pull(1)
	if pick_in:
		pick()
	if loosen_in:
		loosen()
	_tension = maxf(0.0, _tension - delta * 0.2)
	if _slack_t > 0.0:
		_slack_t -= delta
		if _slack_t <= 0.0 and _snagged:
			_snagged = false
			_say("Verkko irtosi pohjasta.", 1.5)
			Sfx.play("water", -8.0, 0.8)
	_hand_t = maxf(0.0, _hand_t - delta * 4.0)
	_update_net_visual()
	_pose_lift()
	var at = _fish_at_gunwale()
	if _snagged:
		_hint.set_text("%s anna löysää (verkko kiinni pohjassa)   %s %s vedä" % [Settings.cap("back"), Settings.cap("left"), Settings.cap("right")])
	elif at != null:
		_hint.set_text("%s irrota %s" % [Settings.cap("interact"), "muikku" if at.kind == "muikku" else at.kind])
	else:
		_hint.set_text("%s %s vedä vuorokäsin" % [Settings.cap("left"), Settings.cap("right")])


## Kala, joka on laidan kohdalla (estää vedon, kunnes irrotetaan) tai null.
func _fish_at_gunwale():
	if _cur < 0:
		return null
	for f in _nets[_cur].fish:
		if f.state == "net" and _s + U_GUN - f.f >= U_GUN - 0.02 and _s - f.f < 0.5:
			return f
	return null


## Yksi veto kädellä hand (-1 vasen, 1 oikea).
func pull(hand: int) -> void:
	if _state != "lift" or _pull_cd > 0.0:
		return
	_pull_cd = 0.12
	var n: Dictionary = _nets[_cur]
	_hand_side = hand
	_hand_t = 1.0
	if _snagged:
		_tension += 0.45
		Sfx.play("rattle", -10.0, 0.6)
		if _tension >= 1.0:
			_tear()
		else:
			_say("Kiinni pohjassa! Anna löysää (%s)." % Settings.cap("back"), 1.4)
		return
	if hand == _last_hand:
		_say("Sama käsi: verkko lipsahti.", 1.0)
		Sfx.play("cloth", -10.0, 1.4)
		_s = maxf(0.0, _s - 0.15)
		return
	_last_hand = hand
	var at = _fish_at_gunwale()
	if at != null:
		# Muikku jäi irrottamatta: putoaa takaisin järveen.
		at.state = "lost"
		_r.lost += 1
		if at.node != null:
			var nd: Node3D = at.node
			var from := nd.position
			var tw := create_tween()
			tw.tween_property(nd, "position", from + Vector3(0.5, -0.8, 0), 0.4)
			tw.tween_callback(nd.queue_free)
			at.node = null
		Sfx.play("water", -6.0, 1.6)
		_say("Plumps! %s putosi järveen." % ("Muikku" if at.kind == "muikku" else at.kind.capitalize()), 1.4)
	var ns := minf(_s + PULL, NET_LEN)
	if n.snag >= 0.0 and _s < n.snag and ns >= n.snag:
		ns = n.snag
		_snagged = true
		n.snag = -1.0
		_say("Verkko takertui pohjaan!", 1.6)
		Sfx.play("body_fall", -12.0, 0.6)
	# Pysähdytään seuraavan kalan kohdalle laidalla.
	for f in n.fish:
		if f.state == "net" and f.f > _s + 0.01 and f.f <= ns:
			ns = f.f
			break
	_s = ns
	_pos = _lift_pos()
	Sfx.play("cloth", -9.0, randf_range(0.8, 1.1))
	_drip.position = _path(U_GUN * 0.55)
	_drip.restart()
	_drip.emitting = true
	if _s >= NET_LEN - 0.001 and _fish_at_gunwale() == null:
		_net_done()


## Laidalla oleva kala irti ja laatikkoon.
func pick() -> void:
	if _state != "lift":
		return
	var at = _fish_at_gunwale()
	if at == null:
		return
	at.state = "box"
	_hand_side = 1
	_hand_t = 1.0
	match at.kind:
		"muikku":
			_r.muikut += 1
			_r.kg += MUIKKU_KG
		"ahven":
			_r.ahvenet += 1
			_r.kg += AHVEN_KG
			_say("Ahven seassa. Sekin kelpaa.", 1.2)
		"kiiski":
			_r.kiisket += 1
			_say("Kiiski! Piikit sormiin ja limaa joka paikkaan.", 1.6)
	Sfx.play("pickup", -6.0, randf_range(1.2, 1.5))
	if at.node != null:
		var nd: Node3D = at.node
		at.node = null
		var to := _box_fish.position + Vector3(randf_range(-0.2, 0.2), _box_fish.get_child_count() * 0.004, randf_range(-0.12, 0.12))
		var tw := create_tween()
		tw.tween_property(nd, "position", (nd.position + to) / 2.0 + Vector3(0, 0.35, 0), 0.18)
		tw.tween_property(nd, "position", to, 0.18)
		tw.parallel().tween_property(nd, "rotation", Vector3(0, randf_range(-1.4, 1.4), PI / 2.0), 0.18)
		tw.tween_callback(func() -> void:
			nd.reparent(_box_fish, true))
	if _s >= NET_LEN - 0.001 and _fish_at_gunwale() == null:
		_net_done()


## Löysää: pohjaan takertunut verkko irtoaa hetken päästä.
func loosen() -> void:
	if _state != "lift" or not _snagged or _slack_t > 0.0:
		return
	_slack_t = 0.8
	_tension = 0.0
	_s = maxf(0.0, _s - 0.2)
	_pos = _lift_pos()
	Sfx.play("cloth", -10.0, 0.7)


func _tear() -> void:
	var n: Dictionary = _nets[_cur]
	_snagged = false
	_tension = 0.0
	_r.torn += 1
	# Seuraavan 2,5 m:n kalat karkaavat repeämästä.
	for f in n.fish:
		if f.state == "net" and f.f > _s and f.f < _s + 2.5:
			f.state = "lost"
			_r.lost += 1
			if f.node != null:
				f.node.queue_free()
				f.node = null
	Sfx.play("lose", -8.0)
	_say("Ritsch! Verkko repesi, ja muikut karkasivat reiästä. Aarne ei tykkää.", 2.4)


func _net_done() -> void:
	var n: Dictionary = _nets[_cur]
	n.done = true
	_r.nets += 1
	for b in n.buoys:
		b.visible = false
	for fl in n.floats:
		fl[0].visible = false
	_net_strip.visible = false
	for fo in _strip_floats:
		fo.visible = false
	_fold_oars(false)
	_state = "row"
	_cur = -1
	_me.position = Vector3(0, 0.05, 0.25)
	_me.rotation.y = 0.0
	_me.play("Sitting_Idle", 0.15)
	Sfx.play("win_small", -6.0)
	_say("Verkko nostettu. %s" % ("Seuraavan verkon lippu näkyy järvellä." if _r.nets < _nets.size() else "Kaikki verkot veneessä: takaisin laituriin."), 3.0)


## Verkon nauha laidan yli, kohot ja kalat polulla; nostettu verkko kasana veneen pohjalla.
func _update_net_visual() -> void:
	if _cur < 0:
		return
	var n: Dictionary = _nets[_cur]
	var am := ImmediateMesh.new()
	am.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 10
	var half := 0.24
	for i in steps:
		var u0 := U_GUN * i / steps
		var u1 := U_GUN * (i + 1) / steps
		var p0 := _path(u0)
		var p1 := _path(u1)
		var w0 := Vector3(0, 0, half).rotated(Vector3.UP, 0.0)
		for q in [[p0 - w0, Vector2(0, (u0 + _s) * 2.0)], [p1 - w0, Vector2(0, (u1 + _s) * 2.0)], [p1 + w0, Vector2(1, (u1 + _s) * 2.0)],
				[p0 - w0, Vector2(0, (u0 + _s) * 2.0)], [p1 + w0, Vector2(1, (u1 + _s) * 2.0)], [p0 + w0, Vector2(1, (u0 + _s) * 2.0)]]:
			am.surface_set_uv(q[1])
			am.surface_add_vertex(q[0])
	# Laidalta kasaan.
	var g := _path(U_GUN)
	var pile := Vector3(0.3, 0.02, 0.4)
	var wv := Vector3(0, 0, half)
	for q in [[g - wv, Vector2(0, 0)], [pile - wv, Vector2(0, 1)], [pile + wv, Vector2(1, 1)], [g - wv, Vector2(0, 0)], [pile + wv, Vector2(1, 1)], [g + wv, Vector2(1, 0)]]:
		am.surface_set_uv(q[1])
		am.surface_add_vertex(q[0])
	am.surface_end()
	_net_strip.mesh = am
	# Kohot verkon yläpaulassa liikkuvat verkon mukana laidan yli.
	if _strip_floats.is_empty():
		for i in 4:
			var fo := B.mesh(_boat, B.cyl(0.045, 0.045, 0.11, 8), Vector3.ZERO, Color(0.95, 0.55, 0.15), Vector3(90, 0, 0))
			_strip_floats.append(fo)
	for i in _strip_floats.size():
		var fu := fmod(_s + i * 0.7, 0.7 * _strip_floats.size())
		var fo: Node3D = _strip_floats[i]
		fo.visible = fu <= U_GUN + 0.3
		fo.position = _path(minf(fu, U_GUN)) + Vector3(0, 0.03, -half) if fu <= U_GUN else _path(U_GUN).lerp(Vector3(0.3, 0.05, 0.4), (fu - U_GUN) / 0.3) + Vector3(0, 0.03, -half)
	var k := clampf((_r.nets * NET_LEN + _s) / (NET_LEN * NETS), 0.0, 1.0)
	_pile.scale = Vector3(0.5, 0.18, 0.55) * (0.3 + 0.7 * sqrt(k)) if k > 0.0 else Vector3.ZERO
	# Kohot: vedessä olevat näkyvät, nostetut piiloon.
	for fl in n.floats:
		fl[0].visible = fl[1] > _s + 0.9
	# Kalat polulla (u = f - _s matkaa jäljellä laidalle): näkyvät, kun ne ovat pinnan lähellä.
	for f in n.fish:
		if f.state != "net":
			continue
		var u: float = U_GUN - (f.f - _s)
		if u < -0.1:
			continue
		if f.node == null:
			f.node = _fish_node(f.kind)
			_boat.add_child(f.node)
		var nd: Node3D = f.node
		nd.position = _path(u) + Vector3(0, 0.02, 0.02)
		nd.rotation = Vector3(0.3 + sin(_t * 9.0 + f.f) * 0.15, PI / 2.0 + sin(_t * 7.0 + f.f) * 0.3, 0)


func _pose_lift() -> void:
	var inv := _me.transform.affine_inverse()
	var g := _path(U_GUN)
	var reach := _path(U_GUN * 0.6)
	for side in [["_l", -1], ["_r", 1]]:
		var pull_k := _hand_t if side[1] == _hand_side else 0.0
		# Vetävä käsi: ulkona verkolla -> laidan yli sisään; toinen pitää laidalla.
		var tgt: Vector3 = g + Vector3(-0.05, 0.02, side[1] * 0.12) if pull_k <= 0.0 else reach.lerp(g + Vector3(-0.25, 0.05, 0.0), 1.0 - pull_k)
		_me.set_ik("arm" + side[0], "upperarm" + side[0], "lowerarm" + side[0], "hand" + side[0],
			inv * tgt, inv * (tgt + Vector3(-0.3, -0.4, side[1] * 0.4)))


## Nostokamera: verkon puolelta etuviistosta ja ylhäältä (nostaja vetää verkkoa kameraa kohti). Katse pään ja laidan
## kohdan puoliväliin hieman alas; etäisyys haetaan niin, että muikku (0,2 m) on ruudulla n. 60 px. Projisoidaan
## laidan kohta, kalan pituus ja pää; suunta valitaan muutamasta, jotta pää ei osu laidan kohdan päälle.
func _frame_lift() -> void:
	_apply_boat()
	var size := Vector2(get_viewport().get_visible_rect().size)
	var gl := _path(U_GUN)
	var hl := _me.position + Vector3(0, 0.95, 0)
	var target_l := gl.lerp(hl, 0.45) + Vector3(0, -0.1, 0)
	_cam.fov = 50.0
	var best := INF
	var best_off := Vector3(2.2, 1.8, -1.6)
	for dir: Vector3 in [Vector3(1.0, 1.0, -0.6), Vector3(1.0, 0.8, -0.9), Vector3(1.0, 1.2, -0.3), Vector3(1.0, 0.9, -0.2), Vector3(0.8, 1.1, -1.0)]:
		for di in 14:
			var dist := 1.4 + di * 0.2
			var off := target_l + dir.normalized() * dist
			_cam.global_position = _boat.to_global(off)
			_cam.look_at(_boat.to_global(target_l), Vector3.UP)
			var pg := _cam.unproject_position(_boat.to_global(gl))
			var fl := pg.distance_to(_cam.unproject_position(_boat.to_global(gl + Vector3(0, 0, 0.2))))
			var ph := _cam.unproject_position(_boat.to_global(hl))
			var err := absf(fl - 60.0) / 30.0
			if not Rect2(size * Vector2(0.1, 0.25), size * Vector2(0.8, 0.65)).has_point(ph) or not Rect2(size * 0.15, size * 0.7).has_point(pg):
				err += 3.0
			if ph.distance_to(pg) < 90.0:
				err += 2.0
			if err < best:
				best = err
				best_off = off
	_cam.set_meta("lift_off", best_off)
	_cam.set_meta("lift_at", target_l)
	_cam_lift()


func _cam_lift() -> void:
	var off: Vector3 = _cam.get_meta("lift_off", Vector3(2.2, 1.8, -1.6))
	var at: Vector3 = _cam.get_meta("lift_at", _path(U_GUN))
	_cam.global_position = _boat.to_global(off)
	_cam.look_at(_boat.to_global(at), Vector3.UP)


func _apply_boat() -> void:
	var bob := sin(_t * 1.3) * 0.03
	_boat.position = _pos + Vector3(0, 0.12 + bob, 0)
	var tilt := 0.06 if _state == "lift" else 0.0  # nostaja painaa oikeaa laitaa
	_boat.rotation = Vector3(sin(_t * 0.9) * 0.02, _yaw, sin(_t * 1.1) * 0.03 + _turn_v * 0.04 - tilt)
	for n in _nets:
		for b in n.buoys:
			b.rotation.z = sin(_t * 1.7 + b.position.x) * 0.08
	if _state == "lift":
		_cam_lift()


# ---------- Loppu ----------

## Laituriin: vene liukuu paikalleen ja peli päättyy.
func dock_in() -> void:
	if _state != "row":
		return
	_state = "dock"
	_r.home = true
	var from_pos := _pos
	var from_yaw := _yaw
	var to_yaw := start.basis.get_euler().y
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_pos = from_pos.lerp(start.origin, k)
		_yaw = lerp_angle(from_yaw, to_yaw, k), 0.0, 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_state = "end"
	finished.emit(_r.duplicate())


## Testi ja Esc: lopetus järvellä (main.gd tuo pelaajan laiturille).
func quit() -> void:
	if _state == "end":
		return
	_state = "end"
	finished.emit(_r.duplicate())


func _unhandled_input(event: InputEvent) -> void:
	if not bot and event.is_action_pressed("ui_cancel") and _state in ["row", "lift"]:
		get_viewport().set_input_as_handled()
		quit()


func _say(text: String, t := 2.5) -> void:
	_msg.text = text
	_msg_t = t


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_hint = preload("res://scripts/hint_bar.gd").new()
	_hint.compact = true
	_hint.centered = true
	_ui.add_child(_hint)
	_msg = B.ui_label(_ui, Vector2(0, 90), 30, HORIZONTAL_ALIGNMENT_CENTER)
	_count = B.ui_label(_ui, Vector2(0, 20), 26, HORIZONTAL_ALIGNMENT_RIGHT)


## Testi.
func state() -> Dictionary:
	return {"state": _state, "s": _s, "cur": _cur, "snagged": _snagged, "nets": _nets, "pos": _pos, "r": _r,
		"at": _fish_at_gunwale()}


func row_to(p: Vector3) -> void:
	_bot_row = p
