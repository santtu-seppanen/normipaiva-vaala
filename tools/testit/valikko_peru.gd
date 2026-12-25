extends Node
## Esinevalikon (item_menu.gd) peruutus Q:lla: hahmon ohjaus ja sisätila vapautuvat joka valikossa. Ajo: aja.sh scene
## valikko_peru. Ensin kumisaappaat oikeasti mökissä (E matolla, Q, kävely), sitten jokainen valikkotila: tilat luetaan
## main.gd:n lähdekoodista (_menu_mode = "..."), joten uusi valikko tulee mukaan itsestään. Rivit VP.

const ULKONA := ["juna", "bussi"]  # laiturilla ohjataan ulkokävelijää (walker_out)

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("VP OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


## Oikea näppäinpainallus (näppäinasetuksen fyysinen näppäin), ei suora signaali.
func _nappi(toiminto: String, ruutuja := 2) -> void:
	for ev: InputEvent in InputMap.action_get_events(toiminto):
		if ev is InputEventKey:
			for alas in [true, false]:
				var k: InputEventKey = ev.duplicate()
				k.pressed = alas
				Input.parse_input_event(k)
				for i in ruutuja:
					await get_tree().process_frame
			return
	_ok(false, "toiminnolla %s ei ole näppäintä" % toiminto)


func _vapaa(nimi: String, w: CharacterBody3D, sisalla: bool) -> void:
	_ok(not main._item_menu.is_open(), "%s: valikko sulkeutuu Q:lla" % nimi)
	_ok(w.controls_enabled, "%s: hahmoa voi ohjata Q:n jälkeen" % nimi)
	_ok(not sisalla or not main.mokki_int.busy, "%s: sisätila vapautuu Q:n jälkeen" % nimi)
	_ok(main._menu_mode == "give", "%s: valikkotila nollautuu (%s)" % [nimi, main._menu_mode])


func run() -> void:
	main.walker_out.global_position = main.mokki.porch_pos(0.4)
	for i in 10:
		await get_tree().physics_frame
	await _nappi("interact")
	for i in 200:
		if main.state == "in_mokki" and main._active_walker().controls_enabled:
			break
		await get_tree().process_frame
	_ok(main.state == "in_mokki", "mökin sisällä (%s)" % main.state)
	var w: CharacterBody3D = main.mokki_int.walker
	w.position = main.mokki_int.SPOTS["saappaat"][0]
	for i in 6:
		await get_tree().process_frame
	await _nappi("interact")
	_ok(main._item_menu.is_open() and main._menu_mode == "saappaat", "kumisaappaiden valikko aukeaa E:llä")
	await _nappi("bell")
	_vapaa("saappaat matolla", w, true)
	# Kävely: joku neljästä suunnasta on vapaa.
	var matka := 0.0
	for suunta in ["back", "forward", "left", "right"]:
		var p0 := w.global_position
		Input.action_press(suunta)
		for i in 20:
			await get_tree().physics_frame
		Input.action_release(suunta)
		matka = maxf(matka, Vector2(w.global_position.x - p0.x, w.global_position.z - p0.z).length())
	_ok(matka > 0.3, "hahmo kävelee valikon jälkeen (%.2f m)" % matka)

	var re := RegEx.create_from_string("_menu_mode = \"(\\w+)\"")
	var tilat := {}
	for m in re.search_all(FileAccess.get_file_as_string("res://scripts/main.gd")):
		tilat[m.get_string(1)] = true
	tilat.erase("give")
	_ok(tilat.size() >= 10, "valikkotilat koodista: %s" % [tilat.keys()])
	main._wc_where = "mokki"
	main._juna_menu_kohde = "kajaani"
	main._bussi_menu_kohde = "kajaani"
	for t: String in tilat:
		var ulko: bool = t in ULKONA
		var h: CharacterBody3D = main.walker_out if ulko else w
		main._interior_busy(not ulko)
		h.controls_enabled = false
		main._menu_mode = t
		main._item_menu.open([["ei", "Ei nyt"], ["ei2", "Toinen"]], "Testi: " + t)
		for i in 3:
			await get_tree().process_frame
		await _nappi("bell")
		_vapaa(t, h, not ulko)
	print("VP valmis, vikoja %d" % vikoja)
