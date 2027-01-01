extends Node3D
## Kaisuan karhotin traktorin perässä ilman tilaa (scripts/karhotin.gd, kaisua_ajoneuvo.gd): parkissa, nostettuna, työssä ja työajossa.
## Mittaa, että renkaat ovat maassa ja työssä olevat piikit juuri maan yllä, takana kulkevat piikit koholla ja kone irti traktorista.
## Kuvat myös edestä, päädystä ja ylhäältä, kuski ratissa. Ajo: tools/testit/aja.sh tscn tools/testit/karhotin_ajo.tscn

const Ajoneuvo := preload("res://scripts/kaisua_ajoneuvo.gd")
const Koneet := preload("res://scripts/kaisua_koneet.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")

var _out := "user://"
var _cam: Camera3D
var _viat := 0


func _ok(on: bool, t: String) -> void:
	print(("KA OK " if on else "TESTI VIKA ") + t)
	if not on:
		_viat += 1


func _kuva(nimi: String, kone: Node3D, mista: Vector3, minne: Vector3) -> void:
	var tf := Transform3D(Basis(Vector3.UP, kone.global_rotation.y), kone.global_position)
	_cam.look_at_from_position(tf * mista, tf * minne)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(nimi + ".png"))


## Piikkien kärjet maasta (m): [alin, ylin nostetuista].
func _piikit(parts: Dictionary) -> Array:
	var alin := INF
	var ylin := -INF
	for mmi: MultiMeshInstance3D in parts.varret:
		var v := (mmi.multimesh.mesh as Mesh).get_faces()
		for k in mmi.multimesh.instance_count:
			var t := mmi.global_transform * mmi.multimesh.get_instance_transform(k)
			var a := INF
			for i in range(0, v.size(), 7):
				a = minf(a, (t * v[i]).y)
			alin = minf(alin, a)
			ylin = maxf(ylin, a)
	return [alin, ylin]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.72, 0.8)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-48, 35, 0)
	l.shadow_enabled = true
	add_child(l)
	_cam = Camera3D.new()
	_cam.fov = 42
	add_child(_cam)
	_cam.current = true
	var maa := StaticBody3D.new()
	add_child(maa)
	maa.add_child(B.box_shape(Vector3(300, 1, 300), Vector3(0, -0.5, 0)))
	B.mesh(maa, B.boxm(Vector3(300, 0.02, 300)), Vector3(0, -0.01, 0), Color(0.40, 0.50, 0.25))
	# Parkissa: seisontatuki alhaalla.
	var k := Koneet.implement(self, "karhotin")
	var root: Node3D = k.root
	root.position = Vector3(0, 0, 0)
	for i in 3:
		await get_tree().process_frame
	await _kuva("1_parkissa", root, Vector3(-4.2, 1.9, -3.2), Vector3(0, 0.45, 1.3))
	_ok(absf(root.get_node("Seisontatuki").position.y) < 0.001, "seisontatuki maassa parkissa")
	# Traktorin perään.
	var tr := Ajoneuvo.new()
	tr.kind = "traktori"
	tr.to_local_fn = func(p: Vector3) -> Vector3: return p
	tr.height_fn = func(_x: float, _z: float) -> float: return 0.0
	tr.work_fn = func(_op: String, _c: Vector2, _s: Vector2, _hw: float, _hl: float) -> Dictionary: return {}
	add_child(tr)
	tr.position = Vector3(0, 0.05, -1.02)
	var kuski: Node3D = Ajoneuvo.kuski(tr._visual, "traktori", Looks.player())
	tr.hitch("karhotin", root, k.parts)
	for i in 40:
		await get_tree().physics_frame
	await _kuva("2_nostettu", tr, Vector3(-5.6, 2.2, 5.6), Vector3(0, 0.8, 1.2))
	var nosto := _piikit(k.parts)
	_ok(nosto[0] > 0.25, "nostettuna piikit irti maasta (%.0f mm)" % (nosto[0] * 1000.0))
	_ok(root.get_node("Seisontatuki").position.y > 0.2, "seisontatuki ylhäällä perässä")
	tr.set_working(true)
	for i in 60:
		await get_tree().physics_frame
	var alin := INF
	var yla := -INF
	for i in 12:
		for q in 3:
			await get_tree().physics_frame
		var p := _piikit(k.parts)
		alin = minf(alin, p[0])
		yla = maxf(yla, p[1])
	_ok(alin > -0.012 and alin < 0.07, "työssä alin piikki %.0f mm maasta" % (alin * 1000.0))
	_ok(yla > 0.3, "karheen jälkeen piikit nousevat (%.0f mm)" % (yla * 1000.0))
	for w: Node3D in k.parts.wheels:
		var y: float = w.global_position.y - float(w.get_meta("sade"))
		if absf(y) > 0.04:
			_ok(false, "kannatinpyörä %.0f mm maasta" % (y * 1000.0))
	await _kuva("3_tyossa_taka", tr, Vector3(-4.6, 2.3, 7.4), Vector3(0, 0.6, 1.9))
	await _kuva("4_tyossa_etu", tr, Vector3(5.4, 1.9, -3.4), Vector3(0.3, 0.7, 1.4))
	await _kuva("5_ylha", tr, Vector3(0.01, 10.5, 1.4), Vector3(0, 0, 1.4))
	await _kuva("6_kytkenta", tr, Vector3(-2.1, 1.2, 1.5), Vector3(0, 0.75, 1.1))
	await _kuva("7_paaty", tr, Vector3(-7.5, 0.9, 2.2), Vector3(0, 0.75, 1.3))
	# Työajo: autopilotti 3 s, pyörät ja roottorit pyörivät.
	var r0: float = (k.parts.wheels[0] as Node3D).rotation.x
	var n0: float = (k.parts.spin[0] as Node3D).rotation.y
	tr.driven = true
	tr.controls_enabled = true
	tr.autopilot = Vector2(1.0, 0.0)
	var alku := tr.global_position
	for i in 180:
		await get_tree().physics_frame
	_ok(tr.global_position.distance_to(alku) > 1.5, "ajoi %.1f m" % tr.global_position.distance_to(alku))
	_ok(absf((k.parts.wheels[0] as Node3D).rotation.x - r0) > 1.0, "kannatinpyörät pyörivät")
	_ok(absf((k.parts.spin[0] as Node3D).rotation.y - n0) > 0.5, "roottorit pyörivät")
	_ok(signf((k.parts.spin[0] as Node3D).rotation.y - n0) == -signf((k.parts.spin[1] as Node3D).rotation.y - -n0), "roottorit vastakkain")
	await _kuva("8_ajossa", tr, Vector3(-6.2, 2.6, 5.4), Vector3(0, 0.7, 1.2))
	_ok(is_instance_valid(kuski), "kuski ratissa")
	print("TESTI valmis, vikoja %d" % _viat)
	get_tree().quit()
