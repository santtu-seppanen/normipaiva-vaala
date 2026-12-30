extends RefCounted
## Kaisuan pirtti talkooruoan kohtaukseen (cutscene.gd talkooruoka, V-636) ja EU-lomakkeen peliin (eu_lomake_game.gd): lautalattia,
## helmipaneeli ja tapetti, ikkunat pihalle, muurattu hella huuvineen ja leivinuuneineen, pitkä pöytä vahakankaineen ja tuolit. Lähdettä
## Kaisuan omasta pirtistä ei ole: tavallinen pohjoispohjalainen tupakeittiö (esikuvat docs/tekijanoikeudet.md: Lamminahon talo Vaalassa
## 1990 ja Jussilan tupa 1987).
## Kehys: pöytä origossa pitkä sivu x:n suuntaan, takaseinä -Z, kamera +Z-puolella huoneen sisällä.

const B := preload("res://scripts/build.gd")
const Paalut := preload("res://scripts/merkkipaalut.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")

const HALF := Vector2(3.4, 3.7)
const H := 2.55
const POYTA := Vector2(2.1, 0.9)
const HELLA := Vector3(2.62, 0, -2.25)  # hellan keskikohta takaseinällä, luukut +Z


## sivuilla = tuolit pöydän pitkillä sivuilla (lomakkeen täyttö) eikä päissä. Palauttaa {"root", "pinta_y" (pöydän pinta), "vasen", "oikea"
## (päätytuolien istuinpisteet), "taka", "etu" (pitkien sivujen istuinpisteet), "kello" (seinäkellon solmu), "ikkunat"}.
static func rakenna(parent: Node3D, pos: Vector3, kello: float, sivuilla := false) -> Dictionary:
	var g := Node3D.new()
	g.name = "Pirtti"
	parent.add_child(g)
	g.position = pos
	# Pöytä on huoneen takaosassa: huoneen keskikohta siirtyy kameraan päin.
	var huone := Node3D.new()
	huone.position = Vector3(0, 0, 1.45)
	g.add_child(huone)
	var ik := [[1.35, 2.55, 0.85, 2.05], [3.95, 5.15, 0.85, 2.05]]
	S.huone(huone, HALF, H, K.lattia(6, Color(0.66, 0.47, 0.28), Color(0.56, 0.38, 0.21), 0.16),
		K.tapetti(Color(0.9, 0.86, 0.74), Color(0.72, 0.6, 0.42), Color(0.5, 0.56, 0.4), 1, 0.24, 0.1, 0.9, Color(0.62, 0.68, 0.58)),
		{"taka": ik}, Color(0.42, 0.3, 0.18), H)
	S.laatikko(huone, Vector3(HALF.x * 2.0 + 0.3, 0.1, HALF.y * 2.0 + 0.3), Vector3(0, H + 0.05, 0), K.emali(Color(0.9, 0.88, 0.82)))
	var ikkunat := []
	for u: Array in ik:
		var w: Array = S.seinalla(HALF, "taka", (u[0] + u[1]) / 2.0, u[2])
		ikkunat.append(S.aseta(huone, S.ikkuna(1.2, 1.2, 2, 1), w[0], w[1]))
		S.aseta(huone, S.verhot(1.2, 1.2, K.kangas(Color(0.94, 0.92, 0.86), 1, Color(0.75, 0.25, 0.2), Color(0.9, 0.86, 0.78), 0.05)), w[0], w[1])
	S.paivita_taivas(ikkunat, kello)
	var kw: Array = S.seinalla(HALF, "taka", 3.25, 1.85)
	var seinakello := S.aseta(huone, S.kello(0.15, kello), kw[0], kw[1])
	S.aseta(g, _hella(), HELLA)
	S.aseta(g, _puulaatikko(), Vector3(HELLA.x - 0.98, 0, HELLA.z + 0.36), Vector3(1, 0, 0))
	_seinalla(huone, ik)
	var pv := Color(0.55, 0.38, 0.22)
	S.aseta(huone, S.laatikosto(0.95, 0.9, 0.45, 2, 3, Color(0.6, 0.44, 0.27), true, false), Vector3(-HALF.x + 0.55, 0, -HALF.y), Vector3(0, 0, 1))
	var matto := K.rasymatto(Vector2(3.4, 0.8))
	matto.position = Vector3(0, 0.002, 1.35)
	g.add_child(matto)
	var poyta := K.poyta(POYTA, 1, pv, false)
	g.add_child(poyta)
	var x := POYTA.x / 2.0 + 0.2
	var z := POYTA.y / 2.0 + 0.22
	if sivuilla:
		S.aseta(g, K.tuoli(pv, false), Vector3(SIVU_X, 0, -z - TAKA_VARA), Vector3(0, 0, 1))
		S.aseta(g, K.tuoli(pv, false), Vector3(0, 0, z + 0.08), Vector3(0, 0, -1))
		S.aseta(g, K.tuoli(pv, false), Vector3(-x - 0.1, 0, 0.05), Vector3(1, 0, 0.1))
	else:
		S.aseta(g, K.tuoli(pv, false), Vector3(-x, 0, 0), Vector3(1, 0, 0))
		S.aseta(g, K.tuoli(pv, false), Vector3(x, 0, 0), Vector3(-1, 0, 0))
		for tx: float in [-0.5, 0.45]:  # tyhjät tuolit kameran puolella pöydän alle työnnettyinä jäisivät eteen: seinän vieressä
			S.aseta(g, K.tuoli(pv, false), Vector3(tx - 0.05, 0, -HALF.y + 1.45 + 0.3), Vector3(0, 0, 1))
	# Riippuva lamppu pöydän yllä: valo on alempana kuin varjostin, ettei katto varjosta pöytää.
	B.tube(g, Vector3(0, 1.98, 0), Vector3(0, H, 0), 0.006, Color(0.1, 0.1, 0.1))
	B.mesh(g, B.cyl(0.05, 0.2, 0.16, 24), Vector3(0, 1.93, 0), Color(0.85, 0.45, 0.16))
	B.mesh(g, B.sphere(0.05, 12), Vector3(0, 1.84, 0), Color.WHITE).material_override = K.hehku(Color(1.0, 0.86, 0.6), 2.0)
	# Lomake täytetään päivällä: lamppu on himmeämpi, jotta valkoinen paperi ei pala puhki.
	S.valo(g, Vector3(0, 1.78, 0.05), Color(1.0, 0.84, 0.6) if not sivuilla else Color(1.0, 0.92, 0.80), 1.6 if not sivuilla else 0.55, 5.5, true)
	S.valo(g, Vector3(0.6, 2.2 if not sivuilla else 1.9, 2.4), Color(1.0, 0.9, 0.74), 0.8 if not sivuilla else 0.45, 6.0)
	return {"root": g, "pinta_y": poyta.get_meta("pinta_y"), "vasen": Vector3(-x, K.TU_ISTUIN, 0.0), "oikea": Vector3(x, K.TU_ISTUIN, 0.0),
		"taka": Vector3(SIVU_X, K.TU_ISTUIN, -z - TAKA_VARA), "etu": Vector3(0, K.TU_ISTUIN, z + 0.08), "kello": seinakello, "ikkunat": ikkunat}


const TAKA_VARA := 0.10  # isännän vatsa mahtuu pöydän reunan taakse
const SIVU_X := 0.14  # isännän tuoli hieman oikealla: pelaaja näkee kasvot lomakkeen yli ja seinäkellon vieressä


## Seinän ja ikkunalautojen tavarat: kalenteri kellon alla, pelargoniat, radio laatikoston päällä, paalunippu nurkassa ja keinutuoli.
static func _seinalla(huone: Node3D, ik: Array) -> void:
	var kw: Array = S.seinalla(HALF, "taka", 3.25, 1.40)
	var kalenteri := S.aseta(huone, (load("res://scripts/mokkikoti.gd") as GDScript).kalenteri(), kw[0], kw[1])
	S.teksti(kalenteri, "HEINÄKUU 1995", Vector3(0, 0.0085, 0.0088), 3, Color(0.97, 0.95, 0.9), "lihava").pixel_size *= 0.55
	for u: Array in ik:
		for s: float in [0.27, 0.76] if u[0] < 2.0 else [0.30]:  # kukin omassa kehyksessään: lehdet väistävät lasia z = 0
			var m := Muoto.new()
			(load("res://scripts/tiskipoyta.gd") as GDScript)._pelargonia(m, Vector3(0, 0.0005, 0.062))
			m.solmu(huone, "Pelargonia").position = Vector3(-HALF.x + lerpf(u[0], u[1], s), u[2], -HALF.y)
	S.aseta(huone, (load("res://scripts/mokkikoti.gd") as GDScript).kasettiradio(), Vector3(-HALF.x + 0.52, 0.9, -HALF.y + 0.2), Vector3(0.1, 0, 1))
	# EU-mittauksen merkkipaaluja nurkassa seinää vasten (merkkipaalut.gd: samat kuin pellolla)
	var paalut := Node3D.new()
	paalut.name = "Paalut"
	huone.add_child(paalut)
	for i in 5:
		var a := Vector3(-HALF.x + 1.13 + i * 0.05, 0.0, -HALF.y + 0.34 - 0.02 * (i % 2))
		var b := Vector3(a.x + 0.05 - 0.02 * i, 1.14, -HALF.y + 0.035)
		var pn := Paalut.paalu(false, false, i)
		var ylos := (b - a).normalized()
		pn.transform = Transform3D(Basis(Vector3.RIGHT.slide(ylos).normalized(), ylos, Vector3.RIGHT.slide(ylos).normalized().cross(ylos)), a)
		paalut.add_child(pn)
	S.aseta(huone, (load("res://scripts/teatterilava.gd") as GDScript)._keinutuoli(), Vector3(-HALF.x + 0.8, 0, -0.9), Vector3(1, 0, 0.45))


static func _suorakaide(x0: float, x1: float, z0: float, z1: float, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(x0, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0)])


## Muurattu ja kalkittu hella (leveys 1,4 m, syvyys 1,0 m; takaseinä z = 0, luukut +Z): valurautalevy renkaineen, noki huuvan alla,
## leivinuunin luukku oikealla, huuva kattoon, messinkitanko ja pyyhe, nokipannu ja emalikattila.
static func _hella() -> Node3D:
	var n := Node3D.new()
	n.name = "Hella"
	var kalkki := B.mat(Color(0.93, 0.91, 0.85))
	var nurkka := B.mat(Color(0.80, 0.77, 0.70))
	var noki := B.mat(Color(0.15, 0.135, 0.125))
	var rauta := K.rosteri(Color(0.13, 0.13, 0.14))
	var emali := K.emali(Color(0.93, 0.89, 0.76))
	var mes := K.rosteri(Color(0.80, 0.63, 0.30))
	S.laatikko(n, Vector3(1.40, 0.70, 1.0), Vector3(0, 0.43, 0.5), kalkki)
	S.laatikko(n, Vector3(1.34, 0.08, 0.97), Vector3(0, 0.04, 0.485), B.mat(Color(0.32, 0.30, 0.28)))
	S.laatikko(n, Vector3(0.42, 0.74, 1.0), Vector3(0.49, 1.15, 0.5), kalkki)  # leivinuuni
	S.laatikko(n, Vector3(0.13, 0.74, 0.46), Vector3(-0.635, 1.15, 0.23), kalkki)
	S.laatikko(n, Vector3(0.85, 0.74, 0.42), Vector3(-0.145, 1.15, 0.21), noki)
	S.laatikko(n, Vector3(0.006, 0.735, 0.90), Vector3(0.278, 1.149, 0.53), noki)
	S.laatikko(n, Vector3(0.006, 0.735, 0.02), Vector3(-0.569, 1.149, 0.45), noki)
	S.laatikko(n, Vector3(0.90, 0.004, 0.66), Vector3(-0.125, 1.519, 0.71), noki)
	S.laatikko(n, Vector3(1.48, 0.09, 1.08), Vector3(0, 1.565, 0.54), nurkka)
	S.laatikko(n, Vector3(1.43, 0.03, 1.03), Vector3(0, 1.625, 0.515), kalkki)
	var m := Muoto.new()
	m.loft([_suorakaide(-0.69, 0.69, 0.0, 0.98, 1.64), _suorakaide(-0.60, 0.60, 0.0, 0.84, 1.86), _suorakaide(-0.44, 0.44, 0.0, 0.62, 2.30), _suorakaide(-0.42, 0.42, 0.0, 0.60, H)], kalkki, false)
	# Hellan levy, renkaat ja reunus
	m.tanko(Vector3(-0.64, 0.790, 1.045), Vector3(0.24, 0.790, 1.045), 0.010, mes, -1.0, 12)
	for x: float in [-0.62, -0.20, 0.22]:
		m.tanko(Vector3(x, 0.780, 0.99), Vector3(x, 0.790, 1.045), 0.007, mes)
	for r: Array in [[-0.40, 0.70, 0.118], [0.02, 0.70, 0.095]]:
		for q: float in [1.0, 0.72, 0.42]:
			m.tanko(Vector3(r[0], 0.7995, r[1]), Vector3(r[0], 0.8015 + 0.0012 * (1.0 - q), r[1]), r[2] * q, rauta if q != 0.72 else noki, -1.0, 28)
	# Emalikattila kansineen: kaksi korvaa ja nuppi
	var pata := K.emali(Color(0.66, 0.12, 0.10))
	var o := Vector3(0.02, 0.803, 0.70)
	m.sorvi(o, Vector3.UP, [Vector2(0, 0), Vector2(0.098, 0.0), Vector2(0.108, 0.008), Vector2(0.112, 0.120), Vector2(0.116, 0.123), Vector2(0.116, 0.127), Vector2(0.108, 0.128)], pata, 32)
	m.sorvi(o, Vector3.UP, [Vector2(0.117, 0.127), Vector2(0.113, 0.134), Vector2(0.060, 0.150), Vector2(0.012, 0.154), Vector2(0.008, 0.162), Vector2(0.016, 0.170), Vector2(0.014, 0.178), Vector2(0, 0.180)], pata, 32)
	for s: float in [-1.0, 1.0]:
		m.putki([o + Vector3(s * 0.110, 0.100, -0.03), o + Vector3(s * 0.142, 0.104, -0.022), o + Vector3(s * 0.142, 0.104, 0.022), o + Vector3(s * 0.110, 0.100, 0.03)], 0.005, K.emali(Color(0.10, 0.10, 0.11)), 8, 4)
	# Luukut: tulipesä emaloituna, tuhkaluukku, paistinuuni ja leivinuunin holvattu rautaluukku
	var z := 1.0
	for l: Array in [[-0.40, 0.585, 0.29, 0.235, emali], [-0.40, 0.385, 0.29, 0.10, rauta], [0.015, 0.555, 0.37, 0.30, rauta]]:
		var w: float = l[2]
		var h: float = l[3]
		S.laatikko(n, Vector3(w + 0.045, h + 0.045, 0.014), Vector3(l[0], l[1], z + 0.007), rauta)
		S.osa(n, S.pehmuste(Vector3(w, h, 0.022), 0.008), Vector3(l[0], l[1], z + 0.022), l[4])
	for i in 5:  # vetoreiät: tuli hehkuu
		S.laatikko(n, Vector3(0.022, 0.006, 0.003), Vector3(-0.46 + i * 0.030, 0.385, z + 0.0335), K.hehku(Color(1.0, 0.42, 0.10), 1.6))
	for r: Array in [[0.113, 0.086], [0.103, 0.076]]:  # emaliluukun kaksinkertainen reunaviiva
		m.putki([Vector3(-0.40 - r[0], 0.585 - r[1], z + 0.033), Vector3(-0.40 + r[0], 0.585 - r[1], z + 0.033), Vector3(-0.40 + r[0], 0.585 + r[1], z + 0.033), Vector3(-0.40 - r[0], 0.585 + r[1], z + 0.033), Vector3(-0.40 - r[0], 0.585 - r[1], z + 0.033)], 0.0014, B.mat(Color(0.30, 0.42, 0.30)), 6, 1)
	m.tanko(Vector3(-0.275, 0.585, z + 0.030), Vector3(-0.275, 0.585, z + 0.060), 0.011, mes, 0.014, 12)
	m.tanko(Vector3(0.150, 0.60, z + 0.030), Vector3(0.150, 0.60, z + 0.060), 0.011, mes, 0.014, 12)
	m.tanko(Vector3(-0.10, 0.665, z + 0.045), Vector3(0.09, 0.665, z + 0.045), 0.006, mes)
	m.tanko(Vector3(0.015, 0.560, z + 0.030), Vector3(0.015, 0.560, z + 0.037), 0.040, emali, -1.0, 24)  # lämpömittari
	m.tanko(Vector3(0.015, 0.560, z + 0.037), Vector3(0.030, 0.582, z + 0.038), 0.002, rauta)
	var holvi := func(r: float, h: float, zz: float) -> PackedVector3Array:
		var a := PackedVector3Array([Vector3(0.49 - r, 0.94, zz), Vector3(0.49 + r, 0.94, zz)])
		for i in 13:
			var k := PI * i / 12.0
			a.append(Vector3(0.49 + cos(k) * r, 0.94 + h + sin(k) * r * 0.55, zz))
		return a
	m.loft([holvi.call(0.165, 0.17, z), holvi.call(0.165, 0.17, z + 0.016)], rauta)
	m.loft([holvi.call(0.145, 0.165, z + 0.010), holvi.call(0.143, 0.165, z + 0.026)], K.rosteri(Color(0.20, 0.19, 0.19)))
	m.tanko(Vector3(0.40, 1.05, z + 0.026), Vector3(0.40, 1.05, z + 0.058), 0.010, mes, 0.013, 12)
	# Peltien narut huuvan kyljessä
	for i in 2:
		var x := -0.52 + i * 0.055
		m.tanko(Vector3(x, 1.52, 1.085), Vector3(x, 1.24 + 0.05 * i, 1.085), 0.002, B.mat(Color(0.82, 0.76, 0.60)), -1.0, 6)
		m.tanko(Vector3(x, 1.24 + 0.05 * i, 1.085), Vector3(x, 1.20 + 0.05 * i, 1.085), 0.006, mes, 0.010, 10)
	m.solmu(n, "Hellan osat")
	var levy := S.osa(n, S.pehmuste(Vector3(0.90, 0.020, 0.60), 0.008), Vector3(-0.185, 0.790, 0.71), rauta)
	levy.name = "Hellan levy"
	# Pyyhe tangolla
	var kangas := K.kangas(Color(0.93, 0.92, 0.88), 1, Color(0.70, 0.16, 0.13), Color(0.20, 0.32, 0.55), 0.06)
	S.laatikko(n, Vector3(0.20, 0.26, 0.004), Vector3(0.135, 0.672, 1.058), kangas)
	S.laatikko(n, Vector3(0.20, 0.17, 0.004), Vector3(0.135, 0.717, 1.032), kangas)
	S.laatikko(n, Vector3(0.20, 0.004, 0.028), Vector3(0.135, 0.8015, 1.045), kangas)
	var pannu: Node3D = (load("res://scripts/porukan_varusteet.gd") as GDScript).pannu()
	pannu.position = Vector3(-0.40, 0.803, 0.70)
	pannu.rotation.y = -2.2
	n.add_child(pannu)
	var tuli := S.valo(n, Vector3(-0.40, 0.42, 1.30), Color(1.0, 0.5, 0.2), 0.35, 1.6)
	tuli.light_specular = 0.0
	return n


## Puulaatikko koivuhaloilla (0,5 x 0,36 x 0,36 m), etu +Z.
static func _puulaatikko() -> Node3D:
	var n := Node3D.new()
	n.name = "Puulaatikko"
	var c := Color(0.55, 0.36, 0.20)
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.52, 0.34, 0.018), Vector3(0, 0.18, s * 0.18), c)
		S.puu(n, Vector3(0.018, 0.34, 0.342), Vector3(s * 0.251, 0.18, 0), c.darkened(0.1))
	S.puu(n, Vector3(0.48, 0.02, 0.34), Vector3(0, 0.02, 0), c.darkened(0.2))
	var m := Muoto.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var tuohi := B.mat(Color(0.86, 0.83, 0.77))
	var halki := B.mat(Color(0.83, 0.68, 0.46))
	for r in 5:
		for i in 4 - r / 3:
			var o := Vector3(rng.randf_range(-0.012, 0.012), 0.075 + r * 0.076, -0.118 + (i + 0.5 * (r % 2)) * 0.073)
			if absf(o.z) > 0.135:
				continue
			var piiri: Array = []
			var kulma := rng.randf() * TAU
			for q in 3:
				var a := kulma + q * TAU / 3.0
				piiri.append(Vector2(cos(a), sin(a)) * 0.040)
			var a0 := PackedVector3Array()
			var a1 := PackedVector3Array()
			for q: Vector2 in piiri:
				a0.append(o + Vector3(-0.21, q.y, q.x))
				a1.append(o + Vector3(0.21, q.y, q.x))
			m.loft([a0, a1], halki if rng.randf() < 0.62 else tuohi)
	m.solmu(n, "Halot")
	return n

