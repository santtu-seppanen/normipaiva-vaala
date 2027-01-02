extends Control
## Toimintovihjeet ruudun alaosassa keskellä, samaan tyyliin kuin puhevihje (talk_prompt.gd): näppäimet
## näppäinhattuina, toiminto valkoisella, hinnat ja lisätiedot harmaalla. Lukee vanhan vihjerivin tekstin muodossa
## "Tietoa   [E] Toiminto (lisä)   [Q] Toinen – selitys"; rivinvaihto tekee uuden rivin, ja liian leveä rivi
## jaetaan useammalle. main.gd antaa tekstin set_text:llä joka ruutu (näppäimet jo asetusten mukaisina).
## "[F¤] lopeta" (Lopetus.cap) = näppäintä pidetään pohjassa: perään tulee "pidä" ja alle mittari, joka täyttyy pidon aikana.
## Hiiren nappi näkyy kuvana ennen näppäintä: "[E]" = hiiren vasen ja E aina, kun nappi tekee saman (nappain.gd,
## Settings.hiiri_napille). Minipeli, joka lukee hiiren napit itse, kertoo ne: oma_hiiri = {"interact": "Hiiri vasen"} tai
## tekstissä Settings.cap("interact", "Hiiri vasen").
## compact = näppäinohjerivi vasemmassa alakulmassa: pienemmät näppäinhatut, kevyempi tausta.

const Nappain := preload("res://scripts/nappain.gd")
const BOTTOM := 150.0  # keskikohdan etäisyys ruudun alareunasta (px), sama kuin puhevihjeellä
const GAP := 22.0  # toimintojen väli rivillä
const KELTA := Color(1.0, 0.82, 0.25)
const HARMAA := Color(0.7, 0.7, 0.74)

var compact := false  # näppäinohjerivi vasemmassa alakulmassa (aseta ennen add_child)
var centered := false  # compact keskelle alareunaan (tappelun ohjeet, fight.gd)
var middle := false  # isona alareunassa keskellä (tappelun alun ohjeet ennen ROUND 1:tä, fight.gd): ei peitä tappelijoita
var oma_hiiri: Variant = null  # peli lukee hiiren napit itse: {toiminto: "Hiiri vasen"}, {} = klikkaus tekee muuta kuin näppäimet (null = asetusten mukaan)
var ikkuna := false  # ikkuna (vihko, opas, korttipeli): klikkaus on aina hiiren vasen, vaikka toiminnon napin olisi vaihtanut
var left := 0.0  # vasen raja (lappu auki: main.gd _avoid_note), myös compact-rivillä
var right := 0.0  # varattu oikealta (minikartta: main.gd _avoid_note)
var _text := ""
var _shown := "-"
var _built_w := 0.0  # leveys, jolle rivit jaettiin (alue muuttui: jaetaan uudelleen)
var _a := 0.0
var _pill: PanelContainer
var _rows: VBoxContainer
var _re := RegEx.new()
var _pidot: Array = []  # osat, joiden näppäintä pidetään pohjassa: [osa, "pidä"-teksti]
var _pito := 0.0  # mittarin näkyvä täyttö
var _napit := ""  # näppäinten ja hiiren tila, jolle rivit rakennettiin (Settings.nappien_tila)
var _kesken := true  # rivit rakennettiin pidolle (true) vai painallukselle


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_re.compile(r"\[([^\]\n]{1,60})\]")  # näppäinryhmä "[Nuoli ylös|Nuoli vas.,...]" on pitkä
	_pill = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.07, 0.09, 0.55 if compact else 0.86)
	sb.set_corner_radius_all(14)
	sb.border_color = Color(1, 1, 1, 0.18)
	sb.set_border_width_all(1)
	sb.content_margin_left = 12
	sb.content_margin_right = 16
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	if compact:
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 8
		sb.content_margin_right = 10
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		sb.shadow_size = 0
		sb.border_color = Color(1, 1, 1, 0.1)
	_pill.add_theme_stylebox_override("panel", sb)
	add_child(_pill)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 6)
	_pill.add_child(_rows)
	modulate.a = 0.0
	visible = false


func set_text(t: String) -> void:
	_text = t.strip_edges()


func _process(delta: float) -> void:
	if _text != _shown or (_text != "" and (absf(_area_w() - _built_w) > 1.0 or _napit != Settings.nappien_tila() \
			or (Lopetus.MERKKI in _text and Lopetus.kesken() != _kesken))):
		_shown = _text
		if _text != "":
			_rebuild()
	_a = move_toward(_a, 1.0 if _text != "" else 0.0, delta * (8.0 if _text != "" else 12.0))
	visible = _a > 0.0
	if not visible:
		return
	if not _pidot.is_empty() and not is_equal_approx(_pito, Lopetus.osuus()):
		_pito = Lopetus.osuus()
		for p: Array in _pidot:
			(p[0] as Control).queue_redraw()
			(p[1] as Label).add_theme_color_override("font_color", KELTA if _pito > 0.0 else HARMAA)
	var vs := get_viewport_rect().size
	_pill.reset_size()
	var sz := _pill.get_combined_minimum_size()
	if compact:
		_pill.position = Vector2((vs.x - sz.x) / 2.0 if centered else maxf(left, 16.0), vs.y - 12.0 - sz.y)
		modulate.a = _a
		return
	if middle:
		_pill.position = Vector2((vs.x - sz.x) / 2.0, vs.y - 18.0 - sz.y + (1.0 - _a) * 10.0)
		modulate.a = _a
		return
	var lo := maxf(left, 12.0)
	var hi := vs.x - maxf(right, 12.0)
	_pill.position = Vector2(clampf((lo + hi) / 2.0 - sz.x / 2.0, lo, maxf(hi - sz.x, lo)),
		vs.y - BOTTOM - sz.y / 2.0 + (1.0 - _a) * 10.0)
	modulate.a = _a


## Rivit uusiksi: osat (tieto tai näppäin + toiminto + lisä) riveille niin, ettei laatta ylitä ruudun leveyttä.
func _rebuild() -> void:
	_pidot.clear()
	_kesken = Lopetus.kesken()
	_napit = Settings.nappien_tila()
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	_built_w = _area_w()
	var max_w := minf(_built_w - 60.0, 1400.0)
	for line in _text.split("\n"):
		if line.strip_edges() == "":
			continue
		var row := _new_row()
		var w := 0.0
		var osat := _parse(line)
		var i := 0
		while i < osat.size():
			var part: Array = osat[i]
			i += 1
			var chunk := _chunk(part)
			row.add_child(chunk)  # mitataan puussa (pelin teeman fontti)
			var cw := chunk.get_combined_minimum_size().x
			if cw > max_w and part[2] != "" and part[1] != "":  # yksi pitkä vihje: lisätieto omalle rivilleen (V-626)
				row.remove_child(chunk)
				chunk.queue_free()
				osat.insert(i, ["", "", part[2]])
				chunk = _chunk([part[0], part[1], ""])
				row.add_child(chunk)
				cw = chunk.get_combined_minimum_size().x
			if cw > max_w:
				_rivita(chunk, max_w, cw)
				cw = max_w
			if row.get_child_count() > 1 and w + GAP + cw > max_w:
				row.remove_child(chunk)
				row = _new_row()
				row.add_child(chunk)
				w = 0.0
			w += cw + (GAP if row.get_child_count() > 1 else 0.0)
	_pidot = _pidot.filter(func(p: Array) -> bool: return (p[0] as Control).is_inside_tree())  # pitkä osa tehtiin uudelleen
	Nappain.hiiri_lapi(_pill)


## Riviä leveämpi teksti rivittyy: ennen laatan pää jäi minikartan alle ("...riistaa metsästyslavalta", V-626).
func _rivita(chunk: HBoxContainer, max_w: float, cw: float) -> void:
	for l in chunk.get_children():
		if l is Label:
			var oma: float = (l as Label).get_minimum_size().x
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = maxf(max_w - (cw - oma), 160.0)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			return  # osassa on vain yksi teksti (lisätieto on jo omalla rivillään)


## Vihjeelle vapaa leveys lapun ja minikartan välissä.
func _area_w() -> float:
	return get_viewport_rect().size.x - maxf(left, 12.0) - maxf(right, 12.0)


func _new_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(GAP))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_rows.add_child(row)
	return row


## Rivi osiin: [näppäin, toiminto, lisä]. Ensimmäistä näppäintä edeltävä teksti on tieto (näppäin "").
func _parse(line: String) -> Array:
	var out: Array = []
	var ms := _re.search_all(line)
	var first := ms[0].get_start() if not ms.is_empty() else line.length()
	var info := _clean(line.substr(0, first))
	if info != "":
		out.append(["", info, ""])
	for i in ms.size():
		var m: RegExMatch = ms[i]
		var end := ms[i + 1].get_start() if i + 1 < ms.size() else line.length()
		var seg := _clean(line.substr(m.get_end(), end - m.get_end()))
		var main := seg
		var extra := ""
		var dash := seg.find(" – ")
		if dash > 0:
			main = seg.left(dash)
			extra = seg.substr(dash + 3)
		elif seg.ends_with(")") and seg.rfind(" (") > 0:
			main = seg.left(seg.rfind(" ("))
			extra = seg.substr(seg.rfind(" (") + 1)
		out.append([m.get_string(1), main, extra])
	return out


func _clean(s: String) -> String:
	s = s.strip_edges()
	while s.begins_with("·") or s.ends_with("·"):
		s = s.trim_prefix("·").trim_suffix("·").strip_edges()
	return s


func _chunk(part: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	if part[0] != "":
		if "|" in part[0]:
			h.add_child(Nappain.hatut("(LS)", 24.0 if compact else 32.0, 14 if compact else 19) if Syote.ohjain else _cluster(part[0]))
		else:
			if not ikkuna:
				part[0] = " / ".join(Array((part[0] as String).split(" / ")).map(Settings.hiiren_ohje))
			h.add_child(Nappain.hatut(part[0], 24.0 if compact else 32.0, 14 if compact else 19, oma_hiiri))
		if part[1] != "":
			h.add_child(_label(part[1], 16 if compact else 22, Color.WHITE))
	elif part[1] != "":
		h.add_child(_label(part[1], 21, Color(0.86, 0.86, 0.88)))
	if part[2] != "":
		h.add_child(_label(part[2], 18, HARMAA))
	if (part[0] as String).ends_with(Lopetus.MERKKI) and _kesken:
		_pidettava(h)
	return h


## Pidettävä näppäin: "pidä:" näppäimen ja toiminnon väliin ja osan alle mittari (tumma pohja näkyy aina, täyttö Lopetus.osuus()).
func _pidettava(h: HBoxContainer) -> void:
	var l := _label("pidä:", 18, KELTA if _pito > 0.0 else HARMAA)
	h.add_child(l)
	h.move_child(l, 1)
	_pidot.append([h, l])
	h.draw.connect(func() -> void:
		var r := Rect2(0.0, h.size.y - 1.0, h.size.x, 4.0)
		h.draw_rect(r, Color(1, 1, 1, 0.16))
		if _pito > 0.0:
			h.draw_rect(Rect2(r.position, Vector2(r.size.x * _pito, r.size.y)), KELTA))


## Näppäinryhmä kuin näppäimistöllä: "[W|A,S,D]" = pystyviivaa edeltävät ylempään riviin keskelle, loput alempaan
## (pilkuin erotettuina, koska asetuksissa valitun näppäimen nimessä voi olla välilyönti, esim. "Nuoli ylös").
## Nuolinäppäimet piirretään nuolina. Esim. tappelun liikkuminen (fight.gd).
const NUOLET := {"Nuoli ylös": "↑", "Nuoli alas": "↓", "Nuoli vas.": "←", "Nuoli oik.": "→"}


func _cluster(spec: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for row_spec in spec.split("|"):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for key in row_spec.split(",", false):
			row.add_child(Nappain.hattu(NUOLET.get(key.strip_edges(), key.strip_edges()), 24.0 if compact else 32.0, 14 if compact else 19))
		v.add_child(row)
	return v


func _label(t: String, size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 3)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
