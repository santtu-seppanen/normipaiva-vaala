extends Node
## Viestit ja mittarit kuuluvat siihen paikkaan, jossa pelaaja on (V-753), ja mökin pienet viat (V-763). Ajo: aja.sh scene paikkaviestit

const Beast := preload("res://scripts/beast.gd")
const Mokki := preload("res://scripts/mokki.gd")
const MmRadio := preload("res://scripts/mm_radio_game.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PAIKKA OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 600:
		await get_tree().process_frame
		n += 1
	main.clock_min = 12.0 * 60.0
	main.mokki.ensure_built()
	_pihalle()
	await _fys(60)
	_ok(main._at_mokki() and main.walker_out.is_on_floor(), "alku mökin pihassa")
	await _alku()
	await _pedot()
	await _savustin()
	_santun_kala()
	await _mm()
	await _vaala()
	await _kajaani()
	print("PAIKKA valmis, vikoja %d" % vikoja)


func _pihalle() -> void:
	main._place_on_foot(main.mokki.gpos(Mokki.RIDE_LOCAL + Vector3(0, 0.1, 2.2)))


## Paikalle siirretty hahmo laskeutuu 0,3 m ilman hyppyasentoa.
func _alku() -> void:
	main._place_on_foot(main.walker_out.global_position + Vector3(0, 0.3, 0))
	var hyppy := false
	for i in 40:
		await get_tree().physics_frame
		if String(main.walker_out._body.anim.current_animation).contains("Jump"):
			hyppy = true
	_ok(not hyppy, "0,3 m laskeutuminen ilman hyppyasentoa")


func _pedot() -> void:
	var w: CharacterBody3D = main.walker_out
	for laji: String in ["karhu", "susi"]:
		_pihalle()
		await _fys(20)
		var b := Beast.new()
		b.kind = laji
		b.target = w
		main.add_child(b)
		b.place(w.global_position + Vector3(0, 0, 30))
		var ajat := {"v": -1.0, "h": -1.0, "etaisyys": 0.0}
		var t := {"t": 0.0}
		b.warned.connect(func() -> void:
			ajat.v = t.t
			ajat.etaisyys = b.global_position.distance_to(w.global_position))
		b.attacked.connect(func(_d: Vector3) -> void: ajat.h = t.t)
		w.set_physics_process(false)
		for i in 1500:
			w.speed = 6.0  # juoksee petoa kohti pysähtymättä
			w.global_position += Vector3(0, 0, 6.0 / 60.0) if ajat.v < 0.0 else Vector3.ZERO
			await get_tree().physics_frame
			t.t += 1.0 / Engine.physics_ticks_per_second
			if ajat.h >= 0.0 or not is_instance_valid(b):
				break
		print("PAIKKA %s: varoitus %.1f s (%.1f m), hyökkäys %.1f s" % [laji, ajat.v, ajat.etaisyys, ajat.h])
		_ok(ajat.v >= 0.0 and ajat.h - ajat.v > 2.8, "%s: varoituksesta hyökkäykseen yli 2,8 s juostessakin" % laji)
		if is_instance_valid(b):
			b.queue_free()
		w.speed = 0.0
		w.set_physics_process(true)
	# Ajoneuvoon nousseelle peto ei varoita.
	var c := Beast.new()
	c.kind = "karhu"
	c.target = w
	main.add_child(c)
	c.place(w.global_position + Vector3(0, 0, 25))
	var varoitti := {"on": false}
	c.warned.connect(func() -> void: varoitti.on = true)
	w.visible = false
	await _fys(400)
	_ok(not varoitti.on, "karhu ei varoita, kun kävelijä on ajoneuvossa")
	w.visible = true
	if is_instance_valid(c):
		c.queue_free()


func _savustin() -> void:
	var kori: Dictionary = main.bucket.duplicate()
	main.bucket = {"kantarelli": 2}
	main.saalis = [{"type": "riista", "nom": "teeri"}]
	main.smoker_load = []
	main._smoker_logic(false)
	_ok(main._hint.text.contains("Laita savustimeen"), "riista savustimeen, vaikka korissa on sieniä: '%s'" % main._hint.text)
	main.saalis = []
	main._smoker_logic(false)
	_ok(not main._hint.text.contains("Laita savustimeen"), "ilman saalista sienet: '%s'" % main._hint.text)
	main.bucket = kori


func _santun_kala() -> void:
	var t = main.quests.tarina
	t.aseta_lippu("ilta_esitelty")
	main.clock_min = 21.0 * 60.0
	main.mokki.santtu.visible = true
	main._place_on_foot(main.mokki.porch_pos(0.9))
	main.arki.oma_kala = 0
	main._msg_queue.clear()
	main._show_message("", 0.0)
	var ehto: bool = main.arki.kuisti_ehto()
	main.arki.syoty("kala")
	_ok(ehto and String(main._msg.text).contains("omaa"), "Santun kala: syy kerrotaan (ehto %s, '%s')" % [ehto, main._msg.text])
	_ok(not t.lippu("ilta_kuisti"), "Santun kala ei käynnistä iltaa")
	main.clock_min = 12.0 * 60.0


func _mm() -> void:
	var g := MmRadio.new()
	g.bot = false
	main.add_child(g)
	var tulos := {"quit": null}
	g.finished.connect(func(r: Dictionary) -> void: tulos.quit = r.quit)
	await get_tree().process_frame
	g._t = g.time_of(60.0) + 0.5  # ottelun loppu
	for i in 30:
		await get_tree().process_frame
		if g._phase == "loppu":
			break
	_ok(g._phase == "loppu", "MM-ottelu loppuvaiheessa (%s)" % g._phase)
	Input.action_press("mount")
	for i in 4:
		await get_tree().process_frame
	Input.action_release("mount")
	_ok(tulos.quit == false, "lopetus ottelun jälkeen ei ole kesken lähtö (%s)" % str(tulos.quit))
	main._hud.visible = true


## Vaalan asemalla matka Siitariin on satoja metrejä, ei kilometrejä, ja HUD vaihtuu heti jalan kuljettaessa.
func _vaala() -> void:
	main._ensure_mopo_trip()
	main._start_mopo(false)
	var mt = main.mopo_trip
	mt.vaala_viimeistele()
	var v = mt.vaala
	mt.mopo.position = v.station_board
	mt.set_world("vaala")
	mt.target = "siitari"
	await _fys(30)
	var maali: Vector3 = mt.to_local(mt.target_global())
	var linnuntie: float = Vector2(maali.x - v.station_board.x, maali.z - v.station_board.z).length()
	print("PAIKKA asema: Siitari linnuntietä %.0f m, mittari %.0f m, '%s'" % [linnuntie, mt.real_left(), mt.status.replace("\n", " | ")])
	_ok(mt.real_left() < linnuntie * 2.0 + 250.0, "matka asemalta Siitariin oikein")
	mt.status = "Mopo 11 km/h\nKeskimmäisentie · Siitari 300 m"
	mt.set_on_foot(main.walker_out)
	_ok(mt.status.begins_with("Jalan"), "HUD jalan heti mopolta noustua: '%s'" % mt.status.replace("\n", " | "))
	mt.set_on_foot(null)


func _kajaani() -> void:
	main._ensure_kajaani()
	main._place_on_foot(main.mokki.porch_pos(0.9))
	main._enter_kajaani()
	await _fys(20)
	var y0: float = main.walker_out.global_position.y
	_ok(not main._at_mokki(), "Kajaanissa ei olla mökillä (tila %s)" % main.state)
	_ok(not str(main.inventory_info()).to_lower().contains("mökillä"), "repun tiedot eivät sano mökillä")
	main._msg_queue.clear()
	main.clock_min = 21.0 * 60.0 + 59.5
	var sanky := false
	for i in 240:
		await get_tree().process_frame
		for m in main._msg_queue:
			sanky = sanky or str(m).contains("Kerrossänky")
		sanky = sanky or String(main._msg.text).contains("Kerrossänky")
	_ok(main.clock_min >= 22.0 * 60.0 and not sanky, "klo 22 ei puhuta mökin kerrossängystä")
	_ok(absf(main.walker_out.global_position.y - y0) < 0.5, "mökin kävelijä ei putoa Kajaanin aikana")
	for r in main.rikos:
		if "SAVU" in r:
			_ok(r.aamu(false) == "", "laavun savu ei näy Kajaanin aamussa")
	var katu: String = main.kajaani.street_name(main.kajaani.walker.global_position)
	main._pass_out_kajaani(true)
	for i in 120:
		await get_tree().process_frame
	var kaikki := str(main._msg_queue) + String(main._msg.text) + str(main._morning_info) + _tekstit(main)
	_ok(not kaikki.contains("Kauppakadun penkille") or katu == "Kauppakatu", "sammumisen teksti ei väitä Kauppakatua (oltiin '%s')" % katu)
	print("PAIKKA sammuminen kadulla '%s': %s" % [katu, "löytyi" if kaikki.contains("Sammuit kadun varteen") else "tekstiä ei näkynyt"])
	_ok(main.state in main.KAJAANI_STATES, "aamu Kajaanissa (%s)" % main.state)


func _tekstit(juuri: Node) -> String:
	var s := ""
	for l in juuri.find_children("*", "Label", true, false):
		s += l.text + "\n"
	for l in juuri.find_children("*", "RichTextLabel", true, false):
		s += l.text + "\n"
	return s
