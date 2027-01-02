extends RefCounted
## Tilanne päiväkirjan etusivulle (journal.gd "tilanne", piirto tilanne_sivu.gd, docs/tarinan-ohjaus.md): päämäärä, seuraava
## askel ja se, miten Santtu, Helena ja Roivainen suhtautuvat ja millaista rahaa on tienattu. Kaikki sanoin, ei lukuja.
## Sanojen rajat ovat samat kuin loppujen ehdot (rikos/muutto_kajaani.gd valitse), joten etusivu ei lupaa muuta kuin loppu
## antaa. Muutoksen syy on tarina_tila.gd syyt ("muuta" kolmas argumentti). Teksti on sankarin omaa käsialaa.

const Muutto := preload("res://scripts/rikos/muutto_kajaani.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const TarinaTila := preload("res://scripts/tarina_tila.gd")

const RIVI_MAX := 82  # kaksi käsinkirjoitettua riviä kuvan vieressä

## Luku (quests.gd CHAPTERS, ei rinnakkaisia) -> mihin ollaan menossa ja miksi.
const PAAMAARA := {
	"prologi": "Yösija. Kotiin ei oo asiaa, ja Santtu lupas patjan.",
	"luku2": "Jäähä Santun mökille. Se onnistuu, jos hommat tulee tehtyä.",
	"luku7": "Mopon avaimet. Santtu antaa ne, ku näkee, että musta on töihin.",
	"luku_tynnyri": "Mopon avaimet. Santtu lupas tynnyrisaunan kylälle, ja mää teen sen.",
	"avaimet": "Mopon avaimet. Kaikki sovittu on tehty.",
	"luku3": "Vaala tutuksi. Nyt ku on mopo, pitäs joku muuki tuntea ku Santtu.",
	"luku_helena": "Helena. Kerranki joku, jonka kans ei tarvi esittää mitään.",
	"luku_kamppa": "Oma kämppä Vaalasta. Santun nurkissa ei voi asua loputtomiin.",
	"luku_kajaani": "Kajaani. Uus alku vaatii työn ja asunnon.",
	"luku_muutto": "Muutto Kajaaniin. Kaikki, mitä oon tehny, tulee mukana.",
	"": "Ihan normipäivää.",
}

## "Jos muuttaisin nyt": loppu (muutto_kajaani.gd valitse) enteenä, ei lopun nimeä. Näkyy näytöksessä III ennen muuttoa.
const ENNE := {
	1: "Roivainen ois kuorman vieressä vastassa.",
	2: "pomo ois uuden kämpän rapussa ennen mua.",
	3: "rahaa ois, muttei ketään, kenen kans sen jakais.",
	4: "Helena tulis mukaan ja kattois mun rahoja pitkään.",
	5: "istuisin illat yksin.",
	6: "kaikki tärkiät ois mukana.",
	7: "jotaki jäis kesken. Santulla on joku asia, mitä se ei oo sanonu.",
}


static func santtu(v: float) -> Dictionary:
	if v >= Muutto.LUOTTAMUS_RAJA:
		return {"id": "oma", "sana": "omaa väkeä", "teksti": "Tulis mukaan, vaikka lähtisin mihin.", "hyva": 1.0}
	match Luottamus.savy(v):
		"epaluuloinen":
			return {"id": "epaluuloinen", "sana": "epäluuloinen", "teksti": "Kattoo vielä, onko musta mihinkään. Hommat kunnolla, niin se siitä.", "hyva": 0.2}
		"lampeneva":
			return {"id": "lampeneva", "sana": "lämpenee", "teksti": "Kaataa jo kahvit pyytämättä. Vielä muutama hyvä päivä.", "hyva": 0.5}
	return {"id": "luottaa", "sana": "luottaa muhun", "teksti": "Pitää mua luotettavana. Ei vielä ihan omaa väkeä.", "hyva": 0.75}


## tila: "lahtenyt" (huumetie, Helena lähti), "varoitettu" (ensimmäinen varoitus) tai "".
static func helena(v: float, tila := "") -> Dictionary:
	if tila == "lahtenyt":
		return {"id": "lahtenyt", "sana": "lähti", "teksti": "Kuuli, mitä myyn, ja otti junan. Takas vaan, jos elän pitkään siivosti.", "hyva": 0.0}
	if tila == "varoitettu":
		return {"id": "varoitettu", "sana": "suuttunu", "teksti": "Kuuli, mitä myyn. Toista kertaa se ei kuuntele.", "hyva": 0.1}
	if v >= Muutto.HELENA_RAJA:
		return {"id": "yhdessa", "sana": "yhessä", "teksti": "Vois muuttaa mun kans saman katon alle.", "hyva": 1.0}
	if v >= 45.0:
		return {"id": "laheinen", "sana": "läheinen", "teksti": "Oottaa, että pidän mitä lupaan. Vielä jotaki puuttuu.", "hyva": 0.75}
	if v >= 25.0:
		return {"id": "tykkaa", "sana": "tykkää musta", "teksti": "Nauraa mun jutuille. Vois viiä sen johonki.", "hyva": 0.6}
	return {"id": "tuttu", "sana": "vasta tuttu", "teksti": "Juttelee mielellään. Ei vielä tiiä, mikä mies oon.", "hyva": 0.4}


## Rajat samat kuin Riskit-sivulla (rikos/kuumuus.gd sanoin): 50 on ratsatun kämpän ja 90 pidätyksen raja.
static func roivainen(k: float) -> Dictionary:
	if k <= 0.0:
		return {"id": "ei_tunne", "sana": "ei tunne mua", "teksti": "Päivää sanotaan, muuta ei. Näin on hyvä.", "hyva": 1.0}
	if k < 30.0:
		return {"id": "utelias", "sana": "vähän utelias", "teksti": "Kattoo ku oon ohi menossa. Ei vielä tiiä mun nimeä.", "hyva": 0.75}
	if k < Muutto.KUUMUUS_RATSATTU:
		return {"id": "peraan", "sana": "kattoo perään", "teksti": "Hiljasia päiviä, niin se unohtaa.", "hyva": 0.45}
	if k <= 70.0:
		return {"id": "nimi", "sana": "tietää mun nimen", "teksti": "Nimi ja mopon rekisteri on vihossa. Nyt pitää olla hiljaa.", "hyva": 0.25}
	if k < Muutto.KUUMUUS_PIDATYS:
		return {"id": "kuuma", "sana": "oottaa virhettä", "teksti": "Yks erehys, ja istun putkassa.", "hyva": 0.1}
	return {"id": "tulikuuma", "sana": "tulossa", "teksti": "Se on vastassa, jos nyt lähen mihinkään.", "hyva": 0.0}


static func rahat(osuus: float, velka: int) -> Dictionary:
	if velka > 0:
		return {"id": "velka", "sana": "velkaa", "teksti": "Mopopojille %d mk. Velkasena ei muuteta mihinkään." % velka, "hyva": 0.0}
	match TarinaTila.tien_nimi(osuus):
		"puhdas":
			return {"id": "puhdas", "sana": "puhasta", "teksti": "Omilla käsillä tienattua. Tätä voi kertoa kenelle vaan.", "hyva": 1.0}
		"harmaa":
			return {"id": "harmaa", "sana": "vähän harmaata", "teksti": "Osa on sellasta, mistä en kerro Santulle. Kunnon töillä se pienenee.", "hyva": 0.45}
	return {"id": "pimea", "sana": "likasta", "teksti": "Nopiaa rahaa. Kukaan ei kysy, mistä, ja se on huono merkki.", "hyva": 0.1}


## Ketä etusivulla näkyy: [avain, taso]. Helena tulee, kun hänet on tavattu, Roivainen näytöksessä II (tai kun poliisi on
## jo kiinnostunut) ja rahat ensimmäisestä ansaitusta markasta tai velasta.
static func tasot(game: Node) -> Array:
	var t = game.quests.tarina
	var ve = game.rikos_osa("velka")
	var velka: int = int(ve.velka) if ve != null else 0
	var out := [["santtu", santtu(t.arvo("luottamus"))]]
	if "helena_tavattu" in game.tilat.firsts:
		var he = game.rikos_osa("helena")
		var tila := ""
		if he != null and he.lahtenyt:
			tila = "lahtenyt"
		elif he != null and he.varoitukset > 0 and not t.lippu("helena_lupaus"):
			tila = "varoitettu"
		out.append(["helena", helena(t.arvo("helena"), tila)])
	if t.naytos >= 2 or t.arvo("kuumuus") > 0.0:
		out.append(["roivainen", roivainen(t.arvo("kuumuus"))])
	if t.ansaittu() > 0.0 or velka > 0:
		out.append(["rahat", rahat(t.tie_osuus(), velka)])
	return out


const MITTARI := {"santtu": "luottamus", "helena": "helena", "roivainen": "kuumuus"}


## Etusivun sisältö: kesken = avoimen luvun id (quests.gd build), tavoite = tavoiterivin teksti, kartalla = onko "!"-merkki.
static func kokoa(game: Node, kesken: String, tavoite: String, kartalla: bool) -> Dictionary:
	var t = game.quests.tarina
	var ihmiset: Array = []
	for r in tasot(game):
		var d: Dictionary = r[1].duplicate()
		d["kuka"] = r[0]
		d["syy"] = t.syyt.get(MITTARI.get(r[0], ""), [])
		ihmiset.append(d)
	var enne := ""
	if t.naytos >= 3 and not t.lippu("loppu_nahty"):
		enne = ENNE[Muutto.valitse(game.rikos_osa("muutto_kajaani").arvot())]
	return {"paiva": game.day, "viikonpaiva": game.WEEKDAYS[game._weekday()], "naytos": t.naytos, "matka": matka(game),
		"paamaara": PAAMAARA[avain(game, kesken)], "tavoite": tavoite.trim_prefix("Tavoite: "), "kartalla": kartalla,
		"ihmiset": ihmiset, "enne": enne}


static func avain(game: Node, kesken: String) -> String:
	if game.arki.prologi():
		return "prologi"
	for ch in game.quests.CHAPTERS:
		if ch.id == kesken and int(ch.get("naytos", 1)) > game.quests.tarina.naytos:
			return "avaimet"
	return kesken


## Nykyisen näytöksen tehtyjen pakollisten vaiheiden osuus 0–1: paikka etusivun tiellä.
static func matka(game: Node) -> float:
	var q = game.quests
	var n := 0
	var tehty := 0
	for ch in q.CHAPTERS:
		if int(ch.get("naytos", 1)) != q.tarina.naytos or ch.get("parallel", false):
			continue
		for st in ch.get("steps", []):
			if not st.get("optional", false):
				n += 1
				tehty += int(q.check(st.done, game.tilat.firsts, game.quest_flag))
	return float(tehty) / maxf(n, 1.0)
