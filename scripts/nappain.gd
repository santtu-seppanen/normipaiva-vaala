extends Control
## Ohjeiden näppäimet kuvina (hint_bar.gd, talk_prompt.gd): näppäinhattu ja hiiri, josta painettava nappi on väritetty.
## hatut("E") = hiiren vasen ja E, kun hiiren nappi tekee juuri nyt saman (Settings.hiiri_napille). Hiiri on aina ensin,
## koska oikea käsi on jo hiirellä ja E painetaan samalla sormella kuin W (docs/ohjaus-suunnitelma.md, kohta 7).
## Hiireksi piirretään napit "Hiiri vasen", "Hiiri oikea" ja "Rullan painallus", rulla "Rulla", "Rulla ylös" ja "Rulla alas"
## sekä liike "Hiiri" (joka suuntaan), "Hiiri sivulle" ja "Hiiri pystyyn"; muut ovat näppäinhattuja.

const HIIRET := ["Hiiri vasen", "Hiiri oikea", "Hiiri", "Hiiri sivulle", "Hiiri pystyyn", "Rulla", "Rulla ylös", "Rulla alas", "Rullan painallus"]
const VAALEA := Color(0.96, 0.94, 0.88)
const REUNA := Color(0.62, 0.6, 0.55)
const TUMMA := Color(0.12, 0.12, 0.14)
## Nuolten suunnat hiiren oikealla puolella. Sivuliikkeen nuolet ovat hiiren molemmin puolin.
const NUOLET := {"Hiiri": [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)], "Hiiri pystyyn": [Vector2(0, -1), Vector2(0, 1)],
	"Rulla": [Vector2(0, -1), Vector2(0, 1)], "Rulla ylös": [Vector2(0, -1)], "Rulla alas": [Vector2(0, 1)]}
const VARI := Color(0.88, 0.3, 0.1)  # painettava nappi

var nimi := ""  # HIIRET-nimi, myös testeille


## Näppäinryhmä "E", "F¤" tai "E / Esc": hiiri ensin, sitten näppäimet samassa hatussa. Hiiren nappi lisätään, jos se
## tekee saman kuin jokin ryhmän näppäimistä (oma: ks. Settings.hiiri_napille).
static func hatut(spec: String, korkeus: float, koko: int, oma: Variant = null) -> Control:
	var hiiret: Array[String] = []
	var muut: Array[String] = []
	for osa in spec.replace(Lopetus.MERKKI, "").split(" / "):
		if not osa in hiiret:  # toiminnolla voi olla pelkkä hiiren nappi: "Hiiri vasen / Hiiri vasen"
			(hiiret if osa in HIIRET else muut).append(osa)
	for osa in muut:
		if hiiret.is_empty() and Settings.hiiri_napille(osa, oma) != "":
			hiiret.append(Settings.hiiri_napille(osa, oma))
	if hiiret.is_empty():
		return hattu(" / ".join(muut), korkeus, koko)
	var rivi := HBoxContainer.new()
	rivi.add_theme_constant_override("separation", 4)
	rivi.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rivi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for h in hiiret:
		rivi.add_child(hiiri(h, korkeus))
	if not muut.is_empty():
		var v := Label.new()
		v.text = "/"
		v.add_theme_font_size_override("font_size", koko)
		v.add_theme_color_override("font_color", Color(0.7, 0.7, 0.74))
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rivi.add_child(v)
		rivi.add_child(hattu(" / ".join(muut), korkeus, koko))
	return rivi


## Ohje ei ota hiirtä: sisällä kursori on näkyvissä, ja klikkaus ohjerivin päällä on silti toiminto (Settings.hiiri_nyt).
static func hiiri_lapi(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.find_children("*", "Control", true, false):
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## Näppäinhattu (vaalea, tumma alareuna kuin näppäimen sivu).
static func hattu(t: String, korkeus: float, koko: int) -> PanelContainer:
	var cap := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = VAALEA
	cs.set_corner_radius_all(6)
	cs.border_color = REUNA
	cs.border_width_bottom = 4
	cs.content_margin_left = 8
	cs.content_margin_right = 8
	cs.content_margin_top = 0
	cs.content_margin_bottom = 1
	cap.add_theme_stylebox_override("panel", cs)
	cap.custom_minimum_size = Vector2(korkeus, korkeus)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := Label.new()
	k.text = t
	k.add_theme_font_size_override("font_size", koko)
	k.add_theme_color_override("font_color", TUMMA)
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	k.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(k)
	return cap


## Hiiren kuva, josta nappi n on väritetty.
static func hiiri(n: String, korkeus: float) -> Control:
	var c: Control = (load("res://scripts/nappain.gd") as GDScript).new()
	c.nimi = n
	var lisa := 0.62 if n == "Hiiri sivulle" else 0.74 if n == "Hiiri" else 0.3 if n in NUOLET else 0.0  # nuolten tila
	c.custom_minimum_size = Vector2(roundf(korkeus * (0.74 + lisa)), korkeus)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _draw() -> void:
	var h := size.y
	var w := roundf(h * 0.74)
	var x0 := roundf((size.x - w) / 2.0) if nimi == "Hiiri sivulle" else 0.0
	var r := Rect2(x0, 0.0, w, h)
	var napit := roundf(h * 0.46)  # nappien alareuna
	var keski := x0 + w / 2.0
	_laatta(r, VAALEA, w * 0.46, w * 0.5, REUNA, 3)
	if nimi in ["Hiiri vasen", "Hiiri oikea"]:
		var vasen := nimi == "Hiiri vasen"
		var n := StyleBoxFlat.new()
		n.bg_color = VARI
		if vasen:
			n.corner_radius_top_left = int(w * 0.46)
		else:
			n.corner_radius_top_right = int(w * 0.46)
		draw_style_box(n, Rect2(x0 if vasen else keski, 0.0, w / 2.0, napit))
	var viiva := maxf(1.5, h * 0.055)
	draw_line(Vector2(keski, 0.0), Vector2(keski, napit), TUMMA, viiva)
	draw_line(Vector2(x0, napit), Vector2(x0 + w, napit), TUMMA, viiva)
	var rulla := Rect2(keski - h * 0.075, h * 0.12, h * 0.15, h * 0.24)
	if nimi.begins_with("Rulla"):
		rulla = rulla.grow_individual(h * 0.035, h * 0.02, h * 0.035, h * 0.03)
	_laatta(rulla, VARI if nimi.begins_with("Rulla") else TUMMA, h * 0.07, h * 0.07)
	if nimi == "Hiiri sivulle":
		for s: float in [-1.0, 1.0]:
			_nuoli(Vector2(keski + s * (w / 2.0 + h * 0.2), h * 0.52), Vector2(s, 0.0), h * 0.2)
	elif nimi in NUOLET:
		var risti := nimi == "Hiiri"
		var c := Vector2(w + h * (0.38 if risti else 0.17), h * 0.5)
		for d: Vector2 in NUOLET[nimi]:
			_nuoli(c + d * h * (0.25 if risti else 0.2), d, h * 0.17)


func _laatta(r: Rect2, c: Color, yla: float, ala: float, reuna := Color.TRANSPARENT, paksuus := 0) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.corner_radius_top_left = int(yla)
	s.corner_radius_top_right = int(yla)
	s.corner_radius_bottom_left = int(ala)
	s.corner_radius_bottom_right = int(ala)
	s.border_color = reuna
	s.border_width_bottom = paksuus
	draw_style_box(s, r)


## Kolmio, jonka kärki on suuntaan d.
func _nuoli(p: Vector2, d: Vector2, koko: float) -> void:
	var s := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([p + d * koko * 0.6, p - d * koko * 0.4 + s * koko * 0.75,
		p - d * koko * 0.4 - s * koko * 0.75]), VAALEA)
