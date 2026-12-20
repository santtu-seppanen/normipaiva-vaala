extends RefCounted
## Luku 1 Arki (#161): Santun esittelykävelyn, ensimmäisten löylyjen ja kuistin iltaruoan repliikit.
## Äänet: assets/aanet/<ryhmä>/<tiiviste>.mp3 (tools/aanet/puheaani.py --ryhma santtu|pelaaja --vain ...).
## Jutut ovat [ryhmä, teksti]: ryhmä on puheääniryhmä ja kertoo puhujan ("santtu" = Santtu, "pelaaja" = sinä).

## Esittelykävely (arki.gd): kupla kohteen luona, järjestyksessä patja, sauna, huussi. Puhuu Santtu.
const ESITTELY := [
	"Tässä on sun patja. Kuistilla nukkuu ku tukki.",
	"Tuossa on savusauna. Retuperällä, mutta meidän.",
	"Ja tuossa on huussi. Paperi on naulassa.",
]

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
