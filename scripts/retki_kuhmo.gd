extends Node3D
## Kuhmon karhukätkö (retket.gd "kuhmo"): taskukohtaus kuten retki_tietokonemuseo.gd. Kävely player_walker.gd:llä.
## Takana puinen kätkö, jonka ikkunasta katsotaan niitylle; edessä penkki ja ikkunan luona [E] aloittaa kuvauksen (karhu_game.gd). Opas kertoo
## karhuista ja kuvaamisesta. Paikka ja aikataulut "sanotaan"-muodossa, tarkistettava; kätkö on tyylitelty.
## Paikallinen -Z = takaseinä ja niitty, +Z = ovi ja kamera. Opas katsoo +Z:aan. Penkki: -Z = penkin etupuoli (kasvot ikkunaan päin); penkki on suora,
## tolpat ja rimat samasta mitasta (ei kallistusta).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Looks := preload("res://scripts/looks.gd")
const Walker := preload("res://scripts/player_walker.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")
const E := preload("res://scripts/retki_esineet.gd")

const Beast := preload("res://scripts/beast.gd")
const NIITTY := [Color(0.33, 0.35, 0.14), Color(0.52, 0.47, 0.23), 0.0]
const LOGC := Color(0.45, 0.32, 0.2)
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
	"opas": [Vector3(-3.6, 0, 1.0), "[E] Juttele oppaan kanssa"],
	"kyltti": [Vector3(5.2, 0, 2.0), "[E] Lue infokyltti"],
	"ikkuna": [Vector3(0.0, 0, -2.2), "[E] Kuvaa karhuja ikkunasta"],
}
var _enter_frame := -1
var _guide: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
const BUBBLE_AT := Vector3(-5.6, 0.4, 2.4)  # oppaan vasemmalla lattialla, ei hahmon päällä
const BUBBLE_FAR := 4.5
const GUIDE_LINES := ["Täällä istutaan hiljaa. Karhu tulee hämärässä, sanotaan, ja lähtee jos kuulee kahinaa.",
	"Etsimeen kannattaa saada karhu keskelle. Pystyssä seisova karhu katsoo suoraan kameraan, se on paras kuva.",
	"Kameran kanssa pitää olla selvin päin. Kuppi kädessä kuva tärähtää, ja karhu huomaa.",
	"Yleensä niitylle tulee yksi tai kaksi karhua illassa. Joskus ei yhtään, sanotaan."]
var _line := 0
var _sway_t := 0.0
var _bears: Array[Node3D] = []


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
	_sway_t += delta
	if _bubble.text != "" and (_bubble_t <= 0.0 or (active and walker.position.distance_to(_guide.position) > BUBBLE_FAR)):
		_bubble.text = ""
		_guide.play("Idle", 0.3)
	for i in _bears.size():  # kaukainen karhu kulkee niityllä
		_bears[i].position.x = -3.0 + sin(_sway_t * 0.12 + i * 2.0) * 9.0
		var v := cos(_sway_t * 0.12 + i * 2.0) * 1.08
		_bears[i].phase = "approach"
		_bears[i]._speed = absf(v)
		_bears[i].rotation.y = lerp_angle(_bears[i].rotation.y, -PI / 2.0 * signf(v), 1.0 - exp(-delta * 2.0))
		_bears[i]._animate(delta)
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
	if best == "ikkuna" and legenda != null and legenda.paras > 0:
		hint = "[E] Kuvaa karhuja ikkunasta (paras kuva %d / 100)" % legenda.paras
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	if best == "ovi":
		exited.emit()
	else:
		acted.emit(best)


# --- Rakennus -------------------------------------------------------------------------------

func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


## Penkki: istuin ja selkänoja, neljä tolppaa. -Z = etupuoli (ikkunaan päin), selkänoja +Z-reunassa.
func _bench(c: Vector3, w: float) -> void:
	var wood := Color(0.5, 0.36, 0.22)
	for i in 3:
		S.puu(self, Vector3(w, 0.045, 0.125), c + Vector3(0, 0.45, -0.135 + i * 0.135), wood.darkened(0.06 * (i % 2)))
	for i in 2:
		S.puu(self, Vector3(w, 0.11, 0.03), c + Vector3(0, 0.66 + i * 0.16, 0.2), wood.darkened(0.08))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var h := 0.43 if sz < 0.0 else 0.9
			S.puu(self, Vector3(0.07, h, 0.06), c + Vector3(sx * (w / 2.0 - 0.1), h / 2.0, sz * 0.165 - 0.002), wood.darkened(0.25))


func _build() -> void:
	# Metsäaukio, pitkospuut kätkölle ja sen takana suoniitty lampineen, jossa karhu kulkee; ympärillä vaaran kuusikko.
	RetkiMaasto.luo(self, HALF, {"siemen": 11, "polut": [[[Vector2(13, 6.6), Vector2(6.4, 4.6), Vector2(2.0, 1.6), Vector2(0, -1.2), Vector2(0, -3)], 1.3, RetkiMaasto.POLKU],
			[[Vector2(-4.0, 0.6), Vector2(-1.0, 0.9), Vector2(1.6, 1.2)], 0.9, RetkiMaasto.POLKU]],
		"laikut": [[Vector2(0, -2.6), Vector2(5.2, 1.5), RetkiMaasto.POLKU], [Vector2(-2, -13.5), Vector2(19, 8.0), NIITTY, true]],
		"vedet": [{"alue": Rect2(0.5, -20.0, 11.0, 4.6), "y": -0.16, "syva": Color(0.05, 0.06, 0.05), "lapi": 0.15, "aalto": 0.2, "aallokko": 0.35}],
		"tasainen": [Rect2(-20, -22, 38, 18)], "tyhjat": [Rect2(-5.2, -3.7, 10.4, 2.4)],
		"metsa": {"n": 170, "osuudet": Vector3(0.38, 0.5, 0.12), "h": Vector2(7, 14), "pois": [Rect2(-19, -21.5, 36, 18)]},
		"ruoho": 9.0, "ruoho_h": 0.13, "kukat": [["horsma", Rect2(-8, -5, 16, 11), 26]], "varvut": 2400, "kivet": 34})
	# Kätkö: hirsinen takaseinä kuvausaukkoineen, sivuseinät, pylväät ja lautakatto, jonka päällä on turvetta.
	E.hirsiseina(self, Vector3(-5.0, 0, -3.4), Vector3(5.0, 0, -3.4), 2.25, [[4.2, 5.8, 0.9, 1.7]], 5)
	for sx: float in [-1.0, 1.0]:
		E.hirsiseina(self, Vector3(sx * 5.0, 0, -3.4), Vector3(sx * 5.0, 0, -1.95), 2.2, [], 31 + int(sx), 0.22, 0.085)
		E.este(self, Vector3(0.3, 2.2, 1.7), Vector3(sx * 5.0, 1.1, -2.6))
		S.puu(self, Vector3(0.1, 1.0, 0.24), Vector3(sx * 0.85, 1.3, -3.4), LOGC.darkened(0.15))  # aukon pielet
		S.osa(self, B.cyl(0.08, 0.09, 2.36, 12), Vector3(sx * 2.4, 1.18, -1.95), K.puu(LOGC, 1))  # katon pylväät
	E.este(self, Vector3(10.0, 2.2, 0.3), Vector3(0, 1.1, -3.4))
	S.puu(self, Vector3(1.9, 0.05, 0.42), Vector3(0, 0.86, -3.32), LOGC.lightened(0.12))  # kameralauta
	var katto := E.juuri(self, "Katto", Vector3(0, 2.36, -2.95))
	katto.rotation_degrees.x = -6.0
	for i in 5:
		S.osa(katto, B.cyl(0.06, 0.06, 2.6, 10), Vector3(-4.6 + i * 2.3, -0.1, 0), K.puu(LOGC, 1), Vector3(90, 0, 0))
	for i in 17:
		S.puu(katto, Vector3(10.7, 0.03, 0.15), Vector3(0, -0.02, -1.28 + i * 0.16), LOGC.darkened(0.1 + 0.05 * (i % 3)))
	var turve := S.osa(katto, S.pehmuste(Vector3(10.5, 0.13, 2.55), 0.06, 0.03), Vector3(0, 0.06, -0.03),
		B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.2, 0.26, 0.1), "color_b": Color(0.36, 0.36, 0.17), "scale": 1.2, "bump": 0.4}))
	turve.name = "Turve"
	S.puu(katto, Vector3(10.7, 0.15, 0.035), Vector3(0, 0.02, 1.34), LOGC.darkened(0.25))
	_bench(Vector3(0, 0, -2.6), 1.8)
	for i in 7:  # pitkospuut polulta kätkölle
		for sx: float in [-0.17, 0.17]:
			S.puu(self, Vector3(0.28, 0.05, 1.1), Vector3(3.4 - i * 0.52 + sx, 0.04, 2.7 - i * 0.62), Color(0.5, 0.46, 0.4).darkened(0.06 * (i % 2)), Vector3(0, 40, 0))
	E.kanto(self, Vector3(-6.2, 0, -1.2), 0.24)
	var bear := Beast.new()
	bear.kind = "karhu"
	bear.position = Vector3(-3, 0, -12.6)
	add_child(bear)
	bear.set_physics_process(false)
	_bears.append(bear)
	# Kyltit (kallistettu kameraa kohti, iso fontti).
	var bg := Color(0.2, 0.14, 0.09)
	var fg := Color(0.98, 0.92, 0.75)
	var edge := Color(0.7, 0.55, 0.35)
	var t1 := B.sign_plate(self, "KARHUKÄTKÖ", bg, fg, 0.34, 72, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true})
	t1.position = Vector3(0, 2.62, -1.56)  # katon otsalaudassa (etupinta z -1,6)
	var info := B.sign_plate(self, "KUHMO\nKarhut kuvattavissa\nhämärässä", bg, fg, 0.34, 62, edge, "funkis", {"laji": Kyltit.PUU, "yksi": true, "otsikko": true})
	info.position = Vector3(5.2, 1.5, 0.9)  # tulopaikan ja kätkön välissä oikealla: ei pelaajan ja kameran välissä
	info.rotation_degrees.x = -35.0
	Kyltit.jaloille(info)
	E.kyltti_este(self, info)
	# Opas (katsoo +Z:aan).
	_guide = Looks.make(self, {"shirt": Color(0.3, 0.38, 0.25), "pants": Color(0.25, 0.22, 0.18),
		"shoes": Color(0.12, 0.1, 0.08), "shoe": "kavelykenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.78})
	_guide.position = Vector3(-3.6, 0, -0.2)
	_guide.rotation.y = B.yaw_to(Vector3(0, 0, 1))
	_guide.play("Idle", 0.0)
	_bubble = B.bubble(self, BUBBLE_AT, Color.WHITE, 0.9)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 3.6, 1.0)
	lamp.light_color = Color(1.0, 0.85, 0.65)
	lamp.light_energy = 1.0
	lamp.omni_range = 12.0
	add_child(lamp)
