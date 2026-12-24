extends Node
## Keskustelun kuvakulma (scripts/puhekamera.gd, V-627). Ajo: aja.sh scene puhekamera
## Santtu mökin pihalla kuistin vieressä kolmessa paikassa, Kaisuan isäntä ja Vili: puhujan pää näkyy ruudulla puhelaatikon
## yläpuolella, ja kuvan jälkeen kävelijän kamera palaa. Kuvat jokaisesta. Muut ulkona puhuttavat: --osa=muut (Kaisuan
## isäntä, Eila luukulla, turnajaisten airut) ja --osa=helena (Helena Vaalan asemalaiturilla).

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


func _puhe(nimi: String, who: String, node: Node3D) -> void:
	main._talk_open(who, node)
	await _frames(12)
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
