extends RefCounted
## Maatilan paikka (kaisua.gd): pellot, maasto, pihan rakennukset ja koneiden kotipaikat, isäntä, naapuri, apumies,
## tekstit, sade ja tallennusosio. Pelissä yksi tila: Kaisua mökillä (Kaisuantie 38, mökin paikallinen kehys); Altaan
## tila (Altaantie, kylän maailmakehys) poistui kylän mukana. Kehys on tilan solmun kehys: solmu on mökin
## lapsi origossa.
##
## Paikat [Vector3, yaw]: yaw = rotation.y, rakennuksen etusivu -Z (konevajan avoin sivu, ladon ovet), kuivurin
## suppilo +X.

const Mokki := preload("res://scripts/mokki.gd")

var id := "kaisua"
var section := "kaisua"  # tallennusosio (kaisua_tila.gd)
## Pellot: [{"id", "name", "kind" ("heina" | "vilja"), "start" (aloitustila, kaisua_tila.gd)}].
var fields: Array = []
## Peltojen monikulmiot kehyksessä samassa järjestyksessä; tyhjä = mökin karttadatasta OSM-tunnisteella.
var field_polys: Array = []
## Maaston pinta (x, z) -> y kehyksessä; sama kolmiointi kuin maastoverkossa (pellon pinta ja kasvusto osuvat maahan).
var height: Callable
var grid_step := 2.0  # maastoverkon kärkipisteväli
var grid_origin := Vector2.ZERO  # kärkipisteet grid_origin + (i, j) * grid_step
var diag_main := true  # kolmion lävistäjä (0,0)-(1,1) (mökki); false = (1,0)-(0,1) (terrain.gd, ei enää käytössä)
var yard := Vector3.ZERO  # pihan keskipiste (kivikasat lähimpään pellon kulmaan tästä)
var yard_circles: Array = []  # sora: [[Vector2 keskipiste, säde]]
## Päärakennus: {"poly": PackedVector2Array (4 kulmaa), "ridge": harjakorkeus, "door": Vector3 kuistin kohta}.
var house := {}
var house_door := Vector3.ZERO
var konevaja: Array = []
var lato: Array = []
var kuivuri: Array = []
var diesel: Array = []
var sign: Array = []
var sign_text := "KAISUA"
var sign_sub := "Kaisuantie 38"
var isanta: Array = []
var isanta_name := "Kaisuan isäntä"
var isanta_look := {}
var emanta_name := "Emäntä"  # heinätalkoiden kohtaus (cutscene.gd maatila_talkoot)
var emanta_look := {}
var home := {}  # kone -> [Vector3, yaw]
## Paalikauppa: {"pos": [Vector3, yaw], "drop": Vector3, "look": {}, "name": "Raija"}; tyhjä = ei paalikauppaa.
var naapuri := {}
## Apumies: {"name", "look", "start", "stop", "done", "fuel_out", "none"}; tekstit muodossa "%s" = pellon nimi.
## "away" = mökin Santtu piiloon ajon ajaksi (kaisua.gd helper_changed).
var helper := {}
var texts := {}  # "hello" (ensimmäinen juttelu), "intro" (viesti), "raining" (isännän repliikki sateella)
## Pimeä keikka (#163): pelto, jonka heinät ajetaan ilman kuittia (nimi fields-listasta; "" = ei keikkaa).
var pimea_pelto := ""
var legends := {}  # työ -> legendaarinen hetki (endings.gd)
var rain_offset := 0  # sadepäivien siemen: eri tiloilla eri päivät
var rain_radius := 1500.0  # sade näkyy, kun kamera on näin lähellä pihaa


## Kaisuan tila mökillä (mökin paikallinen kehys).
static func kaisua() -> RefCounted:
	var s: RefCounted = (load("res://scripts/maatila_paikka.gd") as GDScript).new()
	s.id = "kaisua"
	s.section = "kaisua"
	s.fields = [
		{"id": "1074444652", "name": "Kotipelto", "kind": "heina", "start": 3},
		{"id": "1074444653", "name": "Tienvarsipelto", "kind": "vilja", "start": 15},
		{"id": "1074444678", "name": "Isopelto", "kind": "vilja", "start": 10},
		{"id": "1074444679", "name": "Ojanvarsi", "kind": "heina", "start": 2},
	]
	s.height = Callable(Mokki, "mesh_h")
	s.grid_step = 2.0
	s.grid_origin = Vector2.ZERO
	s.diag_main = true
	s.yard = Vector3(-213.0, 0, 121.0)
	for y in Mokki.KAISUA_YARD:
		s.yard_circles.append([y[0], y[1]])
	s.house_door = Vector3(-207.5, 0, 110.2)  # pirtin ovi pihan puolella (OSM-talo 1074444651); kuisti tähän
	for bd in Mokki.map_data().buildings:
		if bd.id == Mokki.KAISUA_HOUSE:
			var ridge := 7.6
			if FileAccess.file_exists(Mokki.HEIGHTS_PATH):
				var hj: Variant = JSON.parse_string(FileAccess.get_file_as_string(Mokki.HEIGHTS_PATH))
				if hj is Dictionary:
					ridge = float((hj as Dictionary).get("height", {}).get(Mokki.KAISUA_HOUSE, ridge))
			s.house = {"poly": bd.poly, "ridge": ridge}
	s.konevaja = [Vector3(-192.5, 0, 126.0), PI / 2.0]  # avoin sivu länteen
	s.lato = [Vector3(-214.0, 0, 141.8), 0.0]  # ovet pohjoiseen pihalle
	s.kuivuri = [Vector3(-237.0, 0, 125.0), 0.0]  # suppilo itään pihalle
	s.diesel = [Vector3(-199.0, 0, 113.0), 0.0]  # polttoainesäiliö konevajan pohjoispäässä
	s.sign = [Vector3(-233.5, 0, 98.5), PI * 0.1]
	s.isanta = [Vector3(-207.0, 0, 117.5), PI / 2.0]
	s.isanta_look = {"kuka": "isanta_kaisua",  # kasvot (ilmeet.gd): puhuu lähikuvissa (cutscene.gd maatila_sato, maatila_kylvot)
		"shirt": Color(0.22, 0.32, 0.24), "tuck": true, "flannel": true, "pants": Color(0.2, 0.24, 0.32), "workwear": true,
		"suspenders": true, "shoes": Color(0.1, 0.1, 0.09), "shoe": "kumisaapas", "hair": "Hair_Buzzed",
		"old": true, "hair_color": Color(0.62, 0.6, 0.56), "beard": true, "parta": "taysi", "height": 1.84, "skin": Color(1.0, 0.88, 0.8),
		"belly": 0.8, "bulk": 0.35, "shoulders": 0.3, "shine": 0.3,
	}
	s.emanta_name = "Kaisuan emäntä"
	s.emanta_look = {"kuka": "emanta_kaisua",
		"model": "female", "shirt": Color(0.42, 0.13, 0.17), "pants": Color(0.25, 0.3, 0.42), "shoes": Color(0.1, 0.1, 0.09),  # viininpunainen: beige sulautui ihoon (V-893)
		"shoe": "kumisaapas", "hair": "Hair_Buns", "hair_color": Color(0.7, 0.68, 0.66), "height": 1.63, "skin": Color(1.0, 0.9, 0.86), "shine": 0.4,
		"old": true, "belly": 0.4, "bulk": 0.2,
	}
	s.home = {
		"traktori": [Vector3(-207.0, 0, 125.0), PI / 2.0],
		"puimuri": [Vector3(-226.0, 0, 108.0), PI * 0.15],
		"niittokone": [Vector3(-197.5, 0, 131.8), PI / 2.0],
		# Karhotin (6 m) ja äes (4,5 m) eivät mahdu vajan 2,8 m:n tolppaväleihin: ne ovat kokonaan tolppien edessä (V-650).
		"karhotin": [Vector3(-200.0, 0, 125.2), PI / 2.0],
		"aes": [Vector3(-198.8, 0, 119.6), PI / 2.0],
		"aura": [Vector3(-199.0, 0, 141.0), PI / 2.0],  # ladon seinään 10 m: traktori mahtuu eteen suoraan (V-747)
		"kylvokone": [Vector3(-203.5, 0, 136.5), PI / 2.0],
		"paalain": [Vector3(-226.0, 0, 134.0), PI / 2.0],
		"perakarry": [Vector3(-229.0, 0, 116.5), PI / 2.0],
	}
	# Paalikauppa: naapurin talo tien pohjoispuolella (OSM 1074444650), paalipaikka vajan länsipuolen niityllä.
	s.naapuri = {"pos": [Vector3(-181.0, 0, 9.0), PI * 0.6], "drop": Vector3(-184.0, 0, 13.0), "name": "Raija",
		"look": {"shirt": Color(0.62, 0.25, 0.3), "pants": Color(0.22, 0.24, 0.3), "shoes": Color(0.1, 0.1, 0.09),
			"shoe": "kumisaapas", "hair": "Hair_Long", "hair_color": Color(0.55, 0.42, 0.3), "height": 1.62,
			"skin": Color(0.97, 0.84, 0.76), "model": "female"}}
	s.helper = {"name": "Santtu", "look": Mokki.SANTTU_LOOK, "away": true,
		"start": "Santtu polkaisi mökiltä (%d mk): – Mää ajan %s, sää voit vaikka kerätä kiviä.",
		"stop": "Santtu: – No jätetään kesken. Mää meen mökille.",
		"done": "Santtu soitti: – %s ajettu! Mää lähin mökille.",
		"fuel_out": "Santtu soitti: – Diesel loppu kesken, traktori jäi pellolle (%s).",
		"none": "Santtu: – Ei tässä oo mitään ajettavaa."}
	s.texts = {
		"hello": "No terve! Santun mökiltä? Traktori on konevajan edessä ja koneet vajassa. Kotipelto on niittokunnossa ja Tienvarsipelto puintikypsä. Maksan joka hommasta, ja emäntä laittaa talkooruoat.",
		"intro": "Kaisuan hommat: traktorilla (%s) niittokone, karhotin, paalain, äes, kylvökone ja viljakärry konevajan suulta (%s kytkee peruuttamalla). Puimuri on talon vieressä.",
		# Legendaarinen hetki "sato" (cutscene.gd maatila_sato): kutsu, kohtauksen repliikit ja muistelut seuraavina päivinä.
		"sato_kutsu": "Viimeiset jyvät kuivurissa! Tuu kuivurille, ku kerkiät. Katotaan, mitä siitä tuli.",
		"sato_viesti": "Isäntä kutsuu kuivurille: juttele hänen kanssaan.",
		"sato_valinta": "Mennään kattomaan jyviä!",
		"sato_toisto": ["No, kuivaa on taas. Ei ihan niinku ensimmäinen, mutta menee.",
			"Kolmas kuivurillinen sun käsistä. Emäntä alkaa epäillä, että sää asut täällä.",
			"Myllyltä kyseltiin jo, kuka meillä on renkinä. Sanoin, että ei kuulu teille."],
		# Heinätalkoot (cutscene.gd maatila_talkoot): pöytä pihalle, emäntä nostaa lihakeiton, isäntä nostaa kaljan.
		"heina_kutsu": "Paalit latossa! Emäntä kattaa pöydän pihalle. Tuu syömään, ku kerkiät.",
		"heina_viesti": "Emäntä kattaa talkoopöydän pihalle: juttele isännän kanssa.",
		"heina_valinta": "Mennään syömään!",
		"heina": ["Lihakeittoa, ruisleipää ja voita. Ottakaa, ku on lämmintä!",
			"Talkoomiehelle! Ilman sua ois heinät vieläki pellolla.", "Kippis! Saunakaljat on ansaittu."],
		"heina_muisto": ["Emäntä kysy, tuutko taas syömään. Sille kelpaa semmonen, joka syö kaks lautasellista.",
			"Lato on täynnä ku joulupöytä. Lehmät kiittää talvella, vaikkei ne sitä tiedä.",
			"Raija kävi kattomassa latoa ja sano, ettei oo nähny yhtä suoria paalipinoja."],
		"heina_toisto": ["Lato täyttyy taas. Emäntä keittää keiton, istu pirtissä.",
			"Taas heinät latossa. Näillä paaleilla ruokitaan puoli Neittävää.",
			"Sää teet heinät nopeemmin ku minä nuorena. Älä kerro kellekään."],
		# Kylvöt (cutscene.gd maatila_kylvot): pellon laidalla, isäntä murentaa multaa, rivit horisonttiin.
		"kylvo_kutsu": "Kylvetty! Tuu pellon laidalle, ku kerkiät. Katotaan rivejä.",
		"kylvo_viesti": "Isäntä haluaa katsoa rivejä pellon laidalta: juttele hänen kanssaan.",
		"kylvo_valinta": "Mennään kattomaan rivejä!",
		"kylvo": ["Multa on lämmintä. Kahen viikon päästä tässä on oras.",
			"Suorat ku viivottimella. Isävainaa veti hevosella vinompaa.", "Ens kesänä nähdään. Saunakaljat on ansaittu."],
		"kylvo_muisto": ["Kävin aamulla pellolla. Vielä ei näy mitään, mutta tuoksuu jo kasvulta.",
			"Naapuri ajo ohi ja hidasti. Rivit näkyy tielle asti.",
			"Ens kesänä, ku ohra on polvenkorkuista, muistellaan, kuka sen kylvi."],
		"kylvo_toisto": ["Taas kylvetty. Rivit on vähän kaarevammat ku viimeksi, mutta ei se ohraa haittaa.",
			"Kylvökone tuntee jo sun käden. Se pyörii itekseen.",
			"Kevättyöt valmiina taas. Saisit omankin pellon, jos rupeaisit."],
		"sato": ["Kuivaa ku korppu. Kuustoista prosenttia, ei tippaakaan yli.",
			"Isävainaa ois sanonu, että nyt on ohraa.", "Saunakaljat on ansaittu. Emäntä keittää lihakeiton."],
		"sato_muisto": ["Vieläki on sen ohran haju sieraimissa. Emäntä sanoo, että haisen leivältä.",
			"Naapurin Raija kysy, kuka meillä puimuria ajo. Sanoin, että renki, mutta semmonen renki, ettei ennen nähty.",
			"Myllyltä soitettiin: sanovat, että Kaisuan ohra oli tänä vuonna pitäjän parasta. Arvaa, kenen ansiosta."],
	}
	# Luku 2 Kaisua (#163): portti ennen Santun vinkkiä, isännän ja emännän aikuisen elämän malli, talkooruoan kysymys,
	# pimeä keikka ja vanteet tynnyrisaunaan (kaisua.gd talk_*, main.gd _emanta_*).
	s.texts.merge({
		"portti": "Santun mökiltä? Santtu sano, että sää teet ensin sen pihahommat. Ku Santtu sanoo, että sää kelpaat, tuu takasin.",
		"portti_kone": "Kaisuan isännän %s. Juttele ensin isännän kanssa.",
		# Isännän elämänohjeet (kerran päivässä tervehdyksenä, järjestyksessä): aikuisen elämän malli.
		"elama": [
			"Velat maksetaan ensin, sitte vasta kalja. Niin isävainaa opetti, ja hyvin on menny.",
			"Tilaa ei pidetä pystyssä yhellä hyvällä päivällä. Joka aamu navettaan, satoi tai paisto.",
			"Emäntä sano mulle nelijäkymmentä vuotta sitte: sano mitä teet ja tee mitä sanot. Siinä se on koko viisaus.",
			"Huonon päivän jälkeen nukutaan, ei juoda. Aamulla näyttää ihan erilaiselta.",
			"Ku on perhe, ei kysytä, mitä huvittaa, vaan mitä pitää tehä. Sitte vasta huvitus, jos aikaa jää.",
			"Kone hoidetaan ennen ku se hajoaa. Sama on ihmisten kans.",
		],
		# Emännän repliikit talkooruoalla (järjestyksessä, kysymyksen jälkeen).
		"emanta_elama": [
			"Syö nyt. Tyhjällä vatsalla ei ajatella mitään järkevää.",
			"Riita sovitaan ennen ku mennään nukkumaan. Me ollaan isännän kanssa pärjätty niin nelijäkymmentä vuotta.",
			"Raha on tärkee, mutta ei se kuuntele, ku sulla on paha olla. Ihminen kuuntelee.",
			"Isäntä ei sano sitä ääneen, mutta se tykkää susta. Se laittaa aamulla kahvia kahelle mukilliselle.",
		],
		"emanta_kysyy": "Sää oot Santun mökillä, vai? Onko sulla perhettä jossain? Ku sää näytät siltä, että sulla on joku ikävä.",
		"emanta_totuus_valinta": "Kerro totuus: vaimo heitti mut ulos pelin takia.",
		"emanta_valhe_valinta": "Valehtele: oon leski.",
		"emanta_totuus": "No voi hyvänen aika. Mutta rehellinen sää oot, ja se on enemmän ku monella. Ei se vielä mitään ratkase, mutta siitä se alkaa. Ota lisää keittoa.",
		"emanta_valhe": "Voi raukkaa... Ottakaa tästä. Ei kenenkään pitäis yksin olla. Ja syökää, syökää.",
		"emanta_valhe_raha": 10.0,
		# Pimeä keikka: isäntä tarjoaa kerran heinäketjun jälkeen pellon, joka on oikeasti naapurin.
		"pimea_tarjous": "Kuule. Ojanvarsi on oikeesti Heikkisen pelto, mää oon vaan ajanu sen. Heikkinen maksaa käteen, ei kuittia, ei verottajaa. Aja sen heinät, niin maksan sulle tuplat. Mitäs sanot?",
		"pimea_kenen": "Heikkisen",
		"pimea_ota_valinta": "Otan. Tuplat käteen.",
		"pimea_ei_valinta": "En ota pimeitä.",
		"pimea_ota": "Hyvä. Ojanvarren heinät, niitto latoon asti. Ja tästä ei puhuta kellekään, ei edes emännälle.",
		"pimea_ei": "No hyvä. Mää kysyin vaan. Kuitti on kuitti, ja sillä pärjää kauemmin.",
		"pimea_muistutus": "Se Heikkisen juttu: tuplat käteen, ei kuittia.",
		"pimea_tehty": "Ojanvarren heinät latossa. Isäntä työnsi setelit kouraan pirtin nurkalla: %s mk ilman kuittia.",
		# Vanteet tynnyrisaunaan (luku 3): luku 2 tehty.
		"vanteet": "Kuule, Santtu kyseli vanteita siihen laavun tynnyrisaunaan. Konevajan perällä on vanhat tynnyrinvanteet, ota ne. Sää oot ne ansainnu.",
		"vanteet_valinta": "Otan vanteet.",
		"vanteet_annettu": "Tässä. Ja kato, että sauna tulee kuntoon. Tuun ite ensimmäisiin löylyihin.",
	})
	s.pimea_pelto = "Ojanvarsi"
	s.legends = {"latoon": "kaisuan_heinatalkoot", "kuivuri": "kaisuan_sato", "kylvo": "kaisuan_kylvot"}
	s.rain_offset = 0
	s.rain_radius = 1500.0
	return s
