extends Node3D
## MPFB-hahmot kuvina: pelaaja edestä, sivulta, takaa ja eri animaatioissa sekä riviin kaikki ruumiintyypit.
## Ajo: tools/testit/aja.sh tscn tools/testit/mpfb_hahmot.tscn [ulos] [pelaaja|rivi|anim]

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")

var out := "user://mpfb"
var cam: Camera3D
var chars: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.8, 0.82, 0.88)
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.45, 0.5, 0.4))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 30.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("MPFB kuva " + out + "/" + name + ".png")


func _run() -> void:
	var mode := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else "pelaaja"
	if mode == "pelaaja":
		var c = Looks.make(self, Looks.player())
		chars.append(c)
		for i in 8:
			await get_tree().process_frame
		await _shot("pelaaja_edesta", Vector3(0, 1.1, -3.2), Vector3(0, 0.95, 0))
		await _shot("pelaaja_sivulta", Vector3(3.2, 1.1, 0), Vector3(0, 0.95, 0))
		await _shot("pelaaja_takaa", Vector3(0, 1.1, 3.2), Vector3(0, 0.95, 0))
		await _shot("pelaaja_kasvot", Vector3(0.0, 1.62, -0.9), Vector3(0, 1.58, 0), 28.0)
		for an in ["Walk", "Sprint", "Sitting_Idle", "Interact", "Dance", "Crouch_Idle"]:
			if c.anim.has_animation(an):
				c.play(an, 0.0)
				c.anim.seek(0.4, true)
				c.refresh_pose()
				await _shot("pelaaja_" + an, Vector3(2.4, 1.0, -2.4), Vector3(0, 0.9, 0), 32.0)
	elif mode == "maa":
		# Jalkapohja vs maa (y = 0): alin jalan pinnan piste, minimi vaiheista, per ruumiintyyppi (mittakaava 1).
		# Tulos = korjaus nykyiseen Character.SOLE-nostoon (mpfb_rig.gd SOLE; hahmo on jo nostettu): uusi arvo = SOLE + tulos,
		# 0 = kohdallaan. Ryhmät: "" Idle/Walk/Dance/Interact, Jog, Sprint, Crouch.
		for kind in preload("res://scripts/mpfb_rig.gd").KINDS:
			var look := {"mpfb_kind": kind, "height": float(preload("res://scripts/mpfb_rig.gd").HEIGHT[kind]), "shoe": "lenkkari"}
			var c = Looks.make(self, look)
			for i in 3:
				await get_tree().process_frame
			var res := {}
			for an in ["Idle", "Walk", "Jog_Fwd", "Sprint", "Interact", "Dance", "Crouch_Idle", "Sitting_Idle"]:
				if not c.anim.has_animation(an):
					continue
				var lo_all := 99.0
				for ph in [0.1, 0.35, 0.6, 0.85, 1.1, 1.35]:
					c.play(an, 0.0)
					c.anim.seek(ph, true)
					c.refresh_pose()
					for q in Pose.limb_points(c, self, ["foot_l", "foot_r", "ball_l", "ball_r"]):
						lo_all = minf(lo_all, q.y)
				res[an] = snappedf(-lo_all, 0.001)
			print("MPFB maa ", kind, " nosto ", res)
			c.queue_free()
	elif mode == "rivi":
		var looks := [
			{"height": 1.8, "belly": 0.0}, {"height": 1.8, "belly": 0.8, "shirt": Color(0.6, 0.1, 0.1)},
			{"height": 1.78, "bulk": -0.5, "shirt": Color(0.2, 0.5, 0.3), "hair": "Hair_Long", "hair_color": Color(0.8, 0.65, 0.3)},
			{"height": 1.66, "model": "female", "shirt": Color(0.3, 0.6, 0.6), "hair": "Hair_Buns", "hair_color": Color(0.5, 0.2, 0.1)},
			{"height": 1.72, "model": "female", "bulk": 0.5, "shirt": Color(0.9, 0.85, 0.95), "hair": "Hair_Long", "hair_color": Color(0.05, 0.04, 0.04)},
		]
		for i in looks.size():
			var holder := Node3D.new()
			holder.position = Vector3((i - 2) * 0.9, 0, 0)
			add_child(holder)
			var l: Dictionary = looks[i]
			Looks.make(holder, l)
		for i in 8:
			await get_tree().process_frame
		await _shot("rivi", Vector3(0, 1.1, -6.0), Vector3(0, 0.9, 0), 32.0)
	get_tree().quit()
