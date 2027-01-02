extends Control
## Normipäiväkirja (#132, näppäin O): nahkakantinen vihko seitsemällä välilehdellä.
## "Tilanne": etusivu, yhdellä silmäyksellä mihin ollaan menossa, mitä seuraavaksi ja mitä musta ajatellaan (tilanne.gd,
## piirto tilanne_sivu.gd). O avaa sen ensin ja aina, kun jonkun suhtautuminen on muuttunut (main.gd _tilanne_muuttui).
## "Tarina": luvut sitä mukaa kuin niihin päästään ja vaiheet sitä mukaa kuin niistä kuullaan (quests.gd).
## "Tehtävät": sivutehtävät, kun niistä on kuultu; tehdyt leimataan.
## "Loput": onnelliset loput (päivä päättyy) vasemmalla ja legendaariset hetket (saavutukset) oikealla
## (endings.gd): erilaiset X / Y, löytämättömät ???.
## "Riskit": seitsemäs välilehti, huumekaupan riskit (main.gd _rikos_riskit: velka, kyttävihjeet, epäluulo, olo...).
## "Reppu": kuudes välilehti, jonka sivut piirtää lapsi inventory.gd. R avaa vihkon reppusivulta, O päiväkirjan sivulta
## (viimeksi katsotulta); jo auki ollessa R / O vaihtaa sivua ja saman sivun näppäin sulkee. Vihko, tauko ja Esc ovat tässä.
## Mikään ei paljastu etukäteen. Peli on tauolla auki ollessa. Hiiri: välilehdet ja rulla, näppäimet 1–7, Esc / O sulkee.

const B := preload("res://scripts/build.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Korkit := preload("res://scripts/korkit.gd")
const KorkkiKuva := preload("res://scripts/korkki_kuva.gd")
const INK := Color(0.14, 0.17, 0.4)
const TilanneSivu := preload("res://scripts/tilanne_sivu.gd")
const TABS := [["tilanne", "Tilanne", Color(0.3, 0.55, 0.3)], ["tarina", "Tarina", Color(0.85, 0.35, 0.25)], ["tehtavat", "Tehtävät", Color(0.25, 0.55, 0.75)],
	["loput", "Loput", Color(0.9, 0.7, 0.15)],
	["korkit", "Korkit", Color(0.75, 0.5, 0.2)], ["reppu", "Reppu", Color(0.5, 0.3, 0.7)],
	["riskit", "Riskit", Color(0.6, 0.15, 0.15)]]
const INV_TABS := ["reppu"]  # reppusivun piirtää inventory.gd

var game: Node
var _zoom_cap := ""  # korkkikansiossa suurennettu korkki ("merkki:taso"), tyhjä = ei suurennosta
var _links: Array = []  # [Rect2, id] korkkisivun linkit (korkki:… ja jemman piilotus), piirretty tällä ruudulla

var _tab := "tilanne"
var _last_tab := "tilanne"  # viimeksi katsottu päiväkirjan (ei repun) sivu, jonka O avaa
var _data := {}
var _book := Rect2()
var _scroll := 0.0
var _alkuun := true  # Tarina-sivu avautuu nykyisen luvun kohdalta (_draw_story laskee vierityksen, kun kirjan koko tiedetään)
var _lisaa := false  # sivulla on vielä vieritettävää alaspäin (rulla ei vie tyhjälle sivulle)
var _hand: Font
var _hover_tab := -1
var _keys: Control  # näppäinohjeet hattuina alareunassa (hint_bar.gd)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_hand = B.sys_font(PackedStringArray(["Bradley Hand", "Segoe Print", "Comic Sans MS", "Chalkboard SE", "Marker Felt",
		"Noteworthy", "sans-serif"]))
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.ikkuna = true
	_keys.compact = true
	_keys.centered = true
	add_child(_keys)


## Avaa vihkon valitulle välilehdelle (R: "reppu", O: viimeksi katsottu päiväkirjan sivu); pause pysyy päällä.
func open_at(tab: String) -> void:
	if not visible:
		toggle()
	_set_tab(tab)


func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	Touch.vihko = visible
	if visible:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		size = get_viewport_rect().size
		_data = game.journal_data() if game != null else {}
		_scroll = 0.0
		_alkuun = true
		Sfx.play("paperi", -4.0)
	game._inventory.show_page(visible and _tab in INV_TABS, _tab)
	_luettu()
	_update_keys()
	queue_redraw()


## Tilanne on muuttunut: seuraava O avaa etusivun.
func etusivu() -> void:
	if not visible:
		_last_tab = "tilanne"


## Päiväkirjan sivu auki: vihkon merkki pois ruudulta (vihko_hud.gd). Reppusivu ei riitä.
func _luettu() -> void:
	if visible and not _tab in INV_TABS:
		game._vihko_hud.luettu()


func _update_keys() -> void:
	if not visible or (Touch.active and not _tab in INV_TABS):  # kosketuksella välilehtiä napautetaan, ja Sulje on ruudulla
		_keys.set_text("")
	elif _tab in INV_TABS:
		_keys.set_text(("[Hiiri vasen] soita kasetti, punainen nappi äänittää" if game._inventory._kotelo else "[Hiiri vasen] syö tai juo evästä (%s)" % Settings.action_key("eat"))
			+ "   [←][→] välilehdet   %s päiväkirja   %s sulje" % [Settings.cap("journal"), Settings.cap("inventory", Settings.action_key("pause"))])
	else:
		_keys.set_text(("" if _tab == "tilanne" else "[Rulla] selaa   ") + "[←][→] välilehdet   %s reppu   %s sulje"
			% [Settings.cap("inventory"), Settings.cap("journal", Settings.action_key("pause"))])


func _process(_d: float) -> void:
	var open_ok := visible or not (get_tree().paused or CamCtl.typing)
	if visible and (Input.is_action_just_pressed("pause") or Input.is_action_just_pressed("bell")):  # Q sulkee kuten muutkin valikot
		toggle()
	elif Input.is_action_just_pressed("inventory") and open_ok:
		if visible and _tab == "reppu":
			toggle()
		else:
			open_at("reppu")
	elif Input.is_action_just_pressed("journal") and open_ok:
		if visible and not _tab in INV_TABS:
			toggle()
		else:
			open_at(_last_tab)
	if not visible:
		return
	for i in TABS.size():
		if Input.is_action_just_pressed("num%d" % (i + 1)) and _tab != TABS[i][0]:
			_set_tab(TABS[i][0])
			return
	var flip := int(Input.is_action_just_pressed("ui_right")) - int(Input.is_action_just_pressed("ui_left"))
	if flip != 0:
		var to := _tab_index() + flip
		if to >= 0 and to < TABS.size():
			_set_tab(TABS[to][0])
			return
	if _book.size == Vector2.ZERO:
		return  # kirjaa ei ole vielä piirretty (_draw laskee _book): välilehtien alueet olisivat negatiivisia
	var h := -1
	for i in TABS.size():
		if _tab_rect(i).has_point(get_local_mouse_position()):
			h = i
	if h != _hover_tab:
		_hover_tab = h
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				for i in TABS.size():
					if _tab_rect(i).has_point(event.position):
						_set_tab(TABS[i][0])
						accept_event()
						return
				if _tab in INV_TABS:
					game._inventory._gui_input(event)
					_update_keys()  # kasettikotelo auki tai kiinni
				if _tab == "korkit":
					if _zoom_cap != "":
						_zoom_cap = ""  # suurennos kiinni mistä tahansa
						Sfx.play("paperi", -8.0)
						queue_redraw()
						accept_event()
						return
					for l in _links:
						if (l[0] as Rect2).has_point(event.position):
							if String(l[1]).begins_with("korkki:"):
								_zoom_cap = String(l[1]).trim_prefix("korkki:")
								Sfx.play("coin", -10.0, 1.6)
							else:
								Sfx.play("paperi", -6.0)
								game.korkit.piilossa = not game.korkit.piilossa
								_data["korkit_piilossa"] = game.korkit.piilossa
							queue_redraw()
							break
			MOUSE_BUTTON_WHEEL_DOWN:
				if _lisaa:
					_scroll += 40.0
				queue_redraw()
			MOUSE_BUTTON_WHEEL_UP:
				_scroll = maxf(0.0, _scroll - 40.0)
				queue_redraw()
		accept_event()


func _tab_index() -> int:
	for i in TABS.size():
		if TABS[i][0] == _tab:
			return i
	return 0


func _set_tab(t: String) -> void:
	_tab = t
	_zoom_cap = ""
	if not t in INV_TABS:
		_last_tab = t
	game._inventory.show_page(visible and t in INV_TABS, t)
	_luettu()
	_update_keys()
	_scroll = 0.0
	_alkuun = true
	Sfx.play("paperi", -6.0)
	queue_redraw()


func _tab_rect(i: int) -> Rect2:
	return MG.notebook_tab_rect(_book, i, TABS.size())


func _page(right: bool) -> Rect2:
	return MG.notebook_page(_book, right)


func _draw() -> void:
	if not visible:
		return
	_book = MG.notebook_rect(size)
	_lisaa = false
	MG.notebook(self, _book)
	# Välilehdet oikeassa reunassa.
	for i in TABS.size():
		MG.notebook_tab(self, _tab_rect(i), TABS[i][2], str(TABS[i][1]), TABS[i][0] == _tab, i == _hover_tab)
	# Otsikkokyltti kannessa.
	if _tab in INV_TABS:
		MG.sign(self, MG.notebook_title_rect(_book, 240.0), "REPPU", MG.TITLE_BG, MG.TITLE_FG, 22, MG.TITLE_BORDER)
	else:
		MG.sign(self, MG.notebook_title_rect(_book), "NORMIPÄIVÄKIRJA", MG.TITLE_BG, MG.TITLE_FG, 22, MG.TITLE_BORDER)
	match _tab:
		"tilanne":
			TilanneSivu.piirra(self, _page(false), _page(true), _data.get("tilanne", {}), _hand)
		"tarina":
			_draw_story()
		"tehtavat":
			_draw_side()
		"loput":
			_draw_endings()
		"riskit":
			_draw_risks()
		"korkit":
			_draw_caps()


## Korkkikansio (#290): vasemmalla kaljat, oikealla limut; merkin rivillä tavallinen, kesäkorkki ja virhepainos.
## Puuttuvan paikalla harmaa ääriviiva ja vihje.
func _draw_caps() -> void:
	var owned: Dictionary = _data.get("korkit", {})
	# Kansio piiloon tai esiin: linkki oikean sivun alareunassa.
	_links.clear()
	var lt := "→ ota kansio esiin" if _data.get("korkit_piilossa", false) else "→ piilota kansio"
	var lp := _page(true).position + Vector2(54, _page(true).size.y - 24)
	draw_string(_hand, lp, lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.18, 0.12))
	_links.append([Rect2(lp + Vector2(-4, -20), Vector2(_hand.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 8, 26)), "korkit_jemma"])
	if owned.has("mmkorkki"):
		# Kansilehti: kultainen MM-korkki (1995) vasemman sivun yläkulmassa.
		var gc := _page(false).position + Vector2(_page(false).size.x - 70, 40)
		_cap(gc, 28.0, "mmkorkki")
		_links.append([Rect2(gc - Vector2(32, 32), Vector2(64, 64)), "korkki:mmkorkki"])
		_star(gc + Vector2(30, -18), 9.0, Color(1.0, 0.85, 0.3))
	var hints := {"tavallinen": "kaupasta", "juhla": "juhannuksena", "virhe": "harvinainen"}
	var heads := {"tavallinen": "tavallinen", "juhla": "juhannus", "virhe": "virhepainos"}
	# Merkki riviinsä: nimi vasemmalla, kolme tasoa vierekkäin; sarakkeiden otsikot ylhäällä. Rivikorkeus jaetaan sivun
	# mukaan (kaljoja on yhdeksän), ja korkki on vähintään n. 40 px.
	var most := 0
	for laji in ["kalja", "limu"]:
		most = maxi(most, Korkit.BRANDS.keys().filter(func(q): return Korkit.BRANDS[q].laji == laji).size())
	var top := 104.0
	var rh := minf(80.0, (_page(false).size.y - top - 34.0) / most)
	var cr := minf(28.0, rh * 0.4)
	for side in 2:
		var pg := _page(side == 1)
		var laji := "kalja" if side == 0 else "limu"
		draw_string(_hand, pg.position + Vector2(40, 44), "Kaljakorkit" if side == 0 else "Limukorkit",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.45, 0.12, 0.08))
		var cx := func(i: int) -> float: return pg.position.x + 236.0 + i * minf(90.0, (pg.size.x - 290.0) / 2.0)
		for i in Korkit.TASOT.size():
			var t: String = Korkit.TASOT[i]
			draw_string(_hand, Vector2(cx.call(i) - 44, pg.position.y + 74), heads[t], HORIZONTAL_ALIGNMENT_CENTER, 88, 13, INK)
			draw_string(_hand, Vector2(cx.call(i) - 44, pg.position.y + 89), hints[t], HORIZONTAL_ALIGNMENT_CENTER, 88, 11,
				Color(0.45, 0.45, 0.5))
		var y := pg.position.y + top + rh / 2.0
		for b in Korkit.BRANDS:
			var br: Dictionary = Korkit.BRANDS[b]
			if br.laji != laji:
				continue
			draw_string(_hand, Vector2(pg.position.x + 40, y + 6), br.nimi, HORIZONTAL_ALIGNMENT_LEFT, 150, 17, INK)
			var full := true
			for i in Korkit.TASOT.size():
				var t: String = Korkit.TASOT[i]
				var c := Vector2(cx.call(i), y)
				var n := int(owned.get("%s:%s" % [b, t], 0))
				if n > 0:
					_cap(c, cr, "%s:%s" % [b, t])
					_links.append([Rect2(c - Vector2(cr, cr) * 1.15, Vector2(cr, cr) * 2.3), "korkki:%s:%s" % [b, t]])
					if n > 1:
						draw_string(ThemeDB.fallback_font, c + Vector2(cr * 0.9, cr), "×%d" % n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, INK)
				else:
					full = false
					_dashed_circle(c, cr * 0.95, Color(0.5, 0.5, 0.5, 0.7))
			if full:
				_star(Vector2(pg.end.x - 26, y), 10.0, Color(0.95, 0.75, 0.15))
			y += rh
	if _zoom_cap != "":
		_draw_cap_zoom(owned)


func _dashed_circle(c: Vector2, r: float, col: Color) -> void:
	for i in 24:
		if i % 2 == 0:
			draw_arc(c, r, i * TAU / 24.0, (i + 1) * TAU / 24.0, 4, col, 2.0)


## Kruunukorkki (korkki_kuva.gd: rihlahelma, maalattu kansi, kaaritekstit, tunnus, kiilto ja kulumat).
func _cap(c: Vector2, r: float, key: String) -> void:
	KorkkiKuva.draw_cap(self, c, r, key)


## Suurennettu korkki kirjan päällä: iso kuva, nimi, taso ja montako on (klikkaus sulkee).
func _draw_cap_zoom(owned: Dictionary) -> void:
	draw_rect(_book, Color(0.05, 0.04, 0.03, 0.55))
	var c := _book.get_center() + Vector2(0, -20)
	var r := minf(_book.size.y * 0.3, 170.0)
	draw_circle(c, r * 1.35, Color(0.96, 0.92, 0.82))
	draw_arc(c, r * 1.35, 0, TAU, 64, Color(0.45, 0.35, 0.25), 3.0, true)
	_cap(c, r, _zoom_cap)
	var nimi := "Kultainen MM-korkki 1995" if _zoom_cap == "mmkorkki" else Korkit.nimi(_zoom_cap)
	var n := int(owned.get(_zoom_cap, 0))
	var line := nimi + ("   ×%d" % n if n > 1 else "")
	var f := _hand
	var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(f, Vector2(c.x - w / 2.0, c.y + r * 1.35 + 40), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.96, 0.86))
	var hint := "(klikkaa sulkeaksesi)"
	var hw := f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(f, Vector2(c.x - hw / 2.0, c.y + r * 1.35 + 64), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 0.86, 0.78))


## Kirjoittaa rivejä sivuille: vasen sivu ensin, sitten oikea. Palauttaa false, kun tila loppui.
class Writer:
	var j: Control
	var pages: Array
	var pi := 0
	var y := 0.0
	var skip := 0.0
	var last := Rect2()  # viimeksi piirretyn rivin alue (tyhjä, jos rivi jäi vierityksen alle)

	func _init(journal: Control, p: Array, scroll: float) -> void:
		j = journal
		pages = p
		y = pages[0].position.y + 52
		skip = scroll

	func line(text: String, size: int, col: Color, indent := 0.0, lh := 30.0, font: Font = null) -> bool:
		last = Rect2()
		if skip >= lh:
			skip -= lh
			return true
		while pi < pages.size() and y + lh > pages[pi].end.y - 8:
			pi += 1
			if pi < pages.size():
				y = pages[pi].position.y + 52
		if pi >= pages.size():
			j._lisaa = true
			return false
		var pg: Rect2 = pages[pi]
		var f: Font = font if font != null else ThemeDB.fallback_font
		j.draw_string(f, Vector2(pg.position.x + 54 + indent, y + lh - 9), text, HORIZONTAL_ALIGNMENT_LEFT,
			pg.size.x - 70 - indent, size, col)
		last = Rect2(Vector2(pg.position.x + 54 + indent, y), Vector2(pg.size.x - 70 - indent, lh))
		y += lh
		return true


func _wrap(text: String, size: int, width: float, font: Font) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for word in text.split(" "):
		var t := word if cur == "" else cur + " " + word
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out


## Luvun rivin teksti päivineen.
func _vaihe_rivit(row: Array, width: float) -> PackedStringArray:
	return _wrap(String(row[0]) + (("  (päivä %d)" % row[2]) if row.size() > 2 and row[2] > 0 else ""), 19, width - 30, _hand)


## Luvun osan huomio otsikon alla (quests.gd osat).
func _huomio_rivit(ch: Dictionary, width: float) -> PackedStringArray:
	return PackedStringArray() if ch.get("huomio", "") == "" else _wrap(ch.huomio, 18, width - 16, _hand)


## Vieritys, jolla ensimmäinen kesken oleva luku on vasemman sivun yläreunassa. Pelitesti 24.12.2026: luvussa 8 sinne oli yli
## 40 rullan askelta. Aiemmat luvut saa rullaamalla ylös.
func _nykyinen_luku(width: float) -> float:
	var y := 0.0
	var nyt: String = _data.get("kesken", "")
	for ch in _data.get("chapters", []):
		if String(ch.title) == nyt or (nyt == "" and not ch.done):
			return y
		y += 36.0 + 12.0 + 30.0 * _huomio_rivit(ch, width).size()
		for row in ch.rows:
			y += 30.0 * _vaihe_rivit(row, width).size()
	return 0.0  # kaikki tehty: alusta


func _draw_story() -> void:
	var width := _page(false).size.x - 90
	if _alkuun:
		_alkuun = false
		_scroll = _nykyinen_luku(width)
	var wr := Writer.new(self, [_page(false), _page(true)], 0.0)
	if _data.get("tarina_rivi", "") != "":  # näytös, kesken oleva luku ja Santun luottamus (quests.gd build, #157)
		# Sama rivinkorkeus kuin lukujen otsikoilla (36): pohjaviiva osuu paperin viivalle, ei tekstin läpi. Rivi pysyy
		# paikallaan vierittäessä.
		wr.line(_data.tarina_rivi, 18, Color(0.5, 0.45, 0.4), 0.0, 36.0, _hand)
		wr.line("", 10, INK, 0.0, 6.0)
	wr.skip = _scroll
	for ch in _data.get("chapters", []):
		if not wr.line(ch.title + ("  ✔" if ch.done else ""), 22, Color(0.45, 0.12, 0.08), 0.0, 36.0):
			return
		for l in _huomio_rivit(ch, width):
			if not wr.line(l, 18, Color(0.5, 0.45, 0.4), 16.0, 30.0, _hand):
				return
		for row in ch.rows:
			var lines := _vaihe_rivit(row, width)
			for k in lines.size():
				var mark := ("✔ " if row[1] else "• ") if k == 0 else "   "
				if not wr.line(mark + lines[k], 19, Color(0.2, 0.45, 0.2) if row[1] else INK, 16.0, 30.0, _hand):
					return
		wr.line("", 10, INK, 0.0, 12.0)
	if _data.get("more", false):
		wr.line("Tarina jatkuu…", 20, Color(0.5, 0.4, 0.3), 0.0, 34.0, _hand)
	elif _data.get("chapters", []).size() > 0:
		wr.line("…mitähän seuraavaksi?", 18, Color(0.5, 0.45, 0.4), 16.0, 34.0, _hand)


func _draw_side() -> void:
	_links.clear()
	var wr := Writer.new(self, [_page(false), _page(true)], _scroll)
	var width := _page(false).size.x - 90
	var side: Array = _data.get("side", [])
	if side.is_empty():
		wr.line("Ei vielä mitään. Kuuntele, mitä kylällä puhutaan.", 18, INK, 0.0, 30.0, _hand)
		return
	var done := side.filter(func(q): return q.done).size()
	wr.line("Tiedossa %d tehtävää · tehty %d" % [side.size(), done], 18, Color(0.45, 0.12, 0.08), 0.0, 34.0)
	var open := side.filter(func(q): return not q.done)
	var finished := side.filter(func(q): return q.done)
	for q in open + finished:
		var title: String = q.title + ((("  ✔ tehty päivänä %d" % q.done_day) if q.done_day > 0 else "  ✔ tehty") if q.done else "") + ("  (%s)" % q.progress if q.progress != "" else "")
		if not wr.line(title, 20, Color(0.2, 0.45, 0.2) if q.done else Color(0.45, 0.12, 0.08), 0.0, 32.0):
			return
		for l in _wrap(String(q.text), 17, width - 20, _hand):
			if not wr.line(l, 17, INK, 14.0, 26.0, _hand):
				return
		wr.line("", 10, INK, 0.0, 10.0)


func _draw_endings() -> void:
	var font := ThemeDB.fallback_font
	var red := Color(0.45, 0.12, 0.08)
	# Vasen sivu: onnelliset loput (päivä päättyy loppukohtaukseen), isot kortit allekkain.
	var lo: Dictionary = _data.get("loput", {})
	var lp := _page(false)
	var x0 := lp.position.x + 54
	draw_string(font, Vector2(x0, lp.position.y + 70), "Loput", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, red)
	draw_string(font, Vector2(x0, lp.position.y + 124), "%d / %d" % [lo.get("distinct", 0), lo.get("max", 0)], HORIZONTAL_ALIGNMENT_LEFT,
		-1, 48, Color(0.85, 0.55, 0.05))
	draw_string(_hand, Vector2(x0 + 140, lp.position.y + 118), "kertaa yhteensä %d" % lo.get("total", 0), HORIZONTAL_ALIGNMENT_LEFT,
		-1, 20, Color(0.2, 0.45, 0.2))
	var cw := lp.size.x - 100
	var list: Array = lo.get("list", [])
	var ch := minf(76.0, (lp.end.y - 16 - (lp.position.y + 142)) / maxf(list.size(), 1) - 8)
	for i in list.size():
		_ending_card(Rect2(Vector2(x0 - 4, lp.position.y + 142 + i * (ch + 8)), Vector2(cw, ch)), list[i])
	# Oikea sivu: legendaariset hetket (saavutukset, peli jatkuu), tähtirivi ja kortit kahdessa sarakkeessa.
	var he: Dictionary = _data.get("hetket", {})
	var rp := _page(true)
	var rx := rp.position.x + 54
	if _scroll < 40.0:  # vieritettynä otsikko ei nouse kirjan kannen päälle
		draw_string(font, Vector2(rx, rp.position.y + 70 - _scroll), "Legendaariset hetket  %d / %d" % [he.get("distinct", 0), he.get("max", 0)],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22, red)
	var mx: int = he.get("max", 0)
	for i in mx:
		var c := Vector2(rx + 10 + (i % 10) * 30, rp.position.y + 92 + (i / 10) * 28 - _scroll)
		if c.y > rp.position.y + 10:
			_star(c, 10.0, Color(1.0, 0.8, 0.15) if i < he.get("distinct", 0) else Color(0.8, 0.78, 0.72))
	var hl: Array = he.get("list", [])
	var hw := (rp.size.x - 80) / 2.0
	var top := rp.position.y + 92 + ceili(mx / 10.0) * 28 - _scroll  # kortit tähtirivien alle
	for i in hl.size():
		var r := Rect2(Vector2(rp.position.x + 52 + (i % 2) * (hw + 10), top + (i / 2) * 86), Vector2(hw, 78))
		if r.end.y > rp.end.y - 6:
			_lisaa = true
			continue
		if r.position.y < rp.position.y:
			continue
		_ending_card(r, hl[i])


## Loppu- tai hetkikortti: löydetty nimellä, kerroilla, päivällä ja kuvauksella; löytämätön ???.
func _ending_card(r: Rect2, it) -> void:
	var font := ThemeDB.fallback_font
	if it == null:
		MG.box(self, r, Color(0.86, 0.84, 0.78), 8, 0, Color(0.7, 0.68, 0.62), 2)
		draw_string(font, r.position + Vector2(0, r.size.y * 0.6), "???", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Color(0.6, 0.58, 0.52))
		return
	MG.box(self, r, Color(1.0, 0.95, 0.75), 8, 3, Color(0.85, 0.6, 0.1), 2)
	if r.size.y < 62.0:
		# Matala kortti (monta onnellista loppua sivulla): tähti, nimi ja kerrat yhdellä rivillä, kuvaus vain kun mahtuu.
		var cy := r.position.y + minf(r.size.y * 0.5, 20.0)
		_star(Vector2(r.position.x + 16, cy), 8.0, Color(1.0, 0.8, 0.15))
		var cfs := 15
		while cfs > 11 and font.get_string_size(it.name, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x > r.size.x - 90:
			cfs -= 1
		draw_string(font, Vector2(r.position.x + 30, cy + 5), it.name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90, cfs, Color(0.35, 0.15, 0.05))
		draw_string(_hand, Vector2(r.end.x - 52, cy + 5), "× %d" % it.count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.2, 0.45, 0.2))
		if r.size.y >= 44.0:
			draw_string(_hand, Vector2(r.position.x + 12, cy + 22), it.desc, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 20, 11, INK)
		return
	_star(r.position + Vector2(18, 20), 10.0, Color(1.0, 0.8, 0.15))
	var fs := 16
	while fs > 11 and font.get_string_size(it.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 40:
		fs -= 1  # pitkä nimi pienemmällä, ettei katkea
	draw_string(font, r.position + Vector2(34, 25), it.name, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, fs, Color(0.35, 0.15, 0.05))
	draw_string(_hand, r.position + Vector2(12, 43), "× %d" % it.count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.2, 0.45, 0.2))
	var eka := ("ekan kerran päivänä %d" % it.day) if it.day > 0 else ""
	var es := 14
	while es > 9 and _hand.get_string_size(eka, HORIZONTAL_ALIGNMENT_LEFT, -1, es).x > r.size.x - 66:
		es -= 1  # kaksinumeroinen päivä ei katkea ("päivänä 1", kun oli 12)
	draw_string(_hand, r.position + Vector2(58, 43), eka, HORIZONTAL_ALIGNMENT_LEFT, -1, es, Color(0.45, 0.4, 0.35))
	var kuvaus := _wrap(it.desc, 12, r.size.x - 22, _hand)
	for i in mini(kuvaus.size(), 2):
		draw_string(_hand, r.position + Vector2(12, 58 + i * 14), kuvaus[i] + ("…" if i == 1 and kuvaus.size() > 2 else ""),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)


## Riskit-sivu: osiot (main.gd _rikos_riskit) vasemmalta sivulta oikealle; osiolla otsikko, valinnainen mittari 0–1
## ("mittari", punertuu täyttyessä) ja käsin kirjoitetut rivit.
func _draw_risks() -> void:
	var osiot: Array = _data.get("riskit", [])
	var font := ThemeDB.fallback_font
	var red := Color(0.45, 0.12, 0.08)
	var lp := _page(false)
	draw_string(font, Vector2(lp.position.x + 54, lp.position.y + 50), "Riskit", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	var pages := [lp, _page(true)]
	var pi := 0
	var y := lp.position.y + 84
	if osiot.is_empty():
		for l in _wrap("Ei velkoja, ei vihjeitä, ei huolia. Vielä.", 18, lp.size.x - 100, _hand):
			draw_string(_hand, Vector2(lp.position.x + 54, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
			y += 26
		return
	for d in osiot:
		var rivit: Array = d.get("rivit", [])
		var need := 34.0 + (26.0 if d.has("mittari") else 0.0) + 22.0 * rivit.size()
		if y + need > pages[pi].end.y - 16 and pi == 0:
			pi = 1
			y = pages[1].position.y + 50
		var pg: Rect2 = pages[pi]
		var x0 := pg.position.x + 54
		draw_string(font, Vector2(x0, y), String(d.get("otsikko", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, red)
		y += 12
		if d.has("mittari"):
			var v := clampf(float(d.mittari), 0.0, 1.0)
			var bar := Rect2(Vector2(x0, y), Vector2(pg.size.x - 120, 14))
			MG.box(self, bar, Color(0.88, 0.85, 0.76), 4, 0, Color(0.55, 0.45, 0.35), 1)
			if v > 0.0:
				MG.box(self, Rect2(bar.position, Vector2(bar.size.x * v, bar.size.y)), Color(0.85, 0.7, 0.2).lerp(Color(0.75, 0.15, 0.1), v), 4)
			y += 26
		y += 14
		for t in rivit:
			for l in _wrap(String(t), 16, pg.size.x - 100, _hand):
				if y > pg.end.y - 16:
					break
				draw_string(_hand, Vector2(x0, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, INK)
				y += 22
		y += 16


## Tahrat pelin tapaan: kahvikupin renkaat, oluttahrat roiskeineen, makkaran rasvatäplä ja sinappi. Paikat
## kiinteästä siemenestä, jotta tahrat pysyvät paikallaan; piirretään tekstin alle, ettei luettavuus kärsi.
func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, col.darkened(0.4), 1.5)
