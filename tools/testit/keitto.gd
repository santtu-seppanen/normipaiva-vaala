extends Node
## Muikkukeittokoju Kauppatorilla (#111 idea 13): scripts/keitto_game.gd, kajaani.gd _build_tori (koju, spot "keitto"),
## main.gd _start_keitto. Ajo: aja.sh scene keitto  (kuvat <polku>_keitto_*.png).
## Tarkistaa: koju ja E-paikka torilla, kiinni illalla, aloitus, rajaus (kattila vähintään 140 px, keittäjä, kulho ja
## asiakas ruudulla), liekki ja lämpö, perkaus (kolme painallusta), kalat kattilaan, liemen lisäys, annos mummolle
## (kuuma kelpaa), lyseolaiselle liian kuuma, turistille liian laiha, yli kiehuminen, kärsimätön asiakas lähtee, loppu,
## palkka (ansio), kello, päiväraja, toinen vuoro estetty, keskeytys ja botin läpipeluu. Kuva _grilli: torin vanhan
## grillikioskin kyltti oikein päin (torin kehys on peilattu).

const Game := preload("res://scripts/keitto_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KE OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_keitto_" + suffix + ".png")
	return "user://keitto_" + suffix + ".png"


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


func _wait(g, cond: Callable, max_frames := 4000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


## Odottaa jonon kärkeen tietyn asiakkaan ja pitää keiton annetussa tilassa sillä aikaa.
func _front(g, tyyppi: String, t: float, fish: float, portions: float) -> bool:
	var n := 0
	while is_instance_valid(g) and g.front_type() != tyyppi and n < 4000:
		g.set_soup(t, fish, portions)
		await get_tree().process_frame
		n += 1
	if is_instance_valid(g):
		g.set_soup(t, fish, portions)
	return is_instance_valid(g) and g.front_type() == tyyppi


func _serve(g) -> void:
	await _wait(g, func() -> bool: return not g.busy())
	g.press("interact")


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["keitto", "keitto_kiitettava"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 18.0 * 60.0
	main._keitto_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("keitto") and main.kajaani.keittokoju != null, "keittokoju ja E-paikka torilla")
	if not main.kajaani.spots.has("keitto"):
		return
	var koju: Node3D = main.kajaani.keittokoju
	var at: Vector3 = main.kajaani.spots.keitto[0]
	main.kajaani.enter_at(at, 0.0)
	await _frames(20)
	print("KE paikka %s, vihje '%s'" % [at.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("Muikkukeittokoju"), "kojun vihje")
	_ok(absf(main.kajaani.walker.position.y - at.y) < 0.6, "kävelijä seisoo torilla kojun edessä (y %.2f / %.2f)" % [main.kajaani.walker.position.y, at.y])
	# Koju ulkoa vapaalla kameralla: edestä, takaviistosta ja ylhäältä.
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var kg: Transform3D = koju.global_transform
	fc.look_at_from_position(kg * Vector3(2.2, 1.9, 7.0), kg * Vector3(0, 1.3, 0))
	fc.current = true
	main.kajaani.walker.visible = false
	await _frames(4)
	await _snap("koju")
	fc.look_at_from_position(kg * Vector3(-3.4, 2.4, -3.6), kg * Vector3(0, 1.0, 0.2))
	await _frames(4)
	await _snap("koju_takaa")
	fc.look_at_from_position(kg * Vector3(0.1, 9.0, 0.6), kg * Vector3(0, 0, 0.5))
	await _frames(4)
	await _snap("koju_ylta")
	fc.look_at_from_position(kg * Vector3(6.0, 6.0, 16.0), kg * Vector3(0, 1.0, 0))
	await _frames(4)
	await _snap("tori")
	# Torin grillikioskin kyltti: torin kehys on peilattu, tekstin pitää silti näkyä oikein päin (kuvasta).
	var tr: Node3D = main.kajaani.find_child("Kauppatori", false, false)
	var gy: float = koju.global_position.y
	fc.look_at_from_position(tr.global_transform * Vector3(22.0 - 9.0, gy + 3.4, -19.5 + 5.0), tr.global_transform * Vector3(22.0, gy + 2.4, -19.5))
	await _frames(4)
	await _snap("grilli")
	fc.queue_free()
	main.kajaani.walker.visible = true
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Kiinni illalla.
	main._on_kajaani_acted("keitto")
	await _frames(3)
	_ok(main.state == "in_kajaani" and main._keitto_game == null and main._msg.text.contains("kiinni"), "kiinni klo 18 ('%s')" % main._msg.text)

	# --- Vuoro pääohjelman kautta.
	main.clock_min = 11.0 * 60.0
	var raha0: float = main.money
	var kello0: float = main.clock_min
	main.kajaani.block_interact()
	main._on_kajaani_acted("keitto")
	await _frames(6)
	var g = main._keitto_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		return
	g.rig(["mummo", "lyseolainen", "turisti", "tyomies", "mummo"])
	_ok(not main.kajaani.walker.visible, "kävelijä piilossa pelin ajan")
	var px: float = g.pot_px()
	var sp: Dictionary = g.screen_points()
	var vs: Vector2 = get_viewport().get_visible_rect().size
	print("KE rajaus: kattila %.0f px, pisteet %s, ruutu %s" % [px, sp, vs])
	_ok(px >= 140.0, "kattila ruudulla vähintään 140 px (%.0f)" % px)
	for k: String in sp:
		var q: Vector2 = sp[k]
		_ok(q.x > 160.0 and q.x < vs.x - 20.0 and q.y > 50.0 and q.y < vs.y - 70.0, "%s ruudulla (%s)" % [k, q.round()])
	await _frames(10)
	await _snap("alku")

	# Liekki ja lämpö: täysi liekki nostaa, sammutettu laskee.
	g.set_soup(70.0, 4.0, 6.0)
	g.press("right")
	g.press("right")
	_ok(int(g.state().liekki) == 3, "liekki täysille")
	await _wait(g, func() -> bool: return float(g.state().t) > 73.0, 3000)
	_ok(float(g.state().t) > 73.0, "täysi liekki lämmittää (%.1f)" % float(g.state().t))
	for i in 3:
		g.press("left")
	_ok(int(g.state().liekki) == 0, "liekki pois")
	var t1: float = g.state().t
	await _wait(g, func() -> bool: return float(g.state().t) < t1 - 1.0, 3000)
	_ok(float(g.state().t) < t1 - 1.0, "ilman liekkiä jäähtyy (%.1f -> %.1f)" % [t1, float(g.state().t)])
	g.press("right")
	g.press("right")

	# Perkaus: kolme painallusta = yksi kala; kalat kattilaan; liemen lisäys laimentaa ja jäähdyttää.
	var p0: int = g.state().perattu
	g.press("bell")
	await _wait(g, func() -> bool: return not g.busy())
	await _frames(3)
	await _snap("perkaus")
	g.press("bell")
	await _wait(g, func() -> bool: return not g.busy())
	_ok(int(g.state().perattu) == p0, "kaksi painallusta ei vielä riitä")
	g.press("bell")
	await _wait(g, func() -> bool: return not g.busy())
	_ok(int(g.state().perattu) == p0 + 1, "kolmas painallus: kala perattu (%d)" % int(g.state().perattu))
	var f0: float = g.state().kala
	g.press("jump")
	await _wait(g, func() -> bool: return not g.busy())
	_ok(float(g.state().kala) == f0 + p0 + 1 and int(g.state().perattu) == 0, "kalat kattilaan (%.0f -> %.0f)" % [f0, float(g.state().kala)])
	g.set_soup(80.0, 6.0, 6.0)
	var s0: float = g.state().sakeus
	g.press("back")
	await _wait(g, func() -> bool: return not g.busy())
	var st: Dictionary = g.state()
	_ok(float(st.annokset) == 8.0 and float(st.sakeus) < s0 and float(st.t) < 80.0, "liemi: annoksia 8, sakeus %.2f -> %.2f, lämpö %.1f" % [s0, float(st.sakeus), float(st.t)])

	# Mummo: kuuma keitto kelpaa.
	_ok(await _front(g, "mummo", 88.0, 6.0, 8.0), "mummo jonon kärjessä")
	await _frames(20)
	await _snap("mummo")
	await _serve(g)
	await _frames(12)
	await _snap("annostelu")
	await _wait(g, func() -> bool: return int(g.state().myyty) == 1, 2000)
	_ok(int(g.state().myyty) == 1 and int(g.state().tipit) == 1, "mummolle kuuma annos: myyty ja juomaraha")
	await _frames(10)
	await _snap("kiitos")
	# Lyseolainen: sama kuuma keitto on liian kuumaa.
	_ok(await _front(g, "lyseolainen", 88.0, 6.0, 7.0), "lyseolainen jonon kärjessä")
	await _serve(g)
	await _wait(g, func() -> bool: return int(g.state().menetetty) == 1, 2000)
	_ok(int(g.state().menetetty) == 1 and int(g.state().myyty) == 1, "lyseolaiselle liian kuumaa: ei kauppaa")
	await _frames(10)
	await _snap("liian_kuuma")
	# Turisti: sopiva lämpö mutta laiha keitto.
	_ok(await _front(g, "turisti", 78.0, 4.2, 7.0), "turisti jonon kärjessä")
	await _serve(g)
	await _wait(g, func() -> bool: return int(g.state().menetetty) == 2, 2000)
	_ok(int(g.state().menetetty) == 2, "turistille liian vähän kalaa: ei kauppaa")
	# Työmies: pelkkää vettä.
	_ok(await _front(g, "tyomies", 78.0, 1.0, 6.0), "työmies jonon kärjessä")
	await _serve(g)
	await _wait(g, func() -> bool: return int(g.state().menetetty) == 3, 2000)
	_ok(int(g.state().menetetty) == 3, "laiha keitto ei kelpaa kenellekään")
	await _frames(10)
	await _snap("laiha")
	# Yli kiehuminen: annoksia hukkaan.
	g.set_soup(101.0, 6.0, 6.0)
	g.press("right")
	await _wait(g, func() -> bool: return float(g.state().kiehui) > 0.4, 3000)
	_ok(float(g.state().annokset) < 6.0 and float(g.state().kiehui) > 0.0, "kiehuu yli: annoksia %.2f" % float(g.state().annokset))
	await _snap("kiehuu")
	for i in 3:
		g.press("left")
	# Kärsimätön asiakas lähtee.
	_ok(await _front(g, "mummo", 60.0, 6.0, 6.0), "toinen mummo jonon kärjessä")
	g.set_patience(0.2)
	await _wait(g, func() -> bool: return int(g.state().menetetty) == 4, 2000)
	_ok(int(g.state().menetetty) == 4, "kärsimätön asiakas lähti")
	# Loppu: aika täyteen.
	g.set_time(0.3)
	await _wait(g, func() -> bool: return bool(g.state().loppu), 2000)
	_ok(bool(g.state().loppu), "ruuhka ohi")
	await _frames(10)
	await _snap("loppu")
	var r: Dictionary = g.result()
	await _wait(g, func() -> bool: return not g.busy(), 3000)
	var kello1: float = main.clock_min  # kello käy myös pelin aikana (0,4 min/s): hitaalla koneella ero alkuun on suurempi
	g._end(false)
	await _frames(6)
	_ok(main._keitto_game == null and main.state == "in_kajaani", "paluu torille (tila %s)" % main.state)
	_ok(main.kajaani.walker.visible and not main.kajaani.busy, "kävelijä takaisin")
	_ok(is_equal_approx(main.money, raha0 + float(r.palkka)) and float(r.palkka) == 1.0 * Game.PALKKA + Game.TIP,
		"palkka maksettu (%.2f, raha %.2f -> %.2f)" % [float(r.palkka), raha0, main.money])
	_ok(kello1 >= kello0 and main.clock_min >= kello1 + 60.0 and main.clock_min < kello1 + 65.0, "kello eteni tunnin (%.1f -> %.1f, alussa %.1f)" % [kello1, main.clock_min, kello0])
	_ok(main._keitto_day == main.day, "päiväraja tallessa")
	print("KE viesti: ", main._msg.text)
	await _snap("paluu")
	main.kajaani.block_interact()
	main._on_kajaani_acted("keitto")
	await _frames(3)
	_ok(main._keitto_game == null and main._msg.text.contains("huomenna"), "toinen vuoro samana päivänä estetty ('%s')" % main._msg.text)

	# --- Keskeytys.
	main._keitto_day = -1
	main.clock_min = 11.0 * 60.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("keitto")
	await _frames(6)
	g = main._keitto_game
	_ok(g != null, "uusi vuoro seuraavana päivänä")
	if g != null:
		g.quit()
		await _frames(6)
		_ok(main._keitto_game == null and main.state == "in_kajaani" and main._msg.text.contains("kesken"), "keskeytys ('%s')" % main._msg.text)

	# --- Botti pelaa koko ruuhkan.
	main._keitto_day = -1
	main.clock_min = 11.0 * 60.0
	main.kajaani.block_interact()
	main._start_keitto(true)
	await _frames(4)
	g = main._keitto_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		var shot := false
		var n := 0
		while is_instance_valid(g) and res.is_empty() and n < 30000:
			await get_tree().process_frame
			n += 1
			if not shot and is_instance_valid(g) and int(g.state().myyty) >= 3 and g.front_type() != "":
				shot = true
				await _snap("botti")
		print("KE botti: ", res)
		_ok(not res.is_empty() and int(res.get("myyty", 0)) >= 5, "botti myy vähintään 5 annosta (%d, menetetty %d)" % [int(res.get("myyty", 0)), int(res.get("menetetty", 0))])
	await _frames(6)
	_ok(main.state == "in_kajaani", "lopuksi torilla")
	print("KE VALMIS vikoja=%d" % vikoja)
