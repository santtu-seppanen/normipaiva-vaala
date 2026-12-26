extends RefCounted
## Savusaunan lautaovi ja räppänä (mokki.gd _build_savusauna) sekä niiden korjauspelit (ovi_game.gd, rappana_game.gd).
## Kehys molemmissa: +Z = ulos seinästä, +X = ulkona seisovan, seinään päin katsovan oikea, y = 0 kerrottu funktiossa.
## Esikuva saranoille: musta koukkusarana 400 mm (lehti 35 x 5 mm, tappi 12 mm) ja 8 mm:n kansiruuvit, ks. docs/minipelien-grafiikka.md.

const B := preload("res://scripts/build.gd")

# --- Ovi: origo saranatapin akselilla saunan lattian tasossa, ovilevy lähtee -X-suuntaan -------------------------------------
const PIELI := 0.045  # pihtipielen paksuus oviaukossa
const PIELI_Z := -0.01  # pielen ja poikkipienojen ulkopinta
const LEVY := Vector2(0.686, 1.53)  # ovilevyn leveys ja korkeus
const LEVY_X := -0.012  # saranapuolen reuna
const ALAREUNA := 0.175  # levyn alareuna (terassin kansi 0,155)
const KANSI := 0.155
const LAUTA_T := 0.032
const PIENA_T := 0.028
const SARANA_Y := [0.42, 1.42]  # ala- ja yläsaranan keskikohta (samalla poikkipienat)
const VINO := 0.026  # rad: korjaamaton ovi roikkuu alasaranan varassa, vapaa alanurkka melkein kannessa
const RAOLLAAN := 0.35  # rad: vino ovi ei mahdu kiinni, vaan jää raolleen
const RUUVI_X := 0.028  # kansiruuvit pielen ulkopinnassa
const RUUVI_Y := [0.043, 0.0, -0.043]  # saranan keskikohdasta
const VEDIN := Vector3(-0.625, 1.12, 0.012)  # vetimen tapin keskikohta
const PASSI := Vector3(-0.42, 0.47, -0.022)  # vatupassi alapienan päällä

# --- Räppänä: origo aukon keskellä hirsien uloimmassa pinnassa -----------------------------------------------------------------
const AUKKO := Vector2(0.6, 0.34)  # hirsiin sahattu aukko
const LUUKKU := Vector2(0.6, 0.35)
const LUUKUN_TAPPI := Vector3(0, 0.19, 0.027)  # saranoiden akseli luukun yläreunassa
const LUUKKU_T := 0.025
const LUUKKU_AUKI := 1.3  # rad, tukikepin varassa
const NAPPULA := Vector3(0, -0.19, 0.041)  # puinen kääntösalpa
const RAPPANAN_VEDIN := Vector3(0.06, -0.235, 0.046)  # luukun kehyksessä (tapin alapuolella)
const VEDIN_R := 0.011
const SARANA_X := 0.2
const KEPPI_PITUUS := 0.36
const KEPPI_NAULA := Vector3(-0.37, 0.1, 0.03)  # vasemmalla: vasen käsi ottaa kepin, kun oikea pitää luukkua
const KEPPI_X := -0.17
const KEPIN_ALA := Vector3(KEPPI_X, -0.158, 0.022)  # tukena: jalka vesilaudan päällä

const HARMAA := Color(0.36, 0.32, 0.27)  # säänyt lauta
const TERVA := Color(0.2, 0.125, 0.07)  # vanha tervattu lauta


static func puu(vari: Color, siemen: float, akseli := Vector3.UP, karheus := 0.82) -> ShaderMaterial:
	return B.shader_mat("res://shaders/lauta.gdshader", {"vari": vari, "akseli": akseli, "karheus": karheus, "siemen": siemen})


static func lauta(parent: Node3D, koko: Vector3, paikka: Vector3, vari: Color, siemen: float, kierto := Vector3.ZERO) -> MeshInstance3D:
	var akseli := Vector3.RIGHT if koko.x > koko.y else Vector3.UP
	if koko.z > maxf(koko.x, koko.y):
		akseli = Vector3.BACK
	var mi := B.mesh(parent, viiste(koko), paikka, vari, kierto)
	mi.material_override = puu(vari, siemen, akseli)
	return mi


## Laatikko, jonka särmät on viistetty 2 mm (sahatun laudan reuna ei ole veitsenterävä, ja sauma näkyy varjona).
static func viiste(koko: Vector3, v := 0.002) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var k := koko / 2.0
	var akselit := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	var p := func(a: Vector3, b: Vector3, c: Vector3, sa: float, sb: float, sc: float) -> Vector3:
		return a * sa * k.dot(a) + b * sb * (k.dot(b) - v) + c * sc * (k.dot(c) - v)
	for i in 3:
		var a: Vector3 = akselit[i]
		var b: Vector3 = akselit[(i + 1) % 3]
		var c: Vector3 = akselit[(i + 2) % 3]
		for s: float in [-1.0, 1.0]:
			B._face(st, [p.call(a, b, c, s, -1.0, -1.0), p.call(a, b, c, s, 1.0, -1.0), p.call(a, b, c, s, 1.0, 1.0), p.call(a, b, c, s, -1.0, 1.0)], a * s)
			for s2: float in [-1.0, 1.0]:  # särmä pintojen a ja b välissä
				B._face(st, [p.call(a, b, c, s, s2, -1.0), p.call(a, b, c, s, s2, 1.0), p.call(b, a, c, s2, s, 1.0), p.call(b, a, c, s2, s, -1.0)],
					(a * s + b * s2).normalized())
	for sx: float in [-1.0, 1.0]:  # kulmat
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var x: Vector3 = p.call(Vector3.RIGHT, Vector3.UP, Vector3.BACK, sx, sy, sz)
				var y: Vector3 = p.call(Vector3.UP, Vector3.RIGHT, Vector3.BACK, sy, sx, sz)
				var z: Vector3 = p.call(Vector3.BACK, Vector3.RIGHT, Vector3.UP, sz, sx, sy)
				var n := Vector3(sx, sy, sz).normalized()
				var jarj := [x, y, z] if (y - x).cross(z - x).dot(n) < 0.0 else [x, z, y]
				for q: Vector3 in jarj:
					st.set_normal(n)
					st.add_vertex(q)
	return st.commit()


## Taottu rauta: ruoste 0 = musta, 1 = ruskea ja himmeä.
static func rauta(ruoste := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	aseta_ruoste(m, ruoste)
	return m


static func aseta_ruoste(m: StandardMaterial3D, ruoste: float) -> void:
	m.albedo_color = Color(0.055, 0.055, 0.06).lerp(Color(0.19, 0.098, 0.05), ruoste)
	m.metallic = lerpf(0.35, 0.05, ruoste)
	m.roughness = lerpf(0.42, 0.95, ruoste)


static func _osa(parent: Node3D, m: Mesh, paikka: Vector3, aine: Material, kierto := Vector3.ZERO) -> MeshInstance3D:
	var mi := B.mesh(parent, m, paikka, Color.WHITE, kierto)
	mi.material_override = aine
	return mi


## Kansiruuvi: kuusiokanta 13 mm ja aluslevy; origo levyn pinnassa, +Z ulos, varsi -Z.
static func kansiruuvi(parent: Node3D, paikka: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = paikka
	parent.add_child(n)
	var sinkki := StandardMaterial3D.new()
	sinkki.albedo_color = Color(0.46, 0.45, 0.41)
	sinkki.metallic = 0.6
	sinkki.roughness = 0.38
	var levy := sinkki.duplicate() as StandardMaterial3D
	levy.albedo_color = Color(0.27, 0.27, 0.26)
	_osa(n, B.cyl(0.0095, 0.0095, 0.0016, 20), Vector3(0, 0, 0.0008), levy, Vector3(90, 0, 0))
	_osa(n, B.cyl(0.0075, 0.0075, 0.0046, 6), Vector3(0, 0, 0.0039), sinkki, Vector3(90, 0, 0))
	_osa(n, B.cyl(0.0056, 0.0075, 0.0012, 6), Vector3(0, 0, 0.0068), sinkki, Vector3(90, 0, 0))
	_osa(n, B.cyl(0.0032, 0.0032, 0.0004, 16), Vector3(0, 0, 0.0076), levy, Vector3(90, 0, 0))
	_osa(n, B.cyl(0.0039, 0.0039, 0.03, 10), Vector3(0, 0, -0.015), sinkki, Vector3(90, 0, 0))
	for k in 9:  # kierre
		_osa(n, B.cyl(0.0043, 0.0034, 0.002, 10), Vector3(0, 0, -0.031 - k * 0.0024), sinkki, Vector3(90, 0, 0))
	_osa(n, B.cyl(0.0032, 0.0003, 0.008, 10), Vector3(0, 0, -0.056), sinkki, Vector3(90, 0, 0))
	return n


## Oviaukon pielet, kynnys ja lautaovi saranoineen. Paluuarvo: {"sarana" (kierto y = auki), "vino" (kierto z = roikkuu), "koukku"
## (yläsaranan levy pielessä), "ruuvit" (3 kpl), "kehys"}. korkeus = oviaukon yläreuna.
static func ovi(parent: Node3D, paikka: Vector3, aukko: float, korkeus: float) -> Dictionary:
	var k := Node3D.new()
	k.name = "Ovi"
	k.position = paikka
	parent.add_child(k)
	var syv := 0.225
	var zk := PIELI_Z - syv / 2.0
	for px: float in [PIELI / 2.0, -(aukko - 2.0 * PIELI) - PIELI / 2.0]:
		lauta(k, Vector3(PIELI, korkeus - 0.09, syv), Vector3(px, (korkeus + 0.09) / 2.0, zk), HARMAA.darkened(0.12), px * 31.0)
	lauta(k, Vector3(aukko - 2.0 * PIELI, PIELI * 0.7, syv), Vector3(-(aukko - 2.0 * PIELI) / 2.0, korkeus - PIELI * 0.35, zk), HARMAA.darkened(0.2), 5.0)
	# Kynnys ja vasterimat: ovilevy lepää niitä vasten kiinni ollessaan.
	var levyn_taka := PIELI_Z - PIENA_T - LAUTA_T
	lauta(k, Vector3(aukko - 2.0 * PIELI, 0.12, syv + levyn_taka - PIELI_Z - 0.002), Vector3(-(aukko - 2.0 * PIELI) / 2.0, 0.15,
		(levyn_taka - 0.002 + PIELI_Z - syv) / 2.0), HARMAA.darkened(0.3), 9.0)
	for px: float in [-0.009, -(aukko - 2.0 * PIELI) + 0.009]:
		lauta(k, Vector3(0.018, korkeus - 0.09 - 0.155, 0.02), Vector3(px, (korkeus + 0.18) / 2.0, levyn_taka - 0.013), HARMAA.darkened(0.25), px * 17.0)

	lauta(k, Vector3(aukko - 2.0 * PIELI, 0.03, 0.02), Vector3(-(aukko - 2.0 * PIELI) / 2.0, korkeus - PIELI * 0.7 - 0.012, levyn_taka - 0.013), HARMAA.darkened(0.3), 19.0)

	var sarana := Node3D.new()
	sarana.name = "Sarana"
	k.add_child(sarana)
	var vino := Node3D.new()
	vino.name = "Vino"
	vino.position = Vector3(0, SARANA_Y[0], 0)
	sarana.add_child(vino)
	var o := Vector3(0, -SARANA_Y[0], 0)  # levyn osat annetaan oven kehyksessä
	var n := 5
	var lev := LEVY.x / n
	var zl := PIELI_Z - PIENA_T - LAUTA_T / 2.0
	for i in n:
		var savy := HARMAA.lerp(TERVA, 0.35).lightened([0.03, -0.02, 0.05, 0.0, 0.02][i] + 0.02)
		lauta(vino, Vector3(lev - 0.002, LEVY.y - [0.0, 0.004, 0.001, 0.006, 0.002][i], LAUTA_T), o + Vector3(LEVY_X - lev * (i + 0.5), ALAREUNA + LEVY.y / 2.0,
			zl + [0.0, 0.0012, -0.0008, 0.0006, -0.0004][i]), savy, 20.0 + i * 3.7)
	var naula := rauta(0.7)
	var pz := PIELI_Z - PIENA_T / 2.0
	for y: float in SARANA_Y:
		lauta(vino, Vector3(LEVY.x - 0.03, 0.1, PIENA_T), o + Vector3(LEVY_X - LEVY.x / 2.0, y, pz), HARMAA.darkened(0.08), y * 13.0)
		for i in n:  # kotkatut naulat pienan ja laudan läpi
			for s: float in [-1.0, 1.0]:
				_osa(vino, B.cyl(0.0042, 0.0046, 0.002, 10), o + Vector3(LEVY_X - lev * (i + 0.5) + s * 0.028, y + s * 0.032, PIELI_Z + 0.001), naula, Vector3(90, 0, 0))
	# Vinotuki alasaranalta vapaaseen yläkulmaan: kantaa levyn painon saranalle.
	var a := Vector2(LEVY_X - 0.05, SARANA_Y[0] + 0.062)
	var b := Vector2(LEVY_X - LEVY.x + 0.09, SARANA_Y[1] - 0.062)
	var tuki := (b - a)
	lauta(vino, Vector3(0.09, tuki.length() - 0.06, PIENA_T - 0.002), o + Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, pz - 0.001), HARMAA.darkened(0.03), 41.0,
		Vector3(0, 0, rad_to_deg(tuki.angle()) - 90.0))
	# Vedin: veistetty puutappi kahdella kannalla.
	var vp := puu(Color(0.42, 0.29, 0.17), 3.0, Vector3.UP, 0.55)
	_osa(vino, B.cyl(0.0115, 0.0115, 0.17, 16), o + VEDIN, vp)
	for s: float in [-1.0, 1.0]:
		_osa(vino, B.sphere(0.0115, 14), o + VEDIN + Vector3(0, s * 0.085, 0), vp)
		_osa(vino, B.cyl(0.0085, 0.013, 0.052, 12), o + VEDIN + Vector3(0, s * 0.062, -0.026), vp, Vector3(90, 0, 0))
	# Saranat: lehti levyssä, koukku pielessä.
	for i in 2:
		saranan_lehti(vino, o + Vector3(0, SARANA_Y[i], 0), rauta(0.55 if i == 0 else 0.4))
	var ala := saranan_koukku(k, Vector3(0, SARANA_Y[0], 0), rauta(0.55))
	for ry: float in RUUVI_Y:
		var r := kansiruuvi(ala, Vector3(RUUVI_X, ry, PIELI_Z + 0.005))
		for mi in r.get_children():
			(mi as MeshInstance3D).material_override = rauta(0.75)
		# Yläsaranan vanhat ruuvinreiät pielessä: harittavat, tummat.
		_osa(k, B.cyl(0.0062, 0.0062, 0.0012, 12), Vector3(RUUVI_X, SARANA_Y[1] + ry, PIELI_Z + 0.0003), B.mat(Color(0.03, 0.02, 0.015)), Vector3(90, 0, 0))
	var koukku := saranan_koukku(k, Vector3(0, SARANA_Y[1], 0), rauta(0.4))
	var ruuvit: Array[Node3D] = []
	for ry: float in RUUVI_Y:
		ruuvit.append(kansiruuvi(koukku, Vector3(RUUVI_X, ry, PIELI_Z + 0.005)))
	return {"kehys": k, "sarana": sarana, "vino": vino, "koukku": koukku, "ruuvit": ruuvit}


## Koukkusaranan lehti: silmä tapin ympärillä origossa, lehti -X-suuntaan ja kolme lukkopulttia.
static func saranan_lehti(parent: Node3D, paikka: Vector3, aine: Material) -> Node3D:
	var n := Node3D.new()
	n.position = paikka
	parent.add_child(n)
	var z := PIELI_Z + 0.0025
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Lehti kapenee kärkeen, joka on pyöristetty: suorakaide ja puoliympyrä yhtenä monikulmiona.
	var reuna: Array[Vector2] = [Vector2(-0.006, -0.0175), Vector2(-0.006, 0.0175)]
	for i in 9:
		var u := PI / 2.0 + PI * i / 8.0
		reuna.append(Vector2(-0.388 + cos(u) * 0.013, sin(u) * 0.013))
	_levy(st, reuna, z - 0.0025, z + 0.0025)
	_osa(n, st.commit(), Vector3.ZERO, aine)
	_osa(n, silma(0.0098, 0.0064, 0.035), Vector3.ZERO, aine)
	for x: float in [-0.06, -0.19, -0.33]:
		_osa(n, B.cyl(0.0035, 0.0085, 0.004, 16), Vector3(x, 0, z + 0.0045), aine, Vector3(90, 0, 0))
	return n


## Koukku: levy pielen pinnassa kolmella reiällä, varsi lehden alla ja pystytappi origossa silmän läpi.
static func saranan_koukku(parent: Node3D, paikka: Vector3, aine: Material) -> Node3D:
	var n := Node3D.new()
	n.position = paikka
	parent.add_child(n)
	var z := PIELI_Z + 0.0025
	_osa(n, viiste(Vector3(0.026, 0.126, 0.005), 0.0012), Vector3(RUUVI_X, 0, z), aine)
	for ry: float in RUUVI_Y:
		_osa(n, B.cyl(0.0048, 0.0048, 0.0006, 14), Vector3(RUUVI_X, ry, z + 0.0026), B.mat(Color(0.02, 0.016, 0.014)), Vector3(90, 0, 0))
	_osa(n, viiste(Vector3(0.032, 0.012, 0.009), 0.0012), Vector3(0.007, -0.0245, z + 0.002), aine)  # varsi
	_osa(n, B.cyl(0.0062, 0.0062, 0.062, 14), Vector3(0, 0.0005, 0), aine)  # tappi
	_osa(n, B.sphere(0.0062, 12), Vector3(0, 0.0315, 0), aine)
	return n


## Saranan silmä: putki pystyyn (ulkosäde, reiän säde, korkeus).
static func silma(ulko: float, sisa: float, kork: float) -> ArrayMesh:
	var h := kork / 2.0
	return load("res://scripts/kiuaskivi.gd").sorvi([Vector2(sisa, -h), Vector2(ulko, -h), Vector2(ulko, h), Vector2(sisa, h), Vector2(sisa, -h)], 20)


## Kuperan monikulmion (xy-taso) levy välillä z0..z1.
static func _levy(st: SurfaceTool, reuna: Array[Vector2], z0: float, z1: float) -> void:
	var c := Vector2.ZERO
	for p in reuna:
		c += p / reuna.size()
	for i in reuna.size():
		var a := reuna[i]
		var b := reuna[(i + 1) % reuna.size()]
		for zz: float in [z0, z1]:
			var ulos := Vector3(0, 0, 1.0 if zz == z1 else -1.0)
			var t := [Vector3(c.x, c.y, zz), Vector3(a.x, a.y, zz), Vector3(b.x, b.y, zz)]
			if (t[1] - t[0]).cross(t[2] - t[0]).dot(ulos) > 0.0:
				t = [t[0], t[2], t[1]]
			for q: Vector3 in t:
				st.set_normal(ulos)
				st.add_vertex(q)
		var e := b - a
		if e.length() < 1e-5:
			continue
		var nrm := Vector2(e.y, -e.x).normalized()
		if nrm.dot((a + b) / 2.0 - c) < 0.0:
			nrm = -nrm
		B._face(st, [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)], Vector3(nrm.x, nrm.y, 0))


## Oven asento: auki (rad), roikkuu (0 = suora, VINO = korjaamaton) ja yläkoukku kiinni pielessä vai irti silmän varassa.
static func aseta_ovi(o: Dictionary, auki: float, roikkuu: float, kiinni: bool) -> void:
	(o.sarana as Node3D).rotation = Vector3(0, auki, 0)
	(o.vino as Node3D).rotation = Vector3(0, 0, roikkuu)
	var koukku: Node3D = o.koukku
	if kiinni:
		koukku.transform = Transform3D(Basis.IDENTITY, Vector3(0, SARANA_Y[1], 0))
	else:
		var silman := Basis(Vector3.UP, auki) * (Vector3(0, SARANA_Y[0], 0) + Basis(Vector3.BACK, roikkuu) * Vector3(0, SARANA_Y[1] - SARANA_Y[0], 0))
		# Irti oleva koukku riippuu silmän varassa: hieman ulkona pielestä ja kallellaan, kun ovi roikkuu.
		var r := clampf(roikkuu / VINO, -1.0, 1.0)
		koukku.transform = Transform3D(Basis(Vector3.BACK, -0.09 * r), silman + Vector3(0, 0, 0.004 * absf(r)))


## Räppänä: karmi aukossa, lautaluukku yläsaranoilla, kääntösalpa, vesilauta ja tukikeppi naulassa. Paluuarvo: {"kehys", "luukku"
## (kierto x = -auki), "nappula" (kierto z: 0 = kiinni, PI / 2 = auki), "keppi", "ruoste": [aine, aine] (saranat vasen, oikea)}.
static func rappana(parent: Node3D, kehys: Transform3D) -> Dictionary:
	var k := Node3D.new()
	k.name = "Rappana"
	k.transform = kehys
	parent.add_child(k)
	var t := 0.028
	var syv := 0.2
	var zk := 0.004 - syv / 2.0
	for s: float in [-1.0, 1.0]:
		lauta(k, Vector3(t, AUKKO.y, syv), Vector3(s * (AUKKO.x - t) / 2.0, 0, zk), HARMAA.darkened(0.25), s * 7.0)
		lauta(k, Vector3(AUKKO.x - 2.0 * t, t, syv), Vector3(0, s * (AUKKO.y - t) / 2.0, zk), HARMAA.darkened(0.3), s * 11.0 + 2.0)
	lauta(k, Vector3(0.68, 0.052, 0.024), Vector3(0, 0.217, 0.012), HARMAA.darkened(0.05), 13.0)  # päällyslauta: saranoiden yläpuoli
	lauta(k, Vector3(0.68, 0.05, 0.033), Vector3(0, -0.192, 0.0165), HARMAA, 15.0)  # vesilauta
	var ruoste: Array[StandardMaterial3D] = [rauta(1.0), rauta(0.95)]
	var luukku := Node3D.new()
	luukku.name = "Luukku"
	luukku.position = LUUKUN_TAPPI
	k.add_child(luukku)
	var zl := 0.006 + LUUKKU_T / 2.0 - LUUKUN_TAPPI.z
	var lev := LUUKKU.x / 4.0
	for i in 4:
		var savy := HARMAA.lerp(TERVA, 0.2).lightened([0.05, 0.0, 0.03, -0.02][i] + 0.02)
		lauta(luukku, Vector3(lev - 0.002, LUUKKU.y - 0.01 - [0.002, 0.0, 0.004, 0.001][i], LUUKKU_T), Vector3(-LUUKKU.x / 2.0 + lev * (i + 0.5), -LUUKKU.y / 2.0 - 0.005,
			zl + [0.0, 0.0008, -0.0006, 0.0004][i]), savy, 50.0 + i * 2.3)
	for y: float in [-0.075, -0.275]:  # pienat sisäpuolella, aukon karmin sisällä: noesta mustat
		lauta(luukku, Vector3(AUKKO.x - 2.0 * t - 0.03, 0.05, 0.02), Vector3(0, y, zl - LUUKKU_T / 2.0 - 0.01), Color(0.09, 0.075, 0.065), y * 19.0)
	var naula := rauta(0.8)
	for i in 4:
		for y: float in [-0.075, -0.275]:
			_osa(luukku, B.cyl(0.0038, 0.0042, 0.002, 10), Vector3(-LUUKKU.x / 2.0 + lev * (i + 0.5) + 0.02, y, zl + LUUKKU_T / 2.0 + 0.0012), naula, Vector3(90, 0, 0))
	for i in 2:
		var x := SARANA_X * (-1.0 if i == 0 else 1.0)
		var ulko := zl + LUUKKU_T / 2.0 + 0.0022
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var reuna: Array[Vector2] = [Vector2(x - 0.014, 0.0), Vector2(x + 0.014, 0.0)]
		for j in 7:
			var u := -PI * j / 6.0
			reuna.append(Vector2(x + cos(u) * 0.01, -0.145 + sin(u) * 0.01))
		_levy(st, reuna, ulko - 0.002, ulko + 0.002)
		_osa(luukku, st.commit(), Vector3.ZERO, ruoste[i])
		for y: float in [-0.045, -0.085, -0.125]:
			_osa(luukku, B.cyl(0.003, 0.006, 0.003, 12), Vector3(x, y, ulko + 0.0035), ruoste[i], Vector3(90, 0, 0))
		_osa(luukku, silma(0.0085, 0.0045, 0.028), Vector3(x, 0, 0), ruoste[i], Vector3(0, 0, 90))
		# Karmin puoli: levy päällyslaudassa ja akselitappi silmän läpi.
		_osa(k, viiste(Vector3(0.05, 0.036, 0.004), 0.001), Vector3(x, 0.217, 0.026), ruoste[i])
		for s: float in [-1.0, 1.0]:
			_osa(k, B.cyl(0.003, 0.006, 0.003, 12), Vector3(x + s * 0.015, 0.219, 0.0295), ruoste[i], Vector3(90, 0, 0))
			_osa(k, silma(0.0085, 0.0045, 0.011), LUUKUN_TAPPI + Vector3(x + s * 0.0205, 0, 0), ruoste[i], Vector3(0, 0, 90))
		_osa(k, B.cyl(0.0044, 0.0044, 0.058, 12), LUUKUN_TAPPI + Vector3(x, 0, 0), ruoste[i], Vector3(0, 0, 90))
	# Vedin: pystytappi kahdella kannalla (peukalo ylös, veto suoraan kohti).
	var vp := puu(Color(0.4, 0.28, 0.17), 8.0, Vector3.UP, 0.6)
	_osa(luukku, B.cyl(VEDIN_R, VEDIN_R, 0.15, 16), RAPPANAN_VEDIN, vp)
	for s: float in [-1.0, 1.0]:
		_osa(luukku, B.sphere(VEDIN_R, 14), RAPPANAN_VEDIN + Vector3(0, s * 0.075, 0), vp)
		_osa(luukku, B.cyl(0.008, 0.012, 0.042, 12), RAPPANAN_VEDIN + Vector3(0, s * 0.062, -0.021), vp, Vector3(90, 0, 0))
	# Kääntösalpa: veistetty puupala ruuvin varassa.
	var nappula := Node3D.new()
	nappula.name = "Nappula"
	nappula.position = NAPPULA
	k.add_child(nappula)
	lauta(nappula, Vector3(0.028, 0.118, 0.016), Vector3.ZERO, Color(0.4, 0.31, 0.21), 21.0)
	_osa(nappula, B.cyl(0.004, 0.0065, 0.003, 12), Vector3(0, 0, 0.0095), rauta(0.5), Vector3(90, 0, 0))
	# Tukikeppi roikkuu narulenkistä naulassa.
	_osa(k, B.cyl(0.0025, 0.0025, 0.04, 8), KEPPI_NAULA + Vector3(0, 0, -0.005), rauta(0.6), Vector3(90, 0, 0))
	var keppi := Node3D.new()
	keppi.name = "Keppi"
	k.add_child(keppi)
	var kp := puu(Color(0.5, 0.39, 0.26), 6.0, Vector3.UP, 0.7)
	_osa(keppi, B.cyl(0.0085, 0.01, KEPPI_PITUUS, 12), Vector3.ZERO, kp)
	for j in 3:  # oksantyngät: keppi on karsittu pihlajasta
		_osa(keppi, B.cyl(0.003, 0.0055, 0.012, 8), Vector3([0.009, -0.007, 0.004][j], [0.09, -0.03, -0.13][j], [0.0, 0.006, 0.009][j]), kp, Vector3([0, 60, 80][j], 0, [-70, 40, -20][j]))
	var naru := B.mat(Color(0.62, 0.55, 0.42))
	var ed := Vector3.ZERO
	for j in 13:  # narulenkki kepin yläpäässä
		var u := TAU * j / 12.0
		var q := Vector3(sin(u) * 0.011, KEPPI_PITUUS / 2.0 + 0.012 - cos(u) * 0.022, 0.0)
		if j > 0:
			B.tube(keppi, ed, q, 0.0014, Color.WHITE).material_override = naru
		ed = q
	var r := {"kehys": k, "luukku": luukku, "nappula": nappula, "keppi": keppi, "ruoste": ruoste}
	aseta_keppi(r, false)
	return r


## Tukikeppi: naulassa roikkumassa tai luukun alla (vesilaudalta luukun alapintaan).
static func aseta_keppi(r: Dictionary, tukena: bool) -> void:
	(r.keppi as Node3D).transform = kepin_paikka(tukena)


static func kepin_paikka(tukena: bool) -> Transform3D:
	if not tukena:
		return Transform3D(Basis.IDENTITY, KEPPI_NAULA + Vector3(0, -KEPPI_PITUUS / 2.0 - 0.03, 0.004))
	var ala := KEPIN_ALA
	var yla := kepin_ylapaa()
	var y := (yla - ala).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (ala + yla) / 2.0)


## Kepin yläpää avatun luukun alapinnassa: kohta, jossa kepin pituus täsmää.
static func kepin_ylapaa() -> Vector3:
	var ala := KEPIN_ALA
	var paras := ala
	var ero := INF
	for i in 60:
		var d := 0.17 + i * 0.0012  # enintään pienaa vasten: keppi ei luista
		var p := LUUKUN_TAPPI + Basis(Vector3.RIGHT, -LUUKKU_AUKI) * Vector3(KEPPI_X, -d, 0.006 - LUUKUN_TAPPI.z - 0.001)
		if absf(p.distance_to(ala) - KEPPI_PITUUS) < ero:
			ero = absf(p.distance_to(ala) - KEPPI_PITUUS)
			paras = p
	return paras


static func aseta_rappana(r: Dictionary, auki: float, salpa_auki: bool, keppi_tukena: bool) -> void:
	(r.luukku as Node3D).rotation = Vector3(-auki, 0, 0)
	(r.nappula as Node3D).rotation = Vector3(0, 0, PI / 2.0 if salpa_auki else 0.0)
	aseta_keppi(r, keppi_tukena)
