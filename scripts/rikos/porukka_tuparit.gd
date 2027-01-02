extends "res://scripts/rikos/osa.gd"
## Vaalan tuparit (docs/tarinarunko.md "Laavun porukka", osa B): kun sankarilla on oma kämppä, Joni ja Esa kutsutaan kylään
## kämpän puhelimella (Kaisuan emäntä vastaa) tai laavulla. Joni haetaan mopolla, Esa oikaisee suon yli ja on ovella ensin.
## Ilta on yhtenäinen, eikä sitä tallenneta kesken: tuparit kämpässä (tuparit_game.gd), Siitarin pöytä ja kolmen miehen
## karaoke (karaoke_game.gd), yögolf Siitarin parkista torille (yogolf_game.gd), Roivaisen vieraspeli ja aamu, jolloin sarvet
## ovat seinällä ja lamppu nurkassa (tupari_lahjat.gd). Välikohtaukset: tupari_kohtaus.gd. Tuparien jälkeen pojat soittavat
## kämpälle silloin tällöin, ja uudet tuparit saa viikon välein puhelimella: silloin pojat tulevat omin neuvoin.

const Looks := preload("res://scripts/looks.gd")
const Kohtaus := preload("res://scripts/tupari_kohtaus.gd")
const Tuparit := preload("res://scripts/tuparit_game.gd")
const Rata := preload("res://scripts/yogolf_rata.gd")
const Yogolf := preload("res://scripts/yogolf_game.gd")
const Puhe := preload("res://scripts/porukka_golf_puhe.gd")
const Karaoke := preload("res://scripts/karaoke_game.gd")
const Cut := preload("res://scripts/cutscene.gd")

const LAAVU := "laavun_porukka"
const SOITTO := "puhelin_kaisua"  # sankari soittaa Kaisualle
const POJAT := "puhelin_porukka"  # pojat soittavat kämpälle
const OVELLA := "tuparit"  # vieraat kämpässä, ilta ei ole vielä alkanut
const HAKU := Vector2(15.0 * 60.0, 21.0 * 60.0)
const MOPO_M := 45.0  # mopo on näin lähellä laavun nuotiota: kyyti lähtee
const ALKAA := 19.5 * 60.0
const VALI := 7  # päiviä tuparien välillä
const SOITTO_VALI := 5
const TAKUU_SAKKO := 25.0  # Kiertotie: Hilkan valitus
const LISAHENKILO := 20.0  # Gasthaus
const KUUMUUS := 8.0  # asema: Roivaisen käynti
const TUOPIT := 45.0  # kolme kierrosta, sankarin osuus

const EMANTA_ALO := "Kaisuassa. ...Ai pojille? Ne syö täällä pullaa, niinku joka päivä. JONI! PUHELIN!"
const EMANTA_ODOTTAA := "Kaisuassa. Pojat lähti jo laavulle. Joni on pakannu rinkkaa kaks tuntia. Hae ne pois, että mää saan kahvikupit takas."
const EMANTA_UUSI := "Kaisuassa. Ai sää. Pidätkö sää taas juhlat? JONI! SE ON SE VAALAN MIES!"
const KUTSU := "Joni: \"TUPARIT?! ESA! SILLÄ ON SEINÄT! ...Haetko mut laavulta? Mulla on rinkka.\" Taustalta Esa: \"Mää tuun omia aikojani.\""
const KUTSU_LAAVU := "Joni: \"Oma kämppä? Ovi ja kaikki? TUPARIT!\" Esa: \"Montako huonetta?\" Joni: \"Yks. Se riittää. Mää pakkasin jo.\""
const EI_ESA := ["Esa: \"Ota Joni. Mää oikasen suon yli.\" Joni: \"Se on puol päivää kävelyä!\" Esa: \"Suon yli vähemmän.\"",
	"Esa: \"Mopossa on moottori. En istu semmosen päällä.\""]
const KYYTIIN := "Joni kiipesi mopon taakse rinkka selässä. Esa katsoi suolle päin ja sammutti nuotion."
const MATKALLA := ["Joni: \"Rinkka vetää oikealle. Niinku mun lyönti.\"", "Joni: \"Näitkö? Tuossa ois hyvä par nelonen. Tuo pelto.\"",
	"Joni: \"Onko siellä jääkaappi? Oikee jääkaappi?\"", "Joni: \"Mää vilkutin hirvelle. Se ei vilkuttanu.\"",
	"Joni: \"Jos Esa kävelee, niin se on perillä huomenna. Säästetään sille pullo.\"", "Joni: \"Älä aja kuoppiin. Mulla on tölkkejä.\""]
const PUDOTUS := "Joni jäi kyydistä. Hän kantaa rinkkansa takaisin laavulle ja kertoo Esalle, että se oli vesieste."
const ODOTTI := "Joni ja Esa odottivat kämpällä iltaan ja lähtivät. Tiskit oli tiskattu ja juusto syöty. Kutsu on voimassa."
const TERVE := "Joni: \"Tää on parempi ku klubitalo! Missä radio?\" Esa: \"Ikkuna auki.\""
const TERVE_UUSI := "Joni: \"Sama kämppä, uus ilta! Mulla on uus kasetti.\" Esa: \"Se on sama kasetti.\""

const SIITARI := [
	[["joni", "Kolme tuoppia! Ja karaokelista. Esa laulaa ekana."], ["esa", "En laula."]],
	[["joni", "Yks biisi. Lyhyt. Sää osaat Suo on hiljaa."], ["pelaaja", "Kaikki osaa Suo on hiljaa."], ["esa", "En laula."]],
	[["joni", "No, mää laulan sitten yksin. Kaikki kuustoista säkeistöä."]],
]
const SIITARI_UUSI := [
	[["joni", "Sama pöytä. Sinikka muistaa meijät. Se huokas."], ["esa", "En laula."]],
	[["pelaaja", "Viimeks sää lauloit."], ["esa", "Se oli viimeks."]],
	[["joni", "Kolmas tuoppi. Nyt ollaan hiljaa ja katotaan."]],
]
## Oma laulu: [tavu, sävel, kesto tavuina]. Rivi kerrallaan yksi laulaa: Esa matalalta ja pitkään, Joni korkealta ja paljon.
const LAULU := [
	[["Suo", 0, 3], ["on", 0, 2], ["hil-", 2, 3], ["jaa", 0, 4]],
	[["Väy-", 7, 1], ["lä", 7, 1], ["o-", 9, 1], ["li", 9, 1], ["pit-", 11, 1], ["kä", 9, 1], ["ja", 7, 1], ["pal-", 9, 1], ["lo", 9, 1], ["o-", 11, 1], ["jaan", 7, 3]],
	[["Tu-", 4, 1], ["lin", 4, 1], ["mo-", 5, 1], ["pol-", 7, 1], ["la", 5, 1], ["ja", 4, 1], ["jäin", 5, 2], ["vä-", 7, 1], ["hän", 5, 1], ["pi-", 4, 1], ["dem-", 2, 1], ["mäks", 0, 3]],
	[["Kuu-", 0, 2], ["si", 0, 2], ["ei", 2, 2], ["vas-", 2, 2], ["taa", 0, 4]],
	[["Nor-", 4, 1], ["mi-", 5, 1], ["päi-", 7, 2], ["vä,", 9, 2], ["nor-", 7, 1], ["mi-", 5, 1], ["yyyy-", 4, 2], ["öö", 0, 4]],
	[["Hy-", 2, 2], ["vä", 0, 2], ["on", 0, 5]],
]
const LAULAJAT := ["esa", "joni", "pelaaja", "esa", "kaikki", "esa"]
const LAULUN_NIMI := "Suo on hiljaa"

const TII := [["joni", "Ulos! Ilma! Kukaan ei nuku. Tai kaikki nukkuu. Aivan sama."], ["joni", "Kattokaa. Tää hohtaa. Kakskyt markkaa huoltoasemalta."],
	["esa", "Torilla on lippu."], ["pelaaja", "Miks torilla on lippu?"], ["joni", "Mää kävin vessassa. Kakskytä minuuttia. Kakssataaviiskytä metriä, par viis."], ["esa", "Hiljaa sitten."]]
const TII_UUSI := [["joni", "Yökenttä on auki. Ei jonoa."], ["joni", "Uus pallo. Sama hohto."], ["esa", "Ikkunat on korjattu. Pidetään ne semmosina."]]
const VIERAS_ALKU := ["Iltaa. Mikä laji tämä on?", "Golf.", "Torilla. Kello puol kaks."]
const VIERAS_ESA := {"hiljaa": "Hiljaa pelattu.", "melua": "Melkeen hiljaa pelattu.", "ikkunat": "Ikkunat oli auki. Nyt ainaki."}
const VIERAS_LOPPU := [["roivainen", "...Se meni."], ["joni", "Birdie poliisille!"], ["roivainen", "Mää en oo nähny mitään. Ettekä te. Kotiin."]]

const AAMU := {
	"sisalla": [["pelaaja", "Joni. Kello on yheksän."], ["joni", "...se oli kahen putin väylä..."], ["pelaaja", "Missä Esa on?"]],
	"lahjat": [["pelaaja", "Kuka porasi mun seinään hirvensarvet?"], ["joni", "Tuparilahja. Lamppu on mun tekemä. Se on seiska-rauta. Oli."], ["joni", "Varjostin on Esan hiha."]],
	"ulkona": [["pelaaja", "Nukuitko sää täällä?"], ["esa", "Sisällä on liian kuuma."], ["pelaaja", "Siellä on kakskytä astetta."], ["esa", "Niin."], ["esa", "Hyvä kämppä. Hyvä piha."]],
}
const AAMU_UUSI := {
	"sisalla": [["pelaaja", "Joni. Aamu."], ["joni", "...FORE..."]],
	"lahjat": [],
	"ulkona": [["esa", "Kahvi on valmista. Naapuri lainas keittimen."], ["pelaaja", "Nukuitko taas ulkona?"], ["esa", "Samassa paikassa. Se on hyvä paikka."]],
}
## Poikien soitot kämpälle tuparien jälkeen, vuorotellen.
const SOITOT := [
	"Joni: \"Moi! Mää löin tänään sataviiskytä metriä! Suoraan! Ei ku oikealle, mutta suoraan oikealle!\" Taustalta: \"Kaheksankymmentä.\"",
	"Joni: \"Emäntä lainas puhelinta. Lamppu palaako vielä? Hyvä. Esalla on kylmä käsi.\"",
	"Pitkä hiljaisuus. Hengitystä. \"...Esa tässä. Joni sano, että pitää soittaa. ...Hillat kypsyy. Hei.\"",
	"Joni: \"Mää keksin sen! Kymmenes väylä menee järven yli! Tarvitaan vaan vene ja sata palloa!\"",
	"Joni: \"Isäntä pelas tänään Neittävä Golfin alle parin ja sano, että se oli heinänteon harjotusta. Tuu äkkiä, tää on kriisi.\"",
]

var kyydissa := false  # Joni mopon takana laavulta kämpälle
var odottaa := false  # vieraat ovat kämpässä, ilta ei ole alkanut
var kertoja := 0
var _ilta_day := -100
var _haku_day := -1  # päivä, jolloin Joni haettiin (kyyti ja odotus raukeavat yöllä)
var _soitto_day := -1
var _soittoja := 0
var _palauta := false  # ladattu kyydissä: hahmo takaisin mopon taakse
var _juttu_t := 25.0
var _juttu := 0
var _kesken := false
var _peite: CanvasLayer = null
var ilta := {}  # illan tulokset: tuparit, karaoke, yogolf
var kohtaus: RefCounted = null  # testit
var peli: Node = null
var rata: Node3D = null


func _init() -> void:
	talkers = [SOITTO, POJAT, OVELLA]
	neittavalla = true


func _t() -> Object:
	return game.quests.tarina


func _ko() -> Object:
	return game.rikos_osa("kamppa")


func _laavu() -> Object:
	return game.rikos_osa("porukka")


func avoinna() -> bool:
	return _t().lippu("porukka_loyly") and _ko().koti()


func pidetty() -> bool:
	return _t().lippu("tuparit_pidetty")


## Joni ja Esa ovat matkalla kämpälle tai siellä: laavun leiri on tyhjä (rikos/porukka.gd laavulla).
func poissa() -> bool:
	return kyydissa or odottaa or _kesken


## Uudet tuparit: viikko edellisistä ja kello alle yhdeksän illalla.
func _uusi_syy() -> String:
	if game.day - _ilta_day < VALI:
		return "Joni toipuu vielä, %d päivää" % (VALI - (game.day - _ilta_day))
	return "" if game.clock_min < HAKU.y and game.clock_min > 6.0 * 60.0 else "liian myöhä"


# --- Puhe -------------------------------------------------------------------------------------------------------------

## Kämpän puhelin, kun se ei soi (main.gd _on_kamppa_acted): soitto Kaisualle. "" = ei ketään, kenelle soittaa.
func soita() -> String:
	return SOITTO if avoinna() and not poissa() else ""


## Pojat soittavat kämpälle (rikos/kamppa.gd tarkista_puhelu).
func soittaa() -> bool:
	return pidetty() and not poissa() and game.day - _soitto_day >= SOITTO_VALI and game.day > _ilta_day + 1


## Kämpän puhelimeen vastattiin (kamppa.gd vastaa, ennen keskustelun avausta): seuraava juttu vuorossa.
func vastattu() -> void:
	_soitto_day = game.day
	_soittoja += 1


func hello(who: String) -> String:
	match who:
		SOITTO:
			return EMANTA_UUSI if pidetty() else EMANTA_ODOTTAA if _t().lippu("tuparit_kutsu") else EMANTA_ALO
		POJAT:
			return SOITOT[maxi(0, _soittoja - 1) % SOITOT.size()]
		OVELLA:
			return TERVE_UUSI if pidetty() else TERVE
	return ""


func options(who: String, o: Array) -> void:
	match who:
		SOITTO:
			if pidetty():
				var syy := _uusi_syy()
				o.append(game._opt("tuparit_uudet", "Tuparit tänä iltana. Tuutteko?", syy == "", syy, true))
			elif not _t().lippu("tuparit_kutsu"):
				o.append(game._opt("tuparit_kutsu", "Mulla on oma kämppä. Tuutte tupareihin.", true, "", true))
		POJAT:
			if _uusi_syy() == "":
				o.append(game._opt("tuparit_uudet", "Tuutteko tänä iltana kylään?", true, "", true))
		OVELLA:
			o.append(game._opt("tuparit_alkaa", "Aloita tuparit (klo 19.30)" if game.clock_min < ALKAA else "Aloita tuparit", true, "", true))
			o.append(game._opt("tuparit_odota", "Olkaa ku kotonanne. Mää käyn vielä asioilla."))
		LAAVU:
			if not avoinna() or poissa() or pidetty():
				return
			if not _t().lippu("tuparit_kutsu"):
				o.append(game._opt("tuparit_kutsu_laavu", "Mulla on oma kämppä Vaalassa. Tuparit?", true, "", true))
				return
			var este := _kyyti_este()
			o.append(game._opt("tuparit_joni", "Hyppää kyytiin, Joni", este == "", este, true))
			o.append(game._opt("tuparit_esa", "Hyppää kyytiin, Esa"))


func _kyyti_este() -> String:
	var mt: Node = game.mopo_trip
	if not game._between(game.clock_min, HAKU):
		return "klo 15–21"
	if mt.mopo == null or not mt.mopo.visible or (mt.mopo.global_position as Vector3).distance_to(_laavu().piste(Vector3.ZERO)) > MOPO_M:
		return "mopo ei ole täällä"
	if game._santtu_riding or not (mt.mopo._passenger_look as Dictionary).is_empty():
		return "kyydissä on jo joku"
	return ""


func choose(id: String) -> bool:
	match id:
		"tuparit_kutsu", "tuparit_kutsu_laavu":
			_t().aseta_lippu("tuparit_kutsu")
			game._save_game()
			game._talk_box.reply(KUTSU if id == "tuparit_kutsu" else KUTSU_LAAVU, [game._opt("lopeta", "Lopeta puhelu")] if id == "tuparit_kutsu" else game._talk_options(),
				"Hae Joni laavulta mopolla kämpälle (klo 15–21).")
		"tuparit_esa":
			game._talk_box.reply(EI_ESA.pick_random(), game._talk_options(), "")
		"tuparit_joni":
			game._talk_box.close()
			_kyytiin()
		"tuparit_uudet":
			game._talk_box.close()
			_tulevat_itse()
		"tuparit_alkaa":
			game._talk_box.close()
			aloita()
		"tuparit_odota":
			game._talk_box.close()
			game._on_kamppa_exited()
			game._show_message("Joni ja Esa jäivät kämpälle. Tule takaisin ennen yötä.", 3.0)
		_:
			return false
	return true


# --- Haku laavulta ----------------------------------------------------------------------------------------------------

func _kyytiin() -> void:
	kyydissa = true
	_haku_day = game.day
	_juttu_t = 20.0
	var mt: Node = game.mopo_trip
	mt.mopo.set_passenger(Looks.JONI)
	var l: Node3D = _laavu()._leiri
	if l != null and is_instance_valid(l):
		l.visible = false
		l.process_mode = Node.PROCESS_MODE_DISABLED
	Sfx.play("kilahdus", 0.0)
	game._save_game()
	game._show_message(KYYTIIN, 4.0)


## Kyytiläinen rajan välikohtaukseen (main.gd _on_mopo_raja).
func kyytilainen() -> Dictionary:
	return Looks.JONI if kyydissa else {}


func _tick_kyyti() -> void:
	var mt: Node = game.mopo_trip
	if mt == null or mt.mopo == null:
		return
	var look: Dictionary = mt.mopo._passenger_look
	if _palauta:
		if mt.active and mt.mopo.visible and look.is_empty() and not game._santtu_riding:
			mt.mopo.set_passenger(Looks.JONI)
			_palauta = false
		return
	if look != Looks.JONI:
		kyydissa = false
		game._queue_message(PUDOTUS, 4.0)
		return
	if mt.on_foot == null and absf(mt.mopo.speed) > 3.0 and _juttu < MATKALLA.size():
		_juttu_t -= game.get_process_delta_time()
		if _juttu_t <= 0.0:
			_juttu_t = 38.0
			game._show_message(MATKALLA[_juttu], 3.5)
			Sfx.speak("muu", MATKALLA[_juttu], "Joni")
			_juttu += 1


func tick(_e: bool) -> void:
	if kyydissa and not _kesken and game.state != "cutscene":
		_tick_kyyti()


func aamu(_at_m: bool) -> String:
	if _kesken:
		return ""
	if kyydissa:
		kyydissa = false
		_palauta = false
		if game.mopo_trip != null and game.mopo_trip.mopo != null and game.mopo_trip.mopo._passenger_look == Looks.JONI:
			game.mopo_trip.mopo.set_passenger({})
		return "Joni käveli yöllä takaisin laavulle. Rinkka oli kevyempi."
	if odottaa:
		odottaa = false
		return ODOTTI
	return ""


## Kämpän ovi (main.gd _kamppa_ovi, ennen sisälle menoa): true = kohtaus hoitaa sisälle menon.
func ovelle() -> bool:
	if not kyydissa or _kesken:
		return false
	_kesken = true
	game._act_begin()
	var od: Array = game._kamppa_ovi_paikka()
	var valmis := func() -> void:
		kohtaus = null
		kyydissa = false
		game.mopo_trip.mopo.set_passenger({})
		odottaa = true
		_kesken = false
		game._act_end()
		game._enter_kamppa("ovi")
		game._save_game()
	if od.is_empty():
		valmis.call()
		return true
	game.cutscene.hide_nodes = [game.mopo_trip.mopo, game.walker_out]
	kohtaus = Kohtaus.new(game.cutscene)
	kohtaus.ovella(game.mopo_trip.to_global(od[0]), od[1], _maa, valmis)
	return true


## Asfaltin ja soran paksuus maanpinnan päällä (m): kengät pintaan eikä sen sisään.
static func pinta(vl: Node3D, l: Vector3) -> float:
	l.y = vl.h(l.x, l.z)
	match vl.drive_code(l):
		vl.ROAD:
			return vl.LIFT_ASPHALT
		vl.SHOULDER:
			return vl.LIFT_GRAVEL
	return 0.0


## Vaalan maanpinta maailmassa.
func _maa(p: Vector3) -> Vector3:
	var vl: Node3D = game.mopo_trip.vaala
	var l := vl.to_local(p)
	var y: float = rata.maa(l.x, l.z) if rata != null and is_instance_valid(rata) else vl.h(l.x, l.z) + pinta(vl, l)
	return vl.to_global(Vector3(l.x, y, l.z))


## Kämpässä vieraiden kanssa (main.gd _enter_kamppa): istumaan ja keskustelu auki.
func sisalla() -> void:
	if not odottaa or _kesken:
		return
	game.kamppa_int.phone_ring(false)
	_istumaan()
	game._talk_open.call_deferred(OVELLA, null)


func _istumaan() -> void:
	var look := Looks.JONI.duplicate()
	look.erase("sandels")
	game.kamppa_int.seat_guest(Looks.ESA, "sanky")
	game.kamppa_int.seat_guest(look, "nojatuoli" if _ko().kalusteet.nojatuoli else "ikkuna")


## Uudet tuparit puhelimella: pojat tulevat illaksi omin neuvoin.
func _tulevat_itse() -> void:
	odottaa = true
	_haku_day = game.day
	game.clock_min = maxf(game.clock_min, ALKAA)
	game._day_rhythm()
	Sfx.play("koputus", 0.0)
	game._show_message("Puoli kahdeksalta ovella koputettiin. Joni ja Esa tulivat traktorin kyydissä.", 4.0)
	sisalla()


# --- Ilta -------------------------------------------------------------------------------------------------------------

func aloita() -> void:
	_kesken = true
	ilta = {}
	game.clock_min = maxf(game.clock_min, ALKAA)
	game._day_rhythm()
	_tila("minigame")
	var ki: Node3D = game.kamppa_int
	ki.active = false
	ki.phone_ring(false)
	ki.clear_guests()
	ki.walker.visible = false
	ki.walker.controls_enabled = false
	var g := Tuparit.new()
	g.huone = ki
	g.variantti = _ko().kamppa
	g.uusinta = pidetty()
	g.siemen = randi()
	g.finished.connect(_tuparit_ohi)
	peli = g
	ki.add_child(g)


func _tila(t: String) -> void:
	game.state = t
	game._hud.visible = false
	game._hint.text = ""
	game._mopo_label.visible = false
	game._compass.visible = false


func _tuparit_ohi(r: Dictionary) -> void:
	peli.queue_free()
	peli = null
	if r.get("luovutti", false):
		_kesken = false
		game.state = "in_kamppa"
		game._hud.visible = true
		game.kamppa_int.enter("ovi")
		game.kamppa_int.block_interact(0.8)
		sisalla()
		return
	ilta["tuparit"] = r
	ilta["seuraus"] = _seuraus(int(r.varoitukset))
	game.kamppa_int.leave()
	game.clock_min = maxf(game.clock_min, 21.5 * 60.0)
	game._day_rhythm()
	_siitariin()


## Kiinni jäämisen hinta kämpän mukaan. Palauttaa aamun rivin.
func _seuraus(n: int) -> String:
	var ko := _ko()
	if n == 0:
		return "Kukaan ei valittanut."
	match ko.kamppa:
		"kiertotie":
			var ed: float = ko.takuu
			ko.takuu = maxf(0.0, ko.takuu - TAKUU_SAKKO * n)
			return "Hilkka valitti %d kertaa: takuusta lähti %s mk." % [n, game._eur(ed - ko.takuu)]
		"gasthaus":
			var h: float = minf(game.money, LISAHENKILO * n)
			game.money -= h
			return "Emäntä laskutti lisähenkilöistä %s mk." % game._eur(h)
	_t().muuta("kuumuus", KUUMUUS * n, "tuparit kuulu torille asti")
	return "Roivainen kävi ovella %d kertaa (kuumuus +%d)." % [n, roundi(KUUMUUS * n)]


func _siitariin() -> void:
	_tila("cutscene")
	var si: Node3D = game.siitari_int
	game._jukebox_stop()
	si.ensure_built()
	si.walker.visible = false
	game.cutscene.hide_nodes = [si.walker]
	kohtaus = Kohtaus.new(game.cutscene)
	kohtaus.siitari(si, SIITARI_UUSI if pidetty() else SIITARI, _karaokeen)


func _karaokeen() -> void:
	kohtaus = null
	_tila("minigame")
	var n := minf(game.money, TUOPIT)
	game.money -= n
	game.tilat.add("humala", 0.36)
	game.tilat.add("stressi", 0.1)
	var si: Node3D = game.siitari_int
	si.enter()
	si.walker.visible = true
	si.to_stage()
	si.lavalle([Looks.JONI, Looks.ESA])
	var g := Karaoke.new()
	g.drunk = minf(game._hand_shake(), 0.5)
	g.lava = si
	g.song = LAULU
	g._title = LAULUN_NIMI
	g.line.connect(func(teksti: String) -> void:
		si.set_screen(teksti)
		_laulaja(teksti))
	g.finished.connect(_karaoke_ohi)
	peli = g
	game.add_child(g)


## Laulava seisoo mikillä suu auki, muut huojuvat.
func _laulaja(teksti: String) -> void:
	var si: Node3D = game.siitari_int
	for i in LAULU.size():
		var rivi := ""
		for q: Array in LAULU[i]:
			rivi += str(q[0]).trim_suffix("-")
		if rivi.substr(0, 6) != teksti.replace(" ", "").replace("-", "").strip_edges().substr(0, 6):
			continue
		var kuka: String = LAULAJAT[i]
		var c := {"joni": si.lavalla[0], "esa": si.lavalla[1], "pelaaja": si.walker._body}
		var laulavat: Array = []
		for id: String in c:
			var laulaa: bool = kuka in [id, "kaikki"]
			c[id].play("Idle_Talking" if laulaa else "Idle", 0.3)
			if laulaa:
				laulavat.append(c[id])
		if is_instance_valid(peli) and is_instance_valid(peli.laulu):
			peli.laulu.vuorossa = laulavat
		return


func _karaoke_ohi(score: float) -> void:
	peli.queue_free()
	peli = null
	ilta["karaoke"] = score
	var si: Node3D = game.siitari_int
	si.from_stage(score >= 0.5)
	si.walker.controls_enabled = false
	Sfx.play("aplodit_sali" if score >= 0.5 else "aplodit", -4.0)
	if score >= 0.5:
		game.tilat.add("moraali", 0.1)
	await game.get_tree().create_timer(1.6).timeout
	_tiille()


func _tiille() -> void:
	_tila("cutscene")
	game.clock_min = 23.0 * 60.0 + 30.0
	game.valo_ohitus = _yo_valo
	game._day_rhythm()
	var si: Node3D = game.siitari_int
	game.cutscene.hide_nodes = [game.walker_out]
	kohtaus = Kohtaus.new(game.cutscene)
	kohtaus.tiilla(func() -> Node3D:
		si.lavalle([])
		si.walker.visible = true
		si.leave()
		var vl: Node3D = game.mopo_trip.vaala
		rata = Rata.new()
		vl.add_child(rata)
		rata.rakenna_yo(vl)
		await game.get_tree().process_frame
		return rata, _maa, TII_UUSI if pidetty() else TII, _yogolf)


## Pimeä yö yögolfiin kuten yövahdissa (yovahti_game.gd _valaistus): kesäyön hämärässä hohtava pallo ja katuvalot eivät erotu.
## main.gd _day_rhythm kutsuu tätä (valo_ohitus), kunnes _yo_ohi palauttaa kellon valon.
func _yo_valo() -> void:
	game._sun.light_color = Color(0.55, 0.66, 1.0)
	game._sun.light_energy = 0.2
	game._sun.rotation_degrees = Vector3(-38.0, 130.0, 0)
	game._sky_mat.set_shader_parameter("top_color", Color(0.018, 0.028, 0.075))
	game._sky_mat.set_shader_parameter("horizon_color", Color(0.07, 0.1, 0.19))
	game._sky_mat.set_shader_parameter("cloud_light", Color(0.06, 0.08, 0.13))
	game._env.ambient_light_energy = 0.3
	game._env.fog_light_color = Color(0.04, 0.055, 0.1)
	game._env.tonemap_exposure = 1.25


func _yogolf() -> void:
	kohtaus = null
	_tila("minigame")
	rata.ohita = [(game.walker_out as CollisionObject3D).get_rid()]
	var g := Yogolf.new()
	g.rata = rata
	g.pelaajat = ["joni", "esa", "pelaaja"].map(func(id: String) -> Dictionary: return Yogolf.pelaaja(Puhe.pelaaja(id)))
	g.kerronta = Puhe.KERRONTA
	g.drunk = clampf(game.tilat.value("humala"), 0.35, 0.8)
	g.finished.connect(_yogolf_ohi)
	peli = g
	rata.add_child(g)


func _yogolf_ohi(r: Dictionary) -> void:
	peli.queue_free()
	peli = null
	ilta["yogolf"] = r
	if r.get("luovutti", false):
		_yo_ohi()
		return
	_t().aseta_lippu("yogolf_tehty")
	var maksu := minf(game.money, float(r.get("sakko", 0.0)) + float(r.get("lasit", 0.0)))
	game.money -= maksu
	ilta["maksu"] = maksu
	_tila("cutscene")
	game.clock_min = 1.5 * 60.0
	game._day_rhythm()
	var ik: int = r.get("ikkunat", 0)
	var esa: String = VIERAS_ESA["ikkunat" if ik > 1 else "melua" if ik == 1 or int(r.get("pellit", 0)) > 0 else "hiljaa"]
	var rep := {"alku": [["roivainen", VIERAS_ALKU[0]], ["joni", VIERAS_ALKU[1]], ["roivainen", VIERAS_ALKU[2]], ["esa", esa]], "loppu": VIERAS_LOPPU}
	game.cutscene.hide_nodes = [game.walker_out]
	kohtaus = Kohtaus.new(game.cutscene)
	var ala := "Siitarista torille %d lyöntiä, ikkunoita %d. Roivainen: yksi putti." % [_oma(r), ik]
	kohtaus.vieraspeli(rata, Rata.tiella(178.0)[0], _maa, rep, "VAALAN YÖGOLF", ala, _yo_ohi)


func _oma(r: Dictionary) -> int:
	var t: Array = (r.get("tulokset", {}) as Dictionary).get("pelaaja", [0])
	return int(t[0]) if not t.is_empty() else 0


## Musta peite: yö ja päivän vaihto jäävät kahden kohtauksen väliin näkymättömiin.
func _peita(on: bool) -> void:
	if _peite != null and is_instance_valid(_peite):
		_peite.queue_free()
	_peite = null
	if on:
		_peite = CanvasLayer.new()
		_peite.layer = 120
		var c := ColorRect.new()
		c.color = Color.BLACK
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		_peite.add_child(c)
		game.add_child(_peite)


func _yo_ohi() -> void:
	kohtaus = null
	game.valo_ohitus = Callable()
	_peita(true)
	if rata != null and is_instance_valid(rata):
		rata.queue_free()
	rata = null
	var eka := not pidetty()
	kertoja += 1
	_ilta_day = game.day
	_soitto_day = game.day
	odottaa = false
	_t().aseta_lippu("tuparit_pidetty")
	var intro := "Tuparit: %s" % ilta.get("seuraus", "")
	if ilta.get("maksu", 0.0) > 0.0:
		intro += " Yögolfista maksoit %s mk (ikkunat ja sakko)." % game._eur(ilta.maksu)
	var variantti: String = _ko().kamppa
	game._hud.visible = true
	game._kamppa_morning(intro + "\n")
	game.tilat.add("moraali", 0.3 if eka else 0.2)
	game.tilat.add("stressi", 0.3)
	if not _ko().koti() or game.state != "in_kamppa":  # häätö tai ratsia vei kämpän samana aamuna
		_peita(false)
		_kesken = false
		game._ending("tuparit")
		return
	_aamulla(variantti, eka)


func _aamulla(variantti: String, eka: bool) -> void:
	var viesti: String = game._msg.text
	while game.cutscene.busy or game.cutscene._layer.visible:
		await game.get_tree().process_frame
	var ki: Node3D = game.kamppa_int
	ki.active = false
	ki.phone_ring(false)
	ki.walker.controls_enabled = false
	_tila("cutscene")
	game._msg.text = ""
	game.cutscene.hide_nodes = [ki.walker, game.mopo_trip.mopo]
	kohtaus = Kohtaus.new(game.cutscene)
	kohtaus.peite = _peita.bind(false)
	var od: Array = game._kamppa_ovi_paikka()
	var ovi: Array = [] if od.is_empty() else [game.mopo_trip.to_global(od[0]), od[1]]
	kohtaus.aamu(ki, variantti, ovi, _maa, AAMU if eka else AAMU_UUSI, "TUPARIT" if eka else "TUPARIT %d" % kertoja,
		"Sarvet seinällä, lamppu nurkassa, Esa pihalla." if eka else "Joni lattialla, Esa pihalla. Kaikki ennallaan.", func() -> void:
			kohtaus = null
			_kesken = false
			game.state = "in_kamppa"
			game._hud.visible = true
			ki.enter("sanky")
			ki.block_interact(0.8)
			game._show_message(viesti if viesti != "" else "Joni ja Esa lähtivät aamujunan suuntaan. Kävellen.", 4.0)
			game._ending("tuparit"))


# --- Muu --------------------------------------------------------------------------------------------------------------

func tavarat() -> Array:
	return [["🦌", "Hirvensarvet ja lamppu kämpässä (tuparilahjat)"]] if pidetty() else []


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("rikos_porukka_tuparit", "tila", {"kertoja": kertoja, "ilta": _ilta_day, "haku": _haku_day, "soitto": _soitto_day,
		"soittoja": _soittoja, "kyydissa": int(kyydissa), "odottaa": int(odottaa and not _kesken)})


func load_from(cfg: ConfigFile) -> void:
	var d := _ints(cfg.get_value("rikos_porukka_tuparit", "tila", {}))
	kertoja = d.get("kertoja", 0)
	_ilta_day = d.get("ilta", -100)
	_haku_day = d.get("haku", -1)
	_soitto_day = d.get("soitto", -1)
	_soittoja = d.get("soittoja", 0)
	kyydissa = bool(d.get("kyydissa", 0))
	odottaa = bool(d.get("odottaa", 0))
	_palauta = kyydissa
	_kesken = false
	_juttu = 0
	ilta = {}
	_peita(false)
	if rata != null and is_instance_valid(rata):
		rata.queue_free()
	rata = null
	kohtaus = null
	if game != null:
		game.valo_ohitus = Callable()
