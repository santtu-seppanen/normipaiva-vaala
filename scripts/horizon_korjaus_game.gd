extends "res://scripts/kota_minigame.gd"
## Talbot Horizonin korjaus Vaalan amisten kanssa (#104) pelaajan silmin ammattikoulun pihalla: sama romu, joka seisoo pihassa
## (vehicles.gd horizon, konetila horizon_moottori.gd). Kolme vaihetta, kukin omalla paikallaan auton ympärillä:
## 0 akku   – kengät auki räikällä (miinus ensin), vanha akku maahan, hapettuneet kengät puhtaaksi teräsharjalla, uusi akku telineeseen ja
##            kengät kiinni (plus ensin). Väärä järjestys = kipinät ja moka.
## 1 johdot – neljä irrallista tulpanjohtoa jakajan navoista oikeisiin tulppiin. Järjestys 1-3-4-2 myötäpäivään ykkösestä; jakajan kantta voi
##            katsoa läheltä. Väärä tulppa = moottori yskii ja moka.
## 2 hihna  – laturi väännetään kangella ulos (hiirellä vetäen) ja kiristyspultti kierretään kiinni, kun kireys on vihreällä. Liian kireä = moka.
## Kolmas moka aloittaa vaiheen alusta. Lopuksi Make starttaa ja kone käy. F pohjassa keskeyttää: valmiit vaiheet jäävät (aloitus).
## Solmu on auton lapsi origossa: pelin koordinaatit = auton koordinaatit (keula -Z), pelaaja katsoo keulan edestä +Z:aan, joten ruudun oikea = -X.
## Amikset (amikset: nimi -> hahmo) ovat auton ympärillä ja huutelevat ohjeita (huutelu.gd).

const M := preload("res://scripts/horizon_moottori.gd")
const S := preload("res://scripts/sisustus.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")

signal vaihe_valmis(n: int)

const MAX_ERR := 3
const GREEN_LO := 0.55  # kiilahihnan kireys: vihreä alue
const GREEN_HI := 0.72
const KIREA := 0.86  # tästä yli: laturin laakeri ei kestä
const PULTTI_AIKA := 1.4  # kiristyspultin kierto vihreällä (s)
const VAIHEET := ["AKKU", "TULPANJOHDOT", "LATURIN HIHNA"]

## Asemat: silma, katse, kuvakulma, katseen käännön raja sivulle, kumarrus.
const ASEMAT := [
	{"silma": Vector3(-0.21, 1.33, -2.06), "katse": Vector3(-0.42, 0.74, -1.6), "fov": 48.0, "raja": 1.62, "kum": 0.55},
	{"silma": Vector3(0.08, 1.3, -2.07), "katse": Vector3(0.085, 0.69, -1.54), "fov": 46.0, "raja": 0.8, "kum": 0.55},
	{"silma": Vector3(0.72, 1.36, -1.58), "katse": Vector3(0.36, 0.52, -1.47), "fov": 54.0, "raja": 0.7, "kum": 0.6},
	{"silma": Vector3(0.12, 1.02, -1.87), "katse": Vector3(0.13, 0.64, -1.5), "fov": 34.0, "raja": 0.4, "kum": 0.8},  # jakaja läheltä
]
const JAKAJA := 3
const NOJA := 0.87  # käsivarren ojennus enintään, kun nojataan kohti työtä
const LAATIKKO := Vector3(-1.0, 0.0, -2.28)  # uusi akku odottaa puulaatikon päällä keulan kulmalla
const LAATIKKO_Y := 0.285
const MAASSA := Vector3(-1.08, 0.0, -1.78)  # vanhan akun paikka maassa
const AMIKSET := {  # nimi: [paikka, katseen kohde] auton kehyksessä
	"masa": [Vector3(-1.26, 0, -1.08), Vector3(-0.2, 0, -1.45)], "make": [Vector3(-1.3, 0, 0.0), Vector3(-0.3, 0, -0.9)],
	"jipe": [Vector3(1.2, 0, -0.95), Vector3(0.1, 0, -1.4)], "pertza": [Vector3(-1.62, 0, -2.1), Vector3(-0.2, 0, -1.6)],
}
const LAMPPU := Vector3(0.87, 1.2, -1.12)  # Jipen hallilamppu lokasuojan yllä
const LAMPPU_SUUNTA := Vector3(-0.6, 0.1, -0.5)
const LAMPPU_KIERTO := 8.0 * TAU / 24.0
const LAMPPU_KYYNAR := Vector3(0.45, 0.9, 0.0)
const LOPPU_SILMA := Vector3(1.05, 1.6, -4.35)
const LOPPU_KATSE := Vector3(-0.12, 0.92, -0.9)

const HUUDOT := {
	"a_alku": [["masa", "Akku on ihan hapettunu. Miinus ensin irti, tai lentää kipinät."]],
	"a_miinus": [["make", "Hyvä. Sitten plussa."], ["jipe", "Miinus irti. Nyt se punanen."]],
	"a_irti": [["jipe", "Nosta romu maahan, uus odottaa laatikon päällä."]],
	"a_harja": [["pertza", "Harjaa ne kengät, ei tuo karsta johda mitään."], ["masa", "Teräsharjalla kengät puhtaaks ennen uutta."]],
	"a_pois": [["make", "Uus akku tilalle, navat samoin päin."]],
	"a_paikalla": [["masa", "Nyt toisinpäin: plussa ensin kiinni, miinus viimeseks."]],
	"a_plus": [["make", "Plussa kiinni. Miinus perään."]],
	"a_kipina_irti": [["masa", "Kipinät! Miinus ensin, sanoin."], ["jipe", "Plussa ekana irti, se läväyttää koriin!"]],
	"a_kipina_kiinni": [["masa", "Kipinät! Plussa ensin kiinni."], ["pertza", "Ei miinusta ekana, plussa ensin!"]],
	"a_valmis": [["jipe", "Akku kunnossa. Valot syttyy!"]],
	"b_alku": [["pertza", "Yks-kolme-neljä-kaks. Ykkönen on merkitty jakajan kanteen, siitä myötäpäivään."]],
	"b_oikein": [["make", "Napsahti paikalleen."], ["jipe", "Tuo on oikein."], ["pertza", "Hyvä, seuraava."]],
	"b_vaarin": [["pertza", "Yskii! Väärä tulppa. Kato jakajan kantta."], ["jipe", "Pöks! Ei se tuohon kuulu."], ["make", "Köh köh. Sytytys väärässä sylinterissä."]],
	"b_vihje": [["pertza", "Seuraa johtoa jakajalle ja laske navat ykkösestä myötäpäivään."], ["make", "Tokasta navasta kolmoselle, kolmannesta neloselle."]],
	"b_valmis": [["make", "Kaikki neljä paikallaan. Mut hihna on löysä ku mikä."]],
	"c_alku": [["jipe", "Väännä kangella laturia ulospäin ja kiristä pultti, ku hihna on sopiva."]],
	"c_loysa": [["jipe", "Vinkuu vieläki. Kireemmälle, ja pidä kunnes pultti on kiinni."], ["make", "Löysä! Ei se vielä pidä."]],
	"c_kirea": [["masa", "Liian kireellä! Laturin laakeri hajoaa."], ["pertza", "Ei noin kireelle, löysää vähän."]],
	"c_valmis": [["pertza", "Hihna pitää! Make, koita starttaa."]],
	"alusta": [["masa", "Kolme mokaa. Alusta tää vaihe, rauhassa."], ["pertza", "Ei näin. Aletaan alusta."]],
	"kay": [["make", "Käy! Horizon käy!"], ["jipe", "Talbot Horizon, mikä menopeli!"]],
}

var aloitus := 0  # 0–2: mistä vaiheesta aloitetaan (keskeytetyn pelin valmiit vaiheet ohitetaan)
var bot := false  # testi ja esittely: peli pelaa itsensä oikein läpi näkyvästi
var akku_laji := "ostettu"  # uuden akun ulkonäkö: "ostettu" tai "loytynyt" (amikset.gd akku)
var amikset := {}  # nimi -> hahmo (Looks): peli siirtää heidät auton ympärille
var maa := Callable()  # (x, z) auton kehyksessä -> maan korkeus auton kehyksessä
var vaihe := 0  # nykyinen vaihe 0–2, 3 = valmis
var virheet := 0  # mokat tässä vaiheessa
var valmis := false  # korjaus vietiin loppuun (finished-signaalissa ei ole arvoa)
var testi_alas := -1  # testi: hiiren painike (1 = pohjassa, 0 = ylhäällä, -1 = oikea hiiri)

var d: Dictionary  # konetilan osat (horizon_moottori.gd rakenna)
var _asema := 0
var _matka := {}
var _silma := Vector3.ZERO
var _nojaus := Vector3.ZERO
var _nojakohde := Vector3.ZERO
var _fov := 48.0
var _kum := 0.5
var _teko := {}  # käden työ: {"laji", "id", "t", "alku", "osa", ...}
var _kohde := {}
var _otteet := {}
var _kt := Transform3D()  # oikean käden esine
var _ote_nyt := {}
var _malli := ""  # sen ote (OTTEET); "" = käsi piilossa
var _puristus := 1.0
var _kl := Transform3D()  # vasemman käden esine (kanki)
var _malli_l := ""
var _tyokalut := {}  # laji -> solmu
var _hiiri := Vector2.ZERO  # hiiren liike tässä ruudussa, kun nappi on pohjassa
var _rk := 0.0  # räikän kulma
var _rs := 1.0
var _naks := 0.0
var _hylsy := 0.0
# akku
var _kiri := {"plus": 1.0, "miinus": 1.0}
var _irti := {"plus": false, "miinus": false}
var _puhdas := {"plus": 0.0, "miinus": 0.0}
var _vanha := "paikalla"  # paikalla, kädessä, maassa
var _uusi := "laatikolla"  # laatikolla, kädessä, paikalla
# johdot
var _kadessa := -1  # navan k johto kädessä
var _lahella := -1.0  # jakajan katselun kesto
var _hehku := [0.0, 0.0, 0.0, 0.0]
# hihna
var _voima := 0.0
var _kireys := 0.12
var _kierto := 0.0  # kiristyspultti 0..1
var _yli := 0.0
# loppu ja vaihto
var _odota := -1.0  # vaiheen vaihto tulossa
var _jalkeen := ""
var _musta := 0.0
var _loppu_t := -1.0
var _kay := 0.0  # moottorin käynti 0..1
var _hv := 0.0  # hihnan vaihe
var _kone0 := Transform3D()
var _yska := 0.0

var hihna_kulma := -0.75  # räikän varren peruskulma kiristyspultissa (0 = suoraan ylös)
var raikka_kulma := {"plus": 0.5, "miinus": 0.25}  # varren peruskulma akkukengän mutterissa (+ = varsi vasemmalle)
var harja_varsi := {"plus": Vector3(-0.4, 0.1, 1.0), "miinus": Vector3(-1.2, 0.1, 1.0)}  # harjan varren suunta kädestä harjaksiin

var _hud_c: Control
var _huutelu := Huutelu.new()
var _viesti := ""
var _viesti_t := 0.0
var _vihje_t := 16.0
var _aanet := {}
var _kaynti: AudioStreamPlayer3D
var _salama: OmniLight3D
var _bot_t := 0.0


func _init() -> void:
	tuuli = false
	huojunta = 0.3
	pitch_min = -1.45
	pitch_max = 0.5


func _peli_kesken() -> bool:
	return _loppu_t < 0.0


func _start() -> void:
	d = get_parent().get_meta("moottoritila")
	M.vaihda_uusi(d, akku_laji)
	_kone0 = (d.kone as Node3D).transform
	_omat = OmaKadet.new(self)
	_omat.siirto = Vector3(0, -0.01, 0.07)  # pää hartioiden edessä alas katsoessa: oma vatsa jää kuvan ulkopuolelle
	_omat.lepo = Vector3(0.4, -0.7, 0.16)  # vapaa käsi selän takana: ei etupalkin läpi
	for laji: String in ["raikka", "harja", "rauta"]:
		var n := M.tyokalu(laji)
		n.visible = false
		add_child(n)
		_tyokalut[laji] = n
	_tee_laatikko()
	_salama = OmniLight3D.new()
	_salama.light_color = Color(0.75, 0.86, 1.0)
	_salama.omni_range = 1.6
	_salama.light_energy = 0.0
	add_child(_salama)
	_aanet = {"naks": _aani(_naksahdus()), "kipina": _aani(_ratina(0.42)), "vinku": _aani(_vinkuna(0.9))}
	for l: Label in [_task]:
		l.add_theme_font_size_override("font_size", 23)
		l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
		l.offset_top = 12
		l.offset_bottom = 44
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.draw.connect(_piirra_hud)
	_layer.add_child(_hud_c)
	_layer.move_child(_hud_c, 0)
	_amikset_paikoilleen()
	_huutelu.rivit = HUUDOT
	_huutelu.huudettu.connect(_puhuja)
	_asema = clampi(aloitus, 0, 2)
	_silma = ASEMAT[_asema].silma
	_fov = ASEMAT[_asema].fov
	eye = _silma
	var a := _aim_to(ASEMAT[_asema].katse)
	yaw_center = a.x
	yaw_limit = ASEMAT[_asema].raja
	_yaw = a.x
	_pitch = a.y
	if aloitus > 0:
		_vanha = "maassa"
	_aloita_vaihe(_asema, false)


func _cleanup() -> void:
	(d.kone as Node3D).transform = _kone0
	M.aseta(d, 3 if valmis else vaihe)
	if _kaynti != null:
		_kaynti.stop()
	for a: AudioStreamPlayer in _aanet.values():
		a.stop()
	for nimi: String in amikset:
		var ch: Node3D = amikset[nimi]
		ch.clear_ik_chain("arm_r")
		ch.clear_grip("_r")


## Vaihe alkuun: mokat nollaan ja vaiheen esineet lähtöasentoon. Aiemmat vaiheet näkyvät valmiina.
func _aloita_vaihe(n: int, siirry := true) -> void:
	var uudelleen := virheet >= MAX_ERR
	vaihe = n
	virheet = 0
	_teko = {}
	_malli = ""
	_malli_l = ""
	mouse_aims = true
	M.aseta(d, n)
	_kadessa = -1
	_voima = 0.0
	_kireys = 0.12
	_kierto = 0.0
	_yli = 0.0
	if n == 0:
		for napa: String in ["plus", "miinus"]:
			_kiri[napa] = 1.0
			_irti[napa] = false
			_puhdas[napa] = 0.0
		_vanha = "paikalla"
		_uusi = "laatikolla"
		d.uusi.visible = true
		d.uusi.position = LAATIKKO + Vector3(0, _maa(LAATIKKO) + LAATIKKO_Y, 0)
		d.uusi.rotation.y = -0.5
	else:
		_vanha = "maassa"
		_uusi = "paikalla"
		d.vanha.visible = true
		d.vanha.transform = _maassa()
	if siirry:
		_mene(n)
	_huuda("alusta" if uudelleen else ["a_alku", "b_alku", "c_alku"][n], 1.0, true)
	_vihje_t = 16.0
	var ote := Settings.cap("interact", "Hiiri vasen")
	var pois := Lopetus.cap()
	match n:
		0:
			set_help("%s tartu, pidä pohjassa   %s lopeta" % [ote, pois])
		1:
			set_help("%s ota, paina kiinni   %s laske johto, jakajan kansi   %s lopeta" % [ote, Settings.cap("bell", "Hiiri oikea"), pois])
		2:
			set_help("%s pidä pohjassa   Hiiri vasemmalle: väännä   %s lopeta" % [ote, pois])


func _maa(p: Vector3) -> float:
	return float(maa.call(p.x, p.z)) if maa.is_valid() else 0.0


func _maassa() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -0.62), MAASSA + Vector3(0, _maa(MAASSA) + 0.004, 0))


## Puulaatikko, jonka päällä uusi akku odottaa (kaupan omenalaatikko: rimat, kulmapuut ja naulat).
func _tee_laatikko() -> void:
	var n := Node3D.new()
	n.position = LAATIKKO + Vector3(0, _maa(LAATIKKO), 0)
	n.rotation.y = -0.42
	add_child(n)
	var puu := M.aine(Color(0.5, 0.37, 0.2), 0.85, 0.0, 0.35, 0.0, 14.0)
	var vaalea := M.aine(Color(0.6, 0.46, 0.27), 0.85, 0.0, 0.25, 0.0, 14.0)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.osa(n, S.pehmuste(Vector3(0.028, LAATIKKO_Y - 0.012, 0.028), 0.002), Vector3(sx * 0.2, (LAATIKKO_Y - 0.012) / 2.0, sz * 0.135), vaalea)
	for k in 3:
		var y := 0.045 + k * 0.092
		for s: float in [-1.0, 1.0]:
			S.osa(n, S.pehmuste(Vector3(0.45, 0.072, 0.009), 0.0015), Vector3(0, y, s * 0.1535), puu if k % 2 == 0 else vaalea)
			S.osa(n, S.pehmuste(Vector3(0.009, 0.072, 0.3), 0.0015), Vector3(s * 0.2185, y, 0), vaalea if k % 2 == 0 else puu)
			for q: float in [-1.0, 1.0]:
				S.osa(n, B.cyl(0.0032, 0.0032, 0.0012, 8), Vector3(q * 0.2, y, s * 0.1585), M.teras(0.5), Vector3(90, 0, 0))
	for k in 5:
		S.osa(n, S.pehmuste(Vector3(0.45, 0.011, 0.054), 0.0015), Vector3(0, LAATIKKO_Y - 0.0055, -0.124 + 0.062 * k), vaalea if k % 2 == 0 else puu)
	Kamat.merkinta(n, "K-MARKET VAALA", Vector3(0, 0.137, -0.1585), 0.026, Color(0.12, 0.2, 0.42), Vector3(0, 180, 0))
	Kamat.tiivista(n)


# --- Amikset -----------------------------------------------------------------------------------------------------------

func _amikset_paikoilleen() -> void:
	huutelijat_paivita()
	for nimi: String in amikset:
		var ch: Node3D = amikset[nimi]
		var p: Vector3 = AMIKSET[nimi][0]
		var k: Vector3 = AMIKSET[nimi][1]
		var g := global_transform * Vector3(p.x, _maa(p), p.z)
		ch.global_position = g
		var s := global_transform.basis * (k - p)
		ch.global_rotation = Vector3(0, B.yaw_to(Vector3(s.x, 0, s.z)), 0)
		ch.visible = true
		ch.play("Idle", 0.0)
		ch.refresh_pose()
	var la := M.tyokalu("lamppu")
	add_child(la)
	la.transform = lampun_asento(LAMPPU, LAMPPU_SUUNTA)
	la.visible = amikset.has("jipe")
	if not la.visible:
		return
	# Johto Jipen kädestä maahan ja ovelle päin.
	var pts := [la.transform * Vector3(0, -0.075, 0), la.transform * Vector3(0, -0.12, 0), LAMPPU + Vector3(0.24, -0.2, 0.12), LAMPPU + Vector3(0.3, -0.75, 0.2)]
	var y0 := _maa(LAMPPU + Vector3(0.4, 0, 0.3)) + 0.006
	pts.append_array([Vector3(1.1, y0, -0.72), Vector3(1.45, y0, -0.1), Vector3(1.25, y0, 0.75), Vector3(0.7, y0, 1.0), Vector3(0.1, y0, 0.85)])  # auton alta (jatkojohto)
	M.letku(self, pts, 0.0042, M.aine(Color(0.7, 0.3, 0.05), 0.55, 0.0, 0.3), 8)
	var valo := OmniLight3D.new()
	valo.light_color = Color(1.0, 0.82, 0.56)
	valo.light_energy = 0.4
	valo.omni_range = 1.9
	valo.position = la.transform * Vector3(0, 0.15, -0.05)
	add_child(valo)
	lampun_ote(la.transform, LAMPPU_KIERTO, LAMPPU_KYYNAR)


## Hallilamppu kädessä: polttimo suuntaan suunta, heijastin (+Z) yläpuolella, joten valo osuu konetilaan.
static func lampun_asento(p: Vector3, suunta: Vector3) -> Transform3D:
	var y := suunta.normalized()
	var z := (Vector3.UP - y * y.y).normalized()
	return Transform3D(Basis(y.cross(z), y, z), p)


## Jipen käsi hallilampun kahvaan: kierto = kämmenen puoli lampun akselin ympäri (haettu: horizon_korjaus_kuvat --osa=hae --ote=lamppu).
func lampun_ote(tf: Transform3D, kierto: float, kyynar: Vector3) -> void:
	var ch: Node3D = amikset["jipe"]
	var inv := ch.global_transform.affine_inverse() * global_transform
	var y := inv.basis * tf.basis.y
	Ote.tartu(ch, "_r", 0.0145, inv * tf.origin, y, inv.basis * (tf.basis * Vector3(cos(kierto), 0, sin(kierto))), y, kyynar)


func huutelijat_paivita() -> void:
	var h := []
	for nimi: String in amikset:
		var ch: Node3D = amikset[nimi]
		h.append({"nimi": nimi.capitalize(), "paikka": ch.global_transform * (ch.bone_position("Head") + Vector3(0, 0.1, 0)), "mista": ""})
	_huutelu.huutelijat = h


func _puhuja(nimi: String, rivi: String) -> void:
	var ch: Node3D = amikset.get(nimi.to_lower())
	if ch == null:
		return
	var ilm: Node = ch.get_node_or_null("Ilmeet")
	if ilm != null and ilm.has_method("puhu"):
		ilm.puhu(clampf(1.2 + rivi.length() * 0.05, 1.5, 4.0))


func _huuda(laji: String, tod := 1.0, tarkea := false) -> void:
	huutelijat_paivita()
	var kaikki: Array = _huutelu.huutelijat
	# Vain ne, joilla on tähän tilanteeseen repliikki.
	_huutelu.huutelijat = kaikki.filter(func(h: Dictionary) -> bool:
		return (HUUDOT[laji] as Array).any(func(l: Array) -> bool: return l[0] == "" or l[0] == str(h.nimi).to_lower()))
	if _huutelu.huutelijat.is_empty():
		_sano((HUUDOT[laji] as Array).pick_random()[1], 3.6)
		return
	if tarkea:
		_huutelu.ika = maxf(_huutelu.ika, 2.0)
	_huutelu.huuda(laji, tod, tarkea)


func _sano(t: String, s := 2.6) -> void:
	_viesti = t
	_viesti_t = s


# --- Syöte ja kulku ----------------------------------------------------------------------------------------------------

func _mouse_moved(rel: Vector2) -> void:
	_hiiri += rel


func _painettu() -> bool:
	if testi_alas >= 0:
		return testi_alas == 1
	return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed("interact")


func _vapaa() -> bool:
	return _teko.is_empty() and _matka.is_empty() and _odota < 0.0 and _loppu_t < 0.0


func _action() -> void:
	if _loppu_t >= 0.0:
		if _loppu_t > 4.0:
			_quit()
		return
	if not _vapaa() or _kohde.is_empty():
		return
	var id: Variant = _kohde.id
	match _kohde.laji:
		"irrota", "kirista", "harjaa", "kiinnita", "vanha", "uusi", "ota", "paina", "hihna":
			_aloita_teko(_kohde.laji, id)
		"jakaja":
			_mene(JAKAJA)
		"napa":
			_hehku[id] = 6.0
			_mene(1)


func _alt_action() -> void:
	if not _vapaa() or vaihe != 1:
		return
	if _kadessa >= 0:
		_aloita_teko("laske", _kadessa)
	else:
		_mene(1 if _asema == JAKAJA else JAKAJA)


## Siirtyminen asemalle i: auton kulman ympäri, kun mennään lokasuojan viereen tai sieltä pois.
func _mene(i: int) -> void:
	if i == _asema or not _matka.is_empty():
		return
	var pts := [eye]
	if i == 2:
		pts.append_array([Vector3(0.55, 1.5, -2.42), Vector3(1.12, 1.5, -2.18)])
	elif _asema == 2:
		pts.append_array([Vector3(1.12, 1.5, -2.18), Vector3(0.55, 1.5, -2.42)])
	elif i != JAKAJA and _asema != JAKAJA:
		pts.append((eye + (ASEMAT[i].silma as Vector3)) / 2.0 + Vector3(0, 0.1, -0.18))
	pts.append(ASEMAT[i].silma)
	var c := Curve3D.new()
	c.bake_interval = 0.03
	for q in pts.size():
		var t := Vector3.ZERO if q == 0 or q == pts.size() - 1 else ((pts[q + 1] as Vector3) - (pts[q - 1] as Vector3)) * 0.2
		c.add_point(pts[q], -t, t)
	_matka = {"kayra": c, "t": 0.0, "kesto": 0.5 + c.get_baked_length() / 1.5, "y0": _yaw, "k0": yaw_center, "p0": _pitch, "f0": _fov, "askel": 0.0}
	_asema = i
	yaw_limit = ASEMAT[i].raja


## Kutsutaan ennen kameraa (kota_minigame.gd _process): silmän paikka matkalla ja kurkotus käden työhön.
func _walk(delta: float) -> void:
	if _loppu_t >= 0.0:
		return
	if not _matka.is_empty():
		_matka.t += delta / float(_matka.kesto)
		var u := smoothstep(0.0, 1.0, minf(_matka.t, 1.0))
		var c: Curve3D = _matka.kayra
		var pit := c.get_baked_length()
		var kavely := smoothstep(0.7, 1.2, pit)
		_silma = c.sample_baked(pit * u) + Vector3(0, 0.014 * kavely * absf(sin(pit * u * 4.4)), 0)
		eye = ASEMAT[_asema].silma
		var a := _aim_to(ASEMAT[_asema].katse)
		yaw_center = _matka.k0 + wrapf(a.x - _matka.k0, -PI, PI) * u
		_yaw = _matka.y0 + wrapf(a.x - _matka.y0, -PI, PI) * u
		_pitch = lerpf(_matka.p0, a.y, u)
		_fov = lerpf(_matka.f0, ASEMAT[_asema].fov, u)
		if kavely > 0.0 and pit * u - float(_matka.askel) > 0.55:
			_matka.askel = pit * u
			Sfx.play("askel_sora", -13.0, randf_range(0.9, 1.1))
		if _matka.t >= 1.0:
			_matka = {}
	# Nojaus: pää ja hartiat tulevat käden mukana sen verran, että käsi yltää; tähtäin pysyy kohteessa.
	var noj := Vector3.ZERO
	var kadet := {}
	if not _teko.is_empty() and _teko.get("noja", false):
		if _malli != "":
			kadet["_r"] = [_ote(_malli), _teko.kohta]
		if _malli_l != "":
			kadet["_l"] = [_ote(_malli_l), _teko.kohta_l]
		_nojakohde = (_teko.kohta as Transform3D).origin
		var s0 := _silma + Vector3(0, 0.17, -0.16) * float(_teko.get("suora", 0.0))
		noj = _omat.nojaa(s0, _kumarruksen_kohde(), kadet, NOJA) - s0
		for x: Transform3D in _teko.get("kohdat", []):  # räikän ja harjan ääriasennot: nojaus ei heilu niiden mukana
			noj = _omat.nojaa(s0 + noj, _kumarruksen_kohde(), {"_r": [_ote(_malli), x]}, NOJA) - s0
	var suora := Vector3(0, 0.17, -0.16) * float(_teko.get("suora", 0.0))  # selkä suoristuu taakkaa nostaessa
	eye = _silma + _nojaus + suora
	if _matka.is_empty() and _teko.has("katse"):
		# Esine liikkuu: katse ja nojaus kulkevat sen mukana.
		_nojaus = _nojaus.lerp(noj, _seuranta(delta) if _teko.noja else 1.0 - exp(-9.0 * delta))
		eye = _silma + _nojaus + suora
		var a := _aim_to(_teko.katse)
		var u := maxf(1.0 - exp(-6.0 * delta), smoothstep(0.35, 1.0, float(_teko.t)) if _teko.noja else 0.0)
		_yaw += wrapf(a.x - _yaw, -PI, PI) * u
		_pitch = lerpf(_pitch, clampf(a.y, pitch_min, pitch_max), u)
	elif _matka.is_empty() and (_nojaus.length() > 0.002 or noj != Vector3.ZERO):
		var a0 := _aim_to(_nojakohde)
		_nojaus = _nojaus.lerp(noj, _seuranta(delta))
		eye = _silma + _nojaus
		var a1 := _aim_to(_nojakohde)
		_yaw += wrapf(a1.x - a0.x, -PI, PI)
		_pitch += a1.y - a0.y
	else:
		_nojaus = _nojaus.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
		eye = _silma + _nojaus


func _seuranta(delta: float) -> float:
	var u := 1.0 - exp(-13.0 * delta)
	return maxf(u, smoothstep(0.12, 0.34, float(_teko.t))) if _teko.get("noja", false) else u


func _kumarruksen_kohde() -> float:
	var k: float = ASEMAT[_asema].kum
	if _teko.has("kohta") and _teko.get("noja", false):
		k = maxf(k, clampf(remap((_teko.kohta as Transform3D).origin.y, 0.75, 0.25, k, 1.0), 0.0, 1.0))
	return k


func _update_camera(delta: float) -> void:
	super(delta)
	_cam.fov = _fov
	if _yska > 0.0:
		_cam.transform.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0016 * _yska
	if _loppu_t >= 0.0:
		var u := smoothstep(0.0, 1.0, _loppu_t / 1.9)
		var alku := _cam.transform
		var loppu := Transform3D(Basis.IDENTITY, LOPPU_SILMA + Vector3(0, _maa(LOPPU_SILMA), 0)).looking_at(LOPPU_KATSE)
		_cam.fov = lerpf(_fov, 50.0, u)
		_cam.transform = Transform3D(alku.basis.slerp(loppu.basis, u), eye.lerp(loppu.origin, u) + Vector3(0, 0.22 * sin(u * PI), -0.3 * sin(u * PI)))


# --- Tähtäin -----------------------------------------------------------------------------------------------------------

func _kulma(p: Vector3) -> float:
	return (-_cam.transform.basis.z).angle_to(p - _cam.transform.origin)


func _kenka(napa: String) -> Node3D:
	return d.kengat[napa]


func _nimi(napa: String) -> String:
	return "Pluskenkä" if napa == "plus" else "Miinuskenkä"


## Kaikki nyt mahdolliset kohteet: {"laji", "id", "p", "nimi", "ala" (rad)}.
func _kohteet() -> Array:
	var k := []
	match vaihe:
		0:
			for napa: String in ["plus", "miinus"]:
				var p: Vector3 = _kenka(napa).transform * Vector3(0, 0.014, 0.012)
				if not _irti[napa]:
					if _vanha == "paikalla":
						k.append({"laji": "irrota", "id": napa, "p": p, "nimi": _nimi(napa) + ": avaa ja nosta irti", "ala": 0.075})
					elif _kiri[napa] < 1.0:
						k.append({"laji": "kirista", "id": napa, "p": p, "nimi": _nimi(napa) + ": kiristä", "ala": 0.075})
				elif _puhdas[napa] < 1.0:
					k.append({"laji": "harjaa", "id": napa, "p": p, "nimi": _nimi(napa) + ": harjaa puhtaaksi", "ala": 0.075})
				elif _uusi == "paikalla":
					k.append({"laji": "kiinnita", "id": napa, "p": p, "nimi": _nimi(napa) + ": kiinnitä", "ala": 0.075})
			if _vanha == "paikalla" and _irti.plus and _irti.miinus:
				k.append({"laji": "vanha", "id": 0, "p": M.AKKU + Vector3(0, 0.17, -0.05), "nimi": "Vanha akku: nosta pois", "ala": 0.14})
			if _uusi == "laatikolla":
				k.append({"laji": "uusi", "id": 0, "p": d.uusi.position + Vector3(0, 0.12, 0), "nimi": "Uusi akku: nosta telineeseen", "ala": 0.19})
		1:
			if _asema == JAKAJA:
				for n in 4:
					k.append({"laji": "napa", "id": n, "p": M.napa(n).origin, "nimi": ["Napa ykkönen: seuraa johtoa", "2. napa: seuraa johtoa", "3. napa: seuraa johtoa", "4. napa: seuraa johtoa"][n], "ala": 0.05})
				return k
			for n in 4:
				var j: Node3D = d.johdot[n]
				if j.sylinteri < 0 and _kadessa < 0:
					k.append({"laji": "ota", "id": n, "p": j.hattu_n.transform * Vector3(0, 0, 0.018), "nimi": "Tulpanhattu: ota käteen", "ala": 0.05})
			for c in range(1, 5):
				if _kadessa >= 0 and _tulpassa(c) < 0:
					k.append({"laji": "paina", "id": c, "p": M.tulppa(c).origin, "nimi": "%d. sylinterin tulppa: paina hattu kiinni" % c, "ala": 0.05})
			if _kadessa < 0:
				k.append({"laji": "jakaja", "id": 0, "p": M.JAKAJA * Vector3(0, 0.13, 0), "nimi": "Jakajan kansi: katso läheltä", "ala": 0.075})
		2:
			if _kierto < 1.0:
				k.append({"laji": "hihna", "id": 0, "p": M.kiristyspultti(d).origin, "nimi": "Laturi: väännä kangella ja kiristä", "ala": 0.22})
	return k


func _tulpassa(c: int) -> int:
	for n in 4:
		if d.johdot[n].sylinteri == c:
			return n
	return -1


func _etsi_kohde() -> void:
	_kohde = {}
	if not _vapaa():
		return
	var paras := 1.0
	for k: Dictionary in _kohteet():
		var a := _kulma(k.p) / float(k.ala)
		if a < paras:
			paras = a
			_kohde = k


# --- Päivitys ----------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_viesti_t = maxf(_viesti_t - delta, 0.0)
	_huutelu.askel(delta)
	if bot:
		_botti(delta)
	_etsi_kohde()
	_teko_askel(delta)
	_hiiri = Vector2.ZERO
	_kadet(delta)
	for n in 4:
		var j: Node3D = d.johdot[n]
		_hehku[n] = maxf(_hehku[n] - delta, 0.0)
		var esilla: bool = n == _kadessa or (_kohde.get("laji", "") in ["ota", "napa"] and _kohde.id == n) or _hehku[n] > 0.0
		j.korostus = lerpf(j.korostus, (0.75 + 0.25 * sin(_t * 5.0)) if esilla and vaihe == 1 else 0.0, 1.0 - exp(-9.0 * delta))
		j.askel(delta)
	_salama.light_energy = maxf(_salama.light_energy - delta * 6.0, 0.0)
	_moottori(delta)
	if _odota >= 0.0:
		_odota -= delta
		if _jalkeen == "alusta":
			_musta = clampf(1.0 - absf(_odota - 0.45) / 0.35, 0.0, 1.0) if _odota < 0.8 else 0.0
			if _odota < 0.45 and virheet > 0:
				_aloita_vaihe(vaihe)
		if _odota < 0.0:
			_musta = 0.0
			var j := _jalkeen
			_jalkeen = ""
			if j == "seuraava":
				if vaihe >= 2:
					_loppu()
				else:
					_aloita_vaihe(vaihe + 1)
	if _loppu_t >= 0.0:
		_loppu_t += delta
		if _loppu_t > 9.5:
			_quit()
			return
	else:
		_vihjeet(delta)
	_task.text = _tehtava()
	_set_crosshair(_vapaa())
	_hud_c.queue_redraw()


func _tehtava() -> String:
	if _loppu_t >= 0.0 or not _matka.is_empty() or _jalkeen != "":
		return ""
	match vaihe:
		0:
			if _vanha == "kädessä":
				return "Vanha akku maahan"
			if _vanha == "paikalla":
				if not _irti.miinus and not _irti.plus:
					return "Avaa akkukengät: miinus (musta) ensin"
				if not (_irti.miinus and _irti.plus):
					return "Avaa toinenkin kenkä"
				return "Nosta vanha akku pois kahvasta"
			if _puhdas.plus < 1.0 or _puhdas.miinus < 1.0:
				return "Harjaa hapettuneet kengät puhtaiksi"
			if _uusi != "paikalla":
				return "Nosta uusi akku laatikon päältä telineeseen"
			return "Kiinnitä kengät: plus (punainen) ensin"
		1:
			if _asema == JAKAJA:
				return "Ykkönen on merkitty. Navat myötäpäivään: 1 – 3 – 4 – 2"
			if _kadessa >= 0:
				return "Mihin tulppaan? Tämä johto tulee jakajan %d. navasta" % (_kadessa + 1)
			return "Kytke tulpanjohdot sytytysjärjestyksessä 1 – 3 – 4 – 2"
		2:
			if _teko.get("laji", "") == "hihna" and _teko.osa == "tyo":
				return "Vedä kangesta hiirellä vasemmalle, pidä kireys vihreällä" if _kireys < GREEN_LO else ("Hyvä, pidä siinä: pultti kiristyy" if _kireys <= GREEN_HI else "Liian kireä, löysää!")
			return "Kiristä laturin hihna: tartu kankeen ja pidä pohjassa"
	return ""


func _vihjeet(delta: float) -> void:
	if not _vapaa():
		return
	_vihje_t -= delta
	if _vihje_t > 0.0:
		return
	_vihje_t = randf_range(15.0, 22.0)
	match vaihe:
		0:
			if _vanha == "paikalla":
				_huuda("a_irti" if _irti.plus and _irti.miinus else ("a_miinus" if _irti.miinus else "a_alku"))
			elif _puhdas.plus < 1.0 or _puhdas.miinus < 1.0:
				_huuda("a_harja")
			else:
				_huuda("a_paikalla" if _uusi == "paikalla" else "a_pois")
		1:
			_huuda("b_vihje")
		2:
			_huuda("c_alku")


# --- Virheet ja vaiheen vaihto -----------------------------------------------------------------------------------------

func _moka(laji: String) -> void:
	virheet += 1
	_huuda(laji, 1.0, true)
	if virheet >= MAX_ERR:
		_jalkeen = "alusta"
		_odota = 2.4
		_huutelu.ika = 0.0


func _seuraavaan(huuto: String) -> void:
	vaihe_valmis.emit(vaihe)
	_huuda(huuto, 1.0, true)
	Sfx.palaute("mittari_ylos", -4.0)
	_jalkeen = "seuraava"
	_odota = 1.7


func _loppu() -> void:
	vaihe = 3
	valmis = true
	_loppu_t = 0.0
	mouse_aims = false
	_task.text = ""
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen"))
	_omat.paivita(0.0, {})
	Sfx.play("auto_kaynnistys", -2.0, 0.94)


## Moottorin käynti: startti, tuuletin, hihna, tärinä ja pakoputken savu.
func _moottori(delta: float) -> void:
	if _yska > 0.0:
		_yska = maxf(_yska - delta * 1.6, 0.0)
		(d.kone as Node3D).transform = _kone0 * Transform3D(Basis(Vector3.RIGHT, 0.012 * _yska * sin(_t * 31.0)), Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0022 * _yska)
		if _yska <= 0.0:
			(d.kone as Node3D).transform = _kone0
	if _loppu_t < 0.7:
		return
	var kaynnissa := _loppu_t > 1.75
	if kaynnissa and _kaynti == null:
		_kaynti = Sfx.loop_on(d.juuri, "auto_tyhja", -2.0)
		if _kaynti != null:
			_kaynti.position = Vector3(0, 0.6, -1.3)
		Sfx.palaute("onnistuminen")
		_huuda("kay", 1.0, true)
		Riemu.juhli(self, amikset.values(), 3, 5.5)
	_kay = move_toward(_kay, 1.0 if kaynnissa else 0.22, delta * 1.4)
	var w := _kay * (26.0 + 8.0 * clampf(2.6 - _loppu_t, 0.0, 1.0))
	_hv += w * delta
	for n: Node3D in d.pyorat:
		n.rotate_object_local(Vector3.RIGHT, -w * delta)
	(d.tuuletin as Node3D).rotate_object_local(Vector3.BACK, w * 0.8 * delta)
	M.kireys(d, 0.63, _hv, 0.0012)
	var tarina := 0.0016 if kaynnissa else 0.0042
	(d.kone as Node3D).transform = _kone0 * Transform3D(Basis(Vector3.RIGHT, tarina * 1.6 * sin(_t * 47.0)), Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0) * tarina * 0.5)
	if kaynnissa and fmod(_loppu_t, 0.3) < delta:
		var alussa := clampf(3.4 - _loppu_t, 0.0, 1.0)
		Roiskeet.polly3d(self, Vector3(0.45, 0.28, 2.05), Color(0.62, 0.64, 0.68, 0.22 + 0.3 * alussa), 7, 0.8, 0.22 + 0.2 * alussa, false, 0.35, 1.8)


func _kipinoi(p: Vector3) -> void:
	for q in 2:
		Roiskeet.polly3d(self, p, Color(1.0, 0.62, 0.18) if q == 0 else Color(1.0, 0.9, 0.55), 34, 2.6 - 1.2 * q, 0.016 - 0.005 * q, true, -6.0, 0.75)
	_salama.position = p + Vector3(-0.08, 0.3, 0.12)  # käden yläpuolella: lähempää käsi palaisi valkoiseksi
	_salama.light_energy = 1.5
	_shake = 0.9
	(_aanet.kipina as AudioStreamPlayer).volume_db = -4.0
	(_aanet.kipina as AudioStreamPlayer).play()
	Sfx.play("vasara_metalli", -8.0, 1.5)


func _yskaise() -> void:
	_yska = 1.0
	_shake = 0.5
	Sfx.play("auto_kaynnistys", -7.0, 0.72, 0.9)
	Sfx.play("punch_heavy", -7.0, 0.6)
	for q in 3:
		Roiskeet.polly3d(self, Vector3(0.14, 0.84, -1.18) + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), Color(0.3, 0.3, 0.32, 0.55), 9, 0.8, 0.12, false, 0.5, 1.3)


# --- Kädet -------------------------------------------------------------------------------------------------------------

const NYRKKI := {"etu": [0.6, 0.45, 0.12], "muut": {"middle": [1.1, 0.9, 0.4], "ring": [1.25, 1.1, 0.5], "pinky": [1.25, 1.15, 0.5]}}
const TIUKKA := {"etu": [0.6, 0.45, 0.12], "muut": {"middle": [1.4, 1.35, 0.8], "ring": [1.5, 1.5, 0.9], "pinky": [1.5, 1.55, 0.9]}}  # sormet koukussa: eivät osu jäähdyttimeen
const ALAS := Vector3(0.6, -0.8, 0.2)
const SIVU := Vector3(1.0, 0.1, 0.1)
const VIISTO := Vector3(0.9, -0.4, 0.2)
## Otteet: tanko (sormet esineen +Y-akselin ympäri) [käsi, säde, kohta, kierto (1/24), kyynärpää, vinous] tai pinsetti (esineen +Z sormista poispäin)
## [käsi, säde, ote ylempänä, kierto (1/24), kyynärpää, kallistus]. Kierto ja kyynärpää on haettu testillä (horizon_korjaus_kuvat --osa=hae).
const TANGOT := {
	"raikka": ["_r", 0.0125, Vector3(0, -0.113, 0.0955), 19, Vector3(1.0, 0.3, 0.15), 0.4], "raikka_hihna": ["_r", 0.0125, Vector3(0, -0.113, 0.0955), 17, SIVU, 0.4],
	"harja": ["_r", 0.0085, Vector3(0, -0.105, -0.001), 13, ALAS, 0.4], "kahva": ["_r", 0.0085, Vector3.ZERO, 5, SIVU, 0.2],
	"rauta": ["_l", 0.0132, Vector3(0, -0.535, 0), 0, SIVU, 0.4],
}
const PINSETIT := {"kenka": ["_r", 0.009, 0.0, 1, VIISTO, 0.4], "hattu": ["_r", 0.0095, 0.03, 13, VIISTO, 0.2], "hattu_lepo": ["_r", 0.0095, 0.03, 3.4, Vector3(0.6, -0.3, 0.8), 0.2]}


## Otteesta toiseen liukuen, kun esine pysyy kädessä (hatun nosto palkilta, sitten tulppaa kohti).
func _ote_kohti(malli: String, delta: float) -> Dictionary:
	var o := _ote(malli)
	if _ote_nyt.is_empty() or _ote_nyt.suku != malli.get_slice("_", 0):
		_ote_nyt = {"suku": malli.get_slice("_", 0), "rots": o.rots, "kasi": o.kasi, "kyynar": o.kyynar}
	elif not (_ote_nyt.kasi as Transform3D).is_equal_approx(o.kasi):
		var u := 1.0 - exp(-11.0 * delta)
		var ro := {}
		for i: int in o.rots:
			ro[i] = (_ote_nyt.rots.get(i, o.rots[i]) as Quaternion).slerp(o.rots[i], u)
		_ote_nyt = {"suku": _ote_nyt.suku, "rots": ro, "kasi": (_ote_nyt.kasi as Transform3D).interpolate_with(o.kasi, u), "kyynar": (_ote_nyt.kyynar as Vector3).lerp(o.kyynar, u)}
	return _ote_nyt


func _ote(malli: String) -> Dictionary:
	if not _otteet.has(malli):
		_otteet[malli] = tee_ote(malli)
	return _otteet[malli]


## kierto < 0: taulukon arvo. Testi hakee kierron ja kyynärpään.
func tee_ote(malli: String, kierto := -1.0, kyynar := Vector3.ZERO, kallistus := -9.0) -> Dictionary:
	if TANGOT.has(malli):
		var o: Array = TANGOT[malli]
		return _omat.ote(o[0], o[1], o[2], float(o[3]) * TAU / 24.0 if kierto < 0.0 else kierto, o[4] if kyynar == Vector3.ZERO else kyynar, o[5])
	var o: Array = PINSETIT[malli]
	var g := Ote.pinch_fit(_omat.hahmo, o[0], o[1], {"kallistus": o[5] if kallistus < -8.0 else kallistus}.merged(TIUKKA if malli.begins_with("hattu") else NYRKKI))
	return {"rots": g.rots, "kyynar": o[4] if kyynar == Vector3.ZERO else kyynar, "kasi": Transform3D(Basis(Vector3.RIGHT, PI / 2.0)) \
		* Transform3D(Basis(Vector3.UP, float(o[3]) * TAU / 24.0 if kierto < 0.0 else kierto), Vector3(0, o[2], 0)) * Transform3D(g.obj_basis, g.center).affine_inverse()}


## Käden esine kuvan ulkopuolella lantion vieressä (käsi tulee ja lähtee tätä kautta).
func _piilo(s := 1.0) -> Transform3D:
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(0.2, 0.3 * s, 0)), _cam.transform.origin + _omat.katse() * Vector3(0.3 * s, -0.46, 0.02))


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), clampf(u, 0.0, 1.0)), a.origin.lerp(b.origin, u))


## Räikkä mutterilla: suu mutterin päällä, varsi pelaajaan päin (akku) tai ylös (hihna). k = varren kulma.
func _raikan_asento(napa: String, k: float) -> Transform3D:
	if napa == "hihna":
		var t := M.kiristyspultti(d)
		return Transform3D(t.basis * Basis(Vector3.BACK, k + hihna_kulma), t.origin + t.basis.z * 0.0015)
	var kk := _kenka(napa)
	var p: Vector3 = kk.transform * (kk.mutteri as Node3D).position
	# Varsi (-Y) pelaajaan (-Z), suu alas (+Z ylös).
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)) * Basis(Vector3.BACK, k + float(raikka_kulma[napa])), p)


## Räikän vääntö: nappi pohjassa varsi kulkee edestakaisin, hiiri nopeuttaa. suunta +1 = auki, -1 = kiinni (mutterin päältä katsoen).
## Palauttaa mutterin kiertymän (rad); paluusuunnassa räikkä vain naksuu.
func _raikkaa(delta: float, suunta: float, hiiri: float) -> float:
	var dk := _rs * 2.7 * delta
	if absf(hiiri) > 0.004:
		_rs = signf(hiiri)
		dk = clampf(hiiri * 2.2, -0.22, 0.22)
	var ennen := _rk
	_rk = clampf(_rk + dk, -0.34, 0.34)
	dk = _rk - ennen
	if absf(_rk) >= 0.34:
		_rs = -signf(_rk)
	if dk * suunta > 0.0:
		return absf(dk)
	_naks += absf(dk)
	if _naks > 0.13:
		_naks = 0.0
		var a: AudioStreamPlayer = _aanet.naks
		a.pitch_scale = randf_range(0.94, 1.06)
		a.volume_db = -10.0
		a.play()
	return 0.0


func _harjan_asento(napa: String, t: float) -> Transform3D:
	var kk := _kenka(napa)
	var p: Vector3 = kk.transform * Vector3(0, 0.017, 0.004)
	var y := (harja_varsi[napa] as Vector3).normalized()  # varsi pelaajaan ja vähän ylös
	var z := (Vector3(0, -1, 0) - y * y.dot(Vector3(0, -1, 0))).normalized()
	var bs := Basis(y.cross(z), y, z)
	return Transform3D(bs, p - z * 0.028 + y * 0.019 * sin(t * 15.0) + bs.x * 0.006 * sin(t * 6.3))


func _kengan_asento(napa: String) -> Transform3D:
	var kk := _kenka(napa)
	var s: Vector3 = kk.sivu()
	return Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)), kk.transform * ( s * 0.025 + Vector3(0, 0.01, 0)))


func _hatun_asento(k: int) -> Transform3D:
	return (d.johdot[k].hattu_n as Node3D).transform


## Kahvan keskikohta: esineen +Y = akun +X.
func _kahvan_asento(n: Node3D) -> Transform3D:
	var kahva := n.get_node("Kahva") as Node3D
	return Transform3D(n.transform.basis.orthonormalized() * Basis(Vector3.BACK, -PI / 2.0), n.transform * kahva.position)


func _aloita_teko(laji: String, id: Variant) -> void:
	_teko = {"laji": laji, "id": id, "t": 0.0, "alku": _piilo(), "osa": "tulo", "noja": true, "kohta": Transform3D(), "tauko": 0.0}
	_rk = 0.0
	_rs = 1.0
	_puristus = 1.0
	match laji:
		"irrota", "kirista":
			_malli = "raikka"
			_rs = -1.0 if laji == "irrota" else 1.0
			_teko.kohta = _raikan_asento(id, 0.0)
			_teko.kohdat = [_raikan_asento(id, -0.34), _raikan_asento(id, 0.34)]
		"harjaa":
			_malli = "harja"
			_teko.kohta = _harjan_asento(id, 0.0)
			_teko.kohdat = [_harjan_asento(id, 0.105), _harjan_asento(id, 0.314)]
		"nosta", "kiinnita":
			_malli = "kenka"
			_teko.kohta = _kengan_asento(id)
		"vanha", "uusi":
			_malli = "kahva"
			_teko.kohta = _kahvan_asento(d[laji])
			_teko.lahto = (d[laji] as Node3D).transform
			_teko.katse = (d[laji] as Node3D).position + Vector3(0, 0.16, 0)
		"ota":
			_malli = "hattu_lepo"
			_teko.kohta = _hatun_asento(id)
		"paina":
			_malli = "hattu"
			_teko.alku = _kt
			_teko.kohta = M.tulppa(id)
		"laske":
			_malli = "hattu_lepo"
			_teko.alku = _kt
			_teko.kohta = M.lepo(id)
		"hihna":
			_malli = "raikka_hihna"
			_malli_l = "rauta"
			_rs = -1.0
			_voima = 0.0
			_teko.kohta = _raikan_asento("hihna", 0.0)
			_teko.kohta_l = M.kanki(d)
			_teko.alku_l = _piilo(-1.0)
	if laji in ["irrota", "kirista", "harjaa", "hihna"]:
		mouse_aims = false
	_kt = _teko.alku


## Käsi pois: suoraan ulos (d metriä suuntaan ulos) ja lantion viereen.
func _lahto(a: Transform3D, u: float, ulos: Vector3) -> Transform3D:
	var ulkona := Transform3D(a.basis, a.origin + ulos)
	return _vali(a, ulkona, smoothstep(0.0, 0.4, u)) if u < 0.4 else _vali(ulkona, _piilo(), smoothstep(0.0, 1.0, (u - 0.4) / 0.6))


func _valmis_teko() -> void:
	_teko = {}
	_malli = ""
	_malli_l = ""
	mouse_aims = true


func _osaan(osa: String) -> void:
	_teko.osa = osa
	_teko.t0 = _teko.t
	_teko.mista = _kt
	if osa == "lahto":
		_teko.noja = false
		mouse_aims = true


func _teko_askel(delta: float) -> void:
	if _teko.is_empty():
		return
	var edel: float = _teko.t
	_teko.t += delta
	var t: float = _teko.t
	var raja := func(x: float) -> bool: return edel < x and t >= x
	match _teko.laji:
		"irrota", "kirista":
			_teko_mutteri(delta, t, _teko.id, _teko.laji == "irrota")
		"harjaa":
			_teko_harja(delta, t, _teko.id)
		"nosta":
			_teko_nosta(t, _teko.id)
		"kiinnita":
			_teko_kiinnita(t, raja, _teko.id)
		"vanha", "uusi":
			_teko_akku(t, raja, _teko.laji)
		"ota":
			var lepo := _hatun_asento(_teko.id)
			_puristus = 0.55 + 0.45 * smoothstep(0.24, 0.34, t)
			_kt = _vali(Transform3D(lepo.basis, lepo.origin + Vector3(0, 0.12, -0.1)), lepo, smoothstep(0.18, 0.3, t)) if t > 0.18 else _vali(_teko.alku, Transform3D(lepo.basis, lepo.origin + Vector3(0, 0.12, -0.1)), smoothstep(0.0, 0.2, t))
			if t > 0.36:
				_kadessa = _teko.id
				_kt = lepo
				Sfx.play("cloth", -14.0, 1.5)
				_valmis_teko()
				_malli = "hattu"
		"laske":
			var lepo := M.lepo(_teko.id)
			var ylla := Transform3D(lepo.basis, lepo.origin + Vector3(0, 0.05, -0.02))
			if t < 0.34:
				_kt = _vali(_teko.alku, ylla, smoothstep(0.0, 0.2, t)) if t < 0.2 else _vali(ylla, lepo, smoothstep(0.2, 0.32, t))
				d.johdot[_teko.id].hattu(_kt)
			else:
				_kadessa = -1
				_teko.noja = false
				_puristus = 1.0 - 0.45 * smoothstep(0.34, 0.42, t)
				_kt = _lahto(lepo, clampf((t - 0.38) / 0.28, 0.0, 1.0), Vector3(0, 0.07, -0.05))
				if t > 0.68:
					_valmis_teko()
		"paina":
			_teko_paina(t, raja, _teko.id)
		"hihna":
			_teko_hihna(delta, t)


## Räikkä mutterille; nappi pohjassa se aukeaa tai kiristyy. Plussaan ei kosketa, kun miinus on kiinni.
func _teko_mutteri(delta: float, t: float, napa: String, auki: bool) -> void:
	var kk := _kenka(napa)
	var paalla := _raikan_asento(napa, _rk)
	_teko.kohta = _raikan_asento(napa, 0.0)
	match _teko.osa:
		"tulo":
			var ylla := Transform3D(paalla.basis, paalla.origin + Vector3(0, 0.07, 0))
			_kt = _vali(_teko.alku, ylla, smoothstep(0.0, 0.3, t)) if t < 0.3 else _vali(ylla, paalla, smoothstep(0.3, 0.42, t))
			if t >= 0.42:
				Sfx.play("kilahdus", -16.0, 1.4)
				if auki and napa == "plus" and not _irti.miinus:
					_kipinoi(paalla.origin)
					_moka("a_kipina_irti")
					_osaan("lahto")
					return
				_osaan("tyo")
		"tyo":
			if not _painettu():
				_teko.tauko += delta
				if _teko.tauko > 0.12:
					if absf(_teko.t - float(_teko.t0)) < 0.35:
						_sano("Pidä nappi pohjassa, niin räikkä vääntää.")
					_osaan("lahto")
				return
			_teko.tauko = 0.0
			var kierretty := _raikkaa(delta, 1.0 if auki else -1.0, _hiiri.x)
			if kierretty > 0.0:
				_hylsy += kierretty
				(kk.mutteri as Node3D).rotate_y(kierretty if auki else -kierretty)
				if auki and fmod(_hylsy, 0.35) < kierretty and _kiri[napa] > 0.6:
					Sfx.play("pedal_creak", -15.0, randf_range(1.3, 1.6))
			_kiri[napa] = clampf(_kiri[napa] + (-kierretty if auki else kierretty) / 1.75, 0.0, 1.0)
			kk.asento(M.napakohta(napa), 0.0, _kiri[napa])
			_kt = _raikan_asento(napa, _rk)
			if auki and _kiri[napa] <= 0.0:
				_osaan("lahto")
				_teko.sitten = "nosta"
			elif not auki and _kiri[napa] >= 1.0:
				Sfx.play("bike_clunk", -4.0)
				_osaan("lahto")
				if napa == "plus":
					_huuda("a_plus", 1.0, true)
				elif _kiri.plus >= 1.0:
					_seuraavaan("a_valmis")
		"lahto":
			var u := (t - float(_teko.t0)) / 0.34
			_kt = _lahto(_teko.mista, clampf(u, 0.0, 1.0), Vector3(0, 0.08, -0.04))
			if u >= 1.0:
				if _teko.get("sitten", "") == "nosta" and _jalkeen == "":
					_aloita_teko("nosta", napa)
				else:
					_valmis_teko()


## Löysätty kenkä sormin irti navasta ja sivuun.
func _teko_nosta(t: float, napa: String) -> void:
	var kk := _kenka(napa)
	_teko.katse = kk.transform * Vector3(0, 0.014, 0.012)
	if t < 0.86:
		var u := smoothstep(0.36, 0.84, t)
		kk.asento(M.napakohta(napa), u, 0.0)
		var tf := _kengan_asento(napa)
		_teko.kohta = tf
		_puristus = 0.5 + 0.5 * smoothstep(0.24, 0.34, t)
		var ylla := Transform3D(tf.basis, tf.origin + Vector3(0, 0.09, -0.03))
		_kt = tf if t > 0.32 else (_vali(_teko.alku, ylla, smoothstep(0.0, 0.2, t)) if t < 0.2 else _vali(ylla, tf, smoothstep(0.2, 0.32, t)))
		return
	if not _irti[napa]:
		_irti[napa] = true
		_teko.noja = false
		Sfx.play("bike_clunk", -8.0)
		if _irti.plus and _irti.miinus:
			_huuda("a_irti", 1.0, true)
		else:
			_huuda("a_miinus", 1.0, true)
	_puristus = 1.0 - 0.45 * smoothstep(0.86, 0.94, t)
	_kt = _lahto(_kengan_asento(napa), clampf((t - 0.9) / 0.3, 0.0, 1.0), Vector3(0, 0.08, -0.03))
	if t > 1.2:
		_valmis_teko()


func _teko_kiinnita(t: float, raja: Callable, napa: String) -> void:
	var kk := _kenka(napa)
	var vaara: bool = napa == "miinus" and _kiri.plus < 1.0
	var u := 1.0 - smoothstep(0.36, 0.8, t)
	if vaara:
		u = maxf(u, 0.14) if t < 0.74 else smoothstep(0.74, 0.92, t)
	_teko.katse = kk.transform * Vector3(0, 0.014, 0.012)
	if t < 0.95:
		kk.asento(M.napakohta(napa), u, 0.0)
		var tf := _kengan_asento(napa)
		_teko.kohta = tf
		_puristus = 0.5 + 0.5 * smoothstep(0.24, 0.34, t)
		var ylla := Transform3D(tf.basis, tf.origin + Vector3(0, 0.09, -0.03))
		_kt = tf if t > 0.32 else (_vali(_teko.alku, ylla, smoothstep(0.0, 0.2, t)) if t < 0.2 else _vali(ylla, tf, smoothstep(0.2, 0.32, t)))
		if raja.call(0.74) and vaara:
			_kipinoi(M.napakohta(napa).origin + Vector3(0, 0.02, 0))
			_moka("a_kipina_kiinni")
		return
	if not vaara and _irti[napa]:
		_irti[napa] = false
		_kiri[napa] = 0.0
		Sfx.play("kilahdus", -13.0, 0.9)
	_teko.noja = false
	_puristus = 1.0 - 0.45 * smoothstep(0.95, 1.03, t)
	_kt = _lahto(_kengan_asento(napa), clampf((t - 1.0) / 0.28, 0.0, 1.0), Vector3(0, 0.08, -0.03))
	if t > 1.28:
		_valmis_teko()


func _teko_harja(delta: float, t: float, napa: String) -> void:
	var kk := _kenka(napa)
	_teko.kohta = _harjan_asento(napa, 0.0)
	match _teko.osa:
		"tulo":
			var ylla := _harjan_asento(napa, 0.0)
			ylla.origin += Vector3(0, 0.06, -0.02)
			_kt = _vali(_teko.alku, ylla, smoothstep(0.0, 0.26, t)) if t < 0.26 else _vali(ylla, _harjan_asento(napa, 0.0), smoothstep(0.26, 0.36, t))
			if t >= 0.36:
				_osaan("tyo")
		"tyo":
			if not _painettu():
				_teko.tauko += delta
				if _teko.tauko > 0.12:
					if absf(_teko.t - float(_teko.t0)) < 0.35:
						_sano("Pidä nappi pohjassa ja harjaa.")
					_osaan("lahto")
				return
			_teko.tauko = 0.0
			var ty: float = t - float(_teko.t0)
			_kt = _harjan_asento(napa, ty)
			_puhdas[napa] = minf(_puhdas[napa] + delta * (0.72 + clampf(_hiiri.length() * 9.0, 0.0, 0.8)), 1.0)
			kk.puhdista(_puhdas[napa])
			if fmod(ty, 0.13) < delta:
				var c := Color(0.62, 0.8, 0.72) if napa == "plus" else Color(0.85, 0.87, 0.83)
				Roiskeet.palat3d(self, kk.transform * Vector3(0, 0.02, 0), c, 5, 0.7, Vector3(0.0035, 0.002, 0.003))
				Roiskeet.polly3d(self, kk.transform * Vector3(0, 0.02, 0), Color(c.r, c.g, c.b, 0.35), 4, 0.35, 0.03, false, -0.4, 0.7)
			if fmod(ty, 0.21) < delta:
				Sfx.play("saw", -20.0, randf_range(2.3, 2.7), 0.12)
			if _puhdas[napa] >= 1.0:
				kk.puhdista(1.0)
				Sfx.play("kilahdus", -14.0, 1.7)
				_osaan("lahto")
				if _puhdas.plus >= 1.0 and _puhdas.miinus >= 1.0 and _vanha == "maassa" and _uusi == "laatikolla":
					_huuda("a_pois", 1.0, true)
		"lahto":
			var u := (t - float(_teko.t0)) / 0.34
			_kt = _lahto(_teko.mista, clampf(u, 0.0, 1.0), Vector3(0, 0.08, -0.04))
			if u >= 1.0:
				_valmis_teko()


## Akku kahvasta: ylös telineestä, etupalkin yli ja maahan, tai laatikolta telineeseen.
const NOSTO := 1.9  # kannon kesto (s)


func _teko_akku(t: float, raja: Callable, laji: String) -> void:
	var n: Node3D = d[laji]
	var a: Transform3D = _teko.lahto
	var b := _maassa() if laji == "vanha" else Transform3D(Basis.IDENTITY, M.AKKU)
	if laji == "uusi" and (_vanha != "maassa" or _puhdas.plus < 1.0 or _puhdas.miinus < 1.0) and _teko.t < 0.2:
		_valmis_teko()
		_sano("Vanha akku pois ensin." if _vanha != "maassa" else "Harjaa hapettuneet kengät ensin.")
		return
	var t1 := 0.42
	var t2 := t1 + 0.22
	var t3 := t2 + NOSTO
	var t4 := t3 + 0.2
	M.kahva(n, smoothstep(t1, t2, t) * (1.0 - smoothstep(t3, t4, t)))
	if t < t2:
		var tf := _kahvan_asento(n)
		var ylla := Transform3D(tf.basis, tf.origin + Vector3(0, 0.12, -0.04))
		_puristus = 0.45 + 0.55 * smoothstep(0.3, 0.42, t)
		_kt = tf if t > 0.4 else (_vali(_teko.alku, ylla, smoothstep(0.0, 0.26, t)) if t < 0.26 else _vali(ylla, tf, smoothstep(0.26, 0.4, t)))
	elif t < t3:
		if raja.call(t2 + 0.02):
			Sfx.play("grunt", -14.0, 1.0)
			Sfx.play("narina", -18.0, 1.3)
			if laji == "vanha":
				_vanha = "kädessä"
			else:
				_uusi = "kädessä"
		var u := smoothstep(0.0, 1.0, (t - t2) / NOSTO)
		_teko.suora = sin(clampf((t - t2) / NOSTO, 0.0, 1.0) * PI)
		var yla := maxf(a.origin.y, b.origin.y)
		var reuna := 0.93  # huippu n. 0,87: pohja etupalkin ja lokasuojan (0,8) yläpuolella
		var p: Vector3
		# Kolme osaa: nosto telineen yllä, siirto ja lasku; pyöristetty bezierillä.
		var ya := Vector3(a.origin.x, maxf(reuna, yla + 0.3), a.origin.z)
		var yb := Vector3(b.origin.x, maxf(reuna, yla + 0.3), b.origin.z)
		p = a.origin.bezier_interpolate(ya + Vector3(0, 0.12, 0), yb + Vector3(0, 0.12, 0), b.origin, u)
		var heilu := sin(t * 6.5) * 0.05 * sin(u * PI)
		n.transform = Transform3D(a.basis.slerp(b.basis, u) * Basis(Vector3.BACK, heilu), p)
		_kt = _kahvan_asento(n)
		_puristus = 1.0
	else:
		n.transform = b
		_teko.suora = 0.0
		if raja.call(t3 + 0.001) or (_vanha == "kädessä" and laji == "vanha") or (_uusi == "kädessä" and laji == "uusi"):
			Sfx.play("body_fall" if laji == "vanha" else "vasara_metalli", -8.0, 1.0 if laji == "vanha" else 0.7)
			_shake = 0.35
			if laji == "vanha":
				_vanha = "maassa"
				Roiskeet.polly3d(self, b.origin + Vector3(0, 0.03, 0), Color(0.55, 0.48, 0.38, 0.4), 14, 0.7, 0.09, false, -0.5, 0.9)
				_huuda("a_harja" if _puhdas.plus < 1.0 or _puhdas.miinus < 1.0 else "a_pois", 1.0, true)
			else:
				_uusi = "paikalla"
				_huuda("a_paikalla", 1.0, true)
		_teko.noja = t < t4
		_teko.katse = ASEMAT[0].katse
		_puristus = 1.0 - 0.55 * smoothstep(t4 - 0.06, t4 + 0.04, t)
		_kt = _kahvan_asento(n) if t < t4 else _lahto(_kahvan_asento(n), clampf((t - t4) / 0.34, 0.0, 1.0), Vector3(0, 0.12, -0.03))
		if t > t4 + 0.6:
			_valmis_teko()
			return
	if t < t3:
		_teko.katse = n.position + Vector3(0, 0.14, 0)
	_teko.kohta = _kahvan_asento(n)


func _teko_paina(t: float, raja: Callable, c: int) -> void:
	var tf := M.tulppa(c)
	var edessa := tf.translated_local(Vector3(0, 0, 0.055))
	var k := _kadessa
	var oikea: bool = k < 0 or M.SYTYTYS[k] == c
	if t < 0.5:
		_kt = _vali(_teko.alku, edessa, smoothstep(0.03, 0.34, t)) if t < 0.34 else _vali(edessa, tf, smoothstep(0.34, 0.48, t))
	if raja.call(0.48):
		Sfx.play("korkki", -9.0, 0.8)
		d.johdot[k].hattu(tf)
		if oikea:
			d.johdot[k].sylinteri = c
			_kadessa = -1
			Roiskeet.polly3d(self, tf * Vector3(0, 0, 0.01), Color(1.0, 0.9, 0.5, 0.8), 8, 0.6, 0.012, true, -1.0, 0.4)
			var kaikki := range(4).all(func(q: int) -> bool: return d.johdot[q].sylinteri > 0)
			if kaikki:
				_seuraavaan("b_valmis")
			else:
				_huuda("b_oikein", 0.7)
		else:
			_teko.ohi = true
			_yskaise()
			_moka("b_vaarin")
	if _teko.has("ohi"):  # väärä sylinteri: hattu pois tulpasta takaisin käteen
		if t >= 0.5:
			_kt = _vali(tf, edessa, smoothstep(0.95, 1.15, t))
		if t > 1.18:
			_valmis_teko()
			_malli = "hattu"
	elif t >= 0.5:
		_teko.noja = t < 0.56
		_puristus = 1.0 - 0.45 * smoothstep(0.5, 0.58, t)
		_kt = _lahto(tf, clampf((t - 0.54) / 0.3, 0.0, 1.0), tf.basis.z * 0.07)
		if t > 0.84:
			_valmis_teko()


## Hihnan kiristys: vasen käsi vääntää kangella laturia ulos, oikea kiertää pulttia, kun kireys on vihreällä.
func _teko_hihna(delta: float, t: float) -> void:
	_teko.kohta = _raikan_asento("hihna", 0.0)
	_teko.kohdat = [_raikan_asento("hihna", -0.34), _raikan_asento("hihna", 0.34)]
	_teko.kohta_l = M.kanki(d)
	match _teko.osa:
		"tulo":
			var kl := M.kanki(d)
			var ylla := Transform3D(kl.basis, kl.origin - kl.basis.y * 0.12)
			_kl = _vali(_teko.alku_l, ylla, smoothstep(0.0, 0.34, t)) if t < 0.34 else _vali(ylla, kl, smoothstep(0.34, 0.5, t))
			var kr := _raikan_asento("hihna", 0.0)
			var ulkona := Transform3D(kr.basis, kr.origin + kr.basis.z * 0.09)
			_kt = _vali(_teko.alku, ulkona, smoothstep(0.1, 0.42, t)) if t < 0.42 else _vali(ulkona, kr, smoothstep(0.42, 0.56, t))
			if t >= 0.58:
				Sfx.play("vasara_metalli", -16.0, 1.2)
				_osaan("tyo")
		"tyo":
			if not _painettu():
				_teko.tauko += delta
				if _teko.tauko > 0.12:
					if _kierto > 0.12 or _kireys > 0.3:
						(_aanet.vinku as AudioStreamPlayer).volume_db = -9.0
						(_aanet.vinku as AudioStreamPlayer).play()
						_huuda("c_loysa", 1.0, true)
					else:
						_sano("Pidä nappi pohjassa ja vedä hiirellä vasemmalle.")
					_hihna_irti()
					return
			else:
				_teko.tauko = 0.0
				var nappi := Input.get_axis("right", "left") * 0.55 * delta
				_voima = clampf(_voima - _hiiri.x * 0.95 + nappi - 0.075 * delta, 0.0, 1.0)
			var tav := lerpf(0.12, 1.08, _voima) + (0.03 * sin(_t * 1.7) + 0.016 * sin(_t * 4.1 + 1.0)) * smoothstep(0.0, 0.3, _voima)
			var ennen := _kireys
			_kireys = lerpf(_kireys, tav, 1.0 - exp(-8.0 * delta))
			if floorf(_kireys * 9.0) > floorf(ennen * 9.0):
				Sfx.play("pedal_creak", -14.0, 0.7 + 0.5 * _kireys)
			M.kireys(d, _kireys)
			_kl = M.kanki(d)
			if _kireys >= GREEN_LO and _kireys <= GREEN_HI:
				var k := _raikkaa(delta, -1.0, 0.0)
				(d.laturi.get_meta("mutteri") as Node3D).rotate_x(-k)
				_kierto = minf(_kierto + delta / PULTTI_AIKA, 1.0)
			_kt = _raikan_asento("hihna", _rk)
			_yli = _yli + delta if _kireys > KIREA else 0.0
			if _yli > 0.22:
				Sfx.play("bike_clunk", 1.0)
				Sfx.play("punch_heavy", -8.0, 1.2)
				_shake = 1.0
				_moka("c_kirea")
				_hihna_irti()
			elif _kierto >= 1.0:
				Sfx.play("bike_clunk", -3.0)
				_teko.valmis = true
				_osaan("lahto")
				_teko.mista_l = _kl
				_seuraavaan("c_valmis")
		"lahto":
			var u := clampf((t - float(_teko.t0)) / 0.45, 0.0, 1.0)
			if not _teko.has("valmis"):
				_kireys = lerpf(_kireys, 0.12, 1.0 - exp(-10.0 * delta))
				M.kireys(d, _kireys)
			_kt = _lahto(_teko.mista, u, (_teko.mista as Transform3D).basis.z * 0.09)
			var l: Transform3D = _teko.mista_l
			var ylla := Transform3D(l.basis, l.origin - l.basis.y * 0.14)
			_kl = _vali(l, ylla, smoothstep(0.0, 0.45, u)) if u < 0.45 else _vali(ylla, _piilo(-1.0), smoothstep(0.45, 1.0, u))
			if u >= 1.0:
				_valmis_teko()


func _hihna_irti() -> void:
	_kierto = 0.0
	_yli = 0.0
	_voima = 0.0
	_osaan("lahto")
	_teko.mista_l = _kl


## Esineet käsiin ja kädet esineisiin joka ruutu.
func _kadet(delta: float) -> void:
	_kum = lerpf(_kum, _kumarruksen_kohde(), 1.0 - exp(-12.0 * delta))
	if _kadessa >= 0 and _teko.is_empty():
		var tav := _cam.transform * Transform3D(Basis.IDENTITY, Vector3(0.085, -0.075, -0.46))
		tav.basis = M.tulppa(1).basis
		if _kohde.get("laji", "") == "paina":
			tav = _vali(tav, M.tulppa(_kohde.id).translated_local(Vector3(0, 0, 0.14)), 0.45)
		_kt = _vali(_kt, tav, 1.0 - exp(-12.0 * delta))
		_malli = "hattu"
	if _kadessa >= 0 and _teko.get("laji", "") != "laske":
		d.johdot[_kadessa].hattu(_kt)
	for laji: String in _tyokalut:
		var n: Node3D = _tyokalut[laji]
		n.visible = (_malli == laji or (laji == "raikka" and _malli == "raikka_hihna") or _malli_l == laji) and _loppu_t < 0.0
		if n.visible:
			n.transform = _kl if laji == "rauta" else _kt
	if _loppu_t >= 0.0:
		_omat.paivita(0.0, {})
		return
	var k := {}
	if _malli == "":
		_ote_nyt = {}
	else:
		var o := _ote_kohti(_malli, delta)
		k["_r"] = [o if _puristus > 0.99 else {"rots": Ote.osittain(_omat.hahmo, o.rots, _puristus), "kasi": o.kasi, "kyynar": o.kyynar}, _kt]
	if _malli_l != "":
		k["_l"] = [_ote(_malli_l), _kl]
	_omat.paivita(_kum, k)


# --- Botti (testi ja esittely) -----------------------------------------------------------------------------------------

## Seuraava oikea kohde.
func _seuraava() -> Dictionary:
	var haluttu := []
	match vaihe:
		0:
			if _vanha == "paikalla":
				haluttu = [["irrota", "miinus"], ["irrota", "plus"], ["vanha", 0]]
			elif _uusi == "laatikolla":
				haluttu = [["harjaa", "plus"], ["harjaa", "miinus"], ["uusi", 0]]
			else:
				haluttu = [["kiinnita", "plus"], ["kirista", "plus"], ["kiinnita", "miinus"], ["kirista", "miinus"]]
		1:
			haluttu = [["paina", M.SYTYTYS[_kadessa]]] if _kadessa >= 0 else [["ota", 0], ["ota", 1], ["ota", 2], ["ota", 3]]
		2:
			haluttu = [["hihna", 0]]
	var k := _kohteet()
	for h: Array in haluttu:
		for x: Dictionary in k:
			if x.laji == h[0] and x.id == h[1]:
				return x
	return {}


func _botti(delta: float) -> void:
	testi_alas = 0
	if _loppu_t >= 0.0 or not _matka.is_empty() or _odota >= 0.0:
		return
	if not _teko.is_empty():
		testi_alas = 1
		if _teko.laji == "hihna":
			_hiiri.x = -clampf((0.54 - _voima) * 0.6, -0.4, 0.4) * delta * 6.0
		_bot_t = 0.35
		return
	var s := _seuraava()
	if s.is_empty():
		return
	var a := _aim_to(s.p)
	var u := 1.0 - exp(-6.0 * delta)
	_yaw += wrapf(a.x - _yaw, -PI, PI) * u
	_pitch = lerpf(_pitch, a.y, u)
	_bot_t -= delta
	if _bot_t < 0.0 and _kohde.get("laji", "") == s.laji and _kohde.id == s.id and _kulma(s.p) < 0.03:
		_action()


# --- Testi -------------------------------------------------------------------------------------------------------------

func edistys() -> Dictionary:
	return {"vaihe": vaihe, "virheet": virheet, "kiri": _kiri.duplicate(), "irti": _irti.duplicate(), "vanha": _vanha, "uusi": _uusi, "kadessa": _kadessa,
		"sylinterit": range(4).map(func(k: int) -> int: return d.johdot[k].sylinteri), "kireys": _kireys, "kierto": _kierto}


## Kohteeseen tähtäys ja klikkaus lajin ja tunnuksen mukaan. false, jos kohdetta ei ole tarjolla.
func testi_klikkaa(laji: String, id: Variant) -> bool:
	for k: Dictionary in _kohteet():
		if k.laji == laji and k.id == id:
			var a := _aim_to(k.p)
			_yaw = a.x
			_pitch = a.y
			_update_camera(0.0)
			_kohde = k
			_action()
			return true
	return false


# --- Käyttöliittymä ----------------------------------------------------------------------------------------------------

func _ruudulla(p: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(p))


func _teksti(ci: Control, p: Vector2, t: String, koko: int, c: Color, w := -1.0) -> void:
	ci.draw_string(ThemeDB.fallback_font, p, t, HORIZONTAL_ALIGNMENT_LEFT if w < 0.0 else HORIZONTAL_ALIGNMENT_CENTER, w, koko, c)


func _piirra_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	var tumma := Color(0.08, 0.07, 0.06, 0.8)
	if _musta > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, _musta))
	var esteet: Array = [Rect2(s * 0.5 - Vector2(190, 130), Vector2(380, 270))]
	if _loppu_t >= 0.0:
		if _loppu_t > 1.75:
			var w := 560.0
			var r := Rect2(s.x / 2.0 - w / 2.0, 64, w, 76)
			MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 12, 6)
			_teksti(ci, r.position + Vector2(0, 53), "HORIZON KÄY!", 42, Color(1.0, 0.82, 0.25), w)
			esteet = [r]
		for nimi: String in amikset:
			var ch: Node3D = amikset[nimi]
			var hp: Array = ["Head", "upperarm_l", "upperarm_r", "hand_l", "hand_r", "calf_l", "calf_r"].map(func(l: String) -> Vector3: return ch.global_transform * (ch.bone_position(l) as Vector3))
			hp.append(hp[0] + Vector3(0, 0.24, 0))
			esteet.append(Huutelu.este(_cam, hp, 10.0, s))
	else:
		# Vaihe vasemmalla: kolme merkkiä, tehdyt ruksattu. Mokat oikealla.
		var lw := 0.0
		for v: String in VAIHEET:
			lw = maxf(lw, f.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
		var r := Rect2(16, 12, lw + 56, 84)
		MG.box(ci, r, tumma, 9)
		for i in 3:
			var y := r.position.y + 25.0 + 23.0 * i
			var c := Color(0.62, 0.95, 0.55) if i < vaihe else (Color(1.0, 0.85, 0.35) if i == vaihe else Color(1, 1, 1, 0.45))
			ci.draw_arc(Vector2(r.position.x + 19, y - 5), 6.5, 0.0, TAU, 20, c, 1.8, true)
			if i < vaihe:
				ci.draw_polyline(PackedVector2Array([Vector2(r.position.x + 15.5, y - 5), Vector2(r.position.x + 18.5, y - 1.5), Vector2(r.position.x + 24, y - 10)]), c, 2.4, true)
			elif i == vaihe:
				ci.draw_circle(Vector2(r.position.x + 19, y - 5), 3.2, c)
			_teksti(ci, Vector2(r.position.x + 36, y), VAIHEET[i], 15, c)
		esteet.append(r)
		var mr := Rect2(s.x - 158, 12, 142, 32)
		MG.box(ci, mr, tumma, 9)
		_teksti(ci, mr.position + Vector2(12, 22), "Mokat", 16, vaalea)
		for i in MAX_ERR:
			var q := mr.position + Vector2(74 + 22 * i, 16)
			ci.draw_circle(q, 7.0, Color(0.95, 0.3, 0.2) if i < virheet else Color(1, 1, 1, 0.16))
			ci.draw_arc(q, 7.0, 0.0, TAU, 20, Color(1, 1, 1, 0.5), 1.4, true)
		esteet.append(mr)
		if _task.text != "":
			var w := f.get_string_size(_task.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x + 36.0
			MG.box(ci, Rect2(s.x / 2.0 - w / 2.0, 10, w, 38), tumma, 10)
		_piirra_kohde(ci, s, f, vaalea, esteet)
		if vaihe == 2 and _matka.is_empty():
			esteet.append(_piirra_kireys(ci, s, vaalea))
		if _viesti_t > 0.0:
			var w := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
			var v := Rect2(s.x / 2.0 - w / 2.0, s.y - 128, w, 42)
			MG.box(ci, v, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
			_teksti(ci, v.position + Vector2(0, 28), _viesti, 20, Color(0.2, 0.14, 0.08), w)
			esteet.append(v)
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, esteet, "%d%d%s" % [vaihe, _asema, _loppu_t >= 0.0])


func _piirra_kohde(ci: Control, s: Vector2, f: Font, vaalea: Color, esteet: Array) -> void:
	if vaihe == 1 and _kadessa >= 0 and _teko.is_empty():  # vapaat tulpat renkaina
		for c in range(1, 5):
			if _tulpassa(c) < 0:
				var q := _ruudulla(M.tulppa(c).origin)
				ci.draw_arc(q, 17.0 + 1.5 * sin(_t * 5.0), 0.0, TAU, 28, Color(0, 0, 0, 0.5), 4.0, true)
				ci.draw_arc(q, 17.0 + 1.5 * sin(_t * 5.0), 0.0, TAU, 28, Color(0.75, 1.0, 0.7, 0.9), 2.0, true)
	# Työn eteneminen renkaana mutterin tai kengän ympärillä.
	if _teko.get("osa", "") == "tyo" and _teko.laji in ["irrota", "kirista", "harjaa"]:
		var napa: String = _teko.id
		var v: float = {"irrota": 1.0 - float(_kiri[napa]), "kirista": _kiri[napa], "harjaa": _puhdas[napa]}[_teko.laji]
		var q := _ruudulla(_kenka(napa).transform * Vector3(0, 0.014, 0.012))
		ci.draw_arc(q, 46.0, 0.0, TAU, 40, Color(0, 0, 0, 0.45), 9.0, true)
		ci.draw_arc(q, 46.0, -PI / 2.0, -PI / 2.0 + TAU * v, 40, Color(0.65, 1.0, 0.55), 5.5, true)
	if _kohde.is_empty() or not _vapaa():
		return
	var w := f.get_string_size(_kohde.nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26.0
	var q := _ruudulla(_kohde.p)
	var sade := 26.0 if _kohde.laji in ["vanha", "uusi", "hihna", "jakaja"] else 21.0
	ci.draw_arc(q, sade, 0.0, TAU, 30, Color(0, 0, 0, 0.55), 5.0, true)
	ci.draw_arc(q, sade, 0.0, TAU, 30, Color(1.0, 0.85, 0.35), 2.5, true)
	var r := Rect2(clampf(q.x - w / 2.0, 12.0, s.x - w - 12.0), q.y - 74.0 if q.y > 190.0 else q.y + 40.0, w, 32)
	MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.85), 8)
	_teksti(ci, r.position + Vector2(13, 22), _kohde.nimi, 18, vaalea)
	esteet.append(r)


## Hihnan kireysmittari oikeassa reunassa: vihreä alue, neula ja pultin kiristyminen.
func _piirra_kireys(ci: Control, s: Vector2, vaalea: Color) -> Rect2:
	var h := 270.0
	var r := Rect2(s.x - 92, s.y * 0.28, 26, h)
	var tausta := Rect2(r.position - Vector2(36, 34), r.size + Vector2(66, 72))
	MG.box(ci, tausta, Color(0.08, 0.07, 0.06, 0.82), 10)
	_teksti(ci, Vector2(tausta.position.x, tausta.position.y + 22), "KIREYS", 15, vaalea, tausta.size.x)
	for k in 27:
		var v := (k + 0.5) / 27.0
		var c := Color(0.25, 0.9, 0.32) if v >= GREEN_LO and v <= GREEN_HI else (Color(1.0, 0.74, 0.18) if v < KIREA else Color(1.0, 0.2, 0.1))
		ci.draw_rect(Rect2(r.position.x, r.end.y - (k + 1) * 10.0 + 1, r.size.x, 8), c if v <= _kireys else c.darkened(0.72))
	var y := r.end.y - clampf(_kireys, 0.0, 1.0) * h
	ci.draw_colored_polygon(PackedVector2Array([Vector2(r.position.x - 4, y), Vector2(r.position.x - 17, y - 8), Vector2(r.position.x - 17, y + 8)]), vaalea)
	var y1 := r.end.y - GREEN_HI * h
	var y0 := r.end.y - GREEN_LO * h
	ci.draw_rect(Rect2(r.end.x + 5, y1, 5, y0 - y1), Color(0, 0, 0, 0.5))
	ci.draw_rect(Rect2(r.end.x + 5, y0 - (y0 - y1) * _kierto, 5, (y0 - y1) * _kierto), Color.WHITE)
	_teksti(ci, Vector2(tausta.position.x, tausta.end.y - 12), "PULTTI %d %%" % roundi(_kierto * 100.0), 14, vaalea, tausta.size.x)
	return tausta


# --- Äänet -------------------------------------------------------------------------------------------------------------

func _aani(st: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = st
	add_child(p)
	return p


static func _wav(samples: PackedFloat32Array, rate: int) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w


## Räikän naksahdus: lyhyt metallinen isku.
static func _naksahdus() -> AudioStreamWAV:
	var rate := 22050
	var s := PackedFloat32Array()
	s.resize(int(rate * 0.035))
	for i in s.size():
		var t := float(i) / rate
		s[i] = (0.5 * sin(TAU * 3900.0 * t) + 0.3 * sin(TAU * 6100.0 * t) + 0.4 * randf_range(-1, 1)) * exp(-t * 210.0)
	return _wav(s, rate)


## Kipinän räsähdys: vaimeneva sarja naksahduksia.
static func _ratina(secs: float) -> AudioStreamWAV:
	var rate := 22050
	var s := PackedFloat32Array()
	s.resize(int(rate * secs))
	var purske := 0
	for i in s.size():
		var t := float(i) / rate
		if purske <= 0 and randf() < 0.006:
			purske = randi_range(30, 260)
		s[i] = randf_range(-1, 1) * (0.9 if purske > 0 else 0.12) * exp(-t * 6.0)
		purske -= 1
	return _wav(s, rate)


## Löysän hihnan vinkuna: kitkaääni, jonka korkeus huojuu ja laskee.
static func _vinkuna(secs: float) -> AudioStreamWAV:
	var rate := 22050
	var s := PackedFloat32Array()
	s.resize(int(rate * secs))
	var vaihe_k := 0.0
	for i in s.size():
		var t := float(i) / rate
		var u := t / secs
		vaihe_k += TAU * (1750.0 - 420.0 * u + 60.0 * sin(TAU * 23.0 * t)) / rate
		var y := sin(vaihe_k) + 0.5 * sin(2.0 * vaihe_k) + 0.25 * sin(3.0 * vaihe_k)
		s[i] = y * 0.4 * smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.6, 1.0, u)) * (0.75 + 0.25 * sin(TAU * 31.0 * t))
	return _wav(s, rate)
