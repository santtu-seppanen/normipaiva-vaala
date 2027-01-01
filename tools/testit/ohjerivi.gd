extends Node
## Ohjerivit: hiiren nappi ensin ja näppäin toisena (nappain.gd, hint_bar.gd, talk_prompt.gd). Ajo: aja.sh scene mokkiohjerivi
## Hiiri näkyy vain silloin, kun sen nappi tekee saman kuin näppäin. Ikkunassa (ilman --headless) myös kuvat ja oikea klikkaus.
## Minipelien rivit tarkistaa lopetus.gd samalla, kun se käynnistää jokaisen pelin.

const HintBar := preload("res://scripts/hint_bar.gd")
const Nappain := preload("res://scripts/nappain.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main: Node
var shot_dir := ""
var vikoja := 0
var ikkuna := DisplayServer.get_name() != "headless"


func _ok(cond: bool, t: String) -> void:
	print(("OR OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


## Rivin osat järjestyksessä: tekstit ja hiiren kuvien nimet.
static func osat(k: Node) -> Array:
	var ulos := []
	for n in k.find_children("*", "Control", true, false):
		if n.is_queued_for_deletion():
			continue
		if n is Label:
			ulos.append((n as Label).text)
		elif n.get_script() == Nappain:
			ulos.append("<%s>" % n.nimi)
	return ulos


func _rivi(k: Control, t: String) -> Array:
	k.set_text(t)
	await _ruudut(3)
	return osat(k._rows)


## Nostaako hiiren oikea nappi pohjassa kiikarin tai etsimen (pelin g._zoom), ja laskeeko päästäminen sen? Vain ikkunassa.
static func oikea_nostaa(n: Node, g: Node) -> bool:
	var tulos := true
	for alas: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_RIGHT
		e.pressed = alas
		e.button_mask = MOUSE_BUTTON_MASK_RIGHT if alas else 0
		e.position = n.get_viewport().get_visible_rect().size / 2.0
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		var t := 0.0
		while t < 4.0 and (g._zoom < 0.9 if alas else g._zoom > 0.1):
			await n.get_tree().process_frame
			t += n.get_process_delta_time()
		print("OR oikea nappi %s: zoom %.2f (%.1f s, hiiri %d)" % ["pohjassa" if alas else "ylhäällä", g._zoom, t, Input.mouse_mode])
		tulos = tulos and t < 4.0
	return tulos


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	if ikkuna and shot_dir != "":
		await Ruutu.kuva(self, shot_dir.path_join("ohjerivi_%s.png" % nimi))


func run() -> void:
	main._testi_hud = true
	main._hud.visible = true
	for i in 600:
		if main.state == "ulkona" and not main.cutscene.busy:
			break
		await get_tree().process_frame
	var k := HintBar.new()
	k.compact = true
	k.centered = true
	add_child(k)
	Settings.values.keys = {}  # edellisen ajon valinnat pois
	Settings.apply()
	await _saannot(k)
	k.queue_free()
	await _maailma()
	await _galleria()
	await _sisalla()
	print("TESTI %s ohjerivi: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])


func _saannot(k: Control) -> void:
	var o := Settings.action_key("journal")  # rivi, jolla ei ole hiiren nappia
	var t := "%s ammu   %s potku" % [Settings.cap("interact"), Settings.cap("journal")]
	_ok(CamCtl.napit_pelissa(), "ulkona hiiren napit toimivat")
	_ok(await _rivi(k, t) == ["<Hiiri vasen>", "/", "E", "ammu", o, "potku"], "hiiri ensin, E toisena %s" % [osat(k._rows)])
	_ok(await _rivi(k, "%s hyppy" % Settings.cap("jump")) == ["<Hiiri oikea>", "/", Settings.action_key("jump"), "hyppy"], "oikea nappi %s" % [osat(k._rows)])
	_ok(Settings.nappi("interact") == "hiiren vasen tai E" and Settings.nappi("journal") == o, "viestissä %s" % Settings.nappi("interact"))
	# Minipeli lukee hiirtä itse tai kursori on vapaana: vain näppäin, ellei peli kerro omaa nappiaan.
	for tila in ["need_mouse", "free_mouse"]:
		CamCtl.set(tila, true)
		await _ruudut(3)
		_ok(osat(k._rows) == [Settings.action_key("jump"), "hyppy"], "%s: rivi vaihtuu itse, vain näppäin %s" % [tila, osat(k._rows)])
		_ok(Settings.nappi("interact") == "E", "%s: viestissä vain E" % tila)
		_ok(await _rivi(k, "%s lyö" % Settings.cap("interact", "Hiiri vasen")) == ["<Hiiri vasen>", "/", "E", "lyö"], "%s: pelin oma klikkaus %s" % [tila, osat(k._rows)])
		k.oma_hiiri = {"interact": "Hiiri vasen", "bell": "Hiiri oikea"}
		_ok(await _rivi(k, "%s lyö   %s vihje" % [Settings.cap("interact"), Settings.cap("bell")]) == ["<Hiiri vasen>", "/", "E", "lyö", "<Hiiri oikea>", "/", "Q", "vihje"],
			"%s: pelin omat napit %s" % [tila, osat(k._rows)])
		k.oma_hiiri = null
		await _rivi(k, "%s hyppy" % Settings.cap("jump"))
		CamCtl.set(tila, false)
		await _ruudut(3)
	k.oma_hiiri = {}
	_ok(await _rivi(k, t) == ["E", "ammu", o, "potku"], "klikkaus tekee muuta: vain näppäin %s" % [osat(k._rows)])
	k.oma_hiiri = null
	_ok(await _rivi(k, "[Hiiri] tai [A/D] tähtää   [Rulla] selaa") == ["<Hiiri>", "tai", "A/D", "tähtää", "<Rulla>", "selaa"], "liike ja rulla %s" % [osat(k._rows)])
	# Omat näppäimet: uusi näppäin näkyy, ja kun hiiren nappi siirretään muualle, kuva lähtee.
	var vanhat: Dictionary = Settings.values.keys.duplicate(true)
	var rivi := -1
	for i in Settings.KEY_ROWS.size():
		if "interact" in Settings.KEY_ROWS[i][0]:
			rivi = i
	Settings.bind_key(rivi, 0, KEY_U)
	_ok(await _rivi(k, "%s ammu" % Settings.cap("interact")) == ["<Hiiri vasen>", "/", "U", "ammu"], "oma näppäin %s" % [osat(k._rows)])
	Settings.bind_key(rivi, 2, 0)
	_ok(await _rivi(k, "%s ammu" % Settings.cap("interact")) == ["U", "ammu"], "ilman hiiren nappia vain näppäin %s" % [osat(k._rows)])
	Settings.bind_key(rivi, 0, Settings.MOUSE_BASE + MOUSE_BUTTON_LEFT)
	_ok(await _rivi(k, "%s ammu" % Settings.cap("interact")) == ["<Hiiri vasen>", "ammu"], "pelkkä hiiri %s" % [osat(k._rows)])
	_ok(await _rivi(k, "%s ammu" % Settings.cap("interact", "Hiiri vasen")) == ["<Hiiri vasen>", "ammu"] and Settings.nappi("interact") == "hiiren vasen",
		"pelkkä hiiri ja pelin oma klikkaus: yksi kuva %s, viestissä %s" % [osat(k._rows), Settings.nappi("interact")])
	Settings.values.keys = vanhat
	Settings.apply()
	Settings.save()
	# Ohjaus ilman hiirtä: napit eivät toimi, kun hiiri ei ole pelissä.
	var ennen := {}
	for a: String in ["mouse_look", "walk_mode", "mouse_drive"]:
		ennen[a] = Settings.get_v(a)
	Settings.values.mouse_look = false
	Settings.values.walk_mode = 0
	Settings.values.mouse_drive = false
	_ok(await _rivi(k, t) == ["E", "ammu", o, "potku"], "hiirikatselu pois: vain E %s" % [osat(k._rows)])
	for a: String in ennen:
		Settings.values[a] = ennen[a]


## Pelimaailma: puhevihje ja ohjerivi mökin pihalla, ja oikea klikkaus tekee E:n asian.
func _maailma() -> void:
	main.mokki.ensure_built()
	await get_tree().create_timer(0.6).timeout
	main._talk_prompt.show_for(null, Settings.action_key("interact"), "Juttele:", "Testi", Color(1.0, 0.8, 0.4), "Kalalupa")
	_ok(osat(main._talk_prompt).slice(0, 3) == ["<Hiiri vasen>", "/", "E"], "puhevihje %s" % [osat(main._talk_prompt)])
	if not ikkuna:
		return
	main.set_process(false)
	var vihje := "%s Nouse mopon selkään   %s Ota puukko" % [Settings.cap("mount"), Settings.cap("interact")]
	for i in 30:
		main._hint.text = vihje
		main._hint_bar.set_text(vihje)
		await get_tree().process_frame
	await _kuva("maailma")
	main._hint.text = ""
	main._hint_bar.set_text("")
	for i in 30:
		main._talk_prompt.show_for(null, Settings.action_key("interact"), "Juttele:", "Testi", Color(1.0, 0.8, 0.4), "Kalalupa")
		await get_tree().process_frame
	main._talk_prompt.set_process(false)  # kuvan ajaksi: vihje himmenee, kun sitä ei pyydetä joka ruudulla
	await _kuva("puhevihje")
	main._talk_prompt.set_process(true)
	main.set_process(true)
	await get_tree().create_timer(0.6).timeout
	_ok(Settings.hiiri_nyt() == CamCtl.napit_pelissa(), "ulkona hiiren lukko ja ohje sopivat yhteen (lukko %s)" % [Input.mouse_mode])
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = get_viewport().get_visible_rect().size / 2.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	_ok(Input.is_action_pressed("interact"), "klikkaus = interact")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	_ok(not Input.is_action_pressed("interact"), "nappi ylös vapauttaa")


## Sisällä kursori on näkyvissä: ohjeen hiiren nappi toimii, kun kursorin alla ei ole käyttöliittymää.
func _sisalla() -> void:
	main._enter_mokki()
	for i in 600:
		if main.state == "in_mokki" and CamCtl.indoors and not main.cutscene.busy:
			break
		await get_tree().process_frame
	for tila: Array in [["vapaa kursori", false], ["hiiri ohjaa sisällä", true]]:
		Settings.values.mouse_steer_indoor = tila[1]
		await _ruudut(20)
		_ok(CamCtl.napit_pelissa(), "sisällä, %s: ohje näyttää hiiren" % tila[0])
		# Mikään näkyvä käyttöliittymän osa ei syö klikkausta (säiliöiden oletus ottaa hiiren).
		var syovat := []
		for c: Control in get_tree().root.find_children("*", "Control", true, false):
			if c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.size.x * c.size.y > 1.0 and c.get_viewport() == get_viewport():
				syovat.append("%s %s" % [c.get_path(), c.get_global_rect()])
		_ok(syovat.is_empty(), "sisällä, %s: käyttöliittymä päästää klikkaukset läpi %s" % [tila[0], syovat])
		if not ikkuna:
			continue
		var koko := get_viewport().get_visible_rect().size
		for p: Vector2 in [Vector2(0.5, 0.5), Vector2(0.25, 0.4), Vector2(0.8, 0.3), Vector2(0.5, 0.8)]:
			Input.warp_mouse(koko * p)
			await _ruudut(3)
			_ok(Settings.hiiri_nyt(), "sisällä, %s: klikkaus toimii kohdassa %s (lukko %d, alla %s)" % [tila[0], p, Input.mouse_mode,
				get_viewport().gui_get_hovered_control()])


## Kaikki kuvat kolmessa koossa yhteen ruutuun.
func _galleria() -> void:
	var tausta := ColorRect.new()
	tausta.color = Color(0.3, 0.38, 0.3)
	tausta.set_anchors_preset(Control.PRESET_FULL_RECT)
	var kl := CanvasLayer.new()
	kl.layer = 90
	add_child(kl)
	kl.add_child(tausta)
	var v := VBoxContainer.new()
	v.position = Vector2(40, 30)
	v.add_theme_constant_override("separation", 26)
	kl.add_child(v)
	for mitat: Array in [[24.0, 14], [32.0, 19], [38.0, 22], [96.0, 54]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 22)
		v.add_child(h)
		for n: String in Nappain.HIIRET:
			h.add_child(Nappain.hiiri(n, mitat[0]))
		h.add_child(Nappain.hatut("E", mitat[0], mitat[1]))
	await _ruudut(4)
	await _kuva("galleria")
	kl.queue_free()
