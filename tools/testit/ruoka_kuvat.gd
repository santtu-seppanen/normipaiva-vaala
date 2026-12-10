extends Node3D
## Kuistin iltaruoat (ruoka_mallit.gd): makkara ja savukala ehjinä ja jokaisen haukun jälkeen (0-3), kuvat sivulta,
## vinosti ja ylhäältä. Ajo: tools/testit/aja.sh tscn tools/testit/ruoka_kuvat.tscn

const Ruoka := preload("res://scripts/ruoka_mallit.gd")
const B := preload("res://scripts/build.gd")

var out := "user://ruoka"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.66)
	env.environment.ambient_light_color = Color(0.8, 0.78, 0.75)
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(2, 0.02, 1)), Vector3(0, -0.04, 0), Color(0.55, 0.4, 0.25))  # pöytälauta
	# Rivit: makkara z = 0.12, kala z = -0.12; sarakkeet = haukkuja 0..3, ruoka pitkittäin X:ään (-Z -> +X).
	for k in 4:
		for j in 2:
			var f: Node3D = Ruoka.makkara() if j == 0 else Ruoka.savukala()
			add_child(f)
			f.position = Vector3(-0.42 + k * 0.28 + (0.075 if j == 0 else 0.11), 0.0 if j == 0 else 0.0, 0.1 - j * 0.2)
			f.rotation.y = -PI * 0.5  # -Z -> -X ... kärki vasemmalle
			var palat: Array = f.get_meta("palat")
			for i in k:
				(palat[i] as Node3D).visible = false
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("RUOKA_KUVAT kuva " + out + "/" + name + ".png")


func _run() -> void:
	await _shot("ruoka_vino", Vector3(0, 0.45, 0.7), Vector3(0, 0, 0), 45.0)
	await _shot("ruoka_ylhaalta", Vector3(0, 0.9, 0.001), Vector3(0, 0, 0), 45.0)
	await _shot("makkara_lahi", Vector3(-0.33, 0.1, 0.32), Vector3(-0.33, 0, 0.1), 40.0)
	await _shot("kala_lahi", Vector3(-0.31, 0.08, 0.15), Vector3(-0.31, 0, -0.1), 45.0)
	await _shot("kala_haukattu", Vector3(0.3, 0.07, 0.02), Vector3(0.14, 0, -0.1), 45.0)
	await _shot("makkara_haukattu", Vector3(0.2, 0.07, 0.22), Vector3(0.035, 0, 0.1), 40.0)
	get_tree().quit()
