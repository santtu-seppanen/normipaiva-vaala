extends Control
## Bingon pelilippu: kolme 5 x 5 -ruudukkoa vierekkäin samalla liuskalla. Piirretään SubViewportiin, jonka kuva on paperin pinnassa
## (bingopinta.gdshader). Leimat (bingotussi) ovat omalla kertovalla tasollaan (bingomuste.gdshader).
## Paperin mitat metreinä: LIPPU; ruudun keskikohta paperin kehyksessä (+X oikealle, +Z pelaajaan): piste().

const Kyltit := preload("res://scripts/kyltit.gd")
const MUSTE := preload("res://shaders/bingomuste.gdshader")

const PXM := 4800.0  # px / m
const KOKO := Vector2(2064, 812)
const LIPPU := Vector2(2064.0 / 4800.0, 812.0 / 4800.0)
const RUUTU := 118.0
const KORTTEJA := 3
const REUNA := 60.0
const VALI := (2064.0 - 2.0 * REUNA - 3.0 * 5.0 * RUUTU) / 2.0
const Y0 := 152.0  # ruudukon yläreuna
const LEIMA_R := 60.0
const KIRJAIMET := "BINGO"
## Painoväri kierroksittain: [painoväri, paperin sävy]
const VARIT := [[Color(0.10, 0.24, 0.58), Color(0.985, 0.965, 0.90)], [Color(0.06, 0.40, 0.24), Color(0.95, 0.97, 0.90)], [Color(0.55, 0.20, 0.42), Color(0.985, 0.94, 0.93)]]

var kortit: Array = []  # 3 x 25 numeroa riveittäin
var kierros := 0
var sarja := 427
var leimat: Array = []  # {"p": Vector2 px, "siemen", "ika", "maara"}
var vp: SubViewport
var _muste: Control
var _f: Font
var _b: Font
var _tyhja: ImageTexture


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f = Kyltit.fontti()
	_b = Kyltit.fontti("lihava")
	var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
	im.fill(Color.WHITE)
	_tyhja = ImageTexture.create_from_image(im)
	_muste = Control.new()
	_muste.size = KOKO
	var m := ShaderMaterial.new()
	m.shader = MUSTE
	_muste.material = m
	_muste.draw.connect(_piirra_leimat)
	add_child(_muste)


## Uusi lippu omaan näkymäänsä p:n lapseksi.
static func luo(p: Node) -> Control:
	var v := SubViewport.new()
	v.name = "Pelilippu"
	v.size = Vector2i(KOKO)
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var r: Control = load("res://scripts/bingo_lippu.gd").new()
	r.vp = v
	v.add_child(r)
	p.add_child(v)
	return r


static func ruutu(k: int, r: int, c: int) -> Rect2:
	return Rect2(REUNA + k * (5.0 * RUUTU + VALI) + c * RUUTU, Y0 + r * RUUTU, RUUTU, RUUTU)


## Kuvapiste paperin kehykseen (m) ja takaisin.
static func metreina(px: Vector2) -> Vector3:
	return Vector3((px.x - KOKO.x / 2.0) / PXM, 0.0, (px.y - KOKO.y / 2.0) / PXM)


static func pikseleina(p: Vector3) -> Vector2:
	return Vector2(p.x * PXM + KOKO.x / 2.0, p.z * PXM + KOKO.y / 2.0)


static func piste(k: int, r: int, c: int) -> Vector3:
	return metreina(ruutu(k, r, c).get_center())


## Ruutu, johon paperin kohta (m) osuu: [kortti, rivi, sarake] tai tyhjä. vara = ruudun reunan yli sallittu matka (px).
static func osuma(p: Vector3, vara := 0.0) -> Array:
	var q := pikseleina(p)
	for k in KORTTEJA:
		var a := ruutu(k, 0, 0).position
		var g := Rect2(a, Vector2(5, 5) * RUUTU)
		if g.grow(vara).has_point(q):
			return [k, clampi(int((q.y - a.y) / RUUTU), 0, 4), clampi(int((q.x - a.x) / RUUTU), 0, 4)]
	return []


func uusi(k: Array, n: int) -> void:
	kortit = k
	kierros = n
	leimat.clear()
	paivita()


func leimaa(p: Vector3, siemen: float) -> void:
	leimat.append({"p": pikseleina(p), "siemen": siemen, "ika": 0.0, "maara": 0.86 + 0.2 * siemen})
	paivita()


func paivita() -> void:
	queue_redraw()
	_muste.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## Joka ruutu: musteen leviäminen ja kynän liike piirtyvät vain, kun jokin muuttuu.
func askel(delta: float) -> void:
	var muuttui := false
	for l: Dictionary in leimat:
		if l.ika < 0.35:
			l.ika += delta
			muuttui = true
	if muuttui:
		_muste.queue_redraw()
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _teksti(c: Vector2, t: String, f: Font, koko: int, vari: Color) -> void:
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x
	draw_string(f, c + Vector2(-w / 2.0, koko * 0.355), t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, vari)


func _draw() -> void:
	var v: Color = VARIT[kierros % VARIT.size()][0]
	var paperi: Color = VARIT[kierros % VARIT.size()][1]
	draw_rect(Rect2(Vector2.ZERO, KOKO), paperi)
	# Pohjakuvio: vinot hiusviivat, kuten arvolipuissa
	for i in 150:
		var x := i * 26.0 - 900.0
		draw_line(Vector2(x, KOKO.y), Vector2(x + KOKO.y, 0), Color(v, 0.07), 2.0)
	draw_string(_b, Vector2(REUNA, 47), "CITY BINGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, v)
	draw_string(_f, Vector2(REUNA + 290, 46), "KAJAANI", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, v)
	_teksti(Vector2(KOKO.x / 2.0, 34), "PELILIPPU  ·  KIERROS %d" % (kierros + 1), _b, 32, v)
	draw_string(_f, Vector2(KOKO.x - REUNA - 500, 46), "Sarja K  N:o %05d" % (sarja * 10 + kierros), HORIZONTAL_ALIGNMENT_RIGHT, 500, 30, Color(0.72, 0.12, 0.10))
	for k in KORTTEJA:
		var a := ruutu(k, 0, 0).position
		var g := Rect2(a, Vector2(5, 5) * RUUTU)
		if k > 0:  # repäisyviiva korttien välissä
			var x := a.x - VALI / 2.0
			for i in 34:
				draw_circle(Vector2(x, 12 + i * 24.0), 3.6, Color(v, 0.45))
		# Kirjainpalkki ja ruudukko yhden värin painatuksena
		draw_rect(Rect2(a.x - 6, 64, g.size.x + 12, Y0 - 64 + 2), v)
		for c in 5:
			_teksti(Vector2(a.x + (c + 0.5) * RUUTU, 64 + (Y0 - 64) / 2.0), KIRJAIMET[c], _b, 74, paperi.lightened(0.4))
		draw_rect(g, Color(1, 1, 1, 0.55))
		for c in 5:
			if c % 2 == 1:
				draw_rect(Rect2(a.x + c * RUUTU, a.y, RUUTU, g.size.y), Color(v, 0.07))
		for i in 6:
			var l := 7.0 if i % 5 == 0 else 3.0
			draw_line(a + Vector2(i * RUUTU, -l / 2.0), a + Vector2(i * RUUTU, g.size.y + l / 2.0), v, l)
			draw_line(a + Vector2(-l / 2.0, i * RUUTU), a + Vector2(g.size.x + l / 2.0, i * RUUTU), v, l)
		if k < kortit.size():
			for i in 25:
				_teksti(ruutu(k, i / 5, i % 5).get_center(), str(kortit[k][i]), _b, 68, Color(0.07, 0.07, 0.10))
		draw_string(_f, Vector2(a.x, KOKO.y - 24), "Kortti %s" % ["A", "B", "C"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 27, v)
		draw_string(_f, Vector2(a.x, KOKO.y - 24), "N:o %04d" % (1207 + k * 311 + kierros * 97), HORIZONTAL_ALIGNMENT_RIGHT, g.size.x, 27, Color(0.72, 0.12, 0.10))


func _piirra_leimat() -> void:
	for l: Dictionary in leimat:
		_muste.draw_set_transform(l.p, float(l.siemen) * TAU, Vector2.ONE)
		_muste.draw_texture_rect(_tyhja, Rect2(-LEIMA_R, -LEIMA_R, LEIMA_R * 2.0, LEIMA_R * 2.0), false,
			Color(l.siemen, clampf(float(l.ika) / 0.3, 0.0, 1.0), l.maara))
	_muste.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
