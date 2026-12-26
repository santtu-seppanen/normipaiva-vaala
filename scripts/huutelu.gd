extends RefCounted
## Minipelin huutelu: kuulolla oleva hahmo (Santtu tai kuka tahansa lähellä) huutelee ohjeita, ja repliikki näkyy kuplana,
## jonka nokka osoittaa äänen suuntaan: puhujan paikka ruudulla tai, kun puhuja on ruudun ulkopuolella (oven tai seinän
## takana, kameran takana), ruudun reuna siihen suuntaan. Ei huutelijoita = ei mitään.
## Käyttö (wc_game.gd, ronttonen_game.gd):
##   const Huutelu := preload("res://scripts/huutelu.gd")
##   var _huutelu := Huutelu.new()
##   _huutelu.huutelijat = huutelijat; _huutelu.rivit = HUUDOT
##   _huutelu.huuda("laji")            # tilanteen mukaan; palauttaa true, jos repliikki lähti
##   _huutelu.askel(delta)             # joka ruutu
##   _huutelu.piirra(ci, cam, esteet, avain)  # HUD:n piirrossa; esteet = ruudun alueet, joita kupla ei saa peittää
## Kuplan paikka lasketaan ehdokasruudukosta ja pidetään samana, kunnes avain (pelin vaihe) tai kuplan koko muuttuu.

const MG := preload("res://scripts/mg_draw.gd")

signal huudettu(nimi: String, teksti: String)

const NOKKA := 64.0  # kuplan nokan pituus ruudun reunaan (px)
const NOKKA_PISIN := 240.0  # tätä kauempana olevaan puhujaan osoittaa lyhyt nokka (px): pitkä viiru kulkisi pelin yli
const NOKKA_ULOS := 52.0  # nokan pituus, kun puhuja ei ole kuvassa (px)
const LEVEYS := 300.0  # repliikin suurin leveys (px)
const TAUKO := 2.5  # edellisen kuplan jälkeen ennen seuraavaa (s)
const TARKEA_VALI := 1.6  # tärkeä ohje saa katkaista edellisen, kun se on näkynyt näin kauan (s)

## Kuulolla olevat: [{"nimi": String, "paikka": Vector3 (maailma, äänen lähtöpaikka), "mista": String ("tuvasta")}].
var huutelijat: Array = []
## laji -> [[kenelle ("" = kuka tahansa, muuten nimi pienellä), repliikki], ...].
var rivit: Dictionary = {}
var teksti := ""  # näkyvä repliikki
var kuka := ""  # "Nimi (mistä)"
var paikka := Vector3.ZERO  # maailman piste, josta ääni tulee
var aika := 0.0  # kuplaa jäljellä (s)
var ika := 99.0  # aikaa edellisen huudon alusta
var kesto := 0.0
var yla_raja := 124.0  # kuplan ylin paikka (px): tilan ja kerronnan alle
var _viime := ""
var _r := Rect2()
var _r_avain := "-"
var _ulkona := false  # puhuja kuvan ulkopuolella (karki)


func nakyy() -> bool:
	return aika > 0.0


func askel(delta: float) -> void:
	aika = maxf(aika - delta, 0.0)
	ika += delta


## Kuulolla oleva huutaa tilanteeseen sopivan repliikin. Huutojen välissä on tauko (edellinen kupla ja TAUKO), ja
## vähemmän tärkeät (tod < 1) jäävät joskus sanomatta, jottei huutelu ole jatkuvaa. Tärkeä ohje (virheen korjaus) saa
## katkaista edellisen. Sama repliikki ei tule kahdesti peräkkäin.
func huuda(laji: String, tod := 1.0, tarkea := false) -> bool:
	if huutelijat.is_empty() or not rivit.has(laji) or randf() > tod or ika < (TARKEA_VALI if tarkea else kesto + TAUKO):
		return false
	var h: Dictionary = huutelijat.pick_random()
	var nimi := str(h.get("nimi", "Joku"))
	var sopivat: Array = (rivit[laji] as Array).filter(func(l: Array) -> bool:
		return (l[0] == "" or l[0] == nimi.to_lower()) and l[1] != _viime)
	if sopivat.is_empty():
		return false
	var rivi: String = (sopivat.pick_random() as Array)[1]
	_viime = rivi
	var mista := str(h.get("mista", ""))
	teksti = rivi
	kuka = "%s%s" % [nimi, " (%s)" % mista if mista != "" else ""]
	_r_avain = "-"
	aika = clampf(1.8 + rivi.length() * 0.05, 2.6, 4.6)
	kesto = aika
	ika = 0.0
	paikka = h.get("paikka", Vector3.ZERO)
	huudettu.emit(nimi, rivi)
	return true


## Äänen suunta ruudulla: puhujan paikka, tai ruudun reunan piste siihen suuntaan (raja = alue, jonka sisällä nokan
## kärki pysyy: ei tilarivin eikä ohjepalkin päällä).
func karki(cam: Camera3D, s: Vector2) -> Vector2:
	var keski := s / 2.0
	var loc: Vector3 = cam.global_transform.affine_inverse() * paikka  # kameran avaruus: -Z eteen
	var sp: Vector2
	if loc.z < -0.05:
		sp = cam.unproject_position(paikka)
	else:
		var d := Vector2(loc.x, -loc.y)
		sp = keski + (d.normalized() if d.length() > 0.001 else Vector2.RIGHT) * s.length()
	var raja := Rect2(Vector2(14, 70), s - Vector2(28, 140))
	_ulkona = not raja.has_point(sp)
	if not _ulkona:
		return sp
	var v := sp - keski
	var k := INF
	if absf(v.x) > 0.001:
		k = minf(k, raja.size.x / 2.0 / absf(v.x))
	if absf(v.y) > 0.001:
		k = minf(k, raja.size.y / 2.0 / absf(v.y))
	return keski + v * k


## Ruudun alue, jonka maailman pisteet peittävät (kupla ei saa tulla päälle): pisteiden laatikko varalla kasvatettuna.
## Kameran takana olevat pisteet jäävät pois; tyhjä Rect2, jos mikään ei näy.
static func este(cam: Camera3D, pisteet: Array, vara: float, s: Vector2) -> Rect2:
	var r := Rect2()
	var eka := true
	for g: Vector3 in pisteet:
		if cam.is_position_behind(g):
			continue
		var p := cam.unproject_position(g)
		r = Rect2(p, Vector2.ZERO) if eka else r.expand(p)
		eka = false
	return Rect2() if eka else r.grow(vara).intersection(Rect2(Vector2.ZERO, s))


## Kupla ruudulle. esteet: Array[Rect2]. avain: kuplan paikka lasketaan uudelleen, kun avain vaihtuu (pelin vaihe).
## karki_fn (valinnainen): func(karki: Vector2) -> Vector2, jolla peli siirtää nokan kärkeä (esim. mittarin yli).
func piirra(ci: Control, cam: Camera3D, esteet: Array, avain := "", karki_fn := Callable()) -> void:
	if aika <= 0.0:
		return
	var s := ci.size
	var f := ThemeDB.fallback_font
	var tw := minf(maxf(f.get_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x,
		f.get_string_size(kuka, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x), LEVEYS)
	var th := f.get_multiline_string_size(teksti, HORIZONTAL_ALIGNMENT_LEFT, tw + 2.0, 19).y
	var koko := Vector2(tw + 36.0, th + 40.0)
	var k := karki(cam, s)
	if karki_fn.is_valid():
		k = karki_fn.call(k)
	if _r_avain != avain or _r.size != koko:
		_r_avain = avain
		_r = _kuplan_paikka(s, koko, k, esteet)
	elif not _ulkona and _r.grow(NOKKA * 0.4).has_point(k):  # puhuja tai kamera liikkui, ja kasvot jäivät kuplan alle
		_r = _kuplan_paikka(s, koko, k, esteet)
	elif not esteet.is_empty():
		# Kamera liikkui vaiheen aikana ja kupla jäi kohteen päälle: uusi paikka, jos se peittää selvästi vähemmän.
		var peitto := _peitto(_r, esteet)
		if peitto > _r.get_area() * 0.04:
			var uusi := _kuplan_paikka(s, koko, k, esteet)
			if _peitto(uusi, esteet) < peitto * 0.5:
				_r = uusi
	if _ulkona:
		# Puhuja ei ole kuvassa: lyhyt nokka näyttää vain suunnan (pitkä viiva kulkisi pelin kohteen yli). Nokka lähtee siltä
		# reunalta, jonka suunnassa puhuja on, ja kallistuu enintään 40° reunan normaalista (ei litteää viirua kulmasta).
		var d := k - _r.get_center()
		var pysty := absf(d.y) * _r.size.x >= absf(d.x) * _r.size.y
		var n := Vector2(0.0, 1.0 if d.y > 0.0 else -1.0) if pysty else Vector2(1.0 if d.x > 0.0 else -1.0, 0.0)
		var kanta: Vector2
		if pysty:
			kanta = Vector2(clampf(k.x, _r.position.x + 34.0, maxf(_r.position.x + 34.0, _r.end.x - 34.0)), _r.end.y if d.y > 0.0 else _r.position.y)
		else:
			kanta = Vector2(_r.end.x if d.x > 0.0 else _r.position.x, clampf(k.y, _r.position.y + 34.0, maxf(_r.position.y + 34.0, _r.end.y - 34.0)))
		k = kanta + n.rotated(clampf(n.angle_to(k - kanta), -0.7, 0.7)) * NOKKA_ULOS
		k.y = clampf(k.y, 98.0, s.y - 52.0)  # ei kerronnan eikä näppäinohjeen päälle
	elif k.distance_to(k.clamp(_r.position, _r.end)) > NOKKA_PISIN:
		var lahin := k.clamp(_r.position, _r.end)
		k = lahin + (k - lahin).normalized() * NOKKA_ULOS * 1.6
	MG.bubble(ci, _r, k, "", 19)
	ci.draw_string(f, _r.position + Vector2(18, 21), kuka, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.5, 0.34, 0.16))
	ci.draw_multiline_string(f, _r.position + Vector2(18, 26 + f.get_ascent(19)), teksti, HORIZONTAL_ALIGNMENT_LEFT, tw + 2.0, 19, 3,
		Color(0.1, 0.08, 0.06))


static func _peitto(r: Rect2, esteet: Array) -> float:
	var a := 0.0
	for e: Rect2 in esteet:
		a += r.intersection(e).get_area()
	return a


## Kuplan paikka: ehdokasruudukosta se, joka peittää esteitä vähiten ja on lähinnä äänen suuntaa (karki). Nokalle jää
## vähintään NOKKA pikseliä. Ylärivi (tila ja kerronta) ja alarivi (näppäinohje) jäävät vapaiksi.
func _kuplan_paikka(s: Vector2, koko: Vector2, k: Vector2, esteet: Array) -> Rect2:
	var paras := Rect2(Vector2(NOKKA, yla_raja), koko)
	var paras_v := INF
	var x1 := maxf(NOKKA, s.x - NOKKA - koko.x)
	var y1 := maxf(yla_raja, s.y - 76.0 - koko.y)
	for xi in 13:
		for yi in 9:
			var r := Rect2(Vector2(lerpf(NOKKA, x1, xi / 12.0), lerpf(yla_raja, y1, yi / 8.0)), koko)
			# Kuvan ulkopuolelta kuuluva ääni: suunnan näyttää lyhyt nokka, joten kupla saa olla kauempana (vapaassa kohdassa).
			var v := (r.get_center() - k).length() * (0.25 if _ulkona else 1.0)
			# ... ja esteen peittäminen painaa enemmän kuin matka: vapaa kohta kelpaa, vaikka se olisi ruudun toisella laidalla.
			for e: Rect2 in esteet:
				v += r.intersection(e).get_area() / (3.0 if _ulkona else 12.0)
			if r.grow(NOKKA * 0.6).has_point(k):  # nokka jäisi tyngäksi
				v += 400.0
			if v < paras_v:
				paras_v = v
				paras = r
	return paras
