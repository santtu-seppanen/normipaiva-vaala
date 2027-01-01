extends Node
## Päivitystarkistus Windows-, Mac- ja Linux-versioon (#527). Hakee kanavan versio.jsonin (tools/asennus/versio.py,
## release.yml) ja kertoo, onko se uudempi kuin oma versio. Peli ei lataa eikä asenna mitään itse: "Lataa" avaa selaimen.
## Kanavat: Stable = numeroidut versiot (GitHubin "latest release"), Latest = jokainen mainin push (tagi latest).
## Versioiden järjestys on commitin aika, joten Latestista Stableen vaihtava ei saa tarjousta vanhemmasta versiosta.
## Haku ei lähetä mitään pelaajasta tai koneesta: otsakkeissa on vain pelin nimi. Virheistä jää rivi lokiin.
## Oma versio on project.godotin asetuksissa (CI kirjoittaa ne ennen vientiä). Lähdekoodista ajettaessa ja selaimessa versiota
## ei ole, eikä tarkistusta (kaytossa). Asetukset: settings.gd update_*. Näkymät: menu.gd "Päivitykset".

const JULKAISUT := "https://github.com/santtu-seppanen/normipaiva-vaala/releases/"
const KANAVAT := ["stable", "latest"]
const KANAVA_NIMET := ["Stable (numeroidut versiot)", "Latest (uusin testiversio)"]
const VALI := 24.0 * 3600.0  # automaattinen haku enintään kerran vuorokaudessa (s)
const AIKARAJA := 6.0
const KOKO_MAX := 16 * 1024
const MUUTOKSET_MAX := 300
const ALUSTAT := ["windows", "macos", "linuxbsd"]

static var osoitteet := {"stable": JULKAISUT + "latest/download/versio.json", "latest": JULKAISUT + "download/latest/versio.json"}
static var oma := _oma_versio()  # {} = ei versiota
static var ilmoitus := {}  # päävalikossa näkyvä uusi versio, kunnes pelaaja vastaa (säilyy kentän latauksen yli)
static var testi_avatut: Variant = null  # testissä taulukko: osoitteet siihen eikä selaimeen (ei Callable: staattinen lambda kaatoi pelin suljettaessa)

var _http: HTTPRequest
var _kanava := ""
var _cb := Callable()


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = AIKARAJA
	_http.body_size_limit = KOKO_MAX
	# Ei use_threads: säikeessä Godot lukee estävästi, ja aikaraja jäisi odottamaan vastaamatonta palvelinta (peli jäätyi).
	_http.request_completed.connect(_tuli)
	add_child(_http)


static func _oma_versio() -> Dictionary:
	if OS.has_feature("web"):
		return {}
	var v := {"kanava": str(ProjectSettings.get_setting("normipaiva/versio/kanava", "")),
		"numero": str(ProjectSettings.get_setting("application/config/version", "")),
		"aika": int(ProjectSettings.get_setting("normipaiva/versio/aika", 0)),
		"paivays": str(ProjectSettings.get_setting("normipaiva/versio/paivays", "")),
		"commit": str(ProjectSettings.get_setting("normipaiva/versio/commit", ""))}
	return v if v.aika > 0 and v.kanava in KANAVAT else {}


static func kaytossa() -> bool:
	return not oma.is_empty()


static func kanava() -> String:
	return KANAVAT[clampi(int(Settings.get_v("update_channel")), 0, 1)]


## Versio pelaajalle ja vikailmoitukseen: "1.1 · 27.12.2026 · 6dae369" tai "Latest · 27.12.2026 · 6dae369".
static func nimi(v: Dictionary) -> String:
	var p: PackedStringArray = str(v.paivays).split("-")
	var osat := [v.numero if v.kanava == "stable" else "Latest"]
	if p.size() == 3:
		osat.append("%d.%d.%s" % [int(p[2]), int(p[1]), p[0]])
	if v.commit != "":
		osat.append(v.commit)
	return " · ".join(PackedStringArray(osat))


static func uudempi(v: Dictionary) -> bool:
	return kaytossa() and not v.is_empty() and int(v.aika) > int(oma.aika)


## Pelaajan käyttöjärjestelmän paketti.
static func osoite(v: Dictionary) -> String:
	for a: String in ALUSTAT:
		if OS.has_feature(a):
			return str(v.paketit.get(a, ""))
	return ""


static func avaa_lataus(v: Dictionary) -> void:
	if testi_avatut is Array:
		testi_avatut.append(osoite(v))
	else:
		OS.shell_open(osoite(v))


## Selaimeen avataan vain oman sivun tai pelin GitHub-julkaisun https-osoite.
static func osoite_ok(url: String) -> bool:
	return not ".." in url and RegEx.create_from_string("^https://(github\\.com/santtu-seppanen/normipaiva-vaala/releases/"
		+ "|normipaiva\\.koskasoft\\.com/)[A-Za-z0-9._/-]*$").search(url) != null


## Haettu tai talteen jätetty versiotieto tarkistettuna, {} = ei kelpaa.
static func kelpaa(j: Variant) -> Dictionary:
	if not j is Dictionary:
		return {}
	var omat: Variant = j.get("alustat")  # alusta, jonka paketti jäi vanhaksi (tools/asennus/ilman_macia.sh)
	for a: String in ALUSTAT:
		if omat is Dictionary and OS.has_feature(a) and omat.get(a) is Dictionary:
			j = j.merged(omat[a], true)
	var v := {}
	for k: String in ["kanava", "numero", "paivays", "commit", "muutokset"]:
		if not j.get(k, "") is String:
			return {}
		v[k] = j.get(k, "")
	var aika: Variant = j.get("aika")
	if not (aika is int or aika is float) or not is_finite(aika) or aika <= 0 or aika > 1 << 40 or not j.get("paketit") is Dictionary:
		return {}
	v.aika = int(aika)
	for r: Array in [["numero", "^\\d{1,4}(\\.\\d{1,4}){1,3}$"], ["paivays", "^\\d{4}-\\d{2}-\\d{2}$"], ["commit", "^[0-9a-f]{0,40}$"]]:
		if RegEx.create_from_string(r[1]).search(v[r[0]]) == null:
			return {}
	if not v.kanava in KANAVAT:
		return {}
	v.muutokset = RegEx.create_from_string("[\\x00-\\x1f\\x7f]+").sub(v.muutokset, " ", true).strip_edges().left(MUUTOKSET_MAX)
	v.paketit = {}
	for a: String in ALUSTAT:
		var url: Variant = j.paketit.get(a, "")
		if url is String and osoite_ok(url):
			v.paketit[a] = url
	return v if osoite(v) != "" else {}


static func lue(tavut: PackedByteArray) -> Dictionary:
	var json := JSON.new()  # parse_string tulostaisi viallisesta tiedostosta virheen
	return kelpaa(json.data) if json.parse(tavut.get_string_from_utf8()) == OK else {}


## Onko automaattisen haun aika (lupa annettu ja edellisestä vuorokausi)? Taaksepäin siirretty kello ei estä hakua.
static func aika_tarkistaa() -> bool:
	return kaytossa() and Settings.get_v("update_auto") \
		and absf(Time.get_unix_time_from_system() - float(Settings.get_v("update_last"))) >= VALI


## Muistettavat asiat ilman Settings.set_v:tä: se ottaisi samalla kaikki asetukset (ikkuna, äänet) uudelleen käyttöön.
static func muista(arvot: Dictionary) -> void:
	for k: String in arvot:
		Settings.values[k] = arvot[k]
	Settings.save()


## Hakee valitun kanavan version. cb(tila, v): "uusi" (v = versio), "sama", "tyhja" (kanavalla ei ole vielä julkaisua) tai
## "virhe". Uusi haku korvaa kesken olevan, eikä sen cb:tä kutsuta.
func tarkista(cb: Callable) -> void:
	_http.cancel_request()
	_cb = cb
	_kanava = kanava()
	var virhe := _http.request(osoitteet[_kanava], PackedStringArray(["User-Agent: Normipaiva", "Accept: application/json"]))
	if virhe != OK:
		_valmis("virhe", {}, "pyyntö ei lähtenyt (%d)" % virhe)


func _tuli(tulos: int, koodi: int, _otsakkeet: PackedStringArray, runko: PackedByteArray) -> void:
	if tulos != HTTPRequest.RESULT_SUCCESS or koodi != 200:
		_valmis("virhe", {}, "haku ei onnistunut (tulos %d, HTTP %d)" % [tulos, koodi])
		return
	var v := lue(runko)
	if v.is_empty():
		_valmis("virhe", {}, "versio.json ei kelpaa")
	elif v.kanava != _kanava:  # ennen ensimmäistä numeroitua versiota GitHubin "latest release" on Latest-kanavan
		_valmis("tyhja", {}, "kanavalla %s ei ole julkaisua" % _kanava)
	else:
		_valmis("uusi" if uudempi(v) else "sama", v, "%s: %s" % [_kanava, nimi(v)])


func _valmis(tila: String, v: Dictionary, loki: String) -> void:
	print("PÄIVITYS %s, %s" % [tila, loki])
	muista({"update_last": Time.get_unix_time_from_system()})
	var cb := _cb
	_cb = Callable()
	if cb.is_valid():
		cb.call(tila, v)
