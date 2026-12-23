extends Node3D
## Kaikki henkilöautomallit rivissä (vehicles.gd saab, saab poliisi, lada, volvo sedan ja farmari, civic, taksi, Santun pony ja pakettiauto Hiace): kuva vinosti
## edestä, sivulta ja takaa. Ajo: tools/testit/aja.sh tscn tools/testit/autot_kuvat.tscn
## --jokainen: jokainen ajoneuvo yksin läheltä (<nimi>_etu, _sivu, _taka, _nokka) pelin MSAA:lla; --auto=<nimi> vain se.

const Vehicles := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")

var out := "user://autot"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for a in args:
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 30)), Vector3(0, -0.05, 0), Color(0.4, 0.41, 0.43))  # asfaltti
	if "--jokainen" in args or not _vain().is_empty():
		cam = Camera3D.new()
		add_child(cam)
		cam.current = true
		_jokainen.call_deferred()
		return
	# Rivissä 2,4 m välein, keulat -Z:hen.
	var row := [
		func(n: Node3D): Vehicles.saab(n, Color(0.15, 0.25, 0.5), "SAA-900"),
		func(n: Node3D): Vehicles.saab(n, Color.WHITE, "SJX-141", true),
		func(n: Node3D): Vehicles.lada(n, Color(0.82, 0.78, 0.66), "LLJ-606"),
		func(n: Node3D): Vehicles.civic(n, Color(0.72, 0.04, 0.07), "VTC-916"),
		func(n: Node3D): Vehicles.taxi(n, "TXI-808"),
		func(n: Node3D): Vehicles.hiace(n, Color(0.92, 0.92, 0.9), "HIA-100"),
	]
	for k in row.size():
		var n := Node3D.new()
		n.position = Vector3((k - (row.size() - 1) / 2.0) * 2.4, 0, 0)
		add_child(n)
		row[k].call(n)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("AUTOT_KUVAT kuva " + out + "/" + name + ".png")


func _run() -> void:
	for i in 10:
		await get_tree().process_frame
	await _shot("vino_edesta", Vector3(-7.0, 4.5, -15.5), Vector3(-1.8, 0.6, 0), 46.0)
	await _shot("edesta", Vector3(0, 2.0, -21.0), Vector3(0, 0.8, 0), 44.0)
	await _shot("vino_takaa", Vector3(7.0, 4.5, 15.5), Vector3(1.8, 0.6, 0), 46.0)
	get_tree().quit()


func _vain() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--auto="):
			return a.trim_prefix("--auto=")
	return ""


## Kaikki ajoneuvot: nimi -> [rakentaja, pituus m].
func _autot() -> Dictionary:
	var sini := Color(0.12, 0.2, 0.42)
	return {
		"saab": [func(n: Node3D): Vehicles.saab(n, sini, "SAA-900"), 4.6],
		"saab_poliisi": [func(n: Node3D): Vehicles.saab(n, Color.WHITE, "SJX-141", true), 4.6],
		"lada": [func(n: Node3D): Vehicles.lada(n, Color(0.82, 0.78, 0.66), "LLJ-606"), 4.1],
		"volvo": [func(n: Node3D): Vehicles.volvo(n, Color(0.55, 0.57, 0.6), "VOL-240"), 4.6],
		"volvo_farmari": [func(n: Node3D): Vehicles.volvo(n, Color(0.45, 0.08, 0.08), "VOL-245", true), 4.6],
		"civic": [func(n: Node3D): Vehicles.civic(n, Color(0.72, 0.04, 0.07), "VTC-916"), 4.0],
		"taksi": [func(n: Node3D): Vehicles.taxi(n, "TXI-808"), 4.8],
		"horizon": [func(n: Node3D): Vehicles.horizon(n, Color(0.2, 0.4, 0.3), "HRZ-131"), 4.0],
		"horizon_romu": [func(n: Node3D): Vehicles.horizon(n, Color(0.2, 0.4, 0.3), "HRZ-131", null, true), 4.0],
		"pony": [func(n: Node3D): Vehicles.pony(n, Color(0.75, 0.72, 0.2), "PNY-13"), 4.1],
		"hiace": [func(n: Node3D): Vehicles.hiace(n, Color(0.92, 0.92, 0.9), "HIA-100"), 4.7],
		"hiace_korkea": [func(n: Node3D): Vehicles.hiace(n, Color(0.2, 0.3, 0.5), "HIA-200", true), 4.7],
		"pentti": [func(n: Node3D): Vehicles.pentin_auto(n), 4.7],
		"tuunattu": [func(n: Node3D):
			Vehicles.henkiloauto(n, "volvo", Color(0.1, 0.1, 0.12), "TUN-1")
			Vehicles.tuunaa(n, "volvo", 1), 4.6],
		"rekka": [func(n: Node3D): Vehicles.truck(n, Color(0.75, 0.12, 0.1)), 15.0],
		"bussi": [func(n: Node3D): load("res://scripts/linja_auto.gd").build(n, Color(0.95, 0.95, 0.93), Color(0.75, 0.1, 0.1),
			Color(0.95, 0.6, 0.1), "KAJAANI", "KAJ-412", true, false), 12.0],
		"kirjastoauto": [func(n: Node3D):
			var ka: Node3D = load("res://scripts/kirjastoauto.gd").new()  # ei puuhun: vain kori
			ka._model = n
			ka._build_bus()
			ka.free(), 7.7],
		"traktori": [func(n: Node3D): load("res://scripts/kaisua_koneet.gd").traktori(n), 4.2],
	}


func _jokainen() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var autot := _autot()
	for nimi: String in autot:
		if _vain() != "" and nimi != _vain():
			continue
		var n := Node3D.new()
		add_child(n)
		var t := Time.get_ticks_msec()
		(autot[nimi][0] as Callable).call(n)
		var kolmiot := 0
		var osia := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh != null:
				kolmiot += mi.mesh.get_faces().size() / 3
				osia += 1
		print("AUTO %s: %d ms, %d kolmiota, %d osaa" % [nimi, Time.get_ticks_msec() - t, kolmiot, osia])
		var k: float = autot[nimi][1]
		var kesk := Vector3(0, minf(0.65, k * 0.14), 0) if k < 6.0 else Vector3(0, 1.4, 0)
		await _shot(nimi + "_etu", kesk + Vector3(-0.75, 0.3, -1.0) * k, kesk, 40.0)
		await _shot(nimi + "_sivu", kesk + Vector3(-1.45, 0.12, 0.0) * k, kesk, 40.0)
		await _shot(nimi + "_taka", kesk + Vector3(0.75, 0.3, 1.0) * k, kesk, 40.0)
		await _shot(nimi + "_nokka", kesk + Vector3(-0.3, 0.12, -0.78) * k, kesk + Vector3(0, 0, -0.33) * k, 32.0)
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
