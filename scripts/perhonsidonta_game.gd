extends CanvasLayer
## Perhonsidonta Linnanvirran rannalla (#109 idea 3): perhokalastajien pöydällä sidontapuristin lähikuvassa (puhdas 2D:
## pöydän pinta ja laite, ei hahmoja). Ensin valitaan koukku, lanka ja sulka, sitten sidotaan:
##   "valinta" – W/S rivi, A/D vaihtoehto, E sitomaan. Sulka ratkaisee perhon tyypin: kukon niskasulka = kuivaperho
##               (harjus nousee pintaan), riikinkukon kehrä = nymfi (taimen pohjassa), marabou = streameri (iso taimen).
##               Koukun pitää sopia tyyppiin (#14 kuiva, #10 nymfi, #6 streameri), muuten perho on kömpelö.
##   "pohja"   – lankarulla kiertää vartta: E, kun rulla on ylhäällä (vihreä kaari). WRAPS kierrosta; ohi = löysä kierros.
##   "sulka"   – sulka liukuu vartta pitkin: E, kun tyvi on merkin kohdalla (sidontakohta silmän takana).
##   "kierto"  – pidä E: sulkaa kierretään, kireys nousee; päästä vihreällä. Liian kireä katkaisee kuidut, löysä jää harsoksi.
##   "solmu"   – viimeistelysolmu ja lakkatippa itsestään, sitten valmis perho lähikuvassa.
## Humalassa (drunk) rulla ja sulka heiluvat. F / Esc keskeyttää.
## finished(ok: bool, fly: Dictionary {"type", "name", "quality", "hook", "thread", "feather"}).

signal finished(ok: bool, fly: Dictionary)

const HOOKS := [
	{"id": "kuiva", "name": "#14 kevyt kuivaperhokoukku", "len": 220.0, "gap": 44.0, "wire": 3.0},
	{"id": "nymfi", "name": "#10 painava nymfikoukku", "len": 260.0, "gap": 56.0, "wire": 4.5},
	{"id": "streameri", "name": "#6 pitkävartinen streamerikoukku", "len": 340.0, "gap": 62.0, "wire": 5.0},
]
const THREADS := [
	{"id": "musta", "name": "musta", "col": Color(0.1, 0.1, 0.1)},
	{"id": "oliivi", "name": "oliivi", "col": Color(0.4, 0.42, 0.18)},
	{"id": "punainen", "name": "punainen", "col": Color(0.72, 0.12, 0.1)},
]
const FEATHERS := [
	{"id": "kuiva", "name": "kukon niskasulka (harmaa)", "col": Color(0.62, 0.6, 0.56), "tip": Color(0.8, 0.78, 0.72)},
	{"id": "nymfi", "name": "riikinkukon kehrä", "col": Color(0.12, 0.32, 0.24), "tip": Color(0.55, 0.45, 0.15)},
	{"id": "streameri", "name": "marabou (musta)", "col": Color(0.08, 0.08, 0.1), "tip": Color(0.25, 0.25, 0.3)},
]
const TYPE_NAMES := {"kuiva": "kuivaperho", "nymfi": "nymfi", "streameri": "streameri"}
const WRAPS := 5
const TOP_WIN := 0.55  # vihreän kaaren leveys (rad) rullan ylälaidassa
const TIE_TOL := 14.0  # sulan tyven sallittu etäisyys merkistä (px)
const WIND_OK := Vector2(0.62, 0.86)
const ZOOM := 1.7  # puristin ja koukku suurennettuina varren keskikohdan ympäri (koukku n. 40 % ruudun leveydestä)

var drunk := 0.0
var bot := false  # testi: syöte ohjelmasta (press(), hold), ei näppäimiä

var _root: Control
var _info: Label
var _keys: Control
var _say: Label
var _say_t := 0.0
var _font: Font
var _phase := "valinta"
var _row := 0
var _sel := [0, 0, 0]
var _t := 0.0
var _done := false
var _ang := 0.0  # lankarullan kulma (0 = ylhäällä)
var _wraps_ok := 0
var _wraps_bad := 0
var _feather_x := 0.0  # sulan tyven paikka varressa (0 = silmä, + = kohti mutkaa)
var _feather_v := 1.0
var _tie_err := -1.0
var _tension := 0.0
var _wind := -1.0  # päästetty kireys
var _knot_t := 0.0
var _shake := 0.0
var _flash := 0.0
var _flash_col := Color.WHITE
var _bits: Array = []  # [pos, vel, life, col]
var _hold := false  # bot: E pohjassa
var _press := false  # bot: E painettu tässä ruudussa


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
	_info.offset_top = 22
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_info)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_say = Label.new()
	_say.add_theme_font_size_override("font_size", 26)
	_say.add_theme_color_override("font_outline_color", Color.BLACK)
	_say.add_theme_constant_override("outline_size", 10)
	_say.anchor_right = 1.0
	_say.offset_top = 66
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_say)
	_comment("Harjus nousee illalla pintaan, taimen vaanii virran pohjassa. Valitse tarpeet.", 4.0)


## Testin syöte: yksi painallus tai E pohjassa.
func press() -> void:
	_press = true


func set_hold(on: bool) -> void:
	_hold = on


func phase() -> String:
	return _phase


func select(row: int, idx: int) -> void:
	_sel[row] = idx


func _comment(t: String, secs := 2.2) -> void:
	_say.text = t
	_say_t = secs


func _hook() -> Dictionary:
	return HOOKS[_sel[0]]


func _thread() -> Dictionary:
	return THREADS[_sel[1]]


func _feather() -> Dictionary:
	return FEATHERS[_sel[2]]


func _just() -> bool:
	return _press or (not bot and Input.is_action_just_pressed("interact"))


func _held() -> bool:
	return _hold or (not bot and Input.is_action_pressed("interact"))


func _process(delta: float) -> void:
	# Testi (bot) etenee kiinteällä askeleella: hitaalla ohjelmistopiirrolla (n. 1 ruutu/s) rulla ja sulka
	# hyppäisivät ajoitusikkunoiden yli, ja testin painallus osuisi sattumaan (V-177).
	if bot:
		delta = 1.0 / 60.0
	_root.queue_redraw()
	_t += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_shake = maxf(0.0, _shake - delta * 3.0)
	_say_t -= delta
	if _say_t <= 0.0:
		_say.text = ""
	for b in _bits:
		b[0] += b[1] * delta
		b[1].y += 300.0 * delta
		b[2] -= delta
	_bits = _bits.filter(func(b: Array) -> bool: return b[2] > 0.0)
	if _done:
		_press = false
		return
	if not bot and (Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE)):
		_finish(false)
		return
	match _phase:
		"valinta":
			_choose()
		"pohja":
			_wrap_step(delta)
		"sulka":
			_tie_step(delta)
		"kierto":
			_wind_step(delta)
		"solmu":
			_knot_t += delta
			if _knot_t > 1.6 and _knot_t - delta <= 1.6:
				Sfx.play("pickup", -8.0, 1.4)
				_comment("Viimeistelysolmu ja lakkatippa. Valmis!", 2.5)
			if _knot_t > 3.4:
				_phase = "valmis"
				_knot_t = 0.0
		"valmis":
			_knot_t += delta
			_info.text = "%s: %s" % [_fly_name(), _stars(_quality())]
			_keys.set_text("%s rannalle heittämään" % Settings.cap("interact"))
			if _knot_t > 0.6 and (_just() or (bot and _knot_t > 1.2)):
				_finish(true)
	_press = false


func _choose() -> void:
	_info.text = "Sido perho: koukku, lanka ja sulka"
	_keys.set_text("%s rivi   %s vaihtoehto   %s sitomaan   %s lopeta" % [Settings.pair("forward", "back"),
		Settings.pair("left", "right"), Settings.cap("interact"), Settings.cap("mount")])
	if not bot:
		if Input.is_action_just_pressed("forward"):
			_row = (_row + 2) % 3
			Sfx.play("step_wood", -12.0, 1.4)
		if Input.is_action_just_pressed("back"):
			_row = (_row + 1) % 3
			Sfx.play("step_wood", -12.0, 1.4)
		if Input.is_action_just_pressed("left"):
			_sel[_row] = (_sel[_row] + 2) % 3
			Sfx.play("step_wood", -12.0, 1.6)
		if Input.is_action_just_pressed("right"):
			_sel[_row] = (_sel[_row] + 1) % 3
			Sfx.play("step_wood", -12.0, 1.6)
	if _just():
		_phase = "pohja"
		_ang = PI
		Sfx.play("cloth", -8.0, 1.3)
		if _hook().id != _feather().id:
			_comment("Hmm. %s ja %s eivät oikein sovi yhteen. Sido silti." % [_hook().name.split(" ")[0], _feather().name.split(" (")[0]], 3.0)
		else:
			_comment("Koukku puristimeen. Lanka varteen: %s, kun rulla on ylhäällä." % Settings.action_key("interact"), 3.0)


## Lankarulla kiertää vartta tasaisesti (humalassa nykien). Vihreä kaari ylhäällä.
func _wrap_step(delta: float) -> void:
	_info.text = "Pohjalanka: kierroksia %d / %d" % [_wraps_ok + _wraps_bad, WRAPS]
	_keys.set_text("%s kun rulla on vihreällä   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
	var spd := 2.6 + sin(_t * 3.1) * drunk * 1.6
	_ang = fmod(_ang + spd * delta, TAU)
	if _just():
		var off := absf(wrapf(_ang, -PI, PI))
		var at := _wrap_pos(_wraps_ok + _wraps_bad)
		if off < TOP_WIN / 2.0:
			_wraps_ok += 1
			Sfx.play("cloth", -10.0, 1.6)
			_fx(at, _thread().col, 6)
		else:
			_wraps_bad += 1
			_shake = 0.6
			Sfx.play("rattle", -12.0, 1.5)
			_comment(["Löysä kierros!", "Lanka lipsahti.", "Ohi, kierros jää löysäksi."].pick_random(), 1.3)
		if _wraps_ok + _wraps_bad >= WRAPS:
			_phase = "sulka"
			_feather_x = -40.0
			_feather_v = 1.0
			_comment("Sulka varteen. %s, kun tyvi on merkin kohdalla." % Settings.action_key("interact"), 3.0)


## Sulan tyvi liukuu edestakaisin vartta pitkin; merkki on varren etuosassa silmän takana.
func _tie_step(delta: float) -> void:
	_info.text = "Sulka varteen sidontakohtaan"
	_keys.set_text("%s kun tyvi on merkin kohdalla   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
	var lenv: float = _hook().len
	_feather_x += _feather_v * (110.0 + drunk * 60.0 * sin(_t * 4.0)) * delta
	if _feather_x > lenv * 0.75:
		_feather_v = -1.0
	elif _feather_x < -40.0:
		_feather_v = 1.0
	if _just():
		_tie_err = absf(_feather_x - _tie_mark())
		if _tie_err <= TIE_TOL:
			Sfx.play("cloth", -8.0, 1.2)
			_comment("Tiukasti kiinni oikeassa kohdassa.", 2.0)
			_flash = 0.6
			_flash_col = Color(0.4, 1.0, 0.5)
		else:
			Sfx.play("rattle", -12.0, 1.2)
			_comment("Vähän sivussa. Perho jää vinoon." if _tie_err < 45.0 else "Reilusti sivussa! Perhosta tulee kumma.", 2.2)
			_shake = 0.5
		_feather_x = _tie_mark() + clampf(_feather_x - _tie_mark(), -45.0, 45.0)
		_phase = "kierto"
		_tension = 0.0
		_comment("Kierrä sulka: pidä %s ja päästä, kun kireys on vihreällä." % Settings.action_key("interact"), 3.0)


func _wind_step(delta: float) -> void:
	_info.text = "Sulan kierto"
	_keys.set_text("%s pidä: kierrä, päästä vihreällä   %s lopeta" % [Settings.cap("interact"), Settings.cap("mount")])
	if _held():
		_tension = minf(_tension + delta * (0.42 + drunk * 0.25 * sin(_t * 6.0)), 1.05)
		_ang = fmod(_ang + 5.0 * delta, TAU)
		if fmod(_t, 0.18) < delta:
			Sfx.play("cloth", -16.0, 2.0)
		if _tension >= 1.0:
			_release_wind()
	elif _tension > 0.02:
		_release_wind()


func _release_wind() -> void:
	_wind = _tension
	var c := _hook_c()
	if _wind > WIND_OK.y:
		Sfx.play("rattle_hard", -8.0, 1.6)
		_shake = 1.0
		_fx(c + Vector2(-_tie_mark(), -20), _feather().col, 14)
		_comment("Liian kireällä: kuituja katkesi. Perho on harva.", 2.6)
	elif _wind < WIND_OK.x:
		_comment("Liian löysä kierto: sulka harottaa.", 2.4)
	else:
		Sfx.play("win_small", -12.0, 1.4)
		_flash = 0.8
		_flash_col = Color(0.4, 1.0, 0.5)
		_comment("Kaunis kierto!", 2.0)
	_phase = "solmu"
	_knot_t = 0.0


func _fx(at: Vector2, col: Color, n: int) -> void:
	for i in n:
		_bits.append([at, Vector2(randf_range(-120, 120), randf_range(-200, -40)), randf_range(0.4, 0.9), col])


func _tie_mark() -> float:
	return 34.0


func _quality() -> float:
	var q := 1.0
	if _hook().id != _feather().id:
		q -= 0.35
	q -= _wraps_bad * 0.07
	if _tie_err > TIE_TOL:
		q -= 0.12 if _tie_err < 45.0 else 0.25
	if _wind >= 0.0 and (_wind < WIND_OK.x or _wind > WIND_OK.y):
		q -= 0.2
	return clampf(q, 0.15, 1.0)


func _stars(q: float) -> String:
	var n := clampi(roundi(q * 5.0), 1, 5)
	return "★".repeat(n) + "☆".repeat(5 - n)


func _fly_name() -> String:
	var t: String = _feather().id
	var col: String = _thread().name
	match t:
		"kuiva":
			return "%s harmaa kuivaperho" % col.capitalize()
		"nymfi":
			return "Riikinkukkonymfi (%s lanka)" % col
	return "Musta marabou-streameri (%s lanka)" % col


func _finish(ok: bool) -> void:
	if _done:
		return
	_done = true
	var fly := {"type": _feather().id, "name": _fly_name(), "quality": _quality(), "hook": _hook().id,
		"thread": _thread().id, "feather": _feather().id}
	finished.emit(ok, fly)
	queue_free()


# --- Piirto ------------------------------------------------------------------------------------------------------

## Koukun silmän paikka ruudulla: varsi kulkee silmästä (oikealla) vasemmalle mutkaan, joka on puristimen leuoissa.
func _hook_c() -> Vector2:
	var sz := _root.size
	return Vector2(sz.x * 0.5 + _hook().len * 0.5, sz.y * 0.44)


func _wrap_pos(i: int) -> Vector2:
	var c := _hook_c()
	return c + Vector2(-20.0 - i * (_hook().len - 50.0) / float(WRAPS), 0)


func _draw_root() -> void:
	var r := _root
	var sz := r.size
	_draw_table(sz)
	var c := _hook_c()
	if _shake > 0.0:
		c += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0 * _shake
	_draw_tray(Vector2(sz.x * 0.04, sz.y * 0.17))
	# Puristin, koukku ja sidonta suurennettuina varren keskikohdan ympäri (piirto ruudun koordinaateissa ennen suurennusta).
	var piv := _hook_c() + Vector2(-float(_hook().len) * 0.5, 20.0)
	r.draw_set_transform(piv - piv * ZOOM + Vector2(0, -20), 0.0, Vector2(ZOOM, ZOOM))
	_draw_vise(c)
	_draw_hook(c)
	if _phase != "valinta":
		_draw_wraps(c)
	if _phase in ["sulka", "kierto", "solmu", "valmis"]:
		_draw_feather(c)
	if _phase in ["solmu", "valmis"]:
		_draw_head(c)
	if _phase in ["pohja", "sulka", "kierto"]:
		_draw_bobbin(c)
	if _phase == "sulka":
		var m := c + Vector2(-_tie_mark(), -30)
		r.draw_colored_polygon(PackedVector2Array([m + Vector2(-7, -11), m + Vector2(7, -11), m]), Color(0.3, 1.0, 0.4, 0.9))
	for b in _bits:
		var a: float = clampf(b[2] / 0.5, 0.0, 1.0)
		var bc: Color = b[3]
		r.draw_line(b[0], (b[0] as Vector2) + (b[1] as Vector2).normalized() * 6.0, Color(bc.r, bc.g, bc.b, a), 2.0)
	r.draw_set_transform(Vector2.ZERO)
	if _phase == "pohja":
		_draw_wrap_gauge(Vector2(sz.x * 0.84, sz.y * 0.3))
	elif _phase == "kierto":
		_draw_tension(Vector2(sz.x * 0.84, sz.y * 0.18))
	if _phase == "valinta":
		_draw_menu(Vector2(sz.x * 0.5 - 330, sz.y * 0.62))
	if _phase == "valmis":
		_draw_card(c)
	if _flash > 0.0:
		r.draw_rect(Rect2(Vector2.ZERO, sz), Color(_flash_col.r, _flash_col.g, _flash_col.b, 0.14 * _flash))


## Pöytä: vaalea koivuvaneri syineen kesäillan valossa, etureunassa tummempi reuna ja varjo.
func _draw_table(sz: Vector2) -> void:
	var r := _root
	r.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.74, 0.6, 0.42))
	var rng := RandomNumberGenerator.new()
	rng.seed = 109
	for i in 60:
		var y := rng.randf_range(0, sz.y)
		var amp := rng.randf_range(2.0, 8.0)
		var col := Color(0.6, 0.46, 0.3, rng.randf_range(0.2, 0.5)) if i % 3 else Color(0.85, 0.72, 0.52, 0.35)
		var pts := PackedVector2Array()
		for k in 33:
			var x := k * sz.x / 32.0
			pts.append(Vector2(x, y + sin(x * 0.009 + i) * amp + sin(x * 0.031 + i * 2.0) * amp * 0.3))
		r.draw_polyline(pts, col, rng.randf_range(1.0, 2.2))
	r.draw_rect(Rect2(0, sz.y - 46, sz.x, 46), Color(0.5, 0.36, 0.22))
	r.draw_rect(Rect2(0, sz.y - 46, sz.x, 4), Color(0.85, 0.7, 0.5))
	# Ilta-auringon lämmin valo vasemmalta ylhäältä, reunat tummuvat.
	for k in 10:
		r.draw_circle(Vector2(sz.x * 0.35, sz.y * 0.2), sz.x * (0.7 - k * 0.05), Color(1.0, 0.88, 0.6, 0.025))
	for k in 8:
		var m := 6.0 + k * 12.0
		r.draw_rect(Rect2(Vector2(-m, -m), sz + Vector2(m, m) * 2.0), Color(0, 0, 0, 0.05), false, 24.0)


## Tarvikelaatikko: puinen laatikko, jossa sulkia, lankarullia ja sakset.
func _draw_tray(p: Vector2) -> void:
	var r := _root
	r.draw_rect(Rect2(p + Vector2(6, 8), Vector2(230, 120)), Color(0, 0, 0, 0.25))
	r.draw_rect(Rect2(p, Vector2(230, 120)), Color(0.45, 0.3, 0.17))
	r.draw_rect(Rect2(p + Vector2(8, 8), Vector2(214, 104)), Color(0.32, 0.2, 0.1))
	r.draw_line(p + Vector2(115, 8), p + Vector2(115, 112), Color(0.45, 0.3, 0.17), 6.0)
	for i in 3:
		var f: Dictionary = FEATHERS[i]
		var q := p + Vector2(22 + i * 30, 98)
		_feather_shape(q, q + Vector2(8 + i * 6, -78), f.col, f.tip, 0.7)
	for i in 3:
		var tc: Color = THREADS[i].col
		var q := p + Vector2(140 + (i % 2) * 40, 32 + i * 28)
		r.draw_rect(Rect2(q + Vector2(-14, -10), Vector2(28, 20)), tc)
		r.draw_rect(Rect2(q + Vector2(-14, -10), Vector2(28, 4)), tc.lightened(0.35))
		r.draw_rect(Rect2(q + Vector2(-17, -12), Vector2(4, 24)), Color(0.85, 0.82, 0.75))
		r.draw_rect(Rect2(q + Vector2(13, -12), Vector2(4, 24)), Color(0.85, 0.82, 0.75))
	# Sakset laatikon vieressä.
	var s := p + Vector2(270, 60)
	r.draw_circle(s, 13, Color(0.2, 0.2, 0.22))
	r.draw_circle(s, 8, Color(0.74, 0.6, 0.42))
	r.draw_circle(s + Vector2(0, 30), 13, Color(0.2, 0.2, 0.22))
	r.draw_circle(s + Vector2(0, 30), 8, Color(0.74, 0.6, 0.42))
	r.draw_line(s + Vector2(10, 4), s + Vector2(80, 26), Color(0.75, 0.77, 0.8), 4.0)
	r.draw_line(s + Vector2(10, 26), s + Vector2(80, 8), Color(0.65, 0.67, 0.7), 4.0)
	r.draw_line(s + Vector2(12, 4), s + Vector2(78, 24), Color(1, 1, 1, 0.6), 1.0)


## Sidontapuristin: pöydän reunaan ruuvattu tanko ja kartiomaiset teräsleuat, joissa koukun mutka.
func _draw_vise(c: Vector2) -> void:
	var r := _root
	var sz := r.size
	var jaw := c + Vector2(-_hook().len - 10.0, 30.0)
	var steel := Color(0.55, 0.57, 0.6)
	# Tanko pöydän reunasta.
	var base := Vector2(jaw.x - 40, sz.y - 46)
	r.draw_rect(Rect2(base + Vector2(-50, 0), Vector2(100, 46)), Color(0.18, 0.18, 0.2))
	r.draw_rect(Rect2(base + Vector2(-50, 0), Vector2(100, 5)), Color(0.4, 0.4, 0.44))
	r.draw_rect(Rect2(Vector2(base.x - 10, jaw.y + 40), Vector2(20, base.y - jaw.y - 40)), steel.darkened(0.15))
	r.draw_rect(Rect2(Vector2(base.x - 10, jaw.y + 40), Vector2(5, base.y - jaw.y - 40)), steel.lightened(0.3))
	# Varsi tangosta leukoihin.
	r.draw_line(Vector2(base.x, jaw.y + 46), jaw + Vector2(-60, 30), steel.darkened(0.2), 18.0)
	r.draw_line(Vector2(base.x, jaw.y + 40), jaw + Vector2(-60, 24), steel.lightened(0.2), 4.0)
	# Leuat: kartio kohti koukkua.
	var j := PackedVector2Array([jaw + Vector2(-70, 8), jaw + Vector2(10, -6), jaw + Vector2(14, 8), jaw + Vector2(-70, 44)])
	r.draw_colored_polygon(j, steel)
	r.draw_colored_polygon(PackedVector2Array([jaw + Vector2(-70, 8), jaw + Vector2(10, -6), jaw + Vector2(10, 0), jaw + Vector2(-70, 18)]), steel.lightened(0.35))
	r.draw_polyline(PackedVector2Array([j[0], j[1], j[2], j[3], j[0]]), Color(0.15, 0.15, 0.17), 2.0)
	r.draw_line(jaw + Vector2(-70, 26), jaw + Vector2(12, 2), Color(0.15, 0.15, 0.17), 1.5)  # leukojen rako
	# Kiristysvipu.
	r.draw_line(jaw + Vector2(-60, 26), jaw + Vector2(-110, -30), Color(0.2, 0.2, 0.22), 7.0)
	r.draw_circle(jaw + Vector2(-110, -30), 9, Color(0.75, 0.1, 0.1))
	r.draw_circle(jaw + Vector2(-112, -33), 3, Color(1, 0.6, 0.6))


## Koukku: varsi silmästä mutkaan, mutka puristimen leukoihin, kärki väkäsineen ylös.
func _draw_hook(c: Vector2) -> void:
	var r := _root
	var h := _hook()
	var lenv: float = h.len
	var gap: float = h.gap
	var w: float = h.wire
	var col := Color(0.2, 0.2, 0.24)
	var shine := Color(0.75, 0.78, 0.85)
	var bend := c + Vector2(-lenv, 0)
	var pts := PackedVector2Array([c, bend])
	for k in 10:
		var a := -PI / 2.0 - k * PI / 9.0
		pts.append(bend + Vector2(0, gap * 0.5) + Vector2(cos(a), sin(a)) * gap * 0.5)
	pts.append(bend + Vector2(lenv * 0.28, gap - 6.0))
	var tip := bend + Vector2(lenv * 0.33, gap - 18.0)
	pts.append(tip)
	r.draw_polyline(pts, col, w + 1.0, true)
	r.draw_line(c + Vector2(-4, -w * 0.3), bend + Vector2(4, -w * 0.3), shine, 1.0)
	# Väkänen.
	r.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-12, 4), tip + Vector2(-6, 9)]), col)
	# Silmä.
	r.draw_arc(c + Vector2(7, 0), 7.0, 0, TAU, 14, col, w)
	r.draw_arc(c + Vector2(7, 0), 7.0, -2.2, -0.9, 6, shine, 1.0)


func _draw_wraps(c: Vector2) -> void:
	var r := _root
	var tc: Color = _thread().col
	var n := _wraps_ok + _wraps_bad
	var w: float = _hook().wire
	var x1 := c.x - 18.0
	var x0 := _wrap_pos(maxi(n - 1, 0)).x if n > 0 else x1
	if n > 0:
		r.draw_rect(Rect2(Vector2(x0 - 6, c.y - w - 3), Vector2(x1 - x0 + 6, w * 2 + 6)), tc)
		r.draw_rect(Rect2(Vector2(x0 - 6, c.y - w - 3), Vector2(x1 - x0 + 6, 2)), tc.lightened(0.4))
		var k := x0
		while k < x1:
			r.draw_line(Vector2(k, c.y - w - 3), Vector2(k + 4, c.y + w + 3), tc.darkened(0.35), 1.0)
			k += 4.0
	# Löysät kierrokset roikkuvina lenkkeinä.
	for i in _wraps_bad:
		var p := _wrap_pos(_wraps_ok + i) if i < n else _wrap_pos(0)
		r.draw_arc(p + Vector2(0, 8), 8.0, 0.2, PI - 0.2, 8, tc, 1.5)


## Lankarulla roikkuu langan varassa koukun alla ja kiertää vartta.
func _draw_bobbin(c: Vector2) -> void:
	var r := _root
	var tc: Color = _thread().col
	var n := _wraps_ok + _wraps_bad
	var at := _wrap_pos(mini(n, WRAPS - 1)) if _phase == "pohja" else c + Vector2(-_tie_mark() - 6, 0)
	var rad := 70.0
	var bp := at + Vector2(sin(_ang) * rad * 0.35, -cos(_ang) * rad) + Vector2(0, rad * 1.1)
	if _phase != "pohja":
		bp = at + Vector2(0, 110)
	r.draw_line(at, bp, tc, 1.5)
	var steel := Color(0.7, 0.72, 0.76)
	r.draw_line(bp, bp + Vector2(0, 40), steel, 4.0)
	r.draw_line(bp + Vector2(-1, 0), bp + Vector2(-1, 40), Color(1, 1, 1, 0.6), 1.0)
	r.draw_rect(Rect2(bp + Vector2(-16, 40), Vector2(32, 26)), tc)
	r.draw_rect(Rect2(bp + Vector2(-16, 40), Vector2(32, 5)), tc.lightened(0.4))
	r.draw_rect(Rect2(bp + Vector2(-20, 38), Vector2(40, 4)), steel)
	r.draw_rect(Rect2(bp + Vector2(-20, 64), Vector2(40, 4)), steel.darkened(0.2))
	r.draw_line(bp + Vector2(0, 68), bp + Vector2(0, 88), steel.darkened(0.1), 6.0)


## Rullan kehämittari: kehä, vihreä kaari ylhäällä ja rullan paikka pisteenä.
func _draw_wrap_gauge(p: Vector2) -> void:
	var r := _root
	r.draw_circle(p, 66, Color(0, 0, 0, 0.45))
	r.draw_arc(p, 50, 0, TAU, 40, Color(1, 1, 1, 0.35), 6.0)
	r.draw_arc(p, 50, -PI / 2.0 - TOP_WIN / 2.0, -PI / 2.0 + TOP_WIN / 2.0, 10, Color(0.3, 1.0, 0.4), 9.0)
	var dp := p + Vector2(sin(_ang), -cos(_ang)) * 50.0
	r.draw_circle(dp, 10, _thread().col.lightened(0.2))
	r.draw_arc(dp, 10, 0, TAU, 12, Color.WHITE, 2.0)
	r.draw_string(_font, p + Vector2(-60, 92), "lankarulla", HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color.WHITE)


func _draw_tension(p: Vector2) -> void:
	var r := _root
	var w := 200.0
	r.draw_rect(Rect2(p + Vector2(-w / 2 - 6, -6), Vector2(w + 12, 40)), Color(0, 0, 0, 0.5))
	r.draw_rect(Rect2(p + Vector2(-w / 2, 0), Vector2(w, 28)), Color(0.25, 0.25, 0.28))
	r.draw_rect(Rect2(p + Vector2(-w / 2 + w * WIND_OK.x, 0), Vector2(w * (WIND_OK.y - WIND_OK.x), 28)), Color(0.25, 0.7, 0.3))
	r.draw_rect(Rect2(p + Vector2(-w / 2, 0), Vector2(w * minf(_tension, 1.0), 28)), Color(1.0, 0.8, 0.25, 0.8))
	r.draw_string(_font, p + Vector2(-w / 2, 56), "kireys", HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color.WHITE)


## Sulka: tyvi sidottu varteen, kuidut kierron mukaan joko ojossa (kuiva), tiiviinä (nymfi) tai pitkänä (streameri).
func _draw_feather(c: Vector2) -> void:
	var f := _feather()
	var tie := c + Vector2(-_feather_x, 0)
	var wound := _phase in ["solmu", "valmis"]
	var t: String = f.id
	if not wound:
		var tip := tie + Vector2(-150, -70) if t != "streameri" else tie + Vector2(-260, -40)
		_feather_shape(tie, tip, f.col, f.tip, 1.0)
		if _phase == "kierto":
			# Kierretty osa: kauluksena tyven ympärillä kireyden mukaan.
			_collar(tie, f, _tension)
		return
	match t:
		"kuiva":
			_collar(tie, f, 1.0 if _wind >= WIND_OK.x and _wind <= WIND_OK.y else (0.5 if _wind > WIND_OK.y else 1.4))
			# Pyrstö: muutama kuitu taakse.
			for k in 7:
				_root.draw_line(c + Vector2(-float(_hook().len) + 6.0, 0), c + Vector2(-float(_hook().len) - 60.0, -8 + k * 2.5), f.tip, 1.2)
		"nymfi":
			var x0: float = c.x - float(_hook().len) + 20.0
			var x1 := tie.x
			for k in 9:
				var x := lerpf(x0, x1, k / 8.0)
				var rad := 10.0 + sin(k / 8.0 * PI) * 9.0
				_root.draw_circle(Vector2(x, c.y + 2), rad, f.col)
				_root.draw_arc(Vector2(x, c.y + 2), rad, PI * 1.1, PI * 1.9, 8, Color(0.3, 0.7, 0.45, 0.8), 2.0)
				_root.draw_arc(Vector2(x, c.y + 2), rad * 0.7, PI * 1.2, PI * 1.7, 6, f.tip, 1.0)
			_collar(tie, f, 0.5)
		_:
			# Streameri: pitkä marabou-siipi varren päälle ja taakse.
			var poly := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				poly.append(tie + Vector2(-u * 330, -10 - sin(u * PI) * 26 + sin(_t * 3.0 + u * 6.0) * 4 * u))
			for k in 13:
				var u := 1.0 - k / 12.0
				poly.append(tie + Vector2(-u * 330, 10 + sin(u * PI) * 8 + sin(_t * 3.0 + u * 6.0) * 4 * u))
			_root.draw_colored_polygon(poly, f.col)
			for k in 20:
				var u := k / 20.0
				_root.draw_line(tie + Vector2(-u * 300, -6), tie + Vector2(-u * 300 - 40, -14 + sin(k) * 8), f.tip, 1.0)
			_collar(tie, f, 0.6)


## Kierretty sulkakaulus: kuidut säteittäin varren ympäri. spread 0..1,4 (löysä harottaa).
func _collar(at: Vector2, f: Dictionary, spread: float) -> void:
	var n := 26
	for k in n:
		var a := -PI / 2.0 + (k / float(n - 1) - 0.5) * PI * 1.7
		var l := 26.0 + spread * 16.0 + sin(k * 7.3) * 5.0
		var dir := Vector2(cos(a) * 0.55, sin(a))
		var col: Color = f.col.lerp(f.tip, absf(sin(k * 2.1)) * 0.6)
		_root.draw_line(at + Vector2(sin(k * 3.7) * 4.0, 0), at + dir * l, col, 1.4)
	_root.draw_rect(Rect2(at + Vector2(-5, -6), Vector2(10, 12)), f.col.darkened(0.3))


## Yksittäinen sulka: ruoti tyvestä kärkeen ja kuidut molemmin puolin, tyvellä untuvaa.
func _feather_shape(a: Vector2, b: Vector2, col: Color, tip: Color, s: float) -> void:
	var r := _root
	var d := b - a
	var n := Vector2(-d.y, d.x).normalized()
	for k in 24:
		var u := k / 23.0
		var p := a + d * u
		var l := (12.0 + sin(u * PI) * 16.0) * s
		var cc := col.lerp(tip, u)
		r.draw_line(p, p + n * l + d.normalized() * l * 0.5, cc, 1.3 * s + 0.3)
		r.draw_line(p, p - n * l + d.normalized() * l * 0.5, cc.darkened(0.15), 1.3 * s + 0.3)
	r.draw_line(a, b, Color(0.9, 0.88, 0.8), 1.6 * s + 0.4)
	for k in 6:
		r.draw_line(a, a + Vector2(sin(k * 2.0) * 7, cos(k * 2.6) * 7) * s, Color(0.92, 0.9, 0.86, 0.6), 1.0)  # untuva


## Pää: lankakeko silmän takana ja lakkatippa (kiiltää).
func _draw_head(c: Vector2) -> void:
	var r := _root
	var tc: Color = _thread().col
	var grow := clampf(_knot_t / 1.6, 0.0, 1.0) if _phase == "solmu" else 1.0
	r.draw_circle(c + Vector2(-14, 0), 5.0 + grow * 6.0, tc)
	if _phase == "valmis" or _knot_t > 1.6:
		r.draw_circle(c + Vector2(-14, 0), 11.5, Color(1, 1, 1, 0.12))
		r.draw_circle(c + Vector2(-16, -4), 3.0, Color(1, 1, 1, 0.8))


func _draw_menu(p: Vector2) -> void:
	var r := _root
	var rows := [["Koukku", HOOKS], ["Lanka", THREADS], ["Sulka", FEATHERS]]
	r.draw_rect(Rect2(p + Vector2(-14, -14), Vector2(688, 168)), Color(0.98, 0.94, 0.84, 0.95))
	r.draw_rect(Rect2(p + Vector2(-14, -14), Vector2(688, 168)), Color(0.35, 0.25, 0.15), false, 3.0)
	for i in 3:
		var y := p.y + i * 48.0
		var on := i == _row
		if on:
			r.draw_rect(Rect2(Vector2(p.x - 6, y - 6), Vector2(672, 44)), Color(0.95, 0.8, 0.45, 0.8))
		var opts: Array = rows[i][1]
		var it: Dictionary = opts[_sel[i]]
		r.draw_string(_font, Vector2(p.x + 6, y + 26), rows[i][0], HORIZONTAL_ALIGNMENT_LEFT, 120, 24, Color(0.3, 0.2, 0.1))
		r.draw_string(_font, Vector2(p.x + 130, y + 26), "◀  %s  ▶" % it.name, HORIZONTAL_ALIGNMENT_LEFT, 520, 24, Color(0.1, 0.08, 0.05))
		if i == 1:
			r.draw_rect(Rect2(Vector2(p.x + 600, y + 4), Vector2(40, 26)), it.col)
	var t: String = TYPE_NAMES[_feather().id]
	var note := "Tulossa: %s%s" % [t, "" if _hook().id == _feather().id else " (koukku ei sovi sulalle)"]
	r.draw_string_outline(_font, p + Vector2(0, 182), note, HORIZONTAL_ALIGNMENT_LEFT, 660, 22, 6, Color(0, 0, 0, 0.85))
	r.draw_string(_font, p + Vector2(0, 182), note, HORIZONTAL_ALIGNMENT_LEFT, 660, 22, Color(1, 1, 1) if _hook().id == _feather().id else Color(1.0, 0.8, 0.5))


func _draw_card(c: Vector2) -> void:
	var r := _root
	var sz := r.size
	var p := Vector2(sz.x * 0.5 - 300, sz.y * 0.7)
	r.draw_rect(Rect2(p, Vector2(600, 96)), Color(0.98, 0.94, 0.84, 0.95))
	r.draw_rect(Rect2(p, Vector2(600, 96)), Color(0.35, 0.25, 0.15), false, 3.0)
	r.draw_string(_font, p + Vector2(0, 40), _fly_name(), HORIZONTAL_ALIGNMENT_CENTER, 600, 28, Color(0.15, 0.1, 0.05))
	r.draw_string(_font, p + Vector2(0, 80), _stars(_quality()), HORIZONTAL_ALIGNMENT_CENTER, 600, 30, Color(0.85, 0.55, 0.1))
