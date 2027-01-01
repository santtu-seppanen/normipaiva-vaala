extends Node3D
## Halkopinon kuvat (scripts/halkopino.gd): mökin pino edestä, päädystä, ylhäältä ja läheltä sekä Santun kasvava pino.
## aja.sh tscn tools/testit/halkopino_kuvat.tscn

const B := preload("res://scripts/build.gd")
const Halkopino := preload("res://scripts/halkopino.gd")


func _ready() -> void:
	var out := "user://halkopino_kuvat"
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(20, 0.1, 20)), Vector3(0, -0.05, 0), Color(0.36, 0.4, 0.24))
	var t0 := Time.get_ticks_usec()
	var pino := Halkopino.pino(1.62, 1.25, {"siemen": 62})
	pino.position.x = -0.44
	print("HALKO pino rakennettu %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	add_child(pino)
	var mi := pino.get_child(0) as MeshInstance3D
	print("HALKO kolmioita %d, mitat %s" % [mi.mesh.surface_get_array_len(0) / 3, mi.mesh.get_aabb()])
	var avoin := MeshInstance3D.new()  # aloitettu osa, josta otetaan (mokki.gd halkoja)
	avoin.position.x = 0.39
	avoin.material_override = B.vcol_srgb_mat()
	add_child(avoin)
	for z: float in [-0.12, 0.12]:
		B.mesh(self, B.cyl(0.045, 0.045, 0.8, 8), Vector3(0.84, 0.045, z), Halkopino.KAARNA.darkened(0.2), Vector3(0, 0, 90))
	t0 = Time.get_ticks_usec()
	avoin.mesh = Halkopino.aloitettu(30)
	print("HALKO aloitettu 30 kpl %.1f ms, tilaa %d" % [(Time.get_ticks_usec() - t0) / 1000.0, Halkopino.aloitettu_tilaa()])
	for i in 23:  # Santun kasvava pino kesken
		var lg := Halkopino.halko(i)
		lg.position = Vector3(3.0 - 0.55 + (i % 10) * 0.122, 0.01 + (i / 10) * Halkopino.RIVI, 0)
		add_child(lg)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	for k in [["edesta", Vector3(0.3, 1.3, 3.4), Vector3(0, 0.6, 0)], ["lahelta", Vector3(0.1, 0.9, 1.25), Vector3(0.0, 0.7, 0)],
			["paady", Vector3(-3.0, 1.2, 1.6), Vector3(-0.6, 0.6, 0)], ["ylhaalta", Vector3(1.2, 3.2, 1.6), Vector3(0, 0.8, 0)],
			["santtu", Vector3(3.0, 0.9, 1.7), Vector3(3.0, 0.12, 0)]]:
		cam.look_at_from_position(k[1], k[2])
		for i in 4:
			await load("res://tools/testit/ruutu.gd").piirra(self)
		get_viewport().get_texture().get_image().save_png(out.path_join("halko_%s.png" % k[0]))
	cam.look_at_from_position(Vector3(0.9, 1.3, 2.7), Vector3(0.45, 0.55, 0))
	for n in [0, 5, 20, 30, 50]:
		avoin.mesh = Halkopino.aloitettu(n)
		for i in 4:
			await load("res://tools/testit/ruutu.gd").piirra(self)
		get_viewport().get_texture().get_image().save_png(out.path_join("halko_avoin_%02d.png" % n))
	print("HALKO kuvat %s" % out)
	get_tree().quit()
