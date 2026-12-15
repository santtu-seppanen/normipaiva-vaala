extends Node3D
## Kino Kalevala (#59): Kajaanin pääkirjaston monitoimisali Kalevala (valmistui 1986), jossa elokuvakerho pyöritti
## puolikunnallista elokuvatoimintaa 1986–1998 (kajaaninelokuvakerho.com, kerhon historiikki: sali ei ollut paras
## mahdollinen elokuville). Salista ei löytynyt kuvia: monitoimisalin asu on arvio (pinottavat tuolit riveissä, matala
## lava, valkokangas ja punaiset verhot, 16 mm projektori pyörällisellä pöydällä keskikäytävällä, lippupöytä ovella).
## Paikallinen +Z = sisäänkäynti (matala etuseinä kameraa varten), -Z = lava ja kangas. Kävely player_walker.gd:llä.
## main.gd: tila "in_kino"; kassa -> keskustelu "kerholainen", paikka -> istu ja katso, projektori -> filmin liimaus
## (kino_liimaus_game.gd), ovi -> ulos. Esityksen vaiheet show_phase: "" / "esitys" / "katkennut" / "jatkuu".

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(8.0, 7.0)
const WALL_H := 4.5
const SEAT_Y := 0.46
const ROWS := 6
const ROW_Z0 := -3.6
const ROW_STEP := 1.0
const SEAT_STEP := 0.55
const BLOCK_X := 1.2  # lohkon sisäreuna (keskikäytävä |x| < 1,2)
const PER_ROW := 9
const SCREEN_Z := -HALF.y + 0.18
const SCREEN_C := Vector3(0, 2.35, SCREEN_Z)
const LENS := Vector3(0, 1.28, 2.95)
const MY_SEAT := Vector2i(1, 4)  # pelaajan tuoli: oikea lohko (1), rivi 4, sisin paikka
const BREAK_AFTER := 9.0  # esitystä ennen katkeamista (s)
## Keksityt elokuvat (ei oikeita elokuvia tai nimiä), päivän mukaan.
const FILMS := [
	["Hiljainen ranta", "kotimainen draama: majakanvartijan tytär ja kesä, joka ei lopu"],
	["Talvisaaren mies", "jännitys: jäätie, kadonnut postiauto ja liian hiljainen kylä"],
	["Pohjoinen tuuli", "dokumentti: poromiehen vuosi tunturissa, kertojana vanha radioääni"],
]
const AUDIENCE := [
	[0, 1, 3, {"model": "female", "shirt": Color(0.5, 0.2, 0.25), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Buns", "hair_color": Color(0.5, 0.5, 0.48), "height": 1.62}],
	[0, 1, 4, {"shirt": Color(0.3, 0.32, 0.4), "pants": Color(0.25, 0.22, 0.2), "hair": "Hair_SimpleParted", "hair_color": Color(0.6, 0.6, 0.58), "height": 1.74, "belly": 0.5}],
	[1, 2, 2, {"shirt": Color(0.15, 0.15, 0.15), "pants": Color(0.15, 0.2, 0.35), "hair": "Hair_Long", "hair_color": Color(0.15, 0.12, 0.1), "height": 1.8}],
	[1, 2, 3, {"model": "female", "shirt": Color(0.75, 0.6, 0.3), "pants": Color(0.2, 0.25, 0.4), "hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.4), "height": 1.66}],
	[0, 3, 6, {"shirt": Color(0.4, 0.5, 0.35), "pants": Color(0.3, 0.3, 0.32), "hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.78}],
	[1, 4, 4, {"model": "female", "shirt": Color(0.3, 0.45, 0.6), "pants": Color(0.18, 0.18, 0.2), "hair": "Hair_Buns", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.64}],
	[0, 5, 1, {"shirt": Color(0.6, 0.15, 0.15), "pants": Color(0.2, 0.22, 0.3), "hair": "Hair_SimpleParted", "hair_color": Color(0.7, 0.55, 0.3), "height": 1.72}],
]

var spots := {
	"ovi": [Vector3(5.5, 0, 6.1), "[E] Ulos Seminaarinkadulle"],
	"kassa": [Vector3(-5.2, 0, 6.2), "[E] Lippupöytä"],
	"paikka": [Vector3(0.55, 0, ROW_Z0 + MY_SEAT.y * ROW_STEP), "[E] Istu katsomaan"],
	"projektori": [Vector3(0.0, 0, 4.25), "[E] Projektori"],
}

signal exited(where: String)
signal acted(kind: String)
signal show_event(kind: String)  # "katko" (filmi katkesi), "loppu" (esitys loppui)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var clubber: Node3D  # kerholainen lippupöydässä
var audience: Array = []
var show_phase := ""
var will_break := true  # main.gd: katkeaako tämä esitys
var me_seated: Node3D
var _show_t := 0.0
var _screen_mat: ShaderMaterial
var _beam: MeshInstance3D
var _reels: Array = []
var _show_cam: Camera3D
var _proj_snd: AudioStreamPlayer
var _bubbles := {}
var _enter_frame := -1
var _spot := ""


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_stage()
	_build_chairs()
	_build_projector()
	_build_lobby()
	_build_people()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)
	_show_cam = Camera3D.new()
	_show_cam.fov = 55.0
	add_child(_show_cam)
	_show_cam.look_at_from_position(to_global(Vector3(2.2, 2.5, 4.6)), to_global(Vector3(-0.3, 1.7, SCREEN_Z)))
	_proj_snd = AudioStreamPlayer.new()
	_proj_snd.bus = "SFX"
	_proj_snd.stream = Sfx.stream("spokes_loop")
	_proj_snd.pitch_scale = 0.7
	_proj_snd.volume_db = -16.0
	add_child(_proj_snd)


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	show_phase = ""
	_set_screen(0.0)
	_enter_frame = Engine.get_process_frames()
	walker.visible = true
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	stop_show()
	if walker != null:
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)


func film_today(day: int) -> Array:
	return FILMS[posmod(day, FILMS.size())]


## Pelaaja istuu omalle paikalleen (erillinen istuva hahmo, kävelijä piiloon) ja esitys alkaa.
func start_show() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	if me_seated == null:
		me_seated = Looks.make(self, Looks.player())
		Looks.add_cap(me_seated)
		_seat(me_seated, _seat_pos(MY_SEAT.x, MY_SEAT.y, 0))
	me_seated.visible = true
	_show_cam.current = true
	show_phase = "esitys"
	_show_t = 0.0
	_set_screen(1.0)
	_beam.visible = true
	_proj_snd.play()
	say(clubber, "Valot pois! Esitys alkaa.", 2.5)


## Filmi katkesi: kangas valkoiseksi, projektori pysähtyy, yleisö buuaa.
func break_film() -> void:
	show_phase = "katkennut"
	_show_t = 0.0
	_set_screen(2.0)
	_proj_snd.stop()
	Sfx.play("rattle_hard", -6.0, 0.8)
	say(clubber, "Filmi katkesi! Osaako joku liimata? Puristin on projektorin vieressä.", 5.0)
	for i in audience.size():
		if i % 2 == 0:
			say(audience[i], ["Buuu!", "Ei taas!", "Valot!", "No voi..."][i % 4], 3.0)
	show_event.emit("katko")


## Pelaaja ylös projektorin taakse liimaamaan (kävelijä näkyviin, oma kamera).
func stand_to_projector() -> void:
	me_seated.visible = false
	walker.visible = true
	walker.position = spots.projektori[0]
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()
	walker.controls_enabled = false


## Liimattu filmi jatkuu: takaisin paikalle, yleisö taputtaa.
func resume_show() -> void:
	walker.visible = false
	me_seated.visible = true
	_show_cam.current = true
	show_phase = "jatkuu"
	_show_t = 0.0
	_set_screen(1.0)
	_beam.visible = true
	_proj_snd.play()
	for i in audience.size():
		say(audience[i], ["Bravo!", "*taputtaa*", "Hyvä!", "Kiitos!"][i % 4], 3.0)
	say(clubber, "Kiitos! Ilman sinua tää ilta olis ollu siinä.", 4.0)


func stop_show() -> void:
	if not built:
		return
	show_phase = ""
	_set_screen(0.0)
	_beam.visible = false
	_proj_snd.stop()
	if me_seated != null:
		me_seated.visible = false
	walker.visible = true


## Esitys ohi tai keskeytetty: pelaaja seisomaan käytävälle.
func end_show() -> void:
	stop_show()
	busy = false
	walker.position = spots.paikka[0]
	walker.activate()
	block_interact()


func _set_screen(mode: float) -> void:
	_screen_mat.set_shader_parameter("mode", mode)
	_screen_mat.set_shader_parameter("bt", 0.0)


func _process(delta: float) -> void:
	if not built:
		return
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
	var t := Time.get_ticks_msec() / 1000.0
	_screen_mat.set_shader_parameter("t", t)
	if show_phase != "":
		_show_t += delta
		_screen_mat.set_shader_parameter("bt", _show_t)
		if show_phase in ["esitys", "jatkuu"]:
			for r: Node3D in _reels:
				r.rotate_object_local(Vector3.UP, delta * (4.0 if r.get_meta("front") else 2.5))
		if show_phase == "esitys" and will_break and _show_t >= BREAK_AFTER:
			break_film()
		elif (show_phase == "esitys" and not will_break and _show_t >= BREAK_AFTER * 2.0) or (show_phase == "jatkuu" and _show_t >= BREAK_AFTER):
			show_event.emit("loppu")
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	_spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(80, 0.2, 80)), Vector3(0, -0.2, 0), Color(0.05, 0.05, 0.06))
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), Color(0.42, 0.3, 0.2))  # parketti
	for k in int(HALF.x * 2.0 / 0.4):
		B.mesh(self, B.boxm(Vector3(0.02, 0.006, HALF.y * 2.0)), Vector3(-HALF.x + 0.2 + k * 0.4, 0.003, 0), Color(0.36, 0.25, 0.16))
	B.mesh(self, B.boxm(Vector3(1.6, 0.01, HALF.y * 2.0 - 2.0)), Vector3(0, 0.006, -0.5), Color(0.45, 0.12, 0.12))  # käytävämatto
	var wall := Color(0.9, 0.88, 0.84)
	var panel := Color(0.4, 0.27, 0.17)
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, wall, WALL_H)
	# Akustiikkarimat sivuseinien alaosassa (tummaa puuta pystyrimoina).
	for sx: float in [-HALF.x + 0.12, HALF.x - 0.12]:
		B.mesh(self, B.boxm(Vector3(0.03, 2.2, HALF.y * 2.0)), Vector3(sx, 1.1, 0), panel.darkened(0.3))
		var n := int(HALF.y * 2.0 / 0.16)
		for k in n:
			B.mesh(self, B.boxm(Vector3(0.05, 2.2, 0.08)), Vector3(sx - signf(sx) * 0.03, 1.1, -HALF.y + 0.08 + k * 0.16), panel)
		# Seinävalaisimet (himmenetty).
		for lz: float in [-4.0, 0.0, 4.0]:
			var lamp := B.mesh(self, B.boxm(Vector3(0.12, 0.3, 0.4)), Vector3(sx - signf(sx) * 0.1, 2.7, lz), Color(1.0, 0.9, 0.7))
			lamp.material_override = B.unshaded(Color(1.0, 0.88, 0.65))
	# Matala etuseinä ja ovi.
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(4.4, HALF.y), 0.55, wall.darkened(0.05), 0.55)
	B.wall(self, Vector2(6.6, HALF.y), Vector2(HALF.x, HALF.y), 0.55, wall.darkened(0.05), 0.55)
	var out_sign := B.sign_plate(self, "ULOS →", Color(0.1, 0.45, 0.2), Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(5.5, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	B.mesh(self, B.boxm(Vector3(2.0, 0.015, 1.1)), Vector3(5.5, 0.012, HALF.y - 0.6), Color(0.15, 0.15, 0.16))
	# Katto: alaspäin katsova taso (takapinta poistetaan), joten ylhäältä kuvaava kävelykamera näkee sen läpi,
	# mutta esityskamera ja istujat näkevät tumman akustiikkakaton ja valokiskot.
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(HALF.x * 2.0, HALF.y * 2.0)
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0  # normaali alas
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.16, 0.14, 0.13)
	cmat.roughness = 0.95
	ceil.material_override = cmat
	add_child(ceil)
	for k in 5:
		var rail := MeshInstance3D.new()
		var rq := QuadMesh.new()
		rq.size = Vector2(HALF.x * 2.0 - 1.0, 0.12)
		rail.mesh = rq
		rail.position = Vector3(0, WALL_H - 0.01, -5.0 + k * 2.5)
		rail.rotation_degrees.x = 90.0
		rail.material_override = B.unshaded(Color(0.32, 0.3, 0.28))
		add_child(rail)
	# Valot: salissa hämärä, lavalla ja lippupöydällä enemmän.
	for lp: Vector3 in [Vector3(-4, 3.6, 3), Vector3(4, 3.6, 3), Vector3(-4, 3.6, -2), Vector3(4, 3.6, -2), Vector3(0, 3.6, 5)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.omni_range = 7.5
		l.light_energy = 0.35
		l.light_color = Color(1.0, 0.9, 0.78)
		add_child(l)


## Lava, valkokangas mustin reunuksin, punaiset samettiverhot laskoksina ja KINO KALEVALA -kyltti kankaan yllä.
func _build_stage() -> void:
	B.solid(self, Vector3(12.0, 0.35, 1.6), Vector3(0, 0.175, -HALF.y + 0.8), Color(0.25, 0.17, 0.12))
	B.mesh(self, B.boxm(Vector3(12.0, 0.04, 0.04)), Vector3(0, 0.35, -HALF.y + 1.6), Color(0.15, 0.1, 0.07))
	B.mesh(self, B.boxm(Vector3(6.9, 3.2, 0.04)), SCREEN_C + Vector3(0, 0, -0.03), Color(0.04, 0.04, 0.04))  # reunus
	var q := QuadMesh.new()
	q.size = Vector2(6.4, 2.75)
	var sm := MeshInstance3D.new()
	sm.mesh = q
	sm.position = SCREEN_C
	_screen_mat = ShaderMaterial.new()
	_screen_mat.shader = _screen_shader()
	sm.material_override = _screen_mat
	add_child(sm)
	var red := Color(0.5, 0.06, 0.08)
	for side: float in [-1.0, 1.0]:
		for k in 8:
			var x := side * (3.55 + k * 0.16)
			B.mesh(self, B.boxm(Vector3(0.17, 3.9, 0.12)), Vector3(x, 2.3, -HALF.y + 0.35 + (k % 2) * 0.06), red.lightened(0.08 if k % 2 else 0.0))
	B.mesh(self, B.boxm(Vector3(9.0, 0.5, 0.15)), Vector3(0, 4.05, -HALF.y + 0.35), red.darkened(0.15))  # kappa
	var ks := B.sign_plate(self, "KINO KALEVALA", Color(0.1, 0.1, 0.12), Color(0.98, 0.85, 0.3), 0.3, 48)
	ks.position = Vector3(0, 4.05, -HALF.y + 0.45)


## Pinottavat tuolit kahdessa lohkossa: putkijalat, punainen kangasistuin ja -selkä. Selkä +Z:n puolella (kasvot
## kohti kangasta -Z). Törmäys rivilohkoittain.
func _build_chairs() -> void:
	for blk in 2:
		for row in ROWS:
			for j in PER_ROW:
				_chair(_seat_pos(blk, row, j))
			var x0 := _seat_pos(blk, row, 0).x
			var x1 := _seat_pos(blk, row, PER_ROW - 1).x
			var body := StaticBody3D.new()
			body.position = Vector3((x0 + x1) / 2.0, 0.45, ROW_Z0 + row * ROW_STEP + 0.02)
			body.add_child(B.box_shape(Vector3(absf(x1 - x0) + 0.5, 0.9, 0.5)))
			add_child(body)


func _seat_pos(blk: int, row: int, j: int) -> Vector3:
	var s := -1.0 if blk == 0 else 1.0
	return Vector3(s * (BLOCK_X + j * SEAT_STEP), SEAT_Y, ROW_Z0 + row * ROW_STEP)


func _chair(p: Vector3) -> void:
	var steel := Color(0.25, 0.26, 0.28)
	var fabric := Color(0.55, 0.12, 0.13)
	for lx: float in [-0.2, 0.2]:
		for lz: float in [-0.19, 0.19]:
			B.mesh(self, B.boxm(Vector3(0.025, SEAT_Y - 0.05, 0.025)), Vector3(p.x + lx, (SEAT_Y - 0.05) / 2.0, p.z + lz), steel)
	B.mesh(self, B.boxm(Vector3(0.46, 0.06, 0.44)), Vector3(p.x, SEAT_Y - 0.03, p.z), fabric)
	B.mesh(self, B.boxm(Vector3(0.46, 0.012, 0.44)), Vector3(p.x, SEAT_Y - 0.002, p.z), fabric.lightened(0.08))
	for lx: float in [-0.2, 0.2]:
		B.mesh(self, B.boxm(Vector3(0.025, 0.46, 0.025)), Vector3(p.x + lx, SEAT_Y + 0.23, p.z + 0.21), steel)
	B.mesh(self, B.boxm(Vector3(0.46, 0.3, 0.05)), Vector3(p.x, SEAT_Y + 0.33, p.z + 0.21), fabric)


## Istuttaa hahmon tuoliin p (istuimen yläpinta), kasvot kankaalle (-Z), jalat lattialle.
func _seat(c: Node3D, p: Vector3) -> void:
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	Pose.seat(c, Vector3(0, 0, -1), p)
	Pose.feet_to_floor(c, 0.0, Vector3(0, 0, -1))


## 16 mm projektori pyörällisellä pöydällä keskikäytävällä: musta runko, linssi kohti kangasta, kaksi kelaa
## varsissa (etu- ja takakela pyörivät esityksen aikana), valokeila linssistä kankaalle.
func _build_projector() -> void:
	var tc := Vector3(0, 0, 3.4)
	B.solid(self, Vector3(0.8, 0.85, 0.6), tc + Vector3(0, 0.425, 0), Color(0.45, 0.47, 0.5))
	B.mesh(self, B.boxm(Vector3(0.84, 0.03, 0.64)), tc + Vector3(0, 0.86, 0), Color(0.6, 0.62, 0.65))
	for lx: float in [-0.35, 0.35]:
		for lz: float in [-0.25, 0.25]:
			B.mesh(self, B.cyl(0.04, 0.04, 0.04, 10), tc + Vector3(lx, 0.04, lz), Color(0.1, 0.1, 0.1), Vector3(0, 0, 90))
	var body := tc + Vector3(0, 1.08, 0)
	B.mesh(self, B.boxm(Vector3(0.3, 0.38, 0.5)), body, Color(0.12, 0.12, 0.13))
	B.mesh(self, B.boxm(Vector3(0.31, 0.04, 0.51)), body + Vector3(0, 0.19, 0), Color(0.3, 0.3, 0.32))
	B.mesh(self, B.cyl(0.06, 0.06, 0.22, 16), Vector3(LENS.x, LENS.y - 0.08, LENS.z + 0.05), Color(0.2, 0.2, 0.22), Vector3(90, 0, 0))
	var glass := B.mesh(self, B.cyl(0.045, 0.045, 0.01, 16), Vector3(LENS.x, LENS.y - 0.08, LENS.z - 0.065), Color(0.8, 0.85, 1.0), Vector3(90, 0, 0))
	glass.material_override = B.unshaded(Color(0.95, 0.95, 0.85))
	for k in 2:
		var arm_z := body.z + (-0.22 if k == 0 else 0.22)
		B.mesh(self, B.boxm(Vector3(0.03, 0.4, 0.03)), Vector3(0.0, body.y + 0.35, arm_z), Color(0.2, 0.2, 0.22), Vector3(-20.0 if k == 0 else 20.0, 0, 0))
		var reel := Node3D.new()
		reel.position = Vector3(0.0, body.y + 0.6, arm_z + (-0.08 if k == 0 else 0.08))
		reel.rotation_degrees.z = 90.0  # kelan akseli x-suunnassa
		reel.set_meta("front", k == 0)
		add_child(reel)
		B.mesh(reel, B.cyl(0.24, 0.24, 0.02, 24), Vector3.ZERO, Color(0.65, 0.67, 0.7))
		B.mesh(reel, B.cyl(0.2, 0.2, 0.024, 24), Vector3.ZERO, Color(0.3, 0.2, 0.12))
		for s in 3:
			var a := TAU * s / 3.0
			B.mesh(reel, B.cyl(0.04, 0.04, 0.03, 10), Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Color(0.12, 0.12, 0.13))
		_reels.append(reel)
	# Valokeila: kartio linssistä kankaalle, läpikuultava ja lisäävä.
	var L := (SCREEN_C - LENS).length()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 1.4
	cm.height = L
	_beam = MeshInstance3D.new()
	_beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.no_depth_test = false
	bm.albedo_color = Color(1.0, 0.95, 0.8, 0.07)
	_beam.material_override = bm
	add_child(_beam)
	var mid := (SCREEN_C + LENS) / 2.0
	_beam.position = mid
	var y := (LENS - SCREEN_C).normalized()  # kartion kapea pää (+Y) linssiin
	var x := y.cross(Vector3.UP).normalized()
	_beam.basis = Basis(x, y, x.cross(y))
	_beam.visible = false


## Lippupöytä ovella: pöytä, rahalipas, lippurulla, ohjelmataulu ja elokuvakerhon juliste.
func _build_lobby() -> void:
	var tc := Vector3(-5.2, 0, 5.3)
	B.solid(self, Vector3(1.6, 0.75, 0.7), tc + Vector3(0, 0.375, 0), Color(0.55, 0.42, 0.28))
	B.mesh(self, B.boxm(Vector3(1.65, 0.03, 0.75)), tc + Vector3(0, 0.765, 0), Color(0.35, 0.25, 0.16))
	B.mesh(self, B.boxm(Vector3(0.32, 0.1, 0.22)), tc + Vector3(-0.35, 0.83, 0.05), Color(0.2, 0.3, 0.45))  # rahalipas
	B.mesh(self, B.boxm(Vector3(0.3, 0.01, 0.2)), tc + Vector3(-0.35, 0.885, 0.05), Color(0.6, 0.6, 0.62))
	B.mesh(self, B.cyl(0.07, 0.07, 0.06, 16), tc + Vector3(0.3, 0.81, 0.05), Color(0.9, 0.75, 0.3), Vector3(90, 0, 0))  # lippurulla
	B.mesh(self, B.boxm(Vector3(0.06, 0.003, 0.18)), tc + Vector3(0.3, 0.781, 0.18), Color(0.9, 0.75, 0.3))
	var lk := B.sign_plate(self, "LIPUT 4 mk", Color(0.97, 0.96, 0.9), Color(0.15, 0.15, 0.15), 0.14, 24)
	lk.position = tc + Vector3(0, 0.55, 0.36)
	# Ohjelmataulu seinällä oven vieressä.
	var pt := B.sign_plate(self, "ELOKUVAKERHO\nKINO KALEVALA\nTÄNÄÄN KLO 19", Color(0.1, 0.1, 0.12), Color(0.98, 0.85, 0.3), 0.2, 26)
	pt.position = Vector3(-HALF.x + 0.2, 2.85, 5.6)  # akustiikkarimojen (2,2 m) yläpuolella
	pt.rotation.y = PI / 2.0


func _build_people() -> void:
	clubber = Looks.make(self, {"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.2, 0.25, 0.4), "shoes": Color(0.15, 0.12, 0.1),
		"hair": "Hair_Long", "hair_color": Color(0.3, 0.22, 0.14), "height": 1.78})
	clubber.position = Vector3(-5.2, 0, 4.55)
	clubber.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	clubber.play("Idle", 0.0)
	_bubbles[clubber] = B.bubble(clubber, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	for a: Array in AUDIENCE:
		var look: Dictionary = (a[3] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.15, 0.13, 0.12)})
		var c := Looks.make(self, look)
		_seat(c, _seat_pos(a[0], a[1], a[2]))
		_bubbles[c] = B.bubble(c, Vector3(0, 1.45, 0), Color.WHITE, 0.6)
		audience.append(c)


## Kankaan varjostin: mode 0 = valot (himmeä kangas), 1 = elokuva (keksitty seepiamaisema: taivas, aurinko,
## metsäiset kukkulat, järvi; filmin rae, välke, naarmut ja vinjetti), 2 = katkennut (valkoinen välkkyvä valo ja
## palava reikä keskellä). t = aika, bt = aika vaiheen alusta.
func _screen_shader() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float mode = 0.0;
uniform float t = 0.0;
uniform float bt = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	vec3 col = vec3(0.2, 0.2, 0.21);
	float fr = floor(t * 24.0);
	if (mode > 0.5 && mode < 1.5) {
		float pan = bt * 0.015;
		col = mix(vec3(0.98, 0.78, 0.5), vec3(0.4, 0.58, 0.85), clamp(1.0 - uv.y * 1.7, 0.0, 1.0));
		float sd = length((uv - vec2(0.7, 0.3)) * vec2(2.3, 1.0));
		col += vec3(1.0, 0.85, 0.5) * smoothstep(0.09, 0.05, sd) + vec3(0.3, 0.2, 0.05) * smoothstep(0.3, 0.05, sd);
		float h1 = 0.5 + 0.06 * sin((uv.x + pan) * 9.0) + 0.025 * sin((uv.x + pan) * 31.0);
		if (uv.y > h1) col = vec3(0.16, 0.28, 0.2);
		float h2 = 0.6 + 0.012 * sin(uv.x * 4.0 + 1.0);
		if (uv.y > h2) {
			col = mix(vec3(0.35, 0.5, 0.62), vec3(0.2, 0.32, 0.45), (uv.y - h2) * 3.0);
			col += 0.1 * step(0.97, hash(vec2(floor(uv.x * 120.0 + bt * 3.0), floor(uv.y * 80.0))));
		}
		if (uv.y > 0.86 + 0.02 * sin(uv.x * 7.0 + pan * 4.0)) col = vec3(0.12, 0.18, 0.1);
		col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.1, 0.95, 0.75), 0.35);
		col *= 0.9 + 0.1 * hash(vec2(fr, 3.0));
		col += (hash(uv * vec2(640.0, 360.0) + fr) - 0.5) * 0.09;
		float sx = hash(vec2(floor(t * 5.0), 1.0));
		col += 0.35 * smoothstep(0.002, 0.0, abs(uv.x - sx));
		col *= 1.0 - 0.6 * dot(uv - 0.5, uv - 0.5);
	} else if (mode > 1.5) {
		col = vec3(0.97, 0.95, 0.9) * (0.7 + 0.3 * hash(vec2(fr, 2.0)));
		float sx = hash(vec2(floor(t * 9.0), 4.0));
		col -= 0.4 * smoothstep(0.003, 0.0, abs(uv.x - sx));
		float r = length((uv - vec2(0.55, 0.45)) * vec2(2.3, 1.0));
		float rad = min(bt * 0.06, 0.32);
		col = mix(col, vec3(1.0, 0.55, 0.1), smoothstep(rad + 0.03, rad, r));
		col = mix(col, vec3(0.25, 0.1, 0.03), smoothstep(rad, rad - 0.02, r));
		col = mix(col, vec3(0.02), smoothstep(rad - 0.03, rad - 0.06, r));
	}
	ALBEDO = col;
}
"""
	return s
