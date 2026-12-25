extends Node
## Keskustelun kuvakulma (scripts/puhekamera.gd, V-627). Ajo: aja.sh scene puhekamera
## Santtu mökin pihalla kuistin vieressä kolmessa paikassa, Kaisuan isäntä ja Vili: puhujan pää näkyy ruudulla puhelaatikon
## yläpuolella, ja kuvan jälkeen kävelijän kamera palaa. Kuvat jokaisesta. Muut ulkona puhuttavat: --osa=muut (Kaisuan
## isäntä, Eila luukulla, turnajaisten airut) ja --osa=helena (Helena Vaalan asemalaiturilla). Puhujan kasvot (V-744):
## --osa=kasvot (Santtu, isäntä ja Vili takaa ja sivulta puhuteltuina, laavun Joni ja Esa, poliisit mopon selästä) ja
## --osa=sisalla (Taneli, Siitari, apteekki, kirjasto, urheilutalo): kasvot kameraan päin ja laatikon yläpuolella.

const Ruutu := preload("res://tools/testit/ruutu.gd")
const PK := preload("res://scripts/puhekamera.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("PUHEKAMERA OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Puhe auki ja kuva. node = keskustelun solmu; puhujat = hahmot, joiden kasvojen pitää näkyä (tyhjä: solmu itse, ilman kasvotarkistusta).
func _puhe(nimi: String, who: String, node: Node3D, puhujat: Array = [], avaa := true) -> void:
	if avaa:
		main._talk_open(who, node)
	await _frames(12)
	if not puhujat.is_empty():
		_kasvot(nimi, puhujat)
	if node == null:
		node = puhujat[0]
	var c := get_viewport().get_camera_3d()
	var laatikko: Rect2 = main._talk_box._panel.get_global_rect()
	var omassa: bool = main._puhekamera != null and c == main._puhekamera.cam
	var q := c.unproject_position(PK.paa(node))
	_ok(omassa, "%s: oma kuvakulma %s" % [nimi, main._puhekamera.tulos if omassa else {}])
	_ok(not c.is_position_behind(PK.paa(node)) and q.y > 0.0 and q.y < laatikko.position.y and q.x > 0.0 and q.x < 1280.0,
		"%s: puhujan pää näkyy (%s, laatikko y %.0f)" % [nimi, q.round(), laatikko.position.y])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_pk_%s.png" % nimi))
	main._talk_box.close()
	await _frames(4)
	_ok(get_viewport().get_camera_3d() != c, "%s: kävelijän kamera takaisin" % nimi)


const KASVOT_SIVU := 100.0  # astetta: tästä eteenpäin kuvassa on takaraivo


func _kasvot(nimi: String, puhujat: Array) -> void:
	var c := get_viewport().get_camera_3d()
	var y1: float = main._talk_box._panel.get_global_rect().position.y
	for i in puhujat.size():
		var h: Node3D = puhujat[i]
		var p := PK.paa(h)
		var v := c.global_position - p
		v.y = 0.0
		var sivu := rad_to_deg(PK.katse(h).angle_to(v))
		var q := c.unproject_position(p)
		_ok(sivu < KASVOT_SIVU, "%s: kasvot %d kameraan päin (%.0f°)" % [nimi, i, sivu])
		_ok(not c.is_position_behind(p) and q.y > 0.0 and q.y < y1 and q.x > 30.0 and q.x < 1250.0, "%s: pää %d laatikon yläpuolella %s / %.0f" % [nimi, i, q.round(), y1])


## Pelaaja puhujan viereen kulmaan (asteita puhujan etusuunnasta) etäisyydelle m, katse puhujaan.
func _viereen(h: Node3D, kulma: float, m: float) -> void:
	var w: Node3D = main._active_walker()
	var suunta := (-h.global_basis.z).rotated(Vector3.UP, deg_to_rad(kulma))
	suunta.y = 0.0
	w.global_position = h.global_position + suunta.normalized() * m + Vector3(0, 0.4, 0)
	w.look_at(Vector3(h.global_position.x, w.global_position.y, h.global_position.z), Vector3.UP)
	await _frames(30)


func _kasvot_osa() -> void:
	main.quests.heard["m_kaisua"] = true
	var m: Node3D = main.mokki
	for k: float in [180.0, 120.0]:
		await _viereen(m.santtu, k, 1.6)
		await _puhe("k_santtu_%d" % int(k), "santtu", m.santtu, [m.santtu])
	var kk: Node3D = m.kaisua
	await _viereen(kk.isanta, 150.0, 1.7)
	await _puhe("k_isanta", "isanta_kaisua", kk.isanta, [kk.isanta])
	main._start_mopo()
	await _frames(20)
	var mt: Node3D = main.mopo_trip
	var po = main.rikos_osa("porukka")
	# Porukka on laavulla, kun sauna on tehty, toinen näytös auki ja kello on ilta (porukka.gd avoinna, laavulla).
	po._t().nosta_naytos(2)
	for l: String in ["tynnyrisauna_tehty", "porukka_tavattu", "porukka_loyly"]:
		po._t().aseta_lippu(l)
	main.quests.done_day["t_loylyt"] = 6
	main.day = 7
	main.clock_min = 19.0 * 60.0
	main._mopo_dismount()
	po._nuotiolle()
	for i in 200:
		if po._leiri != null and po._leiri.visible:
			break
		await get_tree().process_frame
	if po._leiri == null:
		_ok(false, "laavun leiri")
	else:
		po._nuotiolle()
		await _frames(30)
		await _puhe("k_laavu", po.PUHUJA, po._leiri, [po._leiri.joni, po._leiri.esa])
	await _ratsia_osa()


## Poliisit mopon selästä Vaalantiellä.
func _ratsia_osa() -> void:
	main._start_mopo()
	await _frames(20)
	var mt: Node3D = main.mopo_trip
	main.ratsia_force = true
	main.tutka_force = true
	var vl: Node3D = mt.vaala
	mt.set_world("vaala")
	main._ratsia_roll()
	main._tutka_roll()
	for car in mt._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	mt.resume()
	var mp: CharacterBody3D = mt.mopo
	main._mopo_follow(mp)
	var rz: Node3D = main._ratsia
	if rz == null:
		_ok(false, "ratsia")
		return
	var d: Vector3 = vl.road_dir(vl.nearest(rz.stop_pos)[0])
	mp.position = rz.stop_pos - d * 2.0 + Vector3(0, 0.4, 0)
	mp.rotation.y = atan2(-d.x, -d.z)
	mp.speed = 0.0
	await _frames(30)
	print("PUHEKAMERA ratsia: mopo %s, kuskin pää %s, poliisi %s, pysähdys %s" % [mp.global_position.snappedf(0.1), PK.paa(mp).snappedf(0.1), PK.paa(rz._cop_wave).snappedf(0.1), mt.to_global(rz.stop_pos).snappedf(0.1)])
	if not main._talk_box.is_open():
		main._ratsia_stop()
	await _puhe("k_ratsia", "poliisi", null, [rz._cop_wave], false)


func _sisalla() -> void:
	main._start_mopo()  # apteekki ja Siitari ovat Vaalan matkan kohteita
	await _frames(20)
	for k: Array in [["taneli", "visa"], ["taneli", "tiski"], ["siitari", "tiski"], ["apteekki", "tiski"], ["kirjasto", "tiski"]]:
		var sisus: Node3D
		match k[0]:
			"taneli":
				main._enter_taneli()
				sisus = main.taneli_int
			"siitari":
				main.state = "in_siitari"
				main.siitari_int.enter()
				sisus = main.siitari_int
			"apteekki":
				main._enter_apteekki()
				sisus = main.apteekki_int
			"kirjasto":
				main._ensure_kajaani()
				main._enter_kirjasto()
				sisus = main.kirjasto_int
		await _frames(20)
		if not k[1] in sisus.spots:
			print("PUHEKAMERA %s: pisteet %s" % [k[0], sisus.spots.keys()])
			continue
		sisus.walker.position = sisus.spots[k[1]][0]
		await _frames(20)
		sisus.acted.emit(k[1])
		await _frames(4)
		if not main._talk_box.is_open():
			_ok(false, "%s %s: puhe ei auennut" % k)
			continue
		var h: Node3D = main._puhuja_sisalla(sisus.walker)
		if h == null:
			_ok(false, "%s %s: ei puhujaa" % k)
			main._talk_box.close()
			continue
		await _puhe("s_%s_%s" % k, "", null, [h], false)


## Pelaaja puhujan eteen (puhujan -Z) etäisyydelle m, katse puhujaan; sitten puhe ja kuva.
func _edessa(nimi: String, who: String, node: Node3D, m := 1.7) -> void:
	var w: Node3D = main._active_walker()
	var eteen := -node.global_basis.z
	eteen.y = 0.0
	w.global_position = node.global_position + eteen.normalized() * m + Vector3(0, 0.1, 0)
	w.look_at(Vector3(node.global_position.x, w.global_position.y, node.global_position.z), Vector3.UP)
	await _frames(30)
	await _puhe(nimi, who, node)


func _muut() -> void:
	main.quests.heard["m_kaisua"] = true
	var kk: Node3D = main.mokki.kaisua
	await _edessa("isanta", "isanta_kaisua", kk.isanta)
	var ka: Node3D = main.kauppa_auto
	ka.come()
	ka._place(ka._path[-1], (ka._path[-1] - ka._path[-2]).normalized())
	ka._i = ka._path.size()
	ka.state = "parked"
	ka._open(true)
	ka._set_solid(true)
	var w: Node3D = main.walker_out
	w.global_position = main.mokki.to_global(ka.hatch_pos()) + Vector3(0, 0.2, 0)
	w.look_at(Vector3(ka.seller.global_position.x, w.global_position.y, ka.seller.global_position.z), Vector3.UP)
	await _frames(30)
	await _puhe("eila", "kauppa_auto", ka.seller)
	var t = main.rikos_osa("turnajaiset")
	for i in 240:
		if t._kentat.has("neittava"):
			break
		await get_tree().process_frame
	if t._kentat.has("neittava"):
		await _edessa("airut", "airut", t._kentat.neittava.airut)
	else:
		print("PUHEKAMERA airut ei tarkistettu: kenttää ei rakennettu")


func _helena() -> void:
	var h = main.rikos_osa("helena")
	main.clock_min = 19.0 * 60.0
	main._start_mopo()
	await _frames(20)
	var vl: Node3D = main.mopo_trip.vaala
	main._mopo_dismount()
	main.walker_out.global_position = main.mopo_trip.to_global(vl.station_board + Vector3(0, 0.4, 0))
	for i in 300:
		if not h._v.is_empty() and (h._v.root as Node3D).visible:
			break
		await get_tree().process_frame
	if h._v.is_empty():
		_ok(false, "Helena laiturilla")
		return
	await _edessa("helena", "helena", h._v.helena)


func _tulos() -> void:
	print("PUHEKAMERA %s" % ("%d vikaa" % vikoja if vikoja > 0 else "kaikki kunnossa"))


func run() -> void:
	await _frames(20)
	main.clock_min = 13.0 * 60.0
	main._note.visible = false
	main.mokki.ensure_built()
	await _frames(10)
	for a in OS.get_cmdline_user_args():
		if a == "--osa=muut":
			await _muut()
			_tulos()
			return
		if a == "--osa=kasvot":
			await _kasvot_osa()
			_tulos()
			return
		if a == "--osa=ratsia":
			await _ratsia_osa()
			_tulos()
			return
		if a == "--osa=sisalla":
			await _sisalla()
			_tulos()
			return
		if a == "--osa=helena":
			await _helena()
			_tulos()
			return
	var m: Node3D = main.mokki
	var w: Node3D = main.walker_out
	var Mokki: GDScript = m.get_script()
	var maa := func(x: float, z: float) -> Vector3: return m.to_global(Vector3(x, Mokki.h(x, z), z))
	var s0: Vector3 = m.santtu.position
	for k: Array in [["kuisti_a", -1.5, 6.5, 0.0], ["kuisti_b", -2.5, 5.4, 1.2], ["piha", s0.x, s0.z, 2.2]]:
		if k[0] != "piha":
			m.santtu.global_position = maa.call(k[1], k[2])
		var suunta := Vector3(sin(k[3]), 0, cos(k[3]))
		w.global_position = maa.call(float(k[1]) + suunta.x * 1.7, float(k[2]) + suunta.z * 1.7) + Vector3(0, 0.05, 0)
		w.look_at(Vector3(m.santtu.global_position.x, w.global_position.y, m.santtu.global_position.z), Vector3.UP)
		await _frames(10)
		await _puhe("santtu_" + k[0], "santtu", m.santtu)
	# Kaisuan isäntä pihassaan ja Eila kauppa-auton luukulla.
	m.finish_farm()
	main.quests.heard["m_kaisua"] = true
	var kk: Node3D = m.kaisua
	w.global_position = kk.to_global(kk.site.isanta[0] + Vector3(2.0, 0.2, 0.0))
	await _frames(20)
	await _puhe("isanta", "isanta_kaisua", kk.isanta)
	var ka: Node3D = main.kauppa_auto
	w.global_position = m.porch_pos(6.0)
	ka.come()
	Engine.time_scale = 6.0
	var t0 := Time.get_ticks_msec()
	while ka.state != "parked" and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	if ka.state == "parked":
		var hp: Vector3 = m.to_global(ka.hatch_pos())
		w.global_position = hp + Vector3(0, 0.3, 0)
		await _frames(30)
		await _puhe("eila", "kauppa_auto", ka.seller)
	else:
		print("PUHEKAMERA ei tarkistettu: kauppa-auto ei tullut (%s)" % ka.state)
	w.global_position = m.santtu.global_position + Vector3(1.4, 0.1, 0.8)
	await _frames(10)
	# Viesti odottaa puheikkunan yli (V-626).
	main._msg_queue.clear()
	var pitka := "Ämpäri täyttyi. Vie marjat ostajalle Vaalan K-Marketin pihalle ennen kello viittä, tai anna ne Eilalle kauppa-autoon. Roskat kannattaa perata pois ensin."
	main._show_message(pitka, 3.0)
	await _frames(6)
	_ok(main._msg.get_line_count() <= 3 and main._msg_time > 5.0, "pitkä viesti: %d riviä, %.1f s" % [main._msg.get_line_count(), main._msg_time])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_pk_viesti.png"))
	main._talk_open("santtu", m.santtu)
	await _frames(10)
	_ok(not main._msg.visible, "viesti piilossa puheen ajan")
	main._show_message("Uusi viesti kesken puheen.", 2.0)
	await get_tree().create_timer(2.5).timeout
	main._talk_box.close()
	await _frames(4)
	_ok(main._msg.visible and main._msg.text == "Uusi viesti kesken puheen." and main._msg_time > 1.0, "puheen aikana tullut viesti näkyy sulkemisen jälkeen")
	_ok(main._msg_queue.any(func(v: Array) -> bool: return v[0] == pitka), "kesken jäänyt viesti palaa")
	_tulos()
