extends RefCounted
## Vaalan Karhun urheilutalon liikuntasalin osat: kuori, kenttäviivat, puolapuut, korit, tulostaulu, patjat ja penkit. Sama sali on
## nuorisodiskossa pimennettynä (urheilutalo_interior.gd, tumma = true) ja salibandyillassa valot päällä (salibandy_game.gd).

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")

const HALF := Vector2(13.0, 8.5)
const PUU := Color(0.74, 0.55, 0.32)
const PUU_TUMMA := Color(0.42, 0.28, 0.15)


## Lamelliparketti, kalkkihiekkatiiliseinä ja puupaneeli alaosassa: [lattia, seinä].
static func pinnat(tumma := false) -> Array:
	if tumma:
		return [K.lattia(1, Color(0.4, 0.225, 0.1), Color(0.31, 0.165, 0.07), 0.16),
			K.tapetti(Color(0.1, 0.1, 0.12), Color(0.2, 0.2, 0.23), Color(0.24, 0.24, 0.27), 5, 0.26, 0.15, 1.3, Color(0.2, 0.125, 0.07))]
	return [K.lattia(1, Color(0.8, 0.6, 0.35), Color(0.7, 0.49, 0.26), 0.16),
		K.tapetti(Color(0.7, 0.68, 0.62), Color(0.88, 0.86, 0.79), Color(0.93, 0.91, 0.85), 5, 0.26, 0.15, 1.3, Color(0.62, 0.42, 0.22))]


## Pallolta suojaavat puurimat ikkunan edessä: juuri ikkuna-aukon keskellä alareunassa, +Z huoneeseen.
static func ikkunan_rimat(w: float, h: float, c := PUU) -> Node3D:
	var n := Node3D.new()
	n.name = "Rimat"
	var kpl := roundi(w / 0.3)
	for i in kpl:
		S.puu(n, Vector3(0.03, h + 0.12, 0.03), Vector3(-w / 2.0 + (i + 0.5) * w / kpl, h / 2.0 + 0.01, 0.12), c)
	for y: float in [0.05, h - 0.04]:
		S.puu(n, Vector3(w + 0.1, 0.04, 0.12), Vector3(0, y, 0.06), c)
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


## Tulostaulu: musta peltikotelo, joukkueet, pisteet, erä ja aika hehkuvin numeroin. Juuri taulun keskellä, takapinta z = 0.
## Tekstit: get_meta("tekstit") = {oma, vieras, era, aika} (Label3D).
static func tulostaulu(oma := "KARHU", vieras := "VIERAS", pisteet := ["72", "58"], era := "ERÄ 4", aika := "00:00") -> Node3D:
	var n := Node3D.new()
	n.name = "Tulostaulu"
	S.laatikko(n, Vector3(1.9, 0.95, 0.1), Vector3(0, 0, 0.05), K.emali(Color(0.07, 0.08, 0.1)))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(1.94, 0.03, 0.12), Vector3(0, s * 0.475, 0.055), K.emali(Color(0.4, 0.4, 0.42)))
		S.laatikko(n, Vector3(0.5, 0.36, 0.004), Vector3(s * 0.6, -0.1, 0.102), B.mat(Color(0.02, 0.02, 0.02)))
	S.laatikko(n, Vector3(0.5, 0.26, 0.004), Vector3(0, 0.2, 0.102), B.mat(Color(0.02, 0.02, 0.02)))
	S.teksti(n, oma, Vector3(-0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	S.teksti(n, vieras, Vector3(0.6, 0.24, 0.105), 13, Color(0.9, 0.88, 0.75))
	n.set_meta("tekstit", {
		"era": S.teksti(n, era, Vector3(0, -0.12, 0.105), 11, Color(0.9, 0.88, 0.75)),
		"oma": S.teksti(n, pisteet[0], Vector3(-0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12)),
		"vieras": S.teksti(n, pisteet[1], Vector3(0.6, -0.1, 0.106), 34, Color(1.0, 0.3, 0.12)),
		"aika": S.teksti(n, aika, Vector3(0, 0.2, 0.106), 20, Color(1.0, 0.75, 0.15))})
	return n


## Patjapino vaunulla: siniset voimistelupatjat ja päällä paksu alastulopatja.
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
	e.laatikko(Vector3(1.8, 0.24, 1.1), at + Vector3(0.03, 0.66, 0), Color(0.5, 0.12, 0.1), Vector3(0, -3, 0))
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
