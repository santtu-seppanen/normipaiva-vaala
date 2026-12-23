extends Node3D
## Kajaanin taidemuseo (#57): Linnankatu 14, entinen poliisitalo (Eino Pitkänen 1936, kaupungin ensimmäinen funkistalo).
## Taidehalliksi se saneerattiin 1985, ja taidemuseona se avattiin huhtikuussa 1993. Uudisrakennuksesta luovuttiin
## laman takia, ja yksi vanha putkahuone säilytettiin muistona (kajaani.fi "Poliisilaitoksesta taidemuseoksi",
## docomomo.fi). Sisäkuvia ei ole käytetty: asu on arvio (valkoiset seinät, harmaa kivilattia, kattokiskot ja
## taulut, aulan tiski, avajaiskahvit pyöreällä pöydällä ja putkahuone kaltereineen +X-päädyssä).
## Paikallinen +Z = sisäänkäynti (matala etuseinä kävelykameraa varten), -Z = päägallerian seinä, jonka kolme taulua
## pelaaja suoristaa (taulu_game.gd). main.gd: tila "in_museo"; johtaja -> keskustelu, kahvi, putka -> istu putkassa,
## ovi -> ulos. Taulut ovat keksittyjä (ei oikeita teoksia).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")

const HALF := Vector2(7.0, 6.0)
const WALL_H := 3.6
const WALL_IN := 0.1  # seinän pinta (B.wall on 0,2 m paksu keskiviivansa molemmin puolin)
const HANG := [Vector3(-3.2, 2.05, -HALF.y + WALL_IN + 0.02), Vector3(0.0, 2.05, -HALF.y + WALL_IN + 0.02), Vector3(3.2, 2.05, -HALF.y + WALL_IN + 0.02)]
const PAINT_SIZE := Vector2(1.1, 0.8)
const CELL_X := 4.6  # putkan kalteriseinä
const CELL_Z := Vector2(-3.2, 0.2)  # putkan z-väli
const BENCH := Vector3(6.55, 0.45, -1.5)  # putkan penkin istuinpinta (selkä +X-seinää vasten, etu -X)
## Keksityt taulut: [nimi, tyyli 0 maisema / 1 abstrakti / 2 talvi / 3 kaupunki, siemen].
const WORKS := [["Vaaran ilta", 0, 1.0], ["Punainen liike", 1, 2.0], ["Pakkasaamu Paltaniemellä", 2, 3.0],
	["Kauppakatu sateessa", 3, 4.0], ["Oulujärven selkä", 0, 5.0], ["Sininen sävellys", 1, 6.0], ["Uittotukit", 2, 7.0]]

var spots := {
	"ovi": [Vector3(4.6, 0, 5.4), "[E] Ulos Linnankadulle"],
	"johtaja": [Vector3(-3.6, 0, 3.0), "[E] Juttele museonjohtajan kanssa"],
	"kahvi": [Vector3(0.6, 0, 2.4), "[E] Avajaiskahvit"],
	"putka": [Vector3(4.0, 0, -1.5), "[E] Istu putkaan (säilytetty putkahuone)"],
	"taulut": [Vector3(0.0, 0, -4.4), "[E] Katso tauluja"],
}

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var built := false
var director: Node3D
var guests: Array = []
var paintings: Array = []  # pääseinän kolme taulua: Node3D-nivel naulan kohdalla (rotation.z = kallistus)
var levels: Array = []  # vesivaa'an kupla (taulun päällä)
var straight := false  # taulut suoristettu (main.gd asettaa)
var me_seated: Node3D
var paint_cam: Camera3D
var me_standing: Node3D  # pelaajan hahmo taulun vieressä minipelissä
var _bubbles := {}
var _enter_frame := -1
var _sit_t := 0.0
var _cell_cam: Camera3D


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_gallery()
	_build_lobby()
	_build_cell()
	_build_people()
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]  # putkan seinät ja kalterit törmäävät
	add_child(walker)
	paint_cam = Camera3D.new()
	paint_cam.fov = 40.0
	add_child(paint_cam)
	_cell_cam = Camera3D.new()
	_cell_cam.fov = 55.0
	add_child(_cell_cam)
	_cell_cam.look_at_from_position(to_global(Vector3(2.6, 1.55, -1.2)), to_global(Vector3(6.4, 0.9, -1.5)))


func enter() -> void:
	ensure_built()
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	set_straight(straight)
	walker.visible = true
	walker.position = (spots.ovi[0] as Vector3) + Vector3(0, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	walker.activate()


func leave() -> void:
	active = false
	stand_up()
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


## Taulut suoraan (avajaiset valmiit) tai vinoon (ennen ripustusapua): kukin oma kallistuksensa.
func set_straight(on: bool) -> void:
	straight = on
	for i in paintings.size():
		set_tilt(i, 0.0 if on else [7.0, -5.5, 9.0][i])


func set_tilt(i: int, deg: float) -> void:
	(paintings[i] as Node3D).rotation.z = deg_to_rad(deg)
	# Kupla liikkuu vaa'an sisällä kallistuksen mukaan (rajoitettu lasiputken päihin).
	(levels[i] as Node3D).position.x = clampf(-deg * 0.012, -0.12, 0.12)


## Minipelin kamera ja pelaajan hahmo taulun i vieressä (hahmo vasemmalla, taulu keskellä ja isona).
func frame_painting(i: int) -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	var h: Vector3 = HANG[i]
	if me_standing == null:
		me_standing = Looks.make(self, Looks.player())
		Looks.add_cap(me_standing)
	me_standing.visible = true
	me_standing.position = Vector3(h.x - 1.0, 0, h.z + 0.75)
	me_standing.rotation.y = B.yaw_to(Vector3(0.45, 0, -1))
	me_standing.play("Idle", 0.2)
	var c := Vector3(h.x, h.y - PAINT_SIZE.y / 2.0 - 0.05, h.z)
	paint_cam.look_at_from_position(to_global(c + Vector3(-0.35, 0.1, 2.4)), to_global(c + Vector3(-0.08, 0.15, 0)))  # taulu kerrontalaatikon alle
	paint_cam.current = true


func end_painting() -> void:
	busy = false
	if me_standing != null:
		me_standing.visible = false
	walker.visible = true
	walker.position = spots.taulut[0]
	walker.activate()
	block_interact()


## Putkassa istuminen: pelaaja penkille, kamera kaltereiden takaa. Nousee itsestään muutaman sekunnin päästä.
func sit_in_cell() -> void:
	busy = true
	walker.controls_enabled = false
	walker.visible = false
	if me_seated == null:
		me_seated = Looks.make(self, Looks.player())
		Looks.add_cap(me_seated)
		me_seated.play("Sitting_Idle", 0.0)
		Pose.seat(me_seated, Vector3(-1, 0, 0), BENCH)
		Pose.feet_to_floor(me_seated, 0.0, Vector3(-1, 0, 0))
	me_seated.visible = true
	_cell_cam.current = true
	_sit_t = 5.0


func stand_up() -> void:
	if not built or me_seated == null or not me_seated.visible:
		return
	me_seated.visible = false
	_sit_t = 0.0
	busy = false
	walker.visible = true
	walker.position = spots.putka[0]
	walker.activate()
	block_interact()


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
	if _sit_t > 0.0:
		_sit_t -= delta
		if _sit_t <= 0.0:
			stand_up()
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.3
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit("ovi")
	else:
		acted.emit(best)


# --- Rakennus ---------------------------------------------------------------------------------------------------

func _build_room() -> void:
	B.mesh(self, B.boxm(Vector3(60, 0.2, 60)), Vector3(0, -0.2, 0), Color(0.05, 0.05, 0.06))
	# Harmaa kivilattia (poliisitalon alkuperäinen terrazzo) ruuduin.
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), Color(0.62, 0.6, 0.56))
	for k in int(HALF.x * 2.0 / 0.6) + 1:
		B.mesh(self, B.boxm(Vector3(0.01, 0.004, HALF.y * 2.0)), Vector3(-HALF.x + k * 0.6, 0.002, 0), Color(0.5, 0.48, 0.45))
	for k in int(HALF.y * 2.0 / 0.6) + 1:
		B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.004, 0.01)), Vector3(0, 0.002, -HALF.y + k * 0.6), Color(0.5, 0.48, 0.45))
	var white := Color(0.95, 0.94, 0.91)
	for w in [[Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y)], [Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y)],
			[Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y)]]:
		B.wall(self, w[0], w[1], WALL_H, white, WALL_H)
	# Jalkalista ja funkisikkunat vasemmalla seinällä (nauhaikkuna, valkoiset puitteet).
	for wl in [[Vector3(0, 0.05, -HALF.y + 0.11), Vector3(HALF.x * 2.0, 0.1, 0.02)], [Vector3(-HALF.x + 0.11, 0.05, 0), Vector3(0.02, 0.1, HALF.y * 2.0)]]:
		B.mesh(self, B.boxm(wl[1]), wl[0], Color(0.3, 0.3, 0.32))
	for k in 3:
		var wz := -2.6 + k * 2.6
		B.mesh(self, B.boxm(Vector3(0.04, 1.2, 1.8)), Vector3(-HALF.x + 0.1, 2.3, wz), Color(0.7, 0.8, 0.9))
		var gl := B.mesh(self, B.boxm(Vector3(0.02, 1.1, 1.7)), Vector3(-HALF.x + 0.13, 2.3, wz), Color(0.75, 0.85, 0.95))
		gl.material_override = B.unshaded(Color(0.78, 0.86, 0.95))
		B.mesh(self, B.boxm(Vector3(0.05, 1.2, 0.05)), Vector3(-HALF.x + 0.14, 2.3, wz), white)
		B.mesh(self, B.boxm(Vector3(0.08, 0.04, 1.9)), Vector3(-HALF.x + 0.14, 1.68, wz), white)
	# Matala etuseinä ja ovi.
	B.wall(self, Vector2(-HALF.x, HALF.y), Vector2(3.6, HALF.y), 0.55, white.darkened(0.05), 0.55)
	B.wall(self, Vector2(5.6, HALF.y), Vector2(HALF.x, HALF.y), 0.55, white.darkened(0.05), 0.55)
	var out_sign := B.sign_plate(self, "ULOS →", Color(0.1, 0.45, 0.2), Color.WHITE, 0.22, 34)
	out_sign.position = Vector3(4.6, 0.8, HALF.y - 0.05)
	out_sign.rotation.x = -0.6
	B.mesh(self, B.boxm(Vector3(2.0, 0.015, 1.1)), Vector3(4.6, 0.012, HALF.y - 0.6), Color(0.2, 0.2, 0.22))
	# Katto alaspäin (kävelykamera näkee läpi) ja valokiskot spotteineen.
	var ceil := MeshInstance3D.new()
	var cq := QuadMesh.new()
	cq.size = Vector2(HALF.x * 2.0, HALF.y * 2.0)
	ceil.mesh = cq
	ceil.position = Vector3(0, WALL_H, 0)
	ceil.rotation_degrees.x = 90.0
	ceil.material_override = B.mat(Color(0.93, 0.92, 0.9))
	add_child(ceil)
	for lp: Vector3 in [Vector3(-3.5, 3.3, -3.0), Vector3(1.0, 3.3, -3.0), Vector3(-3.5, 3.3, 2.0), Vector3(1.5, 3.3, 2.0), Vector3(5.8, 3.3, -1.5)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.omni_range = 7.0
		l.light_energy = 0.55
		l.light_color = Color(1.0, 0.96, 0.9)
		add_child(l)
	var spot_l := SpotLight3D.new()  # pääseinän taulut
	spot_l.position = Vector3(0, 3.4, -HALF.y + 2.6)
	spot_l.rotation_degrees.x = -42.0
	spot_l.spot_range = 6.0
	spot_l.spot_angle = 60.0
	spot_l.light_energy = 1.2
	add_child(spot_l)


## Päägalleria: pääseinän kolme taulua (nivel naulassa, vesivaaka päällä) ja sivuseinän taulut nimilaattoineen,
## keskellä museopenkki.
func _build_gallery() -> void:
	for i in 3:
		var h: Vector3 = HANG[i]
		B.mesh(self, B.cyl(0.008, 0.008, 0.04, 6), h + Vector3(0, 0, 0.02), Color(0.3, 0.3, 0.3), Vector3(90, 0, 0))  # naula
		var piv := Node3D.new()
		piv.position = h
		add_child(piv)
		var w: Array = WORKS[i]
		_painting(piv, Vector3(0, -PAINT_SIZE.y / 2.0 - 0.12, 0.03), PAINT_SIZE, int(w[1]), float(w[2]))
		# Ripustusnaru naulasta kehyksen kulmiin.
		for sx: float in [-1.0, 1.0]:
			B.tube(piv, Vector3(0, 0, 0.02), Vector3(sx * PAINT_SIZE.x * 0.35, -0.12, 0.01), 0.003, Color(0.2, 0.2, 0.2))
		# Vesivaaka kehyksen yläreunalla: keltainen runko, lasiputki ja kupla.
		var top := Vector3(0, -0.12 + 0.025, 0.07)
		B.mesh(piv, B.boxm(Vector3(0.4, 0.035, 0.03)), top, Color(0.95, 0.75, 0.1))
		var tube := B.mesh(piv, B.boxm(Vector3(0.28, 0.018, 0.005)), top + Vector3(0, 0, 0.016), Color(0.75, 0.95, 0.5))
		tube.material_override = B.unshaded(Color(0.7, 0.92, 0.45))
		for mx: float in [-0.025, 0.025]:
			B.mesh(piv, B.boxm(Vector3(0.003, 0.02, 0.002)), top + Vector3(mx, 0, 0.019), Color(0.1, 0.1, 0.1))
		var bn := Node3D.new()  # kuplan nivel (set_tilt siirtää x:ää)
		bn.position = top
		piv.add_child(bn)
		var bub := B.mesh(bn, B.sphere(0.008, 8), Vector3(0, 0, 0.019), Color.WHITE)
		bub.scale = Vector3(2.4, 1.0, 0.6)
		bub.material_override = B.unshaded(Color(1, 1, 0.95))
		levels.append(bn)
		paintings.append(piv)
		_label(Vector3(h.x + PAINT_SIZE.x / 2.0 + 0.2, 1.05, h.z + 0.01), 0.0, str(w[0]))
	# Sivuseinän (-X) taulut ikkunoiden välissä ja +X-seinällä putkan edessä.
	for k in 2:
		var w: Array = WORKS[3 + k]
		var z := -1.3 + k * 2.6
		var n := Node3D.new()
		n.position = Vector3(-HALF.x + WALL_IN + 0.02, 0.65, z)  # ikkunoiden alapuolella
		n.rotation.y = PI / 2.0
		add_child(n)
		_painting(n, Vector3(0, 0.6, 0.03), Vector2(0.9, 0.7), int(w[1]), float(w[2]))
		_label(Vector3(-HALF.x + WALL_IN + 0.02, 1.0, z + 0.65), PI / 2.0, str(w[0]))
	for k in 2:
		var w: Array = WORKS[5 + k]
		var n := Node3D.new()
		n.position = Vector3(HALF.x - WALL_IN - 0.02, 1.0, 2.3 + k * 2.0)
		n.rotation.y = -PI / 2.0
		add_child(n)
		_painting(n, Vector3(0, 0.6, 0.03), Vector2(0.8, 1.0), int(w[1]), float(w[2]))
	# Museopenkki keskellä (ei selkänojaa).
	B.solid(self, Vector3(1.8, 0.42, 0.45), Vector3(0, 0.21, -1.4), Color(0.4, 0.28, 0.18))
	B.mesh(self, B.boxm(Vector3(1.82, 0.04, 0.47)), Vector3(0, 0.44, -1.4), Color(0.55, 0.4, 0.26))


func _label(p: Vector3, yaw: float, text: String) -> void:
	var l := B.sign_plate(self, text, Color(0.97, 0.97, 0.95), Color(0.15, 0.15, 0.15), 0.05, 20)
	l.position = p
	l.rotation.y = yaw


## Taulu: kultainen tai musta kehys (yläreuna vaalea, alareuna tumma), passepartout ja maalaus varjostimella.
func _painting(parent: Node3D, c: Vector3, size: Vector2, style: int, seed: float) -> void:
	var gold := style % 2 == 0
	var fc := Color(0.72, 0.56, 0.25) if gold else Color(0.12, 0.12, 0.12)
	var fw := 0.07
	for e in [[Vector3(0, size.y / 2.0 + fw / 2.0, 0), Vector3(size.x + fw * 2.0, fw, 0.05), 0.12],
			[Vector3(0, -size.y / 2.0 - fw / 2.0, 0), Vector3(size.x + fw * 2.0, fw, 0.05), -0.15],
			[Vector3(-size.x / 2.0 - fw / 2.0, 0, 0), Vector3(fw, size.y, 0.05), 0.0],
			[Vector3(size.x / 2.0 + fw / 2.0, 0, 0), Vector3(fw, size.y, 0.05), -0.05]]:
		var col: Color = fc.lightened(e[2]) if e[2] > 0.0 else fc.darkened(-e[2])
		B.mesh(parent, B.boxm(e[1]), c + e[0], col)
	B.mesh(parent, B.boxm(Vector3(size.x, size.y, 0.02)), c + Vector3(0, 0, -0.005), Color(0.95, 0.94, 0.9))
	var q := QuadMesh.new()
	q.size = size - Vector2(0.12, 0.12)
	var m := MeshInstance3D.new()
	m.mesh = q
	m.position = c + Vector3(0, 0, 0.007)
	var sm := ShaderMaterial.new()
	sm.shader = _paint_shader()
	sm.set_shader_parameter("style", float(style))
	sm.set_shader_parameter("seed", seed)
	m.material_override = sm
	parent.add_child(m)


## Aula: vastaanottotiski esitteineen, avajaiskahvit pyöreällä pöydällä (kahvikannu, kupit, pullat ja kukat) ja
## museon kyltti aulan seinällä.
func _build_lobby() -> void:
	var dc := Vector3(-3.6, 0, 4.0)
	B.solid(self, Vector3(2.2, 1.0, 0.6), dc + Vector3(0, 0.5, 0), Color(0.85, 0.83, 0.78))
	B.mesh(self, B.boxm(Vector3(2.25, 0.04, 0.65)), dc + Vector3(0, 1.02, 0), Color(0.35, 0.3, 0.28))
	for k in 4:
		B.mesh(self, B.boxm(Vector3(0.15, 0.01, 0.21)), dc + Vector3(-0.8 + k * 0.18, 1.045, -0.1), [Color(0.9, 0.3, 0.2), Color(0.2, 0.4, 0.7), Color(0.95, 0.85, 0.3), Color(0.3, 0.6, 0.35)][k])
	var ks := B.sign_plate(self, "KAJAANIN TAIDEMUSEO", Color(0.42, 0.3, 0.22), Color(0.95, 0.92, 0.84), 0.2, 30)
	ks.position = Vector3(-HALF.x + 0.12, 2.4, 4.4)
	ks.rotation.y = PI / 2.0
	var av := B.sign_plate(self, "AVAJAISVIIKKO\nTERVETULOA!", Color(0.95, 0.92, 0.84), Color(0.55, 0.12, 0.12), 0.16, 26)
	av.position = Vector3(-HALF.x + 0.12, 1.75, 4.4)
	av.rotation.y = PI / 2.0
	# Kahvipöytä.
	var tc := Vector3(0.6, 0, 3.3)
	B.solid(self, Vector3(0.12, 0.74, 0.12), tc + Vector3(0, 0.37, 0), Color(0.3, 0.3, 0.3))
	B.mesh(self, B.cyl(0.5, 0.5, 0.04, 28), tc + Vector3(0, 0.76, 0), Color(0.97, 0.97, 0.95))  # liina
	B.mesh(self, B.cyl(0.52, 0.52, 0.12, 28), tc + Vector3(0, 0.71, 0), Color(0.95, 0.95, 0.93))
	B.mesh(self, B.cyl(0.07, 0.09, 0.24, 14), tc + Vector3(-0.2, 0.9, -0.1), Color(0.8, 0.8, 0.82))  # kannu
	B.mesh(self, B.cyl(0.015, 0.015, 0.1, 6), tc + Vector3(-0.29, 0.95, -0.1), Color(0.6, 0.6, 0.62), Vector3(0, 0, 50))
	for k in 5:
		var a := TAU * k / 5.0 + 0.4
		var cp := tc + Vector3(cos(a) * 0.36, 0.81, sin(a) * 0.36)
		B.mesh(self, B.cyl(0.06, 0.06, 0.01, 14), cp + Vector3(0, -0.02, 0), Color(0.97, 0.97, 0.97))
		B.mesh(self, B.cyl(0.035, 0.03, 0.06, 12), cp + Vector3(0, 0.01, 0), Color(0.97, 0.97, 0.97))
	B.mesh(self, B.cyl(0.15, 0.15, 0.012, 20), tc + Vector3(0.15, 0.79, 0.1), Color(0.9, 0.9, 0.95))
	for k in 6:
		var bun := B.mesh(self, B.sphere(0.04, 10), tc + Vector3(0.08 + (k % 3) * 0.07, 0.82, 0.05 + (k / 3) * 0.08), Color(0.82, 0.58, 0.28))
		bun.scale = Vector3(1, 0.6, 1)
	B.mesh(self, B.cyl(0.04, 0.05, 0.18, 12), tc + Vector3(0.05, 0.87, -0.25), Color(0.6, 0.75, 0.8))  # maljakko
	for k in 5:
		var fl := B.mesh(self, B.sphere(0.035, 8), tc + Vector3(0.05 + (k - 2) * 0.03, 1.0 + (k % 2) * 0.04, -0.25 + (k % 3 - 1) * 0.02), [Color(0.9, 0.2, 0.3), Color(0.95, 0.85, 0.2), Color(0.95, 0.95, 0.95)][k % 3])
		fl.scale = Vector3(1, 0.7, 1)


## Säilytetty putkahuone +X-päädyssä: rapatut seinät, kalteriseinä ja avoin kalteriovi, puupenkki takaseinällä,
## pieni ikkuna ylhäällä ja kyltti.
func _build_cell() -> void:
	var plaster := Color(0.82, 0.8, 0.72)
	var iron := Color(0.22, 0.23, 0.24)
	for z: float in [CELL_Z.x, CELL_Z.y]:
		B.wall(self, Vector2(CELL_X, z), Vector2(HALF.x, z), WALL_H, plaster, WALL_H, 0.15)
	B.mesh(self, B.boxm(Vector3(HALF.x - CELL_X - 0.1, 0.01, CELL_Z.y - CELL_Z.x - 0.1)), Vector3((CELL_X + HALF.x) / 2.0, 0.006, (CELL_Z.x + CELL_Z.y) / 2.0), Color(0.5, 0.5, 0.48))
	# Kalteriseinä: pystytangot ja poikkiraudat, ovi auki (kääntynyt sisään) z-välin pohjoispäässä.
	var door_z0 := CELL_Z.y - 1.0
	var z := CELL_Z.x + 0.12
	while z < door_z0:
		B.mesh(self, B.cyl(0.015, 0.015, 2.3, 6), Vector3(CELL_X, 1.15, z), iron)
		z += 0.13
	for y: float in [0.1, 1.1, 2.25]:
		B.mesh(self, B.boxm(Vector3(0.04, 0.05, door_z0 - CELL_Z.x)), Vector3(CELL_X, y, (CELL_Z.x + door_z0) / 2.0), iron)
	B.mesh(self, B.boxm(Vector3(0.06, 1.3, 0.12)), Vector3(CELL_X, WALL_H - 0.65, (CELL_Z.x + CELL_Z.y) / 2.0), plaster)  # palkki
	B.mesh(self, B.boxm(Vector3(0.06, WALL_H - 2.3, CELL_Z.y - CELL_Z.x)), Vector3(CELL_X, 2.3 + (WALL_H - 2.3) / 2.0, (CELL_Z.x + CELL_Z.y) / 2.0), plaster)
	var body := StaticBody3D.new()
	body.position = Vector3(CELL_X, 1.15, (CELL_Z.x + door_z0) / 2.0)
	body.add_child(B.box_shape(Vector3(0.1, 2.3, door_z0 - CELL_Z.x)))
	add_child(body)
	var door := Node3D.new()  # avoin ovi saranasta (door_z0) sisäänpäin
	door.position = Vector3(CELL_X, 0, door_z0)
	door.rotation_degrees.y = -70.0
	add_child(door)
	for k in 7:
		B.mesh(door, B.cyl(0.015, 0.015, 2.2, 6), Vector3(0, 1.12, 0.1 + k * 0.13), iron)
	for y: float in [0.12, 1.1, 2.2]:
		B.mesh(door, B.boxm(Vector3(0.04, 0.05, 0.9)), Vector3(0, y, 0.48), iron)
	# Penkki takaseinällä (lankku kahden kannattimen päällä).
	B.solid(self, Vector3(0.5, 0.06, 1.8), Vector3(HALF.x - 0.3, BENCH.y - 0.03, BENCH.z), Color(0.45, 0.32, 0.2))
	for bz: float in [-0.7, 0.7]:
		B.mesh(self, B.boxm(Vector3(0.45, BENCH.y - 0.06, 0.06)), Vector3(HALF.x - 0.3, (BENCH.y - 0.06) / 2.0, BENCH.z + bz), Color(0.35, 0.25, 0.15))
	var win := B.mesh(self, B.boxm(Vector3(0.03, 0.3, 0.6)), Vector3(HALF.x - 0.11, 2.9, BENCH.z), Color(0.7, 0.8, 0.9))
	win.material_override = B.unshaded(Color(0.75, 0.82, 0.9))
	for k in 4:
		B.mesh(self, B.cyl(0.01, 0.01, 0.3, 6), Vector3(HALF.x - 0.13, 2.9, BENCH.z - 0.22 + k * 0.15), iron)
	var cs := B.sign_plate(self, "PUTKAHUONE\nKAJAANIN POLIISILAITOS 1936–1985", Color(0.95, 0.92, 0.84), Color(0.25, 0.2, 0.15), 0.1, 22)
	cs.position = Vector3(CELL_X - 0.05, 2.55, door_z0 - 1.0)
	cs.rotation.y = -PI / 2.0


func _build_people() -> void:
	director = Looks.make(self, {"model": "female", "shirt": Color(0.15, 0.15, 0.18), "pants": Color(0.15, 0.15, 0.18), "shoes": Color(0.1, 0.08, 0.07),
		"hair": "Hair_Buns", "hair_color": Color(0.55, 0.35, 0.2), "height": 1.68})
	director.position = Vector3(-3.6, 0, 4.65)
	director.rotation.y = B.yaw_to(Vector3(0, 0, -1))
	director.play("Idle", 0.0)
	_bubbles[director] = B.bubble(director, Vector3(0, 1.95, 0), Color.WHITE, 0.7)
	var looks := [
		[Vector3(-4.6, 0, -0.5), Vector3(-1, 0, -0.3), {"shirt": Color(0.4, 0.3, 0.25), "pants": Color(0.25, 0.25, 0.28), "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.75, 0.75, 0.72), "height": 1.75}],
		[Vector3(1.3, 0, 2.9), Vector3(-1, 0, 0.2), {"model": "female", "shirt": Color(0.6, 0.25, 0.35), "pants": Color(0.2, 0.2, 0.25), "hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.4), "height": 1.66}],
		[Vector3(1.0, 0, -3.6), Vector3(-0.2, 0, -1), {"shirt": Color(0.2, 0.35, 0.3), "pants": Color(0.3, 0.28, 0.25), "hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.8}],
	]
	for g: Array in looks:
		var look: Dictionary = (g[2] as Dictionary).duplicate()
		look.merge({"shoes": Color(0.12, 0.1, 0.08)})
		var c := Looks.make(self, look)
		c.position = g[0]
		c.rotation.y = B.yaw_to(g[1])
		c.play("Idle", 0.0)
		c.anim.advance(randf() * 2.0)
		_bubbles[c] = B.bubble(c, Vector3(0, 1.95, 0), Color.WHITE, 0.6)
		guests.append(c)


## Maalausvarjostin: style 0 maisema (vaarat, järvi, ilta-aurinko), 1 abstrakti (värikentät ja siveltimenvedot),
## 2 talvi (lumi, kuuset ja sininen hämärä), 3 kaupunki (talojen rivi sateessa). Siveltimen jälki kohinana.
var _pshader: Shader


func _paint_shader() -> Shader:
	if _pshader != null:
		return _pshader  # yksi varjostin kaikille tauluille (käännös kerran, ei valkoista ensiruutua)
	var s := Shader.new()
	_pshader = s
	s.code = """
shader_type spatial;
render_mode unshaded;
uniform float style = 0.0;
uniform float seed = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 uv = vec2(UV.x, UV.y);
	vec3 col;
	float n = noise(uv * vec2(40.0, 12.0) + seed * 7.0) * 0.5 + noise(uv * 90.0 + seed) * 0.5;
	if (style < 0.5) {
		col = mix(vec3(0.98, 0.7, 0.35), vec3(0.35, 0.45, 0.75), clamp(1.0 - uv.y * 2.2, 0.0, 1.0));
		float hill = 0.45 + 0.08 * sin(uv.x * 5.0 + seed) + 0.04 * sin(uv.x * 13.0 + seed * 2.0);
		if (uv.y > hill) col = mix(vec3(0.2, 0.3, 0.22), vec3(0.12, 0.2, 0.15), n);
		if (uv.y > 0.65) col = mix(vec3(0.85, 0.6, 0.35), vec3(0.25, 0.35, 0.55), clamp((uv.y - 0.65) * 4.0 + n * 0.3, 0.0, 1.0));
		col += vec3(1.0, 0.8, 0.4) * smoothstep(0.08, 0.0, length((uv - vec2(0.65, 0.38)) * vec2(1.4, 1.0)));
	} else if (style < 1.5) {
		vec3 a = vec3(0.85, 0.2, 0.15), b = vec3(0.15, 0.25, 0.6), c = vec3(0.95, 0.8, 0.3);
		if (seed > 5.0) { a = vec3(0.2, 0.35, 0.75); b = vec3(0.9, 0.9, 0.85); c = vec3(0.1, 0.15, 0.3); }
		col = mix(a, b, step(0.45 + 0.2 * sin(uv.y * 3.0 + seed), uv.x));
		col = mix(col, c, smoothstep(0.03, 0.0, abs(length(uv - vec2(0.4, 0.55)) - 0.2)));
		col = mix(col, vec3(0.08), smoothstep(0.012, 0.0, abs(uv.y - 0.3 - 0.3 * uv.x + 0.05 * sin(uv.x * 20.0))));
	} else if (style < 2.5) {
		col = mix(vec3(0.75, 0.8, 0.92), vec3(0.45, 0.55, 0.78), uv.y * 0.6);
		if (uv.y > 0.6 + 0.03 * sin(uv.x * 6.0 + seed)) col = vec3(0.92, 0.93, 0.97) - n * 0.08;
		for (int k = 0; k < 6; k++) {
			float x = 0.1 + float(k) * 0.16 + 0.03 * sin(seed + float(k));
			float hgt = 0.35 + 0.15 * hash(vec2(float(k), seed));
			float w = (uv.y - (0.62 - hgt)) * 0.18;
			if (uv.y < 0.64 && uv.y > 0.62 - hgt && abs(uv.x - x) < w) col = vec3(0.12, 0.25, 0.2) + n * 0.05;
		}
		if (seed > 6.0 && uv.y > 0.7 && uv.y < 0.8 && fract(uv.x * 4.0) < 0.85) col = vec3(0.45, 0.32, 0.2);
	} else {
		col = mix(vec3(0.45, 0.48, 0.55), vec3(0.3, 0.32, 0.38), uv.y);
		float bx = floor(uv.x * 6.0);
		float top = 0.25 + 0.2 * hash(vec2(bx, seed));
		if (uv.y > top) {
			col = mix(vec3(0.75, 0.55, 0.35), vec3(0.85, 0.8, 0.6), hash(vec2(bx, 2.0)));
			vec2 w = fract(vec2(uv.x * 18.0, uv.y * 10.0));
			if (w.x > 0.3 && w.x < 0.7 && w.y > 0.35 && w.y < 0.75 && uv.y < 0.75) col = vec3(0.95, 0.85, 0.5);
		}
		if (uv.y > 0.78) col = vec3(0.25, 0.26, 0.28) + n * 0.1;
		col += 0.12 * smoothstep(0.004, 0.0, abs(fract(uv.x * 30.0 + uv.y * 6.0) - 0.5) - 0.48);
	}
	col *= 0.9 + n * 0.2;
	ALBEDO = col;
}
"""
	return s
