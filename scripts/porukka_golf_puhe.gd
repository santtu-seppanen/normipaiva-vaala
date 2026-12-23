extends RefCounted
## Golfporukan pelaajat: ulkonäkö, taso ja repliikit (golf_game.gd). Joni lyö pitkälle ja välillä metsään, Esa lyhyesti ja
## suoraan, Kalle voimalla, isäntä varman päälle.
##
## taso: suunta = osumavirheen hajonta (-1..1, + = oikealle), voima = voiman suhteellinen hajonta, kaarre = todennäköisyys
## rajuun slaissiin raudalla, katto = suurin voima. jutut: avaus, hyva, huono, vesi, putti, reika ja muut_* (toisen lyönnille,
## %s = lyöjän nimi).

const Looks := preload("res://scripts/looks.gd")

const TASOT := {
	"joni": {"suunta": 0.34, "voima": 0.055, "kaarre": 0.16, "katto": 1.0},
	"esa": {"suunta": 0.13, "voima": 0.05, "kaarre": 0.0, "katto": 0.8},
	"kalle": {"suunta": 0.42, "voima": 0.10, "kaarre": 0.1, "katto": 1.0},
	"isanta": {"suunta": 0.24, "voima": 0.07, "kaarre": 0.0, "katto": 0.72},
	"santtu": {"suunta": 0.2, "voima": 0.05, "kaarre": 0.05, "katto": 1.0},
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
	"santtu": {},
}

const NIMET := {"joni": "Joni", "esa": "Esa", "kalle": "Kalle", "isanta": "Isäntä", "santtu": "Santtu"}

const KERRONTA := {"vayla": {
	0: "Kesanto. Suora ja lyhyt. Esa on niittänyt, Joni on nimennyt.",
	1: "Lammen yli. Yli pääsee tai sitten ei.",
	2: "Navetan nurkka. Lehmät katsovat. Mutka vasemmalle, griini navetan takana.",
}}


static func looks(id: String) -> Dictionary:
	match id:
		"joni":
			return Looks.JONI
		"esa":
			return Looks.ESA
		"kalle":
			return Looks.KALLE
		"isanta":
			return Looks.KAISUA_ISANTA
	return Looks.SANTTU


static func pelaaja(id: String) -> Dictionary:
	return {"id": id, "nimi": NIMET[id], "look": looks(id), "ihminen": id == "santtu", "taso": TASOT[id], "jutut": JUTUT[id]}
