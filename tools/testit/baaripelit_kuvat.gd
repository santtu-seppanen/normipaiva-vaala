extends Node3D
## Kuppiloiden jukeboksi, pajatso ja hedelmäpeli (scripts/baaripelit.gd) läheltä hämärässä huoneessa: edestä, viistosti ja lähikuvat.
## Tarkistaa, että kone on lattian ja seinän rajoissa ja verkko on kohtuullinen.
## Ajo: tools/testit/aja.sh tscn tools/testit/baaripelit_kuvat.tscn [kansio] [--kone=jukeboksi]

const Baaripelit := preload("res://scripts/baaripelit.gd")
const KUVAT := {
	"jukeboksi": {"edesta": [Vector3(0, 0.95, 2.3), Vector3(0, 0.64, 0.3), 40.0], "viisto": [Vector3(1.3, 1.35, 1.9), Vector3(0, 0.62, 0.3), 40.0],
		"lasi": [Vector3(0.25, 0.95, 1.35), Vector3(0.05, 0.62, 0.35), 40.0], "laput": [Vector3(0.1, 1.15, 1.1), Vector3(0.05, 0.98, 0.4), 40.0],
		"sivu": [Vector3(2.2, 0.8, 0.3), Vector3(0, 0.62, 0.3), 40.0], "etaa": [Vector3(-1.5, 2.6, 4.6), Vector3(0, 0.7, 0.3), 45.0]},
	"pajatso": {"edesta": [Vector3(0, 1.45, 1.7), Vector3(0, 1.42, 0.1), 40.0], "viisto": [Vector3(1.0, 1.6, 1.3), Vector3(0, 1.4, 0.1), 40.0],
		"vasen": [Vector3(-1.1, 1.3, 1.2), Vector3(0, 1.4, 0.1), 40.0], "lauta": [Vector3(0.1, 1.5, 0.8), Vector3(0.0, 1.42, 0.15), 45.0],
		"etaa": [Vector3(-1.5, 2.6, 4.6), Vector3(0, 1.2, 0.2), 45.0]},
	"hedelmapeli": {"edesta": [Vector3(0, 1.3, 2.9), Vector3(0, 0.95, 0.2), 40.0], "viisto": [Vector3(1.4, 1.7, 2.0), Vector3(0, 0.95, 0.2), 45.0],
		"sivu": [Vector3(2.6, 1.0, 0.3), Vector3(0, 0.95, 0.25), 42.0], "etaa": [Vector3(-1.5, 2.6, 4.6), Vector3(0, 1.0, 0.2), 45.0]}}
const RAJA := 60000  # kolmiota

var vikoja := 0


func _ready() -> void:
	var out := "user://baaripelit_kuvat"
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kone="):
			vain = a.trim_prefix("--kone=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.04, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.75, 0.7)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	for p in [Vector3(-1.8, 2.7, 2.2), Vector3(2.2, 2.7, 2.6)]:
		var l := OmniLight3D.new()
		l.position = p
		l.omni_range = 8.0
		l.light_energy = 0.9
		l.light_color = Color(1.0, 0.86, 0.68)
		l.shadow_enabled = true
		add_child(l)
	_levy(Vector3(8, 0.1, 8), Vector3(0, -0.05, 4), Color(0.42, 0.28, 0.18))
	_levy(Vector3(8, 3, 0.1), Vector3(0, 1.5, -0.05), Color(0.36, 0.22, 0.13))
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for kone: String in KUVAT:
		if vain != "" and vain != kone:
			continue
		var t0 := Time.get_ticks_msec()
		var m: Node3D = ({"jukeboksi": Baaripelit.jukeboksi, "pajatso": Baaripelit.pajatso, "hedelmapeli": Baaripelit.hedelmapeli}[kone] as Callable).call(self)
		_mitat(kone, m, Time.get_ticks_msec() - t0)
		for k: String in KUVAT[kone]:
			var o: Array = KUVAT[kone][k]
			cam.fov = o[2]
			cam.look_at_from_position(o[0], o[1])
			await _kuva("%s/%s_%s.png" % [out, kone, k])
		m.free()
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _levy(koko: Vector3, at: Vector3, vari: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	(mi.mesh as BoxMesh).size = koko
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	mi.material_override = m
	mi.position = at
	add_child(mi)


## Kone ei mene seinän (z < 0) eikä lattian (y < 0) sisään, ja törmäyslaatikko kattaa sen etupinnan.
func _mitat(kone: String, m: Node3D, ms: int) -> void:
	var kolmioita := 0
	var pintoja := 0
	var raja := AABB()
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		pintoja += mi.mesh.get_surface_count()
		kolmioita += mi.mesh.get_faces().size() / 3
		var a := m.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		raja = a if raja.size == Vector3.ZERO else raja.merge(a)
	print("BAARI %s: %d ms, %d kolmiota, %d pintaa, rajat %s" % [kone, ms, kolmioita, pintoja, raja])
	if raja.position.z < -0.001 or raja.position.y < -0.001:
		_vika("%s menee seinän tai lattian sisään: %s" % [kone, raja.position])
	var cs := m.find_children("*", "CollisionShape3D", true, false)
	if cs.is_empty() or raja.end.z > ((cs[0] as CollisionShape3D).shape as BoxShape3D).size.z + 0.03:
		_vika("%s: törmäyslaatikko ei kata etupintaa (%.2f)" % [kone, raja.end.z])
	if kolmioita > RAJA:
		_vika("%s: %d kolmiota, raja %d" % [kone, kolmioita, RAJA])


func _vika(s: String) -> void:
	vikoja += 1
	print("TESTI VIKA ", s)


func _kuva(polku: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(polku)
