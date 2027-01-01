extends "res://tools/testit/juomat_paikat.gd"
## Pullot ja tölkit minipeleissä (docs/juomat.md); ajo ja valinnat kuten juomat_paikat.gd:ssä.
## Ajo: tools/testit/aja.sh tscn tools/testit/juomat_pelit.tscn [kansio] [--vain=darts,manta]


func _paikat() -> Dictionary:
	return {"vaanto": _vaanto, "lava": _lava, "tuppi": _tuppi, "darts": _darts, "manta": _manta, "tappelu": _tappelu, "tiski": _tiski}


## Juomalasi altaassa (likaisena ja puhtaana) ja alassuin kuivauskaapissa pelin omalla kameralla.
func _tiski(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/tiski_game.gd")
	var lista: Array = s.get("DISHES")
	s.set("dishes_left", lista.size() - 4)
	s.set("_rack_list", lista.slice(0, 5))
	s.call("_new_dish")
	s.call("_rebuild_rack")
	var cam: Camera3D = s.get("_cam")
	for kuva: Array in [["tiski_likainen", 1.0, 0.0], ["tiski_puhdas", 0.0, 0.0], ["tiski_kaappi", 0.0, 1.0]]:
		s.set("_dirt", kuva[1])
		s.set("_look_up", kuva[2])
		s.set_process(false)
		for m: StandardMaterial3D in s.get("_spots"):
			m.albedo_color.a = float(kuva[1]) * 0.95
		s.call("_update_camera")
		for i in 8:
			cam.current = true
			await get_tree().process_frame
		await _talleta(kuva[0])


func _vaanto(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/bar_game.gd")
	await _kuva("vaanto", s, Vector3(1.0, 1.6, 0.9), Vector3(-0.6, 1.5, -3.3), 55.0, 25)


func _lava(j: Node3D) -> void:
	var s := _huone(j, "res://scripts/lava_game.gd")
	load("res://scripts/oulujarven_lava.gd").rakenna(s, func(_x: float, _z: float) -> float: return -0.35)  # hylly kuuluu rakennukseen
	var hylly := s.find_child("Juomahylly", true, false) as Node3D
	var c := Vector3(0, 1.8, -4.0)
	if hylly != null:
		var mm := (hylly.find_children("*", "MultiMeshInstance3D", true, false)[0] as MultiMeshInstance3D).multimesh
		c.x = mm.get_instance_transform(0).origin.x
	await _kuva("lava", s, c + Vector3(-signf(c.x) * 3.4, 0.0, 0.6), c, 60.0, 60)


func _tuppi(j: Node3D) -> void:
	_aurinko(j)
	var ankkuri := Node3D.new()
	j.add_child(ankkuri)
	var rasva: GDScript = load("res://scripts/rasvanappi_game.gd")
	var g: Node = load("res://scripts/tuppi_game.gd").new()
	g.set("anchor", ankkuri)
	g.set("lines", {"alku": ["No niin, korttia."]})
	g.set("seats", [{"id": "pelaaja", "name": "Sinä", "look": load("res://scripts/looks.gd").player()}, {"id": "tero", "name": "Tero", "look": rasva.real_look("tero")},
		{"id": "katja", "name": "Katja", "look": rasva.real_look("katja")}, {"id": "timo", "name": "Timo", "look": rasva.real_look("timo")}])
	j.add_child(g)
	for i in 30:
		await get_tree().process_frame
	await _talleta("tuppi")
	_laske("tuppi", j, 2)
	var tolkit := j.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("juoma"))
	for i in tolkit.size():  # kumpikin tölkki läheltä pelaajan suunnasta
		var q: Vector3 = (tolkit[i] as Node3D).global_position + Vector3(0, 0.06, 0)
		await _kuva("tuppi_tolkki%d" % i, j, q + Vector3(0.12, 0.22, 0.42), q, 45.0, 2)


func _darts(j: Node3D) -> void:
	_aurinko(j)
	var s := _huone(j, "res://scripts/darts_game.gd", {"board_center": Vector3(0, 1.73, 0)})
	s.call("_to_aim")
	for v: float in [0.5, 1.0, 1.45, 2.8]:
		s.set("_drink_t", v)
		s.set("_phase", "drink")
		s.call("_update_drink", 0.0)
		s.call("_update_cam")
		s.set_process(false)
		await get_tree().process_frame
		await get_tree().process_frame
		await _talleta("darts_%d" % int(v * 100))
	_laske("darts", s, 1)


func _manta(j: Node3D) -> void:
	_aurinko(j)
	var s := _huone(j, "res://scripts/megamanta_game.gd")
	var pullo: Node3D = s.get("_bottle")
	for i in 5:
		await get_tree().process_frame
	await _talleta("manta_lepo")
	s.set_process(false)
	for v: float in [0.5, 1.0]:
		s.call("_pullon_paikka", v)
		await get_tree().process_frame
		await get_tree().process_frame
		await _talleta("manta_juo_%d" % int(v * 100))
	_laske("manta", s, 1)
	print("MANTA pullo ", pullo.position, " ", pullo.rotation)


func _tappelu(j: Node3D) -> void:
	_aurinko(j)
	var s := _huone(j, "res://scripts/fight.gd")
	s.call("start", 3)
	for i in 40:
		await get_tree().process_frame
	s.set("_phase", "testi")  # erä ei etene, tappelijat pysyvät paikoillaan
	var p: Node3D = s.get("_p")
	p.set("state", "attack")
	p.set("_attack", "throw")
	p.set("_t", 0.17)
	p.set("_hit_done", true)
	p.call("_pose", 0.016)
	s.set_process(false)
	p.set_process(false)
	for i in 12:
		p.call("_pose", 0.016)
		await get_tree().process_frame
	var q := p.global_position + Vector3(0.1, 1.35, 0)
	await _kuva("tappelu_kasi", s, q + Vector3(0.5, 0.25, 1.4), q, 45.0, 1)
	p.set("_t", 0.3)
	p.call("_pose", 0.016)
	s.call("spawn_can", p)
	var c: Node3D = s.get("_cans")[0].node
	c.rotation.z = -0.7
	await _kuva("tappelu_lento", s, c.global_position + Vector3(-0.2, 0.2, 1.2), c.global_position, 45.0, 1)
