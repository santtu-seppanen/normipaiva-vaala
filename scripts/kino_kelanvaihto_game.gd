extends CanvasLayer
## Kino Sisun kelanvaihto (#60): pelaaja on projektorikopissa (kino_sisu_interior.gd booth_cam: katseluaukosta kankaalle,
## projektorit A ja B ruudun reunoilla). Pitkä elokuva tulee kahdella koneella vuorotellen, ja kelan lopussa kankaan
## oikeaan yläkulmaan välähtää kaksi vaihtomerkkiä (ympyrä, kuten oikeissa filmikopioissa):
##   1. merkki = käynnistä toisen koneen moottori (E). Liian aikaisin: alkunauha juoksee ohi ja kelan alku jää näkemättä.
##      Liian myöhään (alle MOTOR_LEAD ennen vaihtoa): alkunauhan laskuri näkyy kankaalla.
##   2. merkki = vaihda kuva toiselle koneelle (E). Ikkuna PERFECT; myöhässä kangas välähtää valkoisena (häntänauha),
##      liian aikaisin kohtauksen loppu jää näkemättä. Jos vaihtoa ei tule GIVE_UP sekunnissa, filmi loppuu, kangas
##      valkoinen ja yleisö viheltää: isäntä juoksee vaihtamaan (huti).
## Kolme vaihtoa (REELS), kelan pituus ja merkkien paikka arvotaan, joten merkkiä pitää katsoa, ei laskea. Humalassa
## (drunk) käsi on hidas: painallus rekisteröityy viiveellä. F / Esc lopettaa.
## finished(ok: bool, result: Dictionary {"perfect", "errors", "misses", "quit"}). ok = ei huteja ja korkeintaan yksi virhe.

signal finished(ok: bool, result: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const REELS := 3
const CUE_LEN := 0.4
const MOTOR_LEAD := 1.2
const PERFECT := Vector2(-0.35, 0.7)  # vaihdon ajoitus toisesta merkistä (s)
const TAIL := 0.7  # häntänauha (valkoinen) toisen merkin jälkeen
const GIVE_UP := 2.6
const LAST_REEL := 4.0  # viimeisen kelan pätkä ennen loppua

var kino: Node3D
var drunk := 0.0

var _hud: Control
var _keys: Control
var _phase := "intro"  # intro / kela / vaihdettu / loppu
var _pause := 0.0
var _reel := 0
var _cur := 0  # käyvä kone 0 = A, 1 = B
var _t := 0.0  # aika kelan alusta
var _c1 := 6.0
var _c2 := 9.0
var _motor_t := -1.0  # toisen koneen moottorin käynnistys (kelan aika), -1 = ei käy
var _leader := 0.0  # alkunauhaa jäljellä (s) vaihdon jälkeen
var _results: Array = []  # "perfect" / "error" / "miss"
var _say := ""
var _say_t := 0.0
var _say_col := Color(0.98, 0.94, 0.82)
var _delay := -1.0  # humalaisen painalluksen viive
var _done := false
var _shake := 0.0
var _cue_seen := 0.0  # merkin välähdys myös käyttöliittymän reunassa (kopin lamppu)


func _ready() -> void:
	add_to_group("esc_lopettaa")
	layer = 6
	_hud = Control.new()
	_hud.anchor_right = 1.0
	_hud.anchor_bottom = 1.0
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	add_child(_hud)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	kino.start_booth()
	kino.set_screen(1.0, 0)
	kino.set_running(0, true)
	kino.set_running(1, false)
	kino.set_beam(0)
	_new_reel()
	_pause = 4.5
	_comment("Isäntä: \"Kun yläkulmaan välähtää ympyrä, käynnistä toinen kone. Toisella ympyrällä vaihdat kuvan.\"", 4.5)


func _comment(t: String, dur := 2.6, col := Color(0.98, 0.94, 0.82)) -> void:
	_say = t
	_say_t = dur
	_say_col = col


## Uusi kela: merkkien paikat arvotaan (ensimmäinen 5–8,5 s, toinen 2,6–3,4 s sen jälkeen).
func _new_reel() -> void:
	_t = 0.0
	_c1 = randf_range(5.0, 8.5)
	_c2 = _c1 + randf_range(2.6, 3.4)
	_motor_t = -1.0


func _other() -> int:
	return 1 - _cur


func _process(delta: float) -> void:
	_hud.queue_redraw()
	_say_t -= delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	_cue_seen = maxf(0.0, _cue_seen - delta * 3.0)
	if _done:
		return
	# Tulosvaiheessa lopetus ohittaa odotuksen: valmis suoritus ei muutu keskeytykseksi.
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_finish(_phase == "loppu")
		return
	match _phase:
		"intro":
			_t += delta
			kino.set_screen_time(_t)
			_pause -= delta
			if _pause <= 0.0:
				_phase = "kela"
				_t = 0.0
		"kela":
			_reel_step(delta)
		"vaihdettu":
			_delay = -1.0  # humalaviiveen painallus ei saa vuotaa seuraavaan kelaan
			_t += delta
			kino.set_screen_time(_t + 20.0)
			if _leader > 0.0:
				_leader -= delta
				if _leader <= 0.0:
					kino.set_screen(1.0, _reel)
			_pause -= delta
			if _pause <= 0.0:
				if _reel >= REELS:
					_phase = "loppu"
					_pause = LAST_REEL
				else:
					_phase = "kela"
					_new_reel()
		"loppu":
			_t += delta
			kino.set_screen_time(_t + 20.0)
			_pause -= delta
			if _pause <= 0.0:
				_finish(true)
	_update_keys()


func _reel_step(delta: float) -> void:
	_t += delta
	kino.set_screen_time(_t)
	var cue := 0.0
	for c: float in [_c1, _c2]:
		if _t >= c and _t < c + CUE_LEN:
			cue = 1.0
	kino.set_cue(cue)
	if cue > 0.0:
		_cue_seen = 1.0
	if _t >= _c2 + TAIL and _t - delta < _c2 + TAIL:
		kino.set_screen(3.0, _reel)  # häntänauha: valkoista kankaalla
		Sfx.play("rattle", -12.0, 1.4)
	if _t >= _c2 + GIVE_UP:
		_runout()
		return
	if _delay >= 0.0:
		_delay -= delta
		if _delay < 0.0:
			_press()
	elif Input.is_action_just_pressed("interact"):
		if drunk > 0.05:
			_delay = randf_range(0.1, 0.25) + randf() * drunk * 0.45
		else:
			_press()


## E kopissa: ensin toisen koneen moottori, sitten kuvan vaihto.
func _press() -> void:
	if _phase != "kela":
		return
	if _motor_t < 0.0:
		_motor_t = _t
		kino.set_running(_other(), true)
		Sfx.play("rattle", -10.0, 0.7)
		_comment("Kone %s käy." % ["A", "B"][_other()], 1.5)
		return
	_changeover(_t)


func _changeover(at: float) -> void:
	var dt := at - _c2
	var errs: Array = []
	if dt < PERFECT.x:
		errs.append("Liian aikaisin: kohtauksen loppu jäi näkemättä.")
	elif dt > PERFECT.y:
		errs.append("Myöhässä: kangas välähti valkoisena.")
	if _motor_t < _c1 - 0.3:
		errs.append("Moottori käynnistyi liian aikaisin: kelan alku meni ohi.")
	_leader = 0.0
	if at - _motor_t < MOTOR_LEAD:
		_leader = MOTOR_LEAD - (at - _motor_t)
		errs.append("Alkunauhan laskuri näkyi kankaalla.")
	kino.set_cue(0.0)
	kino.set_running(_cur, false)
	_cur = _other()
	_reel += 1
	kino.set_beam(_cur)
	kino.set_screen(2.0 if _leader > 0.0 else 1.0, _reel)
	Sfx.play("door_close", -14.0, 1.8)
	if errs.is_empty():
		_results.append("perfect")
		_comment("Täydellinen vaihto. Kukaan salissa ei huomannut mitään, ja niin sen kuuluu mennä.", 2.6, Color(0.75, 1.0, 0.7))
		Sfx.palaute("onnistuminen", -7.0)
	else:
		_results.append("error")
		_comment(" ".join(errs), 2.8, Color(1.0, 0.85, 0.5))
		kino.audience_say(["Hei!", "Mitä nyt?", "Höh."], 2.0)
		_shake = 0.4
	_phase = "vaihdettu"
	_t = 0.0
	_pause = 2.6


## Kukaan ei vaihtanut: filmi loppui, kangas valkoinen, yleisö viheltää ja isäntä vaihtaa itse.
func _runout() -> void:
	_results.append("miss")
	kino.set_cue(0.0)
	kino.set_running(_cur, false)
	_cur = _other()
	_reel += 1
	kino.set_running(_cur, true)
	kino.set_beam(_cur)
	_leader = 1.6
	kino.set_screen(2.0, _reel)
	kino.audience_say(["Buuu!", "*viheltää*", "Kuva!", "Hei koppi!"], 2.5)
	Sfx.palaute("virhe")
	_shake = 1.0
	_comment("Filmi loppui ja kangas jäi valkoiseksi! Isäntä ryntäsi koppiin ja vaihtoi itse.", 3.0, Color(1.0, 0.6, 0.5))
	_phase = "vaihdettu"
	_t = 0.0
	_pause = 3.0


func _finish(completed: bool) -> void:
	if _done:
		return
	_done = true
	var r := {"perfect": _results.count("perfect"), "errors": _results.count("error"), "misses": _results.count("miss"), "quit": not completed}
	var ok: bool = completed and r.misses == 0 and r.errors <= 1
	_keys.set_text("")
	finished.emit(ok, r)
	queue_free()


func _update_keys() -> void:
	if _phase != "kela":
		_keys.set_text("%s lopeta" % Settings.cap("mount"))
	elif _motor_t < 0.0:
		_keys.set_text("%s käynnistä kone %s (1. merkki)   %s lopeta" % [Settings.cap("interact"), ["A", "B"][_other()], Settings.cap("mount")])
	else:
		_keys.set_text("%s vaihda kuva koneelle %s (2. merkki)   %s lopeta" % [Settings.cap("interact"), ["A", "B"][_other()], Settings.cap("mount")])


## Ruudun päällä: otsikko ja tilanne, koneiden tila, vaihtojen tulokset ja kerronta. Ei mitään kankaan päälle.
func _draw_hud() -> void:
	var ci := _hud
	var s := ci.size
	var f := ThemeDB.fallback_font
	var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 6.0
	var w := 640.0
	MG.box(ci, Rect2((s.x - w) / 2.0 + off.x, 14 + off.y, w, 44), Color(0.08, 0.07, 0.06, 0.82), 8)
	ci.draw_string(f, Vector2((s.x - w) / 2.0, 44) + off, "KELANVAIHTO · Kino Sisu · vaihto %d/%d" % [mini(_reel + (1 if _phase == "kela" else 0), REELS), REELS],
		HORIZONTAL_ALIGNMENT_CENTER, w, 19, Color(1, 0.97, 0.9))
	# Koneet: A vasemmalla, B oikealla (kuten kopissa).
	for i in 2:
		var r := Rect2(24 if i == 0 else s.x - 214, s.y - 170, 190, 74)
		MG.box(ci, r, Color(0.08, 0.07, 0.06, 0.82), 8)
		var running: bool = kino._running[i]
		var lit: bool = i == _cur and _phase != "intro" or (i == 0 and _phase == "intro")
		var state := "KUVA KANKAALLA" if lit else ("MOOTTORI KÄY" if running else "VALMIINA")
		var col := Color(0.4, 0.95, 0.45) if lit else (Color(1.0, 0.7, 0.2) if running else Color(0.6, 0.6, 0.6))
		ci.draw_circle(r.position + Vector2(30, 37), 14, col.darkened(0.5))
		ci.draw_circle(r.position + Vector2(30, 37), 10, col)
		ci.draw_string(f, r.position + Vector2(52, 30), "KONE %s" % ["A", "B"][i], HORIZONTAL_ALIGNMENT_LEFT, 130, 18, Color(1, 0.97, 0.9))
		ci.draw_string(f, r.position + Vector2(52, 54), state, HORIZONTAL_ALIGNMENT_LEFT, 136, 14, col)
	# Vaihtojen tulokset.
	var rr := Rect2((s.x - 200) / 2.0, 66, 200, 34)
	MG.box(ci, rr, Color(0.08, 0.07, 0.06, 0.7), 8)
	for k in REELS:
		var c := Color(0.35, 0.35, 0.35)
		if k < _results.size():
			c = {"perfect": Color(0.4, 0.95, 0.45), "error": Color(1.0, 0.75, 0.25), "miss": Color(0.95, 0.3, 0.25)}[_results[k]]
		ci.draw_circle(rr.position + Vector2(50 + k * 50, 17), 10, c)
	# Kerronta.
	if _say_t > 0.0 and _say != "":
		var bw := 720.0
		var lines := f.get_multiline_string_size(_say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18).y
		var br := Rect2((s.x - bw) / 2.0, 108, bw, lines + 20)
		MG.box(ci, br, Color(0.08, 0.07, 0.06, 0.85), 10, 4, _say_col.darkened(0.4), 2)
		ci.draw_multiline_string(f, br.position + Vector2(14, 28), _say, HORIZONTAL_ALIGNMENT_CENTER, bw - 28, 18, -1, _say_col)
