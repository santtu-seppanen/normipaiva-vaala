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
const SulkeisAse := preload("res://scripts/sulkeis_ase.gd")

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
const JUOKSU := "Jog_Fwd"
const JUOKSU_TAHTI := 2.75  # tahtijuoksun askelta sekunnissa (165 / min). Opas ei anna lukua: oma oletus.
const JUOKSU_ASKEL := 1.0  # tahtijuoksun askel (m, mittakaavassa 1; n. 2,75 m/s). Opas ei anna mittaa: oma oletus.
const JUOKSU_NOSTO := 0.13  # tahtijuoksun lähtöaskel: vasemman jalan lisänosto (m), "polvi voimakkaasti ylös"
const JUOKSU_JALKA := 0.955  # tahtijuoksussa tukijalan lonkan ja nilkan väli enintään tämä osa jalan mitasta: lantio nousee
const JUOKSU_RYHTI := deg_to_rad(11.0)  # selkä suoristetaan juoksun animaation etunojasta
const KATSE_NOPEUS := 9.0  # pään kääntö "terävästi" (rad/s)
const OJENNUS_KATSE := deg_to_rad(72.0)  # ojennuksessa pää käännetään suuntamieheen (kaula ja pää yhteensä)
const RUKOUS_KULMA := deg_to_rad(29.0)  # rukousasento: katse maahan 3 m:n päähän kengänkärjistä (silmät n. 1,68 m)
const ELE_T := 0.22  # käden vienti ojennukseen tai tervehdykseen ja takaisin (s): "nopeasti"
const TERV_ETU := deg_to_rad(38.0)  # tervehdyksessä olkavarsi on tämän verran sivulta eteenpäin
const TERV_OHIMO := Vector3(0.078, 0.16, -0.045)  # sormenpäiden paikka pään luusta ilman lakkia (m, mittakaavassa 1): ohimo
const TERV_KIERTO := 0.4  # kämmen kääntyy kyynärvarren ympäri tämän verran alaspäin-asennosta (rad): kyynärvarren kierto pysyy liikeradassaan
const TERV_KOUKKU := deg_to_rad(143.0)  # kyynärpään suurin koukistus tervehdyksessä (nivelraja 150°)
const TERV_REUNA := deg_to_rad(35.0)  # sormenpäät lakin alareunassa näin paljon sivulta eteenpäin (oikean silmän ulkonurkan kohta)
const SIVUASKEL := 0.45  # sivuaskeleen pituus (m, mittakaavassa 1). Opas ei anna mittaa: oma oletus.
const TUKI := 0.6  # askellus: jalka on maassa iskusta tähän vaiheeseen (kaksoistuki 0,5..0,6)
const NOSTO := 0.045  # askellus: heilahtavan jalan nosto (m)
const POLVI_NOSTO := 0.11  # puolin askelin "polvia nostetaan tavallista korkeammalle": lisänosto, kun askel on puolet
const KAARTO_R := 0.5  # polkua seuratessa pienin kaarresäde (m): oppaan kaartoympyrän säde
const ENNAKKO := 0.45  # polun seuranta: tähtäyspiste näin kaukana edessä (m)
const LK_T := [0.3, 0.45, 0.26, 0.24]  # lakkiotteen vaiheet (s): käsi lippaan, lakki vyötärölle, toinen käsi reunaan, käsi sivulle
const LK_PAIKKA := Vector3(-0.015, 0.0, -0.1)  # lakin pohjan keskikohta vyötäröllä: lantion luusta (x), vasemman ranteen korkeudesta (y) ja marssin etunyrkin paikasta (z)
const LK_SISAAN := 0.025  # peukalon kärki on lakin seinän päällä näin kaukana reunasta (m)
const LK_SORMET := Vector3(0.5, 0, -0.866)  # vasemman käden sormien suunta lakissa: kyynärvarren jatkeena lakin sisään
const LEVY_RAKO := 0.004  # levyotteessa peukalon ja etusormen pintojen väli (m)
const LK_KYYNAR := 0.17  # lakkia pitävä vasen kyynärvarsi laskee kyynärpäästä tämän osan mitastaan (n. 10°)

## SULKEIS_LOKI-ympäristömuuttuja: sovituksen mitat tulostetaan (saappaan mitat, ranteiden paikat, marssin etukäsi).
static var loki := OS.has_environment("SULKEIS_LOKI")
## Sovituksen tulokset vartalon muodon mukaan (profile_key, kengät, vaatteet): saman mittaiset sotilaat mitataan kerran.
static var _valimuisti := {}
static var _lakkikadet := {}  # vasemman käden ote lakista vartalon ja lakin mitan mukaan
static var _juoksumuisti := {}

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
var askelkerroin := 1.0  # marssin askelpituuden kerroin (0,5 = puolin askelin); osasto asettaa sen kaarrossa säteen mukaan
var kaarre := {}  # kaarto ympyrän kaarta: {"keski": Vector3 (hahmon vanhemman avaruus), "suunta": 1.0 vasempaan / -1.0 oikeaan}
var polku := PackedVector3Array()  # marssi murtoviivaa pitkin (hahmon vanhemman avaruus); tyhjä = suoraan eteen
var ohjaus := Callable()  # osaston ohjaus (sulkeis_osasto.gd): func(sulkeis, matka täysin askelin) -> bool; true = osasto siirsi hahmon
var lakki: Node3D  # päähine lakkiotteita varten (Sotilas.cap): asetetaan ennen lakki_paasta-kutsua
var ase: RefCounted  # rynnäkkökivääri ja aseotteet (sulkeis_ase.gd), jos hahmolla on ase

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
var _ak := 1.0  # käytössä oleva askelkerroin
var _katse_kohde := 0.0
var _katse_nopeus := KATSE_NOPEUS
var _nyokky := 0.0  # pään kallistus eteen (rad): rukousasento
var _nyokky_kohde := 0.0
var _ele := {}  # käden ele asennon tai marssin käden päälle: {lr: {laji, w, kohde, kesto, p, sormet}}
var _kw := {"_l": 1.0, "_r": 1.0}  # käsivarren IK:n paino (0 = animaation käsi: juoksu)
var _levy := {}  # {lr: sormet suorina ja yhdessä (luu -> Quaternion)}
var _pros := {"_l": {}, "_r": {}}  # askellus: maahan lukitun jalan paikka ja suunta
var _pros_w := 0.0  # askelluksen paino (0 = animaation jalat)
var _pros_y := 0.0  # lantion nousu lyhyellä askeleella (m)
var _matka_kohde := 0.0  # > 0: marssi pysähtyy tämän matkan päähän (askeleet sovitetaan)
var _polku_i := 0
var _polku_pit := 0.0
var _sv := {}  # sivuaskel tai ojentautumisen siirtymä
var _jx := {}  # tahtijuoksu
var _lk := {}  # lakkiote
var _lakkimitat := {}
var _reuna := {}  # levyote lakin reunasta: {lr: {rots, p}}
var _avain := ""  # sovituksen välimuistin avain
var _askelia := 0  # > 0: siirtyminen tällä askelmäärällä
var _viimeinen := false  # matkaan sovitettu marssi: seuraava vasemman jalan isku on pysähdysaskel
var _juoksu_odottaa := false  # JUOKSUUN – MARS annettu marssissa: juoksu alkaa seuraavalla vasemmalla
var _pl := PackedVector3Array()  # polku lähtöpisteineen
var _yh := {}  # mallin korkeuden häivytys animaation vaihtuessa: {y, t}
var juoksuaskel := 0.0  # tahtijuoksun askel (m); 0 = JUOKSU_ASKEL hahmon mittakaavassa
var _jv := {}  # jalkojen viimeisin IK-kohde: {lr: [nilkka, kierto]}
var _jh := {}  # jalkojen kohteen häivytys liikkeen vaihtuessa: {t, T, lr: [nilkka, kierto]}
var _ryhti := 0.0  # selän suoristus juoksussa (rad)
var _pros_pakko := 0.0  # askellus pidetään päällä vielä näin kauan (s)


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
	_ak = 1.0
	_matka_kohde = 0.0
	_askelia = 0
	_juoksu_odottaa = false
	_viimeinen = false
	_pl = PackedVector3Array()
	polku = PackedVector3Array()
	_pros = {"_l": {}, "_r": {}}
	_pros_w = 0.0
	_pros_y = 0.0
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
	elif tila == "juoksu":
		# Juoksusta: oikean jalan askeleen jälkeen vielä kolme askelta hidastaen, neljännellä oikea jalka vasemman viereen.
		_jx.tavoite = "seis"
		_jx.laskuri = -1


## Katseen kääntö (rad, + = vasemmalle): ojennus ja "KATSE OIKEAAN – PÄIN" (2.4, 2.13). 0 = eteen.
func katse(kulma: float, nopeus := KATSE_NOPEUS) -> void:
	_katse_kohde = kulma
	_katse_nopeus = nopeus


## OJENNUS (2.4): pää käännetään ojennussuuntaan (suunta -1 = oikeaan, 1 = vasempaan, 0 = katse eteen) ja vasen käsi
## tavan mukaan: "nyrkki" = suora käsi sivulle, nyrkki vasemmalla seisovan olkapäälle kaulusta vasten (kohde = ranteen
## paikka hahmon avaruudessa, null = vaakasuoraan); "kammen" = suora käsi eteen, kämmen levynä sormet yhdessä, kämmenselkä
## vasemmalle ja peukalo päällimmäisenä edessä seisovan vasenta lapaa vasten (kohde = sormenpäiden paikka);
## "paa" = vain pää (rivin viimeinen ja ne, jotka ojentavat kättä nostamatta).
func ojennus(tapa := "paa", suunta := -1.0, kohde: Variant = null) -> void:
	katse(suunta * OJENNUS_KATSE)
	if tapa == "nyrkki":
		_ele_aloita("_l", "sivu", kohde)
	elif tapa == "kammen":
		_ele_aloita("_l", "etu", kohde)
	else:
		_ele_lopeta("_l", ["sivu", "etu"])


## KATSE ETEEN – PÄIN: pää terävästi eteen ja vasen käsi nopeasti asennon paikalle.
func katse_eteen() -> void:
	katse(0.0)
	_ele_lopeta("_l", ["sivu", "etu"])
	_ele_lopeta("_r", ["tervehdys"])


## Käsi päähineeseen (2.13: johtajat ja päällystö tervehtiessä): oikea käsi levynä ohimolle lakin reunaan, kyynärvarsi ja
## käsi samassa linjassa. Yksittäisen sotilaan tervehtimistä opas ei kuvaa (Yleinen palvelusohjesääntö): asento on
## yleisen tavan mukainen.
func tervehdi() -> void:
	_ele_aloita("_r", "tervehdys")


func kasi_alas() -> void:
	_ele_lopeta("_r", ["tervehdys"])


## RUKOILKAAMME (2.8): asento ja pää alas niin, että katse on maassa kolmen metrin päässä kengänkärjistä.
func rukous() -> void:
	asento()
	_nyokky_kohde = RUKOUS_KULMA


## AAMEN: ensin pää pystyyn kuten asennossa (sen jälkeen kutsuja käskee levon).
func aamen() -> void:
	_nyokky_kohde = 0.0


## LAKKI – PÄÄSTÄ (2.8, lippalakki): oikea käsi tarttuu lippaan keskeltä ja vie lakin vyötärön korkeudelle vartalon eteen,
## vasen käsi tarttuu reunasta (peukalo päällä, sormet alla) niin, että lakkimerkki osoittaa oikealle, ja oikea käsi palaa
## asennon paikalle. Lakki = muuttuja lakki (päähän kiinnitetty solmu).
func lakki_paasta() -> void:
	if lakki == null or not _lk.is_empty() or not tila in ["asento", "lepo"]:
		return
	_valmistele()
	_lk = {"vaihe": 0, "t": 0.0, "suunta": 1, "koti": lakki.get_parent(), "koti_xf": lakki.transform}


## LAKKI – PÄÄHÄN: oikea käsi vie lakin päähän ja palaa asennon paikalle.
func lakki_paahan() -> void:
	if lakki == null or _lk.is_empty() or int(_lk.suunta) != 0:
		return
	_lk.vaihe = 0
	_lk.t = 0.0
	_lk.suunta = -1


## Lakki on kädessä tai matkalla (ei päässä).
func lakki_kadessa() -> bool:
	return not _lk.is_empty()


## Siirtyminen sivulle kääntymättä (2.12: yhden ja kahden askeleen siirtymät): jalka sivulle ja toinen viereen asentoon.
## suunta 1 = oikeaan (oikea jalka ensin), -1 = vasempaan.
func sivuaskel(suunta: int, pituus := 0.0) -> void:
	_valmistele()
	if tila != "asento" or _wl > 0.0:
		_seiso("asento", true)
	var pit := pituus if pituus > 0.0 else SIVUASKEL * _k
	_sv = {"t": 0.0, "v": Vector3(float(suunta) * pit, 0, 0), "T": 1.0 / TAHTI, "nosto": 0.03, "p0": ch.position, "eka": "_r" if suunta > 0 else "_l", "n": 1}
	tila = "sivu"


## Ojentautuminen (2.4): hahmo siirtyy vektorin v (hahmon vanhemman avaruus) verran lyhyin nopein liikkein jalkoja maasta
## nostamatta. Pitkä matka jaetaan usealle jalkaparin siirrolle.
func siirry(v: Vector3) -> void:
	_valmistele()
	if tila != "asento" or _wl > 0.0:
		_seiso("asento", true)
	var paik: Vector3 = Basis(Vector3.UP, -ch.rotation.y) * Vector3(v.x, 0, v.z)
	if paik.length() < 0.004:
		return
	var n := maxi(1, ceili(paik.length() / (0.09 * _k)))
	var eka := "_r" if paik.x > 0.0 else "_l"
	_sv = {"t": 0.0, "v": paik / float(n), "T": 0.11, "nosto": 0.0, "p0": ch.position, "eka": eka, "n": n}
	tila = "sivu"


## Siirtyminen askelmäärällä (2.12: "NELJÄ ASKELTA – MARS"): tahtimarssia vasemmalla aloittaen n askelta, joista viimeisellä
## oikea jalka tuodaan vasemman viereen.
func askelia(n: int) -> void:
	mars()
	_askelia = maxi(2, n)


## Tahtimarssi tämän matkan (m) päähän ja pysähdys: askelpituus sovitetaan niin, että pysähdys osuu kohdalleen.
func mars_matka(m: float) -> void:
	var y := ch.rotation.y
	mars_polku(PackedVector3Array([ch.position + Vector3(-sin(y), 0, -cos(y)) * maxf(m, 0.3)]))


## Tahtimarssi murtoviivaa pitkin (pisteet hahmon vanhemman avaruudessa, ensimmäinen jana nykyiseen suuntaan) ja
## pysähdys sen päähän. Mutkat kaarretaan säteellä KAARTO_R. pysahdy = false: marssi jatkuu viimeisen janan suuntaan.
func mars_polku(pisteet: PackedVector3Array, pysahdy := true) -> void:
	mars()
	polku = pisteet
	_pl = PackedVector3Array([ch.position])
	_pl.append_array(pisteet)
	_polku_i = 0
	_polku_pit = 0.0
	var ed: Vector3 = ch.position
	for q in pisteet:
		_polku_pit += Vector2(q.x - ed.x, q.z - ed.z).length()
		ed = q
	_matka_kohde = _polku_pit if pysahdy else 0.0


## JUOKSUUN – MARS (2.10): tahtijuoksu. Paikalta lähtöaskel vasemmalla polvi voimakkaasti nostaen; tahtimarssista juoksu
## alkaa seuraavalla vasemman jalan askeleella. Kädet heiluvat koukussa juoksun tahdissa.
func juoksuun() -> void:
	_valmistele()
	_mittaa_juoksu()
	if tila == "juoksu":
		_jx.tavoite = "juoksu"
		return
	if tila == "mars" and _lahto.is_empty():
		_juoksu_odottaa = true
		return
	if tila != "asento" or _wl > 0.0:
		_seiso("asento", true)
	_aloita_juoksu(0.5, 0.0)
	_jx.lahto = 0.0
	matka = 0.0
	vasen_n = 0
	oikea_n = 0


## KÄYNTIIN – MARS (2.10): käskyä seuraavan oikean jalan askeleen jälkeen vielä kaksi askelta hidastaen ja kolmas (vasen)
## on käyntiaskel: tahtimarssi jatkuu.
func kayntiin() -> void:
	if tila == "juoksu":
		_jx.tavoite = "kaynti"
		_jx.laskuri = -1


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
	return tila in ["kaannos", "mars", "seis", "sivu", "juoksu"] or (tila == "asento" and _wl > 0.0) or (tila == "lepo" and _wl < 1.0)


## Käden ele (ojennus, tervehdys, lakkiote) tai aseote on kesken.
func ele_kesken() -> bool:
	for lr: String in _ele:
		var w: float = _ele[lr].w
		if w > 0.0 and w < 1.0:
			return true
	if not _lk.is_empty() and int(_lk.suunta) != 0:
		return true
	return ase != null and bool(ase.liikkuu())


## Rynnäkkökivääri: alku = "olalla", "edessa" tai "selassa". Kutsu asennossa ja paikallaan (sovitus mittaa vartalon).
func ota_ase(alku := "olalla") -> RefCounted:
	_valmistele()
	if tila == "":
		_seiso("asento", true)
	if ase == null:
		ase = SulkeisAse.new(self, alku)
		ase.loki = loki
		var wl := _wl
		_wl = 0.0
		_aseta_jalat(0.0)
		_aseta_kadet_seisten(0.0)
		ch.refresh_pose()
		ase.sovita()
		_wl = wl
		_aseta_jalat(_wl)
	else:
		ase.aseta(alku)
	_aseta_kadet_seisten(_wl)
	return ase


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
	_ele = {}
	_sv = {}
	_jx = {}
	kaarre = {}
	polku = PackedVector3Array()
	_pl = PackedVector3Array()
	_kw = {"_l": 1.0, "_r": 1.0}
	_pros = {"_l": {}, "_r": {}}
	_pros_w = 0.0
	_pros_y = 0.0
	if _valmis:
		ch.model.position.y = _y0
		ch.lapimenot = _lapimenot_ennen
	tila = ""


## Joka ruutu.
func paivita(delta: float) -> void:
	_ele_paivita(delta)
	if not _lk.is_empty():
		_lakki_paivita(delta)
	if not _jh.is_empty():
		_jh.t = float(_jh.t) + delta
		if float(_jh.t) >= float(_jh.T):
			_jh = {}
	_pros_pakko = maxf(0.0, _pros_pakko - delta)
	var ryhti := move_toward(_ryhti, JUOKSU_RYHTI if tila == "juoksu" else 0.0, delta * JUOKSU_RYHTI / 0.25)
	if ryhti != _ryhti and _nytk <= 0.0:
		_ryhti = ryhti
		ch.set_override("spine_02", Vector3.RIGHT, _ryhti)
	if tila != "juoksu":
		for lr: String in ["_l", "_r"]:
			_kw[lr] = move_toward(float(_kw[lr]), 1.0, delta / 0.2)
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
		"sivu":
			_sivuta(delta)
		"juoksu":
			_juokse(delta)
	if tila != "" and paa and (_nytk <= 0.0 or not _nytk_anim):
		_paa(delta)
	if ase != null:
		ase.paivita(delta)


# --- Seisominen ------------------------------------------------------------------------------------------------------

func _seiso(uusi: String, heti: bool) -> void:
	_valmistele()
	if tila == "kaannos":
		_kaannos_loppuun()
	if tila in ["mars", "seis", "juoksu", "sivu"]:
		heti = true
		for lr: String in ["_l", "_r"]:
			_kw[lr] = 1.0
	_lahto = {}
	_sv = {}
	_jx = {}
	_matka_kohde = 0.0
	_askelia = 0
	_juoksu_odottaa = false
	_pl = PackedVector3Array()
	polku = PackedVector3Array()
	kaarre = {}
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
func _jalka_ik(lr: String, nilkka: Vector3, kierto: Basis, lonkka_w := 1.0, polvi_eteen := 0.0) -> void:
	if _jh.has(lr):
		var he := smoothstep(0.0, 1.0, float(_jh.t) / float(_jh.T))
		if String(_jh.get("maassa", "")) == lr:  # maahan lukittu jalka: vain korkeus häivytetään
			nilkka.y = lerpf((_jh[lr][0] as Vector3).y, nilkka.y, he)
		else:
			nilkka = (_jh[lr][0] as Vector3).lerp(nilkka, he)
		kierto = Basis((_jh[lr][1] as Quaternion).slerp(kierto.get_rotation_quaternion(), he))
		polvi_eteen = maxf(polvi_eteen, 1.0 - he)  # juoksun jalkaterä voi osoittaa taakse: polvi ei saa kääntyä sen mukana
	_jv[lr] = [nilkka, kierto.get_rotation_quaternion()]
	var e := kierto * Vector3(0, 0, -1)
	var polvi := nilkka + Vector3(0, 0.45, 0) + e * 0.6
	if polvi_eteen > 0.0:
		# Juoksussa jalkaterä osoittaa takana alas tai taakse: polven suunta otetaan lonkasta eteen, ei jalkaterästä.
		var lonkka: Vector3 = ch.bone_position("thigh" + lr)
		var eteen := Vector3(0.05 if lr == "_r" else -0.05, 0, -1)
		e = Vector3(e.x, 0, e.z).lerp(eteen, polvi_eteen)
		polvi = polvi.lerp((lonkka + nilkka) * 0.5 + eteen * 0.8, polvi_eteen)
	ch.set_override("thigh" + lr, Vector3.UP, atan2(-e.x, -e.z) * lonkka_w)
	ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka, polvi)
	ch.set_ik_orient("leg" + lr, kierto * (_j[lr].f0 as Basis), 1.0)


## Kädet seistessä: asennossa suorat käsivarret ja nyrkki reiden sivussa, levossa löysä käsi hieman irti reidestä.
func _aseta_kadet_seisten(w: float) -> void:
	for lr: String in ["_l", "_r"]:
		if lr.substr(1) in kadet:
			_aseta_kasi_seisten(lr, w)


func _aseta_kasi_seisten(lr: String, w: float) -> void:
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
	if ase != null:
		var ak: Array = ase.kasi(lr, ranne, kyynar, kammen)
		ranne = ak[0]
		kyynar = ak[1]
		kammen = ak[2]
	if _ele.has(lr):
		var e: Dictionary = _ele[lr]
		var w := smoothstep(0.0, 1.0, float(e.w))
		var k: Array = _ele_kohde(lr, e) if w > 0.0 else []
		if not k.is_empty():
			# Ranne kulkee kaarta olkapään ympäri (suunta ja etäisyys erikseen), ei suoraan vartalon läpi.
			var olka: Vector3 = ch.bone_position("upperarm" + lr)
			var a := ranne - olka
			var b: Vector3 = (k[0] as Vector3) - olka
			ranne = olka + a.normalized().slerp(b.normalized(), w) * lerpf(a.length(), b.length(), w)
			kyynar = kyynar.lerp(k[1] as Vector3, w)
			kammen = Basis(kammen.get_rotation_quaternion().slerp((k[2] as Basis).get_rotation_quaternion(), w))
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, kyynar)
	ch.set_ik_orient("arm" + lr, kammen, 1.0)
	if float(_kw[lr]) < 1.0:
		ch.set_ik_weight("arm" + lr, float(_kw[lr]))


## Sormet: w = 0 nyrkki, 1 löysä käsi. Ote asetetaan vain, kun paino muuttuu (nivelrajat lasketaan set_grip:ssä).
func _sormet_w(lr: String, w: float) -> void:
	var s: Array = _sormet[lr]
	if s.is_empty():
		return
	var ew := 0.0
	var er := {}
	if ase != null:
		var asr: Array = ase.sormet(lr)
		ew = asr[0]
		er = asr[1]
	if _ele.has(lr) and not (_ele[lr].sormet as Dictionary).is_empty():
		var ew2 := smoothstep(0.0, 1.0, float(_ele[lr].w))
		if ew2 > 0.0:
			if ew > 0.0:  # aseen ote ja ele yhtä aikaa: ele aseen otteen päälle
				var seka := {}
				for i: int in er:
					seka[i] = (er[i] as Quaternion).slerp((_ele[lr].sormet as Dictionary).get(i, er[i]) as Quaternion, ew2)
				er = seka
			else:
				ew = ew2
				er = _ele[lr].sormet
	var avain := Vector2(w, ew)
	if s.size() > 3 and (s[2] as Vector2).is_equal_approx(avain) and (ew <= 0.0 or is_same(s[3], er)):
		return
	var rots := {}
	var a: Dictionary = s[0]
	var b: Dictionary = s[1]
	for i: int in a:
		var q := (a[i] as Quaternion).slerp(b[i] as Quaternion, w)
		if ew > 0.0 and er.has(i):
			q = q.slerp(er[i] as Quaternion, ew)
		rots[i] = q
	ch.set_grip(lr, rots)
	s.resize(4)
	s[2] = avain
	s[3] = er


## Pää pystyyn ("pää on pystyssä, leuka hieman taaksepäin vedettynä"): animaatioiden ja lepoasennon etukeno korjataan
## kaulan ohituksella pään luun mitatusta kallistuksesta. Katseen kääntö pään ohituksella.
func _paa(delta: float) -> void:
	_katse = move_toward(_katse, _katse_kohde, delta * _katse_nopeus)
	_nyokky = move_toward(_nyokky, _nyokky_kohde, delta * 2.2)
	# Pään kallistus mitataan pään luusta sen omassa kääntösuunnassa (käännetty pää ei näytä kallistuneelta sivulle).
	var ylos: Vector3 = Basis(Vector3.UP, -_katse) * (ch.bone_delta("Head") * Vector3.UP)
	_kaula = clampf(_kaula + (atan2(-ylos.z, ylos.y) - _nyokky) * minf(1.0, delta * 10.0), -0.75, 0.6)
	# Kääntö jaetaan kaulalle ja päälle (kaularangan kierto n. 80°: kumpikin nivel omissa rajoissaan).
	var qk := Quaternion(Vector3.UP, _katse * 0.42) * Quaternion(Vector3.RIGHT, _kaula)
	ch.set_override("neck_01", qk.get_axis() if absf(qk.get_angle()) > 0.0001 else Vector3.RIGHT, qk.get_angle())
	ch.set_override("Head", Vector3.UP, _katse * 0.58)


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
	if _matka_kohde <= 0.0:
		_ak = move_toward(_ak, askelkerroin, delta * 3.0)
	var suunta0 := ch.rotation.y
	_etene(_askel() * TAHTI * _ak * delta, _askel() * TAHTI * delta)
	var kaantyy := absf(wrapf(ch.rotation.y - suunta0, -PI, PI)) > deg_to_rad(1.0) * delta  # osaston kaarrossa ulkoreuna: täysi askel
	vaihe = fposmod(ch.anim.current_animation_position / pit, 1.0)
	# Animaatio etenee vielä tämän ruudun verran ennen piirtoa (AnimationPlayer käsitellään tämän jälkeen): korkeus
	# lasketaan piirrettävälle vaiheelle, muuten pohja käy ruudun myöhässä (60 fps: jopa 5 mm).
	var ennakko := vaihe + delta * TAHTI * 0.5
	ch.model.position.y = _mars_korkeus(ennakko)
	if not _yh.is_empty():  # juoksusta tultaessa mallin korkeus häivytetään
		_yh.t = float(_yh.t) + delta
		var hy := smoothstep(0.0, 1.0, float(_yh.t) / 0.2)
		ch.model.position.y = lerpf(float(_yh.y), ch.model.position.y, hy)
		if hy >= 1.0:
			_yh = {}
	_mw = move_toward(_mw, 1.0, delta / 0.12)
	# Askellus (jalat IK:lla maahan lukittuina), kun askel ei ole animaation mittainen tai suunta muuttuu: puolin askelin,
	# kaarrossa, polulla ja matkaan sovitetussa marssissa. Suoraan täysin askelin jalat tulevat animaatiosta.
	# Askellus jatkuu syyn päätyttyä vielä kierroksen: kumpikin jalka ehtii astua täyden askeleen ennen kuin animaatio saa jalat
	# takaisin (lyhyen askeleen tukijalka liukuisi animaation paikkaan).
	if absf(_ak - 1.0) > 0.005 or kaantyy or not kaarre.is_empty() or _pl.size() >= 2 or _matka_kohde > 0.0:
		_pros_pakko = maxf(_pros_pakko, 2.1 / TAHTI)
	_pros_w = 1.0 if _pros_pakko > 0.0 else move_toward(_pros_w, 0.0, delta / 0.15)
	if _pros_w > 0.0:
		_jalat_pros(ennakko, delta)
	elif not (_pros["_l"] as Dictionary).is_empty():
		_pros_lopeta()
	if _vaihe_ed < 0.5 and vaihe >= 0.5:
		oikea_n += 1
		_isku(false)
	if vaihe < _vaihe_ed - 0.5:  # kierros vaihtui: vasen jalka osui maahan
		vasen_n += 1
		if _juoksu_odottaa:
			_juoksu_odottaa = false
			_pros_lopeta()
			_jh = {"t": 0.0, "T": 0.2, "_l": _jv.get("_l", _taulu2("_l", 0.0)), "_r": _jv.get("_r", _taulu2("_r", 0.0))}
			for lr: String in ["_l", "_r"]:
				if not _jv.has(lr):
					_jh[lr] = [_jh[lr][0], (_jh[lr][1] as Basis).get_rotation_quaternion()]
			_aloita_juoksu(0.0, (_askel() * TAHTI) / maxf(_juoksun_askel() * JUOKSU_TAHTI, 0.1), "mars")
			return
		_isku(true)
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
			if _askelia > 0 and _askelia <= 2:  # kahden askeleen siirtymä: oikea jalka heti viereen
				_lahto = {}
				ch.play(POHJA, 0.0)
				ch.model.position.y = la.y0
				_aloita_seis()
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
		_isku(false)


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
	if _matka_kohde > 0.0:  # matkaan sovitettu marssi: loppu tasataan pysähdysaskeleessa
		d.dz = clampf(_jaljella(), float(d.dz) - 0.15, float(d.dz) + 0.25)
		if _pl.size() >= 2:  # suunta polun viimeisen janan mukaan
			var pa := _pl[_pl.size() - 2]
			var pb := _pl[_pl.size() - 1]
			d.yaw0 = ch.rotation.y
			d.yaw1 = atan2(-(pb.x - pa.x), -(pb.z - pa.z))
	_viimeinen = false
	d.t = 0.0
	d.p0 = ch.position
	d.a = cos(TAU * vaihe)
	_ss = d
	_seis = false
	_matka_kohde = 0.0
	_askelia = 0
	_ak = 1.0
	_pros = {"_l": {}, "_r": {}}
	_pros_w = 0.0
	_pros_y = 0.0
	_pl = PackedVector3Array()
	polku = PackedVector3Array()
	kaarre = {}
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
	if _ss.has("yaw1"):
		ch.rotation.y = lerp_angle(float(_ss.yaw0), float(_ss.yaw1), e)
	matka += dz * e - float(_ss.get("kuljettu", 0.0))
	_ss.kuljettu = dz * e
	for lr: String in ["_l", "_r"]:
		var sd := 1.0 if lr == "_r" else -1.0
		var alku: Vector3 = (_ss[lr] as Vector3) + Vector3(-dx * e, 0, dz * e)  # maassa paikallaan, kun vartalo etenee
		var kohde: Vector3 = _j[lr].asento
		var p: Vector3
		if lr == "_l":
			p = Vector3(alku.x, lerpf(alku.y, kohde.y, s), lerpf(alku.z, kohde.z, s))
		else:
			p = alku.lerp(kohde, s) + Vector3(0, sin(PI * s) * 0.05, 0)
		var q0 := (_ss["o" + lr] as Basis).get_rotation_quaternion()
		_jalka_ik(lr, p, Basis(q0.slerp(Basis(Vector3.UP, -sd * VARVAS).get_rotation_quaternion(), s)), s, 1.0 - s if _ss.has("juoksusta") else 0.0)
	ch.model.position.y += _korkeus_dy({"_l": _j["_l"].asento}) * clampf(delta * 14.0 * s, 0.0, 1.0)
	if _ss.has("juoksusta"):
		_aseta_kadet_seisten(0.0)  # juoksun kädet tulevat animaatiosta: asennon kädet häivytetään painolla (_kw)
	else:
		_aseta_kadet_marssi(float(_ss.a) * (1.0 - s), 1.0 - s)
	if u >= 1.0:
		_ss = {}
		tila = "asento"
		_wl = 0.0
		_aseta_jalat(0.0)
		_aseta_kadet_seisten(0.0)
		if aani:
			Sfx.play("step_hard", -5.0)


# --- Eleet: ojennus, tervehdys ---------------------------------------------------------------------------------------

func _ele_aloita(lr: String, laji: String, kohde: Variant = null, kesto := ELE_T) -> void:
	if not lr.substr(1) in kadet:
		return
	_valmistele()
	var e: Dictionary = _ele.get(lr, {"w": 0.0})
	e.laji = laji
	e.kohde = 1.0
	e.kesto = kesto
	e.p = kohde
	e.sormet = {} if laji == "sivu" else _levy_sormet(lr)
	_ele[lr] = e


## Vapaa ele: p = [ranne, kyynärpään vihje, kämmenen kanta] hahmon avaruudessa (lakkiote päivittää joka ruutu).
func _ele_vapaa(lr: String, p: Array, kesto: float, sormet: Dictionary) -> void:
	if not lr.substr(1) in kadet:
		return
	var e: Dictionary = _ele.get(lr, {"w": 0.0})
	e.laji = "vapaa"
	e.kohde = 1.0
	e.kesto = kesto
	e.p = p
	e.sormet = sormet
	_ele[lr] = e


func _ele_lopeta(lr: String, lajit: Array = [], kesto := ELE_T) -> void:
	if _ele.has(lr) and (lajit.is_empty() or String(_ele[lr].laji) in lajit):
		_ele[lr].kohde = 0.0
		_ele[lr].kesto = kesto


func _ele_paivita(delta: float) -> void:
	for lr: String in _ele.keys():
		var e: Dictionary = _ele[lr]
		e.w = move_toward(float(e.w), float(e.kohde), delta / float(e.kesto))
		if float(e.w) <= 0.0 and float(e.kohde) <= 0.0:
			_ele.erase(lr)


## Sormet suorina ja yhdessä, peukalo etusormen kyljessä ("kämmen levynä").
func _levy_sormet(lr: String) -> Dictionary:
	if not _levy.has(lr):
		_levy[lr] = nyrkki(ch, lr, [0.0, 0.0, 0.0])
	return _levy[lr]


## Eleen kohde: [ranne, kyynärpään vihje, kämmenen kanta] hahmon avaruudessa.
func _ele_kohde(lr: String, e: Dictionary) -> Array:
	var sd := 1.0 if lr == "_r" else -1.0
	var d: Dictionary = _kasi[lr]
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var l1: float = d.l1
	var l2: float = d.l2
	var pit := (l1 + l2) * KASI_SUORA
	match String(e.laji):
		"sivu":
			# Suora käsi sivulle, nyrkki viereisen olkapäälle (kämmenpuoli alas).
			var k: Vector3 = e.p if e.p != null else olka + Vector3(sd * pit, 0.03 * _k, 0.0)
			var s := (k - olka).normalized()
			return [olka + s * pit, olka + Vector3(0, -0.5, 0.5), Pose.palm_basis(ch, lr, s, Vector3.DOWN)]
		"etu":
			# Suora käsi eteen, kämmen levynä: kämmenselkä ulos (vasemmalla kädellä vasemmalle), peukalo päällimmäisenä.
			var karki: Vector3 = e.p if e.p != null else olka + Vector3(0, 0, -(pit + float(d.sormi)))
			var s2 := (karki - olka).normalized()
			var ulottuma := clampf((karki - olka).length() - float(d.sormi), pit * 0.6, pit)
			return [olka + s2 * ulottuma, olka + Vector3(sd * 0.3, -0.5, 0.2), Pose.palm_basis(ch, lr, s2, Vector3(-sd, 0, 0))]
		"tervehdys":
			# Sormenpäät lakin reunaan ohimolle; olkavarsi sivulle etuviistoon niin korkealle, että kyynärvarsi ja käsi
			# ovat samassa linjassa (puolitushaku olkavarren nousukulmalle).
			var ohimo := _ohimo(lr)
			var etu: float = TERV_ETU
			var sivu := Vector3(sd * cos(etu), 0, -sin(etu))
			var kasi_pit: float = l2 + float(d.sormi)
			# Kyynärpää ei koukistu yli rajan: jos ohimo on olkapäästä liian lähellä (lyhyt kaula, pitkä käsi), sormenpäät
			# jäävät lakin reunan viereen ulommas.
			var lahin := sqrt(l1 * l1 + kasi_pit * kasi_pit + 2.0 * l1 * kasi_pit * cos(TERV_KOUKKU))
			for i in 8:
				if ohimo.distance_to(olka) >= lahin:
					break
				ohimo.x += sd * 0.005 * _k
			var lo := deg_to_rad(-70.0)
			var hi := deg_to_rad(45.0)
			for i in 14:
				var mid := (lo + hi) * 0.5
				if (olka + (sivu * cos(mid) + Vector3.UP * sin(mid)) * l1).distance_to(ohimo) > kasi_pit:
					lo = mid
				else:
					hi = mid
			var ky := olka + (sivu * cos(hi) + Vector3.UP * sin(hi)) * l1
			var s3 := (ohimo - ky).normalized()
			# Kämmen alaspäin: kohtisuoraan kyynärvarteen (käsi ja kyynärvarsi samassa linjassa, ranne suorana).
			var alas := (Vector3.DOWN - s3 * Vector3.DOWN.dot(s3)).normalized()
			alas = Basis(s3, sd * TERV_KIERTO) * alas
			return [ky + s3 * l2, ky, Pose.palm_basis(ch, lr, s3, alas)]
		"vapaa":
			return e.p
	return []


## Tervehdyksen sormenpäiden kohde hahmon avaruudessa: lakin alareuna ohimolla (lakin verkon mitoista), ilman lakkia
## pään luusta mitattu ohimo.
func _ohimo(lr: String) -> Vector3:
	var sd := 1.0 if lr == "_r" else -1.0
	if lakki != null and _lk.is_empty() and lakki is MeshInstance3D and (lakki as MeshInstance3D).mesh != null:
		var m := _lakin_mitat()
		var xf: Transform3D = Pose.rel_xf(lakki, ch)
		return xf * Vector3(sd * (float(m.r) + 0.012) * cos(TERV_REUNA), -0.004, -(float(m.taka) + 0.012) * sin(TERV_REUNA))
	var paa: Vector3 = ch.bone_position("Head")
	return paa + (ch.bone_delta("Head") * Vector3(sd * TERV_OHIMO.x, TERV_OHIMO.y, TERV_OHIMO.z)) * _k


## Käden pituus ranteesta keskisormen päähän (hahmon avaruuden metreinä), lepoasennon luista.
func _kaden_pituus(lr: String) -> float:
	var sk: Skeleton3D = ch.skeleton
	var ed := sk.find_bone("hand" + lr)
	if ed < 0:
		return 0.18 * _k
	var pit := 0.0
	for nimi: String in ["middle_01", "middle_02", "middle_03", "middle_04_leaf"]:
		var bi := sk.find_bone(nimi + lr)
		if bi < 0:
			continue
		pit += sk.get_bone_global_rest(ed).origin.distance_to(sk.get_bone_global_rest(bi).origin)
		ed = bi
	return pit * _k


# --- Lakkiotteet -----------------------------------------------------------------------------------------------------

func _lakin_mitat() -> Dictionary:
	if _lakkimitat.is_empty():
		_lakkimitat = lakin_mitat(lakki)
	return _lakkimitat


## Päähineen mitat sen omassa avaruudessa (pohjan keskikohta origossa, -Z = etu): etu = lipan kärki (z), taka = takareuna (z),
## r = reunan säde sivusuunnassa. Säde mitataan takapuoliskosta, koska lipan kulmat ovat päätä leveämmät.
static func lakin_mitat(paahine: Node3D) -> Dictionary:
	var m := {"etu": -0.15, "taka": 0.1, "r": 0.088, "kork": 0.11, "profiili": PackedFloat32Array()}
	if paahine is MeshInstance3D and (paahine as MeshInstance3D).mesh != null:
		var verkko := (paahine as MeshInstance3D).mesh
		var bb := verkko.get_aabb()
		var r := 0.0
		for i in verkko.get_surface_count():
			var pts: PackedVector3Array = verkko.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for q in pts:
				if q.z >= 0.0:
					r = maxf(r, absf(q.x))
		# Profiili: kuvun sivusäde tasaisin välein reunasta laelle (tyhjät välit täytetään interpoloimalla).
		var n := 12
		var prof := PackedFloat32Array()
		prof.resize(n + 1)
		prof.fill(-1.0)
		for i in verkko.get_surface_count():
			var pts2: PackedVector3Array = verkko.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for q in pts2:
				if q.z >= 0.0 and q.y >= 0.0:
					var k := roundi(q.y / bb.end.y * n)
					prof[k] = maxf(prof[k], absf(q.x))
		prof[0] = r
		prof[n] = 0.0
		var ed := 0
		for k in range(1, n + 1):
			if prof[k] >= 0.0:
				for j in range(ed + 1, k):
					prof[j] = lerpf(prof[ed], prof[k], float(j - ed) / (k - ed))
				ed = k
		m = {"etu": bb.position.z, "taka": bb.end.z, "r": r if r > 0.0 else bb.size.x * 0.5, "kork": bb.end.y, "profiili": prof}
	return m


## Lakin paikka vyötäröllä vartalon edessä (hahmon avaruus), oppaan kuvan 13 mukaan: kupu eteenpäin, aukko vartaloon
## päin, lippa (lakkimerkki) oikealle. Lakki riippuu vasemman käden otteesta yläreunastaan: korkeus tulee vasemman
## kyynärvarren asennosta (lähes vaakasuorassa vatsan edessä) ja etäisyys marssin etunyrkille sovitetusta vatsan pinnasta.
func _lakki_vyolla(paassa: Transform3D) -> Transform3D:
	var lantio: Vector3 = ch.bone_position("pelvis")
	var olka: Vector3 = ch.bone_position("upperarm_l")
	var kd: Dictionary = _kasi["_l"]
	var mk := paassa.basis.get_scale().y
	var b := Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)).scaled(Vector3.ONE * mk)
	var etu: float = kd.get("etu_f", -0.2 * _k)
	var ranne_y: float = olka.y - float(kd.l1) - float(kd.l2) * LK_KYYNAR
	var kasi: Vector3 = _lakin_vasen(mk).kasi
	return Transform3D(b, Vector3(lantio.x + LK_PAIKKA.x * _k, ranne_y - kasi.y + LK_PAIKKA.y * _k, lantio.z + etu + LK_PAIKKA.z * _k))


func _lakki_valissa(a: Transform3D, b: Transform3D, e: float) -> Transform3D:
	var mk := a.basis.get_scale().y
	var q := a.basis.orthonormalized().get_rotation_quaternion().slerp(b.basis.orthonormalized().get_rotation_quaternion(), e)
	return Transform3D(Basis(q).scaled(Vector3.ONE * mk), a.origin.lerp(b.origin, e) + Vector3(0, 0, -0.1 * _k) * sin(PI * e))


## Käden paikka lakissa: oikea lipan keskellä (s = 0 lakki päässä: sormet lipan poikki vasemmalle, kämmen alas; s = 1 lakki
## vyötäröllä: sormet vasemmalle, kämmen vartaloon päin), vasen lakin yläreunassa: kämmen ylöspäin, sormet lakin sisällä
## reunan alla ja peukalo reunan päällä (opas: "peukalo jää lakin reunan päälle ja muut sormet alle").
func _lakki_kasi(lr: String, xf: Transform3D, s: float) -> Array:
	var m := _lakin_mitat()
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var kp: float = _kasi[lr].sormi
	if lr == "_r":
		var lippa: Vector3 = xf * Vector3(0, 0.012, float(m.etu) + 0.02)
		var sormet := Vector3(-1, 0, 0.12).normalized()
		var sisaan := Vector3(0, -1, 0).slerp(Vector3(0, -0.2, 1).normalized(), s)
		var ranne := lippa - sormet * kp * 0.55 - sisaan * 0.012 * _k
		return [ranne, olka + Vector3(0.5, lerpf(0.0, -0.5, s), lerpf(-0.1, 0.4, s)), Pose.palm_basis(ch, lr, sormet, sisaan)]
	# Vasen: lakin seinän yläosa jää peukalon (päällä) ja suorien sormien (alla, lakin sisällä) väliin.
	var v := _lakin_vasen(xf.basis.get_scale().y)
	return [xf.origin + (v.kasi as Vector3), olka + Vector3(-0.3, -0.6, 0.3), v.kanta]


## Levyote lakin reunasta tai lipasta: sormet suorina levyn toisella puolella ja peukalo vastassa toisella.
func _lakki_ote(lr: String) -> Dictionary:
	return _lakin_vasen(lakki.global_basis.get_scale().y).rots if lr == "_l" else _reunaote(lr).rots


## Vasen käsi lakissa vyötäröllä: {rots, kasi (käden luun paikka lakin reunan keskipisteestä, hahmon avaruus), kanta}. Lakki
## on kupu (akseli eteen, aukko vartaloon päin) ja sormet menevät sen sisään lähes akselin suuntaan. Haetaan käden kallistus,
## syvyys, sivupaikka ja peukalon asento niin, että kaikki sormet jäävät kaarevan kuvun sisään (kapenee laelle: lakin
## profiili mitataan verkosta) ja peukalon kärki on reunan ulkopinnalla.
func _lakin_vasen(mk: float) -> Dictionary:
	if _reuna.has("lakki"):
		return _reuna["lakki"]
	var avain := "%s|%.4f|%.4f" % [_avain, float(_lakin_mitat().r) * mk, _k]
	if _lakkikadet.has(avain):
		_reuna["lakki"] = _lakkikadet[avain]
		return _reuna["lakki"]
	var suora := _levy_sormet("_l")
	var prof: PackedFloat32Array = _lakin_mitat().profiili
	var kork: float = float(_lakin_mitat().kork) * mk
	var r: float = float(_lakin_mitat().r) * mk
	var out := {"rots": suora, "kasi": Vector3(-0.05, r - 0.03, 0.09) * _k, "kanta": Pose.palm_basis(ch, "_l", LK_SORMET.normalized(), Vector3.UP)}
	var fr := Ote.hand_frame(ch.skeleton, "_l")
	var g: Dictionary = Ote.solve(ch, "_l", 0.02, {"oblique": 0.0, "spread": 0.3})
	if fr.is_empty() or g.is_empty() or prof.is_empty():
		_reuna["lakki"] = out
		return out
	var hs: float = float(fr.len) / Ote.HAND_REF * _k
	var sormet: Array[Vector3] = []  # nivelet ja kärjet käden luun avaruudessa (m)
	for f: String in ["index", "middle", "ring", "pinky"]:
		var nv := _nivelet_kadessa(f, "_l", suora)
		for j in range(1, nv.size()):
			sormet.append((nv[j] as Vector3) * _k)
	var peukalot: Array = []  # [kierrot, kärki käden avaruudessa]
	for i in 21:
		var rots := {}
		for bi: int in suora:
			var q: Quaternion = suora[bi]
			rots[bi] = q.slerp(g.rots[bi], i / 20.0) if ch.skeleton.get_bone_name(bi).begins_with("thumb") and (g.rots as Dictionary).has(bi) else q
		var pn := _nivelet_kadessa("thumb", "_l", rots)
		peukalot.append([rots, (pn[pn.size() - 1] as Vector3) * _k])
	var akseli := LK_SORMET.cross(Vector3.UP).normalized()
	var paras := INF
	for kp in 8:
		var kallistus := deg_to_rad(kp * 5.0)
		var kierto := Basis(akseli, -kallistus)
		var b := Pose.palm_basis(ch, "_l", kierto * LK_SORMET.normalized(), kierto * Vector3.UP)
		var ps: Array[Vector3] = []
		var karjin := INF
		var kx := 0.0
		for q: Vector3 in sormet:
			ps.append(b * q)
			karjin = minf(karjin, (b * q).z)
			kx += (b * q).x / sormet.size()
		for zi in 6:
			var z0 := -lerpf(0.05 * _k, kork - (Ote.FINGER_R * hs + 0.003), zi / 5.0) - karjin
			for x in 21:
				var x0 := -kx + (x - 10) * 0.005 * _k
				var y0 := INF
				for q: Vector3 in ps:
					var u := x0 + q.x
					var sade := _lakin_sade(prof, kork, mk, -(z0 + q.z)) - Ote.FINGER_R * hs
					y0 = minf(y0, (sqrt(sade * sade - u * u) if sade > absf(u) else -1.0) - q.y)
				if y0 < -0.5:
					continue
				for pe: Array in peukalot:
					var pk: Vector3 = b * (pe[1] as Vector3)
					var syv := -(z0 + pk.z)
					var rako := Vector2(x0 + pk.x, y0 + pk.y).length() - r - Ote.THUMB_R * hs
					var virhe := absf(rako - 0.001) + maxf(0.0, -rako) * 2.0 + absf(syv - LK_SISAAN * _k) * 0.3 + absf(x0 + kx) * 0.05 + absf(kallistus - LK_KYYNAR) * 0.01
					if virhe < paras:
						paras = virhe
						out = {"rots": pe[0], "kasi": Vector3(x0, y0, z0), "kanta": b, "rako": rako, "kallistus": kallistus, "syvyys": -(z0 + karjin), "peukalo": syv}
	if loki:
		print("SULKEIS %s vasen käsi lakissa: peukalon rako seinään %.1f mm ja %.0f mm reunasta, sormet %.0f mm sisään (kupu %.0f mm), kallistus %.0f°, käsi %s" % [ch.name,
			float(out.get("rako", 0.0)) * 1000.0, float(out.get("peukalo", 0.0)) * 1000.0, float(out.get("syvyys", 0.0)) * 1000.0, kork * 1000.0,
			rad_to_deg(float(out.get("kallistus", 0.0))), str((out.kasi as Vector3).snapped(Vector3.ONE * 0.001))])
	_reuna["lakki"] = out
	_lakkikadet[avain] = out
	return out


## Lakin sisäsäde syvyydellä d reunasta (m, hahmon avaruus): profiilista kankaan paksuus pois; reunuksen kohdalla on lisäksi läppä.
func _lakin_sade(prof: PackedFloat32Array, kork: float, mk: float, d: float) -> float:
	if d >= kork:
		return 0.0
	var u := clampf(d / kork, 0.0, 1.0) * (prof.size() - 1)
	var i := mini(int(u), prof.size() - 2)
	return (lerpf(prof[i], prof[i + 1], u - i) - (0.006 if d < 0.055 * mk else 0.002)) * mk


## Levyote lasketaan sormien nivelistä: {rots, p}. p = levyn kohta peukalon kärjen alla käden luusta (m, käden luun kanta).
## Peukalon asento haetaan suorasta otteen ratkaisun peukaloon niin, että peukalon ja etusormen pintojen väliin mahtuu levy.
func _reunaote(lr: String) -> Dictionary:
	if _reuna.has(lr):
		return _reuna[lr]
	var suora := _levy_sormet(lr)
	var out := {"rots": suora, "p": Vector3.ZERO}
	var fr := Ote.hand_frame(ch.skeleton, lr)
	var g: Dictionary = Ote.solve(ch, lr, 0.02, {"oblique": 0.0, "spread": 0.3})
	if fr.is_empty() or g.is_empty():
		_reuna[lr] = out
		return out
	var hs: float = float(fr.len) / Ote.HAND_REF
	var paras := INF
	for i in 21:
		var w := i / 20.0
		var rots := {}
		for bi: int in suora:
			var q: Quaternion = suora[bi]
			rots[bi] = q.slerp(g.rots[bi], w) if ch.skeleton.get_bone_name(bi).begins_with("thumb") and (g.rots as Dictionary).has(bi) else q
		var sormi := _nivelet_kadessa("index", lr, rots)
		var peukalo := _nivelet_kadessa("thumb", lr, rots)
		var ylin := -INF  # sormen kämmenpuolen pinta kämmenen normaalin suunnassa
		for q: Vector3 in sormi:
			ylin = maxf(ylin, q.dot(fr.n) + Ote.FINGER_R * hs)
		var karki: Vector3 = peukalo[peukalo.size() - 1]
		var rako := karki.dot(fr.n) - Ote.THUMB_R * hs - ylin
		var virhe := absf(rako - LEVY_RAKO / _k)
		if virhe < paras:
			paras = virhe
			var n: Vector3 = fr.n
			out = {"rots": rots, "p": (karki + n * (ylin + rako * 0.5 - karki.dot(n))) * _k, "rako": rako * _k}
	if loki:
		print("SULKEIS %s levyote %s: peukalon ja etusormen väli %.1f mm, levyn kohta kädestä %s" % [ch.name, lr, float(out.rako) * 1000.0, str(out.p)])
	_reuna[lr] = out
	return out


## Sormen nivelet ja kärki käden luun avaruudessa (luurangon mitoissa), kun sormien paikalliset kierrot ovat rots.
func _nivelet_kadessa(sormi: String, lr: String, rots: Dictionary) -> Array:
	var sk: Skeleton3D = ch.skeleton
	var x := Transform3D()
	var out: Array = []
	for n: String in ["01", "02", "03"]:
		var bi := sk.find_bone("%s_%s%s" % [sormi, n, lr])
		if bi < 0:
			continue
		var lepo := sk.get_bone_rest(bi)
		x = x * Transform3D(Basis(rots[bi] as Quaternion) if rots.has(bi) else lepo.basis, lepo.origin)
		out.append(x.origin)
	var karki := sk.find_bone("%s_04_leaf%s" % [sormi, lr])
	if karki >= 0:
		out.append(x * sk.get_bone_rest(karki).origin)
	return out


func _lakki_paivita(delta: float) -> void:
	var d: Dictionary = _lk
	var suunta := int(d.suunta)
	var koti: Node3D = d.koti
	var paassa: Transform3D = Pose.rel_xf(koti, ch) * (d.koti_xf as Transform3D)
	var vyo := _lakki_vyolla(paassa)
	if suunta == 0:  # lakki vasemmassa kädessä
		lakki.transform = vyo
		_ele_vapaa("_l", _lakki_kasi("_l", vyo, 1.0), LK_T[2], _lakki_ote("_l"))
		return
	d.t = float(d.t) + delta
	var vaihe_nyt := int(d.vaihe)
	var u := clampf(float(d.t) / float(LK_T[vaihe_nyt]), 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, u)
	if suunta > 0:
		match vaihe_nyt:
			0:  # oikea käsi lippaan
				_ele_vapaa("_r", _lakki_kasi("_r", paassa, 0.0), LK_T[0], _lakki_ote("_r"))
			1:  # lakki päästä vyötärölle
				if lakki.get_parent() != ch:
					lakki.get_parent().remove_child(lakki)
					ch.add_child(lakki)
				var xf := _lakki_valissa(paassa, vyo, e)
				lakki.transform = xf
				if e > 0.25:  # lakki on irti päästä: tukka nousee sen alta
					ch.tukka_vapaaksi(true)
				_ele_vapaa("_r", _lakki_kasi("_r", xf, e), LK_T[0], _lakki_ote("_r"))
			2:  # vasen käsi reunaan
				lakki.transform = vyo
				_ele_vapaa("_r", _lakki_kasi("_r", vyo, 1.0), LK_T[0], _lakki_ote("_r"))
				_ele_vapaa("_l", _lakki_kasi("_l", vyo, 1.0), LK_T[2], _lakki_ote("_l"))
			3:  # oikea käsi asennon paikalle
				lakki.transform = vyo
				_ele_vapaa("_l", _lakki_kasi("_l", vyo, 1.0), LK_T[2], _lakki_ote("_l"))
				_ele_lopeta("_r", ["vapaa"], LK_T[3])
		if u >= 1.0:
			d.vaihe = vaihe_nyt + 1
			d.t = 0.0
			if vaihe_nyt == 3:
				d.suunta = 0
		return
	match vaihe_nyt:
		0:  # oikea käsi lippaan (lakki vyötäröllä)
			lakki.transform = vyo
			_ele_vapaa("_l", _lakki_kasi("_l", vyo, 1.0), LK_T[2], _lakki_ote("_l"))
			_ele_vapaa("_r", _lakki_kasi("_r", vyo, 1.0), LK_T[0], _lakki_ote("_r"))
		1:  # lakki päähän, vasen käsi asennon paikalle
			var xf2 := _lakki_valissa(paassa, vyo, 1.0 - e)
			lakki.transform = xf2
			if e > 0.75:
				ch.tukka_vapaaksi(false)
			_ele_vapaa("_r", _lakki_kasi("_r", xf2, 1.0 - e), LK_T[0], _lakki_ote("_r"))
			_ele_lopeta("_l", ["vapaa"], LK_T[3])
		2:  # oikea käsi asennon paikalle
			if lakki.get_parent() != koti:
				lakki.get_parent().remove_child(lakki)
				koti.add_child(lakki)
				lakki.transform = d.koti_xf
			_ele_lopeta("_r", ["vapaa"], LK_T[3])
	if u >= 1.0:
		d.vaihe = vaihe_nyt + 1
		d.t = 0.0
		if vaihe_nyt == 2:
			_lk = {}


# --- Sivuaskel ja ojentautumisen siirtymä ---------------------------------------------------------------------------

## Jalkapari siirtyy vektorin d.v verran (hahmon avaruus): ensin toinen jalka, sitten toinen viereen; vartalo kulkee
## jalkojen puolivälissä. Sivuaskeleessa jalka nousee, ojentautumisessa liukuu maata pitkin.
func _sivuta(delta: float) -> void:
	var d: Dictionary = _sv
	var T: float = d.T
	d.t = float(d.t) + delta
	var t: float = d.t
	var u1 := smoothstep(0.0, 1.0, clampf(t / T, 0.0, 1.0))
	var u2 := smoothstep(0.0, 1.0, clampf((t - T) / T, 0.0, 1.0))
	var ub := (u1 + u2) * 0.5
	var v: Vector3 = d.v
	var maailma: Vector3 = Basis(Vector3.UP, ch.rotation.y) * v
	ch.position = (d.p0 as Vector3) + maailma * ub
	var eka: String = d.eka
	var toka := "_l" if eka == "_r" else "_r"
	var nosto: float = float(d.nosto) * _k
	var pe: Vector3 = (_j[eka].asento as Vector3) + v * (u1 - ub)
	var pt: Vector3 = (_j[toka].asento as Vector3) + v * (u2 - ub)
	_korkeus({eka: pe, toka: pt})
	_jalka_ik(eka, pe + Vector3(0, sin(PI * u1) * nosto, 0), Basis(Vector3.UP, VARVAS if eka == "_l" else -VARVAS))
	_jalka_ik(toka, pt + Vector3(0, sin(PI * u2) * nosto, 0), Basis(Vector3.UP, VARVAS if toka == "_l" else -VARVAS))
	_aseta_kadet_seisten(0.0)
	if t >= 2.0 * T:
		ch.position = (d.p0 as Vector3) + maailma
		d.n = int(d.n) - 1
		if int(d.n) > 0:
			d.t = 0.0
			d.p0 = ch.position
		else:
			_sv = {}
			tila = "asento"
			_wl = 0.0
			_aseta_jalat(0.0)
			if aani and nosto > 0.0:
				Sfx.play("step_hard", -6.0)


# --- Eteneminen, askellus ja matkaan sovitettu marssi ---------------------------------------------------------------

## Hahmo etenee matkan ds: suoraan, kaarron ympyrää (kaarre) tai polkua pitkin (_pl).
func _etene(ds: float, perus := -1.0) -> void:
	if ohjaus.is_valid() and bool(ohjaus.call(self, perus if perus >= 0.0 else ds)):
		matka += ds
		return
	if not kaarre.is_empty():
		var kes: Vector3 = kaarre.keski
		var rv := ch.position - kes
		rv.y = 0.0
		var dth := ds / maxf(rv.length(), 0.05) * float(kaarre.suunta)
		var uusi := kes + Basis(Vector3.UP, dth) * rv
		ch.position = Vector3(uusi.x, ch.position.y, uusi.z)
		ch.rotation.y += dth
		kaarre.kulma = float(kaarre.get("kulma", 0.0)) + absf(dth)
	elif _pl.size() >= 2:
		var pos := Vector2(ch.position.x, ch.position.z)
		while _polku_i < _pl.size() - 2:
			var a := Vector2(_pl[_polku_i].x, _pl[_polku_i].z)
			var b := Vector2(_pl[_polku_i + 1].x, _pl[_polku_i + 1].z)
			var c := Vector2(_pl[_polku_i + 2].x, _pl[_polku_i + 2].z)
			var ab := b - a
			# Mutkaan käännytään kaarresäteen vaatiman matkan päästä kulmasta (R * tan(kulma / 2)).
			var mutka := absf(ab.angle_to(c - b))
			if (b - pos).dot(ab.normalized()) > KAARTO_R * tan(mutka * 0.5):
				break
			_polku_i += 1
		var a2 := Vector2(_pl[_polku_i].x, _pl[_polku_i].z)
		var b2 := Vector2(_pl[_polku_i + 1].x, _pl[_polku_i + 1].z)
		var dir := (b2 - a2).normalized()
		var tahtain := a2 + dir * ((pos - a2).dot(dir) + ENNAKKO)
		var haluttu := atan2(-(tahtain.x - pos.x), -(tahtain.y - pos.y))
		var maxk := ds / KAARTO_R
		ch.rotation.y += clampf(wrapf(haluttu - ch.rotation.y, -PI, PI), -maxk, maxk)
		var y2 := ch.rotation.y
		ch.position += Vector3(-sin(y2), 0, -cos(y2)) * ds
	else:
		var y := ch.rotation.y
		ch.position += Vector3(-sin(y), 0, -cos(y)) * ds
	matka += ds


## Jäljellä oleva matka pysähdyskohtaan (matkaan sovitettu marssi tai polku).
func _jaljella() -> float:
	if _pl.size() < 2:
		return _matka_kohde - matka
	var pos := Vector2(ch.position.x, ch.position.z)
	var a := Vector2(_pl[_polku_i].x, _pl[_polku_i].z)
	var b := Vector2(_pl[_polku_i + 1].x, _pl[_polku_i + 1].z)
	var jalj := (b - pos).dot((b - a).normalized())
	for i in range(_polku_i + 1, _pl.size() - 1):
		jalj += Vector2(_pl[i + 1].x - _pl[i].x, _pl[i + 1].z - _pl[i].z).length()
	return jalj


## Jalan isku maahan marssissa: askelmäärän ja matkan mukaan sovitettu pysähdys.
func _isku(vasen: bool) -> void:
	if _askelia > 0 and not vasen and vasen_n + oikea_n >= _askelia - 2:
		_seis = true
	if _matka_kohde <= 0.0:
		return
	# Pysähdys alkaa vasemman jalan iskusta: vartalo etenee vielä matkan c0 + c1 * ak (vasen jalka on sen verran edellä
	# asennon paikkaansa). Valitaan askelmäärä n siihen iskuun ja askelkerroin ak niin, että n * askel * ak + c0 + c1 * ak
	# on jäljellä oleva matka; lähinnä täyttä askelta oleva kelpaa.
	var a := _askel()
	var jalj := _jaljella()
	var zc: float = _j.tab_zc["_l"]
	var c0: float = (_j["_l"].asento as Vector3).z - zc
	var c1: float = zc - (_taulu2("_l", 0.0)[0] as Vector3).z
	if vasen and absf(jalj - (c0 + c1 * _ak)) < 0.07:
		if loki:
			print("SULKEIS %s pysähdys matkaan: jäännös %.0f mm, askelkerroin %.2f" % [ch.name, (jalj - (c0 + c1 * _ak)) * 1000.0, _ak])
		_seis = true
		return
	var paras_ak := -1.0
	var paras_e := INF
	var paras_n := 0
	for n in range(2 if vasen else 1, maxi(16, ceili(jalj / (a * 0.9)) + 2), 2):
		var ak := (jalj - c0) / (float(n) * a + c1)
		var e := absf(ak - 1.0) + (0.25 if ak > 1.0 else 0.0)
		if ak > 0.4 and ak < 1.2 and e < paras_e:
			paras_e = e
			paras_ak = ak
			paras_n = n
	# Pysähdysaskel: vasen jalka astuu suoraan asennon kohdalle sivusuunnassa (vartalo ei siirry sivulle pysähtyessä).
	_viimeinen = paras_n == 1
	if paras_ak < 0.0:  # liian lähellä sovitettavaksi: pysähdys seuraavalla vasemmalla, loppu tasataan pysähdysaskeleessa
		_seis = true
	else:
		_ak = paras_ak


## Marssin animaation nilkan paikka ja jalkaterän asento koko kierrokselta (vaihe 0..1, 0 = vasen jalka osuu maahan).
func _taulu2(lr: String, v: float) -> Array:
	var tab: Array = _j.tab2[lr]
	var n := tab.size()
	var x := fposmod(v, 1.0) * float(n)
	var i := int(x) % n
	var a: Array = tab[i]
	var b: Array = tab[(i + 1) % n]
	return [(a[0] as Vector3).lerp(b[0], x - floorf(x)), Basis((a[1] as Basis).get_rotation_quaternion().slerp((b[1] as Basis).get_rotation_quaternion(), x - floorf(x)))]


## Askellus: jalka lukitaan iskussa maahan (paikka ja suunta maailmassa) ja pysyy siinä tukivaiheen, sitten heilahtaa
## seuraavaan iskukohtaan, joka on animaation iskukohta askelkertoimella lyhennettynä. Näin jalat eivät luista, kun askel
## on lyhyempi kuin animaatiossa (puolin askelin, kaarron sisäreuna) tai hahmo kääntyy. Puolin askelin jalka nousee
## korkeammalle.
func _jalat_pros(v: float, delta: float) -> void:
	var inv := ch.transform.affine_inverse()
	var nosto := INF
	for lr: String in ["_l", "_r"]:
		var oma := 0.0 if lr == "_l" else 0.5
		var f := fposmod(v - oma, 1.0)  # 0 = tämän jalan isku
		var jp: Dictionary = _pros[lr]
		var t := _taulu2(lr, v)
		var zc: float = _j.tab_zc[lr]
		var pi: Vector3 = _taulu2(lr, oma)[0]
		var kohde := Vector3(pi.x, pi.y, zc + (pi.z - zc) * _ak)
		if _viimeinen and lr == "_l":
			kohde.x = (_j[lr].asento as Vector3).x
		if jp.is_empty():
			jp.w = ch.transform * (t[0] as Vector3)
			jp.yaw = ch.rotation.y
			# Tukijalka lukitaan heti siihen, missä se on; kesken heilahduksen oleva jalka siirtyy askellukseen vähitellen.
			jp.n = 1.0 if f <= TUKI or not _jh.is_empty() else 0.0
		elif f < float(jp.ed) - 0.5:
			jp.w = ch.transform * kohde
			jp.yaw = ch.rotation.y
		jp.ed = f
		var p: Vector3
		var rot: Basis = t[1]
		if f <= TUKI:
			p = inv * (jp.w as Vector3)
			p.y = (t[0] as Vector3).y
			rot = Basis(Vector3.UP, float(jp.yaw) - ch.rotation.y) * rot
			# Lyhyellä askeleella tukijalka on lähempänä lonkan alla kuin animaatiossa: lantio nousee niin, että jalka on yhtä
			# suora kuin animaatiossa. Muuten puolin askelin marssittaisiin kyykyssä.
			var lonkka: Vector3 = ch.bone_position("thigh" + lr)
			var ha := lonkka.y - _pros_y - p.y
			var za := (t[0] as Vector3).z - lonkka.z
			var zl := p.z - lonkka.z
			nosto = minf(nosto, sqrt(maxf(za * za + ha * ha - zl * zl, 0.0)) - ha)
		else:
			var u := (f - TUKI) / (1.0 - TUKI)
			var alku: Vector3 = inv * (jp.w as Vector3)
			alku.y = (_taulu2(lr, oma + TUKI)[0] as Vector3).y
			p = alku.lerp(kohde, smoothstep(0.0, 1.0, u)) + Vector3(0, sin(PI * u) * (NOSTO + (1.0 - minf(_ak, 1.0)) * 2.0 * POLVI_NOSTO) * _k, 0)
		jp.n = move_toward(float(jp.n), 1.0, delta / 0.15)
		_jalka_ik(lr, p, rot, _pros_w * float(jp.n))
		ch.set_ik_weight("leg" + lr, _pros_w * float(jp.n))
	_pros_y = move_toward(_pros_y, clampf(nosto, 0.0, 0.07 * _k) * _pros_w if nosto < INF else 0.0, delta * 0.35)
	ch.model.position.y += _pros_y


func _pros_lopeta() -> void:
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("leg" + lr)
		ch.set_override("thigh" + lr, Vector3.UP, 0.0)
	_pros = {"_l": {}, "_r": {}}
	_pros_w = 0.0
	_pros_y = 0.0


# --- Tahtijuoksu -----------------------------------------------------------------------------------------------------

func _juoksun_askel() -> float:
	return juoksuaskel if juoksuaskel > 0.0 else JUOKSU_ASKEL * _k


## Juoksun animaation mitat (kerran vartalon muotoa kohti): vasemman jalan iskun vaihe, animaation oma askelpituus
## (tukijalan nopeudesta), mallin korkeus, jolla saappaan alin kohta käy maassa, ja nilkkojen radat koko kierrokselta.
## Animaatio on vauhdikas juoksu (askel n. 2,6 m): tahtijuoksussa jalkojen rata skaalataan pituussuunnassa askeleen
## mittaan ja jalat asetetaan IK:lla, jolloin tukijalka pysyy maassa paikallaan, kun vauhti on askel x tahti.
func _mittaa_juoksu() -> void:
	if _j.has("juoksu"):
		return
	if _juoksumuisti.has(_avain):
		_j.juoksu = _juoksumuisti[_avain]
		return
	var sk: Skeleton3D = ch.skeleton
	var nyk := String(ch.current())
	var kohta: float = ch.anim.current_animation_position
	var y_ennen: float = ch.model.position.y
	for lr: String in ["_l", "_r"]:
		ch.clear_ik_chain("leg" + lr)
		ch.set_override("thigh" + lr, Vector3.UP, 0.0)
	ch.play(JUOKSU, 0.0)
	var y_anim: float = ch.model.position.y
	var pit: float = ch.anim_length(JUOKSU)
	var tm: Transform3D = ch.model.transform * sk.transform
	var n := 32
	var tab := {"_l": [], "_r": []}
	var alin := INF
	for i in n:
		ch.anim.seek(float(i) / float(n) * pit, true)
		ch.refresh_pose()
		for lr: String in ["_l", "_r"]:
			for luu: String in ["calf", "ball"]:
				var tl: Transform3D = tm * sk.get_bone_global_pose(sk.find_bone(luu + lr))
				for q: Vector3 in (_j[lr].get("pohja_" + luu, PackedVector3Array()) as PackedVector3Array):
					alin = minf(alin, (tl * q).y)
			var gi := sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis.orthonormalized()
			(tab[lr] as Array).append([ch.bone_position("foot" + lr), (_tb * gi) * (_j[lr].f0 as Basis).inverse(), ch.bone_position("thigh" + lr)])
	if alin == INF:
		alin = 0.0
	# Tukivaihe: vasen nilkka matalalla ja liikkuu taaksepäin. Isku = tukivaiheen alku, askel = tukivaiheen keskinopeus.
	var ymin := INF
	for i in n:
		ymin = minf(ymin, (tab["_l"][i][0] as Vector3).y)
	var tuki: Array = []  # peräkkäiset näytteet (alkaen etummaisesta)
	var i0 := 0
	for i in n:
		if (tab["_l"][i][0] as Vector3).z < (tab["_l"][i0][0] as Vector3).z:
			i0 = i
	for k in n:
		var a: Vector3 = tab["_l"][(i0 + k) % n][0]
		var b: Vector3 = tab["_l"][(i0 + k + 1) % n][0]
		if a.y > ymin + 0.03 * _k:
			if tuki.is_empty():
				continue
			break
		tuki.append((i0 + k) % n)
		if b.z < a.z:
			break
	var askel := 2.6 * _k
	var zc := 0.0
	if tuki.size() >= 3:
		var z0: float = (tab["_l"][tuki[0]][0] as Vector3).z
		var z1: float = (tab["_l"][tuki[tuki.size() - 1]][0] as Vector3).z
		askel = (z1 - z0) / float(tuki.size() - 1) * float(n) * 0.5
		zc = (z0 + z1) * 0.5
	# Askel on animaation askelta lyhyempi, joten jalat yltävät maahan ylempää: lantio nousee, kunnes jokin jalka on
	# pisimmillään JUOKSU_JALKA jalan mitasta. Muuten juostaisiin kyykyssä.
	var nosto := 0.12 * _k
	var kerroin := _juoksun_askel() / askel
	for lr: String in ["_l", "_r"]:
		var jalka := _jalan_mitta(lr)
		for i in n:
			var q: Vector3 = tab[lr][i][0]
			var h: Vector3 = tab[lr][i][2]
			var dz := zc + (q.z - zc) * kerroin - h.z
			var dx := q.x - h.x
			nosto = minf(nosto, sqrt(maxf(pow(jalka * JUOKSU_JALKA, 2.0) - dz * dz - dx * dx, 0.0)) - (h.y - q.y))
			tab[lr][i] = [q - Vector3(0, alin, 0), tab[lr][i][1]]
	nosto = maxf(nosto, 0.0)
	_j.juoksu = {"f": float(tuki[0] if not tuki.is_empty() else i0) / float(n), "askel": askel, "y": y_anim - alin + nosto, "nosto": nosto, "tab": tab, "zc": zc}
	if not (_j["_l"].get("pohja_calf", PackedVector3Array()) as PackedVector3Array).is_empty():
		_juoksumuisti[_avain] = _j.juoksu
	if loki:
		print("SULKEIS %s juoksu: vasen isku vaiheessa %.2f, animaation askel %.2f m (tukivaihe %d näytettä), mallin korkeus %.3f (animaation %.3f, lantion nosto %.3f), kesto %.2f s" % [
			ch.name, float(_j.juoksu.f), askel, tuki.size(), float(_j.juoksu.y), y_anim, nosto, pit])
	ch.play(nyk if nyk != "" else POHJA, 0.0)
	ch.anim.seek(kohta, true)
	ch.model.position.y = y_ennen
	if tila in ["asento", "lepo"]:
		_aseta_jalat(_wl)
	ch.refresh_pose()


## Reiden ja säären yhteismitta (m).
func _jalan_mitta(lr: String) -> float:
	var sk: Skeleton3D = ch.skeleton
	var a := sk.get_bone_global_rest(sk.find_bone("thigh" + lr)).origin
	var b := sk.get_bone_global_rest(sk.find_bone("calf" + lr)).origin
	var c := sk.get_bone_global_rest(sk.find_bone("foot" + lr)).origin
	return (a.distance_to(b) + b.distance_to(c)) * _k


## Juoksun nilkan paikka (rata skaalattuna askeleen mittaan) ja jalkaterän asento vaiheessa v (0 = vasen jalka osuu maahan).
func _juoksutaulu(lr: String, v: float) -> Array:
	var jd: Dictionary = _j.juoksu
	var tab: Array = jd.tab[lr]
	var n := tab.size()
	var x := fposmod(v + float(jd.f), 1.0) * float(n)
	var i := int(x) % n
	var a: Array = tab[i]
	var b: Array = tab[(i + 1) % n]
	var p := (a[0] as Vector3).lerp(b[0], x - floorf(x))
	var zc: float = jd.zc
	p.z = zc + (p.z - zc) * _juoksun_askel() / float(jd.askel)
	return [p, Basis((a[1] as Basis).get_rotation_quaternion().slerp((b[1] as Basis).get_rotation_quaternion(), x - floorf(x)))]


## Juoksu alkaa vaiheesta vaihe0 (0 = vasen jalka osuu maahan, 0,5 = oikea) nopeudella nopeus0 (osuus täydestä).
## mista: "seis" (lähtöaskel paikalta) tai "mars".
func _aloita_juoksu(vaihe0: float, nopeus0: float, mista := "seis") -> void:
	var jd: Dictionary = _j.juoksu
	var pit: float = ch.anim_length(JUOKSU)
	var jalat := {}
	if mista == "seis":
		for lr: String in ["_l", "_r"]:
			jalat[lr] = ch.transform * (_j[lr].asento as Vector3)
	var y0: float = ch.model.position.y
	ch.play(JUOKSU, 0.15, pit * JUOKSU_TAHTI / 2.0 * maxf(nopeus0, 0.3))
	ch.anim.seek(fposmod(float(jd.f) + vaihe0, 1.0) * pit, true)
	ch.model.position.y = y0
	_jx = {"tavoite": "juoksu", "nopeus": nopeus0, "laskuri": -1, "y0": y0, "t": 0.0, "jalat": jalat, "mista": mista, "ka": cos(TAU * vaihe)}
	_lahto = {}
	_seis = false
	_matka_kohde = 0.0
	_askelia = 0
	_pros = {"_l": {}, "_r": {}}
	_pros_w = 0.0
	_pros_y = 0.0
	tila = "juoksu"
	vaihe = vaihe0
	_vaihe_ed = vaihe0


func _juokse(delta: float) -> void:
	var jd: Dictionary = _j.juoksu
	var pit: float = ch.anim_length(JUOKSU)
	var jx: Dictionary = _jx
	jx.t = float(jx.t) + delta
	var tav := String(jx.tavoite)
	# Nopeus: lähdössä kiihdytys ensimmäisen askeleen aikana; käyntiin kaksi ja pysähdykseen kolme askelta hidastaen.
	# Askel pysyy samana ja tahti hidastuu (animaation nopeus seuraa etenemistä: jalat eivät luista).
	var kaynti := (_askel() * TAHTI) / maxf(_juoksun_askel() * JUOKSU_TAHTI, 0.1)
	var kohde := 1.0
	var muutos := JUOKSU_TAHTI * 1.3
	if tav != "juoksu" and int(jx.laskuri) >= 0:
		kohde = kaynti if tav == "kaynti" else 0.55
		muutos = absf(1.0 - kohde) * JUOKSU_TAHTI / (2.0 if tav == "kaynti" else 3.0) * 1.25
	jx.nopeus = move_toward(float(jx.nopeus), kohde, muutos * delta)
	var nop: float = maxf(float(jx.nopeus), 0.05)
	var nopeus_anim := pit * JUOKSU_TAHTI / 2.0 * nop
	ch.play(JUOKSU, 0.15, nopeus_anim)
	_etene(_juoksun_askel() * JUOKSU_TAHTI * nop * delta)
	vaihe = fposmod(ch.anim.current_animation_position / pit - float(jd.f), 1.0)
	ch.model.position.y = lerpf(float(jx.y0), float(jd.y), smoothstep(0.0, 1.0, float(jx.t) / 0.18))
	# Jalat: skaalattu rata IK:lla (animaatio etenee vielä tämän ruudun verran ennen piirtoa). Paikalta lähdettäessä jalat
	# irtoavat maasta vähitellen; lähtöaskeleessa vasen polvi nousee voimakkaasti.
	var ennakko := vaihe + delta * JUOKSU_TAHTI * 0.5 * nop
	var jw := 1.0 - smoothstep(0.0, 1.0, float(jx.t) / 0.16)
	var jalat: Dictionary = jx.jalat
	var inv := ch.transform.affine_inverse()
	for lr: String in ["_l", "_r"]:
		var t := _juoksutaulu(lr, ennakko)
		var p: Vector3 = t[0]
		var rot: Basis = t[1]
		if lr == "_l" and jx.has("lahto"):
			var lu := clampf(float(jx.t) * JUOKSU_TAHTI / 1.1, 0.0, 1.0)
			p.y += JUOKSU_NOSTO * _k * sin(PI * lu)
			p.z -= 0.06 * _k * sin(PI * lu)
			if lu >= 1.0:
				jx.erase("lahto")
		if not jalat.is_empty() and jw > 0.0:
			p = p.lerp(inv * (jalat[lr] as Vector3), jw)
			rot = Basis(rot.get_rotation_quaternion().slerp(Basis(Vector3.UP, VARVAS if lr == "_l" else -VARVAS).get_rotation_quaternion(), jw))
		_jalka_ik(lr, p, rot, 1.0, 1.0 - jw)
	if jw <= 0.0:
		jx.jalat = {}
	# Kädet: asennon tai marssin kädet häivytetään animaation käsiin (koukussa, heiluvat juoksun tahdissa). Asetta pitävä
	# käsi pysyy aseessa.
	var kadet_irti := true
	for lr: String in ["_l", "_r"]:
		if not lr.substr(1) in kadet:
			continue
		if ase != null and bool(ase.pitaa(lr)):
			_kw[lr] = 1.0
			kadet_irti = false
			continue
		_kw[lr] = move_toward(float(_kw[lr]), 0.0, delta / 0.16)
		if float(_kw[lr]) > 0.0:
			kadet_irti = false
		elif not jx.has("irti" + lr):
			ch.clear_ik_chain("arm" + lr)
			jx["irti" + lr] = true
	if not kadet_irti:
		if String(jx.mista) == "mars":
			_aseta_kadet_marssi(float(jx.ka), 1.0)
		else:
			_aseta_kadet_seisten(0.0)
		for lr: String in ["_l", "_r"]:
			if jx.has("irti" + lr):
				ch.clear_ik_chain("arm" + lr)
	if _vaihe_ed < 0.5 and vaihe >= 0.5:
		oikea_n += 1
		_juoksu_isku(false)
	elif vaihe < _vaihe_ed - 0.5:
		vasen_n += 1
		_juoksu_isku(true)
	if tila == "juoksu":
		_vaihe_ed = vaihe


## Juoksun askel osui maahan: käyntiin ja pysähdykseen lasketaan askeleet käskyä seuraavasta oikean jalan iskusta.
func _juoksu_isku(vasen: bool) -> void:
	if aani:
		Sfx.play("step_hard", -9.0)
	var tav := String(_jx.tavoite)
	if tav == "juoksu":
		return
	var n := int(_jx.laskuri)
	if n < 0:
		if not vasen:
			_jx.laskuri = 0
		return
	n += 1
	_jx.laskuri = n
	if n < 3 or not vasen:
		return
	if tav == "kaynti":
		var pit: float = ch.anim_length(MARSSI)
		_yh = {"y": ch.model.position.y, "t": 0.0}
		_jh = {"t": 0.0, "T": 0.22, "_l": _jv["_l"], "_r": _jv["_r"], "maassa": "_l"}
		ch.play(MARSSI, 0.18, pit * TAHTI / 2.0)
		ch.anim.seek(0.0, true)
		tila = "mars"
		vaihe = 0.0
		_vaihe_ed = 0.0
		_mw = 1.0
		_ak = 1.0
		# Vasen jalka osui juuri maahan: se lukitaan siihen, missä se on, eikä marssin animaation iskukohtaan (liukuisi 11 cm).
		_pros = {"_l": {"w": ch.transform * (_jv["_l"][0] as Vector3), "yaw": ch.rotation.y, "n": 1.0, "ed": 0.0}, "_r": {}}
		_pros_w = 1.0
		_pros_pakko = 0.5
		_jx = {}
	else:
		_aloita_seis()
		_ss.juoksusta = true
		_jx = {}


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
	_avain = avain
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
		_kasi[lr] = {"l1": l1, "l2": l2, "sormi": _kaden_pituus(lr)}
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
	var tab2 := {"_l": [], "_r": []}  # koko kierros (32 näytettä): askellus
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
		if i % 2 == 0:
			for lr: String in ["_l", "_r"]:
				var gi := sk.get_bone_global_pose(sk.find_bone("foot" + lr)).basis.orthonormalized()
				var nayte := [(ch.bone_position("foot" + lr) as Vector3) - Vector3(0, dy[i], 0), (_tb * gi) * (_j[lr].f0 as Basis).inverse()]
				if i <= 32:
					(tab[lr] as Array).append(nayte)
				if i < 64:
					(tab2[lr] as Array).append(nayte)
	_j.tab = tab
	_j.tab2 = tab2
	_j.tab_zc = {}
	for lr: String in ["_l", "_r"]:
		var zmin := INF
		var zmax := -INF
		for nayte: Array in (tab2[lr] as Array):
			zmin = minf(zmin, (nayte[0] as Vector3).z)
			zmax = maxf(zmax, (nayte[0] as Vector3).z)
		_j.tab_zc[lr] = (zmin + zmax) * 0.5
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
static func nyrkki(c: Node3D, lr: String, koukku: Array = KOUKKU) -> Dictionary:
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
				_kierra(gs, j, Basis(sarana, float(koukku[mini(j, 2)])))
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
