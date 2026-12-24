extends Node
## Tervahauta (scripts/tervahauta_game.gd, mokki.gd _build_terva_site, main.gd _start_tervahauta). Ajo:
## aja.sh scene tervahauta  (kuvat <polku>_th_*.png).
## Tarkistaa: E-vihje paikalla, pelin aloitus ja rajaus (kasan huippu ja tyvi ruudulla, koko pikseleinä),
## vaiheet kantojen pinoaminen (kerros kerrallaan, vain kuluva kerros), turvepeite ja savuaukko, sytytys (nappi pohjassa
## ja tähtäys), vahti (mittari, savu, liekki, ilmareikä, yö), tulokset (valmis, paloi, sammui, lopetus ennen sytytystä
## ei kuluta päivää), palkinto ja kerran päivässä, poltettu hauta, tallennus.
## Lisäksi paikka metsässä: puut pois aukiolta, sileä maa, Santun reitti mökiltä haudalle ja merkki karttaan.
## Osat (voi ajaa rinnakkain omilla AJO_KANSIO- ja TMPDIR-kansioilla): --osa=paikka (paikka ja kartta), --osa=peli (kasaus, peite ja sytytys kuvina),
## --osa=vahti (kasaus ilman kuvia, vahti ja tulos kuvina).

const Endings := preload("res://scripts/endings.gd")

var main
var vikoja := 0
var _cur: Node3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TH OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_th_" + suffix + ".png")
	return "user://th_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


## Valinnalla --nopea ruutu piirretään vain kuvia varten (ohjelmallinen piirto vie metsässä sekunteja ruutua kohti).
func _snap(suffix: String) -> void:
	var piirto := RenderingServer.render_loop_enabled
	var alku := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix, " ", Time.get_ticks_msec() / 1000, " s (kuvaus ", (Time.get_ticks_msec() - alku) / 1000, " s)")


## Poltetun haudan kuva vapaalla kameralla (pelaajan kamera ei katso hautaan).
## Paikan staattinen rekvisiitta ja poltettu hauta pelin kameralla (peli piilotetaan, kamera katsoo hautaan).
func _snap_pit(suffix: String) -> void:
	var g := await _start()
	await _frames(6)
	g.visible = false
	main.mokki.terva_props.visible = suffix == "paikka"
	main.mokki.terva_jaannos.visible = suffix != "paikka"
	await _frames(4)
	await _snap(suffix)
	g._quit()
	await _until(func(): return _game() == null, 20.0)
	await _frames(6)


func _game() -> Node3D:
	for c in main.mokki.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("tervahauta_game.gd"):
			return c
	return null


## Odottaa ehtoa enintään limit sekuntia (seinäkello), palauttaa tosi, jos ehto täyttyi.
func _until(cond: Callable, limit := 20.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t0 < limit * 1000.0:
		await get_tree().process_frame
	return cond.call()


func _aim(g: Node3D, p: Vector3) -> void:
	var a: Vector2 = g._aim_to(p)
	g._yaw = a.x
	g._pitch = a.y


func _start() -> Node3D:
	main._hint.text = ""
	main._start_tervahauta()
	await _frames(6)
	var g := _game()
	_cur = g
	return g


## Pinoaa, peittää ja sytyttää kuin pelaaja: tähtää paikkaan ja pitää nappia pohjassa.
func _build_all(g: Node3D, snaps := false) -> void:
	g.sim_press = true
	var guard := 0
	while g.phase == "stack" and guard < 4000:
		guard += 1
		var cr: int = g._cur_ring()
		for s in g._stumps:
			if not s.done and s.ring == cr:
				_aim(g, s.base + Vector3(0, 0.35, 0))
				break
		await get_tree().process_frame
		if snaps and g._stumps.filter(func(x): return x.done).size() == 8 and not FileAccess.file_exists(_path("kasa_puoli")):
			await _snap("kasa_puoli")
	g.sim_press = false
	await _frames(25)
	if snaps:
		await _snap("kasa_valmis")
	g.sim_press = true
	guard = 0
	while g.phase == "turf" and guard < 4000:
		guard += 1
		for t in g._turfs:
			if not t.done:
				_aim(g, t.pos)
				break
		await get_tree().process_frame
		if snaps and g._turfs.filter(func(x): return x.done).size() == 8 and not FileAccess.file_exists(_path("peite_puoli")):
			await _snap("peite_puoli")
	g.sim_press = false
	await _frames(20)
	if snaps:
		await _snap("peite_valmis")
	guard = 0
	g.sim_press = true
	var snapped := false
	while g.phase == "light" and guard < 3000:
		guard += 1
		_aim(g, Vector3(0, g.DOME_H, 0))
		await get_tree().process_frame
		if snaps and not snapped and g._light_p > 0.5:
			snapped = true
			await _snap("sytytys")
	g.sim_press = false


## Vahtibotti: pitää lämmön vihreällä (turve yli 0,56, ilmareikä alle 0,46), tähtää liekkiin ja reikään.
func _watch_bot(g: Node3D, seconds: float, snaps := false) -> void:
	var t_end: float = g.watch_t + seconds
	var snapped := {}
	while is_instance_valid(g) and g.phase == "watch" and g.watch_t < t_end:
		await get_tree().process_frame
		var tgt := Vector3(0, 0.7, 0)
		if not g._flares.is_empty():
			tgt = g._turfs[g._flares[0].slot].pos
		elif g._hole_i >= 0:
			tgt = g._holes[g._hole_i].pos
		_aim(g, tgt)
		await get_tree().process_frame
		if g.heat > 0.56:
			g._action()
		elif g.heat < 0.46:
			g._alt_action()
		if snaps:
			if g.watch_t > 3.0 and not snapped.has("hyva"):
				snapped["hyva"] = true
				await _snap("vahti_hyva")
			if g.watch_t > 14.0 and not snapped.has("yo"):
				snapped["yo"] = true
				g.watch_t = 36.0  # yö: kello 8 + 36/64*72 = 48,5 h eli klo 0:30
				await _frames(10)


func run() -> void:
	Engine.max_fps = 60
	await _until(func(): return not main.cutscene.busy and main.state == "ulkona", 90.0)
	main.quests = load("res://scripts/quests.gd").new()
	main.endings = Endings.new()
	main.money = 100.0
	main._terva_day = -1
	main._terva_best = 0
	main._terva_litrat = 0
	main.clock_min = 9.0 * 60.0
	var mokki = main.mokki
	mokki.ensure_built()
	await _frames(6)
	main._hommat_prepare()
	# 1) Paikka ja E-vihje.
	var l: Vector3 = Mokki_local()
	if not OS.get_cmdline_user_args().has("--osa=peli") and not OS.get_cmdline_user_args().has("--osa=vahti"):
		await _paikka_ja_kartta(l)
	if OS.get_cmdline_user_args().has("--osa=paikka"):
		print("TH valmis, vikoja %d" % vikoja)
		return
	_ok(mokki.terva_props != null and mokki.terva_jaannos != null, "paikka rakennettu (rekvisiitta ja poltettu hauta)")
	_ok(not mokki.terva_jaannos.visible, "poltettu hauta piilossa ennen polttoa")
	var yh: float = mokki.h(l.x, l.z)
	main.walker_out.global_position = mokki.to_global(Vector3(l.x + 0.4, yh + 0.3, l.z + 3.4))
	await _frames(8)
	_ok(main._hint.text.contains("tervahauta"), "E-vihje haudan luona: '%s'" % main._hint.text)
	# Paikka kuvattuna ennen peliä.
	await _snap_pit("paikka")
	if OS.get_cmdline_user_args().has("--osa=poltettu"):
		main._terva_day = main.day
		mokki.terva_jaannos.visible = true
		await _snap_pit("poltettu")
		get_tree().quit()
		return
	# 2) Aloitus ja rajaus.
	var g := await _start()
	_ok(g != null, "peli käynnistyi")
	if g == null:
		get_tree().quit()
		return
	await _frames(10)
	_ok(not mokki.terva_props.visible, "rekvisiitta piilossa pelin ajan")
	var cam: Camera3D = g._cam
	var vs := Vector2(get_viewport().get_visible_rect().size)
	var apex := cam.unproject_position(g.to_global(Vector3(0, g.DOME_H, 0)))
	var base_l := cam.unproject_position(g.to_global(Vector3(-g.DOME_R, 0.0, 0)))
	var base_r := cam.unproject_position(g.to_global(Vector3(g.DOME_R, 0.0, 0)))
	var barrel := cam.unproject_position(g.to_global(g.BARREL_POS + Vector3(0, 0.25, 0)))
	var pile := cam.unproject_position(g.to_global(Vector3(-2.0, 0.3, 0.4)))
	print("TH rajaus: ruutu ", vs, " huippu ", apex, " tyvi vas ", base_l, " tyvi oik ", base_r, " tynnyri ", barrel, " kantopino ", pile)
	var inside := func(p: Vector2) -> bool: return p.x > 0.0 and p.y > 0.0 and p.x < vs.x and p.y < vs.y
	_ok(inside.call(apex) and inside.call(base_l) and inside.call(base_r), "kasan huippu ja tyvi ruudulla")
	_ok(inside.call(barrel), "tynnyri ruudulla")
	_ok(base_l.distance_to(base_r) > vs.x * 0.3, "kasa täyttää vähintään 30 %% ruudun leveydestä (%d px)" % int(base_l.distance_to(base_r)))
	# Haudan pohja (multalevy, säde 1,85) näkyy kokonaan: reunan pisteet ruudulla ja maanpinnan yläpuolella.
	var cut := 0
	var buried := 0
	for k in 16:
		var a := TAU * k / 16.0
		var q := Vector3(cos(a) * 1.85, 0.0, sin(a) * 1.85)
		var gy: float = g.ground_y(Vector2(q.x, q.z))
		if gy > g.pohja_y(Vector2(q.x, q.z)) + 0.005:
			buried += 1
		var sp := cam.unproject_position(g.to_global(q + Vector3(0, gy, 0)))
		if not (sp.x > 20.0 and sp.x < vs.x - 170.0 and sp.y > 20.0 and sp.y < vs.y - 60.0):
			cut += 1
	_ok(cut == 0, "pohjan reuna kokonaan ruudulla (%d/16 pistettä ulkona)" % cut)
	_ok(buried == 0, "pohja maanpinnan päällä (%d/16 reunapistettä maan alla)" % buried)
	await _snap("alku")
	# Kävely haudan ympäri: sivuaskel ja haudan taakse; rajat ja esteet pitävät.
	var e0: Vector3 = g.eye
	Input.action_press("left")
	for i in 60:
		await get_tree().process_frame
	Input.action_release("left")
	var moved := Vector2(g.eye.x - e0.x, g.eye.z - e0.z).length()
	_ok(moved > 0.5, "liikenäppäin kävelyttää (%.2f m)" % moved)
	_aim(g, Vector3(0, 0.6, 0))
	await _frames(4)
	await _snap("kavely_sivu")
	g.eye = Vector3(0.6, g.eye.y, -3.4)
	Input.action_press("forward")
	for i in 120:
		_aim(g, Vector3(0, 0.6, 0))
		await get_tree().process_frame
	Input.action_release("forward")
	var r_in := Vector2(g.eye.x, g.eye.z).length()
	_ok(r_in >= g.WALK_RING.x - 0.01, "kasaa kohti kävellessä pysähtyy reunalle (%.2f m)" % r_in)
	await _snap("kavely_takaa")
	g.eye = Vector3(-2.7, g.eye.y, 1.9)
	await _frames(3)
	_ok(Vector2(g.eye.x - g.SANTTU_SPOT.x, g.eye.z - g.SANTTU_SPOT.z).length() >= 0.54, "Santun läpi ei kävele")
	g.eye = g.EYE
	await _frames(3)
	# 3) Vaiheet: ensimmäinen kerros ensin (vain kuluvan kerroksen merkit näkyvät).
	var vis: int = g._stumps.filter(func(s): return s.marker.visible).size()
	_ok(vis == g.RINGS[0][0], "alussa vain sisimmän kerroksen merkit näkyvät (%d)" % vis)
	g.huojunta = 0.0  # tuulenpuuska voi muuten heittää tähtäimen sisimmän kerroksen paikalle
	await _frames(2)
	g.sim_press = true
	_aim(g, g._stumps[g._stumps.size() - 1].base)  # uloimman kerroksen paikka: ei saa asettua
	await _frames(12)
	_ok(g._stumps.filter(func(s): return s.done).size() == 0, "uloimpaan kerrokseen ei voi pinota ennen sisintä")
	g.sim_press = false
	g.huojunta = 1.0
	await _build_all(g, not OS.get_cmdline_user_args().has("--osa=vahti"))
	_ok(g.phase == "watch", "kasa, peite ja sytytys läpi: vaihe %s" % g.phase)
	if OS.get_cmdline_user_args().has("--osa=loppu"):
		g.tar = g.WATCH_S * 0.9
		g.watch_t = g.WATCH_S - 1.0
		g.heat = 0.55
		await _until(func(): return g.phase == "end", 20.0)
		for i in 12:
			await get_tree().process_frame
		get_tree().quit()
		return
	_ok(g._stumps.all(func(s): return s.done) and g._turfs.all(func(t): return t.done), "kaikki kannot ja turpeet paikoillaan")
	# Kantojen läpimenot: kannon latvat kasan sisällä (peitteen alla).
	var out := 0
	for s in g._stumps:
		var tp: Vector3 = s.top
		var inside_dome: bool = (tp.x * tp.x + tp.z * tp.z) / (g.DOME_R * g.DOME_R) + tp.y * tp.y / (g.DOME_H * g.DOME_H) < 0.95
		if not inside_dome:
			out += 1
	_ok(out == 0, "kaikki kannot peitteen sisällä (%d ulkona)" % out)
	await _frames(20)
	await _snap("vahti_alku")
	# 4) Vahti: botti pitää lämmön vihreällä; kuuma ja kylmä kuvina.
	var t0h := Time.get_ticks_msec()
	while g._flares.is_empty() and Time.get_ticks_msec() - t0h < 15000:
		g.heat = 0.9
		await get_tree().process_frame
	await _frames(8)
	await _snap("vahti_kuuma")
	_ok(not g._flares.is_empty(), "kuumana liekki puskee läpi")
	var f0: Dictionary = g._flares[0] if not g._flares.is_empty() else {}
	if not f0.is_empty():
		var before: float = g.heat
		_aim(g, g._turfs[f0.slot].pos)
		await _frames(3)
		g._act_cd = 0.0
		g._action()
		_ok(before - g.heat > 0.25, "liekkiin tähdätty turve jäähdyttää tuplasti (%.2f -> %.2f)" % [before, g.heat])
		_ok(g._flares.is_empty(), "tukittu liekki poistuu")
	g._flare_next = 0.0
	t0h = Time.get_ticks_msec()
	while g._hole_i < 0 and Time.get_ticks_msec() - t0h < 15000:
		g.heat = 0.2
		await get_tree().process_frame
	await _frames(8)
	await _snap("vahti_kylma")
	_ok(g._hole_i >= 0, "kylmänä ilmareikä tukkeutuu (merkitty)")
	if g._hole_i >= 0:
		var b2: float = g.heat
		_aim(g, g._holes[g._hole_i].pos)
		await _frames(3)
		g._act_cd = 0.0
		g._alt_action()
		_ok(g.heat - b2 > 0.25, "tähdätty ilmareikä kuumentaa tuplasti (%.2f -> %.2f)" % [b2, g.heat])
	g.heat = 0.55
	await _watch_bot(g, 14.0, true)
	_ok(g.tar > 4.0, "sopivalla lämmöllä tervaa kertyy (%.1f s)" % g.tar)
	await _frames(12)
	await _snap("vahti_yo")
	g.tar = g.WATCH_S * 0.9
	g.watch_t = g.WATCH_S - 3.0
	await _watch_bot(g, 6.0)
	await _until(func(): return g.phase == "end", 10.0)
	_ok(g.result == "ok", "vahti päättyy valmiina: tulos %s" % g.result)
	_ok(g.litres >= 30 and g.litres <= 40, "tervaa %d litraa" % g.litres)
	await _snap("tulos")
	var money0: float = main.money
	await _until(func(): return _game() == null, 40.0)
	await _frames(10)
	_ok(main.state == "ulkona", "peli päättyi ja pelaaja takaisin: tila %s" % main.state)
	_ok(main._terva_day == main.day, "päivä kulutettu")
	_ok(main.money > money0, "terva myytiin (%.1f -> %.1f)" % [money0, main.money])
	_ok(mokki.terva_jaannos.visible, "poltettu hauta näkyy")
	_ok(mokki.terva_props.visible, "rekvisiitta palautui")
	_ok(main.tilat.first("tervahauta_valmis", 0.0) == false, "päiväkirjamerkintä valmis kirjattu")
	main.walker_out.global_position = mokki.to_global(Vector3(l.x + 0.4, yh + 0.3, l.z + 3.4))
	await _frames(8)
	_ok(main._hint.text.contains("Uusi hauta huomenna"), "toinen kerta samana päivänä: '%s'" % main._hint.text)
	await _snap_pit("poltettu")
	# 5) Paloi ja sammui (seuraavana päivänä), lopetus ennen sytytystä ei kuluta päivää.
	main._terva_day = -1
	g = await _start()
	await _frames(8)
	g._quit()
	await _until(func(): return _game() == null, 5.0)
	await _frames(6)
	_ok(main._terva_day == -1, "lopetus ennen sytytystä ei kuluta päivää")
	for res in ["paloi", "sammui"]:
		main._terva_day = -1
		g = await _start()
		await _build_all(g)
		await _frames(6)
		g.tar = g.WATCH_S * 0.5
		g.heat = 0.99 if res == "paloi" else 0.0
		var t0 := Time.get_ticks_msec()
		while is_instance_valid(g) and g.phase == "watch" and Time.get_ticks_msec() - t0 < 30000:
			g.heat = 0.99 if res == "paloi" else 0.0
			await get_tree().process_frame
		_ok(is_instance_valid(g) and g.result == res, "tulos %s" % res)
		if is_instance_valid(g):
			_ok(g.litres == (10 if res == "paloi" else 20), "%s: tervaa %d l (paloi puolet, sammui kertyneet)" % [res, g.litres])
			await _frames(30)
			await _snap("tulos_" + res)
		await _until(func(): return _game() == null, 40.0)
		await _frames(6)
		_ok(main._terva_day == main.day, "%s: päivä kulutettu" % res)
	# 6) Tallennus.
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var th: Dictionary = cfg.get_value("mokki", "tervahauta", {})
	_ok(int(th.get("paiva", -2)) == main.day and int(th.get("litrat", 0)) > 0 and int(th.get("ennatys", 0)) >= 30, "tallennus: %s" % str(th))
	print("TH valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("TH OK kaikki tarkistukset")


## Paikka metsässä (aukio, maa, reitti) ja merkki pelaajan karttaan (Santun juttelu, tallennus, kartat).
func _paikka_ja_kartta(l: Vector3) -> void:
	var mokki = main.mokki
	var c := Vector2(l.x, l.z)
	_ok(l.x > 30.0, "hauta mökin oikealla puolella rannasta katsottuna (x %.0f)" % l.x)
	# Maa: korkeuserot kasan pohjan alla ja työalueella, rekvisiitan jalat maassa.
	var lo := INF
	var hi := -INF
	for k in 24:
		for rr in [0.6, 1.2, 1.85]:
			var y: float = mokki.h(c.x + cos(TAU * k / 24.0) * rr, c.y + sin(TAU * k / 24.0) * rr)
			lo = minf(lo, y)
			hi = maxf(hi, y)
	_ok(hi - lo < 0.35, "pohja lähes tasainen (ero %.2f m)" % (hi - lo))
	var g0: float = mokki.ground_h(c.x, c.y) if mokki.has_method("ground_h") else mokki.h(c.x, c.y)
	_ok(absf(g0 - mokki.h(c.x, c.y)) < 0.05, "näkyvä maa ja mallin korkeus samat (ero %.3f m)" % (g0 - mokki.h(c.x, c.y)))
	# Aukio: yksikään puu ei kasva haudan päällä. Törmäyssäde maasta ylös ja sivuille ei osu runkoon.
	var osumat := 0
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	main.walker_out.global_position = mokki.to_global(Vector3(c.x + 0.4, mokki.h(c.x, c.y) + 0.4, c.y + 3.4))
	await _frames(30)
	for k in 32:
		var d := Vector2(cos(TAU * k / 32.0), sin(TAU * k / 32.0))
		var a3: Vector3 = mokki.to_global(Vector3(c.x + d.x * 2.4, mokki.h(c.x, c.y) + 1.9, c.y + d.y * 2.4))
		var b3: Vector3 = mokki.to_global(Vector3(c.x + d.x * 5.5, mokki.h(c.x, c.y) + 1.9, c.y + d.y * 5.5))
		var q := PhysicsRayQueryParameters3D.create(a3, b3)
		q.exclude = [main.walker_out.get_rid()]
		var osuma := space.intersect_ray(q)
		if not osuma.is_empty():
			osumat += 1
			print("TH osuma ", osuma.position, " ", osuma.collider)
	_ok(osumat == 0, "aukio vapaa puista (%d osumaa 32 säteestä)" % osumat)
	# Santun reitti pihalta haudalle: löytyy, kulkee vapaita ruutuja ja syntyy ilman nykäystä.
	mokki.walk_free(0, 0)
	var t0 := Time.get_ticks_usec()
	mokki._nav_build()
	var t1 := Time.get_ticks_usec()
	var alku := Vector2(6.0, 9.0)
	var reitti: Array = mokki._route(alku, c + Vector2(2.6, 1.8))
	var t2 := Time.get_ticks_usec()
	print("TH reitti: ruudukko %.0f ms, haku %.0f ms, %d pistettä" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, reitti.size()])
	_ok(reitti.size() >= 1 and (reitti[-1] as Vector2).distance_to(c) < 4.0, "reitti haudalle löytyy")
	var esteet := 0
	var pituus := 0.0
	var ed := alku
	for p in reitti:
		var q2: Vector2 = p
		var n := maxi(1, ceili(ed.distance_to(q2) / 0.25))
		for i in n:
			var w := ed.lerp(q2, float(i) / n)
			# Ruudun kulman hipaisu ei ole este: esteissä on jo Santun säde (NAV_BODY) mukana.
			var kiinni := func(o: Vector2) -> bool: return not mokki.walk_free(w.x + o.x, w.y + o.y)
			if w.distance_to(alku) > 1.0 and [Vector2(0.1, 0.1), Vector2(-0.1, 0.1), Vector2(0.1, -0.1), Vector2(-0.1, -0.1)].all(kiinni):
				esteet += 1
				print("TH reitin este ", w, " hautaan ", w.distance_to(c))
		pituus += ed.distance_to(q2)
		ed = q2
	_ok(esteet == 0, "reitti kulkee puiden ja talojen ohi (%d estettä, %.0f m)" % [esteet, pituus])
	# Kartta: merkkiä ei ole ennen Santtua, juttelu tuo sen, se säilyy tallennuksessa ja pelaaja voi löytää paikan itse.
	main.quests.tarina.nosta_naytos(2)  # uusi tehtäväolio alkaa ensimmäisestä illasta, jolloin Santtu ei puhu haudasta
	main.terva_merkitty = false
	var ids := []
	for o in main._talk_options("santtu"):
		ids.append(o.id)
	_ok("terva_paikka" in ids, "Santulta voi kysyä haudan paikkaa")
	await _kartta(c, "kartta_ennen")
	var r: Array = main._on_santtu_menu("terva_paikka")
	_ok(main.terva_merkitty and r.size() == 2 and str(r[1]).contains("karttaan"), "Santtu merkitsee paikan karttaan: '%s'" % r[1])
	ids.clear()
	for o in main._talk_options("santtu"):
		ids.append(o.id)
	_ok(not ("terva_paikka" in ids), "kysymys poistuu, kun paikka on merkitty")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(bool(cfg.get_value("mokki", "tervahauta", {}).get("merkitty", false)), "merkki tallessa")
	await _kartta(c, "kartta_merkki")
	main.terva_merkitty = false
	main._terva_day = -1
	main.walker_out.global_position = mokki.to_global(Vector3(c.x + 0.4, mokki.h(c.x, c.y) + 0.3, c.y + 3.4))
	await _frames(8)
	_ok(main.terva_merkitty, "paikan löytäminen merkitsee sen")
	# Kuvat: haudan paikka metsässä ylhäältä, polulta ja mökin suunnasta.
	var cam := Camera3D.new()
	cam.far = 900.0
	main.add_child(cam)
	for v in [["metsa_ylhaalta", Vector3(0.0, 26.0, 22.0), 0.0], ["metsa_lahelta", Vector3(-4.6, 2.2, 5.2), 0.5], ["metsa_ranta", Vector3(-70.0, 34.0, 78.0), 0.0]]:
		var o3: Vector3 = v[1]
		var y0: float = mokki.h(c.x, c.y)
		cam.global_position = mokki.to_global(Vector3(c.x, y0, c.y) + o3)
		cam.look_at(mokki.to_global(Vector3(c.x, y0 + float(v[2]), c.y)))
		cam.current = true
		await _frames(12)
		await _snap(v[0])
	cam.queue_free()
	await _frames(3)


## Paperikartta auki mökin ja haudan kohdalta.
func _kartta(c: Vector2, nimi: String) -> void:
	main._paper.toggle()
	await _frames(3)
	main._paper._vcenter = load("res://scripts/mokki.gd").to_map2(c * 0.5)
	main._paper._vzoom = 4.0
	main._paper._view.queue_redraw()
	main._paper.queue_redraw()
	await _frames(4)
	await _snap(nimi)
	main._paper.toggle()
	await _frames(3)


func Mokki_local() -> Vector3:
	return load("res://scripts/mokki.gd").TERVA_LOCAL
