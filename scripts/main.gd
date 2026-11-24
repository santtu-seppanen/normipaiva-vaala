extends Node3D
## Normipäivä Saloisissa: rakentaa maailman, pyörittää pelin tilaa ja HUDin.
## Tilat: ulkona (kylässä, mökillä ja Vaalassa) tai sisätila (in_shop, in_home, …), cutscene, fight ja minigame.

const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const PlayerBike := preload("res://scripts/player_bike.gd")
const Juntti := preload("res://scripts/juntti.gd")
const ShopInterior := preload("res://scripts/shop_interior.gd")

const Minimap := preload("res://scripts/minimap.gd")
const Inventory := preload("res://scripts/inventory.gd")
const Compass := preload("res://scripts/compass.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Kota := preload("res://scripts/kota.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Fight := preload("res://scripts/fight.gd")
const ChopGame := preload("res://scripts/chop_game.gd")
const SawGame := preload("res://scripts/saw_game.gd")
const BarGame := preload("res://scripts/bar_game.gd")
const LavaGame := preload("res://scripts/lava_game.gd")
const HumppaBand := preload("res://scripts/humppa_band.gd")
const PingisGame := preload("res://scripts/pingis_game.gd")
const PaGame := preload("res://scripts/pa_game.gd")
## Santun hommat mökillä (santun_hommat.gd) ja niiden minipelit.
const Hommat := preload("res://scripts/santun_hommat.gd")
const LaituriGame := preload("res://scripts/laituri_game.gd")
const RanniGame := preload("res://scripts/ranni_game.gd")
const AmpiaisGame := preload("res://scripts/ampiais_game.gd")
const TiskiGame := preload("res://scripts/tiski_game.gd")
## Rasvanappi aseman takana makasiinissa Saloisissa ja Vaalassa (vain aikuisille): salasana luukulle ja peli pimeässä.
const RasvanappiGame := preload("res://scripts/rasvanappi_game.gd")
## Kolmiomittaus (#255): Sytkäri-mätsin osoite kavereiden kanssa Saloisissa ja Vaalassa (kolmiomittaus.gd).
const Kolmio := preload("res://scripts/kolmiomittaus.gd")
const Sytkari := preload("res://scripts/sytkari.gd")
const KolmioKohtaus := preload("res://scripts/kolmio_kohtaus.gd")
const Makasiini := preload("res://scripts/makasiini.gd")
const Reseptit := preload("res://scripts/reseptit.gd")
const Klaffipoyta := preload("res://scripts/klaffipoyta.gd")
## Siitarin baari sisältä (siitari_interior.gd) ja karaoke (karaoke_game.gd).
const SiitariInterior := preload("res://scripts/siitari_interior.gd")
const ApteekkiInterior := preload("res://scripts/apteekki_interior.gd")
## Rautatieasemien odotussali (station_interior.gd): juopot ja narkkarit, rahakätkö viinahörpystä.
const StationInterior := preload("res://scripts/station_interior.gd")
const ASEMA_INT_POS := Vector3(0, 0, -16000)
const KIRPPIS_INT_POS := Vector3(16000, 0, 16000)  # Saloisten seuraintalon kirpputori (kirppis_interior.gd)
const VARASTO_INT_POS := Vector3(-16000, 0, 16000)  # Tokolan vanha varasto (tokola_varasto.gd)
## Valcon kuulokkeet (headphones.gd, #15): autotallista, vaimentavat linnut ja vaarat, soittavat Suno-listaa.
const Headphones := preload("res://scripts/headphones.gd")
const TuppiGame := preload("res://scripts/tuppi_game.gd")
const LettuGame := preload("res://scripts/lettu_game.gd")
const LoylyGame := preload("res://scripts/loyly_game.gd")
const DiskoGame := preload("res://scripts/disko_game.gd")
const IltaKaraoke := preload("res://scripts/ilta_karaoke.gd")
var headphones: Node
## Päivin vanha kännykkä (phone.gd, #16): kodin yöpöydältä, soittaa iskelmiä pienestä kaiuttimesta.
const Phone := preload("res://scripts/phone.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
var phone: Node
var _hp_label: Label
## Raahen baari: Kapteenin Kulma ja Kellari (raahe_interior.gd), taksilla kotoa.
const RaaheInterior := preload("res://scripts/raahe_interior.gd")
## Retkirunko: valikkomatkat kohteisiin (retket.gd rekisteri, retki_*.gd kohtaukset), taksilla kotoa.
const Retket := preload("res://scripts/retket.gd")
const RAAHE_INT_POS := Vector3(-16000, 0, 0)
const RETKI_INT_POS := Vector3(-16000, 0, -16000)  # retkikohteen taskukohtaus (retket.gd), luodaan matkalle lähtiessä
const RAAHE_MENU := {
	"tuoppi": ["Tuoppi hanasta 0,5 l", 7.5, 0.14, 0.1, 0.05],
	"lonkero": ["Lonkero", 7.9, 0.14, 0.1, 0.05],
	"kossu": ["Kossupaukku 4 cl (\"ruukin lääke\")", 6.9, 0.12, 0.08, 0.03],
	"kahvi": ["Kaffet ja korvapuusti", 3.9, 0.0, 0.05, 0.05],
}
const RAAHE_LINES := ["Ruukin porukka nostaa lasit: \"Skooli!\"", "Kapteeni nyökkää ikkunapöydästä.",
	"Baarimikko: \"Ko lasi on tyhjä, tiiät mistä saa lisää.\"", "Kävelykadulla kulkee iltaväkeä kohti Pekkatoria.",
	"Joku räknää tiskillä kolikoita tuopin hintaan.", "Kellarista kuuluu karaokea portaita ylös."]
## Illan pubivisa: kysymys, oikea vastaus ensin, sitten väärät (järjestys sekoitetaan).
const RAAHE_QUIZ := [
	["Kuka perusti Raahen vuonna 1649?", ["Pietari Brahe", "Kustaa Vaasa", "J. L. Runeberg"]],
	["Mikä on Raahen vanhan torin nimi?", ["Pekkatori", "Kauppatori", "Rantatori"]],
	["Mitä raahelainen tekee, kun hän \"räknää\"?", ["Laskee", "Ruokkii lehmät", "Nukkuu päiväunet"]],
	["Mitä terästehtaan masuunissa tehdään?", ["Raakarautaa", "Paperia", "Sahatavaraa"]],
	["Mitä raahelainen sanoo nostaessaan lasin?", ["Skooli!", "Kippis ja kulaus!", "Hölökyn kölökyn!"]],
	["Mikä oli \"retari\" vanhassa Raahessa?", ["Laivanisäntä", "Kalastaja", "Lukkari"]],
	["Kuka veisti Pekkatorin Brahen patsaan (1888)?", ["Walter Runeberg", "Wäinö Aaltonen", "Emil Wikström"]],
	["Mitä raahelainen tarkoittaa sanalla \"kööki\"?", ["Keittiö", "Kuisti", "Kellari"]],
]
const RAAHE_KARAOKE_PRICE := 2.0
const KaraokeGame := preload("res://scripts/karaoke_game.gd")
const PajatsoGame := preload("res://scripts/pajatso_game.gd")
const HedelmapeliGame := preload("res://scripts/hedelmapeli_game.gd")
const SIITARI_INT_POS := Vector3(16000, 0, 0)
const APTEEKKI_INT_POS := Vector3(18000, 0, 0)
## Karaoken rajat (simulaatio --scene=karaokesim: hyvä 92–96 %, keskiverto 79–85 %, rento 60–77 %): "raikuu" vaatii
## keskiverron pelaajan hyvän suorituksen, "kelpo" erottaa rennon pelaajan mokaajasta.
const KARAOKE_RAIKUU := 0.85
const KARAOKE_KELPO := 0.55
const KARAOKE_PRICE := 2.0
const PAJATSO_PRICE := 1.0
## Sinikka Siitarissa (flirttailevaa kuten kotikadulla) ja Päivin puhelu, kun joku on nähnyt.
const SINIKKA_BAR_LINES := [
	"No mutta, naapuri! Täällähän sää iltasi vietät.", "Mää tuun tänne aina torstaisin. Musiikki vie mennessään.",
	"Tanssitaanko? Mää vien, jos sää et osaa.", "Päivi ei varmaan tiedä, että sää oot täällä?",
	"Mulla on ruusut kotona ihan yksin tänä iltana.", "Karaokessa sää olisit varmaan ihan Kari Tapio."]
const PAIVI_SINIKKA_CALLS := [
	"\"Pirjo soitti just, että sää TANSSIT Siitarissa Sinikan kanssa! Kotiin, NYT!\"",
	"\"Mitä sää siellä Vaalassa Sinikan kanssa peuhaat?! Koko kylä puhuu jo!\"",
	"\"Taas se Sinikka! Luuletko, ettei tänne kuulu mitään? Vaalan Facebook-ryhmässä on kuva!\"",
	"\"Sää tarjoot Sinikalle drinkkejä, ja meillä on nurmikko leikkaamatta!\""]
const PAIVI_SINIKKA_SEURA_CALLS := [
	"\"Anna-Liisa soitti just, että sää TANSSIT seuraintalolla Sinikan kanssa! Kotiin, NYT!\"",
	"\"Mitä sää siellä seuraintalolla Sinikan kanssa pyörit?! Koko kylä puhuu jo!\"",
	"\"Taas se Sinikka! Mummot näki teidät lattialla. Luuletko, ettei tänne kuulu mitään?\""]
const PAIVI_MORNING_SINIKKA := ["Siitä Sinikasta puhutaan vielä. Tänään mää pidän sua silmällä.",
	"Kahvi on pöydällä. Kylmänä. Tiedät kyllä miksi. (Sinikka.)"]
const DroneGame := preload("res://scripts/drone_game.gd")
## Mopomatka Paapelista Vaalan Hotelli-Ravintola Siitariin (mopo_trip.gd, vaala.gd): erillinen tasku.
const MopoTrip := preload("res://scripts/mopo_trip.gd")
const TrafficCar := preload("res://scripts/traffic_car.gd")
const Atm := preload("res://scripts/atm.gd")
const VAALA_POS := Vector3(13000, 0, 6000)
## Siitarin baarin tuotteet: id -> [nimi, hinta, humala, stressi, moraali].
const SIITARI_MENU := {
	"karhu": ["Tuoppi Karhua 0,5 l", 6.9, 0.14, 0.1, 0.05],
	"lonkero": ["Hartwallin Lonkero", 7.2, 0.14, 0.1, 0.05],
	"jallu": ["Jallupaukku 4 cl", 6.5, 0.12, 0.08, 0.03],
	"kahvi": ["Kahvi ja munkki", 3.5, 0.0, 0.05, 0.03],
}
## Lama Vaalassa (#58 idea 4): työvoimatoimiston jono Siitarin lähellä (vaala.gd TYOKKARI_ID, ovi "tyokkari"),
## lopettaneiden liikkeiden laput ja pankkiautomaatin oikut (_atm_use: hylätty kortti, laskettu nostoraja).
const TYOKKARI_LINES := ["Sahalta lähti viiskymmentä miestä kerralla. Mää olin yks niistä.",
	"Kolmas kuukausi jonossa. Virkailija tuntee jo mun nimen.", "Vaimo sanoo, että hae etelästä. Mistä etelästä? Siellä on sama.",
	"Pankki vei talon, mutta mopo jäi. Sillä tänne tullaan.", "Kurssi on kuulemma hyvä. Atk-kurssi. Mää en oo ikinä nähny tietokonetta.",
	"Kyläkauppa lopetti, koulu lopettaa, ja nyt mää jonotan tässä.", "EU tuo kuulemma töitä. Kattotaan.",
	"Mun veli lähti Ruotsiin Volvon tehtaalle. Ei soita."]
const TYOKKARI_VIRKAILIJA := [
	["\"Ei ole tällä hetkellä avoimia paikkoja. Täyttäkää tämä lomake ja tulkaa ensi kuussa.\"", "Lomake kolmena kappaleena. Moraali −."],
	["\"Kurssipaikkoja olis: atk-alkeet Kajaanissa. Bussilippu omasta pussista.\"", "Kurssiesite taskuun. Moraali −."],
	["\"Leimataanpa kortti. Seuraava!\"", "Puoli tuntia jonoa yhteen leimaan."],
	["\"Olette väärässä jonossa. Tämä on työttömyysturva. Työnhaku on tuolla.\" Toinen jono on pidempi.", "Moraali −."],
	["\"Kesäksi haetaan marjanpoimijoita. Palkka kilon mukaan.\" Marjat poimit jo ilmaiseksikin.", "Moraali −."]]
var _tyokkari_day := -1
const ATM_LAMA := ["KORTTI HYLÄTTY. Ottakaa yhteys pankkiinne.", "PALVELU EI OLE KÄYTETTÄVISSÄ. Yrittäkää myöhemmin uudelleen.",
	"Tilillä ei ole katetta... ai, ei vaan. Kone sylkäisi kortin takaisin. Kokeile uudestaan."]
const ATM_LIMIT_LAMA := 10.0  # pankki laski nostorajaa
var _atm_lama_day := -1  # päivä, jona automaatin oikku on jo koettu
## Vaalan torin Zabuki: vain baaritiski ja hampurilaiset. id -> [nimi, hinta, humala, stressi, moraali, nälkä].
const ZABUKI_MENU := {
	"tuoppi": ["Tuoppi Lapin Kultaa 0,5 l", 6.5, 0.14, 0.1, 0.05, 0.0],
	"lonkero": ["Lonkero tölkistä", 6.0, 0.14, 0.1, 0.05, 0.0],
	"kossu": ["Kossu 4 cl", 5.0, 0.12, 0.08, 0.03, 0.0],
	"burgeri": ["Zabuki-burgeri", 8.9, 0.0, 0.05, 0.05, 0.5],
	"tupla": ["Tuplajuustoburgeri", 11.5, 0.0, 0.08, 0.08, 0.7],
	"kana": ["Kanaburgeri ja ranskalaiset", 10.9, 0.0, 0.05, 0.05, 0.6],
}
## Vaalan apteekki (apteekki_interior.gd): [nimi, hinta, vaatii reseptin, kipu, humala, moraali]. Kolmiolääkkeet (▲) vain reseptillä (Panacod on vapaa); takaluukulta oksikodonia ja pervitiiniä ilman reseptiä x10 hintaan;
## reseptin saa aarrekätköstä (juopolle viinaa, _take_cache). Ostettu lääke menee reppuun (`laake`) ja otetaan sieltä tai
## T-valikosta (_take_laake). Opiaatti nostaa humalan täysille, pervitiini kiihdyttää kaikkea liikettä PERV_MULT PERV_MIN minuutiksi.
const APTEEKKI_MENU := {
	"panadol": ["Panadol 500 mg", 4.9, false, -0.3, 0.0, 0.0],
	"burana": ["Burana 400 mg", 5.5, false, -0.4, 0.0, 0.0],
	"panacod": ["Panacod", 9.8, false, -0.75, 0.1, 0.05],
	"tramal": ["Tramal ▲ kolmiolääke", 12.4, true, -1.0, 0.2, 0.08],
	"opiaatti": ["Oksikodoni ▲", 24.9, true, -1.0, 1.0, 0.0],
	"perv": ["Pervitiini ▲", 19.9, true, 0.0, 0.0, 0.05],
}
const APTEEKKI_TAKA := ["opiaatti", "perv"]  # takaoven luukulta (vaala.gd apteekki_taka): ilman reseptiä, hinta x APTEEKKI_TAKA_MULT
const APTEEKKI_TAKA_MULT := 10.0
const PERV_MULT := 1.5  # pervitiini: mopo, juoksu, pyöräily ja kävely +50 %
const PERV_MIN := 30.0  # peliminuuttia
## Huumeiden jatkaminen: oksikodoni + Burana, pervitiini + Panadol. Jatkettu avain on "id~n" (n = jatkokertoja, teho 0,5^n):
## yksi annos + yksi jatke antaa kaksi annosta, joiden vaikutus on puolet (T-valikko "Jatka").
const LAAKE_JATKE := {"opiaatti": "burana", "perv": "panadol"}
const LAAKE_JATKO_MAX := 4
## Huumekauppa teineille (lavan pihalla ja torin mopopojille, vain Vaalassa): hinta sama kuin takaovella, teho ei vaikuta hintaan.
## Jatkettu annos voi paljastua: teini huomaa todennäköisyydellä TEINI_KIINNI[jatkoaste] ja syntyy tappelu (_start_teini_fight);
## häviö vie kaikki lääkkeet ja rahat. Paljastuminen ei ole koskaan varma, huonoimmallakaan (90 %).
const TEINI_KIINNI := [0.0, 0.1, 0.3, 0.6, 0.9]
var reseptit := 0  # kipulääkereseptit (kätköstä)
var laake := {}  # reppuun ostetut lääkkeet: APTEEKKI_MENU-id -> kappalemäärä
var klaffipoyta := false  # taitettava klaffipöytä löydetty (Reipparin seinältä tai Zabukin luukun vierestä), jatkaminen reseptikirjan mukaan (klaffipoyta.gd)
var craft_known := {}  # opitut jatkoreseptit: reseptin id -> true (klaffipöydän reseptikirja)
var perv_mult := PERV_MULT  # käytössä olevan pervitiiniannoksen kerroin (jatkettu on heikompi)
var perv_until := -1.0  # pervitiinin vaikutus päättyy (day * 1440 + clock_min)
const ZABUKI_LINES := ["Grilli sihisee. Tiskin takaa huudetaan: \"Tupla valmis!\"",
	"Torilla istuu porukkaa jakkaroilla tuoppi kourassa.", "\"Kastiketta lisää? Talon kastike, ei kysytä mitä siinä on.\"",
	"Joku huutaa radiosta Vaalan pesäpallotulokset.", "\"Mopolla Paapelista? Burgeri päälle ni jaksaa ajaa takasin.\""]
## Gasthaus torin laidalla: huone yöksi, aamu alkaa Vaalasta.
const GASTHAUS_PRICE := 10.0
## Gasthausin ruokalista (Kainuun ruokia). id -> [nimi, hinta, stressi, moraali]. Annos nollaa nälän (_eat(1 - nälkä)).
const GASTHAUS_MENU := {
	"kalakeitto": ["Kalakeitto", 9.5, 0.1, 0.1],
	"kukkoleipa": ["Kukkoleipä (kalakukko)", 7.0, 0.08, 0.1],
	"talkkuna": ["Talkkuna maidolla", 4.0, 0.05, 0.03],
	"rieska": ["Rieska ja voita", 3.5, 0.04, 0.03],
}
const GASTHAUS_LINES := ["Emäntä: \"Aamukahvi kuuluu hintaan. Pullaa saa, jos ehtii ennen Pertti-setää.\"",
	"Emäntä: \"Hiljaisuus kymmenestä. Ja mopot pihaan, ei rappuun.\"",
	"Emäntä: \"Meillä on yöpyny rekkakuskeja, uittomiehiä ja yks kerran kansanedustaja.\""]
const SIITARI_LINES := ["Baarimikko: \"Mopolla Paapelista? Sieltä se Santtukin aina tulee.\"",
	"Jukeboksista soi Eppu Normaali.", "Pöydässä ikkunan vieressä pelataan korttia.",
	"Terassilta näkyy Vaalantie ja Oulujoen silta.", "Baarimikko: \"Karaokelava on tuolla. Uskallatko?\""]
const HuntGame := preload("res://scripts/hunt_game.gd")
const DartsGame := preload("res://scripts/darts_game.gd")
const FishGame := preload("res://scripts/fish_game.gd")
const Muskelivene := preload("res://scripts/muskelivene.gd")
const PaperMap := preload("res://scripts/paper_map.gd")
const Looks := preload("res://scripts/looks.gd")
const OnFoot := preload("res://scripts/on_foot.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Note := preload("res://scripts/note.gd")
const Menu := preload("res://scripts/menu.gd")
const Lawn := preload("res://scripts/lawn.gd")
const PICK_TIME := 2.5  # sienet: pelkkä odotus
## Marjojen poiminta (puolukka, mustikka): kyykky-ylös-näpyttely.
const BERRIES := ["puolukka", "mustikka"]
const PICK_GAIN := 0.075  # oikea painallus oikeaan tahtiin
const PICK_FUMBLE := 0.06  # väärä nappi tai räpellys: marjoja tippuu
const PICK_TOO_FAST := 0.14  # s: nopeampi näpyttely on räpellystä
const PICK_IDLE := 0.8  # s: tauon jälkeen mittari alkaa valua
const PICK_DECAY := 0.12  # mittarin valuminen tauolla (/s)
const GRUNT_GAP_MS := 450  # ähkäisyjen väli vähintään
const BEND_DRAIN := 27.0  # kyykkiminen kuluttaa kuntoa (/s, kumoaa seisomisen palautumisen ja vähän päälle)
const BUCKET_MAX := 8
## Metsän antimet: hinta €/l, ostaja ja nimi.
const GOODS := {
	"puolukka": {"price": 4.0, "buyer": "arto", "name": "puolukoita"},
	"mustikka": {"price": 5.0, "buyer": "arto", "name": "mustikoita"},
	"kantarelli": {"price": 10.0, "buyer": "pekka", "name": "kantarelleja"},
	"herkkutatti": {"price": 8.0, "buyer": "pekka", "name": "herkkutatteja"},
}
const ARTO_LINES := ["Lähekkö puolukkaan?", "Antinsuonkankaalla on puolukkaa ku mettä!", "Mustikkaa löytyy kuusikosta.",
	"Tuu myymään marjat mulle, maksan hyvin!", "Lähekkö huomenna puolukkaan?",
	"K-Marketin vieressä on Sepon varasto. Seppo myy kaiken, mitä romuista irtoaa."]
const PEKKA_LINES := [
	"Perkele, ammuin toissapäivänä neljätoista saatanan kyyhkyä!",
	"Yks oli vittu ihan kalkkunan kokonen, usko pois perkele.",
	"Haulikko lauloi koko helvetin aamun, saatana!",
	"Kyyhkyt ja kantarellikastike, se on perkeleen herkkua.",
	"Tuoppa niitä vitun sieniä, mää ostan kaikki, saatana!",
	"Sanoinko jo perkele että ammuin neljätoista kyyhkyä?",
	"Talvella mää ammun kolmesataa saatanan jänistä!",
	"Kolmesataa jänistä perkele, joka talvi. Pakkaseen ei enää mahdu vittu.",
	"Jäniksiä on niin helvetisti, että ne tulee jo pihalle, saatana!",
	"Tänä talvena voi mennä jo kolmesataaviiskymmentä, perkele."]
## Sinikan tehtävä: kaksi litraa mustikoita piirakkaan, palkaksi uunituore mustikkapiirakka (kerran päivässä).
## Jos Päivi näkee sinut Sinikan pihalla, stressi nousee.
const SINIKKA_BERRIES := 2
const SINIKKA_ASK := ["Voi kulta, mää leipoisin sulle piirakan... mutta mun täyte on ihan lopussa. Toisitko kaks litraa mustikoita? Mää teen sen vaivan arvoiseksi.",
	"Mun uuni on jo kuumana, puuttuu vaan täyte. Tuo kaks litraa mustikoita, niin pääset maistamaan.",
	"Mää tarviin miehen, joka osaa poimia. Kaks litraa mustikoita... ja pehmeällä kädellä, ettei ne litisty."]
const SINIKKA_WAIT := ["Mustikoita, kulta. Kaks litraa. Mää en jaksa odottaa... tai no, sua mää jaksan.",
	"Uuni on kuuma ja minä odotan. Älä anna kummankaan jäähtyä.",
	"Tyhjin käsin? No, katella saa... mutta piirakkaa ei heru ilman mustikoita."]
const SINIKKA_THANKS := ["Voi, kuinka isoja ja mehukkaita! Tässä, piirakka on vielä lämmin... niinku minäkin.",
	"Sää kyllä tiedät, miten nainen ilahdutetaan. Ota piirakka ja tuu huomenna uudestaan... hakemaan lisää.",
	"Näin täyteläisiä marjoja! Ota piirakka. Päivin ei tarvii tietää, kuka sulle leipoo."]
## Sinikka hoitaa puutarhaansa ja puhuu siitä hyvin flirttailevasti.
const SINIKKA_LINES := [
	"Tuu kattomaan mun ruusuja... ne kaipaa hellää kättä. Ja vähän piikittelyä.",
	"Mää kastelen aina illalla. Hitaasti, huolella... ja perusteellisesti joka kolosta.",
	"Kurkut on tänä vuonna tavallista pitempiä. Haluatko nähdä? Saat koskeakin.",
	"Multa pitää kuohkeuttaa perusteellisesti, muuten mikään ei nouse. Sää näytät mieheltä, joka osaa.",
	"Tomaatit kypsyy parhaiten, kun niitä vähän hyväilee. Mää hyväilen joka aamu.",
	"Päivin ei tarvitse tietää, että kävit auttamassa mua kitkemisessä... polvillaan.",
	"Mun kasvimaalla on aina tilaa yhdelle ahkeralle lapiomiehelle. Onko sulla iso lapio?",
	"Voisitko joskus tulla leikkaamaan mun pensasaidan? Se on päässyt vähän villiksi.",
	"Kuumina päivinä kastelen itsenikin puutarhaletkulla. Tuu kattomaan, jos uskallat.",
	"Porkkanat pitää nostaa käsin. Varovasti, mutta päättäväisesti. Mää pidän paksuista.",
	"Mulla on niin vehreää, että vähän hengästyttää. Tuutko istumaan? Aurinkotuolissa on tilaa kahdelle.",
	"Kaikki kasvaa paremmin, kun niille kuiskaa hiljaa ja lämpimästi. Sääkin kasvaisit.",
	"Mun ruusupensas kaipais vähän lannoitetta... ja miehen otetta.",
	"Kurkkuja, kesäkurpitsaa, porkkanaa... mulla on aina jotain pitkää ja kovaa kasvamassa.",
	"Mää en käytä hanskoja. Tykkään tuntea mullan paljain käsin.",
	"Kitkeminen on niin hikistä hommaa. Siksi mää teen sitä näin vähissä vaatteissa."]
const GRILL_TIME := 5.0
const SAVE_PATH := "user://normipaiva.cfg"

const INTERIOR_POS := Vector3(3000, 0, 0)
const MOKKI_POS := Vector3(6000, 0, 0)  # erillinen tasku, tavoitettavissa vain taksilla kotoa
## Mökki on Vaalan Neittävän kylällä (Kaisuantie 62, 64,5055 N 26,6672 E) ja koti Saloisissa (Järvikuja 1, 64,6431 N
## 24,4766 E). Pelissä mökki on erillinen tasku, joten välimatka niiden välillä on oikea linnuntie (n. 106 km itään).
## Mökillä pääpelin tehtävät (kauppareissu, jemmat, aika, vaarat) eivät etene eivätkä näy HUD:ssa.
const MOKKI_AREA_R := 700.0
const HOME_MOKKI_KM := 105.7
var _list_pending := false  # päivä alkoi mökiltä: Päivin värilista kerrotaan kotiin palatessa
## Mökin sisätila (mokki_interior.gd) omassa taskussaan; kuistin ovelta E vie sisään.
const MokkiInterior := preload("res://scripts/mokki_interior.gd")
## Savusaunan korjaus (Santun homma "saunakorjaus", saunakorjaus_game.gd): kivet rannalta, kiuas ja lauteet sisällä,
## tervaus takaseinällä, savuluukku ja ovi terassilla. Korjattu sauna lämpiää normaalisti (mokki.sauna_fixed).
const SaunaKorjaus := preload("res://scripts/saunakorjaus_game.gd")
const RonttonenGame := preload("res://scripts/ronttonen_game.gd")
const HanhikiviLegenda := preload("res://scripts/hanhikivi_legenda.gd")
const PakkahuoneLegenda := preload("res://scripts/pakkahuone_legenda.gd")
const PeruskiviLegenda := preload("res://scripts/peruskivi_legenda.gd")
const ManamansaloLegenda := preload("res://scripts/manamansalo_legenda.gd")
const WanharaaheLegenda := preload("res://scripts/wanharaahe_legenda.gd")
const KuvakirkkoLegenda := preload("res://scripts/kuvakirkko_legenda.gd")
const KuvakirkkoGame := preload("res://scripts/kuvakirkko_game.gd")
const VanhaherraLegenda := preload("res://scripts/vanhaherra_legenda.gd")
const SukellusGame := preload("res://scripts/sukellus_game.gd")
const KarhutLegenda := preload("res://scripts/karhut_legenda.gd")
const KarhuGame := preload("res://scripts/karhu_game.gd")
const VaalaEsitys := preload("res://scripts/vaala_esitys.gd")
const HiidenporttiLegenda := preload("res://scripts/hiidenportti_legenda.gd")
const PyhakoskiLegenda := preload("res://scripts/pyhakoski_legenda.gd")
const MesseniusLegenda := preload("res://scripts/messenius_legenda.gd")
const KalajokiLegenda := preload("res://scripts/kalajoki_legenda.gd")
const RaateLegenda := preload("res://scripts/raate_legenda.gd")
const Korkit := preload("res://scripts/korkit.gd")
const RantapalloGame := preload("res://scripts/rantapallo_game.gd")
const RotkoGame := preload("res://scripts/rotko_game.gd")
const Endings := preload("res://scripts/endings.gd")
const Quests := preload("res://scripts/quests.gd")
const Journal := preload("res://scripts/journal.gd")
const Matkaopas := preload("res://scripts/matkaopas.gd")
const PiirakkaGame := preload("res://scripts/piirakka_game.gd")
const KORJAUS_VAIHEET := {"kiuas": "kiuaskivet", "lauteet": "lauteiden laudat", "terva": "seinien tervaus", "luukku": "savuluukku ja ovi"}
const GARAGE_INT_POS := Vector3(-9000, 0, 3000)
const BIKE_TUNE := 1.1  # työpöydällä huollettu pyörä: huippunopeus ja kiihtyvyys päivän ajan
const WINE_LOCK_DAYS := 3
## Paapelin kotiviini mökin pöntön takana olevassa saavissa: samat ainekset (marjat mökin metsästä, hiiva Santun jääkaapista,
## sokeri Santun keittiön kaapista – Santun hermot kiristyvät – tai kaikki Vaalan kaupasta), lisäksi Korpi-Kallen
## korpihiiva (5 pv). Kotona annettu lupaus ei estä: Santtu muistuttaa, mutta haluaa itsekin viiniä. Valmis viini =
## mökkibileet (onnellinen loppu) Santun, Sinikan ja Korpi-Kallen kanssa, herätys laiturilta, savusaunasta tai
## metsästyslavalta ja oma lupaus (lukko, unohtuu kuten kotona WINE_LOCK_DAYS päivässä).
const KORPIHIIVA_PRICE := 3.0
const SUGAR_HERMO := 6.0
const MWINE_WAKE := {
	"laituri": ["Heräsit laiturilta märkänä, makuupussi puoliksi järvessä. Joutsenet katsoo paheksuen.", Vector3(8.9, 0, 52.0)],
	"savusauna": ["Heräsit savusaunan lauteilta noen peitossa. Kiuas on vielä lämmin.", Vector3(5.6, 0, 19.4)],
	"lava": ["Heräsit metsästyslavalta. Miten sää tänne kiipesit?!", Vector3(-30.0, 0, 7.0)],
}
const WINE_WAKE := {
	"pekka": "Heräsit Pekan saunan lauteilta pyyhe päässä. Pekka kuorsaa kuistilla kyyhkynsulka hiuksissa.",
	"arto": "Heräsit Arton Hyundain takapenkiltä. Arto keittää kahvia eikä katso silmiin.",
	"sinikka": "Heräsit Sinikan sohvalta kukkapeiton alta. Sinikka hymyilee merkitsevästi.",
}
const WcGame := preload("res://scripts/wc_game.gd")
const ShopChaser := preload("res://scripts/shop_chaser.gd")
## Pöntöllä kysytään Saloisten tapaan: ykkönen vai kakkonen.
const WC_ASK := ["No nii. Onko pikkunen vai isompi hätä?", "Mitäs sää, ykköstä vai kakkosta?",
	"Kumpi on, pissa vai kakka? Ei tartte hävetä.", "Pikkunen asia vai iso asia? Kerro nyt."]
const HOME_INT_POS := Vector3(-9000, 0, 0)  # kodin sisätila, erillinen tasku
const MOKKI_INT_POS := Vector3(9000, 0, 0)
## Kymppiuutiset nauhalta (onnellinen loppu): videonauhuri ajastetaan ennen klo 22, uutiset nauhoittuvat
## NEWS_AT…NEWS_END, ja sen jälkeen sohvalle eteisen kaapin kaljan kanssa.
const NEWS_AT := 22.0 * 60.0
const NEWS_END := 22.0 * 60.0 + 25.0
var _tape_day := -1  # päivä, jona Kymppiuutiset on ajastettu nauhalle
const TV_SHOWS := ["Salkkarit: Kaikki riitelee taas.", "Kauniit ja rohkeat: Ridge on hämmentynyt.", "Uutiset: sadetta luvassa.",
	"Hirviketju: kolme hirveä, kaksi ohi.", "Ostoskanava: veitsiä, jotka leikkaa tomaatin ja kengän."]
var mokki_int: Node3D
var home_int: Node3D
var _home_prev := "ulkona"  # tila ennen kotiin menoa
var garage_int: Node3D
var _garage_prev := "ulkona"
var bike_in_garage := false  # pyörä tallissa: piilossa ja turvassa varkailta
var _bike_garage_saved := false
var _bike_tuned := false
var has_yeast := false
var has_turbo := false
var has_sugar := false
var _sugar_taken := false  # keittiön kaapista: Päivi huomaa aamulla
var wine_start := -1  # päivä, jona viini laitettiin käymään (-1 = saavi tyhjä)
var wine_days := 0
var wine_locked := false  # viinibileiden jälkeen: ei enää ikinä
var wine_lock_day := -1  # päivä, jona lupaus annettiin
var wine_endings := 0
var has_korpihiiva := false
## Saaviin jo lisätyt ainekset (koti / paapeli): marjat (l), hiiva ("" / hiiva / turbo / korpi), sokeri. Ainekset
## kaadetaan saaviin yksitellen (E saavilla avaa valikon), ja kun kaikki on sisällä, liina päälle ja käymään.
var vat_mix := {"koti": {"marjat": 0, "hiiva": "", "sokeri": false}, "paapeli": {"marjat": 0, "hiiva": "", "sokeri": false}}
var mwine_start := -1  # Paapelin viinisaavi
var mwine_days := 0
var mwine_locked := false
var mwine_lock_day := -1
var mwine_endings := 0
## Mökin metsän marja- ja sienipaikat (Mokki.forage_positions): kuten world.forage, Santtu merkitsee karttaan.
var mokki_forage: Array = []
var mokki_forage_revealed := false
var siitari_int: Node3D
var apteekki_int: Node3D
var asema_int: Node3D
var kirppis_int: Node3D
var varasto_int: Node3D
var tokola: RefCounted  # Tokolan varasto ja kauppiaan aarteen legenda (tokola.gd, #120)
var aaro: CharacterBody3D  # vanha tokolalainen Aaro
var mirkku: CharacterBody3D  # Mirkku laavupolulla (Looks.MIRKKU)
var mirkku_tent: Node3D  # Mirkun teltta Tarpion laavun vieressä (teltta.gd)
var kolmio := Kolmio.new()  # kolmiomittauksen tila (#255)
var pannu: RefCounted  # legenda: Sulon isän kadonnut pannu (sulo_pannu.gd, #130)
var kertun: RefCounted  # legenda: Kertunkankaan rauta (kertun_rauta.gd, #122)
var lemmikki: RefCounted  # Lemmikki Enkelit ja Pörrön muistokyltti (lemmikki_enkelit.gd, #148)
var kanttori: RefCounted  # legenda: Kanttorilan yösävel (kanttori_legenda.gd, #144)
var kuningas: RefCounted  # legenda: Kuninkaan tapuli (kuningas_legenda.gd, #126)
var pakkahuone: RefCounted  # legenda: Pakkahuoneen veistos (pakkahuone_legenda.gd, #250 P5)
var peruskivi: RefCounted  # legenda: Rautaruukin peruskivi (peruskivi_legenda.gd, #250 P6)
var kuvakirkko: RefCounted  # Paltaniemen kuvakirkon piilokuvat (kuvakirkko_legenda.gd, #250 P9)
var tietokonemuseo: RefCounted  # Saloisten tietokonemuseo ja Pong (tietokonemuseo_legenda.gd, #250 P10)
var karhut: RefCounted  # Kuhmon karhukätkö (karhut_legenda.gd, #250 P12)
var hiidenportti: RefCounted  # Hiidenportin rotko (hiidenportti_legenda.gd, #250 P13)
var pyhakoski: RefCounted  # Pyhäkosken kylä (pyhakoski_legenda.gd, #250 P16)
var messenius: RefCounted  # Kajaanin linna ja Messenius (messenius_legenda.gd, #250 P17-P18)
var kalajoki: RefCounted  # Kalajoen Hiekkasärkät, rantajalkapallo (kalajoki_legenda.gd, #250 P19)
var korkit: RefCounted  # pullonkorkkien keräily (korkit.gd, #290)
var raate: RefCounted  # Raatteen Portti, talvisodan muistopaikka (raate_legenda.gd, #250 P20)
var vanhaherra: RefCounted  # Raahen satama: Vanha herra ja sukellus (vanhaherra_legenda.gd, #250 P11)
var wanharaahe: RefCounted  # Wanha Raahe -kävelykierros ja ovikuva (wanharaahe_legenda.gd, #250 P8)
var manamansalo: RefCounted  # legenda: Manamansalon muistokirkko (manamansalo_legenda.gd, #250 P7)
var hanhikivi: RefCounted  # legenda: Hanhikiven rajakivi (hanhikivi_legenda.gd, #250 P4)
var olavi: RefCounted  # legenda: Olavinmarkkinoiden hopea (olavi_legenda.gd, #124)
var olavi_pappa: CharacterBody3D
var pyhimys: RefCounted  # legenda: Palon yön pyhimys (pyhimys_legenda.gd, #125)
var hoitaja: CharacterBody3D
var suntio: CharacterBody3D
var kynttilanainen: CharacterBody3D
var aarni: RefCounted  # legenda: Lapinraunion aarnivalkea (aarnivalkea.gd, #139)
var endings: RefCounted  # onnellisten loppujen kokoelma (endings.gd, #132)
var quests: RefCounted  # tarinan luvut ja sivutehtävät (quests.gd, #132)
var _journal: Control  # Normipäiväkirja ja reppu yhtenä vihkona (O / I), journal.gd
var _matkaopas: Control  # Matkaopas (B), matkaopas.gd; saadaan taksikuskilta
var _pannu_node: Node3D  # kuparin läikkä Pilkkarinnevalla (näkyy kun legenda on kuultu)
var raahe_int: Node3D
var retki_int: Node3D  # käynnissä olevan retken kohtaus (retket.gd), muuten null
var _raahe := {}  # illan tapahtumat Raahen baarissa (kädenvääntö, visa, karaoke)
var _quiz: Array = []  # visan kysymykset [kysymys, vaihtoehdot sekoitettuna, oikea]
var _quiz_i := 0
var _quiz_right := 0
var _paivi_call_t := -1.0  # Päivin motkotuspuhelu tulossa (s), kun Sinikan kanssa on peuhattu
var _sinikka_gossip := false  # aamulla vielä motkotusta ja Päivi nopeampi
var _paivi_mad := false  # juoru: Päivi on huomenna vauhdissa
var _paivi_mad_day := -1  # päivä, jona Päivi on vauhdissa (tallennetaan)
var _paivi_call_kind := "sinikka"  # Päivin puhelu Siitariin: "sinikka" tai "santtu" (Santtu kantelee hommista)
var _santtu_gossip := false  # Santtu soitti Päiville: kotona aamulla motkotusta ja Päivi nopeampi
var _mokki_prev := "ulkona"
var _slept_mokki := false
var shop_door := Vector3.ZERO  # Saloisten K-Marketin oven edusta
var home_door := Vector3.ZERO  # kodin etuoven portaiden edusta (kotiin meno, eteisen kaappi, Päivin ostokset, haava)
var home_back_door := Vector3.ZERO  # takaovi takapihalle (etuovea vastapäätä)
const HOME_DOOR_ZONE := 3.0  # Päivin ostosten luovutus ja haavan hoito ovella
var _shop_exit_frame := -1  # ulos tullessa painettu E ei vie heti takaisin sisään
var _shop_prev := "ulkona"  # tila ennen kauppaan menoa
const DOOR_RADIUS := 1.8  # kotiovi: tyhjin käsin tästä sisään (eteisen jemma on ovesta 4,8 m, ei päällekkäin)
const SHOP_DOOR_R := 2.4  # Saloisten K-Marketin ovi: tästä sisään (E)
## Päivin motkotus rahasta (lama): aamun lapussa rahan kanssa joskus.
const PAIVI_RAHA := ["Ja kuitti mukaan! Pankista soitettiin taas lainasta.", "Ei mitään turhaa. Meillä ei oo varaa sun kaljoihin.",
	"Sähkölasku tuli. Laske ne kolikot tarkkaan.", "Rahat on tiukilla, joten EI kaljaa näillä!",
	"Naapurin Arton työpaikalla on taas yt:t. Säästetään."]
## Päivi, kun kotiin tullaan ilman hänen ostoksiaan.
const PAIVI_NO_SHOPPING := [
	"Missä mun ostokset?!",
	"Ja kauppalista? Mää kirjotin sen ihan sulle, ja sää tuut tyhjin käsin!",
	"Missä ne mun tavarat on? Unohtuko taas?",
	"Ookko sää ees käyny kaupassa? Mun ostokset puuttuu kokonaan!",
]
const START_MONEY := 20.0
const BAR_ROUND := 6.0  # kädenväännön häviäjä tarjoaa kierroksen
const TAXI_RADIUS := 3.5
const BAR_POS := Vector3(0, 0, -4200)  # baarin minipeli kaukana kartan ulkopuolella
const PINGIS_POS := Vector3(-3000, 0, 300)  # mökin pingisnäyttämö kaukana kartan ulkopuolella (tappelun vieressä)
const CHOCO_CHANCE := 0.5  # suklaa lepyttää Päivin
const CHOCO_MONEY := 5.0  # leppynyt Päivi antaa aamulla ylimääräistä
const BEER_PRICE := 12.90
const PEKKA_RIDE_PRICE := 10.0  # tai kalja: Pekan kyyti mökille
const SAUNA_TALK_RADIUS := 30.0  # etäisyys, jonka sisällä Santun ympäristöpuheet voivat laueta

var player: CharacterBody3D
var wife: CharacterBody3D
var juntti: CharacterBody3D
var interior: Node3D
var state := "ulkona"
var _kuutonen_day := -1  # päivä, jona kuutonen ostettiin (kotiinpaluu kuutosen kanssa = päivän onnistuminen)
var money := START_MONEY
var beers := 0
## Vuorokausikello (#84): pelin kellonaika minuutteina vuorokauden alusta. Vuorokausi kestää tunnin oikeaa aikaa
## (CLOCK_RATE pelin minuuttia per oikea sekunti), kello kulkee aina pelatessa (tauko ja valikot pysäyttävät puun),
## matkat ja välianimaatiot hyppäävät eteenpäin (_advance_clock). Päivä alkaa DAY_START. Näkyy HUD:ssa
## rannekellona (clock_hud.gd) ja repun tietosivulla.
const ClockHud := preload("res://scripts/clock_hud.gd")
const CLOCK_RATE := 1440.0 / 3600.0
const CLOCK_FAST := 8.0  # kiihdytyksen kerroin (time_fast-näppäin): vain kello, ei fysiikka
var _clock_fast := false
const DAY_START := 8.0 * 60.0
const HOP_RAAHE := 10.0  # taksi Saloisista Raaheen (8 km)
const HOP_VAALA := 150.0  # auto- tai taksimatka Saloisten ja Vaalan välillä
const HOP_MOPO := 20.0  # mopomatka Neittävältä Vaalaan tai takaisin
## Tappelun häviö ei päätä päivää: tyrmäys vie aikaa, kipu, moraali ja maine kärsivät.
const KO_MINUTES := 60.0
var clock_min := DAY_START
## Aukioloajat (#85): paikka -> [aukeaa, sulkeutuu] minuutteina vuorokauden alusta (loppu ennen alkua = yli
## puolenyön). Tarkistus ovella ja mopomatkan kohteessa, taksi varoittaa, ja sulkemisaikaan sisällä kehotetaan
## lähtemään: baareista ja lavalta ohjataan ulos CLOSE_GRACE minuutin päästä, kaupassa kauppias vain hoputtaa.
## Pankkiautomaatti ja Hotelli Siitarin vastaanotto ovat aina auki.
const OPEN_HOURS := {
	"kauppa": Vector2(7 * 60, 21 * 60),   # K-Market (Saloinen) ja K-Market Tervaportti (Vaala)
	"alko": Vector2(9 * 60, 18 * 60),     # Alkon hylly Tervaportissa
	"siitari": Vector2(11 * 60, 2 * 60),  # Hotelli-Ravintola Siitarin baari
	"raahe": Vector2(14 * 60, 2 * 60),    # Kapteenin Kulma ja Kellari
	"lava": Vector2(20 * 60, 1 * 60),     # Oulujärven lavan tanssit
	"apteekki": Vector2(9 * 60, 17 * 60), # Vaalan apteekki
}
const OPEN_NAMES := {"kauppa": "K-Market", "alko": "Alko", "siitari": "Siitari", "raahe": "Kapteenin Kulma", "lava": "Lavatanssit", "apteekki": "Apteekki"}
const CLOSE_GRACE := 15.0
var _closing_at := -1.0  # sulkemisvaroituksen kellonaika (sisällä), -1 = ei varoitettu
var _closing_nag := 0.0
## Ilta ja yön raja (#86): klo 22 alkaen ilta (väsymys kasvaa), klo 2 sammutaan siihen missä ollaan. Kahvi
## (NIGHT_COFFEE min/kuppi) ja alkoholi (päivän humalan huippu, NIGHT_DRUNK min täydestä humalasta) siirtävät rajaa
## enintään NIGHT_EXTRA_MAX, eli klo 4 asti. Herätys klo 10 paikasta riippuen; humalasta krapula kuten ennenkin.
const EVENING_AT := 22.0 * 60.0
const PASS_OUT_AT := 2.0 * 60.0
const NIGHT_COFFEE := 45.0
const NIGHT_DRUNK := 150.0
const NIGHT_EXTRA_MAX := 120.0
const PASS_OUT_WAKE := 10.0 * 60.0
var _night_coffee := 0
var _humala_peak := 0.0  # tänään juotu humala (aamun krapulan pohjahumala ei laske)
var _humala_base := 0.0
var _night_warned := 0  # 1 = ilta ilmoitettu, 2 = viimeinen varoitus
## Vuorokausirytmi (#87): aurinko, taivas, valo ja usva kellon mukaan (kesäyö ei pimene, vain sinertää), katuvalot
## illalla, Päivi teillä koko päivän ja yöllä kotona nukkumassa, naapurit yöllä sisällä. Päivitys DAY_RHYTHM_STEP välein.
const DAY_RHYTHM_STEP := 0.25
const NEIGHBORS_INSIDE := Vector2(23.0 * 60.0, 7.0 * 60.0)
const LAMPS_ON := Vector2(21.5 * 60.0, 4.5 * 60.0)
var _rhythm_t := 0.0
var _wife_phase := ""
var _sky_mat: ShaderMaterial
var _clock_hud: Control
var wife_alerted := false
## Anna-Liisa käräytti kaupassa: Päivi lähti heti autolla kaupalle. Kaupassa vaarat ovat pysähdyksissä, joten matka
## lasketaan ulos tultaessa: [hälytyksen hetki (ms), Päivin paikka silloin]. Tyhjä = ei matkalla.
var _wife_bust: Array = []
const WIFE_BUST_SPEED := 9.5  # keskinopeus tieverkolla (m/s): suora matka on mutkia lyhyempi

var _stats: Label
var _status: Label
var _hint: Label
var _msg: Label
var _note: Control  # Päivin heippalappu (note.gd): päivän alun ohjeet
var _msg_time := 0.0
var _sus_box: Control
var _sus_bar: ProgressBar
var _minimap: Control
var _inventory: Control  # reppu (I / Tab), inventory.gd
## Drooni (drone_game.gd): alusta kotipihalla, akku latautuu maassa, törmäys rikkoo päiväksi. Ilmakuvat kerätään
## kokoelmaksi, ja Pannu-Sulon pontikkapannu merkitään karttaan, kun se on kuvattu ilmasta.
const DRONE_CHARGE_S := 240.0  # tyhjästä täyteen
## Mökillä sama drooni lennetään pihan alustalta: omat ilmakuvat (id:t m_-alkuisia, samassa kokoelmassa).
## Järvet ja lammet lisätään karttadatasta (ks. _mokki_drone_names).
const MOKKI_DRONE_POIS := {
	"m_mokki": "Mökki, Kaisuantie 62", "m_savusauna": "Savusauna", "m_poreamme": "Palju", "m_keittio": "Kesäkeittiö",
	"m_laituri": "Laituri Likasella", "m_lava": "Metsästyslava", "m_santtu": "Santtu pihatuolilla",
	"m_kalle": "Korpi-Kallen pannu!",
}
const MOKKI_DRONE_R := 620.0  # lentoalueen säde mökiltä (maisema jatkuu vähän pidemmälle)
var drone_battery := 1.0
var drone_broken_day := -1
var _mokki_drone_cache := {}
var _mokki_lakes := {}  # id -> paikallinen piste järven pinnalla
var drone_photos: Array = []
var pontikka_found := false
## Mökin metsän viinakätköt (Mokki.VIINA): löydetyt id:t ja repussa olevat pullot. Säilyvät pelikerrasta toiseen.
var viina_found: Array = []
var viina_pullot := 0
const VIINA_OPEN_R := 2.0
var _drone: Node3D
var mopo_trip: Node3D
## Vaalassa (mopomatka, Siitari, Tervaportti, lava): sama pelitila kuin kylässä ja mökillä (ulkona),
## pelaajana mopo tai sen vierestä kävelevä. Kylän omat asiat odottavat Saloisissa kuten mökillä.
var _in_vaala := false
var _vaala_state := "ulkona"  # tila, johon Vaalan sisätiloista palataan
## Pankkiautomaatti: 20 € kerran päivässä (Saloisissa K-Marketin takana, Vaalassa K-Market Tervaportin seinällä Siitarin vieressä).
var atm_day := 0
var _atm_node: Node3D
var _mopo_label: Label
var _drone_parked: Node3D
var _compass: Control
var _hud: CanvasLayer
var fight: Node3D
var _fight_prev := ""
var _fight_dir := Vector3.ZERO
var _fight_source := "juntti"  # juntti | laavu
var guard: Node3D
var has_sausage := false
var has_matches := false
## Suklaalevy taskussa: saattaa lepyttää Päivin (salainen mekaniikka, ei vinkkejä pelissä).
var has_chocolate := false
var has_flowers := false  # kukkakimppu Päiville (säästöpiha, #141)
var ronttoset := 0  # mökillä leivotut rönttöset (ronttonen_game.gd, #15): vie kotiin Päiville
var _kahvipoyta_day := -1  # päivä, jona Päivi sai rönttöset: kahvipöytä katettuna kotona
const RONTTONEN_MAX := 6
var has_onki := false  # bambuonki (Sepon varasto tai kirppis): onkiminen rannalta
var has_virveli := false  # virveli ja lusikkauistin (kirppiksen Tauno)
var madot := 0  # onkimadot (kauppa-auton matopurkki; ongen mukana puolikas purkki)
var _choco_mercy := false  # Päivi leppyi WASTED-motkotuksessa: seuraavana aamuna ylimääräistä rahaa
## Raahen reissujen mittarit 0–100 (tallentuvat): mielihyvä ja maine kovana jätkänä.
var mielihyva := 0.0
var maine := 0.0
var _no_allowance := false  # Raahen reissun jälkeen Päivi ei anna aamulla rahaa kauppaan
var _jemma_choco := ""
var fire_lit := false
var sausage_done := false
var _grill_t := -1.0
var bucket := {}  # laji -> litrat
var _pick_t := -1.0
var _pick_spot: Dictionary = {}
var _pick_meter := 0.0  # marjojen poimintamittari 0–1
var _pick_down := false  # kyykyssä: seuraavaksi odotetaan ylös (D)
var _pick_idle := 0.0  # aika edellisestä painalluksesta
var _pick_locked := false  # poiminta otti ohjauksen pois
var _grunt_next := 0  # ms: seuraava ähkäisy aikaisintaan
var arto: CharacterBody3D
var pekka: CharacterBody3D
var sinikka: CharacterBody3D
var sinikka_task := 0  # 1 = Sinikka odottaa mustikoita
var tikka_ennatys := 0  # tikanheiton paras tulos (3 x 3 tikkaa)
var mtikka_ennatys := 0  # mökkitikan paras tulos (3 x 5 tikkaa, max 150)
var tractor: CharacterBody3D
## player = se jolla nyt liikutaan (pyörä tai jalan); bike ja walker_out ovat molemmat olemassa koko ajan.
var bike: CharacterBody3D
var walker_out: CharacterBody3D
var _paper: Control
var _stamina_box: Control
var _akku_label: Label
var _akku_bar: ProgressBar
var _stamina_bar: ProgressBar
## Paikat, joihin teinit voivat viedä lukitsemattoman pyörän.
const BIKE_DUMPS := [Vector2(560, 1062), Vector2(300, 600), Vector2(640, 160), Vector2(400, 1480), Vector2(174, 640),
	Vector2(760, 1680)]
## Kaljajemmat: id -> kaljat. Säilyvät pelikerrasta toiseen (user://normipaiva.cfg).
## Kotijemmoja Päivi voi löytää (safe = montako mahtuu huomaamatta, find = löytymisherkkyys),
## ulkojemmoista teinit voivat pölliä (steal = todennäköisyys aamulla). cap = kapasiteetti.
const STASHES := {
	"koti": {"name": "eteisen kaappi", "short": "eteinen", "into": "eteisen kaappiin", "from": "eteisen kaapista",
		"home": true, "cap": 24, "safe": 4, "find": 1.5},
	"autotalli": {"name": "autotallin työkalukaappi", "short": "talli", "into": "autotallin työkalukaappiin",
		"from": "autotallin työkalukaapista", "home": true, "cap": 18, "safe": 8, "find": 0.8},
	"komposti": {"name": "kompostin taus", "short": "komposti", "into": "kompostin taakse", "from": "kompostin takaa",
		"home": true, "cap": 12, "safe": 8, "find": 0.4},
	"laavu": {"name": "laavun halkovaja", "short": "laavu", "into": "halkovajan jemmaan", "from": "halkovajan jemmasta",
		"home": false, "cap": 36, "steal": 0.35},
	"grilli": {"name": "grillikatos", "short": "grilli", "into": "grillikatoksen jemmaan", "from": "grillikatoksen jemmasta",
		"home": false, "cap": 24, "steal": 0.3},
	"torni": {"name": "lintutornin alus", "short": "torni", "into": "lintutornin alle", "from": "lintutornin alta",
		"home": false, "cap": 24, "steal": 0.15},
	"uimaranta": {"name": "pukukopin penkin alus", "short": "ranta", "into": "pukukopin penkin alle",
		"from": "pukukopin penkin alta", "home": false, "cap": 12, "steal": 0.25},
	"huhtala": {"name": "Huhtalan romuauton takakontti", "short": "romuauto", "into": "romuauton takakonttiin",
		"from": "romuauton takakontista", "home": false, "cap": 20, "steal": 0.15},
	"tapuli": {"name": "kellotapulin ylin palkki", "short": "tapuli", "into": "tapulin ylimpään palkkiin", "from": "tapulin ylimmästä palkista",
		"home": false, "cap": 24, "steal": 0.05},
	"rauniot": {"name": "raunioiden kivijalan kolo", "short": "rauniot", "into": "kivijalan koloon", "from": "kivijalan kolosta",
		"home": false, "cap": 18, "steal": 0.3},
}
var stash := {}
var _stashed_today := 0  # tänään jemmoihin piilotetut (kotimatkan tappio vain, jos mitään ei ole piilossa)
## Jemmat, joita pelaaja on käyttänyt (näytetään paperikartalla).
var stash_used: Array = []
## Pyörä jää sinne, minne sen jättää (myös yön yli ja pelikerrasta toiseen): tallennettu paikka ja suunta.
var _bike_saved = null  # [Vector3, float] tai null
## Pelaajan paikka tallennukseen: viimeisin kohta, jossa liikuttiin vapaasti ulkona Saloisissa maan pinnalla
## ([paikka, kulma, pyörällä]). Sisätiloissa, minipeleissä, mökillä ja Vaalassa jää viimeisin ulkopaikka, joten
## lataus jatkaa oven edestä. _resume_saved on tallennuksesta luettu paikka, johon peli jatkuu käynnistettäessä.
var _resume_spot: Array = []
var _resume_saved: Array = []
static var no_resume := false  # "Aloita päivä alusta": aloitetaan kotoa, ei tallennetusta paikasta
var _old_stash_lost := 0  # vanhan tallennuksen jemmat, jotka menetettiin päivityksessä
## Kotijemmojen summa (onnellinen loppu, kun JEMMA_GOAL täynnä). Asetus tyhjentää kotijemmat ja
## laittaa arvon eteisen kaappiin (testit ja loppukohtaus).
var jemma: int:
	get:
		var n := 0
		for id in STASHES:
			if STASHES[id].home:
				n += stash.get(id, 0)
		return n
	set(v):
		for id in STASHES:
			if STASHES[id].home:
				stash[id] = 0
		stash["koti"] = v
var laavu_conquered := false
var stash_laavu: int:
	get:
		return stash.get("laavu", 0)
	set(v):
		stash["laavu"] = v
var _jemma_found := 0
var jemma_endings := 0
var day := 1
var cutscene: Node3D
var menu: CanvasLayer
var _env: Environment
var _fps_label: Label
var _sun: DirectionalLight3D
static var skip_menu := false  # "Uusi peli" lataa kentän uudelleen ilman alkuvalikkoa
var trailer_safe := false  # traileria kuvattaessa (tools/traileri) ei hävitä vahingossa, esim. liikenneauton alle
var jemma_best := 0
var jemma_wins := 0
const LAWN_PART_PRICE := 8.0
const LAWN_BONUS := 5.0  # leikatusta nurmikosta Päivi antaa aamulla ylimääräistä
const LAWN_NAG_PAIVI := ["Se nurmikko ei leikkaa itseään!", "Takapiha näyttää ihan heinäpellolta.",
	"Leikkaa nyt se nurmikko ennen kuin lähet mihinkään!"]
## Päivi kertoo lapussa, mitä Anna-Liisa sanoi aidan takaa.
const LAWN_NAG_ANNALIISA := ["Anna-Liisa sano aidan takaa, että meillä on kohta ihan heinäpelto!",
	"Anna-Liisan mukaan siilit on muuttanu meidän nurmikolle asumaan.",
	"Anna-Liisa muisti taas mainita, että niillä leikataan nurmikko joka lauantai."]
## Pensasaita (hedge_game.gd): rehottaa narun yli HEDGE_GROW m päivässä. Siisti leikkuu ilman koloja tuo aamulla
## ylimääräistä, rehottava aita tuo lappuun motkotuksen (ja tehtävän idean, quests.gd "pensasaita").
const HEDGE_GROW := 0.05
const HEDGE_BONUS := 5.0
## Korpi-Kalle (korpikeittaja.gd): Neittävän korpikeittäjä mökin metsässä myy pontikkaa (PONTIKKA_DAY pulloa
## päivässä). Pontikka: Santun lahjonta (hoitaa homman), huikka ennen lavaa (rohkeus: lavalla isompi tahti-ikkuna,
## mutta kompastelee) ja myynti Siitarin tai Oulujärven lavan pihalla. Nimismies (nimismies.gd) voi yllättää
## pannulla (juokse karkuun) tai kaupanteossa: sakko ja pullot takavarikkoon.
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Nimismies := preload("res://scripts/nimismies.gd")
const PONTIKKA_PRICE := 12.0
const PONTIKKA_SELL := 25.0
const PONTIKKA_DAY := 2
const RAID_BUY := 0.15  # nimismies tulee pannulle oston jälkeen
const RAID_SELL := 0.25  # nimismies näkee kaupanteon
const SAKKO := 40.0
var kalle: Node3D
## Kauppa-auto (kauppa_auto.gd): Neittävän kyläkauppa lopetti laman alla, joten auto käy mökin pihatien päässä
## kerran päivässä KAUPPA_AUTO_DELAY s mökille tulon jälkeen (_kauppa_auto_logic).
const KauppaAuto := preload("res://scripts/kauppa_auto.gd")
const KAUPPA_AUTO_DELAY := 50.0
var kauppa_auto: Node3D
var _kauppa_auto_day := -1  # päivä, jona auto on jo lähtenyt liikkeelle
var _kauppa_auto_t := 0.0
var pontikka := 0  # pulloja repussa
var _kalle_sold := 0  # tänään myydyt
var _nimismies: Node3D = null
var _lava_courage_day := -1  # päivä, jona otettu pontikkahuikka (lavan rohkeus)
const SULO_LINES := ["Ei kuulu kellekään, mitä täällä tehdään.", "Kanisteri kerrallaan, ja suu suppuun.",
	"Sokeria, hiivaa ja kärsivällisyyttä. Siinä se resepti.", "Ootko sää poliisi? Et näytä poliisilta.",
	"Tää on vanhan ajan tavaraa, ei mitään Alkon litkua.", "Kuka sulle tästä paikasta kerto? Raimo, vai?"]
const VAINO_CHANCE := 0.2  # osuus päivistä, joina Väinö karkaa
const VAINO_MONEY := 5.0
## Metsän pedot (beast.gd): jalan metsässä kertyy aikaa, ja kun _beast_next täyttyy, karhu tai susi ilmestyy
## puiden sekaan. Saloisissa kerran päivässä; mökillä metsää on enemmän ja pedot yleisempiä (aika kertyy
## nopeammin, kaksi päivässä). Karhun haava on isompi kuin suden: enemmän kipua, ontuu pahemmin ja kipu
## pahenee hoitamatta. Haavan hoitavat Pekka, Päivi tai mökillä Santtu omin konstein.
const Beast := preload("res://scripts/beast.gd")
const BEAST_FOREST_S := [50.0, 110.0]
const BEAST_MAX := {"koti": 1, "mokki": 2}
const BEAST_MEAT := ["piirakka", "savukala", "savuriista", "karrella"]
const BEAR_HURT_SPEED := 0.45
const SANTTU_CARE := [
	["Santtu kaatoi haavaan kätköviinaa, otti itse huikan ja sitoi päälle jesarilla. Pitää!", "Jesari pitää vaikka mitä."],
	["Santtu levitti haavaan koivutervaa ja painoi päälle sammalta. Haisee savusaunalta.",
		"Vaari paransi tällä karhunkin raapaisut."],
	["Santtu pesi haavan järvivedellä, liimasi sen pikaliimalla ja kehui omaa kättään.", "Pikaliima on armeijan keksintö, tiesitkö?"],
	["Santtu kääri haavaan vanhan saunapyyhkeen ja käski purra kalikkaa.", "Ei tunnu missään, eihän?"],
]
var _beast: Node3D = null
var _beast_forest_t := 0.0
var _beast_next := 80.0
var _beasts_today := 0
var wound_big := false  # karhun raatelema
const Mummot := preload("res://scripts/mummot.gd")
var mummot: Node3D
const PEKKA_CARE := 3.0
## Sähköpyörän osat naapureilta: Pekan Makitan akut litrasta sieniä, Arton johdot kaljasta.
const EBIKE_AKKU_SIENET := 1
const WOUND_PAIVI := ["Taas sää oot ollu vieraitten koirien kans!", "Istu siihen. Ja älä vingu.",
	"Ei ne koirat ite purase, jos niitä ei mene rapsuttelemaan."]
const ItemMenu := preload("res://scripts/item_menu.gd")
const Saappaat := preload("res://scripts/kumisaappaat.gd")
const DialogueBox := preload("res://scripts/dialogue_box.gd")
const TalkPrompt := preload("res://scripts/talk_prompt.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const BALL_REWARD := 1.0
var boys: Node3D
var ball: Node3D
var has_ball := false
var _ball_quest := ""  # "" = ei annettu, "search" = etsitään, "done" = hoidettu
var _item_menu: PanelContainer
## Keskusteluikkuna (dialogue_box.gd): hahmon kanssa kaikki asiat valintoina; _talk_who = TALKERS-avain,
## _talk_node = hahmo, jonka luota poistuminen katkaisee keskustelun (null: ei etäisyystarkistusta).
var _talk_box: CanvasLayer
var _talk_prompt: Control  # puhevihje ruudun alaosassa (talk_prompt.gd)
var _hint_bar: Control  # toimintovihjeet näppäinhattuina (hint_bar.gd); _hint on sen lähdeteksti, itse ei näy
var _help_bar: Control  # näppäinohjerivi vasemmassa alakulmassa (hint_bar.gd, compact)
var _talk_who := ""
var _talk_node: Node3D
var _talk_kind := ""  # tila avattaessa (ulkona "ulko"); tilan vaihtuessa keskustelu katkeaa
var _talk_end_frame := -1  # sulkemisruudulla E ei saa avata uutta keskustelua tai muuta toimintoa
## Puhuttavat hahmot: nimi keskusteluikkunassa ja puhevihjeessä sekä nimen väri.
const TALKERS := {
	"arto": ["Arto", Color(0.55, 0.85, 0.45)],
	"pekka": ["Pekka", Color(1.0, 0.6, 0.25)],
	"sinikka": ["Sinikka", Color(1.0, 0.55, 0.75)],
	"santtu": ["Santtu", Color(0.45, 0.75, 1.0)],
	"kalle": ["Korpi-Kalle", Color(0.85, 0.68, 0.4)],
	"sulo": ["Pannu-Sulo", Color(0.8, 0.8, 0.55)],
	"pojat": ["Jalkapallopojat", Color(0.5, 0.9, 0.85)],
	"taksi": ["Taksikuski", Color(1.0, 0.85, 0.2)],
	"raahe": ["Baarimikko", Color(0.95, 0.72, 0.5)],
	"leirintaalue": ["Leirintäalueen tiski", Color(0.6, 0.85, 0.65)],
	"visa": ["Visamestari", Color(0.72, 0.62, 1.0)],
	"siitari": ["Baarimikko", Color(0.95, 0.72, 0.5)],
	"siitari_sinikka": ["Sinikka", Color(1.0, 0.55, 0.75)],
	"zabuki": ["Zabuki", Color(1.0, 0.78, 0.1)],
	"apteekki": ["Farmaseutti", Color(0.2, 0.7, 0.45)],
	"apteekki_taka": ["Farmaseutti (luukulla)", Color(0.45, 0.7, 0.5)],
	"gasthaus": ["Gasthausin emäntä", Color(0.75, 0.9, 0.6)],
	"nuoret": ["Porukka aidan takana", Color(0.6, 0.9, 1.0)],
	"mopopojat": ["Mopopojat", Color(1.0, 0.85, 0.3)],
	"valeostaja": ["Ostaja torilla", Color(0.95, 0.8, 0.55)],  # huumekaupan riskit (scripts/rikos/)
	"irma": ["Kinnapotin Irma", Color(0.9, 0.7, 0.85)],
	"huijari": ["Mies pakettiautomaatilla", Color(0.85, 0.85, 0.6)],
	"kaukalo_poika": ["Lyyhistynyt teini", Color(0.7, 0.85, 1.0)],
	"poliisi": ["Ratsupoliisi Roivainen", Color(0.55, 0.7, 1.0)],
	"roivainen": ["Konstaapeli Roivainen", Color(0.55, 0.7, 1.0)],
	"janttu": ["Janttu", Color(0.85, 0.75, 0.5)],
	"kauppias": ["Kauppias", Color(0.6, 0.82, 1.0)],
	"kauppa_auto": ["Kauppa-auton Eila", Color(0.55, 0.75, 1.0)],
	"vastaanotto": ["Vastaanoton Marjatta", Color(0.85, 0.75, 0.95)],
	"dingo": ["Dingo", Color(1.0, 0.45, 0.6)],
	"tyokkari": ["Työvoimatoimiston jono", Color(0.8, 0.8, 0.7)],
	"hilkka": ["Mummo Hilkka", Color(0.9, 0.65, 0.85)],
	"raili": ["Raili", Color(0.5, 0.85, 0.75)],
	"tauno": ["Tauno", Color(0.75, 0.8, 0.55)],
	"huutaja": ["Huutaja Erkki", Color(1.0, 0.85, 0.3)],
	"annaliisa": ["Anna-Liisa", Color(0.95, 0.7, 0.75)],
	"aaro": ["Tokolan Aaro", Color(0.8, 0.75, 0.65)],
	"mirkku": ["Mirkku", Color(0.98, 0.66, 0.42)],
	"olavi_pappa": ["Olavi-pappa", Color(0.85, 0.8, 0.6)],
	"hoitaja": ["Hautausmaan hoitaja", Color(0.7, 0.8, 0.65)],
	"suntio": ["Suntio", Color(0.85, 0.85, 0.95)],
	"kynttilanainen": ["Iäkäs nainen", Color(0.95, 0.85, 0.7)],
	"sinikka_seura": ["Sinikka", Color(1.0, 0.55, 0.75)],
	"reippari": ["Reipparin Raija", Color(1.0, 0.6, 0.25)],
	"reippari_nuoret": ["Kioskin porukka", Color(0.6, 0.9, 1.0)],
	"veksi": ["Veksi", Color(0.75, 0.65, 0.95)],
	"korkkiraimo": ["Korkki-Raimo", Color(0.95, 0.8, 0.35)],
	"seo": ["Huoltiksen myyjä", Color(0.4, 0.85, 0.55)],
	"vahtimestari": ["Vahtimestari Reijo", Color(0.7, 0.75, 0.8)],
	"seppo": ["Seppo", Color(0.95, 0.75, 0.4)],
	"rauniot_nuoret": ["Nuotioporukka raunioilla", Color(1.0, 0.7, 0.4)],
	"korpela": ["Korpela", Color(0.6, 0.75, 1.0)],
	"simo": ["Autosähkö-Simo", Color(0.95, 0.85, 0.4)],
	"heiskanen": ["Heiskanen", Color(1.0, 0.5, 0.45)],
	"huhtala": ["Huhtala", Color(0.85, 0.8, 0.6)],
	"saasto": ["Säästöpihan Marja", Color(0.55, 0.9, 0.55)],
	"hongan_nuoret": ["Portailla istuva porukka", Color(0.6, 0.9, 1.0)],
	"aplus": ["Ravintola A+", Color(1.0, 0.6, 0.55)],
	"katsastaja": ["Katsastusmies", Color(0.6, 0.75, 1.0)],
	"hitsari": ["Arttimin hitsari", Color(1.0, 0.65, 0.3)],
	"kolmio_saloinen": ["Joni ja Esa", Color(0.75, 0.88, 1.0)],
	"kolmio_koti": ["Joni ja Esa", Color(0.75, 0.88, 1.0)],  # kesäheilan mittaus (luku 6, _kolmio_sal_site)
	"pentti": ["Pentti", Color(1.0, 0.5, 0.35)],  # Pentin BangBus (#299, rikos/pentti.gd)
	"paivi": ["Päivi", Color(1.0, 0.45, 0.55)],  # aamun puheeksiotto ilman hahmoa (#326, rikos/paivi_puhe.gd)
	"kolmio_vaala": ["Hevari-Tero ja Sivikki-Timo", Color(1.0, 0.55, 0.45)]}
const TALK_HELLO := {
	"arto": ["No terve naapuri!", "Kas, päivää!", "Mitäs sinne?"],
	"pekka": ["No perkele, naapuri!", "Terve terve, saatana.", "Kas, sieltähän se tulee."],
	"sinikka": ["Hei kulta... tuu vähän lähemmäs.", "No hei komistus.", "Kas, mun lempinaapuri."],
	"santtu": ["No terve, mitäs?", "Jaa, sinä. Mitä nyt?", "Noh? Kahvit on keittiössä."],
	"kalle": ["Kuka sut tänne lähetti?", "Hiljaa ja nopeesti. Mitä?", "Ei tänne kukaan eksy vahingossa."],
	"sulo": ["Mitä sää täällä kuusikossa?", "Ei kuulu kellekään, mitä täällä tehdään.", "No?"],
	"pojat": ["Moi setä!", "Mitä setä?"],  # pallokysymys _talk_hello():ssa, kun pallo on hukassa
	"taksi": ["No mihinkäs lähetään?", "Kyytiä vailla?"],
	"kauppias": ["Päivää! Löytykö kaikki?", "Seuraava, olkaa hyvä."],
	"kauppa_auto": KauppaAuto.HELLO,
	"vastaanotto": ["Hotelli Siitari, iltaa. Huoneet on täynnä.", "Jos se on huoneesta kakstoista, mää tiedän jo."],
	"dingo": ["Kuka sä oot? Roudari? Tuu sisään!", "Hei, fani! Ota kalja, ota tuoli. Tai heitä se.",
		"Shh, ei kerrota vastaanottoon. Tuu sisään."],
	"tyokkari": ["Jonon perälle siitä. Numeroita ei oo, ne loppu.", "Ootko sääki täällä? No, kaikki on.",
		"Virkailija on kahvilla. Jo tunnin."],
	"hilkka": ["No päivää! Itte virkattuja, katoppa.", "Kas, nuori mies. Liina äidille?"],
	"raili": ["Kaikki puoleen hintaan! Melkein kaikki.", "Katoppa näitä VHS:iä, harvinaisia."],
	"tauno": ["Jaa, työkaluja vailla?", "Ruuveja, lankaa, teippiä. Mitä tarttet?"],
	"huutaja": ["Huutokauppa käy! Kohde lavalla, tule huutamaan!", "Erkki tässä, huutaja. Mennäänkö?"],
	"annaliisa": ["No kas, naapuri. Mitäs sää täältä etit?", "Päivi tietää kyllä, että sää oot täällä."],
	"reippari": ["No mitäs saisi olla?", "Grilli on kuuma, sano vaan.", "Kas, Järvikujan mies. Taas nälkä?"],
	"reippari_nuoret": ["No moi. Ootko sää se tyyppi Järvikujalta?", "Mitä sää tuijotat? Ai, juttelemaan vaan.", "Moro. Ei oo mitään kiellettyä tässä."],
	"sinikka_seura": ["No hei! Tuliks sää tanssimaan?", "Kas, komistus seuraintalolla. Päivi kotona?"],
	"korpela": ["Korpela. Mikä on rikki? Ei sillä väliä, kaikki korjataan.", "Päivää. Öljyiset kädet, älä kättele."],
	"simo": ["Simo, autosähkö! Liikkuva, mutta tänään paikallaan. Mikä surisee väärin?", "Terve. Ootko sää se sähköpyörän tyyppi?"],
	"heiskanen": ["Heiskanen. Kaasut ja sammuttimet. Ei tulipaloja, kiitos.", "Päivää. Onko jotain syttymässä?"],
	"huhtala": ["Huhtala. Romuja ja varaosia. Etsi vapaasti, mutta älä nuku autoissa.", "Kaikki on myytävänä, paitsi koira."],
	"rauniot_nuoret": ["Hei, ei tänne aikuiset tuu. ...No istu sitte.", "Ootko sää poliisi? Et näytä poliisilta."],
	"seppo": ["No terve! Kato rauhassa, kaikki on myytävänä. Paitsi se mopo.", "Seppo. Varastomyynti. Mitä tarvitaan?"],
	"saasto": ["Päivää! Kukkia, taimia, multaa?", "Tervetuloa säästöpihaan. Päiville kukkia?"],
	"vahtimestari": ["No? Kesäloma on. Koulu on kiinni.", "Reijo, vahtimestari. Mitäs täällä pyöritään?"],
	"hongan_nuoret": ["Mitä sää setä täällä teet?", "Moro. Ei me mitään tehty.", "Ootko sää se Järvikujan tyyppi?"],
	"seo": ["Moi. Kahvi on keitetty, munkit tuoreita. Melkein.", "SEO Saloinen, auki aina. Mitä saisi olla?"],
	"aplus": ["Päivää! Tänään lihapullia ja muusia.", "Tervetuloa A+:aan. Istu vaan, rekkamiehet ei pure."],
	"katsastaja": ["Saloisten katsastus. Mitäs tuotiin?", "Päivää. Rekisteriote mukana? No ei se mitään."],
	"hitsari": ["Arttim metal works. Hitsataan mitä vaan, paitsi sydäntä.", "Terve. Arto on tauolla, mää oon hitsari."],
	"veksi": ["Takahuone. Ei asiakkaille. ...Ai, sulla on jotain? Laita ovi kiinni.", "Kuka sut päästi tänne? No, näytä mitä sulla on."],
	"olavi_pappa": ["Joka markkinapäivä mää tulen tänne. Joka ainoa.", "Kauppias Skyttä oli sukua. Kauan sitten.", "Markkinat palaa vielä, kyllä palaa."],
	"hoitaja": ["Hautakivet on mun lapsia. Joka ainoa on käsin pesty.", "Hiljaista täällä. Niin kuin pitääkin.", "Kynttilöitä palaa, ei ne ketään haittaa."],
	"suntio": ["Kirkko on auki. Jalat pyyhitään.", "Päivää. Kaikki esineet on luetteloitu, ei puutu mitään.", "Hiljaa tässä talossa."],
	"kynttilanainen": ["...", "Anna minun olla hetki."],
	"aaro": ["Jaa, nuori mies. Tokolassa ei paljon vieraita käy.", "Päivää päivää. Istu vaikka tuohon kivelle.",
		"Kas. Sinä oot se Järvikujan poika."],
	"mirkku": ["Moikka! Ihana päivä, eiks?", "No hei! Tuu kattoon, täällä kukkii ihan kaikki.", "Kas, sää! Lähetkö laavulle?"],
	"kolmio_saloinen": ["Joni: No terve! Mää just kerroin Esalle mun draivista.", "Esa: Kas, sieltä se tulee. Harppi on taskussa."],
	"kolmio_koti": ["Esa: Kesäheila -96. Harppi vetää kumman tuttuun suuntaan.", "Joni: Mää en sano mitään. Mää vaan kannan rinkkaa."],
	"kolmio_vaala": ["Tero: Terve. Valtio vei taas jotain, en tiiä vielä mitä.", "Timo: Moro! Kuuntele tätä tyhjäkäyntiä."],
	"zabuki": ["No mitä laitetaan?", "Seuraava! Olutta vai burgeria?", "Tiski on auki, grilli kuuma."],
	"apteekki": ["Hyvää päivää. Resepti vai käsikauppaa?", "Mitäs saisi olla?", "Seuraava, olkaa hyvä."],
	"apteekki_taka": ["Hiljaa. Oksikodonia, pervitiiniä. Resepti ei kiinnosta, hinta kymmenkertainen. Käteisellä.", "Et sä täällä oo käyny. Mitä saisi olla?"],
	"gasthaus": ["Iltaa. Huonetta vailla?", "Tervetuloa Gasthausiin. Yö maksaa kympin."],
	"roivainen": ["Päivää. Roivainen. Asema on auki ma–pe yheksästä kolmeen.", "No, mopomies. Jalan tänään?",
		"Kas. Ei ainakaan ylinopeutta jalan."],
	"janttu": ["Zzz... hä? Mitä? Kuka siellä?", "...mmh. Onks sulla mitään?", "Zzz... Roivainen, mää en oo tehny mitään..."],
	"poliisi": ["Iltaa. Roivainen, Vaalan poliisi. Rutiinitarkastus. Puhaltakaa tähän, olkaa hyvä.",
		"Kas, mopomies. Roivainen tässä. Sammuttakaa moottori ja puhaltakaa."],
	"mopopojat": ["No, ukko mopolla. Uskallatko kiihdytykseen?", "Meiän Tunturit vetää. Mitä sun romu tekee?",
		"Vaalantien suora on vapaa. Kisataanko?"],
	"nuoret": ["No moi! Tuu istuun, tukilla on tilaa.", "Ei kai sää oo järkkäri? Ai et. No istu alas.",
		"Shh, kytät käy joskus portilla. Tänne metsään ne ei tuu."]}
const POJAT_LINES := ["Meiän isä sanoo, että Saloisissa on Suomen parhaat mansikat.", "Setä, osaatko pallotella?",
	"Me pelataan tässä joka päivä. Paitsi kun sataa.", "Meiän pallo on ihan uus. Tai oli.",
	"Setä, kentän laidassa on kori. Ei setä saa kuuttatoista putkeen!",
	"Tokolanperällä on crossipoikien rossirata. Ne hyppää ihan hulluja hyppyjä."]
var _menu_mode := "give"  # esinevalikon käyttö: "give" (pojat) tai "eat" (T: syö)
## Eväät kaupan leipähyllystä: avain -> kpl (syödään T:llä, häviävät yöllä kuten kaljat).
var food := {}
## Syötävät: nimi valikossa, nälkä ja muut tilavaikutukset.
const FOODS := {
	"pulla": {"name": "Korvapuusti", "nalka": 0.25, "stressi": 0.05},
	"piirakka": {"name": "Lihapiirakka", "nalka": 0.4},
	"suklaa": {"name": "Suklaalevy (Päivin lepytys menee)", "nalka": 0.2, "stressi": 0.1, "moraali": 0.05},
	"puolukka": {"name": "Puolukoita ämpäristä (1 l)", "nalka": 0.15, "vireys": 0.05},
	"mustikka": {"name": "Mustikoita ämpäristä (1 l)", "nalka": 0.15, "vireys": 0.05},
	"savukala": {"name": "Savukala", "nalka": 0.5, "stressi": 0.05, "moraali": 0.05},
	"savuriista": {"name": "Savustettu riista", "nalka": 0.6, "stressi": 0.05, "moraali": 0.1},
	"karrella": {"name": "Karrelle savustunut saalis", "nalka": 0.25},
	"viina": {"name": "Kätköviina", "nalka": 0.0, "stressi": 0.15, "moraali": 0.05},
	"mustikkapiirakka": {"name": "Sinikan mustikkapiirakka", "nalka": 0.45, "stressi": 0.1, "moraali": 0.15},
	"makkaraperunat": {"name": "Reipparin makkaraperunat", "nalka": 0.6, "stressi": 0.1},
	"piirakka_kaikilla": {"name": "Lihapiirakka kaikilla (Reippari)", "nalka": 0.5, "stressi": 0.05},
	"jaatelo": {"name": "Jäätelötuutti (jäätelöauto)", "nalka": 0.15, "stressi": 0.1, "moraali": 0.05},
	"munkki": {"name": "SEO:n munkki", "nalka": 0.25, "stressi": 0.05, "vireys": 0.05},
	"hampurilainen": {"name": "Reipparin hampurilainen", "nalka": 0.55, "moraali": 0.05},
}
## Päivittäiset tilat (#18, day_stats.gd): kolme arvottua tilaa HUD:ssa, toiminnot nostavat ja laskevat niitä.
## Jokaisella tilalla on palkinto ja haitta (_stat_effects). Eilinen ei vaikuta, paitsi humala (krapula).
const DayStats := preload("res://scripts/day_stats.gd")
const StatBars := preload("res://scripts/stat_bars.gd")
var tilat: RefCounted
var _wife_speed_base := 1.0  # päivän perusarvot, joihin tilojen vaikutukset lisätään (_apply_day_base)
var _anger_base := 5.0
var _stat_bars: Control
var _still_t := 0.0  # paikallaan oloaika (lepo, kokemuksen hiipuminen)
## Päivin kauppalista (muistipeli, #12): heippalapussa tuotteet värikynillä hetken, repun lista näyttää vain tuotteet.
## Tuotteet haetaan kaupan Päivin hyllystä (shop_interior.gd) ja tarkistetaan kotona.
const LIST_SIZE := 4
var shopping_list: Array = []  # [[tuote, väri], ...]
var paivi_bag := {}  # kaupasta tuodut: tuote -> väri
var paivi_placed := {}  # kotona paikoilleen viedyt: tuote -> väri (lista valmis, kun kaikki listan tuotteet paikoillaan)
## Päivin ostosten paikat kotona (kodin toimintopiste -> tuotteet) ja paikan nimi vihjeeseen.
const PUT_AWAY := {"jaakaappi": ["maito", "voi", "jogurtti"], "kahvi": ["kahvi", "tiskiaine"],
	"peili": ["tamponi", "hammastahna", "vessapaperi"], "sohva": ["ristikkolehti", "kynttilä"]}
const PUT_AWAY_NAME := {"jaakaappi": "jääkaappiin", "kahvi": "keittiön kaappiin", "peili": "kylpyhuoneen kaappiin",
	"sohva": "olohuoneen pöydälle"}
var _list_done := false
var _kaljarauha := false  # kaikki oikein: Päivi ei etsi jemmoja seuraavana aamuna
var _msg_queue: Array = []
var stray: CharacterBody3D
var bitten := false
var sulo: CharacterBody3D
var _sulo_sold := false  # tämän päivän kanisteri on jo myyty
var lawn: Node3D
var police: CharacterBody3D
var mowing := false
var lawn_siilit := 0  # yliajetut siilit (toinen tuo poliisin)
var lawn_kivet := 0  # kivet terässä (toinen rikkoo leikkurin)
var mower_broken := false
var has_mower_part := false
var _lawn_praise := false  # nurmikko leikattu: aamulla ylimääräistä rahaa
var _lawn_done_today := false
var hedge_nagged := false  # Päivi on motkottanut aidasta (tehtävä tiedossa)
var _hedge_praise := false
var _hedge_done_today := false
var _hedge_game: Node = null
var _basket_game: Node = null
var koris_best := 0  # pisin koriputki
var mokki: Node3D
var _santtu_chat_t := 6.0
## Santun hommat (santun_hommat.gd): päivän hommat, hermot ja arvostelut.
var hommat: RefCounted
var story: RefCounted  # tarina (story.gd): ohjaa naapurilta toiselle, Pekan kyyti Paapeliin aukeaa lopuksi
var ebike: RefCounted  # sähköpyörä (ebike.gd, #107): osat, tarvikkeet, liitokset ja akku
var oma_mopo: RefCounted  # oma mopo (oma_mopo.gd, #155): Sepon luottamus, osat, kunnostus, bensa ja ajo
var sinikka_lawn: Node3D  # Sinikan takapihan nurmikko (tarinatehtävä)
var _keys_node: Node3D  # Pekan autonavaimet kodalla
var _taxi_mokki_return := false  # taksilla Paapeliin: paluu maksettu
## Mökin päädyn nurmikko (lawn.gd mökin maastossa) ja nurmikko, jota leikkuri parhaillaan leikkaa.
var mokki_lawn: Node3D
var _mow_lawn: Node3D
## Kädessä kannettava (huussin sanko, halkosyli, kahvikuppi) ja sen läikkymisvaara (0–1).
var _carry := ""
var _carry_slosh := 0.0
## Mökin puupaikka: sahatut pölkyt ja tänään halotut halot (saunapuut).
var _mokki_polkyt := 0
var _mokki_halot := 0
## Laiturin paikkalautojen ja rännien tila päivän aikana (laituri_game.gd, ranni_game.gd).
var _dock_state: Array = []
var _ranni_state: Array = []
## Santtu katsomassa hommaa: homman id, kommenttien ajastin ja poissaolo ilman hommaa.
var _watch_task := ""
var _watch_t := 0.0
var _watch_idle := 0.0
var _watch_arrived := false
var _watch_retarget := 0.0
var _palju_draining := false
var _palju_overflow := 0.0
## Raaka saalis (laiturin kalat, metsästyslavan riista) odottaa savustusta kesäkeittiössä:
## [{"type": "kala" | "riista", "nom": "hauki"}, ...]. Häviää yöllä kuten eväät.
var saalis: Array = []
## Offset-savustin (Mokki.KITCHEN_LOCAL): halot tulipesään (E), lämpö seuraa polttoainetta viiveellä.
## Savustus etenee 80–120 °C:ssa täysillä, viileämmässä hitaasti; yli 135 °C saalis karrelle.
const SMOKER_LOAD_MAX := 4
const SMOKER_TIME := 35.0  # s sopivassa lämmössä
const SMOKER_LOG := 0.22  # halon lisäys polttoaineeseen
const SMOKER_BURN := 0.045  # polttoaineen kulutus /s
var smoker_load: Array = []  # savustimessa olevat saaliit (kuten saalis)
var smoker_temp := 18.0
var smoker_fuel := 0.0
var smoker_progress := 0.0  # 0..1
var smoker_burnt := 0.0  # 1 = karrella


func _ready() -> void:
	_ajastus("moottori ja skriptit")  # yht. = moottorin käynnistys, skriptien käännös ja main.tscn:n lataus
	randomize()
	_setup_input()
	_setup_environment()
	# Latausruutu: maailma rakennetaan vaiheittain, ja ruutu päivittyy vaiheiden välissä (selaimessa rakennus kestää).
	# Testiajot (--shot) rakentavat kaiken kerralla ilman ruudunpäivityksiä kuten ennenkin.
	var loading := true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			loading = false
	if loading:
		set_process(false)
		_loading_show()
		await get_tree().process_frame
		await get_tree().process_frame
	_spawn_player()
	_spawn_interior()
	_ajastus("pelaaja")
	mokki = Mokki.new()
	mokki.position = MOKKI_POS
	add_child(mokki)
	var kp := Mokki.still_position()
	kalle = Korpikeittaja.new()
	kalle.position = Vector3(kp.x, Mokki.h(kp.x, kp.y), kp.y)
	kalle.rotation.y = B.yaw_to(Vector3(Mokki.COTTAGE_LOCAL.x - kp.x, 0, Mokki.COTTAGE_LOCAL.y - kp.y))
	mokki.add_child(kalle)
	kauppa_auto = KauppaAuto.new()
	mokki.add_child(kauppa_auto)
	_ajastus("mökki")
	kauppa_auto.arrived.connect(_on_kauppa_auto_arrived)
	for fp in Mokki.forage_positions():
		var lp: Vector2 = fp[0]
		var node: Node3D = mokki.forage_visual(fp[1], lp)
		mokki_forage.append({"pos": mokki.to_global(node.position), "local": lp, "kind": fp[1], "node": node, "taken": false})
	mokki_int = MokkiInterior.new()
	mokki_int.position = MOKKI_INT_POS
	add_child(mokki_int)
	mokki_int.exited.connect(_on_mokki_exited)
	mokki_int.slept.connect(_on_mokki_slept)
	mokki_int.acted.connect(_on_mokki_acted)
	mokki.sauna_event.connect(_on_sauna_event)
	siitari_int = SiitariInterior.new()
	siitari_int.position = SIITARI_INT_POS
	add_child(siitari_int)
	siitari_int.exited.connect(_on_siitari_exited)
	siitari_int.acted.connect(_on_siitari_acted)
	apteekki_int = ApteekkiInterior.new()
	apteekki_int.position = APTEEKKI_INT_POS
	add_child(apteekki_int)
	apteekki_int.exited.connect(_on_apteekki_exited)
	apteekki_int.acted.connect(_on_apteekki_acted)
	headphones = Headphones.new()
	add_child(headphones)
	phone = Phone.new()
	phone.headphones = headphones
	add_child(phone)
	asema_int = StationInterior.new()
	asema_int.position = ASEMA_INT_POS
	add_child(asema_int)
	asema_int.exited.connect(_on_asema_exited)
	asema_int.acted.connect(_on_asema_acted)
	_ensure_raahe()
	fight = Fight.new()
	_ajastus("sisätilat")
	fight.position = Vector3(-3000, 0, 0)
	add_child(fight)
	fight.finished.connect(_on_fight_finished)
	var map_layer := CanvasLayer.new()
	map_layer.layer = 10
	add_child(map_layer)
	var paper := PaperMap.new()
	paper.player = player
	paper.game = self
	paper.mokki = mokki
	map_layer.add_child(paper)
	_paper = paper
	_inventory = Inventory.new()  # repun sivu on päiväkirjan lapsi: yksi vihko (journal.gd)
	_inventory.game = self
	_journal = Journal.new()
	_journal.game = self
	map_layer.add_child(_journal)
	_journal.add_child(_inventory)
	_matkaopas = Matkaopas.new()
	_matkaopas.game = self
	map_layer.add_child(_matkaopas)
	_drone_parked = Node3D.new()
	add_child(_drone_parked)
	_drone_parked.position = _drone_pad(false) + Vector3(0, 0.16, 0)
	DroneGame.make_model(_drone_parked)
	paper.bike = bike
	_build_hud()
	cutscene = Cutscene.new()
	_ajastus("kartta, reppu ja ääni")
	cutscene.env = _env
	cutscene.sun = _sun
	cutscene.hide_nodes = [bike, walker_out]
	add_child(cutscene)
	tilat = DayStats.new()
	hommat = Hommat.new()
	hanhikivi = HanhikiviLegenda.new()
	pakkahuone = PakkahuoneLegenda.new()
	peruskivi = PeruskiviLegenda.new()
	manamansalo = ManamansaloLegenda.new()
	wanharaahe = WanharaaheLegenda.new()
	kuvakirkko = KuvakirkkoLegenda.new()
	vanhaherra = VanhaherraLegenda.new()
	karhut = KarhutLegenda.new()
	hiidenportti = HiidenporttiLegenda.new()
	pyhakoski = PyhakoskiLegenda.new()
	messenius = MesseniusLegenda.new()
	kalajoki = KalajokiLegenda.new()
	raate = RaateLegenda.new()
	korkit = Korkit.new()
	endings = Endings.new()
	quests = Quests.new()
	_rikos_init()
	tilat.on_first = func(k: String) -> void: _rikos_event("first", {"key": k})  # Päivin jäljet (rikos/paivi.gd)
	_load_game()
	_stat_bars.stats = tilat
	_apply_day_base(false)  # lataus: huomisen juoru odottaa aamua
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	menu = Menu.new()
	_ajastus("tarinat ja tilat")
	menu.game = self
	add_child(menu)
	var debug_shot := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot=") and not arg.ends_with("menu.png") or arg == "--scene=vaanto_pelaa":
			debug_shot = true  # ei päävalikkoa (pikakäynnistys kädenvääntöön ohittaa myös valikon)
	Sfx.music_stop(0.8)  # esim. "Uusi peli" latasi kentän valikosta: musiikki pois, ellei valikko aukea
	# Ennen valikkoa: pelaajan kamera aktivoituu tässä, ja valikon kiertävän kameran pitää jäädä voimaan.
	var bike_note := "" if debug_shot else _apply_saved_bike()  # testikuvat alkavat aina pyörän selästä kotoa
	if not skip_menu and not debug_shot:
		menu.open_main()
	skip_menu = false
	var jemma_note := ""
	if Settings.renderer_auto_saved:
		_morning_info.append("Yhteensopiva grafiikka on nyt käytössä myös tavallisella käynnistyksellä (vaihda Asetuksista).")
	jemma_note = bike_note + jemma_note
	if not _restore_today():
		_roll_list()
	if _alku_mokki and not debug_shot:
		_list_pending = true
		_show_message(ALKU_TEKSTI, 9.0)
	elif _resume_mokki and not debug_shot:
		_list_pending = true  # Päivin lista näytetään, kun palataan kotiin (kuten mökkiaamuna)
		_show_message("Jatkat Paapelista.", 2.5)
	else:
		_day_note(MORNING_HEAD.mokki.pick_random(), jemma_note)
	_flush_morning_info()
	if loading:
		_loading_hide()
		set_process(true)
	_ajastus("valikko ja aamu")
	_maybe_screenshot()


var _loading_layer: CanvasLayer
var _loading_bar: ProgressBar
var _loading_text: Label
var _ajastus_t := -1


## --ajastus: käynnistyksen vaiheiden kestot (latausajan hiontaan).
func _ajastus(label: String) -> void:
	if not "--ajastus" in OS.get_cmdline_user_args():
		return
	var now := Time.get_ticks_msec()
	print("AJASTUS main: %-30s %5d ms (yht. %d ms) · muisti %d Mt, video %d Mt, tekstuurit %d Mt, puskurit %d Mt, objekteja %d" % [
		label, now - (_ajastus_t if _ajastus_t >= 0 else now), now, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576, Performance.get_monitor(Performance.OBJECT_COUNT)])
	_ajastus_t = now


## Latausruutu: tumma tausta, pelin nimi, vaiheen nimi ja edistymispalkki.
func _loading_show() -> void:
	CamCtl.loading = true  # latauksen aikana hiiri ei lukitu
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_loading_layer = CanvasLayer.new()
	_loading_layer.layer = 100
	add_child(_loading_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.08)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(560, 0)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -110
	box.offset_bottom = 110
	box.add_theme_constant_override("separation", 14)
	_loading_layer.add_child(box)
	var title := Label.new()
	title.text = "NORMIPÄIVÄ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	box.add_child(title)
	var sub := Label.new()
	sub.text = "S A L O I S I S S A"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	box.add_child(sub)
	_loading_bar = ProgressBar.new()
	_loading_bar.custom_minimum_size = Vector2(560, 22)
	_loading_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.8, 0.2)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.18, 0.19, 0.22)
	_loading_bar.add_theme_stylebox_override("fill", fill)
	_loading_bar.add_theme_stylebox_override("background", back)
	box.add_child(_loading_bar)
	_loading_text = Label.new()
	_loading_text.text = "Ladataan..."
	_loading_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_text.add_theme_font_size_override("font_size", 20)
	box.add_child(_loading_text)


## Rakennusvaihe: teksti ja palkki päivittyvät, ja odotetaan kaksi ruutua, jotta ne ehtivät näkyä.
var _loading_step := func(text: String, frac: float) -> void:
	_ajastus("  " + text)  # edellinen vaihe valmis
	_loading_text.text = text + "..."
	_loading_bar.value = frac * 100.0
	await get_tree().process_frame
	await get_tree().process_frame


func _loading_hide() -> void:
	CamCtl.loading = false
	if _loading_layer != null:
		_loading_layer.queue_free()
		_loading_layer = null


func _process(delta: float) -> void:
	CamCtl.indoors = state in ["in_shop", "in_mokki", "in_siitari", "in_apteekki", "in_raahe", "in_asema", "in_retki"]
	var at_mokki := _at_mokki()
	_clock_fast_keys()
	clock_min = fmod(clock_min + delta * CLOCK_RATE * (CLOCK_FAST if _clock_fast else 1.0), 1440.0)
	_night_tick(delta)
	# Päivin puhelu (Sinikka tai Santun kantelu): soi missä tahansa, ei välikuvissa, minipeleissä eikä karaokessa.
	if _paivi_call_t > 0.0 and _hud.visible and not state in ["cutscene", "minigame", "fight"] \
			and (_paivi_call_kind != "santtu" or state == "in_siitari"):  # Santun kantelu soi baarissa
		_paivi_call_t -= delta
		if _paivi_call_t <= 0.0:
			_paivi_calls()
	_unload_far_places(delta)
	_rhythm_t -= delta
	if _rhythm_t <= 0.0:
		_rhythm_t = DAY_RHYTHM_STEP
		_day_rhythm()
	if _drone == null:
		drone_battery = minf(drone_battery + delta / DRONE_CHARGE_S, 1.0)  # latautuu alustalla
	if mokki != null and mokki.built:
		_puuhat_tick(at_mokki)

	_hint.text = ""
	if _talk_box.is_open():
		_talk_watch()
	_indoor_eat()
	_headphones_keys()
	_phone_keys()
	match state:
		"ulkona":
			_outside_logic()
			_stats_tick(delta)
		"in_shop":
			_hint.text = interior.hint
			if interior.at_till and not interior.busy and not _talk_box.is_open():
				_talk_hint("kauppias", null)
			_closing_logic("kauppa", "Kauppias: \"Suljetaan! Ostokset kassalle ja ulos, olkaa hyvä.\"", Callable())
		"in_asema":
			if not _item_menu.is_open():
				_hint.text = asema_int.hint
			asema_int.set_board(_asema_board())
		"in_retki":
			if not _item_menu.is_open() and retki_int != null:
				_hint.text = retki_int.hint
				if not retki_int.busy and not _talk_box.is_open() and retki_int.spot == "tiski":
					_hint.text = " "
					_talk_prompt.show_for(null, Settings.action_key("interact"), "Puhu", TALKERS["leirintaalue"][0], TALKERS["leirintaalue"][1], "Kalalupa")
		"in_siitari":
			if not _item_menu.is_open():
				_hint.text = siitari_int.hint
				_bar_prompt(siitari_int, {"tiski": "siitari", "sinikka": "siitari_sinikka", "vastaanotto": "vastaanotto", "dingo": "dingo"})
			tilat.add("humala", -0.002 * delta)
			tilat.add("stressi", 0.004 * delta)
			siitari_int.bar_closed = not is_open("siitari")
			if not siitari_int.in_hotel() and not siitari_int.busy:  # hotellin vastaanotto on aina auki
				_closing_logic("siitari", "Baarimikko: \"Valomerkki! Viimeiset tilaukset, ja sitten ulos.\"",
					func() -> void:
						_show_message("Baarimikko saattoi ulos ja lukitsi Siitarin oven.", 3.0)
						_on_siitari("lahde"))
		"in_apteekki":
			if not _item_menu.is_open():
				_hint.text = apteekki_int.hint
				_bar_prompt(apteekki_int, {"tiski": "apteekki"})
		"in_raahe":
			if not _item_menu.is_open():
				_hint.text = raahe_int.hint
				_bar_prompt(raahe_int, {"tiski": "raahe", "kellari_tiski": "raahe", "visa": "visa"})
			# Päivi saattaa tulla etsimään (ei kesken minipelin tai valikon).
			if _raahe.get("paivi_t", -1.0) > 0.0 and not raahe_int.busy and not _item_menu.is_open():
				_raahe.paivi_t -= delta
				if _raahe.paivi_t <= 0.0:
					_raahe.paivi_came = true
					raahe_int.paivi_arrive()
					Sfx.play("alert", -2.0, 0.9)
					tilat.add("stressi", -0.1)
					_show_message("PÄIVI TULI BAARIIN ETSIMÄÄN SINUA! Pakoon: Kellariin portaita, ympäri pöytiä tai ulos taksiin.", 4.5)
			tilat.add("humala", -0.002 * delta)
			tilat.add("stressi", 0.004 * delta)
			if not raahe_int.busy:
				_closing_logic("raahe", "Baarimikko: \"Valomerkki! Juokaa loppuun, taksit odottaa.\"", func() -> void:
					_show_message("Valot syttyi ja baarimikko ohjasi ulos taksiin.", 3.0)
					_on_raahe_exited())
		"lava":
			if _lava_game != null:
				_closing_logic("lava", "Bändi soittaa viimeisen valssin. Lava suljetaan!", func() -> void:
					_show_message("Tanssit loppui. Valot syttyi, ja järkkärit ohjasi kaikki pihalle.", 3.0)
					_lava_game._leave())
		"in_mokki":
			_hint.text = mokki_int.hint
			if mokki_int.spot == "sangot":
				_hint.text = _mwine_hint()
			_hommat_tick(delta)
			# Sisällä on rauhallista: stressi hellittää ja vireys nousee, nälkä kasvaa hiljaa.
			tilat.add("stressi", 0.005 * delta)
			tilat.add("vireys", 0.002 * delta)
			tilat.add("nalka", -0.002 * delta)
			tilat.add("humala", -0.002 * delta)
			if mokki_int.pa_on:
				tilat.add("moraali", 0.003 * delta)  # tunnari soi
	_update_hud()
	_idea_t -= delta
	if _idea_t <= 0.0:
		_idea_t = 0.5
		_quest_ideas()
		_hunger_thought(true)

	if _msg_time > 0.0:
		_msg_time -= delta
		if _msg_time <= 0.0:
			_msg.text = ""
	elif not _msg_queue.is_empty() and _hud.visible:
		var m: Array = _msg_queue.pop_front()
		if m.size() < 4 or m[3] < 0.0 or _awake_min() - float(m[2]) <= m[3]:
			_show_message(m[0], m[1])
			_queued_shown_frame = Engine.get_process_frames()


var _thief := {}  # vaihe, reitti, ajastimet; tyhjä = ei varkautta


func _outside_logic() -> void:
	if _list_pending and not cutscene.busy:
		_show_pending_list()
	if _item_menu.is_open():
		return  # esinevalikko ottaa E:n, W/S:n ja Q:n
	if _talk_box.is_open():
		return  # keskusteluikkuna ottaa E:n, numerot, W/S:n ja Q:n
	if Engine.get_process_frames() == _talk_end_frame:
		return
	if _beast_tick():
		return  # huuto sudelle vei E:n
	if Input.is_action_just_pressed("eat") and not player.is_stunned():
		if _in_vaala and player == mopo_trip.mopo and absf(player.speed) > 3.0:
			_show_message("Hidasta ensin!", 1.2)
		else:
			_open_eat_menu()
			return
	if _in_vaala:
		_vaala_logic()
		return
	# Mökillä vain mökin omat toiminnot: kauppareissu, jemmat ja kylän tapahtumat odottavat Saloisissa.
	if _at_mokki():
		_drone_logic()
		_viina_logic()
		_kalle_logic()
		_kauppa_auto_logic()
		_mokki_logic()
		return


var _home_exit_frame := -1  # ulos tullessa painettu E ei vie heti takaisin sisään


func _mwine_ready() -> bool:
	return mwine_start >= 0 and day - mwine_start >= mwine_days


func _mwine_stage() -> String:
	if mwine_start < 0:
		return ""
	return "valmis" if _mwine_ready() else "kay"


func _mwine_hint() -> String:
	if mwine_locked:
		return "Viinisaavi. Santtu ja sinä lupasitte: Paapelilla ei enää ikinä. Ehkä."
	if _mwine_ready():
		return "[E] Paapelin viini on valmis! Mökkibileet: Santtu, Sinikka ja Korpi-Kalle"
	if mwine_start >= 0:
		return "Viini käy saavissa: valmis %d päivän päästä. Blub." % (mwine_days - (day - mwine_start))
	return "[E] Viinisaavi: %s" % _vat_text("paapeli")


func _mwine_act() -> void:
	if mwine_locked:
		mokki_int.say("Ei. Me luvattiin. ...Vai luvattiinko?")
		return
	if _mwine_ready():
		_mokki_wine_party()
		return
	if mwine_start >= 0:
		return
	_vat_menu("paapeli")


## Mökkibileet: onnellinen loppu mökillä. Herätys laiturilta, savusaunasta tai metsästyslavalta krapulassa,
## Paapelin viini lukkoon (Santun ja sinun lupaus).
func _mokki_wine_party() -> void:
	if state == "in_mokki":
		mokki_int.leave()
		state = _mokki_prev
	state = "cutscene"
	player.controls_enabled = false
	_hud.visible = false
	if not Sfx.has_music():
		Sfx.play("win")
	_drink(6)
	mwine_endings += 1
	var used := mwine_days
	mwine_start = -1
	mwine_locked = true
	mwine_lock_day = day
	mokki_int.set_wine("")
	_save_game()
	var stats := "Paapelin kotiviiniä %d päivän käymisen jälkeen  ·  Santtu, Sinikka ja Korpi-Kalle  ·  %s" % [
		used, _ending_line("mokkibileet")]
	var who: String = MWINE_WAKE.keys().pick_random()
	var santtu: Node3D = mokki.santtu
	santtu.visible = false
	kalle.visible = false
	var center: Vector3 = mokki.porch_pos(6.0)
	cutscene.mokki_party(center, mokki.global_rotation.y, stats, func() -> void:
		santtu.visible = true
		kalle.visible = true
		var w: Array = MWINE_WAKE[who]
		_new_day(mokki.gpos(w[1]), false, w[0] +
			"\nPää halkeaa. Äärimmäinen krapula.\nSanttu ja sinä lupasitte: Paapelilla ei tehdä enää viiniä. Ikinä. Ehkä.")
		for k in ["vireys", "keskittyminen"]:
			tilat.ensure(k)
			tilat.add(k, -0.7)
		tilat.add("kipu", -0.3)
		tilat.add("stressi", -0.2)
		clock_min = 11.0 * 60.0  # herätys myöhään
		_save_game())


## --- Oma mopo (#155): Sepon pressun alla ollut Hopeanuoli (oma_mopo.gd) -----------------------------------------
const MOPO_PAIVI := ["Taas joku romu tallissa! Mihin mää ens talvena laitan joulukuusen?",
	"Se mopo vie puolet tallista. Ja haisee. Ja on ruma. Muuten ihan kiva.",
	"Pekka kysy, ootko sää ostanu mopon. Mää sanoin, että ei se oo mopo, se on keski-iän kriisi.",
	"Joku on pyyhkiny öljyset kädet mun keittiöpyyhkeeseen. Arvaa kuka."]
const MOPO_PAIVI_VALMIS := ["Koko eteinen haisee kaksitahtiselle. Mää en kommentoi enempää.",
	"Anna-Liisa kysy, että ajaako sun mies nyt mopolla. Mää sanoin, että joo, ku ajokortti on kerran vielä voimassa."]


## Viikonpäivä: päivä 1 on maanantai (0 = ma … 6 = su).
func _weekday() -> int:
	return (day - 1) % 7

const WEEKDAYS := ["maanantai", "tiistai", "keskiviikko", "torstai", "perjantai", "lauantai", "sunnuntai"]

func _near_xz(at: Vector3, r: float) -> bool:
	if at == Vector3.ZERO:
		return false
	var p := player.global_position
	return Vector2(p.x - at.x, p.z - at.z).length() < r



func _hanhikivi_tasks() -> Array:
	if not hanhikivi.heard or hanhikivi.found:
		return []
	var step := "kysy vihjeitä: Kapteenin Kulman kapteeni Raahessa ja Koskipuiston kyltti Pyhäjoella (taksi)"
	if hanhikivi.kapteeni and hanhikivi.kyltti:
		step = "mene Hanhikivelle Pyhäjoen Koskipuistoon (taksilla) ja tutki kiveä"
	elif hanhikivi.kapteeni:
		step = "lue Koskipuiston kyltti Pyhäjoella (taksi)"
	elif hanhikivi.kyltti:
		step = "kysy kapteenilta Kapteenin Kulmassa Raahessa"
	return [["Hanhikivi: " + step, false]]


## Hanhikiven rajakivi (hanhikivi_legenda.gd): kaikki huhua, ei faktaa.
func _talk_hanhikivi(id: String) -> void:
	match id:
		"hanhikivi_kerro":
			hanhikivi.heard = true
			tilat.first("hanhikivi_legenda", 0.2)
			_save_game()
			_talk_box.reply("Hanhikivi? Pyhäjoella on sellainen kivi, ja kuulemma sama hanhi on vaakunassakin. Sanotaan, että kivi oli ennen "
				+ "rajamerkki ja joku siirsi sen. Kuka? Ei kukaan tiedä. Kysy kapteenilta Raahessa, ja käy Koskipuistossa.", _talk_options("taksi"),
				"Legenda: Hanhikiven rajakivi. Vihjeitä: Kapteenin Kulman kapteeni (Raahe) ja Koskipuiston kyltti (taksi Pyhäjoelle).")


## Matkaopas (matkaopas.gd): taksikuski antaa oman kappaleensa kerran; tallentuu ensikertana "matkaopas".
func _talk_matkaopas() -> void:
	tilat.first("matkaopas", 0.1)
	_save_game()
	_talk_box.reply("Esitettä? No tässä, ota mun vanha opas. Hinnat on meno-paluu, ja kun käyt paikan päällä, saat leiman. "
		+ "Siinä on kaikki, minne mä ajan.", _talk_options("taksi"), "Matkaopas taskussa (%s avaa)." % Settings.cap("guide"))


func _hanhikivi_kapteeni() -> void:
	hanhikivi.kapteeni = true
	raahe_int.kapteeni_vihje = false
	tilat.first("hanhikivi_kapteeni", 0.2)
	_save_game()
	raahe_int.say_kapteeni("Hanhikivi? Mun isoisä oli merillä ja sano, että kivi oli ennen rajalla. Joku siirsi sen yöllä. Kuulemma.", 7.0)
	_show_message("Päiväkirjaan (%s): kapteeni kertoi Hanhikiven siirrosta. Lue vielä Pyhäjoen Koskipuiston kyltti." % Settings.action_key("journal"), 4.5)


func _hanhikivi_kyltti() -> void:
	if not hanhikivi.heard:
		retki_int.say("Opaskyltti: Hanhikivi, rajamerkki. Sen enempää en tiedä.", 3.0)
		_show_message("Kyltti kertoo kivestä huhua. Kysy taksikuskilta Hanhikivestä, niin tiedät mitä etsiä.", 4.0)
		return
	if not hanhikivi.kyltti:
		hanhikivi.kyltti = true
		tilat.first("hanhikivi_kyltti", 0.2)
		_save_game()
		_show_message("Kyltti: Hanhikivi oli kuulemma ennen rajamerkki, ja joku siirsi sen. Kukaan ei tiedä, kuka. (Päiväkirjaan tuli uutta.)", 6.0)
	else:
		_show_message("Kyltti: \"Sanotaan, että joku siirsi kiven. Kukaan ei tiedä, kuka.\"", 4.0)


func _hanhikivi_kivi() -> void:
	if not hanhikivi.heard:
		_show_message("Iso harmaa kivi joen rannalla. Laatta: Hanhikivi, sanotaan, vanha rajakivi.", 4.0)
	elif not hanhikivi.clues():
		_show_message("Hanhikivi. Jokin tässä on vialla, mutta vihjeitä pitää vielä etsiä (kapteeni, kyltti).", 4.5)
	elif not hanhikivi.found:
		hanhikivi.found = true
		maine = clampf(maine + HanhikiviLegenda.MAINE, 0.0, 100.0)
		tilat.first("hanhikivi_loppu", 0.5)
		tilat.add("moraali", 0.2)
		Sfx.play("win_small", -4.0)
		_ending("hanhikiven_rajakivi")
		_show_message("Kivi on kuin on ollut. Moni sanoo, että se on ollut rajalla ja joku siirsi sen, eikä kukaan voi todistaa mitään. "
			+ "Ehkä juuri siksi tarina elää. Maine +%d." % int(HanhikiviLegenda.MAINE), 7.5)
	else:
		_show_message("Hanhikivi. Sanotaan, että joku siirsi sen. Kukaan ei tiedä, kuka.", 4.0)


func _pakkahuone_tasks() -> Array:
	if not pakkahuone.heard or pakkahuone.found:
		return []
	var step := "mene Raahen Pakkahuoneen museoon (taksi) ja kysy kuraattorilta ja vierailijakirjasta"
	if pakkahuone.clues():
		step = "avaa kellarin luukku Pakkahuoneessa (taksi)"
	elif pakkahuone.kuraattori:
		step = "lue vierailijakirja Pakkahuoneessa (taksi)"
	elif pakkahuone.kirja:
		step = "kysy kuraattorilta Pakkahuoneessa (taksi)"
	return [["Pakkahuoneen veistos: " + step, false]]


## Pakkahuoneen veistos (pakkahuone_legenda.gd): kadonnut veistos on keksitty, muu huhua.
func _talk_pakkahuone(id: String) -> void:
	if id != "pakkahuone_kerro":
		return
	pakkahuone.heard = true
	tilat.first("pakkahuone_legenda", 0.2)
	_save_game()
	_talk_box.reply("Pakkahuone? Raahen museo, sanotaan Suomen vanhin paikallismuseo. Siellä on 1600-luvun veistoksia. Kuulemma yksi niistä on "
		+ "kadonnut jalustaltaan. Käy kysymässä kuraattorilta.", _talk_options("taksi"),
		"Legenda: Pakkahuoneen veistos. Taksilla Raahen Pakkahuoneeseen: kuraattori, vierailijakirja ja kellarin luukku.")


func _pakkahuone_acted(kind: String) -> void:
	if not pakkahuone.heard:
		match kind:
			"kuraattori":
				retki_int.say("Tervetuloa! Veistokset ovat vanhoja, sanotaan 1600-luvulta. Ei koskea.", 4.0)
			"kirja":
				_show_message("Vierailijakirja: \"Kaunis talo. Kiitos.\" \"Hyvä museo.\" Ei mitään erikoista.", 3.5)
			"veistos":
				_show_message("Puupyhimys jalustallaan, kyltin mukaan 1600-luvulta (kuulemma).", 3.5)
			"luukku":
				_show_message("Lukittu luukku lattiassa: kellariin. Ei asiaa.", 3.0)
		return
	match kind:
		"kuraattori":
			if not pakkahuone.kuraattori:
				pakkahuone.kuraattori = true
				tilat.first("pakkahuone_kuraattori", 0.2)
				_save_game()
				retki_int.say("Veistos on poissa! Vitriini oli lukossa, eikä kukaan tiedä, miten. Kellarin avain on ollut kadoksissa viikon.", 7.0)
				_show_message("Kuraattori kertoi veistoksen katoamisesta. Vierailijakirjassa voi olla jotain. (Päiväkirjaan tuli uutta.)", 5.0)
			elif pakkahuone.found:
				retki_int.say("Veistos on taas paikallaan! Kiitos. Sanotaan, että Pakkahuone pitää omansa.", 5.0)
			else:
				retki_int.say("Veistos on edelleen poissa. Kellari on ainoa paikka, jota en ole tarkistanut.", 5.0)
		"kirja":
			if not pakkahuone.kirja:
				pakkahuone.kirja = true
				tilat.first("pakkahuone_kirja", 0.2)
				_save_game()
				_show_message("Vierailijakirja: \"Kunnostaja: vein pienen puupyhimyksen kellariin laatikkoon, avain taskussa. Palaan perjantaina.\" "
					+ "Päivämäärä on viikon takaa. (Päiväkirjaan tuli uutta.)", 7.0)
			else:
				_show_message("Kunnostaja vei pienen puupyhimyksen kellariin laatikkoon viikko sitten.", 4.0)
		"veistos":
			if pakkahuone.on_display():
				_show_message("Puupyhimys, kaapu vihreää maalia. Kyltin mukaan 1600-luvulta (kuulemma).", 4.0)
			else:
				_show_message("Tyhjä jalusta. Pölyssä näkyy veistoksen jalan jälki.", 4.0)
		"luukku":
			if pakkahuone.found:
				_show_message("Kellarin luukku on auki. Laatikko on tyhjä.", 3.0)
			elif not pakkahuone.clues():
				_show_message("Luukku on lukossa. Jotain pitää vielä selvittää (kuraattori, vierailijakirja).", 4.5)
			else:
				pakkahuone.found = true
				maine = clampf(maine + PakkahuoneLegenda.MAINE, 0.0, 100.0)
				tilat.first("pakkahuone_loppu", 0.5)
				tilat.add("moraali", 0.2)
				Sfx.play("win_small", -4.0)
				_ending("pakkahuoneen_veistos")
				_save_game()
				_show_message("Kunnostajan avain oli vierailijakirjan välissä. Kellarin laatikossa oli puupyhimys, ja kuraattori kantoi sen takaisin jalustalle. "
					+ "Sanotaan, että niin kävi. Maine +%d." % int(PakkahuoneLegenda.MAINE), 7.5)


func _peruskivi_tasks() -> Array:
	if not peruskivi.heard or peruskivi.found:
		return []
	var step := "mene Rojuniemeen (taksi): juttele vartijan kanssa ja lue opaskyltti"
	if peruskivi.clues():
		step = "tutki laattaa peruskiven edessä Rojuniemessä (taksi)"
	elif peruskivi.vartija:
		step = "lue Rojuniemen opaskyltti (taksi)"
	elif peruskivi.kyltti:
		step = "juttele Rojuniemen vartijan kanssa (taksi)"
	return [["Rautaruukin peruskivi: " + step, false]]


## Rautaruukin peruskivi (peruskivi_legenda.gd): vuosiluvut "sanotaan", kätkö on keksitty.
func _talk_peruskivi(id: String) -> void:
	if id != "peruskivi_kerro":
		return
	peruskivi.heard = true
	tilat.first("peruskivi_legenda", 0.2)
	_save_game()
	_talk_box.reply("Rautaruukin peruskivi? Rojuniemessä on sellainen, sanotaan, että Kekkonen paljasti sen 1962. Kuulemma kiven eteen jäi jotain "
		+ "piiloon. Kysy vartijalta ja lue kyltti.", _talk_options("taksi"),
		"Legenda: Rautaruukin peruskivi. Taksilla Rojuniemeen: vartija, opaskyltti ja laatta kiven edessä.")


func _peruskivi_acted(kind: String) -> void:
	if not peruskivi.heard:
		match kind:
			"vartija":
				retki_int.say("Rautaruukki on iso työnantaja, kuulemma. Peruskivi on tuossa.", 4.0)
			"kyltti":
				_show_message("Kyltti: Rojuniemi, Rautaruukin peruskivi. Vuosiluvut: sanotaan 1962 ja 1964.", 4.0)
			"kivi":
				_show_message("Graniittilohkare, laatta: Peruskivi. Sanotaan, että Kekkonen paljasti sen 1962.", 4.0)
			"laatta":
				_show_message("Laatta kiven edessä. Ei kai tässä mitään.", 3.0)
		return
	match kind:
		"vartija":
			if not peruskivi.vartija:
				peruskivi.vartija = true
				tilat.first("peruskivi_vartija", 0.2)
				_save_game()
				retki_int.say("Kiven edessä laatta on joskus ollut löysällä. Kuulemma sen alle jäi jotain 1962. Kyltti kertoo lisää.", 7.0)
				_show_message("Vartija muistaa löysän laatan kiven edessä. Lue vielä opaskyltti. (Päiväkirjaan tuli uutta.)", 5.0)
			else:
				retki_int.say("Laatta on kiven edessä. En ole koskenut, ei kuulu minulle.", 4.0)
		"kyltti":
			if not peruskivi.kyltti:
				peruskivi.kyltti = true
				tilat.first("peruskivi_kyltti", 0.2)
				_save_game()
				_show_message("Kyltti: peruskivi sanotaan paljastetun 25.8.1962 ja ensimmäinen lähetys 5.9.1964. Kuulemma kiven eteen jäi kapseli. (Päiväkirjaan tuli uutta.)", 7.0)
			else:
				_show_message("Kyltti: sanotaan 1962 ja 1964. Kuulemma kapseli on laatan alla.", 4.0)
		"kivi":
			_show_message("Kiillotettu graniitti, laatta etupinnassa: Peruskivi. Sanotaan, että Kekkonen paljasti sen 1962.", 4.0)
		"laatta":
			if peruskivi.found:
				_show_message("Laatta on sivussa ja kolo tyhjä. Kapseli on jo otettu.", 3.5)
			elif not peruskivi.clues():
				_show_message("Raskas laatta. Jotain pitää vielä selvittää (vartija, opaskyltti).", 4.5)
			else:
				peruskivi.found = true
				money += PeruskiviLegenda.RAHA
				maine = clampf(maine + PeruskiviLegenda.MAINE, 0.0, 100.0)
				tilat.first("peruskivi_loppu", 0.5)
				tilat.add("moraali", 0.2)
				Sfx.play("coin", -4.0)
				_ending("peruskiven_kapseli")
				_save_game()
				_show_message("Laatta liikkui. Kolossa oli kuparikapseli: lehtileike, vanha kolikko ja kirje. Löytäjäispalkkio +%s €, maine +%d. "
					% [_eur(PeruskiviLegenda.RAHA), int(PeruskiviLegenda.MAINE)] + "Sanotaan, että niin kävi.", 7.5)


## Wanha Raahe -kävelykierros (wanharaahe_legenda.gd): viisi pysähdystä, kuva jokaisesta; ovikuva Päiville.
func _wanharaahe_tasks() -> Array:
	var w: RefCounted = wanharaahe
	var out: Array = []
	if w.kuvat.size() > 0 and not w.valmis:
		out.append(["Wanha Raahe (taksi): kuvaa kaikki viisi pysähdystä (%d/%d)" % [w.kuvat.size(), WanharaaheLegenda.STOPS.size()], false])
	if w.ovikuva:
		out.append(["Vie vanhojen ovien valokuva kotiin Päiville", false])
	return out


func _wanharaahe_acted(kind: String) -> void:
	if kind == "viesti":
		_show_message(retki_int.note, 4.0)
		return
	if not kind.begins_with("kuva:"):
		return
	var id := kind.substr(5)
	if wanharaahe.kuvat.has(id):
		return
	wanharaahe.kuvat.append(id)
	tilat.first("wanharaahe_" + id, 0.1)
	var n: int = wanharaahe.kuvat.size()
	var msg := "Kuva otettu (%d/%d): %s." % [n, WanharaaheLegenda.STOPS.size(), retki_int.STOPS[id].nimi]
	match id:
		"patsas":
			msg += " Sanotaan, että patsas pystytettiin 1888 Raahen perustajalle Pietari Brahelle."
		"ovet":
			msg += " Vanhat ovet! Päivi pitäisi niistä, kun kuva viedään kotiin."
			if not wanharaahe.annettu:
				wanharaahe.ovikuva = true
		"kauppiaantalo":
			msg += " Sanotaan, että kauppiaat rakensivat tällaisia taloja satamaan."
		"kuja":
			msg += " Katulyhty valaisee kujan, joka vie rantaan."
		"makasiini":
			msg += " Punamullattu makasiini on kuulemma vanha satamavarasto."
	if n >= WanharaaheLegenda.STOPS.size() and not wanharaahe.valmis:
		wanharaahe.valmis = true
		maine = clampf(maine + WanharaaheLegenda.MAINE, 0.0, 100.0)
		tilat.first("wanharaahe_valmis", 0.3)
		Sfx.play("win_small", -4.0)
		msg += " Koko kierros kuvattu! Maine +%d." % int(WanharaaheLegenda.MAINE)
	_save_game()
	_show_message(msg, 6.0)


## Ovikuva Päiville kotiin tullessa: kerran, mielihyvä ja vähän vähemmän stressiä.
func _give_ovikuva() -> void:
	wanharaahe.ovikuva = false
	wanharaahe.annettu = true
	mielihyva = clampf(mielihyva + WanharaaheLegenda.OVIKUVA_MIELIHYVA, 0.0, 100.0)
	tilat.add("stressi", -0.1)
	tilat.first("wanharaahe_paivi", 0.1)
	_rikos_event("paivi_hyvitys", {"why": "ovikuva"})
	Sfx.play("win_small", -4.0)
	_queue_message("Päivi: \"Kato noita ovia! Tuollaisen ison peilin ja kuistin kun saisi meille. Laitetaan kuva jääkaapin oveen.\"", 4.0)
	_save_game()


## Paltaniemen kuvakirkko (kuvakirkko_legenda.gd, kuvakirkko_game.gd): kuusi piilokuvaa maalauksissa, palkkio kerran.
func _kuvakirkko_tasks() -> Array:
	var k: RefCounted = kuvakirkko
	if (k.suntio or not k.found.is_empty()) and not k.valmis:
		return [["Paltaniemen kuvakirkko (taksi): etsi maalauksista kuusi piilokuvaa (%d/%d)" % [k.found.size(), KuvakirkkoLegenda.TOTAL], false]]
	return []


func _kuvakirkko_acted(kind: String) -> void:
	match kind:
		"suntio":
			if not kuvakirkko.suntio:
				kuvakirkko.suntio = true
				tilat.first("kuvakirkko_suntio", 0.2)
				_save_game()
			retki_int.say(retki_int.next_line(), 5.0)
		"maalaukset":
			_start_kuvakirkko()


func _start_kuvakirkko() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var g := KuvakirkkoGame.new()
	g.found = kuvakirkko.found.duplicate()
	g.item_found.connect(func(id: String) -> void:
		if not kuvakirkko.found.has(id):
			kuvakirkko.found.append(id)
			tilat.first("kuvakirkko_" + id, 0.05))
	g.finished.connect(func(done: bool) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		var msg := ""
		if done and not kuvakirkko.valmis:
			kuvakirkko.valmis = true
			maine = clampf(maine + KuvakirkkoLegenda.MAINE, 0.0, 100.0)
			tilat.first("kuvakirkko_valmis", 0.3)
			msg = "Kaikki kuusi piilokuvaa löytyi! Maine +%d." % int(KuvakirkkoLegenda.MAINE)
		elif not done:
			msg = "Piilokuvia löydetty %d/%d. Palaa maalausten luo, kun haluat jatkaa." % [kuvakirkko.found.size(), KuvakirkkoLegenda.TOTAL]
		_save_game()
		if msg != "":
			_show_message(msg, 4.0))
	add_child(g)


## Raahen satama, Vanha herra (vanhaherra_legenda.gd, sukellus_game.gd): vitriini, pumppaaja ja sukeltaja kertovat; pumpulla pumpataan ilmaa ja etsitään kapteenin taskukello.
func _vanhaherra_tasks() -> Array:
	var v: RefCounted = vanhaherra
	if v.puhuttu and not v.loytyi:
		return [["Raahen satama (taksi): pumppaa sukeltajalle ilmaa ja etsi kapteenin taskukello pohjasta", false]]
	return []


func _vanhaherra_acted(kind: String) -> void:
	match kind:
		"vitriini":
			vanhaherra.nahty = true
			_show_message("Vanha herra: kuparikypärä, kangaspuku ja lyijykengät. Sanotaan maailman vanhimmaksi säilyneeksi sukelluspuvuksi (tarkistettava).", 5.0)
		"pumppaaja":
			if not vanhaherra.puhuttu:
				vanhaherra.puhuttu = true
				tilat.first("vanhaherra_puhuttu", 0.2)
				_save_game()
			retki_int.say(retki_int.next_line("p"), "p", 5.0)
		"sukeltaja":
			retki_int.say(retki_int.next_line("d"), "d", 5.0)
		"pumppu":
			_start_sukellus()


func _start_sukellus() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var g := SukellusGame.new()
	g.finished.connect(func(found: bool, junk: int, pumps: int) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		var msg := ""
		if pumps > 0:
			vanhaherra.sukelluksia += 1
			vanhaherra.paras_roina = maxi(vanhaherra.paras_roina, junk)
		if found:
			if not vanhaherra.loytyi:
				vanhaherra.loytyi = true
				mielihyva = clampf(mielihyva + VanhaherraLegenda.MIELIHYVA, 0.0, 100.0)
				maine = clampf(maine + VanhaherraLegenda.MAINE, 0.0, 100.0)
				tilat.first("vanhaherra_kello", 0.3)
				msg = "Kapteenin taskukello löytyi! Pumppaaja huutaa laiturilta: \"Tästä tulee kapteenille juhla.\""
			else:
				msg = "Taskukello löytyi taas pohjasta. Se on nyt vitriinin hyllyllä."
			if retki_int == rt:
				rt.refresh()
		elif pumps > 0:
			msg = "Sukellus keskeytyi. Roinaa löytyi %d kpl. Uusi yritys käy aina." % junk
		_save_game()
		if msg != "":
			_show_message(msg, 4.5))
	add_child(g)


## Kuhmon karhukätkö (karhut_legenda.gd, karhu_game.gd): opas kertoo, ikkunasta kuvataan karhuja; humala heiluttaa kameraa.
func _karhut_tasks() -> Array:
	var k: RefCounted = karhut
	if k.opas and not k.hyva:
		return [["Kuhmon karhukätkö (taksi): ota karhusta hyvä kuva (vähintään %d / 100, paras nyt %d)" % [KarhutLegenda.GOOD, k.paras], false]]
	return []


func _karhut_acted(kind: String) -> void:
	match kind:
		"opas":
			if not karhut.opas:
				karhut.opas = true
				tilat.first("karhut_opas", 0.2)
				_save_game()
			retki_int.say(retki_int.next_line(), 5.0)
		"kyltti":
			_show_message("Karhukätkö, Kuhmo. Karhut tulevat niitylle hämärässä, sanotaan (tarkistettava). Pysy hiljaa ja pidä kamera vakaana.", 5.0)
		"ikkuna":
			_start_karhut()


func _start_karhut() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var g := KarhuGame.new()
	g.drunk = _hand_shake()
	g.finished.connect(func(best: int, shots: int) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		var msg := ""
		if shots > 0:
			karhut.yrityksia += 1
			karhut.paras = maxi(karhut.paras, best)
			if best >= KarhutLegenda.GOOD and not karhut.hyva:
				karhut.hyva = true
				mielihyva = clampf(mielihyva + KarhutLegenda.MIELIHYVA, 0.0, 100.0)
				maine = clampf(maine + KarhutLegenda.MAINE, 0.0, 100.0)
				tilat.first("karhut_kuva", 0.3)
				msg = "Kuva karhusta onnistui (%d / 100)! Opas nyökkää hiljaa: \"Tuo kelpaa seinälle.\"" % best
			elif best > 0:
				msg = "Paras kuva %d / 100. Uusi yritys käy aina." % best
			else:
				msg = "Karhua ei tullut kuvaan. Uusi yritys käy aina."
		_save_game()
		if msg != "":
			_show_message(msg, 4.5))
	add_child(g)


## Pyhäkosken voimalaitoskylä (pyhakoski_legenda.gd): vahtimestari, kioski ja tanssipaikan portaat kertovat kolme tarinaa; kaikki "sanotaan"-muodossa.
func _pyhakoski_tasks() -> Array:
	var h: RefCounted = pyhakoski
	if h.kuultu() > 0 and not h.valmis:
		return [["Pyhäkosken kylä (taksi): kuuntele kylän kolme tarinaa (%d/3)" % h.kuultu(), false]]
	return []


func _pyhakoski_acted(kind: String) -> void:
	var h: RefCounted = pyhakoski
	match kind:
		"vahtimestari":
			retki_int.say("Voimalaitos valmistui 1950-luvulla, sanotaan. Kylä kasvoi sen ympärille: rivitalot, koulu, kioski. Töitä riitti kaikille.", 6.0)
			if not h.voimala:
				h.voimala = true
				tilat.first("pyhakoski_voimala", 0.2)
		"kioski":
			_show_message("Kioski. Sanotaan, että tässä seisoi ponkkareita illasta toiseen ja makkaraperunat maistuivat. Nyt luukku on vain muisto.", 5.5)
			if not h.kioski:
				h.kioski = true
				tilat.first("pyhakoski_kioski", 0.2)
		"portaat":
			_show_message("Tanssipaikan portaat. Sanotaan, että nuoret odottivat tässä vuoroaan ja kuuntelivat musiikin tulevan ovesta. Nyt on hiljaista.", 5.5)
			if not h.portaat:
				h.portaat = true
				tilat.first("pyhakoski_portaat", 0.2)
	if h.kuultu() >= 3 and not h.valmis:
		h.valmis = true
		mielihyva = clampf(mielihyva + PyhakoskiLegenda.MIELIHYVA, 0.0, 100.0)
		maine = clampf(maine + PyhakoskiLegenda.MAINE, 0.0, 100.0)
		tilat.first("pyhakoski_valmis", 0.3)
		_show_message("Kuulit Pyhäkosken kolme tarinaa. Kylä on hiljainen, mutta muistaa. Mielihyvä +%d, maine +%d." % [int(PyhakoskiLegenda.MIELIHYVA), int(PyhakoskiLegenda.MAINE)], 6.0)
	_save_game()


## Raatteen Portti (raate_legenda.gd): portti, tienvarsi ja muistokivi; hiljainen, kunnioittava sävy, ei vitsejä. Kaikki "sanotaan"-muodossa, tarkistettava.
func _raate_tasks() -> Array:
	var h: RefCounted = raate
	if h.kuultu() > 0 and not h.valmis:
		return [["Raatteen Portti (taksi): käy läpi muistopaikan kolme kohtaa (%d/3)" % h.kuultu(), false]]
	return []


func _raate_acted(kind: String) -> void:
	var h: RefCounted = raate
	match kind:
		"vierailija":
			retki_int.say("Isäni puhui tästä vähän. Sanotaan, että tie oli talvella kova paikka. Tänne tullaan olemaan hiljaa.", 6.0)
		"portti":
			_show_message("Raatteen Portti. Sanotaan, että portti muistuttaa talvisodan taisteluista Raatteentiellä Suomussalmella joulukuussa 1939.", 6.0)
			if not h.portti:
				h.portti = true
				tilat.first("raate_portti", 0.2)
		"kivi":
			_show_message("Muistokivi. Sanotaan, että tässä muistetaan molemmin puolin kaikkia, jotka eivät palanneet kotiin. Hetki hiljaisuutta.", 6.0)
			if not h.kivi:
				h.kivi = true
				tilat.first("raate_kivi", 0.2)
	if kind == "vierailija":
		if not h.tie:
			h.tie = true
			tilat.first("raate_tie", 0.2)
	if h.kuultu() >= 3 and not h.valmis:
		h.valmis = true
		mielihyva = clampf(mielihyva + RaateLegenda.MIELIHYVA, 0.0, 100.0)
		maine = clampf(maine + RaateLegenda.MAINE, 0.0, 100.0)
		tilat.first("raate_valmis", 0.3)
		_show_message("Kävit Raatteen Portilla. Metsä on hiljaa, ja se riittää. Mielihyvä +%d, maine +%d." % [int(RaateLegenda.MIELIHYVA), int(RaateLegenda.MAINE)], 6.0)
	_save_game()


## Kalajoen Hiekkasärkät (kalajoki_legenda.gd, rantapallo_game.gd): järjestäjä kertoo turnauksesta, kentällä pelataan rantajalkapalloa.
## Juhannuksena (_juhannus) voitto on turnausvoitto ja antaa palkkion kerran; muulloin harjoituspeli ilman palkkiota. Tiedot "sanotaan"-muodossa.
func _kalajoki_tasks() -> Array:
	var h: RefCounted = kalajoki
	if h.jarjestaja and not h.valmis:
		return [["Kalajoen Hiekkasärkät (taksi): voita rantajalkapallon juhannusturnaus (juhannusaattona, perjantaina)", false]]
	return []


func _kalajoki_acted(kind: String) -> void:
	var h: RefCounted = kalajoki
	match kind:
		"kyltti":
			retki_int.hush()
			_show_message("Hiekkasärkät, Kalajoki. Sanotaan, että dyynit ja kilometrien hiekkaranta ovat Pohjois-Pohjanmaan suosituimpia kesäpaikkoja. Juhannuksena rannalla pelataan.", 5.5)
			if not h.sarkat:
				h.sarkat = true
				tilat.first("kalajoki_sarkat", 0.2)
		"jarjestaja":
			if not h.jarjestaja:
				h.jarjestaja = true
				tilat.first("kalajoki_jarjestaja", 0.2)
			_msg.text = ""  # ruutuviesti pois, kupla ei jää sen päälle
			_msg_time = 0.0
			if _juhannus():
				retki_int.say("Turnaus on tänään! Kolmeen maaliin, hiekassa. Sanotaan, että tämä on isoimpia rantapallotapahtumia maassa.", 6.0)
			else:
				retki_int.say("Turnaus on juhannuksena, perjantaina. Tänään saa harjoitella, ei palkintoa. Sanotaan, että katsojia tulee tuhansia.", 6.0)
		"kentta":
			_start_rantapallo()
	_save_game()


func _start_rantapallo() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var turnaus := _juhannus()
	var g := RantapalloGame.new()
	g.juhannus = turnaus
	g.finished.connect(func(won: bool, mine: int, ai: int) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		var msg := ""
		if won and turnaus:
			kalajoki.voitot += 1
			if not kalajoki.valmis:
				kalajoki.valmis = true
				mielihyva = clampf(mielihyva + KalajokiLegenda.MIELIHYVA, 0.0, 100.0)
				maine = clampf(maine + KalajokiLegenda.MAINE, 0.0, 100.0)
				tilat.first("kalajoki_valmis", 0.3)
				msg = "Voitit juhannusturnauksen %d-%d! Hiekka vielä kengissä. Mielihyvä +%d, maine +%d." % [mine, ai, int(KalajokiLegenda.MIELIHYVA), int(KalajokiLegenda.MAINE)]
			else:
				msg = "Voitit turnauspelin %d-%d. Voittoja yhteensä %d." % [mine, ai, kalajoki.voitot]
		elif won:
			kalajoki.harjoitus += 1
			msg = "Voitit harjoituspelin %d-%d. Oikea turnaus on juhannuksena." % [mine, ai]
		elif mine + ai > 0 and ai >= RantapalloGame.WIN_AT:
			msg = "Kone voitti %d-%d. Uusi yritys käy aina." % [ai, mine]
		_save_game()
		if msg != "":
			_show_message(msg, 5.0))
	add_child(g)


## Kajaanin linna ja Messenius (messenius_legenda.gd): rauniot, tervavene (kohtaus) ja Messeniuksen vankeus; kaikki "sanotaan"-muodossa.
func _messenius_tasks() -> Array:
	var h: RefCounted = messenius
	if h.kuultu() > 0 and not h.valmis:
		return [["Kajaanin linna (taksi): tutustu raunioihin, tervaveneeseen ja Messeniukseen (%d/3)" % h.kuultu(), false]]
	return []


func _messenius_acted(kind: String) -> void:
	var h: RefCounted = messenius
	match kind:
		"rauniot":
			_show_message("Kajaanin linna. Sanotaan, että 1600-luvun linnasta on jäljellä vain muurin pätkiä saaren kivissä. Joki kulkee ohi samaan tahtiin kuin silloin.", 5.5)
			if not h.rauniot:
				h.rauniot = true
				tilat.first("messenius_rauniot", 0.2)
		"tervavene":
			retki_int.launch_boat()
			retki_int.say("Terva lähtee jokea alas Ouluun. Ennen vanhaan koko kaupunki eli siitä, sanotaan. Antaa veneen mennä.", 6.0)
			if not h.tervavene:
				h.tervavene = true
				tilat.first("messenius_tervavene", 0.2)
		"messenius":
			_show_message("Messenius oli vankina Kajaanin linnassa 1616 alkaen ja kuoli siellä 1636, sanotaan. Vankeudessa hän kirjoitti historiaa. Muistotaulu kertoo sen hiljaa.", 6.0)
			if not h.messenius:
				h.messenius = true
				tilat.first("messenius_tarina", 0.2)
	if h.kuultu() >= 3 and not h.valmis:
		h.valmis = true
		mielihyva = clampf(mielihyva + MesseniusLegenda.MIELIHYVA, 0.0, 100.0)
		maine = clampf(maine + MesseniusLegenda.MAINE, 0.0, 100.0)
		tilat.first("messenius_valmis", 0.3)
		_show_message("Kajaanin linna ei ole enää linna, mutta se muistetaan. Mielihyvä +%d, maine +%d." % [int(MesseniusLegenda.MIELIHYVA), int(MesseniusLegenda.MAINE)], 6.0)
	_save_game()


## Hiidenportin rotko (hiidenportti_legenda.gd, rotko_game.gd): kyltti kertoo, seinää kiivetään lavalta lavalle; humala lisää lipsumista.
func _hiidenportti_tasks() -> Array:
	var h: RefCounted = hiidenportti
	if h.kyltti and not h.ylhaalla:
		return [["Sotkamon Hiidenportti (taksi): kiipeä rotkon seinää ylimmälle lavalle (putoamisia %d)" % h.putoamisia, false]]
	return []


func _hiidenportti_acted(kind: String) -> void:
	match kind:
		"opas":
			retki_int.say(retki_int.next_line(), 5.0)
		"kyltti":
			if not hiidenportti.kyltti:
				hiidenportti.kyltti = true
				tilat.first("hiidenportti_kyltti", 0.2)
				_save_game()
			_show_message("Hiidenportti, Sotkamo. Rotkolaakson seinät ovat jyrkät, sanotaan (tarkistettava). Kiipeä lavalta lavalle ja lepää lavoilla.", 5.0)
		"kiipea":
			_start_hiidenportti()


func _start_hiidenportti() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var g := RotkoGame.new()
	g.drunk = _hand_shake()
	g.finished.connect(func(top: bool, falls: int) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		hiidenportti.nousuja += 1
		hiidenportti.putoamisia += falls
		var msg := "Kiipeily jäi kesken. Uusi yritys käy aina."
		if top:
			msg = "Ylhäällä! Putoamisia %d. Rotko jää alle, ja maisema aukeaa." % falls
			if not hiidenportti.ylhaalla:
				hiidenportti.ylhaalla = true
				mielihyva = clampf(mielihyva + HiidenporttiLegenda.MIELIHYVA, 0.0, 100.0)
				maine = clampf(maine + HiidenporttiLegenda.MAINE, 0.0, 100.0)
				tilat.first("hiidenportti_ylos", 0.3)
		_save_game()
		_show_message(msg, 4.5))
	add_child(g)


## Valentin Vaala -elokuvapäivät (#250 P14): Vaalan Veturitallilla kolmena viimeisenä päivänä 28 päivän jaksossa
## ("kesäkuun loppu"), esitykset klo 13-17. Ohjelma on yleinen (festivaalin päivät ja ohjelma: tarkistettava).
const VVAALA_ESITYS := Vector2(13 * 60, 17 * 60)


func _vvaala_paiva() -> bool:
	return (day - 1) % 28 >= 25


func _vvaala_auki() -> bool:
	return _vvaala_paiva() and _between(clock_min, VVAALA_ESITYS)


func _vvaala_kiinni_teksti() -> String:
	if _vvaala_paiva():
		return "Veturitalli: esitykset klo 13-17. Tule silloin."
	return "Veturitalli on kiinni. Valentin Vaala -elokuvapäivät ovat kunnan kesäkuun lopussa (joka 28. päivän lopussa)."


## Esitys: mykkäelokuva ja 78-levy; katsoja saa mielihyvää ja rauhoittuu. Kello kuluu 40 min.
func _start_vvaala() -> void:
	_act_begin("minigame")
	CamCtl.free_mouse = true
	var songs := Iskelmat.available()
	var g := VaalaEsitys.new()
	if not songs.is_empty():
		g.music_path = songs[day % songs.size()].path
	g.finished.connect(func(watched: bool) -> void:
		CamCtl.free_mouse = false
		_act_end()
		if not watched:
			_show_message("Poistuit kesken esityksen. Uusi esitys alkaa aina.", 3.0)
			return
		clock_min = fmod(clock_min + 40.0, 1440.0)
		tilat.add("stressi", -0.1)
		mielihyva = clampf(mielihyva + 4.0, 0.0, 100.0)
		tilat.first("valentin_vaala", 0.3)
		_show_message("Valentin Vaalan elokuvapäivät: vanha arkistoelokuva ja levymusiikkia. Kunnan 17 kelaa riittää koko viikonlopuksi.", 5.0))
	add_child(g)


func _manamansalo_tasks() -> Array:
	if not manamansalo.heard or manamansalo.found:
		return []
	var step := "mene Manamansaloon (taksi): juttele oppaan kanssa ja lue hautausmaan infotaulu"
	if manamansalo.clues():
		step = "tutki kirkon kivijalkaa hautausmaan mäellä Manamansalossa (taksi)"
	elif manamansalo.opas:
		step = "lue hautausmaan infotaulu Manamansalossa (taksi)"
	elif manamansalo.kyltti:
		step = "juttele Manamansalon oppaan kanssa (taksi)"
	return [["Manamansalon muistokirkko: " + step, false]]


## Manamansalon muistokirkko ja "kuolemansaari" (manamansalo_legenda.gd): kaikki "sanotaan"-muodossa, nimen tulkinta epävarma.
func _talk_manamansalo(id: String) -> void:
	if id != "manamansalo_kerro":
		return
	manamansalo.heard = true
	tilat.first("manamansalo_legenda", 0.2)
	_save_game()
	_talk_box.reply("Manamansalo? Oulujärven suurin saari. Sanotaan, että se oli metsästäjien hautausmaa ja että Kainuun ensimmäinen kirkko oli siellä 1559. "
		+ "Kuolemansaareksi sitä kuulemma kutsutaan, mutta nimestä on monta tulkintaa. Kysy oppaalta ja lue infotaulu.", _talk_options("taksi"),
		"Legenda: Manamansalon muistokirkko. Taksilla Manamansaloon: opas, infotaulu ja kirkon kivijalka.")


func _manamansalo_acted(kind: String) -> void:
	match kind:
		"opas":
			if not manamansalo.heard:
				retki_int.say("Tämä on muistokirkko. Saarella on vanha hautausmaa, kuulemma.", 4.0)
			elif not manamansalo.opas:
				manamansalo.opas = true
				tilat.first("manamansalo_opas", 0.2)
				_save_game()
				retki_int.say("Kuulemma täällä oli ensimmäinen kirkko 1559. Nimestä en tiedä varmasti. Lue infotaulu. (Päiväkirjaan tuli uutta.)", 7.0)
			else:
				retki_int.say("Kirkon kivijalka on hautausmaan mäellä. En ole kaivanut, eikä kuulu minulle.", 4.5)
		"infotaulu":
			if not manamansalo.heard:
				_show_message("Taulu: Manamansalon muistokirkko. Saarta sanotaan metsästäjien hautausmaaksi.", 4.0)
			elif not manamansalo.kyltti:
				manamansalo.kyltti = true
				tilat.first("manamansalo_kyltti", 0.2)
				_save_game()
				_show_message("Taulu: Kainuun ensimmäinen kirkko rakennettiin sanotaan tänne 1559, kivijalka on mäellä. Nimen \"kuolemansaari\" tulkinta on epävarma. (Päiväkirjaan tuli uutta.)", 7.0)
			else:
				_show_message("Taulu: sanotaan 1559, kivijalka mäellä. Nimen tulkinta epävarma.", 4.0)
		"jaanteet":
			if manamansalo.found:
				_show_message("Kivijalassa palaa kynttilä. Tarina on kerrottu.", 3.5)
			elif not manamansalo.heard or not manamansalo.clues():
				_show_message("Matala kivirivi mäellä. Jotain pitää vielä selvittää (opas, infotaulu).", 4.5)
			else:
				manamansalo.found = true
				maine = clampf(maine + ManamansaloLegenda.MAINE, 0.0, 100.0)
				tilat.first("manamansalo_loppu", 0.5)
				tilat.add("moraali", 0.2)
				Sfx.play("win_small", -4.0)
				_ending("manamansalon_kirkko")
				_save_game()
				_show_message("Seisot kivijalalla, jonka sanotaan olleen Kainuun ensimmäisen kirkon. Panit kynttilän palamaan vainajien muistoksi. "
					+ "Sanotaan, että niin kävi. Maine +%d." % int(ManamansaloLegenda.MAINE), 7.5)


## --- Tarina, tehtävät ja onnelliset loput (#132) ----------------------------------------------------------------

## Onnellinen loppu: kirjaa kokoelmaan ja ilmoittaa (uusi loppu erikseen).
func _ending(id: String) -> void:
	var new: bool = endings.record(id, day)
	var kind := "loppu" if Endings.is_loppu(id) else "hetki"
	Sfx.play("win_small", -6.0, 1.1)
	_queue_message("%s: %s%s  ·  yhteensä %d" % ["ONNELLINEN LOPPU" if kind == "loppu" else "LEGENDAARINEN HETKI", Endings.name_of(id),
		"  ·  UUSI! %d / %d" % [endings.distinct(kind), Endings.max_count(kind)] if new else "", endings.total(kind)], 4.5)
	_save_game()


## Loppukohtauksen tilastoriville: kirjaa lopun ja palauttaa tekstin (ei erillistä viestiä).
func _ending_line(id: String) -> String:
	var new: bool = endings.record(id, day)
	return "%s%s  ·  Onnellisia loppuja %d (erilaisia %d / %d)" % [Endings.name_of(id), "  UUSI!" if new else "",
		endings.total("loppu"), endings.distinct("loppu"), Endings.max_count("loppu")]


## Tarinan vihje puhujalta (quests.gd): tervehdyksessä aina, kun vihje on uusi; jutellessa uusi tai joskus toistona.
func _story_hint(who: String, hello: bool) -> String:
	if _santtu_hommat_later(who):
		return ""  # hommavihje vasta, kun hommat ovat käynnissä (lista lapussa)
	var before: int = quests.heard.size()
	var line: String = quests.hint_for(who, tilat.firsts, quest_flag)
	if line == "":
		return ""
	var fresh: bool = quests.heard.size() > before
	if fresh:
		_save_game()
		_queue_message("Päiväkirjaan (%s) tuli uutta." % Settings.action_key("journal"), 2.5)
	return line if fresh or (not hello and randf() < 0.4) else ""


## Uusi sivutehtävä tiedoksi: pelaajan ajatus (quests.gd idea) viestinä, ettei tehtävä ilmesty päiväkirjaan tyhjästä.
var _idea_t := 0.0


func _quest_ideas() -> void:
	quests.update_done(tilat.firsts, quest_flag, day, [])
	for q in quests.newly_known(tilat.firsts, quest_flag, day):
		if quests.check(q.done, tilat.firsts, quest_flag):
			continue  # tiedoksi ja tehdyksi samalla kertaa (esim. pummilla lavalle ilman vinkkiä): idea olisi myöhässä
		var idea: String = q.get("idea", q.text)
		_queue_message("%s\nPäiväkirjaan (%s): %s" % [idea, Settings.action_key("journal"), q.title],
			clampf(idea.length() / 16.0, 4.0, 7.0))
		_save_game()


## Kova nälkä Saloisissa: kerran päivässä ajatus, mistä saisi syötävää.
func _hunger_thought(away: bool) -> void:
	if away or state != "ulkona" or not "nalka" in tilat.chosen or tilat.value("nalka") >= -0.5:
		return
	if _msg_time > 0.0 or not _once_today("nalka_ajatus"):
		return
	_show_message("Vatsa kurnii… Eväät ja Gasthausin lounas auttaisivat.", 4.5)


## Tehtävien liput (quests.gd "flag:nimi").
func quest_flag(name: String) -> bool:
	if name.begins_with("ending_"):
		return endings.counts.has(name.trim_prefix("ending_"))
	match name:
		"paapeli":
			return endings.counts.has("paapeli")
		"korkit_kaikki":
			return korkit.distinct() >= Korkit.total_slots()
		"sauna_fixed":
			return mokki != null and mokki.sauna_fixed
		"pontikka_found":
			return pontikka_found
		"drone_all":
			return _drone_photo_count(_mokki_drone_names()) >= _mokki_drone_names().size()
		"santtu_5":
			return hommat != null and hommat.reviews.any(func(r: Dictionary) -> bool: return r.stars == 5)
		"viina_all":
			return viina_found.size() >= Mokki.VIINA.size()
		"asema_all":
			return asema_katkot.get("vaala", 0) == 2
	return false


## Sivutehtävän edistyminen päiväkirjaan.
func quest_progress(key: String) -> String:
	match key:
		"drooni":
			return "ilmakuvat %d / %d" % [_drone_photo_count(_mokki_drone_names()), _mokki_drone_names().size()]
		"viinakatkot":
			return "%d / %d" % [viina_found.size(), Mokki.VIINA.size()]
		"asemakatkot":
			return "%d / 1" % (1 if asema_katkot.get("vaala", 0) == 2 else 0)
		"wanharaahe":
			return "kuvat %d / %d" % [wanharaahe.kuvat.size(), WanharaaheLegenda.STOPS.size()]
		"kuvakirkko":
			return "löydetty %d / %d" % [kuvakirkko.found.size(), KuvakirkkoLegenda.TOTAL]
		"vanhaherra":
			return "sukelluksia %d" % vanhaherra.sukelluksia if vanhaherra.sukelluksia > 0 else ""
		"karhut":
			return "paras kuva %d / 100" % karhut.paras if karhut.yrityksia > 0 else ""
		"hiidenportti":
			return "nousuja %d" % hiidenportti.nousuja if hiidenportti.nousuja > 0 else ""
		"pyhakoski":
			return "tarinat %d / 3" % pyhakoski.kuultu()
		"messenius":
			return "koettu %d / 3" % messenius.kuultu()
		"raate":
			return "käyty %d / 3" % raate.kuultu()
		"kalajoki":
			return "harjoituspelejä voitettu %d" % kalajoki.harjoitus if kalajoki.harjoitus > 0 and kalajoki.voitot == 0 else ""
		"korkit":
			return "kansiossa %d / %d, tuplia %d" % [korkit.distinct(), Korkit.total_slots(), korkit.tuplat()]
		"tikka":
			return "ennätykset: darts %d, mökkitikka %d / 150" % [tikka_ennatys, mtikka_ennatys]
		"tekemiset":
			return "kokeiltu %d / %d" % [TEKEMISET.filter(func(k): return k in tilat.firsts).size(), TEKEMISET.size()]
		"hanttihommat":
			var n := 0
			for k in HANTTIHOMMAT:
				if k in tilat.firsts:
					n += 1
			return "kokeiltu %d / %d" % [n, HANTTIHOMMAT.size()]
	return ""


## Päiväkirjan sisältö (journal.gd).
func journal_data() -> Dictionary:
	_quest_ideas()  # juuri tiedoksi tullut tehtävä saa ideaviestinsä ennen kuin build() merkitsee sen tunnetuksi
	var d: Dictionary = quests.build(tilat.firsts, quest_flag, [], quest_progress, day)
	# Onnelliset loput ja legendaariset hetket omina listoinaan (löytämättömät null = ???).
	for kind in ["loppu", "hetki"]:
		var list: Array = []
		var piilossa := 0
		for e in Endings.ENDINGS:
			if (kind == "loppu") != Endings.is_loppu(e[0]):
				continue
			if Settings.get_v("k18_pois") and e[0] in K18_LOPUT:
				piilossa += 1
				continue
			if endings.counts.has(e[0]):
				list.append({"name": e[1], "desc": e[2], "count": endings.counts[e[0]], "day": endings.first_day.get(e[0], 0)})
			else:
				list.append(null)
		var nahty_piilossa: int = K18_LOPUT.filter(func(k): return endings.counts.has(k) and (kind == "loppu") == Endings.is_loppu(k)).size() if piilossa > 0 else 0
		d["loput" if kind == "loppu" else "hetket"] = {"distinct": endings.distinct(kind) - nahty_piilossa, "max": Endings.max_count(kind) - piilossa,
			"total": endings.total(kind), "list": list}
	d["riskit"] = _rikos_riskit()
	d["korkit"] = korkit.owned.duplicate()
	d["korkit_piilossa"] = korkit.piilossa
	if Settings.get_v("k18_pois"):
		d.side = d.side.filter(func(q): return not q.id in K18_SIDE)
	for s in d.side:
		s["spot"] = not s.done and not quest_spots(s.id).is_empty()
	_save_game()
	return d


## Muiden paikkakuntien tehtävät: "näytä kartalla" osoittaa K-Marketin taksitolpalle (retket.gd, lähtö taksilla). Kartalle
## niistä ei piirretä omia renkaita (kaikki samassa paikassa), vain kompassi.
const TEKEMISET := ["juoksulenkki", "lintutorni", "ronttonen", "hedelmapeli", "pajatso", "muskelivene", "juhannuskokko"]  # quests.gd tekemiset
const HANTTIHOMMAT := ["keikkatyo", "kesaduuni", "tyokkari", "pullonkeraus", "kioski_hengailu"]  # quests.gd hanttihommat
const TAXI_QUESTS := ["kalajoki", "kalalampi", "pubivisa", "hanhikiven_rajakivi", "pakkahuoneen_veistos", "peruskiven_kapseli", "manamansalon_kirkko", "tietokonemuseo",
	"wanharaahe", "kuvakirkko", "vanhaherra", "karhut", "hiidenportti", "pyhakoski", "messenius", "raate"]


## Sivutehtävän paikat (maailman x/z) kartan lyijykynämerkintöihin ja päiväkirjan "Näytä kartalla" -linkkiin.
## Tyhjä: ei merkkiä (liikkuva kohde, mökin homma tai salaisuus, jota ei ole vielä löydetty).
func quest_spots(_id: String) -> Array:
	return []  # kartalla ei tehtäväpaikkoja (retket: taksi Vaalasta)


## Kartan lyijykynämerkinnät tiedossa olevista sivutehtävistä: [otsikko, keskipiste, säde (m), tehty, id]. Rengas on
## väljä: keskipiste on siirretty paikasta 18–40 m (aina sama tehtävälle), joten perillä pitää vielä katsella.
## on_map: kartalle piirrettävät (kodin hommat pois).
const QUEST_RING := 70.0
func quest_marks(_on_map := false) -> Array:
	return []


## Päiväkirjan "Näytä kartalla": kompassi osoittaa merkinnän keskelle (ei tarkkaan paikkaan), päiväkirja sulkeutuu.
func show_quest_on_map(id: String) -> void:
	if id in TAXI_QUESTS:
		if _journal.visible:
			_journal.toggle()
		_show_message("Retki lähtee Vaalan K-Marketin taksitolpalta. Taksi vie perille.", 3.5)


## Matkaoppaan "taksitolppa kartalle": kompassi osoittaa retken lähtöpaikkaan, opas sulkeutuu. Vain taksilähtö.
func show_retki_on_map(id: String) -> void:
	if not Retket.LISTA.has(id) or Retket.LISTA[id].lahto != "taksi":
		return
	if _matkaopas.visible:
		_matkaopas.toggle()
	_show_message("Retki lähtee Vaalan K-Marketin taksitolpalta.", 3.5)


## Vessanpönttö (koti, mökin pesuhuone, mökin huussi): ensin kysytään ykkönen vai kakkonen (esinevalikko), sitten
## minipeli (wc_game.gd) ja lopuksi tulos (_wc_result).
var _wc_where := ""
## Juoksukaljat: kauppias perässä (shop_chaser.gd). Saloisissa taksiin ehtii juuri ja juuri, Vaalassa ei taksia.
var _shop_chaser: Node3D = null
var _chase_viina := 0  # Vaalassa juostut Koskenkorvat (kauppias ottaa takaisin, jos voittaa)
var _chase_loot := {}  # maksamatta viedyt: {"kalja": bool, "cart": [...], "bag": {...}} (kauppias ottaa takaisin)
var _wc_game: CanvasLayer  # käynnissä oleva minipeli (testit)


func _wc_walker() -> CharacterBody3D:
	match _wc_where:
		"mokki":
			return mokki_int.walker
	return walker_out


func _wc_busy(on: bool) -> void:
	if _wc_where == "mokki":
		mokki_int.busy = on
		if not on:
			mokki_int._enter_frame = Engine.get_process_frames()


func _open_wc_menu(where: String) -> void:
	_wc_where = where
	_wc_busy(true)
	var w := _wc_walker()
	w.controls_enabled = false
	if "speed" in w:
		w.speed = 0.0
	_menu_mode = "wc"
	_item_menu.open([["ykkonen", "Ykkönen – pikkunen hätä"], ["kakkonen", "Kakkonen – isompi asia"]], WC_ASK.pick_random())


func _wc_release() -> void:
	_wc_busy(false)
	_wc_walker().controls_enabled = true
	_hud.visible = true


func _start_wc(mode: String) -> void:
	_menu_mode = "give"
	_hud.visible = false
	var g := WcGame.new()
	g.mode = mode
	g.drunk = _hand_shake()
	g.flush = _wc_where != "huussi"
	g.finished.connect(_wc_result)
	add_child(g)
	_wc_game = g


## Minipelin tulos: helpotus (kerran päivässä), ja sotku tai tukos saa kotona Päivin tai nörtin, mökillä Santun
## huomauttamaan.
func _wc_result(mode: String, r: Dictionary) -> void:
	var where := _wc_where
	_wc_release()
	tilat.first(mode, 0.1)
	var who := "Päivi" if where == "koti" else "Santtu"
	if mode == "ykkonen":
		if not r.done:
			_show_message("Jäi kesken. Hätä palaa kyllä.", 2.0)
			return
		var acc: float = r.accuracy
		if _once_today("wc_ykkonen"):
			tilat.add("stressi", 0.05)
		if acc >= 0.85:
			_show_message("Napakymppi! Ei tippaakaan ohi.", 2.5)
		elif acc >= 0.6:
			_show_message("Melkein kaikki pönttöön. Pari tippaa reunalle.", 2.5)
		else:
			tilat.add("moraali", -0.05)
			if where == "koti":
				_show_message("Lattia lainehtii! %s huutaa: \"Kuka on taas pissiny lattialle?! Istualtaan jatkossa!\"" % who, 4.0)
			else:
				_show_message("Lattia lainehtii! %s: \"Superhost huomaa kaiken. Lattia pyyhitään!\"" % who, 4.0)
				if hommat.active:
					hommat.add_hermo(3.0)
		return
	if not r.done:
		_show_message("Jäi kesken. Tuntuu vielä.", 2.0)
		return
	var lines: Array[String] = []
	if _once_today("wc_kakkonen"):
		tilat.add("stressi", 0.15)
		tilat.add("vireys", 0.05)
	if r.hard > 0:
		tilat.add("kipu", -0.05 * r.hard)
		lines.append("Liian kovaa ponnistettu, peräpukamat muistuttaa.")
	if r.clog:
		tilat.add("moraali", -0.1)
		if where == "koti":
			lines.append("Pönttö tukossa! Nörtti huutaa: \"Kuka tukki taas pöntön? Mää en ainakaan!\"")
		else:
			lines.append("Pönttö tukossa! %s: \"Mökin viemäri ei vedä noin paljoa paperia!\"" % who)
			if hommat.active:
				hommat.add_hermo(5.0)
	elif r.sheets < WcGame.PAPER_OK.x:
		tilat.add("moraali", -0.05)
		lines.append("Säästeliäs paperinkäyttö. Toivottavasti riitti.")
	else:
		lines.append("Siistiä työtä." + (" Vettä perään." if where != "huussi" else " Huussin luukku kiinni."))
	_show_message("\n".join(lines), 3.5)


## Kantaminen näkyy ulkokävelijällä ja sisätilan kävelijällä.
func _set_beer_carry() -> void:
	walker_out.set_carrying(beers > 0)
	var w := _active_walker()
	if w != walker_out and w.has_method("set_carrying"):
		w.set_carrying(beers > 0)


## Marja- ja sienipaikat: pysähdy mättään viereen ja poimi E:llä.
func _forage_logic() -> void:
	var p := player.global_position
	if _pick_t >= 0.0:
		var dt := get_process_delta_time()
		_pick_t += dt
		var sd := Vector2(_pick_spot.pos.x - p.x, _pick_spot.pos.z - p.z).length()
		if sd > 4.5 or player != walker_out:
			_stop_picking()
			return
		if _pick_spot.kind in BERRIES:
			_pick_berries(dt)
			return
		_hint.text = "Poimitaan %s... %d" % [GOODS[_pick_spot.kind].name, ceili(PICK_TIME - _pick_t)]
		if _pick_t >= PICK_TIME:
			_pick_done()
		return
	if _hint.text != "":
		return
	var near: Array = []
	for f in mokki_forage:
		if not f.taken:
			var dm: float = Vector2(f.pos.x - p.x, f.pos.z - p.z).length()
			if dm < near[1]:
				near = [f, dm]
	if near[0].is_empty() or near[1] > 3.2:
		return
	var f: Dictionary = near[0]
	if player == bike:
		_hint.text = "Täällä on %s!   [F] Nouse pyörän selästä poimimaan" % GOODS[f.kind].name
		return
	if _bucket_total() >= BUCKET_MAX:
		_hint.text = "Ämpäri täynnä (%d l). Myy naapureille!" % BUCKET_MAX
	else:
		_hint.text = "[E] Poimi %s" % GOODS[f.kind].name
		if Input.is_action_just_pressed("interact") and not player.is_stunned():
			_pick_t = 0.0
			_pick_spot = f
			player.speed = 0.0
			if f.kind in BERRIES:
				# A/D ovat poimiessa kyykky ja ylös, joten hahmo ei käänny niistä.
				_pick_meter = 0.0
				_pick_down = false
				_pick_idle = PICK_IDLE
				_pick_locked = true
				walker_out.controls_enabled = false
			else:
				_grunt()  # kumartuu sienen luo


## Ähkäisy kumartuessa tai noustessa (chance = todennäköisyys); lyhyt tauko ettei ähinä mene päällekkäin.
func _grunt(chance := 1.0) -> void:
	if Time.get_ticks_msec() < _grunt_next or randf() > chance:
		return
	_grunt_next = Time.get_ticks_msec() + GRUNT_GAP_MS
	Sfx.play("grunt", -6.0, randf_range(0.92, 1.08))


## Marjat: kyykkyyn (A) ja ylös (D) vuorotellen oikeaan tahtiin täyttää poimintamittarin. Väärä nappi tai
## hätäinen räpellys pudottaa marjoja, tauolla mittari valuu. Kyykkiminen kuluttaa kuntoa, ja tyhjällä
## kunnolla selkä pakottaa tauolle. W/S lopettaa.
func _pick_berries(dt: float) -> void:
	if Input.is_action_just_pressed("forward") or Input.is_action_just_pressed("back"):
		_stop_picking()
		return
	var goods: String = GOODS[_pick_spot.kind].name
	_pick_idle += dt
	if walker_out.exhausted:
		walker_out.pose = ""
		_hint.text = "Selkä! Suorista hetki ennen kuin jatkat %s poimintaa.   %s lopeta" % [goods, Settings.pair("forward", "back")]
		return
	walker_out.stamina = maxf(0.0, walker_out.stamina - BEND_DRAIN * dt)
	if walker_out.stamina <= 0.0:
		walker_out.exhausted = true
		walker_out.pose = ""
		_show_message("Oho, selkä! Pakko pitää tauko.", 1.5)
		Sfx.play("groan", -2.0)
		return
	var want := "right" if _pick_down else "left"
	var other := "left" if _pick_down else "right"
	if Input.is_action_just_pressed(want):
		if _pick_idle < PICK_TOO_FAST:
			_pick_meter -= PICK_FUMBLE
		else:
			_pick_meter += PICK_GAIN
		_grunt(lerpf(0.25, 0.8, 1.0 - walker_out.stamina / 100.0))  # väsyneenä ähistään tiheämmin
		_pick_down = not _pick_down
		walker_out.pose = "Crouch_Idle" if _pick_down else ""
		_pick_idle = 0.0
	elif Input.is_action_just_pressed(other):
		_pick_meter -= PICK_FUMBLE
		_pick_idle = 0.0
		Sfx.play("rattle", -12.0, 1.4)
	elif _pick_idle > PICK_IDLE:
		_pick_meter -= PICK_DECAY * dt
	_pick_meter = clampf(_pick_meter, 0.0, 1.0)
	var bar := "▮".repeat(roundi(_pick_meter * 10.0)) + "▯".repeat(10 - roundi(_pick_meter * 10.0))
	_hint.text = "Poimitaan %s %s   %s   %s lopeta" % [goods, bar,
		Settings.cap("right") + " ylös" if _pick_down else Settings.cap("left") + " kyykkyyn", Settings.pair("forward", "back")]
	if _pick_meter >= 1.0:
		_pick_done()


const FORAGE_REGROW := Vector2i(1, 5)  # poimittu paikka kasvaa takaisin tämän päivämäärän välein


## Aamulla: poimitut marja- ja sienipaikat, joiden aika on tullut, kasvavat takaisin (Saloinen ja mökki).
func _regrow_forage() -> void:
	for f in mokki_forage:
		if f.taken and day >= int(f.get("regrow", 0)):
			f.taken = false
			if is_instance_valid(f.node):
				f.node.visible = true


func _pick_done() -> void:
	var liters: int = mini(FORAGE_KINDS[_pick_spot.kind].liters, BUCKET_MAX - _bucket_total())
	bucket[_pick_spot.kind] = bucket.get(_pick_spot.kind, 0) + liters
	_pick_spot.taken = true
	_pick_spot.regrow = day + randi_range(FORAGE_REGROW.x, FORAGE_REGROW.y)  # kasvaa takaisin 1–5 päivän päästä
	tilat.first("poiminta_" + _pick_spot.kind)
	# Kyykkiminen väsyttää, mutta metsässä olo virkistää.
	tilat.add("vasymys", -0.05)
	tilat.add("stamina", -0.05)
	tilat.add("vireys", 0.1)
	_pick_spot.node.visible = false
	_show_message("+%d l %s ämpäriin" % [liters, GOODS[_pick_spot.kind].name], 2.0)
	Sfx.play("pickup", -4.0, 1.2)
	if not (_pick_spot.kind in BERRIES):
		_grunt()  # nousee ylös sienen kanssa
	_stop_picking()


## Poiminta loppuu. restore = palauta ohjaus (ei, jos tappelu tai uusi päivä hoitaa sen).
func _stop_picking(restore := true) -> void:
	_pick_t = -1.0
	walker_out.pose = ""
	if _pick_locked and restore:
		walker_out.controls_enabled = true
	_pick_locked = false


## Droonin alusta kotipihalla tai mökin pihalla: jalan E lähettää droonin ilmaan. Drooni kulkee mukana, joten
## se odottaa sen paikan alustalla, jossa pelaaja on.
func _drone_logic() -> void:
	var at_m := _at_mokki()
	var parked := _drone_pad(at_m) + Vector3(0, 0.16, 0)
	if _drone_parked.position.distance_to(parked) > 0.5:
		_drone_parked.position = parked
	if _hint.text != "" or player != walker_out or player.is_stunned():
		return
	var pad := _drone_pad(at_m)
	var p := player.global_position
	if Vector2(p.x - pad.x, p.z - pad.z).length() > 1.8:
		return
	if drone_broken_day == day:
		_hint.text = "Drooni on rikki. Uudet potkurit tulevat huomenna postissa."
		return
	if drone_battery < 0.25:
		_hint.text = "Droonin akku latautuu (%d %%)." % roundi(drone_battery * 100.0)
		return
	var names := _drone_names(at_m)
	_hint.text = "[E] Lennätä droonia (akku %d %%, ilmakuvia %d/%d)" % [roundi(drone_battery * 100.0),
		_drone_photo_count(names), names.size()]
	if Input.is_action_just_pressed("interact"):
		_start_drone()


## Alustan keskipiste maanpinnalla (maailmassa): kotipiha tai mökin piha.
func _drone_pad(at_m: bool) -> Vector3:
	return mokki.gpos(Mokki.DRONE_LOCAL)


## Kuvattavien kohteiden nimet (id -> nimi) paikan mukaan.
func _drone_names(at_m: bool) -> Dictionary:
	return _mokki_drone_names()


func _drone_photo_count(names: Dictionary) -> int:
	return drone_photos.filter(func(id: String) -> bool: return names.has(id)).size()


## Mökin kohteet ja lentoalueen nimetyt järvet (id "m_järvi:<nimi>" -> nimi). Lasketaan kerran; järvien
## pisteet (bbox:n keskipiste, jos se on vedessä) jäävät _mokki_lakes-sanakirjaan.
func _mokki_drone_names() -> Dictionary:
	if _mokki_drone_cache.is_empty():
		var out := MOKKI_DRONE_POIS.duplicate()
		var data := Mokki.map_data()
		for i in data.water.size():
			var nm: String = data.water_names[i]
			var id := "m_järvi:" + nm
			if nm == "" or out.has(id):
				continue
			var c: Vector2 = data.water_bbox[i].get_center()
			if c.length() < MOKKI_DRONE_R - 80.0 and Geometry2D.is_point_in_polygon(c, data.water[i]):
				out[id] = nm
				_mokki_lakes[id] = Vector3(c.x, Mokki.water_level(i), c.y)
		_mokki_drone_cache = out
	return _mokki_drone_cache


func _start_drone() -> void:
	_mokki_prev = state
	state = "minigame"
	walker_out.controls_enabled = false
	walker_out.speed = 0.0
	var at_m := _at_mokki()
	var pad := _drone_pad(at_m)
	walker_out.rotation.y = B.yaw_to(pad - walker_out.global_position)
	_drone_parked.visible = false
	var d := DroneGame.new()
	d.position = pad
	d.battery = drone_battery
	var names := _drone_names(at_m)
	d.pois = _mokki_drone_pois()
	d.photo_total = names.size()
	d.photo_count = _drone_photo_count(names)
	if at_m:
		# Mökin maasto: järvien kohdalla pinta on vesi (sinne pudonnut drooni on mennyttä).
		var surface := func(x: float, z: float) -> Vector2:
			var l: Vector3 = mokki.to_local(Vector3(x, 0, z))
			var wi := Mokki.water_at(l.x, l.z)
			return Vector2(wi, Mokki.water_level(wi) if wi >= 0 else Mokki.h(l.x, l.z))
		d.ground = func(x: float, z: float) -> float: return mokki.global_position.y + surface.call(x, z).y
		d.is_water = func(x: float, z: float) -> bool: return surface.call(x, z).x >= 0.0
		d.in_bounds = func(q: Vector2) -> bool: return q.distance_to(Vector2(MOKKI_POS.x, MOKKI_POS.z)) < MOKKI_DRONE_R
	d.photographed.connect(_on_drone_photo)
	d.hud = _hud
	d.finished.connect(_on_drone_finished)
	_drone = d
	add_child(d)
	# Tutka, kompassi, kartta ja ruoho seuraavat droonia lennon ajan.
	# Lennon ajaksi HUD:sta näkyvät vain tutka, kompassi ja viestit.
	for c in _hud.get_children():
		if c is CanvasItem and c not in [_minimap, _compass, _msg]:
			c.set_meta("drone_hidden", c.visible)
			c.visible = false
	_minimap.player = d.body
	_compass.player = d.body
	_paper.player = d.body
	tilat.first("drooni", 0.3)


## Mökin ilmakuvakohteet: pihan rakennukset, laituri, metsästyslava, Santtu ja järvet.
func _mokki_drone_pois() -> Array:
	var names := _mokki_drone_names()
	var fixed := {"m_mokki": Vector3(Mokki.COTTAGE_LOCAL.x, 1.5, Mokki.COTTAGE_LOCAL.y), "m_savusauna": Mokki.SAUNA_LOCAL,
		"m_poreamme": Mokki.TUB_LOCAL, "m_keittio": Mokki.KITCHEN_LOCAL, "m_laituri": Mokki.DOCK_LOCAL, "m_lava": Mokki.HUNT_LOCAL}
	var out: Array = []
	for id in fixed:
		var at: Vector3 = mokki.gpos(fixed[id] + Vector3(0, 1.0, 0))
		out.append({"id": id, "name": names[id], "pos": func() -> Vector3: return at})
	var kp := Mokki.still_position()
	var kat: Vector3 = mokki.gpos(Vector3(kp.x, Mokki.h(kp.x, kp.y) + 1.0, kp.y))
	out.append({"id": "m_kalle", "name": names.m_kalle, "pos": func() -> Vector3: return kat})
	var santtu: Node3D = mokki.santtu
	out.append({"id": "m_santtu", "name": names.m_santtu, "pos": func() -> Vector3:
		return santtu.global_position + Vector3(0, 1.0, 0) if is_instance_valid(santtu) and santtu.is_visible_in_tree() \
			else Vector3(0, -9999, 0)})
	for id in _mokki_lakes:
		var at: Vector3 = mokki.to_global(_mokki_lakes[id])
		out.append({"id": id, "name": names[id], "pos": func() -> Vector3: return at})
	return out


func _on_drone_photo(id: String) -> void:
	if id in drone_photos:
		return
	var names := _drone_names(id.begins_with("m_"))
	var before := _drone_photo_count(names)
	drone_photos.append(id)
	var n := _drone_photo_count(names)
	if _drone != null:
		_drone.photo_count = n
	tilat.add("kokemus", 0.05)
	Sfx.play("win_small", -8.0, 1.2)
	if id == "pontikka" and not pontikka_found:
		pontikka_found = true
		_queue_message("Kuusikosta nousee savua... Pannu-Sulon pontikkapannu! Paikka merkittiin karttaan (M).", 4.0)
	if n == names.size() and n > before:  # vain kohdelistan viimeinen kuva (legendakuvat eivät toista palkintoa)
		_queue_message("Kaikki mökin ilmakuvat otettu! Santtu saa uudet kuvat Airbnb-ilmoitukseen.", 4.0)
		tilat.add("moraali", 0.1)
	_save_game()


func _on_drone_finished(result: String) -> void:
	drone_battery = _drone.battery
	_drone.queue_free()
	_drone = null
	_drone_parked.visible = true
	for c in _hud.get_children():
		if c.has_meta("drone_hidden"):
			c.visible = c.get_meta("drone_hidden")
			c.remove_meta("drone_hidden")
	state = _mokki_prev
	_minimap.player = player
	_compass.player = player
	_paper.player = player
	walker_out.controls_enabled = true
	walker_out.activate_camera()
	if _once_today("drooni"):
		tilat.add("stressi", 0.1)
		tilat.add("keskittyminen", 0.1)
	if result == "crashed":
		drone_broken_day = day
		drone_battery = 0.0
		tilat.add("moraali", -0.1)
		_show_message("Drooni hajosi. Romut kerätty, uudet potkurit huomenna.", 3.5)
	else:
		var names := _drone_names(_at_mokki())
		_queue_message("Drooni laskeutui. Ilmakuvia %d/%d." % [_drone_photo_count(names), names.size()], 3.0)  # ei peitä viimeisen kuvan viestiä


## Mitä pojille voi antaa: [[id, nimi], ...].
func _give_items() -> Array:
	var items: Array = []
	if has_ball:
		items.append(["pallo", "Jalkapallo"])
	if beers > 0:
		items.append(["kalja", "Kalja (%d)" % beers])
	if has_sausage:
		items.append(["makkara", "Grillimakkara"])
	if has_matches:
		items.append(["tikut", "Tulitikut"])
	if has_chocolate:
		items.append(["suklaa", "Suklaalevy"])
	if has_mower_part:
		items.append(["varaosa", "Leikkurin varaosa"])
	if not bucket.is_empty():
		items.append(["ampari", "Ämpäri (marjat ja sienet)"])
	if not paivi_bag.is_empty():
		items.append(["ostokset", "Päivin ostokset"])
	if kota_halot > 0:
		items.append(["halko", "Halko"])
	return items


## T: syömävalikko mukana olevista eväistä.
## Vaalan matkalla valikon E ei saa avata ovia: auki ollessa estetty, ja sulkeutumisruudulla myös.
func _mopo_menu(open: bool) -> void:
	if mopo_trip == null:
		return
	mopo_trip.menu_open = open
	if not open:
		mopo_trip._resume_frame = Engine.get_process_frames()


## Ohjattava hahmo: sisätiloissa sisätilan oma kävelijä, muuten pelaaja (ulkona odottava kävelijä ei liiku).
func _active_walker() -> CharacterBody3D:
	match state:
		"in_shop":
			return interior.walker
		"in_siitari":
			return siitari_int.walker
		"in_apteekki":
			return apteekki_int.walker
		"in_asema":
			return asema_int.walker
		"in_raahe":
			return raahe_int.walker
		"in_retki":
			return retki_int.walker
		"in_mokki":
			return mokki_int.walker
	return player


## T sisätiloissa: sama syö/juo-valikko kuin ulkona, kun hahmo on vapaana (ei minipeliä, keskustelua tai valikkoa).
func _indoor_eat() -> void:
	if not state in ["in_shop", "in_siitari", "in_apteekki", "in_raahe", "in_home", "in_mokki", "in_garage", "in_asema", "in_kirppis", "in_varasto", "in_retki"] or _item_menu.is_open() \
			or _talk_box.is_open():
		return
	if Input.is_action_just_pressed("eat") and _active_walker().controls_enabled:
		_open_eat_menu()


func _open_eat_menu() -> void:
	var items: Array = []
	for k in ["pulla", "piirakka", "mustikkapiirakka", "savukala", "savuriista", "karrella"]:
		if food.get(k, 0) > 0:
			items.append([k, "%s (%d)" % [FOODS[k].name, food[k]]])
	if has_chocolate:
		items.append(["suklaa", FOODS.suklaa.name])
	if beers > 0:
		items.append(["kalja", "Kalja (kannossa %d)" % beers])
	if viina_pullot > 0:
		items.append(["viina", "Huikka kätköviinaa (%d pulloa)" % viina_pullot])
	if pontikka > 0:
		items.append(["pontikka", "Huikka Korpi-Kallen pontikkaa (%d pulloa)" % pontikka])
	for k in ["puolukka", "mustikka"]:
		if bucket.get(k, 0) > 0:
			items.append([k, "%s – ämpärissä %d l" % [FOODS[k].name, bucket[k]]])
	for k in _laake_keys():
		if laake.get(k, 0) > 0:
			items.append([k, "%s (%d)" % [_laake_label(k), laake[k]]])
	if klaffipoyta:
		items.append(["klaffipoyta", "Pystytä klaffipöytä (jatka lääkkeitä)"])
	if Looks.boots != "":
		items.append(["saappaat", "Kumisaappaat pois ja reppuun"])
	elif Saappaat.bag != "":
		items.append(["saappaat", "Kumisaappaat repusta jalkaan"])
	if items.is_empty():
		_show_message("Ei mitään syötävää eikä juotavaa. Kaupan leipähyllystä saa korvapuusteja ja piirakoita, metsästä marjoja, mökin savustimesta kalaa ja riistaa.", 3.0)
		return
	var w := _active_walker()
	w.controls_enabled = false
	if "speed" in w:
		w.speed = 0.0
	_mopo_menu(true)
	_interior_busy(true)
	_msg.text = ""
	_msg_time = 0.0
	_menu_mode = "eat"
	_item_menu.open(items, "Mitä syöt tai juot?")


## Omat juomat baarissa: baarimikko huomaa joka toisen kerran (OWN_DRINK_SEEN); ensin varoitus, toisella ulos.
const OWN_DRINK_SEEN := 0.5
const OWN_DRINK_WARN := ["Hei! Omia juomia ei täällä juoda.", "Pullo pois, tää on anniskeluravintola!",
	"Nähtiin kyllä. Vielä kerran niin lähdet."]
var _own_drink_warned := false  # nollataan baariin tullessa


func _own_drink_in_bar() -> void:
	if not state in ["in_raahe", "in_siitari"] or randf() >= OWN_DRINK_SEEN:
		return
	var bar = raahe_int if state == "in_raahe" else siitari_int
	if not _own_drink_warned:
		_own_drink_warned = true
		bar.bartender_say(OWN_DRINK_WARN.pick_random())
		tilat.add("stressi", -0.05)
		_show_message("Baarimikko huomasi omat juomat. Seuraavasta lentää ulos.", 2.5)
		return
	bar.bartender_say("Nyt riitti! Ulos, ja heti!")
	bar.walker.controls_enabled = false
	maine = clampf(maine - 5.0, 0.0, 100.0)
	tilat.add("moraali", -0.1)
	Sfx.play("lose", -4.0)
	_show_message("Baarimikko heitti sinut ulos omien juomien takia!", 3.0)
	tilat.first("baarista_ulos", 0.3)
	var where := state
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if state != where:
			return
		if where == "in_raahe":
			_raahe.kicked = true
			_on_raahe_exited()
		else:
			_on_siitari("lahde")
			_show_message("Siitarista heitettiin ulos omien juomien takia. Mopo odottaa pihassa.", 3.5))


## Sisätilan toimintopisteet pois päältä valikon ajaksi: valikon valinta-E ei saa samalla avata ovea (ulos) tai
## toimia hyllyllä. Suljettaessa vielä saman ruudun yli (_enter_frame).
func _interior_busy(on: bool) -> void:
	var it: Node = {"in_home": home_int, "in_garage": garage_int, "in_mokki": mokki_int, "in_shop": interior,
		"in_raahe": raahe_int, "in_retki": retki_int, "in_siitari": siitari_int, "in_apteekki": apteekki_int, "in_asema": asema_int, "in_kirppis": kirppis_int, "in_varasto": varasto_int}.get(state)
	if it == null:
		return
	it.busy = on
	if not on:
		it._enter_frame = Engine.get_process_frames()


func _on_eat(id: String) -> void:
	_interior_busy(false)
	_active_walker().controls_enabled = true
	_mopo_menu(false)
	if id == "saappaat":
		_bag_boots()
		return
	if id == "klaffipoyta":
		if _journal.visible:
			_journal.toggle()
		_start_klaffipoyta.call_deferred()
		return
	if APTEEKKI_MENU.has(_laake_base(id)):
		if laake.get(id, 0) > 0:
			_take_laake(id)
		return
	match id:
		"pulla", "piirakka", "savukala", "savuriista", "karrella", "mustikkapiirakka", "makkaraperunat", "piirakka_kaikilla", "hampurilainen":
			if food.get(id, 0) <= 0:
				return  # valikossa vain omat eväät; varmistus, ettei tyhjää syödä
			food[id] -= 1
			if food[id] <= 0:
				food.erase(id)
		"suklaa":
			has_chocolate = false
		"kalja":
			beers -= 1
			player.set_carrying(beers > 0)
			_drink(1)
			tilat.first("syo_kalja", 0.1)
			Sfx.play("glass", -6.0, 1.2)
			_show_message(["Tsihh. Ah.", "Kylmää ja hyvää.", "Yks ei oo yhtään.", "Päivin ei tarvi tietää."].pick_random(), 1.8)
			_own_drink_in_bar()
			return
		"viina":
			viina_pullot -= 1
			tilat.add("humala", 0.25)
			tilat.add("kipu", 0.1)
			tilat.add("stressi", FOODS.viina.stressi)
			tilat.add("moraali", FOODS.viina.moraali)
			tilat.first("syo_viina", 0.1)
			Sfx.play("glass", -6.0, 0.9)
			_show_message(["Kurkkua polttaa.", "Metsän makua.", "Lämmittää mukavasti.", "Tätä ei Päivi näe."].pick_random(), 1.8)
			_own_drink_in_bar()
			return
		"pontikka":
			pontikka -= 1
			tilat.add("humala", 0.3)
			tilat.add("kipu", 0.1)
			tilat.add("stressi", 0.1)
			_lava_courage_day = day
			tilat.first("syo_pontikka", 0.1)
			Sfx.play("glass", -6.0, 0.8)
			_show_message(["Kurkku tulessa! Nyt uskaltaa vaikka lavalle.", "Korpi-Kallen tavaraa. Silmät vettyy.",
				"Rohkeutta pullosta. Varpaat kyllä kärsii."].pick_random(), 2.5)
			_own_drink_in_bar()
			return
		"puolukka", "mustikka":
			bucket[id] -= 1
			if bucket[id] <= 0:
				bucket.erase(id)
	var f: Dictionary = FOODS[id]
	_eat(f.nalka)
	for k in ["stressi", "moraali", "vireys"]:
		if f.has(k):
			tilat.add(k, f[k])
	tilat.first("syo_" + id, 0.1)
	Sfx.play("pickup", -6.0, 0.6)
	_show_message(["Nam.", "Maistuu!", "Ei paha.", "Hyvää eväsleipää parempi."].pick_random(), 1.5)


## Esine pojille: pallo = palkkio, kalja = pojat juoksevat nauraen pois, muu = heittävät takaisin ja kivisade.
## Pallosta palauttaa keskusteluikkunan inforivin (muut lopettavat keskustelun ja näkyvät viestinä).
func _on_give(id: String) -> String:
	match id:
		"pallo":
			has_ball = false
			_ball_quest = "done"
			money += BALL_REWARD
			var first: bool = not ("jalkapallo" in tilat.firsts)
			if first:
				tilat.firsts.append("jalkapallo")
			tilat.add("moraali", randf_range(0.1, 0.5))
			tilat.add("kokemus", randf_range(0.4, 0.6) if first else randf_range(0.1, 0.3))
			Sfx.play("win_small")
			return "Pallo palautettu! Pojat antoi %s €." % _eur(BALL_REWARD)
		"kalja":
			beers -= 1
			player.set_carrying(beers > 0)
			tilat.add("moraali", -0.2)
			_show_message("Pojat nappasi kaljan ja juoksi nauraen pois!", 3.0)
		_:
			_show_message("Pojat heitti sen takaisin ja alkoi heitellä kivillä!", 3.0)
	return ""


## Jatkuvat tilavaikutukset ulkona (sekunnissa). Arvot ovat -1..+1, joten 0,01/s = minuutissa 0,6.
func _stats_tick(delta: float) -> void:
	var t := tilat
	var moving := absf(player.speed) > 0.3
	var sprint: bool = (player == walker_out and absf(player.speed) > 3.0) or (player == bike and bike.sprinting)
	_still_t = 0.0 if moving else _still_t + delta
	var resting := _still_t > 3.0
	# Nälkä: aika ja liike kuluttavat.
	t.add("nalka", -(0.002 + (0.002 if moving else 0.0)) * delta)
	if wound_big:
		t.add("kipu", -0.004 * delta)  # karhun raapaisut kirveltävät pahemmin, kunnes hoidetaan
	# Väsymys ja stamina: sprintti kuluttaa, tauko palauttaa.
	if sprint:
		t.add("vasymys", -0.01 * delta)
		t.add("stamina", -0.01 * delta)
	elif resting:
		t.add("vasymys", 0.01 * delta)
		t.add("stamina", 0.01 * delta)
	if "nalka" in t.chosen and "vasymys" in t.chosen and t.value("nalka") < -0.5 and t.value("vasymys") < -0.5:
		t.add("stamina", -0.003 * delta)  # nälkä ja väsymys samana päivänä vievät voimat
	# Kipu hellittää ajan myötä.
	t.add("kipu", 0.003 * delta)
	# Stressi: jahti on aikapainetta, paikallaan olo mukavassa paikassa rauhoittaa.
	if resting and _pleasant_spot():
		t.add("stressi", 0.02 * delta)
		t.add("vireys", 0.006 * delta)
	# Vireys: rauha luonnossa ja selvin päin nostaa, humala, nälkä ja väsymys laskevat.
	if resting and player.surface in ["forest", "meadow", "bog"]:
		t.add("vireys", 0.004 * delta)
	if t.value("humala") <= 0.0:
		t.add("vireys", 0.001 * delta)
	elif t.value("humala") > 0.5:
		t.add("vireys", -0.005 * delta)
	if t.value("nalka") < -0.5 or t.value("vasymys") < -0.5:
		t.add("vireys", -0.002 * delta)
	# Keskittyminen kärsii stressistä.
	if t.value("stressi") < -0.5:
		t.add("keskittyminen", -0.002 * delta)
	# Kokemus: pitkä paikallaan olo laskee, kova humala "opettaa".
	if _still_t > 10.0:
		t.add("kokemus", -0.002 * delta)
	if t.value("humala") > 0.7:
		t.add("kokemus", 0.003 * delta)
	# Humala haihtuu hitaasti.
	t.add("humala", -0.002 * delta)
	_stat_effects()


## Päivän kolmen tilan palkinnot ja haitat (day_stats.gd effect): päällä heti, kun palkki ylittää rajan
## (+0,5 / -0,5; humalatila 0,3–0,6 / yli 0,8). Muut tilat kuin päivän kolme eivät vaikuta. Ks. docs/tilat.md.
func _stat_effects() -> void:
	var t := tilat
	# Stressi: rauhallisena mummot suuttuvat hitaammin, kireänä Päivi ajaa lujempaa.
	var e: int = t.effect("stressi")
	if is_instance_valid(mummot):
		mummot.anger_speed = _anger_base * (1.3 if e > 0 else 1.0)
	# Nälkä: kylläisenä kulkee kevyemmin, nälkäisenä raskaammin (jalan ja pyörällä).
	e = t.effect("nalka")
	var perv: float = perv_mult if day * 1440.0 + clock_min < perv_until else 1.0  # pervitiini: kaikki liike +50 %
	walker_out.speed_mult = (1.0 + 0.1 * e) * perv
	bike.boost = perv
	if mopo_trip != null and mopo_trip.mopo != null:
		mopo_trip.mopo.boost = perv
	# Väsymys: virkeänä juoksu ja spurtti kuluttavat vähemmän, väsyneenä kunto palautuu hitaammin.
	e = t.effect("vasymys")
	walker_out.drain_mult = 0.7 if e > 0 else 1.0
	walker_out.recover_mult = 0.5 if e < 0 else 1.0
	# Kipu: kipeänä ontuu (juoksu ja hyppy). Palkinto (lisäkesto) tulee tappelun alussa (_start_fight).
	e = t.effect("kipu")
	walker_out.run_mult = 0.85 if e < 0 else 1.0
	walker_out.jump_mult = 0.75 if e < 0 else 1.0
	# Stamina: hyvissä voimissa spurtti on rajumpi, voimattomana ei juosta eikä spurtata.
	e = t.effect("stamina")
	bike.sprint_mult = 1.6 if e > 0 else PlayerBike.SPRINT
	walker_out.no_sprint = e < 0
	# Vireys: virkeänä tutka näkee kauemmas, tokkuraisena usva tihenee.
	e = t.effect("vireys")
	_minimap.range_m = Minimap.FAR_RANGE if e > 0 else Minimap.RANGE
	var far: float = Settings.view_far() * (0.5 if e < 0 else 1.0)
	_env.fog_depth_begin = 90.0 * far / 900.0
	_env.fog_depth_end = 700.0 * far / 900.0
	# Kovassa humalassa pyörän ja kävelyn ohjaus heittelee (drunk_wobble.gd), kuten mopolla: aina, vaikka humala
	# ei olisi päivän tila. Humalan palkinto (tappelun iskut) vaatii, että humala on päivän tiloissa.
	var drunk: float = t.value("humala")
	bike.drunk = drunk
	walker_out.drunk = drunk
	# Moraali (kaupan hinnat), keskittyminen (repun kauppalista), kokemus (minipelien käsi, _hand_shake) ja
	# humalan palkinto (tappelun iskut) luetaan siellä, missä niitä käytetään.


## Minipelien käden huojunta (game.drunk): humala, ja kokemus-tila vakauttaa (-0,15) tai horjuttaa (+0,15).
func _hand_shake() -> float:
	return clampf(tilat.value("humala") - 0.15 * tilat.effect("kokemus"), 0.0, 1.0)


var _today: Array = []  # tänään jo saadut kertabonukset (ettei E:n hakkaaminen kasvata tiloja loputtomiin)


## Kertabonus päivässä: palauttaa true vain ensimmäisellä kerralla tänään.
func _once_today(id: String) -> bool:
	if id in _today:
		return false
	_today.append(id)
	return true


## Mukava paikka: syttynyt nuotio laavulla, tuli kodassa, Kiilinlammen grillikatos tai mökin piha.
func _pleasant_spot() -> bool:
	var p := player.global_position
	if p.distance_to(mokki.global_position) < 35.0:
		return true
	return false


## Kalja (tai useampi): humala nousee, kipu hellittää, mutta moraali ja keskittyminen kärsivät.
func _drink(n: int) -> void:
	for i in n:
		_korkki("kalja")
	tilat.add("humala", 0.12 * n)
	tilat.add("kipu", 0.05 * n)
	tilat.add("stamina", 0.05 * n)
	tilat.add("nalka", 0.04 * n)
	tilat.add("moraali", -0.04 * n)
	tilat.add("keskittyminen", -0.05 * n)


## Avatusta pullosta jää korkki (#290): ensimmäinen aloittaa kansion, uusi ja harvinainen korkki kerrotaan.
func _korkki(laji: String) -> void:
	_korkki_key(Korkit.roll(laji, _korkki_rng, _juhannus()))
	# Voittokorkki: korkin alla "VOITIT PULLON", kauppa vaihtaa uuteen kaljaan (lisätään suoraan reppuun).
	if laji == "kalja" and not "uusi_yritys" in tilat.firsts and _korkki_rng.randf() < 0.1:
		tilat.first("uusi_yritys", 0.0)
		_queue_message("Korkin alla lukee \"UUSI YRITYS\". Kampanjakorkkeja! Joskus siinä lukee \"VOITIT PULLON\".", 3.5)
	elif laji == "kalja" and _korkki_rng.randf() < Korkit.VOITTO_P:
		beers += 1
		tilat.first("voittokorkki", 0.1)
		Sfx.play("win_small", -8.0)
		_queue_message("Korkin alla lukee \"VOITIT PULLON\"! Kassalla vaihdettiin uuteen. Kalja +1.", 3.5)


## Korkki kansioon (juominen, pullonkeräys, kirppiksen korkkilaatikko). Palauttaa true, jos se oli uusi.
func _korkki_key(key: String) -> bool:
	var uusi: bool = korkit.add(key)
	if korkit.new_full(key.split(":")[0]):
		tilat.add("moraali", 0.2)
		maine = clampf(maine + 2.0, 0.0, 100.0)
		Sfx.play("win_small", -6.0)
		_queue_message("Korkkikansion aukeama täynnä: %s! Kiitostarra kulmaan. Maine +2." % Korkit.BRANDS[key.split(":")[0]].nimi, 4.0)
		return uusi
	if tilat.first("korkki", 0.1):
		_queue_message("Korkki jäi käteen. \"Tää korkki on harvinainen... vai onko?\" Korkkikansio alkaa tästä.", 4.0)
	elif uusi and not key.ends_with(":tavallinen"):
		Sfx.play("pickup", -8.0, 1.4)
		_queue_message("Korkkikansioon harvinainen: %s! (%d / %d)" % [Korkit.nimi(key), korkit.distinct(), Korkit.total_slots()], 3.5)
	return uusi


## Monta korkkia kerralla (pullonkeräys, laatikko): palauttaa lyhyen kuvauksen ilmoitukseen.
func _korkit_kasa(n: int) -> String:
	var uudet: Array = []
	for i in n:
		var key := Korkit.roll("kalja" if _korkki_rng.randf() < 0.5 else "limu", _korkki_rng, _juhannus())
		if _korkki_key(key):
			uudet.append(Korkit.nimi(key))
	return "%d korkkia%s" % [n, (", uusi: " + ", ".join(uudet)) if not uudet.is_empty() else ""]


var _korkki_rng := RandomNumberGenerator.new()
const KORKKI_VIRHE_HINTA := 15.0  # Korkki-Raimo ostaa tupla-virhepainoksen


## Korkkiläpsy (#290, korkki_game.gd): Vaalan lavan pihan teinit illalla 18–23 kerran päivässä. Kumpikin panee 3 tuplaa
## (pelaajalta vain tuplat, teiniltä muiden pitäjien korkkeja), voitetut korkit kansioon.
const KorkkiGame := preload("res://scripts/korkki_game.gd")
var _lapsy_day := -1
var _lapsy_game: Node3D


func _start_korkkilapsy() -> void:
	if mopo_trip == null or mopo_trip.vaala == null or _lapsy_game != null or korkit.tuplat() < 3:
		return
	var vl: Node3D = mopo_trip.vaala
	var out := Vector3(0, 0, 1)
	for d in vl.doors:
		if d.id == "pihanuoret":
			out = d.out
	var mine: Array = korkit.take_tuplat_keys(3)
	_lapsy_day = day
	var g := KorkkiGame.new()
	g.drunk = tilat.value("humala")
	for k in mine:
		g.stack.append({"key": k, "up": false})
		g.stack.append({"key": Korkit.roll("kalja" if randf() < 0.5 else "limu", _korkki_rng, _juhannus()), "up": false})
	# Pelipaikka teinien vierestä pihalle päin, asfaltin korkeudella; kävelijä piiloon (oma kyykkyhahmo pelissä).
	var spot: Vector3 = vl.yard_teens_pos + out * 3.0
	spot.y = vl.h(spot.x, spot.z)
	g.face = out
	g.position = spot
	mopo_trip.stop()
	if is_instance_valid(mopo_trip.on_foot):
		mopo_trip.on_foot.visible = false
	_hud.visible = false
	CamCtl.free_mouse = true
	tilat.first("korkkilapsy", 0.3)
	g.finished.connect(_on_korkkilapsy_finished)
	_lapsy_game = g
	vl.add_child(g)


func _on_korkkilapsy_finished(won: Array, quit: bool) -> void:
	_lapsy_game = null
	CamCtl.free_mouse = false
	_hud.visible = true
	if mopo_trip != null and is_instance_valid(mopo_trip.on_foot):
		mopo_trip.on_foot.visible = true
	if mopo_trip != null:
		_mopo_resume()
	var uudet: Array = []
	for k in won:
		if _korkki_key(k):
			uudet.append(Korkit.nimi(k))
	_advance_clock(20.0)
	if won.size() > 3:
		tilat.first("korkkilapsy_voitto", 0.3)
		tilat.add("moraali", 0.1)
	_save_game()
	_show_message(("Lopetit kesken. " if quit else "") + "Korkkiläpsystä %d korkkia (panos 3)%s." % [won.size(),
		(", uusi: " + ", ".join(uudet)) if not uudet.is_empty() else ""], 4.0)


## Päivi ja korkkikansio (#290): kerran päivässä kotiin tullessa, jos kansiossa on kaljakorkkeja yli viisi. Mitä
## enemmän kaljakorkkeja limukorkkeihin nähden, sitä enemmän moraali kärsii.
func _paivi_korkit() -> void:
	if korkit == null or korkit.piilossa:
		return
	var kalja := 0
	var limu := 0
	for k in korkit.owned:
		var b: String = k.split(":")[0]
		if Korkit.BRANDS.has(b):
			if Korkit.BRANDS[b].laji == "kalja":
				kalja += int(korkit.owned[k])
			else:
				limu += int(korkit.owned[k])
	if kalja < 6 or not _once_today("paivi_korkit"):
		return
	tilat.add("moraali", -0.03 * clampf(float(kalja) / maxf(1.0, limu + 1.0), 1.0, 4.0))
	_queue_message("Päivi selaa korkkikansiota: \"%d kaljankorkkia. Montako kaljaa tässä kansiossa on, häh? Ja limua %d.\"" % [kalja, limu], 5.0)


const KORKKI_LAATIKKO := 0.10  # kirppiksen korkkilaatikko, €/korkki
func _eat(amount: float) -> void:
	tilat.add("nalka", amount)
	tilat.add("stamina", amount * 0.5)


## Tehtävä onnistui / sivutehtävässä autettiin jotakuta.
func _task_done(side_quest := false) -> void:
	tilat.add("moraali", 0.25)
	tilat.add("stressi", 0.2)
	if side_quest:
		tilat.add("keskittyminen", 0.3)


func _task_failed() -> void:
	tilat.add("moraali", -0.3)
	tilat.add("stressi", -0.3)


## Päivän perusarvot vaaroille (tilojen vaikutukset lisätään näihin, _stat_effects). Edellinen päivä ei vaikuta,
## paitsi Sinikan juorut (Päivi vauhdissa) ja krapula (_end_day_stats).
## consume: aamu (uusi päivä) ottaa käyttöön illan juorun (_paivi_mad = huomiseksi). Pelin latauksessa (_ready) ei
## kuluteta: vauhti tulee tämän päivän kirjauksesta (_paivi_mad_day), ja huomisen juoru odottaa aamua.
func _apply_day_base(_consume := true) -> void:
	_paivi_mad = false
	_anger_base = 5.0
	if is_instance_valid(mummot):
		mummot.anger_speed = _anger_base



## Päivän päätös: tilat nollautuvat eikä eilinen vaikuta tähän päivään, paitsi humala: illalla yli
## DayStats.HANGOVER_LIMIT -> krapula-aamu (vireys ja keskittyminen alkavat -0,3). Palauttaa aamun viestin rivin.
func _end_day_stats(at_mokki := false) -> String:
	var note := ""
	var who := "santtu" if at_mokki else "paivi"
	var hangover: bool = tilat.value("humala") > DayStats.HANGOVER_LIMIT
	tilat.reset()
	if hangover:
		tilat.add("vireys", -0.3)
		tilat.add("keskittyminen", -0.3)
		note = "\n" + HANGOVER_NOTE[who]
	if at_mokki:
		tilat.ensure("humala")  # mökillä humalatila on aina yksi päivän kolmesta tilasta
	_today.clear()
	for k in tilat.chosen:
		note += "\n" + STAT_TIPS[who][k].pick_random()
	return note


## Aamun lapun muistutukset päivän kolmesta tilasta: kotona Päivi, mökillä Santtu kirjoittaa lappuun omin sanoin
## (ei tilojen nimiä), ja rivi vihjaa, mitä tilalle kannattaa tehdä.
const STAT_TIPS := {
	"paivi": {
		"stressi": ["Ota tänään vähän rauhallisemmin, kulta.", "Älä hermostu heti kaikesta."],
		"nalka": ["Syö jotain, oot muuten taas ihan kiukkunen.", "Älä lähe tyhjällä mahalla."],
		"vasymys": ["Lepää välillä, näytit eilen ihan kuolleelta.", "Älä juokse koko päivää, istu välillä."],
		"kipu": ["Älä hae turpaan tänään.", "Varo niitä koiria."],
		"stamina": ["Säästä vähän voimia, illalla on vielä hommia.", "Syö ja lepää, niin jaksat."],
		"vireys": ["Käy vaikka metsässä haukkaamassa happea.", "Selvin päin tänään, kiitos."],
		"moraali": ["Tee jotain kivaa, oot ollu ihan maassa.", "Hymyile välillä, ei se tapa."],
		"keskittyminen": ["Keskity nyt ja muista mitä pyysin!", "Älä haahuile."],
		"kokemus": ["Tee tänään jotain uutta, äläkä vaan makaa.", "Älä seiso tumput suorina."],
		"humala": ["Ei kaljaa ennen iltaa!", "Kohtuudella sen kaljan kanssa."],
	},
	"santtu": {
		"stressi": ["Täällä ei oo kiire mihinkään.", "Rauhotu, ollaan mökillä."],
		"nalka": ["Ruokaa riittää, syö kunnolla.", "Laita savustimeen jotain, nälkä tulee."],
		"vasymys": ["Ota välillä rennosti laiturilla.", "Älä riehu koko päivää."],
		"kipu": ["Varo itteäs, lähin lääkäri on kaukana.", "Ei mitään tyhmiä tänään."],
		"stamina": ["Tänään tarvitaan voimia, syö hyvin.", "Säästele vähän, hommia riittää."],
		"vireys": ["Käy metsässä, raitis ilma tekee hyvää.", "Kirkas pää on tänään plussaa."],
		"moraali": ["Tehään tästä hyvä päivä.", "Kala laiturilta piristää aina."],
		"keskittyminen": ["Pää kasassa, niin hommat sujuu.", "Älä haahuile."],
		"kokemus": ["Kokeile jotain, mitä et oo ennen tehny.", "Mökillä riittää uutta tekemistä."],
		"humala": ["Saunakaljat illalla, ei aamusta.", "Kohtuudella, ettei mene överiks."],
	},
}
## Krapula-aamun rivi (vireys ja keskittyminen -0,3): kotona Päivi, mökillä Santtu.
const HANGOVER_NOTE := {
	"paivi": "Haisit yöllä ihan viinalta. Toivottavasti päätä särkee.",
	"santtu": "Eilinen ilta venyi. Juo vettä, kyllä se krapula siitä hellittää.",
}


## Kodin pisteet, joihin kassissa on vietävää: piste -> vihje "[E] Laita jääkaappiin: maito, voi".
func _put_away_hints() -> Dictionary:
	var out := {}
	if _list_done:
		return out
	for id in PUT_AWAY:
		var here: Array = PUT_AWAY[id].filter(func(p: String) -> bool: return paivi_bag.has(p))
		if not here.is_empty():
			out[id] = "[E] Laita %s: %s" % [PUT_AWAY_NAME[id], ", ".join(here.map(func(p: String) -> String:
				return "%s %s" % [paivi_bag[p], p]))]
	return out


## Päivän päättyessä paikoilleen viemättömät ostokset pilaantuvat tai katoavat päättymistavan mukaan (_day_end), eikä
## Päivi hyväksy niitä: lista tarkistetaan vain paikoilleen viedyistä.
const SPOIL := {"maito": "hapantui", "voi": "suli mössöksi", "jogurtti": "pullistui ja poksahti", "kahvi": "repesi",
	"tiskiaine": "valui kaiken päälle", "tamponi": "kastui", "vessapaperi": "kastui ja litistyi",
	"hammastahna": "puristui tyhjäksi", "ristikkolehti": "rypistyi", "kynttilä": "katkesi"}
const DAY_END_BAG := {
	"koti": "Päivin kassi jäi yöksi eteisen lattialle.",
	"ulko": "Päivin kassi oli koko yön ulkona kosteassa.",
	"auto": "Päivin ostokset levisivät asfaltille auton alle.",
	"poliisi": "Poliisi takavarikoi kassin, ja Päivin ostokset jäi putkaan.",
	"paivi": "Päivi heitti kassin auton takapenkille, ja kaikki meni rutussa.",
	"raahe": "Päivin kassi unohtui Raahen taksiin."}
var _day_end := ""  # miten päivä päättyi (DAY_END_BAG-avain), asetetaan ennen _new_dayta


func _end_day_shopping(how: String) -> Array[String]:
	var out: Array[String] = []
	var lost: Array = paivi_bag.keys()
	if not lost.is_empty():
		var what: Array = lost.map(func(p: String) -> String: return "%s %s" % [paivi_bag[p], p])
		if how in ["koti", "ulko"]:
			what = lost.map(func(p: String) -> String: return "%s %s" % [p, SPOIL.get(p, "pilaantui")])
		out.append("%s %s." % [DAY_END_BAG.get(how, DAY_END_BAG.ulko),
			("Pilalla: " if how in ["koti", "ulko"] else "Menetit: ") + ", ".join(what)])
	paivi_bag = paivi_placed.duplicate()
	paivi_placed = {}
	out.append_array(_check_list(lost, "pilalla" if how in ["koti", "ulko"] else "hukassa"))
	return out


## Uusi kauppalista: neljä eri tuotetta, kullekin väri.
func _roll_list() -> void:
	var prods: Array = ShopInterior.PRODUCTS.keys()
	prods.shuffle()
	shopping_list.clear()
	for i in LIST_SIZE:
		shopping_list.append([prods[i], ShopInterior.COLORS.keys().pick_random()])
	paivi_bag = {}
	paivi_placed = {}
	_list_done = false


## Tarina: kun Pekalla on asiaa (kutsu kuutosen piilottamisen jälkeen tai tehtävät tehty), Päivi mainitsee sen lapussa.
const NOTE_PEKKA := {
	"pekka_kutsuu": ["Pekka huuteli aidan takaa sua. Käy kattomassa mitä se haluaa, mutta EI mitään kaljareissuja!",
		"Pekka kyseli sua. Sillä on kuulemma jotain asiaa. Mää en halua tietää.",
		"Ps. Pekka kävi ovella kysymässä sua. Haisi kyyhkyltä."],
	"pekka_avaimet": ["Pekka kyseli taas sua, ihan innoissaan. Mitä te oikein suunnittelette?",
		"Ps. Pekka huuteli aamulla aidan takaa jotain Paapelista. Mikä se on?"]}


## Päivin heippalappu päivän alkuun: otsikko, tehtävä ja kauppalista värikynillä (kukin tuote oman värisellä
## kynällä: lappu näkyy hetken, ja HUD:n kauppalistassa on vain tuotteet, joten värit pitää muistaa)
## sekä päivän muut muistutukset (extra: rivit \n-erotettuina).
func _day_note(head: String, extra: String, with_list := true) -> void:
	var lines: Array = [head]
	if with_list and not shopping_list.is_empty():
		lines.append("Käy K-Marketissa ja tuo:")
		for it in shopping_list:
			# Keltainen kynä keltaisella post-it-lapulla: vähän tummempi, jotta erottuu.
			var ink: Color = ShopInterior.COLORS[it[1]] if it[1] != "keltainen" else Color(0.95, 0.68, 0.0)
			lines.append(["  • %s" % it[0], ink])
	var more := extra.strip_edges()
	if more != "":
		lines.append("")
		lines.append_array(more.split("\n"))
	_note.show_note(lines, "– Päivi ♥", 12.0 if more == "" else 16.0)



## Ostosten tarkistus: palauttaa Päivin repliikit. Kaikki oikein -> kaljarauha.
## spoiled: paikoilleen viemättä pilaantuneet tai kadonneet (_end_day_shopping): Päivi ei hyväksy niitä.
func _check_list(spoiled: Array = [], spoil_word := "pilalla") -> Array[String]:
	_list_done = true
	var lines: Array[String] = []
	var big := false
	var wanted := {}
	for it in shopping_list:
		wanted[it[0]] = it[1]
		if not paivi_bag.has(it[0]) and it[0] in spoiled:
			lines.append("%s %s – ei kelpaa!" % [it[0].capitalize(), spoil_word])
			big = true
		elif not paivi_bag.has(it[0]):
			lines.append("%s puuttuu kokonaan!" % it[0].capitalize())
			big = true
		elif paivi_bag[it[0]] != it[1]:
			lines.append("Mä sanoin %s %s, ei %s!" % [it[1].to_upper(), it[0], paivi_bag[it[0]]])
	for prod in paivi_bag:
		if not wanted.has(prod):
			lines.append("Ei ollu listalla: %s %s! Mitä mää tuolla teen?" % [paivi_bag[prod], prod])
			big = true
	paivi_bag = {}
	if lines.is_empty():
		_paivi_credit_add("kauppalista")
		_task_done(true)
		tilat.first("kauppalista", 0.4)
	else:
		tilat.add("stressi", -0.2)
		tilat.add("moraali", -0.1)
	if lines.is_empty():
		_kaljarauha = true
		Sfx.play("win_small")
		return ["Päivi: \"Kaikki oikein! No niin, kyllä sää osaat.\"\nKaljarauha: Päivi ei etsi jemmoja huomenna."]
	if shopping_list.any(func(it: Array) -> bool: return it[0] in spoiled):
		lines.append("Ostokset viedään HETI paikoilleen, eikä jätetä kassiin!")
	if big:
		lines.push_front("Eihän tässä oo mitään järkeä!")
	var out: Array[String] = []
	for l in lines:
		out.append("Päivi: \"%s\"" % l)
	return out


## Vieras koira puri: kaatuu, ja jalka ontuu, kunnes haava hoidetaan.
func _on_bitten(direction: Vector3) -> void:
	if state != "ulkona":
		return
	_stop_picking()
	player.stun(direction)
	Sfx.play("groan", 0.0)
	if bitten:
		_show_message("AI! Sama koira puri uudestaan!", 2.5)
		return
	bitten = true
	walker_out.hurt = true
	tilat.add("kipu", -0.3)
	tilat.add("stressi", -0.1)
	_show_message("AI PERKELE! Vieras koira puri pohkeeseen!\nHaava pitää hoitaa: Pekka osaa, tai Päivi kotona.", 4.0)


## Onko piste metsässä (Saloisissa alustan mukaan, mökillä kaikki mikä ei ole pihaa, tietä, peltoa tai vettä).
func _in_forest(p: Vector3) -> bool:
	if _at_mokki_pos(p):
		if mokki == null:
			return false
		var l: Vector3 = mokki.to_local(p)
		var q := Vector2(l.x, l.z)
		return mokki._mask(q) == 0 and not Mokki.in_water(q.x, q.y) and not Mokki.in_field(q) and not mokki._is_yard(q)
	return false


## Metsän peto: aika kertyy jalan metsässä; kohtaamisen aikana suden edessä E huutaa. Palauttaa true, kun
## E käytettiin huutoon (muut E-toiminnot odottavat).
func _beast_tick() -> bool:
	if _beast != null and is_instance_valid(_beast):
		if _beast.phase == "standoff" and player == walker_out:
			if _beast.kind == "susi":
				_hint.text = "[E] Huuda sudelle ja näytä isolta"
				if Input.is_action_just_pressed("interact"):
					if not _beast.shout():
						_show_message("Susi ei välitä huudosta selän takaa. Käänny sitä kohti!", 2.0)
					return true
			else:
				_hint.text = "Karhu tuijottaa... Älä juokse."
		return false
	_beast = null
	if player != walker_out or player.is_stunned() or _in_vaala:
		return false
	var where := "mokki" if _at_mokki() else "koti"
	if _beasts_today >= BEAST_MAX[where] or not _in_forest(player.global_position):
		return false
	_beast_forest_t += get_process_delta_time() * (1.7 if where == "mokki" else 1.0)
	if _beast_forest_t >= _beast_next:
		_beast_forest_t = 0.0
		_beast_next = randf_range(BEAST_FOREST_S[0], BEAST_FOREST_S[1])
		_spawn_beast("karhu" if randf() < 0.5 else "susi")
	return false


## Peto ilmestyy n. 30 m päähän puiden sekaan, mieluiten pelaajan taakse tai sivulle.
func _spawn_beast(kind: String) -> bool:
	var p := player.global_position
	var back := player.global_transform.basis.z
	back.y = 0.0
	for a in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8, PI]:
		var q := p + back.normalized().rotated(Vector3.UP, a) * 30.0
		if not _in_forest(q):
			continue
		var b := Beast.new()
		b.kind = kind
		b.target = walker_out
		add_child(b)
		b.place(q)
		b.warned.connect(func() -> void:
			if kind == "karhu":
				_show_message("KARHU! Iso kontio murisee puiden välissä.\nÄlä juokse – seiso paikallasi tai peräänny hitaasti.", 4.5)
			else:
				_show_message("SUSI! Harmaa susi tuijottaa puiden välistä.\nÄlä käännä selkääsi: katso sitä kohti ja huuda [%s]." %
					Settings.action_key("interact"), 4.5)
			Sfx.play("alert", -6.0, 0.7)
			tilat.add("stressi", -0.1))
		b.gave_up.connect(func(scared: bool) -> void:
			if state != "ulkona":
				return
			if kind == "karhu":
				_show_message("Karhu tuhahti ja lönkytteli metsään. Huh, sydän hakkaa.", 3.0)
				tilat.first("karhu_selvisi", 0.4)
				tilat.add("moraali", 0.1)
			elif scared:
				_show_message("Susi säikähti huutoa ja katosi metsään!", 3.0)
				tilat.first("susi_karkotettu", 0.4)
				tilat.add("moraali", 0.1)
			else:
				_show_message("Susi menetti kiinnostuksensa ja hölkkäsi pois.", 2.5))
		b.attacked.connect(func(dir: Vector3) -> void: _on_beast_attack(kind, dir))
		_beast = b
		_beasts_today += 1
		return true
	return false


## Pedon hyökkäys: kaatuminen, haava (karhulla isompi) ja eväät: karhu vie kaiken syötävän, susi lihat.
func _on_beast_attack(kind: String, dir: Vector3) -> void:
	if state != "ulkona" or player != walker_out:
		return
	_stop_picking()
	player.stun(dir)
	Sfx.play("groan", 2.0)
	var big := kind == "karhu"
	var lost := PackedStringArray()
	for k in food.keys():
		if big or k in BEAST_MEAT:
			lost.append(FOODS[k].name.to_lower())
			food.erase(k)
	if has_sausage:
		has_sausage = false
		lost.append("makkarat")
	if big:
		for k in bucket.keys():
			lost.append("%s (%d l)" % ["puolukat" if k == "puolukka" else "mustikat", bucket[k]])
		bucket.clear()
	tilat.add("kipu", -0.5 if big else -0.3)
	tilat.add("stressi", -0.25 if big else -0.15)
	bitten = true
	walker_out.hurt = true
	if big:
		wound_big = true
		walker_out.hurt_speed = BEAR_HURT_SPEED
	var msg := "KARHU RAATELI! Kynnet repivät kylkeen, ja kontio jäi penkomaan reppua." if big else \
		"SUSI PURI! Hampaat upposivat reiteen, ja susi nappasi eväät mennessään."
	if not lost.is_empty():
		msg += "\nMeni: %s." % ", ".join(lost)
	msg += "\nIso haava, kipu pahenee: hoidata pian (Pekka, Päivi tai mökillä Santtu)." if big else \
		"\nHaava pitää hoitaa: Pekka, Päivi tai mökillä Santtu."
	_show_message(msg, 5.0)


## Haavan hoito kotona: Päivi puhdistaa ja laittaa laastarin, mutta motkottaa (kotiovella, kun ei olla tulossa
## kaupasta; kotiinpaluu kuutosen kanssa aloittaa uuden päivän, joka hoitaa haavan joka tapauksessa).
func _wound_logic() -> void:
	if not bitten or _hint.text != "" or state != "ulkona" or _kuutonen_day == day or player != walker_out or player.is_stunned():
		return
	var p := player.global_position
	if Vector2(p.x - home_door.x, p.z - home_door.z).length() > HOME_DOOR_ZONE:
		return
	_hint.text = "[E] Mene sisälle, Päivi hoitaa haavan"
	if Input.is_action_just_pressed("interact"):
		_heal()
		Sfx.play("door", -3.0)
		_show_message("Päivi: \"%s\"\nPäivi puhdisti haavan ja laittoi laastarin." % WOUND_PAIVI.pick_random(), 4.0)


func _heal() -> void:
	tilat.add("kipu", 0.5)  # ensiapu
	bitten = false
	wound_big = false
	walker_out.hurt = false
	walker_out.hurt_speed = walker_out.HURT_SPEED


## Korpi-Kalle mökin metsässä: pullo pontikkaa PONTIKKA_PRICE eurolla, PONTIKKA_DAY päivässä. Oston jälkeen
## nimismies voi tulla (RAID_BUY): juokse karkuun.
func _kalle_logic() -> void:
	if _hint.text != "" or kalle == null or player != walker_out or kalle.hiding:
		return
	if walker_out.global_position.distance_to(kalle.global_position) > 3.6:
		return
	_talk_hint("kalle", kalle)


## Kauppa-auto mökin pihatien päässä: lähtee liikkeelle KAUPPA_AUTO_DELAY s mökille tulon jälkeen (kerran päivässä),
## odottaa luukulla asiakasta ja ajaa pois, kun odotus on kulunut eikä kukaan asioi.
func _kauppa_auto_logic() -> void:
	if kauppa_auto == null:
		return
	var ka: Node3D = kauppa_auto
	match ka.state:
		"away":
			if _kauppa_auto_day == day or state == "cutscene" or cutscene.busy:
				return
			_kauppa_auto_t += get_process_delta_time()
			if _kauppa_auto_t >= KAUPPA_AUTO_DELAY:
				_kauppa_auto_day = day
				_kauppa_auto_t = 0.0
				ka.come()
		"parked":
			var near := player == walker_out and walker_out.global_position.distance_to(mokki.to_global(ka.hatch_pos())) < 2.4
			if _talk_who != "kauppa_auto" and not near:
				ka.wait_t -= get_process_delta_time()
				if ka.wait_t <= 0.0:
					ka.say("No, eipä tänään kauppa käy. Ensi kertaan!")
					ka.leave()
					return
			if near and _hint.text == "" and not player.is_stunned():
				_talk_hint("kauppa_auto", ka.seller)


func _on_kauppa_auto_arrived() -> void:
	if _at_mokki():
		_show_message("Tööt tööt! Kauppa-auto seisoo pihatien päässä Kaisuantiellä. Se ei jää odottelemaan kauaa.", 4.0)


## Kauppa-auton ostos: tavara reppuun, Iltalehdestä päivän lama-lööppi.
func _kauppa_auto_buy(k: String) -> void:
	var m: Array = KauppaAuto.MENU[k]
	if money < m[1]:
		_talk_box.reply("Velaksi en anna, ei lamassa.", _talk_options(), "Rahaa %s €." % _eur(money))
		return
	money -= m[1]
	Sfx.play("coin", -4.0)
	tilat.first("kauppa_auto", 0.3)
	var note := "%s, −%s €." % [m[0], _eur(m[1])]
	match k:
		"kalja":
			beers += 6
			player.set_carrying(true)
			note += " Kaljoja mukana %d." % beers
			_koppa_first()
		"makkara":
			has_sausage = true
		"tikut":
			has_matches = true
		"pulla", "piirakka":
			food[k] = food.get(k, 0) + 1
			note += " Syö T:llä."
		"sokeri":
			has_sugar = true
		"turbohiiva":
			has_turbo = true
		"madot":
			madot += 10
			note += " Matoja %d." % madot
		"lehti":
			tilat.add("moraali", -0.03)
			note = "Iltalehden lööppi: \"%s\"" % KauppaAuto.HEADLINES.pick_random()
	_save_game()


## Nimismies tulee metsätieltä Kallen pannulle: juokse karkuun (nimismies.gd).
func _nimismies_raid() -> void:
	if _nimismies != null and is_instance_valid(_nimismies):
		return
	kalle.say("NIMISMIES! Juokse!", 2.5)
	kalle.set_hiding.call_deferred(true)
	var to_cottage: Vector3 = (mokki.gpos(Vector3(Mokki.COTTAGE_LOCAL.x, 0, Mokki.COTTAGE_LOCAL.y)) - kalle.global_position)
	to_cottage.y = 0.0
	var n := Nimismies.new()
	n.target = walker_out
	add_child(n)
	n.global_position = kalle.global_position + to_cottage.normalized().rotated(Vector3.UP, 0.8) * 22.0 + Vector3(0, 1.0, 0)
	_nimismies = n
	_minimap.nimismies = n
	Sfx.play("alert", -2.0, 0.8)
	_show_message("NIMISMIES! Pakoon metsän läpi – kiinni jäädessä sakko ja pullot menee!", 3.5)
	n.caught.connect(func() -> void:
		_pontikka_busted("Nimismies sai kiinni pannulta."))
	n.gave_up.connect(func() -> void:
		tilat.add("moraali", 0.05)
		_show_message("Pääsit karkuun! Nimismies luovutti ja jäi puuskuttamaan.", 3.0))
	get_tree().create_timer(30.0).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.queue_free())


## Vaalan kaupan varkaus: nimismies tulee jalan perään (nimismies.gd); kiinni = sakko ja kaljat takavarikkoon.
func _nimismies_shop_raid() -> void:
	if _nimismies != null and is_instance_valid(_nimismies):
		return
	var n := Nimismies.new()
	n.target = player
	add_child(n)
	var back := -player.global_transform.basis.z
	n.global_position = player.global_position - Vector3(back.x, 0, back.z).normalized() * 25.0 + Vector3(0, 1.0, 0)
	_nimismies = n
	_minimap.nimismies = n
	Sfx.play("alert", 0.0, 0.8)
	_show_message("Kauppias soitti nimismiehen! KARKUUN!", 3.5)
	n.caught.connect(func() -> void:
		var fine := minf(SAKKO, money)
		money -= fine
		beers = 0
		player.set_carrying(false)
		tilat.add("stressi", -0.2)
		maine = clampf(maine - 8.0, 0.0, 100.0)
		Sfx.play("lose", -4.0)
		_show_message("Nimismies pidätti myymälävarkaan. Sakko %s € ja kaljat takavarikkoon." % _eur(fine), 4.0))
	n.gave_up.connect(func() -> void:
		tilat.first("nimismiespako", 0.4)
		_show_message("Pääsit nimismieheltä karkuun!", 3.0))
	get_tree().create_timer(30.0).timeout.connect(func() -> void:
		if is_instance_valid(n):
			n.queue_free())


## Kiinni pontikan kanssa: sakko ja kaikki pullot takavarikkoon.
func _pontikka_busted(why: String) -> void:
	var fine := minf(SAKKO, money)
	money -= fine
	var lost := pontikka
	pontikka = 0
	tilat.add("stressi", -0.2)
	tilat.add("moraali", -0.1)
	maine = clampf(maine - 5.0, 0.0, 100.0)
	Sfx.play("lose", -4.0)
	var fine_txt := "Sakko %s €" % _eur(fine) if fine > 0.01 else "Rahaa ei ollut edes sakkoon"
	_show_message("%s %s, ja %d pulloa pontikkaa takavarikkoon." % [why, fine_txt, lost], 4.0)


## Pontikan myynti Siitarin tai Oulujärven lavan pihalla jalan (Q). Nimismies voi nähdä kaupat (RAID_SELL).
func _pontikka_sell_logic() -> void:
	if pontikka <= 0 or mopo_trip.on_foot == null or not mopo_trip.active:
		return
	var vl: Node3D = mopo_trip.vaala
	var p: Vector3 = walker_out.global_position
	var near := ""
	for d in [["Siitarin", vl.siitari_door], ["lavan", vl.lava_door]]:
		if d[1] != Vector3.ZERO and p.distance_to(vl.to_global(d[1])) < 8.0:
			near = d[0]
	if near == "":
		return
	_hint.text = (_hint.text + "   " if _hint.text != "" else "") + "[Q] Myy pontikkapullo %s pihalla (%s €)" % [near, _eur(PONTIKKA_SELL)]
	if not Input.is_action_just_pressed("bell"):
		return
	if randf() < RAID_SELL:
		_pontikka_busted("Nimismies seisoi %s nurkalla ja näki kaupat!" % near)
		return
	pontikka -= 1
	money += PONTIKKA_SELL
	Sfx.play("coin", -4.0)
	tilat.first("pontikka_myynti", 0.3)
	_show_message(["\"Korpi-Kallen tavaraa? Annappa tänne.\" +%s €", "Pullo vaihtoi omistajaa %s pihalla. +%s €" % [near, "%s"],
		"\"Älä kerro kenellekään.\" +%s €"].pick_random() % _eur(PONTIKKA_SELL), 2.5)


## Taksireissu: menomatka, kädenvääntö Raahen baarissa, paluu kotipihaan Päivin eteen ja uusi päivä kotoa.
## Pyörä jää kaupan pihaan.
func _on_taxi_choice(id: String) -> void:
	if id == "raahe":
		_taxi_trip()
	elif id.begins_with("retki_"):
		_taxi_retki(id.trim_prefix("retki_"))


# --- Juna Saloisten ja Vaalan asemien välillä -------------------------------------------------------------------

const TRAIN_FARE := 10.0  # suuntaansa
const TRAIN_ROUND := 16.0  # ravintolavaunussa oma tuoppi ja kolme Koskenkorvaa naisille (jos rahat riittävät)
const STATION_R := 3.0
## Aikataulu: juna tulee kumpaankin asemaan satunnaisesti n. tunnin välein (TRAIN_GAP pelin minuutteina) ja seisoo
## laiturilla train.gd STOP_DWELL s; kyytiin pääsee vain silloin. Asemalla E ilman junaa = odota: kello hyppää
## siihen, että seuraava juna on tulossa laiturille. Kello lasketaan omana juoksevana laskurinaan (_train_clock),
## koska clock_min kiertää vuorokauden ympäri ja hyppää matkoilla.
const TRAIN_GAP := Vector2(40.0, 80.0)
const Train := preload("res://scripts/train.gd")
var _tclock := 0.0
var _tclock_last := -1.0


## Kuulokkeet päähän / pois (H) ja seuraava biisi (N): kävellen, pyörällä, mopolla ja sisätiloissa, ei minipeleissä
## tai valikoissa. HUD-rivi näyttää soivan biisin.
## Kellon kiihdytys päälle tai pois. Vain ulkona ja sisätiloissa; välikuvat ja minipelit sammuttavat sen.
func _clock_fast_keys() -> void:
	if _clock_fast and (cutscene.busy or state in ["cutscene", "minigame", "fight"]):
		_clock_fast = false
	elif Input.is_action_just_pressed("time_fast") and _hud.visible and not cutscene.busy \
			and not state in ["cutscene", "minigame", "fight"] and not _talk_box.is_open() and not _item_menu.is_open() \
			and not _paper.visible and not _inventory.visible:
		_clock_fast = not _clock_fast
		_show_message("Kello kulkee nopeasti (x%d)." % int(CLOCK_FAST) if _clock_fast else "Kello kulkee taas normaalisti.", 1.6)
	_clock_hud.fast = _clock_fast


func _headphones_keys() -> void:
	_hp_label.text = headphones.hud_text(Settings.action_key("next_song"))
	_hp_label.visible = _hud.visible and _hp_label.text != ""
	if not headphones.found or cutscene.busy or _talk_box.is_open() or _item_menu.is_open() or _paper.visible \
			or _inventory.visible or not state in NIGHT_STATES:
		return
	if Input.is_action_just_pressed("headphones"):
		headphones.toggle()
		Sfx.play("cloth", -8.0)
		_show_message(("Valcot päähän. ♫ %s" % headphones.title) if headphones.on else "Kuulokkeet pois. Linnut huutaa taas.", 2.0)
	elif Input.is_action_just_pressed("next_song") and headphones.on:
		headphones.next()
		_show_message("♫ %s" % headphones.title, 1.8)


## Vaatekaappi (koti: tuulipuku tai farkut ja verkkopaita; Paapeli: työvaatteet tai tuulipuku): valikko asuista.
func _open_wardrobe(ids: Array, title: String) -> void:
	_interior_busy(true)
	_active_walker().controls_enabled = false
	_menu_mode = "asu"
	var items := []
	for id in ids:
		if id == "hattu":  # päähine erikseen: Stetson lippiksen tilalle tai takaisin
			items.append([id, "Lippis takaisin päähän" if Looks.hat == "stetson" else "Stetson päähän"])
			continue
		if id == "koppa":
			items.append([id, "Lippis takaisin päähän" if Looks.hat == "koppa" else "Karhu-koppa päähän"])
			continue
		items.append([id, Looks.OUTFITS[id].name + ("  (päällä)" if id == Looks.outfit else "")])
	_item_menu.open(items, title)


func _on_wardrobe(id: String) -> void:
	_menu_mode = "give"
	_interior_busy(false)
	_active_walker().controls_enabled = true
	if id == "hattu":
		_set_hat("" if Looks.hat == "stetson" else "stetson")
		Sfx.play("cloth", -2.0)
		_show_message("Stetson päähän. Saloisten kovin cowboy." if Looks.hat == "stetson" else "Lippis takaisin päähän.", 3.0)
		_save_game()
		return
	if id == "koppa":
		_set_hat("" if Looks.hat == "koppa" else "koppa")
		Sfx.play("cloth", -2.0)
		_show_message("Karhu-koppa päähän. Täyttä olutta, tosi vahva." if Looks.hat == "koppa" else "Lippis takaisin päähän.", 3.0)
		_save_game()
		return
	if id == Looks.outfit:
		return
	_set_outfit(id)
	Sfx.play("cloth", -2.0)
	_show_message({"tuulipuku": "Tuulipuku päälle ja Karhu-lippis päähän. Normipäivän univormu.",
		"farkut": "Repaleinen verkkopaita, henkselit ja työhousut. Tukka pystyssä, naama noessa. Kyntömiehen asu.",
		"tyovaatteet": "Työhousut, flanelli ja Karjala-lippis. Nyt kelpaa tehdä Paapelin hommia.",
		"hiihtohaalari": "Neonpinkki hiihtohaalari, kuukengät ja otsapanta. Kasari palasi, ja koko kylä näkee sen.",
		"nahkaliivi": "Pentin nahkaliivi paljaalle rinnalle, farkut ja bootsit. Penkit on lämpimät, sanoo liivi."}[id], 3.5)
	_save_game()


## Pelaajan asu (Looks.outfit): kaikki pelaajan mallit (pyörä, kävely, sisätilat, mopo) vaihtavat ulkonäön paikallaan.
func _set_outfit(id: String) -> void:
	if not Looks.OUTFITS.has(id):
		id = "tuulipuku"
	if id == Looks.outfit:
		return
	Looks.outfit = id
	var bodies := get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.has_meta("player_body"))  # ensin lista: restyle vapauttaa mallien solmuja
	for n in bodies:
		Looks.restyle_player(n)


## Ensimmäinen kaupasta ostettu kutonen: tyhjästä Karhu-kopasta tulee hattu, ja se pujotetaan heti päähän. Sen jälkeen
## koppa on kodin vaatekaapin päähineissä.
func _koppa_first() -> void:
	if has_koppa:
		return
	has_koppa = true
	_set_hat("koppa")
	Sfx.play("cloth", -2.0)
	tilat.first("karhu_koppa", 0.2)
	_queue_message("Kutosen pahvikoppa jäi käteen. Pää sivun aukosta sisään: Karhu-koppa päässä! (Kotona vaatekaapilla voi vaihtaa.)", 4.0)
	_save_game()


## Pelaajan päähine (Looks.hat): kaikki pelaajan mallit päivittyvät paikallaan kuten asun vaihdossa.
func _set_hat(h: String) -> void:
	if h == Looks.hat:
		return
	Looks.hat = h
	var bodies := get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.has_meta("player_body"))
	for n in bodies:
		Looks.restyle_player(n)


## Kumisaappaat kodin eteisestä tai mökin ovensuusta (#274): yksi pari, joka odottaa kummallakin matolla (molemmissa
## näkyy sama pari, kun se ei ole mukana). E avaa valikon: matolta jalkaan tai reppuun, jalasta matolle tai reppuun,
## repusta jalkaan tai matolle. Otettu pari katoaa molemmilta matoilta, ja sen voi palauttaa kummalle tahansa.
## Hiihtohaalarissa pidetään kuukengät. Jalassa: Looks.boots = "jalassa", repussa: Saappaat.bag = "repussa".
## Repusta ja T:llä: _bag_boots.
func _toggle_boots(_place: String) -> void:
	var haalari := Looks.outfit == "hiihtohaalari"
	var items := []
	if Looks.boots != "":
		items.append(["tahan", "Riisu ja jätä tähän"])
		items.append(["reppuun", "Riisu ja laita reppuun"])
	else:
		if not haalari:
			items.append(["jalkaan", "Vedä jalkaan" + (" repusta" if Saappaat.bag != "" else "")])
		if Saappaat.bag != "":
			items.append(["tahan", "Jätä tähän matolle"])
		else:
			items.append(["reppuun", "Laita reppuun"])
	var title := "Kumisaappaat" + (" (hiihtohaalarissa pidetään kuukengät)" if haalari and Looks.boots == "" else "")
	_interior_busy(true)
	_active_walker().controls_enabled = false
	_menu_mode = "saappaat"
	_item_menu.open(items, title)


func _on_boots_menu(id: String) -> void:
	_menu_mode = "give"
	_interior_busy(false)
	_active_walker().controls_enabled = true
	var worn := Looks.boots != ""
	match id:
		"jalkaan":
			Saappaat.bag = ""
			_set_boots("jalassa")
			_show_message("Kumisaappaat jalkaan. Nyt pärjää metsässä ja rapakoissa.", 3.0)
		"reppuun":
			_set_boots("")
			Saappaat.bag = "repussa"
			_show_message("Kumisaappaat reppuun." + (" Omat kengät takaisin jalkaan." if worn else "")
				+ " Repusta tai %s:llä ne saa jalkaan missä vaan." % Settings.action_key("eat"), 3.5)
		"tahan":
			_set_boots("")
			Saappaat.bag = ""
			_show_message("Kumisaappaat matolle." + (" Omat kengät takaisin jalkaan." if worn else ""), 3.0)
	Sfx.play("cloth", -2.0)
	_save_game()


## Repusta tai T:llä: repussa olevat saappaat jalkaan, tai jalassa olevat pois ja reppuun.
func _bag_boots() -> void:
	if Looks.boots != "":
		_set_boots("")
		Saappaat.bag = "repussa"
		_show_message("Kumisaappaat pois ja reppuun. Omat kengät jalkaan.", 3.0)
	elif Saappaat.bag != "":
		if Looks.outfit == "hiihtohaalari":
			_show_message("Hiihtohaalarissa pidetään kuukengät. Saappaat odottaa repussa.", 3.0)
			return
		Saappaat.bag = ""
		_set_boots("jalassa")
		_show_message("Kumisaappaat repusta jalkaan. Omat kengät reppuun.", 3.0)
	else:
		return
	Sfx.play("cloth", -2.0)
	_save_game()


## Pelaajan kumisaappaat (Looks.boots): kaikki pelaajan mallit päivittyvät paikallaan kuten hatun vaihdossa.
func _set_boots(b: String) -> void:
	if b == Looks.boots:
		return
	Looks.boots = b
	var bodies := get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.has_meta("player_body"))
	for n in bodies:
		Looks.restyle_player(n)


## Päivin kännykkä: P soimaan / taskuun, N seuraava (kun kuulokkeet eivät ole päässä), U voimakkuus. Kuulokkeet pois päästä, kun
## puhelin alkaa soida, ettei puhelin jää hiljaa tauolle.
func _phone_keys() -> void:
	phone.set_shown(_hud.visible)
	if not phone.found or cutscene.busy or _talk_box.is_open() or _item_menu.is_open() or _paper.visible \
			or _inventory.visible or not state in NIGHT_STATES:
		return
	if Input.is_action_just_pressed("phone"):
		phone.toggle()
		if phone.on and headphones.on:
			headphones.toggle()
		_show_message(("Päivin kännykkä soimaan. ♫ %s" % phone.title) if phone.on else "Kännykkä taskuun.", 2.0)
	elif Input.is_action_just_pressed("next_song") and phone.on and not headphones.on:
		phone.next()
		_show_message("♫ %s" % phone.title, 1.8)
	elif Input.is_action_just_pressed("phone_volume") and phone.on:
		phone.volume_up()
		_show_message("Kännykän ääni: %s" % Phone.VOL_NAMES[phone.volume], 1.5)


var _rasva_game: CanvasLayer


func _start_rasvanappi() -> void:
	_act_begin()
	if not _in_vaala:
		player.velocity = Vector3.ZERO
	var g := RasvanappiGame.new()
	g.drunk = _hand_shake()
	var mr: Node3D = mopo_trip.vaala.makasiini_root
	g.door = mr.get_node_or_null("Takaovi") if mr != null else null
	g.sun = _sun
	g.finished.connect(_rasvanappi_result)
	add_child(g)
	_rasva_game = g


func _rasvanappi_result(r: Dictionary) -> void:
	_rasva_game = null
	_act_end()
	if not r.got_in:
		_show_message("Luukku paukahtaa kiinni. Punainen lamppu palaa edelleen.", 3.0)
		return
	tilat.first("rasvanappi", 0.5)
	tilat.add("stressi", 0.1)
	tilat.add("moraali", 0.04 * r.hits - 0.03 * r.licks)
	if r.early:
		_show_message("Pukeuduit pimeässä. Toinen sukka jäi jonnekin makasiiniin.", 3.5)
	elif r.hits > 0:
		_show_message("Rasvanappi pelattu: arvasit oikein %d kertaa, nuolit sormia %d. Tästä ei puhuta K-Marketissa." % [r.hits, r.licks], 4.5)
	else:
		_show_message("Rasvanappi pelattu: nuolit sormia %d kertaa. Suussa maistuu margariini koko illan." % r.licks, 4.5)


# --- Kolmiomittaus (#255) --------------------------------------------------------------------------------------
# Sytkärin mätsi kertoo vain etäisyyden. Kaveri mittaa lähtöpaikalta, toinen tekstaa etämittauksen ja pelaaja mittaa
# lisää missä vain (E, kun muuta toimintoa ei ole). Ympyrät näkyvät paperikartalla (paper_map.gd kolmio_rings), ja
# leikkauksessa on naisen talo. Väärällä ovella avaa joku muu. Oma lahja ostetaan kaupan tiskiltä (kauppias), ilman
# sitä ovi ei aukea. Oikealla ovella erikoissääntöinen Rasvanappi ja aamu. Saloisissa Joni ja Esa kaupan pihassa,
# Vaalassa Tero ja Timo Sivikin vieressä aseman pihassa. Tila: kolmiomittaus.gd, Sytkäri: sytkari.gd, ovet ja aamu:
# kolmio_kohtaus.gd.

const Vehicles := preload("res://scripts/vehicles.gd")
## Mintun omakotitalo Saloisten keskustan laidalla ja väärät ovet viereisissä taloissa (map_osm.gd BUILDINGS).
const KOLMIO_MINTTU := Vector2(168.1, 810.8)
const KOLMIO_VAARAT := [Vector2(148.7, 822.7), Vector2(165.9, 783.1), Vector2(129.9, 811.5)]
## Joni ja Esa kaupan pihassa (karttapikseli), Esan etämittaus kirkon parkkipaikalta.
const KOLMIO_KAVERIT := Vector2(97, 572)
const KOLMIO_DOOR_R := 2.2
## Katjan rivitalo Vaalassa: pisin asuinrakennus tällä etäisyydellä asemalta (vaala.gd house_doors).
const KOLMIO_VAALA_MIN := 80.0
const KOLMIO_VAALA_MAX := 350.0

var _kolmio_joni: CharacterBody3D
var _kolmio_esa: CharacterBody3D
var _kolmio_vaala_npcs: Array = []  # Tero ja Timo (vaala.gd:n lapsia)
var _kolmio_doors := {}  # kohde -> [[ovi (x/z), indeksi (-1 = nainen, muuten väärä ovi)], ...]
var _kolmio_vaala_spots := {}  # Vaalan lähtöpiste (aseman piha) ja etämittauksen piste (Veturitalli), paikallinen x/z
var _kolmio_vaala_built: Node3D  # vaala.gd, johon kaverit ja ovet on lisätty
var _kolmio_civic: Node3D  # Timon Sivikki aseman pihassa (vaala.gd:n lapsi)
## Sivikki-ajo Timon mittauspisteeseen ja takaisin: path (vaalan paikalliset pisteet), d (ajettu matka), dir (1 meno,
## -1 paluu), v (vauhti), vtec (kytkeytyi tällä osuudella), cam (ajokamera). Tyhjä = ei ajossa.
var _kolmio_drive := {}
var _kolmio_ui: CanvasLayer  # Sytkäri tai kohtaus auki
var _kolmio_anchor: Node3D  # Rasvanapin halli tämän yläpuolelle


## Paperikartalle (paper_map.gd): käynnissä olevan mittauksen ympyrät (kylässä maailman x/z, Vaalassa vaala.gd x/z).
## Kylän kartta kysyy "saloinen": kesäheilan mittauksen aikana sen ympyrät (_kolmio_sal_site).
func kolmio_rings(site: String) -> Array:
	if site == "saloinen":
		site = _kolmio_sal_site()
	return kolmio.st(site).rings if kolmio.stage(site) == "mittaus" else []


## Jonin ja Esan kohde: "koti" (luku 6, Kesäheila -96), kun sen mittaus on käynnissä, muuten Mintun "saloinen".
## Molemmat ovat kylän maailman x/z:ssa, ja kaverit, etämittaus kirkolta ja mittaus missä vain ovat samat.
func _kolmio_sal_site() -> String:
	return "koti" if kolmio.stage("koti") == "mittaus" else "saloinen"


func _kolmio_site_of(who: String) -> String:
	return who.substr(7)  # "kolmio_saloinen" -> "saloinen"


## Kaverin omat repliikit (kolmiomittaus.gd LINES "Nimi: ...") puhekupliin ilman nimeä.
func _kolmio_lines(site: String, nimi: String) -> Array:
	var out: Array = []
	for l: String in Kolmio.LINES[site]:
		if l.begins_with(nimi + ":"):
			out.append(l.substr(nimi.length() + 1).strip_edges())
	return out


## Naisen ovi (x/z kohteen kehyksessä).
func _kolmio_target(site: String) -> Vector2:
	for dd: Array in _kolmio_door_list(site):
		if dd[1] == -1:
			return dd[0]
	return Vector2.INF


## Pelaajan paikka kohteen kehyksessä (Saloisissa maailma, Vaalassa vaala.gd).
func _kolmio_me(site: String) -> Vector2:
	var p := player.global_position
	if site == "vaala":
		p = mopo_trip.vaala.to_local(p)
	return Vector2(p.x, p.z)


func _kolmio_start_point(site: String) -> Vector2:
	if site == "vaala":
		return _kolmio_vaala_spots.get("start", Vector2.ZERO)
	return Vector2(_kolmio_joni.global_position.x, _kolmio_joni.global_position.z)


func _kolmio_remote_point(site: String) -> Vector2:
	if site == "vaala":
		return _kolmio_vaala_spots.get("remote", Vector2.ZERO)
	return Vector2.ZERO


## K-18-sisältö pois (asetus k18_pois): hahmot piiloon ja pysähdyksiin; palauttaa true, kun piilossa. Asetuksen
## vaihtuessa takaisin hahmot palaavat näkyviin (kolmiomittauksen Esan poissaolon hoitaa _kolmio_logic itse).
const K18_SIDE := ["rasvanappi", "pentti", "kolmio_saloinen", "kolmio_vaala", "iltakivat"]  # päiväkirjan tehtävät
const K18_LOPUT := ["minttu", "katja", "pentin_kyyti", "pentin_kiertue", "kulissit", "avoin_pelikortti", "kesaheila", "rasytuppi", "lettukunkku", "loylykunkku",
	"sivikkidisko", "karaokekunkku"]  # onnelliset loput ja legendaariset hetket
func _k18_hide(npcs: Array) -> bool:
	var off: bool = Settings.get_v("k18_pois")
	for v in npcs:
		if not is_instance_valid(v):
			continue
		if off and not v.has_meta("k18"):
			v.set_meta("k18", true)
			v.visible = false
			v.process_mode = Node.PROCESS_MODE_DISABLED
		elif not off and v.has_meta("k18"):
			v.remove_meta("k18")
			v.visible = true
			v.process_mode = Node.PROCESS_MODE_INHERIT
	return off


## Kaverit seuraavat (f) tai palaavat lähtöpaikalleen (meta "home"), kun tehtävä ei ole käynnissä (going = false).
func _kolmio_follow(npcs: Array, f: Node3D, going: bool) -> void:
	for v: Node3D in npcs:
		if not v.visible:
			continue
		v.follow = f
		if not going and v.has_meta("home") and v.transform.origin.distance_to((v.get_meta("home") as Transform3D).origin) > 0.5:
			v.transform = v.get_meta("home")


## Vaalan kaverit, mittaus ja etämittaus (_vaala_logic). Ovet ja Teron ja Timon juttelu ovat vaala.gd doors -listassa.
func _kolmio_vaala_logic() -> void:
	_kolmio_vaala_setup()
	if _k18_hide(_kolmio_vaala_npcs):
		return
	if not _kolmio_drive.is_empty():
		_kolmio_drive_step(get_process_delta_time())
		return
	for v: Node3D in _kolmio_vaala_npcs:
		v.target = player
	# Sivikki-ajon jälkeen Tero ja Timo kulkevat jalan pelaajan perässä; juttelupiste kulkee Teron mukana.
	var going := kolmio.stage("vaala") == "mittaus"
	var f: Node3D = mopo_trip.on_foot if going and kolmio.remote_done("vaala") else null
	_kolmio_follow(_kolmio_vaala_npcs, f, going)
	if not _kolmio_vaala_npcs.is_empty():
		for d: Dictionary in mopo_trip.vaala.doors:
			if d.id == "kolmio_kaverit":
				d.pos = mopo_trip.vaala.to_local(_kolmio_vaala_npcs[0].global_position) if f != null \
					else _kolmio_vaala_spots.get("door_home", d.pos)
				# Seuraavana juttelupiste on aina vieressä: pieni säde (5 m pienempi etusija), jotta ovet ja muut
				# toiminnot voittavat sen; kotipaikalla iso säde, jotta Teron ja Timon löytää (#8572288).
				d["r"] = 2.5 if f != null else 7.0
	if kolmio.remote_step("vaala", get_process_delta_time()):
		_kolmio_remote("vaala")
	if _hint.text != "" or _kolmio_ui != null or mopo_trip.on_foot == null or _talk_box.is_open() \
			or kolmio.stage("vaala") != "mittaus":
		return
	var p := _kolmio_me("vaala")
	if not kolmio.can_measure("vaala", p):
		return
	_hint.text = "[E] Avaa Sytkäri: kuinka kaukana Katja on?"
	if Input.is_action_just_pressed("interact"):
		_kolmio_measure("vaala", p)


## Vaalaan Katjan rivitalo, väärät ovet, Tero ja Timo Sivikin kanssa aseman pihaan (kerran, kun vaala on rakennettu).
func _kolmio_vaala_setup() -> void:
	if mopo_trip == null:
		return
	var vl: Node3D = mopo_trip.vaala
	if vl == null or not vl.built or vl == _kolmio_vaala_built:
		return
	_kolmio_vaala_built = vl
	var station: Vector3 = vl.station_door
	var best := {}
	for hd: Dictionary in vl.house_doors:
		var dd := Vector2(hd.pos.x - station.x, hd.pos.z - station.z).length()
		if dd >= KOLMIO_VAALA_MIN and dd <= KOLMIO_VAALA_MAX and (best.is_empty() or float(hd.len) > float(best.len)):
			best = hd
	if best.is_empty():
		push_warning("KOLMIO: Vaalasta ei löytynyt Katjan taloa (house_doors %d)" % vl.house_doors.size())
		return
	var bp: Vector3 = best.pos
	var near: Array = vl.house_doors.filter(func(hd: Dictionary) -> bool:
		return (hd.pos as Vector3).distance_to(bp) > 8.0 and (hd.pos as Vector3).distance_to(bp) < 120.0)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a.pos as Vector3).distance_to(bp) < (b.pos as Vector3).distance_to(bp))
	var list: Array = []
	var picks: Array = [best]
	picks.append_array(near.slice(0, 3))
	for i in picks.size():
		var hd: Dictionary = picks[i]
		var at: Vector3 = (hd.pos as Vector3) + (hd.out as Vector3) * 1.0
		list.append([Vector2(at.x, at.z), i - 1])
		vl.doors.append({"id": "kolmio_katja" if i == 0 else "kolmio_v%d" % (i - 1), "pos": at, "out": hd.out, "r": 3.0,
			"walk": true, "hint": "ovelle", "text": "Koputa oveen"})
	_kolmio_doors["vaala"] = list
	# Tero ja Timo seisovat aseman pihassa Sivikin vieressä; Timon mittauspiste Vaalantien varrella (_kolmio_road_spot).
	var asema: Array = vl.doors.filter(func(d: Dictionary) -> bool: return d.id == "asema")
	var out: Vector3 = asema[0].out if not asema.is_empty() else Vector3.FORWARD
	var side := Vector3(-out.z, 0, out.x)
	var base: Vector3 = station + out * 7.0
	_kolmio_vaala_spots["start"] = Vector2(base.x, base.z)
	var tgt := Vector2(bp.x, bp.z)
	var start := Vector2(base.x, base.z)
	var cp := base + side * 3.6
	_kolmio_vaala_spots.merge(_kolmio_road_spot(vl, Vector2(cp.x, cp.z), start, tgt), true)
	var civic := Node3D.new()
	vl.add_child(civic)
	Vehicles.civic(civic, Color(0.72, 0.04, 0.07), "VTC-916")  # punainen Honda Civic 3-ovinen (1987–91)
	civic.position = Vector3(cp.x, vl.h(cp.x, cp.z), cp.z)
	civic.rotation.y = B.yaw_to(side)
	_kolmio_civic = civic
	var who := [["Hevari-Tero", Looks.HEVARI_TERO, "Tero", "pekka"], ["Sivikki-Timo", Looks.SIVIKKI_TIMO, "Timo", "arto"]]
	for k in 2:
		var v := Villager.new()
		v.display_name = who[k][0]
		v.look = who[k][1]
		v.lines = _kolmio_lines("vaala", who[k][2])
		v.voice = who[k][3]
		v.target = player
		var q := base - side * (1.2 + k * 1.3) - out * 0.5  # Civicin vastakkaiselle puolelle (auto on side-suunnassa)
		v.position = Vector3(q.x, vl.h(q.x, q.z), q.z)
		v.rotation.y = B.yaw_to(-out)
		v.gap = 2.0 + k * 1.3
		v.ground_fn = func(gp: Vector3) -> float:
			var l := vl.to_local(gp)
			return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z)).y
		v.set_meta("home", v.transform)
		v.avoid = [[civic, 2.6]]  # Civic 4,2 m pitkä: puolikas ja hahmon leveys
		vl.add_child(v)
		_kolmio_vaala_npcs.append(v)
	_kolmio_vaala_spots["door_home"] = base - side * 1.8
	# r 7: lähin ovi voittaa (mopo_trip.gd), ja aseman odotussalin ovi on heidän vieressään; pienemmällä säteellä E avasi odotussalin.
	vl.doors.append({"id": "kolmio_kaverit", "pos": base - side * 1.8, "out": out, "r": 7.0, "walk": true,
		"hint": "Teron ja Timon luo", "text": "Juttele Teron ja Timon kanssa"})


## Timon mittauspiste Vaalantien varrella: tien näyte, joka on kauimpana aseman pihasta mutta alle 700 m Katjan
## talosta (ympyrät leikkaavat jyrkässä kulmassa), ja Sivikin reitti sinne (vaala.gd road: [x, y, z, ...]).
## Paikan nimi lähimmästä tunnetusta ovesta (alle 150 m), muuten "Vaalantien varresta".
func _kolmio_road_spot(vl: Node3D, car: Vector2, start: Vector2, tgt: Vector2) -> Dictionary:
	var road: Array = vl.road
	var i0 := 0
	var bi := -1
	var best_d := 0.0
	for i in road.size():
		var q := Vector2(road[i][0], road[i][2])
		if q.distance_to(car) < Vector2(road[i0][0], road[i0][2]).distance_to(car):
			i0 = i
		if q.distance_to(tgt) < 700.0 and q.distance_to(start) > best_d and not road[i][6]:
			best_d = q.distance_to(start)
			bi = i
	if bi < 0:
		return {"remote": start + Vector2(150, 0), "remote_name": "Vaalantien varresta", "route": PackedVector3Array()}
	var at := Vector2(road[bi][0], road[bi][2])
	var names := {"kmarket": "K-Marketin pihasta", "zabuki": "torin Zabukilta", "apteekki": "apteekin edestä", "gasthaus": "Gasthausin pihasta",
		"hotelli": "hotellin pihasta", "tyokkari": "työkkärin jonosta", "veturitalli": "Veturitallin pihasta"}
	var place := "Vaalantien varresta"
	var nd := 150.0
	for d: Dictionary in vl.doors:
		if names.has(d.id) and Vector2(d.pos.x, d.pos.z).distance_to(at) < nd:
			nd = Vector2(d.pos.x, d.pos.z).distance_to(at)
			place = names[d.id]
	# Aseman pihasta suoraan nurmikon yli lähimpään Vaalantien näytteeseen, sitten tietä pitkin.
	var route := PackedVector3Array([Vector3(car.x, vl.h(car.x, car.y), car.y)])
	var step := 1 if bi >= i0 else -1
	for i in range(i0, bi + step, step):
		route.append(Vector3(road[i][0], road[i][1], road[i][2]))
	return {"remote": at, "remote_name": place, "route": route, "road_i0": i0, "road_bi": bi}


const SIVIKKI_BOX := Vector3(1.8, 1.0, 4.0)  # Civicin törmäyslaatikko reitin tarkistuksessa (0,4–1,4 m maasta)
const SIVIKKI_CELL := 2.0  # reitinhaun ruutu (m)
const SIVIKKI_HAKU := 240.0  # reitinhaun säde aseman pihasta (m)


## Este Civicin kohdalla (xz-taso kohteen kehyksessä vl, keula fwd): rakennukset ja muut kiinteät esteet, ei maastoa,
## ei Sivikkiä itseään eikä hahmoja tai mopoa (ne väistävät tai ovat kyydissä).
func _sivikki_este(vl: Node3D, p: Vector2, fwd: Vector2, size := SIVIKKI_BOX) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = size
	q.shape = box
	q.collision_mask = 0xFFFFFFFF & ~Terrain.COLLISION_LAYER
	var lp := Vector3(p.x, vl.h(p.x, p.y) + 0.9, p.y)
	q.transform = vl.global_transform * Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.y)), lp)
	for h: Dictionary in vl.get_world_3d().direct_space_state.intersect_shape(q, 8):
		var col: Object = h.collider
		if col == null or col is CharacterBody3D or (col is Node and _kolmio_civic != null and _kolmio_civic.is_ancestor_of(col)):
			continue
		return true
	return vl.wet(p.x, p.y)


## Suora a -> b vapaa (Civic 1,5 m välein suoran suuntaisena).
func _sivikki_suora(vl: Node3D, a: Vector2, b: Vector2) -> bool:
	var l := a.distance_to(b)
	var fwd := (b - a) / maxf(l, 0.001)
	var d := 0.0
	while d <= l:
		if _sivikki_este(vl, a + fwd * d, fwd):
			return false
		d += 1.5
	return true


## Sivikin reitti (lasketaan kerran ajon alussa, kun rakennusten törmäysmuodot ovat fysiikassa): aseman pihasta
## Vaalantielle ja tietä pitkin mittauspisteeseen. Pihasta tielle haetaan halvin reitti SIVIKKI_CELL-ruudukossa
## (Dijkstra, 8 naapuria): ajoalueella (vaala.gd drivable: tiet, sivukadut, pihat ja parkit) askel maksaa matkan verran,
## maastossa SIVIKKI_MAASTO-kertaisesti, ja esteet (rakennukset, autot) on kielletty. Sivikki siis ajaa teitä ja
## oikaisee maaston kautta vain, kun tietä ei ole tai kierros olisi pitkä. Suoristus vain, kun suora on vapaa eikä lisää
## maastossa ajettua matkaa. _kolmio_vaala_spots: "route", "lawn_n" (pihaosuudet alussa, maan pinnalla, ei kaistaa).
const SIVIKKI_MAASTO := 5.0


## Matka maastossa (ei ajoaluetta) suoralla a -> b, metrin näyttein.
func _sivikki_maastossa(vl: Node3D, a: Vector2, b: Vector2) -> float:
	var l := a.distance_to(b)
	var n := maxi(1, int(ceil(l)))
	var off := 0.0
	for i in n:
		var q := a.lerp(b, (i + 0.5) / n)
		if not vl.drivable(q.x, q.y):
			off += l / n
	return off


func _kolmio_sivikki_route() -> PackedVector3Array:
	var sp := _kolmio_vaala_spots
	var route: PackedVector3Array = sp.get("route", PackedVector3Array())
	if sp.get("route_ok", false) or route.size() < 2 or mopo_trip == null or not sp.has("road_bi"):
		return route
	var vl: Node3D = mopo_trip.vaala
	var road: Array = vl.road
	var bi: int = sp.road_bi
	var start := Vector2(route[0].x, route[0].z)
	var n := int(SIVIKKI_HAKU * 2.0 / SIVIKKI_CELL)
	var o := start - Vector2.ONE * SIVIKKI_HAKU
	var cell_p := func(k: int) -> Vector2: return o + (Vector2(k % n, int(k / n)) + Vector2(0.5, 0.5)) * SIVIKKI_CELL
	var k0 := int(SIVIKKI_HAKU / SIVIKKI_CELL) * n + int(SIVIKKI_HAKU / SIVIKKI_CELL)
	var cost := {k0: 0.0}
	var prev := {k0: -1}
	var done := {}
	var blocked := {}
	var heap: Array = [[0.0, k0]]  # binäärikeko [hinta, ruutu]
	var goal := -1
	var join := -1
	while not heap.is_empty():
		# Pienin pois keosta.
		var top: Array = heap[0]
		var last: Array = heap.pop_back()
		if not heap.is_empty():
			heap[0] = last
			var i := 0
			while true:
				var l := i * 2 + 1
				var m := i
				if l < heap.size() and heap[l][0] < heap[m][0]:
					m = l
				if l + 1 < heap.size() and heap[l + 1][0] < heap[m][0]:
					m = l + 1
				if m == i:
					break
				var t: Array = heap[i]
				heap[i] = heap[m]
				heap[m] = t
				i = m
		var k: int = top[1]
		if done.has(k):
			continue
		done[k] = true
		var cp: Vector2 = cell_p.call(k)
		var ni: Array = vl.nearest(Vector3(cp.x, 0, cp.y))
		if k != k0 and ni[0] >= 0 and not road[ni[0]][6] and ni[1] < float(road[ni[0]][4]):
			goal = k
			join = ni[0]
			break
		var cx := k % n
		var cz := int(k / n)
		for dz in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var nx: int = cx + dx
				var nz: int = cz + dz
				if (dx == 0 and dz == 0) or nx < 0 or nz < 0 or nx >= n or nz >= n:
					continue
				var nk := nz * n + nx
				if done.has(nk):
					continue
				var np: Vector2 = cell_p.call(nk)
				if not blocked.has(nk):
					blocked[nk] = _sivikki_este(vl, np, Vector2(dx, dz).normalized(), Vector3(2.6, 1.0, 2.6))
				if blocked[nk]:
					continue
				var step := SIVIKKI_CELL * (1.4142 if dx != 0 and dz != 0 else 1.0)
				var c: float = cost[k] + step * (1.0 if vl.drivable(np.x, np.y) else SIVIKKI_MAASTO)
				if c < float(cost.get(nk, INF)):
					cost[nk] = c
					prev[nk] = k
					# Keko: lisää loppuun ja nosta.
					heap.append([c, nk])
					var j := heap.size() - 1
					while j > 0:
						var pj := int((j - 1) / 2)
						if heap[pj][0] <= heap[j][0]:
							break
						var t2: Array = heap[pj]
						heap[pj] = heap[j]
						heap[j] = t2
						j = pj
	if goal < 0:
		push_warning("KOLMIO: Sivikin reittiä aseman pihasta tielle ei löytynyt esteiden ohi")
		sp["route_ok"] = true
		return route
	var path: Array = []
	var kk := goal
	while kk >= 0:
		path.push_front(cell_p.call(kk))
		kk = prev[kk]
	path[0] = start
	path.append(Vector2(road[join][0], road[join][2]))
	# Suoristus: kauimpaan pisteeseen, jonne suora on vapaa eikä kulje maastossa enempää kuin ruutureitti.
	var hop: Array = []
	var at := 0
	while at < path.size() - 1:
		var nxt := at + 1
		for j in range(path.size() - 1, at + 1, -1):
			var via := 0.0
			for m in range(at, j):
				via += _sivikki_maastossa(vl, path[m], path[m + 1])
			if _sivikki_maastossa(vl, path[at], path[j]) <= via + 0.5 and _sivikki_suora(vl, path[at], path[j]):
				nxt = j
				break
		hop.append(path[nxt])
		at = nxt
	var out := PackedVector3Array([route[0]])
	for q: Vector2 in hop.slice(0, hop.size() - 1):
		out.append(Vector3(q.x, vl.h(q.x, q.y), q.y))
	var dstep := 1 if bi >= join else -1
	for i in range(join, bi + dstep, dstep):
		out.append(Vector3(road[i][0], road[i][1], road[i][2]))
	var off := 0.0
	var prevp := start
	for q: Vector2 in hop:
		off += _sivikki_maastossa(vl, prevp, q)
		prevp = q
	sp["route"] = out
	sp["lawn_n"] = hop.size()
	sp["off_road"] = off
	sp["route_ok"] = true
	if B.diag():
		print("KOLMIO Sivikin reitti: %d pihaosuutta, maastossa %.0f m, liittymä tien näytteeseen %d, %.0f m, ruutuja tutkittu %d" % [
			hop.size(), off, join, _kolmio_route_len(out), done.size()])
	return out


## Sivikki-ajo alkaa (Teron ja Timon juttelu): kaverit ja pelaaja kyytiin, ajokamera auton taakse.
func _kolmio_drive_start() -> void:
	var route := _kolmio_sivikki_route()
	if route.size() < 2 or _kolmio_civic == null:
		_kolmio_remote("vaala")  # varalla tekstiviesti, jos tietä ei löytynyt
		return
	var vl: Node3D = mopo_trip.vaala
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.top_level = true
	vl.add_child(cam)
	cam.current = true
	_kolmio_drive = {"d": 0.0, "dir": 1, "v": 0.0, "vtec": false, "cam": cam, "home": _kolmio_civic.transform,
		"len": _kolmio_route_len(route), "line": 0, "line_t": 0.0,
		"engine": Sfx.loop_on(_kolmio_civic, "engine", -6.0), "stereo": _sivikki_stereo()}
	for v: Node3D in _kolmio_vaala_npcs:
		v.visible = false
	mopo_trip.on_foot.visible = false
	mopo_trip.on_foot.process_mode = Node.PROCESS_MODE_DISABLED
	mopo_trip.menu_open = true  # E ei avaa ovia ajon aikana
	Sfx.play("door_close", -4.0)
	_queue_message("Timo: \"Turvavyöt. Tero, pidä kiinni. Tää on kakkosvaihde ja VTEC.\"", 3.5)


## Sivikin stereot: 90-luvun tanssibiisi (kuulokkeiden kansio, ei tunnistettavaa biisiä) satunnaisesta kohdasta väylän
## SIVIKKI_BUS läpi: bassot ylös, diskantti pois ja vähän säröä, eli auton läpi kuuluva bassojytke.
const SIVIKKI_BUS := "Sivikki"
func _sivikki_stereo() -> AudioStreamPlayer3D:
	if AudioServer.get_bus_index(SIVIKKI_BUS) < 0:
		AudioServer.add_bus()
		var bi := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bi, SIVIKKI_BUS)
		AudioServer.set_bus_send(bi, "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master")
		var eq := AudioEffectEQ6.new()  # 32, 100, 320, 1000, 3200, 10000 Hz
		for band: Array in [[0, 9.0], [1, 8.0], [2, 2.0], [3, -4.0], [4, -12.0], [5, -20.0]]:
			eq.set_band_gain_db(band[0], band[1])
		AudioServer.add_bus_effect(bi, eq)
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 700.0
		AudioServer.add_bus_effect(bi, lp)
		var dist := AudioEffectDistortion.new()  # ylikuormitettu subwoofer
		dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
		dist.drive = 0.35
		dist.pre_gain = -6.0
		dist.post_gain = -2.0
		AudioServer.add_bus_effect(bi, dist)
	var list: Array[String] = Headphones.playlist()
	if list.is_empty() or _kolmio_civic == null:
		return null
	var st: AudioStream = load(list.pick_random())
	if st == null:
		return null
	var p := AudioStreamPlayer3D.new()
	p.stream = st
	p.bus = SIVIKKI_BUS
	p.volume_db = 2.0
	p.unit_size = 8.0
	p.max_db = 6.0
	_kolmio_civic.add_child(p)
	p.play(randf_range(15.0, maxf(16.0, st.get_length() - 60.0)))
	return p


static func _kolmio_route_len(route: PackedVector3Array) -> float:
	var n := 0.0
	for i in route.size() - 1:
		n += route[i].distance_to(route[i + 1])
	return n


## Piste ja suunta reitillä matkan d kohdalla (oikea kaista 1,7 m keskiviivasta, kun lähtöpihasta on päästy).
func _kolmio_route_at(route: PackedVector3Array, d: float, dir: int) -> Array:
	var lawn_n: int = _kolmio_vaala_spots.get("lawn_n", 1)  # nurmikko-osuudet alussa (_kolmio_sivikki_route)
	var left := d
	for i in route.size() - 1:
		var a := route[i]
		var b := route[i + 1]
		var l := a.distance_to(b)
		if left <= l or i == route.size() - 2:
			var p := a.lerp(b, clampf(left / maxf(l, 0.001), 0.0, 1.0))
			var fwd := (b - a).normalized() * dir
			var right := Vector3(-fwd.z, 0, fwd.x)
			if i >= lawn_n:
				p += right * 1.7
			else:  # nurmikko aseman pihasta tielle: maanpinnan korkeudella
				p.y = mopo_trip.vaala.h(p.x, p.z)
			return [p, fwd]
		left -= l
	return [route[route.size() - 1], Vector3.FORWARD]


## Ajo ruutu kerrallaan: kiihdytys, VTEC-hetki, kamera perässä ja jutut. Perillä Timo mittaa; paluussa kaverit ulos
## aseman pihaan. E = hyppää osuuden loppuun.
func _kolmio_drive_step(delta: float) -> void:
	var dr := _kolmio_drive
	var route: PackedVector3Array = _kolmio_vaala_spots.route
	var total: float = dr.len
	var left: float = total - dr.d
	var top := 22.0 if left > 60.0 and dr.d > 30.0 else 8.0
	dr.v = move_toward(dr.v, top, (6.0 if dr.v < top else 9.0) * delta)
	dr.d = minf(total, dr.d + dr.v * delta)
	if Input.is_action_just_pressed("interact"):
		dr.d = total
	var engine: AudioStreamPlayer3D = dr.engine
	if dr.v > 12.0 and not dr.vtec:
		dr.vtec = true
		Sfx.play("whoosh", -2.0, 0.6)
		_queue_message("VTEC KYTKEYTYI. Timo: \"Kuuliks! Seittemäntuhatta!\" Tero: \"Mää kuulin bensan hinnan.\"", 3.5)
	if is_instance_valid(engine):
		engine.pitch_scale = (0.9 + dr.v / 22.0 * 0.5) * (1.35 if dr.vtec and dr.v > 12.0 else 1.0)
	var dist: float = dr.d if dr.dir == 1 else total - dr.d
	var at: Array = _kolmio_route_at(route, dist, dr.dir)
	var p: Vector3 = at[0]
	var fwd: Vector3 = at[1]
	_kolmio_civic.position = p
	if fwd.length() > 0.1:
		_kolmio_civic.rotation.y = B.yaw_to(fwd)
	var cam: Camera3D = dr.cam
	var eye := _kolmio_civic.global_position - fwd * 7.5 + Vector3(0, 3.2, 0)
	cam.global_position = cam.global_position.lerp(eye, 1.0 - exp(-4.0 * delta)) if dr.d > 0.5 else eye
	cam.look_at(_kolmio_civic.global_position + Vector3(0, 0.9, 0) + fwd * 2.0, Vector3.UP)
	dr.line_t += delta
	if dr.line_t > 6.0:
		dr.line_t = 0.0
		var lines: Array = Kolmio.DRIVE_LINES
		_queue_message(lines[dr.line % lines.size()], 4.0)
		dr.line += 1
	_hint.text = "[E] Perille" if dr.dir == 1 else "[E] Takaisin asemalle"
	if dr.d < total:
		return
	if dr.dir == 1:
		dr.dir = -1
		dr.d = 0.0
		dr.v = 0.0
		dr.vtec = false
		_kolmio_civic.position = route[route.size() - 1]  # käännös tien päällä
		var r: Dictionary = kolmio.measure("vaala", _kolmio_vaala_spots.remote, _kolmio_target("vaala"), "Timo")
		Sfx.play("bell", -10.0, 2.8)
		_queue_message("Timo %s: \"%s päässä. Mää piirrän, sää pidät harppia.\" (kartta M)" % [_kolmio_vaala_spots.remote_name,
			Kolmio.dist_text(r.m)], 4.5)
		_save_game()
		return
	_kolmio_drive_end()


func _kolmio_drive_end() -> void:
	var dr := _kolmio_drive
	_kolmio_drive = {}
	_kolmio_civic.transform = dr.home
	if is_instance_valid(dr.engine):
		(dr.engine as Node).queue_free()
	var st: Node = dr.get("stereo")
	if is_instance_valid(st):  # stereot hiljenevät ovien auetessa
		var tw := st.create_tween()
		tw.tween_property(st, "volume_db", -40.0, 0.6)
		tw.tween_callback(st.queue_free)
	(dr.cam as Node).queue_free()
	for v: Node3D in _kolmio_vaala_npcs:
		v.visible = true
	var w: CharacterBody3D = mopo_trip.on_foot
	w.visible = true
	w.process_mode = Node.PROCESS_MODE_INHERIT
	var kd: Array = mopo_trip.vaala.doors.filter(func(d: Dictionary) -> bool: return d.id == "kolmio_kaverit")
	if not kd.is_empty():
		var at: Vector3 = kd[0].pos + (kd[0].out as Vector3) * 2.5  # kaverien eteen, ei heidän sisäänsä
		w.global_position = mopo_trip.vaala.to_global(at) + Vector3(0, 0.5, 0)
	w.activate_camera()
	mopo_trip.menu_open = false
	Sfx.play("door_close", -4.0)
	_queue_message("Tero: \"Takas asemalla. Mittaa sää loput (E missä vain), ympyrät kartalle (M).\"", 4.0)


## Vaalan ovet piiloon, kun niille ei ole asiaa: talojen ovet vain mittauksen aikana.
func _kolmio_door_hidden(id: String) -> bool:
	if id == "kolmio_kaverit":
		return false
	return kolmio.stage("vaala") != "mittaus"


func _kolmio_vaala_door(id: String) -> void:
	if id == "kolmio_kaverit":
		_talk_open("kolmio_vaala", _kolmio_vaala_npcs[0] if not _kolmio_vaala_npcs.is_empty() else null)
		return
	_kolmio_knock("vaala", -1 if id == "kolmio_katja" else int(id.substr(8)))  # "kolmio_v1" -> 1


func _kolmio_options(who: String, o: Array) -> void:
	var site := _kolmio_site_of(who)
	var s: Dictionary = kolmio.st(site)
	match s.stage:
		"mittaus":
			if Kolmio.SITES[site].get("drive", false) and not kolmio.remote_done(site):
				o.append(_opt("kolmio_sivikki", "Hypätään Sivikkiin: Timo ajaa toiselle puolelle kylää mittaamaan", true, "", true))
			o.append(_opt("kolmio_tilanne", "Missä ne ympyrät nyt menee?"))
			if not (Kolmio.SITES[site].gifts as Array).is_empty():
				o.append(_opt("kolmio_lahjat", "Onks teillä lahjat valmiina?", true, "", not s.gift))
		_:
			var why := ""
			if s.stage == "valmis" and s.done_day == day:
				why = "eilinen ilta vielä mielessä: huomenna uudestaan"
			elif kolmio.busy_today(day):
				why = "tämän illan kolmiomittaus on jo tehty"
			elif _kolmio_target(site) == Vector2.INF:
				why = "Sytkäri ei löydä ketään"
			var text := "Mitä te siinä puhelimen kanssa kytätte?" if s.stage == "" else "Mittaillaanko taas?"
			o.append(_opt("kolmio_aloita", text, why == "", why, s.stage == ""))


## Kaupan tiskiltä oma lahja (kauppias, sama sisätila Saloisissa ja Vaalassa).
func _kolmio_gift_option(o: Array) -> void:
	var site := "vaala" if _in_vaala else "saloinen"
	var s: Dictionary = kolmio.st(site)
	if s.stage != "mittaus" or s.gift:
		return
	var info: Dictionary = Kolmio.SITES[site]
	o.append(_opt("kolmio_lahja", "Osta %s tiskiltä (%s €)" % [info.gift_me, _eur(Kolmio.GIFT_PRICE)], money >= Kolmio.GIFT_PRICE,
		"rahat ei riitä", true))


func _kolmio_choose(id: String) -> void:
	var site := "vaala" if _in_vaala else "saloinen"
	if _talk_who.begins_with("kolmio_"):
		site = _kolmio_site_of(_talk_who)
	var info: Dictionary = Kolmio.SITES[site]
	var s: Dictionary = kolmio.st(site)
	match id:
		"kolmio_lahja":
			money -= Kolmio.GIFT_PRICE
			interior.money -= Kolmio.GIFT_PRICE
			s.gift = true
			Sfx.play("coin", -4.0)
			_save_game()
			_talk_box.reply("Kaunis valinta. Joku on onnekas tänään." if site == "saloinen" else "Kotimaisia, Suonenjoelta. Tuliko tietäjä hakemaan?",
				_talk_options(), "%s mukana: kolmas lahja kolmannelle tietäjälle." % String(info.gift_me).capitalize())
		"kolmio_aloita":
			_talk_box.close()
			var r: Dictionary = kolmio.start(site, _kolmio_start_point(site), _kolmio_target(site), "Joni" if site == "saloinen" else "Tero")
			tilat.first("kolmio_" + site, 0.3)
			_save_game()
			_kolmio_phone(site, "match", Kolmio.dist_text(r.m))
		"kolmio_kesaheila":
			# Luku 6: sama mittaus kuin Mintulle, mutta ympyrät leikkaavat pelaajan oman kodin (jälkeä ei synny).
			_talk_box.close()
			var r: Dictionary = kolmio.start("koti", _kolmio_start_point("koti"), _kolmio_target("koti"), "Joni")
			tilat.first("kesaheila_matsi", 0.0)
			_save_game()
			_kolmio_phone("koti", "match", Kolmio.dist_text(r.m))
		"kolmio_sivikki":
			_talk_box.close()
			_kolmio_drive_start()
		"kolmio_tilanne":
			var n: int = (s.rings as Array).size()
			var line := "Esa: Kartalla on %d ympyrää. Siellä missä ne kaikki risteää, siellä on Mintun talo. Avaa kartta (M)." % n \
				if site == "saloinen" else "Timo: %d ympyrää kartalla. Tero sanoo, että valtio tietää jo vastauksen. Avaa kartta (M)." % n
			if site == "koti":
				line = "Esa: Kartalla on %d ympyrää. Ne vetää kumman lähelle sun kotia. Avaa kartta (M)." % n
			if n < 3:
				line += " Tarvitaan vielä %d mittausta eri paikoista." % (3 - n)
			_talk_box.reply(line, _talk_options(), "Mittaa missä vain: E, kun Sytkäri-vihje näkyy (vähintään %d m edellisistä). Lähempää mitattu ympyrä on tarkempi." % int(Kolmio.MIN_GAP))
		"kolmio_lahjat":
			var gifts := "Esa: Mansikat on poimittu. Joni: Kermavaahto on rinkassa jesarin alla. Sää tuot ruusut, kauppa myy tiskiltä." \
				if site == "saloinen" else "Timo: Kermavaahto on Sivikin takakontissa. Tero: Ruusut ostin, valtio veis nääki verona. Sää tuot mansikat, K-Marketin tiskiltä."
			_talk_box.reply(gifts, _talk_options(), "Oma lahja mukana ✔" if s.gift else "Oma lahja puuttuu: %s kaupan tiskiltä." % info.gift_me)


## Sytkäri esiin: match (mätsi ja ensimmäinen etäisyys) tai matka (mittaus tästä paikasta ja kaverin viesti).
func _kolmio_phone(site: String, mode: String, dist: String, note := "") -> void:
	var info: Dictionary = Kolmio.SITES[site]
	var ui := Sytkari.new()
	ui.mode = mode
	ui.who = info.woman
	ui.age = info.age
	ui.job = info.job
	ui.bio = info.bio
	ui.dist = dist
	if note != "":
		ui.note_from = note.get_slice(":", 0)
		ui.note = note.substr(note.find(":") + 1).strip_edges()
	_kolmio_hold(true)
	ui.closed.connect(func() -> void:
		_kolmio_ui = null
		_kolmio_hold(false)
		if mode == "match":
			_kolmio_briefing(site))
	add_child(ui)
	_kolmio_ui = ui


## Puhelin esillä: ohjaus pois. Saloisissa kuten välikuvassa, Vaalassa vain kävelijä pysähtyy (näkyy puhelimen takana).
## Sulkeva E ei saa samalla ruudulla käynnistää muuta toimintoa (_talk_end_frame).
func _kolmio_hold(on: bool) -> void:
	_talk_end_frame = Engine.get_process_frames()
	if not _in_vaala:
		if on:
			_act_begin()
		else:
			_act_end()
		return
	walker_out.controls_enabled = not on
	walker_out.speed = 0.0
	_hud.visible = not on
	_mopo_menu(on)  # mopomatkan ovet eivät ota puhelimen sulkevaa E:tä


func _kolmio_briefing(site: String) -> void:
	if site == "koti":
		_queue_message("Joni: \"Kesäheila -96? Mää mittasin tästä, Esa lähti kirkolle. Toi hattu on jotenki tuttu.\"", 4.5)
		_queue_message("Esa: \"Mittaa sää jostain muualta (E missä vain), ympyrät harpilla kartalle (M). Lahjoja ei tarvita: kerma ja mansikat sillä on jo.\"", 5.5)
		return
	if site == "saloinen":
		_queue_message("Joni: \"Mätsi! Mutta osoitetta ei kerrota, vain matka. Mää mittasin tästä, Esa lähti kirkolle.\"", 4.5)
		_queue_message("Esa: \"Mittaa sää jostain muualta (E missä vain). Ympyrät harpilla kartalle (M), ja ruusut kaupan tiskiltä.\"", 5.0)
	else:
		_queue_message("Tero: \"Mätsi. Ja valtio tietää sen jo. Mää mittasin aseman pihasta.\"", 4.0)
		_queue_message("Timo: \"Seuraava mittaus Sivikillä toiselta puolelta kylää. Hyppää kyytiin (puhu meille). Mittaa sää lisää (E missä vain), mansikat K-Marketin tiskiltä.\"", 6.0)


func _kolmio_measure(site: String, at: Vector2) -> void:
	var r: Dictionary = kolmio.measure(site, at, _kolmio_target(site), "Sinä")
	_save_game()
	_kolmio_phone(site, "matka", Kolmio.dist_text(r.m), kolmio.next_measure_line(site))


## Kaverin etämittaus tekstiviestinä (ei avaa puhelinta: voi tulla ajaessa).
func _kolmio_remote(site: String) -> void:
	var info: Dictionary = Kolmio.SITES[site]
	var r: Dictionary = kolmio.measure(site, _kolmio_remote_point(site), _kolmio_target(site), info.remote)
	Sfx.play("bell", -10.0, 2.8)
	var place: String = _kolmio_vaala_spots.get("remote_name", info.remote_place) if site == "vaala" else info.remote_place
	_queue_message("%s tekstaa %s: \"%s päässä. Harpilla kartalle.\" (kartta M)" % [info.remote, place, Kolmio.dist_text(r.m)], 4.5)
	_save_game()


## Ovelle koputus: väärä ovi (idx >= 0) tai naisen ovi (-1, lahjat ja Rasvanappi).
func _kolmio_knock(site: String, idx: int) -> void:
	var info: Dictionary = Kolmio.SITES[site]
	var ui := KolmioKohtaus.new()
	ui.site = site
	ui.woman = info.woman
	ui.friends = info.friends
	if idx >= 0:
		ui.mode = "vaara"
		ui.resident = kolmio.wrong_door(site, idx)
	else:
		ui.mode = "ovi"
		ui.gifts = info.gifts
		ui.missing = "" if kolmio.st(site).gift else String(info.gift_me)
	_act_begin()
	ui.finished.connect(func(r: Dictionary) -> void:
		_kolmio_ui = null
		_talk_end_frame = Engine.get_process_frames()
		if r.mode == "ovi" and r.ok:
			_kolmio_kiva(site, kolmio.next_kiva(site))
			return
		_act_end()
		if r.mode == "ovi":
			_show_message("Ovi kiinni. Oma lahja puuttuu: %s kaupan tiskiltä (%s €)." % [info.gift_me, _eur(Kolmio.GIFT_PRICE)], 4.5)
		else:
			tilat.add("moraali", -0.03)
		_save_game())
	add_child(ui)
	_kolmio_ui = ui


## Iltakivat sivutehtävää varten (quests.gd "iltakivat"): koettu kiva kirjataan aamulla tilat.first("kiva_<nimi>").
const KOLMIO_KIVAT := ["rasvanappi", "tuppi", "lettu", "loyly", "disko", "karaoke"]
const KOLMIO_KIVA_NIMET := {"rasvanappi": "Rasvanappi", "tuppi": "räsytuppi", "lettu": "lettukisa", "loyly": "löylykisa",
	"disko": "Sivikki-disko (Vaala)", "karaoke": "karaoke"}


## Iltakiva naisen luona: kohteen ensimmäinen ilta on Rasvanappi, seuraavat kiertävät (kolmiomittaus.gd KIVAT):
## räsytuppi, lettukisa, löylykisa, Sivikki-disko (Vaala) ja karaoke. Kaikki K-18 ja vähän rivoja.
func _kolmio_kiva(site: String, kiva: String) -> void:
	match kiva:
		"tuppi":
			_kolmio_tuppi(site)
		"lettu":
			_kolmio_ilta(site, LettuGame.new(), Kolmio.LETTU_LINES, "lettukunkku")
		"loyly":
			_kolmio_ilta(site, LoylyGame.new(), Kolmio.LOYLY_LINES, "loylykunkku")
		"disko":
			_kolmio_ilta(site, DiskoGame.new(), Kolmio.DISKO_LINES, "sivikkidisko")
		"karaoke":
			var k := IltaKaraoke.new()
			k.drunk = _hand_shake()
			_kolmio_ilta(site, k, Kolmio.KARAOKE_LINES, "karaokekunkku")
		_:
			_kolmio_rasvanappi(site)


## Ankkuri naisen talon kohdalle (iltakivojen hallit rakennetaan sen yläpuolelle).
func _kolmio_new_anchor(site: String) -> Node3D:
	var t := _kolmio_target(site)
	_kolmio_anchor = Node3D.new()
	if site == "vaala":
		var vl: Node3D = mopo_trip.vaala
		vl.add_child(_kolmio_anchor)
		_kolmio_anchor.position = Vector3(t.x, vl.h(t.x, t.y), t.y)
	else:
		add_child(_kolmio_anchor)
		_kolmio_anchor.global_position = Vector3(t.x, Terrain.h(t.x, t.y), t.y)
	return _kolmio_anchor


## Erikoissääntöinen Rasvanappi naisen pimennetyssä olohuoneessa (halli talon yläpuolella, ei ovea eikä portsaria).
func _kolmio_rasvanappi(site: String) -> void:
	var info: Dictionary = Kolmio.SITES[site]
	var t := _kolmio_target(site)
	_kolmio_anchor = Node3D.new()
	if site == "vaala":
		var vl: Node3D = mopo_trip.vaala
		vl.add_child(_kolmio_anchor)
		_kolmio_anchor.position = Vector3(t.x, vl.h(t.x, t.y), t.y)
	else:
		add_child(_kolmio_anchor)
		_kolmio_anchor.global_position = Vector3(t.x, Terrain.h(t.x, t.y), t.y)
	var rules: Dictionary = (Kolmio.RASVA_RULES[site] as Dictionary).duplicate(true)
	rules.merge({"host": info.woman, "kerma": true, "mansikka": true, "call": Kolmio.PAIVI_CALL}, true)
	var g := RasvanappiGame.new()
	g.drunk = _hand_shake()
	g.people = Kolmio.RASVA_PEOPLE[site]
	g.rules = rules
	g.anchor = _kolmio_anchor
	g.sun = _sun
	g.finished.connect(func(r: Dictionary) -> void: _kolmio_morning(site, r))
	add_child(g)
	_rasva_game = g


## Räsytuppi naisen olohuoneessa (toisesta kolmiomittauksesta alkaen samassa kohteessa): pelaaja ja nainen vastaan
## kaverit; ilta päättyy, kun pari on pantu tuppeen, ja aamu tulee kuten Rasvanapin jälkeen. Ensimmäinen voitto on
## legendaarinen hetki "rasytuppi".
const TUPPI_KAVERIT := {"saloinen": [["joni", "Joni"], ["esa", "Esa"]], "vaala": [["tero", "Tero"], ["timo", "Timo"]]}
const TUPPI_NAINEN := {"saloinen": "minttu", "vaala": "katja"}
func _kolmio_tuppi(site: String) -> void:
	var info: Dictionary = Kolmio.SITES[site]
	_kolmio_new_anchor(site)
	var k: Array = TUPPI_KAVERIT[site]
	var g := TuppiGame.new()
	g.site = site
	g.anchor = _kolmio_anchor
	g.sun = _sun
	g.style = (Kolmio.RASVA_RULES[site] as Dictionary).get("style", {})
	g.lines = Kolmio.TUPPI_LINES[site]
	g.seats = [{"id": "pelaaja", "name": "Sinä", "look": Looks.player()},
		{"id": k[0][0], "name": k[0][1], "look": RasvanappiGame.real_look(k[0][0])},
		{"id": TUPPI_NAINEN[site], "name": info.woman, "look": RasvanappiGame.real_look(TUPPI_NAINEN[site])},
		{"id": k[1][0], "name": k[1][1], "look": RasvanappiGame.real_look(k[1][0])}]
	g.finished.connect(func(r: Dictionary) -> void:
		if r.get("voitto", false):
			_ending("rasytuppi")
		r["kiva"] = "tuppi"
		_kolmio_morning(site, r))
	add_child(g)
	_rasva_game = g


## Kaverit ja nainen iltakivoihin: [pelaaja, kaveri, kaveri, nainen] ({"id", "name", "look"}).
func _kolmio_people(site: String) -> Array:
	var info: Dictionary = Kolmio.SITES[site]
	var k: Array = TUPPI_KAVERIT[site]
	return [{"id": "pelaaja", "name": "Sinä", "look": Looks.player()},
		{"id": k[0][0], "name": k[0][1], "look": RasvanappiGame.real_look(k[0][0])},
		{"id": k[1][0], "name": k[1][1], "look": RasvanappiGame.real_look(k[1][0])},
		{"id": TUPPI_NAINEN[site], "name": info.woman, "look": RasvanappiGame.real_look(TUPPI_NAINEN[site])}]


## Lettukisa, löylykisa, Sivikki-disko ja karaoke (lettu_game.gd ...): samat kentät ja finished-tulos; pelaajan voitto
## on legendaarinen hetki (ending).
func _kolmio_ilta(site: String, g: CanvasLayer, all_lines: Dictionary, ending: String) -> void:
	g.site = site
	g.anchor = _kolmio_new_anchor(site)
	g.sun = _sun
	g.style = (Kolmio.RASVA_RULES[site] as Dictionary).get("style", {})
	g.lines = all_lines.get(site, all_lines.values()[0])  # disko on vain Vaalassa: muualla Vaalan repliikit
	g.people = _kolmio_people(site)
	g.finished.connect(func(r: Dictionary) -> void:
		if r.get("voitto", false):
			_ending(ending)
		_kolmio_morning(site, r))
	add_child(g)
	_rasva_game = g


## Aamu naisen keittiössä, onnellinen loppu ja uusi päivä. Päivi soitti yöllä: maito on ostettava ennen kotiin menoa.
func _kolmio_morning(site: String, r: Dictionary) -> void:
	_rasva_game = null
	if is_instance_valid(_kolmio_anchor):
		_kolmio_anchor.queue_free()
	var info: Dictionary = Kolmio.SITES[site]
	kolmio.finish(site, day)
	tilat.first("rasvanappi", 0.5)
	if not r.get("luovutti", false):
		tilat.first("kiva_" + String(r.get("kiva", "rasvanappi")), 0.2)  # sivutehtävä "Kolmiomittauksen iltakivat"
	tilat.add("moraali", Kolmio.END_MORAALI)
	tilat.add("stressi", Kolmio.END_STRESSI)
	tilat.add("vireys", Kolmio.END_VIREYS)
	var ilta := "Mansikoita %d" % int(r.get("mansikat", 0))
	if r.has("rasy"):  # räsytuppi: kumpi pari pantiin tuppeen
		ilta = "Räsytuppi: kaverit tupessa ✔" if r.get("voitto", false) else "Räsytuppi: te tupessa, kalsareissa"
	elif r.has("kiva"):
		var nimi: String = {"tuppi": "Räsytuppi", "lettu": "Lettukisa", "loyly": "Löylykisa", "disko": "Sivikki-disko", "karaoke": "Karaoke"}.get(r.kiva, "Ilta")
		ilta = "%s: %s" % [nimi, "voitit ✔" if r.get("voitto", false) else ("luovutit" if r.get("luovutti", false) else "hävisit")]
	var stats := "Kolme ympyrää ✔  ·  Kolme lahjaa ✔  ·  %s  ·  %s" % [ilta, _ending_line(info.ending)]
	kolmio.maito_day = day + 1
	_save_game()
	var ui := KolmioKohtaus.new()
	ui.mode = "aamu"
	ui.site = site
	ui.woman = info.woman
	ui.friends = info.friends
	ui.stats = stats
	ui.kiva = String(r.get("kiva", "rasvanappi"))
	ui.finished.connect(func(_r: Dictionary) -> void:
		_kolmio_ui = null
		var intro := "Aamu %s keittiössä. Päivi tekstasi yöllä: \"MAITOA.\" Osta maitoa kaupasta ennen kuin menet kotiin.\n" % info.gen
		if site == "vaala":
			_gasthaus_morning(intro, "Huomenta Vaalasta! Katjan kahvit juotu, mopo odottaa Gasthausin pihassa. Muista maito.")
		else:
			var t := _kolmio_target(site)
			_new_day(Vector3(t.x, Terrain.h(t.x, t.y), t.y), false, intro))
	add_child(ui)
	_kolmio_ui = ui


## Kotiin tultaessa kolmiomittauksen jälkeisenä päivänä: maito mukana vai Päivin motkotus.
func _kolmio_maito_home() -> void:
	if kolmio.maito_day != day:
		return
	kolmio.maito_day = -1
	if paivi_bag.has("maito"):
		tilat.add("stressi", 0.1)
		if not shopping_list.any(func(it: Array) -> bool: return it[0] == "maito"):
			paivi_bag.erase("maito")  # Päivin pyytämä maito ei ole "listan ulkopuolinen" ostos
		_queue_message("Päivi: \"No niin, maitoa. Missä sää muuten olit koko yön?\" \"Kolmiomittaamassa.\" \"Joo joo.\"", 4.5)
	else:
		tilat.add("stressi", Kolmio.MAITO_STRESSI)
		tilat.add("moraali", Kolmio.MAITO_MORAALI)
		_queue_message("Päivi: \"MISSÄ SE MAITO ON?! Koko yö kolmiomittaamassa, eikä ees maitoa!\"", 4.5)
	_save_game()


# --- Kesäheila -96 (luku 6 "Päivi epäilee", #326) ----------------------------------------------------------------
# Kun Päivin huipennus on auki (rikos/paivi.gd huipennus_auki: epäluulo joskus yli 60 tai vastahyökkäys, K-18 sallittu),
# Sytkäri piippaa uudesta mätsistä, ja Joni ja Esa mittaavat sen kuten Mintun (kohde "koti", _kolmio_sal_site): ympyrät
# leikkaavat pelaajan oman kodin. Mittauksen ajan Päivin auto on kotipihassa (_wife_rhythm). Etuovella koputetaan
# (_kesaheila_ovi, ei sisälle), ovikohtaus on kolmio_kohtaus.gd:ssä ja sen jälkeen Päivin valinta:
#   nauraa    epäluulo 0, onnellinen loppu "kulissit" ja aamu omassa keittiössä (kerma ja mansikat)
#   suuttua   Päivi äidillään KESA_POISSA päivää: ei lappua, listaa, rahaa eikä autoa, jääkaappi tyhjä. Paluu, kun pelaaja
#             soittaa kukat ovella (has_flowers) tai viikon kuluttua; sitten valinta etuovella uudestaan
#   tunnustaa onnellinen loppu "avoin_pelikortti": pelaajan synnit oikeista teoista (KESA_SYNNIT) ja Päivin synnit
# Legendaarinen hetki "kesaheila" kummassakin onnellisessa lopussa. Ensikerrat kesaheila_matsi ja kesaheila_valinta.

const KESA_POISSA := 7  # "Suuttua": Päivi äidillään 7 pelipäivää (aamua)
## Pelaajan synnit oikeista teoista: [ensikerta tai "loppu:<id>" tai "jalki:<id>", tunnustus].
const KESA_SYNNIT := [
	["kolmio_saloinen", "kolmiomittasin Mintun oven Saloisissa"],
	["kolmio_vaala", "kolmiomittasin Katjan rivitalon Vaalassa"],
	["rasvanappi", "pelasin Rasvanappia makasiinissa"],
	["pentti_kyyti", "istuin Pentin BangBusissa"],
	["korkki", "keräsin korkkikansion"],
	["drakkar", "ostin Drakkar Noirin Railin kirppispöydältä"],
	["rakaleima_kopio", "leimasin perunalla rakaleiman kopion"],
	["loppu:mirkku", "nukuin Mirkun teltassa, en ollu kalassa"],
	["jalki:huume", "myin kylällä jotain, mitä ei ois pitäny"],
	["siitari", "istuin Siitarissa, vaikka sanoin olevani Pekan kanssa"],
]
## Päivin synnit (issue #326: jumppaillat olivat Zabukin tansseja Sinikan kanssa). Sävy hauska, ei julma.
const KESA_PAIVIN := ["\"jumppaillat\" oli Zabukin tansseja Sinikan kanssa", "tein Sytkäriin profiilin vanhasta lavakuvasta",
	"söin sun piilosuklaat eteisen kaapista", "Sinikka tietää kaiken, ja se kerto Hilkalle"]
const CACHE_MONEY := 100.0
const CACHE_R := 2.0
## Kätköjen tila asemittain: 0 = ei kuultu, 1 = paikka kerrottu (merkki kartalla), 2 = tyhjennetty. Säilyy.
var asema_katkot := {}
var _asema_town := "saloinen"
var _asema_prev := "ulkona"
var _asema_npc := 0


func _enter_asema(town: String) -> void:
	_asema_town = town
	_asema_prev = state
	if town == "vaala":
		mopo_trip.stop()
		_mopo_foot_inside()
		_mopo_label.visible = false
		_compass.visible = false
	else:
		player.controls_enabled = false
		player.speed = 0.0
		state = "in_asema"
	Sfx.play("door", -3.0)
	tilat.first("asema", 0.2)
	if town == "vaala":
		tilat.first("asema_vaala", 0.0)  # luku 4: Vaalan asema (Saloisten asema ei kuittaa)
	asema_int.enter("Vaala" if town == "vaala" else "Saloinen")
	_show_message("%s asema. Lippuluukku on kiinni, mutta penkeillä on väkeä." % ("Vaalan" if town == "vaala" else "Saloisten"), 3.0)


## Odotussalista ulos: kadulle (tultu ovi) tai laiturille junaa odottamaan.
func _on_asema_exited(where: String) -> void:
	asema_int.leave()
	Sfx.play("door_close", -3.0)
	state = _asema_prev
	var vl: Node3D = mopo_trip.vaala
	_mopo_label.visible = true
	_compass.visible = true
	if where == "laituri":
		# Laiturille aina jalan: mopo jää aseman eteen parkkiin.
		mopo_trip.resume()
		walker_out.global_position = mopo_trip.to_global(vl.station_back + Vector3(0, 0.4, 0))
		walker_out.global_rotation.y = atan2(vl.station_back.x - vl.station_board.x, vl.station_back.z - vl.station_board.z) + mopo_trip.global_rotation.y
		walker_out.velocity = Vector3.ZERO
		walker_out.speed = 0.0
		walker_out.visible = true
		walker_out.process_mode = Node.PROCESS_MODE_INHERIT
		walker_out.controls_enabled = true
		walker_out.set_carrying(beers > 0)
		mopo_trip.set_on_foot(walker_out)
		_mopo_follow(walker_out)
		_mopo_dry = walker_out.global_position
		mopo_trip._resume_frame = Engine.get_process_frames()
		_show_message("Laiturilla. Täältä ei lähde enää junia.", 3.0)
	else:
		_mopo_resume()
		mopo_trip._resume_frame = Engine.get_process_frames()


## Lähtevien junien taulu odotussalissa.
func _asema_board() -> String:
	return "LÄHTEVÄT JUNAT\nEi vuoroja\nRaide 1"  # Saloisiin ei kulje junaa


func _on_asema_acted(kind: String) -> void:
	match kind:
		"taulu":
			_show_message("Taulussa ei ole lähteviä vuoroja.", 3.0)
		"automaatti":
			if money < 1.0:
				_show_message("Automaatti haluaa euron. Ei ole.", 2.0)
				return
			money -= 1.0
			Sfx.play("coin", -6.0)
			_coffee()
			_show_message("Automaattikahvi: haaleaa ja pahaa, mutta herättää.", 2.5)
		_:
			if not kind.begins_with("hlo"):
				return
			_asema_npc = int(kind.substr(3))
			var items := _asema_drinks()
			if items.is_empty():
				asema_int.no_drink(_asema_npc)
				return
			asema_int.beg(_asema_npc)
			asema_int.walker.controls_enabled = false
			_interior_busy(true)
			_menu_mode = "asema"
			_item_menu.open(items, "Anna hörppy: %s" % StationInterior.PEOPLE[_asema_npc].name)


func _asema_drinks() -> Array:
	var items: Array = []
	if beers > 0:
		items.append(["kalja", "Kalja (%d)" % beers])
	if viina_pullot > 0:
		items.append(["viina", "Huikka Koskenkorvaa (%d pulloa)" % viina_pullot])
	if pontikka > 0:
		items.append(["pontikka", "Huikka pontikkaa (%d pulloa)" % pontikka])
	return items


## Juoma juopolle tai narkkarille: ensimmäisestä hörpystä kätkön paikka ja merkki kartalle, sitten pelkkä kiitos.
func _on_asema_give(id: String) -> void:
	_menu_mode = "give"
	_interior_busy(false)
	asema_int.walker.controls_enabled = true
	match id:
		"kalja":
			beers -= 1
			player.set_carrying(beers > 0)
			asema_int.walker.set_carrying(beers > 0)
		"viina":
			viina_pullot -= 1  # pullo menee kiertoon eikä palaa
		"pontikka":
			pontikka -= 1
	Sfx.play("glass", -6.0, 1.1)
	tilat.first("asema_horppy", 0.1)
	if asema_katkot.get(_asema_town, 0) == 0 and _cache_pos(_asema_town) != Vector3.INF:
		asema_katkot[_asema_town] = 1
		asema_int.thank(_asema_npc, _cache_where(_asema_town))
		Sfx.play("win_small", -6.0)
		_show_message("Rahakätkön paikka merkitty karttaan (%s). Ratapölkkypino radan varressa, %s." % [
			Settings.action_key("map"), _dist_text(_cache_station(_asema_town), _cache_pos(_asema_town))], 4.5)
		_save_game()
	else:
		asema_int.thank(_asema_npc, "")
		tilat.add("moraali", 0.05)
		_show_message("%s kiittää hörpystä.%s" % [StationInterior.PEOPLE[_asema_npc].name,
			" Kätkö on jo kerrottu." if asema_katkot.get(_asema_town, 0) == 1 else ""], 2.5)


var helena_vaalassa := false  # Vaalaan ajettu junan erikoiskohtauksella (kossut naisille): Helena bikineissä Uiton saunalla Santun sijaan
## Huijauskoodi: "vaala" ulkona (Saloisissa, mökillä tai Vaalan matkalla) vie Vaalaan Gasthausin pihaan kuin yön
## jälkeen: päivä vaihtuu kuten Gasthausissa nukkuessa (ilmaiseksi) ja mopo odottaa pihassa.
const CHEAT_VAALA := "vaala"
## Huijauskoodi: "rahaa" missä tahansa antaa 20 €.
const CHEAT_RAHAA := "rahaa"
const CHEAT_RAHAA_EUR := 20.0
var _cheat_buf := ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo and event.unicode > 0):
		return
	_cheat_buf = (_cheat_buf + char(event.unicode).to_lower()).right(maxi(CHEAT_VAALA.length(), CHEAT_RAHAA.length()))
	if _cheat_buf.ends_with(CHEAT_VAALA):
		_cheat_buf = ""
		_cheat_vaala.call_deferred()
	elif _cheat_buf.ends_with(CHEAT_RAHAA):
		_cheat_buf = ""
		_cheat_rahaa.call_deferred()


func _cheat_rahaa() -> void:
	await get_tree().process_frame
	if _inventory.visible:
		_inventory.toggle()  # koodin I ei kirjoita, mutta varmuuden vuoksi kuten muissa koodeissa
	money += CHEAT_RAHAA_EUR
	Sfx.play("coin", -4.0)
	_show_message("Taskusta löytyi kaksikymppinen! +%s €. Rahaa %s €." % [_eur(CHEAT_RAHAA_EUR), _eur(money)], 2.5)


func _cheat_vaala() -> void:
	await get_tree().process_frame
	if _inventory.visible:
		_inventory.toggle()
	if cutscene.busy or _talk_box.is_open():
		return
	if state != "ulkona":
		return  # sisätiloissa (myös Vaalan Siitari, kaupat ja lava)
	if not _in_vaala and player == bike:
		_place_on_foot(bike.global_position + bike.global_transform.basis.x * 1.1)  # pyörä jää Saloisiin
	_gasthaus_morning("Heräsit Vaalan Gasthausista. Miten tänne tultiin? Lakanat oli puhtaat ja aamukahvi kuului hintaan.\n",
		"VAALA! Huomenta Gasthausista, mopo odottaa pihassa. Paapeliin on n. 11 km.")


var _raahe_fare := 0.0  # Raahen reissun taksimaksu (meno-paluu); -1 = rekkakyyti


var _raahe_hop := HOP_RAAHE


func _taxi_trip(escape := false) -> void:
	var offer := Retket.raahe_tarjous(false)
	var fare: float = offer.hinta
	_raahe_hop = offer.hop_min
	state = "cutscene"
	player.controls_enabled = false
	player.speed = 0.0
	_hud.visible = false
	var before := money
	money = maxf(0.0, money - fare) if escape else money - fare  # paossa kuski ottaa mitä on
	_raahe_fare = before - money
	Sfx.play("door_close", -3.0)
	cutscene.taxi_to_raahe(_enter_raahe)


# --- Retket (retket.gd): valikkomatka kohteeseen ja takaisin lähtöpaikkaan ------------------------------------
## Taksilla maksetaan meno-paluu lähtiessä, kello siirtyy matkan keston (hop_min) verran sekä menossa että tullessa
## ja paluu on samaan paikkaan, josta lähdettiin (päivä ei vaihdu). Kohde on taskukohtaus (retki_*.gd).
const KALALUPA_PRICE := 8.0
var kalalupa := false  # Teeriniemen leirintäalueen kalalupa ostettu (tallentuu)
var _retki_id := ""
var _retki_from := Vector3.ZERO  # lähtöpaikka (maailmankoordinaatit), jonne palataan
var _retki_fare := 0.0
var _retki_hop := 0.0   # matkan kesto lähtöpaikasta (suuntaansa)
var _retki_vaala := false  # lähtö Vaalan taksitolpalta (mopomatkan maailma): paluu samaan paikkaan jalan


func _taxi_retki(id: String) -> void:
	var r: Dictionary = Retket.LISTA[id]
	var offer := Retket.tarjous(id, _in_vaala)
	if money < offer.hinta:
		_show_message("Kuski: \"%s € tai ei mitään.\"" % _eur(offer.hinta), 3.0)
		return
	money -= offer.hinta
	_retki_id = id
	_retki_fare = offer.hinta
	_retki_hop = offer.hop_min
	_retki_vaala = _in_vaala
	_act_begin("cutscene")  # mopo parkkiin, jalan; paluu samaan paikkaan (_retki_return)
	_retki_from = walker_out.global_position
	Sfx.play("door_close", -3.0)
	cutscene.taxi_ride(r.otsikko, r.sub, r.lines, _enter_retki.bind(id))


func _enter_retki(id: String) -> void:
	var r: Dictionary = Retket.LISTA[id]
	_retki_id = id
	if _retki_hop <= 0.0:
		_retki_hop = r.hop_min
	_advance_clock(_retki_hop)
	state = "in_retki"
	_hud.visible = true
	_retki_close()
	retki_int = r.tasku.new()
	retki_int.position = RETKI_INT_POS
	add_child(retki_int)
	retki_int.exited.connect(_on_retki_exited)
	retki_int.acted.connect(_on_retki_acted)
	tilat.first("retki_" + id, 0.4)
	if "legenda" in retki_int:
		retki_int.legenda = {"rojuniemi": peruskivi, "manamansalo": manamansalo, "wanharaahe": wanharaahe, "paltaniemi": kuvakirkko, "tietokonemuseo": tietokonemuseo, "vanhaherra": vanhaherra, "kuhmo": karhut, "hiidenportti": hiidenportti, "pyhakoski": pyhakoski, "kajaani": messenius, "kalajoki": kalajoki, "raate": raate}.get(id, pakkahuone)
	if id == "kalajoki":
		retki_int.set_juhannus(_juhannus())
	retki_int.enter()
	_show_message(r.perilla, 3.5)


## Kohtaus pois muistista (poistuessa ja sammuessa).
func _retki_close() -> void:
	if retki_int == null:
		return
	retki_int.leave()
	retki_int.queue_free()
	retki_int = null


func _on_retki_exited() -> void:
	if state != "in_retki":
		return
	_retki_close()
	Sfx.play("door_close", -3.0)
	state = "cutscene"
	_hud.visible = false
	cutscene.taxi_ride("TAKAISIN", "Taksi vie takaisin lähtöpaikkaan. Paluu oli jo maksettu.", Cutscene.TAXI_HOME_LINES, _retki_return)


## Paluu lähtöpaikkaan (ruutu vielä pimeänä): kello siirtyy takaisintulon verran, ohjaus takaisin.
func _retki_return() -> void:
	_advance_clock(_retki_hop)
	_retki_hop = 0.0
	if _retki_vaala:
		_retki_vaala = false
		walker_out.global_position = _retki_from
		walker_out.velocity = Vector3.ZERO
		_act_end()  # takaisin Vaalan tolpalle jalan (mopo parkissa)
		_retki_id = ""
		_save_game()
		return
	state = "ulkona"
	player.global_position = _retki_from
	player.activate_camera()
	player.controls_enabled = true
	_hud.visible = true
	_retki_id = ""
	_save_game()


func _on_retki_acted(kind: String) -> void:
	if _retki_id == "paltaniemi":
		_kuvakirkko_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "kuhmo":
		_karhut_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "raate":
		_raate_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "kalajoki":
		_kalajoki_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "kajaani":
		_messenius_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "pyhakoski":
		_pyhakoski_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "hiidenportti":
		_hiidenportti_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "vanhaherra":
		_vanhaherra_acted(kind)
		retki_int.block_interact()
		return
	if _retki_id == "wanharaahe":
		_wanharaahe_acted(kind)
		retki_int.block_interact()
		return
	match kind:
		"kyltti", "kivi":
			if _retki_id == "rojuniemi":
				_peruskivi_acted(kind)
			elif kind == "kyltti":
				_hanhikivi_kyltti()
			else:
				_hanhikivi_kivi()
			retki_int.block_interact()
		"kuraattori", "kirja", "veistos", "luukku":
			_pakkahuone_acted(kind)
			retki_int.block_interact()
		"vartija", "laatta":
			_peruskivi_acted(kind)
			retki_int.block_interact()
		"opas", "infotaulu", "jaanteet":
			_manamansalo_acted(kind)
			retki_int.block_interact()
		"tiski":
			_talk_open("leirintaalue", null, "Päivää! Kalalupaa vai vain katselemassa?")
		"lampi":
			if not kalalupa:
				retki_int.say("Kalalupa pitää ostaa tiskiltä ennen kuin heität.")
				_show_message("Ei lupaa: ostetaan tiskiltä (%s €)." % _eur(KALALUPA_PRICE), 3.0)
				retki_int.block_interact()
			else:
				_start_lampi_fishing()


func _talk_leirintaalue(id: String) -> void:
	match id:
		"lupa":
			money -= KALALUPA_PRICE
			kalalupa = true
			Sfx.play("coin", -4.0)
			tilat.first("kalalupa", 0.3)
			_talk_box.reply("Tässä lupa. Vuokraonki ja kahdeksan matoa kuuluu hintaan. Lammelle vaan, ja saalis omaksi.",
				_talk_options(), "Kalalupa ostettu. Rahaa %s €." % _eur(money))
		"lampi_kysy":
			_talk_box.reply(["Lampeen istutetaan kirjolohta ja taimenta joka kevät. Ne syö kuin nälkäinen.",
				"Kirjolohi on vaaleanpunaraitainen, taimen ruskea ja punapilkkuinen. Taimen vetää kovempaa.",
				"Muuta ei saa onkia kuin tuolta penkalta. Ruovikossa ei ole mitään."].pick_random(), _talk_options(), "Rahaa %s €." % _eur(money))


## Lammen onkiminen: shore_fish_game.gd tilassa `stocked` (istutettu kala, nopeat tärpit), vedenpinta taskukohtauksesta.
func _start_lampi_fishing() -> void:
	var rt := retki_int
	rt.busy = true
	rt.walker.controls_enabled = false
	rt.walker.visible = false
	state = "minigame"
	_hud.visible = false
	_hint.text = ""
	var g := ShoreFishGame.new()
	g.gear = "onki"
	g.stocked = true
	g.place = "Teeriniemen lammen"
	g.spot = rt.fish_spot()
	g.dir = rt.fish_dir()
	g.surface_y = rt.water_y()
	g.water = func(p: Vector3) -> bool: return is_instance_valid(rt) and rt.is_water(p)
	g.worms = 8  # kuuluu lupaan, ei kulu omista madoista
	g.drunk = _hand_shake()
	g.finished.connect(func(got: Array) -> void:
		if state == "minigame" and retki_int == rt:
			state = "in_retki"
			_hud.visible = true
			rt.walker.visible = true
			rt.walker.activate()
			rt.busy = false
			rt.block_interact()
		if not got.is_empty():
			tilat.first("lampi_saalis", 0.2)  # päiväkirjan Teeriniemen kalalampi valmis
		_after_fishing(got))
	add_child(g)


## Raahessa: Kapteenin Kulma ja Kellari (raahe_interior.gd). Ulko-ovelta taksi kotiin ja uusi päivä.
func _enter_raahe() -> void:
	_advance_clock(_raahe_hop)
	_raahe_hop = HOP_RAAHE
	state = "in_raahe"
	_hud.visible = true
	# Päivi tulee etsimään joka toinen kerta, kun pelaaja on viihtynyt hetken (aika s, < 0 = ei tule).
	_raahe = {"won": -1, "paid": 0.0, "quiz": -1, "karaoke": -1.0, "caught": false,
		"paivi_t": randf_range(40.0, 90.0) if randf() < 0.5 else -1.0}
	tilat.first("raahe", 0.5)
	_own_drink_warned = false
	_ensure_raahe()
	raahe_int.kapteeni_vihje = hanhikivi.heard and not hanhikivi.kapteeni
	raahe_int.enter()
	_show_message("Kapteenin Kulma, Kirkkokatu 32, Raahe. Kellarissa karaoke, iltaisin visa ja Tero odottaa kädenvääntöä.", 4.0)


func _on_raahe_exited() -> void:
	if state != "in_raahe":
		return  # jo lähdössä (Päivi löysi ja ovi samaan aikaan)
	raahe_int.leave()
	Sfx.play("door_close", -3.0)
	state = "cutscene"
	_hud.visible = false
	var won: int = _raahe.won
	mielihyva = clampf(mielihyva + (35.0 if won == 1 else 20.0) - (15.0 if _raahe.caught else 0.0), 0.0, 100.0)
	_no_allowance = true
	var parts := PackedStringArray()
	if won == 1:
		parts.append("Voitit kädenväännön, Tero tarjosi.")
	elif won == 0:
		parts.append("Hävisit kädenväännön ja tarjosit kierroksen (%s €)." % _eur(_raahe.paid))
	if _raahe.quiz >= 0:
		parts.append("Visassa %d/3 oikein." % _raahe.quiz)
	if _raahe.karaoke >= 0.0:
		parts.append("Karaoke Kellarissa %d %%." % roundi(_raahe.karaoke * 100.0))
	if _raahe.get("kicked", false):
		parts.append("Baarimikko heitti sinut ulos omien juomien takia.")
	if _raahe.caught:
		parts.append("Päivi löysi sinut baarista ja raahasi kotiin.")
	elif _raahe.get("paivi_came", false):
		parts.append("Päivi tuli etsimään, mutta livahdit taksiin.")
	if parts.is_empty():
		parts.append("Ilta Kapteenin Kulmassa.")
	var fare := "Rekkakyyti ilmaiseksi." if _raahe_fare < 0.0 else "Taksi %s €." % _eur(_raahe_fare)
	var stats := "%s %s\nMielihyvä %d · Maine %d" % [" ".join(parts), fare, roundi(mielihyva), roundi(maine)]
	_day_end = "raahe"
	cutscene.taxi_home(_koti_spawn(), stats, func() -> void:
		_new_day(_koti_spawn(), false, "Pää on kipeä Raahen reissusta.\n"))


## Päivi löysi: ilta loppuu, stressi ja moraali kärsivät, kotimatkalla kuunnellaan saarnaa.
func _on_raahe_paivi_caught() -> void:
	_raahe.caught = true
	tilat.add("stressi", -0.3)
	tilat.add("moraali", -0.2)
	maine = clampf(maine - 10.0, 0.0, 100.0)
	Sfx.play("lose", -4.0)
	raahe_int.walker.controls_enabled = false
	_show_message("Päivi löysi sinut! \"Täällähän sää oot! Kotiin, heti!\" Ruukin porukka nauraa.", 3.0)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if state == "in_raahe":
			_on_raahe_exited())


func _on_raahe_acted(kind: String) -> void:
	match kind:
		"kapteeni":
			_hanhikivi_kapteeni()
		"tiski":
			_talk_open("raahe", null, "Mitäs laitetaan?")
		"tero":
			_raahe_wrestle()
		"visa":
			if _raahe.quiz >= 0:
				_quiz.clear()
				_talk_open("visa", null, "Tämän illan visa on jo räknätty. Tuu huomenna uudestaan!")
				return
			_quiz.clear()
			var pool := RAAHE_QUIZ.duplicate()
			pool.shuffle()
			for q in pool.slice(0, 3):
				var opts: Array = (q[1] as Array).duplicate()
				opts.shuffle()
				_quiz.append([q[0], opts, q[1][0]])
			_quiz_i = 0
			_quiz_right = 0
			_talk_open("visa", null, "Illan visa! Kolme kysymystä Raahesta. Kaikki oikein, niin visajuoma on talon.\n\n"
				+ _quiz_question())
		"karaoke":
			if money < RAAHE_KARAOKE_PRICE:
				_show_message("Karaoke maksaa %s €. Rahat ei riitä." % _eur(RAAHE_KARAOKE_PRICE), 2.5)
				return
			money -= RAAHE_KARAOKE_PRICE
			_raahe_karaoke()


## Kädenvääntö Teron kanssa (bar_game.gd) ruukin porukan pöydässä; häviäjä tarjoaa kierroksen.
func _raahe_wrestle() -> void:
	raahe_int.busy = true
	raahe_int.walker.controls_enabled = false
	_hud.visible = false
	var bar := BarGame.new()
	bar.position = BAR_POS
	add_child(bar)
	bar.finished.connect(func(won: bool) -> void:
		bar.queue_free()
		_hud.visible = true
		raahe_int.busy = false
		raahe_int.walker.controls_enabled = true
		raahe_int.walker.activate()
		raahe_int.block_interact()
		if won:
			tilat.first("tero_voitto", 0.3)
		if _raahe.won < 0:
			tilat.add("moraali", 0.2 if won else -0.1)
			maine = clampf(maine + (15.0 if won else -5.0), 0.0, 100.0)
		_raahe.won = 1 if won else 0
		if won:
			raahe_int.tero_say("Perkele, sää oot vahva! Skooli, mää tarjoan.")
			tilat.add("humala", 0.14)
			_show_message("Voitit Teron! Ruukin porukka hakkaa pöytää. Tero tarjoaa tuopin.", 3.5)
		else:
			var paid := minf(BAR_ROUND, money)
			money -= paid
			_raahe.paid += paid
			tilat.add("humala", 0.14)
			raahe_int.tero_say("Heh. Masuunilla nostellaan isompia. Sää tarjoot.")
			_show_message("Hävisit. Tarjosit ruukin porukalle kierroksen (%s €)." % _eur(paid), 3.5))


func _quiz_question() -> String:
	return "Kysymys %d/3: %s" % [_quiz_i + 1, _quiz[_quiz_i][0]]


## Visan vastaus keskusteluikkunassa: oikein/väärin, seuraava kysymys tai tulos.
func _quiz_answer(k: int) -> void:
	var q: Array = _quiz[_quiz_i]
	var pick: String = q[1][k]
	var res := ""
	if pick == q[2]:
		_quiz_right += 1
		Sfx.play("win_small", -8.0)
		res = "Oikein! %s" % q[2]
	else:
		Sfx.play("lose", -10.0)
		res = "Väärin! Oikea vastaus: %s" % q[2]
	if not res.right(1) in [".", "!", "?"]:
		res += "."
	_quiz_i += 1
	if _quiz_i < _quiz.size():
		_talk_box.reply(res + "\n\n" + _quiz_question(), _talk_options())
		return
	_raahe.quiz = _quiz_right
	_quiz.clear()
	tilat.first("pubivisa", 0.3)
	tilat.add("keskittyminen", 0.05 * _quiz_right)
	if _quiz_right == 3:
		tilat.first("pubivisa_kaikki", 0.2)
		tilat.add("moraali", 0.2)
		tilat.add("humala", 0.14)
		_talk_box.reply(res + " Kaikki oikein! Visajuoma talon piikkiin.", _talk_options(),
			"Visa 3/3! Ruukin porukka: \"Saloisista ja tietää Raahen!\"")
	else:
		_talk_box.reply(res + " Huomenna uudestaan!", _talk_options(), "Visa %d/3." % _quiz_right)


## Karaoke Kapteenin Kellarissa: "Ruukin valot".
func _raahe_karaoke() -> void:
	raahe_int.to_stage()
	_hud.visible = false
	var game := KaraokeGame.new()
	game.song = KaraokeGame.SONG_RAAHE
	game.menu_titles = KaraokeGame.menu_for("Ruukin valot")
	game.drunk = _hand_shake()
	game.line.connect(raahe_int.set_screen)
	game.finished.connect(func(score: float) -> void:
		game.queue_free()
		_hud.visible = true
		if game.cancelled:
			raahe_int.from_stage(false, true)
			money += RAAHE_KARAOKE_PRICE
			_show_message("Et valinnutkaan kappaletta. Rahat takaisin.", 2.5)
			return
		raahe_int.from_stage(score >= 0.5)
		_raahe.karaoke = maxf(_raahe.karaoke, score)
		tilat.first("karaoke_raahe", 0.3)
		var pct := roundi(score * 100.0)
		if score >= KARAOKE_RAIKUU:
			_ending("karaoke")
			Sfx.play("win", -4.0)
			tilat.add("moraali", 0.25)
			mielihyva = clampf(mielihyva + 10.0, 0.0, 100.0)
			_show_message("Karaoke %d %%: Kellari raikuu! \"Skooli laulajalle!\"" % pct, 3.5)
		elif score >= KARAOKE_KELPO:
			Sfx.play("win_small", -6.0)
			tilat.add("moraali", 0.1)
			_show_message("Karaoke %d %%: kelpo veto. Joku ruukkilainen taputti." % pct, 3.0)
		else:
			Sfx.play("lose", -6.0)
			tilat.add("moraali", -0.1)
			_show_message("Karaoke %d %%: nuotin vierestä. Kellarissa ei räknätä, mutta kuultiin kyllä." % pct, 3.5))
	add_child(game)


## Juoma Kapteenin Kulman tiskiltä: palauttaa [baarimikon repliikki, inforivi].
func _on_raahe(id: String) -> Array:
	var m: Array = RAAHE_MENU[id]
	if money < m[1]:
		return ["Rahat ei riitä.", "Rahaa %s €." % _eur(money)]
	money -= m[1]
	if id == "kahvi":
		_coffee()
	tilat.add("humala", m[2])
	tilat.add("stressi", m[3])
	tilat.add("moraali", m[4])
	Sfx.play("glass" if m[2] > 0.0 else "pickup", -6.0, 0.9)
	tilat.first("raahe_" + id, 0.1)
	return [RAAHE_LINES.pick_random(), "%s, −%s €." % [m[0], _eur(m[1])]]


## Puhevihje hahmolle (talk_prompt.gd) ja E avaa keskustelun. Vihjeriville jää välilyönti, joka estää muut vihjeet
## (vanha vihjerivi ei näy, puhevihje on sen paikalla). on_foot = false: kehotus nousta pyörän selästä.
func _talk_hint(who: String, node: Node3D, on_foot := true) -> void:
	_hint.text = " "
	var nm: String = TALKERS[who][0]
	if not on_foot:
		_talk_prompt.show_for(node, Settings.action_key("mount"), "Nouse pyörältä", nm, TALKERS[who][1], "jutellaksesi")
		return
	var can: Array = _talk_options(who).filter(func(o: Dictionary) -> bool:
		return o.enabled and not o.id in ["juttu", "lopeta"])
	var sub := " · ".join(can.slice(0, 2).map(func(o: Dictionary) -> String: return String(o.text).get_slice(" (", 0)))
	if can.size() > 2:
		sub += " …"
	var hot := can.any(func(o: Dictionary) -> bool: return o.get("hot", false))
	_talk_prompt.show_for(node, Settings.action_key("interact"), "Puhu", nm, TALKERS[who][1], sub, hot)
	if Input.is_action_just_pressed("interact") and Engine.get_process_frames() != _talk_end_frame \
			and not (_active_walker().has_method("is_stunned") and _active_walker().is_stunned()):
		_talk_open(who, node)


## Baarien puhuttavat pisteet (tiski, visa, Sinikka): puhevihje vihjerivin tilalle. E:n käsittelee sisätila itse
## (acted-signaali), joka avaa keskustelun.
func _bar_prompt(bar: Node, talkers: Dictionary) -> void:
	if bar.busy or _talk_box.is_open() or not talkers.has(bar.spot):
		return
	var who: String = talkers[bar.spot]
	var sub: String = {"raahe": "Juomat ja kahvit", "siitari": "Juomat ja kahvit", "visa": "Illan pubivisa",
		"vastaanotto": "Huoneet · Meteli", "dingo": "Nimmari · Huikka · Telkkari", "apteekki": "Käsikauppa · Reseptit"}.get(who, "Tanssi · Tarjoa lonkero")
	_hint.text = " "
	_talk_prompt.show_for(null, Settings.action_key("interact"), "Puhu", TALKERS[who][0], TALKERS[who][1], sub)


func _talk_state_kind() -> String:
	return "ulko" if state == "ulkona" else state


## Avaa keskustelun: ohjattava hahmo pysähtyy, sisätilan toimintopisteet ja hahmon omat repliikit tauolle.
func _talk_open(who: String, node: Node3D, hello := "") -> void:
	_talk_who = who
	_mopo_menu(true)  # Vaalan ovikeskustelu: valinnan E ei saa avata ovea (ja keskustelua) uudelleen
	if who in ["pekka", "arto", "sinikka"]:
		tilat.first(who, 0.0)  # naapuri tavattu: kartan laskuri ja tehtävien ehdot (first:sinikka)
	elif who == "santtu":
		tilat.first("santtu")  # luku 2 alkaa Santun tapaamisesta, valitsipa mitä tahansa
	elif who.begins_with("kolmio_"):
		tilat.first("kolmio_tavattu_" + who.substr(7), 0.0)  # kolmiomittaus päiväkirjaan (quests.gd SIDE)
	_talk_node = node
	_talk_kind = _talk_state_kind()
	var w := _active_walker()
	w.controls_enabled = false
	if "speed" in w:
		w.speed = 0.0
	_interior_busy(true)
	if node != null and "quiet" in node:
		node.quiet = true
		node.say("")
	CamCtl.free_mouse = true
	_msg.text = ""
	_msg_time = 0.0
	if hello == "":
		hello = _talk_hello(who)
	_talk_box.open(TALKERS[who][0], TALKERS[who][1], hello, _talk_options(), _talk_open_info(who))
	# Päivi huomaa, jos juttelet Sinikan kanssa hänen lähellään.


## Santtu lavalle: kun päivän hommat on tehty, Santtu ehdottaa lavaa; suostuttua hän hyppää mopon taakse seuraavalla
## mopomatkalla mökiltä ja tanssii lavalla mukana. Matkan lopuksi (mökille, uusi päivä) hän palaa kannolleen.
var _santtu_lava_day := -1
var _santtu_riding := false
const SANTTU_LAVA_HELLO := "Hommat on tehty! Lähetäänkö illalla Oulujärven lavalle? Humppaveikot soittaa, ja diskopuolella on nuorisoa. Mää hyppään mopon taakse."


## Luku 2: Santun hommat alkavat vasta mökkiyön jälkeen. Siihen asti Santtu kertoo yöpymisestä, ei anna hommavihjettä.
const SANTTU_FIRST_DAY := "Tervetuloa Paapeliin! Jää yöksi, niin aamulla on pihahommia. Kirjoitan listan lappuun."


func _santtu_hommat_later(who: String) -> bool:
	if who != "santtu" or hommat == null or hommat.active:
		return false
	var a: Array = quests.active_step(tilat.firsts, quest_flag)
	return not a.is_empty() and a[1].id == "hommat"


func _santtu_offers_lava() -> bool:
	return hommat.active and hommat.all_done() and _santtu_lava_day != day and not _santtu_riding


func _talk_hello(who: String) -> String:
	for r in rikos:
		var rh: String = r.hello(who)
		if rh != "":
			return rh
	if _santtu_hommat_later(who):
		return SANTTU_FIRST_DAY
	if who == "santtu" and _santtu_offers_lava():
		return SANTTU_LAVA_HELLO
	return TALK_HELLO[who].pick_random() if TALK_HELLO.has(who) else ""


func _talk_open_info(who: String) -> String:
	match who:
		"santtu":
			if hommat.active:
				return "Santun hermot: %s %s" % [hommat.bar(), hommat.mood()]
		"kauppias":
			return interior.price_note()
		"apteekki":
			return "Rahaa %s €. Reseptejä %d." % [_eur(money), reseptit]
		"apteekki_taka", "apteekki_hoitaja":
			return "Rahaa %s €. Hinnat x10, ei reseptiä." % _eur(money)
		"raahe", "siitari", "zabuki", "gasthaus", "kauppa_auto", "leirintaalue", "kaukalo_teinit", "laavu_teinit":
			return "Rahaa %s €." % _eur(money)
		"mopopojat":
			return "Rahaa %s €. Kisoja voitettu %d." % [_eur(money), _race_wins]
		"nuoret":
			return "Lavalta kuuluu humppa aidan yli. Kaljoja mukana %d." % beers
	return ""


## Keskustelu katkeaa, jos tilanne muuttuu (välianimaatio, tila vaihtui, hahmo meni piiloon tai liian kauas).
func _talk_watch() -> void:
	var stop: bool = cutscene.busy or _talk_state_kind() != _talk_kind
	if not stop and _talk_node != null:
		if not is_instance_valid(_talk_node) or not _talk_node.visible or ("hiding" in _talk_node and _talk_node.hiding):
			stop = true
		else:
			var p := _active_walker().global_position
			var q := _talk_node.global_position
			stop = Vector2(p.x - q.x, p.z - q.z).length() > 7.0
	if stop:
		_talk_box.close()


func _talk_end() -> void:
	_talk_end_frame = Engine.get_process_frames()
	if _talk_who == "apteekki_taka":
		_taka_hatch(false)
		Sfx.play("door_close", -4.0)
	elif _talk_who == "apteekki_hoitaja":
		Sfx.play("door_close", -4.0)
	_mopo_menu(false)
	CamCtl.free_mouse = false
	if is_instance_valid(_talk_node) and "quiet" in _talk_node:
		_talk_node.quiet = false
	# Ohjaus takaisin vain, jos ollaan yhä samassa tilanteessa (välianimaatio tai tilan vaihto hoitaa omansa).
	if not cutscene.busy and _talk_state_kind() == _talk_kind:
		_active_walker().controls_enabled = true
		_interior_busy(false)
		if state == "in_raahe":
			raahe_int.block_interact()
		elif state == "in_siitari":
			siitari_int.block_interact()
		elif state == "in_apteekki":
			apteekki_int.block_interact()
		elif state == "in_retki":
			retki_int.block_interact()
	if _talk_who == "poliisi" and _ratsia_stage in ["puhallus", "tulos"]:
		# Ikkuna suljettiin kesken (Esc): puhaltamatta ei lähdetä, tulos luetaan viestinä ja matka jatkuu.
		if _ratsia_stage == "puhallus":
			var r := _ratsia_blow(false)
			_show_message("Roivainen: \"%s\" %s" % [r[0], r[1]], 5.0)
		_ratsia_release.call_deferred()
	_talk_who = ""
	_talk_node = null


func _opt(id: String, text: String, ok := true, reason := "", hot := false) -> Dictionary:
	return {"id": id, "text": text, "enabled": ok, "reason": reason, "hot": hot}


func _goods_value(buyer: String) -> float:
	var sale := 0.0
	for k in bucket:
		if GOODS[k].buyer == buyer:
			sale += bucket[k] * GOODS[k].price
	return sale


## Hahmon kaikki asiat: tarina ja tehtävät ensin (hot = korostus puhevihjeessä), sitten kaupat ja palvelut, juttelu
## ja lopetus. Mahdottomat harmaana syyn kanssa.
func _talk_options(who := "") -> Array:
	if who == "":
		who = _talk_who
	var o: Array = []
	var chat := true
	match who:
		"santtu":
			if _santtu_offers_lava():
				o.append(_opt("lava", "Lähdetään lavalle! (Santtu mopon taakse)", true, "", true))
			if _carry == "kahvi":
				o.append(_opt("kahvi", "Anna kahvit", true, "", true))
			if hommat.active:
				o.append(_opt("hommat", "Mitä hommia vielä on?"))
				if not hommat.beer_used and not hommat.beer_tasks().is_empty():
					var drinks := [["kalja", "Tarjoa kalja", beers], ["pontikka", "Tarjoa Korpi-Kallen pontikkaa", pontikka],
						["viina", "Tarjoa kätköviinaa", viina_pullot]]
					var any := false
					for d in drinks:
						if d[2] > 0:
							o.append(_opt(d[0], "%s (Santtu tekee yhden homman)" % d[1]))
							any = true
					if not any:
						o.append(_opt("kalja", "Tarjoa juotavaa (Santtu tekee yhden homman)", false,
							"ei kaljaa, pontikkaa eikä viinaa"))
			if not mokki_forage_revealed:
				o.append(_opt("marjat", "Missä täällä on marja- ja sienipaikat?"))
			if bitten:
				o.append(_opt("haava", "Hoida mun haava"))
		"kalle":
			var why := ""
			if _kalle_sold >= PONTIKKA_DAY:
				why = "tänään ei enää"
			elif money < PONTIKKA_PRICE:
				why = "rahat ei riitä"
			o.append(_opt("pontikka", "Osta pullo pontikkaa (%s €)" % _eur(PONTIKKA_PRICE), why == "", why))
			if not has_korpihiiva and not mwine_locked:
				o.append(_opt("hiiva", "Osta korpihiivaa (%s €, viini viidessä päivässä)" % _eur(KORPIHIIVA_PRICE),
					money >= KORPIHIIVA_PRICE, "rahat ei riitä"))
		"taksi":
			chat = false
			# Hinta ja kesto lähtöpaikan mukaan: Vaalan tolpalta kaikki Raahen seudun kohteet ovat pitkän matkan päässä.
			if not _in_vaala:  # Vaalan tolpalta vain retket
				var raahe_offer := Retket.raahe_tarjous(false)
				var raahe_hop: float = raahe_offer.hop_min
				var raahe_fare: float = raahe_offer.hinta
				var shut := closed_text("raahe", fposmod(clock_min + raahe_hop, 1440.0))
				o.append(_opt("raahe", "Raahen baariin (%s €, meno-paluu)%s" % [_eur(raahe_fare), _late_note(raahe_hop)], money >= raahe_fare and shut == "",
					"baari on kiinni perillä, aukeaa klo %d" % int(OPEN_HOURS.raahe.x / 60.0) if shut != "" else "rahat ei riitä"))
			for rid in Retket.lahdosta("taksi"):
				var r: Dictionary = Retket.LISTA[rid]
				var offer := Retket.tarjous(rid, _in_vaala)
				o.append(_opt("retki_" + rid, "%s (%s €, meno-paluu)%s" % [r.nimi, _eur(offer.hinta), _late_note(offer.hop_min)], money >= offer.hinta, "rahat ei riitä"))
			if not pakkahuone.heard:
				o.append(_opt("pakkahuone_kerro", "Mikä se Pakkahuone oikein on?", true, "", true))
			if not peruskivi.heard:
				o.append(_opt("peruskivi_kerro", "Mikä se Rautaruukin peruskivi oikein on?", true, "", true))
			if not manamansalo.heard:
				o.append(_opt("manamansalo_kerro", "Mikä se Manamansalon kuolemansaari oikein on?", true, "", true))
			if not hanhikivi.heard:
				o.append(_opt("hanhikivi_kerro", "Mikä se Hanhikivi oikein on?", true, "", true))
			if not "matkaopas" in tilat.firsts:
				o.append(_opt("matkaopas", "Onko sulla mitään esitettä näistä retkipaikoista?", true, "", true))
		"leirintaalue":
			chat = false
			o.append(_opt("lupa", "Osta kalalupa (%s €): vuokraonki ja 8 matoa mukana" % _eur(KALALUPA_PRICE), money >= KALALUPA_PRICE and not kalalupa,
				"lupa on jo ostettu" if kalalupa else "rahat ei riitä", not kalalupa))
			o.append(_opt("lampi_kysy", "Mitä lammessa on?"))
		"raahe", "siitari":
			var menu: Dictionary = RAAHE_MENU if who == "raahe" else SIITARI_MENU
			for id in menu:
				var m: Array = menu[id]
				o.append(_opt("juo_" + id, "%s (%s €)" % [m[0], _eur(m[1])], money >= m[1], "rahat ei riitä"))
		"visa":
			chat = false
			if _quiz_i < _quiz.size():
				var q: Array = _quiz[_quiz_i]
				for k in (q[1] as Array).size():
					o.append(_opt("visa_%d" % k, q[1][k]))
		"roivainen":
			if _tutka_stage == "pysaytys":
				chat = false
				var fine := _tutka_fine()
				o.append(_opt("sakko_maksa", "Maksa sakko (%s €)" % _eur(fine), true, "", true))
				o.append(_opt("sakko_selitys", "Mää vaan testasin, kulkeeko tää", true, "", true))
			elif _tutka_stage == "tulos":
				chat = false
				o.append(_opt("jatka", "Jatka matkaa", true, "", true))
		"janttu":
			var jalan := mopo_trip.on_foot != null  # ajaessa ei tarjota
			o.append(_opt("janttu_kalja", "Tarjoa kalja", jalan and beers > 0, "ei kaljaa mukana" if jalan else "ei ajaessa"))
			o.append(_opt("janttu_pontikka", "Tarjoa pontikkaa", jalan and pontikka > 0, "ei pontikkaa" if jalan else "ei ajaessa"))
			o.append(_opt("janttu_viina", "Tarjoa Koskenkorvaa", jalan and viina_pullot > 0, "ei viinaa" if jalan else "ei ajaessa"))
		"poliisi":
			chat = false
			if _ratsia_stage == "puhallus":
				o.append(_opt("puhalla", "Puhalla", true, "", true))
				o.append(_opt("selitys", "Mää en oo juonu ku yhen", true, "", true))
			else:
				o.append(_opt("jatka", "Jatka matkaa", true, "", true))
		"mopopojat":
			_teini_myynti_valinnat(o)
			o.append(_opt("kisa", "Kiihdytys Tunturi-Janin kanssa (panos %s €)" % _eur(RACE_BET), money >= RACE_BET, "rahat ei riitä", true))
			o.append(_opt("kisa_iso", "Kiihdytys Pakoputki-Peteä vastaan (panos %s €, viritetty mopo)" % _eur(RACE_BET_BIG),
				money >= RACE_BET_BIG, "rahat ei riitä", true))
		"nuoret":
			_nuoret_new_day()
			_teini_myynti_valinnat(o)
			o.append(_opt("huikka", "Ota huikka kossu-vissystä", _nuoret_huikat < NUORET_HUIKAT, "pullo on tyhjä"))
			o.append(_opt("tarjoa", "Tarjoa kalja porukalle", beers > 0, "ei kaljaa mukana"))
			if _nuoret_yard:
				var uinti_aika := _between(clock_min, Vector2(12 * 60, 18 * 60))
				o.append(_opt("uinti", "Haasta nuoret uimakilpailuun Oulujoelle (ponkkarilta, päivällä, kerran päivässä)", uinti_aika and _uinti_day != day,
					"uimakisat pidetään iltapäivällä 12–18" if not uinti_aika else "uit jo tänään", true))
				var tappelu_ok: bool = _between(clock_min, Vector2(20 * 60, 24 * 60)) and _lava_tappelu_day != day and tilat.value("humala") >= 0.0
				o.append(_opt("jarkkari", "Haasta lavan järkkäri tappelemaan pihalle (kerran päivässä, illalla)", tappelu_ok,
					"järkkäri on töissä vasta illalla 20–24" if not _between(clock_min, Vector2(20 * 60, 24 * 60)) else "tapeltu jo tänään"))
				if _between(clock_min, Vector2(18 * 60, 23 * 60)):
					o.append(_opt("purkka", "Osta portailla istuville lapsille uutta purukumia (%s €)" % _eur(1.5), money >= 1.5 and _purkka_day != day,
						"lapset on jo ostettu onnellisiksi tänään" if _purkka_day == day else "rahat ei riitä"))
				if not _kasetti:
					o.append(_opt("kasetti_aanita", "Äänitä oma kasetti radiosta (tyhjä kasetti 1 €, 20 min)", money >= 1.0, "rahat ei riitä"))
				else:
					o.append(_opt("kasetti_soita", "Laita oma kasetti soimaan teinien soittimeen", _kasetti_day != day, "kasetti on jo soinut tänään", true))
			if _nuoret_yard and _between(clock_min, Vector2(18 * 60, 23 * 60)) and "korkki" in tilat.firsts:
				o.append(_opt("korkkilapsy", "Korkkiläpsyä teinien kanssa (panos 3 tuplaa)", korkit.tuplat() >= 3 and _lapsy_day != day,
					"läpsit jo tänään" if _lapsy_day == day else "tarvitset 3 tuplakorkkia", true))
			if _nuoret_yard and _between(clock_min, Vector2(6 * 60, 11 * 60)):
				o.append(_opt("pullot", "Kerää tyhjät pullot ja tölkit aidan takaa (pantti)", _pullot_day != day, "keräsit jo tänään", true))
			if _nuoret_yard:
				var why := "sulla on jo leima kädessä" if _lava_pass_now() == "lippu" else ("teini ei anna enää" if _leima_day == day else "")
				o.append(_opt("leima", "Kopioi tuore leima teinin kädestä", why == "", why, true))
		"kauppa_auto":
			for k in KauppaAuto.MENU:
				var m: Array = KauppaAuto.MENU[k]
				var has: bool = {"makkara": has_sausage, "tikut": has_matches, "sokeri": has_sugar, "turbohiiva": has_turbo}.get(k, false)
				var why := "on jo mukana" if has else ("rahat ei riitä" if money < m[1] else "")
				o.append(_opt("auto_" + k, "%s (%s €)" % [m[0], _eur(m[1])], why == "", why))
		"vastaanotto":
			o.append(_opt("huone", "Saisiko huoneen yöksi?"))
			o.append(_opt("valita", "Huoneesta 12 kuuluu kauhea meteli"))
		"dingo":
			o.append(_opt("nimmari", "Pyydä nimikirjoitus", _dingo_nimmari_day != day, "jo pyydetty tänään", true))
			o.append(_opt("huikka", "Ota huikka bändin Koskenkorvasta", _dingo_huikat < DINGO_HUIKAT, "pullo on tyhjä"))
			o.append(_opt("telkkari", "Auta heittämään telkkari ikkunasta", _dingo_tv_day != day, "telkkari on jo pihalla"))
		"tyokkari":
			o.append(_opt("jonota", "Jonota virkailijalle (puoli tuntia)", _tyokkari_day != day, "kävit jo tänään", true))
			var duuni_aika := _between(clock_min, Vector2(8 * 60, 12 * 60))
			o.append(_opt("kesaduuni", "Kesäduuni voimayhtiöllä: rantojen siivous (4 h, 28 €)", duuni_aika and _kesaduuni_day != day,
				"hommia jaetaan aamulla 8–12" if not duuni_aika else "teit jo päivän työn", true))
		"apteekki":
			for id in APTEEKKI_MENU:
				var am: Array = APTEEKKI_MENU[id]
				var no_rx: bool = am[2] and reseptit <= 0
				o.append(_opt("osta_" + id, "%s (%s €)" % [am[0], _eur(am[1])], money >= am[1] and not no_rx, "ei reseptiä" if no_rx else "rahat ei riitä"))
		"apteekki_taka":
			for id in APTEEKKI_TAKA:
				var price: float = APTEEKKI_MENU[id][1] * APTEEKKI_TAKA_MULT
				o.append(_opt("osta_" + id, "%s (%s €)" % [APTEEKKI_MENU[id][0].trim_suffix(" ▲"), _eur(price)], money >= price, "rahat ei riitä"))
		"zabuki":
			for id in ZABUKI_MENU:
				var m: Array = ZABUKI_MENU[id]
				o.append(_opt("osta_" + id, "%s (%s €)" % [m[0], _eur(m[1])], money >= m[1], "rahat ei riitä"))
			var open_eve := _between(clock_min, Vector2(18 * 60, 23 * 60))
			o.append(_opt("hengaile", "Hengaile kioskin edessä (tunti, vain illalla)", open_eve and _hengailu_day != day,
				"kioskilla hengaillaan vasta illalla 18–23" if not open_eve else "hengailit jo tänään"))
		"gasthaus":
			for id in GASTHAUS_MENU:
				var gm: Array = GASTHAUS_MENU[id]
				o.append(_opt("ruoka_" + id, "%s (%s €)" % [gm[0], _eur(gm[1])], money >= gm[1], "rahat ei riitä"))
			o.append(_opt("yo", "Huone yöksi (%s €, päivä päättyy)" % _eur(GASTHAUS_PRICE), money >= GASTHAUS_PRICE,
				"rahat ei riitä", true))
		"siitari_sinikka":
			o.append(_opt("tanssi", "Tanssitaanko?"))
			var price: float = SIITARI_MENU.lonkero[1]
			o.append(_opt("drinkki", "Tarjoa lonkero (%s €)" % _eur(price), money >= price, "rahat ei riitä"))
		"kauppias":
			chat = false
			if not interior.has_paid and interior.at_till:
				var total: float = interior.till_total()
				o.append(_opt("maksa", "Maksa %s €" % _eur(total), interior.can_pay(),
					"%s € puuttuu" % _eur(total - interior.money)))
				if not interior.can_pay() and interior.own_items():
					o.append(_opt("jata", "Jätä omat ostokset tiskille"))
			o.append(_opt("neuvo", "Mistä löytyy mitäkin?"))
	if who.begins_with("kolmio_"):
		_kolmio_options(who, o)
	for r in rikos:
		r.options(who, o)
		if who in r.talkers:
			chat = false  # osan omalla puhujalla ei pelin yleistä "Mitä kuuluu?" -riviä
	if who == "kauppias":
		_kolmio_gift_option(o)
	if chat:
		o.append(_opt("juttu", "Mitä kuuluu?"))
	if who != "poliisi" and not (who == "roivainen" and _tutka_stage in ["pysaytys", "tulos"]):  # ratsiasta ja tutkasta ei kävellä pois kesken
		o.append(_opt("lopeta", "Lopeta"))
	return o


func _talk_choose(id: String) -> void:
	if id == "lopeta":
		_talk_box.close()
		return
	for r in rikos:
		if r.choose(id):
			return
	if id.begins_with("kolmio_"):
		_kolmio_choose(id)
		return
	if id == "juttu":
		var line := _talk_chat_line()
		var heard := _note_places(line)
		_talk_box.reply(line, _talk_options(), ("Kartalle kynällä: %s" % heard) if heard != "" else _talk_chat_info())
		return
	match _talk_who:
		"santtu":
			var r := _on_santtu_menu(id)
			_talk_box.reply(r[0], _talk_options(), r[1])
		"kalle":
			_talk_kalle(id)
		"taksi":
			if id.begins_with("hanhikivi_"):
				_talk_hanhikivi(id)
				return
			if id == "pakkahuone_kerro":
				_talk_pakkahuone(id)
				return
			if id == "peruskivi_kerro":
				_talk_peruskivi(id)
				return
			if id == "manamansalo_kerro":
				_talk_manamansalo(id)
				return
			if id == "matkaopas":
				_talk_matkaopas()
				return
			_talk_box.close()
			_on_taxi_choice(id)
		"leirintaalue":
			_talk_leirintaalue(id)
		"raahe", "siitari":
			var r: Array = _on_raahe(id.trim_prefix("juo_")) if _talk_who == "raahe" else _on_siitari(id.trim_prefix("juo_"))
			_talk_box.reply(r[0], _talk_options(), r[1] + "   Rahaa %s €." % _eur(money))
		"visa":
			_quiz_answer(int(id.trim_prefix("visa_")))
		"siitari_sinikka":
			if id == "tanssi":
				_talk_box.close()
				_on_siitari("sinikka_tanssi")
			else:
				var r := _on_siitari("sinikka_drinkki")
				_talk_box.reply(r[0], _talk_options(), r[1])
		"kauppias":
			_talk_kauppias(id)
		"roivainen":
			if id == "jatka":
				_tutka_stage = "done"
				_talk_box.close()
			else:
				var r := _tutka_result(id == "sakko_selitys")
				_talk_box.reply(r[0], _talk_options(), r[1])
		"janttu":
			var r := _talk_janttu(id)
			_talk_box.reply(r[0], _talk_options(), r[1])
		"poliisi":
			if id == "jatka":
				_talk_box.close()  # _talk_end päästää matkaan (_ratsia_release)
			else:
				var r := _ratsia_blow(id == "selitys")
				_talk_box.reply(r[0], _talk_options(), r[1])
		"mopopojat":
			if id.begins_with("myy_"):
				_teini_myy(id.trim_prefix("myy_"))
				return
			_talk_box.close()
			_start_race(RACE_BET_BIG if id == "kisa_iso" else RACE_BET, id == "kisa_iso")
		"nuoret":
			if id.begins_with("myy_"):
				_teini_myy(id.trim_prefix("myy_"))
				return
			if id == "leima":
				_talk_box.close()
				_start_rakaleima()
				return
			if id == "pullot":
				_pullonkeraus()
				return
			if id == "korkkilapsy":
				_talk_box.close()
				_start_korkkilapsy()
				return
			if id in ["purkka", "kasetti_aanita", "kasetti_soita", "letka"]:
				_nuoret_hupi(id)
				return
			if id == "jarkkari":
				_talk_box.close()
				_start_lava_tappelu()
				return
			if id == "uinti":
				_talk_box.close()
				_start_uinti()
				return
			var r := _on_nuoret(id)
			_talk_box.reply(r[0], _talk_options(), r[1])
		"kauppa_auto":
			_kauppa_auto_buy(id.trim_prefix("auto_"))
		"tyokkari":
			if id == "kesaduuni":
				_kesaduuni()
			else:
				_tyokkari_jonota()
		"vastaanotto", "dingo":
			_talk_hotel(id)
		"apteekki", "apteekki_taka":
			var ar := _on_apteekki(id.trim_prefix("osta_"), _talk_who == "apteekki_taka")
			_talk_box.reply(ar[0], _talk_options(), ar[1] + "   Rahaa %s €." % _eur(money))
		"zabuki":
			if id == "hengaile":
				_hengaile_kioskilla()
				return
			var r := _on_zabuki(id.trim_prefix("osta_"))
			_talk_box.reply(r[0], _talk_options(), r[1] + "   Rahaa %s €." % _eur(money))
		"gasthaus":
			if id.begins_with("ruoka_"):
				var gm: Array = GASTHAUS_MENU[id.trim_prefix("ruoka_")]
				if money < gm[1]:
					_talk_box.reply("Ei riitä, kulta.", _talk_options(), "Rahaa %s €." % _eur(money))
					return
				money -= gm[1]
				_eat(1.0 - tilat.value("nalka"))
				tilat.add("stressi", gm[2])
				tilat.add("moraali", gm[3])
				Sfx.play("pickup", -6.0, 0.6)
				_talk_box.reply("Emäntä: \"Hyvää ruokahalua.\"", _talk_options(),
					"%s, −%s €. Nälkä lähti. Rahaa %s €." % [gm[0], _eur(gm[1]), _eur(money)])
				return
			_talk_box.close()
			_gasthaus_sleep()


## Korpi-Kalle: pontikka (nimismies voi tulla oston jälkeen, RAID_BUY) ja korpihiiva viiniin.
func _talk_kalle(id: String) -> void:
	match id:
		"pontikka":
			money -= PONTIKKA_PRICE
			pontikka += 1
			_kalle_sold += 1
			Sfx.play("glass", -6.0, 0.9)
			tilat.first("korpikalle", 0.4)
			if randf() < RAID_BUY:
				_talk_box.close()
				_nimismies_raid()
				return
			_talk_box.reply(Korpikeittaja.LINES.pick_random(), _talk_options(),
				"Pullo pontikkaa reppuun (%d). Santtu tekee sillä homman, lavalla se rohkaisee, ja Siitarin pihalla sen saa myytyä." % pontikka)
		"hiiva":
			money -= KORPIHIIVA_PRICE
			has_korpihiiva = true
			_talk_box.reply("Mun oma hiivakanta. Viidessä päivässä valmista, kunhan sokeria on reilusti.", _talk_options(),
				"Korpihiivaa reppuun. Viini käy sillä viidessä päivässä (Paapelin viinisaavi pöntön takana).")


func _talk_kauppias(id: String) -> void:
	match id:
		"maksa":
			interior.pay()
			_talk_box.reply("Kiitos, hei!", _talk_options(), "Maksettu! Ulos ovesta.")
		"jata":
			interior.leave_own()
			_talk_box.reply("Ei se mitään, mää laitan ne takaisin hyllyyn." if interior.bag.is_empty() else
				"Laitan ne takaisin. Päivin tavarat on Päivin piikkiin.", _talk_options())
		"neuvo":
			_talk_box.reply(interior.where_text() + ". Liiat voi viedä takaisin samaan hyllyyn.", _talk_options())


## Paikat, jotka tulevat kartalle kynäympyränä vasta, kun niistä kuulee: repliikin sanan alku -> [kuultu-merkintä, nimi].
const HEARD_PLACES := {"rossira": ["kuultu_rossirata", "Rossirata"], "sepon varast": ["kuultu_seppo", "Sepon varasto"]}


## Kirjaa repliikissä mainitun paikan kuulluksi (paper_map.gd _public_places). Palauttaa uuden paikan nimen tai "".
func _note_places(line: String) -> String:
	var low := line.to_lower()
	for k in HEARD_PLACES:
		if k in low and tilat.first(HEARD_PLACES[k][0], 0.0):
			return HEARD_PLACES[k][1]
	return ""


func _talk_chat_line() -> String:
	if _talk_who.begins_with("kolmio_"):
		return (Kolmio.LINES[_talk_who.substr(7)] as Array).pick_random()
	match _talk_who:
		"roivainen":
			return ROIVAINEN_LINES.pick_random()
		"janttu":
			return JANTTU_LINES.pick_random()
		"santtu":
			tilat.first("santtu")
			return _santtu_chat_line()
		"kalle":
			return Korpikeittaja.LINES.pick_random()
		"raahe":
			return RAAHE_LINES.pick_random()
		"siitari":
			return SIITARI_LINES.pick_random()
		"siitari_sinikka":
			return SINIKKA_BAR_LINES.pick_random()
		"zabuki":
			return ZABUKI_LINES.pick_random()
		"apteekki":
			return ApteekkiInterior.LINES.pick_random()
		"apteekki_taka":
			return ["Älä seiso siinä.", "Maksa ja häivy.", "Ei kysymyksiä, ei kuitteja."].pick_random()
		"kauppa_auto":
			return KauppaAuto.LINES.pick_random()
		"tyokkari":
			return TYOKKARI_LINES.pick_random()
		"vastaanotto":
			return SiitariInterior.RECEPTION_LINES.pick_random()
		"dingo":
			return SiitariInterior.DINGO_LINES.pick_random()
		"nuoret":
			return NUORET_LINES.pick_random()
		"mopopojat":
			return MOPOPOJAT_LINES.pick_random()
		"gasthaus":
			return GASTHAUS_LINES.pick_random()
	return "No mitäpä tässä. Ihan normipäivä."  # varalla, ettei kysymys jää ilman vastausta


func _talk_chat_info() -> String:
	if _talk_who == "sinikka" and sinikka_task == 1:
		return "Sinikka odottaa %d l mustikoita (ämpärissä %d l)." % [SINIKKA_BERRIES, int(bucket.get("mustikka", 0))]
	return ""


## Testeille: valitsee avoimesta keskustelusta vaihtoehdot järjestyksessä (sivutetut puheet ohi) ja lopettaa.
func _test_talk(ids: Array) -> void:
	for id in ids:
		_talk_box._pages.clear()
		_talk_choose(id)
	_talk_box.close()


## Mökiltä lähtiessä (Pekan kyyti, taksi tai juna) Santtu arvostelee päivän hommat, jos ne olivat käynnissä.
## Palauttaa arvostelun tekstinä välikuvaan ("" = ei hommia). at_mokki: Santtu sanoo sen pihalla ääneen.
func _hommat_leave_review(at_mokki: bool) -> String:
	if not hommat.active:
		return ""
	var st: int = hommat.stars_now()
	var rv: String = hommat.add_review(day, st)
	if at_mokki:
		mokki.say("Ai lähet jo? Hommat jäi kesken..." if st < 5 else "Kiitos käynnistä! Tervetuloa uudestaan!", 3.0)
	return "Santun arvostelu: %s\n\"%s\"\n" % [Hommat.stars(st), rv]


## Mökiltä palatessa Päivin päivän lista värikynillä, mutta vasta kun K-Market on auki (yöllä junalla tultaessa
## lista odottaa aamua, _outside_logic). Uusi päivä tuo oman listan (_new_day).
func _show_pending_list() -> void:
	if not _list_pending or not is_open("kauppa") or _at_mokki() or _in_vaala:
		return
	_list_pending = false
	_day_note("Tervetuloa kotiin! Tässä tämän päivän lista.", "")


## Mökillä: jutut Santun kanssa, Santun hommat, savusauna, palju, tikanheitto, laituri ja metsästyslava.
func _mokki_logic() -> void:
	var p := player.global_position
	var mc := mokki.global_position
	if Vector2(p.x - mc.x, p.z - mc.z).length() > 60.0:
		_north_logic(p)
		return
	var dt := get_process_delta_time()
	mokki.sauna_cutaway(p)  # katto pois näkyvistä, kun pelaaja on saunan sisällä
	_smoker_tick(dt)
	_hommat_tick(dt)
	_santtu_chatter(dt)
	_santtu_watch(dt)
	if mowing:
		_mow()
		return
	if _hint.text != "" or player == bike or player.is_stunned() or not walker_out.controls_enabled:
		return  # minipeli auki (esim. savusaunan oven kiinnitys E:llä ei saa avata uutta peliä)
	var e := Input.is_action_just_pressed("interact")
	var near := func(local: Vector3, r: float) -> bool:
		var g: Vector3 = mokki.to_global(local)
		return Vector2(p.x - g.x, p.z - g.z).length() < r
	if _hommat_logic(e, near):
		return
	if near.call(Mokki.MOPO_LOCAL, 1.8):
		# Mopon selkään F:llä kuten pyörän (_mount_logic); E toimii myös.
		_hint.text = "%s Mopon selkään: Vaalaan Siitariin 11,6 km%s" % [Settings.cap("mount"),
			"  · Santun hommat kesken!" if hommat.active and not hommat.all_done() else ""]
		if e:
			_mount_mopo()
		return
	if near.call(Mokki.HUUSSI_LOCAL + Vector3(0, 0, 1.3), 1.0):
		_hint.text = "[E] Käy huussissa"
		if e:
			_open_wc_menu("huussi")
		return
	if near.call(Mokki.DOOR_LOCAL, 1.2):
		_hint.text = "[E] Mene sisälle mökkiin"
		if e:
			_enter_mokki()
		return
	if near.call(Mokki.DOOR2_LOCAL, 1.1):
		_hint.text = "[E] Mene sisälle pesuhuoneeseen"
		if e:
			_enter_mokki("ovi2")
		return
	if near.call(Mokki.KITCHEN_LOCAL, 1.6):
		_smoker_logic(e)
		return
	if near.call(Mokki.PINGIS_LOCAL, 1.8):
		_hint.text = "[E] Haasta Santtu pihapingikseen"
		tilat.first("pingis_poyta", 0.0)  # sivutehtävä tiedoksi pöydältä, ennen ensimmäistä peliä
		if e:
			_start_pingis()
		return
	# Santulla on kertomaton tarinavihje (esim. Siitari löylyjen jälkeen): puhe ennen saunan omia toimintoja.
	if mokki.santtu != null and mokki.santtu.visible and near.call(mokki.santtu.position, 2.0) \
			and not _santtu_hommat_later("santtu") and quests.has_unheard_hint("santtu", tilat.firsts, quest_flag):
		_talk_hint("santtu", mokki.santtu)
		return
	if hommat.pending("saunakorjaus") and _saunakorjaus_logic(near, e):
		return
	if near.call(Mokki.SAUNA_LOCAL, 2.4):  # kiuas oven vieressä: oviaukolta tai sisältä
		_sauna_logic(e)
		return
	if near.call(Mokki.TUB_LOCAL, 1.7):
		_palju_logic(e)
		return
	if near.call(Mokki.MTIKKA_LOCAL, 1.3):
		_hint.text = "[E] Heitä mökkitikkaa (renkaat 1–10, 3 x 5 tikkaa Santtua vastaan%s)" % ("" if mtikka_ennatys <= 0 else ", ennätys %d" % mtikka_ennatys)
		if e:
			_start_darts("mokki")
		return
	if near.call(Mokki.DART_LOCAL, 1.8):
		_hint.text = "[E] Heitä tikkaa (3 kierrosta Santtua vastaan%s)" % ("" if tikka_ennatys <= 0 else ", ennätys %d" % tikka_ennatys)
		if e:
			_start_darts()
		return
	if near.call(Mokki.DOCK_LOCAL, 2.2):
		_hint.text = "[E] Soutuveneellä kalaan (virveli)"
		if e:
			_start_fishing()
		return
	if near.call(Mokki.HUNT_LOCAL, 2.4):
		_hunt_logic(e)
		return
	# Santtu viimeisenä: hommia katsomaan tullut Santtu ei saa peittää homman omaa toimintoa.
	if mokki.santtu != null and mokki.santtu.visible and near.call(mokki.santtu.position, 2.6):
		_talk_hint("santtu", mokki.santtu)
		return


## Savusaunan korjauksen paikat: kivikasa rannalla, sisällä kiuas ja lauteet, takaseinä ja terassin ovi.
func _saunakorjaus_logic(near: Callable, e: bool) -> bool:
	var pr: Dictionary = hommat.progress.get("korjaus", {})
	hommat.progress["korjaus"] = pr
	var stones: bool = hommat.progress.get("kivet", false)
	if near.call(Mokki.KIVI_LOCAL, 1.8):
		if pr.has("kiuas") or stones:
			_hint.text = "Rannan kivikasa. Kiuaskivet on jo haettu."
			return true
		_hint.text = "[E] Kerää kiuaskiviä rannan kivikasasta"
		if e:
			_start_saunakorjaus("kivet")
		return true
	if near.call(Mokki.KORJAUS_IN_LOCAL, 1.0):
		if not pr.has("kiuas"):
			if stones:
				_hint.text = "[E] Vaihda kiuaskivet (rapautuneet pois, uudet tilalle)"
				if e:
					_start_saunakorjaus("kiuas")
			else:
				_hint.text = "Kiukaan kivet on rapautuneet. Hae uudet rannan kivikasasta."
			return true
		if not pr.has("lauteet"):
			_hint.text = "[E] Vaihda lauteiden lahot laudat"
			if e:
				_start_saunakorjaus("lauteet")
			return true
		return false
	if near.call(Mokki.KORJAUS_TERVA_LOCAL, 1.5) and not pr.has("terva"):
		_hint.text = "[E] Tervaa savusaunan hirsiseinä"
		if e:
			_start_saunakorjaus("terva")
		return true
	if near.call(Mokki.KORJAUS_OVI_LOCAL, 1.2) and not pr.has("luukku"):
		_hint.text = "[E] Korjaa jumittunut savuluukku ja vino ovi"
		if e:
			_start_saunakorjaus("luukku")
		return true
	return false


func _start_saunakorjaus(mode: String) -> void:
	walker_out.controls_enabled = false
	walker_out.speed = 0.0
	_hud.visible = false
	CamCtl.free_mouse = true
	var g := SaunaKorjaus.new()
	g.mode = mode
	g.drunk = _hand_shake()
	g.comment.connect(func(t: String) -> void: mokki.say(t, 3.0))
	g.thumb.connect(func() -> void:
		tilat.add("kipu", -0.15)
		tilat.add("stressi", -0.05))
	g.finished.connect(func(ok: bool) -> void:
		CamCtl.free_mouse = false
		walker_out.controls_enabled = true
		_hud.visible = true
		if not ok:
			return
		if mode == "kivet":
			hommat.progress["kivet"] = true
			_show_message("Kiuaskivet mukana. Vie ne savusaunaan ja vaihda kiukaaseen.", 3.0)
			return
		var pr: Dictionary = hommat.progress.get("korjaus", {})
		pr[mode] = true
		hommat.progress["korjaus"] = pr
		tilat.first("saunakorjaus_" + mode, 0.15)
		if pr.size() >= KORJAUS_VAIHEET.size():
			_hommat_complete("saunakorjaus")
		else:
			var left := PackedStringArray()
			for k in KORJAUS_VAIHEET:
				if not pr.has(k):
					left.append(KORJAUS_VAIHEET[k])
			_show_message("Savusaunan korjaus: %s tehty (%d / %d). Jäljellä: %s." % [KORJAUS_VAIHEET[mode], pr.size(),
				KORJAUS_VAIHEET.size(), ", ".join(left)], 3.5))
	add_child(g)


## Savusauna: sylit halkopinosta pesään, lämpö täyteen, savut tuulettumaan ja sitten löylyihin. Liian aikaisin
## sisään mennessä häkä kirvelee.
func _sauna_logic(e: bool) -> void:
	var pct := roundi(mokki.sauna_heat * 100.0)
	if mokki.sauna_fire_on:
		if _carry == "halot":
			_hint.text = "[E] Lisää syli halkoja pesään (lämpö %d %%, tulta %d s)" % [pct, ceili(mokki.sauna_fuel)]
			if e:
				if mokki.sauna_add_wood():
					_set_carry("")
					Sfx.play("whoosh", -2.0, 0.6)
					_show_message("Halot pesään. Savua tupruaa ovesta ja räppänästä.", 2.0)
				else:
					_show_message("Pesä on vielä täynnä. Anna palaa hetki.", 2.0)
		else:
			# Kiuas jo lämmin: lisäpuut vain viivästyttäisivät löylyjä, joten kehotetaan antamaan palaa loppuun.
			var tip := " · kiuas on lämmin, anna palaa loppuun" if mokki.sauna_heated else \
				(" · hae lisää puita halkopinosta!" if mokki.sauna_fuel < 15.0 else "")
			_hint.text = "Savusauna lämpiää %d %% · tulta %d s%s" % [pct, ceili(mokki.sauna_fuel), tip]
	elif mokki.sauna_ready():
		_hint.text = "[E] Käy löylyssä"
		if e:
			_sauna_cutscene()
	elif mokki.sauna_heated and mokki.sauna_smoke > 0.05:
		_hint.text = "Savut tuulettuu... %d s · [E] Mene silti (häkää!)" % ceili(mokki.sauna_smoke * Mokki.SAUNA_CLEAR)
		if e:
			tilat.add("kipu", -0.2)
			tilat.add("vireys", -0.2)
			tilat.add("stressi", -0.1)
			Sfx.play("grunt", -2.0, 0.8)
			_show_message("Häkää! Silmiä kirvelee ja päätä särkee. Savujen pitää tuulettua ensin.", 3.0)
			_santtu_line("Älä mene sinne vielä, siellä on häkää! Savusaunassa on tarkkuutta.")
	elif _carry == "halot":
		_hint.text = "[E] Pane halot pesään ja sytytä%s" % (" (kiuas %d %%)" % pct if pct > 0 else "")
		if e:
			if not mokki.sauna_fixed and _once_today("sauna_rikki"):
				_queue_message("Savusauna on retuperällä: lämpiää hitaasti ja savuttaa pitkään. Santtu tietää, mitä pitäisi korjata.", 3.5)
			mokki.sauna_add_wood()
			_set_carry("")
			if _once_today("kiuas"):
				tilat.add("stressi", 0.1)  # tulen teko rauhoittaa kuten nuotiolla
			Sfx.play("whoosh", 0.0, 0.6)
			_show_message("Tuli syttyi savusaunan kiukaaseen. Pidä pesä täynnä, kunnes kiuas on kuuma.", 3.0)
	else:
		_hint.text = "Savusaunan kiuas on %s. Hae syli halkoja halkopinosta kesäkeittiön vierestä." % (
			"haalea (%d %%)" % pct if pct > 5 else "kylmä")


func _on_sauna_event(kind: String) -> void:
	match kind:
		"kuuma":
			_show_message("Savusaunan kiuas on kuuma! Pesä palaa loppuun: anna savujen tuulettua ennen löylyä.", 3.5)
			if hommat.pending("savusauna"):
				_santtu_line("Nyt on lämmintä! Ovi auki ja savut pihalle.")
		"sammui":
			_show_message("Savusaunan tuli sammui ennen kuin kiuas ehti kuumaksi! Hae lisää halkoja.", 3.0)
			if hommat.pending("savusauna"):
				hommat.add_hermo(3.0)
				_santtu_line("Tuli sammui! Lisää puuta, ettei kiuas jäähdy.")
		"valmis":
			_show_message("Savut tuulettuneet: savusauna on valmis löylyihin!", 3.0)
			_hommat_complete("savusauna")


## Palju: Santun hommana tyhjennys, pesu ja täyttö pumpulla järvestä, muuten kamiina ja kylpy.
func _palju_logic(e: bool) -> void:
	if hommat.pending("palju"):
		if mokki.palju_dirt > 0.0:
			if _palju_draining:
				_hint.text = "Vanha vesi valuu venttiilistä... %d %%" % roundi(mokki.palju_level * 100.0)
			elif mokki.palju_level > 0.02:
				_hint.text = "[E] Avaa tyhjennysventtiili (vanha vihreä vesi pois)"
				if e:
					_palju_draining = true
					Sfx.play("water", -2.0, 0.6)
					_show_message("Venttiili auki: vihreä vesi lorisee nurmelle.", 2.5)
			else:
				_hint.text = "Pidä E pohjassa: harjaa levät ja lehdet pois (%d %%)" % roundi((1.0 - mokki.palju_dirt) * 100.0)
				if Input.is_action_pressed("interact"):
					var dt := get_process_delta_time()
					mokki.palju_dirt = maxf(0.0, mokki.palju_dirt - dt / 6.0)
					if Engine.get_process_frames() % 20 == 0:
						Sfx.play("whoosh", -10.0, 1.6)
					if mokki.palju_dirt <= 0.0:
						mokki.set_hose(true)
						Sfx.play("pickup", -4.0)
						_show_message("Palju on puhdas! Käynnistä pumppu rannassa laiturin vieressä.", 3.0)
						_santtu_line("Kiiltää! Pumppu on rannassa, letku on jo vedetty.")
		elif mokki.pump_on:
			_hint.text = "Palju täyttyy... %d %%%s" % [roundi(minf(mokki.palju_level, 1.0) * 100.0),
				"  · SAMMUTA PUMPPU RANNASSA!" if mokki.palju_level >= 0.95 else ""]
		else:
			_hint.text = "Palju on puhdas mutta %s. Pumppu on rannassa laiturin vieressä." % (
				"tyhjä" if mokki.palju_level < 0.05 else "vajaa (%d %%)" % roundi(mokki.palju_level * 100.0))
		return
	if mokki.palju_level < 0.9:
		_hint.text = "Palju on tyhjä."
		return
	if not mokki.tub_fire_on:
		_hint.text = "[E] Sytytä paljun kamiina"
		if e:
			mokki.set_tub_fire(true)
			if _once_today("ammeen_tuli"):
				tilat.add("stressi", 0.1)
			Sfx.play("whoosh", 0.0, 0.5)
			_show_message("Kamiina palaa paljun kyljessä. Vesi lämpiää hitaasti.", 2.5)
	elif not mokki.tub_ready():
		_hint.text = "Palju lämpiää... %d s" % ceili(Mokki.TUB_HEAT - (Mokki.TUB_BURN - mokki.tub_fire_time))
	else:
		_hint.text = "[E] Mene paljuun"
		if e:
			walker_out.stamina = 100.0
			walker_out.exhausted = false
			Sfx.play("water", -4.0, 0.7)
			_show_message("Palju lämmittää. Kunto palautui.", 2.5)
			tilat.first("poreamme", 0.3)
			if _once_today("amme"):
				tilat.add("stressi", 0.3)
				tilat.add("kipu", 0.2)
				tilat.add("stamina", 0.2)


## Lähin löytämätön viinakätkö (indeksi Mokki.VIINA:ssa, -1 = kaikki löydetty) ja sen paikka maailmassa.
func _viina_nearest() -> Array:
	var p := player.global_position
	var best := -1
	var best_pos := Vector3.ZERO
	var best_d := INF
	var pos: Array[Vector2] = Mokki.viina_positions()
	for i in pos.size():
		if Mokki.VIINA[i].id in viina_found:
			continue
		var g: Vector3 = mokki.to_global(Vector3(pos[i].x, 0, pos[i].y))
		var d := Vector2(p.x - g.x, p.z - g.z).length()
		if d < best_d:
			best = i
			best_d = d
			best_pos = g
	return [best, best_pos, best_d]


## Viinakätköt geokätköjen tapaan: kompassi ja HUD näyttävät lähimmän kätkön suunnan ja matkan, E avaa kätkön.
func _viina_logic() -> void:
	var n: Array = _viina_nearest()
	_compass.has_cache = n[0] >= 0
	if n[0] < 0:
		return
	var at: Vector3 = n[1]
	_compass.cache = Vector2(at.x, at.z)
	if n[2] > VIINA_OPEN_R or _hint.text != "" or player == bike or player.is_stunned():
		return
	_hint.text = "[E] Avaa viinakätkö"
	if not Input.is_action_just_pressed("interact"):
		return
	_open_viina(n[0])


# --- Santun hommat ---------------------------------------------------------------------------------------------
# Ensimmäisen mökkiyön jälkeen Santtu antaa aamulapussa päivän hommat (santun_hommat.gd). Tekemättömät hommat
# kiristävät hermoja, ja täysillä hermoilla tulee lähtö. Santtu tulee katsomaan ja kommentoimaan jokaista hommaa.

## Taksilla mökille: hommat alkavat vasta, kun mökillä on oltu yö.
func _hommat_arrive() -> void:
	tilat.ensure("humala")  # mökillä humalatila on aina yksi päivän kolmesta tilasta
	hommat.stop()
	hommat.nights = 0
	_hommat_prepare()


## Lähtö mökiltä (taksi kotiin tai häätö): kesken jääneet tavarat pois käsistä ja Santtu kannolle.
func _hommat_leave_mokki() -> void:
	_set_carry("")
	_palju_draining = false
	hommat.stop()
	hommat.nights = 0
	if mokki.built:
		mokki.set_pump(false)
		mokki.santtu_go_home()
	_watch_task = ""
	_save_game()


## Aamu mökillä: päivän hommat arvotaan ja ne kirjoitetaan Santun lappuun (ruskealla kynällä).
func _hommat_morning() -> Array:
	tilat.ensure("humala")
	hommat.start_day()
	_hommat_prepare()
	if not hommat.active:
		return []
	var rows: Array = ["Tämän päivän hommat:"]
	for r in hommat.lappu_rows():
		rows.append([r, Color(0.5, 0.26, 0.08)])
	if hommat.hermo > 1.0:
		rows.append("Eilisistä jäi vielä vähän hampaankoloon.")
	rows.append("Jos hommat jää tekemättä, mulla menee hermot. Kalja auttaa.")
	rows.append("")
	return rows


## Pihan esineet päivän hommien mukaan: ampiaispesä, huussin kärpäset, lahot laudat, pitkä nurmikko, likainen
## palju, tiskit ja PA:n sotkut. Hommattomana päivänä kaikki on siistiä.
func _hommat_prepare() -> void:
	if mokki == null or not mokki.built:
		return
	_ensure_mokki_lawn()
	var nest: Node3D = mokki.wasp_nest
	if not nest.has_meta("home"):
		nest.set_meta("home", nest.position)
	nest.position = nest.get_meta("home")
	nest.visible = hommat.pending("ampiaiset")
	mokki.huussi_flies.emitting = hommat.pending("huussi")
	_dock_state = LaituriGame.new_state() if hommat.pending("laituri") else []
	LaituriGame.build_patch(mokki.dock_patch, _dock_state, _dock_fix_z())
	_ranni_state = []
	mokki_lawn.lengths.fill(0.42 if hommat.pending("nurmi") else 0.05)
	mokki_lawn._dirty = true
	mokki_lawn.spawn_objects()
	mokki_lawn.park_mower()
	mokki.palju_level = 1.0
	mokki.palju_dirt = 1.0 if hommat.pending("palju") else 0.0
	mokki.set_pump(false)
	mokki.set_hose(false)
	_palju_draining = false
	_palju_overflow = 0.0
	mokki_int.set_dishes(TiskiGame.DISHES.size() if hommat.pending("kahvi") else 0)
	if hommat.pending("pa") and mokki_int.pa_on:
		mokki_int.set_pa(false)
		mokki.set_pa_level(0.0)
	_mokki_polkyt = 0
	_mokki_halot = 0
	_watch_task = ""


func _ensure_mokki_lawn() -> void:
	if mokki_lawn != null:
		return
	var r: Rect2 = Mokki.LAWN_RECT
	var c: Vector3 = mokki.to_global(Vector3(r.get_center().x, 0, r.get_center().y))
	mokki_lawn = Lawn.new()
	mokki_lawn.rect = Rect2(-r.size / 2.0, r.size)
	mokki_lawn.pivot = Vector2(c.x, c.z)
	mokki_lawn.angle = -mokki.global_rotation.y
	mokki_lawn.mower_park = mokki.gpos(Mokki.LAWN_MOWER_LOCAL)
	mokki_lawn.kinds = ["kivi"]
	var mk := mokki
	mokki_lawn.height_fn = func(x: float, z: float) -> float:
		var l: Vector3 = mk.to_local(Vector3(x, 0, z))
		return mk.global_position.y + Mokki.h(l.x, l.z)
	add_child(mokki_lawn)


## Kannettava käteen (tyhjä = kädet vapaiksi).
func _set_carry(kind: String) -> void:
	_carry = kind
	_carry_slosh = 0.0
	if walker_out != null:
		walker_out.set_held(Hommat.held_model(kind) if kind != "" else null)


## Hommien kello: kannettavan läikkyminen, paljun tyhjennys ja tulva, Santun hermot ja häätö.
func _hommat_tick(dt: float) -> void:
	if _carry in ["sanko", "kahvi"] and state == "ulkona":
		var running: bool = walker_out.speed > 3.2
		_carry_slosh = clampf(_carry_slosh + (0.9 if running else -0.35) * dt + tilat.value("humala") * 0.4 * dt * randf(), 0.0, 1.0)
		if walker_out.is_stunned():
			_carry_slosh = 1.0
		if _carry_slosh >= 1.0:
			_spill()
	if mokki.built:
		if _palju_draining:
			mokki.palju_level = maxf(0.0, mokki.palju_level - dt / Mokki.PALJU_DRAIN)
			if mokki.palju_level <= 0.0:
				_palju_draining = false
				_show_message("Palju on tyhjä. Nyt harjaa levät pois (pidä E pohjassa paljun vieressä).", 3.0)
		if mokki.pump_on and mokki.palju_level > 1.05:
			_palju_overflow += dt
			if _palju_overflow > 5.0 and not hommat.progress.has("tulva"):
				hommat.progress["tulva"] = true
				hommat.add_hermo(8.0)
				_santtu_line("Palju tulvii yli! Ei sitä järveä tarvi kokonaan siirtää!", true)
	if not hommat.active:
		return
	if state in ["ulkona", "in_mokki"] and not cutscene.busy and not _item_menu.is_open() and not _minigame_open():
		var lv: int = hommat.tick(dt)
		if lv >= 0:
			_santtu_line(Hommat.HERMO_LINES[lv].pick_random(), true)
		if hommat.furious():
			_hommat_evict()


## Liian kova vauhti: sanko tai kahvi läikkyy.
func _spill() -> void:
	match _carry:
		"sanko":
			Sfx.play("water", -2.0, 0.5)
			tilat.add("stressi", -0.15)
			tilat.add("moraali", -0.1)
			hommat.add_hermo(4.0)
			_show_message("Sanko läikkyi kengille! Hyi helvetti. Hae uusi sanko huussin takaluukusta.", 3.5)
			_santtu_line("Ei juosta sangon kanssa! Nyt haisee koko piha.", false)
		"kahvi":
			Sfx.play("glass", -4.0, 1.3)
			hommat.progress["kahvi_keitetty"] = false
			_show_message("Kahvit läikkyi! Keitä uudet kahvit tuvassa ja kävele rauhassa.", 3.0)
			_santtu_line("Mun kahvit! Kävele, älä juokse.", false)
	_set_carry("")


## Hommien toiminnot pihalla. Palauttaa true, jos jokin homma otti vihjeen.
func _hommat_logic(e: bool, near: Callable) -> bool:
	if near.call(Mokki.HALKO_LOCAL, 1.4):
		if _carry == "":
			_hint.text = "[E] Ota syli halkoja (savusaunan pesään)"
			if e:
				_set_carry("halot")
				Sfx.play("cloth", -4.0, 0.7)
		elif _carry == "halot":
			_hint.text = "[E] Laita halot takaisin pinoon"
			if e:
				_set_carry("")
		else:
			return false
		return true
	if near.call(Mokki.PUU_SAW_LOCAL, 1.6):
		_hint.text = "[E] Sahaa saunapuita pukilla (pölkkyjä %d)" % _mokki_polkyt
		if e:
			_start_mokki_saw()
		return true
	if near.call(Mokki.PUU_CHOP_LOCAL, 1.4):
		_hint.text = "[E] Halko pölkkyjä (pölkkyjä %d%s)" % [_mokki_polkyt,
			", halottu %d / 8" % _mokki_halot if hommat.pending("puut") else ""]
		if e:
			_start_mokki_chop()
		return true
	if mokki_lawn != null and near.call(mokki.to_local(mokki_lawn.mower.global_position), 1.6):
		if hommat.pending("nurmi"):
			_hint.text = "[E] Käynnistä Santun vanha leikkuri (leikattu %d %%)" % roundi(mokki_lawn.cut_ratio() * 100.0)
			if e:
				_start_mowing(mokki_lawn)
		else:
			_hint.text = "Santun vanha leikkuri. Päädyn nurmikko on leikattu."
		return true
	if hommat.pending("huussi"):
		var trips: int = hommat.progress.get("sangot", 0)
		if trips < 3 and near.call(Mokki.HUUSSI_HATCH_LOCAL, 1.3):
			if _carry == "":
				_hint.text = "[E] Ota täysi sanko huussin takaluukusta (%d / 3)" % trips
				if e:
					_set_carry("sanko")
					Sfx.play("rattle", -6.0, 0.7)
					_show_message("Sanko on täynnä ja haisee. Kanna se kompostiin: kävele rauhassa, ettei läiky.", 3.0)
			else:
				_hint.text = "Kädet täynnä. Vie ensin %s." % ("sanko kompostiin" if _carry == "sanko" else "tavarat pois")
			return true
		if near.call(Mokki.KOMPOSTI_LOCAL, 1.9):
			if _carry == "sanko":
				_hint.text = "[E] Kaada sanko kompostiin"
				if e:
					trips += 1
					hommat.progress["sangot"] = trips
					_set_carry("")
					Sfx.play("water", -6.0, 0.5)
					if trips >= 3:
						mokki.huussi_flies.emitting = false
						_show_message("Huussi on tyhjä! Nyt komposti talikolla ympäri.", 3.0)
					else:
						_show_message("Plörts. Sanko kompostiin (%d / 3)." % trips, 2.0)
			elif trips >= 3:
				var t: float = hommat.progress.get("komposti", 0.0)
				_hint.text = "[E] Käännä kompostia talikolla (%d %%) – hakkaa nappia" % roundi(t * 100.0)
				if e:
					t += 0.1
					hommat.progress["komposti"] = t
					Sfx.play("rattle", -8.0, 0.6)
					mokki.komposti_soil.rotation.y = randf_range(-0.1, 0.1)
					mokki.komposti_soil.scale.y = 0.9 + randf() * 0.15
					tilat.add("stamina", -0.01)
					if t >= 1.0:
						_hommat_complete("huussi")
			else:
				_hint.text = "Komposti odottaa huussin sankoja (%d / 3)." % trips
			return true
	if hommat.pending("ranni") and near.call(Mokki.LADDER_LOCAL, 1.5):
		_hint.text = "[E] Kiipeä tikkaille putsaamaan rännit" + ("  (olet kännissä!)" if tilat.value("humala") > 0.3 else "")
		if e:
			_start_ranni()
		return true
	if hommat.pending("ampiaiset") and near.call(Mokki.WASP_STAND_LOCAL, 1.4):
		_hint.text = "[E] Hävitä ampiaispesä (myrkkypurkki saunan penkiltä)"
		if hommat.pending("saunakorjaus") and not hommat.progress.get("korjaus", {}).has("luukku"):
			_hint.text = "[E] Hävitä ampiaispesä ensin (savuluukku pesän alla)"
		if e:
			_start_ampiaiset()
		return true
	if hommat.pending("laituri") and mokki.dock_body != null and near.call(_dock_fix_local(), 1.4):
		_hint.text = "[E] Korjaa laiturin lahot laudat (sorkkarauta, vasara ja naulat)"
		if e:
			_start_laituri()
		return true
	if near.call(Mokki.pump_local(), 1.5):
		if hommat.pending("palju") and mokki.palju_dirt <= 0.0 and not _palju_draining:
			if mokki.pump_on:
				_hint.text = "[E] Sammuta pumppu (palju %d %%)" % roundi(minf(mokki.palju_level, 1.0) * 100.0)
				if e:
					mokki.set_pump(false)
					_palju_pump_off()
			else:
				_hint.text = "[E] Käynnistä pumppu: täytä palju järvivedellä (%d %%)" % roundi(mokki.palju_level * 100.0)
				if e:
					mokki.set_pump(true)
					Sfx.play("pedal_creak", -4.0, 0.5)
					_show_message("Pumppu pärähti käyntiin! Muista sammuttaa, kun palju on täynnä.", 3.0)
		else:
			_hint.text = "Bensapumppu paljun täyttöön."
		return true
	if _carry == "kahvi" and near.call(mokki.santtu.position, 2.2):
		_talk_hint("santtu", mokki.santtu)  # kahvit annetaan keskusteluikkunassa
		return true
	return false


func _palju_pump_off() -> void:
	if mokki.palju_level >= 0.95:
		mokki.palju_level = minf(mokki.palju_level, 1.0)
		mokki.set_hose(false)
		_hommat_complete("palju")
	else:
		_show_message("Pumppu sammui. Palju on vasta %d %% täynnä." % roundi(mokki.palju_level * 100.0), 2.5)


## Laiturin paikkalautojen alku laiturin kehyksessä (lautojen jaossa) ja korjauskohdan paikka mökin kehyksessä.
func _dock_fix_z() -> float:
	if mokki.dock_body == null:
		return 0.0
	return roundf((Mokki.DOCK_FIX_LOCAL.z - mokki.dock_body.position.z) / LaituriGame.PITCH) * LaituriGame.PITCH


func _dock_fix_local() -> Vector3:
	return mokki.dock_body.position + Vector3(0, 0, _dock_fix_z() - 0.6)


## Homma tehty pelaajan toimesta.
func _hommat_complete(id: String) -> void:
	if not hommat.complete(id):
		return
	_hommat_finished(id, false)


## Homman jälkeen: piha näyttää tehdyltä, Santtu kommentoi, ja kaikki tehty = palkinto.
func _hommat_finished(id: String, by_santtu: bool) -> void:
	_hommat_visual_done(id)
	var nimi: String = Hommat.TASKS[id].nimi
	if not by_santtu:
		tilat.add("moraali", 0.1)
		tilat.add("stressi", 0.1)
		tilat.first("homma_" + id, 0.2)
		Sfx.play("win_small", -4.0)
		_santtu_line(hommat.line(id, "valmis"))
		_queue_message("Santun homma tehty: %s! (%d / %d)" % [nimi, hommat.done.size(), hommat.tasks.size()], 3.0)
	if hommat.all_done():
		_hommat_reward()
	_save_game()


func _hommat_visual_done(id: String) -> void:
	match id:
		"saunakorjaus":
			hommat.sauna_fixed = true
			mokki.set_sauna_fixed(true)
		"ampiaiset":
			mokki.wasp_nest.visible = false
		"huussi":
			mokki.huussi_flies.emitting = false
		"laituri":
			for sl in _dock_state:
				sl.s = "valmis"
				sl.nails = [1.0, 1.0]
				sl.bent = [false, false]
			LaituriGame.build_patch(mokki.dock_patch, _dock_state, _dock_fix_z())
		"nurmi":
			mokki_lawn.lengths.fill(0.05)
			mokki_lawn._dirty = true
		"palju":
			mokki.palju_dirt = 0.0
			mokki.palju_level = 1.0
			mokki.set_pump(false)
			mokki.set_hose(false)
			_palju_draining = false
		"kahvi":
			mokki_int.set_dishes(0)
			if _carry == "kahvi":
				_set_carry("")
		"savusauna":
			mokki.sauna_heated = true
			mokki.sauna_heat = maxf(mokki.sauna_heat, 0.9)
			mokki.sauna_smoke = 0.0


## Kaikki hommat tehty: Santtu antaa kympin palkkioksi, savukalaa ja pullon pontikkaa.
func _hommat_reward() -> void:
	money += PEKKA_RIDE_PRICE
	food["savukala"] = food.get("savukala", 0) + 1
	viina_pullot += 1
	tilat.add("moraali", 0.3)
	tilat.add("stressi", 0.2)
	mielihyva = clampf(mielihyva + 15.0, 0.0, 100.0)
	Sfx.play("win", -4.0)
	_santtu_line("Kaikki hommat tehty! Viiden tähden vieras!", false)
	_queue_message("KAIKKI SANTUN HOMMAT TEHTY!\nSanttu antoi %s € palkkioksi, savukalaa ja pullon pontikkaa." % _eur(PEKKA_RIDE_PRICE), 5.0)


## Mopolla Siitariin hommat kesken: Santtu huutaa perään ja soittaa Päiville.
func _hommat_snitch() -> void:
	mokki.say(Hommat.LEAVE_LINES.pick_random(), 4.0)
	if hommat.snitched:
		return
	hommat.snitched = true
	hommat.add_hermo(Hommat.HERMO_LEAVE)
	_santtu_gossip = true
	_paivi_call_kind = "santtu"
	_paivi_call_t = randf_range(9.0, 14.0)


## Hermot meni: yhden tähden arvostelu, Santtu soittaa Pekan hakemaan ja mökille ei pääse ennen huomista.
func _hommat_evict() -> void:
	if not hommat.active:
		return
	var rv: String = hommat.add_review(day, 1)
	hommat.banned_day = day
	if state == "in_mokki":
		mokki_int.leave()
		state = _mokki_prev
		walker_out.global_position = mokki.porch_pos(0.9)
		walker_out.activate_camera()
	if state == "in_mokki" or state == "cutscene":
		state = "ulkona"
	_hommat_leave_mokki()
	tilat.add("moraali", -0.3)
	tilat.add("stressi", -0.25)
	mokki.say("Nyt riitti! Mää soitin Pekalle. Kamat kassiin!", 4.0)
	Sfx.play("alert", -2.0, 0.8)
	_show_message("Santun hermot meni! \"Nyt riitti, Pekka tulee hakemaan!\"", 3.0)
	walker_out.controls_enabled = false
	walker_out.speed = 0.0
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		_gasthaus_morning("Santun hermot meni. Yö Vaalan Gasthausissa...\nSantun arvostelu: %s\n\"%s\"\n" % [
			Hommat.stars(1), rv], "Huomenta Vaalasta! Santtu häätti sinut mökiltä eilen."))


## Santun repliikki: pihalla puhekupla Santun päällä, sisällä sisä-Santulle, msg = myös viestinä ruudulle.
func _santtu_line(text: String, msg := false) -> void:
	if state == "in_mokki":
		mokki_int.say(text)
	else:
		mokki.say(text, 3.8)
	if msg:
		_queue_message("Santtu: \"%s\"" % text, 3.0)


## Santun juttelu kannolta: hommapäivinä huutelua hommista ja hermojen mukaan, muuten mökkijuttuja.
func _santtu_chatter(dt: float) -> void:
	if _talk_box.is_open():
		return
	_santtu_chat_t -= dt
	if _santtu_chat_t > 0.0 or mokki.santtu_out():
		return
	_santtu_chat_t = randf_range(10.0, 18.0)
	var sc: Vector3 = mokki.santtu.global_position
	var d := Vector2(player.global_position.x - sc.x, player.global_position.z - sc.z).length()
	if hommat.active and not hommat.all_done():
		_santtu_chat_t = randf_range(16.0, 26.0)
		var lv: int = hommat.level()
		var line: String = Hommat.HERMO_LINES[lv].pick_random() if lv >= 0 and randf() < 0.5 else \
			hommat.line(hommat.undone().pick_random(), "huuto")
		mokki.say(line, 3.8)
		if d > 12.0 and _hint.text == "":
			_queue_message("Santtu huutaa kuistilta: \"%s\"" % line, 3.0)
	elif d < SAUNA_TALK_RADIUS:
		mokki.say(Mokki.SANTTU_AMBIENT.pick_random())


## Mikä homma on käynnissä pelaajan lähellä: [id, paikka mökin kehyksessä] tai []. Santtu tulee sinne katsomaan.
func _watch_context() -> Array:
	var lp: Vector3 = mokki.to_local(player.global_position)
	var near := func(local: Vector3, r: float) -> bool:
		return Vector2(lp.x - local.x, lp.z - local.z).length() < r
	if mowing and _mow_lawn == mokki_lawn:
		return ["nurmi", lp]
	if hommat.pending("huussi") and (_carry == "sanko" or near.call(Mokki.HUUSSI_HATCH_LOCAL, 3.0) or near.call(Mokki.KOMPOSTI_LOCAL, 3.0)):
		return ["huussi", lp]
	if hommat.pending("savusauna") and (_carry == "halot" or (near.call(Mokki.SAUNA_LOCAL, 4.0) and (mokki.sauna_fire_on or mokki.sauna_heated))):
		return ["savusauna", lp if _carry == "halot" else Mokki.SAUNA_LOCAL]
	if hommat.pending("palju") and (near.call(Mokki.TUB_LOCAL, 3.5) or near.call(Mokki.pump_local(), 3.0)):
		return ["palju", lp]
	if hommat.pending("savustus") and near.call(Mokki.KITCHEN_LOCAL, 3.5) and not smoker_load.is_empty():
		return ["savustus", Mokki.KITCHEN_LOCAL]
	if hommat.pending("puut") and (near.call(Mokki.PUU_SAW_LOCAL, 3.5) or near.call(Mokki.PUU_CHOP_LOCAL, 3.5)):
		return ["puut", Mokki.PUU_CHOP_LOCAL]
	if hommat.pending("ranni") and near.call(Mokki.LADDER_LOCAL, 3.5):
		return ["ranni", Mokki.LADDER_LOCAL]
	if hommat.pending("ampiaiset") and near.call(Mokki.WASP_STAND_LOCAL, 3.5):
		return ["ampiaiset", Mokki.WASP_STAND_LOCAL + AmpiaisGame.SANTTU_SPOT]
	if hommat.pending("laituri") and mokki.dock_body != null and near.call(_dock_fix_local(), 3.5):
		return ["laituri", _dock_fix_local()]
	if hommat.pending("metsastys") and near.call(Mokki.HUNT_LOCAL, 4.0):
		return ["metsastys", Mokki.HUNT_LOCAL]
	if hommat.pending("saunakorjaus") and (near.call(Mokki.KORJAUS_TERVA_LOCAL, 3.5) or near.call(Mokki.KORJAUS_OVI_LOCAL, 3.5)
			or near.call(Mokki.KIVI_LOCAL, 3.5)):
		# Santtu katsoo pihan puolelta saunan lounaiskulman takaa: ei terassin portailla, oven edessä, kivikasan
		# reitillä eikä tervattavan seinän vieressä (ennen hän seisoi terassin edessä ja esti kulun saunaan).
		return ["saunakorjaus", Mokki.SAUNA_C + Vector3(-4.4, 0, -2.6)]
	return []


## Santun puuhastelu (santtu_puuhat.gd): saa puuhata pihalla, kun hommia ei katsota eikä minipeli ole käynnissä.
## Pelaajan paikka kertoo, mistä Santtu väistää, ja tänään annettuja hommia Santtu ei tee itse.
func _puuhat_tick(at_mokki: bool) -> void:
	var pu: Node = mokki.puuhat
	pu.enabled = at_mokki and state in ["ulkona", "in_mokki"] and _watch_task == "" and not cutscene.busy \
		and not _talk_box.is_open()  # keskustelun ajaksi Santtu pysähtyy
	pu.player_local = mokki.to_local(player.global_position) if state != "in_mokki" else Vector3.INF
	pu.pending = hommat.undone() if hommat.active else []


## Santtu nousee kannolta ja kävelee katsomaan käynnissä olevaa hommaa, tulee perille, kommentoi ja palaa
## kannolle, kun hommaa ei hetkeen tehdä.
func _santtu_watch(dt: float) -> void:
	if not hommat.active or state != "ulkona" or _talk_box.is_open():
		return
	var ctx := _watch_context()
	if ctx.is_empty():
		if _watch_task != "":
			_watch_idle += dt
			if _watch_idle > 5.0:
				_watch_task = ""
				mokki.santtu_go_home()
		return
	_watch_idle = 0.0
	var id: String = ctx[0]
	var spot: Vector3 = ctx[1]
	var lp: Vector3 = mokki.to_local(player.global_position)
	_watch_retarget -= dt
	var sp: Vector3 = mokki.santtu.position
	var far := Vector2(sp.x - spot.x, sp.z - spot.z).length() > 4.5
	if id != _watch_task or (far and _watch_retarget <= 0.0 and mokki.santtu_arrived()):
		mokki.puuhat.enabled = false  # hommien katsominen ennen puuhia (sama ruutu)
		if id != _watch_task:
			_watch_arrived = false
		_watch_task = id
		_watch_retarget = 2.0
		mokki.santtu_visit(spot, lp)
	if not _watch_arrived and mokki.santtu_arrived():
		_watch_arrived = true
		_watch_t = randf_range(7.0, 11.0)
		mokki.say(hommat.line(id, "tulee"), 3.8)
	elif _watch_arrived:
		_watch_t -= dt
		if _watch_t <= 0.0:
			_watch_t = randf_range(8.0, 13.0)
			mokki.say(hommat.line(id, "kesken"), 3.8)


## Santun asiat keskusteluikkunassa: palauttaa [Santun repliikki, inforivi]. Kalja, pontikka tai viina: Santtu tekee
## yhden homman.
func _on_santtu_menu(id: String) -> Array:
	match id:
		"lava":
			_santtu_lava_day = day
			tilat.first("santtu_lava", 0.2)
			return ["Hyvä! Mää tuun mopolle ku lähet. Liput maksetaan ite, ja ekat tuopit on mun piikkiin. Ehkä.",
				"Santtu lähtee lavalle: nouse mopon selkään mökin takana, Santtu hyppää taakse."]
		"juttu":
			tilat.first("santtu")
			return [_santtu_chat_line(), ""]
		"kahvi":
			hommat.progress["kahvi_vietu"] = true
			_set_carry("")
			Sfx.play("glass", -8.0, 1.4)
			tilat.add("moraali", 0.05)
			if mokki_int.dishes <= 0:
				_hommat_complete("kahvi")
				return ["Ahh. Musta ja kuuma, niinku pitää.", ""]
			return ["Ahh. Musta ja kuuma, niinku pitää. Tiskit vielä, niin on homma tehty.", ""]
		"marjat":
			mokki_forage_revealed = true
			_minimap.mokki_forage = mokki_forage
			tilat.first("santtu_marjat", 0.2)
			_save_game()
			return ["Puolukkaa ja mustikkaa joka mättäällä! Merkkaan sulle karttaan parhaat paikat. Kantarellit on salaisuus... no, ne kans.",
				"Santtu merkitsi mökin metsän marja- ja sienipaikat karttaan (M)."]
		"haava":
			var care: Array = SANTTU_CARE.pick_random()
			var big := wound_big
			_heal()
			Sfx.play("groan", -4.0, 1.1)
			tilat.first("santtu_hoiti", 0.2)
			return [("Karhu? Ei hätää, mää oon nähny pahempaa. " if big else "") + care[1], care[0]]
		"hommat":
			var left: Array = hommat.undone()
			if left.is_empty():
				return ["Kaikki tehty! Ota rennosti, kahvit on keittiössä.", ""]
			return [hommat.line(left[0], "anna"), "Hommat: " + ", ".join(left.map(func(t): return Hommat.TASKS[t].nimi)) +
				"   ·   Hermot: %s %s" % [hommat.bar(), hommat.mood()]]
		"kalja", "viina", "pontikka":
			if id == "kalja":
				beers -= 1
				player.set_carrying(beers > 0)
			elif id == "pontikka":
				pontikka -= 1
			else:
				viina_pullot -= 1
			Sfx.play("glass", -6.0, 0.9)
			var t: String = hommat.beer_help()
			if t != "":
				var info := "Santtu joi %s ja hoiti homman: %s. Puolittain, mutta ei kehtaa valittaa." % [
					{"kalja": "kaljan", "pontikka": "pontikkahuikan"}.get(id, "huikan"), Hommat.TASKS[t].nimi]
				var line: String = Hommat.BEER_LINES.pick_random()
				_hommat_finished(t, true)
				return [line, info]
			return ["Kippis!", ""]
	return ["", ""]


## Santun juttu: ilmoituksen faktat, arvostelut päivitettyinä.
func _santtu_chat_line() -> String:
	if mokki.puuhat.working():
		return mokki.puuhat.chat_line()
	var line: String = Mokki.SANTTU_LINES.pick_random()
	if hommat.reviews.size() > 0 and "arvostelu" in line:
		line = "Arvosteluja on jo %d, keskiarvo %s tähteä. Kyllä tää vielä nousee." % [hommat.reviews.size(),
			("%.1f" % hommat.review_avg()).replace(".", ",")]
	return line


## Puupaikan sahaus ja halkominen mökillä (kodan minipelit, Santtu katsojana).
func _start_mokki_saw() -> void:
	var sg := SawGame.new()
	sg.lines = Hommat.SAW_LINES
	sg.watcher_spots = {"santtu": Vector3(1.6, 0, -0.55)}
	sg.sawn.connect(func() -> void:
		_mokki_polkyt += 1
		tilat.first("sahaus")
		_wood_work())
	var l := Mokki.PUU_SAW_LOCAL
	_start_kota_game(sg, Vector3(l.x, Mokki.h(l.x, l.z), l.z), 0.0, func() -> String:
		return "Sahattu %d pölkkyä! Pölkkyjä %d. Halko ne pilkkomispölkyllä." % [sg.polkyt_made, _mokki_polkyt] \
			if sg.polkyt_made > 0 else "", mokki)


func _start_mokki_chop() -> void:
	var cg := ChopGame.new()
	cg.lines = Hommat.CHOP_LINES
	cg.watcher_spots = {"santtu": Vector3(1.75, 0, 2.2)}
	cg.polkyt = _mokki_polkyt
	cg.split.connect(func(n: int) -> void:
		_mokki_polkyt -= 1
		_mokki_halot += n
		tilat.first("halkominen")
		_wood_work()
		if _mokki_halot >= 8:
			_hommat_complete("puut"))
	var l := Mokki.PUU_CHOP_LOCAL
	_start_kota_game(cg, Vector3(l.x, Mokki.h(l.x, l.z), l.z), 0.0, func() -> String:
		return "Halottu %d halkoa! Saunapuita tänään %d." % [cg.halot_made, _mokki_halot] if cg.halot_made > 0 else "", mokki)


## Laiturin korjaus (laituri_game.gd) polvillaan laiturilla.
func _start_laituri() -> void:
	var g := LaituriGame.new()
	if _dock_state.is_empty():
		_dock_state = LaituriGame.new_state()
	g.state = _dock_state
	g.patch = mokki.dock_patch
	g.patch_z = _dock_fix_z()
	g.drunk = _hand_shake()
	g.thumb.connect(func() -> void:
		tilat.add("kipu", -0.15)
		tilat.add("stressi", -0.05))
	g.fixed_plank.connect(func() -> void:
		if LaituriGame.is_done(_dock_state):
			_hommat_complete("laituri"))
	var pos: Vector3 = mokki.dock_body.position + Vector3(0, LaituriGame.DECK_Y, _dock_fix_z())
	_start_kota_game(g, pos, 0.0, func() -> String:
		if g.thumbs > 0 and not LaituriGame.is_done(_dock_state):
			return "Peukalo sykkii (%d osumaa). Laiturissa on vielä lahoja lautoja." % g.thumbs
		return "", mokki)


## Rännien putsaus tikkailta (ranni_game.gd). Putoaminen sattuu.
func _start_ranni() -> void:
	var g := RanniGame.new()
	var hy := Mokki.h(Mokki.LADDER_LOCAL.x, Mokki.LADDER_LOCAL.z)
	g.base_off = mokki.cottage_base - hy
	g.gutter_up = Mokki.GUTTER_UP
	if _ranni_state.is_empty():
		_ranni_state = RanniGame.new_state(g.base_off, g.gutter_up)
	g.state = _ranni_state
	g.drunk = _hand_shake()
	_start_kota_game(g, Vector3(0, hy, Mokki.LADDER_LOCAL.z), 0.0, func() -> String:
		if g.fell_off:
			tilat.add("kipu", -0.3)
			tilat.add("stressi", -0.15)
			tilat.add("moraali", -0.1)
			walker_out.stun(Vector3(0, 0, -1).rotated(Vector3.UP, mokki.global_rotation.y))
			mokki.say("Ei se mitään, nurmikko on pehmeä. Kiipeä uudestaan, ku pää selkenee.", 4.0)
			return "Tikkaat kaatui! Selkä maassa ja ylpeys kolhuilla."
		if RanniGame.is_done(_ranni_state):
			_hommat_complete("ranni")
		return "", mokki)


## Ampiaispesän hävitys (ampiais_game.gd). Kolmas pisto: paniikki ja juoksu järveen.
func _start_ampiaiset() -> void:
	var g := AmpiaisGame.new()
	var l := Mokki.WASP_STAND_LOCAL
	var pos := Vector3(l.x, mokki.sauna_base, l.z)  # terassin laudoilla saunan tasossa
	g.nest_local = mokki.to_local(mokki.wasp_nest.global_position) - pos
	g.drunk = _hand_shake()
	_start_kota_game(g, pos, 0.0, func() -> String:
		tilat.add("kipu", -0.08 * g.stings)
		match g.result:
			"ok":
				_hommat_complete("ampiaiset")
			"pako":
				walker_out.global_position = mokki.gpos(Mokki.pump_local() + Vector3(0.9, 0.3, 0.8))
				walker_out.velocity = Vector3.ZERO
				tilat.add("vireys", 0.2)
				tilat.add("stressi", -0.15)
				Sfx.play("water", 0.0, 0.8)
				mokki.say("Hah! Ampiaiset voitti tällä kertaa. Uusi purkki on penkillä.", 4.0)
				return "Juoksit paniikissa suoraan Likaseen! Pistoja %d. Kylmä vesi auttoi, mutta pesä jäi." % g.stings
			"tyhja":
				return "Myrkky loppui kesken! Uusi purkki on saunan penkillä (E pesän edessä)."
		return "", mokki)


## Tiskaus tuvassa (tiski_game.gd), sisä-Santtu kommentoi.
## Rönttösten leivonta mökin keittiössä (ronttonen_game.gd): kaulinta, täyte ja nyppy. Valmis erä (3 kpl) viedään Päiville.
func _start_ronttonen() -> void:
	if ronttoset >= RONTTONEN_MAX:
		_show_message("Rönttöstä on jo tarpeeksi repussa. Vie ne ensin Päiville.", 3.0)
		return
	mokki_int.busy = true
	mokki_int.walker.controls_enabled = false
	_hud.visible = false
	var g := RonttonenGame.new()
	g.drunk = _hand_shake()
	g.comment.connect(func(t: String) -> void: mokki_int.say(t, false))
	g.finished.connect(func(ok: bool) -> void:
		mokki_int.busy = false
		mokki_int.walker.controls_enabled = true
		_hud.visible = true
		if not ok:
			return
		ronttoset = mini(ronttoset + 3, RONTTONEN_MAX)
		tilat.first("ronttonen", 0.1)
		tilat.add("stressi", -0.05)
		_show_message("Kolme rönttöstä uunista! Ne maistuu vielä lämpiminä. Vie ne Päiville kotiin.", 3.5))
	add_child(g)


## Rönttöset Päiville: kahvipöytä katetaan, mielihyvä ja mieliala nousevat (kerran päivässä; loput säilyvät).
func _give_ronttoset() -> void:
	if _kahvipoyta_day == day:
		return
	ronttoset -= 1
	_kahvipoyta_day = day
	mielihyva = clampf(mielihyva + 10.0, 0.0, 100.0)
	tilat.add("stressi", -0.15)
	tilat.first("ronttonen_paivi", 0.1)
	Sfx.play("win_small", -4.0)
	_queue_message("Päivi: \"Rönttösiä! Kainuun mummon ohjeellako? Pannaan kahvit tulemaan.\" Kahvipöytä katetaan.", 3.5)
	_save_game()


func _start_tiskit() -> void:
	if mokki_int.dishes <= 0:
		return
	mokki_int.busy = true
	mokki_int.walker.controls_enabled = false
	_hud.visible = false
	var g := TiskiGame.new()
	g.dishes_left = mokki_int.dishes
	g.drunk = _hand_shake()
	g.comment.connect(func(t: String) -> void: mokki_int.say(t))
	g.finished.connect(func(washed: int, broken: int) -> void:
		mokki_int.busy = false
		mokki_int.walker.controls_enabled = true
		_hud.visible = true
		mokki_int.set_dishes(g.dishes_left)
		if broken > 0:
			hommat.add_hermo(4.0 * broken)
			tilat.add("moraali", -0.05 * broken)
		tilat.first("tiskit", 0.1)
		if g.dishes_left > 0:
			_show_message("Tiskit jäi kesken (%d jäljellä)." % g.dishes_left, 2.5)
		elif hommat.pending("kahvi"):
			if hommat.progress.get("kahvi_vietu", false):
				_hommat_complete("kahvi")
			else:
				_show_message("Tiskit tehty%s! Santtu odottaa vielä kahveja pihalla." % (
					" (%d meni rikki)" % broken if broken > 0 else ""), 3.0))
	g.position = Vector3(MokkiInterior.SPOTS.tiskit[0].x, 0.95, MokkiInterior.KITCHEN.position.y + 0.45)
	mokki_int.add_child(g)


# --- Pankkiautomaatti ------------------------------------------------------------------------------------------

func _atm_use() -> void:
	if atm_day == day:
		_show_message("Päivän nostoraja on käytetty. Huomenna taas 20 €.", 2.5)
		Sfx.play("alert", -8.0)
		return
	# Lama: joskus kortti hylätään (uusi yritys onnistuu) tai pankki on laskenut nostorajaa. Kerran päivässä.
	var amount := Atm.DAILY
	if _atm_lama_day != day:
		var roll := randf()
		if roll < 0.15:
			_atm_lama_day = day
			_show_message("Otto: \"%s\"" % ATM_LAMA.pick_random(), 3.0)
			Sfx.play("alert", -8.0)
			return
		if roll < 0.25:
			_atm_lama_day = day
			amount = ATM_LIMIT_LAMA
	atm_day = day
	money += amount
	Sfx.play("coin", -2.0)
	if amount < Atm.DAILY:
		_show_message("Pankki on laskenut nostorajaa: vain %s €. Rahaa nyt %s €." % [_eur(amount), _eur(money)], 3.0)
	else:
		_show_message("Nostit %s €. Rahaa nyt %s €." % [_eur(amount), _eur(money)], 2.5)
	_save_game()


# --- Mopomatka Vaalaan -----------------------------------------------------------------------------------------

## Mopolla Paapelista Vaalan Siitariin: Vaalan tasku rakennetaan ensimmäisellä kerralla, HUD:sta näkyvät
## matkan aikana vain kompassi, viestit, vihje ja mopon mittari (nopeus, tie, todellinen matka).
func _mount_mopo() -> void:
	if hommat.active and not hommat.all_done():
		_hommat_snitch()
	_start_mopo()


## Mopomatkan maailma (vaala.gd, ~1,2 s) valmiiksi, kun mökille saavutaan ruudun ollessa pimeänä: selkään noustessa
## matka alkaa heti ilman latausta.
## Raahen baari (raahe_interior.gd): vapautetaan Vaalassa ja mökillä (_unload_far_places), luodaan tarvittaessa.
func _ensure_raahe() -> void:
	if raahe_int != null:
		return
	raahe_int = RaaheInterior.new()
	raahe_int.position = RAAHE_INT_POS
	add_child(raahe_int)
	raahe_int.exited.connect(_on_raahe_exited)
	raahe_int.acted.connect(_on_raahe_acted)
	raahe_int.paivi_caught.connect(_on_raahe_paivi_caught)


## Kaukaiset paikat pois muistista: Vaalan maailma (noin 100 Mt ja 12 000 oliota) kun on oltu Saloisissa hetki
## (mopomatka alkaa mökiltä, junalla tullessa se rakennetaan uudelleen välimuistista), ja Raahen baari, kun ollaan
## Vaalassa tai mökillä (taksi Raaheen lähtee Saloisista).
const UNLOAD_AFTER := 10.0  # s Saloisissa ennen Vaalan vapautusta (ei heti junalta tai kuolemasta)
var _vaala_away_t := 0.0
const SALOINEN_STATES := ["ulkona", "in_home", "in_shop", "in_garage", "in_kirppis", "in_varasto", "in_raahe"]


func _unload_far_places(delta: float) -> void:
	var in_saloinen := not _in_vaala and not _at_mokki() and state in SALOINEN_STATES and _lava_game == null
	if (_in_vaala or _at_mokki()) and raahe_int != null and state != "in_raahe":
		raahe_int.queue_free()
		raahe_int = null
	if mopo_trip == null or not in_saloinen:
		_vaala_away_t = 0.0
		return
	_vaala_away_t += delta
	if _vaala_away_t < UNLOAD_AFTER:
		return
	_vaala_away_t = 0.0
	# Vaalan lapsina olevat apuoliot lähtevät mukana: viittaukset pois.
	_portsari = null
	_ratsia = null
	_roivainen = null
	_race = null
	_paper.mopo_trip = null
	mopo_trip.queue_free()
	mopo_trip = null


## Vaalan K-Marketin mummot (vaala.gd _build_kmarket_yard) kuten Saloisissa: kettukarkit, keppi ja karkkien poiminta jalan.
## Kohde on aina nykyinen hahmo (mopo tai jalan). Ensimmäisellä ruudulla, kun maailma on rakennettu (_vaala_logic).
var _mummot_hooked: Node3D


func _connect_vaala_mummot() -> void:
	var vl: Node3D = mopo_trip.vaala
	if vl == null or vl.mummot == null or vl.mummot == _mummot_hooked:
		return
	_mummot_hooked = vl.mummot
	var m: Node3D = vl.mummot
	m.hit.connect(func(dir: Vector3) -> void:
		if not _in_vaala or state != "ulkona":
			return
		if player == mopo_trip.mopo:
			mopo_trip.mopo.speed *= 0.35  # karkki horjauttaa mopoa
		elif player.has_method("stagger") and not player.is_stunned():
			player.stagger(dir)
		tilat.add("kipu", -0.05)
		_show_message("Kettukarkki osui! Mummoilla on hyvä käsi.", 2.0))
	m.candy_picked.connect(func() -> void:
		walker_out.stamina = minf(100.0, walker_out.stamina + 15.0)
		_eat(0.1)
		_show_message("Kettukarkki maasta. Kunto +15", 1.5))
	m.angered.connect(func() -> void: tilat.add("moraali", -0.1))
	m.killed.connect(func() -> void:
		if _in_vaala and state == "ulkona":
			_on_mopo_killed("mummo"))


func _ensure_mopo_trip() -> void:
	if mopo_trip == null:
		mopo_trip = MopoTrip.new()
		mopo_trip.position = VAALA_POS
		add_child(mopo_trip)
		mopo_trip.arrived.connect(_on_mopo_arrived)
		mopo_trip.finished.connect(_on_mopo_finished)
		mopo_trip.killed.connect(_on_mopo_killed)
		mopo_trip.train_hit.connect(_on_mopo_killed.bind("train"))
		mopo_trip.atm.connect(_atm_use)
		mopo_trip.door.connect(_on_vaala_door)
		_connect_vaala_mummot()
		mopo_trip.lava.connect(_enter_lava)
		mopo_trip.crashed.connect(_on_mopo_crashed)
		mopo_trip.reach_blocked.connect(func() -> void:
			if _msg_time <= 0.0:
				_show_message("Vaalan metsään ei ulkopuolisen kannata vaeltaa. Tulee puukosta.", 4.5))
		mopo_trip.closed = func(id: String) -> String:
			if id == "veturitalli":
				tilat.first("vvaala_ovi", 0.0)  # päiväkirjaan: elokuvapäivistä kuultu (ovella aikataulu)
				return "" if _vvaala_auki() else _vvaala_kiinni_teksti()
			return closed_text({"kmarket": "kauppa", "siitari": "siitari", "lava": "lava", "apteekki": "apteekki"}[id]) if id in ["kmarket", "siitari", "lava", "apteekki"] else ""
		mopo_trip.door_hidden = func(id: String) -> bool: return (id == "kokko" and not _juhannus()) or (id == "viski" and "viski" in viina_found) or \
			(id == "katko" and asema_katkot.get("vaala", 0) != 1) or (id == "portti" and _lava_pass_now() != "") or (id == "klaffipoyta" and klaffipoyta) or \
			(id.begins_with("kolmio_") and _kolmio_door_hidden(id)) or \
			(Settings.get_v("k18_pois") and (id == "makasiini" or id.begins_with("kolmio_")))
		_paper.mopo_trip = mopo_trip
	mopo_trip.ensure_built()
	_klaffi_sync()
	_kolmio_vaala_setup()


## guide: reittiohje Paapelista Vaalaan (ei junalla tai Gasthausista lähdettäessä: matka alkaa Vaalasta).
func _start_mopo(guide := true) -> void:
	var from_mokki := _at_mokki()
	_mopo_hop = from_mokki
	_vaala_state = state
	_in_vaala = true
	walker_out.controls_enabled = false
	walker_out.speed = 0.0
	_ensure_mopo_trip()
	if mokki.mopo_parked != null:  # mökki rakentuu vasta ensikäynnillä
		mokki.mopo_parked.visible = false
	walker_out.visible = false
	mopo_trip.start("siitari", tilat.value("humala"))
	_ratsia_roll()
	_tutka_roll()
	_set_avatar(mopo_trip.mopo)
	_mopo_label.visible = true
	tilat.first("mopo", 0.3)
	# Santtu lupasi lähteä lavalle: hyppää taakse mökin pihasta.
	_santtu_riding = _santtu_lava_day == day and from_mokki
	mopo_trip.mopo.set_passenger(Mokki.SANTTU_LOOK if _santtu_riding else {})
	for nd in mokki.santtu_nodes():
		if nd != null:
			nd.visible = not _santtu_riding
	if _santtu_riding:
		_show_message("Santtu hyppäsi mopon taakse: \"Lavalle! Oulujärven lava on Vuolijoentien varressa ennen Vaalaa, Pahalahdentietä niemen kärkeen.\"", 5.0)
		return
	if guide and _once_today("mopo_ohje"):
		_show_message("Uutelanperäntie, Neittäväntie ja Vuolijoentie Vaalaan. Siitari on Vaalantiellä joen takana."
			+ (" Kännissä tanko vaeltaa: pidä mopo tiellä!" if tilat.value("humala") > 0.1 else ""), 3.5)


## Santtu pois mopon takaa ja takaisin kannolleen (matka päättyi mökille tai päivä vaihtui).
func _santtu_home() -> void:
	if not _santtu_riding:
		return
	_santtu_riding = false
	if mopo_trip != null:
		mopo_trip.mopo.set_passenger({})
	if mokki != null:
		for nd in mokki.santtu_nodes():
			if nd != null:
				nd.visible = true


## Vaalan omat asiat (_outside_logicista): vihje, mopon mittari, kompassin kohde ja mopon selkään/pois.
func _vaala_logic() -> void:
	if not mopo_trip.active:
		return
	_connect_vaala_mummot()
	if mopo_trip.vaala.mummot != null:
		mopo_trip.vaala.mummot.target = player  # nykyinen hahmo: mopo (vauhti suututtaa) tai jalan (karkit poimittavissa)
		mopo_trip.vaala.mummot.anger_speed = _anger_base
	_hint.text = mopo_trip.hint
	_kolmio_vaala_logic()
	mopo_trip.vaala.set_kokko(_juhannus(), _kokko_lit())
	mopo_trip.vaala.set_festari(_vvaala_paiva())
	mopo_trip.vaala.set_lava_live(is_open("lava"))
	_pontikka_sell_logic()
	_mopo_label.text = mopo_trip.status
	var tg: Vector3 = mopo_trip.target_global()
	_compass.has_cache = true
	_compass.cache = Vector2(tg.x, tg.z)
	var left: float = mopo_trip.real_left()
	_compass.cache_text = ("%s %s km" % ["Siitari" if mopo_trip.target == "siitari" else "Paapeli",
		("%.1f" % (left / 1000.0)).replace(".", ",")])
	_mopo_mount_logic()
	_ratsia_logic()
	_poliisi_logic()
	_lava_yard_logic()
	_rikos_tick(Input.is_action_just_pressed("interact"))


var _mopo_dry := Vector3.ZERO  # jalan: viimeisin kuiva paikka


## F: moposta jalan ja takaisin selkään mopon vierestä, kuten pyörällä. Jalan kulkee sama kävelijä kuin kylällä
## ja mökillä; ovet (Siitari, Tervaportti, lava) ja pankkiautomaatti toimivat myös jalan (mopo_trip.gd).
func _mopo_mount_logic() -> void:
	var mp: CharacterBody3D = mopo_trip.mopo
	var e: bool = Input.is_action_just_pressed("mount")
	if mopo_trip.on_foot == null:
		if not e or mp.fallen or not mp.controls_enabled:
			return
		if mp.car:
			rikos_osa("autovarkaus").nouse()  # kaapatusta autosta jalan, mopo palaa paikalleen
			return
		if absf(mp.speed) > 3.0:
			_show_message("Hidasta ensin!", 1.2)
			return
		_mopo_dismount()
		return
	# Järveen tai jokeen ei kahlata: rantaviivalta takaisin kuivalle.
	var vl: Node3D = mopo_trip.vaala
	var lp: Vector3 = mopo_trip.to_local(walker_out.global_position)
	var on_deck: bool = lp.y > vl.h(lp.x, lp.z) + 0.4  # laiturilla
	var depth: float = maxf(vl.water_level, vl.lake_level_at(lp.x, lp.z)) - vl.h(lp.x, lp.z)
	var wade: bool = vl.can_wade(lp.x, lp.z)
	if not on_deck and depth > (vl.WADE_DEPTH if wade else 0.3):
		walker_out.global_position = _mopo_dry
		walker_out.velocity = Vector3.ZERO
		if _hint.text == "":
			_hint.text = "Liian syvää kahlata." if wade else "Vesi on kylmää. Ei uimaan."
	else:
		_mopo_dry = walker_out.global_position
		if wade:
			_pummi_wading(not on_deck and depth > 0.3)
	var d := walker_out.global_position.distance_to(mp.global_position)
	if d < 2.6:
		if _hint.text == "":
			_hint.text = "[F] Nouse mopon selkään"
		if e:
			_mopo_remount()
	elif e:
		_show_message("Mopo on %s päässä." % _dist_text(walker_out.global_position, mp.global_position), 1.5)


## Moposta jalan mopon viereen (mopo jää parkkiin).
func _mopo_dismount() -> void:
	var mp: CharacterBody3D = mopo_trip.mopo
	walker_out.global_position = mp.global_position + mp.global_transform.basis.x * 1.1 + Vector3(0, 0.3, 0)
	walker_out.global_rotation.y = mp.global_rotation.y
	walker_out.velocity = Vector3.ZERO
	walker_out.speed = 0.0
	walker_out.visible = true
	walker_out.process_mode = Node.PROCESS_MODE_INHERIT
	walker_out.controls_enabled = true
	walker_out.set_carrying(beers > 0)
	mopo_trip.set_on_foot(walker_out)
	_mopo_follow(walker_out)
	_mopo_dry = walker_out.global_position


func _mopo_remount() -> void:
	walker_out.controls_enabled = false
	walker_out.speed = 0.0
	walker_out.visible = false
	mopo_trip.set_on_foot(null)
	_mopo_follow(mopo_trip.mopo)


## Pelaajaksi mopo tai jalan kulkija (kamera, kompassi ja kaikki player-logiikka seuraavat).
func _mopo_follow(a: CharacterBody3D) -> void:
	_set_avatar(a)


## Sisältä (kauppa, lava) takaisin matkalle: jalan tultiin, jalan jatketaan; muuten mopon selkään.
func _mopo_resume() -> void:
	mopo_trip.resume()
	if mopo_trip.on_foot != null:
		walker_out.visible = true
		walker_out.controls_enabled = true
		_mopo_follow(walker_out)


## Sisälle (kauppa, lava): jalan kulkija odottaa ovella näkymättömänä.
func _mopo_foot_inside() -> void:
	if mopo_trip.on_foot != null:
		walker_out.controls_enabled = false
		walker_out.speed = 0.0
		walker_out.visible = false


## Siitarin ovella: mopo parkkiin ja sisälle baariin (siitari_interior.gd). Ulko-ovelta takaisin mopolle.
## Mökiltä ajettu matka Siitariin kuluttaa kellosta HOP_MOPO kerran (ei Siitarista ulos ja takaisin, Gasthausilta tai junalta).
var _mopo_hop := false


func _on_mopo_arrived() -> void:
	if _mopo_hop:
		_mopo_hop = false
		_advance_clock(HOP_MOPO)
	if mopo_trip.on_foot != null:
		_mopo_remount()  # mopo parkissa Siitarin pihassa, kotimatka alkaa sen selästä
	_hint.text = ""
	_show_message("Hotelli-Ravintola Siitari, Vaalantie 12. Baaritiski, karaoke ja tanssilattia!", 3.0)
	Sfx.play("door", -3.0)
	tilat.first("siitari", 0.4)
	state = "in_siitari"
	_own_drink_warned = false
	_mopo_label.visible = false
	_compass.visible = false
	# Lauantaina Raahen jätkät pelaavat pajatsoa ja haastavat riitaa (kerran päivässä tappelu pihalla).
	siitari_int.raahe_on = _weekday() == 5 and not ("siitari_tappelu" in _today)
	siitari_int.enter()


## Hotellisiiven ovelta: mopo Siitarin parkkiin kuten ravintolaan tultaessa, ja sisälle vastaanottoon.
func _enter_hotel() -> void:
	var mp: CharacterBody3D = mopo_trip.mopo
	mp.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.3, 0)
	mp.speed = 0.0
	mopo_trip.stop()
	_on_mopo_arrived()
	_show_message("Hotelli Siitari. Käytävän perältä kuuluu rämpytystä ja lasin helinää...", 3.0)
	siitari_int.enter_hotel()


func _on_siitari_exited() -> void:
	_on_siitari("lahde")


## Siitarin sisätoiminnot: tiski (valikko), karaoke, Sinikka (valikko) ja pajatso.
func _on_siitari_acted(kind: String) -> void:
	match kind:
		"vastaanotto", "dingo":
			_talk_open(kind, null)
		"tiski":
			var sh := _story_hint("siitari", true)  # tarinan uusi vihje (lava) heti tervehdyksessä, kuten muillakin
			_talk_open("siitari", null, sh if sh != "" else "Mitäs laitetaan?")
		"karaoke":
			if money < KARAOKE_PRICE:
				_show_message("Karaoke maksaa %s €. Rahat ei riitä." % _eur(KARAOKE_PRICE), 2.5)
				return
			money -= KARAOKE_PRICE
			_start_karaoke()
		"sinikka":
			_talk_open("siitari_sinikka", null, SINIKKA_BAR_LINES.pick_random())
		"jukeboksi":
			_jukebox_menu()
		"pajatso":
			if siitari_int.raahe_on:
				_raahe_quarrel()
				return
			if money < PAJATSO_PRICE:
				_show_message("Pajatso vie euron. Rahat ei riitä.", 2.0)
				return
			_start_pajatso()
		"hedelmapeli":
			if siitari_int.hedelma_busy:
				siitari_int.hedelma_say("Ai haluut kokeilla? Ota sinä vuoro, me mennään laulamaan!", 0)
				siitari_int.hedelma_say("Onnea! Se on ollu tänään nuuka.", 1)
				siitari_int.hedelma_free()
				_show_message("Seurue antoi vuoron. Hedelmäpeli on vapaa.", 2.5)
				return
			if money < PAJATSO_PRICE:
				_show_message("Hedelmäpeli vie euron. Rahat ei riitä.", 2.0)
				return
			_start_hedelmapeli()
		"tanssi_loppu":
			_show_message("Tanssi loppui. Sinikka: \"Sää viet hyvin. Toiste uudestaan?\"", 3.0)


## Pajatso ja hedelmäpeli Siitarissa (pajatso_game.gd, hedelmapeli_game.gd): rahat päivittyvät pelin lopussa.
## Pajatson varanto (ohi menneet kolikot) säilyy koneessa käynnistä toiseen. Siimahuijaus kerran päivässä, jos repussa
## on virveli tai onki; kiinni jäänyt heitetään Siitarista ulos.
var _pajatso_pot := 80
var _siima_day := -1


func _siitari_game(g: CanvasLayer) -> void:
	siitari_int.busy = true
	siitari_int.walker.controls_enabled = false
	_hud.visible = false
	g.drunk = _hand_shake()
	g.money = money
	add_child(g)


func _siitari_game_end(what: String, money_after: float) -> void:
	siitari_int.busy = false
	siitari_int.walker.controls_enabled = true
	siitari_int.block_interact()
	_hud.visible = true
	var net := money_after - money
	money = money_after
	_gamble_result(what, net)


func _start_pajatso() -> void:
	var g := PajatsoGame.new()
	g.pot = _pajatso_pot
	g.siima = (has_virveli or has_onki) and _siima_day != day
	tilat.first("pajatso", 0.1)
	g.finished.connect(func(m: float, pot: int) -> void:
		_pajatso_pot = pot
		if g.siima_used:
			_siima_day = day
			tilat.first("pajatso_siima", 0.2)
		_siitari_game_end("Pajatso", m)
		if g.caught:
			_pajatso_caught(g.caught_reason))
	_siitari_game(g)


## Siimasta kiinni tai kolmas tilt: isäntä heittää ulos (kuten omista juomista), maine laskee.
func _pajatso_caught(reason := "siima") -> void:
	var tilt := reason == "tilt"
	siitari_int.bartender_say("Ei potkita pajatsoa! Ulos!" if tilt else "Siima pajatsossa! Ulos, ja heti!")
	siitari_int.walker.controls_enabled = false
	maine = clampf(maine - 6.0, 0.0, 100.0)
	tilat.add("moraali", -0.1)
	tilat.first("baarista_ulos", 0.3)
	_show_message("Kolmas tilt: isäntä heittää sinut ulos!" if tilt else "Isäntä näki siiman pajatsossa ja heittää sinut ulos!", 3.0)
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		if state != "in_siitari":
			return
		_on_siitari("lahde")
		_show_message("Siitarista heitettiin ulos %s takia. Mopo odottaa pihassa." % ("pajatson potkimisen" if tilt else "siimahuijauksen"),
			3.5))


func _start_hedelmapeli() -> void:
	var g := HedelmapeliGame.new()
	tilat.first("hedelmapeli", 0.1)
	g.finished.connect(func(m: float) -> void: _siitari_game_end("Hedelmäpeli", m))
	_siitari_game(g)


func _gamble_result(what: String, net: float) -> void:
	if net >= 10.0:
		tilat.add("moraali", 0.15)
		mielihyva = clampf(mielihyva + 6.0, 0.0, 100.0)
		_show_message("%s: plussalla %s €! Tänään on onnenpäivä." % [what, _eur(net)], 3.0)
	elif net > 0.0:
		_show_message("%s: plussalla %s €." % [what, _eur(net)], 2.5)
	elif net < 0.0:
		if net <= -5.0:
			tilat.add("moraali", -0.05)
		_show_message("%s vei %s €. Ei se mitään, se oli huvia." % [what, _eur(-net)], 2.5)


## Sinikan kanssa peuhaaminen kantautuu Päiville: puhelu hetken päästä ja aamulla vielä motkotusta.
func _sinikka_flirt() -> void:
	tilat.first("sinikka_siitari", 0.2)
	tilat.add("moraali", 0.1)
	tilat.add("stressi", 0.05)
	_sinikka_gossip = true
	if _paivi_call_t <= 0.0:
		_paivi_call_t = randf_range(7.0, 12.0)
		_paivi_call_kind = "sinikka_seura" if state == "in_kirppis" else "sinikka"


func _paivi_calls() -> void:
	Sfx.play("alert", -2.0, 1.3)
	tilat.add("stressi", -0.2)
	tilat.add("moraali", -0.15)
	var lines: Array = {"santtu": Hommat.PAIVI_SANTTU_CALLS, "sinikka_seura": PAIVI_SINIKKA_SEURA_CALLS}.get(_paivi_call_kind, PAIVI_SINIKKA_CALLS)
	_paivi_call_kind = "sinikka"
	_show_message("📱 Päivi soittaa: " + lines.pick_random(), 5.0)


## Käynnissä oleva karaokepeli (testit valitsevat kappaleen sen kautta).
func _karaoke_game() -> CanvasLayer:
	for c in get_children():
		if c.get_script() == KaraokeGame:
			return c
	return null


## Karaoke: lavalle, laulu (karaoke_game.gd), yleisön reaktio ja tilavaikutukset.
func _start_karaoke() -> void:
	_jukebox_stop()
	siitari_int.to_stage()
	_hud.visible = false
	var game := KaraokeGame.new()
	game.drunk = _hand_shake()
	game.menu_titles = KaraokeGame.menu_for("Mopolla Vaalaan")
	game.line.connect(siitari_int.set_screen)
	game.finished.connect(func(score: float) -> void:
		game.queue_free()
		_hud.visible = true
		if game.cancelled:
			siitari_int.from_stage(false, true)
			money += KARAOKE_PRICE
			_show_message("Et valinnutkaan kappaletta. Rahat takaisin.", 2.5)
			return
		siitari_int.from_stage(score >= 0.5)
		tilat.first("karaoke", 0.3)
		var pct := roundi(score * 100.0)
		if score >= KARAOKE_RAIKUU:
			_ending("karaoke")
			Sfx.play("win", -4.0)
			tilat.add("moraali", 0.25)
			tilat.add("stressi", 0.15)
			mielihyva = clampf(mielihyva + 10.0, 0.0, 100.0)
			_show_message("Karaoke %d %%: Siitari raikuu! Seurue taputtaa ja Sinikka huokaa." % pct, 3.5)
		elif score >= KARAOKE_KELPO:
			Sfx.play("win_small", -6.0)
			tilat.add("moraali", 0.1)
			_show_message("Karaoke %d %%: ihan kelpo veto. Joku taputti." % pct, 3.0)
		else:
			Sfx.play("lose", -6.0)
			tilat.add("moraali", -0.1)
			_show_message("Karaoke %d %%: nuotin vierestä%s. Korttiporukka piti korviaan." % [pct,
				" (kännissä ääni huojuu)" if tilat.value("humala") > 0.2 else ""], 3.5))
	add_child(game)


## Siitarin tiski ja Sinikka (keskusteluikkunasta) ja lähtö: palauttaa [repliikki, inforivi].
func _on_siitari(id: String) -> Array:
	if state == "in_siitari" and id != "lahde":
		match id:
			"sinikka_tanssi":
				siitari_int.dance_with_sinikka(7.0)
				_show_message("Tanssit Sinikan kanssa. Tanssilattia on pieni ja Vaala vielä pienempi...", 3.5)
				_sinikka_flirt()
				return ["", ""]
			"sinikka_drinkki":
				var price: float = SIITARI_MENU.lonkero[1]
				if money < price:
					return ["Ens kerralla sitten, kulta.", "Rahat ei riitä Sinikan lonkeroon (%s €)." % _eur(money)]
				money -= price
				Sfx.play("glass", -6.0, 0.9)
				_sinikka_flirt()
				return ["Sää oot kyllä herrasmies. Kippis, naapuri!", "Tarjosit Sinikalle lonkeron. Baarimikko vilkaisi puhelintaan..."]
	if id == "lahde":
		if state == "in_siitari":
			_jukebox_stop()
			siitari_int.leave()
			Sfx.play("door_close", -3.0)
			state = _vaala_state
			_mopo_label.visible = true
			_compass.visible = true
		var drunk: float = tilat.value("humala")
		if drunk > 0.1:
			# Omalla kylällä saa ajaa kännissä, mutta helppoa se ei ole: tanko vaeltaa ja ojaan on lyhyt matka.
			_show_message("Omalla kylällä saa ajaa kännissä, mutta varo Ratsupoliisi Roivaista! Tanko vaeltaa ja käsi laahaa: pidä mopo tiellä ja vauhti maltillisena.", 4.5)
			tilat.first("mopo_kannissa", 0.3)
		else:
			_show_message("Takaisin Paapeliin: Vaalantie, Vuolijoentie ja Neittäväntie.", 3.0)
		mopo_trip.start("paapeli", drunk)
		_ratsia_roll()
		_tutka_roll()
		return ["", ""]
	var m: Array = SIITARI_MENU[id]
	if money < m[1]:
		return ["Rahat ei riitä.", "Rahaa %s €." % _eur(money)]
	money -= m[1]
	if id == "kahvi":
		_coffee()
	tilat.add("humala", m[2])
	tilat.add("stressi", m[3])
	tilat.add("moraali", m[4])
	if m[2] > 0.0:
		Sfx.play("glass", -6.0, 0.9)
	else:
		Sfx.play("pickup", -8.0, 0.8)
	tilat.first("siitari_" + id, 0.1)
	return [SIITARI_LINES.pick_random(), "%s, −%s €." % [m[0], _eur(m[1])]]


## Zabukin tiski: juoma tai hampurilainen (syödään saman tien).
## Nuorten hupihommat lavan pihalla (#183): purukumit portailla, oma kasetti ja mopoletka.
func _nuoret_hupi(id: String) -> void:
	match id:
		"purkka":
			_purkka_day = day
			money -= 1.5
			maine = clampf(maine + 1.0, 0.0, 100.0)
			tilat.first("purukumit", 0.2)
			tilat.add("moraali", 0.1)
			Sfx.play("coin", -6.0)
			_save_game()
			_talk_box.reply("Lapset ovat liian nuoria tansseihin ja istuvat portailla. Ennen ne keräsi pureskellut purkat portaiden alta, pesi joessa ja käytti uudestaan. "
				+ "Uusi paketti: \"Setä on paras! Ei tarvii enää pestä!\"", _talk_options(), "Purukumia −1,50 €, maine +1.")
		"kasetti_aanita":
			money -= 1.0
			_kasetti = true
			_advance_clock(20.0)
			tilat.first("kasetti", 0.2)
			Sfx.play("pickup", -6.0, 0.9)
			_save_game()
			_talk_box.reply("Painat REC ja PLAY yhtä aikaa ja odotat, että radiosta tulee jotain kelvollista. Juontaja puhuu biisin päälle, mutta se kuuluu asiaan.",
				_talk_options(), "Oma kasetti äänitetty (20 min).")
		"kasetti_soita":
			_kasetti_day = day
			var good := randf() < 0.65
			Sfx.play("pickup", -6.0, 0.7)
			if good:
				maine = clampf(maine + 2.0, 0.0, 100.0)
				tilat.add("moraali", 0.1)
				mielihyva = clampf(mielihyva + 5.0, 0.0, 100.0)
				_save_game()
				_talk_box.reply("Kasetti naksahtaa soimaan. Eka biisi on ysärihitti, ja joku alkaa tanssia pakoputken vieressä.", _talk_options(), "Maine +2, mielihyvä nousee.")
			else:
				maine = clampf(maine - 1.0, 0.0, 100.0)
				_save_game()
				_talk_box.reply("\"Mitä helvetin humppaa tää on?\" Joku lataa kaiuttimeen oman listansa. Kasetti pysyy taskussa, ensi kerralla paremmin.", _talk_options(), "Maine −1.")
		"letka":
			_letka_day = day
			_advance_clock(30.0)
			tilat.first("mopoletka", 0.3)
			tilat.add("moraali", 0.15)
			mielihyva = clampf(mielihyva + 8.0, 0.0, 100.0)
			Sfx.play("whoosh", -4.0, 0.7)
			var raid := randf() < 0.18
			_save_game()
			_talk_box.reply("Letka lähtee: ensin Siitarin pihaan, sitten keskustan läpi kolme kierrosta ja takaisin. Pakoputket paukkuu, ja yöllä kaikki on kuulijoita." +
				(" Kolmannella kierroksella näkyy sinistä valoa: poliisi!" if raid else ""), _talk_options(), "Mopoletka: bensaa −12 %, moraali ja mielihyvä nousee.")
			if raid:
				_talk_box.close()


## Kesäduuni voimayhtiöllä (#183): rantojen siivous neljä tuntia, 28 €.
func _kesaduuni() -> void:
	_kesaduuni_day = day
	money += 28.0
	_advance_clock(240.0)
	tilat.first("kesaduuni", 0.3)
	tilat.add("stamina", -0.2)
	tilat.add("nalka", -0.1)
	tilat.add("kokemus", 0.1)
	tilat.add("moraali", 0.05)
	Sfx.play("coin", -4.0)
	_save_game()
	_talk_box.reply("Voimayhtiön ranta-aluevastaava antaa kahdet hanskat ja jätesäkin. Neljässä tunnissa kertyy kymmenen säkkiä oksia, tölkkejä ja yksi kenkä.",
		_talk_options(), "Kesäduuni +28 €. Voimat kuluivat.")


## Pullonkeräys lavan pihalta aamulla (#183): tyhjät pullot ja tölkit pantiksi.
func _pullonkeraus() -> void:
	_pullot_day = day
	var n := randi_range(9, 16)
	var pantti := snappedf(n * 0.15, 0.05)
	money += pantti
	_advance_clock(40.0)
	tilat.first("pullonkeraus", 0.2)
	tilat.add("stressi", 0.05)
	tilat.add("nalka", -0.05)
	Sfx.play("rattle", -4.0, 1.1)
	_save_game()
	_talk_box.reply(["Hei, se kerää meidän pullot! Kiitti, setä.", "Aamulla on aina enemmän pulloja ku väkeä. Ota vaan.", "Pantti jaetaan puoliksi. Ei, vitsi, ota kaikki."].pick_random(),
		_talk_options(), "%d pulloa ja tölkkiä aidan takaa, pantti +%s €. Talteen %s. 40 minuuttia kului." % [n, _eur(pantti),
		_korkit_kasa(randi_range(1, 3))])


## Kioskilla hengailu illalla (#183): nuoret parit, kyydinodotus ja pussauspaikka sillalla.
func _hengaile_kioskilla() -> void:
	_hengailu_day = day
	_advance_clock(60.0)
	tilat.first("kioski_hengailu", 0.2)
	tilat.add("moraali", 0.15)
	tilat.add("stressi", 0.1)
	mielihyva = clampf(mielihyva + 6.0, 0.0, 100.0)
	Sfx.play("pickup", -8.0, 0.7)
	_save_game()
	_talk_box.reply(["Sillalla pussaa kaksi nuorta eikä huomaa kenenkään olevan kioskilla. Joku ruuvaa mopon pakoputkea valon alla.",
		"Kioskin edessä seistään ja odotetaan kyytiä, joka ei tule. Hyvä ilta silti.", "Joku kysyy, saako setä tulla mukaan sillalle. Ei kiitos."].pick_random(),
		_talk_options(), "Tunti kului kioskilla. Moraali ja mielihyvä nousevat.")


func _on_zabuki(id: String) -> Array:
	var m: Array = ZABUKI_MENU[id]
	if money < m[1]:
		return ["Ei riitä, kaveri.", "Rahaa %s €." % _eur(money)]
	money -= m[1]
	tilat.add("humala", m[2])
	tilat.add("stressi", m[3])
	tilat.add("moraali", m[4])
	if m[5] > 0.0:
		_eat(m[5])
		Sfx.play("pickup", -6.0, 0.6)
		tilat.first("zabuki_burgeri", 0.2)
		return [["Rasvaa ja suolaa, juuri sitä mitä tarvittiin.", "Kastike valuu hihaan. Ei haittaa.",
			"Paras burgeri tällä puolen Oulujokea."].pick_random(), "%s, −%s €. Nälkä lähti." % [m[0], _eur(m[1])]]
	Sfx.play("glass", -6.0, 0.9)
	tilat.first("zabuki_" + id, 0.1)
	return [ZABUKI_LINES.pick_random(), "%s, −%s €." % [m[0], _eur(m[1])]]


## Hotelli Siitari (siitari_interior.gd): vastaanotto ja huoneessa 12 riehuva Dingo. Nimmari kerran päivässä,
## huikat bändin pullosta ja telkkari ikkunasta (moraali ja maine nousevat, mutta Marjatta voi nähdä: vahingot maksuun).
const DINGO_HUIKAT := 3
const DINGO_TV_CAUGHT := 0.35
const DINGO_TV_SAKKO := 40.0
var _dingo_nimmari_day := -1
var _dingo_tv_day := -1
var _dingo_huikat := 0
var _dingo_huikka_day := -1


func _talk_hotel(id: String) -> void:
	if _dingo_huikka_day != day:
		_dingo_huikka_day = day
		_dingo_huikat = 0
	match id:
		"huone":
			_talk_box.reply("Ei oo. Bändi varas koko kerroksen, ja ne käyttää niistä yhtä. Gasthausista vastapäätä saa huoneen.",
				_talk_options(), "Gasthaus on Siitaria vastapäätä tien toisella puolella.")
		"valita":
			_talk_box.reply("Se on Dingo. Ne maksaa käteisellä ja etukäteen, ja johtaja sano, että kaikki korvataan. Mää en mene sinne.",
				_talk_options(), "")
		"nimmari":
			_dingo_nimmari_day = day
			tilat.add("moraali", 0.1)
			tilat.first("dingo_nimmari", 0.4)
			Sfx.play("pickup", -6.0)
			_talk_box.reply("Mihin? Paitaan? Otsaan? No, tähän tupakka-askiin. Ja \"Vaalan parhaalle fanille\".", _talk_options(),
				"Dingon nimikirjoitus tupakka-askissa. Moraali +.")
		"huikka":
			_dingo_huikat += 1
			tilat.add("humala", 0.12)
			tilat.add("stressi", 0.05)
			Sfx.play("glass", -6.0, 0.9)
			_talk_box.reply(["Kippis! Ei kerrota Porissa.", "Ota toinenki, ei tää lopu. Paitsi että loppuu.",
				"Tuo on kiertueen viimenen pullo. Tai ensimmäinen."].pick_random(), _talk_options(), "Huikka Koskenkorvaa.")
		"telkkari":
			_dingo_tv_day = day
			siitari_int.throw_tv()
			tilat.add("moraali", 0.15)
			maine += 3.0
			tilat.first("dingo_telkkari", 0.5)
			if randf() < DINGO_TV_CAUGHT:
				var paid := minf(money, DINGO_TV_SAKKO)
				money -= paid
				_talk_box.reply("KUKA HEITTI?! ...Sää. Sää et oo bändissä. Vahingot sun piikkiin! – Marjatta ovella", _talk_options(),
					"Marjatta näki: huoneen vahingot −%s €. Maine +3 bändin silmissä." % _eur(paid))
			else:
				_talk_box.reply("YEAH! Suoraan parkkipaikalle! Sää oot kunniajäsen!", _talk_options(),
					"Telkkari lensi ikkunasta. Moraali +, maine +3.")
			_save_game()


## Työvoimatoimiston jono: puoli tuntia jonoa ja virkailijan vastaus (kerran päivässä).
func _tyokkari_jonota() -> void:
	_tyokkari_day = day
	_advance_clock(30.0)
	tilat.add("moraali", -0.05)
	tilat.first("tyokkari", 0.2)
	var v: Array = TYOKKARI_VIRKAILIJA.pick_random()
	_talk_box.reply(v[0], _talk_options(), v[1])


## Gasthaus: kympillä huone yöksi. Päivä päättyy kuten mökillä nukkuessa, ja aamu alkaa Vaalasta Gasthausin
## ovelta mopon vierestä (mopo jäi pihaan).
func _gasthaus_sleep() -> void:
	if money < GASTHAUS_PRICE:
		_show_message("Rahat ei riitä Gasthausiin (%s €)." % _eur(GASTHAUS_PRICE), 2.5)
		return
	money -= GASTHAUS_PRICE
	Sfx.play("coin", -4.0)
	tilat.first("gasthaus", 0.4)
	_gasthaus_morning("Nukuit Vaalan Gasthausissa kympillä. Lakanat oli puhtaat ja aamukahvi kuului hintaan.\n",
		"Huomenta Vaalasta! Gasthausin aamukahvit juotu, mopo odottaa pihassa. Paapeliin on n. 11 km.")


## Yö Gasthausissa (maksettu tai huijauskoodilla): päivä vaihtuu, aamu alkaa Gasthausin pihasta mopon selästä.
func _gasthaus_morning(intro: String, msg: String) -> void:
	_santtu_home()
	mokki.ensure_built()  # huijauskoodilla Saloisista: mökin pihaa (yön kirjanpito, mopon parkki) ei ole vielä tehty
	if _in_vaala:
		if mopo_trip.on_foot != null:
			walker_out.controls_enabled = false
			mopo_trip.on_foot = null
		mopo_trip.stop()
		_mopo_restore_hud()
		state = _vaala_state
	_new_day(mokki.porch_pos(0.9) - Vector3(0, 0.3, 0), false, intro, "gasthaus")
	# Aamu Vaalassa: mopo Gasthausin pihassa nokka kadulle, matka Paapeliin alkaa siitä.
	_start_mopo(false)
	mopo_trip.target = "paapeli"
	var vl: Node3D = mopo_trip.vaala
	var at: Vector3 = vl.door_pos("gasthaus")
	var out := Vector3.FORWARD
	for d in vl.doors:
		if d.id == "gasthaus":
			out = d.out
	var mp: CharacterBody3D = mopo_trip.mopo
	mp.position = at + out * 1.5 + Vector3(0, 0.6, 0)
	mp.rotation.y = atan2(-out.x, -out.z)
	mp.speed = 0.0
	# Matkamittari lähimmästä tien kohdasta (Gasthaus on yli 60 m Vaalantiestä, nearest() ei löydä sitä).
	var best := INF
	for i in vl.road.size():
		var d2 := Vector2(vl.road[i][0] - at.x, vl.road[i][2] - at.z).length_squared()
		if d2 < best:
			best = d2
			mopo_trip._sample = i
	_show_message(msg, 4.5)


## Auto ajoi mopon päälle: WASTED Vaalan tiellä, Päivin motkotus ja uusi päivä kotoa Saloisista.
## reason_in: valmis syy (huumekaupan riskit _rikos_loppu: "pidatys", "yliannos"); tyhjä = syy auton tai junan mukaan.
func _on_mopo_killed(cause := "car", reason_in := "") -> void:
	var walking: bool = mopo_trip.on_foot != null
	var at: Vector3 = walker_out.global_position if walking else mopo_trip.mopo.global_position
	var road_name: String = mopo_trip.status.get_slice("\n", 1).get_slice(" · ", 0)
	if walking:
		walker_out.controls_enabled = false
		mopo_trip.on_foot = null
	var reason := "Jäit %s alle %s (%s)." % ["junan" if cause == "train" else "auton", "jalan" if walking else "mopolla", road_name]
	if cause == "mummo":
		reason = "Rollaattorimummo huitaisi kepillä päähän Vaalan K-Marketin pihalla."
	if reason_in != "":
		reason = reason_in
	if state == "cutscene" or trailer_safe:
		return
	# Herätys lähemmästä paikasta: Gasthaus Vaalan keskustassa tai Paapeli (mökki). Päivi soittaa aamulla.
	var vl: Node3D = mopo_trip.vaala
	var here: Vector3 = mopo_trip.to_local(at)
	var gast: Vector3 = vl.door_pos("gasthaus")
	var to_gast := Vector2(here.x - gast.x, here.z - gast.z).length() < Vector2(here.x - vl.mokki_mopo.x, here.z - vl.mokki_mopo.z).length()
	var out := Vector3.FORWARD
	for d in vl.doors:
		if d.id == "gasthaus":
			out = d.out
	_mopo_restore_hud()
	_santtu_home()
	state = "cutscene"
	_task_failed()
	player.controls_enabled = false
	_hud.visible = false
	_day_end = {"pidatys": "poliisi", "yliannos": "ulko"}.get(cause, "auto")
	if has_flowers:
		has_flowers = false
		_morning_info.append("Kukkakimppu lytistyi jossain matkalla.")
	mopo_trip.stop()
	var wake: Vector3
	var face: Vector3
	var place: String
	if to_gast:
		wake = mopo_trip.to_global(gast + out * 2.2)
		face = out
		place = "Aamu Gasthausin pihassa, Vaala. Kaikki paikat on kipeinä."
	else:
		wake = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
		face = wake - mokki.gpos(Vector3(Mokki.COTTAGE_LOCAL.x, 0, Mokki.COTTAGE_LOCAL.y))  # kuistilta poispäin mökistä
		face.y = 0.0
		place = "Aamu Paapelin kuistilla. Kaikki paikat on kipeinä."
	cutscene.wasted_phone(at, reason, cause, wake, face, place, func() -> void:
		if to_gast:
			_gasthaus_morning("Heräsit Gasthausin huoneesta. Joku oli kantanut sut sinne.\n",
				"Gasthaus, Vaala. Mopo on pihassa, matka Paapeliin alkaa tästä.")
		else:
			state = _vaala_state
			_mopo_end_quiet()
			_new_day(mokki.porch_pos(0.9) - Vector3(0, 0.3, 0), true, "Heräsit Paapelin kuistilta. Joku oli tuonut sut ja mopon pihaan.\n"))


## Kännissä kumoon: kipua ja nolous, mopo nostetaan tielle ja matka jatkuu.
func _on_mopo_crashed(reason: String) -> void:
	tilat.add("kipu", -0.15)
	tilat.add("moraali", -0.05)
	_show_message(("Mopo ojassa! Kännissä ajo ei ole helppoa." if reason == "ditch"
		else "Pää edellä päin! Kännissä ajo on vaarallista.") + " Mopo pystyyn ja matka jatkuu.", 3.0)


func _mopo_restore_hud() -> void:
	_in_vaala = false
	if mokki.mopo_parked != null:
		mokki.mopo_parked.visible = true
	_mopo_label.visible = false
	_compass.cache_text = ""
	_compass.has_cache = false


func _on_mopo_finished(_result: String) -> void:
	_advance_clock(HOP_MOPO)
	_show_message("Mopo parkissa Paapelin pihassa.", 2.5)
	_mopo_end()


## Mopomatka loppuu ilman viestiä ja tallennusta (päivä vaihtuu heti perään).
func _mopo_end_quiet() -> void:
	_santtu_home()
	mopo_trip.stop()
	_mopo_restore_hud()
	walker_out.velocity = Vector3.ZERO
	walker_out.visible = true
	_set_avatar(walker_out)


func _mopo_end() -> void:
	_santtu_home()
	mopo_trip.stop()
	_mopo_restore_hud()
	state = _vaala_state
	walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.2, 0.4, 0.3))
	walker_out.velocity = Vector3.ZERO
	walker_out.visible = true  # jalan Vaalassa käynyt kävelijä piilotettiin selkään noustessa
	walker_out.controls_enabled = true
	_set_avatar(walker_out)
	_save_game()


## Löylyssä käynti: lyhyt tunnelmapala terassilla, höyryä ja tilaisuuden tullen hörppy kaljaa.
## Löylyt savusaunassa tai mökin sisäsaunassa (indoor): välianimaatio, jossa Santtu tulee kylmien kaljojen kanssa
## (omia kaljoja ei kulu).
func _sauna_cutscene(indoor := false) -> void:
	var hide: Array
	if indoor:
		mokki_int.busy = true
		mokki_int.walker.controls_enabled = false
		hide = mokki_int.cutscene_nodes()
	else:
		_mokki_prev = state
		state = "cutscene"
		player.controls_enabled = false
		hide = mokki.santtu_nodes()  # pihan Santtu tulee löylyihin
		if mokki.sauna_fixed:  # korjatun savusaunan löylyt: tarinan vaihe ja onnellinen loppu
			tilat.first("savusauna_loylyt", 0.3)
			_ending("savusauna")
	_hud.visible = false
	var frame: Transform3D = mokki_int.global_transform if indoor else mokki.sauna_frame()
	var lay: Dictionary = mokki_int.sauna_layout() if indoor else {}
	cutscene.sauna_relax(frame, false, func() -> void:
		walker_out.stamina = 100.0
		walker_out.exhausted = false
		tilat.first("sisasauna" if indoor else "savusauna", 0.4 if not indoor else 0.2)
		if indoor:
			if _once_today("sisasauna"):
				tilat.add("stressi", 0.2)
				tilat.add("vasymys", 0.2)
				tilat.add("kipu", 0.1)
		elif _once_today("sauna"):
			tilat.add("stressi", 0.3)
			tilat.add("vasymys", 0.3)
			tilat.add("kipu", 0.2)
			tilat.add("vireys", 0.2)
		tilat.add("moraali", 0.1)  # Santun kylmä kalja löylyn päälle
		if indoor:
			mokki_int.busy = false
			mokki_int.walker.activate()
		else:
			state = _mokki_prev
			player.controls_enabled = true
			player.activate_camera()
		_hud.visible = true
		_show_message("%s Kunto palautui." % ("Sisäsaunan löylyt ja Santun kaljat!" if indoor else "Löyly virkistää!"), 2.5),
		lay, true, hide)


## Mökin sisälle: oma tasku ja kävelijä kuten kaupassa; vaarat pysähtyvät sisällä oloajaksi.
func _enter_mokki(door := "ovi") -> void:
	_mokki_prev = state
	state = "in_mokki"
	player.controls_enabled = false
	player.speed = 0.0
	tilat.first("mokki_sisalla", 0.2)
	mokki_int.enter(door)
	mokki_int.set_wine(_mwine_stage())
	Sfx.play("door", -3.0)


func _on_mokki_exited() -> void:
	if hommat.progress.get("kahvi_keitetty", false) and not hommat.progress.get("kahvi_vietu", false) and _carry == "":
		_set_carry("kahvi")
	mokki_int.leave()
	Sfx.play("door_close", -3.0)
	state = _mokki_prev
	walker_out.global_position = mokki.porch2_pos(0.9) if mokki_int.exit_door == "ovi2" else mokki.porch_pos(0.9)
	walker_out.rotation.y = mokki.rotation.y + PI  # selkä ovelle, katse pihalle ja järvelle (+Z)
	walker_out.velocity = Vector3.ZERO
	walker_out.controls_enabled = true
	walker_out.activate_camera()


## Kerrossängyssä nukkuminen: päivä päättyy ja uusi alkaa mökin kuistilta (mökki on turvapaikka).
func _on_mokki_slept() -> void:
	if hommat.active and not hommat.all_done():
		hommat.add_hermo(Hommat.HERMO_SLEEP)
		if hommat.furious():
			mokki_int.say("Nukkumaan ja hommat kesken? Ei käy! Pekka tulee hakemaan.", false)
			_hommat_evict()
			return
		mokki_int.say("Hommat jäi kesken... No, nuku nyt. Huomenna parempi.", false)
	if hommat.active:
		var st: int = hommat.stars_now()
		hommat.add_review(day, st)
		hommat.carry = hommat.hermo * 0.5 if st < 5 else 0.0
	hommat.nights += 1
	mokki_int.leave()
	tilat.add("vasymys", 0.3)  # hyvät unet näkyvät vielä päivän tuloksessa
	_slept_mokki = true
	_new_day(mokki.porch_pos(0.9) - Vector3(0, 0.3, 0), false, "Nukuit yön Santun mökillä kerrossängyssä.\n")


## Mökin sisätoiminnot: tilavaikutukset (kerran päivässä) ja viestit.
func _on_mokki_acted(kind: String) -> void:
	match kind:
		"saappaat":
			_toggle_boots("mokki")
		"vaatekaappi":
			_open_wardrobe(["tyovaatteet", "tuulipuku"], "Paapelin vaatekaappi: työvaatteet vai tuulipuku?")
		"kahvi":
			_coffee()
			tilat.first("suodatinkahvi")
			if _once_today("kahvi"):
				tilat.add("vireys", 0.2)
				tilat.add("stressi", 0.1)
			if hommat.pending("kahvi") and not hommat.progress.get("kahvi_vietu", false):
				hommat.progress["kahvi_keitetty"] = true
				mokki_int.say("Musta, ei sokeria. Vie se mulle pihalle, mää istun kannolla.", false)
				_show_message("Suodatinkahvia! Kaadoit Santulle kupin mustaa: vie se pihalle (kävele, älä juokse).", 3.5)
			else:
				_show_message("Suodatinkahvia! Vireys nousee.", 2.5)
		"tiskit":
			_start_tiskit()
		"ronttonen":
			_start_ronttonen()
		"jaakaappi":
			if _once_today("jaakaappi"):
				food["piirakka"] = food.get("piirakka", 0) + 1
				_show_message("Santun jääkaapissa oli lihapiirakka. Otit sen evääksi (T syö).", 3.0)
			else:
				_show_message("Jääkaappi on tyhjä. Santtu: \"Kaupasta saa lisää!\"", 2.5)
			if not has_yeast and not mwine_locked:
				has_yeast = true
				_queue_message("Santun jääkaapin ovessa oli hiivapala. Otit sen mukaan (kotiviiniin).", 3.0)
		"sokeri":
			if mwine_locked:
				_show_message("Sokeria. Paapelilla ei tehdä enää viiniä, lupasitte.", 2.5)
			elif has_sugar:
				_show_message("Sokeripussi on jo mukana.", 2.0)
			else:
				has_sugar = true
				hommat.add_hermo(SUGAR_HERMO)
				mokki_int.say("Hei! Ne on mun kahvisokerit! ...No, mihin sää niitä tarviit?")
				Sfx.play("cloth", -6.0, 0.8)
				_show_message("Otit Santun sokeripussin. Santun hermot kiristyy.", 3.0)
		"sangot":
			_mwine_act()
		"takka":
			tilat.first("takka")
			if _once_today("takka"):
				tilat.add("stressi", 0.1)
			_show_message("Takka syttyi. Tupa lämpenee.", 2.5)
		"tv":
			if _once_today("tv"):
				tilat.add("stressi", 0.05)
				tilat.add("kokemus", -0.02)
			_show_message("\"%s\"" % TV_SHOWS.pick_random(), 3.0)
		"suihku":
			if _once_today("suihku"):
				tilat.add("vireys", 0.1)
				tilat.add("kipu", 0.05)
			Sfx.play("water", -6.0, 1.1, 3.0)  # suihku
			_show_message("Suihku virkistää.", 2.0)
		"wc":
			_open_wc_menu("mokki")
		"sauna":
			_sauna_cutscene(true)
		"pa":
			if mokki_int.pa_on:
				_pa_off()
			else:
				_start_pa()


## PA-laitteiden kytkentä (pa_game.gd) tuvassa. Tunnusmusiikki soi kaiuttimista jo säätäessä, ja onnistuneen
## kytkennän jälkeen se jää soimaan tuvassa (ja vaimeana pihalle), kunnes PA sammutetaan.
func _start_pa() -> void:
	if hommat.pending("pa"):
		mokki_int.say(hommat.line("pa", "tulee"))
	mokki_int.busy = true
	mokki_int.walker.controls_enabled = false
	_hud.visible = false
	var game := PaGame.new()
	game.level.connect(func(v: float) -> void:
		mokki_int.set_pa_level(v)
		mokki.set_pa_level(v))
	game.finished.connect(func(won: bool) -> void:
		var v: float = game.out_level
		game.queue_free()
		mokki_int.busy = false
		mokki_int.walker.controls_enabled = true
		_hud.visible = true
		mokki_int.set_pa(won, v)
		mokki.set_pa_level(v if won else 0.0)
		if not won:
			if game.strikes > 0:
				_show_message("PA jäi kytkemättä. Santtu pakkasi kamat. Yritä uudestaan rauhassa.", 3.0)
			return
		tilat.first("pa", 0.3)
		_hommat_complete("pa")
		if _once_today("pa"):
			tilat.add("moraali", 0.2)
			tilat.add("stressi", 0.15)
		mielihyva = clampf(mielihyva + 10.0, 0.0, 100.0)
		mokki_int.say("Nyt soi! Tää on se Normipäivän tunnari!")
		_show_message("PA soi! Tunnari pauhaa tuvassa, kunnes PA sammutetaan (E laitteilla).", 3.5))
	add_child(game)


func _pa_off() -> void:
	mokki_int.set_pa(false)
	mokki.set_pa_level(0.0)
	Sfx.play("rattle", -8.0, 1.6)
	mokki_int.say("No niin, hiljaista. Pääte ensin pois, sitten mikseri.")
	_show_message("PA sammutettu.", 2.0)


## Kalastus soutuveneellä (fish_game.gd): soutu Likasella, heitto, tärppi ja väsytys. Saalis savustimeen.
func _start_fishing(north := false) -> void:
	var boat: Node3D = mokki.north_boat if north else mokki.boat_parked
	_minigame_prev = state
	state = "minigame"
	player.controls_enabled = false
	player.speed = 0.0
	player.visible = false
	boat.visible = false
	_hud.visible = false
	var game := FishGame.new()
	if north:
		game.dock = mokki.north_dock
		game.dock_dir = mokki.north_dock_dir
	game.drunk = _hand_shake()
	game.finished.connect(func(got: Array) -> void:
		state = _minigame_prev
		player.visible = true
		player.activate_camera()
		player.controls_enabled = true
		boat.visible = true
		_hud.visible = true
		_after_fishing(got))
	mokki.add_child(game)


func _after_fishing(got: Array) -> void:
	tilat.first("kalastus", 0.3)
	tilat.add("stressi", 0.15)  # vesillä rauhoittuu
	if got.is_empty():
		_show_message("Ei saalista tällä kertaa. Järvi oli kaunis silti.", 2.5)
		return
	var names: Array = []
	for f in got:
		saalis.append({"type": "kala", "nom": f.nom})
		names.append("%s %s kg" % [f.nom, ("%.1f" % f.kg).replace(".", ",")])
	tilat.add("moraali", minf(0.06 * got.size(), 0.25))
	_show_message("Saalis: %s. %s" % [", ".join(names), "Vie kesäkeittiön savustimeen." if _at_mokki() else "Kalat kassissa."], 3.5)


## Mökin pohjoispuoli: Salmisen uimaranta, Ranta-Rosvo, Keskimmäisen laavu, tynnyrisauna ja laituri (mokki.gd).
const ROSVO_TEXT := "RANTA-ROSVO. Kerrotaan, että Salmisten rannoilla liikkui aikanaan rosvo, joka vei uimareiden eväät ja jätti tilalle kiitoskirjeen. Laatassa lukee: \"Älä jätä eväitä rannalle.\""


func _north_logic(p: Vector3) -> void:
	if not mokki.built or _hint.text != "" or player == bike or player.is_stunned() or state != "ulkona":
		return
	var e := Input.is_action_just_pressed("interact")
	var f := Input.is_action_just_pressed("mount")
	var near := func(local: Vector3, r: float) -> bool:
		if local == Vector3.ZERO:
			return false
		var g: Vector3 = mokki.to_global(local)
		return Vector2(p.x - g.x, p.z - g.z).length() < r
	if near.call(mokki.north_dock, 2.4):
		_hint.text = "[E] Soutuveneellä kalaan Keskimmäiselle · %s Hyppää uimaan" % Settings.cap("mount")
		if e:
			_start_fishing(true)
		elif f:
			_swim("Keskimmäinen", mokki.barrel_door)
		return
	if near.call(mokki.barrel_door, 2.6):
		_hint.text = "[E] Tynnyrisaunan löylyt ja pulahdus Keskimmäiseen"
		if e:
			_barrel_sauna()
		return
	if near.call(mokki.laavu_fire, 3.0):
		_hint.text = "[E] Istahda laavun nuotiolle%s" % (" (paista makkara)" if has_sausage else "")
		if e:
			_laavu_rest()
		return
	if near.call(mokki.beach_pos, 6.0):
		_hint.text = "[E] Uimaan: Salminen, maailman paras uimaranta"
		if e:
			_swim("Salminen", Vector3.ZERO)
		return
	if near.call(mokki.rosvo_pos, 2.5):
		_hint.text = "[E] Lue Ranta-Rosvon laatta"
		if e:
			tilat.first("ranta_rosvo", 0.2)
			_show_message(ROSVO_TEXT + ("" if "viski" in viina_found else
				"\nJalustan takana kivien välissä kiiltää jotain..."), 6.0)


## Uinti (Salminen tai laiturilta): kunto palautuu, stressi laskee; saunan jälkeen vilvoittelu tuntuu parhaalta.
func _swim(where: String, _from: Vector3) -> void:
	Sfx.play("water", -2.0)
	walker_out.stamina = 100.0
	walker_out.exhausted = false
	var after_sauna := _barrel_sauna_t > 0.0 and Time.get_ticks_msec() / 1000.0 - _barrel_sauna_t < 180.0
	if _once_today("uinti_" + where):
		tilat.add("stressi", 0.2)
		tilat.add("vireys", 0.25)
		tilat.add("moraali", 0.15 if where == "Salminen" else 0.08)
	tilat.first("uinti_" + where.to_lower(), 0.3)
	if where == "Salminen":
		_salminen_swim()
	elif after_sauna:
		_show_message("Löylyistä suoraan Keskimmäiseen! Kylmä vesi kihelmöi, ja maailma on taas kohdallaan.", 4.0)
		tilat.add("stressi", 0.1)
	else:
		_show_message("Hyppäsit laiturilta Keskimmäiseen. Vesi on raikasta! Kunto palautui.", 3.0)


var _barrel_sauna_t := -1.0


## Järviseudun välianimaatiot ja minipelit mökillä jalan tai mopomatkalla (Vaalan maailma): pelaaja pysähtyy,
## vaarat tai mopomatka tauolle ja HUD piiloon; lopuksi takaisin samaan tilaan.
var _act_prev := ""


func _act_begin(as_state := "cutscene") -> void:
	_act_prev = state
	state = as_state
	_hint.text = ""
	_hud.visible = false
	if _in_vaala:
		mopo_trip.park_safe()  # ei järveen ajettua mopoa uinnin ajaksi veteen
		if mopo_trip.on_foot == null:
			_mopo_dismount()  # mopon selästä: toiminnon jälkeen jatketaan jalan mopon vierestä
		mopo_trip.stop()
		_mopo_foot_inside()
		_mopo_label.visible = false
		_compass.visible = false
	else:
		player.controls_enabled = false
		player.speed = 0.0
	

func _act_end() -> void:
	state = _act_prev
	_hud.visible = true
	if _in_vaala:
		_mopo_label.visible = true
		_compass.visible = true
		_mopo_resume()
	else:
		player.controls_enabled = true
		player.activate_camera()


## Salmisen uinti välianimaationa: kahlaus hiekkapohjalle, uintia ja sukeltelua kirkkaassa vedessä.
func _salminen_swim() -> void:
	_act_begin()
	var frame: Transform3D
	var wl: float
	var ground: Callable
	if _in_vaala:
		var vl: Node3D = mopo_trip.vaala
		frame = vl.beach_frame()
		wl = vl.to_global(Vector3(0, vl.beach_wl, 0)).y
		ground = func(g: Vector3) -> float:
			var l: Vector3 = vl.to_local(g)
			return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z)).y
	else:
		frame = mokki.beach_frame()
		wl = mokki.beach_water_y()
		ground = func(g: Vector3) -> float:
			var l: Vector3 = mokki.to_local(g)
			return mokki.to_global(Vector3(l.x, Mokki.h(l.x, l.z), l.z)).y
	cutscene.swim_dive(frame, wl, ground, func() -> void:
		_act_end()
		_show_message("Pulahdit Salmiseen ja sukeltelit hiekkapohjalla. Lämmin pintavesi ja hiljaisuus: maailman paras uimaranta, ei epäilystäkään.", 4.0))


## Tynnyrisauna Keskimmäisen rannassa: löylyt välianimaationa (sauna on aina lämmin), Santtu tulee kylmien kaljojen
## kanssa kuten savusaunassa, sitten pulahdus laiturilta.
func _barrel_sauna() -> void:
	_act_begin()
	var frame: Transform3D = mopo_trip.vaala.barrel_frame() if _in_vaala else mokki.barrel_frame()
	cutscene.sauna_relax(frame, false, func() -> void:
		walker_out.stamina = 100.0
		walker_out.exhausted = false
		_barrel_sauna_t = Time.get_ticks_msec() / 1000.0
		if _once_today("tynnyrisauna"):
			tilat.add("stressi", 0.3)
			tilat.add("vasymys", 0.3)
			tilat.add("kipu", 0.2)
		tilat.first("tynnyrisauna", 0.3)
		tilat.add("moraali", 0.1)  # Santun kylmä kalja löylyn päälle
		_act_end()
		_show_message("Tynnyrisaunan löylyt ja Santun kaljat! %s" % ("Salmisessa pääsee vilvoittelemaan." if _in_vaala else
			"Laiturilta pääsee vilvoittelemaan (%s)." % Settings.cap("mount")), 4.0),
		Cutscene.SAUNA_TYNNYRI, true, [] if _in_vaala else mokki.santtu_nodes())


var _uitto_sauna_t := -1.0


## Uiton sauna (Vaalan Sahanranta, vaala.gd _build_uitto): hirsisaunan löylyt välianimaationa, sitten vilvoittelu laiturilta.
func _uitto_sauna() -> void:
	_act_begin()
	var vl: Node3D = mopo_trip.vaala
	cutscene.sauna_guest = "helena" if helena_vaalassa else ""
	cutscene.sauna_relax(vl.uitto_sauna_frame(), false, func() -> void:
		walker_out.stamina = 100.0
		walker_out.exhausted = false
		_uitto_sauna_t = Time.get_ticks_msec() / 1000.0
		if _once_today("uittosauna"):
			tilat.add("stressi", 0.3)
			tilat.add("vasymys", 0.3)
			tilat.add("kipu", 0.2)
		tilat.first("uittosauna", 0.3)
		tilat.add("moraali", 0.1)  # Santun kylmä kalja löylyn päälle
		_act_end()
		_show_message("Uiton saunan löylyt ja %s kylmät kaljat! Laiturilta pääsee vilvoittelemaan Oulujärveen." % ("Helenan" if helena_vaalassa else "Santun"), 4.0),
		{"title": "UITON SAUNA", "intro": "Vanha hirsisauna Oulujärven rannalla. Kiuas hehkuu ja piipusta nousee savu."}, true)


## Uinti Oulujärveen Uiton laiturin vieressä: kahlaus, uintia ja sukellus; saunan jälkeen vilvoittelu tuntuu parhaalta.
func _uitto_swim() -> void:
	var after_sauna := _uitto_sauna_t > 0.0 and Time.get_ticks_msec() / 1000.0 - _uitto_sauna_t < 180.0
	_act_begin()
	var vl: Node3D = mopo_trip.vaala
	var wl: float = vl.to_global(Vector3(0, vl.uitto_wl, 0)).y
	var ground := func(g: Vector3) -> float:
		var l: Vector3 = vl.to_local(g)
		return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z)).y
	cutscene.swim_dive(vl.uitto_beach_frame(), wl, ground, func() -> void:
		walker_out.stamina = 100.0
		walker_out.exhausted = false
		if _once_today("uinti_uitto"):
			tilat.add("stressi", 0.2)
			tilat.add("vireys", 0.25)
			tilat.add("moraali", 0.1)
		tilat.first("uinti_oulujarvi", 0.3)
		_act_end()
		if after_sauna:
			_show_message("Löylyistä suoraan Oulujärveen! Vesi puraisee, ja maailma on taas kohdallaan.", 4.0)
			tilat.add("stressi", 0.1)
		else:
			_show_message("Pulahdit Oulujärveen Uiton laiturin vierestä. Raikasta! Kunto palautui.", 3.5),
		"OULUJÄRVI", "Uiton rannassa. Vesi on kirkasta ja viileää.", "Uiton laituri ja sauna jäivät rantaan.")


## Laavun nuotio: makkara mukana -> makkaranpaisto välianimaationa, muuten istahdus lepuuttaa.
func _laavu_rest() -> void:
	walker_out.stamina = 100.0
	walker_out.exhausted = false
	tilat.first("laavu", 0.3)
	if has_sausage:
		has_sausage = false
		_act_begin()
		var pit: Vector3
		var lake: Vector3
		if _in_vaala:
			var vl: Node3D = mopo_trip.vaala
			pit = vl.to_global(vl.laavu_fire)
			lake = vl.global_basis * Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y)
		else:
			var lay: Dictionary = Mokki.keskimmainen_layout()
			pit = mokki.to_global(mokki.laavu_fire)
			lake = mokki.global_basis * Vector3(lay.d.x, 0, lay.d.y)
		cutscene.makkara(pit, lake, func() -> void:
			_eat(0.5)
			tilat.first("makkaranpaisto", 0.3)
			tilat.add("moraali", 0.1)
			if _once_today("laavu"):
				tilat.add("stressi", 0.15)
			_act_end()
			_show_message("Makkara paistettu laavun nuotiolla. Ei parempaa eväsretkeä!", 3.5))
		return
	if _once_today("laavu"):
		tilat.add("stressi", 0.15)
	_show_message("Istahdit laavulle. Nuotio rätisee, ja Keskimmäisen pinta kimaltaa. Makkaraa ei ole mukana (K-Marketista saa).", 3.5)


## Kalastus Keskimmäisellä mopomatkalla: sama minipeli kuin mökillä, mökin kehys kuvattuna pelin rannalle.
func _start_fishing_vaala() -> void:
	var vl: Node3D = mopo_trip.vaala
	_act_begin("minigame")
	var boat: Node3D = vl.north_boat()
	boat.visible = false
	var fr := Node3D.new()
	vl.add_child(fr)
	fr.transform = vl.north_frame
	var game := FishGame.new()
	var dk: Array = vl.north_dock_local()
	game.dock = dk[0]
	game.dock_dir = dk[1]
	game.drunk = _hand_shake()
	game.finished.connect(func(got: Array) -> void:
		boat.visible = true
		fr.queue_free()
		_act_end()
		_after_fishing(got))
	fr.add_child(game)


## Muskelivene (muskelivene.gd): ajelu Oulujärvellä sataman tai lavan laiturista (`from` = "satama" | "lava"); molemmilla
## laitureilla odottaa vene, ja ajon voi päättää kumpaan tahansa laituriin. Mopo jää satamaan, HUD (tilat) pysyy näkyvissä ja
## kävelijä nousee sen laiturin kärkeen, johon ajo päättyi. Lavan laiturista noustaan lavan pihalle ilman leimaa (pummi).
## Paikkaa ei tallenneta veneestä (tallennus pitää Saloisten paikan).
func _start_boat_vaala(from := "satama") -> void:
	var vl: Node3D = mopo_trip.vaala
	_act_begin("minigame")
	_hud.visible = true
	var boats: Array[Node3D] = [vl.satama_boat, vl.lava_boat]
	var tfs: Array[Transform3D] = [vl.satama_boat_tf, vl.lava_boat_tf]
	var docks: Array[Vector3] = [vl.satama_dock, vl.lava_dock]
	var i0 := 1 if from == "lava" and vl.lava_boat != null else 0
	if vl.lava_boat == null:
		boats.resize(1)
		tfs.resize(1)
		docks.resize(1)
	boats[i0].visible = false
	var game := Muskelivene.new()
	game.vaala = vl
	game.drunk = _hand_shake()
	game.start = tfs[i0]
	game.berths = tfs
	game.finished.connect(func(_pos: Vector3) -> void:
		for b in boats:
			b.visible = true
		var di: int = clampi(game.docked, 0, docks.size() - 1)
		walker_out.global_position = vl.to_global(docks[di] + Vector3(0, 0.6, 0))
		walker_out.velocity = Vector3.ZERO
		_mopo_dry = walker_out.global_position
		game.queue_free()
		_act_end()
		tilat.first("muskelivene", 0.3)
		if _once_today("muskelivene"):
			tilat.add("stressi", -0.1)
		if di == 1 and _lava_pass_now() == "":
			tilat.first("pummi_lava", 0.3)
			_lava_pass = "pummi"
			_lava_pass_day = day
			_show_message("Rantauduit lavan laituriin ilman lippua! Leimaa ei ole: varo portsaria ja sen katsetta.", 4.5))
	vl.add_child(game)
	_minimap.player = game.get_child(0)
	_paper.player = game.get_child(0)
	_compass.player = game.get_child(0)


## Viinakätkön avaus (Mokki.VIINA[i]): pullo reppuun ja nimi lokikirjaan.
func _open_viina(i: int) -> void:
	var c: Dictionary = Mokki.VIINA[i]
	if c.id in viina_found:
		return
	viina_found.append(c.id)
	viina_pullot += 1
	tilat.first("viinakatko", 0.3)
	if viina_found.size() == Mokki.VIINA.size():
		tilat.add("moraali", 0.2)
		Sfx.play("win_small")
	else:
		Sfx.play("pickup", -4.0, 0.8)
	_show_message("Viinakätkö löytyi %s! Laatikossa %s. Kirjoitit nimesi lokikirjaan. (%d / %d)%s" % [c.spot, c.desc,
		viina_found.size(), Mokki.VIINA.size(), "\nKaikki kätköt löydetty!" if viina_found.size() == Mokki.VIINA.size() else ""], 4.0)
	_save_game()


## Metsästyslava riistapolulla: E nousee lavalle, ja metsästys on FPS-minipeli (hunt_game.gd).
func _hunt_logic(e: bool) -> void:
	_hint.text = "[E] Nouse metsästyslavalle (haulikko, %d patruunaa)" % HuntGame.SHELLS
	if e:
		_start_hunt()


func _start_hunt() -> void:
	if hommat.pending("metsastys"):
		mokki.santtu_teleport(Mokki.HUNT_LOCAL + Vector3(1.6, 0, 1.2), Vector3(Mokki.HUNT_GLADE.x, 0, Mokki.HUNT_GLADE.y))
		_show_message("Santtu tuli mukaan lavan juurelle: \"%s\"" % hommat.line("metsastys", "tulee"), 3.0)
	_minigame_prev = state
	state = "minigame"
	player.controls_enabled = false
	player.speed = 0.0
	player.visible = false
	_hud.visible = false
	var game := HuntGame.new()
	game.finished.connect(func(bag: Array, moose: bool) -> void:
		state = _minigame_prev
		player.visible = true
		player.activate_camera()
		player.controls_enabled = true
		_hud.visible = true
		_after_hunt(bag, moose))
	mokki.add_child(game)


func _after_hunt(bag: Array, moose: bool) -> void:
	tilat.first("metsastys", 0.3)
	mokki.santtu_go_home()
	if moose:
		tilat.add("moraali", -0.3)
		tilat.add("stressi", -0.3)
		mokki.say("Ammuit HIRVEN? Ei meillä oo lupaa! Nyt tulee riistanvalvoja...", 4.0)
		if hommat.active:
			hommat.add_hermo(30.0)
	elif not bag.is_empty():
		_hommat_complete("metsastys")
	var names: Array = []
	for k in bag:
		var nom: String = HuntGame.SPECIES[k].nom
		saalis.append({"type": "riista", "nom": nom})
		names.append(nom)
	if not bag.is_empty():
		tilat.add("moraali", minf(0.05 * bag.size(), 0.2))
		tilat.add("stressi", 0.1)
		_show_message("Saalis: %s. Vie kesäkeittiön savustimeen." % ", ".join(names), 3.5)
	elif not moose:
		_show_message("Ei saalista tällä kertaa. Metsä oli hiljainen.", 2.5)


## Tikanheitto mökin pihalla (darts_game.gd): 3 x 3 tikkaa, verrataan Santun tulokseen. Humala heiluttaa kättä.
func _start_darts(mode := "darts") -> void:
	_minigame_prev = state
	state = "minigame"
	player.controls_enabled = false
	player.speed = 0.0
	player.visible = false
	_hud.visible = false
	var game := DartsGame.new()
	game.mode = mode
	game.board_center = Mokki.mtikka_board_center() if mode == "mokki" else Mokki.dart_board_center()
	game.drunk = _hand_shake()
	game.finished.connect(func(total: int, santtu: int) -> void:
		state = _minigame_prev
		player.visible = true
		player.activate_camera()
		player.controls_enabled = true
		_hud.visible = true
		_after_darts(total, santtu, mode))
	mokki.add_child(game)


func _after_darts(total: int, santtu: int, mode := "darts") -> void:
	if total < 0:
		return
	tilat.first("tikka" if mode == "darts" else "mokkitikka")
	var record := total > (tikka_ennatys if mode == "darts" else mtikka_ennatys)
	if record:
		if mode == "darts":
			tikka_ennatys = total
		else:
			mtikka_ennatys = total
	if total > santtu:
		tilat.first("tikka_voitto" if mode == "darts" else "mokkitikka_voitto", 0.2)  # päiväkirjan Tikkamestari
		tilat.add("moraali", 0.15)
		tilat.add("keskittyminen", 0.1)
		mokki.say("No voi perkele, voitit mut tikassa!", 3.0)
	else:
		mokki.say("Heh, tikassa mää oon ollu aina parempi.", 3.0)
	_show_message("%s: %d pistettä (Santtu %d)%s" % ["Tikkaa" if mode == "darts" else "Mökkitikkaa", total, santtu,
		", uusi ennätys!" if record else ""], 3.0)
	_save_game()


## Pihapingis Santtua vastaan (pingis_game.gd): Street Fighter -näyttämö kaukana kartan ulkopuolella.
func _start_pingis() -> void:
	_mokki_prev = state
	state = "cutscene"
	player.controls_enabled = false
	player.speed = 0.0
	_hud.visible = false
	Sfx.play("pickup", -6.0, 1.3)
	var game := PingisGame.new()
	game.position = PINGIS_POS
	game.finished.connect(func(won: bool, me: int, him: int) -> void:
		game.queue_free()
		state = _mokki_prev
		player.activate_camera()
		player.controls_enabled = true
		_hud.visible = true
		tilat.first("pingis", 0.3)
		if won:
			tilat.first("pingis_voitto", 0.3)
		tilat.add("stamina", -0.1)
		tilat.add("nalka", -0.05)
		if _once_today("pingis"):
			if won:
				tilat.add("moraali", 0.2)
				tilat.add("keskittyminen", 0.15)
				tilat.add("stressi", 0.1)
			else:
				tilat.add("stressi", 0.05)
				tilat.add("moraali", -0.05)
		mokki.say("Hyvä peli! Kahvit on keittiössä." if won else "Heh, pingismestari pitää pintansa!")
		_show_message("%s pihapingiksen eräin %d–%d." % ["Voitit" if won else "Hävisit", me, him], 3.0))
	add_child(game)


## Offset-savustin: raaka saalis sisään, halkoja tulipesään ja lämpö kohdalleen, lopuksi savustetut
## eväiksi (syödään T:llä). Makkaran paisto hoituu kerralla kuten ennenkin.
func _smoker_logic(e: bool) -> void:
	if smoker_load.is_empty():
		if has_sausage and not sausage_done:
			_hint.text = "[E] Paista makkara kesäkeittiön savustimessa"
			if e:
				sausage_done = true
				_eat(0.5)
				tilat.first("savustin", 0.3)
				tilat.add("stressi", 0.1)
				Sfx.play("whoosh", -6.0, 0.4)
				_show_message("Savustettu makkara! Nam.", 2.5)
		elif not saalis.is_empty():
			var n := mini(saalis.size(), SMOKER_LOAD_MAX)
			_hint.text = "[E] Laita savustimeen: %s" % ", ".join(saalis.slice(0, n).map(func(c): return c.nom))
			if e:
				smoker_load = saalis.slice(0, n)
				saalis = saalis.slice(n)
				smoker_progress = 0.0
				smoker_burnt = 0.0
				Sfx.play("door_close", -6.0, 1.3)
				_show_message("Saalis ritilällä. Lisää halkoja tulipesään (E) ja pidä lämpö 80–120 °C:ssa.", 3.5)
		else:
			_hint.text = "Kesäkeittiö ja offset-savustin. Makkaran saa K-Marketista, kalaa laiturilta ja riistaa metsästyslavalta."
		return
	if smoker_progress >= 1.0:
		_hint.text = "[E] Ota savustetut pois (%d kpl)" % smoker_load.size()
		if e:
			var key := ""
			for c in smoker_load:
				key = "karrella" if smoker_burnt >= 1.0 else ("savukala" if c.type == "kala" else "savuriista")
				food[key] = food.get(key, 0) + 1
			tilat.first("savustus", 0.3)
			tilat.add("stressi", 0.1)
			if smoker_burnt >= 1.0:
				if hommat.pending("savustus"):
					_santtu_line("Hiiltä! Tuota ei syö koirakaan. Uusiks.", true)
			else:
				tilat.first("savustus_onnistui", 0.0)  # Eräjorma
				_hommat_complete("savustus")
			Sfx.play("win_small", -6.0)
			_show_message("Karrelle meni, mutta syötävää se on. T syö." if smoker_burnt >= 1.0 else
				"Kullankeltaista savukalaa ja riistaa! Syö T:llä, kun nälkä yllättää.", 3.5)
			smoker_load.clear()
		return
	var status := "liian kylmä"
	if smoker_temp > 135.0:
		status = "LIIAN KUUMA!"
	elif smoker_temp > 120.0:
		status = "kuuma"
	elif smoker_temp >= 80.0:
		status = "sopiva"
	elif smoker_temp >= 60.0:
		status = "viileä"
	_hint.text = "Savustin %d °C (%s) · savustus %d %%%s · [E] lisää halko" % [roundi(smoker_temp), status,
		floori(smoker_progress * 100.0), " · karrelle %d %%" % floori(smoker_burnt * 100.0) if smoker_burnt > 0.0 else ""]
	if e:
		if smoker_fuel <= 0.01 and smoker_temp < 40.0:
			_show_message("Tuli syttyy tulipesään.", 1.5)
		smoker_fuel = minf(smoker_fuel + SMOKER_LOG, 1.2)
		Sfx.play("whoosh", -6.0, 0.5)


## Savustimen lämpö seuraa polttoainetta viiveellä (offset-tulipesä), ja savustus etenee lämmön mukaan.
func _smoker_tick(delta: float) -> void:
	if not mokki.built:
		return
	smoker_fuel = maxf(0.0, smoker_fuel - SMOKER_BURN * delta)
	var target := 18.0 + 200.0 * smoker_fuel
	smoker_temp += (target - smoker_temp) * (1.0 - exp(-delta / 4.0))
	mokki.set_smoker(smoker_temp)
	if smoker_load.is_empty() or smoker_progress >= 1.0:
		return
	var rate := 0.0
	if smoker_temp > 135.0:
		rate = 0.6
		smoker_burnt += delta * 0.15
	elif smoker_temp >= 80.0 and smoker_temp <= 120.0:
		rate = 1.0
	elif smoker_temp >= 60.0:
		rate = 0.5
	smoker_progress = minf(1.0, smoker_progress + rate * delta / SMOKER_TIME)
	if smoker_progress >= 1.0:
		Sfx.play("alert", -6.0, 1.2)
		mokki.say("Savustin on valmis! Tuoksuu jo tänne asti.")


## Sahaus FPS-minipelinä (saw_game.gd): jokainen katkaistu pölkky kasvattaa pölkkyvarastoa.
func _start_saw() -> void:
	var sg := SawGame.new()
	sg.sawn.connect(func() -> void:
		kota_polkyt += 1
		tilat.first("sahaus")
		_wood_work())
	_start_kota_game(sg, Kota.SAW_LOCAL, 0.3, func() -> String:
		return "Sahattu %d pölkkyä! Pölkkyjä %d. Halko ne pilkkomispölkyllä kirveellä." % [sg.polkyt_made, kota_polkyt] \
			if sg.polkyt_made > 0 else "")


## Puiden teko (pölkky sahattu tai halottu): voimat kuluvat, mutta mieli rauhoittuu.
func _wood_work() -> void:
	tilat.add("stamina", -0.05)
	tilat.add("vasymys", -0.03)
	tilat.add("stressi", 0.05)


## Halonhakkuu FPS-minipelinä (chop_game.gd).
func _start_chop() -> void:
	var cg := ChopGame.new()
	cg.polkyt = kota_polkyt
	cg.split.connect(func(n: int) -> void:
		kota_polkyt -= 1
		tilat.first("halkominen")
		_wood_work()
		kota_halot += n)
	_start_kota_game(cg, Kota.CHOP_LOCAL, 0.0, func() -> String:
		return "Halottu %d halkoa! Halkoja %d. Vie ne kodan tulisijaan." % [cg.halot_made, kota_halot] \
			if cg.halot_made > 0 else "")


## Tarinatuokio kodassa: kamera kertojiin, repliikit puhekuplina ja tekstityksenä. E ohittaa repliikin.
var _story_end_frame := -1  # kodan tarina loppui tässä ruudussa (ohittava E ei aloita heti uutta)


## Videonauhurin tila: "tyhja" (ajastettavissa ennen klo 22), "ohi" (uutiset alkoivat ajastamatta), "ajastettu"
## (nauhoittaa tai odottaa klo 22) tai "valmis" (uutiset nauhalla, klo 22.25 jälkeen samana iltana).
func _tape_state() -> String:
	var awake := _awake_min()
	if _tape_day == day:
		return "valmis" if awake >= NEWS_END - DAY_START else "ajastettu"
	return "tyhja" if awake < NEWS_AT - DAY_START else "ohi"


func _vcr_hint(tape: String) -> String:
	match tape:
		"tyhja":
			return "[E] Ajasta video nauhoittamaan Kymppiuutiset (klo 22.00)"
		"ajastettu":
			return "Video on ajastettu: Kymppiuutiset klo 22.00. Punainen valo palaa." if _awake_min() < NEWS_AT - DAY_START \
				else "Video nauhoittaa Kymppiuutisia. Ei saa koskea!"
		"valmis":
			return "Kymppiuutiset on nauhalla. Kalja eteisen kaapista ja sohvalle!"
	return "Videonauhuri. Kymppiuutiset alkoi jo, eikä ajastusta ollu."


func _enter_shop() -> void:
	tilat.first("kauppa")
	_shop_prev = state
	state = "in_shop"
	player.controls_enabled = false
	player.speed = 0.0
	interior.money = money
	interior.price_mult = 1.0 - 0.1 * tilat.effect("moraali")
	interior.enter()
	Sfx.play("door", -3.0)


## Vaalan keskustan ovet (vaala.gd doors): kaupat, torin Zabuki ja Gasthaus.
func _on_vaala_door(id: String) -> void:
	if id.begins_with("kolmio_"):
		_kolmio_vaala_door(id)
		return
	match id:
		"kmarket":
			_enter_vaala_shop(id)
		"apteekki":
			_enter_apteekki()
		"asema":
			_enter_asema("vaala")
		"laituri":
			_show_message("Laituri. Juna ei enää vie Saloisiin.", 2.5)
		"katko":
			_take_cache("vaala")
		"apteekki_taka":
			_apteekki_taka()
		"klaffipoyta":
			_klaffi_found()
		"makasiini":
			_start_rasvanappi()
		"zabuki":
			_talk_open("zabuki", null)
		"tyokkari":
			_talk_open("tyokkari", null)
		"hotelli":
			_enter_hotel()
		"kokko":
			_kokko_visit()
		"veturitalli":
			_start_vvaala()
		"bileet", "pihanuoret":
			_nuoret_yard = id == "pihanuoret"
			_talk_open("nuoret", null)
		"portti":
			_lava_gate()
		"kiihdytys":
			_talk_open("mopopojat", null)
		"pummi":
			_pummi_lava()
		"gasthaus":
			_talk_open("gasthaus", null)
		"tynnyrisauna":
			_barrel_sauna()
		"vtaksi":
			_talk_open("taksi", null, "Kyytiä?")
		"uittosauna":
			_uitto_sauna()
		"uittouinti":
			_uitto_swim()
		"laavu":
			_laavu_rest()
		"kalastus":
			_start_fishing_vaala()
		"satama":
			_start_boat_vaala("satama")
		"lavalaituri":
			_start_boat_vaala("lava")
		"salminen":
			_swim("Salminen", Vector3.ZERO)
		"viski":
			for i in Mokki.VIINA.size():
				if Mokki.VIINA[i].id == "viski":
					_open_viina(i)


## Vaalan kaupat: sama kauppa kuin kylässä; K-Market Tervaportissa lisäksi Alkon hylly. Mopo jää oven eteen.
var _shop_vaala := false
var _shop_vaala_id := "kmarket"


func _enter_vaala_shop(id := "kmarket") -> void:
	mopo_trip.stop()
	_mopo_foot_inside()
	_shop_vaala = true
	_shop_vaala_id = id
	state = "in_shop"
	_mopo_label.visible = false
	_compass.visible = false
	interior.vaala = true
	interior.alko = id == "kmarket" and is_open("alko")
	interior.money = money
	interior.enter()
	if id == "kmarket" and not interior.alko:
		_queue_message(closed_text("alko").replace(".", ": hylly on lukossa ja ritilä edessä."), 3.0)
	Sfx.play("door", -3.0)
	tilat.first("kauppa_vaala", 0.2)
	_show_message("K-Market Tervaportti, Vaala. Alkon hylly vasemmalla seinällä.", 3.0)


func _on_vaala_shop_exited(bought: bool) -> void:
	interior.leave()
	interior.vaala = false
	_shop_vaala = false
	Sfx.play("door_close", -3.0)
	var got: Array[String] = []
	if interior.has_paid:
		has_sausage = has_sausage or interior.cart.has("makkara")
		has_matches = has_matches or interior.cart.has("tikut")
		has_chocolate = has_chocolate or interior.cart.has("suklaa")
		has_turbo = has_turbo or interior.cart.has("turbohiiva")
		has_sugar = has_sugar or interior.cart.has("sokeri")
		for k in ShopInterior.BAKERY:
			if interior.cart.has(k):
				food[k] = food.get(k, 0) + 1
		var bottles: int = interior.alko_count()
		_chase_viina = bottles if interior.stolen else 0
		if bottles > 0:
			viina_pullot += bottles
			got.append("pullo Koskenkorvaa" if bottles == 1 else "%d pulloa Koskenkorvaa" % bottles)
		for k in interior.bag:
			paivi_bag[k] = interior.bag[k]
	if bought:
		beers += 6
		got.push_front("kuutonen")
		if not interior.stolen:
			_koppa_first.call_deferred()
	var ran: bool = interior.stolen
	if ran:
		_chase_loot = {"kalja": bought, "cart": interior.cart.keys(), "bag": interior.bag.duplicate()}
	_reset_shop_visit()
	state = _vaala_state
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	if ran:
		_show_message("MAKSAMATTA ULOS! Kauppias juoksee perään – mopolla ei pääse karkuun!%s" % [
			("\nKassissa %s. Heitä kaljoja päin!" % " ja ".join(got)) if not got.is_empty() else ""], 4.0)
		_start_shop_chase(mopo_trip.vaala.to_global(mopo_trip.vaala.door_pos(_shop_vaala_id)), false)
	elif mopo_trip.on_foot != null:
		_show_message(("Kassissa %s." % " ja ".join(got)) if not got.is_empty() else "Takaisin ulos.", 3.0)
	else:
		_show_message(("Kassissa %s. Mopon kyytiin!" % " ja ".join(got)) if not got.is_empty() else "Takaisin mopon kyytiin.", 3.0)


## Vaalan apteekki: sisälle jalan (mopo jää oven eteen), tiskiltä käsikauppaa ja reseptillä kolmiolääkkeitä.
func _enter_apteekki() -> void:
	mopo_trip.stop()
	_mopo_foot_inside()
	state = "in_apteekki"
	_mopo_label.visible = false
	_compass.visible = false
	apteekki_int.enter()
	Sfx.play("door", -3.0)
	_show_message("Vaalan apteekki. Käsikauppaa saa ilman reseptiä, kolmiolääkkeet vain reseptillä. Reseptejä: %d." % reseptit, 3.5)


## Apteekin takaovi (vaala.gd, makasiini.gd _build_door): koputus avaa luukun, farmaseutti myy oksikodonia ja pervitiiniä
## ilman reseptiä kymmenkertaiseen hintaan. Luukku sulkeutuu keskustelun päättyessä (_talk_end).
var _taka_tween: Tween


func _apteekki_taka() -> void:
	Sfx.play("door", -3.0, 0.8)
	_taka_hatch(true)
	_talk_open("apteekki_taka", null)


func _taka_hatch(open: bool) -> void:
	var d: Node3D = mopo_trip.vaala.apteekki_back if mopo_trip != null and mopo_trip.vaala != null else null
	if d == null:
		return
	if _taka_tween != null:
		_taka_tween.kill()
	_taka_tween = create_tween()
	_taka_tween.tween_property(d.get_node("Ovi/Luukku"), "position:x", -0.5 + (Makasiini.HATCH_TRAVEL if open else 0.0), 0.35)


func _on_apteekki_exited() -> void:
	apteekki_int.leave()
	Sfx.play("door_close", -3.0)
	state = _vaala_state
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	_show_message("Takaisin ulos.", 2.0)


func _on_apteekki_acted(kind: String) -> void:
	if kind == "tiski":
		_talk_open("apteekki", null, "Mitäs saisi olla?")


## Apteekin osto: lääke menee reppuun (resepti kuluu ostettaessa), otetaan repusta tai T-valikosta (_take_laake).
func _on_apteekki(id: String, taka := false) -> Array:
	var m: Array = APTEEKKI_MENU[id]
	var price: float = m[1] * (APTEEKKI_TAKA_MULT if taka else 1.0)
	var rx: bool = m[2] and not taka
	if rx and reseptit <= 0:
		return ["Kolmiolääkkeisiin tarvitaan resepti. Ilman sitä en voi myydä.", "Reseptejä 0."]
	if money < price:
		return ["Ei riitä, valitettavasti." if not taka else "Ei riitä. Tule takaisin kun on.", "Rahaa %s €." % _eur(money)]
	money -= price
	if rx:
		reseptit -= 1
	laake[id] = laake.get(id, 0) + 1
	Sfx.play("pickup", -6.0, 0.8)
	var note := "%s reppuun, −%s €. Ota sitten, kun on sen aika." % [m[0], _eur(price)]
	if taka:
		return [["Pussiin ja taskuun. Et ole nähnyt minua.", "Luukku kiinni, kiitos."].pick_random(), note]
	if m[2]:
		note += " Reseptejä jäljellä %d." % reseptit
	return [["Ottakaa vesilasillinen mukaan. Seuraava!", "Kiitos, ja pikaista paranemista.", "Annostus pakkauksessa. Lukekaa se."].pick_random(), note]


## Lääkkeen ottaminen (reppu tai T): vaikutukset heti. Kolmiolääke ei sovi mopon selkään; pervitiini kiihdyttää
## liikkumista PERV_MIN peliminuuttia (_stat_effects).
func _take_laake(key: String) -> void:
	var id := _laake_base(key)
	var pot := _laake_pot(key)
	var m: Array = APTEEKKI_MENU[id]
	laake[key] -= 1
	if laake[key] <= 0:
		laake.erase(key)
	if m[3] != 0.0:
		tilat.add("kipu", -m[3] * pot)
	if m[4] > 0.0:
		tilat.add("humala", m[4] * pot)
	if m[5] > 0.0:
		tilat.add("moraali", m[5] * pot)
	_rikos_event("otto", {"key": key, "pot": pot})
	Sfx.play("pickup", -6.0, 0.8)
	var weak := " Jatkettu, teho %d %%." % roundi(pot * 100.0) if pot < 1.0 else ""
	match id:
		"opiaatti":
			_show_message("Kaikki pehmenee. Kipu katoaa ja maailma kallistuu. Ei ajeta mopolla!" + weak, 3.0)
		"perv":
			var mult := 1.0 + (PERV_MULT - 1.0) * pot
			var active := day * 1440.0 + clock_min < perv_until
			perv_mult = maxf(perv_mult, mult) if active else mult
			perv_until = day * 1440.0 + clock_min + PERV_MIN
			_show_message("Sydän jyskyttää ja jalat kulkee: vauhti +%d %% puoleksi tunniksi.%s" % [roundi((perv_mult - 1.0) * 100.0), weak], 3.0)
		_:
			_show_message("%s otettu. Kipu helpottaa." % m[0], 2.0)


## Reppuun kertyvät lääkeavaimet: jokainen lääke ja jatkettavien jatkoasteet ("id~n").
func _laake_keys() -> Array:
	var out := []
	for k in APTEEKKI_MENU:
		out.append(k)
		if LAAKE_JATKE.has(k):
			for t in range(1, LAAKE_JATKO_MAX + 1):
				out.append("%s~%d" % [k, t])
	return out


func _laake_base(key: String) -> String:
	return key.get_slice("~", 0)


func _laake_tier(key: String) -> int:
	return int(key.get_slice("~", 1)) if "~" in key else 0


func _laake_pot(key: String) -> float:
	return pow(0.5, _laake_tier(key))


func _laake_label(key: String) -> String:
	var n: String = APTEEKKI_MENU[_laake_base(key)][0]
	return n if _laake_tier(key) == 0 else "%s (jatkettu, teho %d %%)" % [n.trim_suffix(" ▲"), roundi(_laake_pot(key) * 100.0)]


## Jatkaminen (klaffipoyta.gd, reseptit.gd): huume ja jatke kuluvat, tilalle tulee reseptin mukainen määrä annoksia, joiden
## jatkoaste kasvaa reseptin cuts-arvolla (teho puolittuu per aste). recipe_id "" = huumeen oletusresepti (Burana/Panadol).
## puhdas: hoitajan lääkelaukulla jatkettu (laakelaukku.gd), syntyneet annokset kirjataan puhtaiksi (hs.lisaa_puhdas).
func _jatka_laake(key: String, recipe_id := "", puhdas := false) -> String:
	var base := _laake_base(key)
	if recipe_id == "":
		recipe_id = {"opiaatti": "oksi_burana", "perv": "perv_panadol"}.get(base, "")
	if recipe_id == "" or not Reseptit.RECIPES.has(recipe_id):
		return ""
	var rc: Dictionary = Reseptit.RECIPES[recipe_id]
	var agent: String = rc.agent
	if base != rc.drug or laake.get(key, 0) <= 0 or _craft_stock(agent) <= 0 or _laake_tier(key) + int(rc.cuts) > LAAKE_JATKO_MAX:
		return ""
	laake[key] -= 1
	if laake[key] <= 0:
		laake.erase(key)
	_craft_take(agent)
	var out := "%s~%d" % [base, _laake_tier(key) + int(rc.cuts)]
	laake[out] = laake.get(out, 0) + int(rc.yield)
	craft_known[recipe_id] = true
	Sfx.play("pickup", -6.0, 0.7)
	var text := "%s → %d annosta, teho %d %%." % [rc.name, int(rc.yield), roundi(_laake_pot(out) * 100.0)]
	_show_message(text, 3.5)
	return text


## Jatkoaineet: laakereppu (Burana, Panadol, huumeet) tai K-auton tarvikkeet (sokeri, turbohiiva).
func _craft_stock(key: String) -> int:
	match key:
		"sokeri":
			return 1 if has_sugar else 0
		"turbohiiva":
			return 1 if has_turbo else 0
	return laake.get(key, 0)


func _craft_take(key: String) -> void:
	match key:
		"sokeri":
			has_sugar = false
		"turbohiiva":
			has_turbo = false
		_:
			laake[key] -= 1
			if laake[key] <= 0:
				laake.erase(key)


## Klaffipöydän reppu: kaikki lääkeavaimet, joita on, sekä sokeri ja turbohiiva.
func _craft_items() -> Array:
	var out := []
	for k in _laake_keys():
		if laake.get(k, 0) > 0:
			out.append(k)
	for k in ["sokeri", "turbohiiva"]:
		if _craft_stock(k) > 0:
			out.append(k)
	return out


func _craft_do(recipe_id: String, drug_key: String, puhdas := false) -> String:
	var r := _jatka_laake(drug_key, recipe_id, puhdas)
	return r if r != "" else "Ei onnistunut."


## Resepti avautuu, kun repussa on sekä huume että sen jatke (Minecraftin reseptikirja).
func _craft_learn() -> void:
	for id in Reseptit.IDS:
		var rc: Dictionary = Reseptit.RECIPES[id]
		if craft_known.has(id) or _craft_stock(rc.agent) <= 0:
			continue
		for k in _laake_keys():
			if _laake_base(k) == rc.drug and laake.get(k, 0) > 0:
				craft_known[id] = true
				_show_message("Uusi resepti reseptikirjassa: %s." % rc.name, 3.0)
				break


var _klaffi_game: CanvasLayer


func _start_klaffipoyta() -> void:
	if _klaffi_game != null or not klaffipoyta or state in ["fight", "cutscene", "minigame"]:
		return
	_act_begin()
	var g := Klaffipoyta.new()
	g.game = self
	g.finished.connect(func() -> void:
		_klaffi_game = null
		_act_end())
	add_child(g)
	_klaffi_game = g


## Klaffipöytä (Zabukin luukun vierestä Vaalassa tai Reipparin seinältä Saloisissa): poimitaan kerran, sen jälkeen pystytetään repusta.
func _klaffi_sync() -> void:
	if mopo_trip != null and mopo_trip.vaala != null and mopo_trip.vaala.klaffi_prop != null:
		mopo_trip.vaala.klaffi_prop.visible = not klaffipoyta


func _klaffi_found() -> void:
	klaffipoyta = true
	_klaffi_sync()
	Sfx.play("pickup", -4.0, 0.8)
	_craft_learn()
	_show_message("Taitettava klaffipöytä! Se mahtuu reppuun. Pystytä se repusta tai T:llä ja jatka lääkkeitä: opitut reseptit kirjautuvat pöydän reseptikirjaan.", 5.5)
	_save_game()


## Oulujärven lava: lavatanssit (lava_game.gd) lavan lattialla. Lippu maksetaan ovella; hyvä tanssi nostaa
## moraalia ja vähentää stressiä, kömpelökin ilta piristää. Mopo jää oven eteen.
var _lava_game: Node3D


func _enter_lava(free := false) -> void:
	if _lava_game != null:
		return
	if free or _lava_pass_now() != "":
		_lava_start()
		if _lava_pass_now() == "pummi" and _lava_game != null:
			_lava_game._intro_text("Pummilla sisällä! Farkut märkänä vyötäröön asti, mutta lippu jäi ostamatta.\n")
		return
	_show_message("Lippu ostetaan aidan portilta (%s €), portsari leimaa käden." % _eur(MopoTrip.LAVA_TICKET), 3.0)


func _lava_start() -> void:
	mopo_trip.stop()
	_mopo_foot_inside()
	state = "lava"
	_mopo_label.visible = false
	_compass.visible = false
	_hud.visible = false  # kello ja tilapalkit eivät mene lavan otsikon ja valikon päälle
	_hint.text = ""
	tilat.first("lava", 0.3)
	if _portsari != null and is_instance_valid(_portsari):
		_portsari.watch = false  # lavan sisällä portsari ei näe (valvonta jatkuu pihalla, _lava_yard_logic)
	_lava_game = LavaGame.new()
	_lava_game.courage = 1.0 if _lava_courage_day == day else 0.0
	_lava_game.door_side = float(mopo_trip.vaala.data.lava.get("door_side", 1.0))
	_lava_game.W = float(mopo_trip.vaala.data.lava.w)
	_lava_game.L = float(mopo_trip.vaala.data.lava.l)
	_lava_game.bar = _lava_bar
	_lava_game.buddy = Mokki.SANTTU_LOOK if _santtu_riding else {}
	_lava_game.juhannus = _juhannus()
	_lava_game.tv = _juhannus() and _tv_day != day
	if _lava_game.juhannus:
		_lava_game.band = LavaGame.JUHANNUS_BAND
	_tv_shot = null
	_lava_game.tv_shot.connect(func(tex: Texture2D) -> void: _tv_shot = tex)
	_lava_game.danced.connect(func(score: float, mode: String) -> void:
		if _lava_game.tv and mode == "humppa" and score >= TV_SCORE and _tv_shot != null:
			_tv_pending = _tv_shot)
	mopo_trip.vaala.add_child(_lava_game)
	_lava_game.position = mopo_trip.vaala.lava_center
	_lava_game.finished.connect(_on_lava_finished)


# --- 90-luvun nuorison lavahommat (vaala.gd _build_lava_youth) ------------------------------------------------

## Pummilla lavalle: aidan järvenpuoleisen pään ympäri kahlaten. Järkkäri saattaa odottaa rannassa (vinkin kuullut
## osaa mennä oikeaan aikaan, humalassa loiskuu enemmän). Kiinni jäädessä takaisin aidan taakse märkänä.
var _pummi_tip := false  # porukka aidan takana kertoi reitin ja järkkärin tavat


func _pummi_lava() -> void:
	if _lava_game != null:
		return
	if _lava_pass_now() == "lippu":
		_show_message("Leima on jo kädessä, ei tarvi kahlata. Portti on auki.", 2.5)
		return
	if _lava_pass_now() == "pummi":
		_show_message("Oot jo kahlannu pihalle. Housut on vieläkin märät.", 2.5)
		return
	if mopo_trip.on_foot == null:
		_mopo_dismount()  # mopolla ei kahlata: mopo jää rantaan aidan ulkopuolelle
	var vl: Node3D = mopo_trip.vaala
	walker_out.global_position = mopo_trip.to_global(vl.pummi_in + Vector3(0, 0.5, 0))
	walker_out.velocity = Vector3.ZERO
	_mopo_dry = walker_out.global_position
	Sfx.play("water", -2.0, 1.0, 1.4)
	tilat.first("pummi_lava", 0.3)
	tilat.add("kipu", 0.05)  # vesi on kylmää
	tilat.add("stressi", 0.05)
	_lava_pass = "pummi"
	_lava_pass_day = day
	_show_message("Kahlasit vyötäröä myöten aidan pään ympäri lavan pihalle! Leimaa ei ole: varo portsaria ja sen katsetta.", 4.5)


## Juhannus (#58 idea 6) ja Kesäillan valssi (idea 7): juhannusaattona (perjantai) Oulujärven rannalla palaa kokko,
## lavalla soittaa isompi orkesteri ja TV kuvaa tansseja. Humppa vähintään TV_SCORE -tasolla pääsee lähetykseen:
## lavalta lähtiessä välikuva, jossa Päivi katsoo Kesäillan valssia kotona ja tunnistaa miehensä (cutscene.paivi_tv).
const JUHANNUS_WD := 4
const TV_SCORE := 0.5
const KOKKO_AIKA := Vector2(21 * 60, 3 * 60)
var _tv_shot: Texture2D = null
var _tv_pending: Texture2D = null
var _tv_day := -1
var _tv_gossip := false
var _kokko_day := -1


func _juhannus() -> bool:
	return _weekday() == JUHANNUS_WD


func _kokko_lit() -> bool:
	return _juhannus() and _between(clock_min, KOKKO_AIKA)


## Kokolla: E katsoo juhannuskokkoa (kerran illassa moraali ja mielihyvä).
func _kokko_visit() -> void:
	if not _kokko_lit():
		_show_message("Rannalla on juhannuskokon pino valmiina. Se sytytetään klo 21." if _juhannus() else "Rannalla on vanhan kokon hiiltynyt pohja.", 3.0)
		return
	if _kokko_day == day:
		_show_message("Kokko roihuaa. Kipinät nousee kesäyön taivaalle ja joku laulaa juhannusvirttä väärillä sanoilla.", 3.0)
		return
	_kokko_day = day
	tilat.add("moraali", 0.15)
	tilat.add("stressi", 0.1)
	mielihyva += 4.0
	tilat.first("juhannuskokko", 0.4)
	Sfx.play("win_small", -6.0)
	_show_message("Juhannuskokko roihuaa Oulujärven rannalla! Lavalta kuuluu juhannustanssit, ja järvi on peilityyni. Hyvää juhannusta!", 4.5)


## Pummilla kävellen: aidan vesipään ympäri kahlatessa loiskuu, ja kun kahlaaja nousee lavan pihalle ilman leimaa,
## hän on pummilla sisällä (kuten E:llä rannasta).
var _wade_splash := 0.0


func _pummi_wading(in_water: bool) -> void:
	if in_water:
		_wade_splash -= get_process_delta_time()
		if _wade_splash <= 0.0:
			_wade_splash = 0.9
			Sfx.play("water", -8.0, randf_range(0.9, 1.15), 0.8)
		if _hint.text == "":
			_hint.text = "Kahlaat aidan pään ympäri. Vesi on kylmää!"
	var lp: Vector3 = mopo_trip.to_local(walker_out.global_position)
	if _lava_pass_now() == "" and mopo_trip.vaala.in_lava_yard(lp):
		tilat.first("pummi_lava", 0.3)
		tilat.add("kipu", 0.05)
		tilat.add("stressi", 0.05)
		_lava_pass = "pummi"
		_lava_pass_day = day
		_show_message("Kahlasit vyötäröä myöten aidan pään ympäri lavan pihalle! Leimaa ei ole: varo portsaria ja sen katsetta.", 4.5)


## Lavan portti ja leima: lippu ostetaan portilla (portsari leimaa käden, portti auki koko päivän). Pummilla pihalle
## tullut on portsarin silmätikkuna (portsari.gd): kiinni jäänyt heitetään portista ulos. Leima vanhenee yön yli.
var _lava_pass := ""  # "" | "lippu" | "pummi"
var _lava_pass_day := -1
var _portsari: CharacterBody3D
const Portsari := preload("res://scripts/portsari.gd")


func _lava_pass_now() -> String:
	return _lava_pass if _lava_pass_day == day else ""


func _lava_gate() -> void:
	if _lava_pass_now() != "":
		return
	if money < MopoTrip.LAVA_TICKET:
		if _portsari != null:
			_portsari.say("Lippu %s €. Ei rahaa, ei lavaa." % _eur(MopoTrip.LAVA_TICKET))
		_show_message("Lippu maksaa %s €, rahaa %s €. Portsari ei päästä. %s" % [_eur(MopoTrip.LAVA_TICKET), _eur(money),
			"Rahaton pääsee pummilla: aidan pää on järvessä, kahlaa ympäri (varo portsaria)."], 4.0)
		return
	money -= MopoTrip.LAVA_TICKET
	Sfx.play("coin", -4.0)
	_lava_pass = "lippu"
	_lava_pass_day = day
	tilat.first("lava_lippu", 0.1)
	if _portsari != null:
		_portsari.say("Kättä. Noin, leima. Hyvää iltaa!")
	_show_message("Lippu %s €, portsari leimasi käden. Portti auki: lavan ovelle!" % _eur(MopoTrip.LAVA_TICKET), 3.0)


func _lava_yard_logic() -> void:
	var vl: Node3D = mopo_trip.vaala
	if vl == null or vl.portsari_path.is_empty():
		return
	if _portsari == null or not is_instance_valid(_portsari):
		_portsari = Portsari.new()
		_portsari.waypoints = vl.portsari_path
		_portsari.pauses = {0: 6.0, 2: 5.0}
		_portsari.ground = vl.h
		vl.add_child(_portsari)
		_portsari.position = vl.portsari_path[0]
		_portsari.busted.connect(_on_portsari_busted)
	var pass_now := _lava_pass_now()
	if pass_now == "pummi" and _lava_game == null and not vl.in_lava_yard(mopo_trip.to_local(player.global_position)):
		_lava_pass = ""  # pummi käveli pihalta pois: ei leimaa, lipun voi ostaa tai kahlata uudestaan
		_lava_copy = {}
		pass_now = ""
	vl.open_gate(pass_now != "")
	_portsari.target = player
	_portsari.tip = _pummi_tip
	_portsari.cover = 0.0 if _lava_copy.is_empty() else (0.2 if _lava_copy.mirrored else 0.6) * float(_lava_copy.q)
	_portsari.mirrored = not _lava_copy.is_empty() and _lava_copy.mirrored
	_portsari.watch = pass_now == "pummi" and _lava_game == null and vl.in_lava_yard(mopo_trip.to_local(player.global_position))
	mopo_trip.lava_hint = ("[E] Oulujärven lava: lavatanssit (leima kädessä)" if pass_now == "lippu" else
		("[E] Oulujärven lava: livahda sisään (pummilla, varo portsaria)" if pass_now == "pummi" else ""))


## Portsari bongasi pummin: portista ulos, leima (pummi) pois ja maine laskee.
func _on_portsari_busted() -> void:
	var vl: Node3D = mopo_trip.vaala
	_lava_pass = ""
	_lava_copy = {}
	maine = clampf(maine - 3.0, 0.0, 100.0)
	tilat.add("moraali", -0.1)
	tilat.add("stressi", -0.1)
	tilat.first("portsari_ulos", 0.2)
	var out: Vector3 = mopo_trip.to_global(vl.gate_out + Vector3(0, 0.5, 0))
	if mopo_trip.on_foot != null:
		walker_out.global_position = out
		walker_out.velocity = Vector3.ZERO
		_mopo_dry = out
	else:
		mopo_trip.mopo.position = vl.gate_out + Vector3(0, 0.6, 0)
		mopo_trip.mopo.speed = 0.0
	Sfx.play("lose", -4.0)
	_show_message("Portsari talutti sinut niskasta portista ulos: \"Leimaa ei näy! Lippu %s € tai kotiin.\"" % _eur(MopoTrip.LAVA_TICKET), 4.0)


## Poliisin moporatsia (ratsia.gd) mopomatkan varrella: joka matkalla mahdollinen, iltaisin todennäköisempi.
## Mopolla ohi ajettaessa konstaapeli viittoo sivuun; pysähdyttäessä puhalluskoe ja mopon tarkastus. Promillet
## humalatilasta: alle 0,5 ‰ huomautus tai pieni sakko mopon vioista, 0,5–1,2 ‰ rattijuopumus (sakko ja avaimet
## tunniksi pois), yli 1,2 ‰ törkeä rattijuopumus (iso sakko). Ratsian ohittaminen pysähtymättä
## = isompi sakko ja maine laskee. Jalan kulkiessa ratsia ei koske pelaajaa.
const Ratsia := preload("res://scripts/ratsia.gd")
const RATSIA_CHANCE := 0.3
const RATSIA_CHANCE_NIGHT := 0.6
const RATSIA_FINE_FAULT := 20.0
const RATSIA_FINE_DUI := 120.0
const RATSIA_FINE_DUI_BAD := 250.0
const RATSIA_FINE_FLEE := 100.0
const PROMILLE_PER_HUMALA := 2.4
const MOPO_FAULTS := ["Takavalo ei pala.", "Taustapeili puuttuu.", "Rekisterikilpi on teipattu kiinni.", "Etujarru laahaa."]
var _ratsia: Node3D
var _ratsia_stage := ""  # "" vapaa, "warned" viittoo, "puhallus", "tulos", "done"
var _ratsia_min_d := INF
var ratsia_force := false  # testit: ratsia aina


func _ratsia_roll() -> void:
	if _ratsia != null and is_instance_valid(_ratsia):
		_ratsia.queue_free()
	_ratsia = null
	_ratsia_stage = ""
	_ratsia_min_d = INF
	var night := clock_min >= 20.0 * 60.0 or clock_min < 4.0 * 60.0
	if not ratsia_force and randf() > (RATSIA_CHANCE_NIGHT if night else RATSIA_CHANCE):
		return
	var vl: Node3D = mopo_trip.vaala
	var n: int = vl.road.size()
	for attempt in 30:
		var i := randi_range(int(n * 0.3), int(n * 0.85))
		var r: Array = vl.road[i]
		if r[5] or r[6]:
			continue
		var at: Vector3 = vl.road_pos(i)
		var dir: Vector3 = vl.road_dir(i)
		var side := dir.cross(Vector3.UP)
		var sh := at + side * (float(r[4]) + 2.4)
		if vl.wet(sh.x, sh.z, 0.5):
			side = -side
		_ratsia = Ratsia.new()
		vl.add_child(_ratsia)
		_ratsia.setup(at, dir, side, float(r[4]), vl.h)
		return


## Vaalan poliisiasema (vaala.gd _build_poliisi): konstaapeli Roivainen on asemalla, kun ei ole ratsiassa. 20 %
## matkoista hänellä on tutka tien reunassa aseman kohdalla: ylinopeus (yli 40 km/h + 7 km/h:n toleranssi) pysäyttää,
## ja sakoista jutellaan. Ohi ajava saa isomman sakon postissa. Vastapäätä penkillä makaa kilipäissään Janttu, jolle
## voi tarjota kaljaa, pontikkaa tai Koskenkorvaa: herättyään hän tietää, missä Roivainen tänään ratsaa.
const TUTKA_CHANCE := 0.2
const TUTKA_LIMIT := 40.0
const TUTKA_TOL := 7.0
const TUTKA_R := 30.0  # mittausmatka tutkasta
const TUTKA_FINE := 50.0
const TUTKA_FINE_BIG := 100.0  # yli 20 km/h ylinopeus
const TUTKA_FINE_FLEE := 120.0
const ROIVAINEN_LINES := ["Janttu on nukkunu tossa penkillä kakskymmentä vuotta. Vaalan vanhin vartija.",
	"Mopopojat luulee, että tutka on vaan kesäisin. Ei oo.", "Neljäkymppiä taajamassa. Ei se oo vaikeeta.",
	"Siitarin pihasta haetaan joka lauantai joku. Yleensä sama.", "Kahvit on asemalla aina kuumana. Ei kuulu sulle."]
const JANTTU_LINES := ["...mmh. Vaala oli ennen iso paikka. Sitte tuli lama.", "Mää olin uittamassa -71. Oulujoki oli täynnä tukkia.",
	"Roivainen on hyvä poika. Kantaa mut joskus sisälle, ku sataa.", "Zzz... hä? Onks jo aamu?"]
var _roivainen: Node3D
var _tutka := false
var _tutka_stage := ""  # "" valvoo, "pysaytys" (mitattu, odottaa pysähtymistä tai puhuu), "tulos", "done"
var _tutka_kmh := 0.0
var _tutka_wait := 0.0
var tutka_force := false  # testit: tutka aina


## Matkan alussa: Roivainen asemalle (pihalle tai tutkan kanssa tien reunaan, TUTKA_CHANCE).
func _tutka_roll() -> void:
	var vl: Node3D = mopo_trip.vaala
	_tutka_stage = ""
	_tutka = tutka_force or randf() < TUTKA_CHANCE
	if vl.poliisi_yard == Vector3.INF:
		return
	if _roivainen == null or not is_instance_valid(_roivainen):
		_roivainen = Looks.make(vl, Ratsia.COP)
		var gun := Node3D.new()  # tutkapistooli: tumma runko, linssi ja kahva
		B.mesh(gun, B.boxm(Vector3(0.07, 0.09, 0.2)), Vector3(0, 0.04, -0.05), Color(0.15, 0.15, 0.17))
		B.mesh(gun, B.cyl(0.035, 0.035, 0.03, 12), Vector3(0, 0.05, -0.16), Color(0.5, 0.1, 0.1), Vector3(90, 0, 0))
		B.mesh(gun, B.boxm(Vector3(0.04, 0.1, 0.05)), Vector3(0, -0.04, 0.0), Color(0.1, 0.1, 0.1))
		_roivainen.attach("hand_r", gun, Vector3.ZERO)
		gun.name = "tutka"
	var at: Vector3 = vl.poliisi_roadside if _tutka else vl.poliisi_yard
	_roivainen.position = at
	_roivainen.rotation.y = B.yaw_to(vl.poliisi_out)
	_roivainen.play("Idle", 0.0)
	var g := _roivainen.find_child("tutka", true, false)
	if g != null:
		g.visible = _tutka


func _tutka_fine() -> float:
	return TUTKA_FINE_BIG if _tutka_kmh - TUTKA_LIMIT > 20.0 else TUTKA_FINE


func _poliisi_logic() -> void:
	var vl: Node3D = mopo_trip.vaala
	var ratsia := _ratsia != null and is_instance_valid(_ratsia)
	if _roivainen != null and is_instance_valid(_roivainen):
		_roivainen.visible = not ratsia  # ratsiapäivinä Roivainen on tien päällä
	if _talk_box.is_open():
		return
	if mopo_trip.on_foot != null:
		var wp: Vector3 = walker_out.global_position
		if is_instance_valid(vl.janttu) and wp.distance_to(vl.janttu.global_position) < 2.8:
			_talk_hint("janttu", vl.janttu)
		elif _roivainen != null and _roivainen.visible and wp.distance_to(_roivainen.global_position) < 3.2:
			_talk_hint("roivainen", _roivainen)
		return
	if not _tutka or ratsia or _roivainen == null or _tutka_stage in ["tulos", "done"]:
		return
	var mp: CharacterBody3D = mopo_trip.mopo
	var d := Vector2(mp.position.x - _roivainen.position.x, mp.position.z - _roivainen.position.z).length()
	var kmh := absf(mp.speed) * 3.6
	if _tutka_stage == "" and d < TUTKA_R and kmh > TUTKA_LIMIT + TUTKA_TOL:
		_tutka_stage = "pysaytys"
		_tutka_kmh = kmh
		_tutka_wait = 0.0
		_roivainen.play("Idle_Talking", 0.2)
		Sfx.play("alert", -6.0, 1.4)
		tilat.first("tutka", 0.3)
		_show_message("TUTKA! Roivainen mittasi %d km/h, rajoitus %d. Hän viittoo sivuun: pysähdy." % [int(kmh), int(TUTKA_LIMIT)], 3.5)
	if _tutka_stage != "pysaytys":
		return
	if d < 25.0:
		if _hint.text == "":
			_hint.text = "Pysähdy Roivaisen kohdalle (jarruta)"
		if absf(mp.speed) < 2.0:
			mp.speed = 0.0
			mp.velocity = Vector3.ZERO
			_talk_open("roivainen", null, "Noniin. %d kilometriä tunnissa neljänkympin alueella. Jutellaanpa vähän." % int(_tutka_kmh))
	elif d > 70.0:
		_tutka_stage = "done"
		var fine := minf(TUTKA_FINE_FLEE, money)
		money -= fine
		maine = clampf(maine - 5.0, 0.0, 100.0)
		Sfx.play("lose", -4.0)
		_show_message("Ajoit tutkan ohi pysähtymättä! Roivainen kirjasi kilven: sakko %s € postissa." % _eur(fine), 4.5)


## Sakko tai selittely: palauttaa [Roivaisen repliikki, inforivi].
func _tutka_result(excuse: bool) -> Array:
	_tutka_stage = "tulos"
	var fine := _tutka_fine()
	if excuse:
		if randf() < 0.3:
			return ["Testasit. No, nyt tiedät, että kulkee. Varoitus tällä kertaa. Neljäkymppiä, ymmärretty?",
				"Selitys meni läpi: pelkkä varoitus."]
		fine += 20.0
		money -= minf(fine, money)
		return ["Testaa jarruja seuraavaks. Rikesakko %s euroa, ja selittely maksaa vähän päälle." % _eur(fine),
			"Sakko %s € (selittely +20 €)." % _eur(fine)]
	money -= minf(fine, money)
	maine = clampf(maine + 1.0, 0.0, 100.0)
	return ["Kiitos. Rikesakko %s euroa. Ja hiljempaa sillalle, siellä on lapsia kalassa." % _eur(fine),
		"Sakko %s € maksettu. Roivainen arvostaa, maine Vaalassa +1." % _eur(fine)]


## Jantulle tarjotaan: hän herää hetkeksi ja kertoo, missä Roivainen ratsaa tänään (tai ettei ratsiaa ole).
func _talk_janttu(id: String) -> Array:
	var vl: Node3D = mopo_trip.vaala
	if is_instance_valid(vl.janttu) and vl.janttu.awake_t > 0.0:
		return ["Janttu availee silmiään ja mumisee. Anna hänen hetki levätä.", "Janttu on vielä hereillä, mitään ei kulunut."]
	var what := ""
	match id:
		"janttu_kalja":
			beers -= 1
			player.set_carrying(beers > 0)
			what = "Kaljaa! Sää oot hyvä ihminen."
		"janttu_pontikka":
			pontikka -= 1
			what = "Pontikkaa... Korpi-Kallen tavaraa, tunnen maun. Voi pojat."
		"janttu_viina":
			viina_pullot -= 1
			what = "Kossua! Ihan ku -78 juhannuksena."
	Sfx.play("glass", -6.0, 0.9)
	tilat.first("janttu", 0.2)
	var tip := "Roivainen istuu tänään asemalla kahvilla. Ei ratsiaa, usko pois."
	if _ratsia != null and is_instance_valid(_ratsia):
		var near: Array = vl.nearest(_ratsia.stop_pos)
		var km: float = (vl.real_total - vl.real_s(int(near[0]))) / 1000.0
		tip = "Roivainen seisoo tänään Vaalantiellä, %s kilsaa Siitarilta Paapeliin päin. Puhalluttaa." % ("%.1f" % km).replace(".", ",")
	elif _tutka:
		tip = "Roivainen mittaa tänään tutkalla tossa aseman edessä. Neljäkymppiä, muuten lähtee rahat."
	if is_instance_valid(vl.janttu):
		vl.janttu.wake(what, 6.0)
	return [what + " " + tip, "Janttu nukahtaa taas. Vihje: " + tip]


func _ratsia_logic() -> void:
	if _ratsia == null or not is_instance_valid(_ratsia) or _ratsia_stage in ["puhallus", "tulos", "done"]:
		return
	if mopo_trip.on_foot != null or _talk_box.is_open():
		return
	var mp: CharacterBody3D = mopo_trip.mopo
	var sp: Vector3 = _ratsia.stop_pos
	var d := Vector2(mp.position.x - sp.x, mp.position.z - sp.z).length()
	if d < 45.0 and _ratsia_stage == "":
		_ratsia_stage = "warned"
		_ratsia.wave()
		_ratsia.say_wave("Sivuun ja seis!")
		Sfx.play("alert", -6.0, 1.4)
		_show_message("RATSUPOLIISI ROIVAISEN RATSIA! Roivainen viittoo sivuun: pysähdy auton eteen.", 3.5)
	if _ratsia_stage != "warned":
		return
	_ratsia_min_d = minf(_ratsia_min_d, d)
	if d < 9.0:
		if _hint.text == "":
			_hint.text = "Pysähdy poliisin kohdalle (jarruta)"
		if absf(mp.speed) < 2.0:
			_ratsia_stop()
			return
	if _ratsia_min_d < 14.0 and d > 30.0:
		_ratsia_stage = "done"
		var fine := minf(RATSIA_FINE_FLEE, money)
		money -= fine
		maine = clampf(maine - 8.0, 0.0, 100.0)
		tilat.add("stressi", -0.2)
		tilat.first("ratsia_ohi", 0.3)
		Sfx.play("lose", -4.0)
		_ratsia.say_wave("Seis! Perkele...")
		_show_message("Ajoit ratsian ohi! Roivainen kirjasi rekisterinumeron: sakko %s € postissa ja maine Vaalassa laski." % _eur(fine), 4.5)


func _ratsia_stop() -> void:
	_ratsia_stage = "puhallus"
	var mp: CharacterBody3D = mopo_trip.mopo
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	tilat.first("ratsia", 0.3)
	_talk_open("poliisi", null)


func _promille() -> float:
	return tilat.value("humala") * PROMILLE_PER_HUMALA


## Puhalluskoe ja mopon tarkastus: palauttaa [konstaapelin repliikki, inforivi]; rahat, maine ja seuraukset tässä.
func _ratsia_blow(excuse: bool) -> Array:
	_ratsia_stage = "tulos"
	var pr := _promille()
	var pt := ("%.2f ‰" % pr).replace(".", ",")
	var pre := "\"Jaaha, yhen. Puhalletaan nyt kuitenkin.\" " if excuse else ""
	Sfx.play("whoosh", -10.0, 2.0)
	if pr >= 1.2:
		var fine := minf(RATSIA_FINE_DUI_BAD, money)
		money -= fine
		maine = clampf(maine - 12.0, 0.0, 100.0)
		tilat.add("stressi", -0.3)
		tilat.add("moraali", -0.2)
		tilat.first("ratsia_torkea", 0.4)
		Sfx.play("lose", -4.0)
		return [pre + "%s. Törkeä rattijuopumus! Tästä tulee kunnon sakot. Ajakaa nyt sitten hiljaa." % pt,
			"Sakko %s €%s." % [_eur(fine), "" if fine >= RATSIA_FINE_DUI_BAD else " (enempää ei ollut)"]]
	if pr >= 0.5:
		var fine := minf(RATSIA_FINE_DUI, money)
		money -= fine
		maine = clampf(maine - 6.0, 0.0, 100.0)
		tilat.add("stressi", -0.2)
		tilat.first("ratsia_ratti", 0.3)
		Sfx.play("lose", -4.0)
		_advance_clock(60.0)
		tilat.add("humala", -0.2)
		return [pre + "%s. Rattijuopumus. Avaimet otetaan tunniksi, istukaa tuohon pientareelle selviämään." % pt,
			"Sakko %s €%s. Tunti pientareella, humala laski." % [_eur(fine), "" if fine >= RATSIA_FINE_DUI else " (enempää ei ollut)"]]
	var hum := "Nollat." if pr < 0.05 else "%s, alle rajan." % pt
	if randf() < 0.35:
		var fault: String = MOPO_FAULTS.pick_random()
		var fine := minf(RATSIA_FINE_FAULT, money)
		money -= fine
		tilat.add("stressi", -0.05)
		return [pre + "%s Mutta mopossa on vikaa: %s Korjatkaa se." % [hum, fault], "Rikesakko %s €." % _eur(fine)]
	tilat.add("moraali", 0.05)
	return [pre + "%s Mopo on kunnossa. Hyvää illanjatkoa ja ajakaa varovasti." % hum, "Puhallus puhdas. Matka jatkuu."]


func _ratsia_release() -> void:
	_ratsia_stage = "done"
	mopo_trip.mopo.controls_enabled = true
	_ratsia.say_wave("Hyvää matkaa.")


## Mopojen kiihdytyskisa (mopo_race.gd): Zabukin pihan mopopojat, 150 m Vaalantien suoralla. Voitto tuplaa
## panoksen ja nostaa mainetta; humala heiluttaa vaihtoikkunaa.
const RACE_BET := 5.0
const RACE_BET_BIG := 20.0
const MopoRace := preload("res://scripts/mopo_race.gd")
const MOPOPOJAT_LINES := ["Pete poras sylinterin seiskytkuutoseks. Kytät ei tiiä.",
	"Pidä kaasu pohjassa jo punaisilla, mutta ei rajottimella. Vihreällä kytkin irti.",
	"Vaihda ku kierrokset on ylhäällä, mutta ei rajottimella. Muuten Jani vie.",
	"Tää suora on Vaalan paras. Paitsi ku tulee rekka.",
	"Viime viikolla Pete veti 150 metriä alle kahentoista sekunnin. Väittää ainakin.",
	"Kesäduunirahat meni pakoputkeen. Kuulostaa ainakin nopealta."]
var _race: Node3D
var _race_bet := 0.0
var _race_wins := 0


func _start_race(bet: float, big: bool) -> void:
	if _race != null or money < bet:
		return
	var vl: Node3D = mopo_trip.vaala
	var track: Array[Vector3] = vl.race_track()
	if track.size() < 2:
		_show_message("Suora on tänään täynnä rekkoja. Ei kisata.", 2.5)
		return
	_race_bet = bet
	mopo_trip.stop()
	_mopo_foot_inside()
	state = "mopokisa"
	_hud.visible = false
	_mopo_label.visible = false
	_compass.visible = false
	tilat.first("mopokisa", 0.3)
	_race = MopoRace.new()
	_race.track = track
	_race.drunk = tilat.value("humala")
	_race.opp_skill = randf_range(0.6, 0.85) if big else randf_range(0.15, 0.45)
	_race.opp_name = "Pakoputki-Pete" if big else "Tunturi-Jani"
	_race.finished.connect(_on_race_finished)
	vl.add_child(_race)


func _on_race_finished(won: bool, my_time: float, opp_time: float) -> void:
	_race.queue_free()
	_race = null
	state = _vaala_state
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	mopo_trip._resume_frame = Engine.get_process_frames()
	var t := ("%.2f s" % my_time).replace(".", ",") if my_time < 90.0 else "ei aikaa"
	if won:
		money += _race_bet
		_race_wins += 1
		maine = clampf(maine + 3.0, 0.0, 100.0)
		mielihyva = clampf(mielihyva + 4.0, 0.0, 100.0)
		tilat.add("moraali", 0.15)
		var first_win: bool = tilat.first("mopokisa_voitto", 0.3)
		_ending("kiihdytys")
		# Luku 4 alkaa: pojat ohjaavat Gasthausiin, jonka emäntä kertoo junista (quests.gd luku4 vihje).
		var tip := "\nMopopojat: \"Ja kotiin pääsee junalla. Kysy Gasthausin emännältä, se tietää junat.\"" \
			if first_win and not "asema_vaala" in tilat.firsts else ""
		_show_message("Voitit kiihdytyksen (%s)! +%s €. Mopopojat katsoo mopoa uusin silmin.%s" % [t, _eur(_race_bet), tip],
			5.5 if tip != "" else 4.0)
	else:
		money -= _race_bet
		tilat.add("moraali", -0.05)
		_show_message("Hävisit kiihdytyksen (%s). Panos %s € meni. \"Hanki parempi mopo, ukko.\"" % [t, _eur(_race_bet)], 4.0)


## Räkäleima (rakaleima_game.gd): pummilla lavan pihalle päässyt kopioi tuoreen leiman pihalla juovan teinin kädestä.
## Kopio tulee peilikuvana: sellaisenaan se herättää portsarin epäilyn, käden painaminen toiseen käteen kääntää kuvan
## oikein päin (haalistuu). Hyvä oikein päin oleva kopio kelpaa lipusta (portti aukeaa), huono vain hidastaa epäilyä.
const RakaleimaGame := preload("res://scripts/rakaleima_game.gd")
const UintiGame := preload("res://scripts/uinti_game.gd")
var _rakaleima: CanvasLayer
var _nuoret_yard := false
var _pullot_day := -1  # päivä, jona pullot kerätty lavan pihalta (#183)
var _hengailu_day := -1  # päivä, jona hengailtu kioskilla (#183)
var _purkka_day := -1  # päivä, jona lapsille ostettu purkkaa lavan portailla (#183)
var _kesaduuni_day := -1  # päivä, jona tehty kesäduuni voimayhtiöllä (#183)
var _kasetti := false  # radiosta äänitetty oma kasetti (#183)
var _kasetti_day := -1  # päivä, jona oma kasetti on soitettu teineille
var _letka_day := -1  # päivä, jona ajettu mopoletka lavan jälkeen
var _lava_tappelu_day := -1  # päivä, jona tapeltu lavan järkkärin kanssa
var _uinti_day := -1  # päivä, jona uitu uintikilpailu Oulujoessa
var _uinti_best := 0.0  # paras voittoaika (s)
var _uinti_game: Node
var _leima_day := -1
var _lava_copy := {}  # {q, mirrored}: kopioitu leima kädessä (tyhjä = ei kopiota)


func _start_rakaleima() -> void:
	if _rakaleima != null or mopo_trip == null:
		return
	mopo_trip.stop()
	_mopo_foot_inside()
	state = "rakaleima"
	_hud.visible = false
	_mopo_label.visible = false
	_compass.visible = false
	tilat.first("rakaleima", 0.3)
	_leima_day = day
	CamCtl.free_mouse = true  # muuten kameraohjain lukitsee hiiren takaisin (mouse_look/steer) eikä käsi seuraa kursoria
	_rakaleima = RakaleimaGame.new()
	_rakaleima.drunk = tilat.value("humala")
	_rakaleima.day_stamp = "%04d" % ((day * 7919 + 1307) % 9000 + 1000)  # päivän nelinumeroinen koodi
	_rakaleima.finished.connect(_on_rakaleima_finished)
	add_child(_rakaleima)


func _on_rakaleima_finished(res: Dictionary) -> void:
	_rakaleima = null
	CamCtl.free_mouse = false
	state = _vaala_state
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	mopo_trip._resume_frame = Engine.get_process_frames()
	if res.get("aborted", false):
		_leima_day = -1  # keskeytys ei kuluta yritystä
		_show_message("Jätit leiman kopioimatta.", 2.0)
	elif res.get("caught", false):
		maine = clampf(maine - 1.0, 0.0, 100.0)
		tilat.add("stressi", -0.1)
		tilat.add("moraali", -0.05)
		_show_message("Teini: \"Älä näpelöi mun leimaa, se menee epäselväksi!\" Kopio jäi saamatta, eikä hän anna toista tänään.", 4.0)
	elif res.get("dry", false):
		_show_message("Leima ehti kuivua ennen kuin ehdit painaa. Teini ei anna enää tänään.", 3.5)
	elif res.get("ok", false):
		var q: float = res.q
		var mirrored: bool = res.mirrored
		tilat.add("stressi", -0.05)  # jännittävää hommaa
		tilat.first("rakaleima_kopio", 0.2)
		if not mirrored and q >= 0.55:
			_lava_copy = {}
			_lava_pass = "lippu"  # oikein päin oleva, tarpeeksi tumma kopio kelpaa aidosta
			_lava_pass_day = day
			Sfx.play("win_small", -6.0)
			_show_message("Leima näyttää aidolta! Portsari ei erota sitä oikeasta. Portti aukeaa: lavan ovelle.", 4.5)
		else:
			_lava_copy = {"q": q, "mirrored": mirrored}
			var how := "peilikuvana" if mirrored else "haaleana"
			_show_message("Kädessä on leima %s. Portsari ei välttämättä huomaa, jos pysyt poissa näkyvistä." % how, 4.0)


## Porukka aidan takana metsässä: huikat kiertävästä pullosta (kolme päivässä), kalja porukalle ja jutut.
const NUORET_HUIKAT := 3
const NUORET_LINES := [
	"Sisällä soittaa joku humppabändi. Me mennään diskopuolelle vasta, ku on tarpeeks rohkeutta.",
	"Lippu maksaa ihan liikaa. Ens kerralla kahlataan taas aidan päästä, vesi on vaan vyötäröön.",
	"Mun Tunturi kulkee kuuttakymppiä alamäkeen. Kaveri poras sylinterin, ei kerrota kenellekään.",
	"Iskä on ollu työttömänä koko laman. Lavalla siitä ei ainakaan puhuta.",
	"Mummo sano, että Kesäillan valssi kuvataan täällä. Mä meen eturiviin ja vilkutan.",
	"Dingo soitti täällä joskus. Äiti meinas pyörtyä, kun Neumann katto sitä.",
	"Pullo kiertää myötäpäivään, älä jää pitämään.",
	"Ku lava loppuu, mennään Zabukille ranskalaisille ja Siitarin pihaan pyörimään.",
	"Kossu-vissy on paras. Pelkkä kossu on pahaa ja pelkkä vissy on lasten juoma.",
	"Iskä sanoo, että EU vie meiltä maitokiintiöt. En tiiä mikä se on, mutta iskä on vihanen.",
	"Kesäduunissa voimayhtiöllä siivottiin rantoja. Rahat meni mopon pakoputkeen.",
	"Viime lauantaina joku oksens järkkärin kenkiin. Se oli Make. Make ei oo täällä tänään.",
	"Kasetti on äänitetty radiosta, alussa puhuu Radio Mafian juontaja.",
]
var _nuoret_day := -1
var _nuoret_huikat := 0


func _nuoret_new_day() -> void:
	if _nuoret_day != day:
		_nuoret_day = day
		_nuoret_huikat = 0


func _on_nuoret(id: String) -> Array:
	_nuoret_new_day()
	match id:
		"huikka":
			_nuoret_huikat += 1
			tilat.add("humala", 0.12)
			tilat.add("stressi", 0.05)
			tilat.add("moraali", 0.05)
			tilat.first("nuoret_huikka", 0.2)
			Sfx.play("glass", -6.0, 0.9)
			if _nuoret_huikat >= NUORET_HUIKAT:
				return ["Viimeset tipat meni sulle. Hae Tervaportista uus pullo, ni jatketaan.", "Pullo tyhjä."]
			return [["Glug. Vissyä on ihan liian vähän.", "Kurkkua polttaa? Se kuuluu asiaan.", "Noni, nyt sää oot yks meistä."].pick_random(),
				"Huikka kossu-vissyä. Humala nousee."]
		"tarjoa":
			beers -= 1
			player.set_carrying(beers > 0)
			maine = clampf(maine + 2.0, 0.0, 100.0)
			tilat.add("moraali", 0.1)
			tilat.first("nuoret_kalja", 0.2)
			Sfx.play("glass", -6.0, 1.1)
			if not _pummi_tip:
				_pummi_tip = true
				return ["Sää oot legenda! Kuule: lavalle pääsee ilmaseks. Aidan pää on järvessä, kahlaa rantaa pitkin ympäri. Järkkäri vahtii yleensä porttia, ei rantaa.",
					"Vinkki: pummireitti on aidan järvenpuoleisessa päässä (järkkäri huomaa harvemmin)."]
			return [["Kiitti! Kalja kiertää.", "Joku osaa käyttäytyä!", "Tölkki auki ja kippis."].pick_random(), "Tarjosit kaljan porukalle. Maine +2."]
	return ["", ""]


## Lavan baari: tuoppi tiskiltä (kuten Zabukissa).
const LAVA_BEER := 6.5
const LAVA_BAR_LINES := ["Tuoppi tulee.", "Kylmää on, olkaa hyvä.", "Humppaveikot soittaa vielä tunnin.",
	"Diskon puolelle ei viedä tuoppeja."]


func _lava_bar() -> Array:
	if money < LAVA_BEER:
		return ["Ei riitä rahat, ystävä.", "Rahaa %s €." % _eur(money)]
	money -= LAVA_BEER
	tilat.add("humala", 0.14)
	tilat.add("stressi", 0.1)
	tilat.add("moraali", 0.05)
	Sfx.play("glass", -6.0, 0.9)
	tilat.first("lava_baari", 0.1)
	return [LAVA_BAR_LINES.pick_random(), "Tuoppi, −%s €. Rahaa %s €." % [_eur(LAVA_BEER), _eur(money)]]


func _on_lava_finished(score: float) -> void:
	_lava_game.queue_free()
	_lava_game = null
	if score >= 0.0:  # -1 = käytiin lavalla tanssimatta (vain baarissa)
		tilat.add("moraali", 0.1 + score * 0.25)
		tilat.add("stressi", 0.1 + score * 0.15)
		mielihyva += 2.0 + score * 6.0
		if score > 0.6:
			_ending("lavatanssit")
	var msg := "Lavatanssit Oulujärven lavalla! %s" % ("Ilta jää mieleen." if score > 0.6 else ("Varpaat muistavat illan." if score >= 0.0 else
		"Tällä kertaa ei tanssittu."))
	if _tv_pending != null:
		# Kesäillan valssi: samaan aikaan Järvikujalla Päivi katsoo lähetystä.
		var tex: Texture2D = _tv_pending
		_tv_pending = null
		_tv_day = day
		_tv_gossip = true
		_paivi_mad = true
		maine += 5.0
		tilat.add("stressi", -0.15)
		tilat.first("kesaillan_valssi", 0.5)
		state = "cutscene"
		_hud.visible = false
		cutscene.paivi_tv(tex, func() -> void:
			_hud.visible = true
			_lava_resume("Tanssisi meni suorana koko Suomeen. Puhelin värisee taskussa: viisi vastaamatonta puhelua Päiviltä. Maine +5."))
		return
	_lava_resume(msg)


func _lava_resume(msg: String) -> void:
	state = _vaala_state
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	_show_message(msg, 3.5)


## Kaupan sisätila uudeksi (kuten uutena päivänä): edellisen käynnin tila ei siirry seuraavaan käyntiin.
func _renew_shop_interior() -> void:
	var old := interior
	_spawn_interior()
	old.queue_free()


## Kaupan kori tyhjäksi seuraavaa käyntiä varten (sama sisätila kuin kylän K-Marketissa).
func _reset_shop_visit() -> void:
	interior.has_beer = false
	interior.has_paid = false
	interior.stolen = false
	interior.cart.clear()
	interior.bag.clear()
	interior.walker.set_carrying(false)


func _on_shop_exited(bought: bool) -> void:
	# Jokainen käynti alkaa puhtaalta pöydältä (kauppaan saa palata saman päivän aikana): kori, maksu, kalja kädessä,
	# Päivin kassi, kassajono ja juoksukaljat nollautuvat, kun sisätila rakennetaan uudelleen tämän käsittelyn jälkeen.
	_renew_shop_interior.call_deferred()
	if _shop_vaala:
		_on_vaala_shop_exited(bought)
		return
	interior.leave()
	Sfx.play("door_close", -3.0)
	_shop_exit_frame = Engine.get_process_frames()
	player.global_position = shop_door + Vector3(0, 0.3, 1.6)  # ovelta pari askelta pihalle
	player.rotation.y = PI
	player.controls_enabled = true
	player.activate_camera()
	if interior.has_paid:
		has_sausage = has_sausage or interior.cart.has("makkara")
		has_matches = has_matches or interior.cart.has("tikut")
		has_chocolate = has_chocolate or interior.cart.has("suklaa")
		has_turbo = has_turbo or interior.cart.has("turbohiiva")
		has_sugar = has_sugar or interior.cart.has("sokeri")
		for k in ShopInterior.BAKERY:
			if interior.cart.has(k):
				food[k] = food.get(k, 0) + 1
		for k in interior.bag:
			paivi_bag[k] = interior.bag[k]
		if not interior.bag.is_empty() and not bought and not interior.stolen:
			_show_message("Päivin ostokset kassissa. Vie ne kotiin.", 2.5)
	if interior.stolen:
		_chase_loot = {"kalja": bought, "cart": interior.cart.keys(), "bag": interior.bag.duplicate()}
	if not bought:
		state = _shop_prev  # aiemmin tänään ostettu kuutonen pysyy ostettuna
		if interior.stolen:
			_show_message("MAKSAMATTA ULOS! Kauppias juoksee perään – se on nopeampi kuin pyörä!\nTaksiin tai pakoon!", 4.0)
			_start_shop_chase(shop_door, true)
		return
	beers += 6
	state = "ulkona"
	_kuutonen_day = day  # ei tehtävä: kotiin tai kauppaan voi mennä milloin vain
	player.set_carrying(true)
	if interior.stolen and not wife_alerted:
		_show_message("JUOKSUKALJAT! Kauppias juoksee perään – se on nopeampi kuin pyörä!\nTaksiin, tai heitä kaljoja päin!", 4.0)
	if interior.stolen:
		_start_shop_chase(shop_door, true)
	else:
		_show_message("Kuutonen kassissa!", 2.5)
		_koppa_first()


## Päivin kotihommat: tehty homma antaa yhden hyvityksen, joka pyyhkii yhden kiinnijäämisen (_on_wife_caught).
## Hyvitykset säilyvät päivästä toiseen (enintään PAIVI_CREDIT_MAX); kauppalista ja kukat lasketaan, kun Päivi ne näkee.
const PAIVI_CREDIT_MAX := 3
const PAIVI_FORGIVE := {
	"nurmikko": ["No... sää sentään leikkasit nurmikon. Mee nyt.", "Nurmikko on hieno, sen myönnän. Tämän kerran päästän."],
	"pensasaita": ["Aita on suora ku viivotin. Hyvä on, mee.", "Sen aidan takia päästän. Mutta kotiin ennen pimeää!"],
	"kauppalista": ["Ostokset oli oikein... Hyvä on, tämän kerran.", "Muistit värit oikein. Mee nyt, ennen ku kaduttaa."],
	"kukat": ["Kukat oli kauniita. Mutta tää on viimenen kerta!", "Niiden kukkien takia... no, mee."],
}
var paivi_credit: Array = []  # ansaitut hyvitykset (homman id), vanhin ensin


func _paivi_credit_add(why: String) -> void:
	_rikos_event("paivi_hyvitys", {"why": why})  # Päivin epäluulo (#326) ennen kattoa
	if paivi_credit.size() >= PAIVI_CREDIT_MAX:
		return
	paivi_credit.append(why)
	_queue_message("Päivi muistaa tämän: yksi kiinnijääminen anteeksi (%d)." % paivi_credit.size(), 3.0)


## Juntti sai kiinni -> Street Fighter -kaksintaistelu.
func _on_kicked(direction: Vector3) -> void:
	_start_fight("juntti", "juntti", direction)


func _start_fight(foe_key: String, source: String, direction: Vector3) -> void:
	if state != "ulkona" or trailer_safe:
		return
	_fight_source = source
	_grill_t = -1.0
	_stop_picking(false)
	# Tilojen vaikutus tappeluun ennen iskuja: terveenä enemmän kestoa, sopivassa nousuhumalassa kovemmat iskut.
	var hp := 120.0 if tilat.effect("kipu") > 0 else 100.0
	var dmg := 1.2 if tilat.effect("humala") > 0 else 1.0
	# Tappelu: stressi, kipu ja moraali kärsivät, voimat kuluvat.
	tilat.add("stressi", -0.15)
	tilat.add("kipu", -0.3)
	tilat.add("stamina", -0.2)
	tilat.add("moraali", -0.1)
	tilat.add("nalka", -0.05)
	tilat.first("tappelu_" + foe_key, 0.3)
	_fight_prev = state
	_fight_dir = direction
	state = "fight"
	player.controls_enabled = false
	player.speed = 0.0
	_hud.visible = false
	fight.start(beers, foe_key, hp, dmg)


## Lauantain pajatsoriita Siitarissa: Raahen jätkät eivät anna pelivuoroa. Valikosta pihalle tai antaa olla.
func _raahe_quarrel() -> void:
	siitari_int.raahe_say("Ei oo sun vuoro, äijä. Painu muualle!", 0)
	siitari_int.raahe_say("Vai haluutko pihalle?", 1)
	_quarrel_foe = "raahelainen"
	_quarrel_cause = "pajatso"
	_quarrel_menu([["tappele", "\"Pihalle siitä, ni katotaan kenen pajatso on!\""],
		["anna", "Anna pojille pelivuoro"]], "Raahen jätkät pajatsolla haastaa riitaa")


## Riita Siitarissa: kuka haastaa (fight.gd vastustaja) ja mistä (pajatso tai jukeboksin biisi).
var _quarrel_foe := "raahelainen"
var _quarrel_cause := "pajatso"


func _quarrel_menu(items: Array, title: String) -> void:
	_interior_busy(true)
	_active_walker().controls_enabled = false
	_menu_mode = "raahe"
	_item_menu.open(items, title)


func _on_raahe_choice(id: String) -> void:
	_menu_mode = "give"
	var raahe := _quarrel_foe == "raahelainen"
	if id == "tappele":
		if raahe:
			siitari_int.raahe_say("No nyt! Ulos!", 0)
		else:
			siitari_int.hedelma_say("Pihalle! Elsa, pidä mun vuoroa!", 1)
		_start_siitari_fight(_quarrel_foe)
		return
	_interior_busy(false)
	_active_walker().controls_enabled = true
	if _quarrel_cause == "pajatso":
		siitari_int.raahe_say("Niin sitä pitää. Mene istumaan.", 1)
		_show_message("Annoit jätkien pelata. Pajatso kilkattaa, ja ne nauraa makealla.", 3.0)
		return
	# Jukeboksiriita: periksi antaessa biisi loppuu.
	_jukebox_stop()
	if raahe:
		siitari_int.raahe_say("Parempi. Ei täällä mitään mummojen polkkia kuunnella.", 0)
	else:
		siitari_int.hedelma_say("No niin. Ysärit voi soittaa kotona.", 1)
	_show_message("Jukeboksi hiljeni. Rauha palasi Siitariin, ja 50 senttiä meni hukkaan.", 3.0)


## Jukeboksi (siitari_interior.gd "jukeboksi"): iskelmät (iskelmat.gd), Saapasjalat (tanssibiisit.gd) ja
## ysärit (kuulokkeiden soittolista, headphones.gd). Lauantaina iskelmä suututtaa Raahen jätkät, ja ysäri suututtaa aina hedelmäpelin miehen:
## riita ratkaistaan Street Fighter -tappelulla pihalla (kerran päivässä). Häviäjä maksaa vitosen, voittaja saa kaljan.
const JUKEBOX_PRICE := 0.5
var _jukebox_songs := {}  # valikon id -> [polku, nimi, laji]
var _jukebox_on := false


func _jukebox_list() -> Dictionary:
	var out := {}
	for sg in Iskelmat.available():
		out["isk_%s" % sg.file] = [sg.path, "%s – %s" % [sg.title, sg.artist], "iskelma"]
	for sg in Iskelmat.saapasjalat():
		out["saa_%s" % sg.file] = [sg.path, sg.title, "saapasjalat"]
	for f in Headphones.TITLES:
		for ext in ["mp3", "ogg"]:
			var p: String = Headphones.MUSIC_DIR.path_join("%s.%s" % [f, ext])
			if ResourceLoader.exists(p):
				out["ysa_%s" % f] = [p, Headphones.TITLES[f], "ysari"]
				break
	return out


func _jukebox_menu() -> void:
	_jukebox_songs = _jukebox_list()
	if _jukebox_songs.is_empty():
		_show_message("Jukeboksi on tyhjä. Joku on vienyt levytkin.", 2.5)
		return
	if money < JUKEBOX_PRICE:
		_show_message("Biisi maksaa 50 senttiä. Rahat ei riitä.", 2.5)
		return
	var items := []
	for id in _jukebox_songs:
		var sg: Array = _jukebox_songs[id]
		items.append([id, {"iskelma": "Iskelmä: ", "saapasjalat": "Saapasjalat: "}.get(sg[2], "Ysäri: ") + sg[1]])
	if _jukebox_on:
		items.append(["hiljaa", "Hiljaa (pysäytä biisi)"])
	_interior_busy(true)
	_active_walker().controls_enabled = false
	_menu_mode = "jukeboksi"
	_item_menu.open(items, "Jukeboksi: biisi 50 snt")


func _on_jukebox(id: String) -> void:
	_menu_mode = "give"
	_interior_busy(false)
	_active_walker().controls_enabled = true
	if id == "hiljaa":
		_jukebox_stop()
		_show_message("Jukeboksi hiljeni.", 2.0)
		return
	var sg: Array = _jukebox_songs[id]
	money -= JUKEBOX_PRICE
	Sfx.play("coin" if Sfx.FILES.has("coin") else "glass", -6.0)
	Sfx.music_play(1.0, 0.0, sg[0])
	_jukebox_on = true
	_show_message("Kolikko sisään, levy vaihtuu: %s" % sg[1], 3.0)
	var fought := "siitari_tappelu" in _today
	if sg[2] == "iskelma" and siitari_int.raahe_on:
		siitari_int.raahe_say("Mitä mummojen polkkaa tää on?!", 0)
		siitari_int.raahe_say("Vaihda tai pihalle, äijä!", 1)
		if fought:
			return
		_quarrel_foe = "raahelainen"
		_quarrel_cause = "jukeboksi"
		await get_tree().create_timer(1.2).timeout
		if state == "in_siitari" and not siitari_int.busy:
			_quarrel_menu([["tappele", "\"Pihalle siitä, ni katotaan kuka valitsee biisit!\""],
				["anna", "Pysäytä polkka"]], "Raahen jätkät suuttui iskelmästä")
	elif sg[2] == "ysari":
		siitari_int.hedelma_say("Mitä tümpsytystä tää on? Tää on iskelmäilta!", 1)
		if fought:
			return
		_quarrel_foe = "hedelmamies"
		_quarrel_cause = "jukeboksi"
		await get_tree().create_timer(1.2).timeout
		if state == "in_siitari" and not siitari_int.busy:
			_quarrel_menu([["tappele", "\"Pihalle, ni katotaan, mikä täällä soi!\""],
				["anna", "Pysäytä ysäri"]], "Hedelmäpelin mies suuttui ysäristä")


func _jukebox_stop() -> void:
	if _jukebox_on:
		_jukebox_on = false
		Sfx.music_stop(1.0)


## Street Fighter -tappelu Siitarin pihalla (fight.gd: lavastus "siitari", vastustaja "raahelainen").
func _start_siitari_fight(foe := "raahelainen") -> void:
	_today.append("siitari_tappelu")
	_quarrel_foe = foe
	_jukebox_stop()
	_fight_source = "siitari"
	var hp := 120.0 if tilat.effect("kipu") > 0 else 100.0
	var dmg := 1.2 if tilat.effect("humala") > 0 else 1.0
	tilat.add("stressi", -0.15)
	tilat.add("kipu", -0.3)
	tilat.add("stamina", -0.2)
	tilat.first("tappelu_" + foe, 0.3)
	_fight_prev = state
	state = "fight"
	siitari_int.busy = true
	_hud.visible = false
	fight.set_stage("siitari")
	fight.start(beers, foe, hp, dmg)


## Oulujoen uintikilpailu ponkkarilta (#183, uinti_game.gd): hyppy, vuorotellen A ja D, kaksi nuorta vastaan.
func _start_uinti() -> void:
	if mopo_trip == null or _uinti_game != null:
		return
	_uinti_day = day
	mopo_trip.stop()
	_mopo_foot_inside()
	state = "uinti"
	_hud.visible = false
	_mopo_label.visible = false
	_compass.visible = false
	CamCtl.free_mouse = true
	tilat.first("uintikilpailu", 0.3)
	var g := UintiGame.new()
	g.drunk = tilat.value("humala")
	g.finished.connect(_on_uinti_finished)
	_uinti_game = g
	add_child(g)


func _on_uinti_finished(place: int, time: float) -> void:
	_uinti_game = null
	CamCtl.free_mouse = false
	state = _vaala_state
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	_mopo_resume()
	if mopo_trip != null:
		mopo_trip._resume_frame = Engine.get_process_frames()
	if place == 0:
		_uinti_day = -1  # keskeytys ei kuluta yritystä
		_show_message("Jätit kisan kesken. Nuoret nauraa rannalla.", 2.5)
		return
	_advance_clock(30.0)
	tilat.add("stamina", -0.2)
	tilat.add("nalka", -0.05)
	if place == 1:
		maine = clampf(maine + 4.0, 0.0, 100.0)
		tilat.add("moraali", 0.2)
		tilat.first("uinti_voitto", 0.4)
		if _uinti_best <= 0.0 or time < _uinti_best:
			_uinti_best = time
		_show_message("Voitit Oulujoen uintikilpailun ajalla %.1f s (ennätys %.1f s)! Nuoret hurraa: \"Setä on joen kuningas!\" Maine +4." % [time, _uinti_best], 5.0)
	elif place == 2:
		maine = clampf(maine + 1.0, 0.0, 100.0)
		_show_message("Toinen sija (%.1f s). Maine +1. Ponkkarilta hyppäämistä kannattaa harjoitella." % time, 4.0)
	else:
		_show_message("Kolmas sija (%.1f s). Nuoret tarjoaa limut: \"Ensi kerralla paremmin, setä.\"" % time, 4.0)
	_save_game()


## Järkkärit ja lavatappelu (#183): Street Fighter -tappelu Oulujärven lavan pihalla (fight.gd: vastustaja "jarkkari", lavasteena Siitarin piha).
## Myytävät huumeet repussa (oksikodoni ja pervitiini, kaikki jatkoasteet): lisää valikkoon myyntirivit.
func _teini_myynti_valinnat(o: Array) -> void:
	for k in _laake_keys():
		if laake.get(k, 0) <= 0 or not LAAKE_JATKE.has(_laake_base(k)):
			continue
		var risk := _teini_riski(k)
		o.append(_opt("myy_" + k, "Myy %s (%s €)%s" % [_laake_label(k), _eur(_teini_hinta(k)), ", kiinnijäämisriski %d %%" % roundi(risk * 100.0) if risk > 0.0 else ""]))


func _teini_hinta(key: String) -> float:
	return APTEEKKI_MENU[_laake_base(key)][1] * APTEEKKI_TAKA_MULT


## Paljastumisriski annokselle: TEINI_KIINNI[aste], hoitajan lääkelaukulla jatkettu (puhdas) erä porrasta alempi (hs.porras).
func _teini_riski(key: String) -> float:
	return TEINI_KIINNI[mini(_laake_tier(key), TEINI_KIINNI.size() - 1)]


## Annoksen myynti: sama hinta heikkoudesta riippumatta, mutta jatkettu annos paljastuu todennäköisyydellä _teini_riski
## (roll: testissä kiinteä arpa, muuten satunnainen). fight: paljastuksen tappelu (tyhjä = Vaalan _start_teini_fight);
## caught: paljastusrepliikki ja lines: [hyvän kaman repliikit, miedon repliikit] (tyhjä = Vaalan omat).
func _teini_myy(key: String, roll := -1.0, fight := Callable(), caught := "", lines: Array = []) -> void:
	if laake.get(key, 0) <= 0:
		return
	var kiinni := _teini_riski(key)
	if (randf() if roll < 0.0 else roll) < kiinni:
		_talk_box.close()
		_show_message(caught if caught != "" else "Teini: \"Hetkinen... toi on jauhoa! Toi on JATKETTUA! Sää yritit huijata mua?!\"", 2.0)
		get_tree().create_timer(1.4).timeout.connect(fight if fight.is_valid() else _start_teini_fight)
		return
	laake[key] -= 1
	if laake[key] <= 0:
		laake.erase(key)
	var price := _teini_hinta(key)
	money += price
	Sfx.play("coin", -4.0)
	_rikos_event("myynti", {"key": key, "paikka": "vaala" if _in_vaala else "saloinen"})
	var pot := _laake_pot(key)
	var line: String = "Hyvää kamaa! Ei kysytä mistä." if pot >= 1.0 else ["Hmm, aika mietoa... mut ok.", "Vähän laimeeta, mut kelpaa.", "Joo joo, ota rahat."].pick_random()
	if lines.size() == 2:
		line = (lines[0] if pot >= 1.0 else lines[1]).pick_random()
	_talk_box.reply(line, _talk_options(), "+%s €. Rahaa %s €." % [_eur(price), _eur(money)])


func _start_teini_fight() -> void:
	if mopo_trip == null or state == "fight":
		return
	mopo_trip.stop()
	_mopo_foot_inside()
	_fight_source = "teini"
	var hp := 120.0 if tilat.effect("kipu") > 0 else 100.0
	var dmg := 1.2 if tilat.effect("humala") > 0 else 1.0
	tilat.add("stressi", -0.15)
	tilat.add("stamina", -0.2)
	tilat.first("tappelu_teini_diili", 0.3)
	_fight_prev = _vaala_state
	state = "fight"
	_hud.visible = false
	_mopo_label.visible = false
	_compass.visible = false
	fight.set_stage("siitari")
	fight.start(beers, "teini_diili", hp, dmg)


## Voitto: teini pakenee ja kamat jäävät. Häviö: teini ryöstää kaikki lääkkeet ja rahat.
func _teini_fight_end(won: bool, bags_used: int, thrown: int) -> void:
	state = _fight_prev
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	fight.set_stage("kmarket")
	beers = maxi(0, beers - bags_used - thrown)
	_mopo_resume()
	if mopo_trip != null:
		mopo_trip._resume_frame = Engine.get_process_frames()
	if _rikos_fight != null:  # huumekaupan riskin tappelu (esim. velan perintä): osa kertoo lopputuloksen
		var rf: Object = _rikos_fight
		_rikos_fight = null
		_show_message(rf.fight_end(won), 5.0)
		return
	_show_message(_teini_tulos(won), 4.0 if won else 5.0)


## Diilitappelun lopputulos (Vaala ja Saloinen): voitto antaa maineen, häviö vie rahat ja lääkkeet ja tunnin. Palauttaa viestin.
func _teini_tulos(won: bool) -> String:
	if won:
		tilat.add("moraali", 0.15)
		tilat.add("kokemus", 0.1)
		maine = clampf(maine + 2.0, 0.0, 100.0)
		Sfx.play("win_small", -4.0)
		return "K.O.! Teini pakeni itkien, eikä enää osta mitään. Lääkkeet ja rahat jäi sulle. Maine +2."
	var took := money
	var pills := 0
	for k in laake:
		pills += laake[k]
	money = 0.0
	laake.clear()
	perv_until = -1.0
	tilat.add("kipu", -0.3)
	tilat.add("moraali", -0.2)
	maine = clampf(maine - 5.0, 0.0, 100.0)
	_advance_clock(KO_MINUTES)
	Sfx.play("glass", -6.0, 0.8)
	return "Hävisit! Teini ryösti kaiken: %s € ja %d annosta lääkkeitä. Heräsit tunnin päästä. Maine −5." % [_eur(took), pills]


# --- Huumekaupan riskit (scripts/rikos/, osa.gd) -----------------------------------------------------------------
# Jokainen riski on oma osansa (velka, valeostaja, epäluulo, yliannos, huijari, autovarkaus). Tämä on niiden yhteinen
# pistorasia: osat ladataan nimen mukaan, jos tiedosto on olemassa, ja niiltä kysytään puheessa, logiikassa, uutena
# päivänä, tallennuksessa ja päiväkirjassa. Osat eivät koske main.gd:hen; tapahtumat kulkevat _rikos_eventin kautta.
## pentti: sivujuoni (#299) samalla rajapinnalla. paivi*: luku 6 "Päivi epäilee" (#326) ennen Penttiä, jotta Pentin
## Päivi-vihje (paivi_tutkii.hello) voittaa Pentin oman tervehdyksen.
const RIKOS_OSAT := ["velka", "valeostaja", "yliannos"]
const RIKOS_PIDATYS_MAINE := 10.0
var rikos: Array = []  # osien instanssit (osa.gd)
var _rikos_fight: Object = null  # osa, joka aloitti diilitappelun (_start_teini_fight): fight_end antaa loppuviestin


func _rikos_init() -> void:
	rikos.clear()
	for n in RIKOS_OSAT:
		var path := "res://scripts/rikos/%s.gd" % n
		if ResourceLoader.exists(path):
			_rikos_add(load(path).new(), n)


## Osa listaan (myös testin oma osa, tools/testit/rikos_koe_osa.gd).
func _rikos_add(o: Object, n: String) -> void:
	o.game = self
	o.nimi = n
	rikos.append(o)
	o.setup()


## Osa nimellä (esim. rikos_osa("yliannos").naloksoni); null, jos osaa ei ole.
func rikos_osa(n: String) -> Object:
	for r in rikos:
		if r.nimi == n:
			return r
	return null


func _rikos_event(ev: String, data := {}) -> void:
	for r in rikos:
		r.on_event(ev, data)


func _rikos_tick(e: bool) -> void:
	for r in rikos:
		r.tick(e)


## Ensimmäisen osan vihje, jos jokin osa pitää Saloisten apteekin luukun kiinni; "" = auki.
func _rikos_luukku_kiinni() -> String:
	for r in rikos:
		var t: String = r.luukku_kiinni()
		if t != "":
			return t
	return ""


## Päiväkirjan Riskit-sivun osiot (journal.gd _draw_risks): [{"otsikko", "rivit"}], tyhjät osat pois.
func _rikos_riskit() -> Array:
	var out: Array = []
	for r in rikos:
		var d: Dictionary = r.riskit()
		if not d.is_empty():
			out.append(d)
	return out


## Huumekaupan riski päättää päivän: cause "pidatys" (PIDÄTETTY) tai "yliannos" (ELVYTETTY), reason näkyy otsikon alla.
## Pidätys takavarikoi lääkkeet ja puolet rahoista ja vie mainetta. Vaalassa herätys kuten mopon kuolemassa (Päivi soittaa),
## Saloisissa _lose (Päivi motkottaa pihalla).
func _rikos_loppu(cause: String, reason: String) -> void:
	if state == "cutscene" or trailer_safe:
		return
	if cause == "pidatys":
		laake.clear()
		perv_until = -1.0
		money = floorf(money / 2.0)
		maine = clampf(maine - RIKOS_PIDATYS_MAINE, 0.0, 100.0)
	_rikos_fight = null
	if _in_vaala and mopo_trip != null and mopo_trip.active:
		_on_mopo_killed(cause, reason)
	else:
		_lose(reason, cause)


# --- Huumekauppa Saloisissa (huume_saloinen.gd) ------------------------------------------------------------------
# Ostajat: kaukalon iltateinit (saloinen_teinit.gd, klo 20–01) ja laavun teinijengi (laavu_guard.gd peaceful, kun repussa
# on myytävää). Myynti, riski ja lopputulos ovat Vaalan (_teini_myynti_valinnat, _teini_myy, _teini_tulos); paljastus
# vie tappeluun K-Marketin lavasteessa (fight.gd "teini_diili", _fight_source "teini_saloinen").
func _start_lava_tappelu() -> void:
	if mopo_trip == null or state == "fight":
		return
	_lava_tappelu_day = day
	mopo_trip.stop()
	_mopo_foot_inside()
	_fight_source = "lava"
	var hp := 120.0 if tilat.effect("kipu") > 0 else 100.0
	var dmg := 1.2 if tilat.effect("humala") > 0 else 1.0
	tilat.add("stressi", -0.15)
	tilat.add("kipu", -0.3)
	tilat.add("stamina", -0.2)
	tilat.first("tappelu_jarkkari", 0.3)
	_fight_prev = _vaala_state
	state = "fight"
	_hud.visible = false
	_mopo_label.visible = false
	_compass.visible = false
	fight.set_stage("siitari")
	fight.start(beers, "jarkkari", hp, dmg)


func _lava_tappelu_end(won: bool, bags_used: int, thrown: int) -> void:
	state = _fight_prev
	_hud.visible = true
	_mopo_label.visible = true
	_compass.visible = true
	fight.set_stage("kmarket")
	beers = maxi(0, beers - bags_used - thrown)
	_mopo_resume()
	if mopo_trip != null:
		mopo_trip._resume_frame = Engine.get_process_frames()
	if won:
		tilat.add("moraali", 0.2)
		tilat.add("kokemus", 0.1)
		mielihyva = clampf(mielihyva + 8.0, 0.0, 100.0)
		maine = clampf(maine + 3.0, 0.0, 100.0)
		Sfx.play("win_small", -4.0)
		_show_message("K.O.! Järkkäri istahti portaille pidelemään leukaansa. Pihan nuoret hurraa: \"Setä on legenda!\" Maine +3.", 4.5)
	else:
		var took := minf(5.0, money)
		money -= took
		tilat.add("kipu", -0.2)
		tilat.add("moraali", -0.1)
		maine = clampf(maine - 3.0, 0.0, 100.0)
		_show_message("Hävisit! Järkkäri vei %s ja käski lähteä ennen leimatarkastusta. Maine −3." % ("%s €" % _eur(took) if took > 0.0 else "ylpeyden"), 4.0)


func _siitari_fight_end(won: bool, bags_used: int, thrown: int) -> void:
	state = _fight_prev
	_hud.visible = true
	fight.set_stage("kmarket")
	beers = maxi(0, beers - bags_used - thrown)
	siitari_int.busy = false
	siitari_int._enter_frame = Engine.get_process_frames()
	siitari_int.walker.activate()
	var raahe := _quarrel_foe == "raahelainen"
	if won:
		if raahe:
			siitari_int.raahe_leave()
		else:
			siitari_int.hedelma_leave()
		# Voittajalle talo tarjoaa kaljan.
		tilat.add("humala", 0.08)
		tilat.add("moraali", 0.15)
		tilat.add("kokemus", 0.1)
		mielihyva = clampf(mielihyva + 10.0, 0.0, 100.0)
		maine = clampf(maine + 3.0, 0.0, 100.0)
		Sfx.play("pour" if Sfx.FILES.has("pour") else "glass", -6.0)
		siitari_int.bartender_say("Tuosta hyvästä talo tarjoaa! Kalja voittajalle.")
		_show_message(("K.O.! Raahen jätkät häipyi pihalta. Baarimikko tarjoaa voittajalle kaljan, ja pajatso on vapaa." if raahe
			else "K.O.! Hedelmäpelin mies istui seurueen pöytään nuolemaan haavojaan. Baarimikko tarjoaa voittajalle kaljan."), 4.0)
	else:
		var took := minf(5.0, money)
		money -= took
		tilat.add("kipu", -0.2)
		tilat.add("moraali", -0.1)
		maine = clampf(maine - 3.0, 0.0, 100.0)
		var lost := "%s €" % _eur(took) if took > 0.0 else "ylpeyden"
		if raahe:
			siitari_int.raahe_say("Pajatso on meiän, sanoin mää!", 0)
			_show_message("Hävisit! Raahen jätkät vei %s ja jatkaa pajatsoa." % lost, 3.5)
		else:
			siitari_int.hedelma_say("Ja nyt soi iskelmä. Kiitos vitosesta!", 1)
			_show_message("Hävisit! Hedelmäpelin mies vei %s ja jatkaa peliä." % lost, 3.5)


func _on_fight_finished(won: bool, bags_used: int, thrown := 0) -> void:
	if won:
		tilat.first("tappelu_voitto", 0.2)  # päiväkirjan "Nyrkit puhuu" (quests.gd)
	if _fight_source == "teini":
		_teini_fight_end(won, bags_used, thrown)
		return
	if _fight_source == "lava":
		_lava_tappelu_end(won, bags_used, thrown)
		return
	if _fight_source == "siitari":
		_siitari_fight_end(won, bags_used, thrown)
		return
	state = _fight_prev
	_hud.visible = true
	player.activate_camera()
	player.controls_enabled = true
	beers = maxi(0, beers - bags_used - thrown)
	var note := "\nKassi-iskut rikkoi %d kaljaa." % bags_used if bags_used > 0 else ""
	if thrown > 0:
		note += "\nHeitit %d kaljaa vastustajaa päin." % thrown
	if _fight_source == "kauppias":
		_kauppias_fight_end(won, note)
		return
	if _fight_source == "teini_saloinen":
		return
	var loser_node: Node3D = {"juntti": juntti, "laavu": guard, "tractor": tractor}[_fight_source]
	if won:
		loser_node.defeat()
		tilat.add("moraali", 0.1)  # voitto kumoaa tappelun moraalimenetyksen
		tilat.add("kokemus", 0.1)
		var who := "Juntti lähti itkien kotiin."
		if _fight_source == "tractor":
			who = "Jyväjemmari ajoi murjottamaan. Pelto on nyt vapaata riistaa!"
		elif _fight_source == "laavu":
			laavu_conquered = true
			_save_game()
		_show_message("K.O.! %s%s" % [who, note], 3.0)
	else:
		loser_node.gloat()
		player.stun(_fight_dir)
		var foe := "Juntti"
		if _fight_source == "tractor":
			foe = "Jyväjemmari"
		_advance_clock(KO_MINUTES)
		tilat.add("kipu", -0.2)
		tilat.add("moraali", -0.1)
		maine = clampf(maine - 3.0, 0.0, 100.0)
		var ko := "\nHeräsit ojasta tunnin päästä. Kylki on kipeä."
		if beers > 0:
			beers = maxi(0, beers - 2)
			Sfx.play("glass", -3.0)
			_show_message("Hävisit! %s potkaisi kassia, 2 kaljaa rikki.%s%s" % [foe, note, ko], 3.5)
		else:
			var took := minf(5.0, money)
			money -= took
			var what := "vitosen \"lainaksi\"" if took >= 5.0 else "viimeiset %s €" % _eur(took)
			_show_message(("Hävisit! %s vei %s.%s" % [foe, what, ko]) if took > 0.0 else
				"Hävisit! %s penkoi taskut, mutta ne oli tyhjät.%s" % [foe, ko], 3.5)
	player.set_carrying(beers > 0)


## Juoksukaljat: kauppias lähtee perään kaupan ovelta. Saloisissa (taxi = true) etumatka riittää juuri ja juuri
## taksille, kun juoksee suoraan; Vaalassa taksia ei ole, joten edessä on aina tappelu.
func _start_shop_chase(door: Vector3, taxi: bool) -> void:
	if is_instance_valid(_shop_chaser):
		_shop_chaser.queue_free()
	var c := ShopChaser.new()
	add_child(c)
	c.global_position = door
	c.target_fn = func() -> Node3D: return player
	if _in_vaala:
		var vl: Node3D = mopo_trip.vaala
		c.ground_fn = func(x: float, z: float) -> float:
			var lp: Vector3 = vl.to_local(Vector3(x, 0, z))
			return vl.to_global(Vector3(lp.x, vl.h(lp.x, lp.z), lp.z)).y
	c.delay = 2.0
	c.caught.connect(func(dir: Vector3) -> void:
		if state == "ulkona":
			_start_fight("kauppias", "kauppias", dir))
	_shop_chaser = c


func _chasing() -> bool:
	return is_instance_valid(_shop_chaser) and _shop_chaser.is_chasing()


## Tappelu kauppiaan kanssa ohi: voitolla kaljat jäävät (heitetyt menivät), tappiolla kauppias vie loput kaljat
## (Vaalassa myös juostut Koskenkorvat) takaisin hyllyyn, eikä kuutosta ole haettu.
## Kauppias otti varastetut takaisin (paitsi kaljat ja viinat, jotka käsitellään erikseen). Palauttaa nimet.
func _reclaim_loot() -> PackedStringArray:
	var out := PackedStringArray()
	for k in _chase_loot.get("cart", []):
		match String(k):
			"makkara":
				has_sausage = false
				out.append("makkarat")
			"tikut":
				has_matches = false
			"suklaa":
				has_chocolate = false
				out.append("suklaan")
			"turbohiiva":
				has_turbo = false
			"sokeri":
				has_sugar = false
			"teippi", "nippu", "sahkoteippi":
				out.append("tarvikkeet")
			"pulla", "piirakka":
				food[k] = food.get(k, 0) - 1
				if food[k] <= 0:
					food.erase(k)
				out.append("eväät")
	var bag: Dictionary = _chase_loot.get("bag", {})
	for prod in bag:
		paivi_bag.erase(prod)
	if not bag.is_empty():
		out.append("Päivin ostokset")
	return out


func _kauppias_fight_end(won: bool, note: String) -> void:
	var c := _shop_chaser
	_shop_chaser = null
	if won:
		if is_instance_valid(c):
			c.defeat()
		tilat.add("moraali", 0.1)
		tilat.add("kokemus", 0.1)
		_show_message("K.O.! Kauppias laahusti kassalle. Tavarat jäi sulle!%s" % note, 3.5)
		_chase_loot = {}
		# Kauppias soittaa poliisit: Saloisissa poliisiauto, Vaalassa nimismies jalan.
		get_tree().create_timer(3.0).timeout.connect(func() -> void:
			if state != "ulkona":
				return
			if _in_vaala or _at_mokki():
				_nimismies_shop_raid())
	else:
		if is_instance_valid(c):
			c.gloat()
		if player.has_method("stun"):
			player.stun(_fight_dir)
		var took := beers if _chase_loot.get("kalja", true) else 0
		if _chase_loot.get("kalja", true):
			beers = 0
		viina_pullot = maxi(0, viina_pullot - _chase_viina)
		var back := _reclaim_loot()
		Sfx.play("glass", -6.0, 0.8)
		var what := PackedStringArray()
		if took > 0:
			what.append("%d kaljaa" % took)
		what.append_array(back)
		_show_message("Hävisit! Kauppias vei %s takaisin hyllyyn ja kung fu -potkaisi perään.%s" % [
			", ".join(what) if not what.is_empty() else "tavarat", note], 3.5)
	_chase_viina = 0
	_chase_loot = {}
	player.set_carrying(beers > 0)


# --- Tarina (story.gd) ---------------------------------------------------------------------------------

const JEMMA_GOAL := 24

const FIRE_HALOT := 4
var kota_polkyt := 0
var kota_halot := 0
var _minigame_prev := "ulkona"
var tarinat_kuultu: Array = []  # kuultujen tarinoiden indeksit (tallentuu)
var _kota_chat_t := 6.0
var _edge_cd := 0.0

## Kartan reunalla: hahmon kommentit (alue, repliikit).
const EDGE_LINES := {
	"west": ["Valtatie 8 vie Ouluun. Ei tänään, kalja lämpenee.", "Tuolla on Pattijoki. Sinne ei kukaan mene vapaaehtoisesti.",
		"Länteen on vain meri ja Hailuoto. Pyörä ei kellu."],
	"north": ["Tuolla on Raahen keskusta ja Alko... ei, pysytään suunnitelmassa.", "Pohjoisessa on vain teollisuusalue ja anoppi Pirjo. Takaisin!",
		"Tästä eteenpäin navigaattori sanoisi: käänny ympäri."],
	"east": ["Idässä on pelkkää suota ja Pekan jäniksiä.", "Tuonne ei ole tietä. Eikä kauppaa. Eikä järkeä.",
		"Mettää ja mettää. Ei täällä ole kaljaa."],
	"south": ["Tekojärven takana on Pyhäjoki. Ei sinne pyörällä.", "Tästä alkaa Siikajoen kunta. Siellä on omat juntit.",
		"Etelään on liian pitkä matka kuutosen kanssa."],
	"any": ["Kartta loppuu tähän. Päivi sanoi, ettei pidemmälle.", "Maailman reuna. Saloisten raja. Sama asia.",
		"Ei jakseta. Kauppa on toiseen suuntaan.", "Tuolla ei ole mitään. Tai jos on, niin se ei kuulu mulle."],
}
const CARRY_FOOT := 12  # jalan jaksaa kantaa kaksi kuutosta
const CARRY_BIKE := 6  # pyörän tarakalle mahtuu kuutonen

## Tallennuksesta luettu saman päivän tila (_load_game), palautetaan käynnistyksessä (_restore_today).
var _saved_today := {}


## Kesken päivän tallennettu peli jatkuu samalla kauppalistalla, Päivin kassilla ja kannettavilla.
## Palauttaa false, jos tallennus oli eri päivältä (tai vanha), jolloin lista arvotaan.
func _restore_today() -> bool:
	var t := _saved_today
	_saved_today = {}
	paivi_bag = t.get("kassi", {})
	paivi_placed = t.get("paikoillaan", {})
	_list_done = t.get("lista_valmis", false)
	beers = t.get("kaljat", 0)
	food = t.get("ruoka", {})
	has_sausage = t.get("makkara", false)
	has_matches = t.get("tikut", false)
	for id in t.get("kertaalleen", []):
		if not id in _today:
			_today.append(id)  # käynnistyksessä jo kirjatut säilyvät
	player.set_carrying(beers > 0)
	walker_out.set_carrying(beers > 0)
	return true


func _load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	# Vanhan version jemmat (kaljat/laavu/grilli) eivät siirry: Päivi löysi ne.
	laavu_conquered = cfg.get_value("peli", "laavu_vallattu", false)
	money = cfg.get_value("peli", "rahat", START_MONEY)
	day = cfg.get_value("peli", "paiva", 1)
	clock_min = cfg.get_value("peli", "kello", DAY_START)
	_saved_today = {}
	if cfg.get_value("tanaan", "paiva", -1) == day:
		for k in cfg.get_section_keys("tanaan"):
			_saved_today[k] = cfg.get_value("tanaan", k)
	has_chocolate = cfg.get_value("peli", "suklaa", false)
	has_flowers = cfg.get_value("peli", "kukat", false)
	ronttoset = cfg.get_value("peli", "ronttoset", 0)
	_kahvipoyta_day = cfg.get_value("peli", "kahvipoyta_paiva", -1)
	has_onki = cfg.get_value("peli", "onki", false)
	kalalupa = cfg.get_value("peli", "kalalupa", false)
	has_virveli = cfg.get_value("peli", "virveli", false)
	madot = cfg.get_value("peli", "madot", 0)
	mielihyva = cfg.get_value("peli", "mielihyva", 0.0)
	drone_photos = cfg.get_value("drooni", "kuvat", [])
	pontikka_found = cfg.get_value("drooni", "pontikka", false)
	viina_found = cfg.get_value("mokki", "viinakatkot", [])
	asema_katkot = cfg.get_value("asema", "katkot", {})
	kolmio.load_from(cfg)
	for r in rikos:
		r.load_from(cfg)
	reseptit = int(cfg.get_value("asema", "reseptit", 0))
	laake = cfg.get_value("asema", "laake", {})
	perv_until = cfg.get_value("asema", "perv_until", -1.0)
	perv_mult = cfg.get_value("asema", "perv_mult", PERV_MULT)
	klaffipoyta = cfg.get_value("asema", "klaffipoyta", false)
	craft_known = cfg.get_value("asema", "craft_known", {})
	headphones.found = cfg.get_value("kuulokkeet", "loydetty", false)
	phone.found = cfg.get_value("puhelin", "loydetty", false)
	_set_outfit(cfg.get_value("pelaaja", "asu", "tuulipuku"))
	_set_hat(cfg.get_value("pelaaja", "hattu", ""))
	# Yksi pari: vanhat tallennukset ("koti" / "mokki") luetaan jalassa olevaksi, ja jalassa oleva voittaa repun.
	_set_boots("jalassa" if cfg.get_value("pelaaja", "saappaat", "") != "" else "")
	Saappaat.bag = "repussa" if Looks.boots == "" and cfg.get_value("pelaaja", "saappaat_repussa", "") != "" else ""
	phone.volume = cfg.get_value("puhelin", "voimakkuus", 2)
	viina_pullot = cfg.get_value("mokki", "viinapullot", 0)
	atm_day = cfg.get_value("peli", "otto_paiva", 0)
	maine = cfg.get_value("peli", "maine", 0.0)
	wine_start = cfg.get_value("viini", "alku", -1)
	wine_days = cfg.get_value("viini", "paivat", 0)
	wine_locked = cfg.get_value("viini", "lukossa", false)
	_tape_day = cfg.get_value("uutiset", "nauha_paiva", -1)
	has_koppa = cfg.get_value("pelaaja", "koppa", false)
	wine_endings = cfg.get_value("viini", "loput", 0)
	has_yeast = cfg.get_value("viini", "hiiva", false)
	has_turbo = cfg.get_value("viini", "turbo", false)
	has_sugar = cfg.get_value("viini", "sokeri", false)
	pontikka = cfg.get_value("viini", "pontikka", 0)
	has_korpihiiva = cfg.get_value("viini", "korpihiiva", false)
	var vm = cfg.get_value("viini", "saavit", {})  # null ei kelpaa oletukseksi (Godot: "no default")
	if vm is Dictionary and vm.has("koti") and vm.has("paapeli"):
		vat_mix = vm
	mwine_start = cfg.get_value("paapeli", "viini_alku", -1)
	mwine_days = cfg.get_value("paapeli", "viini_paivat", 0)
	mwine_locked = cfg.get_value("paapeli", "viini_lukossa", false)
	mwine_endings = cfg.get_value("paapeli", "bileet", 0)
	mokki_forage_revealed = cfg.get_value("paapeli", "marjapaikat", false)
	# Päivästä toiseen säilyvät (uusi päivä ei nollaa): ämpärin marjat ja sienet, kodan pölkyt ja halot, rikkinäinen
	# drooni ja Sinikan nurmikon leikkuu (tarina).
	bucket = cfg.get_value("peli", "ampari", {})
	var fs: Array = cfg.get_value("peli", "poimitut", [])  # [indeksi, kasvaa takaisin -päivä]
	for e in fs:
		pass
	_regrow_forage()
	kota_polkyt = cfg.get_value("kota", "polkyt", 0)
	kota_halot = cfg.get_value("kota", "halot", 0)
	drone_broken_day = cfg.get_value("peli", "drooni_rikki", -1)
	if mokki != null:
		mokki.set_sauna_fixed(cfg.get_value("paapeli", "savusauna_korjattu", false))
		hommat.sauna_fixed = mokki.sauna_fixed
	tarinat_kuultu = cfg.get_value("kota", "tarinat", [])
	sinikka_task = cfg.get_value("sinikka", "tehtava", 0)
	tikka_ennatys = cfg.get_value("mokki", "tikka_ennatys", 0)
	mtikka_ennatys = cfg.get_value("mokki", "mtikka_ennatys", 0)
	hommat.reviews = cfg.get_value("mokki", "arvostelut", [])
	hommat.banned_day = cfg.get_value("mokki", "haatopaiva", -1)
	_pullot_day = cfg.get_value("paivarajat", "pullot", -1)
	_purkka_day = cfg.get_value("paivarajat", "purkka", -1)
	_kesaduuni_day = cfg.get_value("paivarajat", "kesaduuni", -1)
	_kasetti_day = cfg.get_value("paivarajat", "kasetti_soitettu", -1)
	_letka_day = cfg.get_value("paivarajat", "letka", -1)
	_lava_tappelu_day = cfg.get_value("paivarajat", "lava_tappelu", -1)
	_uinti_day = cfg.get_value("paivarajat", "uinti", -1)
	_uinti_best = cfg.get_value("peli", "uinti_paras", 0.0)
	_kasetti = cfg.get_value("peli", "oma_kasetti", false)
	_hengailu_day = cfg.get_value("paivarajat", "hengailu", -1)
	_siima_day = cfg.get_value("paivarajat", "pajatso_siima", -1)
	_lava_pass = cfg.get_value("paivarajat", "lavaleima", "")
	_lava_pass_day = cfg.get_value("paivarajat", "lavaleima_paiva", -1)
	_leima_day = cfg.get_value("paivarajat", "rakaleima", -1)
	_lava_copy = cfg.get_value("paivarajat", "rakaleima_kopio", {})
	_santtu_lava_day = cfg.get_value("paivarajat", "santtu_lava", -1)
	_kuutonen_day = cfg.get_value("paivarajat", "kuutonen", -1)
	_tv_day = cfg.get_value("paivarajat", "tv_lahetys", -1)
	_kokko_day = cfg.get_value("paivarajat", "kokko", -1)
	_santtu_gossip = cfg.get_value("peli", "juoru_santtu", false)
	_tv_gossip = cfg.get_value("peli", "juoru_tv", false)
	_paivi_mad = cfg.get_value("peli", "paivi_vihainen", false)
	_paivi_mad_day = cfg.get_value("paivarajat", "paivi_vauhdissa", -1)
	_kaljarauha = cfg.get_value("peli", "kaljarauha", false)
	_resume_mokki = cfg.get_value("mokki", "jatka_mokilta", false)
	hommat.nights = cfg.get_value("mokki", "yot", 0)
	var hm: Dictionary = cfg.get_value("mokki", "hommat", {})
	_resume_hommat = hm if hm.get("paiva", -1) == day else {}
	paivi_credit = cfg.get_value("paivi", "hyvitykset", [])
	koris_best = cfg.get_value("koris", "ennatys", 0)
	tilat.load_from(cfg)
	if not cfg.get_value("tarina", "luku4_avaimet", false):
		# Ennen erillisiä avaimia "asema" ja "juna" kuittasivat kumman tahansa aseman ja suunnan: luku 3:n tehneillä
		# ne olivat todennäköisesti Vaalan matkalta, joten siirretään kerran uusille avaimille.
		if "mopokisa_voitto" in tilat.firsts:
			for k in ["asema", "juna"]:
				if k in tilat.firsts:
					tilat.first(k + ("_vaala" if k == "asema" else "_saloinen"), 0.0)
	hanhikivi.load_from(cfg)
	pakkahuone.load_from(cfg)
	peruskivi.load_from(cfg)
	manamansalo.load_from(cfg)
	wanharaahe.load_from(cfg)
	kuvakirkko.load_from(cfg)
	vanhaherra.load_from(cfg)
	karhut.load_from(cfg)
	hiidenportti.load_from(cfg)
	pyhakoski.load_from(cfg)
	messenius.load_from(cfg)
	kalajoki.load_from(cfg)
	raate.load_from(cfg)
	korkit.load_from(cfg)
	# Kesken jäänyt keikka jatkuu samana päivänä: keräämättömät roskat takaisin pihalle.
	var roskat: Array = cfg.get_value("honganpalo", "roskat", [])
	quests.load_from(cfg)
	_taxi_mokki_return = cfg.get_value("tarina", "taksi_paluu", false)
	_resume_saved = cfg.get_value("peli", "paikka", [])


func _save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("peli", "laavu_vallattu", laavu_conquered)
	cfg.set_value("peli", "rahat", money)
	cfg.set_value("peli", "paiva", day)
	cfg.set_value("peli", "kello", clock_min)
	# Päivän aikaiset (uusi päivä nollaa): kauppalista, Päivin kassi ja kädessä kannettavat. Palautetaan vain samana päivänä.
	cfg.set_value("tanaan", "paiva", day)
	cfg.set_value("tarina", "luku4_avaimet", true)
	cfg.set_value("tanaan", "kassi", paivi_bag)
	cfg.set_value("tanaan", "paikoillaan", paivi_placed)
	cfg.set_value("tanaan", "lista_valmis", _list_done)
	cfg.set_value("tanaan", "kaljat", beers)
	cfg.set_value("tanaan", "ruoka", food)
	cfg.set_value("tanaan", "makkara", has_sausage)
	cfg.set_value("tanaan", "tikut", has_matches)
	cfg.set_value("tanaan", "kertaalleen", _today)  # _once_today: tämän päivän kertakommentit ja -bonukset
	# Kerran päivässä -rajat (päivänumeroita): lataus ei saa avata niitä uudelleen samana päivänä.
	cfg.set_value("paivarajat", "pullot", _pullot_day)
	cfg.set_value("paivarajat", "purkka", _purkka_day)
	cfg.set_value("paivarajat", "kesaduuni", _kesaduuni_day)
	cfg.set_value("paivarajat", "kasetti_soitettu", _kasetti_day)
	cfg.set_value("paivarajat", "letka", _letka_day)
	cfg.set_value("paivarajat", "lava_tappelu", _lava_tappelu_day)
	cfg.set_value("paivarajat", "uinti", _uinti_day)
	cfg.set_value("peli", "uinti_paras", _uinti_best)
	cfg.set_value("peli", "oma_kasetti", _kasetti)
	cfg.set_value("paivarajat", "hengailu", _hengailu_day)
	cfg.set_value("paivarajat", "pajatso_siima", _siima_day)
	cfg.set_value("paivarajat", "lavaleima", _lava_pass)
	cfg.set_value("paivarajat", "lavaleima_paiva", _lava_pass_day)
	cfg.set_value("paivarajat", "rakaleima", _leima_day)
	cfg.set_value("paivarajat", "rakaleima_kopio", _lava_copy)
	cfg.set_value("paivarajat", "santtu_lava", _santtu_lava_day)
	cfg.set_value("paivarajat", "kuutonen", _kuutonen_day)
	cfg.set_value("paivarajat", "tv_lahetys", _tv_day)
	cfg.set_value("paivarajat", "kokko", _kokko_day)
	# Seuraavan aamun juorut ja Päivin vauhti: eivät saa kadota tallennuksen yli.
	cfg.set_value("peli", "juoru_santtu", _santtu_gossip)
	cfg.set_value("peli", "juoru_tv", _tv_gossip)
	cfg.set_value("peli", "paivi_vihainen", _paivi_mad)
	cfg.set_value("paivarajat", "paivi_vauhdissa", _paivi_mad_day)
	cfg.set_value("peli", "kaljarauha", _kaljarauha)  # koskee seuraavaa aamua
	# Mökillä tai Vaalassa tallennettu peli jatkuu mökin pihasta (_resume_at_mokki), Santun hommat samana päivänä.
	cfg.set_value("mokki", "jatka_mokilta", _away_at_mokki())
	if hommat != null:
		cfg.set_value("mokki", "yot", hommat.nights)
		cfg.set_value("mokki", "hommat", {"paiva": day, "active": hommat.active, "tasks": hommat.tasks, "done": hommat.done,
			"hermo": hommat.hermo, "progress": hommat.progress, "beer_used": hommat.beer_used, "snitched": hommat.snitched,
			"carry": hommat.carry})
	cfg.set_value("mokki", "haatopaiva", hommat.banned_day if hommat != null else -1)
	cfg.set_value("peli", "suklaa", has_chocolate)
	cfg.set_value("peli", "kukat", has_flowers)
	cfg.set_value("peli", "ronttoset", ronttoset)
	cfg.set_value("peli", "kahvipoyta_paiva", _kahvipoyta_day)
	cfg.set_value("peli", "onki", has_onki)
	cfg.set_value("peli", "kalalupa", kalalupa)
	cfg.set_value("peli", "virveli", has_virveli)
	cfg.set_value("peli", "madot", madot)
	cfg.set_value("peli", "mielihyva", mielihyva)
	cfg.set_value("drooni", "kuvat", drone_photos)
	cfg.set_value("drooni", "pontikka", pontikka_found)
	cfg.set_value("mokki", "viinakatkot", viina_found)
	cfg.set_value("asema", "katkot", asema_katkot)
	kolmio.save_to(cfg)
	for r in rikos:
		r.save_to(cfg)
	cfg.set_value("asema", "reseptit", reseptit)
	cfg.set_value("asema", "laake", laake)
	cfg.set_value("asema", "perv_until", perv_until)
	cfg.set_value("asema", "perv_mult", perv_mult)
	cfg.set_value("asema", "klaffipoyta", klaffipoyta)
	cfg.set_value("asema", "craft_known", craft_known)
	cfg.set_value("kuulokkeet", "loydetty", headphones.found)
	cfg.set_value("puhelin", "loydetty", phone.found)
	cfg.set_value("pelaaja", "asu", Looks.outfit)
	cfg.set_value("pelaaja", "hattu", Looks.hat)
	cfg.set_value("pelaaja", "saappaat", Looks.boots)
	cfg.set_value("pelaaja", "saappaat_repussa", Saappaat.bag)
	cfg.set_value("puhelin", "voimakkuus", phone.volume)
	cfg.set_value("mokki", "viinapullot", viina_pullot)
	cfg.set_value("peli", "otto_paiva", atm_day)
	cfg.set_value("peli", "maine", maine)
	cfg.set_value("viini", "alku", wine_start)
	cfg.set_value("viini", "paivat", wine_days)
	cfg.set_value("viini", "lukossa", wine_locked)
	cfg.set_value("uutiset", "nauha_paiva", _tape_day)
	cfg.set_value("pelaaja", "koppa", has_koppa)
	cfg.set_value("viini", "loput", wine_endings)
	cfg.set_value("viini", "hiiva", has_yeast)
	cfg.set_value("viini", "turbo", has_turbo)
	cfg.set_value("viini", "sokeri", has_sugar)
	cfg.set_value("viini", "pontikka", pontikka)
	cfg.set_value("viini", "korpihiiva", has_korpihiiva)
	cfg.set_value("viini", "saavit", vat_mix)
	cfg.set_value("paapeli", "viini_alku", mwine_start)
	cfg.set_value("paapeli", "viini_paivat", mwine_days)
	cfg.set_value("paapeli", "viini_lukossa", mwine_locked)
	cfg.set_value("paapeli", "bileet", mwine_endings)
	cfg.set_value("paapeli", "marjapaikat", mokki_forage_revealed)
	cfg.set_value("peli", "ampari", bucket)
	cfg.set_value("kota", "polkyt", kota_polkyt)
	cfg.set_value("kota", "halot", kota_halot)
	cfg.set_value("peli", "drooni_rikki", drone_broken_day)
	cfg.set_value("paapeli", "savusauna_korjattu", mokki.sauna_fixed if mokki != null else false)
	cfg.set_value("kota", "tarinat", tarinat_kuultu)
	cfg.set_value("sinikka", "tehtava", sinikka_task)
	cfg.set_value("mokki", "tikka_ennatys", tikka_ennatys)
	cfg.set_value("mokki", "mtikka_ennatys", mtikka_ennatys)
	if hommat != null:
		cfg.set_value("mokki", "arvostelut", hommat.reviews)
	cfg.set_value("paivi", "hyvitykset", paivi_credit)
	cfg.set_value("koris", "ennatys", koris_best)
	if tilat != null:
		tilat.save_to(cfg)
	if story != null:
		cfg.set_value("tarina", "taksi_paluu", _taxi_mokki_return)
	if endings != null:
		endings.save_to(cfg)
	if quests != null:
		quests.save_to(cfg)
	if bike != null:
		cfg.set_value("peli", "pyora_tallissa", bike_in_garage)
	cfg.save(SAVE_PATH)


## Häviö: WASTED-välianimaatio ja Päivin motkotus, sitten uusi päivä lähimmästä turvapaikasta.
## at = häviön paikka (oletus pelaaja); annettuna (mopomatka) uusi päivä alkaa kotoa.
func _lose(reason: String, cause := "default", at := Vector3.INF) -> void:
	if state == "cutscene" or trailer_safe:
		return
	state = "cutscene"
	_task_failed()
	player.controls_enabled = false
	_hud.visible = false
	var spawn := _koti_spawn()  # kuolemasta herätään aina kotona, ja Päivi motkottaa pihalla
	_day_end = {"car": "auto", "train": "auto", "police": "poliisi", "pidatys": "poliisi", "yliannos": "ulko",
		"wife": "paivi"}.get(cause, "ulko")
	var choco := _offer_chocolate()
	_choco_mercy = choco == "ok"
	if has_flowers:
		has_flowers = false
		_morning_info.append("Kukkakimppu lytistyi jossain matkalla.")
	cutscene.wasted(player.global_position if at == Vector3.INF else at, reason, cause, _koti_spawn(),
		func() -> void: _new_day(spawn, true), choco)


## Suklaa annetaan Päiville automaattisesti motkotuksen hetkellä. Palauttaa "" (ei suklaata), "ok" tai "fail".
func _offer_chocolate() -> String:
	if not has_chocolate:
		return ""
	has_chocolate = false
	return "ok" if randf() < CHOCO_CHANCE else "fail"


## Grafiikan laatu (Settings): varjot, SSAO/SSIL, hehku, ruohon tiheys, lähipuiden etäisyys, FPS-näyttö.
## Erittäin matalalla ei ole auringon varjoja: ne piirtäisivät lähimaailman neljästi lisää joka ruudulla.
func _apply_settings() -> void:
	var q: int = Settings.get_v("quality")
	_env.ssao_enabled = q >= 2
	_env.ssil_enabled = q >= 3
	_env.glow_enabled = q >= 2
	_sun.shadow_enabled = q >= 1
	_sun.directional_shadow_max_distance = [70.0, 70.0, 120.0, 180.0][q]
	_sun.shadow_blur = [0.5, 0.5, 1.0, 1.0][q]
	# Varjojen hinta laatutason mukaan: atlas, pehmeiden reunojen suodatus ja kaskadit (matalalla kaksi neljän sijaan:
	# lähimaailma piirtyy varjoihin kahdesti eikä neljästi).
	RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 4096][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 1, 2, 3][q])
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q <= 1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Näkyvyysetäisyys: usva ja kameran kaukoraja (cam_ctl.gd) yhdessä; täydellä 900 m on entiset 90–700 m.
	var far: float = Settings.view_far()
	_env.fog_depth_begin = 90.0 * far / 900.0
	_env.fog_depth_end = 700.0 * far / 900.0
	_fps_label.visible = Settings.get_v("show_fps")
	get_tree().call_group(B.GUIDES, "set_visible", Settings.get_v("show_guides"))


## Uusi päivä turvapaikasta: vaarat ja kauppa nollautuvat, jemma, rahat ja laavun valtaus säilyvät.
## where = "gasthaus": herätys Vaalan Gasthausista. Saloisten asiat odottavat kuten mökillä, mutta Santun hommia
## ei arvota eikä lappua kirjoita Santtu.
func _new_day(spawn: Vector3, lost: bool, intro := "", where := "") -> void:
	_clock_fast = false
	day += 1
	var stats_note := _end_day_stats(true)
	_regrow_forage()
	beers = 0
	food.clear()
	_place_on_foot(spawn + Vector3(0, 0.3, 0))
	walker_out.rotation.y = 0.0
	has_sausage = false
	has_matches = false
	fire_lit = false
	sausage_done = false
	_grill_t = -1.0
	_stop_picking(false)
	if mokki != null:
		mokki.reset_sauna()
		mokki.set_tub_fire(false)
	_set_carry("")
	saalis.clear()
	smoker_load.clear()
	smoker_fuel = 0.0
	smoker_temp = 18.0
	var bonus := ""
	if money < START_MONEY:
		if lost:
			_morning_info.append("Takin taskusta löytyi vähän rahaa.")
		money = START_MONEY
	if mwine_locked and day - mwine_lock_day >= WINE_LOCK_DAYS:
		mwine_locked = false
		mwine_lock_day = -1
		_morning_info.append("Santtu ja sinä lupasitte jotain Paapelin viinistä... Ei muista kumpikaan. Saavi odottaa.")
	_beasts_today = 0
	_beast_forest_t = 0.0
	_kalle_sold = 0
	if kalle != null:
		kalle.set_hiding(false)
	if _beast != null and is_instance_valid(_beast):
		_beast.queue_free()
	_beast = null
	if bitten:
		bitten = false  # parani yöllä (ei ensiapua uuden päivän kipuun)
		wound_big = false
		walker_out.hurt = false
		walker_out.hurt_speed = walker_out.HURT_SPEED
		_morning_info.append("Puremahaava parani yön aikana.")
	_day_end = ""
	bonus += stats_note
	_rikos_fight = null
	for r in rikos:
		var ra: String = r.aamu(true)
		if ra != "":
			bonus += "\n" + ra
	if _juhannus():
		_morning_info.append("Tänään on juhannusaatto! Illalla kokko Oulujärven rannalla ja juhannustanssit lavalla (TV kuvaa).")
	var mokki_note := ""
	if _slept_mokki:
		_slept_mokki = false
		tilat.add("stressi", -0.1)
	_paivi_call_t = -1.0  # soittamatta jäänyt puhelu ei soi enää huomenna
	_apply_day_base()
	state = "ulkona"
	clock_min = DAY_START
	_night_coffee = 0
	_humala_peak = 0.0
	_humala_base = tilat.value("humala")
	_night_warned = 0
	_hud.visible = true
	_save_game()
	_ensure_mopo_trip()  # aamun siirtymässä: mopon selkään noustessa matka alkaa heti
	if where == "gasthaus":
		hommat.stop()  # eilisen hommat pois; mökin yöt (nights) säilyvät
		_hommat_prepare()
		# Päivän tilarivit (stats_note) ovat Santun suulla, joten Gasthausin lapussa niitä ei ole.
		_note.show_note([MORNING_HEAD.gasthaus.pick_random()], "– Gasthaus Vaala", 8.0)  # mopo ja matka: _gasthaus_morning
		_flush_morning_info(intro)
		return
	var rows: Array = _hommat_morning()
	_note.show_note([MORNING_HEAD.mokki.pick_random()]
		+ rows + Array(("%s%s" % [stats_note, mokki_note]).strip_edges().split("\n")), "– Santtu",
		10.0 if rows.is_empty() else 18.0)
	_flush_morning_info(intro)


## Aamun lapun otsikko allekirjoittajan sanoin: mökillä Santtu, Gasthausissa emäntä.
const MORNING_HEAD := {
	"mokki": ["Huomenta! Kahvit on keitetty.", "Huomenta mökille!", "Aamu! Sauna lämpiää illalla."],
	"gasthaus": ["Hyvää huomenta! Aamukahvi kuuluu hintaan.", "Huomenta Vaalasta! Kiitos yöpymisestä."],
}

## Aamun pelitiedot (jemmat, varoitukset, teinit, pyörän paikka), joita lapun kirjoittaja ei tietäisi tai kirjoittaisi:
## näytetään ruudun viesteinä lapun rinnalla (_flush_morning_info).
var _morning_info: Array[String] = []


## Aamun pelitiedot ruudun viesteiksi. intro = päivän vaihdon oma viesti (kotiinpaluu, häviö, Raahe, mökki).
func _flush_morning_info(intro := "") -> void:
	var lines: Array[String] = []
	for l in intro.strip_edges().split("\n"):
		if l != "":
			lines.append(l)
	lines.append_array(_morning_info)
	_morning_info.clear()
	for l in lines:
		_queue_message(l, 3.0)


## Tallennettu pyörä paikalleen ja pelaaja jalan kotiin. Palauttaa aamumuistutuksen.
## Tallennus tehtiin mökillä tai Vaalassa (myös Siitarissa, Tervaportin kaupassa ja Vaalan asemalla).
func _away_at_mokki() -> bool:
	if mokki == null or player == null:
		return false
	return _at_mokki() or _in_vaala or state == "in_siitari" or (state == "in_shop" and _shop_vaala) \
		or (state == "in_asema" and _asema_town == "vaala")


var _resume_mokki := false
const ALKU_TEKSTI := "Päivi ajoi sinut Paapelin mökille ja jätti kyytiin vain kassin: \"Asu siellä, kunnes opit.\" Rengasäänet häipyvät soratielle. Mökin kuisti odottaa."
var _alku_mokki := false  # uusi peli: alkuteksti, jossa Päivi ajaa pelaajan Paapelin mökille
var _resume_hommat := {}


## Peli jatkuu mökin pihasta (pihatien pää, kuten kyydillä tultaessa): mökki rakennetaan, Saloisten vaarat odottavat
## ja saman päivän Santun hommat palautetaan. Vaalassa tallennettu peli jatkuu myös täältä (mopo on pihassa).
func _resume_at_mokki() -> void:
	mokki.ensure_built()
	_ensure_mopo_trip()
	_place_on_foot(mokki.gpos(Mokki.RIDE_LOCAL + Vector3(0, 0.3, 2.2)))
	walker_out.rotation.y = 0.0
	walker_out.activate_camera()
	tilat.ensure("humala")
	var hm := _resume_hommat
	_resume_hommat = {}
	hommat.stop()
	if not hm.is_empty():
		hommat.active = hm.active
		hommat.tasks = hm.tasks
		hommat.done = hm.done
		hommat.hermo = hm.hermo
		hommat.progress = hm.progress
		hommat.beer_used = hm.beer_used
		hommat.snitched = hm.snitched
		hommat.carry = hm.carry
	_hommat_prepare()




func _apply_saved_bike() -> String:
	# Peli alkaa ja jatkuu aina Paapelin mökiltä (Päivi ajoi pelaajan mökille asumaan).
	var resume := _resume_saved.size() == 3 and not no_resume
	no_resume = false
	_resume_hommat = {}
	if not (resume and _resume_mokki):
		_resume_mokki = false
		hommat.nights = 0  # "Aloita päivä alusta" tai ei paikkaa: mökin yöputki katkeaa
		var testi := false
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--shot=") or arg.begins_with("--scene="):
				testi = true  # testikohtaukset alkavat kuten ennenkin
		if not testi:
			_alku_mokki = true
	_resume_at_mokki()
	return ""


## Muistutus aamulla, jos pyörä jäi kauas.
func _bike_note(spawn: Vector3) -> String:
	if bike.global_position.distance_to(spawn) < 30.0:
		return ""
	_morning_info.append("Pyörä jäi eilen muualle – katso kartasta (M), minne.")
	return "\nPyörä ei oo pihassa. Mihin sää sen taas jätit?"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and bike != null:
		_save_game()  # pyörän paikka talteen, vaikka ikkuna suljettaisiin kesken päivän


func _at_mokki_pos(p: Vector3) -> bool:
	if mokki == null:
		return Vector2(p.x - MOKKI_POS.x, p.z - MOKKI_POS.z).length() < MOKKI_AREA_R
	var l: Vector3 = mokki.to_local(p)
	return Mokki.in_area(l.x, l.z, -60.0)  # kävelyalue (myös Salmiset ja Keskimmäinen) ja vähän reunan yli


## Ollaanko mökillä (pihalla, sisällä tai mökin minipeleissä)?
func _at_mokki() -> bool:
	return state == "in_mokki" or (player != null and _at_mokki_pos(player.global_position))


## Välimatka tekstinä: saman alueen sisällä metreinä, kodin ja mökin välillä oikea linnuntie.
func _dist_text(a: Vector3, b: Vector3) -> String:
	if _at_mokki_pos(a) != _at_mokki_pos(b):
		return "n. %d km" % roundi(HOME_MOKKI_KM)
	var d := Vector2(a.x - b.x, a.z - b.z).length()
	return "%d m" % int(d) if d < 2000.0 else "%.1f km" % (d / 1000.0)


# --- Syöte & ympäristö -------------------------------------------------------

## Toiminnot ja näppäimet tulevat asetuksista (Settings.KEY_ROWS, vaihdettavissa valikossa). Ohjerivin
## oletusnäppäimet ([E]) vaihdetaan valittuihin juuri ennen piirtoa.
func _setup_input() -> void:
	Settings.apply_keys()
	RenderingServer.frame_pre_draw.connect(_fix_hint_keys)


var _hint_shown := ""


## Näppäinohjerivin teksti: syö, reppu ja kartta; ulkona jalan juoksu, pyörällä spurtti, jarru ja kello.
## Näppäimet asetuksista.
func _help_text() -> String:
	if cutscene.busy or not state in ["ulkona", "in_shop", "in_home", "in_garage", "in_mokki", "in_raahe",
			"in_siitari", "in_asema", "in_kirppis", "in_varasto", "in_retki"]:
		return ""  # minipeleillä ja välianimaatioilla omat ohjeensa
	var k := func(action: String, what: String) -> String:
		return "[%s] %s" % [Settings.action_key(action), what]
	var parts: Array[String] = []
	var outside: bool = state == "ulkona"
	if player == bike and outside:
		parts.append(k.call("brake", "jarru"))
	elif player == walker_out and outside:
		parts.append(k.call("sprint", "juoksu"))
	parts.append(k.call("eat", "syö"))
	parts.append(k.call("inventory", "reppu"))
	parts.append(k.call("map", "kartta"))
	parts.append(k.call("journal", "päiväkirja"))
	if headphones.found:
		parts.append(k.call("headphones", "kuulokkeet"))
	if phone.found:
		parts.append(k.call("phone", "puhelin"))
	return "   ".join(parts)


func _fix_hint_keys() -> void:
	if _hint != null:
		_hint.visible = _talk_box == null or not _talk_box.is_open()  # keskusteluikkuna peittää vihjerivin paikan
	if _hint != null and _hint.text != _hint_shown:
		_hint_shown = Settings.key_hint(_hint.text)
		_hint.text = _hint_shown
	if _hint_bar != null:
		_hint_bar.set_text(_hint.text if _hint.visible and _hint.is_visible_in_tree() else "")
	if _help_bar != null:
		_help_bar.set_text(_help_text())


func _setup_environment() -> void:
	var sky := Sky.new()
	_sky_mat = B.shader_mat("res://shaders/sky.gdshader")
	sky.sky_material = _sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	# Syvyysvarjostus kulmiin ja epäsuora valo.
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssil_enabled = true
	env.ssil_intensity = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	# Kaukaisuuden usva taivaan sävyssä, aurinko kajastaa.
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.74, 0.8, 0.88)
	env.fog_sun_scatter = 0.25
	env.fog_depth_begin = 90.0
	env.fog_depth_end = 700.0
	env.fog_depth_curve = 1.4
	env.fog_sky_affect = 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)

	# Kesäiltapäivän matala, lämmin aurinko pitkine varjoineen.
	var sun := DirectionalLight3D.new()
	_sun = sun
	sun.rotation_degrees = Vector3(-34, 145, 0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.shadow_blur = 1.0
	# Varjoatlas 4096 (project.godot): 8192 maksoi mökillä 4 ms ruudussa (13,3 -> 9,4 ms), eikä ero näy suurennettunakaan.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 180.0
	sun.directional_shadow_blend_splits = true
	add_child(sun)


# --- Hahmot ------------------------------------------------------------------

func _spawn_player() -> void:
	player = PlayerBike.new()
	player.position = Vector3(0, 0.3, 0)
	add_child(player)
	bike = player
	walker_out = OnFoot.new()
	add_child(walker_out)
	bike.legs = walker_out
	walker_out.visible = false
	walker_out.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)


## Vaihtaa ohjattavan hahmon (pyörä / jalan) ja päivittää kaikki, jotka seuraavat pelaajaa.
func _set_avatar(a: CharacterBody3D) -> void:
	player = a
	for h in [mummot, _kolmio_joni, _kolmio_esa]:
		if is_instance_valid(h):
			h.target = a
	_minimap.player = a
	_compass.player = a
	_paper.player = a
	a.activate_camera()


## Pelaaja jalan kohtaan pos; pyörä jää paikalleen ilman kuskia.
func _place_on_foot(pos: Vector3) -> void:
	bike.speed = 0.0
	bike.controls_enabled = false
	bike.set_rider_visible(false)
	walker_out.global_position = pos
	walker_out.velocity = Vector3.ZERO
	walker_out.visible = true
	walker_out.process_mode = Node.PROCESS_MODE_INHERIT
	# Myös viiveellä: käynnistyksessä _spawn_player poistaa jalan kulkijan käytöstä set_deferredillä,
	# joka muuten ajettaisiin tämän jälkeen ja jäädyttäisi hahmon ja kameran.
	walker_out.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT)
	walker_out.controls_enabled = true
	walker_out.set_carrying(beers > 0)
	_set_avatar(walker_out)


## F: nouse pyörän selästä tai takaisin pyörälle (pyörän vieressä).
func _toggle_mount() -> void:
	if player == bike and bike.car:
		return
	if player == bike:
		if absf(bike.speed) > 3.0:
			_show_message("Hidasta ensin!", 1.2)
			return
		_place_on_foot(bike.global_position + bike.global_transform.basis.x * 1.1)
		walker_out.rotation.y = bike.rotation.y
		_save_game()  # pyörän paikka talteen
	else:
		if not _thief.is_empty():
			return  # varas ajaa vielä: ensin kiinni
		walker_out.visible = false
		walker_out.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
		bike.set_rider_visible(true)
		bike.controls_enabled = true
		bike.set_carrying(beers > 0)
		_set_avatar(bike)


func _spawn_interior() -> void:
	interior = ShopInterior.new()
	interior.position = INTERIOR_POS
	add_child(interior)
	interior.paid.connect(_on_paid)
	interior.busted.connect(_on_busted)
	interior.exited.connect(_on_shop_exited)


# --- HUD ---------------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	_hud = layer
	add_child(layer)
	_clock_hud = ClockHud.new()  # vasen yläkulma; Päivin lappu saa mennä päälle
	_clock_hud.position = Vector2(20, 14)
	layer.add_child(_clock_hud)
	_stats = _label(layer, 22)  # matkan tiedot (viinakätköt, Santun hommat) kellon alla; pitkä rivi ei ylety kompassiin
	_stats.position = Vector2(20, 14 + ClockHud.SIZE.y + 6)
	# Näppäinohjerivi vasemmassa alakulmassa: vain ohjeet, joita ei voi arvata (vakiot WASD, Shift, Esc ja vihjepalkin
	# E ja F jätetty pois). Pyörällä myös jarru ja kello. Näppäimet asetusten mukaan (_help_text).
	_help_bar = HintBar.new()
	_help_bar.compact = true
	layer.add_child(_help_bar)
	_status = _centered_label(layer, 30, 0.0, 66, 142)  # kompassin alle
	_status.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	_hint = _centered_label(layer, 30, 1.0, -130, -80)
	_hint.self_modulate.a = 0.0  # teksti piirretään vihjepalkkiin (hint_bar.gd)
	_hint_bar = HintBar.new()
	layer.add_child(_hint_bar)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # lapun vieressä tilaa on vähemmän (_avoid_note)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg = _centered_label(layer, 44, 0.3, -80, 120)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # pitkät viestit (tarinat) rivittyvät
	_msg.offset_left = 60
	_msg.offset_right = -60
	_note = Note.new()
	layer.add_child(_note)

	_sus_box = VBoxContainer.new()
	_sus_box.anchor_left = 1.0
	_sus_box.anchor_right = 1.0
	_sus_box.offset_left = -340
	_sus_box.offset_right = -20
	_sus_box.offset_top = 16
	layer.add_child(_sus_box)
	var sl := Label.new()
	sl.text = "Naapurin epäily"
	sl.add_theme_font_size_override("font_size", 20)
	sl.add_theme_color_override("font_outline_color", Color.BLACK)
	sl.add_theme_constant_override("outline_size", 6)
	_sus_box.add_child(sl)
	_sus_bar = ProgressBar.new()
	_sus_bar.max_value = 100.0
	_sus_bar.show_percentage = false
	_sus_bar.custom_minimum_size = Vector2(320, 22)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.9, 0.2, 0.1)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	_sus_bar.add_theme_stylebox_override("fill", fill)
	_sus_bar.add_theme_stylebox_override("background", bg)
	_sus_box.add_child(_sus_bar)
	_sus_box.visible = false
	_fps_label = _label(layer, 16)
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.offset_left = -120
	_fps_label.offset_top = 8

	_stamina_box = VBoxContainer.new()
	_stamina_box.anchor_left = 1.0
	_stamina_box.anchor_right = 1.0
	_stamina_box.anchor_top = 1.0
	_stamina_box.anchor_bottom = 1.0
	_stamina_box.offset_left = -226
	_stamina_box.offset_right = -16
	_stamina_box.offset_top = -16 - 210 - 44
	_stamina_box.offset_bottom = -16 - 214
	layer.add_child(_stamina_box)
	var st_l := Label.new()
	st_l.text = "Kunto"
	st_l.add_theme_font_size_override("font_size", 16)
	st_l.add_theme_color_override("font_outline_color", Color.BLACK)
	st_l.add_theme_constant_override("outline_size", 6)
	_stamina_box.add_child(st_l)
	_stamina_bar = ProgressBar.new()
	_stamina_bar.max_value = 100.0
	_stamina_bar.show_percentage = false
	_stamina_bar.custom_minimum_size = Vector2(210, 12)
	var sfill := StyleBoxFlat.new()
	sfill.bg_color = Color(0.3, 0.8, 0.4)
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0, 0, 0, 0.5)
	_stamina_bar.add_theme_stylebox_override("fill", sfill)
	_stamina_bar.add_theme_stylebox_override("background", sbg)
	_stamina_box.add_child(_stamina_bar)
	_stamina_box.visible = false
	_akku_label = st_l.duplicate()
	_akku_label.text = "Akku"
	_stamina_box.add_child(_akku_label)
	_akku_bar = _stamina_bar.duplicate()
	var afill := StyleBoxFlat.new()
	afill.bg_color = Color(0.0, 0.7, 0.75)
	_akku_bar.add_theme_stylebox_override("fill", afill)
	_stamina_box.add_child(_akku_bar)

	_minimap = Minimap.new()
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.anchor_top = 1.0
	_minimap.anchor_bottom = 1.0
	_minimap.offset_left = -16 - 210
	_minimap.offset_top = -16 - 210
	_minimap.player = player
	_minimap.wife = wife
	_minimap.bike = bike
	_minimap.mokki = mokki
	_minimap.game = self
	layer.add_child(_minimap)

	_talk_box = DialogueBox.new()
	add_child(_talk_box)
	_talk_prompt = TalkPrompt.new()
	layer.add_child(_talk_prompt)
	_talk_box.chosen.connect(_talk_choose)
	_talk_box.closed.connect(_talk_end)
	_item_menu = ItemMenu.new()
	layer.add_child(_item_menu)
	_item_menu.chosen.connect(func(id: String) -> void:
		if _menu_mode == "eat":
			_on_eat(id)
		elif _menu_mode == "wc":
			_start_wc(id)
		elif _menu_mode == "viini":
			_on_vat_menu(id)
		elif _menu_mode == "asema":
			_on_asema_give(id)
		elif _menu_mode == "asu":
			_on_wardrobe(id)
		elif _menu_mode == "saappaat":
			_on_boots_menu(id)
		elif _menu_mode == "raahe":
			_on_raahe_choice(id)
		elif _menu_mode == "jukeboksi":
			_on_jukebox(id))
	_item_menu.cancelled.connect(func() -> void:
		if _menu_mode == "wc":
			_menu_mode = "give"
			_wc_release()
		else:
			_mopo_menu(false)
			if _menu_mode in ["eat", "viini", "asema", "asu", "raahe", "jukeboksi"]:
				_menu_mode = "give"
				_interior_busy(false)
				_active_walker().controls_enabled = true
			else:
				player.controls_enabled = true)

	_hp_label = _label(layer, 18)
	_hp_label.anchor_top = 1.0
	_hp_label.anchor_bottom = 1.0
	_hp_label.offset_left = 20
	_hp_label.offset_top = -78
	_hp_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_mopo_label = _label(layer, 22)
	_mopo_label.position = Vector2(20, 14 + ClockHud.SIZE.y + 6)  # kellon alla, ei sen päällä
	_mopo_label.visible = false

	_stat_bars = StatBars.new()
	_stat_bars.anchor_left = 1.0
	_stat_bars.anchor_right = 1.0
	_stat_bars.offset_left = -300
	_stat_bars.offset_right = -20
	_stat_bars.offset_top = 36
	layer.add_child(_stat_bars)

	_compass = Compass.new()
	_compass.player = player
	_compass.paper = _paper
	layer.add_child(_compass)


## Päivin lappu on ruudun vasemmalla: sen näkyessä keskitetyt HUD-tekstit (viestit, vihje, tila) siirtyvät lapun
## oikealle puolelle, etteivät ne jää lapun alle. Pitkät viestit rivittyvät jäljelle jäävään tilaan.
func _avoid_note() -> void:
	var left := 0.0
	if _note != null and _note.is_showing():
		left = _note._paper.get_global_rect().end.x + 40.0  # lappu on vinossa: vähän väljyyttä
	_msg.offset_left = maxf(60.0, left)
	_hint.offset_left = left
	if _hint_bar != null:
		_hint_bar.left = left
		_hint_bar.right = 16.0 + 210.0 + 24.0 if _minimap != null and _minimap.visible else 0.0
	_status.offset_left = left


func _update_hud() -> void:
	_avoid_note()
	# Rahat, kauppalista, tavarat, jemmat ja mittarit ovat repussa (R): päänäkymässä vain matkan tiedot.
	# Mökillä pääpelin tehtävät eivät näy.
	var at_mokki := _at_mokki()
	var lines: Array[String] = []
	if at_mokki and _compass.visible and _compass.has_cache:
		var pp := Vector2(player.global_position.x, player.global_position.z)
		var deg := Compass.bearing_deg(pp, _compass.cache)
		lines.append("Viinakätkö %d / %d: %d m  %s %d°" % [viina_found.size() + 1, Mokki.VIINA.size(),
			roundi(pp.distance_to(_compass.cache)), Compass.dir_name(deg), roundi(deg)])
	if at_mokki and hommat.active and state in ["ulkona", "in_mokki"]:
		lines.append("Santun hommat %d / %d · hermot %s" % [hommat.done.size(), hommat.tasks.size(), hommat.bar()])
		if _carry != "":
			lines.append("Kädessä: %s%s" % [{"sanko": "huussin sanko", "halot": "syli halkoja", "kahvi": "Santun kahvit"}[_carry],
				"  ⚠ läikkyy!" if _carry_slosh > 0.5 else ""])
	var away := at_mokki or _in_vaala
	_stamina_box.visible = state == "ulkona"  # juoksu ja pyörän spurtti kuluttavat samaa kuntoa
	if _stamina_box.visible:
		_akku_label.visible = false
		_akku_bar.visible = false
		_stamina_box.offset_top = -16 - 210 - 44
		_stamina_bar.value = walker_out.stamina
		(_stamina_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.9, 0.3, 0.2) if walker_out.exhausted else Color(0.3, 0.8, 0.4)
	_stats.text = "\n".join(lines)
	_stats.position.y = 14 + ClockHud.SIZE.y + 6 + (62 if _mopo_label.visible else 0)  # mopon tilarivit (2 riviä) kellon ja matkatietojen välissä
	_clock_hud.minutes = clock_min
	_clock_hud.day = day
	_clock_hud.weekday = _weekday()
	_clock_hud.juhannus = _juhannus()
	if _fps_label.visible:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	_minimap.visible = not (state in ["in_shop", "in_mokki", "in_home", "in_garage", "in_siitari", "in_raahe", "in_asema", "in_kirppis", "in_varasto", "in_retki", "lava", "mopokisa", "rakaleima", "cutscene"])
	_minimap.vaala_on = _in_vaala and mopo_trip != null
	preload("res://scripts/bubble.gd").far_limit = 30.0 if _minimap.vaala_on else 0.0
	if _minimap.vaala_on:
		_minimap.vaala = mopo_trip.vaala
		_minimap.vaala_mopo = mopo_trip.mopo
	_minimap.mokki_forage = mokki_forage if mokki_forage_revealed else []
	_minimap.show_target = false  # ei tehtäväkohdetta: kauppa ja koti näkyvät kartalla merkkeinä
	_compass.visible = state == "ulkona"
	_compass.show_target = not away

	var status: Array[String] = []
	if state == "ulkona":
		if bitten:
			status.append("PURTU – HAAVA PITÄÄ HOITAA")
		if is_instance_valid(mummot) and mummot.is_angry():
			status.append("MUMMOT HEITTELEE KETTUKARKKEJA!")
	_status.text = "\n".join(status)

	var nb: CharacterBody3D = interior.neighbor
	_sus_box.visible = state == "in_shop" and nb != null
	_stat_bars.visible = state in ["ulkona", "in_shop", "in_mokki", "in_home", "in_garage", "in_siitari", "in_raahe", "in_asema", "in_kirppis", "in_varasto", "in_retki"]
	_stat_bars.offset_top = 90 if _sus_box.visible else 36
	if _sus_box.visible:
		_sus_bar.value = nb.suspicion


## Repun sisältö (inventory.gd): tavarat kuvakkeineen, eväät (food = true) alariville.
func inventory_items() -> Array:
	var out: Array = []
	var add := func(icon: String, name: String, count: int, desc := "", extra := {}) -> void:
		if count <= 0:
			return
		var it := {"icon": icon, "name": name, "count": count, "desc": desc}
		it.merge(extra)
		out.append(it)
	add.call("kalja", "Kalja", beers, "Jalan jaksaa kantaa %d, pyörän kyytiin mahtuu %d." % [CARRY_FOOT, CARRY_BIKE],
		{"use": "kalja", "use_label": "juo yksi"})
	if "matkaopas" in tilat.firsts:
		add.call("matkaopas", "Matkaopas", 1, "Retkikohteet, hinnat ja kestot. %s avaa." % Settings.action_key("guide"))
	if headphones.found:
		add.call("kuulokkeet", "Valcon kuulokkeet", 1, "%s päähän ja pois, %s seuraava biisi. Kaikki hiljenee, Päivikin." % [
			Settings.action_key("headphones"), Settings.action_key("next_song")])
	if phone.found:
		add.call("puhelin", "Päivin vanha kännykkä", 1, "Vanhoja iskelmiä. %s soimaan ja taskuun, %s seuraava, %s äänenvoimakkuus." % [
			Settings.action_key("phone"), Settings.action_key("next_song"), Settings.action_key("phone_volume")])
	if has_sausage:
		add.call("makkara_valmis" if sausage_done else "makkara", "Grillimakkara" + (" (paistettu)" if sausage_done else ""), 1,
			"Paistetaan laavulla tai mökin savustimessa.")
	if has_matches:
		add.call("tulitikut", "Tulitikut", 1, "Nuotion sytytykseen.")
	if has_chocolate:
		add.call("suklaa", "Suklaalevy", 1, "Päivin lepytykseen.", {"use": "suklaa", "use_label": "syö"})
	add.call("pontikka", "Pontikka", pontikka, "Korpi-Kallen tavaraa · T ottaa huikan (rohkeutta lavalle)",
		{"food": true, "use": "pontikka", "use_label": "ota huikka"})
	if has_yeast:
		add.call("hiiva", "Hiiva", 1, "Kotiviiniin: kolme viikkoa käymistä.")
	if has_turbo:
		add.call("turbohiiva", "Turbohiiva", 1, "Kotiviiniin: viikossa valmista.")
	if has_korpihiiva:
		add.call("turbohiiva", "Korpihiiva", 1, "Korpi-Kallen oma kanta: viini viidessä päivässä.")
	if has_sugar:
		add.call("sokeri", "Sokeri", 1, "Kotiviiniin (autotallin saavi).")
	if has_mower_part:
		add.call("varaosa", "Leikkurin varaosa", 1, "Kalja vielä, niin leikkuri korjataan.")
	if wanharaahe.ovikuva:
		add.call("ovikuva", "Valokuva vanhoista ovista", 1, "Raahen Wanhasta kaupungista. Vie kotiin Päiville.")
	if ronttoset > 0:
		add.call("ronttonen", "Rönttönen", ronttoset, "Itse leivottu, puolukkaa ja muusia. Vie kotiin Päiville kahvipöytään.")
	if has_flowers:
		add.call("kukat", "Kukkakimppu Päiville", 1, "Vie kotiin sisälle illaksi. Lytistyy, jos jäät kiinni.")
	if has_onki:
		add.call("onki", "Bambuonki", 1, "Kolmeen osaan liitetty bambu ja koho. Oravajärvellä ja tekojärvellä rannalta.")
	if madot > 0:
		add.call("madot", "Onkimatoja", madot, "Yksi mato per heitto. Lisää kauppa-autosta.")
	if has_virveli:
		add.call("virveli", "Virveli", 1, "Lusikkauistin ja kela. Pitkä heitto, kelaa tasaisesti.")
	if has_ball:
		add.call("jalkapallo", "Jalkapallo", 1, "Poikien hukattu pallo.")
	for k in ["kantarelli", "herkkutatti"]:
		add.call(k, k.capitalize(), bucket.get(k, 0), "litraa ämpärissä · Pekka ostaa sienet")
	var catch := {}
	for c in saalis:
		catch[c.nom] = catch.get(c.nom, 0) + 1
	const BIRDS := {"riekko": Color(0.92, 0.9, 0.85), "metso": Color(0.18, 0.18, 0.2), "kyyhky": Color(0.55, 0.58, 0.65)}
	for nom in catch:
		var icon := "kala"
		var tint := Color.WHITE
		if nom == "jänis":
			icon = "janis"
		elif BIRDS.has(nom):
			icon = "lintu"
			tint = BIRDS[nom]
		add.call(icon, str(nom).capitalize(), catch[nom], "Raaka saalis · savustin mökin kesäkeittiössä", {"tint": tint})
	add.call("polkky", "Pölkky", kota_polkyt, "Kodan halkotelineelle.")
	add.call("halko", "Halko", kota_halot, "Kodan pesään.")
	var bought: Dictionary = paivi_bag.duplicate()
	if state == "in_shop":
		bought.merge(interior.bag)
	for prod in bought:
		var col: String = bought[prod]
		add.call("tuote", "%s %s" % [col.capitalize(), prod], 1, "Päivin ostos", {"tint": ShopInterior.COLORS.get(col, Color.GRAY)})
	for k in food:
		var icon: String = {"karrella": "karrella", "suklaa": "suklaa", "mustikkapiirakka": "piirakka", "piirakka_kaikilla": "piirakka"}.get(k, k)
		add.call(icon, FOODS[k].name, food[k], "T syö", {"food": true, "use": k, "use_label": "syö"})
	add.call("viina", "Kätköviina", viina_pullot, "Pulloja mökin metsän kätköistä · T ottaa huikan",
		{"food": true, "use": "viina", "use_label": "ota huikka"})
	for k in ["puolukka", "mustikka"]:
		add.call(k, k.capitalize(), bucket.get(k, 0), "litraa ämpärissä · T syö litran",
			{"food": true, "use": k, "use_label": "syö litra"})
	for k in _laake_keys():
		add.call("laake_" + _laake_base(k), _laake_label(k), laake.get(k, 0), _laake_desc(k), {"food": true, "use": k, "use_label": "ota"})
	if klaffipoyta:
		add.call("klaffipoyta", "Klaffipöytä", 1, "Taitettava pöytä · jatka lääkkeitä (reseptikirja pöydällä)", {"food": true, "use": "klaffipoyta", "use_label": "pystytä"})
	if Looks.boots != "":
		add.call("kumisaappaat", "Kumisaappaat (jalassa)", 1, "Vihreät kumisaappaat jalassa · repussa omat kengät",
			{"use": "saappaat", "use_label": "riisu reppuun"})
	elif Saappaat.bag != "":
		add.call("kumisaappaat", "Kumisaappaat", 1, "Vihreät kumisaappaat · metsään ja rapakoihin",
			{"use": "saappaat", "use_label": "jalkaan"})
	return out


func _laake_desc(key: String) -> String:
	var pot := _laake_pot(key)
	var jatke := " · jatkettavissa klaffipöydällä" if LAAKE_JATKE.has(_laake_base(key)) and _laake_tier(key) < LAAKE_JATKO_MAX else ""
	match _laake_base(key):
		"opiaatti":
			return "Vahva opioidi · T ottaa · humala %d %%, ei mopolla%s" % [roundi(pot * 100.0), jatke]
		"perv":
			return "T ottaa · vauhti +%d %% %d min (mopo, juoksu, pyörä, kävely)%s" % [roundi((PERV_MULT - 1.0) * 100.0 * pot), int(PERV_MIN), jatke]
	return "Apteekista · T ottaa · kipu helpottaa"


## Repusta klikattu tarvike (inventory.gd): syödään tai juodaan kuten T-valikosta. Ohjattavan hahmon tila
## (esim. sisätiloissa ulkona odottava kävelijä) palautetaan ennalleen, koska _on_eat vapauttaa ohjauksen.
func use_item(id: String) -> void:
	var w := _active_walker()
	var was: bool = w.controls_enabled
	_on_eat(id)
	w.controls_enabled = was


func inventory_info() -> Dictionary:
	var info := {"money": _eur(money), "lines": [], "list": [], "stashes": []}
	if _at_mokki():
		var mn := _mokki_drone_names()
		info.lines = ["Päivä %d · mökillä · klo %s" % [day, _clock_text()], "Kaisuantie 62, Neittävä, Vaala",
			"Koti Saloisissa n. %d km länteen" % roundi(HOME_MOKKI_KM),
			"Droonin ilmakuvat %d / %d" % [_drone_photo_count(mn), mn.size()],
			"Viinakätköt %d / %d" % [viina_found.size(), Mokki.VIINA.size()]]
		if not hommat.reviews.is_empty():
			info.lines.append("Santun arvostelut: %s (%d)" % [Hommat.stars(roundi(hommat.review_avg())), hommat.reviews.size()])
		if hommat.active:
			info.lines.append("Santun hermot: %s %s" % [hommat.bar(), hommat.mood()])
			info.list_title = "Santun hommat"
			for t in hommat.tasks:
				info.list.append(Hommat.TASKS[t].nimi + ("  ✔" if t in hommat.done else ""))
		info.tasks = []
		return info
	info.lines = ["Päivä %d (%s) · Järvikuja 1, Saloinen" % [day, WEEKDAYS[_weekday()]], "Mielihyvä %d · Maine %d" % [roundi(mielihyva), roundi(maine)],
		"Kello %s · nukahdat n. klo %s" % [_clock_text(), _pass_out_text()], "Droonin ilmakuvat %d / %d" % [_drone_photo_count(_mokki_drone_names()), _mokki_drone_names().size()]]
	if not _list_done:
		# Keskittyminen: palkintona ensimmäisen tuotteen väri näkyy, haittana viimeinen tuote unohtuu listasta.
		var focus: int = tilat.effect("keskittyminen")
		for i in shopping_list.size():
			var it: Array = shopping_list[i]
			var row: String = it[0]
			if focus > 0 and i == 0:
				row = "%s (%s)" % [it[0], it[1]]
			elif focus < 0 and i == shopping_list.size() - 1:
				row = "???"
			var mark := ""
			if paivi_placed.has(it[0]):
				mark = "  ✔ paikoillaan"
			elif paivi_bag.has(it[0]) or interior.bag.has(it[0]):
				mark = "  (kassissa)"
			info.list.append(row + mark)
	for id in STASHES:
		if id in stash_used or stash.get(id, 0) > 0:
			info.stashes.append("%s: %d / %d" % [STASHES[id].name.left(1).to_upper() + STASHES[id].name.substr(1), stash.get(id, 0), STASHES[id].cap])
	return info


func _label(layer: CanvasLayer, size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	layer.add_child(l)
	return l


func _centered_label(layer: CanvasLayer, size: int, anchor_y: float, top: float, bottom: float) -> Label:
	var l := _label(layer, size)
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_top = top
	l.offset_bottom = bottom
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


## Viesti jonoon: näytetään, kun edellinen on ehtinyt näkyä loppuun.
## max_age = peliminuutit, joiden jälkeen jonossa odottanut viesti on vanha eikä näy (esim. kellonaikaviesti junamatkan
## yli); -1 = näytetään aina.
func _queue_message(text: String, seconds: float, max_age := -1.0) -> void:
	if _msg_time <= 0.0 and _hud.visible:
		_show_message(text, seconds)
		_queued_shown_frame = Engine.get_process_frames()
	else:
		_msg_queue.append([text, seconds, _awake_min(), max_age])


## Jonosta juuri (samassa ruudussa) näytetty viesti ei katoa saman ruudun suoralla viestillä: se palaa jonon kärkeen
## (esim. "UUSI!"-saavutus ja heti perään tulosviesti).
var _queued_shown_frame := -1


func _show_message(text: String, seconds: float) -> void:
	if Engine.get_process_frames() == _queued_shown_frame and _msg_time > 0.0 and _msg.text != text and _msg.text != "":
		_msg_queue.push_front([_msg.text, _msg_time])
		_queued_shown_frame = -1
	_msg.text = text
	_msg_time = seconds


func _eur(v: float) -> String:
	return ("%.2f" % v).replace(".", ",")


## Kellonaika tekstinä "14.30".
func _clock_text() -> String:
	return "%d.%02d" % [int(clock_min) / 60, int(clock_min) % 60]


func is_open(place: String, at := -1.0) -> bool:
	return _between(clock_min if at < 0.0 else at, OPEN_HOURS[place])


## "K-Market on kiinni, aukeaa klo 7" (ja aukioloaika), tai "" jos auki.
func closed_text(place: String, at := -1.0) -> String:
	if is_open(place, at):
		return ""
	var span: Vector2 = OPEN_HOURS[place]
	var verb := "alkaa" if place == "lava" else "aukeaa"
	return "%s on kiinni: %s klo %d (auki %d–%02d)." % [OPEN_NAMES[place], verb, int(span.x / 60.0), int(span.x / 60.0),
		int(span.y / 60.0)] if place != "lava" else "Lavatanssit alkaa klo %d (tanssit %d–%02d)." % [int(span.x / 60.0),
		int(span.x / 60.0), int(span.y / 60.0)]


## Sisällä sulkemisaikaan: kehotus lähteä, ja baareista ja lavalta ulos CLOSE_GRACE minuutin kuluttua.
func _closing_logic(place: String, say: String, out: Callable) -> void:
	if is_open(place):
		_closing_at = -1.0
		return
	if _closing_at < 0.0:
		_closing_at = clock_min
		_closing_nag = 0.0
		Sfx.play("alert", -10.0, 0.9)
		_show_message(say, 4.0)
		return
	var past := fposmod(clock_min - _closing_at, 1440.0)
	_closing_nag += get_process_delta_time()
	if out.is_valid() and past >= CLOSE_GRACE and not _talk_box.is_open():
		_closing_at = -1.0
		out.call()
	elif _closing_nag > 25.0:
		_closing_nag = 0.0
		_show_message(say, 3.0)


func _between(t: float, span: Vector2) -> bool:
	return t >= span.x and t < span.y if span.x < span.y else (t >= span.x or t < span.y)


## Auringon korkeus (astetta) kellonajasta: huippu klo 13.30 (n. 56°), alimmillaan klo 1.30 (n. −4°): kesäyö.
func _sun_elevation(t: float) -> float:
	return 26.0 + 30.0 * cos((t - 13.5 * 60.0) / 1440.0 * TAU)


## Aurinko, taivas, ympäristövalo, usva ja katuvalot kellon mukaan; Päivi ja naapurit.
func _day_rhythm() -> void:
	var t := clock_min
	if not cutscene.busy:
		var e := _sun_elevation(t)
		var day := clampf(e / 20.0, 0.0, 1.0)  # 0 = hämärä, 1 = täysi päivä
		var low := 1.0 - clampf(absf(e - 4.0) / 14.0, 0.0, 1.0)  # matala aurinko: oranssi
		_sun.rotation_degrees = Vector3(-maxf(e, 2.0), 145.0 + (t - 15.0 * 60.0) / 4.0, 0)
		_sun.light_color = Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.62, 0.35), low * 0.8).lerp(Color(0.55, 0.62, 0.9), 1.0 - clampf(e / 4.0 + 0.5, 0.0, 1.0))
		_sun.light_energy = lerpf(0.18, 1.35, smoothstep(-4.0, 16.0, e))
		var top := Color(0.08, 0.12, 0.3).lerp(Color(0.22, 0.42, 0.78), day)
		var hor := Color(0.32, 0.36, 0.52).lerp(Color(0.8, 0.85, 0.9), day).lerp(Color(0.98, 0.62, 0.42), low * 0.6)
		_sky_mat.set_shader_parameter("top_color", top)
		_sky_mat.set_shader_parameter("horizon_color", hor)
		_sky_mat.set_shader_parameter("cloud_light", Color(0.38, 0.4, 0.55).lerp(Color.WHITE, day).lerp(Color(1.0, 0.75, 0.6), low * 0.5))
		_env.ambient_light_energy = lerpf(0.45, 1.0, day)
		_env.fog_light_color = Color(0.74, 0.8, 0.88).lerp(hor, 0.6)
		_env.tonemap_exposure = lerpf(1.2, 1.05, day)
	# Naapurit yöllä sisällä (piilossa ovella), aamulla taas pihalla.
	var inside := _between(t, NEIGHBORS_INSIDE)
	for n in [arto, pekka, sinikka]:
		var away: bool = inside
		if n != null and n.visible == away:
			n.visible = not away
			n.process_mode = Node.PROCESS_MODE_DISABLED if away else Node.PROCESS_MODE_INHERIT
			if away:
				n.global_position = n.yard[0]


var _wife_rumor := {}  # kohde -> pelimin. (päivä * 1440 + kello), jolloin pelaaja oli viimeksi lähellä
## Valveilla oloa päivän alusta (min): yli puolenyön kello jatkaa yli 1440:n.
func _awake_min() -> float:
	var a := clock_min - DAY_START
	return a + 1440.0 if a < 0.0 else a


## Nukahtamisraja valveilla oloaikana: klo 2 + kahvin ja alkoholin siirto (enintään klo 4).
func _pass_out_limit() -> float:
	var extra := minf(NIGHT_EXTRA_MAX, _night_coffee * NIGHT_COFFEE + _humala_peak * NIGHT_DRUNK)
	return (PASS_OUT_AT + 1440.0 - DAY_START) + extra


## Kyydin valintaan varoitus, jos perillä ollaan lähellä nukahtamisrajaa (hop = matkan kesto minuutteina).
func _late_note(hop: float) -> String:
	var at := _awake_min() + hop
	if at < _pass_out_limit() - 30.0:
		return ""
	var arr := fmod(clock_min + hop, 1440.0)
	return " · perillä klo %d.%02d, %s" % [int(arr) / 60, int(arr) % 60,
		"nukahdat heti" if at >= _pass_out_limit() else "sammut pian"]


func _pass_out_text() -> String:
	var lim := fmod(_pass_out_limit() + DAY_START, 1440.0)
	return "%d.%02d" % [int(lim) / 60, int(lim) % 60]


## Kahvikuppi siirtää nukahtamista (kodin ja mökin kahvit, baarien kahvit).
func _coffee() -> void:
	_night_coffee += 1


const NIGHT_STATES := ["ulkona", "in_shop", "in_home", "in_garage", "in_mokki", "in_siitari", "in_raahe", "in_asema", "in_kirppis", "in_varasto", "in_retki"]


func _night_tick(delta: float) -> void:
	_humala_base = minf(_humala_base, tilat.value("humala"))
	_humala_peak = maxf(_humala_peak, tilat.value("humala") - _humala_base)
	if not state in NIGHT_STATES or cutscene.busy or get_tree().paused:
		return
	var awake := _awake_min()
	if awake >= EVENING_AT - DAY_START:
		tilat.add("vasymys", -0.004 * delta)  # ilta painaa
		if _night_warned < 1:
			_night_warned = 1
			# Vain klo 22–23: välikuvan (esim. junamatka) jälkeen myöhemmin ei enää kerrota kymmenestä.
			if awake < EVENING_AT - DAY_START + 60.0:
				_queue_message("Kello on kymmenen illalla. Alkaa olla myöhä – kahdelta silmät painuu kiinni, kahvi ja viina pitää hereillä.", 4.0, 45.0)
	var limit := _pass_out_limit()
	if awake >= limit - 30.0 and _night_warned < 2:
		_night_warned = 2
		if awake < limit:
			_queue_message("Silmät painuu kiinni... (nukahdat n. klo %s). Sänkyyn ajoissa, tai kahvia!" % _pass_out_text(), 3.5, 25.0)
	if awake >= limit - 30.0:
		tilat.add("vireys", -0.01 * delta)
	if awake >= limit and not _minigame_open():  # kesken minipelin (pajatso, saunakorjaus...) sammutaan sen jälkeen
		_pass_out()


## Piirretty tai 3D-minipeli (scripts/*_game.gd, finished-signaali) on auki main-solmun alla. Osa minipeleistä
## (saunakorjaus, Siitarin pelit) ei vaihda tilaa "minigame":ksi, joten tila ei yksin kerro sitä.
func _minigame_open() -> bool:
	for c in get_children():
		var sc: Script = c.get_script()
		if sc != null and sc.resource_path.ends_with("_game.gd") and c.has_signal("finished"):
			return true
	return false


## Yön raja: sammutaan siihen missä ollaan. Kotona ja mökillä sänkyyn kuten nukkumaan mentäessä, muualla herätys
## paikan mukaan (piha tai oja, autotallin lattia, baarin jälkeen koti tai mökki).
func _pass_out() -> void:
	var drunk := _humala_peak > 0.4
	var spawn := Vector3.ZERO
	var intro := ""
	_day_end = "raahe" if state == "in_raahe" else "ulko"
	Sfx.play("body_fall", -4.0)
	match state:
		"in_mokki":
			mokki_int.leave()
			state = _mokki_prev
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			intro = "Sammuit tuvan penkille. Santtu oli peitellyt sut torkkupeitolla.\n"
		"in_raahe":
			raahe_int.leave()
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			intro = "Sammuit Kapteenin Kulman nurkkapöytään. Baarimikko soitti taksin, ja Santtu maksoi sen.\n"
		"in_retki":
			_retki_close()
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			var sam: String = str(Retket.LISTA.get(_retki_id, {}).get("sammuit", "retkipaikan penkille"))
			intro = (sam.trim_prefix("!") if sam.begins_with("!") else "Sammuit " + sam) + ". Taksikuski kuljetti sut mökille eikä sanonut mitään.\n"
		"in_asema":
			asema_int.leave()
			_mopo_end_quiet()  # matka on jo pysähdyksissä sisällä: Vaala-tila ja Santun kyyti nollattava silti
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			intro = "Sammuit aseman penkille. Rane oli peitellyt sut sanomalehdellä ja juonut loput kaljoista.\n"
		"in_siitari":
			siitari_int.leave()
			_mopo_end_quiet()
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			intro = "Sammuit Siitarin terassille. Santtu haki sut autolla ja kirosi koko matkan.\n"
		"in_shop":
			interior.leave()
			interior.vaala = false
			_shop_vaala = false
			_mopo_end_quiet()
			spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
			intro = "Sammuit Tervaportin kassajonoon. Santtu haki sut autolla ja kirosi koko matkan.\n"
		_:
			if _in_vaala:
				_mopo_end_quiet()
				spawn = mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)
				intro = "Sammuit mopon selkään tien varteen. Santtu haki sut traktorilla Paapeliin.\n"
			else:
				spawn = Vector3(player.global_position.x, 0, player.global_position.z)
				intro = "Heräsit mökin pihalta mustikanvarvuista. Santtu: \"Sängyt on sisällä.\"\n"
	state = "cutscene"
	player.controls_enabled = false
	_new_day(spawn, false, intro + ("Krapula jyskyttää ohimoilla.\n" if drunk else "Selkä on jumissa ja silmät rähmällä.\n"))
	clock_min = PASS_OUT_WAKE
	for k in ["vireys", "keskittyminen"]:
		tilat.add(k, -0.4)


## Matka tai välianimaatio: kello hyppää eteenpäin.
func _advance_clock(minutes: float) -> void:
	clock_min = fmod(clock_min + minutes, 1440.0)


# --- Debug -------------------------------------------------------------------
# `godot --path . -- --shot=/polku/kuva.png [--scene=shop|juntti|wife] [--nohud]`
# ottaa kuvakaappauksen n. 1,5 s jälkeen ja sulkee pelin. --nohud piilottaa HUDin (lappu, minikartta, palkit)
# julisteen kuvia varten; minipelien omat kerrokset jäävät näkyviin.

## Testaus: --scene=vaanto_pelaa avaa kädenväännön heti (pelattava), ja ottelun jälkeen alkaa uusi.
func _play_wrestle_loop() -> void:
	_hud.visible = false
	var bar := BarGame.new()
	bar.position = BAR_POS
	add_child(bar)
	bar.finished.connect(func(_won: bool) -> void:
		bar.queue_free()
		_play_wrestle_loop.call_deferred())


## Testien hiiren nappi (painallus tai vapautus) kohdassa pos.
static func _mb(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	return ev


func _maybe_screenshot() -> void:
	var path := ""
	var scene := ""
	var nohud := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			path = arg.substr(7)
		elif arg.begins_with("--scene="):
			scene = arg.substr(8)
		elif arg == "--nohud":
			nohud = true
	if scene == "vaanto_pelaa":
		_play_wrestle_loop()  # kädenvääntö suoraan pelattavaksi (ilman taksia), uusi ottelu aina edellisen jälkeen
		return
	if path.is_empty():
		return
	if nohud:
		get_tree().process_frame.connect(func() -> void: _hud.visible = false)
	await get_tree().process_frame
	# Traileri (tools/traileri/renderoi.gd): --trailer=otos1,otos2 kuvaa otokset ja sulkee pelin.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--trailer="):
			var ohjaaja: Node = load("res://tools/traileri/ohjaaja.gd").new(self, arg.substr(10).split(","),
				"--trailer-preview" in OS.get_cmdline_user_args(), path.get_base_dir())
			add_child(ohjaaja)
			await ohjaaja.run()
			get_tree().quit()
			return
	if scene.begins_with("mokki") or scene == "kuisti":
		var tb := Time.get_ticks_msec()
		mokki.ensure_built()  # testikohtaukset menevät mökille ilman taksia
		print("MOKKI rakennettu %d ms" % (Time.get_ticks_msec() - tb))
	match scene:
		"asennot":
			# Asentojen ja kalusteiden tarkistus: --asento=<osa> ajaa tools/testit/asennot_<osa>.gd:n run():n.
			var osa := "0"
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--asento="):
					osa = arg.substr(9)
			var saved_as := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var as_node: Node = load("res://tools/testit/asennot_%s.gd" % osa).new()
			as_node.main = self
			add_child(as_node)
			await as_node.run()
			if not saved_as.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_as)
			get_tree().quit()
			return
		"matkaopas":
			# Matkaopas (B): ei opasta, saaminen taksikuskilta, tyhjä, osa kuultu, kaikki käyty (tools/testit/matkaopas.gd).
			var saved_mo := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var mo: Node = load("res://tools/testit/matkaopas.gd").new()
			mo.main = self
			add_child(mo)
			await mo.run()
			if not saved_mo.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_mo)
			get_tree().quit()
			return
		"sinikanlappu":
			# Sinikan ovilappu, kori ja piirakka (tools/testit/sinikanlappu.gd); tallennus palautetaan lopuksi.
			var saved_sl := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var sl: Node = load("res://tools/testit/sinikanlappu.gd").new()
			sl.main = self
			add_child(sl)
			await sl.run()
			if not saved_sl.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_sl)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"riskit":
			# Huumekaupan riskit (tools/testit/riskit.gd): --riski=perus|paivakirja|<osa>; tallennus palautetaan lopuksi.
			var saved_rk := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var rk: Node = load("res://tools/testit/riskit.gd").new()
			rk.main = self
			add_child(rk)
			await rk.run()
			if not saved_rk.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_rk)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"bangbus", "bangbus_vaala":
			# Pentin BangBus (#299, rikos/pentti.gd testi): aikataulu, auto, juttelu, kyyti, herätys ja kantelu; kuvat.
			var saved_bb := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			await rikos_osa("pentti").testi("vaala" if scene == "bangbus_vaala" else "")
			if not saved_bb.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_bb)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"parkit":
			# Pysäköidyt autot eivät ole toistensa sisällä Saloisissa eikä Vaalassa (tools/testit/parkit.gd).
			var saved_pk := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var pk: Node = load("res://tools/testit/parkit.gd").new()
			pk.main = self
			add_child(pk)
			await pk.run()
			if not saved_pk.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_pk)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"kolmio_iltakivat":
			# Lettukisa, löylykisa, disko ja karaoke pelimaailmassa ovelta aamuun (tools/testit/kolmio_iltakivat.gd).
			var saved_ik := FileAccess.get_file_as_bytes(SAVE_PATH)
			var ik: Node = load("res://tools/testit/kolmio_iltakivat.gd").new()
			ik.main = self
			add_child(ik)
			await ik.run()
			if not saved_ik.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_ik)
		"kolmio_tuppi":
			# Räsytuppi kolmiomittauksen toisena iltana Saloisissa: tekoäly pelaa, ilta loppuun, aamu ja loppu.
			var saved_tp := FileAccess.get_file_as_bytes(SAVE_PATH)
			var tp: Node = load("res://tools/testit/kolmio_tuppi.gd").new()
			tp.main = self
			add_child(tp)
			await tp.run()
			if not saved_tp.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_tp)
		"kolmiomittaus_koti":
			# Luku 6 (#326): kesäheila -96, mittaus kotiin, ovi ja kolme valintaa (tools/testit/kolmiomittaus_koti.gd).
			var saved_kk := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var kk: Node = load("res://tools/testit/kolmiomittaus_koti.gd").new()
			kk.main = self
			add_child(kk)
			await kk.run()
			if not saved_kk.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_kk)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"kolmiomittaus", "kolmiomittaus_vaala":
			# Kolmiomittaus (#255): Saloinen tai Vaala alusta loppuun kuvineen (tools/testit/kolmiomittaus.gd).
			var saved_km := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var km: Node = load("res://tools/testit/kolmiomittaus.gd").new()
			km.main = self
			km.site = "vaala" if scene == "kolmiomittaus_vaala" else "saloinen"
			add_child(km)
			await km.run()
			if not saved_km.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_km)
			else:
				DirAccess.remove_absolute(SAVE_PATH)  # testi loi tallennuksen: pois, ettei seuraava ajo ala sen tilasta
			get_tree().quit()
			return
		"kartta_reuna":
			# Kartan hahmomerkki pelialueen reunoilla (tools/testit/kartta_reuna.gd).
			var saved_kr := FileAccess.get_file_as_bytes(SAVE_PATH)
			var kr: Node = load("res://tools/testit/kartta_reuna.gd").new()
			kr.main = self
			add_child(kr)
			await kr.run()
			if not saved_kr.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_kr)
			else:
				DirAccess.remove_absolute(SAVE_PATH)
			get_tree().quit()
			return
		"vaala_ajo":
			# Vaalan tiet, kohteet ja juna mopolla autopilotilla (tools/testit/vaala_ajo.gd).
			var saved_ajo := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var ajo: Node = load("res://tools/testit/vaala_ajo.gd").new()
			ajo.main = self
			add_child(ajo)
			await ajo.run()
			if not saved_ajo.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_ajo)
			get_tree().quit()
			return
		"shop":
			_enter_shop()
			interior.has_beer = true
			interior.walker.set_carrying(true)
			interior.walker.position = interior.QUEUE_FRONT + interior.QUEUE_STEP * 3
			interior._neighbor_t = 0.01
		"juntti":
			player.position = juntti.position + Vector3(0, 0.3, 10)
		"kick":
			player.position = juntti.position + Vector3(0, 0.3, 1.2)
		"wife":
			player.position = wife.position + Vector3(0, 0.3, 14)
			player.rotation.y = PI
		"kuutonen":
			# Kuutonen kädessä jalan: seisten edestä, sivulta ja takaa, sitten kävellen ja juosten sivulta.
			if player != walker_out:
				_toggle_mount()
			beers = 6
			_set_beer_carry()
			_hud.visible = false
			var kc := Camera3D.new()
			kc.fov = 40.0
			add_child(kc)
			var ksnap := func(name: String, local_eye: Vector3, at := Vector3(0, 0.9, 0)) -> void:
				var w := walker_out.global_transform
				kc.look_at_from_position(w * local_eye, w * at)
				kc.current = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			for i in 30:
				await get_tree().process_frame
			await ksnap.call("_edesta.png", Vector3(0, 1.1, -3.2))
			await ksnap.call("_sivu.png", Vector3(-3.2, 1.1, 0))
			await ksnap.call("_takaa.png", Vector3(0.8, 1.3, 3.0))
			var hand := Vector3(walker_out._body.bone_position("hand_r").x, 0.65, 0)
			await ksnap.call("_lahi_edesta.png", hand + Vector3(0.3, 0.2, -1.2), hand)
			await ksnap.call("_lahi_takaa.png", hand + Vector3(0.3, 0.3, 1.2), hand)
			await ksnap.call("_lahi_ulko.png", hand + Vector3(1.2 * signf(hand.x), 0.2, 0), hand)
			for act in ["forward", "sprint"]:
				Input.action_press(act)
				for k in 3:
					for i in 9:
						await get_tree().process_frame
					await ksnap.call("_%s%d.png" % [act, k], Vector3(2.6 * signf(hand.x), 1.0, 0), Vector3(hand.x, 0.8, 0))
					await ksnap.call("_%s%d_taka.png" % [act, k], Vector3(1.4 * signf(hand.x), 1.2, 2.2), Vector3(hand.x, 0.7, 0))
			Input.action_release("forward")
			Input.action_release("sprint")
			get_tree().quit()
		"vaanto":
			# Kädenvääntö suoraan (ilman taksimatkaa): pelin kamera kolmessa kulmassa, sivukuva, takaa ja kourat.
			_hud.visible = false
			var vb := BarGame.new()
			vb.position = BAR_POS
			add_child(vb)
			vb._phase = "test"
			var vsnap := func(name: String) -> void:
				for i in 12:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			for ang in [0.0, 0.7, -0.7]:
				vb._angle = ang
				await vsnap.call("_%s.png" % str(ang))
			var sc := Camera3D.new()
			sc.fov = 45.0
			vb.add_child(sc)
			sc.look_at_from_position(vb.to_global(Vector3(1.7, 1.25, 0.1)), vb.to_global(Vector3(0, 0.95, 0.1)))
			sc.current = true
			vb._angle = 0.0
			await vsnap.call("_sivu.png")
			sc.look_at_from_position(vb.to_global(Vector3(-0.9, 1.5, 1.6)), vb.to_global(Vector3(0, 0.95, 0.1)))
			await vsnap.call("_taka.png")
			# Kourat läheltä: pelaajan kämmenselän puolelta (+x), Teron kämmenselän puolelta (-x) ja ylhäältä.
			# Lisäksi pelin kameran suunnasta suurennettuna.
			var grip_c := vb.to_global(Vector3(0, vb.TABLE_Y + 0.36, 0))
			sc.near = 0.02
			sc.look_at_from_position(grip_c + (vb._cam.global_position - grip_c).normalized() * 0.35, grip_c)
			await vsnap.call("_kourat_peli.png")
			for v in [["_kourat.png", Vector3(0.28, 0.04, 0.05)], ["_kourat2.png", Vector3(-0.28, 0.04, -0.05)],
					["_kourat3.png", Vector3(0.05, 0.3, 0.02)]]:
				sc.look_at_from_position(grip_c + v[1], grip_c, Vector3.FORWARD if v[0] == "_kourat3.png" else Vector3.UP)
				await vsnap.call(v[0])
			get_tree().quit()
		"fight":
			beers = 6
			_on_kicked(Vector3.RIGHT)
			for i in 130:
				await get_tree().process_frame
		"fight_ohjeet":
			# Tappelun alun ohjetauko: paneeli näkyy, tappelu ei ala itsestään, lyöntinappi aloittaa (ROUND 1, FIGHT!).
			fight.get_script().ohjeet_testissa = true
			beers = 6
			_on_kicked(Vector3.RIGHT)
			for i in 90:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ohjeet.png"))
			print("FIGHT ohjeet: vaihe '%s' 1,5 s jälkeen, aika %.1f" % [fight._phase, fight._time])
			# Asetuksissa liikkuminen nuolinäppäimiin: paneeli näyttää valitut näppäimet (nuolina), sitten takaisin.
			var keys0: Dictionary = (Settings.values.keys as Dictionary).duplicate(true)
			for ak in [["forward", KEY_UP], ["back", KEY_DOWN], ["left", KEY_LEFT], ["right", KEY_RIGHT]]:
				Settings.values.keys[ak[0]] = [ak[1], 0, 0]
			var teksti: String = fight._ohje_teksti()
			print("FIGHT ohjeet nuolilla: %s" % teksti.replace("\n", " / "))
			if not "↑" in teksti:
				print("TESTI VIKA ohjepaneeli ei käytä asetusten näppäimiä")
			fight._ohje.set_text(teksti)
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ohjeet_nuolet.png"))
			Settings.values.keys = keys0
			fight._ohje.set_text(fight._ohje_teksti())
			if fight._phase != "ohjeet":
				print("TESTI VIKA tappelu alkoi ilman lyöntinappia (vaihe %s)" % fight._phase)
			var ev := InputEventAction.new()
			ev.action = "punch"
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 3:
				await get_tree().process_frame
			var up := InputEventAction.new()
			up.action = "punch"
			Input.parse_input_event(up)
			print("FIGHT lyöntinapin jälkeen: vaihe '%s'" % fight._phase)
			if fight._phase != "intro":
				print("TESTI VIKA lyöntinappi ei aloittanut tappelua (vaihe %s)" % fight._phase)
			var t0 := Time.get_ticks_msec()
			while fight._phase != "fight" and Time.get_ticks_msec() - t0 < 5000:
				await get_tree().process_frame
			print("FIGHT alkoi: vaihe '%s'" % fight._phase)
			if fight._phase != "fight":
				print("TESTI VIKA tappelu ei alkanut ROUND 1:n jälkeen")
			fight.get_script().ohjeet_testissa = false
		"bikeside":
			var cam := Camera3D.new()
			cam.fov = 35.0
			player.add_child(cam)
			cam.position = Vector3(3.2, 1.1, 0.1)
			cam.look_at_from_position(player.global_position + Vector3(3.2, 1.1, 0.1), player.global_position + Vector3(0, 0.9, 0), Vector3.UP)
			cam.current = true
			player.speed = 3.0
		"pajatsokuva":
			# Pajatson asettelu (vihjepalkki ei saa peittää tarjotinta): kuva alkutilasta ja kolikon ollessa matkalla.
			_note.visible = false
			var pg2 := PajatsoGame.new()
			pg2.money = 20.0
			add_child(pg2)
			await get_tree().create_timer(1.0).timeout
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_a_alku.png"))
			pg2._tray = 7
			pg2._launch(0.6)
			await get_tree().create_timer(0.5).timeout
			if DisplayServer.get_name() != "headless":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_b_kolikko.png"))
			get_tree().quit()
		"pajatso":
			# Pajatso RAY:n 50 pennin pajatson tapaan: Siitarissa kone 1280x720-ikkunassa, kolikko pidikkeessä ja
			# voimamittari, renkaan lyönti ja lento; voimien jakauma raoille (simuloitu); seiska ja varanto;
			# siimahuijaus (solmu, nykäisyt, leikkuri tai kiinni) ja ulosheitto. Tallennus palautetaan.
			var saved_p := FileAccess.get_file_as_bytes(SAVE_PATH)
			clock_min = 20.0 * 60.0
			_start_mopo()
			var mp2: CharacterBody3D = mopo_trip.mopo
			mp2.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			money = 30.0
			has_virveli = true
			_siima_day = -1
			var snap := func(name: String, frames := 6) -> void:
				for i in frames:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			siitari_int.walker.position = siitari_int.spots.pajatso[0]
			_on_siitari_acted("pajatso")
			var pg: Node = get_children().filter(func(c): return c is PajatsoGame).front()
			print("PJ ikkuna %s, skaala %.2f, siima %s, kolikoita %d" % [get_viewport().get_visible_rect().size, pg._scale, pg.siima,
				pg.coins])
			await snap.call("_alku.png")
			# Vaihtokone: 2 € -> kaksi euron kolikkoa kuppiin; syöttö kiinnikkeen raosta pidikkeeseen.
			pg._change()
			await snap.call("_vaihto.png", 8)
			var tc := Time.get_ticks_msec()
			while pg._cup_coins < 2 and Time.get_ticks_msec() - tc < 4000:
				await get_tree().process_frame
			print("PJ vaihto: kolikoita %d, kupissa %d, rahaa %.0f" % [pg.coins, pg._cup_coins, pg.money])
			pg._insert()
			await snap.call("_syotto.png", 3)
			tc = Time.get_ticks_msec()
			while pg._coin_state == "insert" and Time.get_ticks_msec() - tc < 3000:
				await get_tree().process_frame
			print("PJ syöttö: tila %s, kolikoita %d, kupissa %d, rahaa %.0f" % [pg._coin_state, pg.coins, pg._cup_coins, pg.money])
			# Lyönti kyljen lenkistä: E pohjassa kerää sormeen voimaa, välilyönti peukalotueksi, irrotus napauttaa.
			# (Xvfb-ajossa näppäinsimulaatio ei mene peliin: jännitystila asetetaan suoraan ja kuvataan pysäytettynä.)
			pg._insert()
			await get_tree().process_frame
			pg.set_process(false)
			pg._coin_state = "ready"
			pg._cp = pg.LAUNCH
			pg._armed = true
			pg._drawing = true
			pg._thumb = true
			pg._tension = 0.55
			pg._power = 0.55
			pg._root.queue_redraw()
			await snap.call("_valmis.png", 4)
			pg.set_process(true)
			pg._flick()
			print("PJ napautus: tila %s, tekniikat %s" % [pg._coin_state, pg._techs])
			await snap.call("_lyonti.png", 2)
			await snap.call("_lentaa.png", 14)
			# Voimien jakauma: 25 lyöntiä kullakin voimalla 0..1 (fysiikka askelittain, ei piirtoa).
			var rows := []
			for pi_ in 11:
				var hits := {}
				for k in 25:
					pg._launch(pi_ / 10.0)
					var guard := 0
					while pg._coin_state != "" and guard < 4000:
						pg._coin_step(1.0 / 240.0)
						guard += 1
					var key: String = ("r%s" % pg.PRIZES[pg._hit_cup]) if pg._hit_t > 1.19 else "ohi"
					hits[key] = hits.get(key, 0) + 1
					pg._hit_t = 0.0
					pg._hit_cup = -1
				rows.append("%.1f: %s" % [pi_ / 10.0, hits])
			print("PJ jakauma\n  " + "\n  ".join(rows))
			pg._payout.clear()
			pg._tray = 0
			# Seiska ja varanto.
			pg.pot = 80
			pg._pending.fill(0)  # jakaumasimulaation avaamat portit pois
			pg._cup(4)
			print("PJ seiska: portti auki %d, putki %d" % [pg._pending[4], pg.tubes[4]])
			await snap.call("_seiska_auki.png", 6)
			pg._collect()
			print("PJ maksuvipu: varanto %d, matkalla %d, putki %d" % [pg.pot, pg._payout.size(), pg.tubes[4]])
			pg.tubes[2] = 0
			pg._cup(1)
			pg.tubes[1] = 0
			pg._collect()
			print("PJ tyhjä putki: matkalla %d, '%s'" % [pg._payout.size(), pg._tip.text])
			await snap.call("_seiska.png", 12)
			await snap.call("_seiska_kouru.png", 60)
			# Tönäisy lennon aikana: jousi vaimenee tai tilt (kolmas heittäisi ulos; tässä kaksi).
			seed(7)
			var tl := []
			for k in 6:
				if pg._tilts >= 2:
					break
				pg._launch(0.6)
				pg._nudge()
				tl.append("tönäisy %d: tilt %d, vaimennus %.2f, tila '%s'" % [k + 1, pg._tilts, pg._nudge_t, pg._coin_state])
				var guard := 0
				while pg._coin_state != "" and guard < 2000:
					pg._coin_step(1.0 / 240.0)
					guard += 1
			print("PJ " + "\n   ".join(tl))
			await snap.call("_tilt.png", 4)
			# Siimahuijaus: solmu, siimakolikko rakoon, nykäisyt kunnes leikkuri tai kiinni.
			pg._hit_t = 0.0
			pg._siima_key()
			print("PJ siima: solmittu %s, käytetty %s" % [pg._tied, pg.siima_used])
			pg._insert()
			await snap.call("_siima.png", 2)
			pg._coin_state = ""
			pg.pot = 25
			pg._cup(2)
			print("PJ siimakolikko raossa %d, potti %d" % [pg._yank_cup, pg.pot])
			await snap.call("_siima_raossa.png", 20)
			seed(4)
			var log := []
			for k in 8:
				if pg._yank_cup < 0 or pg.caught:
					break
				var before: int = pg.pot
				pg._yank()
				var guard := 0
				while pg._coin_state != "" and guard < 2000:
					pg._coin_step(1.0 / 240.0)
					guard += 1
				log.append("nykäisy %d: raossa %d, solmu %s, kiinni %s, potti %d -> %d" % [k + 1, pg._yank_cup, pg._tied, pg.caught, before, pg.pot])
			print("PJ " + "\n   ".join(log))
			# Kiinni jääminen: pakotetaan ja katsotaan ulosheitto.
			pg._tied = true
			pg._yank_cup = 2
			pg._yanks = 50
			pg._yank()
			await snap.call("_kiinni.png", 10)
			var tk := Time.get_ticks_msec()
			while is_instance_valid(pg) and Time.get_ticks_msec() - tk < 4000:
				await get_tree().process_frame
			print("PJ kiinni: peli loppu %s, siimapäivä %s, maine %.0f, tila %s" % [not is_instance_valid(pg), _siima_day == day, maine, state])
			for i in 200:
				await get_tree().process_frame
				if state != "in_siitari":
					break
			print("PJ ulos: tila %s, viesti '%s'" % [state, _msg.text])
			FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_p)
			get_tree().quit()
		"siitaripelit":
			# Pajatso ja hedelmäpeli Siitarissa: _sali (seurue koneella), _vapaa (vuoro saatu), pajatson tilat
			# (_p_veto, _p_kaari, _p_putoaa, _p_kuppi) ja hedelmäpelin tilat (_h_pyorii, _h_voitto, _h_tupla, _h_lukko).
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)
			clock_min = 20.0 * 60.0
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			money = 30.0
			var snap := func(name: String, frames := 20) -> void:
				for i in frames:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			siitari_int.walker.position = siitari_int.spots.hedelmapeli[0] + Vector3(0.8, 0, 1.4)
			await snap.call("_sali.png", 40)
			siitari_int.walker.position = siitari_int.spots.hedelmapeli[0]
			_on_siitari_acted("hedelmapeli")
			await snap.call("_vapaa.png", 30)
			# Pajatso.
			_on_siitari_acted("pajatso")
			var pg: Node = get_children().filter(func(c): return c is PajatsoGame).front()
			pg._insert()
			await snap.call("_p_veto.png", 3)
			pg._launch(0.45)
			await snap.call("_p_lentaa.png", 10)
			# Tehdään sata laukausta eri voimilla ja tulostetaan, mihin ne päätyvät.
			var hits := {}
			for k in 60:
				pg._launch(k / 59.0)
				var guard := 0
				while pg._coin_state != "" and guard < 4000:
					pg._coin_step(1.0 / 240.0)
					guard += 1
				var key := "kuppi%d" % pg._hit_cup if pg._hit_t > 1.19 else "ohi"
				hits[key] = hits.get(key, 0) + 1
				pg._hit_t = 0.0
				pg._hit_cup = -1
			print("PAJATSO laukaukset: %s, potti %d" % [hits, pg.pot])
			pg.pot = 14
			pg._cup(2)
			pg._collect()
			await snap.call("_p_kuppi.png", 25)
			pg._finish()
			print("PAJATSO rahat %s, potti %d" % [money, _pajatso_pot])
			await snap.call("_jalkeen.png", 5)
			# Hedelmäpeli.
			_on_siitari_acted("hedelmapeli")
			var hg: Node = get_children().filter(func(c): return c is HedelmapeliGame).front()
			hg._play()
			await snap.call("_h_pyorii.png", 30)
			while hg._phase == "spin":
				await get_tree().process_frame
			print("HEDELMÄ: %s %s %s -> %s, vaihe %s" % [hg._sym(0), hg._sym(1), hg._sym(2), hg._win, hg._phase])
			# Pakotetaan voitto: kolme kelloa.
			hg._phase = "idle"
			var bell: int = hg._strip.find("kello")
			for r in 3:
				hg._pos[r] = float(bell)
			hg._resolve()
			await snap.call("_h_voitto.png", 8)
			hg._double("suuri")
			await snap.call("_h_tupla.png", 50)
			if hg._phase == "win":
				hg._collect()
			await snap.call("_h_kolikot.png", 50)
			hg._phase = "idle"
			hg._lock_ok = true
			hg._locked.assign([true, false, true])
			hg._msg = "LUKITSE?"
			await snap.call("_h_lukko.png", 5)
			# Palautusprosentti: 20 000 kierrosta ilman lukitusta ja tuplausta.
			var spent := 0.0
			var won := 0.0
			for k in 20000:
				for r in 3:
					hg._pos[r] = float(randi() % hg._strip.size())
				hg._locked.fill(false)
				hg._resolve()
				spent += 1.0
				won += hg._win
			hg._win = 0.0
			print("HEDELMÄ palautus %.1f %%" % (won / spent * 100.0))
			hg._finish()
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkisiitaritappelu":
			# Lauantai Siitarissa: Raahen jätkät pajatsolla, riita, Street Fighter -tappelu pihalla ja voittajan kalja.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)
			day = 6  # lauantai
			clock_min = 20.0 * 60.0
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			money = 30.0
			var snap := func(name: String, frames := 30) -> void:
				for i in frames:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			print("RAAHE %s: jätkät paikalla %s (%d)" % [WEEKDAYS[_weekday()], siitari_int.raahe_on, siitari_int._raahe.size()])
			siitari_int.walker.position = siitari_int.spots.pajatso[0] + Vector3(0, 0, 0.6)
			for i in 5:
				await get_tree().process_frame
			print("RAAHE vihje '%s'" % _hint.text)
			await snap.call("_pajatso.png")
			_on_siitari_acted("pajatso")
			print("RAAHE valikko auki %s, %s" % [_item_menu.is_open(), _item_menu._items])
			await snap.call("_riita.png", 10)
			_item_menu.visible = false
			_item_menu.chosen.emit("tappele")
			print("RAAHE tila %s" % state)
			await snap.call("_tappelu.png", 90)
			fight._j.hp = 0.0
			fight._j.state = "ko"
			var tw := Time.get_ticks_msec()
			while state == "fight" and Time.get_ticks_msec() - tw < 20000:
				await get_tree().process_frame
			print("RAAHE tappelun jälkeen: tila %s, jätkät %s, viesti '%s'" % [state, siitari_int.raahe_on, _msg.text])
			await snap.call("_voitto.png")
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"siitarijukeboksi":
			# Jukeboksi lauantaina: _valikko, iskelmä -> Raahen jätkien riita (_riita_r) ja tappelu (_tappelu_r),
			# sitten ysäri -> hedelmäpelin miehen riita (_riita_h), tappelu (_tappelu_h) ja häviö (_jalkeen_h).
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)
			day = 6
			clock_min = 20.0 * 60.0
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			money = 30.0
			var snap := func(name: String, frames := 30) -> void:
				for i in frames:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			siitari_int.walker.position = siitari_int.spots.jukeboksi[0]
			for i in 5:
				await get_tree().process_frame
			print("JUKE vihje '%s'" % _hint.text)
			_on_siitari_acted("jukeboksi")
			print("JUKE valikko %s: %s" % [_item_menu.is_open(), _item_menu._items])
			var saa: Array = _jukebox_songs.keys().filter(func(k: String) -> bool: return k.begins_with("saa_"))
			print("JUKE Saapasjalat %s" % [saa])
			if saa.size() != preload("res://scripts/tanssibiisit.gd").SONGS.size():
				print("TESTI VIKA jukeboksista puuttuu Saapasjalkojen biisejä: %s" % [saa])
			await snap.call("_valikko.png", 10)
			for round in [["isk_01_Sakkijarven_polkka", "_r", false], ["ysa_02_90s_Racer_Techno", "_h", true]]:
				_today.erase("siitari_tappelu")
				_item_menu.visible = false
				_menu_mode = "jukeboksi"
				_item_menu.chosen.emit(round[0])
				print("JUKE soi '%s', rahaa %.2f" % [Sfx._music_file, money])
				var tq := Time.get_ticks_msec()
				while not _item_menu.is_open() and Time.get_ticks_msec() - tq < 3000:
					await get_tree().process_frame
				print("JUKE riita %s: %s" % [_item_menu.is_open(), _item_menu._items])
				await snap.call("_riita%s.png" % round[1], 10)
				_item_menu.visible = false
				_item_menu.chosen.emit("tappele")
				print("JUKE tila %s, vastustaja %s, musiikki soi %s" % [state, fight.foe.get("short", ""), _jukebox_on])
				await snap.call("_tappelu%s.png" % round[1], 90)
				if round[2]:
					fight._p.hp = 0.0
					fight._p.state = "ko"
				else:
					fight._j.hp = 0.0
					fight._j.state = "ko"
				var tw := Time.get_ticks_msec()
				while state == "fight" and Time.get_ticks_msec() - tw < 20000:
					await get_tree().process_frame
				print("JUKE jälkeen: tila %s, rahaa %.2f, humala %.2f, viesti '%s'" % [state, money, tilat.value("humala"), _msg.text])
				await snap.call("_jalkeen%s.png" % round[1])
				siitari_int.walker.position = siitari_int.spots.jukeboksi[0]
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkisiitari":
			# Siitari sisältä: _1 yleiskuva, _2 tanssi Sinikan kanssa, _3 karaoke kesken, _4 Päivin puhelu.
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			money = 30.0
			tilat.add("humala", 0.3)
			var snap := func(name: String) -> void:
				for i in 30:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			siitari_int.walker.position = Vector3(0.5, 0, 1.0)
			await snap.call("_1.png")
			print("SIITARI tila %s hint '%s'" % [state, _hint.text])
			siitari_int.walker.position = siitari_int.spots.sinikka[0]
			for i in 5:
				await get_tree().process_frame
			print("SIITARI Sinikan luona hint '%s'" % _hint.text)
			_on_siitari_acted("sinikka")
			print("SIITARI ikkuna auki %s valinnat %s" % [_talk_box.is_open(), str(_talk_box._options.map(func(o): return o.text))])
			_test_talk(["tanssi"])
			await snap.call("_2.png")
			await get_tree().create_timer(7.5).timeout
			print("SIITARI tanssi ohi: ohjaus %s, puhelu %.1f s" % [siitari_int.walker.controls_enabled, _paivi_call_t])
			siitari_int.walker.position = siitari_int.spots.karaoke[0]
			_on_siitari_acted("karaoke")
			_karaoke_game()._choose(0)  # oma kappale
			Input.action_press("forward")
			await get_tree().create_timer(4.0).timeout
			Input.action_release("forward")
			await snap.call("_3.png")
			await get_tree().create_timer(26.0).timeout
			print("SIITARI karaoke ohi, viesti: %s | rahaa %.2f" % [_msg.text, money])
			await get_tree().create_timer(4.5).timeout
			await snap.call("_4.png")
			print("SIITARI viesti: %s" % _msg.text)
			siitari_int.walker.position = siitari_int.spots.ovi[0]
			for i in 5:
				await get_tree().process_frame
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			for i in 30:
				await get_tree().physics_frame
			print("SIITARI ulos: tila %s, mopo kohde %s aktiivinen %s" % [state, mopo_trip.target, mopo_trip.active])
			get_tree().quit()
		"mokkilava":
			# Oulujärven lava: mopo ovelle (vihje), ulkokuva, lavatanssit (kuva), lopetus ja takaisin mopolle.
			_start_mopo()
			var vl2: Node3D = mopo_trip.vaala
			var mpl: CharacterBody3D = mopo_trip.mopo
			mpl.position = vl2.lava_door + Vector3(0, 0.6, 0)
			mpl.speed = 0.0
			money = 40.0
			for i in 30:
				await get_tree().process_frame
			print("LAVA ovi ", vl2.lava_door, " keskus ", vl2.lava_center, " vihje: ", mopo_trip.hint)
			var lc := Camera3D.new()
			lc.far = 3000.0
			add_child(lc)
			lc.look_at_from_position(mopo_trip.to_global(vl2.lava_door + vl2.lava_out * 30.0 + Vector3(-25, 18, 30)),
				mopo_trip.to_global(vl2.lava_center))
			lc.current = true
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ulko.png"))
			_lava_gate()  # lippu portilta (leima), sitten ovesta sisään
			_enter_lava()
			for i in 20:
				await get_tree().process_frame
			# Baari, sitten yleiskuvat tanssipuolelta (bändi ja baari) ja diskosta.
			var mb := money
			_lava_game._order()
			print("LAVA baari: rahaa %.2f -> %.2f, teksti '%s'" % [mb, money, _lava_game._info.text.get_slice("\n", 0)])
			var lg: Node3D = _lava_game
			for v in [["_bandi.png", Vector3(8, 4.5, 4), Vector3(0, 2, -19)], ["_baari.png", Vector3(-lg.door_side * 9.5, 2.0, 0.5), Vector3(-lg.door_side * 16, 1.3, -4.5)],
					["_disko.png", Vector3(10, 3.5, 9.5), Vector3(-2, 1.0, 18)]]:
				lg._cam.look_at_from_position(lg.to_global(v[1]), lg.to_global(v[2]))
				lg.set_process(false)
				for i in 10:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", v[0]))
				lg.set_process(true)
			_lava_game._start_dance("disco")
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_diskotanssi.png"))
			_lava_game._hits = 20
			for i in 60:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tanssi.png"))
			_lava_game._t = LavaGame.SONG
			for i in 5:
				await get_tree().process_frame
			var m0 := mielihyva
			_lava_game.finished.emit(_lava_game._score())
			for i in 10:
				await get_tree().process_frame
			print("LAVA ohi: tila %s, rahaa %.2f, mielihyvä %.1f -> %.1f, mopo aktiivinen %s" % [state, money, m0, mielihyva, mopo_trip.active])
			get_tree().quit()
		"saunakorjaus_pelaa":
			# Savusaunan korjaus oikeasti pelaten: kävely paikoille törmäyksineen, E ja minipelit hiiren klikkauksilla ja
			# näppäimillä (ei _finish-oikotietä). Kiukaalla otetaan ensin pieni kivi (ennen jumittui) ja vaihdetaan isoon.
			if player == bike:
				_toggle_mount()
			mokki.ensure_built()
			mokki.set_sauna_fixed(false)
			hommat.sauna_fixed = false
			hommat.active = true
			hommat.tasks = ["saunakorjaus"]
			hommat.done.clear()
			hommat.progress.clear()
			_note.visible = false
			var frames := func(n: int) -> void:
				for i in n:
					await get_tree().process_frame
			var key := func(action: String) -> void:
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			var move := func(pos: Vector2, mask := 0) -> void:
				var ev := InputEventMouseMotion.new()
				ev.position = pos
				ev.global_position = pos
				ev.button_mask = mask
				Input.parse_input_event(ev)
				await get_tree().process_frame
			var click := func(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
				await move.call(pos)
				for pressed in [true, false]:
					var ev := InputEventMouseButton.new()
					ev.position = pos
					ev.global_position = pos
					ev.button_index = button
					ev.pressed = pressed
					Input.parse_input_event(ev)
					await get_tree().process_frame
			# Kävely oikeilla ohjaimilla: hahmo käännetään kohti reittipistettä ja "eteen" pohjassa (rinteet, seinät ja
			# lauteet kuten pelaajalla). Jumiin jäädessä (ei edistystä 1,5 s) kuva ja seuraava piste.
			var walk := func(points: Array, tag: String) -> float:
				Input.action_press("forward")
				for wp in points:
					var goal: Vector3 = mokki.gpos(wp)
					var best := INF
					var still := 0
					for i in 1800:
						var d: Vector3 = goal - walker_out.global_position
						d.y = 0.0
						if d.length() < (0.35 if wp == points[-1] else 0.5):
							break
						walker_out.rotation.y = atan2(-d.x, -d.z)
						if d.length() < best - 0.02:
							best = d.length()
							still = 0
						else:
							still += 1
							if still > 90:
								print("KORJAUS %s: jumissa paikassa %s (kohde %s, matkaa %.1f m)" % [tag,
									mokki.to_local(walker_out.global_position), wp, d.length()])
								Input.action_release("forward")
								var jc := Camera3D.new()
								add_child(jc)
								jc.look_at_from_position(walker_out.global_position + Vector3(0, 7, 6), walker_out.global_position)
								jc.current = true
								await RenderingServer.frame_post_draw
								await RenderingServer.frame_post_draw
								get_viewport().get_texture().get_image().save_png(path.replace(".png", "_jumi_%s.png" % tag))
								jc.queue_free()
								walker_out.activate_camera()
								Input.action_press("forward")
								break
						await get_tree().physics_frame
				Input.action_release("forward")
				for i in 10:
					await get_tree().physics_frame
				var last: Vector3 = mokki.gpos(points[-1])
				return Vector2(walker_out.global_position.x - last.x, walker_out.global_position.z - last.z).length()
			# Reitinhaku 0,4 m:n ruudukossa: ruutu on vapaa, jos pelaajan kapseli mahtuu (seinät, puut, lauteet), se ei
			# ole vedessä eikä nousu naapuriin ole jyrkkä. Maan korkeus säteellä ylhäältä (lattiat mukaan).
			var space := walker_out.get_world_3d().direct_space_state
			var CELL := 0.4
			var x0 := -14.0
			var z0 := 6.0
			var nx := 95
			var nz := 110
			var ground := {}
			var cell_y := func(ix: int, iz: int) -> float:
				var gk := ix * 1000 + iz
				if ground.has(gk):
					return ground[gk]
				var lx := x0 + ix * CELL
				var lz := z0 + iz * CELL
				var y := INF
				if not Mokki.in_water(lx, lz):
					var top: Vector3 = mokki.gpos(Vector3(lx, 1.6, lz))
					var rq := PhysicsRayQueryParameters3D.create(top, top + Vector3(0, -4.0, 0))
					rq.exclude = [walker_out.get_rid()]
					var hit := space.intersect_ray(rq)
					var gy: float = hit.position.y if not hit.is_empty() else mokki.gpos(Vector3(lx, 0, lz)).y
					var sh := CapsuleShape3D.new()
					sh.radius = 0.28
					sh.height = 1.1
					var q := PhysicsShapeQueryParameters3D.new()
					q.shape = sh
					q.transform = Transform3D(Basis(), Vector3(top.x, gy + 0.32 + 0.55, top.z))
					q.exclude = [walker_out.get_rid()]
					if space.intersect_shape(q, 1).is_empty():
						y = gy
				ground[gk] = y
				return y
			var find_path := func(from: Vector3, to: Vector3) -> Array:
				var a := Vector2i(roundi((from.x - x0) / CELL), roundi((from.z - z0) / CELL))
				var b := Vector2i(roundi((to.x - x0) / CELL), roundi((to.z - z0) / CELL))
				var prev := {a: a}
				var queue: Array[Vector2i] = [a]
				var head := 0
				while head < queue.size():
					var c: Vector2i = queue[head]
					head += 1
					if c.distance_to(b) < 2.0:
						var pts: Array = []
						var k := c
						while k != a:
							pts.push_front(Vector3(x0 + k.x * CELL, 0, z0 + k.y * CELL))
							k = prev[k]
						pts.append(to)
						return pts
					var cy: float = cell_y.call(c.x, c.y)
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1),
							Vector2i(1, -1), Vector2i(-1, -1)]:
						var n: Vector2i = c + d
						if prev.has(n) or n.x < 0 or n.y < 0 or n.x >= nx or n.y >= nz:
							continue
						var ny: float = cell_y.call(n.x, n.y)
						if ny == INF or (cy != INF and absf(ny - cy) > 0.3):
							continue
						prev[n] = c
						queue.append(n)
				return []
			var start: Vector3 = Mokki.KORJAUS_OVI_LOCAL + Vector3(-4.0, 0, 0)
			walker_out.global_position = mokki.gpos(start) + Vector3(0, 0.5, 0)
			await frames.call(10)
			var game := func() -> Node:
				var gs := get_children().filter(func(c): return c is SaunaKorjaus)
				return null if gs.is_empty() else gs[0]
			var open_game := func(step: String) -> Node:
				print("KORJAUS %s: vihje '%s'" % [step, _hint.text])
				await key.call("interact")
				await frames.call(3)
				return game.call()
			var shot := func(step: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % step))
			var routes := {"kivet": [start, Mokki.KIVI_LOCAL],
				"kiuas": [start, Mokki.KORJAUS_OVI_LOCAL, Mokki.KORJAUS_IN_LOCAL],
				"lauteet": [Mokki.KORJAUS_IN_LOCAL],
				"terva": [Mokki.KORJAUS_OVI_LOCAL, start, Mokki.KORJAUS_TERVA_LOCAL],
				"luukku": [start, Mokki.KORJAUS_OVI_LOCAL]}
			for step in ["kivet", "kiuas", "lauteet", "terva", "luukku"]:
				var here: Vector3 = mokki.to_local(walker_out.global_position)
				var route: Array = find_path.call(here, routes[step][-1])
				print("KORJAUS %s: reitti %d pistettä" % [step, route.size()] if not route.is_empty() else "KORJAUS %s: EI REITTIÄ %s -> %s" % [step, here, routes[step][-1]])
				var miss: float = await walk.call(route if not route.is_empty() else routes[step], step)
				print("KORJAUS %s: kävely perillä %.2f m päässä, paikka %s" % [step, miss, mokki.to_local(walker_out.global_position)])
				if miss > 0.6:
					walker_out.global_position = mokki.gpos(routes[step][-1]) + Vector3(0, 0.3, 0)  # jatketaan, vika kirjattu
					await frames.call(5)
				for i in 20:
					await get_tree().process_frame
				await shot.call("paikka_" + step)  # pelikamerasta: saunan sisällä katon pitää olla poissa
				var g: Node = await open_game.call(step)
				if g == null:
					print("KORJAUS %s: peli ei auennut" % step)
					continue
				var ok := [false]
				g.finished.connect(func(r: bool) -> void: ok[0] = r)
				await frames.call(3)
				var probe: Vector2 = g._area.get_center()
				await move.call(probe)
				var hov := get_viewport().gui_get_hovered_control()
				print("KORJAUS hiiri: lähetetty %s, pelissä %s, hiiren alla %s (%s)" % [probe, g._root.get_local_mouse_position(),
					hov, hov.get_path() if hov != null else ""])
				var gui_n := [0]
				g._root.gui_input.connect(func(ev: InputEvent) -> void:
					if ev is InputEventMouseButton:
						gui_n[0] += 1)
				match step:
					"kivet":
						for st in g._stones.duplicate():
							if st.good and is_instance_valid(g) and not g._done:
								await click.call(st.p)
								print("KORJAUS kivi %s: pelin hiiri %s, kerätty %d, humala %.2f" % [st.p, g._mouse, g._got, g.drunk])
					"kiuas":
						for sl in g._slots:
							await click.call((sl.rect as Rect2).get_center())
							await click.call((sl.rect as Rect2).get_center())
						await shot.call("kiuas_tyhja")
						# Ensin pieni kivi käteen (ennen tästä ei päässyt eteenpäin), sitten vaihto isoon.
						await click.call(g._bag_rect(g._bag.find("pieni")).get_center())
						print("KORJAUS kiuas: kädessä '%s'" % g._held)
						for sl in g._slots:
							if not is_instance_valid(g) or g._done:
								break
							var want := "iso" if sl.row == 0 else "pieni"
							if g._held != want:
								await click.call(g._bag_rect(g._bag.find(want)).get_center())
							await click.call((sl.rect as Rect2).get_center())
					"lauteet":
						for i in 3:
							for k in 4:
								await click.call(g._plank_rect(i).get_center() + Vector2(0, -12))
							for k in 2:
								for h in 3:
									if is_instance_valid(g) and not g._done:
										await click.call(g._nail_pos(i, k) + Vector2(8, -6))  # vähän ohi kannan keskeltä
							if i == 0:
								await shot.call("lauteet")
					"terva":
						var w: Rect2 = g._wall()
						var lh: float = w.size.y / g.TH
						for row in g.TH:
							var y: float = w.position.y + (row + 0.5) * lh
							var x: float = w.position.x + 2.0
							while x < w.end.x - 2.0 and is_instance_valid(g) and not g._done:
								Input.parse_input_event(_mb(Vector2(x, y), true)) if x == w.position.x + 2.0 else null
								await move.call(Vector2(x, y), MOUSE_BUTTON_MASK_LEFT)
								x += 300.0 * get_process_delta_time()  # rauhallinen veto, ~300 px/s
							Input.parse_input_event(_mb(Vector2(x, y), false))
							await frames.call(2)
							for dr in g._drips.duplicate():
								await click.call(dr.p + Vector2(0, 6), MOUSE_BUTTON_RIGHT)
							if row == 2:
								await shot.call("terva")
						for dr in g._drips.duplicate() if is_instance_valid(g) else []:
							await click.call(dr.p + Vector2(0, 6), MOUSE_BUTTON_RIGHT)
						await get_tree().create_timer(1.3).timeout
						if is_instance_valid(g) and not g._done:
							print("KORJAUS terva: kattavuus %.2f valumia %d" % [g._coverage(), g._drips.size()])
					"luukku":
						for i in 16:
							await key.call("left" if i % 2 == 0 else "right")
						print("KORJAUS luukku: vaihe %s" % g._phase)
						Input.action_press("forward")
						for i in 300:
							await get_tree().process_frame
							if g._lift > 0.68:
								break
						await key.call("interact")
						Input.action_release("forward")
						await frames.call(3)
						print("KORJAUS luukku: vaihe %s, nosto %.2f, pelejä auki %d" % [g._phase, g._lift,
							get_children().filter(func(c): return c is SaunaKorjaus).size()])
						var c: Vector2 = g._area.position + Vector2(g._area.size.x / 2.0, 260)
						var a := -PI / 2.0
						for i in 400:
							if not is_instance_valid(g) or g._done:
								break
							a += 0.25
							await move.call(c + Vector2(cos(a), sin(a)) * 90.0)
						await shot.call("luukku")
				await get_tree().create_timer(1.3).timeout  # vaihe kuitataan 0,8 s viiveellä
				print("KORJAUS %s: nappitapahtumia pelissä %d" % [step, gui_n[0]])
				print("KORJAUS %s: valmis %s, edistyminen %s, viesti '%s'" % [step, ok[0], hommat.progress.get("korjaus", {}).keys()
					if step != "kivet" else hommat.progress.get("kivet", false), _msg.text.replace("\n", " | ")])
			print("KORJAUS lopuksi: homma tehty %s, sauna korjattu %s" % ["saunakorjaus" in hommat.done, mokki.sauna_fixed])
		"saunakorjaus":
			# Savusaunan korjaus: Santun homma, kivikasa, neljä vaihetta (kuvat minipeleistä, vaiheet kuitataan), lopuksi
			# korjattu sauna (tervatut seinät, suora ovi) ja lämpenemisen vertailu.
			if player == bike:
				_toggle_mount()
			mokki.ensure_built()
			mokki.set_sauna_fixed(false)
			hommat.sauna_fixed = false
			hommat.active = true
			hommat.tasks = ["saunakorjaus"]
			hommat.done.clear()
			hommat.progress.clear()
			_note.visible = false
			var press := func() -> void:
				await get_tree().process_frame
				Input.action_press("interact")
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release("interact")
				await get_tree().process_frame
			var go := func(local: Vector3) -> void:
				walker_out.global_position = mokki.gpos(local) + Vector3(0, 0.3, 0)
				walker_out.velocity = Vector3.ZERO
				for i in 8:
					await get_tree().physics_frame
				for i in 3:
					await get_tree().process_frame
			print("SAUNA kivikasa vedessä %s" % Mokki.in_water(Mokki.KIVI_LOCAL.x, Mokki.KIVI_LOCAL.z))
			# Lämpeneminen rikkinäisenä.
			mokki.sauna_heat = 0.0
			mokki.sauna_fire_on = true
			mokki.sauna_fuel = 30.0
			for i in 60:
				await get_tree().physics_frame
			var broken_heat: float = mokki.sauna_heat
			mokki.sauna_fire_on = false
			mokki.sauna_heat = 0.0
			for step in ["kivet", "kiuas", "lauteet", "terva", "luukku"]:
				var at: Vector3 = {"kivet": Mokki.KIVI_LOCAL, "kiuas": Mokki.KORJAUS_IN_LOCAL, "lauteet": Mokki.KORJAUS_IN_LOCAL,
					"terva": Mokki.KORJAUS_TERVA_LOCAL, "luukku": Mokki.KORJAUS_OVI_LOCAL}[step]
				await go.call(at)
				print("SAUNA %s: hint '%s'" % [step, _hint.text])
				await press.call()
				var g: Node = get_children().filter(func(c): return c is SaunaKorjaus).front()
				if g == null:
					print("SAUNA %s: peli ei auennut" % step)
					continue
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % step))
				g._finish(true)
				await get_tree().process_frame
				print("SAUNA %s valmis: viesti '%s'" % [step, _msg.text.replace("\n", " | ")])
			print("SAUNA lopuksi: homma tehty %s, korjattu %s" % ["saunakorjaus" in hommat.done, mokki.sauna_fixed])
			mokki.sauna_fire_on = true
			mokki.sauna_fuel = 30.0
			for i in 60:
				await get_tree().physics_frame
			print("SAUNA lämpö 1 s: rikki %.3f, korjattu %.3f" % [broken_heat, mokki.sauna_heat])
			mokki.sauna_fire_on = false
			await go.call(Mokki.KORJAUS_OVI_LOCAL + Vector3(-4.0, 0, 0))
			var cam := Camera3D.new()
			add_child(cam)
			cam.global_position = mokki.gpos(Mokki.SAUNA_LOCAL + Vector3(-6.0, 2.5, 4.0))
			cam.look_at(mokki.gpos(Mokki.SAUNA_LOCAL + Vector3(0, 1.0, 1.0)), Vector3.UP)
			cam.current = true
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_korjattu.png"))
		"korpikalle":
			# Korpi-Kalle: osto, kuva pannusta, ratsia karkuun ja kiinni, huikka (lavan rohkeus), myynti lavan pihalla.
			if player == bike:
				_toggle_mount()
			mokki.ensure_built()
			money = 60.0
			pontikka = 0
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			var frames := func(n: int) -> void:
				for i in n:
					await get_tree().physics_frame
				for i in 3:
					await get_tree().process_frame
			walker_out.global_position = kalle.to_global(Vector3(0.6, 0.5, -2.2))
			walker_out.look_at(kalle.global_position + Vector3(0, 0.5, 0), Vector3.UP)
			await frames.call(20)
			print("KALLE pannulla: mökillä %s, hint '%s'" % [_at_mokki(), _hint.text])
			await press.call("interact")
			print("KALLE ikkuna: %s" % str(_talk_box._options.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]"))))
			_test_talk(["pontikka"])
			print("KALLE osto: pontikka %d rahaa %.2f viesti '%s'" % [pontikka, money, _msg.text])
			_note.visible = false
			var cam := Camera3D.new()
			add_child(cam)
			cam.global_position = kalle.to_global(Vector3(2.5, 2.0, -4.5))
			cam.look_at(kalle.to_global(Vector3(0, 0.8, 0)), Vector3.UP)
			cam.current = true
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_pannu.png"))
			# Ratsia 1: juostaan karkuun poispäin nimismiehestä.
			_nimismies_raid()
			await frames.call(10)
			cam.global_position = _nimismies.global_position + Vector3(3, 2.5, 3)
			cam.look_at(_nimismies.global_position + Vector3(0, 1.0, 0), Vector3.UP)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_nimismies.png"))
			cam.current = false
			walker_out.activate_camera()
			var away: Vector3 = walker_out.global_position - _nimismies.global_position
			walker_out.look_at(walker_out.global_position + Vector3(away.x, 0, away.z), Vector3.UP)
			Input.action_press("forward")
			Input.action_press("sprint")
			var w0 := walker_out.global_position
			for i in 40:
				await get_tree().create_timer(0.5).timeout
				var flee: Vector3 = walker_out.global_position - _nimismies.global_position
				flee.y = 0.0
				if absf(walker_out.speed) < 1.0:
					flee = flee.rotated(Vector3.UP, 1.2 if i % 4 < 2 else -1.2)  # puu edessä: sivuun
				walker_out.look_at(walker_out.global_position + flee, Vector3.UP)
				if i % 2 == 0:
					print("KALLE pako %.1f s: pelaaja liikkunut %.1f m, vauhti %.1f, nimismies %.1f m päässä, alusta %s" % [i * 0.5,
						walker_out.global_position.distance_to(w0), walker_out.speed, walker_out.global_position.distance_to(_nimismies.global_position),
						walker_out.surface])
				if _nimismies._done:
					break
			Input.action_release("forward")
			Input.action_release("sprint")
			print("KALLE ratsia 1: viesti '%s' pontikka %d rahaa %.2f" % [_msg.text, pontikka, money])
			_nimismies.queue_free()
			_nimismies = null
			# Ratsia 2: jäädään paikalleen pannulle.
			pontikka = 2
			walker_out.global_position = kalle.to_global(Vector3(0.6, 0.5, -2.2))
			await frames.call(5)
			_nimismies_raid()
			for i in 20:
				await get_tree().create_timer(0.5).timeout
				if _nimismies._done:
					break
			print("KALLE ratsia 2: viesti '%s' pontikka %d rahaa %.2f" % [_msg.text, pontikka, money])
			_nimismies.queue_free()
			_nimismies = null
			print("KALLE piilossa %s, myyty tänään %d" % [kalle.hiding, _kalle_sold])
			# Huikka.
			pontikka = 1
			_on_eat("pontikka")
			print("KALLE huikka: pontikka %d rohkeus tänään %s viesti '%s'" % [pontikka, _lava_courage_day == day, _msg.text])
			# Myynti lavan pihalla.
			pontikka = 3
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
			mp.position = vl.lava_door + vl.lava_out * 4.0 + Vector3(0, 0.6, 0)
			for i in 20:
				await get_tree().physics_frame
			await press.call("mount")
			await frames.call(10)
			print("KALLE lavan pihalla: hint '%s'" % _hint.text)
			var m0 := money
			for k in 3:
				await press.call("bell")
				print("KALLE myynti %d: pontikka %d rahaa %.2f viesti '%s'" % [k, pontikka, money, _msg.text])
		"mokkivaalajalan":
			# Moposta jalan (F) lavan pihassa, kävely ovelle (vihje), rantaan (ei veteen), takaisin mopolle ja selkään.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
			var press := func(action: String) -> void:
				await get_tree().process_frame  # painallus ennen solmujen _processia (just_pressed samassa ruudussa)
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			mp.position = vl.lava_door + vl.lava_out * 12.0 + Vector3(0, 0.6, 0)
			mp.rotation.y = atan2(vl.lava_out.x, vl.lava_out.z)  # selkä ovelle päin
			for i in 20:
				await get_tree().physics_frame
			await press.call("mount")
			print("JALAN: kävelijä %s, näkyvissä %s, kuski mopolla %s, status '%s'" % [mopo_trip.on_foot != null, walker_out.visible,
				mp._rider.visible, mopo_trip.status.replace("\n", " | ")])
			var walk_to := func(goal_local: Vector3, secs: float) -> void:
				Input.action_press("forward")
				for i in int(60 * secs):
					await get_tree().physics_frame
					var g: Vector3 = mopo_trip.to_global(goal_local)
					var want := Vector3(g.x - walker_out.global_position.x, 0, g.z - walker_out.global_position.z)
					if want.length() < 1.2:
						break
					var err := (-walker_out.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
					Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
					Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				for a in ["forward", "left", "right"]:
					Input.action_release(a)
				for i in 10:
					await get_tree().process_frame
			await walk_to.call(vl.lava_door, 12.0)
			print("JALAN ovella: %.1f m, vihje '%s'" % [mopo_trip.to_local(walker_out.global_position).distance_to(vl.lava_door), _hint.text])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ovi.png"))
			money = 50.0
			await press.call("interact")
			print("JALAN lavalle: tila %s, kävelijä näkyvissä %s, viesti %s" % [state, walker_out.visible, _msg.text])
			if _lava_game != null:
				_lava_game.finished.emit(0.5)
				for i in 5:
					await get_tree().process_frame
			print("JALAN lavalta: tila %s, kävelijä näkyvissä %s, ohjaus %s, mopo ohjaus %s" % [state, walker_out.visible,
				walker_out.controls_enabled, mp.controls_enabled])
			# Rantaan: ensimmäinen vesi lavan etelänpuolella, kävelijä 4 m rannasta kohti vettä.
			var shore: Vector3 = vl.lava_center
			while vl.h(shore.x, shore.z) > vl.water_level - 0.3:
				shore.z += 1.0
			walker_out.global_position = mopo_trip.to_global(shore + Vector3(0, 0, -6))
			walker_out.global_position.y = mopo_trip.to_global(Vector3(0, vl.h(shore.x, shore.z - 6.0) + 0.4, 0)).y
			await walk_to.call(shore + Vector3(0, 0, 20), 6.0)
			var lp: Vector3 = mopo_trip.to_local(walker_out.global_position)
			print("JALAN rannassa: maa %.2f, vedenpinta %.2f, vihje '%s'" % [vl.h(lp.x, lp.z), vl.water_level, _hint.text])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ranta.png"))
			walker_out.global_position = mp.global_position + Vector3(4, 0.3, 0)
			await walk_to.call(mp.position, 5.0)
			print("JALAN mopolla: %.1f m, vihje '%s'" % [walker_out.global_position.distance_to(mp.global_position), _hint.text])
			await press.call("mount")
			print("SELKÄÄN: kävelijä %s, ohjaus %s, näkyvissä %s, kuski mopolla %s" % [mopo_trip.on_foot != null, mp.controls_enabled,
				walker_out.visible, mp._rider.visible])
			get_tree().quit()
		"mokkivaalalava":
			# Oulujärven lava niemen kärjessä: _yla ylhäältä (joki ja järvi), _tie Vuolijoentieltä, _aita aita rannasta
			# rantaan, _ranta järveltä päin, _ovi ovelta.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 62.0
			add_child(oc)
			var c: Vector3 = vl.lava_center
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(mopo_trip.to_global(from), mopo_trip.to_global(to))
				oc.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var lv: Dictionary = vl.data.lava
			var rp: Array = lv.road
			var junc := Vector3(rp[0][0], 0, rp[0][1])
			junc.y = vl.h(junc.x, junc.z)
			await snap.call("_yla.png", c + Vector3(-60, 260, 160), c + Vector3(30, 0, -60))
			await snap.call("_tie.png", junc + Vector3(-4, 3, 0), c + Vector3(0, 2, 0))
			await snap.call("_aita.png", c + Vector3(-70, 25, -70), c + Vector3(0, 0, -10))
			await snap.call("_ranta.png", c + Vector3(20, 6, 120), c)
			await snap.call("_ovi.png", vl.lava_door + vl.lava_out * 20.0 + Vector3(0, 3, 12), vl.lava_door + Vector3(0, 1.5, 0))
			var gt := Vector3(lv.gate[0], 0, lv.gate[1])
			gt.y = vl.h(gt.x, gt.z)
			await snap.call("_portti.png", gt + Vector3(-6, 2.5, -22), gt + Vector3(0, 1, 0))
			await snap.call("_pihat.png", c + Vector3(10, 120, 1), c + Vector3(10, 0, 0))
			var fw: Array = lv.fence[2]
			var fe: Array = lv.fence[0]
			await snap.call("_lansi.png", Vector3(fw[0] - 40, vl.water_level + 5, fw[1] - 25), Vector3(fw[0], vl.water_level, fw[1] - 10))
			await snap.call("_ita.png", Vector3(fe[0] + 30, vl.water_level + 4, fe[1] - 35), Vector3(fe[0] - 5, vl.water_level, fe[1]))
			await snap.call("_joki.png", c + Vector3(150, 40, -300), c + Vector3(80, 0, 100))
			# Mopolla Pahalahdentieltä portista lavan ovelle, sitten aitaa päin portin vierestä (aidan pitää pysäyttää).
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
			var drive := func(from: Vector3, goals: Array, secs: float) -> void:
				mp.position = from + Vector3(0, 0.6, 0)
				var d0: Vector3 = (goals[0] - from).normalized()
				mp.rotation.y = atan2(-d0.x, -d0.z)
				mp.speed = 4.0
				mp.activate_camera()
				var gi := 0
				Input.action_press("forward", 0.6)
				for i in int(60 * secs):
					await get_tree().physics_frame
					var goal: Vector3 = goals[gi]
					var gd := Vector2(mp.position.x - goal.x, mp.position.z - goal.z).length()
					if gi < goals.size() - 1 and gd < 4.0:
						gi += 1
						goal = goals[gi]
						gd = Vector2(mp.position.x - goal.x, mp.position.z - goal.z).length()
					elif gi == goals.size() - 1 and gd < 4.0:
						break  # perillä: jarrutetaan
					if gi == goals.size() - 1 and gd < 12.0:
						# Loppumatka hiljaa: jarru päälle, jos vauhtia on yli 3 m/s.
						if mp.speed > 3.0:
							Input.action_press("brake")
						else:
							Input.action_release("brake")

					var want := Vector3(goal.x - mp.position.x, 0, goal.z - mp.position.z)
					var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
					Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
					Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				for a in ["forward", "left", "right"]:
					Input.action_release(a)
				Input.action_press("brake")
				for i in 40:
					await get_tree().physics_frame
				Input.action_release("brake")
			# Pahalahdentie: 30 m ennen porttia, portin läpi, ajotien alkuun ja ovelle.
			var pr: Array = []
			for r in vl.data.side_roads:
				if r.get("name", "") == "Pahalahdentie":
					for q in r.pts:
						pr.append(Vector3(q[0], vl.h(q[0], q[1]), q[1]))
			var gk := 0
			for k in pr.size():
				if pr[k].distance_to(gt) < pr[gk].distance_to(gt):
					gk = k
			var rp0: Vector3 = Vector3(rp[0][0], 0, rp[0][1])
			await drive.call(pr[maxi(gk - 5, 0)], pr.slice(gk - 3) + [rp0, vl.lava_door + vl.lava_out * 2.0], 30.0)
			for i in 30:
				await get_tree().physics_frame
			print("LAVA portista: ovelta %.1f m, vihje '%s'" % [mp.position.distance_to(vl.lava_door), mopo_trip.hint])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mopo.png"))
			# Aitaa päin 8 m portista itään (pohjoisesta etelään).
			var beside := gt + Vector3(8, 0, 0)
			beside.y = vl.h(beside.x, beside.z)
			await drive.call(beside + Vector3(0, 0, -6), [beside + Vector3(0, 0, 20)], 5.0)
			print("LAVA aitaa päin: aidan pohjoispuolella %.1f m (negatiivinen = läpi)" % (beside.z - mp.position.z))
			get_tree().quit()
		"mokkivaalakartta":
			# Neittävä–Vaala-kartta (M): ensin mökillä jalan Salmisen uimarannalla (_jalan), sitten mopolla lavan luona:
			# koko alue, keskusta lähempää, lava ja mökin piha.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(mokki.beach_pos + Vector3(0, 1.0, 3.0))
			for i in 5:
				await get_tree().process_frame
			_paper.toggle()
			for i in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_jalan.png"))
			_paper.toggle()
			_start_mopo()
			mopo_trip.mopo.position = mopo_trip.vaala.lava_door + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().process_frame
			_paper.toggle()
			var views := [["_koko.png", Vector2.ZERO, 0.0], ["_keskusta.png", Vector2(800, -900), 1.0],
				["_lava.png", Vector2(660, -270), 2.0], ["_mokki.png", Vector2(0, 0), 2.5], ["_neittava.png", Vector2(-120, -560), 0.7]]
			for vw in views:
				if vw[2] > 0.0:
					_paper._vcenter = vw[1]
					_paper._vzoom = vw[2]
				_paper._view.queue_redraw()
				_paper.queue_redraw()
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", vw[0]))
			_paper.toggle()
		"autovarkaus_kahdesti":
			# Auton kaappaus useasti peräkkäin oikealla ajolla (headless); rikos/autovarkaus.gd testi_kahdesti.
			await rikos_osa("autovarkaus").testi_kahdesti(3)
			get_tree().quit()
		"kolmio_juttu":
			# Teron ja Timon juttelu Vaalan aseman pihalla: jalan kulkija heidän vieressään, vihje ja E (ei kuvia, toimii headlessina).
			_start_mopo()
			var jv: Node3D = mopo_trip.vaala
			for i in 5:
				await get_tree().process_frame
			print("JUTTU npcs %d, ovi: %s" % [_kolmio_vaala_npcs.size(), jv.doors.filter(func(d: Dictionary) -> bool: return d.id == "kolmio_kaverit")])
			_mopo_dismount()
			for nm in [0, 1]:
				var npc: Node3D = _kolmio_vaala_npcs[nm]
				for off in [Vector3(0, 0, 1.5), Vector3(1.5, 0, 0), Vector3(0, 0, 3.0), Vector3(0, 0, 4.5)]:
					walker_out.global_position = npc.global_position + off + Vector3(0, 0.3, 0)
					walker_out.speed = 0.0
					for i in 4:
						await get_tree().process_frame
					var near_d := INF
					for d: Dictionary in jv.doors:
						near_d = minf(near_d, (mopo_trip.to_local(walker_out.global_position) - d.pos).length()) if d.id == "kolmio_kaverit" else near_d
					print("JUTTU %s etäisyys %.1f m, oven etäisyys %.1f m: vihje '%s' tila %s" % [npc.display_name, off.length(), near_d, mopo_trip.hint, state])
					if not mopo_trip.hint.contains("Juttele Teron ja Timon"):
						print("TESTI VIKA %s %.1f m päässä: vihje '%s' (odotettiin juttelua)" % [npc.display_name, off.length(), mopo_trip.hint])
			get_tree().quit()
		"vaalakierros":
			# Vaalan liikenneympyrä, tori ja Zabuki: paperikartta keskustasta kahdella zoomilla,
			# sitten vapaa kamera ylhäältä ja tien tasolta kulmissa ja liittymässä.
			_start_mopo()
			mopo_trip.mopo.position = mopo_trip.vaala.kmarket_door + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().process_frame
			_paper.toggle()
			for vw in [["_kartta.png", Vector2(820, -880), 1.6], ["_kartta_lahella.png", Vector2(815, -900), 3.0], ["_kartta_apteekki.png", Vector2(811, -700), 1.0]]:
				_paper._vcenter = vw[1]
				_paper._vzoom = vw[2]
				_paper._view.queue_redraw()
				_paper.queue_redraw()
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", vw[0]))
			_paper.toggle()
			var vcam := Camera3D.new()
			vcam.far = 3000.0
			add_child(vcam)
			var vh := func(x: float, z: float, up: float) -> Vector3:
				return mopo_trip.vaala.to_global(Vector3(x, mopo_trip.vaala.h(x, z) + up, z))
			for vw in [["_ylhaalta", vh.call(815.0, -900.0, 130.0), vh.call(815.0, -902.0, 0.0)],
					["_ymparyra", vh.call(752.0, -846.0, 5.0), vh.call(826.0, -900.0, 1.0)],
					["_tori", vh.call(838.0, -918.0, 9.0), vh.call(786.0, -934.0, 1.0)],
					["_matkakeskus", vh.call(812.0, -936.0, 2.5), vh.call(774.0, -925.6, 2.5)],
					["_matkakeskus_ylos", vh.call(780.0, -920.0, 80.0), vh.call(780.0, -922.0, 0.0)],
					["_zabuki", vh.call(790.0, -884.0, 2.2), vh.call(784.0, -904.8, 1.8)],
					["_zabuki_parkki", vh.call(766.0, -889.0, 4.0), vh.call(786.0, -898.0, 0.5)],
					["_zabuki_parkki_ylos", vh.call(790.0, -895.0, 75.0), vh.call(790.0, -897.0, 0.0)],
					["_torintie_liittyma", vh.call(826.0, -930.0, 5.0), vh.call(798.0, -935.0, 0.5)],
					["_asemalle", vh.call(840.0, -885.0, 6.0), vh.call(880.0, -830.0, 1.0)],
					["_kunnantalo", vh.call(785.0, -878.0, 2.5), vh.call(802.0, -854.0, 3.0)],
					["_kunnantalo_vino", vh.call(765.0, -880.0, 14.0), vh.call(803.0, -854.0, 2.0)],
					["_kunnantalo_ylos", vh.call(800.0, -860.0, 70.0), vh.call(800.0, -862.0, 0.0)],
					["_alikulku", vh.call(722.0, -730.0, 2.5), vh.call(752.0, -695.0, 3.0)],
					["_alikulku_sivu", vh.call(790.0, -740.0, 18.0), vh.call(750.0, -698.0, 0.0)],
					["_alikulku_alla", vh.call(748.0, -700.0, 1.8), vh.call(778.0, -664.0, 2.0)],
					["_alikulku_ylos", vh.call(752.0, -697.0, 70.0), vh.call(752.0, -699.0, 0.0)],
					["_alikulku_tie", vh.call(733.0, -717.0, 3.0), vh.call(762.0, -684.0, 0.0)],
					["_apteekki", vh.call(838.0, -588.0, 3.0), vh.call(806.0, -616.0, 2.0)],
					["_apteekki_ylos", vh.call(811.0, -610.0, 50.0), vh.call(811.0, -612.0, 0.0)],
					["_kauppatie", vh.call(836.0, -897.0, 4.0), vh.call(925.0, -962.0, 3.0)],
					["_kauppa", vh.call(897.0, -965.0, 3.0), vh.call(919.9, -933.8, 2.5)],
					["_kauppa_ylos", vh.call(915.0, -945.0, 90.0), vh.call(915.0, -947.0, 0.0)],
					["_kauppatie_loppu", vh.call(1000.0, -1030.0, 4.0), vh.call(900.0, -958.0, 3.0)],
					["_torintie", vh.call(818.0, -914.0, 4.0), vh.call(745.0, -1074.0, 4.0)],
					["_kirkko", vh.call(792.0, -975.0, 4.5), vh.call(750.5, -988.4, 5.0)],
					["_kirkko_edesta", vh.call(779.0, -1001.0, 2.0), vh.call(764.6, -995.0, 4.5)],
					["_kirkko_sivu", vh.call(752.0, -1018.0, 4.0), vh.call(750.5, -988.4, 5.0)],
					["_kirkko_hautausmaa", vh.call(738.0, -972.0, 5.0), vh.call(755.0, -980.0, 1.5)],
					["_kirkko_ylos", vh.call(755.0, -988.0, 70.0), vh.call(755.0, -990.0, 0.0)]]:
				vcam.look_at_from_position(vw[1], vw[2], Vector3.UP if vw[0] != "_ylhaalta" else Vector3(0, 0, -1))
				vcam.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", vw[0] + ".png"))
			get_tree().quit()
		"apteekki":
			# Vaalan apteekki: ulkokuva, sisälle, tiski ja valikko; ostot ilman reseptiä ja reseptillä.
			_start_mopo()
			var ak: Node3D = mopo_trip.vaala
			mopo_trip.mopo.position = ak.door_pos("apteekki") + Vector3(0, 0.6, 0)
			mopo_trip.mopo.speed = 0.0
			for i in 30:
				await get_tree().process_frame
			print("APTEEKKI ovi ", ak.door_pos("apteekki"), " vihje: ", mopo_trip.hint)
			var aocc := Camera3D.new()
			add_child(aocc)
			aocc.look_at_from_position(mopo_trip.to_global(ak.door_pos("apteekki") + Vector3(6, 3.0, 14)), mopo_trip.to_global(ak.door_pos("apteekki") + Vector3(0, 1.5, 0)))
			aocc.current = true
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ulko.png"))
			reseptit = 0
			money = 100.0
			clock_min = 10.0 * 60.0
			_enter_apteekki()
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_sisalla.png"))
			apteekki_int.walker.position = apteekki_int.spots.tiski[0]
			for i in 20:
				await get_tree().process_frame
			print("APTEEKKI tila ", state, " paikka ", apteekki_int.spot, " vihje ", apteekki_int.hint)
			_talk_open("apteekki", null, "Mitäs saisi olla?")
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_valikko.png"))
			print("APTEEKKI valinnat ", _talk_box._options.map(func(o): return "%s [%s]" % [o.text, o.enabled]))
			var ak1 := _on_apteekki("tramal")
			print("APTEEKKI tramal ilman reseptiä: ", ak1[0], " | ", ak1[1], " | rahaa ", money)
			var kipu0: float = tilat.value("kipu")
			var ak2 := _on_apteekki("panadol")
			print("APTEEKKI panadol reppuun: ", ak2[1], " | kipu %.2f (ei muutu ostaessa), laake %s, rahaa %.2f" % [tilat.value("kipu"), laake, money])
			use_item("panadol")
			print("APTEEKKI panadol otettu: kipu %.2f -> %.2f, laake %s" % [kipu0, tilat.value("kipu"), laake])
			reseptit = 3
			var ak3 := _on_apteekki("tramal")
			print("APTEEKKI tramal reseptillä: ", ak3[1], " | reseptit ", reseptit, ", rahaa %.2f, laake %s" % [money, laake])
			_on_apteekki("opiaatti")
			_on_apteekki("perv")
			use_item("opiaatti")
			print("APTEEKKI opiaatti: humala %.2f (pitää olla 1.00), laake %s" % [tilat.value("humala"), laake])
			clock_min = 10.0 * 60.0
			use_item("perv")
			_stat_effects()
			print("APTEEKKI perv: jalan x%.2f, mopo x%.2f, päättyy %.0f (nyt %.0f)" % [walker_out.speed_mult, mopo_trip.mopo.boost, perv_until, day * 1440.0 + clock_min])
			clock_min += PERV_MIN + 1.0
			_stat_effects()
			print("APTEEKKI perv loppui: jalan x%.2f, mopo x%.2f" % [walker_out.speed_mult, mopo_trip.mopo.boost])
			reseptit = 1
			asema_katkot["vaala"] = 1
			_take_cache("vaala")
			print("APTEEKKI kätkön jälkeen reseptit ", reseptit, ", viesti: ", _msg.text)
			# Jatkaminen: oksikodoni + Burana, pervitiini + Panadol; teho puolittuu, annokset tuplaantuvat.
			laake = {"opiaatti": 1, "burana": 2, "perv": 1, "panadol": 2}
			_jatka_laake("opiaatti")
			_jatka_laake("perv")
			print("APTEEKKI jatkettu: ", laake)
			_jatka_laake("opiaatti~1")
			print("APTEEKKI jatkettu uudestaan: ", laake)
			tilat.add("humala", -1.0)
			var hum0: float = tilat.value("humala")
			_take_laake("opiaatti~2")
			print("APTEEKKI jatkettu opiaatti~2: humala %.2f -> %.2f (odotus +0.25)" % [hum0, tilat.value("humala")])
			clock_min = 10.0 * 60.0
			perv_until = -1.0
			_take_laake("perv~1")
			print("APTEEKKI jatkettu perv~1: kerroin %.2f (odotus 1.25)" % perv_mult)
			print("APTEEKKI T-valikon jatkorivit: ", _laake_keys().filter(func(k): return laake.get(k, 0) > 0))
			# Teinikauppa: jatkamaton ja kahdesti jatkettu myydään samaan hintaan, tappelun päätökset molempiin suuntiin.
			laake = {"opiaatti": 1, "opiaatti~2": 1, "perv~3": 1}
			money = 0.0
			_talk_who = "mopopojat"
			print("APTEEKKI teinivalinnat ", _talk_options("mopopojat").filter(func(o): return o.id.begins_with("myy_")).map(func(o): return o.text))
			_teini_myy("opiaatti", 0.99)
			_teini_myy("opiaatti~2", 0.99)
			print("APTEEKKI teinimyynti: rahaa %.2f (odotus 498.00), laake %s" % [money, laake])
			_fight_prev = _vaala_state
			laake = {"opiaatti": 2, "perv~3": 1}
			money = 120.0
			state = "fight"
			_teini_fight_end(false, 0, 0)
			print("APTEEKKI teini ryösti: rahaa %.2f laake %s (odotus 0 ja tyhjä)" % [money, laake])
			laake = {"perv~3": 1}
			money = 50.0
			state = "fight"
			_teini_fight_end(true, 0, 0)
			print("APTEEKKI teini hävisi: rahaa %.2f laake %s (odotus 50 ja perv~3)" % [money, laake])
			# Klaffipöytä ja reseptit: muotojen tunnistus, jatkeet (sokeri, turbohiiva), kuvat pöydästä ja reseptikirjasta.
			klaffipoyta = true
			craft_known = {}
			laake = {"opiaatti": 2, "perv": 2, "burana": 1, "panadol": 1, "panacod": 1}
			has_sugar = true
			has_turbo = true
			var gr := func(a: Array) -> Array:
				var c := ["", "", "", "", "", "", "", "", ""]
				for e in a:
					c[e[0]] = e[1]
				return c
			print("KLAFFI muodot: pysty %s | vaaka %s | vaaka peilattu %s | vino %s | vastavino %s | vääräkuvio %s | väärä jatke %s" % [
				Reseptit.find(gr.call([[1, "opiaatti"], [4, "burana"]]), 4).get("id"), Reseptit.find(gr.call([[3, "perv"], [4, "panadol"]]), 4).get("id"),
				Reseptit.find(gr.call([[5, "perv"], [4, "panadol"]]), 4).get("id"), Reseptit.find(gr.call([[0, "perv"], [4, "sokeri"]]), 4).get("id"),
				Reseptit.find(gr.call([[1, "turbohiiva"], [3, "opiaatti"]]), 4).get("id"), Reseptit.find(gr.call([[0, "opiaatti"], [1, "burana"]]), 4).get("id"),
				Reseptit.find(gr.call([[1, "opiaatti"], [4, "panadol"]]), 4).get("id")])
			_craft_learn()
			print("KLAFFI opitut ", craft_known.keys(), " (odotus: kaikki neljä)")
			print("KLAFFI sokeri: ", _jatka_laake("perv", "perv_sokeri"), " laake ", laake, " sokeri ", has_sugar)
			print("KLAFFI turbo: ", _jatka_laake("opiaatti", "oksi_turbo"), " laake ", laake, " turbo ", has_turbo)
			print("KLAFFI liian monta jatkoa: '", _jatka_laake("perv~3", "perv_sokeri"), "'")
			if _talk_box.is_open():
				_talk_box.close()
			if _journal.visible:
				_journal.toggle()
			laake["burana"] = 1
			_start_klaffipoyta()
			for i in 10:
				await get_tree().process_frame
			_klaffi_game.set("_cells", ["", "opiaatti", "", "", "burana", "", "", "", ""])
			_klaffi_game.set("_held", "perv")
			_klaffi_game.set("mouse_fixed", Vector2(900, 300))
			for i in 6:
				await get_tree().process_frame
			print("KLAFFI ruudukko ", _klaffi_game.get("_cells"), " osuma ", _klaffi_game.call("_match"))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_klaffipoyta.png"))
			_klaffi_game._close()
			for i in 4:
				await get_tree().process_frame
			_journal.open_at("reppu")
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_reppu.png"))
			_journal.toggle()
			var kp: Node3D = ak.klaffi_prop
			var kd: Dictionary = ak.doors.filter(func(d): return d.id == "klaffipoyta")[0]
			var kcam := Camera3D.new()
			add_child(kcam)
			kcam.current = true
			kcam.look_at_from_position(ak.to_global(kd.pos + kd.out * 2.2 + Vector3(0.0, 1.6, 0.0)), ak.to_global(kp.position + Vector3(0, 0.6, 0)))
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_klaffi_prop.png"))
			klaffipoyta = false
			_klaffi_sync()
			print("KLAFFI prop näkyy ennen poimintaa: ", kp.visible, " ovi ", kd.pos)
			_klaffi_found()
			print("KLAFFI prop näkyy poimittuna: ", kp.visible)
			# Teinin kiinnijäämisriski: huonoinkaan ei ole varma (roll 0.95 < 0.9 ei, mutta 0.5 < 0.9 kyllä).
			print("KLAFFI riskit ", TEINI_KIINNI, " (suurin < 1: ", TEINI_KIINNI.max() < 1.0, ")")
			# Takaovi: kuva kiinni, koputus (luukku auki), valikko, ostot x10 ilman reseptiä.
			var tp: Vector3 = ak.door_pos("apteekki_taka")
			var tdir: Vector3 = ak.doors.filter(func(d): return d.id == "apteekki_taka")[0].out
			var tcam := Camera3D.new()
			add_child(tcam)
			tcam.current = true
			var tlook := func() -> void:
				tcam.look_at_from_position(ak.to_global(tp + tdir * 3.2 + Vector3(0.6, 2.0, 0)), ak.to_global(ak.apteekki_back.global_position - ak.global_position + Vector3(0, 1.5, 0)))
			state = _vaala_state
			tlook.call()
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_taka_kiinni.png"))
			reseptit = 0
			money = 500.0
			laake.clear()
			_apteekki_taka()
			tcam.look_at_from_position(ak.to_global(tp + tdir * 1.3 + Vector3(0, 1.8, 0)), ak.apteekki_back.global_position + Vector3(0, 1.6, 0))
			for i in 60:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_taka_auki.png"))
			print("APTEEKKI taka valinnat ", _talk_box._options.map(func(o): return "%s [%s]" % [o.text, o.enabled]))
			var t1 := _on_apteekki("opiaatti", true)
			var t2 := _on_apteekki("perv", true)
			print("APTEEKKI taka ostot: ", t1[1], " | ", t2[1], " | laake ", laake, " (rahaa pitää olla %.2f)" % (500.0 - 249.0 - 199.0))
			print("APTEEKKI panacod ilman reseptiä: ", _on_apteekki("panacod")[1])
			get_tree().quit()
		"mokkikauppa":
			# K-Market Tervaportti Vaalassa: mopo oven eteen (vihje), kauppaan, Alkon hylly, ulos ja takaisin mopolle.
			_start_mopo()
			var vk: Node3D = mopo_trip.vaala
			var mpk: CharacterBody3D = mopo_trip.mopo
			mpk.position = vk.kmarket_door + Vector3(0, 0.6, 0)
			mpk.speed = 0.0
			for i in 30:
				await get_tree().process_frame
			print("VAALAKAUPPA ovi ", vk.kmarket_door, " automaatti ", vk.atm_pos, " vihje: ", mopo_trip.hint)
			var occ := Camera3D.new()
			add_child(occ)
			occ.look_at_from_position(mopo_trip.to_global(vk.kmarket_door + vk.kmarket_out * 14.0 + Vector3(0, 5, 0)),
				mopo_trip.to_global(vk.kmarket_door))
			occ.current = true
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ulko.png"))
			_enter_vaala_shop()
			interior.walker.position = ShopInterior.ALKO_SPOT
			interior.walker.rotation.y = PI / 2.0
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_alko.png"))
			print("VAALAKAUPPA alkon vihje: ", interior.hint)
			interior.cart["viina0"] = ShopInterior.ALKO[1]
			interior.has_beer = true
			interior.has_paid = true
			var pullot0 := viina_pullot
			interior.exited.emit(true)
			for i in 10:
				await get_tree().process_frame
			print("VAALAKAUPPA ulos: tila %s, pulloja %d -> %d, kaljoja %d, mopo aktiivinen %s" % [state, pullot0, viina_pullot,
				beers, mopo_trip.active])
			# Juoksukaljat: rahat loppu, kuutonen ja pullo ovesta maksamatta.
			money = 1.0
			_enter_vaala_shop()
			interior.has_beer = true
			interior.cart["viina0"] = ShopInterior.ALKO[1]
			interior.cart["makkara"] = 3.0
			interior.walker.position = ShopInterior.DOOR
			Input.action_press("interact")
			for i in 3:
				await get_tree().process_frame
			Input.action_release("interact")
			for i in 10:
				await get_tree().process_frame
			print("VAALAKAUPPA juoksukaljat: tila %s, raha %.2f, pulloja %d, kaljoja %d, makkara %s, viesti '%s'" % [state, money,
				viina_pullot, beers, has_sausage, _msg.text.replace("\n", " | ")])
		"mokkivaalakesk":
			# Vaalan keskusta Siitarin ympäriltä: _y ylhäältä, _n/_e/_s/_w 45 m päästä viistosti, _tie Vaalantieltä,
			# _ovi Siitarin ovelta ja _kauppa K-Marketin edestä (automaatti).
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 62.0
			add_child(oc)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(mopo_trip.to_global(from), mopo_trip.to_global(to))
				oc.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var sc := Vector3(vl.siitari.x, vl.siitari_door.y, vl.siitari.y)
			await snap.call("_y.png", sc + Vector3(0, 140, 60), sc)
			for d in [["_n", Vector3(0, 0, -1)], ["_e", Vector3(1, 0, 0)], ["_s", Vector3(0, 0, 1)], ["_w", Vector3(-1, 0, 0)]]:
				await snap.call(d[0] + ".png", sc + d[1] * 45.0 + Vector3(0, 18, 0), sc + Vector3(0, 2, 0))
			var ni: int = vl.nearest(sc)[0]
			await snap.call("_tie.png", vl.road_pos(ni - 15) + Vector3(0, 1.7, 0), vl.road_pos(ni + 5) + Vector3(0, 1.5, 0))
			await snap.call("_tie2.png", vl.road_pos(ni + 15) + Vector3(0, 1.7, 0), vl.road_pos(ni - 5) + Vector3(0, 1.5, 0))
			var so: Vector3 = Vector3(sin(vl.siitari_yaw), 0, cos(vl.siitari_yaw))
			await snap.call("_ovi.png", vl.siitari_door + so * 14.0 + Vector3(0, 2.5, 0), vl.siitari_door + Vector3(0, 1.5, 0))
			if vl.kmarket_door != Vector3.ZERO:
				await snap.call("_kauppa.png", vl.kmarket_door + vl.kmarket_out * 16.0 + Vector3(0, 4, 0), vl.kmarket_door)
				await snap.call("_otto.png", vl.atm_pos + vl.kmarket_face * 3.0 + Vector3(0, 1.6, 0), vl.atm_pos + Vector3(0, 1.3, 0) - vl.kmarket_face * 1.2)
				await snap.call("_otto_kaukaa.png", (vl.atm_pos + vl.kmarket_door) / 2.0 + vl.kmarket_face * 22.0 + Vector3(0, 4.0, 0), (vl.atm_pos + vl.kmarket_door) / 2.0 + Vector3(0, 1.0, 0))
				await snap.call("_valilla.png", vl.kmarket_door + Vector3(0, 30, 0) + (sc - vl.kmarket_door) * -0.3,
					(sc + vl.kmarket_door) / 2.0)
			print("VAALAKESK siitari %s kauppa %s automaatti %s, väli %.0f m" % [sc, vl.kmarket_door, vl.atm_pos,
				Vector2(sc.x - vl.kmarket_door.x, sc.z - vl.kmarket_door.z).length()])
			get_tree().quit()
		"mokkiperf":
			# Suorituskyky mökillä: pelaajan kamera 5 kohdassa (piha, Salmisen ranta, Ranta-Rosvo, laavu, laituri).
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			_toggle_mount()
			_msg.text = ""
			_note.visible = false
			var tot := 0.0
			var spots := [["piha", mokki.porch_pos(3.0)], ["ranta", mokki.to_global(mokki.beach_pos)], ["rosvo", mokki.to_global(mokki.rosvo_pos)],
				["laavu", mokki.to_global(mokki.laavu_fire)], ["laituri", mokki.to_global(mokki.north_dock)]]
			for sp in spots:
				walker_out.global_position = sp[1] + Vector3(0, 0.5, 0)
				for f in 40:
					await get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				for f in 60:
					await get_tree().process_frame
				var fps := 60.0 / ((Time.get_ticks_usec() - t0) / 1e6)
				tot += fps
				print("PERF %s: %.0f fps, piirtoja %d, kolmioita %dk" % [sp[0], fps,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			print("PERF keskiarvo %.0f fps" % (tot / spots.size()))
			get_tree().quit()
		"mokkivaalaperf":
			# Suorituskyky Vaalan reitillä: kamera mopon takana 8 kohdassa, FPS (ilman vsynciä), piirtokutsut ja kolmiot.
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			_msg.text = ""
			var tot := 0.0
			var n_rd: int = vl.road.size()
			for k in 8:
				var i: int = clampi(int(float(k) / 7.0 * (n_rd - 20)) + 10, 5, n_rd - 6)
				var d: Vector3 = vl.road_dir(i)
				mp.position = vl.road_pos(i) + Vector3(0, 0.6, 0)
				mp.rotation.y = atan2(-d.x, -d.z)
				mp.speed = 0.0
				for f in 40:
					await get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				for f in 60:
					await get_tree().process_frame
				var fps := 60.0 / ((Time.get_ticks_usec() - t0) / 1e6)
				tot += fps
				print("PERF %d näyte %d %s: %.0f fps, piirtoja %d, kolmioita %dk" % [k, i, vl.road_names[i], fps,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % k))
			print("PERF keskiarvo %.0f fps" % (tot / 8.0))
			# Erittely: kunkin metsätason ja varjojen osuus kolmioista ja piirroista samassa kohdassa.
			var measure := func(tag: String) -> void:
				for f in 30:
					await get_tree().process_frame
				print("PERF %s: piirtoja %d, kolmioita %dk" % [tag,
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
					Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
			var i0: int = n_rd / 3
			var d0: Vector3 = vl.road_dir(i0)
			mp.position = vl.road_pos(i0) + Vector3(0, 0.6, 0)
			mp.rotation.y = atan2(-d0.x, -d0.z)
			for f in 120:
				await get_tree().process_frame
			var fr: Node3D = null
			for c in vl.get_children():
				if c is Node3D and c.get_script() == load("res://scripts/forest.gd"):
					fr = c
			var lvl := {}
			for k in fr._built:
				var arr: Array = fr._built[k]
				for ii in arr.size():
					lvl[arr[ii]] = "lähi" if ii % 2 == 0 else "keski"
			for c in fr.get_children():
				if c is MultiMeshInstance3D and not lvl.has(c):
					lvl[c] = "kauko"
			await measure.call("kaikki")
			for t in ["lähi", "keski", "kauko"]:
				for c in lvl:
					c.visible = lvl[c] != t
				await measure.call("ilman tasoa " + t)
				for c in lvl:
					c.visible = true
			fr.visible = false
			await measure.call("ilman metsää")
			_sun.shadow_enabled = false
			await measure.call("ilman metsää ja varjoja")
			fr.visible = true
			await measure.call("metsä ilman varjoja")
		"mokkialikulku":
			# Radan alikulku: metsä piiloon, ylhäältä, sivulta ja ajajan silmin, sekä maan korkeus tien poikki.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			_note.visible = false
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			for c in vl.get_children():
				if c is Node3D and c.get_script() == load("res://scripts/forest.gd"):
					c.visible = false
			var oc := Camera3D.new()
			oc.far = 3000.0
			add_child(oc)
			var g := func(v: Vector3) -> Vector3: return mopo_trip.to_global(v)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(g.call(from), g.call(to), Vector3.FORWARD if from.x == to.x and from.z == to.z else Vector3.UP)
				oc.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var ui: int = vl.underpass_i
			var up: Vector3 = vl.road_pos(ui)
			var ud: Vector3 = vl.road_dir(ui)
			var ur := ud.cross(Vector3.UP)
			for x in [-12.0, -8.0, -5.0, -3.0, 0.0, 3.0, 5.0, 8.0, 12.0]:
				var q: Vector3 = up + ur * x
				print("ALI poikki %+.0f m: maa %.2f (tie %.2f)" % [x, vl.h(q.x, q.z), up.y])
			await snap.call("_ylha.png", up + Vector3(0, 45, 0), up)
			await snap.call("_sivu.png", up + ur * 30.0 + Vector3(0, 8, 0), up + Vector3(0, 2, 0))
			await snap.call("_tulo.png", vl.road_pos(ui - 20) + Vector3(0, 1.8, 0), up + Vector3(0, 2.0, 0))
			await snap.call("_lahto.png", vl.road_pos(ui + 20) + Vector3(0, 1.8, 0), up + Vector3(0, 2.0, 0))
			await snap.call("_ali.png", vl.road_pos(ui - 3) + Vector3(0, 1.5, 0), vl.road_pos(ui + 6) + Vector3(0, 1.5, 0))
		"mokkitori":
			# Vaalan tori (Zabuki, Gasthaus) ylhäältä ja viistosti, sekä ovivihjeet jalan.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			var oc := Camera3D.new()
			oc.far = 3000.0
			add_child(oc)
			var g := func(v: Vector3) -> Vector3: return mopo_trip.to_global(v)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(g.call(from), g.call(to), Vector3.FORWARD if from.x == to.x and from.z == to.z else Vector3.UP)
				oc.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var tc := Vector3(vl._tori_c.x, 0, vl._tori_c.y)
			tc.y = vl.h(tc.x, tc.z)
			var sc := Vector3(vl.siitari.x, 0, vl.siitari.y)
			sc.y = vl.h(sc.x, sc.z)
			await snap.call("_siitari_tori.png", sc + (sc - tc).normalized() * 45.0 + Vector3(0, 28, 0), (sc + tc) / 2.0)
			await snap.call("_tie_tori.png", vl.road_pos(vl.nearest(sc)[0] - 25) + Vector3(0, 1.8, 0), tc + Vector3(0, 1.0, 0))
			await snap.call("_tori_ylh.png", tc + Vector3(0, 90, 0), tc)
			await snap.call("_tori_viisto.png", tc + Vector3(-35, 22, 30), tc)
			for d in vl.doors:
				var dp: Vector3 = d.pos
				var out: Vector3 = d.out
				await snap.call("_ovi_%s.png" % d.id, dp + out * 14.0 + Vector3(0, 5, 0), dp + Vector3(0, 1.5, 0))
				mopo_trip.mopo.position = dp + Vector3(0, 0.6, 0)
				mopo_trip.mopo.speed = 0.0
				for i in 6:
					await get_tree().physics_frame
				print("TORI ovi %s %s vihje: '%s'" % [d.id, dp, mopo_trip.hint])
			money = 40.0
			var n0: float = tilat.value("nalka")
			_on_vaala_door("zabuki")
			print("TORI zabuki auki %s valinnat %s" % [_talk_box.is_open(), str(_talk_box._options.map(func(o): return o.text))])
			_test_talk(["osta_tupla", "osta_tuoppi"])
			print("TORI zabuki: rahaa %.2f, nälkä %.2f -> %.2f" % [money, n0, tilat.value("nalka")])
			_on_vaala_door("kmarket")
			print("TORI kmarket: tila %s, alko %s" % [state, interior._alko.visible])
			interior.walker.position = ShopInterior.ENTRY
			_on_vaala_shop_exited(false)
			print("TORI kaupasta ulos: tila %s" % state)
			var d0 := day
			_on_vaala_door("gasthaus")
			_test_talk(["yo"])
			for i in 10:
				await get_tree().process_frame
			print("TORI gasthaus: päivä %d -> %d, rahaa %.2f, vaalassa %s, kohde %s, mopo %s (ovi %s)" % [d0, day, money, _in_vaala,
				mopo_trip.target, mopo_trip.mopo.position, vl.door_pos("gasthaus")])
			await snap.call("_aamu.png", mopo_trip.mopo.position + Vector3(0, 3, 6), mopo_trip.mopo.position)
		"mokkivaala":
			# Vaalan kohteet kuviksi (_ali1 alikulku lähestyttäessä, _ali2 sivulta, _ali3 mopo alikulussa, _ris
			# Vuolijoentien risteys, _kesk keskusta ylhäältä, _kirkko, _asema, _talot omakotitaloja läheltä).
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 62.0
			add_child(oc)
			var g := func(v: Vector3) -> Vector3: return mopo_trip.to_global(v)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(g.call(from), g.call(to))
				oc.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			for car in mopo_trip._cars:  # kuvat ilman liikennettä
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var ui: int = vl.underpass_i
			var up: Vector3 = vl.road_pos(ui)
			var ud: Vector3 = vl.road_dir(ui)
			var ur := ud.cross(Vector3.UP)
			await snap.call("_ali1.png", vl.road_pos(ui - 25) + Vector3(0, 2.2, 0) + ur * 1.6, up + Vector3(0, 2.5, 0))
			await snap.call("_ali5.png", vl.road_pos(ui + 25) + Vector3(0, 2.2, 0) - ur * 1.6, up + Vector3(0, 2.5, 0))
			await snap.call("_ali2.png", up + ur * 40.0 - ud * 25.0 + Vector3(0, 14, 0), up + Vector3(0, 2, 0))
			await snap.call("_ali4.png", up + Vector3(0, 3.0, 0) - ud * 0.5, up + ud * 0.5)
			mp.position = vl.road_pos(ui - 4) + Vector3(0, 0.6, 0) + ur * 1.6
			mp.rotation.y = atan2(-ud.x, -ud.z)
			mp.speed = 8.0
			for i in 40:
				await get_tree().physics_frame
			print("VAALA alikulussa: y %.2f tie %.2f, nopeus %.1f, näyte %d (alikulku %d)" % [mp.position.y, vl.h(mp.position.x, mp.position.z),
				mp.speed * 3.6, vl.nearest(mp.position)[0], ui])
			mp.activate_camera()
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ali3.png"))
			# Oulujoen silta: sivulta, ylhäältä ja ajajan silmin molempiin suuntiin.
			var br: Array = vl.data.bridges[vl.data.bridges.size() - 1]
			var bm: Vector3 = (vl.road_pos(br[0]) + vl.road_pos(br[1])) / 2.0
			var bdir: Vector3 = vl.road_dir((br[0] + br[1]) / 2)
			var bn := bdir.cross(Vector3.UP)
			await snap.call("_silta_sivu.png", bm + bn * 70.0 + Vector3(0, 6, 0), bm)
			await snap.call("_silta_ylha.png", bm + Vector3(0, 90, 1), bm)
			await snap.call("_silta_tulo.png", vl.road_pos(br[0] - 30) + Vector3(0, 1.8, 0) + vl.road_dir(br[0] - 30).cross(Vector3.UP) * 1.6, vl.road_pos(br[0] + 10) + Vector3(0, 1.6, 0))
			await snap.call("_silta_paalla.png", vl.road_pos(br[0] + 4) + Vector3(0, 1.8, 0), vl.road_pos(br[1]) + Vector3(0, 1.5, 0))
			await snap.call("_jarvi.png", bm + Vector3(-60, 40, 60), bm + Vector3(-900, 0, -1200))
			var js: int = vl.data.signs[2].i
			await snap.call("_ris.png", vl.road_pos(js - 30) + Vector3(0, 30, 0), vl.road_pos(js + 5))
			var sc := Vector3(vl.siitari.x, vl.siitari_door.y, vl.siitari.y)
			await snap.call("_kesk.png", sc + Vector3(-160, 120, 160), sc + Vector3(40, 0, -40))
			for bd in vl.data.buildings:
				var nm: String = bd.name
				if nm.contains("kirkko") or bd.type == "train_station":
					var c := Vector2.ZERO
					for q in bd.pts:
						c += Vector2(q[0], q[1])
					c /= bd.pts.size()
					var cy: float = vl.h(c.x, c.y)
					await snap.call("_kirkko.png" if nm.contains("kirkko") else "_asema.png", Vector3(c.x + 35, cy + 14, c.y + 35), Vector3(c.x, cy + 6, c.y))
			var shots_done := {}
			for bd in vl.data.buildings:
				var key: String = bd.kind if bd.kind != "big" else "big%d" % (absi(int(bd.id)) % 3)
				if shots_done.has(key) or key == "shed" or bd.name != "":
					continue
				shots_done[key] = true
				var c := Vector2.ZERO
				for q in bd.pts:
					c += Vector2(q[0], q[1])
				c /= bd.pts.size()
				var cy: float = vl.h(c.x, c.y)
				await snap.call("_lahi_%s.png" % key, Vector3(c.x + 9, cy + 4, c.y + 9), Vector3(c.x, cy + 2.5, c.y))
			var hi: int = vl.nearest(sc)[0] - 60
			await snap.call("_talot.png", vl.road_pos(hi) + Vector3(0, 3, 0), vl.road_pos(hi + 20) + Vector3(0, 2, 0))
			get_tree().quit()
		"mokkimopo_koko":
			# Koko reitti mökiltä Siitariin täysillä oikealla kaistalla (ilman liikennettä): pysähdykset ja seinäosumat.
			tilat.add("humala", -1.0)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var crashes := [0]
			mopo_trip.crashed.connect(func(r: String) -> void:
				crashes[0] += 1
				print("KOKO kumoon (%s) näyte %d" % [r, vl.nearest(mp.position)[0]]))
			var si := 12
			var d: Vector3 = vl.road_dir(si)
			mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0) + d.cross(Vector3.UP) * 1.6
			mp.rotation.y = atan2(-d.x, -d.z)
			Input.action_press("forward")
			var last := si
			var slow := 0
			var walls := {}
			var t0 := Time.get_ticks_msec()
			for i in 60 * 400:
				await get_tree().physics_frame
				var ni: Array = vl.nearest(mp.position)
				if ni[0] >= 0:
					last = maxi(last, ni[0])
				var lane: Vector3 = vl.road_pos(mini(last + 3, vl.road.size() - 1)) + vl.road_dir(mini(last + 3, vl.road.size() - 1)).cross(Vector3.UP) * 1.6
				var want := Vector3(lane.x - mp.position.x, 0, lane.z - mp.position.z)
				var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
				Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
				Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				if mp.is_on_wall():
					walls[last] = true
				slow = slow + 1 if absf(mp.speed) < 0.6 else 0
				if slow == 60:
					print("KOKO pysähtyi näytteellä %d (%s), y %.2f tie %.2f" % [last, vl.road_names[last], mp.position.y, vl.road_pos(last).y])
				if i % 600 == 0 or (slow > 0 and slow % 30 == 0):
					print("KOKO %3d s: näyte %d/%d, %.1f km/h, tiestä %.1f m, ajettava %s, reuna %.2f, paikka %s" % [i / 60, last,
						vl.road.size(), mp.speed * 3.6, ni[1], vl.drivable(mp.position.x, mp.position.z), mp._curb, mp.position])
				if last >= vl.road.size() - 30 or slow > 300:
					break
			Input.action_release("forward")
			Input.action_release("left")
			Input.action_release("right")
			print("KOKO loppu: näyte %d/%d, aika %.0f s, seinäosumat näytteillä %s, kaatumisia %d" % [last, vl.road.size(),
				(Time.get_ticks_msec() - t0) / 1000.0, str(walls.keys()), crashes[0]])
		"mokkireitti":
			# Reitti ajajan silmin 60 näytteen välein (lappu ja liikenne piilossa): _r<näyte>.png ja vastasuuntaan _p<näyte>.png.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			_msg.text = ""
			_note.visible = false
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			mp.process_mode = Node.PROCESS_MODE_DISABLED
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 70.0
			add_child(oc)
			var step: int = 60
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--step="):
					step = int(arg.substr(7))
			for si in range(10, vl.road.size() - 5, step):
				for back in [false, true]:
					var d: Vector3 = vl.road_dir(si) * (-1.0 if back else 1.0)
					var eye: Vector3 = vl.road_pos(si) + d.cross(Vector3.UP) * 1.6 + Vector3(0, 1.9, 0)
					oc.look_at_from_position(mopo_trip.to_global(eye), mopo_trip.to_global(eye + d * 20.0 - Vector3(0, 1.2, 0)))
					oc.current = true
					for i in 12:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s%03d.png" % ["p" if back else "r", si]))
			get_tree().quit()
		"mokkiratasilta":
			# Oulujoen ratasilta (teräsristikko): joen pinnasta, tiesillalta, ylhäältä ja kiskoilta.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			_note.visible = false
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 60.0
			add_child(oc)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(mopo_trip.to_global(from), mopo_trip.to_global(to))
				oc.current = true
				for i in 15:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var c := Vector3(610, 130.2, -704)
			await snap.call("_joki.png", c + Vector3(-25, -6.5, 55), c + Vector3(0, 2, 0))
			await snap.call("_joki2.png", c + Vector3(30, -6.0, 60), c + Vector3(-5, 2, 0))
			await snap.call("_tiesilta.png", Vector3(560, 133, -738), c + Vector3(0, 2, 0))
			await snap.call("_ylha.png", c + Vector3(0, 70, 30), c)
			await snap.call("_kiskot.png", Vector3(545, 132.5, -686.5), c + Vector3(0, 2.5, 0))
			get_tree().quit()
		"mokkijuna":
			# Juna Oulujoen ratasillalla ja radan alikulun yli: kamera paikallaan, juna liikkeelle heti, kuvat 1 s välein.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			_note.visible = false
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 60.0
			add_child(oc)
			var tr: Node3D = vl.train
			print("JUNA reitti %d pistettä, pituus %.0f m" % [tr.path.size(), tr._length])
			var ui: int = vl.underpass_i
			var ue: Vector3 = vl.road_pos(ui - 28) + Vector3(0, 1.8, 0)
			for view in [["_silta", Vector3(612, 125.5, -670), Vector3(608, 131, -704), 0], ["_alikulku", ue, vl.road_pos(ui) + Vector3(0, 4.5, 0), 1]]:
				oc.look_at_from_position(mopo_trip.to_global(view[1]), mopo_trip.to_global(view[2]))
				oc.current = true
				tr.spawn_now(view[3] == 0, view[3])
				var shots := 0
				for i in 60 * 70:
					await get_tree().process_frame
					var loco: Node3D = tr._units[0][0] if not tr._units.is_empty() else null
					if loco == null:
						break
					if loco.visible and (loco.position as Vector3).distance_to(view[2]) < 45.0 and i % 50 == 0 and shots < 4:
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(path.replace(".png", "%s%d.png" % [view[0], shots]))
						shots += 1
					if shots >= 4:
						break
				print("JUNA %s: kuvia %d, keula %.0f m" % [view[0], shots, tr._s])
			get_tree().quit()
		"mokkikaatuminen":
			# Mopo kumoon aseman ajotiellä (kaukana päätiestä): nousee ajetulle tielle, ei Paapelin päähän.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var acc: Array = []
			for r in vl.data.side_roads:
				if r.get("name", "") == "Aseman piha":
					acc = r.pts
			var a := Vector3(acc[0][0], 0, acc[0][1])
			var b := Vector3(acc[1][0], 0, acc[1][1])
			var dir := (b - a).normalized()
			mp.position = a + dir * 8.0 + Vector3(0, vl.h(a.x, a.z) + 0.6, 0)
			mp.rotation.y = atan2(-dir.x, -dir.z)
			Input.action_press("forward", 0.6)
			for i in 150:
				await get_tree().physics_frame
			Input.action_release("forward")
			var at := mp.position
			mopo_trip._on_crash("ditch")
			for i in 60 * 4:
				await get_tree().process_frame
			var sd: Vector3 = vl.station_door
			print("KAATUMINEN kumoon %s, ylös %s (siirtymä %.1f m), asemalle %.0f m, Paapelin päähän %.0f m, pystyssä %s, ohjaus %s" % [at, mp.position,
				Vector2(mp.position.x - at.x, mp.position.z - at.z).length(), Vector2(mp.position.x - sd.x, mp.position.z - sd.z).length(),
				mp.position.distance_to(vl.road_pos(3)), not mp.fallen, mp.controls_enabled])
			get_tree().quit()
		"mokkiasema":
			# Vaalan asema ja liikenneympyrä: kuvat ympyrästä, asemasta ja laiturilta sekä mopolla ympyrästä asemalle.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_msg.text = ""
			_note.visible = false
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var oc := Camera3D.new()
			oc.far = 3000.0
			oc.fov = 60.0
			add_child(oc)
			var snap := func(name: String, from: Vector3, to: Vector3) -> void:
				oc.look_at_from_position(mopo_trip.to_global(from), mopo_trip.to_global(to))
				oc.current = true
				for i in 15:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var ast: Dictionary = vl.data.keskusta.asema
			var rc := Vector3(ast.roundabout.c[0], 0, ast.roundabout.c[1])
			rc.y = vl.h(rc.x, rc.z)
			var sd: Vector3 = vl.station_door
			await snap.call("_ympyra.png", rc + Vector3(0, 45, 20), rc)
			await snap.call("_ylha.png", sd + Vector3(30, 70, 10), sd + Vector3(30, 0, 0))
			await snap.call("_ovi.png", sd + Vector3(ast.out[0], 0, ast.out[1]) * 18.0 + Vector3(0, 3, 4), sd + Vector3(0, 2, 0))
			var pc := Vector3.ZERO
			for q in ast.platform:
				pc += Vector3(q[0], 0, q[1])
			pc /= float(ast.platform.size())
			pc.y = vl.h(pc.x, pc.z)
			await snap.call("_laituri.png", pc + Vector3(ast.along[0], 0, ast.along[1]) * 30.0 + Vector3(0, 2.5, 0), pc + Vector3(0, 2, 0))
			var tg: Vector3 = vl.station_door
			var mp: CharacterBody3D = mopo_trip.mopo
			var si: int = vl.road.size() - 40
			var d: Vector3 = vl.road_dir(si)
			mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0) + d.cross(Vector3.UP) * 1.6
			mp.rotation.y = atan2(-d.x, -d.z)
			mp.activate_camera()
			# Reitti: ympyrän länsilaita ja aseman ajotie (Aseman piha) ympyrästä ovelle.
			var goals: Array = [rc + (vl.road_pos(si) - rc).normalized() * 9.0]
			var chain: Array = []
			var at2 := Vector2(rc.x, rc.z)
			var used := {}
			for step in 10:
				var best_r = null
				var best_d := 25.0
				var rev := false
				for r in vl.data.side_roads:
					if not (r.get("name", "") in ["Ratatie", "Asematie"]) or used.has(r):
						continue
					var a2 := Vector2(r.pts[0][0], r.pts[0][1])
					var b2 := Vector2(r.pts[-1][0], r.pts[-1][1])
					for e in 2:
						var d2 := (a2 if e == 0 else b2).distance_to(at2)
						if d2 < best_d:
							best_d = d2
							best_r = r
							rev = e == 1
				if best_r == null:
					break
				used[best_r] = true
				var rp: Array = best_r.pts.duplicate()
				if rev:
					rp.reverse()
				chain.append_array(rp)
				at2 = Vector2(rp[-1][0], rp[-1][1])
			var acc_start := Vector2.ZERO
			for r in vl.data.side_roads:
				if r.get("name", "") == "Aseman piha":
					acc_start = Vector2(r.pts[0][0], r.pts[0][1])
					var kmin := 0
					for k in chain.size():
						if Vector2(chain[k][0], chain[k][1]).distance_to(acc_start) < Vector2(chain[kmin][0], chain[kmin][1]).distance_to(acc_start):
							kmin = k
					for k in range(0, kmin + 1, 2) if not chain.is_empty() else []:  # Ratatie poistui suorien teiden myötä
						goals.append(Vector3(chain[k][0], 0, chain[k][1]))
					for q in r.pts:
						goals.append(Vector3(q[0], 0, q[1]))
			print("ASEMA reitillä %d tavoitetta, Ratatietä %d pistettä" % [goals.size(), chain.size()])
			var gi := 0
			# --nopeus: täysi kaasu (jarru vain jyrkissä mutkissa), huippunopeus ja pinnat Ratatiellä ja ajotiellä.
			var fast := OS.get_cmdline_user_args().has("--nopeus")
			var top := 0.0
			var codes := {}
			Input.action_press("forward", 1.0 if fast else 0.5)
			for i in 60 * 90:
				await get_tree().physics_frame
				if gi >= 2:
					top = maxf(top, mp.speed * 3.6)
					var cd: int = vl.drive_code(mp.position)
					codes[cd] = codes.get(cd, 0) + 1
				var goal: Vector3 = goals[gi]
				var gd := Vector2(mp.position.x - goal.x, mp.position.z - goal.z).length()
				if gd < 4.0:
					if gi == goals.size() - 1:
						break
					gi += 1
				var want := Vector3(goal.x - mp.position.x, 0, goal.z - mp.position.z)
				var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
				Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
				Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				if mp.speed > (7.0 if not fast else (6.0 if absf(err) > 0.6 else 99.0)):
					Input.action_press("brake")
				else:
					Input.action_release("brake")
			for a in ["forward", "left", "right", "brake"]:
				Input.action_release(a)
			print("ASEMA huippunopeus %.0f km/h, pinnat (koodi: ruutuja) %s" % [top, codes])
			mp.speed = 0.0
			for i in 20:
				await get_tree().physics_frame
			print("ASEMA mopolla ovelta %.1f m, vihje '%s'" % [Vector2(mp.position.x - tg.x, mp.position.z - tg.z).length(), mopo_trip.hint])
			var rd := INF
			for q in chain:
				rd = minf(rd, Vector2(q[0] - mp.position.x, q[1] - mp.position.z).length())
			print("ASEMA mopo %s, Ratatiestä %.1f m, ajettava %s, reuna %.2f, tavoite %d/%d %s, seinä %s" % [mp.position, rd,
				vl.drivable(mp.position.x, mp.position.z), mp._curb, gi, goals.size(), goals[gi], mp.is_on_wall()])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mopo.png"))
			get_tree().quit()
		"siitarihotelli":
			# Hotelli Siitari omana rakennuksenaan ravintolan takana: _ylhaalta, _edesta (tieltä), _takaa (hotellin ovelta).
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			mopo_trip.stop()
			var sc := Vector3(vl.siitari.x, vl.h(vl.siitari.x, vl.siitari.y), vl.siitari.y)
			print("HOTELLI siitari %s ovi %s parkki %s hotellin ovi %s" % [sc, vl.siitari_door, vl.siitari_park, vl.hotel_door])
			var cam := Camera3D.new()
			cam.far = 2000.0
			vl.add_child(cam)
			cam.current = true
			var out: Vector3 = (vl.siitari_door - sc) * Vector3(1, 0, 1)
			out = out.normalized()
			var so: Dictionary = vl._siitari_obb()
			var fr := Vector3(so.front.x, 0, so.front.y)
			var hc := sc - fr * 19.6 + Vector3(0, 5, 0)
			var hd: Vector3 = vl.hotel_door
			var hout := (hd - hc) * Vector3(1, 0, 1)
			hout = hout.normalized()
			for v in [["_ylhaalta", sc + Vector3(0, 70, 0) + out * 10.0, sc - out * 8.0], ["_tielta", sc + fr * 38.0 + Vector3(0, 2.5, 0), hc + Vector3(0, 1, 0)],
					["_ovi", hd + hout * 14.0 + Vector3(0, 2.5, 0), hd + Vector3(0, 2, 0)],
					["_parkki", vl.siitari_park + Vector3(0, 1.7, 0) + out * 2.0, hd + Vector3(0, 3, 0)],
					["_kyltti", sc + fr * 4.0 + Vector3(0, 12, 0), hc + Vector3(0, 9, 0)],
					["_ovikyltti", hd + hout * 5.0 + Vector3(0, 1.7, 0), hd + Vector3(0, 2.4, 0)]]:
				cam.position = v[1]
				cam.look_at(vl.to_global(v[2]), Vector3.UP if v[0] != "_ylhaalta" else -out)
				for i in 30:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", v[0] + ".png"))
			get_tree().quit()
		"mokkisiitariovi":
			# Siitarin ovi: mopolla ja jalan, matkan kohde Siitari ja Paapeli (junalla tai Gasthausista tultaessa).
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
			var near := []
			for d in vl.doors:
				if d.pos.distance_to(vl.siitari_door) < 25.0:
					near.append("%s %.1f m (r %.1f)" % [d.id, d.pos.distance_to(vl.siitari_door), d.get("r", 5.0)])
			print("SIITARI ovi %s, parkki %s, ovet lähellä: %s" % [vl.siitari_door, vl.siitari_park, near])
			for tg in ["siitari", "paapeli"]:
				mopo_trip.target = tg
				var mp: CharacterBody3D = mopo_trip.mopo
				for at in [["parkki", vl.siitari_park], ["ovi", vl.siitari_door]]:
					mp.position = at[1] + Vector3(0, 0.6, 0)
					mp.speed = 0.0
					for i in 10:
						await get_tree().process_frame
					print("SIITARI kohde %s, %s: vihje '%s', tila %s" % [tg, at[0], mopo_trip.hint, state])
			get_tree().quit()
		"paivihyvitys":
			# Kotihommien hyvitys: nurmikko ja kauppalista antavat hyvityksen, kiinnijääminen kuluttaa yhden ja Päivi
			# päästää (jahti loppuu, hetki armoa), ilman hyvitystä peli päättyy. Tallennus palautetaan.
			var saved_h2 := FileAccess.get_file_as_bytes(SAVE_PATH)
			paivi_credit.clear()
			_paivi_credit_add("nurmikko")
			_paivi_credit_add("kauppalista")
			print("HYVITYS ansaittu %s" % [paivi_credit])
			if player != walker_out:
				_toggle_mount()
			state = "ulkona"
			wife.global_position = walker_out.global_position + Vector3(2.0, 0, 0)
			wife.mode = "chase"
			wife.alerted = true
			for i in 10:
				await get_tree().physics_frame
			print("HYVITYS 1: tila %s, jahti %s, armoa %.1f s, jäljellä %s, viesti '%s'" % [state, wife.mode, wife.grace, paivi_credit,
				_msg.text.replace("\n", " | ")])
			await get_tree().create_timer(1.0).timeout
			print("HYVITYS armon aikana lähellä: tila %s, jahti %s" % [state, wife.mode])
			wife.grace = 0.0
			wife.global_position = walker_out.global_position + Vector3(2.0, 0, 0)
			for i in 10:
				await get_tree().physics_frame
			print("HYVITYS 2: tila %s, jäljellä %s, viesti '%s'" % [state, paivi_credit, _msg.text.replace("\n", " | ")])
			wife.grace = 0.0
			wife.global_position = walker_out.global_position + Vector3(2.0, 0, 0)
			for i in 10:
				await get_tree().physics_frame
			print("HYVITYS 3 (ei hyvityksiä): tila %s" % state)
			if not saved_h2.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_h2)
			get_tree().quit()
			return
		"mokkilavaportti":
			# Lavan portti: ilman rahaa käännytys, lipulla leima ja portti auki; pummilla järven kautta pihalle ja
			# portsari heittää ulos, kun näkee.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				for i in 15:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var go: Vector3 = vl.gate_out
			walker_out.global_position = mopo_trip.to_global(go + Vector3(0, 0.5, 0))
			for i in 15:
				await get_tree().process_frame
			print("LAVA portilla vihje '%s', portsarin reitti %d pistettä, teinit %s" % [mopo_trip.hint, vl.portsari_path.size(), vl.yard_teens_pos])
			money = 5.0
			_on_vaala_door("portti")
			print("LAVA ilman rahaa: leima '%s', viesti '%s'" % [_lava_pass_now(), _msg.text])
			await snap.call("_portti.png")
			money = 30.0
			_on_vaala_door("portti")
			for i in 5:
				await get_tree().process_frame
			print("LAVA lipulla: leima '%s', rahaa %.2f, portin ovi piilossa %s, lavan vihje '%s'" % [_lava_pass_now(), money,
				mopo_trip.door_hidden.call("portti"), mopo_trip.lava_hint])
			# Pummireitti: leima pois, rahat loppu, järven kautta pihalle.
			_lava_pass = ""
			money = 0.0
			walker_out.global_position = mopo_trip.to_global(vl.pummi_out + Vector3(0, 0.5, 0))
			for i in 10:
				await get_tree().process_frame
			print("LAVA rannassa vihje '%s'" % mopo_trip.hint)
			_on_vaala_door("pummi")
			for i in 10:
				await get_tree().process_frame
			var wl: Vector3 = mopo_trip.to_local(walker_out.global_position)
			print("LAVA pummilla: pihalla %s, leima '%s', portsari vahtii %s, viesti '%s'" % [vl.in_lava_yard(wl), _lava_pass_now(), _portsari.watch, _msg.text])
			var ps: Vector3 = _portsari.position
			var fwd: Vector3 = -_portsari.global_transform.basis.z
			walker_out.global_position = mopo_trip.to_global(vl.yard_teens_pos + Vector3(2.5, 0.5, 2.5))
			await snap.call("_piha.png")
			var wps: Array[Vector3] = [ps]
			_portsari.waypoints = wps
			_portsari.rotation.y = 0.0
			var front: Vector3 = ps + Vector3(0, 0, -4.0)
			walker_out.global_position = mopo_trip.to_global(front + Vector3(0, 0.5, 0))
			var t0 := Time.get_ticks_msec()
			while _lava_pass_now() == "pummi" and Time.get_ticks_msec() - t0 < 8000:
				walker_out.global_position = mopo_trip.to_global(Vector3(front.x, vl.h(front.x, front.z) + 0.5, front.z))
				await get_tree().process_frame
			wl = mopo_trip.to_local(walker_out.global_position)
			print("LAVA portsari: leima '%s', pihalla %s, portilta %.1f m, maine %.0f, viesti '%s'" % [_lava_pass_now(), vl.in_lava_yard(wl),
				wl.distance_to(vl.gate_out), maine, _msg.text])
			await snap.call("_ulos.png")
			var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f.store_buffer(saved)
			f.close()
			get_tree().quit()
		"mokkikauppaauto":
			# Kauppa-auto mökillä: tulee Kaisuantietä pihatien päähän, tööttää, luukulla ostokset, lähtee pois.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			_toggle_mount()
			_note.visible = false
			money = 40.0
			beers = 0
			var w0 := mokki.to_global(Mokki.RIDE_LOCAL + Vector3(6.0, 0, 3.0))
			walker_out.global_position = Vector3(w0.x, mokki.global_position.y + Mokki.h(Mokki.RIDE_LOCAL.x + 6.0, Mokki.RIDE_LOCAL.z + 3.0) + 0.5, w0.z)
			_kauppa_auto_t = KAUPPA_AUTO_DELAY
			var ka: Node3D = kauppa_auto
			var t0 := Time.get_ticks_msec()
			var tuli_kuva := false
			Engine.time_scale = 4.0  # ajo nopeammin: hitaalla (ohjelmallisella) renderöinnillä auto ei muuten ehdi 90 s:ssa
			while ka.state != "parked" and Time.get_ticks_msec() - t0 < 90000:
				await get_tree().process_frame
				if not tuli_kuva and ka.state == "coming" and ka._i == ka._path.size() - 1 and ka.position.distance_to(ka._path[-1]) < 14.0:
					# Ajossa lähikuva vinosti edestä: Eila ratissa (Vehicles.kuski "hiace"), luukku kiinni.
					tuli_kuva = true
					ka.set_process(false)  # auto paikalleen kuvan ajaksi (hidas renderöinti: muuten se ajaa kameran ohi)
					var tc := Camera3D.new()
					add_child(tc)
					var kb: Basis = ka.global_basis
					tc.look_at_from_position(ka.global_position - kb.z * 4.6 - kb.x * 0.8 + Vector3(0, 1.9, 0), ka.global_position + Vector3(0, 1.4, 0) - kb.z * 1.3)
					tc.current = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tulee.png"))
					tc.queue_free()
					ka.set_process(true)
			Engine.time_scale = 1.0
			print("KAUPPA-AUTO fps %.0f" % Engine.get_frames_per_second())
			print("KAUPPA-AUTO tila '%s' %.0f s, paikka %s, luukku %s, viesti '%s'" % [ka.state, (Time.get_ticks_msec() - t0) / 1000.0,
				ka.position, ka.hatch_pos(), _msg.text])
			var hp: Vector3 = mokki.to_global(ka.hatch_pos())
			walker_out.global_position = hp + Vector3(0, 0.5, 0)
			walker_out.rotation.y = B.yaw_to(mokki.to_global(ka.position) - hp)
			var cam := Camera3D.new()
			add_child(cam)
			cam.look_at_from_position(hp + (hp - mokki.to_global(ka.position)).normalized() * 7.0 + Vector3(0, 2.5, 0), mokki.to_global(ka.position) + Vector3(0, 1.2, 0))
			cam.current = true
			for i in 20:
				await get_tree().process_frame
			print("KAUPPA-AUTO vihje '%s'" % _hint.text)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_luukku.png"))
			# Lähikuva kyljestä: luukku auki katoksena, Eila luukulla, ratti tyhjä.
			var kx: Vector3 = ka.global_basis.x
			var kc: Vector3 = ka.global_position + ka.global_basis.z * 0.5
			cam.look_at_from_position(kc + kx * 6.0 - ka.global_basis.z * 2.5 + Vector3(0, 1.9, 0), kc + kx * 0.8 + Vector3(0, 1.4, 0))
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_luukku_lahi.png"))
			_talk_open("kauppa_auto", ka.seller)
			print("KAUPPA-AUTO valikko: %s" % str(_talk_options().map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]"))))
			for k in ["auto_kalja", "auto_sokeri", "auto_lehti", "auto_turbohiiva", "auto_makkara"]:
				_talk_choose(k)
				print("KAUPPA-AUTO %s: rahaa %.2f, kaljat %d, sokeri %s, turbo %s, makkara %s, info '%s'" % [k, money, beers, has_sugar, has_turbo,
					has_sausage, _talk_box._info if "_info" in _talk_box else ""])
			_talk_box.close()
			walker_out.global_position = w0 + Vector3(0, 30, 0)  # pois luukulta: odotus kuluu
			ka.wait_t = 0.5
			Engine.time_scale = 4.0
			t0 = Time.get_ticks_msec()
			while ka.state != "away" and Time.get_ticks_msec() - t0 < 90000:
				await get_tree().process_frame
				if ka.state == "leaving" and Time.get_ticks_msec() - t0 > 2500 and Time.get_ticks_msec() - t0 < 2550:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_lahtee.png"))
			Engine.time_scale = 1.0
			print("KAUPPA-AUTO lähti: tila '%s' %.0f s, päivän käynti %d / päivä %d" % [ka.state, (Time.get_ticks_msec() - t0) / 1000.0,
				_kauppa_auto_day, day])
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkilama":
			# Lama Vaalassa: työvoimatoimiston jono ja laput, jonotus, automaatin oikut.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var td: Dictionary = vl.doors.filter(func(d): return d.id == "tyokkari")[0]
			walker_out.global_position = mopo_trip.to_global(td.pos + Vector3(0, 0.5, 0))
			for i in 15:
				await get_tree().process_frame
			print("LAMA työkkäri ovi %s, vihje '%s'" % [vl.tyokkari_door, mopo_trip.hint])
			var cam := Camera3D.new()
			add_child(cam)
			cam.look_at_from_position(mopo_trip.to_global(td.pos + td.out * 12.0 + Vector3(0, 4, 0)), mopo_trip.to_global(vl.tyokkari_door + Vector3(0, 1.5, 0)))
			cam.current = true
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_jono.png"))
			cam.look_at_from_position(mopo_trip.to_global(vl.tyokkari_door + td.out * 9.0 + Vector3(0, 2.2, 0)), mopo_trip.to_global(vl.tyokkari_door + Vector3(0, 2.4, 0)))
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_julkisivu.png"))
			var shop := Vector3(926, 0, -926)
			var ni: int = vl.nearest(shop)[0]
			var rp: Vector3 = vl.road_pos(ni)
			cam.look_at_from_position(mopo_trip.to_global(rp + (rp - shop).normalized() * 6.0 + Vector3(0, 4, 0)), mopo_trip.to_global(Vector3(shop.x, rp.y + 2, shop.z)))
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_lappu.png"))
			cam.current = false
			_on_vaala_door("tyokkari")
			var c0 := clock_min
			print("LAMA valikko: %s" % str(_talk_options().map(func(o): return o.text)))
			_talk_choose("jonota")
			print("LAMA jonotus: kello %+.0f min, vastaus '%s', uudestaan %s" % [clock_min - c0, _talk_box._line,
				str(_talk_options().map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]")))])
			_talk_box.close()
			var got := {}
			for n in 40:
				atm_day = -1
				_atm_lama_day = -1
				var m0 := money
				_atm_use()
				var k := "hylätty" if money == m0 else ("raja" if money - m0 < Atm.DAILY else "ok")
				got[k] = got.get(k, 0) + 1
				if k == "hylätty":
					var m1 := money
					_atm_use()
					got["uusi yritys " + str(money - m1)] = got.get("uusi yritys " + str(money - m1), 0) + 1
			print("LAMA automaatti 40 päivää: %s" % got)
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkihotelli":
			# Hotelli Siitari: hotellin ovi ravintolan takana, vastaanotto, huone 12 (Dingo), ulos; keskusta ylhäältä.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			money = 100.0
			var snap := func(name: String) -> void:
				for i in 25:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var oc := Camera3D.new()
			oc.far = 2000.0
			add_child(oc)
			oc.look_at_from_position(mopo_trip.to_global(Vector3(700, 260, -760)), mopo_trip.to_global(Vector3(820, 130, -930)))
			oc.current = true
			await snap.call("_keskusta.png")
			oc.current = false
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = vl.hotel_door + Vector3(0, 0.6, 0)
			mp.speed = 0.0
			for i in 20:
				await get_tree().process_frame
			print("HOTELLI ovi %s, Siitarin ovi %s (%.1f m), vihje '%s'" % [vl.hotel_door, vl.siitari_door,
				vl.hotel_door.distance_to(vl.siitari_door), mopo_trip.hint])
			_on_vaala_door("hotelli")
			for i in 10:
				await get_tree().process_frame
			print("HOTELLI sisällä: tila %s, hotellissa %s, vihje '%s'" % [state, siitari_int.in_hotel(), _hint.text])
			await snap.call("_vastaanotto.png")
			siitari_int.walker.position = siitari_int.spots.dingo[0]
			for i in 10:
				await get_tree().process_frame
			print("HOTELLI huone 12 vihje '%s', spot %s" % [_hint.text, siitari_int.spot])
			await snap.call("_huone12.png")
			_talk_open("dingo", null)
			print("HOTELLI dingo valikko: %s" % str(_talk_options().map(func(o): return o.text)))
			for k in ["nimmari", "huikka", "telkkari"]:
				_talk_choose(k)
				print("HOTELLI %s: '%s' / '%s', rahaa %.0f, maine %.0f" % [k, _talk_box._line, _talk_box._info, money, maine])
			_talk_box.close()
			await snap.call("_telkkari.png")
			_talk_open("vastaanotto", null)
			_talk_choose("huone")
			print("HOTELLI vastaanotto: '%s'" % _talk_box._line)
			_talk_box.close()
			for i in 5:
				await get_tree().process_frame
			siitari_int.walker.position = siitari_int.spots.hotelli_ovi[0]
			for i in 5:
				await get_tree().process_frame
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			for i in 5:
				await get_tree().process_frame
			print("HOTELLI ulos: tila %s, mopomatka %s, vihje '%s'" % [state, mopo_trip.active, mopo_trip.hint])
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkikahlaus":
			# Pummilla kävellen: rannasta aidan vesipään ympäri lavan pihalle (kahlausalue, ei teleporttia).
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var po: Vector3 = vl.pummi_out
			var pn: Vector3 = vl.pummi_in
			var tip := Vector3(vl._wade_c.x, 0, vl._wade_c.y)
			var mid := (po + pn) / 2.0
			var away := Vector3(tip.x - mid.x, 0, tip.z - mid.z).normalized()
			var nrm := Vector3(po.x - pn.x, 0, po.z - pn.z).normalized()
			var way: Array[Vector3] = [po, tip + nrm * 2.0 + away * 1.0, tip + away * 2.0, tip - nrm * 2.0 + away * 1.0, pn]
			walker_out.global_position = mopo_trip.to_global(po + Vector3(0, 0.5, 0))
			for i in 5:
				await get_tree().physics_frame
			var blocked := 0
			var deepest := 0.0
			for k in way.size() - 1:
				var a2: Vector3 = way[k]
				var b2: Vector3 = way[k + 1]
				var n := int(a2.distance_to(b2) / 0.4) + 1
				for j in n:
					var q := a2.lerp(b2, float(j + 1) / n)
					var want := mopo_trip.to_global(Vector3(q.x, vl.h(q.x, q.z) + 0.5, q.z))
					if walker_out.test_move(walker_out.global_transform, want - walker_out.global_position):
						blocked += 1
					walker_out.global_position = want
					await get_tree().physics_frame
					await get_tree().process_frame
					deepest = maxf(deepest, vl.water_level - vl.h(q.x, q.z))
					var gp := walker_out.global_position
					if Vector2(gp.x - want.x, gp.z - want.z).length() > 0.3:
						print("KAHLAUS palautettiin kuivalle kohdassa %s (syvyys %.2f m), vihje '%s'" % [q, vl.water_level - vl.h(q.x, q.z), _hint.text])
						blocked += 100
						break
				if blocked >= 100:
					break
				if k == 1:
					print("KAHLAUS kärjessä: vihje '%s'" % _hint.text)
			print("KAHLAUS: syvin %.2f m, törmäyksiä %d, leima '%s', pihalla %s, viesti '%s'" % [deepest, blocked, _lava_pass_now(),
				vl.in_lava_yard(mopo_trip.to_local(walker_out.global_position)), _msg.text])
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkijuhannus":
			# Juhannusaatto: kokko rannalla, juhannustanssit isommalla bändillä, TV kuvaa, Päivi näkee lähetyksen.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			day = 5 + 7 * 0  # perjantai
			print("JUHANNUS viikonpäivä %s, juhannus %s" % [WEEKDAYS[_weekday()], _juhannus()])
			clock_min = 21.5 * 60.0
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			money = 100.0
			var snap := func(name: String) -> void:
				for i in 25:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_mopo_dismount()
			var kd: Array = vl.doors.filter(func(d): return d.id == "kokko")
			print("JUHANNUS kokko %s, ovi %s" % [vl.kokko_pos, kd.size()])
			if kd.size() > 0:
				walker_out.global_position = mopo_trip.to_global(kd[0].pos + Vector3(0, 0.5, 0))
				for i in 10:
					await get_tree().process_frame
				print("JUHANNUS kokolla vihje '%s'" % mopo_trip.hint)
				var kc := Camera3D.new()
				add_child(kc)
				kc.look_at_from_position(mopo_trip.to_global(vl.kokko_pos + kd[0].out * 11.0 + Vector3(0, 3.5, 0)), mopo_trip.to_global(vl.kokko_pos + Vector3(0, 2, 0)))
				kc.current = true
				await snap.call("_kokko.png")
				kc.current = false
				_on_vaala_door("kokko")
				print("JUHANNUS kokko: '%s'" % _msg.text)
			_enter_lava(true)
			var lg: Node3D = _lava_game
			print("JUHANNUS lava: juhannus %s, tv %s, bändi '%s'" % [lg.juhannus, lg.tv, lg.band])
			await snap.call("_lava.png")
			lg._start_dance("humppa")
			lg._t = LavaGame.SONG * 0.55
			for i in 20:
				await get_tree().process_frame
			print("JUHANNUS TV-kuva otettu: %s" % (_tv_shot != null))
			if _tv_shot != null:
				_tv_shot.get_image().save_png(path.replace(".png", "_tvkuva.png"))
			lg._hits = 30
			lg._misses = 0
			lg._t = LavaGame.SONG
			for i in 5:
				await get_tree().process_frame
			print("JUHANNUS tanssi: vaihe %s, paras %.2f, lähetykseen %s" % [lg._phase, lg._best, _tv_pending != null])
			lg._back_to_hall()
			for i in 5:
				await get_tree().process_frame
			print("JUHANNUS takaisin saliin: vaihe %s, teksti '%s'" % [lg._phase, lg._info.text.get_slice("\n", 0)])
			lg._order()
			print("JUHANNUS baari: rahaa %.2f" % money)
			lg._leave()
			for i in 300:
				await get_tree().process_frame
				if i == 200:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_paivi1.png"))
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_paivi2.png"))
			var tc := Time.get_ticks_msec()
			var shot3 := false
			while cutscene.busy:
				await get_tree().process_frame
				if not shot3 and Time.get_ticks_msec() - tc > 6500:
					shot3 = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_paivi3.png"))
			print("JUHANNUS lähetyksen jälkeen: tila %s, maine %.0f, Päivi vihainen %s, viesti '%s'" % [state, maine, _paivi_mad, _msg.text])
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkiaukiolot":
			# Aukioloajat: tekstit, Saloisten kaupan ovi, taksi Raaheen, Vaalan ovet ja valomerkki Siitarissa.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			for t in [6.5, 8.0, 12.0, 19.0, 21.5, 1.5]:
				clock_min = t * 60.0
				print("AUKI klo %.1f: kauppa %s alko %s siitari %s raahe %s lava %s | '%s'" % [t, is_open("kauppa"), is_open("alko"),
					is_open("siitari"), is_open("raahe"), is_open("lava"), closed_text("kauppa")])
			clock_min = 22.0 * 60.0
			if player != walker_out:
				_toggle_mount()
			walker_out.global_position = shop_door + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().process_frame
			print("AUKI kaupan ovi klo 22: '%s'" % _hint.text)
			clock_min = 12.0 * 60.0
			print("AUKI taksi klo 12: %s" % str(_talk_options("taksi").filter(func(o): return o.id == "raahe").map(func(o): return [o.enabled, o.reason])))
			clock_min = 15.0 * 60.0
			print("AUKI taksi klo 15: %s" % str(_talk_options("taksi").filter(func(o): return o.id == "raahe").map(func(o): return [o.enabled, o.reason])))
			clock_min = 9.5 * 60.0
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = vl.siitari_park + Vector3(0, 0.6, 0)
			mp.speed = 0.0
			for i in 10:
				await get_tree().process_frame
			print("AUKI Siitari klo 9.30: '%s'" % mopo_trip.hint)
			mp.position = vl.lava_door + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().process_frame
			print("AUKI lava klo 9.30: '%s'" % mopo_trip.hint)
			clock_min = 12.0 * 60.0
			mp.position = vl.kmarket_door + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().process_frame
			print("AUKI Tervaportti klo 12: '%s'" % mopo_trip.hint)
			mp.position = vl.siitari_park + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().process_frame
			print("AUKI Siitari klo 12: '%s'" % mopo_trip.hint)
			_on_mopo_arrived()
			clock_min = 1.95 * 60.0
			for i in 60:
				await get_tree().process_frame
			clock_min = 2.05 * 60.0
			for i in 5:
				await get_tree().process_frame
			print("AUKI Siitari klo 2.03: tila %s, viesti '%s'" % [state, _msg.text])
			clock_min = 2.4 * 60.0
			for i in 5:
				await get_tree().process_frame
			print("AUKI Siitari klo 2.24: tila %s, viesti '%s'" % [state, _msg.text])
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"mokkiratsia":
			# Moporatsia: selvänä, rattijuopumus (0,7 ‰), ratsian ohitus ja törkeä rattijuopumus (iso sakko).
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				for i in 10:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			ratsia_force = true
			_note.visible = false
			for case in [["selva", 0.0], ["ratti", 0.3], ["ohitus", 0.0], ["torkea", 0.6]]:
				money = 300.0
				maine = 50.0
				tilat.values["humala"] = case[1]
				_start_mopo()
				var vl: Node3D = mopo_trip.vaala
				for car in mopo_trip._cars:
					car.process_mode = Node.PROCESS_MODE_DISABLED
					car.visible = false
				var rz: Node3D = _ratsia
				var sp: Vector3 = rz.stop_pos
				var ni: int = vl.nearest(sp)[0]
				var dir: Vector3 = vl.road_dir(ni)
				var mp: CharacterBody3D = mopo_trip.mopo
				mp.position = sp - dir * 40.0 + Vector3(0, 0.6, 0)
				mp.position.y = vl.h(mp.position.x, mp.position.z) + 0.6
				mp.rotation.y = atan2(-dir.x, -dir.z)
				for i in 10:
					await get_tree().process_frame
				print("RATSIA %s: vaihe '%s', viesti '%s'" % [case[0], _ratsia_stage, _msg.text])
				if case[0] == "selva":
					await snap.call("_lahestyy.png")
				if case[0] == "ohitus":
					mp.position = sp + Vector3(0, 0.6, 0)
					mp.speed = 12.0
					for i in 3:
						await get_tree().process_frame
					mp.position = sp + dir * 40.0 + Vector3(0, 0.6, 0)
					mp.position.y = vl.h(mp.position.x, mp.position.z) + 0.6
					for i in 5:
						await get_tree().process_frame
					print("RATSIA ohitus: vaihe '%s', rahaa %.0f, maine %.0f, viesti '%s'" % [_ratsia_stage, money, maine, _msg.text])
					continue
				mp.position = sp + Vector3(0, 0.6, 0) - dir * 2.0
				mp.speed = 0.0
				for i in 10:
					await get_tree().process_frame
				print("RATSIA %s: pysähtyi, vaihe '%s', valikko %s" % [case[0], _ratsia_stage, str(_talk_options().map(func(o): return o.text))])
				if case[0] == "selva":
					await snap.call("_puhallus.png")
				_talk_choose("puhalla")
				print("RATSIA %s: %.2f ‰ -> '%s' / '%s', rahaa %.0f, maine %.0f" % [case[0], _promille(), _talk_box._line, _talk_box._info, money, maine])
				if case[0] == "ratti":
					await snap.call("_tulos.png")
				_talk_choose("jatka")
				for i in 30:
					await get_tree().process_frame
				print("RATSIA %s: jatko, tila %s, mopo ohjattavissa %s, päivä %d, viesti '%s'" % [case[0], state, mopo_trip.mopo.controls_enabled, day, _msg.text.replace("\n", " ")])
			var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f.store_buffer(saved)
			f.close()
			get_tree().quit()
		"mokkikiihdytys":
			# Mopojen kiihdytys: Zabukin pihan mopopojat, kisa (botti lähtee vihreällä ja vaihtaa vihreällä alueella).
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			_note.visible = false
			money = 30.0
			_mopo_dismount()
			walker_out.global_position = mopo_trip.to_global(vl.race_spot + Vector3(0, 0.5, 0) + vl.doors.filter(func(d): return d.id == "kiihdytys")[0].out * 3.0)
			for i in 15:
				await get_tree().process_frame
			print("KISA pihassa vihje '%s'" % mopo_trip.hint)
			await snap.call("_piha.png")
			var tr: Array = vl.race_track()
			print("KISA rata %d pistettä, %.0f m suoraan" % [tr.size(), Vector2(tr[0].x, tr[0].z).distance_to(Vector2(tr[-1].x, tr[-1].z)) if tr.size() > 1 else 0.0])
			_on_vaala_door("kiihdytys")
			print("KISA valikko: %s" % str(_talk_options().map(func(o): return o.text)))
			_talk_choose("kisa")
			for i in 30:
				await get_tree().process_frame
			await snap.call("_valot.png")
			var rc: Node3D = _race
			Input.action_press("forward")  # kaasu pohjassa jo punaisilla: ei vilppilähtöä, lähtö vihreällä
			for i in 40:
				await get_tree().process_frame
			print("KISA punaisilla kaasu pohjassa: vaihe %s, kierrokset %.2f, matka %.1f m" % [rc._phase, rc._idle_rpm, rc._me.s])
			while rc._green_at == 0.0:
				await get_tree().process_frame
			for i in 3:
				await get_tree().process_frame
			print("KISA lähtö: %s" % rc._note)
			var shot := 0
			var t0 := Time.get_ticks_msec()
			while is_instance_valid(rc) and rc._phase == "race" and Time.get_ticks_msec() - t0 < 300000:  # yläraja: hitaalla (ohjelmisto)renderöinnillä kisa kestää minuutteja
				var r: float = rc._rpm(rc._me)
				if r > 0.86 and rc._me.gear < 3 and rc._me.shift <= 0.0:
					Input.action_press("jump")
					await get_tree().process_frame
					Input.action_release("jump")
					print("KISA vaihto %d: %s" % [rc._me.gear, rc._note])
				await get_tree().process_frame
				if Time.get_ticks_msec() - t0 > 3000 * (shot + 1) and shot < 3:
					await snap.call("_ajo%d.png" % shot)
					shot += 1
			Input.action_release("forward")
			await snap.call("_maali.png")
			print("KISA tulos: oma %.2f, vastustaja %.2f, '%s'" % [rc._me.time, rc._opp.time, rc._big.text])
			t0 = Time.get_ticks_msec()
			while state == "mopokisa" and Time.get_ticks_msec() - t0 < 60000:
				await get_tree().process_frame
			print("KISA jälkeen: tila %s, rahaa %.2f, viesti '%s', voitot %d" % [state, money, _msg.text, _race_wins])
			var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f.store_buffer(saved)
			f.close()
			get_tree().quit()
		"mokkinuoret":
			# Lavan nuorisohommat: porukka aidan takana (huikka, kalja -> pummivinkki), pummireitti järven kautta lavalle.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			beers = 2
			_mopo_dismount()
			print("NUORET bileet %s, pummi ulkona %s sisällä %s, lavan ovi %s" % [vl.party_pos, vl.pummi_out, vl.pummi_in, vl.lava_door])
			var pp: Vector3 = vl.party_pos
			walker_out.global_position = mopo_trip.to_global(pp + Vector3(0, 0.5, 0) + vl.doors.filter(func(d): return d.id == "bileet")[0].out * -3.5)
			walker_out.global_rotation.y = atan2(pp.x - mopo_trip.to_local(walker_out.global_position).x, pp.z - mopo_trip.to_local(walker_out.global_position).z) + PI
			for i in 15:
				await get_tree().process_frame
			print("NUORET bileissä vihje '%s'" % mopo_trip.hint)
			await snap.call("_bileet.png")
			_on_vaala_door("bileet")
			print("NUORET valikko: %s" % str(_talk_options().map(func(o): return o.text)))
			_talk_choose("huikka")
			_talk_choose("tarjoa")
			print("NUORET huikat %d, humala %.2f, kaljat %d, vinkki %s, vastaus '%s'" % [_nuoret_huikat, tilat.value("humala"), beers, _pummi_tip,
				_talk_box._line])
			await snap.call("_juttu.png")
			_talk_box.close()
			for i in 5:
				await get_tree().process_frame
			var po: Vector3 = vl.pummi_out
			walker_out.global_position = mopo_trip.to_global(po + Vector3(0, 0.5, 0))
			for i in 15:
				await get_tree().process_frame
			print("NUORET rannassa vihje '%s', kuiva %s" % [mopo_trip.hint, not vl.wet(po.x, po.z)])
			await snap.call("_ranta.png")
			# Pummi vie lavan pihalle ilman leimaa (portsari vahtii); tansseihin mennään pihalta lavan ovesta.
			_pummi_lava()
			print("NUORET pummilla: leima '%s', pihalla %s, viesti '%s'" % [_lava_pass_now(),
				vl.in_lava_yard(mopo_trip.to_local(walker_out.global_position)), _msg.text])
			_pummi_lava()
			print("NUORET pummi uudestaan: viesti '%s'" % _msg.text)
			await snap.call("_lava.png")
			print("NUORET lavalla rahat %.2f, tila %s" % [money, state])
			var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f.store_buffer(saved)
			f.close()
			get_tree().quit()
		"mokkibotti":
			# Botti pelaa mökin minipelit (ränni, ampiaiset) loppuun: --peli=ranni|ampiais (oletus molemmat). Tulokset tulostetaan,
			# tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var which := "kaikki"
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--peli="):
					which = a2.substr(7)
			var fr := func(n: int) -> void:
				for i in n:
					await get_tree().process_frame
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(0.9)
			await fr.call(20)
			if which in ["ranni", "kaikki"]:
				_start_ranni()
				await fr.call(10)
				var g: Node3D = mokki.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("ranni_game.gd"))[0]
				var steps := 0
				var falls := 0
				var cleaned := 0
				var last_click := -10.0
				while is_instance_valid(g) and not g.all_done and not g.fell_off and steps < 400000:
					await get_tree().process_frame
					steps += 1
					if g._move_t >= 0.0 or g._fall_t >= 0.0:
						continue
					Input.action_release("left")
					Input.action_release("right")
					if g._bal + g._bal_v * 0.4 > 0.05:
						Input.action_press("left")
					elif g._bal + g._bal_v * 0.4 < -0.05:
						Input.action_press("right")
					var tgt: Variant = null
					for t in g.state[g._sec]:
						if t.hp > 0:
							tgt = t
							break
					if tgt == null:
						g._alt_action()
						continue
					var aim: Vector2 = g._aim_to(tgt.pos)
					g._yaw = aim.x
					g._pitch = aim.y
					await get_tree().process_frame
					# Kuin ihminen: klikataan vasta, kun tikkaat ovat vakaat ja edellisestä on kulunut aikaa (peliaika g._t).
					if g._t - last_click < 0.7 or absf(g._bal) > 0.3 or absf(g._bal_v) > 0.5:
						continue
					if not g._pick().is_empty():
						last_click = g._t
						var before: int = tgt.hp
						g._action()
						cleaned += before - tgt.hp
				Input.action_release("left")
				Input.action_release("right")
				print("BOTTI ränni: valmis %s, kaatui %s, askeleita %d, siivottu %d, tila %s" % [g.all_done if is_instance_valid(g) else "?", g.fell_off if is_instance_valid(g) else "?", steps, cleaned, state])
				if is_instance_valid(g):
					await fr.call(5)
					g._quit()
				await fr.call(10)
				print("BOTTI ränni jälkeen: tila %s, viesti '%s'" % [state, _msg.text.replace("\n", " ")])
			if which in ["ampiais", "kaikki"]:
				_start_ampiaiset()
				await fr.call(20)
				var g2: Node3D = mokki.get_children().filter(func(c): return c.get_script() != null and c.get_script().resource_path.ends_with("ampiais_game.gd"))[0]
				print("BOTTI ampiaiset: hiiri lukittu %s" % [Input.mouse_mode == Input.MOUSE_MODE_CAPTURED])
				var ev := InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = true
				Input.parse_input_event(ev)
				var st2 := 0
				while is_instance_valid(g2) and g2.result == "" and st2 < 3000:
					await get_tree().process_frame
					st2 += 1
					var am: Vector2 = g2._aim_to(g2.nest_local + Vector3(0, -0.27, 0))
					g2._yaw = am.x
					g2._pitch = am.y
				ev.pressed = false
				Input.parse_input_event(ev)
				if is_instance_valid(g2):
					print("BOTTI ampiaiset: tulos '%s', pistoja %d, annos %.2f, myrkkyä jäljellä %.1f, askeleita %d" % [g2.result, g2.stings, g2._dose, g2._can, st2])
					var t3 := Time.get_ticks_msec()
					while is_instance_valid(g2) and Time.get_ticks_msec() - t3 < 40000:
						await get_tree().process_frame
				print("BOTTI ampiaiset jälkeen: tila %s, viesti '%s', peli elossa %s%s" % [state, _msg.text.replace("\n", " "), is_instance_valid(g2),
					(", end_t %.2f, done %s, result %s, can_quit %s" % [g2._end_t, g2._done, g2.result, g2._can_quit()]) if is_instance_valid(g2) else ""])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
			get_tree().quit()
		"karaokeaito":
			# Karaoke (Frets on Fire -näppäily) Siitarissa: valikko, lyhennetty aito versio ja oma kappale. Botti näppäilee nuotit:
			# täydellisenä, ja huonona pelaajana (joka toinen ohi, myöhässä). Kuvat joka vaiheesta (ei --headless).
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_start_mopo()
			var mp2: CharacterBody3D = mopo_trip.mopo
			mp2.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			_note.visible = false
			siitari_int.walker.position = siitari_int.spots.karaoke[0]
			var bot := func(kg: CanvasLayer, skill: float, label: String) -> void:
				# Painaa jokaisen nuotin ajallaan (skill 1 = täydellinen; pienempi = osa ohi ja painallukset myöhässä), pitää pitkät.
				var releases := {}
				var shot_done := false
				var n_i := 0
				var st := {}
				while is_instance_valid(kg) and not kg._done:
					await get_tree().process_frame
					if not is_instance_valid(kg):
						break
					st = {"hit": kg._hit, "n": kg._notes.size(), "miss": kg._miss, "combo": kg._best_combo, "score": kg._current_score()}
					for n in kg._notes:
						if n.state == "odottaa" and kg._t >= float(n.t) and not n.get("bot", false):
							n["bot"] = true
							n_i += 1
							if skill >= 1.0 or (n_i % 2 == 0 and randf() < skill + 0.3):
								kg.lane_press(n.lane, float(n.t) + (0.0 if skill >= 1.0 else 0.2))
								releases[n.lane] = float(n.t) + maxf(float(n.dur), 0.12)
					for lane in releases.keys():
						if kg._t >= releases[lane]:
							kg.lane_release(lane)
							releases.erase(lane)
					if not shot_done and kg._combo >= 6:
						shot_done = true
						await snap.call("_%s.png" % label)
				print("KARAOKE bot %s: osumia %d / %d, huteja %d, paras putki %d, tulos %.2f" % [label, st.hit, st.n, st.miss, st.combo, st.score])
			money = 50.0
			_on_siitari_acted("karaoke")
			var kg: CanvasLayer = _karaoke_game()
			print("KARAOKE valikko: %s, rahaa %.2f" % [str(kg.menu_titles.map(func(m): return m[1])), money])
			await snap.call("_a_valikko.png")
			kg._menu_i = 1
			kg._choose(1)
			print("KARAOKE aito %s, nuotteja %d, pituus %.1f s, soi %s" % [kg.real, kg._notes.size(), kg._end, kg._track != null and kg._track.playing])
			await bot.call(kg, 1.0, "b_aito_taydellinen")
			await get_tree().create_timer(1.0).timeout
			print("KARAOKE aito täydellinen: viesti '%s', tila %s" % [_msg.text.replace("\n", " "), state])
			money = 50.0
			_on_siitari_acted("karaoke")
			kg = _karaoke_game()
			kg._choose(0)
			print("KARAOKE oma: aito %s, nuotteja %d" % [kg.real, kg._notes.size()])
			await bot.call(kg, 0.4, "c_oma_huono")
			await get_tree().create_timer(1.0).timeout
			print("KARAOKE oma huono: viesti '%s', tila %s" % [_msg.text.replace("\n", " "), state])
			var f2 := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f2.store_buffer(saved)
			f2.close()
			get_tree().quit()
		"karaokesim":
			# Karaoken vaikeuden kalibrointi: ihmismäinen botti painaa nuotit normaalijakautuneella ajoituksella (sigma s) ja
			# unohtaa osan (huti-%), pitkät irrotetaan hieman etuajassa. Kaksi kappaletta × kolme taitotasoa, nopeutettuna.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			_start_mopo()
			var mp3: CharacterBody3D = mopo_trip.mopo
			mp3.position = mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			_note.visible = false
			var rng := RandomNumberGenerator.new()
			rng.seed = 42
			var levels := [["hyvä", 0.04, 0.02, 0.1], ["keskiverto", 0.08, 0.06, 0.2], ["rento", 0.14, 0.15, 0.3]]
			Engine.time_scale = 4.0
			for song_i in 2:
				for lv in levels:
					money = 50.0
					_on_siitari_acted("karaoke")
					var kg: CanvasLayer = _karaoke_game()
					kg._choose(song_i)
					if kg._track != null:
						kg._track.stop()  # raita ei seuraa nopeutettua kelloa
					var plan := []
					for n in kg._notes:
						var late: float = rng.randfn(0.0, lv[1])
						plan.append([n, float(n.t) + late, rng.randf() < lv[2], float(n.dur) * rng.randf_range(0.7, 1.0) if lv[3] > 0.0 else float(n.dur)])
					var pressed := []
					var st := {}
					while is_instance_valid(kg) and not kg._done:
						await get_tree().physics_frame
						if not is_instance_valid(kg):
							break
						st = {"hit": kg._hit, "n": kg._notes.size(), "miss": kg._miss, "combo": kg._best_combo, "score": kg._current_score()}
						for pl in plan:
							if not pl[2] and not pl[0].get("p", false) and kg._t >= pl[1]:
								pl[0]["p"] = true
								kg.lane_press(pl[0].lane, pl[1])
								pressed.append([pl[0].lane, pl[1] + maxf(pl[3], 0.1)])
						for pr in pressed.duplicate():
							if kg._t >= pr[1]:
								kg.lane_release(pr[0])
								pressed.erase(pr)
					print("KARAOKESIM %-7s %-11s: pisteet %3d %%, osumia %d / %d, huteja %d, paras putki %d" % ["oma" if song_i == 0 else "aito", lv[0], roundi(st.score * 100.0), st.hit, st.n, st.miss, st.combo])
					await get_tree().create_timer(0.5).timeout
			Engine.time_scale = 1.0
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
			get_tree().quit()
		"mokkirakaleima":
			# Räkäleima (rakaleima_game.gd): teinin leiman kopiointi lavan pihalla. Kuvat joka vaiheesta, kaksi lopputulosta:
			# kopio käännettynä oikein päin (kelpaa lipusta) ja peilikuva sellaisenaan (portsarin epäily vähenee vain vähän).
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(name: String) -> void:
				for i in 6:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var yard_door: Dictionary = vl.doors.filter(func(d): return d.id == "pihanuoret")[0]
			walker_out.global_position = mopo_trip.to_global(yard_door.pos + yard_door.out * 2.0 + Vector3(0, 0.5, 0))
			_lava_pass = "pummi"
			_lava_pass_day = day
			for i in 10:
				await get_tree().process_frame
			for round_i in 2:
				_leima_day = -1
				_lava_pass = "pummi"
				_lava_pass_day = day
				_lava_copy = {}
				_on_vaala_door("pihanuoret")
				print("RAKALEIMA %d valikko: %s" % [round_i, str(_talk_options().map(func(o): return o.text + (" [ei: %s]" % o.reason if not o.enabled else "")))])
				_talk_choose("leima")
				for i in 5:
					await get_tree().process_frame
				var g: CanvasLayer = _rakaleima
				print("RAKALEIMA %d peli käynnissä %s, tila %s, hiiri vapaana %s" % [round_i, g != null, state, CamCtl.free_mouse])
				g._gaze = "away"
				g._gaze_t = 100.0
				if round_i == 0:
					await snap.call("_a_alku.png")
				g._raw = g._stamp_c() + Vector2(30, 14)
				g.kostuta()
				g._lmb = true
				for i in 40:
					await get_tree().process_frame
					g._gaze_t = 100.0
					g._t = 2.0  # muste ei ehdi kuivua hitaassa ohjelmistorenderöinnissä
				await snap.call("_b_paino_%d.png" % round_i)
				g._lmb = false
				g._release()
				print("RAKALEIMA %d kopio q=%.2f vaihe %s peilikuva %s epäily %.2f" % [round_i, g._q, g._phase, g._mirror, g._susp])
				await snap.call("_c_peili_%d.png" % round_i)
				if round_i == 0:
					g._flip_marker = 0.5
					g.flip()
					await snap.call("_d_oikein.png")
				else:
					g.accept()
				print("RAKALEIMA %d lopetus: end_t %.2f valmis %s" % [round_i, g._end_t, g._done])
				var t0 := Time.get_ticks_msec()
				while _rakaleima != null and Time.get_ticks_msec() - t0 < 40000:
					await get_tree().process_frame
				print("RAKALEIMA %d hiiri vapautettu pelin jälkeen: %s" % [round_i, not CamCtl.free_mouse])
				print("RAKALEIMA %d tulos: tila %s, lippu '%s', kopio %s, viesti '%s'" % [round_i, state, _lava_pass_now(), str(_lava_copy), _msg.text.replace("\n", " ")])
				_lava_yard_logic()
				print("RAKALEIMA %d portsari: cover %.2f peilikuva %s" % [round_i, _portsari.cover if _portsari != null else -1.0, _portsari.mirrored if _portsari != null else false])
			# Jäi kiinni: painaminen teinin katsoessa.
			_leima_day = -1
			_lava_copy = {}
			_lava_pass = "pummi"
			_lava_pass_day = day
			_on_vaala_door("pihanuoret")
			_talk_choose("leima")
			for i in 5:
				await get_tree().process_frame
			var gc: CanvasLayer = _rakaleima
			gc._raw = gc._stamp_c()
			gc._lmb = true
			gc._gaze = "look"
			for i in 120:
				await get_tree().process_frame
				if not is_instance_valid(gc):
					break
				gc._gaze = "look"
				gc._gaze_t = 100.0
				gc._t = 2.0
				if gc._end_t >= 0.0 and gc._end_t < 1.6:
					await snap.call("_e_kiinni.png")
					break
			var t1 := Time.get_ticks_msec()
			while _rakaleima != null and Time.get_ticks_msec() - t1 < 40000:
				await get_tree().process_frame
			print("RAKALEIMA kiinni: tila %s, maine %.0f, viesti '%s', uusi yritys: %s" % [state, maine, _msg.text.replace("\n", " "),
				str(_talk_options().map(func(o): return o.text + (" [ei: %s]" % o.reason if not o.enabled else "")))])
			var f2 := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f2.store_buffer(saved)
			f2.close()
			get_tree().quit()
		"asut":
			# Pelaajan asut rinnakkain kodin pihalla: edestä, takaa ja päät lähikuvina (--asu-kohta=etu|taka|paa).
			_note.visible = false
			_hud.visible = false
			var stage := Node3D.new()
			add_child(stage)
			var base := _koti_spawn() + Vector3(6, 0, 10)
			base.y = Terrain.h(base.x, base.z)
			stage.position = base
			var cs: Array = []
			var ids := ["tuulipuku", "farkut", "tyovaatteet", "hiihtohaalari"]
			for k in ids.size():
				var ch: Node3D = Looks.make(stage, Looks.player(ids[k]))
				Looks.add_cap(ch)
				ch.position = Vector3((k - 1.5) * 1.1, 0, 0)
				ch.play("Idle", 0.0)
				cs.append(ch)
			var cam := Camera3D.new()
			add_child(cam)
			cam.current = true
			player.visible = false
			var shoot := func(name: String, from: Vector3, to: Vector3, fov: float) -> void:
				cam.fov = fov
				cam.look_at_from_position(stage.to_global(from), stage.to_global(to))
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			await shoot.call("_etu.png", Vector3(0, 1.2, -5.0), Vector3(0, 1.0, 0), 45.0)
			await shoot.call("_taka.png", Vector3(0, 1.3, 5.0), Vector3(0, 1.0, 0), 45.0)
			for k in ids.size():
				var hx := (k - 1.5) * 1.1
				await shoot.call("_paa%d.png" % k, Vector3(hx + 0.25, 1.72, -0.75), Vector3(hx, 1.62, 0), 30.0)
				await shoot.call("_paataka%d.png" % k, Vector3(hx - 0.35, 1.75, 0.8), Vector3(hx, 1.55, 0), 30.0)
			# Asun vaihto paikallaan: tuulipukuhahmo farkkuihin.
			Looks.outfit = "farkut"
			Looks.restyle_player(cs[0])
			await shoot.call("_vaihto.png", Vector3(-1.65, 1.2, -2.6), Vector3(-1.65, 1.0, 0), 45.0)
			Looks.outfit = "tuulipuku"
			get_tree().quit()
		"lavatoiveet":
			# Oulujärven lava: bändin iskelmätoiveet (äänitteet) ja DJ:n diskotoiveet, bändi vaihtaa biisin itse.
			var _save_bak := FileAccess.get_file_as_bytes(SAVE_PATH)
			mokki.ensure_built()  # mopomatka lähtee mökiltä
			day = 6
			clock_min = 21.5 * 60.0
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			money = 100.0
			var snap := func(name: String) -> void:
				for i in 25:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			_mopo_dismount()
			_enter_lava(true)
			var lg: Node3D = _lava_game
			var band: Node3D = lg._band
			for i in 10:
				await get_tree().process_frame
			print("TOIVEET ohjelmisto %d: %s" % [HumppaBand.repertoire().size(), HumppaBand.repertoire().map(func(sg): return sg.title)])
			for t in ["Pihalla tavataan", "Rasvanappi"]:
				if not HumppaBand.repertoire().any(func(sg: Dictionary) -> bool: return sg.title == t):
					print("TESTI VIKA lavan toivelistalta puuttuu %s" % t)
			print("TOIVEET bändi soittaa '%s' (%s), bpm %.0f, musiikki '%s'" % [band.current_song.get("title", ""),
				band.current_song.get("path", "synth"), band.bpm, Sfx._music_file])
			await press.call("forward")
			await press.call("back")
			await press.call("back")
			print("TOIVEET bändin lista auki %s, valinta %d" % [lg._menu >= 0, lg._menu])
			await snap.call("_bandilista.png")
			await press.call("interact")
			for i in 10:
				await get_tree().process_frame
			print("TOIVEET toivottu: bändi '%s', bpm %.0f, musiikki '%s', teksti '%s'" % [band.current_song.get("title", ""), band.bpm,
				Sfx._music_file, lg._info.text.get_slice("\n", 0)])
			await snap.call("_bandi.png")
			band._song_left = 0.05
			for i in 10:
				await get_tree().process_frame
			print("TOIVEET äänite loppui -> bändi '%s', musiikki '%s'" % [band.current_song.get("title", ""), Sfx._music_file])
			await press.call("back")
			await press.call("back")
			print("TOIVEET DJ:n lista auki %s (%s), valinta %d" % [lg._menu >= 0, lg._menu_kind, lg._menu])
			await snap.call("_djlista.png")
			await press.call("interact")
			for i in 10:
				await get_tree().process_frame
			print("TOIVEET DJ: tila %s/%s, musiikki '%s', teksti '%s'" % [lg._mode, lg._phase, Sfx._music_file, lg._info.text.get_slice("\n", 0)])
			await snap.call("_disko.png")
			for k in 3:
				for i in 60:
					await get_tree().process_frame
				print("TOIVEET disko kamera %s, minä %s" % [lg.to_local(lg._cam.global_position), lg._me.position])
				await snap.call("_disko%d.png" % (k + 1))
			lg._t = LavaGame.SONG
			for i in 5:
				await get_tree().process_frame
			lg._back_to_hall()
			for i in 10:
				await get_tree().process_frame
			print("TOIVEET takaisin saliin: bändi '%s', musiikki '%s'" % [band.current_song.get("title", ""), Sfx._music_file])
			lg._leave()
			var _sf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			_sf.store_buffer(_save_bak)
			_sf.close()
			get_tree().quit()
		"vaala_makasiini":
			# Vaalan makasiini aseman vieressä ulkoa (yltä, kadulta, takaovelta), takaoven vihje ja minipeli luukulta.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			if player != walker_out:
				_toggle_mount()
			_msg.text = ""
			_note.visible = false
			mokki.ensure_built()
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var mr: Node3D = vl.makasiini_root
			print("VAALA makasiini %s, ovi %s, asemalta %.0f m" % [mr.global_position if mr != null else null, vl.makasiini_door,
				vl.makasiini_door.distance_to(vl.station_door)])
			var cam := Camera3D.new()
			add_child(cam)
			cam.current = true
			var views := [["_ylla", Vector3(14, 34, 22), Vector3(0, 0, 0)], ["_kadulta", Vector3(6, 3.5, 18), Vector3(0, 2, 0)],
				["_takaovi", Vector3(-13, 2.6, 4), Vector3(-6, 1.6, 1.2)], ["_laituri", Vector3(10, 5, -16), Vector3(0, 2, 0)],
				["_asema", Vector3(-40, 14, 30), Vector3(0, 2, 0)]]
			for v in views:
				cam.look_at_from_position(mr.global_transform * (v[1] as Vector3), mr.global_transform * (v[2] as Vector3))
				for i in 15:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", v[0] + ".png"))
			cam.current = false
			cam.queue_free()
			var md: Vector3 = mopo_trip.to_global(vl.makasiini_door)
			if mopo_trip.on_foot == null:
				_mopo_dismount()
			mopo_trip.on_foot.global_position = md + Vector3(0, 0.5, 0)
			mopo_trip.on_foot.activate_camera()
			for i in 15:
				await get_tree().process_frame
			print("VAALA makasiinilla vihje '%s'" % mopo_trip.hint)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ovella.png"))
			_on_vaala_door("makasiini")
			for i in 200:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_luukku.png"))
			_rasva_game._done(true)
			for i in 10:
				await get_tree().process_frame
			print("VAALA rasvanappi viesti '%s', tila %s, jalan %s" % [_msg.text, state, mopo_trip.on_foot != null])
			var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
			f.store_buffer(saved)
			f.close()
			get_tree().quit()
		"mokkitynnyri", "mokkiuinti":
			# Tynnyrisaunan löylyt (Santtu tuo kaljat) tai Salmisen uinti ja sukeltelu: välianimaatio kuvina.
			_toggle_mount()
			var spot: Vector3 = mokki.barrel_door if scene == "mokkitynnyri" else mokki.beach_pos - Vector3(0, 0, 0)
			walker_out.global_position = mokki.gpos(spot + Vector3(0, 1.0, 0))
			for i in 30:
				await get_tree().physics_frame
			if scene == "mokkiuinti":
				var probe: Node3D = Looks.make(self, Cutscene.swim_look(Looks.player()))
				for an in ["Swim_Fwd", "Swim_Idle"]:
					probe.play(an, 0.0)
					probe.anim.advance(0.5)
					print("UINTI %s: pää y %.2f, lantio y %.2f, jalka y %.2f, pää z %.2f" % [an, probe.bone_position("Head").y,
						probe.bone_position("pelvis").y, probe.bone_position("foot_l").y, probe.bone_position("Head").z])
				probe.queue_free()
				_swim("Salminen", Vector3.ZERO)
			else:
				_barrel_sauna()
			print("VÄLIKUVA %s alkoi: %s, tila %s" % [scene, cutscene.busy, state])
			var k := 0
			while cutscene.busy and k < 40:
				await get_tree().create_timer(1.0).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%02d.png" % k))
				k += 1
			for i in 90:
				await get_tree().process_frame
			print("VÄLIKUVA %s loppui: tila %s, ohjaus %s, viesti '%s', viski %s" % [scene, state, player.controls_enabled,
				_msg.text.replace("\n", " | "), Mokki.viina_positions()[-1]])
			get_tree().quit()
		"mokkisalminen":
			# Jalan Salmisen rannalla, Ranta-Rosvolla ja Keskimmäisen laavulla: soratiet perille ja minikartta näkyvissä.
			_toggle_mount()
			for spot in [["_ranta", mokki.beach_pos], ["_rosvo", mokki.rosvo_pos], ["_laavu", mokki.laavu_fire]]:
				var lp: Vector3 = spot[1]
				walker_out.global_position = mokki.gpos(lp + Vector3(0, 1.0, 0))
				var sp := Vector2(lp.x, lp.z)
				var data: Dictionary = Mokki.map_data()
				var best := INF
				var near := Vector2.ZERO
				for r in data.roads:
					var pts: PackedVector2Array = r.pts
					for k in pts.size() - 1:
						var q := Geometry2D.get_closest_point_to_segment(sp, pts[k], pts[k + 1])
						if q.distance_to(sp) < best:
							best = q.distance_to(sp)
							near = q
				var face := Vector3(near.x - lp.x, 0, near.y - lp.z)
				walker_out.global_rotation.y = atan2(face.x, face.z) + mokki.global_rotation.y
				walker_out.activate_camera()
				for i in 30:
					await get_tree().process_frame
				print("SALMINEN %s: tiestä %.1f m, minikartta näkyy %s (mökin kartta %s), tila %s" % [spot[0], best, _minimap.visible,
					_minimap._near_mokki(), state])
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", spot[0] + ".png"))
			get_tree().quit()
		"mokkiajoalue":
			# Mopon ajoalue (vaala.gd drivable) kuvaksi ja kokeet: tieltä suoraan ja viistosti metsään, sekä
			# pysäköintipaikoilta liikkeelle.
			tilat.add("humala", -1.0)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var img := Image.create(vl._dnx, vl._dnz, false, Image.FORMAT_L8)
			for j in vl._dnz:
				for i in vl._dnx:
					img.set_pixel(i, j, Color.WHITE if vl._drive[j * vl._dnx + i] != 0 else Color.BLACK)
			img.save_png(path.replace(".png", "_maski.png"))
			print("AJO maski %d x %d, x0 %.1f z0 %.1f" % [vl._dnx, vl._dnz, vl._x0, vl._z0])
			for t in [[200, 90.0], [400, 60.0], [560, -90.0], [700, 35.0], [300, -20.0]]:
				var si: int = t[0]
				var d: Vector3 = vl.road_dir(si).rotated(Vector3.UP, deg_to_rad(t[1]))
				mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0)
				mp.rotation.y = atan2(-d.x, -d.z)
				mp.speed = 10.0
				Input.action_press("forward")
				for i in 60 * 4:
					await get_tree().physics_frame
				Input.action_release("forward")
				var ni: Array = vl.nearest(mp.position)
				print("AJO näyte %d kulma %+.0f: tiestä %.1f m, ajettava %s, pinta %d, nopeus %.1f km/h" % [si, t[1], ni[1],
					vl.drivable(mp.position.x, mp.position.z), vl.code_at(mp.position.x, mp.position.z), mp.speed * 3.6])
			var stops := {"siitari": vl.siitari_park, "lava": vl.lava_door, "kmarket": vl.kmarket_door, "mokki": vl.mokki_mopo}
			for d in vl.doors:
				stops[d.id] = d.pos
			for id in stops:
				var sp: Vector3 = stops[id]
				print("AJO pysäkki %s %s ajettava %s" % [id, sp, vl.drivable(sp.x, sp.z)])
			get_tree().quit()
		"mokkiuinti_mopo":
			# Mopolla Salmisen rannalle ja kaasu pohjassa kohti järveä, sitten E uimaan mopon selästä: mopon pitää
			# olla uinnin jälkeen näkyvissä kuivalla maalla kävelijän lähellä.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var bf: Transform3D = vl.beach_tf
			var start: Vector3 = bf * Vector3(0, 0, -12.0)
			mp.position = Vector3(start.x, vl.h(start.x, start.z) + 0.6, start.z)
			var lake: Vector3 = bf.basis * Vector3(0, 0, 1)
			mp.rotation.y = atan2(-lake.x, -lake.z)
			mp.activate_camera()
			Input.action_press("forward", 1.0)
			for i in 240:
				await get_tree().physics_frame
			Input.action_release("forward")
			for i in 30:
				await get_tree().physics_frame
			var lp: Vector3 = mp.position
			print("UINTI_MOPO rannalla %s: koodi %d, maasto %.2f vs vesi %.2f, vihje '%s'" % [lp, vl.code_at(lp.x, lp.z), vl.h(lp.x, lp.z),
				vl.beach_wl, mopo_trip.hint])
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			var k := 0
			while (cutscene.busy or state == "cutscene") and k < 60:
				await get_tree().create_timer(1.0).timeout
				k += 1
			for i in 60:
				await get_tree().physics_frame
			var q: Vector3 = mp.global_position
			print("UINTI_MOPO jälkeen: mopo %s näkyvä %s (vanhemmat näkyvät %s), prosessi %d, koodi %d, maasto %.2f, kävelijästä %.1f m, jalan %s, kamera %s" % [
				mp.position, mp.visible, mp.is_visible_in_tree(), mp.process_mode, vl.code_at(mp.position.x, mp.position.z),
				vl.h(mp.position.x, mp.position.z), q.distance_to(walker_out.global_position), mopo_trip.on_foot != null,
				get_viewport().get_camera_3d().get_parent().name])
			var cam := get_viewport().get_camera_3d()
			cam.look_at_from_position(walker_out.global_position + Vector3(0, 3, 0) - (bf.basis * Vector3(0, 0, 1)) * 6.0, q)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			get_tree().quit()
		"mokkiranta_vaala":
			# Mopomatkan Salmisen ranta: kyltti, pukukoppi ja penkki kuvina (rannan kehyksessä, +Z järvelle).
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var bf: Transform3D = vl.beach_tf
			for c in vl._north_rep.get_children():
				if c is Node3D and (c as Node3D).position.distance_to(bf.origin) < 25.0:
					var cp: Vector3 = (c as Node3D).position
					print("RANTA %s %s: maasto %.2f, koodi %d, vesi %.2f" % [c.get_class(), cp, vl.h(cp.x, cp.z), vl.code_at(cp.x, cp.z), vl.beach_wl])
			var rc := Camera3D.new()
			add_child(rc)
			rc.current = true
			for v in [["_maalta", Vector3(-6, 4, -22), Vector3(0, 0, -4)], ["_jarvelta", Vector3(4, 3, 14), Vector3(0, 1, -6)]]:
				rc.look_at_from_position(mopo_trip.to_global(bf * (v[1] as Vector3) + Vector3(0, bf.origin.y, 0) - Vector3(0, bf.origin.y, 0)),
					mopo_trip.to_global(bf * (v[2] as Vector3)), Vector3.UP)
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "%s.png" % v[0]))
			get_tree().quit()
		"kmarket_vaala":
			# Vaalan K-Market: parkkipaikka, taksitolppa ja mummot; taksivalikon hinnat, retki Manamansaloon ja paluu tolpalle.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var shot := func(tag: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % tag))
			var look := func(from: Vector3, to: Vector3, tag: String) -> void:
				var rc := Camera3D.new()
				add_child(rc)
				rc.current = true
				rc.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)
				for i in 8:
					await get_tree().process_frame
				await shot.call(tag)
				rc.queue_free()
			var tp: Vector3 = vl.vtaxi_pos
			var mp3: Vector3 = vl.mummot.position
			var kc: Vector3 = vl.kmarket_center
			kc.y = vl.h(kc.x, kc.z)  # kmarket_center on maan tasossa (y = 0), maasto on korkeammalla
			await look.call(kc + vl.kmarket_face * 22.0 + Vector3(0, 30, 0), kc + vl.kmarket_face * 8.0, "ylha")
			await look.call(mp3 + vl.kmarket_face * 6.0 + Vector3(2, 2.2, 0), mp3 + Vector3(0, 0.9, 0), "mummot")
			await look.call(tp + vl.kmarket_face * 7.0 + Vector3(0, 3.0, 0), tp - vl.kmarket_face * 2.0 + Vector3(0, 0.8, 0), "taksi")
			if mopo_trip.on_foot == null:
				_mopo_dismount()
			walker_out.global_position = vl.to_global(tp + Vector3(0, 0.6, 0))
			for i in 20:
				await get_tree().process_frame
			print("KMV vihje '%s'" % mopo_trip.hint)
			for o in _talk_options("taksi"):
				print("KMV valinta %s | %s | käytössä %s" % [o.id, o.text, o.enabled])
			money = 500.0
			for rid in ["manamansalo", "pyhakoski", "kajaani", "kalajoki", "hanhikivi"]:
				print("KMV hinta Vaalasta %s: %s, Saloisista %s" % [rid, Retket.tarjous(rid, true), Retket.tarjous(rid, false)])
			var t0 := clock_min
			var from := walker_out.global_position
			_taxi_retki("manamansalo")
			var k := 0
			while state != "in_retki" and k < 60:
				await get_tree().create_timer(1.0).timeout
				k += 1
			print("KMV retkellä: tila %s, rahat %.0f, kello +%.0f min" % [state, money, clock_min - t0])
			await shot.call("retki")
			retki_int.exited.emit()
			k = 0
			while state != "ulkona" and k < 60:
				await get_tree().create_timer(1.0).timeout
				k += 1
			print("KMV paluu: tila %s, etäisyys lähtöpaikasta %.1f m, kello +%.0f min, mopo parkissa %s, HUD %s" % [state, walker_out.global_position.distance_to(from), clock_min - t0, mopo_trip.on_foot != null, _hud.visible])
			# Mummot suuttuvat mopon ohituksesta.
			_mopo_remount()
			mopo_trip.mopo.global_position = vl.to_global(mp3 + vl.kmarket_face * 3.0 + Vector3(0, 0.5, 0))
			mopo_trip.mopo.speed = 9.0
			for i in 12:
				await get_tree().physics_frame
			print("KMV mummot suuttuneet: %s" % vl.mummot.is_angry())
			await get_tree().create_timer(3.0).timeout
			await shot.call("karkit")
			get_tree().quit()
		"satamatie":
			# Uusi Satamantie (kapea asfalttikatu K-Marketilta radan yli satamaan): kuvat _alku, _rata, _ylhaalta, _liittyma, _satama.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var look := func(from: Vector3, to: Vector3, tag: String) -> void:
				var rc := Camera3D.new()
				add_child(rc)
				rc.current = true
				rc.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)
				for i in 8:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % tag))
				rc.queue_free()
			var sat: Dictionary = {}
			for r in vl.data.side_roads:
				if r.get("name", "") == "Satamantie":
					sat = r
			var p0 := Vector2(sat.pts[0][0], sat.pts[0][1])
			var p1 := Vector2(sat.pts[sat.pts.size() / 3][0], sat.pts[sat.pts.size() / 3][1])
			var pm := (p0 + p1) / 2.0
			print("SATAMATIE pisteitä %d, katu %s" % [sat.pts.size(), sat.get("street", 0)])
			await look.call(Vector3(p0.x - 14, vl.h(p0.x, p0.y) + 6.0, p0.y - 10), Vector3(p0.x + 14, vl.h(p0.x, p0.y), p0.y + 24), "alku")
			await look.call(Vector3(p0.x - 30, vl.h(p0.x, p0.y) + 40.0, p0.y - 20), Vector3(p1.x, vl.h(p1.x, p1.y), p1.y), "ylhaalta")
			await look.call(Vector3(pm.x - 22, vl.h(pm.x, pm.y) + 4.0, pm.y - 22), Vector3(pm.x + 10, vl.h(pm.x, pm.y), pm.y + 10), "rata")
			var pj := Vector2(sat.pts[sat.pts.size() / 2][0], sat.pts[sat.pts.size() / 2][1])
			await look.call(Vector3(pj.x - 30, vl.h(pj.x, pj.y) + 30.0, pj.y - 30), Vector3(pj.x, vl.h(pj.x, pj.y), pj.y), "liittyma")
			get_tree().quit()
		"sahanranta":
			# Siirretty asema ja risteys, uusi satama ja Uiton sauna (vaala.gd _build_uitto): kuvat _asema, _risteys, _satama,
			# _uitto_*; E saunan ovella ja laiturilla (välianimaatiot, kuvat _sauna_*, _uinti_*). Lokiin ovet ja vihjeet.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var shot := func(tag: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % tag))
			var look := func(from: Vector3, to: Vector3, tag: String) -> void:
				var rc := Camera3D.new()
				add_child(rc)
				rc.current = true
				rc.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)
				for i in 8:
					await get_tree().process_frame
				await shot.call(tag)
				rc.queue_free()
			var doors: Dictionary = {}
			for d in vl.doors:
				doors[d.id] = d
			print("SAHANRANTA ovet: asema %s, uittosauna %s, uittouinti %s, satama %s, katko %s" % [
				doors.get("asema", {}).get("pos"), doors.get("uittosauna", {}).get("pos"), doors.get("uittouinti", {}).get("pos"),
				doors.get("satama", {}).get("pos"), vl.cache_pos])
			helena_vaalassa = OS.get_cmdline_user_args().has("--helena")  # Uiton sauna Helenan kanssa Santun sijaan
			var sd: Vector3 = doors.asema.pos
			await look.call(sd + Vector3(-30, 25, -45), sd + Vector3(0, 0, 0), "asema")
			await look.call(sd + Vector3(-95, 70, -40), sd + Vector3(-75, 0, 10), "risteys")
			await look.call(sd + Vector3(-60, 120, 20), sd + Vector3(-60, 0, 40), "risteys_ylhaalta")
			var sp: Vector3 = vl.siitari_park
			await look.call(sp + Vector3(-25, 40, -25), sp, "siitari_ylha")
			await look.call(sp + Vector3(-18, 5, 18), sp + Vector3(-8, 1, 0), "siitari_eteen")
			var rcn: Dictionary = vl.data.keskusta.asema.roundabout
			var rcp := Vector3(rcn.c[0], vl.h(rcn.c[0], rcn.c[1]), rcn.c[1])
			await look.call(rcp + Vector3(0, 40, 22), rcp, "risteys_zabuki")
			var ud: Vector3 = doors.uittosauna.pos
			var dd := Vector3(vl.uitto_dir.x, 0, vl.uitto_dir.y)
			var sdv := dd.cross(Vector3.UP)
			await look.call(ud + Vector3(0, 60, 0) - dd * 20.0, ud, "uitto_yla")
			await look.call(ud + dd * 9.0 + sdv * 6.0 + Vector3(0, 2.5, 0), ud - dd * 5.0 + Vector3(0, 1.4, 0), "uitto_sauna")
			await look.call(ud + dd * 14.0 - sdv * 12.0 + Vector3(0, 3.5, 0), ud - dd * 4.0 - sdv * 9.0 + Vector3(0, 1.2, 0), "uitto_makasiini")
			var pd: Vector3 = doors.uittouinti.pos
			await look.call(pd + dd * 9.0 + sdv * 5.0 + Vector3(0, 2.5, 0), pd - dd * 1.0 + Vector3(0, 0.5, 0), "uitto_laituri")
			await look.call(pd + dd * 3.5 + sdv * 3.0 + Vector3(0, 1.8, 0), pd + Vector3(0, 0.4, 0), "uitto_tikkaat")
			await look.call(doors.satama.pos + Vector3(0, 45, 0) - Vector3(vl.satama_dir.x, 0, vl.satama_dir.y) * 30.0, doors.satama.pos, "satama")
			# E saunan ovella.
			if mopo_trip.on_foot == null:
				_mopo_dismount()
			walker_out.global_position = vl.to_global(ud + Vector3(0, 0.6, 0))
			for i in 20:
				await get_tree().process_frame
			print("SAHANRANTA sauna vihje '%s'" % mopo_trip.hint)
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			var k := 0
			while not (cutscene.busy or state == "cutscene") and k < 30:
				await get_tree().create_timer(0.2).timeout
				k += 1
			for t in 8:
				await get_tree().create_timer(3.0).timeout
				await shot.call("sauna_%d" % t)
			k = 0
			while (cutscene.busy or state == "cutscene") and k < 90:
				await get_tree().create_timer(1.0).timeout
				k += 1
			print("SAHANRANTA sauna valmis (%d s), tila %s, stressi %.2f" % [k, state, tilat.value("stressi")])
			walker_out.global_position = vl.to_global(pd + Vector3(0, 0.6, 0))
			for i in 20:
				await get_tree().process_frame
			print("SAHANRANTA uinti vihje '%s'" % mopo_trip.hint)
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			k = 0
			while not (cutscene.busy or state == "cutscene") and k < 30:
				await get_tree().create_timer(0.2).timeout
				k += 1
			for t in 5:
				await get_tree().create_timer(3.0).timeout
				await shot.call("uinti_%d" % t)
			k = 0
			while (cutscene.busy or state == "cutscene") and k < 90:
				await get_tree().create_timer(1.0).timeout
				k += 1
			print("SAHANRANTA uinti valmis (%d s), tila %s" % [k, state])
			get_tree().quit()
		"uittorinne":
			# Uiton saunan rinne: törmäyssäteen osumakorkeus vs. h() pitkin linjaa saunan ovelta rantaan (TESTI VIKA, jos ero > 5 cm).
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for i in 10:
				await get_tree().physics_frame
			var ud: Vector3 = vl.uitto_door
			var dd := Vector3(vl.uitto_dir.x, 0, vl.uitto_dir.y)
			var sdv := dd.cross(Vector3.UP)
			var space := get_viewport().world_3d.direct_space_state
			var worst := 0.0
			for sv in [-3.0, 0.0, 3.0]:
				var row := []
				for t in range(-4, 16):
					var lp: Vector3 = ud + dd * float(t) + sdv * sv
					var gp: Vector3 = vl.to_global(Vector3(lp.x, vl.h(lp.x, lp.z), lp.z))
					var q := PhysicsRayQueryParameters3D.create(gp + Vector3(0, 50, 0), gp - Vector3(0, 50, 0), 0xFFFFFFFF)
					var r := space.intersect_ray(q)
					if r.is_empty():
						row.append("%d:-" % t)
						continue
					var gh: float = vl.to_local(r.position).y
					var diff: float = gh - vl.h(lp.x, lp.z)
					worst = maxf(worst, absf(diff))
					row.append("%d:%+.2f" % [t, diff])
				print("UITTORINNE sivu %.0f törmäys-h: %s" % [sv, " ".join(row)])
			print("UITTORINNE suurin ero %.2f m" % worst)
			if mopo_trip.on_foot == null:
				_mopo_dismount()
			var uc := Camera3D.new()
			add_child(uc)
			uc.current = true
			for t in [1.0, 4.0, 7.0, 10.0]:
				var wp: Vector3 = ud + dd * t
				walker_out.global_position = vl.to_global(Vector3(wp.x, vl.h(wp.x, wp.z) + 0.6, wp.z))
				for i in 30:
					await get_tree().physics_frame
				var wl: Vector3 = vl.to_local(walker_out.global_position)
				print("UITTORINNE hahmo t=%.0f: jalan y - h = %+.3f, rinne %.0f°" % [t, wl.y - vl.h(wl.x, wl.z),
					rad_to_deg(atan2(vl.h(wl.x + dd.x, wl.z + dd.z) - vl.h(wl.x - dd.x, wl.z - dd.z), 2.0))])
				uc.look_at_from_position(walker_out.global_position + sdv * 3.0 + Vector3(0, 0.5, 0), walker_out.global_position + Vector3(0, 0.6, 0))
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_t%d.png" % int(t)))
			get_tree().quit()
		"satama":
			# Mopolla satamaan, E laiturilla, autopilotti ajaa veneen kaakkoon kartan reunaan ja takaisin laiturille.
			# Lokiin törmäykset, huippunopeus, humala ja kello; kuvat _satama, _laituri, _kyltti, _vene_*, _ajo, _kaanne, _reuna, _kartta.
			var saved_sat := FileAccess.get_file_as_bytes(SAVE_PATH)
			tilat.add("humala", -1.0)
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var sdoor := Vector3.INF
			for d in vl.doors:
				if d.id == "satama":
					sdoor = d.pos
			if sdoor == Vector3.INF:
				print("SATAMA: ei ovea")
				get_tree().quit()
				return
			var shot := func(tag: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % tag))
			var look := func(from: Vector3, to: Vector3, tag: String) -> void:
				var rc := Camera3D.new()
				add_child(rc)
				rc.current = true
				rc.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)
				for i in 8:
					await get_tree().process_frame
				await shot.call(tag)
				rc.queue_free()
			var tf: Transform3D = vl.satama_boat_tf
			var bp: Vector3 = tf.origin
			var up := Vector3(0, 1, 0)
			await look.call(vl.satama_park + Vector3(0, 40, 0) + vl.satama_dir.x * Vector3(1, 0, 0) * -30.0, bp, "satama")
			await look.call(vl.satama_door + Vector3(vl.satama_dir.x, 0, vl.satama_dir.y) * -6.0 + Vector3(0, 3.5, 0), vl.satama_dock, "laituri")
			await look.call(vl.satama_park + up * 2.0 + Vector3(vl.satama_dir.x, 0, vl.satama_dir.y) * -8.0, vl.satama_park + up * 2.4, "kyltti")
			for v in [["sivu", Vector3(5.5, 1.8, 0)], ["pera", Vector3(0, 2.2, 6.5)], ["keula", Vector3(0, 2.0, -7.0)], ["yla", Vector3(0.1, 8.0, 0.1)]]:
				await look.call(bp + tf.basis * (v[1] as Vector3), bp + up * 0.8, "vene_" + v[0])
			var hum0: float = tilat.value("humala")
			# Mopo laiturin juureen ja E.
			if mopo_trip.on_foot != null:
				walker_out.global_position = mopo_trip.to_global(sdoor + Vector3(1.5, 0.6, 0))
			else:
				mopo_trip.mopo.position = sdoor + Vector3(1.5, 0.8, 0)
			if mopo_trip.on_foot == null:
				_mopo_dismount()
			for i in 20:
				await get_tree().process_frame
			print("SATAMA vihje '%s'" % mopo_trip.hint)
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().create_timer(0.8).timeout
			var game: Node = null
			for c in vl.get_children():
				if c is Muskelivene:
					game = c
			if game == null:
				print("SATAMA: ajoa ei käynnistynyt, tila %s" % state)
				get_tree().quit()
				return
			print("SATAMA ajossa: tila %s, hud %s, mopo parkissa" % [state, _hud.visible])
			# Kohde: kaakkoon kauimpana oleva ruutu, jonne näkölinja on vapaa; valitaan uudelleen joka sekunti.
			var best_far := 0.0
			var bumps := 0
			var peak := 0.0
			var edge_hit := false
			var stuck := 0.0
			var last_p: Vector3 = game._pos
			var phase := "ulos"
			var trail: Array[Vector2] = []  # menoreitti: takaisin ajetaan samaa reittiä (ranta voi olla suoran välissä)
			var t_all := 0.0
			var back_until := 0.0
			var shots_done := {}
			while t_all < 240.0:
				var gp: Vector3 = game._pos
				var los := func(a: Vector2, b: Vector2) -> bool:
					var n := int(a.distance_to(b) / 8.0) + 1
					for i in range(1, n + 1):
						var q := a.lerp(b, float(i) / n)
						if not vl.boat_free(q.x, q.y):
							return false
					return true
				var goal := Vector2.ZERO
				if phase == "ulos" and t_all > 90.0:  # testin aikaraja: käännytään takaisin, jotta paluu ehtii
					phase = "takaisin"
				if phase == "ulos":
					var sc := -INF
					for a in 48:
						var ang := TAU * a / 48.0
						for dist in [60.0, 150.0, 300.0, 600.0, 1200.0]:
							var q: Vector2 = Vector2(gp.x, gp.z) + Vector2(cos(ang), sin(ang)) * dist
							if los.call(Vector2(gp.x, gp.z), q):
								var s: float = (q - Vector2(bp.x, bp.z)).dot(Vector2(1, 1).normalized())
								if s > sc:
									sc = s
									goal = q
					best_far = maxf(best_far, Vector2(gp.x - bp.x, gp.z - bp.z).length())
					if trail.is_empty() or Vector2(gp.x, gp.z).distance_to(trail[-1]) > 30.0:
						trail.append(Vector2(gp.x, gp.z))
					if goal == Vector2.ZERO or (goal - Vector2(gp.x, gp.z)).length() < 40.0:
						edge_hit = true
						await shot.call("reuna")
						phase = "takaisin"
				if phase == "takaisin":
					while not trail.is_empty() and Vector2(gp.x, gp.z).distance_to(trail[-1]) < 25.0:
						trail.pop_back()
					goal = trail[-1] if not trail.is_empty() else Vector2(game.start.origin.x, game.start.origin.z)
					if trail.is_empty() and Vector2(gp.x, gp.z).distance_to(Vector2(game.start.origin.x, game.start.origin.z)) < 4.5 and absf(game._speed) < 1.5:
						Input.action_release("forward")
						Input.action_release("left")
						Input.action_release("right")
						print("DBGS ennen E: tila %s speed %.2f near %s t %.1f" % [game._state, game._speed, game._near_dock(), game._t])
						Input.action_press("interact")
						await get_tree().create_timer(0.2).timeout  # kestää yli fysiikkatikin (is_just_pressed)
						Input.action_release("interact")
						break
				var to := goal - Vector2(gp.x, gp.z)
				var want := atan2(-to.x, -to.y)
				var err := wrapf(want - game._yaw, -PI, PI)
				Input.action_release("left")
				Input.action_release("right")
				if err > 0.08:
					Input.action_press("left")
				elif err < -0.08:
					Input.action_press("right")
				var dist_goal := to.length()
				if t_all < back_until:  # reunasta peruutetaan ensin irti
					Input.action_release("forward")
					Input.action_press("back")
					Input.action_press("left")
					await get_tree().create_timer(0.25).timeout
					t_all += 0.25
					continue
				if phase == "takaisin" and trail.is_empty() and dist_goal < 40.0 and absf(game._speed) > 3.0:
					Input.action_release("forward")
					Input.action_press("back")
				elif absf(err) < 1.2 or absf(game._speed) < 3.0:  # paikallaan ei käännytä: kaasu ensin
					Input.action_release("back")
					Input.action_press("forward")
				else:
					Input.action_release("forward")
				peak = maxf(peak, absf(game._speed))
				if game._bump_cd > 0.55:
					bumps += 1
				stuck = stuck + 0.25 if (gp - last_p).length() < 0.3 else 0.0
				last_p = gp
				if stuck > 8.0 and phase == "ulos" and best_far > 300.0:
					edge_hit = true  # kartan reuna: vene ei pääse pidemmälle, käännytään takaisin
					await shot.call("reuna")
					phase = "takaisin"
					stuck = 0.0
					back_until = t_all + 4.0
				if stuck > 8.0:
					print("SATAMA: jumissa kohdassa %s" % gp)
					break
				if peak > 12.0 and not shots_done.has("ajo") and absf(game._speed) > 12.0:
					shots_done["ajo"] = true
					await shot.call("ajo")
				if absf(game._roll) > 0.12 and not shots_done.has("kaanne"):
					shots_done["kaanne"] = true
					await shot.call("kaanne")
				if phase == "ulos" and not shots_done.has("kartta") and t_all > 6.0:
					shots_done["kartta"] = true
					await shot.call("minikartta")
				await get_tree().create_timer(0.25).timeout
				t_all += 0.25
			for a in ["forward", "back", "left", "right"]:
				Input.action_release(a)
			await get_tree().create_timer(6.0 if phase == "takaisin" else 1.5).timeout  # laituriin liukuminen kestää
			print("SATAMA ajo: %.0f s, huippu %.0f km/h, törmäyksiä %d, kauimmas %.0f m, reunakosketus %s, vaihe %s" % [t_all, peak * 3.6, bumps, best_far, edge_hit, phase])
			print("SATAMA lopussa: tila %s, ajo vielä %s, humala %.2f -> %.2f, mopo %s, jalan %s" % [state, is_instance_valid(game) and game.is_inside_tree(), hum0, tilat.value("humala"), mopo_trip.mopo.position, mopo_trip.on_foot != null])
			_save_game()
			print("SATAMA tallennus ok, tila %s" % state)
			await shot.call("loppu")
			if not saved_sat.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_sat)
			get_tree().quit()
		"mokkijarvi_e":
			# Mopomatkalla järviseudun E-kohteet: viskikätkö, tynnyrisauna, makkaranpaisto, uinti ja kalastus.
			# Tallennus palautetaan lopuksi (kätkön avaus tallentaa).
			var saved_cfg := FileAccess.get_file_as_bytes(SAVE_PATH)
			tilat.add("humala", -1.0)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			viina_found.erase("viski")
			has_sausage = true
			var state0 := state
			for id in ["viski", "tynnyrisauna", "laavu", "salminen", "kalastus"]:
				var dpos := Vector3.INF
				for d in vl.doors:
					if d.id == id:
						dpos = d.pos
				if dpos == Vector3.INF:
					print("JARVI_E %s: ei ovea" % id)
					continue
				var back := Vector3(1.5, 0, 0)
				if id == "salminen":
					# Mopolla järveen ja sieltä uimaan: mopo ei saa jäädä veteen.
					if mopo_trip.on_foot != null:
						_mopo_remount()
					mp.position = vl.beach_tf.origin + vl.beach_tf.basis * Vector3(0, 0, 3.0) + Vector3(0, 0.3, 0)
					mp.speed = 0.0
					mp.velocity = Vector3.ZERO
					print("JARVI_E mopo järvessä: koodi %d, ajettava %s" % [vl.code_at(mp.position.x, mp.position.z), vl.drivable(mp.position.x, mp.position.z)])
					back = Vector3.INF
				if back == Vector3.INF:
					pass
				elif mopo_trip.on_foot != null:
					walker_out.global_position = mopo_trip.to_global(dpos + back + Vector3(0, 0.6, 0))
					walker_out.velocity = Vector3.ZERO
				else:
					mp.position = dpos + back + Vector3(0, 0.8, 0)
					mp.speed = 0.0
					mp.velocity = Vector3.ZERO
				for i in 20:
					await get_tree().process_frame
				var hint0: String = mopo_trip.hint
				Input.action_press("interact")
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release("interact")
				var started := state
				var k := 0
				while (cutscene.busy or state != state0) and k < 60:
					await get_tree().create_timer(1.0).timeout
					if k == 3 or (k == 8 and id != "kalastus"):
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s%d.png" % [id, k]))
					if id == "kalastus" and k == 4:
						for c in vl.get_children():
							for g in c.get_children():
								if g is FishGame:
									g.finished.emit([])
					k += 1
				for i in 10:
					await get_tree().process_frame
				print("JARVI_E %s: vihje '%s', tila %s -> %s, %d s, matka käynnissä %s, viesti '%s'" % [id, hint0, started, state, k,
					mopo_trip.active, _msg.text.replace("\n", " | ")])
				if id == "salminen":
					print("JARVI_E mopo uinnin jälkeen %s: koodi %d (vesi %d), ajettava %s, jalan %s" % [mp.position, vl.code_at(mp.position.x, mp.position.z),
						vl.WATER, vl.drivable(mp.position.x, mp.position.z), mopo_trip.on_foot != null])
			print("JARVI_E viski löydetty %s, vihje nyt '%s', jalan %s" % ["viski" in viina_found, mopo_trip.hint, mopo_trip.on_foot != null])
			var vt: Node3D = vl.train
			print("JARVI_E juna: laituri %.0f m, reitti alkaa x %.0f" % [vl.station_t, vt.path[0].x])
			if not saved_cfg.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_cfg)
			get_tree().quit()
		"mokkimopo_jarviseutu":
			# Risteyksestä mopolla: vasemmalle asfalttia Ranta-Rosvolle ja Salmisen rannalle, suoraan soratietä
			# tynnyrisaunan ovelle (vaala.gd _plan_north). Ajo seuraa tietä; perillä kuva mopon takaa.
			tilat.add("humala", -1.0)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var roads := {}
			for r in vl.north_roads:
				roads[r.name] = r.pts
			var branch := PackedVector2Array()
			for br in vl.data.branches:
				if br.name == "Neittäväntie":
					for q in br.pts:
						branch.append(Vector2(q[0], q[2]))
			var upto := func(line: PackedVector2Array, goal: Vector2) -> PackedVector2Array:
				var bi := 0
				for i in line.size():
					if line[i].distance_to(goal) < line[bi].distance_to(goal):
						bi = i
				return line.slice(0, bi + 1)
			# Jokainen tien näyte ajoalueella ja kuivalla (tiivistetyllä järviseudulla tie kulkee järvien pintaa alempana).
			for rn in roads:
				var pl: PackedVector2Array = roads[rn]
				var bad := Array(pl).filter(func(q: Vector2) -> bool: return not vl.drivable(q.x, q.y) or vl.wet(q.x, q.y, 0.25))
				print("JARVI tie %s: %d / %d näytettä ajokelvottomia" % [rn, bad.size(), pl.size()])
			var asph: PackedVector2Array = roads["Nuojuankoskentie"]
			var rspur: PackedVector2Array = roads["Ranta-Rosvo"]
			var bspur: PackedVector2Array = roads["Salmisen uimaranta"]
			var legs := [
				["rosvo", branch + upto.call(asph, rspur[0]) + rspur, Vector2(vl.rosvo_pos.x, vl.rosvo_pos.z)],
				["ranta", upto.call(asph, bspur[0]).slice(upto.call(asph, rspur[0]).size()) + bspur, Vector2(vl.beach_pos.x, vl.beach_pos.z)],
				["sauna", roads["Keskimmäisentie"] + PackedVector2Array([Vector2(vl.barrel_door.x, vl.barrel_door.z)]),
					Vector2(vl.barrel_door.x, vl.barrel_door.z)],
			]
			for leg in legs:
				var line: PackedVector2Array = leg[1]
				var goal: Vector2 = leg[2]
				if true:
					var d0 := (line[2] - line[0]).normalized()
					mp.position = Vector3(line[0].x, vl.h(line[0].x, line[0].y) + 0.6, line[0].y)
					mp.rotation.y = atan2(-d0.x, -d0.y)
					mp.speed = 0.0
				var at := 0
				var stuck := 0
				var off := 0
				var t0 := Time.get_ticks_msec()
				for i in 60 * 120:
					await get_tree().physics_frame
					var p2 := Vector2(mp.position.x, mp.position.z)
					while at < line.size() - 1 and line[at].distance_to(p2) < 6.0:
						at += 1
					var want := Vector3(line[at].x - p2.x, 0, line[at].y - p2.y)
					var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
					Input.action_press("forward", 0.55 if absf(err) < 0.5 else 0.3)
					Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
					Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
					stuck = stuck + 1 if absf(mp.speed) < 0.5 else 0
					if not vl.drivable(p2.x, p2.y):
						off += 1
					if i % 300 == 0:
						print("JARVI %s %3d s: piste %d/%d, %.0f km/h, %s, pinta %d, maasto %d" % [leg[0], i / 60, at, line.size(), mp.speed * 3.6,
							mopo_trip.status.replace("\n", " / "), vl.drive_code(mp.position), off])
					if p2.distance_to(goal) < 3.5 or stuck > 240:
						break
				Input.action_release("forward")
				Input.action_release("left")
				Input.action_release("right")
				for i in 40:
					await get_tree().physics_frame
				var p2 := Vector2(mp.position.x, mp.position.z)
				print("JARVI %s: perillä %s (%.1f m kohteesta), aika %.0f s, jumissa %s, ajoalueen ulkona %d ruutua, tie '%s'" % [leg[0],
					p2.distance_to(goal) < 4.5, p2.distance_to(goal), (Time.get_ticks_msec() - t0) / 1000.0, stuck > 240, off,
					mopo_trip.status.replace("\n", " / ")])
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % leg[0]))
			# Yleiskuva järviseudusta ylhäältä.
			var oc := Camera3D.new()
			oc.far = 3000.0
			add_child(oc)
			oc.global_position = mopo_trip.to_global(Vector3(-120, 420, -330))
			oc.look_at(mopo_trip.to_global(Vector3(-120, 130, -520)), Vector3.FORWARD)
			oc.current = true
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ylhaalta.png"))
			get_tree().quit()
		"mokkimopo_paluu":
			# Paluu Siitarista mökille täysillä oikealla kaistalla (ilman liikennettä): pysähdykset ja seinäosumat,
			# erityisesti Oulujoen sillalla.
			tilat.add("humala", -1.0)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var si: int = vl.road.size() - 12
			var d: Vector3 = -vl.road_dir(si)
			mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0) + d.cross(Vector3.UP) * 1.6
			mp.rotation.y = atan2(-d.x, -d.z)
			Input.action_press("forward")
			var last := si
			var slow := 0
			var walls := {}
			var stuck_at := -1
			var t0 := Time.get_ticks_msec()
			for i in 60 * 400:
				await get_tree().physics_frame
				var ni: Array = vl.nearest(mp.position)
				if ni[0] >= 0:
					last = mini(last, ni[0])
				var li := maxi(last - 3, 0)
				var lane: Vector3 = vl.road_pos(li) - vl.road_dir(li).cross(Vector3.UP) * 1.6
				var want := Vector3(lane.x - mp.position.x, 0, lane.z - mp.position.z)
				var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
				Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
				Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				if mp.is_on_wall():
					walls[last] = true
				slow = slow + 1 if absf(mp.speed) < 0.6 else 0
				if slow == 60:
					print("PALUU pysähtyi näytteellä %d (%s), y %.2f tie %.2f, paikka %s" % [last, vl.road_names[last], mp.position.y,
						vl.road_pos(last).y, mp.position])
					var fw3 := -mp.global_transform.basis.z
					var prow := ""
					for a: float in [0.0, 0.45, -0.45, 1.1, -1.1, 1.57, -1.57, 3.14]:
						var dd := Vector2(fw3.x, fw3.z).normalized().rotated(a)
						var qq := Vector2(mp.position.x, mp.position.z) + dd * 1.0
						prow += " %+.2f:%s" % [a, "#" if vl.drivable(qq.x, qq.y) else "."]
					var col := mp.get_last_slide_collision()
					print("PALUU jumi: ajettava %s, reuna %.2f, nopeus %.2f, suunta %s, kokeet%s, seinä %s, osuma %s, kaasu %.2f" % [
						vl.drivable(mp.position.x, mp.position.z), mp._curb, mp.speed, fw3, prow, mp.is_on_wall(),
						"" if col == null else "%s %s" % [col.get_collider(), col.get_normal()], Input.get_axis("back", "forward")])
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_jumi.png"))
				if i % 300 == 0:
					print("PALUU %3d s: näyte %d, %.1f km/h, tiestä %.1f m, y %.2f" % [i / 60, last, mp.speed * 3.6, ni[1], mp.position.y])
				if last <= 20 or slow > 300 or (i % 1200 == 0 and i > 0 and last == stuck_at):
					break
				if i % 1200 == 0:
					stuck_at = last  # 20 s samassa kohdassa = jumissa
			Input.action_release("forward")
			Input.action_release("left")
			Input.action_release("right")
			print("PALUU loppu: näyte %d, aika %.0f s, seinäosumat näytteillä %s" % [last, (Time.get_ticks_msec() - t0) / 1000.0,
				str(walls.keys())])
			get_tree().quit()
		"mokkimopo_silta", "mokkimopo_kanni":
			# mokkimopo_silta: oikealla kaistalla täysillä Oulujoen sillan yli (ei porrasta sillan päissä), kuva kannelta.
			# mokkimopo_kanni: humala 0,8, kaasu pohjassa ilman ohjausta: kuinka pian mopo on ojassa.
			var kanni := scene == "mokkimopo_kanni"
			tilat.add("humala", -1.0)
			if kanni:
				tilat.add("humala", 0.8)
			_start_mopo()
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			var crashes := [0]
			print("MOPO humala %.2f" % mp.drunk)
			mopo_trip.crashed.connect(func(r: String) -> void:
				crashes[0] += 1
				print("MOPO kumoon (%s) näyte %d" % [r, vl.nearest(mp.position)[0]]))
			var b0 := int(vl.data.bridges[0][0])
			var si := b0 - 30 if not kanni else 480
			for car in mopo_trip._cars:  # ilman liikennettä: mitataan pelkkää ajamista
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var d: Vector3 = vl.road_dir(si)
			mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0) + d.cross(Vector3.UP) * 1.6
			mp.rotation.y = atan2(-d.x, -d.z)
			mp.speed = 12.0
			Input.action_press("forward")
			for i in 60 * 12:
				await get_tree().physics_frame
				if not kanni:
					# Pidä oikea kaista: ohjaa kohti kaistan keskiviivaa.
					var ni: Array = vl.nearest(mp.position)
					var lane: Vector3 = vl.road_pos(ni[0] + 3) + vl.road_dir(ni[0] + 3).cross(Vector3.UP) * 1.6
					var want := Vector3(lane.x - mp.position.x, 0, lane.z - mp.position.z)
					var err := (-mp.global_transform.basis.z).signed_angle_to(want, Vector3.UP)
					Input.action_press("left", clampf(err * 3.0, 0.0, 1.0))
					Input.action_press("right", clampf(-err * 3.0, 0.0, 1.0))
				if i % 60 == 0:
					print("MOPO %2d s: näyte %d, %.1f km/h, y %.2f, tiestä %.1f m, pinta %d, seinä %s, ohjaus %s, kaatunut %s" % [i / 60, vl.nearest(mp.position)[0], mp.speed * 3.6, mp.position.y,
						vl.nearest(mp.position)[1], vl.code_at(mp.position.x, mp.position.z), mp.is_on_wall(), mp.controls_enabled, mp.fallen])
				if not kanni and vl.nearest(mp.position)[0] == b0 + 10:
					Input.action_release("forward")
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path)
			Input.action_release("forward")
			print("MOPO loppu: näyte %d (silta %s), kaatumisia %d" % [vl.nearest(mp.position)[0], vl.data.bridges[0], crashes[0]])
			if kanni:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path)
			get_tree().quit()
		"mokkilahto":
			# Mopomatkan lähtö: _1 mökin mopopaikalta (pelaaja jalan, mopo parkissa), _2 heti kartan vaihduttua
			# mopon kameralla, _3 ylhäältä Vaalan lähtöpaikasta, _4 mökin piha ylhäältä vertailuun.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.0, 0.5, 0.0))
			walker_out.rotation.y = mokki.rotation.y + PI * 0.9
			var shot := func(name: String) -> void:
				for i in 40:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_msg.text = ""
			_note.visible = false
			await shot.call("_1.png")
			var top := Camera3D.new()
			top.far = 2000.0
			add_child(top)
			top.look_at_from_position(mokki.gpos(Mokki.MOPO_LOCAL) + Vector3(0, 45, 35), mokki.gpos(Mokki.MOPO_LOCAL))
			top.current = true
			await shot.call("_4.png")
			_start_mopo()
			_msg.text = ""
			_note.visible = false
			await shot.call("_2.png")
			var mp: CharacterBody3D = mopo_trip.mopo
			top.look_at_from_position(mp.global_position + Vector3(0, 45, 35), mp.global_position)
			top.current = true
			await shot.call("_3.png")
			print("LAHTO mopo vaalassa ", mopo_trip.to_local(mp.global_position), " näyte ", mopo_trip._sample, " ", mopo_trip.status.replace("\n", " | "))
		"mokkiviina":
			# Viinakätköjen etäisyys lähimpään rakennukseen (negatiivinen = sisällä) ja korkeus maasta.
			var data: Dictionary = Mokki.map_data()
			var vp: Array[Vector2] = Mokki.viina_positions()
			for i in vp.size():
				var p: Vector2 = vp[i]
				var best := INF
				for bd in data.buildings:
					var poly: PackedVector2Array = bd.poly
					if poly.size() < 3:
						continue
					var d := INF
					for k in poly.size():
						var c := Geometry2D.get_closest_point_to_segment(p, poly[k], poly[(k + 1) % poly.size()])
						d = minf(d, p.distance_to(c))
					if Geometry2D.is_point_in_polygon(p, poly):
						d = -d
					best = minf(best, d)
				var e := 1.5
				var sl := rad_to_deg(atan(Vector2(Mokki.h(p.x + e, p.y) - Mokki.h(p.x - e, p.y), Mokki.h(p.x, p.y + e) - Mokki.h(p.x, p.y - e)).length() / (2.0 * e)))
				print("VIINA %d %s: lähin rakennus %.1f m, rinne %.0f°" % [i, p, best, sl])
		"rintamus":
			# Meteorologin (tai --sinikka: Sinikan) vartalo sivulta: rintamus 0 ja säädetty arvo rinnakkain.
			var NewsScreen := load("res://scripts/news_screen.gd")
			var stage := Node3D.new()
			add_child(stage)
			stage.global_position = Vector3(5000, 0, 5000)
			var lamp := DirectionalLight3D.new()
			lamp.rotation_degrees = Vector3(-35, 30, 0)
			stage.add_child(lamp)
			var who := "sinikka" if "--sinikka" in OS.get_cmdline_user_args() else "meteorologi"
			for i in 2:
				var look: Dictionary = (Looks.SINIKKA if who == "sinikka" else NewsScreen.METEOROLOGI).duplicate()
				if i == 0:
					look["bust"] = 0.0
				var c: Node3D = Looks.make(stage, look)
				c.position = Vector3(-0.6 + i * 1.2, 0, 0)
				c.rotation.y = PI * 0.5  # sivuttain kameraan
				c.play("Idle", 0.0)
			var cam := Camera3D.new()
			cam.fov = 35.0
			stage.add_child(cam)
			cam.look_at_from_position(stage.global_position + Vector3(0, 1.3, 3.2), stage.global_position + Vector3(0, 1.2, 0))
			cam.current = true
			_hud.visible = false
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			# Lähikuvat rintojen muodosta (poimut): kumpikin hahmo sivulta ja vinosti edestä alhaalta.
			var nodes: Array = stage.get_children().filter(func(n): return n.has_method("play"))
			for i in nodes.size():
				var c: Node3D = nodes[i]
				var at: Vector3 = c.global_position + Vector3(0, 1.22, 0)
				for k in [["sivu", Vector3(0, 0.0, 0.75)], ["ala", Vector3(-0.45, -0.25, 0.4)]]:
					cam.fov = 30.0
					c.rotation.y = PI * 0.5 if k[0] == "sivu" else PI
					cam.look_at_from_position(at + k[1], at, Vector3.UP)
					for f in 6:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d_%s.png" % [i, k[0]]))
		"uutiset_kuva":
			# Jaettava kuva Kymppiuutisten lopusta: sankari sohvalla, tölkki käsinojalla ja studio telkkarissa.
			cutscene.news_tape("", func() -> void: pass)
			while cutscene.news_view == null or cutscene.news_view.seg != "studio":
				await get_tree().process_frame
			await get_tree().create_timer(1.2, true, false, true).timeout
			cutscene._layer.visible = false
			var shot_cam := Camera3D.new()
			shot_cam.fov = 42.0
			cutscene.add_child(shot_cam)
			var r: Vector3 = cutscene.TV_ROOM
			shot_cam.fov = 44.0
			shot_cam.look_at_from_position(r + Vector3(2.3, 1.45, 3.05), r + Vector3(0.15, 0.85, -0.9), Vector3.UP)
			shot_cam.current = true
			var news: SubViewport = cutscene.news_view
			news.seg = "studio"
			news.headline = "Kaljan hinta nousee taas"
			news.talk = true
			# Iltatunnelma: ympäristövalo himmeäksi ilman taivasta, huonetta valaisevat telkkarin hehku ja jalkalamppu.
			var e: Environment = cutscene.env
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.35, 0.4, 0.6)
			e.ambient_light_energy = 0.35
			e.fog_enabled = false
			_sun.visible = false
			_hud.visible = false
			_note.visible = false
			_msg.text = ""
			for i in 20:
				news.seg = "studio"  # kohtaus etenee taustalla: ruutu pidetään studiossa
				cutscene._layer.visible = false
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kuva.png"))
			# Sama kuva loppukohtauksen otsikkopalkilla ja onnellisen lopun tekstillä (ilman elokuvapalkkeja).
			cutscene._layer.visible = true
			cutscene._layout_bars(0.0)
			cutscene._fade.color.a = 0.0
			cutscene._band.visible = true
			cutscene._title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
			cutscene._title.add_theme_font_size_override("font_size", 64)
			var vs := get_viewport().get_visible_rect().size  # palkki alakolmannekseen, ettei peitä telkkaria
			cutscene._band.position = Vector2(0, vs.y * 0.74)
			cutscene._band.size = Vector2(vs.x, vs.y * 0.2)
			cutscene._title.position = Vector2(0, vs.y * 0.73)
			cutscene._title.size = Vector2(vs.x, vs.y * 0.13)
			cutscene._sub.position = Vector2(vs.x * 0.05, vs.y * 0.84)
			cutscene._sub.size = Vector2(vs.x * 0.9, vs.y * 0.09)
			cutscene._title.text = "KYMPPIUUTISET NAUHALTA"
			for i in 10:
				news.seg = "studio"
				cutscene._title.text = "KYMPPIUUTISET NAUHALTA"
				cutscene._sub.text = "ONNELLINEN LOPPU  ·  Video ajastettu, kalja eteisen kaapista ja sohvalle. Päivi nukkuu jo."
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kuva_teksti.png"))
		"bikini":
			# Sinikan lappubikinit edestä, sivulta ja takaa.
			var stage := Node3D.new()
			add_child(stage)
			stage.global_position = Vector3(5000, 0, 5000)
			var lamp := DirectionalLight3D.new()
			lamp.rotation_degrees = Vector3(-35, 20, 0)
			stage.add_child(lamp)
			for i in 3:
				var blook := Looks.sinikka_bikini()
				for kv in OS.get_cmdline_user_args():
					if kv.begins_with("--bust="):
						blook["bust"] = float(kv.substr(7))
				var c: Node3D = Looks.make(stage, blook)
				c.position = Vector3(-0.9 + i * 0.9, 0, 0)
				c.rotation.y = [PI, PI * 0.5, 0.0][i]  # edestä, sivulta, takaa
				var anim := "Idle"
				for kv in OS.get_cmdline_user_args():
					if kv.begins_with("--anim="):
						anim = kv.substr(7)
				if "--lepo" in OS.get_cmdline_user_args():  # lepoasento ilman animaatiota (muotoilu ilman luuston liikettä)
					c.skeleton.reset_bone_poses()
				else:
					c.play(anim, 0.0)
				if i == 0 and "--karki" in OS.get_cmdline_user_args():  # rinnan kärki: muotoillun verkon uloin piste (z)
					var bm: MeshInstance3D = null
					for mi in c.skeleton.get_children():
						if mi is MeshInstance3D and (bm == null or mi.mesh.surface_get_array_len(0) > bm.mesh.surface_get_array_len(0)):
							bm = mi
					var arrs: Array = bm.mesh.surface_get_arrays(0)
					var sv: PackedVector3Array = arrs[Mesh.ARRAY_VERTEX]
					var ru: PackedVector2Array = arrs[Mesh.ARRAY_TEX_UV2]
					for side in [-1.0, 1.0]:
						var best := -1
						for k in sv.size():
							if sv[k].x * side > 0.02 and sv[k].y > 1.15 and sv[k].y < 1.5 and (best < 0 or sv[k].z > sv[best].z):
								best = k
						print("KARKI puoli %d: muotoiltu %s lepo %s" % [side, sv[best], ru[best]])
				if i == 0 and "--mittaa" in OS.get_cmdline_user_args():
					var body: MeshInstance3D = null
					for mi in c.skeleton.get_children():
						if mi is MeshInstance3D and (body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0)):
							body = mi
					var verts: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
					for y in [0.85, 0.9, 0.95, 1.1, 1.3]:
						var lo := 9.0
						var hi := -9.0
						var bz := 9.0
						var bx := 0.0
						for v in verts:
							if absf(v.y - y) < 0.006 and absf(v.x) < 0.25:
								lo = minf(lo, v.x)
								hi = maxf(hi, v.x)
								if v.z < bz and absf(v.x) < 0.05:
									bz = v.z
									bx = v.x
						print("KESKI y %.2f: x %.4f..%.4f keski %.4f, takimmainen piste x %.4f" % [y, lo, hi, (lo + hi) / 2.0, bx])
			var cam := Camera3D.new()
			cam.fov = 40.0
			stage.add_child(cam)
			cam.look_at_from_position(stage.global_position + Vector3(0, 1.1, 3.6), stage.global_position + Vector3(0, 1.05, 0))
			cam.current = true
			_hud.visible = false
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_bikini.png"))
			# Lähikuvat alaosasta: edestä, sivulta ja takaa.
			for k in [["ala_edesta", Vector3(-0.9, 0.95, 1.1), Vector3(-0.9, 0.92, 0)], ["ala_sivulta", Vector3(0.0, 0.95, 1.1), Vector3(0.0, 0.92, 0)],
					["ala_takaa", Vector3(0.9, 0.95, 1.1), Vector3(0.9, 0.92, 0)], ["vako", Vector3(0.9, 0.9, 0.6), Vector3(0.9, 0.88, 0)],
					["haara", Vector3(-0.9, 0.93, 0.6), Vector3(-0.9, 0.9, 0)], ["yla_edesta", Vector3(-0.9, 1.2, 0.75), Vector3(-0.9, 1.17, 0)],
					["yla_vino", Vector3(-0.45, 1.22, 0.6), Vector3(-0.9, 1.17, 0)], ["yla_sivulta", Vector3(-0.35, 1.2, 0.0), Vector3(0.0, 1.17, 0)]]:
				cam.fov = 30.0
				cam.look_at_from_position(stage.global_position + k[1], stage.global_position + k[2])
				for i in 5:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % k[0]))
		"uintikisa":
			# Oulujoen uintikilpailu (#183): kuva ponkkarilta ja kisan aikana (vain ikkunallisena), voitto ja tappio sekä tilan palautuminen.
			_start_mopo()
			var vl2: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var yd: Dictionary = vl2.doors.filter(func(d): return d.id == "pihanuoret")[0]
			walker_out.global_position = mopo_trip.to_global(yd.pos + yd.out * 2.0 + Vector3(0, 0.5, 0))
			for i in 10:
				await get_tree().process_frame
			var headless := DisplayServer.get_name() == "headless"
			var snap_u := func(name: String) -> void:
				if headless:
					return
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			day = 3
			clock_min = 14 * 60
			_nuoret_yard = true
			_talk_who = "nuoret"
			print("UI valinta: %s" % [_talk_options("nuoret").filter(func(o): return o.id == "uinti").map(func(o): return o.enabled)])
			_talk_choose("uinti")
			await get_tree().create_timer(0.6).timeout
			var ug: Node = _uinti_game
			print("UI peli auki %s, tila %s" % [ug != null, state])
			await snap_u.call("_a_ponkkari.png")
			ug._meter = 0.62
			ug._jump()
			await get_tree().create_timer(1.3).timeout
			await snap_u.call("_b_uinti.png")
			print("UI hypyn laatu %.2f, vaihe %s" % [ug._jump_q, ug._phase])
			var side := "L"
			var guard_t := 0.0
			while ug._phase == "swim" and guard_t < 60.0:
				ug._pull(side)
				side = "R" if side == "L" else "L"
				await get_tree().create_timer(0.17).timeout
				guard_t += 0.17
			await snap_u.call("_c_maali.png")
			print("UI tulos: sija %d, aika %.1f, vaihe %s" % [ug._place, ug._time, ug._phase])
			var m0 := maine
			ug._end(ug._place)
			await get_tree().create_timer(0.5).timeout
			print("UI jälkeen: tila %s, maine %.0f -> %.0f, uudestaan mahdollinen %s, viesti '%s'" % [state, m0, maine,
				_talk_options("nuoret").filter(func(o): return o.id == "uinti").map(func(o): return o.enabled), _msg.text.replace("\n", " ")])
			get_tree().quit()
		"lavatappelu":
			# Lavan järkkäri (#183): tappelu Vaalan lavan pihalla, voitto ja tappio, tilan palautuminen. Eristetyllä HOME:lla.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			_note.visible = false
			_mopo_dismount()
			var yard_door: Dictionary = vl.doors.filter(func(d): return d.id == "pihanuoret")[0]
			walker_out.global_position = mopo_trip.to_global(yard_door.pos + yard_door.out * 2.0 + Vector3(0, 0.5, 0))
			for i in 10:
				await get_tree().process_frame
			for round_i in 2:
				day = 3 + round_i
				clock_min = 21 * 60
				money = 20.0
				maine = 20.0
				_nuoret_yard = true
				_talk_who = "nuoret"
				var opt: Dictionary = _talk_options("nuoret").filter(func(o): return o.id == "jarkkari")[0]
				print("LT %d valinta: %s (%s)" % [round_i, opt.enabled, opt.reason])
				var st0 := state
				_talk_choose("jarkkari")
				for i in 5:
					await get_tree().process_frame
				print("LT %d tila %s -> %s, tappelu käynnissä %s, lähde %s" % [round_i, st0, state, fight != null, _fight_source])
				if round_i == 0:
					_on_fight_finished(true, 0, 0)
				else:
					_on_fight_finished(false, 0, 0)
				for i in 5:
					await get_tree().process_frame
				print("LT %d tulos: tila %s, maine 20 -> %.0f, rahaa 20 -> %s, hud %s, uudestaan mahdollinen %s" % [round_i, state, maine, _eur(money), _hud.visible,
					_talk_options("nuoret").filter(func(o): return o.id == "jarkkari").map(func(o): return o.enabled)])
			get_tree().quit()
		"kainuulista":
			# Gasthausin ruokalista (#16): valinnat, nälän nollaus, hinta ja ruokalistakyltti (kuva _lista).
			var ks := _talk_options("gasthaus")
			print("KL valinnat: %s" % [ks.map(func(o): return o.id)])
			var k0: float = tilat.value("nalka")
			tilat.add("nalka", -0.7)
			money = 50.0
			_talk_who = "gasthaus"
			for kid in GASTHAUS_MENU:
				tilat.add("nalka", -0.5)
				var kn0: float = tilat.value("nalka")
				_talk_choose("ruoka_" + kid)
				print("KL %s: nälkä %.2f -> %.2f, rahaa %s" % [kid, kn0, tilat.value("nalka"), _eur(money)])
			money = 1.0
			print("KL köyhänä: %s" % [_talk_options("gasthaus").filter(func(o): return o.id.begins_with("ruoka_")).map(func(o): return o.enabled)])
			print("KL alkunälkä %.2f" % k0)
			get_tree().quit()
		"hanhikivi":
			# Hanhikiven rajakivi (#250 P4): taksikuski kertoo, kapteeni ja kyltti vihjeinä, kivellä loppu; tallennus; kuvat Koskipuistosta.
			_note.visible = false
			var hk_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			hanhikivi = HanhikiviLegenda.new()
			print("HK taksivalinnat: %s" % [_talk_options("taksi").filter(func(o): return o.id == "hanhikivi_kerro" or o.id == "retki_hanhikivi").map(func(o): return [o.id, o.enabled, o.text])])
			print("HK tehtävät ennen: %s" % [_hanhikivi_tasks()])
			_talk_open("taksi", null, "Kyytiä?")
			_talk_hanhikivi("hanhikivi_kerro")
			_talk_box.close()
			print("HK kuultu %s, tehtävät %s, valinta pois %s" % [hanhikivi.heard, _hanhikivi_tasks(), _talk_options("taksi").filter(func(o): return o.id == "hanhikivi_kerro").is_empty()])
			print("HK päiväkirja: %s" % [quests.hint_for("taksi", tilat.firsts, quest_flag)])
			_ensure_raahe()
			raahe_int.kapteeni_vihje = true
			_on_raahe_acted("kapteeni")
			print("HK kapteeni %s, kapteenin vihje pois %s, tehtävät %s" % [hanhikivi.kapteeni, not raahe_int.kapteeni_vihje, _hanhikivi_tasks()])
			var hk_t0 := clock_min
			_retki_from = player.global_position
			_enter_retki("hanhikivi")
			print("HK perillä: state %s, kello +%.0f min, rahaa %s" % [state, clock_min - hk_t0, _eur(money)])
			await hk_shot.call("alue")
			retki_int.walker.position = retki_int.spots.kivi[0]
			retki_int.walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
			for i in 3:
				await get_tree().process_frame
			print("HK kivellä: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			await hk_shot.call("kivi")
			_on_retki_acted("kivi")
			print("HK kivi ilman kylttiä: found %s (pitää olla false)" % hanhikivi.found)
			retki_int.walker.position = retki_int.spots.kyltti[0]
			for i in 3:
				await get_tree().process_frame
			print("HK kyltillä: spot '%s'" % retki_int.spot)
			await hk_shot.call("kyltti")
			_on_retki_acted("kyltti")
			print("HK kyltti %s, tehtävät %s" % [hanhikivi.kyltti, _hanhikivi_tasks()])
			var hk_m0 := maine
			_on_retki_acted("kivi")
			print("HK loppu: found %s, maine %.0f -> %.0f, loppu kirjattu %s, tehtävät %s" % [hanhikivi.found, hk_m0, maine, endings.counts.has("hanhikiven_rajakivi"), _hanhikivi_tasks()])
			_on_retki_acted("kivi")
			print("HK toistokerta: maine %.0f (ei kasva)" % maine)
			var hk_cfg := ConfigFile.new()
			hanhikivi.save_to(hk_cfg)
			var hk_l: RefCounted = HanhikiviLegenda.new()
			hk_l.load_from(hk_cfg)
			print("HK tallennus: heard %s kapteeni %s kyltti %s found %s" % [hk_l.heard, hk_l.kapteeni, hk_l.kyltti, hk_l.found])
			retki_int.walker.position = retki_int.spots.onkija[0]
			for i in 3:
				await get_tree().process_frame
			retki_int.say("Sanotaan, että joku siirsi sen.", 20.0)
			retki_int.walker.position = retki_int.spots.ovi[0] + Vector3(3, 0, -6)
			for i in 3:
				await get_tree().process_frame
			await hk_shot.call("onkija")
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("HK takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - hk_t0, 1440.0)])
			get_tree().quit()
		"pakkahuone":
			# Pakkahuoneen veistos (#250 P5): taksikuski kertoo, veistos katoaa, kuraattori ja vierailijakirja vihjeinä, luukulla löytyy; tallennus; kuvat.
			_note.visible = false
			var ph_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			pakkahuone = PakkahuoneLegenda.new()
			print("PH taksivalinnat: %s" % [_talk_options("taksi").filter(func(o): return o.id == "pakkahuone_kerro" or o.id == "retki_pakkahuone").map(func(o): return [o.id, o.enabled, o.text])])
			print("PH tehtävät ennen: %s" % [_pakkahuone_tasks()])
			var ph_t0 := clock_min
			_retki_from = player.global_position
			_enter_retki("pakkahuone")
			print("PH perillä: state %s, kello +%.0f min, veistos esillä %s" % [state, clock_min - ph_t0, retki_int._special.visible])
			retki_int.walker.position = retki_int.spots.veistos[0]
			retki_int.walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
			await ph_shot.call("sali_ennen")
			_on_retki_acted("luukku")
			_talk_open("taksi", null, "Kyytiä?")
			_talk_pakkahuone("pakkahuone_kerro")
			_talk_box.close()
			for i in 3:
				await get_tree().process_frame
			print("PH kuultu %s, tehtävät %s, veistos esillä %s, valinta pois %s" % [pakkahuone.heard, _pakkahuone_tasks(), retki_int._special.visible, _talk_options("taksi").filter(func(o): return o.id == "pakkahuone_kerro").is_empty()])
			await ph_shot.call("sali_poissa")
			_on_retki_acted("luukku")
			print("PH luukku ilman vihjeitä: found %s (false)" % pakkahuone.found)
			retki_int.walker.position = retki_int.spots.kuraattori[0]
			for i in 3:
				await get_tree().process_frame
			print("PH kuraattorilla: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			_on_retki_acted("kuraattori")
			await ph_shot.call("kuraattori")
			print("PH kuraattori %s, tehtävät %s" % [pakkahuone.kuraattori, _pakkahuone_tasks()])
			retki_int.walker.position = retki_int.spots.kirja[0]
			for i in 3:
				await get_tree().process_frame
			print("PH kirjalla: spot '%s'" % retki_int.spot)
			_on_retki_acted("kirja")
			print("PH kirja %s, tehtävät %s" % [pakkahuone.kirja, _pakkahuone_tasks()])
			retki_int.walker.position = retki_int.spots.luukku[0]
			for i in 3:
				await get_tree().process_frame
			print("PH luukulla: spot '%s'" % retki_int.spot)
			var ph_m0 := maine
			_on_retki_acted("luukku")
			for i in 3:
				await get_tree().process_frame
			print("PH loppu: found %s, esillä %s, maine %.0f -> %.0f, loppu kirjattu %s, tehtävät %s" % [pakkahuone.found, retki_int._special.visible, ph_m0, maine, endings.counts.has("pakkahuoneen_veistos"), _pakkahuone_tasks()])
			await ph_shot.call("luukku_auki")
			retki_int.walker.position = retki_int.spots.veistos[0]
			for i in 3:
				await get_tree().process_frame
			await ph_shot.call("sali_loppu")
			_on_retki_acted("luukku")
			print("PH toistokerta: maine %.0f (ei kasva)" % maine)
			var ph_cfg := ConfigFile.new()
			pakkahuone.save_to(ph_cfg)
			var ph_l: RefCounted = PakkahuoneLegenda.new()
			ph_l.load_from(ph_cfg)
			print("PH tallennus: heard %s kuraattori %s kirja %s found %s" % [ph_l.heard, ph_l.kuraattori, ph_l.kirja, ph_l.found])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("PH takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - ph_t0, 1440.0)])
			get_tree().quit()
		"peruskivi":
			# Rautaruukin peruskivi (#250 P6): taksikuski kertoo, vartija ja kyltti vihjeinä, laatta kiven edessä avaa kätkön (kerran); tallennus; kuvat.
			_note.visible = false
			var pk_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			peruskivi = PeruskiviLegenda.new()
			print("PK taksivalinnat: %s" % [_talk_options("taksi").filter(func(o): return o.id == "peruskivi_kerro" or o.id == "retki_rojuniemi").map(func(o): return [o.id, o.enabled, o.text])])
			print("PK tehtävät ennen: %s" % [_peruskivi_tasks()])
			_talk_open("taksi", null, "Kyytiä?")
			_talk_peruskivi("peruskivi_kerro")
			_talk_box.close()
			print("PK kuultu %s, tehtävät %s, valinta pois %s" % [peruskivi.heard, _peruskivi_tasks(), _talk_options("taksi").filter(func(o): return o.id == "peruskivi_kerro").is_empty()])
			print("PK päiväkirja: %s" % [quests.hint_for("taksi", tilat.firsts, quest_flag)])
			var pk_t0 := clock_min
			var pk_m0 := money
			_retki_from = player.global_position
			_enter_retki("rojuniemi")
			print("PK perillä: state %s, kello +%.0f min" % [state, clock_min - pk_t0])
			await pk_shot.call("alue")
			retki_int.walker.position = retki_int.spots.laatta[0]
			retki_int.walker.rotation.y = B.yaw_to(Vector3(0, 0, -1))
			for i in 3:
				await get_tree().process_frame
			print("PK laatalla: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			_on_retki_acted("laatta")
			print("PK laatta ilman vihjeitä: found %s (false)" % peruskivi.found)
			await pk_shot.call("laatta_kiinni")
			retki_int.walker.position = retki_int.spots.vartija[0]
			for i in 3:
				await get_tree().process_frame
			print("PK vartijalla: spot '%s'" % retki_int.spot)
			_on_retki_acted("vartija")
			await pk_shot.call("vartija")
			print("PK vartija %s, tehtävät %s" % [peruskivi.vartija, _peruskivi_tasks()])
			retki_int.walker.position = retki_int.spots.kyltti[0]
			for i in 3:
				await get_tree().process_frame
			print("PK kyltillä: spot '%s'" % retki_int.spot)
			_on_retki_acted("kyltti")
			await pk_shot.call("kyltti")
			print("PK kyltti %s, tehtävät %s" % [peruskivi.kyltti, _peruskivi_tasks()])
			retki_int.walker.position = retki_int.spots.kivi[0]
			for i in 3:
				await get_tree().process_frame
			print("PK kivellä: spot '%s'" % retki_int.spot)
			retki_int.walker.position = retki_int.spots.laatta[0]
			for i in 3:
				await get_tree().process_frame
			var pk_maine0 := maine
			var pk_cam := get_viewport().get_camera_3d()
			var pk_close := func(name: String, from: Vector3, to: Vector3) -> void:
				var c := Camera3D.new()
				c.fov = 45.0
				retki_int.add_child(c)
				c.look_at_from_position(retki_int.global_position + from, retki_int.global_position + to)
				c.current = true
				_hud.visible = false
				await pk_shot.call(name)
				_hud.visible = true
				pk_cam.make_current()
				c.queue_free()
			await pk_close.call("kivi_kiinni", Vector3(5.5, 2.4, 3.2), Vector3(5.8, 0.6, -2.2))
			await pk_close.call("kivi_ylhaalta", Vector3(5.5, 7.0, 0.5), Vector3(5.5, 0.0, -2.0))
			_on_retki_acted("laatta")
			for i in 3:
				await get_tree().process_frame
			await pk_close.call("kivi_auki", Vector3(5.5, 2.4, 3.2), Vector3(5.8, 0.6, -2.2))
			await pk_close.call("tehdas", Vector3(-2.0, 2.0, 8.0), Vector3(-2.0, 4.0, -10.0))
			print("PK loppu: found %s, maine %.0f -> %.0f, raha %s -> %s, loppu kirjattu %s, tehtävät %s" % [peruskivi.found, pk_maine0, maine, _eur(pk_m0), _eur(money), endings.counts.has("peruskiven_kapseli"), _peruskivi_tasks()])
			await pk_shot.call("laatta_auki")
			var pk_m1 := money
			_on_retki_acted("laatta")
			print("PK toistokerta: maine %.0f, raha %s -> %s (ei kasva)" % [maine, _eur(pk_m1), _eur(money)])
			var pk_cfg := ConfigFile.new()
			peruskivi.save_to(pk_cfg)
			var pk_l: RefCounted = PeruskiviLegenda.new()
			pk_l.load_from(pk_cfg)
			print("PK tallennus: heard %s vartija %s kyltti %s found %s" % [pk_l.heard, pk_l.vartija, pk_l.kyltti, pk_l.found])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("PK takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - pk_t0, 1440.0)])
			get_tree().quit()
		"kuvakirkko":
			# Paltaniemen kuvakirkko (#250 P9): suntio, maalaukset, piilokuvaetsintä (6 kohdetta, osittainen löytö säilyy, palkinto kerran); tallennus; kuvat.
			_note.visible = false
			var kk_shot := func(name: String) -> void:
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			kuvakirkko = KuvakirkkoLegenda.new()
			print("KK taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_paltaniemi").map(func(o): return [o.id, o.enabled, o.text])])
			var kk_t0 := clock_min
			_retki_from = player.global_position
			_enter_retki("paltaniemi")
			print("KK perillä: state %s, kello +%.0f min, tehtävät %s" % [state, clock_min - kk_t0, _kuvakirkko_tasks()])
			await kk_shot.call("alue")
			var kk_cam := get_viewport().get_camera_3d()
			var kk_close := func(name: String, from: Vector3, to: Vector3, fov := 45.0) -> void:
				var c := Camera3D.new()
				c.fov = fov
				retki_int.add_child(c)
				c.look_at_from_position(retki_int.global_position + from, retki_int.global_position + to)
				c.current = true
				_hud.visible = false
				await kk_shot.call(name)
				_hud.visible = true
				kk_cam.make_current()
				c.queue_free()
			# Suntio: ensimmäinen puhe kirjaa tehtävän, repliikit kiertävät.
			retki_int.walker.position = retki_int.spots.suntio[0]
			for i in 3:
				await get_tree().process_frame
			print("KK suntion luona: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			_kuvakirkko_acted("suntio")
			print("KK suntio: puhuttu %s, kupla '%s', tehtävät %s" % [kuvakirkko.suntio, retki_int._bubble.text, _kuvakirkko_tasks()])
			await kk_shot.call("peli_suntio")
			retki_int.walker.position = Vector3(3.0, 0, 4.0)  # pois kuvakulmista
			await get_tree().create_timer(4.0).timeout  # viesti ja kupla pois
			await kk_shot.call("alue_tyhja")
			retki_int.walker.position = Vector3(4.6, 0, 2.6)
			await kk_shot.call("peli_kyltti")
			retki_int.walker.position = retki_int.spots.maalaukset[0]
			await kk_shot.call("peli_maalaukset")
			await kk_close.call("suntio_edesta", Vector3(-3.6, 1.6, -1.2), Vector3(-3.6, 1.1, -4.4))
			await kk_close.call("suntio_paadysta", Vector3(-1.2, 1.4, -4.4), Vector3(-3.6, 1.1, -4.4))
			await kk_close.call("suntio_ylhaalta", Vector3(-3.6, 5.0, -4.0), Vector3(-3.6, 0.5, -4.4))
			await kk_close.call("penkki_paadysta", Vector3(-8.0, 1.2, 0.2), Vector3(-3.9, 0.6, 0.2), 50.0)
			await kk_close.call("penkki_ylhaalta", Vector3(-3.9, 6.0, 1.2), Vector3(-3.9, 0.3, 0.2), 50.0)
			await kk_close.call("penkki_vino", Vector3(-1.0, 1.6, 4.0), Vector3(-3.9, 0.6, 0.2), 50.0)
			await kk_close.call("maalaukset", Vector3(0.0, 3.0, 2.0), Vector3(0.0, 2.4, -6.0), 60.0)
			await kk_close.call("ylhaalta", Vector3(0.0, 40.0, 1.0), Vector3(0.0, 0.0, 0.0), 40.0)
			# Maalaukset: peli auki, tyhjä tila, huti, löydöt.
			retki_int.walker.position = retki_int.spots.maalaukset[0]
			for i in 3:
				await get_tree().process_frame
			print("KK maalausten luona: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			_kuvakirkko_acted("maalaukset")
			var kk_g: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == KuvakirkkoGame)[0]
			print("KK peli auki: state %s, minipeli auki %s, löydetty %d" % [state, _minigame_open(), kuvakirkko.found.size()])
			await kk_shot.call("peli_tyhja")
			kk_g.click(Vector2(5, 5))
			await kk_shot.call("peli_huti")
			for id in ["tahti", "kala", "kissa"]:
				kk_g.click(kk_g._item_pos(id) + Vector2(4, -3))
			kk_g.click(kk_g._item_pos("tahti"))
			print("KK kolme löytynyt: peli %d, legenda %s, tehtävä %s" % [kk_g.found.size(), kuvakirkko.found, _kuvakirkko_tasks()])
			await kk_shot.call("peli_kolme")
			# Esc kesken: löydöt jäävät.
			kk_g._end(false)
			await get_tree().process_frame
			print("KK Esc: state %s, löydetty %d, valmis %s, minipeli auki %s" % [state, kuvakirkko.found.size(), kuvakirkko.valmis, _minigame_open()])
			# Jatko: aiemmat säilyvät, loput löytyvät, palkinto kerran.
			retki_int.block_interact()
			_kuvakirkko_acted("maalaukset")
			kk_g = get_children().filter(func(c: Node) -> bool: return c.get_script() == KuvakirkkoGame)[0]
			print("KK jatko: pelissä %d löydettynä" % kk_g.found.size())
			var kk_m0 := maine
			for id in ["lintu", "avain", "etana"]:
				kk_g.click(kk_g._item_pos(id))
			kk_g._glint_id = "kala"
			await kk_shot.call("peli_valmis")
			await get_tree().create_timer(1.0).timeout
			await kk_shot.call("peli_valmis_ruutu")
			kk_g._end(true)
			await get_tree().process_frame
			print("KK valmis: found %s, valmis %s, maine %.0f -> %.0f, state %s, tehtävät %s" % [kuvakirkko.found.size(), kuvakirkko.valmis, kk_m0, maine, state, _kuvakirkko_tasks()])
			# Toistokäynti ei anna palkintoa uudelleen.
			retki_int.block_interact()
			_kuvakirkko_acted("maalaukset")
			kk_g = get_children().filter(func(c: Node) -> bool: return c.get_script() == KuvakirkkoGame)[0]
			var kk_m1 := maine
			kk_g._end(true)
			await get_tree().process_frame
			print("KK toisto: maine %.0f -> %.0f (ei muutosta)" % [kk_m1, maine])
			var kk_cfg := ConfigFile.new()
			kuvakirkko.save_to(kk_cfg)
			var kk_l: RefCounted = KuvakirkkoLegenda.new()
			kk_l.load_from(kk_cfg)
			print("KK tallennus: found %d suntio %s valmis %s" % [kk_l.found.size(), kk_l.suntio, kk_l.valmis])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("KK takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - kk_t0, 1440.0)])
			get_tree().quit()
		"karhut":
			# Kuhmon karhut (#250 P12): taksivalinta, opas, kuvaus (karhu keskellä pystyssä), tallennus; kuvat.
			_note.visible = false
			var kh_shot := func(name: String) -> void:
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			karhut = KarhutLegenda.new()
			print("KH taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_kuhmo").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("kuhmo")
			print("KH perillä: state %s, tehtävät %s" % [state, _karhut_tasks()])
			await kh_shot.call("alue")
			_karhut_acted("opas")
			print("KH opas: puhuttu %s, kupla '%s', tehtävät %s" % [karhut.opas, retki_int._bubble.text, _karhut_tasks()])
			_start_karhut()
			var kh_g: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == KarhuGame)[0]
			print("KH minipeli auki %s, state %s" % [_minigame_open(), state])
			kh_g._spawn()
			kh_g._bears[0].x = 640.0
			kh_g._bears[0].vx = 0.0
			kh_g._bears[0].stand = 30.0
			kh_g._bears[0].size = 0.9
			kh_g._mouse = Vector2(640, 330)
			await get_tree().create_timer(1.0).timeout
			await kh_shot.call("peli")
			kh_g._shoot()
			print("KH kuva: paras %d" % kh_g._best)
			kh_g._end()
			await get_tree().process_frame
			print("KH valmis: state %s, hyvä %s, paras %d, tehtävät %s, minipeli auki %s" % [state, karhut.hyva, karhut.paras, _karhut_tasks(), _minigame_open()])
			get_tree().quit()
		"valentinvaala":
			# Valentin Vaala (#250 P14): Veturitalli Vaalassa, päiväehto, banderolli ja esitys; kuvat _talli, _esitys (--shot=).
			var vv_save := FileAccess.get_file_as_bytes(SAVE_PATH)
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			var vd: Vector3 = vl.veturitalli_door
			print("VV ovi %s, banderolli %s" % [vd, vl.veturitalli_banner != null])
			day = 1
			clock_min = 14 * 60.0
			print("VV päivä 1: festari %s, auki %s, teksti '%s'" % [_vvaala_paiva(), _vvaala_auki(), _vvaala_kiinni_teksti()])
			day = 27
			print("VV päivä 27 klo 14: festari %s, auki %s" % [_vvaala_paiva(), _vvaala_auki()])
			clock_min = 10 * 60.0
			print("VV päivä 27 klo 10: auki %s, teksti '%s'" % [_vvaala_auki(), _vvaala_kiinni_teksti()])
			clock_min = 14 * 60.0
			vl.set_festari(true)
			var vrc := Camera3D.new()
			add_child(vrc)
			vrc.current = true
			var vout: Vector3 = Vector3.ZERO
			for d in vl.doors:
				if d.id == "veturitalli":
					vout = d.out
			vrc.look_at_from_position(vl.to_global(vd + vout * 14.0 + vout.cross(Vector3.UP) * 6.0 + Vector3(0, 4, 0)), vl.to_global(vd + vout * 4.0 + Vector3(0, 2.5, 0)), Vector3.UP)
			for i in 15:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_talli.png"))
			_on_vaala_door("veturitalli")
			var vg: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == VaalaEsitys)[0]
			print("VV esitys auki, tila %s, musiikki '%s'" % [state, vg.music_path])
			vg._t = 9.0
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_esitys.png"))
			var c0 := clock_min
			vg._t = VaalaEsitys.LENGTH
			await get_tree().create_timer(0.3).timeout
			print("VV valmis: tila %s, kello %.0f -> %.0f, esitys auki %s" % [state, c0, clock_min, is_instance_valid(vg) and not vg.is_queued_for_deletion()])
			if not vv_save.is_empty():
				var vf := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
				vf.store_buffer(vv_save)
			get_tree().quit()
		"raate":
			# Raatteen Portti (#250 P20): taksivalinta, kolme kohtaa, palkinto kerran; kuva.
			_note.visible = false
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			raate = RaateLegenda.new()
			print("RA taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_raate").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("raate")
			print("RA perillä: state %s, tehtävät %s" % [state, _raate_tasks()])
			var ra_m0 := mielihyva
			_raate_acted("vierailija")
			_raate_acted("portti")
			print("RA 2/3: tehtävät %s, kupla '%s'" % [_raate_tasks(), retki_int._bubble.text])
			_raate_acted("kivi")
			_raate_acted("kivi")
			print("RA valmis: %s, mielihyvä %.1f -> %.1f, tehtävät %s" % [raate.valmis, ra_m0, mielihyva, _raate_tasks()])
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_alue.png"))
			get_tree().quit()
		"pyhakoski":
			# Pyhäkoski (#250 P16): taksivalinta, kolme tarinaa, palkinto kerran; kuva.
			_note.visible = false
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			pyhakoski = PyhakoskiLegenda.new()
			print("PY taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_pyhakoski").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("pyhakoski")
			print("PY perillä: state %s, tehtävät %s" % [state, _pyhakoski_tasks()])
			var py_m0 := mielihyva
			_pyhakoski_acted("vahtimestari")
			_pyhakoski_acted("kioski")
			print("PY 2/3: tehtävät %s, kupla '%s'" % [_pyhakoski_tasks(), retki_int._bubble.text])
			_pyhakoski_acted("portaat")
			_pyhakoski_acted("portaat")
			print("PY valmis: %s, mielihyvä %.1f -> %.1f, tehtävät %s" % [pyhakoski.valmis, py_m0, mielihyva, _pyhakoski_tasks()])
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_alue.png"))
			get_tree().quit()
		"kajaani":
			# Kajaanin linna ja Messenius (#250 P17-P18): taksivalinta, rauniot, tervavene, Messenius, palkinto kerran; kuva.
			_note.visible = false
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			messenius = MesseniusLegenda.new()
			print("KA taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_kajaani").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("kajaani")
			print("KA perillä: state %s, tehtävät %s" % [state, _messenius_tasks()])
			var ka_m0 := mielihyva
			_messenius_acted("rauniot")
			_messenius_acted("tervavene")
			print("KA 2/3: tehtävät %s, kupla '%s'" % [_messenius_tasks(), retki_int._bubble.text])
			for i in 90:
				await get_tree().process_frame
			_messenius_acted("messenius")
			_messenius_acted("messenius")
			print("KA valmis: %s, mielihyvä %.1f -> %.1f, tehtävät %s" % [messenius.valmis, ka_m0, mielihyva, _messenius_tasks()])
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_alue.png"))
			get_tree().quit()
		"kalajoki":
			# Kalajoki (#250 P19): taksivalinta, järjestäjä, kyltti, rantapallo (juhannus perjantaina), palkinto kerran; kuvat.
			_note.visible = false
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			day = 5  # perjantai = juhannusaatto
			clock_min = 12 * 60.0
			kalajoki = KalajokiLegenda.new()
			print("KJ taksivalinta: %s, juhannus %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_kalajoki").map(func(o): return [o.id, o.enabled, o.text]), _juhannus()])
			_retki_from = player.global_position
			_enter_retki("kalajoki")
			print("KJ perillä: state %s, tehtävät %s" % [state, _kalajoki_tasks()])
			_kalajoki_acted("kyltti")
			_kalajoki_acted("jarjestaja")
			print("KJ järjestäjä: tehtävät %s, kupla '%s'" % [_kalajoki_tasks(), retki_int._bubble.text])
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_alue.png"))
			var kj_m0 := mielihyva
			_kalajoki_acted("kentta")
			var kj_g: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == RantapalloGame)[0]
			print("KJ peli auki: state %s" % state)
			for i in 100:
				await get_tree().process_frame
			for i in 140:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_peli.png"))
			print("KJ pelitila: %s, pallo %s, tulos %s" % [kj_g._phase, kj_g._ball, kj_g._score])
			kj_g._score = [3, 1]
			kj_g._phase = "over"
			kj_g._t = 1.0
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_loppu.png"))
			kj_g._end(true)
			await get_tree().process_frame
			print("KJ valmis: %s, voitot %d, mielihyvä %.1f -> %.1f, state %s, tehtävät %s" % [kalajoki.valmis, kalajoki.voitot, kj_m0, mielihyva, state, _kalajoki_tasks()])
			get_tree().quit()
		"hiidenportti":
			# Hiidenportti (#250 P13): taksivalinta, retkeilijä, kyltti, kiipeily (otteet, putoaminen, ylälava), tallennus; kuvat.
			_note.visible = false
			var hp_shot := func(name: String) -> void:
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			hiidenportti = HiidenporttiLegenda.new()
			print("HP taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_hiidenportti").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("hiidenportti")
			print("HP perillä: state %s, tehtävät %s" % [state, _hiidenportti_tasks()])
			await hp_shot.call("alue")
			_hiidenportti_acted("kyltti")
			_hiidenportti_acted("opas")
			print("HP kyltti: luettu %s, kupla '%s', tehtävät %s" % [hiidenportti.kyltti, retki_int._bubble.text, _hiidenportti_tasks()])
			_start_hiidenportti()
			var hp_g: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == RotkoGame)[0]
			print("HP minipeli auki %s, state %s" % [_minigame_open(), state])
			hp_g._grab(hp_g._screen(hp_g._holds[1].p))
			hp_g._grab(hp_g._screen(hp_g._holds[2].p))
			await get_tree().create_timer(0.6).timeout
			await hp_shot.call("peli")
			hp_g._fall("Testi.")
			print("HP putosi: ote %d (lava), putoamisia %d" % [hp_g._cur, hp_g._falls])
			for i in range(1, hp_g._holds.size()):
				hp_g._cur = i - 1
				hp_g._grab(hp_g._screen(hp_g._holds[i].p))
				if hp_g._fall_t > 0.0:
					hp_g._fall_t = 0.0
					hp_g._cur = i - 1
					hp_g._grab(hp_g._screen(hp_g._holds[i].p))
			print("HP ylhäällä %s" % hp_g._top)
			hp_g._end()
			await get_tree().process_frame
			print("HP valmis: state %s, ylhäällä %s, nousuja %d, putoamisia %d, tehtävät %s, minipeli auki %s" % [state, hiidenportti.ylhaalla, hiidenportti.nousuja, hiidenportti.putoamisia, _hiidenportti_tasks(), _minigame_open()])
			get_tree().quit()
		"vanhaherra":
			# Vanha herra (#250 P11): taksivalinta, vitriini, pumppaaja, sukellus (A/D-pumppaus, kaivaus), tallennus; kuvat.
			_note.visible = false
			var vh_shot := func(name: String) -> void:
				for i in 4:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			vanhaherra = VanhaherraLegenda.new()
			mielihyva = 50.0
			print("VH taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_vanhaherra").map(func(o): return [o.id, o.enabled, o.text])])
			_retki_from = player.global_position
			_enter_retki("vanhaherra")
			print("VH perillä: state %s, tehtävät %s" % [state, _vanhaherra_tasks()])
			await vh_shot.call("alue")
			_vanhaherra_acted("vitriini")
			_vanhaherra_acted("pumppaaja")
			print("VH puhuttu %s, tehtävät %s" % [vanhaherra.puhuttu, _vanhaherra_tasks()])
			_start_sukellus()
			var vh_g: Node = get_children().filter(func(c: Node) -> bool: return c.get_script() == SukellusGame)[0]
			print("VH minipeli auki %s, state %s" % [_minigame_open(), state])
			var vh_keys := ["a", "d"]
			for i in 40:
				vh_g._pump(vh_keys[i % 2])
				await get_tree().create_timer(0.4).timeout
				if i == 12:
					await vh_shot.call("sukellus")
			await vh_shot.call("sukellus2")
			vh_g._end(false)
			await get_tree().process_frame
			print("VH Esc: state %s, sukelluksia %d, minipeli auki %s" % [state, vanhaherra.sukelluksia, _minigame_open()])
			get_tree().quit()
		"wanharaahe":
			# Wanha Raahe (#250 P8): viisi pysähdystä järjestyksessä, kuvan tarkistus katseen mukaan, ovikuva Päiville (kerran); tallennus; kuvat.
			_note.visible = false
			var wr_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			wanharaahe = WanharaaheLegenda.new()
			mielihyva = 50.0
			print("WR taksivalinta: %s" % [_talk_options("taksi").filter(func(o): return o.id == "retki_wanharaahe").map(func(o): return [o.id, o.enabled, o.text])])
			var wr_t0 := clock_min
			_retki_from = player.global_position
			_enter_retki("wanharaahe")
			print("WR perillä: state %s, kello +%.0f min, pysähdyksiä %d" % [state, clock_min - wr_t0, retki_int.STOPS.size()])
			await wr_shot.call("alue")
			var wr_cam := get_viewport().get_camera_3d()
			var wr_close := func(name: String, from: Vector3, to: Vector3, fov := 45.0) -> void:
				var c := Camera3D.new()
				c.fov = fov
				retki_int.add_child(c)
				c.look_at_from_position(retki_int.global_position + from, retki_int.global_position + to)
				c.current = true
				_hud.visible = false
				await wr_shot.call(name)
				_hud.visible = true
				wr_cam.make_current()
				c.queue_free()
			# Väärä järjestys ja väärä katse eivät ota kuvaa.
			retki_int.walker.position = retki_int.spots.ovet[0]
			retki_int.press("ovet")
			print("WR väärä järjestys: kuvia %d, viesti '%s'" % [wanharaahe.kuvat.size(), retki_int.note])
			retki_int.walker.position = retki_int.spots.patsas[0]
			retki_int.walker.rotation.y = B.yaw_to(Vector3(1, 0, 0))
			retki_int.press("patsas")
			print("WR väärä katse: kuvia %d, osuu %s, viesti '%s'" % [wanharaahe.kuvat.size(), retki_int.photo_hits("patsas"), retki_int.note])
			for id in ["patsas", "ovet", "kauppiaantalo", "kuja", "makasiini"]:
				retki_int.walker.position = retki_int.spots[id][0]
				var wr_dir: Vector3 = retki_int.STOPS[id].target - retki_int.spots[id][0]
				retki_int.walker.rotation.y = B.yaw_to(Vector3(wr_dir.x, 0, wr_dir.z))
				for i in 3:
					await get_tree().process_frame
				print("WR %s: spot '%s', vihje '%s', osuu %s" % [id, retki_int.spot, _hint.text, retki_int.photo_hits(id)])
				await wr_shot.call("peli_" + id)
				if id == "makasiini":
					var wr_m0 := maine
					retki_int.press(id)
					print("WR makasiini (viimeinen): maine %.0f -> %.0f" % [wr_m0, maine])
				else:
					retki_int.press(id)
				if id == "ovet":
					print("WR ovikuva taskussa %s, tehtävät %s" % [wanharaahe.ovikuva, _wanharaahe_tasks()])
			print("WR kierros: kuvat %s, valmis %s, päiväkirja %s" % [wanharaahe.kuvat, wanharaahe.valmis, _wanharaahe_tasks()])
			retki_int.press("patsas")
			print("WR uusinta: kuvia %d, viesti '%s'" % [wanharaahe.kuvat.size(), retki_int.note])
			await wr_close.call("patsas_edesta", Vector3(-9.0, 3.2, 3.2), Vector3(-9.0, 2.4, -1.8))
			await wr_close.call("patsas_sivusta", Vector3(-5.2, 3.0, -0.8), Vector3(-9.0, 2.7, -1.8))
			await wr_close.call("patsas_ylhaalta", Vector3(-9.0, 9.0, 1.0), Vector3(-9.0, 1.0, -1.8))
			await wr_close.call("ovet", Vector3(1.0, 1.9, -0.6), Vector3(1.0, 1.4, -4.6))
			await wr_close.call("ovet_vino", Vector3(3.8, 2.2, -1.5), Vector3(1.0, 1.3, -4.6))
			await wr_close.call("talorivi", Vector3(8.0, 3.0, 9.0), Vector3(8.0, 2.2, -4.6), 60.0)
			await wr_close.call("kauppiaantalo", Vector3(13.9, 3.0, 4.5), Vector3(13.9, 2.8, -4.6))
			await wr_close.call("kuja_makasiini", Vector3(20.0, 2.6, 3.5), Vector3(20.5, 1.8, -5.0))
			await wr_close.call("makasiini", Vector3(22.2, 2.0, 3.5), Vector3(22.2, 1.8, -4.6))
			await wr_close.call("ylhaalta", Vector3(3.0, 40.0, 4.0), Vector3(3.0, 0.0, 0.0), 60.0)
			var wr_m1 := mielihyva
			_give_ovikuva()
			print("WR Päivi: mielihyvä %.0f -> %.0f, ovikuva %s, annettu %s" % [wr_m1, mielihyva, wanharaahe.ovikuva, wanharaahe.annettu])
			var wr_cfg := ConfigFile.new()
			wanharaahe.save_to(wr_cfg)
			var wr_l: RefCounted = WanharaaheLegenda.new()
			wr_l.load_from(wr_cfg)
			print("WR tallennus: kuvat %s ovikuva %s annettu %s valmis %s" % [wr_l.kuvat, wr_l.ovikuva, wr_l.annettu, wr_l.valmis])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("WR takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - wr_t0, 1440.0)])
			get_tree().quit()
		"manamansalo":
			# Manamansalon muistokirkko (#250 P7): taksikuski kertoo, opas ja infotaulu vihjeinä, kivijalka avaa legendan lopun (kerran); tallennus; kuvat.
			_note.visible = false
			var mm_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 80.0
			clock_min = 12 * 60.0
			manamansalo = ManamansaloLegenda.new()
			print("MM taksivalinnat: %s" % [_talk_options("taksi").filter(func(o): return o.id == "manamansalo_kerro" or o.id == "retki_manamansalo").map(func(o): return [o.id, o.enabled, o.text])])
			print("MM tehtävät ennen: %s" % [_manamansalo_tasks()])
			_talk_open("taksi", null, "Kyytiä?")
			_talk_manamansalo("manamansalo_kerro")
			_talk_box.close()
			print("MM kuultu %s, tehtävät %s, valinta pois %s" % [manamansalo.heard, _manamansalo_tasks(), _talk_options("taksi").filter(func(o): return o.id == "manamansalo_kerro").is_empty()])
			print("MM päiväkirja: %s" % [quests.hint_for("taksi", tilat.firsts, quest_flag)])
			var mm_t0 := clock_min
			var mm_m0 := money
			_retki_from = player.global_position
			_enter_retki("manamansalo")
			print("MM perillä: state %s, kello +%.0f min" % [state, clock_min - mm_t0])
			await mm_shot.call("alue")
			retki_int.walker.position = retki_int.spots.jaanteet[0]
			for i in 3:
				await get_tree().process_frame
			print("MM kivijalalla: spot '%s'" % retki_int.spot)
			_on_retki_acted("jaanteet")
			print("MM kivijalka ilman vihjeitä: found %s (false)" % manamansalo.found)
			retki_int.walker.position = retki_int.spots.opas[0]
			for i in 3:
				await get_tree().process_frame
			print("MM oppaalla: spot '%s'" % retki_int.spot)
			_on_retki_acted("opas")
			await mm_shot.call("opas")
			print("MM opas %s, tehtävät %s" % [manamansalo.opas, _manamansalo_tasks()])
			retki_int.walker.position = retki_int.spots.infotaulu[0]
			for i in 3:
				await get_tree().process_frame
			print("MM taululla: spot '%s'" % retki_int.spot)
			_on_retki_acted("infotaulu")
			await mm_shot.call("infotaulu")
			print("MM kyltti %s, tehtävät %s" % [manamansalo.kyltti, _manamansalo_tasks()])
			retki_int.walker.position = retki_int.spots.jaanteet[0]
			for i in 3:
				await get_tree().process_frame
			var mm_maine0 := maine
			var mm_cam := get_viewport().get_camera_3d()
			var mm_close := func(name: String, from: Vector3, to: Vector3) -> void:
				var c := Camera3D.new()
				c.fov = 45.0
				retki_int.add_child(c)
				c.look_at_from_position(retki_int.global_position + from, retki_int.global_position + to)
				c.current = true
				_hud.visible = false
				await mm_shot.call(name)
				_hud.visible = true
				mm_cam.make_current()
				c.queue_free()
			await mm_close.call("kirkko_edesta", Vector3(-3.0, 2.2, 7.5), Vector3(-3.0, 2.0, -2.5))
			await mm_close.call("kirkko_sivusta", Vector3(6.0, 3.0, 1.0), Vector3(-3.0, 2.0, -2.5))
			await mm_close.call("kivijalka_ennen", Vector3(9.0, 3.2, 4.2), Vector3(9.0, 0.0, -2.2))
			_on_retki_acted("jaanteet")
			for i in 3:
				await get_tree().process_frame
			await mm_close.call("kivijalka_jalkeen", Vector3(9.0, 3.2, 4.2), Vector3(9.0, 0.0, -2.2))
			await mm_close.call("ylhaalta", Vector3(0.0, 22.0, 3.0), Vector3(0.0, 0.0, 0.0))
			print("MM loppu: found %s, maine %.0f -> %.0f, raha %s -> %s (ei muutu), loppu kirjattu %s, tehtävät %s" % [manamansalo.found, mm_maine0, maine, _eur(mm_m0), _eur(money), endings.counts.has("manamansalon_kirkko"), _manamansalo_tasks()])
			var mm_maine1 := maine
			_on_retki_acted("jaanteet")
			print("MM toistokerta: maine %.0f -> %.0f (ei kasva)" % [mm_maine1, maine])
			var mm_cfg := ConfigFile.new()
			manamansalo.save_to(mm_cfg)
			var mm_l: RefCounted = ManamansaloLegenda.new()
			mm_l.load_from(mm_cfg)
			print("MM tallennus: heard %s opas %s kyltti %s found %s" % [mm_l.heard, mm_l.opas, mm_l.kyltti, mm_l.found])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("MM takaisin: state %s, etäisyys lähtöpaikasta %.2f m, kello +%.0f min" % [state, player.global_position.distance_to(_retki_from), fposmod(clock_min - mm_t0, 1440.0)])
			get_tree().quit()
		"kalalampi":
			# Retkirunko ja Teeriniemen kalalampi (#3): taksivalikko, matka, lupa tiskiltä, onkiminen (kirjolohi, taimen),
			# paluu lähtöpaikkaan ja kello. Kuvat _lampi_*.
			_note.visible = false
			var kl_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			var kl_frames := func(n: int) -> void:
				for i in n:
					await get_tree().process_frame
			if player == bike:
				bike.speed = 0.0
				_toggle_mount()
			money = 50.0
			kalalupa = false
			clock_min = 12 * 60.0
			print("KLP taksivalinnat: %s" % [_talk_options("taksi").filter(func(o): return o.id.begins_with("retki_")).map(func(o): return [o.id, o.enabled, o.text])])
			var kl_t0 := clock_min
			_retki_from = player.global_position
			_enter_retki("lampi")
			print("KLP perillä: state %s, kello +%.0f min, kohtaus %s" % [state, clock_min - kl_t0, retki_int != null])
			await kl_frames.call(10)
			await kl_shot.call("1_alue")
			retki_int.walker.position = retki_int.spots.tiski[0]
			await kl_frames.call(4)
			print("KLP tiskillä: spot '%s', vihje '%s'" % [retki_int.spot, _hint.text])
			await kl_shot.call("2_tiski")
			_on_retki_acted("lampi")
			print("KLP ilman lupaa: state %s (ei peliä: %s)" % [state, get_children().filter(func(c): return c.get_script() == ShoreFishGame).is_empty()])
			_on_retki_acted("tiski")
			print("KLP valinnat tiskillä: %s" % [_talk_options("leirintaalue").map(func(o): return [o.id, o.enabled])])
			_talk_choose("lupa")
			print("KLP lupa: %s, rahaa %s" % [kalalupa, _eur(money)])
			print("KLP lupa uudelleen: %s" % [_talk_options("leirintaalue").filter(func(o): return o.id == "lupa").map(func(o): return o.enabled)])
			_talk_box.close()
			await kl_frames.call(4)
			retki_int.walker.position = retki_int.spots.lampi[0]
			await kl_frames.call(4)
			print("KLP lammella: spot '%s'" % retki_int.spot)
			var kl_n := {"kirjolohi": 0, "taimen": 0}
			var kl_g0 := ShoreFishGame.new()
			kl_g0.stocked = true
			for i in 300:
				kl_n[kl_g0._pick_stocked().nom] += 1
			print("KLP lajit 300 arvonnasta: %s" % [kl_n])
			kl_g0.free()
			_on_retki_acted("lampi")
			var kl_g: Node = get_children().filter(func(c): return c.get_script() == ShoreFishGame)[0]
			print("KLP peli: state %s, stocked %s, madot %d" % [state, kl_g.stocked, kl_g.worms])
			await kl_frames.call(20)
			await kl_shot.call("3_ranta")
			kl_g._charge = 0.6
			kl_g._cast()
			print("KLP heitto: tila %s, tärppiin %.1f s" % [kl_g._state, kl_g._bite_at - kl_g._t])
			await kl_frames.call(30)
			await kl_shot.call("4_koho")
			for kind in ["kirjolohi", "taimen"]:
				kl_g._state = "idle"
				kl_g._charge = 0.5
				kl_g._cast()
				kl_g._fish = {"nom": kind, "name": kind, "kg": 1.5, "power": 0.5}
				kl_g._hook()
				kl_g._dist = 0.5
				await kl_frames.call(14)
				await kl_shot.call("5_" + kind)
				# Lähikuva kyljestä (sivu +X) ja pinnasta (-Z): kuvion paikka ruumiin pinnalla.
				var kl_cam := Camera3D.new()
				add_child(kl_cam)
				for side in [Vector3(0.6, 0, 0), Vector3(0, 0, -0.6)]:
					kl_cam.global_position = kl_g._shown.global_position + Vector3(0, -0.27, 0) + kl_g._shown.global_basis * side
					kl_cam.look_at(kl_g._shown.global_position + Vector3(0, -0.27, 0))
					kl_cam.current = true
					kl_g._shown_t = 5.0
					await kl_shot.call("6_%s_%s" % [kind, "kylki" if side.x > 0.0 else "selka"])
				kl_g._cam.current = true
				kl_cam.queue_free()
			print("KLP saalis: %s, peli-tila %s" % [kl_g.catch, kl_g._state])
			kl_g._state = "end"  # F-lopetus (idle -> end) suoraan: xvfb-ajossa näppäinsyöte ei välity
			kl_g._end_t = 0.5
			await get_tree().create_timer(1.0).timeout
			print("KLP jälkeen: state %s, saalis %s, madot (omat) %d" % [state, saalis, madot])
			_on_retki_exited()
			await get_tree().create_timer(14.0).timeout
			print("KLP takaisin: state %s, retki_int %s, etäisyys lähtöpaikasta %.2f m (lähtö %s), kello +%.0f min lähdöstä" % [state, retki_int, player.global_position.distance_to(_retki_from), _retki_from, fposmod(clock_min - kl_t0, 1440.0)])
			get_tree().quit()
		"ronttonen":
			# Rönttösten leivonta (#15): kolme vaihetta (kuva kustakin), erä talteen, vienti Päiville ja kahvipöytä (kuva).
			_note.visible = false
			print("RO spot: %s" % [MokkiInterior.SPOTS.has("ronttonen")])
			var ro_shot := func(name: String) -> void:
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			var ro_ev := func(g: Node, pos: Vector2, rel := Vector2.ZERO, pressed := true, motion := false) -> void:
				var ev: InputEvent
				if motion:
					var m := InputEventMouseMotion.new()
					m.position = pos
					m.relative = rel
					m.button_mask = MOUSE_BUTTON_MASK_LEFT
					ev = m
				else:
					var b := InputEventMouseButton.new()
					b.position = pos
					b.button_index = MOUSE_BUTTON_LEFT
					b.pressed = pressed
					b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
					ev = b
				g._gui(ev)
				g._mouse = pos
				await get_tree().process_frame
			var g := RonttonenGame.new()
			var ro_ok := [false]
			g.finished.connect(func(ok: bool) -> void: ro_ok[0] = ok)
			add_child(g)
			for i in 4:
				await get_tree().process_frame
			var ro_c: Vector2 = g._center
			await ro_ev.call(g, ro_c, Vector2.ZERO, true)
			for i in 90:
				await ro_ev.call(g, ro_c + Vector2(sin(i * 0.7) * 60.0, cos(i * 0.5) * 30.0), Vector2(14, 0) if i % 2 == 0 else Vector2(0, 14), true, true)
				if i == 30:
					await ro_shot.call("1_kaulinta")
				if g.mode != "kaulinta":
					break
			print("RO kaulinta: vaihe %s px %.2f py %.2f" % [g.mode, g._px, g._py])
			await ro_ev.call(g, ro_c, Vector2.ZERO, false)
			await ro_shot.call("2_kaulittu")
			await ro_ev.call(g, g._bowl(1), Vector2.ZERO)
			print("RO puolukka ennen muusia: kädessä '%s'" % g._held)
			for i in 4:
				await ro_ev.call(g, g._bowl(0))
				await ro_ev.call(g, ro_c + Vector2(-100 + i * 66, (i % 2) * 20 - 10))
				if i == 1:
					await ro_ev.call(g, g._bowl(0))
					await ro_ev.call(g, ro_c + Vector2(0, 150))
					print("RO ohi: muusia %d" % g._muusi.size())
			await ro_shot.call("3_muusi")
			for i in 3:
				await ro_ev.call(g, g._bowl(1))
				await ro_ev.call(g, ro_c + Vector2(-70 + i * 70, (i % 2) * 24 - 12))
			await ro_ev.call(g, g._bowl(0))
			await ro_shot.call("4_puolukka")
			print("RO täyte: vaihe %s muusi %d marjoja %d" % [g.mode, g._muusi.size(), g._berries.size()])
			for i in 9:
				await ro_ev.call(g, g._pleat_pos(i))
			await ro_shot.call("5_nyppy_kesken")
			for i in range(9, 18):
				await ro_ev.call(g, g._pleat_pos(i))
			print("RO nyppy: vaihe %s" % g.mode)
			await get_tree().create_timer(1.0).timeout
			await ro_shot.call("6_valmis")
			for i in 160:
				await get_tree().process_frame
				if ro_ok[0]:
					break
			print("RO valmis: ok %s" % ro_ok[0])
			# Erä talteen ja vienti Päiville.
			ronttoset = 3
			var rm0 := mielihyva
			day = 5
			_kahvipoyta_day = -1
			_give_ronttoset()
			print("RO annettu: rönttösiä %d, kahvipöytä %s, mielihyvä %.0f -> %.0f" % [ronttoset, _kahvipoyta_day == day, rm0, mielihyva])
			_give_ronttoset()
			print("RO toinen kerta samana päivänä: rönttösiä %d" % ronttoset)
			var cam := Camera3D.new()
			home_int.add_child(cam)
			cam.position = Vector3(3.6, 1.7, 0.3)
			cam.look_at(home_int.to_global(Vector3(3.6, 0.8, -0.8)))
			cam.current = true
			await ro_shot.call("7_kahvipoyta")
			cam.position = Vector3(3.6, 1.1, -0.1)
			cam.look_at(home_int.to_global(Vector3(3.6, 0.8, -0.85)))
			await ro_shot.call("8_kahvipoyta_lahelta")
			get_tree().quit()
		"bikini_video":
			# Video Sinikasta lappubikineissä eri animaatioissa (Movie Maker: --write-movie, --fixed-fps 30): kamera
			# kiertää hahmoa, välillä lähikuva ylävartalosta. Lopuksi peli sulkeutuu.
			var stage := Node3D.new()
			add_child(stage)
			stage.global_position = Vector3(5000, 0, 5000)
			var lamp := DirectionalLight3D.new()
			lamp.rotation_degrees = Vector3(-40, 25, 0)
			lamp.shadow_enabled = true
			stage.add_child(lamp)
			var floor_m := B.mesh(stage, B.cyl(2.5, 2.5, 0.04, 48), Vector3(0, -0.02, 0), Color(0.42, 0.36, 0.26))  # hiekka (tumma: valo polttaa)
			floor_m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var c: Node3D = Looks.make(stage, Looks.sinikka_bikini())
			var cam := Camera3D.new()
			cam.fov = 38.0
			stage.add_child(cam)
			cam.current = true
			_hud.visible = false
			_note.visible = false
			var caption := Label.new()
			caption.add_theme_font_size_override("font_size", 30)
			caption.add_theme_color_override("font_outline_color", Color.BLACK)
			caption.add_theme_constant_override("outline_size", 8)
			caption.position = Vector2(40, 30)
			var layer := CanvasLayer.new()
			layer.layer = 20
			add_child(layer)
			layer.add_child(caption)
			var shots := [["Idle", "Seisoo", false], ["Walk", "Kävely", false], ["Dance", "Tanssi", false], ["Dance", "Tanssi, lähikuva", true],
				["Jump", "Hyppy", false], ["Punch_Cross", "Lyönti", false], ["Idle", "Seisoo, lähikuva", true]]
			var t_all := 0.0
			for sh in shots:
				c.play(sh[0], 0.2)
				caption.text = "Sinikka · " + sh[1]
				var t := 0.0
				while t < 4.0:
					var dt := get_process_delta_time()
					t += dt
					t_all += dt
					var a := t_all * 0.6
					var close: bool = sh[2]
					var r := 1.2 if close else 3.4
					var h := 1.25 if close else 1.1
					var look_y := 1.15 if close else 0.95
					cam.look_at_from_position(stage.global_position + Vector3(sin(a) * r, h, cos(a) * r), stage.global_position + Vector3(0, look_y, 0))
					await get_tree().process_frame
			get_tree().quit()
		"uutiset_sohva":
			# Kymppiuutisten loppukohtaus: sankari sohvalla lähikuvina edestä, sivulta, takaa ja ylhäältä.
			cutscene.news_tape("testi", func() -> void: pass)
			while cutscene.news_hero == null:
				await get_tree().process_frame
			await get_tree().create_timer(1.2, true, false, true).timeout
			var cam := Camera3D.new()
			cam.fov = 40.0
			cutscene.add_child(cam)
			var o: Vector3 = cutscene.TV_ROOM + cutscene.SOFA_SIT + Vector3(0, 0.55, 0)
			var hero: Node3D = cutscene.news_hero
			var sk: Skeleton3D = hero.skeleton
			for bi in sk.get_bone_count():
				var bn := sk.get_bone_name(bi)
				if bn in ["pelvis", "spine_03", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "hand_r", "middle_01_r"]:
					print("SOHVA luu %s %s" % [bn, hero.to_global(hero.bone_position(bn)) - cutscene.TV_ROOM])
			cutscene._layer.visible = false  # tekstit ja palkit pois lähikuvista
			for k in [["alku", Vector3(0, 0.4, -2.6)], ["kasi_sivu", Vector3(1.4, 0.15, -0.1)], ["kasi_edesta", Vector3(0.15, 0.35, -1.5)],
					["kasi_ylhaalta", Vector3(0.1, 1.4, -0.5)], ["edesta", Vector3(0, 0.4, -2.6)], ["sivulta", Vector3(-1.0, 0.1, -0.3)],
					["vino", Vector3(1.8, 0.6, -1.8)], ["ylhaalta", Vector3(0.01, 2.4, -0.3)], ["tyhja", Vector3(1.2, 0.5, -1.4)]]:
				if not is_instance_valid(hero) or not is_instance_valid(cam):
					print("SOHVA välikuva loppui ennen kuvaa %s (hidas kone)" % k[0])
					break
				hero.visible = k[0] != "tyhja"  # tyhjässä kuvassa sohvan painumat ilman istujaa
				cam.fov = 40.0
				cam.look_at_from_position(o + k[1], o, Vector3.UP)
				if k[0].begins_with("kasi"):  # lähikuva oikeasta kädestä ja käsinojan tölkistä
					var hp: Vector3 = (hero.to_global(hero.bone_position("hand_r")) + cutscene.TV_ROOM + cutscene.SOFA_CAN) / 2.0
					cam.fov = 25.0
					cam.look_at_from_position(hp + k[1], hp, Vector3.UP)
				cam.current = true
				_note.visible = false
				_msg.text = ""
				for i in 12:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % k[0]))
		"karhukuva":
			# Karhun lähikuvat: kävely sivulta, pystyyn nousu ja karjaisu edestä, laukka sivulta.
			if player == bike:
				_toggle_mount()
			_note.visible = false
			_hud.visible = false
			var c0 := walker_out.global_position + Vector3(6, 0, 6)
			var b := Beast.new()
			b.kind = "karhu"
			b.target = walker_out
			add_child(b)
			b.place(c0)
			b.set_physics_process(false)
			b.rotation.y = 0.0
			var cam := Camera3D.new()
			add_child(cam)
			cam.current = true
			var shoot := func(name: String, phase: String, speed: float, t: float, secs: float, from: Vector3) -> void:
				b.phase = phase
				b._speed = speed
				b._t = t
				var n := int(secs * 60.0)
				for i in n:
					b._t += 1.0 / 60.0
					b._animate(1.0 / 60.0)
					await get_tree().process_frame
				cam.look_at_from_position(b.global_position + from, b.global_position + Vector3(0, 0.9, 0), Vector3.UP)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			await shoot.call("kavely", "approach", 2.2, 0.0, 0.6, Vector3(-4.2, 1.2, -0.8))
			b._roar()
			await shoot.call("pysty", "standoff", 0.0, 0.0, 1.4, Vector3(-1.5, 1.5, -4.0))
			b._roar()
			await shoot.call("karjaisu", "standoff", 0.0, 5.0, 0.6, Vector3(-0.8, 1.1, -2.6))
			await shoot.call("laukka", "charge", 9.0, 0.0, 0.37, Vector3(-4.5, 1.0, -0.5))
		"keskustelu":
			# Keskusteluikkuna: Pekka (sienet, haava, kyyti harmaana) ja Arto, kuvat valinnoista ja vastauksesta.
			if player == bike:
				_toggle_mount()
			bucket = {"kantarelli": 2, "puolukka": 3}
			bitten = true
			beers = 0
			money = 2.0
			pekka.set_physics_process(false)
			arto.process_mode = Node.PROCESS_MODE_DISABLED
			_note.visible = false
			var shot := func(name: String) -> void:
				_msg.text = ""
				_msg_queue.clear()
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			walker_out.global_position = pekka.global_position + Vector3(2.6, 0.5, 1.4)
			walker_out.rotation.y = B.yaw_to(pekka.global_position - walker_out.global_position) + PI
			for i in 10:
				await get_tree().physics_frame
			print("KESK vihje '%s'" % _hint.text)
			await shot.call("_vihje.png")
			pekka.say("Perkele, ammuin toissapäivänä neljätoista saatanan kyyhkyä!")
			await shot.call("_vihjekupla.png")
			pekka.say("")
			var irow := -1
			for r in Settings.KEY_ROWS.size():
				if "interact" in Settings.KEY_ROWS[r][0]:
					irow = r
			var old_k: int = Settings.keys_of(irow)[0]
			Settings.bind_key(irow, 0, KEY_R)
			await shot.call("_vihje_r.png")
			print("KESK näppäin vaihdettu: '%s'" % _talk_prompt._key.text)
			Settings.bind_key(irow, 0, old_k)
			for i in 3:
				await get_tree().process_frame
			await get_tree().process_frame
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			await shot.call("_pekka.png")
			print("KESK Pekka: %s" % str(_talk_box._options.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]"))))
			# Numeronäppäin 1 = myy sienet
			var k := InputEventKey.new()
			k.physical_keycode = KEY_1
			k.pressed = true
			Input.parse_input_event(k)
			await get_tree().process_frame
			await shot.call("_myyty.png")
			print("KESK myyty: rahaa %.2f, info '%s', auki %s" % [money, _talk_box._info, _talk_box.is_open()])
			var q := InputEventKey.new()
			q.physical_keycode = KEY_ESCAPE
			q.pressed = true
			Input.parse_input_event(q)
			for i in 3:
				await get_tree().process_frame
			print("KESK suljettu: auki %s, ohjaus %s" % [_talk_box.is_open(), walker_out.controls_enabled])
		"hiirisisalla":
			# Hiiren napit sisätiloissa vapaalla kursorilla: vasen nappi = toiminto kylmiöllä (kuutonen koriin).
			Settings.values["mouse_steer_indoor"] = false
			_enter_shop()
			interior.walker.position = interior.COOLER_SPOT
			for i in 10:
				await get_tree().process_frame
			var mid := get_viewport().get_visible_rect().size / 2.0
			print("HIIRI tila %s, hiiri %s, hint '%s', leijuu %s" % [state, Input.mouse_mode, interior.hint,
				get_viewport().gui_get_hovered_control()])
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.position = mid
			ev.global_position = mid
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 2:
				await get_tree().process_frame
			var up := ev.duplicate()
			up.pressed = false
			Input.parse_input_event(up)
			for i in 3:
				await get_tree().process_frame
			print("HIIRI vasen nappi: kuutonen %s" % interior.has_beer)
		"ohjerivi":
			# Näppäinohjerivi seuraa asetuksia: syö T -> R ja takaisin.
			var erow := -1
			for r in Settings.KEY_ROWS.size():
				if "eat" in Settings.KEY_ROWS[r][0]:
					erow = r
			for i in 5:
				await get_tree().process_frame
			print("OHJERIVI ennen: '%s'" % _help_text())
			var old_k: int = Settings.keys_of(erow)[0]
			Settings.bind_key(erow, 0, KEY_R)
			for i in 5:
				await get_tree().process_frame
			print("OHJERIVI syö R:ään: '%s'" % _help_text())
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_r.png"))
			Settings.bind_key(erow, 0, old_k)
		"keskustelut":
			# Muiden hahmojen keskusteluikkunat: kauppias kassalla ja Korpi-Kalle pannulla.
			if player == bike:
				_toggle_mount()
			_note.visible = false
			var snap := func(name: String) -> void:
				_msg.text = ""
				_msg_queue.clear()
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			var press := func() -> void:
				await get_tree().process_frame
				Input.action_press("interact")
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release("interact")
			money = 9.0
			_enter_shop()
			for g in interior._queue:
				g.queue_free()
			interior._queue.clear()
			interior.has_beer = true
			interior.cart["makkara"] = 3.5
			interior.walker.set_carrying(true)
			interior.walker.position = interior.QUEUE_FRONT
			for i in 10:
				await get_tree().physics_frame
			await snap.call("_kassa_vihje.png")
			await press.call()
			await snap.call("_kassa.png")
			print("KESKUSTELUT kauppias: %s" % str(_talk_box._options.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]"))))
			_talk_box.close()
			mokki.ensure_built()
			money = 40.0
			_kalle_sold = 0
			walker_out.global_position = kalle.to_global(Vector3(0.6, 0.5, -2.2))
			walker_out.look_at(kalle.global_position + Vector3(0, 0.5, 0), Vector3.UP)
			state = "ulkona"
			interior.leave()
			for i in 20:
				await get_tree().physics_frame
			await press.call()
			await snap.call("_kalle.png")
			print("KESKUSTELUT Kalle: %s" % str(_talk_box._options.map(func(o): return o.text)))
		"maksamatta":
			# Maksamatta ulos: rahaa on, mutta lähdetään ovesta. Kauppias perään; tappiolla tavarat takaisin, voitolla jää.
			if player == bike:
				_toggle_mount()
			for win in [false, true]:
				money = 50.0
				has_sausage = false
				paivi_bag.clear()
				_enter_shop()
				for g in interior._queue:
					g.queue_free()
				interior._queue.clear()
				interior.cart["makkara"] = 3.5
				interior.bag["maito"] = "sininen"
				interior.walker.set_carrying(true)
				interior.walker.position = ShopInterior.DOOR
				for i in 5:
					await get_tree().physics_frame
				await get_tree().process_frame
				print("MAKSAMATTA ovella: hint '%s'" % _hint.text)
				await get_tree().process_frame
				Input.action_press("interact")
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release("interact")
				for i in 5:
					await get_tree().process_frame
				print("MAKSAMATTA ulos: tila %s, makkara %s, Päivin kassi %s, rahaa %.2f, kauppias perässä %s, viesti '%s'" % [state,
					has_sausage, paivi_bag, money, is_instance_valid(_shop_chaser), _msg.text.replace("
", " | ")])
				_kauppias_fight_end(win, "")
				print("MAKSAMATTA tappelu %s: makkara %s, Päivin kassi %s, viesti '%s'" % ["voitto" if win else "tappio", has_sausage,
					paivi_bag, _msg.text])
				await get_tree().create_timer(3.5).timeout
				print("MAKSAMATTA poliisi %s: %s, viesti '%s'" % ["voiton jälkeen" if win else "tappion jälkeen",
					police != null and is_instance_valid(police), _msg.text.replace("\n", " | ")])
		"kauppapalautus":
			# Rahat ei riitä: kalja ja makkara palautetaan hyllyyn, sitten kassalla Q jättää ostokset tiskille.
			if player == bike:
				_toggle_mount()
			money = 3.0
			_enter_shop()
			for g in interior._queue:
				g.queue_free()
			interior._queue.clear()
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			var go := func(at: Vector3) -> void:
				interior.walker.position = at
				for i in 5:
					await get_tree().physics_frame
			await go.call(interior.COOLER_SPOT)
			await press.call("interact")
			print("PALAUTUS kylmiö: kalja=%s hint '%s'" % [interior.has_beer, _hint.text])
			await go.call(interior.GRILL_SPOT)
			await press.call("interact")
			print("PALAUTUS grilli: kori=%s hint '%s'" % [interior.cart, _hint.text])
			await go.call(interior.QUEUE_FRONT)
			print("PALAUTUS kassalla: hint '%s' kauppias '%s'" % [_hint.text.replace("
", " | "), interior._cashier_bubble.text])
			await press.call("interact")
			print("PALAUTUS kauppias-ikkuna %s: %s" % [_talk_box.is_open(), str(_talk_box._options.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]")))])
			_talk_box.close()
			print("PALAUTUS maksuyritys: maksettu=%s" % interior.has_paid)
			await go.call(interior.GRILL_SPOT)
			await press.call("bell")
			print("PALAUTUS grilliin Q: kori=%s" % [interior.cart])
			await go.call(interior.COOLER_SPOT)
			print("PALAUTUS kylmiöllä: hint '%s'" % _hint.text)
			await press.call("interact")
			print("PALAUTUS kylmiöön E: kalja=%s" % interior.has_beer)
			await press.call("interact")
			await go.call(interior.QUEUE_FRONT)
			await press.call("interact")
			_test_talk(["jata"])
			print("PALAUTUS kassalle jätetty: kalja=%s kori=%s kauppias '%s' hint '%s'" % [interior.has_beer, interior.cart,
				interior._cashier_bubble.text, _hint.text])
			await go.call(interior.DOOR)
			print("PALAUTUS ovella: hint '%s'" % _hint.text)
		"vessa":
			# Kodin WC: ykkönen ja kakkonen (ponnistus vihreällä, 5 arkkia).
			_toggle_mount()
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			# Pöntöllä: valikko auki, valinta (ykkönen = 1. rivi, kakkonen = 2.), minipeli pelataan läpi.
			var play := func(choice: int, sheets: int) -> void:
				print("VESSA valikko auki %s, kysymys '%s'" % [_item_menu.is_open(), _item_menu._title.text])
				if choice == 2:
					await press.call("back")
				await press.call("interact")
				var g: CanvasLayer = _wc_game
				if g.mode == "ykkonen":
					var guard := 0
					while is_instance_valid(g) and guard < 3000:
						guard += 1
						var aim: Vector2 = g._aim
						Input.action_release("left")
						Input.action_release("right")
						Input.action_release("forward")
						Input.action_release("back")
						if aim.x > 8.0:
							Input.action_press("left", clampf(aim.x / 60.0, 0.2, 1.0))
						elif aim.x < -8.0:
							Input.action_press("right", clampf(-aim.x / 60.0, 0.2, 1.0))
						if aim.y > 8.0:
							Input.action_press("forward", clampf(aim.y / 60.0, 0.2, 1.0))
						elif aim.y < -8.0:
							Input.action_press("back", clampf(-aim.y / 60.0, 0.2, 1.0))
						await get_tree().process_frame
					for a2 in ["left", "right", "forward", "back"]:
						Input.action_release(a2)
				else:
					# Testi tarkistaa kulun (ponnistukset, arkit, tukos), ei ajoitusta: neula pysäytetään vihreälle ennen
					# painallusta. Neulaa odottamalla hidas kone (iso delta) hyppäsi vihreän yli ja ajo jumittui aikarajaan.
					var guard := 0
					while is_instance_valid(g) and g._phase == "push" and guard < 50:
						guard += 1
						g._needle = (WcGame.GREEN.x + WcGame.GREEN.y) / 2.0
						g._needle_speed = 0.0
						await press.call("interact")
					for k in sheets:
						await press.call("interact")
					await press.call("brake")
				for i in 5:
					await get_tree().process_frame
				print("VESSA tulos: '%s'" % _msg.text.replace("\n", " | "))
			walker_out.global_position = home_door + Vector3(0, 0.3, 0)
			for i in 10:
				await get_tree().physics_frame
			await press.call("interact")
			home_int.walker.position = home_int.SPOTS.wc[0]
			for i in 5:
				await get_tree().physics_frame
			print("VESSA koti: '%s'" % home_int.hint)
			await press.call("interact")
			await play.call(1, 0)
			await press.call("interact")
			await play.call(2, 5)
			print("VESSA kävelijä liikkuu %s, kiireinen %s" % [home_int.walker.controls_enabled, home_int.busy])
		"mokkivessa":
			# Mökin pesuhuoneen pönttö (kakkonen, 12 arkkia = tukos) ja pihan huussi (kakkonen, 12 arkkia: ei tukosta).
			_toggle_mount()
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			# Pöntöllä: valikko auki, valinta (ykkönen = 1. rivi, kakkonen = 2.), minipeli pelataan läpi.
			var play := func(choice: int, sheets: int) -> void:
				print("VESSA valikko auki %s, kysymys '%s'" % [_item_menu.is_open(), _item_menu._title.text])
				if choice == 2:
					await press.call("back")
				await press.call("interact")
				var g: CanvasLayer = _wc_game
				if g == null:
					print("VESSA minipeli ei auennut")
					return
				if g.mode == "ykkonen":
					var guard := 0
					while is_instance_valid(g) and guard < 3000:
						guard += 1
						var aim: Vector2 = g._aim
						Input.action_release("left")
						Input.action_release("right")
						Input.action_release("forward")
						Input.action_release("back")
						if aim.x > 8.0:
							Input.action_press("left", clampf(aim.x / 60.0, 0.2, 1.0))
						elif aim.x < -8.0:
							Input.action_press("right", clampf(-aim.x / 60.0, 0.2, 1.0))
						if aim.y > 8.0:
							Input.action_press("forward", clampf(aim.y / 60.0, 0.2, 1.0))
						elif aim.y < -8.0:
							Input.action_press("back", clampf(-aim.y / 60.0, 0.2, 1.0))
						await get_tree().process_frame
					for a2 in ["left", "right", "forward", "back"]:
						Input.action_release(a2)
				else:
					# Testi tarkistaa kulun (ponnistukset, arkit, tukos), ei ajoitusta: neula pysäytetään vihreälle ennen
					# painallusta. Neulaa odottamalla hidas kone (iso delta) hyppäsi vihreän yli ja ajo jumittui aikarajaan.
					var guard := 0
					while is_instance_valid(g) and g._phase == "push" and guard < 50:
						guard += 1
						g._needle = (WcGame.GREEN.x + WcGame.GREEN.y) / 2.0
						g._needle_speed = 0.0
						await press.call("interact")
					for k in sheets:
						await press.call("interact")
					await press.call("brake")
				for i in 5:
					await get_tree().process_frame
				print("VESSA tulos: '%s'" % _msg.text.replace("\n", " | "))
			walker_out.global_position = mokki.porch_pos(0.9)
			for i in 10:
				await get_tree().physics_frame
			_enter_mokki()
			mokki_int.walker.position = mokki_int.SPOTS.wc[0]
			for i in 10:  # vihje päivittyy _processissa: prosessiruutuja, ei fysiikkaruutuja
				await get_tree().process_frame
			print("VESSA mökki: '%s'" % mokki_int.hint)
			await press.call("interact")
			await play.call(2, 12)
			_on_mokki_exited()
			walker_out.global_position = mokki.to_global(Mokki.HUUSSI_LOCAL + Vector3(0, 0.3, 1.3))
			for i in 10:
				await get_tree().physics_frame
			print("VESSA huussi: '%s'" % _hint.text)
			await press.call("interact")
			await play.call(2, 12)
		"lappu":
			# Aamulappu ja samaan aikaan pitkä viesti ja vihje: tekstit lapun oikealla puolella, eivät sen alla.
			_day_note("Huomenta! Mää lähin jo.", "Se nurmikko ei leikkaa itseään!\nAnna-Liisa sano aidan takaa, että meillä on kohta ihan heinäpelto!")
			for i in 30:
				await get_tree().process_frame
			_show_message("Päivä 5 alkaa kotoa.\nPyörä jäi eilen muualle – katso kartasta (M), minne.\nJossain päin kylää pojat pelaa jalkapalloa.", 6.0)
			for i in 3:
				await get_tree().process_frame
			_hint.text = "Ovi ei aukea kaljat kädessä – Päivi näkee! Piilota kaljat ensin jemmaan (E)."
			print("LAPPU näkyy %s, lapun oikea reuna %.0f, viestin vasen reuna %.0f" % [_note.is_showing(),
				_note._paper.get_global_rect().end.x, _msg.get_global_rect().position.x])
		"mokkijuoksu":
			# Juoksukaljat Vaalan Tervaportissa: ei taksia, kauppias saa mopon kiinni, tappio vie kaljat ja Koskenkorvat.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.0, 0.5, 0.0))
			for i in 10:
				await get_tree().physics_frame
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			mp.position = vl.kmarket_door + Vector3(0, 0.6, 0)
			for i in 10:
				await get_tree().physics_frame
			_enter_vaala_shop()
			interior.has_beer = true
			interior.has_paid = true
			interior.stolen = true
			var pv0 := viina_pullot
			_on_shop_exited(true)
			await get_tree().process_frame
			print("VJUOKSU alku: kaljat %d, kauppias %s, viesti '%s'" % [beers, _chasing(), _msg.text.replace("\n", " ")])
			for i in 600:
				await get_tree().physics_frame
				if state == "fight":
					break
			print("VJUOKSU kiinni: tila %s, kauppias korkeus %.1f, mopo %.1f" % [state, _shop_chaser.global_position.y if is_instance_valid(_shop_chaser) else -1.0, mp.global_position.y])
			while fight._phase != "fight":
				await get_tree().process_frame
			for i in 40:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tappelu.png"))
			fight._p.take_hit(999.0, 1.0, 5.0)
			while state == "fight":
				await get_tree().process_frame
			print("VJUOKSU tappio: tila %s, kaljat %d, pullot %d -> %d, vaala %s, viesti '%s'" % [state, beers, pv0, viina_pullot,
				_in_vaala, _msg.text.replace("\n", " ")])
		"mokkivaalatiet":
			# Kaikki Vaalan tiet ajettaviksi: mopon kapseli (r 0,4, 1,8 m) 0,3 m maan yläpuolella 1,5 m välein reittiä,
			# risteysten haaroja ja OSM-teitä pitkin. Osuma = este (rakennus, aita, kaide, puomi) tai liian jyrkkä maa.
			_start_mopo()
			var vl: Node3D = mopo_trip.vaala
			var mp: CharacterBody3D = mopo_trip.mopo
			for car in mopo_trip._cars:
				car.process_mode = Node.PROCESS_MODE_DISABLED
				car.visible = false
			for i in 5:
				await get_tree().physics_frame
			var space := get_world_3d().direct_space_state
			var cap := CapsuleShape3D.new()
			cap.radius = 0.4
			cap.height = 1.8
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.collision_mask = mp.collision_mask
			q.exclude = [mp.get_rid()]
			var lines: Array = []  # [nimi, pisteet (paikallinen Vector3, y = tien taso tai NAN)]
			var main_pts: Array = []
			for i in range(6, vl.road.size()):  # alku on mökin pihassa (mopo lähtee parkista)
				main_pts.append(vl.road_pos(i) + vl.road_dir(i).cross(Vector3.UP) * 1.6)  # oikea kaista
			lines.append(["reitti", main_pts])
			for b in vl.data.branches:
				var bp: Array = []
				for k in b.pts.size() - 3:  # umpitien puomi lopussa
					bp.append(Vector3(b.pts[k][0], NAN, b.pts[k][2]))
				lines.append(["haara " + b.name, bp])
			for r in vl.data.side_roads:
				if r.kind != "road" or r.hw in ["footway", "cycleway", "path", "pedestrian", "steps"]:
					continue
				var sp: Array = []
				for k in r.pts.size():
					sp.append(Vector3(r.pts[k][0], NAN, r.pts[k][1]))
				lines.append(["%s (%s)" % [r.name if r.name != "" else "nimetön", r.hw], sp])
			var bad := {}
			var total_m := 0.0
			for ln in lines:
				var pts: Array = ln[1]
				for k in pts.size() - 1:
					var a: Vector3 = pts[k]
					var b2: Vector3 = pts[k + 1]
					var seg := Vector2(b2.x - a.x, b2.z - a.z).length()
					total_m += seg
					var steps := maxi(int(seg / 1.5), 1)
					for t in steps:
						var f := float(t) / steps
						var x := lerpf(a.x, b2.x, f)
						var z := lerpf(a.z, b2.z, f)
						var gy: float = vl.h(x, z) if is_nan(a.y) else lerpf(a.y, b2.y, f)
						# Maa törmäysmuodoista (silta, alikulku): säde ylhäältä.
						var top := vl.to_global(Vector3(x, gy + 2.5, z))
						var ray := PhysicsRayQueryParameters3D.create(top, top - Vector3(0, 8, 0), mp.collision_mask, [mp.get_rid()])
						var hit := space.intersect_ray(ray)
						var y := gy
						if not hit.is_empty():
							y = vl.to_local(hit.position).y
						q.transform = Transform3D(Basis(), vl.to_global(Vector3(x, y + 0.9 + 0.3, z)))
						var res := space.intersect_shape(q, 4)
						var why := ""
						if not hit.is_empty() and (hit.normal as Vector3).y < 0.7:
							why = "jyrkkä/seinä (normaali %.2f)" % (hit.normal as Vector3).y
						for rr in res:
							var col: Object = rr.collider
							why = "este %s/%s" % [col.name, (col.get_parent().name if col.get_parent() != null else "")]
							break
						if why != "":
							var key := "%s @ %d,%d" % [ln[0], int(x / 10.0) * 10, int(z / 10.0) * 10]
							if not bad.has(key):
								bad[key] = why
			print("TIET tarkistettu %d viivaa, %.1f km, ongelmia %d" % [lines.size(), total_m / 1000.0, bad.size()])
			for key in bad:
				print("TIET  ", key, ": ", bad[key])
		"mokkisanttulava":
			# Hommat tehty -> Santtu ehdottaa lavaa, suostutaan, mopolle (Santtu taakse), lavalle (Santtu tanssii).
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(0.9)
			_hommat_arrive()
			hommat.start_day()
			for t in hommat.tasks:
				if not t in hommat.done:
					hommat.done.append(t)
			hommat.active = true
			print("SANTTU tarjoaa: %s, tervehdys '%s'" % [_santtu_offers_lava(), _talk_hello("santtu")])
			_talk_who = "santtu"
			var r := _on_santtu_menu("lava")
			print("SANTTU vastaa: '%s'" % r[0])
			walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.0, 0.5, 0.0))
			_start_mopo()
			for i in 30:
				await get_tree().process_frame
			print("SANTTU kyydissä %s, pihalla näkyy %s, viesti '%s'" % [_santtu_riding, mokki.santtu.visible, _msg.text])
			var mp: CharacterBody3D = mopo_trip.mopo
			var cam := Camera3D.new()
			add_child(cam)
			cam.look_at_from_position(mp.to_global(Vector3(2.2, 1.3, 0.4)), mp.to_global(Vector3(0, 1.0, 0.3)))
			cam.current = true
			_msg.text = ""
			_note.visible = false
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mopo.png"))
			money = 40.0
			mp.position = mopo_trip.vaala.lava_door + Vector3(0, 0.6, 0)
			_enter_lava(true)  # lippu ostettu
			for i in 30:
				await get_tree().process_frame
			_lava_game._cam.look_at_from_position(_lava_game.to_global(Vector3(-2.5, 2.2, 6.5)), _lava_game.to_global(Vector3(-2.5, 1.2, 2.4)))
			_lava_game.set_process(false)
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_lava.png"))
			_lava_game.set_process(true)
			_lava_game.finished.emit(0.6)
			for i in 5:
				await get_tree().process_frame
			mopo_trip.finished.emit("paapeli")
			for i in 5:
				await get_tree().process_frame
			print("SANTTU kotona: kyydissä %s, pihalla näkyy %s" % [_santtu_riding, mokki.santtu.visible])
			get_tree().quit()
		"mokkipohjoinen":
			# Mökin pohjoiset kohteet: Salmisen uimaranta, Ranta-Rosvo, Keskimmäisen laavu, tynnyrisauna, laituri ja vene.
			_toggle_mount()
			var cam := Camera3D.new()
			cam.far = 2000.0
			add_child(cam)
			var shot := func(name: String, at: Vector3, from: Vector3) -> void:
				cam.look_at_from_position(mokki.to_global(at + from), mokki.to_global(at + Vector3(0, 1.0, 0)))
				cam.current = true
				for i in 20:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			_msg.text = ""
			_note.visible = false
			print("POHJOINEN laavu %s sauna %s laituri %s vene %s rosvo %s ranta %s" % [mokki.laavu_fire, mokki.barrel_door,
				mokki.north_dock, mokki.north_boat.position if mokki.north_boat else null, mokki.rosvo_pos, mokki.beach_pos])
			var dd := Vector3(mokki.north_dock_dir.x, 0, mokki.north_dock_dir.y)
			await shot.call("_laavu.png", mokki.laavu_fire, dd * 3.0 - dd.cross(Vector3.UP) * 4.0 + Vector3(0, 1.5, 0))
			await shot.call("_sauna.png", mokki.barrel_door, dd * 4.5 + dd.cross(Vector3.UP) * 3.5 + Vector3(0, 0.8, 0))
			await shot.call("_laituri.png", mokki.north_dock, dd * 12.0 + dd.cross(Vector3.UP) * 8.0 + Vector3(0, 4, 0))
			await shot.call("_rosvo.png", mokki.rosvo_pos, Vector3(2.5, 1.2, 4.5))
			await shot.call("_ranta.png", mokki.beach_pos, Vector3(14, 6, 10))
			var ref := Vector3(120, 0, -250)
			ref.y = Mokki.h(ref.x, ref.z)
			await shot.call("_vertailu.png", ref, Vector3(14, 6, 10))
			# Kävely: pelaaja laiturille, kalastus ja uinti.
			for spot in [["ranta", mokki.beach_pos], ["rosvo", mokki.rosvo_pos], ["laavu", mokki.laavu_fire], ["sauna", mokki.barrel_door], ["laituri", mokki.north_dock]]:
				walker_out.global_position = mokki.to_global(spot[1] + Vector3(0, 0.6, 0))
				walker_out.velocity = Vector3.ZERO
				for i in 20:
					await get_tree().physics_frame
				_hint.text = ""
				for i in 3:
					await get_tree().process_frame
				print("POHJOINEN %s: alueella %s, vihje '%s', y %.2f" % [spot[0], Mokki.in_area(spot[1].x, spot[1].z), _hint.text, mokki.to_local(walker_out.global_position).y])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kavely.png"))
			_paper.toggle()
			_paper._vcenter = Vector2(20, -900)
			_paper._vzoom = 0.3
			_paper._view.queue_redraw()
			_paper.queue_redraw()
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kartta.png"))
			_paper.toggle()
			get_tree().quit()
		"vaalakoodi":
			# Huijauskoodi: "vaala" kotipihalla vie Vaalaan Gasthausin pihaan seuraavaan aamuun, mopo pihassa.
			var d0 := day
			for c in CHEAT_VAALA:
				var ev := InputEventKey.new()
				ev.pressed = true
				ev.keycode = OS.find_keycode_from_string(c.to_upper())
				ev.unicode = c.unicode_at(0)
				Input.parse_input_event(ev)
				await get_tree().process_frame
				var up := ev.duplicate()
				up.pressed = false
				Input.parse_input_event(up)
				await get_tree().process_frame
			for i in 30:
				await get_tree().process_frame
			var vl: Node3D = mopo_trip.vaala if mopo_trip != null else null
			for i in 60:
				await get_tree().physics_frame
			print("KOODI vaala: päivä %d -> %d, Vaalassa %s, mopo Gasthausilta %.1f m, maasta %.2f m, viesti '%s'" % [d0, day, _in_vaala,
				mopo_trip.mopo.position.distance_to(vl.door_pos("gasthaus")) if vl != null else -1.0,
				mopo_trip.mopo.position.y - vl.h(mopo_trip.mopo.position.x, mopo_trip.mopo.position.z) if vl != null else -99.0, _msg.text])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
		"karttaveto":
			# Paperikartta kosketuksella: veto vierittää (ei aseta kohdetta), napautus asettaa kohteen;
			# mökillä kahden sormen nipistys zoomaa.
			if player == bike:
				_toggle_mount()
			_paper.toggle()
			for i in 3:
				await get_tree().process_frame
			var c: Vector2 = _paper._view.position + _paper._view.size / 2.0
			var mb := func(pos: Vector2, down: bool) -> void:
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = down
				e.position = pos
				_paper._gui_input(e)
			var s0: Vector2 = _paper._vcenter
			mb.call(c, true)
			for k in 12:
				var mm := InputEventMouseMotion.new()
				mm.position = c + Vector2(0, -20.0 * (k + 1))
				mm.relative = Vector2(0, -20)
				mm.button_mask = MOUSE_BUTTON_MASK_LEFT
				_paper._gui_input(mm)
			mb.call(c + Vector2(0, -240), false)
			print("KARTTAVETO veto ylös: keskipiste %s -> %s, kohde '%s'" % [s0, _paper._vcenter, str(_paper.target)])
			# Rullalla zoomaus hiiren kohtaan kyläkartalla.
			var zk0: float = _paper._vzoom
			for k in 3:
				var wh := InputEventMouseButton.new()
				wh.button_index = MOUSE_BUTTON_WHEEL_UP
				wh.pressed = true
				wh.position = c
				_paper._gui_input(wh)
			print("KARTTAVETO kylä rulla: zoom %.2f -> %.2f px/m" % [zk0, _paper._vzoom])
			mb.call(c, true)
			mb.call(c, false)
			print("KARTTAVETO napautus: kohde '%s'" % [str(_paper.target)])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kartta.png"))
			_paper.toggle()
			mokki.ensure_built()
			walker_out.global_position = MOKKI_POS + Vector3(5, 2, 5)
			for i in 10:
				await get_tree().physics_frame
			_paper.toggle()
			for i in 3:
				await get_tree().process_frame
			var z0: float = _paper._vzoom
			var vc: Vector2 = _paper._view.global_position + _paper._view.size / 2.0
			var touch := func(i: int, pos: Vector2, down: bool) -> void:
				var e := InputEventScreenTouch.new()
				e.index = i
				e.position = pos
				e.pressed = down
				_paper._input(e)
			var drag := func(i: int, pos: Vector2) -> void:
				var e := InputEventScreenDrag.new()
				e.index = i
				e.position = pos
				_paper._input(e)
			touch.call(0, vc - Vector2(50, 0), true)
			touch.call(1, vc + Vector2(50, 0), true)
			for k in 10:
				drag.call(0, vc - Vector2(50 + 10 * (k + 1), 0))
				drag.call(1, vc + Vector2(50 + 10 * (k + 1), 0))
			touch.call(0, vc, false)
			touch.call(1, vc, false)
			print("KARTTAVETO mökki vaala=%s nipistys: zoom %.3f -> %.3f" % [_paper._vaala, z0, _paper._vzoom])
			_paper.toggle()
		"mokkieat":
			# Vaalan matkalla T: pulla mopon selässä, vauhdissa ei, viina jalan.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.0, 0.5, 0.0))
			for i in 10:
				await get_tree().physics_frame
			_start_mopo()
			food["pulla"] = 1
			viina_pullot = 1
			var mp: CharacterBody3D = mopo_trip.mopo
			var press := func(action: String) -> void:
				await get_tree().process_frame
				Input.action_press(action)
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			for i in 30:
				await get_tree().physics_frame
			await press.call("eat")
			print("MOPOEAT open=", _item_menu.is_open(), " mopo_ctrl=", mp.controls_enabled, " door_block=", mopo_trip.menu_open)
			await press.call("interact")
			print("MOPOEAT pulla=", food.get("pulla", 0), " open=", _item_menu.is_open(), " mopo_ctrl=", mp.controls_enabled, " state=", state)
			Input.action_press("forward")
			for i in 120:
				await get_tree().physics_frame
			await press.call("eat")
			Input.action_release("forward")
			print("MOPOEAT fast speed=%.1f open=" % mp.speed, _item_menu.is_open(), " msg=", _msg.text)
			Input.action_press("brake")
			for i in 180:
				await get_tree().physics_frame
				if absf(mp.speed) < 0.5:
					break
			Input.action_release("brake")
			await press.call("mount")
			for i in 10:
				await get_tree().physics_frame
			await press.call("eat")
			print("MOPOEAT foot=", mopo_trip.on_foot != null, " open=", _item_menu.is_open(), " walker_ctrl=", walker_out.controls_enabled)
			await press.call("interact")
			print("MOPOEAT viina=", viina_pullot, " walker_ctrl=", walker_out.controls_enabled, " state=", state)
		"mokkimopo":
			# Mopomatka: lähtö Paapelista, ajo alusta, kuvat reitin varrelta (_1 lähtö, _2 Neittäväntie, _3 silta,
			# _4 Siitari) ja saapuminen baariin.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Mokki.MOPO_LOCAL + Vector3(1.0, 0.5, 0.0))
			for i in 10:
				await get_tree().physics_frame
			var tb := Time.get_ticks_msec()
			_start_mopo()
			print("MOPO käynnistys %d ms" % (Time.get_ticks_msec() - tb))
			var mp: CharacterBody3D = mopo_trip.mopo
			var vl: Node3D = mopo_trip.vaala
			var snap := func(name: String) -> void:
				for i in 30:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			Input.action_press("forward")
			for i in 240:
				await get_tree().physics_frame
			Input.action_release("forward")
			print("MOPO 4 s: %.1f km/h, y %.2f tie %.2f, %s" % [mp.speed * 3.6, mp.position.y, vl.h(mp.position.x, mp.position.z), mopo_trip.status])
			await snap.call("_1.png")
			for spot in [["_2.png", 0.3], ["_3.png", -1.0], ["_4.png", -2.0]]:
				var si: int
				if spot[1] == -1.0:
					si = int(vl.data.bridges[0][0]) - 25
				elif spot[1] == -2.0:
					si = vl.nearest(vl.siitari_park)[0] - 30
				else:
					si = int(vl.road.size() * spot[1])
				var d: Vector3 = vl.road_dir(si)
				mp.position = vl.road_pos(si) + Vector3(0, 0.6, 0) + d.cross(Vector3.UP) * 1.8
				mp.rotation.y = atan2(-d.x, -d.z)
				mp.speed = 8.0
				mp.activate_camera()
				await snap.call(spot[0])
				print("MOPO %s: %s | hint '%s'" % [spot[0], mopo_trip.status, _hint.text.replace("\n", " / ")])
			# Yleiskuvat: Oulujoen silta sivulta ja Siitari Vaalantieltä (_5, _6).
			_msg.text = ""
			var oc := Camera3D.new()
			oc.far = 2000.0
			add_child(oc)
			var bm: Vector3 = mopo_trip.to_global(vl.road_pos(int((vl.data.bridges[0][0] + vl.data.bridges[0][1]) / 2)))
			var bdir: Vector3 = vl.road_dir(int(vl.data.bridges[0][0]))
			oc.look_at_from_position(bm + bdir.cross(Vector3.UP) * 70.0 + Vector3(0, 12, 0), bm)
			oc.current = true
			await snap.call("_5.png")
			var sd: Vector3 = mopo_trip.to_global(vl.siitari_door)
			var sc3 := Vector3(vl.siitari.x, sd.y - VAALA_POS.y, vl.siitari.y)
			var ni3: Array = vl.nearest(sc3)
			var rp3: Vector3 = mopo_trip.to_global(vl.road_pos(ni3[0]))
			var sgc: Vector3 = mopo_trip.to_global(sc3)
			oc.look_at_from_position(rp3 + (rp3 - sgc).normalized() * 12.0 + Vector3(0, 6, 0), sgc + Vector3(0, 3, 0))
			await snap.call("_6.png")
			mp.activate_camera()
			mp.position = vl.siitari_park + Vector3(0, 0.5, 0)
			mp.speed = 0.0
			for i in 20:
				await get_tree().physics_frame
			print("MOPO Siitarilla: hint '%s', ovi %s parkki %s" % [_hint.text, vl.siitari_door, vl.siitari_park])
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			print("MOPO baari: tila %s, valikko auki %s, viesti: %s" % [state, _item_menu.is_open(), _msg.text])
			_item_menu.hide()
			_on_siitari("lahde")
			print("MOPO paluu: kohde %s, aktiivinen %s, %s" % [mopo_trip.target, mopo_trip.active, mopo_trip.status.replace("\n", " / ")])
			mp.position = vl.road_pos(30) + Vector3(0, 0.6, 0)
			for i in 20:
				await get_tree().physics_frame
			print("MOPO Paapelin tiellä: matka jatkuu %s, hint '%s'" % [mopo_trip.active, _hint.text])
			# Pihaan ajettaessa kartta vaihtuu mökille itsestään (ei E:tä).
			mp.position = vl.mokki_mopo + (vl.road_pos(3) - vl.mokki_mopo).normalized() * 6.0 + Vector3(0, 0.6, 0)
			for i in 20:
				await get_tree().physics_frame
			var wl2: Vector3 = mokki.to_local(walker_out.global_position)
			print("MOPO kotona: tila %s, kävelijä mökillä %.1f %.1f, mopo pihassa %s" % [state, wl2.x, wl2.z, mokki.mopo_parked.visible])
			# Toinen kerta: kalja Siitarissa -> Santtu hakee.
			_start_mopo()
			mp.position = vl.siitari_park + Vector3(0, 0.5, 0)
			for i in 10:
				await get_tree().physics_frame
			mopo_trip.stop()
			_on_mopo_arrived()
			var m0 := money
			_item_menu.hide()
			_on_siitari("karhu")
			await get_tree().process_frame
			_item_menu.hide()
			_on_siitari("lahde")
			print("MOPO kalja: rahaa %.2f -> %.2f, humala %.2f, tila %s, viesti: %s" % [m0, money, tilat.value("humala"), state, _msg.text])
			# Vaalan pankkiautomaatti ja auton alle jääminen: auto takaa täydellä vauhdilla, mopo seisoo kaistalla.
			_start_mopo()
			mp.position = vl.atm_pos + Vector3(0, 0.5, 0)
			mp.speed = 0.0
			for i in 10:
				await get_tree().physics_frame
			var m1 := money
			print("MOPO otto: hint '%s'" % _hint.text)
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			print("MOPO otto: rahaa %.2f -> %.2f, viesti: %s" % [m1, money, _msg.text])
			var si2 := 300
			var d2: Vector3 = vl.road_dir(si2)
			mp.position = vl.road_pos(si2) + d2.cross(Vector3.UP) * 1.6 + Vector3(0, 0.5, 0)
			mp.rotation.y = atan2(-d2.x, -d2.z)
			mp.speed = 0.0
			var car0: Node3D = mopo_trip._cars[0]
			car0.set_line_t(float(si2 - 5), 1)
			for i in 90:
				await get_tree().physics_frame
				if state == "cutscene":
					break
			await snap.call("_kuolema.png")
			print("MOPO kolari: tila %s, alaotsikko: %s" % [state, cutscene._sub.text])
			for i in 900:
				await get_tree().process_frame
				if state != "cutscene":
					break
			print("MOPO kolarin jälkeen: tila %s, kotona %s, päivä %d" % [state, player.global_position.distance_to(_koti_spawn()) < 12.0, day])
		"mokkiviina":
			# Viinakätköt: paikat, HUD:n suunta ja matka kätkön vieressä (kuva _hud), kävely kätkölle ja avaus E:llä.
			viina_found = []
			_toggle_mount()
			var vp: Array[Vector2] = Mokki.viina_positions()
			print("VIINA paikat ", vp, " mökistä ", vp.map(func(q: Vector2) -> int: return roundi(q.distance_to(Mokki.COTTAGE_LOCAL))))
			var q0: Vector2 = vp[0]
			var toward := (Mokki.COTTAGE_LOCAL - q0).normalized()
			walker_out.global_position = mokki.gpos(Vector3(q0.x + toward.x * 7.0, 0.6, q0.y + toward.y * 7.0))
			walker_out.look_at(mokki.gpos(Vector3(q0.x, 0.6, q0.y)))
			for i in 60:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_hud.png"))
			print("VIINA HUD ", _stats.text.replace("\n", " | "))
			var vc := Camera3D.new()
			add_child(vc)
			vc.look_at_from_position(mokki.gpos(Vector3(q0.x + 1.6, 1.1, q0.y + 1.2)), mokki.gpos(Vector3(q0.x, 0.1, q0.y)))
			vc.current = true
			_hud.visible = false
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_katko.png"))
			_hud.visible = true
			vc.queue_free()
			walker_out.activate_camera()
			Input.action_press("forward")
			for i in 300:
				await get_tree().physics_frame
				if _viina_nearest()[2] < 1.2:
					break
			Input.action_release("forward")
			print("VIINA matka %.2f vihje '%s'" % [_viina_nearest()[2], _hint.text])
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
			print("VIINA löydetyt ", viina_found, " pullot ", viina_pullot, " viesti: ", _msg.text)
		"mokkiview", "mokkisauna", "mokkiyard", "mokkilake":
			_toggle_mount()
			walker_out.global_position = mokki.to_global(Vector3(-2, 0.4, -14))
			for i in 40:
				await get_tree().process_frame
			var cam4 := Camera3D.new()
			add_child(cam4)
			cam4.fov = 60
			if scene == "mokkiview":
				cam4.look_at_from_position(mokki.to_global(Vector3(-16, 9, -22)), mokki.to_global(Vector3(2, 1.5, -1)), Vector3.UP)
			elif scene == "mokkisauna":
				cam4.look_at_from_position(mokki.to_global(Vector3(0, 3.5, 12)), mokki.to_global(Vector3(9, 1.2, 6.5)), Vector3.UP)
				mokki.set_sauna_fire(true)
				mokki.set_tub_fire(true)
			elif scene == "mokkiyard":
				cam4.look_at_from_position(mokki.to_global(Vector3(9, 5, -6)), mokki.to_global(Vector3(2, 1.0, -6)), Vector3.UP)
			else:
				cam4.look_at_from_position(mokki.to_global(Vector3(-4, 4, 20)), mokki.to_global(Vector3(7, 1.2, 24)), Vector3.UP)
			cam4.current = true
		"mokkifish":
			# Soutuvenekalastus: laiturilla E, soutu järvelle (_1), heitto parven kohdalle, tärppi ja väsytys (_2),
			# lopetus F:llä. Tulostaa tilat ja saaliin.
			_toggle_mount()
			var press2 := func() -> void:
				Input.action_press("interact")
				await get_tree().process_frame
				Input.action_release("interact")
				await get_tree().process_frame
				await get_tree().process_frame
			var shot2 := func(name: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", name))
			walker_out.global_position = mokki.to_global(Vector3(Mokki.DOCK_LOCAL.x, Mokki.h(Mokki.DOCK_LOCAL.x, Mokki.DOCK_LOCAL.z - 11.6) + 0.7, Mokki.DOCK_LOCAL.z))
			for i in 10:
				await get_tree().physics_frame
			await shot2.call("_0.png")
			print("FISH hint: ", _hint.text)
			_start_fishing()
			await get_tree().process_frame
			var fg: Node = null
			for c in mokki.get_children():
				if c is FishGame:
					fg = c
			print("FISH peli käynnissä: %s, tila %s" % [fg != null, state])
			Input.action_press("forward")
			await get_tree().create_timer(3.0).timeout
			Input.action_release("forward")
			await get_tree().create_timer(2.5).timeout
			await shot2.call("_1.png")
			print("FISH soudettu: paikka %s nopeus %.2f, parvia %d" % [fg._pos, fg._speed, fg._shoals.size()])
			# Vene parven viereen ja heitto sitä kohti.
			var sh: Vector3 = fg._shoals[0]
			var dir: Vector3 = (sh - fg._pos).normalized()
			fg._pos = sh - dir * 8.0
			fg._yaw = atan2(-dir.x, -dir.z)
			fg._speed = 0.0
			Input.action_press("interact")
			await get_tree().create_timer(0.5).timeout
			Input.action_release("interact")
			for i in 4:
				await get_tree().process_frame
			print("FISH heitto: tila %s, koho %s, kala %s" % [fg._state, fg._bob, fg._fish])
			fg._bite_at = fg._t
			for i in 4:
				await get_tree().process_frame
			print("FISH koho sukelsi: tila %s" % fg._state)
			await press2.call()
			print("FISH tärppi: tila %s" % fg._state)
			# Väsytys: pidä E, kun kireys on alle 0,6, muuten päästä.
			var guard := 0
			while fg._state == "reel" and guard < 60 * 40:
				guard += 1
				if fg._tension < 0.6:
					Input.action_press("interact")
				else:
					Input.action_release("interact")
				if guard == 60:
					await shot2.call("_2.png")
				await get_tree().process_frame
			Input.action_release("interact")
			print("FISH väsytys ohi: tila %s, saalis %s, viesti %s" % [fg._state, fg.catch, fg._msg.text])
			Input.action_press("ui_accept")
			var fk := InputEventKey.new()
			fk.keycode = KEY_F
			fk.pressed = true
			Input.parse_input_event(fk)
			await get_tree().create_timer(2.0).timeout
			fk.pressed = false
			Input.parse_input_event(fk)
			Input.action_release("ui_accept")
			await get_tree().process_frame
			print("FISH lopussa: tila %s, saalis %s, viesti %s" % [state, saalis, _msg.text])
			get_tree().quit()
		"mokkipingis":
			# Pingis Santun kanssa: pelaaja lyö automaattisesti, kun pallo on ulottuvilla. Tulostaa pisteet.
			_toggle_mount()
			walker_out.global_position = mokki.to_global(Vector3(Mokki.PINGIS_LOCAL.x, Mokki.h(Mokki.PINGIS_LOCAL.x, Mokki.PINGIS_LOCAL.z) + 0.4, Mokki.PINGIS_LOCAL.z + 1.6))
			for i in 10:
				await get_tree().physics_frame
			print("PINGIS hint: ", _hint.text)
			_start_pingis()
			var pg: Node3D = get_children().filter(func(c): return c is PingisGame)[0]
			var shot_taken := false
			for i in 60 * 40:
				await get_tree().process_frame
				if not is_instance_valid(pg) or pg._phase == "done":
					break
				if pg._phase == "serve" and pg._server == 0:
					pg._serve(0)
				elif pg._phase == "rally" and pg._last == 1 and pg._pl[0].swing_t < 0.0:
					pg._pl[0].x = move_toward(pg._pl[0].x, clampf(pg._land_x(PingisGame.HIT_Y) - 0.45, -PingisGame.X_MAX, -PingisGame.X_MIN), 0.06)
					if pg._ball.distance_to(pg._paddle(0)) < 0.6 and randf() < 0.93:
						pg._swing(0, "smash" if pg._ball.y > 1.8 else "normal", 0.0)
				if not shot_taken and pg._rally >= 3:
					shot_taken = true
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_rally.png"))
				if i % 300 == 0:
					print("PINGIS t=%d phase=%s rounds=%s rally=%d" % [i / 60, pg._phase, pg._rounds, pg._rally])
			print("PINGIS end state=", state, " msg=", _msg.text)
		"mokkielukat", "mokkielukat2":
			# Metsästyksen eläinmallit rivissä aukealla metsästyslavan edessä.
			_toggle_mount()
			var gl: Vector2 = Mokki.HUNT_GLADE
			var kinds := ["hirvi", "metso", "riekko", "kyyhky", "janis"]
			for i in kinds.size():
				var hgm := HuntGame.new()
				var node: Node3D = hgm._model(kinds[i])
				hgm.free()
				node.scale = Vector3.ONE * HuntGame.SIZE
				var px := gl.x + 2.0
				var pz := gl.y - 6.0 + i * 3.0
				node.position = Vector3(px, Mokki.h(px, pz), pz)
				node.rotation.y = PI / 2.0
				mokki.add_child(node)
			var ec := Camera3D.new()
			add_child(ec)
			ec.look_at_from_position(mokki.to_global(Vector3(gl.x + 9.0, Mokki.h(gl.x + 9.0, gl.y) + 1.6, gl.y)),
				mokki.to_global(Vector3(gl.x + 2.0, Mokki.h(gl.x + 2.0, gl.y) + 0.8, gl.y)))
			if scene == "mokkielukat2":  # hirvi läheltä
				var hz := gl.y - 6.0
				ec.look_at_from_position(mokki.to_global(Vector3(gl.x + 6.5, Mokki.h(gl.x + 6.5, hz + 2.0) + 3.0, hz + 2.5)),
					mokki.to_global(Vector3(gl.x + 2.0, Mokki.h(gl.x + 2.0, hz) + 2.4, hz)))
			ec.current = true
			walker_out.visible = false
		"mokkitikka":
			# Tikanheitto: pisteytyksen tarkistus, 9 heittoa (tähtäys triplakahteenkymppiin) ja kuva taulusta.
			for pt in [Vector2.ZERO, Vector2(0, 0.012), Vector2(0, 0.103), Vector2(0, 0.166), Vector2(0.103, 0), Vector2(0, 0.2)]:
				print("TIKKA piste %s -> %s" % [pt, DartsGame.score(pt)])
			_toggle_mount()
			walker_out.global_position = mokki.to_global(Vector3(Mokki.DART_LOCAL.x, Mokki.h(Mokki.DART_LOCAL.x, Mokki.DART_LOCAL.z) + 0.4, Mokki.DART_LOCAL.z))
			for i in 10:
				await get_tree().physics_frame
			print("TIKKA vihje: ", _hint.text)
			_start_darts()
			var dg: Node3D = mokki.get_children().filter(func(c): return c is DartsGame)[0]
			for i in 30:
				await get_tree().process_frame
			for n in 9:
				dg._aim = Vector2(0, 0.103)
				while dg._phase != "aim":
					await get_tree().process_frame
				dg._aim = Vector2(randf_range(-0.03, 0.03), 0.103 + randf_range(-0.03, 0.03))
				dg._throw()
				while dg._phase == "fly":
					await get_tree().process_frame
				print("TIKKA heitto %d: %s" % [n + 1, dg._sub.text])
				if n == 2:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_taulu.png"))
			while is_instance_valid(dg):
				await get_tree().process_frame
			print("TIKKA loppu: ennätys=%d msg=%s" % [tikka_ennatys, _msg.text])
			# Mökkitikka: pisteytys renkaittain, 15 heittoa keskustaan, kuva taulusta ja pihalta molemmat taulut.
			for pt in [Vector2.ZERO, Vector2(0.02, 0), Vector2(0, 0.05), Vector2(0.1, 0.1), Vector2(0, 0.205), Vector2(0, 0.22)]:
				print("MTIKKA piste %s -> %s" % [pt, DartsGame.score_mokki(pt)])
			if DartsGame.score_mokki(Vector2.ZERO)[0] != 10 or DartsGame.score_mokki(Vector2(0, 0.205))[0] != 1 or DartsGame.score_mokki(Vector2(0, 0.22))[0] != 0:
				print("TESTI VIKA mökkitikan pisteytys")
			walker_out.global_position = mokki.to_global(Vector3(Mokki.MTIKKA_LOCAL.x, Mokki.h(Mokki.MTIKKA_LOCAL.x, Mokki.MTIKKA_LOCAL.z) + 0.4, Mokki.MTIKKA_LOCAL.z))
			for i in 10:
				await get_tree().physics_frame
			print("MTIKKA vihje: ", _hint.text)
			if not "mökkitikkaa" in _hint.text:
				print("TESTI VIKA mökkitikan vihje puuttuu")
			_start_darts("mokki")
			var mg: Node3D = mokki.get_children().filter(func(c): return c is DartsGame)[0]
			for i in 30:
				await get_tree().process_frame
			for n in 15:
				while mg._phase != "aim":
					await get_tree().process_frame
				mg._aim = Vector2(randf_range(-0.04, 0.04), randf_range(-0.04, 0.04))
				mg._throw()
				while mg._phase == "fly":
					await get_tree().process_frame
				if n == 4:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_mokkitaulu.png"))
			while is_instance_valid(mg):
				await get_tree().process_frame
			print("MTIKKA loppu: ennätys=%d msg=%s" % [mtikka_ennatys, _msg.text])
			_after_darts(200, 10, "darts")
			_after_darts(140, 10, "mokki")
			var tk: Array = journal_data().side.filter(func(q): return q.id == "tikkamestari")
			print("MTIKKA päiväkirja: %s" % [tk.map(func(q): return "%s (%s) tehty %s" % [q.title, q.progress, q.done])])
			if tk.is_empty() or not tk[0].done:
				print("TESTI VIKA Tikkamestari puuttuu päiväkirjasta tai ei valmistu voitoista")
			if mtikka_ennatys <= 0:
				print("TESTI VIKA mökkitikan tulos ei tallentunut")
			var pc := Camera3D.new()
			mokki.add_child(pc)
			var mid := (Mokki.DART_TREE + Mokki.MTIKKA_TREE) / 2.0
			pc.look_at_from_position(mokki.to_global(mid + Vector3(0, Mokki.h(mid.x, mid.z) + 1.7, -5.5)), mokki.to_global(mid + Vector3(0, Mokki.h(mid.x, mid.z) + 1.4, 0)))
			pc.current = true
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_taulut.png"))
		"mokkijahti":
			# Metsästys: nousee lavalle, odottaa eläimen, tähtää ja ampuu. Tulostaa saaliin.
			_toggle_mount()
			walker_out.global_position = mokki.to_global(Vector3(Mokki.HUNT_LOCAL.x + 1.5, Mokki.h(Mokki.HUNT_LOCAL.x + 1.5, Mokki.HUNT_LOCAL.z) + 0.4, Mokki.HUNT_LOCAL.z))
			for i in 10:
				await get_tree().physics_frame
			print("JAHTI hint: ", _hint.text)
			_start_hunt()
			var hg: Node3D = mokki.get_children().filter(func(c): return c is HuntGame)[0]
			hg._spawn_t = 0.0
			for i in 60 * 3:
				await get_tree().process_frame
			var shots := 0
			for i in 60 * 20:
				await get_tree().process_frame
				var alive: Array = hg._animals.filter(func(a): return a.state in ["walk", "pause"] and a.kind != "hirvi")
				if alive.is_empty() or hg._reload_t > 0.0:
					continue
				var a: Dictionary = alive[0]
				var c: Vector3 = a.pos + Vector3(0, HuntGame.SPECIES[a.kind].cy * HuntGame.SIZE, 0) - hg._eye
				hg._yaw = atan2(c.x, c.z)
				hg._pitch = atan2(c.y, Vector2(c.x, c.z).length())
				await get_tree().process_frame
				if shots == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_aim.png"))
				hg._shoot()
				shots += 1
				print("JAHTI shot %d at %s d=%.1f bag=%s" % [shots, a.kind, c.length(), hg.bag])
				if shots >= 3:
					break
			hg._finish("testi")
			while is_instance_valid(hg):
				await get_tree().process_frame
			await get_tree().process_frame
			print("JAHTI end state=", state, " saalis=", saalis, " msg=", _msg.text)
		"mokkisavustus":
			# Savustus: saalis savustimeen, halkoja, valmis, eväiksi ja syönti.
			_toggle_mount()
			saalis = [{"type": "kala", "nom": "hauki"}, {"type": "riista", "nom": "jänis"}]
			var kp := Mokki.KITCHEN_LOCAL
			walker_out.global_position = mokki.to_global(Vector3(kp.x, Mokki.h(kp.x, kp.z) + 0.4, kp.z))
			var press3 := func() -> void:
				Input.action_press("interact")
				await get_tree().process_frame
				Input.action_release("interact")
				await get_tree().process_frame
			for i in 10:
				await get_tree().physics_frame
			print("SAVU hint: ", _hint.text)
			await press3.call()
			print("SAVU loaded=", smoker_load, " msg=", _msg.text)
			for k in 3:
				await press3.call()
			var t_end := Time.get_ticks_msec() + 900000  # yläraja: hitaalla koneella savustus kestää pitkään
			var n := 0
			while Time.get_ticks_msec() < t_end:
				n += 1
				await get_tree().process_frame
				if smoker_temp < 95.0 and smoker_fuel < 0.35 and n % 20 == 0:
					await press3.call()
				if n % 600 == 0:
					print("SAVU t=%d temp=%.0f fuel=%.2f progress=%.2f burnt=%.2f hint=%s" % [n / 60, smoker_temp, smoker_fuel, smoker_progress, smoker_burnt, _hint.text])
				if smoker_progress >= 1.0:
					break
			var cam5 := Camera3D.new()
			add_child(cam5)
			cam5.look_at_from_position(mokki.to_global(kp + Vector3(3.0, 2.2, -2.5)), mokki.to_global(kp + Vector3(0, 1.0, 1.0)), Vector3.UP)
			cam5.current = true
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_smoke.png"))
			player.activate_camera()
			await get_tree().process_frame
			print("SAVU done progress=%.2f hint=%s state=%s" % [smoker_progress, _hint.text, state])
			await press3.call()
			print("SAVU out food=", food, " msg=", _msg.text)
			var n0: float = tilat.value("nalka")
			_on_eat("savuriista")
			print("SAVU ate nalka %+.2f food=%s" % [tilat.value("nalka") - n0, food])
		"nappaimet":
			# Näppäinasetukset: E -> R toiminnolle, sitten R pyörälle (poistuu toiminnolta), ohjeteksti ja kuva.
			menu.open_main()
			menu._settings("sub_main")
			for i in 5:
				await get_tree().process_frame
			var tabs: TabContainer = menu.find_children("*", "TabContainer", true, false)[0]
			tabs.current_tab = tabs.get_tab_count() - 1
			var key := func(code: int) -> void:
				var ev := InputEventKey.new()
				ev.physical_keycode = code as Key
				ev.pressed = true
				Input.parse_input_event(ev)
				await get_tree().process_frame
				ev = ev.duplicate()
				ev.pressed = false
				Input.parse_input_event(ev)
				await get_tree().process_frame
			var row_of := func(a: String) -> int:
				for r in Settings.KEY_ROWS.size():
					if a in Settings.KEY_ROWS[r][0]:
						return r
				return -1
			var btn := func(row: int, slot: int) -> Button:
				for kb in menu._key_buttons:
					if kb[0] == row and kb[1] == slot:
						return kb[2]
				return null
			(btn.call(row_of.call("interact"), 0) as Button).pressed.emit()
			await key.call(KEY_R)
			print("NAPP toiminto=%s E-painallus->interact=%s R->interact=%s" % [Settings.keys_of(row_of.call("interact")),
				InputMap.action_has_event("interact", (func() -> InputEventKey:
					var e := InputEventKey.new(); e.physical_keycode = KEY_E; return e).call()),
				InputMap.action_has_event("interact", (func() -> InputEventKey:
					var e := InputEventKey.new(); e.physical_keycode = KEY_R; return e).call())])
			(btn.call(row_of.call("mount"), 0) as Button).pressed.emit()
			await key.call(KEY_R)
			print("NAPP pyörä=%s toiminto=%s viesti=%s" % [Settings.keys_of(row_of.call("mount")), Settings.keys_of(row_of.call("interact")), menu._key_note.text])
			(btn.call(row_of.call("interact"), 0) as Button).pressed.emit()
			await key.call(KEY_G)
			(btn.call(row_of.call("forward"), 1) as Button).pressed.emit()
			await key.call(KEY_ESCAPE)
			print("NAPP esc: eteen=%s viesti=%s valikko auki=%s" % [Settings.keys_of(0), menu._key_note.text, menu.visible])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_nappaimet.png"))
			menu.close()
			await get_tree().process_frame
			print("NAPP vihje: ", Settings.key_hint("[E] Avaa ovi   [F] Pyörälle   [Q] kello   [A] ei vaihdu"))
			for i in 20:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			print("NAPP pelin vihje: ", _hint.text)
			Settings.reset_keys()
			print("NAPP palautus: toiminto=%s pyörä=%s" % [Settings.keys_of(row_of.call("interact")), Settings.keys_of(row_of.call("mount"))])
		"settingsmenu":
			menu.open_main()
			menu._settings("sub_main")
			for i in 10:
				await get_tree().process_frame
			var wk: Button = null
			for b in menu.find_children("*", "Button", true, false):
				if (b as Button).text.begins_with("Heikko kone"):
					wk = b
			print("ASETUKSET ennen: laatu=%d skaala=%.1f etäisyys=%d" % [Settings.get_v("quality"), Settings.get_v("render_scale"), Settings.get_v("view_distance")])
			if wk != null:
				wk.pressed.emit()
			for i in 10:
				await get_tree().process_frame
			print("ASETUKSET jälkeen: laatu=%d skaala=%.1f etäisyys=%d usva_loppu=%.0f kaukoraja=%.0f" % [Settings.get_v("quality"),
				Settings.get_v("render_scale"), Settings.get_v("view_distance"), _env.fog_depth_end, Settings.view_far()])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_asetukset.png"))
		"chocotest":
			# Suklaa karkkitelineestä, maksu, ulos ja WASTED: lepyttääkö Päivin? Tallennus palautetaan lopuksi.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var ok := 0
			for i in 1000:
				has_chocolate = true
				ok += int(_offer_chocolate() == "ok")
			print("CHOCO ok-osuus %.2f" % (ok / 1000.0))
			_enter_shop()
			for i in 10:
				await get_tree().physics_frame
			interior.walker.position = interior.CANDY_SPOT
			for i in 5:
				await get_tree().physics_frame
			print("CHOCO hint=", interior.hint)
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			print("CHOCO cart=", interior.cart, " total=", interior._total())
			interior.has_paid = true
			_on_shop_exited(false)
			print("CHOCO has_chocolate=", has_chocolate, " money=", money)
			_lose("Testi", "wife")
			print("CHOCO mercy=", _choco_mercy, " has_chocolate=", has_chocolate)
			for i in 60:
				await get_tree().create_timer(0.5, true, false, true).timeout
				if state != "cutscene":
					break
			print("CHOCO after state=", state, " money=", money, " msg=", _msg.text.replace("\n", " | "))
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"valiajat":
			# Välianimaatioiden repliikkikohdat: kunkin kesto tulostetaan (VALIAJAT <nimi> <s>), ja repliikkien äänien
			# pituus + 0,6 s on mahduttava siihen (cutscene.gd _say_wait). Vain Päivin repliikkejä sisältävät välianimaatiot.
			var cs_flag := [false]
			var done_cb := func() -> void: cs_flag[0] = true
			var runs := {
				"telkkari": func() -> void: cutscene.paivi_tv(ImageTexture.create_from_image(Image.create(64, 64, false, Image.FORMAT_RGB8)), done_cb),
			}
			for nm: String in runs:
				cs_flag[0] = false
				var tv0 := Time.get_ticks_msec()
				runs[nm].call()
				while not cs_flag[0] and Time.get_ticks_msec() - tv0 < 120000:
					await get_tree().process_frame
				print("VALIAJAT %s %.1f s" % [nm, (Time.get_ticks_msec() - tv0) / 1000.0])
		"paivin_puhelu":
			# Päivi soittaa aamulla Vaalaan (cutscene.wasted_phone): käden ja puhelimen asento edestä, oikealta ja ylhäältä
			# kesken puhelun; kuvat _edesta, _oikealta, _ylhaalta ja _lahikuva.
			var saved_pu := FileAccess.get_file_as_bytes(SAVE_PATH)  # testi ei saa muuttaa pelaajan tallennusta
			var wake_pu := player.global_position
			var face_pu := Vector3(0, 0, -1)
			cutscene.wasted_phone(wake_pu, "Testi", "train", wake_pu, face_pu, "Gasthaus", func() -> void: pass)
			var pu_t0 := Time.get_ticks_msec()
			while not cutscene._sub.text.begins_with("Päivi puhelimessa") and Time.get_ticks_msec() - pu_t0 < 40000:
				await get_tree().process_frame
			await get_tree().create_timer(0.8, true, false, true).timeout
			var hh := wake_pu + Vector3(0, 1.55, 0)
			var views_pu := [["_edesta", hh + Vector3(0, 0, -1.5), hh], ["_oikealta", hh + Vector3(1.5, 0, 0), hh],
				["_ylhaalta", hh + Vector3(0.0, 1.5, -0.05), hh], ["_lahikuva", hh + Vector3(0.9, 0.1, -0.7), hh + Vector3(0.1, -0.05, 0)]]
			for vw in views_pu:
				cutscene._cam.global_position = vw[1]
				cutscene._cam.look_at(vw[2], Vector3.UP if vw[0] != "_ylhaalta" else Vector3(0, 0, -1))
				for i in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", vw[0] + ".png"))
			if not saved_pu.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved_pu)
		"kosketus":
			# Kosketusohjaimet (--touch): tatti eteen ajaa pyörällä, Pyörä-nappi nousee selästä, veto kääntää kameraa.
			var touch := func(i: int, p: Vector2, down: bool) -> void:
				var ev := InputEventScreenTouch.new()
				ev.index = i
				ev.position = p
				ev.pressed = down
				Input.parse_input_event(ev)
			var drag := func(i: int, p: Vector2, rel: Vector2) -> void:
				var ev := InputEventScreenDrag.new()
				ev.index = i
				ev.position = p
				ev.relative = rel
				Input.parse_input_event(ev)
			for i in 30:
				await get_tree().physics_frame
			var vs := get_viewport().get_visible_rect().size
			var p0 := player.global_position
			touch.call(0, Vector2(200, vs.y - 200), true)
			drag.call(0, Vector2(200, vs.y - 290), Vector2(0, -90))
			for i in 120:
				await get_tree().physics_frame
			print("KOSKETUS tatti: matka %.1f m, forward=%s shift=%s" % [player.global_position.distance_to(p0),
				Input.is_action_pressed("forward"), Input.is_key_pressed(KEY_SHIFT)])
			touch.call(0, Vector2(200, vs.y - 290), false)
			for i in 60:
				await get_tree().physics_frame
			var yaw0 := CamCtl.yaw
			touch.call(1, Vector2(vs.x * 0.6, vs.y * 0.3), true)
			await get_tree().process_frame
			drag.call(1, Vector2(vs.x * 0.6 + 80, vs.y * 0.3), Vector2(80, 0))
			await get_tree().process_frame
			await get_tree().process_frame
			touch.call(1, Vector2(vs.x * 0.6 + 80, vs.y * 0.3), false)
			print("KOSKETUS veto: yaw %.3f -> %.3f" % [yaw0, CamCtl.yaw])
			var on_bike := player == bike
			for i in 90:
				await get_tree().physics_frame
			print("KOSKETUS ennen nappia: vauhti %.2f vihje '%s'" % [bike.velocity.length(), _hint.text])
			touch.call(2, Vector2(vs.x - 330, vs.y - 250), true)
			for i in 6:
				await get_tree().process_frame
			touch.call(2, Vector2(vs.x - 330, vs.y - 250), false)
			for i in 10:
				await get_tree().physics_frame
			print("KOSKETUS Pyörä-nappi: pyörällä %s -> %s" % [on_bike, player == bike])
		"fightfx":
			beers = 6
			_on_kicked(Vector3.RIGHT)
			for i in 130:
				await get_tree().process_frame
			fight._j.position.x = fight._p.position.x + 1.2
			fight._p._start_attack("spin")
			for i in 14:
				await get_tree().process_frame
			fight._j.take_hit(12.0, 1.0, 3.2)
			fight.on_hit(fight._p, fight._j, false, "kick")
			fight.on_hit(fight._p, fight._j, false, "punch")
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path)
			get_tree().quit()
			return
		"walk":
			_toggle_mount()
			walker_out.rotation.y += 0.6
			walker_out.stamina = 30.0
			walker_out.exhausted = true
		"walkmap":
			_toggle_mount()
			walker_out.global_position += Vector3(40, 0, -60)
			for n in find_children("*", "Control", true, false):
				if n.has_method("toggle"):
					n.toggle()
		"sinikkatehtava":
			# Sinikan mustikkatehtävä: pyyntö, odotus ilman marjoja, luovutus 2 l:lla ja piirakka reppuun.
			_toggle_mount()
			var press := func() -> void:
				Input.action_press("interact")
				await get_tree().process_frame
				Input.action_release("interact")
				for i in 5:
					await get_tree().process_frame
			clock_min = 11 * 60  # aamulla (8–10) Sinikka on uimassa ja iltapäivällä (12–17) rannalla, ei pihalla
			for i in 5:
				await get_tree().process_frame
			sinikka.set_physics_process(false)
			var sp2: Vector3 = sinikka.yard[0]
			sinikka.global_position = sp2
			walker_out.global_position = sp2 + Vector3(1.5, 0.4, 0)
			for i in 20:
				await get_tree().physics_frame
			print("SINIKKA vihje: ", _hint.text)
			await press.call()
			print("SINIKKA valinnat: %s" % str(_talk_box._options.map(func(o): return o.id)))
			_talk_choose("apu")
			print("SINIKKA pyyntö: tehtävä=%d info=%s" % [sinikka_task, _talk_box._info])
			_talk_choose("juttu")
			print("SINIKKA odotus: info=%s valinnat=%s" % [_talk_box._info, str(_talk_box._options.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]")))])
			_talk_box.close()
			bucket["mustikka"] = 3
			for i in 3:
				await get_tree().process_frame
			print("SINIKKA vihje marjoilla: ", _hint.text)
			await press.call()
			_talk_choose("mustikat")
			print("SINIKKA luovutus: tehtävä=%d ämpäri=%s piirakka=%d info=%s" % [sinikka_task, bucket, food.get("mustikkapiirakka", 0), _talk_box._info])
			print("SINIKKA sama päivä uudestaan: valinnat=%s" % str(_talk_box._options.map(func(o): return o.id)))
			_talk_box.close()
			for i in 3:
				await get_tree().process_frame
			var n0: float = tilat.value("nalka")
			_open_eat_menu()
			print("SINIKKA syömävalikko: ", _item_menu._items)
			_item_menu.visible = false
			_item_menu.chosen.emit("mustikkapiirakka")
			print("SINIKKA söi piirakan: nälkä %+.2f, piirakoita %d, msg=%s" % [tilat.value("nalka") - n0, food.get("mustikkapiirakka", 0), _msg.text])
		"kupla":
			# Puhekupla läheltä ja kaukaa: Pekka sanoo pitkän repliikin, kamera 1,6 m / 4 m / 9 m päästä.
			pekka.set_physics_process(false)
			var pp: Vector3 = pekka.yard[0]
			pekka.global_position = pp
			var fwd := Vector3(0, 0, 1)
			pekka.rotation.y = B.yaw_to(fwd)
			pekka.say(PEKKA_LINES[3] + " " + PEKKA_LINES[1])
			var kc := Camera3D.new()
			add_child(kc)
			kc.current = true
			for dist in [1.6, 4.0, 9.0]:
				kc.look_at_from_position(pp + fwd * dist + Vector3(0, 1.5, 0), pp + Vector3(0, 1.8, 0), Vector3.UP)
				await get_tree().create_timer(0.4).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % int(dist * 10)))
				pekka.say(PEKKA_LINES[3] + " " + PEKKA_LINES[1])
		"fpsmitta":
			# Kuvataajuus eri asetuksilla (kodin edessä, katse Järvikujaa pitkin). Tallennetut asetukset palautetaan.
			var keep := {}
			for k in ["quality", "render_scale", "view_distance"]:
				keep[k] = Settings.get_v(k)
			_note.hide()
			await get_tree().create_timer(2.0).timeout
			var cfgs := [["täysi laatu, 100 %, täysi etäisyys", 3, 1.0, 3], ["erittäin matala, 50 %, täysi etäisyys", 0, 0.5, 3],
				["erittäin matala, 50 %, keski 350 m", 0, 0.5, 1], ["erittäin matala, 50 %, lyhyt 200 m", 0, 0.5, 0],
				["erittäin matala, 100 %, lyhyt 200 m", 0, 1.0, 0], ["täysi laatu, 100 %, lyhyt 200 m", 3, 1.0, 0]]
			for c in cfgs:
				Settings.set_v("quality", c[1])
				Settings.set_v("render_scale", c[2])
				Settings.set_v("view_distance", c[3])
				await get_tree().create_timer(1.5).timeout
				var f0 := Engine.get_process_frames()
				var t0 := Time.get_ticks_msec()
				await get_tree().create_timer(4.0).timeout
				var fps := float(Engine.get_process_frames() - f0) / ((Time.get_ticks_msec() - t0) / 1000.0)
				var vp: RID = get_viewport().get_viewport_rid()
				print("FPS %5.1f  %s | kutsuja %d, kolmioita %d, kohteita %d | prosessi %.1f ms, fysiikka %.1f ms" % [fps, c[0],
					RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
					RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
					RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME),
					Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
			for k in keep:
				Settings.set_v(k, keep[k])
		"minipelikuvat":
			# Kuvat WC- ja tiskausminipeleistä: ykkönen (lätäköitä), kakkonen (paperivaihe), huussi ja tiskaus.
			_hud.visible = false
			var shot := func(name: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % name))
			for cfg in [["ykkonen", true], ["kakkonen", true], ["kakkonen", false]]:
				var g := WcGame.new()
				g.mode = cfg[0]
				g.flush = cfg[1]
				add_child(g)
				for i in 30:
					await get_tree().process_frame
				if g.mode == "ykkonen":
					g._aim = Vector2(40, -20)
					for k in 6:
						g._puddles.append(Vector2(200 + k * 12, 60 + (k % 3) * 10))
					g._inside = 3.0
					g._total = 4.0
				else:
					g._pushes = 3
					g._phase = "paper"
					g._sheets = 5
				for i in 5:
					await get_tree().process_frame
				await shot.call("%s_%s" % [cfg[0], "vesi" if cfg[1] else "huussi"])
				g._done = true
				g.queue_free()
			var tg := TiskiGame.new()
			tg.dishes_left = 1  # mummon kukkalautanen esille
			add_child(tg)
			tg.washed = 3
			tg._rack_list = TiskiGame.DISHES.slice(0, 3)
			tg._rebuild_rack()
			for i in 10:
				await get_tree().process_frame
			tg._dirt = 0.45
			tg._wobble = 0.6
			tg._last_dir = 1
			for i in 5:
				await get_tree().process_frame
			await shot.call("tiski")
			tg._look_up = 1.0  # kuivauskaappi
			for i in 5:
				await get_tree().process_frame
			await shot.call("tiski_kaappi")
			tg._finish()
		"pitkalappu":
			# Pitkä lappu: kaikki päivän muistutukset kerralla; lapun pitää mahtua kokonaan ruudulle.
			var many := ["Laitoin 12,00 € kauppaa varten.", "Eilen ei tullu kaupasta mitään, vaikka oli lista!",
				PAIVI_MORNING_SINIKKA[0], "Löysin sun kaljat eteisen kaapista ja kaadoin 6 viemäriin!",
				LAWN_NAG_PAIVI[2], LAWN_NAG_ANNALIISA[0], "Pyörä ei oo pihassa. Mihin sää sen taas jätit?",
				HANGOVER_NOTE.paivi, STAT_TIPS.paivi.vireys[0],
				STAT_TIPS.paivi.stressi[1], STAT_TIPS.paivi.keskittyminen[0]]
			_day_note(MORNING_HEAD.mokilta[0], "
".join(many))
			await get_tree().create_timer(1.2).timeout
			var rect: Rect2 = _note._paper.get_global_rect()
			print("PITKALAPPU ruutu=%s lappu=%s asteikko=%s" % [get_viewport().get_visible_rect().size, rect, _note._holder.scale])
		"mkey":
			for i in 30:
				await get_tree().process_frame
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_M
			ev.keycode = KEY_M
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 3:
				await get_tree().process_frame
			ev = ev.duplicate()
			ev.pressed = false
			Input.parse_input_event(ev)
			print("PAPER visible=", _paper.visible, " paused=", get_tree().paused)
			var sc0: Vector2 = _paper._vcenter
			Input.action_press("back")
			for i in 30:
				await get_tree().process_frame
			Input.action_release("back")
			print("PAPER siirto ", sc0, " -> ", _paper._vcenter)
			ev = ev.duplicate()
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 3:
				await get_tree().process_frame
			ev = ev.duplicate()
			ev.pressed = false
			Input.parse_input_event(ev)
			for i in 3:
				await get_tree().process_frame
			print("PAPER after 2nd M visible=", _paper.visible, " paused=", get_tree().paused)
		"fpsview":
			CamCtl.fps = true
			CamCtl.pitch = -0.1
		"orbit":
			CamCtl.yaw = 2.3
			CamCtl.pitch = -0.3
			CamCtl._idle = 0.0
		"fpswalk":
			_toggle_mount()
			CamCtl.fps = true
			CamCtl.pitch = -0.25
			CamCtl.yaw = 0.8
		"wasted":
			for i in 20:
				await get_tree().process_frame
			_lose("Päivi nappasi kiinni!", "wife")
			for i in 60:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_1.png"))
			for i in 210:
				await get_tree().process_frame
		"carbump":
			# Hiljaa tuleva auto tönäisee (ei hit-signaalia), lujaa tuleva tappaa (hit-signaali).
			_toggle_mount()
			for i in 10:
				await get_tree().physics_frame
			for c in [[5.0, 3.5], [16.0, 4.0]]:
				var hits := [0]
				var stunned := false
				var car := TrafficCar.new()
				car.cruise = c[0]
				car.lane = 0.0
				car.target_fn = func() -> Node3D: return walker_out
				car.hit.connect(func() -> void: hits[0] += 1)
				add_child(car)
				var wp := walker_out.global_position
				var pts := []
				for k in 41:
					var x := wp.x - 40.0 + k * 2.0
					pts.append(Vector3(x, Terrain.h(x, wp.z), wp.z))
				car.setup_line(pts, (40.0 - c[1]) / 2.0, 1)
				for i in 90:
					await get_tree().physics_frame
					stunned = stunned or walker_out.is_stunned()
				print("CARBUMP cruise=", c[0], " hits=", hits[0], " stunned=", stunned)
				car.queue_free()
				for i in 120:
					await get_tree().physics_frame
				walker_out.global_position = wp
		"tallennuspaikat":
			# Viisi omaa tallennuspaikkaa (menu.gd _slots): tallennus paikkaan 2, kuvaus, valikot ja lataus (kopio
			# automaattitallennukseksi; uudelleenlatausta ei tehdä testissä). Testin HOME on eristetty (aja.sh).
			for i in range(1, menu.SLOTS_N + 1):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.slot_path(i)))
			day = 7
			money = 12.5
			menu.open_pause()
			menu._save_slot(2)
			var info: String = menu._slot_info(2)
			print("PAIKAT paikka 2: %s, paikka 3: %s" % [info, menu._slot_info(3)])
			if not info.begins_with("2: Päivä 7"):
				print("TESTI VIKA paikan 2 kuvaus väärin: %s" % info)
			menu._slots("save", "sub_pause")
			await get_tree().process_frame
			var n_save: int = menu._box.get_children().filter(func(c: Node) -> bool: return c is Button).size()
			menu._slots("load", "sub_pause")
			await get_tree().process_frame
			var n_load: int = menu._box.get_children().filter(func(c: Node) -> bool: return c is Button).size()
			print("PAIKAT painikkeita tallennus %d (odotus 7), lataus %d (odotus 2)" % [n_save, n_load])
			if n_save != 7 or n_load != 2:
				print("TESTI VIKA tallennus/latausvalikon painikkeet")
			await RenderingServer.frame_post_draw
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--shot="):
					menu._slots("save", "sub_pause")
					for i in 4:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(arg.substr(7).replace(".png", "_tallenna.png"))
			money = 99.0
			_save_game()
			var cfg := ConfigFile.new()
			cfg.load(menu.slot_path(2))
			print("PAIKAT paikan rahat %s (odotus 12.5)" % cfg.get_value("peli", "rahat"))
			if absf(float(cfg.get_value("peli", "rahat", 0.0)) - 12.5) > 0.01:
				print("TESTI VIKA paikan sisältö muuttui automaattitallennuksessa")
			menu.close()
		"aloitusruutu":
			# Aloitusruutu kuten käynnistyksessä (päävalikko ja kiertävä kamera kodin yllä): taustalla ei saa näkyä
			# pelin HUD-laatikoita (esim. autovarkauden tähtilaatikko rikos/tahdet_hud.gd ilman tähtiä).
			menu.open_main()
			for i in 120:
				await get_tree().process_frame
			for n in find_children("*", "CanvasLayer", true, false):
				var cl := n as CanvasLayer
				if cl != menu and cl.visible and cl.layer < menu.layer and n.get_script() != null \
						and String(n.get_script().resource_path).ends_with("tahdet_hud.gd"):
					print("TESTI VIKA aloitusruudussa näkyy tähtilaatikko %s" % n.get_path())
			print("ALOITUS valikko auki %s" % menu.visible)
		"startcheck":
			# Oikea käynnistys (kuvan nimi *menu.png ohittaa testitilan): tallennettu pyörä, valikosta jatkoon, kävely.
			menu.close()
			await get_tree().process_frame
			var p0 := player.global_position
			var c0 := get_viewport().get_camera_3d().global_position
			Input.action_press("forward")
			for i in 60:
				await get_tree().physics_frame
			Input.action_release("forward")
			print("STARTCHECK on_foot=", player == walker_out, " mode=", walker_out.process_mode,
				" moved=%.1f cam_moved=%.1f" % [player.global_position.distance_to(p0),
				get_viewport().get_camera_3d().global_position.distance_to(c0)])
		"found":
			_hud.visible = false
			cutscene.jemma_found(_koti_spawn(), 8, 12, func() -> void: pass)
			for i in 330:
				await get_tree().process_frame
		"shopsigns":
			# Kaupan kyltit (KASSA, OLUET, GRILLI, ULOS) yleiskuvana ilman leijuvia opasteita.
			_enter_shop()
			var sc := Camera3D.new()
			add_child(sc)
			sc.global_position = INTERIOR_POS + Vector3(2.0, 9.0, 14.0)
			sc.look_at(INTERIOR_POS + Vector3(0, 1.0, 0), Vector3.UP)
			sc.current = true
		"mokkipesuovi":
			# Pesuhuoneen ovi: kuistilta sisään pesuhuoneeseen, pesuhuoneen ovesta ulos saman oven eteen, kuva ovesta.
			var press2 := func() -> void:
				Input.action_press("interact")
				await get_tree().process_frame
				Input.action_release("interact")
				await get_tree().process_frame
			_toggle_mount()
			walker_out.global_position = mokki.porch2_pos(0.4)
			for i in 10:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("PESUOVI kuistilla hint=", _hint.text)
			await press2.call()
			print("PESUOVI sisällä state=%s walker=%s" % [state, mokki_int.walker.position])
			for i in 5:
				await get_tree().process_frame
			print("PESUOVI sisävihje=", mokki_int.hint)
			await press2.call()
			for i in 5:
				await get_tree().physics_frame
			var lp := mokki.to_local(walker_out.global_position)
			print("PESUOVI ulkona state=%s paikka=%s (ovi %s)" % [state, lp, Mokki.DOOR2_LOCAL])
			var oc := Camera3D.new()
			add_child(oc)
			oc.look_at_from_position(mokki.porch2_pos(4.5) + Vector3(1.5, 0.6, 0), mokki.porch2_pos(-0.6) + Vector3(0, 0.3, 0), Vector3.UP)
			oc.current = true
		"mokkisisalla":
			# Mökin sisätila: ovelta sisään, toiminnot, kuva, ulos ja nukkumaan (päivä vaihtuu). Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var press := func(action: String) -> void:
				await get_tree().process_frame  # painallus ennen solmujen _processia (just_pressed samassa ruudussa)
				Input.action_press(action)
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(0.4)
			for i in 10:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("SISA ovella hint=", _hint.text)
			await press.call("interact")
			print("SISA state=", state, " hint=", _hint.text)
			for id in ["kahvi", "jaakaappi", "takka", "tv", "suihku", "wc", "sauna"]:
				mokki_int.walker.position = mokki_int.SPOTS[id][0]
				await get_tree().process_frame
				await get_tree().process_frame
				var h: String = mokki_int.hint
				await press.call("interact")
				print("SISA %s: hint=%s -> msg=%s" % [id, h, _msg.text])
			print("SISA tilat: ", tilat.summary(), " food=", food)
			mokki_int.walker.position = Vector3(-1.0, 0, 1.0)
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tupa.png"))
			await get_tree().process_frame
			mokki_int.walker.position = Vector3(3.0, 0, -3.8)
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_pesu.png"))
			mokki_int.walker.position = mokki_int.SPOTS.ovi2[0]
			await get_tree().process_frame
			await get_tree().process_frame
			print("SISA ovi2 hint=", mokki_int.hint)
			mokki_int.walker.position = mokki_int.SPOTS.ovi[0]
			await get_tree().process_frame
			await press.call("interact")
			for i in 5:
				await get_tree().physics_frame
			print("SISA ulos state=%s porch_y=%.2f" % [state, mokki.to_local(walker_out.global_position).y])
			walker_out.global_position = mokki.porch_pos(0.4)
			for i in 5:
				await get_tree().physics_frame
			await get_tree().process_frame
			await press.call("interact")
			mokki_int.walker.position = mokki_int.SPOTS.sanky[0]
			await get_tree().process_frame
			await get_tree().process_frame
			var d0 := day
			await press.call("interact")
			for i in 10:
				await get_tree().process_frame
			print("SISA nukuttu day %d -> %d state=%s near_mokki=%.1f msg=%s" % [d0, day, state,
				walker_out.global_position.distance_to(mokki.global_position), _msg.text.replace("\n", " | ")])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"mokkidrooni":
			# Drooni mökillä: alustan vihje, nousu, kuva mökistä ja järvestä, laskeutuminen (H) ja järveen putoaminen.
			# Kuvat _pad, _fpv, _chase. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(suffix: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", suffix))
			drone_photos.clear()
			drone_battery = 1.0
			_toggle_mount()
			var pad := _drone_pad(true)
			walker_out.global_position = pad + Vector3(1.2, 0.3, 0.6)
			for i in 20:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("MDROONI at_mokki=%s pad=%s parked=%s hint=%s" % [_at_mokki(), pad, _drone_parked.position, _hint.text])
			print("MDROONI kohteet: ", _mokki_drone_names().values())
			await snap.call("_pad.png")
			await get_tree().process_frame  # kuvakaappauksen jälkeen: painallus seuraavan ruudun alkuun
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			var dg: Node3D = _drone
			print("MDROONI state=%s drone=%s total=%d" % [state, dg != null, dg.photo_total])
			Input.action_press("jump")
			for i in 200:
				await get_tree().physics_frame
			Input.action_release("jump")
			print("MDROONI nousu: kork %.1f m" % (dg.body.global_position.y - dg._home_ground))
			var mc: Vector3 = mokki.gpos(Vector3(0, 1, -1))
			var to: Vector3 = mc - dg.body.global_position
			dg._yaw = atan2(-to.x, -to.z)
			dg._gimbal = -atan2(-to.y, Vector2(to.x, to.z).length())
			for i in 5:
				await get_tree().physics_frame
			await dg.take_photo()
			print("MDROONI kuva: ", drone_photos, " ", dg._warn.text)
			# Järven yläpuolelle ja kuva alas.
			for id in _mokki_lakes:
				var lk: Vector3 = mokki.to_global(_mokki_lakes[id])
				dg.body.global_position = lk + Vector3(0, 50, 25)
				dg._yaw = 0.0
				dg._gimbal = -atan2(50.0, 25.0)
				for i in 10:
					await get_tree().physics_frame
				await dg.take_photo()
				print("MDROONI järvi %s: %s" % [id, dg._warn.text])
				break
			await snap.call("_fpv.png")
			CamCtl.fps = false
			dg.body.global_position = pad + Vector3(30, 25, 20)
			for i in 40:
				await get_tree().physics_frame
			await snap.call("_chase.png")
			Input.action_press("forward")  # alueen raja: kaukana mökistä käännytään takaisin
			dg.body.global_position = MOKKI_POS + Vector3(MOKKI_DRONE_R + 5.0, 0, 0)
			dg.body.global_position.y = dg.ground.call(dg.body.global_position.x, dg.body.global_position.z) + 60.0
			for i in 5:
				await get_tree().physics_frame
			Input.action_release("forward")
			print("MDROONI raja: vel=%s msg=%s" % [dg._vel, dg._warn.text])
			dg.body.global_position = pad + Vector3(10, 20, 10)
			var ev := InputEventKey.new()
			ev.physical_keycode = KEY_H
			ev.pressed = true
			Input.parse_input_event(ev)
			for i in 60 * 20:
				await get_tree().physics_frame
				if _drone == null:
					break
			print("MDROONI loppu: state=%s drone=%s msg=%s" % [state, _drone != null, _msg.text])
			# Järveen pudotus: uusi lento ja lasku veden päälle.
			await get_tree().process_frame
			_start_drone()
			await get_tree().process_frame
			dg = _drone
			var lake: Vector3 = mokki.gpos(Mokki.DOCK_LOCAL + Vector3(0, 0, 15))
			dg._landed = false
			dg.body.global_position = lake + Vector3(0, 1.05, 0)  # h() on järven pohja, pinta metrin ylempänä
			print("MDROONI vesi=%s" % dg.is_water.call(lake.x, lake.z))
			for i in 60 * 5:
				await get_tree().physics_frame
				if _drone == null:
					break
			print("MDROONI järveen: broken=%s msg=%s" % [drone_broken_day == day, _msg.text])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"poliisi":
			# Vaalan poliisiasema sillan keskustan päässä: asema tieltä Vaalasta pois ajettaessa (oikealla), Janttu
			# penkillä vastapäätä, Roivainen tutkan kanssa; ylinopeus -> pysäytys ja sakko; kalja Jantulle -> vihje.
			# Kuvat _poliisi_*.
			money = 60.0
			beers = 2
			tutka_force = true
			clock_min = 14 * 60.0
			_start_mopo()
			for i in 60:
				await get_tree().physics_frame
			var vl: Node3D = mopo_trip.vaala
			if _ratsia != null:
				_ratsia.queue_free()  # ratsiapäivänä Roivainen ei ole asemalla
				_ratsia = null
			_tutka_roll()
			print("POLIISI etu %s, piha %s, tie %s, janttu %s, roivainen %s, tutka %s" % [vl.poliisi_front, vl.poliisi_yard,
				vl.poliisi_roadside, vl.janttu.position if vl.janttu != null else null, _roivainen != null, _tutka])
			var cam := Camera3D.new()
			vl.add_child(cam)
			cam.fov = 50.0
			var snap := func(name: String, eye: Vector3, at: Vector3, hud := false) -> void:
				_hud.visible = hud
				cam.position = eye
				cam.look_at(vl.to_global(at), Vector3.UP)
				cam.current = true
				for i in 12:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_poliisi_%s.png" % name))
			var mp: CharacterBody3D = mopo_trip.mopo
			var near: Array = vl.nearest(vl.poliisi_front)
			var ri: int = near[0]
			var leave: Vector3 = -vl.road_dir(ri)  # Vaalasta pois
			var rp: Vector3 = vl.road_pos(ri)
			mp.position = rp - leave * 40.0 + Vector3(0, 0.3, 0)
			mp.rotation.y = atan2(-leave.x, -leave.z)
			for i in 10:
				await get_tree().physics_frame
			await snap.call("tieltä", rp - leave * 30.0 + Vector3(0, 2.2, 0), rp + leave * 5.0 + Vector3(0, 1.5, 0))
			await snap.call("asema", vl.poliisi_front + vl.poliisi_out * 16.0 + leave * 6.0 + Vector3(0, 3.0, 0), vl.poliisi_front + Vector3(0, 2.0, 0))
			var jp: Vector3 = vl.janttu.position
			var jf: Vector3 = -vl.janttu.global_basis.z  # penkin etupuoli
			await snap.call("janttu", jp + jf * 2.4 + Vector3(0.3, 1.4, 0), jp + Vector3(0, 0.6, 0))
			var rv: Vector3 = _roivainen.position
			await snap.call("roivainen", rv + vl.poliisi_out * 3.0 + leave * 1.5 + Vector3(0, 1.5, 0), rv + Vector3(0, 1.2, 0))
			# Ylinopeus aseman kohdalla: mittaus, pysähtyminen ja sakko.
			mp.position = rv + leave * 12.0 - vl.poliisi_out * 4.0 + Vector3(0, 0.3, 0)
			for i in 4:
				mp.speed = 15.0
				await get_tree().process_frame
			print("POLIISI mitattu: vaihe %s, %.0f km/h (mopo %.1f m/s, ohjaus %s, ratsia %s, matka %s)" % [_tutka_stage, _tutka_kmh,
				mp.speed, mp.controls_enabled, _ratsia != null, mopo_trip.active])
			mp.position = rv + leave * 8.0 - vl.poliisi_out * 3.0 + Vector3(0, 0.3, 0)
			mp.speed = 0.0
			for i in 3:
				await get_tree().process_frame
			print("POLIISI puhe auki: %s (%s), vaihtoehdot %s" % [_talk_box.is_open(), _talk_who, _talk_options().map(func(o): return o.id)])
			await snap.call("sakko", rv + vl.poliisi_out * 4.0 + leave * 4.0 + Vector3(0, 2.0, 0), rv + leave * 4.0 + Vector3(0, 1.0, 0), true)
			var m0 := money
			_talk_choose("sakko_maksa")
			print("POLIISI sakko %.0f €, vaihe %s, vaihtoehdot %s" % [m0 - money, _tutka_stage, _talk_options().map(func(o): return o.id)])
			_talk_choose("jatka")
			# Jalan Jantun luo ja kalja.
			_mopo_dismount()
			walker_out.global_position = vl.to_global(jp + jf * 1.8 + Vector3(0, 0.3, 0))
			for i in 20:
				await get_tree().physics_frame
			_talk_open("janttu", vl.janttu)
			print("POLIISI janttu vaihtoehdot %s" % [_talk_options().map(func(o): return [o.id, o.enabled])])
			_talk_choose("janttu_kalja")
			print("POLIISI janttu kaljat %d, herännyt %s" % [beers, vl.janttu.awake_t > 0.0])
			_talk_box.close()
			print("POLIISI janttu kupla: %s" % vl.janttu._bubble.text)
			print("POLIISI janttu hereillä-tarjous: %s" % _talk_janttu("janttu_kalja")[0])
			vl.janttu.awake_t = 0.0
			beers += 1
			print("POLIISI janttu vihje: %s" % _talk_janttu("janttu_kalja")[0])
			await snap.call("janttu_hereilla", jp + jf * 2.4 + Vector3(0.3, 1.4, 0), jp + Vector3(0, 0.7, 0))
			vl.janttu.awake_t = 0.3  # kupla haihtuu ja uni palaa
			vl.janttu._bubble_t = 0.3
			for i in 60:
				await get_tree().process_frame
			print("POLIISI janttu uni: kupla '%s', Zzz %s" % [vl.janttu._bubble.text, vl.janttu._zzz.visible])
			await snap.call("janttu_uni", jp + jf * 2.4 + Vector3(0.3, 1.4, 0), jp + Vector3(0, 0.7, 0))
		"mokkipa":
			# PA-kytkentä: väärä järjestys (pääte ensin = paukku), oikeat johdot, virrat, kierto mikistä, tasot
			# vihreälle ja voitto. Kuvat: _pa_board (kesken), _pa_tupa (soi) ja _pa_ulkona. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(suffix: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", suffix))
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(0.4)
			for i in 10:
				await get_tree().physics_frame
			_enter_mokki()
			mokki_int.walker.position = mokki_int.SPOTS.pa[0]
			for i in 3:
				await get_tree().process_frame
			print("PA hint=", mokki_int.hint)
			_on_mokki_acted("pa")
			var pg: Node = get_children().filter(func(c): return c is PaGame)[0]
			print("PA virhe tyyppi: ", pg.connect_ports("puh_out", "mix_ch1"), " -> ", pg._sub.text)
			for pr in [["puh_out", "mix_ch2"], ["mic_out", "mix_ch1"], ["mix_main_l", "amp_in_a"], ["mix_main_r", "amp_in_b"],
					["amp_out_a", "spk_l_in"], ["amp_out_b", "spk_r_in"], ["jj_1", "mix_pow"], ["amp_pow", "jj_2"]]:
				if not pg.connect_ports(pr[0], pr[1]):
					print("PA kytkentä epäonnistui ", pr, " ", pg._sub.text)
			print("PA path_ok=", pg.path_ok(), " task=", pg._task.text)
			pg.amp_sw = true
			for i in 3:
				await get_tree().process_frame
			print("PA pääte ensin: strikes=", pg.strikes, " sub=", pg._sub.text)
			pg.amp_sw = false
			await get_tree().process_frame
			pg.mix_sw = true
			await get_tree().process_frame
			pg.amp_sw = true
			await get_tree().process_frame
			print("PA oikea järjestys: strikes=", pg.strikes, " task=", pg._task.text)
			pg.faders.ch1 = 0.8
			pg.faders.master = 0.8
			for i in 60:
				await get_tree().process_frame
			print("PA kierto fb=%.2f sub=%s" % [pg._fb, pg._sub.text])
			pg.faders.ch1 = 0.0
			pg.faders.ch2 = 0.8
			for i in 10:
				await get_tree().process_frame
			print("PA taso=%.2f soi=%s task=%s" % [pg.out_level, mokki_int._pa_players[0].playing, pg._task.text])
			await snap.call("_pa_board.png")
			var t0 := Time.get_ticks_msec()
			while is_instance_valid(pg) and Time.get_ticks_msec() - t0 < 8000:
				await get_tree().process_frame
			print("PA valmis: pa_on=%s strikes? msg=%s soi=%s db=%.1f" % [mokki_int.pa_on, _msg.text,
				mokki_int._pa_players[0].playing, mokki_int._pa_players[0].volume_db])
			mokki_int.walker.position = Vector3(-2.0, 0, 0.5)
			for i in 20:
				await get_tree().process_frame
			await snap.call("_pa_tupa.png")
			mokki_int.walker.position = mokki_int.SPOTS.ovi[0]
			await get_tree().process_frame
			_on_mokki_exited()
			for i in 20:
				await get_tree().process_frame
			print("PA ulkona: soi=%s" % mokki._pa_out.playing)
			await snap.call("_pa_ulkona.png")
			_enter_mokki()
			mokki_int.walker.position = mokki_int.SPOTS.pa[0]
			for i in 3:
				await get_tree().process_frame
			print("PA hint päällä=", mokki_int.hint)
			_on_mokki_acted("pa")
			print("PA sammutus: pa_on=%s soi=%s ulkona=%s" % [mokki_int.pa_on, mokki_int._pa_players[0].playing,
				mokki._pa_out.playing])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"mokkipuuhat":
			# Santun puuhastelu: jokainen puuhapaikka vuorollaan (kuva _p_<id>.png), sitten vapaa puuhastelu
			# minuutin ajan (Santun tila tulostetaan) ja väistö, kun pelaaja tulee puuhapaikalle.
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Vector3(-2.0, 0.4, -14.0))
			for i in 20:
				await get_tree().process_frame
			var pu: Node = mokki.puuhat
			var pc := Camera3D.new()
			add_child(pc)
			for id in pu.spot_ids():
				pu.debug_start(id)
				var at: Vector3 = pu.spot_at(id)
				var sp: Vector3 = mokki.santtu.position
				# Odotetaan, että Santtu tekee puuhaa (enintään 2,5 s pelin aikaa; ennen 150 ruutua, hitaalla koneella ~3 min/paikka).
				var pt := 0.0
				while pt < 2.5 and not pu.working():
					await get_tree().process_frame
					pt += get_process_delta_time()
				for k in 20:
					await get_tree().process_frame
				sp = mokki.santtu.position
				var away := Vector3(3.2, 2.0, -3.2) if id != "onki" and id != "naputus" else Vector3(-3.0, 1.8, -3.0)
				pc.look_at_from_position(mokki.to_global(sp + away), mokki.to_global(sp + Vector3(0, 1.0, 0)), Vector3.UP)
				pc.current = true
				for k in 10:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_p_%s.png" % id))
				print("PUUHA %s working=%s anim=%s visible=%s bubble=%s" % [id, pu.working(), mokki.santtu.current(),
					mokki.santtu.visible, mokki._bubble.text])
			pc.current = false
			# Reitit kannolta jokaiselle puuhapaikalle: ei rakennusten, pihan esineiden, puiden eikä veden läpi.
			for id in pu.spot_ids():
				var at: Vector3 = pu.spot_at(id)
				var t0 := Time.get_ticks_usec()
				var route: Array = mokki._route(Vector2(Mokki.SANTTU_LOCAL.x, Mokki.SANTTU_LOCAL.z + 0.6), Vector2(at.x, at.z))
				var us := Time.get_ticks_usec() - t0
				var hits := 0
				var from := Vector2(Mokki.SANTTU_LOCAL.x, Mokki.SANTTU_LOCAL.z + 0.6)
				var length := 0.0
				for k in route.size():
					var q: Vector2 = route[k]
					var n := maxi(1, ceili(from.distance_to(q) / 0.2))
					for m in range(1, n):
						var c: Vector2 = from.lerp(q, float(m) / n)
						if not mokki._free(mokki._cell(c)) and c.distance_to(Vector2(at.x, at.z)) > 1.0 and m > 2:
							hits += 1
					length += from.distance_to(q)
					from = q
				print("REITTI %s: %d pistettä, %.0f m, %.1f ms, esteissä %d" % [id, route.size(), length, us / 1000.0, hits])
			walker_out.activate_camera()
			pu._abort()
			mokki.santtu_go_home()
			pu._t = 1.0
			var seen := {}
			# 90 s pelin aikaa, ei 5400 ruutua: hitaalla koneella (llvmpipe) ruutulaskuri venyi yli 40 minuuttiin.
			var game_t := 0.0
			while game_t < 90.0:
				await get_tree().process_frame
				game_t += get_process_delta_time()
				var cid: String = pu.current_id()
				if cid != "" and not seen.has(cid):
					seen[cid] = true
					print("PUUHA vapaa t=%d -> %s (%s)" % [int(game_t), cid, pu._state])
			print("PUUHA vapaa paikat=%s" % [seen.keys()])
			# Väistö: pelaaja tikkataululle, kun Santtu heittää.
			pu.debug_start("tikka")
			await get_tree().process_frame
			walker_out.global_position = mokki.gpos(Mokki.DART_LOCAL + Vector3(0.5, 0.4, 0.3))
			for k in 30:
				await get_tree().process_frame
			print("PUUHA väistö state=%s bubble=%s" % [pu._state, mokki._bubble.text])
		"mokkihommat":
			# Santun hommat: yö mökillä, aamulappu, kaikki 12 hommaa pihalla, Santun kävely, minipelit (laituri,
			# ränni, ampiaiset, sahaus, halkominen, tiskit), huussin sangot, savusauna, palju, kalja Santulle,
			# hermot ja häätö. Kuvat _h_*.png. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var snap := func(suffix: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_h_%s.png" % suffix))
			var wait := func(n: int) -> void:
				for i in n:
					await get_tree().process_frame
			var cam := Camera3D.new()
			add_child(cam)
			var look := func(from: Vector3, at: Vector3) -> void:
				cam.look_at_from_position(mokki.to_global(Vector3(from.x, Mokki.h(from.x, from.z) + from.y, from.z)),
					mokki.to_global(Vector3(at.x, Mokki.h(at.x, at.z) + at.y, at.z)), Vector3.UP)
				cam.current = true
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(0.9)
			_hommat_arrive()
			print("HOMMAT saapuminen active=%s nights=%d" % [hommat.active, hommat.nights])
			hommat.nights = 1
			var rows: Array = _hommat_morning()
			print("HOMMAT aamu active=%s tasks=%s rows=%d" % [hommat.active, hommat.tasks, rows.size()])
			hommat.tasks = Hommat.TASKS.keys()
			_hommat_prepare()
			_note.show_note(["Huomenta mökille!"] + rows, "– Santtu", 5.0)
			await wait.call(30)
			await snap.call("lappu")
			_note.visible = false
			await look.call(Vector3(-11, 3.5, 6), Vector3(-16, 0.8, 15))
			await wait.call(10)
			await snap.call("puupaikka")
			await look.call(Vector3(-8, 3.0, 4), Vector3(-15, 0.8, 1.5))
			await wait.call(10)
			await snap.call("huussi")
			await look.call(Vector3(14, 4.0, -9), Vector3(6, 1.5, 0))
			await wait.call(10)
			await snap.call("nurmi_tikkaat")
			await look.call(Vector3(9.7, 9.0, -8.0), Vector3(9.7, 0.0, 1.0))
			await wait.call(10)
			await snap.call("nurmi_ylhaalta")
			await look.call(Vector3(-1.5, 2.0, 15.5), Vector3(2.7, 2.0, 18.5))
			mokki.wasp_nest.visible = true
			await wait.call(10)
			await snap.call("ampiaispesa")
			var dz: float = mokki.dock_body.position.z + _dock_fix_z()
			await look.call(Vector3(6.5, 2.5, dz - 2.5), Vector3(8.9, 0.0, dz + 0.6))
			await wait.call(10)
			await snap.call("laituri")
			# Huussi: kolme sankoa kompostiin (kävellen) ja yksi läikkyy juostessa, sitten talikko.
			var near := func(local: Vector3, r: float) -> bool:
				var g: Vector3 = mokki.to_global(local)
				var pp := player.global_position
				return Vector2(pp.x - g.x, pp.z - g.z).length() < r
			var go := func(local: Vector3) -> void:
				walker_out.global_position = mokki.gpos(local + Vector3(0, 0.4, 0))
				walker_out.velocity = Vector3.ZERO
				for i in 4:
					await get_tree().physics_frame
			for trip in 3:
				await go.call(Mokki.HUUSSI_HATCH_LOCAL)
				_hommat_logic(true, near)
				await go.call(Mokki.KOMPOSTI_LOCAL + Vector3(1.2, 0, 0))
				_hommat_logic(true, near)
			print("HUUSSI sangot=%s carry=%s" % [hommat.progress.get("sangot"), _carry])
			cam.current = false
			walker_out.activate_camera()
			for i in 12:
				_hommat_logic(true, near)
			print("HUUSSI tehty=%s msg=%s" % ["huussi" in hommat.done, _msg.text.replace("\n", " | ")])
			await go.call(Mokki.HUUSSI_HATCH_LOCAL)
			_set_carry("sanko")
			walker_out.speed = 5.0
			_hommat_tick(2.0)
			print("LAIKKYI carry=%s msg=%s" % [_carry, _msg.text.replace("\n", " | ")])
			# Santtu kävelee katsomaan (palju) ja palaa kannolle.
			await go.call(Mokki.TUB_LOCAL + Vector3(1.4, 0, 0))
			for i in 60 * 8:
				_santtu_watch(get_process_delta_time())
				await get_tree().process_frame
				if mokki.santtu_arrived():
					break
			print("SANTTU paljulla arrived=%s pos=%s bubble=%s" % [mokki.santtu_arrived(), mokki.santtu.position, mokki._bubble.text])
			await snap.call("santtu_palju")
			# Palju: tyhjennys, pesu ja täyttö pumpulla.
			_palju_logic(true)
			for i in 60 * 9:
				_hommat_tick(get_process_delta_time())
				await get_tree().process_frame
				if not _palju_draining:
					break
			mokki.palju_dirt = 0.01
			Input.action_press("interact")
			for i in 10:
				_palju_logic(false)
				await get_tree().process_frame
			Input.action_release("interact")
			print("PALJU taso=%.2f lika=%.2f letku=%s" % [mokki.palju_level, mokki.palju_dirt, mokki._hose.visible])
			await go.call(Mokki.pump_local() + Vector3(0.8, 0, 0))
			_hommat_logic(true, near)
			mokki.palju_level = 0.97
			await wait.call(5)
			_hommat_logic(true, near)
			print("PALJU tehty=%s pumppu=%s" % ["palju" in hommat.done, mokki.pump_on])
			# Savusauna: syli pesään, kiuas kuumaksi ja savut tuulettumaan (ajat lyhennetään).
			await go.call(Mokki.HALKO_LOCAL)
			_hommat_logic(true, near)
			print("HALOT carry=%s" % _carry)
			await go.call(Mokki.SAUNA_LOCAL + Vector3(-1.5, 0, 0))
			_sauna_logic(true)
			await look.call(Vector3(-1, 3.0, 14), Vector3(5, 1.5, 19))
			await wait.call(90)
			await snap.call("savusauna")
			mokki.sauna_heat = 0.99
			for i in 60 * 8:
				await get_tree().process_frame
				if not mokki.sauna_fire_on:
					break
			mokki.sauna_smoke = 0.02
			await wait.call(60)
			print("SAUNA heated=%s ready=%s tehty=%s" % [mokki.sauna_heated, mokki.sauna_ready(), "savusauna" in hommat.done])
			cam.current = false
			# Minipelit: käynnistys, kuva Santtu katsojana ja lopetus.
			var mg := func(starter: Callable, name: String, frames: int) -> void:
				starter.call()
				await wait.call(frames)
				await snap.call(name)
				var g: Node = null
				for c in mokki.get_children():
					if c.has_method("_quit"):
						g = c
				if g != null:
					g._quit()
				await wait.call(5)
				print("PELI %s state=%s msg=%s" % [name, state, _msg.text.replace("\n", " | ")])
			await mg.call(_start_laituri, "peli_laituri", 40)
			await mg.call(_start_ranni, "peli_ranni", 40)
			await mg.call(_start_ampiaiset, "peli_ampiaiset", 40)
			await mg.call(_start_mokki_saw, "peli_saha", 40)
			_mokki_polkyt = 2
			await mg.call(_start_mokki_chop, "peli_halko", 40)
			# Laituri ratkaistuna: kaikki naulat kantaan.
			var lg := LaituriGame.new()
			print("LAITURI valmis ennen=%s" % LaituriGame.is_done(_dock_state))
			lg.free()
			# Leikkuri: nurmikko leikataan suoraan.
			_ensure_mokki_lawn()
			_start_mowing(mokki_lawn)
			mokki_lawn.lengths.fill(0.04)
			_mow()
			print("NURMI tehty=%s mowing=%s" % ["nurmi" in hommat.done, mowing])
			# Kahvit sisällä, vienti Santulle ja tiskit.
			_enter_mokki()
			await wait.call(5)
			_on_mokki_acted("kahvi")
			_start_tiskit()
			await wait.call(20)
			await snap.call("tiskit")
			var tg: Node = mokki_int.get_children().filter(func(c): return c is TiskiGame)[0]
			for k in 3000:
				if not is_instance_valid(tg) or tg._done:
					break
				tg._scrub(1 if k % 2 == 0 else -1)
				if tg._dirt <= 0.0 and tg._busy_t < 0.0:
					tg.drunk = 0.0
					tg._lift()
				await get_tree().process_frame
			await wait.call(5)
			print("TISKIT dishes=%d" % mokki_int.dishes)
			_on_mokki_exited()
			print("KAHVI carry=%s" % _carry)
			await go.call(mokki.santtu.position + Vector3(1.2, 0, 0))
			_on_santtu_menu("kahvi")
			print("KAHVI tehty=%s" % ("kahvi" in hommat.done))
			# Kalja Santulle: yksi homma pois.
			beers = 1
			_on_santtu_menu("kalja")
			print("KALJA beer_used=%s done=%s" % [hommat.beer_used, hommat.done])
			print("HUD: ", _stats.text.replace("\n", " | "))
			print("REPPU: ", inventory_info())
			# Hermot: täysi mittari = häätö ja yhden tähden arvostelu.
			hommat.done = hommat.done.slice(0, 2)
			hommat.hermo = 99.9
			state = "ulkona"
			print("HAATO ennen: busy=%s menu=%s (%s) note=%s" % [cutscene.busy, _item_menu.is_open(), _item_menu._title.text, _note.visible])
			_item_menu.visible = false
			player.controls_enabled = true
			_hommat_tick(1.0)
			await wait.call(10)
			print("HAATO active=%s banned=%s reviews=%s" % [hommat.active, hommat.banned_day == day, hommat.reviews])
			await wait.call(200)
			print("HAATO state=%s at_mokki=%s" % [state, _at_mokki()])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"omatjuomat":
			# Omat juomat Raahen baarissa: T-valikosta kaljaa, kunnes baarimikko varoittaa ja heittää ulos.
			_toggle_mount()
			state = "cutscene"
			_enter_raahe()
			_raahe.paivi_t = -1.0
			raahe_int.walker.position = raahe_int.spots.tiski[0]
			beers = 12
			await get_tree().create_timer(0.8).timeout
			for k in 12:
				if state != "in_raahe" or not raahe_int.walker.controls_enabled:
					break
				await get_tree().process_frame
				Input.action_press("eat")
				await get_tree().process_frame
				await get_tree().process_frame
				Input.action_release("eat")
				var open: bool = _item_menu.is_open()
				_item_menu.visible = false
				_item_menu.chosen.emit("kalja")
				await get_tree().process_frame
				print("OMAT %d: valikko=%s kaljaa=%d varoitettu=%s viesti='%s'" % [k, open, beers, _own_drink_warned, _msg.text])
			await get_tree().create_timer(3.0).timeout
			print("OMAT loppu: tila=%s potkittu=%s" % [state, _raahe.get("kicked", false)])
		"raahepaivi":
			# Päivi Raahen baarissa: 1) pelaaja jää tiskille -> kiinni ja taksi kotiin; --pako: pelaaja Kellariin,
			# Päivi seuraa portaiden kautta, pelaaja ylös ja ulos ennen kiinnijäämistä.
			_toggle_mount()
			state = "cutscene"
			_enter_raahe()
			_raahe.paivi_t = 0.5
			var pako := OS.get_cmdline_user_args().has("--pako")
			raahe_int.walker.position = raahe_int.spots.tiski[0]
			await get_tree().create_timer(1.2).timeout
			print("PAIVI tuli=%s paikalla=%s tila=%s" % [_raahe.get("paivi_came", false), raahe_int.paivi_here, raahe_int._paivi_mode])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kulma.png"))
			if pako:
				raahe_int.walker.position = raahe_int.spots.ylos[0] + Vector3(-3.0, 0, -2.0)
				await get_tree().create_timer(6.0).timeout
				print("PAIVI 6 s: tila=%s kellarissa=%s" % [raahe_int._paivi_mode, raahe_int._cellar_of(raahe_int._paivi.position)])
				print("PAIVI kellarissa: päivi kellarissa=%s näkyy=%s" % [raahe_int._cellar_of(raahe_int._paivi.position), raahe_int._paivi.visible])
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kellari.png"))
				raahe_int.walker.position = raahe_int.spots.ovi[0]
				for w in 3:
					await get_tree().process_frame
				raahe_int._on_test_exit()
			for i in 40:
				await get_tree().create_timer(0.5).timeout
				if state != "in_raahe":
					break
			print("PAIVI loppu: state=%s kiinni=%s tila=%s msg=%s" % [state, _raahe.caught, raahe_int._paivi_mode, _msg.text])
		"pekkakyyti":
			# Pekan kyyti mökille: vihje Pekan luona, välikuvan kolme kuvaa ja perillä mökin pysäkillä.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var shot := func(name: String) -> void:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.get_base_dir().path_join("pekka_%s.png" % name))
			if player != walker_out:
				_toggle_mount()
			money = 30.0
			story.step = "valmis"  # Pekan kyyti aukeaa vasta tarinan luvun 1 lopussa
			pekka.process_mode = Node.PROCESS_MODE_DISABLED  # ei karkaa puuhiinsa testin aikana
			_note.visible = false
			walker_out.global_position = pekka.global_position + Vector3(1.5, 0.5, 0)
			for i in 30:
				await get_tree().physics_frame
			print("PEKKA hint=", _hint.text)
			await get_tree().process_frame
			Input.action_press("interact")
			for w in 2:
				await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			print("PEKKA ikkuna: %s" % str(_talk_box._options.map(func(o): return o.id)))
			_test_talk(["kyyti"])  # E avaa keskustelun; kyyti valitaan siitä
			print("PEKKA busy=%s rahat=%s" % [cutscene.busy, _eur(money)])
			for sec in [2.5, 4.0, 3.5]:
				await get_tree().create_timer(sec, true, false, true).timeout
				await shot.call(str(sec))
			var t0 := Time.get_ticks_msec()
			while (cutscene.busy or not mokki.built) and Time.get_ticks_msec() - t0 < 300000:  # yläraja: hitaalla koneella välikuva ja mökin rakennus kestävät minuutteja
				await get_tree().process_frame
			for i in 60:
				await get_tree().physics_frame
			var lp: Vector3 = mokki.to_local(walker_out.global_position)
			print("PEKKA perillä: rakennettu=%s paikka=(%.1f, %.1f) ohjaus=%s" % [mokki.built, lp.x, lp.z, walker_out.controls_enabled])
			await shot.call("perilla")
			# Paluu: Pekan autolla kotiin (mökin pihatien päästä).
			print("PEKKA mökillä hint=", _hint.text)
			await get_tree().process_frame  # kuvakaappauksen jälkeen: painallus seuraavan ruudun alkuun
			Input.action_press("interact")
			for w in 2:
				await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().create_timer(10.5, true, false, true).timeout
			await shot.call("koti_tie")
			t0 = Time.get_ticks_msec()
			while cutscene.busy and Time.get_ticks_msec() - t0 < 300000:
				await get_tree().process_frame
			for i in 60:
				await get_tree().physics_frame
			var hp := walker_out.global_position
			print("PEKKA kotona: etäisyys kotiin %.1f m mökillä=%s ohjaus=%s" % [Vector2(hp.x - _koti_spawn().x, hp.z - _koti_spawn().z).length(),
				_at_mokki(), walker_out.controls_enabled])
			await shot.call("kotona")
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"mokkikartta":
			# Paperikartta (M) ja tutka mökillä: oikean kartan järvet, tiet ja rakennukset.
			_toggle_mount()
			walker_out.global_position = mokki.porch_pos(1.5)
			for i in 10:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_tutka.png"))
			await get_tree().process_frame
			Input.action_press("map")
			await get_tree().process_frame
			Input.action_release("map")
		"mokkiilma":
			# Mökin 200 m alue ilmasta (vertaa drone-kuvaan ja karttaan) ja rakennusaika.
			var t0 := Time.get_ticks_msec()
			var test := Mokki.new()
			test.position = Vector3(0, 0, 20000)
			add_child(test)
			print("MOKKIILMA rakennus %d ms, lapsia %d, vesi_y %.2f, mökki->ranta h(8.9,44)=%.2f" % [Time.get_ticks_msec() - t0,
				test.get_child_count(), Mokki.water_y(), Mokki.h(8.9, 44.0)])
			test.queue_free()
			var ac := Camera3D.new()
			add_child(ac)
			ac.far = 2000.0
			ac.look_at_from_position(mokki.gpos(Vector3(-5, 90, -60)), mokki.gpos(Vector3(0, 0, 25)))
			ac.current = true
			for i in 10:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_piha.png"))
			# Mökki järven puolelta: rinteen sokkeli ja kuistin portaat.
			ac.look_at_from_position(mokki.gpos(Vector3(9, 2.0, 12)), mokki.gpos(Vector3(1, 0.5, 0)))
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ranta.png"))
			ac.look_at_from_position(mokki.gpos(Vector3(0, 170, 30)), mokki.gpos(Vector3(0, 0, 0)))
		"mokkisavusauna":
			# Savusauna: ovi ja terassi järvelle yhteisen harjakaton alla, kävely terassilta sisään ja löylyvälianimaatio.
			var sc0 := Mokki.SAUNA_C
			var prof := []
			for z in [17.0, 19.0, 21.0, 22.5, 24.0]:
				prof.append("%.0f:%.2f" % [z, Mokki.h(sc0.x, z) - Mokki.h(sc0.x, sc0.z)])
			print("SAUNA rinne ", " ".join(prof))
			var ec := Camera3D.new()
			add_child(ec)
			ec.current = true
			walker_out.visible = false
			for v in [["ulko", Vector3(3.5, 2.2, 10.0), Vector3(0, 1.2, 1.5)], ["sivu", Vector3(-8.0, 2.8, 4.0), Vector3(0, 1.2, 1.0)],
					["taka", Vector3(-4.0, 3.5, -8.0), Vector3(0, 1.2, 0.5)]]:
				ec.look_at_from_position(mokki.gpos(sc0 + v[1]), mokki.gpos(sc0 + v[2]), Vector3.UP)
				for i in 6:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s.png" % v[0]))
			ec.queue_free()
			walker_out.visible = true
			_toggle_mount()
			var sb: Vector3 = mokki._sauna_body.position
			var walk := func(from: Vector3, to: Vector3, frames: int, what: String) -> void:
				if from != Vector3.INF:
					walker_out.global_position = mokki.gpos(sc0 + from)
				walker_out.look_at(mokki.gpos(sc0 + to) + Vector3(0, walker_out.global_position.y - mokki.gpos(sc0 + to).y, 0))
				for i in 10:
					await get_tree().physics_frame
				Input.action_press("forward")
				for i in frames:
					await get_tree().physics_frame
					var cur: Vector3 = mokki.to_local(walker_out.global_position) - sb
					if Vector2(cur.x - to.x, cur.z - to.z).length() < 0.3:
						break
				Input.action_release("forward")
				var wl: Vector3 = mokki.to_local(walker_out.global_position) - sb
				print("SAUNA %s: x=%.2f y=%.2f z=%.2f" % [what, wl.x, wl.y, wl.z])
			await walk.call(Vector3(-4.6, 0.5, 2.2), Vector3(Mokki.SAUNA_DOOR_X, 0, 2.2), 300, "portaat ylös (kansi y 0.15)")
			await walk.call(Vector3.INF, Vector3(Mokki.SAUNA_DOOR_X, 0, 0.0), 200, "ovesta sisään (lattia y 0.09, z 0)")
			var nc := Camera3D.new()
			add_child(nc)
			nc.look_at_from_position(mokki.to_global(sb + Vector3(-5.0, 1.4, 4.6)), mokki.to_global(sb + Vector3(-1.5, 0.2, 2.2)), Vector3.UP)
			nc.current = true
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_portaat.png"))
			nc.queue_free()
			walker_out.activate_camera()
			beers = 1
			_sauna_cutscene()
			for k in 22:
				await get_tree().create_timer(0.9).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_cs%02d.png" % k))
		"mokkikaide":
			# Kuistin kaide järven puolelta läheltä vinosti.
			var kc := Camera3D.new()
			add_child(kc)
			kc.look_at_from_position(mokki.gpos(Vector3(6.5, 1.6, 8.5)), mokki.gpos(Vector3(0.5, 0.9, 1.5)), Vector3.UP)
			kc.current = true
			walker_out.visible = false
		"mokkilaituri":
			# Laituri: rantaprofiili, kävely rannalta laiturin päähän ja kuva sivusta.
			var dl: Vector3 = Mokki.DOCK_LOCAL
			var prof := []
			for k in 11:
				var z: float = dl.z - 16.0 + k * 2.0
				prof.append("%.0f:%.2f%s" % [z, Mokki.h(dl.x, z), "~" if Mokki.water_at(dl.x, z) >= 0 else ""])
			print("LAITURI profiili ", " ".join(prof), " vesi_y %.2f" % Mokki.water_y())
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Vector3(dl.x, 0.5, dl.z - 16.0))
			walker_out.look_at(mokki.gpos(Vector3(dl.x, 0.5, dl.z + 5.0)))
			for i in 10:
				await get_tree().physics_frame
			Input.action_press("forward")
			for i in 420:
				await get_tree().physics_frame
			Input.action_release("forward")
			var wl: Vector3 = mokki.to_local(walker_out.global_position)
			print("LAITURI kävelijä x=%.2f y=%.2f z=%.2f (pää z %.1f)" % [wl.x, wl.y, wl.z, dl.z])
			var dc := Camera3D.new()
			add_child(dc)
			var sy: float = Mokki.h(dl.x, dl.z - 12.0)
			dc.look_at_from_position(mokki.to_global(dl + Vector3(4.5, sy + 1.2, -15.5)), mokki.to_global(dl + Vector3(0, sy, -10.5)))
			dc.current = true
			walker_out.visible = false
		"mokkikanto":
			# Santtu kannolla: alussa ja puuhista palattua, istuu pölkyn päällä (ei ilmassa eikä pölkyn sisällä).
			_toggle_mount()
			walker_out.global_position = mokki.gpos(Vector3(8, 0.5, 14))
			var kc := Camera3D.new()
			add_child(kc)
			kc.current = true
			var sl := Mokki.SANTTU_LOCAL
			var snap := func(tag: String) -> void:
				var top := -99.0
				for c in mokki.get_children():
					if c is MeshInstance3D and c.mesh is CylinderMesh and Vector2(c.position.x - sl.x, c.position.z - sl.z).length() < 0.05:
						top = c.position.y + c.mesh.height * 0.5
				var s: Node3D = mokki.santtu
				var pel: Vector3 = mokki.to_local(s.to_global(s.bone_position("pelvis")))
				var th: Vector3 = mokki.to_local(s.to_global(s.bone_position("thigh_l")))
				print("KANTO %s: juuri %s, lantio %s, reisi %s, kanto keski %s ylä %.2f, maa %.2f" % [tag, s.position, pel, th,
					Vector2(sl.x, sl.z), top, Mokki.h(sl.x, sl.z)])
				for v in [["sivu", Vector3(2.2, 0.9, 0.0)], ["edes", Vector3(0.0, 1.0, -2.2)], ["taka", Vector3(-0.6, 1.2, 2.2)]]:
					var eye: Vector3 = mokki.gpos(sl + v[1])
					eye.y = mokki.to_global(Vector3(0, Mokki.h(sl.x, sl.z), 0)).y + v[1].y
					kc.look_at_from_position(eye, mokki.to_global(sl + Vector3(0, Mokki.h(sl.x, sl.z) + 0.5, 0)), Vector3.UP)
					for i in 4:
						await get_tree().process_frame
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%s_%s.png" % [tag, v[0]]))
			for i in 10:
				await get_tree().process_frame
			await snap.call("alku")
			mokki.santtu_visit(sl + Vector3(3, 0, 3))
			while not mokki.santtu_arrived():
				await get_tree().process_frame
			mokki.santtu_go_home()
			while mokki.santtu_out():
				await get_tree().process_frame
			for i in 30:
				await get_tree().process_frame
			await snap.call("paluu")
			for k in 12:
				await get_tree().create_timer(0.25).timeout
				var s: Node3D = mokki.santtu
				print("KANTO t%d lantio %s anim %s" % [k, mokki.to_local(s.to_global(s.bone_position("pelvis"))), s.current()])
		"kuisti":
			# Mökin kuisti: luiskaa ylös kannelle (korkeus ~0,6 m), eikä kannen reunasta pääse sisään maata pitkin.
			_toggle_mount()
			var start: Vector3 = mokki.gpos(Vector3(6.6, 0.5, 2.2))
			walker_out.global_position = start
			walker_out.look_at(mokki.gpos(Vector3(0, 0.5, 2.2)))
			for i in 10:
				await get_tree().physics_frame
			Input.action_press("forward")
			for i in 150:
				await get_tree().physics_frame
			Input.action_release("forward")
			var lp: Vector3 = mokki.to_local(walker_out.global_position)
			print("KUISTI portaat: x=%.2f y=%.2f z=%.2f (kansi y %.2f, x -4.7..4.7)" % [lp.x, lp.y, lp.z, Mokki.h(0, -1) + 0.62])
			walker_out.global_position = mokki.gpos(Vector3(0, 0.5, 7.5))
			walker_out.look_at(mokki.gpos(Vector3(0, 0.5, 0)))
			for i in 10:
				await get_tree().physics_frame
			Input.action_press("forward")
			for i in 120:
				await get_tree().physics_frame
			Input.action_release("forward")
			lp = mokki.to_local(walker_out.global_position)
			print("KUISTI edestä: z=%.2f y=%.2f (kannen reuna z 3.9: pitäisi pysähtyä)" % [lp.z, lp.y])
			# Yleiskuva pihasta rannan suunnasta: kuisti, savusauna, palju ja kesäkeittiö kuten kuvissa.
			var kc := Camera3D.new()
			add_child(kc)
			kc.look_at_from_position(mokki.gpos(Vector3(4, 9, 36)), mokki.gpos(Vector3(2, 1, 8)))
			kc.current = true
		"syo":
			# Leipähyllystä korvapuusti ja piirakka, sitten T-valikosta syöminen. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			var press := func(action: String) -> void:
				await get_tree().process_frame  # painallus ennen solmujen _processia (just_pressed samassa ruudussa)
				Input.action_press(action)
				await get_tree().process_frame
				Input.action_release(action)
				await get_tree().process_frame
			_enter_shop()
			interior.walker.position = ShopInterior.BAKERY_SPOT
			await get_tree().process_frame
			print("SYO shop hint=", interior.hint)
			await press.call("interact")
			await press.call("interact")
			print("SYO cart=", interior.cart, " hint=", interior.hint)
			interior.has_paid = true
			interior.exited.emit(false)
			await get_tree().process_frame
			print("SYO food=", food, " inv=", _stats.text.contains("korvapuusti"))
			bucket["puolukka"] = 2
			has_chocolate = true
			beers = 0  # kalja tarkistetaan erikseen lopussa
			_toggle_mount()
			for i in 5:
				await get_tree().physics_frame
			var n0: float = tilat.value("nalka")
			await press.call("eat")
			print("SYO menu=", _item_menu.is_open(), " items=", _item_menu._items)
			await press.call("interact")
			print("SYO ate first: nalka %+.2f food=%s msg=%s" % [tilat.value("nalka") - n0, food, _msg.text])
			await press.call("eat")
			await press.call("back")
			await press.call("back")
			await press.call("interact")
			print("SYO ate third: nalka total %+.2f bucket=%s choco=%s" % [tilat.value("nalka") - n0, bucket, has_chocolate])
			food.clear()
			bucket.clear()
			has_chocolate = false
			beers = 2
			var h0: float = tilat.value("humala")
			await press.call("eat")
			print("SYO kalja menu=", _item_menu._items)
			await press.call("interact")
			print("SYO joi kaljan: humala %+.2f beers=%d msg=%s" % [tilat.value("humala") - h0, beers, _msg.text])
			beers = 0
			await press.call("eat")
			print("SYO empty menu=%s msg=%s" % [_item_menu.is_open(), _msg.text])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"tilat_vaikutukset":
			# Jokaisen tilan palkinto (+0,8) ja haitta (-0,8): mitä _stat_effects ja kulutuskohdat asettavat.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			for k in DayStats.STATS:
				for v in ([0.5, 0.9] if k == "humala" else [0.8, -0.8]):
					tilat.chosen = [k, "stressi" if k != "stressi" else "nalka", "moraali" if k != "moraali" else "nalka"]
					for o in DayStats.STATS:
						tilat.values[o] = 0.0
					tilat.values[k] = v
					_stat_effects()
					interior.price_mult = 1.0 - 0.1 * tilat.effect("moraali")
					var inv: Dictionary = inventory_info()
					print("VAIKUTUS %s %+.1f eff=%d | mummot %.1f wife %.2f nopeus %.2f kulutus %.1f palautus %.1f juoksu %.2f hyppy %.2f spurtti %.1f eispurttia %s tutka %.0f usva %.0f hinta %.2f käsi %.2f lista %s" % [
						k, v, tilat.effect(k), mummot.anger_speed, wife.speed_mult, walker_out.speed_mult, walker_out.drain_mult,
						walker_out.recover_mult, walker_out.run_mult, walker_out.jump_mult, bike.sprint_mult, walker_out.no_sprint,
						_minimap.range_m, _env.fog_depth_end, interior.price_mult, _hand_shake(), inv.list])
			# Muut kuin päivän kolme tilaa eivät vaikuta.
			tilat.chosen = ["stressi", "moraali", "kipu"]
			tilat.values["nalka"] = -0.9
			print("VAIKUTUS nälkä ei päivän tila: eff=%d" % tilat.effect("nalka"))
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"tappioko":
			# Tappelun häviö ilman kaljoja ja rahaa: päivä ei pääty, tyrmäys vie tunnin, rahaa ei mene miinukselle.
			for case in [[-1, 0, 3.0], [day, 2, 20.0]]:
				state = "ulkona"
				_kuutonen_day = case[0]
				beers = case[1]
				money = case[2]
				var d0 := day
				var c0 := clock_min
				var m0: float = maine
				_start_fight("juntti", "juntti", Vector3.RIGHT)
				for i in 150:
					await get_tree().process_frame
				fight._p.hp = 0.0
				fight._p.state = "ko"
				for i in 400:
					await get_tree().process_frame
					if state != "fight":
						break
				for i in 30:
					await get_tree().process_frame
				print("TAPPIO %s: tila %s, päivä %d -> %d, kello +%.0f min, rahaa %.2f, kaljoja %d, maine %.0f -> %.0f, viesti '%s'" % [
					case[0], state, d0, day, fmod(clock_min - c0 + 1440.0, 1440.0), money, beers, m0, maine,
					_msg.text.replace("\n", " | ")])
				juntti.global_position += Vector3(200, 0, 200)
		"heitto":
			# Tappelussa kolme kaljanheittoa (eteen + L), sitten K.O. ja kaljamäärän tarkistus.
			beers = 6
			state = "ulkona"
			_kuutonen_day = day
			_start_fight("juntti", "juntti", Vector3.RIGHT)
			# Ottelun alkuun asti (ei kiinteää ruutumäärää: hitaalla koneella Juntti ehti tyrmätä ennen heittoja), ja
			# pelaajalle reilusti energiaa, ettei Juntin isku katkaise heittosarjaa.
			for i in 600:
				await get_tree().process_frame
				if fight._phase == "fight":
					break
			fight._p.hp = 1000.0
			for k in 3:
				for w in 300:  # edellinen heitto tai Juntin isku kesken: heitto onnistuu vain vapaasta asennosta
					if fight._p.state in ["idle", "walk", "block"] and fight._p.on_ground():
						break
					await get_tree().process_frame
				var hp0: float = fight._j.hp
				Input.action_press("right")
				await get_tree().process_frame
				Input.action_press("special")
				await get_tree().process_frame
				Input.action_release("special")
				Input.action_release("right")
				for i in 12:
					await get_tree().process_frame
				if k == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_fly.png"))
				for i in 50:
					await get_tree().process_frame
				print("HEITTO %d thrown=%d foe hp %.0f -> %.0f foe_state=%s cans=%d" % [k, fight._thrown, hp0, fight._j.hp,
					fight._j.state, fight._cans.size()])
			print("HEITTO help=", fight._help._text.replace("\n", " | ").right(60))
			fight._j.hp = 0.0
			fight._j.state = "ko"
			for i in 300:
				await get_tree().process_frame
				if state != "fight":
					break
			print("HEITTO after fight beers=%d state=%s msg=%s" % [beers, state, _msg.text.replace("\n", " | ")])
		"junavaunu", "junavaunu_saloinen":
			# Ravintolavaunun välianimaatio: kuva jokaisesta repliikistä (Helenan lähentely, pelaajan hiki).
			for arg in OS.get_cmdline_user_args():
				if arg.begins_with("--asu="):
					Looks.outfit = arg.substr(6)  # esim. farkut: verkkopaidassa Helena painautuu kiinni
			var done := [false]
			cutscene.train_ride(scene == "junavaunu", func() -> void: done[0] = true, not OS.get_cmdline_user_args().has("--eitarjoa"))  # --eitarjoa: normaali sketsi ilman kossuja
			var seen := ""
			var due := -1
			var n := 0
			var close_n := 0
			var close_due := 0
			var seat_checked := false
			var phase_due: Array = []
			var cast_hand := func(tc: Dictionary) -> Vector3:
				return tc.helena.to_global(tc.helena.bone_position("hand_r")) if tc.has("helena") else Vector3.ZERO
			var t0 := Time.get_ticks_msec()
			while not done[0] and Time.get_ticks_msec() - t0 < 90000:
				await get_tree().process_frame
				var sub: String = cutscene._sub.text
				if sub != seen and sub.contains(": "):
					seen = sub
					due = Time.get_ticks_msec() + 1500
					if sub.ends_with("Mmm..."):
						# Vihjaileva ilme (verkkopaita): vaiheet koko repliikin ajalta.
						for ms in [150, 450, 750, 1050, 1350, 1650, 1950, 2200]:
							phase_due.append(Time.get_ticks_msec() + ms)
				if not phase_due.is_empty() and Time.get_ticks_msec() >= phase_due[0]:
					phase_due.pop_front()
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_ilme%d.png" % (8 - phase_due.size())))
				# Penkit: hahmon pinnan pisteet vs. istuin- ja selkänojalaatikot (vaunun avaruudessa), kerran.
				if not seat_checked and not cutscene.train_cast.is_empty() and cutscene.train_cast.has("tyynyt") and (cutscene.train_cast.minä as Node3D).position.y > 0.005:
					seat_checked = true
					var sc0: Dictionary = cutscene.train_cast
					var carn: Node3D = sc0.scenery.get_parent()
					for nm in ["minä", "helena", "marja", "liisa"]:
						var boxes := []  # [nimi, min, max]: oma tyyny, selkänojat ja pöytä
						var cu: Node3D = sc0.tyynyt[nm]
						var cx: float = cu.position.x
						var cz: float = cu.position.z
						boxes.append(["tyyny", Vector3(cx - 0.225, 0.0, cz - 0.275), Vector3(cx + 0.225, cu.scale.y, cz + 0.275)])
						for sz in [-1.0, 1.0]:
							boxes.append(["selkä%+.0f" % sz, Vector3(-1.3, 0.445, 1.15 * sz - 0.06), Vector3(-0.4, 1.25, 1.15 * sz + 0.06)])
						boxes.append(["pöytä", Vector3(-1.3, 0.725, -0.375), Vector3(-0.4, 0.775, 0.375)])
						var chn: Node3D = sc0[nm]
						var bn := []
						for bi in chn.skeleton.get_bone_count():
							bn.append(chn.skeleton.get_bone_name(bi))
						var pts := Pose.limb_points(chn, carn, bn, 1)
						var worst := {}
						for q in pts:
							var lq: Vector3 = q
							for b in boxes:
								var bmin: Vector3 = b[1]
								var bmax: Vector3 = b[2]
								if lq.x > bmin.x and lq.x < bmax.x and lq.y > bmin.y and lq.y < bmax.y and lq.z > bmin.z and lq.z < bmax.z:
									var dep := minf(minf(lq.x - bmin.x, bmax.x - lq.x), minf(minf(lq.y - bmin.y, bmax.y - lq.y), minf(lq.z - bmin.z, bmax.z - lq.z)))
									worst[b[0]] = maxf(float(worst.get(b[0], 0.0)), dep)
						var min_y := INF
						var butt_y := INF
						var back_z := 0.0
						var zdir := 1.0 if nm in ["minä", "helena"] else -1.0
						for q in pts:
							min_y = minf(min_y, q.y)
							if q.y > 0.3 and q.y < 0.75 and q.x > -1.3 and q.x < -0.4 and absf(q.z - zdir * 0.85) < 0.3:
								butt_y = minf(butt_y, q.y)
								back_z = maxf(back_z, (q.z * zdir))
						var sk := Camera3D.new()
						add_child(sk)
						sk.look_at_from_position(carn.to_global(Vector3(1.25, 0.55, zdir * 0.85)), carn.to_global(Vector3(-0.85, 0.55, zdir * 0.85)), Vector3.UP)
						sk.current = true
						await RenderingServer.frame_post_draw
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(path.replace(".png", "_penkki_%s.png" % nm))
						sk.queue_free()
						if is_instance_valid(cutscene._cam):
							cutscene._cam.current = true
						print("PENKKI %s paikka %s pisteitä %d, uppoaa: %s | alin y %.3f, takamus alin y %.3f (istuin 0.445), selkä z %.3f (selkänoja 1.09)" % [nm, chn.position, pts.size(), str(worst), min_y, butt_y, back_z])
				# Käsi reidellä: suurennos pelaajan vasemmasta reidestä pöydän yli ja sivusta (0.7 s välein).
				var tc: Dictionary = cutscene.train_cast
				if not tc.is_empty() and is_instance_valid(tc.helena) and tc.helena._ik.has("arm_r") and close_n < 24 \
						and Time.get_ticks_msec() >= close_due and (cast_hand.call(tc) != Vector3.ZERO):
					close_due = Time.get_ticks_msec() + 900
					var hero: Node3D = tc["minä"]
					var th: Vector3 = hero.to_global(hero.bone_position("thigh_l").lerp(hero.bone_position("calf_l"), 0.55))
					var cc := Camera3D.new()
					cc.fov = 38.0
					add_child(cc)
					for view in [["e", Vector3(0.12, 0.12, -0.55)], ["s", Vector3(-0.55, 0.25, -0.15)], ["v", Vector3(-0.35, 0.5, -0.35)]]:
						if not is_instance_valid(hero):
							break  # välianimaatio loppui kesken kuvien (hidas kone): hahmot on jo vapautettu
						cc.look_at_from_position(th + hero.global_basis * view[1], th, Vector3.UP)
						cc.current = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kasi%02d%s.png" % [close_n, view[0]]))
					# Ylävartalo edestä ja ylhäältä takaa (verkkopaidassa vasen käsi Helenan ympärillä).
					var chest: Vector3 = hero.to_global(hero.bone_position("Head")) + Vector3(0, -0.3, 0) if is_instance_valid(hero) else Vector3.ZERO
					for view in [["f", Vector3(-0.35, 0.15, -1.3)], ["t", Vector3(-0.2, 0.9, 0.6)]]:
						if not is_instance_valid(hero):
							break
						cc.look_at_from_position(chest + hero.global_basis * view[1], chest, Vector3.UP)
						cc.current = true
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(path.replace(".png", "_kasi%02d%s.png" % [close_n, view[0]]))
					cc.queue_free()
					if is_instance_valid(cutscene._cam):
						cutscene._cam.current = true
					close_n += 1
				if due > 0 and Time.get_ticks_msec() >= due:
					due = -1
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%02d.png" % n))
					print("JUNAVAUNU %02d %s" % [n, seen])
					n += 1
		"mummokeppi":
			# Jalan rollaattorimummon eteen: keppi nousee, osuu päähän -> WASTED ja Päivin motkotus mummoista.
			_toggle_mount()
			var st: Node3D = mummot._stand
			var front: Vector3 = st.global_transform * Vector3(0.1, 0, 1.25)
			walker_out.global_position = front + Vector3(0, 0.3, 0)
			walker_out.rotation.y = B.yaw_to(st.global_position - front)
			var sc := Camera3D.new()
			add_child(sc)
			sc.look_at_from_position(st.global_transform * Vector3(-3.2, 1.6, 0.8), st.global_transform * Vector3(0, 1.2, 0.7))
			sc.current = true
			var shots := 0
			for i in 400:
				await get_tree().process_frame
				if mummot._swing_t > 0.72 and shots == 0:
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(path.replace(".png", "_isku.png"))
					shots = 1
				if state == "cutscene":
					break
			print("MUMMOKEPPI state=%s msg=%s" % [state, _msg.text.replace("\n", " | ")])
			for i in 150:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_wasted.png"))
			for k in 4:
				for i in 100:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_paivi%d.png" % k))
		"mummot":
			# Pyörällä lujaa penkin ohi: mummot suuttuvat ja heittävät kettukarkkeja. Sitten jalan poimimaan.
			var hits := [0]
			mummot.hit.connect(func(_d: Vector3) -> void: hits[0] += 1)
			var bp: Vector3 = mummot.global_position
			bike.global_position = bp + Vector3(-9.0, 0.3, 2.5)
			bike.rotation.y = B.yaw_to(Vector3(1, 0, 0))
			for i in 10:
				await get_tree().physics_frame
			var sc := Camera3D.new()
			add_child(sc)
			sc.global_position = bp + Vector3(3.0, 1.6, 4.5)
			sc.look_at(bp + Vector3(0, 0.8, 0), Vector3.UP)
			sc.current = true
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_bench.png"))
			sc.queue_free()
			bike.activate_camera()
			bike.speed = 8.0
			Input.action_press("forward")
			for i in 90:
				await get_tree().physics_frame
			Input.action_release("forward")
			print("MUMMOT angry=%s status=%s" % [mummot.is_angry(), _status.text])
			for i in 180:
				await get_tree().physics_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_throw.png"))
			for i in 240:
				await get_tree().physics_frame
			print("MUMMOT hits=%d ground=%d angry=%s" % [hits[0], mummot._ground.size(), mummot.is_angry()])
			_toggle_mount()
			var s0: float = walker_out.stamina
			walker_out.stamina = 50.0
			if not mummot._ground.is_empty():
				walker_out.global_position = mummot._ground[0].node.global_position + Vector3(0, 0.4, 0)
			for i in 20:
				await get_tree().physics_frame
			print("MUMMOT picked stamina 50 -> %.0f ground=%d msg=%s" % [walker_out.stamina, mummot._ground.size(), _msg.text])
		"purema":
			# Vieras koira: murina, purema, ontuminen, hoito Pekalla ja Päivillä. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			_toggle_mount()
			var sp: Vector3 = stray.global_position
			walker_out.global_position = sp + Vector3(8.0, 0.5, 0)
			walker_out.look_at(Vector3(sp.x, walker_out.global_position.y, sp.z))
			for i in 30:
				await get_tree().physics_frame
			var sc := Camera3D.new()
			add_child(sc)
			sc.global_position = stray.global_position + Vector3(2.5, 1.4, 2.5)
			sc.look_at(stray.global_position + Vector3(0, 0.4, 0), Vector3.UP)
			sc.current = true
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_dog.png"))
			sc.queue_free()
			walker_out.activate_camera()
			print("PUREMA growl msg=", _msg.text.replace("\n", " | "))
			Input.action_press("forward")
			for i in 600:
				await get_tree().physics_frame
				if bitten:
					break
			Input.action_release("forward")
			print("PUREMA bitten=%s hurt=%s status=%s msg=%s" % [bitten, walker_out.hurt, _status.text, _msg.text.replace("\n", " | ")])
			for i in 120:
				await get_tree().physics_frame
			walker_out.global_position = pekka.global_position + Vector3(2.0, 0.5, 0)
			beers = 0
			for i in 20:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("PUREMA pekka hint=", _hint.text)
			var m0 := money
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			print("PUREMA pekka healed=%s money %s -> %s msg=%s" % [not bitten, _eur(m0), _eur(money), _msg.text.replace("\n", " | ")])
			_on_bitten(Vector3.FORWARD)
			for i in 120:
				await get_tree().physics_frame
			walker_out.global_position = _koti_spawn() + Vector3(0, 0.5, 2.0)
			for i in 20:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("PUREMA home hint=", _hint.text)
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			print("PUREMA paivi healed=%s hurt=%s msg=%s" % [not bitten, walker_out.hurt, _msg.text.replace("\n", " | ")])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"lawnday":
			# Kasvu, kehu ja motkotus aamulla, varaosa Artolta ja korjaus kaljalla. Tallennus palautetaan.
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			_toggle_mount()
			lawn.lengths.fill(0.5)
			_lawn_praise = true
			_new_day(_koti_spawn(), false)
			print("DAY avg=%.2f money=%s objs=%d msg=%s" % [lawn.avg_len(), _eur(money), lawn.objects.size(), _msg.text.replace("\n", " | ")])
			mower_broken = true
			walker_out.global_position = arto.global_position + Vector3(1.5, 0.3, 0)
			for i in 10:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("ARTO hint=", _hint.text)
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			_test_talk(["varaosa"])  # Arto avaa keskustelun; varaosa ostetaan valinnalla
			print("ARTO part=%s money=%s" % [has_mower_part, _eur(money)])
			beers = 1
			walker_out.global_position = lawn.mower.global_position + Vector3(1.0, 0.3, 0)
			for i in 10:
				await get_tree().physics_frame
			await get_tree().process_frame
			print("FIX hint=", _hint.text)
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			print("FIX broken=%s part=%s beers=%d" % [mower_broken, has_mower_part, beers])
			_save_game()
			var cfg := ConfigFile.new()
			cfg.load(SAVE_PATH)
			var bytes: PackedByteArray = cfg.get_value("nurmikko", "pituudet", PackedByteArray())
			print("SAVE cells=%d first=%d" % [bytes.size(), bytes[0] if bytes.size() > 0 else -1])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
		"lawn", "police":
			# Nurmikko: kuva ylhäältä, sitten leikkuu eteenpäin (police: kaksi siiliä terän eteen).
			var saved := FileAccess.get_file_as_bytes(SAVE_PATH)
			_toggle_mount()
			walker_out.global_position = lawn.mower_park + Vector3(1.2, 0.5, 0.8)
			for i in 20:
				await get_tree().physics_frame
			print("LAWN avg=%.2f ratio=%.2f objs=%d hint=%s" % [lawn.avg_len(), lawn.cut_ratio(), lawn.objects.size(), _hint.text])
			_msg.text = ""
			var tc := Camera3D.new()
			add_child(tc)
			var c := Vector3(lawn.pivot.x, 0, lawn.pivot.y)
			c.y = Terrain.h(c.x, c.z)
			tc.global_position = c + Vector3(-9.0, 9.0, 12.0)
			tc.look_at(c, Vector3.UP)
			tc.current = true
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_top.png"))
			tc.queue_free()
			walker_out.activate_camera()
			if scene == "police":
				var sp: Vector3 = lawn.mower_park + Vector3(0, 0, -2.0)
				for o in lawn.objects.duplicate():
					if o.kind == "siili":
						lawn.remove_object(o)
				for k in 2:
					var n := Node3D.new()
					lawn.add_child(n)
					lawn.objects.append({"kind": "siili", "pos": Vector2(sp.x, sp.z - k * 1.5), "r": 0.16, "node": n})
			await get_tree().process_frame
			Input.action_press("interact")
			await get_tree().process_frame
			Input.action_release("interact")
			await get_tree().process_frame
			print("MOW start mowing=", mowing, " msg=", _msg.text.replace("\n", " | "))
			Input.action_press("forward")
			for i in 300:
				await get_tree().physics_frame
				if not mowing:
					break
			Input.action_release("forward")
			print("MOW after ratio=%.2f mowing=%s siilit=%d kivet=%d broken=%s police=%s msg=%s" % [lawn.cut_ratio(), mowing,
				lawn_siilit, lawn_kivet, mower_broken, is_instance_valid(police), _msg.text.replace("\n", " | ")])
			_msg.text = ""
			var tc2 := Camera3D.new()
			add_child(tc2)
			tc2.global_position = c + Vector3(-7.0, 10.0, 9.0)
			tc2.look_at(c, Vector3.UP)
			tc2.current = true
			for i in 5:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_cut.png"))
			tc2.queue_free()
			player.activate_camera()
			if scene == "police":
				for i in 1800:
					await get_tree().physics_frame
					if i % 120 == 0 and is_instance_valid(police):
						print("  police t=%d d=%.1f mode=%s alerted=%s" % [i / 60, police.global_position.distance_to(player.global_position),
							police.mode, police.alerted])
					if state != "ulkona":
						break
				print("POLICE d=%.1f status=%s state=%s" % [police.global_position.distance_to(player.global_position) if is_instance_valid(police) else -1.0,
					_status.text, state])
			if not saved.is_empty():
				FileAccess.open(SAVE_PATH, FileAccess.WRITE).store_buffer(saved)
	for i in 90:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


## Kotiviini autotallin saavissa: marjat (WINE_BERRIES l ämpäristä), hiiva ja sokeri. Tavallinen hiiva (kodin
## jääkaapista) käyttää WINE_DAYS.hiiva päivää, turbohiiva (kaupasta) WINE_DAYS.turbo. Sokeri kaupasta tai kodin
## keittiön kaapista (Päivi suuttuu aamulla). Valmis viini = viinibileet (onnellinen loppu) Pekan, Arton ja Sinikan
## kanssa; herätään jonkun heistä luota krapulassa ja viininteko lukittuu (lupaus: ei enää ikinä). Lupaus unohtuu
## WINE_LOCK_DAYS päivässä.
const WINE_BERRIES := 3

const WINE_DAYS := {"hiiva": 21, "turbo": 7, "korpi": 5}

var _vat_where := ""

func _use_yeast(kind: String) -> void:
	match kind:
		"korpi":
			has_korpihiiva = false
		"turbo":
			has_turbo = false
		_:
			has_yeast = false

func _mwine_start_ferment() -> void:
	var yeast: String = vat_mix.paapeli.hiiva
	vat_mix.paapeli = {"marjat": 0, "hiiva": "", "sokeri": false}
	mwine_start = day
	mwine_days = WINE_DAYS[yeast]
	mokki_int.set_wine("kay")
	tilat.first("paapelin_viini", 0.4)
	Sfx.play("water", -6.0, 0.7)
	if wine_locked:
		mokki_int.say("Etkö sää luvannu, ettei enää ikinä? ...No, laita vaan. Mää maistan ekana.")
	else:
		mokki_int.say("Kotiviiniä! Mää en nähny mitään. Mutta mää haluun lasin.")
	_save_game()
	_show_message("Liina päälle. Viini käy (%s): valmis %d päivän päästä." % [
		{"korpi": "korpihiiva", "turbo": "turbohiiva"}.get(yeast, "hiiva"), mwine_days], 4.0)

## Saavin sisältö tekstinä vihjeeseen: "marjat 2/3 l · hiiva ✔ · sokeri –".
func _vat_text(where: String) -> String:
	var m: Dictionary = vat_mix[where]
	return "marjat %d/%d l · %s · sokeri %s" % [m.marjat, WINE_BERRIES,
		("hiiva ✔" if m.hiiva == "hiiva" else "turbohiiva ✔" if m.hiiva == "turbo" else "korpihiiva ✔" if m.hiiva == "korpi" else "hiiva –"),
		"✔" if m.sokeri else "–"]

func _vat_full(where: String) -> bool:
	var m: Dictionary = vat_mix[where]
	return m.marjat >= WINE_BERRIES and m.hiiva != "" and m.sokeri

## Valikko saavilla: lisää yksi aines kerrallaan, kun kaikki on sisällä, aloita käyminen.
func _vat_menu(where: String) -> void:
	var m: Dictionary = vat_mix[where]
	var items: Array = []
	if m.marjat < WINE_BERRIES and _wine_berries() > 0:
		var n := mini(WINE_BERRIES - m.marjat, _wine_berries())
		items.append(["marjat", "Kaada marjoja saaviin (%d l, ämpärissä %d l)" % [n, _wine_berries()]])
	if m.hiiva == "":
		for y in ["korpi", "turbo", "hiiva"]:
			if {"korpi": has_korpihiiva, "turbo": has_turbo, "hiiva": has_yeast}[y]:
				items.append(["hiiva_" + y, "Murenna %s saaviin (%s)" % [{"korpi": "korpihiivaa", "turbo": "turbohiivaa", "hiiva": "hiivaa"}[y],
					{"korpi": "viisi päivää", "turbo": "viikko", "hiiva": "kolme viikkoa"}[y]]])
	if not m.sokeri and has_sugar:
		items.append(["sokeri", "Kaada sokeri saaviin"])
	if _vat_full(where):
		items.append(["kayma", "Liina päälle ja vesilukko kiinni: viini käymään"])
	if items.is_empty():
		_show_message("Saavissa: %s. Puuttuvia aineksia ei ole mukana." % _vat_text(where), 3.0)
		return
	items.append(["takaisin", "Takaisin"])
	_vat_where = where
	var w := _active_walker()
	w.controls_enabled = false
	_interior_busy(true)
	_menu_mode = "viini"
	_item_menu.open(items, "Viinisaavi · " + _vat_text(where))

func _on_vat_menu(id: String) -> void:
	_interior_busy(false)
	_active_walker().controls_enabled = true
	_menu_mode = "give"
	var where := _vat_where
	var m: Dictionary = vat_mix[where]
	match id:
		"marjat":
			var need: int = WINE_BERRIES - m.marjat
			for k in ["mustikka", "puolukka"]:
				var n: int = mini(need, bucket.get(k, 0))
				if n > 0:
					bucket[k] -= n
					if bucket[k] <= 0:
						bucket.erase(k)
					need -= n
					m.marjat += n
			Sfx.play("water", -8.0, 1.3)
			_show_message("Marjat saaviin. Saavissa: %s." % _vat_text(where), 2.5)
		"hiiva_korpi", "hiiva_turbo", "hiiva_hiiva":
			var y: String = id.substr(6)
			_use_yeast(y)
			m.hiiva = y
			Sfx.play("cloth", -8.0, 1.2)
			_show_message("Hiiva saaviin. Saavissa: %s." % _vat_text(where), 2.5)
		"sokeri":
			has_sugar = false
			m.sokeri = true
			Sfx.play("rattle", -10.0, 1.6)
			_show_message("Sokeri saaviin. Saavissa: %s." % _vat_text(where), 2.5)
		"kayma":
			_mwine_start_ferment()
			return
		_:
			return
	_save_game()

func _wine_berries() -> int:
	return bucket.get("puolukka", 0) + bucket.get("mustikka", 0)


const ShoreFishGame := preload("res://scripts/shore_fish_game.gd")





var has_koppa := false  # Karhu-koppa (kutosen pahvi) päässä löydetty


func _bucket_total() -> int:
	var t := 0
	for k in bucket:
		t += bucket[k]
	return t


## Santun vanha leikkuri mökin nurmikolla.
func _start_mowing(which: Node3D) -> void:
	mowing = true
	_mow_lawn = which
	walker_out.no_run = true
	walker_out.rotation.y = which.mower.rotation.y
	walker_out.global_position = which.mower.global_position + which.mower.global_transform.basis.z * Lawn.HEAD + Vector3(0, 0.3, 0)
	walker_out.velocity = Vector3.ZERO
	which.set_running(true)
	Sfx.play("pedal_creak", -4.0, 0.6)
	_show_message("Santun vanha leikkuri yskähti käyntiin! Varo kiviä.", 3.0)


## Leikkuri sammuu ja jää siihen, missä se on.
func _stop_mowing() -> void:
	if not mowing:
		return
	mowing = false
	walker_out.no_run = false
	_mow_lawn.set_running(false)


func _mow() -> void:
	var dt := get_process_delta_time()
	var ml: Node3D = _mow_lawn
	tilat.add("vasymys", -0.004 * dt)  # leikkurin työntäminen väsyttää
	tilat.add("nalka", -0.003 * dt)
	ml.push_mower(walker_out)
	if not ml.has_point(walker_out.global_position, 3.0):
		_stop_mowing()
		_show_message("Leikkuri jäi pihan reunalle.", 2.0)
		return
	var head: Vector2 = ml.head_pos()
	var hit: Dictionary = ml.hit_test(head)
	if not hit.is_empty():
		_mokki_lawn_hit(hit)
		if not mowing:
			return
	ml.cut(head, Lawn.BLADE_R)
	var ratio: float = ml.cut_ratio()
	if ratio >= LAWN_DONE:
		_stop_mowing()
		_hommat_complete("nurmi")
		return
	_hint.text = "Leikataan... %d %%   W/S/A/D ohjaa · [E] sammuta" % roundi(ratio * 100.0)
	if Input.is_action_just_pressed("interact"):
		_stop_mowing()


## Nurmikon leikkuu (lawn.gd): kaksi siiliä -> poliisi, kaksi kiveä -> leikkuri rikki (varaosa Artolta + kalja).
const LAWN_DONE := 0.9  # tämä osuus leikattuna = valmis

## Kivi Santun leikkurin terään: yskii, ja joka toisella kerralla sammuu (naru uudestaan).
func _mokki_lawn_hit(o: Dictionary) -> void:
	mokki_lawn.remove_object(o)
	Sfx.play("rattle_hard", 0.0, 0.8)
	mokki_lawn.cough()
	var n: int = hommat.progress.get("kivet", 0) + 1
	hommat.progress["kivet"] = n
	if n % 2 == 0:
		_stop_mowing()
		_show_message("KOLAHDUS! Kivi terään ja vanha leikkuri sammui. Vedä naru uudestaan (E).", 3.0)
	else:
		_show_message("KOLAHDUS! Kivi terään, leikkuri yskii.", 2.5)
	_santtu_line(["Kivistä varo, terä on ainut!", "Mun leikkuri! Se on vanhempi ku sää.", "Ei sitä noin ajeta!"].pick_random())



const FORAGE_KINDS := {
	"puolukka": {"weight": 0.35, "liters": 2, "color": Color(0.8, 0.08, 0.1)},
	"mustikka": {"weight": 0.3, "liters": 2, "color": Color(0.15, 0.2, 0.55)},
	"kantarelli": {"weight": 0.2, "liters": 1, "color": Color(0.95, 0.65, 0.1)},
	"herkkutatti": {"weight": 0.15, "liters": 1, "color": Color(0.5, 0.3, 0.15)},
}


## Kätkön paikka maailmassa (Vaalassa mopomatkan kehyksestä) ja asema, josta se on kerrottu.
func _cache_pos(town: String) -> Vector3:
	if town == "vaala":
		if mopo_trip == null or mopo_trip.vaala == null or mopo_trip.vaala.cache_pos == Vector3.INF:
			return Vector3.INF
		return mopo_trip.to_global(mopo_trip.vaala.cache_pos)
	return Vector3.INF

func _cache_station(town: String) -> Vector3:
	if town == "vaala":
		return mopo_trip.to_global(mopo_trip.vaala.station_back)
	return Vector3.INF

## Juopon kuvaus kätkön paikasta: ilmansuunta ja matka asemalta.
func _cache_where(town: String) -> String:
	var a := _cache_station(town)
	var b := _cache_pos(town)
	var d := Vector2(b.x - a.x, b.z - a.z)
	if town == "vaala":  # Vaalan kehys on pohjoinen ylös (mopomatka voi olla käännetty)
		var vl: Node3D = mopo_trip.vaala
		d = Vector2(vl.cache_pos.x - vl.station_back.x, vl.cache_pos.z - vl.station_back.z)
	var names := ["itään", "kaakkoon", "etelään", "lounaaseen", "länteen", "luoteeseen", "pohjoiseen", "koilliseen"]
	var way: String = names[posmod(roundi(d.angle() / (TAU / 8.0)), 8)]
	return "radan vartta %d metriä %s, vanhojen ratapölkkyjen alla on muovikassi" % [roundi(d.length() / 10.0) * 10, way]

func _take_cache(town: String) -> void:
	if asema_katkot.get(town, 0) != 1:
		return
	asema_katkot[town] = 2
	money += CACHE_MONEY
	reseptit += 1
	Sfx.play("win", -4.0)
	tilat.add("moraali", 0.2)
	tilat.first("asema_katko", 0.3)
	_show_message("Muovikassissa rypistynyt satanen! +%s €. Juoppo puhui totta.\nSatasen välissä on lääkärin resepti: kipulääkkeitä apteekista!" % _eur(CACHE_MONEY), 5.0)
	_save_game()

## Kartan kätkömerkit: [asema, paikka (Saloisissa maailman x/z, Vaalassa Vaalan kehyksen x/z)] kerrotuille kätköille.
func cache_markers() -> Array:
	var out := []
	if asema_katkot.get("vaala", 0) == 1 and mopo_trip != null and mopo_trip.vaala != null and mopo_trip.vaala.cache_pos != Vector3.INF:
		out.append(["vaala", Vector2(mopo_trip.vaala.cache_pos.x, mopo_trip.vaala.cache_pos.z)])
	return out

## Kodan FPS-minipeli (kota_minigame.gd) paikallisessa kohdassa local ja kierrossa rot_y. Pelaaja seisoo
## piilossa minipelin silmien alla; message kertoo lopuksi saaliin.
func _start_kota_game(game: Node3D, local: Vector3, rot_y: float, message: Callable, host: Node3D = null) -> void:
	var k: Node3D = host
	if k == mokki:
		mokki.santtu_stop()
	_minigame_prev = state
	state = "minigame"
	player.controls_enabled = false
	player.speed = 0.0
	game.kota = k
	game.position = local
	game.rotation.y = rot_y
	walker_out.global_position = k.to_global(game.transform * (game.eye * Vector3(1, 0, 1))) + Vector3(0, 0.3, 0)
	walker_out.rotation.y = k.global_rotation.y + rot_y + game.yaw_center + PI
	player.visible = false
	_hud.visible = false
	game.finished.connect(func() -> void:
		state = _minigame_prev
		player.visible = true
		player.activate_camera()
		player.controls_enabled = true
		_hud.visible = true
		if k == mokki:
			mokki.santtu_go_home()
		var msg: String = message.call()
		if msg != "":
			_show_message(msg, 3.0))
	k.add_child(game)

func _tell_story(custom: Array = [], done := Callable()) -> void:
	var k: Node3D = mokki
	var unheard := []
	for i in Kota.STORIES.size():
		if not tarinat_kuultu.has(i):
			unheard.append(i)
	var idx: int = unheard.pick_random() if not unheard.is_empty() else randi() % Kota.STORIES.size()
	var prev := state
	state = "cutscene"
	player.controls_enabled = false
	player.speed = 0.0
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.global_position = k.to_global(Vector3(0.2, 1.55, -2.3))
	cam.look_at(k.to_global(Vector3(0, 0.9, 1.2)), Vector3.UP)
	cam.current = true
	player.visible = false
	k.say("raimo", "")
	k.say("veikko", "")
	for line in (custom if not custom.is_empty() else Kota.STORIES[idx]):
		var who: String = line[0]
		var dur := clampf(1.5 + line[1].length() * 0.055, 2.5, 7.0)
		(k.raimo if who == "raimo" else k.veikko).play("Sitting_Talking", 0.2)
		_show_message("%s: %s" % ["Raimo" if who == "raimo" else "Veikko", line[1]], dur)
		var t := 0.0
		while t < dur:
			await get_tree().process_frame
			t += get_process_delta_time()
			if t > 0.4 and Input.is_action_just_pressed("interact"):
				break
		(k.raimo if who == "raimo" else k.veikko).play("Sitting_Idle", 0.3)
	cam.queue_free()
	_story_end_frame = Engine.get_process_frames()
	player.visible = true
	player.activate_camera()
	player.controls_enabled = true
	state = prev
	if not custom.is_empty():
		if done.is_valid():
			done.call()
		return
	var fresh := not tarinat_kuultu.has(idx)
	if fresh:
		tarinat_kuultu.append(idx)
		tilat.first("tarina_%d" % idx, 0.15)
		tilat.add("stressi", 0.15)
		_save_game()
	if tarinat_kuultu.size() >= Kota.STORIES.size() and fresh:
		_show_message("Olet kuullut kaikki kodan tarinat! Raimo: \"No sitten keksitään uusia.\"", 5.0)
	else:
		_show_message(("Uusi tarina kuultu! (%d/%d)" if fresh else "Tuttu tarina, mutta hyvä se on. (%d/%d)") % [
			tarinat_kuultu.size(), Kota.STORIES.size()], 3.0)



## Paikka, johon päivä alkaa ja jonne palataan: Paapelin mökin kuisti (rakennetaan tarvittaessa).
func _koti_spawn() -> Vector3:
	mokki.ensure_built()
	return mokki.porch_pos(0.9) - Vector3(0, 0.3, 0)


func _on_paid(total: float) -> void:
	money -= total


func _on_busted() -> void:
	_show_message("Kauppias huomasi sinut!", 3.0)


## Ovet kohteittain (Vaalassa _kolmio_vaala_setup täyttää listan).
func _kolmio_door_list(site: String) -> Array:
	return _kolmio_doors.get(site, [])


const Villager := preload("res://scripts/villager.gd")

