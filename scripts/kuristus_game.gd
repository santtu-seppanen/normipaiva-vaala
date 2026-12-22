extends Node3D
## Maken kuristus: tanssijan pelastus Titty Twisterin lavalla (main.gd _start_kuristus, docs/pelin-sisalto.md). Pelimaailmassa
## 3D:nä samalla lavalla, jossa käärme (pyyttoni.gd) on kiertynyt tanssijan kaulaan (kaarmetanssi.gd tila "kuristus").
## Vaiheet: intro (pelastaja hyppää lavalle) -> tartu (Maken pää huojuu ja syöksyy; tartu niskasta, kun se pysähtyy) ->
## kierra (vasen ja oikea vuorotellen kuorivat kierrettä, odota puristuksen yli) -> vapaa -> loppu. Happi loppuu: portsari
## Rami hoitaa (maken_kuristus.gd portsari_pelastaa). Tanssija selviää aina.
## Käsien otteet lasketaan käärmeen pisteistä (Ote.kasi), ja käärmeen pää seuraa pelastajan oikeaa kättä (pyyttoni.kahva).
## Akselit (baarin avaruus kb): solmun origo = tanssijan paikka lavan pinnalla, _f = tanssijasta yleisöön, _r = tanssijan oikea.
## Ruudun päällä vain tilanne, mittarit, tähtäysrengas, kerronta ja näppäinohje.
## finished(result, stats): "pelastettu", "portsari" tai "lopetti"; stats {aika, happi, lipsut, ohi, tips}.

signal finished(result: String, stats: Dictionary)

const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Contact := preload("res://scripts/contact.gd")
const Pyyttoni := preload("res://scripts/pyyttoni.gd")
const B := preload("res://scripts/build.gd")

const TOO_FAST := 0.09  # s: tätä tiheämpi veto ei vaikuta (näppäinten hakkaus)
const PULL := 0.075  # segmenttiä vetoa kohti (kolme segmenttiä)
const KULUTUS := 1.8  # happea sekunnissa
const KULUTUS_P := 3.0  # lisää puristuksen aikana
const IKKUNA := 0.35  # s tarttumisaikaa syöksyn lopussa (humalassa 0,25)
const MINA := Vector3(0.45, 0, -0.08)  # pelastajan paikka: tanssijan oikealla, hieman takana (oikea, ylös, eteen)
## Oikean käden (Maken pää) reitti kaulan tyvestä vapautuksen mukaan: käsi kiertää tanssijan pään yli, jolloin kierre
## aukeaa oikeasti eikä köysi kulje kaulan läpi. [vapautus, oikealle, ylös, eteen].
const REITTI := [[0.0, 0.22, 0.13, 0.22], [0.5, 0.25, 0.30, 0.02], [1.0, 0.05, 0.43, -0.08], [1.45, -0.05, 0.44, 0.0],
	[1.9, 0.03, 0.43, 0.13], [2.4, 0.22, 0.35, 0.18], [3.0, 0.28, 0.38, 0.14]]
const VASEN_ALKU := 42  # vasemman käden piste, kun kierre on vielä päällekkäin
const YLEISO := ["Ny lähti!", "Hyvä Vaalan poika!", "Vielä yks lenkki!"]

var kb: Node3D
var kt: Node  # kaarmetanssi.gd
var drunk := 0.0
var toisto := false  # pelastettu jo kerran: Make on nopeampi
var blink := Callable()  # main.cutscene.blink(mid)
var bot := 0.0  # testi ja video: > 0 = botti pelaa, arvo = vetojen väli (s)

var _f := Vector3.FORWARD
var _r := Vector3.RIGHT
var _me: Node3D
var _snake: Node3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _vaihe := "intro"
var _pt := 0.0
var _t := 0.0
var _happi := 100.0
var _vap := 0.0
var _vap_naky := 0.0  # näkyvä vapautus liukuu
var _lipsut := 0
var _ohi := 0
var _tips := 0.0
var _riuhtaistu := false
# Rytmi
var _rt := 0.0
var _rytmi := "loysa"  # loysa, ennakko, puristus
var _rkesto := 2.6
var _rng := RandomNumberGenerator.new()
# Tartu
var _sy := "heilu"  # heilu, syoksy, odota, paluu
var _syt := 0.0
var _heilu_kesto := 1.6
var _jaahy := 0.0
var _paa := Vector3.ZERO  # käärmeen pään kohde (solmun avaruus)
var _paa_katse := Vector3.ZERO
# Kierrä
var _odotettu := 1  # -1 vasen, 1 oikea
var _viime := -1.0
var _veto_l := 0.0  # vedon nykäys (1 -> 0)
var _veto_r := 0.0
var _h := Vector3.ZERO  # oikean käden (Maken niska) paikka
var _g_r := {}  # Ote.solve oikealle ja vasemmalle kädelle
var _g_l := {}
var _kasi := {"_l": Transform3D(), "_r": Transform3D()}  # pehmennetyt kohteet (pelastajan avaruus)
var _ote_r := 0.0  # sormien koukun paino
var _ote_l := 0.0
# HUD
var _say := ""
var _say_t := 0.0
var _valahdys := 0.0
var _shake := 0.0
var _bills: Array = []
var _eye := Vector3.ZERO
var _look := Vector3.ZERO
var _eye_n := Vector3.ZERO
var _look_n := Vector3.ZERO
var _loppu := ""
var _bot_t := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_rng.randomize()
	var dn: Node3D = kt.ch
	_snake = kt.snake
	position = dn.position
	_f = (dn.basis * Vector3(0, 0, -1)).normalized()
	_r = _f.cross(Vector3.UP).normalized()
	_prev_cam = get_viewport().get_camera_3d()
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)
	_me.position = _oma_paikka() + _f * 1.15
	_me.rotation.y = B.yaw_to(-_f)
	_me.play("Jump", 0.0)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.03
	add_child(_cam)
	_cam.current = true
	_build_hud()
	_paa = _kaula() + _r * 0.2 + _f * 0.25 + Vector3.UP * 0.08
	_paa_katse = -_r
	# Käärme on pehmeä otteen ajan: kädet puristavat runkoa, joten läpimenotesti (Asento.solids) ohittaa sen, ja
	# käsien rako mitataan erikseen (testi kaarme_kuristus).
	_snake.set_meta("pehmea", true)
	_kerro("Hyppäät lavalle!", 1.6)
	_frame_cam.call_deferred("tartu", true)


func _oma_paikka() -> Vector3:
	return _r * MINA.x + _f * MINA.z


## Kaulan kierteen keskipiste solmun avaruudessa.
func _kaula() -> Vector3:
	return _snake.kaula_in(kb) - position


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_c.draw.connect(_draw_hud)
	_hud_c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			tartu())
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _kerro(t: String, s := 2.0) -> void:
	_say = t
	_say_t = s


# --- Syötteet (myös testi ja botti) ------------------------------------------------

func state() -> Dictionary:
	return {"vaihe": _vaihe, "happi": _happi, "vapautus": _vap, "lipsut": _lipsut, "ohi": _ohi, "puristus": _rytmi == "puristus",
		"ennakko": _rytmi == "ennakko", "ulottuu": _vaihe == "tartu" and _sy == "odota", "odotettu": _odotettu, "aika": _t, "tips": _tips}


func aseta_happi(h: float) -> void:
	_happi = h


## Tartu Makea niskasta: osuu vain, kun pää on pysähtynyt syöksyn loppuun.
func tartu() -> void:
	if _vaihe != "tartu" or _jaahy > 0.0:
		return
	if _sy == "odota":
		_vaihe = "kierra"
		_pt = 0.0
		_lipsut = 0
		_odotettu = 1
		_h = _snake.point_in(Pyyttoni.KAHVA_I, kb) - position
		_snake.kahva = _kahva
		_kerro("Sait Makea niskasta! Kierrä auki vuorokäsin.", 2.6)
		Sfx.play("cloth", -2.0)
		Sfx.palaute("onnistuminen")
		_frame_cam("kierra")
		return
	_ohi += 1
	_jaahy = 1.0
	_happi -= 3.0
	_shake = 0.4
	_sy = "nuolu"
	_syt = 0.0
	_snake.nuolaise()
	Sfx.play("whoosh", -5.0, 1.8)
	_kerro("Make nuolaisi sinua. Yäk.", 1.8)


## Kierteen veto: kasi −1 = vasen, 1 = oikea.
func veda(kasi: int) -> void:
	if _vaihe != "kierra":
		return
	if _viime >= 0.0 and _t - _viime < TOO_FAST:
		return
	_viime = _t
	if kasi < 0:
		_veto_l = 1.0
	else:
		_veto_r = 1.0
	if kasi != _odotettu:
		_lipsut += 1
		_vap = maxf(0.0, _vap - 0.03)
		_kerro("Ote lipsuu!", 1.2)
		Sfx.play("whoosh", -10.0, 0.8)
		return
	_odotettu = -kasi
	if _rytmi == "puristus":
		_vap = maxf(0.0, _vap - 0.05)
		_happi -= 2.0
		_shake = 0.35
		_kerro("Make nykäisi! Odota, että se löysää.", 1.6)
		Sfx.play("grunt", -6.0)
		return
	var ennen := floorf(_vap)
	_vap += PULL
	Sfx.play("cloth", -10.0, randf_range(0.9, 1.15))
	if floorf(_vap) > ennen and _vap < 3.0:
		_happi = minf(100.0, _happi + 10.0)
		_valahdys = 1.0
		Sfx.play_on(kt.ch, "breath", 0.0, 1.35)
		kb.say(kt.ch, "Ilmaa…!", 1.6)
		if not kb._seated.is_empty():
			kb.say(kb._seated.pick_random(), YLEISO.pick_random(), 2.0)
	if _vap >= 3.0:
		_voitto()


# --- Kulku -------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_say_t -= delta
	_jaahy = maxf(0.0, _jaahy - delta)
	_shake = maxf(0.0, _shake - delta * 1.6)
	_valahdys = maxf(0.0, _valahdys - delta * 2.0)
	_veto_l = maxf(0.0, _veto_l - delta * 4.0)
	_veto_r = maxf(0.0, _veto_r - delta * 4.0)
	if _vaihe in ["tartu", "kierra"]:
		if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
			_ramin_vuoro("lopetti")
		elif _vaihe == "tartu" and Input.is_action_just_pressed("interact"):
			tartu()
		elif _vaihe == "kierra":
			if Input.is_action_just_pressed("left"):
				veda(-1)
			elif Input.is_action_just_pressed("right"):
				veda(1)
		if bot > 0.0:
			_botti(delta)
	if _vaihe in ["tartu", "kierra", "riuhtaisu"]:
		_rytmin_kulku(delta)
		_happi -= (KULUTUS + (KULUTUS_P if _rytmi == "puristus" else 0.0)) * delta
		if _vaihe == "kierra" and (_lipsut >= 3 or (_happi < 15.0 and not _riuhtaistu)):
			_riuhtaisu()
		if _happi <= 0.0:
			_happi = 0.0
			_ramin_vuoro("portsari")
	match _vaihe:
		"intro":
			_intro()
		"tartu":
			_heilunta(delta)
		"kierra":
			_vap_naky = move_toward(_vap_naky, minf(_vap, 3.0), delta * 0.9)
		"riuhtaisu":
			if _pt > 0.8:
				_vaihe = "tartu"
				_pt = 0.0
				_sy = "heilu"
				_syt = 0.0
				_frame_cam("tartu")
		"vapaa":
			_vap_naky = move_toward(_vap_naky, 3.3, delta * 1.2)
			if _pt > 2.5 and _loppu == "":
				_loppu = "pelastettu"
				blink.call(_mustassa)
		"loppu":
			if _pt > 2.2:
				_end(_loppu)
				return
	_snake.vapautus = _vap_naky
	var k := _kiristys()
	kt.set_kuristus(k, _happi / 100.0)
	_keho(delta)
	_kadet(delta)
	_setelit(delta)
	_aim_cam(delta)
	_keys.set_text(_ohje())
	_hud_c.queue_redraw()


func _intro() -> void:
	var u := clampf(_pt / 0.9, 0.0, 1.0)
	var a := _oma_paikka() + _f * 1.15
	_me.position = a.lerp(_oma_paikka(), smoothstep(0.0, 1.0, u)) + Vector3.UP * sin(u * PI) * 0.12
	_me.rotation.y = lerp_angle(B.yaw_to(-_f), _katse_yaw(), smoothstep(0.55, 1.0, u))
	if _pt > 1.0:
		_vaihe = "tartu"
		_pt = 0.0
		_syt = 0.0
		_me.play("Idle", 0.3)
		_kerro("Maken pää huojuu. Tartu niskasta, kun se pysähtyy!", 2.8)


func _katse_yaw() -> float:
	var d := -_oma_paikka()
	return B.yaw_to(Vector3(d.x, 0, d.z))


## Maken rytmi: löysä -> ennakkomerkki -> puristus.
func _rytmin_kulku(delta: float) -> void:
	_rt += delta
	if _rt < _rkesto:
		return
	_rt = 0.0
	match _rytmi:
		"loysa":
			_rytmi = "ennakko"
			_rkesto = lerpf(0.6, 0.45, clampf(drunk, 0.0, 1.0))
			Sfx.play_on(_snake, "breath", -8.0, 2.4)  # sihinä
			_snake.nuolaise()
		"ennakko":
			_rytmi = "puristus"
			_rkesto = _rng.randf_range(1.2, 1.8)
		_:
			_rytmi = "loysa"
			_rkesto = _rng.randf_range(2.0, 3.2) * (0.85 if toisto else 1.0)


## Puristus 0..1: löysänä vähän, ennakossa runko pullistuu, puristuksessa aaltoilee (bar_game.gd:n aalto).
func _kiristys() -> float:
	if _vaihe in ["vapaa", "loppu"]:
		return 0.0
	match _rytmi:
		"ennakko":
			return lerpf(0.15, 0.6, _rt / _rkesto)
		"puristus":
			return clampf(0.75 + 0.18 * sin(1.3 * _t * 4.0) + 0.1 * sin(3.1 * _t * 4.0 + 1.0), 0.0, 1.0)
	return 0.12


## Tartu-vaihe: pää heiluu tanssijan kasvojen edessä, syöksyy pelastajaa kohti ja pysähtyy hetkeksi.
func _heilunta(delta: float) -> void:
	_syt += delta
	var nk := _kaula()
	var U := Vector3.UP
	var lepo := nk + _r * (0.15 + 0.06 * sin(_t * 2.1)) + _f * 0.27 + U * (0.10 + 0.035 * sin(_t * 3.3))
	var isku := nk + _r * 0.235 + _f * 0.235 + U * 0.13
	var kasvot: Vector3 = _me.transform * _me.bone_position("Head") + U * 0.06
	var kohde := lepo
	var katse := (kasvot - _paa).normalized()
	var v := 1.2
	match _sy:
		"heilu":
			if _syt > _heilu_kesto:
				_sy = "syoksy"
				_syt = 0.0
				Sfx.play("whoosh", -12.0, 1.5)
		"syoksy":
			kohde = isku
			v = 1.8
			if _syt > 0.3:
				_sy = "odota"
				_syt = 0.0
		"odota":
			kohde = isku
			if _syt > lerpf(IKKUNA, 0.25, clampf(drunk, 0.0, 1.0)):
				_sy = "heilu"
				_syt = 0.0
				_heilu_kesto = _rng.randf_range(1.4, 2.0) * (0.85 if toisto else 1.0)
		"nuolu":
			kohde = isku.lerp(kasvot, 0.35)
			v = 2.2
			if _syt > 0.5:
				_sy = "heilu"
				_syt = 0.0
	_paa = _paa.move_toward(kohde, v * delta)
	_paa_katse = _paa_katse.slerp(katse, minf(1.0, delta * 8.0)).normalized()
	kt.aseta_paa(position + _paa, _paa_katse, kb)


func _riuhtaisu() -> void:
	if _happi < 15.0:
		_riuhtaistu = true
	_vaihe = "riuhtaisu"
	_pt = 0.0
	_lipsut = 0
	_shake = 0.7
	_snake.kahva = Callable()
	_paa = _snake.point_in(Pyyttoni.N - 1, kb) - position
	kt.aseta_paa(position + _paa, _r, kb)
	_me.restart("Hit_Chest", 0.1)
	_kerro("Make riuhtaisi päänsä irti! Uusi ote.", 2.2)
	Sfx.play("grunt", -3.0)


func _voitto() -> void:
	_vaihe = "vapaa"
	_pt = 0.0
	_vap = 3.0
	_shake = 0.3
	_valahdys = 1.0
	_tips = snappedf(randf_range(8.0, 20.0) * (0.5 + _happi / 100.0), 0.1)
	_kerro("Make on irti! Lavalle sataa seteleitä.", 2.6)
	Sfx.palaute("voitto")
	Sfx.play("coin", -6.0)
	kb.kuristus._huuto_t = 60.0  # hätähuudot loppuivat
	kb.say(kt.ch, "", 0.1)
	kb.say(kb.bartender, "Bravo!", 2.4)
	if not kb._seated.is_empty():
		kb.say(kb._seated[0], "Ny lähti!", 2.4)
	for k in 8:
		_throw_bill()


## Ruutu on musta: käärme laatikkoon, tanssija kyykkyyn ja pelastaja viereen.
func _mustassa() -> void:
	_snake.kahva = Callable()
	_snake.remove_meta("pehmea")
	kt.vapauta()
	kb.kuristus.set_halytys(false)
	for lr: String in ["_l", "_r"]:
		_me.clear_grip(lr)
	_me.clear_ik()
	_me.clear_overrides()
	_me.position = _r * 0.85 + _f * 0.35
	_me.rotation.y = B.yaw_to(-Vector3(_me.position.x, 0, _me.position.z))
	_me.play("Idle", 0.0)
	_vaihe = "loppu"
	_pt = 0.0
	_frame_cam("loppu", true)


## Happi loppui tai pelaaja luovutti: pelastaja horjahtaa sivuun, Rami tulee.
func _ramin_vuoro(tulos: String) -> void:
	if _loppu != "":
		return
	_loppu = tulos
	_vaihe = "rami"
	_pt = 0.0
	_snake.kahva = Callable()
	_snake.remove_meta("pehmea")
	kt._ohjattu = false
	kt._paa_kb = []
	for lr: String in ["_l", "_r"]:
		_me.clear_grip(lr)
	_me.clear_ik()
	_me.clear_overrides()
	_me.play("Hit_Chest", 0.15)
	_kerro("Rami ryntää tupakalta lavalle!", 4.0)
	_frame_cam("rami")
	kb.kuristus.portsari_pelastaa(blink, func() -> void:
		_vaihe = "loppu"
		_pt = 0.0)


# --- Pelastajan keho ja kädet ------------------------------------------------------

func _keho(delta: float) -> void:
	if _vaihe == "rami":
		var sivu := _oma_paikka() + _r * 0.45 + _f * 0.1
		_me.position = _me.position.move_toward(sivu, delta * 0.7)
		if _pt > 0.9:
			_me.play("Idle", 0.3)
		return
	if not _vaihe in ["tartu", "kierra", "riuhtaisu", "vapaa"]:
		return
	if _vaihe == "riuhtaisu" and _pt > 0.6 or _vaihe != "riuhtaisu":
		_me.play("Idle", 0.25)
	# Käden kiertäessä tanssijan pään yli pelastaja astuu lähemmäs ja kurottaa.
	var kurotus := smoothstep(0.5, 1.0, _vap_naky) * (1.0 - smoothstep(1.9, 2.4, _vap_naky)) if _vaihe == "kierra" else 0.0
	_me.position = _me.position.lerp(_oma_paikka() - _r * 0.07 * kurotus, minf(1.0, delta * 6.0))
	_me.rotation.y = lerp_angle(_me.rotation.y, _katse_yaw(), minf(1.0, delta * 8.0))
	# Jalat paikoillaan leveässä haarassa tanssijan jalkojen ulkopuolella, polvet hieman koukussa.
	if _vaihe != "riuhtaisu":
		var inv := _me.transform.affine_inverse()
		for lr: String in ["_l", "_r"]:
			var sivu := _f * (0.19 if lr == "_r" else -0.19)  # pelastajan oikea = tanssijan etupuoli
			var jalka: Vector3 = _oma_paikka() + _r * 0.13 + sivu + Vector3.UP * (Pose.FOOT_H + _me.shoe_sole)
			_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * jalka, inv * (jalka - _r * 0.6 + Vector3.UP * 0.45))
			var zc := _r
			var want := Basis(Vector3.UP.cross(zc).normalized(), Vector3.UP, zc)
			_me.set_ik_orient("leg" + lr, _me.transform.basis.orthonormalized().inverse() * want * Contact.foot_basis(_me, lr, true), 1.0)
	var veto := (_veto_l + _veto_r) * 0.06
	_me.set_override("spine_01", Vector3.RIGHT, -0.05 + veto)
	_me.set_override("spine_02", Vector3.RIGHT, 0.03 + veto - 0.12 * kurotus)
	var hatka := 0.35 * sin(clampf(_syt / 0.4, 0.0, 1.0) * PI) if _sy == "nuolu" and _vaihe == "tartu" else 0.0
	_me.set_override("Head", Vector3.RIGHT, hatka - 0.08)


## Käsien kohteet joka ruutu. Oikea käsi: tartu-vaiheessa väijyy pään alla, sitten pitää niskasta (REITTI). Vasen käsi
## kuorii kierrettä irtoamisrintamasta.
func _kadet(delta: float) -> void:
	if not _vaihe in ["tartu", "kierra", "vapaa"]:
		_ote_r = 0.0
		_ote_l = 0.0
		return
	if _g_r.is_empty():
		_g_r = _ratkaise("_r", _snake.sade(Pyyttoni.KAHVA_I))
		_g_l = _ratkaise("_l", Pyyttoni.R_MAX)
		for lr: String in ["_l", "_r"]:
			_kasi[lr] = Transform3D(Basis(), _me.bone_position("hand" + lr))
			_kasi[lr].basis = _me.bone_delta("hand" + lr) * _kanta(lr)
	var U := Vector3.UP
	var nk := _kaula()
	var inv := _me.transform.affine_inverse()
	var sh_r: Vector3 = _me.transform * _me.bone_position("upperarm_r")
	var sh_l: Vector3 = _me.transform * _me.bone_position("upperarm_l")
	var kiinni := _vaihe != "tartu"
	# Oikea käsi
	var p := _paa - _paa_katse * 0.1
	if kiinni:
		var tav := _reitti(_vap_naky)
		if _vaihe == "vapaa":
			tav = nk + _r * 0.34 + U * (0.40 + 0.08 * smoothstep(0.0, 1.0, _pt)) + _f * 0.18
		tav += (_r * 0.8 + U * 0.3) * 0.035 * _veto_r
		# Köysi ei veny: käden etäisyys rintaman pisteestä enintään vapaan pituuden verran.
		var rint: Vector3 = _snake.point_in(maxi(_snake.front_index(), 0), kb) - position
		var vara: float = (Pyyttoni.KAHVA_I - _snake.front_index()) * Pyyttoni.SEG * 0.86
		if _vaihe != "vapaa":
			tav = rint + (tav - rint).limit_length(vara)
		_h = _h.lerp(tav, 1.0 - exp(-delta * 7.0))
		p = _h
	else:
		p = p - U * 0.07 + _r * 0.05  # väijyy pään alla ja vieressä
	var dr := (p - sh_r).normalized()
	var ax := (U - dr * U.dot(dr)).normalized()
	var x := Ote.kasi(_g_r, inv * p, inv.basis * ax, inv.basis * ax.cross(dr), inv.basis * dr)
	_aseta_kasi("_r", x, delta, 16.0 if kiinni else 7.0)
	_ote_r = move_toward(_ote_r, 1.0 if kiinni else 0.25, delta * 6.0)
	_me.set_grip("_r", Ote.osittain(_me, _g_r.rots, _ote_r))
	# Vasen käsi
	var kohde: Transform3D
	var i := _vasen_piste(sh_l)
	if kiinni and i >= 0:
		var q: Vector3 = _snake.point_in(i, kb) - position
		var ulos: Vector3 = _snake.ulos_in(i, kb)
		var kohti := (sh_l - q).normalized()  # kämmen pelastajan puolelta ja päältä: alla voi olla toinen kierros
		ulos = (ulos * 0.6 + kohti * 0.5 + U * 0.7).normalized()
		q += ulos * ((0.014 if i > _snake.front_index() else 0.034) + 0.02 * _veto_l)  # kaareva runko: kämmen hieman irti
		kohde = Ote.kasi(_g_l, inv * q, inv.basis * _snake.suunta_in(i, kb), inv.basis * -ulos, inv.basis * -kohti)
		_ote_l = move_toward(_ote_l, 1.0 if i > _snake.front_index() else 0.85, delta * 5.0)
	else:  # valmiina rinnan edessä
		var lp := sh_l - _r * 0.27 - U * 0.12
		kohde = Transform3D(Pose.palm_on(inv.basis * (-_r * 0.6 + U * 0.8), inv.basis * -_r, true), inv * lp)
		_ote_l = move_toward(_ote_l, 0.2, delta * 5.0)
	_aseta_kasi("_l", kohde, delta, 19.0 if kiinni else 6.0)
	# Peukalo kämmenen tasossa: rungon alta kiertävä peukalo osuisi viereiseen kierrokseen.
	var sormet := Ote.osittain(_me, _g_l.rots, _ote_l)
	for bi: int in sormet.keys():
		if _me.skeleton.get_bone_name(bi).begins_with("thumb"):
			sormet.erase(bi)
	_me.set_open_hand("_l", 1.0, true)
	_me.set_grip("_l", sormet)


func _kanta(lr: String) -> Basis:
	var sk: Skeleton3D = _me.skeleton
	return ((_me.model.transform * sk.transform).basis * sk.get_bone_global_rest(sk.find_bone("hand" + lr)).basis).orthonormalized()


func _ratkaise(lr: String, r: float) -> Dictionary:
	return Ote.solve(_me, lr, r, {"oblique": 0.1}, Ote.fit(_me, lr, r, {"oblique": 0.1}))


func _aseta_kasi(lr: String, x: Transform3D, delta: float, nopeus: float) -> void:
	_kasi[lr] = (_kasi[lr] as Transform3D).interpolate_with(x, 1.0 - exp(-delta * nopeus))
	var k: Transform3D = _kasi[lr]
	var sivu := Vector3(1.0 if lr == "_r" else -1.0, 0, 0)
	_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, k.origin, k.origin + sivu * 0.35 - Vector3.UP * 0.5 + Vector3(0, 0, 0.15))
	_me.set_ik_orient("arm" + lr, k.basis.orthonormalized(), 1.0)


## Vasemman käden piste: kierteen kohta, johon käsi yltää tanssijan takaa oikealta (−1 = ei mikään). Pelastajan vasen
## olkapää on tanssijan selän puolella, joten kurkun edestä käsi kulkisi tanssijan hartian läpi: vain taka- ja oikea kylki.
## Alussa kaksi kierrosta on päällekkäin eikä käsi mahdu väliin: vasen käsi pitää vapaasta kaulasta oikean käden alta.
func _vasen_piste(olka: Vector3) -> int:
	var fr: int = _snake.front_index()
	if _vap_naky < 0.75:
		return VASEN_ALKU
	var nk := _kaula()
	var best := -1
	var bd := INF
	for i in range(_snake._c0, mini(fr + 6, Pyyttoni.KAHVA_I - 2)):
		var q: Vector3 = _snake.point_in(i, kb) - position
		var d := q.distance_to(olka)
		var ahdas := 0.0  # toinen kierros vieressä: sormet eivät mahdu väliin
		for j in range(_snake._c0, Pyyttoni.KAHVA_I):
			if absi(j - i) > 4:
				ahdas = maxf(ahdas, 0.15 - (_snake.point_in(j, kb) - position).distance_to(q))
		var hinta := absf(i - fr) * 0.006 + d * 0.6 + (10.0 if d > 0.56 else 0.0) + maxf(0.0, (q - nk).dot(_f) - (0.02 if i <= fr else 0.2)) * 20.0 + ahdas * 9.0
		if hinta < bd:
			bd = hinta
			best = i
	return best if bd < 5.0 else -1


func _reitti(v: float) -> Vector3:
	var nk := _kaula()
	for k in range(1, REITTI.size()):
		var a: Array = REITTI[k - 1]
		var b: Array = REITTI[k]
		if v <= b[0] or k == REITTI.size() - 1:
			var u := smoothstep(0.0, 1.0, clampf((v - a[0]) / (b[0] - a[0]), 0.0, 1.0))
			return nk + _r * lerpf(a[1], b[1], u) + Vector3.UP * lerpf(a[2], b[2], u) + _f * lerpf(a[3], b[3], u)
	return nk


## Maken niska pelastajan oikeassa kädessä: [paikka, suunta päähän] käärmeen luurangon avaruudessa (pyyttoni.gd kahva).
func _kahva() -> Array:
	var sk: Skeleton3D = _me.skeleton
	var hx := Pose.rel_xf(sk, kb) * sk.get_bone_global_pose(sk.find_bone("hand_r"))
	var inv := Pose.rel_xf(kt.ch.skeleton, kb).affine_inverse()
	var ax := hx.basis * (_g_r.up_axis as Vector3)
	if ax.y < 0.0:
		ax = -ax
	return [inv * (hx * (_g_r.center as Vector3)), inv.basis * ax]


# --- Botti (testi ja video) --------------------------------------------------------

func _botti(delta: float) -> void:
	_bot_t -= delta
	if _bot_t > 0.0:
		return
	if _vaihe == "tartu":
		if _sy == "odota" and _syt > 0.12:
			tartu()
			_bot_t = 0.5
	elif _rytmi == "loysa" and _rt > 0.1:
		veda(_odotettu)
		_bot_t = bot


# --- Setelit -----------------------------------------------------------------------

## Seteli lentää yleisöstä lavalle (kuten tanko_game.gd _throw_bill).
func _throw_bill() -> void:
	var col: Color = [Color(0.55, 0.7, 0.85), Color(0.75, 0.6, 0.85), Color(0.55, 0.75, 0.5)].pick_random()
	var bill := B.mesh(self, B.boxm(Vector3(0.15, 0.004, 0.075)), Vector3.ZERO, col)
	var from := _f * randf_range(2.2, 3.2) + _r * randf_range(-1.5, 1.5) + Vector3.UP * 1.1
	var a := randf_range(-1.2, 1.2)
	var to := (_f * cos(a) + _r * sin(a)) * randf_range(0.5, 1.0) + Vector3.UP * 0.005
	bill.position = from
	_bills.append([bill, from, to, randf_range(-0.6, 0.0), randf_range(-6.0, 6.0)])


func _setelit(delta: float) -> void:
	for b in _bills:
		b[3] = minf(1.0, b[3] + delta * 1.2)
		var q := maxf(b[3], 0.0)
		var n: Node3D = b[0]
		n.position = (b[1] as Vector3).lerp(b[2], q) + Vector3.UP * sin(q * PI) * 0.8
		n.rotation = Vector3(0, b[4] * q, (1.0 - q) * b[4] * 0.5)


# --- Kamera ------------------------------------------------------------------------

## Rajaus laskemalla (unproject_position): kaula ruudun keskellä hieman ylempänä, kierre noin 110 px, tanssijan, käärmeen ja
## pelastajan päät sekä kädet mittarien välissä, eikä pelastaja peitä kaulaa. Kamera pysyy huoneessa.
func _frame_cam(vaihe: String, heti := false) -> void:
	var nk := _kaula()
	var U := Vector3.UP
	var vp := get_viewport().get_visible_rect().size
	var pisteet := _tarkkailtavat(vaihe)
	var estaja: Vector3 = _oma_paikka() + U * 1.62
	var estaja2: Vector3 = _oma_paikka() + U * 1.3
	var paras := INF
	var tav_px: float = {"tartu": 135.0, "kierra": 112.0, "loppu": 60.0, "rami": 60.0}.get(vaihe, 110.0) * vp.y / 720.0
	var keski := nk if vaihe in ["tartu", "kierra"] else nk - U * 0.45
	for ai in 13:
		for di in 12:
			for hi in 6:
				for li in 3:
					var az := deg_to_rad(-50.0 + ai * 100.0 / 12.0)
					var d := 1.1 + di * 0.18
					var suunta := _f * cos(az) + _r * sin(az)
					var eye := suunta * d + U * (1.25 + hi * 0.17)
					var g := position + eye
					if g.x < -7.3 or g.z < -3.0 or g.z > 1.8 or g.y > 2.8:  # lavan peili, sivuverhot ja valoraide
						continue
					var look := keski + U * (li - 1) * 0.12
					_cam.look_at_from_position(to_global(eye), to_global(look), U)
					var kp := _cam.unproject_position(to_global(keski)) / vp
					var px := _halkaisija_px(nk)
					var virhe: float = 3.0 * kp.distance_to(Vector2(0.5, 0.47)) + 1.2 * absf(px - tav_px) / tav_px
					for q: Vector3 in pisteet:
						if _cam.is_position_behind(to_global(q)):
							virhe += 5.0
							continue
						var s := _cam.unproject_position(to_global(q)) / vp
						virhe += 6.0 * maxf(0.0, maxf(0.09 - s.x, s.x - 0.91)) + 6.0 * maxf(0.0, maxf(0.15 - s.y, s.y - 0.8))
					for e: Vector3 in [estaja, estaja2]:
						if (e - eye).length() < (nk - eye).length() + 0.02:
							var ep := _cam.unproject_position(to_global(e)).distance_to(_cam.unproject_position(to_global(nk)))
							virhe += maxf(0.0, (110.0 - ep) / 110.0) * 2.0
					virhe += 0.15 * absf(rad_to_deg(az)) / 50.0
					if virhe < paras:
						paras = virhe
						_eye_n = eye
						_look_n = look
	if heti or _eye == Vector3.ZERO:
		_eye = _eye_n
		_look = _look_n


func _tarkkailtavat(vaihe: String) -> Array:
	var nk := _kaula()
	var U := Vector3.UP
	var out := [nk + U * 0.3, _oma_paikka() + U * 1.78]
	match vaihe:
		"tartu":
			out.append_array([nk + _r * 0.235 + _f * 0.235 + U * 0.17])
		"kierra":
			for k: Array in REITTI:
				out.append(nk + _r * k[1] + U * (k[2] + 0.12) + _f * k[3])
		_:
			out.append_array([Vector3.ZERO, _oma_paikka() + _r * 0.5])
	return out


## Kierteen halkaisija ruudulla (px).
func _halkaisija_px(nk: Vector3) -> float:
	var sivu := _cam.global_basis.x.normalized() * 0.14
	var c := to_global(nk)
	return _cam.unproject_position(c - sivu).distance_to(_cam.unproject_position(c + sivu))


func _aim_cam(delta: float) -> void:
	_eye = _eye.lerp(_eye_n, 1.0 - exp(-delta * 3.5))
	_look = _look.lerp(_look_n, 1.0 - exp(-delta * 3.5))
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake * 0.02
	_cam.look_at_from_position(to_global(_eye + sh), to_global(_look), Vector3.UP)


## Rajaus testille: projektiot osuuksina ruudusta ja koot pikseleinä.
func kehys() -> Dictionary:
	var vp := get_viewport().get_visible_rect().size
	var osuus := func(p: Vector3) -> Vector2: return _cam.unproject_position(to_global(p)) / vp
	var nk := _kaula()
	var paa: Vector3 = _snake.point_in(Pyyttoni.N - 1, kb) - position
	var niska: Vector3 = _snake.point_in(Pyyttoni.N - 3, kb) - position
	return {"kaula": osuus.call(nk), "kierre_px": _halkaisija_px(nk) * 720.0 / vp.y,
		"tanssija": osuus.call(nk + Vector3.UP * 0.2), "kaarme": osuus.call(paa),
		"kaarme_px": _halkaisija_px(niska) / 0.28 * Pyyttoni.HEAD_L * 720.0 / vp.y,
		"pelastaja": osuus.call(_me.transform * _me.bone_position("Head") + Vector3.UP * 0.08),
		"kasi_r": osuus.call(_me.transform * _me.bone_position("hand_r")), "kasi_l": osuus.call(_me.transform * _me.bone_position("hand_l"))}


# --- Loppu ja HUD ------------------------------------------------------------------

func _end(result: String) -> void:
	if is_queued_for_deletion():
		return
	_snake.kahva = Callable()
	if _snake.has_meta("pehmea"):
		_snake.remove_meta("pehmea")
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(result, {"aika": _t, "happi": _happi, "lipsut": _lipsut, "ohi": _ohi, "tips": _tips})
	queue_free()


func _ohje() -> String:
	match _vaihe:
		"tartu", "intro", "riuhtaisu":
			return "%s tartu Makea niskasta, kun pää pysähtyy   %s anna Ramin hoitaa" % [Settings.cap("interact", "Hiiri vasen"), Settings.cap("mount")]
		"kierra":
			if _rytmi == "puristus":
				return "ODOTA – Make puristaa   %s anna Ramin hoitaa" % Settings.cap("mount")
			return "%s kierrä auki vuorokäsin – odota puristuksen yli   %s anna Ramin hoitaa" % [Settings.pair("left", "right"), Settings.cap("mount")]
	return ""


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var font := ThemeDB.fallback_font
	if _valahdys > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.85, 0.8, 0.12 * _valahdys))
	var pk := _rytmi == "puristus" and _vaihe in ["tartu", "kierra"]
	var tila: String = {"intro": "lavalle", "tartu": "tartu niskasta", "kierra": "kierrä auki", "riuhtaisu": "Make riuhtaisi", "vapaa": "irti!",
		"rami": "Rami tulee", "loppu": "ohi"}.get(_vaihe, "")
	MG.box(ci, Rect2(20, 14, 660, 44), Color(0.1, 0.03, 0.07, 0.85), 8, 0, Color(1.0, 0.3, 0.5), 2)
	ci.draw_string(font, Vector2(20, 44), "MAKE KURISTAA · %s · kierteet auki %d/3 · lipsut %d/3" % [tila, mini(int(_vap), 3), _lipsut],
		HORIZONTAL_ALIGNMENT_CENTER, 660, 18, Color(1, 0.93, 0.95))
	if _vaihe in ["tartu", "kierra", "riuhtaisu"]:
		var w := 320.0
		var y := s.y - 88.0
		var r1 := Rect2(s.x / 2.0 - w - 14, y, w, 20)
		var r2 := Rect2(s.x / 2.0 + 14, y, w, 20)
		for r: Rect2 in [r1, r2]:
			MG.box(ci, r.grow(6), Color(0.08, 0.04, 0.06, 0.85), 8)
			ci.draw_rect(r, Color(0.22, 0.12, 0.15))
		var h := clampf(_happi / 100.0, 0.0, 1.0)
		var hc := Color(0.9, 0.15, 0.12).lerp(Color(0.3, 0.8, 0.4), smoothstep(0.2, 0.7, h))
		if h < 0.25 and fmod(_t, 0.4) < 0.2:
			hc = hc.lightened(0.5)
		ci.draw_rect(Rect2(r1.position, Vector2(w * h, r1.size.y)), hc)
		ci.draw_rect(Rect2(r1.position, Vector2(w * h, 5)), Color(1, 1, 1, 0.2))
		ci.draw_rect(Rect2(r2.position, Vector2(w * clampf(_vap / 3.0, 0.0, 1.0), r2.size.y)), Color(0.97, 0.78, 0.3))
		ci.draw_rect(Rect2(r2.position, Vector2(w * clampf(_vap / 3.0, 0.0, 1.0), 5)), Color(1, 1, 1, 0.25))
		for k in [1, 2]:
			ci.draw_line(Vector2(r2.position.x + w * k / 3.0, y - 3), Vector2(r2.position.x + w * k / 3.0, y + 23), Color(0.08, 0.04, 0.06), 3.0)
		ci.draw_string(font, Vector2(r1.position.x, y - 12), "TANSSIJAN HAPPI", HORIZONTAL_ALIGNMENT_LEFT, w, 15, Color(1, 0.93, 0.95))
		ci.draw_string(font, Vector2(r2.position.x, y - 12), "KIERRE AUKI", HORIZONTAL_ALIGNMENT_LEFT, w, 15, Color(1, 0.93, 0.95))
		if _vaihe == "kierra":
			for i in 2:
				var key := Settings.action_key(["left", "right"][i])
				var lit: bool = (_odotettu < 0) == (i == 0) and not pk
				var kr := Rect2(Vector2(s.x / 2.0 - 74 + i * 80, y - 78), Vector2(68, 50))
				MG.box(ci, kr, Color(0.98, 0.95, 0.85) if lit else Color(0.42, 0.38, 0.4), 8, 4, Color(1.0, 0.3, 0.5) if lit else Color(0.2, 0.15, 0.1), 2)
				ci.draw_string(font, kr.position + Vector2(0, 34), key, HORIZONTAL_ALIGNMENT_CENTER, kr.size.x, 24, Color(0.15, 0.1, 0.05))
	if _vaihe == "tartu" and not _cam.is_position_behind(to_global(_paa)):
		var c := _cam.unproject_position(to_global(_snake.point_in(Pyyttoni.N - 2, kb) - position))
		var nyt := _sy == "odota"
		var rc := Color(0.35, 0.95, 0.45) if nyt else Color(1, 1, 1, 0.65)
		ci.draw_arc(c, 52.0 if nyt else 60.0 + 6.0 * sin(_t * 5.0), 0, TAU, 48, Color(0, 0, 0, 0.5), 7.0, true)
		ci.draw_arc(c, 52.0 if nyt else 60.0 + 6.0 * sin(_t * 5.0), 0, TAU, 48, rc, 4.0, true)
	if pk and _vaihe == "kierra" and fmod(_t, 0.5) < 0.34:
		MG.box(ci, Rect2(s.x / 2.0 - 210, 126, 420, 44), Color(0.75, 0.06, 0.08, 0.92), 8, 0, Color(1, 0.9, 0.85), 2)
		ci.draw_string(font, Vector2(s.x / 2.0 - 210, 156), "PURISTUS – ÄLÄ VEDÄ!", HORIZONTAL_ALIGNMENT_CENTER, 420, 23, Color(1, 0.95, 0.92))
	if _say_t > 0.0 and _say != "":
		var w2 := clampf(font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 48.0, 420.0, s.x - 40.0)
		MG.box(ci, Rect2((s.x - w2) / 2.0, 72, w2, 46), Color(0.98, 0.93, 0.9, 0.95), 10, 4, Color(0.45, 0.1, 0.2), 2)
		ci.draw_string(font, Vector2((s.x - w2) / 2.0, 102), _say, HORIZONTAL_ALIGNMENT_CENTER, w2, 19, Color(0.25, 0.06, 0.12))
