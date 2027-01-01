extends Node
## Mantan Grillin Mega Manta -haaste ja iltaporukka (scripts/megamanta_game.gd, megamanta_legenda.gd, main.gd
## _start_megamanta, _manta_tick). Ajo: --shot=<polku>.png --scene=mega_manta (kuvat <polku>_mm_*.png).
## Tarkistaa: luukun vihje ja haastevalinta (vain pääpisteessä), hinta, aloitus ja annoksen koko ruudulla, haukku
## (pala katoaa, vatsa ja poltto nousevat), pureskelu vuorotellen (haukku ei käy kesken pureskelun), limu (poltto ja
## vatsa laskevat), täysi poltto ("Suu palaa") ja täysi vatsa ("Ei mahdu") päättävät haasteen, kerran päivässä,
## ennätys (17 haukkua > 16) ja legendaarinen hetki (vaiheet kuvina, taulun teksti, loppu kirjattu), muistelu toisella
## kerralla, iltaporukka klo 18–23 (näkyvyys, puhepiste, juorut), läpimenot (Asento.solids) ja tallennus.

const Asento := preload("res://tools/testit/asento.gd")
const G := preload("res://scripts/megamanta_game.gd")
const Endings := preload("res://scripts/endings.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MM OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_mm_" + suffix + ".png")
	return "user://mm_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await get_tree().process_frame


func _game() -> Node3D:
	return main._megamanta_game


## Odottaa, että peli päättyy ja main käsittelee lopun (finished -> _on_megamanta_finished).
func _wait_end(limit := 30.0) -> void:
	var t0 := Time.get_ticks_msec()
	while main._megamanta_game != null and Time.get_ticks_msec() - t0 < limit * 1000.0:
		await get_tree().process_frame
	await _frames(3)


## Käynnistää haasteen luukulta (kuten pelaaja: E pääpisteessä ja valinta) ja odottaa alkulaskennan.
func _start(countdown := true) -> Node3D:
	main._on_kajaani_acted("manta_paa")
	main._talk_box._pages.clear()
	main._talk_choose("megamanta")
	var g: Node3D = _game()
	if g != null and countdown:
		while g._t < 0.05:
			await get_tree().process_frame
	return g


## Kameran kuvatason pikselikoko pisteiden välillä (rajaus lasketaan, ei arvata).
func _px(cam: Camera3D, a: Vector3, b: Vector3) -> float:
	return cam.unproject_position(a).distance_to(cam.unproject_position(b))


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.quests = load("res://scripts/quests.gd").new()
	main.endings = Endings.new()
	main.money = 100.0
	main.clock_min = 12.0 * 60.0
	main._megamanta_record = main.MANTA_REKORDI0
	main._megamanta_holder = main.MANTA_HOLDER0
	main._megamanta_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var kj: Node3D = main.kajaani
	_ok(kj.manta_root != null and kj.manta_board != null and kj.manta_porukka != null, "kioski, taulu ja porukka rakennettu")
	var F: Transform3D = kj.global_transform * kj.manta_frame  # haastekehys globaalina
	# 1 Luukku: vihje ja valikko.
	var sp: Vector3 = kj.spots.manta_paa[0]
	var to_hatch: Vector3 = (kj.manta_root.transform.basis * Vector3(0, 0, -1))
	kj.enter_at(sp, atan2(-to_hatch.x, -to_hatch.z) + PI)
	await _frames(15)
	main._manta_tick()
	await _frames(5)
	print("MM luukku: vihje '%s'" % kj.hint)
	_ok(kj.hint.contains("Mantan"), "luukun vihje")
	await _snap("01_luukku")
	main._on_kajaani_acted("manta_paa")
	var ids: Array = main._talk_options("manta").filter(func(o): return o.enabled).map(func(o): return o.id)
	print("MM valikko pääpisteessä: %s" % [ids])
	_ok("megamanta" in ids, "haaste tarjolla pääpisteessä")
	await _snap("02_valikko")
	main._talk_box.close()
	main._manta_paa = false
	_ok(not main._talk_options("manta").any(func(o): return o.id == "megamanta"), "ei haastetta linja-autoaseman pisteessä")
	# Yleiskuvat: terassi, pöytä ja taulu (vapaa kamera). Päiväkirjailmoitus pois kuvan päältä.
	main._msg.text = ""
	main._msg_time = 0.0
	var oc := Camera3D.new()
	main.add_child(oc)
	oc.current = true
	var shot_at := func(name: String, eye: Vector3, look: Vector3, fov: float) -> void:
		oc.fov = fov
		oc.look_at_from_position(F * eye, F * look)
		await _frames(6)
		await _snap(name)
	await shot_at.call("03_terassi", Vector3(0.6, 3.0, 4.6), Vector3(0, 0.8, -1.0), 55.0)
	await shot_at.call("04_taulu", Vector3(0.0, 1.7, 0.4), G.BOARD + Vector3(0, -0.05, 0), 40.0)
	oc.current = false
	kj.walker.activate_camera()
	# 2 Aloitus: hinta, tila, myyjä luukulta pöydän ääreen.
	var m0: float = main.money
	var g: Node3D = await _start(false)
	_ok(g != null and main.state == "minigame", "haaste alkoi (tila %s)" % main.state)
	_ok(absf(m0 - main.money - main.MANTA_MENU.mega[1]) < 0.01, "hinta %.2f mk" % (m0 - main.money))
	_ok(not kj.manta_seller.visible, "myyjä lähti luukulta")
	await _wait(0.6)
	await _snap("05_alkulaskenta")
	while g._t < 0.05:
		await get_tree().process_frame
	await _frames(4)
	await _snap("06_aloitus")
	# Annoksen koko ruudulla: koko sämpylä ja pienin täyte (tomaatti) vähintään 40 px.
	var cam: Camera3D = g._cam
	var m: Node3D = g._manta
	var wpx := _px(cam, m.to_global(Vector3(-G.HL, 0.03, 0)), m.to_global(Vector3(G.HL, 0.03, 0)))
	var tpx := _px(cam, m.to_global(Vector3(0, 0.05, 0.03)), m.to_global(Vector3(0.033, 0.05, 0.03)))
	var cpos := cam.unproject_position(m.to_global(Vector3(0, 0.04, 0)))
	print("MM annos ruudulla: leveys %.0f px, tomaatti %.0f px, keskipiste %s" % [wpx, tpx, cpos.round()])
	_ok(wpx > 300.0 and tpx >= 40.0, "annos ja täytteet isoina")
	# Kommentoijat: läpimenot ja kuvat eri suunnista.
	var bad := 0
	for k in g._people:
		bad += Asento.solids(g._people[k], main, 2.0)
	_ok(bad == 0, "kommentoijissa ei läpimenoja (%d)" % bad)
	var vc := Camera3D.new()
	main.add_child(vc)
	vc.current = true
	await Asento.views(vc, _path("x").get_base_dir(), _path("07_kommentoijat").get_file().get_basename(), F * Vector3(0.2, 0.9, -0.4), 2.6,
		F.basis * Vector3(0, 0, 1), false)
	vc.current = false
	cam.current = true
	# 3 Haukku.
	var b0: float = g._belly
	_ok(g.bite(), "haukku")
	_ok(not g._slices[0].visible and g._belly > b0 and g._heat > 0.0, "pala katosi, vatsa %.3f, poltto %.3f" % [g._belly, g._heat])
	await _wait(0.08)
	await _snap("08_haukku")
	_ok(not g.bite(), "haukku ei käy ennen pureskelua")
	await _wait(0.4)
	await _snap("09_pureskelu")
	_ok(g.chew("L") and not g.chew("L") and g.chew("R") and g._chew == 0, "pureskelu vuorotellen")
	# Syömisen vaiheet (sama kamera): 0, 2, 4, 6 haukkua.
	for nb in [2, 4, 6]:
		while g._bite < nb:
			g._chew = 0
			g.bite()
		g._chew = 0
		g._jaw = 0.0
		g._heat = 0.2
		g._belly = 0.2
		await _wait(0.3)
		await _snap("10_vaihe_%d" % nb)
	# 4 Limu.
	g._heat = 0.6
	g._belly = 0.5
	_ok(g.soda(), "limu")
	_ok(absf(g._heat - 0.3) < 0.01 and absf(g._belly - 0.4) < 0.01, "limu laski polttoa (%.2f) ja vatsaa (%.2f)" % [g._heat, g._belly])
	await _wait(0.5)
	await _snap("11_limu")
	await _wait(0.8)
	# 5 Poltto täynnä.
	g._chew = 0
	g._soda_t = 0.0
	g._heat = 0.93
	g._belly = 0.3
	g._event("hot")
	g.bite()
	await _frames(2)
	_ok(g._done and g._reason == "poltto", "täysi poltto päätti (syy '%s')" % g._reason)
	await _wait(0.3)
	await _snap("12_poltto")
	await _wait_end()
	print("MM poltto: viesti '%s'" % main._msg.text.left(90))
	_ok(main.state == "in_kajaani" and kj.walker.visible and kj.manta_seller.visible, "takaisin kadulle, myyjä luukulla")
	_ok(main._megamanta_record == 16 and main._megamanta_day == main.day, "ennätys ennallaan, päivä kirjattu")
	main._on_kajaani_acted("manta_paa")
	var opt: Array = main._talk_options("manta").filter(func(o): return o.id == "megamanta")
	_ok(not opt.is_empty() and not opt[0].enabled, "kerran päivässä (%s)" % [opt[0].reason if not opt.is_empty() else "-"])
	main._talk_box.close()
	# 6 Vatsa täynnä.
	main._megamanta_day = -1
	g = await _start()
	g._belly = 0.96
	g.bite()
	await _frames(2)
	_ok(g._done and g._reason == "vatsa", "täysi vatsa päätti (syy '%s')" % g._reason)
	await _wait(0.3)
	await _snap("13_vatsa")
	await _wait_end()
	# 7 Ennätys ja legendaarinen hetki.
	main._megamanta_day = -1
	main.money = 100.0
	var maine0: float = main.maine
	g = await _start()
	_ok(g.legend, "ensimmäinen ennätys lavastetaan")
	for i in 16:
		g._chew = 0
		g._belly = 0.3
		g._heat = 0.2
		g.bite()
	await _wait(0.2)
	await _snap("14_tasapeli")
	g._chew = 0
	g.bite()
	_ok(g._bites == 17, "17 haukkua")
	await _wait(0.25)
	await _snap("15_ennatys")
	g._finish("aika", "Aika loppu! %s." % G.mantas_text(g._bites))
	var lg: Node = null
	var t0 := Time.get_ticks_msec()
	while lg == null and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
		if is_instance_valid(g):
			for c in g.get_children():
				if c is CanvasLayer and c.has_signal("finished") and "phase" in c:
					lg = c
	_ok(lg != null, "legenda alkoi")
	if lg != null:
		var plan := [["lasku", 1.4, "16_lasku"], ["lasku", 2.6, "17_lasku_myyja"], ["paperit", 1.5, "18_paperit"],
			["paperit", 99.0, "19_paperit_loppu"], ["mitta", 1.9, "20_mitta_lahi"], ["mitta", 3.4, "21_mitta"],
			["taulu", 1.0, "22_taulu_viiva"], ["taulu", 4.8, "23_taulu_lappu"], ["royhtays", 1.9, "24_royhtays"],
			["otsikko", 2.2, "25_otsikko"]]
		for p in plan:
			var t1 := Time.get_ticks_msec()
			while is_instance_valid(lg) and (lg.phase != p[0] or lg._t < minf(p[1], float(lg._dur[p[0]]) - 0.25)) \
					and Time.get_ticks_msec() - t1 < 40000:
				if is_instance_valid(lg) and ["lasku", "paperit", "mitta", "taulu", "royhtays", "otsikko"].find(lg.phase) \
						> ["lasku", "paperit", "mitta", "taulu", "royhtays", "otsikko"].find(p[0]):
					break
				await get_tree().process_frame
			if not is_instance_valid(lg):
				_vika("legenda päättyi ennen vaihetta %s" % p[0])
				break
			await _snap(p[2])
			if p[2] in ["18_paperit", "23_taulu_lappu", "25_otsikko"]:
				var lb := 0
				for k in lg.people:
					lb += Asento.solids(lg.people[k], main, 2.0)
				if p[2] != "18_paperit":
					lb += Asento.solids(lg._me, main, 2.0)
				_ok(lb == 0, "legenda %s: ei läpimenoja (%d)" % [p[0], lb])
	await _wait_end(60.0)
	print("MM ennätys: %s %d, maine %.0f -> %.0f, viesti '%s'" % [main._megamanta_holder, main._megamanta_record, maine0, main.maine, main._msg.text.left(80)])
	_ok(main._megamanta_record == 17 and main._megamanta_holder == main.MANTA_ME, "uusi ennätys kirjattu")
	_ok(int(main.endings.counts.get("megamanta", 0)) == 1, "legendaarinen hetki kirjattu (%s)" % [main.endings.counts])
	var bt := ""
	for l in kj.manta_board.find_children("*", "Label3D", true, false):
		bt = (l as Label3D).text
	print("MM taulu: %s" % bt.replace("\n", " / "))
	_ok(bt.contains(main.MANTA_ME) and bt.contains("2,1"), "taulun teksti päivittyi")
	oc.current = true
	await shot_at.call("26_taulu_jalkeen", Vector3(0.0, 1.7, 0.4), G.BOARD + Vector3(0, -0.05, 0), 40.0)
	oc.current = false
	kj.walker.activate_camera()
	# 8 Toinen kerta: muistelu, ei legendaa; luovutus.
	main._megamanta_day = -1
	g = await _start(false)
	_ok(g != null and not g.legend and g.recall and not g._bub.is_empty(), "muistelu toisella kerralla (%s)" % [g._bub if g != null else {}])
	await _wait(0.4)
	await _snap("27_muistelu")
	g._finish("luovutus", "Luovutit.")
	await _wait_end()
	# 9 Iltaporukka.
	main.clock_min = 17.5 * 60.0
	main._manta_tick()
	_ok(not kj.manta_porukka.visible and not kj.spots.has("manta_porukka"), "porukka ei vielä klo 17.30")
	main.clock_min = 19.0 * 60.0
	await _frames(3)
	_ok(kj.manta_porukka.visible and kj.spots.has("manta_porukka"), "porukka klo 19")
	kj.enter_at(kj.spots.manta_porukka[0] + Vector3(1.9, 0, 1.1), 0.0)  # porukan ulkopuolelle (kävelijä ei koske nuoriin)
	await _frames(12)
	print("MM porukka: vihje '%s'" % kj.hint)
	_ok(kj.hint.contains("iltaporukka"), "porukan puhepiste")
	main._on_kajaani_acted("manta_porukka")
	await _snap("28_porukka_puhe")
	for i in 90:  # juoru arvotaan 13:sta: 16 yritystä jäi ilman noin 7 %:ssa ajoista
		main._talk_who = "manta_porukka"
		main._talk_choose("juttu")
	main._talk_box.close()
	_ok("juoru_megamanta" in main.tilat.firsts or "juoru_tero" in main.tilat.firsts, "juorut kuultu")
	var pp: Vector3 = kj.global_transform * kj.manta_porukka_pos
	oc.current = true
	oc.fov = 50.0
	oc.look_at_from_position(pp + (F.basis * Vector3(0, 0, 1)) * 2.0 + Vector3(-4.0, 2.4, 3.5), pp + Vector3(0, 1.0, 0))
	await _frames(6)
	await _snap("29_iltaporukka")
	var pb := 0
	for c in kj.manta_porukka.get_children():
		if c.has_method("bone_position"):
			pb += Asento.solids(c, main, 2.0)
	_ok(pb == 0, "porukassa ei läpimenoja (%d)" % pb)
	oc.current = false
	kj.walker.activate_camera()
	main.clock_min = 23.5 * 60.0
	await _frames(3)
	_ok(not kj.manta_porukka.visible, "porukka lähti klo 23.30")
	# 10 Tallennus.
	main._save_game()
	main._megamanta_record = 3
	main._megamanta_holder = "x"
	main._megamanta_day = -5
	main._load_game()
	_ok(main._megamanta_record == 17 and main._megamanta_holder == main.MANTA_ME and main._megamanta_day == main.day, "tallennus palautti ennätyksen ja päivän")
	var d: Dictionary = main.journal_data()
	var side: Array = d.side.filter(func(q): return q.id == "megamanta")
	_ok(not side.is_empty() and side[0].done, "päiväkirjassa Mega Manta -haaste tehtynä")
	print("MM valmis, vikoja %d" % vikoja)
