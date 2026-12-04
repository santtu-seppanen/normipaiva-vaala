extends CanvasLayer
## Kino Kalevalan filmin liimaus (#59): projektorin vieressä pöydällä 16 mm:n teippiliimauspuristin lähikuvassa
## (puhdas 2D: laite ja pöydän pinta, ei hahmoja). Katkenneen filmin päät tulevat keloilta vasemmalta ja oikealta.
## Vaiheet:
##   "vasen" / "oikea" – filmin pää liukuu (A/D, nuolet tai hiiri) ja E painaa sen tappeihin: reikien pitää osua
##                       tappeihin ja pään leikkausuraan (ohi = filmi taipuu, yritys menee hukkaan). Kädet vapisevat
##                       humalassa (drunk), pää vaeltaa itsestään.
##   "teippi"           – E pohjassa vetää liimateippiä sauman yli; päästä, kun teippi peittää sauman molemmin puolin
##                       (vihreät merkit). Liian lyhyt ei pidä, liian pitkä näkyy kankaalla: teippi revitään pois.
##   "puristus"         – E painaa puristimen kahvan alas: terä leikkaa teipin reunat ja rei'ittää sen.
## Yli MAX_MISSES hukkayritystä = filmi menee ruttuun (epäonnistui). F / Esc keskeyttää.
## finished(ok: bool, result: Dictionary {"misses", "quality"}).

signal finished(ok: bool, result: Dictionary)

const PITCH := 72.0  # reikäväli = kuvaruudun leveys (16 mm, yksi rei'itys kuvaa kohden), px
const FILM_H := 132.0
const ALIGN_TOL := 6.0  # px
const MAX_MISSES := 4
const TAPE_OK := Vector2(56.0, 82.0)  # teipin pään sallittu etäisyys saumasta oikealle (alku 60 px vasemmalla)
const TAPE_START := -60.0
const LINES := {
	"miss": ["Ei osu tappeihin!", "Reiät on vinossa.", "Filmi taipuu, varovasti!"],
	"snap": ["Napsahti paikalleen.", "Tapit reikiin, hyvä.", "Siinä."],
	"tape_short": ["Teippi ei peitä saumaa, irti ja uusiksi.", "Liian lyhyt, ei pidä."],
	"tape_long": ["Liian pitkä, näkyy kankaalla. Irti ja uusiksi.", "Teippiä meni seuraavaan ruutuun."],
	"tape_ok": ["Teippi peittää sauman.", "Hyvin vedetty."],
	"press": ["Rusahdus: terä leikkasi teipin reunat."],
}

var drunk := 0.0

var _root: Control
var _info: Label
var _keys: Control
var _say: Label
var _say_t := 0.0
var _phase := "vasen"  # vasen / oikea / teippi / puristus / valmis
var _done := false
var _t := 0.0
var _off := 0.0  # liikkuvan pään poikkeama tavoitteesta (px), + = oikealle
var _drift_t := 0.0
var _left_off := 0.0  # vasemman pään lopullinen paikka (0 = kohdallaan)
var _right_off := 0.0
var _misses := 0
var _shake := 0.0
var _bend := 0.0  # ohilyönnin taipuma (animaatio)
var _tape := 0.0  # teipin pituus px TAPE_START:sta
var _tape_on := false
var _tape_peel := 0.0  # revityn teipin animaatio
var _press := 0.0  # puristimen kahvan asento 0..1
var _press_dir := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE
var _sparks: Array = []  # [pos, vel, life] pölyhiukkaset ja teipin sirut
var _mouse_dx := 0.0
var _font: Font


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_font = ThemeDB.fallback_font
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_root)
	add_child(_root)
	_info = Label.new()
	_info.add_theme_font_size_override("font_size", 26)
	_info.add_theme_color_override("font_outline_color", Color.BLACK)
	_info.add_theme_constant_override("outline_size", 8)
	_info.anchor_right = 1.0
	_info.offset_top = 36
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_info)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_say = Label.new()
	_say.add_theme_font_size_override("font_size", 30)
	_say.add_theme_color_override("font_outline_color", Color.BLACK)
	_say.add_theme_constant_override("outline_size", 10)
	_say.anchor_right = 1.0
	_say.anchor_top = 1.0
	_say.anchor_bottom = 1.0
	_say.offset_top = -130
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_say)
	_new_end()
	_comment("Filmi katkesi. Vasen pää ensin tappeihin.")
	Sfx.play("cloth", -8.0, 1.4)


func _comment(t: String) -> void:
	_say.text = t
	_say_t = 2.0


## Uusi liikkuva pää: alkaa sivusta, väh. puolen reikävälin päästä.
func _new_end() -> void:
	_off = randf_range(PITCH * 0.6, PITCH * 1.6) * (-1.0 if _phase == "vasen" else 1.0)
	_drift_t = randf() * 10.0


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse_dx += event.relative.x


func _process(delta: float) -> void:
	_root.queue_redraw()
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_bend = maxf(0.0, _bend - delta * 2.2)
	_tape_peel = maxf(0.0, _tape_peel - delta * 1.6)
	_say_t -= delta
	if _say_t <= 0.0:
		_say.text = ""
	for s in _sparks:
		s[0] += s[1] * delta
		s[1].y += 500.0 * delta
		s[2] -= delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if _done:
		_mouse_dx = 0.0
		return
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish(false)
		return
	match _phase:
		"vasen", "oikea":
			_align(delta)
		"teippi":
			_tape_step(delta)
		"puristus":
			_press_step(delta)
	_mouse_dx = 0.0


func _align(delta: float) -> void:
	_drift_t += delta
	# Käsi vaeltaa (humala lisää), pelaaja korjaa.
	var wob := (0.25 + drunk * 1.6) * (sin(_drift_t * 2.3) * 22.0 + sin(_drift_t * 5.1) * 9.0)
	var move := Input.get_axis("left", "right") * 120.0 * delta + _mouse_dx * 0.5
	_off += move + wob * delta
	_off = clampf(_off, -PITCH * 2.5, PITCH * 2.5)
	_info.text = "Filmin liimaus · %s pää tappeihin · hukkayritykset %d / %d" % ["vasen" if _phase == "vasen" else "oikea", _misses, MAX_MISSES]
	_keys.set_text("[%s/%s] siirrä filmiä (tai hiiri)   %s paina tappeihin   %s lopeta" % [Settings.action_key("left"),
		Settings.action_key("right"), Settings.cap("interact"), Settings.cap("mount")])
	if Input.is_action_just_pressed("interact"):
		_align_press()


## E vaiheessa vasen / oikea: pää tappeihin tai ohi (testit kutsuvat suoraan).
func _align_press() -> void:
	if absf(_off) <= ALIGN_TOL:
		_off = 0.0
		Sfx.play("pickup", -6.0, 0.8)
		_flash_col = Color(0.4, 1.0, 0.5)
		_flash = 0.6
		_comment(LINES.snap.pick_random())
		_dust(Vector2(0, 0), 6, Color(0.9, 0.85, 0.7))
		if _phase == "vasen":
			_left_off = 0.0
			_phase = "oikea"
			_new_end()
		else:
			_right_off = 0.0
			_phase = "teippi"
			_tape = 0.0
	else:
		_misses += 1
		_shake = 1.0
		_bend = 1.0
		_flash_col = Color(1.0, 0.3, 0.2)
		_flash = 0.7
		Sfx.play("rattle", -6.0, 1.3)
		_comment(LINES.miss.pick_random())
		_off += randf_range(-18.0, 18.0)
		if _misses > MAX_MISSES:
			_comment("Filmi meni ruttuun. Ei tästä enää saa ehjää.")
			_finish(false)


func _tape_step(delta: float) -> void:
	_info.text = "Filmin liimaus · teippi sauman yli · hukkayritykset %d / %d" % [_misses, MAX_MISSES]
	_keys.set_text("%s pohjassa vedä teippiä, päästä vihreiden merkkien välissä   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
	if Input.is_action_pressed("interact"):
		if not _tape_on:
			_tape_on = true
			Sfx.play("cloth", -10.0, 1.8)
		_tape += (110.0 + drunk * 60.0) * delta
		if _tape > 220.0:
			_tape_release()
	elif _tape_on:
		_tape_release()


func _tape_release() -> void:
	_tape_on = false
	var end := TAPE_START + _tape
	if end >= TAPE_OK.x and end <= TAPE_OK.y:
		_comment(LINES.tape_ok.pick_random())
		Sfx.play("cloth", -6.0, 0.9)
		_flash_col = Color(0.4, 1.0, 0.5)
		_flash = 0.5
		_phase = "puristus"
		return
	_misses += 1
	_comment((LINES.tape_short if end < TAPE_OK.x else LINES.tape_long).pick_random())
	Sfx.play("cloth", -4.0, 0.6)  # repäisy
	_tape_peel = 1.0
	_dust(Vector2(end * 0.5, -FILM_H * 0.2), 8, Color(0.95, 0.95, 0.85, 0.8))
	_shake = 0.5
	_tape = 0.0
	if _misses > MAX_MISSES:
		_comment("Teippi loppui. Ilta peruttiin.")
		_finish(false)


func _press_step(delta: float) -> void:
	_info.text = "Filmin liimaus · puristimen kahva alas"
	_keys.set_text("%s paina kahva alas   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
	if _press_dir == 0.0 and Input.is_action_just_pressed("interact"):
		_press_dir = 1.0
	if _press_dir > 0.0:
		_press = minf(1.0, _press + delta * 4.0)
		if _press >= 1.0:
			_press_dir = -1.0
			Sfx.play("punch", -4.0, 1.5)
			_shake = 0.8
			_flash_col = Color(1.0, 0.95, 0.8)
			_flash = 0.8
			_dust(Vector2(0, 0), 14, Color(0.85, 0.85, 0.8))
			_comment(LINES.press[0])
	elif _press_dir < 0.0:
		_press = maxf(0.0, _press - delta * 2.0)
		if _press <= 0.0:
			_press_dir = 0.0
			_phase = "valmis"
			Sfx.play("win_small", -4.0)
			_comment("Liitos pitää! Filmi takaisin projektoriin.")
			_info.text = "Filmi liimattu · hukkayritykset %d" % _misses
			_keys.set_text("")
			get_tree().create_timer(1.4).timeout.connect(func() -> void: _finish(true))
			_done = true


func _dust(at: Vector2, n: int, col: Color) -> void:
	for i in n:
		_sparks.append([at, Vector2(randf_range(-160, 160), randf_range(-260, -60)), randf_range(0.4, 0.9), col])


func _finish(ok: bool) -> void:
	if _done and _phase != "valmis":
		return
	_done = true
	var q := clampf(1.0 - _misses * 0.18, 0.0, 1.0)
	finished.emit(ok, {"misses": _misses, "quality": q})
	queue_free()


# --- Piirto ------------------------------------------------------------------------------------------------------

func _draw_root() -> void:
	var r := _root
	var sz := r.size
	var c := sz / 2.0 + Vector2(0, 30)
	if _shake > 0.0:
		c += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * _shake
	_draw_bench(sz)
	_draw_reel(Vector2(-60, c.y - 40), 230.0, _t * (0.3 if _phase in ["vasen", "oikea"] else 0.0))
	_draw_reel(Vector2(sz.x + 60, c.y - 40), 230.0, -_t * 0.2)
	_draw_splicer_base(c)
	# Filmin päät: vasen keloilta saumaan asti, oikea saumasta keloille.
	var lx := c.x + (_off if _phase == "vasen" else _left_off)
	var rx := c.x + (_off if _phase == "oikea" else (_right_off if _phase != "vasen" else PITCH * 1.4))
	var bend_l := _bend * 18.0 if _phase == "vasen" else 0.0
	var bend_r := _bend * 18.0 if _phase == "oikea" else 0.0
	_draw_film(r, 0.0, lx, c.y, bend_l, 0)
	_draw_film(r, rx, sz.x, c.y, bend_r, 1)
	_draw_pins(c)
	# Teippi.
	if _phase in ["teippi", "puristus", "valmis"] or _tape_peel > 0.0:
		_draw_tape(c)
	_draw_press_arm(c)
	# Tavoite: leikkausura ja kohdistusapu (vihreä kun kohdallaan).
	if _phase in ["vasen", "oikea"]:
		var ok := absf(_off) <= ALIGN_TOL
		var col := Color(0.3, 1.0, 0.4, 0.9) if ok else Color(1.0, 0.85, 0.3, 0.8)
		r.draw_line(Vector2(c.x, c.y - FILM_H / 2.0 - 34), Vector2(c.x, c.y - FILM_H / 2.0 - 8), col, 3.0)
		var tri := PackedVector2Array([Vector2(c.x - 9, c.y - FILM_H / 2.0 - 40), Vector2(c.x + 9, c.y - FILM_H / 2.0 - 40), Vector2(c.x, c.y - FILM_H / 2.0 - 28)])
		r.draw_colored_polygon(tri, col)
	for s in _sparks:
		var a: float = clampf(s[2] / 0.6, 0.0, 1.0)
		var sc: Color = s[3]
		r.draw_circle(c + (s[0] as Vector2), 2.5, Color(sc.r, sc.g, sc.b, sc.a * a))
	if _flash > 0.0:
		r.draw_rect(Rect2(Vector2.ZERO, sz), Color(_flash_col.r, _flash_col.g, _flash_col.b, 0.18 * _flash))


## Konehuoneen pöytä: tumma vaneri syineen, lampun lämmin valokeila keskellä, reunoilta pimeää.
func _draw_bench(sz: Vector2) -> void:
	var r := _root
	r.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.28, 0.18, 0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 59
	for i in 70:
		var y := rng.randf_range(0, sz.y)
		var amp := rng.randf_range(2.0, 9.0)
		var col := Color(0.22, 0.13, 0.07, rng.randf_range(0.25, 0.6)) if i % 3 else Color(0.4, 0.27, 0.15, 0.35)
		var pts := PackedVector2Array()
		for k in 33:
			var x := k * sz.x / 32.0
			pts.append(Vector2(x, y + sin(x * 0.011 + i) * amp + sin(x * 0.037 + i * 2.0) * amp * 0.3))
		r.draw_polyline(pts, col, rng.randf_range(1.0, 2.5))
	# Oksankohta.
	r.draw_circle(Vector2(sz.x * 0.18, sz.y * 0.82), 16, Color(0.2, 0.12, 0.06, 0.7))
	r.draw_arc(Vector2(sz.x * 0.18, sz.y * 0.82), 24, 0, TAU, 24, Color(0.22, 0.13, 0.07, 0.5), 2.0)
	# Lampun valo: samankeskiset vaaleat ympyrät, reunat tummiksi.
	for k in 12:
		var rad := sz.x * (0.62 - k * 0.04)
		r.draw_circle(sz / 2.0 + Vector2(0, 10), rad, Color(1.0, 0.85, 0.55, 0.025))
	for k in 10:
		var m := 6.0 + k * 12.0
		r.draw_rect(Rect2(Vector2(-m, -m), sz + Vector2(m, m) * 2.0), Color(0, 0, 0, 0.06), false, 24.0)


## Filmikela: alumiininen kehä, kolme puolaa ja reiät, filmikerros ruskeana renkaana.
func _draw_reel(p: Vector2, rad: float, ang: float) -> void:
	var r := _root
	r.draw_circle(p + Vector2(8, 10), rad, Color(0, 0, 0, 0.35))  # varjo
	r.draw_circle(p, rad, Color(0.62, 0.64, 0.66))
	r.draw_circle(p, rad * 0.92, Color(0.3, 0.2, 0.12))  # filmikerros
	for k in 6:
		r.draw_arc(p, rad * (0.55 + k * 0.06), 0, TAU, 48, Color(0.22, 0.14, 0.08, 0.6), 1.5)
	r.draw_circle(p, rad * 0.5, Color(0.7, 0.72, 0.74))
	for k in 3:
		var a := ang + TAU * k / 3.0
		var hole := p + Vector2(cos(a), sin(a)) * rad * 0.3
		r.draw_circle(hole, rad * 0.11, Color(0.18, 0.12, 0.07))
	r.draw_circle(p, rad * 0.07, Color(0.35, 0.36, 0.38))
	r.draw_arc(p, rad, PI * 1.1, PI * 1.6, 20, Color(1, 1, 1, 0.35), 3.0)  # kiilto


## Puristimen runko: valettu metallilaatta, filmikouru ja leikkausura keskellä, ruuvit kulmissa.
func _draw_splicer_base(c: Vector2) -> void:
	var r := _root
	var w := 560.0
	var h := FILM_H + 110.0
	var rect := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
	r.draw_rect(Rect2(rect.position + Vector2(10, 14), rect.size), Color(0, 0, 0, 0.4))  # varjo
	r.draw_rect(rect, Color(0.45, 0.47, 0.5))
	r.draw_rect(Rect2(rect.position, Vector2(w, 10)), Color(0.66, 0.68, 0.71))  # vaalea yläreuna
	r.draw_rect(Rect2(rect.position + Vector2(0, h - 12), Vector2(w, 12)), Color(0.3, 0.31, 0.33))  # tumma alareuna
	r.draw_rect(rect, Color(0.15, 0.15, 0.17), false, 2.0)
	# Kouru.
	r.draw_rect(Rect2(c.x - w / 2.0, c.y - FILM_H / 2.0 - 6, w, FILM_H + 12), Color(0.33, 0.35, 0.37))
	r.draw_line(Vector2(c.x - w / 2.0, c.y - FILM_H / 2.0 - 6), Vector2(c.x + w / 2.0, c.y - FILM_H / 2.0 - 6), Color(0.2, 0.2, 0.22), 2.0)
	# Leikkausura.
	r.draw_rect(Rect2(c.x - 3, c.y - FILM_H / 2.0 - 14, 6, FILM_H + 28), Color(0.1, 0.1, 0.11))
	# Ruuvit urineen.
	for q: Vector2 in [rect.position + Vector2(22, 24), rect.position + Vector2(w - 22, 24), rect.position + Vector2(22, h - 26), rect.position + Vector2(w - 22, h - 26)]:
		r.draw_circle(q, 9, Color(0.6, 0.62, 0.64))
		r.draw_circle(q + Vector2(-2, -2), 4, Color(0.78, 0.8, 0.82))
		r.draw_line(q + Vector2(-7, 2), q + Vector2(7, -2), Color(0.2, 0.2, 0.22), 2.0)
	# Merkkilaatta.
	var lab := Rect2(c.x + w / 2.0 - 150, rect.position.y + h - 40, 120, 22)
	r.draw_rect(lab, Color(0.15, 0.15, 0.16))
	r.draw_string(_font, lab.position + Vector2(8, 16), "SPLICER 16", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 0.75, 0.45))


## Filminauha x0..x1 (pää leikattu kohdassa x0 tai x1), keskilinja y: meripihkanruskea, kuvaruudut (maisema
## seepiana), reiät yläreunassa (16 mm, yksi reikä kuvaruutua kohden kuvarajalla), alareunassa ääniraita.
func _draw_film(r: Control, x0: float, x1: float, cy: float, bend: float, side: int) -> void:
	if x1 - x0 < 2.0:
		return
	var top := cy - FILM_H / 2.0 - bend
	var cut := x1 if side == 0 else x0  # pään kohta
	r.draw_rect(Rect2(x0, top + 6, x1 - x0, FILM_H), Color(0, 0, 0, 0.3))  # varjo
	r.draw_rect(Rect2(x0, top, x1 - x0, FILM_H), Color(0.36, 0.22, 0.1, 0.95))
	r.draw_rect(Rect2(x0, top, x1 - x0, 4), Color(0.55, 0.38, 0.2))  # kiiltävä reuna
	# Kuvaruudut: reikärivi määrää vaiheen (ruudun raja = reikä); raja kohdassa cut - k * PITCH.
	var k0 := floori((x0 - cut) / PITCH) - 1
	var k1 := ceili((x1 - cut) / PITCH) + 1
	for k in range(k0, k1):
		var fx := cut + k * PITCH
		var fr := Rect2(fx + 5, top + 26, PITCH - 10, FILM_H - 52)
		var cl := fr.intersection(Rect2(x0, top, x1 - x0, FILM_H))
		if cl.size.x <= 0.0:
			continue
		# Seepiamaisema: taivas, järvenselkä, metsäinen ranta.
		r.draw_rect(cl, Color(0.85, 0.7, 0.5, 0.85))
		var hz := fr.position.y + fr.size.y * 0.55
		var water := Rect2(cl.position.x, hz, cl.size.x, fr.end.y - hz).intersection(cl)
		if water.size.y > 0.0:
			r.draw_rect(water, Color(0.62, 0.48, 0.32, 0.9))
		# Metsäinen ranta loivana kumpareena (sama maisema ruudusta toiseen, hieman siirtyen).
		var hill := PackedVector2Array()
		for q in 9:
			var hx := clampf(fr.position.x + q * fr.size.x / 8.0, cl.position.x, cl.end.x)
			hill.append(Vector2(hx, hz - 4.0 - 7.0 * sin(PI * q / 8.0) - 2.0 * sin(q * 1.7 + k)))
		hill.append(Vector2(clampf(fr.end.x, cl.position.x, cl.end.x), hz + 1))
		hill.append(Vector2(clampf(fr.position.x, cl.position.x, cl.end.x), hz + 1))
		if cl.size.x > 3.0:
			r.draw_colored_polygon(hill, Color(0.3, 0.2, 0.1, 0.9))
		var sun := Vector2(fr.position.x + fr.size.x * 0.7, fr.position.y + fr.size.y * 0.28)
		if cl.has_point(sun):
			r.draw_circle(sun, 5.0, Color(1.0, 0.92, 0.75, 0.9))
		# Ruudun raja ja reikä.
		if fx > x0 and fx < x1:
			r.draw_line(Vector2(fx, top + 22), Vector2(fx, top + FILM_H - 22), Color(0.15, 0.08, 0.03), 2.0)
			_hole(r, Vector2(fx, top + 12))
	# Ääniraita alareunassa.
	r.draw_rect(Rect2(x0, top + FILM_H - 18, x1 - x0, 8), Color(0.2, 0.12, 0.05, 0.9))
	var n := int((x1 - x0) / 5.0)
	for i in n:
		var xx := x0 + i * 5.0
		var hh := 3.0 + absf(sin(xx * 0.13) * cos(xx * 0.041)) * 4.0
		r.draw_line(Vector2(xx, top + FILM_H - 14 - hh / 2.0), Vector2(xx, top + FILM_H - 14 + hh / 2.0), Color(0.75, 0.6, 0.4, 0.8), 1.5)
	# Leikattu pää: vaalea leikkausreuna ja pieni rispaantuma.
	r.draw_line(Vector2(cut, top), Vector2(cut, top + FILM_H), Color(0.85, 0.7, 0.5), 2.0)


func _hole(r: Control, p: Vector2) -> void:
	var rr := Rect2(p - Vector2(7, 5), Vector2(14, 10))
	r.draw_rect(rr, Color(0.12, 0.09, 0.06))
	r.draw_line(rr.position + Vector2(0, rr.size.y), rr.end, Color(0.6, 0.45, 0.25, 0.7), 1.0)


## Kohdistustapit kourun yläreunassa: reikävälein saumasta molempiin suuntiin, kiiltävä teräs.
func _draw_pins(c: Vector2) -> void:
	var r := _root
	var y := c.y - FILM_H / 2.0 + 12
	for k in range(-3, 4):
		var p := Vector2(c.x + k * PITCH, y)
		r.draw_circle(p + Vector2(1, 2), 5.5, Color(0, 0, 0, 0.4))
		r.draw_circle(p, 5.0, Color(0.78, 0.8, 0.83))
		r.draw_circle(p + Vector2(-1.5, -1.5), 2.0, Color(1, 1, 1, 0.9))


## Läpinäkyvä liimateippi saumassa (reikärivi jää teipin alle näkyviin); revitty teippi lentää ylös.
func _draw_tape(c: Vector2) -> void:
	var r := _root
	var y := c.y - FILM_H / 2.0 + 22
	var h := FILM_H - 44
	if _tape_peel > 0.0:
		var a := 1.0 - _tape_peel
		r.draw_rect(Rect2(c.x + TAPE_START, y - a * 140.0, 100, h * 0.7), Color(0.95, 0.97, 1.0, 0.3 * _tape_peel))
	if _phase == "teippi":
		# Ohjemerkit: teipin pää kuuluu vihreiden väliin.
		for e: float in [TAPE_OK.x, TAPE_OK.y]:
			r.draw_line(Vector2(c.x + e, y - 18), Vector2(c.x + e, y - 4), Color(0.3, 1.0, 0.4), 3.0)
		r.draw_line(Vector2(c.x + TAPE_START, y - 18), Vector2(c.x + TAPE_START, y - 4), Color(1, 1, 1, 0.7), 2.0)
	var L := _tape if _phase == "teippi" else (TAPE_OK.x + TAPE_OK.y) / 2.0 - TAPE_START
	if L <= 0.0:
		return
	var tr := Rect2(c.x + TAPE_START, y, L, h)
	r.draw_rect(tr, Color(0.92, 0.95, 1.0, 0.28))
	r.draw_rect(Rect2(tr.position, Vector2(L, 3)), Color(1, 1, 1, 0.55))  # kiilto
	r.draw_rect(tr, Color(1, 1, 1, 0.5), false, 1.5)
	# Teippirulla vetokohdassa.
	if _phase == "teippi":
		var rp := Vector2(tr.end.x + 18, y + h / 2.0)
		r.draw_circle(rp, 22, Color(0.85, 0.86, 0.9, 0.85))
		r.draw_circle(rp, 10, Color(0.4, 0.3, 0.2))


## Puristimen kahva (punainen nuppi): saranoitu vasemmalla, painuu alas puristusvaiheessa.
func _draw_press_arm(c: Vector2) -> void:
	var r := _root
	var hinge := Vector2(c.x - 250, c.y - FILM_H / 2.0 - 70)
	var ang := lerpf(-0.42, -0.02, _press)
	var dir := Vector2(cos(ang), sin(ang))
	var tip := hinge + dir * 420.0
	var nrm := Vector2(-dir.y, dir.x)
	var poly := PackedVector2Array([hinge - nrm * 12, tip - nrm * 9, tip + nrm * 9, hinge + nrm * 12])
	r.draw_colored_polygon(PackedVector2Array([poly[0] + Vector2(8, 10), poly[1] + Vector2(8, 10), poly[2] + Vector2(8, 10), poly[3] + Vector2(8, 10)]), Color(0, 0, 0, 0.3))
	r.draw_colored_polygon(poly, Color(0.55, 0.57, 0.6))
	r.draw_line(poly[0], poly[1], Color(0.8, 0.82, 0.85), 3.0)
	r.draw_polyline(PackedVector2Array([poly[0], poly[1], poly[2], poly[3], poly[0]]), Color(0.15, 0.15, 0.17), 2.0)
	# Terä kahvan alla saumen kohdalla.
	var blade := hinge + dir * 250.0
	r.draw_rect(Rect2(blade + nrm * 8 - Vector2(4, 0), Vector2(8, 16)), Color(0.85, 0.87, 0.9))
	r.draw_circle(hinge, 18, Color(0.35, 0.36, 0.38))
	r.draw_circle(hinge, 7, Color(0.7, 0.72, 0.74))
	r.draw_circle(tip + Vector2(4, 6), 24, Color(0, 0, 0, 0.3))
	r.draw_circle(tip, 24, Color(0.72, 0.1, 0.08))
	r.draw_circle(tip + Vector2(-7, -8), 8, Color(1.0, 0.55, 0.5, 0.8))
