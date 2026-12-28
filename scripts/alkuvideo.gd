extends CanvasLayer
## Alkuvideo latauksen aikana (käynnistys ja "Uusi peli"): toistaa alun välianimaatiosta (alkukohtaus.gd) tallennetun
## videon assets/video/alkuvideo.ogv, kun main.gd _ready rakentaa maailmaa. Latauspalkki näkyy vasta, jos video on
## päättynyt tai ohitettu ennen kuin lataus on valmis.
## Videon loppu (nimiruutu) jää ruutuun, kunnes lataus on valmis (set_loaded); sen jälkeen video päättyy itsestään
## tai ohitetaan (interact, Esc, välilyönti, hiiri tai kosketus). Ennen latausta ohitus pysäyttää videon ja jättää
## latauspalkin mustalle. Ilman videotiedostoa finished tulee heti latauksen jälkeen.
## Selaimessa videon toistaa sivu itse pelin päällä (window.alkuvideo, tools/web/alkuvideo_sivulle.py): säikeetön peli jumittaa
## oman toistimensa maailman rakennuksen ajaksi, mutta sivun video pyörii siitä huolimatta. Sitä ei voi ohittaa (käyttäjän
## päätös 27.12.2026: video peittää latauksen). Jos video ei toistu, latausruutu tulee esiin (main.gd _loading_show).
## Videon teko: docs/kehitys.md (Alkuvideo).

signal finished

const HintBar := preload("res://scripts/hint_bar.gd")
const VIDEO := "res://assets/video/alkuvideo.ogv"
const FADE := 0.45
const MERKKI_VIIVE := 0.6  # s: latausmerkki vasta, kun videon jälkeen on odotettu näin kauan

var loaded := false
var load_text := "Ladataan"
var load_frac := 0.0
var _huomautus := ""  # pitkän latauksen teksti latausmerkin yläpuolelle (main.gd _lataus_nayta), sivulla ruudun keskellä
var _player: VideoStreamPlayer
var _bar_bg: ColorRect
var _bar: ColorRect
var _label: Label
var _fade: ColorRect
var _keys: Control
var _ending := -1.0  # loppuhäivytyksen alku (s), -1 = ei
var _t := 0.0
var _skipped := false
var _done := false
var _odotus_alku := -1  # ms: video päättyi tai ohitettiin ennen latausta (latausmerkin viive)
var _sivulla := sivulla()
var _sivun_tila := "soi"  # window.alkuvideo.tila: soi, loppui tai virhe
var _sivun_teksti := ""


## Toistaako selaimen sivu videon?
static func sivulla() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.alkuvideo", true))


## Sivu alkaa hakea videota jo valikossa, jotta se alkaa valinnasta heti.
static func valmistele() -> void:
	if sivulla():
		JavaScriptBridge.eval("window.alkuvideo.valmistele()", true)


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.music_stop(0.3)  # valikon tunnari (autoload) soisi muuten kentän uudelleenlatauksen yli videon päällä
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_player = VideoStreamPlayer.new()
	_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.bus = "SFX"
	add_child(_player)
	if _sivulla:
		JavaScriptBridge.eval("window.alkuvideo.soita(%f)" % _voimakkuus(), true)
	elif ResourceLoader.exists(VIDEO):
		_player.stream = load(VIDEO)
		_player.play()
	_bar_bg = _rect(Color(0.1, 0.1, 0.12, 0.85))
	_bar = _rect(Color(1.0, 0.8, 0.2, 0.9))
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_fade = _rect(Color(0, 0, 0, 0))
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # koko ruutu heti (pelkkä anchors-preset puussa jättää koon 0)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.visible = false
	add_child(_keys)


func _rect(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func has_video() -> bool:
	return _sivulla or _player.stream != null


func _soi() -> bool:
	return _sivun_tila == "soi" if _sivulla else _player.is_playing()


## Sivun videon voimakkuus samoista väylistä kuin pelin oman toistimen (SFX ja Master).
func _voimakkuus() -> float:
	var v := 1.0
	for nimi in ["SFX", "Master"]:
		var i := AudioServer.get_bus_index(nimi)
		if i >= 0:
			v *= 0.0 if AudioServer.is_bus_mute(i) else db_to_linear(AudioServer.get_bus_volume_db(i))
	return clampf(v, 0.0, 1.0)


## Sivun videon tila ja sen kulmassa näkyvä teksti, jos lataus on kesken videon loputtua.
func _sivu_paivita() -> void:
	var tila := str(JavaScriptBridge.eval("window.alkuvideo.tila", true))
	if tila != _sivun_tila:
		_sivun_tila = tila
		if tila == "virhe" and not _skipped:
			_skipped = true
			visible = false  # latausruutu näkyviin
			if loaded:
				_finish()
	var teksti := _label.text if _label.visible else ""
	if teksti != _sivun_teksti:
		_sivun_teksti = teksti
		JavaScriptBridge.eval("window.alkuvideo.kerro(%s, %s)" % [JSON.stringify(teksti), _huomautus != ""], true)


func progress(text: String, frac: float, huomautus := "") -> void:
	load_text = text
	load_frac = frac
	_huomautus = huomautus


## Video on päättynyt (nimiruutu jää ruutuun), ohitettu tai sitä ei ole: pääsäiettä jumittavat latausvaiheet saavat
## alkaa (main.gd _odota_alkuvideota), eikä latauspalkki enää peitä videota. Sivun videota vaiheet eivät jumita.
func vapaa() -> bool:
	return _sivulla or _ohi()


func _ohi() -> bool:
	return _skipped or not has_video() or not _soi()


func set_loaded() -> void:
	loaded = true
	load_frac = 1.0
	if _ohi():
		_finish()


func is_done() -> bool:
	return _done


func _finish() -> void:
	if _ending < 0.0:
		_ending = _t
		if _sivulla:
			JavaScriptBridge.eval("window.alkuvideo.pois()", true)


func _input(e: InputEvent) -> void:  # _input: latausruudun tausta (layer 100) nappaisi hiiren
	if _ending >= 0.0 or _sivulla:
		return
	var skip: bool = e.is_action_pressed("interact") or e.is_action_pressed("ui_cancel") or e.is_action_pressed("ui_accept") \
		or (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if not skip:
		return
	get_viewport().set_input_as_handled()
	_skipped = true
	if loaded:
		_finish()
	else:
		_player.paused = true
		_player.visible = false


func _process(delta: float) -> void:
	_t += minf(delta, 0.5)
	if loaded and _ending < 0.0 and has_video() and not _soi():
		_finish()
	var sz := get_viewport().get_visible_rect().size
	_bar_bg.position = Vector2(0, sz.y - 4)
	_bar_bg.size = Vector2(sz.x, 4)
	_bar.position = _bar_bg.position
	_bar.size = Vector2(sz.x * load_frac, 4)
	# Latausmerkki vasta, kun video on päättynyt tai ohitettu eikä lataus ole valmis, ja viiveellä (MERKKI_VIIVE):
	# videon aikana ja lyhyessä odotuksessa ei näytetä turhaan, että jotain ladataan. Aika seinäkellosta, koska
	# latausvaiheet voivat pysäyttää ruudun.
	var odottaa := not loaded and _ohi()
	if not odottaa:
		_odotus_alku = -1
	elif _odotus_alku < 0:
		_odotus_alku = Time.get_ticks_msec()
	var merkki := odottaa and Time.get_ticks_msec() - _odotus_alku >= MERKKI_VIIVE * 1000.0
	_bar_bg.visible = merkki
	_bar.visible = merkki
	_label.visible = merkki
	if merkki:
		_label.text = "Ladataan" + ".".repeat(1 + (Time.get_ticks_msec() / 400) % 3)
		if _huomautus != "":
			_label.text = "%s\nLadataan %d %%" % [_huomautus, int(load_frac * 100.0)]
		_label.size = Vector2(sz.x - 40, 0)
		_label.position = Vector2(20, sz.y - 11 - _label.get_minimum_size().y)
	_keys.visible = loaded and _ending < 0.0 and not _sivulla
	if _keys.visible:
		_keys.set_text(Settings.cap("interact") + " Ohita")
	if _sivulla:
		_sivu_paivita()
	if _ending >= 0.0:
		var a := clampf((_t - _ending) / FADE, 0.0, 1.0)
		_fade.color.a = a
		_player.volume_db = lerpf(0.0, -40.0, a)
		if a >= 1.0 and not _done:
			_done = true
			_player.stop()
			finished.emit()
			queue_free()
