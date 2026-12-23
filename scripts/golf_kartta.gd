extends Control
## Esan käsin piirtämä ratakartta ruutupaperilla (golf_kohtaus.gd talkoot). Viivat tulevat radan omista mitoista
## (golf_rata.gd NEITTAVA) ja kartan lammesta, joten piirros vastaa oikeaa kenttää. u = piirretty osuus 0..1.

const Rata := preload("res://scripts/golf_rata.gd")
const Mokki := preload("res://scripts/mokki.gd")

const KOKO := Vector2(1200, 800)
const KYNA := Color(0.16, 0.17, 0.22)
const PUNA := Color(0.72, 0.16, 0.12)
const SINI := Color(0.16, 0.30, 0.58)
const LYIJY := Color(0.36, 0.37, 0.40)

var u := 1.0:
	set(v):
		u = v
		queue_redraw()
var _fontti: Font = ThemeDB.fallback_font
var _lampi := PackedVector2Array()
var _navetta: Array = []


func _init() -> void:
	size = KOKO
	var data: Dictionary = Mokki.map_data()
	for w in data.water:  # kakkosen lampi: vesialue, jonka keskikohta on tiin ja griinin välissä
		var c := Vector2.ZERO
		var pts: PackedVector2Array = PackedVector2Array(w)
		for q in pts:
			c += q / pts.size()
		if c.distance_to(Vector2(-585, 380)) < 45.0:
			_lampi = pts
	for b in data.buildings:
		var pts := PackedVector2Array(b.poly)
		var c := Vector2.ZERO
		for q in pts:
			c += q / pts.size()
		if c.x > -735.0 and c.x < -405.0 and c.y > 268.0 and c.y < 430.0:
			_navetta.append(pts)


## Paikallinen kehys paperille. Paperi on kiertämättä: +X oikealle, +Z alas.
func _p(q: Vector2) -> Vector2:
	return Vector2(remap(q.x, -735.0, -405.0, 90.0, 1110.0), remap(q.y, 262.0, 440.0, 130.0, 680.0))


func _t(q: Vector2, s: String, koko: int, vari: Color, kulma := 0.0) -> void:
	draw_set_transform(q, kulma, Vector2.ONE)
	draw_string(_fontti, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, koko, vari)
	draw_set_transform(Vector2.ZERO)


## Käsivaralta vedetty viiva: pieni huojunta, piirretään osuuteen o asti.
func _viiva(pts: PackedVector2Array, o: float, vari: Color, paksu := 3.5, siemen := 0) -> void:
	if o <= 0.0 or pts.size() < 2:
		return
	var ulos := PackedVector2Array()
	var yht := 0.0
	for i in pts.size() - 1:
		yht += pts[i].distance_to(pts[i + 1])
	var jaljella := yht * minf(o, 1.0)
	var s := 0.0
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		var n := maxi(int(d / 14.0), 1)
		for k in n:
			var q := pts[i].lerp(pts[i + 1], float(k) / n)
			var x := s + d * k / n
			if x > jaljella:
				break
			ulos.append(q + Vector2(sin(x * 0.045 + siemen) * 2.0 + sin(x * 0.17 + siemen * 3) * 0.8, cos(x * 0.05 + siemen * 2) * 2.0))
		s += d
	if ulos.size() >= 2:
		draw_polyline(ulos, vari, paksu, true)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color(0.93, 0.90, 0.80))
	for x in range(0, int(KOKO.x), 30):
		draw_line(Vector2(x, 0), Vector2(x, KOKO.y), Color(0.55, 0.65, 0.78, 0.35), 1.5)
	for y in range(0, int(KOKO.y), 30):
		draw_line(Vector2(0, y), Vector2(KOKO.x, y), Color(0.55, 0.65, 0.78, 0.35), 1.5)
	# Taitokset, kahvikupin rengas ja reunojen tummuma.
	for x: float in [400.0, 800.0]:
		draw_line(Vector2(x, 0), Vector2(x, KOKO.y), Color(0.45, 0.38, 0.25, 0.30), 5.0)
		draw_line(Vector2(x + 4, 0), Vector2(x + 4, KOKO.y), Color(1, 1, 1, 0.45), 3.0)
	draw_line(Vector2(0, 400), Vector2(KOKO.x, 400), Color(0.45, 0.38, 0.25, 0.26), 5.0)
	draw_arc(Vector2(1010, 640), 74.0, 0.3, 5.9, 48, Color(0.45, 0.28, 0.12, 0.30), 9.0, true)
	draw_arc(Vector2(1010, 640), 70.0, 1.0, 4.2, 40, Color(0.45, 0.28, 0.12, 0.22), 5.0, true)
	_t(Vector2(70, 84), "NEITTÄVÄ GOLF", 58, KYNA, -0.012)
	_t(Vector2(70, 752), "mittakaava: suunnilleen", 28, LYIJY, 0.008)
	# Ympäristö valmiina: lampi, navetta ja muut rakennukset, metsä, pohjoisnuoli.
	if not _lampi.is_empty():
		var l := PackedVector2Array()
		for q in _lampi:
			l.append(_p(q))
		l.append(l[0])
		_viiva(l, 1.0, SINI, 4.0, 3)
		var c := Vector2.ZERO
		for q in l:
			c += q / l.size()
		for k in 3:
			_viiva(PackedVector2Array([c + Vector2(-34, -14 + k * 16), c + Vector2(-12, -20 + k * 16), c + Vector2(10, -14 + k * 16), c + Vector2(32, -20 + k * 16)]), 1.0, SINI, 2.5, k)
		_t(c + Vector2(-46, 56), "LAMPI", 26, SINI)
	for b: PackedVector2Array in _navetta:
		var l := PackedVector2Array()
		for q in b:
			l.append(_p(q))
		l.append(l[0])
		_viiva(l, 1.0, KYNA, 3.5, 9)
	_t(Vector2(888, 214), "NAVETTA", 28, KYNA)
	_t(Vector2(888, 242), "(ei saa osua)", 22, LYIJY)
	for q: Vector2 in [Vector2(-700, 300), Vector2(-684, 306), Vector2(-668, 296), Vector2(-650, 304), Vector2(-632, 298), Vector2(-560, 420), Vector2(-545, 428), Vector2(-527, 420),
			Vector2(-600, 425), Vector2(-616, 418), Vector2(-486, 424), Vector2(-470, 430), Vector2(-716, 322)]:
		var r := _p(q)
		_viiva(PackedVector2Array([r + Vector2(-13, 14), r + Vector2(0, -20), r + Vector2(13, 14), r + Vector2(-13, 14)]), 1.0, LYIJY, 2.5, int(q.x))
	var o := Mokki.to_map2(Vector2(-570, 350))
	var n := (Mokki.to_local2(o + Vector2(0, -10)) - Mokki.to_local2(o)).normalized()
	var nq := Vector2(1120, 90)
	_viiva(PackedVector2Array([nq - n * 38, nq + n * 38, nq + n * 18 + n.orthogonal() * 12]), 1.0, KYNA, 4.0)
	_t(nq + n * 58 + Vector2(-8, 10), "P", 30, KYNA)
	# Suden jälki metsän laidassa: Esa merkkaa kaiken, minkä näkee.
	var s := _p(Vector2(-640, 412))
	if u > 0.93:
		draw_circle(s, 9.0, LYIJY)
		for k in 4:
			draw_circle(s + Vector2.from_angle(-PI / 2.0 + (k - 1.5) * 0.5) * 17.0, 4.5, LYIJY)
		_t(s + Vector2(26, 8), "ei koira", 24, LYIJY, -0.03)
	# Väylät vuorotellen.
	for i in 3:
		var v: Dictionary = Rata.NEITTAVA.vaylat[i]
		var o2 := clampf(u * 3.4 - i * 1.0, 0.0, 1.0)
		if o2 <= 0.0:
			continue
		var keski := PackedVector2Array([v.tii])
		for q: Vector2 in v.linja:
			keski.append(q)
		keski.append(v.kuppi)
		for sivu: float in [-1.0, 1.0]:
			var reuna := PackedVector2Array()
			for k in keski.size():
				var t := (keski[mini(k + 1, keski.size() - 1)] - keski[maxi(k - 1, 0)]).normalized()
				reuna.append(_p(keski[k] + t.orthogonal() * sivu * float(v.leveys) * (0.35 if k == 0 else 0.62)))
			_viiva(reuna, o2 * 1.25, KYNA, 3.0, i * 5 + int(sivu))
		var g := _p(v.kuppi)
		if o2 > 0.75:
			var keha := PackedVector2Array()
			for k in 21:
				keha.append(g + Vector2.from_angle(TAU * k / 20.0) * Vector2(30, 27))
			_viiva(keha, 1.0, KYNA, 3.5, i)
			draw_line(g, g + Vector2(0, -52), KYNA, 4.0, true)
			draw_colored_polygon(PackedVector2Array([g + Vector2(0, -52), g + Vector2(34, -42), g + Vector2(0, -30)]), PUNA)
			_t(g + Vector2(38, -28), str(i + 1), 40, PUNA)
		var a := _p(v.tii)
		_viiva(PackedVector2Array([a + Vector2(-11, -11), a + Vector2(11, 11)]), o2 * 4.0, PUNA, 5.0)
		_viiva(PackedVector2Array([a + Vector2(11, -11), a + Vector2(-11, 11)]), o2 * 4.0 - 1.0, PUNA, 5.0)
