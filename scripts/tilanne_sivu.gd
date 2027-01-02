extends RefCounted
## Päiväkirjan etusivun piirto (journal.gd "tilanne", sisältö tilanne.gd). Vasen sivu: päivä, tie (Paapeli, Vaala, Kajaani),
## päämäärä, seuraava askel ja näytöksessä III enne. Oikea sivu: Santtu, Helena, Roivainen ja rahat kuvineen, suhtautuminen
## sanoin ja viimeisin syy. Rivit istuvat paperin viivoille (30 px).

const MG := preload("res://scripts/mg_draw.gd")
const INK := Color(0.14, 0.17, 0.4)
const PUNA := Color(0.45, 0.12, 0.08)
const HARMAA := Color(0.5, 0.45, 0.4)
const MERKKI := Color(1.0, 0.55, 0.1)  # sama oranssi "!" kuin kartalla ja kompassissa
const VIHREA := Color(0.2, 0.45, 0.2)
const KUVA := Vector2(200, 220)  # ruutu tiedostossa assets/paivakirja_kuvat.png (tools/paivakirja_kuvat.gd)
const KUVAT := {"santtu": 0, "helena": 1, "roivainen": 2}
const NIMET := {"santtu": "Santtu", "helena": "Helena", "roivainen": "Roivainen", "rahat": "Rahat"}
const PAIKAT := ["Paapeli", "Vaala", "Kajaani"]
const VALI := 30.0

static var _kuvat: Texture2D


## Viivan y-paikka sivulla (mg_draw.gd notebook: ensimmäinen viiva 70 px sivun yläreunasta), teksti vähän sen yläpuolella.
static func _viiva(pg: Rect2, n: int) -> float:
	return pg.position.y + 70.0 + n * VALI - 5.0


## Teksti riveiksi niin, että rivejä on enintään maxr: kirjain pienenee, kun fontti on leveä (Windowsin Segoe Print).
static func sovita(j: Control, teksti: String, koko: int, lev: float, maxr: int, hand: Font) -> Array:
	var rivit: PackedStringArray = j._wrap(teksti, koko, lev, hand)
	while koko > 11 and (rivit.size() > maxr or hand.get_string_size(rivit[0], HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x > lev):
		koko -= 1
		rivit = j._wrap(teksti, koko, lev, hand)
	return [koko, rivit]


static func piirra(j: Control, vasen: Rect2, oikea: Rect2, d: Dictionary, hand: Font) -> void:
	if d.is_empty():
		return
	_vasen(j, vasen, d, hand)
	_oikea(j, oikea, d, hand)


static func _vasen(j: Control, pg: Rect2, d: Dictionary, hand: Font) -> void:
	var font := ThemeDB.fallback_font
	var x := pg.position.x + 54.0
	var lev := pg.size.x - 84.0
	j.draw_string(font, Vector2(x, _viiva(pg, 0)), "Tilanne", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PUNA)
	j.draw_string(hand, Vector2(x, _viiva(pg, 0)), "päivä %d, %s" % [d.paiva, d.viikonpaiva], HORIZONTAL_ALIGNMENT_RIGHT, lev, 18, HARMAA)
	_tie(j, Rect2(x, _viiva(pg, 0) + 14.0, lev, 138.0), int(d.naytos), float(d.matka), hand)
	var n := 6
	n = _osio(j, pg, n, "Mihin oon menossa", d.paamaara, hand, INK) + 1
	if d.tavoite != "":
		n = _osio(j, pg, n, "Mitä seuraavaksi", d.tavoite, hand, INK, 21)
		if d.kartalla:
			var c := Vector2(x + 24.0, _viiva(pg, n) - 6.0)
			j.draw_circle(c, 11.0, Color.WHITE)
			j.draw_circle(c, 9.0, MERKKI)
			j.draw_string(font, c + Vector2(-9, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 18, 16, Color.BLACK)
			j.draw_string(hand, Vector2(x + 44.0, _viiva(pg, n)), "on kartalla" + ("" if Touch.active else " (%s)" % Settings.action_key("map")), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, HARMAA)
			n += 1
		n += 1
	if d.enne != "":
		_osio(j, pg, mini(n, 14), "Jos muuttaisin nyt", "…" + d.enne, hand, PUNA)


## Otsikko ja käsin kirjoitettu teksti. Palauttaa seuraavan vapaan viivan.
static func _osio(j: Control, pg: Rect2, n: int, otsikko: String, teksti: String, hand: Font, vari: Color, koko := 19) -> int:
	var x := pg.position.x + 54.0
	j.draw_string(ThemeDB.fallback_font, Vector2(x, _viiva(pg, n)), otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, PUNA)
	n += 1
	var so := sovita(j, teksti, koko, pg.size.x - 100.0, 2, hand)
	for l: String in so[1]:
		j.draw_string(hand, Vector2(x + 12.0, _viiva(pg, n)), l, HORIZONTAL_ALIGNMENT_LEFT, -1, so[0], vari)
		n += 1
	return n


## Tie kuulakärkikynällä: kolme paikkaa, kuljettu osuus punaisella ja rasti siinä, missä mennään. Paikat, joihin ei ole
## vielä päästy, ovat kysymysmerkkejä.
static func _tie(j: Control, r: Rect2, naytos: int, matka: float, hand: Font) -> void:
	var y0 := r.position.y + 92.0
	var piste := func(u: float) -> Vector2:  # u 0–3: paikat kohdissa 0, 1 ja 2, loppu 3
		return Vector2(r.position.x + 48.0 + u / 3.0 * (r.size.x - 72.0), y0 + sin(u * 2.9 + 0.4) * 9.0)
	var nyt := clampf(naytos - 1 + clampf(matka, 0.0, 1.0) * 0.92 + 0.04, 0.0, 3.0)
	const PALAT := 60
	for i in PALAT:
		var a := i * 3.0 / PALAT
		var b := (i + 1) * 3.0 / PALAT
		if b <= nyt:
			j.draw_line(piste.call(a), piste.call(b), Color(0.75, 0.2, 0.15), 4.0, true)
		elif i % 2 == 0:
			j.draw_line(piste.call(a), piste.call(b), Color(INK, 0.55), 2.0, true)
	for i in 3:
		var p: Vector2 = piste.call(float(i))
		var auki := naytos > i
		j.draw_circle(p, 6.0, INK if auki else Color(INK, 0.5))
		if auki:
			_piirros(j, i, p + Vector2(0, -14))
		j.draw_string(hand, p + Vector2(-50, 30), PAIKAT[i] if auki else "?", HORIZONTAL_ALIGNMENT_CENTER, 100, 18 if auki else 22,
			INK if auki else Color(INK, 0.5))
	var x: Vector2 = piste.call(nyt)
	for s in [1.0, -1.0]:
		j.draw_line(x + Vector2(-8, -8 * s), x + Vector2(8, 8 * s), Color(0.75, 0.1, 0.08), 4.0, true)


## Pienet kynäpiirrokset paikkojen päällä (p = alareunan keskikohta): mökki, asema kelloineen ja linnan torni.
static func _piirros(j: Control, i: int, p: Vector2) -> void:
	var viivat := func(pts: Array) -> void:
		var v := PackedVector2Array()
		for q: Vector2 in pts:
			v.append(p + q)
		j.draw_polyline(v, INK, 2.0, true)
	match i:
		0:
			viivat.call([Vector2(-20, 0), Vector2(-20, -20), Vector2(20, -20), Vector2(20, 0), Vector2(-20, 0)])
			viivat.call([Vector2(-26, -18), Vector2(0, -38), Vector2(26, -18)])
			viivat.call([Vector2(-4, 0), Vector2(-4, -13), Vector2(5, -13), Vector2(5, 0)])
			viivat.call([Vector2(12, -29), Vector2(12, -42), Vector2(18, -42), Vector2(18, -25)])
			viivat.call([Vector2(15, -45), Vector2(19, -51), Vector2(14, -56), Vector2(19, -63)])
		1:
			viivat.call([Vector2(-28, 0), Vector2(-28, -17), Vector2(28, -17), Vector2(28, 0), Vector2(-28, 0)])
			viivat.call([Vector2(-32, -17), Vector2(-24, -29), Vector2(24, -29), Vector2(32, -17)])
			viivat.call([Vector2(-8, -29), Vector2(-8, -40), Vector2(0, -48), Vector2(8, -40), Vector2(8, -29)])
			j.draw_arc(p + Vector2(0, -36), 5.0, 0, TAU, 16, INK, 1.5, true)
			viivat.call([Vector2(0, -39), Vector2(0, -36), Vector2(3, -35)])
			for ix in [-18.0, 0.0, 18.0]:
				viivat.call([Vector2(ix - 4, -4), Vector2(ix - 4, -12), Vector2(ix + 4, -12), Vector2(ix + 4, -4), Vector2(ix - 4, -4)])
		2:
			viivat.call([Vector2(-14, 0), Vector2(-12, -34), Vector2(12, -34), Vector2(14, 0), Vector2(-14, 0)])
			viivat.call([Vector2(-16, -34), Vector2(-16, -44), Vector2(-9, -44), Vector2(-9, -38), Vector2(-3, -38), Vector2(-3, -44),
				Vector2(4, -44), Vector2(4, -38), Vector2(10, -38), Vector2(10, -44), Vector2(16, -44), Vector2(16, -34), Vector2(-16, -34)])
			viivat.call([Vector2(-3, -14), Vector2(-3, -23), Vector2(3, -23), Vector2(3, -14), Vector2(-3, -14)])
			viivat.call([Vector2(14, 0), Vector2(22, -12), Vector2(34, -9), Vector2(40, 0)])


static func _oikea(j: Control, pg: Rect2, d: Dictionary, hand: Font) -> void:
	var font := ThemeDB.fallback_font
	var x := pg.position.x + 54.0
	j.draw_string(font, Vector2(x, _viiva(pg, 0)), "Mitä musta aatellaan", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PUNA)
	var n := 1
	for h: Dictionary in d.ihmiset:
		_kuva(j, String(h.kuka), Rect2(x - 2.0, _viiva(pg, n) - 14.0, 84.0, 98.0))
		var tx := x + 98.0
		var tlev := pg.end.x - 16.0 - tx
		var nimi: String = NIMET[h.kuka] + ":"
		j.draw_string(font, Vector2(tx, _viiva(pg, n)), nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, PUNA)
		var nl := font.get_string_size(nimi, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 8.0
		var vari := Color(0.72, 0.12, 0.08).lerp(Color(0.62, 0.4, 0.05), clampf(h.hyva * 2.0, 0.0, 1.0)).lerp(VIHREA, clampf(h.hyva * 2.0 - 1.0, 0.0, 1.0))
		j.draw_string(hand, Vector2(tx + nl, _viiva(pg, n)), h.sana, HORIZONTAL_ALIGNMENT_LEFT, -1, sovita(j, h.sana, 21, tlev - nl, 1, hand)[0], vari)
		var so := sovita(j, h.teksti, 17, tlev, 2, hand)
		var rivit: PackedStringArray = so[1]
		for k in mini(rivit.size(), 2):
			j.draw_string(hand, Vector2(tx, _viiva(pg, n + 1 + k)), rivit[k], HORIZONTAL_ALIGNMENT_LEFT, -1, so[0], INK)
		if not h.syy.is_empty():
			_syy(j, Vector2(tx, _viiva(pg, n + 1 + mini(rivit.size(), 2))), String(h.syy[0]), h.syy[1] > 0.0, h.kuka == "roivainen", tlev, hand)
		n += 4


## Viimeisin syy: nuoli ylös tai alas ja teko. Roivaisella nousu on huono asia, joten väri on toisin päin.
static func _syy(j: Control, p: Vector2, teksti: String, ylos: bool, kaannetty: bool, lev: float, hand: Font) -> void:
	var c := VIHREA if ylos != kaannetty else Color(0.72, 0.12, 0.08)
	var s := -1.0 if ylos else 1.0
	j.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6 - 5 * s), p + Vector2(12, -6 - 5 * s), p + Vector2(6, -6 + 6 * s)]), c)
	j.draw_string(hand, p + Vector2(18, 0), teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, sovita(j, teksti, 16, lev - 18.0, 1, hand)[0], HARMAA)


## Valokuva teipattuna vinoon; Roivaisesta on vain lehtikuva, ja rahat ovat piirros.
static func _kuva(j: Control, kuka: String, r: Rect2) -> void:
	var kulma: float = {"santtu": -0.045, "helena": 0.05, "roivainen": -0.025}.get(kuka, 0.0)
	var c := r.get_center()
	j.draw_set_transform(c, kulma)
	var o := Rect2(-r.size / 2.0, r.size)
	if not KUVAT.has(kuka):
		_rahat(j)
		j.draw_set_transform(Vector2.ZERO)
		return
	if _kuvat == null:
		_kuvat = load("res://assets/paivakirja_kuvat.png")
	var lehti := kuka == "roivainen"
	j.draw_rect(Rect2(o.position + Vector2(3, 4), o.size), Color(0, 0, 0, 0.22))
	j.draw_rect(o, Color(0.87, 0.85, 0.79) if lehti else Color(0.97, 0.96, 0.92))
	var ala := o.grow(-4.0) if lehti else Rect2(o.position + Vector2(5, 5), o.size - Vector2(10, 16))
	var koko := Vector2(KUVA.x, KUVA.x * ala.size.y / ala.size.x)  # kuvasuhde säilyy: yläreunasta leikataan tyhjää
	j.draw_texture_rect_region(_kuvat, ala, Rect2(Vector2(KUVA.x * KUVAT[kuka], KUVA.y - minf(koko.y, KUVA.y)), Vector2(KUVA.x, minf(koko.y, KUVA.y))))
	j.draw_rect(o, Color(0, 0, 0, 0.18), false, 1.0)
	j.draw_set_transform(c + Vector2(0, -r.size.y / 2.0).rotated(kulma), kulma + 0.06)
	j.draw_rect(Rect2(-19, -7, 38, 14), Color(0.95, 0.9, 0.65, 0.8))  # teippi
	j.draw_set_transform(Vector2.ZERO)


## Kolikkopino ja seteli kynällä ja puuvärillä.
static func _rahat(j: Control) -> void:
	j.draw_rect(Rect2(-36, -26, 72, 36), Color(0.72, 0.78, 0.66))
	j.draw_rect(Rect2(-36, -26, 72, 36), INK, false, 2.0)
	j.draw_arc(Vector2(0, -8), 11.0, 0, TAU, 20, INK, 1.5, true)
	j.draw_string(ThemeDB.fallback_font, Vector2(-34, -12), "mk", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, INK)
	for p: Vector2 in [Vector2(-18, 26), Vector2(-18, 20), Vector2(-18, 14), Vector2(12, 24), Vector2(12, 18)]:
		var v := PackedVector2Array()
		for k in 20:
			v.append(p + Vector2(cos(k * TAU / 20.0) * 15.0, sin(k * TAU / 20.0) * 5.5))
		j.draw_colored_polygon(v, Color(0.86, 0.68, 0.25))
		v.append(v[0])
		j.draw_polyline(v, INK, 1.5, true)
