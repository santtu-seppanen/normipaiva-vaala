extends Node
## Kranaatinheittimen kertausharjoitus (scripts/kranaatinheitin_game.gd, main.gd _start_kranaatinheitin): kaikki vaiheet
## kuvina ja mittauksina. Ajo: tools/testit/aja.sh scene kranaatinheitin
## 1 aikaikkuna (viikonloppu, ilta, humala, kerran päivässä), 2 johtaja: varustus, rooli, pystytys, väärä järjestys, väärä
## toisto ja KORJAA, haarukointi, tehoammunta, kolme maalia, tulos ja palkinto, 3 suuntaaja: toisto, ruuvit näppäimillä
## (hienosäätö hitaampi), liian aikainen VALMIS (hajonta), tulos, 4 rikkeet (LATAA ennen TULI, ei kuulosuojaimia,
## turvakulma), Esc kesken, 5 osuman johdonmukaisuus (K10), läpimenot (Asento.solids) ja kuvat edestä/päädystä/ylhäältä,
## 6 ruutuaika. Kuvat: <shot>_krh_*.png ja user://kranaatinheitin/*_koottu.png.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main: Node3D
var vikoja := 0
var out := "user://kranaatinheitin"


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
			return a.substr(7).replace(".png", "_krh_" + suffix + ".png")
	return out.path_join(suffix + ".png")


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var ts := Engine.time_scale
	Engine.time_scale = 1.0
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path(suffix))
	print("kuva ", suffix)
	Engine.time_scale = ts


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) * Engine.time_scale < sec * 1000.0:
		await get_tree().process_frame


## Odottaa, kunnes cond on tosi (pelin aikaa enintään sec); palauttaa onnistuiko.
func _until(cond: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if (Time.get_ticks_msec() - t0) * Engine.time_scale > sec * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _game() -> CanvasLayer:
	return main._krh_game


func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	if "--krh=asennot" in OS.get_cmdline_user_args():
		await _asennot()  # pikaosa: vain asennot ja kuvat
		print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))
		return
	main.tilat.values["humala"] = 0.0
	main.state = "ulkona"
	# 1 Aikaikkuna.
	main.day = 6  # lauantai
	main.clock_min = 9.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "lauantaina ei harjoitusta")
	main.day = 1
	main.clock_min = 17.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "maanantaina klo 17 ei harjoitusta")
	main.clock_min = 9.0 * 60.0
	main.tilat.values["humala"] = 0.6
	_ok(not main._start_kranaatinheitin(), "humalassa ei päästä sisään")
	main.tilat.values["humala"] = 0.0
	await _johtaja()
	main.clock_min = 9.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "kerran päivässä")
	main.day = 2
	main.clock_min = 9.0 * 60.0
	await _suuntaaja()
	await _rikkeet()
	await _esc()
	_johdonmukaisuus()
	await _asennot()
	print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))


# --- 2 Johtaja -----------------------------------------------------------------------------------------------

func _johtaja() -> void:
	var money0: float = main.money
	var maine0: float = main.maine
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ma klo 9")
	var g := _game()
	g.auto = true
	g.rng.seed = 4242
	_ok("kranaatinheitin_ilmoittautui" in main.tilat.firsts, "päiväkirjatehtävä tiedoksi ilmoittautumisesta")
	var jd: Dictionary = main.journal_data()
	_ok(str(jd).contains("Kertausharjoitus"), "päiväkirjassa Kertausharjoitus")
	await _wait(1.0)
	await _snap("01_varustus")
	g.advance()
	await _wait(1.2)
	_ok(g._people.has("pelaaja") and g._uniform, "varusvarasto: pelaajan hahmo maastopuvussa")
	await _snap("02_varustus_puku")
	g.advance()
	g.advance()
	_ok(g.phase == "rooli", "rooli valittavana (vaihe %s)" % g.phase)
	await _wait(0.6)
	await _snap("03_rooli")
	g.choose("johtaja")
	await _wait(1.2)
	await _snap("03b_johtaja_paikalla")  # pelaaja maastopuvussa johtajan paikalla
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	await _snap("04_pystytys")
	g.advance()
	_ok(g.phase == "havainto_info", "pystytyksen jälkeen havainto")
	await _wait(1.0)
	await _snap("05_havainto_kiikari")
	g.advance()
	_ok(g.phase == "kasky", "komentovaihe")
	# Väärä järjestys: korotus ensin -> Häh?, ei laukausta.
	g.give("korotus")
	await _wait(1.0)
	_ok(g._order_err == 1 and g._cmd.is_empty() and g._shots == 0, "väärä järjestys: kysymys eikä laukausta (virheitä %d)" % g._order_err)
	await _snap("06a_vaara_jarjestys")
	g.toggle_muffs()
	g.force_misread = 1
	Engine.time_scale = 2.0
	var shots := {"lataus": false, "laukaus": false, "lento": false, "osuma": false, "korjaus": false, "teho": false}
	for ti in 3:
		await _johtaja_target(g, ti, shots)
		if ti == 0:
			g.force_misread = 0
	Engine.time_scale = 1.0
	_ok(await _until(func() -> bool: return g.phase == "tulos", 20.0), "tulos")
	await _wait(1.5)
	await _snap("14_tulos_johtaja")
	var grade: String = g.grade()
	print("KRH johtaja: arvosana %s pisteet %.0f tulokset %s" % [grade, g.score(), str(g._results)])
	g.advance()
	await _frames(4)
	_ok(main._krh_game == null and main.state == "ulkona", "palasi peliin (tila %s)" % main.state)
	_ok(main.money > money0, "palkka: %.2f -> %.2f" % [money0, main.money])
	_ok(main.maine >= maine0, "maine: %.1f -> %.1f" % [maine0, main.maine])
	if grade in ["Kiitettävä", "Hyvä", "Tyydyttävä"]:
		_ok("kranaatinheitin_johtaja" in main.tilat.firsts, "tehtävä merkitty tehdyksi (johtaja)")
		main.quests.update_done(main.tilat.firsts, main.quest_flag, main.day)
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "kranaatinheitin", -1)) == main.day, "päiväraja tallentui")


func _johtaja_target(g: CanvasLayer, ti: int, shots: Dictionary) -> void:
	var t: Dictionary = G.TARGETS[ti]
	var guard := 0
	while g.target_i == ti and guard < 14:
		guard += 1
		if g.phase == "havainto_info":
			g.advance()
		if not await _until(func() -> bool: return g.phase == "kasky" or g.target_i != ti or g.phase == "tulos", 40.0):
			_vika("maali %d: komentovaihe ei alkanut (vaihe %s)" % [ti + 1, g.phase])
			return
		if g.target_i != ti or g.phase == "tulos":
			return
		await _wait(0.3)
		if g._cmd_new:
			for id in ["varoitus", "ammus", "yksi"]:
				g.give(id)
				await _wait(0.5)
			g.val_s = t.est_s
			g.give("suunta")
			await _wait(1.0)
			if ti == 0:
				_ok(g._misread and g.heard_s != g.ordered_s, "NPC toisti suunnan väärin (%s vs %s)" % [g.heard_s, g.ordered_s])
				await _snap("06_komento_vaara_toisto")
				g.give("korjaa")
				await _wait(1.0)
				_ok(not g._misread and g.heard_s == g.ordered_s, "KORJAA: toisto oikein (%s)" % g.heard_s)
				await _snap("07_korjaa")
			g.val_e = roundf(G.e_for(t.est_r) / 10.0) * 10.0
			g.give("korotus")
			await _wait(0.5)
			g.give("tuli")
		elif g._hit:
			g.give("teho")
			await _wait(0.5)
			g.give("korotus")
			await _wait(0.5)
			if not shots.teho:
				shots.teho = true
				await _snap("13_tehoammunta_komento")
			g.give("tuli")
		else:
			var last: Vector3 = g._impacts[-1]
			var tp := G.ground_at(t.s, t.r)
			var lat: float = g._lateral_mils(last, tp)
			var dr := Vector2(last.x, last.z).length() - Vector2(tp.x, tp.z).length()
			var ns := roundf(g.ordered_s - lat)
			g.val_e = clampf(roundf((g.ordered_e + dr / 1.5) / 5.0) * 5.0, G.E_MIN, G.E_MAX)
			if absf(ns - g.ordered_s) >= 1.0:
				g.val_s = ns
				g.give("suunta")
				await _wait(0.5)
			g.give("korotus")
			await _wait(0.5)
			if not shots.korjaus:
				shots.korjaus = true
				await _snap("12_korjaus_jatkokomento")
			g.give("tuli")
		# Laukaus: lataus, pamaus, lento ja osuma kuviin (ensimmäiseltä kerralta).
		await _until(func() -> bool: return g._held != null or g.phase == "rike", 12.0)
		if not shots.lataus and g._held != null:
			shots.lataus = true
			await _snap("08_lataus")
		await _until(func() -> bool: return g._flash_t > 0.0 or g.phase == "rike", 6.0)
		if not shots.laukaus:
			shots.laukaus = true
			await _snap("09_laukaus")
		if not shots.lento:
			await _until(func() -> bool: return g._cam_mode == "lento" and not g._flying.is_empty(), 2.0)
			await _wait(0.4)
			shots.lento = true
			await _snap("10_lento")
		await _until(func() -> bool: return g.phase == "havainto" or g.phase == "rike", 20.0)
		if not shots.osuma:
			shots.osuma = true
			await _snap("11_osuma_kiikari")
		await _until(func() -> bool: return g.phase != "havainto", 12.0)
	print("KRH maali %d: laukauksia %d" % [ti + 1, g._results[-1].shots if not g._results.is_empty() else -1])


# --- 3 Suuntaaja -----------------------------------------------------------------------------------------------

func _suuntaaja() -> void:
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ti")
	var g := _game()
	g.auto = true
	g.rng.seed = 777
	g.advance()
	g.advance()
	g.advance()
	g.choose("suuntaaja")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	g.toggle_muffs()
	g.advance()
	await _wait(0.5)
	g.advance()
	# Ruuvit näppäimillä asetuksista (K13): suuntaruuvi oikealle normaalisti ja hienosäädöllä.
	var lays := 0
	var early_done := false
	Engine.time_scale = 2.0
	while g.phase != "tulos" and lays < 16:
		if not await _until(func() -> bool: return g.phase in ["suuntaus", "tulos", "havainto_info"] or not g._pending.is_empty(), 40.0):
			_vika("suuntaaja: jumissa vaiheessa %s" % g.phase)
			break
		if g.phase == "tulos":
			break
		if g.phase == "havainto_info":
			g.advance()
			continue
		if not g._pending.is_empty():
			await _wait(0.4)
			if lays == 0 and g._pending[0] == "suunta":
				await _snap("21_komento_toisto")
			g.repeat()
			continue
		# Suuntaus.
		lays += 1
		if lays == 1:
			Engine.time_scale = 1.0
			g.auto = false
			var s0: float = g.tube_s
			Input.action_press("right")
			await _frames(20)
			Input.action_release("right")
			var fast: float = g.tube_s - s0
			s0 = g.tube_s
			Input.action_press("sprint")
			Input.action_press("right")
			await _frames(20)
			Input.action_release("right")
			Input.action_release("sprint")
			var slow: float = g.tube_s - s0
			g.auto = true
			_ok(fast > 0.5 and slow > 0.0 and slow < fast * 0.5, "suuntaruuvi näppäimellä: normaali %.2f, hienosäätö %.2f piirua / 20 ruutua" % [fast, slow])
			await _snap("22_suuntaus_ennen")
			Engine.time_scale = 2.0
		var es: float = g.ordered_s - g.tube_s
		var ee: float = g.sight_e - g.tube_e
		var early := lays == 2 and not early_done
		g.turn_screws(es, ee, 0.0)
		g.turn_screws(0.0, 0.0, -g.tilt + (3.0 if early else 0.0))
		await _wait(0.3)
		if lays == 1:
			await _snap("22_suuntaus_valmis")
		if early:
			early_done = true
			await _snap("23_hajonta_libelli")
		var n_before: int = g._layings.size()
		g.report_ready()
		_ok(g._layings.size() == n_before + 1, "VALMIS kirjautui (suuntaus %d)" % lays)
		if early:
			_ok(g._spread > 1.5 and g._layings[-1].pts < 90.0, "liian aikainen VALMIS: hajonta %.1f, pisteet %.0f (ei rike: %s)" % [g._spread, g._layings[-1].pts, g._rike == ""])
		if lays == 1:
			await _until(func() -> bool: return g._flash_t > 0.0, 8.0)
			await _snap("24_laukaus_suuntaaja")
			await _until(func() -> bool: return g.phase == "havainto", 15.0)
			await _snap("25_osuma_suuntaaja")
		await _until(func() -> bool: return g.phase != "kasky" or not g._pending.is_empty(), 20.0)
	Engine.time_scale = 1.0
	_ok(await _until(func() -> bool: return g.phase == "tulos", 30.0), "suuntaaja: tulos (suuntauksia %d)" % lays)
	await _wait(1.0)
	await _snap("26_tulos_suuntaaja")
	print("KRH suuntaaja: arvosana %s pisteet %.0f" % [g.grade(), g.score()])
	var grade: String = g.grade()
	g.advance()
	await _frames(4)
	if grade in ["Kiitettävä", "Hyvä", "Tyydyttävä"]:
		_ok("kranaatinheitin_suuntaaja" in main.tilat.firsts, "tehtävä (suuntaaja) läpi")


# --- 4 Rikkeet ja Esc ------------------------------------------------------------------------------------------

func _fresh(r: String, muffs: bool) -> CanvasLayer:
	var g: CanvasLayer = G.new()
	g.auto = true
	g.rng.seed = 5
	main.add_child(g)
	await _frames(3)
	g.advance(); g.advance(); g.advance()
	g.choose(r)
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	if muffs:
		g.toggle_muffs()
	g.advance()
	g.advance()
	return g


func _rikkeet() -> void:
	Engine.time_scale = 2.0
	var g := await _fresh("johtaja", true)
	g.give("varoitus")
	await _wait(0.4)
	g.give("lataa")
	await _wait(1.0)
	_ok(g.phase == "rike" and g._rike.begins_with("Lataus"), "LATAA ennen TULI = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _wait(1.0)
	await _snap("31_rike_lataa")
	g._finish(false)
	await _frames(3)
	Engine.time_scale = 2.0
	g = await _fresh("johtaja", true)
	for id in ["varoitus", "ammus", "yksi"]:
		g.give(id)
		await _wait(0.4)
	g.val_s = 3400.0
	g.give("suunta")
	await _wait(1.0)
	_ok(g.phase == "rike" and g._rike.begins_with("Suunta"), "suunta turvakulman ulkopuolelle = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _snap("33_rike_turvakulma")
	g._finish(false)
	await _frames(3)
	Engine.time_scale = 2.0
	g = await _fresh("suuntaaja", false)
	while g.phase == "kasky":
		await _until(func() -> bool: return not g._pending.is_empty() or g.phase != "kasky", 10.0)
		if g.phase != "kasky":
			break
		await _wait(0.3)
		g.repeat()
	g.turn_screws(g.ordered_s - g.tube_s, g.sight_e - g.tube_e, 0.0)
	g.turn_screws(0, 0, -g.tilt)
	g.report_ready()
	_ok(await _until(func() -> bool: return g.phase == "rike", 8.0) and g._rike.contains("kuulosuoj"), "laukaus ilman kuulosuojaimia = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _wait(1.0)
	await _snap("32_rike_suojaimet")
	g._finish(false)
	await _frames(3)


func _esc() -> void:
	main.day = 3
	main.clock_min = 10.0 * 60.0
	var m0: float = main.money
	var f0: float = main.maine
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ke")
	var g := _game()
	g.auto = true
	await _wait(0.5)
	g._finish(true)
	await _frames(4)
	_ok(main._krh_game == null and main.money == m0 and main.maine == f0, "Esc kesken: ei palkintoa (raha %.2f, maine %.1f)" % [main.money, main.maine])


# --- 5 Osuman johdonmukaisuus ja asennot ------------------------------------------------------------------------

func _johdonmukaisuus() -> void:
	var prev := Vector3.ZERO
	for i in 4:
		var s := 3100.0 + i * 10.0
		var p := G.ground_at(s, G.range_of(1050.0))
		if i > 0:
			_ok(p.x > prev.x, "suunta +10 siirtää osumaa oikealle: %.1f -> %.1f m (x)" % [prev.x, p.x])
		print("K10 suunta %d korotus 1050: osuma x %.1f z %.1f" % [int(s), p.x, p.z])
		prev = p
	var pr := INF
	for i in 4:
		var e := 1000.0 + i * 10.0
		var r := G.range_of(e)
		_ok(r < pr, "korotus +10 lyhentää kantamaa: %.1f m" % r)
		print("K10 korotus %d: kantama %.1f m" % [int(e), r])
		pr = r


func _asennot() -> void:
	var g: CanvasLayer = G.new()
	g.auto = true
	main.add_child(g)
	await _frames(3)
	g.advance(); g.advance(); g.advance()
	g.choose("suuntaaja")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	g.toggle_muffs()
	g._give_binoculars()
	# Lataaja pitää kranaattia putken suulla (kuten latauksessa).
	g._held = g._round()
	g._stage.add_child(g._held)
	var d: Vector3 = g._heitin.global_basis * g._tube_dir()
	g._held.global_basis = Basis(g._perp(d), d, g._perp(d).cross(d)).orthonormalized()
	g._held.global_position = g._muzzle() + d * 0.03
	g._people.lataaja.play("Idle", 0.0)
	await _frames(30)
	# Ruutuaika lavastuksessa (K24).
	var t0 := Time.get_ticks_usec()
	await _frames(120)
	var ms := (Time.get_ticks_usec() - t0) / 120000.0
	print("KRH ruutuaika %.2f ms" % ms)
	if ms > 16.7:
		print("KRH ruutuaika yli 16,7 ms (testikone, aja.sh-ikkuna; ei tarkistettu Keski-asetuksella)")
	_kadet(g)
	g._stage.position.y = 300.0  # pois pelimaailman kappaleiden luota (lavastus on omassa maailmassaan samoissa koordinaateissa)
	await _frames(6)
	var n := 0
	for r: String in g._people:
		var ch: Node3D = g._people[r]
		var k: int = Asento.solids(ch, g._stage)
		print("ASENTO KRH %s: %d läpimenoa" % [r, k])
		n += k
	print("ASENTO KRH yhteensä läpimenoja: %d" % n)
	var cam: Camera3D = g._cam
	g.set_process(false)
	var views := [["heitin", g._heitin.global_position + Vector3(0, 0.5, -0.2), 1.6],
		["suuntaaja", g._people.suuntaaja.global_position + Vector3(0.3, 0.6, -0.2), 1.2],
		["suuntaajan_kadet", g._heitin.to_global(g._heitin.get_meta("suuntaruuvi")) + Vector3(0.05, 0, 0), 0.5],
		["lataaja", g._held.global_position + Vector3(0, 0.1, 0), 0.9],
		["johtaja", g._people.johtaja.to_global(g._people.johtaja.bone_position("Head")), 0.7],
		["kranaatti", g._held.global_position + Vector3(0, 0.2, 0), 0.5]]
	for v in views:
		await Asento.views(cam, ProjectSettings.globalize_path(out), "krh_" + v[0], v[1], v[2], Vector3(0, 0, -1), false)
	g._finish(true)
	await _frames(3)


## Kädet: ranteen etäisyys tavoitteesta (IK ylsi), sormien suunta tavoitteeseen ja ranteen taite (kyynärvarsi vs. sormet).
func _kadet(g: CanvasLayer) -> void:
	for key: String in g.hand_goal:
		var lr := key.right(2)
		var ch: Node3D = g._people.get(key.left(key.length() - 2))
		if ch == null:
			continue
		var goal: Array = g.hand_goal[key]
		var hand := ch.to_global(ch.bone_position("hand" + lr))
		var elbow := ch.to_global(ch.bone_position("lowerarm" + lr))
		var mid := ch.to_global(ch.bone_position("middle_01" + lr))
		var fdir := (mid - hand).normalized()
		var reach := hand.distance_to(goal[0])
		var aim := rad_to_deg(fdir.angle_to(goal[1]))
		var bend := rad_to_deg((hand - elbow).normalized().angle_to(fdir))
		print("KÄSI %s: ranne %.3f m tavoitteesta, sormet %.0f° tavoitteesta, ranteen taite %.0f°" % [key, reach, aim, bend])
		if key.begins_with("lataaja") and g._held != null:
			var ax: Vector3 = g._held.global_basis.y.normalized()
			var o: Vector3 = g._held.global_position
			var rows: Array = []
			for bn in ["hand", "thumb_02", "thumb_03", "index_01", "index_03", "middle_01", "middle_03", "ring_03", "pinky_03"]:
				var p := ch.to_global(ch.bone_position(bn + lr))
				var t := clampf((p - o).dot(ax), 0.0, 0.43)
				rows.append("%s %.3f@%.2f" % [bn, (p - (o + ax * t)).length(), t])
			print("KRANAATTI %s luut akselista (m @ pituus): %s" % [key, ", ".join(rows)])
		if reach > 0.03 or aim > 30.0 or bend > 40.0:
			_vika("käsi %s: ei ylety tai ranne väännetty (%.3f m, %.0f°, taite %.0f°)" % [key, reach, aim, bend])
