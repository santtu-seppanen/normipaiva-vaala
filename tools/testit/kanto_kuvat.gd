extends Node3D
## Kannettavat käsissä (scripts/kanto.gd, V-635): huussin sanko, halkosyli ja leikkurin aisa pelaajalla seistessä ja kävellessä.
## Mittaa vartalon läpimenot (kiinteän esineen sisällä olevat verkon pisteet) kävelyn eri vaiheissa ja kuvaa joka suunnasta.
## Ajo: tools/testit/aja.sh tscn tools/testit/kanto_kuvat.tscn [-- --vain=halot] [--asu=farkut]

const Looks := preload("res://scripts/looks.gd")
const Kanto := preload("res://scripts/kanto.gd")
const Lawn := preload("res://scripts/lawn.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")
const Asento := preload("res://tools/testit/asento.gd")
const OnFoot := preload("res://scripts/on_foot.gd")
const Pose := preload("res://scripts/pose.gd")

var vikoja := 0
var _out := "user://kanto_kuvat"
var _cam: Camera3D


func _ready() -> void:
	var vain := ""
	var asu := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif a.begins_with("--asu="):
			asu = a.trim_prefix("--asu=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.66, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.86, 0.96)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	add_child(_cam)
	_cam.current = true
	for laji: String in ["sanko", "halot", "aisa", "kanisteri"]:
		if vain == "" or vain == laji:
			await _laji(laji, asu)
	if vain == "" or vain == "kanisteri":
		await _kanisteri_ja_muut()
	if vain == "" or vain == "parta":
		await _parta()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Pelaajan parta maastopuvussa (vala, sulkeiset, ammunta: Looks.PLAYER_PARTA) ja omassa asussa vierekkäin (V-657).
func _parta() -> void:
	var base := {"skin": Color(1.0, 0.92, 0.84), "hair": "Hair_Buzzed", "hair_color": Looks.PLAYER_HAIR, "height": 1.8, "belly": 0.75, "sag": 1.0}
	base.merge(Looks.PLAYER_PARTA, true)
	var a := Looks.make(self, preload("res://scripts/sotilas.gd").look(base))
	var b := Looks.make(self, Looks.player())
	b.position.x = 0.45
	for i in 5:
		await get_tree().process_frame
	_cam.look_at_from_position(Vector3(0.22, 1.66, -1.2), Vector3(0.22, 1.64, 0), Vector3.UP)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("parta.png"))
	a.free()
	b.free()


func _laji(laji: String, asu: String) -> void:
	var c := Looks.make(self, Looks.player(asu))
	c.play("Idle", 0.0)
	for i in 5:
		await get_tree().process_frame
	var esine: Node3D
	var aisa := Transform3D.IDENTITY
	if laji == "aisa":
		var l := Lawn.new()  # vain leikkurin malli, ei nurmikkoa puuhun
		l._build_mower()
		esine = l.mower
		l.remove_child(esine)
		l.free()
		add_child(esine)
		esine.position = Vector3(0, 0, -Lawn.HEAD)
		aisa = esine.transform * Transform3D(Basis.IDENTITY, Lawn.AISA)
		Kanto.tyonna(c, aisa)
	else:
		esine = Kanto.kanisteri() if laji == "kanisteri" else Hommat.held_model(laji)
		Kanto.ota(c, laji, esine)
	for asento: String in ["Idle", "Walk"]:
		c.play(asento, 0.0)
		for vaihe in (1 if asento == "Idle" else 4):
			if asento == "Walk":
				c.anim.seek(c.anim_length("Walk") * vaihe / 4.0, true)
			for i in 4:
				await get_tree().process_frame
			if esine.get_parent() == c:
				esine.reparent(self)  # Asento.solids ohittaa hahmon omat lapset
			var n := Asento.solids(c, self)
			print("KANTO %s %s vaihe %d: läpimenoja %d" % [laji, asento, vaihe, n])
			if n > 0:
				vikoja += n
				print("TESTI VIKA %s %s vaihe %d: esine vartalon sisällä" % [laji, asento, vaihe])
		await Asento.views(_cam, _out, "%s_%s" % [laji, asento], Vector3(0, 0.95, -0.2), 1.5, Vector3(0, 0, -1), false)
	for lr in ["_l", "_r"]:
		await _lahi("%s_kasi%s" % [laji, lr], c.bone_position("hand" + lr), Vector3(-0.6 if lr == "_l" else 0.6, 0.35, -0.8))
		await _lahi("%s_kasi%s_alta" % [laji, lr], c.bone_position("hand" + lr), Vector3(-0.7 if lr == "_l" else 0.7, -0.4, -0.5))
	Kanto.irti(c)
	esine.free()
	c.free()


## Vasemman käden pinta kanisterin kahvasta (m): [lähin, montako pistettä koskee]. Kahva esineen z-akselilla.
func _kahvassa(c: Node3D, kan: Node3D) -> Array:
	c.refresh_pose()
	var lahin := INF
	var koskee := 0
	for q in Pose.limb_points(c, self, Kanto._kasi(c, "_l"), 1):
		var p: Vector3 = kan.global_transform.affine_inverse() * to_global(q)
		if absf(p.z) > 0.055 or p.y < -0.05:
			continue
		var d := Vector2(p.x, p.y).length() - Kanto.KANISTERI_R
		lahin = minf(lahin, d)
		koskee += 1 if absf(d) < 0.004 else 0
	return [lahin, koskee]


## Pelaajan oma polku (on_foot.gd): kanisteri vasemmassa kädessä, oikeaan sanko ja sanko pois, leikkurin aisa ja irti. Ote kahvasta säilyy.
func _kanisteri_ja_muut() -> void:
	var w := OnFoot.new()
	add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	for i in 5:
		await get_tree().process_frame
	w.set_kanister(true)
	var vaiheet := {
		"kanisteri": func() -> void: pass,
		"ja sanko": func() -> void: w.set_held(Kanto.sanko(), {"kanto": "sanko"}),
		"sanko pois": func() -> void: w.set_held(null),
		"aisasta irti": func() -> void:
			w.tyonna(w.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, -0.45)))
			w.tyonto_irti(),
	}
	for nimi: String in vaiheet:
		vaiheet[nimi].call()
		for i in 4:
			await get_tree().process_frame
		var k := _kahvassa(w._body, w._kanister)
		var ok: bool = k[0] > -0.006 and k[1] >= 12
		print("KANTO kanisteri, %s: käsi kahvasta %.1f mm, koskettavia pisteitä %d%s" % [nimi, k[0] * 1000.0, k[1], "" if ok else " VIKA"])
		if not ok:
			vikoja += 1
			print("TESTI VIKA ote kanisterista ei pidä: %s" % nimi)
		if nimi == "ja sanko":
			_cam.current = true
			await Asento.views(_cam, _out, "kanisteri_ja_sanko", Vector3(0, 0.95, -0.2), 1.5, Vector3(0, 0, -1), false)
	w.set_kanister(false)
	if w._kanister != null or w._body.skeleton == null:
		vikoja += 1
	w.free()


func _lahi(nimi: String, p: Vector3, suunta: Vector3) -> void:
	_cam.look_at_from_position(p + suunta.normalized() * 0.6, p, Vector3.UP)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))
