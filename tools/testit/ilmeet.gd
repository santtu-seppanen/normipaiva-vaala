extends Node3D
## Kasvojen ilmeet (scripts/ilmeet.gd): koontikuva jokaisesta ilmeestä edestä, vinosta ja sivulta, ja jokaisesta kanavasta edestä.
## tools/testit/aja.sh tscn tools/testit/ilmeet.tscn [--hahmot=santtu,sinikka] [--iso=nauru,tuska] [--esitys]
##   --iso: lisäksi täysikokoinen lähikuva näistä ilmeistä edestä ja sivulta
##   --esitys: ei kuvia, vaan ilmeet vaihtuvat räpytyksen ja puheen kanssa (videota varten: aja.sh --video tscn ...)
## Tulostaa ILMEET-rivit: yhdistettyjen pisteiden määrä, mittakaava ja suun avauksen suurin siirto paistetusta verkosta.

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")
const Mokki := preload("res://scripts/mokki.gd")

const RUUTU := 360
const KULMAT := [0.0, 40.0, 90.0]

var out := "user://ilmeet"
var cam: Camera3D
var teksti: Label
var names := ["santtu", "sinikka"]
var isot: PackedStringArray = []
var esitys := false
var vikoja := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and not a[0].begins_with("--"):
		out = a[0]
	for s in a:
		if s.begins_with("--hahmot="):
			names = s.substr(9).split(",")
		elif s.begins_with("--iso="):
			isot = s.substr(6).split(",")
		elif s == "--esitys":
			esitys = true
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -150, 0)  # edestä yläviistosta (hahmo katsoo -Z)
	add_child(sun)
	var s2 := DirectionalLight3D.new()
	s2.rotation_degrees = Vector3(-20, 140, 0)
	s2.light_energy = 0.5
	add_child(s2)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.6, 0.6, 0.6))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var cl := CanvasLayer.new()
	add_child(cl)
	teksti = Label.new()
	teksti.position = Vector2(292, 6)
	teksti.add_theme_font_size_override("font_size", 56)
	teksti.add_theme_color_override("font_color", Color.WHITE)
	teksti.add_theme_color_override("font_outline_color", Color.BLACK)
	teksti.add_theme_constant_override("outline_size", 12)
	cl.add_child(teksti)
	_run.call_deferred()


func _look(n: String) -> Dictionary:
	var l: Dictionary
	match n:
		"santtu": l = Mokki.SANTTU_LOOK.duplicate()
		"sinikka": l = Looks.SINIKKA.duplicate()
		"pelaaja": l = Looks.player()
		"tero": l = Looks.TERO.duplicate()
		"akka": l = Looks.AKKA.duplicate()
		_: l = Looks.JUNTTI.duplicate()
	l["cap"] = ""
	l.erase("glam")
	return l


func _g(c: Node3D, b: String) -> Vector3:
	return c.to_global(c.bone_position(b))


func _kamera(c: Node3D, yaw_deg: float, fov := 18.0, dist := 1.0) -> void:
	var target := _g(c, "Head") + Vector3(0, 0.005, 0)
	var fwd := _g(c, "ball_l") - _g(c, "foot_l")
	fwd.y = 0
	fwd = fwd.normalized()
	cam.fov = fov
	cam.global_position = target + fwd.rotated(Vector3.UP, deg_to_rad(yaw_deg)) * dist
	cam.look_at(target, Vector3.UP)


func _kuva() -> Image:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var h := img.get_height()
	return img.get_region(Rect2i((img.get_width() - h) / 2, 0, h, h))


func _run() -> void:
	for n: String in names:
		var c: Node3D = Looks.make(self, _look(n))
		c.restart("Idle", 0.0, 0.0)
		for i in 6:
			await get_tree().process_frame
		var ilm: Node = Ilmeet.liita(c)
		if ilm == null:
			print("ILMEET VIKA %s: ilmeitä ei saatu (ei MPFB-hahmo?)" % n)
			vikoja += 1
			c.queue_free()
			continue
		ilm.rapsytys = false
		_mittaa(n, c, ilm)
		if esitys:
			await _esitys(c, ilm)
		else:
			await _koonti(n, c, ilm)
		c.queue_free()
		await get_tree().process_frame
	print("valmis ", out, " vikoja ", vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


## Suun avaus täysillä: paistetun verkon suurin siirto lepoon verrattuna (odotus n. 39 mm x mittakaava / 0,1).
func _mittaa(n: String, c: Node3D, ilm: Node) -> void:
	var mi: MeshInstance3D = c.body_mi
	ilm.aseta("neutraali", 1.0, true)
	var a0: PackedVector3Array = mi.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for kan: String in ["suu_auki", "silma_v", "kulmat_ylos"]:
		ilm.aseta({kan: 1.0}, 1.0, true)
		var a1: PackedVector3Array = mi.bake_mesh_from_current_blend_shape_mix().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var suurin := 0.0
		var liikkui := 0
		for v in a0.size():
			var d := a0[v].distance_to(a1[v])
			suurin = maxf(suurin, d)
			if d > 1e-5:
				liikkui += 1
		print("ILMEET %s kanava %s: %d pistettä liikkui, suurin siirto %.1f mm" % [n, kan, liikkui, suurin * 1000.0])
		if liikkui == 0 or suurin > 0.08:
			print("ILMEET VIKA %s kanava %s: siirto ei ole järkevä" % [n, kan])
			vikoja += 1
	ilm.aseta("neutraali", 1.0, true)


func _koonti(n: String, c: Node3D, ilm: Node) -> void:
	var nimet: Array = Ilmeet.ILMEET.keys()
	var arkki := Image.create(RUUTU * nimet.size(), RUUTU * KULMAT.size(), false, Image.FORMAT_RGBA8)
	for i in nimet.size():
		ilm.aseta(nimet[i], 1.0, true)
		for k in KULMAT.size():
			_kamera(c, KULMAT[k])
			teksti.text = String(nimet[i]) if k == 0 else ""
			var img: Image = await _kuva()
			if isot.has(nimet[i]) and k != 1:
				img.save_png("%s/%s_%s_%s.png" % [out, n, nimet[i], "etu" if k == 0 else "sivu"])
			img.resize(RUUTU, RUUTU, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			arkki.blit_rect(img, Rect2i(0, 0, RUUTU, RUUTU), Vector2i(i * RUUTU, k * RUUTU))
	arkki.save_png("%s/%s_ilmeet.png" % [out, n])
	# kanavat yksi kerrallaan täysillä, edestä (6 saraketta)
	var kan: Array = Ilmeet.kanavat()
	var sar := 6
	var rivit := ceili(float(kan.size()) / sar)
	var arkki2 := Image.create(RUUTU * sar, RUUTU * rivit, false, Image.FORMAT_RGBA8)
	_kamera(c, 20.0)
	for i in kan.size():
		ilm.aseta({kan[i]: 1.0}, 1.0, true)
		teksti.text = String(kan[i])
		var img: Image = await _kuva()
		img.resize(RUUTU, RUUTU, Image.INTERPOLATE_LANCZOS)
		img.convert(Image.FORMAT_RGBA8)
		arkki2.blit_rect(img, Rect2i(0, 0, RUUTU, RUUTU), Vector2i((i % sar) * RUUTU, (i / sar) * RUUTU))
	arkki2.save_png("%s/%s_kanavat.png" % [out, n])
	teksti.text = ""


func _esitys(c: Node3D, ilm: Node) -> void:
	ilm.rapsytys = true
	c.restart("Idle", 0.0, 1.0)
	_kamera(c, 15.0, 22.0)
	for nimi: String in ["neutraali", "hymy", "nauru", "yllattynyt", "vihainen", "surullinen", "tuska", "neutraali"]:
		teksti.text = nimi
		ilm.aseta(nimi)
		await get_tree().create_timer(1.6).timeout
	teksti.text = "puhe"
	ilm.puhu(3.5)
	await get_tree().create_timer(3.8).timeout
	teksti.text = ""
	(await _kuva()).save_png("%s/%s_esitys_loppu.png" % [out, String(c.name).validate_filename()])  # aja.sh odottaa kuvaa
