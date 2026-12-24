extends Node3D
## Kuljettajien ote ratista (Vehicles.kadet_rattiin) ilman koria: joka mallin kuljettaja, ratti ja istuinkorkeus. Kuvat vasemmalta
## edestä, edestä ja ylhäältä yhteen kuvaan, ratin ja vartalon läpimeno (Asento.solids) sekä kestot.
## tools/testit/aja.sh tscn tools/testit/ratti_kuvat.tscn [--malli=lada,rekka] [--lod=0] (verkkojen kevennyksen raja pikseleinä,
## 0 = täysi tarkkuus: erottaa kevennyksen aiheuttaman läpitulon asennon viasta)

const Vehicles := preload("res://scripts/vehicles.gd")
const Looks := preload("res://scripts/looks.gd")
const Asento := preload("res://tools/testit/asento.gd")
const B := preload("res://scripts/build.gd")

var cam := Camera3D.new()


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.72, 0.85)
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	cam.fov = 28.0
	add_child(cam)
	_run()


func _run() -> void:
	var out := "."
	var mallit: Array = Vehicles.ISTUIMET.keys()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
		if a.begins_with("--malli="):
			mallit = Array(a.trim_prefix("--malli=").split(","))
		if a.begins_with("--lod="):
			get_viewport().mesh_lod_threshold = a.trim_prefix("--lod=").to_float()
	DirAccess.make_dir_recursive_absolute(out)
	var viat := 0
	for malli: String in mallit:
		var auto := Node3D.new()
		add_child(auto)
		var hub: Vector3 = Vehicles.ISTUIMET[malli].ratti
		Vehicles.ohjauspyora(auto, hub, Vehicles.ISTUIMET[malli].get("ratti_r", Vehicles.RATTI_R), B.mat(Color(0.12, 0.12, 0.13)), 0.3)
		var t := Time.get_ticks_usec()
		var ch: Node3D = Vehicles.kuski(auto, malli, Looks.TAXI_DRIVER if malli != "kirjastoauto" else Looks.PENTTI)
		print("RATTI %s: kuski %d ms" % [malli, (Time.get_ticks_usec() - t) / 1000])
		for i in 3:
			await get_tree().process_frame
		viat += Asento.solids(ch, auto, 1.0)
		var img: Image = null
		var suunnat := [Vector3(-1.5, 0.45, -1.3), Vector3(0.0, 0.5, -2.0), Vector3(-0.3, 1.9, 0.5)]
		for i in suunnat.size():
			cam.look_at_from_position(hub + suunnat[i], hub + Vector3(0, 0, 0.1))
			for k in 2:
				await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").piirra(self)
			var s := get_viewport().get_texture().get_image()
			var kork := s.get_height()
			if img == null:
				img = Image.create(kork * 3, kork, false, s.get_format())
			img.blit_rect(s, Rect2i((s.get_width() - kork) / 2, 0, kork, kork), Vector2i(kork * i, 0))
		img.save_png(out + "/ratti_" + malli + ".png")
		auto.queue_free()
	print("TESTI %s kuljettajien ote ratista (%d läpimenoa)" % ["OK" if viat == 0 else "VIKA", viat])
	get_tree().quit()
