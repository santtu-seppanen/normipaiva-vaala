extends "res://scripts/rikos/osa.gd"
## Luku 6 Oma kämppä (#169, docs/tarinarunko.md): muutto pois Santun mökiltä Vaalaan. Kolme kämppää, yksi kerrallaan:
## - "kiertotie": Kiertotie 3:n päädyn sivuasunto (talot ovat laserin ja kuvan mukaan yksikerroksisia, joten rungon
##   "yläkerta" on päädyn oma asunto). Takuu 150 mk + vuokra 60 mk/vko. Ehto: Santun suositus (luottamus >= 60) tai Kaisuan
##   emännän (talkooruoan kysymykseen vastattiin totuudella, lippu emanta_totuus; emäntä soittaa Raunolle). Kysytään
##   Santulta, jolla on avain. Puhdas: Helena viihtyy (+5 vierailusta, helena.gd).
## - "gasthaus": Gasthaus Vaalan huone (Vaalantie 16). 40 mk/vko käteisellä, ei takuuta eikä ehtoja. Kalustettu (sänky, pöytä).
## - "asema": aseman yläkerta. Ilmainen: mopopojat järjestää, jos velka on auki tai myyty vähintään 5 annosta. Kämppä on
##   varasto: kun kuumuus > 70, Roivainen ratsaa sen (PIDÄTETTY, kämppä menee, lippu kamppa_ratsattu luvun 8 loppua varten).
## Tarjoukset tulevat, kun luku 4 Vaala on tehty. Vuokraus antaa avaimen; ensimmäisellä kerralla kämpän ovella on
## muuttopäivä (main.gd _kamppa_muutto, cutscene.gd muuttopaiva) ja legendaarinen hetki "oma_kamppa". Sen jälkeen aamu alkaa
## kämpästä (main.gd _kamppa_morning), ja WASTED ja yön raja herättävät kotoa. Vuokra veloitetaan maanantaiaamuna
## (rahat taskusta); kaksi maksamatta jäänyttä peräkkäin = häätö, ja ollaan taas Paapelissa.
## Kalusteet: sänky Santun vintiltä, jääkaappi ja pöytä K-Marketin ilmoitustaululta, nojatuoli muutossa (Santun mummon).
## Puhelin kämpässä: Santtu soittaa perjantaisin (lauantain saunavuoro Paapelissa: luottamus +2 kerran viikossa) ja
## Helena soittaa Kajaanista, kun luku 4, kämppä ja luku 5 ovat valmiit: Kajaani aukeaa (lippu kajaani_auki, näytös III).
## Vaimo soittaa kerran, aikaisintaan seuraavana päivänä (tarinarunko "Vaimo"): ei nimeä eikä kotia, vain ääni. Vastaus
## "Ihan normipäivää" (lippu vaimo_normipaiva) näkyy loppukohtauksissa 4–6 jälkikirjoituksena.

const KAMPAT := {
	"kiertotie": {"nimi": "Kiertotie 3", "takuu": 150.0, "vuokra": 60.0, "ovi": "kamppa_kiertotie"},
	"gasthaus": {"nimi": "Gasthaus Vaala", "takuu": 0.0, "vuokra": 40.0, "ovi": "gasthaus"},
	"asema": {"nimi": "aseman yläkerta", "takuu": 0.0, "vuokra": 0.0, "ovi": "kamppa_asema"},
}
const KALUSTEET := ["sanky", "poyta", "jaakaappi", "nojatuoli"]
const SUOSITUS_RAJA := 60.0  # Santun luottamus
const MYYTY_RAJA := 5  # mopopojat: myydyt annokset
const RATSIA_RAJA := 70.0  # kuumuus, jonka ylittyessä aseman yläkerta ratsataan
const RASTIT_HAATO := 2
const JAAKAAPPI_HINTA := 30.0
const POYTA_HINTA := 15.0
const SANKY_KANTO_MIN := 90.0  # ilman Talbotia sänky kannetaan osissa mopon tarakalla

const SANTTU_KYSY_EI := "Kämppä? Ensin näytät, että pärjäät omillas. Kuka sua suosittelis? Mää en vielä."
const SANTTU_KYSY_OK := "No sehän on hyvä. Kiertotie kolmosen Raunolla on päädyssä sivuasunto tyhjänä. Mää soitan sille, että sää oot kunnon mies. Takuu satanen ja viiskymppiä, vuokra kuuskymppiä viikossa. Avain on mulla."
const SANTTU_AVAIN := "Rauno jätti avaimen mulle. Rahat tänne, mää vien ne sille. Ja pidä se paikka siistinä, se on Raunon äitivainaan asunto."
const EMANTA_SOITTI := "Kaisuan emäntä soitti jo Raunolle: sää kuulemma puhut totta, vaikka se ei oo aina helppoa. Kiertotie kolmosen päädyssä on sivuasunto tyhjänä. Takuu satanen ja viiskymppiä, vuokra kuuskymppiä viikossa. Avain on mulla."
const GASTHAUS_TARJOUS := "Viikoksi? Neljäkymmentä käteisellä joka maanantai, ei takuita eikä kysymyksiä. Huone kolme, rappusista vasemmalle."
const GASTHAUS_HELLO := "Huomenta, vuokralainen. Huone kolme on paikallaan."
const MOPOPOJAT_HELLO := "Kuulin, että sää tarviit kämpän. Aseman yläkerta on tyhjänä. Ilmatteeks, kunhan meiän laatikot saa olla siellä."
const MOPOPOJAT_OTA := "Avain on räystään alla. Laatikoihin ei kosketa, eikä niistä puhuta. Tervetuloa naapuriin."
const SANKY_TALBOT := "Mummon vanha sänky on vintillä. Masa tuo sen Talbotilla, ku se kerkiää. ... Se kerkesi jo, ja haki samalla kaljat."
const SANKY_KANTO := "Mummon vanha sänky on vintillä. Talbotti ei kulje? No kanna ite. Kolme reissua mopon tarakalla, pääty kerrallaan."
const ILMOITUSTAULU := "Kauppias osoittaa ilmoitustaulua: \"Siinä on kaikki. Rautaharkon jääkaappi kolmekymppiä, keittiönpöytä tuoleineen viistoista. Soita numeroon, ne tuo itte.\""
const MUUTTO_POIS := "Avaimet takasin. Kiitti ja hei."
const HAATO := "Vuokra jäi toisen kerran maksamatta. Kämppä meni: tavarat odottivat aamulla Paapelin kuistilla, ja Santtu sanoi vain: \"No niin.\""
const RATSIA := "Roivainen ratsasi aseman yläkerran. Mopopoikien laatikoista löytyi kaikki, ja avain oli sun taskussa."
const RATSIA_AAMU := "Roivainen ratsasi aseman yläkerran yöllä. Laatikot ja patja vietiin, ovessa on sinetti. Heräsit Paapelin kuistilta.\n"
const HELENA_SOITTO := [
	"Moi! Tää on Helena, Kajaanista. Sain sun numeron serkulta.",
	"Sisko sanoo, että paperitehtaalle otetaan sijaisia. Ja Pitkässä Tanelissa on perjantaina bändi.",
	"Tuu käymään. Junalla pääsee, ja mopon saa mukaan. Mää ootan.",
]
const SANTTU_SOITTO := "Täällä Santtu. Huomenna on lauantai. Sauna lämpiää kuudelta, ja halot ei hakkaa ittiään. Tuu käymään."
const VAIMO_HELLO_TEMPUT := "Hei. Tässä... no, minä. Näin sut paikallistelevisiossa, niissä VHS-tempuissa mopon kanssa. Ootko sää kunnossa?"
const VAIMO_HELLO := "Hei. Tässä... no, minä. Santtu antoi tän numeron. Halusin vaan kuulla, ootko sää kunnossa."
const VAIMO_VASTAUS := "Hiljaisuus. Sitten: \"Hyvä. ... Pidä huolta ittestäs.\" Puhelu katkeaa."
const KAJAANI_AUKI := "KAJAANI AUKEAA: juna, linja-auto ja taksiretket Kajaaniin lähtevät Vaalasta."

var kamppa := ""  # nykyinen kämppä ("" = asuu Santun mökillä)
var muutto := false  # muuttopäivä pidetty: kämppä on koti (aamut, WASTED, yön raja)
var avain_day := -1
var maksettu_asti := -1  # vuokra maksettu tähän päivään (maanantai) asti
var rastit := 0  # maksamatta jääneet vuokrat peräkkäin
var takuu := 0.0  # maksettu takuu (palautuu, kun muuttaa pois ilman rästejä)
var kalusteet := {"sanky": false, "poyta": false, "jaakaappi": false, "nojatuoli": false}
var suositus := ""  # "santtu" tai "emanta": Kiertotien sivuasunto tarjolla
var myyty := 0  # huumemyynnit (mopopoikien ehto)
var puhelu := ""  # kämpän puhelin soi: "helena" tai "santtu"
var santtu_soitti_vko := -1
var lauantai_vko := -1
var nojatuoli_day := -1
var jaakaappi_day := -1
var ratsattu := false
var kajaani_day := -1  # Helenan soitto vastattu (Kajaani auki) tänä päivänä
var vaimo_soitti := false
var _taulu_auki := false  # K-Marketin ilmoitustaulu luettu tällä käynnillä (kauppiaan ostovalinnat näkyviin)


func _init() -> void:
	talkers = ["puhelin_helena", "puhelin_santtu", "puhelin_vaimo"]


func _t():
	return game.quests.tarina


func _viikko(d: int) -> int:
	return (d - 1) / 7


## Kämppä on koti: muuttopäivä pidetty (aamu alkaa kämpästä).
func koti() -> bool:
	return kamppa != "" and muutto


func nimi_kamppa(k := "") -> String:
	var kk := kamppa if k == "" else k
	return str(KAMPAT[kk].nimi) if KAMPAT.has(kk) else ""


func ovi() -> String:
	return str(KAMPAT[kamppa].ovi) if KAMPAT.has(kamppa) else ""


func _luku_tehty(id: String) -> bool:
	for ch in game.quests.CHAPTERS:
		if ch.id == id:
			return game.quests.luku_tehty(ch, game.tilat.firsts, game.quest_flag)
	return false


## Kämppiä tarjotaan, kun luku 4 Vaala on tehty eikä kämppää vielä ole.
func tarjolla() -> bool:
	return kamppa == "" and game.quests.tarina.naytos >= 2 and _luku_tehty("luku3")


func _talbot_valmis() -> bool:
	return "talbot_maalattu" in game.tilat.firsts


func _k_market() -> bool:
	return game._shop_vaala and game._shop_vaala_id == "kmarket"


func asema_ehto() -> bool:
	return float(_t().arvo("velka")) > 0.0 or myyty >= MYYTY_RAJA


## Vuokraus: takuu ja ensimmäinen viikko heti. Ensimmäinen maanantaiveloitus vasta, kun viikkoa on kulunut vähintään
## neljä päivää (perjantaina vuokrattu ei maksa jo kolmen päivän päästä).
func vuokraa(k: String) -> String:
	var d: Dictionary = KAMPAT[k]
	var hinta: float = float(d.takuu) + float(d.vuokra)
	if game.money < hinta:
		return "Rahat ei riitä (%s mk)." % game._eur(hinta)
	game.money -= hinta
	if hinta > 0.0:
		Sfx.play("coin", -4.0)
	kamppa = k
	muutto = false
	avain_day = game.day
	takuu = float(d.takuu)
	rastit = 0
	var wd: int = (game.day - 1) % 7
	var seur: int = game.day + (7 - wd)
	maksettu_asti = seur if seur - game.day >= 4 else seur + 7
	_t().aseta_lippu("kamppa_avain")
	game.tilat.first("kamppa_avain", 0.3)
	game._save_game()
	return "Avain taskuun: %s. Muuttopäivä, kun menet kämpän ovelle." % nimi_kamppa(k)


## Muuttopäivä pidetty (main.gd _kamppa_muutto): koti vaihtuu, nojatuoli tulee Santulta.
func muutto_tehty() -> void:
	muutto = true
	kalusteet.nojatuoli = true
	_t().aseta_lippu("kamppa_muutto")
	game.tilat.first("oma_kamppa", 0.5)
	_kalusteet_valmis()
	game._save_game()


## Kalusteet koossa (luvun 6 vapaaehtoinen vaihe): sänky, pöytä ja jääkaappi (Gasthausin huoneessa sänky ja pöytä valmiina).
func _kalusteet_valmis() -> void:
	var g := kamppa == "gasthaus"
	if (kalusteet.sanky or g) and (kalusteet.poyta or g) and kalusteet.jaakaappi:
		_t().aseta_lippu("kamppa_kalusteet")


func muuta_pois() -> String:
	var palautus := takuu if rastit == 0 else 0.0
	game.money += palautus  # ei ansio: oma takuu takaisin (tie.gd K2)
	kamppa = ""
	muutto = false
	takuu = 0.0
	rastit = 0
	puhelu = ""
	game._save_game()
	return MUUTTO_POIS + (" Takuu %s mk takaisin." % game._eur(palautus) if palautus > 0.0 else "")


## Aseman yläkerran ratsia (main.gd kutsuu ovella ja nukkumaan mennessä): true = ratsia alkoi.
func ratsia_ehto() -> bool:
	return kamppa == "asema" and float(_t().arvo("kuumuus")) > RATSIA_RAJA


func ratsia_nyt() -> bool:
	if not ratsia_ehto():
		return false
	kamppa = ""
	muutto = false
	ratsattu = true
	puhelu = ""
	_t().aseta_lippu("kamppa_ratsattu")
	game._rikos_loppu("pidatys", RATSIA)
	return true


## Ratsia, kun pelaaja herää kämppään (aamu, WASTED, tallennuksen jatko): kämppä menee kuten ovella, mutta pidätystä
## ei voi ajaa välianimaation aikana (_rikos_loppu palaa tilassa cutscene). Palauttaa aamun viestin.
func ratsia_hiljaa() -> String:
	if not ratsia_ehto():
		return ""
	kamppa = ""
	muutto = false
	ratsattu = true
	puhelu = ""
	_t().aseta_lippu("kamppa_ratsattu")
	return RATSIA_AAMU


## Helenan soitto Kajaanista: luku 4, muutto ja luku 5 (lupaus) valmiit, Kajaani vielä kiinni.
func helena_soittaa() -> bool:
	return koti() and not _t().lippu("kajaani_auki") and _luku_tehty("luku3") and _t().lippu("helena_lupaus") \
		and game.day > game.rikos_osa("helena").lupaus_day  # lupausiltana Helena on vielä Vaalassa


## Vaimon ainoa soitto: Kajaani auki (luku 6 tehty) vähintään päivä sitten.
func vaimo_soittaa() -> bool:
	return koti() and not vaimo_soitti and _t().lippu("kajaani_auki") and game.day > kajaani_day


## Kämppään tultaessa tai siellä herätessä: soiko puhelin? Helena ensin, sitten vaimo kerran, Santtu perjantaisin kerran
## viikossa.
func tarkista_puhelu() -> String:
	if not koti():
		puhelu = ""
	elif helena_soittaa():
		puhelu = "helena"
	elif vaimo_soittaa():
		puhelu = "vaimo"
	elif (game.day - 1) % 7 == 4 and santtu_soitti_vko != _viikko(game.day):
		puhelu = "santtu"
	elif game.rikos_osa("porukka_tuparit").soittaa():
		puhelu = "porukka"
	else:
		puhelu = ""
	return puhelu


## Puhelimeen vastataan (kamppa_interior "puhelin"): avaa puhelun keskusteluna. "" = ei soittoa (main näyttää viestin).
func vastaa() -> String:
	match puhelu:
		"helena":
			return "puhelin_helena"
		"santtu":
			santtu_soitti_vko = _viikko(game.day)
			puhelu = ""
			return "puhelin_santtu"
		"vaimo":
			puhelu = ""  # soitettu vasta vastauksesta (choose kamppa_vaimo): lopetus ennen sitä, niin puhelin soi uudelleen
			return "puhelin_vaimo"
		"porukka":  # Joni ja Esa tuparien jälkeen (rikos/porukka_tuparit.gd)
			puhelu = ""
			game.rikos_osa("porukka_tuparit").vastattu()
			return "puhelin_porukka"
	return ""


## Lauantain saunavuoro Paapelissa (main.gd _sauna_cutscene): luottamus +2 kerran viikossa, kun kämppä on koti.
func lauantaisauna() -> String:
	if not koti() or (game.day - 1) % 7 != 5 or lauantai_vko == _viikko(game.day):
		return ""
	lauantai_vko = _viikko(game.day)
	var d: float = game._luottamus("lauantaisauna")
	return "Lauantain saunavuoro Paapelissa: Santtu ilahtui%s." % (" (luottamus +%d)" % roundi(d) if d > 0.0 else "")


func nojatuoli() -> String:
	if nojatuoli_day == game.day:
		return "Mummon nojatuoli narisee. Hyvä paikka istua."
	nojatuoli_day = game.day
	game.tilat.add("stressi", -0.15)
	return "Istuit mummon nojatuolissa ja katsoit ikkunasta. Oma kämppä. Stressi helpottaa."


func jaakaappi() -> String:
	if jaakaappi_day == game.day:
		return "Jääkaappi hurisee. Tänään on jo syöty."
	jaakaappi_day = game.day
	game.tilat.add("nalka", -0.3)
	return "Teit voileivät jääkaapin tarpeista. Nälkä helpottaa."


func hello(who: String) -> String:
	_pois_kysytty = false
	match who:
		"puhelin_helena":
			return HELENA_SOITTO[0]
		"puhelin_santtu":
			return SANTTU_SOITTO
		"puhelin_vaimo":
			var temput: bool = game.quests.check("firstp:temppu_", game.tilat.firsts, game.quest_flag)
			return VAIMO_HELLO_TEMPUT if temput else VAIMO_HELLO
		"gasthaus":
			if kamppa == "gasthaus":
				return GASTHAUS_HELLO
		"mopopojat":
			if tarjolla() and asema_ehto():
				return MOPOPOJAT_HELLO
	return ""


var _pois_kysytty := false  # "muutan pois" valittu: seuraavaksi vahvistus


## Poismuuton rivi, tai sen vahvistus (peruminen ensin, jotta valmiiksi valittu rivi ei vie kämppää).
func _pois_rivit(o: Array, teksti: String) -> void:
	if _pois_kysytty:
		o.push_front(game._opt("kamppa_pois_varma", "Joo, muutan pois."))
		o.push_front(game._opt("kamppa_jaan", "Eiku mää jään."))
	else:
		o.append(game._opt("kamppa_pois", teksti))


func options(who: String, o: Array) -> void:
	match who:
		"santtu":
			if tarjolla():
				if suositus == "":
					o.append(game._opt("kamppa_kysy", "Mää haluun oman kämpän Vaalasta."))
				else:
					var h: float = float(KAMPAT.kiertotie.takuu) + float(KAMPAT.kiertotie.vuokra)
					o.append(game._opt("kamppa_kiertotie", "Vuokraa Kiertotie 3 (takuu 150 mk + viikko 60 mk)", game.money >= h,
						"%s mk puuttuu" % game._eur(h - game.money)))
			if koti() and not kalusteet.sanky and kamppa != "gasthaus":
				o.append(game._opt("kamppa_sanky", "Onko vintillä ylimääräistä sänkyä?"))
			if kamppa == "kiertotie":
				_pois_rivit(o, "Muutan pois Kiertotieltä.")
		"gasthaus":
			if tarjolla():
				o.append(game._opt("kamppa_gasthaus", "Huone viikoksi (40 mk käteisellä)", game.money >= float(KAMPAT.gasthaus.vuokra),
					"%s mk puuttuu" % game._eur(float(KAMPAT.gasthaus.vuokra) - game.money)))
			if kamppa == "gasthaus":
				o.append(game._opt("kamppa_huone", "Mene huoneeseen"))
				_pois_rivit(o, "Luovutan huoneen.")
		"mopopojat":
			if tarjolla() and asema_ehto():
				o.append(game._opt("kamppa_asema", "Ota aseman yläkerta (ilmainen, laatikot jää)"))
			if kamppa == "asema":
				_pois_rivit(o, "Muutan pois aseman yläkerrasta.")
		"kauppias":
			if koti() and _k_market() and (not kalusteet.jaakaappi or not kalusteet.poyta):
				o.append(game._opt("kamppa_taulu", "Ilmoitustaulun ilmoitukset"))
			if _k_market() and _taulu_auki:
				if not kalusteet.jaakaappi:
					o.append(game._opt("kamppa_jaakaappi", "Osta jääkaappi (%s mk)" % game._eur(JAAKAAPPI_HINTA), game.money >= JAAKAAPPI_HINTA,
						"%s mk puuttuu" % game._eur(JAAKAAPPI_HINTA - game.money)))
				if not kalusteet.poyta and kamppa != "gasthaus":
					o.append(game._opt("kamppa_poyta", "Osta pöytä ja tuolit (%s mk)" % game._eur(POYTA_HINTA), game.money >= POYTA_HINTA,
						"%s mk puuttuu" % game._eur(POYTA_HINTA - game.money)))
		"puhelin_helena":
			o.append(game._opt("kamppa_helena_tuun", "Mää tuun. Junalla."))
		"puhelin_santtu":
			o.append(game._opt("kamppa_santtu_tuun", "Tuun saunaan."))
		"puhelin_vaimo":
			if not _t().lippu("vaimo_normipaiva"):
				o.append(game._opt("kamppa_vaimo", "Ihan normipäivää.", true, "", true))


func choose(id: String) -> bool:
	if id != "kamppa_pois":
		_pois_kysytty = false  # muu valinta peruu vahvistuksen
	match id:
		"kamppa_kysy":
			if float(_t().arvo("luottamus")) >= SUOSITUS_RAJA:
				suositus = "santtu"
				game._talk_box.reply(SANTTU_KYSY_OK, game._talk_options(), "Kiertotie 3: takuu 150 mk, vuokra 60 mk/vko maanantaisin.")
			elif _t().lippu("emanta_totuus"):
				suositus = "emanta"
				game._talk_box.reply(EMANTA_SOITTI, game._talk_options(), "Kaisuan emäntä suositteli. Kiertotie 3: takuu 150 mk, vuokra 60 mk/vko maanantaisin.")
			else:
				game._talk_box.reply(SANTTU_KYSY_EI, game._talk_options(),
					"Santun suositus vaatii luottamusta (%d)%s. Gasthausista saa huoneen ilman suosituksia." % [roundi(SUOSITUS_RAJA),
					", ja Kaisuan emäntä muistaa talkooruoan valheen" if _t().lippu("emanta_valhe") else ""])
			if suositus != "":
				game._save_game()
			return true
		"kamppa_kiertotie":
			var r := vuokraa("kiertotie")
			game._talk_box.reply(SANTTU_AVAIN, game._talk_options(), r)
			return true
		"kamppa_gasthaus":
			var r2 := vuokraa("gasthaus")
			game._talk_box.reply(GASTHAUS_TARJOUS, game._talk_options(), r2)
			return true
		"kamppa_asema":
			var r3 := vuokraa("asema")
			game._talk_box.reply(MOPOPOJAT_OTA, game._talk_options(), r3)
			return true
		"kamppa_huone":
			game._talk_box.close()
			game._kamppa_ovi()
			return true
		"kamppa_pois":  # vahvistus: viikon vuokra menee ja peli tallentuu (V-632)
			_pois_kysytty = true
			game._talk_box.reply("Oikeesti? Viikon vuokra ei tuu takasin.", game._talk_options(), "Muutto pois: vahvista tai peru.")
			return true
		"kamppa_jaan":
			game._talk_box.reply("No niin. Koti on koti.", game._talk_options())
			return true
		"kamppa_pois_varma":
			var r4 := muuta_pois()
			game._talk_box.reply(r4, game._talk_options(), "Koti on taas Santun mökki Paapelissa.")
			return true
		"kamppa_sanky":
			kalusteet.sanky = true
			if _talbot_valmis():
				game._talk_box.reply(SANKY_TALBOT, game._talk_options(), "Sänky kämpässä. Patja jäi varalle.")
			else:
				game._advance_clock(SANKY_KANTO_MIN)
				game._talk_box.reply(SANKY_KANTO, game._talk_options(), "Sänky kämpässä (kello +1,5 h).")
			_kalusteet_valmis()
			game._save_game()
			return true
		"kamppa_taulu":
			_taulu_auki = true
			game._talk_box.reply(ILMOITUSTAULU, game._talk_options(), "Kalusteet tuodaan kämpille samana päivänä.")
			return true
		"kamppa_jaakaappi":
			game.money -= JAAKAAPPI_HINTA
			kalusteet.jaakaappi = true
			Sfx.play("coin", -4.0)
			game._talk_box.reply("Rautaharkko tuo jääkaapin kämpille illalla. \"Hurisee vähän, mutta kylmää se tekee.\"",
				game._talk_options(), "Jääkaappi kämpässä. Rahaa %s mk." % game._eur(game.money))
			_kalusteet_valmis()
			game._save_game()
			return true
		"kamppa_poyta":
			game.money -= POYTA_HINTA
			kalusteet.poyta = true
			Sfx.play("coin", -4.0)
			game._talk_box.reply("Keittiönpöytä ja kaksi tuolia. \"Mummo söi siinä viiskymmentä vuotta.\"",
				game._talk_options(), "Pöytä ja tuolit kämpässä. Rahaa %s mk." % game._eur(game.money))
			_kalusteet_valmis()
			game._save_game()
			return true
		"kamppa_helena_tuun":
			_kajaani_aukeaa()
			game._talk_box.reply(HELENA_SOITTO[1] + " " + HELENA_SOITTO[2], [game._opt("lopeta", "Lopeta puhelu")], KAJAANI_AUKI)
			return true
		"kamppa_vaimo":
			vaimo_soitti = true
			_t().aseta_lippu("vaimo_normipaiva")
			game._save_game()
			game._talk_box.reply(VAIMO_VASTAUS, [game._opt("lopeta", "Lopeta puhelu")], "")
			return true
		"kamppa_santtu_tuun":
			game._talk_box.reply("\"Hyvä. Ota kaljat mukaan.\" Santtu sulkee puhelimen.", [game._opt("lopeta", "Lopeta puhelu")],
				"Lauantaina sauna Paapelissa: luottamus +2.")
			return true
	return false


func _kajaani_aukeaa() -> void:
	puhelu = ""
	kajaani_day = game.day
	_t().aseta_lippu("kajaani_auki")
	game.quests.sync(game.tilat.firsts, game.quest_flag)
	game.tilat.first("kajaani_auki", 0.5)
	game._save_game()


func on_event(ev: String, _data: Dictionary) -> void:
	if ev == "myynti":
		myyty += 1


## Huomisaamuna häätö (main.gd _kamppa_morning herättää silloin suoraan Paapelista): maanantai, vuokra erääntyy, rahat ei
## riitä (_new_day nostaa rahat vain START_MONEY:yn) ja rästejä on jo yksi.
func haato_huomenna() -> bool:
	if kamppa == "" or float(KAMPAT[kamppa].vuokra) <= 0.0:
		return false
	var d: int = game.day + 1
	var v: float = float(KAMPAT[kamppa].vuokra)
	return (d - 1) % 7 == 0 and d >= maksettu_asti and maxf(game.money, game.START_MONEY) < v and rastit + 1 >= RASTIT_HAATO


## Maanantaiaamuna vuokra taskusta. Häätö palauttaa kodin mökille (main.gd _kamppa_morning tarkistaa koti()-ehdon).
func aamu(_at_m: bool) -> String:
	_taulu_auki = false
	if kamppa == "" or float(KAMPAT[kamppa].vuokra) <= 0.0:
		return ""
	if (game.day - 1) % 7 != 0 or game.day < maksettu_asti:
		return ""
	var v: float = float(KAMPAT[kamppa].vuokra)
	maksettu_asti += 7
	if game.money >= v:
		game.money -= v
		rastit = 0
		var ohje := " Asut jo Kajaanissa: kämpän voi luovuttaa siellä, mistä avaimen sait." if game._kajaani_koti() != "" else ""  # N171
		return "Maanantai: vuokra %s mk maksettu (%s). Rahaa jäi %s mk.%s" % [game._eur(v), nimi_kamppa(), game._eur(game.money), ohje]
	rastit += 1
	if rastit >= RASTIT_HAATO:
		kamppa = ""
		muutto = false
		takuu = 0.0
		rastit = 0
		puhelu = ""
		_t().aseta_lippu("kamppa_haato")
		return HAATO
	return "Maanantai: vuokra %s mk jäi maksamatta (%s). Vielä kerran, niin kämppä menee." % [game._eur(v), nimi_kamppa()]


func riskit() -> Dictionary:
	if kamppa == "":
		return {}
	var rivit: Array[String] = ["%s%s" % [nimi_kamppa(), "" if muutto else " (muuttopäivä odottaa: mene ovelle)"]]
	var v: float = float(KAMPAT[kamppa].vuokra)
	if v > 0.0:
		rivit.append("Vuokra %s mk/vko maanantaisin, maksettu päivään %d asti" % [game._eur(v), maksettu_asti])
		if rastit > 0:
			rivit.append("Rästit %d / %d: seuraava maksamaton vie kämpän" % [rastit, RASTIT_HAATO])
	else:
		rivit.append("Ilmainen, mutta laatikot ovat mopopoikien. Kuumuus yli %d: ratsia" % roundi(RATSIA_RAJA))
	var puuttuu: Array = []
	for k in KALUSTEET:
		if not kalusteet[k] and not (kamppa == "gasthaus" and k in ["sanky", "poyta"]):
			puuttuu.append({"sanky": "sänky (Santun vintti)", "poyta": "pöytä (K-Marketin ilmoitustaulu)",
				"jaakaappi": "jääkaappi (K-Marketin ilmoitustaulu)", "nojatuoli": "nojatuoli"}[k])
	if not puuttuu.is_empty():
		rivit.append("Puuttuu: " + ", ".join(puuttuu))
	return {"otsikko": "Oma kämppä", "rivit": rivit}


func save_to(cfg: ConfigFile) -> void:
	var s := "rikos_kamppa"
	cfg.set_value(s, "kamppa", kamppa)
	cfg.set_value(s, "muutto", muutto)
	cfg.set_value(s, "avain_day", avain_day)
	cfg.set_value(s, "maksettu_asti", maksettu_asti)
	cfg.set_value(s, "rastit", rastit)
	cfg.set_value(s, "takuu", takuu)
	cfg.set_value(s, "kalusteet", kalusteet.duplicate())
	cfg.set_value(s, "suositus", suositus)
	cfg.set_value(s, "myyty", myyty)
	cfg.set_value(s, "santtu_soitti_vko", santtu_soitti_vko)
	cfg.set_value(s, "lauantai_vko", lauantai_vko)
	cfg.set_value(s, "ratsattu", ratsattu)
	cfg.set_value(s, "kajaani_day", kajaani_day)
	cfg.set_value(s, "vaimo_soitti", vaimo_soitti)
	cfg.set_value(s, "nojatuoli_day", nojatuoli_day)
	cfg.set_value(s, "jaakaappi_day", jaakaappi_day)


func load_from(cfg: ConfigFile) -> void:
	var s := "rikos_kamppa"
	kamppa = str(cfg.get_value(s, "kamppa", ""))
	if not KAMPAT.has(kamppa):
		kamppa = ""
	muutto = bool(cfg.get_value(s, "muutto", false)) and kamppa != ""
	avain_day = int(cfg.get_value(s, "avain_day", -1))
	maksettu_asti = int(cfg.get_value(s, "maksettu_asti", -1))
	rastit = int(cfg.get_value(s, "rastit", 0))
	takuu = float(cfg.get_value(s, "takuu", 0.0))
	var k = cfg.get_value(s, "kalusteet", {})
	for n in KALUSTEET:
		kalusteet[n] = bool(k.get(n, false)) if k is Dictionary else false
	suositus = str(cfg.get_value(s, "suositus", ""))
	myyty = int(cfg.get_value(s, "myyty", 0))
	santtu_soitti_vko = int(cfg.get_value(s, "santtu_soitti_vko", -1))
	lauantai_vko = int(cfg.get_value(s, "lauantai_vko", -1))
	ratsattu = bool(cfg.get_value(s, "ratsattu", false))
	kajaani_day = int(cfg.get_value(s, "kajaani_day", -1))
	vaimo_soitti = bool(cfg.get_value(s, "vaimo_soitti", false))
	nojatuoli_day = int(cfg.get_value(s, "nojatuoli_day", -1))
	jaakaappi_day = int(cfg.get_value(s, "jaakaappi_day", -1))
	puhelu = ""
	_taulu_auki = false
