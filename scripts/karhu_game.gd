extends CanvasLayer
## Karhukätkö (#250 P12): hämärä niitty kätkön ikkunasta. Odota, että karhu tulee metsästä, tähtää etsimellä (hiiri) ja ota kuva (klikkaus/Väli).
## Kuvassa karhu keskellä ja isona + pystyssä (katsoo kameraan) = paljon pisteitä. Humala (drunk 0..1) heiluttaa etsintä; filmiä kuusi ruutua.
## finished(best: int, shots: int): paras kuva (0-100), otetut ruudut. Esc lopettaa kesken.

signal finished(best: int, shots: int)

const Roiskeet := preload("res://scripts/roiskeet.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")
const Lavastus := preload("res://scripts/minilavastus.gd")
const Beast := preload("res://scripts/beast.gd")
const W := 1280.0
const H := 720.0
const INK := Color(0.1, 0.08, 0.06)
const FRAME := Vector2(240, 170)  # etsimen kehys
const FILM := 6
const HORIZON := 360.0
const SILMA := 1.25  # kameran korkeus: tällä karhun koko ruudulla vastaa jalkojen etäisyyttä horisontista
const FOV := 30.0
const F := 1343.6  # polttoväli kuvapisteinä: 360 / tan(FOV / 2)

var drunk := 0.0
var _t := 0.0
var _bears: Array = []  # {x, y, vx, size, stand, ttl, seen}
var _next_bear := 2.5
var _shots := 0
var _best := 0
var _last := -1
var _flash := 0.0
var _msg := ""
var _msg_t := 0.0
var _sparks: Array = []
var _aim := Vector2(W / 2.0, H / 2.0)
var _mouse := Vector2(W / 2.0, H / 2.0)
var _finished := false
var _over := false
var _root: Control
var _keys: Control
var _lava: Node
var _solmut: Array = []  # [karhun tiedot, Beast]
var _kuvat: Array = []  # otetut kuvat [ImageTexture, pisteet]
var _kuva_t := 9.0  # viimeisimmän kuvan ikä
var _kohina := FastNoiseLite.new()


func _ready() -> void:
	add_to_group("esc_lopettaa")
	CamCtl.free_mouse = true  # muuten kameraohjain lukitsee hiiren takaisin eikä etsin/ote seuraa kursoria
	layer = 6
	_lavasta()
	_root = Control.new()
	_root.anchor_right = 1.0
	_root.anchor_bottom = 1.0
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.draw.connect(_draw_root)
	add_child(_root)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_say("Odota hiljaa. Karhu tulee kun tulee.", 3.0)


func _input(ev: InputEvent) -> void:
	if _finished:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE or ev.keycode == KEY_F:
			_end()
		elif ev.keycode == KEY_SPACE or ev.keycode == KEY_ENTER or ev.keycode == KEY_E:
			if _over:
				_end()
			else:
				_shoot()
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseMotion:
		_mouse = _root.get_local_mouse_position()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_mouse = _root.get_local_mouse_position()
		if _over:
			_end()
		else:
			_shoot()


func _exit_tree() -> void:
	CamCtl.free_mouse = false


func _end() -> void:
	if _finished:
		return
	_finished = true
	finished.emit(_best, _shots)
	queue_free()


func _say(t: String, d := 1.8) -> void:
	_msg = t
	_msg_t = d


func _process(delta: float) -> void:
	if _finished:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	_msg_t = maxf(0.0, _msg_t - delta)
	MG.sparks_step(_sparks, delta)
	# Etsin: hiiri + käden tärinä (aina vähän, humalassa paljon).
	var amp := 5.0 + drunk * 46.0
	var sway := Vector2(sin(_t * 2.3) + 0.6 * sin(_t * 5.1 + 1.0), cos(_t * 1.9 + 0.5) + 0.6 * sin(_t * 4.3)) * amp
	_aim = _aim.lerp(_mouse + sway, minf(1.0, delta * 12.0))
	_next_bear -= delta
	if _next_bear <= 0.0 and _bears.size() < 2 and not _over:
		_spawn()
		_next_bear = randf_range(4.0, 8.0)
	for b in _bears:
		b.ttl -= delta
		b.stand = maxf(0.0, b.stand - delta)
		if b.stand <= 0.0 and randf() < delta * 0.25:
			b.stand = 1.6  # nousee takajaloilleen haistelemaan
		var sp := 0.0 if b.stand > 0.0 else 1.0
		b.x += b.vx * delta * sp
		b.y = HORIZON + 30.0 + b.size * 70.0 + sin(_t * 0.7 + b.x * 0.01) * 6.0
	_kuva_t += delta
	_bears = _bears.filter(func(b: Dictionary) -> bool: return b.ttl > 0.0 and b.x > -200.0 and b.x < W + 200.0)
	_paivita_karhut(delta)
	if not _over and _shots >= FILM:
		_over = true
		_say("Filmi loppu. Paras kuva %d / 100." % _best, 99.0)
	_keys.set_text("[Väli] tai [Klikkaus] Ota kuva (%d/%d ruutua)   [Esc] Lopeta" % [_shots, FILM] if not _over else "[Väli] Valmis")
	_root.queue_redraw()


## Karhun keskikohta ruudulla: pystyssä ylempänä, jotta pää mahtuu kuvaan.
func _keskus(b: Dictionary) -> Vector2:
	return Vector2(b.x, b.y - (90.0 if b.stand > 0.0 else 55.0) * (0.6 + b.size * 0.8))


func _spawn() -> void:
	var dir := 1.0 if randf() < 0.5 else -1.0
	var size := randf_range(0.5, 1.0)
	_bears.append({"x": -120.0 if dir > 0.0 else W + 120.0, "y": HORIZON + 80.0, "vx": dir * randf_range(35.0, 60.0),
		"size": size, "stand": 0.0, "ttl": 22.0})
	Sfx.play("alert", -14.0, 0.6)


func _shoot() -> void:
	if _shots >= FILM:
		return
	_shots += 1
	_flash = 1.0
	Sfx.play("door_close", -6.0, 1.6)
	var rect := Rect2(_aim - FRAME / 2.0, FRAME)
	var score := 0
	for b in _bears:
		var c := _keskus(b)
		if rect.has_point(c):
			var off: float = (c - _aim).length() / (FRAME.length() * 0.5)
			var s := int(50.0 * (1.0 - off) + 30.0 * b.size + (20.0 if b.stand > 0.0 else 0.0))
			score = maxi(score, clampi(s, 1, 100))
	_last = score
	_ota_talteen(score)
	_best = maxi(_best, score)
	if score == 0:
		_say("Pelkkää niittyä.", 1.5)
	elif score < 60:
		_say("Karhu näkyy, mutta kuva ei ole hyvä (%d)." % score, 1.8)
	else:
		_say("Upea kuva! (%d)" % score, 2.0)
		MG.sparks_burst(_sparks, _aim, Color(1.0, 0.9, 0.4), 22)
		Sfx.palaute("onnistuminen")


# --- 3D-lavastus --------------------------------------------------------------------------

## Kuhmon karhukätkö illalla: suoniitty, lampi, kuusikko ja matala aurinko puiden takana. Kamera on kätkön ikkunan
## takana origossa ja katsoo -Z-suuntaan; pelin 2D-paikka (b.x, b.y) on karhun jalkojen paikka ruudulla.
func _lavasta() -> void:
	_kohina.seed = 9
	_kohina.frequency = 0.07
	_lava = Lavastus.luo(self, {"yla": Color(0.25, 0.3, 0.52), "ala": Color(1.0, 0.66, 0.4), "usva": Color(0.86, 0.6, 0.46), "tiheys": 0.0065,
		"aurinko": Vector3(-10, 166, 0), "valo": Color(1.0, 0.66, 0.36), "teho": 1.7, "varjo": Color(0.6, 0.62, 0.78), "varjoteho": 0.62, "fov": FOV})
	_lava.aurinko.directional_shadow_max_distance = 60.0
	_lava.cam.position = Vector3(0, SILMA, 0)
	_lava.cam.near = 0.1
	# Taivaan kajo kätkön suunnasta, jottei vastavalossa kulkeva karhu jää mustaksi.
	var kajo := DirectionalLight3D.new()
	kajo.rotation_degrees = Vector3(-35, -25, 0)
	kajo.light_color = Color(0.72, 0.78, 1.0)
	kajo.light_energy = 1.0
	_lava.stage.add_child(kajo)
	_lava.pinta(46, 60, func(u: float, v: float) -> Vector3:
		var z := lerpf(-1.5, -95.0, v * v)
		var x := lerpf(-1.0, 1.0, u) * (6.0 - z * 0.75)
		return Vector3(x, _maa(x, z), z), Lavastus.maapinta(), func(_u: float, _v: float, p: Vector3) -> Color:
			var k := _kohina.get_noise_2d(p.x * 3.0, p.z * 3.0) * 0.5 + 0.5
			return Color(0.2, 0.24, 0.1).lerp(Color(0.46, 0.37, 0.17), k))
	_lava.vesi(Vector2(15, 30), Vector3(-10.5, -0.12, -46.0), Color(0.12, 0.14, 0.2), Color(0.95, 0.62, 0.42))
	_lava.ruoho(Rect2(-19, -52, 38, 47), 9000, _maa, 0.4, Color(0.13, 0.16, 0.06), Color(0.66, 0.55, 0.24), func(x: float, z: float) -> float:
		return 0.0 if _lampi(x, z) > 0.35 else 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var puut := []
	for k in 150:
		var z := rng.randf_range(-92.0, -66.0)
		puut.append([Vector3(rng.randf_range(-60.0, 60.0), -0.1, z), rng.randf_range(8.0, 14.0), ["kuusi", "kuusi", "kuusi", "manty", "koivu"][k % 5]])
	for sx: float in [-1.0, 1.0]:  # metsän niemekkeet kehystävät niityn
		for k in 16:
			var z := rng.randf_range(-62.0, -30.0)
			puut.append([Vector3(sx * (rng.randf_range(0.36, 0.62) * -z + 1.5), 0.0, z), rng.randf_range(5.0, 10.0), ["kuusi", "koivu", "kuusi", "manty"][k % 4]])
	_lava.metsa(puut)
	# Kelot ja kannot.
	for k in 5:
		var p := Vector3([-6.5, 5.0, 8.5, -3.0, 2.0][k], 0, [-24.0, -34.0, -22.0, -40.0, -48.0][k])
		p.y = _maa(p.x, p.z)
		var hk: float = [0.5, 3.4, 0.45, 2.6, 4.2][k]
		B.tube(_lava.stage, p, p + Vector3(0.12 * hk, hk, 0.05), 0.13, Color(0.5, 0.46, 0.42))
	# Usvalautat leijuvat matalalla niityn yllä.
	for k in 9:
		var u: MeshInstance3D = Roiskeet.tahra(Color(1.0, 0.82, 0.68, 0.3))
		(u.mesh as QuadMesh).material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		u.scale = Vector3(rng.randf_range(13, 24), rng.randf_range(1.2, 2.4), 1)
		u.position = Vector3(rng.randf_range(-16, 16), 0.5, -27.0 - k * 4.0)
		_lava.stage.add_child(u)
		var tw := u.create_tween().set_loops()
		tw.tween_property(u, "position:x", u.position.x + rng.randf_range(2, 5), rng.randf_range(9, 15)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(u, "position:x", u.position.x, rng.randf_range(9, 15)).set_trans(Tween.TRANS_SINE)
	_ikkuna()


## Kätkön ikkuna-aukko lankkuineen aivan kameran edessä.
func _ikkuna() -> void:
	var z := -1.05
	var puu := Color(0.3, 0.2, 0.13)
	for k in 3:
		B.mesh(_lava.stage, B.boxm(Vector3(1.4, 0.075, 0.03)), Vector3(0, SILMA + 0.268 + k * 0.078, z), puu.darkened(0.12 * (k % 2)))
		B.mesh(_lava.stage, B.boxm(Vector3(1.4, 0.075, 0.03)), Vector3(0, SILMA - 0.262 - k * 0.078, z), puu.darkened(0.12 * ((k + 1) % 2)))
	for sx: float in [-1.0, 1.0]:
		for k in 2:
			B.mesh(_lava.stage, B.boxm(Vector3(0.075, 0.7, 0.035)), Vector3(sx * (0.485 + k * 0.078), SILMA, z + 0.01), puu.darkened(0.1 + 0.1 * k))
	B.mesh(_lava.stage, B.boxm(Vector3(1.1, 0.02, 0.12)), Vector3(0, SILMA - 0.222, z + 0.05), puu.lightened(0.14))  # ikkunalauta


func _lampi(x: float, z: float) -> float:
	return clampf(1.4 - Vector2((x + 10.5) / 6.5, (z + 46.0) / 14.0).length(), 0.0, 1.0)


func _maa(x: float, z: float) -> float:
	return 0.12 * _kohina.get_noise_2d(x * 2.0, z * 2.0) - 0.7 * smoothstep(0.2, 0.7, _lampi(x, z))


func _paivita_karhut(delta: float) -> void:
	for b: Dictionary in _bears:
		if not _solmut.any(func(s: Array) -> bool: return is_same(s[0], b)):
			var n := Beast.new()
			n.kind = "karhu"
			_lava.stage.add_child(n)
			n.set_physics_process(false)
			n.rotation.y = -PI / 2.0 * signf(b.vx)
			_solmut.append([b, n])
	for s: Array in _solmut.duplicate():
		var b: Dictionary = s[0]
		var n: Node3D = s[1]
		if not _bears.any(func(q: Dictionary) -> bool: return is_same(q, b)):
			n.queue_free()
			_solmut.erase(s)
			continue
		var d := SILMA * F / (float(b.y) - HORIZON)
		var x := (float(b.x) - W / 2.0) * d / F
		n.position = Vector3(x, _maa(x, -d), -d)
		var pystyssa := float(b.stand) > 0.0
		n.phase = "standoff" if pystyssa else "approach"
		n._t = 0.0
		n._speed = 0.0 if pystyssa or b.vx == 0.0 else 1.7
		# Pystyssä katsoo kätkölle päin, kävellessä kulkee vinosti lähemmäs.
		var suunta := PI + 0.25 * signf(b.vx) if pystyssa else -PI / 2.0 * signf(b.vx) * 1.12
		n.rotation.y = lerp_angle(n.rotation.y, suunta, 1.0 - exp(-delta * 4.0))
		n._animate(delta)


## Kehyksen rajaama kuva talteen: vedos näytetään hetken isona ja sen jälkeen filmiliuskalla.
func _ota_talteen(pisteet: int) -> void:
	_kuva_t = 0.0
	var kuva: Image = _lava.vp.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if kuva == null or kuva.is_empty():
		_kuvat.append([null, pisteet])
		return
	var k := Vector2(kuva.get_size()) / _root.get_viewport_rect().size
	var r := Rect2i(Rect2((_aim - FRAME / 2.0) * k, FRAME * k)).intersection(Rect2i(Vector2i.ZERO, kuva.get_size()))
	_kuvat.append([ImageTexture.create_from_image(kuva.get_region(r)) if r.has_area() else null, pisteet])


# --- Piirto -------------------------------------------------------------------------------

## Paperivedos: valkoinen reunus, kuva ja pisteet.
func _vedos(k: Array, p: Vector2, z: float, kulma: float, a := 1.0) -> void:
	_root.draw_set_transform(p, kulma, Vector2(z, z))
	var r := Rect2(-FRAME / 2.0, FRAME)
	_root.draw_rect(Rect2(r.position - Vector2(6, 4), r.size + Vector2(24, 54)), Color(0, 0, 0, 0.3 * a))
	_root.draw_rect(Rect2(r.position - Vector2(12, 12), r.size + Vector2(24, 54)), Color(0.97, 0.95, 0.9, a))
	if k[0] != null:
		_root.draw_texture_rect(k[0], r, false, Color(1, 1, 1, a))
	else:
		_root.draw_rect(r, Color(0.2, 0.18, 0.16, a))
	_root.draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y + 32), "%d / 100" % k[1] if k[1] > 0 else "ei karhua",
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 26, Color(0.25, 0.2, 0.16, a))
	_root.draw_set_transform(Vector2.ZERO)


func _draw_root() -> void:
	var r := Rect2(_aim - FRAME / 2.0, FRAME)
	if not _over:
		# Etsimen ulkopuoli hieman tummempi.
		var ruutu := Rect2(-40, -40, W + 80, H + 80)
		var s := r.intersection(ruutu)
		for q: Rect2 in [Rect2(ruutu.position, Vector2(ruutu.size.x, s.position.y - ruutu.position.y)),
				Rect2(ruutu.position.x, s.end.y, ruutu.size.x, ruutu.end.y - s.end.y),
				Rect2(ruutu.position.x, s.position.y, s.position.x - ruutu.position.x, s.size.y),
				Rect2(s.end.x, s.position.y, ruutu.end.x - s.end.x, s.size.y)]:
			_root.draw_rect(q, Color(0.03, 0.02, 0.05, 0.22))
		var osuu := _bears.any(func(b: Dictionary) -> bool: return r.has_point(_keskus(b)))
		var col := Color(1.0, 0.9, 0.45, 0.95) if osuu else Color(1, 1, 1, 0.85)
		for cx in [r.position.x, r.end.x]:
			for cy in [r.position.y, r.end.y]:
				var dx := 26.0 if cx == r.position.x else -26.0
				var dy := 26.0 if cy == r.position.y else -26.0
				_root.draw_line(Vector2(cx, cy), Vector2(cx + dx, cy), col, 3.0)
				_root.draw_line(Vector2(cx, cy), Vector2(cx, cy + dy), col, 3.0)
		_root.draw_line(_aim + Vector2(-10, 0), _aim + Vector2(10, 0), col, 2.0)
		_root.draw_line(_aim + Vector2(0, -10), _aim + Vector2(0, 10), col, 2.0)
	# Filmiruudut ja tilaviesti.
	var liuska := Rect2(76, H - 76, FILM * 50 + 14, 52)
	MG.box(_root, liuska, Color(0.12, 0.1, 0.09, 0.92), 4, 0, INK, 2)
	for i in int(liuska.size.x / 13.0):
		for y: float in [liuska.position.y + 3.0, liuska.end.y - 7.0]:
			_root.draw_rect(Rect2(liuska.position.x + 5 + i * 13, y, 6, 4), Color(0.85, 0.8, 0.7, 0.75))
	for i in FILM:
		var fr := Rect2(84 + i * 50, H - 66, 45, 32)
		_root.draw_rect(fr, Color(0.55, 0.36, 0.2) if i >= _shots else Color(0.05, 0.04, 0.04))
		if i < _kuvat.size() and _kuvat[i][0] != null and (i < _kuvat.size() - 1 or _kuva_t > 1.7):
			_root.draw_texture_rect(_kuvat[i][0], fr, false)
			if _kuvat[i][1] == _best and _best > 0:
				_root.draw_rect(fr.grow(1.5), Color(1.0, 0.85, 0.35), false, 3.0)
	MG.sign(_root, Rect2(W - 330, H - 78, 230, 46), "PARAS %d" % _best, Color(0.14, 0.12, 0.1), Color(1.0, 0.9, 0.5), 28, Color(0.8, 0.7, 0.4))
	if _msg_t > 0.0 or _over:
		MG.sign(_root, Rect2(W / 2.0 - 280, 90, 560, 56), _msg, Color(0.14, 0.12, 0.1, 0.92), Color.WHITE, 26, Color(0.8, 0.7, 0.4))
	# Tuore vedos: ponnahtaa etsimestä oikeaan laitaan ja liukuu filmiliuskalle. Lopussa paras kuva isona.
	if _over and _kuva_t > 1.7 and not _kuvat.is_empty():
		var paras: Array = _kuvat[0]
		for k: Array in _kuvat:
			if k[1] > paras[1]:
				paras = k
		var e := ease(clampf((_kuva_t - 1.7) / 0.5, 0.0, 1.0), 0.3)
		_vedos(paras, Vector2(W / 2.0, lerpf(H + 260.0, 390.0, e)), 1.75, -0.04 * e)
	elif not _kuvat.is_empty() and _kuva_t < 1.7:
		var sisaan := ease(clampf(_kuva_t / 0.25, 0.0, 1.0), 0.3)
		var ulos := smoothstep(1.3, 1.7, _kuva_t)
		var i := _kuvat.size() - 1
		var p := _aim.lerp(Vector2(W - 210.0, 300.0), sisaan).lerp(Vector2(84 + i * 50 + 22, H - 50), ulos)
		_vedos(_kuvat[i], p, lerpf(lerpf(1.0, 1.15, sisaan), 0.19, ulos), 0.07 * sisaan * (1.0 - ulos))
	MG.sparks_draw(_root, _sparks)
	if _flash > 0.0:
		_root.draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, _flash * 0.5))
