extends "res://scripts/kota_minigame.gd"
## Savusaunan itäseinän tervaus (Santun homma saunakorjaus, vaihe terva): muut seinät Santtu on vetänyt jo valmiiksi. Pelaaja
## kävelee seinän edessä (vasen/oikea), vasemmassa kädessä lämmin tervasanko ja oikeassa leveä tervaharja, joka seuraa tähtäystä.
## Nappi pohjassa harja painuu hirteen ja jättää kalvon (tervakalvo.gd): rauhallinen veto hirttä pitkin peittää kerralla, hutaisu
## jättää ohuen ja roiskuu, ja paikallaan seisova harja jättää paksun kerroksen, joka lähtee valumaan. Valuma vedetään harjalla auki.
## Harja kuivuu noin kolmen metrin vedossa: toinen nappi kastaa sen sankoon. Valmis, kun seinästä on tervattu VALMIS eikä mikään valu.
## Kehys: +Z seinään päin, y = 0 saunan lattian tasossa ja seinän uloin pinta tasossa z = 0; +X = pelaajan vasen (järvi).

signal valmis

const Hirsi := preload("res://scripts/hirsi.gd")
const Kalvo := preload("res://scripts/tervakalvo.gd")
const Valineet := preload("res://scripts/tervavalineet.gd")

const RIVIT := {
	"start": [["santtu", "Muut seinät on jo vejetty. Tämä on sinun."], ["santtu", "Lämmitin tervan, niin se imeytyy. Ohuelti ja tasasesti."],
		["santtu", "Hirttä pitkin, rauhassa. Kasta välillä."]],
	"kuiva": [["santtu", "Harja on kuiva. Kasta sankkoon."], ["santtu", "Ei tuo ennää jätä mittään. Kasta."]],
	"valuu": [["santtu", "Valuu! Vejä harjalla auki."], ["santtu", "Ohuelti, ohuelti."], ["santtu", "Elä seiso paikallaan, se valuu."]],
	"hata": [["santtu", "Rauhassa! Sitä roiskuu joka paikkaan."], ["santtu", "Ei tässä kilpailla. Pitkä rauhallinen veto."]],
	"auki": [["santtu", "Noin, sillä se tasottu."], ["santtu", "Ei jääny ees jälkiä."]],
	"puoli": [["santtu", "Puolet vejetty. Tuoksuu ihan oikialta saunalta."]],
	"loppu": [["santtu", "Ennää muutama palijas kohta."], ["santtu", "Kato vielä hirsien välit."]],
	"done": [["santtu", "Seinä tervattu! Kestää kymmenen vuotta."]],
	"idle": [["santtu", "Kunnon tervaus kestää kymmenen vuotta."], ["santtu", "Ei se seinä ittestään tervaannu."], ["santtu", "Joko kahvitauko?"]],
}

const VALMIS := 0.93  # tervattu osuus, joka riittää
const TASO := Valineet.TELINE_Y  # pelaaja seisoo telineellä
const ETAISYYS := -Valineet.TELINE_Z  # silmän etäisyys seinästä suorana seistessä (m)
const ULOTTUU := 0.5  # harja yltää sivulle (m), siitä eteenpäin kävellään
const REUNA := 1.3  # kävely keskeltä sivulle enintään (m)
const VAUHTI := 0.75  # sivuaskel (m/s)
const OLKA_YLTAA := 0.9  # käsivarren mitasta: vartalo nojaa sen verran, että harja yltää
const KASTO := 1.2  # harjan kasto sankoon (s)
const HUTAISU := 2.3  # tätä nopeampi veto roiskuu (m/s)
const VALUU := 0.22  # paksu kohta lähtee valumaan tässä ajassa (s)
## Otteet: [kierto, kyynärpään suunta] (haettu testillä: terva_peli.tscn --osa=ote ja --osa=kastohaku, ei nivelrajauksia).
const VARSI_OTE := [0.3, Vector3(1.0, 0.0, 0.1)]
const SANKA_OTE := [5.236, Vector3(0.9, -0.4, 0.2)]
const SEURAA := 0.9  # näin suuren osan kyynärvarren kulmasta harja kääntyy mukana
const VARTALO_SIVUUN := 0.08  # m
const LAHIN := 0.6  # käsi vähintään näin kaukana olkapäästä (käsivarren mitasta), ettei kyynärpää taitu liikaa

var kalvo: Kalvo
var aine: ShaderMaterial  # seinän aine (mokki.gd tervaseinan_aine): märkä kiilto ja valmiin seinän viimeistely
var pinta: Array = []  # seinän hirret [[y, säde, siemen], ...] (mokki.gd)
var drunk := 0.0
## Testille: nappi pohjassa ja sivuaskeleen kohde (INF = näppäimet).
var pohjassa := false
var kulje := INF
var virheita := 0  # valumat ja roiskeet

var _kulku := 0.0  # paikka seinän suunnassa
var _perus := Vector3(0, 1.6, -ETAISYYS)  # silmä suorana
var _nojaus := 0.0  # silmä siirtyy katseen suuntaan seinää kohti (m)
var _kuorma := 0.0
var _kosketus := 0.0  # 0 = harja irti seinästä, 1 = karvat hirressä
var _p := Vector2(0, 1.1)  # harjan kohta seinällä
var _p_ed := Vector2(0, 1.1)
var _nopeus := 0.0
# Kaston asento (haettu testillä: terva_peli.tscn --osa=kastohaku):
var _kasto_sanko := Vector3(-0.066, -0.566, -0.338)  # sangan paikka silmästä (katseen kehys)
var _kasto_runko := Vector3(-0.495, -0.498, -0.41)  # harjan rungon kierto pystyakselin ympäri ja kallistukset eteen ja sivulle sangon kehyksessä (rad)
var _kasto_kohta := Vector2(0.05, 0.07)  # karvojen kärki tervassa sangon keskeltä: eteen ja oikealle (m)
var _kasto_kyynar := Vector3(1.0, 0.3, 1.01)
var _veto := Vector2.ZERO  # harjan liike (m/s) tasoitettuna: karvojen taipuma
var _matka := 0.0
var _kasto_t := -1.0
var _paksu_t := 0.0
var _roiske_t := 0.0
var _kuiva_t := 0.0
var _joutilas := 0.0
var _sanottu := {}
var _loppu := -1.0
var _harja: Node3D
var _sanko: Node3D
var _karvat: ShaderMaterial
var _ote_harja := {}
var _ote_sanko := {}
var _pisarat: Array[Node3D] = []
var _tippa: CPUParticles3D
var _mittari: Control
var _vilkaisu := 0.0
var _vilkaistu := 0.0  # kameraan jo lisätty osa
var _maassa := 0.0  # sanko telineellä (1) tai vasemmassa kädessä (0)


func _init() -> void:
	lines = RIVIT
	huojunta = 0.3
	tuuli = false
	yaw_limit = 0.95
	pitch_min = -1.15
	pitch_max = 0.5
	_pitch = -0.2
	eye = _perus
	watcher_spots = {"santtu": Vector3(-2.6, 0, -1.35)}  # ylärinteessä pelaajan oikealla
	watch_at = Vector3(0, 0, -0.5)
	help_text = "%s pohjassa: tervaa   %s kasta harja   %s kulje seinän vierellä   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"),
		Settings.cap("bell", "Hiiri oikea"), Settings.pair("left", "right"), Lopetus.cap()]


## Santtu maan pinnalle (kehyksen nolla on saunan lattian tasossa).
func _setup_watchers() -> void:
	for who: String in watcher_spots:
		var p: Vector3 = watcher_spots[who]
		watcher_spots[who] = Vector3(p.x, ground_y(Vector2(p.x, p.z)), p.z)
	super()


func _peli_kesken() -> bool:
	return _loppu < 0.0


func _start() -> void:
	huojunta += drunk * 0.6
	if kalvo == null:
		kalvo = Kalvo.new()
	if aine != null:
		aine.set_shader_parameter("tuore", 1.0)
	_omat = OmaKadet.new(self)
	_omat.kaanto = 0.85
	_harja = Valineet.harja()
	add_child(_harja)
	_karvat = _harja.get_meta("karvat")
	_sanko = Valineet.sanko(true)
	add_child(_sanko)
	_ote_harja = _omat.ote("_r", Valineet.VARSI_R, Vector3(0, Valineet.OTE_Y, 0), VARSI_OTE[0], VARSI_OTE[1])
	_ote_sanko = _omat.ote("_l", Valineet.RULLA_R, Vector3.ZERO, SANKA_OTE[0], SANKA_OTE[1])
	_tippa = CPUParticles3D.new()
	_tippa.amount = 14
	_tippa.lifetime = 0.8
	_tippa.one_shot = true
	_tippa.emitting = false
	_tippa.explosiveness = 0.95
	_tippa.spread = 38.0
	_tippa.initial_velocity_min = 0.5
	_tippa.initial_velocity_max = 1.7
	_tippa.gravity = Vector3(0, -7.0, 0)
	_tippa.scale_amount_min = 0.5
	_tippa.scale_amount_max = 1.3
	var pallo := SphereMesh.new()
	pallo.radius = 0.0045
	pallo.height = 0.011
	pallo.radial_segments = 8
	pallo.rings = 4
	pallo.material = Valineet.terva_mat()
	_tippa.mesh = pallo
	add_child(_tippa)
	_tee_mittari()
	_silma(0.0)
	_kasto_t = 0.0 if _kuorma <= 0.0 else -1.0  # peli alkaa kastolla: heti näkyy, mistä terva tulee
	_say_kind("start")


# --- Seinä ja tähtäys -------------------------------------------------------------------------------------------------

## Hirsien uloin pinta kohdassa (x, y): z (0 = pullein kohta, hirsien välissä syvemmällä).
func pinnan_z(x: float, y: float) -> float:
	var z := Hirsi.R
	for h: Array in pinta:
		var dy: float = y - h[0]
		if absf(dy) > float(h[1]) + 0.004:
			continue
		var q := Hirsi.sade(x + Hirsi.SIVU_PITUUS / 2.0, h[2], h[1])
		if absf(dy) < q:
			z = minf(z, Hirsi.R - sqrt(q * q - dy * dy))
	return z


## Tähtäimen kohta seinällä (x, y); INF = tähtäin menee seinän ohi. Vilkaisu sankoon ei siirrä harjan kohtaa.
func _osuma() -> Vector2:
	var o := _cam.transform.origin
	var d := _cam.transform.basis * (Basis(Vector3.RIGHT, -_vilkaistu) * Vector3.FORWARD)
	if d.z < 0.05:
		return Vector2.INF
	var t := (-0.004 - o.z) / d.z
	var t1 := (Hirsi.R - o.z) / d.z
	while t < t1:
		var p := o + d * t
		if p.z >= pinnan_z(p.x, p.y):
			return Vector2(p.x, p.y)
		t += 0.005
	var q := o + d * t1
	return Vector2(q.x, q.y)


## Harjan keskikohta pysyy seinällä: nurkkien ristikkäiset hirret, kivijalka ja räystäs rajaavat.
func _rajaa(p: Vector2) -> Vector2:
	var a := Kalvo.ALUE
	return Vector2(clampf(p.x, a.position.x + 0.035, a.end.x - 0.035), clampf(p.y, a.position.y + 0.07, a.end.y - 0.065))


## Silmä suorana telineellä, alas katsoessa kyykkyyn (alimmat hirret).
func _silma_perus(pitch: float) -> Vector3:
	var kyykky := smoothstep(0.25, 0.75, -pitch) * (1.0 - _kastossa())  # kasto seisaaltaan
	return Vector3(_kulku, TASO + lerpf(1.62, 1.02, kyykky), -ETAISYYS)


func _kumarrus() -> float:
	return lerpf(clampf(0.1 + 0.55 * smoothstep(0.3, 0.9, -_pitch) + 0.35 * _nojaus, 0.0, 0.8), 0.25, _kastossa())


## Kaston osuus 0..1: 1 = sanko edessä ja harja sen yllä tai tervassa.
func _kastossa() -> float:
	if _kasto_t < 0.0:
		return 0.0
	var u := _kasto_t / KASTO
	return smoothstep(0.0, 0.28, u) * (1.0 - smoothstep(0.74, 1.0, u))


## Katseen (yaw, pitch), jolla tähtäin osuu seinän kohtaan p (testille ja aloitukseen): kyykky riippuu katseesta, joten haetaan.
func suunta(p: Vector2) -> Vector2:
	var q := Vector2(_yaw, _pitch)
	var kohde := Vector3(p.x, p.y, pinnan_z(p.x, p.y))
	for i in 24:
		var d := kohde - _silma_perus(q.y)
		q = q.lerp(Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length())), 0.5)
	return Vector2(clampf(q.x, -yaw_limit, yaw_limit), clampf(q.y, pitch_min, pitch_max))


## Pienin nojaus katseen suuntaan d, jolla käsi on enintään osuuden päässä olkapäästä (käsivarren mitasta).
func _nojaa(kasi: Vector3, d: Vector3, osuus: float, enintaan: float) -> float:
	var a := 0.0
	var b := enintaan
	if kasi.distance_to(_omat.olka("_r", _perus, _kumarrus())) <= _omat._kasivarsi * osuus:
		return 0.0
	for i in 8:
		var s := (a + b) * 0.5
		if kasi.distance_to(_omat.olka("_r", _perus + d * s, _kumarrus())) > _omat._kasivarsi * osuus:
			a = s
		else:
			b = s
	return b


func _silma(delta: float) -> void:
	# Vartalo hieman harjasta vasemmalle: oikea käsi ei mene ristiin rinnan editse, jolloin olkavarsi kiertyisi rajoille.
	_omat.siirto = Vector3(-VARTALO_SIVUUN, 0, 0) * (1.0 - _kastossa())
	_perus = _silma_perus(_pitch)
	var d := Vector3(sin(_yaw) * cos(_pitch), sin(_pitch), cos(_yaw) * cos(_pitch))
	# Nojaus katseen suuntaan: tähtäimen kohta pysyy paikallaan, ja harja yltää sinne, minne katsotaan.
	var tavoite := 0.0
	var lahin := 0.0
	var kaukaisin := 0.75
	if d.z > 0.1:
		var q := _perus + d * (-_perus.z / d.z)
		var yltaa := _rajaa(Vector2(clampf(q.x, _kulku - ULOTTUU, _kulku + ULOTTUU), q.y))
		d = (Vector3(yltaa.x, yltaa.y, 0.0) - _perus).normalized()  # yli ulottuman katsottaessa nojataan harjaa kohti, ei sen ohi
		var matka := -_perus.z / d.z
		var kasi := _harjan_paikka(_p, 0.0).origin
		kaukaisin = clampf(matka - 0.5, 0.0, 0.75)
		if d.y > 0.0:  # ylöspäin vain varpaille
			kaukaisin = minf(kaukaisin, 0.1 / d.y)
		var b := _nojaa(kasi, d, OLKA_YLTAA, kaukaisin)
		lahin = _nojaa(kasi, d, 0.94, kaukaisin) * (1.0 - _kastossa())
		kaukaisin = maxf(_nojaa(kasi, d, LAHIN, kaukaisin), lahin)
		tavoite = b * lerpf(0.55, 1.0, _kosketus) * (1.0 - _kastossa())
	_nojaus = lerpf(_nojaus, tavoite, 1.0 - exp(-delta * 7.0)) if delta > 0.0 else tavoite
	if _kosketus > 0.02:  # nopeassa vedossa nojaus ei saa jäädä jälkeen: käsi pysyy käsivarren mitoissa
		_nojaus = clampf(_nojaus, lahin * smoothstep(0.0, 0.7, _kosketus), lerpf(0.75, kaukaisin, _kosketus))
	eye = _perus + d * _nojaus
	eye.y = maxf(eye.y, TASO + 0.55)


# --- Toiminnot --------------------------------------------------------------------------------------------------------

func _action() -> void:
	if _loppu > 1.5:
		_quit()


func _alt_action() -> void:
	if _loppu < 0.0 and _kasto_t < 0.0:
		_kasto_t = 0.0


func _painettu() -> bool:
	return pohjassa or (not has_meta("testi") and (Input.is_action_pressed("interact") or Settings.hiiri_alhaalla()))


func _tick(delta: float) -> void:
	_kulje(delta)
	_roiske_t = maxf(0.0, _roiske_t - delta)
	if _kasto_t >= 0.0:
		_kasta(delta)
	var h := _osuma()
	if h != Vector2.INF:
		var ulottuu := Vector2(clampf(h.x, _kulku - ULOTTUU, _kulku + ULOTTUU), h.y)
		_p = _p.lerp(_rajaa(ulottuu), 1.0 - exp(-delta * 22.0))
	_silma(delta)  # harjan uuden kohdan mukaan: edellisen ruudun kohdasta laskettu nojaus jätti käden vedossa jälkeen
	var tervaa := _painettu() and _kasto_t < 0.0 and _loppu < 0.0
	_kosketus = move_toward(_kosketus, 1.0 if tervaa else 0.0, delta * 7.0)
	var liike := (_p - _p_ed) / maxf(delta, 0.001)
	_nopeus = lerpf(_nopeus, liike.length(), 1.0 - exp(-delta * 25.0))
	_veto = _veto.lerp(liike.limit_length(1.6), 1.0 - exp(-delta * 14.0))
	if _kosketus > 0.85 and tervaa:
		_sivele(delta)
	else:
		_paksu_t = 0.0
	_p_ed = _p
	var auki := kalvo.valuta(delta)
	if auki > 0:
		_kerran("auki", 6.0)
	kalvo.paivita()
	_piirra_pisarat()
	_valineet_kasiin(delta)
	_tilanne(delta)


func _kulje(delta: float) -> void:
	var suunta_x := 0.0
	if kulje != INF:
		suunta_x = clampf((kulje - _kulku) * 8.0, -1.0, 1.0)
	elif not has_meta("testi") and not _nappain_tahtaa:
		suunta_x = Input.get_axis("right", "left")  # +X = pelaajan vasen
	var ennen := _kulku
	_kulku = clampf(_kulku + suunta_x * VAUHTI * delta, -REUNA, REUNA)
	_bob += absf(_kulku - ennen)
	if _bob > 0.55:
		_bob = 0.0
		Sfx.play("askel_puu", -14.0, randf_range(0.9, 1.05))


## Harja hirressä: kalvo välipisteittäin edellisestä kohdasta, kuorma kuluu, paksu kohta valuu ja hutaisu roiskuu.
func _sivele(delta: float) -> void:
	var matka := _p.distance_to(_p_ed)
	var n := clampi(ceili(matka / 0.03), 1, 6)
	var paksu := Vector2.INF
	for k in n:
		var tulos: Dictionary = kalvo.sivele(_p_ed.lerp(_p, (k + 1.0) / n), _nopeus, _kuorma, delta / n)
		_kuorma = clampf(_kuorma + float(tulos.kuorma), 0.0, 1.0)
		if tulos.paksu != Vector2.INF:
			paksu = tulos.paksu
	_matka += matka
	if _matka > 0.32:
		_matka = 0.0
		Sfx.play("cloth", lerpf(-19.0, -12.0, clampf(_nopeus / 1.6, 0.0, 1.0)), randf_range(0.62, 0.8))
	if paksu != Vector2.INF:
		_paksu_t += delta
		if _paksu_t > VALUU:
			_paksu_t = 0.0
			if kalvo.valuma(paksu, randf_range(0.16, 0.42)):
				virheita += 1
				_kerran("valuu", 5.0)
	else:
		_paksu_t = 0.0
	if _nopeus > HUTAISU and _kuorma > 0.3 and _roiske_t <= 0.0:
		_roisku()
	if _kuorma < 0.1:
		_kuiva_t += delta
		if _kuiva_t > 0.7:
			_kerran("kuiva", 9.0)
	else:
		_kuiva_t = 0.0


## Hutaisu: tervaa lentää vedon suuntaan, läiskistä isoin lähtee valumaan.
func _roisku() -> void:
	_roiske_t = 0.45
	virheita += 1
	var d := _veto.normalized() if _veto.length() > 0.1 else Vector2.RIGHT
	for k in 4:
		var q := _p + d * randf_range(0.1, 0.3) + d.orthogonal() * randf_range(-0.12, 0.12)
		var iso := k == 0
		kalvo.laiska(q, 0.015 if iso else randf_range(0.007, 0.011), 1.85 if iso else 1.25)
		if iso and Kalvo.ALUE.has_point(q):
			kalvo.valuma(q, randf_range(0.12, 0.26))
	_pirskota(Vector3(_p.x, _p.y, -0.05), Vector3(d.x, d.y + 0.3, -0.7))
	_kuorma *= 0.85
	Sfx.play("roiske", -14.0, 1.25)
	_kerran("hata", 6.0)


func _pirskota(kohta: Vector3, suunta_v: Vector3) -> void:
	_tippa.position = kohta
	_tippa.direction = suunta_v
	_tippa.restart()
	_tippa.emitting = true


func _kasta(delta: float) -> void:
	var ennen := _kasto_t / KASTO
	_kasto_t += delta
	var u := _kasto_t / KASTO
	if ennen < 0.44 and u >= 0.44:
		Sfx.play("roiske", -17.0, 0.6)
		_kuorma = 1.0
		var pi: MeshInstance3D = _sanko.get_meta("pinta")
		var tw := create_tween()
		tw.tween_property(pi, "position:y", Valineet.PINTA_Y + 0.006, 0.09)
		tw.tween_property(pi, "position:y", Valineet.PINTA_Y - 0.002, 0.3).set_trans(Tween.TRANS_SINE)
	if ennen < 0.66 and u >= 0.66:  # ylimääräinen terva reunaan
		Sfx.play("cloth", -18.0, 0.55)
	if u >= 1.0:
		_kasto_t = -1.0


## Repliikki enintään joka vali sekunti.
func _kerran(laji: String, vali: float) -> void:
	_joutilas = 0.0
	if _t < float(_sanottu.get(laji, -1.0)):
		return
	_sanottu[laji] = _t + vali
	_say_kind(laji)


# --- Välineet käsiin --------------------------------------------------------------------------------------------------

## Harjan asento (origo kahvan päässä, +Y karvoihin): karvojen kärjet seinän kohdassa p, irti = etäisyys seinästä (m). Varsi osoittaa
## kohti kyynärvartta: ylhäällä harja nousee, alhaalla laskee, sivulla kääntyy, mutta karvat pysyvät enintään 40° seinän normaalista.
func _harjan_paikka(p: Vector2, irti: float) -> Transform3D:
	var z := INF
	for dy: float in [-0.06, -0.03, 0.0, 0.03, 0.06]:
		z = minf(z, pinnan_z(p.x, p.y + dy))
	var c := Vector3(p.x, p.y, z)
	var k := _omat.katse()
	var lahto := eye + k * Vector3(0.17, -0.42, 0.0)  # kyynärvarren keskikohta
	var f := (c - lahto).normalized()
	var nousu := asin(f.y) * SEURAA + Valineet.VINO.x
	var sivu := atan2(f.x, f.z) * SEURAA + Valineet.VINO.y
	var y := Valineet.varren_suunta(nousu, sivu)
	var x := (Vector3.UP - y * y.y).normalized()  # leveä puoli pystyssä
	var b := Basis(x, y, x.cross(y))
	# Karvat seinää vasten: varsi on vinossa rungossa. Painettuna karvat painuvat viidenneksen pulleimmasta kohdasta.
	var karki := c + b * Valineet.paa().basis.y * lerpf(-irti, 0.013, _kosketus)
	return Transform3D(b, karki - b * Valineet.karki())


## Sangon asento (origo pohjan keskellä): vasemmassa kädessä kyljellä, kastettaessa edessä ylempänä.
func _sangon_paikka(kastot: float) -> Transform3D:
	var k := _omat.katse()
	var kasi := eye + k * Vector3(-0.27, -0.6, -0.2).lerp(_kasto_sanko, kastot)
	var pohja := TASO + Valineet.SANKA_Y + 0.004  # kyykyssä sanko laskeutuu telineelle
	kasi.y = maxf(lerpf(kasi.y, pohja, _maassa), pohja)
	kasi.z = minf(kasi.z, -Valineet.SANKO_R - 0.05)  # nojatessa sanko jää seinän eteen
	# Sangan suunta (sangon X) eteenpäin: rulla on kämmenessä kyynärvarren poikki.
	var b := Basis(k * Vector3(0, 0, -1), Vector3.UP, k * Vector3(1, 0, 0))
	var heilu := Basis(k * Vector3.RIGHT, 0.03 * sin(_t * 1.7) * (1.0 - _maassa))
	return Transform3D(heilu * b, kasi) * Transform3D(Basis.IDENTITY, Vector3(0, -Valineet.SANKA_Y, 0))


## Harja sangossa sangan oikealla puolella (vasen nyrkki on sangalla keskellä), karvat alaspäin tervassa. syvyys 0 = reunan yllä,
## sivu = pyyhkäisy reunaan (m). Sangon kehys: +X eteen, +Z oikealle.
func _kaston_paikka(sanko: Transform3D, syvyys: float, sivu: float) -> Transform3D:
	var kallistus := Vector3(_kasto_runko.z, 0, -_kasto_runko.y)
	var runko := Basis(Vector3.UP, _kasto_runko.x) * Basis(Vector3.RIGHT, Vector3.DOWN, Vector3.FORWARD)
	if kallistus.length() > 0.001:
		runko = Basis(kallistus.normalized(), kallistus.length()) * runko
	var b := sanko.basis * runko * Valineet.paa().basis.inverse()
	var karki := sanko * Vector3(_kasto_kohta.x, lerpf(Valineet.SANKO_H + 0.05, Valineet.PINTA_Y - 0.035, syvyys), _kasto_kohta.y + lerpf(0.03, 0.0, syvyys) + sivu)
	return Transform3D(b, karki - b * Valineet.karki())


func _valineet_kasiin(delta: float) -> void:
	var seinalla := _harjan_paikka(_p, 0.085)
	var kastot := _kastossa()
	var harja := seinalla
	var kyykyssa := smoothstep(0.3, 0.55, -_pitch) * (1.0 - kastot)
	_maassa = move_toward(_maassa, 1.0 if kyykyssa > 0.6 else 0.0, delta * 3.5)
	_sanko.transform = _sangon_paikka(kastot)
	(_sanko.get_node("Sanka") as Node3D).rotation.x = 1.86 * smoothstep(0.9, 1.0, _maassa)
	if _kasto_t >= 0.0:
		var u := _kasto_t / KASTO
		var syvyys := smoothstep(0.26, 0.44, u) * (1.0 - smoothstep(0.56, 0.7, u))
		var pyyhi := 0.02 * smoothstep(0.5, 0.6, u)  # noustessa karvat pyyhkäisevät sangon reunaa
		harja = _sekoita(seinalla, _kaston_paikka(_sanko.transform, syvyys, pyyhi), kastot)
	_ote_harja.kyynar = (VARSI_OTE[1] as Vector3).lerp(_kasto_kyynar, kastot)
	_omat.lepo = OmaKadet.LEPO.lerp(Vector3(0.2, -0.45, 0.14), _maassa)  # sangon takana polven päällä
	var kadet := {"_r": [_ote_harja, harja]}
	if _maassa < 0.9:  # telineellä seisova sanko ei tarvitse kättä
		kadet["_l"] = [_ote_sanko, _sanko.transform * Transform3D(Basis(Vector3.BACK, -PI / 2.0), Vector3(0, Valineet.SANKA_Y, 0))]
	_omat.paivita(_kumarrus(), kadet)
	_harja.transform = _omat.kadessa("_r")  # nopeassa liikkeessä käsi ei ehdi pyydettyyn asentoon: harja pysyy kädessä
	_karvat_seinaan(_harja.transform)
	# Kastaessa vilkaistaan sankoon.
	_vilkaisu = lerpf(_vilkaisu, minf(0.0, -1.0 - _pitch) * kastot, 1.0 - exp(-delta * 14.0))


static func _sekoita(a: Transform3D, b: Transform3D, e: float) -> Transform3D:
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), e)
	return Transform3D(Basis(q), a.origin.lerp(b.origin, e))


## Karvat painuvat hirren muotoon ja taipuvat vetoa vastaan.
func _karvat_seinaan(harja: Transform3D) -> void:
	_karvat.set_shader_parameter("terva", _kuorma)
	if _kosketus < 0.05 or _kasto_t >= 0.0:
		Valineet.vapaat(_karvat)
		return
	var e := PackedFloat32Array()
	var runko := harja * Valineet.paa()
	var y := runko.basis.y
	for i in 9:
		var tyvi := runko * Vector3((i / 8.0 - 0.5) * Valineet.RUNKO.x, Valineet.TYVI, 0)
		var vapaa := (pinnan_z(tyvi.x, tyvi.y + y.y * 0.04) - tyvi.z) / maxf(y.z, 0.3)
		e.append(clampf(vapaa, 0.015, Valineet.KARVA))
	_karvat.set_shader_parameter("etaisyys", e)
	var v := runko.basis.inverse() * Vector3(-_veto.x, -_veto.y, 0) * 0.02 * _kosketus
	_karvat.set_shader_parameter("taipuma", Vector3(v.x, 0, v.z).limit_length(0.028))


func _update_camera(delta: float) -> void:
	super(delta)
	_vilkaistu = _vilkaisu if absf(_vilkaisu) > 0.0005 else 0.0
	if _vilkaistu != 0.0:
		_cam.transform.basis = _cam.transform.basis * Basis(Vector3.RIGHT, _vilkaisu)


## Valuman kärjessä roikkuu pisara.
func _piirra_pisarat() -> void:
	while _pisarat.size() < kalvo.valumat.size():
		var p := B.mesh(self, B.sphere(0.0062, 12), Vector3.ZERO, Color.WHITE)
		p.material_override = Valineet.terva_mat()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_pisarat.append(p)
	for i in _pisarat.size():
		_pisarat[i].visible = i < kalvo.valumat.size()
		if _pisarat[i].visible:
			var v: Dictionary = kalvo.valumat[i]
			_pisarat[i].position = Vector3(v.x, v.y, pinnan_z(v.x, v.y) - 0.0015)
			_pisarat[i].scale = Vector3(1.0, 1.55, 0.62)


# --- Tilanne ----------------------------------------------------------------------------------------------------------

func _tilanne(delta: float) -> void:
	var osuus := kalvo.peitto()
	if _loppu >= 0.0:
		_loppu += delta
		if aine != null:  # viimeiset raot ja paksut kohdat tasoittuvat
			aine.set_shader_parameter("umpeen", smoothstep(0.0, 1.8, _loppu))
		if _loppu > 6.0:
			_quit()
		return
	_joutilas = 0.0 if _painettu() else _joutilas + delta
	if _joutilas > 14.0:
		_joutilas = 0.0
		_say_kind("idle")
	if osuus > 0.5 and not _sanottu.has("puoli"):
		_kerran("puoli", 9999.0)
	elif osuus > 0.86 and osuus < VALMIS and not _sanottu.has("loppu"):
		_kerran("loppu", 9999.0)
	var valuu := kalvo.valumat.size()
	if osuus >= VALMIS and valuu == 0:
		_valmistui()
	elif osuus >= VALMIS:
		_task.text = "Vedä valumat harjalla auki (%d)" % valuu
	else:
		_task.text = "Tervaa seinä %d %%%s" % [floori(osuus / VALMIS * 100.0), "" if valuu == 0 else "   valumia %d" % valuu]
	_mittari.queue_redraw()


func _valmistui() -> void:
	_loppu = 0.0
	_task.text = "Seinä tervattu!"
	_mittari.visible = false
	_set_crosshair(false)
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen"))
	Sfx.palaute("onnistuminen")
	_say_kind("done")
	valmis.emit()


## Harjan kuormamittari: harjan kuva, jonka karvat täyttyvät tervasta; kuivana reunus punertuu.
func _tee_mittari() -> void:
	_mittari = Control.new()
	_mittari.anchor_left = 0.5
	_mittari.anchor_right = 0.5
	_mittari.offset_left = -112
	_mittari.offset_right = 112
	_mittari.offset_top = 96
	_mittari.offset_bottom = 134
	_layer.add_child(_mittari)
	_mittari.draw.connect(func() -> void:
		var w := 224.0
		var kuiva := _kuorma < 0.15
		var tausta := StyleBoxFlat.new()
		tausta.bg_color = Color(0.1, 0.08, 0.07, 0.78)
		tausta.set_corner_radius_all(8)
		tausta.set_border_width_all(2)
		tausta.border_color = Color(0.85, 0.35, 0.2, 0.6 + 0.4 * sin(_t * 7.0)) if kuiva else Color(0.75, 0.62, 0.42, 0.55)
		_mittari.draw_style_box(tausta, Rect2(0, 0, w, 38))
		# Harja kyljellään: varsi, runko ja karvat, joiden terva vähenee kärjestä.
		_mittari.draw_rect(Rect2(12, 15, 34, 8), Color(0.72, 0.54, 0.33))
		_mittari.draw_rect(Rect2(12, 15, 34, 3), Color(0.84, 0.67, 0.45))
		_mittari.draw_rect(Rect2(46, 7, 12, 24), Color(0.58, 0.42, 0.25))
		_mittari.draw_rect(Rect2(46, 7, 12, 4), Color(0.72, 0.54, 0.33))
		var l := w - 58.0 - 12.0
		for k in 12:
			var y := 8.0 + k * 1.9
			_mittari.draw_line(Vector2(58, y), Vector2(58 + l - 2.0 * (k % 3), y), Color(0.86, 0.8, 0.64) if k % 2 == 0 else Color(0.74, 0.67, 0.5), 1.9)
		if _kuorma > 0.01:  # märkä terva: punaruskea, kiilto ylhäällä ja tippa kärjessä
			var lk := l * _kuorma
			_mittari.draw_rect(Rect2(58, 6, lk, 26), Color(0.42, 0.2, 0.09))
			_mittari.draw_rect(Rect2(58, 22, lk, 10), Color(0.27, 0.12, 0.055))
			_mittari.draw_rect(Rect2(60, 9, maxf(0.0, lk - 4.0), 4), Color(0.86, 0.6, 0.38, 0.75))
			_mittari.draw_circle(Vector2(58 + lk, 27), 5.0, Color(0.27, 0.12, 0.055)))


func _cleanup() -> void:
	kalvo.paivita()
