extends RefCounted
## Valintaruutujen yhteinen ulkoasu (keskustelu, esinevalikko, päävalikko, karaoken ja lavan listat): lankuista naulattu
## taulu, ruutupaperi, tussilla yliviivattu valinta ja muikku osoittimena. Samaa sukua kuin vihko (mg_draw.gd notebook) ja
## aamulappu (note.gd). Kaikki ovat StyleBoxeja: käyvät paneeliin, Labeliin ja nappiin (add_theme_stylebox_override) sekä
## piirrettyihin valikoihin (ci.draw_style_box). Riveillä ei ole numeroita: valinta nuolilla, rullalla tai hiirellä (docs/ohjaus.md).

const B := preload("res://scripts/build.gd")
const Piirto := preload("res://scripts/valinta_piirto.gd")

const LANKKU := Color(0.45, 0.29, 0.16)
const PAPERI := Color(0.97, 0.94, 0.84)
const RUUTU := Color(0.45, 0.6, 0.8, 0.2)
const MUSTE := Color(0.13, 0.15, 0.36)  # kuulakärkikynä: valinnat
const TEKSTI := Color(0.14, 0.1, 0.07)  # puhe
const HIMMEA := Color(0.47, 0.44, 0.4)  # ei onnistu nyt
const PUNAKYNA := Color(0.66, 0.14, 0.08)  # hinnat ja tiedot
const TUSSI := Color(1.0, 0.86, 0.16, 0.85)
const POLTETTU := Color(0.17, 0.09, 0.04)
const KEHYS := 11.0  # lankun leveys paperin ympärillä
const OSOITIN := 40.0  # rivin vasen marginaali: muikun paikka


static func kasiala() -> Font:
	return B.sys_font(PackedStringArray(["Bradley Hand", "Segoe Print", "Comic Sans MS", "Chalkboard SE", "Marker Felt",
		"Noteworthy", "sans-serif"]), 700)


## Lankkutaulu: varjo, lankut ja naulat; paperi = ruutupaperi keskellä, muuten koko taulu on lankkua (päävalikko).
class Taulu extends StyleBox:
	var paperi := true
	var vari := LANKKU

	func _init(on_paperi := true, reunus := 0.0) -> void:
		paperi = on_paperi
		set_content_margin_all(reunus)

	func _draw(ci: RID, r: Rect2) -> void:
		for i in 5:
			RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(5, 7), r.size).grow(5.0 - i * 2.0), Color(0, 0, 0, 0.09))
		var n := maxi(3, roundi(r.size.y / 62.0))
		var h := r.size.y / n
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var naulat: Array[Vector2] = []
		for i in n:
			var vas := rng.randf_range(-5.0, 3.0)
			var oik := rng.randf_range(-3.0, 5.0)
			Piirto.lankku(ci, Rect2(r.position + Vector2(vas, i * h), Vector2(r.size.x - vas + oik, h)), vari, 31 + i)
			if i in [0, n - 1]:
				naulat.append(r.position + Vector2(5.5, (i + 0.5) * h))
				naulat.append(r.position + Vector2(r.size.x - 5.5, (i + 0.5) * h))
		if paperi:
			var p := r.grow(-KEHYS)
			RenderingServer.canvas_item_add_rect(ci, Rect2(p.position + Vector2(2, 3), p.size), Color(0, 0, 0, 0.35))
			Piirto.taso(ci, Piirto.elava(p, 1.2, 5, 9), PAPERI)
			var x := p.position.x + 18.0
			while x < p.end.x - 4.0:
				RenderingServer.canvas_item_add_rect(ci, Rect2(x, p.position.y + 3, 1, p.size.y - 6), RUUTU)
				x += 18.0
			var y := p.position.y + 18.0
			while y < p.end.y - 4.0:
				RenderingServer.canvas_item_add_rect(ci, Rect2(p.position.x + 3, y, p.size.x - 6, 1), RUUTU)
				y += 18.0
		for q in naulat:
			Piirto.naula(ci, q)


## Valintarivi paperilla: valittu on yliviivattu tussilla ja muikku osoittaa sitä.
class Rivi extends StyleBox:
	var valittu := false

	func _init(on := false) -> void:
		valittu = on
		content_margin_left = OSOITIN
		content_margin_right = 8.0

	func _draw(ci: RID, r: Rect2) -> void:
		if not valittu:
			return
		var m := Rect2(r.position + Vector2(OSOITIN - 7.0, 1.0), r.size - Vector2(OSOITIN - 5.0, 2.0))
		Piirto.taso(ci, Piirto.elava(m, 1.8, 7), TUSSI)
		Piirto.muikku(ci, Vector2(r.position.x + OSOITIN * 0.5 - 4.0, r.get_center().y), 29.0)


## Nappi lankkuna (päävalikko, tauko, asetukset): valittu on keltaiseksi maalattu ja muikku osoittaa sitä.
class Lankku extends StyleBox:
	var valittu := false
	var muikulla := true

	func _init(on := false, kala := true, sivut := 44.0) -> void:
		valittu = on
		muikulla = kala
		content_margin_left = sivut
		content_margin_right = sivut
		content_margin_top = 6.0
		content_margin_bottom = 6.0

	func _draw(ci: RID, r: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(2, 4), r.size), Color(0, 0, 0, 0.35))
		Piirto.lankku(ci, r, Color(0.96, 0.76, 0.2) if valittu else Color(0.72, 0.53, 0.33), 3 + int(r.position.y) % 17)
		if muikulla:
			Piirto.naula(ci, r.position + Vector2(10, r.size.y / 2.0))
			Piirto.naula(ci, r.position + Vector2(r.size.x - 10, r.size.y / 2.0))
			if valittu:
				Piirto.muikku(ci, Vector2(r.position.x + 32.0, r.get_center().y), 31.0)


## Nimikyltti: tummaksi poltettu laudanpätkä, johon puhujan nimi on maalattu.
class Kyltti extends StyleBox:
	func _init() -> void:
		content_margin_left = 14.0
		content_margin_right = 14.0
		content_margin_top = 2.0
		content_margin_bottom = 3.0

	func _draw(ci: RID, r: Rect2) -> void:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.35))
		Piirto.lankku(ci, r, Color(0.2, 0.12, 0.07), 19)
		Piirto.naula(ci, r.position + Vector2(6, r.size.y / 2.0))
		Piirto.naula(ci, r.position + Vector2(r.size.x - 6, r.size.y / 2.0))


## Lankkutyyli nappiin; kala = muikku valitun vieressä (leveät valikkonapit).
static func nappi(b: Button, kala := true, sivut := 44.0) -> void:
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(st, Lankku.new(st in ["hover", "pressed", "focus", "hover_pressed"], kala, sivut))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, POLTETTU)


## Vihjeteksti valikon alareunaan näppäinasetusten mukaan, hiiri ensin.
static func ohje(toiminto: String, peru: String, riveja := 2) -> String:
	if Syote.ohjain:
		return "%s %s   ·   %s %s" % [Syote.roolin_nimi("paa"), toiminto, Syote.roolin_nimi("takaisin"), peru]
	return ("Hiiri tai ↑ ↓ selaa   ·   " if riveja > 1 else "") + "Klikkaus, %s tai Enter %s   ·   %s tai %s %s" % [
		Settings.action_key("interact"), toiminto, Settings.action_key("bell"), Settings.action_key("pause"), peru]


## Valikkonäppäimet nuolilla ja Enterillä näppäinasetuksista riippumatta: -1 ylös, 1 alas, 0 ei kumpikaan.
static func suunta(ev: InputEvent) -> int:
	if ev is InputEventKey and ev.pressed:
		if ev.physical_keycode == KEY_UP or ev.keycode == KEY_UP or ev.is_action("forward"):
			return -1
		if ev.physical_keycode == KEY_DOWN or ev.keycode == KEY_DOWN or ev.is_action("back"):
			return 1
	return 0


static func hyvaksy(ev: InputEvent) -> bool:
	return ev is InputEventKey and ev.pressed and not ev.echo \
		and (ev.is_action("interact") or ev.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])
