extends Node3D
## Kajaani (retket.gd "kajaani"): Kajaanin linnan rauniot Kajaaninjoen saarella, taskukohtaus kuten retki_pyhakoski.gd. Kävely player_walker.gd:llä.
## Takana joki ja rauniomuuri, vasemmalla tervavene laiturissa (E: vene lipuu joella, tervamies kertoo), oikealla Messeniuksen muistotaulu.
## Tiedot "sanotaan"-muodossa, tarkistettava; rauniot on tyylitelty. Paikallinen -Z = joki ja rauniot (takana), +Z = polku ja kamera.
## Tervamies katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Keisari := preload("res://scripts/keisarin_maisema.gd")
const Forest := preload("res://scripts/forest.gd")
const HALF := Vector2(8.0, 6.0)
const TILT := -25.0

signal exited
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var spot := ""
var legenda: RefCounted
var spots := {
	"ovi": [Vector3(6.4, 0, 4.8), "[E] Ulos: taksille takaisin lähtöpaikkaan"],
	"rauniot": [Vector3(0.6, 0, -0.4), "[E] Linnan rauniot"],
	"tervavene": [Vector3(-4.2, 0, 0.6), "[E] Tervavene: katso, kun vene lähtee"],
	"messenius": [Vector3(4.6, 0, 2.7), "[E] Messeniuksen muistotaulu"],
}
var _enter_frame := -1
var _boatman: Node3D
var _boat: Node3D
var _boat_t := -1.0
var _bubble: Label3D
var _bubble_t := 0.0
const BOAT_X0 := -5.6
const BOAT_X1 := 46.0  # näkymän ulkopuolella: siellä vene palaa huomaamatta laituriin
const BOAT_Y := -0.22
const BOAT_Z := -3.95
const BOAT_AIKA := 13.0
const BUBBLE_AT := Vector3(-6.4, 0.4, 2.6)  # tervamiehen vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "grass"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 3.4, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.8)]
	add_child(walker)
	RetkiMaasto.kamera(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(-2.6, 0, -0.9)
	walker.rotation.y = B.yaw_to(Vector3(-1, 0, -1))
	walker.visible = true
	walker.activate()


func leave() -> void:
	active = false
	walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(text: String, t := 4.5) -> void:
	_bubble.text = text
	_bubble_t = t
	_boatman.play("Idle_Talking", 0.2)


## Tervavene lipuu laiturista joen poikki (kohtaus); kutsutaan main.gd:stä tervavene-valinnan jälkeen.
func launch_boat() -> void:
	_boat_t = 0.0


func _process(delta: float) -> void:
	if _boat_t >= 0.0:
		_boat_t += delta
		var k := clampf(_boat_t / BOAT_AIKA, 0.0, 1.0)
		_boat.position.x = lerpf(BOAT_X0, BOAT_X1, k * k * (1.6 - 0.6 * k))  # lähtee hitaasti ja virta kiihdyttää
		_boat.position.y = BOAT_Y + sin(_boat_t * 2.2) * 0.03
		_boat.rotation_degrees.x = sin(_boat_t * 1.7) * 2.0
		if k >= 1.0:  # perillä: takaisin laituriin
			_boat_t = -1.0
			_boat.position = Vector3(BOAT_X0, BOAT_Y, BOAT_Z)
			_boat.rotation_degrees.x = 0.0
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_boatman.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_boatman.play("Idle", 0.3)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	var p := walker.position
	var best := ""
	var bd := 1.8
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	hint = ""
	spot = best
	if best == "":
		return
	hint = spots[best][1]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Kajaanin linnan rauniot saarella: särkynyt harmaakivimuuri, jonka kummassakin päässä on pyöreän tornin tynkä (linna 1604-1619, räjäytetty 1716).
func _rauniot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var korkeudet := func(n: int, h0: float, h1: float) -> Array:
		var t := []
		var h := rng.randf_range(h0, h1)
		for i in n:
			h = clampf(h + rng.randf_range(-0.55, 0.55), h0, h1)
			t.append(h)
		return t
	var a := Vector3(-3.4, -0.1, -11.4)
	var b := Vector3(8.4, -0.1, -11.0)
	E.muuri(self, a, Vector3(0.6, -0.1, -10.6), 1.1, korkeudet.call(12, 1.6, 3.0), {}, false)
	E.muuri(self, Vector3(2.4, -0.1, -10.4), b, 1.1, korkeudet.call(16, 1.3, 3.4), {}, false)
	E.muuri(self, a + Vector3(0, 0, -5.6), b + Vector3(0, 0, -5.8), 1.1, korkeudet.call(26, 2.0, 4.0), {}, false)
	for t: Array in [[a + Vector3(-0.8, 0, -2.8), 2.9, 1.8, 3.6], [b + Vector3(0.9, 0, -2.9), 3.1, 2.4, 4.6]]:
		var h: Array = korkeudet.call(49, t[2], t[3])
		h[48] = h[0]
		for i in 16:
			var k0 := TAU * i / 16.0
			var k1 := TAU * (i + 1) / 16.0
			var c: Vector3 = t[0]
			var r: float = t[1]
			E.muuri(self, c + Vector3(cos(k0) * r, 0, sin(k0) * r), c + Vector3(cos(k1) * r, 0, sin(k1) * r), 1.0, h.slice(i * 3, i * 3 + 4), {}, false)
	for i in 26:  # romahtaneita lohkareita muurin juurella
		var r := rng.randf_range(0.18, 0.5)
		RetkiMaasto.kivi(self, Vector3(rng.randf_range(-5.5, 10.5), -0.05, rng.randf_range(-10.0, -9.0)), Vector3(r * 1.2, r * 0.8, r), i % 3, i * 1.3, Color(0.52, 0.5, 0.47), 0.3)


func _build() -> void:
	# Kajaaninjoki: rantapolku, saari linnanraunioineen virran keskellä, koski sen kummallakin puolella ja vastarannan metsä.
	RetkiMaasto.luo(self, HALF, {"siemen": 17, "polut": [[[Vector2(-50, 4.2), Vector2(-8, 3.4), Vector2(8, 3.4), Vector2(50, 4.6)], 2.2, RetkiMaasto.SORA], [[Vector2(-4.6, 3.0), Vector2(-5.2, 0.6), Vector2(-5.4, -2.2)], 1.3, RetkiMaasto.SORA],
			[[Vector2(0.6, 3.0), Vector2(0.6, -0.6)], 1.3, RetkiMaasto.SORA]],
		"vedet": [{"alue": Rect2(-95, -30.0, 190, 26.9), "saaret": [Rect2(-7.0, -20.0, 19.0, 11.0)], "y": -0.22, "syv": 1.3, "ranta": 1.5, "mutka": 0.4, "syva": Color(0.06, 0.1, 0.11), "lapi": 0.25, "aalto": 0.5, "pohja": RetkiMaasto.SORA}],
		"tasainen": [Rect2(-8, -21, 21, 13)], "tyhjat": [Rect2(-6.7, -2.8, 2.6, 1.2)],
		"metsa": {"n": 140, "osuudet": Vector3(0.35, 0.3, 0.35), "h": Vector2(8, 13), "pois": [Rect2(-9, -22, 23, 15)]},
		"puut": [[-9.0, -1.4, 10.0, Forest.BIRCH], [9.4, -1.2, 11.0, Forest.BIRCH], [-5.4, -16.0, 7.0, Forest.BIRCH], [10.6, -12.5, 6.0, Forest.BIRCH]],
		"ruoho": 14.0, "ruoho_h": 0.1, "kukat": [["kakkara", Rect2(-8, -3, 16, 8), 34]], "kivet": 34, "varvut": 500})
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var kosken := []
	for i in 16:
		kosken.append([-30.0 + i * 4.0 + rng.randf_range(-1.2, 1.2), rng.randf_range(-7.6, -5.4) if i % 3 > 0 else rng.randf_range(-27.0, -22.0), rng.randf_range(0.25, 0.55)])
	E.koskikivet(self, kosken, -0.22)
	for i in 9:
		E.vaahto(self, Vector3(-28.0 + i * 7.0, -0.205, -6.6 + (i % 3) * 0.8), Vector2(9.0, 1.8), 0.5, 0.0, 1.5)
	_rauniot()
	# Laituri: lankkukansi paaluilla ja tervavene sen kyljessä, keula alavirtaan (+X).
	for i in 11:
		S.puu(self, Vector3(0.21, 0.04, 1.15), Vector3(-6.5 + i * 0.22, 0.2, -2.45), Color(0.47, 0.4, 0.31).darkened(0.06 * (i % 3)))
	for x: float in [-6.4, -5.4, -4.4]:
		S.puu(self, Vector3(0.1, 0.1, 1.1), Vector3(x, 0.13, -2.45), Color(0.35, 0.28, 0.2))
		for z: float in [-2.95, -2.1]:
			S.osa(self, B.cyl(0.06, 0.07, 1.3, 10), Vector3(x, -0.3 if z > -2.5 else -0.15, z), K.puu(Color(0.32, 0.25, 0.18), 1))
	_boat = Node3D.new()
	_boat.position = Vector3(BOAT_X0, BOAT_Y, BOAT_Z)
	add_child(_boat)
	Keisari.tervavene(_boat, Vector3.ZERO).rotation.y = -PI / 2.0
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "KAJAANIN LINNA", bg, fg, 0.34, 72, edge, "antiikva", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0.6, 1.7, -1.8)
	t1.rotation_degrees.x = TILT
	Kyltit.jaloille(t1)
	E.kyltti_este(self, t1)
	var t2 := B.sign_plate(self, "TERVAVENE", Color(0.95, 0.9, 0.8), Color(0.3, 0.2, 0.12), 0.34, 64, Color(0.45, 0.32, 0.2), "antiikva", {"laji": Kyltit.PUU, "yksi": true})
	t2.position = Vector3(-2.5, 1.7, 0.9)  # laituripolun oikealla puolella
	t2.rotation_degrees.x = TILT
	Kyltit.jaloille(t2)
	E.kyltti_este(self, t2)
	var info := B.sign_plate(self, "MESSENIUS\nhistorioitsija vankina\nlinnassa 1616–1635", bg, fg, 0.34, 60, edge, "antiikva", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(4.6, 1.5, 1.6)
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Tervamies (katsoo +Z:aan).
	_boatman = Looks.make(self, {"shirt": Color(0.45, 0.3, 0.2), "pants": Color(0.2, 0.2, 0.24),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "kumisaapas", "hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.28, 0.2), "height": 1.78})
	_boatman.position = Vector3(-4.2, 0, -0.4)
	_boatman.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_boatman.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.95, 0.85)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)
