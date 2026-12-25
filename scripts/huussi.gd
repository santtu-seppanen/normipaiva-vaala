extends RefCounted
## Punamullattu lautahuussi sisustoineen (mökin piha, mokki.gd _build_huussi): pystylaudoitus, valkoiset nurkka- ja
## vuorilaudat, harjakatto, ovi sydämineen ja takaluukku, josta sanko otetaan. Sisällä penkki, jossa reikä ja
## styroksirengas, pystyyn nostettu puukansi, kuivikeämpäri kauhoineen, paperirulla tapissa, lehtipino, kalenteri,
## kärpäspaperi ja hämähäkinseitti. Akselit: ovi +Z, takaluukku -Z, origo maassa pohjan keskellä.
## Metassa "wc" samat kentät kuin pöntöllä (pontto.gd) ja lisäksi: penkki (Rect2 x/z, penkin yläpinta), penkki_y, kansi
## (solmu, kiinni = rotation_degrees.x 0), rulla (solmu), rulla_sade, seinat {"etu", "oikea", ...} ja nurkat
## {"etu_oikea", ...} (pelin kamera piilottaa edessä olevat), ovi, katto, sydanvalo, huuhtelu = false.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const Pontto := preload("res://scripts/pontto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const W := 1.3  # ulkomitta (x ja z)
const H := 2.1  # seinän korkeus räystäälle
const T := 0.022  # laudan paksuus
const HARJA := 0.45
const LATTIA := 0.07
const PENKKI_Y := 0.455  # istuin (rengas) 42 cm lattiasta kuten pöntössä: korkeammalla jalat eivät yllä lattiaan reidet vaakana
const PENKKI_D := 0.56  # penkin syvyys takaseinästä
const RENGAS_Y := 0.49  # styroksirenkaan yläpinta
const AUKKO := Vector2(0.1, 0.12)
const ULKO := Vector2(0.19, 0.21)
const OVI_W := 0.8
const OVI_H := 1.84
const PUNA := Color(0.55, 0.18, 0.12)
const VALKO := Color(0.92, 0.9, 0.84)
const PUU := Color(0.6, 0.47, 0.32)


static func _osa(p: Node3D, m: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	p.add_child(mi)
	return mi


## Pystylaudoitus x-suuntaan (leveys w, korkeus h, alareuna y0), keskikohta origossa; laudat erillisinä, raot välissä
## (valo siivilöityy raoista sisään). sisa = sisäpinnan sävyt: jokaisen laudan sisäpintaan (+Z) ohut paljas puupinta.
static func _laudat(p: Node3D, w: float, h: float, y0: float, mat: Material, z := 0.0, x0 := 0.0, sisa: Array = []) -> void:
	var n := maxi(1, roundi(w / 0.118))
	var bw := w / n
	for i in n:
		var x := x0 - w / 2.0 + bw * (i + 0.5)
		_osa(p, B.boxm(Vector3(bw - 0.004, h, T)), Vector3(x, y0 + h / 2.0, z), mat)
		if not sisa.is_empty():
			_osa(p, B.boxm(Vector3(bw - 0.0015, h, 0.004)), Vector3(x, y0 + h / 2.0, z + T / 2.0 + 0.002), sisa[(i * 7 + roundi(w * 10.0)) % sisa.size()])


## Sydän litteänä verkkona (leveys noin koko, kärki alas), näkyy +Z:n puolelta.
static func sydan(koko: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	st.set_normal(Vector3(0, 0, 1))
	st.add_vertex(Vector3(0, 0.1 * koko, 0))
	for i in n:
		var t := TAU * i / n
		var x := 16.0 * pow(sin(t), 3.0)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(x, y, 0) * koko / 32.0)
	for i in n:
		st.add_index(0)
		st.add_index(1 + i)
		st.add_index(1 + (i + 1) % n)
	return st.commit()


## Sydämen muotoinen valokuvio (valkoinen sydän mustalla): oven sydämestä tuleva valoläikkä (SpotLight3D.light_projector).
static func sydankuva() -> ImageTexture:
	var s := 96
	var im := Image.create(s, s, false, Image.FORMAT_RGB8)
	for py in s:
		for px in s:
			var x := (px - s / 2.0) / (s * 0.3)
			var y := -(py - s / 2.0) / (s * 0.3) + 0.25
			var f := pow(x * x + y * y - 1.0, 3.0) - x * x * y * y * y
			im.set_pixel(px, py, Color.WHITE if f <= 0.0 else Color.BLACK)
	return ImageTexture.create_from_image(im)


## Penkin kansilauta, jossa soikea reikä (keskikohta hz, puoliakselit a ja b): yläpinta ja reiän seinämä.
static func reikalevy(w: float, d: float, hz: float, a: float, b: float, t: float) -> ArrayMesh:
	var kulmat := []
	for i in 40:
		kulmat.append(TAU * i / 40.0)
	for c: Vector2 in [Vector2(w / 2.0, d / 2.0 - hz), Vector2(-w / 2.0, d / 2.0 - hz), Vector2(-w / 2.0, -d / 2.0 - hz), Vector2(w / 2.0, -d / 2.0 - hz)]:
		kulmat.append(fposmod(atan2(c.y, c.x), TAU))
	kulmat.sort()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := kulmat.size()
	var sisa := PackedVector3Array()
	var ulko := PackedVector3Array()
	for f: float in kulmat:
		var dir := Vector2(cos(f), sin(f))
		var re := 1.0 / sqrt(pow(dir.x / a, 2.0) + pow(dir.y / b, 2.0))
		var sx := INF if absf(dir.x) < 0.00001 else (w / 2.0) / absf(dir.x)
		var sz := INF if absf(dir.y) < 0.00001 else ((d / 2.0 - hz) if dir.y > 0.0 else (d / 2.0 + hz)) / absf(dir.y)
		var rr := minf(sx, sz)
		sisa.append(Vector3(dir.x * re, 0, hz + dir.y * re))
		ulko.append(Vector3(dir.x * rr, 0, hz + dir.y * rr))
	for i in n:
		var j := (i + 1) % n
		for v: Vector3 in [sisa[i], ulko[i], ulko[j], sisa[i], ulko[j], sisa[j]]:  # yläpinta
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(v.x, v.z) * 2.0)
			st.add_vertex(v)
		var ni := -Vector3(sisa[i].x, 0, sisa[i].z - hz).normalized()
		var nj := -Vector3(sisa[j].x, 0, sisa[j].z - hz).normalized()
		var alas := Vector3(0, -t, 0)
		for e: Array in [[sisa[i], ni], [sisa[j], nj], [sisa[i] + alas, ni], [sisa[j], nj], [sisa[j] + alas, nj], [sisa[i] + alas, ni]]:  # reiän seinämä
			st.set_normal(e[1])
			st.set_uv(Vector2(e[0].x, e[0].y) * 2.0)
			st.add_vertex(e[0])
	return st.commit()


## Seinäkalenteri kesäkuulle 1996 (1.6.1996 oli lauantai): kuva järveltä ja sen alla päivät viikoittain, sunnuntait punaisella.
static func _kalenteri(p: Node3D, paikka: Vector3) -> void:
	var n := Node3D.new()
	n.name = "Kalenteri"
	n.position = paikka
	p.add_child(n)
	var koko := Vector2(0.26, 0.38)
	Kyltit._osa(n, Kyltit.levyverkko(koko, 0.002, 0.004), Kyltit.pinta(Kyltit.PAPERI, Color(0.95, 0.94, 0.89), Color.WHITE, koko, {"ruuvit": 0.0, "reuna_lev": 0.0}), Vector3(0, 0, 0.002))
	for o: Array in [[Vector2(0.23, 0.075), 0.1375, Color(0.55, 0.74, 0.9)], [Vector2(0.23, 0.06), 0.07, Color(0.2, 0.42, 0.62)],
			[Vector2(0.23, 0.022), 0.105, Color(0.12, 0.26, 0.16)]]:  # taivas, järvi ja metsänranta
		_osa(n, B.boxm(Vector3(o[0].x, o[0].y, 0.002 if o[1] != 0.105 else 0.004)), Vector3(0, o[1], 0.005), B.mat(o[2]))
	_osa(n, B.cyl(0.012, 0.012, 0.002, 18), Vector3(0.06, 0.15, 0.0065), B.mat(Color(1.0, 0.93, 0.6)), Vector3(90, 0, 0))  # aurinko
	_osa(n, B.cyl(0.004, 0.004, 0.012, 8), Vector3(0, 0.182, 0.008), B.mat(Color(0.7, 0.7, 0.72)), Vector3(90, 0, 0))  # naula
	var z := 0.004 + Kyltit.RAKO
	var tumma := Color(0.1, 0.12, 0.2)
	var puna := Color(0.78, 0.08, 0.08)
	var f: Font = Kyltit.fontti("virallinen")
	Kyltit.teksti(n, "KESÄKUU 1996", Vector3(0, 0.02, z), 4.4, puna, Kyltit.fontti("lihava"), 0.21)
	var vali := 4.0 * Kyltit.PX * Kyltit.RIVIVALI
	for k in 7:
		var vari := puna if k == 6 else tumma
		Kyltit.teksti(n, ["ma", "ti", "ke", "to", "pe", "la", "su"][k], Vector3((k - 3) * 0.032, -0.03, z), 4.0, vari, f)
		var rivit := PackedStringArray()  # sarakkeen päivät; ensimmäisellä viikolla on vain la ja su
		for pv in range(k - 4 if k >= 5 else k + 3, 31, 7):
			rivit.append(str(pv))
		Kyltit.teksti(n, "\n".join(rivit), Vector3((k - 3) * 0.032, -0.03 - vali * (6 - rivit.size() + (rivit.size() - 1) / 2.0), z), 4.0, vari, f)


static func tee() -> Node3D:
	var root := Node3D.new()
	root.name = "Huussi"
	var puna := K.puu(PUNA, 1, 0.9)
	var puna_v := K.puu(PUNA.lightened(0.07), 1, 0.9)
	var valko := K.puu(VALKO, 1, 0.8)
	var puu := K.puu(PUU, 1, 0.7)
	var puu_x := K.puu(PUU, 0, 0.7)
	var tumma := K.puu(PUU.darkened(0.25), 0, 0.8)
	var sisa := [K.puu(PUU, 1, 0.8), K.puu(PUU.darkened(0.08), 1, 0.8), K.puu(PUU.lightened(0.07), 1, 0.8), K.puu(PUU.darkened(0.15), 1, 0.85)]
	var hw := W / 2.0
	var sis := hw - T  # sisäpinta
	# Lattia ja kynnys.
	for i in 9:
		_osa(root, B.boxm(Vector3(0.136, 0.03, W - 2.0 * T)), Vector3(-0.56 + i * 0.14, LATTIA - 0.015, 0), K.puu(PUU.darkened(0.12 + 0.04 * (i % 3)), 2, 0.8))
	_osa(root, B.boxm(Vector3(W, 0.04, W)), Vector3(0, 0.02, 0), B.mat(Color(0.3, 0.27, 0.24)))
	_osa(root, B.boxm(Vector3(OVI_W + 0.2, 0.05, 0.3)), Vector3(0, 0.025, hw + 0.15), K.puu(PUU.darkened(0.2), 0, 0.9))  # porraslauta
	# Seinät: jokainen omana ryhmänään (pelin kamera piilottaa edestä ja oikealta). Ulkopinta punamultaa, sisäpinta
	# paljasta harmaantunutta lautaa ja vaakajuoksut.
	var seinat := {}
	for nimi: String in ["taka", "vasen", "oikea", "etu"]:
		var s := Node3D.new()
		s.name = "Seina_" + nimi
		root.add_child(s)
		seinat[nimi] = s
		match nimi:
			"taka":
				s.position = Vector3(0, 0, -hw + T / 2.0)
			"etu":
				s.position = Vector3(0, 0, hw - T / 2.0)
				s.rotation.y = PI
			"vasen":
				s.position = Vector3(-hw + T / 2.0, 0, 0)
				s.rotation.y = PI / 2.0
			"oikea":
				s.position = Vector3(hw - T / 2.0, 0, 0)
				s.rotation.y = -PI / 2.0
		# Seinän paikallinen -Z on ulkopuoli, +Z sisäpuoli.
		if nimi == "etu":
			var sivu := (W - OVI_W) / 2.0
			_laudat(s, sivu, H, 0.0, puna, 0.0, -hw + sivu / 2.0, sisa)
			_laudat(s, sivu, H, 0.0, puna, 0.0, hw - sivu / 2.0, sisa)
			_laudat(s, OVI_W, H - OVI_H - LATTIA, OVI_H + LATTIA, puna, 0.0, 0.0, sisa)
			for sx: float in [-1.0, 1.0]:
				_osa(s, B.boxm(Vector3(0.07, OVI_H + 0.07, 0.012)), Vector3(sx * (OVI_W / 2.0 + 0.035), LATTIA + OVI_H / 2.0 + 0.035, -T / 2.0 - 0.006), valko)
				_osa(s, B.boxm(Vector3(0.045, OVI_H, 0.045)), Vector3(sx * (OVI_W / 2.0 + 0.023), LATTIA + OVI_H / 2.0, T / 2.0 + 0.0225), tumma)  # karmitolpat
			_osa(s, B.boxm(Vector3(OVI_W + 0.09, 0.045, 0.045)), Vector3(0, LATTIA + OVI_H + 0.0225, T / 2.0 + 0.0225), tumma)
			_osa(s, B.boxm(Vector3(OVI_W + 0.14, 0.07, 0.012)), Vector3(0, LATTIA + OVI_H + 0.035, -T / 2.0 - 0.006), K.puu(VALKO, 0, 0.8))
		else:
			_laudat(s, W, H, 0.0, puna, 0.0, 0.0, sisa)
			for y: float in [1.12, 1.78]:  # alempi juoksu pystyyn nostetun kannen yläpuolella
				_osa(s, B.boxm(Vector3(W - 2.0 * T, 0.07, 0.04)), Vector3(0, y, T / 2.0 + 0.026), tumma)
		# Päätykolmio harjan alla edessä ja takana.
		if nimi == "etu" or nimi == "taka":
			var pk := PrismMesh.new()
			pk.size = Vector3(W, HARJA, T)
			_osa(s, pk, Vector3(0, H + HARJA / 2.0, 0), puna)
			var pk2 := PrismMesh.new()
			pk2.size = Vector3(W - 0.06, HARJA - 0.02, 0.004)
			_osa(s, pk2, Vector3(0, H + HARJA / 2.0 - 0.01, T / 2.0 + 0.002), sisa[1])
			_osa(s, B.boxm(Vector3(W - 2.0 * T, 0.07, 0.04)), Vector3(0, H - 0.035, T / 2.0 + 0.026), tumma)  # yläjuoksu
	var nurkat := {}
	for sx: float in [-1.0, 1.0]:  # valkoiset nurkkalaudat
		for sz: float in [-1.0, 1.0]:
			var n := _osa(root, B.boxm(Vector3(0.075, H, 0.075)), Vector3(sx * (hw - 0.02), H / 2.0, sz * (hw - 0.02)), valko)
			nurkat["%s_%s" % ["etu" if sz > 0.0 else "taka", "oikea" if sx > 0.0 else "vasen"]] = n
	# Takaluukku (sanko otetaan tästä) ja sen kahva.
	_osa(root, B.boxm(Vector3(0.7, 0.45, 0.02)), Vector3(0, 0.3, -hw - 0.012), K.puu(PUNA.darkened(0.15), 0, 0.9))
	_osa(root, B.boxm(Vector3(0.12, 0.04, 0.03)), Vector3(0, 0.45, -hw - 0.035), valko)
	for sx: float in [-1.0, 1.0]:
		_osa(root, B.boxm(Vector3(0.04, 0.1, 0.008)), Vector3(sx * 0.25, 0.53, -hw - 0.024), B.mat(Color(0.15, 0.15, 0.16)))
	# Harjakatto: kaksi lapetta (aluslaudat ja huopa), räystäät seinien yli ja harjalauta.
	var katto := Node3D.new()
	katto.name = "Katto"
	root.add_child(katto)
	var lape := sqrt(pow(hw + 0.15, 2.0) + pow(HARJA * (hw + 0.15) / hw, 2.0))
	var kulma := rad_to_deg(atan2(HARJA, hw))
	for sx: float in [-1.0, 1.0]:
		var l := Node3D.new()
		l.position = Vector3(sx * (hw + 0.15) / 2.0, H + HARJA * (1.0 - (hw + 0.15) / (2.0 * hw)), 0)
		l.rotation_degrees.z = -sx * kulma
		katto.add_child(l)
		_osa(l, B.boxm(Vector3(lape, 0.02, W + 0.3)), Vector3(0, 0.01, 0), K.puu(PUU.darkened(0.1), 2, 0.8))
		_osa(l, B.boxm(Vector3(lape + 0.02, 0.008, W + 0.32)), Vector3(0, 0.025, 0), B.mat(Color(0.17, 0.17, 0.19)))
		for sz: float in [-1.0, 1.0]:  # valkoiset otsalaudat päädyissä ja kattotuolit sisällä
			_osa(l, B.boxm(Vector3(lape, 0.07, 0.016)), Vector3(0, -0.012, sz * (W / 2.0 + 0.15)), K.puu(VALKO, 0, 0.8))
			_osa(l, B.boxm(Vector3(lape - 0.2, 0.06, 0.04)), Vector3(-sx * 0.06, -0.03, sz * 0.36), tumma)
		for k in 4:  # kolmiorimat huovan päällä harjalta räystäälle
			_osa(l, B.boxm(Vector3(lape + 0.02, 0.014, 0.026)), Vector3(0, 0.036, -0.6 + k * 0.4), B.mat(Color(0.13, 0.13, 0.15)))
		_osa(l, B.boxm(Vector3(0.012, 0.03, W + 0.32)), Vector3(sx * (lape / 2.0 + 0.012), 0.012, 0), B.mat(Color(0.2, 0.2, 0.22)))  # räystäspelti
	_osa(katto, B.boxm(Vector3(0.09, 0.012, W + 0.32)), Vector3(0, H + HARJA + 0.035, 0), B.mat(Color(0.14, 0.14, 0.16)))
	_osa(katto, B.boxm(Vector3(0.05, 0.09, W - 2.0 * T)), Vector3(0, H + HARJA - 0.07, 0), tumma)  # harjapuu
	# Tuuletusputki penkin alta takanurkassa katon läpi, hattu päässä.
	var putki := K.emali(Color(0.42, 0.44, 0.46))
	putki.roughness = 0.6
	var tp := Vector3(-0.555, 0.0, -0.555)
	_osa(root, B.cyl(0.0375, 0.0375, 2.7 - PENKKI_Y + 0.1, 14), tp + Vector3(0, (2.7 + PENKKI_Y - 0.1) / 2.0, 0), putki).name = "Tuuletusputki"
	_osa(root, B.cyl(0.045, 0.045, 0.03, 14), tp + Vector3(0, PENKKI_Y + 0.015, 0), putki)
	_osa(root, B.cyl(0.01, 0.07, 0.04, 14), tp + Vector3(0, 2.75, 0), putki)
	for k in 3:
		_osa(root, B.boxm(Vector3(0.006, 0.05, 0.006)), tp + Vector3(0.03 * cos(k * TAU / 3.0), 2.715, 0.03 * sin(k * TAU / 3.0)), putki)
	_osa(root, B.cyl(0.06, 0.07, 0.012, 14), tp + Vector3(0, H + HARJA * (1.0 - absf(tp.x) / hw) + 0.045, 0), B.mat(Color(0.1, 0.1, 0.11)),
		Vector3(0, 0, -kulma))  # läpiviennin kumi
	# Ovi (sarana vasemmassa reunassa -X): pystylaudat, sisäpuolella Z-tuki, sydän ja hakanen.
	var ovi := Node3D.new()
	ovi.name = "Ovi"
	ovi.position = Vector3(-OVI_W / 2.0, LATTIA, hw - T / 2.0)
	root.add_child(ovi)
	var lev := OVI_W - 0.012
	for i in 7:
		_osa(ovi, B.boxm(Vector3(lev / 7.0 - 0.003, OVI_H - 0.01, 0.02)), Vector3(0.006 + lev / 7.0 * (i + 0.5), OVI_H / 2.0, 0), puna_v)
	for y: float in [0.28, OVI_H - 0.28]:
		_osa(ovi, B.boxm(Vector3(lev - 0.04, 0.09, 0.018)), Vector3(OVI_W / 2.0, y, -0.019), puu_x)
	var vino := _osa(ovi, B.boxm(Vector3(1.42, 0.085, 0.018)), Vector3(OVI_W / 2.0, OVI_H / 2.0, -0.019), puu_x)
	vino.rotation.z = atan2(OVI_H - 0.56, lev - 0.1)
	var musta := B.unshaded(Color(0.03, 0.025, 0.02))
	_osa(ovi, sydan(0.15), Vector3(OVI_W / 2.0, 1.52, 0.0108), musta)
	var valo := B.unshaded(Color(1.0, 0.96, 0.82))
	_osa(ovi, sydan(0.15), Vector3(OVI_W / 2.0, 1.52, -0.0108), valo, Vector3(0, 180, 0))
	_osa(ovi, B.boxm(Vector3(0.1, 0.04, 0.03)), Vector3(OVI_W - 0.06, 0.92, 0.024), valko)  # hakanen ulkona
	_osa(ovi, B.cyl(0.012, 0.012, 0.03, 8), Vector3(OVI_W - 0.1, 0.92, 0.024), B.mat(Color(0.2, 0.2, 0.21)), Vector3(90, 0, 0))
	K.putkiketju(ovi, [Vector3(OVI_W - 0.03, 1.0, -0.03), Vector3(OVI_W - 0.06, 0.97, -0.034), Vector3(OVI_W - 0.14, 0.97, -0.034)], 0.003,
		K.rosteri(Color(0.4, 0.4, 0.42)))  # haka sisäpuolella
	K.putkiketju(ovi, [Vector3(OVI_W - 0.09, 1.02, 0.012), Vector3(OVI_W - 0.09, 1.02, 0.05), Vector3(OVI_W - 0.09, 1.14, 0.05),
		Vector3(OVI_W - 0.09, 1.14, 0.012)], 0.006, B.mat(Color(0.1, 0.1, 0.11)))  # takorautavedin
	for y: float in [0.3, OVI_H - 0.3]:  # saranat
		_osa(ovi, B.boxm(Vector3(0.16, 0.035, 0.006)), Vector3(0.07, y, 0.013), B.mat(Color(0.12, 0.12, 0.13)))
	# Oven sydämestä tuleva valoläikkä sisään.
	var sp := SpotLight3D.new()
	sp.name = "Sydanvalo"
	sp.position = Vector3(0, LATTIA + 1.52, hw - 0.03)
	sp.rotation_degrees = Vector3(-24, 0, 0)  # sisään (-Z) ja alaviistoon
	sp.spot_angle = 17.0
	sp.spot_range = 2.6
	sp.light_energy = 5.0
	sp.light_color = Color(1.0, 0.9, 0.7)
	sp.light_projector = sydankuva()
	sp.shadow_enabled = false
	root.add_child(sp)
	# Penkki: etulaudat, kansilauta reikineen, etulista ja pimeä alusta sankoineen.
	var pz := -sis + PENKKI_D  # penkin etureuna
	var hz := -sis + PENKKI_D / 2.0 + 0.03  # reiän keskikohta: kansi mahtuu pystyyn renkaan ja takaseinän väliin
	for i in 3:
		_osa(root, B.boxm(Vector3(2.0 * sis, (PENKKI_Y - LATTIA) / 3.0 - 0.004, 0.022)),
			Vector3(0, LATTIA + (PENKKI_Y - LATTIA) / 3.0 * (i + 0.5), pz - 0.011), K.puu(PUU.darkened(0.04 * i), 0, 0.7))
	var kansilauta := _osa(root, reikalevy(2.0 * sis, PENKKI_D, hz - (pz - PENKKI_D / 2.0), AUKKO.x + 0.008, AUKKO.y + 0.008, 0.03),
		Vector3(0, PENKKI_Y, pz - PENKKI_D / 2.0), K.puu(PUU.lightened(0.08), 0, 0.6))
	kansilauta.name = "Kansilauta"
	_osa(root, B.boxm(Vector3(2.0 * sis, 0.034, 0.024)), Vector3(0, PENKKI_Y - 0.017, pz + 0.012), K.puu(PUU.lightened(0.04), 0, 0.6))
	for sx: float in [-1.0, 1.0]:  # penkin päädyt: näkyvät, kun kamera piilottaa sivuseinän
		_osa(root, B.boxm(Vector3(0.02, PENKKI_Y - LATTIA - 0.002, PENKKI_D - 0.024)), Vector3(sx * (sis - 0.011), (PENKKI_Y + LATTIA - 0.002) / 2.0, pz - PENKKI_D / 2.0 - 0.012),
			K.puu(PUU.darkened(0.06), 2, 0.7))
	_osa(root, B.boxm(Vector3(2.0 * sis - 0.05, 0.01, PENKKI_D - 0.03)), Vector3(0, PENKKI_Y - 0.2, pz - PENKKI_D / 2.0), musta)
	_osa(root, Pontto.sorvi([[PENKKI_Y - 0.19, 0.2, 0.2], [PENKKI_Y - 0.05, 0.215, 0.215], [PENKKI_Y - 0.045, 0.2, 0.2], [PENKKI_Y - 0.17, 0.19, 0.19]], 20),
		Vector3(0, 0, hz), K.emali(Color(0.12, 0.2, 0.14)))  # sangon yläreuna reiän alla
	var sisus := _osa(root, Pontto.levy(0.19, 0.19, 20), Vector3(0, PENKKI_Y - 0.17, hz), B.mat(Color(0.13, 0.09, 0.05)))
	sisus.name = "Sisus"
	# Styroksirengas reiän päällä ja pystyyn nostettu puukansi nuppeineen (nojaa takaseinään).
	var styroksi := B.mat(Color(0.93, 0.94, 0.95))
	styroksi.roughness = 1.0
	_osa(root, Pontto.sorvi([[PENKKI_Y, 0.184, 0.204], [PENKKI_Y + 0.02, ULKO.x, ULKO.y], [RENGAS_Y - 0.008, 0.184, 0.204], [RENGAS_Y, 0.165, 0.185],
		[RENGAS_Y, 0.125, 0.145], [RENGAS_Y - 0.012, 0.104, 0.124], [PENKKI_Y + 0.012, AUKKO.x, AUKKO.y], [PENKKI_Y, 0.103, 0.123]]),
		Vector3(0, 0, hz), styroksi).name = "Rengas"
	root.get_node("Rengas").set_meta("pehmea", true)  # styroksi ja pakara joustavat: istuja painuu renkaaseen 2–3 cm (Elastic.sink)
	var kansi := Node3D.new()
	kansi.name = "Kansi"
	kansi.position = Vector3(0, RENGAS_Y + 0.004, hz - ULKO.y - 0.012)
	kansi.rotation_degrees.x = -94.0  # nojaa taakse: nuppi jää 1 cm irti takaseinästä
	root.add_child(kansi)
	_osa(kansi, Pontto.sorvi([[0.0, 0.001, 0.001], [0.0, 0.2, 0.22], [0.004, 0.205, 0.225], [0.016, 0.205, 0.225], [0.02, 0.2, 0.22], [0.02, 0.001, 0.001]]),
		Vector3(0, 0, ULKO.y + 0.012), K.puu(PUU.lightened(0.12), 0, 0.5))
	_osa(kansi, B.cyl(0.02, 0.014, 0.028, 12), Vector3(0, 0.034, ULKO.y + 0.012), K.puu(PUU.darkened(0.2), 1, 0.5))
	# Kuivikeämpäri ja kauha penkillä vasemmalla, lehtipino oikealla.
	var amp := Node3D.new()
	amp.position = Vector3(-0.46, PENKKI_Y, -0.42)  # takanurkassa: istujan kyynärpää (x -0,35, z -0,24) mahtuu ämpärin eteen
	root.add_child(amp)
	_osa(amp, Pontto.sorvi([[0.0, 0.085, 0.085], [0.19, 0.11, 0.11], [0.2, 0.114, 0.114], [0.2, 0.104, 0.104], [0.012, 0.08, 0.08], [0.01, 0.001, 0.001]], 18),
		Vector3.ZERO, K.emali(Color(0.78, 0.8, 0.82)))
	_osa(amp, Pontto.levy(0.1, 0.1, 18), Vector3(0, 0.15, 0), B.mat(Color(0.3, 0.2, 0.12)))  # turve
	for k in 7:  # turpeen kokkareet
		_osa(amp, B.sphere(0.018, 6), Vector3(0.06 * cos(k * 2.3), 0.152, 0.06 * sin(k * 2.3)), B.mat(Color(0.26, 0.17, 0.1)))
	_osa(amp, B.cyl(0.008, 0.008, 0.2, 8), Vector3(0.05, 0.23, 0.02), K.puu(PUU, 1, 0.5), Vector3(0, 0, -24))  # kauhan varsi
	_osa(amp, B.cyl(0.035, 0.03, 0.05, 10), Vector3(0.012, 0.15, 0.02), K.rosteri(), Vector3(0, 0, -24))
	var lehdet := Node3D.new()
	lehdet.position = Vector3(0.41, PENKKI_Y, -0.33)
	lehdet.rotation_degrees.y = 12.0
	root.add_child(lehdet)
	for k in 4:
		var kansiv: Color = [Color(0.85, 0.2, 0.15), Color(0.2, 0.4, 0.7), Color(0.95, 0.8, 0.2), Color(0.3, 0.6, 0.35)][k]
		var l := _osa(lehdet, B.boxm(Vector3(0.21, 0.006, 0.285)), Vector3(0.006 * sin(k * 1.9), 0.004 + k * 0.007, 0.005 * cos(k * 2.7)), K.pahvi(kansiv),
			Vector3(0, 4.0 * sin(k * 3.1), 0))
		if k == 3:  # päällimmäisen kansi: otsikkopalkki ja kuva
			_osa(l, B.boxm(Vector3(0.19, 0.001, 0.05)), Vector3(0, 0.0036, -0.1), B.mat(Color(0.97, 0.95, 0.85)))
			_osa(l, B.boxm(Vector3(0.17, 0.001, 0.15)), Vector3(0, 0.0036, 0.03), B.mat(Color(0.55, 0.72, 0.85)))
			_osa(l, B.boxm(Vector3(0.09, 0.0012, 0.035)), Vector3(0.01, 0.0038, 0.05), B.mat(Color(0.5, 0.55, 0.5)))  # kala kannessa
	# Paperirulla puutapissa vasemmalla seinällä (istujan oikea käsi) ja vararulla penkillä.
	var tappi := Node3D.new()
	tappi.name = "Paperiteline"
	tappi.position = Vector3(-sis + 0.01, LATTIA + 0.98, pz + 0.06)
	root.add_child(tappi)
	_osa(tappi, B.boxm(Vector3(0.02, 0.1, 0.1)), Vector3(0, 0, 0), K.puu(PUU.darkened(0.15), 1, 0.6))
	_osa(tappi, B.cyl(0.011, 0.011, 0.16, 10), Vector3(0.08, 0, 0), K.puu(PUU.lightened(0.1), 0, 0.5), Vector3(0, 0, 90))
	var rulla := Node3D.new()
	rulla.name = "Rulla"
	rulla.position = Vector3(0.085, 0, 0)
	tappi.add_child(rulla)
	rulla.add_child(Pontto.rullamalli(0.055))
	var liuska := Node3D.new()  # rullasta roikkuva paperin pää (scale.y = pituus), huoneen puolella
	liuska.name = "Liuska"
	liuska.position = Vector3(0.085, 0, 0.055)
	liuska.scale.y = 0.11
	tappi.add_child(liuska)
	var paperi := B.mat(Color(0.97, 0.96, 0.93))
	paperi.roughness = 1.0
	paperi.cull_mode = BaseMaterial3D.CULL_DISABLED
	_osa(liuska, B.boxm(Vector3(0.098, 1.0, 0.0008)), Vector3(0, -0.5, 0), paperi)
	var vara := Pontto.rullamalli(0.055)
	vara.position = Vector3(-0.34, PENKKI_Y + 0.05, -0.53)
	vara.rotation_degrees = Vector3(0, 0, 90)
	root.add_child(vara)
	# Kalenteri takaseinällä, kärpäspaperi katosta ja hämähäkinseitti nurkassa.
	_kalenteri(root, Vector3(0.3, 1.42, -sis + 0.052))
	# Kärpäslätkä naulassa takaseinällä.
	var latka := Node3D.new()
	latka.name = "Karpaslatka"
	latka.position = Vector3(-0.2, 1.62, -sis + 0.012)
	latka.rotation_degrees.z = 7.0
	root.add_child(latka)
	var punamuovi := K.emali(Color(0.8, 0.15, 0.12))
	punamuovi.roughness = 0.5
	_osa(latka, B.cyl(0.004, 0.004, 0.012, 6), Vector3(0, 0, 0.004), B.mat(Color(0.3, 0.3, 0.32)), Vector3(90, 0, 0))
	_osa(latka, B.boxm(Vector3(0.012, 0.3, 0.004)), Vector3(0, -0.16, 0.004), punamuovi)
	_osa(latka, B.boxm(Vector3(0.022, 0.05, 0.004)), Vector3(0, -0.012, 0.004), punamuovi)
	for k in 6:
		_osa(latka, B.boxm(Vector3(0.1, 0.004, 0.003)), Vector3(0, -0.32 - k * 0.022, 0.004), punamuovi)
		_osa(latka, B.boxm(Vector3(0.004, 0.118, 0.003)), Vector3(-0.048 + k * 0.0192, -0.375, 0.004), punamuovi)
	# Pikkuhylly vasemmalla seinällä: kynttilälyhty ja tulitikkuaski.
	var hy := Vector3(-sis + 0.065, 1.42, -0.3)
	_osa(root, B.boxm(Vector3(0.12, 0.018, 0.3)), hy, K.puu(PUU.lightened(0.05), 2, 0.6))
	for sz: float in [-1.0, 1.0]:
		_osa(root, B.boxm(Vector3(0.1, 0.1, 0.016)), hy + Vector3(-0.005, -0.055, sz * 0.12), tumma)
	var lyhty := Node3D.new()
	lyhty.position = hy + Vector3(0, 0.009, -0.06)
	root.add_child(lyhty)
	var pelti := K.rosteri(Color(0.2, 0.22, 0.2))
	_osa(lyhty, B.cyl(0.04, 0.042, 0.016, 12), Vector3(0, 0.008, 0), pelti)
	_osa(lyhty, B.cyl(0.036, 0.036, 0.1, 12), Vector3(0, 0.066, 0), K.lasi(Color(0.9, 0.95, 1.0), 0.25))
	_osa(lyhty, B.cyl(0.016, 0.016, 0.05, 10), Vector3(0, 0.041, 0), B.mat(Color(0.93, 0.9, 0.8)))  # kynttilä
	_osa(lyhty, B.cyl(0.0015, 0.0015, 0.012, 4), Vector3(0, 0.072, 0), B.mat(Color(0.1, 0.1, 0.1)))
	_osa(lyhty, B.cyl(0.012, 0.04, 0.03, 12), Vector3(0, 0.131, 0), pelti)
	K.putkiketju(lyhty, [Vector3(0.038, 0.12, 0), Vector3(0.03, 0.19, 0), Vector3(-0.03, 0.19, 0), Vector3(-0.038, 0.12, 0)], 0.002, pelti, 4)
	_osa(root, B.boxm(Vector3(0.036, 0.014, 0.052)), hy + Vector3(0.01, 0.016, 0.07), K.pahvi(Color(0.85, 0.75, 0.2)), Vector3(0, 20, 0))
	_osa(root, B.boxm(Vector3(0.0365, 0.012, 0.03)), hy + Vector3(0.01, 0.016, 0.07), K.pahvi(Color(0.75, 0.15, 0.12)), Vector3(0, 20, 0))
	var liima := B.mat(Color(0.75, 0.55, 0.15, 0.85))
	liima.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	liima.roughness = 0.2
	for k in 6:
		_osa(root, B.boxm(Vector3(0.032, 0.085, 0.002)), Vector3(-0.3, H - 0.08 - k * 0.083, 0.15), liima, Vector3(0, k * 34.0, 0))
	for k in 9:
		_osa(root, B.sphere(0.005, 5), Vector3(-0.3 + 0.012 * sin(k * 2.1), H - 0.1 - k * 0.05, 0.15 + 0.01 * cos(k * 1.7)), B.mat(Color(0.05, 0.05, 0.05)))
	_osa(root, B.cyl(0.02, 0.02, 0.03, 10), Vector3(-0.3, H - 0.025, 0.15), K.pahvi(Color(0.8, 0.2, 0.15)))
	var seitti := B.unshaded(Color(0.95, 0.95, 0.95, 0.5))
	seitti.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var nurkka := Vector3(-sis + 0.01, H - 0.02, -sis + 0.05)
	var sateet := [Vector3(0.36, 0, 0), Vector3(0.3, -0.18, 0), Vector3(0.18, -0.3, 0), Vector3(0, -0.36, 0)]
	for d: Vector3 in sateet:
		K.putki(root, nurkka, nurkka + d, 0.0012, seitti, 4)
	for r: float in [0.35, 0.62, 0.88]:
		for k in sateet.size() - 1:
			K.putki(root, nurkka + sateet[k] * r, nurkka + sateet[k + 1] * r, 0.001, seitti, 4)
	# Törmäys kuten ennen: umpinainen koppi.
	var body := StaticBody3D.new()
	body.add_child(B.box_shape(Vector3(W, H, W), Vector3(0, H / 2.0, 0)))
	root.add_child(body)
	root.set_meta("wc", {
		"aukko": Vector3(0, RENGAS_Y, hz), "a": AUKKO.x, "b": AUKKO.y, "ulko_a": ULKO.x, "ulko_b": ULKO.y,
		"vesi_y": PENKKI_Y - 0.17, "vesi_a": 0.19, "vesi_b": 0.19, "taka_z": kansi.position.z + 0.03, "taka_y": RENGAS_Y + 0.44,
		"taka_a": 0.21, "vesi": null, "huuhtelu": false, "lattia": LATTIA, "penkki": Rect2(-sis, -sis, 2.0 * sis, PENKKI_D),
		"penkki_y": PENKKI_Y, "kansi": kansi, "rulla": rulla, "rulla_sade": 0.055, "seinat": seinat, "nurkat": nurkat, "ovi": ovi, "katto": katto, "sydanvalo": sp,
		"reuna_y": RENGAS_Y, "sisa_a": AUKKO.x, "sisa_b": AUKKO.y, "etu": pz - hz, "kamera_z": 3.6, "kamera_x": 3.4, "kamera_istuen_x": Vector2(0.1, 0.42), "kamera_fov": 42.0, "kamera_taka": -0.1, "paperi": tappi,
		"solids": [[Transform3D(Basis(), Vector3(0, RENGAS_Y - 0.02, hz)), "cyl", Vector3(ULKO.x, 0.04, 0)],
			[Transform3D(Basis(), Vector3(0, PENKKI_Y / 2.0, pz - PENKKI_D / 2.0)), "box", Vector3(2.0 * sis, PENKKI_Y, PENKKI_D)],
			[Transform3D(Basis(), Vector3(0, H / 2.0, -hw)), "box", Vector3(W, H, 0.06)],
			[Transform3D(Basis(), Vector3(0, LATTIA / 2.0, 0)), "box", Vector3(W, LATTIA, W)]]})
	return root
