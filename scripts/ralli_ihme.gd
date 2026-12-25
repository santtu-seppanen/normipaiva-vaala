extends RefCounted
## Ravintola Ihme ("Jaalangan Ihme", Kajaanintie 1184, Jaalanka; perustettu 1989–1990): rallin maali. Pohja OSM 178321884 ja
## MML:n maastotietokanta, ulkonäkö ravintolan oman sivun kesäkuvasta (ravintolaihme.fi, vain esikuvana): tummansinisenharmaa
## pystylauta ja valkoiset listat, kaksi harjakattoista siipeä (etusiiven pääty tielle, sen edessä lippa ja lasikuisti), harjakattoinen
## sisäänkäyntikatos, jonka päädyssä kirjaimet IHME, sininen ovi, iso lasikota piippuineen, penkit, pöydät, kukkalaatikot ja
## antenni katolla. Akselit: +X itään julkisivun suuntaan, +Z julkisivun puolelle (tielle), origo kartta.json "ihme".

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const SEINA := Color(0.17, 0.2, 0.26)
const RIMA := Color(0.23, 0.27, 0.34)
const LISTA := Color(0.92, 0.93, 0.92)
const KATTO := Color(0.12, 0.13, 0.15)
const OVI := Color(0.08, 0.28, 0.62)
const ITA := Vector2(0.886, 0.464)  # rakennuksen itäakseli kartan kehyksessä (x, z)


static func kanta() -> Basis:
	return Basis(Vector3(ITA.x, 0, ITA.y), Vector3.UP, Vector3(ITA.y, 0, -ITA.x)).orthonormalized()


static func rakenna(parent: Node3D, paikka: Vector2, maa: Callable) -> Node3D:
	var n := Node3D.new()
	n.name = "Ihme"
	parent.add_child(n)
	# Kanta on peilikuva (x × y osoittaa taakse), joten käännetään suunta: +Z = tielle, +X = tieltä katsottuna oikealle (länteen).
	n.basis = Basis(Vector3(-ITA.x, 0, -ITA.y), Vector3.UP, Vector3(ITA.y, 0, -ITA.x))
	var y := -INF
	for q: Vector2 in [Vector2(-20, 26), Vector2(1, 15), Vector2(-13, 14), Vector2(1, 3), Vector2(-4, 21)]:
		var g := n.basis * Vector3(q.x, 0, q.y)
		y = maxf(y, maa.call(paikka.x + g.x, paikka.y + g.z))
	n.position = Vector3(paikka.x, y + 0.12, paikka.y)
	var bt := B.Batch.new()
	# Siivet: [x0, x1, z0, z1, seinä, harja]: etusiipi (tieltä vasemmalla) ja takasiipi (oikealla kodan takana).
	_siipi(bt, -20.7, -13.4, 13.8, 25.9, 3.9, 6.9)
	_siipi(bt, -12.8, 1.4, 2.2, 14.7, 3.4, 6.6)
	# Yhdysosa: matala tasakatto ja ikkunat.
	bt.add(B.boxm(Vector3(6.4, 2.7, 4.6)), Transform3D(Basis(), Vector3(-10.3, 1.35, 17.0)), SEINA)
	bt.add(B.boxm(Vector3(6.8, 0.18, 5.0)), Transform3D(Basis(), Vector3(-10.3, 2.8, 17.0)), KATTO)
	# Sokkeli maahan asti.
	for s: Array in [[-17.05, 19.85, 7.5, 12.3], [-5.7, 8.45, 14.4, 12.7], [-10.3, 17.0, 6.6, 4.8]]:
		bt.add(B.boxm(Vector3(s[2], 1.6, s[3])), Transform3D(Basis(), Vector3(s[0], -0.7, s[1])), Color(0.5, 0.5, 0.5))
	# Pihalaatta.
	bt.add(B.boxm(Vector3(24.0, 0.5, 6.4)), Transform3D(Basis(), Vector3(-9.5, -0.24, 25.4)), Color(0.55, 0.53, 0.5))
	_katos(bt)
	_etulippa(bt)
	# Ikkunat: etusiiven pääty ylhäällä, takasiiven pääty, sivut.
	_ikkuna(bt, Vector3(-17.05, 4.75, 25.95), Vector3(0, 0, 1), 1.5, 1.2, 2)
	_ikkuna(bt, Vector3(-5.7, 4.6, 14.75), Vector3(0, 0, 1), 2.1, 1.1, 3)
	for z: float in [16.0, 19.0, 22.5]:
		_ikkuna(bt, Vector3(-20.75, 1.7, z), Vector3(-1, 0, 0), 1.3, 1.2, 2)
	for z: float in [5.0, 8.5, 12.0]:
		_ikkuna(bt, Vector3(1.45, 1.7, z), Vector3(1, 0, 0), 1.3, 1.2, 2)
	# Piiput ja antenni.
	bt.add(B.boxm(Vector3(0.75, 1.5, 0.75)), Transform3D(Basis(), Vector3(-15.8, 6.9, 15.6)), LISTA)
	bt.add(B.cyl(0.03, 0.03, 3.6, 6), Transform3D(Basis(), Vector3(-16.6, 8.0, 17.5)), Color(0.6, 0.6, 0.62))
	for k in 3:
		bt.add(B.boxm(Vector3(1.5 - k * 0.3, 0.03, 0.03)), Transform3D(Basis(), Vector3(-16.6, 8.7 + k * 0.42, 17.5)), Color(0.7, 0.7, 0.72))
	_kalusteet(bt)
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	n.add_child(mi)
	_kota(n)
	_lasit(n)
	# Kirjaimet katoksen päädyssä.
	var k := Kyltit.irtokirjaimet(n, "IHME", Color(0.96, 0.96, 0.94), 0.36, {"fontti": "lihava", "kisko": false})
	k.position = Vector3(-10.5, 3.42, 22.5)
	var sp := OmniLight3D.new()
	sp.position = Vector3(-10.5, 2.4, 20.6)
	sp.omni_range = 6.0
	sp.light_energy = 0.8
	sp.light_color = Color(1.0, 0.85, 0.6)
	n.add_child(sp)
	return n


## Harjakattoinen siipi: harja Z-suunnassa, pystylaudoitus rimoina, valkoiset nurkka- ja päätylistat.
static func _siipi(bt: B.Batch, x0: float, x1: float, z0: float, z1: float, seina: float, harja: float) -> void:
	var cx := (x0 + x1) / 2.0
	var cz := (z0 + z1) / 2.0
	var w := x1 - x0
	var d := z1 - z0
	bt.add(B.boxm(Vector3(w, seina, d)), Transform3D(Basis(), Vector3(cx, seina / 2.0, cz)), SEINA)
	var pr := PrismMesh.new()
	pr.size = Vector3(w, harja - seina, d)
	bt.add(pr, Transform3D(Basis(), Vector3(cx, (seina + harja) / 2.0, cz)), SEINA)
	for z: float in [z0 - 0.02, z1 + 0.02]:  # rimat päädyissä
		var k := x0 + 0.3
		while k < x1 - 0.1:
			var hh := seina + (harja - seina) * (1.0 - absf(k - cx) / (w / 2.0)) - 0.05
			bt.add(B.boxm(Vector3(0.05, hh, 0.04)), Transform3D(Basis(), Vector3(k, hh / 2.0, z)), RIMA)
			k += 0.3
	for x: float in [x0 - 0.02, x1 + 0.02]:
		var k := z0 + 0.3
		while k < z1 - 0.1:
			bt.add(B.boxm(Vector3(0.04, seina, 0.05)), Transform3D(Basis(), Vector3(x, seina / 2.0, k)), RIMA)
			k += 0.3
		for z: float in [z0, z1]:
			bt.add(B.boxm(Vector3(0.16, seina, 0.16)), Transform3D(Basis(), Vector3(x, seina / 2.0, z)), LISTA)
	# Lappeet, räystäät 0,7 m yli, päätylaudat valkoiset.
	var a := atan2(harja - seina, w / 2.0)
	var pit := w / 2.0 / cos(a) + 0.75
	for sx: float in [-1.0, 1.0]:
		var bs := Basis(Vector3(0, 0, 1), -sx * a)
		var c := Vector3(cx + sx * cos(a) * pit / 2.0, harja + 0.09 - sin(a) * pit / 2.0, cz)
		bt.add(B.boxm(Vector3(pit, 0.12, d + 1.5)), Transform3D(bs, c), KATTO)
		for z: float in [z0 - 0.77, z1 + 0.77]:
			bt.add(B.boxm(Vector3(pit, 0.22, 0.05)), Transform3D(bs, Vector3(c.x, c.y - 0.06, z)), LISTA)
		var r := Vector3(cx + sx * cos(a) * pit, harja + 0.02 - sin(a) * pit, cz)
		bt.add(B.boxm(Vector3(0.05, 0.18, d + 1.5)), Transform3D(Basis(), r), LISTA)
		var sauma := z0 - 0.4
		while sauma < z1 + 0.6:  # peltikaton saumat
			bt.add(B.boxm(Vector3(pit, 0.04, 0.03)), Transform3D(bs, Vector3(c.x - sx * -0.0, c.y + 0.08, sauma)), Color(0.18, 0.19, 0.21))
			sauma += 0.6


## Sisäänkäynnin harjakatos: neljä valkoista tolppaa, sininen lasiovi ja karmi.
static func _katos(bt: B.Batch) -> void:
	var cx := -10.5
	for x: float in [-12.0, -9.0]:
		for z: float in [19.4, 22.2]:
			bt.add(B.boxm(Vector3(0.14, 2.7, 0.14)), Transform3D(Basis(), Vector3(x, 1.35, z)), LISTA)
	var a := atan2(1.25, 2.0)
	for sx: float in [-1.0, 1.0]:
		var bs := Basis(Vector3(0, 0, 1), -sx * a)
		var pit := 2.0 / cos(a) + 0.25
		var c := Vector3(cx + sx * cos(a) * pit / 2.0, 4.12 - sin(a) * pit / 2.0, 20.8)
		bt.add(B.boxm(Vector3(pit, 0.1, 3.9)), Transform3D(bs, c), KATTO)
		bt.add(B.boxm(Vector3(pit, 0.2, 0.05)), Transform3D(bs, Vector3(c.x, c.y - 0.05, 22.77)), LISTA)
	var pr := PrismMesh.new()
	pr.size = Vector3(3.7, 1.2, 0.08)
	bt.add(pr, Transform3D(Basis(), Vector3(cx, 3.35, 22.36)), SEINA)
	bt.add(B.boxm(Vector3(3.3, 0.14, 0.1)), Transform3D(Basis(), Vector3(cx, 2.75, 22.36)), LISTA)
	# Ovi: sininen kehys, valkoinen karmi.
	bt.add(B.boxm(Vector3(2.3, 2.35, 0.08)), Transform3D(Basis(), Vector3(cx, 1.17, 19.34)), LISTA)
	for sx: float in [-0.52, 0.52]:
		bt.add(B.boxm(Vector3(0.95, 2.1, 0.08)), Transform3D(Basis(), Vector3(cx + sx, 1.07, 19.39)), OVI)
		bt.add(B.boxm(Vector3(0.62, 1.55, 0.03)), Transform3D(Basis(), Vector3(cx + sx, 1.25, 19.44)), Color(0.12, 0.17, 0.2))


## Etusiiven päädyn pulpettilippa ja sen tolpat.
static func _etulippa(bt: B.Batch) -> void:
	var bs := Basis(Vector3(1, 0, 0), deg_to_rad(17.0))
	bt.add(B.boxm(Vector3(7.2, 0.1, 3.0)), Transform3D(bs, Vector3(-18.0, 3.05, 27.2)), KATTO)
	bt.add(B.boxm(Vector3(7.2, 0.16, 0.05)), Transform3D(Basis(), Vector3(-18.0, 2.58, 28.62)), LISTA)
	for x: float in [-21.3, -18.0, -14.6]:
		bt.add(B.boxm(Vector3(0.12, 2.55, 0.12)), Transform3D(Basis(), Vector3(x, 1.27, 28.4)), LISTA)


static func _ikkuna(bt: B.Batch, p: Vector3, ulos: Vector3, w: float, h: float, ruutuja: int) -> void:
	var bs := Basis(Vector3.UP, atan2(ulos.x, ulos.z))
	bt.add(B.boxm(Vector3(w + 0.24, h + 0.24, 0.06)), Transform3D(bs, p), LISTA)
	for i in ruutuja:
		var lw := (w - 0.08 * (ruutuja - 1)) / ruutuja
		var x := -w / 2.0 + lw / 2.0 + i * (lw + 0.08)
		bt.add(B.boxm(Vector3(lw, h, 0.03)), Transform3D(bs, p + bs * Vector3(x, 0, 0.03)), Color(0.2, 0.28, 0.34))


static func _kalusteet(bt: B.Batch) -> void:
	var puu := Color(0.55, 0.4, 0.26)
	for x: float in [-18.6, -6.4]:  # penkit
		for k in 3:
			bt.add(B.boxm(Vector3(1.9, 0.04, 0.12)), Transform3D(Basis(), Vector3(x, 0.45, 26.6 + k * 0.14)), puu)
			bt.add(B.boxm(Vector3(1.9, 0.12, 0.04)), Transform3D(Basis(), Vector3(x, 0.62 + k * 0.17, 26.5 - k * 0.03)), puu)
		for sx: float in [-0.8, 0.8]:
			bt.add(B.boxm(Vector3(0.08, 0.9, 0.5)), Transform3D(Basis(), Vector3(x + sx, 0.45, 26.7)), puu.darkened(0.2))
	# Pöytä penkkeineen.
	bt.add(B.boxm(Vector3(1.7, 0.06, 0.8)), Transform3D(Basis(), Vector3(-2.6, 0.75, 27.0)), puu.darkened(0.15))
	for sz: float in [-0.75, 0.75]:
		bt.add(B.boxm(Vector3(1.7, 0.05, 0.28)), Transform3D(Basis(), Vector3(-2.6, 0.45, 27.0 + sz)), puu.darkened(0.15))
	for sx: float in [-0.6, 0.6]:
		bt.add(B.boxm(Vector3(0.1, 0.75, 1.5)), Transform3D(Basis(), Vector3(-2.6 + sx, 0.37, 27.0)), puu.darkened(0.3))
	# Siniset kukkalaatikot.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for q: Vector2 in [Vector2(-16.2, 28.0), Vector2(-13.0, 26.3), Vector2(-8.4, 22.9), Vector2(-12.4, 23.0)]:
		bt.add(B.boxm(Vector3(1.2, 0.4, 0.4)), Transform3D(Basis(), Vector3(q.x, 0.2, q.y)), OVI)
		for k in 14:
			bt.add(B.sphere(0.06, 6), Transform3D(Basis(), Vector3(q.x + rng.randf_range(-0.55, 0.55), rng.randf_range(0.42, 0.58), q.y + rng.randf_range(-0.16, 0.16))),
				[Color(0.85, 0.15, 0.25), Color(0.95, 0.9, 0.9), Color(0.25, 0.5, 0.2), Color(0.9, 0.3, 0.55)][k % 4])


static func _lasi() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.62, 0.72, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.4
	m.roughness = 0.08
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Lasikuisti etusiiven päädyssä ja lasiseinä kodan ja oven välissä.
static func _lasit(n: Node3D) -> void:
	var m := _lasi()
	for s: Array in [[Vector3(-17.0, 1.25, 27.2), Vector3(4.4, 2.3, 0.04)], [Vector3(-14.8, 1.25, 26.6), Vector3(0.04, 2.3, 1.2)], [Vector3(-8.2, 1.3, 19.4), Vector3(1.8, 2.2, 0.04)]]:
		var mi := B.mesh(n, B.boxm(s[1]), s[0], Color.WHITE)
		mi.material_override = m
	for k in 6:
		B.mesh(n, B.boxm(Vector3(0.07, 2.4, 0.09)), Vector3(-19.2 + k * 0.88, 1.2, 27.2), LISTA)


## Lasikota: kahdeksankulmainen lautajalka, ikkunavyö, lasinen kartio valkoisin puolin, kaulus ja korkea piippu.
static func _kota(n: Node3D) -> void:
	var c := Vector3(-4.3, 0, 17.6)
	const R := 4.0
	var bt := B.Batch.new()
	var lasi := SurfaceTool.new()
	lasi.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kehalla := func(i: int, r: float, y: float) -> Vector3:
		var a := TAU * (i + 0.5) / 12.0
		return c + Vector3(cos(a) * r, y, sin(a) * r)
	var tanko := func(p: Vector3, q: Vector3, w: float) -> void:
		var d := q - p
		var bs := Basis(Quaternion(Vector3.UP, d.normalized()))
		bt.add(B.boxm(Vector3(w, d.length(), w)), Transform3D(bs, (p + q) / 2.0), LISTA)
	for i in 12:
		var a0: Vector3 = kehalla.call(i, R, 0.0)
		var a1: Vector3 = kehalla.call(i + 1, R, 0.0)
		var keski := (a0 + a1) / 2.0
		var ulos := (keski - c).normalized()
		var bs := Basis(Vector3.UP, atan2(ulos.x, ulos.z))
		var lev := a0.distance_to(a1)
		bt.add(B.boxm(Vector3(lev, 1.7, 0.1)), Transform3D(bs, keski + Vector3(0, 0.05, 0)), SEINA)
		bt.add(B.boxm(Vector3(lev + 0.06, 0.1, 0.2)), Transform3D(bs, keski + Vector3(0, 0.93, 0)), LISTA)
		bt.add(B.boxm(Vector3(lev + 0.1, 0.16, 0.24)), Transform3D(bs, keski + Vector3(0, 2.6, 0)), LISTA)
		tanko.call(kehalla.call(i, R, 0.9), kehalla.call(i, R, 2.6), 0.1)
		tanko.call(kehalla.call(i, R + 0.1, 2.65), kehalla.call(i, 0.95, 6.7), 0.09)
		tanko.call(kehalla.call(i, 2.55, 4.65), kehalla.call(i + 1, 2.55, 4.65), 0.06)
		for q: Array in [[R, 0.95, R, 2.55], [R + 0.1, 2.65, 0.95, 6.7]]:
			var v := [kehalla.call(i, q[0], q[1]), kehalla.call(i + 1, q[0], q[1]), kehalla.call(i + 1, q[2], q[3]), kehalla.call(i, q[2], q[3])]
			for t: int in [0, 1, 2, 0, 2, 3]:
				lasi.set_normal((ulos + Vector3(0, 0.6 if q[1] > 2.0 else 0.0, 0)).normalized())
				lasi.add_vertex(v[t])
	bt.add(B.cyl(1.0, 1.05, 0.55, 12), Transform3D(Basis(), c + Vector3(0, 6.95, 0)), LISTA)
	bt.add(B.cyl(0.24, 0.24, 2.6, 12), Transform3D(Basis(), c + Vector3(0, 8.4, 0)), Color(0.8, 0.81, 0.82))
	bt.add(B.cyl(0.33, 0.33, 0.25, 12), Transform3D(Basis(), c + Vector3(0, 9.8, 0)), Color(0.12, 0.12, 0.13))
	bt.add(B.cyl(R - 0.1, R - 0.1, 0.1, 12), Transform3D(Basis(), c + Vector3(0, 0.05, 0)), Color(0.4, 0.33, 0.26))
	for k in 5:  # pöydät kodan sisällä
		var a := TAU * k / 5.0
		bt.add(B.cyl(0.45, 0.45, 0.05, 12), Transform3D(Basis(), c + Vector3(cos(a) * 2.4, 0.75, sin(a) * 2.4)), Color(0.6, 0.42, 0.25))
	bt.add(B.cyl(0.8, 0.8, 0.5, 12), Transform3D(Basis(), c + Vector3(0, 0.3, 0)), Color(0.45, 0.43, 0.42))
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	n.add_child(mi)
	var gi := MeshInstance3D.new()
	gi.mesh = lasi.commit()
	gi.material_override = _lasi()
	n.add_child(gi)
