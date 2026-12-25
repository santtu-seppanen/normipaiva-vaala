extends Node3D
## Salainen maalaus linnan muuriin (#76, rikos/spray.gd): pelaaja maalaa spraypullolla liidulla luonnostellun mulkun
## Kajaanin linnan etelämuuriin. Pelimaailmassa 3D:nä: oma pelaajahahmo muurin edessä (käsi IK:lla suuttimelle),
## maali piirretään kuvaan (Image), joka on decal muurin pinnassa, ja liitujälki on toinen decal. Kamera muurin
## edessä oikealla viistossa, jotta hahmo ei peitä suutinta.
## Ohjaus: suutin hiirellä tai liikenäppäimillä, suihku hiiren vasemmalla tai toimintonäppäimellä, hyppy ravistaa purkkia
## (paine palaa). Hilma torkkuu penkillä selän takana: välillä hän liikahtaa ja katsoo, ja jos silloin suhisee, jää
## kiinni. Valmis, kun liitujäljestä on maalattu riittävästi (VALMIS).
## Akselit (vanhemman avaruudessa): xax = muurin suunta (kuvan u kasvaa), out = muurista ulos, y ylös.
## finished(ok, {kattavuus, sotku, kiinni, quit, pisteet, valumat})

signal finished(ok: bool, r: Dictionary)

const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const W := 480
const H := 320
const SIZE := Vector2(2.4, 1.6)  # m
const MID_Y := 1.45  # kuvan keskikohta maasta
const VALMIS := 0.72
const SADE := 12.0  # suihkun säde (px)
const COL := Color(0.95, 0.25, 0.65)

var wall_c := Vector3.ZERO  # muurin pinnan piste maan tasolla kuvan keskikohdalla
var xax := Vector3.RIGHT
var out := Vector3.BACK
var hilma_on := true  # Hilma torkkuu penkillä (riski)
var drunk := 0.0

var _img: Image
var _tex: ImageTexture
var _decal: Decal
var _guide: PackedVector2Array = []
var _near: PackedByteArray = []  # 1 = liitujäljen lähellä (sotkun laskuun)
var _paint: PackedFloat32Array = []  # maalin määrä pikselissä (valumat)
var _cam: Camera3D
var _prev_cam: Camera3D
var _me: Node3D
var _can: Node3D
var _ring: MeshInstance3D
var _spray: CPUParticles3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _noz := Vector2(W * 0.5, H * 0.45)
var _paine := 1.0
var _t := 0.0
var _sfx := 0.0
var _hilma := "nukkuu"  # nukkuu, liikahtaa, katsoo
var _ht := 6.0
var _dirty := false
var _tex_t := 0.0
var _pts: PackedInt32Array = []  # maalatut kohdat x, y (tallennukseen)
var _drips: PackedInt32Array = []  # valumat x, y, pituus
var _last := Vector2(-99, -99)
var _say := ""
var _say_t := 0.0
var _phase := "maalaa"  # maalaa, loppu
var _pt := 0.0
var _ok := false
var _kiinni := false
var _mouse_on := false
var _rng := RandomNumberGenerator.new()
var test_spraying := false  # testi: suihku päällä ilman syötettä


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_rng.seed = 71
	_img = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_img.fill(Color(0, 0, 0, 0))
	_paint.resize(W * H)
	_tex = ImageTexture.create_from_image(_img)
	_decal = _make_decal(_tex, 0.02)
	_build_guide()
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.far = 2000.0
	add_child(_cam)
	_cam.current = true
	_place_cam(0.0)
	_me = Looks.make(self, Looks.player())
	Looks.add_cap(_me)  # sama päähine kuin ulkona (V-756)
	_me.play.call_deferred("Idle", 0.0)
	_can = Node3D.new()
	MG_can(_can)
	_me.attach("hand_r", _can, Vector3(0, -0.05, 0.03))
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.035
	tm.outer_radius = 0.045
	_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1, 1, 1, 0.7)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = rm
	add_child(_ring)
	_spray = CPUParticles3D.new()
	_spray.amount = 50
	_spray.lifetime = 0.25
	_spray.spread = 9.0
	_spray.initial_velocity_min = 2.0
	_spray.initial_velocity_max = 3.0
	_spray.gravity = Vector3.ZERO
	_spray.scale_amount_min = 0.02
	_spray.scale_amount_max = 0.05
	var pm := SphereMesh.new()
	pm.radius = 0.5
	pm.height = 1.0
	_spray.mesh = pm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(COL.r, COL.g, COL.b, 0.5)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_spray.material_override = sm
	_spray.emitting = false
	add_child(_spray)
	_ht = _rng.randf_range(5.0, 8.0)
	_build_hud()
	_say_line("Liidulla luonnos valmiina. %s Nyt tai ei koskaan." % ("Hilma kuorsaa penkillä." if hilma_on else "Penkki on tyhjä."), 3.5)
	_update_me()


## Spraypurkki (sama malli kuin rikos/spray.gd _purkki).
static func MG_can(n: Node3D) -> void:
	var B := preload("res://scripts/build.gd")
	B.mesh(n, B.cyl(0.032, 0.032, 0.17, 12), Vector3.ZERO, Color(0.85, 0.86, 0.88))
	B.mesh(n, B.cyl(0.033, 0.033, 0.09, 12), Vector3(0, -0.01, 0), COL)
	B.mesh(n, B.cyl(0.02, 0.031, 0.03, 12), Vector3(0, 0.1, 0), Color(0.88, 0.88, 0.9))
	B.mesh(n, B.cyl(0.009, 0.009, 0.02, 8), Vector3(0, 0.124, 0), Color(0.1, 0.1, 0.1))


func _make_decal(tex: Texture2D, lift: float) -> Decal:
	var d := Decal.new()
	var yax := out
	d.basis = Basis(xax, yax, xax.cross(yax))
	d.position = wall_c + Vector3(0, MID_Y + lift, 0)
	d.size = Vector3(SIZE.x, 0.9, SIZE.y)
	d.texture_albedo = tex
	add_child(d)
	return d


## Decal ei näe ImageTexturen päivitystä (decal-atlas): uusi tekstuuri n. 12 kertaa sekunnissa.
func _refresh() -> void:
	_tex = ImageTexture.create_from_image(_img)
	_decal.texture_albedo = _tex
	_dirty = false
	_tex_t = 0.08


## Kuvan piste (px) muurin pinnalle (vanhemman avaruus).
func px_to_wall(p: Vector2) -> Vector3:
	var u := p.x / W - 0.5
	var v := p.y / H - 0.5
	return wall_c + xax * (u * SIZE.x) + Vector3.UP * (MID_Y - v * SIZE.y)


func wall_to_px(w: Vector3) -> Vector2:
	var d := w - wall_c
	return Vector2((d.dot(xax) / SIZE.x + 0.5) * W, (0.5 - (d.y - MID_Y) / SIZE.y) * H)


## Liitujälki (px): pallit, varsi, terska, viilto ja kolme roisketta. Sama muoto testissä ja kattavuudessa.
static func guide_paths() -> Array:
	var paths: Array = []
	for cx: float in [196.0, 284.0]:
		var c: PackedVector2Array = []
		for i in 37:
			var a := deg_to_rad(-60.0 + i * 300.0 / 36.0) * (1.0 if cx < 240.0 else -1.0) + (0.0 if cx < 240.0 else PI)
			c.append(Vector2(cx, 250) + Vector2(cos(a), sin(a)) * 46.0)
		paths.append(c)
	paths.append(PackedVector2Array([Vector2(208, 214), Vector2(206, 150), Vector2(208, 96)]))
	paths.append(PackedVector2Array([Vector2(272, 214), Vector2(274, 150), Vector2(272, 96)]))
	var head: PackedVector2Array = []
	for i in 25:
		var a := PI + i * PI / 24.0
		head.append(Vector2(240, 96) + Vector2(cos(a) * 44.0, sin(a) * 46.0))
	paths.append(head)
	paths.append(PackedVector2Array([Vector2(240, 52), Vector2(240, 66)]))
	paths.append(PackedVector2Array([Vector2(240, 40), Vector2(240, 18)]))
	paths.append(PackedVector2Array([Vector2(220, 44), Vector2(204, 24)]))
	paths.append(PackedVector2Array([Vector2(260, 44), Vector2(276, 24)]))
	return paths


func _build_guide() -> void:
	var chalk := Image.create(W, H, false, Image.FORMAT_RGBA8)
	chalk.fill(Color(0, 0, 0, 0))
	_near.resize(W * H)
	for path: PackedVector2Array in guide_paths():
		for i in path.size() - 1:
			var a := path[i]
			var b := path[i + 1]
			var n := maxi(1, int(a.distance_to(b) / 2.0))
			for s in n + 1:
				var p := a.lerp(b, float(s) / n)
				if s % 3 == 0:
					_guide.append(p)
				# liitu: katkonainen, rosoinen viiva
				if (s / 4) % 3 != 2:
					for dy in range(-2, 3):
						for dx in range(-2, 3):
							var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
							if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and absi(dx) + absi(dy) < 4 and (dx * 3 + dy * 5 + s) % 4 != 0:
								chalk.set_pixelv(q, Color(0.97, 0.97, 0.93, 0.95))
				for dy in range(-22, 23, 2):
					for dx in range(-22, 23, 2):
						var q := Vector2i(int(p.x) + dx, int(p.y) + dy)
						if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H:
							for yy in 2:
								for xx in 2:
									if q.x + xx < W and q.y + yy < H:
										_near[(q.y + yy) * W + q.x + xx] = 1
	_make_decal(ImageTexture.create_from_image(chalk), 0.0)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_c.draw.connect(_draw_hud)
	_hud_c.gui_input.connect(_gui)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _gui(e: InputEvent) -> void:
	if e is InputEventMouseMotion and _phase == "maalaa":
		var from := _cam.project_ray_origin(e.position)
		var dir := _cam.project_ray_normal(e.position)
		var pl := Plane(out, wall_c)  # pelisolmu on vanhemman origossa ilman kiertoa
		var hit: Variant = pl.intersects_ray(to_local(from), (global_basis.inverse() * dir).normalized())
		if hit != null:
			_noz = wall_to_px(hit as Vector3).clamp(Vector2(4, 4), Vector2(W - 4, H - 4))
			_mouse_on = true
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_mouse_on = true


func _say_line(t: String, secs := 2.5) -> void:
	_say = t
	_say_t = secs


func _place_cam(k: float) -> void:
	# Maalatessa muurin edessä oikealla viistossa; lopussa kauempana koko kuva ja pelaaja.
	var c := wall_c + Vector3(0, MID_Y, 0)
	var dist := lerpf(2.35, 4.6, k)
	var pos := c + out * dist + xax * lerpf(1.15, 0.9, k) + Vector3(0, lerpf(0.05, 0.25, k), 0)
	_cam.look_at_from_position(to_global(pos), to_global(c + xax * 0.1), Vector3.UP)  # globaalit (Kajaanin solmu on siirretty)


func spraying() -> bool:
	if _phase != "maalaa":
		return false
	return test_spraying or Input.is_action_pressed("interact") or (_mouse_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_say_t -= delta
	if _phase == "loppu":
		_place_cam(minf(1.0, _pt / 2.0))
		_ring.visible = false
		# Taiteilija astuu sivuun ihailemaan (kiinni jäädessä jähmettyy paikalleen).
		if not _kiinni:
			_me.clear_ik()
			var side := wall_c - xax * (SIZE.x * 0.5 + 0.5) + out * 1.0
			_me.position = _me.position.lerp(side, minf(1.0, delta * 2.5))
			_me.rotation.y = atan2(out.x + xax.x * 0.8, out.z + xax.z * 0.8)
			if _me.get_meta("anim", "") != "Idle":
				_me.set_meta("anim", "Idle")
				_me.play("Idle", 0.2)
		_spray.emitting = false
		if _pt > 3.5:
			_end(false)
		_keys.set_text("")
		_hud_c.queue_redraw()
		return
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end(true)
		return
	var mv := Vector2(Input.get_axis("left", "right"), -Input.get_axis("back", "forward"))
	if mv != Vector2.ZERO:
		_noz += mv * delta * 150.0
	_noz += Vector2(sin(_t * 2.1), cos(_t * 1.7)) * drunk * delta * 40.0
	_noz = _noz.clamp(Vector2(4, 4), Vector2(W - 4, H - 4))
	if Input.is_action_just_pressed("jump"):
		_paine = minf(1.0, _paine + 0.35)
		Sfx.play("rattle", -4.0, randf_range(0.9, 1.1))
		_me.play("Interact", 0.1)
	var on := spraying() and _paine > 0.05
	if on:
		_paine = maxf(0.0, _paine - delta * 0.09)
		_stamp(_noz, delta)
		_sfx -= delta
		if _sfx <= 0.0:
			_sfx = 1.3  # suihkaus kestää noin 2 s: päällekkäin yhtenäinen suhina
			Sfx.play("spray", -6.0 if _paine > 0.25 else -12.0)
	_spray.emitting = on
	_hilma_tick(delta, on)
	_tex_t -= delta
	if _dirty and _tex_t <= 0.0:
		_refresh()
	_update_me()
	var cov := coverage()
	if cov >= VALMIS and _phase == "maalaa":
		_ok = true
		_phase = "loppu"
		_pt = 0.0
		Sfx.palaute("onnistuminen")
		_say_line("Valmis. Kajaanin linnan muurissa on nyt mulkku. Legendaarinen hetki.", 4.0)
	_keys.set_text("%s [Hiiri] suutin   %s [Hiiri] suihkuta   %s ravista   %s lopeta" % [Settings.cap("forward") + Settings.pair("left", "right"),
		Settings.cap("interact"), Settings.cap("jump"), Settings.cap("mount")])
	_hud_c.queue_redraw()


func _hilma_tick(delta: float, on: bool) -> void:
	if not hilma_on:
		return
	_ht -= delta
	match _hilma:
		"nukkuu":
			if _ht <= 0.0:
				_hilma = "liikahtaa"
				_ht = 1.4
				Sfx.play("groan", -10.0, 1.3)
		"liikahtaa":
			if _ht <= 0.0:
				_hilma = "katsoo"
				_ht = 1.8
		"katsoo":
			if on:
				_kiinni = true
				_phase = "loppu"
				_pt = 0.0
				_ok = false
				Sfx.palaute("havio")
				_say_line("Hilma: \"HEI! Mitä sie siellä teet?! Minä luulin, että sie olit kunnon nuori!\"", 4.0)
				return
			if _ht <= 0.0:
				_hilma = "nukkuu"
				_ht = _rng.randf_range(4.5, 8.0)


## Suihkutus: pehmeä täplä ja roiskepisteet, paine ohentaa; samassa kohdassa liikaa maalia = valuma.
func _stamp(p: Vector2, delta: float) -> void:
	var r := SADE * (0.6 + 0.5 * minf(1.0, _paine * 2.0))
	if p.distance_to(_last) >= 2.5:
		_pts.append(int(p.x))
		_pts.append(int(p.y))
		_last = p
	paint_dot(_img, _paint, p, r, delta * 9.0, _rng)
	var idx := int(p.y) * W + int(p.x)
	if _paint[idx] > 3.2 and _rng.randf() < delta * 2.5:
		var l := _rng.randi_range(10, 34)
		_drips.append(int(p.x))
		_drips.append(int(p.y))
		_drips.append(l)
		drip(_img, p, l)
		_paint[idx] = 1.0
	_dirty = true


static func paint_dot(img: Image, amount: PackedFloat32Array, p: Vector2, r: float, a: float, rng: RandomNumberGenerator) -> void:
	var ri := int(ceil(r))
	for dy in range(-ri, ri + 1):
		for dx in range(-ri, ri + 1):
			var d := sqrt(float(dx * dx + dy * dy)) / r
			if d > 1.0:
				continue
			var x := int(p.x) + dx
			var y := int(p.y) + dy
			if x < 0 or y < 0 or x >= W or y >= H:
				continue
			var add := a * (1.0 - d * d)
			var i := y * W + x
			amount[i] += add
			var c := img.get_pixel(x, y)
			var na := minf(1.0, c.a + add)
			img.set_pixel(x, y, Color(COL.r, COL.g, COL.b, na))
	for k in 3:  # roiskepisteet suihkun reunalla
		var q := p + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(r, r * 1.9)
		if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H:
			img.set_pixel(int(q.x), int(q.y), Color(COL.r, COL.g, COL.b, 0.9))


static func drip(img: Image, p: Vector2, l: int) -> void:
	for k in l:
		var y := int(p.y) + 3 + k
		if y >= H:
			break
		var w := 2 if k < l - 3 else 1
		for dx in range(-w + 1, w):
			var x := int(p.x) + dx
			if x >= 0 and x < W:
				img.set_pixel(x, y, Color(COL.r * 0.9, COL.g * 0.9, COL.b * 0.9, 1.0))
	if int(p.y) + l + 3 < H:
		img.set_pixel(int(p.x), int(p.y) + l + 3, COL.darkened(0.15))


## Tallennetusta piirroksesta kuva (pysyvä tägi muurissa).
static func render(pts: PackedInt32Array, drips: PackedInt32Array) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var amount: PackedFloat32Array = []
	amount.resize(W * H)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(0, pts.size() - 1, 2):
		paint_dot(img, amount, Vector2(pts[i], pts[i + 1]), SADE, 1.0, rng)
	for i in range(0, drips.size() - 2, 3):
		drip(img, Vector2(drips[i], drips[i + 1]), drips[i + 2])
	return img


func coverage() -> float:
	if _guide.is_empty():
		return 0.0
	var n := 0
	for p in _guide:
		if _img.get_pixel(int(p.x), int(p.y)).a > 0.45:
			n += 1
	return float(n) / _guide.size()


func mess() -> float:
	var bad := 0
	var all := 0
	for y in range(0, H, 3):
		for x in range(0, W, 3):
			if _img.get_pixel(x, y).a > 0.3:
				all += 1
				if _near[y * W + x] == 0:
					bad += 1
	return float(bad) / maxf(1.0, all)


## Pelaaja muurin edessä suuttimen vasemmalla puolella, käsi IK:lla suuttimelle; rengas ja suihku suuttimen kohdalla.
func _update_me() -> void:
	var tgt := px_to_wall(_noz)
	var body := wall_c + xax * (tgt - wall_c).dot(xax) - xax * 0.32 + out * 0.62
	body.y = wall_c.y
	_me.position = _me.position.lerp(body, 0.15) if _t > 0.1 else body
	_me.rotation.y = atan2(out.x, out.z)  # kasvot muuriin (−Z = −out)
	var hand := tgt + out * 0.2 + Vector3(0, -0.05, 0)
	var inv := _me.transform.affine_inverse()
	var sh := _me.position + Vector3(0, 1.4, 0)
	var pole := sh + xax * 0.5 + out * 0.2 + Vector3(0, -0.4, 0)
	_me.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * hand, inv * pole)
	_ring.position = tgt + out * 0.015
	_ring.basis = Basis(xax, out, xax.cross(out))
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.75) if _phase == "maalaa" else Color(1, 1, 1, 0)
	_spray.position = _can.global_position - global_position + Vector3(0, 0.1, 0)
	var d := (tgt - _spray.position).normalized()
	if d.length() > 0.5:
		_spray.basis = Basis.looking_at(d, Vector3.UP)
		_spray.direction = Vector3(0, 0, -1)


func _end(quit: bool) -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(_ok and not quit, {"kattavuus": coverage(), "sotku": mess(), "kiinni": _kiinni, "quit": quit and not _kiinni,
		"pisteet": _pts, "valumat": _drips})
	queue_free()


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	MG.box(ci, Rect2(20, 14, 360, 96), Color(0.08, 0.07, 0.06, 0.8), 8)
	ci.draw_string(f, Vector2(34, 40), "SALAINEN TAIDETEOS", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.97, 0.9))
	var cov := coverage()
	ci.draw_string(f, Vector2(34, 66), "Valmis", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.88, 0.8))
	ci.draw_rect(Rect2(110, 54, 250, 14), Color(0.2, 0.2, 0.2))
	ci.draw_rect(Rect2(110, 54, 250 * minf(1.0, cov / VALMIS), 14), COL)
	ci.draw_string(f, Vector2(34, 92), "Paine", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.88, 0.8))
	ci.draw_rect(Rect2(110, 80, 250, 14), Color(0.2, 0.2, 0.2))
	ci.draw_rect(Rect2(110, 80, 250 * _paine, 14), Color(0.4, 0.75, 0.95) if _paine > 0.25 else Color(0.9, 0.35, 0.2))
	if hilma_on:
		var txt := {"nukkuu": "Hilma: Zzz...", "liikahtaa": "Hilma liikahtaa!", "katsoo": "HILMA KATSOO! Älä suihkuta!"}[_hilma] as String
		var col := {"nukkuu": Color(0.3, 0.6, 0.35), "liikahtaa": Color(0.85, 0.65, 0.15), "katsoo": Color(0.85, 0.2, 0.15)}[_hilma] as Color
		var w := 340.0
		MG.box(ci, Rect2(s.x - w - 20, 14, w, 44), Color(0.08, 0.07, 0.06, 0.8), 8)
		ci.draw_circle(Vector2(s.x - w + 2, 36), 9, col)
		ci.draw_string(f, Vector2(s.x - w + 20, 43), txt, HORIZONTAL_ALIGNMENT_LEFT, w - 40, 18, Color(1, 0.97, 0.9))
	if _say_t > 0:
		var w := 640.0
		MG.box(ci, Rect2((s.x - w) / 2.0, 124, w, 52), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2((s.x - w) / 2.0 + 12, 157), _say, HORIZONTAL_ALIGNMENT_CENTER, w - 24, 18, Color(0.2, 0.14, 0.08))


# --- testiapu ---------------------------------------------------------------------------------------------------

## Testi: kuljetetaan suutin liitujälkeä pitkin (suihku päällä) annetun osuuden verran.
func test_trace(frac: float) -> void:
	test_spraying = true
	_hilma = "nukkuu"
	_ht = 999.0
	var n := int(_guide.size() * frac)
	for i in n:
		_noz = _guide[i]
		_paine = 1.0
		_stamp(_noz, 0.12)
		if i % 6 == 0:
			_refresh()
			_update_me()
			await get_tree().process_frame
	test_spraying = false
	_refresh()


func test_hilma_katsoo() -> void:
	_hilma = "katsoo"
	_ht = 5.0
