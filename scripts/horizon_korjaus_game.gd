extends CanvasLayer
const B := preload("res://scripts/build.gd")
## Talbot Horizonin korjaus Vaalan amisten kanssa (#104): avoin moottoritila lähikuvana ylhäältä ja edestä, kolme
## hiirellä pelattavaa vaihetta peräkkäin:
## 0 akku   – hapettuneet kengät irti (miinus ensin), vanha akku lattialle, uusi tilalle, kengät kiinni (plus ensin).
##            Väärä järjestys = kipinät ja virhe.
## 1 johdot – neljä tulpanjohtoa jakajan navoista oikeisiin sylintereihin sytytysjärjestyksessä 1-3-4-2 (jakajan
##            kannessa: ykkönen merkitty, roottori pyörii myötäpäivään). Väärä tulppa = moottori yskii ja virhe.
## 2 hihna  – laturin kiristin: pidä nappia, kireys nousee, päästä kun mittari on vihreällä. Löysä vinkuu, kireä = virhe.
## Vaiheessa saa tehdä kaksi virhettä: kolmas aloittaa vaiheen alusta (ei koko peliä). Lopuksi moottori käy ja
## finished(true). F / Esc keskeyttää: finished(false); kutsuja voi aloittaa uuden pelin valmiista vaiheesta (aloitus).
## Kerronta laatikossa ruudun alaosassa (amisten repliikit nimillä), ei puhekuplia: kuvassa ei ole hahmoja.

signal finished(ok: bool)
signal vaihe_valmis(n: int)

const FIRING := [1, 3, 4, 2]  # jakajan navat myötäpäivään ykkösestä -> sylinteri
const MAX_ERR := 3
const GREEN_LO := 0.55  # kiilahihnan kireys: vihreä alue
const GREEN_HI := 0.72
const TENSION_RATE := 0.42  # kireyden nousu sekunnissa nappi pohjassa
const BAY_SIZE := Vector2(860, 470)
const SIDE_W := 260.0
const NAMES := {"Masa": Color(1.0, 0.62, 0.35), "Pertza": Color(0.55, 0.8, 1.0), "Make": Color(0.65, 0.95, 0.5),
	"Jipe": Color(1.0, 0.85, 0.4)}
const LINES := {
	"a_alku": [["Masa", "Akku on ihan hapettunu. Miinus ensin irti, tai lentää kipinät."]],
	"a_miinus": [["Make", "Hyvä. Sitten plussa."], ["Jipe", "Miinus irti. Nyt se punanen."]],
	"a_irti": [["Jipe", "Nosta romu lattialle, uus odottaa siellä."]],
	"a_pois": [["Make", "Uus akku tilalle, napit samoin päin."]],
	"a_paikalla": [["Masa", "Nyt toisinpäin: plussa ensin kiinni, miinus viimeseks."]],
	"a_plus": [["Make", "Plussa kiinni. Miinus perään."]],
	"a_kipina_irti": [["Masa", "Kipinät! Miinus ensin, sanoin."], ["Jipe", "Plussa ekana irti, se läväyttää koriin!"]],
	"a_kipina_kiinni": [["Masa", "Kipinät! Plussa ensin kiinni."], ["Pertza", "Ei miinusta ekana, plussa ensin!"]],
	"a_valmis": [["Jipe", "Akku kunnossa. Valot syttyy!"]],
	"b_alku": [["Pertza", "Yks-kolme-neljä-kaks, se on jakajan kannessa. Ykkönen merkitty, roottori myötäpäivään."]],
	"b_oikein": [["Make", "Napsahti paikalleen."], ["Jipe", "Tuo on oikein."], ["Pertza", "Hyvä, seuraava."]],
	"b_vaarin": [["Pertza", "Yskii! Väärä tulppa. Kato jakajan kantta."], ["Jipe", "Pöks! Ei se tuohon kuulu."],
		["Make", "Köh köh. Sytytys väärässä sylinterissä."]],
	"b_valmis": [["Make", "Kaikki neljä paikallaan. Pyörähtää... mut hihna vinkuu."]],
	"c_alku": [["Jipe", "Hihna vinkuu ku porsas. Kiristä laturia, päästä ku mittari on vihreellä."]],
	"c_loysa": [["Jipe", "Vinkuu vieläki. Kireemmälle."], ["Make", "Löysä! Ei se vielä pidä."]],
	"c_kirea": [["Masa", "Liian kireellä! Laturin laakeri hajoaa."], ["Pertza", "Ei noin kireelle, löysää vähän."]],
	"c_valmis": [["Pertza", "Ei vingu! Nyt kokeillaan."]],
	"alusta": [["Masa", "Kolme mokaa. Alusta tää vaihe, rauhassa."], ["Pertza", "Ei näin. Aletaan alusta."]],
	"kay": [["Make", "Käy! Horizon käy!"], ["Jipe", "Talbot Horizon, mikä menopeli!"]],
}

var aloitus := 0  # 0–2: mistä vaiheesta aloitetaan (keskeytetyn pelin valmiit vaiheet ohitetaan)
var bot := false  # testi: peli pelaa itsensä oikein läpi näkyvästi
var vaihe := 0  # nykyinen vaihe 0–2, 3 = valmis
var virheet := 0  # virheet tässä vaiheessa

var _root: Control
var _info: Label
var _keys: Control
var _done := false
var _t := 0.0
var _mouse := Vector2.ZERO
var _bay := Rect2()  # moottoritila (ruudun koordinaatit)
var _side := Rect2()  # lattia / mittarit oikealla
var _talk := Rect2()  # kerrontalaatikko
var _speaker := ""
var _line := ""
var _busy := false  # vaiheen vaihto tai alusta aloitus kesken: ei syötettä
var _after := ""  # "reset" / "next" / "finish"
var _wait := 0.0
var _running := false  # moottori käy (loppu)
var _shake := 0.0
var _fan := 0.0  # tuulettimen kulma
var _fx: Array = []  # {p, v, life, max, r, col, kind: spark/smoke/ring}
var _bot_q: Array = []  # {to, act: down/up/hold}
var _bot_pause := 0.0
# akku
var _akku := 0  # 0 miinus irti, 1 plus irti, 2 vanha pois, 3 uusi tilalle, 4 plus kiinni, 5 miinus kiinni, 6 valmis
var _old_where := "tray"  # tray / floor / drag / pois
var _new_where := "floor"
var _minus_on := true
var _plus_on := true
var _drag := ""
var _drag_off := Vector2.ZERO
# johdot
var _wire: Array = [-1, -1, -1, -1]  # napa k (myötäpäivään ykkösestä) -> sylinteri tai -1
var _drag_tower := -1
# hihna
var _tension := 0.25
var _holding := false
var _squeal_t := 0.0


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	layer = 6
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	_root.gui_input.connect(_gui)
	add_child(_root)
	_info = B.hud_label(self, 22, 14.0, false)
	_keys = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_mouse = _root.get_local_mouse_position()
	_start_stage(clampi(aloitus, 0, 2))


## Vaihe alkuun: virheet nollaan ja vaiheen esineet lähtöasentoon. Aiemmat vaiheet näkyvät valmiina.
func _start_stage(n: int) -> void:
	vaihe = n
	virheet = 0
	_busy = false
	_drag = ""
	_drag_tower = -1
	_holding = false
	_bot_q.clear()
	_akku = 0 if n == 0 else 6
	_old_where = "tray" if n == 0 else "pois"
	_new_where = "floor" if n == 0 else "tray"
	_minus_on = true
	_plus_on = true
	for k in 4:
		_wire[k] = -1 if n == 1 else FIRING[k]
	_tension = 0.25 if n <= 2 else 0.63
	_say(["a_alku", "b_alku", "c_alku"][n])


func _say(key: String) -> void:
	var l: Array = (LINES[key] as Array).pick_random()
	_speaker = l[0]
	_line = l[1]


func _layout() -> void:
	var sz := _root.size
	var w := BAY_SIZE.x + 16.0 + SIDE_W
	var x0 := floorf((sz.x - w) / 2.0)
	var y0 := maxf(52.0, floorf((sz.y - 720.0) / 2.0) + 52.0)
	_bay = Rect2(Vector2(x0, y0), BAY_SIZE)
	_side = Rect2(Vector2(_bay.end.x + 16.0, y0), Vector2(SIDE_W, BAY_SIZE.y))
	_talk = Rect2(Vector2(x0, _bay.end.y + 14.0), Vector2(w, 66))


func _process(delta: float) -> void:
	if _done:
		return
	_t += delta
	_layout()
	_shake = maxf(0.0, _shake - delta * 1.6)
	if _running:
		_fan += delta * 30.0
	elif vaihe == 2 and not _busy:
		_fan += delta * 1.5
	_tick_fx(delta)
	if vaihe == 2 and not _busy:
		if _holding:
			_tension = minf(1.0, _tension + TENSION_RATE * delta)
		_squeal_t -= delta
		if _tension < GREEN_LO and _squeal_t <= 0.0:
			_squeal_t = 1.1
			Sfx.play("pedal_squeak", -8.0, 1.7)
	if _after != "":
		_wait -= delta
		if _wait <= 0.0:
			var a := _after
			_after = ""
			_continue(a)
	if bot and not _busy and not _running:
		_bot_tick(delta)
	_info.text = _status()
	_keys.set_text("[Hiiri vasen] %s   %s lopeta" % [["irrota / kiinnitä kenkä, raahaa akkua", "raahaa johto navasta tulppaan",
		"pidä pohjassa = kiristä, päästä vihreällä"][mini(vaihe, 2)], Settings.cap("mount", "Esc")])
	_root.queue_redraw()


func _status() -> String:
	var err := "   virheet %d / %d" % [virheet, MAX_ERR]
	match vaihe:
		0:
			var steps := ["miinuskenkä irti", "pluskenkä irti", "vanha akku lattialle", "uusi akku paikalleen",
				"pluskenkä kiinni", "miinuskenkä kiinni", "valmis"]
			return "Vaihe 1 / 3 · Akku: %s%s" % [steps[_akku], err]
		1:
			return "Vaihe 2 / 3 · Tulpanjohdot: %d / 4 paikallaan%s" % [_wire.filter(func(c): return c > 0).size(), err]
		2:
			return "Vaihe 3 / 3 · Kiilahihna: kireys %d %%%s" % [roundi(_tension * 100.0), err]
	return "Moottori käy!"


## Montako askelta nykyisestä vaiheesta on tehty (testi: alusta aloitus nollaa tämän).
func edistys() -> int:
	match vaihe:
		0:
			return _akku
		1:
			return _wire.filter(func(c): return c > 0).size()
		2:
			return roundi((_tension - 0.25) * 100.0)
	return 0


func _continue(a: String) -> void:
	match a:
		"reset":
			_start_stage(vaihe)
			_say("alusta")
		"next":
			if vaihe >= 2:
				vaihe = 3
				_running = true
				_busy = true
				_shake = 1.0
				Sfx.play("rattle_hard", -2.0, 0.6)
				Sfx.play("engine", -2.0, 0.9, 3.2)
				_say("kay")
				for k in 6:
					_puff(_bay.position + Vector2(30 + k * 14, 478), 1.4)
				_after = "finish"
				_wait = 2.6
			else:
				_start_stage(vaihe + 1)
		"finish":
			_finish(true)


func _finish(ok: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit(ok)
	queue_free()


# --- Syöte ---------------------------------------------------------------------

## F (asetuksista) tai Esc keskeyttää.
func _input(ev: InputEvent) -> void:
	if not _done and (ev.is_action_pressed("mount") or ev.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_finish(false)

func _gui(ev: InputEvent) -> void:
	if bot:
		return
	if ev is InputEventMouse:
		_mouse = ev.position
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_down()
		else:
			_up()


func _down() -> void:
	if _busy or _done:
		return
	match vaihe:
		0:
			_akku_down()
		1:
			for k in 4:
				if _wire[k] < 0 and (_mouse.distance_to(_boot_rest(k)) < 30.0 or _mouse.distance_to(_tower(k)) < 16.0):
					_drag_tower = k
					Sfx.play("cloth", -10.0, 1.4)
					return
		2:
			if _bay.has_point(_mouse) or _side.has_point(_mouse):
				_holding = true
				Sfx.play("rattle", -10.0, 0.7)


func _up() -> void:
	if _busy or _done:
		return
	match vaihe:
		0:
			_akku_up()
		1:
			if _drag_tower < 0:
				return
			var k := _drag_tower
			_drag_tower = -1
			for c in range(1, 5):
				if _mouse.distance_to(_plug(c)) < 30.0 and not _wire.has(c):
					if c == FIRING[k]:
						_wire[k] = c
						Sfx.play("pickup", -6.0, 1.2)
						_ring(_plug(c))
						if not _wire.has(-1):
							_stage_done("b_valmis")
						else:
							_say("b_oikein")
					else:
						_error("yskii")
					return
		2:
			if not _holding:
				return
			_holding = false
			if _tension < GREEN_LO:
				_error("loysa")
			elif _tension > GREEN_HI:
				_error("kirea")
			else:
				Sfx.play("pickup", -6.0, 0.8)
				_ring(_alt_c())
				_stage_done("c_valmis")


## Yksi virhe nykyisessä vaiheessa (testi).
func testi_virhe() -> void:
	if _busy or vaihe > 2:
		return
	_drag = ""
	_drag_tower = -1
	_holding = false
	_error(["kipina", "yskii", "kirea"][vaihe])


func _error(kind: String) -> void:
	virheet += 1
	match kind:
		"kipina", "kipina_kiinni":
			var p := _plus_pos() if kind == "kipina" else _minus_pos()
			_shake = 0.5
			Sfx.play("glass", -4.0, 1.8)
			Sfx.play("punch", -6.0, 2.0)
			for k in 22:
				_fx.append({"p": p, "v": Vector2.from_angle(randf() * TAU) * randf_range(120, 420) + Vector2(0, -120),
					"life": 0.0, "max": randf_range(0.3, 0.7), "r": 2.0, "col": Color(1.0, 0.9, 0.4), "kind": "spark"})
			_fx.append({"p": p, "v": Vector2.ZERO, "life": 0.0, "max": 0.18, "r": 40.0, "col": Color(1, 1, 0.8), "kind": "flash"})
			_say("a_kipina_kiinni" if kind == "kipina_kiinni" else "a_kipina_irti")
		"yskii":
			_shake = 0.8
			Sfx.play("rattle_hard", -2.0, 0.5)
			Sfx.play("fart", -10.0, 0.6)
			for k in 5:
				_puff(_bay.position + Vector2(360 + k * 30, 330), 1.0)
			_say("b_vaarin")
		"loysa":
			Sfx.play("pedal_squeak", -2.0, 1.9)
			_fx.append({"p": _alt_c(), "v": Vector2.ZERO, "life": 0.0, "max": 0.6, "r": 30.0, "col": Color(1, 0.3, 0.2), "kind": "ring"})
			_tension = 0.25
			_say("c_loysa")
		"kirea":
			Sfx.play("pedal_creak", -2.0, 0.6)
			_shake = 0.4
			_fx.append({"p": _alt_c(), "v": Vector2.ZERO, "life": 0.0, "max": 0.6, "r": 30.0, "col": Color(1, 0.3, 0.2), "kind": "ring"})
			_tension = 0.25
			_say("c_kirea")
	if virheet >= MAX_ERR:
		_busy = true
		_after = "reset"
		_wait = 1.2
		Sfx.play("lose", -8.0)


func _stage_done(key: String) -> void:
	_say(key)
	_busy = true
	Sfx.play("win_small", -6.0)
	vaihe_valmis.emit(vaihe)
	_after = "next"
	_wait = 1.1


# --- Akku ----------------------------------------------------------------------

func _tray() -> Rect2:
	return Rect2(_bay.position + Vector2(64, 290), Vector2(120, 96))


func _floor_new() -> Rect2:
	return Rect2(_side.position + Vector2(70, 190), Vector2(120, 96))


func _floor_old() -> Rect2:
	return Rect2(_side.position + Vector2(70, 340), Vector2(120, 96))


## Raahattava akku hiiren kohdalla.
func _drag_rect() -> Rect2:
	return Rect2(_mouse - _drag_off, Vector2(120, 96))


func _minus_term() -> Vector2:
	return _tray().position + Vector2(24, 26)


func _plus_term() -> Vector2:
	return _tray().position + Vector2(96, 26)


func _minus_pos() -> Vector2:
	return _minus_term() if _minus_on else _bay.position + Vector2(30, 262)


func _plus_pos() -> Vector2:
	return _plus_term() if _plus_on else _bay.position + Vector2(214, 268)


func _near(p: Vector2) -> bool:
	return _mouse.distance_to(p) < 26.0


func _akku_down() -> void:
	match _akku:
		0:
			if _near(_minus_pos()):
				_minus_on = false
				_akku = 1
				Sfx.play("rattle", -6.0, 1.2)
				_ring(_minus_term())
				_say("a_miinus")
			elif _near(_plus_pos()):
				_error("kipina")
		1:
			if _near(_plus_pos()):
				_plus_on = false
				_akku = 2
				Sfx.play("rattle", -6.0, 1.0)
				_ring(_plus_term())
				_say("a_irti")
		2:
			if _tray().has_point(_mouse):
				_drag = "vanha"
				_old_where = "drag"
				_drag_off = _mouse - _tray().position
				Sfx.play("grunt", -10.0, 1.1)
		3:
			if _floor_new().has_point(_mouse):
				_drag = "uusi"
				_new_where = "drag"
				_drag_off = _mouse - _floor_new().position
				Sfx.play("grunt", -10.0, 1.0)
		4:
			if _near(_plus_pos()) or _near(_plus_term()):
				_plus_on = true
				_akku = 5
				Sfx.play("rattle", -6.0, 1.3)
				_ring(_plus_term())
				_say("a_plus")
			elif _near(_minus_pos()) or _near(_minus_term()):
				_error("kipina_kiinni")
		5:
			if _near(_minus_pos()) or _near(_minus_term()):
				_minus_on = true
				_akku = 6
				Sfx.play("rattle", -6.0, 1.3)
				_ring(_minus_term())
				_stage_done("a_valmis")


func _akku_up() -> void:
	if _drag == "vanha":
		_drag = ""
		if _side.grow(20.0).has_point(_mouse):
			_old_where = "floor"
			_akku = 3
			Sfx.play("body_fall", -10.0, 1.6)
			_say("a_pois")
		else:
			_old_where = "tray"
	elif _drag == "uusi":
		_drag = ""
		if _tray().grow(50.0).has_point(_mouse):
			_new_where = "tray"
			_akku = 4
			Sfx.play("body_fall", -10.0, 1.5)
			_ring(_tray().get_center())
			_say("a_paikalla")
		else:
			_new_where = "floor"


# --- Johdot ja hihna -----------------------------------------------------------

const DIST := Vector2(150, 222)  # jakajan keskipiste moottoritilassa


func _tower(k: int) -> Vector2:
	return _bay.position + DIST + Vector2.from_angle(-PI / 2.0 + k * PI / 2.0) * 25.0


func _boot_rest(k: int) -> Vector2:
	return _tower(k) + Vector2.from_angle(-PI / 2.0 + k * PI / 2.0) * 30.0 + Vector2(0, 8)


func _plug(c: int) -> Vector2:
	return _bay.position + Vector2(275 + (c - 1) * 90, 266)


func _alt_c() -> Vector2:
	return _bay.position + Vector2(736, 196) + Vector2(12, -14) * _tension


# --- Botti ---------------------------------------------------------------------

## Botti suunnittelee aina vain seuraavan siirron nykytilasta (kestää virheet ja alusta aloituksen).
func _bot_plan() -> void:
	match vaihe:
		0:
			match _akku:
				0, 5:
					_bot_q = [{"to": _minus_pos(), "act": "down"}, {"to": _minus_pos(), "act": "up"}]
				1, 4:
					_bot_q = [{"to": _plus_pos(), "act": "down"}, {"to": _plus_pos(), "act": "up"}]
				2:
					_bot_q = [{"to": _tray().get_center(), "act": "down"}, {"to": _floor_old().get_center(), "act": "up"}]
				3:
					_bot_q = [{"to": _floor_new().get_center(), "act": "down"}, {"to": _tray().get_center(), "act": "up"}]
		1:
			for k in 4:
				if _wire[k] < 0:
					_bot_q = [{"to": _boot_rest(k), "act": "down"}, {"to": _plug(FIRING[k]), "act": "up"}]
					return
		2:
			_bot_q = [{"to": _alt_c() + Vector2(40, -40), "act": "down"}, {"to": _alt_c() + Vector2(40, -40), "act": "hold"}]


func _bot_tick(delta: float) -> void:
	if _bot_q.is_empty():
		_bot_plan()
		_bot_pause = 0.12
		return
	var s: Dictionary = _bot_q[0]
	if s.act == "hold":
		if _tension >= (GREEN_LO + GREEN_HI) / 2.0:
			_bot_q.pop_front()
			_up()
		return
	_mouse = _mouse.move_toward(s.to, 1500.0 * delta)
	if _mouse.distance_to(s.to) > 0.5:
		return
	_bot_pause -= delta
	if _bot_pause > 0.0:
		return
	_bot_pause = 0.12
	_bot_q.pop_front()
	if s.act == "down":
		_down()
	else:
		_up()


# --- Efektit -------------------------------------------------------------------

func _puff(p: Vector2, size: float) -> void:
	_fx.append({"p": p + Vector2(randf_range(-10, 10), 0), "v": Vector2(randf_range(-50, -10), randf_range(-60, -30)),
		"life": 0.0, "max": randf_range(1.0, 1.6), "r": 14.0 * size, "col": Color(0.55, 0.55, 0.58), "kind": "smoke"})


func _ring(p: Vector2) -> void:
	_fx.append({"p": p, "v": Vector2.ZERO, "life": 0.0, "max": 0.45, "r": 22.0, "col": Color(0.4, 1.0, 0.5), "kind": "ring"})


func _tick_fx(delta: float) -> void:
	if _running and fmod(_t, 0.18) < delta:
		_puff(_bay.position + Vector2(40, 478), 1.2)
	for f in _fx:
		f.life += delta
		var v: Vector2 = f.v
		if f.kind == "spark":
			v.y += 900.0 * delta
			f.v = v
		f.p += v * delta
	_fx = _fx.filter(func(f): return f.life < f.max)


# --- Piirto --------------------------------------------------------------------

const BEIGE := Color(0.8, 0.72, 0.56)  # haalistunut beige kori
const RUST := Color(0.52, 0.27, 0.12)
const INK := Color(0.07, 0.05, 0.04)  # ääriviivat
const ENGINE := Color(0.3, 0.38, 0.5)  # Simcan sinertävä lohko
const WIRE := Color(0.66, 0.1, 0.08)


func _draw_root() -> void:
	if _bay.size == Vector2.ZERO:
		return
	var font := ThemeDB.fallback_font
	_root.draw_rect(Rect2(Vector2.ZERO, _root.size), Color(0, 0, 0, 0.6))
	var sh := Vector2.ZERO
	if _running:
		sh = Vector2(sin(_t * 61.0), cos(_t * 47.0)) * 2.5
	sh += Vector2(sin(_t * 80.0), cos(_t * 67.0)) * _shake * 6.0
	_root.draw_set_transform(sh)
	_draw_bay(font)
	_root.draw_set_transform(Vector2.ZERO)
	_draw_side(font)
	_draw_talk(font)
	_draw_fx()
	# Raahattavat päällimmäisinä.
	if _drag == "vanha":
		_battery(_drag_rect(), true)
	elif _drag == "uusi":
		_battery(_drag_rect(), false)
	if _drag_tower >= 0:
		_lead(_tower(_drag_tower), _mouse, 20.0)
		_boot(_mouse, (_mouse - _tower(_drag_tower)).normalized())
	if bot:
		_cursor(_mouse)


func _o(v: Vector2) -> Vector2:
	return _bay.position + v


func _draw_bay(font: Font) -> void:
	var o := _bay.position
	_box(_bay.grow(12.0), Color(0.1, 0.09, 0.08), 18, Color(0, 0, 0, 0.5), 16)
	# Tilan pohja: tumma, alhaalta näkyy maata ja apurunkoa.
	_box(Rect2(o + Vector2(0, 30), Vector2(BAY_SIZE.x, 410)), Color(0.12, 0.11, 0.1), 8)
	for k in 6:
		_root.draw_rect(Rect2(o + Vector2(56, 80 + k * 60), Vector2(748, 60)), Color(0.16, 0.15, 0.13, 0.06 * (6 - k)))
	_root.draw_line(_o(Vector2(70, 420)), _o(Vector2(790, 420)), Color(0.2, 0.19, 0.17), 14.0)  # apurunko
	# Tuulilasi ja tuulilasin alla oleva ritilä pyyhkijöineen.
	_box(Rect2(o, Vector2(BAY_SIZE.x, 24)), Color(0.55, 0.68, 0.78), 8)
	_root.draw_colored_polygon(PackedVector2Array([_o(Vector2(120, 0)), _o(Vector2(180, 0)), _o(Vector2(150, 24)), _o(Vector2(90, 24))]),
		Color(1, 1, 1, 0.3))
	_root.draw_rect(Rect2(o + Vector2(0, 22), Vector2(BAY_SIZE.x, 18)), Color(0.08, 0.08, 0.09))
	for k in 40:
		_root.draw_line(_o(Vector2(70 + k * 18, 26)), _o(Vector2(70 + k * 18, 36)), Color(0.22, 0.22, 0.24), 3.0)
	for wx in [260.0, 600.0]:
		_root.draw_line(_o(Vector2(wx, 32)), _o(Vector2(wx - 170, 8)), INK, 5.0)
		_root.draw_line(_o(Vector2(wx, 32)), _o(Vector2(wx - 170, 8)), Color(0.25, 0.25, 0.27), 2.0)
		_root.draw_circle(_o(Vector2(wx, 32)), 6.0, Color(0.2, 0.2, 0.22))
	# Tulipelti: lämmityslaitteen letkut ja jarrunesteen säiliö.
	_box(Rect2(o + Vector2(56, 40), Vector2(748, 38)), Color(0.24, 0.24, 0.25), 4)
	_root.draw_rect(Rect2(o + Vector2(56, 40), Vector2(748, 4)), Color(1, 1, 1, 0.08))
	_root.draw_polyline(_bez(_o(Vector2(500, 70)), _o(Vector2(610, 150)), -30.0), INK, 12.0)
	_root.draw_polyline(_bez(_o(Vector2(500, 70)), _o(Vector2(610, 150)), -30.0), Color(0.15, 0.15, 0.16), 8.0)
	_box(Rect2(o + Vector2(176, 52), Vector2(54, 30)), Color(0.62, 0.64, 0.66), 4)  # jarrusylinteri
	_box(Rect2(o + Vector2(186, 44), Vector2(34, 26)), Color(0.88, 0.86, 0.7, 0.9), 5)  # säiliö
	_root.draw_rect(Rect2(o + Vector2(188, 56), Vector2(30, 12)), Color(0.85, 0.75, 0.35, 0.7))
	_root.draw_circle(_o(Vector2(203, 46)), 7.0, Color(0.1, 0.1, 0.1))
	# Lokasuojat (korin väri, ruostetta) ja jousijalkojen tornit.
	for side in [0, 1]:
		var x0 := 0.0 if side == 0 else BAY_SIZE.x - 56.0
		var fr := Rect2(o + Vector2(x0, 40), Vector2(56, 400))
		_box(fr, BEIGE, 6)
		_root.draw_rect(Rect2(fr.position, Vector2(56, 6)), BEIGE.lightened(0.2))
		var lip := fr.position.x + (50.0 if side == 0 else 0.0)
		_root.draw_rect(Rect2(Vector2(lip, fr.position.y), Vector2(6, fr.size.y)), BEIGE.darkened(0.35))
		for k in 3:
			_ellipse(fr.position + Vector2(18 + k * 9, 300 + k * 34), Vector2(9 - k * 2, 6), RUST)
			_ellipse(fr.position + Vector2(20 + k * 9, 298 + k * 34), Vector2(4, 3), RUST.lightened(0.25))
		var tw := _o(Vector2(100 if side == 0 else 760, 100))
		_ellipse(tw + Vector2(3, 5), Vector2(32, 30), Color(0, 0, 0, 0.35))
		_ellipse(tw, Vector2(32, 30), BEIGE.darkened(0.1))
		_ellipse(tw - Vector2(4, 4), Vector2(24, 22), BEIGE)
		_root.draw_circle(tw, 9.0, Color(0.3, 0.3, 0.32))
		_root.draw_circle(tw - Vector2(2, 2), 4.0, Color(0.55, 0.55, 0.58))
		for k in 3:
			_root.draw_circle(tw + Vector2.from_angle(k * TAU / 3.0 + 0.5) * 20.0, 3.0, Color(0.35, 0.33, 0.3))
		_outline_ellipse(tw, Vector2(32, 30))
	# Lasinpesunesteen säiliö: läpikuultava muovi, sininen neste, musta korkki.
	var wb := Rect2(o + Vector2(650, 80), Vector2(60, 66))
	_box(Rect2(wb.position + Vector2(3, 5), wb.size), Color(0, 0, 0, 0.3), 10)
	_box(wb, Color(0.88, 0.9, 0.88, 0.95), 10)
	_box(Rect2(wb.position + Vector2(4, 28), Vector2(52, 34)), Color(0.3, 0.55, 0.95, 0.8), 8)
	_root.draw_rect(Rect2(wb.position + Vector2(8, 6), Vector2(6, 52)), Color(1, 1, 1, 0.5))
	_root.draw_circle(wb.position + Vector2(40, 4), 9.0, INK)
	_root.draw_circle(wb.position + Vector2(40, 4), 7.0, Color(0.12, 0.12, 0.13))
	_draw_engine(font)
	_draw_air_cleaner()
	_draw_belt()
	_draw_distributor(font)
	_draw_radiator()
	# Akku tai tyhjä akkuteline.
	var tr := _tray()
	_box(Rect2(tr.position + Vector2(-6, -6), tr.size + Vector2(12, 34)), Color(0.18, 0.17, 0.16), 6)
	_root.draw_line(tr.position + Vector2(-4, 48), tr.position + Vector2(tr.size.x + 4, 48), Color(0.3, 0.3, 0.32), 5.0)
	if _old_where == "tray":
		_battery(tr, true)
	elif _new_where == "tray":
		_battery(tr, false)
	_clamps()
	# Etupaneeli: lukko, ajovalojen kupit ja säleikön raot.
	var fp := Rect2(o + Vector2(0, 432), Vector2(BAY_SIZE.x, 38))
	_box(fp, BEIGE, 6)
	_root.draw_rect(Rect2(fp.position, Vector2(fp.size.x, 5)), BEIGE.lightened(0.18))
	_root.draw_rect(Rect2(fp.position + Vector2(0, 32), Vector2(fp.size.x, 6)), BEIGE.darkened(0.3))
	for k in 12:
		_box(Rect2(fp.position + Vector2(190 + k * 40, 14), Vector2(30, 8)), Color(0.08, 0.08, 0.09), 3)
	for hx in [80.0, 780.0]:
		_ellipse(_o(Vector2(hx, 438)), Vector2(46, 16), Color(0.15, 0.15, 0.16))
		_ellipse(_o(Vector2(hx, 436)), Vector2(36, 10), Color(0.32, 0.32, 0.34))
	_box(Rect2(fp.position + Vector2(410, 6), Vector2(40, 18)), Color(0.55, 0.56, 0.58), 4)  # konepellin lukko
	_root.draw_rect(Rect2(fp.position + Vector2(424, 10), Vector2(12, 10)), INK)
	_ellipse(fp.position + Vector2(140, 22), Vector2(14, 6), RUST)
	_ellipse(fp.position + Vector2(690, 24), Vector2(18, 6), RUST)
	# Moottoritilan ääriviiva.
	_root.draw_rect(_bay, INK, false, 3.0)


func _draw_engine(font: Font) -> void:
	var o := _bay.position
	var blk := Rect2(o + Vector2(190, 150), Vector2(460, 195))
	_box(Rect2(blk.position + Vector2(6, 8), blk.size), Color(0, 0, 0, 0.4), 12)
	_box(blk, ENGINE.darkened(0.2), 12)
	_root.draw_rect(Rect2(blk.position + Vector2(8, blk.size.y - 16), Vector2(blk.size.x - 16, 12)), Color(0, 0, 0, 0.25))
	var head := Rect2(o + Vector2(205, 162), Vector2(430, 134))
	_box(head, ENGINE, 10)
	_root.draw_rect(Rect2(head.position + Vector2(10, 4), Vector2(head.size.x - 20, 5)), Color(1, 1, 1, 0.12))
	# Pakosarja etupuolella: neljä ruosteista putkea yhteen.
	_box(Rect2(o + Vector2(240, 292), Vector2(360, 12)), RUST.darkened(0.2), 3)
	for c in range(1, 5):
		var a := _o(Vector2(275 + (c - 1) * 90, 300))
		var pts := _bez(a, _o(Vector2(440, 338)), 18.0)
		_root.draw_polyline(pts, INK, 18.0)
		_root.draw_polyline(pts, RUST, 14.0)
		_root.draw_polyline(pts, RUST.lightened(0.25), 3.0)
	_root.draw_circle(_o(Vector2(440, 340)), 14.0, INK)
	_root.draw_circle(_o(Vector2(440, 340)), 11.0, RUST.darkened(0.1))
	# Venttiilikoppa: rivat, öljyntäyttökorkki ja valettu nimi.
	var vc := Rect2(o + Vector2(225, 174), Vector2(390, 80))
	_box(Rect2(vc.position + Vector2(3, 5), vc.size), Color(0, 0, 0, 0.4), 16)
	_box(vc.grow(2.0), INK, 18)
	_box(vc, Color(0.2, 0.24, 0.32), 16)
	_box(Rect2(vc.position + Vector2(8, 6), Vector2(vc.size.x - 16, 26)), Color(0.27, 0.32, 0.42), 12)
	for k in 7:
		var y := vc.position.y + 38 + k * 5
		_root.draw_line(Vector2(vc.position.x + 70, y), Vector2(vc.end.x - 20, y), Color(0.15, 0.18, 0.24), 2.0)
	_root.draw_string(font, vc.position + Vector2(0, 24), "TALBOT", HORIZONTAL_ALIGNMENT_CENTER, vc.size.x, 20, Color(0.75, 0.78, 0.82))
	for k in 6:  # kopin pultit reunalla
		_root.draw_circle(vc.position + Vector2(20 + k * 70, vc.size.y - 6), 4.0, Color(0.55, 0.56, 0.6))
	_root.draw_circle(vc.position + Vector2(36, 50), 15.0, INK)
	_root.draw_circle(vc.position + Vector2(36, 50), 13.0, Color(0.85, 0.6, 0.15))  # öljykorkki
	_root.draw_line(vc.position + Vector2(26, 50), vc.position + Vector2(46, 50), Color(0.6, 0.4, 0.1), 4.0)
	_root.draw_circle(vc.position + Vector2(31, 45), 4.0, Color(1, 1, 1, 0.35))
	# Tulpat ja sylinterien numerot.
	for c in range(1, 5):
		var p := _plug(c)
		_root.draw_circle(p, 11.0, INK)
		_root.draw_circle(p, 9.5, Color(0.6, 0.6, 0.62))
		_root.draw_circle(p, 5.5, Color(0.95, 0.95, 0.92))
		_root.draw_circle(p - Vector2(2, 2), 2.0, Color(1, 1, 1))
	# Tulpanjohdot jakajalta tulpille venttiilikopin yli; sylinterien numerot johtojen päällä.
	for k in 4:
		if _wire[k] > 0:
			_lead(_tower(k), _plug(_wire[k]), -40.0 - _wire[k] * 12.0)
			_boot(_plug(_wire[k]), Vector2(0.3, 1).normalized())
	for c in range(1, 5):
		var badge := _plug(c) + Vector2(28, 4)
		_root.draw_circle(badge, 11.0, INK)
		_root.draw_circle(badge, 9.5, Color(0.92, 0.9, 0.82))
		_root.draw_string(font, badge + Vector2(-10, 6), str(c), HORIZONTAL_ALIGNMENT_CENTER, 20, 16, INK)


func _draw_air_cleaner() -> void:
	var c := _o(Vector2(420, 96))
	# Imusnorkkeli oikealle taakse.
	_root.draw_line(c + Vector2(40, -10), c + Vector2(190, -36), INK, 30.0)
	_root.draw_line(c + Vector2(40, -10), c + Vector2(190, -36), Color(0.12, 0.12, 0.13), 26.0)
	_root.draw_line(c + Vector2(50, -20), c + Vector2(190, -44), Color(1, 1, 1, 0.08), 4.0)
	_ellipse(c + Vector2(6, 30), Vector2(70, 46), Color(0, 0, 0, 0.4))
	_ellipse(c + Vector2(0, 18), Vector2(68, 44), INK)
	_ellipse(c + Vector2(0, 18), Vector2(66, 42), Color(0.08, 0.08, 0.09))  # padan kylki
	_root.draw_rect(Rect2(c + Vector2(-66, 0), Vector2(132, 18)), Color(0.08, 0.08, 0.09))
	_ellipse(c, Vector2(68, 44), INK)
	_ellipse(c, Vector2(66, 42), Color(0.15, 0.15, 0.16))
	_ellipse(c - Vector2(6, 6), Vector2(52, 32), Color(0.2, 0.2, 0.21))
	_ellipse(c + Vector2(-26, -20), Vector2(18, 6), Color(1, 1, 1, 0.12))
	# Siipimutteri keskellä.
	_root.draw_circle(c, 9.0, Color(0.55, 0.56, 0.58))
	_root.draw_colored_polygon(PackedVector2Array([c + Vector2(-22, -4), c + Vector2(-6, -6), c + Vector2(-6, 6), c + Vector2(-22, 4)]),
		Color(0.6, 0.6, 0.62))
	_root.draw_colored_polygon(PackedVector2Array([c + Vector2(22, -4), c + Vector2(6, -6), c + Vector2(6, 6), c + Vector2(22, 4)]),
		Color(0.5, 0.5, 0.52))


func _draw_distributor(font: Font) -> void:
	var d := _o(DIST)
	# Sytytyspuola ja sen johto jakajan keskinapaan.
	var coil := Rect2(_o(Vector2(236, 92)), Vector2(28, 52))
	_box(Rect2(coil.position + Vector2(3, 4), coil.size), Color(0, 0, 0, 0.35), 8)
	_box(coil.grow(1.5), INK, 9)
	_box(coil, Color(0.15, 0.15, 0.16), 8)
	_root.draw_rect(Rect2(coil.position + Vector2(5, 6), Vector2(5, 40)), Color(1, 1, 1, 0.18))
	_root.draw_rect(Rect2(coil.position + Vector2(0, 20), Vector2(28, 6)), Color(0.55, 0.56, 0.58))
	_lead(coil.position + Vector2(14, 50), d, 10.0)
	# Jakajan runko (alumiini) ja ruskea kansi neljine napoineen.
	_ellipse(d + Vector2(4, 9), Vector2(42, 40), Color(0, 0, 0, 0.4))
	_ellipse(d + Vector2(0, 9), Vector2(36, 34), Color(0.62, 0.63, 0.66))
	_root.draw_circle(d, 40.0, INK)
	_root.draw_circle(d, 38.0, Color(0.32, 0.16, 0.1))
	_root.draw_circle(d - Vector2(6, 6), 28.0, Color(0.4, 0.21, 0.13))
	_root.draw_arc(d, 34.0, PI * 1.1, PI * 1.5, 10, Color(1, 1, 1, 0.2), 2.5)
	for side in [-1.0, 1.0]:  # kannen jousisalvat
		_root.draw_line(d + Vector2(side * 38, 2), d + Vector2(side * 44, 20), Color(0.7, 0.7, 0.72), 3.0)
	_root.draw_circle(d, 8.0, INK)
	_root.draw_circle(d, 6.5, Color(0.25, 0.12, 0.08))
	for k in 4:
		var t := _tower(k)
		_root.draw_circle(t, 8.5, INK)
		_root.draw_circle(t, 7.0, Color(0.25, 0.12, 0.08) if _wire[k] > 0 else Color(0.7, 0.7, 0.72))
		if _wire[k] < 0 and _drag_tower != k:
			_lead(t, _boot_rest(k), 4.0)
			_boot(_boot_rest(k), (_boot_rest(k) - t).normalized())
	# Ykkösnavan merkki.
	var m := _tower(0) + Vector2(-26, -4)
	_root.draw_circle(m, 9.0, Color(1, 1, 1))
	_root.draw_string(font, m + Vector2(-9, 5), "1", HORIZONTAL_ALIGNMENT_CENTER, 18, 14, INK)


func _draw_belt() -> void:
	var a := _alt_c()
	var wp := _o(Vector2(690, 250))
	var cr := _o(Vector2(712, 330))
	# Laturin kiristinvarsi uraneen ja pultteineen.
	var bolt := _o(Vector2(786, 260))
	_root.draw_line(a, bolt, INK, 16.0)
	_root.draw_line(a, bolt, Color(0.5, 0.5, 0.52), 12.0)
	_root.draw_line(a.lerp(bolt, 0.35), a.lerp(bolt, 0.85), Color(0.15, 0.15, 0.16), 4.0)
	_root.draw_circle(bolt, 8.0, INK)
	_root.draw_circle(bolt, 6.5, Color(0.7, 0.7, 0.72))
	# Hihna kolmen pyörän ympäri (kupera verho).
	var pts := PackedVector2Array()
	for p in [[a, 18.0], [wp, 20.0], [cr, 32.0]]:
		for i in 24:
			pts.append(p[0] + Vector2.from_angle(i * TAU / 24.0) * p[1])
	var hull := Geometry2D.convex_hull(pts)
	var loose := _tension < GREEN_LO and not _running
	if loose:  # löysä hihna lepattaa
		for i in hull.size():
			hull[i] += (hull[i] - (a + wp + cr) / 3.0).normalized() * sin(_t * 40.0 + i) * 1.5
	_root.draw_polyline(hull, INK, 10.0)
	_root.draw_polyline(hull, Color(0.16, 0.15, 0.14), 7.0)
	var run := _t * (14.0 if _running else 1.0)
	for i in range(0, hull.size() - 1, 3):
		if int(i + run) % 2 == 0:
			_root.draw_line(hull[i], hull[i].lerp(hull[i + 1], 0.6), Color(0.3, 0.29, 0.27), 3.0)
	# Hihnapyörät: kampiakseli, vesipumppu ja laturi siipineen.
	for p in [[cr, 30.0], [wp, 18.0]]:
		_root.draw_circle(p[0], p[1], Color(0.42, 0.43, 0.46))
		_root.draw_circle(p[0], p[1] - 6.0, Color(0.3, 0.31, 0.33))
		_root.draw_circle(p[0], 5.0, Color(0.6, 0.6, 0.63))
		_root.draw_arc(p[0], p[1] - 2.0, PI * 1.1, PI * 1.6, 8, Color(1, 1, 1, 0.25), 2.0)
	_root.draw_circle(a + Vector2(16, 6), 26.0, INK)
	_root.draw_circle(a + Vector2(16, 6), 24.0, Color(0.62, 0.63, 0.66))
	for k in 10:
		var dv := Vector2.from_angle(k * TAU / 10.0 + _fan * 0.2)
		_root.draw_line(a + Vector2(16, 6) + dv * 8.0, a + Vector2(16, 6) + dv * 22.0, Color(0.4, 0.41, 0.44), 3.0)
	_root.draw_circle(a, 16.0, INK)
	_root.draw_circle(a, 14.0, Color(0.48, 0.49, 0.52))
	_root.draw_circle(a, 4.0, Color(0.75, 0.75, 0.78))
	if vaihe == 2 and not _busy:
		if _holding:  # rautakanki laturin ja lohkon välissä
			_root.draw_line(a + Vector2(-10, 14), a + Vector2(56, -60), INK, 9.0)
			_root.draw_line(a + Vector2(-10, 14), a + Vector2(56, -60), Color(0.72, 0.72, 0.75), 6.0)
		if loose:  # vinkunan merkit
			for k in 3:
				var r := 12.0 + fmod(_t * 40.0 + k * 8.0, 24.0)
				_root.draw_arc(a + Vector2(-30, 10), r, PI * 0.8, PI * 1.25, 6, Color(1, 0.9, 0.3, 0.8), 2.5)


func _draw_radiator() -> void:
	# Tuuletin jäähdyttimen takana: kehys ja lavat (pyörii, kun moottori käy).
	var fc := _o(Vector2(330, 378))
	_ellipse(fc, Vector2(62, 38), INK)
	_ellipse(fc, Vector2(58, 34), Color(0.1, 0.1, 0.11))
	for k in 5:
		var a := _fan + k * TAU / 5.0
		var tip := fc + Vector2(cos(a) * 54.0, sin(a) * 31.0)
		var side := fc + Vector2(cos(a + 0.45) * 50.0, sin(a + 0.45) * 28.0)
		_root.draw_colored_polygon(PackedVector2Array([fc, tip, side]), Color(0.22, 0.22, 0.24))
		_root.draw_line(fc, tip, Color(0.35, 0.35, 0.38), 2.0)
	_root.draw_circle(fc, 9.0, Color(0.45, 0.45, 0.48))
	# Ylävesiletku moottorille.
	var hose := _bez(_o(Vector2(612, 388)), _o(Vector2(636, 320)), 0.0)
	_root.draw_polyline(hose, INK, 24.0)
	_root.draw_polyline(hose, Color(0.12, 0.12, 0.13), 20.0)
	_root.draw_polyline(hose, Color(1, 1, 1, 0.12), 3.0)
	for t in [0.12, 0.88]:  # letkunpannat
		var hp := hose[int(t * 16)]
		_root.draw_line(hp - Vector2(13, 3), hp + Vector2(13, -3), Color(0.72, 0.72, 0.75), 5.0)
	# Jäähdytin: yläsäiliö korkkeineen ja kenno ripoineen.
	var tank := Rect2(_o(Vector2(196, 384)), Vector2(448, 16))
	_box(tank.grow(1.5), INK, 5)
	_box(tank, Color(0.14, 0.14, 0.15), 4)
	_root.draw_rect(Rect2(tank.position + Vector2(4, 2), Vector2(tank.size.x - 8, 3)), Color(1, 1, 1, 0.15))
	_root.draw_circle(_o(Vector2(600, 392)), 10.0, INK)
	_root.draw_circle(_o(Vector2(600, 392)), 8.5, Color(0.7, 0.7, 0.72))
	_root.draw_circle(_o(Vector2(597, 389)), 3.0, Color(1, 1, 1, 0.6))
	var core := Rect2(_o(Vector2(204, 400)), Vector2(432, 30))
	_root.draw_rect(core, Color(0.24, 0.24, 0.25))
	for k in 86:
		_root.draw_line(core.position + Vector2(3 + k * 5, 1), core.position + Vector2(3 + k * 5, 29), Color(0.15, 0.15, 0.16), 1.5)
	_root.draw_rect(core, INK, false, 2.0)


## Akku ylhäältä ja hieman edestä: kansi, kennojen tulpat, navat merkkeineen; vanhassa hapettumaa.
func _battery(r: Rect2, old: bool) -> void:
	var body := Color(0.16, 0.16, 0.17) if old else Color(0.1, 0.1, 0.12)
	_box(Rect2(r.position + Vector2(5, 8), r.size + Vector2(0, 18)), Color(0, 0, 0, 0.4), 6)
	var front := Rect2(r.position + Vector2(0, r.size.y - 6), Vector2(r.size.x, 24))
	_box(front.grow(1.5), INK, 6)
	_box(front, body.darkened(0.4), 6)
	if not old:
		_root.draw_rect(Rect2(front.position + Vector2(10, 9), Vector2(r.size.x - 20, 9)), Color(0.15, 0.45, 0.85))
		_root.draw_rect(Rect2(front.position + Vector2(10, 9), Vector2(30, 9)), Color(0.95, 0.75, 0.15))
	_box(r.grow(1.5), INK, 7)
	_box(r, body, 6)
	_root.draw_rect(Rect2(r.position + Vector2(6, 3), Vector2(r.size.x - 12, 4)), Color(1, 1, 1, 0.14 if old else 0.25))
	if old:
		for k in 6:  # kennojen tulpat ja lika
			_box(Rect2(r.position + Vector2(10 + k * 17, 58), Vector2(13, 13)), Color(0.42, 0.4, 0.33), 6)
		_ellipse(r.position + Vector2(60, 82), Vector2(30, 6), Color(0.35, 0.3, 0.22, 0.6))
	else:
		_box(Rect2(r.position + Vector2(10, 56), Vector2(100, 18)), Color(0.2, 0.2, 0.22), 4)
		_root.draw_rect(Rect2(r.position + Vector2(14, 58), Vector2(92, 3)), Color(1, 1, 1, 0.2))
	for k in 2:
		var tp := r.position + Vector2(24 if k == 0 else 96, 26)
		_root.draw_circle(tp + Vector2(0, 3), 11.0, Color(0, 0, 0, 0.4))
		_root.draw_circle(tp, 10.0, INK)
		_root.draw_circle(tp, 8.5, Color(0.58, 0.58, 0.6))
		_root.draw_circle(tp - Vector2(3, 3), 3.0, Color(1, 1, 1, 0.45))
		var mark := tp + Vector2(0, 24)
		if k == 1:
			_root.draw_circle(tp, 13.0, Color(0.85, 0.15, 0.12), false, 2.5)
			_root.draw_line(mark - Vector2(7, 0), mark + Vector2(7, 0), Color(0.95, 0.25, 0.2), 3.0)
			_root.draw_line(mark - Vector2(0, 7), mark + Vector2(0, 7), Color(0.95, 0.25, 0.2), 3.0)
		else:
			_root.draw_line(mark - Vector2(7, 0), mark + Vector2(7, 0), Color(0.85, 0.85, 0.88), 3.0)
		if old:  # hapettuma: valkovihreää kuohua navan ympärillä
			for i in 9:
				var a := i * 2.4 + k
				var fp := tp + Vector2(cos(a), sin(a) * 0.8) * (9.0 + (i % 3) * 3.0)
				_root.draw_circle(fp, 3.5 + (i % 2), Color(0.6, 0.85, 0.65) if i % 2 == 0 else Color(0.92, 0.95, 0.88))


func _clamps() -> void:
	var has_bat := _old_where == "tray" or _new_where == "tray"
	var corrosion := _old_where == "tray"
	for k in 2:
		var plus := k == 1
		var on := _plus_on if plus else _minus_on
		var p := _plus_pos() if plus else _minus_pos()
		if on and not has_bat:
			p = _plus_term() + Vector2(10, -30) if plus else _minus_term() + Vector2(-8, -30)
		var anchor := _o(Vector2(205, 352)) if plus else _o(Vector2(30, 340))
		var col := Color(0.75, 0.12, 0.1) if plus else Color(0.12, 0.12, 0.13)
		var pts := _bez(anchor, p, 24.0)
		_root.draw_polyline(pts, INK, 13.0)
		_root.draw_polyline(pts, col, 9.0)
		_root.draw_polyline(pts, col.lightened(0.3), 2.0)
		if not plus:
			_root.draw_circle(anchor, 8.0, Color(0.55, 0.55, 0.58))  # maadoituspultti
		# Kenkä: lyijyinen panta ja kiristyspultti.
		var cr := Rect2(p - Vector2(16, 11), Vector2(32, 22))
		_box(Rect2(cr.position + Vector2(2, 4), cr.size), Color(0, 0, 0, 0.35), 6)
		_box(cr.grow(1.5), INK, 7)
		_box(cr, Color(0.5, 0.5, 0.48), 6)
		_root.draw_circle(p, 6.0, Color(0.3, 0.3, 0.3) if on else Color(0.1, 0.1, 0.1))
		_root.draw_circle(p + Vector2(10, -6), 3.5, Color(0.75, 0.75, 0.78))
		if plus:
			_box(Rect2(cr.position + Vector2(-2, -6), Vector2(36, 9)), Color(0.85, 0.15, 0.12), 4)
		if corrosion and on:
			for i in 4:
				_root.draw_circle(p + Vector2.from_angle(i * 1.7) * 13.0, 3.0, Color(0.7, 0.9, 0.72))
		if vaihe == 0 and not _busy and ((_akku == 0 and not plus) or (_akku == 1 and plus) or (_akku == 4 and plus) \
				or (_akku == 5 and not plus)):
			var pulse := 0.5 + 0.5 * sin(_t * 6.0)
			_root.draw_arc(p, 22.0 + pulse * 4.0, 0, TAU, 24, Color(1, 0.9, 0.4, 0.5 + pulse * 0.4), 2.5)


## Tulpanjohto: tumma reuna, punainen kumi ja kiilto; roikkuu keskeltä.
func _lead(a: Vector2, b: Vector2, sag: float) -> void:
	var pts := _bez(a, b, sag)
	_root.draw_polyline(pts, INK, 8.0)
	_root.draw_polyline(pts, WIRE, 5.0)
	_root.draw_polyline(pts, WIRE.lightened(0.35), 1.5)


func _boot(p: Vector2, dir: Vector2) -> void:
	var n := dir.orthogonal()
	# Tulpanhattu: kumisuojus n. 24 x 32 px ja pää 20 px (V-154: oli 14 x 18 px, liian pieni tartuttavaksi).
	var poly := PackedVector2Array([p + n * 12.0, p + n * 11.0 - dir * 32.0, p - n * 9.0 - dir * 32.0, p - n * 12.0])
	_root.draw_colored_polygon(poly, Color(0.55, 0.07, 0.05))
	_root.draw_colored_polygon(PackedVector2Array([p + n * 4.0 - dir * 4.0, p + n * 4.0 - dir * 28.0, p + n * 8.0 - dir * 28.0, p + n * 8.5 - dir * 4.0]),
		Color(0.8, 0.22, 0.16))  # kiilto yläreunassa
	_root.draw_polyline(poly + PackedVector2Array([poly[0]]), INK, 2.5)
	_root.draw_circle(p, 10.0, INK)
	_root.draw_circle(p, 8.0, Color(0.7, 0.1, 0.07))
	_root.draw_circle(p - Vector2(2.5, 2.5), 2.5, Color(0.95, 0.5, 0.42))


func _draw_side(font: Font) -> void:
	var s := _side
	_box(s.grow(12.0), Color(0.1, 0.09, 0.08), 18, Color(0, 0, 0, 0.5), 16)
	# Tallin betonilattia: pilkut ja öljytahra.
	_box(s, Color(0.5, 0.5, 0.48), 10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 120:
		_root.draw_circle(s.position + Vector2(rng.randf() * s.size.x, rng.randf() * s.size.y), rng.randf_range(1.0, 2.5),
			Color(0.38, 0.38, 0.36, 0.6))
	_ellipse(s.position + Vector2(190, 420), Vector2(50, 20), Color(0.15, 0.13, 0.12, 0.6))
	_ellipse(s.position + Vector2(180, 416), Vector2(22, 7), Color(0.4, 0.35, 0.5, 0.35))
	# Vaiheet ja virheet.
	_box(Rect2(s.position + Vector2(8, 8), Vector2(s.size.x - 16, 92)), Color(0.08, 0.08, 0.09, 0.85), 10)
	var names := ["Akku", "Johdot", "Hihna"]
	for i in 3:
		var chip := Rect2(s.position + Vector2(16 + i * 78, 16), Vector2(72, 32))
		var col := Color(0.25, 0.6, 0.3) if i < vaihe else (Color(0.85, 0.6, 0.2) if i == vaihe else Color(0.3, 0.3, 0.32))
		_box(chip, col, 8)
		_root.draw_string(font, chip.position + Vector2(0, 22), names[i], HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 17, Color.WHITE)
	_root.draw_string(font, s.position + Vector2(18, 84), "Virheet", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.95, 0.9, 0.8))
	for i in MAX_ERR:
		var c := s.position + Vector2(140 + i * 32, 77)
		_root.draw_circle(c, 11.0, INK)
		_root.draw_circle(c, 9.0, Color(0.9, 0.2, 0.15) if i < virheet else Color(0.3, 0.3, 0.32))
	match mini(vaihe, 2):
		0:
			_side_title(font, "Lattia")
			if _new_where == "floor":
				_battery(_floor_new(), false)
				_root.draw_string(font, _floor_new().position + Vector2(0, -12), "Uusi akku", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, INK)
			if _old_where == "floor":
				_battery(_floor_old(), true)
			elif _akku <= 2:
				var fo := _floor_old()
				for k in 16:  # katkoviivareunus vanhan akun paikalle
					var a := k * TAU / 16.0
					_root.draw_arc(fo.get_center(), 56.0, a, a + 0.22, 4, Color(1, 1, 1, 0.6), 2.5)
				_root.draw_string(font, fo.position + Vector2(0, 56), "Vanha tähän", HORIZONTAL_ALIGNMENT_CENTER, 120, 17, INK)
		1:
			_side_title(font, "Jakajan kansi")
			_draw_big_cap(font, s.position + Vector2(130, 268))
		2:
			_side_title(font, "Hihnan kireys")
			_draw_gauge(font, s.position + Vector2(130, 300))


func _side_title(font: Font, t: String) -> void:
	_box(Rect2(_side.position + Vector2(8, 110), Vector2(_side.size.x - 16, 36)), Color(0.95, 0.9, 0.75), 8)
	_root.draw_string(font, _side.position + Vector2(8, 136), t, HORIZONTAL_ALIGNMENT_CENTER, _side.size.x - 16, 21, INK)


## Jakajan kansi suurennettuna: ykkösnapa merkitty, pyörimissuunta ja sytytysjärjestys.
func _draw_big_cap(font: Font, c: Vector2) -> void:
	_root.draw_circle(c + Vector2(5, 7), 82.0, Color(0, 0, 0, 0.35))
	_root.draw_circle(c, 82.0, INK)
	_root.draw_circle(c, 78.0, Color(0.32, 0.16, 0.1))
	_root.draw_circle(c - Vector2(10, 10), 56.0, Color(0.4, 0.21, 0.13))
	_root.draw_arc(c, 71.0, PI * 1.1, PI * 1.45, 12, Color(1, 1, 1, 0.2), 4.0)
	# Pyörimissuunnan nuoli myötäpäivään.
	_root.draw_arc(c, 32.0, -PI * 0.4, PI * 0.9, 20, Color(0.95, 0.85, 0.6), 4.0)
	var tip := c + Vector2.from_angle(PI * 0.9) * 32.0
	_root.draw_colored_polygon(PackedVector2Array([tip + Vector2(10, -2), tip + Vector2(-8, -8), tip + Vector2(-2, 10)]), Color(0.95, 0.85, 0.6))
	_root.draw_circle(c, 12.0, INK)
	_root.draw_circle(c, 9.0, Color(0.7, 0.7, 0.72))
	for k in 4:
		var t := c + Vector2.from_angle(-PI / 2.0 + k * PI / 2.0) * 54.0
		var col := Color(0.3, 0.75, 0.35) if _wire[k] > 0 else (Color(1.0, 0.85, 0.35) if _drag_tower == k else Color(0.7, 0.7, 0.72))
		_root.draw_circle(t, 17.0, INK)
		_root.draw_circle(t, 14.0, col)
		if _wire[k] > 0:
			_root.draw_string(font, t + Vector2(-14, 7), str(_wire[k]), HORIZONTAL_ALIGNMENT_CENTER, 28, 20, INK)
	var one := c + Vector2(-52, -76)  # ykkösen merkki kannen reunassa ykkösnavan vieressä
	_root.draw_circle(one, 16.0, Color.WHITE)
	_root.draw_circle(one, 16.0, INK, false, 2.0)
	_root.draw_string(font, one + Vector2(-14, 10), "1", HORIZONTAL_ALIGNMENT_CENTER, 28, 26, INK)
	_box(Rect2(c + Vector2(-80, 98), Vector2(160, 40)), Color(0.95, 0.9, 0.75), 8)
	_root.draw_string(font, c + Vector2(-80, 127), "1 - 3 - 4 - 2", HORIZONTAL_ALIGNMENT_CENTER, 160, 26, INK)


## Kireysmittari: punainen löysä ja kireä pää, vihreä alue keskellä, osoitin kireyden mukaan.
func _draw_gauge(font: Font, c: Vector2) -> void:
	var r := 96.0
	var a0 := PI * 0.8
	var span := PI * 1.4
	_root.draw_circle(c + Vector2(4, 6), r + 8.0, Color(0, 0, 0, 0.35))
	_root.draw_circle(c, r + 8.0, INK)
	_root.draw_circle(c, r + 5.0, Color(0.55, 0.56, 0.58))
	_root.draw_circle(c, r, Color(0.96, 0.94, 0.88))
	_root.draw_arc(c, r - 14.0, a0, a0 + span * GREEN_LO, 24, Color(0.9, 0.35, 0.25), 14.0)
	_root.draw_arc(c, r - 14.0, a0 + span * GREEN_LO, a0 + span * GREEN_HI, 12, Color(0.25, 0.75, 0.3), 14.0)
	_root.draw_arc(c, r - 14.0, a0 + span * GREEN_HI, a0 + span, 16, Color(0.9, 0.35, 0.25), 14.0)
	for k in 11:
		var a := a0 + span * k / 10.0
		_root.draw_line(c + Vector2.from_angle(a) * (r - 4.0), c + Vector2.from_angle(a) * (r - 24.0), INK, 2.0)
	_root.draw_string(font, c + Vector2(-90, 40), "löysä", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	_root.draw_string(font, c + Vector2(40, 40), "kireä", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK)
	var na := a0 + span * _tension
	_root.draw_line(c + Vector2(2, 3), c + Vector2(2, 3) + Vector2.from_angle(na) * (r - 18.0), Color(0, 0, 0, 0.3), 5.0)
	_root.draw_line(c, c + Vector2.from_angle(na) * (r - 18.0), Color(0.75, 0.1, 0.08), 4.0)
	_root.draw_circle(c, 9.0, INK)
	_root.draw_circle(c - Vector2(2, 2), 3.0, Color(1, 1, 1, 0.5))
	_root.draw_string(font, c + Vector2(-60, 76), "%d %%" % roundi(_tension * 100.0), HORIZONTAL_ALIGNMENT_CENTER, 120, 22, INK)


func _draw_talk(font: Font) -> void:
	if _line == "":
		return
	_box(_talk, Color(0.08, 0.07, 0.06, 0.92), 12, Color(0, 0, 0, 0.4), 8)
	_root.draw_rect(_talk, Color(1, 1, 1, 0.15), false, 1.5)
	var col: Color = NAMES.get(_speaker, Color.WHITE)
	var nw := font.get_string_size(_speaker + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var y := _talk.position.y + _talk.size.y / 2.0 + 9.0
	_root.draw_string_outline(font, Vector2(_talk.position.x + 22, y), _speaker + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, 5, INK)
	_root.draw_string(font, Vector2(_talk.position.x + 22, y), _speaker + ":", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
	_root.draw_string(font, Vector2(_talk.position.x + 34 + nw, y), _line, HORIZONTAL_ALIGNMENT_LEFT,
		_talk.size.x - nw - 56, 22, Color(0.96, 0.94, 0.9))


func _draw_fx() -> void:
	for f in _fx:
		var k: float = f.life / f.max
		match f.kind:
			"spark":
				_root.draw_line(f.p, f.p - (f.v as Vector2) * 0.03, Color(1, 0.95, 0.6, 1.0 - k), 3.0)
			"flash":
				_root.draw_circle(f.p, f.r * (0.6 + k), Color(1, 1, 0.85, 0.8 * (1.0 - k)))
			"smoke":
				var r: float = f.r * (1.0 + k * 1.8)
				_root.draw_circle(f.p, r, Color(f.col.r, f.col.g, f.col.b, 0.55 * (1.0 - k)))
				_root.draw_circle(f.p - Vector2(r * 0.3, r * 0.3), r * 0.5, Color(0.8, 0.8, 0.82, 0.3 * (1.0 - k)))
			"ring":
				_root.draw_arc(f.p, f.r * (1.0 + k), 0, TAU, 24, Color(f.col.r, f.col.g, f.col.b, 1.0 - k), 4.0)


## Botin kursori (testikuvissa näkyy, mihin peli osoittaa).
func _cursor(p: Vector2) -> void:
	var poly := PackedVector2Array([p, p + Vector2(0, 26), p + Vector2(7, 20), p + Vector2(12, 31), p + Vector2(17, 29),
		p + Vector2(12, 18), p + Vector2(20, 18)])
	_root.draw_colored_polygon(poly, Color.WHITE)
	_root.draw_polyline(poly + PackedVector2Array([p]), INK, 2.0)


# --- Apurit --------------------------------------------------------------------

func _bez(a: Vector2, b: Vector2, sag: float) -> PackedVector2Array:
	var ctl := (a + b) / 2.0 + Vector2(0, sag)
	var pts := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		pts.append(a.lerp(ctl, t).lerp(ctl.lerp(b, t), t))
	return pts


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := i * TAU / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	_root.draw_colored_polygon(pts, col)


func _outline_ellipse(c: Vector2, r: Vector2) -> void:
	var pts := PackedVector2Array()
	for i in 29:
		var a := i * TAU / 28.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	_root.draw_polyline(pts, INK, 2.0)


func _box(r: Rect2, col: Color, radius: int, shadow := Color(0, 0, 0, 0), shadow_size := 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.shadow_color = shadow
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2(4, 6)
	sb.anti_aliasing = true
	_root.draw_style_box(sb, r)
