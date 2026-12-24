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
const Kyltit := preload("res://scripts/kyltit.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Lakit := preload("res://scripts/lakit.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Riista := preload("res://scripts/riista.gd")

const HALF := Vector2(9.0, 5.5)
const SISA := HALF - Vector2(0.1, 0.1)  # seinien sisäpinta
const WALL_H := 3.0
const TAKA_H := 2.6  # takasalin seinät
const POYTA_Y := 0.775  # pöydän pinta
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
var _ikkunat: Array[Node3D] = []
var _kello: Node3D
var _sing_t := 10.0
var _singing := 0.0
var hurma := 0.0  # karaoken hurmos 0..1 (laulu_game.gd): lavavalot
var _chat_t := 5.0
var _t := 0.0
func _ready() -> void:
	_build_sali()
	_build_takasali()
	S.yhdista(self)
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
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	S.aseta_kello(_kello, S.kello_min(self))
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
	_viiri = B.sign_plate(self, nimi, bg, Color(0.97, 0.97, 0.93), 0.24, 30, Color(0.92, 0.9, 0.82), "lihava", {"laji": Kyltit.KANGAS, "ruuvit": 0.0})
	_viiri.position = Vector3(SISA.x - 0.02, 1.95, 0.7)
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

## Pyöreä pöytä lasin ja tuhkakupin kanssa. Törmäys säteen r lieriö.
func _poyta(at: Vector3, r := 0.5, c := Color(0.27, 0.16, 0.09), e: S.Era = null) -> void:
	S.aseta(self, Ravintola.poyta(r, POYTA_Y, c), at)
	var lasi := Juomalasit.poytaan(roundi(at.x * 3.0 + at.z * 5.0))
	lasi.position = at + Vector3(0.15, POYTA_Y, 0.1)
	add_child(lasi)
	if e != null:
		Ravintola.poydan_tavarat(e, at + Vector3(0, POYTA_Y, 0), 190.0 + 40.0 * fposmod(at.x, 2.0), roundi(at.x * 7.0 + at.z))


func _tuoli(at: Vector3, katse: Vector3) -> void:
	S.aseta(self, Ravintola.tuoli(1, Color(0.25, 0.14, 0.08), Color(0.4, 0.08, 0.07)), at, katse)


func _light(at: Vector3, col: Color, energy := 0.8, rng := 9.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = rng
	l.light_energy = energy
	l.light_color = col
	l.light_specular = 0.25  # lakattu lattia: ei valopilkkuja joka lampusta
	add_child(l)
	return l


## Kyltti seinän pintaan: teksti piirretään isolla fontilla ja levy pienennetään, jotta pieni kyltti on terävä.
func _kyltti(teksti: String, p: Vector3, skaala: float, yaw := 0.0, pohja := DARK_WOOD, vari := GOLD) -> void:
	var n := B.sign_plate(self, teksti, pohja, vari, 0.0, 60, vari.darkened(0.35), "antiikva",
		{"laji": Kyltit.PUU if pohja == DARK_WOOD else Kyltit.MESSINKI, "kuluma": 0.25, "ruuvit": 0.0})
	n.scale = Vector3.ONE * skaala
	n.rotation.y = yaw
	n.position = p + Basis(Vector3.UP, yaw) * Vector3(0, 0, 0.02)


## Sahapintainen ruskea pystylauta (Yle 2015).
func _lautaseina() -> ShaderMaterial:
	return K.tapetti(PANEL, PANEL_SEAM, PANEL_SEAM, 6, 0.17, 0.3)


func _lankkulattia() -> ShaderMaterial:
	return K.lattia(6, Color(0.37, 0.3, 0.23), Color(0.27, 0.21, 0.16), 0.2)


## Kiinteä seinäpenkki (Yle 2015): paksu istuinlauta pehmusteineen, päätylaudat ja kaksi tummaa vaakalistaa selkänojana.
## Keskikohta p seinän sisäpinnassa, pituus L, etu huoneeseen.
func _seinapenkki(p: Vector3, L: float, etu: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Seinapenkki"
	S.aseta(self, n, p, etu)
	var c := PANEL.darkened(0.15)
	S.puu(n, Vector3(L, 0.045, 0.46), Vector3(0, 0.4, 0.26), c)
	S.puu(n, Vector3(L, 0.09, 0.03), Vector3(0, 0.35, 0.475), c.darkened(0.2))
	S.laatikko(n, Vector3(L - 0.1, 0.05, 0.42), Vector3(0, 0.447, 0.25), Ravintola.paallinen(Color(0.36, 0.07, 0.06)))
	S.osa(n, B.cyl(0.025, 0.025, L - 0.1, 10), Vector3(0, 0.447, 0.46), Ravintola.paallinen(Color(0.36, 0.07, 0.06)), Vector3(0, 0, 90))
	var kpl := maxi(2, roundi(L / 1.5)) + 1
	for i in kpl:
		var x := lerpf(-L / 2.0 + 0.03, L / 2.0 - 0.03, float(i) / (kpl - 1))
		S.puu(n, Vector3(0.05, 0.38, 0.4), Vector3(x, 0.19, 0.24), c.darkened(0.1))
		S.puu(n, Vector3(0.06, 0.74, 0.05), Vector3(x, 0.77, 0.035), DARK_WOOD)
	for y: float in [0.78, 1.0]:
		S.puu(n, Vector3(L, 0.13, 0.035), Vector3(0, y, 0.075), DARK_WOOD.lightened(0.05), Vector3(-6, 0, 0))
	S.puu(n, Vector3(L + 0.04, 0.035, 0.1), Vector3(0, 1.15, 0.05), DARK_WOOD)
	S.este(n, Vector3(L, 0.95, 0.5), Vector3(0, 0.475, 0.25))


## Järeä neliskanttinen puupylväs (Yle 2015) törmäyksellä: viistetyt kulmat, jalka- ja kattolista.
func _post(x: float, z: float) -> void:
	S.este(self, Vector3(0.32, WALL_H, 0.32), Vector3(x, WALL_H / 2.0, z))
	S.puu(self, Vector3(0.32, WALL_H, 0.26), Vector3(x, WALL_H / 2.0, z), PANEL)
	S.puu(self, Vector3(0.26, WALL_H, 0.32), Vector3(x, WALL_H / 2.0, z), PANEL)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			S.puu(self, Vector3(0.042, WALL_H, 0.042), Vector3(x + s * 0.13, WALL_H / 2.0, z + t * 0.13), PANEL.darkened(0.1), Vector3(0, 45, 0))
	S.puu(self, Vector3(0.38, 0.14, 0.38), Vector3(x, 0.07, z), DARK_WOOD)
	S.puu(self, Vector3(0.4, 0.12, 0.4), Vector3(x, WALL_H - 0.06, z), DARK_WOOD)
	S.puu(self, Vector3(0.36, 0.04, 0.36), Vector3(x, WALL_H - 0.15, z), DARK_WOOD.lightened(0.05))


## Karhunpää puukilvellä (karhuaihe ulkokyltistä; sisältä ei ole kuvaa, arvio V-163). Etupuoli +Z, c seinän pinnassa.
func _bear_head(c: Vector3) -> void:
	var kilpi := B.cyl(0.36, 0.36, 0.035, 6)
	S.osa(self, kilpi, c + Vector3(0, 0, 0.035), K.puu(Color(0.46, 0.29, 0.15), 1), Vector3(90, 0, 0)).scale = Vector3(1, 1, 1.15)
	S.osa(self, B.cyl(0.4, 0.4, 0.03, 6), c + Vector3(0, 0, 0.015), K.puu(DARK_WOOD, 1), Vector3(90, 0, 0)).scale = Vector3(1, 1, 1.15)
	Riista.karhunpaa(self).position = c + Vector3(0, 0.02, 0.05)
	_kyltti("OULUJÄRVI 1967", c + Vector3(0, -0.36, 0.05), 0.12, 0.0, Color(0.62, 0.48, 0.22), Color(0.1, 0.07, 0.04))


## Lasikaappi ja Pitkä Taneli: Daniel Cajanuksen (1704–1749, Paltamo, n. 2,2 m) näköisnukke oikeassa koossa (Yle 2015:
## "liki 2,5-metrinen jykevä Cajanus" lasikaapissa, siirrettiin 2015 Valjukseen). Asu 1700-luvun mukaan (arvio):
## pitkä tummansininen takki kultaraidoin, ruskeat housut ja vaalea pitkä tukka.
func _taneli_case(c: Vector3) -> void:
	var w := 1.1
	var h := 2.85
	var r := w / 2.0
	S.este(self, Vector3(w, 0.25, w), c + Vector3(0, 0.125, 0))
	S.puu(self, Vector3(w, 0.2, w), c + Vector3(0, 0.12, 0), DARK_WOOD.lightened(0.06))
	S.puu(self, Vector3(w + 0.05, 0.05, w + 0.05), c + Vector3(0, 0.025, 0), DARK_WOOD)
	S.puu(self, Vector3(w + 0.03, 0.03, w + 0.03), c + Vector3(0, 0.232, 0), DARK_WOOD)
	S.laatikko(self, Vector3(w - 0.08, 0.004, w - 0.08), c + Vector3(0, 0.25, 0), K.kangas(Color(0.32, 0.05, 0.06), 5))
	for y: Array in [[h - 0.1, w, 0.12], [h - 0.02, w + 0.08, 0.045], [h - 0.17, w + 0.04, 0.03]]:
		S.puu(self, Vector3(y[1], y[2], y[1]), c + Vector3(0, y[0], 0), DARK_WOOD.lightened(0.04))
	# Selkä ja vasen kylki tummanpunaista samettia, muut lasia messinkikulmin.
	var sametti := K.kangas(Color(0.3, 0.045, 0.06), 5)
	S.laatikko(self, Vector3(w - 0.04, h - 0.42, 0.015), c + Vector3(0, 0.25 + (h - 0.42) / 2.0, -r + 0.02), sametti)
	S.laatikko(self, Vector3(0.015, h - 0.42, w - 0.04), c + Vector3(-r + 0.02, 0.25 + (h - 0.42) / 2.0, 0), sametti)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.laatikko(self, Vector3(0.035, h - 0.42, 0.035), c + Vector3(sx * (r - 0.018), 0.25 + (h - 0.42) / 2.0, sz * (r - 0.018)), Ravintola.messinki())
	var lasi := K.lasi(Color(0.85, 0.92, 0.95), 0.1)
	for etu: bool in [true, false]:
		var g := S.laatikko(self, Vector3(w - 0.07 if etu else 0.006, h - 0.42, 0.006 if etu else w - 0.07),
			c + Vector3(0.0 if etu else r - 0.018, 0.25 + (h - 0.42) / 2.0, r - 0.018 if etu else 0.0), lasi)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lukko, kattovalo ja nukke.
	S.osa(self, B.cyl(0.018, 0.018, 0.012, 14), c + Vector3(r - 0.05, 1.2, r - 0.006), Ravintola.messinki(), Vector3(90, 0, 0))
	S.laatikko(self, Vector3(w - 0.3, 0.012, 0.05), c + Vector3(0, h - 0.19, r - 0.12), K.hehku(Color(1.0, 0.86, 0.62), 2.0))
	_light(c + Vector3(0.12, h - 0.35, r - 0.2), Color(1.0, 0.84, 0.6), 0.9, 2.2)
	var cj := Looks.make(self, {"shirt": Color(0.12, 0.16, 0.35), "pants": Color(0.25, 0.18, 0.12), "shoes": Color(0.06, 0.05, 0.05),
		"shoe": "nauhakenka", "hair": "Hair_Long", "hair_color": Color(0.85, 0.83, 0.78), "height": 2.22,
		"skin": Color(0.98, 0.84, 0.74), "belly": 0.2, "shoulders": 0.4, "stripes": true, "stripe_color": Color(0.85, 0.7, 0.3)})
	cj.position = c + Vector3(0, 0.252, 0)
	cj.rotation.y = B.yaw_to(Vector3(0.5, 0, 1))
	cj.play("Idle", 0.0)
	_kyltti("PITKÄ TANELI\nDaniel Cajanus 1704–1749", c + Vector3(0, 0.125, r), 0.19)


## Sali: Linnankadun puoleinen pubi, tumma puu (Yle 2015).
func _build_sali() -> void:
	S.huone(self, SISA, WALL_H, _lankkulattia(), _lautaseina(), {
		"vasen": [[SISA.y + 3.8, SISA.y + 5.1, 0.0, 2.2]], "oikea": [[SISA.y + 3.65, SISA.y + 4.75, 0.0, 2.1]]}, DARK_WOOD)
	var sivut := [[Vector2(-SISA.x, -SISA.y), Vector2(SISA.x, -SISA.y)], [Vector2(SISA.x, -SISA.y), Vector2(SISA.x, SISA.y)], [Vector2(-SISA.x, SISA.y), Vector2(-SISA.x, -SISA.y)]]
	for q: Array in sivut:
		S.lista(self, q[0], q[1], WALL_H - 0.16, 0.16, 0.06, DARK_WOOD)
	var vas := Vector3(1, 0, 0)
	var oik := Vector3(-1, 0, 0)
	var eteen := Vector3(0, 0, 1)
	_seinapenkki(Vector3(-SISA.x, 0, 0.0), 6.0, vas)
	_seinapenkki(Vector3(SISA.x, 0, -1.4), 6.8, oik)
	# Lyijypuitteiset vinoruutuikkunat vasemmalla päätyseinällä (Kapteenin ikkuna) ja takaseinän vasemmassa päässä.
	for wz: float in [-1.6, 1.4]:
		S.aseta(self, Ravintola.vinoruutu(1.3, 0.62, DARK_WOOD), Vector3(-SISA.x, 1.85, wz), vas)
	S.aseta(self, Ravintola.vinoruutu(1.5, 0.62, DARK_WOOD), Vector3(-5.0, 2.0, -SISA.y), eteen)
	# Ulko-ovi eteiseen ja ovi takasaliin.
	var puu := Color(0.24, 0.14, 0.08)
	var ovi := S.ovi(1.3, 2.2, 2, puu, DARK_WOOD.lightened(0.05))
	S.aseta(self, ovi, Vector3(-SISA.x, 0, 4.45), vas)
	if ovi.has_meta("taivas"):
		_ikkunat.append(ovi)
	S.aseta(self, S.poistumiskyltti("ULOS · LINNANKATU"), Vector3(-SISA.x, 2.46, 4.45), vas)
	S.aseta(self, S.kuramatto(Vector2(1.3, 0.8)), Vector3(-SISA.x + 0.5, 0, 4.45), vas)
	S.aseta(self, S.ovi(1.1, 2.1, 0, puu, DARK_WOOD.lightened(0.05)), Vector3(SISA.x, 0, 4.2), oik)
	_kyltti("KARAOKE →", Vector3(SISA.x, 2.4, 4.2), 0.55, -PI / 2.0)
	# Linnankadun isot ikkunat: matalan seinän päällä leveät ikkunalaudat, kukat ja karmien alaosat.
	for wx: float in [-6.0, -2.0, 2.0, 6.0]:
		S.puu(self, Vector3(3.5, 0.04, 0.26), Vector3(wx, 0.62, SISA.y + 0.05), DARK_WOOD.lightened(0.08))
		for s: float in [-1.0, 1.0]:
			S.puu(self, Vector3(0.09, 0.09, 0.12), Vector3(wx + s * 1.72, 0.68, SISA.y + 0.08), DARK_WOOD)
	for wx: float in [-4.9, 3.1, 6.9]:
		var kukka := K.kasvi(wx > 0.0)
		kukka.position = Vector3(wx, 0.64, SISA.y + 0.04)
		add_child(kukka)
	_build_katu()
	_post(-3.2, -2.3)
	_post(3.8, -2.3)
	_build_seinat()
	_taneli_case(Vector3(-7.9, 0, -4.4))
	_build_tiski()
	_build_poydat()
	# Valaistus: lämmin, hämärä pubivalo.
	for l in [Vector3(-5.0, 2.7, -1.5), Vector3(0.5, 2.7, -2.5), Vector3(5.0, 2.7, 0.5), Vector3(-2.0, 2.7, 3.0)]:
		_light(l, Color(1.0, 0.78, 0.5), 0.85)


## Linnankatu ikkunoiden takana: kiveys, vastapäätä vaaleat liiketalot (Commons-kuva: valkoiset naapuritalot) ja kesäterassi
## (kuten ulkona kajaani.gd _build_pitka_taneli).
func _build_katu() -> void:
	S.pinta(self, Vector3(HALF.x * 2.0 + 8.0, 0.02, 7.0), Vector3(-2.0, -0.02, HALF.y + 3.6), K.lattia(4, Color(0.44, 0.42, 0.39), Color(0.4, 0.38, 0.36), 0.3))
	var e := S.Era.new()
	for i in 4:
		var hx := -8.0 + i * 5.5
		var c: Color = [Color(0.88, 0.86, 0.8), Color(0.82, 0.78, 0.69), Color(0.88, 0.85, 0.77), Color(0.77, 0.74, 0.68)][i]
		var z := HALF.y + 7.2
		e.laatikko(Vector3(5.4, 3.7, 0.3), Vector3(hx, 1.85, z), c)
		e.laatikko(Vector3(5.42, 0.45, 0.34), Vector3(hx, 0.225, z), Color(0.38, 0.37, 0.36))
		e.laatikko(Vector3(5.45, 0.12, 0.42), Vector3(hx, 3.64, z), c.darkened(0.12))
		for k in 3:
			var wx := hx - 1.7 + k * 1.7
			if k == 1 and i % 2 == 0:  # ovi
				e.laatikko(Vector3(1.1, 2.2, 0.04), Vector3(wx, 1.1, z - 0.15), Color(0.86, 0.84, 0.8))
				e.laatikko(Vector3(0.9, 2.05, 0.04), Vector3(wx, 1.03, z - 0.165), Color(0.32, 0.2, 0.12))
				continue
			e.laatikko(Vector3(1.2, 1.4, 0.04), Vector3(wx, 1.9, z - 0.15), Color(0.93, 0.92, 0.88))
			e.laatikko(Vector3(1.06, 1.26, 0.04), Vector3(wx, 1.9, z - 0.165), Color(0.25, 0.3, 0.34) if (i + k) % 3 else Color(0.9, 0.76, 0.45))
			e.laatikko(Vector3(0.05, 1.26, 0.04), Vector3(wx, 1.9, z - 0.175), Color(0.93, 0.92, 0.88))
			e.laatikko(Vector3(1.3, 0.05, 0.12), Vector3(wx, 1.17, z - 0.19), Color(0.6, 0.6, 0.58))
	# Terassi: lankkulattia, musta metallikaide, pöydät tuoleineen ja kukkalaatikot.
	S.pinta(self, Vector3(16.0, 0.06, 3.0), Vector3(-1.0, 0.03, HALF.y + 1.7), K.lattia(6, Color(0.46, 0.36, 0.26), Color(0.36, 0.28, 0.2), 0.14))
	var musta := Color(0.09, 0.09, 0.1)
	for y: float in [0.16, 1.02]:
		e.laatikko(Vector3(16.0, 0.035, 0.035), Vector3(-1.0, y, HALF.y + 3.2), musta)
	for k in 109:
		var x := -9.0 + k * 0.148
		e.laatikko(Vector3(0.04 if k % 12 == 0 else 0.012, 0.98 if k % 12 == 0 else 0.86, 0.04 if k % 12 == 0 else 0.012), Vector3(x, 0.55 if k % 12 == 0 else 0.59, HALF.y + 3.2), musta)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for x: float in [-7.0, -3.0, 1.0, 5.0]:
		e.laatikko(Vector3(1.1, 0.2, 0.2), Vector3(x, 0.94, HALF.y + 3.05), Color(0.3, 0.19, 0.11))
		for k in 26:
			var p := Vector3(x + rng.randf_range(-0.5, 0.5), 1.07 + rng.randf_range(0.0, 0.09), HALF.y + 3.05 + rng.randf_range(-0.09, 0.09))
			e.pallo(rng.randf_range(0.035, 0.06), p, Color(0.15, 0.32, 0.13) if k % 3 else [Color(0.8, 0.12, 0.2), Color(0.92, 0.85, 0.9), Color(0.55, 0.2, 0.6)][k % 9 / 3])
	e.valmis(self, "Linnankatu")
	for tx: float in [-5.0, -1.0, 3.0]:
		var at := Vector3(tx, 0.06, HALF.y + 1.9)
		S.aseta(self, Ravintola.poyta(0.45, 0.72, Color(0.32, 0.32, 0.33)), at)
		for s: float in [-1.0, 1.0]:
			S.aseta(self, Ravintola.tuoli(0, Color(0.16, 0.17, 0.17), Color(0.2, 0.2, 0.2), true), at + Vector3(s * 0.75, 0, 0), Vector3(-s, 0, 0))


## Seinien esineet: kyltit, liitutaulut, karhunpää, julisteet, kuvat ja messinkiset seinävalaisimet (vuoden 1968 valaistus, muoto arvio).
func _build_seinat() -> void:
	var vas := Vector3(1, 0, 0)
	var oik := Vector3(-1, 0, 0)
	var eteen := Vector3(0, 0, 1)
	# Nimikyltti antiikvalla ja kultaisella (Yle 2019 ikkunateksti) hyllyn päällä.
	_kyltti("Pitkä Taneli", Vector3(0.2, 2.58, -SISA.y), 1.1)
	_kyltti("jo vuodesta 1968", Vector3(0.2, 2.215, -SISA.y + 0.35), 0.27)
	_bear_head(Vector3(5.35, 2.05, -SISA.y))
	S.aseta(self, K.juliste("ELÄVÄÄ MUSIIKKIA", Color(0.62, 0.12, 0.09), Color(1.0, 0.92, 0.6), 0, Vector2(0.56, 0.78)), Vector3(4.3, 1.75, -SISA.y), eteen)
	S.aseta(self, Ravintola.taulu(2, Vector2(0.62, 0.46), DARK_WOOD), Vector3(6.5, 1.95, -SISA.y), eteen)
	S.aseta(self, Ravintola.taulu(1, Vector2(0.62, 0.44), DARK_WOOD), Vector3(7.6, 1.95, -SISA.y), eteen)
	_kello = S.kello(0.17, 640.0, Color(0.6, 0.46, 0.2))
	S.aseta(self, _kello, Vector3(-3.75, 2.05, -SISA.y), eteen)
	# Liitutaulu pylväässä: illan tarjous (Yle 2015: liitutaulu pylväässä).
	S.aseta(self, Ravintola.liitutaulu("TÄNÄÄN", [["Tuoppi", ""], ["Lonkero", ""], ["Kossu", ""], ["Kaffet + pulla", ""]], Vector2(0.56, 0.74), PANEL.lightened(0.15)),
		Vector3(3.8, 1.62, -2.3 + 0.16), eteen)
	# Oikea pääty: pubivisan taulu, kuvia ja naulakko.
	S.aseta(self, Ravintola.liitutaulu("PUBIVISA", [["Joka ilta", "klo 20"], ["Voittajalle", "visajuoma"], ["Mestari", "Kapteeni"]], Vector2(1.15, 0.85), PANEL.lightened(0.15)),
		Vector3(SISA.x, 1.85, -2.0), oik)
	S.aseta(self, Ravintola.taulu(0, Vector2(0.72, 0.48), DARK_WOOD), Vector3(SISA.x, 1.9, -3.75), oik)
	S.aseta(self, K.naulakko(4, Color(0.16, 0.2, 0.18), DARK_WOOD.lightened(0.12)), Vector3(SISA.x, 1.62, 2.85), oik)
	S.aseta(self, S.sahko(1), Vector3(SISA.x, 1.22, 3.42), oik)
	S.aseta(self, S.sammutin(), Vector3(-SISA.x, 0.55, 3.42), vas)
	S.aseta(self, Ravintola.taulu(3, Vector2(0.5, 0.36), DARK_WOOD), Vector3(-SISA.x, 1.9, 2.75), vas)
	for lp: Array in [[Vector3(-3.75, 2.55, -SISA.y), eteen], [Vector3(3.95, 2.5, -SISA.y), eteen], [Vector3(-SISA.x, 2.2, -0.1), vas],
			[Vector3(-SISA.x, 2.3, 3.3), vas], [Vector3(SISA.x, 2.2, 1.85), oik], [Vector3(SISA.x, 2.2, -0.6), oik]]:
		S.aseta(self, K.seinalamppu(1), lp[0], lp[1])


## Baaritiski takaseinällä: tumma puutiski messinkitangolla, hanat, kassakone, jakkarat, pullohylly ja kylmäkaapit.
func _build_tiski() -> void:
	var puu := Color(0.27, 0.155, 0.085)
	S.aseta(self, Ravintola.tiski(7.0, 0.8, 1.1, puu, Color(0.15, 0.085, 0.05)), Vector3(0.2, 0, -4.0))
	var kansi := 1.155
	S.aseta(self, Ravintola.hanat([Color(0.05, 0.05, 0.05), Color(0.85, 0.7, 0.2), Color(0.1, 0.3, 0.6), Color(0.7, 0.1, 0.1), Color(0.9, 0.9, 0.88)], 0.17), Vector3(-0.6, kansi, -4.1))
	S.aseta(self, S.kassakone(), Vector3(2.7, kansi, -4.08), Vector3(0, 0, -1))
	for i in 6:
		S.aseta(self, Ravintola.jakkara(Color(0.38, 0.09, 0.07), 0.82), Vector3(-2.6 + i * 1.1, 0, -3.2))  # viininpunainen nahka
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(1.35, kansi, -3.76), 2)
	Ravintola.tuhkakuppi(e, Vector3(-2.3, kansi, -3.76), 3)
	for i in 8:
		e.lierio(0.047, 0.047, 0.0028, Vector3(0.95 + i * 0.001, kansi + 0.0015 + i * 0.003, -3.85), [Color(0.85, 0.8, 0.65), Color(0.2, 0.3, 0.2)][i % 2], Vector3(0, i * 30, 0), 20)
	# Nakkivartaat lasikuvun alla (Simo Salmisen nakit) ja kahvikupit.
	e.lierio(0.13, 0.13, 0.012, Vector3(-1.7, kansi + 0.006, -4.0), Color(0.5, 0.33, 0.18), Vector3.ZERO, 24)
	for i in 7:
		e.b.add(B.capsule(0.013, 0.1), Transform3D(Basis(Vector3.UP, i * 0.9) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.7 + cos(i * 0.9) * 0.05, kansi + 0.026 + 0.02 * (i / 4), -4.0 + sin(i * 0.9) * 0.05)), Color(0.66, 0.27, 0.15))
	for i in 6:
		Ravintola.kahvikuppi(e, Vector3(-2.75 + (i % 3) * 0.17, kansi, -4.12) + Vector3(0, 0.08 * (i / 3), 0), 60.0, Color(0.96, 0.95, 0.92), false)
	# Merkkilasit roikkumassa hyllyn reunassa ja kellot.
	e.valmis(self, "Tiskitavarat")
	S.osa(self, B.sphere(0.135, 20), Vector3(-1.7, kansi + 0.012, -4.0), K.lasi(Color(0.9, 0.95, 1.0), 0.16)).scale = Vector3(1, 0.95, 1)
	S.aseta(self, Ravintola.takahylly(6.6, [1.45, 1.87], 1.02, 2.17, puu), Vector3(0.2, 0, -SISA.y))
	for shelf in 2:
		var y := 1.45 + shelf * 0.42
		Juomat.baaririvi(self, Vector3(-3.0, y, -SISA.y + 0.17), Vector3(3.4, y, -SISA.y + 0.17), 0.0, 91 + shelf)
	S.aseta(self, Ravintola.alakaappi(3.2, 0.9, 0.3, false, puu), Vector3(-1.5, 0, -SISA.y))
	S.aseta(self, Ravintola.alakaappi(3.2, 0.9, 0.3, true, puu), Vector3(1.9, 0, -SISA.y))


## Pöydät: Kapteenin ikkunapöytä, paperitehtaan porukan pöytä (Teron kädenvääntöpöytä), visapöytä ja pari muuta.
func _build_poydat() -> void:
	var e := S.Era.new()
	for t: Vector3 in [Vector3(-7.0, 0, 1.4), Vector3(-4.2, 0, -1.4), Vector3(1.6, 0, 3.4)]:
		_poyta(t, 0.5, Color(0.27, 0.16, 0.09), e)
	for t: Vector3 in [Vector3(5.2, 0, 0.6), Vector3(-1.6, 0, 1.4)]:  # kädenvääntö ja visa: pöydän keskusta vapaaksi
		_poyta(t)
	_poyta(Vector3(7.75, 0, -3.0), 0.4, Color(0.27, 0.16, 0.09), e)
	_poyta(Vector3(-7.75, 0, -1.6), 0.4, Color(0.27, 0.16, 0.09), e)
	for ch: Array in [[Vector3(-7.8, 0, 1.4), Vector3(1, 0, 0)], [Vector3(-6.2, 0, 1.4), Vector3(-1, 0, 0)], [Vector3(5.2, 0, -0.2), Vector3(0, 0, 1)],
			[Vector3(4.4, 0, 0.6), Vector3(1, 0, 0)], [Vector3(6.0, 0, 0.6), Vector3(-1, 0, 0)], [Vector3(-1.6, 0, 0.6), Vector3(0, 0, 1)],
			[Vector3(-2.4, 0, 1.4), Vector3(1, 0, 0)], [Vector3(-4.2, 0, -0.6), Vector3(0, 0, -1)], [Vector3(-5.0, 0, -1.4), Vector3(1, 0, 0)],
			[Vector3(1.6, 0, 4.2), Vector3(0, 0, -1)], [Vector3(2.4, 0, 3.4), Vector3(-1, 0, 0)]]:  # [paikka, istujan katse]
		_tuoli(ch[0], ch[1])
	# Visan kysymyspaperit riveineen ja kynät.
	for i in 3:
		var p := Vector3(-1.82 + i * 0.22, POYTA_Y + 0.001, 1.3 + 0.02 * (i % 2))
		var kulma := -8.0 + i * 9.0
		e.laatikko(Vector3(0.2, 0.0012, 0.28), p, Color(0.96, 0.95, 0.92), Vector3(0, kulma, 0))
		var k := Basis(Vector3.UP, deg_to_rad(kulma))
		e.laatikko(Vector3(0.1, 0.0004, 0.012), p + k * Vector3(0, 0.001, -0.115), Color(0.55, 0.1, 0.1), Vector3(0, kulma, 0))
		for r in 8:
			e.laatikko(Vector3(0.09 + 0.03 * ((r * 5 + i) % 3), 0.0004, 0.003), p + k * Vector3(-0.015, 0.001, -0.085 + r * 0.026), Color(0.3, 0.3, 0.35), Vector3(0, kulma, 0))
	e.lierio(0.0035, 0.0035, 0.15, Vector3(-1.5, POYTA_Y + 0.005, 1.52), Color(0.9, 0.65, 0.1), Vector3(90, 50, 0), 6)
	# Kapteenin pöydällä Kainuun Sanomat ja kahvikuppi.
	Ravintola.kahvikuppi(e, Vector3(-7.2, POYTA_Y, 1.66), 30.0)
	var leh := Vector3(-6.95, POYTA_Y + 0.003, 1.12)
	var lk := Basis(Vector3.UP, deg_to_rad(80.0))
	e.laatikko(Vector3(0.3, 0.006, 0.4), leh, Color(0.86, 0.85, 0.8), Vector3(0, 80, 0))
	e.laatikko(Vector3(0.26, 0.0006, 0.04), leh + lk * Vector3(0, 0.0032, -0.165), Color(0.12, 0.2, 0.42), Vector3(0, 80, 0))
	e.laatikko(Vector3(0.15, 0.0006, 0.12), leh + lk * Vector3(0.05, 0.0032, -0.05), Color(0.45, 0.46, 0.46), Vector3(0, 80, 0))
	for r in 12:
		for sar in 3:
			if sar == 0 or r > 5:
				e.laatikko(Vector3(0.07, 0.0005, 0.004), leh + lk * Vector3(-0.09 + sar * 0.09, 0.0032, -0.11 + r * 0.024), Color(0.4, 0.4, 0.4), Vector3(0, 80, 0))
	e.valmis(self, "Poytatavarat")


## Takasali: karaoke ja bändi-illat (Yle 2015: "livemusiikin ja karaoken tyyssija"), sama tumma puu ja vinoruutuikkunat.
func _build_takasali() -> void:
	var c := TAKASALI
	var H := TAKASALI_HALF - Vector2(0.1, 0.1)
	var t := Node3D.new()
	t.name = "Takasali"
	t.position = c
	add_child(t)
	S.huone(t, H, TAKA_H, _lankkulattia(), _lautaseina(), {"oikea": [[H.y + 2.85, H.y + 3.95, 0.0, 2.1]]}, DARK_WOOD)
	for q: Array in [[Vector2(-H.x, -H.y), Vector2(H.x, -H.y)], [Vector2(H.x, -H.y), Vector2(H.x, H.y)], [Vector2(-H.x, H.y), Vector2(-H.x, -H.y)]]:
		S.lista(t, q[0], q[1], TAKA_H - 0.13, 0.13, 0.05, DARK_WOOD)
	var vas := Vector3(1, 0, 0)
	var oik := Vector3(-1, 0, 0)
	var eteen := Vector3(0, 0, 1)
	# Vinoruutuikkunat takaseinällä (sisäikkunat saliin), kyltti, julisteet ja kuvat.
	for k in 2:
		S.aseta(t, Ravintola.vinoruutu(1.35, 0.6, DARK_WOOD), Vector3(4.1 + k * 1.75, 1.75, -H.y), eteen)
	S.aseta(t, Ravintola.neon("KARAOKE", Color(1.0, 0.45, 0.75), Vector2(1.7, 0.42), Color(1.0, 0.75, 0.3)), Vector3(-2.2, 2.08, -H.y), eteen)
	S.aseta(t, K.juliste("LAUANTAIN TANSSIT", Color(0.1, 0.14, 0.32), Color(1.0, 0.9, 0.55), 1, Vector2(0.5, 0.7)), Vector3(-4.2, 1.6, -H.y), eteen)
	S.aseta(t, Ravintola.taulu(2, Vector2(0.56, 0.42), DARK_WOOD), Vector3(-5.6, 1.7, -H.y), eteen)
	S.aseta(t, Ravintola.taulu(1, Vector2(0.62, 0.44), DARK_WOOD), Vector3(H.x, 1.75, -2.2), oik)
	S.aseta(t, Ravintola.tikkataulu(), Vector3(H.x, 1.73, 0.4), oik)
	for lp: Array in [[Vector3(-3.4, 1.95, -H.y), eteen], [Vector3(3.15, 2.1, -H.y), eteen], [Vector3(H.x, 2.0, -1.0), oik], [Vector3(H.x, 2.0, 1.8), oik], [Vector3(-H.x, 2.0, -1.6), vas]]:
		S.aseta(t, K.seinalamppu(1), lp[0], lp[1])
	# Kiinteä penkki takaseinällä tiskin ja lavan välissä.
	_seinapenkki(c + Vector3(-3.55, 0, -H.y), 5.6, eteen)
	_poyta(c + Vector3(-4.2, 0, -3.1), 0.4)
	# Pieni tiski takaseinällä: hanat, lasinaluset ja kapeat pullohyllyt baarimikon kummallakin puolella.
	var puu := Color(0.27, 0.155, 0.085)
	S.aseta(t, Ravintola.tiski(3.4, 0.6, 1.1, puu, Color(0.15, 0.085, 0.05)), Vector3(1.5, 0, -3.6))
	S.aseta(t, Ravintola.hanat([Color(0.05, 0.05, 0.05), Color(0.85, 0.7, 0.2), Color(0.1, 0.3, 0.6)], 0.17), Vector3(0.55, 1.155, -3.64))
	for sx: float in [-1.0, 1.0]:
		for y: float in [1.42, 1.8]:
			S.puu(t, Vector3(1.0, 0.03, 0.17), Vector3(1.5 + sx * 0.95, y, -H.y + 0.085), puu.lightened(0.05))
			Juomat.baaririvi(t, Vector3(1.5 + sx * 0.95 - 0.42, y + 0.015, -H.y + 0.09), Vector3(1.5 + sx * 0.95 + 0.42, y + 0.015, -H.y + 0.09), 0.0, 51 + int(y * 10.0) + int(sx))
	# Karaokelava vasemmassa etunurkassa ruutuineen, kaiuttimet lavan reunoilla.
	var sc := STAGE.get_center()
	S.aseta(t, Ravintola.lava(Vector2(STAGE.end.x + H.x, H.y - STAGE.position.y), 0.3, Color(0.17, 0.1, 0.08), false), Vector3((STAGE.end.x - H.x) / 2.0, 0, (H.y + STAGE.position.y) / 2.0))
	S.este(t, Vector3(STAGE.size.x, 0.3, STAGE.size.y), Vector3(sc.x, 0.15, sc.y))
	for sz: float in [STAGE.position.y + 0.3, H.y - 0.3]:
		S.aseta(t, Ravintola.kaiutin(Vector3(0.45, 0.8, 0.4), false), Vector3(STAGE.end.x - 0.35, 0.3, sz), vas)
	S.aseta(t, Ravintola.mikrofoni(1.5, Vector3(0.7, 0, -0.5)), Vector3(-4.9, 0.3, 2.6), oik)
	S.aseta(t, Ravintola.karaokeruutu(Vector2(2.2, 1.2)), Vector3(-H.x, 1.6, 2.6), vas)
	S.aseta(t, Ravintola.valokisko(2.4, [Color(1.0, 0.25, 0.4), Color(0.3, 0.55, 1.0), Color(1.0, 0.8, 0.3), Color(0.35, 1.0, 0.5)]), Vector3(-H.x, 2.38, 2.6), vas)
	_screen = B.label(self, SCREEN_IDLE, Vector3(c.x - H.x + 0.12, 1.6, 2.6), 28, Color(1.0, 0.9, 0.2))
	_screen.rotation.y = PI / 2.0
	Ravintola.karaoketeksti(_screen, Vector2(2.2, 1.2))
	# Pöydät ja tuolit, ovi saliin oikeassa etunurkassa.
	var e := S.Era.new()
	for p: Vector3 in [Vector3(2.4, 0, 2.0), Vector3(0.0, 0, 0.6), Vector3(3.6, 0, -0.8)]:
		_poyta(c + p, 0.5, Color(0.27, 0.16, 0.09), e)
	e.laatikko(Vector3(0.21, 0.012, 0.3), c + Vector3(2.32, POYTA_Y + 0.006, 1.82), Color(0.12, 0.12, 0.3), Vector3(0, 15, 0))  # biisikansio
	e.laatikko(Vector3(0.14, 0.001, 0.03), c + Vector3(2.32, POYTA_Y + 0.0125, 1.78), Color(0.95, 0.85, 0.3), Vector3(0, 15, 0))
	e.valmis(self, "Takasalin pikkutavarat")
	for ch: Array in [[Vector3(3.2, 0, 2.0), oik], [Vector3(2.4, 0, 2.8), Vector3(0, 0, -1)], [Vector3(0.0, 0, 1.4), Vector3(0, 0, -1)], [Vector3(-0.8, 0, 0.6), vas], [Vector3(3.6, 0, 0.0), Vector3(0, 0, -1)]]:
		_tuoli(c + (ch[0] as Vector3), ch[1])
	S.aseta(t, S.ovi(1.1, 2.1, 0, Color(0.24, 0.14, 0.08), DARK_WOOD.lightened(0.05)), Vector3(H.x, 0, 3.4), oik)
	_kyltti("← SALI", c + Vector3(H.x, 2.33, 3.4), 0.5, -PI / 2.0)
	_light(c + Vector3(0.0, 2.2, -1.0), Color(1.0, 0.75, 0.45), 0.75, 8.0)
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
		TAKASALI + Vector3(1.5, 0, -4.17), Vector3(0, 0, 1))
	_takasali.append(_seat({"model": "female", "shirt": Color(0.85, 0.3, 0.6), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
		"hair": "Hair_Long", "hair_color": Color(0.9, 0.75, 0.4), "height": 1.66}, TAKASALI + Vector3(2.4, 0, 2.8), Vector3(0, 0, -1)))
	_takasali.append(_seat(hivis.merged({"hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.25, 0.2), "height": 1.82, "belly": 0.3}),
		TAKASALI + Vector3(0.0, 0, 1.4), Vector3(0, 0, -1)))
	_singer = _seat({"model": "female", "shirt": Color(0.2, 0.55, 0.75), "pants": Color(0.12, 0.12, 0.15), "shoes": Color(0.1, 0.1, 0.1),
		"shoe": "sandaali", "hair": "Hair_Buns", "hair_color": Color(0.85, 0.55, 0.25), "height": 1.64}, TAKASALI + Vector3(3.2, 0, 2.0), Vector3(-1, 0, 0))
	_takasali.append(_singer)
