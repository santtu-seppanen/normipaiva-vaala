extends RefCounted
## Tarinan tila (#157, docs/tarinarunko.md): näytös, liput ja mittarit. Omistaja on quests.gd (quests.tarina), joka
## tallentaa ja lataa tämän omaan osioonsa [tarina_tila]. Uusi mittari on yksi rivi MITTARIT-rekisteriin ja uusi lippu
## pelkkä nimi: tallennus ja lataus käyvät rekisterin ja sanakirjat läpi. Vanhassa tallennuksessa osiota ei ole
## (versio 0): käytetään oletuksia, ja quests.sync nostaa näytöksen jo käydyistä paikoista. Näytös ei koskaan laske.
## Ulkoiset arvot (velka, rikos/velka.gd) luetaan lahteet-sanakirjan kutsuttavista, niitä ei kopioida tänne.

const VERSIO := 1
const OSIO := "tarina_tila"  # [tarina] on jo main.gd:n käytössä (luku4_avaimet, taksi_paluu)

const NAYTOKSET := [
	{"n": 1, "nimi": "Paapeli", "roomalainen": "I"},
	{"n": 2, "nimi": "Vaala", "roomalainen": "II"},
	{"n": 3, "nimi": "Kajaani", "roomalainen": "III"},
]

## Mittarit: nimi -> alue, aloitusarvo ja otsikko. Kuumuus on tarinan "riski" (poliisin kiinnostus), Helena välit Helenaan.
const MITTARIT := {
	"luottamus": {"min": 0.0, "max": 100.0, "alku": 0.0, "otsikko": "Santun luottamus"},
	"kuumuus": {"min": 0.0, "max": 100.0, "alku": 0.0, "otsikko": "Kuumuus"},
	"helena": {"min": 0.0, "max": 100.0, "alku": 0.0, "otsikko": "Helena"},
}

var naytos := 1
var liput := {}  # nimi -> true
var mittarit := {}  # nimi -> float (puuttuva = aloitusarvo)
var lahteet := {}  # ulkoinen mittari -> Callable() -> float (main.gd: "velka")
var _muut := {}  # tallennuksen tuntemattomat avaimet (uudempi versio): kirjoitetaan takaisin sellaisinaan


func arvo(nimi: String) -> float:
	if lahteet.has(nimi):
		return float(lahteet[nimi].call())
	if MITTARIT.has(nimi):
		return float(mittarit.get(nimi, MITTARIT[nimi].alku))
	if nimi == "velka":
		return 0.0  # ei lähdettä (testi ilman main.gd:tä)
	if mittarit.has(nimi):
		return float(mittarit[nimi])  # uudemman version mittari
	push_error("tarina_tila: tuntematon mittari " + nimi)
	return 0.0


func aseta(nimi: String, v: float) -> void:
	if not MITTARIT.has(nimi):
		push_error("tarina_tila: tuntematon mittari " + nimi)
		return
	mittarit[nimi] = clampf(v, MITTARIT[nimi].min, MITTARIT[nimi].max)


func muuta(nimi: String, d: float) -> void:
	aseta(nimi, arvo(nimi) + d)


func lippu(n: String) -> bool:
	return liput.has(n)


func aseta_lippu(n: String, on := true) -> void:
	if on:
		liput[n] = true
	else:
		liput.erase(n)


## Näytös nousee vain ylöspäin (vanhan tallennuksen johdettu näytös, #160 mopo ja Kajaani).
func nosta_naytos(n: int) -> void:
	naytos = clampi(maxi(naytos, n), 1, NAYTOKSET.size())


## "I Paapeli"
func naytos_nimi() -> String:
	var t: Dictionary = NAYTOKSET[clampi(naytos, 1, NAYTOKSET.size()) - 1]
	return "%s %s" % [t.roomalainen, t.nimi]


func save_to(cfg: ConfigFile) -> void:
	for k in _muut:
		cfg.set_value(OSIO, k, _muut[k])
	cfg.set_value(OSIO, "versio", VERSIO)
	cfg.set_value(OSIO, "naytos", naytos)
	var l: Array = liput.keys()
	l.sort()
	cfg.set_value(OSIO, "liput", l)
	cfg.set_value(OSIO, "mittarit", mittarit.duplicate())


## false = vanha tallennus ilman tarinan tilaa (oletukset, quests.sync johtaa näytöksen).
func load_from(cfg: ConfigFile) -> bool:
	naytos = 1
	liput = {}
	mittarit = {}
	_muut = {}
	if not cfg.has_section(OSIO):
		return false
	for k in cfg.get_section_keys(OSIO):
		if not k in ["versio", "naytos", "liput", "mittarit"]:
			_muut[k] = cfg.get_value(OSIO, k)
	nosta_naytos(int(cfg.get_value(OSIO, "naytos", 1)))
	for n in cfg.get_value(OSIO, "liput", []):
		liput[String(n)] = true
	var m = cfg.get_value(OSIO, "mittarit", {})
	if m is Dictionary:
		for k in m:
			var s := String(k)
			mittarit[s] = float(m[k])
			if MITTARIT.has(s):
				mittarit[s] = clampf(mittarit[s], MITTARIT[s].min, MITTARIT[s].max)
	return true
