extends Node3D
## Saaliskalat (scripts/kala3d.gd) rivissä kyljestä, selästä ja läheltä.
## Ajo: tools/testit/aja.sh tscn tools/testit/kalat_kuvat.tscn

const Kala := preload("res://scripts/kala3d.gd")


func _ready() -> void:
	var out := "user://kalat"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.62, 0.68)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.85, 0.92, 1.0)
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	var i := 0
	for l: String in Kala.LAJIT:
		var n := Node3D.new()
		add_child(n)
		Kala.luo(n, l, 0.9)
		# Kylki kameraan (+Z), pää vasemmalle ja selkä ylös.
		n.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, -1, 0))
		n.position = Vector3(0.45 + (i % 2) * 1.25 - 0.62, 0.72 - (i / 2) * 0.48, 0)
		i += 1
	for v: Array in [["kylki", Vector3(0, 0, 4.0), Vector3.ZERO], ["ylta", Vector3(0, 2.6, 3.0), Vector3.ZERO], ["lahi", Vector3(-0.2, 0.75, 1.9), Vector3(-0.2, 0.5, 0)]]:
		cam.look_at_from_position(v[1], v[2])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/kalat_%s.png" % [out, v[0]])
	get_tree().quit()
