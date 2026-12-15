extends Node
## Sotilaskotisisaren apuna (#111 idea 19): scripts/sotku_game.gd, retki_varuskunta.gd spot "sotku", main.gd _start_sotku.
## Ajo: aja.sh scene sotku  (kuvat <polku>_sotku_*.png).
## Tarkistaa: sivuoven E-paikka ja vihje (maalla, eri paikassa kuin munkkikahvien ovi), kiinni illalla, aloitus, rajaus
## (kuppi, vitriini, tarjotin, etumainen varusmies, sisar ja pelaaja ruudulla, tuotteet vähintään 40 px), käsin palvelu
## (tuotteet tilauksesta, kahvi täyteen, vajaa kuppi ei lähde), väärä tuote ja läikkynyt kuppi, botin koko vuoro
## (ruuhka, palvellut, arvosana), palkinnot, tallennus, päiväraja ja keskeytys.

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_sotku_" + suffix + ".png")
	return "user://sotku_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


func _wait(g, cond: Callable, max_frames := 2000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


func _frame_check(g, what: String) -> void:
	var cam: Camera3D = g.cam()
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var r := Rect2(Vector2.ZERO, vs)
	var pts := {"kuppi": g.CUP_AT, "tarjotin": g.TRAY_AT, "kassa": g.KASSA_AT}
	for t: Dictionary in g.TUOTTEET:
		pts[String(t.id)] = Vector3(float(t.x), g.SHOW_Y, 0.0)
	pts["sisar"] = g._sisar.global_position + Vector3(0, 1.5, 0)
	pts["pelaaja"] = g._me.global_position + Vector3(0, 1.5, 0)
	for k: String in pts:
		var sp := cam.unproject_position(pts[k])
		_ok(r.has_point(sp), "%s ruudulla (%s, %s)" % [k, what, sp.round()])
	# Munkin koko vitriinissä (halkaisija 10,4 cm).
	var m0 := cam.unproject_position(Vector3(float(g.TUOTTEET[1].x), g.SHOW_Y + 0.04, -0.06) + Vector3(-0.052 * g.ITEM_K, 0, 0))
	var m1 := cam.unproject_position(Vector3(float(g.TUOTTEET[1].x), g.SHOW_Y + 0.04, -0.06) + Vector3(0.052 * g.ITEM_K, 0, 0))
	var c0 := cam.unproject_position(g.CUP_AT + Vector3(-0.042 * g.ITEM_K, 0.05, 0))
	var c1 := cam.unproject_position(g.CUP_AT + Vector3(0.042 * g.ITEM_K, 0.05, 0))
	print("SK koot %s: munkki %.0f px, kuppi %.0f px (ruutu %s)" % [what, m0.distance_to(m1), c0.distance_to(c1), vs])
	_ok(m0.distance_to(m1) >= 38.0, "munkki noin 40 px tai isompi (%.0f)" % m0.distance_to(m1))
	var q: Dictionary = g.state().front
	if not q.is_empty():
		var n: Node3D = q.node
		var ap: AnimationPlayer = n.anim
		print("SK etumaisen animaatio %s: _current %s, soi %s (%.2f s), c.anim %s, paikka %s" % [what, n._current, ap.current_animation,
			ap.current_animation_position, q.anim, n.position])
		var foot := cam.unproject_position(n.global_position + Vector3(0, 0.3, 0))
		var head := cam.unproject_position(n.global_position + Vector3(0, float(q.h), 0))
		_ok(r.has_point(foot) or r.has_point(head), "etumainen varusmies kuvassa (%s, %s – %s)" % [what, foot.round(), head.round()])
		# Etumainen ei peitä tarjotinta: tarjottimen keskusta ei ole hahmon vartalon kohdalla ruudulla.
		var tp := cam.unproject_position(g.TRAY_AT)
		var body := cam.unproject_position(n.global_position + Vector3(0, 1.0, 0))
		print("SK tarjotin %s, varusmiehen vartalo %s" % [tp.round(), body.round()])
		_ok(absf(tp.x - body.x) > 70.0 * vs.x / 1920.0, "varusmies ei peitä tarjotinta (%s)" % what)


func _serve_front(g, shots: bool) -> bool:
	if not await _wait(g, func() -> bool: return not g.state().front.is_empty(), 3000):
		return false
	var f: Dictionary = g.state().front
	var before: int = g.state().r.palveltu
	var need: Array = (f.left as Array).duplicate()
	print("SK tilaus '%s' %s" % [f.line, need])
	for id: String in need:
		var idx := 0
		for i in g.TUOTTEET.size():
			if g.TUOTTEET[i].id == id:
				idx = i
		g.select(idx)
		await _frames(30)
		if id == "kahvi":
			await _wait(g, func() -> bool: return g._cup != null and g._fill == 0.0, 200)
			g.pour(true)
			await _wait(g, func() -> bool: return g.state().fill >= 0.45, 600)
			if shots:
				await _snap("kaato")
			g.pour(false)
			await _frames(10)
			_ok(g._cup != null and g.state().fill > 0.4, "vajaa kuppi ei lähtenyt (%.2f)" % g.state().fill)
			g.pour(true)
			await _wait(g, func() -> bool: return g.state().fill >= 0.86, 600)
			g.pour(false)
		else:
			g.take()
		await _wait(g, func() -> bool: return g.state().flying == 0, 200)
		await _frames(4)
		if shots and id == need[0] and need.size() > 1:
			await _snap("tilaus")
	await _frames(10)
	return g.state().r.palveltu == before + 1


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.tilat.firsts.erase("sotku")
	main.tilat.firsts.erase("sotku_kiitettava")
	main._sotku_day = -1
	main._open_varuskunta()
	await _frames(30)
	var vk = main.retki_int
	_ok(vk.spots.has("sotku") and vk.spots.has("sotilaskoti"), "sivuoven ja munkkikahvien E-paikat")
	if not vk.spots.has("sotku"):
		get_tree().quit()
		return
	var sp: Vector3 = vk.spots.sotku[0]
	var mk: Vector3 = vk.spots.sotilaskoti[0]
	print("SK sivuovi %s, munkkikahvit %s, väli %.1f m" % [sp, mk, Vector2(sp.x, sp.z).distance_to(Vector2(mk.x, mk.z))])
	_ok(Vector2(sp.x, sp.z).distance_to(Vector2(mk.x, mk.z)) > 4.0, "sivuovi eri paikassa kuin pääovi")
	_ok(absf(sp.y - vk.h(sp.x, sp.z)) < 0.05, "sivuovi maan tasolla")
	var w: Node3D = vk.walker
	w.position = sp + Vector3(0, 0.4, 0)
	await _frames(10)
	print("SK vihje '%s'" % vk.hint)
	_ok(vk.hint.contains("sivuovi"), "E-paikan vihje")
	await _snap("paikka")
	main.clock_min = 21.0 * 60.0
	main._on_retki_acted("sotku")
	await _frames(4)
	_ok(main._sotku_game == null, "kiinni klo 21 ('%s')" % main._msg.text)

	# --- Aloitus ja rajaus
	main.clock_min = 16.0 * 60.0
	var money0: float = main.money
	main._on_retki_acted("sotku")
	await _frames(8)
	var g = main._sotku_game
	_ok(g != null, "vuoro alkaa klo 16")
	if g == null:
		get_tree().quit()
		return
	g.seed_value = 7
	await _wait(g, func() -> bool: return not g.state().front.is_empty(), 3000)
	await _frames(20)
	await _snap("alku")
	_frame_check(g, "alku")

	# --- Käsin: kaksi asiakasta oikein, kahvi kahdessa osassa (vajaa ei lähde).
	var served := 0
	for k in 2:
		if await _serve_front(g, k == 0):
			served += 1
	_ok(served == 2, "kaksi palveltu käsin (%d)" % served)
	var st: Dictionary = g.state()
	_ok(st.r.kassa > 0.0, "kassaan rahaa (%.2f mk)" % st.r.kassa)

	# --- Väärä tuote: tuote, jota etumainen ei tilannut, palaa eikä täytä tilausta.
	await _wait(g, func() -> bool: return not g.state().front.is_empty(), 3000)
	var f: Dictionary = g.state().front
	var wrong := ""
	for t: Dictionary in g.TUOTTEET:
		if t.id != "kahvi" and not (f.left as Array).has(t.id):
			wrong = String(t.id)
			break
	if wrong != "":
		for i in g.TUOTTEET.size():
			if g.TUOTTEET[i].id == wrong:
				g.select(i)
		await _frames(30)
		var v0: int = g.state().r.vaarin
		g.take()
		await _wait(g, func() -> bool: return g.state().flying == 0, 200)
		await _frames(30)
		_ok(g.state().r.vaarin == v0 + 1, "väärä tuote huomattu (%s)" % wrong)
		_ok(g.state().tray == 0 or (g.state().front.left as Array).size() == (f.all as Array).size(), "väärä tuote ei jäänyt tarjottimelle")
		await _snap("vaarin")
	# --- Läikkyvä kuppi
	g.select(0)
	await _frames(30)
	await _wait(g, func() -> bool: return g._cup != null and g._fill == 0.0, 200)
	var k0: int = g.state().r.kaatui
	var tr0: int = g.state().tray
	g.pour(true)
	await _wait(g, func() -> bool: return g.state().r.kaatui > k0, 600)
	await _frames(6)
	await _snap("laikkyi")
	_ok(g.state().r.kaatui == k0 + 1 and not g.state().pouring, "yli kaadettu kuppi läikkyi ja kaato loppui")
	_ok(g.state().tray == tr0 and g.state().flying == 0, "läikkynyt kuppi ei mennyt tarjottimelle")
	await _wait(g, func() -> bool: return g._cup != null, 200)
	_ok(g._cup != null and g.state().fill == 0.0, "uusi tyhjä kuppi tilalle")

	# --- Botti hoitaa loput: ruuhka ja loppu.
	g.bot = true
	Engine.time_scale = 4.0
	var res := {}
	g.finished.connect(func(r: Dictionary) -> void: res.merge(r))
	var taken := {}
	var max_q := 0
	var guard := 0
	while res.is_empty() and guard < 40000 and is_instance_valid(g):
		guard += 1
		var s: Dictionary = g.state()
		max_q = maxi(max_q, int(s.queue))
		if not taken.has("ruuhka") and s.rush and float(s.t) > g.RUSH_AT + 8.0:
			taken["ruuhka"] = true
			Engine.time_scale = 1.0
			await _frames(2)
			await _snap("ruuhka")
			_frame_check(g, "ruuhka")
			Engine.time_scale = 4.0
		if not taken.has("loppu") and s.phase == "loppu":
			taken["loppu"] = true
			Engine.time_scale = 1.0
			await _frames(6)
			await _snap("loppu")
			Engine.time_scale = 4.0
		await get_tree().process_frame
	Engine.time_scale = 1.0
	print("SK tulos %s, pisin jono %d" % [res, max_q])
	_ok(not res.is_empty() and not res.quit, "vuoro päättyi")
	_ok(taken.has("ruuhka") and max_q >= 4, "ruuhka: jono kasvoi (%d)" % max_q)
	_ok(int(res.get("palveltu", 0)) >= 10, "botti palveli vähintään 10 (%d)" % int(res.get("palveltu", 0)))
	_ok(int(res.get("lahti", 99)) <= 2, "botin vuorosta lähti korkeintaan 2 (%d)" % int(res.get("lahti", 99)))
	_ok(res.get("arvosana", "") in ["Kiitettävä", "Hyvä"], "botin arvosana hyvä (%s)" % res.get("arvosana", ""))
	await _frames(10)
	_ok(main._sotku_game == null and main.state != "minigame", "takaisin varuskuntaan (%s)" % main.state)
	_ok(main.tilat.firsts.has("sotku"), "ensikerta kirjattu")
	_ok(absf(main.money - money0) < 0.01, "vapaaehtoistyö: rahat ennallaan")
	_ok(main.clock_min >= 16.0 * 60.0 + 89.0, "kello eteni (%.0f)" % main.clock_min)
	print("SK viesti '%s'" % main._msg.text)
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "sotku", -1)) == main.day, "päiväraja tallessa")
	# Toinen kerta samana päivänä
	main._on_retki_acted("sotku")
	await _frames(4)
	_ok(main._sotku_game == null, "toinen vuoro samana päivänä estetty ('%s')" % main._msg.text)
	# Keskeytys
	main._start_sotku(true)
	await _frames(10)
	var g2 = main._sotku_game
	_ok(g2 != null, "pakotettu vuoro alkaa")
	if g2 != null:
		var c0: float = main.clock_min
		g2.quit()
		await _frames(6)
		_ok(main._sotku_game == null and main._msg.text.contains("kesken"), "keskeytys ('%s')" % main._msg.text)
		_ok(main.clock_min - c0 < 30.0, "keskeytys ei vie koko vuoroa")
	print("SK valmis, vikoja %d" % vikoja)
