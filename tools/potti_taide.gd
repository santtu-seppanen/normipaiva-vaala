extends Node
## Piirtää Potti-automaatin painokuvat (scripts/potti_kone.gd): rullien symbolit ja etupaneelin, konsolin ja nappien painatuksen.
## Kuvat piirretään kaksinkertaisina ja pienennetään. Mitat ovat tiedostossa scripts/potti_mitat.gd.
## Ajo: godot --path . tools/potti_taide.tscn; sitten godot --headless --path . --import

const M := preload("res://scripts/potti_mitat.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Peli := preload("res://scripts/hedelma_voitot.gd")
const RUUTU := Vector2(384, 192)
const HARMAA := Color(0.655, 0.665, 0.67)
const PUNA := Color(0.8, 0.13, 0.07)
const KERMA := Color(0.97, 0.88, 0.66)
const TUMMA := Color(0.12, 0.12, 0.13)

var _c: Control


func _ready() -> void:
	RenderingServer.render_loop_enabled = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/potti"))
	await _tee("res://assets/potti/symbolit.png", RUUTU * 3.0, _symbolit)
	await _tee("res://assets/potti/paneeli.png", M.KUVA, _paneeli)
	get_tree().quit()


func _tee(polku: String, koko: Vector2, piirto: Callable) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(koko * 2.0)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_2d = Viewport.MSAA_4X
	add_child(vp)
	_c = Control.new()
	_c.size = koko * 2.0
	_c.draw.connect(piirto)
	vp.add_child(_c)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var k := vp.get_texture().get_image()
	k.convert(Image.FORMAT_RGB8)
	k.resize(int(koko.x), int(koko.y), Image.INTERPOLATE_LANCZOS)
	print("potti_taide: ", polku, " ", k.get_size(), " ", error_string(k.save_png(polku)))
	vp.queue_free()


# --- Muodot -----------------------------------------------------------------------------------------------------------
# Symbolit piirretään yksikköruutuun (−1..1); _alusta asettaa paikan ja koon.

func _alusta(c: Vector2, s: float, kulma := 0.0, venytys := Vector2.ONE) -> void:
	_c.draw_set_transform(c, kulma, venytys * s)


func _ympyra(p: Vector2, r: float, v: Color) -> void:
	var pts := PackedVector2Array()
	for i in 64:
		pts.append(p + Vector2.from_angle(TAU * i / 64.0) * r)
	_c.draw_colored_polygon(pts, v)


## Kiiltävä pallo: tumma reuna, väri, valo vasemmalta ylhäältä ja heijastus oikealla alhaalla.
func _pallo(p: Vector2, r: float, v: Color, reuna := 0.07) -> void:
	_ympyra(p, r, v.darkened(0.72))
	var q := r - reuna
	for i in 26:
		var t := i / 25.0
		var c := v.darkened(0.5).lerp(v, smoothstep(0.0, 0.45, t)).lerp(v.lightened(0.42), smoothstep(0.45, 1.0, t))
		_ympyra(p + Vector2(-0.3, -0.32) * q * t, q * (1.0 - 0.94 * t), c)
	_kiilto(p + Vector2(-0.36, -0.42) * q, Vector2(0.24, 0.13) * q, -0.7, 0.85)
	_c.draw_arc(p, q * 0.86, 0.35, 1.35, 20, Color(v.lightened(0.5), 0.45), q * 0.07)


func _kiilto(p: Vector2, r: Vector2, kulma: float, a: float) -> void:
	for i in 6:
		var pts := PackedVector2Array()
		for k in 32:
			pts.append(p + (Vector2.from_angle(TAU * k / 32.0) * r * (1.0 - i * 0.13)).rotated(kulma))
		_c.draw_colored_polygon(pts, Color(1, 1, 1, a * 0.3))


## Lehti: kaksi kaarta, keskisuoni ja sivusuonet. a = kanta, b = kärki.
func _lehti(a: Vector2, b: Vector2, lev: float, v := Color(0.18, 0.55, 0.16)) -> void:
	var d := b - a
	var n := d.orthogonal().normalized() * lev
	var yla := PackedVector2Array()
	var ala := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		var h := sin(PI * pow(t, 0.8)) * (1.0 - 0.15 * t)
		yla.append(a + d * t + n * h)
		ala.append(a + d * t - n * h)
	var koko := yla.duplicate()
	var r := ala.duplicate()
	r.reverse()
	koko.append_array(r)
	_c.draw_colored_polygon(Geometry2D.offset_polygon(koko, 0.05)[0], v.darkened(0.65))
	for puoli: Array in [[yla, v.lightened(0.18)], [ala, v.darkened(0.18)]]:
		for i in 16:
			_c.draw_colored_polygon(PackedVector2Array([a + d * (i / 16.0), puoli[0][i], puoli[0][i + 1], a + d * ((i + 1) / 16.0)]) if i > 0 and i < 15 else
				(PackedVector2Array([a, puoli[0][1], a + d / 16.0]) if i == 0 else PackedVector2Array([a + d * (15.0 / 16.0), puoli[0][15], b])), puoli[1])
	_c.draw_line(a, b, v.darkened(0.45), 0.025)
	for i in range(2, 7):
		var t := i / 8.0
		for s: float in [-1.0, 1.0]:
			_c.draw_line(a + d * t, a + d * (t + 0.13) + n * s * sin(PI * pow(t, 0.8)) * 0.7, v.darkened(0.35), 0.014)


func _kaari(a: Vector2, k: Vector2, b: Vector2, v: Color, lev: float) -> void:
	var pts := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		pts.append(a.lerp(k, t).lerp(k.lerp(b, t), t))
	_c.draw_polyline(pts, v.darkened(0.6), lev + 0.05)
	_c.draw_polyline(pts, v, lev)
	for i in pts.size():
		pts[i] -= Vector2(lev * 0.2, 0)
	_c.draw_polyline(pts, v.lightened(0.3), lev * 0.3)


func _symboli(nimi: String, c: Vector2, s: float) -> void:
	_alusta(c, s)
	match nimi:
		"kirsikka":
			_kaari(Vector2(-0.42, 0.3), Vector2(-0.3, -0.45), Vector2(0.22, -0.86), Color(0.35, 0.55, 0.16), 0.07)
			_kaari(Vector2(0.45, 0.38), Vector2(0.5, -0.3), Vector2(0.22, -0.86), Color(0.35, 0.55, 0.16), 0.07)
			_lehti(Vector2(0.2, -0.8), Vector2(0.95, -0.52), 0.22)
			_pallo(Vector2(0.45, 0.46), 0.42, Color(0.83, 0.05, 0.09))
			_pallo(Vector2(-0.42, 0.38), 0.46, Color(0.88, 0.05, 0.09))
		"sitruuna":
			_alusta(c, s, -0.42, Vector2(1.18, 0.86))
			for x: float in [-1.0, 1.0]:
				_ympyra(Vector2(x * 0.72, 0), 0.2, Color(0.35, 0.27, 0.02))
				_ympyra(Vector2(x * 0.71, 0), 0.15, Color(0.95, 0.76, 0.1))
			_pallo(Vector2.ZERO, 0.78, Color(0.98, 0.84, 0.1))
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			for i in 46:
				var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.66
				_ympyra(p, 0.016, Color(0.72, 0.52, 0.02, 0.5))
			_alusta(c, s)
			_lehti(Vector2(0.52, -0.5), Vector2(0.98, -0.88), 0.16)
		"appelsiini":
			_pallo(Vector2(0, 0.1), 0.8, Color(0.98, 0.5, 0.05))
			var rng := RandomNumberGenerator.new()
			rng.seed = 9
			for i in 80:
				var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.72 + Vector2(0, 0.1)
				_ympyra(p, 0.015, Color(0.7, 0.28, 0.0, 0.5))
			_lehti(Vector2(0.02, -0.62), Vector2(0.72, -0.86), 0.2)
			for i in 5:
				_c.draw_line(Vector2(0, -0.6), Vector2(0, -0.6) + Vector2.from_angle(TAU * i / 5.0 + 0.3) * 0.13, Color(0.2, 0.36, 0.08), 0.06)
			_ympyra(Vector2(0, -0.6), 0.05, Color(0.4, 0.28, 0.1))
		"luumu":
			_kaari(Vector2(0.05, -0.62), Vector2(0.08, -0.85), Vector2(0.24, -0.95), Color(0.42, 0.28, 0.12), 0.08)
			_lehti(Vector2(0.08, -0.72), Vector2(-0.68, -0.8), 0.2)
			_alusta(c, s, 0.28, Vector2(0.86, 1.04))
			_pallo(Vector2(0, 0.12), 0.76, Color(0.36, 0.12, 0.5))
			var uurre := PackedVector2Array()
			for i in 21:
				var a := lerpf(-1.45, 1.35, i / 20.0)
				uurre.append(Vector2(0.02 + cos(a) * 0.3, 0.12 + sin(a) * 0.7))
			_c.draw_polyline(uurre, Color(0.16, 0.03, 0.26, 0.85), 0.045)
			for i in uurre.size():
				uurre[i] += Vector2(0.04, 0)
			_c.draw_polyline(uurre, Color(0.75, 0.55, 0.9, 0.35), 0.025)
		"rypale":
			_kaari(Vector2(0.0, -0.55), Vector2(0.02, -0.8), Vector2(0.2, -0.96), Color(0.45, 0.32, 0.14), 0.08)
			_lehti(Vector2(0.0, -0.66), Vector2(-0.8, -0.72), 0.27)
			for rivi in 5:
				var m: int = [4, 4, 3, 2, 1][rivi]
				for i in m:
					var p := Vector2((i - (m - 1) / 2.0) * 0.4 + (0.05 if rivi == 0 else 0.0), -0.42 + rivi * 0.3)
					_pallo(p, 0.235, Color(0.42, 0.17, 0.6) if (rivi + i) % 3 else Color(0.5, 0.2, 0.62), 0.045)
		"meloni":
			_alusta(c + Vector2(0, -0.32) * s, s, -0.16)
			for k: Array in [[1.02, Color(0.03, 0.16, 0.05)], [0.97, Color(0.12, 0.46, 0.14)], [0.86, Color(0.55, 0.78, 0.32)], [0.82, Color(0.95, 0.96, 0.8)], [0.76, Color(0.96, 0.45, 0.42)], [0.72, Color(0.9, 0.12, 0.16)], [0.5, Color(0.95, 0.2, 0.22)], [0.28, Color(0.98, 0.3, 0.3)]]:
				var pts := PackedVector2Array()
				for i in 41:
					var a := PI * i / 40.0
					pts.append(Vector2(cos(a), sin(a) * 1.05) * k[0] + Vector2(0, -0.05 if k[0] > 1.0 else 0.0))
				_c.draw_colored_polygon(pts, k[1])
			for i in 9:  # kuoren raidat
				var a := PI * (i + 0.5) / 9.0
				_c.draw_line(Vector2(cos(a), sin(a) * 1.05) * 0.88, Vector2(cos(a + 0.05), sin(a + 0.05) * 1.05) * 0.96, Color(0.03, 0.26, 0.07), 0.07)
			for q: Array in [[0.55, 0.4], [0.58, 0.95], [0.6, 1.57], [0.58, 2.2], [0.55, 2.74], [0.33, 0.8], [0.34, 1.57], [0.33, 2.35]]:
				var p := Vector2(cos(q[1]), sin(q[1]) * 1.05) * float(q[0])
				var d := p.normalized()
				var o := d.orthogonal()
				_c.draw_colored_polygon(PackedVector2Array([p - d * 0.075, p + o * 0.036 + d * 0.02, p + d * 0.062, p - o * 0.036 + d * 0.02]), Color(0.09, 0.04, 0.03))
				_ympyra(p + d * 0.026, 0.038, Color(0.09, 0.04, 0.03))
				_ympyra(p - o * 0.012 + d * 0.02, 0.012, Color(0.6, 0.5, 0.45))
			_c.draw_line(Vector2(-0.7, 0.035), Vector2(0.7, 0.035), Color(1, 0.7, 0.68, 0.6), 0.03)
		"kello":
			_ympyra(Vector2(0, -0.83), 0.15, Color(0.3, 0.17, 0.02))
			_ympyra(Vector2(0, -0.83), 0.1, Color(0.93, 0.68, 0.16))
			_pallo(Vector2(0, 0.76), 0.2, Color(0.85, 0.55, 0.1), 0.05)
			var lev := func(t: float) -> float: return 0.2 + 0.34 * smoothstep(0.0, 0.35, t) + 0.3 * pow(t, 3.2)
			for kerros in 2:
				var iso := 0.05 if kerros == 0 else 0.0
				for i in 40:
					var u0 := -1.0 + i / 20.0
					var u1 := -1.0 + (i + 1) / 20.0
					var pts := PackedVector2Array()
					for j in 21:
						var t := j / 20.0
						pts.append(Vector2(u0 * (lev.call(t) + iso), lerpf(-0.76 - iso, 0.56 + iso, t)))
					for j in range(20, -1, -1):
						var t := j / 20.0
						pts.append(Vector2(u1 * (lev.call(t) + iso), lerpf(-0.76 - iso, 0.56 + iso, t)))
					var x := u0 + 0.025
					var kulta := Color(0.62, 0.36, 0.04).lerp(Color(0.97, 0.74, 0.16), smoothstep(-1.0, -0.55, x) * smoothstep(1.0, 0.1, x))
					kulta = kulta.lerp(Color(1.0, 0.96, 0.7), exp(-pow((x + 0.42) / 0.13, 2.0)) * 0.95).lerp(Color(1.0, 0.86, 0.4), exp(-pow((x - 0.75) / 0.1, 2.0)) * 0.5)
					_c.draw_colored_polygon(pts, kulta if kerros == 1 else Color(0.3, 0.17, 0.02))
			for q: Array in [[0.56, 0.93, 0.085], [0.3, 0.585, 0.022], [0.36, 0.605, 0.022]]:  # kellon huuli ja koristeraidat
				_c.draw_line(Vector2(-q[1], q[0]), Vector2(q[1], q[0]), Color(0.3, 0.17, 0.02), q[2] * 2.0 + 0.03)
				_c.draw_line(Vector2(-q[1] + 0.02, q[0]), Vector2(q[1] - 0.02, q[0]), Color(0.88, 0.62, 0.12), q[2] * 1.6)
				_c.draw_line(Vector2(-q[1] * 0.75, q[0] - q[2] * 0.35), Vector2(-q[1] * 0.1, q[0] - q[2] * 0.35), Color(1, 0.95, 0.7), q[2] * 0.6)
		"bar":
			_laatta(Rect2(-1.62, -0.62, 3.24, 1.24), 0.2, Color(0.25, 0.14, 0.02))
			_laatta(Rect2(-1.56, -0.56, 3.12, 1.12), 0.16, Color(0.98, 0.78, 0.2))
			_laatta(Rect2(-1.56, -0.56, 3.12, 0.5), 0.16, Color(1.0, 0.9, 0.5))
			_laatta(Rect2(-1.44, -0.44, 2.88, 0.88), 0.1, Color(0.06, 0.06, 0.09))
			_laatta(Rect2(-1.42, -0.42, 2.84, 0.36), 0.09, Color(0.2, 0.2, 0.27))
			_teksti("BAR", Vector2(0, 0.31), 0.9, Color(1, 1, 1), "lihava", 0.0, 1.24)
		"seiska":
			var k := PackedVector2Array([Vector2(-0.62, -0.86), Vector2(0.74, -0.86), Vector2(0.74, -0.5), Vector2(0.42, -0.02), Vector2(0.22, 0.42), Vector2(0.14, 0.88),
				Vector2(-0.38, 0.88), Vector2(-0.28, 0.38), Vector2(-0.06, -0.06), Vector2(0.2, -0.42), Vector2(-0.24, -0.42), Vector2(-0.34, -0.24), Vector2(-0.62, -0.24)])
			for q: Array in [[0.15, Color(0.28, 0.02, 0.02)], [0.1, Color(1.0, 0.82, 0.25)], [0.035, Color(0.45, 0.02, 0.03)]]:
				_c.draw_colored_polygon(Geometry2D.offset_polygon(k, q[0], Geometry2D.JOIN_ROUND)[0], q[1])
			_c.draw_colored_polygon(k, Color(0.88, 0.05, 0.07))
			_c.draw_polyline(PackedVector2Array([Vector2(-0.55, -0.32), Vector2(-0.55, -0.79), Vector2(0.66, -0.79)]), Color(1, 0.6, 0.55), 0.07)
			_c.draw_polyline(PackedVector2Array([Vector2(0.02, -0.02), Vector2(-0.2, 0.42), Vector2(-0.29, 0.82)]), Color(1, 0.55, 0.5), 0.06)
			_c.draw_polyline(PackedVector2Array([Vector2(0.68, -0.48), Vector2(0.36, -0.02), Vector2(0.16, 0.42), Vector2(0.09, 0.84)]), Color(0.55, 0.0, 0.03), 0.07)
	_c.draw_set_transform(Vector2.ZERO)


func _laatta(r: Rect2, sade: float, v: Color) -> void:
	var pts := PackedVector2Array()
	for k: Array in [[r.position + Vector2(sade, sade), PI], [Vector2(r.end.x - sade, r.position.y + sade), PI * 1.5], [r.end - Vector2(sade, sade), 0.0], [Vector2(r.position.x + sade, r.end.y - sade), PI / 2.0]]:
		for i in 9:
			pts.append((k[0] as Vector2) + Vector2.from_angle(float(k[1]) + PI / 2.0 * i / 8.0) * sade)
	_c.draw_colored_polygon(pts, v)


## Teksti keskitettynä pisteen x-kohtaan, perusviiva p.y; korkeus = fontin koko samoissa yksiköissä kuin piirto. lev = venytys.
func _teksti(t: String, p: Vector2, koko: float, v: Color, fontti := "virallinen", kohdistus := 0.0, lev := 1.0, rivi := false) -> float:
	var f := Kyltit.fontti(fontti)
	var x := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x
	var s := koko / 200.0
	var vanha := _muunnos
	_c.draw_set_transform_matrix(vanha * Transform2D(0.0, Vector2(s * lev, s), 0.0, p + Vector2((-0.5 + kohdistus * 0.5) * x * s * lev, 0)))
	_c.draw_string(f, Vector2.ZERO, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 200, v)
	_c.draw_set_transform_matrix(vanha)
	return x * s * lev


var _muunnos := Transform2D()


func _symbolit() -> void:
	for i in M.SYMBOLIT.size():
		var r := Rect2(Vector2(i % 3, i / 3) * RUUTU * 2.0, RUUTU * 2.0)
		_c.draw_rect(r, Color(0.985, 0.975, 0.94))
		var s := RUUTU.y * 2.0 * 0.44 * (0.94 if M.SYMBOLIT[i] == "bar" else 1.0)
		_muunnos = Transform2D(0.0, Vector2(s, s), 0.0, r.get_center())
		_symboli(M.SYMBOLIT[i], r.get_center(), s)
	_muunnos = Transform2D()


# --- Paneeli ----------------------------------------------------------------------------------------------------------

func _paneeli() -> void:
	_muunnos = Transform2D(0.0, Vector2(2, 2), 0.0, Vector2.ZERO)
	_c.draw_set_transform_matrix(_muunnos)
	_c.draw_rect(Rect2(Vector2.ZERO, M.KUVA), HARMAA)
	_otsikko()
	_voittotaulu()
	_naytot()
	_rullakentta()
	_konsoli()
	_kannet()


func _p(x: float, v: float) -> Vector2:
	return M.paneeli_px(x, v)


## Suorakaide paneelin mitoissa: vasen x, alareuna v, leveys, korkeus.
func _alue(x: float, v: float, w: float, h: float) -> Rect2:
	return Rect2(_p(x, v + h), Vector2(w, h) * M.PX)


func _kehys(r: Rect2, v: Color, lev := 2.5) -> void:
	_c.draw_rect(r, v, false, lev)


func _t(t: String, x: float, v: float, mm: float, vari: Color, fontti := "virallinen", kohdistus := 0.0, lev := 1.0) -> float:
	return _teksti(t, _p(x, v), mm * 0.001 * M.PX, vari, fontti, kohdistus, lev)


## Piirtää yksikköruudun symbolin paneeliin; palauttaa piirron pikselimittoihin.
func _pieni_symboli(nimi: String, c: Vector2, s: float) -> void:
	var vanha := _muunnos
	var k := vanha * c
	_muunnos = Transform2D(0.0, Vector2(s, s) * 2.0, 0.0, k)
	_symboli(nimi, k, s * 2.0)
	_muunnos = vanha
	_c.draw_set_transform_matrix(vanha)


func _apila(c: Vector2, h: float, v: Color) -> void:
	for q: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		_ympyra(c + q * h * 0.6, h * 0.44, v)
	_c.draw_colored_polygon(PackedVector2Array([c + Vector2(0.1, 0.4) * h, c + Vector2(0.75, 1.3) * h, c + Vector2(0.55, 1.4) * h, c + Vector2(-0.1, 0.5) * h]), v)


func _otsikko() -> void:
	var r := _alue(-M.PL / 2.0, M.V_OTSIKKO, M.PL, M.PK - M.V_OTSIKKO)
	for i in 24:
		_c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * i / 24.0), Vector2(r.size.x, r.size.y / 24.0 + 1.0)), PUNA.lightened(0.1).lerp(PUNA.darkened(0.12), i / 23.0))
	_apila(_p(-0.218, 0.504), 0.0165 * M.PX, Color(0.62, 0.6, 0.58))
	for q: Array in [[Vector2(0.0018, -0.0018), Color(0.35, 0.03, 0.02)], [Vector2.ZERO, KERMA]]:
		_t("POTTI", -0.19 + q[0].x, 0.484 + q[0].y, 62.0, q[1], "cooper", 1.0, 1.05)
	# Kolme seiskaa tähtien välissä.
	for i in 3:
		var x := 0.085 + i * 0.062
		for k in 5:
			_c.draw_line(_p(x - 0.028, 0.478 + k * 0.012), _p(x - 0.017, 0.478 + k * 0.012), Color(0.45, 0.05, 0.03), 5.0)
		_pieni_symboli("seiska", _p(x, 0.505), 0.024 * M.PX)
	for k in 5:
		_c.draw_line(_p(0.227, 0.478 + k * 0.012), _p(0.238, 0.478 + k * 0.012), Color(0.45, 0.05, 0.03), 5.0)
	_c.draw_rect(_alue(-M.PL / 2.0, M.V_OTSIKKO, M.PL, 0.0022), KERMA)


func _voittotaulu() -> void:
	for palsta in 2:
		var lista: Array = M.PALSTAT[palsta]
		_t("LINJAN VOITTO  mk", M.PALSTA_X[palsta] + 0.002, M.TAULU_YLA + 0.0035, 7.0, TUMMA, "virallinen", 1.0)
		for i in lista.size():
			var r := M.rivin_alue(palsta, i)
			var px := _alue(r.position.x, r.position.y, r.size.x, r.size.y - 0.0015)
			_laatta(px, 9.0, Color(0.9, 0.9, 0.87) if i % 2 == 0 else Color(0.82, 0.83, 0.82))
			var nimi: String = lista[i]
			var n := 3
			if nimi.begins_with("kirsikka") and nimi.length() > 8:
				n = int(nimi.right(1))
				nimi = "kirsikka"
			var cv := r.position.y + (r.size.y - 0.0015) / 2.0
			var lev: float = 0.0305 if nimi == "bar" else 0.027
			for k in 3:
				var p := _p(r.position.x + 0.0155 + k * lev, cv)
				if k < n:
					_pieni_symboli(nimi, p, (0.0082 if nimi == "bar" else 0.0112) * M.PX)
				else:
					_c.draw_line(p - Vector2(20, 0), p + Vector2(20, 0), Color(0.45, 0.45, 0.45), 5.0)
			_t(str(Peli.TAULU[lista[i]]), r.end.x - 0.004, cv - 0.0062, 19.0, Color(0.72, 0.06, 0.04), "lihava", -1.0)
	var a := _alue(M.PALSTA_X[0] - 0.003, M.V_TAULU + 0.008, 0.273, M.V_OTSIKKO - M.V_TAULU - 0.0125)
	_kehys(a, TUMMA)
	# Kirsikat maksavat vasemmalta: ohje viimeisen rivin alla.
	_t("Kirsikka maksaa vasemmalta luettuna.", M.PALSTA_X[1] + 0.002, 0.2865, 5.6, TUMMA, "virallinen", 1.0)
	# Peliohje keskellä.
	var o := _alue(0.017, M.V_TAULU + 0.008, 0.07, M.V_OTSIKKO - M.V_TAULU - 0.0125)
	_kehys(o, Color(0.72, 0.1, 0.06))
	_t("PELIOHJE", 0.052, 0.446, 8.0, Color(0.72, 0.06, 0.04), "lihava")
	var rivit := ["1 mk = 1 peli", "5 mk = 5 peliä", "", "Panos 1–5 linjaa.", "Tappion jälkeen", "voit LUKITA", "rullia, ei kahta", "kertaa peräkkäin.", "", "TUPLAUS:", "PIENI 1–6", "SUURI 8–13", "7 häviää aina.", "", "Tuplaus enintään", "%d mk asti." % Peli.TUPLA_MAX]
	for i in rivit.size():
		_t(rivit[i], 0.0205, 0.434 - i * 0.0102, 7.4, TUMMA, "virallinen", 1.0)


func _naytot() -> void:
	_kehys(_alue(0.091, 0.398, 0.163 + 0.006, 0.057), TUMMA)
	for q: Array in [[M.PIENI, "PIENI", "1–6"], [M.SUURI, "SUURI", "8–13"]]:
		var c: Vector2 = q[0]
		_laatta(_alue(c.x - M.VALO_K.x / 2.0, c.y - M.VALO_K.y / 2.0, M.VALO_K.x, M.VALO_K.y), 10.0, Color(0.06, 0.12, 0.08))
		_laatta(_alue(c.x - M.VALO_K.x / 2.0 + 0.0014, c.y - M.VALO_K.y / 2.0 + 0.0014, M.VALO_K.x - 0.0028, M.VALO_K.y - 0.0028), 8.0, Color(0.1, 0.4, 0.2))
		_t(q[1], c.x, c.y + 0.0012, 11.0, Color(0.93, 0.98, 0.9), "lihava")
		_t(q[2], c.x, c.y - 0.0105, 9.5, Color(0.93, 0.98, 0.9))
	for q: Array in [[M.VOITTO, "VOITTO"], [M.PELIT, "PELIMARKAT"]]:
		_t(q[1], q[0].x - M.NAYTTO_K.x / 2.0, q[0].y + M.NAYTTO_K.y / 2.0 + 0.0056, 8.2, TUMMA, "lihava", 1.0)
	# Raha-automaattiyhdistyksen kilpi ja ikäraja.
	var r := _alue(0.178, 0.288, 0.082, 0.1)
	_kehys(r, TUMMA)
	_apila(_p(0.219, 0.363), 0.0125 * M.PX, TUMMA)
	_t("RAHA-AUTOMAATTI-", 0.219, 0.333, 6.6, TUMMA, "lihava")
	_t("YHDISTYS", 0.219, 0.3255, 6.6, TUMMA, "lihava")
	_t("Pelaaminen sallittu", 0.219, 0.311, 6.4, TUMMA)
	_t("15 vuotta täyttäneille", 0.219, 0.303, 6.4, TUMMA)
	_t("Nro 4711", 0.219, 0.2925, 5.6, Color(0.72, 0.1, 0.06))


func _rullakentta() -> void:
	# Punainen nauha voitonmaksunapin ympärillä.
	var n := _alue(-M.PL / 2.0, M.V_NAUHA, M.PL, M.V_TAULU - M.V_NAUHA)
	_c.draw_rect(n, PUNA)
	for v: float in [M.V_NAUHA + 0.0035, M.V_TAULU - 0.0055]:
		_c.draw_rect(_alue(-M.PL / 2.0, v, M.PL, 0.002), KERMA)
	_t("KOLME SAMAA LINJALLA", -0.25, 0.2325, 15.5, KERMA, "lihava", 1.0)
	_t("Panosta 1–5 pelimarkkaa: joka markka avaa yhden linjan", -0.25, 0.2145, 8.4, KERMA, "virallinen", 1.0)
	_t("VOITON-", 0.153, 0.2305, 13.0, KERMA, "lihava", 1.0)
	_t("MAKSU", 0.153, 0.2165, 13.0, KERMA, "lihava", 1.0)
	# Linjat: nauhat, viivat ikkunoiden väleissä ja numeroruudut.
	var kentta := _alue(-0.2655, 0.008, 0.415, M.V_NAUHA - 0.0165)
	_kehys(kentta, TUMMA)
	for i: int in [4, 3, 2, 1, 0]:
		var l: Dictionary = M.LINJAT[i]
		var vari: Color = l.vari
		var pisteet := PackedVector2Array([_p(M.NAUHA_X.y - 0.002, M.RULLA_V + float(l.nauha))])
		var rivi := func(k: int) -> float: return -float(l.rivit[k]) * M.RIVI
		var kalt: float = (float(rivi.call(1)) - float(rivi.call(0))) / (M.RULLA_X[1] - M.RULLA_X[0])
		pisteet.append(_p(M.RULLA_X[0] - M.IKKUNA.x / 2.0 - 0.0085, M.RULLA_V + rivi.call(0) - kalt * (M.IKKUNA.x / 2.0 + 0.0085)))
		for k in 3:
			pisteet.append(_p(M.RULLA_X[k], M.RULLA_V + rivi.call(k)))
		pisteet.append(_p(M.RULLA_X[2] + M.IKKUNA.x / 2.0 + 0.006, M.RULLA_V + rivi.call(2) + kalt * (M.IKKUNA.x / 2.0 + 0.006)))
		pisteet.append(_p(M.RUUTU_X, M.RULLA_V + float(l.ruutu)))
		_c.draw_polyline(pisteet, vari.darkened(0.55), 11.0)
		_c.draw_polyline(pisteet, vari, 6.5)
		var nr := _alue(M.NAUHA_X.x, M.RULLA_V + float(l.nauha) - M.NAUHA_K / 2.0, M.NAUHA_X.y - M.NAUHA_X.x, M.NAUHA_K)
		_laatta(nr, 8.0, vari.darkened(0.6))
		_laatta(nr.grow(-4.0), 6.0, vari)
		var tv := Color(0.1, 0.08, 0.05) if i == 3 else Color(1, 0.98, 0.92)
		_t("%d. PELIMARKKA" % (i + 1), (M.NAUHA_X.x + M.NAUHA_X.y) / 2.0, M.RULLA_V + float(l.nauha) - 0.0031, 9.3, tv, "lihava")
		var rr := _alue(M.RUUTU_X - M.RUUTU_K / 2.0, M.RULLA_V + float(l.ruutu) - M.RUUTU_K / 2.0, M.RUUTU_K, M.RUUTU_K)
		_laatta(rr, 8.0, vari.darkened(0.6))
		_laatta(rr.grow(-4.0), 6.0, vari)
		_t(str(i + 1), M.RUUTU_X, M.RULLA_V + float(l.ruutu) - 0.0048, 14.0, tv, "lihava")
	for x: float in M.RULLA_X:
		_laatta(_alue(x - M.IKKUNA.x / 2.0 - 0.004, M.RULLA_V - M.IKKUNA.y / 2.0 - 0.004, M.IKKUNA.x + 0.008, M.IKKUNA.y + 0.008), 16.0, Color(0.05, 0.05, 0.055))
	# Kolikkorako ja ohje.
	_t("1 mk", M.KOLIKKORAKO.x, 0.1435, 13.0, TUMMA, "lihava")
	_t("5 mk", M.KOLIKKORAKO.x, 0.157, 13.0, TUMMA, "lihava")
	var nuoli := _p(M.KOLIKKORAKO.x, 0.1295)
	_c.draw_colored_polygon(PackedVector2Array([nuoli + Vector2(-16, -34), nuoli + Vector2(16, -34), nuoli + Vector2(0, -6)]), Color(0.72, 0.06, 0.04))
	var o := _alue(0.206, 0.03, 0.057, 0.14)
	_kehys(o, TUMMA)
	for i in 7:
		_t(["Vika-", "ilmoitus", "hoitajalle.", "", "Pelimarkat", "takaisin:", "VOITONMAKSU"][i], 0.2345, 0.157 - i * 0.0092, 6.8, TUMMA, "lihava" if i == 6 else "virallinen", 0.0, 0.92)
	_apila(_p(0.2345, 0.06), 0.013 * M.PX, TUMMA)


func _konsoli() -> void:
	var r := Rect2(M.konsoli_px(-M.PL / 2.0, 0.0), Vector2(M.PL, M.KS) * M.PX)
	for i in 20:
		_c.draw_rect(Rect2(r.position + Vector2(0, r.size.y * i / 20.0), Vector2(r.size.x, r.size.y / 20.0 + 1.0)), HARMAA.lightened(0.05).lerp(HARMAA.darkened(0.06), i / 19.0))
	var kt := func(t: String, x: float, s: float, mm: float, v: Color, f := "lihava") -> void:
		_teksti(t, M.konsoli_px(x, s), mm * 0.001 * M.PX, v, f)
	var a := M.konsoli_px(-0.23, 0.0105)
	var b := M.konsoli_px(-0.024, 0.0105)
	_c.draw_polyline(PackedVector2Array([a + Vector2(0, 18), a, b, b + Vector2(0, 18)]), TUMMA, 4.0)
	_c.draw_rect(Rect2(M.konsoli_px(-0.127, 0.0105) - Vector2(118, 20), Vector2(236, 40)), HARMAA.lightened(0.02))
	kt.call("LUKITUS", -0.127, 0.0138, 11.0, TUMMA)
	kt.call("PIENI", 0.031, 0.0138, 11.0, TUMMA)
	kt.call("SUURI", 0.109, 0.0138, 11.0, TUMMA)
	kt.call("– PANOS +", 0.07, 0.0685, 10.0, TUMMA)
	kt.call("PELAA", 0.198, 0.0525, 12.0, TUMMA)


func _kannet() -> void:
	_c.draw_rect(Rect2(0, M.KANNET_Y - 4.0, M.KUVA.x, M.KUVA.y - M.KANNET_Y + 4.0), Color(0.05, 0.05, 0.05))
	var tekstit := {"l1": "1", "l2": "2", "l3": "3", "pieni": "PIENI", "suuri": "SUURI", "pelaa": "PELAA", "maksu": "MAKSU"}
	for k: String in M.NAPIT:
		var r := M.kansi_px(k)
		var v: Color = M.NAPIT[k][1]
		_c.draw_rect(r.grow(3.0), v)
		for i in 10:  # lampun hehku kannen keskellä
			var g := r.grow_individual(-r.size.x * 0.045 * i, -r.size.y * 0.045 * i, -r.size.x * 0.045 * i, -r.size.y * 0.045 * i)
			_laatta(g, minf(g.size.x, g.size.y) * 0.4, v.lerp(v.lightened(0.3), i / 9.0))
		var iso: bool = (tekstit[k] as String).length() == 1
		_teksti(tekstit[k], r.get_center() + Vector2(0, 30 if iso else 13), 84.0 if iso else 38.0, Color(0.1, 0.06, 0.03) if k in ["suuri", "maksu", "pieni"] else Color(1, 0.98, 0.94), "lihava")
