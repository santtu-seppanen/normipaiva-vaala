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

## Tie (#159): jokainen ansaittu markka kirjataan yhteen kolmesta laskurista (main.ansio -> kirjaa_ansio). Osuus
## (harmaa + 2 × huume) / kaikki ratkaisee tien nimen. Korpi-Kallen kantokeikka (#162, kalle_keikka.gd), Kaisuan pimeä
## heinäkeikka ja emännän raha "leskelle" (#163, kaisua.gd _pay, main.gd _emanta_vastaus) ovat harmaata.
## Puuttuvat lähteet, kun ne tulevat peliin: kirppispöydän tiskin alta `ansio(x, "harmaa")`; apteekin takaovi ja kuriirikeikka `ansio(x, "huume")`.
const TIET := ["rehellinen", "harmaa", "huume"]
const TIE_KOMMENTTI_OSUUS := 0.15  # Santun kommentti: osuus vähintään tämä ...
const TIE_KOMMENTTI_EUROT := 100.0  # ... ja ansaittu yhteensä vähintään tämä

var naytos := 1
var liput := {}  # nimi -> true
var mittarit := {}  # nimi -> float (puuttuva = aloitusarvo)
var lahteet := {}  # ulkoinen mittari -> Callable() -> float (main.gd: "velka")
var tie := {}  # rehellinen/harmaa/huume -> float (puuttuva = 0)
var syyt := {}  # mittari -> [teko, suunta 1 tai -1]: viimeisin muutos sanoin päiväkirjan etusivulle (tilanne.gd)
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


## syy = teko sankarin sanoin ("hommat tuli tehtyä"); muistiin vain, jos arvo todella muuttui.
func muuta(nimi: String, d: float, syy := "") -> void:
	var ennen := arvo(nimi)
	aseta(nimi, ennen + d)
	if syy != "" and arvo(nimi) != ennen:
		syyt[nimi] = [syy, signf(d)]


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


## false: ei kirjattu (markkaa <= 0 tai tuntematon tie). Kutsuu vain main.ansio.
func kirjaa_ansio(markkaa: float, t: String) -> bool:
	if not t in TIET:
		push_error("tarina_tila: tuntematon tie " + t)
		return false
	if markkaa <= 0.0:
		return false
	tie[t] = float(tie.get(t, 0.0)) + markkaa
	return true


func ansaittu() -> float:
	var s := 0.0
	for t in TIET:
		s += float(tie.get(t, 0.0))
	return s


func tie_osuus() -> float:
	return osuus(float(tie.get("rehellinen", 0.0)), float(tie.get("harmaa", 0.0)), float(tie.get("huume", 0.0)))


## (harmaa + 2 × huume) / kaikki; ei mitään ansaittu -> 0. Ei leikata: pelkkä huume antaa 2.
static func osuus(r: float, h: float, d: float) -> float:
	var s := r + h + d
	if s <= 0.0:
		return 0.0
	return (h + 2.0 * d) / s


## Rajat tasan kuuluvat harmaaseen (0,15 ja 0,5).
static func tien_nimi(o: float) -> String:
	if o < 0.15:
		return "puhdas"
	if o <= 0.5:
		return "harmaa"
	return "pimea"


func save_to(cfg: ConfigFile) -> void:
	for k in _muut:
		cfg.set_value(OSIO, k, _muut[k])
	cfg.set_value(OSIO, "versio", VERSIO)
	cfg.set_value(OSIO, "naytos", naytos)
	var l: Array = liput.keys()
	l.sort()
	cfg.set_value(OSIO, "liput", l)
	cfg.set_value(OSIO, "mittarit", mittarit.duplicate())
	cfg.set_value(OSIO, "tie", tie.duplicate())
	cfg.set_value(OSIO, "syyt", syyt.duplicate(true))


## false = vanha tallennus ilman tarinan tilaa (oletukset, quests.sync johtaa näytöksen).
func load_from(cfg: ConfigFile) -> bool:
	naytos = 1
	liput = {}
	mittarit = {}
	tie = {}
	syyt = {}
	_muut = {}
	if not cfg.has_section(OSIO):
		return false
	for k in cfg.get_section_keys(OSIO):
		if not k in ["versio", "naytos", "liput", "mittarit", "tie", "syyt"]:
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
	var sy = cfg.get_value(OSIO, "syyt", {})
	if sy is Dictionary:
		syyt = sy.duplicate(true)
	var ti = cfg.get_value(OSIO, "tie", {})
	if ti is Dictionary:
		for k in ti:
			tie[String(k)] = ti[k] if not String(k) in TIET else maxf(float(ti[k]), 0.0)  # uudemman version alaavain säilyy
	return true
