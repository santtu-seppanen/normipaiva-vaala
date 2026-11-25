extends Node3D
## Kaikki Looks-hahmot (const-sanakirjat, joissa on pituus tai asu) riveinä edestä ja takaa, kolme kuvaa/rivi, sekä
## varoitusrivit (HAHMO-rivit: puuttuva luu, tyhjä verkko). tools/testit/aja.sh tscn tools/testit/hahmogalleria.tscn
const Looks := preload("res://scripts/looks.gd")
var out := "user://galleria"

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
	var names: Array = []
	var looks: Array = []
	var cm: Dictionary = (Looks as GDScript).get_script_constant_map()
	for k in cm:
		var v = cm[k]
		if v is Dictionary and (v.has("shirt") or v.has("model") or v.has("height")) and k != "OUTFITS":
			names.append(k)
			looks.append(v)
	for o in cm["OUTFITS"]:
		names.append("OUTFIT_" + str(o))
		looks.append(cm["OUTFITS"][o])
	print("HAHMOJA ", names.size())
	var per := 8
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30
	var page := 0
	for start in range(0, names.size(), per):
		var holder := Node3D.new()
		add_child(holder)
		var lab := []
		for i in range(start, mini(start + per, names.size())):
			var n := Node3D.new()
			n.position.x = (i - start - (per - 1) / 2.0) * 1.0
			holder.add_child(n)
			var c := Looks.make(n, looks[i])
			var l := Label3D.new()
			l.text = names[i].substr(0, 14)
			l.pixel_size = 0.0035
			l.position = Vector3(0, -0.12, 0.3)
			l.no_depth_test = true
			n.add_child(l)
			var ch = c
			if ch.skeleton == null:
				print("HAHMO ", names[i], " ei luustoa")
			elif ch.body_mi == null:
				print("HAHMO ", names[i], " ei vartalon verkkoa")
		for i in 5:
			await get_tree().process_frame
		cam.position = Vector3(0, 0.95, 8.5)
		cam.look_at(Vector3(0, 0.9, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/s%02d_etu.png" % [out, page])
		holder.rotation.y = PI
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/s%02d_taka.png" % [out, page])
		holder.queue_free()
		await get_tree().process_frame
		page += 1
	get_tree().quit()
