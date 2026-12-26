extends Control
## Bingosalin numerotaulu: 75 lamppukenttää viidessä rivissä (B, I, N, G, O) ja viimeisin numero isona. Piirretään SubViewportiin, jonka
## kuva hehkuu taulun lasissa (bingopinta.gdshader). Piirretään uudelleen vain, kun numero syttyy.

const Kyltit := preload("res://scripts/kyltit.gd")
const KOKO := Vector2(1980, 800)
const TAULU := Vector2(3.3, 3.3 * 800.0 / 1980.0)  # m
const KIRJAIMET := "BINGO"
const X0 := 150.0
const Y0 := 118.0
const KENTTA := Vector2(92, 128)

var huudetut := {}
var viimeisin := 0
var valke := 0.0  # uusin numero välähtää
var vp: SubViewport
var _f: Font
var _b: Font


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f = Kyltit.fontti()
	_b = Kyltit.fontti("lihava")


static func luo(p: Node) -> Control:
	var v := SubViewport.new()
	v.name = "Numerotaulu"
	v.size = Vector2i(KOKO)
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r: Control = load("res://scripts/bingo_taulu.gd").new()
	r.vp = v
	v.add_child(r)
	p.add_child(v)
	return r


static func nimi(n: int) -> String:
	return "%s %d" % [KIRJAIMET[(n - 1) / 15], n]


func tyhjenna() -> void:
	huudetut.clear()
	viimeisin = 0
	_paivita()


func syty(n: int) -> void:
	huudetut[n] = true
	viimeisin = n
	valke = 1.0
	_paivita()


func askel(delta: float) -> void:
	if valke > 0.0:
		valke = maxf(0.0, valke - delta * 1.6)
		_paivita()


func _paivita() -> void:
	queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _teksti(c: Vector2, t: String, f: Font, koko: int, vari: Color) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
	draw_string(f, c + Vector2(-w / 2.0, koko * 0.355), t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, vari)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color(0.045, 0.04, 0.05))
	draw_rect(Rect2(0, 0, KOKO.x, 92), Color(0.10, 0.03, 0.03))
	draw_string(_b, Vector2(44, 68), "CITY BINGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 62, Color(1.0, 0.30, 0.16))
	draw_string(_f, Vector2(900, 64), "HUUDETTU  %d / 75" % huudetut.size(), HORIZONTAL_ALIGNMENT_RIGHT, 620, 46, Color(1.0, 0.62, 0.30))
	for r in 5:
		var y := Y0 + r * KENTTA.y
		draw_rect(Rect2(30, y + 8, 98, KENTTA.y - 16), Color(0.62, 0.07, 0.05))
		_teksti(Vector2(79, y + KENTTA.y / 2.0), KIRJAIMET[r], _b, 84, Color(1.0, 0.88, 0.72))
		for c in 15:
			var n := r * 15 + c + 1
			var q := Rect2(X0 + c * KENTTA.x + 5, y + 8, KENTTA.x - 10, KENTTA.y - 16)
			var on := huudetut.has(n)
			var kirkas := Color(1.0, 0.80, 0.36)
			if on and n == viimeisin:
				kirkas = Color(1.0, 0.80, 0.36).lerp(Color(1.0, 1.0, 0.94), 0.55 + 0.45 * valke)
			draw_rect(q, kirkas if on else Color(0.085, 0.08, 0.085))
			if on:  # lampun valo keskellä vahvempi
				draw_rect(q.grow(-9), Color(1.0, 0.95, 0.74, 0.45))
			else:
				draw_rect(q, Color(0.17, 0.16, 0.165), false, 3.0)
			_teksti(q.get_center(), str(n), _b, 60, Color(0.10, 0.05, 0.02) if on else Color(0.36, 0.34, 0.35))
	# Viimeisin numero
	var v := Rect2(1566, Y0 + 8, 384, 5.0 * KENTTA.y - 16)
	draw_rect(v, Color(0.02, 0.02, 0.022))
	draw_rect(v, Color(0.30, 0.28, 0.28), false, 6.0)
	_teksti(Vector2(v.get_center().x, v.position.y + 52), "VIIMEISIN", _f, 42, Color(1.0, 0.62, 0.30))
	if viimeisin > 0:
		var c := Color(1.0, 0.30, 0.14).lerp(Color(1.0, 0.86, 0.7), valke * 0.7)
		_teksti(Vector2(v.get_center().x, v.position.y + 205), KIRJAIMET[(viimeisin - 1) / 15], _b, 230, c)
		_teksti(Vector2(v.get_center().x, v.position.y + 450), str(viimeisin), _b, 270, c)
