extends Node3D
## Kajaanin baarit 1999 sisältä (kajaani.gd KAJ_PAIKAT, main.gd KAJ_TISKIT, docs/pelin-sisalto.md "Baarit ja kauppa
## 1999"): Domino (Kauppakatu 30:n kellari), Marilyn (Kauppakatu 21:n yläkerta, tanssiravintola) ja Kympin paikka
## (saman talon 2. kerros, halpa kantapaikka). Yksi skripti, kind valitsee kalustuksen ja väen; main.gd tila
## "in_kbaari". Sisustus on keksitty (kuvia ei löytynyt) muistojen mukaan: Domino halpa ja rähjäinen (märkä lattia,
## rikkinäiset vessanpöntöt, Suomi24 2007–2025) yökerho, jossa soi disko ja jossa varusmiehet käyvät (käyttäjän muisti),
## Kympin paikka baari, jossa tuoppi maksoi 12 mk (pelin hintatasossa 2,00 mk, main.gd KAJ_TISKIT) ja soi iskelmä (käyttäjän muisti), Marilyn tanssipaikka. Musiikki:
## baarimusiikki.gd.
## Asemanbaari on rautatieasemalla (1904): tiski ja odotusnurkka samassa salissa, ovi kadulle ja ovi laiturille (ulos kertoo,
## kummasta lähdettiin). Sisäkuvaa ei löytynyt: talon ikä ja jugend (Nyström) ovat lähteistä, sisustus on keksitty.
## Kävely player_walker.gd:llä ylhäältä kuvattuna (kamera +Z:n puolelta, etuseinä matala). Paikallinen -Z = takaseinä
## ja baaritiski, ovi +X-etunurkassa (portaat kadulle). Tiski, tanssi ja pajatso -> acted (main.gd), muut täällä.

const Ilmeet := preload("res://scripts/ilmeet.gd")
const Baaripelit := preload("res://scripts/baaripelit.gd")
const PajatsoKone := preload("res://scripts/pajatso_kone.gd")
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Juomalasit := preload("res://scripts/juomalasit.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Seat := preload("res://scripts/seat.gd")
const Walker := preload("res://scripts/player_walker.gd")
const Kaarmetanssi := preload("res://scripts/kaarmetanssi.gd")
const MakenKuristus := preload("res://scripts/maken_kuristus.gd")
const Kabinetti := preload("res://scripts/kabinetti.gd")
const Baarimusiikki := preload("res://scripts/baarimusiikki.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Ravintola := preload("res://scripts/ravintola.gd")

const HALF := Vector2(7.5, 4.6)
const SISA := HALF - Vector2(0.1, 0.1)  # seinien sisäpinta
# Päätyseinien ikkunat [z, leveys, korkeus, alareuna]: Dominon kellari-ikkuna ja Marilyn vasemmalla, Kympin paikka oikealla.
const DOMINO_IKKUNA := [0.2, 1.0, 0.42, 1.75]
const MARILYN_IKKUNAT := [[0.2, 1.2, 1.35, 1.05], [2.6, 1.2, 1.35, 1.05]]
const KYMPPI_IKKUNAT := [[-2.6, 1.5, 1.3, 1.2], [1.2, 1.4, 1.3, 1.2]]
const ASEMA_IKKUNAT := [[-2.2, 1.1, 1.8, 0.95], [0.6, 1.1, 1.8, 0.95]]  # Asemanbaari: molemmat päädyt (vasen laiturille, oikea kadulle)
const SEAT_Y := 0.48  # _chair: istuimen yläpinta
const POYTA_Y := 0.775  # pöydän pinta
const TISKI_Y := 1.155  # tiskin pinta
const VAS := Vector3(1, 0, 0)  # seinäesineen etusuunta vasemmalla, oikealla ja takaseinällä
const OIK := Vector3(-1, 0, 0)
const ETEEN := Vector3(0, 0, 1)
const WC_X := HALF.x - 1.0  # Dominon vessan ovi takaseinällä
const NAMES := {"domino": "DOMINO", "marilyn": "MARILYN", "kympin_paikka": "KYMPIN PAIKKA", "titty_twister": "TITTY TWISTER", "asemanbaari": "ASEMANBAARI"}
## Titty Twisterin lava -X-päädyssä ja tanko (tanko_game.gd: origo tangon juuressa lavan pinnalla, yleisö +X:n puolella).
const STAGE := Rect2(-7.5, -3.4, 3.9, 5.6)
const STAGE_Y := 0.4
const POLE := Vector3(-5.6, 0, -0.6)
## Strippari: oma veistetty runko f_strippari (malli B, luo_hahmot.py veisto; docs/suunnitelma-strippari-vartalo.md), kiiltävät
## mustat kolmiobikinit, mustat sandaalit, kultaiset korvarenkaat, rusketus. bust: kosketuksen rintaraja (Elastic.part_limit).
const STRIPPARI_LOOK := {"model": "female", "mpfb_kind": "f_strippari", "shirt": Color(0.05, 0.03, 0.05), "pants": Color(0.05, 0.03, 0.05),
	"shoes": Color(0.05, 0.03, 0.05), "string_bikini": true, "shoe": "sandaali", "glam": true, "glam_hat": false, "bust": 1.8, "bulk": -0.15,
	"skin": Color(1.0, 0.95, 0.9), "hair": "Hair_Long", "hair_color": Color(0.95, 0.84, 0.58), "height": 1.7, "shine": 0.95, "body_hair_amt": 0.0,
	"kuka": "tiffany",  # kasvot ja ilmeet (ilmeet.gd, docs/ilmeet.md): lavalla, kuristuksessa ja kabinetissa
	"kampaus": "permis",  # ysärin permanentti lapaluille (kampaus.gd)
	"kulmat": Color(0.3, 0.2, 0.12), "ripset": Color(0.03, 0.025, 0.025), "silmat": Color(0.2, 0.55, 0.45),
	# Lavameikki: pinkki huulipuna, sininen luomiväri ja pinkit kynnet.
	"meikki": {"huulet": Color(0.9, 0.1, 0.38, 0.95), "luomi": Color(0.14, 0.3, 0.78, 0.7), "kynnet": Color(0.92, 0.12, 0.42, 1.0),
		"kulmat": Color(0.22, 0.14, 0.08, 0.8)},
	"tupsut": true,  # kultaiset nännilaput ja tupsut yläosan alla (tupsut.gd, docs/tupsut.md)
	"tyyli": "viehkea"}  # liiketyyli: keinuva kävely kapealla raiteella ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
const ENTER_LINES := {
	"domino": "No terve. Halpaa kaljaa ja diskoa. Kato jalkoihis, on liukasta.",
	"marilyn": "Iltaa! Tanssilattia on vapaa, ja tiskillä palvellaan.",
	"kympin_paikka": "Päivää. Kympillä saa viis tuoppia. Siitä se nimi.",
	"titty_twister": "Iltaa. Lava on vapaa amatööreille, jos uskallat.",
	"asemanbaari": "Iltaa. Kahvi on tuoretta, ja junaan kerkeää.",
}
const BAR_LINES := {
	"domino": ["Lattia on märkä. Ei se mua haittaa.", "Vessa on taas rikki. Mene ulos, jos on hätä.", "Kalja on halpaa ja disko soi. Mitä muuta sitä tarvii?",
		"Prikaatin pojat tulee aina lomilla. Lattia on niiden jäljiltä tuommonen.",
		"Kellarissa on aina hämärää. Hyvä niin."],
	"marilyn": ["Musiikki alkaa yhdeksältä, mutta jo nyt saa tanssia.", "Narikka on oven vieressä, viis markkaa.",
		"Perjantaina tuolla lattialla ei mahdu kääntymään.", "Drinkkilistalla on talon oma Marilyn."],
	"kympin_paikka": ["Kaks markkaa tuoppi. Kympillä viis, siitä se nimi.", "Telkkarista tulee ravit, jos joku haluaa katsoa.",
		"Täällä soi iskelmä. Diskoon pitää mennä Dominoon.", "Pöydässä istuu samat äijät kuin eilen."],
	"titty_twister": ["Amatööri-ilta joka arki-ilta. Juomarahat jää esiintyjälle.", "Lavalla ei kosketa tanssijaa. Portsari katsoo.",
		"Kuohari on talon hinnalla. Talon hinta on kova.", "Täällä on käyny Oulusta asti porukkaa.",
		"Käärme on Make. Se syö kerran kuussa kanan, ja sitten se nukkuu viikon.", "Älä mene käärmeen eteen. Se ei pure, mutta se tuijottaa."],
	"asemanbaari": ["Kahvi on tuoretta. Munkit tuli aamulla.", "Juna kuuluu tänne ennen ku se näkyy.", "Karaoke alkaa, kun viimeinen juna on mennyt.",
		"Tuolin selkään jää aina jotain. Sateenvarjoja, hattuja, kerran hammasproteesi.", "Laiturille pääsee tuosta vasemmalta."],
}
const PORUKKA_LINES := {
	"domino": ["Aamuja on vielä, mutta ei tänä iltana! Tuoppi on halpa.", "Älä mee vessaan, ei siellä oo yhtään ehjää pönttöä.",
		"Joku heitti lasin seinään eilen. Siitä tuo lommo.", "Laita jukeboksista seuraava, niin tarjoan.", "Domino on paras paikka kautta aikojen. Melkein."],
	"marilyn": ["Tule tanssimaan! Ei täällä ketään katota.", "Me tultiin Sotkamosta asti. Kajaanissa on parempi meno.",
		"Tämä oli ennen Vanha Välskäri. Mummo kävi täällä syömässä.", "DJ soittaa Dr. Albania vielä kerran, lupasi.", "Taksijono on Raatihuoneentorilla, kun lähetään."],
	"kympin_paikka": ["Ennen kympillä sai kymmenen tuoppia. Nyt viis. Kaikki kallistuu.", "Tehtaalla tuli taas lappua. Ei tässä mitään.",
		"Ravit alkaa kohta. Mää pelasin Toto-kuutosen.", "Sampola oli ennen ihan ykkönen. Nyt tää.", "Istu alas, Vaalan poika. Kerro mitä sinne kuuluu."],
	"titty_twister": ["Mene sääkin lavalle! Viime viikolla yks tehtaan äijä kiipes kattoon asti.", "Nimi on jostain leffasta. Siinä oli vampyyrejä.",
		"Älä kerro mun akalle, että olin täällä.", "Juomarahat heitetään lavalle, ei kouraan.", "Tankoon tarttuu paremmin, kun ottaa kossun ensin.",
		"Toi käärme on pidempi ku mää.", "Ootko nähny, kun se käärme kattoo yleisöä? Mää en ainakaan mee eturiviin."],
	"asemanbaari": ["Mää tuun aina tuntia ennen. Ei tarvi juosta.", "Lomat loppu. Yks kahvi vielä, ja sitten kasarmille.", "Oulusta saa vaihdon Helsinkiin. Jos kerkeää.",
		"Tuossa uunissa poltettiin vielä halkoja, kun mää olin poika.", "Täältä lähtee kaikki. Jotku tulee takaisinki."],
}
const DJ_LINES := ["Toive vastaanotettu! Kaikki lattialle!", "Dr. Alban tulee kohta. Ensin tämä.", "Hidas tulee puolenyön jälkeen. Nyt soi:"]
const TV_LINES := ["Telkkari: \"Lähdössä Vermon toinen lähtö, suosikki rata kolme...\"", "Telkkari: \"Ja maalissa Huikari! Kertoimeksi 4,20.\"",
	"Telkkari: \"Ravit jatkuvat mainosten jälkeen.\"", "Telkkari: \"MTV3 Uutiset. Lama hellittää, sanoo valtiovarainministeri.\""]

signal exited  # ulos: "ovi" tai "laituri" (Asemanbaari)
signal acted(kind: String)

var kind := "domino"
var spot := ""
var spots := {}
var active := false
var busy := false
var built := false
var walker: CharacterBody3D
var hint := ""
var ulos := "ovi"  # ovi, josta lähdettiin
var reppu_tuoli: Node3D  # Asemanbaarin tyhjä tuoli, jonka selkään Tiinan reppu jäi (rikos/hyvastit.gd)
var bartender: Node3D
var pajatso: Node3D  # kone, jonka lapseksi pajatso_game.gd lisätään (main.gd)
var _enter_frame := -1
var _people: Array[Node3D] = []
var _seated: Array[Node3D] = []
var _dancers: Array[Node3D] = []
var _tarkennus: Array[Node3D] = []  # jakkaralle istutetut, joiden Pose.sit odottaa paistettavaa verkkoa
var _bubbles := {}
var _lights: Array[OmniLight3D] = []
var _tiles: Array[MeshInstance3D] = []
var _ball: Node3D
var _tv: Label3D
var _tube: OmniLight3D
var _putket: Array = []  # Dominon välkkyvän loisteputken hehkuvat osat
var _ikkunat: Array[Node3D] = []
var _kello: Node3D
var stage_dancer: Node3D  # Titty Twisterin tanssija (piiloon amatööriesityksen ajaksi)
var stage_snake: Node  # tanssijan käärmetanssi (kaarmetanssi.gd)
var bouncer: Node3D
var kuristus: Node  # Maken kuristus: hälytys ja portsari (maken_kuristus.gd)
var kabinetti: Node3D  # Titty Twisterin verhottu nurkkaus (kabinetti.gd, kabinetti_show.gd)
var musiikki: Node  # soittolista (baarimusiikki.gd)
var _chat_t := 6.0
var _t := 0.0


func ensure_built() -> void:
	if built:
		return
	built = true
	spots = {
		"ovi": [Vector3(HALF.x - 1.0, 0, HALF.y - 0.8), {"domino": "[E] Portaat ylös kadulle", "marilyn": "[E] Portaat alas kadulle"}.get(kind, "[E] Ulos kadulle")],
		"tiski": [Vector3(0.0, 0, -HALF.y + 1.9), "[E] Tilaa tiskiltä"],
	}
	match kind:
		"domino":
			spots["jukeboksi"] = [Vector3(-HALF.x + 1.1, 0, -1.8), "[E] Jukeboksi (vaihda biisi)"]
			spots["pajatso"] = [Vector3(HALF.x - 1.1, 0, -1.2), "[E] Pelaa pajatsoa"]
			spots["porukka"] = [Vector3(-2.6, 0, 1.0), "[E] Juttele kantapöydän porukan kanssa"]
		"marilyn":
			spots["tanssi"] = [Vector3(-2.6, 0, 1.0), "[E] Tanssi"]
			spots["dj"] = [Vector3(-HALF.x + 1.4, 0, -2.4), "[E] Pyydä DJ:ltä biisiä"]
			spots["porukka"] = [Vector3(4.0, 0, 0.6), "[E] Juttele sohvaporukan kanssa"]
		"kympin_paikka":
			spots["telkkari"] = [Vector3(3.6, 0, -1.6), "[E] Katso ravit telkkarista"]
			spots["pajatso"] = [Vector3(HALF.x - 1.1, 0, -0.4), "[E] Pelaa pajatsoa"]
			spots["porukka"] = [Vector3(-2.2, 0, 3.2), "[E] Istu kantapöytään juttelemaan"]
		"titty_twister":
			spots["lava"] = [Vector3(STAGE.end.x + 0.7, 0, POLE.z), "[E] Amatööri-ilta: nouse lavalle (tankotanssi)"]
			spots["porukka"] = [Vector3(0.6, 0, 2.6), "[E] Juttele pöydän kanssa"]
		"asemanbaari":
			spots["laituri"] = [Vector3(-HALF.x + 1.0, 0, HALF.y - 0.8), "[E] Laiturille"]
			spots["aikataulu"] = [Vector3(3.7, 0, -HALF.y + 1.2), "[E] Lähtevät junat"]
			spots["porukka"] = [Vector3(1.5, 0, 2.7), "[E] Juttele junan odottajien kanssa"]
	_build_room()
	_build_bar()
	match kind:
		"domino":
			_build_domino()
		"marilyn":
			_build_marilyn()
		"kympin_paikka":
			_build_kympin()
		"titty_twister":
			_build_titty()
		"asemanbaari":
			_build_asema()
	S.yhdista(self)
	_build_people()
	musiikki = Baarimusiikki.new()
	musiikki.kind = kind
	add_child(musiikki)
	if stage_snake != null:
		stage_snake.tahti = musiikki.tahti  # koreografia soivan biisin tahtiin (puolitahti)
	walker = Walker.new()
	walker.alusta = "tile"
	walker.position = spots.ovi[0]
	walker.bounds = [Rect2(-HALF, HALF * 2.0)]
	add_child(walker)


## mista: ovi, josta tullaan ("ovi" tai Asemanbaarin "laituri" vasemmassa päädyssä).
func enter(mista := "ovi") -> void:
	ensure_built()
	ulos = "ovi"
	for who in _bubbles:
		_bubbles[who].text = ""
	active = true
	busy = false
	if kuristus != null and kuristus.halytys:
		kuristus.nollaa(true)
	_enter_frame = Engine.get_process_frames()
	var sisaan := 1.0 if mista == "laituri" else -1.0
	walker.position = (spots[mista][0] as Vector3) + Vector3(sisaan * 0.8, 0, -0.6)
	walker.rotation.y = B.yaw_to(Vector3(sisaan, 0, -0.6))
	walker.activate()
	S.paivita_taivas(_ikkunat, S.kello_min(self))
	if _kello != null:
		S.aseta_kello(_kello, S.kello_min(self))
	var terve: String = ENTER_LINES[kind]
	if get_parent().has_method("kellon_mukaan"):  # main.gd: "Iltaa" päivällä "Päivää"
		terve = get_parent().kellon_mukaan(terve)
	say(bartender, terve)
	musiikki.aloita()
	if stage_snake != null:
		stage_snake.new_show()  # esitys alkaa alusta: yläosa päällä, riisuminen STRIP_AT:n jälkeen


func leave() -> void:
	active = false
	if musiikki != null:
		musiikki.lopeta()
	if kuristus != null and kuristus.halytys:
		kuristus.nollaa(true)
	if walker != null:
		walker.nouse()
		walker.controls_enabled = false


func block_interact() -> void:
	_enter_frame = Engine.get_process_frames()


func say(who: Node3D, text: String, t := 3.6) -> void:
	if not _bubbles.has(who):
		return
	var b: Label3D = _bubbles[who]
	b.text = text
	b.set_meta("t", t)
	Ilmeet.repliikki(who, text)  # kasvot (tanssija): suu liikkuu ja ilme repliikistä
	if not _dancers.has(who):
		who.play("Sitting_Talking" if who.has_meta("sitting") else "Idle_Talking", 0.3)


func bartender_say(text: String) -> void:
	say(bartender, text)


func _process(delta: float) -> void:
	if not built:
		return
	_t += delta
	_tarkenna_istujat()
	for who in _bubbles:
		var b: Label3D = _bubbles[who]
		if b.text == "":
			continue
		var left: float = b.get_meta("t") - delta
		b.set_meta("t", left)
		if left <= 0.0:
			b.text = ""
			if not _dancers.has(who):
				who.play("Sitting_Idle" if who.has_meta("sitting") else "Idle", 0.3)
	_animate(delta)
	if active and not busy and walker.istuu:  # kantapöydässä: porukka juttelee vuorotellen
		hint = "[E] Nouse ylös"
		_chat_t -= delta
		if _chat_t <= 0.0:
			_chat_t = 5.0
			say(_seated.pick_random(), PORUKKA_LINES[kind].pick_random(), 4.0)
		return
	if not active or busy or not walker.controls_enabled:
		hint = ""
		return
	_chat_t -= delta if kuristus == null or not kuristus.halytys else 0.0  # hälytyksen aikana vain maken_kuristus.gd:n huudot
	if _chat_t <= 0.0:
		_chat_t = randf_range(9.0, 16.0)
		if randf() < 0.3:
			say(bartender, BAR_LINES[kind].pick_random())
		elif not _seated.is_empty():
			say(_seated.pick_random(), PORUKKA_LINES[kind].pick_random())
	var p := walker.position
	var best := ""
	var bd := 1.4
	for id in spots:
		var d := Vector2(p.x - spots[id][0].x, p.z - spots[id][0].z).length()
		if d < bd:
			bd = d
			best = id
	spot = best
	hint = "" if best == "" else spots[best][1]
	if best == "" or not Input.is_action_just_pressed("interact") or Engine.get_process_frames() == _enter_frame:
		return
	block_interact()
	match best:
		"ovi", "laituri":
			ulos = best
			exited.emit()
		"porukka":
			if not _seated.is_empty():
				say(_seated.pick_random(), PORUKKA_LINES[kind].pick_random(), 4.0)
			if _oma_tuoli != null:
				_istu_poytaan()
		"jukeboksi":
			Sfx.play("coin", -6.0)
			musiikki.seuraava()
			say(_seated[0] if not _seated.is_empty() else bartender, "♪ %s ♪" % musiikki.nimi(), 5.0)
		"dj":
			musiikki.seuraava()
			say(_people[0], "%s ♪ %s ♪" % [DJ_LINES.pick_random(), musiikki.nimi()], 5.0)
		"telkkari":
			_tv.text = TV_LINES.pick_random().trim_prefix("Telkkari: ").replace("\"", "")
			say(_seated[0] if not _seated.is_empty() else bartender, "Hiljaa, nyt lähetään!", 3.0)
		_:
			acted.emit(best)


var _oma_tuoli: Node3D  # Kympin paikan kantapöydän vapaa tuoli


## Pelaaja istuu kantapöydän vapaalle tuolille (V-755: ennen vihje lupasi istua, mutta pelaaja jäi seisomaan).
func _istu_poytaan() -> void:
	var tuoli := _oma_tuoli
	if not walker.nousi.is_connected(block_interact):
		walker.nousi.connect(block_interact)
	_chat_t = 5.0
	walker.istu(tuoli.position + Vector3(0, SEAT_Y, 0), Vector3(0, 0, -1), [Vector3(-0.75, 2.05, 3.6), Vector3(-2.75, 0.95, 1.75)],
		func(ch: Node3D) -> void: Pose.sit(ch, tuoli, Pose.SUORA))


## Valot ja tanssilattia: loisteputken välke Dominossa, värivalot ja peilipallo Marilynissa.
func _animate(delta: float) -> void:
	if _tube != null:
		var pimea := fmod(_t, 7.3) < 0.12 or (fmod(_t, 7.3) > 0.3 and fmod(_t, 7.3) < 0.38)
		_tube.light_energy = 0.3 if pimea else 1.15
		for q: MeshInstance3D in _putket:
			q.visible = not pimea
	for i in _tiles.size():
		var on := int(_t * 2.0 + i * 3) % 5 < 2
		var base: Color = _tiles[i].get_meta("col")
		(_tiles[i].material_override as StandardMaterial3D).albedo_color = base if on else base.darkened(0.7)
	for i in _lights.size():
		_lights[i].light_energy = 0.7 + 0.6 * maxf(sin(_t * 2.2 + i * 2.1), 0.0)
	if _ball != null:
		_ball.rotation.y += delta * 0.8


# --- Rakennus ---------------------------------------------------------------------

func _wall_h() -> float:
	return {"domino": 2.5, "asemanbaari": 3.4}.get(kind, 3.0)


## Päätyseinän ikkunan [z, leveys, korkeus, alareuna] aukko S.huone-muodossa.
func _ikkuna_aukko(q: Array) -> Array:
	return [SISA.y + q[0] - q[1] / 2.0, SISA.y + q[0] + q[1] / 2.0, q[3], q[3] + q[2]]


## Kuori: lattia, seinät, listat ja ovi portaisiin +X-etunurkassa. Etuseinä matala (kamera). Dominossa lisäksi vessan ovi.
func _build_room() -> void:
	var wh := _wall_h()
	var tumma := Color(0.12, 0.08, 0.06)
	var lattia: ShaderMaterial
	var seina: ShaderMaterial
	var lista := tumma
	match kind:
		"domino":  # kellari: maalattu tiili ja kulunut ruutumuovimatto
			lattia = K.lattia(4, Color(0.4, 0.36, 0.3), Color(0.13, 0.12, 0.11), 0.5)
			seina = K.tapetti(Color(0.42, 0.24, 0.17), Color(0.33, 0.18, 0.13), Color(0.27, 0.2, 0.16), 5, 0.26, 0.8, 1.05, Color(0.13, 0.12, 0.12))
		"marilyn":  # tanssiravintola: viininpunainen kuviotapetti, tumma paneeli ja kokolattiamatto kultapistein
			lattia = K.lattia(7, Color(0.24, 0.05, 0.1), Color(0.6, 0.44, 0.18), 0.5)
			seina = K.tapetti(Color(0.36, 0.05, 0.1), Color(0.5, 0.17, 0.14), Color(0.62, 0.42, 0.18), 1, 0.4, 0.15, 1.0, Color(0.12, 0.06, 0.05))
			seina.set_shader_parameter("paneeli_laji", 1.0)
			lista = Color(0.1, 0.05, 0.045)
		"kympin_paikka":  # kantapaikka: tupakan kellastama maali, puupaneeli ja lakattu lankku
			lattia = K.lattia(6, Color(0.5, 0.35, 0.21), Color(0.39, 0.26, 0.15), 0.18)
			seina = K.tapetti(Color(0.79, 0.7, 0.5), Color(0.74, 0.64, 0.43), Color(0.68, 0.57, 0.37), 3, 0.3, 0.8, 1.15, Color(0.42, 0.25, 0.13))
			seina.set_shader_parameter("paneeli_laji", 1.0)
			lista = Color(0.3, 0.18, 0.1)
		"asemanbaari":  # aseman sali: ruutulaatta, vihreäksi maalattu lautapaneeli, kellertävä rappaus ja tummat puulistat
			lattia = K.lattia(4, Color(0.7, 0.66, 0.56), Color(0.3, 0.36, 0.33), 0.33)
			seina = K.tapetti(Color(0.85, 0.79, 0.62), Color(0.82, 0.76, 0.58), Color(0.79, 0.72, 0.54), 3, 0.3, 0.35, 1.25, Color(0.3, 0.4, 0.34))
			seina.set_shader_parameter("paneeli_laji", 1.0)
			lista = Color(0.27, 0.17, 0.1)
		_:  # Titty Twister: musta puulattia ja tummanpunainen kuviotapetti
			lattia = K.lattia(6, Color(0.13, 0.09, 0.1), Color(0.09, 0.06, 0.07), 0.2)
			seina = K.tapetti(Color(0.27, 0.025, 0.06), Color(0.4, 0.05, 0.1), Color(0.42, 0.14, 0.12), 1, 0.45, 0.2, 1.0, Color(0.06, 0.045, 0.05))
			seina.set_shader_parameter("paneeli_laji", 1.0)
			lista = Color(0.07, 0.05, 0.055)
	var oz := HALF.y - 0.8
	var aukot := {"oikea": [[SISA.y + oz - 0.5, SISA.y + oz + 0.5, 0.0, 2.1]]}
	if kind == "domino":
		aukot["taka"] = [[SISA.x + WC_X - 0.45, SISA.x + WC_X + 0.45, 0.0, 2.0]]
		aukot["vasen"] = [_ikkuna_aukko(DOMINO_IKKUNA)]
	elif kind == "marilyn":
		aukot["vasen"] = MARILYN_IKKUNAT.map(_ikkuna_aukko)
	elif kind == "kympin_paikka":
		aukot["oikea"] = KYMPPI_IKKUNAT.map(_ikkuna_aukko) + aukot["oikea"]
		aukot["taka"] = [[SISA.x + 6.4 - 0.425, SISA.x + 6.4 + 0.425, 0.0, 2.05]]
	elif kind == "asemanbaari":  # ovet kadulle ja laiturille, korkeat ikkunat molemmissa päädyissä
		aukot["oikea"] = ASEMA_IKKUNAT.map(_ikkuna_aukko) + aukot["oikea"]
		aukot["vasen"] = aukot["oikea"]
	S.huone(self, SISA, wh, lattia, seina, aukot, lista)
	S.katto(self, SISA, Vector3(0, wh, 0), Color(0.3, 0.27, 0.24) if kind != "domino" else Color(0.62, 0.61, 0.58))
	if kind != "domino":  # kattolista
		for q: Array in [[Vector2(-SISA.x, -SISA.y), Vector2(SISA.x, -SISA.y)], [Vector2(SISA.x, -SISA.y), Vector2(SISA.x, SISA.y)],
				[Vector2(-SISA.x, SISA.y), Vector2(-SISA.x, -SISA.y)]]:
			S.lista(self, q[0], q[1], wh - 0.13, 0.13, 0.05, lista)
	var ovi_c: Color = {"domino": Color(0.3, 0.3, 0.29), "kympin_paikka": Color(0.4, 0.24, 0.13)}.get(kind, Color(0.16, 0.1, 0.08))
	if kind == "asemanbaari":  # lasiovet
		ovi_c = Color(0.3, 0.19, 0.11)
		S.aseta(self, S.ovi(1.0, 2.1, 2, ovi_c, ovi_c.darkened(0.2)), Vector3(-SISA.x, 0, oz), VAS)
		S.aseta(self, S.poistumiskyltti("LAITURILLE"), Vector3(-SISA.x, 2.36, oz), VAS)
		S.aseta(self, S.kuramatto(Vector2(1.1, 0.7)), Vector3(-SISA.x + 0.45, 0, oz), VAS)
	S.aseta(self, S.ovi(1.0, 2.1, 2 if kind == "asemanbaari" else 0, ovi_c, ovi_c.darkened(0.25)), Vector3(SISA.x, 0, oz), OIK)
	S.aseta(self, S.poistumiskyltti("ULOS"), Vector3(SISA.x, 2.33, oz), OIK)
	S.aseta(self, S.kuramatto(Vector2(1.1, 0.7)), Vector3(SISA.x - 0.45, 0, oz), OIK)
	S.aseta(self, S.sammutin(), Vector3(SISA.x, 0.55, oz - 0.78), OIK)


## Kyltti seinän pintaan: teksti piirretään isolla fontilla ja levy pienennetään, jotta pieni kyltti on terävä.
func _kyltti(teksti: String, p: Vector3, skaala: float, pohja: Color, vari: Color, etu := ETEEN, reuna := Color(-1, 0, 0)) -> Node3D:
	var n := B.sign_plate(self, teksti, pohja, vari, 0.0, 60, vari.darkened(0.35) if reuna.r < 0.0 else reuna,
		{"domino": "lihava", "marilyn": "neon", "kympin_paikka": "cooper", "titty_twister": "neon", "asemanbaari": "funkis"}[kind] if teksti == NAMES[kind] else "virallinen",
		{"laji": Kyltit.AKRYYLI, "ruuvit": 0.0, "hehku": 0.8} if teksti == NAMES[kind] else {"ruuvit": 0.0, "kuluma": 0.4})
	Kyltit.skaalaa(n, skaala)
	n.rotation.y = atan2(etu.x, etu.z)
	n.position = p + etu * 0.018 * skaala
	return n


## Baaritiski takaseinällä: tiski, hanat, kassa, jakkarat, pullohylly peileineen, kylmäkaapit ja baarin nimikyltti.
func _build_bar() -> void:
	var wood: Color = {"domino": Color(0.2, 0.13, 0.09), "marilyn": Color(0.16, 0.07, 0.06), "kympin_paikka": Color(0.42, 0.25, 0.13), "titty_twister": Color(0.08, 0.05, 0.055), "asemanbaari": Color(0.34, 0.21, 0.12)}[kind]
	var top: Color = {"domino": Color(0.17, 0.15, 0.14), "marilyn": Color(0.1, 0.05, 0.045), "kympin_paikka": Color(0.5, 0.33, 0.19), "titty_twister": Color(0.05, 0.035, 0.04), "asemanbaari": Color(0.45, 0.29, 0.17)}[kind]
	var nahka: Color = {"domino": Color(0.09, 0.09, 0.1), "marilyn": Color(0.55, 0.06, 0.12), "kympin_paikka": Color(0.3, 0.16, 0.09), "titty_twister": Color(0.42, 0.03, 0.08), "asemanbaari": Color(0.15, 0.28, 0.21)}[kind]
	var kahvila := kind in ["kympin_paikka", "asemanbaari"]  # kahvinkeitin ja kupit tiskillä
	var cz := -HALF.y + 1.15  # tiskin etureuna z -3,1; baarimikko (z -4,05) mahtuu tiskin ja hyllyn väliin
	S.aseta(self, Ravintola.tiski(6.0, 0.62, 1.1, wood, top, kind != "domino"), Vector3(0, 0, cz))
	S.aseta(self, Ravintola.hanat([Color(0.1, 0.3, 0.7), Color(0.85, 0.7, 0.2), Color(0.75, 0.1, 0.1), Color(0.1, 0.45, 0.2)], 0.17), Vector3(-0.75, TISKI_Y, cz - 0.06))
	S.aseta(self, S.kassakone(Color(0.32, 0.32, 0.33) if not kahvila else Color(0.83, 0.81, 0.75)), Vector3(1.85, TISKI_Y, cz - 0.05), Vector3(0, 0, -1))
	for i in 5:
		S.aseta(self, Ravintola.jakkara(nahka, 0.8), Vector3(-2.4 + i * 1.2, 0, cz + 0.72))
	var e := S.Era.new()
	Ravintola.tuhkakuppi(e, Vector3(0.45, TISKI_Y, cz + 0.17), 2)
	Ravintola.tuhkakuppi(e, Vector3(-2.0, TISKI_Y, cz + 0.17), 5)
	for i in 7:  # lasinaluset
		e.lierio(0.047, 0.047, 0.0028, Vector3(0.15 + i * 0.001, TISKI_Y + 0.0015 + i * 0.003, cz + 0.12), [Color(0.85, 0.8, 0.65), Color(0.45, 0.1, 0.1)][i % 2], Vector3(0, i * 30, 0), 20)
	e.laatikko(Vector3(0.13, 0.09, 0.09), Vector3(2.55, TISKI_Y + 0.045, cz + 0.02), Color(0.2, 0.2, 0.21))  # servietit
	e.laatikko(Vector3(0.1, 0.035, 0.07), Vector3(2.55, TISKI_Y + 0.1, cz + 0.02), Color(0.93, 0.92, 0.89))
	if kahvila:
		S.aseta(self, K.kahvinkeitin(), Vector3(-2.65, TISKI_Y, cz - 0.05))
		for i in 4:
			Ravintola.kahvikuppi(e, Vector3(-2.3 + (i % 2) * 0.17, TISKI_Y + 0.08 * (i / 2), cz - 0.08), 60.0, Color(0.96, 0.95, 0.92), false)
		if kind == "asemanbaari":  # munkit kuvun alla ja pahvimukit junaan
			Ravintola.munkkikupu(self, e, Vector3(-1.5, TISKI_Y, cz - 0.02))
			for i in 2:
				for k in 9 - i * 3:
					e.lierio(0.04, 0.032, 0.05, Vector3(1.08 + i * 0.1, TISKI_Y + 0.025 + k * 0.013, cz - 0.05), Color(0.96, 0.95, 0.92), Vector3.ZERO, 16)
	else:  # laseja nurin pyyhkeellä
		e.laatikko(Vector3(0.6, 0.006, 0.26), Vector3(-2.5, TISKI_Y + 0.003, cz - 0.06), Color(0.82, 0.82, 0.8))
	e.valmis(self, "Tiskitavarat")
	if not kahvila:
		for i in 8:
			var lasi := S.osa(self, B.cyl(0.028, 0.034, 0.12, 14), Vector3(-2.74 + (i % 4) * 0.13, TISKI_Y + 0.066, cz - 0.12 + (i / 4) * 0.12), K.lasi(Color(0.85, 0.92, 1.0), 0.28))
			lasi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Pullohylly (syvyys 0,2 m: baarimikon hartiat mahtuvat eteen) ja alakaapit.
	var yla := 2.03 if kind == "domino" else 2.24
	var tasot := [1.36, 1.7] if kind == "domino" else [1.42, 1.84]
	S.aseta(self, Ravintola.takahylly(5.9, tasot, 1.0, yla, wood, 0.22), Vector3(0, 0, -SISA.y))
	for shelf in 2:
		Juomat.baaririvi(self, Vector3(-2.8, tasot[shelf], -SISA.y + 0.12), Vector3(2.8, tasot[shelf], -SISA.y + 0.12), 0.0, hash(kind) % 1000 + shelf)
	S.aseta(self, Ravintola.alakaappi(3.0, 0.9, 0.24, true, wood), Vector3(-1.5, 0, -SISA.y))
	S.aseta(self, Ravintola.alakaappi(2.9, 0.9, 0.24, false, wood), Vector3(1.45, 0, -SISA.y))
	var bg: Color = {"domino": Color(0.08, 0.08, 0.1), "marilyn": Color(0.1, 0.04, 0.07), "kympin_paikka": Color(0.96, 0.9, 0.55), "titty_twister": Color(0.08, 0.02, 0.06), "asemanbaari": Color(0.5, 0.12, 0.1)}[kind]
	var fg: Color = {"domino": Color(0.98, 0.85, 0.35), "marilyn": Color(1.0, 0.45, 0.75), "kympin_paikka": Color(0.6, 0.08, 0.06), "titty_twister": Color(1.0, 0.25, 0.45), "asemanbaari": Color(1.0, 0.92, 0.7)}[kind]
	match kind:
		"marilyn":
			S.aseta(self, Ravintola.neon(NAMES[kind], fg, Vector2(1.9, 0.42), Color(1.0, 0.8, 0.45)), Vector3(0, 2.6, -SISA.y), ETEEN)
			for sx: float in [-1.0, 1.0]:  # hehkulamppurivit kyltin sivuilla
				for i in 7:
					S.osa(self, B.sphere(0.028, 12), Vector3(sx * (1.15 + i * 0.27), 2.6, -SISA.y + 0.05), K.hehku(Color(1.0, 0.85, 0.55), 2.2))
					S.osa(self, B.cyl(0.02, 0.024, 0.03, 10), Vector3(sx * (1.15 + i * 0.27), 2.6, -SISA.y + 0.015), Ravintola.messinki(), Vector3(90, 0, 0))
		"titty_twister":
			S.aseta(self, Ravintola.neon(NAMES[kind], fg, Vector2(2.7, 0.42), Color(0.6, 0.3, 1.0)), Vector3(0, 2.6, -SISA.y), ETEEN)
		"domino":
			_kyltti(NAMES[kind], Vector3(0, 2.3, -SISA.y), 0.62, bg, fg)
			for sx: float in [-1.0, 1.0]:  # dominopalat kyltin vieressä
				var pala := Node3D.new()
				S.aseta(self, pala, Vector3(sx * 0.95, 2.3, -SISA.y), ETEEN)
				S.laatikko(pala, Vector3(0.42, 0.21, 0.025), Vector3(0, 0, 0.0125), K.emali(Color(0.92, 0.9, 0.83)))
				S.laatikko(pala, Vector3(0.008, 0.17, 0.003), Vector3(0, 0, 0.026), Ravintola.musta())
				for q: Vector2 in ([Vector2(-0.16, 0.055), Vector2(-0.105, 0.0), Vector2(-0.05, -0.055), Vector2(0.05, 0.055), Vector2(0.16, 0.055), Vector2(0.05, -0.055), Vector2(0.16, -0.055), Vector2(0.105, 0.0)]
						if sx < 0.0 else [Vector2(-0.105, 0.0), Vector2(0.05, 0.055), Vector2(0.16, -0.055)]):
					S.osa(pala, B.cyl(0.018, 0.018, 0.003, 14), Vector3(q.x, q.y, 0.026), Ravintola.musta(), Vector3(90, 0, 0))
		_:
			_kyltti(NAMES[kind], Vector3(0, 2.62, -SISA.y), 0.85, bg, fg)


## Pyöreä pöytä lasin ja tuhkakupin kanssa. Törmäys säteen r lieriö.
func _table(at: Vector3, r := 0.5, col := Color(0.3, 0.18, 0.1)) -> void:
	S.aseta(self, Ravintola.poyta(r - 0.045, POYTA_Y, col), at)  # väljyyttä: istujan käsivarret pöydän reunalla
	var e := S.Era.new()
	if kind == "asemanbaari" and at.x > -4.0:  # asemalla juodaan kahvia, vain reunapöydässä on tuoppi
		Ravintola.kahvikuppi(e, at + Vector3(0.17, POYTA_Y, 0.12), 40.0 + at.x * 30.0)
		if at.x < 0.0:  # Tiinan ja Jussin pöytä: toinenkin kuppi, tyhjä
			Ravintola.kahvikuppi(e, at + Vector3(-0.2, POYTA_Y, 0.16), 160.0, Color(0.96, 0.95, 0.92), false)
	else:
		var lasi := Juomalasit.poytaan(roundi(at.x * 3.0 + at.z * 5.0), kind == "marilyn")
		lasi.position = at + Vector3(0.15, POYTA_Y, 0.1)
		add_child(lasi)
	Ravintola.tuhkakuppi(e, at + Vector3(-0.15, POYTA_Y, -0.1), roundi(at.x * 7.0 + at.z))
	for i in 2:  # lasinaluset
		e.lierio(0.047, 0.047, 0.0028, at + Vector3(0.02 - i * 0.12, POYTA_Y + 0.0015, 0.16 + i * 0.05), [Color(0.85, 0.8, 0.65), Color(0.45, 0.1, 0.1)][i], Vector3.ZERO, 20)
	if kind in ["marilyn", "titty_twister"]:  # pöytälyhty
		e.lierio(0.036, 0.03, 0.05, at + Vector3(-0.03, POYTA_Y + 0.025, -0.02), Color(0.12, 0.08, 0.08), Vector3.ZERO, 16)
		var liekki := S.osa(self, B.cyl(0.03, 0.034, 0.05, 16), at + Vector3(-0.03, POYTA_Y + 0.075, -0.02), K.hehku(Color(1.0, 0.4, 0.2), 1.8))
		liekki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.valmis(self, "Poytatavarat")


## Tuoli solmuna paikassa at; -Z = istujan etupuoli (face). Seat.spot: istuimen yläpinta SEAT_Y, kappaleina istuin, jalat,
## selkänoja ja pöytä (table = pöydän juuri baarin avaruudessa, INF = ei pöytää), joten Pose.sit pitää jalat ja kädet niiden
## ulkopuolella ja läpimenotesti (Seat.registry) löytää istumapaikan. Näkyvä tuoli on ravintola.gd tuoli (etu +Z).
func _chair(at: Vector3, col := Color(0.35, 0.2, 0.12), face := Vector3(0, 0, -1), table := Vector3.INF, table_r := 0.5) -> Node3D:
	var root := Node3D.new()
	root.name = "Tuoli"
	root.position = at
	root.rotation.y = B.yaw_to(face)
	add_child(root)
	var puinen := kind in ["kympin_paikka", "asemanbaari"]
	S.aseta(root, Ravintola.tuoli(0 if puinen else 1, Color(0.4, 0.24, 0.13) if puinen else Color(0.13, 0.09, 0.08), col, kind == "domino"), Vector3.ZERO, Vector3(0, 0, -1))
	# Kappaleet yksinkertaisina muotoina. Pehmuste joustaa: istujan pakarat ja reidet painuvat siihen (Pose.sit:
	# Contact.settle_seat painaa pakaraa pintaan Elastic.sink("pakara") verran, n. 3–4 cm), joten läpimenotarkistus
	# (Asento.solids) sallii 2 cm:n painuman; syvempi on vika.
	var malli := Node3D.new()
	B.mesh(malli, B.boxm(Vector3(0.43, 0.025, 0.42)), Vector3(0, SEAT_Y - 0.0525, 0), col)
	var tyyny := B.mesh(malli, B.boxm(Vector3(0.41, 0.04, 0.41)), Vector3(0, SEAT_Y - 0.02, 0), col)
	tyyny.set_meta("pehmea", 0.02)
	for dx: float in [-0.18, 0.18]:
		for dz: float in [-0.2, 0.18]:
			B.mesh(malli, B.cyl(0.02, 0.02, 0.45, 6), Vector3(dx, 0.22, dz), col)
	var solids := Seat.collect(malli)
	malli.free()
	if table != Vector3.INF:  # pöydän kansi ja jalka (_table) tuolin avaruudessa
		var inv := root.transform.affine_inverse()
		solids.append([inv * Transform3D(Basis.IDENTITY, table + Vector3(0, 0.75, 0)), "cyl", Vector3(table_r, 0.05, 0)])
		solids.append([inv * Transform3D(Basis.IDENTITY, table + Vector3(0, 0.37, 0)), "cyl", Vector3(0.06, 0.75, 0)])
	Seat.spot(root, {"seat": Vector3(0, SEAT_Y, 0), "front": Vector3(0, 0, -1), "ground": 0.0, "width": 0.45, "depth": 0.45,
		"solids": solids})
	return root


func _light(at: Vector3, col: Color, energy := 0.8, rng := 8.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.omni_range = rng
	l.light_energy = energy
	l.light_color = col
	l.light_specular = 0.25  # lakattu lattia: ei valopilkkuja joka lampusta
	add_child(l)
	return l


## Pöytä ja tuolit sen ympärillä: palauttaa istujille [paikka, katse, tuoli]. Katse on pöytää kohti tai, jos face_to
## on annettu, sitä pistettä kohti (Titty Twister: lavan tanko); tuoli käännetään katseen suuntaan.
func _table_set(at: Vector3, dirs: Array, col := Color(0.3, 0.18, 0.1), chair_col := Color(0.35, 0.2, 0.12), face_to := Vector3.INF) -> Array:
	_table(at, 0.5, col)
	var out := []
	for d: Vector3 in dirs:
		var cp := at + d * 0.86  # reisillä lepäävät kädet mahtuvat pöydän reunan ja vatsan väliin
		var face := -d if face_to == Vector3.INF else ((face_to - cp) * Vector3(1, 0, 1)).normalized()
		out.append([cp, face, _chair(cp, chair_col, face, at)])
	return out


func _lamput(paikat: Array, laji := 1) -> void:  # [paikka, etu]
	for q: Array in paikat:
		S.aseta(self, K.seinalamppu(laji), q[0], q[1])


func _build_domino() -> void:
	# Jukeboksi -X-seinällä.
	var jb := Vector3(-HALF.x + 0.45, 0, -1.8)
	var kone := Baaripelit.jukeboksi(self, "JUKEBOX")
	kone.position = jb - Vector3(0.35, 0, 0)
	kone.rotation.y = PI / 2.0
	_lights.append(_light(jb + Vector3(0.8, 1.4, 0), Color(1.0, 0.55, 0.2), 0.7, 3.5))
	# Pajatso +X-seinällä.
	_pajatso(Vector3(HALF.x - 0.35, 0, -1.2))
	# Vessan ovi takanurkassa: "EPÄKUNNOSSA"-lappu teipattuna, sanko ja moppi vieressä.
	S.aseta(self, S.ovi(0.9, 2.0, 0, Color(0.34, 0.39, 0.34), Color(0.24, 0.27, 0.24)), Vector3(WC_X, 0, -SISA.y))
	_kyltti("WC", Vector3(WC_X, 2.2, -SISA.y), 0.35, Color(0.95, 0.95, 0.93), Color(0.1, 0.1, 0.1))
	var lappu := _kyltti("EPÄKUNNOSSA", Vector3(WC_X, 1.5, -SISA.y + 0.01), 0.2, Color(0.95, 0.94, 0.86), Color(0.75, 0.1, 0.1), ETEEN, Color(0.88, 0.87, 0.8))
	lappu.rotation.z = 0.12
	_sanko(Vector3(5.6, 0, -SISA.y + 0.26))
	# Putket kellarin takaseinällä ja vasemmalla: viemäri ja lämpöputki kannakkeineen.
	var wh := _wall_h()
	var harmaa := K.emali(Color(0.42, 0.42, 0.4))
	var kupari := K.emali(Color(0.5, 0.27, 0.18))
	K.putki(self, Vector3(-SISA.x, wh - 0.06, -SISA.y + 0.12), Vector3(SISA.x, wh - 0.06, -SISA.y + 0.12), 0.055, harmaa, 14)
	K.putki(self, Vector3(-SISA.x + 0.12, wh - 0.09, -SISA.y), Vector3(-SISA.x + 0.12, wh - 0.09, SISA.y), 0.045, kupari, 12)
	K.putki(self, Vector3(-SISA.x + 0.1, 0.0, -SISA.y + 0.1), Vector3(-SISA.x + 0.1, wh - 0.06, -SISA.y + 0.1), 0.055, harmaa, 14)
	for x: float in [-6.2, -4.1, 4.1, 6.2]:
		S.osa(self, B.cyl(0.066, 0.066, 0.05, 14), Vector3(x, wh - 0.06, -SISA.y + 0.12), harmaa, Vector3(0, 0, 90))
		S.laatikko(self, Vector3(0.03, 0.03, 0.1), Vector3(x, wh - 0.06, -SISA.y + 0.05), harmaa)
	for z: float in [-3.0, -0.4, 2.2]:
		S.laatikko(self, Vector3(0.1, 0.03, 0.03), Vector3(-SISA.x + 0.05, wh - 0.09, z), kupari)
	# Kellarin ikkuna katutasossa (pieni ja korkealla), seinäpenkki teipattuine vinyyleineen, julisteita ja tikkataulu.
	var ikk := S.ikkuna(1.0, 0.42, 2, 1, Color(0.62, 0.6, 0.55))
	_ikkunat.append(ikk)
	S.aseta(self, ikk, Vector3(-SISA.x, 1.75, 0.2), VAS)
	S.aseta(self, Ravintola.seinapenkki(2.4, Color(0.1, 0.1, 0.11), Color(0.17, 0.11, 0.08), 1.0), Vector3(-SISA.x, 0, 2.6), VAS)
	S.laatikko(self, Vector3(0.1, 0.003, 0.3), Vector3(-SISA.x + 0.34, 0.4815, 2.2), K.emali(Color(0.5, 0.5, 0.51)), Vector3(0, 14, 0))
	S.aseta(self, K.juliste("DISKO JOKA ILTA", Color(0.1, 0.07, 0.22), Color(1.0, 0.85, 0.3), 0), Vector3(-SISA.x, 1.55, 1.75), VAS)
	S.aseta(self, K.juliste("BÄNDI-ILTA", Color(0.75, 0.68, 0.5), Color(0.95, 0.9, 0.8), 0, Vector2(0.42, 0.6)), Vector3(-SISA.x, 1.6, 3.15), VAS)
	S.aseta(self, Ravintola.liitutaulu("HALPA TUOPPI", [["Tuoppi", ""], ["Lonkero", ""], ["Paukku", ""]], Vector2(0.66, 0.78), Color(0.2, 0.13, 0.09)), Vector3(-4.35, 1.6, -SISA.y), ETEEN)
	S.aseta(self, Ravintola.taulu(1, Vector2(0.5, 0.36), Color(0.15, 0.1, 0.08)), Vector3(-5.6, 1.65, -SISA.y), ETEEN)
	S.aseta(self, K.juliste("LEIJONAT 1995", Color(0.93, 0.93, 0.95), Color(0.95, 0.9, 0.4), 1, Vector2(0.46, 0.66)), Vector3(4.35, 1.6, -SISA.y), ETEEN)
	S.aseta(self, Ravintola.tikkataulu(), Vector3(SISA.x, 1.73, 0.7), OIK)
	S.aseta(self, S.sahko(1), Vector3(SISA.x, 1.25, 3.05), OIK)
	S.aseta(self, S.sahko(0), Vector3(SISA.x, 1.6, 2.1), OIK)
	# Pöydät: kantapöytä ja pari muuta, lasinsiruja lattialla.
	var must := Color(0.09, 0.09, 0.1)
	var poyta_c := Color(0.24, 0.15, 0.1)
	var seats := _table_set(Vector3(-2.6, 0, 1.8), [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)], poyta_c, must)
	seats += _table_set(Vector3(3.0, 0, 2.0), [Vector3(-1, 0, 0), Vector3(1, 0, 0)], poyta_c, must)  # varusmiesten pöytä
	_tanssilattia(Vector3(1.6, 0, -0.6), 3, 2, 2.1)
	_table_set(Vector3(-5.0, 0, 2.6), [Vector3(1, 0, 0)], poyta_c, must)
	set_meta("seats", seats)
	_latakot()
	# Loisteputki, joka välkkyy, ja himmeä yleisvalo.
	var putki := S.loisteputki(1.25, Color(0.9, 0.95, 1.0))
	putki.set_meta("liikkuu", true)
	_putket = putki.get_meta("putket")
	S.aseta(self, putki, Vector3(-SISA.x, 2.2, -1.4), VAS)
	S.aseta(self, S.loisteputki(1.25, Color(0.9, 0.95, 1.0)), Vector3(SISA.x, 2.2, 0.2), OIK)
	_tube = _light(Vector3(0, wh - 0.4, 0.5), Color(0.9, 0.95, 1.0), 1.15, 9.0)
	_light(Vector3(0, 2.1, -2.6), Color(1.0, 0.75, 0.45), 1.0, 6.0)


## Dominon lattia: lätäköt (muutama päällekkäinen soikio märkää, tummaa mattoa ja himmeä kiilto; ei peiliä: katoton huone
## heijastaisi taivaan harmaana läiskänä), lasinsirut ja tumpit.
func _latakot() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2000
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.05, 0.045, 0.04, 0.6)
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.roughness = 0.2
	wet.metallic_specular = 0.5
	for k in 7:
		var c := Vector3(rng.randf_range(-6.0, 6.0), 0.006, rng.randf_range(-2.0, 3.5))
		var pts := PackedVector2Array()  # yksi epäsäännöllinen muoto: päällekkäiset läpikuultavat soikiot näkyisivät saumoina
		var vai := rng.randf() * TAU
		var koko := Vector2(rng.randf_range(0.4, 0.8), rng.randf_range(0.25, 0.5))
		for i in 28:
			var a := TAU * i / 28.0
			var r := 1.0 + 0.16 * sin(2.0 * a + vai) + 0.1 * sin(3.0 * a + vai * 2.0) + 0.05 * sin(5.0 * a)
			pts.append(Vector2(cos(a) * koko.x, sin(a) * koko.y) * r)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 28:
			for v: Vector2 in [Vector2.ZERO, pts[i], pts[(i + 1) % 28]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(v.x, 0, v.y))
		wet.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := S.osa(self, st.commit(), c + Vector3(0, k * 0.0004, 0), wet, Vector3(0, rng.randf() * 180.0, 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := S.Era.new()
	for k in 14:  # särkynyt lasi: teräviä siruja ja pohja
		e.lierio(0.004 + 0.018 * rng.randf(), 0.02 * rng.randf() + 0.006, 0.006, Vector3(1.0 + rng.randf() * 1.0, 0.006, 2.95 + rng.randf() * 0.5), Color(0.7, 0.84, 0.8), Vector3(rng.randf_range(-20, 20), rng.randf() * 360.0, 0), 3)
	e.lierio(0.032, 0.03, 0.012, Vector3(1.5, 0.008, 3.15), Color(0.66, 0.8, 0.77), Vector3.ZERO, 14)
	for k in 16:  # tumpit
		var p := Vector3(rng.randf_range(-6.5, 6.5), 0.006, rng.randf_range(-2.2, 3.8))
		var a := rng.randf() * 360.0
		e.lierio(0.004, 0.004, 0.022, p, Color(0.9, 0.88, 0.82), Vector3(90, a, 0), 6)
		e.lierio(0.0042, 0.0042, 0.014, p + Basis(Vector3.UP, deg_to_rad(a)) * Vector3(0, 0, 0.018), Color(0.75, 0.5, 0.25), Vector3(90, a, 0), 6)
	e.valmis(self, "Roskat")


## Sinkkisanko ja moppi seinää vasten.
func _sanko(p: Vector3) -> void:
	var sinkki := K.rosteri(Color(0.55, 0.57, 0.58))
	S.osa(self, B.cyl(0.14, 0.105, 0.25, 22), p + Vector3(0, 0.125, 0), sinkki)
	S.osa(self, B.cyl(0.128, 0.128, 0.004, 22), p + Vector3(0, 0.2515, 0), K.emali(Color(0.28, 0.27, 0.23)))
	var reuna := TorusMesh.new()
	reuna.inner_radius = 0.134
	reuna.outer_radius = 0.148
	S.osa(self, reuna, p + Vector3(0, 0.25, 0), sinkki)
	var sanka := []
	for i in 9:
		var a := PI * i / 8.0
		sanka.append(p + Vector3(cos(a) * 0.14, 0.24 - sin(a) * 0.03, sin(a) * 0.15))
	K.putkiketju(self, sanka, 0.004, sinkki, 6)
	K.putki(self, p + Vector3(-0.32, 0.06, 0.05), p + Vector3(-0.28, 1.4, -0.21), 0.012, K.puu(Color(0.62, 0.46, 0.28), 1))
	var e := S.Era.new()
	for i in 22:
		var a := TAU * i / 22.0
		var d := Vector3(cos(a), 0, sin(a) * 0.7)
		K.putki(self, p + Vector3(-0.32, 0.1, 0.05), p + Vector3(-0.32, 0.012, 0.05) + d * (0.07 + 0.04 * float(i % 3)), 0.007, B.mat(Color(0.6, 0.58, 0.52) if i % 2 else Color(0.5, 0.49, 0.45)), 5)
	e.lierio(0.03, 0.03, 0.05, p + Vector3(-0.32, 0.1, 0.05), Color(0.2, 0.35, 0.6))
	e.valmis(self, "Moppi")


func _pajatso(at: Vector3) -> void:
	# Kympin paikalla vanhempi ruskealautainen kone, muualla punainen.
	pajatso = Baaripelit.pajatso(self, "PAJATSO", {"lauta": PajatsoKone.RUSKEA} if kind == "kympin_paikka" else {})
	Kyltit.skaalaa(pajatso.get_node("Kyltti"), 0.78)  # mahtuu ikkunan viereen
	pajatso.position = at + Vector3(0.25, 0, 0)  # at = kaapin entinen keskikohta 35 cm seinästä, selkä seinän sisäpinnassa
	pajatso.rotation.y = -PI / 2.0


## Tanssilattia: valaistut ruudut (nx × nz, 0,8 m) metallikehikossa, peilipallo korkeudella pallo_y vaijerissa ja kolme värivaloa.
func _tanssilattia(df: Vector3, nx: int, nz: int, pallo_y: float) -> void:
	var cols := [Color(0.95, 0.2, 0.5), Color(0.25, 0.45, 1.0), Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 0.5)]
	var teras := K.rosteri(Color(0.62, 0.62, 0.64))
	S.laatikko(self, Vector3(nx * 0.8, 0.012, nz * 0.8), df + Vector3(0, 0.006, 0), Ravintola.musta(0.4))
	for ix in nx + 1:
		S.laatikko(self, Vector3(0.022, 0.012, nz * 0.8 + 0.022), df + Vector3((ix - nx / 2.0) * 0.8, 0.0175, 0), teras)
	for iz in nz + 1:
		S.laatikko(self, Vector3(nx * 0.8, 0.012, 0.022), df + Vector3(0, 0.0175, (iz - nz / 2.0) * 0.8), teras)
	for ix in nx:
		for iz in nz:
			var tile := MeshInstance3D.new()
			tile.mesh = B.boxm(Vector3(0.776, 0.01, 0.776))
			tile.position = df + Vector3((ix - (nx - 1) / 2.0) * 0.8, 0.0165, (iz - (nz - 1) / 2.0) * 0.8)
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var c: Color = cols[(ix + iz * 2) % 4]
			m.albedo_color = c
			tile.material_override = m
			tile.set_meta("col", c)
			tile.set_meta("liikkuu", true)
			add_child(tile)
			_tiles.append(tile)
	var r := 0.27 if nx > 3 else 0.18
	_ball = Node3D.new()
	_ball.position = df + Vector3(0, pallo_y, 0)
	_ball.set_meta("liikkuu", true)
	add_child(_ball)
	_ball.add_child(Ravintola.peilipallo(r))
	S.osa(_ball, B.cyl(0.03, 0.045, 0.05, 14), Vector3(0, r + 0.015, 0), K.kromi())
	var vaijeri := _wall_h() - pallo_y - r
	S.osa(self, B.cyl(0.006, 0.006, vaijeri, 6), df + Vector3(0, pallo_y + r + vaijeri / 2.0, 0), K.kromi())
	for i in 3:
		_lights.append(_light(df + Vector3((i - 1) * nx * 0.3, pallo_y - 0.2, -0.6), [Color(1.0, 0.25, 0.6), Color(0.3, 0.4, 1.0), Color(1.0, 0.8, 0.3)][i], 0.9, 4.0))


## Samettisohva: seinapenkki (istuin 0,48, takapinta z = 0) pyöreine käsinojineen ja messinkijalkoineen.
func _sohva(lev: float, c: Color) -> Node3D:
	var n := Ravintola.seinapenkki(lev, c, Color(0.14, 0.06, 0.05), 1.05, false)
	var m := Ravintola.paallinen(c)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (lev / 2.0 + 0.07)
		S.laatikko(n, Vector3(0.15, 0.52, 0.55), Vector3(x, 0.34, 0.285), m)
		S.osa(n, B.cyl(0.085, 0.085, 0.56, 18), Vector3(x, 0.6, 0.285), m, Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.088, 0.088, 0.012, 18), Vector3(x, 0.6, 0.568), Ravintola.messinki(), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.028, 0.02, 0.09, 12), Vector3(x, 0.045, 0.5), Ravintola.messinki())
	S.este(n, Vector3(lev + 0.3, 0.95, 0.57), Vector3(0, 0.475, 0.285))
	return n


func _build_marilyn() -> void:
	_tanssilattia(Vector3(-2.6, 0, 1.0), 5, 3, 2.55)
	# DJ-koppi -X-nurkassa: pöytä, levysoittimet, mikseri, kuulokkeet, levylaatikko ja kaiuttimet.
	var dj := Vector3(-HALF.x + 0.9, 0, -2.4)
	S.este(self, Vector3(1.0, 1.05, 1.6), dj + Vector3(-0.1, 0.525, 0))
	var koppi := Node3D.new()
	S.aseta(self, koppi, dj + Vector3(-0.1, 0, 0), VAS)  # etu +Z = saliin päin
	S.laatikko(koppi, Vector3(1.6, 0.92, 0.06), Vector3(0, 0.5, 0.46), Ravintola.paallinen(Color(0.1, 0.09, 0.11)))
	for i in 9:  # tikattu vinyylietulevy napein
		for j in 5:
			S.osa(koppi, B.sphere(0.012, 8), Vector3(-0.72 + i * 0.18 + (0.09 if j % 2 else 0.0) - 0.04, 0.16 + j * 0.17, 0.492), Ravintola.messinki())
	for sx: float in [-1.0, 1.0]:
		S.laatikko(koppi, Vector3(0.05, 0.96, 0.95), Vector3(sx * 0.79, 0.5, 0.0), Ravintola.musta(0.5))
	S.laatikko(koppi, Vector3(1.64, 0.035, 0.75), Vector3(0, 0.99, 0.14), Ravintola.musta(0.35))
	S.laatikko(koppi, Vector3(1.64, 0.02, 0.02), Vector3(0, 0.99, 0.52), K.hehku(Color(0.4, 0.9, 1.0), 2.0))
	for sx: float in [-1.0, 1.0]:
		var ls := Node3D.new()
		ls.position = Vector3(sx * 0.48, 1.0075, 0.12)
		koppi.add_child(ls)
		S.laatikko(ls, Vector3(0.45, 0.075, 0.36), Vector3(0, 0.0375, 0), K.rosteri(Color(0.5, 0.51, 0.53)))
		S.osa(ls, B.cyl(0.158, 0.162, 0.018, 36), Vector3(-0.045, 0.084, 0), K.rosteri(Color(0.7, 0.7, 0.72)))
		S.osa(ls, B.cyl(0.15, 0.15, 0.004, 36), Vector3(-0.045, 0.095, 0), Ravintola.musta(0.25))
		S.osa(ls, B.cyl(0.05, 0.05, 0.005, 24), Vector3(-0.045, 0.0955, 0), K.emali(Color(0.85, 0.2, 0.2) if sx < 0.0 else Color(0.95, 0.8, 0.2)))
		S.osa(ls, B.cyl(0.004, 0.004, 0.02, 8), Vector3(-0.045, 0.1, 0), K.kromi())
		S.osa(ls, B.cyl(0.03, 0.03, 0.03, 16), Vector3(0.17, 0.09, -0.11), K.rosteri(Color(0.4, 0.4, 0.42)))
		K.putkiketju(ls, [Vector3(0.17, 0.12, -0.11), Vector3(0.165, 0.12, 0.05), Vector3(0.1, 0.108, 0.1)], 0.005, K.kromi(), 6)
		S.laatikko(ls, Vector3(0.025, 0.012, 0.04), Vector3(0.09, 0.104, 0.105), Ravintola.musta(0.4), Vector3(0, 40, 0))
	var mik := S.Era.new()
	mik.laatikko(Vector3(0.26, 0.09, 0.34), Vector3(0, 1.0525, 0.12), Color(0.08, 0.08, 0.09))
	for i in 4:
		for j in 3:
			mik.lierio(0.009, 0.011, 0.016, Vector3(-0.09 + i * 0.06, 1.105, 0.02 + j * 0.045), [Color(0.8, 0.8, 0.8), Color(0.9, 0.3, 0.2), Color(0.3, 0.7, 0.95)][j], Vector3.ZERO, 10)
		mik.laatikko(Vector3(0.006, 0.002, 0.08), Vector3(-0.09 + i * 0.06, 1.098, 0.21), Color(0.02, 0.02, 0.02))
		mik.laatikko(Vector3(0.022, 0.014, 0.01), Vector3(-0.09 + i * 0.06, 1.104, 0.19 + 0.013 * i), Color(0.85, 0.85, 0.85))
	mik.valmis(koppi, "Mikseri")
	for sx: float in [-1.0, 1.0]:  # kuulokkeet mikserin takana
		S.osa(koppi, B.cyl(0.04, 0.045, 0.035, 16), Vector3(sx * 0.07, 1.03, 0.43), Ravintola.musta(0.5), Vector3(0, 0, 80))
	var sanka := []
	for i in 9:
		var a := PI * i / 8.0
		sanka.append(Vector3(cos(a) * 0.08, 1.05 + sin(a) * 0.02, 0.43 - sin(a) * 0.09))
	K.putkiketju(koppi, sanka, 0.007, Ravintola.musta(0.5), 6)
	# DJ-lavan kaiuttimet kummallakin puolella (törmäys kuten ennen 0,5 x 1,2 x 0,5).
	for dz: float in [-1.2, 1.2]:
		S.aseta(self, Ravintola.kaiutin(Vector3(0.5, 1.2, 0.5)), dj + Vector3(-0.2, 0, dz), VAS)
	S.aseta(self, Ravintola.neon("DJ", Color(0.4, 0.9, 1.0), Vector2(0.62, 0.36), Color(1.0, 0.4, 0.75)), Vector3(-SISA.x, 2.3, -2.4), VAS)
	S.aseta(self, Ravintola.valokisko(2.6, [Color(1.0, 0.25, 0.6), Color(0.3, 0.5, 1.0), Color(1.0, 0.8, 0.3), Color(0.4, 1.0, 0.6)]), Vector3(-SISA.x, 2.68, 1.0), VAS)
	# Ikkunat kadulle samettiverhoineen.
	for wz: float in [0.2, 2.6]:
		var ikk := S.ikkuna(1.2, 1.35, 2, 1, Color(0.2, 0.1, 0.08), {"lauta_c": Color(0.2, 0.1, 0.08)})
		_ikkunat.append(ikk)
		S.aseta(self, ikk, Vector3(-SISA.x, 1.05, wz), VAS)
		S.aseta(self, S.verhot(1.2, 1.35, Ravintola.paallinen(Color(0.5, 0.05, 0.1)), 0.3, 0.42, Color(0.6, 0.45, 0.2)), Vector3(-SISA.x + 0.005, 1.05, wz), VAS)
	# Sohvaryhmät +X-puolella: punainen sametti, matala pöytä.
	var velvet := Color(0.55, 0.05, 0.11)
	var seats := []
	for sz: float in [-0.6, 2.4]:
		var sc := Vector3(4.6, 0, sz)
		S.aseta(self, _sohva(2.4, velvet), sc + Vector3(0, -0.03, -1.18))  # istuin 0,45 (_seat: sofa)
		_table(sc, 0.45, Color(0.13, 0.07, 0.06))
		seats.append([sc + Vector3(-0.6, 0, -0.82), Vector3(0, 0, 1)])  # pohkeet irti sohvan etureunasta
		seats.append([sc + Vector3(0.6, 0, -0.82), Vector3(0, 0, 1)])
	set_meta("seats", seats)
	set_meta("sofa", true)
	S.aseta(self, _diivakuva(), Vector3(4.75, 1.72, -SISA.y))
	S.aseta(self, Ravintola.taulu(1, Vector2(0.62, 0.46), Color(0.6, 0.45, 0.2)), Vector3(-4.3, 1.75, -SISA.y))
	S.aseta(self, K.juliste("TANSSIT LA 21", Color(0.12, 0.05, 0.1), Color(1.0, 0.85, 0.5), 0, Vector2(0.5, 0.7)), Vector3(-5.6, 1.75, -SISA.y))
	# Narikka oven vieressä: tiski ja takkeja naulakossa, numerolaput.
	S.aseta(self, Ravintola.tiski(1.4, 0.44, 0.96, Color(0.2, 0.09, 0.08), Color(0.1, 0.05, 0.045), false), Vector3(HALF.x - 0.33, 0, HALF.y - 2.4), OIK)
	for i in 3:
		S.aseta(self, K.naulakko(3, [Color(0.2, 0.24, 0.33), Color(0.36, 0.27, 0.16), Color(0.14, 0.14, 0.15)][i], Color(0.24, 0.11, 0.09)), Vector3(SISA.x, 1.78, HALF.y - 1.92 - i * 0.5), OIK)
	_kyltti("NARIKKA 5 MK", Vector3(SISA.x, 2.38, HALF.y - 2.4), 0.36, Color(0.97, 0.95, 0.9), Color(0.3, 0.05, 0.1), OIK, Color(0.6, 0.45, 0.2))
	S.aseta(self, S.lattiakasvi(0, 1.5, 4, Color(0.5, 0.38, 0.18)), Vector3(6.75, 0, -3.8))
	_lamput([[Vector3(-3.45, 1.95, -SISA.y), ETEEN], [Vector3(3.55, 1.95, -SISA.y), ETEEN], [Vector3(5.95, 1.95, -SISA.y), ETEEN], [Vector3(SISA.x, 1.95, -2.6), OIK],
		[Vector3(SISA.x, 1.95, -0.2), OIK], [Vector3(-SISA.x, 1.95, 3.9), VAS]])
	S.aseta(self, Ravintola.taulu(3, Vector2(0.62, 0.46), Color(0.6, 0.45, 0.2)), Vector3(SISA.x, 1.8, -1.4), OIK)
	_light(Vector3(0, 2.5, -2.6), Color(1.0, 0.7, 0.72), 1.05, 6.5)
	_light(Vector3(4.6, 2.4, 1.0), Color(1.0, 0.62, 0.5), 0.95, 6.0)
	_light(Vector3(-0.6, 2.4, 2.6), Color(1.0, 0.62, 0.55), 0.7, 6.0)


## Monikulmiot yhdeksi tasokuvaksi (leikattu paperi): [[pisteet, väri], ...], jokainen kerros edellisen päällä.
static func _paperikuva(kerrokset: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in kerrokset.size():
		var pts: PackedVector2Array = kerrokset[k][0]
		var idx := Geometry2D.triangulate_polygon(pts)
		for i in range(0, idx.size(), 3):
			var o := [pts[idx[i]], pts[idx[i + 1]], pts[idx[i + 2]]]
			if (o[1] - o[0]).cross(o[2] - o[0]) > 0.0:
				o = [o[0], o[2], o[1]]
			for v: Vector2 in o:
				st.set_color(kerrokset[k][1])
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(Vector3(v.x, v.y, k * 0.0006))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _soikio(c: Vector2, r: Vector2, aalto := 0, a := 0.0, n := 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var t := TAU * i / n
		var k := 1.0 + a * absf(sin(aalto * t / 2.0)) if aalto > 0 else 1.0
		out.append(c + Vector2(cos(t) * r.x, sin(t) * r.y) * k)
	return out


## Kullattu taulu: vaaleakiharainen diiva popkuvana (tyylitelty, ei kuva oikeasta ihmisestä), nimi messinkilaatassa. Takapinta z = 0.
func _diivakuva() -> Node3D:
	var n := Node3D.new()
	var w := 1.0
	var h := 1.2
	var kulta := Ravintola.messinki()
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(w + 0.16, 0.08, 0.045), Vector3(0, s * (h / 2.0 + 0.04), 0.0225), kulta)
		S.laatikko(n, Vector3(0.08, h, 0.045), Vector3(s * (w / 2.0 + 0.04), 0, 0.0225), kulta)
	var tukka := Color(0.97, 0.85, 0.42)
	var iho := Color(0.99, 0.82, 0.7)
	var k := [[PackedVector2Array([Vector2(-w, -h) / 2.0, Vector2(w, -h) / 2.0, Vector2(w, h) / 2.0, Vector2(-w, h) / 2.0]), Color(0.93, 0.28, 0.52)]]
	for i in 12:  # säteet
		var a := TAU * i / 12.0
		var kiila := PackedVector2Array([Vector2.ZERO, Vector2(cos(a), sin(a)) * 1.2, Vector2(cos(a + 0.26), sin(a + 0.26)) * 1.2])
		for q: PackedVector2Array in Geometry2D.intersect_polygons(kiila, k[0][0]):
			k.append([q, Color(0.96, 0.42, 0.6)])
	k.append([PackedVector2Array([Vector2(-0.3, -0.6), Vector2(0.3, -0.6), Vector2(0.27, -0.44), Vector2(0.1, -0.37), Vector2(0.08, -0.2), Vector2(-0.08, -0.2), Vector2(-0.1, -0.37), Vector2(-0.27, -0.44)]), iho.darkened(0.08)])
	k.append([PackedVector2Array([Vector2(-0.3, -0.6), Vector2(0.3, -0.6), Vector2(0.27, -0.46), Vector2(0.14, -0.44), Vector2(0.0, -0.52), Vector2(-0.14, -0.44), Vector2(-0.27, -0.46)]), Color(0.96, 0.95, 0.93)])
	k.append([_soikio(Vector2(0.0, 0.1), Vector2(0.3, 0.33), 13, 0.16, 104), tukka.darkened(0.18)])
	k.append([_soikio(Vector2(0.0, -0.01), Vector2(0.185, 0.25)), iho])
	for q: Array in [[Vector2(-0.12, 0.27), 0.14], [Vector2(0.08, 0.3), 0.15], [Vector2(-0.25, 0.12), 0.1], [Vector2(0.25, 0.14), 0.11], [Vector2(-0.24, -0.05), 0.085], [Vector2(0.25, -0.03), 0.09]]:
		k.append([_soikio(q[0], Vector2.ONE * q[1]), tukka.darkened(0.1)])
		k.append([_soikio((q[0] as Vector2) + Vector2(-0.008, 0.01), Vector2.ONE * float(q[1]) * 0.86), tukka])
		k.append([_soikio((q[0] as Vector2) + Vector2(-0.016, 0.02), Vector2.ONE * float(q[1]) * 0.5), tukka.lightened(0.35)])
	for s: float in [-1.0, 1.0]:
		k.append([PackedVector2Array([Vector2(s * 0.03, 0.085), Vector2(s * 0.085, 0.125), Vector2(s * 0.15, 0.085), Vector2(s * 0.085, 0.108)]), Color(0.42, 0.26, 0.12)])  # kulmakarva
		k.append([PackedVector2Array([Vector2(s * 0.035, 0.02), Vector2(s * 0.08, 0.055), Vector2(s * 0.14, 0.035), Vector2(s * 0.09, 0.012)]), Color(0.35, 0.62, 0.8)])  # luomi
		k.append([PackedVector2Array([Vector2(s * 0.035, 0.02), Vector2(s * 0.09, 0.015), Vector2(s * 0.165, 0.045), Vector2(s * 0.095, -0.002)]), Color(0.06, 0.05, 0.07)])  # ripset
		k.append([_soikio(Vector2(s * 0.115, -0.07), Vector2(0.045, 0.03)), Color(0.98, 0.68, 0.62)])
	var huuli := Color(0.82, 0.04, 0.12)
	k.append([PackedVector2Array([Vector2(-0.075, -0.125), Vector2(-0.03, -0.092), Vector2(0.0, -0.102), Vector2(0.03, -0.092), Vector2(0.075, -0.125), Vector2(0.035, -0.168), Vector2(-0.035, -0.168)]), huuli])
	k.append([PackedVector2Array([Vector2(-0.05, -0.122), Vector2(0.0, -0.116), Vector2(0.05, -0.122), Vector2(0.0, -0.136)]), Color(0.98, 0.97, 0.95)])
	k.append([PackedVector2Array([Vector2(-0.012, -0.045), Vector2(0.012, -0.045), Vector2(0.004, -0.032), Vector2(-0.004, -0.032)]), iho.darkened(0.22)])
	k.append([_soikio(Vector2(-0.105, -0.12), Vector2(0.008, 0.008)), Color(0.15, 0.08, 0.06)])  # kauneuspilkku
	var kuva := _paperikuva(k)
	kuva.position.z = 0.006
	n.add_child(kuva)
	var laatta := B.sign_plate(n, "MARILYN", Color(0.62, 0.47, 0.2), Color(0.12, 0.05, 0.05), 0.0, 60, Color(0.4, 0.3, 0.12), "antiikva", {"laji": Kyltit.MESSINKI})
	Kyltit.skaalaa(laatta, 0.26)
	laatta.position = Vector3(0, -h / 2.0 - 0.17, 0.006)
	return n


func _build_kympin() -> void:
	# Liitutaulu: hinnat.
	S.aseta(self, Ravintola.liitutaulu("HINNAT", [["Tuoppi", "2,00"], ["Kaks", "4,00"], ["Makkara", "2,00"]], Vector2(0.95, 1.0), Color(0.42, 0.26, 0.14)), Vector3(-4.6, 1.85, -SISA.y))
	# Telkkari seinätelineessä +X-takanurkassa: ravit.
	var tv := Vector3(4.4, 2.2, -SISA.y)
	var kone := Ravintola.telkkari()
	S.aseta(self, kone, tv)
	((kone.get_meta("ruutu") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.2, 0.4, 0.26)
	_tv = B.label(self, "TOTO · RAVIT", tv + Vector3(-0.04, 0.02, 0.57), 14, Color(1.0, 1.0, 0.8))
	_tv.pixel_size = 0.0025
	_tv.width = 210.0
	_tv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pajatso(Vector3(HALF.x - 0.35, 0, -0.4))
	S.aseta(self, S.ovi(0.85, 2.05, 0, Color(0.4, 0.24, 0.13), Color(0.3, 0.18, 0.1)), Vector3(6.4, 0, -SISA.y))
	_kyltti("WC", Vector3(6.4, 2.28, -SISA.y), 0.35, Color(0.96, 0.9, 0.55), Color(0.6, 0.08, 0.06))
	# Ikkunat kadulle +X-päädyssä sälekaihtimineen, patterit ja kukka alla.
	for q: Array in KYMPPI_IKKUNAT:
		var w: float = q[1]
		var ikk := S.ikkuna(w, 1.3, 2, 1, Color(0.9, 0.88, 0.8))
		_ikkunat.append(ikk)
		S.aseta(self, ikk, Vector3(SISA.x, 1.2, q[0]), OIK)
		S.aseta(self, S.salekaihdin(w, 0.74, Color(0.88, 0.86, 0.78)), Vector3(SISA.x, 1.2 + 1.3, q[0]), OIK)
		S.aseta(self, K.patteri(1.1, true), Vector3(SISA.x, 0, q[0]), OIK)
	var kukka := K.kasvi(true)
	kukka.position = Vector3(SISA.x - 0.1, 1.2, 0.85)
	add_child(kukka)
	# Naulakko takkeineen oven vieressä, seinäpenkki pöytineen vasemmalla, kuvia, kello ja ravikalenteri.
	S.aseta(self, K.naulakko(4, Color(0.2, 0.25, 0.35), Color(0.35, 0.22, 0.12)), Vector3(SISA.x, 1.7, 2.45), OIK)
	S.aseta(self, Ravintola.seinapenkki(4.2, Color(0.33, 0.18, 0.1), Color(0.36, 0.21, 0.11), 1.1), Vector3(-SISA.x, 0, 1.6), VAS)
	for z: float in [0.5, 2.7]:
		_table(Vector3(-6.3, 0, z), 0.4, Color(0.4, 0.25, 0.12))
	S.aseta(self, Ravintola.taulu(0, Vector2(0.72, 0.5), Color(0.35, 0.2, 0.1)), Vector3(-SISA.x, 1.85, 0.5), VAS)
	S.aseta(self, Ravintola.taulu(2, Vector2(0.6, 0.44), Color(0.35, 0.2, 0.1)), Vector3(-SISA.x, 1.85, 2.0), VAS)
	S.aseta(self, Ravintola.taulu(4, Vector2(0.62, 0.36), Color(0.35, 0.2, 0.1)), Vector3(-SISA.x, 1.85, 3.4), VAS)
	S.aseta(self, Ravintola.taulu(1, Vector2(0.6, 0.44), Color(0.35, 0.2, 0.1)), Vector3(-6.1, 1.85, -SISA.y))
	S.aseta(self, K.juliste("RAVIT KAJAANI", Color(0.88, 0.84, 0.7), Color(0.98, 0.94, 0.8), 3, Vector2(0.52, 0.72)), Vector3(-SISA.x, 1.75, -2.9), VAS)
	S.aseta(self, Ravintola.tikkataulu(), Vector3(-SISA.x, 1.73, -1.6), VAS)
	_kello = S.kello(0.17, 640.0, Color(0.35, 0.2, 0.1))
	S.aseta(self, _kello, Vector3(3.45, 2.3, -SISA.y))
	_lamput([[Vector3(-3.6, 1.95, -SISA.y), ETEEN], [Vector3(5.45, 1.75, -SISA.y), ETEEN], [Vector3(-SISA.x, 2.0, -0.5), VAS], [Vector3(-SISA.x, 2.3, 1.25), VAS], [Vector3(SISA.x, 2.35, -1.4), OIK]])
	var pc := Color(0.4, 0.25, 0.12)
	var tc := Color(0.35, 0.2, 0.12)
	var seats := _table_set(Vector3(-2.8, 0, 1.8), [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], pc, tc)
	_table_set(Vector3(1.0, 0, 1.6), [Vector3(-1, 0, 0), Vector3(1, 0, 0)], pc, tc)
	_table_set(Vector3(3.6, 0, 0.2), [Vector3(0, 0, -1)], pc, tc)
	set_meta("seats", seats)
	_oma_tuoli = _chair(Vector3(-2.8, 0, 1.8 + 0.86), tc, Vector3(0, 0, -1), Vector3(-2.8, 0, 1.8))  # pelaajan paikka kantapöydässä
	for l in [Vector3(-3.0, 2.6, 0.5), Vector3(2.0, 2.6, 0.5), Vector3(0, 2.6, -2.6)]:
		_light(l, Color(1.0, 0.88, 0.65), 0.95, 7.0)


## Asemanbaari: karaokenurkka vasemmalla takana, tiski keskellä, odotusnurkka (rimapenkki, aikataulut, asemakello) ja jugend-uuni
## oikealla takana. Pöydissä junan odottajia laukkuineen; yhden tuolin selkään jäi Tiinan reppu (rikos/hyvastit.gd).
func _build_asema() -> void:
	var puu_c := Color(0.27, 0.17, 0.1)
	for sx: float in [-1.0, 1.0]:
		var etu := Vector3(-sx, 0, 0)
		for q: Array in ASEMA_IKKUNAT:
			var ikk := S.ikkuna(q[1], q[2], 2, 3, Color(0.93, 0.91, 0.84), {"maisema": "katu"} if sx > 0.0 else {})
			_ikkunat.append(ikk)
			S.aseta(self, ikk, Vector3(sx * SISA.x, q[3], q[0]), etu)
			S.aseta(self, S.verhot(q[1], q[2], K.kangas(Color(0.5, 0.16, 0.12), 0, Color(0.42, 0.12, 0.1), Color(0.36, 0.1, 0.08)), 0.05, 0.2, puu_c), Vector3(sx * SISA.x, q[3], q[0]), etu)
			S.aseta(self, K.patteri(1.0, true), Vector3(sx * SISA.x, 0, q[0]), etu)
	for z: float in [-2.45, -1.95]:
		var kukka := K.kasvi(z > -2.0)
		kukka.position = Vector3(SISA.x - 0.1, ASEMA_IKKUNAT[0][3], z)
		add_child(kukka)
	# Karaokenurkka: matala koroke, ruutu, mikrofoni ja kaiutin.
	var kn := Vector3(-6.05, 0, -SISA.y + 0.95)
	S.aseta(self, Ravintola.lava(Vector2(2.3, 1.7), 0.16, Color(0.3, 0.1, 0.09)), kn)
	var tv := Vector3(-5.7, 2.15, -SISA.y)
	var kone := Ravintola.telkkari()
	S.aseta(self, kone, tv)
	((kone.get_meta("ruutu") as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(0.1, 0.14, 0.42)
	var sanat := B.label(self, "♪ Asemalla alkaa ilta ♪", tv + Vector3(-0.04, 0.02, 0.57), 24, Color(1.0, 0.95, 0.5))
	sanat.pixel_size = 0.0025
	sanat.width = 190.0
	sanat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	S.aseta(self, Ravintola.mikrofoni(1.45, Vector3(-0.5, 0, -0.45)), kn + Vector3(0.35, 0.16, 0.25))
	S.aseta(self, Ravintola.kaiutin(Vector3(0.42, 0.85, 0.4)), Vector3(-SISA.x + 0.36, 0.16, -SISA.y + 0.36), Vector3(0.6, 0, 1).normalized())
	S.aseta(self, K.juliste("KARAOKE", Color(0.13, 0.12, 0.34), Color(1.0, 0.82, 0.3), 0, Vector2(0.46, 0.64)), Vector3(-SISA.x, 1.95, -0.8), VAS)
	# Hinnat ja asemakello; odotusnurkka: aikataulut rimapenkin yllä, matkalaukkuja ja uuni nurkassa.
	S.aseta(self, Ravintola.liitutaulu("HINNAT", [["Kahvi", "1,20"], ["Kahvi ja munkki", "2,20"], ["Lihapiirakka", "2,60"], ["Tuoppi", "5,00"]], Vector2(0.95, 1.05), puu_c), Vector3(-3.95, 1.95, -SISA.y))
	S.aseta(self, S.aikataulu("LÄHTEVÄT JUNAT", Vector2(0.78, 1.05), Color(0.1, 0.24, 0.5), 4), Vector3(3.95, 1.95, -SISA.y))
	S.aseta(self, S.aikataulu("SAAPUVAT JUNAT", Vector2(0.78, 1.05), Color(0.1, 0.24, 0.5), 9), Vector3(4.9, 1.95, -SISA.y))
	_kello = S.kello(0.26, 640.0, puu_c)
	S.aseta(self, _kello, Vector3(4.42, 2.86, -SISA.y))
	S.aseta(self, S.rimapenkki(1.9, Color(0.5, 0.31, 0.17)), Vector3(4.6, 0, -SISA.y + 0.36))
	S.este(self, Vector3(1.9, 0.9, 0.55), Vector3(4.6, 0.45, -SISA.y + 0.33))
	S.aseta(self, S.kaakeliuuni(0, 2.9, Color(0.5, 0.66, 0.52)), Vector3(SISA.x - 0.62, 0, -SISA.y + 0.62), Vector3(-0.8, 0, 1).normalized())
	S.este(self, Vector3(1.0, 2.9, 1.0), Vector3(SISA.x - 0.62, 1.45, -SISA.y + 0.62))
	S.aseta(self, S.matkalaukku(Vector3(0.58, 0.42, 0.18), Color(0.42, 0.24, 0.14), 1, false), Vector3(3.55, 0, -SISA.y + 0.42), Vector3(0.25, 0, 1).normalized())
	# Seinät: naulakko takkeineen kadun oven vieressä, vanha ryhmäkuva ja höyryveturin aikainen maisema laiturin puolella.
	S.aseta(self, K.naulakko(4, Color(0.25, 0.3, 0.24), puu_c), Vector3(SISA.x, 1.7, 2.25), OIK)
	S.aseta(self, Ravintola.taulu(2, Vector2(0.78, 0.54), puu_c), Vector3(-SISA.x, 1.95, 2.1), VAS)
	S.aseta(self, Ravintola.taulu(0, Vector2(0.62, 0.44), puu_c), Vector3(SISA.x, 1.95, -0.8), OIK)
	_lamput([[Vector3(-3.1, 2.35, -SISA.y), ETEEN], [Vector3(3.2, 2.35, -SISA.y), ETEEN], [Vector3(-SISA.x, 2.45, 1.55), VAS], [Vector3(SISA.x, 2.45, 1.55), OIK]])
	# Pöydät. Istujat: isoisä ja varusmies samassa pöydässä, opiskelija oikealla; repun tuoli selkä kameraan päin.
	var pc := Color(0.42, 0.27, 0.15)
	var tc := Color(0.38, 0.23, 0.13)
	var seats := _table_set(Vector3(1.5, 0, 1.3), [Vector3(-1, 0, 0), Vector3(1, 0, 0)], pc, tc)
	seats += _table_set(Vector3(5.0, 0, 0.5), [Vector3(-1, 0, 0)], pc, tc)
	_table_set(Vector3(-5.0, 0, 0.9), [Vector3(1, 0, 0), Vector3(-1, 0, 0)], pc, tc)
	set_meta("seats", seats)
	reppu_tuoli = _table_set(Vector3(-2.2, 0, 1.0), [Vector3(0, 0, 1), Vector3(-1, 0, 0)], pc, tc)[0][2]
	S.aseta(self, K.urheilukassi(Color(0.27, 0.3, 0.2), false), Vector3(2.95, 0, 1.75), Vector3(0.3, 0, 1).normalized())
	S.aseta(self, S.matkalaukku(Vector3(0.6, 0.44, 0.19), Color(0.2, 0.24, 0.34), 0, false), Vector3(4.05, 0, 1.2), Vector3(0.2, 0, 1).normalized())
	for l: Vector3 in [Vector3(-4.0, 2.9, 0.6), Vector3(2.6, 2.9, 0.6), Vector3(0, 2.7, -2.6)]:
		_light(l, Color(1.0, 0.92, 0.74), 0.95, 7.5)


func _build_titty() -> void:
	# Lava: musta kiiltävä taso, messinkireunus, valonauha ja porras; peilit takaseinällä ja tanko keskellä.
	var sc := Vector3(STAGE.get_center().x, 0, STAGE.get_center().y)
	S.este(self, Vector3(STAGE.size.x, STAGE_Y, STAGE.size.y), sc + Vector3(0, STAGE_Y / 2.0, 0))
	S.laatikko(self, Vector3(STAGE.size.x, STAGE_Y - 0.01, STAGE.size.y), sc + Vector3(0, (STAGE_Y - 0.01) / 2.0, 0), Ravintola.musta(0.5))
	S.pinta(self, Vector3(STAGE.size.x, 0.012, STAGE.size.y), sc + Vector3(0, STAGE_Y - 0.001, 0), K.lattia(6, Color(0.1, 0.06, 0.08), Color(0.07, 0.045, 0.055), 0.16))
	S.laatikko(self, Vector3(0.022, 0.04, STAGE.size.y + 0.02), Vector3(STAGE.end.x + 0.002, STAGE_Y - 0.016, sc.z), Ravintola.messinki())
	S.laatikko(self, Vector3(STAGE.size.x, 0.04, 0.022), Vector3(sc.x, STAGE_Y - 0.016, STAGE.end.y + 0.002), Ravintola.messinki())
	for k in 11:  # etulevyn tikattu vinyyli
		S.laatikko(self, Vector3(0.014, STAGE_Y - 0.17, 0.48), Vector3(STAGE.end.x + 0.006, 0.14, STAGE.position.y + 0.255 + k * 0.509), Ravintola.paallinen(Color(0.38, 0.03, 0.07)))
	for k in 27:  # valonauha lavan etureunassa
		S.osa(self, B.sphere(0.022, 12), Vector3(STAGE.end.x + 0.014, STAGE_Y - 0.075, STAGE.position.y + 0.2 + k * 0.2), K.hehku(Color(1.0, 0.8, 0.4), 2.4))
	S.laatikko(self, Vector3(0.4, 0.19, 1.0), Vector3(STAGE.end.x + 0.2, 0.095, STAGE.end.y - 0.7), Ravintola.musta(0.5))  # porras
	S.pinta(self, Vector3(0.4, 0.012, 1.0), Vector3(STAGE.end.x + 0.2, 0.194, STAGE.end.y - 0.7), K.lattia(6, Color(0.1, 0.06, 0.08), Color(0.07, 0.045, 0.055), 0.16))
	S.laatikko(self, Vector3(0.02, 0.03, 1.0), Vector3(STAGE.end.x + 0.395, 0.187, STAGE.end.y - 0.7), Ravintola.messinki())
	for k in 4:  # peilit messinkikehyksissä
		var mz := sc.z - 1.65 + k * 1.1
		S.laatikko(self, Vector3(0.012, 2.1, 1.04), Vector3(-SISA.x + 0.012, STAGE_Y + 1.25, mz), Ravintola.tummapeili())
		for s: float in [-1.0, 1.0]:
			S.laatikko(self, Vector3(0.03, 2.16, 0.03), Vector3(-SISA.x + 0.015, STAGE_Y + 1.25, mz + s * 0.535), Ravintola.messinki())
			S.laatikko(self, Vector3(0.03, 0.03, 1.1), Vector3(-SISA.x + 0.015, STAGE_Y + 1.25 + s * 1.065, mz), Ravintola.messinki())
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.9, 0.9, 0.93)
	pm.metallic = 1.0
	pm.roughness = 0.12
	var pole := B.mesh(self, B.cyl(0.025, 0.025, _wall_h() - STAGE_Y, 20), POLE + Vector3(0, STAGE_Y + (_wall_h() - STAGE_Y) / 2.0, 0), Color.WHITE)
	pole.material_override = pm
	for y: Array in [[STAGE_Y + 0.012, 1.0], [_wall_h() - 0.02, -1.0]]:
		S.osa(self, B.cyl(0.085, 0.09, 0.014, 24), POLE + Vector3(0, y[0], 0), pm)
		S.osa(self, B.cyl(0.03 if y[1] > 0.0 else 0.045, 0.045 if y[1] > 0.0 else 0.03, 0.03, 20), POLE + Vector3(0, y[0] + y[1] * 0.02, 0), pm)
		for k in 4:
			S.osa(self, B.cyl(0.008, 0.008, 0.006, 6), POLE + Vector3(cos(k * PI / 2.0) * 0.065, y[0] + y[1] * 0.009, sin(k * PI / 2.0) * 0.065), K.kromi())
	# Valoraide: alapinta näkyy vain alhaalta (lavan kamerat), jotta salin yläkamera näkee lavalle ja tanssijan.
	var raide := B.mesh(self, PlaneMesh.new(), sc + Vector3(0, _wall_h() - 0.12, 0), Color(0.06, 0.05, 0.06))
	(raide.mesh as PlaneMesh).size = Vector2(STAGE.size.x + 0.4, STAGE.size.y + 0.4)
	raide.rotation.x = PI
	S.laatikko(self, Vector3(0.05, 0.12, STAGE.size.y + 0.4), Vector3(STAGE.end.x + 0.2, _wall_h() - 0.06, sc.z), Ravintola.musta(0.5))
	S.aseta(self, Ravintola.valokisko(4.8, [Color(1.0, 0.2, 0.45), Color(0.6, 0.25, 1.0), Color(1.0, 0.75, 0.4), Color(1.0, 0.3, 0.2), Color(0.35, 0.5, 1.0)]),
		Vector3(STAGE.end.x + 0.175, _wall_h() - 0.15, sc.z), OIK)
	# Samettiverhot lavan sivuilla.
	for z: float in [STAGE.position.y + 0.02, STAGE.end.y - 0.18]:
		S.aseta(self, S.verhot(STAGE.size.x - 0.5, 2.28, Ravintola.paallinen(Color(0.42, 0.02, 0.09)), -0.1, STAGE.size.x / 2.0 - 0.1, Color(0.6, 0.45, 0.2)), Vector3(sc.x, STAGE_Y + 0.02, z))
	_kyltti("EI KOSKETA ESIINTYJÄÄ", Vector3(STAGE.end.x - 0.95, STAGE_Y + 1.55, STAGE.end.y + 0.02), 0.3, Color(0.97, 0.95, 0.9), Color(0.6, 0.05, 0.1))
	# Neonit: esityksen aika ja cocktaillasi.
	S.aseta(self, Ravintola.neon("SHOW 22.00", Color(1.0, 0.3, 0.55), Vector2(1.5, 0.4), Color(1.0, 0.75, 0.35)), Vector3(SISA.x, 2.15, 1.2), OIK)
	_neonlasi(Vector3(3.55, 2.15, -SISA.y))
	for i in 3:  # neonputket oikean seinän yläosassa
		var neon := S.osa(self, B.cyl(0.014, 0.014, 4.6, 10), Vector3(SISA.x - 0.04, 2.72 - i * 0.075, 0.55), K.hehku([Color(1.0, 0.2, 0.6), Color(0.35, 0.55, 1.0), Color(1.0, 0.2, 0.6)][i], 2.6), Vector3(90, 0, 0))
		neon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Seinäpenkki oikealla, kuvia, kasvi ja lamput.
	S.aseta(self, Ravintola.seinapenkki(2.4, Color(0.42, 0.03, 0.08), Color(0.09, 0.05, 0.055), 1.1), Vector3(SISA.x, 0, 0.9), OIK)
	_table(Vector3(SISA.x - 1.05, 0, 0.9), 0.4, Color(0.1, 0.06, 0.07))
	S.aseta(self, K.juliste("AMATÖÖRI-ILTA", Color(0.1, 0.03, 0.08), Color(1.0, 0.8, 0.4), 0, Vector2(0.5, 0.7)), Vector3(-3.45, 1.75, -SISA.y))
	S.aseta(self, Ravintola.taulu(3, Vector2(0.55, 0.4), Color(0.6, 0.45, 0.2)), Vector3(SISA.x, 1.65, -1.3), OIK)
	_lamput([[Vector3(SISA.x, 1.75, -0.65), OIK], [Vector3(SISA.x, 1.75, 2.45), OIK]])
	# Yleisön pöydät lavan edessä, tuolit lavaan päin (-X = lava).
	var seats := []
	for t: Vector3 in [Vector3(-1.9, 0, -1.6), Vector3(-1.9, 0, 0.8), Vector3(0.4, 0, -0.4), Vector3(0.6, 0, 2.0)]:
		seats.append_array(_table_set(t, [Vector3(1, 0, 0)] if t.x < 0.0 else [Vector3(1, 0, 0), Vector3(0, 0, 1)], Color(0.1, 0.06, 0.07),
			Color(0.42, 0.04, 0.09), Vector3.INF if t.x < 0.0 else POLE))
	set_meta("seats", seats)
	for i in 3:
		_lights.append(_light(POLE + Vector3(1.2, 2.6, -1.4 + i * 1.4), [Color(1.0, 0.15, 0.4), Color(0.6, 0.2, 1.0), Color(1.0, 0.3, 0.2)][i], 1.0, 4.5))
	_light(Vector3(0, 2.5, -2.6), Color(1.0, 0.45, 0.5), 0.8, 6.0)
	_light(Vector3(2.0, 2.5, 1.5), Color(0.95, 0.45, 0.55), 0.7, 6.5)
	kabinetti = Kabinetti.new()
	add_child(kabinetti)
	kabinetti.rakenna()


## Cocktaillasi neonputkesta (pinkki lasi, vihreä oliivi) tummalla levyllä. p = keskikohta seinän pinnassa.
func _neonlasi(p: Vector3) -> void:
	var n := Node3D.new()
	S.aseta(self, n, p)
	S.laatikko(n, Vector3(0.5, 0.72, 0.02), Vector3(0, 0, 0.01), Ravintola.musta(0.4))
	var pinkki := K.hehku(Color(1.0, 0.25, 0.6), 2.6)
	K.putkiketju(n, [Vector3(-0.19, 0.27, 0.04), Vector3(0.19, 0.27, 0.04), Vector3(0.0, 0.03, 0.04), Vector3(-0.19, 0.27, 0.04)], 0.011, pinkki, 8)
	K.putkiketju(n, [Vector3(0.0, 0.03, 0.04), Vector3(0.0, -0.27, 0.04)], 0.011, pinkki, 8)
	K.putkiketju(n, [Vector3(-0.12, -0.28, 0.04), Vector3(0.12, -0.28, 0.04)], 0.011, pinkki, 8)
	K.putkiketju(n, [Vector3(-0.13, 0.19, 0.04), Vector3(0.13, 0.19, 0.04)], 0.008, K.hehku(Color(0.35, 0.65, 1.0), 2.4), 8)
	K.putkiketju(n, [Vector3(-0.06, 0.12, 0.05), Vector3(0.16, 0.33, 0.05)], 0.006, K.hehku(Color(1.0, 0.8, 0.4), 2.2), 6)
	S.osa(n, B.sphere(0.03, 14), Vector3(0.02, 0.2, 0.05), K.hehku(Color(0.4, 1.0, 0.4), 2.2))


## Kabinetin E-piste (Maken pelastuksen jälkeen samana iltana, main.gd _kabinetti_day).
func kabinetti_auki(on: bool) -> void:
	if kabinetti == null:
		return
	if on:
		spots["kabinetti"] = [Kabinetti.PISTE, "[E] Kabinetti (Tiffany odottaa)"]
	else:
		spots.erase("kabinetti")


## Amatööriesitys alkaa tai loppuu: tanssija väistää lavan takanurkkaan (ja palaa tankoon).
func set_show(on: bool) -> void:
	if stage_dancer == null:
		return
	if stage_snake != null:  # ennen siirtoa: kesken jäänyt kävely lavalla palauttaa tanssijan lähtöpaikkaansa
		stage_snake.dancing = not on
		stage_snake.new_show()
	else:
		stage_dancer.play("Idle" if on else "Dance", 0.3)
	stage_dancer.position = (Vector3(STAGE.position.x + 0.5, STAGE_Y, STAGE.position.y + 0.6) if on else POLE + Vector3(0.55, STAGE_Y, 0.2))
	stage_dancer.rotation.y = B.yaw_to(Vector3(1, 0, 0.3))
	var body: Node3D = stage_dancer.get_meta("tormays", null)
	if body != null:
		body.position = stage_dancer.position


## Riisutun yläosan heittokohta: lavan etureuna 0,25 m sisäpuolella tanssijan katsesuunnassa (lavan pinnalla).
func _throw_target() -> Vector3:
	var p := POLE + Vector3(0.55, STAGE_Y, 0.2)
	var dir := Vector3(1, 0, 0.3).normalized()
	var t := (STAGE.end.x - 0.25 - p.x) / dir.x
	return Vector3(p.x + dir.x * t, STAGE_Y, p.z + dir.z * t)


## Käärmetanssin vaiheet: yleisö huutaa (kaarmetanssi.gd vaihe).
func _on_show_vaihe(nimi: String) -> void:
	if _seated.is_empty() or not active:
		return
	var lines := {"riisuu": ["Wuuu!", "Jeee!", "Nyt alkaa show!"], "heitto": ["Tänne päin!", "Heitä mulle!"],
		"tupsut": ["Pyöritä!", "Ne pyörii!", "Kato, propellit!"]}
	if not lines.has(nimi):
		return
	var who := _seated.duplicate()
	who.shuffle()
	for i in mini(2, who.size()):
		say(who[i], (lines[nimi] as Array).pick_random(), 2.6)


# --- Väki -------------------------------------------------------------------------

## Istuja: alustava asento heti (Pose.seat), ja jakkaralla (chair, Seat.spot) Pose.sit tarkentaa kontaktit, kun verkko
## on paistettavissa (_tarkenna_istujat). Sohvalla (Marilyn) ei ole Seat.spotia, se jää alustavaan asentoon.
func _seat(look: Dictionary, at: Vector3, face: Vector3, sofa := false, chair: Node3D = null) -> Node3D:
	var c := Looks.make(self, look)
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	c.set_meta("sitting", true)
	Pose.seat(c, face, at + Vector3(0, 0.45 if sofa else SEAT_Y, 0))
	Pose.feet_to_floor(c, at.y, face)
	if chair != null:
		c.set_meta("tuoli", chair)
		_tarkennus.append(c)
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.4))
	add_child(body)
	_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	_seated.append(c)
	return c


## Jakkaran istujat Pose.sit:llä, kun hahmo on ollut puussa 4 ruutua (verkko paistuu, ks. kamppa_interior.gd
## _tarkenna_vieraat). Ajetaan _process:ssa: vapautettu istuja putoaa listalta.
func _tarkenna_istujat() -> void:
	if _tarkennus.is_empty():
		return
	var f := Engine.get_process_frames()
	var lista := _tarkennus
	_tarkennus = []
	for c in lista:
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue
		if not c.is_inside_tree() or f < int(c.get("born_frame")) + 4:
			_tarkennus.append(c)
			continue
		var chair: Node3D = c.get_meta("tuoli")
		Pose.sit(c, chair, Pose.SUORA)
		c.set_meta("istuu_valmis", true)


func _stand(look: Dictionary, at: Vector3, face: Vector3, anim := "Idle") -> Node3D:
	var c := Looks.make(self, look)
	c.position = at
	c.rotation.y = B.yaw_to(face)
	c.play(anim, 0.0)
	c.anim.advance(randf_range(0.0, 2.0))
	var body := StaticBody3D.new()
	body.position = at
	body.add_child(B.capsule_shape(0.3, 1.6))
	add_child(body)
	c.set_meta("tormays", body)  # set_show siirtää törmäyskappaleen hahmon mukana
	_bubbles[c] = B.bubble(c, Vector3(0, 1.85, 0), Color.WHITE, 0.7)
	return c


## Kainuun prikaatin varusmies iltalomalla palvelusasussa (värit kuten rikos/lomamiehet.gd), baretti taskussa.
static func _varusmies(tukka: Color, pituus: float) -> Dictionary:
	return {"shirt": Color(0.42, 0.44, 0.34), "pants": Color(0.29, 0.31, 0.23), "shoes": Color(0.08, 0.08, 0.08), "shoe": "tyokenka",
		"hair": "Hair_Buzzed", "hair_color": tukka, "height": pituus}


func _build_people() -> void:
	var seats: Array = get_meta("seats", [])
	var sofa: bool = get_meta("sofa", false)
	var bz := -HALF.y + 0.55
	match kind:
		"domino":
			bartender = _stand({"shirt": Color(0.15, 0.15, 0.17), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.25, 0.2), "beard": true, "height": 1.86, "belly": 0.6}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			var looks := [
				{"shirt": Color(0.2, 0.22, 0.35), "pants": Color(0.18, 0.2, 0.3), "shoes": Color(0.1, 0.08, 0.06), "shoe": "tyokenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.3, 0.25), "beard": true, "height": 1.8, "belly": 0.7},
				{"shirt": Color(0.08, 0.08, 0.08), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.1, 0.1, 0.1), "shoe": "saapas",
					"hair": "Hair_Long", "hair_color": Color(0.25, 0.18, 0.1), "height": 1.82},
				{"model": "female", "shirt": Color(0.55, 0.1, 0.15), "pants": Color(0.12, 0.12, 0.2), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Long", "hair_color": Color(0.8, 0.7, 0.45), "height": 1.64},
				_varusmies(Color(0.35, 0.25, 0.15), 1.8), _varusmies(Color(0.6, 0.45, 0.25), 1.75),
			]
			for d: Array in [[_varusmies(Color(0.2, 0.14, 0.1), 1.83), Vector3(1.1, 0.02, -0.6), Vector3(1, 0, 0.4)],
				[{"model": "female", "shirt": Color(0.9, 0.2, 0.55), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
					"hair": "Hair_Buns", "hair_color": Color(0.9, 0.8, 0.5), "height": 1.66}, Vector3(2.2, 0.02, -0.6), Vector3(-1, 0, 0.4)]]:
				var c := _stand(d[0], d[1], d[2], "Dance")
				_dancers.append(c)
				_people.append(c)
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"marilyn":
			bartender = _stand({"model": "female", "shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Buns", "hair_color": Color(0.9, 0.8, 0.5), "height": 1.68}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			_people.append(_stand({"shirt": Color(0.1, 0.1, 0.12), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
				"hair": "Hair_SimpleParted", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.78}, Vector3(-HALF.x + 0.35, 0, -2.4), Vector3(1, 0, 0)))
			var dancers := [
				[{"model": "female", "shirt": Color(0.9, 0.2, 0.55), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.9, 0.9, 0.9),
					"hair": "Hair_Long", "hair_color": Color(0.95, 0.85, 0.5), "height": 1.66}, Vector3(-3.4, 0, 0.6), Vector3(1, 0, 0.3)],
				[{"shirt": Color(0.2, 0.45, 0.8), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.15, 0.1, 0.08),
					"hair": "Hair_Buzzed", "hair_color": Color(0.4, 0.3, 0.2), "height": 1.82}, Vector3(-2.2, 0, 0.4), Vector3(-1, 0, 0.3)],
				[{"model": "female", "shirt": Color(0.3, 0.75, 0.6), "pants": Color(0.12, 0.12, 0.2), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.35, 0.2, 0.1), "height": 1.62}, Vector3(-2.0, 0, 1.6), Vector3(-0.5, 0, -1)],
			]
			for d: Array in dancers:
				var c := _stand(d[0], d[1], d[2], "Dance")
				_dancers.append(c)
				_people.append(c)
			var looks := [
				{"model": "female", "shirt": Color(0.95, 0.75, 0.2), "pants": Color(0.1, 0.1, 0.1), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Long", "hair_color": Color(0.2, 0.12, 0.08), "height": 1.65},
				{"shirt": Color(0.55, 0.55, 0.58), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.05, 0.05, 0.05), "shoe": "nauhakenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.5, 0.35, 0.2), "height": 1.8},
				{"model": "female", "shirt": Color(0.15, 0.15, 0.4), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.85, 0.5, 0.25), "height": 1.67},
			]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], sofa, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"kympin_paikka":
			bartender = _stand({"model": "female", "shirt": Color(0.5, 0.15, 0.2), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.15, 0.12, 0.1),
				"hair": "Hair_Buns", "iakas": true, "hair_color": Color(0.75, 0.72, 0.68), "height": 1.62, "belly": 0.5}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			var looks := [Looks.GRANDPAS[0], Looks.GRANDPAS[1],
				{"shirt": Color(0.4, 0.45, 0.3), "pants": Color(0.25, 0.25, 0.3), "shoes": Color(0.15, 0.1, 0.08), "shoe": "tyokenka",
					"hair": "Hair_Buzzed", "old": true, "hair_color": Color(0.6, 0.6, 0.58), "beard": true, "height": 1.76, "belly": 0.8}]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
		"asemanbaari":
			bartender = _stand({"model": "female", "shirt": Color(0.93, 0.93, 0.9), "pants": Color(0.14, 0.2, 0.18), "shoes": Color(0.12, 0.1, 0.09),
				"hair": "Hair_Buns", "hair_color": Color(0.46, 0.3, 0.2), "height": 1.65, "belly": 0.35}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			var looks := [Looks.GRANDPAS[1], _varusmies(Color(0.4, 0.28, 0.17), 1.79),
				{"model": "female", "shirt": Color(0.2, 0.42, 0.5), "pants": Color(0.16, 0.19, 0.32), "shoes": Color(0.88, 0.88, 0.86), "shoe": "lenkkari",
					"hair": "Hair_Long", "hair_color": Color(0.36, 0.22, 0.13), "height": 1.67}]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2])
		"titty_twister":
			bartender = _stand({"shirt": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.05, 0.05, 0.05),
				"hair": "Hair_Long", "hair_color": Color(0.1, 0.08, 0.06), "height": 1.8}, Vector3(0.6, 0, bz), Vector3(0, 0, 1))
			bouncer = _stand({"shirt": Color(0.05, 0.05, 0.06), "pants": Color(0.06, 0.06, 0.07), "shoes": Color(0.03, 0.03, 0.03), "shoe": "saapas",
				"hair": "Hair_Buzzed", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.92, "bulk": 0.6, "shoulders": 0.6, "muscle": 0.4},
				Vector3(HALF.x - 1.6, 0, HALF.y - 1.9), Vector3(-1, 0, 0))
			_people.append(bouncer)
			stage_dancer = _stand(STRIPPARI_LOOK,
				POLE + Vector3(0.55, STAGE_Y, 0.2), Vector3(1, 0, 0.3), "Dance")
			_dancers.append(stage_dancer)
			stage_snake = Kaarmetanssi.new()  # käärmetanssi pyyttonin kanssa
			stage_snake.setup(stage_dancer)
			stage_snake.land_target = _throw_target()
			stage_snake.tanko = Vector3(POLE.x, STAGE_Y, POLE.z)  # tankokävely tangon ympäri
			stage_snake.vaihe.connect(_on_show_vaihe)
			kuristus = MakenKuristus.new()
			add_child(kuristus)
			kuristus.setup(self)
			var looks := [
				{"shirt": Color(0.35, 0.35, 0.4), "pants": Color(0.2, 0.22, 0.35), "shoes": Color(0.1, 0.08, 0.06), "shoe": "tyokenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.4, 0.32, 0.22), "beard": true, "height": 1.78, "belly": 0.6},
				{"shirt": Color(0.6, 0.15, 0.1), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
					"hair": "Hair_Buzzed", "hair_color": Color(0.7, 0.55, 0.3), "height": 1.84},
				Looks.GRANDPAS[2],
				{"shirt": Color(0.15, 0.3, 0.2), "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.1, 0.1, 0.1), "shoe": "nauhakenka",
					"hair": "Hair_SimpleParted", "hair_color": Color(0.2, 0.15, 0.1), "height": 1.76},
				{"model": "female", "shirt": Color(0.9, 0.85, 0.3), "pants": Color(0.1, 0.1, 0.15), "shoes": Color(0.1, 0.1, 0.1),
					"hair": "Hair_Buns", "hair_color": Color(0.5, 0.25, 0.12), "height": 1.66},
			]
			for i in mini(seats.size(), looks.size()):
				_seat(looks[i], seats[i][0], seats[i][1], false, seats[i][2] if (seats[i] as Array).size() > 2 else null)
	_people.append(bartender)
