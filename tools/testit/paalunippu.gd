extends Node3D
## EU-mittauksen merkkipaalut (merkkipaalut.gd): paalut maassa ja nippu selässä. Mittaa kävelyn, juoksun ja seisomisen läpi, ettei
## nippu eikä köysi mene vartalon, raajojen tai pään sisään, ja kuvaa edestä, sivulta, takaa ja läheltä.
## Ajo: aja.sh tscn tools/testit/paalunippu.tscn [kuvakansio]. Rivit PN.

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Paalut := preload("res://scripts/merkkipaalut.gd")
const RAAJAT := ["thigh_l", "thigh_r", "calf_l", "calf_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r"]
const ASENNOT := ["Idle", "Walk", "Sprint", "Idle_Talking"]

var _out := ""
var _cam: Camera3D
var vikoja := 0


func _ok(on: bool, t: String) -> void:
	if on:
		print("PN OK ", t)
	else:
		vikoja += 1
		print("TESTI VIKA ", t)


func _kuva(nimi: String, mista: Vector3, minne: Vector3, fov := 30.0) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(mista, minne)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


## Suurin läpimeno (m, positiivinen = sisällä): pinnan piste nipun särmiön sisällä tai köyden sisällä.
func _lapi(ch: Node3D, n: Node3D, luut: Array) -> Array:
	var nippu: Node3D = n.get_node("Nippu")
	var pahin := [-INF, Vector3.ZERO]
	for p in Pose.limb_points(ch, nippu, luut, 0, null, null, true):
		var q := Vector3(absf(p.x) - 0.060, absf(p.y) - Paalut.PITUUS / 2.0 - 0.02, absf(p.z - 0.022) - 0.0225)
		var d := -maxf(q.x, maxf(q.y, q.z))
		if d > pahin[0]:
			pahin = [d, p]
	return pahin


func _koysi_lapi(ch: Node3D, n: Node3D, luut: Array) -> float:
	var pahin := -INF
	var pts := Pose.limb_points(ch, n, luut, 0, null, null, true)
	for k: Vector3 in n.get_meta("koysi"):  # köyden keskilinja: pinnan piste köyden sisällä
		for p in pts:
			pahin = maxf(pahin, 0.0045 - p.distance_to(k))
	return pahin


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.72, 0.80)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var au := DirectionalLight3D.new()
	au.rotation_degrees = Vector3(-42, 130, 0)
	au.shadow_enabled = true
	add_child(au)
	var maa := MeshInstance3D.new()
	maa.mesh = PlaneMesh.new()
	(maa.mesh as PlaneMesh).size = Vector2(12, 12)
	maa.material_override = StandardMaterial3D.new()
	maa.material_override.albedo_color = Color(0.42, 0.50, 0.28)
	add_child(maa)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	# Paalut maassa ja puomitusnauha.
	for i in 4:
		var p := Paalut.paalu(i == 0, true, i)
		p.position = Vector3(3.0 + i * 0.35, -0.10, 0.0)
		p.rotation = Vector3(0.02 * i, 0.4 * i, 0.03)
		add_child(p)
	var nauha := PackedVector3Array()
	for i in 13:
		var t := i / 12.0
		nauha.append(Vector3(2.4 + 2.4 * t, 0.86 - 0.10 * sin(PI * t), 0.35))
	add_child(Paalut.puomitusnauha(nauha))
	for asu: String in ["tuulipuku", "tyovaatteet"]:
		var vanha := Looks.outfit
		var ch: Node3D = Looks.make(self, Looks.player(asu))
		Looks.outfit = vanha
		ch.position = Vector3(-1.5 if asu == "tyovaatteet" else 0.0, 0, 0)
		ch.play("Walk", 0.0)
		for i in 7:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		var n: Node3D = Paalut.selkaan(ch)
		print("PN %s nipun teko %d ms" % [asu, Time.get_ticks_msec() - t0])
		if DisplayServer.get_name() == "headless":
			continue
		for a: String in ASENNOT:
			ch.play(a, 0.0)
			var pit: float = ch.anim.current_animation_length
			var pahin := {}
			for k in 12:
				ch.anim.seek(pit * k / 12.0, true)
				ch.refresh_pose()
				(n.get_parent() as Node3D).transform = ch.skeleton.get_bone_global_pose(ch.skeleton.find_bone("spine_03"))
				for r: Array in [["vartalo", ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"]], ["pää", ["Head", "neck_01"]], ["raajat", RAAJAT]]:
					var d := _lapi(ch, n, r[1])
					if not pahin.has(r[0]) or d[0] > pahin[r[0]][0]:
						pahin[r[0]] = d + [k]
				var kd := _koysi_lapi(ch, n, ["spine_01", "spine_02", "spine_03", "upperarm_l", "lowerarm_l"])
				if not pahin.has("köysi") or kd > pahin["köysi"][0]:
					pahin["köysi"] = [kd, Vector3.ZERO, k]
			# Köysi on pehmeä ja kireällä paitaa vasten: juostessa kangas nousee köyteen enintään köyden puolikkaan (4,5 mm) verran,
			# eli köyden keskilinja ei koskaan mene pinnan alle. Paalut, naru, pää ja raajat eivät saa osua ollenkaan.
			for r: String in pahin:
				_ok(pahin[r][0] < (0.0045 if r == "köysi" else 0.0005), "%s %s: %s ja nippu %.1f mm irti (vaihe %d, %s)" % [asu, a, r, -1000.0 * pahin[r][0], pahin[r][2], pahin[r][1].snapped(Vector3.ONE * 0.01)])
		if _out != "":
			DirAccess.make_dir_recursive_absolute(_out)
			ch.set_process(false)
			for a: Array in [["Idle", 0.3], ["Walk", 0.5], ["Sprint", 0.35]]:
				ch.play(a[0], 0.0)
				ch.anim.seek(ch.anim.current_animation_length * a[1], true)
				ch.refresh_pose()
				var o: Vector3 = ch.position
				var nm := "%s_%s%d_" % [asu, String(a[0]).to_lower(), int(a[1] * 10)]
				await _kuva(nm + "taka", o + Vector3(0.8, 1.5, 4.2), o + Vector3(0, 1.08, 0))
				if a[0] != "Walk":
					await _kuva(nm + "etu", o + Vector3(-1.0, 1.5, -4.1), o + Vector3(0, 1.08, 0))
				await _kuva(nm + "sivu", o + Vector3(4.2, 1.3, 0.3), o + Vector3(0, 1.08, 0))
				if a[0] == "Idle":
					await _kuva(nm + "lahi", o + Vector3(0.8, 1.7, 1.3), o + Vector3(0.05, 1.35, 0.1), 38.0)
	if _out != "" and DisplayServer.get_name() != "headless":
		await _kuva("paalut", Vector3(3.5, 1.1, 2.6), Vector3(3.5, 0.62, 0), 38.0)
		await _kuva("paalut_lahi", Vector3(3.15, 1.15, 0.75), Vector3(3.15, 0.95, 0), 40.0)
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)
