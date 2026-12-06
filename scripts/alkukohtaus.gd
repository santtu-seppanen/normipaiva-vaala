extends RefCounted
## Alun välianimaatio (tarina: docs/tarinarunko.md): miksi sankari on Paapelissa. 3D-kohtaukset pelin hahmoilla ja
## lavasteilla cutscene.gd:n kameralla ja tekstityksellä:
##   1. Kajaani yöllä: kerrostalo, yhdessä ikkunassa näytön sininen hehku.
##   2. Huone: sankari istuu koneella, putkinäytöllä alkuperäinen Normipäivä (vaimon karikatyyri kaulin kädessä).
##   3. Vaimo tulee ovelle ja näkee pelin: "Onko tuo... MINÄ?"
##   4. Rappukäytävä: kassi lentää ovesta, ovi paukahtaa kiinni.
##   5. Puhelinkoppi sateessa: Santtu vastaa.
##   6. Taksi (cutscene.gd _build_taxi_road, Vehicles.taxi), sankari etupenkillä.
##   7. Paapelin piha (oikea mökki): kassi maassa, Santtu kannolla kahvikupin kanssa, nimiruutu.
## Peli näyttää tästä tallennetun videon latauksen aikana (alkuvideo.gd, assets/video/alkuvideo.ogv). Tallennus:
## tools/testit/aja.sh --video scene alkuvideo, sitten tools/alkuvideo.sh (ks. docs/kehitys.md).
## Ilman videotallennusta (--scene=alkuvideo) kohtaus tallentaa tarkistuskuvat (kuva(nimi)).

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Pose := preload("res://scripts/pose.gd")
const Mokki := preload("res://scripts/mokki.gd")

const STAGE := Vector3(-9000, 0, 3400)  # lavasteet kartan ulkopuolella (juna -9000, -3400; taksitie 0, -3400)
## Vaimo: punaruskeat kiharat olkapäille, vaaleanpunainen aamutakki (paita ja housut samaa).
const WIFE := {
	"model": "female", "shirt": Color(0.93, 0.6, 0.7), "pants": Color(0.93, 0.6, 0.7), "shoes": Color(0.95, 0.85, 0.88),
	"hair": "Hair_Long", "hair_color": Color(0.5, 0.18, 0.08), "curls": true, "height": 1.66, "skin": Color(1.0, 0.88, 0.8),
	"curves": 0.6, "bust": 1.6, "shine": 0.4,
}
const SUB_COLOR := Color(1, 0.97, 0.9)

var cs: Node  # cutscene.gd
var game: Node  # main.gd
var shot_dir := ""  # tarkistuskuvat (tyhjä = ei kuvia)
var _stage: Node3D
var _screen_vp: SubViewport
var _shake := 0.0


func _cam_at(pos: Vector3, look: Vector3) -> void:
	var sh := Vector3(sin(cs._now_ms() * 0.061), cos(cs._now_ms() * 0.047), 0) * 0.05 * _shake
	cs._cam.global_position = pos + sh
	cs._cam.look_at(look + sh, Vector3.UP)


## Kamera liukuu a -> b (paikka ja katse) sec sekuntia; step(u) kutsutaan joka ruutu (u 0..1).
func _move(pos_a: Vector3, look_a: Vector3, pos_b: Vector3, look_b: Vector3, sec: float, step := Callable()) -> void:
	var t0: float = cs._now_ms()
	while true:
		var u := clampf((cs._now_ms() - t0) / (sec * 1000.0), 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		_shake = maxf(_shake - cs.get_process_delta_time() * 2.5, 0.0)
		_cam_at(pos_a.lerp(pos_b, e), look_a.lerp(look_b, e))
		if step.is_valid():
			step.call(u)
		if u >= 1.0:
			break
		await cs.get_tree().process_frame


func kuva(nimi: String) -> void:
	if shot_dir == "":
		return
	await RenderingServer.frame_post_draw
	cs.get_viewport().get_texture().get_image().save_png(shot_dir + "/alku_" + nimi + ".png")
	print("ALKUKOHTAUS kuva " + nimi)


func _clear_stage() -> void:
	if is_instance_valid(_stage):
		_stage.queue_free()
	_stage = Node3D.new()
	cs._props.add_child(_stage)


func _light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = true
	parent.add_child(l)
	return l


func _rain(parent: Node3D, center: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 900
	p.lifetime = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.2, 9)
	p.position = center + Vector3(0, 7, 0)
	p.direction = Vector3(0.1, -1, 0)
	p.spread = 3.0
	p.gravity = Vector3(0, -9.0, 0)
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 9.0
	var m := BoxMesh.new()
	m.size = Vector3(0.012, 0.35, 0.012)
	var mat := B.unshaded(Color(0.75, 0.82, 0.95, 0.35))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.preprocess = 1.0
	parent.add_child(p)
	return p


## Koko alkukohtaus. done kutsutaan lopuksi (mustassa).
func run(done: Callable) -> void:
	cs._begin()
	for n in cs.hide_nodes:
		if is_instance_valid(n):
			n.visible = false
	await cs._fade_to(1.0, 0.01)
	cs._cam.current = true
	cs._sub.add_theme_color_override("font_color", SUB_COLOR)
	await _kaupunki()
	await _kone()
	await _vaimo()
	await _rappu()
	await _koppi()
	await _taksi()
	await _piha()
	if is_instance_valid(_stage):
		_stage.queue_free()
	if is_instance_valid(_screen_vp):
		_screen_vp.queue_free()
	await cs._end(done)
	cs._title.add_theme_font_size_override("font_size", 150)


# --- 1. Kajaani yöllä --------------------------------------------------------------------------------------

func _kaupunki() -> void:
	_clear_stage()
	var r := _stage
	r.global_position = STAGE
	B.box(r, Vector3(120, 0.1, 120), Vector3(0, -0.05, 0), Color(0.1, 0.1, 0.11), false)  # asfaltti
	B.box(r, Vector3(120, 0.12, 3), Vector3(0, 0.06, 2.5), Color(0.35, 0.35, 0.36), false)  # jalkakäytävä
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var glow_mat := B.unshaded(Color(0.4, 0.6, 1.0))
	# Kolme elementtikerrostaloa: viisi kerrosta, ikkunarivit (osa valaistu), elementtisaumat.
	for bi in 3:
		var bx := -34.0 + bi * 34.0
		var bz := -12.0 - (bi % 2) * 6.0
		B.box(r, Vector3(30, 15, 12), Vector3(bx, 7.5, bz), Color(0.42, 0.41, 0.43), false)
		B.box(r, Vector3(30.4, 0.4, 12.4), Vector3(bx, 15.2, bz), Color(0.2, 0.2, 0.22), false)
		for fl in 5:
			B.box(r, Vector3(30.02, 0.06, 0.02), Vector3(bx, 2.9 + fl * 2.9, bz + 6.01), Color(0.3, 0.3, 0.32), false)
			for wi in 9:
				var wx := bx - 13.0 + wi * 3.25
				var wy := 1.6 + fl * 2.9
				var lit := rng.randf() < 0.4
				var w := B.mesh(r, B.boxm(Vector3(1.4, 1.3, 0.06)), Vector3(wx, wy, bz + 6.02), Color.BLACK)
				w.material_override = B.unshaded(Color(0.95, 0.78, 0.45) if lit else Color(0.05, 0.06, 0.09))
				if bi == 1 and fl == 2 and wi == 5:
					w.material_override = glow_mat
				B.mesh(r, B.boxm(Vector3(0.06, 1.3, 0.07)), Vector3(wx, wy, bz + 6.03), Color(0.85, 0.85, 0.82))
	var target := Vector3(0 - 13.0 + 5 * 3.25, 1.6 + 2 * 2.9, -12.0 + 6.0)
	_light(r, target + Vector3(0, 0, 1.0), Color(0.4, 0.6, 1.0), 2.0, 5.0)
	# Katulamppu
	B.box(r, Vector3(0.14, 6.0, 0.14), Vector3(-6, 3.0, 4.0), Color(0.25, 0.25, 0.27), false)
	B.box(r, Vector3(1.0, 0.1, 0.1), Vector3(-5.5, 6.0, 4.0), Color(0.25, 0.25, 0.27), false)
	var lamp := B.mesh(r, B.boxm(Vector3(0.5, 0.12, 0.3)), Vector3(-5.1, 5.92, 4.0), Color.WHITE)
	lamp.material_override = B.unshaded(Color(1.0, 0.85, 0.55))
	_light(r, Vector3(-5.1, 5.6, 4.0), Color(1.0, 0.75, 0.4), 3.0, 14.0)
	var plate := B.sign_plate(r, "KOIVUKATU 7", Color(0.1, 0.2, 0.5), Color.WHITE, 0.45)
	plate.position = Vector3(-34.0 + 15.2, 3.5, -12.0 + 6.1)
	_rain(r, STAGE + Vector3(0, 0, 6))
	cs._title.add_theme_font_size_override("font_size", 70)
	cs._title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	var p0 := STAGE + Vector3(-4, 1.7, 16)
	var p1 := STAGE + Vector3(target.x - 1.0, target.y - 0.6, 4.0)
	var st := {"fl": 0.0}  # lambdat kaappaavat paikalliset arvoina: tila sanakirjaan
	cs._fade_to(0.0, 1.0)
	cs._title.text = "KAJAANI"
	cs._sub.text = "Kesä 1996. Kerrostalon kolmas kerros."
	await _move(p0, STAGE + target, p1, STAGE + target, 5.5, func(u: float) -> void:
		st.fl += cs.get_process_delta_time()
		glow_mat.albedo_color = Color(0.35, 0.55, 1.0).lerp(Color(0.6, 0.8, 1.0), 0.5 + 0.5 * sin(float(st.fl) * 13.0))
		if u > 0.4:
			cs._title.text = ""
		if u > 0.5 and u < 0.52:
			kuva("1_kaupunki"))
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 2. Huone ja peli ---------------------------------------------------------------------------------------

var _hero: Node3D
var _room: Node3D
const ROOM := Vector3(40, 0, 0)  # STAGE:n sisällä
const SEAT := Vector3(0, 0.48, -0.55)  # tuolin istuinpinta (huoneen koordinaatit), kasvot -Z
const CRT_Z := -1.38


func _build_room() -> void:
	_clear_stage()
	_stage.global_position = STAGE + ROOM
	var r := _stage
	_room = r
	var paper := Color(0.62, 0.5, 0.36)
	B.box(r, Vector3(4.4, 0.05, 4.6), Vector3(0, -0.025, -0.2), Color(0.5, 0.36, 0.22), false)  # lattia
	B.box(r, Vector3(4.4, 0.05, 4.6), Vector3(0, 2.6, -0.2), Color(0.9, 0.88, 0.84), false)  # katto
	B.box(r, Vector3(4.4, 2.6, 0.1), Vector3(0, 1.3, -2.25), paper, false)  # takaseinä
	B.box(r, Vector3(0.1, 2.6, 4.6), Vector3(-2.2, 1.3, -0.2), paper, false)
	B.box(r, Vector3(4.4, 2.6, 0.1), Vector3(0, 1.3, 2.1), paper, false)  # kameran puoli
	# Oikea seinä ja oviaukko (z -0.1..0.8)
	B.box(r, Vector3(0.1, 2.6, 2.05), Vector3(2.2, 1.3, -1.225), paper, false)
	B.box(r, Vector3(0.1, 2.6, 1.3), Vector3(2.2, 1.3, 1.45), paper, false)
	B.box(r, Vector3(0.1, 0.55, 0.9), Vector3(2.2, 2.325, 0.35), paper, false)
	B.box(r, Vector3(1.2, 2.6, 2.0), Vector3(2.85, 1.3, 0.35), Color(0.18, 0.15, 0.13), false)  # eteinen pimeänä
	# Tapetin kuvio: pyöreät läiskät seinissä
	for x in range(-4, 5):
		for y in range(1, 6):
			B.mesh(r, B.cyl(0.09, 0.09, 0.01, 12), Vector3(x * 0.48, y * 0.45, -2.195), paper.darkened(0.12), Vector3(90, 0, 0))
	# Ikkuna vasemmalla seinällä (yö), verho
	var win := B.mesh(r, B.boxm(Vector3(0.02, 1.1, 1.0)), Vector3(-2.14, 1.5, -1.2), Color.BLACK)
	win.material_override = B.unshaded(Color(0.05, 0.07, 0.14))
	B.box(r, Vector3(0.05, 1.6, 0.4), Vector3(-2.1, 1.5, -0.55), Color(0.55, 0.28, 0.2), false)
	# Pöytä
	var wood := Color(0.42, 0.28, 0.16)
	B.box(r, Vector3(1.5, 0.04, 0.75), Vector3(0, 0.74, -1.45), wood, false)
	for lx in [-0.7, 0.7]:
		for lz in [-1.75, -1.15]:
			B.box(r, Vector3(0.05, 0.72, 0.05), Vector3(lx, 0.36, lz), wood.darkened(0.3), false)
	# Putkinäyttö: kotelo, pullistuma ja ruutu, jossa SubViewportin peli
	var beige := Color(0.86, 0.83, 0.74)
	B.mesh(r, B.boxm(Vector3(0.46, 0.4, 0.38)), Vector3(0, 0.98, CRT_Z - 0.19), beige)
	B.mesh(r, B.boxm(Vector3(0.3, 0.26, 0.24)), Vector3(0, 0.98, CRT_Z - 0.46), beige.darkened(0.08))
	B.mesh(r, B.boxm(Vector3(0.44, 0.1, 0.3)), Vector3(0, 0.79, CRT_Z - 0.2), beige.darkened(0.05))  # keskusyksikkö jalkana
	_screen_vp = SubViewport.new()
	_screen_vp.size = Vector2i(320, 240)
	_screen_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var draw := PeliRuutu.new()
	draw.size = Vector2(320, 240)
	_screen_vp.add_child(draw)
	cs.add_child(_screen_vp)
	var scr := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.36, 0.27)
	scr.mesh = q
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = _screen_vp.get_texture()
	scr.material_override = sm
	scr.position = Vector3(0, 0.99, CRT_Z + 0.002)
	r.add_child(scr)
	B.mesh(r, B.boxm(Vector3(0.012, 0.012, 0.005)), Vector3(0.18, 0.82, CRT_Z + 0.002), Color(0.2, 0.9, 0.2))
	B.mesh(r, B.boxm(Vector3(0.46, 0.03, 0.16)), Vector3(0, 0.775, -1.05), beige)  # näppäimistö
	for k in 3:
		_can(r, Vector3(0.45 + k * 0.09, 0.76, -1.35 - (k % 2) * 0.1), k == 2)
	B.mesh(r, B.cyl(0.07, 0.06, 0.03, 14), Vector3(-0.5, 0.775, -1.3), Color(0.6, 0.6, 0.62))  # tuhkakuppi
	for k in 3:
		B.mesh(r, B.boxm(Vector3(0.09, 0.004, 0.09)), Vector3(-0.42 + k * 0.03, 0.765 + k * 0.004, -1.6), [Color(0.1, 0.1, 0.12),
			Color(0.2, 0.3, 0.6), Color(0.6, 0.15, 0.15)][k], Vector3(0, k * 12, 0))  # levykkeet
	# Tuoli: istuin ja selkänoja (selkänoja tuolin takana +Z)
	B.box(r, Vector3(0.44, 0.05, 0.44), SEAT - Vector3(0, 0.025, 0), Color(0.25, 0.25, 0.3), false)
	B.box(r, Vector3(0.44, 0.45, 0.04), SEAT + Vector3(0, 0.3, 0.22), Color(0.25, 0.25, 0.3), false)
	B.box(r, Vector3(0.05, 0.46, 0.05), Vector3(0, 0.23, SEAT.z), Color(0.15, 0.15, 0.17), false)
	# Valot: näytön sininen hehku ja himmeä yövalo
	_light(r, Vector3(0, 1.0, CRT_Z + 0.4), Color(0.45, 0.6, 1.0), 1.4, 3.0)
	_light(r, Vector3(1.4, 2.3, 0.8), Color(1.0, 0.8, 0.55), 0.35, 6.0)
	# Sankari tuolilla
	_hero = Looks.make(r, Looks.player())
	Looks.add_cap(_hero)
	_hero.play("Sitting_Idle", 0.0)
	Pose.seat(_hero, Vector3(0, 0, -1), SEAT)
	Pose.feet_to_floor(_hero, 0.0, Vector3(0, 0, -1))


func _can(r: Node3D, p: Vector3, tipped: bool) -> void:
	var c := B.mesh(r, B.cyl(0.033, 0.033, 0.12, 12), p + Vector3(0, 0.06 if not tipped else 0.033, 0), Color(0.95, 0.78, 0.25),
		Vector3(0, 0, 90) if tipped else Vector3.ZERO)
	B.mesh(c, B.cyl(0.034, 0.034, 0.04, 12), Vector3.ZERO, Color(0.15, 0.2, 0.5))


func _kone() -> void:
	_build_room()
	var R := STAGE + ROOM
	var scr := R + Vector3(0, 0.99, CRT_Z)
	cs._fade_to(0.0, 0.5)
	cs._sub.text = "Teit pelin. Sen nimi oli Normipäivä."
	await _move(R + Vector3(0.55, 1.45, 0.35), scr, R + Vector3(0.22, 1.2, -0.45), scr, 4.0, func(u: float) -> void:
		if u > 0.45 and u < 0.47:
			kuva("2_kone"))
	cs._sub.text = "Kaverit nauroivat. Siinä oli vähän vaimoakin."
	await _move(R + Vector3(0.22, 1.2, -0.45), scr, R + Vector3(0.08, 1.05, -0.85), scr, 3.5, func(u: float) -> void:
		if u > 0.6 and u < 0.62:
			kuva("2_ruutu"))
	await cs._fade_to(1.0, 0.35)


# --- 3. Vaimo ovella --------------------------------------------------------------------------------------

func _vaimo() -> void:
	var R := STAGE + ROOM
	var wife := Looks.make(_room, WIFE)
	wife.position = Vector3(2.7, 0, 0.35)
	wife.rotation.y = B.yaw_to(Vector3(-1, 0, 0))
	wife.play("Walk", 0.0)
	var stop := Vector3(1.05, 0, -0.1)
	var ceiling := _light(_room, Vector3(0, 2.45, -0.4), Color(1.0, 0.92, 0.75), 0.0, 7.0)  # vaimo sytyttää valon
	var bub := B.bubble(_room, Vector3(1.05, 1.95, -0.1), Color.WHITE, 1.0, false)
	bub.no_depth_test = true
	var cam_a := R + Vector3(-1.3, 1.35, -2.0)
	var look := R + Vector3(0.45, 1.15, -0.4)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Vaimo pelasi sen läpi yhdessä illassa."
	var st := {"walked": false}
	await _move(cam_a, look, cam_a + Vector3(0.15, 0, 0.1), look, 7.5, func(u: float) -> void:
		var t := u * 7.5
		if t < 1.6:
			wife.position = Vector3(2.7, 0, 0.35).lerp(stop, t / 1.6)
		elif not st.walked:
			st.walked = true
			wife.position = stop
			wife.rotation.y = B.yaw_to(Vector3(-0.6, 0, -1))
			wife.play("Idle", 0.3)
			ceiling.light_energy = 1.1
		if t > 2.0 and t < 2.05:
			wife.play("Idle_Talking", 0.3)
		bub.text = "Onko tuo... MINÄ?" if t > 2.0 and t < 5.6 else ""
		# Sankari kääntää päätä vaimoon päin ja hikoilee
		_hero.set_override("neck_01", Vector3.UP, -0.5 * clampf((t - 2.6) / 0.6, 0.0, 1.0))
		if t > 4.2:
			cs._sub.text = "Hän tunnisti itsensä."
		if t > 3.2 and t < 3.25:
			kuva("3_vaimo"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 4. Rappukäytävä --------------------------------------------------------------------------------------

func _bag() -> Node3D:
	var bag := Node3D.new()
	var blue := Color(0.15, 0.3, 0.7)
	B.mesh(bag, B.cyl(0.16, 0.16, 0.62, 16), Vector3.ZERO, blue, Vector3(0, 0, 90))
	B.mesh(bag, B.cyl(0.162, 0.162, 0.05, 16), Vector3(0, 0, 0), Color(0.95, 0.95, 0.95), Vector3(0, 0, 90))
	for x in [-0.12, 0.12]:
		B.tube(bag, Vector3(x, 0.15, -0.05), Vector3(x, 0.26, 0.0), 0.012, Color(0.08, 0.1, 0.2))
		B.tube(bag, Vector3(x, 0.26, 0.0), Vector3(x, 0.15, 0.05), 0.012, Color(0.08, 0.1, 0.2))
	return bag


func _rappu() -> void:
	_clear_stage()
	var S := STAGE + Vector3(80, 0, 0)
	_stage.global_position = S
	var r := _stage
	var cream := Color(0.88, 0.84, 0.72)
	var green := Color(0.35, 0.55, 0.45)
	B.box(r, Vector3(6, 0.1, 4.5), Vector3(0, -0.05, 1.5), Color(0.6, 0.58, 0.55), false)  # terrazzo
	B.box(r, Vector3(6, 0.1, 4.5), Vector3(0, 2.75, 1.5), Color(0.92, 0.9, 0.86), false)
	# Takaseinä z = 0 ja oviaukko x 0.6..1.5
	for seg in [[-3.0, 0.6], [1.5, 3.0]]:
		var w: float = seg[1] - seg[0]
		var cx: float = (seg[0] + seg[1]) / 2.0
		B.box(r, Vector3(w, 1.3, 0.12), Vector3(cx, 2.05, 0), cream, false)
		B.box(r, Vector3(w, 1.4, 0.12), Vector3(cx, 0.7, 0), green, false)
	B.box(r, Vector3(0.9, 0.65, 0.12), Vector3(1.05, 2.375, 0), cream, false)
	B.box(r, Vector3(2.0, 2.7, 3.0), Vector3(1.05, 1.35, -1.6), Color(0.14, 0.12, 0.11), false)  # asunnon pimeä eteinen
	_light(r, Vector3(1.05, 1.9, -1.2), Color(1.0, 0.85, 0.55), 0.6, 3.0)
	B.box(r, Vector3(0.12, 2.7, 4.5), Vector3(-3.0, 1.35, 1.5), cream, false)
	B.box(r, Vector3(0.12, 2.7, 4.5), Vector3(3.0, 1.35, 1.5), cream, false)
	# Portaat alas vasemmalle ja kaide
	for k in 5:
		B.box(r, Vector3(1.4, 0.17, 0.3), Vector3(-2.2, -0.085 - k * 0.17, 2.5 + k * 0.3), Color(0.55, 0.53, 0.5), false)
	B.tube(r, Vector3(-1.45, 1.0, 1.0), Vector3(-1.45, 0.2, 4.0), 0.03, Color(0.35, 0.2, 0.1))
	# Ovi: sarana x 1.5, auki sisäänpäin (pyörii y-akselin ympäri)
	var hinge := Node3D.new()
	hinge.position = Vector3(1.5, 0, -0.04)
	r.add_child(hinge)
	B.box(hinge, Vector3(0.9, 2.05, 0.05), Vector3(-0.45, 1.025, 0), Color(0.5, 0.32, 0.18), false)
	B.box(hinge, Vector3(0.03, 0.12, 0.06), Vector3(-0.8, 1.0, 0.04), Color(0.85, 0.75, 0.3), false)  # kahva
	var nimi := B.sign_plate(hinge, "B 12", Color(0.9, 0.85, 0.6), Color(0.15, 0.1, 0.05), 0.12, 44, Color(0.6, 0.5, 0.3))
	nimi.position = Vector3(-0.45, 1.55, 0.035)
	hinge.rotation.y = deg_to_rad(80)  # auki
	_light(r, Vector3(0, 2.5, 1.6), Color(1.0, 0.95, 0.85), 1.0, 7.0)
	# Vaimo eteisessä, sankari tasanteella
	var wife := Looks.make(r, WIFE)
	wife.position = Vector3(1.05, 0, -0.45)
	wife.rotation.y = B.yaw_to(Vector3(-0.4, 0, 1))
	wife.play("Idle_Talking", 0.0)
	var hero := Looks.make(r, Looks.player())
	Looks.add_cap(hero)
	hero.position = Vector3(-0.6, 0, 1.7)
	hero.rotation.y = B.yaw_to(Vector3(0.6, 0, -1))
	hero.play("Idle", 0.0)
	var bag := _bag()
	r.add_child(bag)
	bag.visible = false
	var land := Vector3(-0.15, 0.16, 1.15)
	var bub := B.bubble(r, Vector3(1.05, 2.05, -0.45), Color.WHITE, 1.0, false)
	bub.no_depth_test = true
	var cam_p := S + Vector3(-2.3, 1.65, 4.1)
	var look := S + Vector3(0.35, 1.05, 0.3)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Aamulla kassi lensi rappukäytävään."
	var st := {"thrown": false, "landed": false, "closed": false}
	await _move(cam_p, look, cam_p + Vector3(0.3, -0.1, -0.4), look, 8.5, func(u: float) -> void:
		var t := u * 8.5
		bub.text = "Mene vaikka Santulle!" if t > 0.2 and t < 3.0 else ""
		if t > 1.0 and t < 1.8:
			if not st.thrown:
				st.thrown = true
				bag.visible = true
				Sfx.play("whoosh", -4.0)
			var k := (t - 1.0) / 0.8
			bag.position = Vector3(1.0, 1.2, -0.2).lerp(land, k) + Vector3(0, sin(k * PI) * 0.6, 0)
			bag.rotation = Vector3(k * 4.0, k * 2.0, 0)
		elif t >= 1.8 and not st.landed:
			st.landed = true
			bag.position = land
			bag.rotation = Vector3(0, 0.4, 0)
			Sfx.play("cloth", 0.0)
			hero.play("Idle_Talking", 0.2)
		if t > 1.25 and t < 1.3:
			kuva("4_kassi")
		if t > 3.4 and t < 4.0:  # vaimo vetäytyy, ovi kiinni
			wife.visible = false
			hinge.rotation.y = deg_to_rad(lerpf(80.0, 0.0, clampf((t - 3.4) / 0.25, 0.0, 1.0)))
			if not st.closed and t > 3.65:
				st.closed = true
				Sfx.play("door_close", 2.0)
				_shake = 1.0
				hero.play("Idle", 0.2)
				cs._sub.text = "Ovi meni lukkoon."
		if t > 4.0:
			hero.set_override("neck_01", Vector3.RIGHT, 0.35 * clampf((t - 4.0) / 0.6, 0.0, 1.0))  # katse kassiin
		if t > 5.5 and t < 5.55:
			kuva("4_ovi"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 5. Puhelinkoppi -------------------------------------------------------------------------------------

func _koppi() -> void:
	_clear_stage()
	var S := STAGE + Vector3(120, 0, 0)
	_stage.global_position = S
	var r := _stage
	var wet := StandardMaterial3D.new()
	wet.albedo_color = Color(0.09, 0.09, 0.1)
	wet.roughness = 0.12
	wet.metallic = 0.3
	var ground := B.mesh(r, B.boxm(Vector3(60, 0.1, 60)), Vector3(0, -0.05, 0), Color.BLACK)
	ground.material_override = wet
	for k in 4:  # taustatalot
		B.box(r, Vector3(14, 12, 8), Vector3(-24 + k * 16, 6, -16), Color(0.12, 0.12, 0.15), false)
		for wi in 4:
			var w := B.mesh(r, B.boxm(Vector3(1.3, 1.2, 0.05)), Vector3(-29 + k * 16 + wi * 3.2, 4 + (wi % 2) * 3.0, -11.97), Color.BLACK)
			w.material_override = B.unshaded(Color(0.9, 0.75, 0.45) if (k + wi) % 3 != 0 else Color(0.05, 0.05, 0.08))
	# Koppi: punainen runko, lasit, katto ja PUHELIN-kyltti; puhelin oikealla seinällä (+X)
	var red := Color(0.7, 0.12, 0.1)
	for x in [-0.5, 0.5]:
		for z in [-0.5, 0.5]:
			B.box(r, Vector3(0.06, 2.3, 0.06), Vector3(x, 1.15, z), red, false)
	B.box(r, Vector3(1.12, 0.12, 1.12), Vector3(0, 2.36, 0), red, false)
	B.box(r, Vector3(1.0, 0.08, 1.0), Vector3(0, 0.04, 0), Color(0.3, 0.3, 0.3), false)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.85, 1.0, 0.12)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	for g in [[Vector3(0, 1.25, -0.5), Vector3(1.0, 2.1, 0.01)], [Vector3(-0.5, 1.25, 0), Vector3(0.01, 2.1, 1.0)],
			[Vector3(0.5, 1.25, 0), Vector3(0.01, 2.1, 1.0)]]:
		var gm := B.mesh(r, B.boxm(g[1]), g[0], Color.WHITE)
		gm.material_override = glass
	for z in [-0.5, 0.5]:
		B.box(r, Vector3(1.0, 0.06, 0.06), Vector3(0, 1.0, z), red, false)
	var plate := B.sign_plate(r, "PUHELIN", Color(0.95, 0.75, 0.15), Color(0.1, 0.08, 0.05), 0.22, 44, red)
	plate.position = Vector3(0, 2.55, 0.57)
	var unit := Vector3(0.44, 1.45, -0.05)
	B.mesh(r, B.boxm(Vector3(0.08, 0.38, 0.24)), unit, Color(0.55, 0.55, 0.58))
	var disp := B.mesh(r, B.boxm(Vector3(0.01, 0.06, 0.14)), unit + Vector3(-0.041, 0.1, 0), Color.BLACK)
	disp.material_override = B.unshaded(Color(0.3, 0.6, 0.3))
	_light(r, Vector3(0, 2.2, 0), Color(1.0, 0.92, 0.7), 1.2, 4.0)
	_light(r, Vector3(-4, 5, 3), Color(1.0, 0.75, 0.4), 2.0, 14.0)  # katulamppu
	_rain(r, S)
	# Sankari kopissa kasvot puhelimeen (+X), luuri oikealla korvalla (oikea = +Z kun katse +X)
	var hero := Looks.make(r, Looks.player())
	Looks.add_cap(hero)
	hero.position = Vector3(-0.05, 0.08, 0.05)
	hero.rotation.y = B.yaw_to(Vector3(1, 0, 0.35))
	hero.play("Idle", 0.0)
	var bag := _bag()
	r.add_child(bag)
	bag.position = Vector3(-0.25, 0.24, -0.3)
	var handset := Node3D.new()
	B.mesh(handset, B.boxm(Vector3(0.05, 0.2, 0.05)), Vector3.ZERO, Color(0.12, 0.12, 0.13))
	B.mesh(handset, B.boxm(Vector3(0.06, 0.05, 0.06)), Vector3(0, 0.09, 0.02), Color(0.12, 0.12, 0.13))
	B.mesh(handset, B.boxm(Vector3(0.06, 0.05, 0.06)), Vector3(0, -0.09, 0.02), Color(0.12, 0.12, 0.13))
	hero.add_child(handset)
	var cord_a := B.mesh(r, B.cyl(0.006, 0.006, 1.0, 5), Vector3.ZERO, Color(0.1, 0.1, 0.1))
	var cord_b := B.mesh(r, B.cyl(0.006, 0.006, 1.0, 5), Vector3.ZERO, Color(0.1, 0.1, 0.1))
	const EAR := Vector3(0.09, 0.09, -0.01)  # oikea korva pään luusta (cutscene.gd wasted_phone)
	var fingers := Vector3(0.0, 1.0, -0.35).normalized()
	var bub := B.bubble(r, Vector3(0.6, 2.0, 0.6), Color.WHITE, 1.0, false)
	bub.no_depth_test = true
	var cam_p := S + Vector3(1.6, 1.55, 2.6)
	var look := S + Vector3(0.1, 1.45, 0.0)
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Ainoa, joka vastasi, oli Santtu."
	var st := {"spoke": false}
	await _move(cam_p, look, cam_p + Vector3(-0.5, 0.0, -0.7), look, 9.0, func(u: float) -> void:
		var t := u * 9.0
		var ear: Vector3 = hero.bone_position("Head") + hero.bone_delta("Head") * EAR
		var hold := ear + Vector3(0.04, 0, 0)
		handset.position = hold
		handset.basis = Basis(Vector3.RIGHT, -0.25) * Basis(Vector3.UP, -PI / 2.0)
		var wrist := hold + Vector3(0.035, 0.0, 0.0) - fingers * 0.07
		hero.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", wrist, wrist + Vector3(0.15, -0.6, 0.25))
		hero.set_ik_orient("arm_r", Pose.palm_on(fingers, Vector3.LEFT, false), 1.0)
		# Johto luurista puhelimeen (kaksi pätkää, keskeltä roikkuen)
		var a := r.to_local(handset.global_position - handset.global_basis.y * 0.1)
		var c := unit + Vector3(-0.04, -0.1, 0.06)
		var mid := (a + c) / 2.0 + Vector3(0, -0.35, 0)
		_rod(cord_a, a, mid)
		_rod(cord_b, mid, c)
		if t < 2.6:
			bub.text = "*tuut... tuut...*" if fmod(t, 1.0) < 0.6 else ""
		else:
			bub.text = ""
			if not st.spoke:
				st.spoke = true
				Sfx.speak("muu", "Santtu: No tuu sitte Paapeliin. Mutta täällä tehdään töitä.")
			cs._sub.text = "Santtu puhelimessa: \"No tuu sitte Paapeliin. Mutta täällä tehdään töitä.\""
		if t > 1.0 and t < 1.04:
			kuva("5_koppi")
		if t > 5.0 and t < 5.04:
			kuva("5_santtu"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


func _rod(mi: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var l := maxf(d.length(), 0.001)
	var y := d / l
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y * l, z), (a + b) / 2.0)


# --- 6. Taksi ---------------------------------------------------------------------------------------------

func _taksi() -> void:
	_clear_stage()
	var road: Node3D = cs._build_taxi_road()
	road.reparent(_stage)
	var taxi := Node3D.new()
	taxi.position.z = -150.0
	taxi.rotation.y = PI  # pois Kajaanista
	road.add_child(taxi)
	Vehicles.taxi(taxi)
	Vehicles.kuski(taxi, "mercedes", Looks.TAXI_DRIVER)
	var hero := Looks.make(taxi, Looks.player())
	Looks.add_cap(hero)
	hero.play("Sitting_Idle", 0.0)
	Vehicles.istuta(hero, "mercedes", "etu")
	var bub := B.bubble(taxi, Vector3(-0.4, 2.2, 0), Color.WHITE, 1.0, false)
	bub.no_depth_test = true
	cs._fade_to(0.0, 0.4)
	cs._sub.text = "Viimeiset rahat menivät taksiin."
	await _move(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, 7.0, func(u: float) -> void:
		var t := u * 7.0
		taxi.position.z = -150.0 + t * 16.0
		cs._cam.global_position = taxi.to_global(Vector3(lerpf(2.6, 1.6, u), 1.45, -7.0))
		cs._cam.look_at(taxi.to_global(Vector3(0.1, 0.95, 0.0)), Vector3.UP)
		bub.text = "Paapeliin vai? Sehän on keskellä metsää." if t > 1.2 and t < 4.6 else ""
		if t > 4.6:
			cs._sub.text = "Vaalasta vielä pitkä pätkä soratietä."
		if t > 2.5 and t < 2.54:
			kuva("6_taksi"))
	bub.text = ""
	await cs._fade_to(1.0, 0.4)
	cs._sub.text = ""


# --- 7. Paapelin piha ja nimiruutu ----------------------------------------------------------------------------

func _piha() -> void:
	_clear_stage()
	var mk: Node3D = game.mokki
	var gp := func(x: float, z: float) -> Vector3: return mk.to_global(Vector3(x, Mokki.h(x, z), z))
	var hero_p: Vector3 = gp.call(1.6, 9.6)
	var hero := Looks.make(_stage, Looks.player())
	Looks.add_cap(hero)
	hero.global_position = hero_p
	var santtu: Node3D = mk.santtu
	var to_s := (santtu.global_position - hero_p) * Vector3(1, 0, 1)
	hero.rotation.y = B.yaw_to(to_s)
	hero.play("Idle", 0.0)
	var bag := _bag()
	_stage.add_child(bag)
	var side := to_s.normalized().cross(Vector3.UP)
	bag.global_position = hero_p + side * 0.55 + Vector3(0, 0.16, 0)
	bag.rotation.y = hero.rotation.y
	var sb := B.bubble(_stage, santtu.global_position + Vector3(0, 1.55, 0), Color.WHITE, 1.0, false)
	sb.no_depth_test = true
	var mid := (hero_p + santtu.global_position) / 2.0
	var away := mid - mk.to_global(Vector3(Mokki.COTTAGE_LOCAL.x, 0, Mokki.COTTAGE_LOCAL.y))
	away = Vector3(away.x, 0, away.z).normalized()
	var cam_a := hero_p + away * 4.5 - side * 1.6 + Vector3(0, 1.7, 0)
	var cam_b := hero_p + away * 6.5 - side * 2.4 + Vector3(0, 2.4, 0)
	var look := mid + Vector3(0, 1.1, 0)
	Sfx.play("engine", -10.0, 1.0, 3.0)
	cs._fade_to(0.0, 0.6)
	cs._sub.text = "Sinut jätettiin Paapelin pihaan vain kassi mukana."
	var st := {"talked": false}
	await _move(cam_a, look, cam_b, look + Vector3(0, 0.6, 0), 9.0, func(u: float) -> void:
		var t := u * 9.0
		if t > 3.0 and not st.talked:
			st.talked = true
			santtu.play("Sitting_Talking", 0.3)
			Sfx.speak("muu", "Santtu: Tervetuloa Paapeliin!")
		sb.text = "Tervetuloa Paapeliin! Aamulla on pihahommia." if t > 3.0 and t < 6.8 else ""
		if t > 5.0:
			cs._sub.text = "Nyt elämä pitää louhia takaisin uomilleen."
		if t > 4.0 and t < 4.04:
			kuva("7_piha"))
	sb.text = ""
	santtu.play("Sitting_Idle", 0.3)
	cs._sub.text = ""
	cs._title.add_theme_font_size_override("font_size", 130)
	cs._title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	cs._title.text = "NORMIPÄIVÄ"
	cs._sub.text = "Elämä takaisin uomilleen"
	await cs._wait(1.0)
	await kuva("8_nimi")
	await cs._wait(2.5)
	cs._title.text = ""
	cs._sub.text = ""


## Putkinäytön sisältö: alkuperäinen Normipäivä (pikseligrafiikka): talo, pakeneva sankari ja iso vihainen
## kiharapää kaulin kädessä (vaimon karikatyyri), otsikko ja pyyhkäisyrivit.
class PeliRuutu extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var px := size.x / 64.0
		var g := func(x: int, y: int, w: int, h: int, col: Color) -> void:
			draw_rect(Rect2(Vector2(x * px, y * px), Vector2(w * px, h * px)), col)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.6, 1.0))
		g.call(0, 34, 64, 14, Color(0.25, 0.7, 0.25))
		g.call(0, 34, 64, 1, Color(0.4, 0.85, 0.35))
		g.call(4, 22, 16, 12, Color(0.75, 0.2, 0.15))
		g.call(2, 18, 20, 4, Color(0.3, 0.3, 0.3))
		g.call(8, 26, 4, 8, Color(0.35, 0.2, 0.1))
		g.call(14, 25, 4, 4, Color(1.0, 0.9, 0.5))
		var run := int(fmod(t * 6.0, 2.0))
		var hx := 26 + int(fmod(t * 2.0, 10.0))
		g.call(hx, 27, 3, 5, Color(0.1, 0.25, 0.6))
		g.call(hx, 24, 3, 3, Color(1.0, 0.85, 0.7))
		g.call(hx, 23, 3, 1, Color(0.1, 0.15, 0.3))
		g.call(hx + run, 32, 1, 2, Color(1, 1, 1))
		var wx := 44
		g.call(wx, 10, 14, 6, Color(0.6, 0.2, 0.1))
		g.call(wx - 1, 13, 16, 5, Color(0.6, 0.2, 0.1))
		g.call(wx + 2, 13, 10, 8, Color(1.0, 0.6, 0.55))
		g.call(wx + 3, 15, 2, 1, Color(0.1, 0.1, 0.1))
		g.call(wx + 9, 15, 2, 1, Color(0.1, 0.1, 0.1))
		g.call(wx + 4, 18, 6, 2, Color(0.6, 0.0, 0.0))
		g.call(wx + 1, 21, 12, 13, Color(0.9, 0.45, 0.6))
		g.call(wx - 4, 18 + int(fmod(t * 4.0, 2.0)), 6, 2, Color(0.85, 0.7, 0.45))
		g.call(wx - 1, 22, 3, 4, Color(1.0, 0.6, 0.55))
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(0, 7 * px), "NORMIPÄIVÄ", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(5 * px), Color(1.0, 0.9, 0.2))
		if fmod(t, 0.8) < 0.5:
			draw_string(font, Vector2(0, 11 * px), "PAKENE!", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(3 * px), Color.WHITE)
		for y in range(0, int(size.y), 3):
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(0, 0, 0, 0.14), 1.0)
