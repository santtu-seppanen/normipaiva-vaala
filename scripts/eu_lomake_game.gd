extends CanvasLayer
## EU-tukihakemuksen lomake Kaisuan pirtin pöydällä (#111 idea 2, main.gd _eu_lomake). Puhdas 2D (CLAUDE.md malli 3:
## pöydän pinta, ei hahmoja): vasemmalla ruutuvihko, jossa on pelaajan mittaukset (eu_mittaus.gd: ala neliömetreinä,
## piiri ja paalujen piirros), oikealla lomake. Joka mitatulle lohkolle täytetään kasvi (nurmi, ohra, kaura, kesanto:
## mitä pellolla kasvoi) ja pinta-ala hehtaareina kahdella desimaalilla (1 ha = 10 000 m²: muunnos on pelaajan).
## Mittaamatta jäänyt lohko ei ole lomakkeella lainkaan. Lopuksi allekirjoitus jättää hakemuksen.
## Ohjaus: vasen ja oikea vaihtavat ruutua, eteen ja taakse muuttavat arvoa, toiminto siirtyy seuraavaan tai
## allekirjoittaa (kahdesti), mount keskeyttää (lomake jää pöydälle, täytetyt arvot unohtuvat).
## Keksittyä: lomakkeen ulkoasu, numero ja sisältö. finished(res): {quit, ilmoitus: {pelto: {kasvi, ha}}}.

signal finished(res: Dictionary)

const MG := preload("res://scripts/mg_draw.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const KASVIT := ["", "nurmi", "ohra", "kaura", "kesanto"]
const INK := Color(0.1, 0.16, 0.5)
const PRINT := Color(0.12, 0.12, 0.14)

var rows: Array = []      # [{fi, nimi, m2, piiri, pts: [Vector2]}] (eu_mittaus.gd measured)
var missing: Array = []   # mittaamatta jääneiden nimet (vihkon alareunaan ei kirjoiteta: pelaaja tietää itse)
var auto := false         # testi: ei näppäimistöä

var _c: Control
var _keys: Control
var _vals: Array = []     # rivi -> [kasvi-indeksi, ykköset, kymmenykset, sadasosat]
var _row := 0
var _col := 0
var _sign := 0.0          # allekirjoituksen piirto 0..1
var _confirm := false
var _signed := false
var _done := false
var _note := ""
var _note_t := 0.0
var _t := 0.0
var _wob := 0.0


func _ready() -> void:
	layer = 20
	add_to_group("esc_lopettaa")
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.draw.connect(_draw)
	add_child(_c)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	for r in rows:
		_vals.append([0, 0, 0, 0])
	_say("Isäntä: \"Kirjoita siististi. Hehtaarit kahdella desimaalilla, ja kasvi sen mukaan, mitä pellolla on.\"", 7.0)
	_update_keys()


func _say(t: String, secs := 4.0) -> void:
	_note = t
	_note_t = secs


func _on_sign() -> bool:
	return _row >= rows.size()


func _update_keys() -> void:
	if _signed:
		_keys.set_text("")
	elif _on_sign():
		_keys.set_text("%s %s   %s takaisin riveille   %s keskeytä" % [Settings.cap("interact"), "jätä hakemus" if _confirm else "allekirjoita", Settings.cap("left"),
			Settings.cap("mount")])
	else:
		_keys.set_text("%s ruutu   %s arvo   %s seuraava   %s keskeytä" % [Settings.pair("left", "right"), Settings.pair("forward", "back"), Settings.cap("interact"),
			Settings.cap("mount")])


func ha(i: int) -> float:
	var v: Array = _vals[i]
	return float(v[1]) + float(v[2]) * 0.1 + float(v[3]) * 0.01


func _process(delta: float) -> void:
	_t += delta
	_note_t -= delta
	_wob = maxf(0.0, _wob - delta * 4.0)
	if _signed:
		_sign = minf(1.0, _sign + delta * 1.1)
		if _sign >= 1.0 and not _done and _t > 0.0:
			_t = -1.2  # leima ja pieni tauko ennen loppua
			Sfx.play("register", -6.0)
		if _sign >= 1.0 and _t > -0.1 and _t < 0.0:
			_finish(false)
	elif not auto:
		for a: String in ["left", "right", "forward", "back", "interact", "mount"]:
			if Input.is_action_just_pressed(a):
				press(a)
	_c.queue_redraw()


func press(a: String) -> void:
	if _done or _signed:
		return
	match a:
		"mount":
			_finish(true)
			return
		"left":
			_confirm = false
			if _on_sign():
				_row = rows.size() - 1
				_col = 3
			elif _col > 0:
				_col -= 1
			elif _row > 0:
				_row -= 1
				_col = 3
			Sfx.play("kirjoituskone", -10.0)
		"right", "interact":
			if _on_sign():
				if a == "interact":
					_try_sign()
			else:
				_col += 1
				if _col > 3:
					_col = 0
					_row += 1
				Sfx.play("kirjoituskone", -10.0)
		"forward", "back":
			if not _on_sign():
				var d := 1 if a == "forward" else -1
				var v: Array = _vals[_row]
				var n := KASVIT.size() if _col == 0 else 10
				v[_col] = posmod(int(v[_col]) + d, n)
				_wob = 1.0
				Sfx.play("kirjoituskone", -9.0)
	_update_keys()


func _try_sign() -> void:
	for i in rows.size():
		if int(_vals[i][0]) == 0 or ha(i) <= 0.0:
			_say("Rivi %d (%s) on kesken: kasvi ja pinta-ala puuttuu." % [i + 1, String(rows[i].nimi)], 3.5)
			Sfx.play("lose", -10.0)
			_confirm = false
			return
	if not _confirm:
		_confirm = true
		_say("Isäntä: \"Onko joka lohko mukana ja luvut oikein? Allekirjoituksen jälkeen ei korjata.\"", 6.0)
		return
	_signed = true
	_confirm = false
	_t = 0.0
	Sfx.play("cloth", -6.0, 0.8)


func ilmoitus() -> Dictionary:
	var out := {}
	for i in rows.size():
		out[int(rows[i].fi)] = {"kasvi": KASVIT[int(_vals[i][0])], "ha": snappedf(ha(i), 0.01)}
	return out


func _finish(q: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit({"quit": q, "ilmoitus": {} if q else ilmoitus()})
	queue_free()


# --- Piirto -----------------------------------------------------------------------------------------------------------

func _f() -> Font:
	return ThemeDB.fallback_font


func _txt(s: String, pos: Vector2, size: int, col: Color, w := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_c.draw_string(_f(), pos, s, align, w, size, col)


func _m2_text(m2: float) -> String:
	var n := roundi(m2)
	return "%d %03d m²" % [n / 1000, n % 1000] if n >= 1000 else "%d m²" % n


func _draw() -> void:
	var sz := _c.size
	var k := minf(sz.x / 1280.0, sz.y / 720.0)
	# Pirtin pöytä: lankut, kahvikuppi ja kynä.
	MG.wood(_c, Rect2(Vector2.ZERO, sz), Color(0.5, 0.33, 0.19), 96.0 * k, 5)
	MG.grad_rect(_c, Rect2(0, 0, sz.x, sz.y), Color(1, 0.9, 0.7, 0.07), Color(0, 0, 0, 0.22))
	_cup(Vector2(sz.x - 96.0 * k, 92.0 * k), 46.0 * k)
	# Ruutuvihko: mittaukset.
	var nb := Rect2(34.0 * k, 64.0 * k, 400.0 * k, 560.0 * k)
	MG.box(_c, Rect2(nb.position + Vector2(6, 8) * k, nb.size), Color(0, 0, 0, 0.3), 4)
	_c.draw_rect(nb, MG.PAPER)
	var step := 20.0 * k
	var x := nb.position.x + step
	while x < nb.end.x:
		_c.draw_line(Vector2(x, nb.position.y), Vector2(x, nb.end.y), MG.LINE, 1.0)
		x += step
	var y := nb.position.y + step
	while y < nb.end.y:
		_c.draw_line(Vector2(nb.position.x, y), Vector2(nb.end.x, y), MG.LINE, 1.0)
		y += step
	_c.draw_line(nb.position + Vector2(44.0 * k, 0), Vector2(nb.position.x + 44.0 * k, nb.end.y), MG.MARGIN, 2.0)
	for h in 3:
		_c.draw_circle(nb.position + Vector2(18.0 * k, (110.0 + h * 170.0) * k), 7.0 * k, Color(0.36, 0.24, 0.14))
	_txt("MITTAUKSET", nb.position + Vector2(58, 38) * k, int(22 * k), MG.NOTE_INK)
	_c.draw_line(nb.position + Vector2(58, 46) * k, nb.position + Vector2(210, 46) * k, MG.NOTE_INK, 2.0)
	var rh := minf(118.0 * k, (nb.size.y - 80.0 * k) / maxf(1.0, float(rows.size())))
	for i in rows.size():
		var r: Dictionary = rows[i]
		var o := nb.position + Vector2(58.0 * k, 60.0 * k + i * rh)
		var on := i == _row and not _signed
		if on:
			_c.draw_rect(Rect2(o + Vector2(-8, 2) * k, Vector2(nb.size.x - 62.0 * k, rh - 8.0 * k)), Color(1.0, 0.9, 0.3, 0.22))
		_txt(String(r.nimi), o + Vector2(0, 26) * k, int(19 * k), MG.NOTE_INK)
		_txt(_m2_text(float(r.m2)), o + Vector2(0, 54) * k, int(22 * k), MG.NOTE_INK)
		_txt("piiri %d m, %d paalua" % [roundi(float(r.piiri)), (r.pts as Array).size()], o + Vector2(0, 78) * k, int(14 * k), MG.NOTE_INK.lightened(0.2))
		_sketch(Rect2(o + Vector2(196, 8) * k, Vector2(128.0 * k, rh - 22.0 * k)), r.pts)
	# Lomake.
	var fr := Rect2(470.0 * k, 34.0 * k, 660.0 * k, 610.0 * k)
	MG.box(_c, Rect2(fr.position + Vector2(7, 9) * k, fr.size), Color(0, 0, 0, 0.3), 2)
	_c.draw_rect(fr, Color(0.985, 0.985, 0.97))
	_c.draw_rect(fr, Color(0.6, 0.6, 0.58), false, 1.0)
	var fl := Rect2(fr.position + Vector2(28, 24) * k, Vector2(78, 52) * k)
	_c.draw_rect(fl, Color(0.0, 0.2, 0.6))
	for s in 12:
		var a := TAU * s / 12.0
		_star(fl.get_center() + Vector2(cos(a), sin(a)) * 17.0 * k, 3.6 * k)
	_txt("MAATALOUDEN TUKIHAKEMUS 1995", fr.position + Vector2(124, 46) * k, int(23 * k), PRINT)
	_txt("Peltolohkot ja kasvit · lomake 101 B", fr.position + Vector2(124, 70) * k, int(14 * k), PRINT.lightened(0.25))
	_txt("Tila:", fr.position + Vector2(30, 112) * k, int(14 * k), PRINT)
	_txt("Kaisua, Kaisuantie 38, Vaala", fr.position + Vector2(78, 112) * k, int(17 * k), INK)
	_c.draw_line(fr.position + Vector2(74, 117) * k, fr.position + Vector2(400, 117) * k, PRINT.lightened(0.4), 1.0)
	_txt("Jätetään kunnan maaseutusihteerille.", fr.position + Vector2(420, 112) * k, int(12 * k), PRINT.lightened(0.3))
	# Taulukko.
	var tx := [30.0, 250.0, 430.0, 630.0]
	var ty := 140.0
	var th := 46.0
	var nrows := 6
	_c.draw_rect(Rect2(fr.position + Vector2(tx[0], ty) * k, Vector2(tx[3] - tx[0], 30.0) * k), Color(0.88, 0.9, 0.93))
	for j in 3:
		_txt(["Lohko", "Kasvi", "Pinta-ala (ha)"][j], fr.position + Vector2(tx[j] + 10.0, ty + 21.0) * k, int(14 * k), PRINT)
	for j in 4:
		_c.draw_line(fr.position + Vector2(tx[j], ty) * k, fr.position + Vector2(tx[j], ty + 30.0 + nrows * th) * k, PRINT, 1.5)
	for i in nrows + 1:
		var yy := ty + 30.0 + i * th
		_c.draw_line(fr.position + Vector2(tx[0], yy) * k, fr.position + Vector2(tx[3], yy) * k, PRINT, 1.5 if i == 0 or i == nrows else 1.0)
	_c.draw_line(fr.position + Vector2(tx[0], ty) * k, fr.position + Vector2(tx[3], ty) * k, PRINT, 1.5)
	var sum := 0.0
	for i in rows.size():
		var yy := ty + 30.0 + i * th
		var base := fr.position + Vector2(0, yy + 31.0) * k
		var v: Array = _vals[i]
		_txt("%d." % (i + 1), Vector2(fr.position.x + (tx[0] - 22.0) * k, base.y), int(13 * k), PRINT.lightened(0.3))
		_txt(String(rows[i].nimi), Vector2(fr.position.x + (tx[0] + 10.0) * k, base.y), int(20 * k), INK)
		# Kasvi.
		var cr := Rect2(fr.position + Vector2(tx[1] + 4.0, yy + 4.0) * k, Vector2(tx[2] - tx[1] - 8.0, th - 8.0) * k)
		_cell(cr, i, 0)
		var ks: String = KASVIT[int(v[0])]
		_txt(ks if ks != "" else "· · ·", Vector2(cr.position.x + 10.0 * k, base.y + (_bump(i, 0))), int(20 * k), INK if ks != "" else PRINT.lightened(0.55))
		# Pinta-ala: ykköset, pilkku, kymmenykset, sadasosat.
		var dx := [tx[2] + 34.0, tx[2] + 84.0, tx[2] + 118.0]
		for d in 3:
			var dr := Rect2(fr.position + Vector2(dx[d], yy + 5.0) * k, Vector2(30.0, th - 10.0) * k)
			_cell(dr, i, d + 1)
			_txt(str(int(v[d + 1])), Vector2(dr.position.x, base.y + _bump(i, d + 1)), int(23 * k), INK, dr.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_txt(",", fr.position + Vector2(dx[0] + 35.0, yy + 33.0) * k, int(24 * k), INK)
		_txt("ha", fr.position + Vector2(dx[2] + 40.0, yy + 31.0) * k, int(14 * k), PRINT.lightened(0.3))
		sum += ha(i)
	var fy := ty + 30.0 + nrows * th
	_txt("Lohkoja yhteensä", fr.position + Vector2(tx[0] + 10.0, fy + 30.0) * k, int(14 * k), PRINT)
	_txt(str(rows.size()), fr.position + Vector2(tx[0] + 150.0, fy + 30.0) * k, int(20 * k), INK)
	_txt("Ala yhteensä", fr.position + Vector2(tx[2] - 100.0, fy + 30.0) * k, int(14 * k), PRINT)
	_txt(("%.2f ha" % sum).replace(".", ","), fr.position + Vector2(tx[2] + 34.0, fy + 30.0) * k, int(20 * k), INK)
	# Allekirjoitus ja leima.
	var sy := fy + 96.0
	var sr := Rect2(fr.position + Vector2(tx[0], sy - 34.0) * k, Vector2(330.0, 46.0) * k)
	if _on_sign() and not _signed:
		_c.draw_rect(sr, Color(1.0, 0.9, 0.3, 0.32 + 0.12 * sin(_t * 6.0)))
		_c.draw_rect(sr, Color(0.85, 0.6, 0.1), false, 2.0)
	_c.draw_line(fr.position + Vector2(tx[0], sy + 8.0) * k, fr.position + Vector2(tx[0] + 330.0, sy + 8.0) * k, PRINT, 1.2)
	_txt("Viljelijän allekirjoitus ja päiväys", fr.position + Vector2(tx[0], sy + 26.0) * k, int(12 * k), PRINT.lightened(0.3))
	if _sign > 0.0:
		_signature(fr.position + Vector2(tx[0] + 14.0, sy - 2.0) * k, 280.0 * k, _sign)
	if _signed and _sign >= 1.0:
		_stamp(fr.position + Vector2(520.0, sy - 6.0) * k, 50.0 * k)
	_pen(k)
	# Kerronta.
	if _note_t > 0.0 and _note != "":
		var nw := minf(sz.x - 80.0, _f().get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18 * k)).x + 44.0)
		var nr := Rect2((sz.x - nw) * 0.5, sz.y - 112.0 * k, nw, 40.0 * k)
		MG.box(_c, nr, Color(0.06, 0.07, 0.09, 0.92), 8, 0, Color(1.0, 0.9, 0.6), 2)
		_txt(_note, nr.position + Vector2(0, 27.0 * k), int(18 * k), Color(0.95, 0.94, 0.88), nw, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var hint := "1 ha = 10 000 m². Mittaukset ovat vihkossa neliömetreinä."
		var hw := _f().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k)).x + 36.0
		var hr := Rect2((sz.x - hw) * 0.5, sz.y - 106.0 * k, hw, 32.0 * k)
		MG.box(_c, hr, Color(0.06, 0.07, 0.09, 0.8), 8)
		_txt(hint, hr.position + Vector2(0, 22.0 * k), int(15 * k), Color(0.85, 0.88, 0.95), hw, HORIZONTAL_ALIGNMENT_CENTER)


func _bump(i: int, c: int) -> float:
	return -4.0 * _wob if i == _row and c == _col else 0.0


## Aktiivinen ruutu: keltainen korostus ja nuolet ylös ja alas.
func _cell(r: Rect2, i: int, c: int) -> void:
	if i != _row or c != _col or _signed:
		return
	_c.draw_rect(r, Color(1.0, 0.9, 0.3, 0.38 + 0.12 * sin(_t * 6.0)))
	_c.draw_rect(r, Color(0.85, 0.6, 0.1), false, 2.0)
	var cx := r.get_center().x
	for s: float in [-1.0, 1.0]:
		var yy := r.get_center().y + s * (r.size.y * 0.5 + 7.0)
		_c.draw_colored_polygon(PackedVector2Array([Vector2(cx - 6.0, yy), Vector2(cx + 6.0, yy), Vector2(cx, yy + s * 7.0)]), Color(0.85, 0.6, 0.1))


## Paalujen piirros vihkoon: monikulmio sovitettuna ruutuun, pohjoinen ylös.
func _sketch(r: Rect2, pts: Array) -> void:
	if pts.size() < 3:
		return
	var bb := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		bb = bb.expand(p)
	var s := minf(r.size.x / maxf(1.0, bb.size.x), r.size.y / maxf(1.0, bb.size.y))
	var off := r.position + (r.size - bb.size * s) * 0.5
	var out := PackedVector2Array()
	for p: Vector2 in pts:
		out.append(off + (p - bb.position) * s)
	out.append(out[0])
	_c.draw_polyline(out, MG.NOTE_INK, 2.0, true)
	for i in out.size() - 1:
		_c.draw_circle(out[i], 2.6, Color(0.8, 0.15, 0.1))


func _star(c: Vector2, r: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI * 0.5 + TAU * i / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.42))
	_c.draw_colored_polygon(pts, Color(1.0, 0.85, 0.1))


## Kahvikuppi lautasella ylhäältä.
func _cup(c: Vector2, r: float) -> void:
	_c.draw_circle(c + Vector2(4, 6), r * 1.42, Color(0, 0, 0, 0.3))
	_c.draw_circle(c, r * 1.42, Color(0.93, 0.92, 0.88))
	_c.draw_arc(c, r * 1.42, 0, TAU, 40, Color(0.25, 0.4, 0.7), 3.0, true)
	_c.draw_arc(c, r * 1.12, 0, TAU, 40, Color(0.8, 0.8, 0.76), 1.5, true)
	_c.draw_rect(Rect2(c + Vector2(r * 0.8, -r * 0.16), Vector2(r * 0.62, r * 0.32)), Color(0.93, 0.92, 0.88))
	_c.draw_rect(Rect2(c + Vector2(r * 0.8, -r * 0.16), Vector2(r * 0.62, r * 0.32)), MG.OUTLINE, false, 1.5)
	_c.draw_circle(c, r, Color(0.96, 0.95, 0.92))
	_c.draw_arc(c, r, 0, TAU, 40, MG.OUTLINE, 2.0, true)
	_c.draw_circle(c, r * 0.84, Color(0.22, 0.12, 0.06))
	_c.draw_arc(c + Vector2(-r * 0.2, -r * 0.2), r * 0.45, PI, PI * 1.5, 12, Color(0.5, 0.33, 0.2), 3.0, true)


## Kuulakärkikynä aktiivisen ruudun vieressä.
func _pen(k: float) -> void:
	var sz := _c.size
	var tip := Vector2(sz.x - 150.0 * k, sz.y - 190.0 * k)
	var dir := Vector2(0.78, -0.62)
	var n := dir.orthogonal() * 5.0 * k
	var a := tip + dir * 14.0 * k
	var b := tip + dir * 150.0 * k
	_c.draw_colored_polygon(PackedVector2Array([a - n + Vector2(4, 5), a + n + Vector2(4, 5), b + n + Vector2(4, 5), b - n + Vector2(4, 5)]), Color(0, 0, 0, 0.25))
	_c.draw_colored_polygon(PackedVector2Array([a - n, a + n, b + n, b - n]), Color(0.1, 0.25, 0.65))
	_c.draw_line(a - n * 0.4, b - n * 0.4, Color(0.4, 0.55, 0.9), 2.0)
	_c.draw_colored_polygon(PackedVector2Array([tip, a - n, a + n]), Color(0.75, 0.75, 0.78))
	_c.draw_colored_polygon(PackedVector2Array([b - n, b + n, b + n + dir * 12.0 * k, b - n + dir * 12.0 * k]), Color(0.08, 0.15, 0.4))
	_c.draw_polyline(PackedVector2Array([tip, a - n, b - n, b + n, a + n, tip]), MG.OUTLINE, 1.5, true)


## Allekirjoitus: koukeroinen viiva, joka piirtyy vasemmalta oikealle.
func _signature(o: Vector2, w: float, t: float) -> void:
	var pts := PackedVector2Array()
	var n := 90
	for i in int(n * t) + 1:
		var u := float(i) / n
		var amp := 15.0 * (1.0 - u * 0.55)
		pts.append(o + Vector2(u * w, -sin(u * 41.0) * amp * (0.45 + 0.55 * absf(sin(u * 7.0))) - u * 5.0))
	if pts.size() >= 2:
		_c.draw_polyline(pts, INK, 2.2, true)


## Kunnan leima: punainen rengas ja teksti vinossa.
func _stamp(c: Vector2, r: float) -> void:
	var col := Color(0.75, 0.1, 0.12, 0.85)
	_c.draw_set_transform(c, -0.22, Vector2.ONE)
	_c.draw_arc(Vector2.ZERO, r, 0, TAU, 40, col, 3.0, true)
	_c.draw_arc(Vector2.ZERO, r * 0.8, 0, TAU, 40, col, 1.5, true)
	_c.draw_string(_f(), Vector2(-r, -4), "VAALAN KUNTA", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 0.24), col)
	_c.draw_string(_f(), Vector2(-r, r * 0.3), "SAAPUNUT", HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, int(r * 0.3), col)
	_c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Testi ------------------------------------------------------------------------------------------------------------

func state() -> Dictionary:
	return {"row": _row, "col": _col, "signed": _signed, "confirm": _confirm, "note": _note, "on_sign": _on_sign()}


## Asettaa rivin arvot suoraan (testi): kasvi nimenä ja ala hehtaareina.
func set_row(i: int, kasvi: String, ha_v: float) -> void:
	var n := roundi(ha_v * 100.0)
	_vals[i] = [maxi(0, KASVIT.find(kasvi)), (n / 100) % 10, (n / 10) % 10, n % 10]


func goto_sign() -> void:
	_row = rows.size()
	_col = 0
	_update_keys()
