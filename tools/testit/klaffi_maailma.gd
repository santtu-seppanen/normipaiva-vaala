extends Node
## Klaffipöytä oikeassa maailmassa (scripts/klaffipoyta.gd, main.gd _start_klaffipoyta, vaala.gd klaffi_prop).
## Ajo: aja.sh scene klaffipoyta -- [--osa=piha|tupa|vaala|kajaani|yo|syote|video]  (kuvat <polku>_kl_*.png). Ilman osaa: piha.
## Tarkistaa: pöydälle löytyy paikka, taika muuttaa repun sisällön, pelin jälkeen tila, hahmo, ohjaus, kamera ja HUD palautuvat, ahtaassa
## paikassa tulee viesti eikä mikään jää lukkoon, ja taitettu pöytä nojaa Zabukin viereen, kunnes se on poimittu.

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("KL OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


static func _arg(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with(nimi + "="):
			return a.trim_prefix(nimi + "=")
	return oletus


static func _polku(suffix: String) -> String:
	return _arg("--shot", "user://klaffi.png").replace(".png", "_kl_%s.png" % suffix)


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


## Pöytä pystyyn nykyiseen paikkaan, oksikodoni ja Burana ruudukkoon, kuvat, tarvittaessa taika, ja pöytä kasaan. Palauttaa, löytyikö paikka.
static func poyta(m: Node, kuva: String, taika := false) -> bool:
	var puu := m.get_tree()
	var ruutu: Object = load("res://tools/testit/ruutu.gd")
	await m._start_klaffipoyta()
	if m._klaffi_game == null:
		return false
	var g: Node = m._klaffi_game
	g.bot = true
	var valmis := func() -> void:
		while is_instance_valid(g) and g.kiireinen():
			await puu.process_frame
	while is_instance_valid(g) and g._vt < 0.78:
		await puu.process_frame
	await ruutu.kuva(m, kuva.replace(".png", "_1avaus.png"))
	while is_instance_valid(g) and g._vt < 1.55:
		await puu.process_frame
	await ruutu.kuva(m, kuva.replace(".png", "_2jalat.png"))
	await valmis.call()
	if g._omat.hahmo._lod_interval() != 1:  # maailman väen kamera on kilometrien päässä tarkasta näyttämöstä
		print("TESTI VIKA klaffi: pelaajan kädet päivittyvät vain joka %d. ruutu" % g._omat.hahmo._lod_interval())
	for q: Array in [["pino", "opiaatti"], ["ruutu", 1], ["pino", "burana"], ["ruutu", 4]]:
		if not g.valitse(q[0], q[1]):
			print("TESTI VIKA klaffi: kohde puuttuu ", q)
		g._action()
		await valmis.call()
	g.valitse("huivi")
	for i in 40:
		await puu.process_frame
	print("KLAFFI ruudukko ", g._cells, " osuma ", g._match())
	await ruutu.kuva(m, kuva.replace(".png", "_3peli.png"))
	if taika:
		g._action()
		while is_instance_valid(g) and g._teko.get("t", 0.0) < 1.95:
			await puu.process_frame
		await ruutu.kuva(m, kuva.replace(".png", "_4taika.png"))
		await valmis.call()
	g._quit()
	while m._klaffi_game != null:
		await puu.process_frame
	return true


func _reppu() -> void:
	main.klaffipoyta = true
	main.laake = {"opiaatti": 2, "perv": 2, "burana": 1, "panadol": 1, "panacod": 1}
	main.has_sugar = true
	main.has_turbo = true


## Koko kierros nykyisessä paikassa ja tilan palautuminen.
func _kierros(nimi: String) -> void:
	_reppu()
	await _frames(20)
	var tila: String = main.state
	var ennen: Node3D = main._kamera_hahmo()
	print("KL paikka ", nimi, " tila ", tila, " hahmo ", ennen.global_position)
	var t0 := Time.get_ticks_msec()
	var loytyi: bool = await poyta(main, _polku(nimi), true)
	_ok(loytyi, "%s: pöydälle löytyi paikka" % nimi)
	if not loytyi:
		var syyt := {}
		load("res://scripts/klaffipoyta.gd").etsi_paikka(ennen, Vector3.FORWARD, syyt)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = SphereShape3D.new()
		q.transform.origin = ennen.global_position + Vector3(0, 0.6, 0)
		print("KL hylätyt ", syyt, " lähellä ", get_viewport().get_world_3d().direct_space_state.intersect_shape(q, 12).map(func(o: Dictionary) -> String: return str((o.collider as Node).get_path()).right(60)))
		return
	print("KL kesto ", (Time.get_ticks_msec() - t0) / 1000.0)
	_ok(main.laake.get("opiaatti~1", 0) == 2 and main.laake.get("opiaatti", 0) == 1 and main.laake.get("burana", 0) == 0, "%s: taika vaihtoi repun sisällön (%s)" % [nimi, main.laake])
	await _frames(10)
	await _vapaa(nimi, tila)
	await load("res://tools/testit/ruutu.gd").kuva(self, _polku(nimi + "_5jalkeen"))


func _vapaa(nimi: String, tila: String) -> void:
	await _frames(6)
	var w: Node3D = main._kamera_hahmo()
	_ok(main.state == tila, "%s: tila palasi (%s)" % [nimi, main.state])
	_ok(w.visible and w.get("controls_enabled") == true, "%s: hahmo näkyy ja sitä voi ohjata" % nimi)
	_ok(main._hud.visible and not get_tree().root.disable_3d, "%s: HUD ja kuva palasivat" % nimi)
	var kam := get_viewport().get_camera_3d()
	_ok(kam != null and kam.global_position.distance_to(w.global_position) < 12.0, "%s: kamera hahmon luona" % nimi)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main._testi_hud = true
	main._hud.visible = true
	main.clock_min = 13.0 * 60.0
	match _arg("--osa", "piha"):
		"piha":
			await _pihalle()
			await _kierros("piha")
		"tupa":
			main._enter_mokki()
			await _frames(40)
			await _kierros("tupa")
		"yo":
			main.clock_min = 23.5 * 60.0
			await _pihalle()
			await _kierros("yo")
		"vaala":
			await _vaala()
		"video":
			await _video()
		"syote":
			await _pihalle()
			await _syote()
			await _ahdas()
		"kajaani":
			main._ensure_kajaani()
			main.kajaani.ensure_built()
			main._enter_kajaani()
			await _frames(60)
			await _kierros("kajaani")
	print("KL valmis, vikoja ", vikoja)


func _pihalle() -> void:
	main.mokki.ensure_built()
	await _frames(10)
	main._place_on_foot(main.mokki.gpos(load("res://scripts/mokki.gd").RIDE_LOCAL + Vector3(0, 0.3, 2.2)))
	await _frames(60)


func _vaala() -> void:
	main._start_mopo()
	main.klaffipoyta = false
	main._klaffi_sync()
	var v: Node3D = main.mopo_trip.vaala
	var prop: Node3D = v.klaffi_prop
	var ovi: Dictionary = v.doors.filter(func(d: Dictionary) -> bool: return d.id == "klaffipoyta")[0]
	main.mopo_trip.mopo.position = ovi.pos + Vector3(0, 0.6, 0)
	main.mopo_trip.mopo.speed = 0.0
	await _frames(40)
	print("KL vihje ", main.mopo_trip.hint)
	_ok(prop.visible, "taitettu pöytä näkyy ennen poimintaa")
	# Seinä pöydän takana: säde ulkoa sisään pöydän yläreunan korkeudella
	var sisaan: Vector3 = -(ovi.out as Vector3)
	var y := prop.global_position + Vector3(0, 0.75, 0)
	var o := y + (ovi.out as Vector3) * 1.2
	var osuma := get_viewport().get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + sisaan * 4.0))
	print("KL seinä ", (osuma.position - prop.global_position).dot(ovi.out) if not osuma.is_empty() else NAN, " m pöydän paikasta (oletus -0,35)")
	var kam := Camera3D.new()
	main.add_child(kam)
	kam.fov = 50.0
	kam.current = true
	for q: Array in [["edesta", ovi.out * 2.4 + Vector3(0, 1.2, 0)], ["sivulta", (ovi.out as Vector3).cross(Vector3.UP) * 1.5 + ovi.out * 0.25 + Vector3(0, 0.6, 0)], ["kaukaa", ovi.out * 7.0 + Vector3(0, 1.7, 0)]]:
		kam.look_at_from_position(prop.global_position + q[1], prop.global_position + Vector3(0, 0.3, 0))
		await _frames(12)
		await load("res://tools/testit/ruutu.gd").kuva(self, _polku("prop_" + q[0]))
	kam.queue_free()
	main._klaffi_found()
	_ok(not prop.visible and main.klaffipoyta, "poimittu pöytä katoaa seinältä")
	main.mopo_trip.mopo.position = ovi.pos + (ovi.out as Vector3) * 5.0 + Vector3(0, 0.6, 0)
	await _frames(30)
	await _kierros("vaala")


func _paina(toiminto: String) -> void:
	Input.action_press(toiminto)
	await _frames(2)
	Input.action_release(toiminto)
	await _frames(2)


## Ruudun keskiaika (ms) n ruudun ajalta.
func _ruutuaika(n := 90) -> float:
	var t := Time.get_ticks_usec()
	await _frames(n)
	return (Time.get_ticks_usec() - t) / 1000.0 / n


## Oikeat näppäimet ja hiiri: osoitin, otto, lasku, palautus, tyhjennys ja lopetus F:llä. Pelin hinta ruutuaikana.
func _syote() -> void:
	_reppu()
	await _frames(60)
	var ennen: float = await _ruutuaika()
	await main._start_klaffipoyta()
	var g: Node3D = main._klaffi_game
	_ok(g != null, "syöte: pöytä aukesi")
	if g == null:
		return
	while g.kiireinen():
		await get_tree().process_frame
	print("KL ruutuaika pihalla %.1f ms, pelissä %.1f ms" % [ennen, await _ruutuaika()])
	g.valitse("pino", "opiaatti")
	await _paina("interact")
	await _lepoon(g)
	_ok(g._held == "opiaatti", "E otti pinosta (%s)" % g._held)
	var p0: Vector3 = g._kohde.p
	await _paina("left")
	_ok((g._kohde.p as Vector3).x < p0.x - 0.02, "A siirsi osoittimen vasemmalle (%s %s)" % [g._kohde.laji, g._kohde.i])
	await _paina("right")
	_ok((g._kohde.p as Vector3).is_equal_approx(p0), "D palautti osoittimen")
	await _paina("bell")
	await _lepoon(g)
	_ok(g._held == "" and g._avail("opiaatti") == 2, "Q palautti pinoon")
	g.valitse("ruutu", 4)
	var hiiri := InputEventMouseMotion.new()
	hiiri.relative = Vector2(90, 0)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		for i in 6:
			Input.parse_input_event(hiiri.duplicate())
			await _frames(2)
		_ok(str(g._kohde.laji) == "pino", "hiiri siirsi osoittimen pinoille (%s %s)" % [g._kohde.laji, g._kohde.i])
	else:
		print("KL hiiri ei ole kaapattu (ikkunalla ei ole kohdistusta): hiiri kokeillaan suoraan")
		g._mouse_moved(Vector2(0.5, 0.0))
		_ok(str(g._kohde.laji) == "pino", "hiiren liike siirsi osoittimen pinoille (%s %s)" % [g._kohde.laji, g._kohde.i])
	for q: Array in [["pino", "perv"], ["ruutu", 0], ["pino", "opiaatti"], ["ruutu", 8]]:
		g.valitse(q[0], q[1])
		await _paina("interact")
		await _lepoon(g)
	_ok(g._cells[0] == "perv" and g._cells[8] == "opiaatti", "tavarat ruudukossa %s" % [g._cells])
	await _paina("bell")
	await _lepoon(g)
	_ok(g._cells.count("") == 9, "Q tyhjensi ruudukon")
	await load("res://tools/testit/pida.gd").f(get_tree())
	var n := 0
	while main._klaffi_game != null and n < 600:
		await get_tree().process_frame
		n += 1
	_ok(main._klaffi_game == null, "F taittoi pöydän")
	await _vapaa("syöte", "ulkona")


func _lepoon(g: Node3D) -> void:
	for i in 900:
		if not g.kiireinen():
			return
		await get_tree().process_frame
	_ok(false, "käsi jäi työhön")


## Joka puolelta suljettu paikka: viesti, eikä mikään jää lukkoon.
func _ahdas() -> void:
	var w: Node3D = main._kamera_hahmo()
	var hakki := StaticBody3D.new()
	main.add_child(hakki)
	hakki.global_position = w.global_position
	for i in 8:
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.6, 2.4, 0.1)
		c.shape = bx
		hakki.add_child(c)
		c.transform = Transform3D(Basis(Vector3.UP, i * TAU / 8.0), Basis(Vector3.UP, i * TAU / 8.0) * Vector3(0, 1.2, -0.62))
	for i in 4:
		await get_tree().physics_frame
	await main._start_klaffipoyta()
	_ok(main._klaffi_game == null, "ahtaassa pöytä ei aukea")
	_ok(str(main._msg.text).contains("klaffipöydälle"), "ahtaassa tulee viesti (%s)" % main._msg.text)
	hakki.queue_free()
	await _vapaa("ahdas", "ulkona")


## Koko peli yhtenä otoksena Zabukin edessä (aja.sh --video scene klaffipoyta --osa=video): poiminta seinältä, väärä muoto, kaksi taikaa.
func _video() -> void:
	main._start_mopo()
	main.klaffipoyta = false
	main._klaffi_sync()
	var v: Node3D = main.mopo_trip.vaala
	var prop: Node3D = v.klaffi_prop
	var ovi: Dictionary = v.doors.filter(func(d: Dictionary) -> bool: return d.id == "klaffipoyta")[0]
	main.mopo_trip.mopo.position = ovi.pos + (ovi.out as Vector3) * 5.0 + Vector3(0, 0.6, 0)
	main.mopo_trip.mopo.speed = 0.0
	main._testi_hud = false
	main._hud.visible = false
	var kam := Camera3D.new()
	main.add_child(kam)
	kam.fov = 48.0
	kam.current = true
	var a: Vector3 = prop.global_position + ovi.out * 5.0 + Vector3(0, 1.7, 0)
	var b: Vector3 = prop.global_position + ovi.out * 1.7 + Vector3(0, 0.95, 0)
	for i in 75:
		kam.look_at_from_position(a.lerp(b, smoothstep(0.0, 1.0, i / 70.0)), prop.global_position + Vector3(0, 0.35, 0))
		await get_tree().process_frame
	kam.queue_free()
	_reppu()
	await main._start_klaffipoyta()
	var g: Node3D = main._klaffi_game
	if g == null:
		_ok(false, "video: ei paikkaa")
		return
	g.bot = true
	g.askel = 1.0 / 30.0
	await _lepoon(g)
	await _frames(25)
	for q: Array in [["pino", "opiaatti"], ["ruutu", 1], ["pino", "panadol"], ["ruutu", 4], ["huivi", 0], ["ruutu", 4], ["pino", "panadol"], ["pino", "burana"], ["ruutu", 4], ["huivi", 0],
			["pino", "perv"], ["ruutu", 0], ["pino", "sokeri"], ["ruutu", 4], ["huivi", 0], ["vihko", 0]]:
		g.valitse(q[0], q[1])
		await _frames(11)
		g._action()
		await _frames(2)
		await _lepoon(g)
		await _frames(50 if q[0] in ["huivi", "vihko"] else 3)
	g._quit()
	while main._klaffi_game != null:
		await get_tree().process_frame
	await _frames(25)
