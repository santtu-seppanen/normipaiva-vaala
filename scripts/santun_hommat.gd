extends RefCounted
## Santun hommat: kun mökillä on oltu yksi yö, isäntä Santtu alkaa antaa päivän hommia (mökin aamulappu).
## Joka aamu arvotaan HOMMIA_N hommaa ja Santun hermot (0–100) alkavat kiristyä sitä nopeammin, mitä enemmän
## hommia on tekemättä. Tehty homma rauhoittaa. Täysillä hermoilla tulee lähtö: Pekan kyydillä Gasthausiin (näytöksessä 1 latoon) ja yhden
## tähden arvostelu. Kaikki tehty: palkinto ja viiden tähden arvostelu. Pelilogiikka main.gd:ssä (_hommat_*).
## Santtu tulee paikalle kommentoimaan jokaista hommaa (mokki.gd santtu_visit, minipeleissä katsojana).
## Vapaat pihahommat (docs/pelin-sisalto.md, Santun hommat): aamulista tarkoittaa "vähintään nämä". Muut pihahommat
## (lisähommat, lisat) saa tehdä hommapäivänä milloin vain: Santtu maksaa niistä erikseen (LISA_PALKKA) ja luottaa
## enemmän (luottamus.gd lisahomma), mutta tähdet, hermojen nousu ja HUD:n "n / m" tulevat yhä vain listasta.
## Tehty homma (listalta tai lisänä) pysyy tehtynä LEPO-päivät (kunnossa), joten piha ei likaannu heti yön yli.

const Mokki := preload("res://scripts/mokki.gd")

## Arvostelun tähdet hommien mukaan: kaikki tehty 5, vähintään puolet 3, muuten 1.
## Päivän tähdet tehtyjen hommien osuudesta (luottamus.gd tahti_1..tahti_5): kaikki 5, vähintään kolme neljäsosaa 4,
## puolet 3, jotain 2, ei mitään 1. Häätö antaa aina yhden (_hommat_evict).
func stars_now() -> int:
	if all_done():
		return 5
	if tasks.is_empty() or done.is_empty():
		return 1
	var f := float(done.size()) / float(tasks.size())
	if f >= 0.75:
		return 4
	return 3 if f >= 0.5 else 2


## Hommat: lappu = rivi Santun aamulapussa, spot = missä homma tehdään (Santtu tulee sinne katsomaan).
const TASKS := {
	"puut": {"lappu": "Saunapuut: sahaa ja halko 8 halkoa (puupaikka kesäkeittiön takana)", "nimi": "Saunapuut",
		"spot": Mokki.PUU_CHOP_LOCAL},
	"nurmi": {"lappu": "Leikkaa päädyn nurmikko (leikkuri mökin päädyssä)", "nimi": "Nurmikko",
		"spot": Mokki.LAWN_MOWER_LOCAL},
	"savusauna": {"lappu": "Lämmitä savusauna: sylit halkopinosta, ja savut pihalle ennen löylyä", "nimi": "Savusauna",
		"spot": Mokki.SAUNA_LOCAL},
	"huussi": {"lappu": "Tyhjennä huussi kompostiin ja käännä komposti", "nimi": "Huussi",
		"spot": Mokki.HUUSSI_LOCAL},
	"laituri": {"lappu": "Vaihda laiturin lahot laudat ja naulaa uudet", "nimi": "Laituri",
		"spot": Mokki.DOCK_FIX_LOCAL},
	"ranni": {"lappu": "Putsaa rännit ja sammaleet katolta (tikkaat takaseinällä)", "nimi": "Rännit",
		"spot": Mokki.LADDER_LOCAL},
	"ampiaiset": {"lappu": "Hävitä ampiaispesä saunan terassin räystäästä", "nimi": "Ampiaispesä",
		"spot": Mokki.WASP_STAND_LOCAL},
	"kahvi": {"lappu": "Keitä mulle kahvit, tuo kuppi pihalle ja tiskaa astiat", "nimi": "Kahvit ja tiskit",
		"spot": Mokki.SANTTU_LOCAL},
	"palju": {"lappu": "Tyhjennä ja pese palju, täytä pumpulla järvestä", "nimi": "Palju",
		"spot": Mokki.TUB_LOCAL},
	"savustus": {"lappu": "Savusta jotain hyvää kesäkeittiön savustimessa", "nimi": "Savustus",
		"spot": Mokki.KITCHEN_LOCAL},
	"metsastys": {"lappu": "Hae riistaa metsästyslavalta (ei hirveä!)", "nimi": "Metsästys",
		"spot": Mokki.HUNT_LOCAL},
	"pa": {"lappu": "PA:n kytkennät on sekaisin, korjaa ne tuvassa", "nimi": "PA-laitteet",
		"spot": Mokki.COTTAGE_DOOR_SPOT},
	"saunakorjaus": {"lappu": "Korjaa savusauna: uudet kiuaskivet rannalta, lauteiden lankut, seinät tervaan, räppänä ja ovi",
		"nimi": "Savusaunan korjaus", "spot": Mokki.KORJAUS_IN_LOCAL},
}
## Korjattu savusauna ei enää tarvitse korjausta (main.gd asettaa).
var sauna_fixed := false
## Hommia päivässä: ensimmäisenä hommapäivänä (heippalappu) 2, toisena 3, siitä eteenpäin 4.
const HOMMIA_N := [2, 3, 4]
## Ensimmäisen hommapäivän toinen homma (saunakorjauksen rinnalla) näistä helpoista.
const HELPOT := ["puut", "nurmi", "kahvi", "palju"]
## Lisähomman palkka (mk): Santtu maksaa heti, Vaalassa ollessaan palatessa (main.gd _paluu_maksut).
const LISA_PALKKA := 3.0
## Vapaat hommat (vapaa): kun luku 1 Arki on tehty ja Kaisua aukeaa (tai Vaalassa on käyty), pihahommat eivät ole enää
## tarinaa. Ei listaa, hermoja, häätöä, tähtiä eikä luottamusta: jokaisesta hommasta rahaa ja mainetta (main.gd
## _hommat_vapaus, _hommat_lisa_tehty).
const VAPAA_PALKKA := 5.0
const VAPAA_MAINE := 1.0
var vapaa := false
## Lisähommista lasketaan luottamukseen (luottamus.gd lisahomma, illan arviossa vähintään 3 tähdellä) enintään näin
## monta päivässä.
const LISA_LUOTTAMUS_MAX := 3
## Lepo päivinä: päivänä d tehty homma (listalta tai lisänä) pysyy tehtynä päivät d+1 … d+LEPO (kahvi 0 = taas
## huomenna). Levossa oleva homma ei ole lisähommana auki, eikä sitä arvota listalle, jos levossa olemattomia riittää.
## Saunakorjausta ei ole tässä: korjattu sauna pysyy korjattuna (sauna_fixed).
const LEPO := {"kahvi": 0, "puut": 1, "savustus": 1, "metsastys": 1, "savusauna": 1, "nurmi": 2, "huussi": 2,
	"palju": 2, "pa": 2, "ranni": 3, "ampiaiset": 4, "laituri": 4}
## Santun ehdotus, kun lista on tehty ja lisähommia on auki (ehdotus): "Lista on tehty. Jos vielä jaksat, <tämä> – maksan
## erikseen."
const LISA_EHDOTUS := {
	"puut": "halkopino kaipais lisää saunapuita",
	"nurmi": "päädyn nurmikko kaipais leikkuuta",
	"savusauna": "savusaunan vois lämmittää illaksi",
	"huussi": "huussi kaipais tyhjennystä",
	"laituri": "laiturin lahot laudat kaipais vaihtoa",
	"ranni": "rännit kaipais putsausta",
	"ampiaiset": "saunan räystään ampiaispesän vois hävittää",
	"kahvi": "mulle maistuis kahvit, ja tiskit odottaa",
	"palju": "palju kaipais pesua",
	"savustus": "savustimeen vois laittaa jotain hyvää",
	"metsastys": "metsästyslavalta vois hakea riistaa",
	"pa": "PA:n johdot vois kytkeä uusiks tuvassa",
}
const LISA_VALMIS := "Piha on kunnossa. Ota rennosti."
## Aamulapun ja heippalapun rivi listan jälkeen (main.gd _hommat_morning, arki.gd heippa_rivit).
const LAPPU_LISAT := "Muutki pihahommat käy, niistä maksan erikseen."
## Arvostelun perään lisähommista (add_review): luku kirjoitettuna kymmeneen asti.
const LUVUT := ["", "yhden", "kaksi", "kolme", "neljä", "viisi", "kuusi", "seitsemän", "kahdeksan", "yhdeksän", "kymmenen"]
## Savusaunan korjauksen edistys (progress "korjaus" ja "kivet") säilyy yön yli, kunnes sauna on kunnossa (V-325).
## Tallennetaan omalla avaimella (main.gd [mokki] sauna_edistys); start_day ja stop eivät hukkaa sitä.
## "kivisanko" = kesken jääneen keruun sanko rannalla [isot, pienet]; "kiuas_tila" = kesken jäänyt kivien vaihto (kiuas.gd),
## "terva_kartta" = kesken jääneen seinän tervakalvo (tervakalvo.gd tallenne).
const SAUNA_AVAIMET := ["korjaus", "kivet", "kivisanko", "kiuas_tila", "terva_kartta"]
var sauna_edistys := {}
## Hermot nousevat sekunnissa tekemätöntä hommaa kohden (4 hommaa = noin 12 min pelivaraa).
const HERMO_RATE := 0.035
const HERMO_DONE := 18.0  # tehty homma rauhoittaa
const HERMO_SLEEP := 45.0  # nukkumaan hommat kesken
const HERMO_LEAVE := 20.0  # mopolla Siitariin hommat kesken
const HERMO_BEER := 20.0  # kalja Santulle
const HERMO_MAX := 100.0
## Hermojen rajat (huomautus, kireä, viimeinen varoitus).
const LEVELS := [35.0, 60.0, 85.0]

## Repliikit hommittain: anna (aamulla tai kysyttäessä), tulee (Santtu tulee katsomaan), kesken (kommentit
## homman aikana), valmis (homma tehty), huuto (muistutus kaukaa, kun homma odottaa).
const LINES := {
	"saunakorjaus": {
		"anna": "Savusauna on retuperällä: kiuaskivet rapautunu, lauteet laholla, seinät kaipaa tervaa ja räppänä on jumissa. Kivikasa on rannassa.",
		"tulee": ["Mää tuun kattomaan. Tuo sauna on mun vaarin tekemä.", "Varovasti, se on vanha sauna."],
		"kesken": ["Kiuas ensin, ilman sitä ei oo saunaa.", "Terva tuoksuu! Niin pitääkin.", "Räppänä pitää saada auki, muuten savu jää sisään.",
			"Hyvä, hyvä. Vaari ois ylpeä."],
		"valmis": "Savusauna on ku uus! Lämpiää ja tuulettuu niinku pitää.",
		"huuto": ["Se savusauna ei korjaannu itestään!", "Kiuaskivet on rannan kivikasassa!"],
	},
	"puut": {
		"anna": "Halkopino hupenee. Sahaa ja halko, niin saunassa riittää lämpöä.",
		"tulee": ["No niin, katotaan miten kaupunkilainen sahaa.", "Mää tuun kattomaan, ettei mee varpaat."],
		"kesken": ["Ei sitä noin hakata!", "Reilu kolmekymmentä senttiä on hyvä pölkky.", "Kirves on terävä. Viime kesänä teroitettu.",
			"Kuivaa koivua. Halkeaa ku ajatus."],
		"valmis": "Nyt on saunapuita. Ei tarvi talvella palella.",
		"huuto": ["Se halkopino ei kasva katsomalla!", "Puupaikalla on saha ja kirves valmiina."],
	},
	"nurmi": {
		"anna": "Päädyn nurmikko on ku heinäpelto. Leikkuri on päädyssä, vanha mutta käy.",
		"tulee": ["Vedä naru kunnolla, se on vanha kone.", "Mää kattelen tästä vierestä."],
		"kesken": ["Suoria rivejä! Ei mitään kiemuroita.", "Kivistä varo, terä on ainut.", "Jätit raidan väliin. Tuolta!",
			"Ei se nopeammin leikkaa, vaikka juokset."],
		"valmis": "Nyt näyttää pihalta. Kelpaa vuokralaisille näyttää.",
		"huuto": ["Nurmikko ei leikkaa itseään!", "Leikkuri odottaa päädyssä!"],
	},
	"savusauna": {
		"anna": "Savusauna pitää lämmittää kunnolla. Pesä täyteen, ja savut pihalle ennen ku mennään.",
		"tulee": ["Lämmität savusaunaa? Mää katon vierestä, ettei pala koko sauna.", "Savusaunassa on tarkkuutta."],
		"kesken": ["Lisää puuta, ettei tuli sammu!", "Ei liikaa kerralla, kiuas halkeaa.", "Savu kertoo, miten lämpiää.",
			"Älä mene sinne vielä, siellä on häkää!"],
		"valmis": "Savut ulkona ja kiuas kuuma. Tuosta tulee hyvät löylyt.",
		"huuto": ["Savusauna ei lämpiä itestään!", "Sylit on halkopinossa kesäkeittiön vieressä."],
	},
	"huussi": {
		"anna": "Huussi on täynnä. Sanko takaluukusta kompostiin, ja komposti talikolla ympäri.",
		"tulee": ["Pidä sanko suorassa, ettei tule kengille.", "Mää pysyn tässä tuulen puolella."],
		"kesken": ["Ei juosta sangon kanssa!", "Kävele rauhassa, ei tää oo kilpailu.", "Komposti kiittää.",
			"Tää on sitä oikeeta mökkielämää."],
		"valmis": "Huussi tyhjä ja komposti käännetty. Mies tekee mitä mies tekee.",
		"huuto": ["Se huussi ei tyhjene katsomalla!", "Sanko on huussin takaluukussa!"],
	},
	"laituri": {
		"anna": "Laiturissa on lahoja lautoja. Uudet laudat ja naulat on laiturilla valmiina.",
		"tulee": ["Naula päähän, ei peukaloon.", "Mää tuun kattomaan. Tuo laituri on mun ylpeys."],
		"kesken": ["Ei sitä noin hakata!", "Pitkät vedot vasaralla, ranne rennoksi.", "Naula meni vinoon. Pois ja uus!",
			"Peukalo ei oo naula."],
		"valmis": "Laituri kantaa taas. Nyt voi vieraat kävellä huoletta.",
		"huuto": ["Laiturissa on vielä lahot laudat!", "Vasara on laiturilla!"],
	},
	"ranni": {
		"anna": "Rännit on täynnä lehtiä ja katolla sammalta. Tikkaat on takaseinällä.",
		"tulee": ["Mää pidän tikkaista kiinni. Tai en pidä, mutta katon.", "Älä kurottele liikaa!"],
		"kesken": ["Varovasti siellä!", "Tikkaat heiluu! Pidä tasapaino!", "Lehdet maahan, ei mun päähän.",
			"Sammal irti harjalla, ei sormilla."],
		"valmis": "Rännit vetää taas. Hyvä ettet tippunu.",
		"huuto": ["Rännit on vielä tukossa!", "Tikkaat odottaa takaseinällä!"],
	},
	"ampiaiset": {
		"anna": "Saunan terassin räystäässä on ampiaispesä. Myrkky on saunan penkillä.",
		"tulee": ["Mää kattelen tästä vähän kauempaa.", "Rauhallisesti. Ne haistaa pelon."],
		"kesken": ["Suihkuta suoraan pesän suuaukkoon!", "Älä huido, ne suuttuu!", "Mää en tuu yhtään lähemmäs.",
			"Ne on vihasia, kato taaksesi!"],
		"valmis": "Pesä alas! Nyt voi saunoa ilman pistoja.",
		"huuto": ["Se ampiaispesä on vieläkin siellä!", "Myrkky on saunan penkillä!"],
	},
	"kahvi": {
		"anna": "Keitä mulle kahvit, musta ei sokeria. Tuo kuppi pihalle. Ja tiskit odottaa tiskipöydällä.",
		"tulee": ["Kahvia! Kävele, älä juokse.", "Kuppi suorassa!"],
		"kesken": ["Tiskit pitää tiskata, ei piilottaa kaappiin.", "Varo mummon astiastoa!", "Kahvit ensin, sitten tiskit."],
		"valmis": "Kahvit juotu ja astiat puhtaana. Tää on hyvä vieras.",
		"huuto": ["Kahvit on vielä keittämättä!", "Tiskit odottaa!"],
	},
	"palju": {
		"anna": "Palju pitää tyhjentää ja pestä, ja täyttää pumpulla järvestä. Pumppu on rannassa laiturin vieressä.",
		"tulee": ["Mää tuun kattomaan, että pestään kunnolla.", "Levät pois reunoilta!"],
		"kesken": ["Harjaa reunat kunnolla!", "Muista sammuttaa pumppu ajoissa!", "Venttiili on kyljessä.",
			"Ei sitä järveä tarvi kokonaan siirtää."],
		"valmis": "Palju puhdas ja täynnä. Kamiina vaan päälle illalla.",
		"huuto": ["Palju on vielä likainen!", "Pumppu on laiturin vieressä rannassa!"],
	},
	"savustus": {
		"anna": "Savusta jotain hyvää. Kalaa laiturilta tai riistaa metsästä, ja savustin kuumaksi.",
		"tulee": ["Mää tuun haistelemaan.", "Lämpö kohdalleen, ei karrelle!"],
		"kesken": ["Kahdeksankymmentä–sataankakskymmentä astetta, muista.", "Ei liikaa halkoja, se käristyy!",
			"Savustin on mun lempilapsi."],
		"valmis": "Kullankeltaista! Tästä riittää iltaan.",
		"huuto": ["Savustin on kylmä!", "Kalaa ja riistaa savustimeen!"],
	},
	"metsastys": {
		"anna": "Metsästyslavalta riistaa, jänis tai metso. Hirveen ei oo lupaa!",
		"tulee": ["Mää tuun mukaan. Hiljaa ollaan.", "Patruunoita on kahdeksan, ei tuhlata."],
		"kesken": ["Rauhassa tähtää.", "Hirveen ei sitte ammuta!"],
		"valmis": "Saalista! Savustimeen vaan.",
		"huuto": ["Metsästyslava odottaa riistapolulla!", "Saalista ei oo vielä tullu!"],
	},
	"pa": {
		"anna": "Joku sotki PA:n johdot. Kytke ne uusiks tuvassa, mikseri ensin ja pääte viimeisenä.",
		"tulee": ["Mää tuun kattomaan, ettei kaiuttimet paukahda.", "Pääte päälle viimeisenä!"],
		"kesken": ["Mikin kanava kiinni, muuten kiljuu!", "Speakonit kaiuttimiin!"],
		"valmis": "Nyt soi! Vanhat keikkakamat toimii vieläkin.",
		"huuto": ["PA on vieläkin sekaisin!", "PA-kamat odottaa tuvassa!"],
	},
}
## Santun hermojen mukaiset huudot kuistilta (hommia tekemättä).
const HERMO_LINES := [
	["Joko ne hommat alkaa? Mää kattelen täältä.", "Vuokraisäntä en oo ilmaseks.", "Hommat ei tee itteään."],
	["Kahvikin loppu, ku joku vaan makoilee.", "Tää ei oo mikään hotelli. Hommiin!", "Mää alan kohta hermostua."],
	["Viimenen varotus: hommat tehdään tai lähetään!", "Pekka on yhen puhelun päässä!", "Mää soitan kohta Pekalle."],
]
## Santun arvostelut (tähdet -> teksti). Tekstit eivät kerro häädöstä: se tulee perään (HAATO), vain kun häädettiin (V-343).
const REVIEWS := {
	1: ["Vieras ei tehnyt mitään. Makoili ja söi jääkaapin tyhjäksi. Ei suositella.",
		"Laiskin vieras viiteen vuoteen.", "Hommat jäi tekemättä. Vuokraisäntä suosittelee kotiin jäämistä."],
	# Yksi tähti, vaikka jotain tehtiin: ei "ei tehnyt mitään".
	-1: ["Teki pari hommaa ja jätti loput. Ei suositella.",
		"Aloitti hyvin, mutta loppu jäi kesken.", "Vähän tehtiin, paljon makoiltiin. Vuokraisäntä on pettynyt."],
	# Yksi tähti, kun tehtiin vain lisähommia (lista koskematta): %s = lisa_maara ("kaksi lisähommaa").
	-2: ["Teki %s, mutta lapun hommat jäi. Lappu ensin, sitten muut.",
		"Ahkera vieras, mutta ei tehnyt sitä mitä pyydettiin (%s). Lue lappu."],
	2: ["Teki jotain, mutta enimmät jäi. Kahvia sentään keitettiin.", "Pari hommaa tehty, loput odottaa. Kaksi tähteä."],
	3: ["Teki osan hommista, loput jäi. Ihan kelpo vieras.", "Hommat puolittain tehty. Kahvit juotiin."],
	4: ["Melkein kaikki tehty! Yks jäi, mutta kelpo vieras.", "Neljä tähteä. Ahkera ku muurahainen, yks homma unohtu."],
	5: ["Paras vieras ikinä! Teki kaikki hommat ja vielä pyytämättä kehui savustinta.",
		"Viisi tähteä! Huussi tyhjä, palju puhdas ja laituri kantaa.", "Tervetuloa uudestaan! Mökki on paremmassa kunnossa ku ennen."],
}
## Häädön lause arvostelun perään (add_review haato): Pekka hakee Vaalaan tai näytöksessä 1 yö Kaisuan ladossa.
const HAATO := {
	"pekka": ["Hermot meni. Pekka tuli hakemaan.", "Pekka haki pois kesken päivän."],
	"lato": ["Hermot meni. Yö meni naapurin ladossa.", "Loppuyö Kaisuan ladon heinillä."],
}
## Kalja Santulle: Santtu tekee yhden homman (huonosti) ja leppyy.
const BEER_LINES := [
	"No anna tänne. Mää hoidan tän. Mutta älä kerro kellekään.",
	"Kalja ja homma vaihtaa omistajaa. Tämä jää meidän välille.",
	"No olkoon. Teen ite, ku kerran kaljan toit. Puolittain.",
]
## Mopolla Siitariin hommat kesken: Santtu huutaa perään.
const LEAVE_LINES := ["Mihinkäs sitä? Hommat kesken!", "Siitariin, ja hommat tekemättä! Mää en tykkää tästä!",
	"Ai Vaalaan? No kyllä sää vielä tänne palaat."]
var tasks: Array = []  # päivän hommat (id:t)
var done: Array = []  # tehdyt listahommat (vain listalta: HUD, tähdet ja hermot)
var lisat: Array = []  # tänään tehdyt lisähommat (id:t), tyhjenee päivän alussa
## Homma pysyy tehtynä: id -> viimeinen päivä, jonka se on levossa (LEPO). Säilyy yön ja stop():n yli, vanhenee päivien mukaan.
var kunnossa := {}
## Santun ollessa Vaalassa tehdyt lisähommat odottavat maksua (main.gd _paluu_maksut): {"mk": float, "paiva": int}.
## Tyhjä = ei odottavaa. Tallentuu.
var lisa_kertyma := {}
var hermo := 0.0
var active := false
## Mökillä vietetyt yöt putkeen (kotiinlähtö nollaa). Hommat alkavat ensimmäisen yön jälkeen.
var nights := 0
var beer_used := false
var snitched := false  # Santtu soitti jo tänään Santulle
## Hommien välivaiheet: id -> arvo (esim. "huussi_sangot", "kahvi_vietu").
var progress := {}
## Santun arvostelut: [{day, stars, text}]. Tallentuu.
var reviews: Array = []
## Häädetty mökiltä tänä päivänä (Pekka ei vie takaisin ennen huomista).
var banned_day := -1
## Eilisistä keskeneräisistä hommista jäi kaunaa: osa hermoista siirtyy seuraavaan päivään.
var carry := 0.0
var _hermo_level := -1


## Saunakorjauksen edistys talteen päivän välivaiheista (ennen tyhjennystä ja tallennusta).
func sauna_talteen() -> void:
	if sauna_fixed:
		sauna_edistys.clear()
		return
	for k in SAUNA_AVAIMET:
		if progress.has(k):
			var v = progress[k]
			sauna_edistys[k] = v.duplicate() if v is Dictionary or v is Array else v


## Talteen otettu saunakorjauksen edistys takaisin päivän välivaiheisiin.
func _sauna_palauta() -> void:
	if sauna_fixed:
		return
	for k in sauna_edistys:
		var v = sauna_edistys[k]
		progress[k] = v.duplicate() if v is Dictionary or v is Array else v


## Uusi päivä mökillä: hommat arvotaan, jos on oltu jo yö. paiva = main.day (lepo); < 0 = lepoa ei katsota.
func start_day(paiva := -1) -> void:
	sauna_talteen()
	tasks.clear()
	done.clear()
	lisat.clear()
	progress.clear()
	_sauna_palauta()
	hermo = carry
	carry = 0.0
	beer_used = false
	snitched = false
	_hermo_level = -1
	active = nights >= 1 or vapaa
	if not active:
		return
	if vapaa:
		hermo = 0.0
		if not sauna_fixed:
			tasks = ["saunakorjaus"]  # ohitettu luku 1: saunan voi yhä korjata
		for k in kunnossa.keys():
			if paiva >= 0 and int(kunnossa[k]) < paiva:
				kunnossa.erase(k)
		return
	var ids: Array = TASKS.keys()
	ids.erase("saunakorjaus")
	ids.shuffle()
	if nights == 1:  # ensimmäinen hommapäivä: helppo homma saunakorjauksen rinnalle
		ids = ids.filter(func(t): return t in HELPOT) + ids.filter(func(t): return not t in HELPOT)
	# Levossa olevat (äskettäin tehdyt) jonon perälle: lista arvotaan ensisijaisesti levossa olemattomista. Korjaamattoman
	# saunan lämmitys ei voi levätä (ei lisähommana auki, lisa_auki), joten se pidetään arvotussa paikassaan lepojärjestyksen
	# ulkopuolella: muuten se nousisi listalle lähes joka aamu, kun muut on tehty lisähommina (vapaat_hommat V4).
	var ss_i: int = -1 if sauna_fixed else ids.find("savusauna")
	if ss_i >= 0:
		ids.remove_at(ss_i)
	ids = ids.filter(func(t): return not levossa(t, paiva)) + ids.filter(func(t): return levossa(t, paiva))
	if ss_i >= 0:
		ids.insert(ss_i, "savusauna")
	if not sauna_fixed:
		ids.push_front("saunakorjaus")  # tarinan luku 2: korjaus on päivän hommissa joka päivä, kunnes sauna on kunnossa
	tasks = ids.slice(0, HOMMIA_N[mini(nights - 1, HOMMIA_N.size() - 1)])
	for t in tasks:
		kunnossa.erase(t)  # levossa ollut homma täydentää listaa, jos muita ei riittänyt: se on taas tekemättä
	for k in kunnossa.keys():
		if paiva >= 0 and int(kunnossa[k]) < paiva:
			kunnossa.erase(k)  # lepo ohi


## Hommat vapautuvat kesken päivän: tekemätön lista ja hermot pois, tehdyt jäävät tehdyiksi.
func vapauta() -> void:
	vapaa = true
	tasks = done.duplicate()
	if active and not sauna_fixed and not "saunakorjaus" in tasks:
		tasks.append("saunakorjaus")
	hermo = 0.0
	carry = 0.0
	_hermo_level = -1


## Hommat pois (lähtö, aamu muualla). kunnossa ja lisa_kertyma säilyvät: piha pysyy tehtynä ja Santtu maksaa.
func stop() -> void:
	sauna_talteen()
	carry = 0.0
	active = false
	tasks.clear()
	done.clear()
	lisat.clear()
	progress.clear()
	_sauna_palauta()
	hermo = 0.0


## Onko homma tänään tehtävänä ja vielä tekemättä.
func pending(id: String) -> bool:
	return active and id in tasks and not id in done


func undone() -> Array:
	return tasks.filter(func(t): return not t in done)


func all_done() -> bool:
	return active and undone().is_empty()


## Onko homma levossa päivänä paiva (tehty äskettäin, LEPO). paiva < 0: ei lepoa.
func levossa(id: String, paiva: int) -> bool:
	return paiva >= 0 and kunnossa.has(id) and paiva <= int(kunnossa[id])


## Onko homma tänään tehtävissä lisähommana: hommapäivä, ei listalla, ei jo tehty eikä levossa. Saunakorjaus ei koskaan
## (vain listalta), savusaunan lämmitys vasta korjatussa saunassa. Ampiaispesä ei lisähommana, kun saunakorjaus on
## listalla: pesä on korjattavan oven vieressä (main.gd "Hävitä ampiaispesä ensin"), eikä listan tarinahomma saa riippua
## vapaaehtoisesta. Ehto pysyy samana koko päivän (tasks), joten aamulla piilotettu pesä ei ilmesty kesken päivän.
func lisa_auki(id: String, paiva: int) -> bool:
	if not active or not TASKS.has(id) or id == "saunakorjaus" or id in tasks or id in lisat or levossa(id, paiva):
		return false
	if id == "ampiaiset" and "saunakorjaus" in tasks:
		return false
	return id != "savusauna" or sauna_fixed


## Onko homma tänään tehtävissä (listalta tai lisähommana): pihan tila ja vuorovaikutus (main.gd _hommat_prepare,
## vihjeet, minipelien tulokset). Lista itse (HUD, tähdet, hermot, huudot, tutka) kysyy pending()/undone().
func avoin(id: String, paiva: int) -> bool:
	return pending(id) or lisa_auki(id, paiva)


## Tänään auki olevat lisähommat (TASKS-järjestyksessä).
func lisa_avoimet(paiva: int) -> Array:
	return TASKS.keys().filter(func(t: String) -> bool: return lisa_auki(t, paiva))


## Homma tehty: "lista" (listahomma), "lisa" (lisähomma) tai "" (ei ollut auki). Kumpikin jää levolle (kunnossa).
func complete(id: String, paiva := -1) -> String:
	if pending(id):
		done.append(id)
		hermo = maxf(0.0, hermo - HERMO_DONE)
		_lepaa(id, paiva)
		return "lista"
	if lisa_auki(id, paiva):
		lisat.append(id)
		hermo = maxf(0.0, hermo - HERMO_DONE / 2.0)
		_lepaa(id, paiva)
		return "lisa"
	return ""


func _lepaa(id: String, paiva: int) -> void:
	if paiva >= 0 and LEPO.has(id):
		kunnossa[id] = paiva + int(LEPO[id])


## Santun ehdotus "Mitä hommia vielä on?" / "Mitäs nyt tehtäis?" -kysymykseen, kun lista on tehty: yksi auki oleva
## lisähomma tai "piha on kunnossa". "" = lista kesken tai ei hommapäivä (kysyjä vastaa kuten ennen).
func ehdotus(paiva: int) -> String:
	if not all_done():
		return ""
	var auki := lisa_avoimet(paiva)
	if auki.is_empty():
		return LISA_VALMIS
	if vapaa:
		return "Jos huvittaa, %s. Maksan viis markkaa, ja kylillä puhutaan hyvää." % LISA_EHDOTUS[auki[0]]
	return "Lista on tehty. Jos vielä jaksat, %s – maksan erikseen." % LISA_EHDOTUS[auki[0]]


## Repun lapun lisähommarivi: auki olevat (paitsi ohita) ja tänään tehdyt (✔) nimet pilkuin, "" = ei mitään.
func lisa_rivi(paiva: int, ohita: Array = []) -> String:
	var auki: Array = lisa_avoimet(paiva).filter(func(t: String) -> bool: return not t in ohita)
	var nimet: Array = auki.map(func(t: String) -> String: return TASKS[t].nimi)
	nimet.append_array(lisat.map(func(t: String) -> String: return TASKS[t].nimi + " ✔"))
	return ", ".join(nimet)


## Santun poissaolo (main.gd arki.santtu_poissa): asioilla ollessa hermot eivät nouse mistään (tulva, tiskit, läikkyminen).
var poissa_fn := Callable()


func add_hermo(v: float) -> void:
	if vapaa:
		return
	if v > 0.0 and poissa_fn.is_valid() and poissa_fn.call():
		return
	hermo = clampf(hermo + v, 0.0, HERMO_MAX)


## Hermot kiristyvät tekemättömien hommien mukaan. Palauttaa uuden hermotason, jos raja ylittyi (muuten -1).
func tick(delta: float) -> int:
	if not active or vapaa:
		return -1
	hermo = minf(HERMO_MAX, hermo + HERMO_RATE * undone().size() * delta)
	var lv := level()
	if lv > _hermo_level:
		_hermo_level = lv
		return lv
	_hermo_level = mini(_hermo_level, lv)
	return -1


## Hermotaso: -1 = rauhallinen, 0 = huomauttelee, 1 = kireä, 2 = viimeinen varoitus.
func level() -> int:
	var lv := -1
	for i in LEVELS.size():
		if hermo >= LEVELS[i]:
			lv = i
	return lv


func furious() -> bool:
	return active and hermo >= HERMO_MAX


func mood() -> String:
	return ["rauhallinen", "huomauttelee", "kireä", "räjähtämäisillään"][level() + 1]


## Hermot HUD:iin prosentteina.
func bar() -> String:
	return "%d %%" % roundi(hermo)


## Hommat, jotka Santtu tekee kaljasta: kaikki tekemättömät paitsi savusaunan korjaus (tarinan luku 2 tehdään itse).
func beer_tasks() -> Array:
	return undone().filter(func(t: String) -> bool: return t != "saunakorjaus")


## Kalja Santulle: Santtu tekee satunnaisen tekemättömän listahomman (ei saunakorjausta, ei lisähommia). Palauttaa
## homman id:n tai "". Sekin jää levolle (kunnossa).
func beer_help(paiva := -1) -> String:
	if beer_used or not active:
		return ""
	var left := beer_tasks()
	if left.is_empty():
		return ""
	beer_used = true
	var id: String = left.pick_random()
	done.append(id)
	hermo = maxf(0.0, hermo - HERMO_BEER)
	_lepaa(id, paiva)
	return id


## Päivän arvostelu: tähdet listasta, lisähommat tekstin perään ("Teki vielä kaksi lisähommaa pyytämättä.").
## haato = "pekka" tai "lato" (häätö, main.gd _hommat_evict): häädön lause perään; "" = yöuni, ei mainintaa häädöstä.
func add_review(day: int, stars: int, haato := "") -> String:
	var text: String
	if stars == 1 and done.is_empty() and not lisat.is_empty():  # vain lisähommia: ei "ei tehnyt mitään"
		text = REVIEWS[-2].pick_random() % lisa_maara(lisat.size())
	else:
		text = REVIEWS[-1 if stars == 1 and not done.is_empty() else stars].pick_random()
		if not lisat.is_empty():
			text += " " + lisa_lause(lisat.size())
	if HAATO.has(haato):
		text += " " + HAATO[haato].pick_random()
	reviews.append({"day": day, "stars": stars, "text": text})
	return text


static func lisa_lause(n: int) -> String:
	return "Teki vielä %s pyytämättä." % lisa_maara(n)


## "yhden lisähomman", "kaksi lisähommaa", "12 lisähommaa".
static func lisa_maara(n: int) -> String:
	return "%s %s" % [LUVUT[n] if n < LUVUT.size() else str(n), "lisähomman" if n == 1 else "lisähommaa"]


func review_avg() -> float:
	if reviews.is_empty():
		return 0.0
	var s := 0.0
	for r in reviews:
		s += r.stars
	return s / reviews.size()


static func stars(n: int) -> String:
	return "★".repeat(n) + "☆".repeat(5 - n)


## Rivit Santun aamulappuun ja reppuun.
func lappu_rows(check := false) -> Array:
	var out: Array = []
	for id in tasks:
		out.append(("  • " if not check else "") + TASKS[id].lappu + ("  ✔" if check and id in done else ""))
	return out


func line(id: String, kind: String) -> String:
	var v = LINES[id][kind]
	return v.pick_random() if v is Array else v


## Savusaunan kommentit, kun kiuas on jo kuuma: puuta ei enää lisätä (V-625).
const SAUNA_LAMMIN := ["Älä mene sinne vielä, siellä on häkää!", "Anna savujen mennä. Ei oo kiirettä.",
	"Kiuas on kuuma. Nyt ootetaan, että savu lähtee."]


## Santun muistutukset (huuto) hommasta sen vaiheen mukaan (main.gd _homman_tila): tehdystä osasta ei huudeta. Tyhjä = homma
## on jo työn alla.
func huudot(id: String, tila: Dictionary) -> Array:
	var r: Array = (LINES[id].huuto as Array).duplicate()
	match id:
		"kahvi":
			if tila.get("kahvi", false):
				r.erase("Kahvit on vielä keittämättä!")
			if tila.get("tiskit", false):
				r.erase("Tiskit odottaa!")
		"savusauna":
			if tila.get("tuli", false) or tila.get("lammin", false):
				r.clear()
		"saunakorjaus":
			if tila.get("kivet", false):
				r.erase("Kiuaskivet on rannan kivikasassa!")
			if tila.get("alku", false):
				r.erase("Se savusauna ei korjaannu itestään!")
				r.append("Savusauna on vielä kesken!")
		_:
			if tila.get("kesken", false):
				r.clear()
	return r


## Santun kommentit homman aikana vaiheen mukaan.
func kommentit(id: String, tila: Dictionary) -> Array:
	if id == "savusauna" and tila.get("lammin", false):
		return SAUNA_LAMMIN
	return LINES[id].kesken


# --- Santun kommentit puupaikan minipeleihin (saw_game.gd, chop_game.gd: Raimon ja Veikon tilalla) ----------

const SAW_LINES := {
	"start": [["santtu", "Saha on terävä. Mää teroitin sen ite."], ["santtu", "Merkkaa ensin mitta. Reilu kolmekymmentä senttiä."],
		["santtu", "Pitkät vedot, ei mitään hätäilyä."]],
	"pukki": [["santtu", "Ei pukin välistä! Ulkopuolelta sahataan."], ["santtu", "Sahaat kohta mun pukin poikki."]],
	"sliver": [["santtu", "Se on lastu, ei pölkky."], ["santtu", "Tuosta ei saa ku tikun."]],
	"bind": [["santtu", "Saha kiilaa! Suoraan, suoraan."], ["santtu", "Ei sitä noin väännetä!"], ["santtu", "Vinoon menee. Oiota."]],
	"frantic": [["santtu", "Rauhassa! Ei tää oo kilpailu."], ["santtu", "Ei sitä noin hakata! Pitkät vedot."], ["santtu", "Saha hyppää, ku sää riuhot."]],
	"halfway": [["santtu", "Puolivälissä. Samaan malliin."], ["santtu", "Hyvin menee."]],
	"perfect_len": [["santtu", "Mittanauhalla ei ois saanu parempaa."], ["santtu", "Juuri savusaunan pesään."]],
	"good_len": [["santtu", "Hyvä mitta. Mahtuu pesään."], ["santtu", "Siitä tulee neljä kunnon halkoa."]],
	"short": [["santtu", "Lyhyt tuli. No, palaa lyhytkin."], ["santtu", "Tulitikkuja sahaat?"]],
	"long": [["santtu", "Pitkä pölkky. Ei mahdu pesään."], ["santtu", "Tuo on puolikas tukki."]],
	"crooked": [["santtu", "Vinoon meni. Muista halkoessa kumpi pää alas."], ["santtu", "Vino pää. Ei se pesässä haittaa."]],
	"straight": [["santtu", "Suora ku viivotin."], ["santtu", "Suora leikkaus. Vuokraisäntä on tyytyväinen."]],
	"new_log": [["santtu", "Tukki loppu. Uus pinosta."], ["santtu", "Seuraava tukki."]],
	"gust": [["santtu", "Puuska! Pidä saha suorassa."], ["santtu", "Likaselta puhaltaa taas."]],
	"idle": [["santtu", "Sahaa, sahaa. Ei se itestään katkea."], ["santtu", "Joko kahvitauko? Ei vielä."]],
}
## Tynnyrisaunan laudat (#164, saw_game.gd lauta-tila): samat avaimet, mitta tarkoittaa laudan pituutta (42–58 cm).
const LAUTA_LINES := {
	"start": [["santtu", "Puolen metrin pätkiä tynnyrin päätyihin. Merkkaa ensin."], ["santtu", "Laudat pukilla, suoraan sahaten."]],
	"pukki": [["santtu", "Ei pukin välistä! Ulkopuolelta sahataan."]],
	"sliver": [["santtu", "Se on lastu, ei lauta."]],
	"bind": [["santtu", "Saha kiilaa! Suoraan, suoraan."], ["santtu", "Vinoon menee. Oiota."]],
	"frantic": [["santtu", "Rauhassa! Lauta halkeaa, ku riuhot."], ["santtu", "Pitkät vedot."]],
	"halfway": [["santtu", "Puolivälissä."], ["santtu", "Hyvin menee."]],
	"perfect_len": [["santtu", "Just puoli metriä. Asettuu päätyyn ku valettu."], ["santtu", "Mittanauhalla ei ois saanu parempaa."]],
	"good_len": [["santtu", "Kelpaa päätyyn."], ["santtu", "Hyvä lauta. Seuraava."]],
	"short": [["santtu", "Liian lyhyt päätyyn. Sauna vuotaa, jos tuolla paikkaa."], ["santtu", "Lyhyt tuli. Saunapuiksi."]],
	"long": [["santtu", "Pitkä. Ei mahdu päätyyn."], ["santtu", "Tuo menee halkopinoon."]],
	"crooked": [["santtu", "Vino pää. Siitä jää rako, ja löyly karkaa."], ["santtu", "Vinoon meni. Ei kelpaa saunaan."]],
	"straight": [["santtu", "Suora ku viivotin."], ["santtu", "Siisti pää. Tervaa kestää."]],
	"new_log": [["santtu", "Lauta loppu. Uus pinosta."], ["santtu", "Seuraava lauta pukille."]],
	"gust": [["santtu", "Puuska! Pidä saha suorassa."]],
	"idle": [["santtu", "Sahaa, sahaa. Kakstoista tarvitaan."]],
}
const CHOP_LINES := {
	"start": [["santtu", "Tasainen pää alas, vino ylös."], ["santtu", "Kirves on terävä. Varpaat kauemmas."],
		["santtu", "Mää tuun kattomaan, ettei mee varpaat."]],
	"placed": [["santtu", "Hyvin asetettu."], ["santtu", "Suoraan keskelle. Oppii se."]],
	"wrong_end": [["santtu", "Väärin päin! Vino pää ylös."], ["santtu", "Ei se noin päin pysy."]],
	"edge": [["santtu", "Keskelle, keskelle! Ei reunalle."], ["santtu", "Reunalla ei pysy mikään."]],
	"no_pile": [["santtu", "Ei oo pölkkyjä. Sahaa ensin pukilla."], ["santtu", "Pölkyt loppu. Saha on pukilla."]],
	"clean": [["santtu", "Kunnon isku!"], ["santtu", "Kuivaa koivua. Halkeaa ku ajatus."], ["santtu", "Siinä on miestä."]],
	"perfect": [["santtu", "Ristiin halki yhellä iskulla! Tuota en oo nähny sitte Oulun yliopiston."],
		["santtu", "Täydellinen. Tästä kirjotan arvosteluun."]],
	"stuck": [["santtu", "Jäi kiinni. Nykäise irti ja uusiks."], ["santtu", "Ei sitä noin hakata! Keskemmälle."]],
	"stuck_split": [["santtu", "Sitkeä oli, mutta periksi antoi."], ["santtu", "Kahella iskulla. Hyväksytään."]],
	"knock": [["santtu", "Syrjään meni ja pölkky lensi. Nosta takasin."], ["santtu", "Varo mun ikkunoita!"]],
	"block": [["santtu", "Pölkkyyn löit. Se on halkaisupölli, ei vihollinen."], ["santtu", "Ohi. Tähtää pölkkyyn."]],
	"ground": [["santtu", "Maahan meni! Varpaat tallella?"], ["santtu", "Ei sitä noin hakata! Kirves tylsyy."]],
	"gust": [["santtu", "Puuska! Odota hetki."], ["santtu", "Tuulee järveltä."]],
	"idle": [["santtu", "Ei ne halot itestään halkea."], ["santtu", "Saunapuut ei tee itteään."]],
	"done": [["santtu", "Pölkyt halottu. Hyvä saunapuu."]],
}


# --- Kannettavat esineet (on_foot.gd set_held) ------------------------------------------

const B := preload("res://scripts/build.gd")


const Kanto := preload("res://scripts/kanto.gd")
const Kiuaskivi := preload("res://scripts/kiuaskivi.gd")


## Kantotavan ote on_foot.set_held:lle: kahvikuppi sylinteriotteessa (scripts/ote.gd), sanko ja halot kanto.gd:n otteessa.
## Kiuaskivien sinkkisanko ("kivet") kannetaan kahvasta kuten huussin sanko.
static func held_grip(kind: String) -> Dictionary:
	if kind == "kahvi":
		return {"r": 0.0375, "at": Vector3(0, 0.045, 0)}
	if kind == "kivet":
		return {"kanto": "sanko"}
	return {"kanto": kind} if kind in ["sanko", "halot"] else {}


## Huussin sanko, halkosyli tai kahvikuppi käteen.
static func held_model(kind: String) -> Node3D:
	match kind:
		"sanko":
			return Kanto.sanko()
		"halot":
			return Kanto.halot()
		"kivet":  # rannalta kerätyt kiuaskivet sinkkisangossa (kivet_game.gd): origo kahvassa kuten Kanto.sanko
			var kanto := Node3D.new()
			var sanko := Kiuaskivi.sanko(true)
			sanko.position.y = -float(sanko.get_meta("kahva_y"))
			kanto.add_child(sanko)
			Kiuaskivi.sangon_kivet(sanko, 3, 3)
			return kanto
	return preload("res://scripts/pikkuesineet.gd").kahvimuki() if kind == "kahvi" else Node3D.new()  # akseli origossa: sylinteriote (held_grip)
