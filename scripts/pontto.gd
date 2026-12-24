extends RefCounted
## Vessanpönttö lattiamallina, esikuvana IDO Basic (IDO:n halvin lattiamalli: korkeus 860, leveys 355, syvyys 650 mm,
## istuinkorkeus 420 mm; mitat netrauta.fi:n ja k-rauta.fi:n tuotetiedoista 24.12.2026): korkea pyöristetty säiliö, jonka
## etupinta nojaa hieman taakse, soikea kromattu kaksoishuuhtelupainike kannen päällä, D:n muotoinen kova istuinrengas ja
## kansi, kartiomainen kulho ja kapea jalka, jonka kylkeen kulhon ja takatason väliin jää kolmiomainen syvennys.
## Lisäksi vessaharja, paperiteline rullineen ja poljinroskis. Akselit: +Z = pöntön etupuoli (istujan polvet), säiliö
## takana (-Z), origo lattialla kulhon aukon keskikohdan alla.
## Mitat ja pelin tarvitsemat osat ovat metassa "wc" (wc_game.gd lukee ne, joten peli toimii samalla koodilla huussissa):
##   aukko (aukon keskikohta istuinrenkaan yläpinnan tasolla), a, b (aukon puoliakselit x ja z), ulko_a, ulko_b
##   (renkaan ulkoreuna), reuna_y (posliinin yläreuna), vesi_y, vesi_a, vesi_b (vedenpinta), taka_z ja taka_y (pystyssä
##   olevan kannen etupinta ja yläreuna), vesi (MeshInstance3D, varjostin pontto_vesi), nappi (huuhtelupainikkeen paikka),
##   rengas ja kansi (saranoidut solmut, kiinni = rotation_degrees.x 0, pystyssä = -KANSI_KULMA), huuhtelu (true),
##   sisa_a, sisa_b (kulhon sisäreuna posliinin yläreunassa), etu (aukon keskeltä jalan etureunaan: seisojan varpaat),
##   kamera_z (istujaa kuvaavan kameran suurin etäisyys eteen), solids (istujan tuki ja esteet) ja paperi (paperiteline,
##   jonka sijoittaja lisää: solmut "Rulla" ja "Liuska").

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")

const REUNA_Y := 0.4  # posliinin yläreuna
const RENGAS_Y := 0.426  # istuinrenkaan yläpinta
const AUKKO := Vector2(0.115, 0.15)  # renkaan sisäreuna (puoliakselit x, z)
const ULKO := Vector2(0.186, 0.241)  # renkaan ulkoreuna (etupuolisko)
const POSL := Vector2(0.178, 0.236)  # posliinin ulkoreuna (leveys 355 mm)
const TAKA := 0.414  # säiliön takapinta aukon keskikohdasta (syvyys 650 mm)
const VESI_Y := 0.262
const VESI := Vector2(0.088, 0.11)
const SARANA := Vector3(0, 0.432, -0.197)  # renkaan ja kannen sarana-akseli (x-suuntainen)
const KANSI_KULMA := 94.0  # pystyssä: nojaa säiliöön
const SAILIO_Y := 0.86
const N := 40  # renkaan pisteitä


## Renkaan piste kulmassa u. Rengas = [y, a, b, zc, b_taka, e, e_taka]: puoliakselit a (x) ja b (z, etupuoli +Z), keskikohta
## zc, takapuolen syvyys b_taka (oletus b), supersoikion eksponentti e (2 = soikio, 4-6 = pyöristetty suorakaide) ja
## takapuolen eksponentti e_taka (oletus e). Etu- ja takapuolisko liittyvät sileästi (kummankin tangentti on z-suuntainen).
static func _piste(t: Array, u: float) -> Vector3:
	var c := cos(u)
	var s := sin(u)
	var zc: float = t[3] if t.size() > 3 else 0.0
	var b: float = t[2]
	var e: float = t[5] if t.size() > 5 else 2.0
	if s < 0.0:
		if t.size() > 4:
			b = t[4]
		if t.size() > 6:
			e = t[6]
	var p := 2.0 / e
	return Vector3(signf(c) * pow(absf(c), p) * float(t[1]), t[0], signf(s) * pow(absf(s), p) * b + zc)


## Pyörähdyskappale renkaista (ks. _piste): tasot järjestyksessä pintaa pitkin (ulkopinta alhaalta ylös, reunan yli ja
## sisäpintaa alas). Renkaan pisteet jaetaan (ei saumaa), normaalit sileät. Pinta näkyy siltä puolelta, joka on
## kulkusuunnasta katsoen ulkona (ulkopinta ulos, sisäpinta kulhon sisään). kaari = osa kierroksesta (radiaaneina).
static func sorvi(tasot: Array, n := N, kaari := Vector2(0.0, TAU)) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := tasot.size()
	var koko := is_equal_approx(kaari.y - kaari.x, TAU)  # koko kierros: viimeinen pylväs liittyy ensimmäiseen
	var pisteita := n if koko else n + 1
	for j in m:
		var t: Array = tasot[j]
		for i in pisteita:
			var u := kaari.x + (kaari.y - kaari.x) * i / n
			st.set_uv(Vector2(float(i) / n, float(j) / maxf(m - 1, 1)))
			st.add_vertex(_piste(t, u))
	for j in m - 1:
		for i in n:
			var a := j * pisteita + i
			var b := j * pisteita + ((i + 1) % n if koko else i + 1)
			var c := a + pisteita
			var d := b + pisteita
			st.add_index(a)
			st.add_index(b)
			st.add_index(c)
			st.add_index(b)
			st.add_index(d)
			st.add_index(c)
	st.generate_normals()
	return st.commit()


## Soikea levy (puoliakselit a, b) y-tasossa, UV = paikka levyllä (0..1), normaali ylös.
static func levy(a: float, b: float, n := N) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(0.5, 0.5))
	st.add_vertex(Vector3.ZERO)
	for i in n:
		var u := TAU * i / n
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5 + cos(u) * 0.5, 0.5 + sin(u) * 0.5))
		st.add_vertex(Vector3(cos(u) * a, 0, sin(u) * b))
	for i in n:
		st.add_index(0)
		st.add_index(1 + i)
		st.add_index(1 + (i + 1) % n)
	return st.commit()


static func _osa(p: Node3D, m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi


static func vesimateriaali() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/pontto_vesi.gdshader")
	return m


## Pönttö. tormays = törmäyskappale mukaan (pelaaja ei kävele läpi), tavarat = vararulla ja ilmanraikastin säiliön päällä.
static func tee(tormays := true, tavarat := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Pontto"
	var posl := K.emali(Color(0.97, 0.97, 0.96))
	var muovi := K.emali(Color(0.95, 0.95, 0.93))
	muovi.roughness = 0.32  # kova muovi: himmeämpi kuin lasitettu posliini
	var kr := K.kromi()
	var tumma := B.mat(Color(0.2, 0.2, 0.21))
	# Kulhon yläosa: D:n muotoinen laatta (edessä soikea, takana säiliön alla suorakulmainen taso), pyöristetty reuna,
	# huuhtelureuna uran kanssa ja sisäpinta pohjan vesilukkoon.
	var d5 := [0.0, TAKA, 2.0, 5.0]  # zc, takapuolen syvyys, eksponentit: takakulmat pyöristettyinä
	_osa(root, sorvi([
		# (alapinta alkaa ulkoreunasta: kartio peittää sen, ja keskelle asti ulottuva levy jäisi kulhon onkalon sisään)
		[0.33, 0.158, 0.216] + [0.0, TAKA - 0.016, 2.0, 5.0], [0.343, 0.173, 0.231] + [0.0, TAKA - 0.004, 2.0, 5.0],
		[0.36, POSL.x, POSL.y] + d5, [0.392, POSL.x, POSL.y] + d5, [REUNA_Y, POSL.x - 0.007, POSL.y - 0.007] + [0.0, TAKA - 0.007, 2.0, 5.0],
		[REUNA_Y, 0.137, 0.177, 0.0], [0.39, 0.127, 0.166, 0.0],
		[0.372, 0.125, 0.163, 0.0], [0.366, 0.133, 0.172, 0.0], [0.355, 0.131, 0.169, 0.0],  # huuhtelureuna ja ura sen alla
		[0.32, 0.113, 0.146, 0.0], [VESI_Y, 0.09, 0.113, 0.0], [0.225, 0.064, 0.08, -0.01],
		[0.195, 0.034, 0.044, -0.02], [0.182, 0.001, 0.001, -0.024]]), Vector3.ZERO, posl).name = "Kulho"
	# Kulhon kartio laatan alla: kapenee ja kallistuu taakse jalan etureunaan.
	_osa(root, sorvi([
		[0.0, 0.094, 0.07, 0.0, 0.09, 2.2], [0.03, 0.094, 0.071, 0.0, 0.09, 2.2], [0.09, 0.101, 0.088, 0.0, 0.094, 2.1],
		[0.16, 0.118, 0.122, 0.0, 0.104], [0.23, 0.14, 0.162, 0.0, 0.122], [0.29, 0.158, 0.2, 0.0, 0.142], [0.336, 0.168, 0.224, 0.0, 0.16]]),
		Vector3.ZERO, posl).name = "Kartio"
	# Jalka: kapea ja pitkä, edessä pyöreä, takana suora; levenee hieman lattiaa kohti. Kulhon kartio pullistuu sen kyljistä.
	_osa(root, sorvi([
		[0.0, 0.103, 0.073, 0.0, 0.384, 2.4, 6.0], [0.02, 0.1, 0.071, 0.0, 0.382, 2.4, 6.0], [0.11, 0.09, 0.064, 0.0, 0.378, 2.4, 6.0],
		[0.24, 0.09, 0.064, 0.0, 0.378, 2.4, 6.0], [0.335, 0.097, 0.064, 0.0, 0.38, 2.4, 6.0]]), Vector3.ZERO, posl).name = "Jalka"
	# Silikonisauma lattiassa, kiinnitysruuvien suojatulpat jalan kyljissä ja kalkkiviiru kulhon takaseinässä.
	_osa(root, sorvi([[0.0, 0.109, 0.079, 0.0, 0.39, 2.4, 6.0], [0.006, 0.106, 0.076, 0.0, 0.387, 2.4, 6.0], [0.013, 0.1005, 0.0715, 0.0, 0.3825, 2.4, 6.0]]),
		Vector3.ZERO, B.mat(Color(0.86, 0.86, 0.83)))
	for sx: float in [-1.0, 1.0]:
		_osa(root, B.cyl(0.011, 0.012, 0.01, 12), Vector3(sx * 0.097, 0.045, -0.27), muovi, Vector3(0, 0, 90))
	var kalkki := B.mat(Color(0.72, 0.6, 0.36, 0.5))
	kalkki.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_osa(root, sorvi([[0.352, 0.1295, 0.1675], [0.32, 0.112, 0.145], [VESI_Y + 0.004, 0.0895, 0.1125]], 4, Vector2(PI * 1.5 - 0.09, PI * 1.5 + 0.09)),
		Vector3.ZERO, kalkki).name = "Kalkkiviiru"
	# WC-raikastin: sininen pala valkoisessa häkissä kulhon sisäreunassa, koukku renkaan alta reunan yli.
	var raik := Node3D.new()
	raik.name = "Raikastin"
	raik.position = Vector3(0.112, 0.335, 0.06)
	raik.rotation_degrees = Vector3(0, -14, -12)
	root.add_child(raik)
	_osa(raik, B.boxm(Vector3(0.016, 0.05, 0.056)), Vector3.ZERO, muovi)
	_osa(raik, B.boxm(Vector3(0.018, 0.034, 0.042)), Vector3(-0.001, -0.002, 0), K.emali(Color(0.15, 0.4, 0.85)))
	for k in 3:
		_osa(raik, B.boxm(Vector3(0.019, 0.004, 0.058)), Vector3(-0.0005, -0.016 + k * 0.014, 0), muovi)
	K.putkiketju(root, [Vector3(0.118, 0.36, 0.06), Vector3(0.128, 0.396, 0.062), Vector3(0.152, REUNA_Y + 0.0025, 0.064), Vector3(0.176, 0.393, 0.066)],
		0.0022, muovi, 6)
	# Vesi: soikea pinta kulhon pohjalla (väreet, kellastuminen ja huuhtelun pyörre varjostimessa).
	var vesi := _osa(root, levy(VESI.x, VESI.y), Vector3(0, VESI_Y, 0), vesimateriaali())
	vesi.name = "Vesi"
	# Istuinrengas: D:n muotoinen kova muovirengas saranassa (umpinainen: alapinta näkyy, kun rengas nostetaan pystyyn).
	var y0 := REUNA_Y + 0.004
	var rengas := Node3D.new()
	rengas.name = "Rengas"
	rengas.position = SARANA
	root.add_child(rengas)
	var rtaka := -SARANA.z - 0.012  # renkaan takareuna jää saranoiden eteen
	var r0 := [y0, 0.18, 0.236, 0.0, rtaka - 0.004, 2.0, 4.0]
	_osa(rengas, sorvi([
		r0, [y0 + 0.01, ULKO.x, ULKO.y, 0.0, rtaka, 2.0, 4.0], [y0 + 0.018, 0.183, 0.238, 0.0, rtaka - 0.002, 2.0, 4.0],
		[RENGAS_Y, 0.17, 0.224, 0.0, rtaka - 0.014, 2.0, 4.0], [RENGAS_Y, 0.132, 0.168, 0.0], [y0 + 0.016, 0.119, 0.154, 0.0],
		[y0 + 0.008, AUKKO.x, AUKKO.y, 0.0], [y0, 0.119, 0.154, 0.0], r0]), -SARANA, muovi)
	for k: Vector2 in [Vector2(0.15, 0.1), Vector2(-0.15, 0.1), Vector2(0.15, -0.1), Vector2(-0.15, -0.1)]:  # puskurit alapinnassa
		_osa(rengas, B.boxm(Vector3(0.016, 0.004, 0.03)), Vector3(k.x, y0 - 0.002, k.y) - SARANA, B.mat(Color(0.8, 0.8, 0.78)))
	# Kansi samassa saranassa: litteä, hieman kupera, pystyssä säiliön etupintaa vasten.
	var yk := RENGAS_Y + 0.002
	var kansi := Node3D.new()
	kansi.name = "Kansi"
	kansi.position = SARANA
	kansi.rotation_degrees.x = -KANSI_KULMA
	root.add_child(kansi)
	var ktaka := -SARANA.z - 0.004
	_osa(kansi, sorvi([
		[yk, 0.001, 0.001, 0.0, 0.001], [yk, 0.184, 0.24, 0.0, ktaka - 0.005, 2.0, 4.0], [yk + 0.004, 0.19, 0.245, 0.0, ktaka, 2.0, 4.0],
		[yk + 0.011, 0.19, 0.245, 0.0, ktaka, 2.0, 4.0], [yk + 0.016, 0.182, 0.237, 0.0, ktaka - 0.007, 2.0, 4.0],
		[yk + 0.018, 0.1, 0.13, 0.0, 0.1, 2.0, 4.0], [yk + 0.018, 0.001, 0.001, 0.0, 0.001]]), -SARANA, muovi)
	for sx: float in [-1.0, 1.0]:  # saranat: kromiholkit ja valkoiset jalat (reikäväli 155 mm)
		_osa(root, B.cyl(0.011, 0.011, 0.036, 12), SARANA + Vector3(sx * 0.0775, 0, 0), kr, Vector3(0, 0, 90))
		_osa(root, B.cyl(0.015, 0.017, 0.028, 12), Vector3(sx * 0.0775, REUNA_Y + 0.014, SARANA.z), muovi)
	# Säiliö: pyöristetty suorakaide, etupinta nojaa taakse; kansi omana kappaleenaan, välissä sauma.
	var sz := -0.315
	_osa(root, sorvi([
		[REUNA_Y + 0.002, 0.001, 0.001, sz, 0.001], [REUNA_Y + 0.002, 0.158, 0.094, sz, 0.094, 4.5], [REUNA_Y + 0.014, 0.166, 0.1, sz, 0.1, 4.5],
		[0.6, 0.172, 0.094, sz - 0.006, 0.094, 4.5], [0.795, 0.178, 0.086, sz - 0.014, 0.086, 4.5], [0.795, 0.001, 0.001, sz - 0.014, 0.001]]),
		Vector3.ZERO, posl).name = "Sailio"
	_osa(root, sorvi([[0.793, 0.174, 0.082, sz - 0.014, 0.082, 4.5], [0.803, 0.174, 0.082, sz - 0.014, 0.082, 4.5]]), Vector3.ZERO, B.mat(Color(0.55, 0.56, 0.57)))
	var kz := sz - 0.015
	_osa(root, sorvi([
		[0.801, 0.001, 0.001, kz, 0.001], [0.801, 0.176, 0.084, kz, 0.084, 4.5], [0.806, 0.18, 0.088, kz, 0.088, 4.5],
		[0.842, 0.18, 0.087, kz, 0.087, 4.5], [0.854, 0.173, 0.08, kz, 0.08, 4.5], [SAILIO_Y, 0.152, 0.062, kz, 0.062, 4.5],
		[SAILIO_Y, 0.001, 0.001, kz, 0.001]]), Vector3.ZERO, posl).name = "SailionKansi"
	# Kaksoishuuhtelupainike: soikea kromilevy, jakoviiva pienen ja ison huuhtelun välissä.
	var nappi := Vector3(0, SAILIO_Y + 0.006, kz + 0.006)
	_osa(root, sorvi([[SAILIO_Y, 0.044, 0.031], [SAILIO_Y + 0.003, 0.044, 0.031], [SAILIO_Y + 0.004, 0.041, 0.028], [SAILIO_Y + 0.004, 0.001, 0.001]], 24),
		Vector3(0, 0, nappi.z), B.mat(Color(0.82, 0.83, 0.84)))
	_osa(root, sorvi([[SAILIO_Y + 0.004, 0.038, 0.025], [SAILIO_Y + 0.0065, 0.038, 0.025], [SAILIO_Y + 0.0075, 0.034, 0.021], [SAILIO_Y + 0.0075, 0.001, 0.001]], 24),
		Vector3(0, 0, nappi.z), kr).name = "Painike"
	_osa(root, B.boxm(Vector3(0.0016, 0.001, 0.046)), Vector3(0.011, SAILIO_Y + 0.0078, nappi.z), tumma)
	var merkki := _osa(root, levy(0.02, 0.009, 16), Vector3(0, 0.745, sz - 0.011 + 0.0885), K.emali(Color(0.25, 0.4, 0.62)), Vector3(86, 0, 0))
	merkki.name = "Merkki"
	if tavarat:  # säiliön päällä vararulla ja ilmanraikastin
		var vara := rullamalli()
		vara.position = Vector3(-0.1, SAILIO_Y + 0.05, kz)
		vara.rotation_degrees = Vector3(0, 90, 90)
		root.add_child(vara)
		var ps := Vector3(0.115, SAILIO_Y, kz - 0.005)
		_osa(root, B.cyl(0.026, 0.026, 0.15, 18), ps + Vector3(0, 0.075, 0), K.emali(Color(0.3, 0.62, 0.42)))
		_osa(root, B.cyl(0.0265, 0.0265, 0.05, 18), ps + Vector3(0, 0.075, 0), K.emali(Color(0.96, 0.92, 0.6)))
		_osa(root, B.cyl(0.02, 0.025, 0.012, 16), ps + Vector3(0, 0.156, 0), K.emali(Color(0.3, 0.62, 0.42)))
		_osa(root, B.cyl(0.019, 0.02, 0.028, 16), ps + Vector3(0, 0.176, 0), K.emali(Color(0.96, 0.96, 0.94)))
	# Tulovesi: kromiputki lattiasta, kulmaventtiili ja punottu letku säiliön kylkeen.
	var vp := Vector3(-0.245, 0.0, -0.37)
	_osa(root, B.cyl(0.022, 0.024, 0.008, 14), vp + Vector3(0, 0.004, 0), kr)
	K.putki(root, vp, vp + Vector3(0, 0.2, 0), 0.007, kr, 10)
	_osa(root, B.cyl(0.013, 0.013, 0.034, 12), vp + Vector3(0, 0.212, 0), kr)
	_osa(root, B.cyl(0.011, 0.011, 0.03, 12), vp + Vector3(0, 0.212, 0.022), kr, Vector3(90, 0, 0))
	_osa(root, B.cyl(0.016, 0.016, 0.012, 12), vp + Vector3(0, 0.212, 0.04), muovi, Vector3(90, 0, 0))
	K.putkiketju(root, [vp + Vector3(0, 0.228, 0), vp + Vector3(0.0, 0.33, 0.0), vp + Vector3(0.02, 0.41, 0.02), vp + Vector3(0.06, 0.445, 0.035),
		Vector3(-0.166, 0.45, sz - 0.01)], 0.006, K.rosteri(Color(0.7, 0.71, 0.73)), 8)
	_osa(root, B.cyl(0.011, 0.011, 0.014, 6), Vector3(-0.172, 0.45, sz - 0.01), kr, Vector3(0, 0, 90))
	if tormays:
		var body := StaticBody3D.new()
		body.add_child(B.box_shape(Vector3(0.4, 0.8, 0.66), Vector3(0, 0.4, -0.09)))
		root.add_child(body)
	root.set_meta("wc", {
		"aukko": Vector3(0, RENGAS_Y, 0), "a": AUKKO.x, "b": AUKKO.y, "ulko_a": ULKO.x, "ulko_b": ULKO.y, "reuna_y": REUNA_Y,
		"vesi_y": VESI_Y, "vesi_a": VESI.x, "vesi_b": VESI.y, "taka_z": SARANA.z + 0.008, "taka_y": SARANA.y + 0.44,
		"taka_a": ULKO.x, "vesi": vesi, "nappi": nappi, "rengas": rengas, "kansi": kansi, "huuhtelu": true, "lattia": 0.0,
		"sisa_a": 0.137, "sisa_b": 0.177, "etu": 0.16,
		# Pelikameran rajat aukon keskeltä (sijoittaja tarkentaa huoneen mukaan): istuen kamera on edessä enintään kamera_z:n
		# päässä, seisten sivulla vähintään kamera_taka:n kohdalla (säiliön takana on yleensä seinä).
		"kamera_z": 0.8, "kamera_taka": -0.1,
		# Istujan tuki ja esteet (Seat.spot: [Transform3D, laji, koko]): rengas, kulho jalkoineen ja säiliö.
		"solids": [[Transform3D(Basis(), Vector3(0, RENGAS_Y - 0.02, 0)), "cyl", Vector3(ULKO.x, 0.04, 0)],
			[Transform3D(Basis(), Vector3(0, 0.2, -0.12)), "box", Vector3(0.2, 0.4, 0.5)],
			[Transform3D(Basis(), Vector3(0, 0.63, -0.315)), "box", Vector3(0.36, 0.46, 0.2)]]})
	return root


## Pönttö tarvikkeineen laattaseinän vieressä (seinä pöntön -X-puolella etäisyydellä seina aukon keskeltä): paperiteline
## seinässä istujan oikean polven kohdalla (meta "wc".paperi), vessaharja ja poljinroskis seinän vieressä.
static func tee_kalustettu(seina := 0.445) -> Node3D:
	var wc := tee()
	var teline := rullateline()
	teline.position = Vector3(-seina, 0.7, 0.24)
	teline.rotation.y = PI / 2.0  # telineen +Z (seinästä ulos) = pöntön +X
	wc.add_child(teline)
	(wc.get_meta("wc") as Dictionary)["paperi"] = teline
	var h := harja()
	h.position = Vector3(-seina + 0.085, 0, -0.27)
	wc.add_child(h)
	var r := roskis()
	r.position = Vector3(-seina + 0.11, 0, 0.02)
	r.rotation.y = 0.5
	wc.add_child(r)
	return wc


## Vessaharja telineessään (origo lattialla).
static func harja() -> Node3D:
	var root := Node3D.new()
	root.name = "Vessaharja"
	var muovi := K.emali(Color(0.93, 0.93, 0.9))
	_osa(root, sorvi([[0.0, 0.05, 0.05], [0.004, 0.055, 0.055], [0.11, 0.047, 0.047], [0.125, 0.05, 0.05], [0.125, 0.043, 0.043],
		[0.01, 0.04, 0.04], [0.008, 0.001, 0.001]], 18), Vector3.ZERO, muovi)
	_osa(root, B.cyl(0.007, 0.008, 0.3, 8), Vector3(0, 0.255, 0), muovi)
	_osa(root, B.cyl(0.013, 0.01, 0.07, 10), Vector3(0, 0.425, 0), K.emali(Color(0.25, 0.45, 0.75)))
	_osa(root, B.cyl(0.03, 0.03, 0.006, 14), Vector3(0, 0.128, 0), muovi)
	_osa(root, B.cyl(0.032, 0.026, 0.07, 12), Vector3(0, 0.07, 0), B.mat(Color(0.88, 0.88, 0.84)))
	return root


## Paperiteline seinään (takapinta z = 0, ulos +Z): kromikiinnike, tanko ja rulla. Rulla on solmu "Rulla" (akseli x),
## jota peli pyörittää ja pienentää; metassa "rulla" = säde täytenä.
static func rullateline(sade := 0.055) -> Node3D:
	var root := Node3D.new()
	root.name = "Paperiteline"
	var kr := K.kromi()
	_osa(root, B.boxm(Vector3(0.05, 0.05, 0.008)), Vector3(0.085, 0, 0.004), kr)
	K.putkiketju(root, [Vector3(0.085, 0, 0.006), Vector3(0.085, 0, 0.085), Vector3(-0.075, 0, 0.085)], 0.006, kr)
	_osa(root, B.sphere(0.008, 8), Vector3(-0.075, 0, 0.085), kr)
	var rulla := Node3D.new()
	rulla.name = "Rulla"
	rulla.position = Vector3(0, 0, 0.085)
	root.add_child(rulla)
	rulla.add_child(rullamalli(sade))
	# Rullasta roikkuva paperin pää (solmu "Liuska": scale.y = pituus metreinä, yläreuna rullan etupinnassa).
	var liuska := Node3D.new()
	liuska.name = "Liuska"
	liuska.position = Vector3(0, 0, 0.085 + sade)
	liuska.scale.y = 0.11
	root.add_child(liuska)
	var paperi := B.mat(Color(0.97, 0.96, 0.93))
	paperi.roughness = 1.0
	paperi.cull_mode = BaseMaterial3D.CULL_DISABLED
	_osa(liuska, B.boxm(Vector3(0.098, 1.0, 0.0008)), Vector3(0, -0.5, 0), paperi)
	root.set_meta("rulla", sade)
	return root


## Poljinroskis (origo lattialla): valkoinen pelti, kupera kansi ja poljin.
static func roskis() -> Node3D:
	var root := Node3D.new()
	root.name = "Roskis"
	var pelti := K.emali(Color(0.93, 0.93, 0.9))
	_osa(root, sorvi([[0.0, 0.001, 0.001], [0.0, 0.085, 0.085], [0.012, 0.09, 0.09], [0.23, 0.09, 0.09], [0.236, 0.086, 0.086]], 22), Vector3.ZERO, pelti)
	_osa(root, sorvi([[0.236, 0.092, 0.092], [0.246, 0.093, 0.093], [0.262, 0.07, 0.07], [0.27, 0.03, 0.03], [0.272, 0.001, 0.001]], 22), Vector3.ZERO, pelti)
	_osa(root, B.cyl(0.091, 0.091, 0.005, 22), Vector3(0, 0.234, 0), K.kromi())
	_osa(root, B.boxm(Vector3(0.06, 0.008, 0.045)), Vector3(0, 0.014, 0.105), B.mat(Color(0.12, 0.12, 0.13)), Vector3(-10, 0, 0))
	K.putki(root, Vector3(0, 0.012, 0.085), Vector3(0, 0.012, -0.09), 0.004, K.kromi(), 6)
	return root


## Vessapaperirulla (akseli x, leveys 10 cm): paperi, pahvihylsy ja vaalea kohokuvio päädyissä.
static func rullamalli(sade := 0.055) -> Node3D:
	var root := Node3D.new()
	var paperi := B.mat(Color(0.97, 0.96, 0.93))
	paperi.roughness = 1.0
	_osa(root, B.cyl(sade, sade, 0.1, 22), Vector3.ZERO, paperi, Vector3(0, 0, 90))
	_osa(root, B.cyl(0.021, 0.021, 0.102, 14), Vector3.ZERO, K.pahvi(Color(0.62, 0.5, 0.36)), Vector3(0, 0, 90))
	_osa(root, B.cyl(0.016, 0.016, 0.104, 12), Vector3.ZERO, B.mat(Color(0.16, 0.13, 0.1)), Vector3(0, 0, 90))
	return root
