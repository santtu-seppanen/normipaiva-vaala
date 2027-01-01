extends Node
## Esinevalikon (item_menu.gd) rivi valitaan hiiren vasemmalla. Ajo: aja.sh scene valikko_hiiri. Vessakysymys oikeilla paikoilla:
## mökin pönttö (sisällä kohdistin on vapaana, klikkaus osuu riviin) ja huussi (ulkona hiiri on lukittu peliin, klikkaus valitsee
## korostetun rivin). Lisäksi huussi kohdistin vapaana: selain ei aina saa lukita hiirtä (V-926). Rivit VH.

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VH OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _nappain(toiminto: String) -> void:
	for ev: InputEvent in InputMap.action_get_events(toiminto):
		if ev is InputEventKey:
			for alas in [true, false]:
				var k: InputEventKey = ev.duplicate()
				k.pressed = alas
				Input.parse_input_event(k)
				await _ruutuja(2)
			return


## Oikea klikkaus ruudun pisteeseen: ensin liike (korostus), sitten painallus ja vapautus.
func _klikkaa(p: Vector2) -> void:
	var r: Vector2 = get_viewport().get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.position = r
	m.global_position = r
	m.relative = Vector2(1, 0)
	Input.parse_input_event(m)
	await _ruutuja(3)
	for alas in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if alas else 0
		e.position = r
		e.global_position = r
		e.pressed = alas
		Input.parse_input_event(e)
		await _ruutuja(3)


func _rivi(i: int) -> Vector2:
	var l: Label = main._item_menu._list.get_child(i)
	return l.get_global_transform_with_canvas() * (l.size / 2.0)


func _kysymys(nimi: String, lukittu: bool, rivi: int, tila: String) -> void:
	await _nappain("interact")
	_ok(main._item_menu.is_open() and main._menu_mode == "wc", "%s: kysymys aukeaa E:llä" % nimi)
	CamCtl.free_mouse = not lukittu and not CamCtl.indoors  # ulkona cam_ctl.gd lukitsisi hiiren heti uudelleen
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if lukittu else Input.MOUSE_MODE_VISIBLE
	await _ruutuja(3)
	print("VH %s: hiiri lukittu %s, sisällä %s" % [nimi, Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, CamCtl.indoors])
	_ok(main._item_menu.is_visible_in_tree(), "%s: valikko on ruudulla" % nimi)
	await _klikkaa(_rivi(rivi))
	CamCtl.free_mouse = false
	_ok(not main._item_menu.is_open(), "%s: klikkaus sulkee kysymyksen" % nimi)
	var g: Variant = main._wc_game
	_ok(is_instance_valid(g) and g.mode == tila, "%s: klikkaus valitsee rivin %s (%s)" % [nimi, tila, g.mode if is_instance_valid(g) else "peli ei alkanut"])
	_ok(not Input.is_action_pressed("interact"), "%s: toimintonappi ei jää pohjaan" % nimi)
	if not is_instance_valid(g):
		await _nappain("bell")
		return
	await _ruutuja(5)
	await load("res://tools/testit/pida.gd").f(get_tree())  # kesken: F pohjassa lopettaa pelin
	for i in 1200:
		if not is_instance_valid(g):
			break
		await get_tree().process_frame
	_ok(not is_instance_valid(g), "%s: peli päättyi" % nimi)
	await _ruutuja(10)


func run() -> void:
	main._testi_hud = true
	main._hud.visible = true  # --nohud piilottaisi käyttöliittymän, ja piilossa valikon rivejä ei asetella
	main.mokki.ensure_built()  # testiajossa pihan rakennukset (huussi) puuttuvat ilman tätä
	main._item_menu.chosen.connect(func(id: String) -> void: print("VH valittu ", id))
	main.walker_out.global_position = main.mokki.porch_pos(0.9)
	for i in 10:
		await get_tree().physics_frame
	main._enter_mokki()
	main.mokki_int.walker.position = main.mokki_int.SPOTS.wc[0]
	await _ruutuja(10)
	await _kysymys("pönttö, kohdistin vapaana", false, 1, "kakkonen")
	main.mokki_int.walker.position = main.mokki_int.SPOTS.wc[0]
	await _ruutuja(10)
	await _kysymys("pönttö toisen kerran", false, 0, "ykkonen")
	main._on_mokki_exited()
	for k in [[true, 0, "ykkonen", "huussi, hiiri lukittu"], [false, 1, "kakkonen", "huussi, kohdistin vapaana"]]:
		main.walker_out.global_position = main.mokki.to_global(main.Mokki.HUUSSI_LOCAL + Vector3(0, 0.3, 1.3))
		for i in 10:
			await get_tree().physics_frame
		await _ruutuja(5)
		await _kysymys(k[3], k[0], k[1], k[2])
	print("VH valmis, vikoja %d" % vikoja)
