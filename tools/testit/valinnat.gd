extends Node
## Valintaruutujen ulkoasu ja nuolinäppäimet ilman koko peliä (scripts/valinta_tyyli.gd): esinevalikko (pitkä lista vierii),
## päävalikon napit ja keskustelun kaksi palstaa. Ajo: aja.sh tscn tools/testit/valinnat.tscn

const ItemMenu := preload("res://scripts/item_menu.gd")
const Menu := preload("res://scripts/menu.gd")
const DialogueBox := preload("res://scripts/dialogue_box.gd")

var out := "user://valinnat"
var vikoja := 0


func _ok(on: bool, t: String) -> void:
	print(("VALINNAT OK " if on else "TESTI VIKA ") + t)
	if not on:
		vikoja += 1


func _nappi(k: Key) -> void:
	for alas in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = alas
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame


func _klikkaa(kohta: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = kohta
	m.global_position = kohta
	get_viewport().push_input(m)
	for i in 3:
		await get_tree().process_frame
	for alas in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = alas
		e.position = kohta
		e.global_position = kohta
		get_viewport().push_input(e)
		for i in 3:
			await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("va_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = Color(0.35, 0.45, 0.35)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Esinevalikko: 14 riviä, yhdestoista nuolilla ja Enterillä (numeroilla siihen ei olisi päässyt).
	var im := ItemMenu.new()
	add_child(im)
	var saatu := []
	im.chosen.connect(func(id: String) -> void: saatu.append(id))
	var rivit := []
	for i in 14:
		rivit.append(["r%d" % i, "Kappale %s – Humppaveikot" % "ABCDEFGHIJKLMN"[i]])
	await get_tree().process_frame
	im.open(rivit, "Toivo bändiltä", "toivoo")
	await _kuva("lista_alku")
	for i in 10:
		await _nappi(KEY_DOWN)
	await _kuva("lista_vieritys")
	await _nappi(KEY_1)
	_ok(saatu.is_empty() and im.is_open(), "numeronäppäin ei valitse")
	await _nappi(KEY_ENTER)
	_ok(saatu == ["r10"], "nuolet ja Enter valitsevat rivin 11 (%s)" % [saatu])
	# Hiiri: osoitin korostaa rivin ja vasen nappi valitsee sen, tyhjään klikkaus ei valitse mitään (ykkös- ja kakkoshätä).
	saatu.clear()
	CamCtl.indoors = true  # kohdistin vapaana kuten huussissa ja sisällä
	im.open([["ykkonen", "Ykkönen"], ["kakkonen", "Kakkonen"], ["ei", "Ei sittenkään"]], "Huussi", "valitsee")
	for i in 4:
		await get_tree().process_frame
	_ok(Input.mouse_mode != Input.MOUSE_MODE_CAPTURED, "kohdistin on vapaana")
	await _klikkaa(Vector2(6, 6))
	_ok(saatu.is_empty() and im.is_open(), "klikkaus listan ohi ei valitse")
	await _klikkaa((im._rivit[1] as Control).get_global_rect().get_center())
	_ok(saatu == ["kakkonen"] and not im.is_open(), "klikkaus toiselle riville valitsee sen (%s)" % [saatu])
	im.queue_free()
	# Keskustelu kahdessa palstassa: oikea nuoli siirtää viereiseen palstaan, ja 15. rivi on valittavissa.
	var box := DialogueBox.new()
	add_child(box)
	var o := []
	for i in 16:
		o.append({"id": "o%d" % i, "text": "Vaihtoehto %s" % "ABCDEFGHIJKLMNOP"[i]})
	var puhe := []
	box.chosen.connect(func(id: String) -> void: puhe.append(id))
	box.open("Santtu", Color(1.0, 0.8, 0.4), "Mitäs nyt tehtäis?", o)
	await _nappi(KEY_RIGHT)
	_ok(box._sel == 8, "oikea nuoli: rivi 9 (%d)" % box._sel)
	for i in 6:
		await _nappi(KEY_DOWN)
	await _kuva("puhe")
	await _nappi(KEY_ENTER)
	_ok(puhe == ["o14"], "rivi 15 nuolilla (%s)" % [puhe])
	puhe.clear()
	await _klikkaa((box._rows[3] as Control).get_global_rect().get_center())
	_ok(puhe == ["o3"], "klikkaus keskustelun riville 4 (%s)" % [puhe])
	box.close()
	box.queue_free()
	# Päävalikon napit.
	var menu := Menu.new()
	add_child(menu)
	menu.visible = true
	menu._mode = "sub_pause"
	menu._clear()
	menu._title("NORMIPÄIVÄ", "V A A L A S S A")
	var napit := []
	for t: String in ["Jatka peliä", "Uusi peli", "Lataa peli", "Asetukset", "Tekijät", "Lopeta"]:
		menu._button(t, func() -> void: napit.append(t))
	for i in 3:
		await get_tree().process_frame
	await _nappi(KEY_DOWN)
	await _nappi(KEY_DOWN)
	await _kuva("valikko")
	await _nappi(KEY_ENTER)
	_ok(napit == ["Lataa peli"], "valikko: kaksi alas ja Enter kerran (%s)" % [napit])
	await _nappi(KEY_UP)
	await _nappi(KEY_E)
	_ok(napit == ["Lataa peli", "Uusi peli"], "valikko: ylös ja E (%s)" % [napit])
	menu._settings("sub_pause")
	await _kuva("asetukset")
	menu.queue_free()
	await get_tree().process_frame
	# Karaoken kappalevalikko.
	var kg: CanvasLayer = preload("res://scripts/karaoke_game.gd").new()
	kg.menu_titles = kg.menu_for("Mopolla Vaalaan")
	add_child(kg)
	await _nappi(KEY_DOWN)
	await _kuva("karaoke")
	_ok(kg._menu_i == mini(1, kg.menu_titles.size() - 1), "karaoke: nuoli alas")
	kg.queue_free()
	print("VALINNAT valmis, vikoja %d" % vikoja)
	get_tree().quit(1 if vikoja > 0 else 0)
