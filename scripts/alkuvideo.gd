extends CanvasLayer
## Alkuvideo: alkutilanne liikkuvana sarjakuvana, kun peli käynnistyy (ja "Uusi peli"). Peli latautuu taustalla
## (main.gd _ready rakentaa maailman vaiheittain), joten video on piirretty eikä 3D: maailma ei ole vielä valmis.
## Ruudut: Kajaani yöllä, peli ruudulla, vaimo näkee pelin, kassi rappukäytävään, puhelinkoppi (Santtu), taksi
## soratiellä, Paapelin piha ja nimiruutu. Kamera liukuu ruudun yli (zoom ja kohde), ruutujen välissä häivytys.
## Aika kulkee ruutujen deltoista: latauksen pysähdykset hyppäävät eteenpäin eivätkä hidasta videota.
## Nimiruutu odottaa, kunnes lataus on valmis (set_loaded); sen jälkeen video päättyy itsestään tai ohitetaan
## (interact, Esc, välilyönti, hiiri tai kosketus). Ennen latauksen loppua ohitus hyppää nimiruutuun.
## Tarina: docs/tarinarunko.md (sankarin peli on alkuperäinen Normipäivä). Testi: tools/testit/alkuvideo_kuvat.tscn.

signal finished

const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")

const W := 1280.0
const H := 720.0
const FADE := 0.45

## Ruudut: id, kesto (s), kamera [zoom alku, zoom loppu, kohde alku, kohde loppu], tekstit [[alku s, teksti], ...].
const SHOTS := [
	{"id": "kaupunki", "dur": 5.5, "cam": [1.0, 1.25, Vector2(640, 360), Vector2(742, 300)],
		"cap": [[0.4, "Kajaani, lokakuu 1996."]]},
	{"id": "kone", "dur": 7.5, "cam": [1.0, 1.35, Vector2(640, 380), Vector2(700, 300)],
		"cap": [[0.3, "Teit pelin. Sen nimi oli Normipäivä."], [3.8, "Kaverit nauroivat. Siinä oli vähän vaimoakin."]]},
	{"id": "vaimo", "dur": 7.5, "cam": [1.08, 1.0, Vector2(700, 380), Vector2(640, 360)],
		"cap": [[0.3, "Vaimo pelasi sen läpi yhdessä illassa."], [4.0, "Hän tunnisti itsensä."]]},
	{"id": "rappu", "dur": 7.0, "cam": [1.0, 1.06, Vector2(640, 360), Vector2(600, 370)],
		"cap": [[0.3, "Aamulla kassi lensi rappukäytävään."], [3.7, "Ovi meni lukkoon."]]},
	{"id": "koppi", "dur": 8.0, "cam": [1.0, 1.08, Vector2(640, 380), Vector2(640, 340)],
		"cap": [[0.3, "Ainoa, joka vastasi, oli Santtu."]]},
	{"id": "taksi", "dur": 7.0, "cam": [1.0, 1.08, Vector2(640, 360), Vector2(700, 380)],
		"cap": [[0.3, "Viimeiset rahat menivät taksiin."], [3.6, "Vaalasta vielä pitkä pätkä soratietä."]]},
	{"id": "piha", "dur": 8.0, "cam": [1.15, 1.0, Vector2(560, 420), Vector2(640, 360)],
		"cap": [[0.3, "Sinut jätettiin Paapelin pihaan vain kassi mukana."], [4.2, "Nyt elämä pitää louhia takaisin uomilleen."]]},
	{"id": "nimi", "dur": 5.0, "cam": [1.0, 1.0, Vector2(640, 360), Vector2(640, 360)], "cap": []},
]

## Äänet: [ruutu, aika ruudussa, Sfx-avain, dB, kesto (0 = kertaääni)].
const SOUNDS := [
	["kaupunki", 0.0, "sade", -16.0, 5.5],
	["rappu", 1.0, "whoosh", -4.0, 0.0],
	["rappu", 1.7, "cloth", -2.0, 0.0],
	["rappu", 3.6, "door_close", 2.0, 0.0],
	["koppi", 0.0, "sade", -10.0, 8.0],
	["taksi", 0.0, "engine", -12.0, 7.0],
	["piha", 0.0, "amb_forest", -12.0, 8.0],
	["piha", 2.2, "crow", -10.0, 0.0],
]

## Hahmot (pelaaja: Looks.PLAYER, vaaleat hiukset, pukinparta ja Karhu-lippis; Santtu: Mokki.SANTTU_LOOK).
const HERO := {"skin": Color(1.0, 0.86, 0.74), "hair": Color(0.82, 0.66, 0.4), "top": Color(0.1, 0.25, 0.6),
	"top2": Color(0.07, 0.1, 0.3), "pants": Color(0.1, 0.25, 0.6), "shoes": Color(0.95, 0.95, 0.93), "stripes": true,
	"cap": Color(0.12, 0.16, 0.3), "goatee": true, "belly": 1.0}
const SANTTU := {"skin": Color(0.98, 0.82, 0.68), "hair": Color(0.4, 0.3, 0.18), "top": Color(0.75, 0.55, 0.12),
	"top2": Color(0.55, 0.38, 0.08), "pants": Color(0.25, 0.24, 0.26), "shoes": Color(0.13, 0.3, 0.14), "beard": true,
	"belly": 0.5, "boots": true}
const WIFE := {"skin": Color(1.0, 0.85, 0.75), "hair": Color(0.55, 0.2, 0.1), "top": Color(0.93, 0.55, 0.68),
	"top2": Color(0.8, 0.4, 0.55), "pants": Color(0.93, 0.55, 0.68), "shoes": Color(0.95, 0.8, 0.85), "robe": true,
	"curls": true, "lips": true, "belly": 0.0}

var t := 0.0  # videon aika (s)
var fixed_t := -1.0  # testi: kiinteä aika (ei kulje)
var loaded := false
var load_text := "Ladataan"
var load_frac := 0.0
var _canvas: Control
var _keys: Control
var _fired := {}
var _players: Array = []
var _ending := -1.0  # loppuhäivytyksen alku (t), -1 = ei
var _skipped := false
var _shake := 0.0


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.visible = false
	add_child(_keys)


static func total() -> float:
	var s := 0.0
	for sh in SHOTS:
		s += sh.dur
	return s


## Ruudun alku (s) id:n mukaan.
static func shot_start(id: String) -> float:
	var s := 0.0
	for sh in SHOTS:
		if sh.id == id:
			return s
		s += sh.dur
	return 0.0


func progress(text: String, frac: float) -> void:
	load_text = text
	load_frac = frac


func set_loaded() -> void:
	loaded = true
	load_frac = 1.0
	if _skipped:
		_finish()


func is_done() -> bool:
	return _ending >= 0.0 and t >= _ending + FADE


func _finish() -> void:
	if _ending < 0.0:
		_ending = t
		for p: AudioStreamPlayer in _players:
			if is_instance_valid(p):
				create_tween().tween_property(p, "volume_db", -60.0, FADE)


func _input(e: InputEvent) -> void:  # _input: latausruudun tausta (layer 100) nappaisi hiiren
	if fixed_t >= 0.0 or _ending >= 0.0:
		return
	var skip: bool = e.is_action_pressed("interact") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") \
		or (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if not skip:
		return
	get_viewport().set_input_as_handled()
	_skipped = true
	if loaded:
		_finish()
	elif t < shot_start("nimi"):
		t = shot_start("nimi")
		_fired.clear()


func _process(delta: float) -> void:
	if fixed_t >= 0.0:
		t = fixed_t
	else:
		t += minf(delta, 1.5)  # pitkä latauspysähdys hyppää eteenpäin, mutta ei yli ruudun
		var end := total()
		if t >= end:
			if loaded:
				_finish()
			else:
				t = end - 0.001 if _ending < 0.0 else t  # nimiruutu odottaa latausta
		_sounds()
	_shake = maxf(_shake - delta * 3.0, 0.0)
	_keys.visible = loaded and _ending < 0.0 and fixed_t < 0.0
	if _keys.visible:
		_keys.set_text(Settings.cap("interact") + " Ohita")
	_canvas.queue_redraw()
	if is_done() and fixed_t < 0.0:
		set_process(false)
		finished.emit()
		queue_free()


func _sounds() -> void:
	for s in SOUNDS:
		var at: float = shot_start(s[0]) + s[1]
		var key := "%s@%s" % [s[0], s[1]]
		if t >= at and t < at + 1.0 and not _fired.has(key) and _ending < 0.0:
			_fired[key] = true
			var st: AudioStream = Sfx.stream(s[2])
			if st == null:
				continue
			var p := AudioStreamPlayer.new()
			p.bus = "SFX"
			p.stream = st
			p.volume_db = s[3]
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			p.play()
			_players.append(p)
			var dur: float = s[4] if s[4] > 0.0 else st.get_length()
			var tw := create_tween()
			tw.tween_interval(maxf(dur - 0.8, 0.1))
			tw.tween_property(p, "volume_db", -60.0, 0.8)
			tw.tween_callback(p.queue_free)
			if s[2] == "door_close":
				_shake = 1.0


# --- Piirto ---------------------------------------------------------------------------------------------

## Ruudun rajaus: 1280x720-suunnitelma peittää ikkunan (cover).
func _fit() -> Transform2D:
	var vs := _canvas.size
	var k := maxf(vs.x / W, vs.y / H)
	return Transform2D(0.0, Vector2(k, k), 0.0, (vs - Vector2(W, H) * k) / 2.0)


func _fit_contain() -> Transform2D:
	var vs := _canvas.size
	var k := minf(vs.x / W, vs.y / H)
	return Transform2D(0.0, Vector2(k, k), 0.0, (vs - Vector2(W, H) * k) / 2.0)


func _draw_all() -> void:
	var ci := _canvas
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color.BLACK)
	var start := 0.0
	var idx := SHOTS.size() - 1
	for i in SHOTS.size():
		if t < start + SHOTS[i].dur:
			idx = i
			break
		start += SHOTS[i].dur
	if idx == SHOTS.size() - 1:
		start = total() - SHOTS[idx].dur
	var sh: Dictionary = SHOTS[idx]
	var dur: float = sh.dur
	var lt := clampf(t - start, 0.0, dur)
	var u := lt / dur
	var e := u * u * (3.0 - 2.0 * u)
	var cam: Array = sh.cam
	var z: float = lerpf(cam[0], cam[1], e)
	var f: Vector2 = (cam[2] as Vector2).lerp(cam[3], e)
	var shake := Vector2(sin(t * 61.0), cos(t * 47.0)) * 9.0 * _shake
	var view := Transform2D(0.0, Vector2(z, z), 0.0, Vector2(640, 360) - f * z + shake)
	ci.draw_set_transform_matrix(_fit() * view)
	match sh.id:
		"kaupunki": _shot_kaupunki(ci, lt)
		"kone": _shot_kone(ci, lt)
		"vaimo": _shot_vaimo(ci, lt)
		"rappu": _shot_rappu(ci, lt)
		"koppi": _shot_koppi(ci, lt)
		"taksi": _shot_taksi(ci, lt)
		"piha": _shot_piha(ci, lt, false)
		"nimi": _shot_nimi(ci, lt)
	# Kerronta laatikossa (ruudun koordinaateissa, ei kameran mukana).
	ci.draw_set_transform_matrix(_fit_contain())
	var cap := ""
	var cap_t := 0.0
	for c in sh.cap:
		if lt >= c[0]:
			cap = c[1]
			cap_t = lt - c[0]
	if cap != "":
		_caption(ci, cap, clampf(cap_t / 0.35, 0.0, 1.0))
	_loading_strip(ci)
	# Häivytys ruutujen välissä ja lopussa.
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var a := 0.0
	if idx > 0:
		a = maxf(a, 1.0 - clampf(lt / FADE, 0.0, 1.0))
	if idx < SHOTS.size() - 1:
		a = maxf(a, 1.0 - clampf((sh.dur - lt) / FADE, 0.0, 1.0))
	if idx == 0:
		a = maxf(a, 1.0 - clampf(lt / 0.8, 0.0, 1.0))
	if _ending >= 0.0:
		a = maxf(a, clampf((t - _ending) / FADE, 0.0, 1.0))
	if a > 0.0:
		ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color(0, 0, 0, a))


func _caption(ci: CanvasItem, text: String, a: float) -> void:
	var font := ThemeDB.fallback_font
	var size := 30
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 56.0
	var r := Rect2(640 - w / 2.0, 600 - (1.0 - a) * 10.0, w, 58)
	MG.box(ci, r, Color(0.05, 0.05, 0.07, 0.78 * a), 12, 0, Color(1, 0.8, 0.2, 0.6 * a), 2)
	ci.draw_string(font, Vector2(r.position.x, r.position.y + 39), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, size,
		Color(1, 0.97, 0.9, a))


## Latauspalkki alareunassa: ohut keltainen viiva ja vaihe pienellä.
func _loading_strip(ci: CanvasItem) -> void:
	if fixed_t >= 0.0 and loaded:
		return
	var font := ThemeDB.fallback_font
	ci.draw_rect(Rect2(0, 712, W, 8), Color(0.1, 0.1, 0.12, 0.85))
	ci.draw_rect(Rect2(0, 712, W * load_frac, 8), Color(1.0, 0.8, 0.2, 0.9))
	if not loaded:
		ci.draw_string(font, Vector2(20, 700), load_text + "...", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.55))


# --- Apurit ---------------------------------------------------------------------------------------------

func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, line := 2.5) -> void:
	ci.draw_colored_polygon(pts, col)
	if line > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, MG.OUTLINE, line, true)


func _limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	ci.draw_line(a, b, MG.OUTLINE, w + 4.0)
	ci.draw_circle(a, w / 2.0 + 2.0, MG.OUTLINE)
	ci.draw_circle(b, w / 2.0 + 2.0, MG.OUTLINE)
	ci.draw_line(a, b, col, w)
	ci.draw_circle(a, w / 2.0, col)
	ci.draw_circle(b, w / 2.0, col)
	var n := (b - a).orthogonal().normalized()
	ci.draw_line(a - n * w * 0.25, b - n * w * 0.25, col.lightened(0.18), w * 0.25)


## Raidat raajan ulkosyrjään (tuulipuku: kolme valkoista raitaa).
func _stripes(ci: CanvasItem, a: Vector2, b: Vector2, w: float, outer: float) -> void:
	var n := (b - a).orthogonal().normalized() * outer
	for k in 3:
		var o := n * (w * 0.5 - 2.5 - k * 4.0)
		ci.draw_line(a + o, b + o, Color(0.96, 0.96, 0.98), 2.0)


func _sky(ci: CanvasItem, top: Color, bottom: Color, r := Rect2(-200, -200, 1680, 1120)) -> void:
	MG.grad_rect(ci, r, top, bottom)


func _rain(ci: CanvasItem, a := 0.35, n := 160) -> void:
	for i in n:
		var x := fposmod(i * 97.31 - t * 260.0, 1600.0) - 160.0
		var y := fposmod(i * 53.17 + t * 980.0, 1000.0) - 140.0
		ci.draw_line(Vector2(x, y), Vector2(x - 6, y + 24), Color(0.75, 0.82, 0.95, a), 1.5)


func _pine(ci: CanvasItem, base: Vector2, h: float, col: Color) -> void:
	ci.draw_rect(Rect2(base.x - h * 0.03, base.y - h * 0.15, h * 0.06, h * 0.15), col.darkened(0.4))
	for k in 5:
		var y := base.y - h * (0.12 + k * 0.17)
		var w := h * (0.34 - k * 0.06)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(base.x - w, y), Vector2(base.x + w, y),
			Vector2(base.x, y - h * 0.3)]), col.lightened(k * 0.03))


## Hahmo edestä (back = selin). c = jalkojen välissä maassa, s = mittakaava (1 = n. 340 px pitkä).
## o: arms = "down" | "hips" | "up" | "phone" | "hold" | "wave" | "cup" | "throw", eye = katseen suunta,
## talk = suu auki, sweat = hikipisarat, brow = kulmat (-1 vihainen, 1 huolestunut), head_only = vain pää ja hartiat.
func _person(ci: CanvasItem, c: Vector2, s: float, look: Dictionary, o: Dictionary = {}) -> void:
	var back: bool = o.get("back", false)
	var arms: String = o.get("arms", "down")
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	var robe: bool = look.get("robe", false)
	var belly: float = look.get("belly", 0.5)
	# Varjo
	_ellipse(ci, p.call(0, 2), Vector2(70, 12) * s, Color(0, 0, 0, 0.28))
	# Jalat
	var sh: Color = look.shoes
	if robe:
		for side in [-1.0, 1.0]:
			_limb(ci, p.call(side * 14, -120), p.call(side * 15, -14), 16 * s, look.skin)
	else:
		for side in [-1.0, 1.0]:
			_limb(ci, p.call(side * 17, -150), p.call(side * 18, -16), 28 * s, look.pants)
			if look.get("stripes", false):
				_stripes(ci, p.call(side * 17, -150), p.call(side * 18, -16), 28 * s, -side)
	for side in [-1.0, 1.0]:
		if look.get("boots", false):
			_poly(ci, PackedVector2Array([p.call(side * 18 - 13, -48), p.call(side * 18 + 13, -48), p.call(side * 18 + 15, -4),
				p.call(side * 18 + (side * 12) + 10, 0), p.call(side * 18 - 15 + side * 2, 0)]), sh, 2.0 * s)
		else:
			_ellipse(ci, p.call(side * 22, -6), Vector2(20, 9) * s, sh, true)
	# Vartalo
	var top: Color = look.top
	var sw := 50.0
	var torso := PackedVector2Array([p.call(-sw, -262), p.call(sw, -262), p.call(40, -205), p.call(38 + belly * 10, -175),
		p.call(36, -146), p.call(-36, -146), p.call(-38 - belly * 10, -175), p.call(-40, -205)])
	if robe:
		torso = PackedVector2Array([p.call(-46, -262), p.call(46, -262), p.call(40, -200), p.call(50, -112),
			p.call(-50, -112), p.call(-40, -200)])
	_poly(ci, torso, top, 2.5 * s)
	if belly > 0.1 and not back:
		ci.draw_circle(p.call(0, -178), (34 + belly * 18) * s, MG.OUTLINE)
		ci.draw_circle(p.call(0, -178), (32 + belly * 18) * s, top)
		ci.draw_arc(p.call(-8, -188), (24 + belly * 10) * s, PI * 1.05, PI * 1.5, 12, top.lightened(0.2), 4 * s)
	if look.get("top2", null) != null and not robe:
		ci.draw_rect(Rect2(p.call(-37, -156), Vector2(74, 10) * s), look.top2)  # helma / vyötärökaitale
	if robe:
		ci.draw_line(p.call(-6, -258), p.call(10, -114), (look.top2 as Color), 4 * s)
		ci.draw_line(p.call(-40, -170), p.call(40, -170), (look.top2 as Color), 7 * s)  # vyö
	elif not back:
		ci.draw_line(p.call(0, -258), p.call(0, -150), look.top2, 2.5 * s)  # vetoketju
		if look.get("stripes", false):
			ci.draw_rect(Rect2(p.call(-50, -262), Vector2(100, 9) * s), Color(0.96, 0.96, 0.98))  # kaulus
	# Kädet
	var sl: Color = look.top
	var arm_pts := _arm_points(arms, o)
	for side_i in 2:
		var side := -1.0 if side_i == 0 else 1.0
		var pts: Array = arm_pts[side_i]
		var sh0: Vector2 = p.call(side * 46, -252)
		var el: Vector2 = p.call(pts[0].x * side, pts[0].y)
		var ha: Vector2 = p.call(pts[1].x * side, pts[1].y)
		if back:
			el = p.call(pts[0].x * side, pts[0].y)
		_limb(ci, sh0, el, 24 * s, sl)
		_limb(ci, el, ha, 21 * s, sl)
		if look.get("stripes", false):
			_stripes(ci, sh0, el, 24 * s, side)
			_stripes(ci, el, ha, 21 * s, side)
		ci.draw_circle(ha, 12 * s, MG.OUTLINE)
		ci.draw_circle(ha, 10 * s, look.skin)
		if arms == "cup" and side > 0:
			MG.box(ci, Rect2(ha + Vector2(-2, -18) * s, Vector2(18, 20) * s), Color(0.95, 0.95, 0.92), 3, 0, MG.OUTLINE, 2)
			ci.draw_arc(ha + Vector2(16, -8) * s, 6 * s, -PI / 2, PI / 2, 8, MG.OUTLINE, 2.0)
			for k in 2:
				ci.draw_arc(ha + Vector2(4 + k * 6, -26 - k * 4) * s, 4 * s, PI, TAU, 6, Color(1, 1, 1, 0.5), 1.5)
		if arms == "phone" and side > 0:
			_poly(ci, PackedVector2Array([ha + Vector2(-6, -30) * s, ha + Vector2(6, -30) * s, ha + Vector2(8, 22) * s,
				ha + Vector2(-8, 22) * s]), Color(0.15, 0.15, 0.16), 2.0)
	# Pää
	_head(ci, p.call(0, -306), s, look, o)


## Käsien kyynärpää ja käsi (oikea puoli, x peilataan): [[kyynär, käsi] vasen, [kyynär, käsi] oikea].
func _arm_points(arms: String, o: Dictionary) -> Array:
	var wave := sin(t * 9.0) * 14.0
	match arms:
		"hips":
			return [[Vector2(78, -205), Vector2(42, -168)], [Vector2(78, -205), Vector2(42, -168)]]
		"up":
			return [[Vector2(78, -320), Vector2(46, -380)], [Vector2(78, -320), Vector2(46, -380)]]
		"hold":
			return [[Vector2(60, -190), Vector2(34, -150)], [Vector2(60, -190), Vector2(34, -150)]]
		"phone":
			return [[Vector2(58, -190), Vector2(50, -140)], [Vector2(66, -232), Vector2(36, -300)]]
		"wave":
			return [[Vector2(58, -190), Vector2(50, -140)], [Vector2(90, -300), Vector2(96 + wave, -372)]]
		"cup":
			return [[Vector2(58, -190), Vector2(50, -140)], [Vector2(70, -196), Vector2(40, -218)]]
		"throw":
			return [[Vector2(58, -190), Vector2(50, -140)], [Vector2(100, -280), Vector2(150, -300)]]
		"type_back":  # selin näppäimistöllä: kyynärpäät sivuille, kädet hartioiden yli eteen
			return [[Vector2(82, -222), Vector2(40, -292)], [Vector2(82, -222), Vector2(40, -292)]]
		"type":
			return [[Vector2(62, -200), Vector2(34, -190)], [Vector2(62, -200), Vector2(34, -190)]]
	return [[Vector2(58, -190), Vector2(52, -138)], [Vector2(58, -190), Vector2(52, -138)]]


func _ellipse(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, outline := false) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	if outline:
		_poly(ci, pts, col, 2.0)
	else:
		ci.draw_colored_polygon(pts, col)


func _head(ci: CanvasItem, hc: Vector2, s: float, look: Dictionary, o: Dictionary) -> void:
	var back: bool = o.get("back", false)
	var r := 36.0 * s
	var hair: Color = look.hair
	ci.draw_rect(Rect2(hc + Vector2(-11, 26) * s, Vector2(22, 18) * s), look.skin.darkened(0.12))  # kaula
	if look.get("curls", false):
		for k in 11:
			var a := PI * 0.95 + k * PI * 1.1 / 10.0
			ci.draw_circle(hc + Vector2(cos(a), sin(a) * 0.95) * r * 1.02 + Vector2(0, 4 * s), r * 0.42, MG.OUTLINE)
		for k in 11:
			var a := PI * 0.95 + k * PI * 1.1 / 10.0
			ci.draw_circle(hc + Vector2(cos(a), sin(a) * 0.95) * r * 1.02 + Vector2(0, 4 * s), r * 0.38, hair)
		for k in 4:  # kiharat olkapäille
			for side in [-1.0, 1.0]:
				ci.draw_circle(hc + Vector2(side * r * 0.95, r * (0.3 + k * 0.28)), r * 0.3, MG.OUTLINE)
				ci.draw_circle(hc + Vector2(side * r * 0.95, r * (0.3 + k * 0.28)), r * 0.26, hair.lightened(0.05 * k))
	# Korvat ja pää
	for side in [-1.0, 1.0]:
		ci.draw_circle(hc + Vector2(side * r * 0.98, 4 * s), r * 0.24, MG.OUTLINE)
		ci.draw_circle(hc + Vector2(side * r * 0.98, 4 * s), r * 0.2, look.skin.darkened(0.06))
	ci.draw_circle(hc, r + 2.5, MG.OUTLINE)
	ci.draw_circle(hc, r, look.skin if not back else hair)
	if back:
		ci.draw_circle(hc + Vector2(0, -r * 0.05), r * 0.98, hair)
		ci.draw_rect(Rect2(hc + Vector2(-r * 0.32, r * 0.72), Vector2(r * 0.64, r * 0.3)), look.skin.darkened(0.08))  # niska
		for k in 9:  # hiusten suortuvat takaraivossa
			var hx := -0.8 + k * 0.2
			ci.draw_line(hc + Vector2(hx * r, -r * 0.2), hc + Vector2(hx * r * 0.9 + r * 0.05, r * 0.72), hair.darkened(0.25), 2.0 * s)
	else:
		ci.draw_circle(hc + Vector2(-r * 0.4, -r * 0.35), r * 0.35, look.skin.lightened(0.08))
		# Kasvot
		var eye: Vector2 = o.get("eye", Vector2.ZERO)
		var brow: float = o.get("brow", 0.0)
		for side in [-1.0, 1.0]:
			var ec := hc + Vector2(side * r * 0.36, -r * 0.08)
			ci.draw_circle(ec, r * 0.17, Color.WHITE)
			ci.draw_arc(ec, r * 0.17, 0, TAU, 12, MG.OUTLINE, 1.5)
			ci.draw_circle(ec + eye * r * 0.07, r * 0.085, Color(0.1, 0.08, 0.06))
			var b0 := ec + Vector2(-side * r * 0.2, -r * 0.27)  # kulman sisäpää (nenän puolella)
			var b1 := ec + Vector2(side * r * 0.2, -r * 0.27)
			if brow < 0.0:  # vihainen: sisäpää alas
				b0 = ec + Vector2(side * -r * 0.2, -r * 0.18)
				b1 = ec + Vector2(side * r * 0.22, -r * 0.34)
			elif brow > 0.0:  # huolestunut: sisäpää ylös
				b0 = ec + Vector2(side * -r * 0.2, -r * 0.36)
				b1 = ec + Vector2(side * r * 0.22, -r * 0.24)
			ci.draw_line(b0, b1, hair.darkened(0.35), 3.5 * s)
		ci.draw_line(hc + Vector2(0, r * 0.02), hc + Vector2(r * 0.08, r * 0.24), look.skin.darkened(0.25), 2.5 * s)  # nenä
		var mc := hc + Vector2(0, r * 0.48)
		if o.get("talk", false) and fmod(t * 7.0, 1.0) < 0.6:
			_ellipse(ci, mc, Vector2(r * 0.2, r * 0.13), Color(0.45, 0.1, 0.1))
		elif brow < 0.0:
			ci.draw_line(mc + Vector2(-r * 0.2, r * 0.04), mc + Vector2(r * 0.2, r * 0.04), Color(0.4, 0.15, 0.12), 3.0 * s)
		elif brow > 0.0:
			ci.draw_arc(mc + Vector2(0, r * 0.12), r * 0.2, PI * 1.15, PI * 1.85, 8, Color(0.4, 0.15, 0.12), 3.0 * s)
		else:
			ci.draw_arc(mc - Vector2(0, r * 0.1), r * 0.22, PI * 0.15, PI * 0.85, 8, Color(0.4, 0.15, 0.12), 3.0 * s)
		if look.get("lips", false):
			_ellipse(ci, mc, Vector2(r * 0.17, r * 0.07), Color(0.75, 0.15, 0.2))
		if look.get("goatee", false):
			_poly(ci, PackedVector2Array([hc + Vector2(-r * 0.2, r * 0.66), hc + Vector2(r * 0.2, r * 0.66),
				hc + Vector2(0, r * 1.08)]), hair.darkened(0.05), 1.5)
			ci.draw_arc(mc + Vector2(0, -r * 0.02), r * 0.28, PI * 1.1, PI * 1.9, 8, hair.darkened(0.05), 3.0 * s)
		if look.get("beard", false):
			var bp := PackedVector2Array()
			for i in 13:
				var a := PI * 0.05 + PI * 0.9 * i / 12.0
				bp.append(hc + Vector2(cos(a) * r * 1.0, sin(a) * r * 1.12))
			bp.append(hc + Vector2(-r * 0.7, r * 0.3))
			bp.append(hc + Vector2(r * 0.7, r * 0.3))
			ci.draw_colored_polygon(bp, hair.darkened(0.1))
			_ellipse(ci, mc + Vector2(0, -r * 0.02), Vector2(r * 0.17, r * 0.08), Color(0.45, 0.12, 0.1))
		if o.get("sweat", false):
			for k in 2:
				var sp := hc + Vector2(r * (0.95 + k * 0.25), -r * (0.5 - k * 0.3)) + Vector2(0, fmod(t * 30.0 + k * 13.0, 18.0))
				_poly(ci, PackedVector2Array([sp + Vector2(0, -8) * s, sp + Vector2(5, 3) * s, sp + Vector2(-5, 3) * s]),
					Color(0.6, 0.85, 1.0), 1.2)
	# Hiukset tai lippis
	if look.get("cap", null) != null:
		var cc: Color = look.cap
		var cap_pts := PackedVector2Array()
		for i in 13:
			var a := PI + PI * i / 12.0
			cap_pts.append(hc + Vector2(cos(a) * r * 1.04, sin(a) * r * 1.0 - r * 0.12))
		_poly(ci, cap_pts, cc, 2.5)
		ci.draw_arc(hc + Vector2(-r * 0.25, -r * 0.6), r * 0.45, PI * 1.1, PI * 1.6, 8, cc.lightened(0.25), 4 * s)
		if not back:
			_poly(ci, PackedVector2Array([hc + Vector2(-r * 1.0, -r * 0.14), hc + Vector2(r * 1.0, -r * 0.14),
				hc + Vector2(r * 1.15, -r * 0.0), hc + Vector2(-r * 1.15, -r * 0.0)]), cc.darkened(0.2), 2.0)
			ci.draw_string(ThemeDB.fallback_font, hc + Vector2(-r * 0.9, -r * 0.42), "KARHU", HORIZONTAL_ALIGNMENT_CENTER,
				r * 1.8, int(12 * s), Color(0.95, 0.75, 0.2))
			for side in [-1.0, 1.0]:  # vaaleat hiukset lippiksen alta
				_poly(ci, PackedVector2Array([hc + Vector2(side * r * 0.98, -r * 0.1), hc + Vector2(side * r * 1.08, r * 0.3),
					hc + Vector2(side * r * 0.86, r * 0.18)]), look.hair, 1.2)
		else:
			ci.draw_rect(Rect2(hc + Vector2(-r * 0.35, -r * 0.18), Vector2(r * 0.7, r * 0.14)), cc.darkened(0.3))
			ci.draw_arc(hc + Vector2(0, -r * 0.12), r * 0.3, 0, PI, 8, look.hair, 3 * s)
	elif not look.get("curls", false):
		var hp := PackedVector2Array()
		for i in 13:
			var a := PI * 1.02 + PI * 0.96 * i / 12.0
			hp.append(hc + Vector2(cos(a) * r * 1.06, sin(a) * r * 1.02))
		hp.append(hc + Vector2(r * 0.9, -r * 0.2))
		hp.append(hc + Vector2(r * 0.2, -r * 0.55))  # jakaus
		hp.append(hc + Vector2(-r * 0.9, -r * 0.1))
		_poly(ci, hp, look.hair, 2.0)
	elif not back:
		# Kiharat otsalle (vaimo)
		for k in 5:
			ci.draw_circle(hc + Vector2(-r * 0.6 + k * r * 0.3, -r * 0.78), r * 0.24, look.hair)


## Puhekupla maailmassa, nokka puhujaan.
func _bubble(ci: CanvasItem, r: Rect2, tail: Vector2, text: String, size := 26, label := "") -> void:
	var lines := text.split("\n")
	MG.box(ci, r, Color.WHITE, 16, 4, MG.OUTLINE, 3)
	var base := Vector2(clampf(tail.x, r.position.x + 26, r.end.x - 26), r.end.y if tail.y > r.end.y else r.position.y)
	ci.draw_colored_polygon(PackedVector2Array([base + Vector2(-14, 0), base + Vector2(14, 0), tail]), Color.WHITE)
	ci.draw_line(base + Vector2(-14, 0), tail, MG.OUTLINE, 3.0)
	ci.draw_line(base + Vector2(14, 0), tail, MG.OUTLINE, 3.0)
	ci.draw_line(base + Vector2(-12, 0), base + Vector2(12, 0), Color.WHITE, 4.0)
	var font := ThemeDB.fallback_font
	var y0 := r.position.y + r.size.y / 2.0 - (lines.size() * size * 1.15) / 2.0 + size * 0.85
	if label != "":
		ci.draw_string(font, r.position + Vector2(16, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.5, 0.35, 0.1))
		y0 += 8
	for i in lines.size():
		ci.draw_string(font, Vector2(r.position.x, y0 + i * size * 1.15), lines[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x,
			size, Color(0.1, 0.08, 0.06))


# --- Ruudut -----------------------------------------------------------------------------------------------

## Kajaani yöllä sateessa: elementtikerrostaloja, valaistuja ikkunoita, yhdessä ikkunassa television sininen hehku.
func _shot_kaupunki(ci: CanvasItem, lt: float) -> void:
	_sky(ci, Color(0.03, 0.04, 0.1), Color(0.12, 0.13, 0.22))
	for k in 40:
		ci.draw_circle(Vector2(fposmod(k * 211.0, 1600.0) - 160, fposmod(k * 89.0, 260.0) - 120), 1.2, Color(1, 1, 1, 0.25))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Takana matalat talot
	for b in [[-200, 360, 300, 0.18], [150, 330, 260, 0.2], [880, 350, 420, 0.17], [1250, 320, 300, 0.19]]:
		ci.draw_rect(Rect2(b[0], b[1], b[2], 800), Color(0.07, 0.08, 0.12).lightened(b[3] * 0.2))
		for wy in range(b[1] + 30, 640, 46):
			for wx in range(b[0] + 20, b[0] + b[2] - 20, 40):
				if rng.randf() < 0.3:
					ci.draw_rect(Rect2(wx, wy, 16, 20), Color(0.95, 0.8, 0.45, 0.6))
	# Etualan kerrostalo: viisi kerrosta, parvekkeet
	var bx := 470.0
	var bw := 560.0
	ci.draw_rect(Rect2(bx, 150, bw, 700), Color(0.32, 0.31, 0.33))
	MG.grad_rect(ci, Rect2(bx, 150, bw, 700), Color(0.36, 0.35, 0.37), Color(0.18, 0.18, 0.2))
	ci.draw_rect(Rect2(bx - 8, 140, bw + 16, 16), Color(0.15, 0.15, 0.17))
	for fl in 5:
		var y := 180.0 + fl * 98.0
		ci.draw_line(Vector2(bx, y + 86), Vector2(bx + bw, y + 86), Color(0.22, 0.22, 0.24), 2.0)  # elementtisauma
		for wi in 6:
			var wx := bx + 30 + wi * 88.0
			var lit := rng.randf() < 0.45
			var col := Color(0.95, 0.78, 0.42) if lit else Color(0.08, 0.09, 0.13)
			if fl == 1 and wi == 3:
				col = Color(0.35, 0.55, 1.0).lerp(Color(0.5, 0.75, 1.0), 0.5 + 0.5 * sin(t * 13.0))  # näytön hehku
				MG.glow(ci, Vector2(wx + 30, y + 36), 70.0, Color(0.4, 0.6, 1.0, 0.5))
			ci.draw_rect(Rect2(wx, y + 10, 60, 52), col)
			ci.draw_rect(Rect2(wx, y + 10, 60, 52), Color(0.1, 0.1, 0.12), false, 3.0)
			ci.draw_line(Vector2(wx + 30, y + 10), Vector2(wx + 30, y + 62), Color(0.1, 0.1, 0.12), 2.0)
			if fl == 1 and wi == 3:  # siluetti näytön edessä
				ci.draw_circle(Vector2(wx + 40, y + 48), 9.0, Color(0.05, 0.06, 0.1))
				ci.draw_rect(Rect2(wx + 30, y + 54, 22, 8), Color(0.05, 0.06, 0.1))
	# Katu ja lyhtypylväs
	ci.draw_rect(Rect2(-200, 640, 1680, 300), Color(0.08, 0.08, 0.1))
	for k in 12:
		ci.draw_line(Vector2(k * 130.0 - 100, 680), Vector2(k * 130.0 - 40, 680), Color(0.85, 0.8, 0.6, 0.6), 4.0)
	ci.draw_rect(Rect2(300, 360, 8, 290), Color(0.12, 0.12, 0.14))
	ci.draw_line(Vector2(304, 362), Vector2(360, 350), Color(0.12, 0.12, 0.14), 6.0)
	MG.glow(ci, Vector2(362, 360), 120.0, Color(1.0, 0.75, 0.35, 0.55))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(350, 362), Vector2(374, 362), Vector2(450, 650), Vector2(270, 650)]),
		Color(1.0, 0.8, 0.4, 0.08))
	_ellipse(ci, Vector2(362, 660), Vector2(90, 10), Color(1.0, 0.8, 0.4, 0.18))
	# Kyltti talon päädyssä
	MG.sign(ci, Rect2(bx + bw - 200, 560, 170, 34), "KOIVUKATU 7", Color(0.1, 0.2, 0.5), Color.WHITE, 18)
	_rain(ci, 0.3)


## Pöytä yöllä: selin istuva sankari, putkinäyttö ja sillä alkuperäinen Normipäivä (vaimon karikatyyri).
func _shot_kone(ci: CanvasItem, lt: float) -> void:
	_wallpaper(ci, Color(0.2, 0.17, 0.2), 0.35)
	# Ikkuna ja verho vasemmalla
	ci.draw_rect(Rect2(40, 80, 220, 300), Color(0.05, 0.07, 0.14))
	_rain(ci, 0.12, 30)
	ci.draw_rect(Rect2(40, 80, 220, 300), Color(0.25, 0.2, 0.15), false, 10.0)
	_poly(ci, PackedVector2Array([Vector2(20, 60), Vector2(110, 60), Vector2(80, 420), Vector2(20, 420)]), Color(0.45, 0.25, 0.2), 2.0)
	# Pöytä
	MG.wood(ci, Rect2(80, 470, 1120, 60), Color(0.42, 0.28, 0.16), 30.0, 3)
	ci.draw_rect(Rect2(80, 470, 1120, 60), MG.OUTLINE, false, 2.5)
	ci.draw_rect(Rect2(80, 530, 1120, 300), Color(0.2, 0.13, 0.08))
	# Putkinäyttö
	_crt(ci, Rect2(460, 150, 440, 330), lt)
	# Näppäimistö, tölkit, tuhkakuppi ja levykkeet
	_poly(ci, PackedVector2Array([Vector2(480, 500), Vector2(860, 500), Vector2(880, 528), Vector2(460, 528)]), Color(0.85, 0.82, 0.72), 2.0)
	for k in 14:
		ci.draw_rect(Rect2(490 + k * 26, 506, 20, 7), Color(0.7, 0.67, 0.58))
		ci.draw_rect(Rect2(484 + k * 27, 516, 21, 7), Color(0.7, 0.67, 0.58))
	for k in 3:
		_can(ci, Vector2(980 + k * 46, 470), k == 2)
	_ellipse(ci, Vector2(300, 478), Vector2(46, 12), Color(0.55, 0.55, 0.58), true)
	ci.draw_line(Vector2(290, 474), Vector2(340, 466), Color(0.92, 0.9, 0.85), 5.0)
	ci.draw_circle(Vector2(341, 466), 3.0, Color(1.0, 0.4, 0.1))
	for k in 3:
		var dp := Vector2(150 + k * 40, 455 - k * 6)
		ci.draw_rect(Rect2(dp, Vector2(52, 52)), [Color(0.1, 0.1, 0.12), Color(0.2, 0.3, 0.6), Color(0.6, 0.15, 0.15)][k])
		ci.draw_rect(Rect2(dp + Vector2(12, 0), Vector2(26, 16)), Color(0.75, 0.75, 0.78))
		ci.draw_rect(Rect2(dp, Vector2(52, 52)), MG.OUTLINE, false, 2.0)
	# Sankari selin tuolilla
	_chair_back(ci, Vector2(640, 900))
	_person(ci, Vector2(640, 965), 1.6, HERO, {"back": true, "arms": "type_back"})
	# Näytön sininen valo hahmon päällä
	MG.glow(ci, Vector2(680, 330), 380.0, Color(0.35, 0.55, 1.0, 0.25))


func _wallpaper(ci: CanvasItem, col: Color, dark: float) -> void:
	ci.draw_rect(Rect2(-200, -200, 1680, 1120), col)
	for x in range(-200, 1480, 80):
		for y in range(-200, 920, 80):
			var o := 40.0 if (y / 80) % 2 == 0 else 0.0
			ci.draw_circle(Vector2(x + o, y), 18.0, col.lightened(0.08))
			ci.draw_arc(Vector2(x + o, y), 26.0, 0, TAU, 16, col.darkened(0.15), 3.0)
	ci.draw_rect(Rect2(-200, -200, 1680, 1120), Color(0, 0, 0, dark))


## Putkinäyttö (edestä) ja ruudulla alkuperäinen Normipäivä: pikselimaisema, talo ja iso vihainen kiharapää kaulin kädessä.
func _crt(ci: CanvasItem, r: Rect2, lt: float) -> void:
	MG.box(ci, r, Color(0.86, 0.83, 0.74), 18, 8, MG.OUTLINE, 3)
	var sc := Rect2(r.position + Vector2(34, 30), r.size - Vector2(68, 90))
	MG.box(ci, sc.grow(8), Color(0.3, 0.3, 0.28), 14)
	ci.draw_rect(sc, Color(0.35, 0.6, 1.0))
	var px := sc.size.x / 64.0
	var g := func(x: int, y: int, w: int, h: int, col: Color) -> void:
		ci.draw_rect(Rect2(sc.position + Vector2(x * px, y * px), Vector2(w * px, h * px)), col)
	g.call(0, 30, 64, 12, Color(0.25, 0.7, 0.25))
	g.call(0, 30, 64, 1, Color(0.4, 0.85, 0.35))
	# Talo
	g.call(4, 18, 16, 12, Color(0.75, 0.2, 0.15))
	g.call(2, 14, 20, 4, Color(0.3, 0.3, 0.3))
	g.call(8, 22, 4, 8, Color(0.35, 0.2, 0.1))
	g.call(14, 21, 4, 4, Color(1.0, 0.9, 0.5))
	# Pikselisankari pakenee
	var run := int(fmod(lt * 6.0, 2.0))
	g.call(28 + int(lt * 1.5), 23, 3, 5, Color(0.1, 0.25, 0.6))
	g.call(28 + int(lt * 1.5), 20, 3, 3, Color(1.0, 0.85, 0.7))
	g.call(28 + int(lt * 1.5) + run, 28, 1, 2, Color(1, 1, 1))
	# Iso vihainen kiharapää ja kaulin (karikatyyri)
	var wx := 44
	g.call(wx, 6, 14, 6, Color(0.6, 0.2, 0.1))
	g.call(wx - 1, 9, 16, 5, Color(0.6, 0.2, 0.1))
	g.call(wx + 2, 9, 10, 8, Color(1.0, 0.6, 0.55))
	g.call(wx + 3, 11, 2, 1, Color(0.1, 0.1, 0.1))
	g.call(wx + 9, 11, 2, 1, Color(0.1, 0.1, 0.1))
	g.call(wx + 4, 14, 6, 2, Color(0.6, 0.0, 0.0))
	g.call(wx + 1, 17, 12, 13, Color(0.9, 0.45, 0.6))
	g.call(wx - 4, 14 + int(fmod(lt * 4.0, 2.0)), 6, 2, Color(0.85, 0.7, 0.45))  # kaulin
	g.call(wx - 1, 18, 3, 4, Color(1.0, 0.6, 0.55))
	# Otsikko
	ci.draw_string(ThemeDB.fallback_font, sc.position + Vector2(0, 8 * px), "NORMIPÄIVÄ", HORIZONTAL_ALIGNMENT_CENTER,
		sc.size.x, int(5 * px), Color(1.0, 0.9, 0.2))
	ci.draw_string(ThemeDB.fallback_font, sc.position + Vector2(0, 12 * px), "PAKENE!", HORIZONTAL_ALIGNMENT_CENTER,
		sc.size.x, int(3 * px), Color(1, 1, 1, 0.8 if fmod(lt, 0.8) < 0.5 else 0.0))
	# Pyyhkäisyrivit ja kiilto
	for y in range(int(sc.position.y), int(sc.end.y), 4):
		ci.draw_line(Vector2(sc.position.x, y), Vector2(sc.end.x, y), Color(0, 0, 0, 0.12), 1.5)
	ci.draw_colored_polygon(PackedVector2Array([sc.position, sc.position + Vector2(sc.size.x * 0.4, 0),
		sc.position + Vector2(sc.size.x * 0.25, sc.size.y * 0.35), sc.position + Vector2(0, sc.size.y * 0.5)]), Color(1, 1, 1, 0.1))
	# Merkkivalo ja jalka
	ci.draw_circle(r.position + Vector2(r.size.x - 40, r.size.y - 30), 5.0, Color(0.2, 1.0, 0.3))
	ci.draw_string(ThemeDB.fallback_font, r.position + Vector2(30, r.size.y - 22), "NOKIA", HORIZONTAL_ALIGNMENT_LEFT, -1,
		16, Color(0.4, 0.4, 0.4))


func _can(ci: CanvasItem, base: Vector2, tipped: bool) -> void:
	var r := Rect2(base + Vector2(-14, -52), Vector2(28, 52))
	if tipped:
		r = Rect2(base + Vector2(-26, -28), Vector2(52, 28))
	MG.grad_rect(ci, r, Color(0.95, 0.8, 0.3), Color(0.7, 0.5, 0.1))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.35), Vector2(r.size.x, r.size.y * 0.3)) if not tipped
		else Rect2(r.position + Vector2(r.size.x * 0.35, 0), Vector2(r.size.x * 0.3, r.size.y)), Color(0.15, 0.2, 0.5))
	ci.draw_rect(r, MG.OUTLINE, false, 2.0)


func _chair_back(ci: CanvasItem, c: Vector2) -> void:
	_poly(ci, PackedVector2Array([c + Vector2(-110, -260), c + Vector2(110, -260), c + Vector2(100, 40), c + Vector2(-100, 40)]),
		Color(0.25, 0.25, 0.3), 3.0)
	ci.draw_rect(Rect2(c + Vector2(-90, -240), Vector2(180, 40)), Color(0.32, 0.32, 0.38))


## Vaimo ovella katsoo näyttöä sankarin olan yli. Kamera näytön takaa: sankari edestä, näytön selkä vasemmalla.
func _shot_vaimo(ci: CanvasItem, lt: float) -> void:
	_wallpaper(ci, Color(0.55, 0.42, 0.3), 0.0)
	# Kattovalo
	MG.glow(ci, Vector2(640, -20), 520.0, Color(1.0, 0.9, 0.6, 0.35))
	# Ovi
	ci.draw_rect(Rect2(760, 60, 230, 540), Color(0.25, 0.2, 0.18))
	MG.grad_rect(ci, Rect2(775, 75, 200, 525), Color(0.75, 0.68, 0.55), Color(0.5, 0.42, 0.32))
	ci.draw_rect(Rect2(760, 60, 230, 540), MG.OUTLINE, false, 3.0)
	# Vaimo ovella: kädet lanteilla, sitten osoittaa
	var w_o := {"arms": "hips", "brow": -1.0, "eye": Vector2(-1, 0.6), "talk": lt > 1.2 and lt < 4.0}
	_person(ci, Vector2(875, 620), 1.05, WIFE, w_o)
	# Sankari istuu pöydän takana edestä, hikoilee
	_person(ci, Vector2(560, 770), 1.15, HERO, {"arms": "type", "brow": 1.0, "eye": Vector2(1, -0.5), "sweat": lt > 1.5})
	MG.wood(ci, Rect2(-100, 560, 1480, 50), Color(0.42, 0.28, 0.16), 25.0, 5)
	ci.draw_rect(Rect2(-100, 560, 1480, 50), MG.OUTLINE, false, 2.5)
	ci.draw_rect(Rect2(-100, 610, 1480, 300), Color(0.2, 0.13, 0.08))
	# Näytön selkä vasemmalla ja sen sininen valo sankarin kasvoilla
	MG.glow(ci, Vector2(520, 470), 220.0, Color(0.4, 0.6, 1.0, 0.25))
	_poly(ci, PackedVector2Array([Vector2(60, 300), Vector2(360, 280), Vector2(390, 560), Vector2(30, 560)]), Color(0.82, 0.79, 0.7), 3.0)
	for k in 6:
		ci.draw_line(Vector2(120 + k * 36, 330), Vector2(115 + k * 38, 420), Color(0.6, 0.58, 0.5), 4.0)
	_can(ci, Vector2(1040, 560), false)
	_can(ci, Vector2(1100, 560), true)
	if lt > 1.2:
		_bubble(ci, Rect2(930, 70, 330, 90), Vector2(905, 290), "Onko tuo... MINÄ?", 34)


## Rappukäytävä: ovi auki, kassi lentää, ovi paukahtaa kiinni.
func _shot_rappu(ci: CanvasItem, lt: float) -> void:
	ci.draw_rect(Rect2(-200, -200, 1680, 600), Color(0.88, 0.84, 0.72))
	ci.draw_rect(Rect2(-200, 380, 1680, 260), Color(0.35, 0.55, 0.45))
	ci.draw_line(Vector2(-200, 380), Vector2(1480, 380), Color(0.2, 0.32, 0.26), 5.0)
	# Terrazzolattia
	ci.draw_rect(Rect2(-200, 600, 1680, 400), Color(0.6, 0.58, 0.55))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 260:
		ci.draw_circle(Vector2(rng.randf_range(-200, 1480), rng.randf_range(605, 900)), rng.randf_range(1.5, 3.5),
			[Color(0.4, 0.38, 0.36), Color(0.8, 0.78, 0.74), Color(0.5, 0.3, 0.25)][k % 3])
	ci.draw_line(Vector2(-200, 600), Vector2(1480, 600), Color(0.3, 0.3, 0.3), 4.0)
	# Kaide alas vasemmalla
	for k in 8:
		ci.draw_line(Vector2(20 + k * 30, 470 + k * 30), Vector2(20 + k * 30, 640 + k * 30), Color(0.15, 0.15, 0.15), 4.0)
	ci.draw_line(Vector2(0, 450), Vector2(260, 710), Color(0.35, 0.2, 0.1), 14.0)
	# Ovi
	var door := Rect2(720, 140, 220, 460)
	ci.draw_rect(door.grow(14), Color(0.3, 0.22, 0.15))
	var closed := lt >= 3.6
	if closed:
		MG.grad_rect(ci, door, Color(0.55, 0.35, 0.2), Color(0.4, 0.24, 0.12))
		ci.draw_rect(door, MG.OUTLINE, false, 3.0)
		ci.draw_circle(door.position + Vector2(110, 120), 7.0, Color(0.85, 0.75, 0.3))  # ovisilmä
		MG.box(ci, Rect2(door.position + Vector2(55, 165), Vector2(110, 34)), Color(0.9, 0.85, 0.6), 4, 0, MG.OUTLINE, 2)
		ci.draw_string(ThemeDB.fallback_font, door.position + Vector2(55, 190), "B 12", HORIZONTAL_ALIGNMENT_CENTER, 110, 22,
			Color(0.15, 0.1, 0.05))
		ci.draw_rect(Rect2(door.position + Vector2(20, 236), Vector2(30, 46)), Color(0.85, 0.75, 0.3))  # kahva
		ci.draw_rect(Rect2(door.position + Vector2(50, 360), Vector2(120, 20)), Color(0.2, 0.18, 0.15))  # postiluukku
		if lt < 4.6:  # pöly
			var pa := 1.0 - (lt - 3.6)
			for k in 10:
				var a := TAU * k / 10.0
				ci.draw_circle(door.position + Vector2(door.size.x * (k / 9.0), door.size.y) + Vector2(cos(a), -absf(sin(a))) * (lt - 3.6) * 80.0,
					12.0 + (lt - 3.6) * 20.0, Color(0.85, 0.82, 0.75, 0.5 * pa))
	else:
		ci.draw_rect(door, Color(0.12, 0.1, 0.1))  # asunnon pimeä eteinen
		MG.glow(ci, door.position + Vector2(110, 120), 160.0, Color(1.0, 0.85, 0.5, 0.25))
		_poly(ci, PackedVector2Array([door.position + Vector2(door.size.x, 0), door.end + Vector2(70, -440), door.end + Vector2(70, 40),
			door.end]), Color(0.5, 0.32, 0.18), 3.0)  # avautunut ovilevy
		# Vaimo ovenraossa heittää
		_person(ci, door.position + Vector2(100, 470), 1.0, WIFE,
			{"arms": "throw" if lt > 0.7 and lt < 1.6 else "hips", "brow": -1.0, "eye": Vector2(-1, 0), "talk": lt < 1.0 or lt > 2.0})
	# Sankari tasanteella
	var arms := "down"
	if lt > 1.4 and lt < 3.6:
		arms = "up"
	elif lt >= 3.6:
		arms = "hold"
	_person(ci, Vector2(400, 660), 0.95, HERO, {"arms": arms, "brow": 1.0, "eye": Vector2(1, -0.3)})
	# Kassi
	var bag_p := Vector2(400, 470)
	var bag_rot := 0.0
	if lt < 0.9:
		bag_p = Vector2(-200, -200)
	elif lt < 1.7:
		var k := (lt - 0.9) / 0.8
		bag_p = Vector2(800, 380).lerp(Vector2(400, 290), k) + Vector2(0, -sin(k * PI) * 160.0)
		bag_rot = k * TAU * 0.8
		for m in 3:  # liikeviivat
			ci.draw_line(bag_p + Vector2(60 + m * 26, -20 + m * 20), bag_p + Vector2(120 + m * 26, -20 + m * 20), Color(0.2, 0.2, 0.2, 0.6), 3.0)
	elif lt < 3.6:
		bag_p = Vector2(400, 290)
	else:
		bag_p = Vector2(400, 470)
	if bag_p.x > -100:
		_bag(ci, bag_p, bag_rot)
	if lt > 0.1 and lt < 3.5:
		_bubble(ci, Rect2(880, 40, 360, 84), Vector2(860, 230), "Mene vaikka Santulle!", 32)
	if lt >= 3.6 and lt < 4.4:
		ci.draw_string(ThemeDB.fallback_font, Vector2(900, 120), "PAM!", HORIZONTAL_ALIGNMENT_LEFT, -1, 80, Color(0.9, 0.2, 0.1))


## Urheilukassi: sininen, valkoinen raita ja kahvat.
func _bag(ci: CanvasItem, c: Vector2, rot: float) -> void:
	var xf := Transform2D(rot, c)
	var pts := PackedVector2Array()
	for p in [Vector2(-70, -30), Vector2(70, -30), Vector2(80, 0), Vector2(70, 34), Vector2(-70, 34), Vector2(-80, 0)]:
		pts.append(xf * p)
	_poly(ci, pts, Color(0.15, 0.3, 0.7), 3.0)
	ci.draw_line(xf * Vector2(-76, 4), xf * Vector2(76, 4), Color(0.95, 0.95, 0.95), 6.0)
	ci.draw_line(xf * Vector2(-60, -26), xf * Vector2(60, -26), Color(0.9, 0.7, 0.2), 3.0)  # vetoketju
	for side in [-1.0, 1.0]:
		ci.draw_arc(xf * Vector2(side * 24, -34), 22.0, rot + PI, rot + TAU, 10, Color(0.08, 0.1, 0.2), 5.0)


## Puhelinkoppi sateessa: sankari luuri korvalla, Santtu vastaa.
func _shot_koppi(ci: CanvasItem, lt: float) -> void:
	_sky(ci, Color(0.04, 0.05, 0.1), Color(0.1, 0.11, 0.17))
	# Talojen siluetit
	for b in [[-200, 260, 380], [240, 300, 240], [900, 240, 420]]:
		ci.draw_rect(Rect2(b[0], b[1], b[2], 400), Color(0.06, 0.07, 0.1))
	ci.draw_rect(Rect2(-200, 590, 1680, 400), Color(0.1, 0.1, 0.12))  # märkä asfaltti
	MG.glow(ci, Vector2(640, 700), 360.0, Color(1.0, 0.8, 0.4, 0.15))
	# Koppi
	var r := Rect2(500, 120, 280, 500)
	ci.draw_rect(r, Color(0.12, 0.12, 0.14))
	MG.glow(ci, r.get_center() + Vector2(0, -120), 250.0, Color(1.0, 0.92, 0.7, 0.5))  # kopin lamppu
	ci.draw_rect(Rect2(r.position + Vector2(20, 40), Vector2(r.size.x - 40, r.size.y - 60)), Color(0.32, 0.3, 0.26))
	# Puhelin seinällä
	MG.box(ci, Rect2(r.position + Vector2(170, 180), Vector2(80, 130)), Color(0.55, 0.55, 0.58), 6, 0, MG.OUTLINE, 2)
	ci.draw_rect(Rect2(r.position + Vector2(185, 200), Vector2(50, 24)), Color(0.2, 0.35, 0.2))
	for k in 9:
		ci.draw_rect(Rect2(r.position + Vector2(186 + (k % 3) * 17, 236 + (k / 3) * 18), Vector2(12, 12)), Color(0.85, 0.85, 0.85))
	# Sankari
	_person(ci, Vector2(610, 620), 0.95, HERO, {"arms": "phone", "brow": 1.0 if lt < 3.0 else 0.0, "eye": Vector2(0.6, 0)})
	var ear := Vector2(610, 620) + Vector2(36, -300) * 0.95
	ci.draw_polyline(PackedVector2Array([ear + Vector2(0, 20), ear + Vector2(40, 90), Vector2(r.position.x + 210, r.position.y + 300)]),
		Color(0.1, 0.1, 0.1), 3.0)  # johto
	_bag(ci, Vector2(560, 590), 0.0)
	# Lasiseinät ja runko
	ci.draw_rect(Rect2(r.position + Vector2(14, 34), Vector2(r.size.x - 28, r.size.y - 50)), Color(0.75, 0.85, 1.0, 0.12))
	for k in 4:
		ci.draw_line(r.position + Vector2(40 + k * 60, 60), r.position + Vector2(10 + k * 60, 160), Color(1, 1, 1, 0.25), 3.0)
	ci.draw_rect(r, Color(0.7, 0.12, 0.1), false, 14.0)
	ci.draw_line(r.position + Vector2(0, 300), r.position + Vector2(r.size.x, 300), Color(0.7, 0.12, 0.1), 8.0)
	MG.sign(ci, Rect2(r.position + Vector2(30, -50), Vector2(r.size.x - 60, 44)), "PUHELIN", Color(0.95, 0.75, 0.15),
		Color(0.1, 0.08, 0.05), 28, Color(0.7, 0.12, 0.1))
	_rain(ci, 0.4)
	# Heijastus märällä kadulla
	ci.draw_rect(Rect2(r.position.x, 640, r.size.x, 60), Color(0.95, 0.75, 0.15, 0.12))
	if lt < 2.6:
		_bubble(ci, Rect2(780, 120, 260, 70), ear + Vector2(30, -10), "*tuut... tuut...*", 26)
	else:
		if not _fired.has("puhe_santtu"):
			_fired["puhe_santtu"] = true
			if fixed_t < 0.0:
				Sfx.speak("muu", "Santtu: No tuu sitte Paapeliin. Mutta täällä tehdään töitä.")
		_bubble(ci, Rect2(770, 80, 440, 130), ear + Vector2(30, -10), "No tuu sitte Paapeliin.\nMutta täällä tehdään töitä.", 28, "SANTTU (puhelimessa)")


## Taksi soratiellä hämärässä: männikkö, järvi välkkyy, kyläkyltti.
func _shot_taksi(ci: CanvasItem, lt: float) -> void:
	_sky(ci, Color(0.25, 0.25, 0.5), Color(0.95, 0.55, 0.35))
	ci.draw_circle(Vector2(980, 330), 46.0, Color(1.0, 0.8, 0.5, 0.8))
	MG.glow(ci, Vector2(980, 330), 200.0, Color(1.0, 0.7, 0.4, 0.4))
	# Järvi
	MG.grad_rect(ci, Rect2(-200, 360, 1680, 70), Color(0.55, 0.45, 0.6), Color(0.35, 0.35, 0.5))
	for k in 8:
		ci.draw_line(Vector2(900 + k * 9, 370 + k * 7), Vector2(1060 - k * 9, 370 + k * 7), Color(1.0, 0.75, 0.45, 0.5), 2.0)
	# Takametsä
	for k in 30:
		_pine(ci, Vector2(k * 52.0 - 180, 400 + (k % 3) * 6), 160.0 + (k * 37 % 50), Color(0.08, 0.14, 0.12))
	# Pientare ja tie
	ci.draw_rect(Rect2(-200, 440, 1680, 400), Color(0.18, 0.24, 0.12))
	_poly(ci, PackedVector2Array([Vector2(-200, 520), Vector2(1480, 500), Vector2(1480, 610), Vector2(-200, 640)]), Color(0.6, 0.5, 0.36), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 200:
		ci.draw_circle(Vector2(rng.randf_range(-200, 1480), rng.randf_range(515, 630)), rng.randf_range(1.0, 2.5), Color(0.45, 0.38, 0.28))
	# Kyläkyltti
	ci.draw_rect(Rect2(200, 400, 8, 110), Color(0.5, 0.5, 0.52))
	ci.draw_rect(Rect2(320, 400, 8, 110), Color(0.5, 0.5, 0.52))
	MG.sign(ci, Rect2(170, 360, 190, 50), "NEITTÄVÄ", Color(0.1, 0.25, 0.65), Color.WHITE, 26)
	# Taksi vasemmalta oikealle, pöly perässä
	var x := lerpf(-260.0, 1500.0, lt / 7.0)
	var y := 560.0 - (x + 200.0) / 1680.0 * 20.0
	for k in 14:
		var dx := x - 150 - k * 34
		var age := k / 14.0
		ci.draw_circle(Vector2(dx, y - 20 - sin(k * 1.3) * 10 - age * 40), 26.0 + age * 40.0, Color(0.75, 0.65, 0.5, 0.35 * (1.0 - age)))
	_taxi(ci, Vector2(x, y), lt)
	# Etualan männyt
	_pine(ci, Vector2(1180, 760), 520.0, Color(0.05, 0.09, 0.07))
	_pine(ci, Vector2(-60, 780), 600.0, Color(0.05, 0.09, 0.07))


## Taksi sivulta (valkoinen sedan, katolla keltainen TAKSI-kyltti), sankari takapenkillä.
func _taxi(ci: CanvasItem, c: Vector2, lt: float) -> void:
	var b := sin(lt * 22.0) * 2.0
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y + b)
	_poly(ci, PackedVector2Array([p.call(-150, -20), p.call(-140, -56), p.call(-70, -62), p.call(-40, -104), p.call(70, -104),
		p.call(110, -62), p.call(155, -56), p.call(160, -20), p.call(150, 0), p.call(-150, 0)]), Color(0.92, 0.92, 0.9), 3.0)
	MG.grad_rect(ci, Rect2(p.call(-148, -22), Vector2(306, 10)), Color(0.6, 0.6, 0.62), Color(0.4, 0.4, 0.42))
	_poly(ci, PackedVector2Array([p.call(-32, -96), p.call(18, -96), p.call(18, -62), p.call(-58, -62)]), Color(0.25, 0.35, 0.45), 2.0)
	_poly(ci, PackedVector2Array([p.call(26, -96), p.call(66, -96), p.call(100, -62), p.call(26, -62)]), Color(0.25, 0.35, 0.45), 2.0)
	ci.draw_circle(p.call(-10, -76), 11.0, Color(0.85, 0.7, 0.5))  # sankari takana
	ci.draw_arc(p.call(-10, -80), 11.0, PI, TAU, 8, Color(0.12, 0.16, 0.3), 6.0)
	ci.draw_circle(p.call(50, -76), 11.0, Color(0.25, 0.2, 0.15))  # kuski
	MG.box(ci, Rect2(p.call(-18, -124), Vector2(54, 20)), Color(1.0, 0.85, 0.15), 4, 0, MG.OUTLINE, 2)
	ci.draw_string(ThemeDB.fallback_font, p.call(-18, -108), "TAKSI", HORIZONTAL_ALIGNMENT_CENTER, 54, 15, Color(0.1, 0.1, 0.1))
	for wx in [-95.0, 105.0]:
		ci.draw_circle(p.call(wx, 0) - Vector2(0, b), 26.0, Color(0.08, 0.08, 0.08))
		ci.draw_circle(p.call(wx, 0) - Vector2(0, b), 13.0, Color(0.7, 0.7, 0.72))
		var a := lt * 18.0
		ci.draw_line(p.call(wx, 0) - Vector2(0, b) + Vector2(cos(a), sin(a)) * 12, p.call(wx, 0) - Vector2(0, b) - Vector2(cos(a), sin(a)) * 12,
			Color(0.4, 0.4, 0.4), 2.0)
	MG.glow(ci, p.call(160, -36), 70.0, Color(1.0, 0.95, 0.7, 0.6))  # ajovalo
	ci.draw_colored_polygon(PackedVector2Array([p.call(160, -42), p.call(420, -80), p.call(420, 20), p.call(160, -30)]),
		Color(1.0, 0.95, 0.7, 0.12))
	ci.draw_rect(Rect2(p.call(-152, -44), Vector2(8, 14)), Color(0.9, 0.1, 0.1))


## Paapelin piha hämärässä: tumma pystylautamökki, kuistin lamppu, Santtu kahvikupin kanssa, sankari kassin kanssa.
func _shot_piha(ci: CanvasItem, lt: float, still: bool) -> void:
	_sky(ci, Color(0.1, 0.12, 0.3), Color(0.5, 0.35, 0.45))
	for k in 34:
		_pine(ci, Vector2(k * 48.0 - 200, 380 + (k % 4) * 8), 230.0 + (k * 53 % 70), Color(0.06, 0.11, 0.1))
	ci.draw_rect(Rect2(-200, 420, 1680, 500), Color(0.2, 0.26, 0.14))  # nurmi
	MG.grad_rect(ci, Rect2(-200, 420, 1680, 500), Color(0.22, 0.3, 0.16), Color(0.12, 0.18, 0.1))
	# Soratie oikealle ja taksin takavalot
	_poly(ci, PackedVector2Array([Vector2(1480, 430), Vector2(1480, 470), Vector2(900, 720), Vector2(760, 720)]), Color(0.45, 0.4, 0.32), 0.0)
	if not still:
		var tl := Vector2(1150 + lt * 60.0, 520 - lt * 14.0)
		var ta := clampf(1.0 - lt / 6.0, 0.0, 1.0)
		for side in [-1.0, 1.0]:
			MG.glow(ci, tl + Vector2(side * 14, 0), 26.0, Color(1.0, 0.1, 0.05, 0.7 * ta))
			ci.draw_circle(tl + Vector2(side * 14, 0), 4.0, Color(1.0, 0.2, 0.1, ta))
		for k in 6:
			ci.draw_circle(tl + Vector2(-30 - k * 30, 10 + k * 8), 20.0 + k * 6, Color(0.6, 0.55, 0.45, 0.18 * ta))
	# Mökki
	var m := Rect2(520, 250, 520, 220)
	_poly(ci, PackedVector2Array([m.position + Vector2(-30, 0), m.position + Vector2(m.size.x + 30, 0), m.position + Vector2(m.size.x - 40, -110),
		m.position + Vector2(40, -110)]), Color(0.5, 0.51, 0.53), 3.0)  # pelti
	for k in 14:
		ci.draw_line(m.position + Vector2(40 + k * 34, -108), m.position + Vector2(-20 + k * 40, -2), Color(0.42, 0.43, 0.45), 2.0)
	ci.draw_rect(m, Color(0.24, 0.15, 0.09))
	for k in range(0, int(m.size.x), 18):
		ci.draw_line(m.position + Vector2(k, 0), m.position + Vector2(k, m.size.y), Color(0.18, 0.11, 0.06), 2.0)
	ci.draw_rect(m, MG.OUTLINE, false, 3.0)
	ci.draw_rect(Rect2(m.position + Vector2(-10, m.size.y), Vector2(m.size.x + 20, 26)), Color(0.62, 0.62, 0.6))  # sokkeli
	for wx in [60.0, 380.0]:
		var wr := Rect2(m.position + Vector2(wx, 60), Vector2(90, 80))
		ci.draw_rect(wr, Color(1.0, 0.8, 0.45))
		MG.glow(ci, wr.get_center(), 90.0, Color(1.0, 0.8, 0.4, 0.3))
		ci.draw_rect(wr, Color(0.94, 0.94, 0.9), false, 7.0)
		ci.draw_line(wr.position + Vector2(45, 0), wr.position + Vector2(45, 80), Color(0.94, 0.94, 0.9), 4.0)
	# Kuisti ja lamppu
	var pr := Rect2(m.position + Vector2(180, 90), Vector2(170, 156))
	ci.draw_rect(Rect2(pr.position + Vector2(20, 0), Vector2(70, 130)), Color(0.3, 0.2, 0.12))  # ovi
	ci.draw_rect(Rect2(pr.position + Vector2(-10, 130), Vector2(190, 26)), Color(0.4, 0.3, 0.2))  # kansi
	MG.glow(ci, pr.position + Vector2(110, 10), 110.0, Color(1.0, 0.85, 0.5, 0.45))
	ci.draw_circle(pr.position + Vector2(110, 10), 7.0, Color(1.0, 0.95, 0.7))
	# Santtu kuistilla
	var waving := lt > 3.6
	_person(ci, pr.position + Vector2(130, 132), 0.42, SANTTU, {"arms": "wave" if waving else "cup", "talk": waving and lt < 6.0})
	for k in 5:
		ci.draw_line(pr.position + Vector2(-10 + k * 47, 100), pr.position + Vector2(-10 + k * 47, 132), Color(0.94, 0.94, 0.9), 4.0)
	ci.draw_line(pr.position + Vector2(-10, 100), pr.position + Vector2(180, 100), Color(0.94, 0.94, 0.9), 5.0)
	# Halkopino ja tikkataulu
	for k in 18:
		ci.draw_circle(Vector2(1090 + (k % 6) * 22, 470 - (k / 6) * 20), 10.0, Color(0.55, 0.4, 0.25))
		ci.draw_circle(Vector2(1090 + (k % 6) * 22, 470 - (k / 6) * 20), 5.0, Color(0.75, 0.6, 0.4))
	# Sankari etualalla selin, kassi vieressä
	_person(ci, Vector2(380, 660), 0.95, HERO, {"back": true, "arms": "down"})
	_bag(ci, Vector2(250, 590), 0.0)
	if not still and lt > 4.0 and lt < 7.6:
		if not _fired.has("puhe_tervetuloa"):
			_fired["puhe_tervetuloa"] = true
			if fixed_t < 0.0:
				Sfx.speak("muu", "Santtu: Tervetuloa Paapeliin!")
		_bubble(ci, Rect2(800, 60, 330, 76), pr.position + Vector2(140, 0), "Tervetuloa Paapeliin!", 30)


## Nimiruutu Paapelin pihan päällä.
func _shot_nimi(ci: CanvasItem, lt: float) -> void:
	_shot_piha(ci, 8.0, true)
	ci.draw_rect(Rect2(-200, -200, 1680, 1120), Color(0.02, 0.02, 0.05, 0.6))
	var a := clampf(lt / 1.2, 0.0, 1.0)
	var font := ThemeDB.fallback_font
	ci.draw_string(font, Vector2(4, 304), "NORMIPÄIVÄ", HORIZONTAL_ALIGNMENT_CENTER, W, 120, Color(0, 0, 0, 0.6 * a))
	ci.draw_string(font, Vector2(0, 300), "NORMIPÄIVÄ", HORIZONTAL_ALIGNMENT_CENTER, W, 120, Color(1.0, 0.8, 0.2, a))
	ci.draw_string(font, Vector2(0, 360), "V A A L A S S A", HORIZONTAL_ALIGNMENT_CENTER, W, 34, Color(0.9, 0.9, 0.9, a))
	var a2 := clampf((lt - 1.0) / 1.0, 0.0, 1.0)
	ci.draw_string(font, Vector2(0, 430), "Elämä takaisin uomilleen", HORIZONTAL_ALIGNMENT_CENTER, W, 30, Color(1, 0.95, 0.85, a2))
