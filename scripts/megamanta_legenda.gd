extends CanvasLayer
## Legendaarinen hetki "megamanta" (Mega Mantan kuningas): jääkäri Heikkisen ennätyksen ensimmäinen rikkominen Mantan
## Grillin Mega Manta -haasteessa lavastetaan terassin pihapöydässä (megamanta_game.gd käynnistää haasteen lopussa;
## pohja piirakka_legenda.gd). Vaiheet:
##   lasku    viimeinen pala suuhun, koko pöytä huutaa määrän, kuningas nojaa taakse kädet vatsalla (laaja kuva etupäästä)
##   paperit  Heikkinen tulee pöydän päähän ja laskee rypistetyt rasvapaperit sormella yksi kerrallaan
##   mitta    "Pienemmät sämpylät!" Heikkinen mittaa myyjän tuoman Mega Mantan rullamitalla: 32 cm, niinku aina
##   taulu    myyjä vetää tussilla viivan Heikkisen nimen yli ja teippaa alle lapun, johon kirjoittaa uuden nimen
##   royhtays Heikkinen vaatii uusintaa naama kuninkaan naamassa, kuningas röyhtäisee tulisen pilven, Heikkinen perääntyy
##   otsikko  kuningas taulun vieressä nyrkki ylhäällä, Heikkinen kädet puuskassa, kultainen MEGA MANTAN KUNINGAS
## Koordinaatit haasteen kehyksessä (game = megamanta_game.gd, kajaani.manta_frame): origo pöydän keskellä lattialla,
## -Z kioskin kylki ja ennätystaulu (game.board), pelaajan penkki z = +0.7, pöydän takapää +back * X. Hahmojen etu -Z.

signal finished

const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const Room := preload("res://scripts/ilta_room.gd")
const Looks := preload("res://scripts/looks.gd")
const Game := preload("res://scripts/megamanta_game.gd")

const RATE := 22050.0
const ORDER := ["lasku", "paperit", "mitta", "taulu", "royhtays", "otsikko"]
const TABLE_Y := Game.TABLE_Y
const SEAT := Vector3(0.0, 0.0, 0.7)  # pelaajan paikka ulommalla penkillä, katse -Z (pöytään ja kioskiin)
const PAPER_COL := Color(0.96, 0.94, 0.87)
const WORDS := ["Yks", "Kaks", "Kolme", "Neljä", "Viis", "Kuus", "Seittemän", "Kaheksan"]
const FONT := 30  # ennätystaulun fontti (kajaani.gd manta_board)
## Muistot seuraavissa haasteissa (megamanta_game.gd recall).
const MUISTO := [["heikkinen", "Mää mittasin ne sämpylät viimeks. En silti usko."],
	["myyja", "Kuningas tuli puolustaan ennätystä!"],
	["heikkinen", "Tänään mää lasken paperit ite. Ja tarkkaan."]]

var game: Node3D  # megamanta_game.gd (haasteen kehys)
var people := {}  # game._people: myyja, heikkinen, paperimies, opiskelija
var bites := 17
var back := 1.0
var phase := ""
var _t := 0.0
var _dur := {}
var _cam: Camera3D
var _ui: Control
var _keys: Node
var _story := ""
var _bub := {}  # hahmo -> repliikki
var _once := {}
var _me: Node3D  # pelaajan hahmo (Looks.player)
var _papers: Array[Node3D] = []
var _piece: Node3D  # viimeinen pala pelaajan kädessä
var _pie: Node3D  # vertailusämpylä
var _tape_case: Node3D
var _tape: Node3D
var _hook: Node3D
var _marker: Node3D
var _strike: MeshInstance3D
var _note: Node3D
var _note_lab: Label3D
var _plate: Node3D
var _cloud: Array = []  # tulinen röyhtäys [paikka, nopeus, ikä]
var _sfx: AudioStreamPlayer
var _shake := 0.0
var _orig := {}  # hahmo -> [paikka, kulma, animaatio]
var _note_text := ""
var _board := Vector3(0, 1.95, -2.58)  # taulun keskipiste (game.board)
var _board_h := 0.75
var _holder := "Jääkäri Heikkinen"
var _n := 3  # papereita (Mega Mantoja, viimeinen voi olla kesken)
var _pie_at := Vector3.ZERO


func _ready() -> void:
	layer = 7
	_ui = Control.new()
	_ui.anchor_right = 1.0
	_ui.anchor_bottom = 1.0
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_keys.set_text("%s ohita" % Settings.cap("interact"))
	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "SFX"
	add_child(_sfx)
	_n = ceili(bites / float(Game.BITES))
	_dur = {"lasku": 3.8, "paperit": 0.5 + _n * 0.6 + 2.0, "mitta": 5.2, "taulu": 5.6, "royhtays": 4.6, "otsikko": 6.0}
	_note_text = "Paapelin mies — %s" % Game.mantas_num(bites)
	if "board" in game and game.board != null:
		var bd: Node3D = game.board
		_board = game.to_local(bd.global_position)
		_board_h = float(bd.get_meta("height", 0.75))
	if "record_holder" in game:
		_holder = game.record_holder
	_pie_at = Vector3(back * 0.6, TABLE_Y + 0.004, -0.05)
	for k in people:
		var c: Node3D = people[k]
		_orig[c] = [c.position, c.rotation.y, c.get_meta("pose", "Idle")]
	_cam = Camera3D.new()
	game.add_child(_cam)
	_cam.current = true
	_build_props()
	_begin("lasku")


func _exit_tree() -> void:
	for n in [_cam, _me, _pie, _tape_case, _tape, _hook, _strike, _note, _plate]:
		if is_instance_valid(n):
			n.queue_free()
	for p in _papers:
		if is_instance_valid(p):
			p.queue_free()


# --- Rekvisiitta --------------------------------------------------------------------

func _build_props() -> void:
	_me = Looks.make(game, Looks.player())
	_me.name = "Kuningas"
	_seat_me()
	# Viimeinen pala oikeassa kädessä: sämpylän pää samoista paloista kuin haasteessa.
	_piece = Node3D.new()
	var s := Node3D.new()
	_piece.add_child(s)
	s.position = Vector3(-(Game.BITES - 1) / 2.0 * Game.SLICE + Game.HL - Game.SLICE / 2.0, 0, 0)
	Game.manta_slice(s, Game.BITES - 1)
	_me.attach("hand_r", _piece, Vector3(0.0, 0.06, 0.02))
	_piece.rotation = Vector3(0.0, 0.0, PI / 2.0)
	# Tyhjä tarjotin murusineen ja kastikejälkineen pöydän etupäähän.
	_plate = Node3D.new()
	game.add_child(_plate)
	_plate.position = Vector3(-back * 0.3, TABLE_Y, 0.05)
	var tc := Color(0.75, 0.12, 0.1)
	B.mesh(_plate, B.boxm(Vector3(0.44, 0.012, 0.32)), Vector3(0, 0.006, 0), tc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in 14:
		var col: Color = [Game.LETTUCE, Game.CRUST, Game.CHEESE, Game.ORANGE][i % 4]
		var crumb := B.mesh(_plate, B.boxm(Vector3(0.012, 0.004, 0.008) * rng.randf_range(0.7, 1.4)),
			Vector3(rng.randf_range(-0.18, 0.18), 0.014, rng.randf_range(-0.13, 0.13)), col)
		crumb.rotation.y = rng.randf() * TAU
	for i in 3:
		var smear := B.mesh(_plate, B.cyl(0.02, 0.02, 0.002, 10), Vector3(rng.randf_range(-0.15, 0.15), 0.013, rng.randf_range(-0.1, 0.1)),
			Game.ORANGE if i != 1 else Game.WHITE)
		smear.scale = Vector3(1.8, 1.0, 0.8)
	for i in _n:
		_papers.append(_paper(i))
	# Vertailusämpylä pöydän takapäässä paperin päällä, pituus Z:n suuntaan (Heikkinen mittaa sen edestään).
	_pie = Node3D.new()
	game.add_child(_pie)
	_pie.position = _pie_at
	_pie.rotation.y = PI / 2.0
	B.mesh(_pie, B.boxm(Vector3(0.38, 0.003, 0.17)), Vector3(0, -0.002, 0), PAPER_COL).rotation.y = 0.06
	for k in Game.BITES:
		var sl := Node3D.new()
		sl.position = Vector3((k - (Game.BITES - 1) / 2.0) * Game.SLICE, 0, 0)
		_pie.add_child(sl)
		Game.manta_slice(sl, k, false)
	_pie.visible = false
	# Rullamitta: keltainen kotelo mustin kyljin, teräsnauha mittamerkein ja koukku.
	_tape_case = Node3D.new()
	game.add_child(_tape_case)
	var yel := Color(0.98, 0.78, 0.08)
	B.mesh(_tape_case, B.boxm(Vector3(0.075, 0.072, 0.034)), Vector3.ZERO, yel).material_override = Game._gloss(yel, 0.35)
	for z in [-0.018, 0.018]:
		B.mesh(_tape_case, B.cyl(0.026, 0.026, 0.004, 16), Vector3(0, 0, z), Color(0.08, 0.08, 0.09), Vector3(90, 0, 0))
		B.mesh(_tape_case, B.cyl(0.008, 0.008, 0.006, 10), Vector3(0, 0, z * 1.15), Color(0.75, 0.75, 0.78), Vector3(90, 0, 0))
	B.mesh(_tape_case, B.boxm(Vector3(0.022, 0.03, 0.036)), Vector3(0.03, 0.03, 0), Color(0.12, 0.12, 0.13))
	_tape_case.visible = false
	_tape = Node3D.new()
	game.add_child(_tape)
	var strip := B.mesh(_tape, B.boxm(Vector3(1.0, 0.0025, 0.02)), Vector3(0.5, 0, 0), Color(0.98, 0.84, 0.15))
	strip.name = "Nauha"
	for i in 50:
		var tick := B.mesh(_tape, B.boxm(Vector3(0.0018, 0.003, 0.012 if i % 5 == 0 else 0.006)), Vector3(i * 0.02, 0.0005, -0.004), Color(0.05, 0.05, 0.05))
		tick.set_meta("x", i * 0.02)
	_tape.visible = false
	_hook = Node3D.new()
	game.add_child(_hook)
	B.mesh(_hook, B.boxm(Vector3(0.004, 0.03, 0.022)), Vector3(0, -0.012, 0), Color(0.78, 0.78, 0.82))
	_hook.visible = false
	# Tussi myyjän käteen (piiloon, kunnes taulu).
	_marker = Node3D.new()
	B.mesh(_marker, B.cyl(0.009, 0.009, 0.13, 10), Vector3.ZERO, Color(0.95, 0.95, 0.95))
	B.mesh(_marker, B.cyl(0.0095, 0.0095, 0.04, 10), Vector3(0, 0.055, 0), Color(0.1, 0.25, 0.75))
	B.mesh(_marker, B.cyl(0.003, 0.006, 0.014, 8), Vector3(0, -0.071, 0), Color(0.1, 0.25, 0.75))
	(people.myyja as Node3D).attach("hand_r", _marker, Vector3(0, 0.07, 0.03))
	_marker.visible = false


## Rypistetty rasvapaperi (yksi Mega Manta): limittäiset rypyt, rasvatäplä ja oranssi kastiketahra.
func _paper(i: int) -> Node3D:
	var p := Node3D.new()
	game.add_child(p)
	p.position = _paper_at(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41 + i * 13
	for k in 6:
		var col := PAPER_COL.darkened(rng.randf_range(0.0, 0.12))
		var m := B.mesh(p, B.boxm(Vector3(0.07, 0.045, 0.06) * rng.randf_range(0.8, 1.1)),
			Vector3(rng.randf_range(-0.02, 0.02), 0.03 + rng.randf_range(-0.008, 0.008), rng.randf_range(-0.02, 0.02)), col)
		m.rotation = Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(-0.9, 0.9))
	var spot := B.mesh(p, B.sphere(0.018, 8), Vector3(0.016, 0.058, 0.01), Color(0.85, 0.68, 0.42))
	spot.scale = Vector3(1.0, 0.25, 0.8)
	var sauce := B.mesh(p, B.sphere(0.012, 8), Vector3(-0.02, 0.054, -0.014), Game.ORANGE)
	sauce.scale = Vector3(1.2, 0.3, 0.9)
	return p


## Paperit rivissä pöydän takapäästä etupäätä kohti (Heikkinen osoittaa ne pöydän päästä).
func _paper_at(i: int) -> Vector3:
	return Vector3(back * (0.5 - i * 0.15), TABLE_Y, -0.12)


func _seat_me() -> void:
	_me.rotation.y = 0.0
	_me.play("Sitting_Idle", 0.0)
	_me.anim.advance(0.01)
	var pelvis: Vector3 = _me.basis * _me.bone_position("pelvis")
	_me.position = SEAT + Vector3(-pelvis.x, 0.02, -pelvis.z)


func _place(c: Node3D, at: Vector3, look_at: Vector3) -> void:
	c.position = at
	c.rotation.y = B.yaw_to(_flat(look_at - at))


# --- Vaiheet --------------------------------------------------------------------------

func _begin(p: String) -> void:
	phase = p
	_t = 0.0
	_once.clear()
	_bub.clear()
	var hk: Node3D = people.heikkinen
	var my: Node3D = people.myyja
	var pm: Node3D = people.paperimies
	var op: Node3D = people.opiskelija
	match p:
		"lasku":
			_story = "Viimeinen pala lähtee. Koko terassi laskee ääneen."
			for k in people:
				var c: Node3D = people[k]
				c.rotation.y = B.yaw_to(_flat(SEAT - c.position))
			Sfx.play("pickup", -10.0, 0.7)
		"paperit":
			_story = "Heikkinen ei usko. Hän laskee rasvapaperit itse."
			_piece.visible = false
			_me.clear_ik()
			hk.clear_ik()
			_place(hk, Vector3(back * 1.12, 0, -0.12), Vector3(0, 0, -0.12))
			hk.play("Idle", 0.1)
			# Myyjä ja paperimies Heikkisen taakse katsomaan (kioskin puoli jää kameralle).
			_place(my, Vector3(back * 1.5, 0, -0.75), _paper_at(0))
			_place(pm, Vector3(back * 1.8, 0, 0.65), _paper_at(0))
			_place(op, Vector3(back * 1.95, 0, -0.15), _paper_at(0))
			Sfx.play("step_hard", -10.0, 0.9)
		"mitta":
			_story = "\"Pienemmät sämpylät!\" Myyjä tuo vertailun, Heikkinen kaivaa rullamitan."
			for pp in _papers:
				pp.position = _paper_at(_papers.find(pp))
			hk.clear_ik()
			hk.clear_overrides()
			hk.play("Idle", 0.15)
			_place(hk, Vector3(back * 1.02, 0, _pie_at.z), _pie_at)
			hk.rotation.y = B.yaw_to(Vector3(-back, 0, 0))
			_place(my, Vector3(back * 1.15, 0, -0.75), _pie_at)
			my.play("Idle", 0.1)
			_pie.visible = true
			_tape_case.visible = true
			_tape.visible = true
			_hook.visible = true
			Sfx.play("rattle", -14.0, 2.0)
		"taulu":
			_story = "Myyjä vetää tussilla viivan Heikkisen yli ja teippaa alle lapun."
			hk.clear_ik()
			_tape_case.visible = false
			_tape.visible = false
			_hook.visible = false
			my.clear_ik()
			_place(my, Vector3(_board.x + 0.38, 0, _board.z + 0.42), _board + Vector3(0.38, 0, 0))
			my.play("Idle", 0.1)
			_marker.visible = true
			_place(hk, Vector3(_board.x + 1.15, 0, _board.z + 1.3), _board)
			_arms_crossed(hk)
			_place(pm, Vector3(_board.x - 1.2, 0, _board.z + 1.45), _board)
			_build_board_marks()
		"royhtays":
			_story = "Heikkinen vaatii uusintaa naama kuninkaan naamassa."
			my.clear_ik()
			_marker.visible = false
			_me.clear_ik()
			_me.clear_overrides()
			_place(_me, Vector3(back * 0.3, 0, 1.35), Vector3(back * 2.0, 0, 1.35))
			_me.play("Idle", 0.15)
			hk.clear_ik()
			_place(hk, Vector3(back * 0.98, 0, 1.35), Vector3(0, 0, 1.35))
			hk.play("Idle_Talking", 0.1)
			_place(op, Vector3(back * 1.55, 0, 0.95), Vector3(back * 0.65, 0, 1.35))
			_place(pm, Vector3(back * 1.75, 0, 1.8), Vector3(back * 0.65, 0, 1.35))
			_place(my, Vector3(back * 1.55, 0, 0.55), Vector3(back * 0.65, 0, 1.35))
		"otsikko":
			_story = ""
			_cloud.clear()
			_me.clear_ik()
			_me.clear_overrides()
			_place(_me, Vector3(_board.x - 0.85, 0, _board.z + 0.55), Vector3(_board.x - 0.7, 0, 3.0))
			_me.play("Idle", 0.1)
			hk.clear_ik()
			hk.clear_overrides()
			_place(hk, Vector3(_board.x + 0.75, 0, _board.z + 0.9), _me.position)
			hk.play("Idle", 0.1)
			_arms_crossed(hk)
			_place(my, Vector3(_board.x - 1.55, 0, _board.z + 0.8), _me.position)
			_place(op, Vector3(_board.x - 2.1, 0, _board.z + 1.55), _me.position)
			_place(pm, Vector3(_board.x + 1.35, 0, _board.z + 1.25), _me.position)
			op.play("Idle_Talking", 0.1)
			Sfx.play("win", -4.0)


func _process(delta: float) -> void:
	_t += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	_ui.queue_redraw()
	if Input.is_action_just_pressed("interact"):
		if phase != "otsikko":
			_sfx.stop()
			_begin("otsikko")
		elif _t > 1.2:
			_finish()
			return
	match phase:
		"lasku":
			_step_lasku()
		"paperit":
			_step_paperit()
		"mitta":
			_step_mitta()
		"taulu":
			_step_taulu()
		"royhtays":
			_step_royhtays()
		"otsikko":
			_step_otsikko()
	for c: Array in _cloud:
		c[2] += delta
		c[0] += (c[1] as Vector3) * delta
		c[1] *= 1.0 - delta * 0.9
	_cloud = _cloud.filter(func(c: Array) -> bool: return c[2] < 2.4)
	if phase != "" and _t >= float(_dur[phase]):
		var i := ORDER.find(phase)
		if i == ORDER.size() - 1:
			_finish()
		else:
			_begin(ORDER[i + 1])


## Testi ja ohitus: suoraan vaiheeseen p (rekvisiitta kuten kohtauksessa).
func jump_to(p: String) -> void:
	_begin(p)


func _finish() -> void:
	if phase == "":
		return
	phase = ""
	_sfx.stop()
	for c: Node3D in _orig:
		c.clear_ik()
		c.clear_overrides()
		c.position = _orig[c][0]
		c.rotation.y = _orig[c][1]
		c.play(_orig[c][2], 0.2)
	if people.has("heikkinen"):
		Game.arms_crossed(people.heikkinen)
	if is_instance_valid(_marker):
		_marker.queue_free()
	finished.emit()
	queue_free()


func _step_lasku() -> void:
	var head := _bone(_me, "Head")
	var mouth := head + Vector3(0, -0.07, -0.13)
	var eat := clampf(_t / 0.5, 0.0, 1.0) * (1.0 - clampf((_t - 0.9) / 0.3, 0.0, 1.0))
	var lean := _ease(clampf((_t - 1.3) / 0.7, 0.0, 1.0))
	if _t < 1.2:
		var rest := _me.to_global(_me.bone_position("upperarm_r") + Vector3(0.12, -0.3, -0.3))
		_hand_to(_me, "_r", game.to_global(game.to_local(rest).lerp(mouth, eat)), Vector3(0.45, -0.5, 0.2))
		_me.set_ik_orient("arm_r", Pose.palm_on(Vector3(-0.3, 0.4, -1.0).normalized(), Vector3(-1, 0, 0), false), 1.0)
	else:
		_piece.visible = false
		_hands_on_belly(lean)
	if _t > 0.95 and not _once.has("gulp"):
		_once.gulp = true
		Sfx.play("pickup", -8.0, 0.55)
		Sfx.play("win_small", -8.0, 1.2)
	_me.set_override("spine_01", Vector3.RIGHT, 0.22 * lean)
	_me.set_override("spine_02", Vector3.RIGHT, 0.16 * lean)
	_me.set_override("neck_01", Vector3.RIGHT, -0.12 * lean)
	if _t > 1.0 and not _once.has("count"):
		_once.count = true
		_say("paperimies", "%s!" % Game.mantas_text(bites).to_upper())
		for k in ["myyja", "paperimies", "opiskelija"]:
			(people[k] as Node3D).play("Idle_Talking", 0.1)
	if _t > 2.3 and not _once.has("myyja"):
		_once.myyja = true
		_bub.clear()
		_say("myyja", "Uus ennätys! Missä se tussi on?")
	# Laaja kuva pöydän etupäästä: kuningas penkillä, pöytä ja koko porukka kioskin edessä.
	var eye := Vector3(-back * 1.75, 1.5, 0.75)
	var look := Vector3(back * 0.35, 0.98, -0.35)
	_cam_at(eye.lerp(Vector3(-back * 1.45, 1.4, 0.65), _ease(clampf(_t / _dur.lasku, 0.0, 1.0))), look, 52.0)


func _step_paperit() -> void:
	var hk: Node3D = people.heikkinen
	var lean := _ease(clampf((_t - 0.2) / 0.4, 0.0, 1.0))
	hk.set_override("spine_01", Vector3.RIGHT, -0.32 * lean)
	hk.set_override("spine_02", Vector3.RIGHT, -0.26 * lean)
	hk.set_override("neck_01", Vector3.RIGHT, 0.4 * lean)
	_hands_on_belly(1.0)
	var step := 0.6
	var i := int(floor((_t - 0.5) / step))
	if _t >= 0.5 and i < _n:
		var u := fmod(_t - 0.5, step) / step
		# Sormi osoittaa paperia ojennetulla kädellä: käsi olan ja paperin suoralle käsivarren mitan päähän.
		var shp := _bone(hk, "upperarm_r")
		var reach := shp.distance_to(_bone(hk, "lowerarm_r")) + _bone(hk, "lowerarm_r").distance_to(_bone(hk, "hand_r"))
		var aim_prev := _paper_at(maxi(i - 1, 0)) + Vector3(0, 0.04, 0)
		var aim := aim_prev.lerp(_paper_at(i) + Vector3(0, 0.04, 0), _ease(minf(u * 2.5, 1.0)))
		var at := shp + (aim - shp).normalized() * reach * (0.9 + 0.07 * sin(u * PI))
		_hand_to(hk, "_r", game.to_global(at), Vector3(0.4, -0.5, 0.1))
		var fwd := game.to_local(hk.to_global(Vector3(0, 0, -1))) - game.to_local(hk.to_global(Vector3.ZERO))
		hk.set_ik_orient("arm_r", Pose.palm_down((fwd.normalized() + Vector3(0, -0.6, 0)).normalized(), false), 1.0)
		var key := "p%d" % i
		if u > 0.35 and not _once.has(key):
			_once[key] = true
			Sfx.play("cloth", -14.0, 1.6 + i * 0.05)
			_say("heikkinen", "%s..." % WORDS[mini(i, WORDS.size() - 1)])
		_papers[i].position = _paper_at(i) + Vector3(0, 0.015 * maxf(0.0, 1.0 - absf(u - 0.5) * 3.0), 0)
	elif i >= _n:
		hk.clear_ik()
		if not _once.has("end"):
			_once.end = true
			_say("heikkinen", "...%s. Ja vielä palaki. Ei voi olla." % WORDS[mini(_n - 1, WORDS.size() - 1)].to_lower()
				if bites % Game.BITES != 0 else "...%s. Ei voi olla." % WORDS[mini(_n - 1, WORDS.size() - 1)].to_lower())
	# Kioskin puolelta: paperit edessä isona, Heikkinen pöydän päässä kumarassa, kuningas taustalla.
	var mid := _paper_at(0).lerp(_paper_at(_n - 1), 0.5)
	var eye := mid + Vector3(-back * 0.35, 0.72, -1.45)
	var look := mid.lerp(_bone(hk, "Head"), 0.5)
	_cam_at(eye, look, 42.0)


func _step_mitta() -> void:
	var hk: Node3D = people.heikkinen
	var my: Node3D = people.myyja
	var hl := Game.HL * 0.97
	var a := _pie_at + Vector3(0, 0.1, -hl)
	var b := _pie_at + Vector3(0, 0.1, hl)
	var right_end := a if _side_of(hk, a) > 0.0 else b
	var left_end := b if right_end == a else a
	var pull := _ease(clampf((_t - 0.9) / 0.8, 0.0, 1.0))
	var lean := _ease(clampf((_t - 0.4) / 0.5, 0.0, 1.0))
	hk.set_override("spine_01", Vector3.RIGHT, -0.45 * lean)
	hk.set_override("spine_02", Vector3.RIGHT, -0.38 * lean)
	hk.set_override("neck_01", Vector3.RIGHT, 0.4 * lean)
	var case_at := right_end + Vector3(0.0, 0.03, 0.0) + (right_end - left_end).normalized() * 0.035
	var hook_at := right_end.lerp(left_end, pull)
	var dir := (left_end - right_end).normalized()
	var yaw := atan2(-dir.z, dir.x)
	_tape_case.position = case_at
	_tape_case.rotation = Vector3(0, yaw, 0)
	_hook.position = hook_at
	_hook.rotation.y = yaw
	var start := case_at + Vector3(0, -0.028, 0) + dir * 0.035
	var len := maxf((hook_at - start).dot(dir), 0.001)
	_tape.position = start
	_tape.rotation = Vector3(0, yaw, 0)
	var nauha: Node3D = _tape.get_node("Nauha")
	nauha.scale = Vector3(len, 1, 1)
	nauha.position = Vector3(len / 2.0, 0, 0)
	for t in _tape.get_children():
		if t.has_meta("x"):
			(t as Node3D).visible = float(t.get_meta("x")) < len
	var down := Vector3(-back, -0.4, 0)
	_hand_to(hk, "_r", game.to_global(case_at + Vector3(0, 0.035, 0)), Vector3(0.4, -0.5, 0.1))
	hk.set_ik_orient("arm_r", Pose.palm_down(((left_end - right_end).normalized() * 0.3 + down).normalized(), false), 1.0)
	_hand_to(hk, "_l", game.to_global(hook_at + Vector3(0, 0.04, 0)), Vector3(0.4, -0.5, 0.1))
	hk.set_ik_orient("arm_l", Pose.palm_down(Vector3(-back, -0.7, 0).normalized(), true), 1.0)
	if pull > 0.1 and not _once.has("zip"):
		_once.zip = true
		Sfx.play("rattle", -12.0, 2.6)
	if _t > 0.2 and not _once.has("j"):
		_once.j = true
		_say("heikkinen", "Sulla oli pienemmät sämpylät! Mää mittaan.")
	if _t > 2.9 and not _once.has("r"):
		_once.r = true
		_bub.clear()
		_say("myyja", "Kolkytkaks senttiä. Niinku aina, Heikkinen.")
		my.play("Idle_Talking", 0.1)
	var head := _bone(hk, "Head")
	if _t > 1.0 and not _once.has("close"):
		_once.close = true
		_bub.clear()
	if _t > 1.0 and _t < 2.8:
		# Lähikuva: nauha vedetään sämpylän yli, lukema 32 cm.
		_cam_at(_pie_at + Vector3(-back * 0.55, 0.55, 0.45), _pie_at.lerp(head, 0.25), 44.0)
	else:
		# Kahden kuva kioskin puolelta: Heikkinen mittaa, myyjä vieressä, sämpylä edessä.
		_cam_at(Vector3(back * 0.1, 1.55, -1.65), Vector3(back * 0.9, 1.1, -0.25), 46.0)


func _step_taulu() -> void:
	var my: Node3D = people.myyja
	var lh := _line_h()
	var line3 := _board + Vector3(0, -lh * 0.5, 0.03)
	var w := _holder_w()
	var strike := clampf((_t - 0.5) / 0.7, 0.0, 1.0)
	var write := clampf((_t - 2.0) / 2.4, 0.0, 1.0)
	var tip: Vector3
	if _t < 1.4:
		tip = line3 + Vector3(-w / 2.0 + w * strike, 0.0, 0.0)
		_strike.scale = Vector3(maxf(strike, 0.001), 1, 1)
		_strike.position = line3 + Vector3(-w / 2.0 + w * strike / 2.0, 0.0, 0.0)
		if strike > 0.0 and strike < 1.0 and not _once.has("sq"):
			_once.sq = true
			Sfx.play("cloth", -10.0, 2.6)
	elif _t < 2.0:
		_note.visible = true
		var k := _ease(clampf((_t - 1.4) / 0.4, 0.0, 1.0))
		_note.scale = Vector3(1, k, 1)
		tip = _note.position + Vector3(0.28, 0.0, 0.02)
		if not _once.has("tape"):
			_once.tape = true
			Sfx.play("rattle", -14.0, 1.4)
	else:
		var n := int(write * _note_text.length())
		_note_lab.text = _note_text.substr(0, n)
		var nw := 0.62
		tip = _note.position + Vector3(-nw / 2.0 + nw * write, -0.01 + 0.012 * sin(_t * 40.0), 0.02)
		if n > 0 and n < _note_text.length() and int(_t * 8.0) != int((_t - get_process_delta_time()) * 8.0):
			Sfx.play("cloth", -16.0, 2.3)
	_hand_to(my, "_r", game.to_global(tip + Vector3(0, 0.07, 0.02)), Vector3(0.45, -0.4, 0.2))
	my.set_ik_orient("arm_r", Pose.palm_on(Vector3(0.1, 1.0, -0.25).normalized(), Vector3(0, 0, -1), false), 1.0)
	if _t > 2.4 and not _once.has("r"):
		_once.r = true
		_say("myyja", "Paapelin mies. %s. Taulu ei valehtele." % Game.mantas_text(bites))
	# Olan yli myyjästä taululle: taulu ja lappu isona, Heikkinen oikealla kädet puuskassa.
	_cam_at(_board + Vector3(-0.85, -0.25, 2.0), _board + Vector3(0.2, -0.35, 0.0), 46.0)


func _step_royhtays() -> void:
	var hk: Node3D = people.heikkinen
	var burp := 1.55
	if _t > 0.2 and not _once.has("j"):
		_once.j = true
		_say("heikkinen", "Mää en usko. Mää vaadin uusinnan!")
	var inhale := _ease(clampf((_t - 0.9) / 0.6, 0.0, 1.0)) * (1.0 - clampf((_t - burp) / 0.15, 0.0, 1.0))
	var push := clampf(sin(clampf((_t - burp) / 0.9, 0.0, 1.0) * PI), 0.0, 1.0)
	_me.set_override("spine_02", Vector3.RIGHT, 0.2 * inhale - 0.18 * push)
	_me.set_override("neck_01", Vector3.RIGHT, -0.25 * inhale + 0.12 * push)
	_hands_on_belly(1.0)
	if _t >= burp and not _once.has("burp"):
		_once.burp = true
		_bub.clear()
		_play(_burp_wav(), 0.0)
		_shake = 1.0
		var fwd := _flat(hk.position - _me.position).normalized()
		var mouth := _bone(_me, "Head") + Vector3(0, -0.08, 0) + fwd * 0.14
		for i in 30:
			var dir := (fwd + Vector3(0, randf_range(-0.05, 0.3), 0) + fwd.cross(Vector3.UP) * randf_range(-0.25, 0.25)).normalized()
			_cloud.append([mouth, dir * randf_range(0.5, 1.3), randf_range(-0.15, 0.0)])
	var recoil := _ease(clampf((_t - burp - 0.15) / 0.5, 0.0, 1.0))
	hk.set_override("spine_01", Vector3.RIGHT, 0.2 * recoil)
	hk.set_override("spine_02", Vector3.RIGHT, 0.15 * recoil)
	hk.set_override("neck_01", Vector3.UP, 0.55 * recoil)
	if recoil > 0.0:
		var nose := _bone(hk, "Head") + hk.basis * Vector3(0, -0.05, -0.12)
		var rest := _bone(hk, "upperarm_l") + hk.basis * Vector3(0, -0.4, -0.15)
		_hand_to(hk, "_l", game.to_global(rest.lerp(nose, recoil)), Vector3(0.4, -0.5, 0.2))
		hk.set_ik_orient("arm_l", Pose.palm_on(Vector3(0, 1, 0), hk.basis * Vector3(0, 0, 1), true), recoil)
	if _t > burp + 0.9 and not _once.has("m"):
		_once.m = true
		_say("opiskelija", "Se puhaltaa tulta! Tulinen kuningas!")
		(people.opiskelija as Node3D).play("Idle_Talking", 0.1)
	# Profiili sivulta (terassin ulkoreunalta): kuningas ja Heikkinen vastakkain, porukka taustalla.
	var mid := Vector3(back * 0.64, 1.42, 1.35)
	_cam_at(mid + Vector3(0, -0.05, 1.95), mid + Vector3(0, -0.1, 0), 50.0)


func _step_otsikko() -> void:
	var up := _ease(clampf(_t / 0.6, 0.0, 1.0))
	var sh: Vector3 = _me.bone_position("upperarm_r")
	var s := signf(sh.x) if sh.x != 0.0 else 1.0
	var rest: Vector3 = sh + Vector3(s * 0.15, -0.55, 0.0)
	var top: Vector3 = sh + Vector3(s * 0.2, 0.55, -0.12)
	_me.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", rest.lerp(top, up), sh + Vector3(s * 0.55, 0.0, 0.3))
	_me.set_ik_orient("arm_r", Pose.palm_on(Vector3(0, 1, 0), Vector3(0, 0, -1), false), up)
	_hands_on_belly(1.0, true)
	if not _once.has("board"):
		_once.board = true
		if _strike == null:
			_build_board_marks()
		_strike.scale = Vector3.ONE
		_strike.position = _board + Vector3(0, -_line_h() * 0.5, 0.03)
		_note.visible = true
		_note.scale = Vector3.ONE
		_note_lab.text = _note_text
	_cam_at(_board + Vector3(-0.2, -0.45, 4.4), _board + Vector3(-0.2, -0.3, 0.0), 44.0)


# --- Taulu ----------------------------------------------------------------------------

func _line_h() -> float:
	return ThemeDB.fallback_font.get_height(FONT) * 0.005


func _holder_w() -> float:
	return ThemeDB.fallback_font.get_string_size(_holder, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x * 0.005 * 1.1


## Punainen tussiviiva Heikkisen nimen yli ja keltainen lappu taulun alle (teippi kulmissa), sininen käsiala.
func _build_board_marks() -> void:
	if _strike != null:
		return
	var w := _holder_w()
	_strike = B.mesh(game, B.boxm(Vector3(w, 0.018, 0.004)), _board + Vector3(-w / 2.0, -_line_h() * 0.5, 0.03), Color(0.1, 0.2, 0.8))
	_strike.rotation.z = 0.04
	_strike.scale = Vector3(0.001, 1, 1)
	_note = Node3D.new()
	game.add_child(_note)
	_note.position = _board + Vector3(0.0, -_board_h / 2.0 - 0.12, 0.025)
	_note.rotation.z = -0.03
	B.mesh(_note, B.boxm(Vector3(0.82, 0.18, 0.002)), Vector3(0.006, -0.006, -0.001), Color(0.55, 0.52, 0.45))  # varjo
	B.mesh(_note, B.boxm(Vector3(0.8, 0.16, 0.003)), Vector3.ZERO, Color(1.0, 0.93, 0.55))
	for x in [-0.38, 0.38]:
		var t := B.mesh(_note, B.boxm(Vector3(0.06, 0.03, 0.002)), Vector3(x, 0.075, 0.002), Color(0.9, 0.88, 0.75, 0.8))
		t.rotation.z = 0.5 if x < 0.0 else -0.5
	_note_lab = Label3D.new()
	_note_lab.text = ""
	_note_lab.font_size = 30
	_note_lab.pixel_size = 0.003
	_note_lab.modulate = Color(0.08, 0.2, 0.75)
	_note_lab.outline_size = 0
	_note_lab.double_sided = false
	_note_lab.position = Vector3(0, 0, 0.003)  # luettava +Z:n puolelta (terassilta)
	_note.add_child(_note_lab)
	_note.visible = false


## Lapun ja viivan paikka (testi mittaa ne kuvasta).
func note_node() -> Node3D:
	return _note


# --- Asennot --------------------------------------------------------------------------

func _hands_on_belly(w: float, keep_left_only := false) -> void:
	if w <= 0.0:
		return
	var belly: Vector3 = _me.bone_position("spine_01")
	for lr in (["_l"] if keep_left_only else ["_l", "_r"]):
		var sh: Vector3 = _me.bone_position("upperarm" + lr)
		var s := signf(sh.x) if sh.x != 0.0 else (1.0 if lr == "_r" else -1.0)
		var rest := sh + Vector3(s * 0.12, -0.5, 0.0)
		var on := belly + Vector3(s * 0.11, 0.02, -0.26)
		_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, rest.lerp(on, w), sh + Vector3(s * 0.5, -0.3, 0.3))
		_me.set_ik_orient("arm" + lr, Pose.palm_on(Vector3(-s, -0.25, 0).normalized(), Vector3(0, 0, 1), lr == "_l"), w)


func _arms_crossed(j: Node3D) -> void:
	Game.arms_crossed(j)


func _hand_to(c: Node3D, lr: String, p_global: Vector3, pole_off: Vector3) -> void:
	var local := c.to_local(p_global)
	var sh: Vector3 = c.bone_position("upperarm" + lr)
	var s := signf(sh.x) if sh.x != 0.0 else (1.0 if lr == "_r" else -1.0)
	c.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, local, sh + Vector3(s * absf(pole_off.x), pole_off.y, pole_off.z))


func _side_of(c: Node3D, p: Vector3) -> float:
	var sh: Vector3 = c.bone_position("upperarm_r")
	var s := signf(sh.x) if sh.x != 0.0 else 1.0
	return c.to_local(game.to_global(p)).x * s


# --- Kamera ja apu --------------------------------------------------------------------

func _cam_at(eye: Vector3, look: Vector3, fov: float) -> void:
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.04 * _shake
	_cam.fov = fov
	_cam.look_at_from_position(game.to_global(eye + sh), game.to_global(look))


func _bone(c: Node3D, bone: String) -> Vector3:
	return game.to_local(c.to_global(c.bone_position(bone)))


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


func _ease(k: float) -> float:
	return 1.0 - pow(1.0 - k, 3.0)


func _say(who: String, text: String) -> void:
	if people.has(who):
		_bub[people[who]] = text


# --- Ääni -----------------------------------------------------------------------------

func _play(wav: AudioStreamWAV, db: float) -> void:
	_sfx.stream = wav
	_sfx.volume_db = db
	_sfx.play()


## Röyhtäys: matala, karhea sävel (perustaajuus laskee 118 -> 68 Hz), formantit ja nykivä amplitudi.
func _burp_wav() -> AudioStreamWAV:
	var dur := 1.25
	var s := PackedFloat32Array()
	s.resize(int(dur * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var ph := 0.0
	var lp := 0.0
	for i in s.size():
		var t := i / RATE
		var f := lerpf(118.0, 68.0, t / dur) * (1.0 + 0.06 * sin(TAU * 23.0 * t))
		ph += TAU * f / RATE
		var saw := fmod(ph / TAU, 1.0) * 2.0 - 1.0
		var n := rng.randf_range(-1.0, 1.0)
		lp += (saw * 0.7 + n * 0.3 - lp) * 0.18
		var env := minf(t / 0.03, 1.0) * clampf((dur - t) / 0.4, 0.0, 1.0) * (0.75 + 0.25 * sin(TAU * 9.0 * t))
		s[i] = env * 0.85 * (lp + 0.25 * sin(ph * 3.0))
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = false
	w.data = bytes
	return w


# --- Piirto ---------------------------------------------------------------------------

func _draw_ui() -> void:
	var vs := _ui.size
	var font := ThemeDB.fallback_font
	if _story != "":
		var r := Rect2(vs.x / 2.0 - 440, 24, 880, 52)
		Room.box(_ui, r)
		_ui.draw_string(font, r.position + Vector2(16, 33), _story, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32, 19, Color(1.0, 0.92, 0.75))
	for c: Node3D in _bub:
		if is_instance_valid(c):
			Room.bubble(_ui, _cam, c, _bub[c], 90.0, 120.0)
	# Tulinen röyhtäys: oranssinpunaiset läpikuultavat pallot, laajenevat ja haihtuvat.
	for c: Array in _cloud:
		if float(c[2]) < 0.0:
			continue
		var wp := game.to_global(c[0])
		if _cam.is_position_behind(wp):
			continue
		var sp := _cam.unproject_position(wp)
		var al := clampf(1.0 - float(c[2]) / 2.4, 0.0, 1.0)
		var r := 10.0 + 34.0 * float(c[2])
		_ui.draw_circle(sp, r, Color(0.95, 0.35, 0.08, 0.24 * al))
		_ui.draw_circle(sp + Vector2(-r * 0.25, -r * 0.25), r * 0.55, Color(1.0, 0.8, 0.3, 0.2 * al))
	if phase == "mitta" and _t > 1.8:
		var p := _cam.unproject_position(game.to_global(_pie_at + Vector3(0, 0.2, 0)))
		var a := clampf((_t - 1.8) / 0.3, 0.0, 1.0)
		var r := Rect2(p - Vector2(58, 26), Vector2(116, 44))
		_ui.draw_rect(r, Color(0.98, 0.84, 0.15, 0.95 * a))
		_ui.draw_rect(r, Color(0.1, 0.08, 0.02, a), false, 3.0)
		_ui.draw_string(font, r.position + Vector2(0, 32), "32 cm", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 26, Color(0.08, 0.06, 0.02, a))
	if phase == "otsikko":
		var a := clampf((_t - 0.8) / 0.8, 0.0, 1.0)
		_ui.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.02, 0.05, 0.25 * a))
		var y := vs.y * 0.2
		_draw_manta(Vector2(vs.x / 2.0, y - 84.0), a)
		var title := "MEGA MANTAN KUNINGAS"
		_ui.draw_string_outline(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 66, 12, Color(0.12, 0.04, 0.02, a))
		_ui.draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, vs.x, 66, Color(1.0, 0.82, 0.35, a))
		var sr := Rect2(vs.x / 2.0 - 400, vs.y - 150.0, 800, 74)
		_ui.draw_rect(sr, Color(0.05, 0.04, 0.03, 0.75 * a))
		var sub := "Mantan ennätystauluun uusi nimi: Paapelin mies, %s tulisella. Heikkinen laski paperit ja mittasi sämpylät, eikä usko vieläkään." % Game.mantas_text(bites)
		_ui.draw_multiline_string(font, sr.position + Vector2(18, 30), sub, HORIZONTAL_ALIGNMENT_CENTER, sr.size.x - 36, 19, 3, Color(1.0, 0.94, 0.8, a))


## Mega Manta otsikon yllä: pitkä paahdettu sämpylä paperissa, kansi takana, salaatti, tomaatti ja oranssi kastike.
func _draw_manta(c: Vector2, a: float) -> void:
	var crust := Color(0.8, 0.5, 0.22, a)
	var outline := Color(0.2, 0.1, 0.03, a)
	var lid := PackedVector2Array()
	var bottom := PackedVector2Array()
	var paper := PackedVector2Array()
	for i in 17:
		var t := PI * i / 16.0
		lid.append(c + Vector2(-cos(t) * 92.0, -14.0 - sin(t) * 40.0))
		bottom.append(c + Vector2(-cos(t) * 100.0, 8.0 + sin(t) * 26.0))
	paper.append_array([c + Vector2(-112, 2), c + Vector2(112, 2), c + Vector2(96, 44), c + Vector2(-96, 44)])
	_ui.draw_colored_polygon(lid, crust.darkened(0.1))
	_ui.draw_polyline(lid, outline, 3.0)
	_ui.draw_colored_polygon(bottom, crust)
	_ui.draw_polyline(bottom, outline, 3.0)
	_ui.draw_colored_polygon(paper, Color(0.97, 0.96, 0.92, a))
	_ui.draw_polyline(paper, outline, 2.0)
	_ui.draw_line(c + Vector2(-92, 2), c + Vector2(92, 2), Color(0.45, 0.27, 0.14, a), 9.0)  # pihvi
	for i in 7:
		var x := -78.0 + i * 26.0
		_ui.draw_circle(c + Vector2(x, -4.0), 9.0, (Color(0.86, 0.14, 0.08, a) if i % 2 == 0 else Color(0.25, 0.48, 0.18, a)))
	for i in 13:
		_ui.draw_circle(c + Vector2(-84 + i * 14, -14.0 + (i % 3) * 3.0), 7.0, Color(0.78, 0.9, 0.55, a))
	var zig := PackedVector2Array()
	for i in 13:
		zig.append(c + Vector2(-80 + i * 13.3, -18.0 + (6.0 if i % 2 == 0 else -3.0)))
	_ui.draw_polyline(zig, Color(0.98, 0.5, 0.14, a), 5.0)
