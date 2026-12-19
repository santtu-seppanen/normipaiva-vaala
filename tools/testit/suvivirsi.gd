extends Node
## Kevätjuhla ja Suvivirsi Vaalan kirkossa (#111 idea 20): scripts/suvivirsi_game.gd, vaala.gd ovi "kirkko",
## main.gd _start_suvivirsi. Ajo: aja.sh scene suvivirsi  (kuvat <polku>_suvivirsi_*.png).
## Tarkistaa: kirkon ovi Vaalassa ja sen vihje, lukossa arkena ja lauantai-iltana, aloitus lauantaiaamuna, rajaus
## (kuoro, kanttori, urut ja virsitaulu ruudulla, lapsi vähintään 60 px), väärä vihko ja oikea vihko, väärä ja oikea
## alkusävel, sävelmän rakenne (3 säkeistöä, 52 nuottia säkeistössä, 64 iskua), alkusoittoa ei pisteytetä, nuotti
## oikealla tasolla = ok ja väärällä = ohi, soittoviivan nuotti on merkin kohdalla, loppu, palkinnot, kello, päiväraja,
## toinen kerta estetty, keskeytys ja botin läpipeluu (yli 85 % sävelessä).

const Game := preload("res://scripts/suvivirsi_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SV OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_suvivirsi_" + suffix + ".png")
	return "user://suvivirsi_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _wait(g, cond: Callable, max_frames := 4000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


func _lauantai() -> void:
	while main._weekday() != 5:
		main.day += 1


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["kevatjuhla", "suvivirsi_kiitettava"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	var ovi := {}
	for d: Dictionary in vl.doors:
		if d.id == "kirkko":
			ovi = d
	_ok(not ovi.is_empty(), "kirkon ovi Vaalan ovissa")
	if ovi.is_empty():
		return
	var dp: Vector3 = ovi.pos
	var out: Vector3 = ovi.out
	print("SV ovi %s, ulos %s, kirkko_door %s" % [dp.round(), out, vl.kirkko_door.round()])
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = dp + out * 8.0 + Vector3(0, 0.8, 0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(dp + out * 0.8 + Vector3(0, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(30)
	print("SV vihje '%s', kävelijä %s" % [main.mopo_trip.hint, vl.to_local(main.walker_out.global_position).round()])
	_ok(main.mopo_trip.hint.contains("kevätjuhla"), "oven vihje")
	_ok(vl.to_local(main.walker_out.global_position).distance_to(dp) < 3.0, "kävelijä pysyy oven edessä (ei seinän sisällä eikä pudonnut)")
	# Ovi ulkoa vapaalla kameralla.
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = vl.to_global(dp)
	fc.look_at_from_position(dg + out * 11.0 + out.cross(Vector3.UP) * 4.0 + Vector3(0, 2.4, 0), dg + Vector3(0, 1.8, 0))
	fc.current = true
	await _frames(4)
	await _snap("ovi")
	fc.queue_free()
	await _frames(3)

	# --- Lukossa arkena ja lauantai-iltana.
	main.day = 1
	main.clock_min = 10.0 * 60.0
	main._suvi_day = -1
	main._on_vaala_door("kirkko")
	await _frames(3)
	_ok(main._suvi_game == null and main._msg.text.contains("lukossa"), "maanantaina lukossa ('%s')" % main._msg.text)
	_lauantai()
	main.clock_min = 15.0 * 60.0
	main._on_vaala_door("kirkko")
	await _frames(3)
	_ok(main._suvi_game == null and main._msg.text.contains("lukossa"), "lauantaina klo 15 lukossa")

	# --- Juhla lauantaiaamuna.
	main.clock_min = 10.0 * 60.0
	var kello0: float = main.clock_min
	var maine0: float = main.maine
	var raha0: float = main.money
	main._on_vaala_door("kirkko")
	await _frames(8)
	var g = main._suvi_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		return
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var sp: Dictionary = g.screen_points()
	print("SV rajaus: %s, lapsi %.0f px, ruutu %s" % [sp, g.kid_px(), vs])
	for k: String in sp:
		var q: Vector2 = sp[k]
		_ok(q.x > 20.0 and q.x < vs.x - 20.0 and q.y > 46.0 and q.y < vs.y - 300.0, "%s ruudulla nuottiviivaston yläpuolella (%s)" % [k, q.round()])
	_ok(g.kid_px() >= 60.0, "lapsi ruudulla vähintään 60 px (%.0f)" % g.kid_px())
	await _frames(20)
	await _snap("nuotit")
	# Väärä vihko, sitten oikea.
	await _wait(g, func() -> bool: return not g.busy())
	g.press("interact")  # 517
	await _frames(4)
	_ok(g.phase() == "nuotit" and g.mistakes() == 1, "väärä vihko: huti ja sama vaihe")
	await _snap("vaara_vihko")
	await _wait(g, func() -> bool: return not g.busy())
	g.press("right")
	g.press("interact")
	await _frames(4)
	_ok(g.phase() == "savel", "oikea vihko: alkusävelen vaihe")
	await _frames(10)
	await _snap("savel")
	_ok(g.note_px().y >= 40.0, "nuotti varsineen vähintään 40 px (%s)" % g.note_px())
	# Lähikuvat lavastuksesta: kuoro ja opettaja, urut ja kanttori, sali takaa ja ylhäältä.
	var kuvat := [["kuoro", Vector3(-2.3, 1.5, -2.9), Vector3(-2.7, 0.85, -5.8)], ["urut", Vector3(2.3, 1.7, -4.4), Vector3(4.0, 1.25, -7.7)],
		["urut_sivu", Vector3(1.6, 1.2, -6.9), Vector3(4.0, 0.8, -7.05)], ["urut_ylta", Vector3(4.0, 2.6, -6.6), Vector3(4.0, 0.9, -7.2)], ["sali", Vector3(0.0, 3.4, 8.2), Vector3(0.0, 1.6, -9.0)],
		["ylta", Vector3(0.0, 5.6, -4.0), Vector3(0.0, 0.0, -6.4)]]
	var of: Dictionary = g.organ_fit()
	print("SV urut: koskettimet y %.2f z %.2f, ranteet %s" % [float(of.keys_y), float(of.keys_z), of.hands])
	_ok(float(of.keys_y) > 0.75 and float(of.keys_y) < 1.15, "koskettimisto soittokorkeudella (%.2f m)" % float(of.keys_y))
	for hp: Vector3 in of.hands:
		_ok(hp.y - float(of.keys_y) > 0.03 and hp.y - float(of.keys_y) < 0.14 and absf(hp.z - float(of.keys_z)) < 0.14 and absf(hp.x - 4.0) < 0.62,
			"ranne koskettimiston yllä (%.2f m ylempänä, z-ero %.2f)" % [hp.y - float(of.keys_y), hp.z - float(of.keys_z)])
	g.set_hud(false)
	for kv: Array in kuvat:
		g.cam().look_at_from_position(kv[1], kv[2])
		await _frames(3)
		await _snap(kv[0])
	g.set_hud(true)
	g.reframe()
	await _frames(3)
	# Väärä sävel (F), sitten oikea (A).
	await _wait(g, func() -> bool: return not g.busy())
	g.press("interact")
	await _frames(4)
	_ok(g.phase() == "savel" and g.mistakes() == 2, "väärä alkusävel: huti")
	await _snap("vaara_savel")
	await _wait(g, func() -> bool: return not g.busy())
	g.press("right")
	g.press("right")
	_ok(g.selected() == 2, "pillistä valittu a")
	g.press("interact")
	await _frames(4)
	_ok(g.phase() == "virsi", "oikea alkusävel: virsi alkaa")

	# Sävelmän rakenne.
	var ns: Array = g.notes()
	var per := [0, 0, 0]
	var intro := 0
	for nt: Dictionary in ns:
		if int(nt.sak) < 0:
			intro += 1
		else:
			per[int(nt.sak)] += 1
	_ok(per == [52, 52, 52] and intro == 8, "kolme säkeistöä, 52 nuottia kussakin, alkusoitossa 8 (%s, %d)" % [per, intro])
	var eka: Dictionary = ns[intro]
	var beat := 60.0 / 96.0
	var sak1_end: float = ns[intro + 52].t
	_ok(absf((sak1_end - float(eka.t)) - 64.0 * beat) < 0.01, "1. säkeistö on 64 iskua (%.2f s)" % (sak1_end - float(eka.t)))
	_ok(int(eka.midi) == 69 and int(eka.taso) == 5, "virsi alkaa a:sta (midi %d, taso %d)" % [int(eka.midi), int(eka.taso)])
	_ok(float(g.end_time()) > 100.0 and float(g.end_time()) < 140.0, "virren kesto %.0f s" % float(g.end_time()))
	# Alkusoitto: ei pisteytetä.
	await _wait(g, func() -> bool: return g.clock() > 1.5, 2000)
	await _snap("alkusoitto")
	g.set_clock(float(eka.t) - 0.6)
	await _wait(g, func() -> bool: return g.clock() > float(eka.t) - 0.3, 600)
	_ok(is_equal_approx(g.accuracy(), 1.0), "alkusoitosta ei pisteitä")
	# Ensimmäinen nuotti oikealla tasolla: ok. Toinen väärällä: ohi.
	while g.cursor() != 5:
		g.press("forward" if g.cursor() < 5 else "back")
	await _wait(g, func() -> bool: return g.clock() > float(eka.t) + 0.2, 600)
	await _snap("virsi")
	var cur: Dictionary = g.current()
	_ok(not cur.is_empty() and int(cur.taso) == g.cursor(), "soittoviivan nuotti on merkin tasolla")
	await _wait(g, func() -> bool: return String(ns[intro].tila) != "", 800)
	_ok(String(ns[intro].tila) == "ok", "oikealla tasolla laulettu nuotti on ok ('%s')" % String(ns[intro].tila))
	g.press("back")
	g.press("back")
	g.press("back")  # taso 2: seuraavat nuotit (a, g, f) menevät ohi
	await _wait(g, func() -> bool: return String(ns[intro + 1].tila) != "", 800)
	_ok(String(ns[intro + 1].tila) == "ohi", "väärällä tasolla nuotti menee ohi ('%s')" % String(ns[intro + 1].tila))
	await _frames(10)
	await _snap("ohi")
	_ok(g.accuracy() < 1.0, "osuma laskee (%.2f)" % g.accuracy())
	# Loppu: kello virren loppuun.
	g.set_clock(float(g.end_time()) + 0.5)
	await _wait(g, func() -> bool: return g.phase() == "loppu", 600)
	_ok(g.phase() == "loppu", "virsi loppui")
	await _frames(20)
	await _snap("loppu")
	var r: Dictionary = g.result()
	await _wait(g, func() -> bool: return not g.busy(), 2000)
	g.press("interact")
	await _frames(6)
	_ok(main._suvi_game == null and main.state != "minigame", "paluu Vaalaan (tila %s)" % main.state)
	_ok(main.clock_min >= kello0 + 60.0 and main.clock_min < kello0 + 80.0, "kello eteni tunnin (%.0f -> %.0f)" % [kello0, main.clock_min])
	_ok(is_equal_approx(main.money, raha0), "ei palkkaa (vapaaehtoistyö)")
	_ok(main._suvi_day == main.day, "päiväraja tallessa")
	print("SV tulos %s, viesti: %s" % [r, main._msg.text])
	main._on_vaala_door("kirkko")
	await _frames(3)
	_ok(main._suvi_game == null and main._msg.text.contains("ohi"), "toinen kerta samana päivänä estetty ('%s')" % main._msg.text)

	# --- Keskeytys.
	main._suvi_day = -1
	main.clock_min = 10.0 * 60.0
	main._on_vaala_door("kirkko")
	await _frames(6)
	g = main._suvi_game
	_ok(g != null, "uusi juhla")
	if g != null:
		g.quit()
		await _frames(6)
		_ok(main._suvi_game == null and main._msg.text.contains("kesken"), "keskeytys ('%s')" % main._msg.text)

	# --- Botti laulaa koko virren.
	main._suvi_day = -1
	main.clock_min = 10.0 * 60.0
	maine0 = main.maine
	main._start_suvivirsi(true)
	await _frames(4)
	g = main._suvi_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		var shot := false
		var n := 0
		while is_instance_valid(g) and res.is_empty() and n < 40000:
			await get_tree().process_frame
			n += 1
			if not shot and is_instance_valid(g) and g.phase() == "virsi" and g.clock() > 60.0:
				shot = true
				await _snap("botti")
		print("SV botti: ", res)
		_ok(not res.is_empty() and float(res.get("osuus", 0.0)) >= 0.85 and int(res.get("virheet", 9)) == 0,
			"botti laulaa sävelessä (%.0f %%, hutit %d)" % [float(res.get("osuus", 0.0)) * 100.0, int(res.get("virheet", 9))])
		_ok(String(res.get("arvosana", "")) == "Kiitettävä" and main.maine >= maine0 + 2.0 - 0.01, "kiitettävä tuo mainetta (%.0f -> %.0f)" % [maine0, main.maine])
	await _frames(6)
	print("SV VALMIS vikoja=%d" % vikoja)
