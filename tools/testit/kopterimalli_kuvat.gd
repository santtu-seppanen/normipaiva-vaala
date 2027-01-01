extends Node3D
## RC-helikopterin malli (scripts/kopterimalli.gd) lavalla: mitat, roottorien vapaa tila ja kuvat joka suunnasta ja läheltä.
## Ajo: tools/testit/aja.sh tscn tools/testit/kopterimalli_kuvat.tscn

const Drone := preload("res://scripts/drone_game.gd")
const Malli := preload("res://scripts/kopterimalli.gd")

var vikoja := 0
var _out := "user://kopterimalli_kuvat"
var _cam: Camera3D


func _ok(ehto: bool, t: String) -> void:
	print(("KOPTERIMALLI OK " if ehto else "TESTI VIKA kopterimalli: ") + t)
	vikoja += 0 if ehto else 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var t0 := Time.get_ticks_usec()
	var m := Drone.make_model(self)
	var t1 := Time.get_ticks_usec()
	Drone.make_model(self).free()
	print("KOPTERIMALLI rakennus %.1f ms, toinen kerta %.1f ms" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	_mitat(m)
	if DisplayServer.get_name() != "headless":
		await _kuvat(m)
	print("TESTI valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)


func _mitat(m: Node3D) -> void:
	var runko := PackedVector3Array((m.get_node("Runko") as MeshInstance3D).mesh.get_faces())
	var prop: Node3D
	var pyrsto: Node3D
	for c in m.get_children():
		prop = c if c.has_meta("prop") else prop
		pyrsto = c if c.has_meta("pyrsto") else pyrsto
	_ok(prop != null and pyrsto != null, "pyörivät osat")
	var lavat: PackedVector3Array = (prop.get_child(0) as MeshInstance3D).mesh.get_faces()
	var takalavat: PackedVector3Array = (pyrsto.get_child(0) as MeshInstance3D).mesh.get_faces()
	print("KOPTERIMALLI kolmioita %d + %d + %d" % [runko.size() / 3, lavat.size() / 3, takalavat.size() / 3])
	var alin := INF
	for v in runko:
		alin = minf(alin, v.y)
	_ok(absf(alin + 0.14) < 0.002, "suksien pohja %.4f m" % alin)
	# Pääroottorin pyyhkäisemä tila: millä säteellä lavat ja tangot ovat miten alhaalla, ja onko runkoa siinä.
	var ala := {}
	for v in lavat:
		var r := int(Vector2(v.x, v.z).length() / 0.02)
		ala[r] = minf(ala.get(r, INF), v.y + prop.position.y)
	var lahin := INF
	for v in runko:
		var r := int(Vector2(v.x - prop.position.x, v.z - prop.position.z).length() / 0.02)
		if r >= 2 and ala.has(r):  # masto ja kallistuslevy ovat navan alla
			lahin = minf(lahin, float(ala[r]) - v.y)
	_ok(lahin > 0.010, "pääroottori pyörii vapaasti: %.1f mm rungon yllä" % (lahin * 1000.0))
	var sade := 0.0
	var oikein := -INF
	for v in takalavat:
		sade = maxf(sade, Vector2(v.y, v.z).length())
		if Vector2(v.y, v.z).length() > 0.02:
			oikein = maxf(oikein, v.x + pyrsto.position.x)
	var vali := INF
	for v in runko:
		if v.x < 0.02 and Vector2(v.y - pyrsto.position.y, v.z - pyrsto.position.z).length() < sade and Vector2(v.y - pyrsto.position.y, v.z - pyrsto.position.z).length() > 0.02:
			vali = minf(vali, v.x - oikein)
	_ok(vali > 0.004, "pyrstöroottori irti rungosta %.1f mm" % (vali * 1000.0))
	_ok(prop.position.y - 0.012 - (pyrsto.position.y + sade) > 0.01, "roottorit eivät osu toisiinsa")


func _kuvat(m: Node3D) -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.66, 0.72, 0.78)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.82, 0.88, 0.98)
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 145, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)
	var lava := Drone.make_pad(self, Vector3(0, -0.16, 0), 0.0)
	for n: String in ["Kanisteri", "Ohjain"]:  # eivät kuvien eteen
		lava.get_node(n).free()
	_cam = Camera3D.new()
	_cam.near = 0.01
	add_child(_cam)
	_cam.current = true
	for q: Array in [["01_viisto", Vector3(-0.95, 0.45, -1.15), Vector3(0, 0.0, 0.12), 38.0], ["02_kylki", Vector3(1.9, 0.12, 0.17), Vector3(0, 0.03, 0.17), 33.0],
			["03_vasen", Vector3(-1.9, 0.12, 0.17), Vector3(0, 0.03, 0.17), 33.0], ["04_edesta", Vector3(0.0, 0.12, -1.7), Vector3(0, 0.02, 0), 24.0],
			["05_ylhaalta", Vector3(0.0, 2.1, 0.14), Vector3(0, 0, 0.14), 34.0], ["06_takaa", Vector3(0.7, 0.42, 1.35), Vector3(0, 0.02, 0.22), 36.0],
			["07_moottori_vasen", Vector3(-0.42, 0.10, 0.30), Vector3(0, 0.0, 0.06), 34.0], ["08_moottori_oikea", Vector3(0.42, 0.12, 0.26), Vector3(0, 0.0, 0.05), 34.0],
			["09_napa", Vector3(0.24, 0.36, -0.22), Vector3(0, 0.17, 0.02), 34.0], ["10_keula", Vector3(-0.30, 0.10, -0.56), Vector3(0, 0.0, -0.17), 34.0],
			["11_kamera", Vector3(0.12, -0.10, -0.42), Vector3(0, -0.10, -0.20), 34.0], ["12_pyrsto", Vector3(0.34, 0.20, 0.92), Vector3(0, 0.06, 0.60), 34.0]]:
		_cam.fov = q[3]
		_cam.look_at_from_position(q[1], q[2], Vector3.UP if q[0] != "05_ylhaalta" else Vector3.FORWARD)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out.path_join(q[0] + ".png"))
