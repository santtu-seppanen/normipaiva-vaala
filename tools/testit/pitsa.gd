extends Node
## Siitarin pitsahaaste (scripts/pitsa_game.gd, siitari_interior.gd "pitsa", main.gd _pitsa_start).
## Ajo: aja.sh scene pitsa  (kuvat <polku>_pitsa_*.png).
## Tarkistaa: toimintopiste ja vihje, haaste alkaa (kävelijä piiloon, oma kamera), pitsassa 8 x 3 palaa, haukku vie
## palan, yskä liian isosta suullisesta, kulaus kokista, tekoäly syö koko pitsan ajassa (voitto, ennätys, taulu,
## tallennus), toinen yritys samana päivänä estetty, luovutus seuraavana päivänä maksaa pitsan.
## Kuvat: alku, haaste, lähikuva pitsasta, yskä, puoliväli, loppu ja sankaritaulu.

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PZ OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_pitsa_" + suffix + ".png")
	return "user://pitsa_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: piirto päällä vain kuvan ajan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	if not piirto:
		await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix)


func _to_siitari() -> void:
	main._start_mopo()
	await _frames(10)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _frames(20)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.money = 50.0
	main.pitsa_day = -1
	main.pitsa_best = 72.0
	main.pitsa_best_name = "Rane"
	main.clock_min = 18.0 * 60.0
	await _to_siitari()
	var si = main.siitari_int
	_ok(main.state == "in_siitari", "Siitarissa (%s)" % main.state)
	si.walker.position = si.spots.pitsa[0]
	await _frames(10)
	print("PZ vihje '%s'" % si.hint)
	_ok(si.hint.contains("pitsahaaste"), "pitsahaasteen vihje")
	var tc := Camera3D.new()
	si.add_child(tc)
	tc.position = Vector3(3.0, 1.5, -3.6)
	tc.look_at(si.to_global(Vector3(3.0, 1.45, -5.5)), Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(6)
	await _snap("taulu")
	tc.queue_free()
	if prev != null:
		prev.current = true

	main._on_siitari_acted("pitsa")
	await _frames(6)
	var g = main._pitsa
	# Sammuminen odottaa pelin loppuun (V-995): ennen kuva siirtyi mökille ja peli jäi päälle Siitariin.
	var yli0: float = main.tilat.yli
	main.tilat.yli = main.DayStats.YLI_PASS_OUT + 0.1
	await _frames(20)
	_ok(main._drunk_out_t < 0.0 and main.state == "in_siitari", "sammuminen odottaa pitsahaasteen loppuun")
	main.tilat.yli = yli0
	if main._drunk_out_t >= 0.0:
		return
	_ok(g != null and si.busy and not si.walker.visible, "haaste alkoi")
	if g == null:
		return
	var n := 0
	for row in g._pieces:
		for p in row:
			n += 1 if p != null else 0
	_ok(n == 24, "pitsassa 24 palaa (%d)" % n)
	await _frames(20)
	await _snap("alku")
	# V-256 (1): kokin pää ja hattu kuvassa (puhekuplan nuoli osoittaa päähän, ei yläreunaan); pitsa iso.
	var vs: Vector2 = g.get_viewport().get_visible_rect().size
	var hattu: Vector2 = g._cam.unproject_position(g._cook.to_global(g._cook.bone_position("Head")) + Vector3(0, 0.34, 0))
	var pc: Vector3 = g.room.to_global(Vector3(g.PIZZA_C.x, g.TABLE_TOP, g.PIZZA_C.z))
	var px: float = g._cam.unproject_position(pc + Vector3(g.PIZZA_R, 0, 0)).x - g._cam.unproject_position(pc - Vector3(g.PIZZA_R, 0, 0)).x
	_ok(hattu.y >= vs.y * 0.15 and hattu.x > 0.0 and hattu.x < vs.x and px >= 90.0,
		"kokin hattu kuvassa (y %.0f / %.0f) ja pitsa iso (%.0f px) (V-256 1)" % [hattu.y, vs.y, px])
	while g._phase == "alku":
		await _frames(2)
	# Käsin: haukku vie palan, liian iso suullinen yskittää, kulaus huuhtoo.
	g._bite()
	await _frames(8)
	await _snap("haaste")
	_ok(g._bites == 1 and g._pieces[0][0] == null, "haukku vie kärkipalan")
	g._bite()
	g._bite()
	g._bite()
	_ok(g._cough > 0.0, "yskä liian isosta suullisesta")
	await _frames(6)
	await _snap("yska")
	g._cough = 0.0
	g._mouth = 0.8
	g._drink()
	_ok(g._sips == g.KULAUKSET - 1 and g._mouth < 0.4, "kulaus kokista")
	g.test_closeup()
	await _frames(6)
	await _snap("lahikuva")
	g._frame_cam()
	g.auto = true
	var shot_half := false
	var t0 := Time.get_ticks_msec()
	# Raja peliajassa: kuormitetulla koneella 110 s oikeaa aikaa riitti vain 40 s:iin peliä. Haaste päättyy itse 90 s:n kohdalla.
	while g._phase == "haaste" and g._time < 100.0 and Time.get_ticks_msec() - t0 < 600000:
		await _frames(4)
		if not shot_half and g._bites >= 12:
			shot_half = true
			await _snap("puolivali")
	print("PZ aika %.1f s, palat %d, maha %.2f, kulaukset %d" % [g._time, g._bites, g._maha, g._sips])
	_ok(g._phase == "loppu" and g._result.get("voitto", false), "tekoäly söi koko pitsan ajassa")
	await _frames(10)
	await _snap("loppu")
	var m0: float = main.money
	while is_instance_valid(g) and main._pitsa != null:
		await _frames(4)
	await _frames(6)
	_ok(not si.busy and si.walker.visible, "haaste päättyi, kävelijä takaisin")
	_ok(is_equal_approx(main.money, m0), "voittaja ei maksa (%.2f)" % main.money)
	_ok(main.pitsa_best < 72.0 and main.pitsa_best_name == "Santtu", "uusi ennätys tauluun (%.1f %s)" % [main.pitsa_best,
		main.pitsa_best_name])
	var tc2 := Camera3D.new()
	si.add_child(tc2)
	tc2.position = Vector3(3.0, 1.5, -3.6)
	tc2.look_at(si.to_global(Vector3(3.0, 1.45, -5.5)), Vector3.UP)
	var prev2 := get_viewport().get_camera_3d()
	tc2.current = true
	await _frames(6)
	await _snap("taulu_uusi")
	tc2.queue_free()
	if prev2 != null:
		prev2.current = true

	main._on_siitari_acted("pitsa")
	await _frames(4)
	_ok(main._pitsa == null, "toinen haaste samana päivänä estetty")
	# Seuraava päivä: luovutus maksaa pitsan.
	main.day += 1
	var m1: float = main.money
	main._on_siitari_acted("pitsa")
	await _frames(6)
	var g2 = main._pitsa
	_ok(g2 != null, "uusi haaste seuraavana päivänä")
	if g2 != null:
		g2._end(false, true)
		await _frames(6)
		_ok(main._pitsa == null and is_equal_approx(main.money, m1 - main.PITSA_PRICE), "luovutus maksaa pitsan (%.2f)" % main.money)
	print("PZ valmis, vikoja %d" % vikoja)
