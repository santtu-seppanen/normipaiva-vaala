extends CanvasLayer
## Lottokupongin täyttö K-Marketin Veikkaus-pisteellä (#111 idea 9): lähikuva pöydästä, jolla on Lotto-kuponki
## (numerot 1–39, valitaan 7) ja lyijykynä narussa. Puhdas 2D-näkymä: ei hahmoja eikä paikkaa, vain pöydän pinta.
## WASD/nuolet liikuttaa kynää, E rastittaa tai poistaa, Q pikapoiminta, F valmis (7 numeroa) tai peru.
## Hiirellä voi myös napsauttaa ruutua. finished(rivi): 7 numeroa nousevassa järjestyksessä tai [] (peruttu).

signal finished(rivi: Array)

const MG := preload("res://scripts/mg_draw.gd")

const N := 39
const PICK := 7
const COLS := 8

var bot := false  # testi: ohjaus bot_*-kutsuilla
var _sel: Array[int] = []
var _cur := 0  # kursorin ruutu 0..N-1
var _ui: Control
var _keys: Control
var _font: Font
var _marks := {}  # numero -> rastin satunnaiskulma (käsin vedetty rasti)
var _pulse := 0.0
var _shake := 0.0
var _done := false


func _ready() -> void:
	layer = 8
	_font = ThemeDB.fallback_font
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.draw.connect(_draw_ui)
	_ui.gui_input.connect(_on_gui)
	add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)


func _process(delta: float) -> void:
	_pulse += delta
	_shake = maxf(0.0, _shake - delta * 3.0)
	if not bot and not _done:
		if Input.is_action_just_pressed("left"):
			_move(-1, 0)
		if Input.is_action_just_pressed("right"):
			_move(1, 0)
		if Input.is_action_just_pressed("forward"):
			_move(0, -1)
		if Input.is_action_just_pressed("back"):
			_move(0, 1)
		if Input.is_action_just_pressed("interact"):
			toggle(_cur + 1)
		if Input.is_action_just_pressed("bell"):
			quick_pick()
		if Input.is_action_just_pressed("mount"):
			confirm()
	var done_txt := "valmis" if _sel.size() == PICK else "peru"
	_keys.set_text("%s %s kynä   %s rasti   %s pikapoiminta   %s %s" % [Settings.pair("left", "right"), Settings.pair("forward", "back"),
		Settings.cap("interact"), Settings.cap("bell"), Settings.cap("mount"), done_txt])
	_ui.queue_redraw()


func _move(dx: int, dy: int) -> void:
	var c := _cur % COLS + dx
	var r := _cur / COLS + dy
	var rows := ceili(float(N) / COLS)
	c = posmod(c, COLS)
	r = posmod(r, rows)
	_cur = mini(r * COLS + c, N - 1)
	Sfx.nappi("liike")


## Rasti numeroon n (1..39) tai pois. Kahdeksatta ei voi rastittaa.
func toggle(n: int) -> void:
	if _done or n < 1 or n > N:
		return
	_cur = n - 1
	if n in _sel:
		_sel.erase(n)
		_marks.erase(n)
		Sfx.play("cloth", -10.0, 1.4)
	elif _sel.size() < PICK:
		_sel.append(n)
		_marks[n] = randf_range(-0.25, 0.25)
		Sfx.play("cloth", -6.0, 1.8)  # kynän raapaisu
	else:
		_shake = 1.0
		Sfx.palaute("virhe", -4.0)


func quick_pick() -> void:
	if _done:
		return
	var pool: Array[int] = []
	for i in N:
		if not (i + 1) in _sel:
			pool.append(i + 1)
	pool.shuffle()
	while _sel.size() < PICK:
		var n: int = pool.pop_back()
		_sel.append(n)
		_marks[n] = randf_range(-0.25, 0.25)
	Sfx.play("rattle", -8.0, 1.6)


func confirm() -> void:
	if _done:
		return
	_done = true
	var r: Array = []
	if _sel.size() == PICK:
		r = _sel.duplicate()
		r.sort()
		Sfx.nappi("valinta")
	finished.emit(r)
	queue_free()


func selected() -> Array:
	var r: Array = _sel.duplicate()
	r.sort()
	return r


# --- Piirto -----------------------------------------------------------------------------------------------------

func _layout() -> Dictionary:
	var sz := _ui.size
	var w := minf(minf(sz.x * 0.5, 620.0), (sz.y - 72.0) / 1.08)  # näppäinohje jää kupongin alapuolelle (V-751)
	var h := w * 1.08
	var pos := Vector2((sz.x - w) / 2.0 - 40.0, 14.0)
	var grid := Rect2(pos + Vector2(w * 0.08, h * 0.27), Vector2(w * 0.84, h * 0.5))
	return {"paper": Rect2(pos, Vector2(w, h)), "grid": grid, "cell": Vector2(grid.size.x / COLS, grid.size.y / ceili(float(N) / COLS))}


func _cell_rect(i: int, L: Dictionary) -> Rect2:
	var g: Rect2 = L.grid
	var c: Vector2 = L.cell
	return Rect2(g.position + Vector2(i % COLS, i / COLS) * c + c * 0.12, c * 0.76)


func _on_gui(ev: InputEvent) -> void:
	if bot or _done:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var L := _layout()
		for i in N:
			if _cell_rect(i, L).has_point(ev.position):
				toggle(i + 1)
				return


func _draw_ui() -> void:
	var ci := _ui
	var sz := ci.size
	# Pöytä: puuta, valo ylhäältä, reunat tummuvat.
	MG.wood(ci, Rect2(Vector2.ZERO, sz), Color(0.55, 0.36, 0.2), 90.0, 7, true)
	ci.draw_rect(Rect2(0, 0, sz.x, sz.y * 0.12), Color(0, 0, 0, 0.18))
	ci.draw_rect(Rect2(0, sz.y * 0.9, sz.x, sz.y * 0.1), Color(0, 0, 0, 0.22))
	var L := _layout()
	var paper: Rect2 = L.paper
	var off := Vector2(sin(_pulse * 40.0) * 4.0 * _shake, 0)
	paper.position += off
	# Varjo ja paperi (vaalea yläreuna, hieman kellertävä alareuna).
	ci.draw_rect(Rect2(paper.position + Vector2(10, 12), paper.size), Color(0, 0, 0, 0.3))
	MG.grad_rect(ci, paper, Color(0.99, 0.98, 0.94), Color(0.93, 0.91, 0.82))
	ci.draw_rect(paper, Color(0.55, 0.5, 0.4), false, 1.5)
	# Ylälaita: Veikkauksen sininen nauha ja LOTTO-logo.
	var head := Rect2(paper.position, Vector2(paper.size.x, paper.size.y * 0.16))
	MG.grad_rect(ci, head, Color(0.12, 0.3, 0.68), Color(0.06, 0.18, 0.48))
	ci.draw_string(_font, head.position + Vector2(24, head.size.y * 0.68), "LOTTO", HORIZONTAL_ALIGNMENT_LEFT, -1, int(head.size.y * 0.55),
		Color(1.0, 0.85, 0.15))
	ci.draw_string(_font, head.position + Vector2(head.size.x * 0.45, head.size.y * 0.42), "VEIKKAUS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18,
		Color(1, 1, 1, 0.9))
	ci.draw_string(_font, head.position + Vector2(head.size.x * 0.45, head.size.y * 0.75), "7 numeroa · arvonta lauantaina", HORIZONTAL_ALIGNMENT_LEFT,
		-1, 15, Color(1, 1, 1, 0.85))
	ci.draw_string(_font, paper.position + Vector2(paper.size.x * 0.08, paper.size.y * 0.235), "RIVI A   Merkitse 7 numeroa ruksilla",
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.2, 0.2, 0.35))
	# Ruudukko: punertavat ruudut ja numerot, rastit lyijykynällä.
	for i in N:
		var r := _cell_rect(i, L)
		r.position += off
		var n := i + 1
		ci.draw_rect(r, Color(1.0, 0.93, 0.9))
		ci.draw_rect(r, Color(0.8, 0.25, 0.2), false, 1.5)
		ci.draw_string(_font, r.position + Vector2(0, r.size.y * 0.68), str(n), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(r.size.y * 0.48),
			Color(0.75, 0.2, 0.15))
		if _marks.has(n):
			var a: float = _marks[n]
			var c := r.get_center()
			var d := r.size * 0.42
			var gr := Color(0.18, 0.18, 0.2, 0.92)
			ci.draw_line(c + Vector2(-d.x, -d.y).rotated(a), c + Vector2(d.x, d.y).rotated(a), gr, 3.5)
			ci.draw_line(c + Vector2(d.x, -d.y).rotated(a), c + Vector2(-d.x, d.y).rotated(a), gr, 3.0)
	# Valitut numerot ja laskuri alalaidassa.
	var by := paper.position.y + paper.size.y * 0.82
	ci.draw_string(_font, Vector2(paper.position.x + paper.size.x * 0.08, by), "Valittu %d / %d" % [_sel.size(), PICK],
		HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.2, 0.3) if _sel.size() < PICK else Color(0.1, 0.5, 0.2))
	var s := selected()
	for k in s.size():
		var bc := Vector2(paper.position.x + paper.size.x * 0.12 + k * paper.size.x * 0.11, by + 40)
		MG.ball(ci, bc, 19.0, Color(0.97, 0.97, 0.95), 0.6)
		ci.draw_arc(bc, 19.0, 0, TAU, 24, Color(0.3, 0.3, 0.35), 1.5)
		ci.draw_string(_font, bc + Vector2(-19, 7), str(s[k]), HORIZONTAL_ALIGNMENT_CENTER, 38, 20, Color(0.1, 0.1, 0.15))
	ci.draw_string(_font, Vector2(paper.end.x - 190, by), "Hinta 1,00 mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.3, 0.3, 0.35))
	# Lyijykynä kursorin kohdalla: keltainen runko, kärki ruudussa, kumi ja varjo.
	var cr := _cell_rect(_cur, L)
	cr.position += off
	ci.draw_rect(cr.grow(3.0), Color(0.1, 0.4, 0.9, 0.55 + 0.25 * sin(_pulse * 6.0)), false, 3.0)
	var tip := cr.get_center() + Vector2(cr.size.x * 0.18, cr.size.y * 0.12)
	var dir := Vector2(1.0, -0.75).normalized()
	var tail := tip + dir * 170.0
	ci.draw_line(tip + Vector2(14, 16), tail + Vector2(14, 16), Color(0, 0, 0, 0.22), 16.0)  # varjo
	ci.draw_line(tip + dir * 22.0, tail, Color(0.98, 0.78, 0.15), 15.0)
	ci.draw_line(tip + dir * 22.0 + dir.orthogonal() * 4.0, tail + dir.orthogonal() * 4.0, Color(1.0, 0.9, 0.45), 4.0)  # kiilto
	ci.draw_colored_polygon(PackedVector2Array([tip, tip + dir * 22.0 + dir.orthogonal() * 7.5, tip + dir * 22.0 - dir.orthogonal() * 7.5]),
		Color(0.93, 0.8, 0.62))
	ci.draw_circle(tip + dir * 3.0, 3.0, Color(0.2, 0.2, 0.22))
	ci.draw_line(tail, tail + dir * 12.0, Color(0.75, 0.75, 0.78), 15.0)  # holkki
	ci.draw_line(tail + dir * 12.0, tail + dir * 30.0, Color(0.95, 0.55, 0.6), 15.0)  # kumi
	# Kynän naru kiinni pöydän reunaan.
	var knot := Vector2(sz.x - 30, sz.y * 0.2)
	var prev := tail + dir * 30.0
	for k in 12:
		var t := float(k + 1) / 12.0
		var q := prev.lerp(knot, 1.0 / (12 - k)) + Vector2(0, sin(t * PI) * 12.0)
		ci.draw_line(prev, q, Color(0.85, 0.85, 0.8), 2.0)
		prev = q
