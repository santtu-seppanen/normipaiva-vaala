extends RefCounted
## Baarien ja ravintoloiden kalusteet: baaritiski, jakkarat, hanat, takahylly, pyöreät pöydät, tuolit, seinäpenkit, esiintymislava,
## kaiuttimet, mikrofoniteline, tarjoustaulu, tikkataulu, naulakko ja pikkutavarat. Etu = +Z ja juuri lattialla (seinäesineillä seinän
## pinnassa). Pinnat ja apurit sisustus.gd:stä ja kalusteet.gd:stä. Kuvaus: docs/sisatilat.md.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const MESSINKI := Color(0.8, 0.62, 0.28)

static var _mat := {}


static func messinki() -> StandardMaterial3D:
	if not _mat.has("messinki"):
		var m := StandardMaterial3D.new()
		m.albedo_color = MESSINKI
		m.metallic = 0.85
		m.roughness = 0.28
		_mat["messinki"] = m
	return _mat["messinki"]


## Baarihyllyn savupeili: kirkas peili heijastaisi katottomassa huoneessa vain taivaan ja näyttäisi ikkunalta.
static func tummapeili() -> StandardMaterial3D:
	if not _mat.has("tummapeili"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.25, 0.2)
		m.metallic = 0.75
		m.roughness = 0.22
		_mat["tummapeili"] = m
	return _mat["tummapeili"]


## Himmeä musta muovi ja kangas (kaiuttimet, telineet).
static func musta(karheus := 0.75) -> StandardMaterial3D:
	var k := "musta|%.2f" % karheus
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.05, 0.05, 0.055)
		m.roughness = karheus
		_mat[k] = m
	return _mat[k]


## Keinonahka tai samettipäällinen.
static func paallinen(c: Color) -> StandardMaterial3D:
	var k := "paallinen|" + c.to_html()
	if not _mat.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.5
		_mat[k] = m
	return _mat[k]


# --- Tiski ----------------------------------------------------------------------------------------------------------

## Baaritiski: juuri lattialla tiskin keskellä, asiakas +Z:n puolella. Puupaneelit kehyksineen, pyöristetty kansi reunalistoineen, messinkinen
## jalkatanko kannakkeineen ja sisäpuolella hylly. Törmäys lev x h x syv (kuten entinen laatikko); kansi ulottuu 7 cm yli.
static func tiski(lev: float, syv := 0.8, h := 1.1, runko := Color(0.34, 0.19, 0.1), kansi := Color(0.2, 0.11, 0.06), tanko := true, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Baaritiski"
	var z := syv / 2.0
	S.laatikko(n, Vector3(lev - 0.06, 0.12, syv - 0.1), Vector3(0, 0.06, -0.01), musta())
	S.puu(n, Vector3(lev, h - 0.12, 0.04), Vector3(0, (h + 0.12) / 2.0, z - 0.03), runko.darkened(0.12))
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.05, h - 0.02, syv), Vector3(sx * (lev / 2.0 - 0.025), h / 2.0, 0), runko)
	var kpl := maxi(2, roundi(lev / 0.85))
	var pl := lev / kpl
	for i in kpl:  # täytelevyt listakehyksissä
		var x := -lev / 2.0 + (i + 0.5) * pl
		S.puu(n, Vector3(pl - 0.2, h - 0.42, 0.018), Vector3(x, h / 2.0 + 0.05, z - 0.004), runko.lightened(0.05))
		for sy: float in [-1.0, 1.0]:
			S.puu(n, Vector3(pl - 0.1, 0.05, 0.03), Vector3(x, h / 2.0 + 0.05 + sy * (h / 2.0 - 0.19), z), runko)
			S.puu(n, Vector3(0.05, h - 0.33, 0.03), Vector3(x + sy * (pl / 2.0 - 0.075), h / 2.0 + 0.05, z), runko)
	S.puu(n, Vector3(lev + 0.04, 0.07, 0.03), Vector3(0, h - 0.045, z + 0.012), runko.darkened(0.2))
	S.puu(n, Vector3(lev + 0.2, 0.05, syv + 0.15), Vector3(0, h + 0.03, 0.02), kansi, Vector3.ZERO, 0.22)
	for sz: float in [-1.0, 1.0]:  # pyöristetyt reunat
		S.osa(n, B.cyl(0.025, 0.025, lev + 0.2, 12), Vector3(0, h + 0.03, 0.02 + sz * (syv + 0.15) / 2.0), K.puu(kansi, 1, 0.22), Vector3(0, 0, 90))
	S.puu(n, Vector3(lev - 0.1, 0.025, syv - 0.2), Vector3(0, 0.55, -0.06), runko.darkened(0.3))
	if tanko:
		K.putki(n, Vector3(-lev / 2.0, 0.2, z + 0.1), Vector3(lev / 2.0, 0.2, z + 0.1), 0.025, messinki(), 12)
		for i in kpl + 1:
			var x := clampf(-lev / 2.0 + i * pl, -lev / 2.0 + 0.06, lev / 2.0 - 0.06)
			K.putki(n, Vector3(x, 0.2, z - 0.02), Vector3(x, 0.2, z + 0.1), 0.012, messinki(), 8)
			S.osa(n, B.cyl(0.035, 0.035, 0.012, 12), Vector3(x, 0.2, z), messinki(), Vector3(90, 0, 0))
		for sx: float in [-1.0, 1.0]:
			S.osa(n, B.sphere(0.034, 12), Vector3(sx * lev / 2.0, 0.2, z + 0.1), messinki())
	if tormays:
		S.este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, 0))
	return n


## Baarijakkara, istuin korkeudella h: laippajalka, kromipylväs, jalkarengas ja pehmustettu istuin kromivanteella. Ei törmäystä.
static func jakkara(c := Color(0.55, 0.08, 0.08), h := 0.82) -> Node3D:
	var n := Node3D.new()
	n.name = "Jakkara"
	S.osa(n, B.cyl(0.19, 0.215, 0.022, 24), Vector3(0, 0.011, 0), K.kromi())
	S.osa(n, B.cyl(0.05, 0.12, 0.04, 20), Vector3(0, 0.04, 0), K.kromi())
	S.osa(n, B.cyl(0.03, 0.03, h - 0.12, 14), Vector3(0, (h - 0.05) / 2.0, 0), K.kromi())
	var rengas := TorusMesh.new()
	rengas.inner_radius = 0.135
	rengas.outer_radius = 0.16
	rengas.rings = 24
	rengas.ring_segments = 8
	S.osa(n, rengas, Vector3(0, 0.28, 0), K.kromi())
	for k in 3:
		var a := TAU * k / 3.0
		K.putki(n, Vector3(0, 0.28, 0), Vector3(cos(a) * 0.145, 0.28, sin(a) * 0.145), 0.008, K.kromi(), 6)
	S.osa(n, B.cyl(0.185, 0.17, 0.03, 24), Vector3(0, h - 0.085, 0), K.kromi())
	S.osa(n, B.cyl(0.185, 0.19, 0.05, 24), Vector3(0, h - 0.045, 0), paallinen(c))
	var kupu := S.osa(n, B.sphere(0.184, 20), Vector3(0, h - 0.021, 0), paallinen(c))
	kupu.scale = Vector3(1, 0.13, 1)
	return n


## Oluthanat tiskillä: kaksi pylvästä, poikkiputki, hanat ja kahvat merkkien väreissä, tippa-astia. Juuri tiskin kannella, asiakas +Z.
static func hanat(varit: Array, vali := 0.16) -> Node3D:
	var n := Node3D.new()
	n.name = "Hanat"
	var lev := vali * (varit.size() - 1)
	for sx: float in [-1.0, 1.0]:
		var x := sx * maxf(lev / 2.0 - 0.02, 0.0)
		S.osa(n, B.cyl(0.045, 0.055, 0.02, 18), Vector3(x, 0.01, 0), messinki())
		S.osa(n, B.cyl(0.026, 0.026, 0.3, 16), Vector3(x, 0.16, 0), messinki())
	S.osa(n, B.cyl(0.036, 0.036, lev + 0.16, 18), Vector3(0, 0.32, 0), messinki(), Vector3(0, 0, 90))
	for sx: float in [-1.0, 1.0]:
		S.osa(n, B.sphere(0.037, 14), Vector3(sx * (lev / 2.0 + 0.08), 0.32, 0), messinki())
	for i in varit.size():
		var x := -lev / 2.0 + i * vali
		K.putkiketju(n, [Vector3(x, 0.32, -0.02), Vector3(x, 0.32, -0.085), Vector3(x, 0.25, -0.1)], 0.011, K.kromi(), 8)
		S.osa(n, B.cyl(0.009, 0.012, 0.05, 10), Vector3(x, 0.37, -0.05), K.kromi())
		var kahva := S.osa(n, B.cyl(0.026, 0.014, 0.17, 14), Vector3(x, 0.47, -0.045), K.emali(varit[i]))
		kahva.rotation.x = -0.12
		S.osa(n, B.sphere(0.026, 12), Vector3(x, 0.553, -0.055), K.emali((varit[i] as Color).lightened(0.12)))
		S.osa(n, B.cyl(0.05, 0.05, 0.012, 20), Vector3(x, 0.32, 0.04), K.emali(varit[i]), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.036, 0.036, 0.014, 20), Vector3(x, 0.32, 0.041), B.mat(Color(0.93, 0.9, 0.8)), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(lev + 0.16, 0.012, 0.16), Vector3(0, 0.006, -0.12), K.rosteri())
	for i in int((lev + 0.12) / 0.03):
		S.laatikko(n, Vector3(0.006, 0.004, 0.13), Vector3(-lev / 2.0 - 0.05 + i * 0.03, 0.0135, -0.12), musta())
	return n


## Takahylly seinällä: peili puukehyksessä, kaksi tai useampia hyllyjä (y = tasot lattiasta), päätypylväät ja lista. Pullot kutsuja asettaa.
static func takahylly(lev: float, tasot: Array, y0: float, y1: float, c := Color(0.32, 0.18, 0.1), syv := 0.3) -> Node3D:
	var n := Node3D.new()
	n.name = "Takahylly"
	S.laatikko(n, Vector3(lev - 0.04, y1 - y0, 0.012), Vector3(0, (y0 + y1) / 2.0, 0.012), tummapeili())
	for sx: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.07, y1 - y0 + 0.06, syv), Vector3(sx * lev / 2.0, (y0 + y1) / 2.0, syv / 2.0), c)
	S.puu(n, Vector3(lev + 0.16, 0.08, syv + 0.06), Vector3(0, y1 + 0.05, syv / 2.0 + 0.02), c.darkened(0.1))
	S.puu(n, Vector3(lev + 0.1, 0.03, syv + 0.03), Vector3(0, y1 + 0.0, syv / 2.0 + 0.015), c.lightened(0.08))
	for x: float in [-lev / 4.0, 0.0, lev / 4.0]:
		S.puu(n, Vector3(0.035, y1 - y0, 0.03), Vector3(x, (y0 + y1) / 2.0, 0.025), c)
	for y: float in tasot:
		S.puu(n, Vector3(lev - 0.06, 0.03, syv - 0.03), Vector3(0, y - 0.015, syv / 2.0 + 0.005), c.lightened(0.05))
		S.laatikko(n, Vector3(lev - 0.08, 0.012, 0.006), Vector3(0, y - 0.015, syv - 0.007), messinki())
	S.laatikko(n, Vector3(lev - 0.2, 0.02, 0.03), Vector3(0, y1 - 0.03, syv - 0.04), K.hehku(Color(1.0, 0.86, 0.62), 1.6))
	return n


## Alakaapisto takahyllyn alle: lasiovisia pullokaappeja valoineen (kylma) tai puuovia, työtaso päällä. Takapinta z = 0.
static func alakaappi(lev: float, h := 0.9, syv := 0.6, kylma := true, c := Color(0.32, 0.18, 0.1), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Alakaappi"
	S.laatikko(n, Vector3(lev - 0.04, 0.09, syv - 0.06), Vector3(0, 0.045, syv / 2.0 - 0.02), musta())
	var kpl := maxi(1, roundi(lev / 0.65))
	var ol := lev / kpl
	if kylma:
		var ter := K.rosteri(Color(0.62, 0.63, 0.65))
		S.laatikko(n, Vector3(lev, h - 0.13, 0.03), Vector3(0, h / 2.0 + 0.03, 0.015), ter)
		for i in kpl + 1:
			S.laatikko(n, Vector3(0.03, h - 0.13, syv - 0.03), Vector3(-lev / 2.0 + i * ol, h / 2.0 + 0.03, syv / 2.0), ter)
		S.laatikko(n, Vector3(lev, 0.03, syv - 0.04), Vector3(0, 0.105, syv / 2.0), ter)
		S.laatikko(n, Vector3(lev - 0.08, 0.012, 0.02), Vector3(0, h - 0.07, syv - 0.08), K.hehku(Color(0.9, 0.96, 1.0), 1.6))
		var e := S.Era.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for y: float in [0.12, 0.45]:
			S.laatikko(n, Vector3(lev - 0.04, 0.008, syv - 0.12), Vector3(0, y + 0.0, syv / 2.0 - 0.02), ter)
			var x := -lev / 2.0 + 0.07
			var vihrea := rng.randf() < 0.5
			while x < lev / 2.0 - 0.05:
				if absf(fposmod(x + lev / 2.0, ol)) > 0.05 and absf(fposmod(x + lev / 2.0, ol) - ol) > 0.04:
					var kc := Color(0.3, 0.17, 0.07) if not vihrea else Color(0.1, 0.3, 0.14)
					e.lierio(0.03, 0.03, 0.14, Vector3(x, y + 0.075, syv - 0.1), kc, Vector3.ZERO, 8)
					e.lierio(0.013, 0.028, 0.06, Vector3(x, y + 0.175, syv - 0.1), kc, Vector3.ZERO, 8)
					e.lierio(0.0135, 0.0135, 0.03, Vector3(x, y + 0.215, syv - 0.1), Color(0.8, 0.65, 0.25), Vector3.ZERO, 8)
					e.lierio(0.0305, 0.0305, 0.06, Vector3(x, y + 0.08, syv - 0.1), Color(0.9, 0.82, 0.6) if not vihrea else Color(0.85, 0.2, 0.15), Vector3.ZERO, 8)
				else:
					vihrea = rng.randf() < 0.5
				x += 0.066
		e.valmis(n, "Pullot")
		for i in kpl:
			var x := -lev / 2.0 + (i + 0.5) * ol
			var la := S.laatikko(n, Vector3(ol - 0.05, h - 0.2, 0.008), Vector3(x, h / 2.0 + 0.03, syv - 0.02), K.lasi(Color(0.75, 0.88, 0.95), 0.12))
			la.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sy: float in [-1.0, 1.0]:
				S.laatikko(n, Vector3(ol - 0.03, 0.035, 0.03), Vector3(x, h / 2.0 + 0.03 + sy * (h / 2.0 - 0.085), syv - 0.02), ter)
			S.laatikko(n, Vector3(0.02, 0.3, 0.025), Vector3(x + ol / 2.0 - 0.07, h / 2.0 + 0.05, syv + 0.005), K.kromi())
	else:
		S.puu(n, Vector3(lev, h - 0.13, syv - 0.04), Vector3(0, h / 2.0 + 0.03, syv / 2.0 - 0.02), c.darkened(0.15))
		for i in kpl:
			var x := -lev / 2.0 + (i + 0.5) * ol
			S.puu(n, Vector3(ol - 0.03, h - 0.18, 0.025), Vector3(x, h / 2.0 + 0.02, syv - 0.03), c)
			S.puu(n, Vector3(ol - 0.18, h - 0.34, 0.012), Vector3(x, h / 2.0 + 0.02, syv - 0.014), c.lightened(0.06))
			S.osa(n, B.sphere(0.014, 10), Vector3(x + ol / 2.0 - 0.06, h * 0.6, syv - 0.004), messinki())
	S.puu(n, Vector3(lev + 0.03, 0.035, syv + 0.02), Vector3(0, h - 0.0175, syv / 2.0), c.darkened(0.25), Vector3.ZERO, 0.3)
	if tormays:
		S.este(n, Vector3(lev, h, syv), Vector3(0, h / 2.0, syv / 2.0))
	return n


# --- Pöydät ja istuimet ---------------------------------------------------------------------------------------------

## Pyöreä baaripöytä: levy (yläpinta h) reunalistoineen ja valurautainen ristikkojalka. Törmäys säteen r lieriö kuten ennenkin.
static func poyta(r := 0.55, h := 0.775, c := Color(0.42, 0.25, 0.14), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Baaripoyta"
	var rauta := K.emali(Color(0.09, 0.09, 0.1))
	S.osa(n, B.cyl(r - 0.012, r - 0.02, 0.028, 40), Vector3(0, h - 0.014, 0), K.puu(c, 0, 0.3))
	var reuna := TorusMesh.new()
	reuna.inner_radius = r - 0.026
	reuna.outer_radius = r
	reuna.rings = 40
	reuna.ring_segments = 8
	var rm := S.osa(n, reuna, Vector3(0, h - 0.0175, 0), K.puu(c.darkened(0.25), 0, 0.3))
	rm.scale.y = 1.3
	S.osa(n, B.cyl(0.11, 0.05, 0.05, 18), Vector3(0, h - 0.055, 0), rauta)
	S.osa(n, B.cyl(0.034, 0.034, h - 0.16, 16), Vector3(0, h / 2.0 - 0.02, 0), rauta)
	S.osa(n, B.cyl(0.05, 0.05, 0.03, 16), Vector3(0, 0.36, 0), rauta)
	S.osa(n, B.cyl(0.036, 0.075, 0.12, 16), Vector3(0, 0.1, 0), rauta)
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var d := Vector3(cos(a), 0, sin(a))
		K.putkiketju(n, [d * 0.04 + Vector3(0, 0.1, 0), d * 0.2 + Vector3(0, 0.055, 0), d * 0.33 + Vector3(0, 0.025, 0)], 0.018, rauta, 8)
		S.osa(n, B.cyl(0.028, 0.032, 0.02, 12), d * 0.34 + Vector3(0, 0.01, 0), rauta)
	if tormays:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = r
		cyl.height = 1.0
		cs.shape = cyl
		cs.position.y = 0.5
		body.add_child(cs)
		n.add_child(body)
	return n


## Kahvikuppi ja lautanen Eraan: p = pöydän pinta, kulma = korvan suunta asteina.
static func kahvikuppi(e: S.Era, p: Vector3, kulma := 40.0, c := Color(0.96, 0.95, 0.92), kahvia := true) -> void:
	e.lierio(0.072, 0.045, 0.012, p + Vector3(0, 0.006, 0), c, Vector3.ZERO, 24)
	e.lierio(0.064, 0.05, 0.003, p + Vector3(0, 0.0122, 0), c.darkened(0.06), Vector3.ZERO, 24)
	e.lierio(0.04, 0.027, 0.062, p + Vector3(0, 0.044, 0), c, Vector3.ZERO, 24)
	var suu := TorusMesh.new()
	suu.inner_radius = 0.0365
	suu.outer_radius = 0.0415
	suu.rings = 24
	suu.ring_segments = 6
	e.b.add(suu, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.0755, 0)), c)
	e.lierio(0.0372, 0.0372, 0.001, p + Vector3(0, 0.0756, 0), Color(0.16, 0.08, 0.04) if kahvia else c.darkened(0.2), Vector3.ZERO, 24)
	var korva := TorusMesh.new()
	korva.inner_radius = 0.013
	korva.outer_radius = 0.02
	korva.rings = 16
	korva.ring_segments = 6
	var a := deg_to_rad(kulma)
	e.b.add(korva, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0), p + Vector3(cos(a) * 0.044, 0.046, sin(a) * 0.044)), c)


## Munkkivati lasikuvun alla tiskille: seitsemän sokerimunkkia, kupu ja nuppi. mk = vadin paikka tiskin pinnalla.
static func munkkikupu(p: Node3D, e: S.Era, mk: Vector3) -> void:
	S.osa(p, B.cyl(0.17, 0.15, 0.015, 32), mk + Vector3(0, 0.008, 0), K.emali(Color(0.95, 0.94, 0.9)))
	for k in 7:
		var a := TAU * k / 6.0
		var o := Vector3(0, 0.05, 0) if k == 6 else Vector3(cos(a) * 0.09, 0.0, sin(a) * 0.09)
		var tor := TorusMesh.new()
		tor.inner_radius = 0.014
		tor.outer_radius = 0.05
		tor.rings = 20
		tor.ring_segments = 10
		e.b.add(tor, Transform3D(Basis.IDENTITY, mk + o + Vector3(0, 0.034, 0)), Color(0.72, 0.44, 0.2))
		e.lierio(0.036, 0.04, 0.006, mk + o + Vector3(0, 0.047, 0), Color(0.93, 0.86, 0.74), Vector3.ZERO, 14)
	var kupu := S.osa(p, B.sphere(0.165, 24), mk + Vector3(0, 0.02, 0), K.lasi(Color(0.85, 0.92, 0.95), 0.16))
	kupu.scale.y = 0.95
	S.osa(p, B.sphere(0.014, 12), mk + Vector3(0, 0.185, 0), K.kromi())


## Tuhkakuppi (ruskea lasi) natsoineen Eraan: p = pöydän pinta.
static func tuhkakuppi(e: S.Era, p: Vector3, siemen: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var lasi := Color(0.5, 0.26, 0.08)
	e.lierio(0.052, 0.044, 0.012, p + Vector3(0, 0.006, 0), lasi.darkened(0.2), Vector3.ZERO, 18)
	var reuna := TorusMesh.new()
	reuna.inner_radius = 0.04
	reuna.outer_radius = 0.056
	reuna.rings = 24
	reuna.ring_segments = 8
	e.b.add(reuna, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.017, 0)), lasi)
	e.lierio(0.041, 0.041, 0.002, p + Vector3(0, 0.0125, 0), Color(0.36, 0.34, 0.32), Vector3.ZERO, 18)
	for i in 3:
		var b := rng.randf() * TAU
		var d := Vector3(cos(b), 0, sin(b))
		var kierto := Vector3(90, 90.0 - rad_to_deg(b) + rng.randf_range(-25.0, 25.0), 0)
		e.lierio(0.004, 0.004, 0.018, p + d * 0.014 + Vector3(0, 0.0175, 0), Color(0.92, 0.91, 0.87), kierto, 6)
		e.lierio(0.0041, 0.0041, 0.012, p + d * 0.028 + Vector3(0, 0.0175, 0), Color(0.8, 0.52, 0.24), kierto, 6)


## Pöydän pikkutavarat Eraan: tuhkakuppi, lasinaluspino ja mainoskortti pöydän reunan puolella kulmissa a, a + 40° ja a + 180° (asteina), jotta
## kutsujan lasit ja kupit mahtuvat väliin. p = pöydän keskikohta pinnan tasolla.
static func poydan_tavarat(e: S.Era, p: Vector3, a_ast: float, siemen: int, kortti := true) -> void:
	var a := deg_to_rad(a_ast)
	tuhkakuppi(e, p + Vector3(cos(a), 0, sin(a)) * 0.2, siemen)
	var b := a + 0.75
	for i in 4:
		var lp := p + Vector3(cos(b) * 0.36 + i * 0.002, 0.0015 + i * 0.003, sin(b) * 0.36 - i * 0.003)
		e.lierio(0.047, 0.047, 0.0028, lp, [Color(0.85, 0.8, 0.65), Color(0.75, 0.14, 0.1), Color(0.12, 0.25, 0.5)][(i + siemen) % 3], Vector3(0, i * 40, 0), 20)
		if i == 3:
			e.lierio(0.032, 0.032, 0.0034, lp, Color(0.93, 0.9, 0.82), Vector3.ZERO, 20)
	if kortti:  # teltaksi taitettu mainoskortti
		var kp := p + Vector3(-cos(a), 0, -sin(a)) * 0.2 + Vector3(0, 0.048, 0)
		var y := Basis(Vector3.UP, deg_to_rad(20.0 + siemen * 37.0))
		for s: float in [-1.0, 1.0]:
			var kb := y * Basis(Vector3.RIGHT, s * -0.25)
			var kk := kp + y * Vector3(0, 0, s * 0.0125)
			e.b.add(B.boxm(Vector3(0.08, 0.1, 0.0015)), Transform3D(kb, kk), Color(0.95, 0.85, 0.3))
			e.b.add(B.boxm(Vector3(0.066, 0.028, 0.001)), Transform3D(kb, kk + kb * Vector3(0, 0.024, s * 0.001)), Color(0.7, 0.1, 0.08))
			e.b.add(B.boxm(Vector3(0.05, 0.012, 0.001)), Transform3D(kb, kk + kb * Vector3(0, -0.012, s * 0.001)), Color(0.25, 0.2, 0.15))


## Istuimen pehmuste joustaa: istujan pakarat ja reidet painuvat siihen n. 3 cm (Pose.sit), jonka läpimenotarkistus sallii.
static func _pehmea(mi: MeshInstance3D) -> void:
	mi.set_meta("pehmea", 0.03)


## Baarituoli: istuimen yläpinta 0,48 (kuten istuvien hahmojen paikat), etu +Z eli istujan katse. laji 0 = pinnaselkä, 1 = pehmustettu
## selkä, 2 = selkänojaton jakkara. Selkänoja on istujan takana (-Z), jalat puuta tai (metalli) mustaa putkea.
static func tuoli(laji := 0, c := Color(0.4, 0.23, 0.13), kangas_c := Color(0.5, 0.1, 0.1), metalli := false) -> Node3D:
	var n := Node3D.new()
	n.name = "Baarituoli"
	var ist := 0.48
	var jm: Material = K.emali(Color(0.09, 0.09, 0.1)) if metalli else K.puu(c.darkened(0.15), 1)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			K.putki(n, Vector3(sx * 0.165, ist - 0.06, sz * 0.165), Vector3(sx * 0.2, 0.0, sz * (0.2 if sz > 0.0 else 0.22)), 0.013 if metalli else 0.018, jm, 8)
		K.putki(n, Vector3(sx * 0.183, 0.22, 0.183), Vector3(sx * 0.183, 0.22, -0.195), 0.01, jm, 6)
	K.putki(n, Vector3(-0.183, 0.22, -0.01), Vector3(0.183, 0.22, -0.01), 0.01, jm, 6)
	S.puu(n, Vector3(0.4, 0.045, 0.4), Vector3(0, ist - 0.055, 0), c)
	if laji == 1 or metalli:
		_pehmea(S.laatikko(n, Vector3(0.41, 0.03, 0.41), Vector3(0, ist - 0.018, 0), paallinen(kangas_c)))
		_pehmea(S.laatikko(n, Vector3(0.36, 0.006, 0.36), Vector3(0, ist - 0.003, 0), paallinen(kangas_c.lightened(0.04))))
	else:
		S.puu(n, Vector3(0.43, 0.03, 0.42), Vector3(0, ist - 0.018, 0), c.lightened(0.05))
		S.puu(n, Vector3(0.37, 0.006, 0.36), Vector3(0, ist - 0.003, 0), c.lightened(0.05))
	if laji == 2:
		return n
	var ylos := Vector3(0, 0.42, -0.07)  # selkänojan kallistus taakse
	for sx: float in [-1.0, 1.0]:
		K.putki(n, Vector3(sx * 0.175, ist - 0.05, -0.2), Vector3(sx * 0.175, ist, -0.2) + ylos, 0.016, jm, 8)
	if laji == 1:
		S.laatikko(n, Vector3(0.38, 0.24, 0.035), Vector3(0, ist + 0.29, -0.235), paallinen(kangas_c), Vector3(-9.5, 0, 0))
		S.puu(n, Vector3(0.4, 0.26, 0.014), Vector3(0, ist + 0.29, -0.256), c, Vector3(-9.5, 0, 0))
	else:
		S.puu(n, Vector3(0.4, 0.07, 0.022), Vector3(0, ist + 0.4, -0.267), c, Vector3(-9.5, 0, 0))
		for i in 4:
			var x := -0.105 + i * 0.07
			K.putki(n, Vector3(x, ist - 0.02, -0.19), Vector3(x, ist + 0.38, -0.258), 0.0085, jm, 6)
	return n


## Seinäpenkki: pehmustettu istuin (yläpinta 0,48) ja nappikuvioinen selkänoja pystysaumoin. Takapinta z = 0, etu +Z.
static func seinapenkki(lev: float, c := Color(0.5, 0.1, 0.1), puun_c := Color(0.35, 0.2, 0.11), selka_h := 1.15, tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Seinapenkki"
	S.laatikko(n, Vector3(lev - 0.04, 0.1, 0.42), Vector3(0, 0.05, 0.25), musta())
	S.puu(n, Vector3(lev, 0.26, 0.48), Vector3(0, 0.23, 0.26), puun_c)
	_pehmea(S.laatikko(n, Vector3(lev - 0.02, 0.1, 0.5), Vector3(0, 0.4, 0.28), paallinen(c)))
	_pehmea(S.osa(n, B.cyl(0.045, 0.045, lev - 0.02, 12), Vector3(0, 0.425, 0.53), paallinen(c), Vector3(0, 0, 90)))
	_pehmea(S.laatikko(n, Vector3(lev - 0.02, 0.03, 0.46), Vector3(0, 0.465, 0.29), paallinen(c.lightened(0.03))))
	S.puu(n, Vector3(lev, selka_h, 0.05), Vector3(0, selka_h / 2.0, 0.025), puun_c)
	S.puu(n, Vector3(lev + 0.02, 0.04, 0.09), Vector3(0, selka_h + 0.01, 0.045), puun_c.darkened(0.15))
	var kpl := maxi(1, roundi(lev / 0.24))
	var w := (lev - 0.02) / kpl
	var e := S.Era.new()
	for i in kpl:
		var x := -lev / 2.0 + 0.01 + (i + 0.5) * w
		var ty := B.capsule(w * 0.5, selka_h - 0.52)
		var mi := S.osa(n, ty, Vector3(x, 0.48 + (selka_h - 0.5) / 2.0, 0.055), paallinen(c))
		mi.scale.z = 0.55
		for y: float in [0.72, 0.95]:
			e.pallo(0.009, Vector3(x + w / 2.0, y, 0.075), MESSINKI)
	e.valmis(n, "Napit")
	if tormays:
		S.este(n, Vector3(lev, 0.95, 0.55), Vector3(0, 0.475, 0.275))
	return n


# --- Lava ja äänentoisto --------------------------------------------------------------------------------------------

## Esiintymislava: juuri lattialla keskellä. Matto tai lankkukansi, etureunan alumiinilista ja mustat levyt sivuilla.
static func lava(koko: Vector2, h: float, matto := Color(0.16, 0.13, 0.16), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Lava"
	S.laatikko(n, Vector3(koko.x - 0.03, h - 0.03, koko.y - 0.03), Vector3(0, (h - 0.03) / 2.0, 0), musta(0.85))
	var pm := K.lattia(7, matto, matto.lightened(0.12), 0.4)
	S.pinta(n, Vector3(koko.x, 0.03, koko.y), Vector3(0, h - 0.015, 0), pm)
	for sz: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(koko.x + 0.02, 0.035, 0.02), Vector3(0, h - 0.0165, sz * koko.y / 2.0), K.rosteri(Color(0.8, 0.78, 0.7)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.02, 0.035, koko.y + 0.02), Vector3(sx * koko.x / 2.0, h - 0.0165, 0), K.rosteri(Color(0.8, 0.78, 0.7)))
	var kpl := maxi(2, int(koko.x / 0.6))
	for sz: float in [-1.0, 1.0]:
		for i in kpl:
			S.laatikko(n, Vector3(koko.x / kpl - 0.03, h - 0.1, 0.008), Vector3(-koko.x / 2.0 + (i + 0.5) * koko.x / kpl, (h - 0.05) / 2.0, sz * (koko.y / 2.0 - 0.012)), K.puu(Color(0.16, 0.12, 0.1), 1))
	if tormays:
		S.este(n, Vector3(koko.x, h, koko.y), Vector3(0, h / 2.0, 0))
	return n


## PA-kaiutin, juuri alareunassa: huopapintainen kotelo metallikulmin, basso, torvi ja ritiläverkko.
static func kaiutin(koko := Vector3(0.5, 1.0, 0.5), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Kaiutin"
	S.laatikko(n, koko, Vector3(0, koko.y / 2.0, 0), musta(0.95))
	var z := koko.z / 2.0
	S.laatikko(n, Vector3(koko.x - 0.05, koko.y - 0.05, 0.012), Vector3(0, koko.y / 2.0, z + 0.004), B.mat(Color(0.11, 0.11, 0.12)))
	var r := koko.x * 0.36
	S.osa(n, B.cyl(r, r, 0.012, 28), Vector3(0, r + 0.09, z + 0.008), K.emali(Color(0.2, 0.2, 0.21)), Vector3(90, 0, 0))
	S.osa(n, B.cyl(r * 0.88, r * 0.88, 0.014, 28), Vector3(0, r + 0.09, z + 0.008), B.mat(Color(0.035, 0.035, 0.04)), Vector3(90, 0, 0))
	var kupu := S.osa(n, B.sphere(r * 0.34, 16), Vector3(0, r + 0.09, z + 0.008), K.emali(Color(0.16, 0.16, 0.17)))
	kupu.scale.z = 0.35
	var ty := koko.y - 0.2
	S.laatikko(n, Vector3(koko.x * 0.66, 0.17, 0.012), Vector3(0, ty, z + 0.008), K.emali(Color(0.17, 0.17, 0.18)))
	S.laatikko(n, Vector3(koko.x * 0.56, 0.1, 0.014), Vector3(0, ty, z + 0.008), B.mat(Color(0.02, 0.02, 0.025)))
	S.laatikko(n, Vector3(0.09, 0.022, 0.004), Vector3(koko.x / 2.0 - 0.09, 0.06, z + 0.012), K.kromi())
	for sx: float in [-1.0, 1.0]:
		for sy: float in [0.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				S.laatikko(n, Vector3(0.05, 0.05, 0.05), Vector3(sx * (koko.x / 2.0 - 0.021), 0.021 + sy * (koko.y - 0.042), sz * (z - 0.021)), K.rosteri(Color(0.45, 0.46, 0.48)))
		S.laatikko(n, Vector3(0.008, 0.06, 0.16), Vector3(sx * (koko.x / 2.0 + 0.002), koko.y * 0.68, 0), B.mat(Color(0.02, 0.02, 0.025)))
	if tormays:
		S.este(n, koko, Vector3(0, koko.y / 2.0, 0))
	return n


## Mikrofoniteline: pyöreä valurautajalka, teleskooppiputki, kiristin, pidike ja mikrofoni, jonka johto laskeutuu lattialle. h = mikrofonin korkeus.
static func mikrofoni(h := 1.5, johto := Vector3(-0.6, 0, 0.5)) -> Node3D:
	var n := Node3D.new()
	n.name = "Mikrofoni"
	S.osa(n, B.cyl(0.13, 0.15, 0.022, 28), Vector3(0, 0.011, 0), musta(0.5))
	S.osa(n, B.cyl(0.012, 0.012, h * 0.6, 12), Vector3(0, h * 0.3 + 0.02, 0), musta(0.4))
	S.osa(n, B.cyl(0.008, 0.008, h * 0.4, 12), Vector3(0, h * 0.8 - 0.02, 0), K.kromi())
	S.osa(n, B.cyl(0.018, 0.018, 0.05, 12), Vector3(0, h * 0.6 + 0.02, 0), musta(0.6))
	S.osa(n, B.cyl(0.018, 0.014, 0.17, 14), Vector3(0, h + 0.015, 0.03), musta(0.45), Vector3(62, 0, 0))
	S.osa(n, B.sphere(0.027, 16), Vector3(0, h + 0.06, 0.115), K.rosteri(Color(0.4, 0.41, 0.43)))
	S.osa(n, B.cyl(0.0275, 0.0275, 0.008, 16), Vector3(0, h + 0.055, 0.106), K.kromi(), Vector3(62, 0, 0))
	var pts := [Vector3(0, h - 0.03, -0.05), Vector3(0.03, h * 0.55, -0.05), Vector3(0.02, 0.2, -0.04), Vector3(-0.03, 0.012, 0.16),
		Vector3(johto.x * 0.4, 0.008, johto.z * 0.7), Vector3(johto.x * 0.8, 0.008, johto.z * 0.6), Vector3(johto.x, 0.008, johto.z)]
	K.putkiketju(n, pts, 0.005, musta(), 6)
	return n


## Valokiskon lamppuja seinällä: kpl kohdevaloa kiskossa, värikalvot varit. Seinän pinta z = 0.
static func valokisko(lev: float, varit: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "Valokisko"
	S.laatikko(n, Vector3(lev, 0.03, 0.03), Vector3(0, 0, 0.2), musta(0.5))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.03, 0.03, 0.2), Vector3(sx * lev * 0.42, 0, 0.1), musta(0.5))
	for i in varit.size():
		var x := -lev / 2.0 + (i + 0.5) * lev / varit.size()
		var l := Node3D.new()
		l.position = Vector3(x, -0.03, 0.22)
		l.rotation = Vector3(deg_to_rad(35), deg_to_rad((i - (varit.size() - 1) / 2.0) * -14.0), 0)
		n.add_child(l)
		S.osa(l, B.cyl(0.065, 0.05, 0.2, 18), Vector3(0, -0.02, 0.08), musta(0.5), Vector3(90, 0, 0))
		S.osa(l, B.cyl(0.056, 0.056, 0.006, 18), Vector3(0, -0.02, 0.181), K.hehku(varit[i], 1.8), Vector3(90, 0, 0))
		for sx: float in [-1.0, 1.0]:
			S.laatikko(l, Vector3(0.005, 0.07, 0.02), Vector3(sx * 0.066, 0.0, 0.07), musta(0.5))
	return n


## Peilipallo: himmeä pohja ja neliöpeilejä riveissä. Juuri pallon keskellä.
static func peilipallo(r := 0.3) -> MeshInstance3D:
	var e := S.Era.new()
	e.b.add(B.sphere(r * 0.985, 20), Transform3D.IDENTITY, Color(0.3, 0.3, 0.33))
	var riveja := 15
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in riveja:
		var fi := -PI / 2.0 + PI * (i + 0.5) / riveja
		var kpl := maxi(3, roundi(TAU * cos(fi) * riveja / PI))
		for j in kpl:
			var a := TAU * j / kpl
			var d := Vector3(cos(fi) * cos(a), sin(fi), cos(fi) * sin(a))
			var b := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
			b = b * Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
			e.b.add(B.boxm(Vector3(PI * r / riveja * 0.9, PI * r / riveja * 0.9, 0.006)), Transform3D(b, d * r), Color(0.86, 0.88, 0.92) * rng.randf_range(0.85, 1.0))
	var mi := MeshInstance3D.new()
	mi.name = "Peilipallo"
	mi.mesh = e.b.commit()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.metallic = 1.0
	m.roughness = 0.12
	mi.material_override = m
	return mi


# --- Seinät ---------------------------------------------------------------------------------------------------------

## Liitutaulu tarjouksineen: puukehys, otsikko ja rivit [tuote, hinta]. Seinän pinta z = 0, juuri keskellä.
static func liitutaulu(otsikko: String, rivit: Array, koko := Vector2(0.8, 1.0), c := Color(0.42, 0.26, 0.14)) -> Node3D:
	var n := Node3D.new()
	n.name = "Liitutaulu"
	S.laatikko(n, Vector3(koko.x, koko.y, 0.014), Vector3(0, 0, 0.01), B.mat(Color(0.09, 0.12, 0.1)))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(koko.x + 0.09, 0.05, 0.035), Vector3(0, s * (koko.y / 2.0 + 0.02), 0.018), c)
		S.puu(n, Vector3(0.05, koko.y + 0.09, 0.035), Vector3(s * (koko.x / 2.0 + 0.02), 0, 0.018), c)
	S.puu(n, Vector3(koko.x * 0.7, 0.015, 0.05), Vector3(0, -koko.y / 2.0 + 0.005, 0.05), c)
	S.laatikko(n, Vector3(0.06, 0.009, 0.009), Vector3(-0.1, -koko.y / 2.0 + 0.018, 0.055), B.mat(Color(0.95, 0.95, 0.92)), Vector3(0, 20, 0))
	# Otsikko ylös ja rivit tasavälein sen alle: korkeudet lasketaan teksteistä, joten leveäkään taulu ei mene päällekkäin.
	var mitta := minf(koko.x, koko.y)
	var o := S.teksti(n, otsikko, Vector3.ZERO, int(mitta * 21), Color(1.0, 0.92, 0.6), "kasin")
	S.sovita(o, koko.x - 0.08)
	var ok := o.font_size * o.pixel_size
	o.position = Vector3(0, koko.y / 2.0 - 0.02 - ok / 2.0, 0.02)
	var yla := koko.y / 2.0 - 0.03 - ok
	var vali := (yla + koko.y / 2.0 - 0.05) / maxi(rivit.size(), 1)
	for i in rivit.size():
		var y := yla - (i + 0.5) * vali
		var a := S.teksti(n, rivit[i][0], Vector3(-koko.x / 2.0 + 0.05, y, 0.02), int(mitta * 10.5), Color(0.93, 0.94, 0.9), "kasin")
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var h := S.teksti(n, rivit[i][1], Vector3(koko.x / 2.0 - 0.05, y, 0.02), int(mitta * 10.5), Color(1.0, 0.85, 0.5), "kasin")
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var lev := koko.x - 0.1  # rivi mahtuu taululle: tuote vasemmalle, hinta oikealle
		S.sovita(h, lev * 0.34)
		S.sovita(a, lev if String(rivit[i][1]).is_empty() else lev * 0.62)
	return n


## Tikkataulu suojakehässä: sektorit, renkaat, napakymppi ja kolme tikkaa. Seinän pinta z = 0, juuri keskellä.
static func tikkataulu() -> Node3D:
	var n := Node3D.new()
	n.name = "Tikkataulu"
	S.osa(n, B.cyl(0.32, 0.32, 0.03, 40), Vector3(0, 0, 0.015), K.puu(Color(0.3, 0.18, 0.1), 0), Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.226, 0.226, 0.05, 40), Vector3(0, 0, 0.025), musta(), Vector3(90, 0, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var musta_c := Color(0.07, 0.07, 0.07)
	var val := Color(0.88, 0.82, 0.66)
	var pun := Color(0.75, 0.1, 0.1)
	var vih := Color(0.08, 0.42, 0.2)
	for q: Array in [[0.016, 0.099, musta_c, val], [0.099, 0.107, pun, vih], [0.107, 0.162, musta_c, val], [0.162, 0.17, pun, vih], [0.0, 0.0064, pun, pun], [0.0064, 0.016, vih, vih]]:
		for i in 20:
			for p in 2:
				var a0 := TAU * (i + p * 0.5 - 0.5) / 20.0
				var a1 := TAU * (i + p * 0.5) / 20.0
				var o := [Vector3(sin(a0) * q[0], cos(a0) * q[0], 0), Vector3(sin(a0) * q[1], cos(a0) * q[1], 0), Vector3(sin(a1) * q[1], cos(a1) * q[1], 0), Vector3(sin(a1) * q[0], cos(a1) * q[0], 0)]
				for k: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(q[2] if i % 2 == 0 else q[3])
					st.set_normal(Vector3(0, 0, 1))
					st.add_vertex(o[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	mi.position.z = 0.0512
	n.add_child(mi)
	var luvut := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
	for i in 20:
		var a := TAU * i / 20.0
		S.teksti(n, str(luvut[i]), Vector3(sin(a) * 0.196, cos(a) * 0.196, 0.0515), 5, Color(0.92, 0.92, 0.88))
	for d: Array in [[0.02, 0.05, Color(0.8, 0.1, 0.1)], [-0.05, 0.09, Color(0.8, 0.1, 0.1)], [0.08, -0.04, Color(0.1, 0.25, 0.7)]]:
		var p := Vector3(d[0], d[1], 0.05)
		S.osa(n, B.cyl(0.0035, 0.0035, 0.05, 8), p + Vector3(0, 0, 0.045), messinki(), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.002, 0.002, 0.05, 6), p + Vector3(0, 0, 0.09), musta(), Vector3(90, 0, 0))
		S.laatikko(n, Vector3(0.03, 0.001, 0.035), p + Vector3(0, 0, 0.125), B.mat(d[2]))
		S.laatikko(n, Vector3(0.001, 0.03, 0.035), p + Vector3(0, 0, 0.125), B.mat(d[2]))
	return n


## Kehystetty valokuva tai mainos: maisema varjostimetta. laji 0 järvimaisema, 1 olutmainos, 2 mustavalkoinen ryhmäkuva, 3 joutsenet,
## 4 moottoripyörä. Seinän pinta z = 0, juuri keskellä.
static func taulu(laji := 0, koko := Vector2(0.7, 0.5), kehys := Color(0.35, 0.2, 0.1)) -> Node3D:
	var n := Node3D.new()
	n.name = "Taulu"
	var w := koko.x
	var h := koko.y
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(w + 0.06, 0.04, 0.03), Vector3(0, s * (h / 2.0 + 0.012), 0.015), kehys)
		S.puu(n, Vector3(0.04, h + 0.06, 0.03), Vector3(s * (w / 2.0 + 0.012), 0, 0.015), kehys)
	var e := S.Era.new()
	var pala := func(k: Vector2, p: Vector2, c: Color, z := 0.0, kulma := 0.0) -> void:
		e.laatikko(Vector3(k.x * w, k.y * h, 0.0006), Vector3(p.x * w, p.y * h, 0.012 + z), c, Vector3(0, 0, kulma))
	match laji:
		1:
			pala.call(Vector2(1, 1), Vector2.ZERO, Color(0.55, 0.07, 0.06))
			pala.call(Vector2(0.94, 0.03), Vector2(0, 0.42), MESSINKI, 0.0006)
			pala.call(Vector2(0.94, 0.03), Vector2(0, -0.42), MESSINKI, 0.0006)
			e.lierio(h * 0.12, h * 0.1, 0.0006, Vector3(w * 0.32, -h * 0.05, 0.0128), Color(0.92, 0.66, 0.16), Vector3(90, 0, 0), 24)
			pala.call(Vector2(0.17, 0.4), Vector2(0.32, -0.08), Color(0.92, 0.66, 0.16), 0.0012)
			pala.call(Vector2(0.19, 0.11), Vector2(0.32, 0.14), Color(0.97, 0.95, 0.88), 0.0016)
			# Tekstit tuopin vasemmalle puolelle: vapaa väli kehyksestä (-0,46 w) lasiin (0,22 w).
			S.sovita(S.teksti(n, "KONTIO", Vector3(-w * 0.125, h * 0.08, 0.016), int(w * 19), Color(0.98, 0.88, 0.6), "cooper"), w * 0.6)
			S.sovita(S.teksti(n, "kylmänä hanasta", Vector3(-w * 0.125, -h * 0.18, 0.016), int(w * 11), Color(0.95, 0.85, 0.7)), w * 0.6)
		2:
			pala.call(Vector2(1, 1), Vector2.ZERO, Color(0.9, 0.88, 0.82))
			pala.call(Vector2(0.86, 0.78), Vector2(0, 0.02), Color(0.5, 0.49, 0.46), 0.0006)
			pala.call(Vector2(0.86, 0.3), Vector2(0, -0.22), Color(0.36, 0.35, 0.33), 0.001)
			for i in 9:
				var x := -0.34 + (i % 5) * 0.17 + (0.085 if i > 4 else 0.0)
				var y := -0.12 if i < 5 else 0.06
				var z := 0.002 if i < 5 else 0.0014
				e.lierio(h * 0.055, h * 0.055, 0.0006, Vector3(x * w, (y + 0.13) * h, 0.012 + z), Color(0.76, 0.74, 0.7), Vector3(90, 0, 0), 14)
				pala.call(Vector2(0.12, 0.2), Vector2(x, y - 0.02), Color(0.2, 0.2, 0.2) if i % 2 == 0 else Color(0.62, 0.61, 0.58), z)
		3:
			pala.call(Vector2(1, 1), Vector2.ZERO, Color(0.62, 0.76, 0.86))
			pala.call(Vector2(1, 0.5), Vector2(0, -0.25), Color(0.2, 0.4, 0.55), 0.0006)
			pala.call(Vector2(1, 0.1), Vector2(0, 0.04), Color(0.14, 0.28, 0.18), 0.001)
			for q: Vector2 in [Vector2(-0.16, -0.16), Vector2(0.14, -0.24)]:
				e.lierio(h * 0.1, h * 0.1, 0.0006, Vector3(q.x * w, q.y * h, 0.0136), Color.WHITE, Vector3(90, 0, 0), 18)
				pala.call(Vector2(0.035, 0.24), q + Vector2(0.09, 0.14), Color.WHITE, 0.0016, -8.0)
				pala.call(Vector2(0.07, 0.045), q + Vector2(0.12, 0.25), Color.WHITE, 0.0018)
				pala.call(Vector2(0.035, 0.025), q + Vector2(0.165, 0.245), Color(0.95, 0.7, 0.1), 0.002)
		4:
			pala.call(Vector2(1, 1), Vector2.ZERO, Color(0.85, 0.5, 0.2))
			pala.call(Vector2(1, 0.3), Vector2(0, -0.35), Color(0.24, 0.2, 0.2), 0.0006)
			e.lierio(h * 0.22, h * 0.22, 0.0006, Vector3(-w * 0.05, h * 0.16, 0.0126), Color(0.98, 0.82, 0.4), Vector3(90, 0, 0), 24)
			for sx: float in [-0.24, 0.24]:
				e.lierio(h * 0.15, h * 0.15, 0.0006, Vector3(sx * w, -h * 0.16, 0.0136), Color(0.06, 0.06, 0.07), Vector3(90, 0, 0), 20)
				e.lierio(h * 0.09, h * 0.09, 0.0006, Vector3(sx * w, -h * 0.16, 0.0142), Color(0.6, 0.6, 0.62), Vector3(90, 0, 0), 20)
			pala.call(Vector2(0.4, 0.12), Vector2(0, -0.04), Color(0.1, 0.1, 0.12), 0.002)
			pala.call(Vector2(0.2, 0.14), Vector2(0.03, 0.06), Color(0.6, 0.08, 0.08), 0.0024, -10.0)
			pala.call(Vector2(0.03, 0.34), Vector2(0.2, 0.02), Color(0.7, 0.7, 0.72), 0.0024, 24.0)
		_:
			pala.call(Vector2(1, 1), Vector2.ZERO, Color(0.95, 0.75, 0.5))
			pala.call(Vector2(1, 0.35), Vector2(0, 0.32), Color(0.62, 0.68, 0.8), 0.0004)
			pala.call(Vector2(1, 0.42), Vector2(0, -0.29), Color(0.55, 0.45, 0.42), 0.0006)
			pala.call(Vector2(1, 0.07), Vector2(0, -0.06), Color(0.15, 0.2, 0.18), 0.001)
			e.lierio(h * 0.07, h * 0.07, 0.0006, Vector3(w * 0.18, h * 0.05, 0.0126), Color(1.0, 0.93, 0.7), Vector3(90, 0, 0), 20)
			for i in 9:
				var kx := -0.46 + i * 0.045
				e.lierio(0.0, w * 0.03, h * (0.3 + 0.12 * sin(i * 2.3)), Vector3(kx * w, h * (0.02 + 0.05 * sin(i * 2.3)), 0.0142), Color(0.08, 0.13, 0.1), Vector3.ZERO, 4)
			pala.call(Vector2(0.24, 0.035), Vector2(0.12, -0.28), Color(0.25, 0.14, 0.08), 0.0016)
	var mi := e.valmis(n, "Kuva")
	mi.scale.z = 1.0
	var la := S.laatikko(n, Vector3(w, h, 0.002), Vector3(0, 0, 0.021), K.lasi(Color(0.9, 0.95, 1.0), 0.06))
	la.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Neonkyltti: tumma pohjalevy, hehkuva kehysputki ja teksti. Seinän pinta z = 0, juuri keskellä.
static func neon(teksti: String, c: Color, koko := Vector2(0.9, 0.35), kehys := Color(0.3, 0.6, 1.0)) -> Node3D:
	var n := Node3D.new()
	n.name = "Neon"
	S.laatikko(n, Vector3(koko.x, koko.y, 0.02), Vector3(0, 0, 0.012), K.emali(Color(0.05, 0.05, 0.07)))
	var hm := K.hehku(kehys, 2.2)
	var x := koko.x / 2.0 - 0.04
	var y := koko.y / 2.0 - 0.04
	for s: float in [-1.0, 1.0]:
		S.osa(n, B.cyl(0.008, 0.008, x * 2.0, 8), Vector3(0, s * y, 0.045), hm, Vector3(0, 0, 90))
		S.osa(n, B.cyl(0.008, 0.008, y * 2.0, 8), Vector3(s * x, 0, 0.045), hm)
		for t: float in [-1.0, 1.0]:
			S.osa(n, B.sphere(0.0085, 8), Vector3(s * x, t * y, 0.045), hm)
	var l := S.teksti(n, teksti, Vector3(0, 0, 0.05), int(koko.y * 62), c, "neon")
	l.shaded = false
	S.sovita(l, koko.x - 0.2)
	l.outline_size = 6
	l.outline_modulate = Color(c.r, c.g, c.b, 0.35)
	return n


## Karaoken näyttö seinällä: musta kotelo paksuine reunuksineen, sininen kuva ja merkkivalo. Sanat kutsuja piirtää omalla Label3D:llään
## n. 0,2 m seinästä. Seinän pinta z = 0, juuri keskellä.
static func karaokeruutu(koko := Vector2(2.2, 1.3)) -> Node3D:
	var n := Node3D.new()
	n.name = "Karaokeruutu"
	var x := koko.x / 2.0
	var y := koko.y / 2.0
	S.laatikko(n, Vector3(koko.x, koko.y, 0.06), Vector3(0, 0, 0.03), musta(0.5))
	for s: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(koko.x + 0.02, 0.06, 0.085), Vector3(0, s * (y - 0.03), 0.0425), musta(0.35))
		S.laatikko(n, Vector3(0.09, koko.y, 0.085), Vector3(s * (x - 0.035), 0, 0.0425), musta(0.35))
	S.laatikko(n, Vector3(0.02, 0.012, 0.004), Vector3(x - 0.12, 0.03 - y, 0.087), K.hehku(Color(1.0, 0.2, 0.1), 2.0))
	S.teksti(n, "KARAOKE PRO", Vector3(0.3 - x, 0.03 - y, 0.087), 4, Color(0.75, 0.76, 0.78))
	var kuva := S.laatikko(n, Vector3(koko.x - 0.16, koko.y - 0.12, 0.004), Vector3(0, 0, 0.064), B.unshaded(Color(0.08, 0.12, 0.35)))
	kuva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Sovittaa sanojen Label3D:n karaokeruudun kuvan sisään: rivitys kuvan leveydestä ja pikselikoko niin, että kolme riviä mahtuu.
static func karaoketeksti(l: Label3D, koko := Vector2(2.2, 1.3)) -> void:
	l.pixel_size = 0.0075
	l.width = (koko.x - 0.26) / l.pixel_size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD


## Lyijypuitteinen vinoruutuikkuna, jonka takana palaa valo: puukarmi ja keskipuite, erisävyiset lasiruudut ja lyijylistat.
## Seinän pinta z = 0, juuri lasin keskellä.
static func vinoruutu(w: float, h: float, c := Color(0.12, 0.08, 0.05), lasi_c := Color(0.86, 0.7, 0.4)) -> Node3D:
	var n := Node3D.new()
	n.name = "Vinoruutu"
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(w + 0.16, 0.08, 0.07), Vector3(0, s * (h / 2.0 + 0.04), 0.035), c)
		S.puu(n, Vector3(0.08, h, 0.07), Vector3(s * (w / 2.0 + 0.04), 0, 0.035), c)
	S.puu(n, Vector3(0.045, h, 0.06), Vector3(0, 0, 0.03), c)
	var rajat := PackedVector2Array([Vector2(-w, -h) / 2.0, Vector2(w, -h) / 2.0, Vector2(w, h) / 2.0, Vector2(-w, h) / 2.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2(w, h))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var e := S.Era.new()
	var ax := 0.085
	var ay := 0.11
	var nx := int(w / ax / 2.0) + 2
	var ny := int(h / ay / 2.0) + 2
	for i in range(-nx, nx + 1):
		for j in range(-ny, ny + 1):
			if posmod(i + j, 2) == 1:
				continue
			var k := Vector2(i * ax, j * ay)
			var kulmat := PackedVector2Array([k + Vector2(ax, 0), k + Vector2(0, ay), k - Vector2(ax, 0), k - Vector2(0, ay)])
			var savy := lasi_c.lerp(Color(0.95, 0.52, 0.2) if rng.randf() < 0.5 else Color(0.98, 0.9, 0.68), rng.randf() * 0.3)
			savy = savy.darkened(rng.randf_range(0.0, 0.25))
			for pala: PackedVector2Array in Geometry2D.intersect_polygons(kulmat, rajat):
				for q in range(1, pala.size() - 1):
					for v: Vector2 in [pala[0], pala[q], pala[q + 1]]:
						st.set_color(savy.lightened(0.18 * maxf(0.0, 1.0 - v.length() / (w * 0.5))))
						st.add_vertex(Vector3(v.x, v.y, 0.012))
			for q: Array in [[kulmat[0], kulmat[1]], [kulmat[1], kulmat[2]]]:
				for osa: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array(q), rajat):
					var d := osa[osa.size() - 1] - osa[0]
					var keski := (osa[osa.size() - 1] + osa[0]) / 2.0
					e.laatikko(Vector3(d.length() + 0.006, 0.009, 0.009), Vector3(keski.x, keski.y, 0.016), Color(0.13, 0.13, 0.13), Vector3(0, 0, rad_to_deg(d.angle())))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	S.osa(n, st.commit(), Vector3.ZERO, m).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.valmis(n, "Lyijyt")
	return n


## Kuvaputkitelkkari seinätelineessä: kotelo, etukehys, nappipaneeli ja kannatin. Seinän pinta z = 0, juuri kotelon korkeudella;
## ruutu on n. 0,56 m seinästä. Meta "ruutu" = kuvapinnan solmu (0,56 x 0,42).
static func telkkari() -> Node3D:
	var n := Node3D.new()
	n.name = "Telkkari"
	var m := musta(0.55)
	var teras := K.rosteri(Color(0.5, 0.51, 0.53))
	var z := 0.44
	S.laatikko(n, Vector3(0.72, 0.56, 0.32), Vector3(0, 0, z - 0.08), m)
	S.laatikko(n, Vector3(0.5, 0.4, 0.16), Vector3(0, 0.01, z - 0.32), m)
	S.laatikko(n, Vector3(0.74, 0.58, 0.03), Vector3(0, 0, z + 0.1), K.emali(Color(0.22, 0.22, 0.24)))
	for i in 7:
		S.laatikko(n, Vector3(0.4, 0.006, 0.006), Vector3(0, 0.282, z - 0.2 + i * 0.035), K.emali(Color(0.2, 0.2, 0.21)))
	S.laatikko(n, Vector3(0.58, 0.44, 0.012), Vector3(-0.04, 0.02, z + 0.112), musta(0.3))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.56, 0.42)
	var ruutu := S.osa(n, quad, Vector3(-0.04, 0.02, z + 0.1195), B.unshaded(Color(0.16, 0.2, 0.32)))
	ruutu.set_meta("liikkuu", true)
	S.laatikko(n, Vector3(0.06, 0.42, 0.01), Vector3(0.31, 0.0, z + 0.118), K.emali(Color(0.16, 0.16, 0.18)))
	for k in 3:
		S.osa(n, B.cyl(0.012, 0.012, 0.01, 10), Vector3(0.31, 0.12 - k * 0.06, z + 0.125), K.kromi(), Vector3(90, 0, 0))
	S.osa(n, B.sphere(0.007, 8), Vector3(0.31, -0.16, z + 0.124), K.hehku(Color(1.0, 0.15, 0.1), 2.0))
	S.laatikko(n, Vector3(0.6, 0.02, 0.5), Vector3(0, -0.29, z - 0.12), teras)
	S.laatikko(n, Vector3(0.56, 0.08, 0.012), Vector3(0, -0.3, 0.006), teras)
	for sx: float in [-1.0, 1.0]:
		K.putki(n, Vector3(sx * 0.22, -0.58, 0.012), Vector3(sx * 0.22, -0.3, z), 0.012, teras)
		S.laatikko(n, Vector3(0.07, 0.14, 0.012), Vector3(sx * 0.22, -0.58, 0.006), teras)
	n.set_meta("ruutu", ruutu)
	return n


## Nahkasohva tai -nojatuoli (paikkoja 1): pehmustetut istuin- ja selkätyynyt, pyöreät käsinojat ja puujalat. Takapinta z = 0, etu +Z,
## istuimen yläpinta 0,43. lev = ulkomitta käsinojineen.
static func nahkasohva(lev := 2.4, paikkoja := 3, c := Color(0.3, 0.15, 0.09), tormays := true, kangas: Material = null, runko: Material = null) -> Node3D:
	var n := Node3D.new()
	n.name = "Nahkasohva"
	var m: Material = kangas if kangas != null else paallinen(c)
	var tumma: Material = runko if runko != null else paallinen(c.darkened(0.18))
	S.osa(n, S.pehmuste(Vector3(lev - 0.06, 0.2, 0.76), 0.03), Vector3(0, 0.2, 0.42), tumma)
	S.osa(n, S.pehmuste(Vector3(lev - 0.1, 0.66, 0.15), 0.05), Vector3(0, 0.44, 0.08), tumma)
	var w := (lev - 0.36) / paikkoja
	for i in paikkoja:
		var x := -(lev - 0.36) / 2.0 + (i + 0.5) * w
		S.osa(n, S.pehmuste(Vector3(w - 0.006, 0.15, 0.6), 0.045, 0.018), Vector3(x, 0.345, 0.54), m)
		S.osa(n, S.pehmuste(Vector3(w - 0.006, 0.46, 0.18), 0.06, 0.012), Vector3(x, 0.63, 0.2), m, Vector3(-9, 0, 0))
		for k in 3:  # napit selkätyynyssä
			var nappi := S.osa(n, B.sphere(0.013, 10), Vector3(x + (k - 1) * w * 0.27, 0.66, 0.29), tumma)
			nappi.scale.z = 0.5
	for sx: float in [-1.0, 1.0]:
		var ax := sx * (lev / 2.0 - 0.09)
		S.osa(n, S.pehmuste(Vector3(0.17, 0.42, 0.82), 0.045), Vector3(ax, 0.32, 0.42), m)
		S.osa(n, B.capsule(0.095, 0.86), Vector3(ax, 0.55, 0.42), m, Vector3(90, 0, 0))
		for z: float in [0.09, 0.76]:
			S.osa(n, B.cyl(0.028, 0.02, 0.11, 14), Vector3(sx * (lev / 2.0 - 0.1), 0.055, z), K.puu(Color(0.18, 0.1, 0.06), 1))
	if tormays:
		S.este(n, Vector3(lev, 0.85, 0.86), Vector3(0, 0.425, 0.43))
	return n


## Matala sohvapöytä: puurunko, savulasikansi ja lehtihylly. Yläpinta 0,46.
static func sohvapoyta(koko := Vector2(1.1, 0.6), c := Color(0.28, 0.16, 0.09), tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Sohvapoyta"
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.055, 0.44, 0.055), Vector3(sx * (koko.x / 2.0 - 0.03), 0.22, sz * (koko.y / 2.0 - 0.03)), c)
		S.puu(n, Vector3(0.04, 0.07, koko.y - 0.1), Vector3(sx * (koko.x / 2.0 - 0.03), 0.4, 0), c)
		S.puu(n, Vector3(koko.x - 0.1, 0.07, 0.04), Vector3(0, 0.4, sx * (koko.y / 2.0 - 0.03)), c)
	S.puu(n, Vector3(koko.x - 0.09, 0.02, koko.y - 0.09), Vector3(0, 0.15, 0), c.lightened(0.05))
	S.laatikko(n, Vector3(koko.x + 0.02, 0.014, koko.y + 0.02), Vector3(0, 0.453, 0), K.lasi(Color(0.25, 0.2, 0.17), 0.62))
	if tormays:
		S.este(n, Vector3(koko.x, 0.46, koko.y), Vector3(0, 0.23, 0))
	return n
