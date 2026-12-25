extends RefCounted
## Vaalan Karhun urheilutalon liikuntasalin osat: kuori, kenttäviivat, puolapuut, korit, tulostaulu, patjat ja penkit. Sama sali on
## nuorisodiskossa pimennettynä (urheilutalo_interior.gd, tumma = true) ja salibandyillassa valot päällä (salibandy_game.gd), jossa
## ovat lisäksi seinävalaisimet, varaston ovi, salibandymaalit ja vuoron tavarat (pullot, mailat, pallosanko, kartiot).
## Esikuvat (Wikimedia Commons, haettu 2026-12-25; urheilutalon omaa sisäkuvaa ei ole): "Floorball goal.jpg" ja "Floorball goal
## 20190613.jpg" (maali: pyöreä punainen putki pyöristetyin kulmin, ylhäällä lyhyempi syvyys kuin alhaalla, valkoinen vinoruutuverkko),
## "Sporta apakškomisija apmeklē NBS sporta bāzi (6749245489).jpg" (kaukalo: puolimetriset valkoiset levyt parin metrin paloina,
## saumat ja tuet ulkopuolella), "Vybavení školy.jpg" (koulun sali: puolapuut puupaneelin edessä, korilevyt, yläikkunat, kenttäviivat).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")

const HALF := Vector2(13.0, 8.5)
const PUU := Color(0.74, 0.55, 0.32)
const PUU_TUMMA := Color(0.42, 0.28, 0.15)
const PANEELI_Y := 1.3


static func _varjostin(polku: String, o: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(polku)
	for k: String in o:
		m.set_shader_parameter(k, o[k])
	return m


## Lamelliparketti, kalkkihiekkatiiliseinä ja puupaneeli alaosassa: [lattia, seinä]. Valoisassa salissa omat varjostimet
## (shaders/sali_lattia ja sali_seina), joiden kuvio on suodatettu: sali näkyy pelissä 20 metrin päästä, ja kalusteet.gd:n huoneisiin
## tehty suodattamaton kuvio väreili ja piirtyi paneelissa renkaiksi. palkki_y = seinän yläreunan betonipalkin alareuna.
static func pinnat(tumma := false, palkki_y := 100.0) -> Array:
	if tumma:
		return [K.lattia(1, Color(0.4, 0.225, 0.1), Color(0.31, 0.165, 0.07), 0.16),
			K.tapetti(Color(0.1, 0.1, 0.12), Color(0.2, 0.2, 0.23), Color(0.24, 0.24, 0.27), 5, 0.26, 0.15, PANEELI_Y, Color(0.2, 0.125, 0.07))]
	return [_varjostin("res://shaders/sali_lattia.gdshader", {"v1": Color(0.82, 0.62, 0.36), "v2": Color(0.7, 0.49, 0.26), "koko": 0.16}),
		_varjostin("res://shaders/sali_seina.gdshader", {"tiili": Color(0.84, 0.82, 0.76), "tiili2": Color(0.91, 0.89, 0.84), "laasti": Color(0.72, 0.7, 0.65),
			"paneeli": Color(0.66, 0.45, 0.24), "paneeli_y": PANEELI_Y, "palkki_y": palkki_y, "palkki": Color(0.9, 0.89, 0.85)})]


## Pallolta suojaavat puurimat ikkunan edessä: juuri ikkuna-aukon keskellä alareunassa, +Z huoneeseen. Yksi verkko (rimoja on
## kymmeniä, eikä 3 cm:n riman syy erotu).
static func ikkunan_rimat(w: float, h: float, c := PUU) -> Node3D:
	var n := Node3D.new()
	n.name = "Rimat"
	var e := S.Era.new()
	var kpl := roundi(w / 0.3)
	for i in kpl:
		e.laatikko(Vector3(0.03, h + 0.12, 0.03), Vector3(-w / 2.0 + (i + 0.5) * w / kpl, h / 2.0 + 0.01, 0.12), c.lightened(0.04 * (i % 2)))
	for y: float in [0.05, h - 0.04]:
		e.laatikko(Vector3(w + 0.1, 0.04, 0.12), Vector3(0, y, 0.06), c.darkened(0.06))
	e.valmis(n, "Rimat")
	return n


## Kenttäviivat: koripallo (keltainen), lentopallo (valkoinen) ja sulkapallo (sininen) kaarineen samaan verkkoon.
static func kenttaviivat(p: Node3D, tumma := false, sulkapallo := true) -> void:
	var e := S.Era.new()
	var kelta := Color(0.6, 0.48, 0.14) if tumma else Color(0.86, 0.66, 0.2)
	var valk := Color(0.55, 0.54, 0.5) if tumma else Color(0.9, 0.87, 0.8)
	var sini := Color(0.14, 0.26, 0.5) if tumma else Color(0.22, 0.38, 0.66)
	var viiva := func(a: Vector2, b: Vector2, c: Color, y := 0.003, lev := 0.05) -> void:
		var d := b - a
		e.laatikko(Vector3(d.length() + lev, 0.002, lev), Vector3((a.x + b.x) * 0.5, y, (a.y + b.y) * 0.5), c, Vector3(0, -rad_to_deg(d.angle()), 0))
	var suora := func(hx: float, hz: float, c: Color, y: float) -> void:
		for s: float in [-1.0, 1.0]:
			viiva.call(Vector2(-hx, s * hz), Vector2(hx, s * hz), c, y)
			viiva.call(Vector2(s * hx, -hz), Vector2(s * hx, hz), c, y)
	var kaari := func(k: Vector2, r: float, a0: float, a1: float, n: int, c: Color, y: float) -> void:
		for i in n:
			var a := k + Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / n))) * r
			var q := k + Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i + 1) / n))) * r
			viiva.call(a, q, c, y)
	suora.call(HALF.x - 0.9, HALF.y - 1.3, kelta, 0.003)
	viiva.call(Vector2(0, -HALF.y + 1.3), Vector2(0, HALF.y - 1.3), kelta)
	kaari.call(Vector2.ZERO, 1.8, 0.0, 360.0, 36, kelta, 0.003)
	for s: float in [-1.0, 1.0]:
		var paa := s * (HALF.x - 0.9)
		for z: float in [-1.8, 1.8]:
			viiva.call(Vector2(paa, z), Vector2(paa - s * 5.0, z), kelta)
		viiva.call(Vector2(paa - s * 5.0, -1.8), Vector2(paa - s * 5.0, 1.8), kelta)
		kaari.call(Vector2(paa - s * 5.0, 0), 1.8, 90.0 if s > 0.0 else -90.0, 270.0 if s > 0.0 else 90.0, 18, kelta, 0.003)
	suora.call(9.0, 4.5, valk, 0.005)
	for x: float in [-3.0, 3.0]:
		viiva.call(Vector2(x, -4.5), Vector2(x, 4.5), valk, 0.005)
	for s: float in ([-1.0, 1.0] if sulkapallo else []):
		for z: float in [-3.05, 3.05]:
			viiva.call(Vector2(s * 7.4 - 2.6, z), Vector2(s * 7.4 + 2.6, z), sini, 0.007, 0.04)
		for x: float in [4.8, 10.0]:
			viiva.call(Vector2(s * x, -3.05), Vector2(s * x, 3.05), sini, 0.007, 0.04)
	e.valmis(p, "Kenttaviivat").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Puolapuut takaseinällä: metrin levyiset lohkot (xs = keskikohdat), pystypuut ja 14 pyöreää puolaa.
static func puolapuut(p: Node3D, xs: Array, tumma := false) -> void:
	var e := S.Era.new()
	var c := PUU_TUMMA if tumma else PUU
	var z := -HALF.y
	for x: float in xs:
		for s: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.035, 2.7, 0.12), Vector3(x + s * 0.48, 1.47, z + 0.09), c.darkened(0.15))
		for i in 14:
			var ulos := 0.05 if i < 13 else 0.11  # ylin puola on muita ulompana
			e.b.add(B.cyl(0.02, 0.02, 0.93, 8), Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1.0, 1.0, 0.75)), Vector3(x, 0.26 + i * 0.19, z + 0.07 + ulos)),
				c.lightened(0.05 * ((i * 3 + int(x)) % 3)))
	e.valmis(p, "Puolapuut")


## Koripallokori päätyseinän keskellä (s = -1 vasen, 1 oikea): putkiteline, levy kehyksineen, rengas ja verkko.
static func kori(p: Node3D, s: float, tumma := false) -> void:
	var x := s * (HALF.x - 1.15)
	var m := K.emali(Color(0.3, 0.32, 0.35))
	for z: float in [-0.5, 0.5]:
		K.putki(p, Vector3(s * HALF.x, 3.75, z), Vector3(x + s * 0.03, 3.6, z * 0.8), 0.025, m)
		K.putki(p, Vector3(s * HALF.x, 2.7, z), Vector3(x + s * 0.03, 3.05, z * 0.8), 0.02, m)
	var e := S.Era.new()
	e.laatikko(Vector3(0.03, 1.05, 1.8), Vector3(x, 3.42, 0), Color(0.62, 0.62, 0.6) if tumma else Color(0.95, 0.95, 0.93))
	var et := x - s * 0.0165
	var ora := Color(0.75, 0.28, 0.06) if tumma else Color(0.9, 0.34, 0.08)
	for y: float in [2.92, 3.92]:
		e.laatikko(Vector3(0.004, 0.05, 1.8), Vector3(et, y, 0), ora)
	for z: float in [-0.875, 0.875]:
		e.laatikko(Vector3(0.004, 1.05, 0.05), Vector3(et, 3.42, z), ora)
	for y: float in [3.1, 3.55]:
		e.laatikko(Vector3(0.004, 0.05, 0.62), Vector3(et, y, 0), ora)
	for z: float in [-0.285, 0.285]:
		e.laatikko(Vector3(0.004, 0.45, 0.05), Vector3(et, 3.33, z), ora)
	var k := Vector3(x - s * 0.4, 3.05, 0)
	e.laatikko(Vector3(0.17, 0.05, 0.12), Vector3(x - s * 0.09, 3.04, 0), ora)
	for i in 24:
		var a := TAU * i / 24.0
		e.laatikko(Vector3(0.018, 0.018, 0.064), k + Vector3(cos(a), 0, sin(a)) * 0.23, ora, Vector3(0, -rad_to_deg(a), 0))
	# Verkko: ristikkäiset narut renkaasta kapeaan alareunaan.
	for i in 12:
		for d: float in [-1.0, 1.0]:
			var a0 := TAU * i / 12.0
			var a1 := a0 + d * TAU / 12.0
			var a2 := a0 + d * TAU / 6.0
			var p0 := k + Vector3(cos(a0) * 0.225, -0.01, sin(a0) * 0.225)
			var p1 := k + Vector3(cos(a1) * 0.165, -0.2, sin(a1) * 0.165)
			var p2 := k + Vector3(cos(a2) * 0.135, -0.4, sin(a2) * 0.135)
			for v: Array in [[p0, p1], [p1, p2]]:
				var dd: Vector3 = v[1] - v[0]
				e.b.add(B.cyl(0.004, 0.004, dd.length(), 4), Transform3D(Basis(Quaternion(Vector3.UP, dd.normalized())), ((v[0] as Vector3) + v[1]) * 0.5), Color(0.75, 0.75, 0.72))
	e.valmis(p, "Kori")


## Tulostaulu: musta peltikotelo alumiinikehyksessä, joukkueet, pisteet, erä ja aika hehkuvin numeroin, päällä summeri ja sivulla
## seinään menevä kaapeli. Etulevy on mattamusta: kiiltävässä pinnassa lampun heijastus peitti tekstin. Juuri taulun keskellä,
## takapinta z = 0. Tekstit: get_meta("tekstit") = {oma, vieras, era, aika} (Label3D).
static func tulostaulu(oma := "KARHU", vieras := "VIERAS", pisteet := ["72", "58"], era := "ERÄ 4", aika := "00:00") -> Node3D:
	var n := Node3D.new()
	n.name = "Tulostaulu"
	var alu := K.rosteri(Color(0.62, 0.63, 0.65))
	var musta := B.mat(Color(0.015, 0.015, 0.018))
	S.laatikko(n, Vector3(1.9, 0.95, 0.1), Vector3(0, 0, 0.05), K.pahvi(Color(0.055, 0.06, 0.07)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(1.96, 0.03, 0.12), Vector3(0, s * 0.475, 0.06), alu)
		S.laatikko(n, Vector3(0.03, 0.92, 0.12), Vector3(s * 0.965, 0, 0.06), alu)
		S.laatikko(n, Vector3(0.5, 0.36, 0.004), Vector3(s * 0.6, -0.1, 0.102), musta)
		S.laatikko(n, Vector3(0.52, 0.012, 0.005), Vector3(s * 0.6, 0.135, 0.102), K.pahvi(Color(0.75, 0.6, 0.12)))
		S.laatikko(n, Vector3(0.06, 0.1, 0.03), Vector3(s * 0.7, 0.5, 0.015), alu)  # kiinnitysrauta seinään
	S.laatikko(n, Vector3(0.5, 0.26, 0.004), Vector3(0, 0.2, 0.102), musta)
	# Summeri kotelon päällä ja kaapeli seinää pitkin ylös.
	S.osa(n, B.cyl(0.05, 0.075, 0.1, 16), Vector3(0.78, 0.535, 0.07), K.emali(Color(0.55, 0.56, 0.58)))
	S.osa(n, B.cyl(0.03, 0.03, 0.03, 12), Vector3(0.78, 0.6, 0.07), B.mat(Color(0.1, 0.1, 0.11)))
	K.putkiketju(n, [Vector3(-0.55, 0.49, 0.03), Vector3(-0.55, 0.58, 0.012), Vector3(-0.55, 0.95, 0.012)], 0.008, B.mat(Color(0.8, 0.8, 0.78)), 6)
	S.teksti(n, oma, Vector3(-0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	S.teksti(n, vieras, Vector3(0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	n.set_meta("tekstit", {
		"era": S.teksti(n, era, Vector3(0, -0.12, 0.105), 11, Color(0.9, 0.88, 0.75)),
		"oma": S.teksti(n, pisteet[0], Vector3(-0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12)),
		"vieras": S.teksti(n, pisteet[1], Vector3(0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12)),
		"aika": S.teksti(n, aika, Vector3(0, 0.2, 0.106), 20, Color(1.0, 0.75, 0.15))})
	return n


## Patjapino vaunulla: siniset voimistelupatjat ja päällä paksu alastulopatja (pyöristetyt reunat).
static func patjat(p: Node3D, at: Vector3, tormays := true) -> void:
	var e := S.Era.new()
	e.laatikko(Vector3(1.95, 0.04, 1.2), at + Vector3(0, 0.13, 0), Color(0.35, 0.24, 0.13))
	for sx: float in [-0.85, 0.85]:
		for sz: float in [-0.5, 0.5]:
			e.lierio(0.05, 0.05, 0.04, at + Vector3(sx, 0.05, sz), Color(0.08, 0.08, 0.08), Vector3(90, 0, 0), 14)
	for i in 6:
		var y := 0.18 + i * 0.062
		var o := Vector3(0.02 * ((i * 5) % 3 - 1), y, 0.015 * ((i * 7) % 3 - 1))
		e.laatikko(Vector3(1.9, 0.052, 1.15), at + o, Color(0.1, 0.22, 0.5).lightened(0.05 * (i % 2)), Vector3(0, (i % 3) - 1.0, 0))
	S.osa(p, S.pehmuste(Vector3(1.8, 0.24, 1.1), 0.045), at + Vector3(0.03, 0.66, 0), K.kangas(Color(0.5, 0.12, 0.1), 5), Vector3(0, -3, 0)).name = "Alastulopatja"
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(0.24, 0.05, 0.012), at + Vector3(s * 0.45, 0.68, 0.558), Color(0.8, 0.78, 0.7), Vector3(0, -3, 0))
	e.valmis(p, "Patjat")
	if tormays:
		S.este(p, Vector3(2.0, 0.8, 1.25), at + Vector3(0, 0.4, 0))


## Voimistelupenkki (juuri lattialla penkin keskellä, pituus L akselin X suuntaan, istuin korkeudella h).
static func penkki(L: float, h := 0.35, c := PUU, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Voimistelupenkki"
	S.puu(n, Vector3(L, 0.035, 0.26), Vector3(0, h - 0.0175, 0), c)
	S.puu(n, Vector3(L - 0.3, 0.1, 0.04), Vector3(0, 0.12, 0), c.darkened(0.15))
	for i in 3:
		var x := (i - 1) * (L * 0.5 - 0.25)
		S.puu(n, Vector3(0.06, 0.05, 0.28 if h > 0.4 else 0.24), Vector3(x, 0.025, 0), c.darkened(0.2))
		S.puu(n, Vector3(0.05, h - 0.085, 0.14 if h > 0.4 else 0.12), Vector3(x, 0.05 + (h - 0.085) / 2.0, 0), c.darkened(0.1))
	if tormays:
		S.este(n, Vector3(L, h, 0.28), Vector3(0, h / 2.0, 0))
	return n


# --- Salibandyvuoron osat (valoisa sali) ----------------------------------------------------------------------------

## Loisteputkivalaisin seinän yläosaan pallosuojan takana (takapinta z = 0, etu +Z): harmaa kiinnityslevy, sisustus.gd:n valaisin ja
## teräslankakori sen ympärillä. Katto puuttuu pelin kameran takia (docs/sisatilat.md), joten salin valaisimet ovat seinillä.
## Langat ovat oikeaa paksumpia (12 mm), jotta kori erottuu salin toiselta puolelta eikä hajoa pisteviivaksi.
static func valaisin(pituus := 1.5) -> Node3D:
	var n := S.loisteputki(pituus, Color(1.0, 0.98, 0.93))
	n.name = "Salivalaisin"
	var levy := S.laatikko(n, Vector3(pituus + 0.22, 0.3, 0.012), Vector3(0, 0, 0.006), K.emali(Color(0.56, 0.58, 0.6)))
	levy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := S.Era.new()
	var c := Color(0.36, 0.38, 0.4)
	var r := 0.135
	var kes := Vector3(0, 0, 0.03)
	var keha: Array[Vector3] = [Vector3(0, -r - 0.005, 0.012)]
	for a: float in [-60.0, 0.0, 60.0]:
		var q := Vector3(0, sin(deg_to_rad(a)) * r, cos(deg_to_rad(a)) * r) + kes
		keha.append(q)
		e.laatikko(Vector3(pituus + 0.12, 0.012, 0.012), q, c)
	keha.append(Vector3(0, r + 0.005, 0.012))
	var kaaria := maxi(2, roundi(pituus / 0.38))
	for i in kaaria + 1:
		var x := -pituus / 2.0 - 0.06 + i * (pituus + 0.12) / kaaria
		for k in keha.size() - 1:
			var d := keha[k + 1] - keha[k]
			e.b.add(B.boxm(Vector3(0.011, d.length() + 0.008, 0.011)), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), Vector3(x, 0, 0) + (keha[k] + keha[k + 1]) * 0.5), c)
	var kori := e.valmis(n, "Suojakori")
	kori.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Salibandymaali (juuri maaliviivan keskellä lattialla, suu +Z, syvyys -Z): punainen putkikehikko pyöristetyin kulmin ja valkoinen
## vinoruutuverkko (shaders/sali_verkko). puolikas = suun puolileveys ja kork = korkeus putkien keskilinjoille; ylhäällä syvyys on
## lyhyempi kuin alhaalla, joten takaverkko on vino.
static func salibandymaali(puolikas: float, kork: float, syv_yla := 0.3, syv_ala := 0.7) -> Node3D:
	var n := Node3D.new()
	n.name = "Salibandymaali"
	var pun := K.emali(Color(0.82, 0.07, 0.06))
	var r := 0.03
	var rc := 0.1  # yläkulman pyöristys
	var m := Muoto.new()
	var etu: Array = [Vector3(-puolikas, 0, 0), Vector3(-puolikas, kork - rc, 0)]
	for sx: float in [-1.0, 1.0]:
		for i in range(1, 6):
			var t := PI / 2.0 * i / 6.0
			var kul := t if sx < 0.0 else PI / 2.0 - t
			etu.append(Vector3(sx * (puolikas - rc + rc * cos(kul)), kork - rc + rc * sin(kul), 0))
		if sx < 0.0:
			etu.append_array([Vector3(-puolikas + rc, kork, 0), Vector3(puolikas - rc, kork, 0)])
	etu.append_array([Vector3(puolikas, kork - rc, 0), Vector3(puolikas, 0, 0)])
	m.putki(etu, r, pun, 10, 1)
	# Sivukehat: yläkulmasta taakse, vinosti alas takakulmaan ja lattiaa pitkin tolpan juureen. Taitteet pyöristyvät käyrällä.
	var yk := Vector3(puolikas - 0.03, kork - 0.03, 0)   # liitos etukehan kaareen
	var ty := Vector3(puolikas - 0.03, kork - 0.03, -syv_yla)
	var ta := Vector3(puolikas, r, -syv_ala)
	var alas := (ta - ty).normalized()
	for sx: float in [-1.0, 1.0]:
		var pts: Array = [yk, ty + Vector3(0, 0, 0.09), ty + alas * 0.09, ta - alas * 0.1, ta + Vector3(0, 0, 0.1), Vector3(puolikas, r, 0.0)]
		m.putki(pts.map(func(q: Vector3) -> Vector3: return Vector3(sx * q.x, q.y, q.z)), r * 0.85, pun, 8, 4)
	m.putki([Vector3(-ty.x, ty.y - 0.012, ty.z + 0.012), Vector3(ty.x, ty.y - 0.012, ty.z + 0.012)], r * 0.8, pun, 8, 1)
	m.putki([Vector3(-ta.x, r, ta.z + 0.012), Vector3(ta.x, r, ta.z + 0.012)], r * 0.85, pun, 8, 1)
	m.solmu(n, "Kehikko")
	# Verkko: katto, vino takaosa ja sivut. UV metreinä, jotta silmäkoko on sama joka pinnalla.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nelio := func(q: Array, uv: Array) -> void:
		var nrm: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[2] as Vector3) - (q[0] as Vector3)).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.set_uv(uv[i])
			st.add_vertex(q[i])
	var ey := Vector3(puolikas, kork, 0)
	var vino := ty.distance_to(ta)
	nelio.call([Vector3(-ey.x, ey.y, 0), ey, ty, Vector3(-ty.x, ty.y, ty.z)], [Vector2(-ey.x, 0), Vector2(ey.x, 0), Vector2(ty.x, syv_yla), Vector2(-ty.x, syv_yla)])
	nelio.call([Vector3(-ty.x, ty.y, ty.z), ty, ta, Vector3(-ta.x, ta.y, ta.z)],
		[Vector2(-ty.x, syv_yla), Vector2(ty.x, syv_yla), Vector2(ta.x, syv_yla + vino), Vector2(-ta.x, syv_yla + vino)])
	for sx: float in [-1.0, 1.0]:
		nelio.call([Vector3(sx * puolikas, 0, 0), Vector3(sx * puolikas, kork, 0), Vector3(sx * ty.x, ty.y, ty.z), Vector3(sx * ta.x, 0, ta.z)],
			[Vector2(0, 0), Vector2(0, kork), Vector2(syv_yla, ty.y), Vector2(syv_ala, 0)])
	var verkko := MeshInstance3D.new()
	verkko.name = "Verkko"
	verkko.mesh = st.commit()
	verkko.material_override = _varjostin("res://shaders/sali_verkko.gdshader", {})
	verkko.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(verkko)
	return n


## Välinevaraston pariovi aukkoon w x h (juuri aukon keskellä lattialla seinän sisäpinnalla, +Z saliin): teräskarmi, maalatut laakaovet,
## potkulevyt, vetimet, saranat, lukko ja tuuletussäleikkö.
static func varastonovi(w := 2.0, h := 2.1, c := Color(0.4, 0.5, 0.53)) -> Node3D:
	var n := Node3D.new()
	n.name = "Varastonovi"
	var km := K.emali(Color(0.5, 0.52, 0.53))
	var t := S.T
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.06, h, t + 0.02), Vector3(sx * (w / 2.0 - 0.03), h / 2.0, -t / 2.0), km)
		S.laatikko(n, Vector3(0.07, h + 0.07, 0.02), Vector3(sx * (w / 2.0 + 0.03), (h + 0.07) / 2.0, 0.01), km)
	S.laatikko(n, Vector3(w, 0.06, t + 0.02), Vector3(0, h - 0.03, -t / 2.0), km)
	S.laatikko(n, Vector3(w + 0.13, 0.07, 0.02), Vector3(0, h + 0.035, 0.01), km)
	S.laatikko(n, Vector3(w, 0.018, t + 0.02), Vector3(0, 0.009, -t / 2.0), K.rosteri())
	var lw := (w - 0.13) / 2.0
	var lh := h - 0.085
	var z := -0.045
	var lm := K.emali(c)
	for sx: float in [-1.0, 1.0]:
		var x := sx * (lw / 2.0 + 0.0025)
		S.laatikko(n, Vector3(lw, lh, 0.04), Vector3(x, lh / 2.0 + 0.02, z), lm)
		S.laatikko(n, Vector3(lw - 0.02, 0.26, 0.003), Vector3(x, 0.16, z + 0.0215), K.rosteri())
		K.putkiketju(n, [Vector3(sx * 0.1, 0.92, z + 0.02), Vector3(sx * 0.1, 0.92, z + 0.075), Vector3(sx * 0.1, 1.22, z + 0.075), Vector3(sx * 0.1, 1.22, z + 0.02)], 0.011,
			K.kromi())
		for yy: float in [0.22, h / 2.0, h - 0.3]:
			S.osa(n, B.cyl(0.01, 0.01, 0.11, 8), Vector3(sx * (lw + 0.012), yy, z + 0.022), K.kromi())
	S.laatikko(n, Vector3(0.045, lh, 0.008), Vector3(0, lh / 2.0 + 0.02, z + 0.024), K.emali(c.darkened(0.25)))  # huullos lehtien välissä
	S.osa(n, B.cyl(0.016, 0.016, 0.012, 12), Vector3(0.1, 1.06, z + 0.024), K.kromi(), Vector3(90, 0, 0))  # lukkopesä
	var e := S.Era.new()
	for i in 7:  # tuuletussäleikkö vasemman lehden alaosassa
		e.laatikko(Vector3(0.36, 0.006, 0.02), Vector3(-lw / 2.0, 0.42 + i * 0.024, z + 0.026), Color(0.3, 0.36, 0.38), Vector3(35, 0, 0))
	e.laatikko(Vector3(0.4, 0.2, 0.004), Vector3(-lw / 2.0, 0.492, z + 0.0215), Color(0.2, 0.24, 0.26))
	e.valmis(n, "Saleikko")
	return n


## Hyppyarkku (pituus X, juuri lattialla keskellä): viisi ylöspäin kapenevaa puukerrosta kantoaukkoineen ja nahkapäällinen pehmuste.
static func hyppyarkku(tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Hyppyarkku"
	var m := Muoto.new()
	var kerroksia := 5
	var kk := 0.19
	var rengas := func(y: float, sis: float) -> PackedVector3Array:
		var u := y / (kerroksia * kk)
		var hx := lerpf(0.72, 0.62, u) - sis
		var hz := lerpf(0.4, 0.2, u) - sis
		return PackedVector3Array([Vector3(-hx, y, -hz), Vector3(hx, y, -hz), Vector3(hx, y, hz), Vector3(-hx, y, hz)])
	var e := S.Era.new()
	for i in kerroksia:
		var y0 := 0.03 + i * kk
		m.loft([rengas.call(y0, 0.0), rengas.call(y0 + kk - 0.012, 0.0)], K.puu(PUU.lightened(0.06 * (i % 2)), 0, 0.45), true, 30.0)
		m.loft([rengas.call(y0 + kk - 0.013, 0.012), rengas.call(y0 + kk + 0.001, 0.012)], B.mat(Color(0.2, 0.13, 0.07)), false, 30.0)
		var hz := lerpf(0.4, 0.2, (y0 + kk * 0.5) / (kerroksia * kk))
		for sz: float in [-1.0, 1.0]:  # kantoaukot pitkillä sivuilla (sivu kallistuu sisään 12 astetta)
			for sx: float in [-0.36, 0.36]:
				e.laatikko(Vector3(0.13, 0.04, 0.006), Vector3(sx, y0 + kk * 0.5, sz * (hz + 0.001)), Color(0.12, 0.08, 0.05), Vector3(-sz * 12.0, 0, 0))
	for sx: float in [-0.66, 0.66]:  # kumitassut
		for sz: float in [-0.34, 0.34]:
			e.lierio(0.03, 0.03, 0.03, Vector3(sx, 0.015, sz), Color(0.08, 0.08, 0.08), Vector3.ZERO, 10)
	m.solmu(n, "Kerrokset")
	e.valmis(n, "Aukot")
	var yla := 0.03 + kerroksia * kk
	S.osa(n, S.pehmuste(Vector3(1.26, 0.1, 0.42), 0.04, 0.012), Vector3(0, yla + 0.05, 0), K.emali(Color(0.42, 0.24, 0.12)))
	if tormays:
		S.este(n, Vector3(1.44, yla + 0.1, 0.8), Vector3(0, (yla + 0.1) / 2.0, 0))
	return n


## Pallokärry (juuri lattialla keskellä, pituus X): putkirunko pyörillä, verkkosivut ja sisällä kori- ja lentopalloja.
static func pallokarry(siemen := 5) -> Node3D:
	var n := Node3D.new()
	n.name = "Pallokarry"
	var runko := K.emali(Color(0.2, 0.3, 0.55))
	var hx := 0.5
	var hz := 0.3
	for y: float in [0.16, 0.78]:
		K.putkiketju(n, [Vector3(-hx, y, -hz), Vector3(hx, y, -hz), Vector3(hx, y, hz), Vector3(-hx, y, hz), Vector3(-hx, y, -hz), Vector3(hx, y, -hz)], 0.014, runko)
	var e := S.Era.new()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.putki(n, Vector3(sx * hx, 0.09, sz * hz), Vector3(sx * hx, 0.78, sz * hz), 0.014, runko)
			e.lierio(0.04, 0.04, 0.03, Vector3(sx * hx, 0.04, sz * hz), Color(0.08, 0.08, 0.08), Vector3(90, 0, 0), 12)
	var lc := Color(0.55, 0.57, 0.6)
	for i in 9:  # ritiläsivut ja pohja
		var x := -hx + (i + 0.5) * hx * 2.0 / 9.0
		for sz: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.005, 0.62, 0.005), Vector3(x, 0.47, sz * hz), lc)
		e.laatikko(Vector3(0.005, 0.005, hz * 2.0), Vector3(x, 0.16, 0), lc)
	for i in 5:
		var zz := -hz + (i + 0.5) * hz * 2.0 / 5.0
		for sx: float in [-1.0, 1.0]:
			e.laatikko(Vector3(0.005, 0.62, 0.005), Vector3(sx * hx, 0.47, zz), lc)
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var pallot := [Color(0.82, 0.38, 0.12), Color(0.82, 0.38, 0.12), Color(0.93, 0.92, 0.86), Color(0.9, 0.75, 0.2)]
	var paikat := [Vector3(-0.34, 0.285, -0.15), Vector3(0, 0.285, -0.15), Vector3(0.34, 0.285, -0.15), Vector3(-0.34, 0.285, 0.15), Vector3(0, 0.285, 0.15),
		Vector3(0.34, 0.285, 0.15), Vector3(-0.17, 0.455, 0.02), Vector3(0.18, 0.455, -0.02)]  # kuusi palloa pohjalla, kaksi niiden koloissa
	for q: Vector3 in paikat:
		e.b.add(B.sphere(0.12, 14), Transform3D(Basis.IDENTITY, q + Vector3(rng.randf_range(-0.012, 0.012), 0, rng.randf_range(-0.012, 0.012))), pallot[rng.randi() % pallot.size()])
	e.valmis(n, "Pallot")
	S.este(n, Vector3(hx * 2.0 + 0.06, 0.8, hz * 2.0 + 0.06), Vector3(0, 0.4, 0))
	return n


## Ensiapukaappi seinään (takapinta z = 0, juuri kaapin keskellä): valkoinen peltikaappi, vihreä risti ja salpa.
static func ensiapukaappi() -> Node3D:
	var n := Node3D.new()
	n.name = "Ensiapukaappi"
	var v := K.emali(Color(0.94, 0.94, 0.91))
	S.laatikko(n, Vector3(0.34, 0.44, 0.12), Vector3(0, 0, 0.06), v)
	S.laatikko(n, Vector3(0.32, 0.42, 0.006), Vector3(0, 0, 0.123), v)
	var vihrea := K.emali(Color(0.05, 0.5, 0.24))
	S.laatikko(n, Vector3(0.15, 0.05, 0.003), Vector3(0, 0.03, 0.1275), vihrea)
	S.laatikko(n, Vector3(0.05, 0.15, 0.003), Vector3(0, 0.03, 0.1275), vihrea)
	S.laatikko(n, Vector3(0.02, 0.05, 0.012), Vector3(0.145, 0, 0.129), K.kromi())
	return n


## Ilmanvaihdon säleikkö seinään (takapinta z = 0, juuri keskellä): peltikehys ja vinot säleet.
static func saleikko(w := 0.7, h := 0.35) -> Node3D:
	var n := Node3D.new()
	n.name = "Saleikko"
	var e := S.Era.new()
	var c := Color(0.86, 0.86, 0.83)
	e.laatikko(Vector3(w, h, 0.012), Vector3(0, 0, 0.006), Color(0.16, 0.17, 0.18))
	for s: float in [-1.0, 1.0]:
		e.laatikko(Vector3(w + 0.04, 0.03, 0.03), Vector3(0, s * (h / 2.0 + 0.005), 0.015), c)
		e.laatikko(Vector3(0.03, h + 0.04, 0.03), Vector3(s * (w / 2.0 + 0.005), 0, 0.015), c)
	var kpl := int(h / 0.035)
	for i in kpl:
		e.laatikko(Vector3(w, 0.004, 0.03), Vector3(0, -h / 2.0 + (i + 0.5) * h / kpl, 0.018), c, Vector3(40, 0, 0))
	e.valmis(n, "Saleet")
	return n


## Torvikaiutin seinään (takapinta z = 0, juuri kiinnityslevyn keskellä): kuulutukset ja summerin toisto. Torvi on umpinainen
## pyörähdyskappale ja suuaukko tumma levy sen päässä (sisäpinta samassa kappaleessa kääntyi nurin ja näkyi läpi).
static func kaiutin() -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutin"
	var c := K.emali(Color(0.7, 0.71, 0.7))
	S.laatikko(n, Vector3(0.1, 0.16, 0.012), Vector3(0, 0, 0.006), c)
	K.putkiketju(n, [Vector3(0, 0.05, 0.01), Vector3(0, 0.05, 0.06), Vector3(0, -0.01, 0.075)], 0.012, c)
	var suunta := Vector3(0, -0.3, 1.0).normalized()
	var alku := Vector3(0, -0.01, 0.05)
	var torvi := Muoto.new()
	torvi.sorvi(alku, suunta, [Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.055, 0.09), Vector2(0.085, 0.17), Vector2(0.15, 0.26), Vector2(0.15, 0.272), Vector2(0.0, 0.272)], c, 20)
	torvi.solmu(n, "Torvi")
	var suu := S.osa(n, B.cyl(0.132, 0.132, 0.004, 20), alku + suunta * 0.273, B.mat(Color(0.07, 0.07, 0.08)))
	suu.basis = Basis(Quaternion(Vector3.UP, suunta))
	var keski := S.osa(n, B.cyl(0.0, 0.035, 0.03, 12), alku + suunta * 0.288, c)
	keski.basis = Basis(Quaternion(Vector3.UP, suunta))
	for g in n.get_children():  # pieni esine korkealla: yleisvalojen karkea varjo piirtyi seinään laikkuina
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Leveä lattiamoppi nojallaan seinään (seinä z = 0, juuri lattialla): salin lattia lakaistaan vuorojen välissä.
static func lattiamoppi(lev := 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Lattiamoppi"
	var e := S.Era.new()
	var z := 0.42
	e.laatikko(Vector3(lev, 0.025, 0.1), Vector3(0, 0.045, z), Color(0.75, 0.76, 0.78))
	for i in 24:  # hapsut
		var x := -lev / 2.0 + (i + 0.5) * lev / 24.0
		e.laatikko(Vector3(lev / 24.0 + 0.004, 0.03, 0.2), Vector3(x, 0.017, z + 0.008 * ((i * 7) % 3 - 1)), Color(0.24, 0.36, 0.62).lightened(0.07 * (i % 3)))
	var ala := Vector3(0, 0.06, z)
	var yla := Vector3(0.05, 1.42, 0.03)
	var d := yla - ala
	e.b.add(B.cyl(0.013, 0.013, d.length(), 8), Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (ala + yla) * 0.5), Color(0.72, 0.56, 0.34))
	e.valmis(n, "Moppi")
	return n


## Salibandymaila Eraan: lapa lattialla kohdassa ala (kärki suuntaan lapa), varsi ylös kohtaan yla, grippi varren yläpäässä.
static func maila(e: S.Era, ala: Vector3, yla: Vector3, varsi: Color, lapa_c: Color, lapa := Vector3(1, 0, 0)) -> void:
	var d := yla - ala
	var kanta := Basis(Quaternion(Vector3.UP, d.normalized()))
	e.b.add(B.cyl(0.012, 0.012, d.length(), 8), Transform3D(kanta, ala + d * 0.5), varsi)
	e.b.add(B.cyl(0.015, 0.015, d.length() * 0.24, 8), Transform3D(kanta, ala + d * 0.875), Color(0.9, 0.9, 0.86) if varsi.v < 0.5 else Color(0.1, 0.1, 0.12))
	e.b.add(B.cyl(0.016, 0.016, 0.012, 8), Transform3D(kanta, yla), Color(0.08, 0.08, 0.08))
	var x := lapa.normalized()
	var lk := Basis(x, Vector3.UP, x.cross(Vector3.UP))
	e.b.add(B.boxm(Vector3(0.1, 0.05, 0.014)), Transform3D(lk, ala + x * 0.04 + Vector3(0, 0.03, 0)), lapa_c)
	e.b.add(B.boxm(Vector3(0.17, 0.072, 0.01)), Transform3D(lk * Basis(Vector3.UP, 0.22), ala + x * 0.16 + Vector3(0, 0.04, 0) + lk.z * -0.018), lapa_c)


## Juomapullo Eraan (pohja kohdassa pos): runko, olkapää, korkki ja imunokka.
static func juomapullo(e: S.Era, pos: Vector3, c: Color) -> void:
	e.lierio(0.036, 0.036, 0.17, pos + Vector3(0, 0.085, 0), c, Vector3.ZERO, 14)
	e.lierio(0.024, 0.036, 0.03, pos + Vector3(0, 0.185, 0), c, Vector3.ZERO, 14)
	e.lierio(0.022, 0.026, 0.028, pos + Vector3(0, 0.214, 0), Color(0.12, 0.12, 0.14), Vector3.ZERO, 12)
	e.lierio(0.008, 0.01, 0.026, pos + Vector3(0, 0.24, 0), Color(0.92, 0.92, 0.9), Vector3.ZERO, 8)


## Pallosanko Eraan: muovisanko, sanka ja reikäpalloja kukkuranaan.
static func pallosanko(e: S.Era, pos: Vector3, c := Color(0.15, 0.35, 0.65)) -> void:
	e.lierio(0.15, 0.115, 0.27, pos + Vector3(0, 0.135, 0), c, Vector3.ZERO, 18)
	e.lierio(0.156, 0.156, 0.014, pos + Vector3(0, 0.268, 0), c.lightened(0.15), Vector3.ZERO, 18)
	e.lierio(0.135, 0.135, 0.004, pos + Vector3(0, 0.25, 0), Color(0.07, 0.1, 0.16), Vector3.ZERO, 18)
	for i in 9:
		var a := i * 2.4
		var rr := 0.085 * sqrt((i + 0.5) / 9.0) if i < 7 else 0.03
		e.b.add(B.sphere(0.036, 10), Transform3D(Basis.IDENTITY, pos + Vector3(cos(a) * rr, 0.27 + (0.0 if i < 7 else 0.05), sin(a) * rr)),
			Color(0.97, 0.97, 0.94) if i % 4 != 1 else Color(0.95, 0.85, 0.2))


## Merkkikartiopino Eraan (pohja kohdassa pos): oranssit kartiot jalustalevyineen.
static func kartiot(e: S.Era, pos: Vector3, kpl := 5) -> void:
	for i in kpl:
		var y := i * 0.035
		var c := Color(0.92, 0.36, 0.08).lightened(0.05 * (i % 2))
		e.laatikko(Vector3(0.2, 0.012, 0.2), pos + Vector3(0, y + 0.006, 0), c, Vector3(0, 7.0 * i, 0))
		e.lierio(0.014, 0.078, 0.25, pos + Vector3(0, y + 0.137, 0), c, Vector3.ZERO, 14)
