extends Node3D
## Videokamera (videokamera.gd) yksin neljästä suunnasta, kolmen kuvaajan kädessä ja mopon tangossa. Mittaa sormien ja kämmenen
## läpimenon rungosta, raon runkoon ja ranteen etäisyyden otteen tavoitteesta.
## Ajo: tools/testit/aja.sh tscn tools/testit/videokamera_kuvat.tscn [-- --osa=kamera|kasi|mopo]

const Looks := preload("res://scripts/looks.gd")
const Videokamera := preload("res://scripts/videokamera.gd")
const Pose := preload("res://scripts/pose.gd")
const Mopo := preload("res://scripts/mopo.gd")

const HAHMOT := {
	"kimmo": {"kuka": "kimmo", "shirt": Color(0.15, 0.15, 0.17), "pants": Color(0.25, 0.3, 0.45), "jeans": true, "shoes": Color(0.9, 0.9, 0.88), "hair": "Hair_Long",
		"hair_color": Color(0.3, 0.22, 0.14), "long_hair": true, "height": 1.8},
	"mies": {"shirt": Color(0.3, 0.42, 0.3), "pants": Color(0.2, 0.22, 0.3), "jeans": true, "hair": "Hair_Buzzed", "hair_color": Color(0.35, 0.25, 0.15), "height": 1.74, "bulk": 0.5},
	"nainen": {"shirt": Color(0.6, 0.25, 0.3), "pants": Color(0.2, 0.22, 0.3), "jeans": true, "hair": "Hair_Long", "hair_color": Color(0.5, 0.35, 0.2), "female": true, "height": 1.66}}

var _out := "user://videokamera"
var _cam: Camera3D
var vikoja := 0


func _ready() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.6, 0.66, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	_cam = Camera3D.new()
	_cam.near = 0.02
	add_child(_cam)
	_cam.current = true
	if osa in ["", "kamera"]:
		var k := Videokamera.tee(self)
		k.position = Vector3(0, 1.0, 0)
		Videokamera.rec(k, true)
		for s: Array in [["edesta", Vector3(-0.34, 0.16, -0.42)], ["oikea", Vector3(0.5, 0.12, -0.1)], ["takaa", Vector3(0.26, 0.2, 0.42)], ["vasen", Vector3(-0.52, 0.08, 0.02)]]:
			await _kuva("kamera_" + str(s[0]), k.position + (s[1] as Vector3), k.position + Vector3(0, 0.01, 0), 32.0)
		k.queue_free()
	if osa in ["", "kasi"]:
		for nimi: String in HAHMOT:
			var ch := Looks.make(self, HAHMOT[nimi])
			ch.play("Idle", 0.0)
			await _odota(10)
			Videokamera.anna(ch)
			for i in 20:
				Videokamera.asento(ch)
				await get_tree().process_frame
			_mittaa(ch, nimi)
			var c: Vector3 = ch.to_global((ch.get_meta("videokamera") as Node3D).position)
			for s: Array in [["edesta", Vector3(-0.35, 0.05, -1.0)], ["oikea", Vector3(0.95, 0.1, -0.15)], ["vasen", Vector3(-0.95, 0.0, -0.1)], ["takaa", Vector3(0.6, 0.35, 0.8)]]:
				await _kuva("%s_%s" % [nimi, s[0]], c + (s[1] as Vector3), c + Vector3(0, -0.06, 0.08), 40.0, ch)
			await _kuva("%s_kasi_oikea" % nimi, c + Vector3(0.42, 0.1, -0.12), c, 38.0, ch)
			await _kuva("%s_kasi_alta" % nimi, c + Vector3(-0.3, -0.3, -0.25), c, 38.0, ch)
			ch.queue_free()
			await _odota(2)
	if osa in ["", "mopo"]:
		var mp := Mopo.new()
		add_child(mp)
		mp.set_physics_process(false)
		await _odota(10)
		mp.set_kamera(true, true)
		for i in 4:
			mp._pose_rider()  # fysiikka on pois: kädet kahvoille käsin
			await get_tree().process_frame
		var kam: Node3D = mp._kamera
		var c := kam.global_position
		for s: Array in [["edesta", Vector3(-0.5, 0.35, -0.8)], ["takaa", Vector3(0.45, 0.45, 0.75)]]:
			await _kuva("mopo_" + str(s[0]), c + (s[1] as Vector3), c, 40.0)
	print("VIDEOKAMERA vikoja %d" % vikoja)
	print("TESTI valmis")
	get_tree().quit()


func _mittaa(ch: Node3D, nimi: String) -> void:
	var cam: Node3D = ch.get_meta("videokamera")
	for lr: String in ["_r", "_l"]:
		var rivi := []
		var syvin := 0.0
		for osa: String in ["hand", "thumb", "index", "middle", "ring", "pinky"]:
			var luut := []
			for i in ch.skeleton.get_bone_count():
				var bn: String = ch.skeleton.get_bone_name(i)
				if bn.begins_with(osa) and bn.ends_with(lr):
					luut.append(bn)
			var s := 0.0
			var rako := INF
			for q in Pose.limb_points(ch, ch, luut):
				var p: Vector3 = cam.transform.affine_inverse() * q
				s = maxf(s, Videokamera.syvyys(p))
				rako = minf(rako, Vector2(p.x, p.y).length() - Videokamera.OTE_R)
			syvin = maxf(syvin, s)
			rivi.append("%s %.1f/%.1f" % [osa, s * 1000.0, rako * 1000.0])
		var ero := Videokamera.ranteen_ero(ch, lr)
		print("VIDEOKAMERA %s%s: sisällä/rako mm: %s; ranne tavoitteesta %.1f mm" % [nimi, lr, ", ".join(rivi), ero * 1000.0])
		if syvin > Videokamera.PAINUMA:
			vikoja += 1
			print("TESTI VIKA %s%s: käsi %.1f mm kameran rungon sisällä" % [nimi, lr, syvin * 1000.0])
		if ero > 0.02:
			vikoja += 1
			print("TESTI VIKA %s%s: ranne %.1f mm irti otteesta" % [nimi, lr, ero * 1000.0])
	var lapi := Videokamera.hihnan_lapi(ch)
	print("VIDEOKAMERA %s: käsi hihnan läpi %.1f mm (alle 0 = hihnan alla)" % [nimi, lapi * 1000.0])
	if lapi > 0.0:
		vikoja += 1
		print("TESTI VIKA %s: käden iho tulee %.1f mm hihnan läpi" % [nimi, lapi * 1000.0])


func _odota(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String, paikka: Vector3, kohde: Vector3, fov: float, ch: Node3D = null) -> void:
	_cam.position = paikka
	_cam.look_at(kohde)
	_cam.fov = fov
	for i in 4:
		if ch != null:
			Videokamera.asento(ch)
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("vk_%s.png" % nimi))
