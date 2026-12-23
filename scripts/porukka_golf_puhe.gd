extends RefCounted
## Golfporukan pelaajat: ulkonäkö, taso ja repliikit (golf_game.gd). Joni lyö pitkälle ja välillä metsään, Esa lyhyesti ja
## suoraan, Kalle voimalla, isäntä varman päälle.
##
## taso: suunta = osumavirheen hajonta (-1..1, + = oikealle), voima = voiman suhteellinen hajonta, kaarre = todennäköisyys
## rajuun slaissiin raudalla, katto = suurin voima, putti = hajonnan kerroin griinillä. jutut: avaus, hyva, huono, vesi, putti, reika ja muut_* (toisen lyönnille,
## %s = lyöjän nimi).

const Looks := preload("res://scripts/looks.gd")

const TASOT := {
	"joni": {"suunta": 0.40, "voima": 0.075, "kaarre": 0.2, "katto": 1.0, "putti": 1.6},
	"esa": {"suunta": 0.15, "voima": 0.05, "putti": 1.3, "kaarre": 0.0, "katto": 0.9},
	"kalle": {"suunta": 0.42, "voima": 0.10, "kaarre": 0.1, "katto": 1.0},
	"isanta": {"suunta": 0.24, "voima": 0.07, "kaarre": 0.0, "katto": 0.72},
	"santtu": {"suunta": 0.3, "voima": 0.09, "kaarre": 0.08, "katto": 0.9},
	"pelaaja": {"suunta": 0.2, "voima": 0.05, "kaarre": 0.05, "katto": 1.0},
}

const JUTUT := {
	"joni": {
		"avaus": ["Katsokaa nyt. Tää lähtee.", "Tasoitus 26. Se on lupaus eikä uhka.", "Pää alhaalla. Pää alhaalla. Pää alhaalla."],
		"hyva": ["Noin! Kirjoittakaa muistiin.", "Tuo oli kuin telkkarista.", "Se tuntui hyvältä jo ennen osumaa."],
		"huono": ["Tuuli otti. Kaikki näki, että tuuli otti.", "Pallossa oli vika.", "Tuo on oikeastaan hyvä paikka."],
		"vesi": ["Se kelluu vielä. Ei kellu.", "Kolmen markan pallo. Nyt se on lammen."],
		"putti": ["Vähän vajaaksi. Tahallaan.", "Griini vie vasemmalle. Tai minä vien."],
		"reika": ["Kolahti! Kuulitteko, kahvipurkki kolahti!", "Merkkaa Esa. Merkkaa isolla."],
		"muut_hyva": ["Ei paha, %s. Ei paha ollenkaan.", "%s! Mistä sinä tuon opit?"],
		"muut_huono": ["Sattuu, %s. Minulle sattuu koko ajan.", "Seuraava on aina parempi. Paitsi minulla."],
		"muut_vesi": ["Lampi ottaa omansa.", "Siellä on jo minun seitsemän palloa."],
		"muut_reika": ["Hyvä, %s! Kättä päälle."],
	},
	"esa": {
		"avaus": ["Tuuli tulee suolta.", "Lyhyt riittää."],
		"hyva": ["Meni.", "Siinä se on.", "Riittää."],
		"huono": ["Ohi.", "Tunnetaan maasto nyt siltäkin puolelta."],
		"vesi": ["Hauet saa ihmetellä."],
		"putti": ["Kallistaa.", "Vielä yksi."],
		"reika": ["Pohjassa.", "Purkissa."],
		"muut_hyva": ["Suora.", "Hyvä jälki."],
		"muut_huono": ["Näin, mihin se meni. Kolmas kuusi vasemmalta.", "Risu katkesi. Löytyy."],
		"muut_vesi": ["Ahven otti."],
		"muut_reika": ["Hyvin."],
	},
	"kalle": {
		"avaus": ["No niin, isä. Siis poika. Väistäkää.", "Tätä lyödään kuin halkoa. Onko oikein?"],
		"hyva": ["Perkele, sehän lensi!", "Halko halkesi!"],
		"huono": ["Kirves ois ollu tarkempi.", "No jo on pieni pallo."],
		"vesi": ["Loiskis. Se oli komea loiskis."],
		"putti": ["Hiljaa, hiljaa… liian hiljaa."],
		"reika": ["Purkissa! Kahvit!"],
		"muut_hyva": ["Kelpo mäjäys, %s!"],
		"muut_huono": ["Tuo jäi kyllä syksyn hirville."],
		"muut_vesi": ["Kuka hakee?"],
		"muut_reika": ["Hyvä, %s!"],
	},
	"isanta": {
		"avaus": ["Kesannolla ei ennen kävelty kepin kanssa.", "Lypsylle pitää ehtiä."],
		"hyva": ["No sinnehän se.", "Suoraan kuin kynnös."],
		"huono": ["Traktorilla ois jo perillä.", "Niitän tuonkin kohdan."],
		"vesi": ["Tuo lampi on minun. Pallokin on nyt."],
		"putti": ["Emäntä puttaa paremmin."],
		"reika": ["Siinä. Montako vielä?"],
		"muut_hyva": ["Hyvä on."],
		"muut_huono": ["Ei heinään! Ei heinään!"],
		"muut_vesi": ["Älä huoli. Siellä on kuokkakin."],
		"muut_reika": ["No hyvä."],
	},
	"santtu": {
		"avaus": ["Paapelissa ei oo golfattu sitten isän. Isäki kyllä heitti kivillä.", "Jos tää osuu mökkiin, se on Joni joka maksaa."],
		"hyva": ["Kattokaa ny!", "Viinillä lasketaan, tuo oli täyskäymiä."],
		"huono": ["Maila on väärinpäin. Onko maila väärinpäin?", "No ei tuo ois kaljalla paremmin menny. Tai ois."],
		"vesi": ["Se meni saunomaan."],
		"putti": ["Kieli keskellä suuta. Ja purkki keskellä peltoa."],
		"reika": ["Sinne upposi! Kuohuviiniä!"],
		"muut_hyva": ["Vai niin sitä ollaan, %s."],
		"muut_huono": ["Nyt lähti naapuriin asti."],
		"muut_vesi": ["Pohjassa. Niin on minunkin perämoottori."],
		"muut_reika": ["Maljat, %s!"],
	},
	"pelaaja": {},
}

const NIMET := {"joni": "Joni", "esa": "Esa", "kalle": "Kalle", "isanta": "Isäntä", "santtu": "Santtu", "pelaaja": "Sinä"}

const KERRONTA := {"vayla": {
	0: "Kesanto. Suora ja lyhyt. Esa on niittänyt, Joni on nimennyt.",
	1: "Lammen yli. Yli pääsee tai sitten ei.",
	2: "Navetan nurkka. Lehmät katsovat. Mutka vasemmalle, griini navetan takana.",
}}


## "pelaaja" on Sinä; Santtu on Paapelin Santtu.
static func looks(id: String) -> Dictionary:
	match id:
		"joni":
			return Looks.JONI
		"esa":
			return Looks.ESA
		"kalle":
			return preload("res://scripts/korpikeittaja.gd").KALLE
		"isanta":
			return preload("res://scripts/maatila_paikka.gd").kaisua().isanta_look
		"santtu":
			return preload("res://scripts/mokki.gd").SANTTU_LOOK
	return Looks.player()


static func pelaaja(id: String) -> Dictionary:
	return {"id": id, "nimi": NIMET[id], "look": looks(id), "ihminen": id == "pelaaja", "taso": TASOT[id], "jutut": JUTUT[id]}
