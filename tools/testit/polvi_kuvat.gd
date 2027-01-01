extends Node3D
## Polvistujan takajalka (Fixing_Kneeling, V-946): jalkaterän alin piste ja polven alin piste maahan nähden animaation eri kohdissa sekä kuvat
## sivulta. Ajo: tools/testit/aja.sh tscn tools/testit/polvi_kuvat.tscn. Vika: kenkä tai polvi yli RAJA m maan sisällä tai koko jalka ilmassa.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const RAJA := 0.025
const AJAT := [0.0, 0.4, 0.8, 1.3, 1.8, 2.6, 3.4, 4.2, 4.8]


func _ready() -> void:
	var out := "user://polvi"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.6, 0.66, 0.7)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.light_energy = 0.8
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(8, 0.02, 8)), Vector3(0, -0.01, 0), Color(0.45, 0.5, 0.38))
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	var vikoja := 0
	var rasva: GDScript = load("res://scripts/rasvanappi_game.gd")
	for q: Array in [["pelaaja", Looks.player()], ["nainen", rasva.real_look("katja")]]:
		var c := Looks.make(self, q[1])
		c.play("Fixing_Kneeling", 0.0)
		for i in 4:
			await get_tree().process_frame
		for t: float in AJAT:
			c.anim.speed_scale = 0.0
			c.anim.seek(t, true)
			for i in 3:
				await get_tree().process_frame
			var rivi := "POLVI %s t %.1f" % [q[0], t]
			for lr: String in ["_l", "_r"]:
				var ala := INF
				for p: Vector3 in Pose.limb_points(c, self, ["foot" + lr, "ball" + lr]):
					ala = minf(ala, p.y)
				var sa := INF
				var po := INF  # polvi: 14 cm:n päässä polvinivelestä
				var nivel: Vector3 = c.to_global(c.bone_position("calf" + lr))
				for p: Vector3 in Pose.limb_points(c, self, ["calf" + lr, "thigh" + lr]):
					sa = minf(sa, p.y)
					if p.distance_to(nivel) < 0.14:
						po = minf(po, p.y)
				rivi += "  kenkä%s %.3f sääri%s %.3f polvi%s %.3f" % [lr, ala, lr, sa, lr, po]
				if lr == "_r":
					rivi += " (päkiä %.3f nilkka %.3f polvinivel %.3f lonkka %.3f)" % [c.to_global(c.bone_position("ball_r")).y, c.to_global(c.bone_position("foot_r")).y, nivel.y, c.to_global(c.bone_position("thigh_r")).y]
				if minf(ala, sa) < -RAJA:
					vikoja += 1
					print("TESTI VIKA %s t %.1f: %s %.1f cm maan sisällä" % [q[0], t, lr, -minf(ala, sa) * 100.0])
				if t > 1.2 and t < 3.0 and lr == "_r" and minf(ala, sa) > 0.03:
					vikoja += 1
					print("TESTI VIKA %s t %.1f: polvistujan jalka %.1f cm ilmassa" % [q[0], t, minf(ala, sa) * 100.0])
			print(rivi)
			if t in [1.3, 2.6]:
				for k: Array in [["oikea", Vector3(2.6, 0.5, -0.2)], ["taka", Vector3(0.7, 0.45, 2.5)]]:
					cam.look_at_from_position(k[1], Vector3(0, 0.42, 0))
					await get_tree().process_frame
					await Ruutu.kuva(self, "%s/%s_%s_%d.png" % [out, q[0], k[0], roundi(t * 10.0)])
		c.queue_free()
		await get_tree().process_frame
	print("POLVI vikoja ", vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)
