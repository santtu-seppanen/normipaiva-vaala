extends CanvasLayer
## Karaoke kaikissa paikoissa (Siitari, Pitkä Taneli, tuparit, naisen olohuone): kappalevalikko (menu_titles) ja sen jälkeen
## laulupeli laulu_game.gd, jossa pelaaja ohjaa ääntään sävelviivaa pitkin. Kappale on paikan oma (song: tavut, melodia
## syntetisoidaan) tai oikea äänite ilman laulua (oulujarvibiisit.gd). Tulos 0…1 finished-signaalilla; line-signaali
## päivittää baarin ruudun.

signal finished(score: float)
signal line(text: String)

const W := 1280.0
const H := 720.0
const Biisit := preload("res://scripts/oulujarvibiisit.gd")
const LauluGame := preload("res://scripts/laulu_game.gd")

## Kappale "Mopolla Vaalaan" (oma sävellys): rivit tavuina [tavu, sävel (puolisävelaskelia G3:sta), kesto tavuina]; "-" = sana jatkuu.
const SONG := [
	[["Mo-", 4, 1], ["pol-", 4, 1], ["la", 5, 1], ["Vaa-", 7, 2], ["laan,", 7, 2], ["Sii-", 9, 1], ["ta-", 7, 1], ["riin", 5, 3]],
	[["Jo-", 4, 1], ["ki", 5, 1], ["vir-", 7, 2], ["taa,", 5, 2], ["yö", 4, 2], ["on", 2, 1], ["nuo-", 4, 1], ["ri", 0, 3]],
	[["Päi-", 7, 1], ["vi", 7, 1], ["soit-", 9, 2], ["taa,", 7, 2], ["en", 11, 1], ["mä", 9, 1], ["vas-", 7, 2], ["taa", 5, 3]],
	[["Nor-", 4, 1], ["mi-", 5, 1], ["päi-", 7, 2], ["vä,", 9, 2], ["nor-", 7, 1], ["mi-", 5, 1], ["yyyy-", 4, 2], ["öö", 0, 4]],
]

## Kajaanin Pitkän Tanelin kappale "Joen valot" (oma sävellys).
const SONG_TANELI := [
	[["Jo-", 4, 1], ["en", 4, 1], ["va-", 5, 1], ["lot", 7, 2], ["syt-", 7, 1], ["tyy", 5, 1], ["yö-", 4, 2], ["hön", 2, 3]],
	[["Lin-", 4, 1], ["nan", 5, 1], ["rau-", 7, 2], ["ni-", 5, 1], ["ot", 4, 1], ["vah-", 2, 1], ["tii", 4, 1], ["jokea", 0, 3]],
	[["Kip-", 7, 1], ["pis,", 7, 1], ["ka-", 9, 2], ["ve-", 7, 1], ["rit,", 11, 1], ["Kel-", 9, 1], ["la-", 7, 2], ["rissa", 5, 3]],
	[["Kaa-", 4, 1], ["ja-", 5, 1], ["nin", 7, 2], ["yö", 9, 2], ["on", 7, 1], ["tuu-", 5, 1], ["len", 4, 2], ["laulua", 0, 4]],
]

var drunk := 0.0
var score := 0.0
var cancelled := false  # valikosta pois ennen kappaletta (F/Esc): ei esitystä, maksu palautetaan
var song: Array = SONG  # paikan oma kappale (rivit tavuina)
var menu_titles: Array = []  # [[avain, nimi, kuvaus]]: kappalevalikko ennen laulua; tyhjä = suoraan song-kappaleeseen
var lava: Node3D  # sali, jonka laulu_paikka() antaa laulajan, kamerat ja ruudun; null = kutsujan oma kamera
var laulu: CanvasLayer  # käynnissä oleva laulupeli
var _title := "Mopolla Vaalaan"
var _menu := false
var _menu_i := 0
var _menu_rects: Array[Rect2] = []
var _draw_node: Control
var _keys: Control
var _done := false


func _ready() -> void:
	add_to_group("esc_lopettaa")  # Esc lopettaa pelin: taukovalikko ei aukea (menu.gd)
	layer = 20
	if menu_titles.is_empty():
		_laula({})
		return
	_menu = true
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.03, 0.08, 0.86)
	bg.position = Vector2(0, 60)
	bg.size = Vector2(W, 580)
	add_child(bg)
	_draw_node = Control.new()
	_draw_node.size = Vector2(W, H)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_node.draw.connect(_draw_menu)
	add_child(_draw_node)
	_keys = preload("res://scripts/hint_bar.gd").new()  # näppäinohjeet hattuina, näppäimet asetuksista
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)
	_keys.set_text("1-%d valitse · %s selaa · %s / Enter / klikkaus aloittaa · %s takaisin" % [menu_titles.size(), Settings.pair("forward", "back"), Settings.cap("interact"), Settings.cap("mount", "Esc")])


## Kappalevalikko: paikan oma kappale ja äänitteet, joiden tiedosto löytyy.
static func menu_for(own_title: String) -> Array:
	var out := [["oma", own_title, "Paikan oma kappale: laula sävelviivaa pitkin."]]
	for sg: Dictionary in Biisit.SONGS:
		if ResourceLoader.exists(sg.karaoke) and ResourceLoader.exists(sg.laulu):
			out.append([sg.key, sg.title, sg.kuvaus])
	return out


func _choose(i: int) -> void:
	if not _menu:
		return
	var e: Array = menu_titles[i]
	_title = e[1]
	Sfx.nappi("valinta")
	_laula(Biisit.hae(e[0]))


## Laulupeli: äänite (biisi) tai tyhjällä paikan oma kappale.
func _laula(biisi: Dictionary) -> void:
	_menu = false
	visible = false
	set_process(false)
	set_process_input(false)
	laulu = LauluGame.new()
	laulu.biisi = biisi if not biisi.is_empty() else LauluGame.tavuista(song, _title)
	laulu.lava = lava
	laulu.drunk = drunk
	laulu.line.connect(func(t: String) -> void: line.emit(t))
	laulu.finished.connect(func(s: float) -> void:
		_done = true
		score = s
		finished.emit(s))
	add_child(laulu)


func _input(event: InputEvent) -> void:
	if _done or not _menu:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.physical_keycode - KEY_1
		if n >= 0 and n < menu_titles.size():
			_menu_i = n
			_choose(n)
		elif event.is_action("forward") or event.keycode == KEY_UP:
			_menu_i = (_menu_i + menu_titles.size() - 1) % menu_titles.size()
		elif event.is_action("back") or event.keycode == KEY_DOWN:
			_menu_i = (_menu_i + 1) % menu_titles.size()
		elif event.is_action("interact") or event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_choose(_menu_i)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in _menu_rects.size():
			if _menu_rects[i].has_point(_draw_node.get_local_mouse_position()):
				_menu_i = i
				_choose(i)


func _process(_delta: float) -> void:
	if _done or not _menu:
		return
	_draw_node.queue_redraw()
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		cancelled = true
		_done = true
		finished.emit(0.0)


func _draw_menu() -> void:
	if not _menu:
		return
	var c := _draw_node
	var f := ThemeDB.fallback_font
	c.draw_string(f, Vector2(0, 150), "VALITSE KAPPALE", HORIZONTAL_ALIGNMENT_CENTER, W, 44, Color(1.0, 0.9, 0.5))
	_menu_rects.clear()
	for i in menu_titles.size():
		var r := Rect2(W / 2.0 - 440.0, 190.0 + i * 140.0, 880.0, 124.0)
		_menu_rects.append(r)
		var sel := i == _menu_i
		c.draw_rect(r, Color(0.2, 0.28, 0.5, 0.95) if sel else Color(0.1, 0.12, 0.2, 0.9))
		c.draw_rect(r, Color(1.0, 0.85, 0.3) if sel else Color(0.4, 0.45, 0.6), false, 3.0)
		var e: Array = menu_titles[i]
		c.draw_string(f, r.position + Vector2(24, 44), ("▶ " if sel else "") + "%d. %s" % [i + 1, e[1]], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE if sel else Color(0.85, 0.85, 0.95))
		c.draw_multiline_string(f, r.position + Vector2(24, 76), str(e[2]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 48.0, 20, 2, Color(0.8, 0.85, 1.0, 0.9))
