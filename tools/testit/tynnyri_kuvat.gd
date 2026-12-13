extends Node3D
## Tynnyrisauna yksinään kuvattuna: ehjä ja rikkinäinen ulkokuori perävaunulla (mokki.gd _build_barrel) sekä
## välianimaation sisusta (cutscene.gd _barrel_room) sisältä ja leikkauksina ylhäältä ja kyljestä. Samat kamerat
## kaikissa versioissa, joten ennen/jälkeen-vertailu syntyy ajamalla tämä kahdessa työpuussa.
## Ajo: tools/testit/aja.sh tscn tools/testit/tynnyri_kuvat.tscn

const B := preload("res://scripts/build.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

const SISA := Vector3(12, 0, 0)  # sisustan paikka (ilman ulkokuorta), ulkokuoret origossa ja x -6:ssa

var out := "user://tynnyri_kuvat"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.42, 0.48, 0.3))  # nurmi
	var m: Node3D = Mokki.new()
	for i in 2:
		var sauna := Node3D.new()
		sauna.position = Vector3(-6.0 * i, 0, 0)
		add_child(sauna)
		m._build_barrel(sauna, i == 1)
		_peravaunu(sauna)
	m.free()
	# Sisusta: välianimaation huone ilman ulkokuorta, valona kiukaan hehku ja ovesta tuleva päivä.
	var cs: Node3D = Cutscene.new()
	var props := Node3D.new()
	add_child(props)
	cs.set("_props", props)
	cs.call("_barrel_room", Transform3D(Basis(), SISA), [1.05, 1.55, 1.6])
	cs.free()
	var ember := OmniLight3D.new()
	ember.light_color = Color(1.0, 0.6, 0.3)
	ember.light_energy = 1.6
	ember.omni_range = 3.5
	ember.position = SISA + Vector3(0.0, 1.0, -1.2)
	add_child(ember)
	var fill := OmniLight3D.new()
	fill.light_color = Color(1.0, 0.9, 0.78)
	fill.light_energy = 1.0
	fill.omni_range = 4.0
	fill.position = SISA + Vector3(0.0, 2.1, 0.2)
	add_child(fill)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


## Perävaunu kuten mokki.gd _build_keskimmainen (ei muuttunut): palkit, pyörät, tukijalat ja kuistilava oven edessä.
func _peravaunu(sauna: Node3D) -> void:
	var red := Color(0.75, 0.12, 0.1)
	for x in [-0.75, 0.75]:
		B.mesh(sauna, B.boxm(Vector3(0.1, 0.12, 4.6)), Vector3(x, 0.42, 0.4), red)
	for x in [-1.05, 1.05]:
		B.mesh(sauna, B.cyl(0.3, 0.3, 0.18, 14), Vector3(x, 0.3, -0.3), Color(0.08, 0.08, 0.08), Vector3(0, 0, 90))
	for x in [-0.7, 0.7]:
		B.mesh(sauna, B.cyl(0.035, 0.035, 0.5, 6), Vector3(x, 0.25, 2.55), Color(0.8, 0.8, 0.82))
	B.mesh(sauna, B.boxm(Vector3(1.9, 0.07, 1.1)), Vector3(0, 0.52, 2.2), Color(0.52, 0.48, 0.42))


func _shot(name: String, from: Vector3, to: Vector3, fov := 50.0, ortho := 0.0, near := 0.05) -> void:
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if ortho > 0.0 else Camera3D.PROJECTION_PERSPECTIVE
	cam.size = ortho if ortho > 0.0 else 1.0
	cam.fov = fov
	cam.near = near
	var up := Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3(0, 0, -1)
	cam.look_at_from_position(from, to, up)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("TYNNYRI_KUVAT kuva " + out + "/" + name + ".png")


func _run() -> void:
	var r := Vector3(-6, 0, 0)  # rikkinäinen
	await _shot("ehja_edesta", Vector3(3.0, 2.0, 5.6), Vector3(0, 1.4, 0.6))
	await _shot("ehja_takaa", Vector3(-3.2, 2.4, -5.2), Vector3(0, 1.5, -0.6))
	await _shot("ehja_kyljesta", Vector3(6.5, 1.7, 0), Vector3(0, 1.45, 0))
	await _shot("ehja_ovi", Vector3(0.9, 1.7, 3.6), Vector3(0.05, 1.45, 1.4), 45.0)
	await _shot("rikki_edesta", r + Vector3(3.0, 2.0, 5.6), r + Vector3(0, 1.4, 0.6))
	await _shot("rikki_ovi", r + Vector3(0.9, 1.7, 3.6), r + Vector3(0.05, 1.45, 1.4), 45.0)
	var s := SISA
	await _shot("sisa_kiukaalle", s + Vector3(0.35, 1.85, 0.05), s + Vector3(-0.3, 1.25, -1.4), 75.0)
	await _shot("sisa_ovelle", s + Vector3(-0.2, 1.95, -1.42), s + Vector3(0.05, 1.3, 0.9), 75.0)
	# Leikkaukset: kamera kaukana ja lähitaso kuoren läpi (ylhäältä katto pois, kyljestä +X-seinä pois).
	await _shot("sisa_ylhaalta", s + Vector3(0, 6.0, 0), s, 50.0, 3.6, 3.65)
	await _shot("sisa_kyljesta", s + Vector3(6.0, 1.45, 0), s + Vector3(0, 1.45, 0), 50.0, 3.6, 5.45)
	print("TYNNYRI_KUVAT valmis")
	get_tree().quit()
