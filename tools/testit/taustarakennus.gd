extends SceneTree
## Karttojen taustarakennus pelin käydessä (V-630, V-267, scripts/taustarakennus.gd). Tapaukset, ympäristö TAPAUS:
##   ajo      mopolla ajetaan pihatiellä, Vaala rakentuu taustalla: ruutujen välit ennen ja rakennuksen aikana, sitten rajan
##            yli (matkan kesto, jumit perillä). VAIN_AJO=1 lopettaa ennen rajaa.
##   hyppy    kartta pyydetään kesken rakennuksen (mopo_trip.vaala): valmis ja liitetty heti
##   lataus   kenttä ladataan uudelleen kesken rakennuksen: ei virheitä, laskurit nollassa, peli käynnistyy uudestaan
##   jumi     Kajaanin taustavaiheet yhä uudelleen KESTO sekuntia (150): moottorin jumi "p_elem->_root" (V-267). Ennen
##            korjausta (Taustarakennus.pida) kuusi rinnakkaista ajoa kuudesta jumittui 2–12 kierroksella; aja useita rinnakkain.
## Oma HOME ilman tallennusta kuten matka_tokkiminen.gd:
## HOME=... TAPAUS=ajo tools/testit/godot_jono.sh --path . --script tools/testit/taustarakennus.gd
const Taustarakennus := preload("res://scripts/taustarakennus.gd")
var main: Node
var tapaus := OS.get_environment("TAPAUS")
var vikoja := 0
var t_prev := 0
var ruudut: Array[int] = []
var mittaa := false
var vaiheet := {}  # vaihe -> [kesto ms, ruutuja, yli 50 ms ruutuja, pisin ms, pelissä (ei välianimaatiossa)]


func _ok(c: bool, t: String) -> void:
	print(("ER OK " if c else "TESTI VIKA ") + t)
	if not c:
		vikoja += 1


func _initialize() -> void:
	load("res://scripts/main.gd").skip_menu = true
	change_scene_to_file("res://main.tscn")
	_aja.call_deferred()


func _process(_d: float) -> bool:
	var nyt := Time.get_ticks_msec()
	if t_prev > 0:
		ruudut.append(nyt - t_prev)
		if mittaa and Taustarakennus.tehtavia > 0:
			var n: String = Taustarakennus.nyt_vaihe + (" (matkalla)" if main.cutscene.busy else "")
			var r: Array = vaiheet.get(n, [0, 0, 0, 0])
			r[0] += nyt - t_prev
			r[1] += 1
			r[2] += 1 if nyt - t_prev > 50 else 0
			r[3] = maxi(r[3], nyt - t_prev)
			vaiheet[n] = r
	t_prev = nyt
	return false


func _s(sek: float) -> void:
	await create_timer(sek, true, false, true).timeout


func _raportti(nimi: String) -> int:
	var g := ruudut.duplicate()
	g.sort()
	var pisin: int = g[-1] if not g.is_empty() else 0
	print("ER %s: ruutuja %d, mediaani %d ms, 95 %% alle %d ms, yli 50 ms %d kpl, pisin %d ms" % [nimi, g.size(), g[g.size() / 2],
		g[int(g.size() * 0.95)], g.filter(func(x: int) -> bool: return x > 50).size(), pisin])
	ruudut.clear()
	return pisin


func _vaiheraportti() -> void:
	mittaa = false
	for n: String in vaiheet:
		var r: Array = vaiheet[n]
		print("ER vaihe %s: %d ms, ruutuja %d, yli 50 ms %d kpl, pisin %d ms" % [n, r[0], r[1], r[2], r[3]])
	vaiheet.clear()


## Kuka jumittaa ensimmäisen ruudun: jokaisen solmun _process ja _physics_process kutsutaan kerran käsin ja mitataan.
func _profiili() -> void:
	print("ER PROFIILI alkaa")
	for m: String in ["_physics_process", "_process"]:
		for n: Node in root.find_children("*", "", true, false):
			if not is_instance_valid(n) or not n.can_process() or not n.has_method(m) or n.get_script() == null:
				continue
			if not (n.is_processing() if m == "_process" else n.is_physics_processing()):
				continue
			var t := Time.get_ticks_msec()
			n.call(m, 0.016)
			var d := Time.get_ticks_msec() - t
			if d >= 40:
				print("ER PROFIILI %s %s %s: %d ms" % [m, n.get_script().resource_path, n.name, d])


func _odota_peli() -> void:
	while current_scene == null or not current_scene.get("ladattu"):
		await process_frame
	main = current_scene
	await _s(4.0)
	if main.menu.has_method("close"):
		main.menu.close()
	paused = false
	await _s(3.0)


## Kajaanin taustavaiheet peräkkäin uudessa solmussa, kun peli pyörii Vaalan asemalla.
## Taustalla aseteltu istuja (perhokalastajien Reijo) istuu tuolissa eikä vajoa sen läpi (pose.gd _odota_puuta).
func _reijo(kj: Node3D) -> void:
	for h in kj.find_children("*", "Node3D", true, false):
		if h.has_meta("perho_reijo"):
			var istuin: Vector3 = h.get_parent().get_meta("perho_seat")
			var lantio: Vector3 = h.transform * h.bone_position("pelvis")
			_ok(absf(lantio.y - istuin.y - 0.112) < 0.04, "Reijo istuu tuolissa (lantio %.3f m istuimen yllä)" % (lantio.y - istuin.y))
			return
	_ok(false, "Reijo löytyi Kajaanista")


func _jumi() -> void:
	var mt = main.mopo_trip
	var vl: Node3D = mt.vaala
	mt.set_world("vaala")
	main.player.global_position = mt.to_global(vl.station_board + Vector3(6, 0.4, 14))
	await _s(2.0)
	_ok(Taustarakennus.kaynnissa == 0, "vain oma rakennus käynnissä")
	var kesto := 150.0 if OS.get_environment("KESTO") == "" else OS.get_environment("KESTO").to_float()
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < kesto * 1000.0:
		var kj: Node3D = load("res://scripts/kajaani.gd").new()
		kj.visible = false
		kj.process_mode = Node.PROCESS_MODE_DISABLED
		kj.position = Vector3(30000, 0, 0)
		main.add_child(kj)
		kj._rng.seed = 1904
		kj.built = true
		await Taustarakennus.aja(kj, kj._rakennusvaiheet().filter(func(st: Array) -> bool: return st[1] != kj._build_traffic))
		Taustarakennus.liita(kj)
		await process_frame
		if k == 0:
			_reijo(kj)
		kj.queue_free()
		await process_frame
		k += 1
		print("ER jumi: kierros %d (%.0f s)" % [k, (Time.get_ticks_msec() - t0) / 1000.0])
	_ok(k > 0, "%d rakennusta ilman jumia" % k)


func _aja() -> void:
	await _odota_peli()
	main._start_mopo()
	await _s(1.0)
	var mt = main.mopo_trip
	if tapaus == "jumi":
		await _jumi()
		print("ER valmis, vikoja %d" % vikoja)
		quit()
		return
	ruudut.clear()
	await _s(5.0)
	_raportti("mopon selässä, ei rakennusta")
	Input.action_press("forward")
	main._vaala_rakenna_taustalla()
	var t0 := Time.get_ticks_msec()
	while not mt.vaala_rakentuu() and Time.get_ticks_msec() - t0 < 8000:
		await process_frame
	_ok(mt.vaala_rakentuu(), "rakennus alkaa (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	match tapaus:
		"ajo":
			ruudut.clear()
			mittaa = true
			if OS.get_environment("NAYTE2") != "":  # mitä pääsäie odottaa rakennuksen aikana
				OS.create_process("/usr/bin/sample", [str(OS.get_process_id()), "10", "2", "-file", OS.get_environment("NAYTE2")])
			var t1 := Time.get_ticks_msec()
			while not mt.vaala_tausta_valmis() and Time.get_ticks_msec() - t1 < 90000:
				if Time.get_ticks_msec() - t1 > 3000:
					Input.action_release("forward")
				await process_frame
			_ok(mt.vaala_tausta_valmis(), "taustaosa valmis %.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
			_raportti("rakennuksen aikana")
			_vaiheraportti()
			print("ER verkkoja luettu näytönohjaimelta (verkot.gd) %d" % preload("res://scripts/verkot.gd").lukuja)
			if OS.get_environment("VAIN_AJO") != "":
				quit()
				return
			_ok(not mt._vaala.is_inside_tree() and not mt.vaala_valmis(), "liitos odottaa rajaa")
			t1 = Time.get_ticks_msec()
			if OS.get_environment("PROFIILI") != "":  # ennen uuden kartan ensimmäistä ruutua
				mt.maailma_vaihtui.connect(func(_a: String) -> void: _profiili.call_deferred(), CONNECT_ONE_SHOT)
			main._on_mopo_raja("vaala")
			var t3 := Time.get_ticks_msec()
			while not main.cutscene._kartta_vaihtuu:
				await process_frame
			print("ER matkan lopussa (kartta saa vaihtua) %.1f s" % ((Time.get_ticks_msec() - t3) / 1000.0))
			if OS.get_environment("NAYTE") != "":  # mitä pääsäie tekee vaihdon aikana (macOS sample)
				OS.create_process("/usr/bin/sample", [str(OS.get_process_id()), "20", "5", "-file", OS.get_environment("NAYTE")])
			while main.cutscene.busy or not mt.vaala_valmis():
				await process_frame
			print("ER rajan yli %.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
			while main.cutscene._layer.visible:
				await process_frame
			print("ER kuva auki %.1f s" % ((Time.get_ticks_msec() - t1) / 1000.0))
			ruudut.clear()
			await _s(6.0)
			_ok(_raportti("perillä") < 400, "perillä ei jumia kuvan auettua")
			_ok(mt.alue == "vaala" and main.state == "ulkona", "perillä Vaalassa (%s, %s)" % [mt.alue, main.state])
		"hyppy":
			await _s(3.0)
			var t1 := Time.get_ticks_msec()
			var vl: Node3D = mt.vaala
			_ok(vl.is_inside_tree() and mt.vaala_valmis() and not vl.doors.is_empty(), "kartta valmis heti pyydettäessä (%.1f s)" % ((Time.get_ticks_msec() - t1) / 1000.0))
			await _s(3.0)
			_ok(Taustarakennus.kaynnissa == 0 and auto_accept_quit, "rakennus kirjattu päättyneeksi")
		"lataus":
			Input.action_release("forward")
			await _s(3.0)
			main = null
			load("res://scripts/main.gd").skip_menu = true  # kuten valikon "Uusi peli"
			var t2 := Time.get_ticks_msec()
			reload_current_scene()
			await _s(2.0)
			print("ER uudelleenlataus: %d ms" % (Time.get_ticks_msec() - t2))
			await _odota_peli()
			_ok(Taustarakennus.kaynnissa == 0 and Taustarakennus.irti.is_empty() and auto_accept_quit, "laskurit nollassa uudelleenlatauksen jälkeen (%d, irti %d)" % [
				Taustarakennus.kaynnissa, Taustarakennus.irti.size()])
			main._start_mopo()
			await _s(1.0)
			_ok(main.mopo_trip.vaala.is_inside_tree(), "Vaala rakentuu uudelle pelille")
	Input.action_release("forward")
	print("ER valmis, vikoja %d" % vikoja)
	quit()
