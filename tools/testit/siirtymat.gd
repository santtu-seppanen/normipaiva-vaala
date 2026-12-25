extends Node
## Siirtymät (V-645, V-646, V-653): Siitariin jalan, kun mopo jäi muualle, ja ulos samoin; mopo pihassa -> mopon selkään kuten ennen;
## junan otsikko ja saapumisaika aikataulun mukaan; pelaajan päähine junassa, bussissa ja Kajaanin kävelijällä.
## Ajo: aja.sh scene siirtymat (--headless: ei kuvia).

const Looks := preload("res://scripts/looks.gd")

var main
var shot_dir := ""
var vikoja := 0


func _ok(e: bool, t: String) -> void:
	if e:
		print("ST OK ", t)
	else:
		vikoja += 1
		print("TESTI VIKA ", t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _hattu(n: Node) -> bool:
	return n.get_meta("capped", false)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 900:
		await get_tree().process_frame
		tw += 1
	main.quests.tarina.aseta_lippu("mopo_avaimet")
	main.quests.tarina.nosta_naytos(3)
	main.clock_min = 13.0 * 60.0
	await _siitari()
	if "--osa=helena" in OS.get_cmdline_user_args():
		await _helena()
		return
	await _seina_ja_kyltti()
	await _helena()
	await _juna()
	await _hatut()


func _siitari() -> void:
	main._test_mopo()
	await _frames(20)
	var mt: Node3D = main.mopo_trip
	var v: Node3D = mt.vaala
	for matka: float in [120.0, 8.0]:
		if mt.on_foot == null:
			main._mopo_dismount()
		await _frames(5)
		var ni: Array = v.nearest(v.siitari_park)
		var p: Vector3 = v.siitari_park + Vector3(matka, 0, 0) if matka < 20.0 else v.road_pos(int(ni[0]) - 150)
		p.y = v.h(p.x, p.z) + 0.6
		mt.mopo.position = p
		var kaukana: float = Vector2(p.x - v.siitari_park.x, p.z - v.siitari_park.z).length()
		main.walker_out.global_position = mt.to_global(v.siitari_door + Vector3(0, 0.4, 0))
		await _frames(5)
		_ok(mt.hint.contains("Siitariin"), "ovella vihje: %s" % mt.hint)
		Input.action_press("interact")
		await _frames(2)
		Input.action_release("interact")
		await _frames(10)
		_ok(main.state == "in_siitari", "mopo %.0f m päässä: sisällä Siitarissa" % kaukana)
		main._on_siitari("lahde")
		await _frames(10)
		var jalan: bool = mt.on_foot != null
		if matka > 20.0:
			_ok(jalan and main.player == main.walker_out and main.walker_out.visible and main.walker_out.controls_enabled,
				"ulos jalan, ohjaus kävelijällä")
			_ok(Vector2(mt.mopo.position.x - p.x, mt.mopo.position.z - p.z).length() < 3.0, "mopo pysyi paikallaan")
			var w: Vector3 = mt.to_local(main.walker_out.global_position)
			_ok(w.distance_to(v.siitari_door) < 4.0, "pelaaja Siitarin ovella (%.1f m)" % w.distance_to(v.siitari_door))
		else:
			_ok(not jalan and main.player == mt.mopo, "mopo pihassa: matka jatkuu mopon selästä")


## Seinän takaa (4 m ovesta sisäänpäin) ei vihjettä; lavan kyltti aidan ulkopuolella.
func _seina_ja_kyltti() -> void:
	var mt: Node3D = main.mopo_trip
	var v: Node3D = mt.vaala
	if mt.on_foot == null:
		main._mopo_dismount()
	await _frames(5)
	_ok(not mt._siitarin_ovella(v.siitari_door - Vector3(sin(v.siitari_yaw), 0, cos(v.siitari_yaw)) * 3.0), "seinän takana ei ovivihjettä")
	_ok(v._lava_kyltti != null, "lavan kyltti on")
	if v._lava_kyltti != null and shot_dir != "" and DisplayServer.get_name() != "headless":
		var k: Vector3 = v._lava_kyltti.global_position
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.current = true
		main.walker_out.global_position = k + v._lava_kyltti.global_basis.z * 9.0 + Vector3(2, 0.5, 0)
		await get_tree().create_timer(1.5).timeout
		cam.look_at_from_position(k + v._lava_kyltti.global_basis.z * 6.0 + Vector3(1.0, 0.6, 0), k, Vector3.UP)
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("lavan_kyltti.png"))
		cam.queue_free()
		main.walker_out.activate_camera()


## Helena lähtee kävellen lavalta, kämpältä ja asemalta, pysyy kuljettavalla maalla ja häviää vasta kaukana.
func _helena() -> void:
	var mt: Node3D = main.mopo_trip
	var v: Node3D = mt.vaala
	var h = main.rikos_osa("helena")
	if mt.on_foot == null:
		main._mopo_dismount()
	await _frames(5)
	main.walker_out.controls_enabled = false
	var kohdat := {"lava": v.lava_park, "siitari": v.siitari_door, "asema": v.station_door}
	for nimi: String in kohdat:
		var at: Vector3 = kohdat[nimi]
		main.walker_out.global_position = mt.to_global(at + Vector3(0, 0.4, 0))
		main.walker_out.velocity = Vector3.ZERO
		await _frames(5)
		if nimi == "asema":
			h._lahde(mt, v.to_global(v.station_board + Vector3(2, 0, 0)))
		else:
			h._lahto_pyynto = true
		await _frames(3)
		_ok(is_instance_valid(h._lahto), "%s: Helena lähtee" % nimi)
		if not is_instance_valid(h._lahto):
			continue
		var alku: Vector3 = h._lahto.position
		var huono := 0
		var s := 0.0
		var viime := alku
		var kuva := false
		var kadulla := 0
		var n := 0
		while is_instance_valid(h._lahto) and s < 100.0:
			await get_tree().process_frame
			var dt := get_process_delta_time()
			s += dt
			if not is_instance_valid(h._lahto):
				break
			viime = h._lahto.position
			n += 1
			if not v.maasto_ok(viime.x, viime.z) or v._near_rail(Vector2(viime.x, viime.z), 1.6):
				huono += 1
			if v.drivable(viime.x, viime.z):
				kadulla += 1
			if s > 4.0 and not kuva and shot_dir != "":
				kuva = true
				var cam := Camera3D.new()
				main.add_child(cam)
				cam.current = true
				var p: Vector3 = h._lahto.global_position
				cam.look_at_from_position(p - h._lahto.global_basis.z * 3.6 + Vector3(0, 1.7, 0) + h._lahto.global_basis.x * 1.2, p + Vector3(0, 0.9, 0), Vector3.UP)
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("helena_%s.png" % nimi))
				cam.queue_free()
				main.walker_out.activate_camera()
		var matka := Vector2(viime.x - alku.x, viime.z - alku.z).length()
		_ok(not is_instance_valid(h._lahto) and matka > 35.0, "%s: Helena käveli %.0f m ja hävisi vasta kaukana (%.0f s, kadulla %d %%)" % [nimi, matka, s, 100 * kadulla / maxi(n, 1)])
		_ok(huono == 0, "%s: ei rakennuksen läpi, veteen eikä raiteille (%d ruutua)" % [nimi, huono])


func _juna() -> void:
	main.clock_min = 780.0
	main._juna_menu_kohde = "kajaani"
	main._menu_mode = "juna"
	main._item_menu.open([["osta", "Osta"], ["ei", "Ei"]], main._juna_otsikko("kajaani"))
	_ok(main._item_menu._title.text.ends_with("13.05"), "otsikko: %s" % main._item_menu._title.text)
	main.clock_min = 790.0
	main._juna_tick()
	_ok(main._item_menu._title.text.ends_with("16.25"), "vuoro meni valikon ollessa auki: %s" % main._item_menu._title.text)
	main._item_menu.visible = false
	main._menu_mode = "give"
	for odotus: float in [2.0, 16.0]:
		main._juna_perilla = 985.0 + main.JUNA_MIN
		main.clock_min = 985.0 - 2.0 + odotus
		main._advance_clock(main._juna_matka_min())
		_ok(absf(main.clock_min - 1050.0) < 0.1, "laiturilla %.0f min: perillä klo %s (aikataulu 17.30)" % [odotus, main._hhmm(main.clock_min)])
	main._juna_perilla = 1400.0 + main.JUNA_MIN
	main.clock_min = 1410.0
	main._advance_clock(main._juna_matka_min())
	_ok(absf(main.clock_min - 25.0) < 0.1, "keskiyön yli: %s" % main._hhmm(main.clock_min))
	main.clock_min = 13.0 * 60.0


func _hatut() -> void:
	main._set_hat("koppa")
	for tapa: String in ["train_ride", "bus_ride"]:
		var valmis := [false]
		main.cutscene.call(tapa, "kajaani", func() -> void: valmis[0] = true)
		var loydetty := false
		var hattu := true
		var s := 0.0
		var kuvattu := false
		while not valmis[0] and s < 60.0:
			await get_tree().process_frame
			s += get_process_delta_time()
			for n in main.cutscene.find_children("*", "Node3D", true, false):
				if n.has_meta("player_body"):
					loydetty = true
					hattu = hattu and _hattu(n)
			if loydetty and s > 6.0 and not kuvattu and shot_dir != "":
				kuvattu = true
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("hattu_%s.png" % tapa))
		_ok(loydetty and hattu, "%s: pelaajalla on päähine" % tapa)
		await _frames(30)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	await _frames(5)
	var b: Node3D = main.kajaani.walker._body
	_ok(_hattu(b) and b.has_meta("player_body") and Looks.hat == "koppa", "Kajaanin kävelijällä on päähine")
	if shot_dir != "" and DisplayServer.get_name() != "headless":
		var kj: Node3D = main.kajaani
		main._enter_kajaani()
		var sp: Vector3 = kj.spots.valjus[0]
		kj.enter_at(sp, 0.0)
		await get_tree().create_timer(2.0).timeout
		var ulos := Vector3.ZERO
		for l: Array in kj.legend_places:
			if l[0] == "Hotelli Valjus":
				ulos = l[2]
		var cam := Camera3D.new()
		main.add_child(cam)
		cam.current = true
		cam.look_at_from_position(kj.to_global(sp + ulos * 9.0 + Vector3(0, 2.2, 0)), kj.to_global(sp + Vector3(0, 2.6, 0)), Vector3.UP)
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("valjus.png"))
	main._set_hat("")
