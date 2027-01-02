extends CanvasLayer
## Keskusteluikkuna ruudun alareunassa: puhujan nimi kyltissä, hahmon repliikki ja valintalista ruutupaperilla (valinta_tyyli.gd).
## Kaikki hahmon kanssa tehtävät asiat (myynti, kaupat, tehtävät, juttelu) näkyvät rinnakkain; juuri nyt mahdoton
## valinta on harmaana ja syy perässä. Valinta: nuolet, W/S tai rulla + Enter / E / klikkaus, Q tai Esc
## lopettaa. Ei numeroita: ne eivät riitä yli yhdeksään valintaan. Pidemmät puheet (say_lines) etenevät painalluksella rivi kerrallaan, valinnat piilossa sillä aikaa.
## Käyttäjä (main.gd) antaa vaihtoehdot muodossa [{id, text, enabled, reason}] ja kuuntelee chosen- ja closed-signaaleja.

signal chosen(id: String)
signal closed

const Tyyli := preload("res://scripts/valinta_tyyli.gd")
const Ilmeet := preload("res://scripts/ilmeet.gd")

const W := 760.0
const W2 := 1080.0  # ikkunan leveys, kun valinnat ovat kahdessa palstassa
const PAD := 26.0  # lankkukehys ja paperin reunus
const ROW_FS := 22  # valintarivin fontti; pienenee, jos kaikki rivit eivät muuten mahdu ruutuun
const MIN_FS := 12
const PALSTA_MAX := 12  # tätä pidempi valintalista (kauppa-auto, taksi) jaetaan kahteen palstaan
const RIVIVALI := 2.0
const VALI := 6.0

var speaker := ""
var puhuja: Node3D  # hahmo, joka puhuu ikkunan repliikit (main.gd _talk_open): hahmon suu liikkuu (ilmeet.gd)
var avain := ""  # keskusteluavain (main.gd TALKERS): kasvot haetaan sillä, kun hahmoa ei ole annettu (ilmeet.gd PUHUJAT)
var _puhui: Node  # viimeksi puhunut hahmo (ilmeet.gd keskustelija): ikkunan sulkeminen vaientaa sen
var _spoken := ""
var _color := Color.WHITE
var _line := ""
var _info := ""
var _pages: Array = []
var _options: Array = []
var _sel := 0
var _open_frame := -1
var _vaisto := 0.0  # s: ikkuna on hetken poissa toiminnan edestä (vaisty)
var _root: Control
var _panel: Panel
var _name: Label
var _text: Label
var _info_label: Label
var _list: HBoxContainer  # palstat (VBoxContainer), joissa valintarivit
var _rows: Array[Label] = []
var _help: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_panel = Panel.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -W / 2.0
	_panel.offset_right = W / 2.0
	_panel.offset_bottom = -64.0
	_panel.add_theme_stylebox_override("panel", Tyyli.Taulu.new())
	_root.add_child(_panel)
	var box := VBoxContainer.new()
	box.position = Vector2(PAD, PAD - 4.0)
	box.size = Vector2(W - PAD * 2.0, 10)
	box.add_theme_constant_override("separation", int(VALI))
	_panel.add_child(box)
	_name = _mk_label(20, Color.WHITE)
	_name.add_theme_stylebox_override("normal", Tyyli.Kyltti.new())
	_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(_name)
	_text = _mk_label(22, Tyyli.TEKSTI)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(W - PAD * 2.0, 0)
	box.add_child(_text)
	_info_label = _mk_label(18, Tyyli.PUNAKYNA)
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info_label)
	_list = HBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	box.add_child(_list)
	_help = _mk_label(14, Color(0.42, 0.38, 0.33))
	box.add_child(_help)
	box.resized.connect(_fit)
	visible = false
	set_process(false)


func _mk_label(size: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Paneeli kasvaa ylöspäin sisällön mukaan. Jos ikkuna ei mahdu ruutuun, se lasketaan ruudun alareunaan ja valintarivien
## fonttia pienennetään, kunnes kaikki rivit näkyvät. Korkeus lasketaan teksteistä: solmujen omat mitat päivittyvät vasta
## seuraavassa ruudussa, jolloin pitkän vastauksen yläreuna jäi ruudun ulkopuolelle (tools/testit/puheikkuna.gd).
func _fit() -> void:
	var box := _panel.get_child(0) as Control
	var palstat := maxi(1, _list.get_child_count())
	var w := (W2 if palstat > 1 else W) - PAD * 2.0
	_text.custom_minimum_size.x = w
	_info_label.custom_minimum_size.x = w
	var muut := 0.0
	var osia := 0
	for l: Label in [_name, _text, _info_label, _help]:
		if l.visible:
			muut += _korkeus(l, w)
			osia += 1
	muut += VALI * osia  # listan kanssa osia on yksi enemmän, joten välejä on yhtä monta
	var avail := _root.size.y - 16.0 - 16.0 - PAD * 2.0 + 6.0  # 16 px marginaali ylä- ja alareunaan
	var fs := ROW_FS
	if not _rows.is_empty():
		var font := _rows[0].get_theme_font("font")
		var tekstin_l := w / palstat - Tyyli.OSOITIN - 12.0
		var per := ceili(_rows.size() / float(palstat))
		var rivit := func(t: String, koko: int) -> int:  # leveämpi rivi (syy mukana) rivittyy kahdelle, ei kutistu lukukelvottomaksi (V-663)
			return 2 if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x > tekstin_l else 1
		var korkein := func(koko: int) -> float:  # korkeimman palstan korkeus
			var paras := 0.0
			for p in palstat:
				var h := 0.0
				for i in range(p * per, mini((p + 1) * per, _rows.size())):
					h += float(rivit.call(_rows[i].text, koko)) * font.get_height(koko) + RIVIVALI
				paras = maxf(paras, h)
			return paras
		while fs > MIN_FS and muut + float(korkein.call(fs)) > avail:
			fs -= 1
		muut += korkein.call(fs)
		for r in _rows:
			var oma := fs
			while oma > MIN_FS and font.get_multiline_string_size(r.text, HORIZONTAL_ALIGNMENT_LEFT, tekstin_l, oma).y > font.get_height(oma) * 2.2:
				oma -= 1  # kahdellekaan riville mahtumaton
			r.add_theme_font_size_override("font_size", oma)
			r.add_theme_constant_override("line_spacing", 0)
			r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			r.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			r.custom_minimum_size = Vector2(w / palstat, float(rivit.call(r.text, fs)) * font.get_height(fs))
	_panel.offset_left = -w / 2.0 - PAD
	_panel.offset_right = w / 2.0 + PAD
	_panel.offset_bottom = -64.0 if muut <= avail - 48.0 else -16.0
	_panel.offset_top = _panel.offset_bottom - muut - PAD * 2.0 + 6.0
	box.size = Vector2(w, muut)


## Tekstin korkeus rivitettynä leveyteen w.
func _korkeus(l: Label, w: float) -> float:
	var font := l.get_theme_font("font")
	var koko := l.get_theme_font_size("font_size")
	var h := font.get_height(koko)
	var n := 1
	if l.text != "":
		n = maxi(1, roundi(font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, w, koko).y / h))
	return n * h + (n - 1) * l.get_theme_constant("line_spacing") + l.get_theme_stylebox("normal").get_minimum_size().y


func is_open() -> bool:
	return visible


## Avaa keskustelun: puhujan nimi ja väri, aloitusrepliikki ja vaihtoehdot.
func open(who: String, color: Color, line: String, options: Array, info := "") -> void:
	speaker = who
	_color = color
	_line = line
	_info = info
	_pages.clear()
	_options = options
	_sel = _first_enabled()
	_open_frame = Engine.get_process_frames()
	visible = true
	_esiin()
	_refresh()


## Hahmon vastaus ja päivitetyt vaihtoehdot (info = pieni keltainen rivi, esim. "+17 mk").
func reply(line: String, options: Array, info := "") -> void:
	_line = line
	_info = info
	_options = options
	_sel = clampi(_sel, 0, maxi(0, options.size() - 1))
	if options.size() > 0 and not options[_sel].get("enabled", true):
		_sel = _first_enabled()
	_open_frame = Engine.get_process_frames()
	_refresh()


## Ikkuna pois toiminnan edestä sek sekunniksi (marjojen punnitus: ämpäri ja vaaka jäävät muuten ikkunan taakse).
## Repliikki kuuluu heti, ja mikä tahansa painallus tuo ikkunan takaisin (se painallus ei vielä valitse mitään).
func vaisty(sek: float) -> void:
	_vaisto = sek
	_root.visible = false
	set_process(true)


func _esiin() -> void:
	_vaisto = 0.0
	_root.visible = true
	set_process(false)


func _process(delta: float) -> void:
	_vaisto -= delta
	if _vaisto <= 0.0:
		_esiin()


## Pidempi puhe: rivit painallus kerrallaan, lopuksi vaihtoehdot.
func say_lines(lines: Array, options: Array, info := "") -> void:
	_pages = lines.duplicate()
	_line = _pages.pop_front()
	_info = info
	_options = options
	_sel = _first_enabled()
	_open_frame = Engine.get_process_frames()
	_refresh()


func close() -> void:
	if not visible:
		return
	visible = false
	_spoken = ""
	Sfx.stop_speech(_puhui if is_instance_valid(_puhui) else (puhuja if is_instance_valid(puhuja) else null))
	_puhui = null
	closed.emit()


## Repliikki ilman alun nimeä, kun nimi on jo otsikossa ('Emäntä: "Moi."' otsikolla "Gasthausin emäntä" -> 'Moi.', V-642).
## Vain näyttö: puheääni ja kasvot saavat koko rivin (audio.gd speak, ilmeet.gd etuliite). Muun puhujan nimi ja rivi,
## jossa on lainauksen lisäksi kerrontaa, jäävät ennalleen.
static func ilman_nimea(line: String, who: String) -> String:
	var i := line.find(': "')
	if i <= 0 or not line.ends_with('"') or line.count('"') != 2:
		return line
	if not line.substr(0, i).to_lower() in who.to_lower():
		return line
	return line.substr(i + 3, line.length() - i - 4)


func _first_enabled() -> int:
	for i in _options.size():
		if _options[i].get("enabled", true):
			return i
	return 0


func _refresh() -> void:
	if _line != "" and (_line != _spoken or not visible):
		_spoken = _line
		_puhui = Ilmeet.keskustelija(avain, puhuja if is_instance_valid(puhuja) else null, _line)
		Sfx.speak("muu", _line, _puhui)
	_name.text = speaker.to_upper()
	_name.add_theme_color_override("font_color", _color)
	# Rivi, jossa on jo omat lainausmerkit (useampi puhuja tai kerrontaa: 'Jussi: "Moi."'), näytetään sellaisenaan.
	var rivi := ilman_nimea(_line, speaker)
	_text.text = ("“%s”" % rivi if not '"' in rivi else rivi) if rivi != "" else ""
	_info_label.text = _info
	_info_label.visible = _info != ""
	for c in _list.get_children():
		_list.remove_child(c)  # heti pois, ettei _fit mittaa vanhoja rivejä
		c.queue_free()
	_rows.clear()
	var paging := not _pages.is_empty()
	if paging:
		_help.text = "%s jatkaa   ·   %s lopettaa" % [Syote.roolin_nimi("paa"), Syote.roolin_nimi("takaisin")] if Syote.ohjain else \
			"Klikkaus, %s tai Enter jatkaa   ·   %s tai %s lopettaa" % [Settings.action_key("interact"), Settings.action_key("bell"),
			Settings.action_key("pause")]
	else:
		var palstat := 2 if _options.size() > PALSTA_MAX else 1
		for i in palstat:
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", int(RIVIVALI))
			_list.add_child(v)
		for i in _options.size():
			var o: Dictionary = _options[i]
			var en: bool = o.get("enabled", true)
			var row := Label.new()
			var txt: String = o.text + ("  (%s)" % o.reason if not en and o.get("reason", "") != "" else "")
			row.text = txt
			row.add_theme_stylebox_override("normal", Tyyli.Rivi.new(i == _sel))
			row.add_theme_font_override("font", Tyyli.kasiala())
			row.add_theme_font_size_override("font_size", ROW_FS)
			row.add_theme_color_override("font_color", Tyyli.MUSTE if en else Tyyli.HIMMEA)
			row.mouse_filter = Control.MOUSE_FILTER_STOP
			row.gui_input.connect(_row_input.bind(i))
			row.mouse_entered.connect(func() -> void:
				if i != _sel:
					_sel = i
					Sfx.nappi("liike")
					_refresh())
			_list.get_child(i / ceili(_options.size() / float(palstat))).add_child(row)
			_rows.append(row)
		_help.text = Tyyli.ohje("valitsee", "lopettaa", _options.size())
	_fit.call_deferred()


func _row_input(ev: InputEvent, i: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_sel = i
		_choose()


func _choose() -> void:
	if not _pages.is_empty():
		Sfx.nappi("liike")
		_line = _pages.pop_front()
		_refresh()
		return
	if _options.is_empty():
		close()
		return
	var o: Dictionary = _options[_sel]
	if not o.get("enabled", true):
		Sfx.nappi("liike")
		_info = o.get("reason", "Ei onnistu nyt.")
		_refresh()
		return
	Sfx.nappi("puhe")
	chosen.emit(o.id)


func _input(event: InputEvent) -> void:
	if not visible or Engine.get_process_frames() == _open_frame:
		return
	if _vaisto > 0.0:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()
			_esiin()
		return
	if Tyyli.suunta(event) != 0:  # myös pohjassa pidettynä: pitkä lista
		get_viewport().set_input_as_handled()
		if _pages.is_empty():
			_move(Tyyli.suunta(event))
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode
		if (k in [KEY_LEFT, KEY_RIGHT] or event.is_action("left") or event.is_action("right")) and _pages.is_empty() and _list.get_child_count() > 1:  # palstasta toiseen
			var puolet := ceili(_options.size() / 2.0)
			var uusi := mini(_sel + puolet, _options.size() - 1) if k == KEY_RIGHT or event.is_action("right") else _sel - puolet
			if uusi >= 0 and (uusi >= puolet) != (_sel >= puolet):
				_move(uusi - _sel)
			get_viewport().set_input_as_handled()
			return
		if event.is_action("pause") or event.is_action("bell"):
			get_viewport().set_input_as_handled()
			close()
		elif Tyyli.hyvaksy(event) or (event.is_action("jump") and not _pages.is_empty()):
			get_viewport().set_input_as_handled()
			_choose()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and _pages.is_empty():
			_move(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and _pages.is_empty():
			_move(1)
		elif event.button_index == MOUSE_BUTTON_LEFT and not _pages.is_empty():
			_choose()


func _move(d: int) -> void:
	if _options.is_empty():
		return
	_sel = (_sel + d + _options.size()) % _options.size()
	Sfx.nappi("liike")
	get_viewport().set_input_as_handled()
	_refresh()
