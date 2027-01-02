extends Node
## Ranta-Rosvon ja tynnyrisaunan metsän viinakätköt (mokki.gd VIINA "rosvo_metsa", "laavu_metsa"). Ajo: aja.sh scene viinakatkot
## Tarkistaa jokaisesta: kuivalla maalla, ei tiellä, rakennuksessa eikä puun sisällä, laatikko maan pinnassa, HUD näyttää
## kätkön, ja avaus E:llä jalan. Kuvat jokaisesta: viina_<id>.

const Mokki := preload("res://scripts/mokki.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VK OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 900:
		await get_tree().process_frame
		tw += 1
	main._testi_hud = true
	main.clock_min = 13.0 * 60.0
	main.viina_found = []
	main.mokki.ensure_built()  # Ranta-Rosvon ja laavun metsä on mökin metsää (mokki.gd _forest_clear)
	main._start_mopo()
	var mt = main.mopo_trip
	var w = mt.neittava
	var pos: Array[Vector2] = Mokki.viina_positions()
	_ok(Mokki.VIINA[-1].id == "viski" and pos.size() == Mokki.VIINA.size(), "kätköjä %d, viski viimeisenä" % pos.size())
	for i in pos.size():
		if not str(Mokki.VIINA[i].get("at", "")).ends_with("_metsa"):
			continue
		await _katko(i, mt, w, pos[i])
	print("VK valmis, vikoja %d, pulloja %d" % [vikoja, main.viina_pullot])


func _katko(i: int, mt, w, lp: Vector2) -> void:
	var id: String = Mokki.VIINA[i].id
	var ovi: Dictionary = {}
	for d: Dictionary in w.doors:
		if d.id == "viina_" + id:
			ovi = d
	if ovi.is_empty():
		_ok(false, id + ": ei kohdetta kartalla")
		return
	var p: Vector3 = ovi.pos
	var q := Vector2(p.x, p.z)
	var kohde: Vector3 = w.rosvo_pos if Mokki.VIINA[i].at == "rosvo_metsa" else w.laavu_fire
	var eta := q.distance_to(Vector2(kohde.x, kohde.z))
	_ok(eta > 15.0 and eta < 110.0, "%s: %.0f m kohteesta %s" % [id, eta, Mokki.VIINA[i].at])
	_ok(not w.wet(q.x, q.y) and w.code_at(q.x, q.y) not in [w.ROAD, w.SHOULDER, w.WATER] and not w._in_building(q, 3.0), id + ": kuiva metsä, ei tie eikä rakennus")
	var g: Vector3 = main.mokki.to_global(Vector3(lp.x, 0, lp.y))
	var gk: Vector3 = w.to_global(p)
	_ok(Vector2(g.x - gk.x, g.z - gk.z).length() < 1.0, "%s: ruudun suunta ja laatikko samassa paikassa (ero %.2f m)" % [id, Vector2(g.x - gk.x, g.z - gk.z).length()])
	# Jalan kätkölle.
	if mt.on_foot == null:
		mt.mopo.position = p + Vector3(6, 0.6, 0)
		mt.mopo.speed = 0.0
		for k in 20:
			await get_tree().physics_frame
		main._mopo_dismount()
	mt.on_foot.global_position = gk + Vector3(1.5, 0.5, 1.5)
	mt.on_foot.velocity = Vector3.ZERO
	for k in 40:
		await get_tree().physics_frame
	var puut := 0
	var ymp := 0
	for f in main.mokki._forests:
		puut += f.trunks_near(gk, 0.7).size()
		ymp += f.trunks_near(gk, 30.0).size()
	_ok(ymp > 5, "%s: metsää ympärillä, runkoja 30 m:n säteellä %d" % [id, ymp])
	_ok(puut == 0, "%s: ei puuta laatikon päällä (%d)" % [id, puut])
	main._update_hud()
	_ok(main._compass.has_viina and main._compass.viina.distance_to(Vector2(gk.x, gk.z)) < 1.0, "%s: kompassi näyttää kätkön" % id)
	_ok("viinakätkö" in main._hint.text, "%s: vihje '%s'" % [id, main._hint.text])
	var cam := Camera3D.new()
	cam.far = 1500.0
	main.add_child(cam)
	cam.look_at_from_position(gk + Vector3(-2.2, 1.7, 2.6), gk + Vector3(0, 0.2, 0))
	cam.current = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_viina_" + id + ".png"))
	cam.queue_free()
	mt.on_foot.activate_camera()
	Input.action_press("interact")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("interact")
	for k in 5:
		await get_tree().process_frame
	_ok(id in main.viina_found, id + ": kätkö aukesi")
