extends Node3D
## Rantajalkapallo (#250 P19) Kalajoen Hiekkasärkkien omalla kentällä (retki_kalajoki.gd, jonka lapseksi peli lisätään ja
## jonka mitat, pallon, vastustajan, järjestäjän ja katsojat se lainaa). Yksi yhtä vastaan, ensin kolmeen maaliin (WIN_AT).
## Ohjaus asetusten näppäimillä: liike joka suuntaan, juoksu (kuluttaa kuntoa, hiekka painaa), toiminto = potku (pidä pohjassa:
## kovempi ja korkeampi, yli LIIKAA nousee yli maalin), hyppy = pallon kanssa nosto ilmaan, muuten hyppy ja pusku.
## Potku ilmassa olevaan palloon on lentopotku (kovempi). Suunta: liikesuunta, ja maalia kohti potkaistessa ylös tai alas
## painaminen valitsee kulman. Maaleissa on vahdit: ne seuraavat palloa viiveellä, ottavat hitaan pallon kiinni ja torjuvat
## kovan, joten maali syntyy kulmaan, lentopotkulla tai puskulla. Vahti heittää kiinni saamansa pallon omalleen. Vastustajalta riistetään potkaisemalla pallo tai pysymällä kiinni. Rajan yli mennyt pallo
## annetaan toiselle (päätyrajalta vahdille), maalin jälkeen aloittaa päästänyt. mount lopettaa kesken (finished(false, ...)).
## Kehys: origo = kentän keskipiste, +X = pelaajan hyökkäyssuunta, -Z = meri, +Z = kamera. Pallon hyppy ja vieriminen
## kuolevat hiekkaan nopeasti, siksi ilmapeli kannattaa kuten oikeassa rantafutiksessa.
## Testi ja tasapaino: bot = true pelaa pelaajan puolesta, simuloi(n) pelaa otteluita ilman ruutua.

signal finished(won: bool, my_score: int, ai_score: int)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Paikka := preload("res://scripts/retki_kalajoki.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Huutelu := preload("res://scripts/huutelu.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const WIN_AT := 3
const PX := Paikka.PUOLI.x
const PZ := Paikka.PUOLI.y
const MH := Paikka.MAALI_H
const MZ := Paikka.MAALI_HZ
const R := Paikka.PALLO_R
const KEVYT := 9.81
const JUOKSU := [3.5, 3.25]  # pelaaja, vastustaja (m/s hiekassa)
const SPURTTI := [4.9, 4.35]
const KIIHTYVYYS := 15.0
const SADE := 0.3  # vartalon säde
const VALI := 0.78  # hahmojen pienin väli: juoksuasennon kädet ja polvet mahtuvat
const PITUUS := 1.78
const HYPPY := 4.3
const ULOTTUU := 0.9  # potkun ulottuma pallon keskipisteeseen (m)
const LATAUS_S := 0.75
const LIIKAA := 0.86  # tätä kovempi lataus nostaa pallon yli
const POTKU_S := 0.34
const OSUMA_S := 0.1  # jalka on pallossa
const ASKEL := 1.0 / 120.0
const VAHTI_X := Paikka.VAHTI_X
const VAHTI_NOPEUS := [1.7, 3.1]  # paikanotto ja torjuntaan liukuminen (m/s)
const VAHTI_VIIVE := 0.2  # reaktio laukaukseen (s)
const KIINNI := 0.4  # vahti saa pallon syliin, jos se tulee näin läheltä (m) ...
const TORJUU := 0.78  # ... ja sormenpäillä vielä tältä etäisyydeltä
const KULMA := 24.0  # kameran korkeuskulma kentän keskelle (astetta)
const FOV := 36.0
const PANOROINTI := 1.9  # kameran sivuliike pallon mukana (m)
const JALKIA := 420
const NIMET := ["SINÄ", "PAIKALLINEN"]
const TAULU := Color(0.12, 0.3, 0.45)
const KERMA := Color(0.99, 0.95, 0.8)
const KULTA := Color(0.9, 0.75, 0.35)
const INK := Color(0.1, 0.08, 0.06)
const HUUDOT := {
	"alku": [["", "Hiekka tappaa vierivän pallon. Pelaa ilmassa!"], ["", "Kolmeen maaliin, reilu peli!"], ["", "No niin, näytäppä mitä osaat!"]],
	"yli": [["", "Liikaa voimaa! Päästä irti aikaisemmin."], ["", "Se meni Ruotsiin asti!"]],
	"oma": [["", "Hyvä! Hyvä!"], ["", "Noin sitä pittää!"], ["", "Komia maali!"]],
	"vastus": [["", "Pysy pallon ja oman maalin välissä!"], ["", "Ei se mittään, uuella yrityksellä!"], ["", "Potkase siltä pallo pois!"]],
	"nosto": [["", "Nosta pallo ilmaan ja puske!"], ["", "Hieno nosto, perään!"]],
	"kulma": [["", "Kulmaan! Tähtää kulmaan!"], ["", "Paikka auki, vejä!"]],
	"puolusta": [["", "Mee väliin, mee väliin!"], ["", "Kiinni siihen!"]],
	"torjunta": [["", "Vahti on hereillä! Kulmaan pittää."], ["", "Komia torjunta!"], ["", "Nosta ilmaan, siitä se ei ehi!"]],
	"vasy": [["", "Hiekka vie jalat. Hölkkää välillä!"]],
}

var bot := false
var nopea := false  # simulointi: ei solmuja, ääniä eikä kameraa
var testi := false  # testi ohjaa: _ohj
var _ohj := {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}

var _phase := "alku"  # alku | peli | maali | ulkona | loppu
var _t := 0.0
var _score := [0, 0]
var _pl: Array[Dictionary] = []
var _pallo := Vector3(0, 3.2, 0)
var _pv := Vector3.ZERO
var _omistaja := -1
var _viimeksi := -1
var _paine := 0.0  # kauanko vastustaja on ollut kiinni pallollisessa
var _jatko: Array = []  # rajan yli: [saaja, pallon paikka]
var _aloittaja := -1
var _maalintekija := -1
var _mv: Array[Dictionary] = []  # maalivahdit: oma (x < 0) ja vastustajan
var _vahdilla := -1  # kumman vahdin sylissä pallo on
var _pito := 0.0
var _laukaus_t := 9.0  # aikaa edellisestä kosketuksesta
var _rng := RandomNumberGenerator.new()
var _loppunut := false
var _tilasto := {"potkut": [0, 0], "puskut": [0, 0], "lento": [0, 0], "ulos": 0, "tolppa": 0, "riistot": [0, 0], "torjunnat": [0, 0], "aika": 0.0}
var _viesti := ""
var _viesti_t := 0.0

var _rt: Node3D
var _hahmo: Array[Node3D] = []
var _pyori := Basis.IDENTITY
var _cam: Camera3D
var _cam_d := 10.6
var _cam_x := 0.0
var _ui: CanvasLayer
var _root: Control
var _keys: Control
var _huutelu := Huutelu.new()
var _jaljet: MultiMeshInstance3D
var _jalki := 0
var _rengas: MeshInstance3D
var _kasa: Node3D
var _tarina := 0.0


func _init() -> void:
	_rng.randomize()
	for i in 2:
		_mv.append({"z": 0.0, "vz": 0.0, "nako": Vector2.ZERO, "ohi": false, "torjunta": 0.0, "kohta": Vector3.ZERO})
		_pl.append({"p": Vector2(-2.4 if i == 0 else 2.4, 0.0), "v": Vector2.ZERO, "y": 0.0, "vy": 0.0, "face": Vector2(1.0 if i == 0 else -1.0, 0.0),
			"lataus": -1.0, "potku": 0.0, "teho": 0.0, "suunta": Vector2.ZERO, "osui": true, "cd": 0.0, "kunto": 1.0, "aika": 0.0, "matka": 0.0,
			"jalka": 1.0, "hyppy_ed": false, "potku_ed": false,
			"aly": {"t": 0.0, "kohde": Vector2.ZERO, "spurtti": false, "teho": -1.0, "kulma": 0.0, "raja": 4.4, "hyppy": false}})


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_rt = get_parent()
	_rt.peli(true)
	position = Paikka.KENTTA
	_hahmot()
	_kasa_vaatteet()
	_jalkiverkko()
	_rengas = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.27
	tm.outer_radius = 0.32
	tm.rings = 32
	tm.ring_segments = 4
	_rengas.mesh = tm
	_rengas.scale.y = 0.15
	_rengas.material_override = B.unshaded(Color(1, 1, 1, 0.75))
	(_rengas.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rengas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rengas.visible = false
	add_child(_rengas)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.far = 3000.0
	add_child(_cam)
	_cam.make_current()
	_rajaa()
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_piirra)
	_ui.add_child(_root)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_ui.add_child(_keys)
	_huutelu.rivit = HUUDOT
	_huutelu.yla_raja = 78.0  # katsojat ovat kuvan yläosassa: kupla mahtuu heidän ylleen, viestikyltti on esteissä
	_huutelu.huutelijat = [{"nimi": "Järjestäjä", "paikka": _suu(_rt.jarjestaja())}]
	for ch: Node3D in _rt.katsojat():
		_huutelu.huutelijat.append({"nimi": "Katsoja", "paikka": _suu(ch)})
	_sano("Ensin kolmeen maaliin voittaa", 2.4)
	Sfx.play("alert", -6.0, 1.6)  # järjestäjän pilli
	_huutelu.huuda("alku")
	_nayta(0.0)


func _exit_tree() -> void:
	if is_instance_valid(_rt) and _rt.is_inside_tree():
		_rt.peli(false)


static func _suu(ch: Node3D) -> Vector3:
	return ch.global_position + Vector3(0, 1.55, 0)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		_lopeta(false)
		get_viewport().set_input_as_handled()


func _lopeta(voitto: bool) -> void:
	if _loppunut:
		return
	_loppunut = true
	# Kävelijä jää siihen, mihin peli päättyi.
	var w: Node3D = _rt.walker
	w.position = Paikka.KENTTA + Vector3(clampf(_pl[0].p.x, -5.0, 5.0), 0, clampf(_pl[0].p.y, -1.6, 2.4))
	if Vector2(w.position.x - Paikka.VASTUSTAJA.x, w.position.z - Paikka.VASTUSTAJA.z).length() < 0.8:
		w.position.z += 1.0
	finished.emit(voitto, _score[0], _score[1])
	queue_free()


func _sano(t: String, s := 1.6) -> void:
	_viesti = t
	_viesti_t = s


func _aani(n: String, db := 0.0, kork := 1.0) -> void:
	if not nopea:
		Sfx.play(n, db, kork)


# --- Kulku ----------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _loppunut:
		return
	delta = minf(delta, 0.05)
	_viesti_t = maxf(0.0, _viesti_t - delta)
	_huutelu.askel(delta)
	if not testi:
		if Input.is_action_just_pressed("mount") and _tarina > 0.3:
			_lopeta(false)
			return
		if _phase == "loppu" and _t > 0.8 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
			_lopeta(_score[0] > _score[1])
			return
		_ohj = {"liike": Input.get_vector("left", "right", "forward", "back"), "spurtti": Input.is_action_pressed("sprint"),
			"potku": Input.is_action_pressed("interact") and _tarina > 0.4, "hyppy": Input.is_action_pressed("jump")}
	_tarina += delta
	kulje(delta)
	_nayta(delta)


## Pelin aika eteenpäin tasaisin askelin (sama tulos ruudunpäivityksestä riippumatta).
func kulje(delta: float) -> void:
	var n := maxi(1, roundi(delta / ASKEL))
	for k in n:
		_askella(delta / n)


func _askella(dt: float) -> void:
	_t += dt
	match _phase:
		"alku":
			if _t > 1.5:
				_phase = "peli"
				_t = 0.0
		"peli":
			_tilasto.aika += dt
			for i in 2:
				var ohj: Dictionary = _aly(i, dt) if i == 1 or bot else _ohj
				_liiku(i, ohj, dt)
				_vahti(i, dt)
			_erilleen()
			_pallo_askel(dt)
		"maali":
			for i in 2:
				_liiku(i, {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}, dt)
			_verkossa(dt)
			if _t > 2.1:
				if _score.max() >= WIN_AT:
					_phase = "loppu"
					_t = 0.0
					_voitto()
				else:
					_aloita(_aloittaja)
		"ulkona":
			for i in 2:
				_liiku(i, {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}, dt)
			_vapaa_pallo(dt)
			if _t > 0.95:
				_rajalta()
		"loppu":
			for i in 2:
				_liiku(i, {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}, dt)


## Aloitus keskeltä: i saa pallon.
func _aloita(i: int) -> void:
	_phase = "peli"
	_vahdilla = -1
	for m in _mv:
		m.ohi = false
	_t = 0.0
	_omistaja = i
	_viimeksi = i
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		_pl[k].p = Vector2(-s * (0.55 if k == i else 2.6), 0.0)
		_pl[k].v = Vector2.ZERO
		_pl[k].y = 0.0
		_pl[k].vy = 0.0
		_pl[k].face = Vector2(s, 0)
		_pl[k].lataus = -1.0
		_pl[k].potku = 0.0
		_pl[k].cd = 0.0 if k == i else 0.6
	_pallo = Vector3(0, R, 0)
	_pv = Vector3.ZERO


func _liiku(i: int, o: Dictionary, dt: float) -> void:
	var p := _pl[i]
	p.cd = maxf(0.0, p.cd - dt)
	var ilmassa: bool = p.y > 0.0 or p.vy > 0.0
	# Potku: painaminen lataa, irrotus potkaisee.
	if o.potku and not p.potku_ed and p.potku <= 0.0:
		p.lataus = 0.0
	if p.lataus >= 0.0:
		p.lataus = minf(1.0, p.lataus + dt / LATAUS_S)
		if not o.potku:
			p.teho = p.lataus
			p.lataus = -1.0
			p.potku = POTKU_S
			p.osui = false
			p.suunta = o.liike
			p.jalka = _potkujalka(i)
	p.potku_ed = o.potku
	if p.potku > 0.0:
		p.potku = maxf(0.0, p.potku - dt)
		if not p.osui and p.potku <= POTKU_S - OSUMA_S and p.potku > 0.08 and _ulottuu(i):
			p.osui = true
			_potkaise(i)
	# Liike: hiekka hidastaa, spurtti vie kuntoa.
	var liike: Vector2 = (o.liike as Vector2).limit_length(1.0)
	var nopeus: float = JUOKSU[i]
	if o.spurtti and p.kunto > 0.04 and liike.length() > 0.2 and p.lataus < 0.0:
		nopeus = SPURTTI[i]
		p.kunto = maxf(0.0, p.kunto - dt / 5.0)
		if p.kunto < 0.05 and i == 0 and not nopea:
			_huutelu.huuda("vasy")
	elif not o.spurtti:
		p.kunto = minf(1.0, p.kunto + dt / 8.0)
	if _omistaja == i:
		nopeus *= 0.9
		p.aika += dt
	else:
		p.aika = 0.0
	if p.lataus >= 0.0:
		nopeus *= 0.55
	elif p.potku > 0.0:
		nopeus *= 0.35
	if not ilmassa:
		p.v = (p.v as Vector2).move_toward(liike * nopeus, KIIHTYVYYS * dt)
	# Hyppy, pallon kanssa nosto.
	if o.hyppy and not p.hyppy_ed and not ilmassa and p.potku <= 0.0:
		if _omistaja == i:
			_omistaja = -1
			_viimeksi = i
			p.cd = 0.34
			p.lataus = -1.0
			_pv = Vector3(p.face.x * 0.7 + p.v.x * 0.75, 5.6, p.face.y * 0.7 + p.v.y * 0.75)
			_pallo.y = maxf(_pallo.y, R + 0.05)
			_hiekkaa(_pallo, 8, 1.8)
			_aani("isku", -13.0, 1.25)
			if i == 0 and not nopea:
				_huutelu.huuda("nosto", 0.5)
		else:
			p.vy = HYPPY
			_hiekkaa(Vector3(p.p.x, 0, p.p.y), 6, 1.4)
	p.hyppy_ed = o.hyppy
	if p.vy != 0.0 or p.y > 0.0:
		p.vy -= KEVYT * dt
		p.y += p.vy * dt
		if p.y <= 0.0:
			p.y = 0.0
			p.vy = 0.0
			p.v *= 0.6
			_hiekkaa(Vector3(p.p.x, 0, p.p.y), 7, 1.5)
			_jata_jalki(Vector2(p.p.x, p.p.y), p.face, 1.35)
	p.p += p.v * dt
	p.p.x = clampf(p.p.x, -PX + 0.25, PX - 0.25)
	p.p.y = clampf(p.p.y, -PZ - 0.35, PZ + 0.35)
	# Suunta: potkua ladatessa tähtäyksen, muuten juoksun mukaan.
	var kohti: Vector2 = p.v
	if p.lataus >= 0.0:
		kohti = _tahtays(i, o.liike)
	elif _omistaja != i and liike.length() < 0.1 and _phase == "peli":
		kohti = Vector2(_pallo.x, _pallo.z) - p.p
	if kohti.length() > 0.35 and p.potku <= 0.0:
		var k: float = lerp_angle((p.face as Vector2).angle(), kohti.angle(), 1.0 - exp(-dt * 11.0))
		p.face = Vector2.from_angle(k)
	p.matka += (p.v as Vector2).length() * dt


## Kumpi jalka on pallon puolella.
func _potkujalka(i: int) -> float:
	var f: Vector2 = _pl[i].face
	var d: Vector2 = Vector2(_pallo.x, _pallo.z) - _pl[i].p
	return 1.0 if d.dot(Vector2(-f.y, f.x)) >= -0.02 else -1.0


func _erilleen() -> void:
	var d: Vector2 = _pl[1].p - _pl[0].p
	var l := d.length()
	if l < VALI:
		var n := d / l if l > 0.001 else Vector2(1, 0)
		_pl[0].p -= n * (VALI - l) * 0.5
		_pl[1].p += n * (VALI - l) * 0.5
	# Vahdin läpi ei juosta.
	for p in _pl:
		for k in 2:
			var e: Vector2 = p.p - Vector2(_puoli(k) * VAHTI_X, _mv[k].z)
			if e.length() < VALI:
				p.p += (e.normalized() if e.length() > 0.001 else Vector2(-_puoli(k), 0)) * (VALI - e.length())
		p.p.x = clampf(p.p.x, -PX + 0.25, PX - 0.25)


# --- Pallo ----------------------------------------------------------------------------------------------------------

func _ulottuu(i: int) -> bool:
	var p := _pl[i]
	var d: Vector2 = Vector2(_pallo.x, _pallo.z) - p.p
	if _omistaja == i:
		return true
	return d.length() <= ULOTTUU and _pallo.y - p.y <= 1.2 and (d.length() < 0.35 or d.normalized().dot(p.face) > -0.3)


## Potkun suunta: maalia kohti painettaessa (tai ilman suuntaa) kulma valitaan ylös/alas, muuten vapaa suunta.
func _tahtays(i: int, liike: Vector2) -> Vector2:
	var s := 1.0 if i == 0 else -1.0
	var p := _pl[i]
	var l: Vector2 = liike if liike.length() > 0.1 else Vector2.ZERO
	var kohti: bool = l.x * s > 0.15 or (l == Vector2.ZERO and p.face.x * s > -0.3)
	if kohti:
		var z := 0.0 if absf(l.y) < 0.15 else signf(l.y) * (MZ - 0.42)
		return (Vector2(PX * s, z) - Vector2(_pallo.x, _pallo.z)).normalized()
	return l.normalized() if l != Vector2.ZERO else p.face


func _potkaise(i: int) -> void:
	var p := _pl[i]
	var teho: float = p.teho
	var lento := _pallo.y > 0.55 and _omistaja != i
	if _omistaja == 1 - i:
		_tilasto.riistot[i] += 1
		_pl[1 - i].cd = 0.55
	var d := _tahtays(i, p.suunta).rotated(deg_to_rad(_rng.randfn(0.0, lerpf(1.2, 3.4, teho) * (1.0 if i == 0 else 1.35))))
	var v := lerpf(5.2, 12.2, teho) * (1.18 if lento else 1.0)
	var ylos := lerpf(0.9, 4.3, teho) + maxf(0.0, teho - LIIKAA) / (1.0 - LIIKAA) * 3.4
	if lento:
		ylos = ylos * 0.55 - 0.4 * _pallo.y
		_tilasto.lento[i] += 1
	_pv = Vector3(d.x * v, ylos, d.y * v)
	_pallo.y = maxf(_pallo.y, R + 0.02)
	_omistaja = -1
	_viimeksi = i
	_paine = 0.0
	_uusi_laukaus()
	p.cd = 0.4
	_tilasto.potkut[i] += 1
	_hiekkaa(Vector3(_pallo.x, 0, _pallo.z), 10 + int(14 * teho), 1.8 + 1.8 * teho, d)
	_aani("isku", lerpf(-12.0, -4.0, teho), 0.92 if not lento else 1.05)


func _puske(i: int) -> void:
	var p := _pl[i]
	var d := _tahtays(i, (_ohj.liike as Vector2) if i == 0 and not bot else Vector2(1.0 if i == 0 else -1.0, _pl[i].aly.kulma))
	_pv = Vector3(d.x * 8.6, 0.7, d.y * 8.6)
	_viimeksi = i
	_uusi_laukaus()
	p.cd = 0.5
	_tilasto.puskut[i] += 1
	_aani("isku", -8.0, 1.2)


func _uusi_laukaus() -> void:
	_laukaus_t = 0.0
	for m in _mv:
		m.ohi = false


# --- Maalivahdit ----------------------------------------------------------------------------------------------------

static func _puoli(i: int) -> float:
	return -1.0 if i == 0 else 1.0


## Vahti i: paikka pallon ja maalin välissä, laukaukseen liuku viiveen jälkeen, kiinniotto, torjunta ja heitto omalle.
func _vahti(i: int, dt: float) -> void:
	var m := _mv[i]
	var s := _puoli(i)
	if i == 0:
		_laukaus_t += dt
	m.torjunta = maxf(0.0, m.torjunta - dt)
	m.nako = (m.nako as Vector2).lerp(Vector2(_pallo.x, _pallo.z), 1.0 - exp(-dt * 5.0))
	var kohde: float = clampf(m.nako.y * 0.55, -MZ + 0.45, MZ - 0.45)
	var nopeus: float = VAHTI_NOPEUS[0]
	if _omistaja < 0 and _vahdilla < 0 and _pv.x * s > 2.5 and _laukaus_t > VAHTI_VIIVE:
		var t := (s * VAHTI_X - _pallo.x) / _pv.x
		if t > 0.0 and t < 1.6:
			kohde = clampf(_pallo.z + _pv.z * t, -MZ + 0.2, MZ - 0.2)
			nopeus = VAHTI_NOPEUS[1]
	if m.torjunta > 0.15 or _vahdilla == i:
		nopeus = 0.0
	var ed: float = m.z
	m.z = move_toward(m.z, kohde, nopeus * dt)
	m.vz = (m.z - ed) / dt
	if _vahdilla == i:
		_pito -= dt
		_pallo = Vector3(s * (VAHTI_X - 0.36), 1.12, m.z)
		_pv = Vector3.ZERO
		if _pito <= 0.0:
			_heita(i)
		return
	if _vahdilla >= 0 or _phase != "peli":
		return
	var d := Vector2(_pallo.x - s * VAHTI_X, _pallo.z - m.z)
	# Vierivä tai kuljetettu pallo vahdin jaloissa.
	if d.length() < 0.62 and _pallo.y < 0.7 and Vector2(_pv.x, _pv.z).length() < 5.5 and _omistaja != i:
		_syliin(i)
		return
	if _omistaja >= 0 or m.ohi or absf(d.x) > 0.3 or _pv.x * s <= 0.5:
		return
	if _pallo.y > 1.72:  # vahdin yli
		return
	var dz := absf(d.y)
	var ulottuu := TORJUU - maxf(0.0, _pallo.y - 0.9) * 0.3
	m.ohi = true
	if dz < KIINNI:
		if _pv.length() < 9.5:
			_syliin(i)
		else:
			_torju(i, 1.0)
	elif dz < ulottuu and _rng.randf() < 0.7:
		_torju(i, 0.6)


func _syliin(i: int) -> void:
	if _omistaja >= 0:
		_pl[_omistaja].cd = 0.6
	_omistaja = -1
	_vahdilla = i
	_viimeksi = i
	_pito = 0.95
	_tilasto.torjunnat[i] += 1
	_mv[i].kohta = _pallo
	_aani("isku", -12.0, 0.8)
	if i == 1 and not nopea and _laukaus_t < 1.5:
		_huutelu.huuda("torjunta", 0.8)


func _torju(i: int, voima: float) -> void:
	var m := _mv[i]
	var s := _puoli(i)
	m.torjunta = 0.6
	m.kohta = _pallo
	var sivu: float = signf(_pallo.z - m.z) if absf(_pallo.z - m.z) > 0.03 else [-1.0, 1.0][_rng.randi() % 2]
	_pv = Vector3(-s * _rng.randf_range(2.2, 4.4) * voima, _rng.randf_range(1.8, 3.6), sivu * _rng.randf_range(1.2, 3.2))
	_pallo.x = s * (VAHTI_X - 0.32)
	_viimeksi = i
	_tilasto.torjunnat[i] += 1
	_aani("isku", -5.0, 0.8)
	if i == 1 and not nopea:
		_huutelu.huuda("torjunta", 0.8)


## Heitto omalle pelaajalle: kaari lasketaan niin, että pallo putoaa hänen eteensä.
func _heita(i: int) -> void:
	_vahdilla = -1
	var p := _pl[i]
	var kohti: Vector2 = p.p + p.v * 0.4
	kohti.x = clampf(kohti.x, -PX + 1.6, PX - 1.6)
	var t := 0.62 + 0.05 * absf(kohti.x - _pallo.x)
	var d := kohti - Vector2(_pallo.x, _pallo.z)
	_pv = Vector3(d.x / t, (0.4 - _pallo.y + 0.5 * KEVYT * t * t) / t, d.y / t)
	_viimeksi = i
	_uusi_laukaus()
	_mv[i].ohi = true
	_pl[1 - i].cd = maxf(_pl[1 - i].cd, 0.35)
	_aani("isku", -18.0, 1.2)


func _pallo_askel(dt: float) -> void:
	if _vahdilla >= 0:
		return
	if _omistaja >= 0:
		_kuljeta(dt)
		return
	var ennen := _pallo
	_vapaa_pallo(dt)
	# Tolpat ja rima.
	for s: float in [-1.0, 1.0]:
		for z: float in [-MZ, MZ]:
			_putkeen(Vector3(s * PX, clampf(_pallo.y, 0.0, MH), z))
		_putkeen(Vector3(s * PX, MH, clampf(_pallo.z, -MZ, MZ)))
	# Maali: maaliviivan ylitys tolppien välistä riman alta.
	if absf(_pallo.x) > PX and absf(ennen.x) <= PX:
		if absf(_pallo.z) < MZ and _pallo.y < MH:
			_maali(0 if _pallo.x > 0.0 else 1)
			return
	if absf(_pallo.x) > PX + R:
		# Maaliviivan yli ohi maalin: pallo sen puoliskon puolustajalle.
		var puolustaja := 1 if _pallo.x > 0.0 else 0
		if _viimeksi == 1 - puolustaja and _pallo.y > MH and absf(_pallo.z) < MZ + 0.6 and _viimeksi == 0 and not nopea:
			_huutelu.huuda("yli")
		_ulos(puolustaja, Vector2.INF)
		return
	if absf(_pallo.z) > PZ + R:
		_ulos(1 - _viimeksi if _viimeksi >= 0 else 0, Vector2(clampf(_pallo.x, -PX + 0.8, PX - 0.8), signf(_pallo.z) * (PZ - 0.12)))
		return
	for i in 2:
		_vartaloon(i)
	_ota_haltuun()


## Vapaa pallo: paino, ilmanvastus, hiekka syö pompun ja vierinnän.
func _vapaa_pallo(dt: float) -> void:
	_pv.y -= KEVYT * dt
	_pv *= 1.0 - 0.12 * dt
	_pallo += _pv * dt
	if _pallo.y < R:
		_pallo.y = R
		if _pv.y < -1.1:
			var isku := -_pv.y
			var h := Vector2(_pv.x, _pv.z).rotated(deg_to_rad(_rng.randfn(0.0, 4.0))) * 0.74  # epätasainen hiekka
			_pv = Vector3(h.x, isku * 0.46, h.y)
			_hiekkaa(Vector3(_pallo.x, 0, _pallo.z), int(3 + isku * 1.6), 0.5 + isku * 0.32)
			_jata_jalki(Vector2(_pallo.x, _pallo.z), Vector2(1, 0), 0.7 + isku * 0.09, true)
			_aani("isku", -26.0 + minf(isku, 7.0) * 1.6, 0.62)
		else:
			_pv.y = 0.0
	if _pallo.y <= R + 0.01 and _pv.y == 0.0:
		var h := Vector2(_pv.x, _pv.z).move_toward(Vector2.ZERO, 4.6 * dt)
		_pv = Vector3(h.x, 0, h.y)


func _putkeen(q: Vector3) -> void:
	var d := _pallo - q
	var l := d.length()
	if l >= R + 0.05 or l < 0.001:
		return
	var n := d / l
	_pallo = q + n * (R + 0.05)
	var vn := _pv.dot(n)
	if vn < 0.0:
		_pv -= 1.6 * vn * n
		if vn < -2.0:
			_tilasto.tolppa += 1
			_aani("bike_clunk", -7.0, 0.9)


func _vartaloon(i: int) -> void:
	var p := _pl[i]
	# Pusku: ilmassa, pallo pään korkeudella.
	var paa := Vector3(p.p.x, p.y + 1.68, p.p.y)
	if p.cd <= 0.0 and p.y > 0.08 and (_pallo - paa).length() < 0.62:
		_puske(i)
		return
	if p.cd > 0.0 or _pallo.y > p.y + PITUUS + R or _pallo.y < p.y - R:
		return
	var d := Vector2(_pallo.x - p.p.x, _pallo.z - p.p.y)
	var l := d.length()
	if l >= SADE + R or l < 0.001:
		return
	var n := d / l
	_pallo.x = p.p.x + n.x * (SADE + R)
	_pallo.z = p.p.y + n.y * (SADE + R)
	var suht: Vector2 = Vector2(_pv.x, _pv.z) - p.v
	var vn := suht.dot(n)
	if vn < 0.0:
		var uusi := Vector2(_pv.x, _pv.z) - n * vn * 1.25
		_pv = Vector3(uusi.x, _pv.y * 0.6, uusi.y)
		_viimeksi = i
		if vn < -3.0:
			_aani("isku", -13.0, 1.1)


func _ota_haltuun() -> void:
	if _pallo.y > 0.62:
		return
	var paras := -1
	var pd := 0.66
	for i in 2:
		var p := _pl[i]
		var d: float = (Vector2(_pallo.x, _pallo.z) - (p.p as Vector2)).length()
		if p.cd <= 0.0 and p.y <= 0.0 and p.potku <= 0.0 and d < pd and (Vector2(_pv.x, _pv.z) - (p.v as Vector2)).length() < 7.0:
			pd = d
			paras = i
	if paras >= 0:
		_omistaja = paras
		_viimeksi = paras
		_paine = 0.0


## Kuljetus: pallo jalan edessä, pienin kosketuksin; kiinni pysyvä vastustaja saa sen lopulta irti.
func _kuljeta(dt: float) -> void:
	var p := _pl[_omistaja]
	var vauhti: float = (p.v as Vector2).length()
	var kosketus := absf(sin(float(p.matka) * 1.9))
	var kohta: Vector2 = p.p + (p.face as Vector2) * ((0.74 if p.lataus >= 0.0 else 0.6) + 0.14 * kosketus * clampf(vauhti / 3.0, 0.0, 1.0))
	var ed := _pallo
	var q := Vector2(_pallo.x, _pallo.z).lerp(kohta, 1.0 - exp(-dt * 16.0))
	_pallo = Vector3(q.x, lerpf(_pallo.y, R + 0.07 * kosketus * clampf(vauhti / 4.0, 0.0, 1.0), 1.0 - exp(-dt * 14.0)), q.y)
	_pv = (_pallo - ed) / dt
	_pyorita(dt)
	var j := 1 - _omistaja
	if ((_pl[j].p as Vector2) - q).length() < 0.6 and _pl[j].y <= 0.0 and _pl[j].cd <= 0.0:
		_paine += dt
		if _paine > 0.5:
			_paine = 0.0
			_tilasto.riistot[j] += 1
			_pl[_omistaja].cd = 0.5
			_pl[j].cd = 0.12
			var d: Vector2 = ((_pl[j].p as Vector2) - (p.p as Vector2)).normalized().rotated(_rng.randf_range(-0.9, 0.9))
			_pv = Vector3(d.x * 2.6, 2.1, d.y * 2.6)
			_viimeksi = j
			_omistaja = -1
			_hiekkaa(Vector3(q.x, 0, q.y), 12, 2.0)
			_aani("isku", -12.0, 1.0)
			return
	else:
		_paine = maxf(0.0, _paine - dt * 2.0)
	if absf(q.x) > PX and absf(q.y) < MZ:  # kuljetti maaliin
		_omistaja = -1
		_pv = Vector3(p.v.x, 0, p.v.y) * 1.2
		_maali(0 if q.x > 0.0 else 1)
	elif absf(q.y) > PZ + R or absf(q.x) > PX + R:
		var i := _omistaja
		_omistaja = -1
		_ulos(1 - i, Vector2(clampf(q.x, -PX + 0.8, PX - 0.8), clampf(q.y, -PZ + 0.12, PZ - 0.12)))


func _pyorita(dt: float) -> void:
	var h := Vector3(_pv.x, 0, _pv.z)
	if h.length() > 0.05:
		_pyori = (Basis(Vector3(h.z, 0, -h.x).normalized(), h.length() * dt / R) * _pyori).orthonormalized()


func _maali(kuka: int) -> void:
	_score[kuka] += 1
	_maalintekija = kuka
	_aloittaja = 1 - kuka
	_phase = "maali"
	_t = 0.0
	for p in _pl:
		p.lataus = -1.0
	if nopea:
		return
	Sfx.play("alert", -6.0, 1.6)
	Sfx.play("coin" if kuka == 0 else "rattle_hard", -7.0)
	if kuka == 0:
		Sfx.play("aplodit", -9.0)
	_sano("MAALI!   %d – %d" % [_score[0], _score[1]], 1.9)
	_huutelu.huuda("oma" if kuka == 0 else "vastus", 1.0, true)
	var juhlijat: Array = _rt.katsojat() if kuka == 0 else (_rt.katsojat() as Array).slice(0, 1)
	Riemu.juhli(self, juhlijat, 2 if kuka == 0 else 1, 1.8, false)


func _voitto() -> void:
	if nopea:
		return
	var oma: bool = _score[0] > _score[1]
	Sfx.palaute("onnistuminen" if oma else "havio")
	Riemu.juhli(self, [_hahmo[0 if oma else 1]], 3, 3.5, false)
	if oma:
		Riemu.juhli(self, _rt.katsojat(), 3, 3.5)
		Roiskeet.konfetti3d(self, Vector3(_pl[0].p.x, 2.3, _pl[0].p.y), [Color(0.12, 0.35, 0.78), Color(0.98, 0.98, 0.95), Color(0.95, 0.75, 0.15)] as Array[Color])


## Pallo verkossa: verkko antaa periksi ja pysäyttää, pallo valahtaa hiekalle.
func _verkossa(dt: float) -> void:
	_vapaa_pallo(dt)
	var s := signf(_pallo.x)
	var syv := lerpf(Paikka.MAALI_SYV, 0.45, clampf(_pallo.y / MH, 0.0, 1.0)) - R * 0.7
	if absf(_pallo.x) > PX + syv:
		_pallo.x = s * (PX + syv)
		_pv = Vector3(-_pv.x * 0.08, _pv.y * 0.5, _pv.z * 0.4)
	if absf(_pallo.z) > MZ - R * 0.8:
		_pallo.z = signf(_pallo.z) * (MZ - R * 0.8)
		_pv.z *= -0.1
	if _pallo.y > MH - R - 0.02:
		_pallo.y = MH - R - 0.02
		_pv.y = minf(_pv.y, 0.0)
	if absf(_pallo.x) < PX + R * 0.6 and _t > 0.15:
		_pallo.x = s * (PX + R * 0.6)
		_pv.x = maxf(0.0, _pv.x * s) * s


func _ulos(saaja: int, paikka: Vector2) -> void:
	_phase = "ulkona"
	_t = 0.0
	_tilasto.ulos += 1
	_jatko = [saaja, paikka]
	for p in _pl:
		p.lataus = -1.0
	if nopea:
		return
	Sfx.play("alert", -12.0, 1.7)
	if paikka == Vector2.INF:
		_sano("Ohi maalin. " + ("Oma vahti avaa." if saaja == 0 else "Paikallisten vahti avaa."), 1.3)
	else:
		_sano("Yli rajan. " + ("Sinun pallo." if saaja == 0 else "Paikallisen pallo."), 1.3)


func _rajalta() -> void:
	var i: int = _jatko[0]
	var q: Vector2 = _jatko[1]
	var s := 1.0 if i == 0 else -1.0
	_phase = "peli"
	_t = 0.0
	for m in _mv:
		m.ohi = false
	if q == Vector2.INF:
		_omistaja = -1
		_syliin(i)
		_tilasto.torjunnat[i] -= 1
		return
	_omistaja = i
	_viimeksi = i
	_pallo = Vector3(q.x, R, q.y)
	_pv = Vector3.ZERO
	var p := _pl[i]
	p.face = Vector2(s, -signf(q.y) * (0.5 if absf(q.y) > PZ - 0.3 else 0.0)).normalized()
	p.p = q - p.face * 0.5
	p.v = Vector2.ZERO
	p.cd = 0.0
	var t := _pl[1 - i]
	var d: Vector2 = t.p - q
	if d.length() < 2.3:  # toinen väistää pallosta
		d = Vector2(s, 0) if d.length() < 0.1 else d.normalized()
		t.p = q + d * 2.3
		if absf(t.p.x) > PX - 0.3 or absf(t.p.y) > PZ:
			t.p = q + Vector2(s if absf(q.x + s * 2.3) < PX - 0.3 else -s, -0.35 * signf(q.y)).normalized() * 2.3
	t.v = Vector2.ZERO
	t.cd = 0.4


# --- Tekoäly --------------------------------------------------------------------------------------------------------

## Kohta, johon ilmassa oleva pallo putoaa (tai johon vierivä on kohta menossa).
func _putoaa() -> Vector2:
	var h := Vector2(_pallo.x, _pallo.z)
	var v := Vector2(_pv.x, _pv.z)
	if _pallo.y > R + 0.15 or _pv.y > 0.5:
		var t := (_pv.y + sqrt(maxf(0.0, _pv.y * _pv.y + 2.0 * KEVYT * maxf(0.0, _pallo.y - 0.5)))) / KEVYT
		return h + v * t
	return h + v * 0.25


func _aly(i: int, dt: float) -> Dictionary:
	var p := _pl[i]
	var a: Dictionary = p.aly
	var toinen := _pl[1 - i]
	var s := 1.0 if i == 0 else -1.0
	var pal := Vector2(_pallo.x, _pallo.z)
	var o := {"liike": Vector2.ZERO, "spurtti": false, "potku": false, "hyppy": false}
	if a.teho >= 0.0:  # potkua ladataan: tähtäys kulmaan, irrotus kun teho riittää
		o.liike = Vector2(s, a.kulma)
		o.potku = p.lataus < a.teho
		if not o.potku or (p.lataus < 0.0 and p.potku > 0.0):
			a.teho = -1.0
		return o
	a.t -= dt
	if a.t <= 0.0:
		a.t = _rng.randf_range(0.1, 0.2) if i == 0 else _rng.randf_range(0.14, 0.3)
		a.hyppy = false
		a.spurtti = false
		var matka: float = absf(PX * s - p.p.x)
		if _omistaja == i:
			var edessa: Vector2 = toinen.p - p.p
			var tiella: bool = edessa.x * s > 0.0 and edessa.x * s < 1.9 and absf(edessa.y) < 0.75
			if (matka < a.raja and (not tiella or matka < 2.2 or p.aika > 1.5)) or p.aika > 2.6:
				a.teho = clampf(0.16 + matka * 0.085 + _rng.randfn(0.0, 0.09), 0.12, 0.95)
				var vahti: float = _mv[1 - i].z
				a.kulma = -signf(vahti) if absf(vahti) > 0.12 else [-1.0, 1.0][_rng.randi() % 2]
				if _rng.randf() < 0.22:
					a.kulma = 0.0
				a.raja = _rng.randf_range(3.0, 5.4)
			elif tiella and edessa.x * s < 1.25 and _rng.randf() < 0.3:
				a.hyppy = true  # nosto vastustajan yli
			else:
				var ohi := 0.0
				if tiella:
					ohi = (1.3 if p.p.y <= toinen.p.y - 0.02 else -1.3) * -1.0
					if absf(p.p.y + ohi) > PZ - 0.4:
						ohi = -ohi
				a.kohde = Vector2(p.p.x + s * 1.6, clampf(p.p.y + ohi, -PZ + 0.5, PZ - 0.5) if tiella else p.p.y * 0.8)
				a.spurtti = not tiella and _rng.randf() < 0.55
		elif _omistaja == 1 - i:
			var maali := Vector2(-PX * s, 0.0)
			var vali: float = (pal - p.p).length()
			a.kohde = pal + (maali - pal).normalized() * (0.45 if vali < 2.0 else 0.9)
			a.spurtti = vali > 1.8 or (p.p.x - pal.x) * s > 0.0
			if vali < ULOTTUU - 0.05 and p.cd <= 0.0 and _rng.randf() < (0.3 if i == 0 else 0.24):
				a.teho = _rng.randf_range(0.04, 0.3)
				a.kulma = [-1.0, 0.0, 1.0][_rng.randi() % 3]
		elif _vahdilla == i:  # oma vahti avaa: vapaalle paikalle
			a.kohde = Vector2(-s * 1.6, -signf(toinen.p.y + 0.01) * 1.3)
		elif _vahdilla >= 0:
			a.kohde = Vector2(-s * 0.6, toinen.p.y * 0.6)
		else:
			var q := _putoaa()
			q = Vector2(clampf(q.x, -PX + 0.4, PX - 0.4), clampf(q.y, -PZ, PZ))
			var minun: float = (q - p.p).length()
			var sinun: float = (q - toinen.p).length()
			a.kohde = q - Vector2(s * 0.25, 0.0)
			if minun > sinun + 0.8 and (pal.x - p.p.x) * s > 0.0:  # toinen ehtii ensin: maalin ja pallon väliin
				a.kohde = q + (Vector2(-PX * s, 0.0) - q).normalized() * 1.2
			a.spurtti = minun > 0.8
			var lahella: bool = (pal - p.p).length() < 0.75
			if lahella and _pallo.y > 1.5 and _pallo.y < 2.7 and _pv.y < 1.0 and _rng.randf() < 0.7:
				a.hyppy = true
				a.kulma = [-1.0, 0.0, 1.0][_rng.randi() % 3]
			elif lahella and _pallo.y > 0.5 and _pallo.y < 1.2 and _rng.randf() < 0.3:
				a.teho = _rng.randf_range(0.05, 0.4)
				a.kulma = [-1.0, 0.0, 1.0][_rng.randi() % 3]
	var d: Vector2 = a.kohde - p.p
	o.liike = d / maxf(d.length(), 0.3) if d.length() > 0.06 else Vector2.ZERO
	o.spurtti = a.spurtti and p.kunto > 0.15
	o.hyppy = a.hyppy
	return o


## Otteluita ilman ruutua (testi): palauttaa [voitot, tappiot, maalit, tilastot ottelua kohti].
static func simuloi(n: int, siemen := 1) -> Dictionary:
	var out := {"voitot": 0, "omat": 0, "vieraat": 0, "aika": 0.0, "kesken": 0, "ulos": 0, "tolppa": 0, "potkut": [0, 0], "puskut": [0, 0], "lento": [0, 0], "riistot": [0, 0], "torjunnat": [0, 0]}
	for k in n:
		var g: Node3D = (load("res://scripts/rantapallo_game.gd") as GDScript).new()
		g.nopea = true
		g.bot = true
		g._rng.seed = siemen + k * 7919
		var t := 0.0
		while g._phase != "loppu" and t < 600.0:
			g._askella(1.0 / 60.0)
			t += 1.0 / 60.0
		out.voitot += 1 if g._score[0] > g._score[1] else 0
		out.kesken += 1 if g._phase != "loppu" else 0
		out.omat += g._score[0]
		out.vieraat += g._score[1]
		out.aika += t / n
		out.ulos += g._tilasto.ulos
		out.tolppa += g._tilasto.tolppa
		for x: String in ["potkut", "puskut", "lento", "riistot", "torjunnat"]:
			for i in 2:
				out[x][i] += g._tilasto[x][i]
		g.free()
	return out


# --- Hahmot ja kenttä -----------------------------------------------------------------------------------------------

func _hahmot() -> void:
	var me: Dictionary = Looks.player()
	for k: String in ["tracksuit", "stripe_color"]:
		me.erase(k)
	me.merge({"shorts_y": 0.62, "stripes": false, "shine": 0.0, "shoe": "paljas", "barefoot": true, "shirt": me.get("shirt", Color(0.1, 0.25, 0.65)),
		"pants": Color(0.94, 0.94, 0.92)}, true)  # oma paita, verkkarit ja kengät jäivät kentän laidalle (_kasa_vaatteet)
	var oma: Node3D = Looks.make(self, me)
	Looks.add_cap(oma)  # sama päähine kuin rannalla (V-756)
	_hahmo.append(oma)
	_hahmo.append(_rt.vastustaja)
	for ch in _hahmo:
		ch.play("Idle", 0.0)


## Pelaajan verkkarit taiteltuna ja kengät kentän etulaidalla pelin ajan.
func _kasa_vaatteet() -> void:
	_kasa = Node3D.new()
	_kasa.position = Vector3(-4.4, 0, PZ + 0.62)
	_kasa.rotation.y = 0.35
	add_child(_kasa)
	var look: Dictionary = Looks.player()
	var vari: Color = look.get("pants", Color(0.1, 0.2, 0.55))
	var kangas := K.kangas(vari, 0, vari, vari)
	S.osa(_kasa, S.pehmuste(Vector3(0.42, 0.06, 0.32), 0.028), Vector3(0, 0.032, 0), kangas)
	S.osa(_kasa, S.pehmuste(Vector3(0.39, 0.055, 0.3), 0.026), Vector3(0.01, 0.085, 0.004), kangas, Vector3(0, 5, 0))
	if look.has("stripe_color"):
		for k in 3:
			S.osa(_kasa, S.pehmuste(Vector3(0.36, 0.006, 0.014), 0.003), Vector3(0.01, 0.114, -0.07 + k * 0.032), K.kangas(look.stripe_color), Vector3(0, 5, 0))
	var kenka := K.emali(look.get("shoes", Color(0.93, 0.93, 0.92)))
	for s: float in [-1.0, 1.0]:
		var n := Node3D.new()
		n.position = Vector3(0.42 + s * 0.075, 0, 0.05 + s * 0.03)
		n.rotation.y = -0.15 * s + 0.2
		_kasa.add_child(n)
		S.osa(n, S.pehmuste(Vector3(0.1, 0.026, 0.29), 0.012), Vector3(0, 0.013, 0), K.emali(Color(0.9, 0.9, 0.86)))
		S.osa(n, S.pehmuste(Vector3(0.09, 0.06, 0.15), 0.028), Vector3(0, 0.05, -0.065), kenka)
		S.osa(n, S.pehmuste(Vector3(0.088, 0.1, 0.12), 0.03), Vector3(0, 0.07, 0.075), kenka)
		S.osa(n, S.pehmuste(Vector3(0.055, 0.02, 0.075), 0.009), Vector3(0, 0.113, 0.075), K.kangas(Color(0.12, 0.12, 0.13)))


## Jalkojen ja pallon jäljet hiekassa: matala kuoppa, jonka reuna on koholla. Vanhin korvautuu uusimmalla.
func _jalkiverkko() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kehat := [[0.0, 0.0, Color(0.42, 0.34, 0.22, 0.75)], [0.55, 0.001, Color(0.47, 0.39, 0.26, 0.7)], [0.8, 0.01, Color(0.8, 0.72, 0.55, 0.75)], [1.2, 0.0, Color(0.75, 0.67, 0.5, 0.0)]]
	const N := 14
	for k in 3:
		for j in N:
			var q := []
			for c: Array in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j + 1]]:
				var a: float = TAU * c[1] / N
				var h: Array = kehat[c[0]]
				q.append([Vector3(cos(a) * h[0], h[1], sin(a) * h[0]), h[2]])
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_color(q[t][1])
				st.add_vertex(q[t][0])
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = JALKIA
	for k in JALKIA:
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -1, 0)))
	_jaljet = MultiMeshInstance3D.new()
	_jaljet.multimesh = mm
	_jaljet.material_override = m
	_jaljet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_jaljet.custom_aabb = AABB(Vector3(-8, -1, -4), Vector3(16, 2, 8))
	add_child(_jaljet)


func _jata_jalki(q: Vector2, suunta: Vector2, k := 1.0, pyorea := false) -> void:
	if nopea or _jaljet == null:
		return
	var b := Basis(Vector3.UP, B.yaw_to(Vector3(suunta.x, 0, suunta.y)))
	var koko := Vector3(0.13, 1.0, 0.13) * Vector3(k, 1, k) if pyorea else Vector3(0.062 * k, 0.9, 0.135 * k)
	_jaljet.multimesh.set_instance_transform(_jalki, Transform3D(b * Basis.from_scale(koko), Vector3(q.x, 0.006 + 0.00001 * _jalki, q.y)))
	_jalki = (_jalki + 1) % JALKIA


func _hiekkaa(q: Vector3, n: int, nopeus: float, suunta := Vector2.ZERO) -> void:
	if nopea or not is_inside_tree():
		return
	var p := Roiskeet.polly3d(self, Vector3(q.x, 0.03, q.z), Color(0.86, 0.76, 0.56, 0.95), maxi(2, n), nopeus, 0.045, false, -8.0, 0.55)
	if suunta != Vector2.ZERO:
		p.direction = Vector3(suunta.x, 1.1, suunta.y).normalized()
		p.spread = 38.0


# --- Kuva -----------------------------------------------------------------------------------------------------------

## Kameran etäisyys ja kallistus lasketaan: kun kamera on panoroinut maalin puolelle, etulaidan kulma mahtuu kuvaan, ja
## etulaidan nauha on 87 %:n korkeudella ruudun yläreunasta (näppäinohje sen alla).
func _rajaa() -> void:
	var s := get_viewport().get_visible_rect().size
	for k in 60:
		_cam_d = 8.0 + k * 0.1
		_aseta_kamera(PANOROINTI)
		if _cam.unproject_position(to_global(Vector3(PX + 0.1, 0, PZ))).x < s.x * 0.985:
			break
	_aseta_kamera(0.0)


func _aseta_kamera(x: float) -> void:
	var e := deg_to_rad(KULMA)
	var y := _cam_d * sin(e)
	var z := _cam_d * cos(e)
	var alas := atan2(y, z - PZ) - atan((0.87 - 0.5) * 2.0 * tan(deg_to_rad(FOV) / 2.0))
	_cam.position = Vector3(x, y, z)
	_cam.rotation = Vector3(-alas, 0, 0)


func _aseta(ch: Node3D, q: Vector3) -> void:
	ch.position = q if ch.get_parent() == self else q + Paikka.KENTTA


func _nayta(delta: float) -> void:
	for i in 2:
		_nayta_hahmo(i, delta)
		_nayta_vahti(i, delta)
	if _omistaja < 0 and _vahdilla < 0 and _phase != "loppu":
		_pyorita(delta)
	_rt.pallo.position = Paikka.KENTTA + _pallo
	_rt.pallo.basis = _pyori
	# Putoamispaikan rengas: korkean pallon syvyys on muuten vaikea nähdä.
	var q := _putoaa()
	_rengas.visible = _phase in ["alku", "peli"] and _omistaja < 0 and _vahdilla < 0 and _pallo.y > 0.9
	_rengas.position = Vector3(q.x, 0.02, q.y)
	_rengas.scale = Vector3(1, 0.15, 1) * (1.0 + 0.35 * clampf(_pallo.y - 0.9, 0.0, 2.0))
	_cam_x = lerpf(_cam_x, clampf(_pallo.x * 0.36, -PANOROINTI, PANOROINTI), 1.0 - exp(-delta * 2.5))
	_aseta_kamera(_cam_x)
	var lp := "%s hyppy" % Settings.cap("jump")
	if _omistaja == 0:
		lp = "%s nosto ilmaan" % Settings.cap("jump")
	if _phase == "loppu":
		_keys.set_text("%s valmis" % Settings.cap("interact"))
	else:
		_keys.set_text("[%s|%s,%s,%s] liiku   %s potku (pidä: kovempi)   %s   %s juoksu   %s lopeta" % [Settings.action_key("forward"), Settings.action_key("left"),
			Settings.action_key("back"), Settings.action_key("right"), Settings.cap("interact"), lp, Settings.cap("sprint"), Settings.cap("mount")])
	if _phase == "peli" and _t > 2.5:
		if _omistaja == 0 and _pl[0].p.x > 1.5:
			_huutelu.huuda("kulma", 0.004)
		elif _omistaja == 1 and _pl[1].p.x < 0.0:
			_huutelu.huuda("puolusta", 0.004)
		elif _omistaja == 0:
			_huutelu.huuda("nosto", 0.0015)
	_root.queue_redraw()


func _nayta_hahmo(i: int, delta: float) -> void:
	var p := _pl[i]
	var ch := _hahmo[i]
	_aseta(ch, Vector3(p.p.x, p.y, p.p.y))
	var iloinen: bool = (_phase == "maali" and _maalintekija == i) or (_phase == "loppu" and _score[i] > _score[1 - i])
	var f: Vector2 = p.face
	if iloinen or _phase == "loppu":
		f = Vector2(0.25 if i == 0 else -0.25, 1.0)  # juhlija kääntyy kameraan
	var kulma := B.yaw_to(Vector3(f.x, 0, f.y))
	ch.rotation.y = lerp_angle(ch.rotation.y, kulma, 1.0 if delta <= 0.0 else 1.0 - exp(-delta * (6.0 if iloinen else 18.0)))
	var v: float = (p.v as Vector2).length()
	if iloinen:
		ch.play("Dance" if _phase == "maali" else "Idle", 0.2)  # lopussa riemu.gd ohjaa kädet
	elif p.y > 0.02:
		ch.play("Jump", 0.08)
	elif v > 4.0:
		ch.play("Sprint", 0.15, clampf(v / 5.2, 0.7, 1.1))
	elif v > 0.4:
		ch.play("Jog_Fwd", 0.14, clampf(v / 3.1, 0.45, 1.25))
	else:
		ch.play("Idle", 0.18)
	# Askeljäljet vuorojaloin.
	if p.y <= 0.0 and float(p.matka) - float(p.get("jalki_m", 0.0)) > 0.62:
		p.jalki_m = p.matka
		p.jalki_j = -float(p.get("jalki_j", 1.0))
		var sivu: Vector2 = Vector2(-p.face.y, p.face.x) * 0.11 * float(p.jalki_j)
		_jata_jalki(p.p + sivu, p.face)
		if v > 3.0:
			_hiekkaa(Vector3(p.p.x + sivu.x, 0, p.p.y + sivu.y), 3, 1.0)
	# Potkujalka: ladatessa taakse, potkussa kaaressa pallon läpi.
	var lr := "_r" if p.jalka > 0.0 else "_l"
	var sx: float = p.jalka
	if p.potku > 0.0:
		var u: float = 1.0 - p.potku / POTKU_S
		var z := lerpf(0.42, -0.74, smoothstep(0.0, 0.5, u)) * (1.0 - smoothstep(0.72, 1.0, u))
		var y := 0.14 + absf(z) * 0.5 * (1.0 if z > 0.0 else 0.75) + clampf(_pallo.y - 0.4, 0.0, 0.5) * smoothstep(0.1, 0.4, u) * (1.0 - smoothstep(0.6, 1.0, u))
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(sx * 0.1, y, z), Vector3(sx * 0.12, 0.7, -1.2))
	elif p.lataus >= 0.0 and p.y <= 0.0:
		var u: float = smoothstep(0.0, 0.6, p.lataus)
		ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(sx * 0.11, 0.12 + 0.26 * u, 0.1 + 0.34 * u), Vector3(sx * 0.12, 0.6, -1.2))
	else:
		ch.clear_ik_chain("leg_r")
		ch.clear_ik_chain("leg_l")


## Maalivahti: kasvot palloon, torjunnassa vartalo kaatuu pallon puolelle ja kädet kurottavat siihen, kiinni otettu pallo
## on kämmenten välissä rinnan edessä.
func _nayta_vahti(i: int, delta: float) -> void:
	var m := _mv[i]
	var ch: Node3D = _rt.vahdit[i]
	var s := _puoli(i)
	var u: float = sin(PI * clampf(1.0 - m.torjunta / 0.6, 0.0, 1.0)) if m.torjunta > 0.0 else 0.0
	var sivu: float = signf(m.kohta.z - m.z)
	ch.position = Paikka.KENTTA + Vector3(s * VAHTI_X, 0.1 * u, m.z + sivu * 0.18 * u)
	var f := Vector3(-s, 0, 0)
	if _vahdilla != i and m.torjunta <= 0.0:
		f = Vector3(_pallo.x - s * VAHTI_X, 0, _pallo.z - m.z)
		f = Vector3(minf(f.x * -s, 4.0) * -s, 0, f.z * 0.6) if f.x * -s > 0.4 else Vector3(-s, 0, 0)
	var iloinen: bool = _phase == "loppu" and _score[i] > _score[1 - i]
	if iloinen:
		f = Vector3(-s * 0.3, 0, 1)
	ch.rotation.y = lerp_angle(ch.rotation.y, B.yaw_to(f), 1.0 if delta <= 0.0 else 1.0 - exp(-delta * 10.0))
	# Kallistus kentän pituusakselin (kaatumissuunta z) ympäri.
	var kaato := Basis(Vector3(1, 0, 0), sivu * 0.85 * u)
	ch.basis = kaato * Basis(Vector3.UP, ch.rotation.y) if u > 0.001 else Basis(Vector3.UP, ch.rotation.y)
	ch.play("Walk" if absf(m.vz) > 0.35 and u <= 0.0 else "Idle", 0.15, 1.3)
	if u > 0.05 or _vahdilla == i:
		var keski: Vector3 = ch.to_local(_rt.to_global(Paikka.KENTTA + (m.kohta if u > 0.05 else _pallo)))
		for lr: Array in [["_l", -1.0], ["_r", 1.0]]:
			var olka: Vector3 = ch.bone_position("upperarm" + lr[0])
			# Kämmenet pallon kyljillä: ranne hieman pallon leveimmän kohdan takana, sormet eteenpäin pinnan suuntaan.
			var kohta: Vector3 = keski + Vector3(lr[1] * (R + 0.05), -0.03, 0.09)
			if u > 0.05:
				kohta = olka.lerp(keski + Vector3(lr[1] * 0.12, 0, 0), clampf(u * 1.6, 0.35, 1.0))
			ch.set_ik("arm" + lr[0], "upperarm" + lr[0], "lowerarm" + lr[0], "hand" + lr[0], kohta, olka + Vector3(lr[1] * 0.5, -0.5, 0.1))
			if u <= 0.05:
				ch.set_ik_orient("arm" + lr[0], Pose.palm_basis(ch, lr[0], Vector3(-lr[1] * 0.12, 0.05, -1.0), Vector3(-lr[1], 0.0, -0.12)), 1.0)
	else:
		ch.clear_ik_chain("arm_l")
		ch.clear_ik_chain("arm_r")


# --- Käyttöliittymä -------------------------------------------------------------------------------------------------

func _piirra() -> void:
	var c := _root
	var w := c.size.x
	if _phase == "alku":
		for i in 2:
			var at := _cam.unproject_position(_hahmo[i].global_position + Vector3(0, 2.1, 0)) - Vector2(100, 0)
			c.draw_string_outline(ThemeDB.fallback_font, at, NIMET[i], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, 7, Color(0.1, 0.08, 0.06, 0.8))
			c.draw_string(ThemeDB.fallback_font, at, NIMET[i], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, [Color(0.75, 0.87, 1.0), Color(1.0, 0.9, 0.5)][i])
	MG.sign(c, Rect2(w / 2.0 - 200, 14, 400, 56), "SINÄ   %d – %d   PAIKALLINEN" % [_score[0], _score[1]], TAULU, KERMA, 25, KULTA)
	var esteet: Array[Rect2] = []
	if _viesti_t > 0.0 and _phase != "loppu":
		var r := Rect2(w / 2.0 - 230, 86, 460, 48)
		esteet.append(r)
		MG.sign(c, r, _viesti, Color(0.97, 0.93, 0.8), INK, 25, KULTA)
	if _phase == "loppu":
		var r := Rect2(w / 2.0 - 260, 92, 520, 128)
		esteet.append(r)
		MG.sign(c, r, ("VOITIT!" if _score[0] > _score[1] else "PAIKALLINEN VOITTI") + "\n%d – %d" % [_score[0], _score[1]], TAULU, Color(1, 0.93, 0.6), 42, KULTA)
	if _phase == "peli":
		_mittarit(c)
	for i in 2:
		var q: Vector3 = _hahmo[i].global_position
		esteet.append(Huutelu.este(_cam, [q, q + Vector3(0, 1.9, 0)], 34.0, c.size))
	esteet.append(Huutelu.este(_cam, [_rt.pallo.global_position], 40.0, c.size))
	var yla := _cam.unproject_position(to_global(Vector3(_cam_x, 0, -PZ))).y  # kupla kentän yläpuolelle, ei pelin päälle
	esteet.append(Rect2(0, yla, w, c.size.y - yla))
	_huutelu.piirra(c, _cam, esteet, _phase)


## Potkumittari pään yllä latauksen ajan (vihreä osuu, punainen nousee yli) ja kunto, kun sitä on käytetty.
func _mittarit(c: Control) -> void:
	var p := _pl[0]
	var at := _cam.unproject_position(_hahmo[0].global_position + Vector3(0, 2.08, 0))
	if p.lataus >= 0.0:
		var r := Rect2(at - Vector2(52, 18), Vector2(104, 14))
		MG.box(c, r.grow(3), Color(0.12, 0.1, 0.08, 0.85), 5)
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * 0.3, r.size.y)), Color(0.85, 0.75, 0.4, 0.55))
		c.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.3, 0), Vector2(r.size.x * (LIIKAA - 0.3), r.size.y)), Color(0.4, 0.75, 0.35, 0.65))
		c.draw_rect(Rect2(r.position + Vector2(r.size.x * LIIKAA, 0), Vector2(r.size.x * (1.0 - LIIKAA), r.size.y)), Color(0.85, 0.25, 0.18, 0.8))
		var x: float = r.position.x + r.size.x * float(p.lataus)
		c.draw_rect(Rect2(x - 2.0, r.position.y - 3.0, 4.0, r.size.y + 6.0), Color(1, 1, 1))
	if p.kunto < 0.98:
		var r := Rect2(at - Vector2(36, -2), Vector2(72, 6))
		MG.box(c, r.grow(2), Color(0.12, 0.1, 0.08, 0.7), 3)
		c.draw_rect(Rect2(r.position, Vector2(r.size.x * float(p.kunto), r.size.y)), Color(0.45, 0.75, 0.95) if p.kunto > 0.25 else Color(0.95, 0.45, 0.25))
