extends Control
## ATK-kurssin mikron kuvaruutu (640 x 480): muistitesti ja käynnistys, Ikkunat-työpöytä ohjelmanhallintoineen, Kirjoitin, ilmoitukset ja
## DOS-kehote. Piirretään SubViewportiin, jonka kuva on kuvaputken lasissa (mikro386.gd, kuvaputki.gdshader). Peli (atk_game.gd) antaa
## osoittimen paikan ja painallukset; lupa(nimi) kertoo, saako toiminnon tehdä, ja tapahtui(nimi) kertoo, mitä tehtiin.

signal tapahtui(nimi: String)

const Kyltit := preload("res://scripts/kyltit.gd")
const KOKO := Vector2(640, 480)
const TYOPOYTA := Color(0.0, 0.47, 0.48)
const SININEN := Color(0.02, 0.05, 0.55)
const HARMAA := Color(0.76, 0.76, 0.76)
const MUSTE := Color(0.04, 0.04, 0.05)
const PM := Rect2(12, 10, 520, 184)  # ohjelmanhallinta
const KIRJOITIN := Vector2(336, 236)
const ALKU := Vector2(20, 150)  # Kirjoitin aukeaa tähän
const KOHDE := Rect2(Vector2(290, 226), KIRJOITIN)
const KUVAKKEET := [["Kirjoitin", "kirjoitin"], ["Laskin", "laskin"], ["Kello", "kello"], ["Pasianssi", "pasianssi"], ["DOS-kehote", "dos"]]
const VALIKKO := ["Uusi", "Avaa...", "Tallenna", "Tulosta", "Lopeta"]
const HAKEMISTO := [" Asema C nimiö KURSSI", " Hakemisto C:\\KURSSI", "", ".            <DIR>", "..           <DIR>", "KIRJOITA EXE     12 288", "NIMI     TXT  %9d",
	"PASIANSS EXE     45 056", "OHJEET   TXT      1 024", "        4 tiedostoa", ""]
const TUPLA := 0.5  # kaksoisnapsautuksen aika (s)
const MUISTI := 4096  # kt

var lupa := Callable()
var tila := "pois"  # pois, bios, lataus, tyopoyta, dos
var tila_t := 0.0
var aika := 0.0
var osoitin := Vector2(330, 330)
var nappi := false
var ikkuna := Rect2(ALKU, KIRJOITIN)
var auki := false  # Kirjoitin
var kiire := 0.0  # tiimalasi
var _kiire_tapahtuma := ""
var raahaa := false
var _ote := Vector2.ZERO
var teksti := ""
var valikko := false
var tallessa := false
var kohde := false  # raahauksen katkoviiva näkyy
var kirjoitus := false  # kohdistin vilkkuu tekstissä
var ilmoitus := {}  # {"otsikko", "rivit", "napit"}
var valittu := -1
var _tupla_t := -10.0
var _tupla_i := -1
var dos_rivi := ""
var dos_rivit: Array = []
var pasianssi := false  # naapurin kone
var _f: Font
var _b: Font
var _m: Font


func _init() -> void:
	size = KOKO
	_f = Kyltit.fontti()
	_b = Kyltit.fontti("lihava")
	_m = Kyltit.fontti("naytto")


## Uusi ruutu omaan näkymäänsä p:n lapseksi. Kuva: vp.get_texture().
static func nakyma(p: Node, jatkuva := true) -> Dictionary:
	var vp := SubViewport.new()
	vp.name = "Kuvaruutu"
	vp.size = Vector2i(KOKO * 2.0)
	vp.size_2d_override = Vector2i(KOKO)
	vp.size_2d_override_stretch = true
	vp.disable_3d = true
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if jatkuva else SubViewport.UPDATE_ONCE
	var r: Control = load("res://scripts/atk_ruutu.gd").new()
	vp.add_child(r)
	p.add_child(vp)
	return {"vp": vp, "ruutu": r}


func askel(delta: float) -> void:
	aika += delta
	tila_t += delta
	if kiire > 0.0:
		kiire -= delta
		if kiire <= 0.0:
			var n := _kiire_tapahtuma
			_kiire_tapahtuma = ""
			match n:
				"kirjoitin":
					auki = true
				"tallennus":
					tallessa = true
			tapahtui.emit(n)
	if raahaa:
		ikkuna.position = (osoitin - _ote).clamp(Vector2.ZERO, KOKO - ikkuna.size)
	if tila == "bios":
		if tila_t >= BIOS[2] and tila_t - delta < BIOS[2]:
			tapahtui.emit("piippaus")
		if tila_t >= BIOS[3]:
			_tilaan("lataus")
	elif tila == "lataus" and tila_t >= LATAUS:
		_tilaan("tyopoyta")
		tapahtui.emit("valmis")
	queue_redraw()


const BIOS := [0.5, 0.7, 2.7, 5.4]  # otsikko, muistitesti alkaa ja loppuu, Ikkunat käynnistyy
const LATAUS := 2.2


func _tilaan(t: String) -> void:
	tila = t
	tila_t = 0.0


func virta() -> void:
	_tilaan("bios")


func odota(s: float, n: String) -> void:
	kiire = s
	_kiire_tapahtuma = n


func _saa(n: String) -> bool:
	return not lupa.is_valid() or bool(lupa.call(n))


# --- Osoitin ja näppäimet -------------------------------------------------------------------------------------------------

func kuvake(i: int) -> Rect2:
	return Rect2(PM.position + Vector2(8 + i * 101, 58), Vector2(98, 92))


func kuvake_nimi(laji: String) -> Rect2:
	for i in KUVAKKEET.size():
		if KUVAKKEET[i][1] == laji:
			return kuvake(i)
	return Rect2()


func otsikko() -> Rect2:
	return Rect2(ikkuna.position + Vector2(28, 4), Vector2(ikkuna.size.x - 78, 24))


func valikon_nimi() -> Rect2:
	return Rect2(ikkuna.position + Vector2(6, 29), Vector2(74, 22))


func kohta(i: int) -> Rect2:
	return Rect2(ikkuna.position + Vector2(6, 53 + i * 25), Vector2(146, 25))


func _ilmoituksen_alue() -> Rect2:
	var k := Vector2(392, 82 + (ilmoitus.rivit as Array).size() * 24 + 34)
	return Rect2(((KOKO - k) / 2.0).floor(), k)


func ilmoituksen_nappi(i: int) -> Rect2:
	var a := _ilmoituksen_alue()
	var n := (ilmoitus.napit as Array).size()
	var w := 150.0
	return Rect2(a.position + Vector2(a.size.x / 2.0 - (n * w + (n - 1) * 16.0) / 2.0 + i * (w + 16.0), a.size.y - 48), Vector2(w, 32))


func paina() -> void:
	nappi = true
	if tila != "tyopoyta" or kiire > 0.0:
		return
	if not ilmoitus.is_empty():
		for i in (ilmoitus.napit as Array).size():
			if ilmoituksen_nappi(i).has_point(osoitin):
				tapahtui.emit("nappi:" + str(ilmoitus.napit[i]))
				return
		return
	if auki:
		if valikko:
			valikko = false
			for i in VALIKKO.size():
				if kohta(i).has_point(osoitin):
					tapahtui.emit("valikko:" + str(VALIKKO[i]))
					return
		if valikon_nimi().has_point(osoitin):
			valikko = _saa("valikko")
			return
		if otsikko().has_point(osoitin):
			raahaa = true
			_ote = osoitin - ikkuna.position
			return
		if ikkuna.has_point(osoitin):
			return
	for i in KUVAKKEET.size():
		if not kuvake(i).has_point(osoitin):
			continue
		if _tupla_i == i and aika - _tupla_t < TUPLA:
			_tupla_i = -1
			tapahtui.emit("avaa:" + str(KUVAKKEET[i][1]))
		else:
			if _tupla_i == i:
				tapahtui.emit("hidas:" + str(KUVAKKEET[i][1]))
			valittu = i
			_tupla_i = i
			_tupla_t = aika
		return
	valittu = -1


func paasta() -> void:
	nappi = false
	if raahaa:
		raahaa = false
		tapahtui.emit("siirretty")


func dos_auki() -> void:
	_tilaan("dos")
	dos_rivit = ["", "C:\\KURSSI>"]
	dos_rivi = ""


## Enter DOS-kehotteessa: palauttaa komennon isoilla kirjaimilla.
func dos_enter() -> String:
	var k := dos_rivi.strip_edges().to_upper()
	dos_rivit[dos_rivit.size() - 1] = "C:\\KURSSI>" + dos_rivi
	dos_rivi = ""
	if k == "DIR":
		for l: String in HAKEMISTO:
			dos_rivit.append(l % teksti.length() if l.contains("%") else l)
	elif k != "":
		dos_rivit.append("Virheellinen komento tai tiedostonimi")
	dos_rivit.append("C:\\KURSSI>")
	while dos_rivit.size() > 19:
		dos_rivit.pop_front()
	return k


# --- Piirto ---------------------------------------------------------------------------------------------------------------

func _t(p: Vector2, t: String, koko: int, c: Color, f: Font = null, lev := -1.0, tasaus := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var fo := f if f != null else _f
	draw_string(fo, p, t, tasaus, lev, koko, c)
	return fo.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x


func _draw() -> void:
	match tila:
		"pois":
			draw_rect(Rect2(Vector2.ZERO, KOKO), Color.BLACK)
		"bios":
			_piirra_bios()
		"lataus":
			_piirra_lataus()
		"dos":
			_piirra_dos()
		_:
			_piirra_tyopoyta()


const TEKSTI := Color(0.76, 0.78, 0.76)


func _piirra_bios() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color.BLACK)
	if tila_t < BIOS[0]:
		return
	var vaalea := Color(0.95, 0.95, 0.9)
	_t(Vector2(14, 30), "KAINUU-BIOS versio 3.10   (C) 1991", 18, vaalea, _m)
	_t(Vector2(14, 53), "Suoritin 386DX-33, matikkasuoritin puuttuu", 18, TEKSTI, _m)
	var u := clampf((tila_t - BIOS[1]) / (BIOS[2] - BIOS[1]), 0.0, 1.0)
	_t(Vector2(14, 99), "Muistitesti: %5d kt%s" % [int(u * MUISTI / 64.0) * 64, " OK" if u >= 1.0 else ""], 18, TEKSTI, _m)
	var s := tila_t - BIOS[2]
	var laitteet := ["Levyasema A:  1,44 Mt  3,5 tuumaa", "Levyasema B:  1,2 Mt   5,25 tuumaa", "Kovalevy  C:  85 Mt", "Hiiri löytyi portista 1"]
	for i in laitteet.size():
		if s > 0.3 + i * 0.3:
			_t(Vector2(14, 145 + i * 23), laitteet[i], 18, TEKSTI, _m)
	if s > 1.6:
		var komento := "IKKUNAT".left(int(maxf(0.0, s - 1.8) * 11.0))
		_t(Vector2(14, 283), "C:\\>" + komento + ("_" if int(aika * 4.0) % 2 == 0 else ""), 18, vaalea, _m)


## Latauskuva: punapuitteinen talon ikkuna verhoineen ja pelargonia.
func _piirra_lataus() -> void:
	for i in 24:
		draw_rect(Rect2(0, i * 20.0, 640, 20.5), Color(0.05, 0.09, 0.42).lerp(Color(0.18, 0.42, 0.72), i / 23.0))
	var c := Vector2(320, 196)
	var pun := Color(0.70, 0.12, 0.10)
	draw_rect(Rect2(c - Vector2(112, 112), Vector2(224, 224)), Color(0.02, 0.03, 0.15, 0.5))
	draw_rect(Rect2(c - Vector2(120, 120), Vector2(224, 224)), pun)
	draw_rect(Rect2(c - Vector2(120, 120), Vector2(224, 6)), pun.lightened(0.3))
	var o := c - Vector2(8, 8)
	for q: Array in [[-1, -1, Color(0.98, 0.86, 0.45)], [0, -1, Color(0.60, 0.84, 0.96)], [-1, 0, Color(0.52, 0.80, 0.55)], [0, 0, Color(0.96, 0.66, 0.50)]]:
		var r := Rect2(o + Vector2(q[0] * 98 + (0 if q[0] < 0 else 6) - (6 if q[0] < 0 else 0), q[1] * 98 + (0 if q[1] < 0 else 6) - (6 if q[1] < 0 else 0)), Vector2(98, 98))
		draw_rect(r, q[2])
		draw_colored_polygon(PackedVector2Array([r.position + Vector2(12, 0), r.position + Vector2(40, 0), r.position + Vector2(0, 52), r.position + Vector2(0, 16)]), Color(1, 1, 1, 0.35))
	for s: float in [-1.0, 1.0]:  # verhot
		var v := PackedVector2Array([o + Vector2(s * 104, -104), o + Vector2(s * 20, -104), o + Vector2(s * 48, -58), o + Vector2(s * 78, -10), o + Vector2(s * 88, 40), o + Vector2(s * 104, 40)])
		draw_colored_polygon(v, Color(0.97, 0.97, 0.94))
		for k in 4:
			draw_line(o + Vector2(s * (98 - k * 17), -104), o + Vector2(s * (101 - k * 5), 38 - k * 14), Color(0.80, 0.82, 0.86), 2.0)
	# Pelargonia laudalla
	draw_rect(Rect2(o + Vector2(-124, 104), Vector2(248, 12)), Color(0.86, 0.82, 0.74))
	draw_colored_polygon(PackedVector2Array([o + Vector2(26, 74), o + Vector2(66, 74), o + Vector2(60, 104), o + Vector2(32, 104)]), Color(0.72, 0.36, 0.20))
	for k in 7:
		draw_circle(o + Vector2(46 + cos(k * 0.9) * 22, 60 + sin(k * 0.9) * 13), 10, Color(0.16, 0.44, 0.18).lightened(0.06 * (k % 3)))
	for k in 5:
		draw_circle(o + Vector2(30 + k * 9, 38 - (k % 2) * 9), 7, Color(0.88, 0.16, 0.26).lightened(0.08 * (k % 3)))
	_t(Vector2(0, 372), "IKKUNAT", 58, Color.WHITE, _b, 640, HORIZONTAL_ALIGNMENT_CENTER)
	_t(Vector2(0, 402), "versio 3 suomi", 20, Color(0.88, 0.93, 1.0), _f, 640, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(200, 426, 240, 14), Color(0.02, 0.03, 0.2))
	for k in int(12.0 * clampf(tila_t / LATAUS, 0.0, 1.0) + 0.5):
		draw_rect(Rect2(203 + k * 19.7, 429, 17, 8), Color(0.98, 0.86, 0.45))


func _piirra_dos() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), Color.BLACK)
	for i in dos_rivit.size():
		var l: String = dos_rivit[i]
		if i == dos_rivit.size() - 1:
			l += dos_rivi + ("_" if int(aika * 3.0) % 2 == 0 else "")
		_t(Vector2(14, 466 - (dos_rivit.size() - 1 - i) * 24), l, 19, TEKSTI, _m)  # kehote alareunassa kuin täyteen vieritetyllä ruudulla


## Kohotettu tai painettu pinta: vaalea ylä- ja vasen reuna, tumma ala- ja oikea reuna.
func _kohouma(r: Rect2, alas := false, w := 2.0, pohja := HARMAA) -> void:
	draw_rect(r, pohja)
	var v := Color.WHITE if not alas else Color(0.42, 0.42, 0.42)
	var t := Color(0.42, 0.42, 0.42) if not alas else Color.WHITE
	draw_rect(Rect2(r.position, Vector2(r.size.x, w)), v)
	draw_rect(Rect2(r.position, Vector2(w, r.size.y)), v)
	draw_rect(Rect2(r.position + Vector2(0, r.size.y - w), Vector2(r.size.x, w)), t)
	draw_rect(Rect2(r.position + Vector2(r.size.x - w, 0), Vector2(w, r.size.y)), t)


func _kehys(r: Rect2, otsake: String, aktiivinen: bool, valikot: Array, auki_valikko := false) -> void:
	draw_rect(Rect2(r.position + Vector2(5, 5), r.size), Color(0, 0, 0, 0.25))
	draw_rect(r.grow(1), MUSTE)
	draw_rect(r, HARMAA)
	for p: Vector2 in [Vector2(0, 28), Vector2(0, r.size.y - 28)]:  # kulmien saumat
		draw_line(r.position + p, r.position + p + Vector2(4, 0), MUSTE, 1.0)
		draw_line(r.position + p + Vector2(r.size.x - 4, 0), r.position + p + Vector2(r.size.x, 0), MUSTE, 1.0)
	draw_rect(r.grow(-3.5), MUSTE, false, 1.0)
	var o := Rect2(r.position + Vector2(4, 4), Vector2(r.size.x - 8, 24))
	draw_rect(o, SININEN if aktiivinen else Color(0.52, 0.52, 0.54))
	_t(o.position + Vector2(0, 18), otsake, 17, Color.WHITE, _b, o.size.x - 20, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(Rect2(o.position, Vector2(24, 24)), HARMAA)
	draw_rect(Rect2(o.position + Vector2(5, 10), Vector2(14, 5)), MUSTE)
	draw_rect(Rect2(o.position + Vector2(6, 11), Vector2(12, 3)), Color.WHITE)
	for k in 2:
		var b := Rect2(o.end - Vector2(24 + k * 25, 24), Vector2(24, 24))
		_kohouma(b)
		var c := b.get_center()
		var s := -1.0 if k == 0 else 1.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -2.5 * s), c + Vector2(5, -2.5 * s), c + Vector2(0, 3.5 * s)]), MUSTE)
	var m := Rect2(o.position + Vector2(0, 25), Vector2(o.size.x, 22))
	draw_rect(m, Color(0.98, 0.98, 0.97))
	var x := m.position.x + 8.0
	for i in valikot.size():
		var w := _f.get_string_size(valikot[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		if auki_valikko and i == 0:
			draw_rect(Rect2(x - 6, m.position.y, w + 12, 22), SININEN)
		var c := Color.WHITE if auki_valikko and i == 0 else MUSTE
		_t(Vector2(x, m.position.y + 17), valikot[i], 16, c)
		draw_rect(Rect2(x, m.position.y + 19, _f.get_string_size(str(valikot[i]).left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, 1.2), c)
		x += w + 18.0
	draw_rect(Rect2(m.position + Vector2(0, 22), Vector2(m.size.x, 1)), MUSTE)


func _piirra_tyopoyta() -> void:
	draw_rect(Rect2(Vector2.ZERO, KOKO), TYOPOYTA)
	if pasianssi:
		_piirra_pasianssi()
	else:
		_piirra_hallinta()
	if kohde:
		var p := [KOHDE.position, Vector2(KOHDE.end.x, KOHDE.position.y), KOHDE.end, Vector2(KOHDE.position.x, KOHDE.end.y)]
		var kelt := Color(1.0, 0.98, 0.5)
		for k in 4:
			draw_dashed_line(p[k], p[(k + 1) % 4], kelt, 3.0, 10.0)
		if ikkuna.position.distance_to(KOHDE.position) > 60.0:
			_t(KOHDE.end - Vector2(150, 14), "Tähän", 22, kelt, _b, 140, HORIZONTAL_ALIGNMENT_RIGHT)
	if auki:
		_piirra_kirjoitin()
	if not ilmoitus.is_empty():
		_piirra_ilmoitus()
	_piirra_osoitin()


func _piirra_hallinta() -> void:
	_kehys(PM, "Ohjelmanhallinta", not auki, ["Tiedosto", "Asetukset", "Ikkuna", "Ohje"])
	var sis := Rect2(PM.position + Vector2(4, 52), PM.size - Vector2(8, 56))
	draw_rect(sis, Color.WHITE)
	for i in KUVAKKEET.size():
		var r := kuvake(i)
		var ic := r.position + Vector2(r.size.x / 2.0, 34)
		draw_set_transform(ic, 0.0, Vector2.ONE * 1.45)
		_piirra_kuvake(KUVAKKEET[i][1])
		draw_set_transform(Vector2.ZERO)
		var w := _f.get_string_size(KUVAKKEET[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var lr := Rect2(ic + Vector2(-w / 2.0 - 4, 32), Vector2(w + 8, 21))
		if i == valittu:
			draw_rect(lr, SININEN)
		_t(lr.position + Vector2(4, 16), KUVAKKEET[i][0], 16, Color.WHITE if i == valittu else MUSTE)


func _piirra_kirjoitin() -> void:
	_kehys(ikkuna, "Kirjoitin - " + ("NIMI.TXT" if tallessa else "(Nimetön)"), ilmoitus.is_empty(), ["Tiedosto", "Muokkaa", "Ohje"], valikko)
	var a := Rect2(ikkuna.position + Vector2(4, 52), ikkuna.size - Vector2(8, 56))
	draw_rect(a, Color.WHITE)
	var v := Rect2(a.end - Vector2(20, a.size.y), Vector2(20, a.size.y))  # vierityspalkit
	var h := Rect2(a.position + Vector2(0, a.size.y - 20), Vector2(a.size.x - 20, 20))
	for b: Rect2 in [v, h]:
		draw_rect(b, Color(0.86, 0.86, 0.87))
		draw_rect(b, MUSTE, false, 1.0)
	for q: Array in [[Rect2(v.position, Vector2(20, 20)), Vector2.UP], [Rect2(v.end - Vector2(20, 40), Vector2(20, 20)), Vector2.DOWN], [Rect2(h.position, Vector2(20, 20)), Vector2.LEFT], [Rect2(h.end - Vector2(20, 20), Vector2(20, 20)), Vector2.RIGHT]]:
		_kohouma((q[0] as Rect2).grow(-1))
		var c: Vector2 = (q[0] as Rect2).get_center()
		var d: Vector2 = q[1]
		var s := d.orthogonal()
		draw_colored_polygon(PackedVector2Array([c + d * 5, c - d * 3 + s * 5, c - d * 3 - s * 5]), MUSTE)
	_kohouma(Rect2(v.position + Vector2(1, 21), Vector2(18, 18)))
	_kohouma(Rect2(h.position + Vector2(21, 1), Vector2(18, 18)))
	_kohouma(Rect2(a.end - Vector2(20, 20), Vector2(20, 20)), false, 0.0)
	var p := a.position + Vector2(10, 26)
	_t(p, "Harjoitus 1", 20, Color(0.22, 0.22, 0.28), _m)
	_t(p + Vector2(0, 28), "Minun nimeni on", 20, Color(0.22, 0.22, 0.28), _m)
	var w := _t(p + Vector2(0, 68), teksti, 32, MUSTE, _m)
	if kirjoitus and int(aika * 3.0) % 2 == 0:
		draw_rect(Rect2(p + Vector2(w + 2, 42), Vector2(3, 32)), MUSTE)
	if valikko:
		var mr := Rect2(kohta(0).position, Vector2(kohta(0).size.x, VALIKKO.size() * 25.0))
		draw_rect(Rect2(mr.position + Vector2(4, 4), mr.size), Color(0, 0, 0, 0.3))
		draw_rect(mr.grow(1.5), MUSTE)
		draw_rect(mr, Color(0.98, 0.98, 0.97))
		for i in VALIKKO.size():
			var ir := kohta(i)
			var paalla := ir.has_point(osoitin)
			if paalla:
				draw_rect(ir, SININEN)
			_t(ir.position + Vector2(16, 18), VALIKKO[i], 17, Color.WHITE if paalla else MUSTE)


func _piirra_ilmoitus() -> void:
	var a := _ilmoituksen_alue()
	draw_rect(Rect2(a.position + Vector2(6, 6), a.size), Color(0, 0, 0, 0.35))
	draw_rect(a.grow(1.5), MUSTE)
	_kohouma(a)
	draw_rect(Rect2(a.position + Vector2(4, 4), Vector2(a.size.x - 8, 25)), SININEN)
	_t(a.position + Vector2(4, 22), ilmoitus.otsikko, 17, Color.WHITE, _b, a.size.x - 8, HORIZONTAL_ALIGNMENT_CENTER)
	var c := a.position + Vector2(40, 68)
	draw_circle(c, 21, MUSTE)
	draw_circle(c, 19.5, Color(1.0, 0.86, 0.20))
	draw_rect(Rect2(c + Vector2(-2.6, -12), Vector2(5.2, 15)), MUSTE)
	draw_circle(c + Vector2(0, 9), 3.2, MUSTE)
	for i in (ilmoitus.rivit as Array).size():
		_t(a.position + Vector2(76, 60 + i * 24), ilmoitus.rivit[i], 17, MUSTE)
	for i in (ilmoitus.napit as Array).size():
		var r := ilmoituksen_nappi(i)
		draw_rect(r.grow(1.5), MUSTE)
		_kohouma(r, nappi and r.has_point(osoitin))
		_t(r.position + Vector2(0, 22), ilmoitus.napit[i], 17, MUSTE, _b if i == 0 else _f, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


func _piirra_osoitin() -> void:
	var p := osoitin
	if kiire > 0.0:
		draw_set_transform(p, floorf(aika * 1.4) * PI if fmod(aika * 1.4, 1.0) > 0.25 else floorf(aika * 1.4) * PI - PI * (1.0 - fmod(aika * 1.4, 1.0) * 4.0), Vector2.ONE * 1.5)
		draw_rect(Rect2(-10, -15, 20, 4), MUSTE)
		draw_rect(Rect2(-10, 11, 20, 4), MUSTE)
		for s: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(-8, s * 11), Vector2(8, s * 11), Vector2(0, 0)]), Color.WHITE)
			draw_polyline(PackedVector2Array([Vector2(-8, s * 11), Vector2(0, 0), Vector2(8, s * 11)]), MUSTE, 1.6)
		draw_colored_polygon(PackedVector2Array([Vector2(-6, 10.5), Vector2(6, 10.5), Vector2(0, 5)]), Color(0.85, 0.62, 0.2))
		draw_set_transform(Vector2.ZERO)
		return
	var n := PackedVector2Array([Vector2(0, 0), Vector2(0, 25), Vector2(6, 19.5), Vector2(10.5, 29), Vector2(15, 27), Vector2(10.5, 17.5), Vector2(18, 17.5)])
	for i in n.size():
		n[i] += p
	draw_colored_polygon(n, Color.WHITE)
	n.append(p)
	draw_polyline(n, MUSTE, 1.8)


## Kuvakkeet noin 44 kuvapisteen kokoisina origon ympärille (mittakaava 1,45 kutsujalta).
func _piirra_kuvake(laji: String) -> void:
	match laji:
		"kirjoitin":  # paperiarkki ja täytekynä
			draw_rect(Rect2(-13, -15, 26, 32), Color(0.45, 0.45, 0.48))
			draw_rect(Rect2(-15, -17, 26, 32), Color.WHITE)
			draw_rect(Rect2(-15, -17, 26, 32), MUSTE, false, 1.0)
			for k in 5:
				draw_line(Vector2(-11, -11 + k * 5), Vector2(6 - (k % 2) * 5, -11 + k * 5), Color(0.25, 0.3, 0.7), 1.2)
			draw_colored_polygon(PackedVector2Array([Vector2(1, 13), Vector2(4, 5), Vector2(15, -10), Vector2(19, -7), Vector2(8, 8)]), Color(0.10, 0.35, 0.16))
			draw_colored_polygon(PackedVector2Array([Vector2(1, 13), Vector2(4, 5), Vector2(8, 8)]), Color(0.92, 0.76, 0.25))
			draw_line(Vector2(5.5, 6), Vector2(16.5, -8.5), Color(0.45, 0.75, 0.5), 1.0)
		"laskin":
			draw_rect(Rect2(-11, -15, 26, 34), Color(0.35, 0.35, 0.38))
			draw_rect(Rect2(-13, -17, 26, 34), Color(0.62, 0.62, 0.66))
			draw_rect(Rect2(-13, -17, 26, 34), MUSTE, false, 1.0)
			draw_rect(Rect2(-10, -14, 20, 8), Color(0.70, 0.84, 0.62))
			_t(Vector2(-9, -7.5), "1996", 8, MUSTE, _m)
			for r in 4:
				for k in 4:
					draw_rect(Rect2(-10 + k * 5.2, -3 + r * 4.8, 4, 3.4), Color(0.82, 0.18, 0.14) if k == 3 else Color(0.16, 0.16, 0.18))
		"kello":
			draw_circle(Vector2(1.5, 1.5), 17, Color(0.45, 0.45, 0.48))
			draw_circle(Vector2.ZERO, 17, Color(0.70, 0.12, 0.10))
			draw_circle(Vector2.ZERO, 14, Color.WHITE)
			draw_arc(Vector2.ZERO, 17, 0.0, TAU, 32, MUSTE, 1.2)
			for k in 12:
				draw_line(Vector2.from_angle(k * TAU / 12.0) * 11.0, Vector2.from_angle(k * TAU / 12.0) * 13.0, MUSTE, 1.4 if k % 3 == 0 else 0.7)
			draw_line(Vector2.ZERO, Vector2(-1.5, -10), MUSTE, 1.5)
			draw_line(Vector2.ZERO, Vector2(-7, -3.5), MUSTE, 2.0)
		"pasianssi":
			for k in 3:
				draw_set_transform_matrix(Transform2D(-0.32 + k * 0.32, Vector2(1.45, 1.45), 0.0, _kuvake_paikka(3) + Vector2(-9 + k * 9, 2 + absf(k - 1) * 3) * 1.45))
				draw_rect(Rect2(-8, -14, 17, 26), Color.WHITE)
				draw_rect(Rect2(-8, -14, 17, 26), MUSTE, false, 1.0)
				if k == 0:
					draw_rect(Rect2(-6, -12, 13, 22), Color(0.15, 0.25, 0.65))
				else:
					var c := Color(0.82, 0.08, 0.1) if k == 2 else MUSTE
					draw_colored_polygon(PackedVector2Array([Vector2(0.5, -7), Vector2(5, 0), Vector2(0.5, 7), Vector2(-4, 0)]), c)
		"dos":
			draw_rect(Rect2(-17, -13, 38, 30), Color(0.45, 0.45, 0.48))
			draw_rect(Rect2(-19, -15, 38, 30), Color(0.80, 0.78, 0.70))
			draw_rect(Rect2(-19, -15, 38, 30), MUSTE, false, 1.0)
			draw_rect(Rect2(-16, -12, 32, 24), MUSTE)
			_t(Vector2(-14, 1), "C:\\>", 12, Color(0.75, 0.95, 0.75), _m)


func _kuvake_paikka(i: int) -> Vector2:
	var r := kuvake(i)
	return r.position + Vector2(r.size.x / 2.0, 34)


## Pasianssi (naapurin kone): vihreä pöytä ja seitsemän pinoa.
func _piirra_pasianssi() -> void:
	var r := Rect2(30, 24, 580, 430)
	_kehys(r, "Pasianssi", true, ["Peli", "Ohje"])
	draw_rect(Rect2(r.position + Vector2(4, 52), r.size - Vector2(8, 56)), Color(0.02, 0.42, 0.16))
	var kortti := func(p: Vector2, selka: bool, arvo: String, puna: bool) -> void:
		draw_rect(Rect2(p, Vector2(64, 88)), Color(0.15, 0.25, 0.65) if selka else Color.WHITE)
		if selka:
			draw_rect(Rect2(p + Vector2(4, 4), Vector2(56, 80)), Color(0.65, 0.75, 0.95), false, 2.0)
		else:
			var c := Color(0.82, 0.08, 0.1) if puna else MUSTE
			_t(p + Vector2(5, 20), arvo, 20, c, _b)
			draw_colored_polygon(PackedVector2Array([p + Vector2(32, 32), p + Vector2(45, 52), p + Vector2(32, 72), p + Vector2(19, 52)]), c)
		draw_rect(Rect2(p, Vector2(64, 88)), MUSTE, false, 1.2)
	kortti.call(r.position + Vector2(16, 62), true, "", false)
	kortti.call(r.position + Vector2(94, 62), false, "9", true)
	for k in 4:
		draw_rect(Rect2(r.position + Vector2(250 + k * 78, 62), Vector2(64, 88)), Color(0.01, 0.30, 0.11), false, 2.0)
	var arvot := ["K", "4", "J", "10", "2", "Q", "7"]
	for k in 7:
		for j in k + 1:
			kortti.call(r.position + Vector2(16 + k * 78, 168 + j * 18), j < k, arvot[k], k % 3 != 1)
