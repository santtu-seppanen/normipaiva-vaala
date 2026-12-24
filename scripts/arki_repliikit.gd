extends RefCounted
## Luku 1 Arki (#161): ensimmäisen illan (prologi), heippalapun, ensimmäisten löylyjen ja kuistin iltaruoan repliikit.
## Äänet: assets/aanet/<ryhmä>/<tiiviste>.mp3 (tools/aanet/puheaani.py --ryhma santtu|pelaaja --vain ...). Prologin ja
## heippalapun uusilla riveillä ei vielä ole ääntä (docs/avoimet-viat.md).
## Jutut ovat [ryhmä, teksti]: ryhmä on puheääniryhmä ja kertoo puhujan ("santtu" = Santtu, "pelaaja" = sinä).

## Ensimmäinen ilta (arki.gd): Santtu tulee vastaan takapihalle (kupla ja ruutuviesti).
const VASTAAN := "No sieltähän se tulla tupsahtaa! Tuu tänne, ei täällä purra."
## Ensimmäinen puhe (puheikkuna): tilanne, illan askareet ja sänky.
const ILTA_HELLO := "No terve. Kuulin jo puhelimessa. Yösija löytyy, mutta täällä tehhään töitä. Kanna halot nuotiolle ja keitä meille iltakahvit, keitin on tuvassa. Sänky on tuvassa, ylempi punkka on sun."
## Myöhemmät tervehdykset prologissa vaiheen mukaan.
const ILTA_ASKAREET := "No? Halot nuotiolle ja iltakahvit, niin päästään istumaan."
const ILTA_VALMIS := "Hyvä ilta tästä tuli. Sänky on tuvassa, ylempi punkka on sun."
const ILTA_MYOHA := "Myöhä jo. Mene nukkuun, aamulla jatketaan. Ylempi punkka on sun."
## Iltakahvit Santulle (Anna kahvit).
const KAHVI_KIITOS := "Ahh. Musta ja kuuma, niinku pittää."
## Askareet tehty: kehotus vieraan kannolle. Istuessa (noin 6 s) lappujuttu.
const ISTU := "No niin. Istu siihen vieraan kannolle, ilta on vielä nuori."
const LAPPU_JUTTU := "Mää lähen aamulla aikasin asioille, jätän sulle lapun. Sänky on tuvassa, ylempi punkka on sun."
## "Mitäs nyt tehtäis?" vaiheen mukaan.
const MITAS_ASKAREET := "Halot nuotiolle ja iltakahvit. Keitin on tuvassa."
const MITAS_HALOT := "Halot pinosta nuotiolle vielä. Pino on kesäkeittiön vieressä."
const MITAS_KAHVI := "Iltakahvit vielä. Keitin on tuvassa."
const MITAS_NUKKUMAAN := "Nukkuun. Ylempi punkka on sun."
const MITAS_HEIPPA := "Kato lappua. Savusauna ennen kaikkea."
const MITAS_VAPAA := "Tee mitä huvittaa."
## Näytöksen 1 pakolliset vaiheet, joilla ei ole omaa Santun vihjettä (quests.gd "hint": "auto"): vaihe -> Santun neuvo (V-625).
## Luvun 3 keräys ja korjaus neuvotaan tynnyrisauna.gd santtu_rivi:llä (puuttuva tarvike).
const MITAS_VAIHE := {
	"m_niitto": "Kaisualla on nurmi niittämättä. Isäntä neuvoo koneen.",
	"m_karhous": "Kaisuan heinä pitää karhota, ennen ku se kastuu.",
	"m_paalaus": "Karhot pitää vielä paalata Kaisualla.",
	"m_latoon": "Paalit latoon Kaisualla, sitten vasta levätään.",
	"m_paalikauppa": "Raija oottaa paaleja lehmille. Kaisuan isäntä tietää.",
	"m_ketju": "Kaisualla riittää vielä hommaa. Vilja pitäis puida tai pelto kyntää.",
	"t_loylyt": "Laavun sauna on kunnossa. Eiköhän lähetä ensilöylyihin.",
}
const MITAS_LISTA := " Ja lapun hommat kans."
## Heippalappu (aamu 2, note.gd): otsikko, ruskeat kynärivit ja loppu. Allekirjoitus "– Santtu".
const HEIPPA_ALKU := ["Heippa!", "Lähin aamusta Vaalaan asioille. Tuun puolilta päivin.", "Tänään aletaan rakentaan:"]
const HEIPPA_SAUNA := "Savusauna kuntoon: kiuaskivet rannan kivikasasta, sitten kiuas, lauteet, terva ja luukku. Saa jatkaa huomenna."
const HEIPPA_LOPPU := "Ku tuun, kahon mitä on tehty."
## "Jos ehit:" -koukut: [tehty-ehto (quests.gd check), lapun rivi]. Lappuun enintään kaksi tekemätöntä.
const KOUKUT := [
	["first:kalastus|first:savustin", "Soutuvene on rannassa ja savustin kesäkeittiössä. Kala savuun, niin on iltapala."],
	["firstp:poiminta_", "Mettässä on mustikkaa ja sieniä. Kysy multa paikat."],
	["first:kauppa_auto", "Kauppa-auto käy pihatien päässä: makkaraa ja kaljaa."],
	["first:tervahauta", "Vanha tervahauta on mettässä. Merkkaan paikan karttaan, ku kysyt. Tervasta 1,5 mk litra."],
	["first:korpikalle|first:kalle_keikka", "Korpi-Kalle asuu mettässä. Se maksaa joskus kantoavusta."],
]
## Heippapäivänä klo 12: Santtu kävelee pihatien päästä kannolle.
const PALUU := "No niin, Vaalasta tultiin. Kahotaas, mitä täällä on saatu aikaan."

## Ensimmäiset löylyt Santun kanssa (cutscene.gd sauna_relax, juttu). Naururivi heiluttaa Santun ylävartaloa.
const LOYLY_JUTTU := [
	["santtu", "No. Kerro nyt, mitä oikein tapahtui?"],
	["pelaaja", "Mä tein pelin. Siinä vaimo näytti vähän... huonolta. Se löysi sen."],
	["pelaaja", "Ei se ollu ees valmis. Peli sen teki."],
	["santtu", "Hahhah haa! Voi sinua."],
	["santtu", "Ei se peli sitä tehny. Kyllä sää sen tiiät."],
]

## Kuistin iltaruoka (cutscene.gd kuisti_ilta).
const KUISTI_JUTTU := [
	["santtu", "Oma ruoka maistuu aina paremmalta."],
	["pelaaja", "Ei oo kotona maistunu näin hyvältä."],
	["santtu", "Ilta on pitkä, ja huomenna taas hommiin. Hyvä näin."],
]

## Ensimmäinen kanto-kalja (arki.gd kanto, V-231): Santtu ojentaa kaljan, kun omaa ei ole. Kupla (mokki.say), ei ääntä.
const KANTO_KALJA := "Ota tuosta yks. Vieraan kannolla ei istuta kuivin suin."

## Puhujan nimi tekstitykseen.
static func nimi(ryhma: String) -> String:
	return "Santtu" if ryhma == "santtu" else "Sinä"


## Naururivi (Santun ylävartalo heiluu).
static func nauru(teksti: String) -> bool:
	return teksti.begins_with("Hah")
