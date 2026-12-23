extends Node
## Sulkeisharjoitus (scripts/sulkeiset_game.gd, main.gd _start_sulkeiset) varuskunnan takakentällä. Ajo:
## tools/testit/aja.sh scene sulkeiset. Tarkistaa: S1 aikaikkuna, S2 kulku oikeilla vastauksilla (kaikki komennot, ansat,
## marssi ja seis), S3 ennakointi ja väärä liike ovat virheitä, S4 rivi palaa lopussa kasvot kouluttajaan ja suunnilleen
## paikalleen, S5 lepoasento ilman läpimenoja (kädet sivuilla, vasen jalka sivulla), S6 palkinto (lippu sulkeiset_lapi),
## S7 rivi pysyy koossa (välit ja suunnat marssin ja käännösten jälkeen). Kuvat: <shot>_su_*.png.

const Asento := preload("res://tools/testit/asento.gd")

var main: Node3D
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK " + t)
	else:
		_vika(t)


func _shot_path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_su_" + suffix + ".png")
	return "user://su_" + suffix + ".png"


func _kiinni() -> void:
	if main._journal.visible:
		main._journal.toggle()


func _frames(n := 4) -> void:
	for i in n:
		_kiinni()
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path(suffix))
	print("kuva ", suffix)


func run() -> void:
	main.tilat.values["humala"] = 0.0
	main.day = 1
	main.clock_min = 9.0 * 60.0
	main._open_varuskunta()
	await _frames(30)
	var vk: Node3D = main.retki_int
	main.day = 6
	_ok(not main._start_sulkeiset(), "S1 lauantaina ei sulkeisia")
	main.day = 1
	main.clock_min = 9.0 * 60.0
	_ok(main._start_sulkeiset(), "S1 maanantaina klo 9 sulkeiset alkavat")
	var g: Node3D = main._sulkeiset_game
	g.auto = true
	await _frames(30)
	await _snap("alku")
	# S5 lepo: läpimenot ja kuva takaa.
	var me: Node3D = g._people[g.ME]
	var n := Asento.solids(me, g, 1.5)
	_ok(n == 0, "S5 lepoasennossa läpimenoja %d" % n)
	await _kuva(g, me, "lepo_takaa", Vector3(0.3, 1.3, 2.2), Vector3(0, 1.0, 0))
	await _kuva(g, me, "lepo_edesta", Vector3(0.3, 1.3, -2.2), Vector3(0, 1.0, 0))
	var kuvat := {0: "asento", 1: "kaannos", 3: "kaanto", 9: "marssi", 10: "seis", 12: "marssi2", 17: "toinen_kaanto"}
	var vaara_tehty := false
	var ennakoitu := false
	var t0 := Time.get_ticks_msec()
	while g.phase != "loppu" and is_instance_valid(g) and Time.get_ticks_msec() - t0 < 240000:
		_kiinni()
		if g.phase == "valmistava" and not ennakoitu and g.komento_i == 5:
			ennakoitu = true
			g.press("right")  # S3 ennakointi
			print("SULKEISET ennakointi komennossa %d" % g.komento_i)
		elif g.phase == "toimeenpano" and not g._answered and g._t - g._exe_t > 0.25:
			var oikea: String = String(g.KOMENNOT[g._current][2])
			if not vaara_tehty and g.komento_i == 2:
				vaara_tehty = true
				g.press("right" if oikea == "left" else "left")  # S3 väärä liike
				print("SULKEISET väärä liike komennossa %d" % g.komento_i)
			else:
				g.press(oikea)
			if kuvat.has(g.komento_i):
				await get_tree().create_timer(0.5).timeout
				await _snap(kuvat[g.komento_i])
		await get_tree().process_frame
	_ok(g.phase == "loppu", "S2 harjoitus loppuun (vaihe %s, komento %d/%d)" % [g.phase, g.komento_i, g.KULKU.size()])
	var syyt: Array = []
	for v: Array in g.virheet:
		syyt.append(v[1])
	_ok("ennakointi" in syyt and "väärä liike" in syyt, "S3 virheet kirjattu: %s" % [syyt])
	_ok(g.virheet.size() == 2, "S2 muut komennot oikein (virheitä %d, oikein %d/%d)" % [g.virheet.size(), g.oikein, g.komentoja])
	var suunta_ok := true
	for i in g.N:
		if absf(wrapf(float(g._yaw[i]) - PI, -PI, PI)) > 0.01:
			suunta_ok = false
	_ok(suunta_ok, "S4 rivi lopussa kasvot kouluttajaan")
	var mep: Vector3 = (g._people[g.ME] as Node3D).position
	_ok(absf(mep.z) < 0.3 and absf(mep.x - g._x(g.ME)) < 1.6, "S4 rivi palasi paikalleen (z %.2f, x %.2f lähtöpaikasta)" % [mep.z, mep.x - g._x(g.ME)])
	var vali_min := INF
	var vali_max := 0.0
	var suunta_max := 0.0
	for i in g.N - 1:
		var d: float = ((g._people[i + 1] as Node3D).position - (g._people[i] as Node3D).position).length()
		vali_min = minf(vali_min, d)
		vali_max = maxf(vali_max, d)
	for i in g.N:
		suunta_max = maxf(suunta_max, absf(wrapf((g._people[i] as Node3D).rotation.y - PI, -PI, PI)))
	_ok(vali_min > g.DX - 0.12 and vali_max < g.DX + 0.12, "S7 rivin välit lopussa %.2f … %.2f m (alussa %.2f)" % [vali_min, vali_max, g.DX])
	_ok(suunta_max < 0.02, "S7 hahmojen suunta lopussa kouluttajaan (suurin poikkeama %.1f°)" % rad_to_deg(suunta_max))
	await _snap("loppu")
	var grade: String = g.grade()
	g._finish(false)
	await _frames(20)
	_ok(main._sulkeiset_game == null and main.state == "in_retki", "S6 takaisin varuskuntaan (tila %s)" % main.state)
	_ok(("sulkeiset_lapi" in main.tilat.firsts) == (grade != "Uusinta"), "S6 lippu sulkeiset_lapi (%s)" % grade)
	_ok(vk.walker.visible and vk.walker.controls_enabled, "S6 kävelijä ohjattavissa")
	print("SULKEISET yhteensä vikoja: ", vikoja)


func _kuva(g: Node3D, ch: Node3D, nimi: String, off: Vector3, look: Vector3) -> void:
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = 40.0
	var b := ch.global_basis
	cam.look_at_from_position(ch.global_position + b * off, ch.global_position + b * look)
	cam.current = true
	await _snap(nimi)
	g._cam.current = true
	cam.queue_free()
