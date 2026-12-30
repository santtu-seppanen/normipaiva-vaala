extends Node
## Salibandyilta Vaalan Karhun urheilutalolla (#111 idea 8): scripts/salibandy_game.gd, main.gd _start_salibandy,
## vaala.gd (juliste ja oven teksti). Ajo: aja.sh scene salibandy  (kuvat <polku>_salibandy_*.png).
## Tarkistaa: ovi on päivällä kiinni ja kertoo vuoron, vuoron aikana ovi vie peliin, humalassa ei pääse, aloitus
## (pallo pelaajalla), liike ja laidat (viistetty kulma), laukaus ja maali, aloitus maalin jälkeen vastustajalle, syöttö,
## riisto (onnistuu, epäonnistuu, liian kaukaa ei), syötön pyyntö, pallo pysyy kaukalossa, vastustajan maali, kello ja
## loppu, vaikutukset (kello, kerran päivässä), kesken lopettaminen ja tasapaino simuloimalla otteluja tekoälyllä.

var main
var vikoja := 0
var g: Node3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SB OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_salibandy_" + suffix + ".png")
	return "user://salibandy_" + suffix + ".png"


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


func _until(f: Callable, max_frames := 240) -> bool:
	for i in max_frames:
		if f.call():
			return true
		await get_tree().process_frame
	return bool(f.call())


## Vastustajat (tai omat) kauas pelistä: tekoäly palaa, mutta ensimmäiset ruudut ovat rauhassa.
func _park(team: int, x: float) -> void:
	for k in 3:
		g.set_player(team * 3 + k, Vector2(x, -4.0 + k * 4.0))


func _shot(suffix: String, pos: Vector3, target: Vector3, hud := false, up := Vector3.UP) -> void:
	g.set_hud(hud)
	g.set_cam(pos, target, up)
	await _frames(4)
	await _snap(suffix)
	g.free_cam()
	g.set_hud(true)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main._start_mopo()
	main.mopo_trip.set_world("vaala")  # kartta rakentuu vasta vaihdosta: muuten odotus kestää täydet 3000 ruutua
	tw = 0
	while not main._vaala_valmis() and tw < 3000:
		await get_tree().process_frame
		tw += 1
	var vl: Node3D = main.mopo_trip.vaala
	var ud: Vector3 = vl.urheilutalo_door
	var out: Vector3 = vl.urheilutalo_ovi.out
	var side := Vector3(-out.z, 0, out.x)
	main.clock_min = 12.0 * 60.0
	main.mopo_trip.mopo.position = ud + Vector3(0, 0.6, 0)
	main.mopo_trip.mopo.speed = 0.0
	await _frames(40)
	var kiinni: String = main.mopo_trip.closed.call("urheilutalo")
	_ok(kiinni.contains("salibandyvuoro klo 17–19") and kiinni.contains("disko klo 19–23"), "päivällä ovi on kiinni ja kertoo vuoron (%s)" % kiinni)
	_ok(not vl.urheilutalo_ovi.has("text"), "päivällä ovella ei ole salibandyn tekstiä")
	main.clock_min = 17.5 * 60.0
	await _frames(40)
	_ok(String(main.mopo_trip.closed.call("urheilutalo")) == "" and String(vl.urheilutalo_ovi.get("text", "")).contains("salibandyvuoro"), "vuoron aikana ovi on auki ja teksti kertoo vuorosta")
	var kc := Camera3D.new()
	kc.far = 3000.0
	kc.fov = 50.0
	main.add_child(kc)
	for sd: float in [-2.52, 0.82]:
		var tp: Vector3 = ud - out * 2.3 + side * sd + Vector3(0, 1.65, 0)
		kc.look_at_from_position(vl.to_global(tp + out * 1.7 + Vector3(0, 0.05, 0)), vl.to_global(tp), Vector3.UP)
		kc.current = true
		await _frames(12)
		await _snap("kyltti_a" if sd < 0.0 else "kyltti_b")
	kc.look_at_from_position(vl.to_global(ud + out * 9.0 + Vector3(0, 2.2, 0)), vl.to_global(ud - out * 2.0 + Vector3(0, 1.8, 0)), Vector3.UP)
	await _frames(12)
	await _snap("ovi")
	kc.current = false
	# Humalassa ei pääse.
	main.tilat.add("humala", 0.6)
	main._on_vaala_door("urheilutalo")
	_ok(main._sali_game == null and String(main._msg.text).contains("Kaljapäissä"), "humalassa Jarkko ei päästä kaukaloon")
	main.tilat.add("humala", -0.6)
	main._sali_day = -1
	var kello0: float = main.clock_min
	var tila0: String = main.state
	main._on_vaala_door("urheilutalo")
	g = main._sali_game
	_ok(g != null and main.state == "minigame", "ovi vie peliin vuoron aikana")
	if g == null:
		return
	g.auto = true
	await _frames(30)
	var st: Dictionary = g.state()
	_ok(st.phase == "alku" and st.score == [0, 0] and st.owner == 0, "aloitus: 0–0, pallo pelaajalla keskellä")
	await _snap("alku")
	await _shot("ylta", Vector3(0, 30.0, 0.01), Vector3(0, 0, 0), false, Vector3(0, 0, -1))
	await _shot("sali", Vector3(0.0, 3.2, 12.5), Vector3(0, 1.8, -6.0))
	await _shot("katsojat", Vector3(-1.5, 1.8, -3.2), Vector3(-2.5, 1.2, -8.5))
	await _shot("taulu", Vector3(0, 3.0, -3.0), Vector3(-1.5, 3.2, -8.5))
	await _shot("lahi_pelaaja", Vector3(0.9, 1.25, 2.3), Vector3(-0.9, 0.85, 0.1))
	await _shot("lahi_kadet", Vector3(0.25, 1.15, 0.75), Vector3(-0.5, 0.95, -0.12))
	await _shot("lahi_pelaaja_takaa", Vector3(-3.4, 1.5, -1.4), Vector3(-0.9, 0.8, 0.15))
	await _shot("lahi_pelaaja_ylta", Vector3(-1.0, 4.0, 0.3), Vector3(-1.0, 0.0, 0.0), false, Vector3(1, 0, 0))
	await _shot("lahi_vastustaja", Vector3(1.4, 1.3, 2.4), Vector3(3.1, 0.9, 0.0))
	await _shot("lahi_maalikehikko", Vector3(7.2, 1.2, 2.6), Vector3(10.0, 0.5, 0.0))
	_ok(await _until(func() -> bool: return g.state().phase == "peli", 400), "aloitusvihellyksen jälkeen peli käy")
	# Liike.
	var x0: float = g.players()[0].p.x
	var t0: float = g.state().t
	g.test_move = Vector2(1, 0)
	await _frames(30)
	g.test_move = Vector2.ZERO
	_ok(g.players()[0].p.x > x0 + 0.5 and g.state().t < t0, "pelaaja liikkuu suuntanäppäimillä ja kello käy (%.2f m)" % (g.players()[0].p.x - x0))
	g.set_player(0, Vector2(-4.0, 3.0), Vector2(1, 0))
	g.test_move = Vector2(1, 0)
	await _frames(25)
	var rp: Vector2 = g.players()[0].p
	await _shot("lahi_juoksu_ylta", Vector3(rp.x + 0.5, 4.2, rp.y + 0.2), Vector3(rp.x + 0.5, 0.0, rp.y + 0.2), false, Vector3(1, 0, 0))
	g.test_move = Vector2.ZERO
	# Vastustaja on voinut tehdä maalin tällä välin: maalin jälkeen pelaajat eivät liiku, joten odotetaan aloitusta.
	await _until(func() -> bool: return g.state().phase == "peli", 300)
	g.set_player(0, Vector2(9.9, 5.4))
	await _frames(3)
	var cp: Vector2 = g.players()[0].p
	_ok(absf(cp.x) + absf(cp.y) <= g.RX + g.RZ - g.CORNER + 0.01 and cp.x <= g.RX and cp.y <= g.RZ, "viistetty kulma ja laidat pitävät pelaajan kaukalossa (%s, %s)" % [cp, g.state().phase])
	# Peliä tekoälyllä hetki, jotta kuvaan tulee oikea pelitilanne.
	g.bot = true
	await _frames(200)
	await _snap("peli")
	var pp: Vector2 = g.players()[0].p
	await _shot("lahi_juoksu", Vector3(pp.x + 1.8, 1.3, pp.y + 2.6), Vector3(pp.x, 0.9, pp.y))
	g.bot = false
	# Laukaus ja maali.
	var tehty := false
	for yritys in 6:
		g.start_play()
		await _until(func() -> bool: return g.state().phase == "peli", 300)
		var s0: int = g.state().score[0]
		_park(1, -8.0)
		g.set_player(0, Vector2(6.6, 0.0), Vector2(1, 0))
		g.give_ball(0)
		await _frames(2)
		g.press("interact")
		if yritys == 0:
			await _frames(3)
			await _shot("laukaus", Vector3(6.3, 1.25, 1.5), Vector3(6.9, 0.85, 0.1))
		if await _until(func() -> bool: return g.state().score[0] > s0, 90):
			tehty = true
			break
	st = g.state()
	_ok(tehty and st.phase == "maali" and String(st.narr).contains("MAALI") and int(st.stats.maalit) >= 1 and int(st.stats.laukaukset) >= 1,
		"laukaus tyhjään maaliin menee sisään ja kirjautuu pelaajalle (%s)" % st.narr)
	await _frames(20)
	await _snap("maali")
	await _shot("maali_lahi", Vector3(7.6, 1.3, 2.4), Vector3(10.1, 0.4, 0.0))
	_ok(await _until(func() -> bool: return g.state().phase == "peli", 300) and g.state().owner == 3, "maalin jälkeen aloitus keskeltä päästäneelle joukkueelle")
	# Syöttö.
	_park(1, 9.0)
	g.set_player(0, Vector2(-2.0, 0.0), Vector2(1, 0))
	g.set_player(1, Vector2(2.0, 0.6))
	g.set_player(2, Vector2(-6.0, 3.0))
	g.give_ball(0)
	await _frames(2)
	var syotot0 := int(g.state().stats.syotot)  # tekoälyn ohjaama pelaaja (g.bot yllä) on voinut jo syöttää
	g.press("jump")
	st = g.state()
	_ok(st.owner == -1 and int(st.stats.syotot) == syotot0 + 1, "syöttö lähtee lavasta (pallo %d, syötöt %d -> %d)" % [st.owner, syotot0, st.stats.syotot])
	_ok(await _until(func() -> bool: return g.state().owner == 1, 90), "syöttö menee edessä olevalle kanssapelaajalle")
	# Syötön pyyntö.
	_park(1, 9.0)
	g.set_player(1, Vector2(-3.0, -2.0))
	g.set_player(0, Vector2(1.0, 2.0))
	g.give_ball(1)
	await _frames(2)
	g.press("jump")
	_ok(float(g.state().call) > 0.0, "ilman palloa hyppy pyytää syöttöä")
	_ok(await _until(func() -> bool: return g.state().owner == 0, 150), "kanssapelaaja syöttää pyytäjälle")
	# Riisto.
	_park(1, 9.0)
	g.set_player(3, Vector2(0.0, 0.0), Vector2(-1, 0))
	g.set_player(0, Vector2(-3.5, 0.0), Vector2(1, 0))
	g.give_ball(3)
	g.steal_force = 1.0
	g.press("interact")
	_ok(g.state().owner == 3, "riisto ei yllä 3,5 metrin päästä")
	g.set_player(0, Vector2(-0.9, 0.0), Vector2(1, 0))
	g.players()[0].steal_cd = 0.0
	g.steal_force = 0.0
	g.press("interact")
	_ok(g.state().owner == 3 and float(g.players()[0].steal_cd) > 0.5, "epäonnistunut riisto jättää pallon vastustajalle ja hidastaa seuraavaa yritystä")
	g.players()[0].steal_cd = 0.0
	g.players()[0].stun = 0.0
	g.set_player(0, Vector2(-0.9, 0.0), Vector2(1, 0))
	g.steal_force = 1.0
	var riistot0 := int(g.state().stats.riistot)
	g.press("interact")
	_ok(g.state().owner == 0 and int(g.state().stats.riistot) == riistot0 + 1, "onnistunut riisto tuo pallon pelaajalle")
	g.steal_force = -1.0
	# Pallo pysyy kaukalossa (laita ja kulma).
	var sisalla := true
	for suunta: Vector2 in [Vector2(0, 14), Vector2(13, 11), Vector2(-14, 0.0)]:
		_park(0, -8.0 if suunta.x >= 0.0 else 8.0)
		_park(1, -8.5 if suunta.x >= 0.0 else 8.5)
		g.give_ball(-1, Vector2(2.0 if suunta.x >= 0.0 else -2.0, 3.0))
		g._ball.v = suunta
		for i in 50:
			await get_tree().process_frame
			var bp: Vector2 = g.state().ball
			if absf(bp.x) > g.RX + 0.01 or absf(bp.y) > g.RZ + 0.01 or absf(bp.x) + absf(bp.y) > g.RX + g.RZ - g.CORNER + 0.02:
				sisalla = false
	_ok(sisalla, "pallo kimpoaa laidoista ja kulmista eikä karkaa kaukalosta")
	# Vastustaja tekee maalin, kun Karhu ei puolusta.
	var paasti := false
	for yritys in 6:
		g.start_play()
		await _until(func() -> bool: return g.state().phase == "peli", 300)
		var v0: int = g.state().score[1]
		_park(0, 8.5)
		g.set_player(3, Vector2(-5.0, 0.0), Vector2(-1, 0))
		g.give_ball(3)
		if await _until(func() -> bool: return g.state().score[1] > v0, 200):
			paasti = true
			break
	_ok(paasti, "vastustaja laukoo ja tekee maalin, kun kukaan ei puolusta (%s)" % [g.state().score])
	await _until(func() -> bool: return g.state().phase == "peli", 300)
	# Loppu.
	g.set_time(0.4)
	_ok(await _until(func() -> bool: return g.state().phase == "loppu", 200), "kellon loputtua peli päättyy")
	await _frames(20)
	await _snap("loppu")
	var tulos: Array = g.state().score
	var maine0: float = main.maine
	g.press_end()
	await _frames(5)
	_ok(main._sali_game == null and main.state == tila0, "pelin jälkeen takaisin pihalle (tila %s)" % main.state)
	_ok(main.clock_min >= kello0 + 44.9 and main.clock_min < kello0 + 47.0, "vuoro vie 45 min kellosta (%.1f)" % (main.clock_min - kello0))
	_ok(String(main._msg.text).contains("%d–%d" % [tulos[0], tulos[1]]), "viesti kertoo tuloksen (%s)" % main._msg.text)
	_ok((main.maine == maine0 + 1.0) == (int(tulos[0]) > int(tulos[1])), "maine +1 vain voitosta")
	await _frames(30)
	await _snap("jalkeen")
	main._on_vaala_door("urheilutalo")
	_ok(main._sali_game == null and String(main._msg.text).contains("pelasit jo tänään"), "samana päivänä ei pääse toista kertaa")
	# Kesken lopettaminen.
	main._start_salibandy(true)
	g = main._sali_game
	g.auto = true
	await _frames(10)
	g.quit()
	await _frames(5)
	_ok(main._sali_game == null and main.state == tila0 and String(main._msg.text).contains("kesken"), "lopetus kesken palauttaa pihalle")
	# Tasapaino: tekoäly pelaa kuusi ottelua kolme kolmea vastaan.
	main._start_salibandy(true)
	g = main._sali_game
	g.auto = true
	await _frames(5)
	var res: Array = g.simulate(6)
	var karhu := 0
	var uitto := 0
	var max_m := 0
	var min_m := 99
	for r: Array in res:
		karhu += int(r[0])
		uitto += int(r[1])
		max_m = maxi(max_m, int(r[0]) + int(r[1]))
		min_m = mini(min_m, int(r[0]) + int(r[1]))
	print("SB simulointi ", res, " karhu ", karhu, " uitto ", uitto)
	var ka := float(karhu + uitto) / float(res.size())
	_ok(ka >= 2.0 and ka <= 12.0 and max_m <= 18, "ottelussa keskimäärin %.1f maalia (2–12), enintään %d" % [ka, max_m])
	_ok(karhu > 0 and uitto > 0 and absf(karhu - uitto) <= maxf(6.0, 0.5 * float(karhu + uitto)), "kumpikin joukkue tekee maaleja (%d–%d kuudessa ottelussa)" % [karhu, uitto])
	g.quit()
	await _frames(5)
	print("SB valmis, vikoja ", vikoja)
