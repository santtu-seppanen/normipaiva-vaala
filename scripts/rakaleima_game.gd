extends CanvasLayer
const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Lavastus := preload("res://scripts/minilavastus.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Porukka := preload("res://scripts/laavu_porukka.gd")
const Mopo := preload("res://scripts/mopo.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
## Räkäleima (Oulujärven lavan piha): rahaton kopioi tuoreen leiman pihalla juovan teinin kädestä.
## Vaihe 1 "kopio": vie oma käsi teinin kämmenselän leiman päälle (hiiri) ja paina vasenta nappia pohjaan. Muste kuivuu
##   noin 16 sekunnissa, joten se tarttuu sitä paremmin, mitä tuoreempaa se on; R kostuttaa kämmenen ("räkä"), jolloin muste
##   irtoaa paremmin. Teini vilkaisee välillä (merkki ennen vilkaisua): painaminen hänen katsoessaan herättää epäilyn.
## Vaihe 2 "peili": kopio tulee kätesi päälle PEILIKUVANA (kasvot vastakkain painettu). Välilyönti painaa käden vielä
##   toiseen käteen kun merkki on vihreällä: kuva kääntyy oikein päin mutta haalistuu. Enter näyttää sellaisenaan.
## Paikka on lavan piha 3D:nä (minilavastus.gd): teini nojaa kaapelikelapöytään ja näyttää kämmenselkäänsä, pelaajan kädet ovat
## oman hahmon kädet. Hiiri liikuttaa kättä teinin kämmenselän tasossa.
## F / Esc keskeyttää. finished({ok, q, mirrored, caught}): q = kopion laatu 0–1, mirrored = peilikuva.

signal finished(result: Dictionary)

const DRY_T := 16.0  # tuoreen musteen kuivumisaika (s)
const INK := Color(0.36, 0.12, 0.56)
const SILMA := Vector3(0.0, 1.5, 0.5)
const LEIMA_AT := Vector3(0.12, 1.32, -0.14)  # teinin kämmenselän keskikohta
const POYTA_Y := 1.0
const MIN_Q := 0.12
const TEEN_LINES := ["Joo, tää leima on vielä märkä. Älä hierro.", "Portsari leimas mut juuri. Kylmä on se leimasin.",
	"Mä en pese kättä koko iltana, ettei leima lähde.", "Mitä sää tuijotat mun kättä?"]
const LINES := {
	"kopio": ["Käsi teinin leiman päälle ja vasen nappi pohjaan. Muste kuivuu kohta!",
		"Kostuta kämmen (R), niin muste irtoaa paremmin.", "Odota, että teini kääntää katseen pois."],
	"peili": ["Peilikuva! Portsari huomaa sen. Paina käsi toiseen käteen, niin kuva kääntyy.",
		"Kasvot vastakkain painettu kuva on aina väärinpäin."],
}

var drunk := 0.0
var day_stamp := "4172"  # päivän leimassa näkyvä nelinumeroinen koodi (peilikuvassa kopio on takaperin)

var _root: Control
var _info: Label
var _tip: Label
var _keys: Control
var _phase := "kopio"
var _t := 0.0
var _done := false
var _raw := Vector2.ZERO
var _mouse := Vector2.ZERO
var _lmb := false
var _lift := 1.0
var _press_t := 0.0
var _acc := 0.0
var _blur := 0.0
var _moist := 0.0
var _susp := 0.0
var _gaze := "away"
var _gaze_t := 3.0
var _talk_t := 0.0
var _q := 0.0
var _mirror := true
var _flip_marker := 0.0
var _end_t := -1.0
var _end_res := {}
var _contact_sfx := 0.0
var _sz := Vector2(1280, 720)
var _lava: Node
var _teini: Node3D
var _mina: Node3D
var _olka0 := Vector3.ZERO
var _n := Vector3.BACK  # teinin kämmenselästä ulos
var _kopio_l: Label3D  # oikean kämmenen peilikuva
var _vasen_l: Label3D  # vasemman kämmenselän oikein päin käännetty kuva
var _teini_l: Label3D
var _katse := 0.8
var _peili_t := 0.0
var _kaanto := -1.0  # käsi toiseen käteen -liikkeen aika


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	layer = 6
	_lavasta()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	_root.gui_input.connect(_gui)
	add_child(_root)
	_info = _label(24, 40.0, false)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_tip = _label(22, -90.0, true)
	_tip.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	_tip.text = (LINES.kopio as Array)[0]
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_raw = _root.get_local_mouse_position()
	_gaze_t = randf_range(3.0, 5.0)


func _label(size: int, y: float, bottom: bool) -> Label:
	return B.hud_label(self, size, y, bottom)


# --- Tila -------------------------------------------------------------------------------------------------------

func wet() -> float:
	return clampf(1.0 - _t / DRY_T, 0.0, 1.0)


func _stamp_c() -> Vector2:
	return _lava.ruutu(LEIMA_AT + _n * 0.015) * _unit()


func _unit() -> float:
	return _sz.y / 720.0


func _align() -> float:
	return clampf(1.0 - _mouse.distance_to(_stamp_c()) / (62.0 * _unit()), 0.0, 1.0)


func _gui(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		_raw = ev.position
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_lmb = ev.pressed
		if not ev.pressed:
			_release()


# Näppäimet luetaan _inputissa: _root ei saa näppäimistön kohdistusta, joten gui_input ei näe niitä.
func _input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not _done:
		match ev.keycode:
			KEY_R:
				kostuta()
			KEY_SPACE:
				flip()
			KEY_ENTER, KEY_KP_ENTER:
				accept()


## Kostuttaa kämmenen (näppäin R).
func kostuta() -> void:
	if _phase != "kopio" or _done:
		return
	_moist = 1.0
	Sfx.play("water", -10.0, 1.6, 0.4)
	if _lava != null:
		Roiskeet.polly3d(_lava.stage, _osoitettu(0.06 + 0.1 * _lift), Color(0.85, 0.96, 0.95, 0.9), 10, 0.7, 0.014, false, -4.0, 0.5)
	_tip.text = "Kämmen märkänä. Muste irtoaa nyt helpommin."


func _process(delta: float) -> void:
	if _done:
		return
	_sz = _root.size
	_t += delta
	_talk_t += delta
	var wob := Vector2(sin(_t * 5.0), cos(_t * 4.3)) * drunk * 14.0
	_mouse = _raw + wob
	_kadet(delta)
	_root.queue_redraw()
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish({"ok": false, "caught": false, "aborted": true})
		return
	if _end_t >= 0.0:
		_end_t -= delta
		if _end_t <= 0.0:
			_finish(_end_res)
		return
	_moist = maxf(_moist - delta * 0.1, 0.0)
	if _phase == "kopio":
		_copy_tick(delta)
	else:
		_flip_marker = 0.5 + 0.5 * sin(_t * 3.2)
	_info.text = _status()
	if _phase == "kopio":
		_keys.set_text("[Hiiri] vie käsi leimalle   [Hiiri vasen] paina   [R] kostuta kämmen   %s lopeta" % Settings.cap("mount"))
	else:
		_keys.set_text("[Välilyönti] käsi toiseen käteen   [Enter] jätä sellaiseksi   %s lopeta" % Settings.cap("mount") if _mirror else "")


func _status() -> String:
	if _phase == "kopio":
		return "Tuore leima teinin kädessä: muste märkää %d %%" % roundi(wet() * 100.0)
	return "Kopio kädessä (%d %%): %s" % [roundi(_q * 100.0), "peilikuva" if _mirror else "oikein päin"]


# --- Vaihe 1: kopiointi --------------------------------------------------------------------------------------

func _copy_tick(delta: float) -> void:
	# Teinin katse: juo (poispäin) → merkki → vilkaisee.
	_gaze_t -= delta
	if _gaze_t <= 0.0:
		match _gaze:
			"away":
				_gaze = "warn"
				_gaze_t = 0.7
			"warn":
				_gaze = "look"
				_gaze_t = randf_range(1.0, 1.4)
			_:
				_gaze = "away"
				_gaze_t = randf_range(2.5, 5.0)
	var contact := _lmb and _lift < 0.18
	_lift = move_toward(_lift, 0.0 if _lmb else 1.0, delta * (5.0 if _lmb else 4.0))
	var al := _align()
	if contact and al > 0.15:
		_press_t += delta
		_blur = lerpf(_blur, 1.0 - al, minf(delta * 4.0, 1.0))
		var moist_k := 0.45 + 0.55 * _moist
		_acc += al * wet() * moist_k * delta
		_contact_sfx -= delta
		if _contact_sfx <= 0.0:
			_contact_sfx = 0.35
			Sfx.play("cloth", -18.0, 0.8)
	# Epäily: katse + painaminen. Käden vienti vain lähelle ei vielä paljasta, mutta vilkaisu sen yllä hieman.
	var rate := -0.5
	if contact:
		rate = {"look": 1.15, "warn": 0.3}.get(_gaze, 0.08)
	elif _gaze == "look" and al > 0.1:
		rate = 0.25
	_susp = clampf(_susp + rate * delta, 0.0, 1.0)
	if _susp >= 1.0:
		_caught()
		return
	if wet() <= 0.0 and _press_t < 0.3:
		_tip.text = "Muste ehti kuivua. Ei tartu enää."
		_end_res = {"ok": false, "caught": false, "dry": true}
		_end_t = 1.6
		return
	if _talk_t > 7.0 and _gaze == "away":
		_talk_t = 0.0
		_tip.text = "Teini: \"%s\"" % TEEN_LINES.pick_random()


func _release() -> void:
	if _done or _phase != "kopio" or _end_t >= 0.0:
		return
	if _press_t >= 0.3:
		_q = clampf(_acc / 1.0, 0.0, 1.0)
		if _q < MIN_Q:
			_tip.text = "Ei tarttunut. Osu leimaan, paina pitkään ja kostuta kämmen (R)."
			_press_t = 0.0
			_acc = 0.0
			return
		_phase = "peili"
		_mirror = true
		_t = _t  # muste kuivuu edelleen
		Sfx.play("coin", -8.0, 0.7)
		_tip.text = (LINES.peili as Array)[0]
	else:
		_press_t = 0.0


func _caught() -> void:
	Sfx.palaute("havio")
	_tip.text = "Teini: \"Hei! Mitä sää teet mun kädelle?!\""
	_end_res = {"ok": false, "caught": true}
	_end_t = 1.8


# --- Vaihe 2: peilikuva ---------------------------------------------------------------------------------------

## Painaa käden toiseen käteen: kuva kääntyy oikein päin, mutta haalistuu (näppäin välilyönti).
func flip() -> void:
	if _phase != "peili" or _end_t >= 0.0 or not _mirror:
		return
	var tq := clampf(1.0 - absf(_flip_marker - 0.5) / 0.38, 0.0, 1.0)
	var dry_k := 0.25 + 0.75 * wet()
	_q = clampf(_q * (0.5 + 0.5 * tq) * (0.55 + 0.45 * dry_k), 0.0, 1.0)
	_mirror = false
	_kaanto = 0.0
	Sfx.play("paperi", -8.0)
	_tip.text = "Kuva kääntyi oikein päin%s." % ("" if tq > 0.6 else ", mutta jäi haaleaksi")
	_end_res = {"ok": true, "q": _q, "mirrored": false}
	_end_t = 2.4
	_info.text = _status()
	_keys.set_text("")


## Näyttää kopion sellaisenaan (peilikuvana).
func accept() -> void:
	if _phase != "peili" or _end_t >= 0.0:
		return
	_tip.text = "No, ehkä portsari ei katso tarkkaan..."
	_keys.set_text("")
	_end_res = {"ok": true, "q": _q, "mirrored": _mirror}
	_end_t = 1.2


func _finish(res: Dictionary) -> void:
	if _done:
		return
	_done = true
	finished.emit(res)
	queue_free()


# --- 3D-lavastus ------------------------------------------------------------------------------------------------

func _lavasta() -> void:
	_lava = Lavastus.luo(self, {"yla": Color(0.1, 0.15, 0.36), "ala": Color(0.93, 0.58, 0.42), "usva": Color(0.62, 0.45, 0.45), "tiheys": 0.006,
		"aurinko": Vector3(-14, 118, 0), "valo": Color(1.0, 0.66, 0.42), "teho": 0.75, "varjo": Color(0.56, 0.56, 0.82), "varjoteho": 0.5, "fov": 47.0})
	var st: Node3D = _lava.stage
	_lava.cam.near = 0.1
	_lava.cam.look_at_from_position(SILMA, SILMA + Vector3(0, -0.17, -1.0), Vector3.UP)
	_n = (SILMA - LEIMA_AT).normalized()
	_piha(st)
	_poyta(st)
	_teini = Looks.make(st, {"shirt": Color(0.2, 0.32, 0.52), "pants": Color(0.13, 0.14, 0.2), "hair": "Hair_SimpleParted", "hair_color": Color(0.62, 0.47, 0.26),
		"height": 1.74, "shoe": "lenkkari", "cap": ""})
	_teini.position = Vector3(-0.02, 0, -0.55)
	_teini.rotation.y = PI
	_teini.play("Idle", 0.0, 0.8)
	Ote.hold(_teini, "_r", Porukka.sandels(), 0.033, Vector3(0, 0.06, 0), {"pysty": 1.0})
	_mina = Looks.make(st, Looks.player())
	_mina.play("Idle", 0.0)
	_mina.refresh_pose()
	_olka0 = (_mina.bone_position("upperarm_l") + _mina.bone_position("upperarm_r")) / 2.0
	_teini_l = _leimakuva(st)
	_kopio_l = _leimakuva(st)
	_kopio_l.no_depth_test = true  # kämmen on kupera: numerot jäisivät osin ihon alle
	_vasen_l = _leimakuva(st)
	_kadet(0.0)


## Leiman numerot ihon päällä (Label3D: takaa katsottuna sama kuva on peilikuva).
func _leimakuva(st: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = day_stamp
	l.font_size = 96
	l.pixel_size = 0.055 / 220.0
	l.outline_size = 10
	l.shaded = true
	l.double_sided = true
	l.visible = false
	st.add_child(l)
	return l


func _piha(st: Node3D) -> void:
	var kohina := FastNoiseLite.new()
	kohina.frequency = 0.9
	_lava.pinta(60, 60, func(u: float, v: float) -> Vector3:
		var x := lerpf(-24.0, 24.0, u)
		var z := lerpf(3.0, -34.0, v)
		return Vector3(x, 0.03 * kohina.get_noise_2d(x, z), z), Lavastus.maapinta(), func(_u: float, _v: float, p: Vector3) -> Color:
			var sora := Color(0.42, 0.37, 0.31).lerp(Color(0.56, 0.49, 0.4), 0.5 + 0.5 * kohina.get_noise_2d(p.x * 3.0, p.z * 3.0))
			return sora.lerp(Color(0.2, 0.28, 0.13), smoothstep(7.0, 10.0, absf(p.x + 1.0) + 0.8 * kohina.get_noise_2d(p.x, p.z))))
	_lava.ruoho(Rect2(-20, -20, 40, 18), 2600, func(_x: float, _z: float) -> float: return 0.0, 0.3, Color(0.14, 0.22, 0.08), Color(0.42, 0.46, 0.22),
		func(x: float, _z: float) -> float: return smoothstep(7.5, 10.5, absf(x + 1.0)))
	var puut := []
	for k in 11:
		puut.append([Vector3(-19.0 + k * 3.7, 0, -19.5 - 2.0 * (k % 3)), 8.5 + (k * 5 % 4), "koivu" if k % 2 == 0 else "kuusi"])
	puut.append([Vector3(6.4, 0, -8.5), 7.5, "koivu"])
	puut.append([Vector3(-8.2, 0, -9.0), 8.0, "koivu"])
	_lava.metsa(puut)
	# Tanssilava: punamultainen lautaseinä, valaistut ikkunat ja ovi, räystään alla kyltti.
	var lava := Node3D.new()
	lava.position = Vector3(-1.6, 0, -14.0)
	st.add_child(lava)
	var puna := Color(0.5, 0.15, 0.1)
	for k in 44:
		B.mesh(lava, B.boxm(Vector3(0.24, 2.9, 0.06)), Vector3(-5.4 + k * 0.25, 1.65, 0), puna.darkened(0.07 * (k * 7 % 4)))
	B.mesh(lava, B.boxm(Vector3(11.2, 0.35, 0.3)), Vector3(0, 0.12, 0), Color(0.42, 0.41, 0.4))
	for x: float in [-4.3, -2.3, 2.3, 4.3]:
		B.mesh(lava, B.boxm(Vector3(1.35, 1.15, 0.05)), Vector3(x, 1.85, 0.04), Color.WHITE).material_override = B.unshaded(Color(1.0, 0.78, 0.4))
		for s: Array in [[Vector3(1.5, 0.09, 0.08), Vector3(0, 0.6, 0)], [Vector3(1.5, 0.09, 0.08), Vector3(0, -0.6, 0)], [Vector3(0.09, 1.25, 0.08), Vector3(-0.71, 0, 0)],
				[Vector3(0.09, 1.25, 0.08), Vector3(0.71, 0, 0)], [Vector3(0.05, 1.15, 0.07), Vector3.ZERO], [Vector3(1.35, 0.05, 0.07), Vector3(0, 0.1, 0)]]:
			B.mesh(lava, B.boxm(s[0]), Vector3(x, 1.85, 0.07) + s[1], Color(0.93, 0.91, 0.86))
	B.mesh(lava, B.boxm(Vector3(1.5, 2.1, 0.05)), Vector3(0, 1.3, 0.04), Color.WHITE).material_override = B.unshaded(Color(0.98, 0.66, 0.3))
	for x: float in [-0.8, 0.8]:
		B.mesh(lava, B.boxm(Vector3(0.12, 2.2, 0.1)), Vector3(x, 1.3, 0.07), Color(0.93, 0.91, 0.86))
	B.mesh(lava, B.boxm(Vector3(12.2, 0.12, 3.2)), Vector3(0, 3.55, -0.75), Color(0.2, 0.19, 0.21), Vector3(24, 0, 0))
	B.mesh(lava, B.boxm(Vector3(12.2, 0.2, 0.06)), Vector3(0, 2.95, 0.72), Color(0.9, 0.88, 0.82))
	var kyltti := B.sign_plate(lava, "TANSSIT", Color(0.95, 0.9, 0.72), Color(0.45, 0.08, 0.06), 0.5, 60, Color(0.45, 0.08, 0.06), "sivellin", {"laji": Kyltit.PUU})
	kyltti.position = Vector3(0, 2.68, 0.35)
	# Lautaaita ja valonauha pylväiden välissä.
	for k in 34:
		if k in [15, 16, 17, 18]:
			continue  # portin aukko
		B.mesh(st, B.boxm(Vector3(0.2, 0.95, 0.03)), Vector3(-9.0 + k * 0.52, 0.5, -10.0), Color(0.45, 0.34, 0.23).darkened(0.08 * (k * 5 % 3)))
	for v: Array in [[-9.0, 7.6], [0.4, 7.7]]:
		for y: float in [0.3, 0.75]:
			B.mesh(st, B.boxm(Vector3(v[1], 0.07, 0.04)), Vector3(v[0] + v[1] / 2.0 - 0.1, y, -10.04), Color(0.36, 0.27, 0.18))
	var varit := [Color(1.0, 0.8, 0.35), Color(1.0, 0.36, 0.26), Color(0.45, 0.85, 1.0), Color(0.55, 0.95, 0.45)]
	var pylvaat := [Vector3(-6.2, 2.9, -5.6), Vector3(-1.9, 2.9, -6.2), Vector3(2.6, 2.9, -5.6), Vector3(7.0, 2.9, -6.0)]
	for i in 4:
		B.mesh(st, B.cyl(0.05, 0.06, 2.95), Vector3(pylvaat[i].x, 1.47, pylvaat[i].z), Color(0.4, 0.31, 0.22))
		if i == 3:
			break
		var ed: Vector3 = pylvaat[i]
		for k in range(1, 13):
			var p: Vector3 = (pylvaat[i] as Vector3).lerp(pylvaat[i + 1], k / 12.0) - Vector3(0, 0.42 * sin(k / 12.0 * PI), 0)
			B.tube(st, ed, p, 0.008, Color(0.08, 0.08, 0.08))
			B.mesh(st, B.sphere(0.055, 10), p - Vector3(0, 0.08, 0), Color.WHITE).material_override = B.unshaded(varit[k % 4])
			ed = p
	var valo := OmniLight3D.new()
	valo.position = Vector3(-0.7, 2.3, 0.4)
	valo.light_color = Color(1.0, 0.84, 0.62)
	valo.light_energy = 0.9
	valo.omni_range = 4.5
	st.add_child(valo)
	var mopo := Node3D.new()
	st.add_child(mopo)
	Mopo.build_model(mopo, "pappa", Mopo.MopoMalli.PUNAINEN, {"tuki": true, "kori": true})
	mopo.position = Vector3(1.5, 0, -2.3)
	mopo.rotation.y = 1.15
	for k in 2:
		var ch := Looks.make(st, [{"model": "female", "shirt": Color(0.8, 0.3, 0.4), "pants": Color(0.2, 0.25, 0.42), "hair": "Hair_Long", "hair_color": Color(0.5, 0.32, 0.18),
			"height": 1.66, "shoe": "lenkkari"}, {"shirt": Color(0.2, 0.22, 0.24), "pants": Color(0.3, 0.36, 0.5), "hair": "Hair_Buzzed", "hair_color": Color(0.3, 0.22, 0.15),
			"height": 1.8, "shoe": "lenkkari"}][k])
		ch.position = Vector3(-2.35 + k * 0.95, 0, -4.4)
		ch.rotation.y = -1.25 if k == 0 else 1.25
		ch.play("Idle", 0.0, 0.85 + 0.2 * k)


## Kaapelikela pöytänä: lankkukansi, pultit ja keskilieriö; päällä tölkki, tuhkakuppi ja korkkeja.
func _poyta(st: Node3D) -> void:
	var n := Node3D.new()
	n.position = Vector3(-0.05, 0, -0.1)
	st.add_child(n)
	var puu := Color(0.52, 0.38, 0.24)
	var r := 0.4
	for k in 7:
		var x := (k - 3) * 0.114
		var z := sqrt(maxf(r * r - x * x, 0.01))
		for y: float in [POYTA_Y - 0.02, 0.12]:
			B.mesh(n, B.boxm(Vector3(0.109, 0.04, z * 2.0)), Vector3(x, y, 0), puu.darkened(0.06 * (k * 3 % 4)))
	B.mesh(n, B.cyl(0.2, 0.2, POYTA_Y - 0.14, 18), Vector3(0, POYTA_Y / 2.0 + 0.04, 0), puu.darkened(0.25))
	for k in 6:
		var a := TAU * k / 6.0
		B.mesh(n, B.cyl(0.013, 0.013, 0.012, 6), Vector3(cos(a) * 0.17, POYTA_Y + 0.004, sin(a) * 0.17), Color(0.4, 0.38, 0.38))
	var tolkki: Node3D = Porukka.sandels()
	tolkki.position = Vector3(-0.27, POYTA_Y, 0.02)
	n.add_child(tolkki)
	B.mesh(n, B.cyl(0.05, 0.04, 0.025, 16), Vector3(-0.12, POYTA_Y + 0.012, -0.24), Color(0.55, 0.57, 0.6))
	for k in 4:
		B.mesh(n, B.cyl(0.013, 0.0145, 0.006, 12), Vector3([-0.16, -0.05, 0.22, 0.14][k], POYTA_Y + 0.003, [0.1, -0.1, -0.14, -0.27][k]),
			[Color(0.8, 0.65, 0.2), Color(0.7, 0.12, 0.1), Color(0.75, 0.75, 0.78), Color(0.8, 0.65, 0.2)][k])


## Käsi: kämmenen (kampi = 1) tai kämmenselän keskikohta pisteeseen p, sormet suuntaan f ja kämmen suuntaan sisaan.
func _kasi(ch: Node3D, lr: String, p: Vector3, f: Vector3, sisaan: Vector3, kyynar: Vector3) -> void:
	var inv := ch.global_transform.affine_inverse()
	var s := sisaan.normalized()
	var fw := (f - s * f.dot(s)).normalized()
	ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * (p - fw * 0.075), inv * kyynar)
	ch.set_ik_orient("arm" + lr, Pose.palm_basis(ch, lr, inv.basis * fw, inv.basis * s), 1.0)
	ch.set_open_hand(lr, 0.85, true)


## Leimakuva käden pintaan: puoli = +1 kämmenselkä, -1 kämmen; peili = nähdään takaa.
func _leima_kateen(l: Label3D, p: Vector3, ulos: Vector3, peili: bool, alpha: float) -> void:
	l.visible = alpha > 0.02
	var z := ulos.normalized()
	var y := (Vector3.UP - z * z.y).normalized()
	l.global_transform = Transform3D(Basis(y.cross(z), y, z) if not peili else Basis(z.cross(y), y, -z), p)
	l.modulate = Color(INK.r, INK.g, INK.b, clampf(alpha, 0.0, 1.0))
	l.outline_modulate = Color(INK.r, INK.g, INK.b, clampf(alpha * 0.3, 0.0, 1.0))


func _kadet(delta: float) -> void:
	# Teinin katse: poispäin, liukuu takaisin, katsoo käsiin.
	_katse = lerpf(_katse, {"away": 0.85, "warn": 0.35}.get(_gaze, 0.0), 1.0 - exp(-delta * 7.0))
	_teini.set_override("neck_01", Vector3.UP, _katse * 0.5)
	_teini.set_override("Head", Vector3.UP, _katse * 0.5)
	# Oma runko kameran alla: pää ja jalat piiloon.
	var b := Basis(Vector3.RIGHT, -0.4)
	_mina.transform = Transform3D(b, SILMA + Vector3(0, -0.24, 0.02) - b * _olka0)
	var sk: Skeleton3D = _mina.skeleton
	for luu: String in ["neck_01", "thigh_l", "thigh_r"]:
		var i := sk.find_bone(luu)
		sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)
		if luu == "neck_01":
			sk.set_bone_pose_position(i, sk.get_bone_rest(i).origin * -0.4)
	var kyyn_r := Vector3(0.5, 0.75, 0.45)
	if _phase == "kopio":
		_kasi(_teini, "_l", LEIMA_AT - _n * 0.012, Vector3(-0.5, 0.85, 0), -_n, Vector3(0.5, 0.95, -0.35))
		_leima_kateen(_teini_l, LEIMA_AT + _n * 0.006, _n, false, 0.4 + 0.55 * wet())
		var p := _osoitettu(0.022 + 0.1 * _lift)
		_kasi(_mina, "_r", p + _n * 0.012, Vector3(-0.12, 1, 0), -_n, kyyn_r)
		_kasi(_mina, "_l", Vector3(-0.3, 0.95, 0.35), Vector3(0.2, 0.0, -1), Vector3.DOWN, Vector3(-0.5, 0.8, 0.6))
		return
	_teini.clear_ik_chain("arm_l")
	_teini.set_open_hand("_l", 0.0)
	_teini_l.visible = false
	_peili_t += delta
	if _kaanto >= 0.0:
		_kaanto += delta
	# Oma vasen käsi: kämmenselkä kameraan. Oikea: kämmen kameraan, käännössä vasemman päälle ja takaisin.
	var vas := Vector3(-0.12, 1.36, -0.01)
	var oik := Vector3(0.13, 1.36, -0.01)
	var nv := (SILMA - vas).normalized()
	var no := (SILMA - oik).normalized()
	_kasi(_mina, "_l", vas - nv * 0.012, Vector3(0.12, 1, 0), -nv, Vector3(-0.5, 0.75, 0.45))
	var k := smoothstep(0.0, 0.35, _kaanto) * (1.0 - smoothstep(0.75, 1.15, _kaanto)) if _kaanto >= 0.0 else 0.0
	var kulma := PI * k  # kämmen kääntyy pystyakselin ympäri
	var ulos := no.slerp(nv, k).rotated(Vector3.UP, kulma)
	var at := oik.lerp(vas + nv * 0.034, k) + Vector3(0.0, 0.0, 0.07 * sin(k * PI))
	_kasi(_mina, "_r", at - ulos * 0.012, Vector3(-0.12, 1, 0), ulos, kyyn_r)
	_leima_kateen(_kopio_l, at + ulos * 0.022, ulos, true, 0.3 + 0.65 * _q if k < 0.2 else 0.0)
	_leima_kateen(_vasen_l, vas + nv * 0.006, nv, false, 0.25 + 0.7 * _q if _kaanto > 0.6 else 0.0)


## Hiiren osoittama piste teinin kämmenselän suuntaisessa tasossa, joka on nosto-metrin päässä siitä.
func _osoitettu(nosto: float) -> Vector3:
	var c: Camera3D = _lava.cam
	var ruutu := _mouse / _sz * Vector2(1280, 720) if _root != null and _root.get_rect().has_point(_mouse) else Vector2(900, 560)
	var h := tan(deg_to_rad(c.fov / 2.0))
	var suunta := (c.global_basis * Vector3((ruutu.x - 640.0) / 360.0 * h, (360.0 - ruutu.y) / 360.0 * h, -1.0)).normalized()
	var o := c.global_position
	var t := (LEIMA_AT + _n * nosto - o).dot(_n) / minf(suunta.dot(_n), -0.2)
	return o + suunta * minf(t, 0.75)


# --- Piirto (vain käyttöliittymä) -----------------------------------------------------------------------------

func _draw_root() -> void:
	var u := _unit()
	if _phase == "kopio":
		_kohdistus(u)
		_meters(u)
	else:
		_kaannosmittari(u)


## Leiman paikka oman käden alla: rengas ja haaleat numerot, sekä teinin epäily kysymysmerkkinä.
func _kohdistus(u: float) -> void:
	var f := ThemeDB.fallback_font
	var c := _stamp_c()
	if _lift < 0.95 or _align() > 0.2:
		_root.draw_arc(c, 58.0 * u, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 2.0 * u, true)
		_root.draw_string(f, c + Vector2(-60, 12) * u, day_stamp, HORIZONTAL_ALIGNMENT_CENTER, 120.0 * u, int(32 * u), Color(1, 1, 1, 0.35))
	if _gaze != "away" or _susp > 0.15:
		var paa: Vector2 = _lava.ruutu(_teini.global_position + Vector3(0.16, 1.6, 0)) * u
		_root.draw_string_outline(f, paa, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), 8, Color(0.15, 0.08, 0.02))
		_root.draw_string(f, paa, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, int(54 * u), Color(1, 0.85, 0.2))


func _meters(u: float) -> void:
	var f := ThemeDB.fallback_font
	var x := 36.0 * u
	var y := _sz.y * 0.2
	MG.box(_root, Rect2(x - 14.0 * u, y - 30.0 * u, 250.0 * u, (190.0 if _press_t > 0.0 else 146.0) * u), Color(0.08, 0.07, 0.1, 0.72), 10)
	# Musteen kuivuminen.
	_root.draw_rect(Rect2(x, y, 220.0 * u, 16.0 * u), Color(0, 0, 0, 0.5))
	_root.draw_rect(Rect2(x, y, 220.0 * u * wet(), 16.0 * u), INK.lightened(0.15))
	_root.draw_string(f, Vector2(x, y - 6.0 * u), "Muste märkää", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u), Color(0.9, 0.85, 1))
	_root.draw_rect(Rect2(x, y + 44.0 * u, 220.0 * u, 16.0 * u), Color(0, 0, 0, 0.5))
	_root.draw_rect(Rect2(x, y + 44.0 * u, 220.0 * u * _moist, 16.0 * u), Color(0.7, 0.95, 0.75))
	_root.draw_string(f, Vector2(x, y + 38.0 * u), "Kämmen kostea", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u), Color(0.85, 1, 0.9))
	# Epäily.
	_root.draw_rect(Rect2(x, y + 88.0 * u, 220.0 * u, 16.0 * u), Color(0, 0, 0, 0.5))
	_root.draw_rect(Rect2(x, y + 88.0 * u, 220.0 * u * _susp, 16.0 * u), Color(1.0, 0.5 - 0.35 * _susp, 0.15))
	_root.draw_string(f, Vector2(x, y + 82.0 * u), "Teinin epäily", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u), Color(1, 0.9, 0.7))
	# Kopion laatu painaessa.
	if _phase == "kopio" and _press_t > 0.0:
		_root.draw_rect(Rect2(x, y + 132.0 * u, 220.0 * u, 16.0 * u), Color(0, 0, 0, 0.5))
		_root.draw_rect(Rect2(x, y + 132.0 * u, 220.0 * u * clampf(_acc, 0.0, 1.0), 16.0 * u), Color(0.95, 0.85, 0.3))
		_root.draw_string(f, Vector2(x, y + 126.0 * u), "Kopion tarttuminen", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * u), Color(1, 0.95, 0.7))


## Vaihe 2: nimilaput käsien alla ja ajoitusmittari, jossa merkki pysäytetään vihreälle.
func _kaannosmittari(u: float) -> void:
	var x := _sz.x / 2.0
	if _kaanto < 0.0 or _kaanto > 1.1:
		var peili := _mirror
		var at: Vector2 = _lava.ruutu(Vector3(0.13 if peili else -0.12, 1.51, -0.01)) * u
		MG.sign(_root, Rect2(at - Vector2(105, 22) * u, Vector2(210, 40) * u), "PEILIKUVA!" if peili else "OIKEIN PÄIN", Color(0.55, 0.12, 0.1) if peili else Color(0.14, 0.4, 0.2),
			Color(1, 0.95, 0.85), int(22 * u))
	if not _mirror or _end_t >= 0.0:
		return
	var bar := Rect2(x - 230.0 * u, _sz.y * 0.8, 460.0 * u, 20.0 * u)
	MG.box(_root, bar.grow(8.0 * u), Color(0.08, 0.07, 0.1, 0.85), 8)
	_root.draw_rect(bar, Color(0.24, 0.23, 0.28))
	var gw := bar.size.x * 0.38
	_root.draw_rect(Rect2(x - gw / 2.0, bar.position.y, gw, bar.size.y), Color(0.3, 0.7, 0.35))
	_root.draw_rect(Rect2(x - gw * 0.2, bar.position.y, gw * 0.4, bar.size.y), Color(0.5, 0.95, 0.5))
	_root.draw_rect(Rect2(bar.position.x + bar.size.x * _flip_marker - 3.0 * u, bar.position.y - 6.0 * u, 6.0 * u, bar.size.y + 12.0 * u), Color.WHITE)
