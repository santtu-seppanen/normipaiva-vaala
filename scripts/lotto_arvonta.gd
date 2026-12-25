extends Node3D
## Lauantain lottoarvonta Siitarin telkkarista (#111 idea 9). Solmu lisätään Siitarin taskun (siitari_interior.gd)
## lapseksi: baari, valo ja asiakkaat tulevat pelistä. Pelaaja (oma 3D-hahmo) seisoo telkkarin edessä kuponki kädessä,
## kamera olan takaa niin, että kuvaruutu on keskellä ja isona (rajaus lasketaan unproject_positionilla).
## Kuvaruutuun piirretään SubViewportissa arvontastudio: lasinen arvontakone pyörivine palloineen, kouru ja arvotut
## pallot rivissä (7 numeroa ja 3 lisänumeroa). Ruudun päällä kuponkirivi, jossa osumat syttyvät, ja kerronta.
## F lopettaa katselun (kuponki jää tarkistamatta, tuloksen saa myöhemmin Veikkaus-pisteeltä).
##
## finished(result): {"watched": bool (arvonta loppuun), "hits": osumat, "extra": lisänumero-osumat, "prize": mk}.

signal finished(result: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")

const N := 39
const BALL_S := 3.2  # sekuntia palloa kohden
const INTRO_S := 3.5
## Voittoluokat (1990-luvun Lotto: 7 oikein, 6+1, 6, 5, 4). Summat markkoina pelin rahassa ovat arvioita (V-181).
const PRIZES := {7: 250000.0, 61: 15000.0, 6: 1200.0, 5: 45.0, 4: 6.0}

var room: Node3D  # siitari_interior.gd
var draw_day := 1
var rivi: Array = []  # pelaajan kuponki ([] = ei kuponkia, katsotaan muuten vain)
var bot := false
var bot_quit := false

var _nums: Array = []  # 7 + 3
var _t := 0.0
var _shown := 0
var _ended := false
var _end_t := -1.0
var _me: Node3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _vp: SubViewport
var _tvc: Control
var _hud: CanvasLayer
var _ui: Control
var _keys: Control
var _font: Font
var _say := ""
var _flash := 0.0


## Viikon arvonta: 7 numeroa ja 3 lisänumeroa 1..39, sama joka katselukerralla (siemen arvontapäivästä).
static func draw_numbers(day: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lotto-%d" % day)
	var pool: Array = []
	for i in N:
		pool.append(i + 1)
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	return pool.slice(0, 10)


## [osumat, lisänumero-osumat, voitto mk].
static func evaluate(row: Array, nums: Array) -> Array:
	var hits := 0
	var extra := 0
	for n in row:
		if n in nums.slice(0, 7):
			hits += 1
		elif n in nums.slice(7, 10):
			extra += 1
	var key := hits
	if hits == 6 and extra > 0:
		key = 61
	return [hits, extra, float(PRIZES.get(key, 0.0))]


static func prize_text(hits: int, extra: int, prize: float) -> String:
	if prize <= 0.0:
		return "%d oikein. Ei voittoa." % hits
	return "%s oikein! Voitto %s mk." % ["6+1" if hits == 6 and extra > 0 else str(hits), ("%.2f" % prize).replace(".", ",")]


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_nums = draw_numbers(draw_day)
	var tvp: Vector3 = room.TV_POS
	var stand := Vector3(tvp.x - 1.3, 0, tvp.z - 0.8)  # ruudun vasemmalla puolella kameran nähden (+Z = kuvan oikea)
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)
	_me.position = stand
	_me.rotation.y = B.yaw_to(Vector3(tvp.x - stand.x, 0, tvp.z - stand.z).normalized())
	_me.play("Idle", 0.0)
	# Kuvaruudun kuva: SubViewport ViewportTexturena telkkarin ruutuun.
	_vp = SubViewport.new()
	_vp.size = Vector2i(512, 384)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_tvc = Control.new()
	_tvc.size = Vector2(512, 384)
	_tvc.draw.connect(_draw_tv)
	_vp.add_child(_tvc)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _vp.get_texture()
	room.tv_screen.material_override = m
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.current = true
	_frame_cam()
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	_say = "Lauantain lottoarvonta alkaa. Valvojana Veikkauksen notaari." if not rivi.is_empty() else \
		"Lottoarvonta alkaa. Sulla ei oo kuponkia, mutta katsotaan nyt kuitenkin."


## Kamera pelaajan takaa ja sivulta: kuvaruutu n. 34 % kuvan leveydestä keskellä, pelaajan pää ja olka vasemmalla
## ruudun vieressä (ei sen edessä). Salissa ei ole kattoa, joten seinän yläreuna (3 m) pidetään kuvan yläpuolella.
## Paikka, korkeus ja polttoväli haetaan ruudukosta; ruudun reunat, pää ja seinän yläreuna projisoidaan.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var sc: Vector3 = to_local(room.tv_screen.global_position)
	var half_w := 0.28
	var across := Vector3(0, 0, 1)  # ruudun leveyssuunta (ruutu katsoo -X)
	var head := _me.position + Vector3(0, 1.62, 0)
	var wall_top := Vector3(sc.x + 0.3, room.WALL_H, sc.z)
	var best := INF
	var best_eye := sc + Vector3(-2.6, -0.2, -0.2)
	var best_fov := 30.0
	for fov in [20.0, 24.0, 28.0, 32.0, 36.0]:
		_cam.fov = fov
		for di in 10:
			for si in 9:
				for hi in 6:
					var eye := sc + Vector3(-2.0 - di * 0.2, -0.55 + hi * 0.1, -1.2 + si * 0.15)
					var look := sc + Vector3(0, -0.15, 0)
					_cam.look_at_from_position(to_global(eye), to_global(look))
					var a := _cam.unproject_position(to_global(sc - across * half_w))
					var b := _cam.unproject_position(to_global(sc + across * half_w))
					var hp := _cam.unproject_position(to_global(head))
					var wt := _cam.unproject_position(to_global(wall_top))
					var w := a.distance_to(b)
					var c := (a + b) / 2.0
					var err := absf(w / size.x - 0.34) * 3.0 + absf(c.x / size.x - 0.55) + absf(c.y / size.y - 0.4)
					# Pää (n. 0,13 m säde) ruudulla ja kokonaan kuvaruudun vasemmalla puolella, eikä liian iso.
					var hr := _cam.unproject_position(to_global(head + across * 0.13))
					var hl := _cam.unproject_position(to_global(head - across * 0.13))
					if not (Rect2(size * Vector2(0.04, 0.2), size * Vector2(0.9, 0.7)).has_point(hp) and hr.x < minf(a.x, b.x) - 20.0):
						err += 2.0
					err += maxf(0.0, hr.distance_to(hl) / size.x - 0.12) * 4.0
					if wt.y > 0.0:  # seinän yläreuna ja taivas näkyvät
						err += 2.0
					if err < best:
						best = err
						best_eye = eye
						best_fov = fov
	_cam.fov = best_fov
	_cam.look_at_from_position(to_global(best_eye), to_global(sc + Vector3(0, -0.15, 0)))


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.0)
	if (not bot and Input.is_action_just_pressed("mount")) or (bot and bot_quit):
		_finish(false)
		return
	var want := clampi(int((_t - INTRO_S) / BALL_S) + 1, 0, 10) if _t > INTRO_S else 0
	while _shown < want:
		_shown += 1
		var n: int = _nums[_shown - 1]
		Sfx.play("rattle", -8.0, 1.5)
		if n in rivi:
			_flash = 1.0
			Sfx.play("coin", -4.0, 1.2)
			_me.play("Interact", 0.1)
		_say = ("Lisänumero: %d." % n) if _shown > 7 else ("%d. numero: %d." % [_shown, n])
	if _shown >= 10 and _end_t < 0.0:
		_end_t = _t
		var ev := evaluate(rivi, _nums)
		_say = prize_text(ev[0], ev[1], ev[2]) if not rivi.is_empty() else "Siinä tämän viikon oikea rivi."
		if not rivi.is_empty():
			if ev[2] >= 40.0:
				Sfx.palaute("voitto")
				_me.play("Jump", 0.1)
			elif ev[2] > 0.0:
				Sfx.palaute("onnistuminen")
			else:
				Sfx.palaute("havio", -4.0)
	if _end_t >= 0.0 and _t - _end_t > 4.5:
		_finish(true)
		return
	_tvc.queue_redraw()
	_ui.queue_redraw()
	_keys.set_text("%s lopeta katselu" % Settings.cap("mount"))


func _finish(watched: bool) -> void:
	if _ended:
		return
	_ended = true
	room.tv_screen.material_override = B.unshaded(Color(0.16, 0.2, 0.32))
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	var ev := evaluate(rivi, _nums)
	finished.emit({"watched": watched, "hits": ev[0], "extra": ev[1], "prize": ev[2] if watched else 0.0})
	queue_free()


# --- Kuvaruutu (SubViewport) -------------------------------------------------------------------------------------------

func _draw_tv() -> void:
	var ci := _tvc
	var sz := ci.size
	# Studio: sininen liukuväri, valokeilat ja lattian heijastus.
	MG.grad_rect(ci, Rect2(Vector2.ZERO, sz), Color(0.12, 0.2, 0.55), Color(0.03, 0.05, 0.2))
	for k in 4:
		var x := 60.0 + k * 130.0
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 30, 0), Vector2(x + 90, sz.y * 0.75), Vector2(x - 40, sz.y * 0.75)]),
			Color(0.6, 0.7, 1.0, 0.07))
	ci.draw_rect(Rect2(0, sz.y * 0.75, sz.x, sz.y * 0.25), Color(0.02, 0.03, 0.12))
	ci.draw_string(_font, Vector2(18, 44), "LOTTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color(1.0, 0.85, 0.15))
	ci.draw_string(_font, Vector2(20, 68), "lauantain arvonta", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.9, 1.0))
	# Arvontakone: lasipallo, sisällä pyörivät pallot (vähenevät, kun niitä arvotaan), alla kouru.
	var c := Vector2(sz.x * 0.62, sz.y * 0.38)
	var R := 104.0
	ci.draw_circle(c, R, Color(0.75, 0.85, 1.0, 0.12))
	var left := N - _shown
	for i in left:
		var a := _t * (2.2 + (i % 5) * 0.4) + i * 2.399
		var rr := R * (0.2 + 0.6 * fposmod(sin(i * 12.9898) * 43758.5453, 1.0))
		var p := c + Vector2(cos(a), sin(a * 1.3)) * rr * Vector2(1.0, 0.9)
		var col: Color = [Color(0.95, 0.95, 0.92), Color(1.0, 0.85, 0.2), Color(0.95, 0.4, 0.3)][i % 3]
		MG.ball(ci, p, 9.0, col, 0.5)
	ci.draw_arc(c, R, 0, TAU, 48, Color(0.85, 0.92, 1.0, 0.8), 3.0)
	ci.draw_arc(c + Vector2(-30, -34), R * 0.6, PI * 1.1, PI * 1.45, 12, Color(1, 1, 1, 0.5), 5.0)  # lasin kiilto
	ci.draw_rect(Rect2(c.x - 10, c.y + R - 4, 20, 40), Color(0.7, 0.75, 0.8))  # kouru
	ci.draw_rect(Rect2(c.x - 70, c.y + R + 32, 140, 10), Color(0.6, 0.65, 0.7))
	# Arvotut pallot rivissä: 7 valkoista, 3 keltaista lisänumeroa. Uusin pallo vierii paikalleen.
	for k in _shown:
		var target := Vector2(30 + k * 47.0 + (14.0 if k >= 7 else 0.0), sz.y * 0.87)
		var since := _t - INTRO_S - k * BALL_S
		var p2 := target
		if since < 0.8:
			p2 = Vector2(c.x, c.y + R + 30).lerp(target, ease(clampf(since / 0.8, 0.0, 1.0), 0.4))
		var col2 := Color(1.0, 0.85, 0.2) if k >= 7 else Color(0.97, 0.97, 0.95)
		MG.ball(ci, p2, 20.0, col2, 0.6)
		ci.draw_string(_font, p2 + Vector2(-20, 8), str(_nums[k]), HORIZONTAL_ALIGNMENT_CENTER, 40, 21, Color(0.1, 0.1, 0.2))
	if _shown == 0:
		ci.draw_string(_font, Vector2(20, sz.y * 0.89), "Arvonta alkaa...", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 1, 1, 0.8))
	# Kuvaputken juovat ja reunojen tummuus.
	for y in range(0, int(sz.y), 4):
		ci.draw_line(Vector2(0, y), Vector2(sz.x, y), Color(0, 0, 0, 0.12), 1.0)
	ci.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.35), false, 18.0)


# --- Ruudun päällinen: kuponkirivi osumineen ja kerronta ------------------------------------------------------------

func _draw_ui() -> void:
	var ci := _ui
	var sz := ci.size
	if _say != "":
		var bw := minf(760.0, sz.x * 0.6)
		var bp := Vector2((sz.x - bw) / 2.0, 18)
		MG.box(ci, Rect2(bp, Vector2(bw, 54)), Color(0.96, 0.92, 0.8, 0.95), 8, 0, Color(0.35, 0.25, 0.15), 3)
		ci.draw_string(_font, bp + Vector2(18, 36), _say, HORIZONTAL_ALIGNMENT_LEFT, bw - 36, 22, Color(0.12, 0.08, 0.05))
	if rivi.is_empty():
		return
	var drawn: Array = _nums.slice(0, mini(_shown, 7))
	var extra: Array = _nums.slice(7, maxi(7, _shown))
	var w := 7 * 54.0 + 150.0
	var p := Vector2(sz.x - w - 24, sz.y - 150)
	MG.box(ci, Rect2(p, Vector2(w, 82)), Color(0.98, 0.97, 0.93, 0.96), 8, 0, Color(0.12, 0.3, 0.68), 3)
	ci.draw_string(_font, p + Vector2(14, 30), "Sun rivi", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.12, 0.3, 0.68))
	var hits := 0
	for k in rivi.size():
		var n: int = rivi[k]
		var bc := p + Vector2(140 + k * 54.0, 42)
		var hit := n in drawn
		var ex := n in extra
		if hit:
			hits += 1
			ci.draw_circle(bc, 25.0 + 4.0 * _flash, Color(0.2, 0.8, 0.3, 0.5))
		MG.ball(ci, bc, 21.0, Color(0.35, 0.85, 0.4) if hit else Color(1.0, 0.85, 0.2) if ex else Color(0.95, 0.95, 0.92), 0.5)
		ci.draw_string(_font, bc + Vector2(-21, 8), str(n), HORIZONTAL_ALIGNMENT_CENTER, 42, 21, Color(0.1, 0.1, 0.15))
	ci.draw_string(_font, p + Vector2(14, 64), "%d oikein" % hits, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.1, 0.45, 0.2) if hits >= 4 else Color(0.3, 0.3, 0.35))


## Testi.
func state() -> Dictionary:
	return {"t": _t, "shown": _shown, "nums": _nums}
