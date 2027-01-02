extends PanelContainer
## Esinevalikko (#29) ja muut lyhyet listat (lavan toiveet): lankkutaulu ja ruutupaperi (valinta_tyyli.gd). Nuolet, W/S tai
## rulla selaa, Enter, E tai klikkaus valitsee, Q peruuttaa. Rivejä ei numeroida; pitkä lista vierii valinnan mukana.
## Hiiri: kun kohdistin on vapaana (sisätilat, kosketus, selain ilman lukitusta), rivi korostuu osoittamalla ja klikkaus
## valitsee sen (_input). Kun hiiri on lukittu peliin, vasen nappi on toimintonappi (settings.gd) ja valitsee korostetun.
## open(items, title): items = [[id, nimi], ...]; lopuksi chosen(id) tai cancelled. Kolmas alkio false: rivi näkyy himmeänä,
## mutta sitä ei voi valita (nimi kertoo syyn).

signal chosen(id: String)
signal cancelled

const Tyyli := preload("res://scripts/valinta_tyyli.gd")
const NAKYVIA := 9  # rivejä kerralla

var _items: Array = []
var _sel := 0
var _alku := 0  # ensimmäinen näkyvä rivi
var _rivit: Array[Label] = []  # näkyvät valittavat rivit; _rivit[k] on rivi _alku + k
var _title: Label
var _list: VBoxContainer
var _help: Label
var _open_frame := 0


func _ready() -> void:
	visible = false
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	offset_left = -260
	offset_right = 260
	offset_top = 10  # ruudun keskeltä alaspäin: viestit ja vihjeet jäävät näkyviin
	add_theme_stylebox_override("panel", Tyyli.Taulu.new(true, 24.0))
	var box := VBoxContainer.new()
	add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 20)
	_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	_title.add_theme_stylebox_override("normal", Tyyli.Kyltti.new())
	_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	box.add_child(_list)
	_help = Label.new()
	_help.add_theme_font_size_override("font_size", 14)
	_help.add_theme_color_override("font_color", Color(0.42, 0.38, 0.33))
	box.add_child(_help)


func open(items: Array, title: String, toiminto := "valitsee") -> void:
	_items = items
	_sel = 0
	while _sel < items.size() - 1 and not _onnistuu(_sel):  # valmiiksi ensimmäinen rivi, jonka voi valita
		_sel += 1
	_title.text = title
	var valitse := Settings.nappi("interact")  # lukittu hiiri: vasen on toiminto, vapaa kursori: rivin klikkaus
	_help.text = ("Rulla tai ↑ ↓ selaa   ·   " if items.size() > 1 else "") + "%s tai Enter %s   ·   %s peruu" % [
		valitse if items.size() > 1 else valitse.left(1).to_upper() + valitse.substr(1), toiminto, Settings.action_key("bell")]
	if Syote.ohjain:
		_help.text = Tyyli.ohje(toiminto, "peruu", items.size())
	_open_frame = Engine.get_process_frames()
	visible = true
	_refresh()


func _onnistuu(i: int) -> bool:
	return (_items[i] as Array).size() < 3 or bool(_items[i][2])


func otsikko(t: String) -> void:
	if _title.text != t:
		_title.text = t


func is_open() -> bool:
	return visible


func _refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rivit.clear()
	_alku = clampi(_sel - NAKYVIA / 2, 0, maxi(0, _items.size() - NAKYVIA))
	var loppu := mini(_alku + NAKYVIA, _items.size())
	if _alku > 0:
		_lisaa("…  %d lisää ylempänä" % _alku, false, Tyyli.HIMMEA)
	for i in range(_alku, loppu):
		_rivit.append(_lisaa(_items[i][1], i == _sel, Tyyli.MUSTE if _onnistuu(i) else Tyyli.HIMMEA))
	if loppu < _items.size():
		_lisaa("…  %d lisää alempana" % (_items.size() - loppu), false, Tyyli.HIMMEA)
	_sovita.call_deferred()


## Rivi hiiren kohdalla, -1 = ei riviä.
func _rivi_kohdalla(event: InputEventMouse) -> int:
	for k in _rivit.size():
		if Rect2(Vector2.ZERO, _rivit[k].size).has_point(_rivit[k].make_input_local(event).position):
			return _alku + k
	return -1


## Korostus hiirellä: vain tyyli vaihtuu. Rivejä ei rakenneta uusiksi eikä lista vieri, muuten klikkaus osuisi väärään riviin.
func _korosta(i: int) -> void:
	if i == _sel:
		return
	_sel = i
	Sfx.nappi("liike")
	for k in _rivit.size():
		_rivit[k].add_theme_stylebox_override("normal", Tyyli.Rivi.new(_alku + k == _sel))


## Taulu sisällön kokoiseksi; pitkä lista nousee ylemmäs, ettei alareuna jää ruudun ulkopuolelle.
func _sovita() -> void:
	var koko := get_combined_minimum_size()
	var ruutu := get_viewport_rect().size
	offset_top = minf(10.0, ruutu.y / 2.0 - 28.0 - koko.y)
	offset_bottom = offset_top + koko.y


func _lisaa(t: String, on: bool, vari: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", Tyyli.kasiala())
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", vari)
	l.add_theme_stylebox_override("normal", Tyyli.Rivi.new(on))
	_list.add_child(l)
	return l


func _liiku(d: int) -> void:
	_sel = posmod(_sel + d, _items.size())
	Sfx.nappi("liike")
	_refresh()


func _valitse() -> void:
	if not _onnistuu(_sel):
		Sfx.nappi("liike")
		return
	visible = false
	Sfx.nappi("valinta")
	chosen.emit(_items[_sel][0])


## Rulla, ja nuolet ja Enter silloinkin, kun ne eivät ole näppäinasetuksissa (asetusten näppäimet luetaan _process:ssa).
func _input(event: InputEvent) -> void:
	if not visible or _items.is_empty() or Engine.get_process_frames() == _open_frame:
		return
	if event is InputEventMouse and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		var osuma := _rivi_kohdalla(event)
		var klikkaus: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		if osuma >= 0 and (klikkaus or event is InputEventMouseMotion):
			_korosta(osuma)
		if klikkaus:
			# Klikkaus ei saa jäädä myös toimintonapiksi (settings.gd): sama painallus tekisi kaksi asiaa tai listan ohi osunut valitsisi
			get_viewport().set_input_as_handled()
			if osuma >= 0:
				_valitse()
			return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_liiku(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_liiku(1)
	elif event is InputEventKey and event.pressed:
		if (Tyyli.suunta(event) != 0) and (event.echo or not (event.is_action("forward") or event.is_action("back"))):
			get_viewport().set_input_as_handled()
			_liiku(Tyyli.suunta(event))
		elif Tyyli.hyvaksy(event) and not event.is_action("interact"):
			get_viewport().set_input_as_handled()
			_valitse()


func _process(_delta: float) -> void:
	if not visible or Engine.get_process_frames() == _open_frame:
		return  # avaava E-painallus ei saa heti valita
	if Input.is_action_just_pressed("forward"):
		_liiku(-1)
	elif Input.is_action_just_pressed("back"):
		_liiku(1)
	elif Input.is_action_just_pressed("interact"):
		_valitse()
	elif Input.is_action_just_pressed("bell"):
		visible = false
		cancelled.emit()
