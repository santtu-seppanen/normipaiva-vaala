extends RefCounted
## Sulkeisjärjestyksen asennot ja liikkeet yhdelle hahmolle. Lähde: Sulkeisjärjestysopas 2016 (Pääesikunta, koulutusosasto),
## luku 2 "Sulkeisjärjestys jalan". Toteutettu oppaan sanallisista ohjeista (docs/sulkeisjarjestys.md):
##   asento (2.1): kantapäät yhdessä, jalkaterät 60° toisistaan, polvet ja käsivarret suorina, kädet nyrkissä rystyset
##     sivulle ja keskisormi reiden keskikohdalla, pää pystyssä;
##   lepo (2.2): vasen jalka jalkaterän verran sivulle, paino molemmilla jaloilla, kädet vapaasti sivuilla;
##   käännökset (2.3): käännöksen puoleisen jalan kantapäällä ja toisen päkiällä (vaihe 1), sitten jalka viereen (vaihe 2);
##     täyskäännös aina vasempaan;
##   tahtimarssi (2.9): lähtö vasemmalla jalalla, 117 askelta minuutissa, edessä käyvä käsi kyynärvarsi vaakasuorassa nyrkki
##     navan kohdalla, takana käyvä käsi suorana sivulle takaviistoon nyrkki vyötärön korkeudella; pysäytys: vasemmalla vielä
##     askel ja oikea jalka viereen asentoon.
## Käyttö: const Sulkeis := preload("res://scripts/sulkeis.gd")
##   var s := Sulkeis.new(hahmo)   # hahmo: Looks.make, katsoo -Z:aan, +X = oikea
##   s.lepo(true)                  # heti; ilman argumenttia siirtymä (SIIRTYMA s)
##   s.paivita(delta)              # joka ruutu: siirtymät, käännöksen jalkatyö, marssin kädet ja eteneminen
## Seistessä pohjana on animaatio A_TPose (symmetrinen ja suora: Idle on rento haara-asento, jossa vartalo on kiertynyt),
## jalat ja kädet asetetaan IK:lla ja pinnat sovitetaan paistetusta verkosta (kannat yhteen, nyrkki reiden pintaan).
## Käännös ja marssi siirtävät hahmoa itse (position, rotation.y): käännös kiertää kantapään ympäri, marssi etenee
## animaation askeleen mukaan (jalat eivät luista).

const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Nivelet := preload("res://scripts/nivelet.gd")

const POHJA := "A_TPose"
const MARSSI := "Walk_Formal"
const VARVAS := deg_to_rad(30.0)  # jalkaterä ulospäin: 60° toisistaan
const KANTA_RAKO := 0.006  # saappaiden kantojen väli (m): "kantapäät yhdessä"
const KASI_RAKO := 0.003  # nyrkin ja reiden pinnan väli (m)
const KOUKKU := [1.4, 1.55, 0.95]  # nyrkki: sormien tyvi-, keski- ja kärkinivelen koukistus (rad)
const LOYSA := 0.35  # levon käsi: osuus nyrkin koukistuksesta ("kädet vapaasti sivuilla")
const SIIRTYMA := 0.14  # asennon ja levon vaihto (s): jalka viedään "terävästi"
const KAANNOS_T := [0.32, 0.24]  # käännös: vaihe 1 (käännös kantapäällä), vaihe 2 (jalka viereen), s
const TAYS_T := [0.5, 0.26]
const KANTA_NOSTO := deg_to_rad(50.0)  # päkiällä kääntyvän jalan kantapään suurin nousu (lasketaan: jalka pysyy suorana)
const SUORA := 0.9985  # suoran jalan lonkan ja nilkan väli jalan mitasta (polvi n. 6°)
const KASI_SUORA := 0.9975  # suoran käsivarren olkapään ja ranteen väli käsivarren mitasta (kyynärpää n. 8°)
const LEPO_KASI := 0.985  # levossa käsivarsi on rento (kyynärpää n. 20°)
const LEPO_RAKO := 0.012  # levossa käsi on irti reidestä (m)
const NYRKKI_R := 0.04  # nyrkin säde (m, mittakaavassa 1): marssin etunyrkin väli vatsaan
const NYTK_KULMA := deg_to_rad(11.0)  # nytkähdyksessä ylävartalo käy näin paljon edessä
const LAHTO_NOSTO := 0.05  # lähtöaskeleen jalan nosto (m)
const LAHTO_OJENNUS := deg_to_rad(22.0)  # lähtöaskeleessa nilkka ojennetaan (varpaat alas) askeleen ajaksi
const ETU_RAKO := 0.03  # marssin etunyrkin väli vatsan pintaan (m)
const HIHA_PAINUMA := 0.005  # marssin etukäden hiha saa painua takin pintaan tämän verran (m)
const KV_R := [0.05, 0.036]  # kyynärvarren säde kyynärpään ja ranteen kohdalla (m): väli vartaloon
const SORMET := ["thumb", "index", "middle", "ring", "pinky"]
const TAHTI := 1.95  # askelta sekunnissa (opas: 114–120 minuutissa)
## Walk_Formal (Liiketyyli.KAVELY: vasen jalka osuu maahan vaiheessa 0, heilahtava jalka ohittaa tukijalan 0,27 myöhemmin):
## marssi alkaa kohdasta, jossa vasen jalka on ohittamassa oikeaa, joten ensimmäinen askel on vasen ja lyhyt (lähtöaskel).
const MARS_ALKU := 0.77
## Tukijalan matka askelta kohden mittakaavassa 1 (mitattu: nilkka -0,259 … 0,375 m puolessa kierroksessa mittakaavalla
## 0,98). Oppaan täysi askel on n. 80 cm: animaation askel on lyhyempi, ja eteneminen seuraa animaatiota.
const MARS_ASKEL := 0.647
const TAKA_KULMA := deg_to_rad(50.0)  # takana käyvän suoran käden kulma pystystä (nyrkki vyötärön korkeudelle)
const TAKA_SIVU := deg_to_rad(18.0)  # suunta sivulta takaviistoon

## SULKEIS_LOKI-ympäristömuuttuja: sovituksen mitat tulostetaan (saappaan mitat, ranteiden paikat, marssin etukäsi).
static var loki := OS.has_environment("SULKEIS_LOKI")
## Sovituksen tulokset vartalon muodon mukaan (profile_key, kengät, vaatteet): saman mittaiset sotilaat mitataan kerran.
static var _valimuisti := {}

var ch: Node3D
var tila := ""  # "", "asento", "lepo", "kaannos", "mars", "seis" (pysähtymisaskel)
var kadet := "lr"  # ohjattavat kädet ("lr", "l", "r", ""): esim. lipunkantajan oikea käsi on tangossa
var aani := false  # pelaajan hahmo: kantapäiden kopsahdus käännöksen ja pysähdyksen lopussa
var paa := true  # pää pystyyn (kaulan ohitus)
var matka := 0.0  # marssittu matka (m) viimeisestä mars()-kutsusta
var vasen_n := 0  # vasemman jalan maahanosumat viimeisestä mars()-kutsusta
var oikea_n := 0  # oikean jalan maahanosumat (SEIS-käskyn toimeenpano-osa annetaan oikean jalan osuessa maahan)
var askel := 0.0  # marssin askelpituus (m); 0 = hahmon oma (animaation askel mittakaavassa). Osastossa kaikilla sama.
var vaihe := 0.0  # marssin vaihe 0..1 (0 = vasen jalka osuu maahan, 0,5 = oikea)
var kaannos_u := 0.0  # käännöksen eteneminen: 0..1 vaihe 1 (käännös), 1..2 vaihe 2 (jalka viereen)

var _valmis := false
var _k := 1.0  # mallin mittakaava
var _tb := Basis()  # luuranko -> hahmon avaruus (kierto)
var _j := {}  # jalkaterät: {lr: {f0, asento, kanta, pohja, pk}} ja "pituus", "z0"
var _kasi := {}  # {lr: {a: ranne lonkasta asennossa, l: levossa, l1, l2}}
var _sormet := {}  # {lr: [nyrkki, löysä]} (luu -> Quaternion)
var _vatsa := 0.0  # vatsan etupinta lantion luusta (z), kyynärpään korkeudella
var _y0 := 0.0  # mallin korkeus (kengänpohja) seistessä
var _wl := 0.0  # 0 = asento, 1 = lepo
var _kaula := 0.0
var _katse := 0.0  # pään kääntö (rad, + = vasemmalle)
var _kn := {}  # käännös
var _ss := {}  # pysähtymisaskel
var _mw := 0.0  # marssin käsien paino (0 = asennon kädet)
var _seis := false
var _vaihe_ed := 0.0
var _lahto := {}  # lähtöaskel ja sitä seuraava askel (jalat IK:lla, kunnes animaatio vie)
var _nytk := 0.0  # nytkähdystä jäljellä (s)
var _nytk_kesto := 0.45
var _nytk_anim := false  # nytkähdys on animaatio (muuten ylävartalon ohitus)
var _lapimenot_ennen := true


func _init(hahmo: Node3D, opts := {}) -> void:
	ch = hahmo
	kadet = String(opts.get("kadet", "lr"))
	aani = bool(opts.get("aani", false))
	paa = bool(opts.get("paa", true))
	askel = float(opts.get("askel", 0.0))


# --- Käskyt -----------------------------------------------------------------------------------------------------------

## ASENTO (2.1). heti = ilman siirtymää (kohtauksen alku).
func asento(heti := false) -> void:
	_seiso("asento", heti)


## LEPO (2.2).
func lepo(heti := false) -> void:
	_seiso("lepo", heti)


## KÄÄNNÖS OIKEAAN – PÄIN (-PI / 2), VASEMPAAN (PI / 2) tai TÄYSKÄÄNNÖS VASEMPAAN (PI) (2.3). Hahmo kääntyy asennossa.
func kaannos(kulma: float) -> void:
	if tila == "kaannos":
		_kaannos_loppuun()
	if tila != "asento":
		_seiso("asento", true)
	var vasen := kulma > 0.0
	var napa_lr := "_l" if vasen else "_r"  # kääntyy tämän jalan kantapäällä
	var vapaa := "_r" if vasen else "_l"  # ja tämän päkiällä
	var napa: Vector3 = ch.transform * _kanta_keski(napa_lr)
	var tays := absf(kulma) > PI * 0.75
	_kn = {"kulma": kulma, "t": 0.0, "T": TAYS_T if tays else KAANNOS_T, "napa": napa, "p0": ch.position, "yaw0": ch.rotation.y, "vapaa": vapaa,
		"pk": ch.transform * _paikia(vapaa), "loppu": Vector3.ZERO}
	kaannos_u = 0.0
	tila = "kaannos"
	if loki:
		print("SULKEIS %s käännös %.0f°: napa %s (hahmossa %s), paikka %s, suunta %.1f°, vapaan jalan päkiä %s" % [ch.name, rad_to_deg(kulma),
			napa.snapped(Vector3.ONE * 0.001), _kanta_keski(napa_lr).snapped(Vector3.ONE * 0.001), ch.position.snapped(Vector3.ONE * 0.001),
			rad_to_deg(ch.rotation.y), _paikia(vapaa).snapped(Vector3.ONE * 0.001)])


## TAHDISSA – MARS (2.9): lähtöaskel vasemmalla jalalla (noin jalkaterän mittainen, polvi ja nilkka ojennettuina, kädet
## temmataan ääriasentoihin), sen jälkeen täysimittaiset askeleet.
func mars() -> void:
	_valmistele()
	if tila == "mars":
		return
	if tila != "asento" or _wl > 0.0:
		_seiso("asento", true)
	tila = "mars"
	matka = 0.0
	vasen_n = 0
	oikea_n = 0
	vaihe = 0.0
	_vaihe_ed = 0.0
	_mw = 0.0
	_wl = 0.0
	_seis = false
	# Lähtöaskel: vartalo siirtyy puoli askelta (paino jalkojen väliin, molemmat jalat suorina) ja vasen jalka astuu
	# jalkaterän mitan oikean eteen kohtaan, jossa se on marssin animaatiossa samassa vaiheessa (f0): animaatio jatkaa siitä.
	var d: float = float(_j.pituus) * 0.5
	var zl: float = (_j["_l"].asento as Vector3).z + d - float(_j.pituus)
	var f0 := _vaihe_kohdassa(zl)
	var t := _taulu("_l", f0)
	# Vasen jalka laskeutuu pohja maassa (asennon nilkan korkeus); animaation omaan korkeuteen siirrytään seuraavalla askeleella.
	_lahto = {"t": 0.0, "osa": 0, "p0": ch.position, "d": d, "f0": f0, "vl": Vector3((t[0] as Vector3).x, (_j["_l"].asento as Vector3).y, zl), "ol": t[1]}


## OSASTO – SEIS (2.9): marssi jatkuu seuraavaan vasemman jalan askeleeseen, sitten oikea jalka viereen ja asento.
func seis() -> void:
	if tila == "mars":
		_seis = true


## Katseen kääntö (rad, + = vasemmalle): ojennus ja "KATSE OIKEAAN – PÄIN" (2.4, 2.13). 0 = eteen.
func katse(kulma: float) -> void:
	_katse = kulma


## Nytkähdys seistessä (ennakoitu liike): ylävartalo käy nopeasti edessä ja palaa, jalat ja kädet pysyvät paikoillaan.
## anim: sen sijaan soi hetken annettu animaatio (esim. tönäisy), raajat pysyvät silti IK:lla paikoillaan.
func nytkahda(anim := "", kesto := 0.45) -> void:
	if not tila in ["asento", "lepo"]:
		return
	_nytk = kesto
	_nytk_kesto = kesto
	_nytk_anim = anim != ""
	if _nytk_anim:
		ch.restart(anim, 0.08)


func liikkeessa() -> bool:
	return tila in ["kaannos", "mars", "seis"] or (tila == "asento" and _wl > 0.0) or (tila == "lepo" and _wl < 1.0)


## Kaikki ohjaus pois: animaatio saa jalat ja kädet takaisin.
func vapauta() -> void:
	if tila == "kaannos":
		_kaannos_loppuun()
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("leg" + lr)
		ch.set_override("thigh" + lr, Vector3.UP, 0.0)
		if lr.substr(1) in kadet:
			ch.clear_ik_chain("arm" + lr)
			ch.clear_grip(lr)
	ch.set_override("neck_01", Vector3.RIGHT, 0.0)
	ch.set_override("Head", Vector3.UP, 0.0)
	ch.set_override("spine_02", Vector3.RIGHT, 0.0)
	ch.model.position.x = 0.0
	_lahto = {}
	_nytk = 0.0
	if _valmis:
		ch.model.position.y = _y0
		ch.lapimenot = _lapimenot_ennen
	tila = ""


## Joka ruutu.
func paivita(delta: float) -> void:
	match tila:
		"asento", "lepo":
			if _nytk > 0.0:
				_nytk = maxf(0.0, _nytk - delta)
				if not _nytk_anim:
					ch.set_override("spine_02", Vector3.RIGHT, -NYTK_KULMA * sin(PI * (1.0 - _nytk / _nytk_kesto)))
			elif ch.current() != POHJA:
				ch.play(POHJA, 0.15)
			var ed := _wl
			_wl = move_toward(_wl, 1.0 if tila == "lepo" else 0.0, delta / SIIRTYMA)
			_aseta_jalat(_wl)
			_aseta_kadet_seisten(_wl)
			if aani and ed != _wl and (_wl == 0.0 or _wl == 1.0):
				Sfx.play("step_hard", -6.0)
		"kaannos":
			_kaanny(delta)
		"mars":
			_marssi(delta)
		"seis":
			_pysahdy(delta)
	if tila != "" and paa and (_nytk <= 0.0 or not _nytk_anim):
		_paa(delta)


# --- Seisominen ------------------------------------------------------------------------------------------------------

func _seiso(uusi: String, heti: bool) -> void:
	_valmistele()
	if tila == "kaannos":
		_kaannos_loppuun()
	if tila in ["mars", "seis"]:
		heti = true
	_lahto = {}
	if ch.current() != POHJA:
		ch.play(POHJA, 0.0 if heti else 0.15)
	tila = uusi
	if heti:
		_wl = 1.0 if uusi == "lepo" else 0.0
		_aseta_jalat(_wl)
		_aseta_kadet_seisten(_wl)
		ch.refresh_pose()


## Jalat: w = 0 asento, 1 lepo. Levossa vasen jalka on jalkaterän mitan sivulla ja vartalo jalkojen puolivälissä (paino
## tasan): mallia siirretään puolet matkasta ja lasketaan sen verran, että molemmat pohjat pysyvät maassa.
func _aseta_jalat(w: float) -> void:
	var siirto: float = float(_j.pituus) * w
	ch.model.position.x = -0.5 * siirto
	var nosto := Vector3(0, float(_j.get("lepo_y", 0.0)) * w, 0)
	var vasen: Vector3 = (_j["_l"].asento as Vector3) + Vector3(-siirto, 0, 0) + nosto
	var oikea: Vector3 = (_j["_r"].asento as Vector3) + nosto
	_korkeus({"_l": vasen, "_r": oikea})
	_jalka_ik("_l", vasen + Vector3(0, sin(PI * w) * 0.025, 0), Basis(Vector3.UP, VARVAS))
	_jalka_ik("_r", oikea, Basis(Vector3.UP, -VARVAS))


## Mallin korkeus niin, että annetut nilkat (hahmon avaruudessa) ovat lonkista SUORA * jalan mitan päässä: polvet suorina,
## mutta eivät yliojennettuina, ja molemmat pohjat maassa (kauempana oleva jalka määrää).
func _korkeus(nilkat: Dictionary) -> void:
	ch.model.position.y += _korkeus_dy(nilkat)


func _korkeus_dy(nilkat: Dictionary) -> float:
	var dy := INF
	for lr: String in nilkat:
		var lonkka: Vector3 = ch.bone_position("thigh" + lr)
		var n: Vector3 = nilkat[lr]
		var pit: float = float(_j.jalka) * SUORA
		var vaaka := Vector2(lonkka.x - n.x, lonkka.z - n.z).length_squared()
		dy = minf(dy, n.y + sqrt(maxf(pit * pit - vaaka, 0.01)) - lonkka.y)
	return dy if dy < INF else 0.0


## Jalkaterä: nilkka kohteeseen ja jalkaterän kierto litteästä perusasennosta (varpaat -Z), hahmon avaruudessa.
## Jalka: nilkka kohteeseen ja jalkaterä asentoon kierto (hahmon avaruudessa, litteästä perusasennosta). Jalkaterä
## käännetään ulos koko jalalla lonkasta (reiden ohitus pystyakselin ympäri painolla lonkka_w), ei nilkasta: ihmisellä
## kääntö tulee lonkasta, ja saappaan kanta on painotettu sääreen, joten pelkkä nilkan kierto jättäisi kannan osoittamaan
## suoraan taakse.
func _jalka_ik(lr: String, nilkka: Vector3, kierto: Basis, lonkka_w := 1.0) -> void:
	var e := kierto * Vector3(0, 0, -1)
	ch.set_override("thigh" + lr, Vector3.UP, atan2(-e.x, -e.z) * lonkka_w)
	var polvi := nilkka + Vector3(0, 0.45, 0) + kierto * Vector3(0, 0, -0.6)
	ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka, polvi)
	ch.set_ik_orient("leg" + lr, kierto * (_j[lr].f0 as Basis), 1.0)


## Kädet seistessä: asennossa suorat käsivarret ja nyrkki reiden sivussa, levossa löysä käsi hieman irti reidestä.
func _aseta_kadet_seisten(w: float) -> void:
	for lr: String in ["_l", "_r"]:
		if not lr.substr(1) in kadet:
			continue
		var sd := 1.0 if lr == "_r" else -1.0
		var d: Dictionary = _kasi[lr]
		var lonkka: Vector3 = ch.bone_position("thigh" + lr)
		var ranne: Vector3 = lonkka + (d.a as Vector3).lerp(d.l as Vector3, w)
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		_kasi_ik(lr, ranne, olka + Vector3(sd * 0.25, -0.3, 0.6), _kammen_seisten(lr, (ranne - olka).normalized(), w))
		_sormet_w(lr, w)


## Käden asento seistessä: sormet käsivarren jatkeena ja kämmen reiteen päin (rystyset sivulle); levossa (w = 1) käsi
## kääntyy hieman eteen ja kämmen viistosti taakse, kuten rennosti roikkuva käsi.
func _kammen_seisten(lr: String, suunta: Vector3, w: float) -> Basis:
	var sd := 1.0 if lr == "_r" else -1.0
	var sormet := suunta.lerp((suunta + Vector3(0, 0, -0.14)).normalized(), w)
	var sisaan := Vector3(-sd, 0, 0).lerp(Vector3(-sd, 0, 0.3).normalized(), w)
	return Pose.palm_basis(ch, lr, sormet, sisaan)


func _kasi_ik(lr: String, ranne: Vector3, kyynar: Vector3, kammen: Basis) -> void:
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, kyynar)
	ch.set_ik_orient("arm" + lr, kammen, 1.0)


## Sormet: w = 0 nyrkki, 1 löysä käsi. Ote asetetaan vain, kun paino muuttuu (nivelrajat lasketaan set_grip:ssä).
func _sormet_w(lr: String, w: float) -> void:
	var s: Array = _sormet[lr]
	if s.is_empty() or (s.size() > 2 and is_equal_approx(float(s[2]), w)):
		return
	var rots := {}
	var a: Dictionary = s[0]
	var b: Dictionary = s[1]
	for i: int in a:
		rots[i] = (a[i] as Quaternion).slerp(b[i] as Quaternion, w)
	ch.set_grip(lr, rots)
	s.resize(3)
	s[2] = w


## Pää pystyyn ("pää on pystyssä, leuka hieman taaksepäin vedettynä"): animaatioiden ja lepoasennon etukeno korjataan
## kaulan ohituksella pään luun mitatusta kallistuksesta. Katseen kääntö pään ohituksella.
func _paa(delta: float) -> void:
	var ylos: Vector3 = ch.bone_delta("Head") * Vector3.UP
	_kaula = clampf(_kaula + atan2(-ylos.z, ylos.y) * minf(1.0, delta * 10.0), -0.3, 0.6)
	ch.set_override("neck_01", Vector3.RIGHT, _kaula)
	ch.set_override("Head", Vector3.UP, _katse)


# --- Käännös ---------------------------------------------------------------------------------------------------------

func _kaanny(delta: float) -> void:
	var T: Array = _kn.T
	_kn.t = float(_kn.t) + delta
	var t: float = _kn.t
	var kulma: float = _kn.kulma
	var u := smoothstep(0.0, 1.0, clampf(t / float(T[0]), 0.0, 1.0))
	kaannos_u = clampf(t / float(T[0]), 0.0, 1.0) + clampf((t - float(T[0])) / float(T[1]), 0.0, 1.0)
	var dk := kulma * u
	var napa: Vector3 = _kn.napa
	ch.rotation.y = float(_kn.yaw0) + dk
	ch.position = napa + Basis(Vector3.UP, dk) * ((_kn.p0 as Vector3) - napa)
	var vapaa: String = _kn.vapaa
	var tuki := "_l" if vapaa == "_r" else "_r"
	var sd := 1.0 if vapaa == "_r" else -1.0
	_jalka_ik(tuki, _j[tuki].asento, Basis(Vector3.UP, sd * VARVAS))
	_korkeus({tuki: _j[tuki].asento})
	var yaw := Basis(Vector3.UP, -sd * VARVAS)
	var kohde: Vector3 = _j[vapaa].asento
	if t < float(T[0]):
		# Vaihe 1: vapaa jalka pysyy päkiällään paikallaan, kantapää nousee. Päkiän paikka hahmon avaruudessa, pidetään
		# oman puolen puolella ja jalan ulottuvilla (täyskäännöksessä päkiä laahaa mukana).
		var pk: Vector3 = ch.transform.affine_inverse() * (_kn.pk as Vector3)
		var oma: Vector3 = kohde + yaw * (_j[vapaa].pk as Vector3)
		pk.x = sd * maxf(sd * pk.x, 0.03)  # ei keskilinjan yli (täyskäännös)
		pk.y = oma.y
		var ero := pk - oma
		if ero.length() > 0.34:
			pk = oma + ero.normalized() * 0.34
		# Kantapää nousee sen verran, että jalka pysyy suorana (polvea koukistamatta): puolitushaku nousukulmalle.
		var lonkka: Vector3 = ch.bone_position("thigh" + vapaa)
		var pit: float = float(_j.jalka) * SUORA
		var lo := 0.0
		var hi := KANTA_NOSTO
		for i in 10:
			var mid := (lo + hi) * 0.5
			var n2 := pk - (yaw * Basis(Vector3.RIGHT, -mid)) * (_j[vapaa].pk as Vector3)
			if lonkka.distance_to(n2) > pit:
				lo = mid
			else:
				hi = mid
		var rot := yaw * Basis(Vector3.RIGHT, -hi)
		var nilkka := pk - rot * (_j[vapaa].pk as Vector3)
		_kn.loppu = nilkka
		_kn.nosto = hi
		_jalka_ik(vapaa, nilkka, rot)
	else:
		# Vaihe 2: vapaa jalka viedään polvea koukistamatta tukijalan viereen.
		var v := smoothstep(0.0, 1.0, clampf((t - float(T[0])) / float(T[1]), 0.0, 1.0))
		var nilkka := (_kn.loppu as Vector3).lerp(kohde, v) + Vector3(0, sin(PI * v) * 0.015, 0)
		_jalka_ik(vapaa, nilkka, yaw * Basis(Vector3.RIGHT, -float(_kn.get("nosto", 0.0)) * (1.0 - v)))
		if t >= float(T[0]) + float(T[1]):
			_kaannos_loppuun()
			if aani:
				Sfx.play("step_hard", -6.0, 1.1)
			return
	_aseta_kadet_seisten(0.0)


func _kaannos_loppuun() -> void:
	if _kn.is_empty():
		return
	var kulma: float = _kn.kulma
	var napa: Vector3 = _kn.napa
	ch.rotation.y = float(_kn.yaw0) + kulma
	ch.position = napa + Basis(Vector3.UP, kulma) * ((_kn.p0 as Vector3) - napa)
	_kn = {}
	tila = "asento"
	_wl = 0.0
	_aseta_jalat(0.0)
	_aseta_kadet_seisten(0.0)


## Kannan keskikohta ja päkiän maakosketus hahmon avaruudessa asennossa.
func _kanta_keski(lr: String) -> Vector3:
	var sd := 1.0 if lr == "_r" else -1.0
	return (_j[lr].asento as Vector3) + Basis(Vector3.UP, -sd * VARVAS) * (_j[lr].kanta as Vector3)


func _paikia(lr: String) -> Vector3:
	var sd := 1.0 if lr == "_r" else -1.0
	return (_j[lr].asento as Vector3) + Basis(Vector3.UP, -sd * VARVAS) * (_j[lr].pk as Vector3)


# --- Marssi ----------------------------------------------------------------------------------------------------------

func _marssi(delta: float) -> void:
	if not _lahto.is_empty():
		_lahtoaskel(delta)
		return
	var pit: float = ch.anim_length(MARSSI)
	if ch.current() != MARSSI:
		ch.play(MARSSI, 0.12, pit * TAHTI / 2.0)
		ch.anim.seek(vaihe * pit, true)
	var v := _askel() * TAHTI
	var y := ch.rotation.y
	ch.position += Vector3(-sin(y), 0, -cos(y)) * v * delta
	matka += v * delta
	vaihe = fposmod(ch.anim.current_animation_position / pit, 1.0)
	# Animaatio etenee vielä tämän ruudun verran ennen piirtoa (AnimationPlayer käsitellään tämän jälkeen): korkeus
	# lasketaan piirrettävälle vaiheelle, muuten pohja käy ruudun myöhässä (60 fps: jopa 5 mm).
	ch.model.position.y = _mars_korkeus(vaihe + delta * TAHTI * 0.5)
	_mw = move_toward(_mw, 1.0, delta / 0.12)
	if _vaihe_ed < 0.5 and vaihe >= 0.5:
		oikea_n += 1
	if vaihe < _vaihe_ed - 0.5:  # kierros vaihtui: vasen jalka osui maahan
		vasen_n += 1
		if _seis:
			_aloita_seis()
			_vaihe_ed = vaihe
			return
	_vaihe_ed = vaihe
	_aseta_kadet_marssi(cos(TAU * vaihe), _mw)


## Lähtöaskel (osa 0) ja sitä seuraava ensimmäinen täysi askel (osa 1). Osa 0: seisonta-animaatio, oikea jalka paikallaan,
## vasen astuu eteen ja kädet temmataan ääriasentoihin. Osa 1: marssin animaatio vaiheesta f0 hidastettuna niin, että askel
## kestää tahdin verran (lyhyempi askel samassa ajassa); oikea jalka siirtyy paikaltaan animaation heilahdukseen ja vasen
## pysyy maassa paikallaan, kunnes animaatioiden ristihäivytys ja mallin korkeus ovat tasaantuneet.
func _lahtoaskel(delta: float) -> void:
	var la: Dictionary = _lahto
	la.t = float(la.t) + delta
	var y := ch.rotation.y
	var eteen := Vector3(-sin(y), 0, -cos(y))
	var pit: float = ch.anim_length(MARSSI)
	var a_l: Vector3 = _j["_l"].asento
	var a_r: Vector3 = _j["_r"].asento
	if int(la.osa) == 0:
		var u := clampf(float(la.t) * TAHTI, 0.0, 1.0)
		var e := smoothstep(0.0, 1.0, u)
		var d: float = la.d
		ch.position = (la.p0 as Vector3) + eteen * d * e
		matka = d * e
		var el := smoothstep(0.0, 0.85, u)
		var kohde: Vector3 = la.vl
		var maa := Vector3(lerpf(a_l.x, kohde.x, el), lerpf(a_l.y, kohde.y, el), a_l.z + d * e - (a_l.z + d - kohde.z) * el)
		var oikea := a_r + Vector3(0, 0, d * e)
		var q0 := Basis(Vector3.UP, VARVAS).get_rotation_quaternion()
		var rot := Basis(q0.slerp((la.ol as Basis).get_rotation_quaternion(), el)) * Basis(Vector3.RIGHT, -sin(PI * el) * LAHTO_OJENNUS)
		_korkeus({"_l": maa, "_r": oikea})
		_jalka_ik("_l", maa + Vector3(0, sin(PI * el) * LAHTO_NOSTO, 0), rot)
		_jalka_ik("_r", oikea, Basis(Vector3.UP, -VARVAS))
		# Kädet temmataan ääriasentoihin samaa rataa kuin marssin heilahduksessa (riippuvasta asennosta eteen ja taakse).
		_aseta_kadet_marssi(smoothstep(0.0, 0.6, u), smoothstep(0.0, 0.15, u))
		if u >= 1.0:
			la.osa = 1
			vasen_n = 1
			la.wl = ch.transform * kohde
			la.wr = ch.transform * oikea
			la.y0 = ch.model.position.y
			la.kerroin = (0.5 - float(la.f0)) / 0.5
			ch.play(MARSSI, 0.12, pit * TAHTI / 2.0 * float(la.kerroin))
			ch.anim.seek(float(la.f0) * pit, true)
			ch.model.position.y = la.y0  # play asetti animaation oman korkeuden: siihen siirrytään askeleen aikana
			vaihe = la.f0
			if aani:
				Sfx.play("step_hard", -6.0)
		return
	var f: float = la.kerroin
	var v := _askel() * TAHTI * f
	ch.position += eteen * v * delta
	matka += v * delta
	vaihe = fposmod(ch.anim.current_animation_position / pit, 1.0)
	var f0: float = la.f0
	var sb := 1.0 if (vaihe >= 0.5 or vaihe < f0 - 0.02) else clampf((vaihe - f0) / (0.5 - f0), 0.0, 1.0)
	ch.model.position.y = lerpf(float(la.y0), _mars_korkeus(vaihe), smoothstep(0.0, 0.5, sb))
	var inv := ch.transform.affine_inverse()
	var kl := smoothstep(0.25, 0.6, sb)
	var kr := smoothstep(0.0, 0.6, sb)
	for lr: String in ["_l", "_r"]:
		var k := kl if lr == "_l" else kr
		if k >= 1.0:
			ch.clear_ik_chain("leg" + lr)
			ch.set_override("thigh" + lr, Vector3.UP, 0.0)
			continue
		var t := _taulu(lr, minf(vaihe, 0.5))
		var maassa: Vector3 = inv * (la["w" + lr.substr(1)] as Vector3)
		var q0 := ((la.ol as Basis) if lr == "_l" else Basis(Vector3.UP, -VARVAS)).get_rotation_quaternion()
		_jalka_ik(lr, maassa.lerp(t[0], k), Basis(q0.slerp((t[1] as Basis).get_rotation_quaternion(), k)), 1.0 - k)
	_aseta_kadet_marssi(cos(PI * sb), 1.0)
	_mw = 1.0
	if sb >= 1.0:
		for lr: String in ["_l", "_r"]:
			ch.clear_ik_chain("leg" + lr)
			ch.set_override("thigh" + lr, Vector3.UP, 0.0)
		ch.play(MARSSI, 0.1, pit * TAHTI / 2.0)
		ch.model.position.y = _mars_korkeus(vaihe)
		_lahto = {}
		_vaihe_ed = vaihe
		oikea_n += 1


## Askelpituus (m): osaston yhteinen (askel) tai hahmon oma.
func _askel() -> float:
	return askel if askel > 0.0 else MARS_ASKEL * _k


## Mallin korkeus marssin vaiheessa v: animaation oma korkeus miinus saappaiden alin kohta siinä vaiheessa, jolloin tukijalan
## pohja on maassa koko askeleen (animaatiossa pohja leijuu keskitukivaiheessa pari senttiä).
func _mars_korkeus(v: float) -> float:
	var dy: PackedFloat32Array = _j.mars_dy
	var x := fposmod(v, 1.0) * float(dy.size() - 1)
	var i := mini(int(x), dy.size() - 2)
	return float(_j.mars_y) - lerpf(dy[i], dy[i + 1], x - i)


## Marssin animaation nilkan paikka (hahmon avaruus) ja jalkaterän asento (kierto litteästä perusasennosta) vaiheessa 0..0,5.
func _taulu(lr: String, v: float) -> Array:
	var tab: Array = _j.tab[lr]
	var x := clampf(v, 0.0, 0.5) * 2.0 * float(tab.size() - 1)
	var i := mini(int(x), tab.size() - 2)
	var a: Array = tab[i]
	var b: Array = tab[i + 1]
	return [(a[0] as Vector3).lerp(b[0], x - i), Basis((a[1] as Basis).get_rotation_quaternion().slerp((b[1] as Basis).get_rotation_quaternion(), x - i))]


## Vaihe (0..0,5), jossa marssin animaation vasen tukijalka on hahmon avaruudessa kohdassa z (edestä taakse kulkiessaan).
func _vaihe_kohdassa(z: float) -> float:
	var tab: Array = _j.tab["_l"]
	for i in tab.size() - 1:
		var z0: float = (tab[i][0] as Vector3).z
		var z1: float = (tab[i + 1][0] as Vector3).z
		if z >= z0 and z <= z1 and z1 > z0:
			return (i + (z - z0) / (z1 - z0)) * 0.5 / float(tab.size() - 1)
	return 0.0


## Marssin kädet: a = oikean käden vaihe (+1 edessä, -1 takana), vasen päinvastoin. w = paino asennon käsistä.
func _aseta_kadet_marssi(a: float, w: float) -> void:
	for lr: String in ["_l", "_r"]:
		if not lr.substr(1) in kadet:
			continue
		var sd := 1.0 if lr == "_r" else -1.0
		var ak := a if lr == "_r" else -a
		var d: Dictionary = _kasi[lr]
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		var l1: float = d.l1
		var l2: float = d.l2
		# Ohituskohta: käsi riippuu suorana asennon ranteen suuntaan (reiden sivuun sovitettu paikka seuraa lonkkaa).
		var alas := ((ch.bone_position("thigh" + lr) as Vector3) + (d.a as Vector3) - olka).normalized()
		var ranne: Vector3
		var kyynar: Vector3
		var sormet: Vector3
		var sisaan: Vector3
		if ak >= 0.0:
			# Eteen: kyynärpää ja ranne kulkevat riippuvasta asennosta ääriasentoon (_etukasi: kyynärvarsi vaakasuorassa,
			# nyrkki navan kohdalla vartalon edessä, kyynärvarsi vatsan pinnan ulkopuolella), kyynärvarsi ensin eteen ja
			# sitten vartalon eteen.
			# Ääriasennossa kyynärvarsi osoittaa nyrkin paikkaan vatsan edessä (lantion suhteen: marssiessa hartiat kiertyvät
			# ja nojaavat lantioon nähden, eikä olkapäästä mitattu suunta pitäisi nyrkkiä vatsan edessä).
			var e1: Vector3 = d.etu_e
			var e := olka + alas.slerp(e1.normalized(), ak) * l1
			var lantio: Vector3 = ch.bone_position("pelvis")
			var e1p := olka + e1
			var kv1: Vector3 = (Vector3(lantio.x, e1p.y, lantio.z + float(d.etu_f)) - e1p).normalized()
			var eteen := Vector3(sd * 0.12, -0.6, -0.79).normalized()
			var kv := alas.slerp(eteen, ak).slerp(eteen.slerp(kv1, ak), ak)
			ranne = e + kv * l2
			var matka2 := (ranne - olka).length()
			if matka2 > (l1 + l2) * KASI_SUORA:
				ranne = olka + (ranne - olka) / matka2 * (l1 + l2) * KASI_SUORA
			kyynar = e + (e - (olka + ranne) * 0.5).normalized() * 0.3 if ak > 0.05 else olka + Vector3(sd * 0.2, -0.3, 0.6)
			sormet = kv
			sisaan = Vector3(-sd, 0, 0).slerp(d.etu_n, ak)
		else:
			# Taakse: suora käsi sivulle takaviistoon, nyrkki vyötärön korkeudelle, rystyset yläviistoon ulos.
			var k := -ak
			var taka := Vector3(sd * sin(TAKA_KULMA) * cos(TAKA_SIVU), -cos(TAKA_KULMA), sin(TAKA_KULMA) * sin(TAKA_SIVU))
			var suunta := alas.slerp(taka, k)
			ranne = olka + suunta * (l1 + l2) * KASI_SUORA
			kyynar = olka + Vector3(sd * 0.2, -0.3, 0.6)
			sormet = suunta
			sisaan = Vector3(-sd, 0, 0).slerp(Vector3(-sd * 0.6, -0.8, 0).normalized(), k)
		if w < 1.0:
			var lonkka: Vector3 = ch.bone_position("thigh" + lr)
			var seis: Vector3 = lonkka + (d.a as Vector3)
			sormet = (seis - olka).normalized().slerp(sormet, w)
			sisaan = Vector3(-sd, 0, 0).slerp(sisaan, w)
			ranne = seis.lerp(ranne, w)
		_kasi_ik(lr, ranne, kyynar, Pose.palm_basis(ch, lr, sormet, sisaan))
		_sormet_w(lr, 0.0)


## Pysähtymisaskel: vasen jalka on juuri osunut maahan edessä. Vartalo jatkaa sen päälle, vasen pysyy paikallaan ja oikea
## tuodaan takaa viereen; animaatio vaihtuu seisontaan.
func _aloita_seis() -> void:
	var sk: Skeleton3D = ch.skeleton
	var d := {}
	for lr: String in ["_l", "_r"]:
		d[lr] = ch.bone_position("foot" + lr)
		d["o" + lr] = (_tb * sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis.orthonormalized()) * (_j[lr].f0 as Basis).inverse()
	var vasen: Vector3 = d["_l"]
	d.dz = maxf(0.0, (_j["_l"].asento as Vector3).z - vasen.z)
	d.dx = vasen.x - (_j["_l"].asento as Vector3).x  # vartalo siirtyy sivusuunnassa vasemman jalan viereen
	d.t = 0.0
	d.p0 = ch.position
	d.a = cos(TAU * vaihe)
	_ss = d
	_seis = false
	tila = "seis"
	ch.play(POHJA, 0.3 / TAHTI)


func _pysahdy(delta: float) -> void:
	var T := 1.0 / TAHTI
	_ss.t = float(_ss.t) + delta
	var u := clampf(float(_ss.t) / T, 0.0, 1.0)
	var e := 1.0 - (1.0 - u) * (1.0 - u)  # eteneminen hidastuu
	var s := smoothstep(0.0, 1.0, u)
	var dz: float = _ss.dz
	var y := ch.rotation.y
	var ed: Vector3 = ch.position
	var dx: float = _ss.dx
	ch.position = (_ss.p0 as Vector3) + Vector3(-sin(y), 0, -cos(y)) * dz * e + Vector3(cos(y), 0, -sin(y)) * dx * e
	matka += dz * e - float(_ss.get("kuljettu", 0.0))
	_ss.kuljettu = dz * e
	for lr: String in ["_l", "_r"]:
		var sd := 1.0 if lr == "_r" else -1.0
		var alku: Vector3 = (_ss[lr] as Vector3) + Vector3(-dx * e, 0, dz * e)  # maassa paikallaan, kun vartalo etenee
		var kohde: Vector3 = _j[lr].asento
		var p: Vector3
		if lr == "_l":
			p = Vector3(alku.x, lerpf(alku.y, kohde.y, s), alku.z)
		else:
			p = alku.lerp(kohde, s) + Vector3(0, sin(PI * s) * 0.05, 0)
		var q0 := (_ss["o" + lr] as Basis).get_rotation_quaternion()
		_jalka_ik(lr, p, Basis(q0.slerp(Basis(Vector3.UP, -sd * VARVAS).get_rotation_quaternion(), s)), s)
	ch.model.position.y += _korkeus_dy({"_l": _j["_l"].asento}) * clampf(delta * 14.0 * s, 0.0, 1.0)
	_aseta_kadet_marssi(float(_ss.a) * (1.0 - s), 1.0 - s)
	if u >= 1.0:
		_ss = {}
		tila = "asento"
		_wl = 0.0
		_aseta_jalat(0.0)
		_aseta_kadet_seisten(0.0)
		if aani:
			Sfx.play("step_hard", -5.0)


# --- Mittaus ja sovitus --------------------------------------------------------------------------------------------

## Kerran hahmoa kohti: saappaan mitat, käden pinta nyrkissä ja löysänä sekä reiden ja vartalon pinta paistetusta verkosta
## (Pose.limb_points, vaatteiden pöyhennys mukana), ja niistä asennon nilkkojen ja ranteiden paikat ja marssin etukäden
## ääriasento. Jalat asetetaan ensin seisonta-asentoon ja pinnat mitataan siinä asennossa, jossa niitä käytetään.
## Kehon yleinen läpimenokorjaus (Lapimenot) kytketään pois: se käyttää karkeita kappaleita ja ruutujen välistä muistia ja
## siirtäisi tässä pintaan sovitettuja käsiä ja jalkoja (kädet eri paikkoihin vasemmalla ja oikealla).
func _valmistele() -> void:
	if _valmis:
		return
	_valmis = true
	var t0 := Time.get_ticks_msec()
	var sk: Skeleton3D = ch.skeleton
	_lapimenot_ennen = ch.lapimenot
	ch.lapimenot = false
	ch.play(POHJA, 0.0)
	_y0 = ch.model.position.y
	ch.model.position.x = 0.0
	var tc: Transform3D = ch.model.transform * sk.transform
	_tb = tc.basis.orthonormalized()
	_k = tc.basis.get_scale().y
	var kasiluut: Array = []
	var jalkaluut: Array = []
	for lr: String in ["_l", "_r"]:
		kasiluut.append("hand" + lr)
		for f: String in SORMET:
			for n: String in ["01", "02", "03"]:
				kasiluut.append("%s_%s%s" % [f, n, lr])
		jalkaluut.append_array(["calf" + lr, "foot" + lr, "ball" + lr])
		_sormet[lr] = []
		if lr.substr(1) in kadet:
			var ny := nyrkki(ch, lr)
			if not ny.is_empty():
				_sormet[lr] = [ny, Ote.osittain(ch, ny, LOYSA, 0.2)]
				ch.set_grip(lr, _sormet[lr][1])
	var avain := "%s|%s|%s" % [str(ch.get("profile_key")), str(ch.get("body_shape")), kadet]
	for mi in sk.get_children():
		if mi is MeshInstance3D and (mi as MeshInstance3D).visible:
			avain += "|" + String(mi.name)
	if _valimuisti.has(avain):
		var vm: Dictionary = _valimuisti[avain]
		_j = (vm.j as Dictionary).duplicate(true)
		_kasi = (vm.kasi as Dictionary).duplicate(true)
		for lr: String in ["_l", "_r"]:
			if not (_sormet[lr] as Array).is_empty():
				ch.set_grip(lr, _sormet[lr][0])
		return
	# 1. Löysä käsi (lepo), 2. nyrkki ja saapas perusasennossa: käden pisteet käden luun avaruuteen.
	ch.refresh_pose()
	var g := _pinta(kasiluut, false)
	var loysa := {"_l": _kaden_avaruuteen("_l", g.kasi_l), "_r": _kaden_avaruuteen("_r", g.kasi_r)}
	for lr: String in ["_l", "_r"]:
		if not (_sormet[lr] as Array).is_empty():
			ch.set_grip(lr, _sormet[lr][0])
	ch.refresh_pose()
	g = _pinta(kasiluut + jalkaluut, false)
	var nyrkit := {"_l": _kaden_avaruuteen("_l", g.kasi_l), "_r": _kaden_avaruuteen("_r", g.kasi_r)}
	_mittaa_jalat(g)
	# 3. Asento: jalat paikoilleen, kantojen väli ja pohjan korkeus tarkennetaan pinnasta, ja ranteet reiden pintaan.
	var vartalo: Array = jalkaluut + ["pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"]
	var ga := _tarkenna_jalat(vartalo)
	for lr: String in ["_l", "_r"]:
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		var l1 := olka.distance_to(ch.bone_position("lowerarm" + lr))
		var l2: float = (ch.bone_position("lowerarm" + lr) as Vector3).distance_to(ch.bone_position("hand" + lr))
		_kasi[lr] = {"l1": l1, "l2": l2}
		_kasi[lr].a = _sovita_ranne(lr, nyrkit[lr], ga, false)
		var rystynen: float = (ch.bone_position("hand" + lr) as Vector3).distance_to(ch.bone_position("middle_01" + lr))
		(_kasi[lr] as Dictionary).merge(_etukasi(lr, ga.runko, olka, l1, l2, rystynen))
	# 4. Lepo: vasen jalka sivulla.
	_aseta_jalat(1.0)
	ch.refresh_pose()
	var gl := _pinta(vartalo, true)
	var alin := _pohjan_alin(gl)
	if alin < INF:
		_j.lepo_y = -alin  # haara-asennossa sääret kallistuvat ja kannan alin kohta siirtyy
	for lr: String in ["_l", "_r"]:
		_kasi[lr].l = _sovita_ranne(lr, loysa[lr], gl, true)
	# 5. Marssin animaation jalkojen radat askeleen ajalta (vaihe 0..0,5) lähtöaskelta varten.
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("leg" + lr)
		ch.set_override("thigh" + lr, Vector3.UP, 0.0)
	ch.model.position.x = 0.0
	ch.play(MARSSI, 0.0)
	_j.mars_y = ch.model.position.y
	var pit: float = ch.anim_length(MARSSI)
	var tab := {"_l": [], "_r": []}
	# Saappaiden alin kohta vaiheittain koko kierrokselta (65 näytettä; askeleet eivät ole tarkkoja peilikuvia): marssissa
	# malli lasketaan sen verran, jolloin tukijalan pohja on maassa. Jalkojen radat joka toisesta näytteestä vaiheeseen 0,5.
	var dy := PackedFloat32Array()
	var tm: Transform3D = ch.model.transform * sk.transform
	for i in 65:
		ch.anim.seek(fposmod(i / 64.0, 1.0) * pit, true)
		ch.refresh_pose()
		var alin2 := INF
		for lr: String in ["_l", "_r"]:
			for luu: String in ["calf", "ball"]:
				var tl: Transform3D = tm * sk.get_bone_global_pose(sk.find_bone(luu + lr))
				for p: Vector3 in (_j[lr]["pohja_" + luu] as PackedVector3Array):
					alin2 = minf(alin2, (tl * p).y)
		dy.append(alin2 if alin2 < INF else 0.0)
		if i <= 32 and i % 2 == 0:
			for lr: String in ["_l", "_r"]:
				var gi := sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis.orthonormalized()
				(tab[lr] as Array).append([(ch.bone_position("foot" + lr) as Vector3) - Vector3(0, dy[i], 0), (_tb * gi) * (_j[lr].f0 as Basis).inverse()])
	_j.tab = tab
	_j.mars_dy = dy
	ch.play(POHJA, 0.0)
	_aseta_jalat(0.0)
	if not (ga.jalka_l as PackedVector3Array).is_empty():  # ilman näyttöä mittoja ei ole: ei talleteta arvioita
		_valimuisti[avain] = {"j": _j.duplicate(true), "kasi": _kasi.duplicate(true)}
	if loki:
		print("SULKEIS %s sovitus %d ms, levon pohja %.1f mm, marssin vasen nilkka vaiheessa 0: %s, 0,25: %s, 0,5: %s, oikea 0: %s, 0,25: %s, pohjan korjaus %s mm" % [ch.name,
			Time.get_ticks_msec() - t0, alin * 1000.0, (tab["_l"][0][0] as Vector3).snapped(Vector3.ONE * 0.001), (tab["_l"][8][0] as Vector3).snapped(Vector3.ONE * 0.001),
			(tab["_l"][16][0] as Vector3).snapped(Vector3.ONE * 0.001), (tab["_r"][0][0] as Vector3).snapped(Vector3.ONE * 0.001), (tab["_r"][8][0] as Vector3).snapped(Vector3.ONE * 0.001),
			Array(dy).map(func(x: float) -> int: return roundi(x * 1000.0))])


## Saappaiden alin kohta (hahmon avaruudessa) pinnasta g: kärjet ja nilkan alapuoliset säären pisteet (kanta).
func _pohjan_alin(g: Dictionary) -> float:
	var alin := INF
	for lr: String in ["_l", "_r"]:
		var ny: float = (ch.bone_position("foot" + lr) as Vector3).y
		for p: Vector3 in (g["jalka" + lr] as PackedVector3Array):
			alin = minf(alin, p.y)
		for p: Vector3 in (g["saari" + lr] as PackedVector3Array):
			if p.y < ny:
				alin = minf(alin, p.y)
	return alin


## Pinnan pisteet (hahmon avaruudessa, nykyisessä asennossa) ryhmiteltynä pääluun mukaan: jalka (jalkaterä ja päkiä; päkiän
## pisteet myös ryhmässä pk), saari, reisi, kasi (käsi ja sormet) puolittain ja runko (lantio ja selkä).
func _pinta(luut: Array, paita: bool) -> Dictionary:
	# Ryhmät tavallisina taulukoina: sanakirjasta haettu pakattu taulukko on kopio, eikä append muuttaisi alkuperäistä.
	var ryhma := {"jalka_l": [], "jalka_r": [], "pk_l": [], "pk_r": [], "saari_l": [], "saari_r": [], "kasi_l": [], "kasi_r": [], "reisi_l": [],
		"reisi_r": [], "runko": []}
	var painot: Array = []
	var pts := Pose.limb_points(ch, ch, luut, 1, painot, null, paita)
	for i in pts.size():
		var wd: Dictionary = painot[i]
		var paras := ""
		var pw := 0.0
		for bn: String in wd:
			if float(wd[bn]) > pw:
				pw = float(wd[bn])
				paras = bn
		var lr := paras.right(2)
		var avain := "runko"
		if paras.begins_with("foot") or paras.begins_with("ball"):
			avain = "jalka" + lr
		elif paras.begins_with("calf"):
			avain = "saari" + lr
		elif paras.begins_with("thigh"):
			avain = "reisi" + lr
		elif not paras in ["pelvis", "spine_01", "spine_02", "spine_03"]:
			avain = "kasi" + lr
		(ryhma[avain] as Array).append(pts[i])
		if paras.begins_with("ball"):
			(ryhma["pk" + lr] as Array).append(pts[i])
	for avain: String in ryhma:
		ryhma[avain] = PackedVector3Array(ryhma[avain] as Array)
	return ryhma


func _kaden_avaruuteen(lr: String, pts: PackedVector3Array) -> PackedVector3Array:
	var sk: Skeleton3D = ch.skeleton
	var tc: Transform3D = ch.model.transform * sk.transform
	var inv := (tc * sk.get_bone_global_pose(sk.find_bone("hand" + lr))).affine_inverse()
	var out := PackedVector3Array()
	for p in pts:
		out.append(inv * p)
	return out


## Saappaan mitat perusasennosta litteässä kehyksessä (nilkka origossa, varpaat -Z, pohja vaakasuorassa). Saappaan kärki on
## painotettu päkiän luuhun ja kanta sääreen (nilkan alapuoliset säären pisteet), jalkaterän luuhun vain muutama piste.
func _mittaa_jalat(g: Dictionary) -> void:
	var sk: Skeleton3D = ch.skeleton
	var tc: Transform3D = ch.model.transform * sk.transform
	var z0 := 0.0
	var pituus := 0.0
	var korkeus := 0.0
	for lr: String in ["_l", "_r"]:
		var sd := 1.0 if lr == "_r" else -1.0
		var i := sk.find_bone("foot" + lr)
		var a0: Vector3 = tc * sk.get_bone_global_rest(i).origin
		var b0: Vector3 = tc * sk.get_bone_global_rest(sk.find_bone("ball" + lr)).origin
		var th0 := atan2(-(b0.x - a0.x), -(b0.z - a0.z))  # varpaiden suunta levossa (kierto Y:n ympäri -Z:sta)
		var litt := Basis(Vector3.UP, -th0)
		var f0: Basis = litt * (_tb * sk.get_bone_global_rest(i).basis.orthonormalized())
		# Luiden nykyinen kierto levosta puretaan pois: kärki jalkaterän ja kanta säären mukana.
		var nyt: Vector3 = ch.bone_position("foot" + lr)
		var pj: Basis = litt * (ch.bone_delta("foot" + lr) as Basis).orthonormalized().inverse()
		var ps: Basis = litt * (ch.bone_delta("calf" + lr) as Basis).orthonormalized().inverse()
		var q := PackedVector3Array()
		for p: Vector3 in (g["jalka" + lr] as PackedVector3Array):
			q.append(pj * (p - nyt))
		for p: Vector3 in (g["saari" + lr] as PackedVector3Array):
			var v := ps * (p - nyt)
			if v.y < 0.0:
				q.append(v)
		var zmax := 0.065 * _k
		var zmin := -0.215 * _k
		var ymin := -a0.y
		if q.is_empty():  # ilman näyttöä verkkoa ei paisteta: saappaan mitat arviona
			for x: float in [-0.045, 0.045]:
				for z: float in [zmax, zmax - 0.07]:
					q.append(Vector3(x * _k, ymin, z))
		else:
			zmax = -INF
			zmin = INF
			ymin = INF
			for p in q:
				zmax = maxf(zmax, p.z)
				zmin = minf(zmin, p.z)
				ymin = minf(ymin, p.y)
		# Kannan sisäreuna käännetyssä asennossa ja kannan pohjan keskikohta (käännöksen napa).
		var rot := Basis(Vector3.UP, -sd * VARVAS)
		var reuna := INF
		var kanta := Vector3.ZERO
		var kn := 0
		for p in q:
			if p.z > 0.0:
				reuna = minf(reuna, sd * (rot * p).x)
			if p.z > zmax - 0.06 * _k and p.y < ymin + 0.02 * _k:
				kanta += p
				kn += 1
		kanta = kanta / kn if kn > 0 else Vector3(0, ymin, zmax - 0.035 * _k)
		z0 += nyt.z * 0.5
		pituus = maxf(pituus, zmax - zmin)
		korkeus += -ymin * 0.5
		var pk: Vector3 = litt * (b0 - a0)
		_j[lr] = {"f0": f0, "asento": Vector3(sd * (KANTA_RAKO * 0.5 - reuna), 0, 0), "kanta": Vector3(kanta.x, ymin, kanta.z), "pk": Vector3(pk.x, ymin, pk.z)}
		# Pohjan alimmat pisteet (3 cm:n kaista) pääluunsa avaruudessa: kanta säären ja kärki päkiän luussa. Niistä lasketaan
		# marssin animaation pohjan korkeus vaiheittain ilman uutta pinnan laskentaa.
		for os: Array in [["calf", g["saari" + lr]], ["ball", g["pk" + lr]]]:
			var inv := (tc * sk.get_bone_global_pose(sk.find_bone(String(os[0]) + lr))).affine_inverse()
			var raja: float = nyt.y + ymin + 0.03 * _k
			var kaikki := PackedVector3Array()
			for p: Vector3 in (os[1] as PackedVector3Array):
				if p.y < raja:
					kaikki.append(inv * p)
			var harva := PackedVector3Array()
			var vali := maxi(1, kaikki.size() / 120)
			for k2 in range(0, kaikki.size(), vali):
				harva.append(kaikki[k2])
			_j[lr]["pohja_" + String(os[0])] = harva
		if loki:
			print("SULKEIS %s saapas %s: pisteitä %d, pohja y %.3f, kanta z %.3f, kärki z %.3f, kannan sisäreuna %.3f, lepokierto %.1f°, kannan keski %s (%d), päkiä %s" % [
				ch.name, lr, q.size(), ymin, zmax, zmin, reuna, rad_to_deg(th0), kanta.snapped(Vector3.ONE * 0.001), kn, pk.snapped(Vector3.ONE * 0.001)])
	# Vasen ja oikea peilikuvina: sama nilkan korkeus ja etäisyys keskilinjasta.
	var x := ((_j["_r"].asento as Vector3).x - (_j["_l"].asento as Vector3).x) * 0.5
	for lr: String in ["_l", "_r"]:
		_j[lr].asento = Vector3(x if lr == "_r" else -x, korkeus, z0)
	_j.pituus = pituus
	_j.jalka = (ch.bone_position("thigh_l") as Vector3).distance_to(ch.bone_position("calf_l")) + (ch.bone_position("calf_l") as Vector3).distance_to(ch.bone_position("foot_l"))


## Asettaa jalat asentoon ja tarkentaa nilkkojen paikat todellisesta pinnasta: kantojen väli KANTA_RAKO ja pohjan alin
## kohta maassa. (Kanta seuraa säärtä, jonka kallistus muuttuu, kun jalat tuodaan yhteen.) Palauttaa pinnan asennossa.
func _tarkenna_jalat(luut: Array) -> Dictionary:
	var g := {}
	for kierros in 3:
		_aseta_jalat(0.0)
		ch.refresh_pose()
		g = _pinta(luut, true)
		if (g.jalka_l as PackedVector3Array).is_empty():
			break
		var sis := [INF, INF]
		var alin := INF
		for k in 2:
			var lr: String = ["_l", "_r"][k]
			var sd := 1.0 if lr == "_r" else -1.0
			var ny: float = (ch.bone_position("foot" + lr) as Vector3).y
			for p: Vector3 in (g["jalka" + lr] as PackedVector3Array):
				alin = minf(alin, p.y)
				sis[k] = minf(sis[k], sd * p.x)
			for p: Vector3 in (g["saari" + lr] as PackedVector3Array):
				if p.y < ny:
					alin = minf(alin, p.y)
					sis[k] = minf(sis[k], sd * p.x)
		var dx := (KANTA_RAKO - (float(sis[0]) + float(sis[1]))) * 0.5
		if loki:
			print("SULKEIS %s jalat kierros %d: kantojen väli %.1f mm (vasen %.1f, oikea %.1f keskilinjasta), pohjan alin kohta %.1f mm, nilkat %s" % [ch.name, kierros,
				(float(sis[0]) + float(sis[1])) * 1000.0, float(sis[0]) * 1000.0, float(sis[1]) * 1000.0, alin * 1000.0, (_j["_r"].asento as Vector3).snapped(Vector3.ONE * 0.001)])
		if kierros == 2 or (absf(dx) < 0.0005 and absf(alin) < 0.0005):
			break
		for lr: String in ["_l", "_r"]:
			_j[lr].asento = (_j[lr].asento as Vector3) + Vector3(dx if lr == "_r" else -dx, -alin, 0)
	return g


## Ranteen paikka lonkan luusta asennossa (nyrkki) tai levossa (löysä käsi): käsivarsi suorana olkapäästä, keskisormi reiden
## sivun keskikohdalla ja käden pinta KASI_RAKO:n (levossa LEPO_RAKO:n) päässä reiden ja lantion pinnasta. kasi = käden
## pisteet käden luun avaruudessa, g = pinta siinä asennossa, jossa jalat ovat.
func _sovita_ranne(lr: String, kasi: PackedVector3Array, g: Dictionary, lepo: bool) -> Vector3:
	var sd := 1.0 if lr == "_r" else -1.0
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var lonkka: Vector3 = ch.bone_position("thigh" + lr)
	var lantio: Vector3 = ch.bone_position("pelvis")
	var skaala: float = (ch.model.transform * (ch.skeleton as Skeleton3D).transform).basis.get_scale().y
	var ruudut := {}  # (y, z) 2 cm ruutuina -> pinnan uloin x tällä puolella
	for p: Vector3 in (g["reisi" + lr] as PackedVector3Array):
		_ruutuun(ruudut, p, sd)
	for p: Vector3 in (g.runko as PackedVector3Array):
		if sd * (p.x - lantio.x) > 0.04:
			_ruutuun(ruudut, p, sd)
	var pit: float = (float(_kasi[lr].l1) + float(_kasi[lr].l2)) * (LEPO_KASI if lepo else KASI_SUORA)
	var tavoite := LEPO_RAKO if lepo else KASI_RAKO
	var x := sd * lonkka.x + 0.12 * _k
	var w := Vector3.ZERO
	var rako := INF
	for kierros in 8:
		# Suora käsivarsi: ranne pallon pinnalla olkapäästä, z reiden sivun keskikohdalla nyrkin korkeudella.
		var y := olka.y - pit
		var z := lonkka.z
		for k2 in 3:
			z = _sivun_keski(ruudut, y - 0.07 * _k, lonkka.z) - (0.02 if lepo else 0.0)
			y = olka.y - sqrt(maxf(pit * pit - pow(x - sd * olka.x, 2.0) - pow(z - olka.z, 2.0), 0.01))
		w = Vector3(sd * x, y, z)
		if kasi.is_empty() or ruudut.is_empty():
			break
		var uusi: Basis = _kammen_seisten(lr, (w - olka).normalized(), 1.0 if lepo else 0.0)
		rako = INF
		for p in kasi:
			var q := w + uusi * (p * skaala)
			var pinta := -INF
			var ky := roundi(q.y / 0.02)
			var kz := roundi(q.z / 0.02)
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					pinta = maxf(pinta, float(ruudut.get(Vector2i(ky + dy, kz + dz), -INF)))
			if pinta > -INF:
				rako = minf(rako, sd * q.x - pinta)
		if rako == INF:
			break
		x += tavoite - rako
		if absf(tavoite - rako) < 0.0005:
			break
	if loki:
		print("SULKEIS %s käsi %s %s: ranne %s (lonkasta %s), rako %.1f mm, käden pisteitä %d, pinnan ruutuja %d" % [ch.name, lr,
			"lepo" if lepo else "asento", w.snapped(Vector3.ONE * 0.001), (w - lonkka).snapped(Vector3.ONE * 0.001), rako * 1000.0, kasi.size(), ruudut.size()])
	return w - lonkka


## Vartalon sivun keskikohta (z) korkeudella y: pinnan ruutujen etu- ja takareunan puoliväli (housun sivusauman kohta).
static func _sivun_keski(ruudut: Dictionary, y: float, oletus: float) -> float:
	var ky := roundi(y / 0.02)
	var z0 := INF
	var z1 := -INF
	for k: Vector2i in ruudut:
		if absi(k.x - ky) <= 1:
			z0 = minf(z0, k.y * 0.02)
			z1 = maxf(z1, k.y * 0.02)
	return (z0 + z1) * 0.5 if z0 < INF else oletus


## Marssin edessä käyvän käden ääriasento (2.9): kyynärvarsi vaakasuorassa ja nyrkki navan kohdalla vartalon edessä.
## Nyrkin keskikohta on keskilinjalla ETU_RAKO:n päässä vatsan pinnasta ja kyynärpää siitä kyynärvarren ja nyrkin mitan
## päässä. Kyynärpää haetaan niin läheltä kylkeä kuin kyynärvarsi mahtuu vatsan ohi (ääriviiva kyynärpään korkeudelta,
## 72 sektorin uloin piste; hiha saa painua takkiin HIHA_PAINUMA:n verran): olkavarsi loittonee sivulle vain sen verran.
## Jos mikään kulma ei kelpaa (iso vatsa), nyrkkiä siirretään eteenpäin. Olkavarsi jää lähes pystyyn, joten nyrkki on niin
## alhaalla kuin vaakasuora kyynärvarsi sallii. Palauttaa olkapäästä mitatut etu_e (kyynärpää) ja etu_r (ranne) sekä
## kämmenen suunnan etu_n.
func _etukasi(lr: String, runko: PackedVector3Array, olka: Vector3, l1: float, l2: float, nyrkki_pit: float) -> Dictionary:
	var sd := 1.0 if lr == "_r" else -1.0
	var lantio: Vector3 = ch.bone_position("pelvis")
	var r2 := l2 + nyrkki_pit
	var sx := sd * (olka.x - lantio.x)
	var y0 := olka.y - l1 * 0.93
	var vyo: Array[Vector2] = []
	var kz := 0.0
	for p in runko:
		if absf(p.y - y0) < 0.08:
			vyo.append(Vector2(sd * (p.x - lantio.x), p.z))
			kz += p.z
	# Ilman näyttöä (ei pintaa): kyynärpää 10 cm sivulle olkapään kohdalle.
	var ex := sx + 0.10 * _k
	var ez := olka.z
	var fz := ez - sqrt(maxf(r2 * r2 - ex * ex, 0.0))
	var etu0 := 0.0
	var siirto := 0.0
	var kulma := -1.0
	if vyo.size() >= 20:
		var kp := Vector2(0.0, kz / vyo.size())
		var ulko := PackedFloat32Array()
		ulko.resize(72)
		ulko.fill(0.0)
		for q in vyo:
			var d := q - kp
			var k := int(fposmod(d.angle(), TAU) / TAU * 72.0) % 72
			ulko[k] = maxf(ulko[k], d.length())
		for k in 72:
			if ulko[k] == 0.0:
				ulko[k] = maxf(ulko[(k + 71) % 72], ulko[(k + 1) % 72])
		var hull: Array[Vector2] = []
		for k in 72:
			hull.append(kp + Vector2.from_angle((k + 0.5) / 72.0 * TAU) * ulko[k])
		etu0 = kp.y - maxf(ulko[53], ulko[54])  # suoraan eteen (-Z)
		var loytyi := false
		for askel in 16:
			siirto = askel * 0.012
			var f2 := Vector2(0.0, etu0 - NYRKKI_R * _k - ETU_RAKO - siirto)
			for ti in range(24, -1, -1):
				var th := deg_to_rad(ti * 2.5)  # 0 = kyynärvarsi vartalon etupinnan suuntainen, suurempi = kyynärpää taaempana
				var e2 := f2 + Vector2(cos(th), sin(th)) * r2
				if Vector2(e2.x - sx, e2.y - olka.z).length() > l1 * 0.55 or e2.y > olka.z + 0.08 * _k:
					continue
				var ok := true
				for i in 6:
					var t := i * 0.17
					if _valys(e2.lerp(f2, t), kp, ulko, hull) < lerpf(KV_R[0], KV_R[1], t) * _k - HIHA_PAINUMA:
						ok = false
						break
				if ok:
					ex = e2.x
					ez = e2.y
					fz = f2.y
					kulma = ti * 2.5
					loytyi = true
					break
			if loytyi:
				break
	var vaaka := Vector2(ex - sx, ez - olka.z)
	var e := olka + Vector3(sd * vaaka.x, -sqrt(maxf(l1 * l1 - vaaka.length_squared(), 0.0)), vaaka.y)
	var f := Vector3(lantio.x, e.y, fz)
	var kv := (f - e).normalized()
	if loki:
		print("SULKEIS %s etukäsi %s: kyynärpää olkapäästä %s (pystystä %.0f°), nyrkki %s, vatsan pinta z %.3f, kyynärvarren kulma %.1f°, nyrkkiä siirretty eteen %.0f mm" % [
			ch.name, lr, (e - olka).snapped(Vector3.ONE * 0.001), rad_to_deg((e - olka).angle_to(Vector3.DOWN)), f.snapped(Vector3.ONE * 0.001), etu0, kulma, siirto * 1000.0])
	return {"etu_e": e - olka, "etu_r": e + kv * l2 - olka, "etu_n": (Vector3.UP.cross(kv) * sd).normalized(), "etu_f": fz - lantio.z}


## Pisteen q etäisyys vartalon ääriviivasta (kp = keskipiste, ulko = sektorien säteet, hull = ääriviivan pisteet):
## ulkopuolella positiivinen, sisällä negatiivinen.
static func _valys(q: Vector2, kp: Vector2, ulko: PackedFloat32Array, hull: Array[Vector2]) -> float:
	var d := q - kp
	var k := int(fposmod(d.angle(), TAU) / TAU * 72.0) % 72
	if d.length() < ulko[k]:
		return d.length() - ulko[k]
	var dmin := INF
	for h in hull:
		dmin = minf(dmin, h.distance_squared_to(q))
	return sqrt(dmin)


static func _ruutuun(ruudut: Dictionary, p: Vector3, sd: float) -> void:
	var k := Vector2i(roundi(p.y / 0.02), roundi(p.z / 0.02))
	ruudut[k] = maxf(float(ruudut.get(k, -INF)), sd * p.x)


## Nyrkki: sormet koukkuun kämmentä vasten ja peukalo etusormen sivua vasten (2.1). Palauttaa sormien paikalliset kierrot
## (luu -> Quaternion) Character.set_grip:lle. Rakenne kuten Ote.pinch: ketjut käden luun lepoavaruudessa.
static func nyrkki(c: Node3D, lr: String) -> Dictionary:
	var sk: Skeleton3D = c.skeleton
	var fr := Ote.hand_frame(sk, lr)
	if fr.is_empty():
		return {}
	var hs: float = float(fr.len) / Ote.HAND_REF
	var f: Vector3 = fr.f
	var n: Vector3 = fr.n
	var a: Vector3 = fr.a
	var sarana := f.cross(n).normalized()
	var inv: Transform3D = fr.inv
	var rots := {}
	var etu: Array = []
	for fn: String in ["index", "middle", "ring", "pinky", "thumb"]:
		var luut: Array = []
		for k: String in ["01", "02", "03"]:
			var bi := sk.find_bone("%s_%s%s" % [fn, k, lr])
			if bi >= 0:
				luut.append(bi)
		if luut.size() < 2:
			continue
		var gs: Array = []
		for bi: int in luut:
			gs.append(inv * sk.get_bone_global_rest(bi))
		var leaf := sk.find_bone("%s_04_leaf%s" % [fn, lr])
		var karki: Vector3 = sk.get_bone_rest(leaf).origin if leaf >= 0 else sk.get_bone_rest(luut[-1]).origin * 0.85
		if fn != "thumb":
			# Sormet vierekkäin: lepoasennon haritus pois (tyviluu käden pituusakselin suuntaan), sitten koukistus. Harallaan
			# koukistettu pikkurilli jäisi näkyviin käden reunan ohi.
			var d0: Vector3 = (gs[1] as Transform3D).origin - (gs[0] as Transform3D).origin
			d0 = (d0 - n * d0.dot(n)).normalized()
			if d0.dot(f) > 0.5:
				_kierra(gs, 0, Basis(Quaternion(d0, f)))
			for j in luut.size():
				_kierra(gs, j, Basis(sarana, KOUKKU[mini(j, 2)]))
			if fn == "index":
				etu = gs
		elif not etu.is_empty() and gs.size() >= 3:
			# Peukalo etusormen kylkeä vasten: kärki etusormen koukistetun tyviluun peukalonpuoleiseen kylkeen. Kaikki kolme
			# niveltä taipuvat (kärki- ja keskinivel liikeratojensa sisällä, Nivelet), ja lopuksi peukalo kierretään tyven ja
			# kärjen välisen akselin ympäri niin, että kärkinivel on etusormen rystysen kyljellä eikä käden sisällä.
			var frs: Dictionary = Nivelet.frames(c)
			var e0: Transform3D = etu[0]
			var e1: Transform3D = etu[1]
			var sivu := a * (Ote.FINGER_R + Ote.THUMB_R) * hs
			var p1 := e0.origin + sivu
			var pt := e0.origin.lerp(e1.origin, 0.7) + sivu
			for it in 80:
				for j: int in [2, 1, 0]:
					var kohta: Vector3 = (gs[2] as Transform3D) * karki
					if kohta.distance_to(pt) < 0.0002:
						break
					var jp: Vector3 = (gs[j] as Transform3D).origin
					_kierra(gs, j, Basis(Quaternion.IDENTITY.slerp(Quaternion((kohta - jp).normalized(), (pt - jp).normalized()), [0.5, 0.6, 0.35][j])))
					if j > 0 and frs.has(luut[j]):
						_rajaa_nivel(gs, j, frs[luut[j]])
			var tyvi: Vector3 = (gs[0] as Transform3D).origin
			var akseli := ((gs[2] as Transform3D) * karki - tyvi).normalized()
			var paras := 0.0
			var paras_d := INF
			for k in range(-20, 21):
				var kulma := deg_to_rad(k * 4.0)
				var ip := tyvi + Basis(akseli, kulma) * ((gs[2] as Transform3D).origin - tyvi)
				if ip.distance_to(p1) < paras_d:
					paras_d = ip.distance_to(p1)
					paras = kulma
			_kierra(gs, 0, Basis(akseli, paras))
			if loki:
				print("SULKEIS %s nyrkki %s: peukalon kärki kohteesta %.1f mm, kärkinivel etusormen rystysen kyljestä %.1f mm (kierto %.0f°)" % [
					c.name, lr, ((gs[2] as Transform3D) * karki).distance_to(pt) * 1000.0, paras_d * 1000.0, rad_to_deg(paras)])
		for j in luut.size():
			var par: Transform3D = Transform3D() if j == 0 else gs[j - 1]
			rots[luut[j]] = (par.affine_inverse() * (gs[j] as Transform3D)).basis.orthonormalized().get_rotation_quaternion()
	return rots


## Rajaa nivelen j paikallisen kierron liikerataansa (kehykset käden luun avaruudessa) ja kääntää loput mukana.
static func _rajaa_nivel(gs: Array, j: int, fr: Dictionary) -> void:
	var par: Basis = (gs[j - 1] as Transform3D).basis.orthonormalized()
	var oma: Basis = (gs[j] as Transform3D).basis.orthonormalized()
	var q := (par.inverse() * oma).get_rotation_quaternion()
	var q2 := Nivelet.clamp_rot(fr, q)
	if not q2.is_equal_approx(q):
		_kierra(gs, j, (par * Basis(q2)) * oma.inverse())


## Nivel j ja kaikki sen jälkeiset kehykset kiertyvät nivelen ympäri.
static func _kierra(gs: Array, j: int, q: Basis) -> void:
	var jp: Vector3 = (gs[j] as Transform3D).origin
	var rot := Transform3D(q, jp - q * jp)
	for k in range(j, gs.size()):
		gs[k] = rot * (gs[k] as Transform3D)
