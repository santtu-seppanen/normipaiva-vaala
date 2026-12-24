extends Node
## Bingoilta City Bingossa (#111 idea 16): scripts/bingo_game.gd, kajaani.gd spot "bingo", main.gd _start_bingo.
## Ajo: aja.sh scene bingo  (kuvat <polku>_bingo_*.png).
## Tarkistaa: oven E-paikka ja vihje, kiinni päivällä, rahat eivät riitä, aloitus (vihkon hinta), rajaus (kortit, taulu ja
## kerronta ruudulla, ruutu vähintään 40 px), kohdistimen liike ja seuraava kortti, leima ja väärä leima, väärä huuto,
## rivi täyteen ja BINGO (valvojan tarkistus, viiva rivin yli), toinen kierros salin pelaajalle, palkinnot, kello,
## päiväraja tallessa, toinen ilta samana päivänä estetty, keskeytys ja voittojen osuus simuloituna.

const Game := preload("res://scripts/bingo_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("BG OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_bingo_" + suffix + ".png")
	return "user://bingo_" + suffix + ".png"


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


## askelia > 1: peli etenee monta askelta yhdessä ruudussa (kierros on noin 10 000 askelta, ja ruutuja tulee hitaalla koneella
## alle 14 sekunnissa). Botti etenee aina 1/60 s askeleessa, joten pelin kulku ei muutu.
func _wait(g, cond: Callable, max_frames := 3000, askelia := 1) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		for i in askelia - 1:
			g._process(1.0 / 60.0)
			n += 1
			if not is_instance_valid(g) or cond.call():
				break
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


## Leimaa numeron pelaajan korteista kohdistimella (yksi leima ruudussa).
func _stamp_num(g, num: int) -> int:
	var n := 0
	var cs: Array = g.cards()
	for k in cs.size():
		var i: int = cs[k].find(num)
		if i >= 0:
			g.set_cursor(k, i / 5, i % 5)
			g.press("interact")
			await _frames(2)
			n += 1
	return n


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["bingo", "bingo_voitto"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 12.0 * 60.0
	main.money = 20.0
	main.has_sausage = false
	main._bingo_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("bingo"), "City Bingon E-paikka kartalla")
	if not main.kajaani.spots.has("bingo"):
		return
	var door: Vector3 = main.kajaani.spots.bingo[0]
	main.kajaani.enter_at(door, 0.0)
	await _frames(20)
	print("BG ovi %s, vihje '%s'" % [door.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("City Bingo"), "oven vihje")
	main._on_kajaani_acted("bingo")
	_ok(main.state == "in_kajaani" and main._msg.text.contains("kiinni"), "kiinni klo 12 ('%s')" % main._msg.text)
	# Talo ja ovi ulkoa vapaalla kameralla (BINGO-kyltti oven pielessä).
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = main.kajaani.to_global(door)
	var ko: Vector3 = main.kajaani.get_meta("spot_out_bingo", Vector3(0, 0, 1))
	fc.look_at_from_position(dg + ko * 9.0 + ko.cross(Vector3.UP) * 3.0 + Vector3(0, 2.2, 0), dg - ko * 2.0 + Vector3(0, 2.6, 0))
	fc.current = true
	await _frames(4)
	await _snap("ovi")
	# Koko julkisivu kadun yli (vertailu: Yhdyspankki_Kajaani_1989.jpg, sama suunta Yhdyspankki oikealla).
	var sivu: Vector3 = ko.cross(Vector3.UP)
	fc.look_at_from_position(dg + ko * 15.0 - sivu * 1.0 + Vector3(0, 2.0, 0), dg - sivu * 3.0 + Vector3(0, 4.2, 0))
	await _frames(4)
	await _snap("talo")
	fc.look_at_from_position(dg + ko * 7.5 - sivu * 2.5 + Vector3(0, 1.7, 0), dg - sivu * 2.5 + Vector3(0, 1.9, 0))
	await _frames(4)
	await _snap("katutaso")
	fc.queue_free()
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Rahat eivät riitä.
	main.clock_min = 18.0 * 60.0
	main.money = 1.0
	main._on_kajaani_acted("bingo")
	await _frames(4)
	_ok(main._bingo_game == null and main._bingo_day != main.day, "ilman rahaa ei vihkoa ('%s')" % main._msg.text)

	# --- Ilta pääohjelman kautta.
	main.money = 20.0
	var maine0: float = main.maine
	main.kajaani.block_interact()
	main._on_kajaani_acted("bingo")
	await _frames(6)
	var g = main._bingo_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		return
	g.bot = true
	_ok(is_equal_approx(main.money, 20.0 - main.BINGO_PRICE), "vihko maksoi %.0f mk" % main.BINGO_PRICE)
	_ok(main.tilat.firsts.has("bingo"), "ensikerta kirjattu")
	var res := {}  # lambda kaappaa arvon: tulos kirjataan sanakirjan sisään
	g.finished.connect(func(r: Dictionary) -> void: res.merge(r))
	await _frames(6)
	await _snap("alku")
	# Rajaus: kortit, numerotaulu ja kerronta ruudulla, ruutu vähintään 40 px.
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var scr := Rect2(Vector2.ZERO, vs)
	var a: Vector2 = g.to_screen(g._card_pos(0))
	var b: Vector2 = g.to_screen(g._card_pos(2) + Vector2(g.CARD_W, g.CARD_H))
	_ok(scr.has_point(a) and scr.has_point(b), "kortit ruudulla (%s–%s / %s)" % [a.round(), b.round(), vs])
	_ok(scr.has_point(g.to_screen(Vector2(382, 12))) and scr.has_point(g.to_screen(Vector2(1256, 176))), "numerotaulu ruudulla")
	_ok(b.y + 70.0 * g._scale() < vs.y - 40.0, "kerronta mahtuu korttien ja näppäinohjeen väliin")
	_ok(g.cell_px() >= 40.0, "ruutu vähintään 40 px (%.0f)" % g.cell_px())
	_ok(g.story().contains("Kierros 1"), "kierroksen kerronta ('%s')" % g.story())
	# Kortit: joka sarakkeessa viisi eri numeroa sarakkeen alueelta.
	var card_ok := true
	for card in g.cards():
		for c in 5:
			var seen := {}
			for r in 5:
				var v: int = card[r * 5 + c]
				if v < c * 15 + 1 or v > c * 15 + 15 or seen.has(v):
					card_ok = false
				seen[v] = true
	_ok(card_ok and g.cards().size() == 3, "kolme korttia, numerot sarakkeittain B 1–15 ... O 61–75")
	# Arvonta: pelaajan ensimmäisen kortin ylin rivi tulee ensin.
	var row: Array = g.cards()[0].slice(0, 5)
	g.rig(row)
	_ok(await _wait(g, func() -> bool: return g.phase() == "peli", 200), "kierros alkoi")
	# Kohdistin: liike, kierto reunan yli ja seuraava kortti.
	g.set_cursor(0, 0, 0)
	g.press("right")
	await _frames(1)
	g.press("back")
	await _frames(1)
	_ok(g.cursor() == Vector2i(1, 1), "kohdistin liikkuu (%s)" % g.cursor())
	g.press("bell")
	await _frames(1)
	_ok(g.cursor() == Vector2i(6, 1), "seuraava kortti (%s)" % g.cursor())
	g.press("left")
	g.set_cursor(0, 0, 0)
	g.press("left")
	await _frames(1)
	_ok(g.cursor() == Vector2i(14, 0), "kohdistin kiertää reunan yli (%s)" % g.cursor())
	_ok(await _wait(g, func() -> bool: return g.called().size() >= 1, 300), "ensimmäinen numero huudettiin")
	_ok(g.called()[0] == row[0] and g.story().contains(str(row[0])), "kuuluttaja: '%s'" % g.story())
	await _frames(8)
	await _snap("huuto")
	var n1: int = await _stamp_num(g, row[0])
	_ok(n1 >= 1 and g._stamps[0][0] >= 0.0, "leima huudettuun numeroon (%d korttia)" % n1)
	# Väärä leima: huutamaton numero. Muste jää, mutta rivi ei kelpaa.
	g.set_cursor(1, 4, 4)
	g.press("interact")
	await _frames(2)
	_ok(g._stamps[1][24] >= 0.0 and g.story().contains("ei ole huudettu"), "väärä leima jää korttiin ('%s')" % g.story())
	# Väärä huuto.
	g.press("jump")
	await _frames(2)
	_ok(g.false_shouts() == 1 and g.phase() == "peli" and g.story().contains("Ei ole bingoa"), "väärä huuto ('%s')" % g.story())
	await _frames(6)
	await _snap("vaara_huuto")
	# Loput rivistä.
	for i in range(1, 5):
		_ok(await _wait(g, func() -> bool: return g.called().size() >= i + 1, 400), "numero %d huudettiin" % (i + 1))
		await _stamp_num(g, row[i])
	_ok(g.bingo_card() == 0 and g.phase() == "peli", "rivi leimattu kortilla 1")
	await _frames(10)
	await _snap("rivi")
	g.press("jump")
	await _frames(3)
	_ok(g.phase() == "tarkistus" and g.winner() == "", "BINGO: valvoja tarkistaa ('%s')" % g.story())
	await _frames(20)
	await _snap("bingo")
	_ok(await _wait(g, func() -> bool: return g.phase() == "tulos", 400), "tulos")
	_ok(g.story().contains("Voitit"), "voitto kerrotaan ('%s')" % g.story())
	await _frames(4)
	await _snap("voitto")

	# --- Kierros 2: Eilan kortin kaksi ylintä riviä tulevat ensin, pelaaja ei ehdi.
	_ok(await _wait(g, func() -> bool: return g.round_i() == 1 and g.phase() == "alku", 400), "toinen kierros")
	var eila: Array = g.rival_card(0).slice(0, 10)
	g.rig(eila)
	_ok(await _wait(g, func() -> bool: return g.called().size() >= 6, 1500), "toisen kierroksen numerot")
	await _stamp_num(g, g.called()[0])
	await _frames(6)
	await _snap("kierros2")
	_ok(await _wait(g, func() -> bool: return g.phase() == "tarkistus", 2500), "salista huudetaan")
	_ok(g.winner() == "Eila" and g.called().size() == 10, "Eila huusi kymmenennen numeron jälkeen (%s, %d)" % [g.winner(), g.called().size()])
	await _frames(20)
	await _snap("havio")
	_ok(await _wait(g, func() -> bool: return g.phase() == "tulos", 400), "häviön tulos")
	_ok(g.story().contains("Eila voitti") and g.story().contains("vaille"), "häviö kerrotaan ('%s')" % g.story())
	_ok(await _wait(g, func() -> bool: return g.phase() == "loppu", 400), "illan loppu")
	await _frames(4)
	await _snap("loppu")
	var c0: float = main.clock_min
	var n := 0
	while res.is_empty() and n < 400:
		await get_tree().process_frame
		n += 1
	_ok(not res.is_empty() and not res.quit and res.voitot == [true, false] and int(res.vaarat) == 1, "ilta päättyi (%s)" % [res])
	await _frames(8)
	_ok(main._bingo_game == null and main.state == "in_kajaani", "takaisin Kajaaniin (%s)" % main.state)
	_ok(main.has_sausage and main.tilat.firsts.has("bingo_voitto"), "palkinto: lenkkimakkara mukana")
	_ok(is_equal_approx(main.money, 20.0 - main.BINGO_PRICE), "ei rahaa kierroksesta 1 (%.2f)" % main.money)
	_ok(is_equal_approx(main.maine, minf(maine0 + 1.0, 100.0)), "maine +1")
	_ok(main.clock_min - c0 >= main.BINGO_GAME_MIN - 0.5 or main.clock_min < c0, "kello eteni (%.0f -> %.0f)" % [c0, main.clock_min])
	print("BG viesti '%s'" % main._msg.text)
	_ok(main._msg.text.contains("lenkkimakkara"), "loppuviesti kertoo palkinnon")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "bingo", -1)) == main.day, "päiväraja tallessa")
	# Toinen ilta samana päivänä.
	main.clock_min = 18.0 * 60.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("bingo")
	await _frames(4)
	_ok(main._bingo_game == null, "toinen ilta samana päivänä estetty ('%s')" % main._msg.text)

	# --- Pääpalkinto: kaksi riviä pelaajalle (pakotettu ilta).
	main._start_bingo(true)
	await _frames(6)
	var g2 = main._bingo_game
	_ok(g2 != null, "pakotettu ilta alkaa")
	if g2 != null:
		g2.bot = true
		var m0: float = main.money
		var res2 := {}
		g2.finished.connect(func(r: Dictionary) -> void: res2.merge(r))
		_ok(await _wait(g2, func() -> bool: return g2.phase() == "peli", 300), "kierros 1")
		# Kierros 1 menee ohi (salin pelaaja voittaa aikanaan); kierroksella 2 pelaajan kaksi riviä ensin.
		_ok(await _wait(g2, func() -> bool: return g2.round_i() == 1 and g2.phase() == "alku", 12000, 20), "kierros 1 päättyi ilman pelaajaa")
		var two: Array = g2.cards()[1].slice(5, 15)
		g2.rig(two)
		_ok(await _wait(g2, func() -> bool: return g2.called().size() >= 10, 4000, 10), "kymmenen numeroa")
		g2.stamp_all_called()
		await _frames(2)
		_ok(g2.bingo_card() == 1, "kaksi riviä kortilla 2")
		await _frames(4)
		await _snap("kaksi_rivia")
		g2.press("jump")
		_ok(await _wait(g2, func() -> bool: return g2.phase() == "tulos", 400), "kahden rivin bingo hyväksytty")
		await _frames(4)
		await _snap("paavoitto")
		n = 0
		while res2.is_empty() and n < 600:
			await get_tree().process_frame
			n += 1
		await _frames(6)
		_ok(not res2.is_empty() and res2.voitot.size() == 2 and res2.voitot[1], "pääpalkinto (%s)" % [res2])
		_ok(is_equal_approx(main.money, m0 + main.BINGO_KORTTI), "ostokortti %.0f mk (%.2f -> %.2f)" % [main.BINGO_KORTTI, m0, main.money])
	# --- Keskeytys.
	main._start_bingo(true)
	await _frames(6)
	var g3 = main._bingo_game
	if g3 != null:
		var c1: float = main.clock_min
		g3.quit()
		await _frames(6)
		_ok(main._bingo_game == null and main._msg.text.contains("kesken"), "keskeytys ('%s')" % main._msg.text)
		_ok(main.clock_min - c1 < 30.0, "keskeytys ei vie koko iltaa")

	# --- Tasapaino: täydellisen pelaajan voitto-osuus ja kierroksen pituus simuloituna.
	var sim: Node = Game.new()
	sim.bot = true
	sim.mute = true
	sim.seed_i = 1234
	sim.visible = false
	add_child(sim)
	sim.set_process(false)
	for ri in 2:
		var wins := 0
		var calls := 0
		for i in 300:
			var r: Array = sim.simulate_round(ri)
			wins += 1 if r[0] else 0
			calls += int(r[1])
		var osuus := wins / 300.0
		var pituus := calls / 300.0
		print("BG simulaatio kierros %d: voitto-osuus %.2f, numeroita keskimäärin %.1f (%.0f s)" % [ri + 1, osuus, pituus,
			pituus * float(Game.ROUNDS[ri].vali)])
		_ok(osuus > 0.2 and osuus < 0.5, "kierros %d: täydellinen pelaaja voittaa noin joka kolmannen (%.2f)" % [ri + 1, osuus])
		_ok(pituus * float(Game.ROUNDS[ri].vali) < 150.0, "kierros %d kestää alle 2,5 min (%.0f s)" % [ri + 1, pituus * float(Game.ROUNDS[ri].vali)])
	sim.queue_free()
	print("BG valmis, vikoja %d" % vikoja)
