extends Node3D
## Iho ja kankaat OpenGL-piirrolla (selainversio ja asetusten vaihtoehto "gl_compatibility", V-601). OpenGL lukee verkon
## tavu- ja puolitarkasta kanavasta vain ensimmäiset luvut, ja puuttuva alfa on 1: varjostin tummensi koko ihon suun
## sisäpinnaksi, ja verkkarien raita täytti puvun. Tarkistaa kasvojen ja käsien valoisuuden ja verkkatakin värin; lähikuvassa
## pisamat ja avoin suu. Ajo (sama Vulkanilla ilman valitsinta):
## godot --path . --rendering-method gl_compatibility tools/testit/iho_opengl.tscn -- <kansio>

const Looks := preload("res://scripts/looks.gd")

var vikoja := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://iho_opengl"
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.2, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	var hahmot := []
	for i in 3:
		var c: Node3D = Looks.make(self, [Looks.ARTO, Looks.SINIKKA, Looks.player()][i])
		c.position.x = (i - 1) * 0.75
		c.play("Idle", 0.0)
		hahmot.append(c)
	for f in 20:
		await get_tree().process_frame
	cam.look_at_from_position(Vector3(0, 1.4, -2.6), Vector3(0, 1.2, 0))
	RenderingServer.render_loop_enabled = true
	for f in 3:
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/iho_%s.png" % [out, RenderingServer.get_current_rendering_method()])
	for i in 3:
		var c: Node3D = hahmot[i]
		var otsa: Vector3 = c.to_global(c.bone_position("Head")) + Vector3(0, 0.075, -0.1)
		for e: Array in [["kasvot", otsa], ["käsi", c.to_global(c.bone_position("hand_r"))]]:
			var p := cam.unproject_position(e[1])
			var s := 0.0
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					s += im.get_pixel(clampi(int(p.x) + dx, 0, im.get_width() - 1), clampi(int(p.y) + dy, 0, im.get_height() - 1)).get_luminance() / 25.0
			print("IHO %d %s: valoisuus %.2f kohdassa %s" % [i, e[0], s, p])
			if s < 0.3:
				vikoja += 1
				print("TESTI VIKA hahmo %d: %s on tumma (%.2f), %s" % [i, e[0], s, RenderingServer.get_current_rendering_method()])
	# Verkkatakki (pelaaja): kankaan perusväri on sininen, valkoista on vain raidoissa.
	var rinta: Vector3 = hahmot[2].to_global(hahmot[2].bone_position("spine_03")) + Vector3(0.09, 0, -0.12)
	var q := cam.unproject_position(rinta)
	var v := im.get_pixel(int(q.x), int(q.y))
	print("IHO verkkatakki %s kohdassa %s" % [v, q])
	if v.b < v.r * 1.5 or v.r > 0.4:
		vikoja += 1
		print("TESTI VIKA verkkatakki ei ole sininen: %s" % v)
	# Lähikuva: pisamat ja avoin suu.
	for i in 3:
		hahmot[i].queue_free()
	for i in 2:
		var c: Node3D = Looks.make(self, [Looks.MINTTU, Looks.ARTO][i])
		c.position.x = (i - 0.5) * 0.4
		c.play("Idle", 0.0)
		if i == 1 and c.get("ilmeet") != null:
			c.get("ilmeet").aseta("nauru", 1.0, true)
	RenderingServer.render_loop_enabled = false
	for f in 20:
		await get_tree().process_frame
	cam.look_at_from_position(Vector3(0, 1.62, -1.0), Vector3(0, 1.6, 0))
	RenderingServer.render_loop_enabled = true
	for f in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/lahi_%s.png" % [out, RenderingServer.get_current_rendering_method()])
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)
