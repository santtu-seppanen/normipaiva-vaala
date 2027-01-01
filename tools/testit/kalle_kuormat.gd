extends Node3D
## Korpi-Kallen kuormat olalla ja selässä (#162, scripts/kalle_kuorma.gd): pelaajan hahmo
## seisoo ja kävelee kuorman kanssa. Mittaa olkapään, kaulan ja pään luut (malliavaruus, spine_03:n suhteen) ja kuorman
## pinnan etäisyyden pään keskeltä ("TESTI VIKA", jos kuorma menee päähän). Kuvat edestä, sivulta, takaa ja ylhäältä.
## aja.sh tscn tools/testit/kalle_kuormat.tscn

const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")
const Kuorma := preload("res://scripts/kalle_kuorma.gd")
const Kanto := preload("res://scripts/kanto.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")

const PAA_R := 0.11  # pään säde (kallo ja korvat)

var out := "user://kalle_kuormat"
var cam: Camera3D
var vikoja := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(30, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.45, 0.5, 0.3))
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 35.0
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)


func _shot(tag: String, pos: Vector3, look: Vector3) -> void:
	cam.look_at_from_position(pos, look)
	await _frames(3)
	(await load("res://tools/testit/ruutu.gd").otos(self)).save_png(out.path_join(tag + ".png"))
	print("kuva ", tag)


## Luun paikka hahmon kehyksessä (c:n paikallinen, metreinä).
func _luu(c: Node3D, nimi: String) -> Vector3:
	var sk: Skeleton3D = c.skeleton
	var i := sk.find_bone(nimi)
	return c.to_local(sk.global_transform * sk.get_bone_global_pose(i).origin)


## Kuorman näkyvien meshien pisteiden lähin etäisyys pisteeseen p (globaali).
func _lahin(n: Node3D, p: Vector3) -> float:
	var best := INF
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		var arr: Array = m.mesh.surface_get_arrays(0)
		for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
			best = minf(best, (m.global_transform * v).distance_to(p))
	return best


func _run() -> void:
	for kind in ["kalle_sakki", "kalle_tynnyri"]:
		var c: Node3D = Looks.make(self, Looks.player())
		c.play("Idle", 0.0)
		await _frames(5)
		for nimi in ["spine_03", "neck_01", "Head", "clavicle_r", "upperarm_r", "upperarm_l"]:
			var sp := _luu(c, "spine_03")
			print("KK luu %s %s (spine_03:sta %s)" % [nimi, _luu(c, nimi), _luu(c, nimi) - sp])
		var load := Kuorma.tee(kind)
		Kanto.ota(c, kind, load)
		for anim in ["Idle", "Walk"]:
			c.play(anim, 0.0)
			var lahin := INF
			for f in 24:
				await get_tree().process_frame
				var head: Vector3 = c.skeleton.global_transform * c.skeleton.get_bone_global_pose(c.skeleton.find_bone("Head")).origin
				lahin = minf(lahin, _lahin(load, head + Vector3(0, 0.08, 0)))
			var e := (c.global_basis.inverse() * load.global_basis).get_euler()
			print("KK %s %s: kuorman kulma hahmon kehyksessä x %.1f° y %.1f° z %.1f°, origo %s" % [kind, anim, rad_to_deg(e.x),
				rad_to_deg(e.y), rad_to_deg(e.z), c.to_local(load.global_position) - _luu(c, "spine_03")])
			var ok := lahin > PAA_R
			if not ok:
				vikoja += 1
			print("%s %s %s: kuorman lähin piste %.3f m pään keskeltä (raja %.2f)" % ["KK OK" if ok else "TESTI VIKA", kind, anim, lahin, PAA_R])
			# Kädet kuormassa kiinni: lähin käden pinnan piste kuorman pinnasta.
			for lr: String in (["_r"] if kind == "kalle_sakki" else ["_l", "_r"]):
				var kasi := Pose.limb_points(c, self, ["hand" + lr, "index_01" + lr, "middle_01" + lr, "ring_01" + lr], 0)
				var d := INF
				for i in range(0, kasi.size(), 4):
					d = minf(d, _lahin(load, kasi[i]))
				if d > 0.02:
					vikoja += 1
				print("%s %s %s: käsi%s %.3f m kuormasta" % ["KK OK" if d <= 0.02 else "TESTI VIKA", kind, anim, lr, d])
			var lapi: int = Asento.solids(c, load)
			if lapi > 0:
				vikoja += 1
			print("%s %s %s: läpimenoja %d" % ["KK OK" if lapi == 0 else "TESTI VIKA", kind, anim, lapi])
			var y := 1.35
			await _shot("%s_%s_edesta" % [kind, anim], Vector3(0, y, -3.2), Vector3(0, y, 0))
			await _shot("%s_%s_sivu" % [kind, anim], Vector3(3.2, y, 0), Vector3(0, y, 0))
			await _shot("%s_%s_takaa" % [kind, anim], Vector3(-1.2, y + 0.4, 3.0), Vector3(0, y, 0))
			await _shot("%s_%s_ylhaalta" % [kind, anim], Vector3(0.01, 4.0, 0), Vector3(0, y, 0))
		c.queue_free()
		await _frames(2)
	print("KK kuormat: %d vikaa" % vikoja if vikoja > 0 else "KK kuormat: kaikki kunnossa")
	get_tree().quit()
