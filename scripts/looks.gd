extends RefCounted
## Hahmojen ulkonäöt character.gd:lle ja yhteiset apurit.

const Lukko := preload("res://scripts/lukko.gd")
const Character := preload("res://scripts/character.gd")
const B := preload("res://scripts/build.gd")
const MpfbRig := preload("res://scripts/mpfb_rig.gd")
const MpfbParta := preload("res://scripts/mpfb_parta.gd")
const PATSAS_METALLI := 0.4  # patsaiden pronssi (pronssiksi, vaala_patsaat.gd bronze_mat)
const PATSAS_KARHEUS := 0.58
const Pose := preload("res://scripts/pose.gd")
const Hatut := preload("res://scripts/hatut.gd")
const Rannekello := preload("res://scripts/rannekello.gd")
const Mekko := preload("res://scripts/mekko.gd")
const Asu := preload("res://scripts/asu.gd")

## Pelaaja: 90-luvun tuulipuku (sininen, kolme valkoista raitaa) ja kaljamaha superhero-lihasten tilalla.
const PLAYER := {
	"kuka": "pelaaja",  # päähahmo: kasvot, joilla on ilmeet ja puhuva suu (character.gd _kasvot, docs/ilmeet.md)
	"shirt": Color(0.1, 0.25, 0.6), "pants": Color(0.1, 0.25, 0.6), "shoes": Color(0.9, 0.9, 0.88),
	"shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.22, 0.15, 0.1), "shine": 0.85, "height": 1.8,
	"tracksuit": {"a": Color(0.1, 0.25, 0.6), "b": Color(0.07, 0.1, 0.3)},
	"stripes": true, "stripe_color": Color(0.96, 0.96, 0.98), "triple_stripe": true,
	"belly": 0.75, "sag": 1.0, "bulk": 0.1, "shoulders": -0.55,
}
## Pelaajan asut (vaatekaappi kotona ja Paapelin makuuhuoneessa, main.gd tallentaa valinnan): tuulipuku ja
## Karhu-lippis on oletus. Hiihtohaalari ostetaan kirppikseltä Railin vaatetangosta (main.gd has_haalari). Nahkaliivin antaa Pentti kiertueen
## jälkeen (main.gd has_liivi, rikos/pentti.gd _kiertue_aamu). Kaikissa vaaleat hiukset, pukinparta, kello, rannekoru ja tatuointi vasemmassa olkavarressa.
const OUTFITS := {
	"tuulipuku": {"name": "Tuulipuku ja Karhu-lippis"},
	"farkut": {"name": "Verkkopaita, henkselit ja työhousut"},
	"tyovaatteet": {"name": "Työvaatteet ja Karjala-lippis"},
	"hiihtohaalari": {"name": "Hiihtohaalari ja otsapanta"},
	"nahkaliivi": {"name": "Nahkaliivi ja farkut"},
}
const PLAYER_HAIR := Color(0.82, 0.66, 0.4)
const HAALARI_PINK := Color(0.95, 0.1, 0.5)
static var outfit := "tuulipuku"
## Pelaajan päähine lippiksen tilalle (kodin vaatekaappi): "" = asun oma lippis, "stetson" = cowboyhattu,
## "koppa" = Karhu-kutosen pahvikoppa (ensimmäisestä kaupasta ostetusta kutosesta).
static var hat := ""
## Pelaajan kumisaappaat (#274, main.gd _set_boots): "" = asun omat kengät, "jalassa" = kumisaappaat jalassa (yksi pari,
## joka odottaa mökin matolla, kumisaappaat.gd). Hiihtohaalarissa pidetään aina kuukengät.
static var boots := ""


## Pelaajan ulkonäkö valitussa asussa (Looks.make lisää asusteet, add_cap lippiksen asun mukaan).
static func player(which := "") -> Dictionary:
	var o := which if which != "" else outfit
	var look: Dictionary = PLAYER.duplicate(true)
	look.merge({"player": true, "outfit": o, "hair_color": PLAYER_HAIR, "skin": Color(1.0, 0.92, 0.84), "tattoo": true,
		"cap": "karhu", "bare_skin": Color(0.95, 0.75, 0.6)}, true)
	match o:
		"nahkaliivi":
			# Kuten Pentti (PENTTI): avonainen ruskea nahkaliivi paljaan karvaisen rinnan päällä, paljaat käsivarret, farkut
			# kuviovyöllä ja kultasoljella, cowboybootsit. Ei Pentin viiksiä eikä koruja: pelaaja pysyy omana itsenään.
			for k in ["tracksuit", "stripe_color"]:
				look.erase(k)
			look.merge({"shirt": Color(0.37, 0.205, 0.09), "shine": 0.6, "sleeve_x": 0.18, "vest_open": true, "chest_hair": true,
				"body_hair": Color(0.55, 0.42, 0.25), "pants": Color(0.125, 0.17, 0.27), "jeans": true, "belt_y": 0.99,
				"belt_col": Color(0.3, 0.16, 0.07), "pants_puff": 0.016, "shoes": Color(0.34, 0.18, 0.075), "shoe": "saapas", "asu": "pentti",
				"stripes": false, "cap": ""}, true)
		"farkut":
			for k in ["tracksuit", "stripe_color"]:
				look.erase(k)
			# Rähjäinen maamies kuten Uuno kyntämässä (viitekuva): rispaantunut valkoinen verkkopaita isoine repeämineen,
			# ruskeat henkselit, tummat kuluneet työhousut, tuprukka vaalea tukka, nokinen iho, ei ketjua.
			look.merge({"shirt": Color(0.88, 0.86, 0.8), "net_shirt": true, "shirt_puff": 0.006, "suspenders": true, "tuck": true, "paita": "verkko",
				"strap_col": Color(0.26, 0.19, 0.13), "grime": 0.8,
				"pants": Color(0.2, 0.21, 0.25), "jeans": true, "belt_y": 0.99, "pants_puff": 0.016,
				"shoes": Color(0.3, 0.2, 0.12), "shoe": "tyokenka", "stripes": false, "shine": 0.0, "hair": "Hair_SimpleParted",
				"cap": ""}, true)
		"tyovaatteet":
			for k in ["tracksuit", "stripe_color"]:
				look.erase(k)
			look.merge({"shirt": Color(0.62, 0.1, 0.08), "flannel": true, "pants": Color(0.24, 0.25, 0.27), "workwear": true,
				"shoes": Color(0.1, 0.09, 0.08), "shoe": "tyokenka", "stripes": false, "shine": 0.0, "cap": "karjala"}, true)
		"hiihtohaalari":
			# Kasarin neonpinkki toppahaalari (kuviot varjostimessa, ski_suit), valkoiset kuukengät (#279) ja frotee-otsapanta.
			for k in ["tracksuit", "stripe_color"]:
				look.erase(k)
			look.merge({"shirt": HAALARI_PINK, "pants": HAALARI_PINK, "ski_suit": true, "shirt_puff": 0.04,
				"pants_puff": 0.046, "shoes": Color(0.9, 0.9, 0.93), "shoe": "kuukenka", "stripes": false, "shine": 0.55, "cap": "panta"}, true)
	if boots != "" and o != "hiihtohaalari":
		look.merge({"shoe": "kumisaapas", "shoes": Color(0.13, 0.3, 0.14)}, true)  # sama vihreä kuin kumisaappaat.gd COLOR
	return look


## Pelaajan malli uuteen asuun paikallaan (asun vaihto vaatekaapilla): asusteet ja lippis uudelleen.
static func restyle_player(c: Node3D) -> void:
	var look := player()
	var capped: bool = c.get_meta("capped", false)
	c.restyle(look)
	_add_player_gear(c, look)
	if capped:
		add_cap(c)


## Lauantain Kajaanin jätkät Siitarin pajatsolla (siitari_interior.gd, fight.gd "raahelainen"): takatukka ja
## farkkuliivi, toisella hevirokkipaita ja parta.
const RAAHEN_JATKAT := [
	{"shirt": Color(0.36, 0.48, 0.66), "pants": Color(0.08, 0.08, 0.1), "shoes": Color(0.92, 0.92, 0.9), "shoe": "lenkkari", "hair": "Hair_Long",
		"hair_color": Color(0.62, 0.5, 0.3), "height": 1.83, "belly": 0.5, "bulk": 0.2, "shoulders": 0.2},
	{"shirt": Color(0.07, 0.07, 0.08), "pants": Color(0.32, 0.44, 0.62), "shoes": Color(0.1, 0.08, 0.06), "shoe": "saapas", "hair": "Hair_Buzzed",
		"hair_color": Color(0.3, 0.22, 0.14), "beard": true, "height": 1.8, "belly": 0.7, "bulk": 0.35},
]
## Siitarin seurueen kaksi hedelmäpelillä (siitari_interior.gd): nainen pelaa, mies katsoo vieressä. Mies
## tappelee pihalla, jos jukeboksista laitetaan ysäriä (fight.gd "hedelmamies").
const HEDELMA_PELAAJAT := [
	{"model": "female", "shirt": Color(0.9, 0.85, 0.95), "pants": Color(0.04, 0.04, 0.05), "shoes": Color(0.05, 0.05, 0.05), "shoe": "saapas", "hair": "Hair_Long",
		"hair_color": Color(0.07, 0.05, 0.04), "height": 1.6, "skin": Color(0.92, 0.76, 0.62), "shine": 0.7},
	{"shirt": Color(0.12, 0.12, 0.14), "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.05, 0.05, 0.05), "shoe": "tyokenka", "hair": "Hair_SimpleParted",
		"hair_color": Color(0.1, 0.08, 0.06), "height": 1.76, "skin": Color(0.9, 0.74, 0.6), "belly": 0.5},
]
const JUNTTI := {
	"shirt": Color(0.06, 0.06, 0.07), "pants": Color(0.06, 0.06, 0.07), "shoes": Color(0.95, 0.95, 0.95),
	"hair": "Hair_Long", "hair_color": Color(0.85, 0.72, 0.42), "stripes": true, "shine": 0.35, "height": 1.86, "belly": 1.0, "bulk": 0.35, "shoulders": 0.5, "muscle": -0.35,
}
const ANNA_LIISA := {
	"model": "female", "shirt": Color(0.28, 0.58, 0.54), "pants": Color(0.22, 0.22, 0.27),
	"shoe": "kavelykenka", "hair": "Hair_Buns", "hair_color": Color(0.55, 0.22, 0.12), "height": 1.66,
}
## K-Marketin kauppias: juoksukaljojen perään juokseva kung fu -mies (shop_chaser.gd, fight.gd "kauppias").
const KAUPPIAS := {
	"shirt": Color(1.0, 0.42, 0.0), "tuck": true, "pants": Color(0.12, 0.12, 0.16), "shoes": Color(0.9, 0.9, 0.92),
	"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.55, 0.55), "beard": true, "parta": "lyhyt", "height": 1.86, "belly": 0.3,
	"muscle": 0.4,
}
const CASHIER := {
	"model": "female", "shirt": Color(1.0, 0.42, 0.0), "pants": Color(0.15, 0.15, 0.2),
	"shoe": "lenkkari", "hair": "Hair_Long", "hair_color": Color(0.9, 0.78, 0.45), "height": 1.68,
}
const GRANDPAS := [
	{"shirt": Color(0.6, 0.55, 0.45), "tuck": true, "pants": Color(0.3, 0.3, 0.32), "shoe": "kavelykenka", "hair": "Hair_Buzzed",
		"hair_color": Color(0.85, 0.85, 0.85), "beard": true, "height": 1.72, "skin": Color(1.0, 0.9, 0.86),
		"belly": 0.35, "bulk": -0.5, "shoulders": -0.5},
	{"shirt": Color(0.4, 0.42, 0.45), "tuck": true, "pants": Color(0.25, 0.23, 0.2), "shoe": "kavelykenka", "hair": "Hair_SimpleParted",
		"hair_color": Color(0.75, 0.75, 0.75), "height": 1.7, "skin": Color(1.0, 0.9, 0.86),
		"belly": 0.15, "bulk": -0.65, "shoulders": -0.6},
	{"shirt": Color(0.55, 0.35, 0.3), "tuck": true, "pants": Color(0.3, 0.3, 0.32), "shoe": "kavelykenka", "hair": "Hair_Buzzed",
		"hair_color": Color(0.9, 0.9, 0.9), "beard": true, "height": 1.74, "skin": Color(1.0, 0.9, 0.86),
		"belly": 0.55, "bulk": -0.4, "shoulders": -0.4},
]

const AKKA := {
	"model": "female", "shirt": Color(0.72, 0.1, 0.12), "pants": Color(0.18, 0.26, 0.2), "shoes": Color(0.25, 0.2, 0.15), "shoe": "kumisaapas",
	"hair": "Hair_Buns", "hair_color": Color(0.7, 0.68, 0.66), "height": 1.62, "skin": Color(1.0, 0.9, 0.86), "shine": 0.4,
}
const TEENS := [
	{"shirt": Color(0.12, 0.12, 0.13), "pants": Color(0.45, 0.55, 0.7), "shoes": Color(0.95, 0.95, 0.95),
		"hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.2, 0.12), "height": 1.74, "nipples": false, "bulk": -0.75, "shoulders": -0.6},
	{"shirt": Color(0.1, 0.35, 0.2), "pants": Color(0.2, 0.2, 0.22), "shoes": Color(0.9, 0.2, 0.2),
		"hair": "Hair_SimpleParted", "hair_color": Color(0.8, 0.65, 0.35), "height": 1.7, "nipples": false, "bulk": -0.85, "shoulders": -0.7},
	{"model": "female", "shirt": Color(0.85, 0.4, 0.7), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.95, 0.95, 0.95),
		"hair": "Hair_Long", "hair_color": Color(0.12, 0.1, 0.1), "height": 1.65, "nipples": false, "bulk": -0.6, "shoulders": -0.4},
]

const ARTO := {"kuka": "arto",
	"shirt": Color(0.62, 0.12, 0.1), "pants": Color(0.22, 0.3, 0.5), "shoes": Color(0.3, 0.22, 0.15),
	"shoe": "tyokenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.45, 0.38, 0.3), "beard": true, "parta": "lyhyt", "height": 1.8,
}
const JEMMARI := {
	"shirt": Color(0.2, 0.3, 0.55), "pants": Color(0.2, 0.3, 0.55), "shoes": Color(0.12, 0.1, 0.08),
	"shoe": "kumisaapas", "hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.4, 0.3), "beard": true, "parta": "sanki", "height": 1.84, "skin": Color(1.0, 0.85, 0.78), "belly": 0.8, "bulk": 0.35, "shoulders": 0.3,
}
## Taksikuski ja Kajaanin baarin kädenvääntäjä (paperitehtaan duunari).
const TAXI_DRIVER := {
	"shirt": Color(0.9, 0.9, 0.88), "tuck": true, "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.08, 0.08, 0.08),
	"shoe": "nauhakenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.6, 0.58, 0.55), "height": 1.76, "belly": 0.5,
}
const TERO := {"kuka": "tero",
	"shirt": Color(0.95, 0.5, 0.05), "pants": Color(0.15, 0.2, 0.35), "shoes": Color(0.2, 0.15, 0.1),
	"shoe": "tyokenka", "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15), "beard": true, "parta": "taysi", "height": 1.88,
	"belly": 0.6, "bulk": 0.6, "shoulders": 0.6, "muscle": 0.3,
}
## Sinikka, kylän seksipommi (Siitarissa, siitari_interior.gd): platinablondi, tiimalasivartalo, punainen ysärin
## tuubitoppi, revityt minifarkkushortsit ja punaiset sandaalit, kesärusketus; leveälierinen olkihattu
## ja kultaiset rengaskorvakorut (glam, ks. add_glam).
const SINIKKA := {
	"kuka": "sinikka",  # päähahmo: kasvot, joilla on ilmeet ja puhuva suu (character.gd _kasvot, docs/ilmeet.md)
	"model": "female", "shirt": Color(0.82, 0.02, 0.1), "pants": Color(0.38, 0.5, 0.7), "shoes": Color(0.78, 0.02, 0.08),
	"hair": "Hair_Long", "hair_color": Color(1.0, 0.91, 0.7), "height": 1.76, "shine": 0.85, "bulk": -0.2,
	"curves": 1.0, "bust": 2.7, "skin": Color(1.0, 0.97, 0.93), "bare_skin": Color(0.8, 0.58, 0.46), "glam": true,
	"shorts_y": 0.8, "crop_y": 1.23, "tube_y": 1.41, "sleeve_x": 0.2, "denim": true,
	"asu": "pommi",  # resorineuleinen tuubitoppi ja farkuista leikatut rispaantuneet minishortsit (asu.gd)
	"kampaus": "pommi",  # iso föönattu platinablondi tukka olkapäille (kampaus.gd)
	"kulmat": Color(0.42, 0.3, 0.18), "ripset": Color(0.05, 0.04, 0.04), "silmat": Color(0.22, 0.5, 0.78),
	"meikki": {"huulet": Color(0.8, 0.04, 0.1, 0.9), "luomi": Color(0.34, 0.2, 0.14, 0.55), "kynnet": Color(0.8, 0.03, 0.08, 1.0),
		"kulmat": Color(0.34, 0.24, 0.15, 0.65)},
	"shoe": "sandaali",  # punaiset avokärkiset sandaalit, punaiset varpaankynnet (#273), myös tanssissa (#274); bikinissä paljas
	"mpfb_kind": "f_sinikka",  # f_slim isommilla rinnoilla (luo_hahmot.py f_sinikka, cupsize 0,95; käyttäjä 2026-12-20)
	"tyyli": "viehkea",  # liiketyyli täydellä painolla: keinuva kävely ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
}
## Sinikka sisätiloissa ilman olkihattua (kolmio_kohtaus.gd _look, lasit_kuvat.gd; seuraintalo ja tanssi_game.gd poistuivat).
static func sinikka_seura() -> Dictionary:
	var look: Dictionary = SINIKKA.duplicate()
	look["glam_hat"] = false  # kengät SINIKKA-vakiosta: punaiset sandaalit myös tanssissa (#274)
	return look

## Sinikka bikineissä (uimaranta poistui kylän mukana, nyt vain testeissä: sinikka_mitat.gd, main.gd): pienet punaiset lappubikinit, paljaat jalat.
static func sinikka_bikini() -> Dictionary:
	var look: Dictionary = SINIKKA.duplicate()
	look.merge({"shirt": Color(0.9, 0.05, 0.12), "pants": Color(0.9, 0.05, 0.12), "shoes": Color(0.95, 0.75, 0.62), "shine": 0.7,
		"denim": false, "string_bikini": true, "shoe": "paljas"}, true)
	for k in ["crop_y", "tube_y", "sleeve_x", "shorts_y", "asu"]:
		look.erase(k)
	return look


## Mirkku (luontopolku poistettu, nyt vain testeissä: mirkku_kuvat.gd): punertavan vaaleat hiukset paksulla
## letillä selässä (kampaus "letti"), pisamainen vaalea iho, valkoinen väljä paita ja farkut.
const MIRKKU := {
	"model": "female", "shirt": Color(0.95, 0.93, 0.88), "pants": Color(0.32, 0.42, 0.6), "shoes": Color(0.55, 0.42, 0.3),
	"shoe": "kavelykenka", "hair": "Hair_Long", "hair_color": Color(0.78, 0.5, 0.28), "height": 1.68, "skin": Color(1.0, 0.95, 0.9),
	"denim": true, "braid": true, "kampaus": "letti", "bust": 1.4, "curves": 0.4,
}

const PEKKA := {"kuka": "pekka",
	"shirt": Color(0.3, 0.36, 0.2), "pants": Color(0.35, 0.33, 0.22), "shoes": Color(0.15, 0.12, 0.1),
	"shoe": "tyokenka", "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.28, 0.2), "beard": true, "parta": "lyhyt", "height": 1.78, "shine": 0.2, "belly": 0.65, "bulk": 0.1,
}

## Jalkapalloa pelaavat pojat (#29): lyhyitä ja hoikkia.
const POJAT := [
	{"shirt": Color(0.85, 0.15, 0.15), "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.95, 0.95, 0.95),
		"hair": "Hair_Buzzed", "hair_color": Color(0.85, 0.72, 0.42), "height": 1.35, "bulk": -0.8, "shoulders": -0.8},
	{"shirt": Color(0.15, 0.35, 0.85), "pants": Color(0.2, 0.2, 0.25), "shoes": Color(0.2, 0.2, 0.2), "shoe": "lenkkari",
		"hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.22, 0.12), "height": 1.4, "bulk": -0.85, "shoulders": -0.8},
	{"shirt": Color(0.95, 0.85, 0.15), "pants": Color(0.25, 0.3, 0.45), "shoes": Color(0.9, 0.3, 0.2),
		"hair": "Hair_Buzzed", "hair_color": Color(0.15, 0.1, 0.08), "height": 1.3, "bulk": -0.8, "shoulders": -0.85},
]
## Kaupan edustan mummot (kettukarkit taskussa): suomalaisen mummon esikuvan mukaan tiivis valkoinen permanentti,
## villatakki, polvipituinen hame ja ruskeat sukkahousut (shorts_y polvessa, bare_skin = sukkahousut)
## tai housut ja kävelykengät (kaikilla "shoe": "kavelykenka", kolmannella mokka: shoe_rough). Kaksi ensimmäistä istuu penkillä, kolmas seisoo rollaattorin takana kävelytakissa
## ja huopahatussa. Asusteet (perm, hat, skirt, lap_skirt) rakentaa mummot.gd.
const MUMMOT := [
	{"model": "female", "shirt": Color(0.56, 0.36, 0.55), "pants": Color(0.32, 0.24, 0.2), "shoes": Color(0.22, 0.14, 0.1),
		"shoe": "kavelykenka", "hair": "", "perm": Color(0.93, 0.92, 0.9), "lap_skirt": true, "shorts_y": 0.5,
		"bare_skin": Color(0.62, 0.48, 0.4), "hair_color": Color(0.85, 0.85, 0.83), "height": 1.56,
		"skin": Color(1.0, 0.9, 0.86), "bulk": 0.35, "belly": 0.3, "shoulders": -0.4, "muscle": -1.0},
	{"model": "female", "shirt": Color(0.36, 0.5, 0.66), "pants": Color(0.4, 0.4, 0.42), "shoes": Color(0.15, 0.12, 0.1),
		"shoe": "kavelykenka", "hair": "", "perm": Color(0.78, 0.78, 0.8), "hair_color": Color(0.75, 0.75, 0.75), "height": 1.6,
		"skin": Color(1.0, 0.9, 0.86), "bulk": 0.15, "belly": 0.2, "shoulders": -0.4, "muscle": -1.0},
	{"model": "female", "shirt": Color(0.66, 0.58, 0.44), "pants": Color(0.2, 0.24, 0.32), "shoes": Color(0.12, 0.1, 0.1),
		"shoe": "kavelykenka", "shoe_rough": 0.95, "hair": "", "perm": Color(0.95, 0.94, 0.92), "hat": Color(0.45, 0.1, 0.16),
		"skirt": Color(0.2, 0.24, 0.32), "coat_hem": true, "shorts_y": 0.62, "bare_skin": Color(0.62, 0.48, 0.4),
		"hair_color": Color(0.85, 0.85, 0.83), "height": 1.54, "skin": Color(1.0, 0.9, 0.86), "bulk": 0.25, "belly": 0.35, "shoulders": -0.5, "muscle": -1.0},
]
## Seppo (world.gd _build_seppo poistui kylän mukana; nyt vain testeissä: main.gd "vaatteet", kengat.gd): lippis, verkkarit, iso vatsa ja tummanruskeat työkengät.
const SEPPO := {
	"model": "male", "shirt": Color(0.2, 0.3, 0.5), "tuck": true, "pants": Color(0.12, 0.12, 0.14), "shoes": Color(0.3, 0.2, 0.12),
	"shoe": "tyokenka", "hair": "Hair_Buzzed", "hair_color": Color(0.5, 0.45, 0.4), "height": 1.76,
	"skin": Color(0.93, 0.74, 0.62), "belly": 0.9, "beard": true, "parta": "lyhyt",
}
## Hongan koulun vahtimestari Reijo (koulu poistui kylän mukana; nyt vain kengat.gd-testissä): harmaa työtakki, mustat työkengät.
const REIJO := {"kuka": "reijo",
	"model": "male", "shirt": Color(0.45, 0.48, 0.5), "pants": Color(0.2, 0.22, 0.3), "shoes": Color(0.1, 0.1, 0.1),
	"shoe": "tyokenka", "hair": "Hair_SimpleParted", "hair_color": Color(0.75, 0.75, 0.75), "height": 1.78,
	"skin": Color(0.92, 0.74, 0.64), "belly": 0.5, "beard": true, "parta": "taysi",
}
## Aarne, Vaalan sataman muikkukalastaja (keksitty): oranssi paita, kumisaappaat, harmaa tukka ja parta.
const AARNE := {"kuka": "aarne",
	"shirt": Color(0.92, 0.45, 0.1), "pants": Color(0.2, 0.22, 0.2), "shoes": Color(0.08, 0.1, 0.08),
	"shoe": "kumisaapas", "hair": "Hair_Buzzed", "hair_color": Color(0.6, 0.6, 0.58), "beard": true, "parta": "lyhyt", "height": 1.76,
	"skin": Color(0.95, 0.76, 0.66), "belly": 0.35,
}
## Raimo, vanha kodan isäntä (kota.gd poistettu): vihreä paita, kumisaappaat, harmaa parta (rasvanappi, hahmokuvat).
const RAIMO := {"kuka": "raimo",
	"shirt": Color(0.2, 0.32, 0.2), "tuck": true, "pants": Color(0.22, 0.2, 0.18), "shoes": Color(0.2, 0.15, 0.1), "shoe": "kumisaapas",
	"hair": "Hair_Buzzed", "hair_color": Color(0.8, 0.8, 0.78), "beard": true, "parta": "taysi", "height": 1.76,
	"skin": Color(1.0, 0.88, 0.82), "belly": 0.6, "bulk": 0.1,
}
## Pannu-Sulo, metsän pontikankeittäjä: ruutupaita, maastohousut, harmaa parta.
const SULO := {"kuka": "sulo",
	"shirt": Color(0.55, 0.12, 0.1), "tuck": true, "pants": Color(0.25, 0.3, 0.2), "shoes": Color(0.12, 0.1, 0.08),
	"shoe": "kumisaapas", "hair": "Hair_Buzzed", "hair_color": Color(0.7, 0.7, 0.68), "beard": true, "parta": "taysi", "height": 1.72,
	"skin": Color(1.0, 0.84, 0.78), "belly": 0.45, "bulk": -0.2, "shoulders": -0.3,
}

## Pentti (#299): keski-ikäinen viiksimies, avonainen ruskea nahkaliivi paljaan karvaisen rinnan päällä, paljaat käsivarret, farkut vyöllä, cowboybootsit,
## harveneva tukka. Vyö ja bootsit ("asu") sekä korut: pentin_asu.gd. Keksitty hahmo, ei oikea henkilö.
const PENTTI := {"kuka": "pentti",
	"shirt": Color(0.37, 0.205, 0.09), "shine": 0.6, "sleeve_x": 0.18, "pants": Color(0.125, 0.17, 0.27), "jeans": true,
	"belt_y": 0.99, "belt_col": Color(0.3, 0.16, 0.07), "shoes": Color(0.34, 0.18, 0.075), "shoe": "saapas", "asu": "pentti", "hair": "Hair_SimpleParted",
	"hair_color": Color(0.22, 0.15, 0.1), "height": 1.78, "belly": 0.75, "bulk": 0.2, "skin": Color(1.0, 0.86, 0.76),
	"vest_open": true, "chest_hair": true, "body_hair": Color(0.17, 0.11, 0.07), "bare_skin": Color(0.84, 0.62, 0.48),  # avonainen liivi ja rintakarvat
	"pentti": true, "parta": "mursu", "parta_vari": Color(0.2, 0.13, 0.08),
}

## Kolmiomittaus (#255): Vaalan Hevari-Tero ja Sivikki-Timo sekä Sytkäri-mätsi Katja; Joni, Esa ja Minttu jäivät poistetusta kohteesta.
## Joni: tummatukkainen golfari (valkoinen pikee, vaaleat chinot), selässä Sandels-päkkirinkka (add_sandels_rinkka).
const JONI := {"kuka": "joni",
	"shirt": Color(0.95, 0.95, 0.92), "pants": Color(0.82, 0.75, 0.58), "shoes": Color(0.92, 0.92, 0.9),
	"shoe": "lenkkari", "hair": "Hair_SimpleParted", "hair_color": Color(0.07, 0.05, 0.04), "height": 1.8, "belly": 0.35, "bulk": 0.0,
	"skin": Color(0.98, 0.84, 0.74), "sandels": true, "kaulus": true, "kaulus_raita": Color(0.05, 0.3, 0.2), "tyyli": "rento",
}
## Esa: erämies: vihreä flanellipaita, maastohousut, ruskea parta ja pitkävartiset saappaat.
const ESA := {"kuka": "esa",
	"shirt": Color(0.24, 0.36, 0.2), "flannel": true, "pants": Color(0.33, 0.3, 0.2), "shoes": Color(0.12, 0.1, 0.08),
	"hair": "Hair_Buzzed", "hair_color": Color(0.42, 0.3, 0.18), "beard": true, "parta": "taysi", "height": 1.83, "belly": 0.2, "bulk": 0.35,
	"shoulders": 0.4, "skin": Color(0.95, 0.76, 0.64), "muscle": 0.2, "shoe": "saapas", "tyyli": "rento",
}
## Hevari-Tero: musta bändipaita, mustat farkut, pitkät hiukset ja parta.
const HEVARI_TERO := {"kuka": "hevari_tero",
	"shirt": Color(0.06, 0.06, 0.07), "pants": Color(0.1, 0.1, 0.12), "jeans": true, "shoes": Color(0.05, 0.05, 0.05),
	"shoe": "saapas", "hair": "Hair_Long", "hair_color": Color(0.2, 0.15, 0.12), "beard": true, "parta": "taysi", "height": 1.82, "belly": 0.55, "bulk": 0.2,
	"skin": Color(0.97, 0.84, 0.76), "long_hair": true,
}
## Sivikki-Timo: punainen tuulitakki kuin Hondan värit, farkut, valkoiset lenkkarit.
const SIVIKKI_TIMO := {"kuka": "sivikki_timo",
	"shirt": Color(0.78, 0.07, 0.1), "pants": Color(0.22, 0.3, 0.48), "jeans": true, "shoes": Color(0.95, 0.95, 0.95),
	"shoe": "lenkkari", "hair": "Hair_Buzzed", "hair_color": Color(0.55, 0.42, 0.25), "height": 1.74, "belly": 0.3, "bulk": -0.2,
	"skin": Color(0.98, 0.84, 0.74), "shine": 0.6,
}
## Minttu: punaiset glamour-laineet olkapäille (kampaus.gd), pisamainen vaalea iho ja kullankeltainen olkaimeton satiinimekko
## polviin (add_gown: vartalonmyötäinen, halkio vasemmassa reidessä), valkoiset sandaalit. Muodot Sinikan tasoa (issue: vähintään yhtä
## hemaiseva), mutta selvästi eri näköinen: punakiharainen ja pisamainen kesämekossa, ei platinablondi tuubitopissa.
const MINTTU := {"kuka": "minttu",
	"model": "female", "shirt": Color(1.0, 0.78, 0.16), "pants": Color(1.0, 0.78, 0.16), "shoes": Color(0.95, 0.93, 0.88),
	"hair": "Hair_Long", "hair_color": Color(0.72, 0.2, 0.07), "height": 1.68, "skin": Color(1.0, 0.92, 0.86),
	"bare_skin": Color(1.0, 0.86, 0.78), "shorts_y": 0.86, "sleeve_x": 0.17, "curves": 1.0, "bust": 2.7, "curls": true,
	"tube_y": 1.38, "shine": 0.85, "pants_puff": 0.0, "shirt_puff": 0.004, "satin": true,
	"gown": Color(1.0, 0.78, 0.16), "shoe": "sandaali", "nails": Color(0.92, 0.45, 0.5),
	"mpfb_kind": "f_bust",  # hemaiseva tiimalasi (rinta 95, vyötärö 72 cm pituudella 1,68); tavallinen f_norm oli liian pieni
	"mpfb_shirt": "none", "mpfb_pants": "bikini",  # mekko on yksi verkko (mekko.gd): alla ei toppia, vain alushousut
	"kampaus": "glamour",  # pehmeät glamour-laineet olkapäiden alle (kampaus.gd); curls vain vanhalle mallille
	"mpfb_iho": "f_sinikka",  # nuori iho (f_bust:n oma ihotekstuuri on keski-ikäinen: juonteet ja harmaa sävy)
	"pisamat": 1.0,  # nenänvarsi, posket, otsa ja hartiat (mpfb_skin.gdshader)
	"tyyli": "viehkea",  # liiketyyli täydellä painolla: keinuva kävely ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
}
## Katja: hevarikaunotar ja motoristi (käyttäjän ohje 2026-12-23: "enemmän hevari kaunottaren"). Pitkä musta tukka
## selkään (kampaus "hevari"), tumma silmämeikki, punaiset huulet ja mustat kynnet (meikki.gd),
## hihaton lyhyeksi leikattu Routasielun bändipaita ja kivipestyt revityt farkut (asu "hevari": asu.gd), niittivyö,
## -rannekkeet ja kaulapanta (niitit.gd) ja mustat saappaat. Muodot Sinikan tasoa (runko f_sinikka).
## Vanhan mallin avaimet (shine, denim, belt_*, long_hair) ovat mukana vain, jos MPFB-vartaloa ei ole.
const KATJA := {"kuka": "katja",
	"model": "female", "mpfb_kind": "f_sinikka", "shirt": Color(0.05, 0.045, 0.05), "shine": 0.95, "pants": Color(0.3, 0.4, 0.56),
	"denim": true, "belt_y": 1.0, "belt_col": Color(0.45, 0.42, 0.38),
	"asu": "hevari", "niitit": true, "kampaus": "hevari",
	"meikki": {"huulet": Color(0.56, 0.03, 0.08, 0.85), "luomi": Color(0.05, 0.04, 0.07, 0.9), "kynnet": Color(0.03, 0.03, 0.035, 1.0)},
	"shoes": Color(0.04, 0.04, 0.04), "hair": "Hair_Long", "hair_color": Color(0.03, 0.025, 0.03), "height": 1.75,
	"skin": Color(0.98, 0.86, 0.78), "curves": 1.0, "bust": 2.7, "long_hair": true, "shoe": "saapas",
	"tyyli": "viehkea",  # liiketyyli täydellä painolla: keinuva kävely ja seisonta paino yhdellä jalalla (docs/liiketyyli.md)
}
## Sandels-päkkirinkan värit esikuvan (Sandels 4,7 % 24-pakkaus, käyttäjän kuva) mukaan: kermanvalkoinen pahvi,
## mustat kaiverrusviivat (kenraalin muotokuva, kirkko, kuusimetsä, pelto) ja oliivinkultainen "Sandels" mustin
## ääriviivoin. Pakkauksen taidetta ei käytetä kuvana: ulkonäkö on mallinnettu.
const SANDELS_BOX := Color(0.95, 0.9, 0.72)
const SANDELS_INK := Color(0.08, 0.07, 0.05)
const SANDELS_GOLD := Color(0.62, 0.58, 0.2)
const JESARI := Color(0.66, 0.68, 0.7)


## Patsas: koko hahmo samaa pronssia, myös silmät, kasvot, kädet ja varusteet (ihon varjostin näyttäisi kasvot ihonvärisinä).
## Tukka ja kulmat pitävät tekstuurinsa reiät, ripset jäävät pois. Kutsutaan, kun kaikki hahmon osat ovat paikoillaan.
static func pronssiksi(fig: Node3D, vari: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	m.metallic = PATSAS_METALLI
	m.roughness = PATSAS_KARHEUS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # lahkeen ja hihan sisäpinta: muuten nilkassa olisi läpinäkyvä rako
	for mi: MeshInstance3D in fig.find_children("*", "MeshInstance3D", true, false):
		var sm := mi.material_override as ShaderMaterial
		if MpfbRig.mesh_key(mi).begins_with("eyelashes"):
			mi.visible = false
		elif sm != null and (sm.shader.resource_path.ends_with("/mpfb_hair.gdshader") or sm.shader.resource_path.ends_with("/mpfb_parta.gdshader")):
			sm.set_shader_parameter("color", vari)
			sm.set_shader_parameter("metalli", PATSAS_METALLI)
			sm.set_shader_parameter("karheus", PATSAS_KARHEUS)
		else:
			mi.material_override = m


static func make(parent: Node3D, look: Dictionary) -> Node3D:
	var c := Character.new()
	parent.add_child(c)
	c.setup(look)
	if look.get("player", false):
		c.set_meta("player_body", true)
		_add_player_gear(c, look)
	if look.has("tyyli"):
		c.set_tyyli(look.tyyli, look.get("tyyli_paino", 1.0))  # liiketyyli (liiketyyli.gd)
	if look.get("glam", false):
		add_glam(c, look.get("glam_hat", true))
	if look.get("chaplin", false) and c._mpfb_kind == "":  # MPFB-hahmolla viikset tulevat kasvojen verkosta (mpfb_parta.gd)
		add_chaplin(c)
	if look.get("fringe", false):
		add_fringe(c, look.get("hair_color", Color(0.05, 0.04, 0.04)))
	if look.get("army", false):
		add_army_uniform(c, look)
	if look.has("virkapuku"):
		load("res://scripts/virkapuku.gd").pue(c, look.virkapuku)  # poliisin virkapaita (load: ei kehää)
	if look.get("braid", false) and c._mpfb_kind == "":  # MPFB-rungolla letti on osa tukkaa (kampaus.gd)
		add_braid(c, look.get("hair_color", Color(0.78, 0.5, 0.28)))
	# Kiharat ja irtosuortuvat vain vanhalle mallille (polkkamittainen Hair_Long). MPFB-rungon tukka on yksi verkko, jonka
	# Character.setup muotoilee (kampaus.gd): mikään sen päälle lisätty olisi toinen tukka.
	if look.get("curls", false) and c._mpfb_kind == "":
		add_curls(c, look.get("hair_color", Color(0.72, 0.2, 0.07)))
	if look.get("long_hair", false) and c._mpfb_kind == "":
		add_long_hair(c, look.get("hair_color", Color(0.05, 0.04, 0.05)))
	if look.has("skirt"):
		add_skirt(c, look.skirt, look.get("skirt_long", false))
	if look.has("gown"):
		add_gown(c, look.gown)
	if look.has("perm_col"):
		add_perm(c, look.perm_col, float(look.get("height", 1.8)) / 1.8)
	if look.get("sandels", false):
		add_sandels_rinkka(c)
	if look.get("pentti", false):
		add_pentti(c)
	return c


## Pentti (#299, rikos/pentti.gd): 80-luvun tuuheat mursunviikset suupielistä alas ja kultaketju avonaisen nahkaliivin
## kaula-aukossa. Mitat pääluun lepopaikasta kuten add_chaplin.
static func add_pentti(c: Node3D) -> void:
	if c._mpfb_kind != "":  # mursunviikset kasvojen verkosta (look.parta, mpfb_parta.gd), ketju, kello ja sormukset pentin_asu.gd
		load("res://scripts/pentin_asu.gd").korut(c)
		return
	var hair := Color(0.2, 0.13, 0.08)
	var m := Node3D.new()
	# Viikset: leveä paksu harja ylähuulen päällä, päät roikkuvat suupielistä leuan tasolle.
	B.mesh(m, B.sphere(0.5, 14), Vector3(0, 0, 0), hair).scale = Vector3(0.072, 0.024, 0.022)
	for s in [-1.0, 1.0]:
		var end := B.mesh(m, B.sphere(0.5, 10), Vector3(s * 0.03, -0.018, 0.004), hair)
		end.scale = Vector3(0.018, 0.04, 0.016)
		end.rotation.z = s * 0.25  # kärjet kääntyvät hieman ulospäin
	for k in 9:  # karvan suunta: tummemmat urat alaspäin
		var ux := -0.028 + k * 0.007  # ura seuraa harjan kaarevaa etupintaa (reunoilla harja on ohuempi)
		B.mesh(m, B.boxm(Vector3(0.0014, 0.013, 0.002)), Vector3(ux, 0.001, -0.011 * sqrt(1.0 - pow(ux / 0.036, 2.0)) + 0.0006), hair.darkened(0.25))
	c.attach("Head", m, Vector3(0, 0.038, -0.116))
	var gold := B.mat(Color(0.95, 0.76, 0.3)).duplicate() as StandardMaterial3D
	gold.metallic = 0.95
	gold.roughness = 0.22
	# Paksu kultaketju kaulassa.
	var ch := MeshInstance3D.new()
	var tmc := TorusMesh.new()
	tmc.inner_radius = 0.068
	tmc.outer_radius = 0.075
	tmc.rings = 24
	tmc.ring_segments = 5
	ch.mesh = tmc
	ch.material_override = gold
	ch.scale = Vector3(1.0, 1.0, 0.85)
	ch.rotation.x = deg_to_rad(-18)
	c.attach("neck_01", ch, Vector3(0, -0.035, -0.012))


## Valeasu (getaway-video #77): pilottilasit (add_pilotit, kultasankaiset, tummat linssit) ja tuuheat tekoviikset.
## Viiksien mitat pääluun lepopaikasta kuten add_pentti (kasvot -Z). Palauttaa liitokset (poista_valeasu).
static func add_valeasu(c: Node3D) -> Array:
	var out: Array = []
	out.append(add_pilotit(c))
	var oma: MeshInstance3D = c.skeleton.get_node_or_null("Parta") if c._mpfb_kind != "" else null
	var vm := MpfbParta.hahmolle(c, "viikset", Color(0.12, 0.08, 0.05))
	if vm != null:
		if oma != null and oma.get_meta("tyyli") == "pukinparta":  # omat vaaleat viikset eivät saa paistaa tekoviiksien läpi
			oma.visible = false
			out.append(MpfbParta.hahmolle(c, "leukaparta", oma.get_meta("vari")))
		out.append(vm)
		return out
	var m := Node3D.new()
	var hair := Color(0.12, 0.08, 0.05)
	# Kaksi puoliskoa nenän alta suupieliin, kärjet hieman alas (ei leualle asti).
	for s in [-1.0, 1.0]:
		var half := B.mesh(m, B.sphere(0.5, 12), Vector3(s * 0.016, 0, 0.002), hair)
		half.scale = Vector3(0.036, 0.014, 0.016)
		half.rotation.z = s * -0.25
		half.rotation.y = s * -0.35  # ulkopää taaksepäin (+Z) posken mukaan
		B.mesh(m, B.sphere(0.5, 8), Vector3(s * 0.032, -0.006, 0.009), hair).scale = Vector3(0.012, 0.014, 0.012)
	B.mesh(m, B.sphere(0.5, 10), Vector3(0, 0.002, -0.002), hair).scale = Vector3(0.022, 0.013, 0.014)  # nenän alla
	# Ylähuuli nenän ja suun välissä: kuvassa lasien keskeltä suuhun n. 4,5 cm (lasit 0,064 silmillä).
	out.append(c.attach("Head", m, Vector3(0, 0.027, -0.119)))  # keskiosa ylähuulen kaaren päällä
	return out


## Valeasu pois: add_valeasun osat vapautetaan ja hahmon oma parta näkyviin.
static func poista_valeasu(c: Node3D, osat: Array) -> void:
	for n: Node in osat:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	var oma: MeshInstance3D = c.skeleton.get_node_or_null("Parta") if c._mpfb_kind != "" else null
	if oma != null and not oma.visible:
		oma.visible = true
		if c.ilmeet != null:
			c.ilmeet.uudet_osat()


## Pilottiaurinkolasit (valeasu, amatööri-illan esiintymisasu amatoori_asu.gd): pisaranmuotoiset kuperat linssit
## (yläreuna lähes suora, alaosa pullistuu ulkoreunaa kohti, tummuus liukuu ylhäältä alas), ohut metallikehys,
## kaksoissilta (suora otsatanko ja kaareva nenäsilta) ja sangat korville. MPFB-hahmolla paikka mitataan hahmon omista
## silmistä (low-poly) ja sangat ohjataan pään ja tukan pinnan ulkopuolelle; vanhalla mallilla pääluun lepopaikasta kuten
## ennen. Lasien kehys: +Z eteen, origo nenäsillan kohdalla. Palauttaa liitoksen (poisto).
static func add_pilotit(c: Node3D, frame := Color(0.85, 0.68, 0.3), lens := Color(0.06, 0.07, 0.08)) -> Node3D:
	var sk: Skeleton3D = c.skeleton
	var eyes: MeshInstance3D = null
	for mi in sk.get_children():
		if mi is MeshInstance3D and String(mi.name).ends_with("low-poly") and (mi as MeshInstance3D).visible:
			eyes = mi
	var eye_x := 0.032
	var eye_z := 0.0
	var center := Vector3.ZERO  # nenäsilta luuston avaruudessa (MPFB)
	var head_pts := PackedVector3Array()
	if eyes != null:
		var lo := Vector3(INF, INF, INF)
		var hi := -lo
		for v: Vector3 in eyes.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			lo = lo.min(v)
			hi = hi.max(v)
		eye_x = (hi.x - lo.x) * 0.5 - (hi.z - lo.z) * 0.5  # silmämunan keskikohta: puolet leveydestä miinus säde
		eye_z = hi.z
		center = Vector3((hi.x + lo.x) * 0.5, (hi.y + lo.y) * 0.5 - 0.003, eye_z + 0.013)
		for mi in sk.get_children():  # pään ja tukan pinta sankojen kohdalla
			if mi is MeshInstance3D and (mi as MeshInstance3D).visible and (mi as MeshInstance3D).skin != null:
				var bb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
				if bb.end.y < center.y - 0.05 or bb.position.y > center.y + 0.05:
					continue
				for v: Vector3 in (mi as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
					if v.y > center.y - 0.06 and v.y < center.y + 0.03 and v.z < center.z and v.z > center.z - 0.15 and absf(v.x) > 0.04:
						head_pts.append(v - center)
	var lens_cx := maxf(eye_x + 0.004, 0.034)
	var g := Node3D.new()
	g.name = "Pilotit"
	var outline := func(s: float, t: float) -> Vector3:
		var cx := cos(t)
		var sy := sin(t)
		var lx := 0.0285 * cx
		var ly := 0.0185 * pow(sy, 0.7) if sy > 0.0 else -0.0235 * pow(-sy, 0.85) * (0.8 + 0.28 * cx)
		var z := -1.5 * (lx * lx + ly * ly) - 0.14 * maxf(lx, 0.0)  # kupera linssi, ulkoreuna taaempana
		return Vector3(s * (lens_cx + lx), ly, z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	for s: float in [-1.0, 1.0]:
		var mid := Vector3(s * lens_cx, -0.003, 0.0005)
		for i in seg:
			var a: Vector3 = outline.call(s, TAU * i / seg)
			var b: Vector3 = outline.call(s, TAU * (i + 1) / seg)
			var tri := [mid, b, a] if s > 0.0 else [mid, a, b]  # etupinta (myötäpäivään) katsojaan, +Z
			for v: Vector3 in tri:
				var k := clampf(0.5 + v.y / 0.045, 0.0, 1.0)  # ylhäältä tummempi
				st.set_color(lens * lerpf(1.6, 0.55, k))
				st.set_normal((Vector3(0, 0, 1) + Vector3(v.x - mid.x, v.y - mid.y, 0.0) * 6.0).normalized())
				st.add_vertex(v)
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.vertex_color_is_srgb = true
	lm.metallic = 0.25
	lm.roughness = 0.06
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lmi := MeshInstance3D.new()
	lmi.mesh = st.commit()
	lmi.material_override = lm
	g.add_child(lmi)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = frame
	fm.metallic = 0.95
	fm.roughness = 0.2
	var wires: Array = []
	for s: float in [-1.0, 1.0]:
		var ring := PackedVector3Array()
		for i in seg + 2:
			ring.append(outline.call(s, TAU * i / seg) + Vector3(0, 0, 0.0003))
		wires.append(ring)
	# Otsatanko suorana linssien yläreunojen välissä ja kaareva nenäsilta sisäreunojen välissä.
	var tl: Vector3 = outline.call(-1.0, deg_to_rad(112.0))
	var tr: Vector3 = outline.call(1.0, deg_to_rad(112.0))
	wires.append(PackedVector3Array([tl + Vector3(0, 0.0012, 0), tr + Vector3(0, 0.0012, 0)]))
	var nose := PackedVector3Array()
	var il: Vector3 = outline.call(-1.0, deg_to_rad(165.0))
	var ir: Vector3 = outline.call(1.0, deg_to_rad(165.0))
	for k in 9:
		var u := k / 8.0
		nose.append(il.lerp(ir, u) + Vector3(0, 0.006 * sin(u * PI), 0.002 * sin(u * PI)))
	wires.append(nose)
	# Sangat: saranasta taakse korvalle pään ja tukan pinnan ulkopuolella, kärki taipuu korvan taakse.
	for s: float in [-1.0, 1.0]:
		var h: Vector3 = outline.call(s, deg_to_rad(18.0)) + Vector3(s * 0.0015, 0, -0.002)
		var back := 0.135  # korvan takareunan taakse
		var path := PackedVector3Array()
		var outside := func(q: Vector3) -> Vector3:  # pään ja tukan pinnan ulkopuolelle (myös korvan taakse taipuva kärki)
			var need := 0.0
			for v: Vector3 in head_pts:
				if signf(v.x) == s and absf(v.y - q.y) < 0.012 and absf(v.z - q.z) < 0.012:  # harva verkko: leveä ikkuna
					need = maxf(need, absf(v.x) + 0.0025)
			return Vector3(s * need, q.y, q.z) if absf(q.x) < need else q
		# Korvan kohdalla (u 0,4...0,8) sanka nousee 5 mm korvan yläreunan yli; kärki taipuu korvan takaa alas kalloa kohti.
		for k in 15:
			var u := k / 14.0
			path.append(outside.call(h + Vector3(s * 0.008 * u, -0.003 * u + 0.005 * smoothstep(0.4, 0.8, u), -back * u)))
		var e := path[path.size() - 1]
		for k in range(1, 6):
			var u := k / 5.0
			path.append(outside.call(e + Vector3(-s * 0.007 * u, -0.03 * u * u, -0.006 * u)))
		wires.append(path)
	for w: PackedVector3Array in wires:
		var tube := _sweep_tube(g, w, 0.0011, frame, 6)
		tube.material_override = fm
	if eyes != null:
		var ba := BoneAttachment3D.new()
		ba.bone_name = "Head"
		sk.add_child(ba)
		var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
		g.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, center)
		ba.add_child(g)
		return ba
	g.rotation.y = PI  # vanha malli: kasvot -Z
	return c.attach("Head", g, Vector3(0, 0.064, -0.106))


## Mummon huopahattu (mummot.gd, asut-testikohtaus): matala pyöreä kupu, kapea lieri ja nauha rusetteineen.
static func add_felt_hat(g: Node3D, col: Color, k := 1.0) -> void:
	load("res://scripts/lakit.gd").huopahattu(g, col, k)


## Glamour-asusteet päähän: leveälierinen olkihattu punaisella nauhalla ja kultaiset rengaskorvakorut. Mitat hahmon
## avaruudessa pääluun lepopaikasta (kuten lippis, CAP_OFFSET). with_hat = false: vain korvakorut.
## Rengas roikkuu korvanlehdestä (korvanlehdet): pystyssä, taso lähes pään sivun suuntainen ja etureuna KORU_KULMA
## ulospäin, yläkaari lehden läpi KORU_REIKA lehden alareunan yläpuolelta. Kulma on mitattu (koru_vara, hahmotarkistus
## KORVA_LOKI=1; f_sinikka ja f_strippari): 20° vara ihoon 2,2–2,4 mm, 30° rengas hipoo lehden juurta (0,4–0,6 mm) ja
## yli 50° sen sisäreuna menee kaulan sisään (-3...-10 mm), koska lehti on lähellä kaulaa.
## Rengas on oman solmunsa lapsi: attach() asettaa kiinnitettävän solmun muunnoksen itse, joten suoraan kiinnitetyn
## renkaan oma kierto katosi ja rengas jäi vaakaan leuan viereen.
const KORU_R := 0.026  # renkaan keskisäde (m)
const KORU_LANKA := 0.0025  # renkaan langan säde (m)
const KORU_KULMA := deg_to_rad(20.0)
const KORU_REIKA := 0.005
static func add_glam(c: Node3D, with_hat := true) -> void:
	if with_hat:
		load("res://scripts/lakit.gd").olkihattu(c)
	var lehdet := korvanlehdet(c)
	for s in [-1.0, 1.0]:
		var koru := Node3D.new()
		koru.name = "Korvakoru"
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = KORU_R - KORU_LANKA
		tm.outer_radius = KORU_R + KORU_LANKA
		tm.rings = 24
		tm.ring_segments = 8
		ring.mesh = tm
		ring.material_override = B.mat(Color(0.95, 0.75, 0.25)).duplicate()
		(ring.material_override as StandardMaterial3D).metallic = 0.9
		(ring.material_override as StandardMaterial3D).roughness = 0.25
		# TorusMesh on XZ-tasossa (akseli Y): oma X renkaan tason vaakasuuntaan d, oma Z ylös.
		var d := Vector3(s * sin(KORU_KULMA), 0.0, -cos(KORU_KULMA))
		ring.basis = Basis(d, Vector3.UP.cross(d), Vector3.UP)
		koru.add_child(ring)
		c.attach("Head", koru, (lehdet[s] as Vector3) + Vector3(0.0, KORU_REIKA - KORU_R, 0.0))


## Korvakorujen vara ihoon lepoasennossa, testeille (hahmotarkistus): {puoli: {"vara": m, "kohta": Vector3}}, vara
## negatiivinen = renkaan pinta ihon sisällä. Renkaan keskiviivan pisteistä lähimpään ihon pisteeseen sen normaalin
## suuntaan, miinus langan säde (likiarvo: tarkkuus verkon pistevälin luokkaa). Lehden läpi kulkeva yläkaari (alle
## KORU_LAPI lehdestä) jätetään pois: se on tarkoituksella lehden sisällä. Tyhjä, jos korvia ei mitata verkosta.
const KORU_LAPI := 0.012
static func koru_vara(c: Node3D, kulma := KORU_KULMA) -> Dictionary:
	var out := {}
	if c.get("_mpfb_kind") == null or String(c._mpfb_kind) == "" or c.body_mi == null:
		return out
	var mb: Basis = (c.model.transform * c.skeleton.transform).basis
	var nb := mb.orthonormalized()
	var rest := _head_rest_raw(c)
	var lehdet := korvanlehdet(c)
	for s: float in [-1.0, 1.0]:
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		for si in c.body_mi.mesh.get_surface_count():
			var arr: Array = c.body_mi.mesh.surface_get_arrays(si)
			var av: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var an: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in av.size():
				var q: Vector3 = mb * (av[i] - rest.origin)
				if q.x * s > 0.015 and q.y > -0.06 and q.y < 0.13 and absf(q.z) < 0.12:
					vs.append(q)
					ns.append(nb * an[i])
		var lehti: Vector3 = lehdet[s]
		var kesk := lehti + Vector3(0.0, KORU_REIKA - KORU_R, 0.0)
		var d := Vector3(s * sin(kulma), 0.0, -cos(kulma))
		var vara := INF
		var kohta := Vector3.ZERO
		for i in 48:
			var a := TAU * i / 48.0
			var p := kesk + (d * cos(a) + Vector3.UP * sin(a)) * KORU_R
			if p.distance_to(lehti) < KORU_LAPI:
				continue
			var best := INF
			var bi := -1
			for j in vs.size():
				var dd := p.distance_squared_to(vs[j])
				if dd < best:
					best = dd
					bi = j
			if bi < 0:
				continue
			var e := (p - vs[bi]).dot(ns[bi]) - KORU_LANKA
			if e < vara:
				vara = e
				kohta = p
		out[s] = {"vara": vara, "kohta": kohta}
	return out


## Korvanlehtien alimmat pisteet hahmon avaruudessa pääluun lepopaikasta (kasvot -Z): {-1.0: Vector3, 1.0: Vector3}.
## MPFB-rungolla mitataan verkosta: korvan uloin piste (suurin |x| pään korkeudella) ja siitä alaspäin korvan
## ulkoreunan profiili; lehti loppuu siihen, missä profiili putoaa leuan ja kaulan pintaan (f_sinikka: korva x 6,9–7,5 cm
## korkeudelle 6,2 cm, sen alla 5,5 cm). Vanhalla rungolla (ei korvia verkossa) kiinteä paikka.
const LEHTI_PUDOTUS := 0.01
static var _lehti_cache := {}
static func korvanlehdet(c: Node3D) -> Dictionary:
	var out := {-1.0: Vector3(-0.072, 0.032, 0.005), 1.0: Vector3(0.072, 0.032, 0.005)}
	if c.get("_mpfb_kind") == null or String(c._mpfb_kind) == "" or c.body_mi == null:
		return out
	var mb: Basis = (c.model.transform * c.skeleton.transform).basis
	var k: float = mb.get_scale().y
	var key := "%s/%.3f" % [c._mpfb_kind, k]
	if Lukko.on(_lehti_cache, key):
		return Lukko.hae(_lehti_cache, key)
	var rest := _head_rest_raw(c)
	var loki := OS.get_environment("KORVA_LOKI") != ""
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		var h := Vector3.ZERO  # korvan uloin piste
		for v in (c.body_mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var q: Vector3 = mb * (v - rest.origin)
			if q.x * s > 0.04 * k and q.y > -0.02 * k and q.y < 0.14 * k and q.z > -0.06 * k and q.z < 0.08 * k:
				pts.append(q)
				if q.x * s > h.x * s:
					h = q
		if pts.is_empty():
			continue
		# Profiili alaspäin korvan uloimmasta pisteestä 5 mm:n kaistoina korvan kohdalla (z +-3 cm): korvaa on niin kauan
		# kuin kaistan uloin piste on LEHTI_PUDOTUS:n sisällä korvan uloimmasta (yksi harva kaista sallitaan väliin).
		var kaista := 0.005 * k
		var raja := h.x * s - LEHTI_PUDOTUS * k
		var lehti := h
		var tyhjia := 0
		for i in range(1, 24):
			var y0 := h.y - kaista * i
			var best := Vector3.ZERO
			var alin := Vector3(0.0, INF, 0.0)
			for q in pts:
				if absf(q.y - y0) <= kaista * 0.5 and absf(q.z - h.z) < 0.03 * k:
					if q.x * s > best.x * s:
						best = q
					if q.x * s >= raja and q.y < alin.y:
						alin = q
			if loki:
				print("KORVA %s puoli %+d kaista %2d: y %.3f uloin x %.3f z %.3f" % [c._mpfb_kind, int(s), i, y0 / k, best.x * s / k, best.z / k])
			if best.x * s < raja:
				tyhjia += 1
				if tyhjia >= 2:
					break
			else:
				tyhjia = 0
				lehti = alin
		out[s] = lehti
		if loki:
			print("KORVA %s puoli %+d: uloin %s, lehti %s" % [c._mpfb_kind, int(s), h / k, lehti / k])
	Lukko.aseta(_lehti_cache, key, out)
	return out


## Sivupalmikko vanhalle hahmomallille (MPFB-rungolla kampaus "letti"): korvan takaa kaulan sivua olan yli ja rintaa alas; kolmen säikeen lomittuvat lenkit vuorotellen
## vinossa, kapenee loppua kohti, tumma hiuslenkki ja tupsu. Kiinni rintakehan luussa (spine_03), jotta palmikko
## pysyy olan päällä; mitat hahmon avaruudessa pääluun lepopaikasta (kasvot −Z, oikea puoli +X).
static func add_braid(c: Node3D, col: Color) -> void:
	var sk: Skeleton3D = c.skeleton
	var to_char: Transform3D = c.model.transform * sk.transform
	var head: Vector3 = to_char * sk.get_bone_global_rest(sk.find_bone("Head")).origin
	var chest: Vector3 = to_char * sk.get_bone_global_rest(sk.find_bone("spine_03")).origin
	var path := PackedVector3Array([Vector3(0.06, -0.02, 0.05), Vector3(0.09, -0.11, 0.02), Vector3(0.115, -0.2, -0.07),
		Vector3(0.12, -0.29, -0.19), Vector3(0.115, -0.41, -0.25), Vector3(0.1, -0.55, -0.21)])
	var curve := Curve3D.new()
	for k in path.size():
		var t := Vector3.ZERO
		if k > 0 and k < path.size() - 1:
			t = (path[k + 1] - path[k - 1]) * 0.25
		curve.add_point(path[k], -t, t)
	var braid := Node3D.new()
	var length := curve.get_baked_length()
	var n := 16
	var tie_at := 0.86
	for i in n:
		var f := (i + 0.5) / n * tie_at
		var p := curve.sample_baked(f * length)
		var down := (curve.sample_baked(minf(f * length + 0.01, length)) - p).normalized()
		var side := down.cross(Vector3(0, 0, 1)).normalized()
		var flip := 1.0 if i % 2 == 0 else -1.0
		var w := lerpf(0.05, 0.034, f)  # kapenee loppua kohti
		var lobe := B.mesh(braid, B.sphere(0.5, 10), p + side * flip * w * 0.22, col.darkened(0.06 * (i % 3)))
		var bas := Basis(side, down, side.cross(down)).orthonormalized()
		lobe.basis = bas.rotated(down, flip * 0.5) * Basis.from_scale(Vector3(w, length / n * 1.9, w * 0.8))
	var tp := curve.sample_baked(tie_at * length)
	var tie := B.mesh(braid, B.cyl(0.019, 0.019, 0.014, 12), tp, Color(0.25, 0.17, 0.1))
	tie.basis = Basis(Vector3.UP, 0.0)
	for k in 3:  # tupsu lenkin alla
		var a := (k - 1) * 0.35
		var tuft := B.mesh(braid, B.sphere(0.5, 8), tp + Vector3(sin(a) * 0.008, -0.03, cos(a) * 0.004), col.lightened(0.05))
		tuft.scale = Vector3(0.024, 0.06, 0.018)
	c.attach("spine_03", braid, head - chest)


## Kiharat vanhalle hahmomallille (MPFB-rungolla kampaus.gd): yhtenäiset suortuvat putkina: kukin lähtee päälaelta,
## kulkee kallon pintaa myöten aaltoillen taakse tai sivulle ja jatkuu korkkiruuvikiharana hartioille ja lapaluille. Kasvojen puoli (-Z)
## jää vapaaksi (otsalla polkkamallin Hair_Long hiukset). Kiiltävä materiaali, suortuvittain värivaihtelu.
## Mitat hahmon avaruudessa pääluusta.
static func add_curls(c: Node3D, col: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := Vector3(0.112, 0.124, 0.12)
	var count := 34
	for r in count:
		var az := lerpf(-0.66 * PI, 0.66 * PI, (r + 0.5) / count)  # 0 = suoraan takana (+Z)
		var dir := Vector3(sin(az), 0, cos(az))
		var side := Vector3.UP.cross(dir).normalized()
		var pts: Array[Vector3] = []
		for k in 14:  # kallon pinnalla: korkeuskulma 75° -> 0° aaltoillen sivusuunnassa
			var t := k / 13.0
			var el := deg_to_rad(lerpf(75.0, -5.0, t))
			var on := Vector3(dir.x * cos(el) * radii.x, sin(el) * radii.y, dir.z * cos(el) * radii.z)
			pts.append(on * 1.06 + side * sin(t * 9.0 + r) * 0.006 + Vector3(0, 0.01, 0))
		var base: Vector3 = pts[pts.size() - 1]
		var drop := 0.2 + 0.1 * fmod(r * 0.381, 1.0)
		for k in range(1, 48):  # korkkiruuvi alas, spiraali kapenee
			var t := k / 47.0
			var spin := t * TAU * 3.5 + r
			var hr := 0.013 * (1.0 - 0.3 * t)
			pts.append(base + dir * (0.02 * t) + Vector3(0, -drop * t, 0) + (side * cos(spin) + dir * sin(spin)) * hr - side * hr)
		var shade := col.darkened(0.18 * fmod(r * 0.29, 1.0)).lightened(0.08 * fmod(r * 0.53, 1.0))
		_tube_strip(st, pts, 0.0075, shade)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.4
	mat.metallic_specular = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	attach_head(c, mi, Vector3(0, 0.088, -0.01))


## Putki pisteiden läpi SurfaceTooliin (6 kulmaa poikkileikkauksessa, pää suljettu kapenemalla).
static func _tube_strip(st: SurfaceTool, pts: Array[Vector3], radius: float, col: Color) -> void:
	var sides := 6
	var rings: Array = []
	for i in pts.size():
		var tng := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var ref := Vector3.UP if absf(tng.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
		var u := tng.cross(ref).normalized()
		var v := tng.cross(u).normalized()
		var rr := radius * (1.0 if i < pts.size() - 3 else 0.5)
		var ring: Array[Vector3] = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(pts[i] + (u * cos(a) + v * sin(a)) * rr)
		rings.append(ring)
	for i in pts.size() - 1:
		var a: Array[Vector3] = rings[i]
		var b: Array[Vector3] = rings[i + 1]
		var lit := col.lightened(0.1 * absf(sin(i * 0.45)))  # spiraalin kiilto
		for k in sides:
			var k2 := (k + 1) % sides
			for q in [a[k], b[k], b[k2], a[k], b[k2], a[k2]]:
				st.set_color(lit)
				st.add_vertex(q)


## Pitkät suorat hiukset (Katja, Hevari-Tero): polkkamallin (Hair_Long) alle niskasta lapaluihin ulottuva verho
## suortuvina takana ja sivuilla, kasvojen edessä ei mitään. Kiinni pääluussa, mitat hahmon avaruudessa (kasvot -Z).
static func add_long_hair(c: Node3D, col: Color) -> void:
	var hair := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	mat.metallic_specular = 0.7
	for i in 34:
		var a := lerpf(-0.6 * PI, 0.6 * PI, (i + 0.5) / 34.0)  # 0 = suoraan takana (+Z)
		var top := Vector3(sin(a) * 0.098, -0.005, cos(a) * 0.098 + 0.005)
		var bottom := Vector3(sin(a) * 0.125, -0.3 - 0.03 * fmod(i * 0.618, 1.0), cos(a) * 0.11 + 0.05)
		if absf(a) > 0.45 * PI:  # sivuilla suortuvat laskeutuvat olkapäiden etupuolelle, mutta eivät kasvojen eteen
			bottom.z -= 0.04
		var strand := B.tube(hair, top, bottom, 0.011, col)
		strand.material_override = mat
	attach_head(c, hair, Vector3(0, 0.088, -0.01))


## Laskostettu hame vartalon mitoista, luustoon sidottuna (hame.gd): polvipituinen, long = nilkkoihin (look.skirt_long).
static func add_skirt(c: Node3D, col: Color, long := false) -> void:
	load("res://scripts/hame.gd").lisaa(c, col, long)


## Olkaimeton satiinimekko polviin (Minttu, Jessica Rabbit -tyylinen siluetti omin värein): yläosa maalataan vartaloon
## (paita kullankeltaisena, tube_y olkaimeton yläreuna), ja hame on oma verkko, joka lasketaan vartaloverkosta:
## vaakasiivuittain lantion ja kummankin reiden ympäri kupera keha (ei kartio, kulkee reisien välistä yhtenä pintana)
## pinnan yläpuolelle. Hame seuraa luustoa: jokainen piste saa lähimpien vartalon pisteiden luupainot (käänteinen
## etäisyys), joten reisien välinen kangas venyy askeleessa ja istuessa. Halkio vasemman reiden edessä helmasta
## reiden puoliväliin. Lepoasennossa etu on +Z (vrt. character.gd _nipple_patch).
const GOWN_ROWS := 18
const GOWN_SEGS := 56
const GOWN_OFF := 0.016  # pinnan yläpuolelle (housualueen pöyhennys pois, jiggle mahtuu)
const GOWN_SLIT := 0.65  # halkion korkeus hameen pituudesta (helmasta ylös)
const GOWN_SLIT_W := 0.07  # halkion leveys helmassa (V-aukko, yläpäässä kiinni)
static func add_gown(c: Node3D, col: Color) -> void:
	if c._mpfb_kind != "":
		Mekko.liita(c, col)  # MPFB-hahmot: mekko yhtenä verkkona rinnan yläpuolelta polviin (mekko.gd)
		return
	var sk: Skeleton3D = c.skeleton
	var body: MeshInstance3D = null
	for mi in sk.get_children():
		if mi is MeshInstance3D and mi == c.body_mi:
			if body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0):
				body = mi
	if body == null:
		return
	var skirt := MeshInstance3D.new()
	skirt.name = "Mekko"
	skirt.mesh = _gown_mesh(body, sk, col)
	skirt.skin = body.skin
	skirt.transform = body.transform
	skirt.skeleton = body.skeleton
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = col  # sama sävy kuin vartaloon maalattu yläosa; pisteissä vain sävytys
	m.metallic = 0.08
	m.roughness = 0.36  # sama kiilto kuin yläosan satiinissa (character.gdshader satin)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # halkion reunoista näkyy sisäpinta
	m.metallic_specular = 0.6  # satiinin hillitty kiilto, sama tuntu kuin vartaloon maalatussa yläosassa
	skirt.material_override = m
	sk.add_child(skirt)


## Kääreverkko vartalosta (mekko ja pyyhe): opt "towel" = pyyhe kainaloista polven yläpuolelle, riippuu rinnoilta
## suoraan alas (keha ei kapene alaspäin), päällekkäinen taite etusivulla, pystypoimut; muuten mekon hame.
## Pyyhe kääreenä (Rasvanapin naiset, crawler3d.gd): kainaloista polven yläpuolelle, riippuu rinnoilta suoraan alas
## kuten oikea pyyhe (referenssi: pyyhe rintojen yllä, suora putki, päällekkäinen pää etusivulla), matta frotee.
## Palauttaa verkon solmun (näkyvyys vaihdetaan pyyhkeen mukaan).
## waist = true: miesten lannepyyhe vyötäröltä polven yläpuolelle (naisilla kainaloista).
static func add_towel_wrap(c: Node3D, col: Color, waist := false) -> MeshInstance3D:
	var sk: Skeleton3D = c.skeleton
	var body: MeshInstance3D = null
	for mi in sk.get_children():
		if mi is MeshInstance3D and mi == c.body_mi:
			if body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0):
				body = mi
	if body == null:
		return null
	var w := MeshInstance3D.new()
	w.name = "Pyyhe"
	w.mesh = _gown_mesh(body, sk, col, {"towel": true, "waist": waist})
	w.skin = body.skin
	w.transform = body.transform
	w.skeleton = body.skeleton
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = col
	m.roughness = 1.0  # frotee: täysin matta, ei kiiltoa
	m.metallic_specular = 0.15
	m.cull_mode = BaseMaterial3D.CULL_DISABLED  # yläreunasta näkyy sisäpinta
	w.material_override = m
	sk.add_child(w)
	return w


static func _gown_mesh(body: MeshInstance3D, sk: Skeleton3D, gold: Color, opt: Dictionary = {}) -> ArrayMesh:
	var towel: bool = opt.get("towel", false)
	var waist: bool = opt.get("waist", false)
	var key := ("towel_waist_v1" if waist else "towel_v4") if towel else "gown_v8"
	if body.mesh.has_meta(key):
		return body.mesh.get_meta(key)
	var src := body.mesh.surface_get_arrays(0)
	var sv: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var sb: PackedInt32Array = src[Mesh.ARRAY_BONES]
	var sw: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
	var wpv := sb.size() / sv.size()
	var to_mesh := body.transform.affine_inverse()  # luuston avaruus -> verkon avaruus
	var bone_y := func(nm: String) -> float: return (to_mesh * sk.get_bone_global_rest(sk.find_bone(nm)).origin).y
	var y_top: float = bone_y.call("pelvis") + 0.13  # vyötärö: hame jatkaa yläosaa ilman porrasta
	var y_hem: float = bone_y.call("calf_l") + 0.05  # polven yläpuolelle
	if towel:
		y_top = bone_y.call("upperarm_l") - 0.065  # rintojen yläpuolelle kainaloiden alle, olkapäät paljaina
		y_hem = bone_y.call("calf_l") + 0.08
		if waist:  # vyötäröltä (navan alta) polven yläpuolelle
			y_top = bone_y.call("pelvis") + 0.1
			y_hem = bone_y.call("calf_l") + 0.12
	# Lantion ja jalkojen pisteet (ei käsiä: lepoasennon kädet voivat olla lantion korkeudella).
	var skip := ["arm", "hand", "thumb", "index", "middle", "ring", "pinky", "clavicle"]
	var ok_bone := {}
	for b in sk.get_bone_count():
		var nm := sk.get_bone_name(b).to_lower()
		ok_bone[b] = not skip.any(func(t: String) -> bool: return nm.contains(t))
	var cand: Array[int] = []
	for i in sv.size():
		var y := sv[i].y
		if y < y_hem - 0.06 or y > y_top + 0.06:
			continue
		var best := 0
		for k in wpv:
			if sw[i * wpv + k] > sw[i * wpv + best]:
				best = k
		if ok_bone.get(sb[i * wpv + best], false):
			cand.append(i)
	var rings: Array = []  # [y, [Vector2 kehan pisteet]]
	var dy := (y_top - y_hem) / (GOWN_ROWS - 1)
	for r in GOWN_ROWS:
		var y := y_top - r * dy
		var pts: Array[Vector2] = []
		for i: int in cand:
			# Yläriveillä (vyötärö-lantio, ei jalkoväliä) kapea siivu: muuten alempien rivien leveä lantio nostaa
			# yläreunan irti vyötäröstä (porras). Alempana leveämpi, jottei harva verkko jätä reittä kehan sisäpuolelle.
			var band := 0.013 if r < 6 or towel else maxf(dy * 1.5, 0.03)
			if absf(sv[i].y - y) <= band:
				pts.append(Vector2(sv[i].x, sv[i].z))
		var hull := Geometry2D.convex_hull(PackedVector2Array(pts))
		var cen := Vector2.ZERO
		for q in hull:
			cen += q
		cen /= maxf(1.0, hull.size())
		var ring: Array[Vector2] = []
		for j in GOWN_SEGS:
			var a := TAU * j / GOWN_SEGS
			var d := Vector2(cos(a), sin(a))
			var t_hit := 0.0  # säde keskeltä kehan reunaan (kauimmainen leikkaus kuperan monikulmion reunojen kanssa)
			for e in hull.size():
				var e0: Vector2 = hull[e]
				var e1: Vector2 = hull[(e + 1) % hull.size()]
				var ed := e1 - e0
				var den := d.cross(ed)
				if absf(den) < 1e-9:
					continue
				var w := e0 - cen
				var t := w.cross(ed) / den
				var u := w.cross(d) / den
				if t > 0.0 and u >= -1e-4 and u <= 1.0001:
					t_hit = maxf(t_hit, t)
			# Yläreuna liittyy vartaloon maalattuun yläosaan ilman porrasta: ohut vyötäröllä, paksumpi lantiolta alas.
			var off := lerpf(0.002, GOWN_OFF, smoothstep(0.0, 6.0, float(r)))
			if towel:
				off = 0.014 + 0.004 * sin(a * 9.0) * smoothstep(1.0, 6.0, float(r))  # frotee paksuus ja pystypoimut
			ring.append(cen + d * (t_hit + off))
		rings.append([y, ring])
	if towel:
		# Pyyhe riippuu: rivin piste ei ole ylemmän rivin pistettä sisempänä (säteen suunnassa), ja helma levenee hieman.
		for r in range(1, GOWN_ROWS):
			var c0 := Vector2.ZERO
			for q: Vector2 in rings[r][1]:
				c0 += q
			c0 /= GOWN_SEGS
			for j in GOWN_SEGS:
				var cur: Vector2 = rings[r][1][j]
				var d := (cur - c0).normalized()
				var prev_along: float = (rings[r - 1][1][j] - c0).dot(d)
				var dist := maxf((cur - c0).length(), prev_along)
				rings[r][1][j] = c0 + d * dist * (1.0 + 0.004 * float(r > GOWN_ROWS / 2))
	# Kapeneva helma: pakaroiden leveimmän kehan alapuolella keha ei levene alaspäin (kynähame, ei kello).
	var widest := 0
	var wmax := 0.0
	for r in GOWN_ROWS:
		var w := 0.0
		for q: Vector2 in rings[r][1]:
			w += q.length()
		if w > wmax:
			wmax = w
			widest = r
	for r in range(widest + 1, GOWN_ROWS if not towel else 0):
		var cen_r := Vector2.ZERO
		for q: Vector2 in rings[r][1]:
			cen_r += q
		cen_r /= GOWN_SEGS
		var cen_p := Vector2.ZERO
		for q: Vector2 in rings[r - 1][1]:
			cen_p += q
		cen_p /= GOWN_SEGS
		for j in GOWN_SEGS:
			var rp: float = (rings[r - 1][1][j] - cen_p).length() * 0.985
			var v: Vector2 = rings[r][1][j] - cen_r
			if v.length() > rp:
				rings[r][1][j] = cen_r + v.normalized() * rp
	# Pystytasoitus alimmilla riveillä: kehan piste ei poukkoile rivistä toiseen (vain ulospäin, ettei reisi tule läpi).
	for it in 2:
		for r in range(GOWN_ROWS / 2, GOWN_ROWS - 1):
			for j in GOWN_SEGS:
				var a0: Vector2 = rings[r - 1][1][j]
				var a1: Vector2 = rings[r][1][j]
				var a2: Vector2 = rings[r + 1][1][j]
				var avg := (a0 + a2) * 0.5
				var c0 := Vector2.ZERO
				for q: Vector2 in rings[r][1]:
					c0 += q
				c0 /= GOWN_SEGS
				if (avg - c0).length() > (a1 - c0).length():
					rings[r][1][j] = c0 + (a1 - c0).normalized() * (avg - c0).length()
	# Halkio: vasemman reiden etupuolella (+X, +Z) muutaman sarakkeen rako helmasta GOWN_SLIT-korkeudelle.
	var slit_a := atan2(0.62, 0.78)  # reiden ulkoetupuoli: ei reisien välisen sillan kohdalla (siellä keha poukkoilee)
	var slit_j := posmod(roundi(slit_a / TAU * GOWN_SEGS), GOWN_SEGS)
	var st := SurfaceTool.new()
	st.set_skin_weight_count(SurfaceTool.SKIN_8_WEIGHTS if wpv == 8 else SurfaceTool.SKIN_4_WEIGHTS)  # ennen begin():iä
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var verts: Array = []  # [rivi][sarake] -> indeksi
	var idx := 0
	var slit_top := GOWN_ROWS - 1 - floori((GOWN_ROWS - 1) * GOWN_SLIT)  # halkion yläpään rivi
	var slit_b := {}  # rivi -> halkion oikean reunan piste
	for r in GOWN_ROWS:
		var row: Array = []
		var y: float = rings[r][0]
		for j in GOWN_SEGS + 1:
			var q: Vector2 = rings[r][1][j % GOWN_SEGS]
			var p := Vector3(q.x, y, q.y)
			# Pisteiden väri on vain sävytys (valkoinen pohja): kankaan väri tulee materiaalista, koska valmis verkko jaetaan
			# välimuistissa kaikille saman vartaloverkon hahmoille (eri väriset pyyhkeet samasta verkosta).
			var vcol: Color = Color(0.8, 0.8, 0.8) if r == GOWN_ROWS - 1 else Color.WHITE
			if towel:
				# Päällekkäinen pää etusivulla: kohollaan oleva reuna ja varjo sen vieressä; raidat helmassa.
				var seam := posmod(roundi(atan2(0.85, -0.55) / TAU * GOWN_SEGS), GOWN_SEGS)
				var jj := j % GOWN_SEGS
				var c0 := Vector2.ZERO
				for qq: Vector2 in rings[r][1]:
					c0 += qq
				c0 /= GOWN_SEGS
				var outd := (q - c0).normalized()
				if jj == seam:
					p += Vector3(outd.x, 0, outd.y) * 0.008
				elif jj == (seam + 1) % GOWN_SEGS:
					vcol = vcol.darkened(0.08)
				if r == GOWN_ROWS - 3 or r == GOWN_ROWS - 5:
					vcol = vcol.darkened(0.12)
				vcol = vcol.lightened(0.04 * sin(jj * 1.7 + r * 0.9) * sin(jj * 0.6))
			# Luupainot lähimmistä vartalon pisteistä (käänteinen etäisyys, 6 lähintä).
			var near: Array = []
			for i: int in cand:
				if absf(sv[i].y - y) > 0.06:
					continue
				var dd := sv[i].distance_squared_to(p)
				if near.size() < 6 or dd < near[-1][0]:
					near.append([dd, i])
					near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
					if near.size() > 6:
						near.pop_back()
			var acc := {}
			for nb: Array in near:
				var wv := 1.0 / (sqrt(nb[0]) + 0.01)
				for k in wpv:
					var w: float = sw[nb[1] * wpv + k]
					if w > 0.0:
						acc[sb[nb[1] * wpv + k]] = float(acc.get(sb[nb[1] * wpv + k], 0.0)) + w * wv
			var keys := acc.keys()
			keys.sort_custom(func(a: int, b: int) -> bool: return acc[a] > acc[b])
			var bones := PackedInt32Array()
			var weights := PackedFloat32Array()
			var tot := 0.0
			for k in wpv:
				if k < keys.size():
					tot += acc[keys[k]]
			for k in wpv:
				bones.append(keys[k] if k < keys.size() else 0)
				weights.append(acc[keys[k]] / tot if k < keys.size() and tot > 0.0 else 0.0)
			var hem := r == GOWN_ROWS - 1
			st.set_color(vcol)
			st.set_uv(Vector2(float(j) / GOWN_SEGS * 10.0, y * 18.0))
			st.set_bones(bones)
			st.set_weights(weights)
			# Halkio on viilto: saumasarakkeessa kaksi pistettä (vasen ja oikea reuna), jotka ovat yläpäässä yhdessä ja
			# erkanevat helmaa kohti (V-aukko). Muualla yksi piste.
			var cut := j == slit_j and r >= slit_top and not towel
			var spread := 0.0
			if cut:
				var tan_v: Vector2 = (rings[r][1][(j + 1) % GOWN_SEGS] - rings[r][1][(j + GOWN_SEGS - 1) % GOWN_SEGS]).normalized()
				spread = GOWN_SLIT_W * 0.5 * pow(float(r - slit_top) / maxf(1.0, GOWN_ROWS - 1 - slit_top), 1.3)
				st.add_vertex(p - Vector3(tan_v.x, 0, tan_v.y) * spread)  # vasen reuna (sarakkeen j-1 puoli)
				slit_b[r] = idx + 1
				st.set_color(vcol)
				st.set_uv(Vector2(float(j) / GOWN_SEGS * 10.0, y * 18.0))
				st.set_bones(bones)
				st.set_weights(weights)
				st.add_vertex(p + Vector3(tan_v.x, 0, tan_v.y) * spread)  # oikea reuna (sarakkeen j+1 puoli)
				row.append(idx)
				idx += 2
			else:
				st.add_vertex(p)
				row.append(idx)
				idx += 1
		verts.append(row)
	for r in GOWN_ROWS - 1:
		for j in GOWN_SEGS:
			# Halkion saumassa sarakkeen j oikealla puolella olevat palat käyttävät oikean reunan pistettä.
			var a: int = slit_b.get(r, verts[r][j]) if j == slit_j else verts[r][j]
			var b: int = verts[r][j + 1]
			var c2: int = slit_b.get(r + 1, verts[r + 1][j]) if j == slit_j else verts[r + 1][j]
			var d: int = verts[r + 1][j + 1]
			for t in [a, b, c2, b, d, c2]:
				st.add_index(t)
	st.generate_normals()
	var mesh := st.commit()
	body.mesh.set_meta(key, mesh)
	return mesh


## Jonin Sandels-päkkirinkka: Sandelsin 24-pakkauksen pahvilaatikko pystyssä selässä, yläpäähän leikattu suuaukko,
## olkahihnat ja vyötärönauha jesarista. Kylkiin teipattu termospullo, golfpallopussi, avaaja ja kaksi tölkkiä.
## Kiinni rintakehan luussa (spine_03), mitat hahmon avaruudessa (kasvot -Z, selkä +Z).
static func add_sandels_rinkka(c: Node3D) -> void:
	var pack := Node3D.new()
	var w := 0.27  # leveys (X)
	var h := 0.41  # korkeus (Y)
	var dz := 0.17  # paksuus (Z): pakkauksen syvyys = puolen litran tölkin korkeus
	var box := SANDELS_BOX
	B.mesh(pack, B.boxm(Vector3(w, h, dz)), Vector3.ZERO, box)
	B.mesh(pack, B.boxm(Vector3(w + 0.004, 0.012, dz + 0.004)), Vector3(0, h / 2.0 - 0.006, 0), box.lightened(0.25))  # vaalea yläreuna
	B.mesh(pack, B.boxm(Vector3(w + 0.004, 0.02, dz + 0.004)), Vector3(0, -h / 2.0 + 0.01, 0), box.darkened(0.35))  # kulunut pohja
	B.mesh(pack, B.boxm(Vector3(w * 0.7, 0.006, dz * 0.6)), Vector3(0, h / 2.0 + 0.001, 0), Color(0.05, 0.04, 0.03))  # suuaukko
	for k in 3:  # tölkkien kannet aukosta
		B.mesh(pack, B.cyl(0.028, 0.028, 0.008, 12), Vector3(-0.06 + k * 0.06, h / 2.0 + 0.002, 0), Color(0.75, 0.76, 0.78))
	# Takapinta (+Z): pakkauksen kuva pystyyn rajattuna. Kaiverrus: pelto viivoina, kuusimetsä ja kirkko horisontissa,
	# kenraalin muotokuva (kiharat, kasvot, kauluri ja epoletit), alla "Sandels" ja oliivinvärinen tarinakehys.
	var fz := dz / 2.0 + 0.0015
	var ink := SANDELS_INK
	for i in 5:  # pelto horisontin alla, logon yläpuolella
		B.mesh(pack, B.boxm(Vector3(w - 0.03 - (i % 3) * 0.02, 0.0016, 0.002)), Vector3(0.0, -0.002 - i * 0.006, fz), ink)
	for i in 8:  # kuusimetsä horisontissa
		var tx := -0.115 + i * 0.033
		if absf(tx) < 0.05:
			continue  # muotokuvan kohdalla ei puita
		var tree := B.mesh(pack, B.cyl(0.0, 0.011, 0.045 + 0.01 * (i % 2), 6), Vector3(tx, 0.025, fz), ink)
		tree.scale = Vector3(1.0, 1.0, 0.08)
	B.mesh(pack, B.boxm(Vector3(0.028, 0.02, 0.002)), Vector3(-0.09, 0.012, fz), ink)  # kirkko
	var spire := B.mesh(pack, B.cyl(0.0, 0.006, 0.035, 4), Vector3(-0.09, 0.04, fz), ink)
	spire.scale = Vector3(1.0, 1.0, 0.1)
	# Muotokuva: hartiat univormussa epoletteineen, kauluri, kasvot ja tummat kiharat.
	B.mesh(pack, B.boxm(Vector3(0.11, 0.05, 0.002)), Vector3(0, 0.03, fz + 0.0005), ink)
	for sx in [-1.0, 1.0]:
		var ep := B.mesh(pack, B.cyl(0.018, 0.018, 0.003, 14), Vector3(sx * 0.045, 0.05, fz + 0.001), SANDELS_GOLD, Vector3(90, 0, 0))
		ep.scale = Vector3(1.0, 1.0, 0.7)
	B.mesh(pack, B.boxm(Vector3(0.03, 0.02, 0.002)), Vector3(0, 0.062, fz + 0.001), SANDELS_BOX)  # kauluri
	var head := B.mesh(pack, B.cyl(0.024, 0.024, 0.002, 18), Vector3(0, 0.095, fz + 0.001), ink, Vector3(90, 0, 0))
	head.scale = Vector3(1.0, 1.0, 1.25)  # musta ääriviiva
	var face := B.mesh(pack, B.cyl(0.021, 0.021, 0.002, 18), Vector3(0, 0.093, fz + 0.0015), SANDELS_BOX, Vector3(90, 0, 0))
	face.scale = Vector3(1.0, 1.0, 1.25)
	for k in 9:  # kiharat
		var a := PI * (0.1 + 0.8 * k / 8.0)
		B.mesh(pack, B.sphere(0.008, 6), Vector3(cos(a) * 0.022, 0.1 + sin(a) * 0.022, fz + 0.002), ink).scale = Vector3(1, 1, 0.2)
	for sx in [-1.0, 1.0]:  # silmät
		B.mesh(pack, B.boxm(Vector3(0.006, 0.0018, 0.001)), Vector3(sx * 0.008, 0.096, fz + 0.0025), ink)
	B.mesh(pack, B.boxm(Vector3(0.008, 0.0015, 0.001)), Vector3(0, 0.08, fz + 0.0025), ink)  # suu
	# "Sandels" oliivinkultaisena mustin ääriviivoin (painatus, ei kyltti), alle tagline.
	var logo := Label3D.new()
	logo.text = "Sandels"
	logo.font_size = 128
	logo.pixel_size = 0.00042
	logo.modulate = SANDELS_GOLD
	logo.outline_modulate = ink
	logo.outline_size = 22
	logo.double_sided = false
	logo.position = Vector3(0, -0.055, fz + 0.003)
	pack.add_child(logo)
	var tag := Label3D.new()
	tag.text = "VAHVA JA PEHMEÄ OLUT"
	tag.font_size = 40
	tag.pixel_size = 0.00034
	tag.modulate = SANDELS_GOLD
	tag.outline_size = 0
	tag.double_sided = false
	tag.position = Vector3(0, -0.09, fz + 0.003)
	pack.add_child(tag)
	# Tarinakehys: oliivinvärinen reunus ja tekstirivit.
	for fy in [-0.105, -0.155]:
		B.mesh(pack, B.boxm(Vector3(w - 0.03, 0.0025, 0.002)), Vector3(0, fy, fz), SANDELS_GOLD)
	for fx in [-1.0, 1.0]:
		B.mesh(pack, B.boxm(Vector3(0.0025, 0.05, 0.002)), Vector3(fx * (w - 0.03) / 2.0, -0.13, fz), SANDELS_GOLD)
	for k in 4:
		B.mesh(pack, B.boxm(Vector3(w - 0.06 - (0.03 if k == 3 else 0.0), 0.0022, 0.002)), Vector3(0, -0.113 - k * 0.011, fz + 0.0005), ink)
	B.mesh(pack, B.cyl(0.012, 0.012, 0.002, 14), Vector3(w / 2.0 - 0.025, h / 2.0 - 0.03, fz), SANDELS_GOLD, Vector3(90, 0, 0))  # Olvin merkki
	# Päädyt: "Sandels" pystyyn kuten pakkauksen päädyssä.
	for sx in [-1.0, 1.0]:
		var end := Label3D.new()
		end.text = "Sandels"
		end.font_size = 96
		end.pixel_size = 0.0004
		end.modulate = SANDELS_GOLD
		end.outline_modulate = ink
		end.outline_size = 16
		end.double_sided = false
		end.position = Vector3(sx * (w / 2.0 + 0.0025), 0.0, 0.0)
		end.rotation = Vector3(0, sx * PI / 2.0, PI / 2.0)
		pack.add_child(end)
	# Jesarit: vaakanauhat ylä- ja alareunassa (eivät peitä logoa) ja olkahihnat selästä olkapäiden yli eteen.
	for yy in [-0.18, 0.17]:
		B.mesh(pack, B.boxm(Vector3(w + 0.008, 0.035, dz + 0.008)), Vector3(0, yy, 0), JESARI)
	# Hihnojen polku sovitetaan vartalon pintaan (_fit_rinkka_straps) heti ensimmäisessä ruudussa, kun luut ovat paikallaan.
	# Kylkiin teipatut tarvikkeet: termos (vasen), golfpallopussi ja kaksi tölkkiä (oikea), avaaja narussa.
	var side := -w / 2.0 - 0.035
	B.mesh(pack, B.cyl(0.034, 0.034, 0.26, 14), Vector3(side, -0.03, 0), Color(0.55, 0.08, 0.08))
	B.mesh(pack, B.cyl(0.03, 0.034, 0.04, 14), Vector3(side, 0.12, 0), Color(0.15, 0.15, 0.16))
	B.mesh(pack, B.boxm(Vector3(0.075, 0.03, 0.075)), Vector3(side, -0.03, 0), JESARI)
	for k in 5:
		B.mesh(pack, B.sphere(0.021, 10), Vector3(-side + (k % 2) * 0.012, 0.06 + (k / 2) * 0.04, -0.02 + (k % 2) * 0.03),
			Color(0.97, 0.97, 0.95))
	for k in 2:
		B.mesh(pack, B.cyl(0.033, 0.033, 0.115, 14), Vector3(-side, -0.1, -0.035 + k * 0.07), box)
		B.mesh(pack, B.cyl(0.0335, 0.0335, 0.03, 14), Vector3(-side, -0.1, -0.035 + k * 0.07), SANDELS_GOLD)
		B.mesh(pack, B.cyl(0.03, 0.033, 0.01, 14), Vector3(-side, -0.037, -0.035 + k * 0.07), Color(0.78, 0.78, 0.8))
	B.mesh(pack, B.boxm(Vector3(0.09, 0.03, 0.15)), Vector3(-side, -0.1, 0), JESARI)
	B.tube(pack, Vector3(-w / 2.0 + 0.02, -h / 2.0, dz / 2.0), Vector3(-w / 2.0 + 0.03, -h / 2.0 - 0.06, dz / 2.0 + 0.01), 0.003,
		Color(0.85, 0.85, 0.82))
	B.mesh(pack, B.boxm(Vector3(0.018, 0.05, 0.006)), Vector3(-w / 2.0 + 0.03, -h / 2.0 - 0.085, dz / 2.0 + 0.01), Color(0.7, 0.7, 0.72))
	c.attach("spine_03", pack, Vector3(0, -0.06, 0.22))
	_fit_rinkka_straps(c, pack, h, dz)


## Rinkan olkahihnat (selästä olkapään yli rinnalle) pakkauksen kehyksessä (-Z = selkä, hahmon etu). Suora jana kulki
## olkapään rinteen läpi (hihna 5-9 mm pinnan sisällä), joten hihnan keskilinja lasketaan pinnasta: pystytasossa x = 0,09,
## 1 cm:n välein z:n funktiona korkeus, jolla hihnan pinta (säde r + varaus) on kaikkien vartalon pisteiden (paljas ja
## paita) yläpuolella (pallon kuori: y >= q.y + sqrt(R^2 - vaakaetäisyys^2)), jonka jälkeen silotus ja uusi tarkistus
## (silotus vain nostaa). Pisteitä ei ole rinnan edessä: siellä korkeus lasketaan lineaarisesti alkuperäiseen etupäähän.
## Ilman näyttöä (headless) käytetään alkuperäistä suoraa. Odottaa 6 ruutua, että idle-asento on päällä.
const RINKKA_HIHNA_X := 0.125  # hihnan etäisyys keskiviivasta: kauluksen lehtien ulkopuolella

static func _fit_rinkka_straps(c: Node3D, pack: Node3D, h: float, dz: float) -> void:
	var r := 0.012
	var margin := 0.006  # varaa kävelyn ja idlen väliselle erolle (mitattu 3-4 mm)
	var pts := PackedVector3Array()
	if c.is_inside_tree():
		var puu := c.get_tree()
		for i in 6:
			await puu.process_frame
		if is_instance_valid(c) and is_instance_valid(pack):
			# Pisteet luuston avaruudessa ja pakkauksen paikka luusta lasketaan (ei pack.global_transform: BoneAttachment3D
			# voi olla jäljessä luista).
			var sk: Skeleton3D = c.skeleton
			var to_pack := (sk.get_bone_global_pose(sk.find_bone("spine_03")) * pack.transform).affine_inverse()
			# Ei kaulaa eikä kauluksen lehtiä (hihna kulkee niiden ulkopuolella): ne nostivat hihnan irti olkapäästä.
			var bones := ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r"]
			var kaulus: Node3D = sk.get_node_or_null("Kaulus")
			if kaulus != null:
				kaulus.visible = false  # limb_points ohittaa piilotetut verkot
			pts = Pose.limb_points(c, sk, bones, 1)  # paljas vartalo (kangas painuu pinnalle) ...
			pts.append_array(Pose.limb_points(c, sk, bones, 1, null, null, true))  # ... ja paidan ulkopinta
			if kaulus != null:
				kaulus.visible = true
			for i in pts.size():
				pts[i] = to_pack * pts[i]
	if not is_instance_valid(pack):
		return
	var big_r := r + margin
	var yc := 0.13  # rintakehan poikkileikkauksen keskus pystytasossa (pakkauksen kehys): säteet lähtevät tästä
	var zc := -0.2
	var a0 := deg_to_rad(-60.0)  # hihnan alku selän yläreunassa ...
	var a1 := deg_to_rad(100.0)  # ... ja etupää rinnalla (kulma ylös-suunnasta kohti hahmon etua -Z)
	var da := deg_to_rad(1.5)
	var n := int(round((a1 - a0) / da))
	for sx in [-1.0, 1.0]:
		var xs: float = sx * RINKKA_HIHNA_X
		var path := PackedVector3Array()
		if pts.is_empty():
			path = PackedVector3Array([Vector3(sx * 0.08, h / 2.0 - 0.02, -dz / 2.0), Vector3(sx * 0.1, h / 2.0 + 0.07, -dz / 2.0 - 0.11),
				Vector3(sx * 0.1, h / 2.0 - 0.1, -dz / 2.0 - 0.25)])
		else:
			# Säteittäinen verhokäyrä: suunnassa a lähin etäisyys keskuksesta, jossa hihnan pinta (r + varaus) on kaikkien
			# vartalon pisteiden ulkopuolella (sama pallokuori kuin ennen, mutta säteittäin: rinnan etuseinäkin tulee mukaan).
			var low := PackedFloat32Array()
			for i in n + 1:
				var a := a0 + i * da
				var u := Vector2(cos(a), -sin(a))  # (y, z)
				var rr := 0.0
				for q in pts:
					var dx := q.x - xs
					if absf(dx) >= big_r:
						continue
					var v := Vector2(q.y - yc, q.z - zc)
					var along := v.dot(u)
					var hh2 := v.length_squared() - along * along + dx * dx
					if hh2 < big_r * big_r:
						rr = maxf(rr, along + sqrt(big_r * big_r - hh2))
				low.append(rr)
			# Sileä käyrä: kontrollipisteet 15 asteen välein (Catmull-Rom), nostetaan kunnes käyrä on kaikkialla verhokäyrän yllä.
			var kstep := 10  # näytettä per kontrollipiste (15 astetta)
			var kc := int(ceil(float(n) / kstep)) + 1
			var ctrl := PackedFloat32Array()
			for k in kc:
				var m := 0.0
				for j in range(maxi(0, k * kstep - kstep / 2), mini(n, k * kstep + kstep / 2) + 1):
					m = maxf(m, low[j])
				ctrl.append(m)
			var curve := PackedFloat32Array()
			curve.resize(n + 1)
			for it in 60:
				var worst := 0.0
				for j in n + 1:
					var kf := float(j) / kstep
					var k1 := mini(int(kf), kc - 2)
					var t := kf - k1
					var p0: float = ctrl[maxi(k1 - 1, 0)]
					var p1: float = ctrl[k1]
					var p2: float = ctrl[k1 + 1]
					var p3: float = ctrl[mini(k1 + 2, kc - 1)]
					curve[j] = 0.5 * (2.0 * p1 + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
						+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t)
					var def: float = low[j] - curve[j]
					if def > 0.0001:
						worst = maxf(worst, def)
						ctrl[k1] += def
						ctrl[k1 + 1] += def
				if worst <= 0.0001:
					break
			for j in range(0, n + 1, 2):  # rengas 3 asteen välein
				var a := a0 + j * da
				path.append(Vector3(xs, yc + curve[j] * cos(a), zc - curve[j] * sin(a)))
			path.insert(0, Vector3(xs, path[0].y, -dz / 2.0 + 0.02))  # alku pakkauksen sisällä (ei vartalon pinnassa)
		var mi := _sweep_tube(pack, path, r, JESARI)
		mi.set_meta("olkahihna", true)
		mi.set_meta("polku", path)


## Pyöreä putki yhtenä verkkona polun (pistejono) ympäri: yhdensuuntaissiirretty kehys, sileät normaalit, litteät päädyt.
static func _sweep_tube(parent: Node3D, path: PackedVector3Array, r: float, color: Color, sides := 8) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tang := (path[1] - path[0]).normalized()
	var side := tang.cross(Vector3.UP).normalized()
	var rings: Array = []  # [pisteet, normaalit]
	for i in path.size():
		if i > 0 and i < path.size() - 1:
			tang = (path[i + 1] - path[i - 1]).normalized()
		elif i > 0:
			tang = (path[i] - path[i - 1]).normalized()
		side = (side - tang * side.dot(tang)).normalized()
		var up := tang.cross(side)
		var rp := PackedVector3Array()
		var rn := PackedVector3Array()
		for s in sides:
			var an := TAU * s / sides
			var nrm := side * cos(an) + up * sin(an)
			rp.append(path[i] + nrm * r)
			rn.append(nrm)
		rings.append([rp, rn])
	for i in range(1, rings.size()):
		for s in sides:
			var s2 := (s + 1) % sides
			var q := [[i - 1, s], [i, s], [i, s2], [i - 1, s2]]
			for tri in [[0, 2, 1], [0, 3, 2]]:
				for v in tri:
					st.set_normal(rings[q[v][0]][1][q[v][1]])
					st.add_vertex(rings[q[v][0]][0][q[v][1]])
	for e in [[0, -1.0], [path.size() - 1, 1.0]]:  # päätylaipat
		var ring: Array = rings[e[0]]
		var cap_n: Vector3 = (path[1] - path[0]).normalized() * -1.0 if e[1] < 0.0 else (path[-1] - path[-2]).normalized()
		for s in sides:
			var s2 := (s + 1) % sides
			var order := [0, 1, 2] if e[1] < 0.0 else [0, 2, 1]
			var vs := [path[e[0]], ring[0][s], ring[0][s2]]
			for o in order:
				st.set_normal(cap_n)
				st.add_vertex(vs[o])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.mat(color)
	parent.add_child(mi)
	return mi


## Mummon permanentti (mummot.gd ja kolmiomittauksen väärän oven mummo): pään ympäri tiheät valkoiset kiharat (MultiMesh): kalotti ja niska, kasvot ja korvien edusta vapaana.
## Vain vanhalle hahmomallille: MPFB-rungolla permanentti on osa tukkaa (kampaus.gd "mummo", look.perm tai perm_col).
static func add_perm(g: Node3D, col: Color, k := 1.0, under_hat := false) -> void:
	if g.get("kampaus") == "mummo":
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radius = 0.019
	sm.height = 0.038
	sm.radial_segments = 8
	sm.rings = 5
	mm.mesh = sm
	var pts: Array[Vector3] = []
	var n := 260
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var rr := sqrt(1.0 - y * y)
		var th := PI * (3.0 - sqrt(5.0)) * i
		var d := Vector3(cos(th) * rr, y, sin(th) * rr)
		# Niska peittyy takaa alas asti (d.y -0,6), ohimoilla korvan yläpuolelle; kasvot, korvat ja leuka vapaiksi.
		if d.y < (-0.6 if d.z > 0.45 else -0.15) or (d.z < -0.2 and d.y < 0.42) or (d.y < 0.1 and absf(d.x) > 0.6 and d.z < 0.3):
			continue
		if under_hat and d.y > 0.35:
			continue
		pts.append(d)
	mm.instance_count = pts.size()
	for i in pts.size():
		var d: Vector3 = pts[i]
		var p := Vector3(d.x * 0.094, d.y * 0.11, d.z * 0.104)
		var s := 0.85 + 0.35 * fmod(i * 0.618, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * s), p))
		mm.set_instance_color(i, col.darkened(0.12 * fmod(i * 0.37, 1.0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.85
	mi.material_override = mat
	mi.scale = Vector3.ONE * k
	attach_head(g, mi, Vector3(0, 0.088, -0.01) * k, k)
	g.set_meta("permis", true)  # hattu kiharoiden päällä (lakit.gd huopahattu)


## --- Lisäosien sovitus pintaan ---------------------------------------------------------------------------------------
## Viikset, otsasuortuva ja sotilaspuvun osat mitoitettiin alun perin vanhalle hahmomallille kiinteillä siirroilla, ja
## MPFB-vartalolla ne jäivät ihon sisään tai leijumaan (2026-12-22: viikset huulen sisällä, suortuva päälaella, vyö
## renkaana vartalon ympärillä). Nyt paikat lasketaan hahmon omasta verkosta: surface_points ja surface_tris antavat
## pinnan lepoasennossa, ja osa kiinnitetään luuhun kohtaan, joka on mitattu pinnasta. ASU_LOKI=1 tulostaa mitat.
const PINTA_VARTALO := 0  # iho (ei vaatteita)
const PINTA_PAITA := 1  # näkyvä paita
const PINTA_KAIKKI := 2  # iho, paita ja housut
const PINTA_HIUKSET := 3  # näkyvät hiukset


## Hahmon näkyvät verkot lajin mukaan: [[MeshInstance3D, kanta, origo], ...] hahmon akseleille ja mittakaavaan.
static func _pinta_verkot(c: Node3D, osat: int) -> Array:
	var sk: Skeleton3D = c.skeleton
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body: MeshInstance3D = null
	for n in sk.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m: MeshInstance3D = n
			if String(m.name).trim_prefix("Human_") == "Body":
				body = m
				break
			if body == null or m.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0):
				body = m
	var out: Array = []
	for n in sk.get_children():
		if not n is MeshInstance3D:
			continue
		var mi: MeshInstance3D = n
		if mi.mesh == null or not mi.visible:
			continue
		var nm := String(mi.name).trim_prefix("Human_")
		var laji := -1
		if mi.has_meta("hair_press"):
			laji = PINTA_HIUKSET
		elif mi == body:
			laji = PINTA_VARTALO
		elif nm.begins_with("Shirt_"):
			laji = PINTA_PAITA
		elif nm.begins_with("Pants_"):
			laji = PINTA_KAIKKI
		if laji < 0 or (osat == PINTA_KAIKKI and laji == PINTA_HIUKSET) or (osat != PINTA_KAIKKI and laji != osat):
			continue
		out.append([mi, mb * mi.transform.basis, mb * mi.transform.origin])
	return out


## Hahmon pinnan pisteet lepoasennossa hahmon akseleilla ja mittakaavassa (-Z eteen, +X hahmon oikea, +Y ylös), vain
## laatikosta keski ± puoli. Sama kehys kuin rest_origin(c, luu): c.attach(luu, n, p - rest_origin(c, luu)) vie solmun
## pisteeseen p, ja luu kantaa sen siitä eteenpäin.
static func surface_points(c: Node3D, osat: int, keski: Vector3, puoli: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for e: Array in _pinta_verkot(c, osat):
		var mi: MeshInstance3D = e[0]
		var xb: Basis = e[1]
		var org: Vector3 = e[2]
		for si in mi.mesh.get_surface_count():
			for v in (mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var q: Vector3 = xb * v + org
				if absf(q.x - keski.x) < puoli.x and absf(q.y - keski.y) < puoli.y and absf(q.z - keski.z) < puoli.z:
					out.append(q)
	return out


## Pinnan kolmiot (kolme pistettä per kolmio) samassa kehyksessä; kolmio on mukana, jos sen ensimmäinen kärki on
## laatikossa keski ± puoli. Tarkkaan näytteenottoon (_sade_z): harvan verkon (hiukset, paita) pinta kärkien välistä.
static func surface_tris(c: Node3D, osat: int, keski: Vector3, puoli: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for e: Array in _pinta_verkot(c, osat):
		var mi: MeshInstance3D = e[0]
		var xb: Basis = e[1]
		var org: Vector3 = e[2]
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
			var n := ix.size() if not ix.is_empty() else vs.size()
			var i := 0
			while i + 2 < n:
				var a: Vector3 = xb * vs[ix[i] if not ix.is_empty() else i] + org
				if absf(a.x - keski.x) < puoli.x and absf(a.y - keski.y) < puoli.y and absf(a.z - keski.z) < puoli.z:
					out.append(a)
					out.append(xb * vs[ix[i + 1] if not ix.is_empty() else i + 1] + org)
					out.append(xb * vs[ix[i + 2] if not ix.is_empty() else i + 2] + org)
				i += 3
	return out


## Luun paikka surface_points-kehyksessä. siirto = true: attach-paikka (Character.attach lisää MPFB-hahmolle saman
## siirron runkoluille), false: luun oma lepopaikka (vastaa Character.bone_position-arvojen erotuksia).
static func rest_origin(c: Node3D, bone: String, siirto := true) -> Vector3:
	var sk: Skeleton3D = c.skeleton
	var rest: Vector3 = sk.get_bone_global_rest(sk.find_bone(bone)).origin
	var kind: String = c.get("_mpfb_kind") if c.get("_mpfb_kind") != null else ""
	if siirto and kind != "":
		rest += MpfbRig.attach_shift(sk, bone, kind)
	return (c.model.transform * sk.transform).basis * rest


## Etupinta (pienin z) kohdassa (x, y) pisteistä: neliö ± r, sädettä kasvatetaan, kunnes kohdalta löytyy pintaa.
static func _etupinta_z(pts: PackedVector3Array, x: float, y: float, r: float) -> float:
	for k in 4:
		var z := INF
		for q in pts:
			if absf(q.x - x) < r and absf(q.y - y) < r:
				z = minf(z, q.z)
		if z != INF:
			return z
		r *= 2.0
	return 0.0


## Etupinta kohdassa (x, y) kolmioista: +Z:n suuntaisen säteen etummaisin osuma. INF, jos kohdalla ei ole pintaa.
static func _sade_z(tris: PackedVector3Array, x: float, y: float) -> float:
	var z := INF
	var i := 0
	var n := tris.size()
	while i + 2 < n:
		var a := tris[i]
		var b := tris[i + 1]
		var c := tris[i + 2]
		i += 3
		if (x < a.x and x < b.x and x < c.x) or (x > a.x and x > b.x and x > c.x) or (y < a.y and y < b.y and y < c.y) or (y > a.y and y > b.y and y > c.y):
			continue
		var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
		if absf(d) < 1e-12:
			continue
		var u := ((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / d
		var v := ((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / d
		var w := 1.0 - u - v
		if u < -0.001 or v < -0.001 or w < -0.001:
			continue
		z = minf(z, u * a.z + v * b.z + w * c.z)
	return z


## Etupinta kolmioista, varalla pisteistä (kohta verkon reunan ulkopuolella).
static func _pinta_z(tris: PackedVector3Array, pts: PackedVector3Array, x: float, y: float, r := 0.008) -> float:
	var z := _sade_z(tris, x, y)
	return z if z != INF else _etupinta_z(pts, x, y, r)


## Yläpinta (suurin y) kohdassa (x, z) pisteistä, kuten _etupinta_z.
static func _ylapinta_y(pts: PackedVector3Array, x: float, z: float, r: float) -> float:
	for k in 4:
		var y := -INF
		for q in pts:
			if absf(q.x - x) < r and absf(q.z - z) < r:
				y = maxf(y, q.y)
		if y != -INF:
			return y
		r *= 2.0
	return 0.0


## Kasvojen keskilinjan kiintopisteet surface_points-kehyksessä: top (päälaki), nose (nenänpää: y ja z), sub (nenän
## alus: kohta, jossa nenän alapinta taittuu ylähuuleksi), lip (ylähuulen harja), brow (kulmakaaren harja nenänjuuren
## yläpuolella), brow_z ja eye (silmien korkeus). Profiili luetaan 2 mm välein ihon etupinnasta; jos muoto ei löydy,
## käytetään tyypillisiä välejä.
static func face_marks(c: Node3D) -> Dictionary:
	var o := rest_origin(c, "Head")
	var keski := o + Vector3(0, 0.08, -0.05)
	var puoli := Vector3(0.02, 0.17, 0.13)
	var pts := surface_points(c, PINTA_VARTALO, keski, puoli)
	var tris := surface_tris(c, PINTA_VARTALO, keski, puoli)
	var top := -INF
	for q in pts:
		top = maxf(top, q.y)
	var ys := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var y := top - 0.05
	while y > top - 0.27:
		ys.append(y)
		zs.append(_pinta_z(tris, pts, o.x, y, 0.004))
		y -= 0.002
	var n := ys.size()
	var i_n := 0  # nenänpää: etummaisin piste kasvojen keskikorkeudella
	for i in n:
		if ys[i] < top - 0.10 and ys[i] > top - 0.20 and (zs[i] < zs[i_n] or ys[i_n] >= top - 0.10):
			i_n = i
	var i_s := i_n  # nenän alus: alapinta painuu jyrkästi taakse, kunnes taittuu lähes pystyksi ylähuuleksi
	for i in range(i_n + 1, mini(i_n + 16, n)):
		i_s = i
		if zs[i] - zs[i_n] > 0.005 and zs[i] - zs[i - 1] < 0.0012:
			break
	var i_l := mini(i_s + 3, n - 1)  # ylähuulen harja: etummaisin kohta nenän aluksen alla (ennen alahuulta)
	for i in range(i_s + 3, mini(i_s + 12, n)):
		if zs[i] < zs[i_l]:
			i_l = i
	var i_j := i_n  # nenänjuuri (syvin kohta nenänpään yläpuolella)
	for i in range(i_n - 1, maxi(i_n - 35, 0), -1):
		if zs[i] >= zs[i_j]:
			i_j = i
		elif zs[i] < zs[i_j] - 0.0008:
			break
	var i_b := i_j  # kulmakaari
	for i in range(i_j - 1, maxi(i_j - 16, 0), -1):
		if zs[i] <= zs[i_b]:
			i_b = i
		elif zs[i] > zs[i_b] + 0.0008:
			break
	var nose := Vector2(ys[i_n], zs[i_n])
	var sub: float = ys[i_s]
	var lip: float = ys[i_l]
	var brow: float = ys[i_b]
	if nose.x - sub < 0.004 or nose.x - sub > 0.03:
		sub = nose.x - 0.012
	if sub - lip < 0.006 or sub - lip > 0.026:
		lip = sub - 0.016
	if brow - nose.x < 0.03 or brow - nose.x > 0.085:
		brow = nose.x + 0.055
	return {"top": top, "nose": nose, "sub": sub, "lip": lip, "brow": brow, "brow_z": _pinta_z(tris, pts, o.x, brow, 0.004),
		"eye": brow - 0.014}


## Charlie Chaplinin hammasharjaviikset nenän alle: pystyt karvakaistat vierekkäin nenän aluksesta ylähuulen yläosaan
## (ei huulelle asti: huuli liikkuu ilmeissä, viikset eivät). Jokainen kaista sovitetaan kasvojen pintaan: syvyys,
## huulen kaltevuus ja kaarevuus sivuille, joten viikset eivät jää ihon sisään eivätkä leiju eri kokoisilla päillä.
static func add_chaplin(c: Node3D) -> void:
	if MpfbParta.hahmolle(c, "chaplin", Color(0.05, 0.045, 0.04)) != null:
		return
	var o := rest_origin(c, "Head")
	var fm := face_marks(c)
	var keski := Vector3(o.x, float(fm.sub), o.z - 0.08)
	var puoli := Vector3(0.05, 0.04, 0.09)
	var pts := surface_points(c, PINTA_VARTALO, keski, puoli)
	var tris := surface_tris(c, PINTA_VARTALO, keski, puoli)
	var m := Node3D.new()
	var black := Color(0.04, 0.035, 0.03)
	var y1: float = float(fm.sub) - 0.0005  # yläreuna heti nenän alla
	var h := clampf(y1 - (float(fm.lip) + 0.006), 0.008, 0.013)
	var y0 := y1 - h
	var ym := (y0 + y1) * 0.5
	var w := 0.038
	var n := 7
	for k in n:
		var u := (k - (n - 1) / 2.0) / ((n - 1) / 2.0)  # -1..1 reunasta reunaan
		var x := o.x + u * (w - w / n) * 0.5
		var zt := _pinta_z(tris, pts, x, y1, 0.004)
		var zb := _pinta_z(tris, pts, x, y0, 0.004)
		var zm := minf(_pinta_z(tris, pts, x, ym, 0.004), (zt + zb) * 0.5)
		var pitch := atan2(zt - zb, h)  # huulen kaltevuus: yläreuna syvemmällä
		var yaw := -atan((_pinta_z(tris, pts, x + 0.006, ym, 0.004) - _pinta_z(tris, pts, x - 0.006, ym, 0.004)) / 0.012)
		var hk := h * (1.0 - 0.14 * u * u)  # reunakaistat hieman lyhyemmät: pyöristetyt kulmat
		B.mesh(m, B.boxm(Vector3(w / n * 1.25, hk, 0.006)), Vector3(x, y1 - hk * 0.5, zm - 0.001) - o,
			black if k % 2 == 0 else black.lightened(0.05), Vector3(rad_to_deg(pitch), rad_to_deg(yaw), 0))
	if OS.has_environment("ASU_LOKI"):
		print("ASU viikset: nenän alus %.3f, ylähuuli %.3f, korkeus %.3f (pään attach-paikasta)" % [float(fm.sub) - o.y, float(fm.lip) - o.y, h])
	c.attach("Head", m, Vector3.ZERO)


## Otsalle vinosti kammattu kiiltävä suortuva: hiusrajasta hahmon oikealta ohimolta alkava kiila, joka laskee otsan
## poikki vasemman kulmakarvan yläpuolelle (katsojasta: vasemmalta ylhäältä oikealle alas). Kiila on pinnan myötäinen
## levy: yläreuna on hiusten reunan päällä ja alareuna otsan iholla, ja jokainen piste on hiusten tai ihon etupinnalla
## (säde kolmioihin, _pinta_z) tai niiden välisellä suoralla, joten suortuva roikkuu tukasta otsalle eikä jää tukan
## sisään. Aiempi pallojono näkyi mustassa tukassa vain nyppyinä hiusrajalla (2026-12-22). Lyhyt tukka pohjana.
static func add_fringe(c: Node3D, col: Color) -> void:
	var o := rest_origin(c, "Head")
	var fm := face_marks(c)
	var keski := Vector3(o.x, float(fm.top) - 0.08, o.z - 0.05)
	var puoli := Vector3(0.12, 0.11, 0.13)
	var hair := surface_points(c, PINTA_HIUKSET, keski, puoli)
	var all := surface_points(c, PINTA_VARTALO, keski, puoli)
	all.append_array(hair)
	var tris := surface_tris(c, PINTA_VARTALO, keski, puoli)
	tris.append_array(surface_tris(c, PINTA_HIUKSET, keski, puoli))
	var hl := float(fm.top) - 0.055  # hiusraja otsalla: hiusten alin piste edessä keskellä
	var alin := INF
	for q in hair:
		if absf(q.x - o.x) < 0.03 and q.z < o.z - 0.05:
			alin = minf(alin, q.y)
	if alin != INF:
		hl = clampf(alin, float(fm.brow) + 0.025, float(fm.top) - 0.03)
	var x_o := o.x + 0.055  # hahmon oikea ohimo: suortuva lähtee jakaukselta
	var x_v := o.x - 0.06  # vasen ohimo: kärki
	var y_yla := hl + 0.012  # yläreuna hiusten reunan päällä: sauma jää tukkaan
	var y_karki := float(fm.brow) + 0.01  # kärki kulmakarvan yläpuolella
	var nx := 10
	var ny := 4
	var g: Array = []
	for i in nx + 1:
		var u := i / float(nx)
		var x := lerpf(x_o, x_v, u)
		var y_ala := lerpf(hl - 0.002, y_karki, pow(u, 0.85)) - 0.003 * sin(PI * u)  # alareuna: kevyt kaari
		var z_yla := _pinta_z(tris, all, x, y_yla, 0.01) - 0.003
		var z_ala := _pinta_z(tris, all, x, y_ala, 0.01) - 0.005
		var sarake := PackedVector3Array()
		for j in ny + 1:
			var v := j / float(ny)
			var y := lerpf(y_yla, y_ala, v)
			sarake.append(Vector3(x, y, minf(_pinta_z(tris, all, x, y, 0.01) - 0.004, lerpf(z_yla, z_ala, v))) - o)
		g.append(sarake)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.35
	mat.metallic = 0.1
	var f := Node3D.new()
	f.add_child(_ruudukko_verkko(g, Vector3(0, 0, 0.009), mat))
	if OS.has_environment("ASU_LOKI"):
		print("ASU suortuva: hiusraja %.3f, yläreuna %.3f, kärki %.3f, x %.3f…%.3f (pään attach-paikasta)" % [hl - o.y, y_yla - o.y,
			y_karki - o.y, x_o - o.x, x_v - o.x])
	c.attach("Head", f, Vector3.ZERO)


## Poikkileikkauksen säteet: pisteet korkeusvälillä [y0, y1] keskipisteen c2 (x, z) ympärillä, n sektoria (0 = edessä
## -Z, kasvaa hahmon oikealle +X). Tyhjä sektori saa naapuriensa arvon, ja säteet tasataan (ei kuoppia). rmax rajaa
## pois kädet ja muut kaukaiset pisteet.
static func _rengas_sateet(pts: PackedVector3Array, c2: Vector2, y0: float, y1: float, n: int, rmax: float) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(n)
	r.fill(-1.0)
	for q in pts:
		if q.y < y0 or q.y > y1:
			continue
		var d := Vector2(q.x - c2.x, q.z - c2.y)
		var rr := d.length()
		if rr > rmax or rr < 0.001:
			continue
		var i := posmod(int(round(atan2(d.x, -d.y) / TAU * n)), n)
		r[i] = maxf(r[i], rr)
	return _rengas_tayta(r)


static func _rengas_tayta(r: PackedFloat32Array) -> PackedFloat32Array:
	var n := r.size()
	var src := r.duplicate()
	var out := r.duplicate()
	for i in n:
		if src[i] >= 0.0:
			continue
		var a := -1.0
		var b := -1.0
		for k in range(1, n):
			if a < 0.0 and src[posmod(i - k, n)] >= 0.0:
				a = src[posmod(i - k, n)]
			if b < 0.0 and src[posmod(i + k, n)] >= 0.0:
				b = src[posmod(i + k, n)]
		out[i] = (a + b) * 0.5 if a >= 0.0 and b >= 0.0 else maxf(maxf(a, b), 0.08)
	var sm := out.duplicate()
	for i in n:
		sm[i] = maxf(out[i], (out[posmod(i - 1, n)] + out[i] + out[posmod(i + 1, n)]) / 3.0)
	return sm


## Renkaan pisteet: keskipiste c2 (x, z), korkeus y, säteet + lisa.
static func _rengas_pisteet(c2: Vector2, y: float, radii: PackedFloat32Array, lisa: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := radii.size()
	for i in n:
		var a := TAU * i / n
		out.append(Vector3(c2.x + sin(a) * (radii[i] + lisa), y, c2.y - cos(a) * (radii[i] + lisa)))
	return out


## Kolmio annetuilla normaaleilla; kiertosuunta valitaan normaalin mukaan (Godotissa etupuoli on myötäpäivään).
static func _nauha_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (c - a).cross(b - a).dot(na + nb + nc) < 0.0:
		var t := b
		b = c
		c = t
		var tn := nb
		nb = nc
		nc = tn
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)


static func _kangas_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	return m


## Kaistale kahden renkaan välissä (ala- ja yläreunan ulkopinnan pisteet, sama määrä ja järjestys): ulkopinta, sisäpinta
## paksuuden verran keskelle päin sekä ylä- ja alareuna. Vyö, kaulus ja muut vartaloa kiertävät nauhat.
static func _nauha_verkko(ala: PackedVector3Array, yla: PackedVector3Array, paksuus: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ala.size()
	var ca := Vector3.ZERO
	var cb := Vector3.ZERO
	for i in n:
		ca += ala[i] / n
		cb += yla[i] / n
	var ia := PackedVector3Array()
	var ib := PackedVector3Array()
	var na := PackedVector3Array()
	var nb := PackedVector3Array()
	for i in n:
		var ra := Vector3(ala[i].x - ca.x, 0, ala[i].z - ca.z).normalized()
		var rb := Vector3(yla[i].x - cb.x, 0, yla[i].z - cb.z).normalized()
		na.append(ra)
		nb.append(rb)
		ia.append(ala[i] - ra * paksuus)
		ib.append(yla[i] - rb * paksuus)
	for i in n:
		var j := (i + 1) % n
		_nauha_tri(st, ala[i], ala[j], yla[j], na[i], na[j], nb[j])  # ulkopinta
		_nauha_tri(st, ala[i], yla[j], yla[i], na[i], nb[j], nb[i])
		_nauha_tri(st, ia[i], ia[j], ib[j], -na[i], -na[j], -nb[j])  # sisäpinta
		_nauha_tri(st, ia[i], ib[j], ib[i], -na[i], -nb[j], -nb[i])
		_nauha_tri(st, yla[i], yla[j], ib[j], Vector3.UP, Vector3.UP, Vector3.UP)  # yläreuna
		_nauha_tri(st, yla[i], ib[j], ib[i], Vector3.UP, Vector3.UP, Vector3.UP)
		_nauha_tri(st, ala[i], ala[j], ia[j], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)  # alareuna
		_nauha_tri(st, ala[i], ia[j], ia[i], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _kangas_mat(col)
	return mi


## Verkko pisteruudukosta g[sarake][rivi] (etupinta) ja reunat syvyyden verran taaksepäin: pinnan myötäinen levy, joka
## ei näytä paperilta sivusta. Jäykille osille (otsasuortuva); paidan mukana venyvät palat tehdään _sk_pala:lla.
static func _ruudukko_verkko(g: Array, syvyys: Vector3, mat: Material) -> MeshInstance3D:
	var nx := g.size() - 1
	var ny: int = (g[0] as PackedVector3Array).size() - 1
	var taakse := syvyys.normalized()
	var nrm: Array = []
	for i in nx + 1:
		var sarake := PackedVector3Array()
		for j in ny + 1:
			var tx: Vector3 = g[mini(i + 1, nx)][j] - g[maxi(i - 1, 0)][j]
			var ty: Vector3 = g[i][mini(j + 1, ny)] - g[i][maxi(j - 1, 0)]
			var n := ty.cross(tx).normalized()
			sarake.append(n if n.dot(taakse) <= 0.0 else -n)
		nrm.append(sarake)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in nx:
		for j in ny:
			_nauha_tri(st, g[i][j], g[i + 1][j], g[i + 1][j + 1], nrm[i][j], nrm[i + 1][j], nrm[i + 1][j + 1])
			_nauha_tri(st, g[i][j], g[i + 1][j + 1], g[i][j + 1], nrm[i][j], nrm[i + 1][j + 1], nrm[i][j + 1])
	var pc: Vector3 = ((g[0][0] as Vector3) + (g[nx][ny] as Vector3)) * 0.5
	var reuna := _ruudukon_reuna(nx, ny)
	for k in reuna.size():
		var e0: Vector2i = reuna[k]
		var e1: Vector2i = reuna[(k + 1) % reuna.size()]
		var a: Vector3 = g[e0.x][e0.y]
		var b: Vector3 = g[e1.x][e1.y]
		if a.distance_squared_to(b) < 1e-10:
			continue
		var ulos := _reunan_normaali(a, b, pc, taakse)
		_nauha_tri(st, a, b, b + syvyys, ulos, ulos, ulos)
		_nauha_tri(st, a, b + syvyys, a + syvyys, ulos, ulos, ulos)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Ruudukon reunan pisteet kiertäen (sarake, rivi).
static func _ruudukon_reuna(nx: int, ny: int) -> Array:
	var reuna: Array = []
	for i in nx + 1:
		reuna.append(Vector2i(i, 0))
	for j in range(1, ny + 1):
		reuna.append(Vector2i(nx, j))
	for i in range(nx - 1, -1, -1):
		reuna.append(Vector2i(i, ny))
	for j in range(ny - 1, 0, -1):
		reuna.append(Vector2i(0, j))
	return reuna


## Reunan janan a–b ulospäin osoittava normaali levyn tasossa (pois keskipisteestä pc, kohtisuoraan syvyyssuuntaa).
static func _reunan_normaali(a: Vector3, b: Vector3, pc: Vector3, taakse: Vector3) -> Vector3:
	var suunta := (b - a).normalized()
	var ulos := (a + b) * 0.5 - pc
	ulos -= suunta * ulos.dot(suunta)
	ulos -= taakse * ulos.dot(taakse)
	return ulos.normalized() if ulos.length_squared() > 1e-12 else -taakse


## --- Paidan mukana liikkuvat osat ---
## Rinnan kangaspalat (taskut, läpät, napituslista ja napit) ovat verkko, jonka kärjet saavat lähimmän paidan kärjen
## luut ja painot: pala liikkuu ja venyy paidan mukana kaikissa asennoissa. Jäykkä kiinnitys rintaluuhun osui vain
## lepoasennossa (T-asento): kun kädet laskevat, rinnan pinta siirtyy sentin tai kaksi ja taskut jäivät osin paidan
## alle (2026-12-22, kuvat). Rakentaja: _sk_alku → _sk_pala ja _sk_nappi → _sk_valmis. Paikat annetaan samassa
## kehyksessä kuin surface_points (hahmon akselit, lepoasento). Palauttaa tyhjän, jos hahmolla ei ole luutettua paitaa
## tai vartaloa alueella keski ± puoli.
static func _sk_alku(c: Node3D, keski: Vector3, puoli: Vector3) -> Dictionary:
	var lahteet := _pinta_verkot(c, PINTA_PAITA)
	if lahteet.is_empty():
		lahteet = _pinta_verkot(c, PINTA_VARTALO)
	if lahteet.is_empty():
		return {}
	var mi: MeshInstance3D = lahteet[0][0]
	var xb: Basis = lahteet[0][1]
	var org: Vector3 = lahteet[0][2]
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if mi.skin == null or arr[Mesh.ARRAY_BONES] == null or arr[Mesh.ARRAY_WEIGHTS] == null or vs.is_empty():
		return {}
	var kp := PackedVector3Array()  # ehdokkaat: paidan kärjet alueella
	var ki := PackedInt32Array()  # ja niiden indeksit verkossa
	for i in vs.size():
		var q: Vector3 = xb * vs[i] + org
		if absf(q.x - keski.x) < puoli.x and absf(q.y - keski.y) < puoli.y and absf(q.z - keski.z) < puoli.z:
			kp.append(q)
			ki.append(i)
	if kp.is_empty():
		return {}
	var luut: Variant = arr[Mesh.ARRAY_BONES]
	return {"mi": mi, "xb": xb, "org": org, "luut": luut, "painot": arr[Mesh.ARRAY_WEIGHTS], "n": int(luut.size() / vs.size()),
		"kp": kp, "ki": ki, "v": [], "nr": [], "c": [], "b": [], "w": [], "i": []}


## Luut ja painot pisteelle p: kolmen lähimmän paidan kärjen painot etäisyydellä painotettuna, suurimmat sk.n luuta
## (summa 1). Yksi lähin kärki riittäisi keskellä rintaa, mutta kainalon lähellä vierekkäiset kärjet liikkuvat eri
## tavoin ja palan kulma nousi piikiksi. Palauttaa [luut, painot].
static func _sk_painot(sk: Dictionary, p: Vector3) -> Array:
	var kp: PackedVector3Array = sk.kp
	var i0 := -1
	var i1 := -1
	var i2 := -1
	var d0 := INF
	var d1 := INF
	var d2 := INF
	for i in kp.size():
		var dd := kp[i].distance_squared_to(p)
		if dd < d0:
			d2 = d1
			i2 = i1
			d1 = d0
			i1 = i0
			d0 = dd
			i0 = i
		elif dd < d1:
			d2 = d1
			i2 = i1
			d1 = dd
			i1 = i
		elif dd < d2:
			d2 = dd
			i2 = i
	var nb: int = sk.n
	var ki: PackedInt32Array = sk.ki
	var summa := {}
	for e: Array in [[i0, d0], [i1, d1], [i2, d2]]:
		if int(e[0]) < 0:
			continue
		var paino := 1.0 / (sqrt(float(e[1])) + 0.002)
		var lahde: int = ki[int(e[0])] * nb
		for j in nb:
			var luu := int(sk.luut[lahde + j])
			var w := float(sk.painot[lahde + j]) * paino
			if w > 0.0:
				summa[luu] = float(summa.get(luu, 0.0)) + w
	var luut: Array = summa.keys()
	luut.sort_custom(func(a: int, b: int) -> bool: return float(summa[a]) > float(summa[b]))
	var ob := PackedInt32Array()
	var ow := PackedFloat32Array()
	var yht := 0.0
	for j in nb:
		ob.append(int(luut[j]) if j < luut.size() else 0)
		ow.append(float(summa[luut[j]]) if j < luut.size() else 0.0)
		yht += ow[j]
	for j in nb:
		ow[j] = ow[j] / yht if yht > 0.0 else (1.0 if j == 0 else 0.0)
	return [ob, ow]


## Kärki paikkaan p normaalilla n ja värillä; luut ja painot pw (_sk_painot). Palauttaa kärjen indeksin.
static func _sk_karki(sk: Dictionary, p: Vector3, n: Vector3, col: Color, pw: Array) -> int:
	var v: Array = sk.v
	v.append(p)
	(sk.nr as Array).append(n)
	(sk.c as Array).append(col)
	(sk.b as Array).append_array(Array(pw[0] as PackedInt32Array))
	(sk.w as Array).append_array(Array(pw[1] as PackedFloat32Array))
	return v.size() - 1


## Kolmio kärjistä; kiertosuunta valitaan kärkien normaalien mukaan (kuten _nauha_tri).
static func _sk_kolmio(sk: Dictionary, a: int, b: int, c: int) -> void:
	var v: Array = sk.v
	var nr: Array = sk.nr
	var pa: Vector3 = v[a]
	if ((v[c] as Vector3) - pa).cross((v[b] as Vector3) - pa).dot((nr[a] as Vector3) + (nr[b] as Vector3) + (nr[c] as Vector3)) < 0.0:
		var t := b
		b = c
		c = t
	(sk.i as Array).append_array([a, b, c])


## Pinnan myötäinen kangaspala (tasku, läppä, napituslista): (nx + 1) × (ny + 1) ruudukko alueelle x0..x0+w, y0..y0+h,
## jokainen piste pinnan etupuolella etäisyydellä irti, ja reunat käännetty pintaa kohti (pala ei leiju sivulta).
static func _sk_pala(sk: Dictionary, tris: PackedVector3Array, pts: PackedVector3Array, x0: float, y0: float, w: float, h: float,
		nx: int, ny: int, irti: float, col: Color) -> void:
	var g: Array = []  # [sarake][rivi] paikka
	var kk: Array = []  # luut ja painot (_sk_painot)
	for i in nx + 1:
		var sarake := PackedVector3Array()
		var ks: Array = []
		for j in ny + 1:
			var x := x0 + w * i / nx
			var y := y0 + h * j / ny
			var z := _pinta_z(tris, pts, x, y, 0.012)
			ks.append(_sk_painot(sk, Vector3(x, y, z)))
			sarake.append(Vector3(x, y, z - irti))
		g.append(sarake)
		kk.append(ks)
	var idx: Array = []
	for i in nx + 1:
		var rivi := PackedInt32Array()
		for j in ny + 1:
			var tx: Vector3 = g[mini(i + 1, nx)][j] - g[maxi(i - 1, 0)][j]
			var ty: Vector3 = g[i][mini(j + 1, ny)] - g[i][maxi(j - 1, 0)]
			var n := ty.cross(tx).normalized()
			rivi.append(_sk_karki(sk, g[i][j], n if n.z <= 0.0 else -n, col, kk[i][j]))
		idx.append(rivi)
	for i in nx:
		for j in ny:
			_sk_kolmio(sk, idx[i][j], idx[i + 1][j], idx[i + 1][j + 1])
			_sk_kolmio(sk, idx[i][j], idx[i + 1][j + 1], idx[i][j + 1])
	var pc: Vector3 = ((g[0][0] as Vector3) + (g[nx][ny] as Vector3)) * 0.5
	var syvyys := Vector3(0, 0, irti + 0.004)
	var sivu := col.darkened(0.15)
	var reuna := _ruudukon_reuna(nx, ny)
	for k in reuna.size():
		var e0: Vector2i = reuna[k]
		var e1: Vector2i = reuna[(k + 1) % reuna.size()]
		var a: Vector3 = g[e0.x][e0.y]
		var b: Vector3 = g[e1.x][e1.y]
		var ulos := _reunan_normaali(a, b, pc, Vector3(0, 0, 1))
		var ka: Array = kk[e0.x][e0.y]
		var kb: Array = kk[e1.x][e1.y]
		var i0 := _sk_karki(sk, a, ulos, sivu, ka)
		var i1 := _sk_karki(sk, b, ulos, sivu, kb)
		var i2 := _sk_karki(sk, b + syvyys, ulos, sivu, kb)
		var i3 := _sk_karki(sk, a + syvyys, ulos, sivu, ka)
		_sk_kolmio(sk, i0, i1, i2)
		_sk_kolmio(sk, i0, i2, i3)


## Nappi pinnalle kohtaan (x, y): matala kahdeksankulmainen kiekko, etupinta etäisyydellä irti pinnasta. Kaikki kärjet
## saavat keskikohdan painot, joten nappi pysyy jäykkänä ja kulkee paidan mukana.
static func _sk_nappi(sk: Dictionary, tris: PackedVector3Array, pts: PackedVector3Array, x: float, y: float, r: float, irti: float,
		col: Color) -> void:
	var z := _pinta_z(tris, pts, x, y, 0.012)
	var k := _sk_painot(sk, Vector3(x, y, z))
	var etu := z - irti
	var sivu := col.darkened(0.25)
	var keski := _sk_karki(sk, Vector3(x, y, etu - 0.0015), Vector3(0, 0, -1), col, k)
	var n := 8
	var keha := PackedInt32Array()
	for i in n:
		var a := TAU * i / n
		keha.append(_sk_karki(sk, Vector3(x + cos(a) * r, y + sin(a) * r, etu), Vector3(cos(a) * 0.4, sin(a) * 0.4, -0.9).normalized(), col, k))
	for i in n:
		_sk_kolmio(sk, keski, keha[i], keha[(i + 1) % n])
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var d := Vector3(cos((a0 + a1) * 0.5), sin((a0 + a1) * 0.5), 0)
		var p0 := Vector3(x + cos(a0) * r, y + sin(a0) * r, etu)
		var p1 := Vector3(x + cos(a1) * r, y + sin(a1) * r, etu)
		var q0 := _sk_karki(sk, p0, d, sivu, k)
		var q1 := _sk_karki(sk, p1, d, sivu, k)
		var q2 := _sk_karki(sk, p1 + Vector3(0, 0, 0.006), d, sivu, k)
		var q3 := _sk_karki(sk, p0 + Vector3(0, 0, 0.006), d, sivu, k)
		_sk_kolmio(sk, q0, q1, q2)
		_sk_kolmio(sk, q0, q2, q3)


## Rakentajan verkko valmiiksi: luutettu MeshInstance3D paidan lapsena (sama luuranko ja skin, värit kärjissä). Paidan
## lapsena pala piiloutuu paidan mukana, eikä se ole luurangon suora lapsi (vartalon verkkoja läpikäyvä koodi ei näe sitä).
static func _sk_valmis(sk: Dictionary, nimi: String) -> MeshInstance3D:
	var src: MeshInstance3D = sk.mi
	var inv: Basis = (sk.xb as Basis).inverse()
	var org: Vector3 = sk.org
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	for p: Vector3 in sk.v:
		vs.append(inv * (p - org))
	for n: Vector3 in sk.nr:
		ns.append((inv * n).normalized())
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_COLOR] = PackedColorArray(sk.c as Array)
	arr[Mesh.ARRAY_BONES] = PackedInt32Array(sk.b as Array)
	arr[Mesh.ARRAY_WEIGHTS] = PackedFloat32Array(sk.w as Array)
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array(sk.i as Array)
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if int(sk.n) == 8 else 0)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = am
	mi.material_override = mat
	mi.skin = src.skin
	src.add_child(mi)
	mi.skeleton = NodePath("../..")  # paita on luurangon lapsi
	return mi


## Ruskea venäläinen sotilaspuku (gymnastjorka): pystykaulus, olkalaput punaisin reunoin, napitetut rintataskut,
## nahkavyö messinkisoljella ja käsivarsinauha. Paidan ja housujen värit tulevat lookista (shirt, pants, shoes).
## Kaikki osat sovitetaan hahmon omaan pintaan (surface_points, lepoasento) ja kiinnitetään luuhun: kaulus nousee
## paidan kaula-aukon reunasta kaulan ympärille, vyö kiertää vyötärön poikkileikkausta, olkalaput lepäävät olan päällä
## ja taskut myötäilevät rintaa. Yksivärinen hahmo (iho = paita, esim. pronssipatsas) saa osat samalla värillä.
static func add_army_uniform(c: Node3D, look: Dictionary = {}) -> void:
	var khaki: Color = look.get("shirt", Color(0.4, 0.31, 0.19))
	var yksi: bool = look.has("skin") and look.has("shirt") and look.skin == look.shirt
	var leather := khaki if yksi else Color(0.24, 0.14, 0.07)
	var brass := khaki if yksi else Color(0.8, 0.62, 0.25)
	var red := khaki if yksi else Color(0.55, 0.08, 0.08)
	var loki := OS.has_environment("ASU_LOKI")
	var o_n := rest_origin(c, "neck_01")
	var o_3 := rest_origin(c, "spine_03")
	var o_1 := rest_origin(c, "spine_01")
	# --- Kaulus: alareuna paidan kaula-aukon reunassa, yläreuna 3,5 cm ylempänä kaulan ympärillä ---
	var iho := surface_points(c, PINTA_VARTALO, o_n + Vector3(0, 0.03, 0), Vector3(0.13, 0.13, 0.14))
	var paita := surface_points(c, PINTA_PAITA, o_n, Vector3(0.2, 0.16, 0.18))
	var yn := o_n.y + 0.03  # kaulan kapein kohta: pienin puolileveys pään ja hartioiden välissä
	var kapein := INF
	var zmin := 0.0
	var zmax := 0.0
	for k in 14:
		var ya := o_n.y - 0.03 + k * 0.01
		var hw := 0.0
		var z0 := INF
		var z1 := -INF
		for q in iho:
			if absf(q.y - ya) < 0.006:
				hw = maxf(hw, absf(q.x - o_n.x))
				z0 = minf(z0, q.z)
				z1 = maxf(z1, q.z)
		if hw > 0.03 and hw < kapein:
			kapein = hw
			yn = ya
			zmin = z0
			zmax = z1
	var c2 := Vector2(o_n.x, (zmin + zmax) * 0.5 if kapein != INF else o_n.z)
	var ns := 20
	# Kaula-aukon reuna sektoreittain: paidan ylin piste kaulan lähellä (säde ja korkeus).
	var r_ala := PackedFloat32Array()
	var y_ala := PackedFloat32Array()
	r_ala.resize(ns)
	y_ala.resize(ns)
	r_ala.fill(-1.0)
	y_ala.fill(-INF)
	for q in paita:
		var d := Vector2(q.x - c2.x, q.z - c2.y)
		if d.length() > 0.17 or q.y < yn - 0.13:
			continue
		var i := posmod(int(round(atan2(d.x, -d.y) / TAU * ns)), ns)
		if q.y > y_ala[i]:
			y_ala[i] = q.y
			r_ala[i] = d.length()
	var ya_keski := 0.0
	var loytyi := 0
	for i in ns:
		if r_ala[i] >= 0.0:
			ya_keski += y_ala[i]
			loytyi += 1
	if loytyi < ns / 2:  # ei paitaa (tai harva): kaulus kaulan juureen
		r_ala = _rengas_sateet(iho, c2, yn - 0.05, yn - 0.03, ns, 0.12)
		y_ala.fill(yn - 0.04)
		ya_keski = yn - 0.04
	else:
		ya_keski /= loytyi
		for i in ns:
			if r_ala[i] < 0.0:
				y_ala[i] = ya_keski
		r_ala = _rengas_tayta(r_ala)
		var ys := y_ala.duplicate()  # reunan korkeus tasaiseksi: yksittäinen kärki ei nosta kaulusta
		for i in ns:
			y_ala[i] = (ys[posmod(i - 1, ns)] + ys[i] + ys[posmod(i + 1, ns)]) / 3.0
	var korkeus := 0.035  # pystykauluksen näkyvä korkeus kaula-aukon reunasta
	var ala := PackedVector3Array()
	var yla := PackedVector3Array()
	for i in ns:
		var a := TAU * i / ns
		var dir := Vector3(sin(a), 0, -cos(a))
		var yt: float = y_ala[i] + korkeus
		var r_iho := 0.0  # kaulan säde kauluksen yläreunan korkeudella tässä sektorissa
		for q in iho:
			if absf(q.y - yt) < 0.012:
				var d := Vector2(q.x - c2.x, q.z - c2.y)
				if d.length() < 0.11 and absf(angle_difference(atan2(d.x, -d.y), a)) < TAU / ns:
					r_iho = maxf(r_iho, d.length())
		if r_iho == 0.0:
			r_iho = maxf(kapein, 0.05) if kapein != INF else 0.06
		ala.append(Vector3(c2.x, y_ala[i] - 0.012, c2.y) + dir * (maxf(r_ala[i], r_iho) + 0.006))
		yla.append(Vector3(c2.x, yt, c2.y) + dir * (r_iho + 0.007))
	if loki:
		print("ASU kaulus: kaulan kapein kohta y %.3f (puolileveys %.3f), kaula-aukon reuna y %.3f (kaulaluusta %.3f), säde %.3f–%.3f, paidan sektoreita %d/%d" % [
			yn - o_n.y, kapein, ya_keski - o_n.y, ya_keski - yn, Array(r_ala).min(), Array(r_ala).max(), loytyi, ns])
	var collar := Node3D.new()
	var kaulus := _nauha_verkko(ala, yla, 0.005, khaki.darkened(0.08))
	kaulus.position = -o_n
	collar.add_child(kaulus)
	for s in ([] if yksi else [-1.0, 1.0]):  # kauluslaatat kauluksen etukulmissa (ei patsaalla)
		var a: float = s * 0.5
		var i := posmod(int(round(a / TAU * ns)), ns)
		var p := ala[i].lerp(yla[i], 0.55)
		B.mesh(collar, B.boxm(Vector3(0.026, 0.018, 0.004)), p + Vector3(sin(a), 0, -cos(a)) * 0.002 - o_n, red, Vector3(0, -rad_to_deg(a), 0))
	c.attach("neck_01", collar, Vector3.ZERO)
	# --- Olkalaput: kauluksen juuresta olan päälle, kaltevuus olan pinnasta ---
	var ylapinta := surface_points(c, PINTA_KAIKKI, Vector3(o_n.x, yn - 0.06, c2.y), Vector3(0.3, 0.12, 0.14))
	var shoulders := Node3D.new()
	var i_sivu := ns / 4
	for s in [-1.0, 1.0]:
		var x_in: float = c2.x + s * (maxf(r_ala[i_sivu], r_ala[ns - i_sivu]) + 0.012)
		var x_out: float = x_in + s * 0.085
		var xm := (x_in + x_out) * 0.5
		var zr := c2.y  # olan harjalinja: z, jossa pinta on korkeimmillaan
		var paras := -INF
		for k in 9:
			var z := c2.y - 0.04 + k * 0.01
			var y := _ylapinta_y(ylapinta, xm, z, 0.012)
			if y > paras:
				paras = y
				zr = z
		var yi := _ylapinta_y(ylapinta, x_in, zr, 0.014)
		var yo := _ylapinta_y(ylapinta, x_out, zr, 0.014)
		var board := Node3D.new()
		board.position = Vector3(xm, (yi + yo) * 0.5 + 0.008, zr) - o_3
		board.rotation.z = s * atan2(yo - yi, 0.085)  # olan kaltevuus
		shoulders.add_child(board)
		B.mesh(board, B.boxm(Vector3(0.085, 0.01, 0.05)), Vector3.ZERO, khaki)
		B.mesh(board, B.boxm(Vector3(0.089, 0.006, 0.055)), Vector3(0, -0.003, 0), red)  # punainen reunus
		B.mesh(board, B.cyl(0.007, 0.007, 0.006, 8), Vector3(-s * 0.03, 0.007, 0), brass)  # nappi kauluksen päässä
	c.attach("spine_03", shoulders, Vector3.ZERO)
	# --- Rintataskut ja etunapitus: kangaspalat rinnan pintaa myöten, paidan mukana liikkuva verkko (_sk_alku) ---
	var ek := Vector3(o_3.x, o_n.y - 0.16, o_3.z - 0.1)
	var ep := Vector3(0.22, 0.2, 0.2)
	var etu := surface_points(c, PINTA_KAIKKI, ek, ep)
	var etu_t := surface_tris(c, PINTA_KAIKKI, ek, ep)
	var y_aukko: float = y_ala[0]  # kaula-aukon reuna edessä
	var sk := _sk_alku(c, ek, ep)
	if not sk.is_empty():
		var yt_tasku := y_aukko - 0.085  # taskun yläreuna
		for s in [-1.0, 1.0]:
			var tx: float = c2.x + s * 0.076  # ulkoreuna 12 cm keskilinjasta: kainalon venyvä alue jää ulkopuolelle
			_sk_pala(sk, etu_t, etu, tx - 0.042, yt_tasku - 0.1, 0.084, 0.1, 6, 6, 0.004, khaki.darkened(0.3))  # tasku (tummempi: kangasvarjostin valaisee paitaa himmeämmin)
			_sk_pala(sk, etu_t, etu, tx - 0.045, yt_tasku - 0.034, 0.09, 0.036, 6, 2, 0.008, khaki.darkened(0.38))  # läppä
			_sk_nappi(sk, etu_t, etu, tx, yt_tasku - 0.022, 0.007, 0.011, brass)
		_sk_pala(sk, etu_t, etu, c2.x - 0.016, y_aukko - 0.16, 0.032, 0.15, 2, 8, 0.004, khaki.darkened(0.2))  # napituslista
		for k in 3:
			_sk_nappi(sk, etu_t, etu, c2.x, y_aukko - 0.035 - k * 0.048, 0.006, 0.007, brass)
		_sk_valmis(sk, "Asu_Rinta")
		if loki:
			print("ASU rinta: paidan kärkiä alueella %d, luita kärkeä kohden %d, verkon kärkiä %d" % [(sk.kp as PackedVector3Array).size(), int(sk.n), (sk.v as Array).size()])
	# --- Vyö: nahkanauha vyötärön poikkileikkauksen ympäri, solki edessä ---
	var yv := o_1.y - 0.04
	var vp := surface_points(c, PINTA_KAIKKI, Vector3(o_1.x, yv, o_1.z), Vector3(0.32, 0.05, 0.32))
	var x0 := INF
	var x1 := -INF
	var z0v := INF
	var z1v := -INF
	for q in vp:
		if absf(q.y - yv) < 0.025 and absf(q.x - o_1.x) < 0.28:
			x0 = minf(x0, q.x)
			x1 = maxf(x1, q.x)
			z0v = minf(z0v, q.z)
			z1v = maxf(z1v, q.z)
	var cv := Vector2((x0 + x1) * 0.5, (z0v + z1v) * 0.5) if x0 != INF else Vector2(o_1.x, o_1.z)
	var nv := 28
	var rv0 := _rengas_sateet(vp, cv, yv - 0.04, yv - 0.005, nv, 0.3)
	var rv1 := _rengas_sateet(vp, cv, yv + 0.005, yv + 0.04, nv, 0.3)
	var belt := Node3D.new()
	var nauha := _nauha_verkko(_rengas_pisteet(cv, yv - 0.022, rv0, 0.009), _rengas_pisteet(cv, yv + 0.022, rv1, 0.009), 0.008, leather)
	nauha.position = -o_1
	belt.add_child(nauha)
	var solki := Node3D.new()
	solki.position = Vector3(cv.x, yv, cv.y - (rv0[0] + rv1[0]) * 0.5 - 0.009) - o_1
	solki.rotation.x = atan2(rv1[0] - rv0[0], 0.044)  # vatsan kaltevuus
	belt.add_child(solki)
	B.mesh(solki, B.boxm(Vector3(0.07, 0.05, 0.01)), Vector3(0, 0, -0.004), brass)
	B.mesh(solki, B.boxm(Vector3(0.05, 0.03, 0.012)), Vector3(0, 0, -0.006), brass.darkened(0.25))
	c.attach("spine_01", belt, Vector3.ZERO)
	if loki:
		print("ASU vyö: korkeus %.3f (spine_01), leveys %.3f, syvyys %.3f, säde edessä %.3f takana %.3f" % [yv - o_1.y, x1 - x0, z1v - z0v, rv0[0], rv0[nv / 2]])
	if yksi:
		return  # patsas: ei kerhon käsivarsinauhaa (Kajaanin sankaripatsas käyttää samaa asua pronssisena)
	# --- Punainen käsivarsinauha vasempaan olkavarteen, nauhassa valkoinen pyöreä laatta olkavarren ulkosivulla ja
	# siinä Kajaanin karateklubin tunnus. Lepoasennossa (T) vasen käsi osoittaa -X:ään: nauhan akseli X:n suuntaan,
	# ulkosivu (+Y) kääntyy käden laskiessa sivulle. Säde olkavarren (ja hihan) poikkileikkauksesta.
	var o_a := rest_origin(c, "upperarm_l")
	var ap := surface_points(c, PINTA_KAIKKI, o_a + Vector3(-0.14, 0, 0), Vector3(0.035, 0.13, 0.13))
	var ay0 := INF
	var ay1 := -INF
	var az0 := INF
	var az1 := -INF
	for q in ap:
		ay0 = minf(ay0, q.y)
		ay1 = maxf(ay1, q.y)
		az0 = minf(az0, q.z)
		az1 = maxf(az1, q.z)
	var ac := Vector3(-0.14, 0, 0) if ap.is_empty() else Vector3(-0.14, (ay0 + ay1) * 0.5 - o_a.y, (az0 + az1) * 0.5 - o_a.z)
	var ar := 0.064 if ap.is_empty() else clampf(maxf(ay1 - ay0, az1 - az0) * 0.5, 0.04, 0.085)
	var arm := Node3D.new()
	var band2 := Node3D.new()
	band2.rotation.z = PI / 2.0
	arm.add_child(band2)
	B.mesh(band2, B.cyl(ar + 0.004, ar + 0.004, 0.075, 18), Vector3.ZERO, Color(0.72, 0.06, 0.06))
	B.mesh(arm, B.cyl(0.03, 0.03, 0.006, 20), Vector3(0, ar + 0.005, 0), Color(0.96, 0.95, 0.92))
	# Kajaanin karateklubin tunnus: kaksi mustaa karatevyötä vinoristissä ja solmu keskellä.
	var emblem := Node3D.new()
	emblem.position = Vector3(0, ar + 0.0085, 0)
	arm.add_child(emblem)
	for a in [PI / 4.0, -PI / 4.0]:
		B.mesh(emblem, B.boxm(Vector3(0.046, 0.002, 0.008)), Vector3.ZERO, Color(0.04, 0.04, 0.04), Vector3(0, rad_to_deg(a), 0))
	B.mesh(emblem, B.boxm(Vector3(0.011, 0.003, 0.011)), Vector3(0, 0.0005, 0), Color(0.08, 0.08, 0.08))  # solmu
	c.attach("upperarm_l", arm, ac)


## Rinnan kehys pystyyn rinnan kohdalle hahmon kehyksessä (rinnan pieni kaltevuus: alareuna vatsaa vasten). Ammunnan
## mitali (rk_ammunta_game.gd) suoristaa kiinnityksensä tällä animaation jo pyöriessä; sotilaspuvun taskut sovitetaan
## nykyään paidan pintaan sen mukana liikkuvana verkkona (add_army_uniform, _sk_pala).
static func _align_chest(c: Node3D, chest: Node3D) -> void:
	if not is_instance_valid(c) or not is_instance_valid(chest):
		return
	var at: Vector3 = c.bone_position("spine_03") + Vector3(0, 0.08, -0.155)
	chest.global_transform = c.global_transform * Transform3D(Basis(Vector3.RIGHT, 0.12), at)
	chest.visible = true


## K-Marketin muovikassi, jossa kuutonen: origo on sankojen kädensija, kassi roikkuu sen alla. Kapea kylki
## (x) on hahmon kylkeä vasten, tölkkien kannet näkyvät avoimesta suusta ja K-logo on molemmissa kyljissä.
static func beer_bag() -> Node3D:
	var bag := Node3D.new()
	var orange := Color(1.0, 0.45, 0.0)
	B.mesh(bag, B.boxm(Vector3(0.15, 0.24, 0.27)), Vector3(0, -0.29, 0), orange)
	B.mesh(bag, B.boxm(Vector3(0.13, 0.03, 0.25)), Vector3(0, -0.42, 0), orange.darkened(0.2))  # pullistunut pohja
	for i in 2:
		for j in 3:
			var p := Vector3((i - 0.5) * 0.066, -0.22, (j - 1) * 0.083)
			B.mesh(bag, B.cyl(0.031, 0.031, 0.12, 12), p, Color(0.12, 0.22, 0.55))
			var lid := B.mesh(bag, B.cyl(0.027, 0.029, 0.006, 12), p + Vector3(0, 0.062, 0), Color(0.8, 0.8, 0.82))
			(lid.material_override as StandardMaterial3D).metallic = 0.8
			(lid.material_override as StandardMaterial3D).roughness = 0.3
	# Sangat: kummankin kyljen reunoista kädensijaan, kassin suu rypistyy kasaan.
	for s in [-1.0, 1.0]:
		for e in [-1.0, 1.0]:
			B.tube(bag, Vector3(s * 0.07, -0.17, e * 0.1), Vector3(s * 0.012, 0.0, e * 0.02), 0.009, orange)
	for s in [-1.0, 1.0]:
		var k := B.label(bag, "K", Vector3(s * 0.077, -0.29, 0), 16, Color.WHITE)
		k.rotation.y = s * PI / 2.0
	return bag


## Kassi roikkuu kädestä pystyssä (ei käänny käden luun mukana, muuten se kääntyisi lepoasennon T-asennosta
## kyljen sisään) hieman kyljen ulkopuolella, ja alapää heilahtaa jäljessä, kun käsi liikkuu hahmoon nähden.
## bag on hahmon lapsi top_level-tilassa.
static func hang_bag(c: Node3D, bag: Node3D, delta: float) -> void:
	var hand: Vector3 = c.bone_position("hand_r")
	var grip := hand + Vector3(signf(hand.x) * 0.04, -0.06, 0)
	var vel: Vector3 = (grip - bag.get_meta("prev", grip)) / maxf(delta, 0.001)
	bag.set_meta("prev", grip)
	var sw: Vector3 = bag.get_meta("swing", Vector3.ZERO)
	sw = sw.lerp((-vel * 0.12).limit_length(0.6), 1.0 - exp(-6.0 * delta))
	bag.set_meta("swing", sw)
	var down := (Vector3.DOWN + Vector3(sw.x, 0, sw.z)).normalized()
	var basis := Basis(Quaternion(Vector3.DOWN, down))
	var gb := c.global_basis.orthonormalized()
	bag.global_transform = Transform3D(gb * basis, c.global_transform * grip)


## Pelaajan omat yksityiskohdat (inspiraatio: vaaleat hiukset, pukinparta, kello ja rannekoru, asun mukaan
## kultaketju ja rasvaletti). Muutama pieni mesh luissa.
static func _add_player_gear(c: Node3D, look: Dictionary) -> void:
	c.set_meta("cap", look.get("cap", "karhu"))
	var gold := B.mat(Color(0.95, 0.76, 0.3)).duplicate() as StandardMaterial3D  # jaettu materiaali: kopio ennen muokkausta
	gold.metallic = 0.95
	gold.roughness = 0.22
	# Pukinparta tulee kasvojen verkosta (mpfb_parta.gd); vanhalla mallilla leukatupsu ja ohuet viikset suupielistä alas.
	var beard := Node3D.new()
	var bc: Color = (look.get("hair_color", PLAYER_HAIR) as Color).darkened(0.25)
	# Leuan pinnalla: leukaparta (litistetty pallo), alahuulen tupsu ja ohuet viikset; suupielet yhdistävät.
	B.mesh(beard, B.sphere(0.5, 12), Vector3(0, -0.006, 0.002), bc).scale = Vector3(0.042, 0.036, 0.018)
	B.mesh(beard, B.sphere(0.5, 8), Vector3(0, 0.02, -0.004), bc).scale = Vector3(0.014, 0.014, 0.008)
	B.mesh(beard, B.sphere(0.5, 10), Vector3(0, 0.046, -0.009), bc).scale = Vector3(0.044, 0.008, 0.009)
	if c._mpfb_kind == "":
		c.attach("Head", beard, Vector3(0, -0.005, -0.088))
	else:
		beard.free()
	if look.get("chain", false):
		# Kultaketju kaulassa paidan päällä.
		var ch := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.07
		tm.outer_radius = 0.075
		tm.rings = 24
		tm.ring_segments = 4
		ch.mesh = tm
		ch.material_override = gold
		ch.scale = Vector3(1.0, 1.0, 0.85)
		ch.rotation.x = deg_to_rad(-18)
		c.attach("neck_01", ch, Vector3(0, -0.035, -0.012))
	# Musta digikello vasemmassa ranteessa, hopeinen rannekoru oikeassa: sovitetaan ranteen pintaan (rannekello.gd).
	for nm in ["Rannekello", "Rannekoru"]:
		var old: Node = c.skeleton.get_node_or_null(nm)
		if old != null:
			old.name = nm + "_vanha"
			old.queue_free()
	if look.get("kello", true):  # saunassa ei (cutscene.gd sauna_look)
		Rannekello.lisaa(c)
	if look.get("letti", false):
		_add_letti(c, look.get("hair_color", PLAYER_HAIR))


## Rasvaletti: taakse kammattu kiiltävä tukka (kuori kallon pinnasta kuten lippiksen kupu, reuna otsalta niskaan)
## ja niskaan valuva letti. Kampauksen urat ja geelin kiilto varjostimessa.
static func _add_letti(c: Node3D, col: Color) -> void:
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body := vartalo(c)
	var key := "letti/" + str(body.mesh.get_rid())
	if not Lukko.on(_cap_cache, key):
		var grid := _skull_grid(body.mesh, rest.origin, mb)
		Lukko.aseta(_cap_cache, key, _letti_mesh(grid))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/hair_gel.gdshader")
	mat.set_shader_parameter("hair", col)
	var mi := MeshInstance3D.new()
	mi.mesh = Lukko.hae(_cap_cache, key)
	mi.material_override = mat
	c.attach("Head", mi, CAP_OFFSET + cap_delta(c))


static func _letti_mesh(grid: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var margin := 0.0045
	# Hiusraja: otsalla korkealla (kaljuuntuva otsa taakse kammattuna), ohimoilla korvien yläpuolella, niskassa alhaalla.
	var rim := func(th: float) -> float:
		var y := lerpf(0.035, -0.1, pow((1.0 - cos(th)) * 0.5, 2.0)) - CAP_C.y
		var ps := 0.0
		for it in 4:
			ps = asin(clampf(y / (_skull_r(grid, th, ps) + margin), -0.95, 0.95))
		return ps
	var pt := func(i: int, j: int, nv: int) -> Vector3:
		var th := TAU * i / NT
		var ps := lerpf(rim.call(th), PI * 0.5, float(j) / nv)
		return CAP_C + _dir(th, ps) * (_skull_r(grid, th, ps) + margin)
	var nv := 14
	for i in NT:
		for j in nv:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector3 = pt.call(q[0], q[1], nv)
				st.set_normal((p - CAP_C).normalized())
				st.set_uv(Vector2(float(q[0]) / NT, float(q[1]) / nv))
				st.add_vertex(p)
	# Letti niskaan: kaartuva nauha takaraivolta alas hartioiden päälle, kapenee ja ohenee kärkeä kohti.
	# Alkaa takaraivolta hiusrajan yläpuolelta ja seuraa niskaa alas (hahmon kasvot -Z, niska takaraivon edessä).
	var top: Vector3 = pt.call(NT / 2, 2, nv) + Vector3(0, 0, -0.004)
	var segs := 7
	var sides := 6
	var prev := []
	for s in segs + 1:
		var t := float(s) / segs
		var cen := top + Vector3(0, -0.15 * t, -0.03 * t + 0.012 * sin(t * PI))
		var hw := lerpf(0.026, 0.014, t)
		var hd := lerpf(0.02, 0.011, t)
		var ring := []
		for e in sides:
			var a := TAU * e / sides
			ring.append(cen + Vector3(cos(a) * hw, 0, sin(a) * hd))
		if s > 0:
			for e in sides:
				var a: Vector3 = prev[e]
				var b: Vector3 = prev[(e + 1) % sides]
				var a2: Vector3 = ring[e]
				var b2: Vector3 = ring[(e + 1) % sides]
				var mid := (a + b + a2 + b2) / 4.0
				var n := (mid - cen).normalized()
				for v in [[a, float(e)], [b, e + 1.0], [b2, e + 1.0], [a, float(e)], [b2, e + 1.0], [a2, float(e)]]:
					st.set_normal(n)
					st.set_uv(Vector2(v[1] / sides, 1.0 + t))
					st.add_vertex(v[0])
		prev = ring
	return st.commit()


## Pääluun lepopaikka siinä kohdassa, johon Character.attach kiinnittää päähineet. MPFB-hahmolla attach siirtää
## esineet Quaternius-mallin pääluun paikalle (Mpfb.attach_shift), joten kallon mittaus ja tukan painaminen käyttävät
## samaa origoa: muuten lakki mitataan yhdestä kohdasta ja kiinnitetään toiseen (kupu jäi kalotiksi, tukka tuli läpi).
static func _head_rest_raw(c: Node3D) -> Transform3D:
	var sk: Skeleton3D = c.skeleton
	var rest := sk.get_bone_global_rest(sk.find_bone("Head"))
	var kind: String = c.get("_mpfb_kind") if c.get("_mpfb_kind") != null else ""
	if kind != "":
		rest.origin += MpfbRig.attach_shift(sk, "Head", kind)
	return rest


## Lippiksen avaruuden origo (kupu, panta, stetson, koppa, letti): pääluun lepopaikka siirrettynä niin, että hahmon
## oma kallon keskipiste osuu samaan kohtaan kuin miehen vertailukallolla (SKULL_MALE), jolle CAP_C ja reunan
## korkeudet on mitoitettu. Kiinnitys samalla siirrolla: attach("Head", n, CAP_OFFSET + cap_delta(c)).
static func _head_rest(c: Node3D) -> Transform3D:
	var rest := _head_rest_raw(c)
	var mb: Basis = (c.model.transform * (c.skeleton as Skeleton3D).transform).basis
	rest.origin += mb.inverse() * cap_delta(c)
	return rest


static func cap_delta(c: Node3D) -> Vector3:
	return (skull_fit(c).center as Vector3) - SKULL_MALE


## Kallon keskipiste ja puoliakselit attach-avaruudessa (ks. skull_dims): levein kohta syvyyssuunnassa.
static func skull_fit(c: Node3D) -> Dictionary:
	var d := skull_dims(c)
	var best: Dictionary = {}
	var hw := 0.0
	for r: Dictionary in (d.rows as Array).slice(0, 5):  # vain kallon yläosa (10 cm laesta): alempana nenä ja kulmat
		hw = maxf(hw, r.half)
		if best.is_empty() or (r.back - r.front) > (best.back - best.front):
			best = r
	var rz: float = (best.back - best.front) * 0.5
	# Keskipisteen korkeus laesta puolikorkeuden verran (pää on syvyyttään hieman matalampi laesta leveimpään kohtaan).
	return {"center": Vector3(0.0, float(d.top) - rz * 0.96, (best.back + best.front) * 0.5), "r": Vector3(hw, rz * 0.96, rz), "top": d.top}


## Päähine tai kampaus, joka on mitoitettu vanhan mallin kallolle (SKULL_REF, mitat pääluun lepopaikasta kerrottuna
## hahmon mittakaavalla k = pituus / 1,8): siirretään hahmon oman kallon keskipisteen mukaan. Naisten MPFB-kallo on
## kiinnitysavaruudessa n. 5 cm ylempänä ja 3 cm taaempana kuin miesten, joten kiinteä offset jätti hatun otsalle
## ja päälaen paljaaksi.
static func attach_head(c: Node3D, node: Node3D, offset: Vector3, k := 1.0) -> Node3D:
	return c.attach("Head", node, (skull_fit(c).center as Vector3) + offset - SKULL_REF * k)


## Vartalon verkko, josta pään mitat otetaan. Ei "eniten pisteitä": parta (mpfb_parta.gd, monta kuorta) ja tihennetty
## kampaus (kampaus.gd) ovat vartaloa tiheämpiä, jolloin hattu sovitettiin partaan ja valahti kasvojen eteen.
static func vartalo(c: Node3D) -> MeshInstance3D:
	var body: MeshInstance3D = c.get("body_mi")
	if body != null and body.mesh != null:
		return body
	for mi in (c.skeleton as Skeleton3D).get_children():
		if mi is MeshInstance3D and String(mi.name) != "Parta" and (body == null or mi.mesh.surface_get_array_len(0) > body.mesh.surface_get_array_len(0)):
			body = mi
	return body


## Kallon mitat päähineiden sovitukseen, attach-avaruudessa (Character.attach("Head", n, offset): offset tässä
## kehyksessä, -Z eteen, hahmon mittakaavassa). Mitataan vartaloverkosta: laki (ylin piste), takaraivo, otsa ja
## puolileveys korkeudella y (laesta alaspäin dy). MPFB-päät ovat eri kokoisia kuin vanha malli, jolle hatut tehtiin.
static func skull_dims(c: Node3D) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var body := vartalo(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var s: float = mb.get_scale().y
	# Mitat ovat hahmon mittakaavassa: sama verkko eri pituisella hahmolla on eri avain (V-140).
	var key := "dims/%s/%.3f" % [body.mesh.get_rid(), s]
	if Lukko.on(_cap_cache, key):
		return Lukko.hae(_cap_cache, key)
	var rest := _head_rest_raw(c)
	var pts: Array = []
	var top := -INF
	for v in (body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
		var q: Vector3 = mb * (v - rest.origin)
		if absf(q.x) < 0.14 * s and q.y > -0.05:
			pts.append(q)
			top = maxf(top, q.y)
	var out := {"top": top, "rows": []}
	for i in 8:
		var y0 := top - 0.02 * s * (i + 1)
		var zf := INF
		var zb := -INF
		var hw := 0.0
		for q: Vector3 in pts:
			if absf(q.y - y0) < 0.008 * s:
				zf = minf(zf, q.z)
				zb = maxf(zb, q.z)
				hw = maxf(hw, absf(q.x))
		if zf > zb:
			# Harva verkko: vyöllä ei pisteitä. Edellisen rivin mitat (tai tyypillinen kallo), ei INF/NaN.
			var prev: Dictionary = (out.rows as Array).back() if not (out.rows as Array).is_empty() else {"front": -0.09 * s, "back": 0.09 * s, "half": 0.075 * s}
			zf = prev.front
			zb = prev.back
			hw = prev.half
		(out.rows as Array).append({"y": y0, "front": zf, "back": zb, "half": hw})
	Lukko.aseta(_cap_cache, key, out)
	return out


## Pään ympärysmitta hattua varten: kallon keskikohta (attach-avaruus) ja puoliakselit korkeudella drop laesta alaspäin
## (skull_dims-rivit 2 cm välein hahmon mittakaavassa). Reunus (baretti, panta) mitoitetaan tästä.
static func head_band(c: Node3D, drop: float) -> Dictionary:
	var d := skull_dims(c)
	var rows: Array = d.rows
	var step: float = float(d.top) - float(rows[0].y)
	var r: Dictionary = rows[clampi(int(round(drop / step)) - 1, 0, rows.size() - 1)]
	return {"pos": Vector3(0.0, r.y, (float(r.front) + float(r.back)) * 0.5), "rx": r.half, "rz": (float(r.back) - float(r.front)) * 0.5}


## Sotilasbaretti (lomamiehet, varuskunnan vartija): pään ympäri istuva musta nahkareunus, edessä vasemmalla pystyssä
## seisova etuosa ja kokardi, pehmeä huopakupu vedettynä oikealle korvan päälle (kantajan oikea = +X, kasvot -Z) ja
## niskassa kaksi kiristysnauhan päätä. Origo reunuksen alareunan keskellä; rx, rz = pään puoliakselit reunuksen
## korkeudella (head_band). Kupu on lofti renkaista: reunus, taite (leveimmillään oikealla), olka ja laki.
static func beret(col: Color, rx := 0.078, rz := 0.098, rise := 0.076) -> Node3D:
	var n := Node3D.new()
	var seg := 32
	var flop := deg_to_rad(105.0)  # kuvun painopiste: oikealle ja hieman taakse
	var top_c := Vector3(0.028, rise, 0.006)  # rise = laen korkeus reunuksen alareunasta (pään laki + vara)
	var band: Array = [[], []]
	var crown: Array = [[], [], [], [], [], []]
	for i in seg:
		var th := TAU * i / seg
		var dir := Vector3(sin(th), 0, -cos(th))
		var edge := Vector3(dir.x * (rx + 0.003), 0, dir.z * (rz + 0.003))
		var w := 0.5 + 0.5 * cos(th - flop)  # 1 = roikkuva puoli, 0 = pystyssä seisova etuvasen
		(band[0] as Array).append(edge)
		(band[1] as Array).append(edge + Vector3(0, 0.02, 0))
		var over := 0.008 + 0.05 * w * w
		var fold := edge + dir * over + Vector3(0, 0.05 - 0.052 * w, 0)
		var shoulder := edge + dir * over * 0.55 + Vector3(0, rise - 0.001 - 0.03 * w, 0)
		var bulge := fold.lerp(shoulder, 0.5) + dir * (0.006 + 0.008 * w)  # pehmeä pyöreä reuna taitteen ja lakiosan välissä
		(crown[0] as Array).append(edge * 0.99 + Vector3(0, 0.017, 0))
		(crown[1] as Array).append(fold)
		(crown[2] as Array).append(bulge)
		(crown[3] as Array).append(shoulder)
		(crown[4] as Array).append(shoulder.lerp(top_c, 0.35) + Vector3(0, 0.008, 0))
		(crown[5] as Array).append(shoulder.lerp(top_c, 0.7) + Vector3(0, 0.011, 0))
	n.add_child(_loft(band, null, Color(0.07, 0.06, 0.05), 0.5))
	n.add_child(_loft(crown, top_c + Vector3(0, 0.012, 0), col, 0.95))
	# Kokardi etuosassa vasemman silmän yllä: valkoinen, sininen ja valkoinen keskus (varusmiehen kokardi).
	var kth := deg_to_rad(-32.0)
	var kdir := Vector3(sin(kth), 0, -cos(kth))
	var kw := 0.5 + 0.5 * cos(kth - flop)
	var kpos := Vector3(kdir.x * (rx + 0.003), 0, kdir.z * (rz + 0.003)) + kdir * (0.008 + 0.05 * kw * kw) * 0.6 + Vector3(0, 0.036 - 0.03 * kw, 0)
	var kok := Node3D.new()
	var ky := (kdir + Vector3(0, 0.3, 0)).normalized()
	var kx := ky.cross(Vector3.UP).normalized()
	kok.transform = Transform3D(Basis(kx, ky, kx.cross(ky)), kpos + ky * 0.003)
	B.mesh(kok, B.cyl(0.011, 0.011, 0.003, 14), Vector3.ZERO, Color(0.95, 0.95, 0.93))
	B.mesh(kok, B.cyl(0.0078, 0.0078, 0.004, 14), Vector3.ZERO, Color(0.1, 0.25, 0.6))
	B.mesh(kok, B.cyl(0.0035, 0.0035, 0.005, 10), Vector3.ZERO, Color(0.95, 0.95, 0.93))
	n.add_child(kok)
	for sx: float in [-0.008, 0.008]:
		B.mesh(n, B.boxm(Vector3(0.007, 0.035, 0.002)), Vector3(sx, -0.01, rz + 0.012), Color(0.05, 0.05, 0.05), Vector3(14, 0, sx * 900.0))
	return n


## Baretti hahmon päähän: reunus pään mittojen mukaan n. 6 cm laesta, hieman takakenossa.
static func add_beret(c: Node3D, col: Color) -> Node3D:
	var drop := 0.062 * float(skull_fit(c).r.y) / 0.1
	var hb := head_band(c, drop)
	tuck_hair(c)
	var n := beret(col, float(hb.rx) + 0.005, float(hb.rz) + 0.005, drop + 0.016)  # tukan vara
	n.rotation.x = deg_to_rad(-5.0)
	c.attach("Head", n, hb.pos)
	return n


## Tukka hatun alle (baretti, pipo, kypärä): lippiksen reunan yläpuolinen tukka painetaan kallon pintaan (_tuck_hair),
## reunan alta se näkyy. Ilman tätä MPFB-tukka tulee matalan hatun läpi. reuna = hatun oma reuna attach-avaruudessa
## (sama kuin attach("Head", n, offset)): taso = reunan taso (Plane, normaali ylös), pos, rx ja rz = reunuksen sisäpinnan
## keskikohta ja puoliakselit (kallon säde yltää korvan kohdalla korvaan asti, joten säde ei yksin riitä). Tyhjä = lippiksen reuna.
static func tuck_hair(c: Node3D, reuna := {}) -> void:
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body := vartalo(c)
	var key := "grid/" + str(body.mesh.get_rid())
	if not Lukko.on(_cap_cache, key):
		Lukko.aseta(_cap_cache, key, _skull_grid(body.mesh, rest.origin, mb))
	if not reuna.is_empty():  # lippiksen avaruuteen
		var ero := CAP_OFFSET + cap_delta(c)
		var t: Plane = reuna.taso
		reuna = {"taso": Plane(t.normal, t.d - t.normal.dot(ero)), "pos": (reuna.pos as Vector3) - ero, "rx": reuna.rx, "rz": reuna.rz}
	_tuck_hair(sk, body, Lukko.hae(_cap_cache, key), rest.origin, mb, reuna)


## Pinta renkaista (jokaisessa sama määrä pisteitä, suljettu kierros myötäpäivään ylhäältä katsoen), valinnainen
## keskipiste viimeisen renkaan kanneksi. Sileät normaalit.
static func _loft(rings: Array, cap: Variant, col: Color, rough: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var m: int = (rings[0] as Array).size()
	for j in rings.size() - 1:
		for i in m:
			var a: Vector3 = rings[j][i]
			var b: Vector3 = rings[j][(i + 1) % m]
			var cc: Vector3 = rings[j + 1][(i + 1) % m]
			var d: Vector3 = rings[j + 1][i]
			for v: Vector3 in [a, b, cc, a, cc, d]:
				st.add_vertex(v)
	if cap != null:
		var last: Array = rings[rings.size() - 1]
		for i in m:
			for v: Vector3 in [last[i], last[(i + 1) % m], cap]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	return mi


## Pelaajan lippis päähän.
const CAP_NAVY := Color(0.035, 0.035, 0.04)  # musta kuten Karhu-lippiksissä
const CAP_PIPING := Color(1.0, 0.82, 0.1)  # keltainen kerrosraita lipan reunassa
const KARJALA_RED := Color(0.6, 0.05, 0.06)  # Karjala-lippis (Paapelin työvaatteet): punainen, valkoinen reunus
const CAP_OFFSET := Vector3(0, 0.15, 0.005)  # lippiksen origo pääluun lepopaikasta (hahmon avaruudessa)
const CAP_C := Vector3(0, -0.035, -0.015)  # kallon keskipiste lippiksen avaruudessa
const CAP_RIM_FRONT := -0.004  # reunan korkeus otsalla
const CAP_RIM_BACK := -0.072  # ja niskassa (reuna kallistuu taaksepäin)
const SKULL_REF := Vector3(0, 0.088, -0.01)  # vanhan mallin kallon keskipiste (add_perm), hattujen kiinteät offsetit
const SKULL_MALE := Vector3(0, 0.1, -0.014)  # miehen MPFB-kallon keskipiste pituudella 1,8 (skull_fit), lippiksen vakiot
const BRIM_SPAN := 64.0  # lipan kiinnityskaari otsalla (astetta keskeltä): 80° ulottui korvalle ja näkyi sivulta kiilana
const CAP_MARGIN := 0.009  # kangas + väli kallon pintaan
const NT := 48
const NP := 18
const PSI_MIN := -60.0
static var _cap_cache := {}


## Karhu-lippis, joka mukailee kaljun pään muotoja: kupu mallinnetaan hahmon oman kallon pinnasta,
## tukka painetaan kuvun alle (näkyy vain reunan alta). Merkki painettuna etupaneeliin, kaareva lippa.
static func add_cap(c: Node3D) -> void:
	var kind: String = c.get_meta("cap", "karhu")
	c.set_meta("capped", true)
	if hat == "stetson" and c.has_meta("player_body"):
		add_stetson(c)
		return
	if hat == "koppa" and c.has_meta("player_body"):
		add_koppa(c)
		return
	if c.has_meta("player_body") and Hatut.LISTA.has(hat):
		if not Hatut.LIPPIS.has(hat):
			Hatut.add(c, hat)
			return
		kind = hat  # lippispohjaiset: kalahattu ja Pappa-Tunturin sarvet
	if kind == "":
		return  # asussa ei lippistä (rasvaletti)
	if kind == "panta":
		add_headband(c)
		return
	var cloth: Color = Hatut.LIPPIS[kind] if Hatut.LIPPIS.has(kind) else (CAP_NAVY if kind == "karhu" else KARJALA_RED)
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body := vartalo(c)
	var key := kind + "/" + str(body.mesh.get_rid())
	if not Lukko.on(_cap_cache, key):
		var grid := _skull_grid(body.mesh, rest.origin, mb)
		var lippis := {"grid": grid, "crown": _cap_crown(grid), "brim": _cap_brim(grid, cloth,
			CAP_PIPING if kind == "karhu" else Color(0.95, 0.95, 0.92))}
		Lukko.aseta(_cap_cache, key, lippis)
	var data: Dictionary = Lukko.hae(_cap_cache, key)
	_tuck_hair(sk, body, data.grid, rest.origin, mb)
	var cap := Node3D.new()
	var crown := MeshInstance3D.new()
	crown.mesh = data.crown
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/cap.gdshader")
	cm.set_shader_parameter("cloth", cloth)
	cm.set_shader_parameter("logo", load("res://assets/cap_logo.png" if kind == "karhu" else "res://assets/cap_logo_karjala.png"))
	# Merkki sovitetaan etupaneelin korkeuteen (reunasta lakeen): kiinteä koko venyi pienemmällä päällä napin viereen.
	var top_y: float = _cap_point(data.grid, 0.0, PI * 0.5).y
	var rim_y: float = _cap_point(data.grid, 0.0, _rim_psi(data.grid, 0.0)).y
	var logo_h := minf((top_y - rim_y) * 0.6, 0.0735)
	cm.set_shader_parameter("logo_width", 0.0001 if Hatut.LIPPIS.has(kind) else logo_h / 0.75)  # hupilippiksissä ei merkkiä
	cm.set_shader_parameter("logo_center", Vector2(0.0, rim_y + (top_y - rim_y) * 0.42))
	crown.material_override = cm
	cap.add_child(crown)
	var brim := MeshInstance3D.new()
	brim.mesh = data.brim
	var bm := StandardMaterial3D.new()
	bm.vertex_color_use_as_albedo = true
	bm.vertex_color_is_srgb = true
	bm.roughness = 0.8
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	brim.material_override = bm
	cap.add_child(brim)
	var top := _cap_point(data.grid, 0.0, PI * 0.5)
	B.mesh(cap, B.sphere(0.009, 10), top + Vector3(0, 0.001, 0), cloth).scale = Vector3(1, 0.55, 1)  # nappi
	c.attach("Head", cap, CAP_OFFSET + cap_delta(c))
	if Hatut.LIPPIS.has(kind):
		Hatut.lisa(c, kind)


## Hiihtohaalarin frotee-otsapanta: neonkeltainen pullea nauha otsalla ja tukan päällä, keskellä pinkki ja turkoosi
## raita. Säde mitataan kulmittain hahmon omasta päästä ja tukasta nauhan korkeudelta (ei tukan painamista kuten
## lippiksessä), joten panta istuu tukan päällä. Mitat lippiksen avaruudessa (CAP_OFFSET, -Z eteen).
const PANTA_FRONT_Y := 0.0  # nauhan keskikorkeus otsalla
const PANTA_BACK_Y := -0.035  # ja takaraivolla (panta laskee hieman taakse)
const PANTA_H := 0.036
const PANTA_THICK := 0.009
const PANTA_YELLOW := Color(1.0, 0.92, 0.1)


static func add_headband(c: Node3D) -> void:
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var meshes: Array = []
	for mi in sk.get_children():
		if mi is MeshInstance3D and mi.visible and not (mi.name in ["Eyes", "Eyebrows"]):  # piilotetut vaihtoehtotukat pois
			meshes.append(mi.mesh)
	var key := "panta"
	for m in meshes:
		key += "/" + str(m.get_rid())
	if not Lukko.on(_cap_cache, key):
		Lukko.aseta(_cap_cache, key, _headband_mesh(_headband_ring(meshes, rest.origin, mb)))
	var mi := MeshInstance3D.new()
	mi.mesh = Lukko.hae(_cap_cache, key)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.95
	mi.material_override = mat
	c.attach("Head", mi, CAP_OFFSET + cap_delta(c))


static func _panta_y(th: float) -> float:
	return lerpf(PANTA_FRONT_Y, PANTA_BACK_Y, (1.0 - cos(th)) * 0.5)


## Pään ja tukan vaakasäde nauhan korkeudella NT kulmassa (pystyakseli kallon keskipisteen kautta). y_at(θ) = nauhan
## keskikorkeus (oletus otsapannan), half = puolikorkeus.
static func _headband_ring(meshes: Array, origin: Vector3, mb: Basis, y_at := Callable(), half := PANTA_H * 0.5 + 0.004) -> Array:
	if not y_at.is_valid():
		y_at = _panta_y
	var ring := []
	ring.resize(NT)
	ring.fill(0.0)
	for m in meshes:
		for si in (m as Mesh).get_surface_count():
			var verts: PackedVector3Array = m.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]
			for p in verts:
				var q: Vector3 = mb * (p - origin) - CAP_OFFSET
				var d := Vector2(q.x - CAP_C.x, q.z - CAP_C.z)
				var r := d.length()
				if r < 0.03 or r > 0.16:
					continue
				var th := atan2(d.x, -d.y)
				if absf(q.y - float(y_at.call(th))) > half:
					continue
				var i := _t_index(th)
				ring[i] = maxf(ring[i], r)
	for it in 6:  # aukot naapureista
		for i in NT:
			if ring[i] == 0.0:
				ring[i] = maxf(ring[(i + 1) % NT], ring[(i + NT - 1) % NT])
	var out := []
	for i in NT:  # laajennus ja pehmennys: ei yksittäisiä hiussuortuvien piikkejä
		out.append(maxf(maxf(ring[(i + 1) % NT], ring[(i + NT - 1) % NT]), ring[i]))
	var smooth := []
	for i in NT:
		smooth.append((out[(i + 1) % NT] + out[i] * 2.0 + out[(i + NT - 1) % NT]) / 4.0 + 0.003)
	return smooth


## Pullea nauha: poikkileikkaus kaartuu ulospäin (frotee), sisäpinta pään myötäisesti. Värit verteksiväreinä.
static func _headband_mesh(ring: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 8
	var pt := func(i: int, j: int) -> Vector3:
		var th := TAU * i / NT
		var t := float(j) / rows  # 0 = alareuna ulkona, 1 = yläreuna, rows..2*rows = sisäpinta takaisin alas
		var r: float = ring[i % NT]
		var y := _panta_y(th)
		var dir := Vector3(sin(th), 0, -cos(th))
		var p: Vector3
		if t <= 1.0:
			var a := lerpf(-PI * 0.5, PI * 0.5, t)
			p = dir * (r + PANTA_THICK * cos(a)) + Vector3(0, y + sin(a) * PANTA_H * 0.5, 0)
		else:
			p = dir * (r - 0.001) + Vector3(0, y + lerpf(PANTA_H * 0.5, -PANTA_H * 0.5, t - 1.0), 0)
		return p + Vector3(CAP_C.x, 0, CAP_C.z)
	var col := func(j: int) -> Color:
		var t := float(j) / rows
		if t > 1.0:
			return PANTA_YELLOW.darkened(0.3)
		var mid := absf(t - 0.5)
		if mid < 0.07:
			return HAALARI_PINK
		if mid < 0.15:
			return Color(0.0, 0.78, 0.82)
		return PANTA_YELLOW
	for i in NT:
		for j in rows * 2:
			for tri in [[[i, j], [i + 1, j], [i + 1, j + 1]], [[i, j], [i + 1, j + 1], [i, j + 1]]]:
				var ps: Array = tri.map(func(q: Array) -> Vector3: return pt.call(q[0], q[1]))
				var mid: Vector3 = (ps[0] + ps[1] + ps[2]) / 3.0
				var outward := Vector3(mid.x - CAP_C.x, 0, mid.z - CAP_C.z).normalized()
				if j >= rows:
					outward = -outward  # sisäpinta pään puolelle
				# Godotissa etupinta kiertää myötäpäivään: ristitulo osoittaa poispäin katsojasta.
				if (ps[1] - ps[0]).cross(ps[2] - ps[0]).dot(outward) > 0.0:
					tri = [tri[0], tri[2], tri[1]]
				for q in tri:
					var p: Vector3 = pt.call(q[0], q[1])
					var du: Vector3 = pt.call(q[0] + 1, q[1]) - pt.call(q[0] - 1, q[1])
					var dv: Vector3 = pt.call(q[0], mini(q[1] + 1, rows * 2)) - pt.call(q[0], maxi(q[1] - 1, 0))
					var n := du.cross(dv).normalized()
					if n.dot(outward) < 0.0:
						n = -n
					st.set_color(col.call(mini(q[1], rows * 2 - 1) if q[1] > rows else q[1]))
					st.set_normal(n)
					st.add_vertex(p)
	return st.commit()


## Karhu-kutosen pahvikoppa päässä: päistään avoin kartonkiputki (pullojen kääre), johon pää on pujotettu sivun
## aukosta, joten putki seisoo pystyssä. Yläpää on kääreen suorakaide (135 mm leveä, 235 mm edestä taakse), alareuna
## on venynyt pään ympärille (sama piiri, 740 mm) ja istuu otsalla. Painatus kiertää kaistaleena
## (assets/karhu_koppa.png, tools/karhu_koppa.gd): edessä kansi pullonkaulojen rei'illä, sivuilla karhunpää kyljellään
## päälaki eteenpäin, takana pohja. Mitat lippiksen avaruudessa (CAP_OFFSET, -Z eteen).
const KOPPA_W := 0.135  # leveys sivulta sivulle: kansi edessä ja pohja takana (kaksi pulloa)
const KOPPA_D := 0.235  # syvyys edestä taakse: karhupaneelit sivuilla (pullon pituus)
const KOPPA_H := 0.2  # korkeus (kolmen pullon rivi)
const KOPPA_RIM_Y := -0.005  # alareunan korkeus otsalla
const KOPPA_SEG := [20, 36, 20, 36]  # pisteet paneeleittain: kansi (edessä), karhu (-X), pohja (takana), karhu (+X)


static func add_koppa(c: Node3D) -> void:
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var meshes: Array = []
	for mi in sk.get_children():
		if mi is MeshInstance3D and mi.visible and not (mi.name in ["Eyes", "Eyebrows"]):  # piilotetut vaihtoehtotukat pois
			meshes.append(mi.mesh)
	var key := "koppa"
	for m in meshes:
		key += "/" + str(m.get_rid())
	if not Lukko.on(_cap_cache, key):
		var ring := _headband_ring(meshes, rest.origin, mb, func(_th: float) -> float: return KOPPA_RIM_Y + 0.01, 0.02)
		Lukko.aseta(_cap_cache, key, _koppa_mesh(_koppa_rim(ring)))
	var mi := MeshInstance3D.new()
	mi.mesh = Lukko.hae(_cap_cache, key)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/koppa.gdshader")
	if not Lukko.on(_cap_cache, "koppa_art"):  # mipmapit ajossa (.import-asetukset eivät ole gitissä): kaukaa ei välky
		var img: Image = (load("res://assets/karhu_koppa.png") as Texture2D).get_image()
		img.generate_mipmaps()
		Lukko.aseta(_cap_cache, "koppa_art", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("art", Lukko.hae(_cap_cache, "koppa_art"))
	mi.material_override = mat
	var n := Node3D.new()
	n.add_child(mi)
	n.rotation.x = deg_to_rad(4.0)  # hieman takakenoon
	c.attach("Head", n, CAP_OFFSET + cap_delta(c))


## Suorakaiteen piste kehan matkalla s (alkaa etupaneelin oikeasta kulmasta x = +W/2 ja kiertää -X:n kautta).
static func _koppa_rect(s: float) -> Vector2:
	var hw := KOPPA_W * 0.5
	var hd := KOPPA_D * 0.5
	if s < KOPPA_W:
		return Vector2(hw - s, -hd)
	s -= KOPPA_W
	if s < KOPPA_D:
		return Vector2(-hw, -hd + s)
	s -= KOPPA_D
	if s < KOPPA_W:
		return Vector2(-hw + s, hd)
	s -= KOPPA_W
	return Vector2(hw, hd - s)


## Alareunan muoto: pää ja tukka reunan korkeudella (säde kulmassa θ, 0 = eteen) ja väli, ja koska kartongin piiri on
## pidempi kuin pään, ylimäärä pullistuu eteen ja taakse (kuten pitkät karhupaneelit): r(θ) = pää + väli + k·cos²θ, k niin,
## että piiri on suorakaiteen piiri. Palauttaa pisteet etukeskeltä -X:n suuntaan (kuten suorakaiteen keha).
static func _koppa_rim(ring: Array) -> Array:
	var per := 2.0 * (KOPPA_W + KOPPA_D)
	var steps := 192
	var shape := func(k: float) -> Array:
		var pts := []
		for i in steps:
			var th := -TAU * i / steps
			var f := fposmod(th, TAU) / TAU * NT
			var i0 := int(floorf(f)) % NT
			var r: float = lerpf(ring[i0], ring[(i0 + 1) % NT], f - floorf(f)) + 0.006 + k * pow(cos(th), 2.0)
			pts.append(Vector2(sin(th), -cos(th)) * r)
		return pts
	var lo := 0.0
	var hi := 0.2
	for it in 30:  # puolitushaku: piiri = kartongin piiri
		var mid := (lo + hi) * 0.5
		var pts: Array = shape.call(mid)
		var p_len := 0.0
		for i in steps:
			p_len += (pts[i] as Vector2).distance_to(pts[(i + 1) % steps])
		if p_len < per:
			lo = mid
		else:
			hi = mid
	return shape.call((lo + hi) * 0.5)


static func _koppa_mesh(rim: Array) -> ArrayMesh:
	var per := 2.0 * (KOPPA_W + KOPPA_D)
	# Alareunan kaarenpituustaulukko etukeskeltä -X:n suuntaan.
	var steps := rim.size()
	var arc := [0.0]
	for k in range(1, steps + 1):
		arc.append(arc[k - 1] + (rim[k % steps] as Vector2).distance_to(rim[k - 1]))
	var rim_len: float = arc[steps]
	var rim_at := func(f: float) -> Vector2:
		var target := fposmod(f, 1.0) * rim_len
		var k := clampi(arc.bsearch(target), 1, steps)
		var t: float = (target - arc[k - 1]) / maxf(arc[k] - arc[k - 1], 1e-6)
		return (rim[k - 1] as Vector2).lerp(rim[k % steps], t)
	# Kehän näytteet: paneelien kulmat tarkasti.
	var ss: Array = []
	var lens := [KOPPA_W, KOPPA_D, KOPPA_W, KOPPA_D]
	var acc := 0.0
	for pi_ in 4:
		for k in KOPPA_SEG[pi_]:
			ss.append(acc + lens[pi_] * k / KOPPA_SEG[pi_])
		acc += lens[pi_]
	ss.append(per)
	var rows := 12
	var pt := func(i: int, j: int) -> Vector3:
		var s: float = ss[clampi(i, 0, ss.size() - 1)]
		var h := KOPPA_H * j / rows
		var t := pow(1.0 - float(j) / rows, 1.6)  # alhaalla soikio, ylhäällä suorakaide
		var r := _koppa_rect(fposmod(s, per))
		var e: Vector2 = rim_at.call((s - KOPPA_W * 0.5) / per)
		var q := r.lerp(e, t)
		return Vector3(CAP_C.x + q.x, KOPPA_RIM_Y + h, CAP_C.z + q.y)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_s := ss.size() - 1
	var center := Vector3(CAP_C.x, 0, CAP_C.z)
	for i in n_s:
		for j in rows:
			for tri in [[[i, j], [i + 1, j], [i + 1, j + 1]], [[i, j], [i + 1, j + 1], [i, j + 1]]]:
				var ps: Array = tri.map(func(q: Array) -> Vector3: return pt.call(q[0], q[1]))
				var mid: Vector3 = (ps[0] + ps[1] + ps[2]) / 3.0
				var outward := Vector3(mid.x, 0, mid.z) - center
				# Godotissa etupinta kiertää myötäpäivään: ristitulo osoittaa poispäin katsojasta.
				if (ps[1] - ps[0]).cross(ps[2] - ps[0]).dot(outward) > 0.0:
					tri = [tri[0], tri[2], tri[1]]
				for q in tri:
					var a: int = q[0]
					var b: int = q[1]
					var p: Vector3 = pt.call(a, b)
					# Normaali: kehan suunnassa ruudun oma (paneelien taitteet pysyvät terävinä), pystysuunnassa naapureista.
					var du: Vector3 = pt.call(i + 1, b) - pt.call(i, b)
					var dv: Vector3 = pt.call(a, mini(b + 1, rows)) - pt.call(a, maxi(b - 1, 0))
					var nrm := du.cross(dv).normalized()
					if nrm.dot(outward) < 0.0:
						nrm = -nrm
					st.set_normal(nrm)
					st.set_uv(Vector2(float(ss[a]) / per, 1.0 - float(b) / rows))
					st.add_vertex(p)
	return st.commit()


## Stetson-cowboyhattu (pelaajan päähine, Looks.hat): ruskea huopa, korkea kupu, jonka päällä keskiura edestä taakse
## ja edessä puristukset sivuilla; leveä lieri, joka kaartuu sivuilta ylös ja notkahtaa edestä ja takaa alas; kuvun
## tyvessä tumma nauha ja hopeinen koristelaatta. Aukko sovitetaan hahmon omaan kalloon (_skull_grid kuten lippiksessä),
## ja tukka painetaan hatun alle (_tuck_hair). Mitat lippiksen avaruudessa (CAP_OFFSET pääluun lepopaikasta, -Z eteen).
const STETSON_FELT := Color(0.38, 0.25, 0.14)
const STETSON_BAND := Color(0.16, 0.1, 0.06)
const STETSON_RING_Y := -0.012  # aukon korkeus lippiksen avaruudessa (vaakasuora, otsan yläpuolella)
const STETSON_CROWN_H := 0.125
const STETSON_BRIM := 0.085


static func add_stetson(c: Node3D) -> void:
	var sk: Skeleton3D = c.skeleton
	var rest := _head_rest(c)
	var mb: Basis = (c.model.transform * sk.transform).basis
	var body := vartalo(c)
	var key := "stetson/" + str(body.mesh.get_rid())
	if not Lukko.on(_cap_cache, key):
		var grid := _skull_grid(body.mesh, rest.origin, mb)
		Lukko.aseta(_cap_cache, key, {"grid": grid, "mesh": _stetson_mesh(grid)})
	var data: Dictionary = Lukko.hae(_cap_cache, key)
	_tuck_hair(sk, body, data.grid, rest.origin, mb)
	var h := MeshInstance3D.new()
	h.mesh = data.mesh
	var felt := StandardMaterial3D.new()
	felt.vertex_color_use_as_albedo = true
	felt.vertex_color_is_srgb = true
	felt.roughness = 0.92
	felt.cull_mode = BaseMaterial3D.CULL_DISABLED
	h.material_override = felt
	var hat_node := Node3D.new()
	hat_node.add_child(h)
	# Hopeinen koristelaatta nauhassa vasemmalla sivulla.
	var ring: Array = data.mesh.get_meta("ring")
	var th := PI * 0.5
	var r := _stetson_ring_r(ring, th)
	var concho := MeshInstance3D.new()
	concho.mesh = B.cyl(0.011, 0.011, 0.004, 16)
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color(0.82, 0.83, 0.86)
	silver.metallic = 0.95
	silver.roughness = 0.2
	concho.material_override = silver
	concho.position = Vector3(sin(th), 0, -cos(th)) * (r + 0.004) + Vector3(0, STETSON_RING_Y + 0.016, 0)
	concho.rotation = Vector3(0, 0, PI * 0.5)
	hat_node.add_child(concho)
	c.attach("Head", hat_node, CAP_OFFSET + cap_delta(c))


## Aukon säde kiertokulmassa th (rengas: NT säteen lista), lineaarinen interpolointi.
static func _stetson_ring_r(ring: Array, th: float) -> float:
	var f := fposmod(th, TAU) / TAU * NT
	var i0 := int(floorf(f)) % NT
	return lerpf(ring[i0], ring[(i0 + 1) % NT], f - floorf(f))


static func _stetson_mesh(grid: Array) -> ArrayMesh:
	# Aukon säde kussakin suunnassa: kallon pinta korkeudella STETSON_RING_Y + huopa ja väli.
	var ring := []
	for i in NT:
		var th := TAU * i / NT
		var ps := 0.0
		for it in 5:
			ps = asin(clampf((STETSON_RING_Y - CAP_C.y) / (_skull_r(grid, th, ps) + 0.012), -0.95, 0.95))
		var p := CAP_C + _dir(th, ps) * (_skull_r(grid, th, ps) + 0.012)
		ring.append(Vector2(p.x, p.z).length())
	var y0 := STETSON_RING_Y
	var felt := STETSON_FELT
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Nelikulmio a-b-c-d; kiertosuunta valitaan niin, että pinnan normaali osoittaa vihjeen (ulospäin) puolelle
	# (Godotin etupinta myötäpäivään normaalin puolelta katsottuna; generate_normals laskee normaalit kiertosuunnasta).
	var quad := func(a: Vector3, b: Vector3, cc: Vector3, d: Vector3, col: Color, hint: Vector3) -> void:
		var n := (b - a).cross(d - a).normalized()
		var order := [a, cc, b, a, d, cc]
		if n.dot(hint) < 0.0:
			n = -n
			order = [a, b, cc, a, cc, d]
		for v in order:
			st.set_color(col)
			st.add_vertex(v)
	# Kupu: seinä aukolta ylös, kapenee hieman; etupuristukset painavat seinää sisään yläosassa edessä sivuilla.
	var nv := 10
	var wall := func(th: float, v: float) -> Vector3:
		var r := _stetson_ring_r(ring, th) * lerpf(1.0, 0.9, v)
		var front := maxf(0.0, -cos(th))  # 1 edessä
		var pinch := pow(absf(sin(th)), 1.5) * front * front * smoothstep(0.45, 1.0, v)
		r *= 1.0 - 0.22 * pinch
		var y := y0 + STETSON_CROWN_H * v - 0.012 * (1.0 - front) * v  # kupu laskee hieman taakse
		return Vector3(sin(th) * r, y, -cos(th) * r)
	for i in NT:
		var t0 := TAU * i / NT
		var t1 := TAU * (i + 1) / NT
		for j in nv:
			var v0 := float(j) / nv
			var v1 := float(j + 1) / nv
			var col := STETSON_BAND if v1 <= 0.2 else felt.lightened(0.04 * v0)
			quad.call(wall.call(t0, v0), wall.call(t1, v0), wall.call(t1, v1), wall.call(t0, v1), col, Vector3(sin(t0), 0, -cos(t0)))
	# Katto: seinän yläreunasta keskelle, keskiura edestä taakse (x ≈ 0 painuu alas).
	var nr := 6
	var roof := func(th: float, u: float) -> Vector3:
		var top: Vector3 = wall.call(th, 1.0)
		var p := Vector3(top.x * (1.0 - u), top.y, top.z * (1.0 - u))
		var crease := exp(-pow(p.x / 0.028, 2.0)) * smoothstep(0.0, 0.5, u)
		p.y += 0.012 * sin(u * PI * 0.5) - 0.035 * crease
		return p
	for i in NT:
		var t0 := TAU * i / NT
		var t1 := TAU * (i + 1) / NT
		for j in nr:
			var u0 := float(j) / nr
			var u1 := float(j + 1) / nr
			quad.call(roof.call(t0, u0), roof.call(t1, u0), roof.call(t1, u1), roof.call(t0, u1), felt.lightened(0.06), Vector3.UP)
	# Lieri: aukolta ulos; sivuilla kaartuu ylös, edessä ja takana notkahtaa alas. Reunassa paksumpi kantti.
	var nb := 8
	var brim := func(th: float, t: float, lift: float) -> Vector3:
		var r := _stetson_ring_r(ring, th) + STETSON_BRIM * t
		var side := sin(th) * sin(th)
		var y := y0 + 0.042 * side * t * t - 0.012 * (1.0 - side) * t * t + lift
		return Vector3(sin(th) * r, y, -cos(th) * r)
	for i in NT:
		var t0 := TAU * i / NT
		var t1 := TAU * (i + 1) / NT
		for j in nb:
			var a0 := float(j) / nb
			var a1 := float(j + 1) / nb
			var col := felt.darkened(0.08) if j == nb - 1 else felt
			quad.call(brim.call(t0, a0, 0.0), brim.call(t1, a0, 0.0), brim.call(t1, a1, 0.0), brim.call(t0, a1, 0.0), col, Vector3.UP)
		# Reunan paksuus: kapea pystykaista lierin ulkoreunassa.
		quad.call(brim.call(t0, 1.0, -0.004), brim.call(t1, 1.0, -0.004), brim.call(t1, 1.0, 0.0), brim.call(t0, 1.0, 0.0),
			felt.darkened(0.2), Vector3(sin(t0), 0, -cos(t0)))
	# Pehmeät normaalit: samat kärkipisteet yhdistetään (värin raja, esim. nauha, jää teräväksi).
	st.index()
	st.generate_normals()
	var out := st.commit()
	out.set_meta("ring", ring)
	return out


## Kallon säde suunnittain (θ = kiertokulma, 0 = eteen -Z; ψ = korotuskulma) ilman tukkaa.
static func _skull_grid(mesh: Mesh, origin: Vector3, mb: Basis) -> Array:
	var raw := []
	for i in NT:
		var row := []
		row.resize(NP)
		row.fill(0.0)
		raw.append(row)
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in verts:
		var q: Vector3 = mb * (p - origin) - CAP_OFFSET
		var d := q - CAP_C
		var r := d.length()
		if r < 0.03 or r > 0.2 or q.y < -0.13:
			continue
		var ti := _t_index(atan2(d.x, -d.z))
		var pj := _p_index(asin(clampf(d.y / r, -1.0, 1.0)))
		if pj >= 0:
			raw[ti][pj] = maxf(raw[ti][pj], r)
	# Aukot täytetään naapureista, sitten laajennus (ettei kupu leikkaa kalloa) ja pehmennys.
	for it in 6:
		for i in NT:
			for j in NP:
				if raw[i][j] == 0.0:
					var sum := 0.0
					var n := 0
					for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
						var jj: int = j + o[1]
						if jj < 0 or jj >= NP:
							continue
						var v: float = raw[(i + o[0] + NT) % NT][jj]
						if v > 0.0:
							sum += v
							n += 1
					if n > 0:
						raw[i][j] = sum / n
	var dil := _grid_pass(raw, true)
	return _grid_pass(dil, false)


static func _grid_pass(g: Array, take_max: bool) -> Array:
	var out := []
	for i in NT:
		var row := []
		for j in NP:
			var acc := 0.0
			var n := 0
			for di in [-1, 0, 1]:
				for dj in [-1, 0, 1]:
					var jj: int = clampi(j + dj, 0, NP - 1)
					var v: float = g[(i + di + NT) % NT][jj]
					acc = maxf(acc, v) if take_max else acc + v
					n += 1
			row.append(acc if take_max else acc / n)
		out.append(row)
	return out


static func _t_index(th: float) -> int:
	return int(floorf(fposmod(th, TAU) / TAU * NT + 0.5)) % NT


static func _p_index(ps: float) -> int:
	var f := (rad_to_deg(ps) - PSI_MIN) / (90.0 - PSI_MIN) * (NP - 1)
	return int(round(f)) if f >= -0.5 and f <= NP - 0.5 else -1


## Kallon säde bilineaarisesti.
static func _skull_r(grid: Array, th: float, ps: float) -> float:
	var ft := fposmod(th, TAU) / TAU * NT
	var fp := clampf((rad_to_deg(ps) - PSI_MIN) / (90.0 - PSI_MIN) * (NP - 1), 0.0, NP - 1.001)
	var i0 := int(floorf(ft)) % NT
	var i1 := (i0 + 1) % NT
	var j0 := int(floorf(fp))
	var tt := ft - floorf(ft)
	var tp := fp - j0
	var a: float = lerpf(grid[i0][j0], grid[i1][j0], tt)
	var b: float = lerpf(grid[i0][j0 + 1], grid[i1][j0 + 1], tt)
	return lerpf(a, b, tp)


static func _dir(th: float, ps: float) -> Vector3:
	return Vector3(sin(th) * cos(ps), sin(ps), -cos(th) * cos(ps))


static func _cap_point(grid: Array, th: float, ps: float) -> Vector3:
	return CAP_C + _dir(th, ps) * (_skull_r(grid, th, ps) + CAP_MARGIN)


## Reunan korotuskulma: reuna kulkee otsalta niskaan kallistuvaa tasoa pitkin.
static func _rim_psi(grid: Array, th: float) -> float:
	var y := lerpf(CAP_RIM_FRONT, CAP_RIM_BACK, (1.0 - cos(th)) * 0.5) - CAP_C.y
	var ps := 0.0
	for it in 4:
		ps = asin(clampf(y / (_skull_r(grid, th, ps) + CAP_MARGIN), -0.95, 0.95))
	return ps


static func _cap_crown(grid: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nv := 16
	var pt := func(i: int, j: int) -> Vector3:
		var th := TAU * i / NT
		var ps := lerpf(_rim_psi(grid, th), PI * 0.5, float(j) / nv)
		return _cap_point(grid, th, ps)
	for i in NT:
		for j in nv:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var p: Vector3 = pt.call(q[0], q[1])
				var du: Vector3 = pt.call(q[0] + 1, q[1]) - pt.call(q[0] - 1, q[1])
				var dv: Vector3 = pt.call(q[0], mini(q[1] + 1, nv)) - pt.call(q[0], maxi(q[1] - 1, 0))
				var n := du.cross(dv).normalized()
				if q[1] == nv or n.length() < 0.5:
					n = Vector3.UP
				if n.dot(p - CAP_C) < 0.0:
					n = -n
				st.set_normal(n)
				st.set_uv(Vector2(float(q[0]) / NT, float(q[1]) / nv))
				st.add_vertex(p)
	return st.commit()


static func _cap_brim(grid: Array, top_col := CAP_NAVY, piping := CAP_PIPING) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var under_col := Color(0.03, 0.03, 0.035)
	var n := 24
	var thick := 0.006
	var inner := []
	var outer := []
	var tips := []
	# Kuvun leveys reunan kohdalla (sivuilla, θ = ±90°).
	var half_w := 0.0
	for th in [PI * 0.5, -PI * 0.5]:
		half_w = maxf(half_w, absf(_cap_point(grid, th, _rim_psi(grid, th)).x))
	half_w *= 0.97
	var front_z := _cap_point(grid, 0.0, _rim_psi(grid, 0.0)).z
	for k in n + 1:
		# Pitkä, pyöreä D-lippa, joka kaartuu voimakkaasti sivuilta alas (esikaareva) ja laskee kärkeä kohti.
		var a := deg_to_rad(lerpf(-BRIM_SPAN, BRIM_SPAN, float(k) / n))
		var p_in := _cap_point(grid, a, _rim_psi(grid, a)) + Vector3(0, 0.003, 0)
		var d := Vector3(sin(a), 0, -cos(a))
		var reach := 0.088 * pow(maxf(cos(a * 90.0 / BRIM_SPAN * 0.98), 0.0), 0.5) + 0.004
		# Ääriviiva ylhäältä: sivut suoraan eteen pään leveydellä (yli menevä osa leikattu pois),
		# etureuna kaartuu pyöreästi sivuihin.
		var p_out := p_in + d * reach
		p_out.x = clampf(p_in.x + d.x * reach * 0.25, -half_w, half_w)
		var u := clampf(absf(p_out.x) / half_w, 0.0, 1.0)
		var outline := front_z - 0.088 * sqrt(maxf(1.0 - pow(u, 2.4), 0.0))
		p_out.z = minf(p_in.z - 0.004, outline)
		var side := pow(sin(a), 2.0)
		p_out.y = p_in.y - 0.02 - 0.03 * side * (reach / 0.09 + 0.3)
		inner.append(p_in)
		outer.append(p_out)
		tips.append(reach)
	# Kolme riviä pituussuunnassa: lippa kaartuu myös pituussuunnassa alaspäin.
	var rows := 3
	var grid_pts := []
	for r in rows + 1:
		var t := float(r) / rows
		var row := []
		for k in n + 1:
			var a_in: Vector3 = inner[k]
			var b_out: Vector3 = outer[k]
			var p := a_in.lerp(b_out, t)
			p.y -= sin(t * PI) * 0.004 * (1.0 - pow(sin(deg_to_rad(lerpf(-BRIM_SPAN, BRIM_SPAN, float(k) / n))), 2.0))
			row.append(p)
		grid_pts.append(row)
	var dn := Vector3.DOWN * thick
	for r in rows:
		for k in n:
			var a0: Vector3 = grid_pts[r][k]
			var a1: Vector3 = grid_pts[r][k + 1]
			var b0: Vector3 = grid_pts[r + 1][k]
			var b1: Vector3 = grid_pts[r + 1][k + 1]
			var up := (b0 - a0).cross(a1 - a0).normalized()
			if up.y < 0.0:
				up = -up
			for tri in [[a0, b0, b1], [a0, b1, a1]]:
				for v in tri:
					st.set_color(top_col)
					st.set_normal(up)
					st.add_vertex(v)
				for v in [tri[0], tri[2], tri[1]]:
					st.set_color(under_col)
					st.set_normal(-up)
					st.add_vertex(v + dn)
	# Etureunan paksuus: keltainen kerrosraita (sandwich) mustien pintojen välissä.
	for k in n:
		var b0: Vector3 = grid_pts[rows][k]
		var b1: Vector3 = grid_pts[rows][k + 1]
		var prev: Vector3 = grid_pts[rows - 1][k]
		var fwd := (b0 - prev).normalized()
		var mid := dn * 0.5
		for v in [b0, b0 + mid, b1 + mid, b0, b1 + mid, b1]:
			st.set_color(top_col)
			st.set_normal(fwd)
			st.add_vertex(v)
		for v in [b0 + mid, b0 + dn, b1 + dn, b0 + mid, b1 + dn, b1 + mid]:
			st.set_color(piping)
			st.set_normal(fwd)
			st.add_vertex(v)
	return st.commit()


## Tukka kuvun alle: reunan yläpuoliset tukan pisteet painetaan kallon pinnan sisäpuolelle. reuna = hatun oma reuna
## lippiksen avaruudessa (tuck_hair) tai tyhjä = lippiksen reuna.
static func _tuck_hair(sk: Skeleton3D, body: MeshInstance3D, grid: Array, origin: Vector3, mb: Basis, reuna := {}) -> void:
	var inv := mb.inverse()
	for mi in sk.get_children():
		if not (mi is MeshInstance3D) or mi == body or mi.name in ["Eyes", "Eyebrows", "Nannit", "Parta"] or not mi.visible:
			continue
		var src: Mesh = mi.mesh
		# Vaatteet, jotka eivät yllä leukaan asti (paita, housut, kengät), ohitetaan rajojensa perusteella: pisteiden läpikäynti
		# maksaisi hahmoa kohti enemmän kuin tukan (soittokunta, sotilaat).
		if (Transform3D(mb, -(mb * origin) - CAP_OFFSET) * src.get_aabb()).end.y < CAP_C.y - 0.12:
			continue
		var out := ArrayMesh.new()
		var changed := false  # vain verkko, jonka pisteitä painettiin, rakennetaan uudelleen (ei vaatteita, ripsiä)
		for si in src.get_surface_count():
			var arr := src.surface_get_arrays(si)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c0 := PackedFloat32Array()  # CUSTOM0 (hair.gdshader): x = heilahduspaino, w = painumaraja
			if arr[Mesh.ARRAY_CUSTOM0] != null:
				c0 = arr[Mesh.ARRAY_CUSTOM0]
			for v in verts.size():
				var q: Vector3 = mb *(verts[v] - origin) - CAP_OFFSET
				var d := q - CAP_C
				var r := d.length()
				if r < 0.001:
					continue
				var th := atan2(d.x, -d.z)
				var ps := asin(clampf(d.y / r, -1.0, 1.0))
				# Reunan alapuolinen tukka näkyy. Painoraja on hieman reunan alla (kolmiot, joiden toinen pää on kuvun alla,
				# eivät lävistä reunaa) ja otsalla lipan kohdalla selvästi alempana: otsatukka jää lippiksen alle.
				var band := lerpf(0.45, 0.12, smoothstep(0.9, 1.5, absf(th)))
				if not reuna.is_empty():
					var alla := -(reuna.taso as Plane).distance_to(q)
					if alla > lerpf(0.02, 0.007, smoothstep(0.9, 1.5, absf(th))):
						# Otsatukka reunan alla lasketaan otsaa vasten: juuri on hatun alla, muuten suortuva jäisi irti ilmaan.
						# Sivuilla ja takana tukka levenee vasta reunan alapuolella: muuten kolmio kulkisi reunan ulkopuolelta kuvun alle.
						var vapaa := _skull_r(grid, th, ps) + lerpf(0.003, 0.025, smoothstep(0.0, 0.07, alla)) + 0.06 * smoothstep(0.8, 1.3, absf(th)) * smoothstep(0.005, 0.06, alla)
						if alla < 0.07 and r > vapaa:
							verts[v] = origin + inv * (CAP_C + d / r * vapaa + CAP_OFFSET)
							changed = true
						continue
				elif ps < _rim_psi(grid, th) - band:
					continue
				# Tiukasti kallon pintaan kankaan alle (ei kallon sisään: stetsonin alta näkyi iho tukan läpi).
				var lim := _skull_r(grid, th, ps) + CAP_MARGIN * 0.25
				var e := 0.0
				if not reuna.is_empty():
					var s := q if r <= lim else CAP_C + d / r * lim
					e = Vector2((s.x - (reuna.pos as Vector3).x) / float(reuna.rx), (s.z - (reuna.pos as Vector3).z) / float(reuna.rz)).length()
				if r > lim or e > 1.0:
					if r > lim:
						q = CAP_C + d / r * lim
					if e > 1.0:  # reunuksen soikion sisään
						q.x = (reuna.pos as Vector3).x + (q.x - (reuna.pos as Vector3).x) / e
						q.z = (reuna.pos as Vector3).z + (q.z - (reuna.pos as Vector3).z) / e
						# Kallo ei ole tarkka soikio: tukka ei saa painua ihon alle, muuten päänahka näkyy reunan alta.
						var dk := q - CAP_C
						var rk := dk.length()
						var iho := _skull_r(grid, atan2(dk.x, -dk.z), asin(clampf(dk.y / maxf(rk, 0.001), -1.0, 1.0))) + 0.001
						if rk < iho:  # enintään 3 mm soikion yli: hatun sisäpinta on 4 mm:n päässä
							var ulos := CAP_C + dk / rk * iho
							var eu := Vector2((ulos.x - (reuna.pos as Vector3).x) / float(reuna.rx), (ulos.z - (reuna.pos as Vector3).z) / float(reuna.rz)).length()
							q = q.lerp(ulos, clampf(0.0028 / float(reuna.rx) / maxf(eu - 1.0, 0.0001), 0.0, 1.0))
					verts[v] = origin + inv * (q + CAP_OFFSET)
					changed = true
					if c0.size() == verts.size() * 4 and mi.has_meta("hair_press"):  # ei MPFB-tukan lepopaikkaan (kampaus.gd)
						c0[v * 4] = 0.0  # lippiksen alla tukka on jäykkä (ei painu, ei heilu)
						c0[v * 4 + 3] = 0.0
					elif c0.size() == verts.size() * 4 and mi.has_meta("kampaus_alku"):
						c0[v * 4 + 3] = 0.0  # MPFB-kampaus: ei laineen varjoa eikä kiharan kohoumaa hatun läpi
			arr[Mesh.ARRAY_VERTEX] = verts
			if c0.size() > 0:
				arr[Mesh.ARRAY_CUSTOM0] = c0
			var fmt: int = (src as ArrayMesh).surface_get_format(si)
			var keep := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, fmt & keep)  # CUSTOM0 säilyy
			out.surface_set_material(si, src.surface_get_material(si))
		if changed:
			# Lakki voi lähteä päästä (character.gd tukka_vapaaksi): molemmat verkot talteen.
			if not mi.has_meta("tukka_vapaa"):
				mi.set_meta("tukka_vapaa", src)
			mi.set_meta("tukka_painettu", out)
			mi.mesh = out


## Harmaapään kumara selkä.
static func hunch(c: Node3D, amount := 0.3) -> void:
	c.set_override("spine_01", Vector3.RIGHT, -amount * 0.5)
	c.set_override("spine_03", Vector3.RIGHT, -amount * 0.5)
	c.set_override("neck_01", Vector3.RIGHT, amount * 0.6)
