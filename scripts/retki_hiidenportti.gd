extends Node3D
## Hiidenportti, Sotkamo (retket.gd "hiidenportti"): taskukohtaus kuten retki_kuhmo.gd. Kävely player_walker.gd:llä.
## Takana kalliorotko jyrkkine seinineen ja puinen lepolava; sen vieressä [E] aloittaa kiipeilyn (rotko_game.gd). Retkeilijä kertoo rotkosta,
## infokyltti polun alussa. Paikka ja tiedot "sanotaan"-muodossa, tarkistettava; rotko on tyylitelty.
## Paikallinen -Z = rotko (takaseinä), +Z = polku ja kamera. Retkeilijä katsoo +Z:aan. Ei istuvia hahmoja.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const S := preload("res://scripts/sisustus.gd")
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
	"opas": [Vector3(-3.6, 0, 1.0), "[E] Juttele retkeilijän kanssa"],
	"kyltti": [Vector3(4.6, 0, 2.2), "[E] Lue infokyltti"],
	"kiipea": [Vector3(0.0, 0, -2.2), "[E] Kiipeä rotkon seinää"],
}
var _enter_frame := -1
var _guide: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.6, 0.4, 2.4)  # retkeilijän vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5
const GUIDE_LINES := ["Hiidenportti on rotkolaakso, sanotaan. Seinät nousevat jyrkkinä ja alhaalla on viileää.",
	"Kiipeä lavalta lavalle. Punertava ote on löysä, älä roiku siinä.",
	"Jos käsi lipeää, putoat vain edelliselle lavalle. Ei hätää, mutta nolottaa.",
	"Kunnolla ylös pääsee, kun muistaa levätä lavoilla. Kunto loppuu kesken, jos hosuu."]
var _line := 0


func _ready() -> void:
	_build()
	walker = Walker.new()
	walker.alusta = "forest"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF.x + 0.6, -HALF.y + 2.6, HALF.x * 2.0 - 1.2, HALF.y * 2.0 - 3.0)]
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


func say(text: String, t := 3.6) -> void:
	_bubble.text = text
	_bubble_t = t
	_guide.play("Idle_Talking", 0.2)


func next_line() -> String:
	_line = (_line + 1) % GUIDE_LINES.size()
	return GUIDE_LINES[_line]


func _process(delta: float) -> void:
	_bubble_t -= delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guide.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guide.play("Idle", 0.3)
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
	if best == "kiipea" and legenda != null and legenda.nousuja > 0:
		hint = "[E] Kiipeä rotkon seinää (nousuja %d)" % legenda.nousuja
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Kuusia ja mäntyjä rotkon reunoilla: [x, z, korkeus, laji, tyven y] (kallion kansi 7 ja 8 m).
func _reunapuut() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var t := []
	for i in 34:
		var s := -1.0 if i % 2 == 0 else 1.0
		t.append([s * rng.randf_range(4.2, 20.0), rng.randf_range(-14.0, -6.6), rng.randf_range(5.0, 9.5), Forest.SPRUCE if i % 3 > 0 else Forest.PINE, 7.15 if s < 0.0 else 8.15])
	return t


func _build() -> void:
	# Kuusimetsän polku päättyy rotkon suulle: kaksi pystysuoraa kallioseinämää, välissä louhikko ja puro, jotka jatkuvat kaukaisuuteen.
	RetkiMaasto.luo(self, HALF, {"siemen": 29, "polut": [[[Vector2(12, 7.0), Vector2(6.4, 4.8), Vector2(2.4, 2.6), Vector2(0, 0.4), Vector2(0, -3.0)], 1.5, RetkiMaasto.POLKU],
			[[Vector2(-4.4, 1.0), Vector2(-1.8, 1.0), Vector2(0.4, 0.2)], 1.0, RetkiMaasto.POLKU]],
		"laikut": [[Vector2(0, -14), Vector2(2.6, 11.5), RetkiMaasto.SORA]], "tasainen": [Rect2(-30, -30, 60, 27)],
		"vedet": [{"alue": Rect2(-1.75, -26.0, 0.95, 22.4), "y": -0.08, "syv": 0.35, "ranta": 0.4, "mutka": 0.35, "pyoristys": 0.4, "syva": Color(0.05, 0.07, 0.06), "lapi": 0.4, "aallokko": 0.4, "pohja": RetkiMaasto.SORA}],
		"tyhjat": [Rect2(-1.2, -4.4, 2.4, 1.8)],
		"metsa": {"n": 120, "osuudet": Vector3(0.35, 0.55, 0.1), "h": Vector2(7, 13), "pois": [Rect2(-26, -40, 52, 38)]},
		"puut": _reunapuut(), "ruoho": 7.0, "ruoho_h": 0.12, "kivet": 30, "varvut": 2200})
	E.kallio(self, PackedVector2Array([Vector2(-26.0, -5.4), Vector2(-9.0, -3.7), Vector2(-2.3, -3.2), Vector2(-2.0, -12.0), Vector2(-3.0, -27.0)]), 7.0, 11, 9.0)
	E.kallio(self, PackedVector2Array([Vector2(1.6, -27.0), Vector2(1.7, -12.0), Vector2(2.1, -3.2), Vector2(9.0, -3.9), Vector2(26.0, -5.0)]), 8.0, 23, 9.0, Color(0.47, 0.46, 0.45))
	E.kallio(self, PackedVector2Array([Vector2(-6.0, -26.0), Vector2(6.0, -26.6)]), 6.0, 37, 8.0, Color(0.44, 0.44, 0.44))
	E.este(self, Vector3(24.0, 7.0, 4.0), Vector3(-14.0, 3.5, -5.2))
	E.este(self, Vector3(24.0, 8.0, 4.0), Vector3(14.0, 4.0, -5.2))
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 46:  # louhikko seinämien juurella ja rotkon pohjalla
		var z := rng.randf_range(-24.0, -4.4)
		var r := rng.randf_range(0.2, 0.62)
		var x := rng.randf_range(0.2, 1.7) if i % 3 > 0 else rng.randf_range(-2.1, -1.7)
		RetkiMaasto.kivi(self, Vector3(x, -0.1, z), Vector3(r * 1.1, r * 0.8, r), i % 3, i * 1.3, Color(0.46, 0.45, 0.44), 0.7)
	for i in 14:
		var r := rng.randf_range(0.18, 0.45)
		RetkiMaasto.kivi(self, Vector3((1.0 if i % 2 == 0 else -1.0) * rng.randf_range(2.9, 7.6), -0.06, -2.95 + rng.randf_range(-0.2, 0.25)), Vector3(r * 1.2, r * 0.75, r), i % 3, i * 0.9, Color(0.48, 0.47, 0.46), 0.6)
	# Katselutasanne rotkon suulla: lankkukansi ja kaide, josta kiipeämään lähdetään.
	for i in 9:
		S.puu(self, Vector3(2.0, 0.045, 0.15), Vector3(0, 0.2, -3.95 + i * 0.16), Color(0.5, 0.43, 0.34).darkened(0.06 * (i % 3)))
	for sx: float in [-0.9, 0.9]:
		S.puu(self, Vector3(0.1, 0.16, 1.45), Vector3(sx, 0.1, -3.3), Color(0.4, 0.33, 0.25))
		S.puu(self, Vector3(0.08, 1.05, 0.08), Vector3(sx, 0.7, -3.95), Color(0.46, 0.38, 0.29))
	for y: float in [0.7, 1.18]:
		S.puu(self, Vector3(2.0, 0.09, 0.04), Vector3(0, y, -3.9), Color(0.48, 0.4, 0.3))
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "HIIDENPORTTI", bg, fg, 0.34, 72, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0, 3.0, -2.6)  # portti polun yllä, tolpat lepolavan (x ±1,0) sivuilla
	t1.rotation_degrees.x = TILT
	Kyltit.jaloille(t1, 0.0, true, 0.44)
	var info := B.sign_plate(self, "SOTKAMO\nRotkolaakso\njyrkät seinämät", bg, fg, 0.34, 62, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(4.6, 1.5, 1.1)  # polun oikealla puolella: ei pelaajan ja kameran välissä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Retkeilijä (katsoo +Z:aan).
	_guide = Looks.make(self, {"shirt": Color(0.75, 0.3, 0.2), "pants": Color(0.22, 0.25, 0.35),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "saapas", "hair": "Hair_SimpleParted", "hair_color": Color(0.55, 0.4, 0.2), "height": 1.74})
	_guide.position = Vector3(-3.6, 0, -0.2)
	_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guide.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.0, 1.0)
	lamp.light_color = Color(1.0, 0.95, 0.85)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)
