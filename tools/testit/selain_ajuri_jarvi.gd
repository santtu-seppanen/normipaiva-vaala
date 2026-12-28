extends Node
## selain_mittaus.py:n ajuri: uusi peli, pihalta laiturille, veneellä järvelle, heitto, tärppi ja kala. Tulostaa ruutujen kestot.
var m: Node

func _r(nimi: String, n: int) -> void:
	var osat := []
	var t0 := Time.get_ticks_msec()
	for i in n:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		osat.append(Time.get_ticks_msec() - t)
	print("MITTA %s: %d ms, pisin %d, ruudut %s" % [nimi, Time.get_ticks_msec() - t0, osat.max(), osat])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while true:
		await get_tree().process_frame
		m = get_tree().current_scene
		if m != null and "ladattu" in m and m.ladattu:
			break
	print("MITTA ladattu, piirto %s, %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version()])
	await _r("alku", 6)
	get_tree().paused = false
	var w: Node3D = m.walker_out
	var mk: Node3D = m.mokki
	var a: Vector3 = mk.to_local(w.global_position)
	var b: Vector3 = mk.DOCK_LOCAL
	for i in 6:
		var p: Vector3 = a.lerp(Vector3(b.x, 0, 43.0), i / 5.0)
		w.global_position = mk.to_global(Vector3(p.x, mk.h(p.x, p.z) + 0.3, p.z))
		w.global_rotation.y = mk.global_rotation.y + PI
		w.velocity = Vector3.ZERO
		w.activate_camera()
		if w.has_method("kamera_paikalleen"):
			w.kamera_paikalleen()
		await _r("askel %d, z %.0f" % [i, p.z], 4)
	w.global_position = mk.to_global(Vector3(b.x, mk.h(b.x, b.z) + 1.6, b.z))
	await _r("laiturin päässä", 6)
	for k in 4:
		w.global_rotation.y += TAU / 4.0
		await _r("käännös %d" % k, 3)
	print("MITTA vihje ", m._hint.text)
	m._start_fishing()
	await _r("kalastus alkaa", 6)
	Input.action_press("forward")
	await _r("soutu", 10)
	Input.action_release("forward")
	var fg: Node = null
	for c in mk.get_children():
		if c.get_script() != null and String(c.get_script().resource_path).get_file().begins_with("fish_game"):
			fg = c
	if fg == null:
		print("MITTA VIKA kalastus ei käynnissä")
	else:
		var sh: Vector3 = fg._shoals[0]
		var dir: Vector3 = (sh - fg._pos).normalized()
		fg._pos = sh - dir * 8.0
		fg._yaw = atan2(-dir.x, -dir.z)
		fg._speed = 0.0
		fg._charge = 0.3
		fg._rod.visible = true
		fg._cast()
		await _r("heitto (tila %s)" % fg._state, 6)
		fg._fish = {"nom": "hauki", "name": "hauki", "kg": 2.0, "power": 0.5}
		fg._hook()
		await _r("tärppi", 6)
		fg._land()
		await _r("kala ylös", 10)
	print("MITTA LOPPU")
