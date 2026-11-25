extends Node3D
## Jalkojen lähikuvat (kengät) edestä, sivulta ja ylhäältä. tools/testit/aja.sh tscn tools/testit/jalat_kuvat.tscn [-- kansio]
const Looks := preload("res://scripts/looks.gd")
var out := "user://jalat"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.76, 0.84)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -20, 0)
	add_child(sun)
	var cm: Dictionary = (Looks as GDScript).get_script_constant_map()
	var c = Looks.make(self, cm["ARTO"])
	var sk: Skeleton3D = c.skeleton
	for mi in c.model.find_children("*", "MeshInstance3D", true, false):
		if mi.visible:
			print("JALAT osa ", mi.name, " aabb ", mi.mesh.get_aabb(), " mat ", mi.mesh.surface_get_material(0))
	for b in ["foot_l", "foot_r", "ball_l", "ball_r"]:
		print("JALAT ", b, " ", c.bone_position(b))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30
	for i in 6:
		await get_tree().process_frame
	var views := {"etu": [Vector3(0, 0.15, -2.2), Vector3(0, 0.05, 0)], "sivu_l": [Vector3(-2.2, 0.15, 0), Vector3(0, 0.05, 0)],
		"sivu_r": [Vector3(2.2, 0.15, 0), Vector3(0, 0.05, 0)], "ylhaalta": [Vector3(0, 2.2, -0.01), Vector3(0, 0, 0)],
		"kaulus_etu": [Vector3(0, 1.5, -0.9), Vector3(0, 1.42, 0)], "kaulus_taka": [Vector3(0, 1.5, 0.9), Vector3(0, 1.42, 0)],
		"kaulus_vino": [Vector3(0.7, 1.55, -0.7), Vector3(0, 1.42, 0)]}
	for k in views:
		cam.position = views[k][0]
		cam.look_at(views[k][1])
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, k])
	get_tree().quit()
