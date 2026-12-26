extends Node3D
## Rautatieaseman odotussali sisältä (Vaalan asema; enter() asettaa nimen kylttiin): ruutulattia, ruskea
## paneloitu seinän alaosa ja vaaleanvihreä yläosa, selkä selkää vasten olevat puupenkit, suljettu lippuluukku,
## lähtevien junien taulu, kaakeliuuni, seinäkello, kahviautomaatti, matkatavaralokerot, kolikkopuhelin ja VR:n juliste. Loisteputket, yksi välkkyy.
## Penkeillä ja nurkissa kaksi juoppoa ja kaksi narkkaria, jotka pyytävät viinahörppyä ja kertovat palkaksi
## rahakätkön paikan (main.gd: esinevalikko, kätkön merkki kartalle).
## Kävely player_walker.gd:llä ylhäältä kuvattuna. Paikallinen +Z = kadun puoli (matala etuseinä, kamera),
## -Z = laiturin puoli (ovi laiturille ja ikkunat), -X = lippuluukku, +X = kaakeliuuni.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ketjumerkit := preload("res://scripts/ketjumerkit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")

const HALF := Vector2(7.0, 4.5)
const WALL_H := 3.4
const FLOOR_A := Color(0.78, 0.72, 0.6)
const FLOOR_B := Color(0.5, 0.36, 0.24)
const PANEL := Color(0.42, 0.27, 0.15)
const UPPER := Color(0.72, 0.8, 0.68)

var spot := ""
var spots := {
	"ovi": [Vector3(3.6, 0, 3.7), "[E] Ulos kadulle"],
	"laituri": [Vector3(-1.5, 0, -3.7), "[E] Laiturille"],
	"luukku": [Vector3(-5.8, 0, -0.8), "[E] Lippuluukku"],
	"taulu": [Vector3(2.4, 0, -3.7), "[E] Lähtevät junat"],
	"automaatti": [Vector3(5.5, 0, 2.6), "[E] Kahviautomaatti (1 mk)"],
}
## Asukkaat: nimi, ulkonäkö, paikka, katse, asento ja vihjeen kuvaus.
const PEOPLE := [
	{"name": "Rane", "kind": "juoppo", "at": Vector3(-1.6, 0, 0.42), "face": Vector3(0, 0, 1), "pose": "Sitting_Idle",
		"look": {"shirt": Color(0.35, 0.3, 0.22), "pants": Color(0.2, 0.2, 0.24), "shoes": Color(0.15, 0.12, 0.1), "shoe": "tyokenka", "hair": "Hair_Long",
			"hair_color": Color(0.5, 0.45, 0.4), "beard": true, "height": 1.76, "skin": Color(0.95, 0.72, 0.66), "belly": 0.7, "shine": 0.2}},
	{"name": "Make", "kind": "juoppo", "at": Vector3(5.0, 0, -2.2), "face": Vector3(-1, 0, 0.4), "pose": "Idle",
		"look": {"shirt": Color(0.12, 0.25, 0.45), "pants": Color(0.3, 0.32, 0.36), "shoes": Color(0.9, 0.9, 0.88), "hair": "Hair_Buzzed",
			"iakas": true, "hair_color": Color(0.6, 0.6, 0.58), "height": 1.8, "skin": Color(0.98, 0.7, 0.62), "belly": 0.9, "bulk": 0.2,
			"tracksuit": {"a": Color(0.85, 0.85, 0.85), "b": Color(0.12, 0.25, 0.45)}, "stripes": true, "stripe_color": Color.WHITE}},
	{"name": "Nisse", "kind": "narkkari", "at": Vector3(-6.2, 0, 2.9), "face": Vector3(1, 0, -0.3), "pose": "Crouch_Idle",
		"look": {"shirt": Color(0.18, 0.18, 0.2), "pants": Color(0.25, 0.28, 0.35), "shoes": Color(0.3, 0.3, 0.3), "shoe": "lenkkari", "hair": "Hair_Buzzed",
			"hair_color": Color(0.3, 0.25, 0.2), "height": 1.75, "skin": Color(0.9, 0.86, 0.8), "bulk": -0.8, "shoulders": -0.7, "shine": 0.1}},
	{"name": "Jonna", "kind": "narkkari", "at": Vector3(1.9, 0, 0.42), "face": Vector3(0, 0, 1), "pose": "Sitting_Idle",
		"look": {"model": "female", "shirt": Color(0.45, 0.12, 0.3), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari",
			"hair": "Hair_Long", "hair_color": Color(0.55, 0.45, 0.3), "height": 1.64, "skin": Color(0.92, 0.88, 0.84), "bulk": -0.7}},
]
const BEG := {
	"juoppo": ["Hei kaveri... ois sulla yks hörppy? Kurkku on ku Saharan hiekka.",
		"Anna nyt pikku tilkka, niin mä kerron sulle salaisuuden. Rahasta.",
		"Veli hei. Yks huikka vaan. Mä tiedän paikan, mistä löytyy satanen."],
	"narkkari": ["Psst. Mulla on tietoa. Tieto maksaa yhen huikan.",
		"Mä tiedän missä on kätkö. Ihan oikeesti. Anna hörppy, niin kerron.",
		"Tärisee vähän... Anna jotain juotavaa, niin mä kerron mihin Late piilotti rahat."],
}
const NO_DRINK := ["Ei sulla oo mitään. Tuu takas pullon kanssa.", "Tyhjin käsin? Ei tieto ilmaiseks tuu.",
	"Kalja, kossu, pontikka, mikä vaan käy. Sitten jutellaan."]
const THANKS := ["Kiitti, veli. Sä oot hyvä tyyppi.", "Aah. Nyt lähtee päivä käyntiin.", "Glug glug... Tää jää muistiin."]
const AMBIENT := ["Juna myöhässä taas. Niinku aina.", "Ennen tässä oli lipunmyynti ja kioski. Nyt on vaan me.",
	"Konnari heitti mut ulos viime viikolla. Ilman lippua kuulemma.", "Onks kellään tulta?",
	"Tää uuni lämmitti kunnolla vielä kasarilla.", "Älä istu siihen, siinä nukkuu Rane."]

signal exited(where: String)
signal acted(kind: String)

var active := false
var busy := false
var walker: CharacterBody3D
var hint := ""
var town := "Vaala"
var _enter_frame := -1
var _people: Array[Node3D] = []
var _bubbles := {}
var _sign: Label3D
var _board: Label3D
var _board_px := 0.01  # taulun tekstin peruskoko, set_board sovittaa siitä taulun leveyteen
var _flicker: OmniLight3D
var _tubes: Array[MeshInstance3D] = []  # välkkyvän valaisimen putket
var _ikkunat: Array[Node3D] = []  # taivas ikkunoissa kellon mukaan
var _chat_t := 5.0
var _twitch_t := 2.0
var _t := 0.0


## Rakennetaan vasta ensimmäisellä käynnillä (ensure_built): huone, kalusteet ja väki veivät käynnistyksestä 0,3 s.
var built := false


func ensure_built() -> void:
	if built:
		return
	built = true
	_build_room()
	_build_furniture()
	S.yhdista(self)
	_build_people()
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


## from: "ovi" (kadulta) tai "laituri" (laiturilta sisään).
func enter(town_name: String, from := "ovi") -> void:
	ensure_built()
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	town = town_name
	_sign.text = town.to_upper()
	for who in _bubbles:  # edellisen käynnin (toisen aseman) puheet pois
		_bubbles[who].text = ""
		who.play(who.get_meta("pose"), 0.0)
	active = true
	busy = false
	_enter_frame = Engine.get_process_frames()
	var at: Vector3 = spots[from][0]
	walker.position = at + (Vector3(0, 0, -1.0) if from == "ovi" else Vector3(0, 0, 1.0))
	walker.rotation.y = B.yaw_to(Vector3(0, 0, -1) if from == "ovi" else Vector3(0, 0, 1))
	walker.activate()
	say(_people[1], "No terve! Tervetuloa %s asemalle. Palvelu pelaa." % "Vaalan")


func leave() -> void:
	active = false
	if walker != null:
		walker.controls_enabled = false


func set_board(text: String) -> void:
	if _board != null and _board.text != text:  # main.gd kutsuu joka ruudulla
		_board.text = text
		_board.pixel_size = _board_px
		S.sovita(_board, 1.84)  # taulun sisäleveys 1,96 m: pitkä juna-rivi pienenee mahtumaan


func person(i: int) -> Node3D:
	return _people[i]


func say(who: Node3D, text: String, t := 3.6) -> void:
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)
	var pose: String = who.get_meta("pose")
	if pose == "Sitting_Idle":
		who.play("Sitting_Talking", 0.3)
	elif pose == "Idle":
		who.play("Idle_Talking", 0.3)


func beg(i: int) -> void:
	say(_people[i], BEG[PEOPLE[i].kind].pick_random(), 4.5)


func no_drink(i: int) -> void:
	say(_people[i], NO_DRINK.pick_random())


## Juoma annettu: where = kätkön paikka (ensimmäisellä kerralla), muuten pelkkä kiitos.
func thank(i: int, where: String) -> void:
	if where != "":
		say(_people[i], "Glug glug... Aah. Okei, kuuntele: %s. Siellä on satanen. Ota ennen ku muut löytää." % where, 7.0)
	else:
		say(_people[i], THANKS.pick_random())


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func _process(delta: float) -> void:
	if not built:
		return
	_t += delta
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
			who.play(who.get_meta("pose"), 0.3)
	# Loisteputki välkkyy satunnaisesti.
	var on := fmod(_t, 4.3) > 0.25 or sin(_t * 60.0) > 0.0
	_flicker.light_energy = 0.55 if on else 0.05
	for t in _tubes:
		t.visible = on
	# Narkkari Nisse nytkähtelee kyykyssä.
	_twitch_t -= delta
	if _twitch_t <= 0.0:
		_twitch_t = randf_range(1.5, 4.0)
		var n: Node3D = _people[2]
		n.rotation.y = B.yaw_to(PEOPLE[2].face) + randf_range(-0.5, 0.5)
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(9.0, 16.0)
		say(_people.pick_random(), AMBIENT.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	for i in _people.size():
		var q: Vector3 = PEOPLE[i].at
		var d := Vector2(p.x - q.x, p.z - q.z).length()
		if d < minf(bd, 1.6):
			bd = d
			best = "hlo%d" % i
	spot = best
	hint = ""
	if best == "":
		return
	if best.begins_with("hlo"):
		var i := int(best.substr(3))
		hint = "[E] %s (%s) pyytää viinahörppyä" % [PEOPLE[i].name, PEOPLE[i].kind]
	else:
		hint = spots[best][1]
	if not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	match best:
		"ovi", "laituri":
			exited.emit(best)
		"luukku":
			say(_people[0], "Ei siellä oo ketään ollu vuosiin. Liput ostetaan junasta konnarilta.")
		"taulu":
			acted.emit("taulu")
		_:
			acted.emit(best)


# --- Rakennus (pinnat ja kalusteet: sisustus.gd) --------------------------------------------------------------------

func _build_room() -> void:
	# Yläosa vaaleanvihreä kulunut maali, alaosa lakattu puupaneeli; lattiassa kaksivärinen laatta.
	var seinat := K.tapetti(UPPER, UPPER, UPPER, 3, 0.3, 0.45, 1.2, PANEL)
	seinat.set_shader_parameter("paneeli_laji", 1)
	var dx: float = spots.laituri[0].x
	var ux := func(x: float, w: float, y0: float, y1: float) -> Array:
		return [x + HALF.x - w / 2.0, x + HALF.x + w / 2.0, y0, y1]
	S.huone(self, HALF, WALL_H, K.lattia(4, FLOOR_A, FLOOR_B, 0.3), seinat,
		{"taka": [ux.call(-5.0, 1.3, 1.25, 2.85), ux.call(dx, 1.7, 0.0, 2.55), ux.call(0.45, 1.3, 1.25, 2.85), ux.call(4.45, 1.3, 1.25, 2.85)],
		"etu": [[2.6 + HALF.x, 4.6 + HALF.x]]}, PANEL.darkened(0.25), S.ETU_H, 0.13)
	# Tuolilista paneelin yläreunassa kolmella täyskorkealla seinällä.
	var lista := PANEL.darkened(0.2)
	S.lista(self, Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y), 1.17, 0.06, 0.035, lista, [ux.call(-5.0, 1.5, 0, 0), ux.call(dx, 1.95, 0, 0),
		ux.call(0.45, 1.5, 0, 0), ux.call(4.45, 1.5, 0, 0)])
	S.lista(self, Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y), 1.17, 0.06, 0.035, lista)
	S.lista(self, Vector2(-HALF.x, HALF.y), Vector2(-HALF.x, -HALF.y), 1.17, 0.06, 0.035, lista)
	# Laiturin puoli: pariovi ja ikkunat, joiden alla valurautapatterit.
	var pari := S.pariovi(1.7, 2.55, Color(0.46, 0.25, 0.12))
	_ikkunat.append(pari)
	S.aseta(self, pari, Vector3(dx, 0, -HALF.y))
	var ky := B.sign_plate(self, "LAITURILLE  →", Color(0.1, 0.22, 0.5), Color.WHITE, 0.22, 34, Color(0.92, 0.92, 0.9), "virallinen", {"laji": Kyltit.EMALI})
	ky.position = Vector3(dx, 2.98, -HALF.y + 0.03)
	S.aseta(self, S.kuramatto(Vector2(1.6, 0.9)), Vector3(dx, 0, -HALF.y + 0.6))
	for wx: float in [-5.0, 0.45, 4.45]:
		var ik := S.ikkuna(1.3, 1.6, 2, 3, Color(0.93, 0.91, 0.84), {"lauta_c": PANEL})
		_ikkunat.append(ik)
		S.aseta(self, ik, Vector3(wx, 1.25, -HALF.y))
		if wx < 4.0:
			S.aseta(self, K.patteri(1.1, true), Vector3(wx, 0, -HALF.y))
	# Katuovi matalassa etuseinässä.
	S.aseta(self, S.etuovi(2.0, PANEL.darkened(0.15)), Vector3(spots.ovi[0].x, 0, HALF.y), Vector3(0, 0, -1))
	# Aseman nimikilpi (enter() vaihtaa tekstin) ja kello.
	S.laatikko(self, Vector3(1.86, 0.44, 0.03), Vector3(-5.0, 3.1, -HALF.y + 0.016), K.emali(Color(0.1, 0.18, 0.4)))
	S.laatikko(self, Vector3(1.78, 0.36, 0.034), Vector3(-5.0, 3.1, -HALF.y + 0.017), K.emali(Color(0.96, 0.96, 0.92)))
	_sign = S.teksti(self, "VAALA", Vector3(-5.0, 3.1, -HALF.y + 0.036), 26, Color(0.1, 0.18, 0.4))
	S.aseta(self, S.kello(0.3, S.kello_min(self)), Vector3(-3.35, 2.75, -HALF.y))
	# Loisteputket seinien yläosassa (roikkuvina ne näkyivät yläkamerasta tyhjän päällä), oikeanpuoleinen välkkyy.
	for i in 3:
		var pos: Vector3 = [Vector3(-HALF.x, 3.12, 1.4), Vector3(2.4, 3.16, -HALF.y), Vector3(HALF.x, 3.12, 1.4)][i]
		var etu: Vector3 = [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][i]
		var tube := S.aseta(self, S.loisteputki(1.4, Color(0.93, 0.97, 1.0)), pos, etu)
		var light := S.valo(self, Vector3(-4.5 + i * 4.5, WALL_H - 0.4, 0.5), Color(0.85, 0.95, 1.0), 0.55, 7.0)
		if i == 2:
			_flicker = light
			_tubes.assign(tube.get_meta("putket"))
			tube.set_meta("liikkuu", true)


func _build_furniture() -> void:
	# Selkä selkää vasten olevat rimapenkit keskellä: istuin 0,48 (asukkaiden istumakorkeus _build_people).
	for bx: float in [-1.6, 1.6]:
		for side: float in [-1.0, 1.0]:
			S.aseta(self, S.rimapenkki(2.6, Color(0.52, 0.31, 0.16)), Vector3(bx, 0, side * 0.35), Vector3(0, 0, side))
		S.este(self, Vector3(2.6, 1.0, 1.2), Vector3(bx, 0.5, 0))
	S.aseta(self, S.rimapenkki(1.9, Color(0.52, 0.31, 0.16)), Vector3(4.45, 0, -HALF.y + 0.42))
	S.este(self, Vector3(1.9, 0.9, 0.6), Vector3(4.45, 0.45, -HALF.y + 0.36))
	S.aseta(self, _lippuluukku(), Vector3(-HALF.x, 0, -0.8), Vector3(1, 0, 0))
	# Lähtevien junien taulu takaseinällä: metallikehys, tumma taulu ja sarakeviivat.
	var bx2: float = spots.taulu[0].x
	S.laatikko(self, Vector3(2.06, 1.16, 0.06), Vector3(bx2, 2.2, -HALF.y + 0.03), K.rosteri(Color(0.55, 0.56, 0.58)))
	S.laatikko(self, Vector3(1.96, 1.06, 0.004), Vector3(bx2, 2.2, -HALF.y + 0.062), K.hehku(Color(0.03, 0.05, 0.16), 0.5))
	for i in 6:
		S.laatikko(self, Vector3(1.9, 0.004, 0.002), Vector3(bx2, 2.55 - i * 0.155, -HALF.y + 0.065), B.mat(Color(0.16, 0.2, 0.36)))
	_board = S.teksti(self, "LÄHTEVÄT JUNAT", Vector3(bx2, 2.2, -HALF.y + 0.068), 31, Color(1.0, 0.85, 0.2), "naytto")
	_board_px = _board.pixel_size
	S.aseta(self, S.aikataulu("AIKATAULU", Vector2(0.62, 0.86), Color(0.05, 0.42, 0.26), 4), Vector3(-3.35, 1.78, -HALF.y))
	# Kaakeliuuni takanurkassa viistosti huoneeseen päin.
	S.aseta(self, S.kaakeliuuni(0, 2.85, Color(0.74, 0.85, 0.76)), Vector3(HALF.x - 0.58, 0, -HALF.y + 0.58), Vector3(-1, 0, 1))
	S.este(self, Vector3(1.0, 2.8, 1.0), Vector3(HALF.x - 0.55, 1.4, -HALF.y + 0.55))
	# Oikea seinä: lokerot, juliste, puhelin, roskis ja kahviautomaatti.
	S.aseta(self, S.lokerot(3, 3), Vector3(HALF.x, 0, -1.75), Vector3(-1, 0, 0))
	var juliste := S.tietojuliste("JUNALLA KOTIIN", 2, Color(0.02, 0.42, 0.24), Color(0.75, 0.12, 0.1), Vector2(0.7, 1.0), {"kehys": Color(0.75, 0.75, 0.73)})
	S.aseta(self, juliste, Vector3(HALF.x, 2.1, -0.4), Vector3(-1, 0, 0))
	Ketjumerkit.merkki(juliste, "vr", 0.075, {"vari": Color(0.97, 0.97, 0.95)}).position = Vector3(0, -0.41, 0.006)
	S.aseta(self, S.kolikkopuhelin(), Vector3(HALF.x, 1.35, 0.72), Vector3(-1, 0, 0))
	S.aseta(self, S.roskakori(2, Color(0.24, 0.36, 0.3)), Vector3(HALF.x - 0.32, 0, 1.6))
	S.este(self, Vector3(0.4, 0.7, 0.4), Vector3(HALF.x - 0.32, 0.35, 1.6))
	S.aseta(self, S.kahviautomaatti(), Vector3(HALF.x, 0, 2.6), Vector3(-1, 0, 0))
	S.aseta(self, S.sahko(0), Vector3(HALF.x, 0.3, 3.2), Vector3(-1, 0, 0))
	# Vasen seinä: ilmoitustaulu, tupakointikielto, esitteet, sammutin ja seinään töherretty nimi.
	S.aseta(self, S.ilmoitustaulu(Vector2(1.1, 0.8), 6), Vector3(-HALF.x, 1.95, -3.35), Vector3(1, 0, 0))
	S.aseta(self, S.tietojuliste("", 5, Color(0.96, 0.96, 0.93), Color.BLACK, Vector2(0.34, 0.34)), Vector3(-HALF.x, 2.35, 1.0), Vector3(1, 0, 0))
	S.aseta(self, S.esiteteline(2, 4, 8), Vector3(-HALF.x, 1.62, 1.0), Vector3(1, 0, 0))
	S.aseta(self, S.sammutin(), Vector3(-HALF.x, 0.35, 3.95), Vector3(1, 0, 0))
	var tag := S.teksti(self, "LATE ♥ JONNA", Vector3(-HALF.x + 0.004, 1.62, 2.6), 26, Color(0.75, 0.16, 0.55, 0.85), "tussi")
	tag.rotation = Vector3(0, PI / 2.0, 0.07)
	# Juoppojen pullot ja kassi lattialla, sanomalehti penkillä ja tumppeja.
	for q: Array in [["viini:viini", Juomat.pysty(Vector3(-1.2, 0, 1.05), 2.7), 0.3], ["viina:kossu", Juomat.pysty(Vector3(-0.9, 0, 1.15), 3.4), 0.15],
			["viina:kossu", Juomat.maassa("viina", Vector3(4.6, 0, -1.8), 0.8, 1.7), 0.0]]:
		var pullo := Juomat.tee(q[0], {"auki": true, "taso": q[2]})
		pullo.transform = q[1]
		add_child(pullo)
	S.aseta(self, S.muovikassi(Vector3(0.36, 0.34, 0.2)), Vector3(-2.4, 0, 1.05), Vector3(0.3, 0, 1))
	S.aseta(self, S.lehtipino(2, 9), Vector3(2.55, 0.482, 0.38), Vector3(0.4, 0, 1))
	S.aseta(self, S.lehtipino(3, 4), Vector3(5.1, 0.482, -HALF.y + 0.46), Vector3(-0.2, 0, 1))
	var e := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 9:
		var p := Vector3(rng.randf_range(-3.2, 3.4), 0.005, rng.randf_range(0.8, 1.7))
		e.lierio(0.004, 0.004, 0.028, p, Color(0.95, 0.93, 0.88) if i % 3 > 0 else Color(0.85, 0.55, 0.25), Vector3(90, rng.randf() * 180.0, 0), 6)
	e.valmis(self, "Tumpit")


## Suljettu lippuluukku seinää vasten (takapinta z = 0, etu +Z): paneloitu tiski, lasiruudut puukehyksessä, puhereikä ja rahakuppi,
## lasin takana laskettu kangasverho, päällä otsikkokyltti.
func _lippuluukku() -> Node3D:
	var n := Node3D.new()
	n.name = "Lippuluukku"
	var c := PANEL.darkened(0.05)
	S.aseta(n, S.tiski(2.4, 0.7, 1.05, c, Color(0.36, 0.21, 0.11), 1), Vector3(0, 0, 0.37))
	for x: float in [-1.17, -0.4, 0.4, 1.17]:
		S.puu(n, Vector3(0.07, 1.2, 0.09), Vector3(x, 1.65, 0.55), c, Vector3.ZERO, 0.35)
	S.puu(n, Vector3(2.44, 0.1, 0.11), Vector3(0, 2.28, 0.55), c, Vector3.ZERO, 0.35)
	S.puu(n, Vector3(2.44, 0.07, 0.11), Vector3(0, 1.085, 0.55), c, Vector3.ZERO, 0.35)
	S.puu(n, Vector3(2.52, 0.04, 0.6), Vector3(0, 2.35, 0.3), c, Vector3.ZERO, 0.35)
	for sx: float in [-1.0, 1.0]:  # kopin päädyt seinään
		S.puu(n, Vector3(0.04, 1.28, 0.52), Vector3(sx * 1.18, 1.7, 0.26), c, Vector3.ZERO, 0.35)
	for x: float in [-0.785, 0.0, 0.785]:
		S.laatikko(n, Vector3(0.71, 1.12, 0.006), Vector3(x, 1.67, 0.55), K.lasi(Color(0.75, 0.85, 0.88), 0.22))
		S.laatikko(n, Vector3(0.72, 1.1, 0.012), Vector3(x, 1.68, 0.47), K.kangas(Color(0.66, 0.58, 0.4), 1, Color(0.5, 0.42, 0.28), Color(0.72, 0.65, 0.48), 0.04))
		S.osa(n, B.cyl(0.012, 0.012, 0.72, 8), Vector3(x, 1.13, 0.48), K.puu(Color(0.7, 0.55, 0.35), 0), Vector3(0, 0, 90))
	S.osa(n, B.cyl(0.09, 0.09, 0.012, 26), Vector3(0, 1.62, 0.555), K.rosteri(Color(0.75, 0.6, 0.3)), Vector3(90, 0, 0))
	for i in 9:
		var p := Vector3((i % 3 - 1) * 0.035, 1.62 + (floorf(i / 3.0) - 1.0) * 0.035, 0.562)
		S.osa(n, B.cyl(0.009, 0.009, 0.002, 8), p, B.mat(Color(0.05, 0.05, 0.05)), Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.11, 0.09, 0.008, 24), Vector3(0, 1.055, 0.68), K.rosteri(Color(0.75, 0.6, 0.3)))
	var ots := B.sign_plate(n, "LIPUNMYYNTI", Color(0.1, 0.22, 0.5), Color.WHITE, 0.22, 34, Color(0.92, 0.92, 0.9), "virallinen", {"laji": Kyltit.EMALI})
	ots.position = Vector3(0, 2.52, 0.55)
	var sul := B.sign_plate(n, "SULJETTU", Color(0.96, 0.95, 0.9), Color(0.75, 0.08, 0.08), 0.13, 20, Color(0.75, 0.08, 0.08), "virallinen", {"ruuvit": 0.0, "kuluma": 0.1})
	sul.position = Vector3(-0.785, 1.72, 0.575)
	var lp := B.sign_plate(n, "Liput junasta\nkonduktööriltä", Color(0.96, 0.95, 0.9), Color(0.12, 0.12, 0.14), 0.09,
			14, Color(0.5, 0.5, 0.48), "tussi", {"laji": Kyltit.PAPERI, "ruuvit": 0.0})
	lp.position = Vector3(0.785, 1.72, 0.575)
	return n


func _build_people() -> void:
	for i in PEOPLE.size():
		var pd: Dictionary = PEOPLE[i]
		var c := Looks.make(self, pd.look)
		var lift := 0.02 if pd.pose == "Sitting_Idle" else 0.0
		c.position = pd.at + Vector3(0, lift, 0)
		c.rotation.y = B.yaw_to(pd.face)
		c.set_meta("pose", pd.pose)
		c.play(pd.pose, 0.0)
		if pd.kind == "juoppo":
			Looks.hunch(c, 0.25)
		if pd.pose == "Sitting_Idle":
			# Penkillä (istuimen yläpinta 0,48, lattia 0): lantio istuimelle ja jalat lattialle Pose-apujen avulla. Pelkkä
			# animaatio jätti reidet 4 cm istuimen sisään ja nilkat penkin jalkoihin (asennot c).
			Pose.seat(c, pd.face, Vector3(pd.at.x, 0.48, pd.at.z))
			Pose.feet_to_floor(c, 0.0, pd.face)
		var body := StaticBody3D.new()
		body.position = pd.at
		body.add_child(B.capsule_shape(0.3, 1.4))
		add_child(body)
		_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
		_people.append(c)
