extends Node3D
## Pitkä Taneli (pubi 1968–2019, Osuuskauppa Maakunta; nimi Paltamossa syntyneen jättiläisen Daniel Cajanuksen mukaan),
## Kauppakatu 21:n korttelin liiketalo Linnankadun puolella Raatihuoneentorin laidalla (ulkoa kajaani.gd _build_pitka_taneli).
## Pelin Kajaanin baari: Linnankadulta kävellen tai taksilla Vaalasta (main.gd _enter_taneli). Erillinen tasku kuten Siitari.
##
## Sisustus lähteiden mukaan (sisäkuvia 90-luvulta ei löytynyt; lähimmät ovat Ylen kuvat tammikuun 2015 remontista,
## jolloin pubi oli "vuosikymmenet liki alkuperäisessä kuosissaan" ja valaistus vuodelta 1968):
## - Yle 15.1.2015 "Hiljaisin baarikuukausi passaa ravintolan remontointiin" (yle.fi/a/3-7029829, kuvat 13-3-7030038..40):
##   seinät ruskeaksi petsattua sahapintaista pystylautaa, katto tummaa paneelia, järeät neliskanttiset puupylväät,
##   kulunut harmaanruskea lankkulattia, seinillä pienet lyijypuitteiset vinoruutuikkunat (sisäikkunat viereiseen tilaan),
##   seinän kiertävä kiinteä penkki tummine selkänojalistoineen, kadun puolella isot ikkunat (alaosa huurrettu, yllä
##   vaaleat laskosverhot), liitutaulu pylväässä. Lasikaapissa oli n. 2,5 m Daniel Cajanuksen näköisnukke, joka siirrettiin
##   2015 Valjukseen, eli 90-luvulla se oli Tanelissa. Paikka oli "livemusiikin ja karaoken tyyssija"; aamuisin
##   vakiokahvittelijat lukivat lehtiä, ja avajaisissa 1968 esiintynyt Simo Salminen söi keikan jälkeen nakkeja kanta-
##   asiakkaan kanssa, joka kävi Tanelissa vielä 2015 päivittäin (pelin Kapteeni on tämä vakioasiakas).
## - Yle 2019 "Pitkä Taneli sulkee ovensa syyskuussa" (yle.fi/a/3-10969646, kuva 13-3-10969880): lasiseinä,
##   kultainen antiikvakirjoitus "Pitkä Taneli · Jo vuodesta 1968", "Elävää musiikkia & Karaokea".
## Arvioita (V-163): pohjapiirros ja huoneiden koko, tiskin paikka, takasali karaokelle (pubi oli yksi tila tai useampi,
## ei selvinnyt), karhunpää seinällä (karhuaihe ulkokyltistä), värit tarkemmin, valaisimet ja kalusteiden muodot.
##
## Ikkunapöydässä Kapteeni (vanha hinaajan kapteeni Oulujärveltä, Tanelin vakioasiakas ja Hanhikivi-vihje),
## paperitehtaan porukka yövuoron jälkeen (Tero haastaa kädenvääntöön, Kajaani Oy / UPM-Kymmene -viiri), illan pubivisa ja
## takasalissa karaoke. Puhe on kainuulaista murretta (mää, sää).
## Kävely player_walker.gd:llä ylhäältä kuvattuna; toiminnot acted-signaalilla (tiski, kädenvääntö, visa,
## karaoke main.gd:ssä), ulko-ovelta exited (kadulle tai taksiin).
## Paikallinen -Z = takaseinä (tiski), +Z = Linnankadun ikkunat (kamera). Takasali on taskussa sivussa (TAKASALI).

const B := preload("res://scripts/build.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Lakit := preload("res://scripts/lakit.gd")

const HALF := Vector2(9.0, 5.5)
const WALL_H := 3.0
const TAKASALI := Vector3(30.0, 0, 0)  # takasalin keskikohta taskussa
const TAKASALI_HALF := Vector2(7.0, 4.5)
const STAGE := Rect2(-7.0, 0.6, 3.4, 3.9)  # karaokelava takasalissa (TAKASALI-suhteellinen)
## Seinien sävyt Ylen 2015 kuvista: ruskea petsattu pystylauta, tummempi saumarako, lähes musta katto- ja listapuu.
const PANEL := Color(0.36, 0.22, 0.12)
const PANEL_SEAM := Color(0.2, 0.12, 0.07)
const DARK_WOOD := Color(0.12, 0.08, 0.05)
const GOLD := Color(0.93, 0.72, 0.3)
## Toimintopisteet: id -> [paikka, vihje].
var spot := ""  # lähin toimintopiste (main.gd näyttää puhuttaville puhevihjeen)
var spots := {
	"ovi": [Vector3(-8.2, 0, 4.2), "[E] Ulos Linnankadulle: taksi mökille"],
	"tiski": [Vector3(0.2, 0, -3.0), "[E] Tilaa tiskiltä"],
	"tero": [Vector3(4.2, 0, 1.6), "[E] Haasta Tero kädenvääntöön (häviäjä tarjoaa)"],
	"ruukki": [Vector3(6.4, 0, 0.0), "[E] Juttele paperitehtaan porukan kanssa"],
	"kapteeni": [Vector3(-6.0, 0, 1.4), "[E] Juttele Kapteenin kanssa"],
	"visa": [Vector3(-1.6, 0, 2.6), "[E] Osallistu illan pubivisaan"],
	"lasikaappi": [Vector3(-6.6, 0, -3.4), "[E] Katso lasikaappia: Pitkä Taneli"],
	"takasaliin": [Vector3(7.8, 0, 4.0), "[E] Takasaliin (karaoke)"],
	"saliin": [TAKASALI + Vector3(6.0, 0, 3.4), "[E] Takaisin saliin"],
	"karaoke": [TAKASALI + Vector3(-2.9, 0, 2.2), "[E] Laula karaokea (2 mk)"],
	"takasali_tiski": [TAKASALI + Vector3(1.5, 0, -2.9), "[E] Tilaa takasalin tiskiltä"],
	"takasali_porukka": [TAKASALI + Vector3(2.4, 0, 1.0), "[E] Juttele karaokeporukan kanssa"],
}
const BARTENDER_LINES := ["Mitäs laitetaan? Hanasta tullee kaikki mitä tarviit.",
	"Illalla on visa. Tuu laskemaan pisteitä!", "Kapteeni istuu tuossa ikkunan alla joka päivä aamukahvista asti. Se on sen paikka.",
	"Takasalissa lauletaan, täällä vaan puhutaan. Ja juuaan.", "Kesällä terassi on täynnä, koko Linnankatu kattoo.",
	"Paperitehtaan porukka tullee aina vuoronvaihdon jälkeen.", "Kippis vaan, mutta lasit takasin tiskille, ei pöydille unohtumaan.",
	"Taneli kattoo kaapista, ettei kukaan riehu. Kaks metriä ja risat, ei sen kanssa kannata alkaa.",
	"Aamulla täällä luetaan lehtiä ja juuaan kaffet. Illalla on sitten toinen meininki."]
const RUUKKI_LINES := ["Yövuoro takana, nyt mennää!", "Paperikoneella oli taas kuuma. Ei siellä tarvii saunaa.",
	"Kolmivuorossa ei tiiä mikä päivä on. Kalenterista katotaan.", "Kippis! Seuraavan vuoron puolesta.",
	"Tehtaan piippu savuaa, Kajaanissa kaikki hyvin.", "Tero vääntää kättä joka perjantai. Ei sitä kukaan oo voittanu... melkein.",
	"Ko tehtaalta pääsee, niin Taneliin. Ko Tanelista pääsee, niin tehtaalle.", "Vaalasta vai? No, istu vaan, naapuri."]
## Paperitehtaan omistaja (#53): Kajaani Oy liitettiin 1989 Yhtyneisiin Paperitehtaisiin, ja YP ja Kymmene yhdistyivät
## UPM-Kymmeneksi 1.5.1996. Pelissä ei ole vuotta, joten main.gd vaihtaa nimen pelipäivän mukaan (set_upm).
const RUUKKI_KAJAANI := ["Kajaani Oy:n paperia menee joka maailmankolkkaan. Sanomalehtiä ja kaikkia.",
	"Kuulemma YP ja Kymmene yhistyy. Mitähän meistä sitten tullee?", "Konttorilla puhutaan fuusiosta. Me vaan ajetaan konetta.",
	"Jos ne yhistää firmat, niin kyllä ne sitten jostain säästää. Ja arvaa mistä.",
	"Isä oli Kajaani Oy:llä neljäkymmentä vuotta. Mää aion kanssa."]
const RUUKKI_UPM := ["Nyt me ollaan UPM-Kymmeneä. Kuka sen nimen keksi?",
	"Portilla vaihettiin kyltti. Kajaani Oy lähti ja Kymmene tuli. Sama kone, sama melu.",
	"Uuet haalarit luvattiin, uudella logolla. Vanhoissa lukee vielä Kajaani Oy.",
	"Fuusion jälkeen aina mietitään, ketä vähennetään. Mää ajan vaan konetta ja oon hiljaa.",
	"Helsingissä päätetään, Kajaanissa tehään. Niin se on aina menny."]
## Kapteeni: Tanelin vakioasiakas, joka on käynyt avajaisista 1968 asti (Yle 2015: avajaisissa esiintynyt Simo Salminen
## söi nakkeja kanta-asiakkaan kanssa). Ajoi Kajaani Oy:n puutavarahinaajaa Oulujärvellä; nimi lakista ja ammatista.
const KAPTEENI_LINES := ["Mää ajoin tehtaan hinaajaa Oulujärvellä kolkytä kesää. Tukkilautta perässä ko pitkä pitäjä.",
	"Ko tää paikka avattiin -68, Simo Salminen esiinty ja söi keikan jälkeen mun kanssa nakit. Totta joka sana.",
	"Taneli tuossa kaapissa oli kaks metriä kakskymmentä. Paltamon poika. Ko mää kattoin sitä ensimmäisen kerran, otin kaks tuoppia.",
	"Linnan rauniot seisoo joen saaressa ja kattoo virtaan. Ne tietää, mistä tää kaupunki tullee.",
	"Kippis, poika! Järvellä ei lasketa tunteja, vaan aaltoja.", "Aamulla Kainuun Sanomat ja kaffet, illalla tuoppi. Niin se päivä kulluu.",
	"Kapteenin paikka on tässä ikkunan alla. Mää istun tässä vaikka myrsky tulis."]
const TAKASALI_LINES := ["Tanelin karaoke on Kajaanin paras, sanoo kaikki.", "Laula sinäkin! Täällä ei kukaan laske nuotteja.",
	"Tehtaan Raija laulo eilen kolme kertaa saman biisin.", "Lauantaina täällä soittaa bändi. Elävää musiikkia, niinku ikkunassa lukee.",
	"Kippis laulajalle!"]
const VIEW_DIST := 9.0
const SINGER_LINES := ["♪ Joen valot syttyy yöhön... ♪", "♪ Linnan rauniot vahtii jokea... ♪",
	"♪ Tervavene lipuu, kuski huutaa... ♪", "♪ Kippis, kaverit, Tanelissa... ♪"]
const SCREEN_IDLE := "PITKÄ TANELI\nKaraoke · valitse biisi"

signal exited
signal acted(kind: String)
var active := false
var busy := false
var kapteeni_vihje := false  # main.gd asettaa: Kapteenilla on Hanhikivi-vihje (acted "kapteeni")
var walker: CharacterBody3D
var hint := ""
var _enter_frame := -1

var _bartender: Node3D
var _back_bartender: Node3D
var _tero: Node3D
var _kapteeni: Node3D
var _ruukki: Array[Node3D] = []
var upm := false  # tehtaan nimi UPM-Kymmene (true) vai Kajaani Oy (false); set_upm
var _viiri: Node3D  # yhtiön viiri seinällä paperitehtaan porukan pöydän yllä
var _quizmaster: Node3D
var _takasali: Array[Node3D] = []
var _singer: Node3D
var _bubbles := {}  # hahmo -> Label3D
var _screen: Label3D
var _lights: Array[OmniLight3D] = []
var _sing_t := 10.0
var _singing := 0.0
var hurma := 0.0  # karaoken hurmos 0..1 (laulu_game.gd): lavavalot
var _chat_t := 5.0
var _t := 0.0
func _ready() -> void:
	_build_sali()
	_build_takasali()
	_build_people()
	walker = Walker.new()
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0),  # sali ja takasali (ovi siirtää suoraan)
		Rect2(Vector2(TAKASALI.x, TAKASALI.z) - TAKASALI_HALF, TAKASALI_HALF * 2.0)]
	add_child(walker)


func enter() -> void:
	active = true
	_enter_frame = Engine.get_process_frames()
	walker.position = spots.ovi[0] + Vector3(1.2, 0, -0.6)
	walker.rotation.y = B.yaw_to(Vector3(1, 0, -0.5))
	walker.activate()
	say(_bartender, "No terve! Taneliin tervetuloa. Mitäs laitetaan?")


func leave() -> void:
	active = false
	walker.controls_enabled = false


func in_takasali() -> bool:
	return walker.position.x > TAKASALI.x - TAKASALI_HALF.x - 1.0


func say_kapteeni(text: String, t := 4.5) -> void:
	say(_kapteeni, text, t)


func say(who: Node3D, text: String, t := 3.4) -> void:
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)
	if who == _singer and _singing > 0.0:
		return
	who.play("Sitting_Talking" if who.has_meta("sitting") else "Idle_Talking", 0.3)


func bartender_say(text: String) -> void:
	say(_back_bartender if in_takasali() else _bartender, text)


## Paperitehtaan porukan repliikki: yleiset ja tehtaan nimen mukaiset (puolet kummastakin).
func ruukki_line() -> String:
	if randf() < 0.5:
		return RUUKKI_LINES.pick_random()
	return (RUUKKI_UPM if upm else RUUKKI_KAJAANI).pick_random()


## Tehtaan nimi viiriin: Kajaani Oy (tummansininen) tai UPM-Kymmene (vihreä). Värit ovat arvioita (V-124).
func set_upm(on: bool) -> void:
	if on == upm and _viiri != null:
		return
	upm = on
	if _viiri != null:
		_viiri.queue_free()
	var bg := Color(0.1, 0.4, 0.22) if upm else Color(0.08, 0.16, 0.42)
	var nimi := "UPM-KYMMENE\nKajaanin paperitehdas" if upm else "KAJAANI OY\nKajaanin paperitehdas"
	_viiri = B.sign_plate(self, nimi, bg, Color(0.97, 0.97, 0.93), 0.24, 30, Color(0.92, 0.9, 0.82), "Helvetica Neue")
	_viiri.position = Vector3(HALF.x - 0.1, 1.95, 0.7)
	_viiri.rotation.y = -PI / 2.0  # etupuoli -X: huoneeseen päin


func tero_say(text: String) -> void:
	say(_tero, text)


func _process(delta: float) -> void:
	_t += delta
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
			if not (who == _singer and _singing > 0.0):
				who.play("Sitting_Idle" if who.has_meta("sitting") else "Idle", 0.3)
	for i in _lights.size():
		_lights[i].light_energy = 0.8 + 0.6 * maxf(sin(_t * 2.6 + i * 2.1), 0.0) + 2.0 * hurma * maxf(sin(_t * 8.5 + i * 2.1), 0.0)
	# Takasalin vakiolaulaja käy lavalla, kun pelaaja ei laula.
	if not busy:
		_sing_t -= delta
		if _singing > 0.0:
			_singing -= delta
			if _singing <= 0.0:
				_laulaja_istumaan()
		elif _sing_t <= 0.0:
			_sing_t = randf_range(22.0, 35.0)
			_singing = 9.0
			_singer.remove_meta("sitting")
			_singer.clear_ik()
			_singer.position = TAKASALI + Vector3(-5.4, 0.3, 2.6)
			_singer.rotation.y = B.yaw_to(Vector3(1, 0, 0.3))
			_singer.play("Idle_Talking", 0.3)
			var line: String = SINGER_LINES.pick_random()
			say(_singer, line, 8.5)
			_screen.text = line.replace("♪ ", "").replace(" ♪", "")
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta
	if _chat_t <= 0.0:
		_chat_t = randf_range(9.0, 16.0)
		if in_takasali():
			say(_takasali.pick_random(), TAKASALI_LINES.pick_random())
		else:
			match randi() % 3:
				0:
					say(_ruukki.pick_random(), ruukki_line())
				1:
					say(_kapteeni, KAPTEENI_LINES.pick_random(), 4.5)
				_:
					say(_bartender, BARTENDER_LINES.pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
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
	match best:
		"ovi":
			exited.emit()
		"ruukki":
			say(_ruukki.pick_random(), ruukki_line())
		"kapteeni":
			if kapteeni_vihje:
				acted.emit("kapteeni")
			else:
				say(_kapteeni, KAPTEENI_LINES.pick_random(), 4.5)
		"takasali_porukka":
			say(_takasali.pick_random(), TAKASALI_LINES.pick_random())
		"takasaliin":
			walker.position = spots.saliin[0] + Vector3(-1.0, 0, 0)
			walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
			block_interact()
			Sfx.play("door", -6.0, 1.0)
			say(_back_bartender, "Takasaliin vaan! Mikki on vapaana.")
		"saliin":
			walker.position = spots.takasaliin[0] + Vector3(-1.0, 0, -0.6)
			walker.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
			block_interact()
			Sfx.play("door", -6.0, 1.0)
		"takasali_tiski":
			acted.emit("tiski")
		_:
			acted.emit(best)


## Testi: ulko-ovesta ulos ilman E-painallusta.
func _on_test_exit() -> void:
	exited.emit()


## Valikosta tai minipelistä palatessa sama E-painallus ei saa avata uutta toimintoa.
func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func set_screen(text: String) -> void:
	_screen.text = text


## Luku 7 (#170): Helena illalla visapöydässä (main.gd _taneli_helena, rikos/helena.gd tanelissa()). Tuoli visapöydän
## länsipuolella, katse pöytään (+X); visamestari seisoo pöydän pohjoispuolella, joten Helena ei istu hänen edessään.
## Juttelupiste tuolin lounaispuolella ikkunoiden suunnasta, 1,7 m visapisteestä (lähin piste voittaa, säde 1,4 m).
## Piilossa törmäyskapseli pois (kävelijä ei törmää näkymättömään).
const HELENA_TUOLI := Vector3(-2.4, 0, 1.4)
const HELENA_KATSE := Vector3(1, 0, 0)
const HELENA_SPOT := Vector3(-3.2, 0, 1.9)
var helena: Node3D
var _helena_body: StaticBody3D


func set_helena(on: bool, look: Dictionary) -> void:
	if on and helena == null:
		helena = Looks.make(self, look)
		helena.play("Sitting_Idle", 0.0)
		helena.set_meta("sitting", true)
		helena.set_meta("seat", [HELENA_TUOLI, HELENA_KATSE])
		_sit(helena)
		_helena_body = StaticBody3D.new()
		_helena_body.position = HELENA_TUOLI
		_helena_body.add_child(B.capsule_shape(0.3, 1.4))
		add_child(_helena_body)
		_add_bubble(helena)
	if helena != null and helena.visible != on:
		helena.visible = on
		helena.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		_helena_body.process_mode = helena.process_mode
		_helena_body.collision_layer = 1 if on else 0
		if not on:
			_bubbles[helena].text = ""
	if on and not spots.has("helena"):
		spots["helena"] = [HELENA_SPOT, "[E] Juttele Helenan kanssa"]
	elif not on and spots.has("helena"):
		spots.erase("helena")


## Pelaaja takasalin lavalle mikin taakse (karaoke).
func to_stage() -> void:
	busy = true
	walker.controls_enabled = false
	walker.set_physics_process(false)  # kävelyn fysiikka painaisi laulajan lattian tasoon lavan sisään
	walker.position = TAKASALI + Vector3(-5.4, 0.3, 2.6)
	walker._update_camera()
	walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))
	walker._body.play("Idle", 0.2)
	_laulaja_istumaan()


## Karaokeporukan laulaja heti omalle tuolilleen, ks. siitari_interior.gd _laulaja_istumaan (#384).
func _laulaja_istumaan() -> void:
	if not _singer.has_meta("sitting"):
		if _bubbles.has(_singer):
			(_bubbles[_singer] as Label3D).text = ""
		_singer.play("Sitting_Idle", 0.0)
		_sit(_singer)
		_singer.set_meta("sitting", true)
		_screen.text = SCREEN_IDLE
	_singing = 0.0


## Laulupelin (laulu_game.gd) näyttämö takasalissa, ks. siitari_interior.gd laulu_paikka.
func laulu_paikka() -> Dictionary:
	var c := TAKASALI
	return {"kohta": c + Vector3(-5.52, 0.3, 2.6), "mikki": c + Vector3(-4.9, 0, 2.6), "ruutu": _screen, "huuto": "TAKASALI RAIKUU!",
		"katto": [[Vector3(14.2, 0.1, 9.2), c + Vector3(0, 2.63, 0), 0.0], [Vector3(14.2, 2.1, 0.1), c + Vector3(0, 1.62, 4.55), 0.3]],
		"kuva": [c + Vector3(-3.55, 1.9, 4.2), c + Vector3(-5.6, 1.4, 2.72), 42.0],
		"sali": [c + Vector3(-6.7, 2.25, 3.9), c + Vector3(-0.6, 0.35, 0.4), 58.0]}


## Yleisö mukaan karaoken hurmokseen.
func yleiso_mukana(on: bool) -> void:
	if on:
		say(_takasali[0], "Anna mennä!")
		say(_takasali[1], "Tää on parempi ku radio!")


func from_stage(cheer: bool, quiet := false) -> void:
	busy = false
	hurma = 0.0
	walker.set_physics_process(true)
	walker.position = spots.karaoke[0]
	walker.controls_enabled = active
	_screen.text = SCREEN_IDLE
	if quiet:  # ei laulettu (valikosta pois)
		return
	if cheer:
		for s in _takasali:
			s.play("Sitting_Talking", 0.2)
		say(_takasali[0], "Kippis! Vielä toinen!")
	else:
		say(_takasali[1], "No... ei sitä kaikki voi olla tehtaan Raijoja.")


# --- Rakennus ---------------------------------------------------------------------

func _wall(a: Vector2, b: Vector2, h: float, col: Color, collide_h := WALL_H) -> void:
	B.wall(self, a, b, h, col, collide_h)


func _solid(size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	return B.solid(self, size, pos, col)


func _table(at: Vector3, r := 0.5, col := Color(0.3, 0.18, 0.1)) -> void:
	B.mesh(self, B.cyl(r, r, 0.05, 16), at + Vector3(0, 0.75, 0), col)
	B.mesh(self, B.cyl(0.06, 0.06, 0.75, 8), at + Vector3(0, 0.37, 0), Color(0.15, 0.15, 0.15))
	var body := StaticBody3D.new()
	body.position = at
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r
	cyl.height = 1.0
	cs.shape = cyl
	cs.position.y = 0.5
	body.add_child(cs)
	add_child(body)
	var lasi := Juomalasit.poytaan(roundi(at.x * 3.0 + at.z * 5.0))
	lasi.position = at + Vector3(0.15, 0.775, 0.1)
	add_child(lasi)


func _chair(at: Vector3) -> void:
	B.mesh(self, B.boxm(Vector3(0.45, 0.06, 0.45)), at + Vector3(0, 0.45, 0), Color(0.35, 0.2, 0.12))
	for dx in [-0.18, 0.18]:
		for dz in [-0.18, 0.18]:
			B.mesh(self, B.cyl(0.02, 0.02, 0.45, 6), at + Vector3(dx, 0.22, dz), Color(0.2, 0.2, 0.2))


func _light(at: Vector3, col: Color, energy := 0.8, rng := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = rng
	l.light_energy = energy
	l.light_color = col
	add_child(l)
	return l


## Pystylautaseinän saumat (Yle 2015: sahapintainen ruskea pystylauta): ohuet tummat rimat seinän sisäpintaan.
## a -> b seinän linja (x, z), into = sisäpuolen suunta, h = korkeus.
func _boards(a: Vector2, b: Vector2, into: Vector2, h: float, step := 0.24) -> void:
	var d := b - a
	var n := int(d.length() / step)
	var yaw := rad_to_deg(atan2(d.x, d.y)) + 90.0
	for k in range(1, n):
		var q := a + d * (float(k) / n) + into * 0.11
		B.mesh(self, B.boxm(Vector3(0.025, h, 0.012)), Vector3(q.x, h / 2.0, q.y), PANEL_SEAM, Vector3(0, yaw, 0))


## Lyijypuitteinen vinoruutuikkuna (Yle 2015: pienet sisäikkunat seinällä): tumma karmi, kellertävä lasi ja
## vinoristikko. Keskikohta c, leveys w, korkeus h, normaali n (huoneeseen päin, x/z-akselin suuntainen).
func _lattice(c: Vector3, w: float, h: float, n: Vector3) -> void:
	var win := Node3D.new()
	win.position = c
	win.rotation.y = atan2(n.x, n.z)
	add_child(win)
	B.mesh(win, B.boxm(Vector3(w + 0.16, h + 0.16, 0.06)), Vector3.ZERO, DARK_WOOD)
	var glass := B.mesh(win, B.boxm(Vector3(w, h, 0.02)), Vector3(0, 0, 0.025), Color.WHITE)
	glass.material_override = B.unshaded(Color(0.86, 0.72, 0.42))
	# Vinoristikko: kaksi suuntaa 45°, 0,22 m välein, rajattuna lasin sisään (palat pätkitään reunoihin).
	var lead := Color(0.18, 0.17, 0.16)
	for sgn: float in [1.0, -1.0]:
		var off := -w - h
		while off < w + h:
			# Suora y = sgn * (x - off) leikattuna laatikkoon [-w/2, w/2] x [-h/2, h/2].
			var pts: Array[Vector2] = []
			for x: float in [-w / 2.0, w / 2.0]:
				var y := sgn * (x - off)
				if absf(y) <= h / 2.0 + 0.001:
					pts.append(Vector2(x, y))
			for y: float in [-h / 2.0, h / 2.0]:
				var x := y * sgn + off
				if absf(x) <= w / 2.0 + 0.001:
					pts.append(Vector2(x, y))
			if pts.size() >= 2:
				var p0: Vector2 = pts[0]
				var p1: Vector2 = pts[1]
				for q: Vector2 in pts:
					if q.distance_to(p0) > p1.distance_to(p0):
						p1 = q
				var l := p0.distance_to(p1)
				if l > 0.03:
					var mid := (p0 + p1) / 2.0
					B.mesh(win, B.boxm(Vector3(l, 0.012, 0.01)), Vector3(mid.x, mid.y, 0.04), lead, Vector3(0, 0, 45.0 * sgn))
			off += 0.22
	# Keskipuite pystyyn.
	B.mesh(win, B.boxm(Vector3(0.05, h, 0.04)), Vector3(0, 0, 0.04), DARK_WOOD)


## Järeä neliskanttinen puupylväs (Yle 2015) törmäyksellä.
func _post(x: float, z: float) -> void:
	_solid(Vector3(0.32, WALL_H, 0.32), Vector3(x, WALL_H / 2.0, z), Color(0.36, 0.22, 0.12))
	for k in 3:  # halkeamat ja syyt etupinnassa
		B.mesh(self, B.boxm(Vector3(0.012, WALL_H - 0.4, 0.01)), Vector3(x - 0.08 + k * 0.08, WALL_H / 2.0, z + 0.165), PANEL_SEAM)


## Karhunpää puukilvellä (karhuaihe ulkokyltistä; sisältä ei ole kuvaa, arvio V-163). Etupuoli +Z.
func _bear_head(c: Vector3) -> void:
	var root := Node3D.new()
	root.position = c
	add_child(root)
	var fur := Color(0.28, 0.18, 0.1)
	B.mesh(root, B.cyl(0.42, 0.42, 0.05, 6), Vector3.ZERO, Color(0.5, 0.32, 0.16), Vector3(90, 0, 0))  # kuusikulmainen kilpi
	B.mesh(root, B.cyl(0.45, 0.45, 0.03, 6), Vector3(0, 0, -0.02), DARK_WOOD, Vector3(90, 0, 0))
	var head := B.mesh(root, B.sphere(0.24, 14), Vector3(0, 0.02, 0.2), fur)
	head.scale = Vector3(1.1, 0.95, 0.9)
	for sx: float in [-0.19, 0.19]:
		B.mesh(root, B.sphere(0.075, 10), Vector3(sx, 0.22, 0.16), fur)
		B.mesh(root, B.sphere(0.04, 8), Vector3(sx, 0.22, 0.21), Color(0.45, 0.3, 0.2))
		B.mesh(root, B.sphere(0.028, 8), Vector3(sx * 0.5, 0.08, 0.4), Color(0.03, 0.03, 0.03))
	var snout := B.mesh(root, B.sphere(0.12, 12), Vector3(0, -0.06, 0.4), Color(0.55, 0.4, 0.26))
	snout.scale = Vector3(1.0, 0.8, 1.0)
	B.mesh(root, B.sphere(0.045, 8), Vector3(0, -0.02, 0.51), Color(0.04, 0.03, 0.03))
	B.mesh(root, B.boxm(Vector3(0.1, 0.012, 0.02)), Vector3(0, -0.13, 0.49), Color(0.15, 0.06, 0.05))


## Lasikaappi ja Pitkä Taneli: Daniel Cajanuksen (1704–1749, Paltamo, n. 2,2 m) näköisnukke oikeassa koossa (Yle 2015:
## "liki 2,5-metrinen jykevä Cajanus" lasikaapissa, siirrettiin 2015 Valjukseen). Asu 1700-luvun mukaan (arvio):
## pitkä tummansininen takki kultaraidoin, ruskeat housut ja vaalea pitkä tukka.
func _taneli_case(c: Vector3) -> void:
	var w := 1.1
	var h := 2.85
	_solid(Vector3(w, 0.25, w), c + Vector3(0, 0.125, 0), DARK_WOOD)  # jalusta
	B.mesh(self, B.boxm(Vector3(w, 0.1, w)), c + Vector3(0, h - 0.05, 0), DARK_WOOD)  # kansi
	for sx: float in [-w / 2.0, w / 2.0]:
		for sz: float in [-w / 2.0, w / 2.0]:
			B.mesh(self, B.boxm(Vector3(0.05, h - 0.25, 0.05)), c + Vector3(sx, 0.25 + (h - 0.25) / 2.0, sz), Color(0.75, 0.6, 0.3))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.85, 0.92, 0.95, 0.12)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.05
	gm.metallic = 0.3
	for side: Vector3 in [Vector3(0, 0, 1), Vector3(1, 0, 0)]:
		var g := MeshInstance3D.new()
		g.mesh = B.boxm(Vector3(w if side.z != 0.0 else 0.01, h - 0.35, 0.01 if side.z != 0.0 else w))
		g.material_override = gm
		g.position = c + Vector3(0, 0.25 + (h - 0.35) / 2.0, 0) + side * (w / 2.0)
		add_child(g)
	var cj := Looks.make(self, {"shirt": Color(0.12, 0.16, 0.35), "pants": Color(0.25, 0.18, 0.12), "shoes": Color(0.06, 0.05, 0.05),
		"shoe": "nauhakenka", "hair": "Hair_Long", "hair_color": Color(0.85, 0.83, 0.78), "height": 2.22,
		"skin": Color(0.98, 0.84, 0.74), "belly": 0.2, "shoulders": 0.4, "stripes": true, "stripe_color": Color(0.85, 0.7, 0.3)})
	cj.position = c + Vector3(0, 0.25, 0)
	cj.rotation.y = B.yaw_to(Vector3(0.5, 0, 1))
	cj.play("Idle", 0.0)
	var plate := B.sign_plate(self, "PITKÄ TANELI\nDaniel Cajanus 1704–1749", DARK_WOOD, GOLD, 0.09, 22, Color(0.75, 0.6, 0.3), "Georgia")
	plate.position = c + Vector3(0, 0.14, w / 2.0 + 0.02)


## Sali: Linnankadun puoleinen pubi, tumma puu (Yle 2015).
func _build_sali() -> void:
	B.mesh(self, B.boxm(Vector3(140, 0.2, 80)), Vector3(10, -0.2, 0), Color(0.08, 0.07, 0.07))
	# Kulunut lankkulattia (harmaanruskea, lankut ikkunoita kohti).
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.1, HALF.y * 2.0)), Vector3(0, -0.05, 0), Color(0.33, 0.27, 0.21))
	for i in 80:
		var x := -HALF.x + 0.225 * i + 0.11
		B.mesh(self, B.boxm(Vector3(0.015, 0.01, HALF.y * 2.0)), Vector3(x, 0.005, 0), Color(0.3, 0.24, 0.18))
	# Seinät: takaseinä ja päädyt täyskorkeat pystylautaa, Linnankadun ikkunaseinä (+Z) matala (kamera), törmäys täyskorkea.
	_wall(Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y), WALL_H, PANEL)
	_wall(Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y), WALL_H, PANEL)
	_wall(Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y), WALL_H, PANEL)
	_wall(Vector2(-HALF.x, HALF.y), Vector2(HALF.x, HALF.y), 0.6, PANEL, WALL_H)
	_boards(Vector2(-HALF.x, -HALF.y), Vector2(HALF.x, -HALF.y), Vector2(0, 1), WALL_H)
	_boards(Vector2(HALF.x, -HALF.y), Vector2(HALF.x, HALF.y), Vector2(-1, 0), WALL_H)
	_boards(Vector2(-HALF.x, -HALF.y), Vector2(-HALF.x, HALF.y), Vector2(1, 0), WALL_H)
	# Kiinteän seinäpenkin tummat selkänojalistat päätyseinillä (Yle 2015: kaksi tummaa vaakalistaa).
	for y: float in [0.82, 1.02]:
		B.mesh(self, B.boxm(Vector3(0.08, 0.1, HALF.y * 2.0 - 3.4)), Vector3(-HALF.x + 0.14, y, 0.0), DARK_WOOD)
		B.mesh(self, B.boxm(Vector3(0.08, 0.1, HALF.y * 2.0 - 3.4)), Vector3(HALF.x - 0.14, y, -0.6), DARK_WOOD)
	# Ylälista tummaa puuta.
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0, 0.14, 0.06)), Vector3(0, WALL_H - 0.07, -HALF.y + 0.13), DARK_WOOD)
	# Lyijypuitteiset vinoruutuikkunat vasemmalla päätyseinällä (Kapteenin ikkuna) ja takaseinän vasemmassa päässä.
	for wz: float in [-1.6, 1.4, 3.6]:
		_lattice(Vector3(-HALF.x + 0.14, 1.85, wz), 1.3, 0.62, Vector3(1, 0, 0))
	_lattice(Vector3(-5.0, 2.0, -HALF.y + 0.14), 1.5, 0.62, Vector3(0, 0, 1))
	# Isot ikkunat Linnankadulle: tummat karmit, alaosa huurrettu lasi (Yle 2015).
	for wx: float in [-6.0, -2.0, 2.0, 6.0]:
		B.mesh(self, B.boxm(Vector3(3.4, 0.08, 0.12)), Vector3(wx, 0.62, HALF.y), DARK_WOOD)
	B.mesh(self, B.boxm(Vector3(0.1, 2.2, 1.3)), Vector3(-HALF.x + 0.12, 1.1, 4.45), Color(0.18, 0.12, 0.08))  # ulko-ovi eteiseen
	B.mesh(self, B.boxm(Vector3(0.04, 0.05, 0.3)), Vector3(-HALF.x + 0.2, 1.05, 4.0), Color(0.8, 0.7, 0.4))  # vetimet
	var ulos := B.label(self, "ULOS · LINNANKATU", Vector3(-HALF.x + 0.22, 2.45, 4.45), 30, Color(0.3, 1.0, 0.4))
	ulos.rotation.y = PI / 2.0
	# Linnankatu ikkunoiden takana: kiveys ja vastapäätä valkoiset liiketalot (Commons-kuva: valkoiset naapuritalot).
	B.mesh(self, B.boxm(Vector3(HALF.x * 2.0 + 8.0, 0.02, 7.0)), Vector3(-2.0, 0.01, HALF.y + 3.5), Color(0.5, 0.48, 0.45))
	for i in 4:
		var hx := -8.0 + i * 5.5
		B.mesh(self, B.boxm(Vector3(5.0, 3.6, 0.3)), Vector3(hx, 1.8, HALF.y + 7.2), [Color(0.92, 0.9, 0.84), Color(0.85, 0.82, 0.74), Color(0.92, 0.9, 0.82), Color(0.8, 0.78, 0.72)][i])
		B.mesh(self, B.boxm(Vector3(0.9, 1.1, 0.05)), Vector3(hx - 1.2, 2.0, HALF.y + 7.03), Color(0.95, 0.85, 0.5))
	# Kesäterassi Linnankadulla: puulattia, musta metallikaide, pöydät (kuten ulkona kajaani.gd _build_pitka_taneli).
	B.mesh(self, B.boxm(Vector3(16.0, 0.06, 3.0)), Vector3(-1.0, 0.03, HALF.y + 1.7), Color(0.42, 0.33, 0.24))
	for tx in [-5.0, -1.0, 3.0]:
		_table(Vector3(tx, 0, HALF.y + 2.0), 0.45, Color(0.3, 0.3, 0.3))
	B.mesh(self, B.boxm(Vector3(16.0, 0.05, 0.05)), Vector3(-1.0, 1.0, HALF.y + 3.2), Color(0.12, 0.12, 0.13))
	for k in 33:
		B.mesh(self, B.boxm(Vector3(0.025, 0.95, 0.025)), Vector3(-9.0 + k * 0.5, 0.5, HALF.y + 3.2), Color(0.12, 0.12, 0.13))
	# Järeät puupylväät salin takaosassa.
	_post(-3.2, -2.3)
	_post(3.8, -2.3)
	# Liitutaulu pylväässä: illan tarjous (Yle 2015: liitutaulu pylväässä).
	B.mesh(self, B.boxm(Vector3(0.66, 0.86, 0.02)), Vector3(3.8, 1.6, -2.13), Color(0.5, 0.35, 0.2))
	B.mesh(self, B.boxm(Vector3(0.6, 0.8, 0.03)), Vector3(3.8, 1.6, -2.12), Color(0.06, 0.08, 0.07))
	B.label(self, "TÄNÄÄN\nTuoppi\nLonkero\nKossu\nKaffet+pulla", Vector3(3.8, 1.6, -2.1), 16, Color(0.95, 0.95, 0.9))
	# Pubivisan liitutaulu oikealla päätyseinällä.
	B.mesh(self, B.boxm(Vector3(1.2, 1.4, 0.05)), Vector3(HALF.x - 0.14, 1.75, -2.0), Color(0.06, 0.08, 0.07), Vector3(0, 90, 0))
	var chalk := B.label(self, "JOKA ILTA\nPUBIVISA!\nVisajuoma\n& palkintoja", Vector3(HALF.x - 0.19, 1.75, -2.0), 20, Color(0.95, 0.95, 0.9))
	chalk.rotation.y = -PI / 2.0
	# Takaseinä: nimikyltti antiikvalla ja kultaisella (Yle 2019 ikkunateksti), karhunpää, keikkajuliste.
	var sign := B.sign_plate(self, "Pitkä Taneli", DARK_WOOD, GOLD, 0.5, 80, Color(0.6, 0.45, 0.2), "Georgia")
	sign.position = Vector3(0.2, 2.55, -HALF.y + 0.13)
	var since := B.sign_plate(self, "jo vuodesta 1968", DARK_WOOD, GOLD, 0.16, 26, DARK_WOOD, "Georgia")
	since.position = Vector3(0.2, 2.1, -HALF.y + 0.13)
	_bear_head(Vector3(5.3, 2.05, -HALF.y + 0.13))
	var poster := B.sign_plate(self, "LAUANTAINA\nELÄVÄÄ MUSIIKKIA\n& KARAOKE", Color(0.75, 0.15, 0.1), Color(1.0, 0.92, 0.6), 0.14, 24, Color(0.95, 0.9, 0.8))
	poster.position = Vector3(4.2, 2.0, -HALF.y + 0.13)  # pullohyllyn oikealla puolella
	# Lasikaappi: Pitkä Taneli itse vasemmassa takanurkassa.
	_taneli_case(Vector3(-7.9, 0, -4.4))
	# Baaritiski takaseinällä: tumma puutiski messinkitangolla, hanat, jakkarat ja pullohylly.
	var brass := Color(0.85, 0.66, 0.28)
	_solid(Vector3(7.0, 1.1, 0.8), Vector3(0.2, 0.55, -4.0), Color(0.26, 0.15, 0.08))
	for k in 14:  # tiskin etupinnan pystypaneelit
		B.mesh(self, B.boxm(Vector3(0.03, 0.9, 0.02)), Vector3(-3.1 + k * 0.5, 0.55, -3.59), DARK_WOOD)
	B.mesh(self, B.boxm(Vector3(7.2, 0.06, 0.95)), Vector3(0.2, 1.13, -4.0), DARK_WOOD)
	B.tube(self, Vector3(-3.3, 0.2, -3.52), Vector3(3.7, 0.2, -3.52), 0.03, brass)
	for i in 5:
		var x := -1.0 + i * 0.5
		B.mesh(self, B.cyl(0.03, 0.03, 0.3, 8), Vector3(x, 1.3, -4.15), Color(0.8, 0.8, 0.82))
		B.mesh(self, B.boxm(Vector3(0.06, 0.18, 0.04)), Vector3(x, 1.53, -4.15),
			[Color(0.05, 0.05, 0.05), Color(0.85, 0.7, 0.2), Color(0.1, 0.3, 0.6), Color(0.7, 0.1, 0.1), Color(0.9, 0.9, 0.9)][i])
	for i in 6:
		var x := -2.6 + i * 1.1
		B.mesh(self, B.cyl(0.05, 0.05, 0.75, 8), Vector3(x, 0.37, -3.2), Color(0.6, 0.6, 0.62))
		B.mesh(self, B.cyl(0.22, 0.22, 0.08, 14), Vector3(x, 0.78, -3.2), Color(0.35, 0.1, 0.07))  # viininpunainen nahka
	for shelf in 2:
		var y := 1.45 + shelf * 0.5
		B.mesh(self, B.boxm(Vector3(6.6, 0.04, 0.3)), Vector3(0.2, y, -HALF.y + 0.25), DARK_WOOD)
		# Ylähyllyllä aukko "jo vuodesta 1968" -kyltin kohdalla.
		for vali: Vector2 in ([Vector2(-3.0, 3.4)] if shelf == 0 else [Vector2(-3.0, -0.75), Vector2(1.15, 3.4)]):
			Juomat.baaririvi(self, Vector3(vali.x, y + 0.02, -HALF.y + 0.27), Vector3(vali.y, y + 0.02, -HALF.y + 0.27), 0.0, 91 + shelf + int(vali.x > 0.0))
	# Seinävalaisimet: messinkijalka ja kellertävä lasikupu (vuoden 1968 valaistus, muoto arvio).
	for lp: Vector3 in [Vector3(-2.4, 2.4, -HALF.y + 0.3), Vector3(2.8, 2.4, -HALF.y + 0.3), Vector3(-HALF.x + 0.3, 2.4, -0.1),
			Vector3(-HALF.x + 0.3, 2.4, 2.6), Vector3(HALF.x - 0.3, 2.4, 2.2)]:
		B.mesh(self, B.cyl(0.03, 0.03, 0.2, 6), lp + Vector3(0, -0.12, 0), brass)
		var lamp := B.mesh(self, B.sphere(0.12, 10), lp, Color.WHITE)
		lamp.material_override = B.unshaded(Color(1.0, 0.78, 0.45))
	# Pöydät: Kapteenin ikkunapöytä, paperitehtaan porukan pöytä (Teron kädenvääntöpöytä), visapöytä ja pari muuta.
	for t in [Vector3(-7.0, 0, 1.4), Vector3(5.2, 0, 0.6), Vector3(-1.6, 0, 1.4), Vector3(-4.2, 0, -1.4), Vector3(1.6, 0, 3.4)]:
		_table(t)
	for ch in [Vector3(-7.8, 0, 1.4), Vector3(-6.2, 0, 1.4), Vector3(5.2, 0, -0.2), Vector3(4.4, 0, 0.6), Vector3(6.0, 0, 0.6),
			Vector3(-1.6, 0, 0.6), Vector3(-2.4, 0, 1.4), Vector3(-4.2, 0, -0.6), Vector3(-5.0, 0, -1.4), Vector3(1.6, 0, 4.2)]:
		_chair(ch)
	# Visan kysymyspaperit pöydällä; Kapteenin pöydällä Kainuun Sanomat.
	for i in 3:
		B.mesh(self, B.boxm(Vector3(0.21, 0.005, 0.3)), Vector3(-1.8 + i * 0.22, 0.785, 1.3), Color(0.97, 0.97, 0.95))
	B.mesh(self, B.boxm(Vector3(0.36, 0.01, 0.28)), Vector3(-6.85, 0.785, 1.2), Color(0.86, 0.85, 0.8), Vector3(0, 12, 0))
	# Ovi takasaliin oikeassa etunurkassa: ovi päätyseinässä ja kyltti.
	B.mesh(self, B.boxm(Vector3(0.1, 2.1, 1.1)), Vector3(HALF.x - 0.12, 1.05, 4.2), Color(0.2, 0.13, 0.08))
	var kl := B.sign_plate(self, "KARAOKE →", Color(0.1, 0.06, 0.04), GOLD, 0.2, 30, Color(0.6, 0.45, 0.2))
	kl.position = Vector3(HALF.x - 0.15, 2.4, 4.2)
	kl.rotation.y = -PI / 2.0
	# Valaistus: lämmin, hämärä pubivalo.
	for l in [Vector3(-5.0, 2.7, -1.5), Vector3(0.5, 2.7, -2.5), Vector3(5.0, 2.7, 0.5), Vector3(-2.0, 2.7, 3.0)]:
		_light(l, Color(1.0, 0.78, 0.5), 0.75)


## Takasali: karaoke ja bändi-illat (Yle 2015: "livemusiikin ja karaoken tyyssija"), sama tumma puu ja vinoruutuikkunat.
func _build_takasali() -> void:
	var c := TAKASALI
	var H := TAKASALI_HALF
	B.mesh(self, B.boxm(Vector3(H.x * 2.0, 0.1, H.y * 2.0)), c + Vector3(0, -0.05, 0), Color(0.4, 0.33, 0.26))
	for i in 62:
		B.mesh(self, B.boxm(Vector3(0.015, 0.01, H.y * 2.0)), c + Vector3(-H.x + 0.225 * i + 0.11, 0.005, 0), Color(0.26, 0.2, 0.15))
	_wall(Vector2(c.x - H.x, -H.y), Vector2(c.x + H.x, -H.y), 2.6, PANEL)
	_wall(Vector2(c.x - H.x, -H.y), Vector2(c.x - H.x, H.y), 2.6, PANEL)
	_wall(Vector2(c.x + H.x, -H.y), Vector2(c.x + H.x, H.y), 2.6, PANEL)
	_wall(Vector2(c.x - H.x, H.y), Vector2(c.x + H.x, H.y), 0.6, PANEL, WALL_H)
	_boards(Vector2(c.x - H.x, -H.y), Vector2(c.x + H.x, -H.y), Vector2(0, 1), 2.6)
	_boards(Vector2(c.x + H.x, -H.y), Vector2(c.x + H.x, H.y), Vector2(-1, 0), 2.6)
	_boards(Vector2(c.x - H.x, -H.y), Vector2(c.x - H.x, H.y), Vector2(1, 0), 2.6)
	for y: float in [0.82, 1.02]:
		B.mesh(self, B.boxm(Vector3(H.x * 2.0 - 4.0, 0.1, 0.08)), c + Vector3(1.6, y, -H.y + 0.14), DARK_WOOD)
	# Vinoruutuikkunat takaseinällä (sisäikkunat saliin).
	for k in 2:
		_lattice(c + Vector3(3.2 + k * 2.2, 1.75, -H.y + 0.14), 1.5, 0.6, Vector3(0, 0, 1))
	var sign := B.sign_plate(self, "KARAOKE", Color(0.45, 0.06, 0.06), Color(1.0, 0.9, 0.55), 0.4, 64, Color(0.2, 0.02, 0.02), "Georgia")
	sign.position = c + Vector3(-2.0, 2.1, -H.y + 0.13)
	# Pieni tiski takaseinällä ja karaokelava vasemmassa etunurkassa ruutuineen, kaiuttimet lavan reunoilla.
	_solid(Vector3(3.4, 1.1, 0.7), c + Vector3(1.5, 0.55, -3.7), Color(0.26, 0.15, 0.08))
	B.mesh(self, B.boxm(Vector3(3.6, 0.06, 0.85)), c + Vector3(1.5, 1.13, -3.7), DARK_WOOD)
	var sc := STAGE.get_center()
	_solid(Vector3(STAGE.size.x, 0.3, STAGE.size.y), c + Vector3(sc.x, 0.15, sc.y), Color(0.14, 0.1, 0.08))
	B.mesh(self, B.boxm(Vector3(STAGE.size.x + 0.05, 0.05, 0.06)), c + Vector3(sc.x, 0.28, STAGE.position.y), Color(0.85, 0.66, 0.28))
	for sz: float in [STAGE.position.y + 0.3, STAGE.end.y - 0.3]:
		var sp := c + Vector3(STAGE.end.x - 0.35, 0.3, sz)
		B.mesh(self, B.boxm(Vector3(0.45, 0.8, 0.4)), sp + Vector3(0, 0.4, 0), Color(0.06, 0.06, 0.06))
		B.mesh(self, B.cyl(0.14, 0.14, 0.02, 14), sp + Vector3(0.23, 0.32, 0), Color(0.18, 0.18, 0.18), Vector3(0, 0, 90))
		B.mesh(self, B.cyl(0.06, 0.06, 0.02, 10), sp + Vector3(0.23, 0.62, 0), Color(0.18, 0.18, 0.18), Vector3(0, 0, 90))
	B.mesh(self, B.cyl(0.02, 0.02, 1.5, 6), c + Vector3(-4.9, 1.05, 2.6), Color(0.15, 0.15, 0.15))
	B.mesh(self, B.sphere(0.05, 8), c + Vector3(-4.9, 1.82, 2.6), Color(0.3, 0.3, 0.32))
	B.mesh(self, B.boxm(Vector3(0.08, 1.2, 2.2)), Vector3(c.x - H.x + 0.12, 1.6, 2.6), Color(0.05, 0.05, 0.06))
	var scr := B.mesh(self, B.boxm(Vector3(0.09, 1.05, 2.0)), Vector3(c.x - H.x + 0.13, 1.6, 2.6), Color.WHITE)
	scr.material_override = B.unshaded(Color(0.08, 0.12, 0.35))
	_screen = B.label(self, SCREEN_IDLE, Vector3(c.x - H.x + 0.2, 1.6, 2.6), 28, Color(1.0, 0.9, 0.2))
	_screen.rotation.y = PI / 2.0
	_screen.width = 380.0
	_screen.autowrap_mode = TextServer.AUTOWRAP_WORD
	# Pöydät ja tuolit, ovi saliin oikeassa etunurkassa.
	for t in [c + Vector3(2.4, 0, 2.0), c + Vector3(0.0, 0, 0.6), c + Vector3(3.6, 0, -0.8)]:
		_table(t)
	for ch in [c + Vector3(3.2, 0, 2.0), c + Vector3(2.4, 0, 2.8), c + Vector3(0.0, 0, 1.4), c + Vector3(-0.8, 0, 0.6), c + Vector3(3.6, 0, 0.0)]:
		_chair(ch)
	B.mesh(self, B.boxm(Vector3(0.1, 2.1, 1.1)), Vector3(c.x + H.x - 0.12, 1.05, 3.4), Color(0.2, 0.13, 0.08))
	var yl := B.sign_plate(self, "← SALI", Color(0.1, 0.06, 0.04), GOLD, 0.2, 30, Color(0.6, 0.45, 0.2))
	yl.position = Vector3(c.x + H.x - 0.15, 2.3, 3.4)
	yl.rotation.y = -PI / 2.0
	_light(c + Vector3(0.0, 2.2, -1.0), Color(1.0, 0.75, 0.45), 0.6, 8.0)
	for col in [Color(1.0, 0.2, 0.5), Color(0.2, 0.5, 1.0), Color(0.3, 1.0, 0.4)]:
		_lights.append(_light(c + Vector3(-5.0 + randf_range(-1.0, 1.0), 2.2, 2.4 + randf_range(-1.0, 1.0)), col, 0.8, 5.0))


## Istuva hahmo (katse face-suuntaan) törmäyksellä.
func _seat(look: Dictionary, at: Vector3, face: Vector3) -> Node3D:
	var c := Looks.make(self, look)
	c.play("Sitting_Idle", 0.0)
	c.set_meta("sitting", true)
	c.set_meta("seat", [at, face])
	_sit(c)
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.4))
	add_child(body)
	_add_bubble(c)
	return c


## Istuja tuolille (_chair: istuimen yläpinta 0,48, lattia 0, meta "seat" = [tuolin keskikohta, katse]): lantio istuimelle
## tuolin keskelle ja jalat lattialle Pose-apujen avulla. Pelkkä Sitting_Idle tuolin keskellä jätti reidet 4 cm
## istuimen sisään ja nilkat tuolin etujalkoihin (asennot c). Ei siirtoa eteen (kuten Siitarissa 0,08): Teron pienen pöydän
## ääressä Teron ja työkaverin jalkaterät koskivat toisiinsa pöydän alla (2 mm).
func _sit(c: Node3D) -> void:
	var at: Vector3 = c.get_meta("seat")[0]
	var face: Vector3 = c.get_meta("seat")[1]
	Pose.seat(c, face, at + Vector3(0, 0.48, 0))
	Pose.feet_to_floor(c, at.y, face)


func _stand(look: Dictionary, at: Vector3, face: Vector3) -> Node3D:
	var c := Looks.make(self, look)
	c.position = at
	c.rotation.y = B.yaw_to(face)
	c.play("Idle", 0.0)
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.8))
	add_child(body)
	_add_bubble(c)
	return c


func _add_bubble(c: Node3D) -> void:
	var b := B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_bubbles[c] = b


func _build_people() -> void:
	var hivis := {"shirt": Color(1.0, 0.45, 0.05), "pants": Color(0.1, 0.12, 0.2), "shoes": Color(0.1, 0.08, 0.06), "shoe": "tyokenka",
		"stripes": true, "stripe_color": Color(0.85, 0.85, 0.8)}
	_bartender = _stand({"shirt": Color(0.06, 0.06, 0.08), "pants": Color(0.06, 0.06, 0.08), "shoes": Color(0.05, 0.05, 0.05),
		"shoe": "nauhakenka", "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "beard": true, "height": 1.84}, Vector3(0.6, 0, -4.8), Vector3(0, 0, 1))
	# Paperitehtaan porukka yövuoron jälkeen: Tero ja kaksi työkaveria huomioliiveissä.
	_tero = _seat(Looks.TERO, Vector3(5.2, 0, -0.2), Vector3(0, 0, 1))
	var w1 := hivis.duplicate()
	w1.merge({"hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.8, "belly": 0.5})
	var w2 := hivis.duplicate()
	w2.merge({"model": "female", "hair": "Hair_Long", "hair_color": Color(0.55, 0.3, 0.15), "height": 1.7})
	_ruukki.append(_seat(w1, Vector3(4.4, 0, 0.6), Vector3(1, 0, 0)))
	_ruukki.append(_seat(w2, Vector3(6.0, 0, 0.6), Vector3(-1, 0, 0)))
	_ruukki.append(_tero)
	set_upm(false)
	# Kapteeni vakiopöydässään vinoruutuikkunan alla: tummansininen kapteenin takki ja lakki, valkoinen parta.
	_kapteeni = _seat({"shirt": Color(0.06, 0.08, 0.2), "pants": Color(0.06, 0.08, 0.2), "shoes": Color(0.05, 0.05, 0.05),
		"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "old": true, "hair_color": Color(0.92, 0.92, 0.9), "beard": true, "height": 1.74,
		"skin": Color(1.0, 0.86, 0.8), "belly": 0.4, "stripes": true, "stripe_color": Color(0.9, 0.75, 0.3)},
		Vector3(-7.8, 0, 1.4), Vector3(1, 0, 0))
	Lakit.koppalakki(_kapteeni, "kapteeni")
	# Visamestari visapöydän luona kysymyspapereineen.
	_quizmaster = _stand({"shirt": Color(0.55, 0.12, 0.12), "pants": Color(0.25, 0.25, 0.3), "shoes": Color(0.2, 0.15, 0.1),
		"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.76}, Vector3(-1.6, 0, 0.0), Vector3(0, 0, 1))
	# Asiakas ikkunapöydässä ja takasalin karaokeporukka.
	_seat(Looks.GRANDPAS[1], Vector3(-4.2, 0, -0.6), Vector3(0, 0, -1))
	_back_bartender = _stand({"model": "female", "shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.1, 0.1, 0.12),
		"shoes": Color(0.05, 0.05, 0.05), "shoe": "saapas", "hair": "Hair_Buns", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.68},
		TAKASALI + Vector3(1.5, 0, -4.3), Vector3(0, 0, 1))
	_takasali.append(_seat({"model": "female", "shirt": Color(0.85, 0.3, 0.6), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
		"hair": "Hair_Long", "hair_color": Color(0.9, 0.75, 0.4), "height": 1.66}, TAKASALI + Vector3(2.4, 0, 2.8), Vector3(0, 0, -1)))
	_takasali.append(_seat(hivis.merged({"hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.25, 0.2), "height": 1.82, "belly": 0.3}),
		TAKASALI + Vector3(0.0, 0, 1.4), Vector3(0, 0, -1)))
	_singer = _seat({"model": "female", "shirt": Color(0.2, 0.55, 0.75), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.1, 0.1, 0.1),
		"shoe": "sandaali", "hair": "Hair_Buns", "hair_color": Color(0.85, 0.55, 0.25), "height": 1.64}, TAKASALI + Vector3(3.2, 0, 2.0), Vector3(-1, 0, 0))
	_takasali.append(_singer)
