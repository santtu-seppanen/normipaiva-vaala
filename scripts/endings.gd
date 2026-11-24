extends RefCounted
## Onnellisten loppujen kokoelma (#132): erilaiset onnelliset loput, kerrat ja ensimmäisen kerran päivä.
## Päiväkirjassa (journal.gd) näkyy "Erilaisia onnellisia loppuja X / Y" (löytämättömät ???) ja kaikkien loppujen
## yhteismäärä. main.gd kirjaa lopun _ending(id):llä. 
## Järjestyksessä: [id, nimi, kuvaus].
const ENDINGS := [
	["mokkibileet", "Mökkibileet", "Paapelin kotiviini, Santtu, Sinikka ja Korpi-Kalle. Herätys jostain krapulassa."],
	["savusauna", "Savusaunan löylyt", "Korjattu savusauna, pehmeät löylyt ja järvi perään."],
	["lavatanssit", "Lavatanssit Oulujärvellä", "Humppaveikot soitti, ja jalka nousi kuin nuorena."],
	["karaoke", "Karaokekuningas", "Yleisö taputti, ja baarimikko tarjosi."],
	["kiihdytys", "Kiihdytyksen voittaja", "Vaalantien suoralla mopopojat jäi toiseksi."],
	["pakkahuoneen_veistos", "Pakkahuoneen veistos", "Raahen Pakkahuoneen kadonnut veistos löytyi kellarin laatikosta, ja sanotaan, että kuraattori kantoi sen itse jalustalle."],
	["hanhikiven_rajakivi", "Hanhikiven rajakivi", "Pyhäjoen Hanhikivi seisoo rannalla, ja tarina sen siirtämisestä elää. Kukaan ei voi todistaa mitään, ja hyvä niin."],
	["peruskiven_kapseli", "Peruskiven kapseli", "Rojuniemen peruskiven eteen jäänyt kuparikapseli löytyi laatan alta. Sanotaan, että se on tarina, jonka vartija on kertonut kerran liikaa."],
	["manamansalon_kirkko", "Manamansalon kivijalka", "Manamansalon hautausmaasaaren kivijalalla paloi kynttilä. Sanotaan, että ensimmäinen kirkko seisoi tässä, ja nimestä saa kiistellä."],
	["katja", "Kolmiomittaus Vaalassa", "Sivikki, harppi ja Katjan rivitalo aseman takana. Tero valitti verottajasta vielä aamukahvilla."],
	["rasytuppi", "Räsytuppi", "Kaverit pantiin tuppeen kalsareissa naisen olohuoneessa. Kortit jäivät pöydälle, kalsarit päälle."],
	["lettukunkku", "Lettukunkku", "Eniten kermalettuja minuutissa naisen pöydässä. Voittaja nuoli vatkaimen."],
	["loylykunkku", "Löylykunkku", "Viimeisenä lauteilla, kun kaverit pakenivat pyyhkeet kourassa. Pyyhe putosi, ego ei."],
	["sivikkidisko", "Sivikki-disko", "Pihadisko Sivikin bassojen tahtiin. Katja tanssi sinun kanssasi, ja Timon akku loppui."],
	["karaokekunkku", "Karaokekunkku", "Olohuoneen karaokessa parhaat pisteet rivoimmalla laululla. Naapurit kuulivat sanat."],
]

## Oikeat onnelliset loput: päivä päättyy loppukohtaukseen (mökkibileet). Muut ovat
## legendaarisia hetkiä: saavutuksia, joiden jälkeen peli jatkuu.
const LOPUT := ["mokkibileet"]

var counts := {}  # id -> kerrat
var first_day := {}  # id -> päivä, jolloin saatu ensimmäisen kerran


static func name_of(id: String) -> String:
	for e in ENDINGS:
		if e[0] == id:
			return e[1]
	return id


## Kirjaa lopun; palauttaa true, jos se oli uusi (ensimmäinen kerta).
func record(id: String, day: int) -> bool:
	var new := not counts.has(id)
	counts[id] = int(counts.get(id, 0)) + 1
	if new:
		first_day[id] = day
	return new


static func is_loppu(id: String) -> bool:
	return id in LOPUT


## kind: "" = kaikki, "loppu" = onnelliset loput, "hetki" = legendaariset hetket.
static func _kind_ok(id: String, kind: String) -> bool:
	return kind == "" or (kind == "loppu") == is_loppu(id)


func distinct(kind := "") -> int:
	return counts.keys().filter(func(k): return _kind_ok(k, kind)).size()


func total(kind := "") -> int:
	var n := 0
	for k in counts:
		if _kind_ok(k, kind):
			n += int(counts[k])
	return n


static func max_count(kind := "") -> int:
	return ENDINGS.filter(func(e): return _kind_ok(e[0], kind)).size()


func save_to(cfg: ConfigFile) -> void:
	cfg.set_value("loput", "kerrat", counts)
	cfg.set_value("loput", "eka_paiva", first_day)


## Lataus; ilman tallennettua kokoelmaa vanhat laskurit muunnetaan (päivää ei tiedetä: 0).
func load_from(cfg: ConfigFile) -> void:
	if cfg.has_section_key("loput", "kerrat"):
		counts = cfg.get_value("loput", "kerrat", {})
		first_day = cfg.get_value("loput", "eka_paiva", {})
		return
	counts = {}
	first_day = {}