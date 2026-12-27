extends Node
## Vaalihuoneen vahtimestari (#111 idea 5): scripts/vaalihuone_game.gd, vaala.gd ovi "vaalihuone", main.gd
## _start_vaalihuone. Ajo: aja.sh scene vaalihuone  (kuvat <polku>_vaalihuone_*.png).
## Tarkistaa: kunnantalon ovi ja vihje, kyltti, lukossa maanantaina ja sunnuntai-iltana, aloitus sunnuntaina klo 10,
## rajaus (pöytä, kopit, uurna, ovi ja jono ruudulla, pelaaja vähintään 90 px), säännöt (oikeus(): 7 äänioikeutettua
## 14:stä), lipun anto ja koppi, leima (siisti ja suttuinen), vaalivirhe, valitus, jonosta lähtenyt, loppu ja
## arvosana, paluu (palkkio, kello, päiväraja), toinen kerta estetty, keskeytys ja botin läpipeluu (kiitettävä).

const Game := preload("res://scripts/vaalihuone_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VH OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_vaalihuone_" + suffix + ".png")
	return "user://vaalihuone_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _close(g, suffix: String, pos: Vector3, target: Vector3, near := 0.0) -> void:
	g.set_hud(false)
	g.set_cam(pos, target)
	var near0: float = g._cam.near
	if near > 0.0:
		g._cam.near = near
	await _frames(3)
	await _snap(suffix)
	g._cam.near = near0
	g.set_cam()
	g.set_hud(true)


func _sunnuntai() -> void:
	while main._weekday() != 6:
		main.day += 1


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["vaalihuone", "vaalihuone_kiitettava"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	# Säännöt: tunnetut tapaukset.
	var odotus := {"Korhonen": true, "Moilanen": false, "Heikkinen": true, "Kemppainen": false, "Karjalainen": false, "Tolonen": false, "Kinnunen": true,
		"Mustonen": false, "Härkönen": false, "Väisänen": true, "Juntunen": false}
	var saannot_ok := true
	var hyv := 0
	for v: Dictionary in Game.VAKI:
		if Game.oikeus(v):
			hyv += 1
		if odotus.has(v.suku) and Game.oikeus(v) != bool(odotus[v.suku]):
			saannot_ok = false
			print("VH sääntö väärin: ", v.suku)
	_ok(saannot_ok and hyv == 7 and Game.VAKI.size() == 14, "säännöt: 7 äänioikeutettua 14:stä (%d)" % hyv)
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	var ovi := {}
	for d: Dictionary in vl.doors:
		if d.id == "vaalihuone":
			ovi = d
	_ok(not ovi.is_empty(), "vaalihuoneen ovi Vaalan ovissa")
	if ovi.is_empty():
		return
	var dp: Vector3 = ovi.pos
	var out: Vector3 = ovi.out
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = dp + out * 8.0 + Vector3(0, 0.8, 0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(dp + out * 0.8 + Vector3(0, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(30)
	print("VH vihje '%s', kävelijä %s, ovi %s" % [main.mopo_trip.hint, vl.to_local(main.walker_out.global_position).round(), dp.round()])
	_ok(main.mopo_trip.hint.contains("vaalihuone"), "oven vihje")
	_ok(vl.to_local(main.walker_out.global_position).distance_to(dp) < 3.0, "kävelijä pysyy oven edessä")
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = vl.to_global(dp)
	var side: Vector3 = out.cross(Vector3.UP)
	fc.look_at_from_position(dg + out * 11.0 + side * 3.0 + Vector3(0, 2.6, 0), dg - out * 2.0 + Vector3(0, 1.8, 0))
	fc.current = true
	await _frames(4)
	await _snap("ovi")
	fc.look_at_from_position(dg + out * 5.5 + side * 4.4 + Vector3(0, 1.6, 0), dg + side * 4.4 + out * 1.0 + Vector3(0, 1.3, 0))
	await _frames(4)
	await _snap("kyltti")
	fc.look_at_from_position(dg + out * 5.5 - side * 4.4 + Vector3(0, 1.6, 0), dg - side * 4.4 + out * 1.0 + Vector3(0, 1.3, 0))
	await _frames(4)
	await _snap("kyltti_b")
	fc.queue_free()
	await _frames(3)

	# --- Lukossa maanantaina ja sunnuntai-iltana.
	while main._weekday() != 0:
		main.day += 1
	main.clock_min = 10.0 * 60.0
	main._vaali_day = -1
	main._on_vaala_door("vaalihuone")
	await _frames(3)
	_ok(main._vaali_game == null and main._msg.text.contains("lukossa"), "lukossa maanantaina ('%s')" % main._msg.text)
	_sunnuntai()
	main.clock_min = 21.0 * 60.0
	main._on_vaala_door("vaalihuone")
	await _frames(3)
	_ok(main._vaali_game == null, "lukossa sunnuntaina klo 21")

	# --- Vaalipäivä käsin: yksi vaalivirhe, yksi valitus, yksi jonosta lähtenyt, yksi suttuinen leima.
	main.clock_min = 10.0 * 60.0
	var kello0: float = main.clock_min
	var raha0: float = main.money
	main._on_vaala_door("vaalihuone")
	await _frames(8)
	var g = main._vaali_game
	_ok(main.state == "minigame" and g != null, "vaalihuone aukesi (tila %s)" % main.state)
	if g == null:
		return
	g.auto = true  # ei näppäimistöä eikä bottia: testi painaa press():llä
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var sp: Dictionary = g.screen_points()
	print("VH rajaus: %s, pelaaja %.0f px" % [sp, g.px(g.me())])
	for k: String in sp:
		var q: Vector2 = sp[k]
		_ok(q.x > 10.0 and q.x < vs.x - 10.0 and q.y > 44.0 and q.y < vs.y - 40.0, "%s ruudulla (%s)" % [k, q.round()])
	_ok(g.px(g.me()) >= 90.0, "pelaaja vähintään 90 px (%.0f)" % g.px(g.me()))
	await _snap("alku")
	Engine.time_scale = 2.0
	var shots := {}
	var did := {}
	var leimat := 0
	var n := 0
	while is_instance_valid(g) and not bool(g.state().lopussa) and n < 30000:
		await get_tree().process_frame
		n += 1
		if not is_instance_valid(g):
			break
		var st: Dictionary = g.state()
		if bool(st.busy):
			continue
		if bool(st.leima):
			if not shots.has("leima"):
				shots["leima"] = true
				await _snap("leima")
				continue
			var x := absf(float(st.stamp_x))
			if (leimat == 1 and x > 0.7) or (leimat != 1 and x < 0.15):
				g.press("jump")
				leimat += 1
				if not shots.has("leimattu"):
					shots["leimattu"] = true
					await _frames(6)
					await _snap("leimattu")
				continue
		if not shots.has("kopissa") and (st.tilat as Array).has("kopissa"):
			shots["kopissa"] = true
			await _frames(40)
			await _snap("kopissa")
			await _close(g, "lahi_kopit", Vector3(0.6, 1.9, -1.6), Vector3(2.7, 1.2, -5.2))
			continue
		if not shots.has("jono") and int(st.jono) >= 4:
			shots["jono"] = true
			await _snap("jono")
			await _close(g, "lahi_jono", Vector3(-5.6, 2.0, 1.6), Vector3(-1.5, 1.0, -1.2))
		var c: Dictionary = g.current()
		if c.is_empty() or float(c.t) < 1.0:
			continue
		# Ruuhkassa testi viivyttelee, kunnes jonossa on neljä (tai etumainen on odottanut 13 s): jonon kuva.
		if not shots.has("jono") and int(st.next) >= 6 and int(st.next) < 12 and float(c.t) < 13.0:
			continue
		var d: Dictionary = c.d
		var oik: bool = Game.oikeus(d)
		if not shots.has("tiski"):
			shots["tiski"] = true
			await _snap("tiski")
			await _close(g, "lahi_poyta", Vector3(2.1, 1.75, -3.0), Vector3(-0.2, 1.0, 0.4))
			await _close(g, "lahi_uurna", Vector3(1.6, 1.7, -3.2), Vector3(3.4, 0.9, -0.9))
			await _close(g, "huone", Vector3(-5.9, 2.7, 1.9), Vector3(1.5, 0.8, -3.2))
			# Katto (y 3,2) jää lähitason eteen, joten yläkuvassa on huoneen pohja (V-837).
			await _close(g, "ylta", Vector3(-0.3, 11.5, -1.6), Vector3(-0.3, 0.0, -1.7), 8.7)
		if String(d.tod) == "" and not shots.has("ei_tod"):
			shots["ei_tod"] = true
			await _snap("ei_todistusta")
		if bool(d.enn) and not shots.has("enn"):
			shots["enn"] = true
			await _snap("ennakko")
		if String(d.tod) == "passi" and not d.has("kortti") and not shots.has("passi"):
			shots["passi"] = true
			await _snap("passi")
		if d.has("kortti") and not shots.has("vaara_passi"):
			shots["vaara_passi"] = true
			await _snap("vaara_passi")
		if not oik and not did.has("virhe"):
			did["virhe"] = true
			g.press("interact")
			await _frames(20)
			await _snap("vaalivirhe")
			_ok(int(g.state().vaalivirheet) == 1, "lippu äänioikeudettomalle = vaalivirhe (%s)" % d.suku)
		elif oik and not did.has("valitus") and int(st.oikein) >= 2:
			did["valitus"] = true
			g.press("back")
			await _frames(6)
			_ok(int(g.state().valitukset) == 1, "äänioikeutetun käännytys = valitus (%s)" % d.suku)
		elif oik and not did.has("menetys") and int(st.oikein) >= 3:
			did["menetys"] = true
			g.skip_wait(Game.PATIENCE + 0.5)
			await _frames(6)
			_ok(int(g.state().menetetyt) == 1, "odottaja lähtee, kun kärsivällisyys loppuu (%s)" % d.suku)
		elif oik:
			if (st.kopit as Array).has(true):
				var o0: int = st.oikein
				g.press("interact")
				if not did.has("lippu"):
					did["lippu"] = true
					await _frames(4)
					_ok(int(g.state().oikein) == o0 + 1 and String(c.tila) == "koppiin" and int(c.booth) >= 0, "lippu annettu: äänestäjä koppiin %d" % (int(c.booth) + 1))
		else:
			g.press("back")
	Engine.time_scale = 1.0
	_ok(is_instance_valid(g) and bool(g.state().lopussa), "vaalipäivä päättyi (kaikki 14 käsitelty)")
	if not is_instance_valid(g):
		return
	await _frames(20)
	await _snap("loppu")
	var r: Dictionary = g.result()
	print("VH tulos ", r, " kuvat ", shots.keys(), " tehty ", did.keys())
	_ok(int(r.vaalivirheet) == 1 and int(r.valitukset) == 1 and int(r.menetetyt) == 1 and int(r.oikein) == 11, "tulos: 11 oikein, 1 vaalivirhe, 1 valitus, 1 lähti")
	_ok(int(r.siistit) + int(r.sutut) == 5 and int(r.sutut) == 1, "leimat: 5, joista 1 suttuinen (%d + %d)" % [int(r.siistit), int(r.sutut)])
	_ok(String(r.arvosana) != "Kiitettävä" and int(r.palkka) >= 20, "arvosana virheillä: %s, %d mk" % [r.arvosana, int(r.palkka)])
	for k: String in ["leima", "kopissa", "tiski", "ei_tod", "enn", "passi", "vaara_passi", "jono"]:
		_ok(shots.has(k), "kuva otettu: " + k)
	await _frames(70)
	g.press_end()
	await _frames(8)
	_ok(main._vaali_game == null and main.state != "minigame", "paluu Vaalaan (tila %s)" % main.state)
	_ok(is_equal_approx(main.money, raha0 + float(r.palkka)), "palkkio %d mk tilillä (%.0f -> %.0f)" % [int(r.palkka), raha0, main.money])
	_ok(main.clock_min >= kello0 + 120.0, "kello eteni vähintään 120 min (%.0f -> %.0f)" % [kello0, main.clock_min])
	_ok(main._vaali_day == main.day and main.tilat.firsts.has("vaalihuone"), "päiväraja ja ensikerta tallessa")
	print("VH viesti: ", main._msg.text)
	await _snap("paluu")
	main.clock_min = 12.0 * 60.0
	main._on_vaala_door("vaalihuone")
	await _frames(3)
	_ok(main._vaali_game == null and main._msg.text.contains("jo tehty"), "toinen kerta samana päivänä estetty")

	# --- Keskeytys.
	main._vaali_day = -1
	var raha1: float = main.money
	main._on_vaala_door("vaalihuone")
	await _frames(8)
	g = main._vaali_game
	_ok(g != null, "uusi vuoro")
	if g != null:
		g.quit()
		await _frames(8)
		_ok(main._vaali_game == null and main._msg.text.contains("kesken") and is_equal_approx(main.money, raha1), "keskeytys: ei palkkiota")

	# --- Botti.
	main._vaali_day = -1
	var maine0: float = main.maine
	main._start_vaalihuone(true)
	await _frames(6)
	g = main._vaali_game
	if g != null:
		g.bot = true
		var res := {}
		g.finished.connect(func(rr: Dictionary) -> void: res.merge(rr))
		Engine.time_scale = 4.0
		n = 0
		while is_instance_valid(g) and res.is_empty() and n < 40000:
			await get_tree().process_frame
			n += 1
		Engine.time_scale = 1.0
		print("VH botti: ", res)
		_ok(not res.is_empty() and String(res.get("arvosana", "")) == "Kiitettävä" and int(res.get("oikein", 0)) == 14 and int(res.get("vaalivirheet", 9)) == 0
			and int(res.get("sutut", 9)) == 0, "botti: kiitettävä, 14/14, ei virheitä")
		_ok(main.maine >= minf(100.0, maine0 + 2.0) - 0.01, "maine +2 kiitettävästä")
	await _frames(6)
	print("VH VALMIS vikoja=%d" % vikoja)
