extends "res://scripts/kota_minigame.gd"
## Savusaunan räppänän avaus (Santun homma saunakorjaus, vaihe luukku): luukku on ruostunut ja turvonnut kiinni. Pelaaja seisoo pölkyllä
## takaseinän edessä: 1) kääntösalpa naputetaan auki vasaralla, 2) saranatapit öljytään (nokka seuraa tähtäystä, nappi pumppaa),
## 3) luukkua nykitään vetimestä samaan tahtiin sen oman heilunnan kanssa: oikeaan aikaan nykäistessä heilunta kasvaa, väärään
## aikaan se vaimenee, 4) auennut luukku työnnetään kepillä ylös ja keppi jää tueksi vesilaudalle.
## Kehys (mokki.gd rappanan_kehys): +Z seinään päin, +X = pelaajan vasen, y = 0 saunan lattia, z = 0 hirsien ulkopinta aukon kohdalla.

signal valmis

const Saunaovi := preload("res://scripts/saunaovi.gd")
const Tyokalut := preload("res://scripts/tyokalut.gd")

const RIVIT := {
	"start": [["santtu", "Räppänä on jumissa. Naputa eka salpa auki."], ["santtu", "Siitä se savu lähtee. Tai lähtis, jos aukeis."]],
	"oljy": [["santtu", "Tippa öljyä kumpaankin tappiin."], ["santtu", "Ruostunut kiinni. Öljyä siihen."]],
	"ohi": [["santtu", "Tappiin, ei lautaan!"], ["santtu", "Ohi män. Tähtää siihen saranan silmään."]],
	"nyki": [["santtu", "Nyt nykimään. Samaan tahtiin ku se liikkuu."], ["santtu", "Elä riuho. Anna sen heilua."]],
	"tahti": [["santtu", "Väärään aikaan. Oota, että se tulee kohti."], ["santtu", "Tahtiin, tahtiin!"]],
	"auki": [["santtu", "Aukes! Noki lensi naamalle, niinku kuuluukin."], ["santtu", "No niin! Ja nokipilvi kaupan päälle."]],
	"keppi": [["santtu", "Keppi siitä naulasta tueksi."]],
	"done": [["santtu", "Nyt savu pääsee ulos. Lämmityksen jäläkeen kiinni."]],
	"idle": [["santtu", "Ei se ittestään aukia."], ["santtu", "Ilman räppänää me savustutaan sinne."]],
}

enum { SALPA, OLJY, NYKI, KEPPI, VALMIS }

const LUUKUN_Y := 1.755  # aukon keskikohta (mokki.gd RAPPANA)
const POLKYN_KANSI := 0.16  # pölkyn päällys saunan lattiasta (m)
const LYONTI := 0.36  # yksi naputus (s)
const SALPA_KULMAT := [0.0, 0.42, 0.95, PI / 2.0]
const PUMPPU := 0.4  # öljykannun yksi painallus (s)
const TIPPOJA := 4  # tarvittavat tipat saranaa kohti
const OSUU := 0.028  # nokan kärki näin lähellä tappia (m)
const HEILAHDUS := 0.8  # luukun oma heilunta-aika (s)
const NYKAISYT := 0.115  # yhden täysin oikea-aikaisen nykäisyn vaikutus
const NOSTO := 1.7  # nosto kepillä alhaalta ylös (s)
## Otteet [kierto, kyynärpään suunta], haettu testillä (ovi_peli.tscn --osa=rote).
const VASARA_OTE := [2.618, Vector3(0.92, -0.38, 0.1)]
const KANNU_OTE := [5.76, Vector3(1.0, 0.0, 0.1)]
const VEDIN_OTE := [4.974, Vector3(1.0, 0.0, 0.9)]
const KEPPI_OTE := [1.309, Vector3(0.7, -0.7, 0.1)]
const VASARAN_OTE_Y := 0.06
const VASARAN_KAHVA_R := 0.0165

var raot := {}  # saunaovi.gd rappana(): kehys, luukku, nappula, keppi, ruoste
var drunk := 0.0
var pohjassa := false  # testille: nappi pohjassa
var vaihe := SALPA
var auki := 0.0  # luukun kulma (rad)
var oljy := [0, 0]  # tippoja: vasen, oikea (pelaajasta)
var hukka := 0  # ohi menneet tipat
var hutit := 0  # väärään aikaan nykäistyt
var irti := 0.0  # 0 = jumissa, 1 = aukeaa

var _salpa := 0  # naputukset
var _salpa_kulma := 0.0
var _lyo := -1.0
var _pumppu := -1.0
var _tippunut := false
var _karki := Vector2(0.0, 0.17)  # nokan kärki luukun kehyksessä (x pelaajan vasen +)
var _x := 0.0  # heilunta -1..1
var _v := 0.0
var _nykays := 0.0  # käden veto näkyviin
var _vihje := 0.0  # viimeisin nykäisy: + oikeaan aikaan, - väärään
var _nosto := 0.0
var _vaihe_t := 0.0
var _esiin := 0.0  # työkalu nousee näkyviin vaiheen alussa
var _loppu := -1.0
var _joutilas := 0.0
var _sanottu := {}
var _silma0 := Vector3.ZERO
var _katse_t := 0.0  # katse kääntyy uuteen kohteeseen vaiheen alussa
var _alku_katse := Vector2.ZERO
var _vasara: Node3D
var _kannu: Node3D
var _otteet := {}
var _noki: CPUParticles3D
var _tippa: MeshInstance3D
var _valumat: Array[Node3D] = []
var _polkky: Node3D
var _mittari: Control


func _init() -> void:
	lines = RIVIT
	huojunta = 0.3
	tuuli = false
	yaw_limit = 0.6
	pitch_min = -0.8
	pitch_max = 0.75
	eye = Vector3(0, POLKYN_KANSI + 1.62, -0.6)
	watcher_spots = {"santtu": Vector3(-1.9, 0, -1.3)}
	watch_at = Vector3(0, 0, -0.3)
	help_text = _ohje("naputa salpaa")


func _ohje(t: String) -> String:
	return "%s %s   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"), t, Lopetus.cap()]


func _setup_watchers() -> void:
	for who: String in watcher_spots:
		var p: Vector3 = watcher_spots[who]
		watcher_spots[who] = Vector3(p.x, ground_y(Vector2(p.x, p.z)), p.z)
	super()


func _peli_kesken() -> bool:
	return _loppu < 0.0


func _start() -> void:
	huojunta += drunk * 0.6
	# Takaseinä on usein varjossa räystään alla: heikko täytevalo, jotta salpa ja saranat erottuvat.
	var valo := OmniLight3D.new()
	valo.position = Vector3(0.45, POLKYN_KANSI + 1.75, -1.0)
	valo.light_color = Color(1.0, 0.95, 0.86)
	valo.light_energy = 0.7
	valo.omni_range = 2.6
	valo.omni_attenuation = 0.8
	valo.light_specular = 0.2
	add_child(valo)
	_set_crosshair(false)  # tähdätään vain öljykannulla
	_omat = OmaKadet.new(self)
	_omat.kaanto = 0.8
	_vasara = Tyokalut.vasara()
	add_child(_vasara)
	_kannu = Tyokalut.oljykannu()
	add_child(_kannu)
	_kannu.visible = false
	_otteet = {
		"vasara": _omat.ote("_r", VASARAN_KAHVA_R, Vector3(0, VASARAN_OTE_Y, 0), VASARA_OTE[0], VASARA_OTE[1]),
		"kannu": _omat.ote("_r", Tyokalut.KANNU_R, Vector3(0, Tyokalut.KANNU_OTE, 0), KANNU_OTE[0], KANNU_OTE[1], 0.0),
		"vedin": _omat.ote("_r", Saunaovi.VEDIN_R, Vector3.ZERO, VEDIN_OTE[0], VEDIN_OTE[1]),
		"keppi": _omat.ote("_l", 0.0095, Vector3(0, KEPIN_OTE_Y, 0), KEPPI_OTE[0], KEPPI_OTE[1]),
	}
	_rakenna_polkky()
	_noki = _nokipilvi()
	var ambra := StandardMaterial3D.new()
	ambra.albedo_color = Color(0.45, 0.27, 0.06)
	ambra.roughness = 0.08
	_tippa = B.mesh(self, B.sphere(0.0032, 10), Vector3.ZERO, Color.WHITE)
	_tippa.material_override = ambra
	_tippa.visible = false
	for i in 2:
		var v := B.mesh(raot.luukku, B.capsule(0.0032, 0.1), Vector3.ZERO, Color.WHITE)
		v.material_override = ambra
		v.visible = false
		_valumat.append(v)
	_tee_mittari()
	_uusi_vaihe(SALPA)
	_katse_t = 1.0
	var a := _aim_to(_kohde())
	_yaw = a.x
	_pitch = a.y
	_silma0 = eye
	_say_kind("start")


## Halkaisupölkky, jolla pelaaja seisoo: kaarna kyljessä, vuosirenkaat ja kirveen jäljet kannessa.
func _rakenna_polkky() -> void:
	var maa := ground_y(Vector2(0, -0.66))
	var kork := maxf(POLKYN_KANSI - maa, 0.12)
	_polkky = Node3D.new()
	_polkky.position = Vector3(0, POLKYN_KANSI, -0.68)
	add_child(_polkky)
	var kaarna := B.mesh(_polkky, B.cyl(0.19, 0.205, kork + 0.06, 28), Vector3(0, -(kork + 0.06) / 2.0 - 0.002, 0), Color.WHITE)
	kaarna.material_override = Saunaovi.puu(Color(0.27, 0.21, 0.16), 3.0, Vector3.UP, 0.95)
	B.mesh(_polkky, B.cyl(0.178, 0.178, 0.004, 28), Vector3(0, -0.002, 0), Color(0.66, 0.53, 0.36))
	for i in 6:
		var r := 0.025 + i * 0.026
		var rengas := TorusMesh.new()
		rengas.inner_radius = r - 0.0012
		rengas.outer_radius = r + 0.0012
		rengas.rings = 28
		rengas.ring_segments = 4
		B.mesh(_polkky, rengas, Vector3(0.012, 0.0, 0.008), Color(0.5, 0.37, 0.23)).scale.y = 0.3
	for i in 5:
		B.mesh(_polkky, B.boxm(Vector3(0.11, 0.0015, 0.003)), Vector3(0.05 * sin(i * 2.4), 0.0004, 0.07 * cos(i * 1.7)), Color(0.28, 0.2, 0.13), Vector3(0, i * 47.0, 0))


## Nokea ja ruostetta luukun raoista.
func _nokipilvi() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = Vector3(0, LUUKUN_Y - 0.1, -0.05)
	p.amount = 46
	p.lifetime = 1.5
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.28, 0.16, 0.01)
	p.direction = Vector3(0, -0.2, -1)
	p.spread = 40.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35
	p.gravity = Vector3(0, -0.5, 0)
	p.damping_min = 0.2
	p.damping_max = 0.6
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.5
	var hiutale := BoxMesh.new()
	hiutale.size = Vector3(0.006, 0.0015, 0.005)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.035, 0.03, 0.028)
	m.roughness = 1.0
	hiutale.material = m
	p.mesh = hiutale
	p.angular_velocity_max = 300.0
	p.particle_flag_rotate_y = true
	add_child(p)
	return p


func _tuprauta(maara: float) -> void:
	_noki.amount = maxi(6, int(90.0 * maara))
	_noki.initial_velocity_max = lerpf(0.2, 0.9, maara)
	_noki.restart()
	_noki.emitting = true


# --- Paikat -----------------------------------------------------------------------------------------------------------

## Luukun kehyksen (ulos +Z, oikea +X) piste pelin kehyksessä.
func _k(p: Vector3) -> Vector3:
	return Vector3(-p.x, LUUKUN_Y + p.y, -p.z)


## Luukkuun kiinnitetty piste pelin kehyksessä, kun luukku on kulmassa a.
func _luukulla(p: Vector3, a: float) -> Vector3:
	return _k(Saunaovi.LUUKUN_TAPPI + Basis(Vector3.RIGHT, -a) * p)


func _tappi(i: int) -> Vector3:
	return _k(Saunaovi.LUUKUN_TAPPI + Vector3(Saunaovi.SARANA_X * (-1.0 if i == 0 else 1.0), 0, 0))


## Mitä vaiheessa katsotaan.
func _kohde() -> Vector3:
	match vaihe:
		SALPA:
			return _k(Saunaovi.NAPPULA + Vector3(0, 0.05, 0))
		OLJY:
			return _tappi(0) + Vector3(0, -0.03, 0)
		NYKI:
			return _k(Vector3(0, 0.0, 0.03))
	return _k(Vector3(-0.03, 0.02, 0.1))


func _perussilma() -> Vector3:
	var y := POLKYN_KANSI + 1.62
	match vaihe:
		SALPA:
			return Vector3(-0.03, y - 0.11, -0.56)  # polvet hieman koukussa
		OLJY:
			return Vector3(0.1, y - 0.04, -0.6)
		NYKI:
			return Vector3(0.0, y - 0.05, -0.56 - 0.02 * _nykays - 0.4 * auki)
	return Vector3(0.0, y - 0.04, -0.7)


func _silma_nyt() -> Vector3:
	var s := _perussilma()
	if vaihe == OLJY:
		# Sama paikka koko vaiheen: siitä yltää kumpaankin tappiin. Jos silmä seuraisi kannua, tähtäys karkaisi (silmä siirtää
		# kannua ja kannu silmää), ja pieni hiiren liike veisi nokan luukun laidasta laitaan.
		for i in 2:
			var t := _tappi(i)
			s = _omat.nojaa(s, 0.1, {"_r": [_otteet.kannu, kannun_paikka(Vector2(t.x, t.y - LUUKUN_Y))]})
	else:
		s = _omat.nojaa(s, 0.1, _kasissa())
	s.z = minf(s.z, -0.5 if vaihe >= KEPPI else -0.4)  # pää ei seinään eikä nousevaan luukkuun
	return s


func _uusi_vaihe(v: int) -> void:
	vaihe = v
	_set_crosshair(v == OLJY)
	_vaihe_t = 0.0
	_esiin = 0.0
	_katse_t = 0.0
	_alku_katse = Vector2(_yaw, _pitch)
	match v:
		OLJY:
			set_help(_ohje("pohjassa: pumppaa öljyä"))
			_karki = Vector2(0.12, 0.13)
			_say_kind("oljy")
		NYKI:
			set_help(_ohje("nykäise, kun luukku tulee kohti"))
			_say_kind("nyki")
		KEPPI:
			set_help(_ohje("pohjassa: nosta luukku kepillä"))


# --- Toiminnot --------------------------------------------------------------------------------------------------------

func _painettu() -> bool:
	return pohjassa or (not has_meta("testi") and (Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))


func _action() -> void:
	if _loppu > 1.5:
		_quit()
	elif vaihe == SALPA and _lyo < 0.0 and _esiin > 0.9 and _salpa < 3:
		_lyo = 0.0
		_joutilas = 0.0
	elif vaihe == NYKI and _esiin > 0.9:
		_nykaise()


## Nykäisy vetimestä: vaikutus riippuu heilunnan vaiheesta. Paras hetki on, kun luukku lähtee tulemaan kohti.
func _nykaise() -> void:
	_joutilas = 0.0
	var w := TAU / HEILAHDUS
	var laajuus := Vector2(_x, _v / w).length()
	var osuma := 1.0 if laajuus < 0.12 else cos(atan2(_x, _v / w))
	_nykays = 1.0
	if osuma > 0.25:
		_v += w * lerpf(0.2, 0.45, osuma)
		irti += NYKAISYT * osuma * (0.45 + 0.55 * clampf(laajuus, 0.0, 1.0))
		_vihje = 1.0
		Sfx.play("pedal_creak", lerpf(-14.0, -7.0, irti), lerpf(0.55, 0.75, irti) * randf_range(0.95, 1.05))
		if laajuus > 0.45:
			_tuprauta(0.1 + 0.2 * irti)
	else:
		_v *= 0.35
		_x *= 0.75
		irti = maxf(0.0, irti - 0.02)
		hutit += 1
		_vihje = -1.0
		_shake = 0.25
		Sfx.play("koputus", -12.0, 0.7)
		_kerran("tahti", 7.0)
	if irti >= 1.0:
		_aukeaa()


func _aukeaa() -> void:
	irti = 1.0
	Sfx.play("door", -4.0, 0.8)
	Sfx.play("narina", -8.0, 1.1)
	_tuprauta(1.0)
	_shake = 0.5
	_uusi_vaihe(KEPPI)
	_say_kind("auki")


func _kerran(laji: String, vali: float) -> void:
	_joutilas = 0.0
	if _t < float(_sanottu.get(laji, -1.0)):
		return
	_sanottu[laji] = _t + vali
	_say_kind(laji)


# --- Kulku ------------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_vaihe_t += delta
	_esiin = move_toward(_esiin, 1.0, delta * 2.4)
	if _katse_t < 1.0:  # vaiheen alussa katse kääntyy uuteen kohteeseen
		_katse_t = minf(1.0, _katse_t + delta * 2.0)
		var a := _aim_to(_kohde())
		var e := smoothstep(0.0, 1.0, _katse_t)
		_yaw = clampf(lerpf(_alku_katse.x, a.x, e), -yaw_limit, yaw_limit)
		_pitch = clampf(lerpf(_alku_katse.y, a.y, e), pitch_min, pitch_max)
	_nykays = move_toward(_nykays, 0.0, delta * 4.0)
	_vihje = move_toward(_vihje, 0.0, delta * 1.6)
	match vaihe:
		SALPA:
			_naputa(delta)
		OLJY:
			_oljya(delta)
		NYKI:
			_heilu(delta)
		KEPPI:
			_nosta(delta)
	raot.luukku.rotation = Vector3(-auki, 0, 0)
	raot.nappula.rotation = Vector3(0, 0, _salpa_kulma)
	_silma0 = _silma0.lerp(_silma_nyt(), 1.0 - exp(-delta * 7.0))
	eye = _silma0
	_kadet_paikoilleen()
	_tilanne(delta)


func _naputa(delta: float) -> void:
	var kohti: float = SALPA_KULMAT[_salpa]
	_salpa_kulma = lerpf(_salpa_kulma, kohti, 1.0 - exp(-delta * 26.0))
	if _lyo < 0.0:
		if _salpa >= 3 and _vaihe_t > 0.5:
			_uusi_vaihe(OLJY)
		return
	var ennen := _lyo
	_lyo += delta / LYONTI
	if ennen < 0.6 and _lyo >= 0.6:
		_salpa += 1
		_shake = 0.15
		_tuprauta(0.06)
		Sfx.play("koputus", -5.0, [1.0, 1.05, 1.2][_salpa - 1])
		if _salpa == 3:
			_vaihe_t = 0.0
			Sfx.play("oksa", -16.0, 1.4)
	if _lyo >= 1.0:
		_lyo = -1.0


func _oljya(delta: float) -> void:
	# Nokan kärki seuraa tähtäintä saranoiden tasossa.
	var o := _cam.transform.origin
	var d := -_cam.transform.basis.z
	if d.z > 0.05:
		var q := o + d * ((-0.044 - o.z) / d.z)
		var kohti := Vector2(clampf(q.x, -0.29, 0.29), clampf(q.y - LUUKUN_Y, 0.1, 0.2))
		_karki = _karki.lerp(kohti, 1.0 - exp(-delta * 16.0))
	if _pumppu < 0.0 and _painettu() and _esiin > 0.9:
		_pumppu = 0.0
		_tippunut = false
		_joutilas = 0.0
		Sfx.play("pedal_squeak", -24.0, 1.5)
	if _pumppu >= 0.0:
		_pumppu += delta / PUMPPU
		if _pumppu > 0.45 and not _tippunut:
			_tippunut = true
			_tiputa()
		if _pumppu >= 1.0:
			_pumppu = -1.0
	for i in 2:
		var osuus := clampf(float(oljy[i]) / TIPPOJA, 0.0, 1.0)
		var m: StandardMaterial3D = raot.ruoste[i]
		var nyt: float = m.get_meta("ruoste", 1.0)
		nyt = move_toward(nyt, lerpf(1.0, 0.3, osuus), delta * 0.5)
		m.set_meta("ruoste", nyt)
		Saunaovi.aseta_ruoste(m, nyt)
		m.roughness = lerpf(m.roughness, 0.42, osuus)
		# Öljy valuu silmästä saranan lehteä pitkin.
		var pit := 0.03 * float(oljy[i])
		var v := _valumat[i]
		var ed: float = v.get_meta("pit", 0.0)
		ed = move_toward(ed, pit, delta * 0.05)
		v.set_meta("pit", ed)
		v.visible = ed > 0.004
		v.scale = Vector3(1.0, maxf(ed, 0.007) / 0.1, 0.3)
		v.position = Vector3(Saunaovi.SARANA_X * (-1.0 if i == 0 else 1.0) + 0.004, -0.009 - ed / 2.0, 0.0085)
	if oljy[0] >= TIPPOJA and oljy[1] >= TIPPOJA and _pumppu < 0.0:
		_uusi_vaihe(NYKI)


func _tiputa() -> void:
	var karki := Vector3(_karki.x, LUUKUN_Y + _karki.y, -0.044)
	_tippa.visible = true
	_tippa.position = karki
	var tw := create_tween()
	for i in 2:
		var t := _tappi(i)
		if Vector2(t.x, t.y).distance_to(Vector2(karki.x, karki.y)) < OSUU:
			tw.tween_property(_tippa, "position", t + Vector3(0, 0, -0.009), 0.07)
			tw.tween_callback(func() -> void: _tippa.visible = false)
			oljy[i] += 1
			Sfx.play("kilahdus", -30.0, 1.7)
			if oljy[i] == TIPPOJA:
				Sfx.palaute("mittari_ylos", -6.0)
			return
	hukka += 1
	tw.tween_property(_tippa, "position", karki + Vector3(0, -0.5, 0.0), 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: _tippa.visible = false)
	if hukka >= 2:
		_kerran("ohi", 7.0)


## Luukku heiluu jumin varassa omaa tahtiaan: x = -1 kiinni, 1 = niin auki kuin jumi antaa.
func _heilu(delta: float) -> void:
	var w := TAU / HEILAHDUS
	var n := 4
	for k in n:
		var h := delta / n
		_v += (-w * w * _x - 0.24 * w * _v) * h
		_x += _v * h
		if absf(_x) > 1.0:
			_x = signf(_x)
			if _x < 0.0 and _v < -w * 0.5:
				Sfx.play("koputus", -18.0, 0.8)
			_v *= -0.2
	auki = lerpf(0.004, 0.075, irti) * (1.0 + _x) * clampf(Vector2(_x, _v / w).length() * 2.0, 0.0, 1.0)


## Nosto kepillä: kepin jalka kulkee pelaajan edestä vesilaudalle, ja kepin pää työntää luukkua ylös.
func _nosta(delta: float) -> void:
	if _vaihe_t < 0.55:  # luukku lehahtaa auki
		var u := _vaihe_t / 0.55
		auki = lerpf(0.14, KEPPI_ALKU, 1.0 - pow(1.0 - u, 3.0)) + 0.05 * sin(u * PI * 2.0) * (1.0 - u)
		return
	if _vaihe_t < 1.3:
		auki = KEPPI_ALKU
		if _vaihe_t - delta < 0.56:
			_kerran("keppi", 9999.0)
		return
	var ennen := _nosto
	_nosto = clampf(_nosto + (delta / NOSTO if _painettu() else -delta / NOSTO * 0.6), 0.0, 1.0)
	if _painettu():
		_joutilas = 0.0
	if floori(_nosto * 5.0) != floori(ennen * 5.0) and _nosto > ennen:
		Sfx.play("narina", -20.0, 1.25)
	auki = _noston_kulma(_nosto)
	if _nosto >= 1.0:
		_valmistui()


const KEPPI_ALKU := 0.62
const KEPIN_OTE_Y := -0.06  # vasen käsi kepin alapuoliskolla


func _noston_kulma(u: float) -> float:
	if u < 0.82:
		return lerpf(KEPPI_ALKU, 1.4, smoothstep(0.0, 0.82, u))
	return lerpf(1.4, Saunaovi.LUUKKU_AUKI, smoothstep(0.86, 1.0, u))


## Kepin asento (luukun kehys) noston vaiheessa u: yläpää luukun alapinnassa pienan vieressä, jalka edestä vesilaudalle.
func _kepin_asento(u: float) -> Transform3D:
	var paa := Saunaovi.kepin_ylapaa()
	var d := (paa - Saunaovi.LUUKUN_TAPPI)
	var luukussa := Basis(Vector3.RIGHT, Saunaovi.LUUKKU_AUKI) * d
	var yla := Saunaovi.LUUKUN_TAPPI + Basis(Vector3.RIGHT, -_noston_kulma(u)) * luukussa
	var z := lerpf(0.27, Saunaovi.KEPIN_ALA.z, smoothstep(0.1, 0.86, u))
	var l := Saunaovi.KEPPI_PITUUS
	var y := yla.y - sqrt(maxf(l * l - (yla.z - z) * (yla.z - z), 0.0001))
	var ala := Vector3(Saunaovi.KEPPI_X, y, z)
	var ylos := (yla - ala).normalized()
	var x := ylos.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, ylos, x.cross(ylos)), (ala + yla) / 2.0)


# --- Kädet ------------------------------------------------------------------------------------------------------------

## Vasara: kasvo (+X) salvan reunaan vasemmalle, varsi alas ja ulos seinästä. isku 0 = irti, 1 = kiinni salvassa.
func vasaran_paikka(isku: float) -> Transform3D:
	var a: float = SALPA_KULMAT[mini(_salpa, 2)] if _lyo < 0.6 else SALPA_KULMAT[_salpa - 1]
	var r := Vector2(0.014, 0.043).rotated(a)
	var osuma := _k(Saunaovi.NAPPULA + Vector3(r.x + 0.001, r.y, 0.013))
	var heilu := (1.0 - isku) * 0.36  # vartta käännetään ranteesta oikealle
	var varsi := Basis(Vector3.BACK, heilu) * Basis(Vector3.RIGHT, 0.34) * Basis(Vector3.BACK, 0.06)
	# Pelin +X on vasen: vasaran kasvo +X osoittaa valmiiksi vasemmalle.
	var kasi := osuma - Basis(Vector3.RIGHT, 0.34) * Basis(Vector3.BACK, 0.06) * (Tyokalut.VASARA_PINTA - Vector3(0, VASARAN_OTE_Y, 0))
	return Transform3D(varsi, kasi - varsi * Vector3(0, VASARAN_OTE_Y, 0))


func kannun_paikka(kohta := _karki) -> Transform3D:
	var painallus := sin(clampf(_pumppu, 0.0, 1.0) * PI) if _pumppu >= 0.0 else 0.0
	var b := Basis(Vector3.UP, PI + kohta.x * 0.5) * Basis(Vector3.RIGHT, -0.1 - 0.03 * painallus)
	var karki := Vector3(kohta.x, LUUKUN_Y + kohta.y, -0.044 - 0.004)
	return Transform3D(b, karki - b * Tyokalut.KANNU_KARKI)


## Vetimen tappi otteelle: +Y ylös (peukalo), kallistuu luukun mukana.
func vetimen_paikka() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, auki) * Basis(Vector3.UP, PI), _luukulla(Saunaovi.RAPPANAN_VEDIN, auki))


## Mitä kädet pitävät nyt: {"_l"/"_r": [ote, työkalun asento]}.
func _kasissa() -> Dictionary:
	var kadet := {}
	var e := smoothstep(0.0, 1.0, _esiin)
	var alhaalla := Vector3(-0.1, -0.55, -0.15) * (1.0 - e)
	_vasara.visible = vaihe == SALPA
	_kannu.visible = vaihe == OLJY
	match vaihe:
		SALPA:
			var isku := 0.0
			if _lyo >= 0.0:
				isku = -0.35 * sin(clampf(_lyo / 0.42, 0.0, 1.0) * PI) if _lyo < 0.42 else (smoothstep(0.42, 0.6, _lyo) if _lyo < 0.6 else 1.0 - smoothstep(0.66, 1.0, _lyo))
			var t := vasaran_paikka(isku)
			if _salpa >= 3 and _lyo < 0.0:
				alhaalla = Vector3(-0.1, -0.55, -0.15) * smoothstep(0.1, 0.5, _vaihe_t)
			t.origin += alhaalla
			kadet["_r"] = [_otteet.vasara, t]
		OLJY:
			var t := kannun_paikka()
			t.origin += alhaalla
			kadet["_r"] = [_otteet.kannu, t]
		NYKI:
			var t := vetimen_paikka()
			t.origin += alhaalla
			kadet["_r"] = [_otteet.vedin, t]
		KEPPI, VALMIS:
			_kepin_kadet(kadet)
	return kadet


func _kadet_paikoilleen() -> void:
	var kadet := _kasissa()
	_omat.paivita(0.1, kadet)
	if vaihe == SALPA:
		_vasara.transform = _omat.kadessa("_r")
	elif vaihe == OLJY:
		_kannu.transform = _omat.kadessa("_r")


func _kepin_kadet(kadet: Dictionary) -> void:
	var keppi: Node3D = raot.keppi
	var kehys: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3(0, LUUKUN_Y, 0))
	if vaihe == VALMIS:
		Saunaovi.aseta_keppi(raot, true)
		return
	var irrota := smoothstep(0.1, 0.3, _nosto)
	if irrota < 1.0:
		var t := vetimen_paikka()
		t.origin += Vector3(-0.12, -0.35, -0.25) * irrota
		kadet["_r"] = [_otteet.vedin, t]
	# Vasen käsi hakee kepin naulasta ja tuo sen luukun alle.
	var naula := Saunaovi.kepin_paikka(false)
	var tyo := _kepin_asento(_nosto)
	if _vaihe_t < 0.75:
		var u := smoothstep(0.2, 0.75, _vaihe_t)
		var t := kehys * naula
		t.origin += Vector3(0.05, -0.4, -0.3) * (1.0 - u)
		kadet["_l"] = [_otteet.keppi, t]
		return
	var v := smoothstep(0.75, 1.3, _vaihe_t)
	var q := naula.basis.get_rotation_quaternion().slerp(tyo.basis.get_rotation_quaternion(), v)
	var p := naula.origin.lerp(tyo.origin, v) + Vector3(0, 0, 0.13 * sin(v * PI))
	keppi.transform = Transform3D(Basis(q), p)
	kadet["_l"] = [_otteet.keppi, kehys * keppi.transform]


# --- Tilanne ja mittari -----------------------------------------------------------------------------------------------

func _tilanne(delta: float) -> void:
	if _loppu >= 0.0:
		_loppu += delta
		if _loppu > 6.0:
			_quit()
		return
	_joutilas += delta
	if _joutilas > 14.0:
		_joutilas = 0.0
		_say_kind("idle")
	match vaihe:
		SALPA:
			_task.text = "Naputa salpa auki"
		OLJY:
			_task.text = "Öljyä saranatapit %d / 2" % [int(oljy[0] >= TIPPOJA) + int(oljy[1] >= TIPPOJA)]
		NYKI:
			_task.text = "Nyi luukku irti %d %%" % floori(irti * 100.0)
		KEPPI:
			_task.text = "Nosta luukku ja jätä keppi tueksi"
	_mittari.visible = vaihe == OLJY or vaihe == NYKI
	_mittari.queue_redraw()


func _valmistui() -> void:
	vaihe = VALMIS
	auki = Saunaovi.LUUKKU_AUKI
	_loppu = 0.0
	_task.text = "Räppänä aukeaa!"
	_mittari.visible = false
	_set_crosshair(false)
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen"))
	Sfx.play("koputus", -4.0, 0.9)
	Sfx.palaute("onnistuminen")
	_say_kind("done")
	valmis.emit()


func _tee_mittari() -> void:
	_mittari = Control.new()
	_mittari.anchor_left = 0.5
	_mittari.anchor_right = 0.5
	_mittari.offset_left = -170
	_mittari.offset_right = 170
	_mittari.offset_top = 96
	_mittari.offset_bottom = 150
	_layer.add_child(_mittari)
	_mittari.draw.connect(func() -> void:
		if vaihe == OLJY:
			_piirra_oljy()
		else:
			_piirra_heilunta())


func _tausta(koko: Vector2, reuna := Color(0.75, 0.62, 0.42, 0.55)) -> void:
	var t := StyleBoxFlat.new()
	t.bg_color = Color(0.1, 0.08, 0.07, 0.78)
	t.set_corner_radius_all(8)
	t.set_border_width_all(2)
	t.border_color = reuna
	_mittari.draw_style_box(t, Rect2(Vector2.ZERO, koko))


## Kaksi saranaa: tapin ympäri täyttyvä öljy.
func _piirra_oljy() -> void:
	_tausta(Vector2(340, 54))
	for i in 2:
		var c := Vector2(92.0 + i * 156.0, 27.0)
		_mittari.draw_rect(Rect2(c + Vector2(-9, -20), Vector2(18, 40)), Color(0.33, 0.17, 0.09))
		_mittari.draw_rect(Rect2(c + Vector2(-9, -20), Vector2(4, 40)), Color(0.47, 0.25, 0.13))
		for k in TIPPOJA:
			var p := c + Vector2(30.0 + (k % 2) * 20.0, -9.0 + floorf(k / 2.0) * 20.0)
			var taynna: bool = int(oljy[i]) > k
			var vari := Color(0.95, 0.66, 0.15) if taynna else Color(0.32, 0.27, 0.2)
			_mittari.draw_circle(p + Vector2(0, 2), 6.0, vari)
			_mittari.draw_colored_polygon(PackedVector2Array([p + Vector2(-5.2, -0.6), p + Vector2(0, -10), p + Vector2(5.2, -0.6)]), vari)
			if taynna:
				_mittari.draw_circle(p + Vector2(-2, 1), 1.8, Color(1, 0.92, 0.66))


## Heilunta: osoitin kulkee kiinni-auki, ja nykäisyn hetki syttyy, kun luukku lähtee tulemaan kohti.
func _piirra_heilunta() -> void:
	var reuna := Color(0.75, 0.62, 0.42, 0.55)
	if _vihje > 0.0:
		reuna = reuna.lerp(Color(0.45, 0.9, 0.35), _vihje)
	elif _vihje < 0.0:
		reuna = reuna.lerp(Color(0.95, 0.3, 0.2), -_vihje)
	_tausta(Vector2(340, 54), reuna)
	var x0 := 26.0
	var x1 := 314.0
	var keski := (x0 + x1) / 2.0
	var w := TAU / HEILAHDUS
	var laajuus := Vector2(_x, _v / w).length()
	var nyt := laajuus < 0.12 or cos(atan2(_x, _v / w)) > 0.6
	_mittari.draw_rect(Rect2(x0, 14, x1 - x0, 14), Color(0.24, 0.2, 0.16))
	_mittari.draw_rect(Rect2(keski - 62, 14, 124, 14), Color(0.42, 0.82, 0.32) if nyt else Color(0.24, 0.42, 0.2))
	var px := lerpf(x0, x1, (_x + 1.0) / 2.0)
	_mittari.draw_rect(Rect2(px - 4, 8, 8, 26), Color(0.98, 0.94, 0.84))
	_mittari.draw_rect(Rect2(px - 4, 8, 8, 26), Color(0.15, 0.1, 0.06), false, 1.5)
	_mittari.draw_rect(Rect2(x0, 40, x1 - x0, 6), Color(0.24, 0.2, 0.16))
	_mittari.draw_rect(Rect2(x0, 40, (x1 - x0) * clampf(irti, 0.0, 1.0), 6), Color(0.95, 0.66, 0.15))


func _cleanup() -> void:
	if vaihe != VALMIS:  # kesken jäänyt: luukku takaisin kiinni, työ alkaa seuraavalla kerralla alusta
		Saunaovi.aseta_rappana(raot, 0.0, false, false)
		for i in 2:
			Saunaovi.aseta_ruoste(raot.ruoste[i], 1.0)
			(raot.ruoste[i] as StandardMaterial3D).remove_meta("ruoste")
	for v in _valumat:
		v.queue_free()
