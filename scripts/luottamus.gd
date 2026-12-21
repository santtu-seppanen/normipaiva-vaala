extends RefCounted
## Santun luottamus (#158, docs/tarinarunko.md): määrät, sävyrajat, tervehdykset ja päiväkirjan sana. Mittari itse on
## tarina_tila.gd:n "luottamus" (0–100, alku 0); sitä muuttaa vain main._luottamus_muuta, jota pelin tapahtumat kutsuvat
## main._luottamus(syy) -kautta. Kerta: "" = aina, "paiva" = kerran päivässä (main._once_today), "peli" = kerran pelissä
## (tarina-lippu "luottamus_" + syy + ali). Pelaajalle ei näytetä lukua, vain sävy (epäluuloinen, lämpenevä, luottaa).

const SYYT := {
	"tahti_1": {"d": -4.0, "kerta": ""},  # Santun päiväarvostelu (_santtu_arvio)
	"tahti_2": {"d": -2.0, "kerta": ""},
	"tahti_3": {"d": 3.0, "kerta": ""},
	"tahti_4": {"d": 5.0, "kerta": ""},
	"tahti_5": {"d": 8.0, "kerta": ""},
	"haato": {"d": -4.0, "kerta": ""},  # hermot meni (lisäksi tahti_1)
	"saunakorjaus": {"d": 5.0, "kerta": "peli"},
	# Vapaat pihahommat: lisähomma listan ulkopuolelta, illan arviossa (main.gd _santtu_arvio) vain, kun listasta on tehty
	# vähintään puolet (3 tähteä). ali = lisähomman järjestysnumero, enintään santun_hommat.gd LISA_LUOTTAMUS_MAX (3)
	# päivässä = +4,5.
	"lisahomma": {"d": 1.5, "kerta": "paiva"},
	# Luku 3 (#167): ilman näitä avaimet tulivat tyypillisessä pelissä vasta päivänä 8 (tavoite 5–7).
	"tynnyri_korjaus": {"d": 5.0, "kerta": "peli"},  # tynnyrisauna korjattu (main.gd _tynnyri_korjaus_loppu)
	"tynnyri_loylyt": {"d": 8.0, "kerta": "peli"},  # ensilöylyt Santun kanssa (main.gd _tynnyri_loylyt_loppu)
	"kaisua": {"d": 3.0, "kerta": "peli"},  # ali = ketjun legendan id: kerran per ketju
	"emanta_totuus": {"d": 3.0, "kerta": "peli"},  # talkooruoalla totuus perheestä (#163); emäntä kertoo Santulle
	"tervahauta": {"d": 2.0, "kerta": "paiva"},
	"tervahauta_mestari": {"d": 1.0, "kerta": "paiva"},
	"korpikalle": {"d": -2.0, "kerta": "paiva"},  # pontikan osto Kallelta
	"kalle_keikka": {"d": -2.0, "kerta": "paiva"},  # Santtu huomaa kantokeikan (kalle_keikka.gd huomaa, #162)
	"yliannos": {"d": -8.0, "kerta": "paiva"},
	"pidatys": {"d": -10.0, "kerta": "paiva"},
	"rehellinen_raha": {"d": 2.0, "kerta": "paiva"},  # main.ansio: rehellinen >= 5 mk, ei tervalle/Kaisualle/Santun hommille
	"juoru": {"d": -5.0, "kerta": "paiva"},  # ei vielä kutsujaa
	"rosvo_viski": {"d": -5.0, "kerta": "peli"},  # ensilöylyjen jälkeen Kallen kanssa Rosvon pullolle (#166)
	"varastus": {"d": -20.0, "kerta": "peli"},  # mopon avaimet naulasta yöllä (#166)
	"lauantaisauna": {"d": 2.0, "kerta": "paiva"},
	"eilan_piirakka": {"d": 2.0, "kerta": "paiva"},  # kauppa-auton Eilan mustikkapiirakka, puolikas Santulle (main.gd _eila_piirakka)  # luku 6 (#169): kämpästä lauantain saunavuoroon Paapeliin (rikos/kamppa.gd)
}

const RAJA_LAMPENEE := 25.0
const RAJA_KERTOO := 50.0  # ylitys alhaalta ylös: Santun LINE_50 kerran pelissä (lippu luottamus_50)
const RAJA_MOPO := 50.0  # mopon avainten raja (#160, quests.mopo_avaimet_ehto); eri merkitys kuin RAJA_KERTOO

const HELLO := {
	"epaluuloinen": ["Jaa, sinä. Mitä nyt?", "No? Kerkesitkö jo jotaki tehä?", "Kato että tavarat pysyy paikoillaan.",
		"Noh. Kahvit on keittiössä, jos ne ansaittiin."],
	"lampeneva": ["No terve, mitäs?", "Noh? Kahvit on keittiössä.", "Kas, siinähän sää. Hyvä.", "Eilinen meni ihan kohtuu. Jatketaan."],
	"luottaa": ["No terve! Istu hetkeksi, kerro mitä kuuluu.", "Kahvit on keittiössä, ota pullaakin.",
		"Siinähän se mun paras apumies.", "Hyvä ku tulit. Sulle tätä uskaltaa jo näyttää."],
}
const RIVI := {"epaluuloinen": "Santtu: epäluuloinen", "lampeneva": "Santtu: lämpenevä", "luottaa": "Santtu: luottaa sinuun"}
const LINE_50 := "Tiiäkkö mitä. Sää oot ollu ihan luotettava. Mopo on lähempänä ku luulet."
## Kerran pelissä, kun ansioista harmaan/huumeen osuus >= 0,15 ja ansaittu >= 100 mk (main.ansio, #159).
const LINE_TIE := "Kylillä puhutaan, mistä sää rahas saat. Mää en tykkää siitä suunnasta."


static func savy(v: float) -> String:
	if v < RAJA_LAMPENEE:
		return "epaluuloinen"
	return "lampeneva" if v < RAJA_KERTOO else "luottaa"


## Päiväkirjan tarinarivin viimeinen osa (ei lukua).
static func rivi(v: float) -> String:
	return RIVI[savy(v)]


static func hello(v: float) -> String:
	return HELLO[savy(v)].pick_random()
