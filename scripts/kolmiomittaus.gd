extends RefCounted
## Kolmiomittaus (#255): Sytkäri-sovelluksen mätsi ei kerro osoitettaan, vain etäisyyden ("350 m päässä"). Pelaaja ja
## kaksi kaveria mittaavat etäisyyden eri paikoista, Timo piirtää ympyrät paperikarttaan, ja ympyröiden
## leikkauksessa on naisen talo. Sovellus pyöristää etäisyyden (lähempänä tarkemmin), joten yksi kierros antaa vain
## alueen: lisämittaukset lähempää tarkentavat sitä. Väärällä ovella avaa joku muu. Kolme kolmiomittaajaa tuovat
## kukin yhden lahjan (mansikat, kermavaahto, ruusut) kuin itämaan tietäjät; ilman kaikkia kolmea ovi ei aukea.
## Ilta päättyy erikoissääntöiseen Rasvanappiin (rasvanappi_game.gd rules) ja aamu onnelliseen loppuun.
## Kohde: Vaala (Hevari-Tero ja Sivikki-Timo, Katja); SITES on avattu useammalle kohteelle, mutta muita ei nyt ole.
## Tämä tiedosto on tehtävän tila ja data; main.gd kytkee sen maailmaan (_kolmio_*), Sytkäri on sytkari.gd ja
## ovi- ja aamukohtaukset kolmio_kohtaus.gd.
##
## Koordinaatit: Vaalan paikallinen x/z (vaala.gd, sama kuin
## paperikartan Neittävä–Vaala-kehys).

## Mittauspisteiden vähimmäisväli: samasta paikasta mitattu ympyrä ei kerro mitään uutta.
const MIN_GAP := 35.0
## Kaverin etämittaus (Timo Vaalantien varresta, SITES remote_place) tulee tekstiviestinä tämän ajan päästä (s).
const REMOTE_DELAY := 40.0
## Oma lahja kaupan tiskiltä (Vaalassa mansikat).
const GIFT_PRICE := 9.0
## Onnellinen loppu tiloihin (day_stats.gd: suurempi on parempi): maine = moraali, stressi helpottaa, mielihyvä = vireys.
const END_MORAALI := 0.25
const END_STRESSI := 0.3
const END_VIREYS := 0.3
## Aamun maito: unohtunut maito kotiin tultaessa (Santtu motkottaa).
const MAITO_STRESSI := -0.25
const MAITO_MORAALI := -0.1

const SITES := {
	"vaala": {
		"woman": "Katja", "gen": "Katjan", "talker": "kolmio_vaala", "friends": ["Hevari-Tero", "Sivikki-Timo"],
		"gift_me": "mansikat", "gift_part": "mansikoita", "start_place": "aseman pihassa",
		"remote": "Timo", "remote_place": "Vaalantien varresta", "drive": true,  # Timo mittaa Sivikki-ajolla (main.gd)
		"gifts": [["Timo", "kermavaahdon"], ["Tero", "ruusut"], ["Sinä", "mansikat"]],
		"age": 37, "bio": "Moottoripyörä tallissa, kahvi kuumana. Löydä, jos uskallat. Tuo jotain makeaa.",
		"job": "Rekkakuski, Vaala", "ending": "katja",
	},
}

## Väärät ovet (main.gd valitsee talot): kuka avaa, mitä sanoo ja mitä sen jälkeen tapahtuu.
const WRONG_DOORS := {
	"vaala": [
		{"who": "Mummo kepin kanssa", "line": "Kolme miestä ja kermavaahtoa? Minä soitan Roivaiselle!",
			"after": "Perääntyt ennen kuin keppi nousee. Tero: \"Ihan ku verottaja.\""},
		{"who": "Verotoimiston Raimo", "line": "Mansikoita? Ne pitää ilmoittaa luontoisetuna. Ja kuka teistä on Tero?",
			"after": "Tero huutaa pihalta: \"MÄÄ SANOIN! Valtio kolmiomittaa mua!\""},
		{"who": "Unenpöpperöinen yövuorolainen", "line": "Katja asuu jossain tuolla päin. Ja hiljempaa sen Hondan kanssa.",
			"after": "Timo kääntää Sivikin avainta: VTEC kytkeytyy kahvinkeiton tahtiin."},
	],
}

## Kaverien jutut (puhekuplat ja Mitä kuuluu?): Tero ja Timo.
const LINES := {
	"vaala": [
		"Tero: Etäisyys pyöristetään ylöspäin. Ihan ku verot. Valtio varmaan kolmiomittaa mua koko ajan.",
		"Timo: Kolme kilsaa? Sivikillä se on kakkosvaihde ja VTEC. Pidä Terosta kiinni.",
		"Tero: Ajoneuvovero tuosta Sivikistä on enemmän ku mun Kela-tuki. Ja silti mää maksan bensat.",
		"Timo: Kuuntele ku se huutaa. Seittemäntuhatta kierrosta ja sitten VTEC. Se on kuin rakkautta.",
		"Tero: Kela halus taas selvityksen. Selvitin, että mää en tykkää Kelasta.",
		"Timo: Matalat jouset ja kakskytkuus vuotta ruostetta. Ei tällasta enää tehä.",
		"Tero: Bensan hinnasta menee puolet valtiolle. Toinen puoli Timon pakoputkeen.",
		"Timo: Pakoputken ääni on sävelletty. Honda tiesi mitä teki.",
		"Tero: Sakot tuli taas. Kuulemma tunneli ei oo moshpit.",
	],
}

## Sivikki-ajon jutut (main.gd _kolmio_drive_step), kuuden sekunnin välein.
const DRIVE_LINES := [
	"Timo: \"Kuuntele ku se huutaa. Matalat jouset, kakskytkuus vuotta ruostetta.\"",
	"Tero: \"Ajoneuvovero tästä on enemmän ku mun Kela-tuki. Ja mää maksan bensat.\"",
	"Timo: \"Pakoputken ääni on sävelletty. Honda tiesi mitä teki.\"",
	"Tero: \"Valtio näkee meidät nytkin. Kamerat. Ja Sytkäri.\"",
	"Timo: \"Kakkosella satasen. Älä kerro Katjalle.\"",
]

## Mittauksen kommentit (tekstiviesti kaverilta joka mittauksen jälkeen), kierrätetään järjestyksessä.
const MEASURE_LINES := {
	"vaala": [
		"Tero: Taas pyöristys. Ihan ku verottaja olis tehny tän sovelluksen.",
		"Timo: Mää ajoin Sivikillä sinne ja takas. VTEC kytkeytyi kolme kertaa. Tuli mittaus siinä samalla.",
		"Tero: Kela kysyy kohta, miksi mää liikun kolmessa pisteessä.",
		"Timo: Ympyrät piirretty. Sivikin hansikaslokerossa on harppi, tietenkin.",
		"Tero: Lähempää mittaat, tarkempi on. Ainoo asia, mikä tässä maassa toimii.",
	],
}

## Erikoissääntöinen Rasvanappi naisen pimennetyssä olohuoneessa (rasvanappi_game.gd people ja rules): viisi pelaajaa
## (pelaaja, nainen, kaksi kaveria ja naisen ystävätär), kermavaahto margariinin tilalla, mansikka oikeasta arvauksesta.
## Tunnusäänet: Katjan matala nauru, Teron valitus ja Timon VTEC (ystävättären oma).
const RASVA_PEOPLE := {
	"vaala": [
		{"id": "katja", "name": "Katja", "gen": "Katjan", "desc": "nauraa matalalla", "bulk": 0.92, "col": Color(0.85, 0.85, 0.95),
			"tics": ["Heh-heh.", "Ei tarvinnu ees koskee, se valitti jo valtiosta.", "Kuka teistä haisee bensalle? Ai kaikki.", "Heh. Löydän teidät kyllä."],
			"snd": ["groan", 1.25], "lick": "Heh. Makeaa.", "osuma": "Heh. Kuka heittää mansikoilla?", "towel": Color(0.7, 0.1, 0.15), "woman": true,
			"look": {"hair": "long", "hair_col": Color(0.03, 0.025, 0.03), "skin": Color(0.98, 0.86, 0.78), "bust": 2.7, "curves": 1.0,
				"long_hair": true}},
		{"id": "tero", "name": "Tero", "gen": "Teron", "desc": "valittaa valtiosta", "bulk": 1.15, "col": Color(1.0, 0.55, 0.3),
			"tics": ["Valtio kolmiomittaa mua nytkin.", "Kela ei korvaa tätä.", "Tästäkin menee vero.", "Perkeleen ajoneuvovero."],
			"snd": ["grunt", 0.75], "aani": "hevari-tero", "lick": "Verotonta. Ainoo.", "osuma": "Nyt valtio jo heittelee!", "towel": Color(0.35, 0.35, 0.38),
			"look": {"hair": "long", "hair_col": Color(0.2, 0.15, 0.12), "beard": true, "skin": Color(0.97, 0.84, 0.76), "long_hair": true}},
		{"id": "timo", "name": "Timo", "gen": "Timon", "desc": "ääntelee VTECiä", "bulk": 0.95, "col": Color(1.0, 0.35, 0.35),
			"tics": ["Vrrrrr… VTEC!", "Nyt kytkeytyy!", "Iiiiihhh-VTEC!", "Seittemäntuhatta…"],
			"snd": ["grunt", 1.25], "aani": "sivikki-timo", "lick": "Kakkosvaihde.", "osuma": "Iskunvaimennin! VTEC!", "towel": Color(0.85, 0.1, 0.12),
			"look": {"hair": "short", "hair_col": Color(0.55, 0.42, 0.25), "skin": Color(0.98, 0.84, 0.74)}},
		{"id": "sari", "kuka": "sari", "name": "Sari", "gen": "Sarin", "desc": "kikattaa", "bulk": 0.9, "col": Color(1.0, 0.8, 0.4),
			"tics": ["Hihii!", "Katja, sää lupasit!", "Hihihii, kuka siellä?", "Ihan kuin piirakkaa…"],
			"snd": ["grunt", 1.7], "lick": "Hihii! Lisää!", "osuma": "Hihii! Kylmä! Kuka heitti?", "towel": Color(0.95, 0.7, 0.2), "woman": true,
			"look": {"hair": "long", "hair_col": Color(0.95, 0.85, 0.55), "skin": Color(0.98, 0.82, 0.72), "bust": 2.0, "curves": 0.6}},
	],
}
const RASVA_RULES := {
	"vaala": {"host": "Katja", "kerma": true, "mansikka": true, "end_quote": "Tero: \"Tästäkin menee vero.\"",
		"end_lines": ["Katja vetää verhot auki. Kaikki jähmettyvät.", "Timo: \"Sivikki lämpiää jo.\""],
		"style": {"olohuone": true, "floor": Color(0.5, 0.38, 0.27), "wall": Color(0.42, 0.48, 0.58),
			"sofa": Color(0.62, 0.5, 0.25), "rug": Color(0.22, 0.3, 0.5)}},
}

## Räsytupin repliikit (tuppi_game.gd, vain aikuisille): rivoja mutta hauskoja. riisuu: id -> [kengät, paita, housut].
const TUPPI_LINES := {
	"vaala": {
		"alku": ["Räsytuppi. Häviäjä maksaa veroa vaatteina.", "Tero: Valtio vie paidan, vie ny sitte."],
		"rami": ["Rami! VTEC kytkeytyy!", "Rami. Rekkakuski ottaa mitä tahtoo."],
		"nolo": ["Nolo. Pysytään verotuksen alarajalla.", "Nolo. Hiljaa niinku tyhjäkäynnillä."],
		"tikki": {"tero": ["Verottaja otti tän.", "Mun tikki, rokkia!", "Perintäkulut perään."],
			"timo": ["Seitsemäntuhatta kierrosta!", "VTEC!", "Ohitus oikealta."],
			"katja": ["Kuorma kyydissä.", "Mun. Rekkakuski ei jarruta.", "Hehe, tuplaperävaunu."]},
		"riisuu": {"tero": ["Maiharit pois. Varpaat on mustat ku levy.", "Nahkaliivi pois… Tatuoinnit on veroton etu.",
			"Housut pois. Tää on mun viimenen omaisuus."],
			"timo": ["Kengät pois, kaasujalka paljaana.", "Paita pois. Näkyy Sivikin turvavyön jälki.",
			"Housut pois… Ei oo VTEC, mutta kiertää."],
			"katja": ["Kumpparit pois.", "Paita pois. Rekkakuskin rintaliivit, pojat!", "Housut pois. Nyt ajetaan ilman kuormaa."],
			"pelaaja": ["", "", ""]},
		"kommentti": ["Tero: Ihan ku verottaja kattois.", "Hehe, Timon kalsareissa lukee Honda.", "Katja nauraa ku rekan torvi.",
			"Tää on parempi ku Rasvanappi.", "Ikkunat huurussa."],
		"voitto": ["Tero ja Timo kalsareissa: pantu tuppeen! Tero ilmoittaa vaatteet verottajalle luontoisetuna.",
			"Kaverit tupessa! Timo lämmittää Sivikin ja ajaa kotiin kalsareissa."],
		"tuppeen": ["Te tupessa! Katja soittaa rekan torvea, ja Tero kirjaa teidät verottajan listalle.",
			"Pantu tuppeen kalsareissa. Timo: \"Tää oli kovempi ku VTEC.\""],
		"loppu": ["No niin. Mansikat aamulla, pojat.", "Katja: Rekkakuski nukkuu missä vaan."],
	},
}

## Lettukisan repliikit (lettu_game.gd, vain aikuisille). "%s" havio-rivissä = voittajan nimi.
const LETTU_LINES := {
	"vaala": {
		"alku": ["Lettukisa! Minuutti aikaa, ja voittaja saa kermat siitä mistä haluaa.",
			"Rekkakuskin letut: isoja, rasvasia ja niitä tulee koko ajan."],
		"kerma": ["Ruiskutanko lisää, Timo? Sää näytät kermamieheltä.", "Nielkää, pojat. Kuorma tulee perässä.",
			"Lisää lettuja! Tää on tuplaperävaunu.", "Tero, älä mussuta. Nielaise vaan."],
		"tukehtuu": {"tero": ["Hhkk! Valtio pakotti mut nielemään!", "Kerma tuli nenästä. Siitä ei makseta veroa."],
			"timo": ["Kerma tuli ulos ku VTEC: yhtäkkiä ja kovaa!", "Hhkk! Ohitus meni pieleen!"]},
		"tukehtuu_sina": ["Hehe, liian iso kuorma! Kerma tuli nenästä.", "Hitaasti. Ei ahmita ku rekkakuski tauolla."],
		"kommentti": {"tero": ["Kermasta ei makseta valmisteveroa. Vielä.", "Mää syön nää ennen ku verottaja ehtii."],
			"timo": ["Mää vedän lettuja ku Sivikki bensaa: kierroksilla.", "Katja, ruiskuta suoraan suuhun. Säästetään aikaa."]},
		"voitto": ["Sää nielit eniten. Mää tiedän nyt, kenet otan mukaan seuraavaan kisaan.",
			"Voittaja nuolee vatkaimen. Tuu tänne, rekkakuski odottaa."],
		"havio": ["%s voitti! Voittaja nuolee vatkaimen, ja häviäjät tiskaa kalsareissa.", "%s voitti. Hehe, kermaa on joka paikassa."],
	},
}

## Löylykisan repliikit (loyly_game.gd, vain aikuisille). "%s" havio-rivissä = voittajan nimi.
const LOYLY_LINES := {
	"vaala": {
		"alku": ["Löylykisa! Rekkakuskin sauna lämpiää sataan kahteenkymppiin. Pyyhkeet alle.",
			"Mää heitän, te kestätte. Timo, ota ne sukat pois."],
		"heitto": ["Lisää löylyä! Tää on ku rekan pakoputki.", "Sihisee! Tero, verottaja ei pääse tänne.",
			"Toinen kauhallinen. Kuka on vielä hengissä?", "Kuuma? Tää on vasta tyhjäkäyntiä."],
		"pakenee": {"tero": ["Valtio pakottaa mut lähtemään!", "Pyyhe jäi! Se on nyt valtion omaisuutta."],
			"timo": ["Mää lähen! Sukat syttyy!", "VTEC ylikuumeni! Pyyhe jäi lauteille!"]},
		"pakenee_sina": ["Hehe! Pyyhe jäi lauteille, ja sää menit ovesta ku tykin suusta.", "Sää lähdit ekana. Pyyhekin jäi. Mää näin."],
		"kommentti": {"tero": ["Kiukaan kivistä ei makseta veroa. Vielä.", "Mun tatuoinnit sulaa."],
			"timo": ["Mun sukat on aerodynaamiset.", "Tää on kuumempi ku Sivikin moottoritila."]},
		"voitto": ["Sää kestit! Rekkakuskit arvostaa kestäviä miehiä.", "Viimeinen lauteilla. Tuu, mää heitän vielä yhen."],
		"havio": ["%s voitti! Sun pyyhe on vielä lauteilla.", "%s kesti pisimpään. Hehe, sun takapuoli on ku jarruvalo."],
	},
}

## Klonkun repliikit (klonkku_game.gd, Katjan sauna, vain aikuisille): Katja johtaa, pojat ovat soittimina. Avaimet
## suoraan pelin _line-kutsuista (vaara_<id> = väärä pallo, kommentti_<id> = osuman jälkeen).
const KLONKKU_LINES := {
	"vaala": {
		"alku": ["Klonkku! Pojat, klonkkuraon päälle istumaan. Kulkuset roikkuu lauteen alla ku kirkonkellot.",
			"Rekkakuskin saunassa soitetaan kulkusilla. Sää lauteen alle kapuloiden kanssa, ja tahdissa! Mää lyön kauhalla."],
		"huti": ["Tahtiin, tahtiin! Kulkunen ei soi itsestään.", "Myöhässä ku Sivikki pakkasaamuna.",
			"Nopeempaa! Ukko Nooa ei odota."],
		"kierros": ["Uudestaan ja nopeammin! Pojat, pitäkää kulkuset paikallaan.", "Hyvin menee. Nyt rekan vauhdilla!"],
		"vaara_tero": ["Väärä pallo! Se on valtion omaisuutta!", "Hei! Toi oli D, ei C. Verottajakin osuu paremmin."],
		"vaara_timo": ["Hei! Toi oli mun F-pallo, ei E!", "Varovasti, ne on VTEC-kulkuset!"],
		"osuma": ["Kling klong! Kuulostaa ku joulu.", "Puhdas! Tero, sulla on hyvä viritys."],
		"kommentti_tero": ["Mun kulkuset on bassoa. Aina ollu.", "Kulkusten soitosta ei makseta veroa. Vielä."],
		"kommentti_timo": ["Mun pallot on diskanttia. Kevyttä metallia.", "Tää on ku Sivikin äänitorvi, mutta pehmeempi."],
		"voitto": ["Ukko Nooa oli kunnon mies, ja niin oot säkin! Pojat, kulkuset lepoon.",
			"Puhdas klonkku! Rekkakuskit taputtaa."],
		"havio": ["Ukko Nooa itkee. Pojat, peittäkää kulkuset ennen ku ne vilustuu.",
			"Väärät pallot ja väärä tahti. Ens kerralla harjotellaan kellopelillä."],
	},
}

## Sivikki-diskon repliikit (disko_game.gd, vain Vaala, vain aikuisille). "%s" havio-rivissä = voittajan nimi.
const DISKO_LINES := {
	"vaala": {
		"alku": ["Ovet auki ja bassot kaakkoon! Pihadisko alkaa, naapurit saa valittaa verottajalle.",
			"Sivikin stereot: kakssataa wattia ja yks kaiutin. Tanssikaa, pojat!"],
		"kommentti": {"tero": ["Valtio ei tanssi. Mää tanssin.", "Tää on mun veroton lantio."],
			"timo": ["Kato mun pyllistystä, Katja! Seitsemäntuhatta kierrosta!", "VTEC kytkeytyy lantiossa!"],
			"katja": ["Lantio lähemmäs, Timo. Ei noin lähelle!", "Rekkakuski tykkää, kun peräpää heiluu.",
				"Hehe, Teron nahkaliivi narisee tahdissa."]},
		"pylly": ["Hehe, kato ny tota peräpäätä!", "Pyllistys! Mää näin kaiken.", "Tuo on parempi ku Timon spoileri."],
		"ohi_sina": ["Sää liikut ku Sivikki talvirenkailla.", "Tahti, kulta, tahti!", "Hehe, väärä vaihde."],
		"voitto": ["Sää vietät mut hitaille. Timo, laita hitaat soimaan.", "Paras peräpää koko Vaalassa. Tuu tänne."],
		"havio": ["%s voitti! Se vie mut hitaille, ja sää tanssit Teron kanssa.", "%s voitti. Hehe, sun pyllistys oli vähän laimea."],
	},
}

## Karaoke-illan repliikit ja säkeistöt (ilta_karaoke.gd, vain aikuisille): "sakeet" laulajan id -> neljä riviä
## (omat sanat, laulettavat karaoke_game.gd:n nuottikaistoilla), "nimet_<id>" kappaleen nimi. "%s" = laulajan nimi.
const KARAOKE_LINES := {
	"vaala": {
		"alku": ["Karaoke! Rekkakuskin äänilaitteet, pojat. Paras laulaja saa valita vierustoverin.",
			"Mikki on lämmin. Tero, älä laula verottajalle."],
		"sakeet": {
			"tero": ["Valtio vie rahat ja valtio vie naiset", "mutta tätä yötä ei verottaja saa",
				"nahkaliivi narisee ja Katja nauraa", "pantu tuppeen ja perintäkulut perään"],
			"pelaaja": ["Santtu soitti yöllä ja kysy missä mää oon", "mittaamassa kulta ihan oikeesti mittaamassa",
				"harppi oli pitkä ja kynä oli terävä", "ympyrät leikkas just sängyn kohdalla"],
			"timo": ["Sivikki keulii ja VTEC kytkeytyy", "takapenkki huurussa ja kalsarit hukassa",
				"seitsemäntuhatta kierrosta ja Katja kyydissä", "ohitus oikealta ja suoraan perille"]},
		"nimet_tero": ["Veroton yö"], "nimet_pelaaja": ["Kolmiomittauksen blues"], "nimet_timo": ["VTEC-rakkaus"],
		"kehu": ["Hehe, %s lauloi niin, että rekan torvi soi itsestään!", "Kultakurkku! Mää meinasin pudota jakkaralta."],
		"pilkka": ["Hehe, %s kuulosti Sivikiltä ilman pakoputkea.", "Naapurit soittaa poliisit. Ei se mitään."],
		"kommentti": {"tero": ["Tää laulu on verovähennyskelpoinen."], "timo": ["Mää laulan aina ku VTEC kytkeytyy."]},
		"voitto": ["Sää lauloit parhaiten. Mää valitsen sut, ja Timo nukkuu Sivikissä.", "Kultakurkku. Rekkakuski on myyty."],
		"havio": ["%s voitti! Se nukkuu mun vieressä, ja sää sohvalla.", "%s lauloi parhaiten. Hehe, sori kulta."],
	},
}

var state := {}  # kohde -> {stage, rings, remote_t, gift, wrong, done_day}
var maito_day := -1  # päivä, jona Santtu odottaa maitoa (aamu kolmiomittauksen jälkeen)
var _measure_i := {}


func _init() -> void:
	for s in SITES:
		state[s] = _fresh()


func _fresh() -> Dictionary:
	return {"stage": "", "rings": [], "remote_t": -1.0, "gift": false, "wrong": [], "done_day": -1, "illat": 0}


## Iltakivat Rasvanapin jälkeen kiertävässä järjestyksessä (kohde -> lista); Sivikki-disko vain Vaalassa (Timon auto).
## Uusi kiva lisätään loppuun. Kierto lasketaan illat modulo listan pituus, joten vanhan tallennuksen seuraava kiva voi
## vaihtua (esim. sama kiva kahtena iltana peräkkäin); hyväksytty, koska kierto on vain vaihtelua.
const KIVAT := {"vaala": ["tuppi", "disko", "loyly", "lettu", "karaoke", "klonkku"]}


## Seuraavan illan iltakiva: ensimmäinen ilta on aina Rasvanappi, sen jälkeen KIVAT kiertäen.
func next_kiva(site: String) -> String:
	var s := st(site)
	if s.done_day < 0:
		return "rasvanappi"
	var list: Array = KIVAT.get(site, ["tuppi"])
	return list[maxi(0, int(s.get("illat", 1)) - 1) % list.size()]


func st(site: String) -> Dictionary:
	return state[site]


func stage(site: String) -> String:
	return st(site).stage


## Sovelluksen pyöristys: lähellä 10 m, keskimatkalla 50 m, kaukana 100 m portain.
static func step_for(d: float) -> float:
	if d < 120.0:
		return 10.0
	if d < 500.0:
		return 50.0
	return 100.0


## Näytettävä etäisyys (m): oikea etäisyys pyöristettynä, vähintään yksi porras.
static func shown(d: float) -> float:
	var s := step_for(d)
	return maxf(s, roundf(d / s) * s)


static func dist_text(m: float) -> String:
	if m <= 10.0:
		return "alle 10 m"
	if m >= 1000.0:
		return ("%.1f km" % (m / 1000.0)).replace(".", ",")
	return "%d m" % roundi(m)


## Ympyrä mittauksesta: keskipiste, näytetty etäisyys ja vyöhyke, jolla oikea etäisyys on (pyöristyksen tarkkuus).
static func ring(at: Vector2, target: Vector2, who: String) -> Dictionary:
	var d := at.distance_to(target)
	var m := shown(d)
	var s := step_for(d)
	var lo := maxf(0.0, m - s / 2.0)
	if m <= s:
		lo = 0.0  # lähin porras: "alle" tarkoittaa mitä tahansa nollasta asti
	return {"c": at, "m": m, "lo": lo, "hi": m + s / 2.0, "who": who}


## Mittaus aloittaa tehtävän: ensimmäinen ympyrä lähtöpaikalta (kaveri mittasi), etämittaus tulossa.
func start(site: String, at: Vector2, target: Vector2, who: String) -> Dictionary:
	var s := st(site)
	s.stage = "mittaus"
	s.rings = []
	s.wrong = []
	s.gift = false  # oma lahja ostetaan joka kerta uudestaan
	s.remote_t = -1.0 if SITES[site].get("drive", false) else REMOTE_DELAY
	var r := ring(at, target, who)
	(s.rings as Array).append(r)
	return r


func measure(site: String, at: Vector2, target: Vector2, who: String) -> Dictionary:
	var r := ring(at, target, who)
	(st(site).rings as Array).append(r)
	return r


## Onko tästä mittaaminen järkevää (tehtävä käynnissä ja kaukana edellisistä pisteistä).
func can_measure(site: String, at: Vector2) -> bool:
	var s := st(site)
	if s.stage != "mittaus":
		return false
	for r: Dictionary in s.rings:
		if (r.c as Vector2).distance_to(at) < MIN_GAP:
			return false
	return true


## Onko piste kaikkien ympyröiden vyöhykkeillä (paperikartan leikkausalue).
func inside(site: String, p: Vector2) -> bool:
	var rings: Array = st(site).rings
	if rings.is_empty():
		return false
	for r: Dictionary in rings:
		var d := (r.c as Vector2).distance_to(p)
		if d < r.lo or d > r.hi:
			return false
	return true


func next_measure_line(site: String) -> String:
	var lines: Array = MEASURE_LINES[site]
	var i: int = _measure_i.get(site, 0)
	_measure_i[site] = i + 1
	return lines[i % lines.size()]


## Kaverin etämittauksen ajastin: palauttaa true sillä ruudulla, kun mittaus tulee.
func remote_step(site: String, delta: float) -> bool:
	var s := st(site)
	if s.stage != "mittaus" or s.remote_t < 0.0:
		return false
	s.remote_t -= delta
	if s.remote_t > 0.0:
		return false
	s.remote_t = -1.0
	return true


## Onko kaveri (remote) jo mitannut (Vaalassa Sivikki-ajo tehty).
func remote_done(site: String) -> bool:
	for r: Dictionary in st(site).rings:
		if r.who == SITES[site].remote:
			return true
	return false


func wrong_door(site: String, i: int) -> Dictionary:
	var s := st(site)
	if not i in s.wrong:
		(s.wrong as Array).append(i)
	var list: Array = WRONG_DOORS[site]
	return list[i % list.size()]


func finish(site: String, day: int) -> void:
	var s := st(site)
	s.stage = "valmis"
	s.done_day = day
	s.illat = int(s.get("illat", 0)) + 1
	s.remote_t = -1.0


## Saman päivän ilta on jo käytetty: toisessa kohteessa ei aloiteta samana päivänä.
func busy_today(day: int) -> bool:
	for site in SITES:
		if st(site).done_day == day:
			return true
	return false


func save_to(cfg: ConfigFile) -> void:
	for site in SITES:
		var s := st(site)
		var rings: Array = []
		for r: Dictionary in s.rings:
			rings.append([r.c.x, r.c.y, r.m, r.lo, r.hi, r.who])
		cfg.set_value("kolmio", site, {"stage": s.stage, "rings": rings, "gift": s.gift, "wrong": s.wrong, "done_day": s.done_day,
			"illat": s.illat})
	cfg.set_value("kolmio", "maito", maito_day)


func load_from(cfg: ConfigFile) -> void:
	for site in SITES:
		var s := _fresh()
		var d: Dictionary = cfg.get_value("kolmio", site, {})
		s.stage = d.get("stage", "")
		s.gift = d.get("gift", false)
		s.wrong = d.get("wrong", [])
		s.done_day = d.get("done_day", -1)
		s.illat = d.get("illat", 1 if s.done_day >= 0 else 0)
		for q: Array in d.get("rings", []):
			s.rings.append({"c": Vector2(q[0], q[1]), "m": float(q[2]), "lo": float(q[3]), "hi": float(q[4]), "who": String(q[5])})
		if s.stage == "mittaus":
			s.remote_t = REMOTE_DELAY if (s.rings as Array).size() < 2 and not SITES[site].get("drive", false) else -1.0
		state[site] = s
	maito_day = cfg.get_value("kolmio", "maito", -1)
