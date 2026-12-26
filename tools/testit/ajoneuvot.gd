extends Node
## Ajoneuvojen pikkuviat (V-758, V-764): mittari sanoo autossa "Auto", kiihtyvyys, laiturin säde, pysähtyvä auto ei tönäise,
## taksin alussa kamera pysyy retkellä pimeään asti ja nopeutettu kello loppuu pedon varoitukseen.
## Ajo: aja.sh --headless scene ajoneuvot

const TrafficCar := preload("res://scripts/traffic_car.gd")
const Vene := preload("res://scripts/muskelivene.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("AJONEUVOT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 600:
		await get_tree().process_frame
		n += 1
	main.mokki.ensure_built()
	main.clock_min = 12.0 * 60.0
	await _fys(20)
	_kello()
	_laituri()
	await _tonaisy()
	await _auto()
	await _retki()
	print("AJONEUVOT valmis, vikoja %d" % vikoja)


## N45: peto varoittaa -> kello ei enää kulje nopeasti.
func _kello() -> void:
	main._clock_fast = true
	var syntyi: bool = main._spawn_beast("susi")
	if not syntyi:  # pihalla ei ole metsää 30 m säteellä: siirto metsän reunaan
		for a in 16:
			main.player.global_position = main.mokki.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * a / 16.0) * 70.0
			syntyi = main._spawn_beast("susi")
			if syntyi:
				break
	_ok(syntyi, "susi ilmestyy metsään")
	if syntyi:
		main._beast.warned.emit()
		_ok(not main._clock_fast, "nopeutettu kello loppuu pedon varoitukseen")
		main._beast.queue_free()
		main._beast = null


## N77: laiturille pääsee myös T-pään kyljestä (8,7 m) ja keula laiturissa (9,8 m), muttei kaukaa.
func _laituri() -> void:
	var v := Vene.new()
	v.berths = [Transform3D.IDENTITY, Transform3D(Basis(), Vector3(60, 0, 0))] as Array[Transform3D]
	for k: Array in [[8.7, 0], [9.8, 0], [14.0, -1], [52.0, 1]]:
		v._pos = Vector3(k[0], 0, 0)
		_ok(v._nearest_berth() == k[1], "vene %.1f m laiturista: laituri %d" % [k[0], v._nearest_berth()])
	v.free()


## N156: hiljaa pysähtyvä auto ei kaada, 5 m/s kaataa.
func _tonaisy() -> void:
	for k: Array in [[1.6, false], [5.0, true]]:
		var car := TrafficCar.new()
		car.cruise = k[0]
		add_child(car)
		var w: CharacterBody3D = main.walker_out if main.player == main.walker_out else main.player
		car.global_position = w.global_position + Vector3(0, 0, 2.4)
		car.rotation = Vector3.ZERO  # keula -Z: pelaaja 2,4 m edessä
		car.target_fn = func() -> Node3D: return w
		car._speed = k[0]
		await _fys(3)
		_ok(w.is_stunned() == k[1], "auto %.1f m/s kylki kiinni: %s" % [k[0], "kaatuu" if w.is_stunned() else "pysyy pystyssä"])
		car.queue_free()
		await _fys(150)


## N148, N155: mittarin sana ja Ladan kiihtyvyys tiellä.
func _auto() -> void:
	main._start_mopo()
	var mt: Node3D = main.mopo_trip
	mt.set_world("vaala")
	var vl: Node3D = mt.vaala
	var mp: CharacterBody3D = mt.mopo
	await _fys(20)
	# Suorin 340 m:n pätkä päätiestä.
	var paras := 100
	var suorin := -1.0
	for i in range(60, vl.road.size() - 240, 10):
		var s: float = vl.road_dir(i).dot(vl.road_dir(i + 85)) + vl.road_dir(i + 85).dot(vl.road_dir(i + 170))
		if s > suorin:
			suorin = s
			paras = i
	for v: Array in [["mopo", ""], ["lada", "lada"], ["saab", "saab"]]:
		if v[1] != "":
			mp.set_car(true, Color.WHITE, false, v[1])
		await _fys(5)
		_ok(mt.status.begins_with("Mopo" if v[1] == "" else "Auto"), "%s: mittari '%s'" % [v[0], mt.status.get_slice("\n", 0)])
		if v[1] == "":
			continue
		var rd: Vector3 = vl.road_dir(paras)
		mp.position = vl.road_pos(paras) + Vector3(0, 0.6, 0)
		mp.rotation.y = atan2(-rd.x, -rd.z)
		mp.speed = 0.0
		mp.velocity = Vector3.ZERO
		var t := 0.0
		mp.autopilot = Vector2(1.0, 0.0)
		while mp.speed < 80.0 / 3.6 and t < 20.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var ni: Array = vl.nearest(mp.position)
			var d: Vector3 = vl.road_dir(ni[0])
			mp.rotation.y = atan2(-d.x, -d.z)
		mp.autopilot = Vector2.INF
		print("AJONEUVOT %s 0-80 km/h %.1f s" % [v[0], t])
		_ok(t > (7.0 if v[0] == "lada" else 4.2) and t < 16.0, "%s 0-80 km/h %.1f s" % [v[0], t])
	mp.set_car(false)
	await _fys(5)
	main._mopo_end_quiet()


## N53: taksiin noustessa ruutu pimenee retken kuvasta, ei mökin kuistista.
func _retki() -> void:
	main.state = "ulkona"
	main._enter_retki("hanhikivi")
	await _fys(20)
	_ok(main.state == "in_retki", "retkellä (%s)" % main.state)
	var kam: Camera3D = get_viewport().get_camera_3d()
	main._on_retki_exited()
	var hyppy := false
	var t := 0.0
	while main.cutscene._fade.color.a < 0.95 and t < 5.0:
		if not is_instance_valid(kam) or get_viewport().get_camera_3d() != kam:
			hyppy = true
		await get_tree().process_frame
		t += get_process_delta_time()
	_ok(not hyppy, "kamera pysyy retkellä, kunnes ruutu on musta")
	main.cutscene.pikakelaus = 8.0
	t = 0.0
	while (main.cutscene.busy or main.state == "cutscene") and t < 120.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	main.cutscene.pikakelaus = 1.0
	_ok(main.state == "ulkona" and main.retki_int == null and get_viewport().get_camera_3d() != null, "taksi toi takaisin (%s)" % main.state)
