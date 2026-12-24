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
	["ralli", "Jaalangan ihme", "Vaala–Jaalanka-rallin voitto. Santtu luki nuotit ja söi molempien muikut."],
	["kiihdytys", "Kiihdytyksen voittaja", "Vaalantien suoralla mopopojat jäi toiseksi."],
	["hanhikiven_rajakivi", "Hanhikiven rajakivi", "Pyhäjoen Hanhikivi seisoo rannalla, ja tarina sen siirtämisestä elää. Kukaan ei voi todistaa mitään, ja hyvä niin."],
	["manamansalon_kirkko", "Manamansalon kivijalka", "Manamansalon hautausmaasaaren kivijalalla paloi kynttilä. Sanotaan, että ensimmäinen kirkko seisoi tässä, ja nimestä saa kiistellä."],
	["pentin_kyyti", "Pentin kyydissä", "PENTIN BANGBUS keinui parkkipaikalla humpan tahtiin. Mitä tapahtui, jää Pentin ja verhojen väliin."],
	["pentin_kiertue", "Pentin kiertueella", "Kajaani, Kuhmo ja Suomussalmi yhdessä yössä PENTIN BANGBUSILLA. Santtu luulee, että olit kalassa."],
	["katja", "Kolmiomittaus Vaalassa", "Sivikki, harppi ja Katjan rivitalo aseman takana. Tero valitti verottajasta vielä aamukahvilla."],
	["rasytuppi", "Räsytuppi", "Kaverit pantiin tuppeen kalsareissa naisen olohuoneessa. Kortit jäivät pöydälle, kalsarit päälle."],
	["lettukunkku", "Lettukunkku", "Eniten kermalettuja minuutissa naisen pöydässä. Voittaja nuoli vatkaimen."],
	["loylykunkku", "Löylykunkku", "Viimeisenä lauteilla, kun kaverit pakenivat pyyhkeet kourassa. Pyyhe putosi, ego ei."],
	["sivikkidisko", "Sivikki-disko", "Pihadisko Sivikin bassojen tahtiin. Katja tanssi sinun kanssasi, ja Timon akku loppui."],
	["klonkkukunkku", "Klonkkukunkku", "Ukko Nooa soi Katjan saunassa poikien kulkusilla, tahdissa ja puhtaasti. Tero on basso, Timo diskantti."],
	["karaokekunkku", "Karaokekunkku", "Olohuoneen karaokessa parhaat pisteet rivoimmalla laululla. Naapurit kuulivat sanat."],
	["asemalaiturin_hyvastit", "Asemalaiturin hyvästit", "Tiina lähti sunnuntain junalla Ouluun, ja Jussi jäi laiturille vilkuttamaan. Reppu ehti mukaan, ja he lupasivat soittaa."],
	["tynnyrisauna", "Tynnyrisauna", "Keskimmäisen laavun tynnyrisauna korjattu omin käsin. Ensimmäiset löylyt Santun kanssa, ja Korpi-Kalle haistoi savun."],
	# Kaisuan tila (kaisua.gd): työketjut loppuun.
	["kaisuan_heinatalkoot", "Kaisuan heinätalkoot", "Niitetty, karhottu, paalattu ja paalit latoon. Emännän lihakeitto ja isännän saunakaljat."],
	["kaisuan_sato", "Kaisuan sato", "Ohra puitu vanhalla puimurilla ja kuivurissa. Isäntä haistoi jyviä ja nyökkäsi."],
	["kaisuan_kylvot", "Kaisuan kylvöt", "Sänki äestetty ja ohra kylvetty suorin rivein. Isäntä sanoi, että ens kesänä nähdään."],
	["linnan_mulkku", "Mulkku linnan muurissa", "Hilman kahvien jälkeen mummo torkahti penkille, ja Kajaanin linnan muuriin ilmestyi pinkki mulkku. Kukaan ei tiedä, kuka sen teki."],
	["getaway_kajaani", "Getaway-video: Kajaani", "Kamera teipattuna mopon tankoon, torilta Kauppakatua linnalle ja kirjastolle. Poliisi kysyi vain: kuka toi oli?"],
	["getaway_vaala", "Getaway-video: Vaala", "Pilottilasit, tekoviikset ja täysi kaasu Vaalantiellä. Roivainen raapi päätään, ja kasetti kiersi koko kylän."],
	["vhs_kuuluisuus", "Paikallinen VHS-kuuluisuus", "Temppukasetti kiersi Vaalasta Kajaanin torille, ja mummot tunnistivat. Kimmon mukaan se on mennyt Seinäjoellekin."],
	["turnajaiskuningas", "Turnajaiskuningas", "Sankko päässä ja pömpelipeitsi tanassa joka kylän ritari nurin, Neittävältä Kajaaniin. Sir Seppo luovutti kannen."],
	["neittavan_open", "Neittävän Open", "Kolme väylää Kaisuan kesannolla, pokaalina Santun kahvipurkki. Joni, Esa, Kalle, Santtu ja isäntä kisasivat, ja illalla pokaalista heitettiin löylyt."],
	["tuparit", "Tuparit", "Joni kyydissä, Esa suon yli. Humppa soi kämpässä, Esa lauloi Siitarissa, yögolf päättyi torille ja Roivainen puttasi. Aamulla sarvet olivat seinällä ja Esa pihalla."],
	["oma_kamppa", "Oma kämppä", "Muutto pois Santun mökiltä: muuttolaatikot mopolla, mummon nojatuoli ja ensimmäinen yö omassa kämpässä Vaalassa."],
	["oma_talo", "Oma talo", "Hakakatu 14 Lehtikankaalla: välittäjä ojensi avaimet, ja ensimmäisenä iltana lattia natisi omaa natinaansa."],
	# Tarinan loput (luku 8, docs/tarinarunko.md "Loput", rikos/muutto_kajaani.gd): muuttopäivän aamu ratkaisee.
	["tarina_pidatetty", "Pidätetty", "Roivainen odotti muuttokuorman vieressä. Vuoden päästä Santtu haki vankilan portilta: patja on vielä kuistilla."],
	["tarina_perinta", "Perintä", "Uuden kämpän rapussa odotti mopopoikien pomo. Kassi lensi ikkunasta, ja kehä sulkeutui Paapelin pihassa."],
	["tarina_kuriiri", "Kuriiri", "Rahaa ja hieno kämppä Lehtikankaalla, mutta Helena ei vastaa eikä Santtu soita. Huumeet on vaarallisia. Oikeasti."],
	["tarina_harmaa", "Harmaa mies", "Yhteinen kämppä ja koju torilla. Helena katsoi kassalaatikkoa pitkään: mistä nää tavarat oikein tulee?"],
	["tarina_yksin", "Yksin Kajaanissa", "Yksiö, työvuoro ja puhelu Santulle: ens lauantaina saunaan? Helena ohitti kadulla ja hymyili."],
	["tarina_normipaiva", "Normipäivä", "Muuttokuorma Talbotissa, Masa ajoi ja Santtu toi savukalaa. Illalla saunassa Helena näki itsensä uudessa pelissä."],
	["tarina_isanta", "Paapelin isäntä", "Santtu antoi mökin avaimet. Helena muutti Paapeliin, ja sankari istuu kannolla kahvikupin kanssa."],
	["megamanta", "Mega Mantan kuningas", "Mantan Grillin pihapöydässä tulisella enemmän Mega Mantoja kuin jääkäri Heikkinen. Heikkinen laski paperit ja mittasi sämpylät, eikä usko vieläkään."],
	["karolineburg", "Illalliset Karolineburgissa", "Kartanon sali kynttilänvalossa: maljat isännän pöytään, keitto tohtori Lönnrotille ja hiljaa runon aikana. Näin sen on täytynyt mennä, ainakin melkein."],
	["keisarin_kyyti", "Keisarin kyyti", "Vuosi 1819, metsätie Oulujärven rantaan ja ohjakset sinun käsissäsi. Kuopat kierrettiin, kapulasilta ylitettiin hiljaa, eikä keisarin hattu pudonnut."],
	["maken_kesyttaja", "Maken kesyttäjä", "Pyyttoni kiristi, ja Vaalan poika kiersi sen auki. Rami tuli tupakalta liian myöhään ja nyökkäsi hyväksyvästi."],
	["kabinetti", "Titty Twisterin kabinetti", "Make pelastettiin, ja Tiffany kiitti kabinetissa. Mitä tapahtui, jää Maken ja verhojen väliin."],
	["penkkarit", "Penkkarit Kauppakadulla", "Helmikuu, pakkasta neljätoista astetta ja säkki karkkia rekan lavalla. Lapset saivat, mummot saivat ja lehtori sai yhden."],
]

## Oikeat onnelliset loput: päivä päättyy loppukohtaukseen (mökkibileet). Muut ovat
## legendaarisia hetkiä: saavutuksia, joiden jälkeen peli jatkuu.
const LOPUT := ["mokkibileet", "tarina_pidatetty", "tarina_perinta", "tarina_kuriiri", "tarina_harmaa", "tarina_yksin",
	"tarina_normipaiva", "tarina_isanta"]
## Tarinan loput (luku 8): kaikki eivät ole onnellisia, joten ilmoitus on "LOPPU" (main.gd _ending).
const TARINA := ["tarina_pidatetty", "tarina_perinta", "tarina_kuriiri", "tarina_harmaa", "tarina_yksin", "tarina_normipaiva",
	"tarina_isanta"]

## Legendaariset hetket, jotka koetaan lavastettuna kohtauksena (cutscene.gd): ei erillistä ilmoitusta, vaan kohtauksen
## jälkeen hillitty rivi päiväkirjan uudesta tarinasta.
const STAGED := ["kaisuan_sato", "kaisuan_heinatalkoot", "kaisuan_kylvot", "oma_kamppa", "oma_talo", "tuparit"]

var counts := {}  # id -> kerrat
var first_day := {}  # id -> päivä, jolloin saatu ensimmäisen kerran


## [id, nimi, kuvaus] -> kuvaus.
static func desc_of(id: String) -> String:
	for e in ENDINGS:
		if e[0] == id:
			return e[2]
	return ""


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