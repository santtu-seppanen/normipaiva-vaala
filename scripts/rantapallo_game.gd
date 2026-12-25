extends CanvasLayer
## Rantajalkapallo (#250 P19): Kalajoen Hiekkasärkät, sivukuva. Pelaaja vasemmalla (A/D tai nuolet liikkuu, W/ylös hyppy, Väli potkaisee),
## kone oikealla. Ensin kolmeen maaliin voittaa (WIN_AT). Pallo pomppii hiekasta, maalien rimoista ja seinistä; maali on rimaa alempana.
## Esc lopettaa kesken (finished(false, ...)). Ottelun jälkeen Väli/E/klikkaus sulkee: finished(won, my, ai).
## juhannus = true: koivut ja siimalippu kentän laidalle (turnaus). Grafiikka: ranta, meri, dyynit, sateenvarjot, verkolliset maalit.

signal finished(won: bool, my_score: int, ai_score: int)

const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Lavastus := preload("res://scripts/minilavastus.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Looks := preload("res://scripts/looks.gd")
const Riemu := preload("res://scripts/riemu.gd")
const W := 1280.0
const H := 720.0
const GROUND := 600.0  # hiekan yläpinta (jalkojen y)
const GOAL_W := 130.0  # maalin leveys reunasta
const CROSSBAR := 430.0  # rimaan y; maali on sen alla
const BALL_R := 21.0
const PL_W := 24.0  # pelaajan puolileveys
const PL_H := 124.0
const GRAV := 1500.0
const WIN_AT := 3
const INK := Color(0.1, 0.08, 0.06)
const S := 69.0  # kuvapistettä metrille: pelin 2D-taso on lavastuksen taso z = 0, hiekka y = 0
const FOV := 36.0
const HIEKKA := Color(0.93, 0.83, 0.62)

var juhannus := false

var _phase := "intro"  # intro | play | goal | over
var _t := 0.0
var _score := [0, 0]  # [pelaaja, kone]
var _pl := {"x": 330.0, "y": GROUND, "vx": 0.0, "vy": 0.0, "face": 1.0, "kick": 0.0, "kicked": false}
var _ai := {"x": 950.0, "y": GROUND, "vx": 0.0, "vy": 0.0, "face": -1.0, "kick": 0.0, "kicked": false}
var _ball := Vector2(640, 250)
var _bv := Vector2.ZERO
var _spin := 0.0
var _msg := ""
var _msg_t := 0.0
var _ai_err := 0.0
var _ai_react := 0.0
var _finished := false
var _root: Control
var _keys: Control
var _lava: Node
var _hahmot: Array[Node3D] = []  # pelaaja, kone
var _pallo: MeshInstance3D
var _yleiso: Array[Node3D] = []
var _askel := [0.0, 0.0]
var _maalintekija := -1


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_lavasta()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	add_child(_root)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_say("Ensin kolmeen maaliin voittaa", 2.4)
	_reset_play()
	Sfx.play("alert", -8.0, 1.2)


func _input(ev: InputEvent) -> void:
	if _finished:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE or ev.keycode == KEY_F:
			_end(false)
		elif _phase == "over" and _t > 0.6 and (ev.keycode == KEY_SPACE or ev.keycode == KEY_ENTER or ev.keycode == KEY_E):
			_end(_score[0] > _score[1])
		elif ev.keycode == KEY_SPACE and _phase == "play" and _pl.kick <= 0.0:
			_pl.kick = 0.24
			_pl.kicked = false
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if _phase == "over" and _t > 0.6:
			_end(_score[0] > _score[1])
		elif _phase == "play" and _pl.kick <= 0.0:
			_pl.kick = 0.24
			_pl.kicked = false


func _end(won: bool) -> void:
	if _finished:
		return
	_finished = true
	finished.emit(won, _score[0], _score[1])
	queue_free()


func _say(t: String, d := 1.6) -> void:
	_msg = t
	_msg_t = d


# --- Kulku ----------------------------------------------------------------------------------

func _reset_play() -> void:
	_pl.x = 330.0
	_ai.x = 950.0
	for p in [_pl, _ai]:
		p.y = GROUND
		p.vx = 0.0
		p.vy = 0.0
		p.kick = 0.0
	_ball = Vector2(640, 260)
	_bv = Vector2(randf_range(-60, 60), 0)
	_ai_err = randf_range(-40.0, 40.0)


func _process(delta: float) -> void:
	if _finished:
		return
	delta = minf(delta, 0.04)
	_t += delta
	_msg_t = maxf(0.0, _msg_t - delta)
	match _phase:
		"intro":
			if _t > 1.6:
				_phase = "play"
				_t = 0.0
		"play":
			_step(delta)
		"goal":
			for p: Dictionary in [_pl, _ai]:  # ilmassa ollut laskeutuu
				p.vx = 0.0
				_move_body(p, delta)
			if _t > 1.5:
				if _score.max() >= WIN_AT:
					_phase = "over"
					_t = 0.0
					Sfx.palaute("onnistuminen" if _score[0] > _score[1] else "havio")
					Riemu.juhli(self, [_hahmot[0 if _score[0] > _score[1] else 1]], 3, 3.5, false)
					if _score[0] > _score[1]:
						Riemu.juhli(self, _yleiso, 3, 3.5)
						Roiskeet.konfetti3d(_lava.stage, _maailma(_pl.x, GROUND - 150.0) + Vector3(0, 0, 0.6), [Color(0.12, 0.35, 0.78), Color(0.98, 0.98, 0.95), Color(0.95, 0.75, 0.15)])
				else:
					_reset_play()
					_phase = "play"
					_t = 0.0
	if _phase == "over":
		_keys.set_text("[Väli] Valmis")
	else:
		_keys.set_text("[A/D] Liiku   [W] Hyppää   [Väli] Potkaise   (ensin %d maaliin)   [Esc] Lopeta" % WIN_AT)
	_paivita_lava(delta)
	_root.queue_redraw()


func _step(delta: float) -> void:
	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0
	if dir != 0.0:
		_pl.face = dir
	_pl.vx = dir * 340.0
	if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) and _pl.y >= GROUND:
		_pl.vy = -640.0
	_move_ai(delta)
	for p in [_pl, _ai]:
		_move_body(p, delta)
	for sub in 2:  # kaksi alaskelta, ettei nopea pallo mene pelaajan läpi
		_move_ball(delta * 0.5)
		if _phase != "play":  # maali syntyi: toinen alaskel laskisi sen uudelleen
			return
		_hit_body(_pl)
		_hit_body(_ai)


func _move_body(p: Dictionary, delta: float) -> void:
	p.x = clampf(p.x + p.vx * delta, PL_W + 8.0, W - PL_W - 8.0)
	p.vy += GRAV * delta
	p.y += p.vy * delta
	if p.y >= GROUND:
		p.y = GROUND
		p.vy = 0.0
	p.kick = maxf(0.0, p.kick - delta)


func _move_ai(delta: float) -> void:
	_ai_react -= delta
	if _ai_react <= 0.0:
		_ai_react = 0.25
		_ai_err = randf_range(-34.0, 34.0)
	# Pysyy pallon oikealla puolella (oma maali oikealla) ja potkaisee kohti pelaajan maalia.
	var target: float = _ball.x + 58.0 + _ai_err * 0.4
	if _ball.x > _ai.x + 10.0:
		target = _ball.x + 70.0  # pallo takana: kierrä sen taakse
	if _ball.x > W - 200.0 and _ai.x < _ball.x:
		target = W - 220.0  # ei seisota oman maalin sisällä
	var dx: float = target - _ai.x
	_ai.vx = clampf(dx * 4.0, -250.0, 250.0)
	_ai.face = -1.0
	var near: float = _ai.x - _ball.x
	if _ai.kick <= 0.0 and near > -10.0 and near < 84.0 and _ball.y > GROUND - 120.0 and _ai.y >= GROUND - 6.0:
		_ai.kick = 0.24
		_ai.kicked = false
	if _ai.y >= GROUND and _ball.y < GROUND - 170.0 and absf(_ball.x - _ai.x) < 120.0 and _bv.y > 0.0 and randf() < 0.05:
		_ai.vy = -600.0  # puskupallo


func _move_ball(delta: float) -> void:
	var prev := _ball
	_bv.y += GRAV * delta
	_bv *= 1.0 - 0.1 * delta
	_ball += _bv * delta
	_spin += _bv.x * delta * 0.02
	if _ball.y > GROUND - BALL_R:
		_ball.y = GROUND - BALL_R
		if _bv.y > 120.0:
			Sfx.play("isku", -18.0, 0.7)
			_hiekkaa(_ball.x, 0.0, 5, 1.2)
		_bv.y = -_bv.y * 0.6 if _bv.y > 120.0 else 0.0
		_bv.x *= 1.0 - 1.8 * delta  # hiekka jarruttaa
	# Rima: pomppaa ylhäältä ja alhaalta.
	for side in [0, 1]:
		var in_goal: bool = _ball.x < GOAL_W + BALL_R if side == 0 else _ball.x > W - GOAL_W - BALL_R
		if in_goal and absf(_ball.y - CROSSBAR) < BALL_R + 5.0:
			if prev.y <= CROSSBAR:
				_ball.y = CROSSBAR - BALL_R - 5.0
				_bv.y = -absf(_bv.y) * 0.55
			else:
				_ball.y = CROSSBAR + BALL_R + 5.0
				_bv.y = absf(_bv.y) * 0.55
			Sfx.play("bike_clunk", -10.0)
	if _ball.y > CROSSBAR + 5.0:
		if _ball.x < 70.0:
			_goal(1)
			return
		if _ball.x > W - 70.0:
			_goal(0)
			return
	if _ball.x < BALL_R:
		_ball.x = BALL_R
		_bv.x = absf(_bv.x) * 0.6
	elif _ball.x > W - BALL_R:
		_ball.x = W - BALL_R
		_bv.x = -absf(_bv.x) * 0.6


## Pelaajan (suorakaide) ja pallon törmäys: lähin piste suorakaiteelta; potku antaa lisävauhtia kohti vastustajan maalia.
func _hit_body(p: Dictionary) -> void:
	var r := Rect2(p.x - PL_W, p.y - PL_H, PL_W * 2.0, PL_H)
	var cp := Vector2(clampf(_ball.x, r.position.x, r.end.x), clampf(_ball.y, r.position.y, r.end.y))
	var d := _ball - cp
	var dist := d.length()
	if dist >= BALL_R:
		return
	var n := d / dist if dist > 0.01 else Vector2(p.face, -0.5).normalized()
	_ball = cp + n * BALL_R
	var rel := _bv - Vector2(p.vx, p.vy)
	var vn := rel.dot(n)
	if vn < 0.0:
		_bv -= 1.7 * vn * n
	if p.kick > 0.0 and not p.kicked and cp.y > p.y - 78.0:
		p.kicked = true
		_bv = Vector2(p.face * 760.0, -420.0) + Vector2(p.vx * 0.3, 0)
		_hiekkaa(_ball.x, 0.1, 14, 2.6)
		Sfx.play("isku", -6.0, 0.9)
	else:
		Sfx.play("isku", -16.0, 1.1)
	if _bv.length() > 1100.0:
		_bv = _bv.normalized() * 1100.0


func _goal(who: int) -> void:
	_score[who] += 1
	_phase = "goal"
	_t = 0.0
	_maalintekija = who
	Sfx.play("coin" if who == 0 else "rattle_hard", -6.0)
	if _score.max() >= WIN_AT:
		_say("PELI!" if who == 0 else "KONE VOITTI", 1.4)
	else:
		_say("MAALI!  %d - %d" % [_score[0], _score[1]], 1.4)


# --- 3D-lavastus ----------------------------------------------------------------------------

func _maailma(x: float, y: float) -> Vector3:
	return Vector3((x - W / 2.0) / S, (GROUND - y) / S, 0.0)


## Kalajoen Hiekkasärkät: kenttä vesirajan edessä, dyynit laidoilla, päivänvarjot, valvontatorni ja purjevene.
## Kamera on kentän tasoa vastaan kohtisuorassa niin, että pelin 2D-koordinaatit osuvat ruudulla samaan kohtaan.
func _lavasta() -> void:
	_lava = Lavastus.luo(self, {"yla": Color(0.16, 0.42, 0.82), "ala": Color(0.78, 0.89, 0.96), "usva": Color(0.8, 0.89, 0.95), "tiheys": 0.0016,
		"aurinko": Vector3(-46, 28, 0), "valo": Color(1.0, 0.95, 0.85), "teho": 0.98, "varjo": Color(0.7, 0.8, 0.96), "varjoteho": 0.42, "fov": FOV})
	var st: Node3D = _lava.stage
	_lava.cam.position = Vector3(0, (GROUND - H / 2.0) / S, H / 2.0 / S / tan(deg_to_rad(FOV / 2.0)))
	var kohina := FastNoiseLite.new()
	kohina.seed = 19
	kohina.frequency = 0.2
	var maa := func(x: float, z: float) -> float:
		var dyyni := smoothstep(9.5, 15.0, absf(x) + 0.6 * kohina.get_noise_2d(x, z * 2.0)) * smoothstep(1.5, -5.0, z) * smoothstep(-13.0, -8.5, z)
		var ranta := -0.9 * smoothstep(-10.5, -17.0, z)
		return dyyni * (1.5 + 0.6 * kohina.get_noise_2d(x * 1.4, z * 1.4)) + ranta + 0.05 * kohina.get_noise_2d(x * 6.0, z * 6.0) * smoothstep(0.3, 2.0, absf(z))
	var hiekka := Lavastus.maapinta()
	var nt := NoiseTexture2D.new()
	nt.noise = FastNoiseLite.new()
	(nt.noise as FastNoiseLite).frequency = 0.035
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 5.0
	hiekka.normal_enabled = true
	hiekka.normal_texture = nt
	hiekka.uv1_triplanar = true
	hiekka.uv1_scale = Vector3(0.45, 0.45, 0.45)
	_lava.pinta(110, 70, func(u: float, v: float) -> Vector3:
		var x := lerpf(-23.0, 23.0, u)
		var z := lerpf(9.5, -19.0, v)
		return Vector3(x, maa.call(x, z), z), hiekka, func(_u: float, _v: float, p: Vector3) -> Color:
			var k := 0.5 + 0.5 * kohina.get_noise_2d(p.x * 2.5, p.z * 5.0)
			return HIEKKA.darkened(0.1 * k).lerp(Color(0.66, 0.55, 0.38), smoothstep(-0.12, -0.32, p.y)))
	_lava.vesi(Vector2(420, 260), Vector3(0, -0.36, -142.0), Color(0.04, 0.24, 0.36), Color(0.36, 0.6, 0.78), {"ranta_z": -13.2, "aalto": 0.5})
	_lava.pilvet(7, Vector3(0.05, 0.17, -1).normalized(), 1.25)
	_lava.ruoho(Rect2(-22, -12, 44, 12), 5200, maa, 0.55, Color(0.4, 0.42, 0.2), Color(0.78, 0.76, 0.46), func(x: float, z: float) -> float:
		return smoothstep(0.45, 1.3, maa.call(x, z)) * 0.8)
	for v: Array in [[-6.4, -6.5, Color(0.88, 0.22, 0.18)], [1.4, -8.5, Color(0.98, 0.76, 0.16)], [6.6, -6.0, Color(0.14, 0.46, 0.78)]]:
		_varjo(st, Vector3(v[0], 0, v[1]), v[2])
	_torni(st, Vector3(-2.6, 0, -9.5))
	_purje(st, Vector3(21, -0.3, -75))
	_purje(st, Vector3(-46, -0.3, -120))
	for sx: float in [-1.0, 1.0]:
		_maali3d(st, sx)
	# Kentän rajat: siniset nauhat hiekassa ja kulmaliput.
	for z: float in [-2.6, 2.6]:
		B.mesh(st, B.boxm(Vector3(18.4, 0.012, 0.07)), Vector3(0, 0.02, z), Color(0.12, 0.35, 0.75))
		for sx: float in [-1.0, 1.0]:
			B.mesh(st, B.cyl(0.018, 0.018, 1.2), Vector3(sx * 9.2, 0.6, z), Color(0.95, 0.95, 0.92))
			B.mesh(st, B.boxm(Vector3(0.32, 0.22, 0.01)), Vector3(sx * 9.2 - sx * 0.17, 1.08, z), Color(0.95, 0.5, 0.1))
	B.mesh(st, B.boxm(Vector3(0.07, 0.012, 5.2)), Vector3(0, 0.02, 0), Color(0.12, 0.35, 0.75))
	if juhannus:
		_juhannus3d(st)
	var me: Dictionary = Looks.player()
	for k: String in ["tracksuit", "stripe_color"]:
		me.erase(k)
	var asu := {"shorts_y": 0.62, "stripes": false, "shine": 0.0, "shoe": "paljas", "barefoot": true, "cap": ""}
	me.merge(asu.merged({"shirt": me.get("shirt", Color(0.1, 0.25, 0.65)), "pants": Color(0.94, 0.94, 0.92)}), true)  # oma paita
	var kone := {"shirt": Color(0.96, 0.78, 0.12), "pants": Color(0.14, 0.24, 0.55), "hair": "Hair_SimpleParted", "hair_color": Color(0.25, 0.17, 0.11), "height": 1.82}
	kone.merge(asu)
	for l: Dictionary in [me, kone]:
		_hahmot.append(Looks.make(st, l))
	Looks.add_cap(_hahmot[0])  # sama päähine kuin rannalla (V-756)
	for k in 3:
		var ch := Looks.make(st, [{"model": "female", "shirt": Color(0.95, 0.96, 0.98), "pants": Color(0.2, 0.45, 0.7), "shorts_y": 0.62, "hair": "Hair_Long",
				"hair_color": Color(0.82, 0.66, 0.38), "height": 1.68, "shoe": "paljas", "barefoot": true},
			{"shirt": Color(0.2, 0.55, 0.5), "pants": Color(0.85, 0.78, 0.6), "shorts_y": 0.62, "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.3, 0.28),
				"height": 1.8, "belly": 0.6, "shoe": "paljas", "barefoot": true},
			{"model": "female", "shirt": Color(0.9, 0.45, 0.55), "pants": Color(0.95, 0.95, 0.95), "shorts_y": 0.62, "hair": "Hair_Buns",
				"hair_color": Color(0.4, 0.22, 0.12), "height": 1.64, "shoe": "paljas", "barefoot": true}][k])
		ch.position = Vector3([-3.9, 3.6, 4.7][k], 0.0, [-4.4, -4.6, -4.2][k])
		ch.rotation.y = PI + [-0.35, 0.3, 0.45][k]
		ch.play("Idle", 0.0, 0.8 + 0.15 * k)
		_yleiso.append(ch)
	_pallo = MeshInstance3D.new()
	_pallo.mesh = B.sphere(0.27, 28)
	_pallo.material_override = B.shader_mat("res://shaders/jalkapallo.gdshader")
	st.add_child(_pallo)


## Päivänvarjo vuorottelevin lohkoin, pyyhe ja kylmälaukku.
func _varjo(st: Node3D, p: Vector3, vari: Color) -> void:
	var n := Node3D.new()
	n.position = p
	st.add_child(n)
	B.tube(n, Vector3(0, -0.1, 0), Vector3(0.12, 2.15, 0), 0.025, Color(0.92, 0.92, 0.9))
	var sm := SurfaceTool.new()
	sm.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		for j in 4:
			var q := []
			for c: Array in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j + 1]]:
				var a: float = TAU * c[0] / 10.0
				var u: float = c[1] / 4.0
				q.append(Vector3(cos(a) * 1.25 * u, 0.42 * (1.0 - u * u) - (0.04 if c[1] == 4 and c[0] % 2 == 0 else 0.0), sin(a) * 1.25 * u))
			sm.set_color(vari if k % 2 == 0 else Color(0.98, 0.97, 0.93))
			for i: int in [0, 1, 2, 0, 2, 3]:
				sm.add_vertex(q[i])
	sm.generate_normals()
	var kupu := MeshInstance3D.new()
	kupu.mesh = sm.commit()
	kupu.material_override = Lavastus.maapinta()
	kupu.position = Vector3(0.12, 1.86, 0)
	kupu.rotation.z = -0.1
	n.add_child(kupu)
	for k in 7:
		B.mesh(n, B.boxm(Vector3(0.12, 0.014, 1.7)), Vector3(0.5 + k * 0.12, 0.035, 0.25), vari.lightened(0.25) if k % 2 == 0 else Color(0.97, 0.96, 0.92))
	B.mesh(n, B.boxm(Vector3(0.5, 0.32, 0.32)), Vector3(-0.55, 0.17, 0.3), Color(0.15, 0.42, 0.7))
	B.mesh(n, B.boxm(Vector3(0.52, 0.07, 0.34)), Vector3(-0.55, 0.36, 0.3), Color(0.95, 0.95, 0.95))


## Rantavalvojan torni: valkoiset pukkijalat, tuoli, katos ja punakeltainen lippu.
func _torni(st: Node3D, p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	st.add_child(n)
	var puu := Color(0.95, 0.94, 0.9)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			B.tube(n, Vector3(sx * 0.8, -0.2, sz * 0.75), Vector3(sx * 0.5, 2.0, sz * 0.5), 0.05, puu)
			B.tube(n, Vector3(sx * 0.5, 2.0, sz * 0.5), Vector3(sx * 0.5, 3.6, sz * 0.5), 0.035, puu)
	for k in 5:
		B.tube(n, Vector3(-0.72 + k * 0.05, 0.3 + k * 0.36, 0.72 - k * 0.05), Vector3(0.72 - k * 0.05, 0.3 + k * 0.36, 0.72 - k * 0.05), 0.028, puu)
	B.mesh(n, B.boxm(Vector3(1.25, 0.07, 1.25)), Vector3(0, 2.0, 0), puu.darkened(0.08))
	B.mesh(n, B.boxm(Vector3(1.1, 0.32, 0.05)), Vector3(0, 2.5, 0.55), Color(0.86, 0.16, 0.13))
	B.mesh(n, B.boxm(Vector3(1.45, 0.06, 1.45)), Vector3(0, 3.62, 0), Color(0.86, 0.16, 0.13), Vector3(6, 0, 0))
	B.mesh(n, B.cyl(0.02, 0.02, 1.3), Vector3(0.55, 4.2, 0), puu)
	B.mesh(n, B.boxm(Vector3(0.62, 0.19, 0.015)), Vector3(0.88, 4.7, 0), Color(0.86, 0.16, 0.13))
	B.mesh(n, B.boxm(Vector3(0.62, 0.19, 0.015)), Vector3(0.88, 4.51, 0), Color(0.98, 0.8, 0.15))


func _purje(st: Node3D, p: Vector3) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.z = 0.06
	st.add_child(n)
	B.mesh(n, B.sphere(1.0, 16), Vector3(0, 0.3, 0), Color(0.95, 0.95, 0.96)).scale = Vector3(3.4, 0.7, 1.0)
	B.mesh(n, B.cyl(0.06, 0.08, 9.0), Vector3(0.2, 5.0, 0), Color(0.8, 0.8, 0.82))
	for s: Array in [[Vector3(0.0, 1.3, 0), Vector3(-3.0, 1.3, 0), Vector3(0.1, 9.2, 0)], [Vector3(0.5, 1.2, 0), Vector3(3.2, 1.0, 0), Vector3(0.4, 8.2, 0)]]:
		var sm := SurfaceTool.new()
		sm.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Vector3 in s:
			sm.set_normal(Vector3(0.2, 0.3, 1).normalized())
			sm.set_color(Color(0.99, 0.98, 0.95))
			sm.add_vertex(q)
		var mi := MeshInstance3D.new()
		mi.mesh = sm.commit()
		mi.material_override = Lavastus.maapinta()
		n.add_child(mi)


## Maali: valkoinen putkikehikko ja solmittu verkko; suuaukko kentän suuntaan tasossa x = GOAL_W.
func _maali3d(st: Node3D, sx: float) -> void:
	var xe := sx * (W / 2.0 - GOAL_W) / S
	var xt := sx * (W / 2.0 - 8.0) / S
	var h := (GROUND - CROSSBAR) / S
	var hz := 1.7
	var valk := Color(0.97, 0.97, 0.95)
	for z: float in [-hz, hz]:
		B.tube(st, Vector3(xe, -0.1, z), Vector3(xe, h, z), 0.055, valk)
		B.tube(st, Vector3(xe, h, z), Vector3(xt, h * 0.86, z), 0.03, valk)
		B.tube(st, Vector3(xt, h * 0.86, z), Vector3(xt, -0.1, z), 0.03, valk)
	B.tube(st, Vector3(xe, h, -hz - 0.05), Vector3(xe, h, hz + 0.05), 0.055, valk)
	B.tube(st, Vector3(xt, h * 0.86, -hz), Vector3(xt, h * 0.86, hz), 0.03, valk)
	var im := SurfaceTool.new()
	im.begin(Mesh.PRIMITIVE_LINES)
	var viiva := func(a: Vector3, b: Vector3) -> void:
		im.add_vertex(a)
		im.add_vertex(b)
	var nz := 22
	for k in nz + 1:  # takaseinä ja katto
		var z := lerpf(-hz, hz, float(k) / nz)
		viiva.call(Vector3(xt, 0, z), Vector3(xt, h * 0.86, z))
		viiva.call(Vector3(xt, h * 0.86, z), Vector3(xe, h, z))
	for k in 15:
		var y := h * 0.86 * k / 14.0
		viiva.call(Vector3(xt, y, -hz), Vector3(xt, y, hz))
		for z: float in [-hz, hz]:
			viiva.call(Vector3(xt, y, z), Vector3(xe, h * k / 14.0, z))
	for k in 13:
		var u := k / 12.0
		var x := lerpf(xt, xe, u)
		viiva.call(Vector3(x, h * lerpf(0.86, 1.0, u), -hz), Vector3(x, h * lerpf(0.86, 1.0, u), hz))
		for z: float in [-hz, hz]:
			viiva.call(Vector3(x, 0, z), Vector3(x, h * lerpf(0.86, 1.0, u), z))
	var mi := MeshInstance3D.new()
	mi.mesh = im.commit()
	mi.material_override = B.unshaded(Color(1, 1, 1, 0.5))
	(mi.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	st.add_child(mi)


## Juhannusturnaus: koivut kentän takalaidalla, sinivalkoinen lippusiima ja kokko vesirajassa.
func _juhannus3d(st: Node3D) -> void:
	var xs := [-6.5, -2.2, 2.2, 6.5]
	_lava.metsa(xs.map(func(x: float) -> Array: return [Vector3(x, -0.05, -3.3), 3.7, "koivu"]))
	for i in 3:
		var a := Vector3(xs[i], 2.9, -3.1)
		var b := Vector3(xs[i + 1], 2.9, -3.1)
		var ed := a
		for k in range(1, 17):
			var u := k / 16.0
			var p := a.lerp(b, u) - Vector3(0, 0.45 * sin(u * PI), 0)
			B.tube(st, ed, p, 0.008, Color(0.9, 0.9, 0.88))
			if k < 16:
				B.mesh(st, B.cyl(0.11, 0.0, 0.26, 3), p - Vector3(0, 0.13, 0), Color(0.1, 0.3, 0.72) if k % 2 == 0 else Color(0.98, 0.98, 0.96)).scale = Vector3(1, 1, 0.1)
			ed = p
	for k in 26:
		var a := TAU * k / 13.0 + (0.24 if k >= 13 else 0.0)
		var r := 1.15 if k < 13 else 0.75
		B.tube(st, Vector3(9.0 + cos(a) * r, -0.15, -10.6 + sin(a) * r), Vector3(9.0 - cos(a) * 0.12, 3.1 - 0.05 * (k % 5), -10.6 - sin(a) * 0.12), 0.055,
			Color(0.45, 0.33, 0.22).darkened(0.08 * (k % 3)))


func _hiekkaa(x: float, y: float, n: int, nopeus: float) -> void:
	Roiskeet.polly3d(_lava.stage, _maailma(x, GROUND) + Vector3(0, y + 0.03, 0.1), Color(0.95, 0.85, 0.62, 0.95), n, nopeus, 0.05, false, -8.0, 0.55)


func _paivita_lava(delta: float) -> void:
	var tiedot := [_pl, _ai]
	for i in 2:
		var p: Dictionary = tiedot[i]
		var ch := _hahmot[i]
		ch.position = _maailma(p.x, p.y)
		var iloinen: bool = _phase in ["goal", "over"] and (_maalintekija == i if _phase == "goal" else (_score[i] > _score[1 - i]))
		# Hieman kameraan päin, jotta kasvot näkyvät; juhlija kääntyy kokonaan.
		var suunta: float = PI + 0.5 * p.face if iloinen else -p.face * (PI / 2.0 + 0.3)
		ch.rotation.y = lerp_angle(ch.rotation.y, suunta, 1.0 - exp(-delta * 12.0))
		var ilmassa: bool = p.y < GROUND - 3.0
		if iloinen:
			ch.play("Dance" if _phase == "goal" else "Idle", 0.2)  # voitto: riemu.gd ohjaa kädet
		elif ilmassa:
			ch.play("Jump_Loop", 0.1)
		elif absf(p.vx) > 40.0 and _phase == "play":
			ch.play("Jog", 0.12, clampf(absf(p.vx) / 250.0, 0.6, 1.5) * (1.0 if p.vx * p.face > 0.0 else -1.0))
			_askel[i] += delta * absf(p.vx)
			if _askel[i] > 75.0:
				_askel[i] = 0.0
				_hiekkaa(p.x - signf(p.vx) * 10.0, 0.0, 3, 0.9)
		else:
			ch.play("Idle", 0.15)
		# Potku: kameran puoleinen jalka taakse ja kaaressa palloon.
		var lr := "_r" if p.face > 0.0 else "_l"
		if p.kick > 0.0:
			var u: float = 1.0 - p.kick / 0.24
			var s := 1.0 if lr == "_r" else -1.0
			var heilahdus := lerpf(0.35, -0.72, smoothstep(0.1, 0.55, u)) * (1.0 - smoothstep(0.75, 1.0, u))
			ch.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, Vector3(s * 0.1, 0.16 + absf(heilahdus) * 0.55, heilahdus), Vector3(s * 0.12, 0.7, -1.0))
		else:
			ch.clear_ik_chain("leg_r")
			ch.clear_ik_chain("leg_l")
	_pallo.position = _maailma(_ball.x, _ball.y) - Vector3(0, BALL_R / S - 0.27, 0)
	_pallo.rotation = Vector3(0.0, 0.0, -_spin)
	for k in _yleiso.size():
		var riemu := _phase == "goal" and _maalintekija == 0
		_yleiso[k].play("Dance" if riemu else "Idle", 0.35)


# --- Piirto (vain käyttöliittymä) ----------------------------------------------------------

func _draw_root() -> void:
	var c := _root
	for i in 2:
		var p: Dictionary = [_pl, _ai][i]
		var at := Vector2(p.x - 80.0, p.y - PL_H - 28.0)
		c.draw_string_outline(ThemeDB.fallback_font, at, ["SINÄ", "PAIKALLINEN"][i], HORIZONTAL_ALIGNMENT_CENTER, 160, 18, 6, Color(0.1, 0.08, 0.06, 0.75))
		c.draw_string(ThemeDB.fallback_font, at, ["SINÄ", "PAIKALLINEN"][i], HORIZONTAL_ALIGNMENT_CENTER, 160, 18, [Color(1.0, 0.72, 0.66), Color(1.0, 0.9, 0.5)][i])
	# Tulostaulu ja viestit.
	MG.sign(c, Rect2(530, 14, 220, 70), "%d  -  %d" % [_score[0], _score[1]], Color(0.12, 0.3, 0.45), Color(0.99, 0.95, 0.8), 44, Color(0.9, 0.75, 0.35))
	MG.sign(c, Rect2(20, 20, 300, 44), "HIEKKASÄRKÄT, KALAJOKI", Color(0.12, 0.3, 0.45), Color(0.99, 0.95, 0.8), 22, Color(0.9, 0.75, 0.35))
	if _msg_t > 0.0 and _phase != "over":
		MG.sign(c, Rect2(360, 110, 560, 64), _msg, Color(0.97, 0.93, 0.8), INK, 32, Color(0.9, 0.75, 0.35))
	if _phase == "over":
		var won: bool = _score[0] > _score[1]
		MG.sign(c, Rect2(340, 100, 600, 220), ("VOITIT!" if won else "KONE VOITTI") + "\n%d - %d\n[Väli] Jatka" % [_score[0], _score[1]],
			Color(0.12, 0.3, 0.45), Color(1, 0.93, 0.6), 52, Color(0.9, 0.75, 0.35))
