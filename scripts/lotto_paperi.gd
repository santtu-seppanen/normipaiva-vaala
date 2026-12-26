extends Control
## Veikkauksen kupongit (lotto_kuponki.gd ja kuponkilokerot): "lotto" (ruudukot A–M, numerot 1–39), "vakio" ja "viking". Lottokupongin koko
## 22,0 x 10,7 cm, ruudukoiden mitat, ajastusmerkit ja oranssi painatus ovat vuoden 1993 kupongista (Lahden museot, Finna); logot ja tekstit
## on piirretty itse. Kuva on SubViewportissa ja tulee paperin pintaan (kuponki.gdshader). Merkki on pystyviiva, kuten kuponki neuvoo.
## Paperin kehys: origo keskellä, +X oikealle, +Z lukijaan; mitat metreinä. Piirto millimetreinä vasemmasta yläkulmasta (MM px/mm).

const Kyltit := preload("res://scripts/kyltit.gd")

const MM := 12.0
const PXM := MM * 1000.0
const KOKO := Vector2(220, 107) * MM
const MITAT := Vector2(0.220, 0.107)
const N := 39
const SAR := 6  # numeroita rivillä
const RUUDUKOT := "ABCDEFGHIKLM"
const RX := 15.8  # ruudukko A:n vasen reuna, leveys ja yläreuna, korkeus (mm)
const RW := 29.0
const RY := 8.6
const RH := 34.8
const SX := 4.80  # ruutujen väli
const SY := 4.94
const RUUTU := Vector2(2.7, 3.7)

const VARIT := {"lotto": Color(0.90, 0.31, 0.17), "vakio": Color(0.10, 0.50, 0.27), "viking": Color(0.13, 0.33, 0.70)}
const PAPERI := Color(0.965, 0.960, 0.935)
const MUSTA := Color(0.10, 0.10, 0.11)
const MUSTE := Color(0.07, 0.13, 0.52)

var laji := "lotto"
var merkit := {}  # numero -> {"viiva": PackedVector2Array (px), "pituus", "osuus" 0..1, "siemen"}
var valittu := 0  # korostettu numero (0 = ei mikään)
var vp: SubViewport
var _valo: Control
var _muste: Control
var _f: Font
var _b: Font
var _k: Font


func _init() -> void:
	size = KOKO
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_f = Kyltit.fontti()
	_b = Kyltit.fontti("lihava")
	_k = Kyltit.fontti("kasin")
	for n: String in ["_valo", "_muste"]:
		var c := Control.new()
		c.name = n
		c.size = KOKO
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		set(n, c)
	_valo.draw.connect(_piirra_valo)
	_muste.draw.connect(_piirra_merkit)


## Uusi kuponki omaan näkymäänsä p:n lapseksi; osuus < 1 = pienempi kuva (lokeroiden kupongit).
static func luo(p: Node, mika := "lotto", osuus := 1.0) -> Control:
	var v := SubViewport.new()
	v.name = "Kuponki " + mika
	v.size = Vector2i(KOKO * osuus)
	v.disable_3d = true
	v.msaa_2d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	var c: Control = load("res://scripts/lotto_paperi.gd").new()
	c.laji = mika
	c.vp = v
	c.scale = Vector2(osuus, osuus)
	v.add_child(c)
	p.add_child(v)
	return c


static func metreina(px: Vector2) -> Vector3:
	return Vector3((px.x - KOKO.x / 2.0) / PXM, 0.0, (px.y - KOKO.y / 2.0) / PXM)


## Numeron n ruutu (px) ruudukossa g (0 = A).
static func ruutu(n: int, g := 0) -> Rect2:
	var i := n - 1
	var k := Vector2(RX + (g % 6) * RW + 2.65 + (i % SAR) * SX, RY + (g / 6) * RH + 2.55 + (i / SAR) * SY)
	return Rect2((k - RUUTU / 2.0) * MM, RUUTU * MM)


## Numeroa n vastaava ruutu askelen d päässä; tyhjät paikat (40–42) hypätään yli.
static func askel(n: int, d: Vector2i) -> int:
	var c := posmod((n - 1) % SAR + d.x, SAR)
	var r := posmod((n - 1) / SAR + d.y, 7)
	if r * SAR + c + 1 > N:
		if d.y != 0:
			r = 0 if d.y > 0 else 5
		else:
			c = 0 if d.x > 0 else 2
	return r * SAR + c + 1


## Lähin numero kohdasta q (px).
static func lahin(q: Vector2) -> int:
	var paras := 1
	var d := INF
	for n in range(1, N + 1):
		var e := ruutu(n).get_center().distance_squared_to(q)
		if e < d:
			d = e
			paras = n
	return paras


## Käsin vedetty pystyviiva ruutuun; vapina = humalaisen käden heilunta (px).
static func viiva(n: int, siemen: int, vapina := 0.0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var r := ruutu(n)
	var c := r.get_center() + Vector2(rng.randf_range(-2.2, 2.2), rng.randf_range(-1.6, 1.6))
	var h := r.size.y * rng.randf_range(0.80, 0.98)
	var vino := rng.randf_range(-1.0, 4.5)
	var kaari := rng.randf_range(-1.6, 1.6)
	var a := rng.randf() * TAU
	var v := PackedVector2Array()
	var pituus := 0.0
	for i in 15:
		var u := i / 14.0
		v.append(c + Vector2(vino * (0.5 - u) * 2.0 + kaari * sin(PI * u) + (0.35 + vapina) * sin(u * 9.0 + a), (u - 0.5) * h))
		if i > 0:
			pituus += v[i].distance_to(v[i - 1])
	return {"viiva": v, "pituus": pituus, "osuus": 0.0, "siemen": siemen}


## Merkin kohta, kun siitä on vedetty osuus u (px).
static func kohta(m: Dictionary, u: float) -> Vector2:
	var v: PackedVector2Array = m.viiva
	var i := clampf(u, 0.0, 1.0) * (v.size() - 1)
	return v[int(i)].lerp(v[mini(int(i) + 1, v.size() - 1)], i - int(i))


func korosta(n: int) -> void:
	if n != valittu:
		valittu = n
		paivita()


func paivita() -> void:
	_valo.queue_redraw()
	_muste.queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Piirto (mm) ----------------------------------------------------------------------------------------------------------

func _t(x: float, y: float, t: String, f: Font, koko: float, c: Color, lev := -1.0, tasaus := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(f, Vector2(x, y) * MM, t, tasaus, lev * MM if lev > 0.0 else -1.0, roundi(koko * MM * 1.38), c)


func _r(x: float, y: float, w: float, h: float, c: Color, viiva_mm := 0.0) -> void:
	if viiva_mm > 0.0:
		draw_rect(Rect2(x * MM, y * MM, w * MM, h * MM), c, false, viiva_mm * MM)
	else:
		draw_rect(Rect2(x * MM, y * MM, w * MM, h * MM), c)


func _v(a: Vector2, b: Vector2, c: Color, lev: float) -> void:
	draw_line(a * MM, b * MM, c, lev * MM, true)


## Merkintäruutu: hakaset ylä- ja alareunassa ja luku välissä.
func _hakaset(r: Rect2, t: String, c: Color) -> void:
	var a := r.position / MM
	var b := r.end / MM
	var h := 0.62
	for q: Array in [[a.y, h], [b.y, -h]]:
		_v(Vector2(a.x, q[0]), Vector2(b.x, q[0]), c, 0.16)
		_v(Vector2(a.x, q[0]), Vector2(a.x, q[0] + q[1]), c, 0.16)
		_v(Vector2(b.x, q[0]), Vector2(b.x, q[0] + q[1]), c, 0.16)
	_t(a.x - 1.0, (a.y + b.y) / 2.0 + 0.72, t, _b, 1.95, c, r.size.x / MM + 2.0, HORIZONTAL_ALIGNMENT_CENTER)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), PAPERI)
	match laji:
		"lotto":
			_piirra_lotto()
		"vakio":
			_piirra_vakio()
		"viking":
			_piirra_viking()


func _ajastus(x0: float, vali: float, n: int) -> void:
	for i in n:
		_r(x0 + i * vali - 1.1, 3.6, 2.2, 3.7, MUSTA)


func _piirra_lotto() -> void:
	var c: Color = VARIT.lotto
	for g in 6:
		_ajastus(RX + g * RW + 2.65, SX, SAR)
	for y: float in [3.6, 8.9, 18.6]:
		_r(191.6, y, 2.2, 3.5, MUSTA)
	_r(215.0, 102.4, 2.8, 3.4, MUSTA)
	# Ruudukot
	for g in 12:
		var x := RX + (g % 6) * RW
		var y := RY + (g / 6) * RH
		_r(x, y, RW, RH, c, 0.30)
		for n in range(1, N + 1):
			_hakaset(ruutu(n, g), str(n), c)
		_t(x + RW - 6.2, y + RH - 1.0, RUUDUKOT[g], _b, 4.6, c, 5.4, HORIZONTAL_ALIGNMENT_RIGHT)
	# Vasen laita: hinta ja syöttönuolet
	for i in 4:
		_t(-3.4, 11.0 + i * 2.5, ["Ruudukko-", "maksu", "2,50", "mk"][i], _b if i == 2 else _f, 1.65, c, 18.0, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 5:
		var o := Vector2(3.4, 35.0 + i * 9.2)
		for q: Array in [[Vector2(0, 0), Vector2(3.0, -3.6)], [Vector2(3.0, -3.6), Vector2(3.0, 3.6)], [Vector2(3.0, 3.6), Vector2(0, 0)]]:
			_v(o + q[0], o + q[1], c, 0.22)
	# Alaosa: Jokeri, järjestelmät, viikot ja pikapeli
	for i in 2:
		var y := 84.6 + i * 10.0
		_jokeri(Vector2(11.6, y + 1.2), 1.0, c)
		draw_arc(Vector2(24.2, y) * MM, 3.4 * MM, 0, TAU, 40, c, 0.3 * MM, true)
		_r(23.1, y - 1.7, 2.2, 3.4, c, 0.25)
		_t(28.4, y + 0.8, "5 mk", _f, 2.2, c)
	_t(36.0, 82.4, "JOKERIN PÄÄVOITTO", _f, 2.0, c)
	_t(36.0, 87.6, "2 000 000", _b, 4.4, c)
	_t(60.4, 87.6, "mk", _f, 2.2, c)
	_t(73.0, 82.2, "JÄRJESTELMÄ", _f, 2.1, c)
	_t(111.5, 82.2, "HARAVAJÄRJESTELMÄ", _f, 2.1, c)
	var jarj := [[8, 8], [9, 36], [10, 120], [11, 330], [12, 60], [13, 112], [14, 196], [15, 237], [16, 439], [18, 600]]
	for i in 10:
		var x := 77.4 + i * 4.9 + (18.0 if i >= 4 else 0.0)
		_hakaset(Rect2(Vector2(x - 1.35, 83.4) * MM, RUUTU * MM), str(jarj[i][0]), c)
		_t(x - 4.0, 90.6, str(jarj[i][1]), _f, 1.9, c, 8.0, HORIZONTAL_ALIGNMENT_CENTER)
	_t(95.6, 86.2, "RASTIA", _f, 1.9, c, 15.0, HORIZONTAL_ALIGNMENT_CENTER)
	_t(92.6, 90.6, "RUUDUKKOA", _f, 1.8, c, 21.0, HORIZONTAL_ALIGNMENT_CENTER)
	_r(36.0, 92.6, 112.0, 6.4, c, 0.30)
	for i in 4:
		_hakaset(Rect2(Vector2(38.0 + i * 5.2, 93.95) * MM, RUUTU * MM), str([2, 3, 5, 10][i]), c)
	_t(59.6, 96.7, "VIIKKOA", _b, 2.0, c)
	_v(Vector2(72.4, 95.8), Vector2(77.0, 95.8), c, 0.5)
	draw_colored_polygon(PackedVector2Array([Vector2(71.0, 95.8) * MM, Vector2(73.6, 94.5) * MM, Vector2(73.6, 97.1) * MM]), c)
	_t(79.0, 96.7, "KESTOLOTTO JA KESTOJOKERI", _f, 2.2, c)
	_r(153.4, 80.6, 36.4, 18.4, c, 0.30)
	_t(155.4, 85.0, "PIKAPELI", _b, 3.0, c)
	_r(183.6, 82.0, 2.2, 3.4, c, 0.25)
	for i in 3:
		_t(155.4, 89.2 + i * 3.0, ["Pääte arpoo numerot", "täyttämättömiin", "ruudukoihin."][i], _f, 2.1, c)
	_t(5.4, 104.0, "Osallistun Jokeriin", _f, 2.1, c)
	_t(58.0, 104.0, "Merkitse 7 numeroa pystyviivalla.", _f, 2.1, c)
	_t(136.0, 104.0, "Peli päättyy lauantaina klo", _f, 2.1, c)
	_t(172.6, 104.4, "20.00", _b, 4.0, c)
	for p: Vector2 in [Vector2(3.2, 103.0), Vector2(211.0, 97.6)]:
		draw_circle(p * MM, 1.5 * MM, Color(c, 0.35))
		draw_circle(p * MM, 1.0 * MM, c)
	# Oikea laita: logot pystyssä, kun kuponki on lokerossa
	draw_set_transform(Vector2(209.0, 11.5) * MM, PI / 2.0, Vector2.ONE)
	_t(0, 1.6, "Online", _k, 6.2, c)
	_t(5.0, 7.6, "LOTTO", _f, 2.4, c)
	for q: Array in [[Vector2(0.5, 4.9), Vector2(14.0, 2.9), Vector2(11.5, 5.2)], [Vector2(10.0, 4.5), Vector2(25.0, 4.0), Vector2(11.0, 6.6)]]:  # salama
		draw_colored_polygon(PackedVector2Array([q[0] * MM, q[1] * MM, q[2] * MM]), c)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(207.4, 57.5) * MM, 8.8 * MM, c)
	draw_set_transform(Vector2(207.4, 57.5) * MM, PI / 2.0, Vector2.ONE)
	_t(-15.0, 1.6, "LOTTO", _b, 4.1, PAPERI, 30.0, HORIZONTAL_ALIGNMENT_CENTER)
	draw_set_transform(Vector2.ZERO)
	_jokeri(Vector2(206.0, 82.0), 1.75, c, PI / 2.0)


## Jokeri: narrinhattu kulkusineen ja teksti.
func _jokeri(o: Vector2, s: float, c: Color, kulma := 0.0) -> void:
	draw_set_transform(o * MM, kulma, Vector2(s, s))
	_t(-12.0, 2.4, "Jokeri", _b, 3.6, c, 24.0, HORIZONTAL_ALIGNMENT_CENTER)
	for sx: float in [-1.0, 1.0, 0.0]:
		var karki := Vector2(sx * 4.6, -4.4 if sx == 0.0 else -2.2)
		var a := PackedVector2Array()
		for i in 7:  # sarven ulkokaari kärkeen ja sisäkaari takaisin
			var u := i / 6.0
			a.append((Vector2(sx * 3.2 - (1.6 if sx == 0.0 else 0.0), -1.0).lerp(karki, u) + Vector2(sx, -0.6) * sin(PI * u) * 0.8) * MM)
		for i in range(1, 7):
			var u := i / 6.0
			a.append((karki.lerp(Vector2(sx * 0.4 + (1.6 if sx == 0.0 else 0.0), -1.0), u) + Vector2(0, -1.5 * absf(sx)) * sin(PI * u)) * MM)
		if not Geometry2D.triangulate_polygon(a).is_empty():
			draw_colored_polygon(a, Color(c, 0.80 if sx != 0.0 else 1.0))
		draw_circle((karki + Vector2(sx * 0.5, -0.3)) * MM, 0.60 * MM, c)
	draw_set_transform(Vector2.ZERO)


func _piirra_vakio() -> void:
	var c: Color = VARIT.vakio
	_ajastus(24.0, 5.2, 32)
	for g in 8:
		var x := 21.0 + g * 20.8
		_r(x, 9.0, 18.6, 78.0, c, 0.30)
		_t(x, 92.0, RUUDUKOT[g], _b, 4.0, c, 18.6, HORIZONTAL_ALIGNMENT_CENTER)
		for r in 13:
			for k in 3:
				_hakaset(Rect2(Vector2(x + 2.0 + k * 5.8, 10.6 + r * 5.85) * MM, RUUTU * MM), "1X2"[k], c)
	for r in 13:
		_t(6.0, 13.4 + r * 5.85, "%d." % (r + 1), _f, 2.6, c, 12.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_t(24.0, 101.5, "Merkitse 13 ottelun tulos: 1 kotivoitto, X tasapeli, 2 vierasvoitto.", _f, 2.6, c)
	_pystylogo("VAKIO", c)


func _piirra_viking() -> void:
	var c: Color = VARIT.viking
	_ajastus(18.0, 5.0, 34)
	for g in 10:
		var x := 15.8 + (g % 5) * 34.8
		var y := 9.0 + (g / 5) * 41.0
		_r(x, y, 34.8, 41.0, c, 0.30)
		for n in 48:
			_hakaset(Rect2(Vector2(x + 1.8 + (n % 7) * 4.7, y + 1.4 + (n / 7) * 5.4) * MM, RUUTU * MM), str(n + 1), c)
	_t(20.0, 99.5, "Merkitse 6 numeroa. Arvonta keskiviikkona.", _f, 2.8, c)
	_pystylogo("VIKING LOTTO", c)


func _pystylogo(t: String, c: Color) -> void:
	draw_circle(Vector2(206.0, 20.0) * MM, 7.0 * MM, c)
	draw_set_transform(Vector2(204.0, 32.0) * MM, PI / 2.0, Vector2.ONE)
	_t(0, 1.5, t, _b, 6.6 if t.length() < 7 else 5.2, c)
	draw_set_transform(Vector2.ZERO)


func _piirra_valo() -> void:
	if valittu <= 0:
		return
	var r := ruutu(valittu).grow(7.0)
	_valo.draw_rect(r, Color(1.0, 0.88, 0.20, 0.42))
	_valo.draw_rect(r, Color(0.88, 0.58, 0.05, 0.9), false, 3.0)


func _piirra_merkit() -> void:
	for m: Dictionary in merkit.values():
		var v: PackedVector2Array = m.viiva
		var osa := PackedVector2Array()
		for i in v.size():
			if float(i) / (v.size() - 1) <= float(m.osuus):
				osa.append(v[i])
		if float(m.osuus) > 0.0 and float(m.osuus) < 1.0:
			osa.append(kohta(m, m.osuus))
		if osa.size() < 2:
			continue
		var varit := PackedColorArray()
		for i in osa.size():
			varit.append(Color(MUSTE, 0.86 + 0.12 * sin(i * 0.9 + float(m.siemen))))
		_muste.draw_polyline_colors(osa, varit, 6.4, true)
		_muste.draw_circle(osa[0], 3.6, Color(MUSTE, 0.95))  # kuulan alkupiste
