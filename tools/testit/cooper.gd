extends Node
## Cooperin testi Prikaatinkentällä (scripts/cooper_game.gd, retki_varuskunta.gd track, main.gd _start_cooper).
## Ajo: aja.sh scene cooper  (kuvat <polku>_cooper_*.png).
## Tarkistaa: E-paikka ja vihje radan vieressä, kiinni klo 17, rata (kierros n. 400 m, jatkuva), alku, kamera (juoksija
## ruudulla ja tarpeeksi iso), tasainen vauhti (ei happoja, matka kunnon mukaan), vauhtimallien matkat, loppu ja palkinnot,
## tallennus, toinen kerta samana päivänä, sekä liian kova alku (hapot, huonompi tulos) ja keskeytys.

const Game := preload("res://scripts/cooper_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("CO OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_cooper_" + suffix + ".png")
	return "user://cooper_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


## Ajaa pelin loppuun: pace_fn(state) -> tavoitevauhti. Palauttaa tuloksen; ottaa kuvat annetuilla nimillä.
func _run(g, pace_fn: Callable, shots: bool) -> Dictionary:
	var res := {}
	g.finished.connect(func(r: Dictionary) -> void: res.merge(r))
	var taken := {}
	var pacer_s := []
	Engine.time_scale = 4.0
	var guard := 0
	while res.is_empty() and guard < 20000:
		guard += 1
		if not is_instance_valid(g):
			break
		var st: Dictionary = g.state()
		g.bot_pace = pace_fn.call(st)
		if shots:
			if not taken.has("juoksu") and st.t > 100.0:
				taken["juoksu"] = true
				await _snap("juoksu")
				_frame_check(g, "juoksu")
			var S: float = g.track.S
			var sl := fposmod(float(st.s), g.lap_len())
			if not taken.has("kaarre") and st.t > 200.0 and sl > S + 20.0 and sl < S + 60.0:
				taken["kaarre"] = true
				await _snap("kaarre")
				_frame_check(g, "kaarre")
		if st.phase == "loppu" and pacer_s.is_empty():  # ennen kuvaa: peli voi vapautua kuvan aikana
			for pc in g._pacers:
				pacer_s.append(float(pc.s))
			if shots:  # oikealla nopeudella: hidas kone ei ehdi loppuruudun yli
				Engine.time_scale = 1.0
				await get_tree().create_timer(1.2).timeout
				await _snap("loppu")
				Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0
	res["pacers"] = pacer_s
	return res


func _frame_check(g, what: String) -> void:
	var cam: Camera3D = g._cam
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var me: Node3D = g._me
	var foot := cam.unproject_position(me.global_position)
	var head := cam.unproject_position(me.global_position + Vector3(0, 1.75, 0))
	var h := foot.distance_to(head)
	print("CO rajaus %s: juoksija %.0f px, jalat %s, pää %s / %s" % [what, h, foot.round(), head.round(), vs])
	_ok(h > 160.0 and h < 520.0, "juoksija sopivan kokoinen (%s, %.0f px)" % [what, h])
	_ok(Rect2(Vector2.ZERO, vs).has_point(foot) and Rect2(Vector2(0, 60), vs - Vector2(0, 60)).has_point(head), "juoksija ruudulla (%s)" % what)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.tilat.firsts.erase("cooper")
	main.tilat.firsts.erase("cooper_kiitettava")
	main.cooper_best = 0
	main._cooper_day = -1
	while main._weekday() >= 5:
		main.day += 1
	main._open_varuskunta()
	await _frames(30)
	var vk = main.retki_int
	_ok(vk.spots.has("cooper") and not vk.track.is_empty(), "rata ja E-paikka")
	if not vk.spots.has("cooper"):
		get_tree().quit()
		return
	# Rata: kierros n. 400 m ja keskilinja jatkuva.
	var g0 = Game.new()
	g0.track = vk.track
	var L: float = g0.lap_len()
	var jump := 0.0
	for i in int(L):
		jump = maxf(jump, absf(g0.track_pos(i + 1.0).distance_to(g0.track_pos(float(i))) - 1.0))
	g0.free()
	print("CO kierros %.1f m, suurin poikkeama metrin askeleessa %.3f m" % [L, jump])
	_ok(absf(L - 400.0) < 1.0, "kierros 400 m (%.1f m)" % L)
	_ok(jump < 0.02, "rata jatkuva")
	var w: Node3D = vk.walker
	w.position = vk.spots.cooper[0] + Vector3(0, 0.4, 0)
	await _frames(10)
	print("CO vihje '%s'" % vk.hint)
	_ok(vk.hint.contains("Cooperin testi"), "E-paikan vihje")
	await _snap("paikka")
	main.clock_min = 17.0 * 60.0
	main._on_retki_acted("cooper")
	await _frames(4)
	_ok(main._cooper_game == null, "kiinni klo 17 ('%s')" % main._msg.text)

	# --- Tasainen vauhti juuri kunnon kohdalla, loppukiri viimeisellä minuutilla.
	main.clock_min = 10.0 * 60.0
	main.tilat.add("stamina", 1.0)
	var vs_v: float = main.cooper_vs()
	main._on_retki_acted("cooper")
	await _frames(6)
	var g = main._cooper_game
	_ok(g != null and main.state == "minigame", "testi alkoi (vs %.2f m/s)" % vs_v)
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	g.bot_pace = 0.0
	_ok(not vk.walker.visible, "kävelijä piilossa pelin ajan")
	await _frames(10)
	await _snap("alku")
	_frame_check(g, "alku")
	var t_clock: float = main.clock_min
	var even := func(st: Dictionary) -> float: return vs_v + 0.2 if st.t < 670.0 else vs_v + 0.9
	var r: Dictionary = await _run(g, even, true)
	print("CO tasainen: %s" % r)
	var m := float(r.get("m", 0.0))
	_ok(not r.get("quit", true), "testi juostiin loppuun")
	_ok(int(r.get("hapot", 9)) == 0, "tasaisella vauhdilla ei happoja")
	_ok(absf(m - (vs_v * 720.0 + 190.0)) < 80.0, "matka kunnon mukaan (%.0f m, vs %.2f)" % [m, vs_v])
	var pz: Array = r.get("pacers", [])
	for i in pz.size():
		var goal: float = Game.PACERS[i][2]
		var start := 0.0
		var run_m: float = float(pz[i]) - start
		print("CO vauhtimalli %s: %.0f m (tavoite %.0f)" % [Game.PACERS[i][0], run_m, goal])
		_ok(absf(run_m - goal) < 80.0, "vauhtimalli %s lähellä tavoitetta" % Game.PACERS[i][0])
	await _frames(10)
	print("CO lopussa: tila %s, kello +%.0f min, ennätys %d, viesti '%s'" % [main.state, main.clock_min - t_clock, main.cooper_best, main._msg.text])
	_ok(main.state == "in_retki" and main._cooper_game == null and vk.walker.visible and vk.walker.controls_enabled, "takaisin kentälle")
	_ok(main.cooper_best == roundi(m) and "cooper" in main.tilat.firsts, "ennätys ja päiväkirja")
	_ok(main._msg.text.contains("%d m" % roundi(m)), "tulosviesti")
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("varuskunta", "cooper_ennatys", 0)) == roundi(m) and int(cfg.get_value("paivarajat", "cooper", -1)) == main.day, "tallennus")
	await _snap("lopussa_kentta")
	main._on_retki_acted("cooper")
	await _frames(4)
	_ok(main._cooper_game == null and main._msg.text.contains("jo tänään"), "toista kertaa ei samana päivänä")

	# --- Liian kova alku: hapot ja huonompi tulos samalla kunnolla.
	main._start_cooper(true)
	await _frames(4)
	g = main._cooper_game
	g.bot = true
	g.vs = vs_v
	var fast := func(st: Dictionary) -> float: return 5.6 if st.t < 200.0 else vs_v + 0.2 if st.t < 670.0 else vs_v + 0.9
	var seen := {}
	var fast_snap := func(st: Dictionary) -> float:
		if int(st.hapot) > 0 and not seen.has("h"):
			seen["h"] = true
		return fast.call(st)
	var r2: Dictionary = await _run(g, fast_snap, false)
	print("CO kova alku: %s" % r2)
	_ok(int(r2.get("hapot", 0)) >= 1, "liian kova alku vie happoihin")
	_ok(float(r2.get("m", 9999.0)) < m - 60.0, "kova alku antaa huonomman tuloksen (%.0f < %.0f)" % [float(r2.get("m", 0.0)), m])
	_ok(main.cooper_best == roundi(m), "ennätys ei laske")

	# --- Keskeytys.
	main._start_cooper(true)
	await _frames(30)
	g = main._cooper_game
	g.bot = true
	g.bot_quit = true
	await _frames(6)
	_ok(main._cooper_game == null and main._msg.text.contains("Keskeytit"), "keskeytys")
	# Arvosanat.
	_ok(Game.grade(3010.0) == "Kiitettävä" and Game.grade(2750.0) == "Hyvä" and Game.grade(2100.0) == "Heikko", "arvosanarajat")
	print("CO valmis, vikoja %d" % vikoja)
