extends Control
## Siitarin baarin seinä pajatson ja hedelmäpelin takana: raitatapetti, puolipaneeli, ruutulattia, jukeboksi, tanssijuliste,
## hinnasto ja pöytä tuoppeineen. Piirretään kerran omaan solmuunsa, ei joka ruutu. Käyttö: Baariseina.luo(self) ennen pelin _rootia.

const MG := preload("res://scripts/mg_draw.gd")

var _fontti: Font


static func luo(peli: Node) -> Control:
	var s := new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	peli.add_child(s)
	return s


func _draw() -> void:
	_fontti = ThemeDB.fallback_font
	var k := size.y / 720.0
	var w := size.x / k
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
	_seina(w)
	_lattia(w)
	_jukeboksi(Rect2(48, 196, 250, 440))
	_kyltti(Rect2(74, 62, 198, 62))
	_juliste(Rect2(w - 322, 78, 150, 208))
	_hinnasto(Rect2(w - 148, 96, 124, 172))
	_poyta(Vector2(w - 168, 500))
	# Kattolamppu valaisee keskeltä, kulmat jäävät hämäriksi.
	MG.glow(self, Vector2(w * 0.5, 40), 620.0, Color(1.0, 0.8, 0.5, 0.34))
	MG.grad_rect(self, Rect2(0, 0, w, 90), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.0))
	MG.grad_rect(self, Rect2(0, 560, w, 160), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.5))


func _seina(w: float) -> void:
	var tapetti := Color(0.36, 0.25, 0.15)
	draw_rect(Rect2(0, 0, w, 392), tapetti)
	var i := 0
	var x := 0.0
	while x < w:  # raitatapetti ja sen pieni kuvio
		draw_rect(Rect2(x, 0, 26, 392), tapetti.lightened(0.05) if i % 2 == 0 else tapetti.darkened(0.12))
		draw_line(Vector2(x, 0), Vector2(x, 392), Color(0.62, 0.45, 0.22, 0.35), 1.5)
		if i % 2 == 0:
			for j in 9:
				var c := Vector2(x + 13, 22 + j * 44)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(4, 0), c + Vector2(0, 7), c + Vector2(-4, 0)]), Color(0.66, 0.47, 0.22, 0.4))
		x += 26
		i += 1
	# Puolipaneeli: peililista, upotetut peilit ja jalkalista.
	var puu := Color(0.27, 0.15, 0.08)
	MG.wood(self, Rect2(0, 392, w, 214), puu, 107.0, 4, true)
	MG.grad_rect(self, Rect2(0, 384, w, 16), puu.lightened(0.28), puu.lightened(0.02))
	draw_rect(Rect2(0, 400, w, 5), Color(0, 0, 0, 0.35))
	x = 14.0
	while x < w:
		var r := Rect2(x, 420, 104, 150)
		draw_rect(r, puu.darkened(0.22))
		draw_line(r.position, Vector2(r.end.x, r.position.y), Color(0, 0, 0, 0.5), 4.0)
		draw_line(r.position, Vector2(r.position.x, r.end.y), Color(0, 0, 0, 0.4), 4.0)
		draw_line(Vector2(r.position.x, r.end.y), r.end, puu.lightened(0.2), 3.0)
		draw_line(Vector2(r.end.x, r.position.y), r.end, puu.lightened(0.13), 3.0)
		MG.grad_rect(self, r.grow(-14), puu.lightened(0.07), puu.darkened(0.08))
		for s in 4:
			draw_line(r.position + Vector2(24 + s * 19, 18), r.position + Vector2(20 + s * 20, 132), Color(0, 0, 0, 0.14), 2.0)
		x += 128
	MG.grad_rect(self, Rect2(0, 586, w, 24), puu.lightened(0.12), puu.darkened(0.3))


func _lattia(w: float) -> void:
	# Ruutulattia: neljä riviä, jotka levenevät katsojaa kohti.
	var katoaa := Vector2(w * 0.5, 330.0)
	var y := [610.0, 628.0, 652.0, 684.0, 726.0]
	for r in 4:
		for c in range(-16, 17):
			var q := PackedVector2Array()
			for v: Array in [[c, r], [c + 1, r], [c + 1, r + 1], [c, r + 1]]:
				var yy: float = y[v[1]]
				q.append(Vector2(katoaa.x + v[0] * 62.0 * (yy - katoaa.y) / 280.0, yy))
			draw_colored_polygon(q, Color(0.45, 0.13, 0.09) if (c + r) % 2 == 0 else Color(0.62, 0.52, 0.38))


## Jukeboksi: kaareva yläosa, neonputket, valaistu luettelo ja levy lasin takana, valintanapit ja kaiutinritilä.
func _jukeboksi(r: Rect2) -> void:
	MG.glow(self, r.get_center() - Vector2(0, 60), 330.0, Color(1.0, 0.45, 0.25, 0.5))
	draw_set_transform_matrix(get_transform_matrix_2d(Vector2(r.get_center().x, r.end.y + 4), Vector2(1.0, 0.12)))
	draw_circle(Vector2.ZERO, r.size.x * 0.58, Color(0, 0, 0, 0.55))
	_palauta()
	draw_colored_polygon(_kaari(r, 0.0), Color(0.16, 0.07, 0.03))
	draw_colored_polygon(_kaari(r, 5.0), Color(0.45, 0.22, 0.1))
	draw_colored_polygon(_kaari(r, 15.0), Color(0.24, 0.1, 0.05))
	for n: Array in [[22.0, Color(1.0, 0.5, 0.12)], [36.0, Color(1.0, 0.22, 0.4)], [50.0, Color(0.3, 0.9, 0.55)]]:  # neonputket
		var putki := _kaari(r, n[0])
		var c: Color = n[1]
		draw_polyline(putki, Color(c, 0.25), 15.0, true)
		draw_polyline(putki, c, 7.0, true)
		draw_polyline(putki, c.lerp(Color.WHITE, 0.7), 2.5, true)
	var ikk := Rect2(r.position + Vector2(62, 86), Vector2(r.size.x - 124, 118))
	MG.box(self, ikk.grow(5), Color(0.76, 0.76, 0.78), 10, 0)
	MG.grad_rect(self, ikk, Color(1.0, 0.86, 0.55), Color(0.95, 0.62, 0.3))
	draw_circle(ikk.get_center() + Vector2(0, 30), 50, Color(0.06, 0.05, 0.06))
	for s in 4:
		draw_arc(ikk.get_center() + Vector2(0, 30), 24 + s * 7.0, 0, TAU, 40, Color(0.24, 0.22, 0.24), 1.0, true)
	draw_circle(ikk.get_center() + Vector2(0, 30), 17, Color(0.85, 0.2, 0.15))
	draw_circle(ikk.get_center() + Vector2(0, 30), 3, Color(0.9, 0.85, 0.7))
	draw_polyline(PackedVector2Array([ikk.position + Vector2(ikk.size.x - 12, 14), ikk.position + Vector2(ikk.size.x - 20, 60), ikk.get_center() + Vector2(24, 40)]), Color(0.75, 0.75, 0.78), 4.0, true)
	draw_colored_polygon(PackedVector2Array([ikk.position + Vector2(8, 0), ikk.position + Vector2(40, 0), ikk.position + Vector2(14, ikk.size.y), ikk.position + Vector2(0, ikk.size.y), ikk.position + Vector2(0, 30)]),
		Color(1, 1, 1, 0.16))
	# Kappaleluettelo kahdessa palstassa ja valintanapit.
	var l := Rect2(r.position + Vector2(62, 216), Vector2(r.size.x - 124, 62))
	MG.box(self, l.grow(4), Color(0.7, 0.7, 0.72), 5)
	for s in 8:
		var q := Rect2(l.position + Vector2((s % 2) * l.size.x / 2.0 + 2, floorf(s / 2.0) * 15.5 + 1), Vector2(l.size.x / 2.0 - 4, 13))
		draw_rect(q, Color(0.98, 0.94, 0.82))
		draw_rect(Rect2(q.position + Vector2(0, 5), Vector2(q.size.x, 3)), Color(0.82, 0.2, 0.18, 0.75))
		draw_line(q.position + Vector2(5, 3), q.position + Vector2(24 + (s * 13) % 24, 3), Color(0.15, 0.13, 0.13), 1.5)
		draw_line(q.position + Vector2(5, 10.5), q.position + Vector2(20 + (s * 17) % 28, 10.5), Color(0.15, 0.13, 0.13), 1.5)
	for s in 9:
		var n := Rect2(r.position + Vector2(62 + s * 14.2, 290), Vector2(11, 14))
		MG.box(self, n, Color(0.95, 0.9, 0.75), 2, 0, Color(0.3, 0.2, 0.12), 1)
	# Kaiutinritilä kromilistoineen.
	var g := Rect2(r.position + Vector2(62, 318), Vector2(r.size.x - 124, 84))
	draw_rect(g, Color(0.3, 0.06, 0.05))
	for s in 13:
		draw_line(g.position + Vector2(s * g.size.x / 12.0, 0), g.position + Vector2(s * g.size.x / 12.0, g.size.y), Color(0.12, 0.02, 0.02), 3.0)
	for s in 3:
		var yy := g.position.y + 14 + s * 28
		draw_line(Vector2(g.position.x, yy), Vector2(g.end.x, yy), Color(0.55, 0.55, 0.58), 6.0)
		draw_line(Vector2(g.position.x, yy - 1.5), Vector2(g.end.x, yy - 1.5), Color(0.95, 0.95, 0.97), 2.0)
	MG.box(self, g.grow(3), Color(0, 0, 0, 0), 4, 0, Color(0.78, 0.78, 0.8), 3)


func get_transform_matrix_2d(at: Vector2, skaala: Vector2) -> Transform2D:
	var k := size.y / 720.0
	return Transform2D(0.0, Vector2(k, k) * skaala, 0.0, at * k)


func _palauta() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (size.y / 720.0))


## Yläreunastaan puoliympyräksi kaartuva muoto, reunasta sisään-pikselin verran pienempänä (alkaa vasemmasta alakulmasta).
func _kaari(r: Rect2, sisaan: float) -> PackedVector2Array:
	var q := r.grow(-sisaan)
	var sade := q.size.x / 2.0
	var out := PackedVector2Array([Vector2(q.position.x, r.end.y - sisaan * 0.4)])
	for i in 33:
		var a := PI + PI * i / 32.0
		out.append(Vector2(q.get_center().x + cos(a) * sade, q.position.y + sade * 0.8 + sin(a) * sade * 0.8))
	out.append(Vector2(q.end.x, r.end.y - sisaan * 0.4))
	return out


func _kyltti(r: Rect2) -> void:
	MG.sign(self, r, "SIITARI", Color(0.55, 0.05, 0.06), Color(1.0, 0.92, 0.6), 36, Color(0.85, 0.66, 0.3))


## Tanssijuliste nastoilla seinässä: tanssiva pari kuun alla.
func _juliste(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.4))
	draw_rect(r, Color(0.95, 0.88, 0.7))
	var kuva := Rect2(r.position + Vector2(9, 9), Vector2(r.size.x - 18, 112))
	MG.grad_rect(self, kuva, Color(0.12, 0.16, 0.36), Color(0.85, 0.42, 0.28))
	draw_circle(kuva.position + Vector2(100, 30), 15, Color(1.0, 0.93, 0.7))
	draw_rect(Rect2(kuva.position + Vector2(0, 92), Vector2(kuva.size.x, 20)), Color(0.16, 0.1, 0.12))
	var t := kuva.position + Vector2(62, 96)  # pari siluettina
	var musta := Color(0.09, 0.06, 0.08)
	draw_circle(t + Vector2(-13, -62), 8, musta)
	draw_circle(t + Vector2(9, -57), 7.5, musta)
	draw_colored_polygon(PackedVector2Array([t + Vector2(-23, -52), t + Vector2(-5, -52), t + Vector2(-7, -24), t + Vector2(-9, 2), t + Vector2(-16, 2), t + Vector2(-17, -22), t + Vector2(-24, 1), t + Vector2(-30, 0)]), musta)
	draw_colored_polygon(PackedVector2Array([t + Vector2(3, -48), t + Vector2(16, -48), t + Vector2(15, -32), t + Vector2(34, -8), t + Vector2(2, -4), t + Vector2(4, -30)]), Color(0.75, 0.12, 0.16))
	draw_line(t + Vector2(12, -8), t + Vector2(10, 2), musta, 3.5)
	draw_line(t + Vector2(-10, -46), t + Vector2(-34, -58), musta, 4.0)
	draw_line(t + Vector2(8, -44), t + Vector2(-34, -58), musta, 3.0)
	for v: Array in [["TANSSIT", 27, 148, Color(0.7, 0.1, 0.1)], ["LAUANTAINA KLO 21", 13, 168, Color(0.15, 0.12, 0.1)], ["HUMPPAA JA TANGOA", 12, 185, Color(0.15, 0.12, 0.1)], ["LIPPU 30 MK", 12, 200, Color(0.7, 0.1, 0.1)]]:
		draw_string(_fontti, r.position + Vector2(0, v[2]), v[0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, v[1], v[3])
	for p in [Vector2(6, 6), Vector2(r.size.x - 6, 6), Vector2(6, r.size.y - 6), Vector2(r.size.x - 6, r.size.y - 6)]:
		draw_circle(r.position + p, 3.2, Color(0.75, 0.62, 0.25))


func _hinnasto(r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(5, 7), r.size), Color(0, 0, 0, 0.4))
	MG.box(self, r, Color(0.08, 0.1, 0.09), 3, 0, Color(0.5, 0.33, 0.17), 7)
	var liitu := Color(0.92, 0.92, 0.86, 0.9)
	draw_string(_fontti, r.position + Vector2(0, 30), "HINNASTO", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 16, Color(1.0, 0.88, 0.5))
	draw_line(r.position + Vector2(18, 37), r.position + Vector2(r.size.x - 18, 37), liitu, 1.5)
	var y := 58.0
	for v: Array in [["Tuoppi", "6,90"], ["Lonkero", "7,20"], ["Jallu", "6,50"], ["Kahvi", "3,50"], ["Munkki", "2,00"]]:
		draw_string(_fontti, r.position + Vector2(13, y), v[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, liitu)
		draw_string(_fontti, r.position + Vector2(0, y), v[1] + " mk", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 13, 13, liitu)
		y += 23


## Pyöreä baaripöytä: tuoppi, jossa vaahto ja kuplat, tuhkakuppi ja arpaliput. at = kannen keskikohta.
func _poyta(at: Vector2) -> void:
	draw_set_transform_matrix(get_transform_matrix_2d(at + Vector2(0, 172), Vector2(1.0, 0.2)))
	draw_circle(Vector2.ZERO, 92, Color(0, 0, 0, 0.45))
	draw_circle(Vector2(0, -14), 58, Color(0.2, 0.2, 0.22))
	_palauta()
	MG.grad_rect(self, Rect2(at + Vector2(-9, 10), Vector2(18, 160)), Color(0.2, 0.2, 0.22), Color(0.36, 0.36, 0.4))
	draw_line(at + Vector2(-4, 12), at + Vector2(-4, 168), Color(0.75, 0.75, 0.8, 0.6), 2.5)
	for v: Array in [[9.0, Color(0.12, 0.06, 0.03)], [0.0, Color(0.5, 0.28, 0.13)], [-1.5, Color(0.6, 0.35, 0.17)]]:
		draw_set_transform_matrix(get_transform_matrix_2d(at + Vector2(0, v[0]), Vector2(1.0, 0.24)))
		draw_circle(Vector2.ZERO, 122.0 if v[0] >= 0.0 else 114.0, v[1])
	_palauta()
	for s in 5:
		draw_arc(at + Vector2(0, 40 + s * 6), 96.0 - s * 4.0, PI * 1.28, PI * 1.72, 20, Color(0.35, 0.18, 0.08, 0.5), 1.5, true)
	var t := at + Vector2(-40, 0)  # tuoppi
	draw_set_transform_matrix(get_transform_matrix_2d(t + Vector2(3, 4), Vector2(1.0, 0.28)))
	draw_circle(Vector2.ZERO, 34, Color(0, 0, 0, 0.35))
	_palauta()
	draw_arc(t + Vector2(28, -42), 18, -PI * 0.5, PI * 0.5, 16, Color(0.85, 0.9, 0.95, 0.65), 7.0, true)
	MG.box(self, Rect2(t + Vector2(-28, -88), Vector2(56, 92)), Color(0.8, 0.88, 0.92, 0.35), 8, 0, Color(0.9, 0.95, 1.0, 0.5), 2)
	MG.grad_rect(self, Rect2(t + Vector2(-23, -62), Vector2(46, 58)), Color(0.98, 0.72, 0.16), Color(0.86, 0.5, 0.06))
	for s in 9:
		draw_circle(t + Vector2(-17 + (s * 11) % 35, -10 - (s * 17) % 46), 1.8, Color(1, 0.95, 0.7, 0.8))
	for s in 6:
		draw_circle(t + Vector2(-20 + s * 8, -66 - 3 * (s % 2)), 8.0, Color(0.99, 0.97, 0.9))
	for s in 3:
		draw_line(t + Vector2(-14 + s * 14, -58), t + Vector2(-14 + s * 14, -4), Color(1, 1, 1, 0.16), 4.0)
	draw_line(t + Vector2(-22, -80), t + Vector2(-22, -6), Color(1, 1, 1, 0.5), 2.5)
	draw_set_transform_matrix(get_transform_matrix_2d(at + Vector2(44, 0), Vector2(1.0, 0.35)))
	draw_circle(Vector2(0, 10), 27, Color(0.25, 0.32, 0.28))
	draw_circle(Vector2.ZERO, 27, Color(0.55, 0.66, 0.58))
	draw_circle(Vector2.ZERO, 20, Color(0.2, 0.22, 0.2))
	_palauta()
	draw_line(at + Vector2(40, -1), at + Vector2(70, -12), Color(0.97, 0.96, 0.92), 5.0, true)
	draw_line(at + Vector2(40, -1), at + Vector2(48, -4), Color(0.85, 0.55, 0.25), 5.0, true)
