extends "res://scripts/kota_minigame.gd"
## PA-laitteiden kytkentä Santun mökin tuvassa (mokki_interior.gd) pelaajan silmin: samat keikkakamat, jotka tuvassa näkyvät muutenkin.
## Signaalitie: Santun Walkmanin (tunnari kasetilla) kuulokelähtö mikserin kanavaan 2 (LINE), MAIN L/R päätteen tuloihin A/B,
## Speakon-lähdöt kaiuttimiin ja virrat jatkojohdosta. Virrat päälle oikeassa järjestyksessä: mikseri ensin, pääte viimeisenä (muuten
## kaiuttimet paukahtavat). Lopuksi kanavan 2 liuku ja MASTER nostetaan niin, että taso pysyy vihreällä. Mikrofonin kanava auki =
## kierto (kiljunta). Kolme mokaa ja Santtu ottaa homman pois käsistä.
## Kulku: neljä asemaa (ASEMAT: vasen kaiutin, pääte ja jatkojohto, mikseri, oikea kaiutin), joiden välillä siirrytään sivuttaisnäppäimillä tai
## klikkaamalla kauempana olevaa laitetta. Liitin klikataan tähtäimellä: ensimmäinen pää kiinni, toinen jää käteen ja johto kulkee mukana
## (pa_johto.gd). Kaiutin käännetään jalustalla ympäri, kun pelaaja tulee sen luo: liitin on takaseinässä.
## Musiikin taso välitetään level-signaalilla kaiuttimille (mokki_interior.gd set_pa_level), joten tunnari alkaa soida jo säätövaiheessa.
## Solmu on tuvan (tupa) lapsi origossa: pelin koordinaatit = tuvan koordinaatit. Johdot jäävät tupaan pelin jälkeen (tupa.pa_johdot).

const Kamat := preload("res://scripts/keikkakamat.gd")
const Johto := preload("res://scripts/pa_johto.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Mokki := preload("res://scripts/mokki.gd")

signal level(v: float)  # 0 = hiljaa, 1 = täysillä (kaiuttimien voimakkuus)
signal huuto(nimi: String, rivi: String)

const MAX_STRIKES := 3
const WIN_HOLD := 2.0
const GREEN := Vector2(0.5, 0.82)  # tason vihreä alue
const CLIP := 0.9
const FOV := 46.0
const TYPE_NAMES := {"xlr": "XLR", "jakki": "jakki", "speakon": "Speakon", "virta": "virtapistoke"}

## Asemat vasemmalta oikealle (katse +Z, joten vasen = +X). silma, katse (lähtösuunta), kumarrus (oma vartalo), solmu = mistä kädessä oleva johto
## nousee (pa_johto.gd SOLMUT).
const ASEMAT := [
	{"nimi": "VASEN KAIUTIN", "laitteet": ["spk_l"], "silma": Vector3(0.22, 1.5, 2.36), "katse": Vector3(0.24, 1.4, 3.0), "solmu": "k_kaiv"},
	{"nimi": "PÄÄTE JA JATKOJOHTO", "laitteet": ["amp", "jj"], "silma": Vector3(-0.98, 0.78, 1.5), "katse": Vector3(-0.96, 0.26, 2.17), "solmu": "välissä"},
	{"nimi": "MIKSERI JA WALKMAN", "laitteet": ["mix", "puh"], "silma": Vector3(-1.78, 1.37, 1.06), "katse": Vector3(-1.8, 0.86, 1.57), "solmu": "k_mix"},
	{"nimi": "OIKEA KAIUTIN", "laitteet": ["spk_r"], "silma": Vector3(-4.93, 1.5, 2.36), "katse": Vector3(-4.91, 1.4, 3.0), "solmu": "k_kaio"},
]
const MATKAT := [  # asemien väliset kulkupisteet: [i, i+1]
	[Vector3(-0.25, 1.35, 1.75)],
	[Vector3(-1.12, 1.3, 0.92)],  # pöydän kulman ulkopuolelta: kannettu pistoke ei osu kanteen
	[Vector3(-2.4, 1.52, 0.42), Vector3(-4.3, 1.55, 0.42), Vector3(-5.12, 1.54, 1.25)],
]
const LAITTEET := {"mix": ["Mikseri", Vector3(0, 0.08, 0), 0.24], "puh": ["Walkman", Vector3(0, 0.03, 0), 0.08], "amp": ["Pääte", Vector3(0, 0.25, 0.1), 0.26],
	"jj": ["Jatkojohto", Vector3(0, 0.03, 0), 0.13], "spk_l": ["Vasen kaiutin", Vector3(0, 1.5, 0), 0.34], "spk_r": ["Oikea kaiutin", Vector3(0, 1.5, 0), 0.34]}
const SOHVA := Vector3(-0.52, 0.54, 3.12)  # Santun istuin (mm_radio_game.gd SEAT), etupuoli -Z
const LOPPU_SILMA := Vector3(-1.5, 1.62, -0.35)
const LOPPU_KATSE := Vector3(-1.75, 1.0, 2.9)

const TAHTAYS := 0.046  # rad: liittimen osuma-alue tähtäimestä
const PISTO := 0.075  # pistokkeen etäisyys portista ennen työntöä (m)

const HUUDOT := {
	"start": [["santtu", "Kamat on siinä. Mää en muista enää mikä menee mihinkin."], ["santtu", "Keikkakamat! Kytke ne, niin laitetaan tunnari soimaan."],
		["", "Lapussa on kaavio, jos siitä saa selvää."]],
	"vihje_mix": [["", "Walkman menee kakkoskanavaan, siihen jakkiin."], ["santtu", "Nauha kakkoseen. Siinä lukee teipissäkin NAUHA."]],
	"vihje_main": [["", "MAIN-lähdöistä päätteelle, vasen aahan ja oikea beehen."], ["santtu", "Siniset johdot mikseristä päätteen tuloihin."]],
	"vihje_spk": [["", "Oranssit kaiuttimiin! Liitin on takana."], ["santtu", "Käännä kaiutin ympäri, se pyörii siinä tolpassa."]],
	"vihje_virta": [["", "Virtaa se tarttee! Jatkojohdossa on tilaa."], ["santtu", "Kaksi mustaa johtoa: mikseri ja pääte seinään."]],
	"vihje_paalle": [["", "Mikseri ensin päälle, pääte vasta sitte!"], ["santtu", "Muista järjestys: mikseri eka, pääte vika."]],
	"vihje_taso": [["", "Nosta kakkosta ja MASTERia!"], ["santtu", "Liuku kaks ja punanen MASTER ylös, vihreelle asti."]],
	"vaara": [["", "Ei se siihen mee, eri reikä!"], ["santtu", "Älä väkisin! Kato mimmonen pistoke siinä on."]],
	"kiinni": [["", "Noin!"], ["santtu", "Klik. Justiin noin."], ["", "Hyvä, yks kerrallaan."]],
	"pop": [["santtu", "PAM! Pääte päälle vasta viimeisenä, pois ensimmäisenä!"], ["", "Auts, kaiuttimet paukahti! Pääte viimeisenä päälle!"]],
	"hot": [["", "Ei johtoja irrotella, kun pääte on päällä ja tasot ylhäällä!"]],
	"feedback": [["", "KIERTO! Mikin kanava alas, se kiljuu kaiuttimiin!"], ["santtu", "Mikki kiertää! Ykkönen alas!"]],
	"clip": [["", "Rätisee! Liian kovaa, MASTER alemmas."], ["santtu", "Punasella rätisee. Vihreälle!"]],
	"almost": [["", "Kuuluu! Nyt taso vihreälle ja pidä siinä."], ["santtu", "Soi! Säädä vielä taso kohdalleen."]],
	"swap": [["", "Stereo on ristissä, mutta ei se tanssilattialla haittaa."]],
	"win": [["santtu", "Nyt soi! Tää on se Normipäivän tunnari!"], ["", "Kuuluu Vaalaan asti! Hyvä!"]],
	"lose": [["santtu", "Anna ku mää... ei, antaa olla. Ei tänään enää keikkaa."], ["", "Jätä ne johdot nyt rauhaan."]],
}

const KERRONTA := {
	"start": "Santun keikkakamat. Lapussa on kytkentäkaavio.", "pop": "PAM! Pääte päälle vasta viimeisenä ja pois ensimmäisenä.",
	"hot": "PAM! Johtoja ei irrotella, kun pääte on päällä ja tasot ylhäällä.", "feedback": "Mikki kiertää! Vedä mikin kanava alas.",
	"clip": "Rätisee: liian kovaa. Laske MASTERia.", "almost": "Kuuluu! Säädä taso vihreälle ja pidä siinä.",
	"swap": "Stereo on ristissä, mutta ei se tanssilattialla haittaa.",
}

var tupa: Node3D  # mokki_interior.gd
var santtu_paikalla := true
var drunk := 0.0  # humala: tähtäin huojuu enemmän
var huutelijat: Array = []  # muut kuulolla olevat (main.gd _huutelijat)
var won := false
var kesken := false  # pelaaja lähti: kytkennät jäävät tupaan
var strikes := 0
var conns := {}  # tulo -> lähtö (sama sanakirja kuin tupa.pa_kytkennat)
var faders := {"ch1": 0.0, "ch2": 0.0, "ch3": 0.0, "ch4": 0.0, "ch5": 0.0, "ch6": 0.0, "master": 0.0}
var mix_sw := false
var amp_sw := false
var out_level := 0.0
var testi_alas := -1  # testi: hiiren painike (1 = pohjassa, 0 = ylhäällä, -1 = oikea hiiri)

var _asema := 2
var _kam_ed := Transform3D()  # kamera edellisessä ruudussa: kannettu pistoke kulkee katseen mukana
var _matka := {}  # {"kayra": Curve3D, "t", "kesto", "kohde", "y0", "p0"}
var _silma := Vector3.ZERO
var _nojaus := Vector3.ZERO
var _nojakohde := Vector3.ZERO
var _held := ""  # portti, johon kädessä olevan johdon toinen pää on kytketty
var _kj: Node3D  # kädessä oleva johto (pa_johto.gd)
var _kpaa := 1  # sen kädessä oleva pää
var _teko := {}  # käden liike: {"laji", "id", "t", "alku", ...}
var _veto := ""  # liuku, jota vedetään
var _kohde := {}  # tähtäimessä: {"laji", "id", "p"}
var _otteet := {}
var _ote_nyt := {}  # käden ote nyt (liukuu suunnasta toiseen)
var _kum := 0.2
var _suunta := "vaaka"  # OTTEET-taulukon suunta
var _kt := Transform3D()  # oikean käden esineen asento (+Z = johdon puoli)
var _kt_malli := ""  # esine kädessä: pistokkeen malli, "liuku", "kytkin" tai "" (käsi piilossa)
var _puristus := 1.0
var _kulmat := {"spk_l": 0.0, "spk_r": 0.0}
var _strike_label: Label
var _hud_c: Control
var _viesti := ""
var _viesti_t := 0.0
var _otsikko := ""
var _huutelu := Huutelu.new()
var _santtu: Node3D
var _mix_live := false
var _amp_live := false
var _fb := 0.0  # kierron voimakkuus 0..1
var _fb_struck := false
var _fb_said := false
var _clip_t := 0.0
var _hold := 0.0
var _said := {}
var _vihje_t := 14.0
var _loppu_t := -1.0
var _squeal: AudioStreamPlayer
var _crackle: AudioStreamPlayer


func _init() -> void:
	tuuli = false
	huojunta = 0.35
	yaw_limit = 0.95
	pitch_min = -1.3
	pitch_max = 0.45


func _start() -> void:
	huojunta += drunk * 0.6
	help_text = "%s kytke, irrota, vedä liukua   %s johto pois   %s siirry   %s lopeta" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("bell", "Hiiri oikea"),
		Settings.pair("left", "right"), Lopetus.cap()]
	set_help(help_text)
	tupa.portal_extras.visible = true  # katto ja seinien yläosat
	tupa.pa_nauha = true
	conns = tupa.pa_kytkennat
	for id: String in _kulmat:
		_kulmat[id] = 0.0
	_omat = OmaKadet.new(self)
	_omat.siirto = Vector3(0, -0.01, 0.07)  # pää hartioiden edessä alas katsoessa: oma vatsa jää kuvan ulkopuolelle
	_silma = ASEMAT[_asema].silma
	eye = _silma
	var a := _aim_to(ASEMAT[_asema].katse)
	yaw_center = a.x
	_yaw = a.x
	_pitch = a.y
	_task.add_theme_font_size_override("font_size", 24)
	_task.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_task.offset_top = 10
	_task.offset_bottom = 46
	_strike_label = _label(22, 0.0, 12, 44)
	_strike_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_strike_label.offset_right = -20
	_strike_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4))
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.draw.connect(_piirra_hud)
	_layer.add_child(_hud_c)
	_layer.move_child(_hud_c, 0)
	_squeal = _soitin(_vinkuna(2640.0, 1.0))
	_crackle = _soitin(_ratina(0.6))
	if santtu_paikalla:
		_santtu = Looks.make(self, Mokki.SANTTU_LOOK)
		_santtu.play("Sitting_Idle", 0.0)
		Pose.seat(_santtu, Vector3(0, 0, -1), SOHVA)
		Pose.feet_to_floor(_santtu, 0.0, Vector3(0, 0, -1))
	_huutelu.rivit = HUUDOT
	_huutelu.huudettu.connect(func(nimi: String, rivi: String) -> void:
		if _santtu != null and nimi == "Santtu":
			var ilm: Node = _santtu.get_node_or_null("Ilmeet")
			if ilm != null and ilm.has_method("puhu"):
				ilm.puhu(clampf(1.2 + rivi.length() * 0.05, 1.5, 4.0))
		huuto.emit(nimi, rivi))
	_nayta()
	_huuda("start", 1.0, true)


func _cleanup() -> void:
	_squeal.stop()
	_crackle.stop()
	tupa.pa_nauha = false
	tupa.pa_kierto = 0.0
	if _kj != null:
		_johto_pois(true)
	for id: String in _kulmat:
		_kulmat[id] = 0.0
		_kaanna(id, 0.0)
	for j: Node3D in tupa.pa_johdot.values() + [tupa.pa_mikkijohto]:
		if j.paat[1] != "" or j == tupa.pa_mikkijohto:
			j.heti()
	tupa.portal_extras.visible = false
	tupa.pa_liuut = faders.duplicate() if won else {}


## Lopetus kesken: kytkennät jäävät, musiikki sammuu.
func _quit() -> void:
	if _done:
		return
	if not won:
		kesken = strikes < MAX_STRIKES
		level.emit(0.0)
		mix_sw = false
		amp_sw = false
		for k: String in faders:
			faders[k] = 0.0
		_mix_live = false
		_amp_live = false
		_nayta()
	super()


func _peli_kesken() -> bool:
	return _loppu_t < 0.0


func _can_quit() -> bool:
	return true


# --- Syöte ja kulku ----------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or _done:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _kohde.get("laji", "") == "liuku":
			_aseta_liuku(_kohde.id, faders[_kohde.id] + (0.05 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.05))
		return
	super(event)


func _mouse_moved(rel: Vector2) -> void:
	if _veto != "":
		_aseta_liuku(_veto, faders[_veto] - rel.y * 1.9)


func _painettu() -> bool:
	if testi_alas >= 0:
		return testi_alas == 1
	return Settings.hiiri_alhaalla() or Input.is_action_pressed("interact")


func _action() -> void:
	if _loppu_t >= 0.0:
		if _loppu_t > 1.5 and won:
			_quit()
		return
	if not _teko.is_empty() or not _matka.is_empty() or _kohde.is_empty():
		return
	match _kohde.laji:
		"portti":
			_klikkaa_portti(_kohde.id)
		"mikki":
			if _held == "":
				_aloita_teko("mikki", "mic_out")
			else:
				_sano("Kädessä on jo johto.")
		"kytkin":
			if _held != "":
				_sano("Kädessä on johto: kytke se ensin tai laske pois.")
			else:
				_aloita_teko("kytkin", _kohde.id)
		"liuku":
			if _held != "":
				_sano("Kädessä on johto: kytke se ensin tai laske pois.")
			else:
				_veto = _kohde.id
				mouse_aims = false
				_kt_malli = "liuku"
				_kt = _piilo()
		"laite":
			_mene(_kohde.asema)


func _alt_action() -> void:
	if _held != "" and _teko.is_empty() and _loppu_t < 0.0:
		_aloita_teko("pois", _held)


func _klikkaa_portti(id: String) -> void:
	var toinen := _connected_to(id)
	if _held == "":
		_aloita_teko("irrota" if toinen != "" else "aloita", id)
	elif id == _held:
		_sano("Johdon toinen pää on jo tässä.")
	elif toinen != "":
		_sano("Liittimessä on jo johto. Irrota se ensin.")
	else:
		_aloita_teko("kytke", id)


## Siirtyminen asemalle i kulkupisteiden kautta.
func _mene(i: int) -> void:
	i = clampi(i, 0, ASEMAT.size() - 1)
	if i == _asema or not _matka.is_empty() or not _teko.is_empty():
		return
	var pts := [eye]
	var k := _asema
	while k != i:
		var s := signi(i - k)
		var vali: Array = MATKAT[k if s > 0 else k - 1].duplicate()
		if s < 0:
			vali.reverse()
		pts.append_array(vali)
		k += s
		if k != i:
			pts.append((ASEMAT[k].silma as Vector3) * Vector3(1, 0, 1) + Vector3(0, maxf(1.2, ASEMAT[k].silma.y), 0))
	pts.append(ASEMAT[i].silma)
	var c := Curve3D.new()
	c.bake_interval = 0.05
	for q in pts.size():
		var t := Vector3.ZERO if q == 0 or q == pts.size() - 1 else ((pts[q + 1] as Vector3) - (pts[q - 1] as Vector3)) * 0.17
		c.add_point(pts[q], -t, t)
	_matka = {"kayra": c, "t": 0.0, "kesto": 0.45 + c.get_baked_length() / 2.5, "mista": _asema, "kohde": i, "y0": _yaw, "k0": yaw_center, "p0": _pitch, "askel": 0.0}
	_asema = i


## Kutsutaan ennen kameraa (kota_minigame.gd _process): silmän paikka matkalla ja kurkotus käden työhön.
func _walk(delta: float) -> void:
	if _loppu_t >= 0.0:
		return
	if _matka.is_empty() and _teko.is_empty() and _veto == "" and not _nappain_tahtaa:
		if Input.is_action_just_pressed("left"):
			_mene(_asema - 1)
		elif Input.is_action_just_pressed("right"):
			_mene(_asema + 1)
	if not _matka.is_empty():
		_matka.t += delta / float(_matka.kesto)
		var u := smoothstep(0.0, 1.0, minf(_matka.t, 1.0))
		var c: Curve3D = _matka.kayra
		var pit := c.get_baked_length()
		_silma = c.sample_baked(pit * u) + Vector3(0, 0.012 * absf(sin(pit * u * 4.2)), 0)
		eye = ASEMAT[_asema].silma
		var a := _aim_to(ASEMAT[_asema].katse)
		yaw_center = _matka.k0 + wrapf(a.x - _matka.k0, -PI, PI) * u  # vartalo kääntyy samaa tahtia: ei hyppää lähtiessä
		_yaw = _matka.y0 + wrapf(a.x - _matka.y0, -PI, PI) * u
		_pitch = lerpf(_matka.p0, a.y, u)
		if pit * u - float(_matka.askel) > 0.62:
			_matka.askel = pit * u
			Sfx.play("askel_puu", -14.0, randf_range(0.9, 1.1))
		if _matka.t >= 1.0:
			_matka = {}
			yaw_center = a.x
			_yaw = a.x
	# Nojaus: pää ja hartiat tulevat käden mukana sen verran, että käsi yltää; tähtäin pysyy kohteessa.
	var noj := Vector3.ZERO
	var kohde := _tyokohta()
	if not kohde.is_empty():
		_nojakohde = kohde[0].origin
		noj = _omat.nojaa(_silma, _kumarruksen_kohde(), {"_r": [_ote(_kt_malli, kohde[1]), kohde[0]]}, NOJA.get(kohde[1], 0.93)) - _silma
	if _matka.is_empty() and (_nojaus.length() > 0.002 or noj != Vector3.ZERO):
		eye = _silma + _nojaus
		var a0 := _aim_to(_nojakohde)
		_nojaus = _nojaus.lerp(noj, _seuranta(delta))
		eye = _silma + _nojaus
		var a1 := _aim_to(_nojakohde)
		_yaw += wrapf(a1.x - a0.x, -PI, PI)
		_pitch += a1.y - a0.y
	else:
		_nojaus = _nojaus.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
		eye = _silma + _nojaus


## Pää pysyy kohteen luona, kunnes käsi on noussut irti laitteesta: jos se vetäytyy aiemmin, käsivarsi venyy rajaansa ja käsi painuu
## laitteen sisään (V-867).
const NOJA_ASTI := {"aloita": 0.64, "kytke": 0.57, "irrota": 0.44, "mikki": 0.4, "kytkin": 0.52}


## Käden työn kohta ja otteen suunta: [Transform3D, luokka] tai [], kun käsi ei tee mitään laitteille.
func _tyokohta() -> Array:
	if _kt_malli == "" or _loppu_t >= 0.0:
		return []
	if _veto != "":
		return [_liukuasento(_veto), "ylos"]
	if _teko.is_empty() or float(_teko.t) > float(NOJA_ASTI.get(_teko.laji, -1.0)):
		return []
	match _teko.laji:
		"mikki":
			return [tupa.PA_MIKKI_VAPAA, "poyta"]
		"kytkin":
			var tf := _paikka(tupa.pa[_teko.id].get_meta("kytkin"))
			return [Transform3D(tf.basis.orthonormalized(), tf.origin), _luokka(_teko.id)]
	return [_portilla(_teko.id, 0.0), _luokka(Johto.PORTS[_teko.id][0])]


func _liukuasento(id: String) -> Transform3D:
	var nup := _paikka(_liuku_solmu(id))
	return Transform3D(nup.basis.orthonormalized() * Basis(Vector3.RIGHT, -PI / 2.0), nup * Vector3(0, 0.0085, 0))


func _update_camera(delta: float) -> void:
	super(delta)
	_cam.fov = FOV if _loppu_t < 0.0 or not won else lerpf(FOV, 58.0, smoothstep(0.0, 1.0, _loppu_t / 1.8))
	if _loppu_t >= 0.0 and won:
		var u := smoothstep(0.0, 1.0, _loppu_t / 1.8)
		var alku := _cam.transform
		var loppu := Transform3D(Basis.IDENTITY, LOPPU_SILMA).looking_at(LOPPU_KATSE)
		_cam.transform = Transform3D(alku.basis.slerp(loppu.basis, u), eye.lerp(LOPPU_SILMA, u) + Vector3(0, 0.25 * sin(u * PI), 0))


# --- Tähtäin -----------------------------------------------------------------------------------------------------------

func _portti(id: String) -> Transform3D:
	return Johto.portti(tupa.pa, id)


func _kulma(p: Vector3) -> float:
	return (-_cam.transform.basis.z).angle_to(p - _cam.transform.origin)


## Laitteen osan paikka tuvan kehyksessä.
func _paikka(osa: Node3D) -> Transform3D:
	return tupa.global_transform.affine_inverse() * osa.global_transform


func _liuku_solmu(id: String) -> Node3D:
	var l: Array = tupa.pa.mix.get_meta("liuut")
	return l[l.size() - 1] if id == "master" else l[int(id.substr(2)) - 1]


## Lähin kohde tähtäimestä: liitin, kytkin, liuku tai kauempana oleva laite.
func _etsi_kohde() -> void:
	_kohde = {}
	if not _matka.is_empty() or _loppu_t >= 0.0:
		return
	var laitteet: Array = ASEMAT[_asema].laitteet
	var paras := TAHTAYS
	for id: String in Johto.PORTS:
		if not (Johto.PORTS[id][0] in laitteet):
			continue
		var tf := _portti(id)
		var p := tf * Vector3(0, 0, 0.03 if _connected_to(id) != "" or id == _held else 0.004)
		var k := _kulma(p)
		if k < paras:
			paras = k
			_kohde = {"laji": "portti", "id": id, "p": p}
	for id: String in ["mix", "amp"]:
		if id in laitteet:
			var p := _paikka(tupa.pa[id].get_meta("kytkin")).origin
			var k := _kulma(p)
			if k < paras:
				paras = k
				_kohde = {"laji": "kytkin", "id": id, "p": p}
	if "mix" in laitteet:
		for id: String in faders:
			var p := _paikka(_liuku_solmu(id)) * Vector3(0, 0.012, 0)
			var k := _kulma(p)
			if k < paras:
				paras = k
				_kohde = {"laji": "liuku", "id": id, "p": p}
		if tupa.pa_mikkijohto.paat[1] == "" and _kj != tupa.pa_mikkijohto:
			var p: Vector3 = tupa.pa_mikkijohto.pistokkeet[1].transform * Vector3(0, 0, 0.03)
			if _kulma(p) < paras + 0.015:
				_kohde = {"laji": "mikki", "id": "mic_out", "p": p}
				paras = _kulma(p)
	if _kohde.is_empty():
		paras = INF
		for a in ASEMAT.size():
			if a == _asema:
				continue
			for id: String in ASEMAT[a].laitteet:
				var p: Vector3 = (tupa.pa[id] as Node3D).transform * (LAITTEET[id][1] as Vector3)
				var d := p.distance_to(_cam.transform.origin)
				var yli := _kulma(p) - atan(float(LAITTEET[id][2]) / d)
				if yli < 0.03 and _kulma(p) < paras:
					paras = _kulma(p)
					_kohde = {"laji": "laite", "id": id, "p": p, "asema": a}


# --- Kytkentä (julkinen testejä varten) --------------------------------------------------------------------------------

func _connected_to(port: String) -> String:
	port = Johto.portti_id(port)
	if conns.has(port):
		return conns[port]
	for k: String in conns:
		if conns[k] == port:
			return k
	return ""


## Miksi portteja a ja b ei voi yhdistää ("" = voi).
func _este(a: String, b: String) -> String:
	var pa: Array = Johto.PORTS[a]
	var pb: Array = Johto.PORTS[b]
	if pa[2] != pb[2]:
		var what: String = TYPE_NAMES[pa[2]]
		return "%s ei sovi %s-liittimeen." % [what[0].to_upper() + what.substr(1), TYPE_NAMES[pb[2]]] if pb[2] != "virta" else \
			"%s ei sovi virtaliittimeen." % [what[0].to_upper() + what.substr(1)]
	if pa[3] == pb[3]:
		return "Molemmat ovat %s. Johto kulkee ulostulosta sisääntuloon." % ("ulostuloja" if pa[3] == "out" else "sisääntuloja")
	if pa[0] == pb[0]:
		return "Laitetta ei kytketä itseensä."
	if (_connected_to(a) != "") or (_connected_to(b) != ""):
		return "Liittimessä on jo johto. Irrota se ensin."
	return ""


## Yrittää kytkeä johdon kahden liittimen välille. Palauttaa true, jos kytkentä onnistui.
func connect_ports(a: String, b: String) -> bool:
	a = Johto.portti_id(a)
	b = Johto.portti_id(b)
	var e := _este(a, b)
	if e != "":
		_sano(e)
		Sfx.nappi("liike")
		return false
	var src := a if Johto.PORTS[a][3] == "out" else b
	var dst := b if src == a else a
	_hot_swap_check(dst)
	conns[dst] = src
	var j: Node3D = null
	if _kj != null and _held in [a, b]:
		j = _kj
	elif src == "mic_out":
		j = tupa.pa_mikkijohto
	else:
		j = Johto.new()
		tupa.add_child(j)
		j.alusta(src, dst)
	j.kytke(tupa.pa, 0, src)
	j.kytke(tupa.pa, 1, dst)
	j.reitita(tupa.pa)
	tupa.pa_johdot[dst] = j
	if j == _kj:
		_kj = null
		_held = ""
	tupa.pa_kiepit_paivita(_kj.laji if _kj != null and _kj != tupa.pa_mikkijohto else "")
	Sfx.nappi("liike")
	return true


## Johto kokonaan pois portista port.
func unplug(port: String) -> void:
	port = Johto.portti_id(port)
	var other := _connected_to(port)
	if other == "":
		return
	var dst := port if conns.has(port) else other
	_hot_swap_check(dst)
	conns.erase(dst)
	var j: Node3D = tupa.pa_johdot[dst]
	tupa.pa_johdot.erase(dst)
	if j == tupa.pa_mikkijohto:
		tupa.pa_mikki_vapaaksi()
	else:
		j.queue_free()
	tupa.pa_kiepit_paivita()
	Sfx.nappi("liike")


## Signaalijohdon irrotus tai kytkentä päätteen ollessa päällä ja tason ollessa ylhäällä paukauttaa.
func _hot_swap_check(dst: String) -> void:
	if Johto.PORTS[dst][2] == "virta" or not _amp_live:
		return
	if faders.master > 0.15 or Johto.PORTS[dst][2] == "speakon":
		_pop("hot")


## Kädessä oleva johto pois (takaisin kieppeihin; mikin johto pöydälle).
func _johto_pois(heti := false) -> void:
	var j := _kj
	_kj = null
	_held = ""
	if j == null:
		return
	if j == tupa.pa_mikkijohto:
		tupa.pa_mikki_vapaaksi(heti)
	else:
		j.queue_free()
	tupa.pa_kiepit_paivita()


# --- Signaalitie -------------------------------------------------------------------------------------------------------

func _powered(dev_port: String) -> bool:
	return conns.has(dev_port)


## Mikserin lähtö ("L"/"R"/""), joka päätyy kaiuttimeen.
func _speaker_feed(spk_port: String) -> String:
	var amp_out: String = conns.get(spk_port, "")
	if amp_out == "":
		return ""
	match conns.get("amp_in_a" if amp_out == "amp_out_a" else "amp_in_b", ""):
		"mix_main_l":
			return "L"
		"mix_main_r":
			return "R"
	return ""


func path_ok() -> bool:
	var l := _speaker_feed("spk_l_in")
	var r := _speaker_feed("spk_r_in")
	return l != "" and r != "" and l != r


## Kanavan vahvistus lähteelle (liuku), jos lähde on kytketty johonkin kanavaan: Walkman LINE- tai mikki MIC-tuloon.
func _kanava(lahde: String, tulot: String) -> String:
	for k in 6:
		if conns.get("%s%d" % [tulot, k + 1], "") == lahde:
			return "ch%d" % (k + 1)
	return ""


func _update_power() -> void:
	var mix_live := mix_sw and _powered("mix_pow")
	var amp_live := amp_sw and _powered("amp_pow")
	if mix_live == _mix_live and amp_live == _amp_live:
		return
	var pam: bool = (amp_live and not _amp_live and not mix_live) or (mix_live != _mix_live and amp_live and _amp_live)
	_mix_live = mix_live
	_amp_live = amp_live
	_nayta()
	if pam:  # pääte päälle ennen mikseriä, tai mikserin virta muuttui päätteen ollessa päällä
		_pop("pop")


func _pop(key: String) -> void:
	_shake = 1.6
	tupa.pa_potku = 1.0
	Sfx.play("punch_heavy", 2.0, 0.5)
	Sfx.play("body_fall", 0.0, 0.6)
	if _santtu != null:
		var ilm: Node = _santtu.get_node_or_null("Ilmeet")
		if ilm != null:
			ilm.hetki("yllattynyt", 1.4)
	_strike(key)


func _strike(key: String) -> void:
	strikes += 1
	_huuda(key, 1.0, true)
	if strikes >= MAX_STRIKES:
		_finish(false)


func _aseta_liuku(id: String, v: float) -> void:
	faders[id] = clampf(v, 0.0, 1.0)
	Kamat.aseta_liuku(_liuku_solmu(id), faders[id])


## Kytkimet, liu'ut ja valot laitteisiin.
func _nayta() -> void:
	for id: String in faders:
		Kamat.aseta_liuku(_liuku_solmu(id), faders[id])
	Kamat.aseta_kytkin(tupa.pa.mix.get_meta("kytkin"), 1.0 if mix_sw else 0.0, _mix_live)
	Kamat.aseta_kytkin(tupa.pa.amp.get_meta("kytkin"), 1.0 if amp_sw else 0.0, _amp_live)
	tupa.pa_valot(_mix_live, _amp_live, 0.0)


# --- Päivitys ----------------------------------------------------------------------------------------------------------

func _tick(delta: float) -> void:
	_viesti_t = maxf(_viesti_t - delta, 0.0)
	_huutelu.askel(delta)
	_etsi_kohde()
	_kaiuttimet(delta)
	_teko_askel(delta)
	if _veto != "" and not _painettu():
		_veto = ""
		mouse_aims = true
		_teko = {"laji": "vetäydy", "id": "", "t": 0.0, "alku": _kt, "p": _kt.origin}
	_kasi(delta)
	_kam_ed = _cam.transform
	var kasi := _kaden_kapseli()
	for j: Node3D in tupa.pa_johdot.values():
		j.askel(delta, kasi)
	if not tupa.pa_johdot.values().has(tupa.pa_mikkijohto):
		tupa.pa_mikkijohto.askel(delta, kasi if _kj != tupa.pa_mikkijohto else [])
	if _kj != null and _kj != tupa.pa_mikkijohto:
		_kj.askel(delta)
	if _loppu_t >= 0.0:
		_loppu_t += delta
		if _loppu_t > (7.0 if won else 3.0):
			_quit()
			return
	else:
		_aani(delta)
		_vihjeet(delta)
	var toimii := _loppu_t < 0.0 and _matka.is_empty()
	_set_crosshair(toimii and _veto == "")
	_hud_c.queue_redraw()


func _aani(delta: float) -> void:
	_update_power()
	if _loppu_t >= 0.0:
		return
	var live := _mix_live and _amp_live and path_ok()
	var kn := _kanava("puh_out", "mix_li")
	var km := _kanava("mic_out", "mix_mic")
	var music: float = faders[kn] * faders.master * 1.25 if live and kn != "" else 0.0
	# Mikin kierto: mikki kytketty, kanava ja master auki -> kiljunta voimistuu, kunnes kanava vedetään alas.
	var mic_gain: float = faders[km] * faders.master if live and km != "" else 0.0
	if mic_gain > 0.3:
		_fb = minf(_fb + delta * 0.8, 1.0)
		if _fb > 0.2 and not _fb_said:
			_fb_said = true
			_huuda("feedback", 1.0, true)
		if _fb >= 1.0 and not _fb_struck:
			_fb_struck = true
			_strike("feedback")
	else:
		_fb = maxf(_fb - delta * 2.5, 0.0)
		if _fb <= 0.0:
			_fb_struck = false
			_fb_said = false
	if _loppu_t >= 0.0:  # kierto vei viimeisen hermon
		return
	_shake = maxf(_shake, 0.35 * _fb)
	tupa.pa_kierto = _fb
	_squeal.volume_db = linear_to_db(_fb) - 4.0 if _fb > 0.01 else -80.0
	_squeal.pitch_scale = 1.0 + 0.02 * sin(_t * 9.0) + 0.1 * _fb
	out_level = music
	level.emit(music)
	if music > CLIP:  # liian kova taso rätisee
		_clip_t += delta
		_crackle.volume_db = -14.0 + 8.0 * randf()
		if _clip_t > 1.5:
			_clip_t = -1.5
			_strike("clip")
	else:
		_clip_t = maxf(_clip_t - delta, 0.0) if _clip_t > 0.0 else minf(_clip_t + delta, 0.0)
		_crackle.volume_db = -80.0
	if music > 0.05:
		if not _said.has("almost"):
			_said.almost = true
			_huuda("almost", 1.0, true)
		if not _said.has("swap") and _speaker_feed("spk_l_in") == "R" and _huutelu.ika > 4.0:
			_said.swap = true
			_huuda("swap")
	var in_green: bool = music >= GREEN.x and music <= GREEN.y and _fb <= 0.0
	_hold = _hold + delta if in_green else 0.0
	if _hold >= WIN_HOLD:
		_finish(true)
	if _loppu_t >= 0.0:
		return
	_task.text = _task_text(live, music)
	_strike_label.text = ("Santun hermot: " if _santtu != null else "Sulakkeet: ") + "●".repeat(MAX_STRIKES - strikes) + "○".repeat(strikes)


## Seuraava puuttuva kytkentä: [avain, teksti].
func _puuttuu() -> Array:
	var need := []
	if _kanava("puh_out", "mix_li") == "":
		need.append(["mix", "Walkman mikserin kanavaan 2 (LINE)"])
	if not conns.has("amp_in_a") or not conns.has("amp_in_b"):
		need.append(["main", "mikserin MAIN L ja R päätteen tuloihin"])
	if not conns.has("spk_l_in") or not conns.has("spk_r_in"):
		need.append(["spk", "päätteen lähdöt kaiuttimiin"])
	if not (_powered("mix_pow") and _powered("amp_pow")):
		need.append(["virta", "virrat jatkojohtoon"])
	if need.is_empty() and not path_ok():
		need.append(["main", "MAIN L ja R omiin kaiuttimiinsa"])
	return need


func _task_text(live: bool, music: float) -> String:
	var need := _puuttuu()
	if not need.is_empty():
		return "1. Kytke %s  ·  %d / 4 tehty" % [need[0][1], 4 - need.size()]  # yksi kerrallaan: koko lista ei mahdu riville (V-626)
	if not live:
		return "2. Virrat päälle: mikseri ensin, pääte viimeisenä"
	if music <= 0.05:
		return "3. Nosta kanavan 2 liuku ja MASTER"
	if _hold > 0.0:
		return "Pidä taso vihreällä... %.1f s" % maxf(WIN_HOLD - _hold, 0.0)
	return "3. Säädä taso vihreälle, ei punaiselle"


## Huutelija neuvoo, jos seuraava vaihe ei etene.
func _vihjeet(delta: float) -> void:
	_vihje_t -= delta
	if _vihje_t > 0.0:
		return
	_vihje_t = randf_range(15.0, 22.0)
	var need := _puuttuu()
	if not need.is_empty():
		_huuda("vihje_" + need[0][0])
	elif not (_mix_live and _amp_live):
		_huuda("vihje_paalle")
	elif out_level < GREEN.x:
		_huuda("vihje_taso")


func _finish(voitto: bool) -> void:
	if _loppu_t >= 0.0:
		return
	_loppu_t = 0.0
	won = voitto
	_teko = {}
	_veto = ""
	mouse_aims = false
	_kt_malli = ""
	if _kj != null:
		_johto_pois()
	_squeal.stop()
	_crackle.stop()
	tupa.pa_kierto = 0.0
	if not won:
		out_level = 0.0
		level.emit(0.0)
		mix_sw = false
		amp_sw = false
		_mix_live = false
		_amp_live = false
		_nayta()
	_otsikko = "PA TOIMII!" if won else ("SANTTU OTTI KAMAT POIS" if _santtu != null else "SULAKE PALOI")
	_task.text = ""
	_strike_label.text = ""
	set_help("%s jatka" % Settings.cap("interact", "Hiiri vasen") if won else "")
	_huuda("win" if won else "lose", 1.0, true)
	Sfx.palaute("onnistuminen" if won else "havio")
	if won and _santtu != null:
		Riemu.juhli(self, [_santtu], 3, 5.0)


func _sano(t: String, s := 2.6) -> void:
	_viesti = t
	_viesti_t = s


func _huuda(laji: String, tod := 1.0, tarkea := false) -> void:
	var h := huutelijat
	if _santtu != null:
		h = [{"nimi": "Santtu", "paikka": to_global(SOHVA + Vector3(0, 0.82, -0.1)), "mista": ""}] + huutelijat.filter(func(x: Dictionary) -> bool: return x.nimi != "Santtu")
	_huutelu.huutelijat = h
	if h.is_empty() and KERRONTA.has(laji):  # ketään ei ole kuulolla: sama asia kerrotaan laatikossa
		_sano(KERRONTA[laji], 3.4)
	if tarkea:
		_huutelu.ika = maxf(_huutelu.ika, 2.0)
	_huutelu.huuda(laji, tod, tarkea)


# --- Kaiuttimen kääntö -------------------------------------------------------------------------------------------------

func _kaiuttimet(delta: float) -> void:
	for id: String in _kulmat:
		var luona: bool = id in ASEMAT[_asema].laitteet and (_matka.is_empty() or float(_matka.t) > 0.45) and _loppu_t < 0.0
		var tavoite := PI if luona else 0.0
		if is_equal_approx(_kulmat[id], tavoite):
			continue
		if _kulmat[id] == 0.0 or _kulmat[id] == PI:
			Sfx.play("pedal_creak", -16.0, 0.8)
		_kulmat[id] = move_toward(_kulmat[id], tavoite, delta * 3.4)
		_kaanna(id, PI * smoothstep(0.0, 1.0, _kulmat[id] / PI))


func _kaanna(id: String, kulma: float) -> void:
	(tupa.pa[id].get_meta("kotelo") as Node3D).rotation.y = kulma
	var portti := id + "_in"
	for j: Node3D in tupa.pa_johdot.values() + ([_kj] if _kj != null else []):
		var paa: int = j.paat.find(portti)
		if paa >= 0:
			j.kytke(tupa.pa, paa, portti)
			if j != _kj:
				j.reitita(tupa.pa)


# --- Käsi --------------------------------------------------------------------------------------------------------------

## Pinsettiote esineestä suunnittain (haku: tools/testit/pa_peli.gd --osa=mahtuu): käden kierto pistokkeen ympäri (1/24 kierrosta) ja
## kyynärpään suunta. Etusormi on melkein suora pistokkeen suuntaan ja muut sormet nyrkissä: ranne pysyy suorana, eikä mikään sormi mene
## paneelin, räkin kehyksen tai jatkojohdon läpi (koukkuinen etusormi veisi peukalon 4 cm paneelin sisään). Tarkista muutettu ote
## osalla --osa=vaiheet: jos olkavarsi menee matkalla tai hengityksen jossain vaiheessa yli rajansa, käsi heittää kymmeniä senttejä
## sivuun (V-867, Walkman).
const NYRKKI := {"etu": [0.45, 0.4, 0.12], "muut": {"middle": [1.1, 0.9, 0.4], "ring": [1.25, 1.1, 0.5], "pinky": [1.25, 1.15, 0.5]}}
const SORMI := {"etu": [0.15, 0.25, 0.1], "muut": {"middle": [1.35, 1.3, 0.6], "ring": [1.4, 1.4, 0.7], "pinky": [1.4, 1.4, 0.7]}}  # kytkimen painallus
const LEPO_SORMET := {"etu": [0.95, 0.5, 0.12], "muut": {"middle": [1.0, 0.7, 0.3], "ring": [1.05, 0.85, 0.4], "pinky": [1.05, 0.9, 0.4]}}
const ALAS := Vector3(0.6, -0.8, 0.2)
const SIVU := Vector3(1.0, 0.1, 0.1)
const OTTEET := {  # luokka tai luokka + malli: [kierto, kyynärpää, kallistus, ote ylempänä (m)]
	"ylos": [15, ALAS, 0.4, 0.0], "ylos jakki": [13, ALAS, 0.4, 0.0], "ylos virta": [12, ALAS, 0.4, 0.0], "ylos kytkin": [12, ALAS, 0.4, 0.0],
	"ylos liuku": [13, ALAS, 0.2, 0.008], "vaaka": [15, ALAS, 0.4, 0.0], "vaaka speakon": [17, ALAS, 0.0, 0.0], "vaaka virta": [8, ALAS, 0.4, 0.0],
	"vaaka kytkin": [8, ALAS, 0.2, 0.0], "vaaka mini": [1, ALAS, 0.0, 0.0], "poyta": [18, SIVU, 0.7, 0.008],  # poyta: mikin pistoke lappeellaan pöydällä
	"kaiutin": [17, SIVU, 0.4, 0.0], "jj": [1, ALAS, 0.4, 0.0],
	"lepo": [8, ALAS, 0.4, 0.0], "lepo schuko": [8, ALAS, 0.4, 0.0],
}
const OTE_KOHTA := {"xlr": 0.026, "xlr_n": 0.026, "jakki": 0.02, "mini": 0.015, "speakon": 0.036, "virta": 0.02, "schuko": 0.026, "liuku": 0.004, "kytkin": 0.012}


## Otteen suunta laitteen mukaan.
static func _luokka(laite: String) -> String:
	return {"mix": "ylos", "liuku": "ylos", "mikki": "poyta", "jj": "jj", "spk_l": "kaiutin", "spk_r": "kaiutin"}.get(laite, "vaaka")


## Ote pistokkeesta: esineen kehyksessä +Z = johdon puoli (sormenpäät osoittavat -Z:aan). Jatkojohdon pistoke on 45° kierrossa.
func _ote(malli: String, luokka: String) -> Dictionary:
	var k := luokka + " " + malli
	if not _otteet.has(k):
		var o: Array = OTTEET.get(k, OTTEET[luokka])
		_otteet[k] = tee_ote(malli, float(o[0]) * TAU / 24.0, o[2], o[1], SORMI if malli == "kytkin" else (LEPO_SORMET if luokka == "lepo" else NYRKKI), o[3])
	return _otteet[k]


## Otteiden välinen siirtymä, kun kädessä oleva pistoke viedään toisen suuntaiseen liittimeen.
func _ote_kohti(o: Dictionary, delta: float) -> Dictionary:
	if _ote_nyt.is_empty() or _ote_nyt.malli != _kt_malli:
		_ote_nyt = {"malli": _kt_malli, "rots": o.rots, "kasi": o.kasi, "kyynar": o.kyynar}
		return _ote_nyt
	if (_ote_nyt.kasi as Transform3D).is_equal_approx(o.kasi):
		return _ote_nyt
	var u := 1.0 - exp(-11.0 * delta)
	var r := {}
	for i: int in o.rots:
		r[i] = (_ote_nyt.rots.get(i, o.rots[i]) as Quaternion).slerp(o.rots[i], u)
	_ote_nyt = {"malli": _kt_malli, "rots": r, "kasi": (_ote_nyt.kasi as Transform3D).interpolate_with(o.kasi, u), "kyynar": (_ote_nyt.kyynar as Vector3).lerp(o.kyynar, u)}
	return _ote_nyt


func tee_ote(malli: String, kierto: float, kallistus: float, kyynar: Vector3, lisat := {}, ylos := 0.0) -> Dictionary:
	var r: float = Kamat.OTE_R.get(malli, 0.0085 if malli == "liuku" else 0.004)
	var o := {"kallistus": kallistus}
	o.merge(lisat)
	var g := Ote.pinch_fit(_omat.hahmo, "_r", r, o)
	return {"rots": g.rots, "kyynar": kyynar, "kasi": Transform3D(Basis(Vector3.RIGHT, PI / 2.0)) * Transform3D(Basis(Vector3.UP, kierto),
		Vector3(0, OTE_KOHTA[malli] + ylos, 0)) * Transform3D(g.obj_basis, g.center).affine_inverse()}


## Käden esine kuvan ulkopuolella oikean lantion vieressä (käsi tulee ja lähtee tätä kautta). Vain katseen suunta, ei kallistusta: alas
## katsoessakin paikka on pöydän ja lattian yläpuolella.
func _piilo() -> Transform3D:
	return Transform3D(_omat.katse() * Basis.from_euler(Vector3(0.2, 0.3, 0)), _cam.transform.origin + _omat.katse() * Vector3(0.27, -0.4, -0.04))


## Käsi portista tai nupista pois: ensin suoraan ulos (d metriä esineen +Z), sitten kaaressa lantion viereen. u 0..1.
func _pois(a: Transform3D, u: float, d := 0.09, nosto := 0.0) -> Transform3D:
	var ulkona := a.translated_local(Vector3(0, 0, d)).translated(Vector3(0, nosto, 0))
	return _vali(a, ulkona, smoothstep(0.0, 0.4, u)) if u < 0.4 else _vali(ulkona, _piilo(), smoothstep(0.0, 1.0, (u - 0.4) / 0.6))


## Pistoke kädessä odottamassa: ruudun oikeassa alaosassa kärki eteenpäin.
func _lepoasento() -> Transform3D:
	var suora := smoothstep(-0.65, -0.2, _pitch)  # eteenpäin katsoessa pistoke on hieman alempana ja vaakasuorempi: muuten ranne ei taivu (pa_peli.gd --osa=lepohaku)
	return _cam.transform * Transform3D(Basis.from_euler(Vector3(lerpf(0.3, -0.3, suora), 1.0, 0.0)), Vector3(0.12, -0.108 - 0.03 * suora, -0.42 + 0.02 * suora))


## Pistokkeen asento portin edessä etäisyydellä d.
func _portilla(id: String, d: float) -> Transform3D:
	var tf := _portti(id)
	return Transform3D(tf.basis.orthonormalized(), tf.origin + tf.basis.z.normalized() * d + Vector3(0, _nosto(id) * smoothstep(0.015, PISTO, d), 0))


## Pöydällä makaavan laitteen liitin on sentin korkeudella: käsi tulee ja lähtee loivasti ylhäältä, muuten sormet raapaisevat kantta.
const NOSTO := {"puh": 0.035}


func _nosto(id: String) -> float:
	return NOSTO.get(Johto.PORTS[id][0], 0.0) if Johto.PORTS.has(id) else 0.0


static func _vali(a: Transform3D, b: Transform3D, u: float) -> Transform3D:
	return Transform3D(a.basis.orthonormalized().slerp(b.basis.orthonormalized(), clampf(u, 0.0, 1.0)), a.origin.lerp(b.origin, u))


func _aloita_teko(laji: String, id: String) -> void:
	_teko = {"laji": laji, "id": id, "t": 0.0, "alku": _kt, "p": _portti(id).origin if Johto.PORTS.has(id) else Vector3.ZERO}
	match laji:
		"aloita":
			var out: bool = Johto.PORTS[id][3] == "out"
			_kj = Johto.new()
			tupa.add_child(_kj)
			_kj.alusta(id if out else "", "" if out else id)
			_kpaa = 0 if out else 1
			_kt_malli = _kj.pistokkeet[_kpaa].get_meta("malli")
			_teko.alku = _piilo()
			_kt = _teko.alku
			tupa.pa_kiepit_paivita(_kj.laji)
			Sfx.play("cloth", -12.0, 1.4)
		"irrota":
			var dst := id if conns.has(id) else _connected_to(id)
			var j: Node3D = tupa.pa_johdot[dst]
			_kt_malli = j.pistokkeet[j.paat.find(id)].get_meta("malli")
			_teko.alku = _piilo()
		"mikki":
			_kt_malli = "xlr"
			_teko.alku = _piilo()
			_teko.p = tupa.PA_MIKKI_VAPAA.origin
		"kytke":
			_teko.este = _este(_held, id)
		"kytkin":
			_kt_malli = "kytkin"
			_teko.alku = _piilo()
			_teko.p = _paikka(tupa.pa[id].get_meta("kytkin")).origin
		"pois":
			_teko.p = _kt.origin


## Käden liike aikajanalla. Tapahtuma (kytkentä, irrotus, kytkin) kerran, kun käsi on perillä.
func _teko_askel(delta: float) -> void:
	if _teko.is_empty():
		return
	var t0: float = _teko.t
	_teko.t += delta
	var t: float = _teko.t
	var id: String = _teko.id
	var raja := func(x: float) -> bool: return t0 < x and t >= x
	match _teko.laji:
		"aloita":  # uusi pistoke kiepistä, portin eteen ja sisään; sitten käsi hakee johdon toisen pään
			if t < 0.5:
				var edessa := _portilla(id, PISTO)
				_kt = _vali(_teko.alku, edessa, smoothstep(0.0, 0.34, t)) if t < 0.34 else _vali(edessa, _portilla(id, 0.0), smoothstep(0.34, 0.47, t))
				_puristus = 1.0
			elif t < 0.76:
				_puristus = 1.0 - smoothstep(0.5, 0.58, t) * 0.5
				_kt = _pois(_portilla(id, 0.0), clampf((t - 0.52) / 0.24, 0.0, 1.0), 0.09, _nosto(id))
			if raja.call(0.48):
				_kj.kytke(tupa.pa, _kpaa, id)
				_held = id
				Sfx.nappi("liike")
			if raja.call(0.76):
				_kpaa = 1 - _kpaa
				_kt_malli = _kj.pistokkeet[_kpaa].get_meta("malli")
				_puristus = 1.0
				_kt = _piilo()
				_teko = {}
		"kytke":
			var este: String = _teko.este
			var edessa := _portilla(id, PISTO)
			var pohja := 0.0 if este == "" and not _teko.has("ohi") else 0.017
			if t < 0.24:
				_kt = _vali(_teko.alku, edessa, smoothstep(0.0, 0.22, t))
			elif t < 0.4:
				_kt = _vali(edessa, _portilla(id, pohja), smoothstep(0.24, 0.37, t))
			if raja.call(0.38):
				if este != "":
					_teko.ohi = true
					_sano(este)
					Sfx.nappi("liike")
					_shake = maxf(_shake, 0.25)
					if not _said.has("vaara") or randf() < 0.4:
						_said.vaara = true
						_huuda("vaara", 1.0, true)
				else:
					connect_ports(_held, id)
					_vihje_t = maxf(_vihje_t, 12.0)
					if strikes < MAX_STRIKES:
						_huuda("kiinni", 0.35)
			if _teko.is_empty():
				return
			if _teko.has("ohi"):  # ei sovi: pistoke kolahtaa liitintä vasten ja palaa käteen
				_kt = _portilla(id, 0.017 + 0.006 * absf(sin((t - 0.38) * 26.0)))
				if t > 0.66:
					_teko = {}
			elif t >= 0.4:
				_puristus = 1.0 - smoothstep(0.4, 0.48, t) * 0.5
				_kt = _pois(_portilla(id, 0.0), clampf((t - 0.44) / 0.26, 0.0, 1.0), 0.09, _nosto(id))
				if t > 0.7:
					_kt_malli = ""
					_teko = {}
		"irrota":
			_puristus = 0.5 + 0.5 * smoothstep(0.24, 0.34, t)
			if t < 0.36:
				_kt = _vali(_teko.alku, _portilla(id, 0.0), smoothstep(0.0, 0.26, t))
			else:
				_kt = _vali(_portilla(id, 0.0), _portilla(id, PISTO), smoothstep(0.36, 0.5, t))
			if raja.call(0.37):
				_irrota(id)
			if t > 0.52:
				_puristus = 1.0
				_teko = {}
		"mikki":
			var tf: Transform3D = tupa.PA_MIKKI_VAPAA
			_puristus = 0.5 + 0.5 * smoothstep(0.26, 0.36, t)
			_kt = _vali(_teko.alku, tf, smoothstep(0.0, 0.28, t))
			if raja.call(0.38):
				_kj = tupa.pa_mikkijohto
				_kpaa = 1
				_held = "mic_out"
				Sfx.nappi("liike")
				_puristus = 1.0
				_teko = {}
		"kytkin":
			var osa: Node3D = tupa.pa[id].get_meta("kytkin")
			var tf := _paikka(osa)
			var paalla: bool = mix_sw if id == "mix" else amp_sw
			if _teko.has("ohi"):
				paalla = not paalla
			var kohta := Transform3D(tf.basis.orthonormalized(), tf * Vector3(0, -0.007 if paalla else 0.007, 0.004))
			var ylla := kohta.translated_local(Vector3(0, 0, 0.05))
			_puristus = 1.0  # vain etusormi suorana, muut nyrkissä
			if t < 0.34:
				_kt = _vali(_vali(_teko.alku, ylla, smoothstep(0.0, 0.24, t)), kohta, smoothstep(0.2, 0.32, t))
			else:
				_kt = _pois(kohta, clampf((t - 0.42) / 0.26, 0.0, 1.0), 0.05)
			if raja.call(0.32):
				_teko.ohi = true
				if id == "mix":
					mix_sw = not mix_sw
				else:
					amp_sw = not amp_sw
				Sfx.nappi("liike")
				_update_power()
				_nayta()
			if t > 0.68 and not _teko.is_empty():
				_kt_malli = ""
				_teko = {}
		"pois":
			_kt = _vali(_teko.alku, _piilo(), smoothstep(0.0, 0.26, t))
			if t > 0.28:
				Sfx.play("cloth", -12.0, 1.2)
				_johto_pois()
				_kt_malli = ""
				_teko = {}
		"vetäydy":
			_puristus = 1.0 - smoothstep(0.0, 0.1, t) * 0.5
			_kt = _pois(_teko.alku, clampf((t - 0.06) / 0.3, 0.0, 1.0), 0.05)
			if t > 0.36:
				_kt_malli = ""
				_teko = {}


## Johdon pää irti portista käteen: toinen pää jää kiinni.
func _irrota(id: String) -> void:
	var dst := id if conns.has(id) else _connected_to(id)
	var j: Node3D = tupa.pa_johdot[dst]
	_hot_swap_check(dst)
	var paa: int = j.paat.find(id)
	var toinen: String = j.paat[1 - paa]
	conns.erase(dst)
	tupa.pa_johdot.erase(dst)
	Sfx.nappi("liike")
	if j == tupa.pa_mikkijohto and paa == 0:  # mikin pää pysyy mikissä
		return
	j.paat[paa] = ""
	if _loppu_t >= 0.0:  # irrotus vei viimeisen hermon: johto putoaa kädestä
		if j == tupa.pa_mikkijohto:
			tupa.pa_mikki_vapaaksi()
		else:
			j.queue_free()
		return
	_kj = j
	_kpaa = paa
	_held = toinen
	tupa.pa_kiepit_paivita(j.laji if j != tupa.pa_mikkijohto else "")


## Käden esine, sormet ja kädessä olevan johdon reitti joka ruutu.
func _kasi(delta: float) -> void:
	_kumarra(delta)
	if not _teko.is_empty() and (Johto.PORTS.has(_teko.id) or _teko.laji == "kytkin"):
		_suunta = _luokka(Johto.PORTS[_teko.id][0] if Johto.PORTS.has(_teko.id) else _teko.id)
		if _teko.laji == "mikki":
			_suunta = "poyta"
	elif _veto != "":
		_suunta = "ylos"
	if _teko.is_empty() and _held != "" and _kj != null:
		var tav := _lepoasento()
		_suunta = "lepo"
		if _kohde.get("laji", "") == "portti" and _matka.is_empty() and _connected_to(_kohde.id) == "" and _kohde.id != _held:
			var luo := _portilla(_kohde.id, PISTO + 0.035)
			tav = _vali(tav, luo, 0.72 * clampf(0.62 / luo.origin.distance_to(eye), 0.0, 1.0))
			_suunta = _luokka(Johto.PORTS[_kohde.id][0])
		if not _matka.is_empty():  # siirtyessä käsi ja pistoke tulevat vartalon mukana, eivät jää jälkeen
			_kt = _cam.transform * _kam_ed.affine_inverse() * _kt
		_kt = _vali(_kt, tav, 1.0 - exp(-13.0 * delta))
	elif _veto != "":
		_kt = _vali(_kt, _liukuasento(_veto), 1.0 - exp(-24.0 * delta))
		_puristus = 1.0
	if _kj != null:
		_kj.pistokkeet[_kpaa].transform = _kt if _kj.paat[_kpaa] == "" else _portti(_kj.paat[_kpaa])
		var ala := _silma + _omat.katse() * Vector3(-0.1, -0.62 if _asema != 1 else -0.5, -0.12)
		if _kj.paat[0] == "" and _kj.paat[1] == "":
			_kj.pistokkeet[1 - _kpaa].transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), ala + Vector3(0, -0.4, 0))
			_kj.irti(ala)
		elif not (_teko.get("laji", "") == "aloita"):
			_kj.reitita(tupa.pa, _kasireitti(ala, _kpaa))
		else:
			_kj.pistokkeet[1 - _kpaa].transform = _piilo()
			_kj.reitita(tupa.pa, _kasireitti(ala, 1 - _kpaa))
	if _kt_malli == "":
		_ote_nyt = {}
		_omat.paivita(_kumarrus(), {})
		return
	var o := _ote_kohti(_ote(_kt_malli, _suunta), delta)
	if _puristus < 0.99:
		o = {"rots": _avattu(o.rots, _puristus), "kasi": o.kasi, "kyynar": o.kyynar}
	_omat.paivita(_kumarrus(), {"_r": [o, _kt]})


## Ote auki painolla w: vain peukalo (ja hieman etusormi) päästää irti. Muut sormet pysyvät nyrkissä: suoriksi ojentuessaan ne
## painuisivat pöydän tai laitteen sisään, kun käsi on vielä liittimen vieressä (V-867).
const PEUKALO_AUKI := 0.55  # osuus täydestä avautumisesta: irrottamiseen riittää muutama millimetri
const ETU_AUKI := 0.2


func _avattu(rots: Dictionary, w: float) -> Dictionary:
	var peukalo := Ote.osittain(_omat.hahmo, rots, lerpf(1.0, w, PEUKALO_AUKI))
	var etu := Ote.osittain(_omat.hahmo, rots, lerpf(1.0, w, ETU_AUKI))
	var out := rots.duplicate()
	for i: int in rots:
		var luu: String = _omat.hahmo.skeleton.get_bone_name(i)
		if luu.begins_with("thumb"):
			out[i] = peukalo[i]
		elif luu.begins_with("index"):
			out[i] = etu[i]
	return out


## Selän kumarrus kohteen mukaan. Pöydällä ja päätteellä selkä on melkein pystyssä: syvässä kumarruksessa käsi pitäisi nostaa pään yli,
## ja olkapään raja jättäisi sen 5-10 cm vajaaksi. Lattian jatkojohto ja hartioiden korkeudella oleva kaiutin vaativat enemmän.
const KUMARRUS := {"ylos": 0.2, "poyta": 0.2, "vaaka": 0.2, "jj": 0.4, "kaiutin": 0.6}
const NOJA := {"ylos": 0.85, "poyta": 0.85, "jj": 0.9}  # käsivarren ojennus enintään (osuus mitasta): kyynärpäähän jää varaa hengitysliikkeelle


func _kumarrus() -> float:
	return _kum


func _kumarruksen_kohde() -> float:
	if _teko.is_empty() and _veto == "" and _suunta == "lepo":  # kannettu pistoke on silmien edessä: selkä pystyssä
		return clampf((-_pitch - 0.2) * 0.5, 0.0, 0.3)
	return KUMARRUS.get("kaiutin" if _asema in [0, 3] else _suunta, 0.3)


func _kumarra(delta: float) -> void:
	_kum = lerpf(_kum, _kumarruksen_kohde(), _seuranta(delta))
	# Pistoketta kantaessa koko vartalo kääntyy katseen mukana, laitteella työskennellessä vain osittain.
	_omat.kaanto = lerpf(_omat.kaanto, 1.0 if _teko.is_empty() and _veto == "" and _suunta == "lepo" else 0.6, _seuranta(delta))


## Kämmen ja kyynärvarsi kapselina [alku, loppu, säde], jota muut johdot väistävät ([] = käsi ei ole esillä).
func _kaden_kapseli() -> Array:
	if _kt_malli == "":
		return []
	var h: Node3D = _omat.hahmo
	var ranne: Vector3 = h.transform * h.bone_position("hand_r")
	return [h.transform * h.bone_position("middle_01_r"), ranne.lerp(h.transform * h.bone_position("lowerarm_r"), 0.6), 0.05]


## Vartalo seuraa kättä pehmeästi, mutta on aina perillä ennen kuin käsi koskee liittimeen (myös hitaalla ruudunpäivityksellä).
func _seuranta(delta: float) -> float:
	var u := 1.0 - exp(-14.0 * delta)
	return maxf(u, smoothstep(0.1, 0.28, float(_teko.t))) if not _teko.is_empty() and not _tyokohta().is_empty() else u


func _kasireitti(ala: Vector3, paa: int) -> Dictionary:
	var a: Dictionary = ASEMAT[_asema]
	var solmu: String = a.solmu
	if not _matka.is_empty() and float(_matka.t) < 0.8:
		solmu = ASEMAT[_matka.mista].solmu
	var s: Vector3 = Johto.SOLMUT[solmu][0]
	var h: Array = _kj.hanta(paa)
	var kaari: Array = Johto.kaari(h[0], h[1], ala)
	kaari.reverse()
	return {"solmu": solmu, "pisteet": [Vector3(lerpf(s.x, ala.x, 0.6), maxf(ala.y - 0.16, s.y + 0.03), lerpf(s.z, ala.z, 0.6)), ala.lerp(h[0], 0.4) + Vector3(0, -0.06, 0)] + kaari}


# --- Käyttöliittymä ----------------------------------------------------------------------------------------------------

func _ruudulla(p: Vector3) -> Vector2:
	return _cam.unproject_position(to_global(p))


func _kohteen_nimi() -> String:
	match _kohde.laji:
		"portti":
			var kiinni := _connected_to(_kohde.id)
			var nimi: String = Johto.PORTS[_kohde.id][4]
			if _kohde.id == _held:
				return nimi + "  ·  johto alkaa tästä"
			return nimi + ("  ·  irrota" if kiinni != "" else "")
		"kytkin":
			var paalla: bool = mix_sw if _kohde.id == "mix" else amp_sw
			return "%s: virta %s" % [LAITTEET[_kohde.id][0], "pois" if paalla else "päälle"]
		"liuku":
			return "MASTER" if _kohde.id == "master" else "Kanava %s%s" % [_kohde.id.substr(2), {"ch1": " · MIKKI", "ch2": " · NAUHA", "ch3": " · BASSO", "ch4": " · KITARA"}.get(_kohde.id, "")]
		"mikki":
			return "Mikin johto"
		"laite":
			return "Mene: %s" % LAITTEET[_kohde.id][0]
	return ""


func _piirra_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	var vaalea := Color(1, 0.97, 0.9)
	var esteet: Array = [Rect2(s * 0.5 - Vector2(130, 90), Vector2(260, 180))]
	if _loppu_t >= 0.0:
		var w := 620.0
		var r := Rect2(s.x / 2.0 - w / 2.0, 64, w, 76)
		MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 12, 6)
		ci.draw_string(f, r.position + Vector2(0, 53), _otsikko, HORIZONTAL_ALIGNMENT_CENTER, w, 42, Color(1.0, 0.82, 0.25) if won else Color(1.0, 0.5, 0.4))
		esteet = [r]
	elif _matka.is_empty():
		# Kädessä johto: sopivat vapaat liittimet renkaina.
		if _held != "" and _teko.is_empty():
			for id: String in Johto.PORTS:
				if Johto.PORTS[id][0] in ASEMAT[_asema].laitteet and _este(_held, id) == "":
					var q := _ruudulla(_portti(id).origin)
					ci.draw_arc(q, 17.0 + 1.5 * sin(_t * 5.0), 0.0, TAU, 28, Color(0, 0, 0, 0.5), 4.0, true)
					ci.draw_arc(q, 17.0 + 1.5 * sin(_t * 5.0), 0.0, TAU, 28, Color(0.75, 1.0, 0.7, 0.9), 2.0, true)
		if not _kohde.is_empty() and _teko.is_empty() and _veto == "":
			var teksti := _kohteen_nimi()
			var w := f.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 26.0
			var q := _ruudulla(_kohde.p)
			if _kohde.laji != "laite":
				ci.draw_arc(q, 21.0, 0.0, TAU, 30, Color(0, 0, 0, 0.55), 5.0, true)
				ci.draw_arc(q, 21.0, 0.0, TAU, 30, Color(1.0, 0.85, 0.35), 2.5, true)
			var r := Rect2(clampf(q.x - w / 2.0, 12.0, s.x - w - 12.0), q.y - 68.0 if q.y > 150.0 else q.y + 36.0, w, 32)
			MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.85), 8)
			ci.draw_string(f, r.position + Vector2(13, 22), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, vaalea)
			esteet.append(r)
		MG.box(ci, Rect2(20, 12, f.get_string_size(ASEMAT[_asema].nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 24, 30), Color(0.08, 0.07, 0.06, 0.75), 8)
		ci.draw_string(f, Vector2(32, 33), ASEMAT[_asema].nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, vaalea)
	if _loppu_t < 0.0 and _mix_live and _amp_live and path_ok():
		esteet.append(_piirra_mittari(ci, s, f, vaalea))
	if _viesti_t > 0.0 and _loppu_t < 0.0:
		var w := f.get_string_size(_viesti, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 40.0
		var r := Rect2(s.x / 2.0 - w / 2.0, s.y - 128, w, 42)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, r.position + Vector2(0, 28), _viesti, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))
		esteet.append(r)
	if _loppu_t >= 0.0:
		esteet.append(Rect2(s.x / 2.0 - 310.0, 56.0, 620.0, 90.0))  # loppuotsikko
		if won and _santtu != null:  # taputtava Santtu näkyy kokonaan, kupla viereen
			var hp: Array = ["Head", "upperarm_l", "upperarm_r", "hand_l", "hand_r", "calf_l", "calf_r"].map(func(l: String) -> Vector3:
				return _santtu.global_transform * (_santtu.bone_position(l) as Vector3))
			hp.append(hp[0] + Vector3(0, 0.22, 0))
			esteet.append(Huutelu.este(_cam, hp, 14.0, s))
	if _huutelu.nakyy():
		_huutelu.piirra(ci, _cam, esteet, "%d%s" % [_asema, _loppu_t >= 0.0])


## Tasomittari ruudun oikeassa reunassa: sama asteikko kuin mikserin ledeissä, vihreä alue ja pitoaika.
func _piirra_mittari(ci: Control, s: Vector2, f: Font, vaalea: Color) -> Rect2:
	var r := Rect2(s.x - 86, s.y * 0.26, 30, 270)
	var tausta := Rect2(r.position - Vector2(26, 12), r.size + Vector2(52, 52))
	MG.box(ci, tausta, Color(0.08, 0.07, 0.06, 0.82), 10)
	for k in 18:
		var v := (k + 0.5) / 18.0
		var c := Color(1.0, 0.15, 0.08) if v > CLIP else (Color(0.2, 0.95, 0.3) if v >= GREEN.x and v <= GREEN.y else Color(1.0, 0.72, 0.15))
		ci.draw_rect(Rect2(r.position.x, r.end.y - (k + 1) * 15.0 + 2, r.size.x, 11), c if v <= out_level else c.darkened(0.78))
	var y1 := r.end.y - GREEN.y * 270.0
	var y0 := r.end.y - GREEN.x * 270.0
	ci.draw_rect(Rect2(r.position.x - 9, y1, 4, y0 - y1), Color(0.2, 0.95, 0.3))
	ci.draw_rect(Rect2(r.end.x + 5, y0 - (y0 - y1) * clampf(_hold / WIN_HOLD, 0.0, 1.0), 4, (y0 - y1) * clampf(_hold / WIN_HOLD, 0.0, 1.0)), Color.WHITE)
	ci.draw_string(f, Vector2(tausta.position.x, r.end.y + 26), "TASO", HORIZONTAL_ALIGNMENT_CENTER, tausta.size.x, 15, vaalea)
	return tausta


# --- Äänet -------------------------------------------------------------------------------------------------------------

func _soitin(st: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = st
	p.volume_db = -80.0
	add_child(p)
	p.play()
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
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = samples.size()
	return w


## Kierron vinkuna: puhdas korkea ääni, jonka jaksot mahtuvat tasan silmukkaan.
static func _vinkuna(freq: float, secs: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * secs)
	var f := roundf(freq * secs) / secs
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var t := float(i) / rate
		s[i] = 0.6 * sin(TAU * f * t) + 0.15 * sin(TAU * f * 2.0 * t)
	return _wav(s, rate)


## Rätinä: harvoja naksahduksia kohinassa.
static func _ratina(secs: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * secs)
	var s := PackedFloat32Array()
	s.resize(n)
	var burst := 0
	for i in n:
		if burst <= 0 and randf() < 0.004:
			burst = randi_range(40, 400)
		s[i] = (randf() * 2.0 - 1.0) * (0.8 if burst > 0 else 0.05)
		burst -= 1
	return _wav(s, rate)


## Peliohjaimen poikkeukset (syote.gd): ristiohjain siirtää liukua, tatin työntö siirtyy asemalta toiselle.
func ohjaimen_asettelu() -> Dictionary:
	return {"ristikko": "rulla"}
