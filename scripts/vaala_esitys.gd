extends "res://scripts/kasipeli.gd"
## Valentin Vaala -elokuvapäivien esitys Vaalan Veturitallissa (#250 P14): pelaaja säestää mykkäelokuvaa (mykkafilmi.gd) veivattavalla
## matkagramofonilla (matkagramofoni.gd) omin käsin. Peli on salin (veturitalli_sali.gd) pöydän lapsena: origo pöydän pinnalla gramofonin alla,
## -Z kankaaseen, +Z pelaajaan. Gramofoni on käännetty niin, että veivi on pelaajan puolella ja kansi oikealla.
##   "odotus" – ensimmäisellä kerralla sali ja filmi rakennetaan alkutekstin takana.
##   "alku"   – valot päällä, koneenkäyttäjä odottaa merkkiä; E aloittaa.
##   "esitys" – filmi juoksee koko ajan. Joka kohtaukseen sopii oma levynsä (käsiohjelma pöydällä): valinta -> levy lautaselle -> varsi levylle ->
##              neula alas -> soi. Vieteri löystyy, ja musiikki venyy, ellei pelaaja veivaa. Välillä neula jää jumiin ja vartta pitää tönäistä.
##   "loppu"  – valot syttyvät ja yleisö taputtaa sen mukaan, miten säestys osui.
## tulos(): {"quit", "osuus": 0..1, "kohtaukset": {id: 0..1}}.

const Sali := preload("res://scripts/veturitalli_sali.gd")
const Gramofoni := preload("res://scripts/matkagramofoni.gd")
const Iskelmat := preload("res://scripts/iskelmat.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")

## Laji -> [lapun sana, äänitteet (iskelmat.gd otsikko)]. Lajit ovat tunnelman mukaan, haikea ei ole tanssin nimi.
const LAJIT := {
	"jenkka": ["JENKKA", ["Kylän jenkka"]],
	"polkka": ["POLKKA", ["Säkkijärven polkka", "Immu-polkka"]],
	"valssi": ["VALSSI", ["Kulkurin valssi", "Orpopojan valssi", "Pääskysvalssi", "Juhannusvalssi"]],
	"hidas": ["HAIKEA", ["Muistoja Karpaateilta"]],
}
## Kuinka hyvin levyn laji sopii kohtaukseen
const SOPII := {
	"raitti": {"jenkka": 1.0, "polkka": 0.55, "valssi": 0.35, "hidas": 0.15},
	"varas": {"jenkka": 0.45, "polkka": 1.0, "valssi": 0.15, "hidas": 0.05},
	"lava": {"jenkka": 0.45, "polkka": 0.4, "valssi": 1.0, "hidas": 0.35},
	"soutu": {"jenkka": 0.1, "polkka": 0.05, "valssi": 0.6, "hidas": 1.0},
}
const OHJELMA := {"raitti": "Kylän raitti", "varas": "Makkaravaras", "lava": "Lavatanssit", "soutu": "Kesäyö"}
const ETIKETIT := {"jenkka": Color(0.45, 0.07, 0.07), "polkka": Color(0.06, 0.16, 0.36), "valssi": Color(0.05, 0.27, 0.16), "hidas": Color(0.22, 0.09, 0.27)}
const PAHVIT := [Color(0.55, 0.42, 0.28), Color(0.62, 0.52, 0.38), Color(0.48, 0.38, 0.27), Color(0.60, 0.46, 0.30)]

const HUUDOT := {
	"alku": [["isäntä", "Kone on kunnossa. Levyt on laatikossa ja ohjelma pöydällä."], ["isäntä", "Mykkäfilmi tarvitsee soittajan. Näytä merkki, niin alotetaan!"]],
	"kaynnissa": [["isäntä", "Filmi juoksee! Eka levy valmiiksi."], ["", "Nyt se alkaa. Shh!"]],
	"hiljaista": [["isäntä", "Levy pyörimään, filmi juoksee jo!"], ["", "Onpa hiljasta."], ["", "Soittakaa jotain!"], ["", "Onko se rikki?"]],
	"vaara_raitti": [["", "Raitille kuuluu jenkka!"], ["isäntä", "Ohjelmassa lukee jenkka."]],
	"vaara_varas": [["", "Tuohonhan pitää olla polkka!"], ["isäntä", "Polkkaa, polkkaa! Nehän juoksee."]],
	"vaara_lava": [["", "Valssia! Nehän tanssii valssia."], ["isäntä", "Lavalle valssi."]],
	"vaara_soutu": [["", "Jotain haikeaa nyt, hyvä ihminen."], ["isäntä", "Viimeseen se haikea levy."]],
	"vasyy": [["", "Veivaa, veivaa!"], ["", "Väsyikö laulaja?"], ["isäntä", "Vieteri löystyy. Veivaa!"], ["", "Nythän se laulaa ku lehmä."]],
	"jumi": [["", "Levy jumissa!"], ["", "Tuon kohan me jo kuultiin."], ["isäntä", "Tönäse vartta!"]],
	"raapaisu": [["", "Auts! Mun korvat."], ["isäntä", "Varovasti sen neulan kanssa!"], ["", "Se on alkuperänen levy!"]],
	"hyva": [["", "Nythän tämä elää!"], ["", "Sopii ku nenä päähän."], ["isäntä", "Just noin! Oikia levy."]],
	"koira": [["", "Juokse, koira, juokse!"], ["", "Sinne meni makkarat!"], ["", "Kato konstaapelia!"]],
	"lava": [["", "Tuommosella lavalla mekin tanssittiin."], ["", "Kato miten nätisti pyörii."]],
	"soutu": [["", "Voi että. Kesäyö."], ["", "Souda, souda, poika."]],
	"loppu_hyva": [["isäntä", "Hieno säestys! Tule huomennaki."], ["", "Kiitos soittajalle!"], ["", "Tuo oli parempi ku telkkari."]],
	"loppu_ok": [["isäntä", "Hyvinhän se meni. Kiitos."], ["", "Ihan mukava. Välillä vähän venyi."]],
	"loppu_huono": [["isäntä", "Filmi oli hyvä. Soitto... no."], ["", "Ensi kerralla tuon oman haitarin."]],
}

## Otteet: kasipeli.gd _otetaulu. "kampi" on koko käden ote puukahvasta (oma_kadet.gd ote): [säde, kohta, kierto (1/24), kyynärpää, vino].
const OTTEET := {
	"levy": [0.0011, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 12, false, 1.2, Vector3(0.9, -0.4, 0.2)],
	"varsi": [0.0092, Vector3.ZERO, [0.75, 0.5, 0.15], LOYSA, 0, true, 1.2, Vector3(1.0, 0.1, 0.1)],
}
const KAMPIOTE := [Gramofoni.KAHVA_R, Vector3(0, -0.012, 0), 1, Vector3(0.6, -0.8, 0.2), 0.85]

const LAATIKKO := Vector3(-0.415, 0.012, 0.118)  # etummaisen pussin alareunan keskikohta
const PUSSI_VALI := 0.040
const PORRAS := 0.013  # taaempi pussi on ylempänä: sen lappu näkyy edellisen yli
const PUSSI_KALLISTUS := deg_to_rad(-13.0)
const PUSSI_YAW := deg_to_rad(16.0)
const NOUSU := 0.055  # valittu levy pistää esiin pussista niin paljon, ettei peukalo osu pussiin
const REUNA := 0.1185  # otteen kohta levyn keskeltä
const PUDOTUS := 0.017  # levy irtoaa sormista tällä korkeudella ja loksahtaa tapin yli
const GRAMMARI := Vector3(0, 0.001, 0.010)
const KIERROS := 60.0 / 78.0  # s
const VIETERI_S := 62.0  # täysi vieteri loppuu tässä ajassa
const VETO := 0.040  # puolen kierroksen vaikutus vieteriin
const LOYSA_VIETERI := 0.30  # tämän alla levy hidastuu
const ARMO := 2.6  # kohtauksen alun hiljaisuus on vielä luvallinen

var reuna_kulma := 0.45  # otteen kohta levyn yläreunasta vasemmalle (rad)
var lasku_kulma := deg_to_rad(60.0)  # levyn kääntö lautasella: otteen kohta pelaajan vasemmalle puolelle

var sali: Node3D
var filmi: Node
var paiva := 1
var siemen := -1  # >= 0: samat jumit joka kerta (testi)
var bot := false  # testi: kiinteä askel, syöte ohjelmasta
var askel := 1.0 / 60.0  # testin askel
var syote := 0.0  # testi: varren siirto (+1 = levyn keskelle)

var levyt: Array = []  # [{"laji", "title", "artist", "path", "pussi": Node3D, "levy": Node3D, "nousu": float}]
var valittu := 0
var vieteri := 0.45
var nopeus := 0.0  # lautasen todellinen nopeus, 1 = 78 kierrosta
var kohtaukset := {}  # id -> [aika, hyvä aika]

var _vaihe := "odotus"
var _vt := 0.0
var _teko := "valinta"
var _tt := 0.0
var _g := {}  # gramofonin osat
var _soitin: AudioStreamPlayer3D
var _rahina: AudioStreamPlayer3D
var _kone: AudioStreamPlayer3D
var _lampun_valo: SpotLight3D
var _peitto: Control
var _soittorajaus: Array = []
var _peitto_u := 1.0
var _soi_i := -1  # lautasella oleva levy
var _a := Gramofoni.LEPO  # varren kulma
var _nosto := 1.0  # 1 = neula ylhäällä
var _a0 := 0.0
var _siirtoaika := 0.0
var _kampi := PI  # veivin kulma, 0 = kahva ylhäällä (myötäpäivään pelaajasta katsoen)
var _kampi_kohde := PI
var _veivattu := 9.0  # aikaa edellisestä vedosta
var _naksu_a := 0.0
var _alku_r := 0.0
var _jumissa := false
var _jumi_ajat: Array = []
var _jumi_t := 0.0
var _jumi_kohta := 0.0
var _tonaisy := -1.0
var _hiljaa := 0.0
var _vaarin := 0.0
var _hyvin := 0.0
var _vasynyt := 0.0
var _osa_id := ""
var _osa_tyyppi := ""
var _huudettu := {}
var _loppunut := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	super()
	_rajaus = "soitto"
	kumarrus = 0.10


func _start() -> void:
	_soittorajaus = _laske_soittorajaus()
	super()
	_omat.siirto = Vector3(0, 0.0, -0.06)
	_omat.kaanto = 0.35
	_cam.near = 0.05
	_cam.environment = sali.ymparisto
	if siemen >= 0:
		_rng.seed = siemen
	else:
		_rng.randomize()
	if sali.filmi == null:
		sali.tee_filmi()
	filmi = sali.filmi
	filmi.aseta_paiva(paiva)
	filmi.aika = 0.0
	for id: String in filmi.jarjestys:
		kohtaukset[id] = [0.0, 0.0]
	_jumi_ajat = [[filmi.jarjestys[_rng.randi_range(0, 1)], _rng.randf_range(8.0, 14.0)], [filmi.jarjestys[_rng.randi_range(2, 3)], _rng.randf_range(7.0, 14.0)]]
	sali.nollaa()
	sali.lamput(1.0, true)
	sali.kone(0.0)
	sali.kuva(null, 0.0, 0.0, 0, 0.0)
	isanta = {"nimi": "Koneenkäyttäjä", "solmu": sali.koneenkayttaja}
	_g = Gramofoni.rakenna(self)
	(_g.juuri as Node3D).transform = _grammari()
	(_g.kampi as Node3D).rotation.x = -_kampi
	_tee_levyt()
	_tee_poyta()
	_soitin = AudioStreamPlayer3D.new()
	_soitin.bus = "Music"
	_soitin.unit_size = 4.0
	_soitin.attenuation_filter_cutoff_hz = 20500.0
	_soitin.position = Vector3(0.05, 0.2, 0)
	add_child(_soitin)
	_rahina = AudioStreamPlayer3D.new()
	_rahina.bus = "SFX"
	_rahina.unit_size = 4.0
	_rahina.stream = _tee_rahina()
	_rahina.position = _soitin.position
	add_child(_rahina)
	_tee_peitto()


func _exit_tree() -> void:
	if is_instance_valid(sali):
		sali.nollaa()
		sali.kone(0.0)
		sali.kuva(null, 0.0, 0.0, 0, 0.0)
		sali.lamput(1.0, true)
	super()


func tulos() -> Dictionary:
	var k := {}
	for id: String in kohtaukset:
		k[id] = _osuus(id)
	return {"quit": not _loppunut, "osuus": osuus(), "kohtaukset": k}


func _osuus(id: String) -> float:
	return clampf(float(kohtaukset[id][1]) / maxf(float(kohtaukset[id][0]), 0.1), 0.0, 1.0)


## Säestyksen osuus koko filmistä 0..1.
func osuus() -> float:
	var s := 0.0
	for id: String in kohtaukset:
		s += _osuus(id)
	return s / maxf(kohtaukset.size(), 1.0)


# --- Testin rajapinta -------------------------------------------------------------------------------------------------------------------------------

func phase() -> String:
	return _vaihe


func tyo() -> String:
	return _teko


func press() -> void:
	_action()


func soi() -> bool:
	return _teko == "soi" and _soitin.playing and nopeus > 0.2


func story() -> String:
	return _viesti if _viesti_t > 0.0 else ""


## Neulan säde levyn keskeltä (m).
func neula_r() -> float:
	return Gramofoni.sade(_a)


# --- Paikat ja esineet -----------------------------------------------------------------------------------------------------------------------------------

static func _grammari() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -PI / 2.0), GRAMMARI)


func _tee_levyt() -> void:
	var laulut := {}
	for sg: Dictionary in Iskelmat.available():
		laulut[sg.title] = sg
	var i := 0
	for laji: String in ["valssi", "jenkka", "hidas", "polkka"]:
		var ehdolla: Array = (LAJIT[laji][1] as Array).filter(func(t: String) -> bool: return laulut.has(t))
		var sg: Dictionary = laulut[ehdolla[paiva % ehdolla.size()]] if not ehdolla.is_empty() else {"title": LAJIT[laji][0], "artist": "", "path": ""}
		var p := Gramofoni.pussi("%s · %s" % [LAJIT[laji][0], sg.title], PAHVIT[i], i)
		add_child(p)
		p.transform = _pussin_tf(i)
		var l := Gramofoni.levy({"title": String(sg.title).to_upper(), "artist": sg.artist, "vari": ETIKETIT[laji]}, i * 7 + 3)
		add_child(l)
		l.transform = _levy_pussissa(i, 0.0)
		levyt.append({"laji": laji, "title": sg.title, "artist": sg.artist, "path": sg.path, "pussi": p, "levy": l, "nousu": 0.0})
		i += 1


## Levylaatikko, käsiohjelma ja lukulamppu.
func _tee_poyta() -> void:
	var e := S.Era.new()
	var puu := Color(0.52, 0.38, 0.23)
	var b := Basis(Vector3.UP, PUSSI_YAW)
	var o := LAATIKKO - b * Vector3(0, 0, PUSSI_VALI * 1.5)
	var syv := PUSSI_VALI * 3.0 + 0.085
	var pala := func(koko: Vector3, p: Vector3, c: Color) -> void:
		e.laatikko(koko, Vector3(o.x, 0, o.z) + b * p, c, Vector3(0, rad_to_deg(PUSSI_YAW), 0))
	pala.call(Vector3(0.300, 0.008, syv), Vector3(0, 0.004, -0.012), puu.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			pala.call(Vector3(0.010, 0.040, syv), Vector3(sx * 0.150, 0.030 + k * 0.048, -0.012), puu.lightened(0.05 * k))
		for sz: float in [-1.0, 1.0]:
			pala.call(Vector3(0.018, 0.098, 0.018), Vector3(sx * 0.136, 0.057, -0.012 + sz * (syv / 2.0 - 0.010)), puu.darkened(0.1))
	for sz: float in [-1.0, 1.0]:
		pala.call(Vector3(0.310, 0.040, 0.010), Vector3(0, 0.030, -0.012 + sz * syv / 2.0), puu)
		if sz < 0.0:
			pala.call(Vector3(0.310, 0.040, 0.010), Vector3(0, 0.078, -0.012 + sz * syv / 2.0), puu.lightened(0.05))
	for i in range(1, 4):  # portaat pussien alla
		pala.call(Vector3(0.286, PORRAS * i, PUSSI_VALI - 0.002), Vector3(0, 0.010 + PORRAS * i / 2.0 - 0.001, PUSSI_VALI * (1.5 - i) + 0.004), puu.darkened(0.12))
	e.valmis(self, "Levylaatikko")
	# Käsiohjelma: kohtausten järjestys ja niihin sopiva levy
	var rivit := PackedStringArray(["KYLÄN KESÄ"])
	for i in filmi.jarjestys.size():
		var id: String = filmi.jarjestys[i]
		rivit.append("%d %s: %s" % [i + 1, OHJELMA[id], String(LAJIT[filmi.KOHTAUKSET[id][0]][0]).to_lower()])
	var l := Kyltit.lappu(self, "\n".join(rivit), {"font": 20})
	var lev: float = l.get_meta("width", 0.8)
	l.scale = Vector3.ONE * (0.235 / maxf(lev, 0.1))
	l.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-14.0)) * Basis(Vector3.RIGHT, deg_to_rad(-62.0)), Vector3(0.415, 0.052, 0.020)) * Transform3D(Basis().scaled(l.scale), Vector3.ZERO)
	var t := S.Era.new()  # puukiila ohjelman alla
	t.b.add(B.boxm(Vector3(0.20, 0.004, 0.17)), Transform3D(Basis(Vector3.UP, deg_to_rad(-14.0)) * Basis(Vector3.RIGHT, deg_to_rad(28.0)), Vector3(0.415, 0.044, 0.018)), puu)
	t.b.add(B.boxm(Vector3(0.18, 0.074, 0.008)), Transform3D(Basis(Vector3.UP, deg_to_rad(-14.0)), Vector3(0.415 + 0.012, 0.037, -0.045)), puu.darkened(0.15))
	t.valmis(self, "Teline")
	_tee_lamppu(Vector3(0.315, 0, -0.300))


## Pieni lukulamppu: valurautajalka, taipuva varsi ja emalikupu, joka valaisee gramofonin eikä häikäise saliin.
func _tee_lamppu(p: Vector3) -> void:
	var m := Muoto.new()
	var musta := K.emali(Color(0.05, 0.07, 0.06))
	var kromi := K.kromi()
	m.sorvi(p, Vector3.UP, [Vector2(0.062, 0.0), Vector2(0.062, 0.010), Vector2(0.050, 0.018), Vector2(0.014, 0.026), Vector2(0.010, 0.040), Vector2(0.0, 0.041)], musta, 32)
	var kupu := p + Vector3(-0.245, 0.300, 0.085)
	var suunta := Vector3(-0.10, -1.0, 0.24).normalized()
	m.putki([p + Vector3(0, 0.035, 0), p + Vector3(0.004, 0.17, -0.004), p + Vector3(-0.030, 0.315, 0.0), p + Vector3(-0.120, 0.395, 0.030), p + Vector3(-0.205, 0.402, 0.052), kupu - suunta * 0.062], 0.0048, kromi, 12, 6)
	m.sorvi(kupu, -suunta, [Vector2(0.056, -0.030), Vector2(0.054, -0.012), Vector2(0.044, 0.018), Vector2(0.026, 0.040), Vector2(0.017, 0.050), Vector2(0.015, 0.068), Vector2(0.0, 0.070)], K.emali(Color(0.07, 0.20, 0.13)), 32)
	m.sorvi(kupu, -suunta, [Vector2(0.020, 0.038), Vector2(0.042, 0.016), Vector2(0.0525, -0.013), Vector2(0.056, -0.030)], K.emali(Color(0.92, 0.90, 0.82)), 32)
	m.solmu(self, "Lukulamppu")
	var h := S.osa(self, B.sphere(0.017, 14), kupu - suunta * 0.004, K.hehku(Color(1.0, 0.84, 0.58), 2.2))
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lampun_valo = SpotLight3D.new()
	_lampun_valo.light_color = Color(1.0, 0.86, 0.64)
	_lampun_valo.light_energy = 1.25
	_lampun_valo.spot_range = 1.5
	_lampun_valo.spot_angle = 64.0
	_lampun_valo.spot_angle_attenuation = 0.8
	_lampun_valo.light_size = 0.03
	_lampun_valo.light_specular = 0.07
	_lampun_valo.shadow_enabled = true
	_lampun_valo.shadow_bias = 0.02
	add_child(_lampun_valo)
	_lampun_valo.transform = Transform3D(Basis.looking_at(suunta, Vector3.BACK), kupu + suunta * 0.022)
	var taytto := OmniLight3D.new()  # kuvun heijastus pöydän yli: kädet eivät jää mustiksi
	taytto.light_color = Color(1.0, 0.88, 0.70)
	taytto.light_energy = 0.16
	taytto.light_specular = 0.0
	taytto.omni_range = 1.4
	taytto.position = Vector3(-0.10, 0.55, 0.40)
	add_child(taytto)


func _pussin_tf(i: int) -> Transform3D:
	var b := Basis(Vector3.UP, PUSSI_YAW)
	return Transform3D(b * Basis(Vector3.RIGHT, PUSSI_KALLISTUS), LAATIKKO + b * Vector3(0, PORRAS * i, -PUSSI_VALI * i))


## Levy pussissa, nostettuna ulos-matkan ylös pussin suuntaan. Etiketti pelaajaan, tekstin yläreuna ylös.
func _levy_pussissa(i: int, ulos: float) -> Transform3D:
	return _pussin_tf(i) * Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(0, Gramofoni.HOLKKI.y / 2.0 + ulos, 0.0014))


## Levy lautasella korkeudella h huovasta.
func _levy_lautasella(h: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, lasku_kulma), _grammari() * Gramofoni.LAUTANEN + Vector3(0, h, 0))


## Levyn kohta matkalla pussista lautaselle: u 0..1 ylös pussista, 1..2 lautasen ylle, 2..3 alas.
func _levyn_matka(i: int, u: float) -> Transform3D:
	var ylos := 0.268
	if u <= 1.0:
		return _levy_pussissa(i, lerpf(NOUSU, ylos, smoothstep(0.0, 1.0, u)))
	var a := _levy_pussissa(i, ylos)
	var b := _levy_lautasella(0.085)
	if u <= 2.0:
		var v := smoothstep(0.0, 1.0, u - 1.0)
		var x := _vali(a, b, v)
		x.origin += Vector3(0, 0.03, 0.05) * sin(PI * v)
		return x
	return _levy_lautasella(lerpf(0.085, PUDOTUS, smoothstep(0.0, 1.0, u - 2.0)))


## Otteen kehys levyn reunalla: X = levyn normaali, Y = ulospäin.
func levyote(l: Transform3D) -> Transform3D:
	var e := Vector3(-sin(reuna_kulma), 0, -cos(reuna_kulma))
	return l * Transform3D(Basis(Vector3.UP, e, Vector3.UP.cross(e)), Vector3(0, Gramofoni.LEVY_T / 2.0, 0) + e * REUNA)


## Äänivarren ote putkesta rasian takaa (rasia ja neula jäävät näkyviin): X = putken paksuus vaakasuunnassa, Z putkea pitkin neulaan.
func varsiote() -> Transform3D:
	var z := Vector3(-0.0115, 0.0035, 0.042).normalized()
	var x := Vector3.UP.cross(z).normalized()
	return (_g.juuri as Node3D).transform * _varren_tf() * Transform3D(Basis(x, z.cross(x), z), Vector3(-0.0160, 0.0246, 0.130))


func _varren_tf() -> Transform3D:
	return Gramofoni.varren_tf(_a, _nosto * Gramofoni.NOSTO)


## Veivin kahva: Y = akseli gramofoniin päin (peukalon puoli). Kahva pyörii sormissa, joten käden suunta pysyy.
func kampiote(kulma := NAN) -> Transform3D:
	var k := _kampi if is_nan(kulma) else kulma
	var p := Gramofoni.KAMPI + Vector3(Gramofoni.KAHVA_X, cos(k) * Gramofoni.KAMPI_R, -sin(k) * Gramofoni.KAMPI_R)
	return Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), _grammari() * p)


# --- Kulku --------------------------------------------------------------------------------------------------------------------------------------------------

func _uusi(v: String) -> void:
	_vaihe = v
	_vt = 0.0


func _uusi_teko(v: String) -> void:
	_teko = v
	_tt = 0.0


func _process(delta: float) -> void:
	if not _done and not bot and _vaihe == "esitys":
		for k: Array in [["left", -1], ["right", 1]]:
			if Input.is_action_just_pressed(k[0]):
				sivulle(k[1])
		if Input.is_action_just_pressed("forward"):
			tonaise()
	super(askel if bot else delta)


## A/D: levyn valinta tai veivin veto.
func sivulle(d: int) -> void:
	if _vaihe != "esitys":
		return
	if _teko == "valinta":
		valittu = posmod(valittu + d, levyt.size())
		_soi("pussi", -20.0, _rng.randf_range(0.9, 1.15))
	elif _teko == "soi" and _tonaisy < 0.0:
		_veivaa(d)


## Puoli kierrosta: D vie kahvan ylhäältä oikealta alas, A alhaalta vasemmalta ylös.
func _veivaa(d: int) -> void:
	var ylhaalla := posmod(roundi(_kampi_kohde / PI), 2) == 0
	if ylhaalla != (d > 0) or _kampi_kohde - _kampi > PI * 1.2:
		return
	_veivattu = 0.0
	if vieteri >= 0.995:
		_soi("tays", -9.0)
		_shake = 0.25
		_tech("tays", "Vieteri on täynnä. Älä väännä enempää.")
		return
	_kampi_kohde += PI
	vieteri = minf(vieteri + VETO, 1.0)


func _action() -> void:
	match _vaihe:
		"alku":
			if _vt > 0.4:
				_uusi("esitys")
				sali.lamput(0.0)
				sali.kone(1.0)
				_kone = Sfx.loop_on(sali.koneenkayttaja, "projektori", -17.0)
				_huuda("kaynnissa", 1.0, true, false)
		"esitys":
			match _teko:
				"valinta":
					_soi_i = valittu
					_soi("pussi", -13.0, 0.8)
					_uusi_teko("paalle")
				"varsi":
					if _tt > 0.15:
						_uusi_teko("lasku")
				"soi":
					if _tt > 0.5:
						_a0 = _a
						_soitin.stop()
						_soi("neula", -16.0, 1.3)
						_jumissa = false
						_uusi_teko("pois")
		"loppu":
			if _vt > 0.8:
				_quit()


## W: tönäisy, kun neula on jumissa.
func tonaise() -> void:
	if _vaihe == "esitys" and _teko == "soi" and _tt > 0.4 and _tonaisy < 0.0:
		_tonaisy = 0.0


func _peli(delta: float) -> void:
	_vt += delta
	_tt += delta
	_veivattu += delta
	match _vaihe:
		"odotus":
			if sali.valmis and filmi.valmis and _vt > 1.2:
				filmi.hyppaa(0.0)
				_uusi("alku")
				_huuda("alku", 1.0, true, true)
		"esitys":
			filmi.aja(delta)
			_teot(delta)
			_arvioi(delta)
			if filmi.loppui():
				_lopeta()
		"loppu":
			_teot(delta)
			if _vt > 16.0:
				_quit()
	if _vaihe != "odotus" and _peitto_u > 0.0:
		_peitto_u = maxf(0.0, _peitto_u - delta * 1.6)
		_peitto.modulate.a = _peitto_u
		_peitto.visible = _peitto_u > 0.0
	_pyorita(delta)


## Kädet ja levy: valinta -> paalle -> varsi -> lasku -> soi -> pois -> valinta.
func _teot(delta: float) -> void:
	match _teko:
		"paalle":
			if _tt - delta < 1.62 and _tt >= 1.62:
				_soi("levy", -9.0)
			if _tt >= 1.80:
				_uusi_teko("varsi")
				_siirtoaika = 0.0
		"varsi":
			var s := syote if bot else Input.get_axis("back", "forward")
			_siirtoaika = _siirtoaika + delta if absf(s) > 0.1 else 0.0
			var v := lerpf(0.10, 0.30, smoothstep(0.25, 0.9, _siirtoaika))  # rad/s: napautus on tarkka, pohjassa pitäminen nopea
			_a = clampf(_a - s * v * delta, Gramofoni.kulma(Gramofoni.URA.y), Gramofoni.LEPO)
		"lasku":
			_nosto = 1.0 - smoothstep(0.0, 0.32, _tt)
			if _tt >= 0.32:
				_neula_alas()
		"soi":
			_soita(delta)
		"pois":
			_nosto = smoothstep(0.0, 0.25, _tt)
			_a = lerpf(_a0, Gramofoni.LEPO, smoothstep(0.20, 0.75, _tt))
			if _tt - delta < 0.75 and _tt >= 0.75:
				_soi("varsi", -14.0)
			if _vaihe == "loppu":
				if _tt >= 0.95:  # lopussa vain varsi lepopaikalle: levy jää lautaselle
					_uusi_teko("valinta")
			elif _tt >= 2.25:
				_soi("pussi", -15.0, 0.9)
				valittu = _soi_i
				_soi_i = -1
				_uusi_teko("valinta")


func _neula_alas() -> void:
	_nosto = 0.0
	var r := neula_r()
	if r > Gramofoni.URA.x:
		_soi("raapaisu", -5.0, 1.0)
		_shake = 0.5
		sali.katsokaa(sali.to_local(to_global(Vector3(0, 0.3, 0.3))), 1.0, 0.8)
		_hiljaa = -1.0
		_huuda("raapaisu", 1.0, true)
		_sano("Neula luiskahti reunan yli. Siirrä vartta." if r < Gramofoni.LEVY_R + 0.004 else "Neula osui levyn viereen. Siirrä vartta.")
		_nosto = 1.0
		_uusi_teko("varsi")
		return
	_soi("neula", -8.0)
	var l: Dictionary = levyt[_soi_i]
	if l.path != "":
		_soitin.stream = Iskelmat.stream(l.path)
		var pituus := _soitin.stream.get_length()
		var kohta := clampf(inverse_lerp(Gramofoni.URA.x, Gramofoni.URA.y, r), 0.0, 0.92) * pituus
		if r > Gramofoni.URA.x - 0.006:  # uran alusta äänite alkaa alusta
			kohta = 0.0
			_tech("alku", "Neula heti uran alkuun. Siisti aloitus!")
		_soitin.play(kohta)
	_rahina.play()
	_alku_r = r
	_uusi_teko("soi")


func _soita(delta: float) -> void:
	var pituus := _soitin.stream.get_length() if _soitin.stream != null else 180.0
	var kohta := _soitin.get_playback_position() if _soitin.playing else 0.0
	if _soitin.playing:
		var r := minf(_alku_r, lerpf(Gramofoni.URA.x, Gramofoni.URA.y, kohta / maxf(pituus, 1.0)))
		_a = Gramofoni.kulma(r + 0.0004 * sin(_t * TAU / KIERROS))  # levyn reikä on hieman epäkeskossa
	_nosto = 0.0
	# Jumi: sama kierros uudestaan, kunnes vartta tönäistään
	var o: Dictionary = filmi.osa()
	if not _jumissa and o.tyyppi == "kohtaus" and _soitin.playing and nopeus > 0.6:
		for j: Array in _jumi_ajat:
			if j[0] == o.id and filmi.aika - float(o.alku) > float(j[1]):
				_jumi_ajat.erase(j)
				_jumissa = true
				_jumi_t = 0.0
				_jumi_kohta = kohta
				break
	if _jumissa:
		_jumi_t += delta * nopeus
		if _jumi_t >= KIERROS:
			_jumi_t -= KIERROS
			_soitin.seek(_jumi_kohta)
			_soi("neula", -17.0, 1.6)
			_huuda("jumi", 1.0, true)
			sali.naurakaa(0.6)
	if _tonaisy >= 0.0:
		_tonaisy += delta
		if _tonaisy - delta < 0.26 and _tonaisy >= 0.26:
			_soi("neula", -10.0, 0.9)
			if _jumissa:
				_jumissa = false
				_soitin.seek(minf(_jumi_kohta + KIERROS * 1.5, pituus))
				sali.naurakaa(0.0)
				_pop("Irtosi!", _neulan_karki() + Vector3(0, 0.05, 0), Color(0.75, 1.0, 0.6), 30)
			elif _soitin.playing:  # turha tönäisy: neula hyppää pari uraa
				_soitin.seek(minf(kohta + KIERROS * 2.0, pituus))
		if _tonaisy > 0.55:
			_tonaisy = -1.0


func _neulan_karki() -> Vector3:
	return (_g.juuri as Node3D).transform * _varren_tf() * Vector3(0, -Gramofoni.NEULA_ALA, Gramofoni.VARSI)


## Vieteri, lautasen nopeus ja äänen korkeus.
func _pyorita(delta: float) -> void:
	var kay := _teko in ["varsi", "lasku", "soi"] or (_teko == "paalle" and _tt > 1.7)
	if kay and nopeus > 0.02:
		vieteri = maxf(0.0, vieteri - delta / VIETERI_S)
	var tavoite := 0.0
	if kay:
		tavoite = 1.0 if vieteri >= LOYSA_VIETERI else pow(vieteri / LOYSA_VIETERI, 0.75)
	nopeus = move_toward(nopeus, tavoite, delta * (1.8 if kay else 2.6))
	if _soitin != null:
		_soitin.pitch_scale = maxf(0.05, nopeus * (1.0 + 0.0025 * sin(_t * TAU / KIERROS)))
		_soitin.volume_db = lerpf(-30.0, 1.0, smoothstep(0.03, 0.45, nopeus))
		_rahina.pitch_scale = maxf(0.05, nopeus)
		_rahina.volume_db = lerpf(-60.0, -21.0, smoothstep(0.05, 0.6, nopeus))
		if _teko != "soi" and _rahina.playing:
			_rahina.stop()
	if _kampi < _kampi_kohde:
		var ennen := _kampi
		_kampi = minf(_kampi_kohde, _kampi + delta * clampf((_kampi_kohde - _kampi) * 7.0, 4.0, 13.0))
		_naksu_a += _kampi - ennen
		if _naksu_a > TAU / 9.0:
			_naksu_a -= TAU / 9.0
			_soi("naksu", -17.0, lerpf(0.85, 1.25, vieteri))


# --- Arvio ja yleisö -------------------------------------------------------------------------------------------------------------------------------------------

func _arvioi(delta: float) -> void:
	var o: Dictionary = filmi.osa()
	if o.id != _osa_id or o.tyyppi != _osa_tyyppi:
		if _osa_tyyppi == "kohtaus":
			_kohtaus_ohi(_osa_id)
		_osa_id = o.id
		_osa_tyyppi = o.tyyppi
		_huudettu.clear()
		_hyvin = 0.0
		_vaarin = 0.0
	var soi_nyt := soi()
	var t: float = filmi.aika - float(o.alku)
	if o.tyyppi != "kohtaus":
		_hiljaa = 0.0
		return
	var sopii: float = SOPII[o.id][levyt[_soi_i].laji] if soi_nyt else 0.0
	var vauhti := smoothstep(0.55, 0.92, nopeus)
	var arvo := sopii * vauhti * (0.3 if _jumissa else 1.0)
	if t > ARMO:
		kohtaukset[o.id][0] += delta
		kohtaukset[o.id][1] += delta * arvo
	_hiljaa = _hiljaa + delta if not soi_nyt else 0.0
	_vaarin = _vaarin + delta if soi_nyt and sopii < 0.7 else 0.0
	_hyvin = _hyvin + delta if arvo > 0.8 else 0.0
	_vasynyt = _vasynyt + delta if soi_nyt and nopeus < 0.88 else 0.0
	# Päät kääntyvät soittajaan, kun musiikki puuttuu tai on väärä; hidastuva laulu naurattaa.
	var hairio := _hiljaa > 4.0 or _vaarin > 2.5
	if hairio != bool(_huudettu.get("katse", false)):
		_huudettu["katse"] = hairio
		sali.katsokaa(sali.to_local(to_global(Vector3(0, 0.35, 0.5))), 1.0 if hairio else 0.0, 0.7)
	var hauska := 0.0
	if _vasynyt > 0.6:
		hauska = 0.8
	elif _jumissa:
		hauska = 0.6
	elif o.id == "varas" and arvo > 0.5 and ((t > 7.0 and t < 12.0) or t > 16.5):
		hauska = 0.9
	elif o.id == "raitti" and arvo > 0.5 and t > 17.0:
		hauska = 0.5
	if absf(hauska - float(_huudettu.get("nauru", 0.0))) > 0.01:
		_huudettu["nauru"] = hauska
		sali.naurakaa(hauska)
		if hauska > 0.7:
			Sfx.play("yleiso", -20.0)
	sali.keinukaa(clampf(_hyvin / 3.0, 0.0, 1.0) if o.id in ["lava", "soutu"] else 0.0, 0.62 if o.id == "lava" else 0.38)
	if _hiljaa > 4.0:
		_kerran("hiljaista", 7.0)
	elif _vaarin > 2.5:
		_kerran("vaara_" + String(o.id), 8.0)
	elif _vasynyt > 0.5:
		_kerran("vasyy", 6.0)
	elif _hyvin > 3.5:
		_kerran("hyva", 99.0)
	if _hyvin > 8.0 and t > 10.0 and {"varas": "koira", "lava": "lava", "soutu": "soutu"}.has(o.id):
		_kerran({"varas": "koira", "lava": "lava", "soutu": "soutu"}[o.id], 99.0)


## Huuto enintään kerran vali sekunnissa saman kohtauksen aikana.
func _kerran(laji: String, vali: float) -> void:
	if _vt - float(_huudettu.get(laji, -99.0)) >= vali:
		_huudettu[laji] = _vt
		_huuda(laji, 1.0, laji != "hyva")


func _kohtaus_ohi(id: String) -> void:
	var u := _osuus(id)
	sali.naurakaa(0.0)
	sali.katsokaa(Vector3.ZERO, 0.0)
	sali.keinukaa(0.0, 0.5)
	if u > 0.75:
		Sfx.palaute("onnistuminen", -9.0)
		_sano("%s: säestys istui." % OHJELMA[id], 2.6)
	elif u > 0.4:
		_sano("%s: välillä väärä tai väsynyt levy." % OHJELMA[id], 2.6)
	else:
		_sano("%s jäi ilman säestystä." % OHJELMA[id], 2.6)


func _lopeta() -> void:
	_arvioi(0.0)
	_loppunut = true
	_uusi("loppu")
	if _teko == "soi":
		_a0 = _a
		_soitin.stop()
		_jumissa = false
		_uusi_teko("pois")
	sali.lamput(1.0)
	sali.kone(0.0)
	if is_instance_valid(_kone):
		_kone.queue_free()
	sali.naurakaa(0.0)
	sali.keinukaa(0.0, 0.5)
	var u := osuus()
	if u > 0.35:
		sali.taputtakaa(true)
		Sfx.play("aplodit_sali" if u > 0.7 else "aplodit", lerpf(-15.0, -5.0, u))
	sali.katsokaa(sali.to_local(to_global(Vector3(0, 0.35, 0.5))), 1.0, clampf(u + 0.2, 0.3, 1.0))
	_huuda("loppu_hyva" if u > 0.7 else "loppu_ok" if u > 0.35 else "loppu_huono", 1.0, true)
	_sano("Filmi loppui. Säestyksestä osui %d prosenttia: %s" % [roundi(u * 100.0), "täysi sali taputtaa." if u > 0.7 else "yleisö taputtaa kohteliaasti." if u > 0.35 else "salissa yskitään."], 99.0)
	if u > 0.7:
		Sfx.palaute("voitto", -8.0)


# --- Näkymä --------------------------------------------------------------------------------------------------------------------------------------------------------

func _nayta(delta: float) -> void:
	(_g.varsi as Node3D).transform = _varren_tf()
	(_g.kampi as Node3D).rotation.x = -_kampi
	(_g.lautanen as Node3D).rotation.y -= delta * nopeus * TAU / KIERROS
	for i in levyt.size():
		var l: Dictionary = levyt[i]
		var levy: Node3D = l.levy
		if i == _soi_i:
			l.nousu = NOUSU
			if _teko == "paalle":
				levy.transform = _levyn_matka(i, _matka_u())
				if _tt >= 1.50:
					levy.transform = _levy_lautasella(lerpf(PUDOTUS, 0.0, pow(clampf((_tt - 1.50) / 0.10, 0.0, 1.0), 2.0)))
					levy.set_meta("kulma", (_g.lautanen as Node3D).rotation.y)
			elif _teko == "pois":
				if _tt < 1.0:
					levy.transform = _lautasen_mukana(levy)
					levy.set_meta("lahto", levy.transform)
				else:  # levy kääntyy ensin otteen suuntaan samalla, kun se nousee
					var u := _matka_u()
					var x := _levyn_matka(i, u)
					if u > 2.0:
						x = _vali(x, levy.get_meta("lahto"), smoothstep(2.0, 3.0, u))
					levy.transform = x
			else:
				levy.transform = _lautasen_mukana(levy)
		else:
			var tavoite := NOUSU if _teko == "valinta" and i == valittu and _vaihe == "esitys" else 0.0
			l.nousu = lerpf(l.nousu, tavoite, 1.0 - exp(-14.0 * delta))
			levy.transform = _levy_pussissa(i, l.nousu)
	if filmi != null and _vaihe in ["alku", "esitys", "loppu"]:
		var paalla := 0.0
		if _vaihe == "esitys":
			paalla = smoothstep(0.3, 1.4, _vt)
		elif _vaihe == "loppu":
			paalla = 1.0 - smoothstep(0.2, 1.2, _vt)
		sali.kuva(filmi.vp.get_texture(), paalla, 1.0, filmi.ruutu, filmi.kirkkaus())


func _lautasen_mukana(levy: Node3D) -> Transform3D:
	var x := _levy_lautasella(0.0)
	return Transform3D(Basis(Vector3.UP, (_g.lautanen as Node3D).rotation.y - float(levy.get_meta("kulma", 0.0))) * x.basis, x.origin)


## Levyn matkan vaihe _levyn_matka():lle.
func _matka_u() -> float:
	if _teko == "paalle":
		return clampf((_tt - 0.12) / 0.48, 0.0, 1.0) + clampf((_tt - 0.60) / 0.60, 0.0, 1.0) + clampf((_tt - 1.20) / 0.28, 0.0, 1.0)
	return 3.0 - clampf((_tt - 1.0) / 0.25, 0.0, 1.0) - clampf((_tt - 1.25) / 0.55, 0.0, 1.0) - clampf((_tt - 1.80) / 0.42, 0.0, 1.0)


## Soiton kuva lasketaan: kankaan yläreuna kohtaan y 5 % ja lautasen etureuna kohtaan y 87 % ruudun korkeudesta (ohjepalkin yläpuolelle).
func _laske_soittorajaus() -> Array:
	var silma := Vector3(-0.05, 0.42, 0.76)
	var kulma := func(p: Vector3) -> float:
		var d := p - silma
		return atan2(d.y, Vector2(d.x, d.z).length())
	var yla := -9.0
	for sx: float in [-0.5, 0.5]:
		var q := to_local(sali.to_global(Sali.KANGAS + Vector3(sx * Sali.KANGAS_KOKO.x, 0.5 * Sali.KANGAS_KOKO.y, 0.0)))
		yla = maxf(yla, kulma.call(q))
	var ala: float = kulma.call(_grammari() * Gramofoni.LAUTANEN + Vector3(0, 0, Gramofoni.LEVY_R))
	var a := -0.5
	var b := 0.5
	for i in 40:  # nousukulma, jolla tan-etäisyydet ylä- ja alareunaan ovat suhteessa 0,90 : 0,74
		var m := (a + b) / 2.0
		if tan(yla - m) * 0.74 > tan(m - ala) * 0.90:
			a = m
		else:
			b = m
	var fov := rad_to_deg(2.0 * atan(tan(yla - a) / 0.90))
	var kankaaseen := to_local(sali.to_global(Sali.KANGAS)) - silma
	var yaw := atan2(kankaaseen.x, -kankaaseen.z) * 0.35  # kangas hieman keskeltä sivuun, gramofoni keskelle
	return [silma, silma + Vector3(sin(yaw) * cos(a), sin(a), -cos(yaw) * cos(a)) * 2.0, fov]


func _rajaukset() -> Dictionary:
	return {
		"soitto": _soittorajaus,
		"veivi": [Vector3(-0.05, 0.46, 0.80), Vector3(-0.05, 0.055, -1.20), 60.0],
		"varsi": [Vector3(-0.10, 0.46, 0.58), Vector3(-0.045, 0.10, -0.15), 48.0],
		"valinta": [Vector3(-0.18, 0.56, 0.58), Vector3(-0.23, 0.30, -0.40), 57.0],
		"otto": [Vector3(-0.22, 0.62, 0.47), Vector3(-0.23, 0.34, -0.45), 62.0],
		"loppu": [Vector3(-0.05, 0.46, 0.74), Vector3(0.75, 0.36, -1.40), 50.0],
	}


func _kuvakulma() -> Array:
	_rajaus = "soitto"
	if _vaihe == "loppu":
		_rajaus = "loppu"
	elif _vaihe == "esitys":
		if _teko == "paalle" and _tt < 0.75 or (_teko == "pois" and _tt > 1.05 and _tt < 2.05):
			_rajaus = "otto"  # nojaa laatikon ylle: käsi yltää taaimmaiseenkin pussiin
		elif _teko == "valinta" or (_teko == "paalle" and _tt < 1.3) or (_teko == "pois" and _tt > 0.8):
			_rajaus = "valinta"
		elif _teko in ["paalle", "varsi", "lasku"] or (_teko == "pois") or (_teko == "soi" and _tt < 0.5):
			_rajaus = "varsi"
		elif _veivattu < 2.2:
			_rajaus = "veivi"
	return _rajaukset()[_rajaus]


# --- Kädet -----------------------------------------------------------------------------------------------------------------------------------------------------------

func _otetaulu() -> Dictionary:
	return OTTEET


func tee_ote(malli: String, kierto := NAN, kaanto := -1, kallistus := NAN, kyynar := Vector3.ZERO, lr := "_r") -> Dictionary:
	if malli != "kampi":
		return super(malli, kierto, kaanto, kallistus, kyynar, lr)
	var k := (float(KAMPIOTE[2]) if is_nan(kierto) else kierto) * TAU / 24.0
	return _omat.ote(lr, KAMPIOTE[0], KAMPIOTE[1], k, KAMPIOTE[3] if kyynar == Vector3.ZERO else kyynar, KAMPIOTE[4] if is_nan(kallistus) else kallistus)


func _lepo_ote() -> String:
	return ""


## Veiviltä varrelle laukun etureunan ympäri, ja vasen käsi nousee ensin pussien yläpuolelle.
func _liukukaari(lr: String, mista: String, mihin: String, u: float) -> Vector3:
	var s := sin(PI * u)
	if lr == "_l":
		return Vector3(0, 0.13, 0.04) * s if "pois" in [mista, mihin] else Vector3(0, 0.03, 0) * s
	if mista == "kampi" or mihin == "kampi":
		return Vector3(0.04, 0.03, 0.15) * s
	# Varrelta lähtiessä käsi nousee ensin laukun reunan yli ja vasta sitten vetäytyy; tullessa päinvastoin.
	var nousu := sin(PI * pow(u if mista == "varsi" else 1.0 - u, 0.6))
	return Vector3(0.02 * s, 0.10 * nousu, 0.05 * s)


## Oikea käsi: äänivarsi tai veivi.
func _kaden_kohde() -> Array:
	if _vaihe in ["odotus", "alku"]:
		return []
	match _teko:
		"paalle":
			return ["varsi", "varsi", varsiote(), 0.40] if _tt > 1.25 else []
		"varsi", "lasku":
			return ["varsi", "varsi", varsiote(), 0.40]
		"soi":
			if _tonaisy >= 0.0:
				var x := varsiote()
				x.origin.z -= 0.004 * sin(PI * clampf((_tonaisy - 0.24) / 0.12, 0.0, 1.0))
				return ["varsi", "varsi", x, 0.24]
			if _tt < 0.25:
				return ["varsi", "varsi", varsiote(), 0.40]
			if _veivattu < 1.5 and _vaihe == "esitys":
				return ["kampi", "kampi", kampiote(), 0.22]
		"pois":
			if _tt < 0.95:
				return ["varsi", "varsi", varsiote(), 0.22]
	return []


## Vasen käsi: levyn reuna laatikossa, matkalla ja lautasella.
func _vasemman_kohde() -> Array:
	if _vaihe != "esitys":
		return []
	match _teko:
		"valinta":
			return ["levy%d" % valittu, "levy", levyote(_levy_pussissa(valittu, maxf(float(levyt[valittu].nousu), NOUSU * 0.6))), 0.28]
		"paalle":
			if _tt < 1.50:
				return ["levy%d" % _soi_i, "levy", levyote((levyt[_soi_i].levy as Node3D).transform), 0.12]
		"pois":
			if _tt > 0.55 and _tt < 2.25:
				return ["levy%d" % _soi_i, "levy", levyote(_levy_lautasella(PUDOTUS * 0.6) if _tt < 1.0 else _levyn_matka(_soi_i, _matka_u())), 0.40]
	return []


# --- Käyttöliittymä ---------------------------------------------------------------------------------------------------------------------------------------------------

func _huudot() -> Dictionary:
	return HUUDOT


func _huuda(laji: String, tod := 1.0, tarkea := false, vain_isanta := false) -> void:
	huutelijat = []
	for n: String in sali.yleiso:
		huutelijat.append({"nimi": n, "paikka": _suu(sali.yleiso[n]), "mista": ""})
	super(laji, tod, tarkea, vain_isanta)


func _peli_kesken() -> bool:
	return _vaihe != "loppu"


func _ohjeteksti() -> String:
	var pois := "%s poistu salista" % Lopetus.cap()
	match _vaihe:
		"odotus":
			return pois
		"alku":
			return "%s näytä merkki: filmi pyörimään   %s" % [Settings.cap("interact"), pois]
		"loppu":
			return "%s poistu salista" % Settings.cap("interact")
	match _teko:
		"valinta":
			return "%s valitse levy   %s levy lautaselle   %s" % [Settings.pair("left", "right"), Settings.cap("interact"), pois]
		"varsi":
			return "%s siirrä äänivartta   %s laske neula   %s" % [Settings.pair("forward", "back"), Settings.cap("interact"), pois]
		"soi":
			if _jumissa:
				return "%s tönäise vartta   %s veivaa vuorotellen   %s vaihda levy" % [Settings.cap("forward"), Settings.pair("left", "right"), Settings.cap("interact")]
			return "%s veivaa vuorotellen   %s vaihda levy   %s" % [Settings.pair("left", "right"), Settings.cap("interact"), pois]
	return pois


func _tilanne() -> String:
	if _vaihe != "esitys":
		return ""
	match _teko:
		"valinta":
			return "%s: %s" % [LAJIT[levyt[valittu].laji][0], levyt[valittu].title]
		"varsi", "lasku":
			var r := neula_r()
			if r > Gramofoni.LEVY_R:
				return "Neula levyn vieressä"
			if r > Gramofoni.URA.x:
				return "Neula levyn reunalla"
			return "Neula uran alussa" if r > Gramofoni.URA.x - 0.006 else "Neula keskellä levyä"
		"soi":
			return "Soi %s: %s" % [String(LAJIT[levyt[_soi_i].laji][0]).to_lower(), levyt[_soi_i].title]
	return ""


## Valkokankaan alue ruudulla.
func filmin_alue() -> Rect2:
	var b := Rect2()
	for i in 4:
		var q: Vector3 = Sali.KANGAS + Vector3((0.5 if i % 2 == 0 else -0.5) * Sali.KANGAS_KOKO.x, (0.5 if i < 2 else -0.5) * Sali.KANGAS_KOKO.y, 0.05)
		var p := _cam.unproject_position(sali.to_global(q))
		b = Rect2(p, Vector2.ZERO) if i == 0 else b.expand(p)
	return b


## Tekstit kankaan vasemmalle puolelle, jotta filmi näkyy.
func _tekstin_keski(s: Vector2, w: float) -> float:
	return s.x / 2.0 if _vaihe != "esitys" else maxf(s.x * 0.18, w / 2.0 + 14.0)


func _hud_esteet(_s: Vector2) -> Array:
	var levy := Rect2(_ruudulla(_grammari() * Gramofoni.LAUTANEN), Vector2.ZERO)  # puhekupla ei peitä levyä eikä neulaa
	for i in 8:
		levy = levy.expand(_ruudulla(_grammari() * Gramofoni.LAUTANEN + Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0)) * 0.15))
	return [filmin_alue().grow(6.0), levy]


func _piirra_peli(ci: Control, s: Vector2, f: Font, vaalea: Color, esteet: Array) -> void:
	if _vaihe != "esitys":
		return
	# Vieterin mittari: messinkikehys, punainen loppupää ja osoitin
	var c := Vector2(s.x - 82.0, s.y - 150.0)
	ci.draw_circle(c + Vector2(2, 4), 46.0, Color(0, 0, 0, 0.35), true, -1.0, true)
	ci.draw_circle(c, 46.0, Color(0.55, 0.42, 0.18), true, -1.0, true)
	ci.draw_circle(c - Vector2(0, 1.5), 44.0, Color(0.80, 0.65, 0.32), true, -1.0, true)
	ci.draw_circle(c, 40.0, Color(0.95, 0.92, 0.82), true, -1.0, true)
	var a0 := PI * 0.80
	var a1 := PI * 2.20
	ci.draw_arc(c, 32.0, a0, lerpf(a0, a1, LOYSA_VIETERI), 20, Color(0.78, 0.20, 0.13), 6.0, true)
	ci.draw_arc(c, 32.0, lerpf(a0, a1, LOYSA_VIETERI), a1, 32, Color(0.35, 0.52, 0.24), 6.0, true)
	for i in 11:
		var v := Vector2.from_angle(lerpf(a0, a1, i / 10.0))
		ci.draw_line(c + v * 26.0, c + v * (22.0 if i % 5 == 0 else 24.0), Color(0.2, 0.15, 0.1), 1.6, true)
	var o := Vector2.from_angle(lerpf(a0, a1, vieteri))
	ci.draw_line(c - o * 7.0, c + o * 29.0, Color(0.12, 0.09, 0.07), 3.0, true)
	ci.draw_circle(c, 4.5, Color(0.35, 0.26, 0.12), true, -1.0, true)
	ci.draw_string(f, c + Vector2(-40, 32), "VIETERI", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color(0.25, 0.18, 0.1))
	esteet.append(Rect2(c - Vector2(52, 52), Vector2(104, 104)))
	if vieteri < LOYSA_VIETERI and _teko == "soi" and fmod(_t, 0.6) < 0.36:
		ci.draw_arc(c, 49.0, 0.0, TAU, 40, Color(0.95, 0.32, 0.2), 3.5, true)
	# Kohtaukset filminpätkänä: täyttyvät säestyksen mukaan
	var w := 44.0
	var x0: float = s.x - 18.0 - w * filmi.jarjestys.size()
	var nauha := Rect2(x0 - 4.0, 12.0, w * filmi.jarjestys.size() + 8.0, 46.0)
	ci.draw_rect(nauha, Color(0.07, 0.06, 0.06, 0.88))
	for i in int(nauha.size.x / 9.0):
		for y: float in [15.0, 51.0]:
			ci.draw_rect(Rect2(nauha.position.x + 3.0 + i * 9.0, y, 4.5, 4.0), Color(0.85, 0.82, 0.74, 0.75))
	for i in filmi.jarjestys.size():
		var id: String = filmi.jarjestys[i]
		var r := Rect2(x0 + i * w + 2.0, 21.0, w - 4.0, 28.0)
		var u := _osuus(id)
		ci.draw_rect(r, Color(0.24, 0.22, 0.20))
		if float(kohtaukset[id][0]) > 0.0:
			var h := r.size.y * u
			ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - h), Vector2(r.size.x, h)), Color(0.80, 0.30, 0.18).lerp(Color(0.92, 0.74, 0.30), smoothstep(0.2, 0.75, u)))
		ci.draw_string(f, r.position + Vector2(0, 21), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, vaalea)
		if id == _osa_id:
			ci.draw_rect(r.grow(1.0), vaalea, false, 2.0)
	esteet.append(nauha)


## Alkuteksti, jonka takana sali ja filmi rakennetaan ensimmäisellä kerralla.
func _tee_peitto() -> void:
	_peitto = Control.new()
	_peitto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_peitto.draw.connect(_piirra_peitto)
	_layer.add_child(_peitto)
	if sali.valmis and filmi.valmis:
		_vt = 0.6


func _piirra_peitto() -> void:
	var s := _peitto.size
	var f: Font = Kyltit.fontti("antiikva")
	_peitto.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.03, 0.03))
	var v := Color(0.93, 0.90, 0.82)
	for k: Array in [[26.0, 3.0], [36.0, 1.0]]:
		_peitto.draw_rect(Rect2(Vector2(k[0], k[0]), s - Vector2(k[0], k[0]) * 2.0), v, false, k[1])
	_peitto.draw_string(f, Vector2(0, s.y * 0.40), "Valentin Vaala", HORIZONTAL_ALIGNMENT_CENTER, s.x, 58, v)
	_peitto.draw_string(f, Vector2(0, s.y * 0.40 + 52.0), "-elokuvapäivät", HORIZONTAL_ALIGNMENT_CENTER, s.x, 38, v)
	_peitto.draw_string(f, Vector2(0, s.y * 0.66), "Veturitalli, Vaala", HORIZONTAL_ALIGNMENT_CENTER, s.x, 24, v)
	_peitto.draw_string(f, Vector2(0, s.y * 0.66 + 34.0), "Mykkäelokuva, levymusiikkia gramofonista", HORIZONTAL_ALIGNMENT_CENTER, s.x, 20, Color(v, 0.8))


# --- Äänet ---------------------------------------------------------------------------------------------------------------------------------------------------------------

func _aanitaulu() -> Dictionary:
	return {
		"pussi": [[[180.0, 0.02, 20.0]], 0.42, 13.0, 0.30],
		"levy": [[[210.0, 0.40, 26.0], [520.0, 0.16, 40.0]], 0.30, 60.0, 0.22],
		"neula": [[[95.0, 0.55, 30.0], [1700.0, 0.06, 60.0]], 0.45, 70.0, 0.16],
		"raapaisu": [[[950.0, 0.10, 9.0], [2300.0, 0.07, 12.0]], 0.85, 8.0, 0.42],
		"naksu": [[[1250.0, 0.30, 110.0], [2900.0, 0.18, 160.0]], 0.35, 220.0, 0.06],
		"tays": [[[130.0, 0.50, 18.0], [480.0, 0.25, 26.0], [1900.0, 0.10, 60.0]], 0.35, 70.0, 0.25],
		"varsi": [[[1600.0, 0.20, 55.0], [3400.0, 0.12, 80.0]], 0.20, 120.0, 0.12],
	}


static var _rahinavara: AudioStreamWAV


## Sellakan rahina: kohina, satunnaiset naksut ja naarmu, joka tulee kerran kierroksella. Kaksi kierrosta silmukkana.
static func _tee_rahina() -> AudioStreamWAV:
	if _rahinavara != null:
		return _rahinavara
	var rate := 22050
	var kierros := int(rate * KIERROS)
	var n := kierros * 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 78
	var pulssit := PackedFloat32Array()
	pulssit.resize(n)
	for i in 46:
		pulssit[rng.randi() % n] += rng.randf_range(0.25, 0.9) * (1.0 if rng.randf() < 0.5 else -1.0)
	for k in 2:
		pulssit[int(kierros * (k + 0.37))] += 1.3
	var data := PackedByteArray()
	data.resize(n * 2)
	var ka := 0.0
	var na := 0.0
	for i in n:
		ka = lerpf(ka, rng.randf_range(-1.0, 1.0), 0.45)
		na = na * 0.72 + pulssit[i]
		var h := ka * 0.16 * (0.75 + 0.25 * cos(TAU * i / kierros))
		data.encode_s16(i * 2, int(clampf(h + na * 0.55, -1.0, 1.0) * 30000.0))
	_rahinavara = AudioStreamWAV.new()
	_rahinavara.format = AudioStreamWAV.FORMAT_16_BITS
	_rahinavara.mix_rate = rate
	_rahinavara.data = data
	_rahinavara.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_rahinavara.loop_begin = 0
	_rahinavara.loop_end = n
	return _rahinavara
