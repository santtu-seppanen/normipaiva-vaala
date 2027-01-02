extends Control
## Vihkon merkki rannekellon vieressä: päiväkirjassa on lukematonta. Korvaa ruututekstin "Päiväkirjaan (O) tuli uutta"
## (docs/tarinan-ohjaus.md). main.gd _paivakirja_uutta näyttää, päiväkirjan avaaminen (journal.gd _luettu) piilottaa.
## Uusi merkintä heiluttaa vihkoa hetken; näppäin lukee hatussa vihkon alla (kosketuksella ei, napit ovat ruudulla).

const Nappain := preload("res://scripts/nappain.gd")
const SIZE := Vector2(38, 70)
const KANSI := Color(0.16, 0.24, 0.36)
const SELKA := Color(0.1, 0.15, 0.24)
const PAPERI := Color(0.94, 0.91, 0.82)
const PISTE := Color(0.95, 0.35, 0.15)
const HEILU_S := 2.5

var _heilu := 0.0
var _hattu: Control
var _napin := ""


func _ready() -> void:
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func uutta() -> void:
	visible = true
	_heilu = HEILU_S


func luettu() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_heilu = maxf(_heilu - delta, 0.0)
	var n := "" if Touch.active else Settings.napin_nimi("journal")
	if n == "—":
		n = ""
	if n != _napin:
		_napin = n
		if _hattu != null:
			_hattu.queue_free()
			_hattu = null
		if n != "":
			_hattu = Nappain.hattu(n, 20.0, 13)
			add_child(_hattu)
	if _hattu != null:
		_hattu.reset_size()
		_hattu.position = Vector2(roundf((SIZE.x - _hattu.size.x) / 2.0), SIZE.y - 22.0)
	queue_redraw()


func _draw() -> void:
	var k := _heilu / HEILU_S
	draw_set_transform(Vector2(SIZE.x / 2.0, 24.0), sin(_heilu * 14.0) * 0.22 * k, Vector2.ONE * (1.0 + 0.2 * k))
	draw_rect(Rect2(-13, -18, 28, 38), Color(0, 0, 0, 0.4))  # varjo
	draw_rect(Rect2(-12, -17, 27, 36), PAPERI)
	draw_rect(Rect2(-14, -19, 27, 37), KANSI)
	draw_rect(Rect2(-14, -19, 6, 37), SELKA)
	draw_rect(Rect2(-5, -12, 14, 9), PAPERI)
	draw_line(Vector2(-3, -9), Vector2(7, -9), SELKA, 1.0)
	draw_line(Vector2(-3, -6), Vector2(4, -6), SELKA, 1.0)
	draw_circle(Vector2(12, -18), 6.5, Color.WHITE)
	draw_circle(Vector2(12, -18), 5.0, PISTE)
