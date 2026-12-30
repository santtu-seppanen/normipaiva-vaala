extends Control
## Reppu (R tai Tab): Normipäiväkirjan (journal.gd) "Reppu"-sivu. Vihko, välilehdet, otsikko, näppäimet ja tauko ovat
## päiväkirjan: tämä Control on sen lapsi ja piirtää vain sivut (viivat, kierrerenkaat ja käsiala samat kuin päiväkirjassa).
## Vasemmalla sivulla polaroid pelaajan 3D-hahmosta (kääntyy katsomaan hiirtä) ja käsin kirjoitetut tiedot: rahat ja
## tilanne, kauppalista, jemmat ja tarinan tehtävät. Oikealla sivulla SLOTS tavaran taskut 4 x 4 -ruudukossa (eväät mukaan
## lukien, T syö; ylimenevät näkyvät viimeisessä taskussa "+N"), esineet 16 x 16 pikselikuvakkeina lukumäärineen. Hiiren alla
## olevan tavaran nimi ja kuvaus kirjoitetaan ruudukon alle. Peli pysähtyy, kun reppu on auki.
## Sisältö kysytään pelistä: game.inventory_items() -> [{icon, name, count, desc, tint?, food?, use?}] ja
## game.inventory_info() -> {money, lines: [], list: [], tasks?: [], list_title?, lisa_title?, lisa_list?: []}.

const MG := preload("res://scripts/mg_draw.gd")
const SLOTS := 16
const COLS := 4
const SLOT := 72.0
const GAP := 8.0
const INK := MG.NOTE_INK
const RED := Color(0.45, 0.12, 0.08)  # otsikot kuten päiväkirjan luvut
const GREEN := Color(0.2, 0.45, 0.2)
const SLOT_PAPER := Color(0.93, 0.89, 0.78)
const PAPER_W := Color(0.99, 0.98, 0.94)  # polaroidin kehys
const PORTRAIT := Vector2(150, 190)
const Looks := preload("res://scripts/looks.gd")

var game: Node

var _items: Array = []  # tavarat ja eväät yhdessä rivissä
var _info := {}
var _book := Rect2()  # koko vihko
var _slots: Array[Rect2] = []
var _hover := -1
var _kotelo := false  # oikealla sivulla kasettikotelo taskujen tilalla (Walkman, headphones.gd)
var _kasetit: Array[Rect2] = []  # kotelon näkyvän puolen kasettien paikat sivulla
var _puoli := 0  # kotelon näkyvä puoli (24 kasettia puolella, pienellä ikkunalla vähemmän)
var _t := 0.0  # kelojen pyöriminen
var _icons := {}
var _pv: SubViewport  # hahmon muotokuva, rakennetaan ensimmäisellä avauksella
var _pchar: Node3D
var _ptex: TextureRect  # muotokuva omana lapsenaan: lineaarinen suodatus (muu reppu on pikseligrafiikkaa)
var _hand: SystemFont  # käsiala (sama kuin päiväkirjassa)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # pikselikuvakkeet teräviksi
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # päiväkirja välittää klikkaukset (_gui_input)
	_hand = SystemFont.new()
	_hand.font_names = PackedStringArray(["Bradley Hand", "Segoe Print", "Comic Sans MS", "Chalkboard SE", "Marker Felt",
		"Noteworthy", "sans-serif"])


## Klikkaus käytettävään tarvikkeeseen (it.use): syö tai juo (main.gd use_item).
func _gui_input(event: InputEvent) -> void:
	if not visible or game == null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _kotelo:
		_kotelo_klikkaus(get_local_mouse_position())
		accept_event()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _hover >= 0:
		var it = _slot_item(_hover)
		if it != null and it.get("use", "") != "":
			Sfx.nappi("valinta")
			if it.use == "kasetit":
				avaa_kotelo(true)
				accept_event()
				return
			game.use_item(it.use)
			_refresh()
			queue_redraw()
			accept_event()


## Päiväkirja näyttää tai piilottaa sivun (vihkon avaus ja tauko ovat päiväkirjan).
func show_page(on: bool, _page := "reppu") -> void:
	visible = on
	avaa_kotelo(false)
	if _pv != null:
		_kuva_paalle(on)
	if on:
		size = get_viewport_rect().size
		_ensure_portrait()
		_refresh()
	queue_redraw()


## Avaa tai sulkee vihkon reppusivulta (esim. testit): sama kuin I.
func toggle() -> void:
	if visible:
		game._journal.toggle()
	else:
		game._journal.open_at("reppu")


func _process(_delta: float) -> void:
	if visible:
		var h := -1
		var m := get_local_mouse_position()
		var ruudut := _kasetit if _kotelo else _slots
		for i in ruudut.size():
			if ruudut[i].has_point(m):
				h = i
		_look_at_mouse(m, _delta)
		if _kotelo and game.headphones.on:
			_t += _delta
			queue_redraw()
		if h != _hover:
			_hover = h
			if h >= 0 and (_kotelo or _slot_item(h) != null):
				Sfx.nappi("liike")
			queue_redraw()


func _refresh() -> void:
	var all: Array = game.inventory_items() if game != null else []
	# Tavarat ensin, eväät perään: sama yksi ruudukko.
	_items = all.filter(func(it): return not it.get("food", false)) + all.filter(func(it): return it.get("food", false))
	_info = game.inventory_info() if game != null else {}
	_book = MG.notebook_rect(size)
	var pg := MG.notebook_page(_book, true)
	var gw := COLS * SLOT + (COLS - 1) * GAP
	var gx := pg.position.x + 54.0 + (pg.size.x - 70.0 - gw) / 2.0
	_slots.clear()
	for c in SLOTS:
		_slots.append(Rect2(Vector2(gx + (c % COLS) * (SLOT + GAP), pg.position.y + 96.0 + (c / COLS) * (SLOT + GAP)), Vector2(SLOT, SLOT)))


# --- Piirto -------------------------------------------------------------------------

## Rivi sanojen kohdalta leveyteen w (jatkorivit sisennetään, ettei ne sekoitu uusiin kohtiin).
func _wrap(text: String, w: float, fs: int) -> Array:
	if text == "" or _hand.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= w:
		return [text]
	var out: Array = []
	var cur := ""
	for word in text.split(" "):
		var cand := word if cur == "" else cur + " " + word
		if cur != "" and _hand.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			out.append(cur)
			cur = "   " + word
		else:
			cur = cand
	out.append(cur)
	return out


func _draw() -> void:
	if not visible:
		return
	_refresh()
	_draw_left()
	if _kotelo:
		_draw_kotelo()
	else:
		_draw_right()


## Vasen sivu: polaroid ja käsin kirjoitetut tiedot (rahat, kauppalista, jemmat, tehtävät) viivojen päälle.
func _draw_left() -> void:
	var port := _portrait_rect()
	draw_rect(Rect2(port.position + Vector2(-4, -2), port.size + Vector2(20, 54)), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(port.position - Vector2(10, 10), port.size + Vector2(20, 54)), PAPER_W)
	draw_rect(port, Color(0.1, 0.11, 0.14))
	_draw_portrait(port)
	draw_string(_hand, Vector2(port.position.x + 4, port.end.y + 32), "Minä", HORIZONTAL_ALIGNMENT_LEFT, port.size.x, 20, INK)
	_tape(Vector2(port.get_center().x, port.position.y - 10), -4.0)
	var entries := _left_entries()
	var pg := MG.notebook_page(_book, false)
	var lay := left_layout(entries)
	var rh: float = lay.rh
	var max_rows: int = lay.max_rows
	for k: Dictionary in _left_kohdat(entries, rh):
		var e: Array = k.kohta
		var fs := _fs(e[1], rh)
		var x: float = k.x
		var row: int = k.rivi
		for l in k.rivit:
			if row >= max_rows:
				return
			var y0 := pg.position.y + 52.0 + row * rh
			if row == max_rows - 1 and int(lay.rows) > max_rows:  # loppu ei mahdu: kerrotaan se, ei katkaista hiljaa (V-344)
				draw_string(_hand, Vector2(pg.position.x + 54.0, y0 + 21.0 * rh / 30.0), loppu_teksti(int(lay.rows) - row),
					HORIZONTAL_ALIGNMENT_LEFT, pg.size.x - 70.0, fs, RED)
				return
			draw_string(_hand, Vector2(x if y0 >= port.end.y + 52.0 else maxf(x, port.end.x + 40.0), y0 + 21.0 * rh / 30.0), l,
				HORIZONTAL_ALIGNMENT_LEFT, pg.end.x - 16.0 - x, fs, e[2])
			row += 1


func loppu_teksti(rivit: int) -> String:
	return "… ja vielä %d riviä, ei mahdu tähän" % rivit


## Vasemman sivun kohdat [teksti, koko, väri].
func _left_entries() -> Array:
	var entries: Array = [["Rahaa %s mk" % _info.get("money", "0,00"), 22, RED]]
	for l in _info.get("lines", []):
		entries.append([str(l), 19, INK])
	var list: Array = _info.get("list", [])
	if not list.is_empty():
		entries.append(["", 19, INK])
		entries.append([str(_info.get("list_title", "Kauppalista")) + ":", 20, RED])
		for l in list:
			entries.append([str(l), 19, INK])
	# Santun lisähommat (main.gd inventory_info, vapaat pihahommat): oma punainen otsikko listan alla.
	var lisa: Array = _info.get("lisa_list", [])
	if not lisa.is_empty():
		entries.append([str(_info.get("lisa_title", "Lisähommat")) + ":", 20, RED])
		for l in lisa:
			entries.append([str(l), 19, INK])
	var tasks: Array = _info.get("tasks", [])
	if not tasks.is_empty():
		entries.append(["", 19, INK])
		entries.append(["Tehtävät", 20, RED])
		for t in tasks:
			entries.append([("✔ " if t[1] else "• ") + t[0], 19, GREEN if t[1] else INK])
	return entries


## Fonttikoko tiivistetylle riville: pienenee rivikorkeuden mukana, enintään 15 %.
func _fs(base: int, rh: float) -> int:
	return roundi(base * clampf(rh / 30.0, 0.85, 1.0))


## Vasemman sivun rivitys: {rh, rows, max_rows}. Rivikorkeus on 30 px, mutta jos kohdat eivät mahdu (Santun pitkä
## hommalista lisähommineen, arvostelut ja hermot), rivit tiivistetään (vähintään 22 px), ettei loppu katkea
## näkymättömiin. Jos sivu täyttyy silti, viimeinen rivi kertoo, montako riviä jäi pois (_draw_left). Testit
## (tools/testit/vapaat_kuvat.gd) tarkistavat, että tavalliset sisällöt mahtuvat: rows <= max_rows.
func left_layout(entries: Array = []) -> Dictionary:
	if entries.is_empty():
		entries = _left_entries()
	var pg := MG.notebook_page(_book, false)
	var tila := pg.size.y - 60.0
	var rh := 30.0
	var rows := _left_rows(entries, rh)
	for i in 4:
		var fit := tila / float(maxi(rows, 1))
		if fit >= rh or rh <= 22.0:
			break
		rh = maxf(22.0, floorf(fit * 10.0) / 10.0)
		rows = _left_rows(entries, rh)
	return {"rh": rh, "rows": rows, "max_rows": int(tila / rh)}


## Rivien määrä rivikorkeudella rh (polaroidin vieressä kapeampi kuten _draw_left).
func _left_rows(entries: Array, rh: float) -> int:
	var kohdat := _left_kohdat(entries, rh)
	return 0 if kohdat.is_empty() else int(kohdat[-1].rivi) + (kohdat[-1].rivit as Array).size()


## Vasemman sivun kohtien paikat: {kohta, rivi (ensimmäinen rivi), x, rivit (rivitetty teksti)}. Polaroidin vieressä teksti on
## kapeampi. Otsikko (punainen), jonka ensimmäinen kohta jäisi vasta kuvan alle, siirtyy sinne kohtiensa kanssa (V-344).
func _left_kohdat(entries: Array, rh: float) -> Array:
	var port := _portrait_rect()
	var pg := MG.notebook_page(_book, false)
	var alla := ceili((port.end.y - pg.position.y) / rh)  # ensimmäinen rivi kuvan alla
	var out := []
	var row := 0
	for i in entries.size():
		var e: Array = entries[i]
		var x := pg.position.x + 54.0
		if row < alla:
			var ots: bool = i > 0 and e[2] == RED and e[0] != "" and i + 1 < entries.size()
			if ots and row + _wrap(e[0], pg.end.x - 16.0 - port.end.x - 40.0, _fs(e[1], rh)).size() >= alla:
				row = alla
			else:
				x = port.end.x + 40.0
		var rivit: Array = [""]
		if e[0] != "":
			rivit = Array(_wrap(e[0], pg.end.x - 16.0 - x, _fs(e[1], rh)))
		out.append({"kohta": e, "rivi": row, "x": x, "rivit": rivit})
		row += rivit.size()
	return out


## Kasettikotelo auki tai takaisin taskuihin. Kotelon ollessa auki Walkman soi, vaikka peli on tauolla: biisin kuulee heti.
func avaa_kotelo(on: bool) -> void:
	_kotelo = on
	_hover = -1
	if game != null and game.headphones != null:
		game.headphones.kuuntelu = on
		if on:  # auki siltä puolelta, jolla soittimen kasetti on
			_puoli = maxi(0, game.headphones._idx) / _puolen_rivit() / 2
	queue_redraw()


## Kasettirivejä kotelon puolella: rivi on vähintään 24 px korkea, jotta nimen voi lukea.
func _puolen_rivit() -> int:
	return clampi(int((MG.notebook_page(MG.notebook_rect(size), true).size.y - 222.0) / 24.0), 1, 12)


## Kotelosivun paikat: soitin ylhäällä, kotelon näkyvän puolen kasetit kahdessa palstassa ("alku" = ensimmäisen numero),
## alhaalla paluu ja kotelon kääntö (tyhjä Rect2, jos kaikki mahtuvat yhdelle puolelle).
func kotelo_paikat() -> Dictionary:
	var pg := MG.notebook_page(MG.notebook_rect(size), true)
	var x := pg.position.x + 54.0
	var w := pg.size.x - 70.0
	var y0 := pg.position.y + 182.0
	var alas := pg.end.y - 40.0
	var n: int = game.headphones.lista.size()
	var riveja := _puolen_rivit()
	var puolia := maxi(1, ceili(n / (riveja * 2.0)))
	_puoli = posmod(_puoli, puolia)
	var alku := _puoli * riveja * 2
	var rh := minf(34.0, (alas - y0) / riveja)
	var out: Array[Rect2] = []
	for i in mini(n - alku, riveja * 2):
		out.append(Rect2(Vector2(x + floorf(i / float(riveja)) * (w / 2.0 + 3.0), y0 + (i % riveja) * rh), Vector2(w / 2.0 - 3.0, rh - 3.0)))
	return {"kasetit": out, "alku": alku, "puolia": puolia, "soitin": Rect2(Vector2(x, pg.position.y + 84.0), Vector2(150.0, 88.0)),
		"takaisin": Rect2(Vector2(x, pg.end.y - 36.0), Vector2(w / 2.0 - 3.0, 28.0)),
		"kaanna": Rect2(Vector2(x + w / 2.0 + 3.0, pg.end.y - 36.0), Vector2(w / 2.0 - 3.0, 28.0)) if puolia > 1 else Rect2()}


func _kotelo_klikkaus(m: Vector2) -> void:
	var k := kotelo_paikat()
	var hp: Node = game.headphones
	if (k.takaisin as Rect2).has_point(m):
		Sfx.nappi("valinta")
		avaa_kotelo(false)
		return
	if (k.kaanna as Rect2).has_point(m):
		Sfx.nappi("valinta")
		_puoli += 1
		_hover = -1
		queue_redraw()
		return
	if (k.soitin as Rect2).has_point(m):
		Sfx.nappi("valinta")
		hp.toggle()
	for i in k.kasetit.size():
		if (k.kasetit[i] as Rect2).has_point(m):
			Sfx.nappi("valinta")
			hp.vaihda(k.alku + i)
	queue_redraw()


## Kasettikotelo oikealla sivulla: Walkman kasetteineen, sen vieressä biisi, alla kaikki kasetit etiketteineen.
func _draw_kotelo() -> void:
	var pg := MG.notebook_page(_book, true)
	var k := kotelo_paikat()
	_kasetit = k.kasetit
	var hp: Node = game.headphones
	var x := pg.position.x + 54.0
	draw_string(_hand, Vector2(x, pg.position.y + 73.0), "Kasettikotelo, %d kasettia" % hp.lista.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, RED)
	var s: Rect2 = k.soitin
	MG.box(self, s, Color(0.16, 0.27, 0.5), 9, 5, MG.OUTLINE, 2)
	MG.grad_rect(self, Rect2(s.position + Vector2(5, 4), Vector2(s.size.x - 10, 13)), Color(0.82, 0.84, 0.87), Color(0.6, 0.62, 0.66))
	draw_string(ThemeDB.fallback_font, s.position + Vector2(9, 14.5), "WALKMAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.12, 0.16, 0.3))
	draw_circle(s.position + Vector2(s.size.x - 12, 10), 2.5, Color(1.0, 0.25, 0.2) if hp.on else Color(0.35, 0.1, 0.1))
	var ikkuna := Rect2(s.position + Vector2(21, 23), Vector2(108, 58))
	draw_rect(ikkuna.grow(3), Color(0.05, 0.07, 0.12))
	var nyt: Dictionary = hp.kasetti()
	var tx := s.end.x + 16.0
	var tw := pg.end.x - 16.0 - tx
	if nyt.is_empty():
		draw_string(_hand, Vector2(tx, s.position.y + 24.0), "Soitin on tyhjä.", HORIZONTAL_ALIGNMENT_LEFT, tw, 19, INK)
		draw_string(_hand, Vector2(tx, s.position.y + 50.0), "Valitse kasetti.", HORIZONTAL_ALIGNMENT_LEFT, tw, 19, INK)
	else:
		MG.kasetti(self, ikkuna, nyt.nimi, nyt.vari, _t * 2.4, _hand)
		var y := s.position.y + 20.0
		for l: String in _wrap(nyt.nimi, tw, 20).slice(0, 2):
			draw_string(_hand, Vector2(tx, y), l, HORIZONTAL_ALIGNMENT_LEFT, tw, 20, RED)
			y += 23.0
		draw_string(_hand, Vector2(tx, y), nyt.esittaja, HORIZONTAL_ALIGNMENT_LEFT, tw, 16, INK)
		draw_string(_hand, Vector2(tx, s.end.y - 2.0), "Soi. Klikkaa soitinta: seis" if hp.on else "Seis. Klikkaa soitinta: soita", HORIZONTAL_ALIGNMENT_LEFT, tw, 16, GREEN)
	for i in _kasetit.size():
		var r := _kasetit[i]
		var kas: Dictionary = hp.lista[k.alku + i]
		var valittu: bool = k.alku + i == hp._idx
		draw_colored_polygon(_round_poly(r, 5.0), Color(1.0, 0.92, 0.45, 0.75) if i == _hover else (Color(0.85, 0.93, 0.75) if valittu else SLOT_PAPER))
		var h := r.size.y - 4.0
		MG.kasetti(self, Rect2(r.position + Vector2(3, 2), Vector2(h * 1.6, h)), "", kas.vari)
		var fs := 16
		var lev := r.size.x - h * 1.6 - 12.0
		while fs > 10 and _hand.get_string_size(kas.nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > lev:
			fs -= 1
		draw_string(_hand, r.position + Vector2(h * 1.6 + 9.0, r.size.y / 2.0 + fs * 0.35), kas.nimi, HORIZONTAL_ALIGNMENT_LEFT, lev, fs, GREEN if valittu else INK)
	var tk: Rect2 = k.takaisin
	draw_string(_hand, tk.position + Vector2(0, 20), "← Takaisin reppuun", HORIZONTAL_ALIGNMENT_LEFT, tk.size.x, 19, GREEN)
	if k.puolia > 1:
		var kn: Rect2 = k.kaanna
		draw_string(_hand, kn.position + Vector2(0, 20), "Käännä kotelo %d/%d →" % [_puoli + 1, k.puolia], HORIZONTAL_ALIGNMENT_RIGHT, kn.size.x, 19, GREEN)


## Oikea sivu: taskut ruudukossa ja hiiren alla olevan tavaran selitys käsialalla ruudukon alla.
func _draw_right() -> void:
	var pg := MG.notebook_page(_book, true)
	var n := _items.size()
	var x := pg.position.x + 54.0
	draw_string(_hand, Vector2(x, pg.position.y + 73.0), "Reppu %d / %d" % [mini(n, SLOTS), SLOTS], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, RED)
	if n > SLOTS:
		draw_string(_hand, Vector2(x + 190.0, pg.position.y + 73.0), "pullottaa, kaikki ei mahdu!", HORIZONTAL_ALIGNMENT_LEFT,
			pg.size.x - 250.0, 18, Color(0.7, 0.25, 0.1))
	for i in _slots.size():
		_draw_slot(_slots[i], _slot_item(i), i == _hover)
	if n > SLOTS:
		var chip := Rect2(_slots[SLOTS - 1].end - Vector2(52, SLOT - 6.0), Vector2(46, 26))
		draw_rect(chip, Color(MG.PAPER, 0.95))
		draw_rect(chip, Color(RED, 0.7), false, 1.5)
		draw_string(_hand, chip.position + Vector2(0, 20), "+%d" % (n - SLOTS + 1), HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 20, RED)
	var y := _slots[SLOTS - 1].end.y + 40.0
	var it = _slot_item(_hover) if _hover >= 0 else null
	if it == null:
		draw_string(_hand, Vector2(x, y), "Vie hiiri tavaran päälle.", HORIZONTAL_ALIGNMENT_LEFT, pg.size.x - 70.0, 19, INK.lightened(0.5))
		return
	draw_string(_hand, Vector2(x, y), str(it.name), HORIZONTAL_ALIGNMENT_LEFT, pg.size.x - 70.0, 22, RED)
	y += 30.0
	var rows: Array = []
	if it.get("desc", "") != "":
		for d in str(it.desc).split("\n"):
			rows.append_array(_wrap(d, pg.size.x - 80.0, 19))
	for l in rows:
		if y > pg.end.y - 14.0:
			break
		draw_string(_hand, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, pg.size.x - 70.0, 19, INK)
		y += 26.0
	if it.get("use", "") != "" and y <= pg.end.y - 14.0:
		draw_string(_hand, Vector2(x, y), "Klikkaa: %s" % it.get("use_label", "käytä"), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, GREEN)


## Tasku: vihkoon piirretty ruutu (ääriviiva, paperin sävy); esine pikselikuvakkeena, määrä käsialalla oikeassa alakulmassa.
func _draw_slot(r: Rect2, it: Variant, hover: bool) -> void:
	var pp := _round_poly(r, 10.0)
	draw_colored_polygon(pp, Color(1.0, 0.92, 0.45, 0.75) if hover else SLOT_PAPER)
	var closed := pp.duplicate()
	closed.append(pp[0])
	draw_polyline(closed, Color(INK, 0.75 if it != null else 0.35), 2.0, true)
	if it == null:
		return
	draw_texture_rect(_icon(it.icon, it.get("tint", Color.WHITE)), r.grow(-14.0), false)
	var n: int = it.get("count", 1)
	if n > 1:
		var s := "×%d" % n
		var tw := _hand.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_string(_hand, r.end - Vector2(tw + 8.0, 8.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	if it.get("food", false):
		draw_string(_hand, r.position + Vector2(8, 22), "T", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GREEN)


func _tape(c: Vector2, tilt_deg: float) -> void:
	draw_set_transform(c, deg_to_rad(tilt_deg), Vector2.ONE)
	draw_rect(Rect2(-45, -11, 90, 22), Color(0.95, 0.95, 0.9, 0.7))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Viimeinen tasku täyden repun kohdalla: "pohjalla" olevat tavarat nimeltä (eväät saa silti T-valikosta).
func _slot_item(i: int) -> Variant:
	if i == SLOTS - 1 and _items.size() > SLOTS:
		var names: Array[String] = []
		for k in range(SLOTS - 1, _items.size()):
			names.append("%s%s" % [_items[k].name, (" ×%d" % _items[k].count) if _items[k].get("count", 1) > 1 else ""])
		var rows: Array[String] = []
		for k in range(0, names.size(), 4):
			rows.append(", ".join(names.slice(k, k + 4)))
		return {"icon": _items[i].icon, "name": "Repun pohjalla %d tavaraa" % names.size(), "desc": "\n".join(rows),
			"count": 1}
	return _items[i] if i < _items.size() else null


## Pyöristetty suorakulmio monikulmiona (piirto ja raitojen leikkaus).
func _round_poly(r: Rect2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	rad = minf(rad, minf(r.size.x, r.size.y) / 2.0)
	var cs := [[r.end - Vector2(rad, rad), 0.0], [Vector2(r.position.x + rad, r.end.y - rad), PI / 2.0],
		[r.position + Vector2(rad, rad), PI], [Vector2(r.end.x - rad, r.position.y + rad), PI * 1.5]]
	for c in cs:
		for k in 7:
			out.append(c[0] + Vector2.from_angle(c[1] + k * (PI / 2.0) / 6.0) * rad)
	return out


## Selaimen lataus (main.gd _piirra_piha): hahmokuva piirtyy jo latausruudun takana. Sen varjostimet ovat omia (ei usvaa eikä
## varjoja), ja ilman tätä repun ensimmäinen avaus jumitti pelin (Windows 3–6 s).
func lammita(paalla: bool) -> void:
	_ensure_portrait()
	_kuva_paalle(paalla)


func _kuva_paalle(on: bool) -> void:
	_pv.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	_pchar.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_DISABLED


func _portrait_rect() -> Rect2:
	return Rect2(MG.notebook_page(_book, false).position + Vector2(72, 44), PORTRAIT)  # vasemman sivun vasen yläkulma


## Pelaajan hahmo samasta mallista kuin pelissä: oma 3D-maailma, kamera, valot ja lepoanimaatio.
func _ensure_portrait() -> void:
	if _pv != null:
		return
	_pv = SubViewport.new()
	_pv.own_world_3d = true
	_pv.msaa_3d = Viewport.MSAA_4X
	_pv.size = Vector2i(PORTRAIT * 2.0)  # tarkempi kuva, piirretään puoleen kokoon
	_pv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_pv)
	var root := Node3D.new()
	_pv.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.1, 0.11, 0.14)  # ruudun tumma tausta (läpinäkyvä tausta estäisi ihon SSS:n)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, 35, 0)
	key.light_energy = 1.3
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 0.6
	rim.light_color = Color(0.7, 0.85, 1.0)
	root.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0.95, 3.75)
	cam.rotation_degrees = Vector3(-2, 0, 0)
	root.add_child(cam)
	cam.current = true
	_pchar = Looks.make(root, Looks.player())
	Looks.add_cap(_pchar)
	_pchar.rotation.y = PI  # kasvot -Z:aan: käännetään kameraa kohti
	_pchar.play("Idle")
	_ptex = TextureRect.new()
	_ptex.texture = _pv.get_texture()
	_ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ptex.stretch_mode = TextureRect.STRETCH_SCALE
	_ptex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ptex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ptex)


## Hahmo kääntää vartaloa ja päätä hiiren suuntaan (Minecraftin inventaarion tapaan).
func _look_at_mouse(m: Vector2, delta: float) -> void:
	if _pchar == null:
		return
	var r := _portrait_rect()
	var c := r.get_center() + Vector2(0, -r.size.y * 0.3)
	var yaw := clampf((m.x - c.x) / 400.0, -0.7, 0.7)
	var pitch := clampf((m.y - c.y) / 500.0, -0.4, 0.4)
	_pchar.rotation.y = lerp_angle(_pchar.rotation.y, PI + yaw * 0.6, 1.0 - exp(-8.0 * delta))
	_pchar.set_override("Head", Vector3.UP, yaw * 0.7)
	_pchar.set_override("neck_01", Vector3.RIGHT, pitch)


func _draw_portrait(r: Rect2) -> void:
	if _ptex != null:
		_ptex.position = r.position
		_ptex.size = r.size


# --- Pikselikuvakkeet (16 x 16) ------------------------------------------------------

func _icon(id: String, tint: Color) -> Texture2D:
	var key := "%s:%s" % [id, tint.to_html()]
	if _icons.has(key):
		return _icons[key]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_paint(img, id, tint)
	_outline(img)
	var tex := ImageTexture.create_from_image(img)
	_icons[key] = tex
	return tex


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < 16 and yy < 16:
				img.set_pixel(xx, yy, c)


static func _c(img: Image, cx: float, cy: float, rad: float, c: Color) -> void:
	for yy in 16:
		for xx in 16:
			if Vector2(xx + 0.5 - cx, yy + 0.5 - cy).length() <= rad:
				img.set_pixel(xx, yy, c)


## Tumma ääriviiva läpinäkyviin naapureihin ja varjostus oikeaan alareunaan (Minecraft-tyyli).
static func _outline(img: Image) -> void:
	var src := img.duplicate() as Image
	for y in 16:
		for x in 16:
			var c := src.get_pixel(x, y)
			if c.a > 0.0:
				var rn := x < 15 and src.get_pixel(x + 1, y).a == 0.0
				var bn := y < 15 and src.get_pixel(x, y + 1).a == 0.0
				if rn or bn:
					img.set_pixel(x, y, c.darkened(0.35))
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < 16 and n.y < 16 and src.get_pixel(n.x, n.y).a > 0.0:
					img.set_pixel(x, y, Color(0.1, 0.08, 0.06, 0.9))
					break


static func _paint(img: Image, id: String, tint: Color) -> void:
	match id:
		"walkman":  # sinihopeinen soitin, ikkunassa kasetin kelat, oranssit kuulokkeet ja johto
			_r(img, 3, 0, 8, 1, Color(0.7, 0.72, 0.75))
			_r(img, 2, 1, 1, 2, Color(0.7, 0.72, 0.75))
			_r(img, 11, 1, 1, 2, Color(0.7, 0.72, 0.75))
			_r(img, 1, 2, 3, 3, Color(0.95, 0.45, 0.12))
			_r(img, 10, 2, 3, 3, Color(0.95, 0.45, 0.12))
			_r(img, 13, 3, 1, 4, Color(0.12, 0.12, 0.14))
			_r(img, 3, 6, 11, 9, Color(0.16, 0.27, 0.5))
			_r(img, 3, 6, 11, 2, Color(0.8, 0.82, 0.86))
			_r(img, 5, 9, 7, 4, Color(0.08, 0.09, 0.12))
			_r(img, 6, 10, 2, 2, Color(0.92, 0.92, 0.88))
			_r(img, 9, 10, 2, 2, Color(0.92, 0.92, 0.88))
			_r(img, 12, 13, 1, 1, Color(1.0, 0.3, 0.2))
		"kuulokkeet":  # Valcon kuulokkeet: musta panta ja punaiset kupit
			_r(img, 4, 2, 8, 1, Color(0.12, 0.12, 0.14))
			_r(img, 3, 3, 1, 2, Color(0.12, 0.12, 0.14))
			_r(img, 12, 3, 1, 2, Color(0.12, 0.12, 0.14))
			_r(img, 2, 5, 2, 5, Color(0.12, 0.12, 0.14))
			_r(img, 12, 5, 2, 5, Color(0.12, 0.12, 0.14))
			_r(img, 1, 8, 4, 6, Color(0.75, 0.1, 0.1))
			_r(img, 11, 8, 4, 6, Color(0.75, 0.1, 0.1))
			_r(img, 2, 9, 1, 3, Color(0.95, 0.5, 0.45))
			_r(img, 12, 9, 1, 3, Color(0.95, 0.5, 0.45))
		"puhelin":  # Vanha kännykkä: petrooli runko, antennin nysä, vihreä näyttö ja näppäimet
			_r(img, 4, 0, 2, 3, Color(0.1, 0.12, 0.13))
			_r(img, 4, 2, 8, 13, Color(0.16, 0.28, 0.32))
			_r(img, 5, 3, 6, 1, Color(0.3, 0.45, 0.5))
			_r(img, 5, 4, 6, 4, Color(0.55, 0.6, 0.6))
			_r(img, 6, 5, 4, 2, Color(0.62, 0.78, 0.42))
			for ky in [9, 11, 13]:
				for kx in [5, 7, 9]:
					_r(img, kx, ky, 1, 1, Color(0.85, 0.87, 0.82))
		"kirja":  # Pikkukaupungin unelmia: tummanvihreä kangaskansi, kultainen nimiö, sivujen reuna ja kirjaston tarra selässä
			_r(img, 4, 1, 10, 14, Color(0.95, 0.93, 0.86))
			_r(img, 3, 1, 10, 14, Color(0.13, 0.3, 0.22))
			_r(img, 3, 1, 10, 1, Color(0.25, 0.45, 0.35))
			_r(img, 3, 1, 1, 14, Color(0.07, 0.18, 0.12))
			_r(img, 5, 4, 6, 1, Color(0.92, 0.78, 0.35))
			_r(img, 6, 6, 4, 1, Color(0.92, 0.78, 0.35))
			_r(img, 5, 9, 6, 2, Color(0.92, 0.78, 0.35))
			_r(img, 3, 12, 2, 2, Color(0.98, 0.98, 0.95))
		"tt_kortti":  # Titty Twisterin kanta-asiakaskortti: pinkki kortti, käärme kiemurana ja punainen huulijälki
			_r(img, 1, 3, 14, 10, Color(0.55, 0.05, 0.25))
			_r(img, 2, 4, 12, 8, Color(0.95, 0.35, 0.6))
			_r(img, 2, 4, 12, 1, Color(1.0, 0.6, 0.78))
			_r(img, 3, 6, 4, 1, Color(0.98, 0.94, 0.8))
			_r(img, 3, 7, 1, 2, Color(0.98, 0.94, 0.8))
			_r(img, 3, 9, 4, 1, Color(0.98, 0.94, 0.8))
			_r(img, 6, 8, 1, 1, Color(0.98, 0.94, 0.8))
			_r(img, 9, 7, 2, 1, Color(0.8, 0.02, 0.08))
			_r(img, 12, 7, 1, 1, Color(0.8, 0.02, 0.08))
			_r(img, 8, 8, 6, 1, Color(0.8, 0.02, 0.08))
			_r(img, 9, 9, 4, 1, Color(0.65, 0.0, 0.06))
		"lappu":  # Santun heippalappu: keltainen muistilappu, teippi ja ruskeat kynärivit (note.gd)
			_r(img, 2, 3, 12, 12, Color(1.0, 0.93, 0.5))
			_r(img, 2, 14, 12, 1, Color(0.85, 0.75, 0.32))
			_r(img, 13, 3, 1, 12, Color(0.88, 0.78, 0.36))
			_r(img, 6, 1, 4, 3, Color(0.93, 0.93, 0.88, 0.85))
			_r(img, 4, 5, 5, 1, Color(0.16, 0.18, 0.42))
			for k in 3:
				_r(img, 4, 8 + k * 2, 8 - k * 2, 1, Color(0.5, 0.26, 0.08))
			_r(img, 8, 13, 4, 1, Color(0.16, 0.18, 0.42))
		"esite":  # työvoimatoimiston kurssiesite: taitettu valkoinen paperi, sininen otsake ja pieni näyttöpääte
			_r(img, 3, 2, 10, 13, Color(0.96, 0.96, 0.93))
			_r(img, 8, 2, 1, 13, Color(0.8, 0.8, 0.76))
			_r(img, 3, 2, 10, 3, Color(0.15, 0.3, 0.65))
			_r(img, 4, 7, 4, 3, Color(0.86, 0.83, 0.74))
			_r(img, 5, 8, 2, 1, Color(0.0, 0.5, 0.5))
			_r(img, 4, 11, 3, 1, Color(0.86, 0.83, 0.74))
			for k in 3:
				_r(img, 9, 7 + k * 2, 3, 1, Color(0.45, 0.45, 0.5))
		"todistus":  # kurssitodistus: kermanvalkoinen arkki, viivat, allekirjoitus ja punainen leima
			_r(img, 2, 2, 12, 13, Color(0.98, 0.96, 0.88))
			_r(img, 2, 2, 12, 1, Color(0.7, 0.6, 0.4))
			_r(img, 2, 14, 12, 1, Color(0.7, 0.6, 0.4))
			_r(img, 5, 4, 6, 1, Color(0.5, 0.12, 0.1))
			for k in 3:
				_r(img, 4, 7 + k * 2, 8, 1, Color(0.55, 0.5, 0.42))
			_r(img, 3, 11, 3, 3, Color(0.78, 0.14, 0.1))
			_r(img, 8, 12, 4, 1, Color(0.15, 0.2, 0.55))
		"matkaopas":  # taskuopas: punainen kangaskansi, valkoinen sivureuna ja kultainen kompassiruusu
			_r(img, 3, 1, 10, 14, Color(0.98, 0.95, 0.86))
			_r(img, 2, 1, 10, 14, Color(0.72, 0.17, 0.14))
			_r(img, 2, 1, 10, 1, Color(0.88, 0.35, 0.3))
			_r(img, 2, 1, 1, 14, Color(0.5, 0.1, 0.08))
			_r(img, 7, 4, 1, 7, Color(0.95, 0.78, 0.25))
			_r(img, 4, 7, 7, 1, Color(0.95, 0.78, 0.25))
			_r(img, 6, 6, 3, 3, Color(0.95, 0.78, 0.25))
			_r(img, 7, 4, 1, 1, Color(1.0, 0.95, 0.7))
			_r(img, 7, 7, 1, 1, Color(0.5, 0.1, 0.08))
			_r(img, 4, 12, 6, 1, Color(0.95, 0.78, 0.25))
		"laake_panadol", "laake_burana", "laake_panacod", "laake_tramal":  # lääkepakkaus: vaalea laatikko ja värikaista
			var band: Color = {"laake_panadol": Color(0.8, 0.15, 0.15), "laake_burana": Color(0.15, 0.35, 0.75),
				"laake_panacod": Color(0.15, 0.55, 0.4), "laake_tramal": Color(0.9, 0.55, 0.1)}[id]
			_r(img, 3, 2, 10, 13, Color(0.94, 0.94, 0.9))
			_r(img, 3, 2, 10, 5 if id != "laake_panadol" else 3, band)
			if id == "laake_panadol":
				_r(img, 3, 9, 10, 3, band)
			_r(img, 5, 10 if id != "laake_panadol" else 7, 6, 1, Color(0.4, 0.4, 0.45))
			if id == "laake_tramal":  # kolmiomerkki
				_r(img, 7, 9, 2, 1, Color(0.1, 0.1, 0.1))
				_r(img, 6, 10, 4, 1, Color(0.1, 0.1, 0.1))
				_r(img, 5, 11, 6, 1, Color(0.1, 0.1, 0.1))
			_r(img, 12, 3, 1, 11, Color(0.75, 0.75, 0.7))
		"laake_opiaatti":  # läpipainoliuska: valkoiset tabletit hopeassa
			_r(img, 2, 2, 12, 12, Color(0.78, 0.8, 0.84))
			for k in 6:
				_c(img, 5.0 + 6.0 * (k % 2), 4.5 + 3.5 * (k / 2), 1.4, Color(0.97, 0.97, 0.95))
			_r(img, 2, 13, 12, 1, Color(0.5, 0.52, 0.58))
		"laake_perv":  # minigrip-pussi ja sinertävät kiteet
			_r(img, 3, 2, 10, 13, Color(0.88, 0.93, 0.95))
			_r(img, 3, 4, 10, 1, Color(0.8, 0.2, 0.25))
			for k in 4:
				_r(img, 5 + (k % 2) * 4, 7 + (k / 2) * 4, 2, 2, Color(0.55, 0.85, 1.0))
		"kumisaappaat":  # vihreä kumisaapas sivulta: varsi, kärki eteen, vaalea pohja ja suun reunus
			var g := Color(0.17, 0.42, 0.19)
			_r(img, 4, 2, 6, 1, Color(0.75, 0.78, 0.7))  # suun reunus
			_r(img, 4, 3, 6, 8, g)  # varsi
			_r(img, 5, 3, 1, 8, g.lightened(0.25))  # kiilto
			_r(img, 4, 10, 10, 3, g)  # jalkaosa, kärki eteen
			_r(img, 11, 10, 3, 1, g.lightened(0.15))
			_r(img, 3, 13, 12, 2, Color(0.93, 0.9, 0.82))  # pohja
			_r(img, 3, 9, 1, 4, g.darkened(0.3))  # kantaraita
		"klaffipoyta":  # taitettu pöytä: ruskea levy ja teräsjalat
			_r(img, 3, 2, 10, 12, Color(0.62, 0.45, 0.26))
			_r(img, 3, 7, 10, 1, Color(0.4, 0.28, 0.15))
			_r(img, 5, 3, 1, 11, Color(0.6, 0.62, 0.66))
			_r(img, 10, 3, 1, 11, Color(0.6, 0.62, 0.66))
			_r(img, 3, 9, 10, 1, Color(0.9, 0.5, 0.1))
		"kalja":
			_r(img, 7, 1, 2, 1, Color(0.9, 0.75, 0.2))
			_r(img, 7, 2, 2, 3, Color(0.42, 0.22, 0.06))
			_r(img, 6, 5, 4, 1, Color(0.42, 0.22, 0.06))
			_r(img, 5, 6, 6, 9, Color(0.42, 0.22, 0.06))
			_r(img, 5, 8, 6, 3, Color(0.95, 0.85, 0.3))
			_r(img, 7, 9, 2, 1, Color(0.7, 0.1, 0.1))
			_r(img, 6, 6, 1, 2, Color(0.75, 0.5, 0.25))
			_r(img, 6, 11, 1, 3, Color(0.75, 0.5, 0.25))
		"kymppikassi":  # valkoinen muovikassi, kahvat ja ruskeiden pullojen kaulat (pillurallin kymppikassi)
			for k in 5:
				_r(img, 3 + k * 2, 2, 1, 4, Color(0.42, 0.22, 0.06))
				_r(img, 3 + k * 2, 1, 1, 1, Color(0.9, 0.75, 0.2))
			_r(img, 2, 5, 12, 10, Color(0.94, 0.94, 0.92))
			_r(img, 2, 5, 12, 1, Color(0.8, 0.8, 0.78))
			_r(img, 3, 3, 1, 3, Color(0.85, 0.85, 0.82))
			_r(img, 12, 3, 1, 3, Color(0.85, 0.85, 0.82))
			_r(img, 4, 9, 8, 3, Color(0.85, 0.15, 0.12))
			_r(img, 2, 14, 12, 1, Color(0.7, 0.7, 0.68))
		"reppu":  # punainen koulureppu: pyöreä kansi, solki, etutasku vetoketjuineen ja kantolenkki (#56 Tiinan reppu)
			_r(img, 7, 1, 2, 2, Color(0.12, 0.12, 0.14))
			_r(img, 4, 3, 8, 3, Color(0.82, 0.2, 0.18))
			_r(img, 3, 5, 10, 10, Color(0.72, 0.13, 0.12))
			_r(img, 3, 14, 10, 1, Color(0.42, 0.08, 0.07))
			_r(img, 7, 6, 2, 1, Color(0.1, 0.1, 0.1))
			_r(img, 5, 9, 6, 4, Color(0.62, 0.11, 0.1))
			_r(img, 5, 9, 6, 1, Color(0.1, 0.1, 0.1))
			_r(img, 10, 9, 1, 2, Color(0.8, 0.8, 0.78))
		"baretti":  # tummanvihreä baretti vinosti, nahkareunus ja sinivalkoinen kokardi
			_r(img, 3, 6, 10, 4, Color(0.18, 0.24, 0.14))
			_r(img, 4, 5, 9, 1, Color(0.24, 0.31, 0.19))
			_r(img, 2, 9, 12, 2, Color(0.14, 0.19, 0.11))
			_r(img, 3, 11, 10, 1, Color(0.1, 0.08, 0.06))
			_r(img, 5, 8, 2, 2, Color(0.93, 0.93, 0.9))
			_r(img, 5, 8, 1, 1, Color(0.1, 0.25, 0.6))
		"kahvi":  # kaksi pahvimukia: valkoinen, ruskea raita ja muovikansi
			for x0 in [2, 9]:
				_r(img, x0, 4, 5, 1, Color(0.85, 0.85, 0.82))
				_r(img, x0, 5, 5, 9, Color(0.96, 0.95, 0.92))
				_r(img, x0, 8, 5, 2, Color(0.55, 0.33, 0.18))
				_r(img, x0 + 1, 2, 1, 2, Color(0.9, 0.9, 0.9, 0.6))
		"viina":
			_r(img, 7, 1, 2, 1, Color(0.85, 0.1, 0.1))
			_r(img, 7, 2, 2, 3, Color(0.8, 0.88, 0.9))
			_r(img, 6, 5, 4, 1, Color(0.8, 0.88, 0.9))
			_r(img, 5, 6, 6, 9, Color(0.8, 0.88, 0.9))
			_r(img, 5, 8, 6, 4, Color(0.95, 0.95, 0.88))
			_r(img, 6, 9, 4, 1, Color(0.1, 0.25, 0.6))
			_r(img, 6, 6, 1, 2, Color(1, 1, 1))
			_r(img, 6, 12, 1, 2, Color(1, 1, 1))
		"kanisteri":
			_r(img, 3, 5, 10, 10, Color(0.9, 0.9, 0.85))
			_r(img, 4, 2, 5, 1, Color(0.6, 0.6, 0.6))
			_r(img, 4, 3, 1, 2, Color(0.6, 0.6, 0.6))
			_r(img, 8, 3, 1, 2, Color(0.6, 0.6, 0.6))
			_r(img, 10, 3, 2, 2, Color(0.8, 0.15, 0.1))
			_r(img, 4, 8, 8, 5, Color(0.85, 0.88, 0.9))
			_r(img, 5, 9, 6, 1, Color(0.1, 0.1, 0.1))
			_r(img, 5, 11, 4, 1, Color(0.1, 0.1, 0.1))
			_r(img, 4, 6, 1, 8, Color(1, 1, 1))
		"makkara", "makkara_valmis":
			var col := Color(0.88, 0.45, 0.42) if id == "makkara" else Color(0.5, 0.26, 0.12)
			for i in 8:
				_c(img, 3.5 + i * 1.3, 12.5 - i * 1.3, 2.2, col)
			_c(img, 5.5, 10.0, 0.8, col.lightened(0.3))
			if id == "makkara_valmis":
				for i in 3:
					_r(img, 5 + i * 3, 10 - i * 3, 2, 1, Color(0.2, 0.1, 0.05))
		"tulitikut":
			_r(img, 2, 6, 12, 7, Color(0.15, 0.3, 0.7))
			_r(img, 2, 6, 12, 2, Color(0.95, 0.8, 0.2))
			for i in 4:
				_r(img, 4 + i * 2, 3, 1, 3, Color(0.9, 0.8, 0.55))
				_r(img, 4 + i * 2, 2, 1, 1, Color(0.85, 0.1, 0.1))
		"suklaa":
			_r(img, 2, 4, 12, 9, Color(0.1, 0.2, 0.65))
			_r(img, 2, 8, 12, 1, Color(0.9, 0.75, 0.3))
			_r(img, 10, 4, 4, 4, Color(0.4, 0.2, 0.1))
			_r(img, 11, 5, 1, 1, Color(0.55, 0.3, 0.15))
			_r(img, 3, 5, 5, 1, Color(0.95, 0.95, 0.95))
		"hiiva", "turbohiiva":
			var col := Color(0.15, 0.25, 0.6) if id == "turbohiiva" else Color(0.85, 0.75, 0.35)
			_r(img, 3, 5, 10, 8, col)
			_r(img, 3, 5, 10, 2, col.lightened(0.3))
			_r(img, 5, 8, 6, 3, Color(0.95, 0.95, 0.9))
			if id == "turbohiiva":
				_r(img, 6, 9, 4, 1, Color(0.9, 0.2, 0.15))
		"laakelaukku":  # hoitajan lääkelaukku: ruskea nahka, kahva, messinkikehys ja -lukko, tumma pohja
			_r(img, 5, 1, 6, 1, Color(0.55, 0.33, 0.16))
			_r(img, 4, 2, 1, 2, Color(0.55, 0.33, 0.16))
			_r(img, 11, 2, 1, 2, Color(0.55, 0.33, 0.16))
			_r(img, 3, 4, 10, 1, Color(0.8, 0.64, 0.28))
			_r(img, 2, 5, 12, 9, Color(0.42, 0.24, 0.12))
			_r(img, 2, 5, 12, 2, Color(0.58, 0.36, 0.19))
			_r(img, 2, 13, 12, 2, Color(0.27, 0.15, 0.07))
			_r(img, 7, 6, 2, 2, Color(0.8, 0.64, 0.28))
			_r(img, 3, 9, 10, 1, Color(0.86, 0.74, 0.5))
			_r(img, 7, 10, 2, 3, Color(0.85, 0.15, 0.12))
			_r(img, 6, 11, 4, 1, Color(0.85, 0.15, 0.12))
		"drakkar":
			# Drakkar Noir: musta kulmikas pullo, hopeinen kaula ja suihkupää, hopeinen etiketti.
			_r(img, 6, 1, 4, 2, Color(0.75, 0.76, 0.8))
			_r(img, 7, 3, 2, 1, Color(0.55, 0.56, 0.6))
			_r(img, 4, 4, 8, 11, Color(0.05, 0.05, 0.06))
			_r(img, 4, 4, 8, 1, Color(0.25, 0.25, 0.28))
			_r(img, 5, 5, 1, 9, Color(0.18, 0.18, 0.2))
			_r(img, 5, 8, 6, 2, Color(0.72, 0.73, 0.78))
		"pontikka":
			_r(img, 7, 1, 2, 2, Color(0.45, 0.32, 0.2))
			_r(img, 6, 3, 4, 2, Color(0.8, 0.88, 0.92))
			_r(img, 5, 5, 6, 10, Color(0.8, 0.88, 0.92))
			_r(img, 6, 8, 4, 6, Color(0.92, 0.95, 0.98))
		"sokeri":
			_r(img, 4, 3, 8, 11, Color(0.96, 0.96, 0.94))
			_r(img, 4, 3, 8, 2, Color(0.2, 0.45, 0.8))
			_r(img, 5, 7, 6, 3, Color(0.2, 0.45, 0.8))
		"varaosa":
			_r(img, 1, 7, 14, 2, Color(0.72, 0.72, 0.76))
			_r(img, 1, 6, 3, 1, Color(0.85, 0.85, 0.9))
			_r(img, 12, 9, 3, 1, Color(0.85, 0.85, 0.9))
			_c(img, 8, 8, 2.2, Color(0.3, 0.3, 0.32))
		"videokamera":
			_r(img, 3, 5, 9, 7, Color(0.12, 0.12, 0.13))
			_r(img, 12, 6, 3, 5, Color(0.2, 0.2, 0.22))
			_c(img, 13.5, 8.5, 1.4, Color(0.25, 0.35, 0.6))
			_r(img, 5, 3, 3, 2, Color(0.12, 0.12, 0.13))
			_r(img, 4, 6, 1, 1, Color(0.9, 0.1, 0.1))
		"teline":
			_r(img, 2, 9, 12, 2, Color(0.6, 0.6, 0.63))
			_r(img, 2, 5, 2, 4, Color(0.6, 0.6, 0.63))
			_r(img, 12, 5, 2, 4, Color(0.6, 0.6, 0.63))
			_r(img, 6, 8, 4, 4, Color(0.75, 0.75, 0.72))
		"valeasu":
			_c(img, 5, 7, 2.6, Color(0.08, 0.08, 0.1))
			_c(img, 11, 7, 2.6, Color(0.08, 0.08, 0.1))
			_r(img, 7, 6, 2, 1, Color(0.85, 0.68, 0.3))
			_r(img, 4, 11, 8, 2, Color(0.2, 0.13, 0.08))
		"kasetti":
			_r(img, 2, 4, 12, 8, Color(0.1, 0.1, 0.11))
			_r(img, 4, 5, 8, 3, Color(0.95, 0.95, 0.9))
			_c(img, 6, 10, 1.3, Color(0.7, 0.7, 0.7))
			_c(img, 10, 10, 1.3, Color(0.7, 0.7, 0.7))
		"paketti":  # kuriirin paketti (rikos/kuriiri.gd): ruskea voimapaperi, jeesusteippi ristiin, ei osoitetta
			var kraft := Color(0.66, 0.48, 0.3)
			_r(img, 2, 4, 12, 10, kraft)
			_r(img, 2, 4, 12, 1, kraft.lightened(0.2))  # yläreunan valo
			_r(img, 2, 13, 12, 1, kraft.darkened(0.25))
			_r(img, 3, 6, 1, 6, kraft.darkened(0.12))  # paperin taite
			_r(img, 7, 4, 2, 10, Color(0.72, 0.72, 0.7))  # teippi pystyyn
			_r(img, 2, 8, 12, 2, Color(0.72, 0.72, 0.7))  # ja vaakaan
			_r(img, 7, 4, 1, 10, Color(0.84, 0.84, 0.82))
			_r(img, 2, 8, 12, 1, Color(0.84, 0.84, 0.82))
			_r(img, 10, 11, 3, 1, Color(0.25, 0.18, 0.1))  # tussilla raapustettu numero
		"spray":
			_r(img, 5, 4, 6, 11, Color(0.86, 0.87, 0.9))
			_r(img, 5, 7, 6, 5, Color(0.95, 0.25, 0.65))
			_r(img, 6, 2, 4, 2, Color(0.88, 0.88, 0.9))
			_r(img, 7, 1, 2, 1, Color(0.1, 0.1, 0.1))
			_r(img, 6, 4, 1, 10, Color(1, 1, 1, 0.6))
		"jalkapallo":
			_c(img, 8, 8, 6.3, Color(0.96, 0.96, 0.96))
			_r(img, 7, 6, 2, 2, Color(0.1, 0.1, 0.1))
			_r(img, 3, 8, 2, 2, Color(0.1, 0.1, 0.1))
			_r(img, 11, 8, 2, 2, Color(0.1, 0.1, 0.1))
			_r(img, 5, 12, 2, 1, Color(0.1, 0.1, 0.1))
			_r(img, 9, 12, 2, 1, Color(0.1, 0.1, 0.1))
			_r(img, 7, 2, 2, 1, Color(0.1, 0.1, 0.1))
		"pulla":
			_c(img, 8, 9, 5.5, Color(0.8, 0.52, 0.22))
			_c(img, 8, 9, 3.2, Color(0.62, 0.36, 0.14))
			_c(img, 8, 9, 1.6, Color(0.8, 0.52, 0.22))
			for d in [Vector2i(5, 6), Vector2i(10, 7), Vector2i(7, 12), Vector2i(11, 11), Vector2i(4, 10)]:
				_r(img, d.x, d.y, 1, 1, Color(1, 1, 1))
		"piirakka":
			_r(img, 3, 6, 10, 6, Color(0.78, 0.52, 0.2))
			_r(img, 2, 7, 12, 4, Color(0.78, 0.52, 0.2))
			_r(img, 4, 6, 8, 1, Color(0.9, 0.68, 0.32))
			_r(img, 5, 8, 1, 1, Color(0.55, 0.32, 0.1))
			_r(img, 9, 9, 1, 1, Color(0.55, 0.32, 0.1))
		"puolukka", "mustikka":
			var bc := Color(0.82, 0.08, 0.1) if id == "puolukka" else Color(0.18, 0.2, 0.55)
			_r(img, 7, 2, 2, 3, Color(0.2, 0.5, 0.15))
			_r(img, 9, 3, 3, 2, Color(0.25, 0.6, 0.2))
			for c in [Vector2(5.5, 8.5), Vector2(10.5, 8.5), Vector2(8, 12), Vector2(4.5, 12.5), Vector2(11.5, 12.5)]:
				_c(img, c.x, c.y, 2.2, bc)
				_r(img, int(c.x) - 1, int(c.y) - 1, 1, 1, bc.lightened(0.5))
		"hilla":  # kerrannaismarja kahden lehden päällä
			_r(img, 7, 11, 2, 4, Color(0.5, 0.35, 0.18))
			_c(img, 4, 11, 2.6, Color(0.35, 0.5, 0.2))
			_c(img, 12, 11, 2.6, Color(0.4, 0.55, 0.22))
			for c in [Vector2(5.5, 7), Vector2(10.5, 7), Vector2(8, 8.5), Vector2(6.5, 4.5), Vector2(9.5, 4.5), Vector2(8, 3)]:
				_c(img, c.x, c.y, 2.0, Color(1.0, 0.56, 0.1))
				_r(img, int(c.x) - 1, int(c.y) - 1, 1, 1, Color(1.0, 0.82, 0.5))
		"hyttysmyrkky":  # suihkepullo: vihreä pullo, valkoinen korkki ja etiketissä hyttynen
			_r(img, 4, 5, 8, 10, Color(0.16, 0.5, 0.24))
			_r(img, 4, 5, 2, 10, Color(0.3, 0.66, 0.38))
			_r(img, 6, 2, 4, 3, Color(0.93, 0.93, 0.9))
			_r(img, 10, 2, 2, 1, Color(0.75, 0.75, 0.72))
			_r(img, 5, 8, 6, 4, Color(0.95, 0.9, 0.5))
			_r(img, 7, 9, 2, 2, Color(0.15, 0.12, 0.1))
			_r(img, 6, 9, 1, 1, Color(0.4, 0.36, 0.3))
			_r(img, 9, 9, 1, 1, Color(0.4, 0.36, 0.3))
		"marjapoimuri":  # punainen kouru, musta kahva ja piikit
			_r(img, 4, 2, 8, 2, Color(0.13, 0.13, 0.14))
			_r(img, 5, 4, 1, 2, Color(0.6, 0.08, 0.06))
			_r(img, 10, 4, 1, 2, Color(0.6, 0.08, 0.06))
			_r(img, 3, 6, 10, 5, Color(0.8, 0.1, 0.08))
			_r(img, 3, 6, 10, 1, Color(0.95, 0.35, 0.3))
			for x in [3, 5, 7, 9, 11]:
				_r(img, x, 11, 1, 4, Color(0.8, 0.81, 0.82))
		"kantarelli":
			_r(img, 7, 9, 3, 5, Color(0.95, 0.72, 0.2))
			_r(img, 3, 5, 10, 2, Color(0.98, 0.68, 0.12))
			_r(img, 4, 7, 8, 2, Color(0.95, 0.72, 0.2))
			_r(img, 5, 4, 6, 1, Color(1.0, 0.8, 0.3))
		"herkkutatti":
			_r(img, 6, 8, 5, 6, Color(0.92, 0.88, 0.78))
			_c(img, 8.5, 7, 5.5, Color(0.5, 0.3, 0.15))
			_r(img, 2, 8, 13, 8, Color(0, 0, 0, 0))
			_r(img, 6, 8, 5, 6, Color(0.92, 0.88, 0.78))
			_r(img, 5, 3, 2, 1, Color(0.65, 0.42, 0.22))
		"sienipannu":
			# Valurautapannu varrellisena, paistetut sienet (kantarellit ja tatit) erillisinä paloina voissa.
			_r(img, 11, 8, 5, 2, Color(0.1, 0.1, 0.11))
			_c(img, 7, 9, 6.2, Color(0.14, 0.14, 0.15))
			_c(img, 7, 9, 4.9, Color(0.36, 0.3, 0.2))
			for d in [Vector2i(4, 6), Vector2i(8, 5), Vector2i(4, 10), Vector2i(8, 10), Vector2i(6, 8)]:
				_r(img, d.x, d.y, 2, 2, Color(0.93, 0.6, 0.14))
				_r(img, d.x, d.y, 1, 1, Color(1.0, 0.8, 0.35))
			_r(img, 10, 7, 1, 2, Color(0.55, 0.36, 0.18))
		"kala", "savukala", "karrella":
			var fc := Color(0.45, 0.55, 0.45)
			if id == "savukala":
				fc = Color(0.8, 0.55, 0.2)
			elif id == "karrella":
				fc = Color(0.15, 0.12, 0.1)
			_r(img, 3, 6, 9, 5, fc)
			_r(img, 4, 5, 7, 7, fc)
			_r(img, 12, 5, 1, 7, fc.darkened(0.2))
			_r(img, 13, 4, 2, 2, fc.darkened(0.2))
			_r(img, 13, 11, 2, 2, fc.darkened(0.2))
			_r(img, 5, 7, 1, 1, Color(0.05, 0.05, 0.05))
			_r(img, 4, 9, 7, 1, fc.lightened(0.3))
		"lintu":
			_c(img, 8.5, 9.5, 4.5, tint)
			_c(img, 4.5, 5.5, 2.3, tint)
			_r(img, 1, 5, 2, 1, Color(0.85, 0.6, 0.1))
			_r(img, 4, 5, 1, 1, Color(0.05, 0.05, 0.05))
			_r(img, 11, 7, 4, 2, tint.darkened(0.3))
			_r(img, 7, 14, 1, 2, Color(0.7, 0.5, 0.2))
			_r(img, 10, 14, 1, 2, Color(0.7, 0.5, 0.2))
		"janis":
			_c(img, 9, 10.5, 4.5, Color(0.6, 0.5, 0.38))
			_c(img, 5, 8, 2.8, Color(0.6, 0.5, 0.38))
			_r(img, 4, 1, 1, 6, Color(0.55, 0.45, 0.34))
			_r(img, 6, 2, 1, 5, Color(0.55, 0.45, 0.34))
			_r(img, 4, 7, 1, 1, Color(0.05, 0.05, 0.05))
			_c(img, 13.5, 9.5, 1.5, Color(0.95, 0.95, 0.95))
		"savuriista":
			_c(img, 6, 6, 4.5, Color(0.6, 0.32, 0.12))
			_r(img, 9, 9, 2, 4, Color(0.92, 0.9, 0.82))
			_c(img, 11, 13.5, 1.6, Color(0.92, 0.9, 0.82))
			_c(img, 13, 12, 1.6, Color(0.92, 0.9, 0.82))
			_r(img, 4, 4, 2, 1, Color(0.78, 0.48, 0.2))
		"polkky":
			_c(img, 8, 8, 6.5, Color(0.42, 0.28, 0.14))
			_c(img, 8, 8, 5.3, Color(0.86, 0.72, 0.48))
			_c(img, 8, 8, 3.4, Color(0.78, 0.62, 0.38))
			_c(img, 8, 8, 2.3, Color(0.86, 0.72, 0.48))
			_r(img, 8, 8, 1, 1, Color(0.6, 0.45, 0.25))
		"halko":
			for i in 10:
				_r(img, 2 + i, 12 - i, 3, 3, Color(0.86, 0.72, 0.48))
				_r(img, 2 + i, 11 - i, 2, 1, Color(0.42, 0.28, 0.14))
		"makkaraperunat":  # pahvivuoka, ranskalaiset ja makkaranpalat ketsupilla
			_r(img, 2, 8, 12, 6, Color(0.95, 0.93, 0.88))
			for k in 5:
				_r(img, 3 + k * 2, 4 + (k % 2), 1, 5, Color(0.95, 0.8, 0.25))
			_c(img, 6, 8, 1.6, Color(0.6, 0.25, 0.15))
			_c(img, 10, 8, 1.6, Color(0.6, 0.25, 0.15))
			_r(img, 4, 7, 8, 1, Color(0.85, 0.1, 0.08))
		"hampurilainen":
			_r(img, 3, 4, 10, 3, Color(0.85, 0.55, 0.2))
			_r(img, 3, 7, 10, 1, Color(0.3, 0.65, 0.2))
			_r(img, 3, 8, 10, 2, Color(0.45, 0.22, 0.12))
			_r(img, 3, 10, 10, 1, Color(0.95, 0.8, 0.15))
			_r(img, 3, 11, 10, 2, Color(0.85, 0.55, 0.2))
		"onki":  # kolmeosainen bambuonki ja punavalkoinen koho
			for i in 12:
				_r(img, 2 + i, 13 - i, 1, 1, Color(0.82, 0.72, 0.45) if i % 4 != 3 else Color(0.55, 0.45, 0.25))
			_r(img, 13, 3, 1, 7, Color(0.9, 0.9, 0.85))
			_c(img, 13, 11, 1.6, Color(0.9, 0.15, 0.1))
			_r(img, 12, 9, 2, 1, Color(0.96, 0.96, 0.96))
		"virveli":  # tumma vapa, korkkikahva ja kela
			for i in 12:
				_r(img, 2 + i, 13 - i, 1, 1, Color(0.18, 0.2, 0.24))
			_r(img, 2, 12, 3, 2, Color(0.45, 0.3, 0.15))
			_c(img, 6, 11, 2.0, Color(0.75, 0.76, 0.8))
			_r(img, 13, 2, 1, 1, Color(0.85, 0.86, 0.9))
		"madot":  # peltipurkki ja punaruskeita matoja
			_r(img, 4, 6, 8, 8, Color(0.6, 0.62, 0.65))
			_r(img, 4, 6, 8, 1, Color(0.8, 0.82, 0.85))
			_r(img, 5, 7, 6, 2, Color(0.3, 0.2, 0.12))
			_r(img, 6, 4, 1, 3, Color(0.8, 0.4, 0.4))
			_r(img, 9, 3, 1, 4, Color(0.75, 0.35, 0.38))
			_r(img, 10, 3, 2, 1, Color(0.75, 0.35, 0.38))
		"lusikka":  # vanha kuparinen lusikkauistin ja koukku
			_c(img, 8, 7, 3.5, Color(0.78, 0.45, 0.22))
			_c(img, 7, 6, 1.4, Color(0.95, 0.7, 0.45))
			_r(img, 8, 11, 1, 3, Color(0.35, 0.35, 0.38))
			_r(img, 6, 13, 5, 1, Color(0.35, 0.35, 0.38))
			_r(img, 8, 2, 1, 2, Color(0.6, 0.6, 0.62))
		"ukko":  # valtava hauki: vihreä ja täplikäs, leveä pää
			_r(img, 1, 6, 13, 5, Color(0.35, 0.45, 0.25))
			_r(img, 1, 9, 13, 2, Color(0.8, 0.78, 0.6))
			_r(img, 13, 5, 2, 7, Color(0.3, 0.38, 0.2))
			_c(img, 3, 7, 0.8, Color(0.95, 0.85, 0.2))
			for k in 4:
				_r(img, 5 + k * 2, 7, 1, 1, Color(0.75, 0.8, 0.55))
			_r(img, 0, 8, 2, 1, Color(0.15, 0.1, 0.08))
		"kuparipannu":  # vihertynyt kuparinen pontikkapannu
			_c(img, 8, 9, 5.5, Color(0.72, 0.42, 0.2))
			_c(img, 6.5, 7.5, 2.0, Color(0.85, 0.55, 0.3))
			_c(img, 10, 11, 1.8, Color(0.35, 0.6, 0.45))
			_r(img, 7, 2, 2, 3, Color(0.6, 0.35, 0.15))
			_r(img, 9, 2, 5, 1, Color(0.6, 0.35, 0.15))
		"kaasu":  # sininen kaasupullo
			_r(img, 5, 4, 6, 10, Color(0.15, 0.35, 0.75))
			_r(img, 6, 2, 4, 2, Color(0.6, 0.6, 0.62))
			_r(img, 6, 5, 1, 8, Color(0.35, 0.55, 0.9))
		"valokuva":  # mustavalkoinen valokuva valkoisin reunuksin
			_r(img, 3, 3, 10, 10, Color(0.95, 0.93, 0.88))
			_r(img, 4, 4, 8, 7, Color(0.45, 0.45, 0.45))
			_r(img, 5, 6, 4, 4, Color(0.25, 0.25, 0.25))
			_r(img, 6, 5, 2, 1, Color(0.3, 0.3, 0.3))
			_r(img, 9, 8, 2, 2, Color(0.7, 0.7, 0.7))
		"ovikuva":  # valokuva vanhasta ovesta: valkoinen reuna, vihreä ovi ja valoikkuna
			_r(img, 2, 2, 12, 12, Color(0.95, 0.93, 0.88))
			_r(img, 3, 3, 10, 10, Color(0.88, 0.72, 0.36))
			_r(img, 5, 5, 6, 8, Color(0.95, 0.94, 0.9))
			_r(img, 6, 7, 4, 6, Color(0.12, 0.3, 0.22))
			_r(img, 6, 5, 4, 1, Color(0.4, 0.55, 0.65))
			_r(img, 9, 10, 1, 1, Color(0.85, 0.65, 0.2))
		"ronttonen":  # avoin soikea, ruistaikinan reuna poimulla, täytteenä muusi ja puolukkaa
			_c(img, 8, 9, 6.5, Color(0.45, 0.3, 0.15))
			_r(img, 1, 7, 14, 5, Color(0.45, 0.3, 0.15))
			_r(img, 2, 7, 12, 4, Color(0.72, 0.52, 0.3))
			_r(img, 4, 8, 8, 2, Color(0.95, 0.88, 0.6))
			_r(img, 5, 8, 1, 1, Color(0.75, 0.1, 0.15))
			_r(img, 8, 8, 1, 1, Color(0.75, 0.1, 0.15))
			_r(img, 10, 9, 1, 1, Color(0.75, 0.1, 0.15))
			for k in 4:
				_r(img, 2 + k * 3, 6, 2, 1, Color(0.6, 0.42, 0.22))
		"kukat":  # ruusukimppu paperissa
			_r(img, 7, 7, 2, 8, Color(0.2, 0.55, 0.2))
			_c(img, 5, 5, 2.2, Color(0.9, 0.15, 0.25))
			_c(img, 10, 5, 2.2, Color(0.95, 0.3, 0.45))
			_c(img, 7.5, 3, 2.2, Color(0.85, 0.1, 0.2))
			_r(img, 5, 10, 6, 4, Color(0.95, 0.92, 0.8))
		"taimet":  # tomaatintaimi ruukussa
			_r(img, 5, 10, 6, 5, Color(0.65, 0.35, 0.2))
			_r(img, 7, 4, 2, 6, Color(0.25, 0.55, 0.2))
			_c(img, 5, 6, 2.0, Color(0.3, 0.6, 0.25))
			_c(img, 11, 5, 2.0, Color(0.3, 0.6, 0.25))
		"kekkonen":  # rintamerkki
			_c(img, 8, 8, 5.5, Color(0.85, 0.7, 0.2))
			_c(img, 8, 8, 4.0, Color(0.15, 0.25, 0.55))
			_c(img, 8, 7, 1.8, Color(0.95, 0.85, 0.7))
		"hopeat":  # mustuneita hopearahoja ja lusikka
			_c(img, 6, 9, 3.2, Color(0.6, 0.6, 0.62))
			_c(img, 10, 10, 3.2, Color(0.5, 0.5, 0.52))
			_c(img, 8, 6, 3.0, Color(0.72, 0.72, 0.74))
			_c(img, 7, 5, 1.0, Color(0.9, 0.9, 0.92))
			_r(img, 11, 2, 1, 6, Color(0.65, 0.65, 0.68))
			_c(img, 11.5, 2, 1.6, Color(0.65, 0.65, 0.68))
		"kirves":  # ruosteinen rautakautinen kirves: puuton terä ja hela
			for i in 9:
				_r(img, 3 + i, 12 - i, 2, 2, Color(0.45, 0.28, 0.15))
			_r(img, 9, 2, 5, 6, Color(0.52, 0.3, 0.16))
			_r(img, 12, 2, 2, 8, Color(0.62, 0.38, 0.2))
			_r(img, 10, 4, 2, 2, Color(0.35, 0.2, 0.1))
		"suomalmi":  # ruosteenruskea möykky
			_c(img, 8, 9, 5.0, Color(0.5, 0.25, 0.1))
			_c(img, 6.5, 7.5, 2.0, Color(0.68, 0.36, 0.14))
			_c(img, 10, 11, 1.5, Color(0.32, 0.15, 0.07))
		"kuona":  # musta, kuplainen kuona
			_c(img, 8, 9, 5.0, Color(0.16, 0.14, 0.13))
			for o in [Vector2(6, 7), Vector2(10, 8), Vector2(8, 11), Vector2(11, 11)]:
				_c(img, o.x, o.y, 1.0, Color(0.05, 0.05, 0.05))
			_c(img, 6, 10, 1.0, Color(0.45, 0.22, 0.1))
		"avain":  # ruosteinen vanha avain
			_c(img, 4.5, 8, 3.2, Color(0.55, 0.32, 0.18))
			_c(img, 4.5, 8, 1.4, Color(0, 0, 0, 0))
			_r(img, 7, 7, 8, 2, Color(0.55, 0.32, 0.18))
			_r(img, 12, 9, 1, 2, Color(0.55, 0.32, 0.18))
			_r(img, 14, 9, 1, 3, Color(0.55, 0.32, 0.18))
		"lipas":  # ruosteinen rahalipas
			_r(img, 2, 5, 12, 8, Color(0.45, 0.3, 0.2))
			_r(img, 2, 5, 12, 2, Color(0.55, 0.38, 0.25))
			_r(img, 7, 8, 2, 2, Color(0.85, 0.7, 0.2))
		"markat":  # setelinippu
			_r(img, 2, 4, 12, 7, Color(0.55, 0.62, 0.45))
			_r(img, 3, 6, 10, 7, Color(0.65, 0.72, 0.55))
			_c(img, 8, 9.5, 2.0, Color(0.4, 0.48, 0.35))
			_r(img, 7, 4, 2, 9, Color(0.8, 0.2, 0.15))
		"sp_moottori":  # napamoottori: musta napa ja pinnojen reiät
			_c(img, 8, 8, 6.5, Color(0.14, 0.14, 0.15))
			_c(img, 8, 8, 4.0, Color(0.3, 0.3, 0.32))
			_c(img, 8, 8, 1.6, Color(0.7, 0.7, 0.72))
			for k in 8:
				var a := k * TAU / 8.0
				_r(img, int(8 + cos(a) * 5.3), int(8 + sin(a) * 5.3), 1, 1, Color(0.7, 0.7, 0.72))
		"sp_akku":  # Makitan turkoosi akku
			_r(img, 2, 5, 12, 8, Color(0.0, 0.55, 0.55))
			_r(img, 2, 5, 4, 8, Color(0.12, 0.12, 0.13))
			_r(img, 8, 3, 4, 2, Color(0.12, 0.12, 0.13))
			_r(img, 7, 8, 5, 1, Color(0.9, 0.95, 0.95))
		"sp_ohjain":  # ohjainkotelo ja keltainen kaasukahva
			_r(img, 2, 7, 9, 6, Color(0.14, 0.14, 0.15))
			_r(img, 3, 8, 3, 1, Color(0.7, 0.7, 0.7))
			_r(img, 9, 2, 6, 3, Color(0.85, 0.75, 0.1))
			_r(img, 11, 5, 1, 3, Color(0.05, 0.05, 0.05))
		"sp_johdot":  # johtonippu
			for i in 4:
				var col: Color = [Color(0.85, 0.1, 0.1), Color(0.05, 0.05, 0.05), Color(0.1, 0.25, 0.8), Color(0.9, 0.8, 0.1)][i]
				for x in 12:
					_r(img, 2 + x, 4 + i * 2 + int(sin(x * 0.7 + i) * 1.2), 1, 1, col)
			_r(img, 13, 3, 2, 10, Color(0.75, 0.55, 0.2))
		"sp_ruuvit":
			for p in [Vector2i(3, 3), Vector2i(9, 5), Vector2i(5, 10)]:
				_r(img, p.x, p.y, 4, 2, Color(0.75, 0.75, 0.78))
				_r(img, p.x + 1, p.y + 2, 2, 3, Color(0.6, 0.6, 0.63))
		"sp_teippi", "sp_sahkoteippi":  # teippirulla: harmaa jeesusteippi tai sininen sähköteippi
			var col := Color(0.62, 0.63, 0.6) if id == "sp_teippi" else Color(0.1, 0.2, 0.75)
			_c(img, 8, 8, 6.0, col)
			_c(img, 8, 8, 2.8, Color(0.85, 0.75, 0.55))
			_c(img, 8, 8, 1.8, Color(0, 0, 0, 0))
			_r(img, 13, 9, 2, 5, col.darkened(0.2))
		"sp_nippu":  # nippusiteitä nipussa
			for i in 4:
				_r(img, 3 + i * 3, 2, 1, 12, Color(0.95, 0.95, 0.92))
				_r(img, 2 + i * 3, 2, 3, 2, Color(0.85, 0.85, 0.82))
		"sp_rautalanka":  # rautalankakerä
			for k in 3:
				_c(img, 8, 8, 6.0 - k * 1.6, Color(0.55, 0.55, 0.58))
				_c(img, 8, 8, 5.3 - k * 1.6, Color(0, 0, 0, 0))
		"tuote":
			_r(img, 4, 2, 8, 12, tint)
			_r(img, 5, 5, 6, 4, Color(0.97, 0.97, 0.95))
			_r(img, 6, 6, 4, 1, tint.darkened(0.4))
			_r(img, 6, 8, 3, 1, Color(0.4, 0.4, 0.4))
			_r(img, 4, 2, 8, 1, tint.lightened(0.35))
		_:
			_r(img, 4, 4, 8, 8, Color(0.6, 0.2, 0.7))
			_r(img, 4, 4, 4, 4, Color(0.1, 0.1, 0.1))
			_r(img, 8, 8, 4, 4, Color(0.1, 0.1, 0.1))
