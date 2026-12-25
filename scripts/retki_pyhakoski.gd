extends Node3D
## Pyhäkoski (retket.gd "pyhakoski"): Oulujoen voimalaitoskylä, taskukohtaus kuten retki_hiidenportti.gd. Kävely player_walker.gd:llä.
## Takana joki ja voimalaitos, edessä kioski, tanssipaikan portaat ja pari rivitaloa. Vahtimestari kertoo voimalaitoksesta, kioski ja portaat
## kertovat omat tarinansa; hiljainen, kunnioittava sävy. Tiedot "sanotaan"-muodossa, tarkistettava; kylä on tyylitelty.
## Paikallinen -Z = joki ja voimalaitos (takana), +Z = kylätie ja kamera. Vahtimestari katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
const Forest := preload("res://scripts/forest.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const HALF := Vector2(8.0, 6.0)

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
	"vahtimestari": [Vector3(-3.4, 0, 0.8), "[E] Juttele vahtimestarin kanssa"],
	"kioski": [Vector3(4.6, 0, 1.6), "[E] Kioski: kuuntele kioskin tarina"],
	"portaat": [Vector3(-0.2, 0, 3.2), "[E] Tanssipaikan portaat"],
}
var _enter_frame := -1
var _guard: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.4, 0.4, 2.2)  # vahtimestarin vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "gravel"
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
	_guard.play("Idle_Talking", 0.2)


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guard.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guard.play("Idle", 0.3)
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


## Avotanssilava männikön reunassa: lankkulattia, kaide, kulmapylväät ja portaat tielle päin (+Z).
func _tanssilava() -> void:
	var c := Color(0.56, 0.44, 0.3)
	var valk := Color(0.92, 0.9, 0.83)
	for i in 26:
		S.puu(self, Vector3(0.155, 0.04, 3.4), Vector3(-2.2 + i * 0.16, 0.46, -0.8), c.darkened(0.05 * (i % 3)))
	for z: float in [-2.48, 0.88]:
		S.puu(self, Vector3(4.2, 0.36, 0.04), Vector3(-0.2, 0.25, z), c.darkened(0.25))
	for x: float in [-2.28, 1.88]:
		S.puu(self, Vector3(0.04, 0.36, 3.36), Vector3(x, 0.25, -0.8), c.darkened(0.25))
	for q: Array in [[-2.2, -2.4], [1.8, -2.4], [-2.2, 0.8], [1.8, 0.8], [-1.0, 0.8], [0.6, 0.8], [-0.2, -2.4], [-2.2, -0.8], [1.8, -0.8]]:
		S.puu(self, Vector3(0.09, 0.95, 0.09), Vector3(q[0], 0.95, q[1]), valk)
	for y: float in [0.92, 1.38]:
		S.puu(self, Vector3(4.09, 0.08, 0.05), Vector3(-0.2, y, -2.4), valk)
		for x: float in [-2.2, 1.8]:
			S.puu(self, Vector3(0.05, 0.08, 3.2), Vector3(x, y, -0.8), valk)
		for x: float in [-1.6, 1.2]:
			S.puu(self, Vector3(1.2, 0.08, 0.05), Vector3(x, y, 0.8), valk)
	for i in 3:
		S.puu(self, Vector3(1.7, 0.05, 0.34), Vector3(-0.2, 0.44 - (i + 1) * 0.13, 1.05 + i * 0.3), c)
		S.puu(self, Vector3(1.7, 0.1, 0.03), Vector3(-0.2, 0.37 - (i + 1) * 0.13, 0.92 + i * 0.3), c.darkened(0.2))
	E.este(self, Vector3(4.2, 1.4, 3.5), Vector3(-0.2, 0.7, -0.8))
	E.este(self, Vector3(1.7, 0.4, 0.9), Vector3(-0.2, 0.2, 1.35))


func _build() -> void:
	# Oulujoki, voimalaitos virran poikki, kylätie, kioski, tanssilava ja rivitalo mäntyjen alla.
	RetkiMaasto.luo(self, HALF, {"siemen": 5, "polut": [[[Vector2(-60, 3.6), Vector2(-8, 3.4), Vector2(8, 3.4), Vector2(60, 3.2)], 2.6, RetkiMaasto.SORA],
			[[Vector2(4.6, 3.0), Vector2(4.6, 0.6)], 1.8, RetkiMaasto.SORA], [[Vector2(-0.2, 3.0), Vector2(-0.2, 1.8)], 1.6, RetkiMaasto.SORA],
			[[Vector2(-10.5, 3.0), Vector2(-10.5, 0.6)], 1.0, RetkiMaasto.SORA]],
		"vedet": [{"alue": Rect2(-95, -29.5, 190, 24.0), "y": -0.55, "syv": 2.2, "ranta": 2.2, "mutka": 0.5, "syva": Color(0.05, 0.1, 0.12), "lapi": 0.1, "aalto": 0.3, "pohja": RetkiMaasto.SORA}],
		"tasainen": [Rect2(-24, -4, 18, 9)], "tyhjat": [Rect2(-2.3, -2.6, 4.4, 4.9), Rect2(3.2, -1.4, 2.8, 2.6), Rect2(-22.5, -4.6, 15.0, 7.0)],
		"metsa": {"n": 150, "osuudet": Vector3(0.7, 0.15, 0.15), "h": Vector2(9, 15), "pois": [Rect2(-24, -5.5, 48, 6)]},
		"puut": [[-6.9, -2.2, 11.0, Forest.PINE], [7.6, -2.6, 10.0, Forest.PINE], [11.0, -3.6, 12.0, Forest.PINE], [-25.0, -3.0, 12.0, Forest.PINE], [15.0, 0.0, 9.0, Forest.BIRCH]],
		"ruoho": 14.0, "ruoho_h": 0.1, "kukat": [["kakkara", Rect2(-8, -5, 16, 7), 40]], "kivet": 30, "varvut": 700})
	E.voimalaitos(self, Vector3(4.0, -0.55, -26.0), 0.42)
	for i in 5:
		E.vaahto(self, Vector3(-3.0 + i * 3.2, -0.5, -22.6 + (i % 2) * 1.2), Vector2(7.0, 5.0), 0.75, -PI / 2.0, 1.2)
	E.kioski(self, Vector3(4.6, 0, -0.2), Vector3(2.2, 2.2, 1.8), Color(0.62, 0.17, 0.13), true)
	_tanssilava()
	# Rivitalo pihatien varrella: julkisivu tielle.
	Lavaste.talot(self, [["K6", Vector3(-15.0, 0, -1.4), PI, {"l": 14.0, "d": 6.0, "n": 2, "wall": Color(0.74, 0.62, 0.36), "roof": Color(0.3, 0.2, 0.17), "trim": Color(0.9, 0.88, 0.8)}]])
	E.este(self, Vector3(14.0, 3.0, 6.0), Vector3(-15.0, 1.5, -1.4))
	Lavaste.katulamppu(self, Vector3(-6.6, 0, 1.6), Vector3(0, 0, 1), false)
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "PYHÄKOSKI", bg, fg, 0.34, 72, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true})
	# Pääkyltti kahdella tolpalla kylätien takana oikealla: näkyy tulopaikalta, eikä jää pelaajan ja kameran väliin.
	t1.position = Vector3(7.2, 1.7, 1.2)
	t1.rotation_degrees.x = -35.0
	Kyltit.jaloille(t1)
	E.kyltti_este(self, t1)
	var t2 := B.sign_plate(self, "KIOSKI", Color(0.95, 0.9, 0.8), Color(0.55, 0.15, 0.12), 0.34, 64, Color(0.72, 0.25, 0.2), "cooper", {"laji": Kyltit.EMALI, "yksi": true})
	t2.position = Vector3(4.6, 2.34 + float(t2.get_meta("height")) / 2.0, 0.92)  # katon (yläpinta 2,3, etureuna z 0,98) päällä
	var info := B.sign_plate(self, "OULUJOKI\nVoimalaitoskylä\nvoimalaitos 1951", bg, fg, 0.34, 60, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(-5.2, 1.5, 1.4)  # tien takareunassa, ei ajoradalla
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Vahtimestari (katsoo +Z:aan).
	_guard = Looks.make(self, {"shirt": Color(0.3, 0.4, 0.5), "tuck": true, "pants": Color(0.2, 0.22, 0.28),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "tyokenka", "hair": "Hair_SimpleParted", "iakas": true, "hair_color": Color(0.6, 0.6, 0.62), "height": 1.76})
	_guard.position = Vector3(-3.4, 0, -0.2)
	_guard.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guard.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.95, 0.85)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)
