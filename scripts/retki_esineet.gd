extends RefCounted
## Retkipaikkojen (retki_*.gd) rakennelmat ja esineet (V-762): harjateltta, asuntovaunu, piknikpöytä, nuotiopaikka, puomi, hirsimökki,
## rimalaudoitettu kioski ja Pyhäkosken voimalaitos. Kaikki lisäävät osat annettuun solmuun; juuri on maassa (y = 0) ja etu +Z,
## ellei toisin sanota.

const B := preload("res://scripts/build.gd")
const S := preload("res://scripts/sisustus.gd")
const K := preload("res://scripts/kalusteet.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Hirsi := preload("res://scripts/hirsi.gd")
const Lavaste := preload("res://scripts/alkulavaste.gd")
const RetkiMaasto := preload("res://scripts/retki_maasto.gd")

const PUU := Color(0.52, 0.37, 0.22)
const LASI := Color(0.16, 0.22, 0.27)


static func juuri(isa: Node3D, nimi: String, p: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = nimi
	n.position = p
	n.rotation.y = yaw
	isa.add_child(n)
	return n


## Törmäyslaatikko: keskipiste ja koko juuren avaruudessa.
static func este(p: Node3D, koko: Vector3, keski: Vector3) -> void:
	var b := StaticBody3D.new()
	b.position = keski
	b.add_child(B.box_shape(koko))
	p.add_child(b)


## Jaloilla seisova kyltti kiinteäksi: kävelijä ei mene levyn läpi eikä jää sen sisään.
static func kyltti_este(p: Node3D, kyltti: Node3D) -> void:
	var w: float = float(kyltti.get_meta("width")) * kyltti.scale.x
	este(p, Vector3(w, kyltti.position.y + 0.3, 0.14), Vector3(kyltti.position.x, (kyltti.position.y + 0.3) / 2.0, kyltti.position.z - 0.06))


## Kaksipuolinen kangas pisteruudukosta (rivit samanpituisia). varjo(i, j) -> kirkkaus 0..1.
static func kangas(p: Node3D, g: Array, vari: Color, varjo := Callable()) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: int = (g[0] as PackedVector3Array).size()
	for i in g.size():
		for j in w:
			st.set_color(vari * (float(varjo.call(i, j)) if varjo.is_valid() else 1.0))
			st.add_vertex(g[i][j])
	for i in g.size() - 1:
		for j in w - 1:
			var k := i * w + j
			for t: int in [k, k + 1, k + w, k + 1, k + w + 1, k + w]:
				st.add_index(t)
	st.generate_normals()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.75
	m.backlight_enabled = true
	m.backlight = vari * 0.35
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	p.add_child(mi)
	return mi


# --- Leirintäalue -----------------------------------------------------------------------------------------------------

## Kahden hengen harjateltta: sisäteltta ja sen yllä pingotettu päällinen lipalla, kaaret, narut kiiloineen ja vetoketjuovi, jonka
## toinen lieve on auki. Ovi +Z:ssa.
static func teltta(isa: Node3D, p: Vector3, yaw := 0.0, vari := Color(0.85, 0.42, 0.12)) -> Node3D:
	var n := juuri(isa, "Teltta", p, yaw)
	var h := 1.22
	var w := 0.95
	var z0 := -1.25
	var z1 := 1.3
	var rivit := []
	for i in 15:  # päällinen: harja painuu keskeltä ja lappeet ovat koverat
		var t := i / 14.0
		var z := lerpf(z0, z1, t)
		var harja := h - 0.07 * sin(PI * t)
		var r := PackedVector3Array()
		for j in 17:
			var u := (j - 8) / 8.0
			var a := absf(u)
			var y := lerpf(harja, 0.07, a) - 0.075 * sin(PI * a) * (0.55 + 0.45 * sin(PI * t))
			r.append(Vector3(signf(u) * w * pow(a, 0.96), y, z + (0.12 * (1.0 - a) if i == 14 else 0.0)))
		rivit.append(r)
	kangas(n, rivit, vari, func(i: int, j: int) -> float:
		var sauma := 0.8 if i in [0, 7, 14] or j == 8 else 1.0
		return sauma * (0.78 + 0.22 * (1.0 - absf(j - 8) / 8.0)))
	var sisa := Color(0.93, 0.87, 0.7)
	for s: float in [-1.0, 1.0]:  # päädyt: takana umpi, edessä oviaukko, jonka vasen lieve on kääritty auki
		var z := z0 + 0.1 if s < 0.0 else z1 - 0.32
		var puoli := []
		for i in 7:
			var y := (h - 0.12) * i / 6.0
			var x := (w - 0.1) * (1.0 - y / (h - 0.12)) + 0.005
			var r := PackedVector3Array()
			for j in 7:
				r.append(Vector3(lerpf(-x, x, j / 6.0) if s < 0.0 else lerpf(0.0, x, j / 6.0), y + 0.02, z + 0.02 * sin(j * 1.3) * (1.0 - y)))
			puoli.append(r)
		kangas(n, puoli, vari.darkened(0.12) if s < 0.0 else sisa)
	var lieve := []
	for i in 7:  # käärö harjalta vasempaan alakulmaan
		var y := (h - 0.14) * i / 6.0
		var x := -(w - 0.1) * (1.0 - y / (h - 0.12))
		var r := PackedVector3Array()
		for j in 4:
			r.append(Vector3(x + 0.05 * j, y + 0.02, z1 - 0.32 + 0.045 * sin(PI * j / 3.0)))
		lieve.append(r)
	kangas(n, lieve, sisa.darkened(0.1))
	S.laatikko(n, Vector3(w * 1.86, 0.02, z1 - z0 - 0.3), Vector3(0, 0.012, (z0 + z1) / 2.0 - 0.1), B.mat(Color(0.12, 0.2, 0.3)))  # pohjakangas
	S.osa(n, S.pehmuste(Vector3(0.62, 0.12, 1.7), 0.06, 0.02), Vector3(-0.33, 0.09, -0.15), K.kangas(Color(0.14, 0.24, 0.46), 0, Color(0.2, 0.3, 0.5), Color(0.1, 0.15, 0.3)))  # makuupussi
	S.osa(n, S.pehmuste(Vector3(0.4, 0.1, 0.26), 0.05, 0.02), Vector3(-0.33, 0.17, -0.85), B.mat(Color(0.85, 0.82, 0.74)))
	var naru := B.mat(Color(0.9, 0.9, 0.82))
	var metalli := K.rosteri(Color(0.62, 0.63, 0.65))
	for z: float in [z0 + 0.02, z1 + 0.1]:
		S.osa(n, B.cyl(0.011, 0.011, h + 0.02, 8), Vector3(0, (h + 0.02) / 2.0, z), metalli)
		var ulos := signf(z)
		K.putki(n, Vector3(0, h, z), Vector3(0, 0.02, z + ulos * 0.85), 0.004, naru, 5)
		K.putki(n, Vector3(0.02, 0.09, z + ulos * 0.82), Vector3(-0.01, -0.04, z + ulos * 0.9), 0.007, metalli, 6)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var z := lerpf(z0 + 0.1, z1 - 0.1, i / 3.0)
			K.putki(n, Vector3(s * w * 0.97, 0.1, z), Vector3(s * (w + 0.22), 0.01, z), 0.0035, naru, 5)
			K.putki(n, Vector3(s * (w + 0.2), 0.07, z), Vector3(s * (w + 0.25), -0.04, z), 0.007, metalli, 6)
	este(n, Vector3(1.7, 1.0, 2.4), Vector3(0, 0.5, 0))
	return n


## Asuntovaunu 4,4 m (80-luvun mallia): pyöristetty valkoinen kori, ruskeat raidat, tummennetut ikkunat, ovi oikealla kyljellä (+X),
## aisa ja kaasupullokotelo +Z:ssa, tukijalat alhaalla.
static func asuntovaunu(isa: Node3D, p: Vector3, yaw := 0.0) -> Node3D:
	var n := juuri(isa, "Asuntovaunu", p, yaw)
	var kori := K.emali(Color(0.93, 0.925, 0.89))
	var m := Muoto.new()
	var piiri := Muoto.pyorista([[Vector2(-2.2, 0.5), 0.1], [Vector2(-2.2, 2.35), 0.28], [Vector2(1.75, 2.42), 0.45], [Vector2(2.2, 1.45), 0.35], [Vector2(2.2, 0.5), 0.12]], 0.1, 6)
	m.levy(piiri, 1.03, 0.07, kori)
	m.solmu(n, "Kori")
	var lasi := K.lasi(LASI, 0.92)
	var kumi := B.mat(Color(0.05, 0.05, 0.055))
	var alu := K.rosteri(Color(0.75, 0.76, 0.78))
	for s: float in [-1.0, 1.0]:
		var x := s * 1.035
		for r: Array in [[1.02, 0.1, Color(0.42, 0.24, 0.12)], [0.9, 0.05, Color(0.78, 0.45, 0.16)]]:
			S.laatikko(n, Vector3(0.006, r[1], 4.18), Vector3(x, r[0], -0.02), B.mat(r[2]))
		for ik: Array in ([[-1.4, 0.95], [0.95, 1.05]] if s > 0.0 else [[-1.35, 1.0], [0.0, 0.7], [1.15, 0.9]]):
			S.osa(n, S.pehmuste(Vector3(ik[1] + 0.06, 0.6, 0.02), 0.01), Vector3(x, 1.62, ik[0]), kumi, Vector3(0, 90, 0))
			S.osa(n, S.pehmuste(Vector3(ik[1], 0.54, 0.03), 0.014), Vector3(x + s * 0.006, 1.62, ik[0]), lasi, Vector3(0, 90, 0))
			S.laatikko(n, Vector3(0.012, 0.02, ik[1] * 0.9), Vector3(x + s * 0.018, 1.9, ik[0]), alu)
		S.osa(n, B.cyl(0.3, 0.3, 0.17, 26), Vector3(s * 0.94, 0.3, -0.25), kumi, Vector3(0, 0, 90))
		S.osa(n, B.cyl(0.17, 0.17, 0.02, 20), Vector3(s * 1.03, 0.3, -0.25), alu, Vector3(0, 0, 90))
		m = Muoto.new()  # lokasuoja
		m.levy(Muoto.pyorista([Vector2(-0.64, 0.5), Vector2(-0.52, 0.72), Vector2(0.02, 0.72), Vector2(0.14, 0.5)], 0.1, 4), 0.02, 0.008, K.emali(Color(0.8, 0.79, 0.75)), s * 1.045)
		m.solmu(n)
		for z: float in [-1.95, 1.9]:
			K.putki(n, Vector3(s * 0.85, 0.52, z), Vector3(s * 0.85, 0.03, z + 0.12), 0.018, alu)
			S.laatikko(n, Vector3(0.14, 0.02, 0.12), Vector3(s * 0.85, 0.02, z + 0.12), alu)
		S.osa(n, S.pehmuste(Vector3(0.14, 0.3, 0.04), 0.01), Vector3(s * 0.86, 0.85, -2.21), K.emali(Color(0.62, 0.06, 0.05)))  # takavalot
	S.laatikko(n, Vector3(0.012, 1.72, 0.62), Vector3(1.036, 1.36, -0.25), K.emali(Color(0.86, 0.855, 0.82)))  # ovi ja askelma
	S.laatikko(n, Vector3(0.02, 0.05, 0.12), Vector3(1.05, 1.3, -0.02), kumi)
	S.laatikko(n, Vector3(0.36, 0.04, 0.5), Vector3(1.3, 0.24, -0.25), alu)
	for z: float in [-0.42, -0.08]:
		K.putki(n, Vector3(1.18, 0.23, z), Vector3(1.24, 0.0, z), 0.014, alu)
		K.putki(n, Vector3(1.42, 0.23, z), Vector3(1.38, 0.0, z), 0.014, alu)
	S.osa(n, S.pehmuste(Vector3(1.6, 0.55, 0.02), 0.01), Vector3(0, 1.72, 2.095), lasi, Vector3(-24, 0, 0))  # keulaikkuna
	S.osa(n, S.pehmuste(Vector3(1.5, 0.45, 0.5), 0.06), Vector3(0, 0.72, 2.42), kori)  # kaasupullokotelo
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(s * 0.7, 0.44, 2.2), Vector3(0, 0.44, 3.45), 0.035, alu)
	S.osa(n, B.sphere(0.06, 12), Vector3(0, 0.47, 3.48), alu)
	K.putki(n, Vector3(0.12, 0.7, 3.1), Vector3(0.12, 0.14, 3.1), 0.022, alu)
	S.osa(n, B.cyl(0.11, 0.11, 0.05, 16), Vector3(0.12, 0.11, 3.1), kumi, Vector3(0, 0, 90))
	S.osa(n, S.pehmuste(Vector3(0.5, 0.08, 0.5), 0.03), Vector3(0.1, 2.44, -0.5), K.lasi(Color(0.8, 0.85, 0.88), 0.8))  # kattoluukku
	este(n, Vector3(2.1, 2.2, 4.5), Vector3(0, 1.1, 0))
	este(n, Vector3(0.9, 0.9, 1.4), Vector3(0, 0.45, 2.9))
	return n


## Puinen retkipöytä kiinteine penkkeineen (pituus X, penkit ±Z).
static func piknikpoyta(isa: Node3D, p: Vector3, yaw := 0.0, c := Color(0.5, 0.4, 0.28)) -> Node3D:
	var n := juuri(isa, "Piknikpoyta", p, yaw)
	for i in 5:
		S.puu(n, Vector3(1.9, 0.04, 0.138), Vector3(0, 0.74, (i - 2) * 0.148), c.darkened(0.05 * (i % 2)))
	for s: float in [-1.0, 1.0]:
		for i in 2:
			S.puu(n, Vector3(1.9, 0.04, 0.135), Vector3(0, 0.44, s * (0.66 + i * 0.145)), c.darkened(0.04 + 0.05 * i))
		var x := s * 0.68
		S.puu(n, Vector3(0.045, 0.1, 1.66), Vector3(x, 0.37, 0), c.darkened(0.2))
		S.puu(n, Vector3(0.045, 0.1, 0.72), Vector3(x, 0.67, 0), c.darkened(0.2))
		for z: float in [-1.0, 1.0]:  # vinot jalat
			S.puu(n, Vector3(0.045, 0.84, 0.1), Vector3(x + 0.045, 0.36, z * 0.46), c.darkened(0.15), Vector3(-z * 28.0, 0, 0))
	este(n, Vector3(1.9, 0.75, 1.6), Vector3(0, 0.375, 0))
	return n


## Nuotiopaikka: kivikehä, hiiltyneet halot, tuhka, istuintukit ja pystytetty makkaratikku.
static func nuotiopaikka(isa: Node3D, p: Vector3, tukit := true) -> Node3D:
	var n := juuri(isa, "Nuotiopaikka", p)
	B.nuotiokivet(n, Vector3.ZERO, 0.46, 10)
	S.osa(n, B.cyl(0.3, 0.38, 0.05, 20), Vector3(0, 0.04, 0), B.mat(Color(0.36, 0.35, 0.33)))
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		S.osa(n, B.cyl(0.03, 0.038, 0.5, 8), Vector3(cos(a) * 0.1, 0.13, sin(a) * 0.1), B.mat(Color(0.07, 0.06, 0.055)), Vector3(58, 90.0 - rad_to_deg(a), 0))
	if tukit:
		for t: Array in [[Vector3(-1.5, 0.2, 0.1), 90.0, 1.5], [Vector3(0.3, 0.2, -1.45), 0.0, 1.7]]:
			var h := Hirsi.hirsi(n, t[2], t[0], Vector3(0, t[1], 90), 7 + int(t[2] * 10), 0.17)
			h.rotation = Vector3(0, deg_to_rad(t[1]), PI / 2.0)
	return n


## Portti: kaksi pylvästä ja nostopuomi raidoin ja vastapainoin. auki = puomi pystyssä. x0..x1 paikallisella X-akselilla.
static func puomi(isa: Node3D, p: Vector3, leveys: float, auki: bool, yaw := 0.0) -> Node3D:
	var n := juuri(isa, "Puomi", p, yaw)
	var tolppa := K.puu(Color(0.4, 0.29, 0.18), 1)
	for x: float in [0.0, leveys]:
		S.osa(n, B.cyl(0.08, 0.09, 1.1, 14), Vector3(x, 0.55, 0), tolppa)
		S.osa(n, B.cyl(0.03, 0.09, 0.06, 14), Vector3(x, 1.13, 0), tolppa)
	var varsi := juuri(n, "Varsi", Vector3(0, 0.98, 0.13))
	varsi.rotation.z = deg_to_rad(78.0) if auki else 0.0
	var pala := (leveys + 0.15) / 6.0
	for i in 6:
		S.osa(varsi, B.cyl(0.038, 0.038, pala, 12), Vector3((i + 0.5) * pala, 0, 0), K.emali(Color(0.88, 0.87, 0.82) if i % 2 == 0 else Color(0.72, 0.12, 0.09)), Vector3(0, 0, 90))
	S.osa(varsi, B.cyl(0.038, 0.038, 0.4, 12), Vector3(-0.2, 0, 0), K.emali(Color(0.88, 0.87, 0.82)), Vector3(0, 0, 90))
	S.laatikko(varsi, Vector3(0.24, 0.26, 0.16), Vector3(-0.44, 0, 0), B.mat(Color(0.45, 0.45, 0.44)))
	este(n, Vector3(0.2, 1.1, 0.2), Vector3(0, 0.55, 0))
	este(n, Vector3(0.2, 1.1, 0.2), Vector3(leveys, 0.55, 0))
	if not auki:
		este(n, Vector3(leveys, 0.3, 0.2), Vector3(leveys / 2.0, 0.95, 0.1))
	return n


# --- Rakennukset ------------------------------------------------------------------------------------------------------

## Hirsiseinä x- tai z-suunnassa a:sta b:hen: aukot = [[u0, u1, y0, y1], ...] matkana a:sta. Hirret katkeavat aukkoihin.
static func hirsiseina(n: Node3D, a: Vector3, b: Vector3, h: float, aukot := [], siemen := 1, yli := 0.22, nosto := 0.0) -> void:
	var pit := a.distance_to(b)
	var u := (b - a) / pit
	var kierto := Vector3(0, 0, PI / 2.0) if absf(u.x) > 0.5 else Vector3(PI / 2.0, 0, 0)
	var y := Hirsi.R + nosto
	var i := 0
	while y < h:
		var palat := [[-yli, pit + yli]]
		for w: Array in aukot:
			if y > float(w[2]) - 0.03 and y < float(w[3]) + 0.03:
				var uudet := []
				for q: Array in palat:
					if w[0] > q[0]:
						uudet.append([q[0], minf(q[1], w[0])])
					if w[1] < q[1]:
						uudet.append([maxf(q[0], w[1]), q[1]])
				palat = uudet
		for q: Array in palat:
			var l := float(q[1]) - float(q[0])
			if l < 0.06:
				continue
			var mi := Hirsi.hirsi(n, l, a + u * ((float(q[0]) + float(q[1])) / 2.0) + Vector3(0, y, 0), Vector3.ZERO, siemen + i)
			mi.rotation = kierto
		y += Hirsi.JAKO
		i += 1


## Hirsimökki: koko = (leveys x, räystäskorkeus, syvyys z), keskipiste juuressa. aukot: "etu" (+Z), "taka", "vasen", "oikea".
## katto: harja x-suunnassa, lappeet eteen ja taakse; kate = pystysaumapelti tai huopa. sisus = tumma sisäpuoli aukkojen taakse.
static func hirsimokki(isa: Node3D, p: Vector3, koko: Vector3, aukot := {}, kate := Color(0.2, 0.17, 0.15), nousu := 0.42, sisus := true) -> Node3D:
	var n := juuri(isa, "Hirsimokki", p)
	var hx := koko.x / 2.0
	var hz := koko.z / 2.0
	hirsiseina(n, Vector3(-hx, 0, hz), Vector3(hx, 0, hz), koko.y, aukot.get("etu", []), 3)
	hirsiseina(n, Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), koko.y, aukot.get("taka", []), 29)
	hirsiseina(n, Vector3(-hx, 0, hz), Vector3(-hx, 0, -hz), koko.y, aukot.get("vasen", []), 53, 0.22, Hirsi.JAKO / 2.0)
	hirsiseina(n, Vector3(hx, 0, hz), Vector3(hx, 0, -hz), koko.y, aukot.get("oikea", []), 71, 0.22, Hirsi.JAKO / 2.0)
	if sisus:
		S.laatikko(n, Vector3(koko.x - 0.16, 0.05, koko.z - 0.16), Vector3(0, 0.1, 0), K.puu(Color(0.42, 0.31, 0.2), 0))
	# Päätykolmiot pystylaudoista ja katto kahtena lappeena.
	var nousee := hz * nousu
	for s: float in [-1.0, 1.0]:
		var k := int(koko.z / 0.14)
		for i in k:
			var z := -hz + (i + 0.5) * koko.z / k
			var h := nousee * (1.0 - absf(z) / hz)
			if h > 0.05:
				S.puu(n, Vector3(0.03, h, koko.z / k - 0.006), Vector3(s * hx, koko.y + h / 2.0, z), PUU.darkened(0.1 + 0.05 * (i % 3)))
		var a := atan(nousu)
		var pit := (hz + 0.45) / cos(a)
		var lape := juuri(n, "Lape", Vector3(0, koko.y + nousee + 0.05, 0))
		lape.rotation.x = s * a
		S.puu(lape, Vector3(koko.x + 0.8, 0.04, pit), Vector3(0, 0, s * pit / 2.0), PUU.darkened(0.25))
		S.laatikko(lape, Vector3(koko.x + 0.86, 0.018, pit + 0.04), Vector3(0, 0.03, s * (pit / 2.0 + 0.02)), K.emali(kate))
		var saumoja := int(koko.x / 0.45)
		for i in saumoja + 1:
			S.laatikko(lape, Vector3(0.022, 0.03, pit + 0.04), Vector3(-koko.x / 2.0 - 0.4 + (koko.x + 0.8) * i / saumoja, 0.05, s * (pit / 2.0 + 0.02)), K.emali(kate.lightened(0.05)))
		S.puu(lape, Vector3(koko.x + 0.84, 0.15, 0.025), Vector3(0, -0.04, s * pit), PUU.darkened(0.15))  # räystäslauta
		for x: float in [-1.0, 1.0]:
			S.puu(lape, Vector3(0.025, 0.15, pit), Vector3(x * (koko.x / 2.0 + 0.41), -0.03, s * pit / 2.0), PUU.darkened(0.15))
	S.laatikko(n, Vector3(koko.x + 0.86, 0.03, 0.26), Vector3(0, koko.y + nousee + 0.095, 0), K.emali(kate.darkened(0.1)))
	return n


## Rimalaudoitettu seinälaatikko (maalattu pystylaudoitus): runko ja rimat neljällä sivulla. keski = laatikon keskipiste.
static func rimaseinat(n: Node3D, koko: Vector3, keski: Vector3, c: Color, jako := 0.17) -> void:
	S.laatikko(n, koko, keski, K.puu(c, 1, 0.25))
	var kohdat: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		var k := int(koko.x / jako)
		for i in k + 1:
			kohdat.append(Transform3D(Basis.from_scale(Vector3(0.04, koko.y, 0.02)), keski + Vector3(-koko.x / 2.0 + koko.x * i / k, 0, s * (koko.z / 2.0 + 0.009))))
		k = int(koko.z / jako)
		for i in k + 1:
			kohdat.append(Transform3D(Basis.from_scale(Vector3(0.02, koko.y, 0.04)), keski + Vector3(s * (koko.x / 2.0 + 0.009), 0, -koko.z / 2.0 + koko.z * i / k)))
	Lavaste._monta(n, B.boxm(Vector3.ONE), kohdat, K.puu(c.lightened(0.04), 1, 0.25))


## Myyntikioski: koko (x, y, z), luukku +Z-seinällä, tiski, raidallinen markiisi, valkoiset listat ja loiva huopakatto.
static func kioski(isa: Node3D, p: Vector3, koko: Vector3, c: Color, auki: bool, yaw := 0.0) -> Node3D:
	var n := juuri(isa, "Kioski", p, yaw)
	var valk := Color(0.93, 0.92, 0.87)
	var hz := koko.z / 2.0
	S.laatikko(n, Vector3(koko.x + 0.1, 0.16, koko.z + 0.1), Vector3(0, 0.08, 0), B.mat(Color(0.5, 0.49, 0.47)))
	rimaseinat(n, Vector3(koko.x, koko.y - 0.16, koko.z), Vector3(0, 0.16 + (koko.y - 0.16) / 2.0, 0), c)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			S.puu(n, Vector3(0.11, koko.y - 0.16, 0.11), Vector3(sx * koko.x / 2.0, 0.16 + (koko.y - 0.16) / 2.0, sz * hz), valk)
	var lev := koko.x * 0.62
	var y0 := 1.02
	var y1 := 1.86
	S.laatikko(n, Vector3(lev, y1 - y0, 0.02), Vector3(0, (y0 + y1) / 2.0, hz + 0.022), B.mat(Color(0.05, 0.045, 0.04)))
	if auki:
		for i in 3:  # hyllyn tavaraa luukun takana
			S.laatikko(n, Vector3(lev - 0.1, 0.02, 0.01), Vector3(0, y0 + 0.24 + i * 0.22, hz + 0.036), K.puu(PUU, 0))
	else:
		for i in 6:  # laudoitettu kiinni
			S.puu(n, Vector3(lev, 0.128, 0.025), Vector3(0, y0 + 0.07 + i * 0.14, hz + 0.045), Color(0.72, 0.68, 0.58).darkened(0.06 * (i % 3)))
		S.osa(n, B.cyl(0.02, 0.02, 0.05, 10), Vector3(lev / 2.0 - 0.1, y0 + 0.4, hz + 0.07), K.rosteri(), Vector3(90, 0, 0))
	for s: float in [-1.0, 1.0]:
		S.puu(n, Vector3(0.09, y1 - y0 + 0.18, 0.05), Vector3(s * (lev / 2.0 + 0.045), (y0 + y1) / 2.0, hz + 0.03), valk)
		S.puu(n, Vector3(lev + 0.18, 0.09, 0.05), Vector3(0, (y0 + y1) / 2.0 + s * ((y1 - y0) / 2.0 + 0.045), hz + 0.03), valk)
		K.putki(n, Vector3(s * lev * 0.4, y0 - 0.1, hz + 0.3), Vector3(s * lev * 0.4, y0 - 0.38, hz + 0.02), 0.014, K.rosteri())
	S.puu(n, Vector3(lev + 0.3, 0.045, 0.34), Vector3(0, y0 - 0.08, hz + 0.19), Color(0.66, 0.5, 0.32))  # tiski
	var raitoja := 10  # markiisi: raidallinen kangas ja aaltoreunus
	for i in raitoja:
		var x0 := -koko.x / 2.0 + koko.x * i / raitoja
		var x1 := x0 + koko.x / raitoja
		var g := []
		for k in 5:
			var t := k / 4.0
			g.append(PackedVector3Array([Vector3(x0, 2.2 - 0.34 * t - 0.03 * sin(PI * t), hz + 0.03 + 0.74 * t), Vector3((x0 + x1) / 2.0, 2.2 - 0.34 * t - 0.03 * sin(PI * t), hz + 0.03 + 0.74 * t),
				Vector3(x1, 2.2 - 0.34 * t - 0.03 * sin(PI * t), hz + 0.03 + 0.74 * t)]))
		g.append(PackedVector3Array([Vector3(x0, 1.75, hz + 0.775), Vector3((x0 + x1) / 2.0, 1.71, hz + 0.775), Vector3(x1, 1.75, hz + 0.775)]))
		kangas(n, g, valk if i % 2 == 0 else c.darkened(0.05))
	for s: float in [-1.0, 1.0]:
		K.putki(n, Vector3(s * (koko.x / 2.0 - 0.02), 1.75, hz + 0.02), Vector3(s * (koko.x / 2.0 - 0.02), 1.86, hz + 0.76), 0.012, K.rosteri())
	var katto := juuri(n, "Katto", Vector3(0, koko.y + 0.07, 0))
	katto.rotation.x = deg_to_rad(4.0)
	S.laatikko(katto, Vector3(koko.x + 0.5, 0.07, koko.z + 0.5), Vector3.ZERO, B.mat(Color(0.17, 0.17, 0.18)))
	for s: float in [-1.0, 1.0]:
		S.puu(katto, Vector3(koko.x + 0.54, 0.17, 0.03), Vector3(0, -0.02, s * (koko.z / 2.0 + 0.265)), valk)
		S.puu(katto, Vector3(0.03, 0.17, koko.z + 0.5), Vector3(s * (koko.x / 2.0 + 0.265), -0.02, 0), valk)
	este(n, Vector3(koko.x, koko.y, koko.z + 0.3), Vector3(0, koko.y / 2.0, 0.12))
	return n


## Pyhäkosken voimalaitos (Aarne Ervi, käyttöön 1949–51) pienennettynä joen takana. Esikuva: finnisharchitecture.fi:n valokuva: vaalean-
## harmaat betonikuutiot, korkein osa päädyssä ikkunarivein, matalammassa konesalissa pystyikkunoiden rivi, vasemmalla viisto patoseinä
## siltoineen. p = konesalin etuseinän alareunan keskikohta vedenpinnassa, k = mittakaava (1 = korkein osa 22 m).
static func voimalaitos(isa: Node3D, p: Vector3, k := 0.4) -> Node3D:
	var n := juuri(isa, "Voimalaitos", p)
	n.scale = Vector3.ONE * k
	var bet := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.6, 0.59, 0.56), "color_b": Color(0.7, 0.69, 0.66), "scale": 0.35, "fine_scale": 1.6, "bump": 0.05, "roughness_v": 0.9})
	var tumma := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.3, 0.3, 0.29), "color_b": Color(0.46, 0.45, 0.42), "scale": 0.3, "fine_scale": 1.2, "bump": 0.12, "roughness_v": 0.95})
	var lasi := B.mat(Color(0.13, 0.17, 0.21)).duplicate() as StandardMaterial3D
	lasi.roughness = 0.2
	S.laatikko(n, Vector3(24, 11.0, 12), Vector3(4, 5.5, -6), bet)  # konesali
	S.laatikko(n, Vector3(24.4, 0.5, 12.4), Vector3(4, 11.1, -6), bet)
	S.laatikko(n, Vector3(20, 17.0, 9), Vector3(3, 8.5, -14), bet)  # kytkinlaitos konesalin takana
	S.laatikko(n, Vector3(20.4, 0.5, 9.4), Vector3(3, 17.1, -14), bet)
	S.laatikko(n, Vector3(8, 21.0, 10), Vector3(-9.6, 10.5, -11), bet)  # konttoritorni
	S.laatikko(n, Vector3(8.4, 0.5, 10.4), Vector3(-9.6, 21.1, -11), bet)
	S.laatikko(n, Vector3(3, 2.4, 3), Vector3(-9.0, 22.4, -12), bet)
	for i in 15:  # konesalin pystyikkunat
		S.laatikko(n, Vector3(0.7, 6.2, 0.1), Vector3(-3.2 + i * 1.22, 5.6, 0.0), lasi)
	for i in 14:
		S.laatikko(n, Vector3(0.55, 2.4, 0.1), Vector3(-5.6 + i * 1.3, 14.4, -9.48), lasi)
	for r in 10:  # tornin ikkunarivit
		for i in 3:
			S.laatikko(n, Vector3(1.0, 0.95, 0.1), Vector3(-12.0 + i * 2.4, 2.2 + r * 1.85, -5.98), lasi)
	S.laatikko(n, Vector3(2.0, 2.6, 0.1), Vector3(13.4, 1.6, 0.0), lasi)  # ovi laiturille
	S.laatikko(n, Vector3(30, 1.6, 2.6), Vector3(2, -0.1, 1.2), tumma)  # laituri ja imuputkien holvit
	for i in 6:
		S.laatikko(n, Vector3(2.4, 0.9, 0.1), Vector3(-7.0 + i * 3.7, -0.15, 2.5), B.mat(Color(0.05, 0.06, 0.06)))
	# Pato: viisto betoniseinä pilareineen, harjalla silta ja kaiteet.
	var pit := 46.0
	var seina := juuri(n, "Pato", Vector3(-13.6 - pit / 2.0, 0, -6.0))
	S.laatikko(seina, Vector3(pit, 20.0, 1.2), Vector3(0, 7.8, -4.6), tumma, Vector3(-28, 0, 0))
	for i in 9:
		S.laatikko(seina, Vector3(0.7, 20.2, 2.2), Vector3(-pit / 2.0 + 0.6 + i * (pit - 1.2) / 8.0, 7.8, -4.6), bet, Vector3(-28, 0, 0))
	S.laatikko(seina, Vector3(pit + 2.0, 1.0, 5.0), Vector3(0, 17.4, -10.6), bet)
	for z: float in [-8.2, -13.0]:
		S.laatikko(seina, Vector3(pit + 2.0, 0.12, 0.12), Vector3(0, 19.0, z), K.rosteri(Color(0.5, 0.52, 0.53)))
		for i in 24:
			S.laatikko(seina, Vector3(0.1, 1.1, 0.1), Vector3(-pit / 2.0 + i * pit / 23.0, 18.4, z), K.rosteri(Color(0.5, 0.52, 0.53)))
	# Kytkinkentän mastot ja johdot katolla.
	for x: float in [-2.0, 4.0, 10.0]:
		for z: float in [-12.0, -16.0]:
			S.laatikko(n, Vector3(0.22, 6.0, 0.22), Vector3(x, 20.0, z), K.rosteri(Color(0.5, 0.52, 0.53)))
		S.laatikko(n, Vector3(0.2, 0.2, 5.0), Vector3(x, 22.6, -14), K.rosteri(Color(0.5, 0.52, 0.53)))
	for i in 3:
		K.putki(n, Vector3(-2.0, 22.4, -15.4 + i * 1.4), Vector3(60.0, 30.0, -22.0 + i * 1.4), 0.04, B.mat(Color(0.2, 0.2, 0.2)), 4)
	return n


## Luonnonkivimuuri a:sta b:hen: korkeudet tasavälein (rosoinen yläreuna rauniolle), UV metreinä linna_kivi.gdshaderille.
static func muuri(isa: Node3D, a: Vector3, b: Vector3, paksuus: float, korkeudet: Array, par := {}, tormays := true) -> MeshInstance3D:
	var u := (b - a).normalized()
	var s := u.cross(Vector3.UP).normalized() * paksuus / 2.0
	var pit := a.distance_to(b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nelio := func(p: Array, uv: Array, n: Vector3) -> void:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	var m := korkeudet.size() - 1
	var y := Vector3.UP
	for i in m:
		var x0 := pit * i / m
		var x1 := pit * (i + 1) / m
		var h0 := float(korkeudet[i])
		var h1 := float(korkeudet[i + 1])
		var p0 := a + u * x0
		var p1 := a + u * x1
		for q: float in [-1.0, 1.0]:
			nelio.call([p0 + s * q, p0 + s * q + y * h0, p1 + s * q + y * h1, p1 + s * q], [Vector2(x0, 0), Vector2(x0, h0), Vector2(x1, h1), Vector2(x1, 0)], s.normalized() * q)
		nelio.call([p0 - s + y * h0, p1 - s + y * h1, p1 + s + y * h1, p0 + s + y * h0],
			[Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, paksuus), Vector2(x0, paksuus)], Vector3(-(h1 - h0) * u.x, x1 - x0, -(h1 - h0) * u.z).normalized())
	for q: Array in [[a, -u, float(korkeudet[0])], [b, u, float(korkeudet[m])]]:
		var p: Vector3 = q[0]
		nelio.call([p - s, p - s + y * q[2], p + s + y * q[2], p + s], [Vector2(0, 0), Vector2(0, q[2]), Vector2(paksuus, q[2]), Vector2(paksuus, 0)], q[1])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var pr := {"use_vcol": false}
	pr.merge(par, true)
	mi.material_override = B.shader_mat("res://shaders/linna_kivi.gdshader", pr)
	isa.add_child(mi)
	if tormays:
		var body := StaticBody3D.new()
		body.position = (a + b) / 2.0 + Vector3(0, 1.2, 0)
		body.rotation.y = atan2(-u.z, u.x)
		body.add_child(B.box_shape(Vector3(pit, 2.4, paksuus)))
		isa.add_child(body)
	return mi


## Ruovikko: pitkiä järviruokoja kohtiin [Vector2, ...]; y = pohjan korkeus tyvellä.
static func ruovikko(isa: Node3D, kohdat: Array[Vector2], y := -0.15, siemen := 4) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var mm: Node3D = Lavaste.Maisema.new()
	mm._rng.seed = siemen
	var t: Array[Transform3D] = []
	for q in kohdat:
		for i in 5:
			var p := Vector3(q.x + rng.randfn(0.0, 0.18), y, q.y + rng.randfn(0.0, 0.18))
			t.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.55, rng.randf_range(0.9, 1.5), 0.55)), p))
	Lavaste._monta(isa, mm._tupas_mesh(), t, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.27, 0.3, 0.12), "karki": Color(0.66, 0.6, 0.32), "tuuli": 0.12}))
	mm.free()


## Talvisodan monumentin "Avara syli" (Erkki Pullinen 2003, 105 kelloa) kivikentän keskellä: neljä kohti toisiaan kaartuvaa
## pylvästä, joiden sisäpinnalla kellot riippuvat riveissä. Tyylitelty: lähteissä on kellojen ja kivien määrä, ei mittoja.
static func avara_syli(isa: Node3D, p: Vector3) -> Node3D:
	var n := juuri(isa, "AvaraSyli", p)
	var bet := B.mat(Color(0.62, 0.61, 0.58))
	var vaski := K.rosteri(Color(0.72, 0.43, 0.24))
	var kellot: Array[Transform3D] = []
	for i in 4:
		var haara := juuri(n, "Haara", Vector3.ZERO, PI / 4.0 + i * PI / 2.0)
		var ed := Vector3.ZERO
		for k in 13:
			var t := k / 12.0
			var q := Vector3(0, 6.2 * sin(t * PI / 2.0), 2.6 - 1.9 * pow(t, 2.2))
			if k > 0:
				var pala := S.osa(haara, B.boxm(Vector3(0.62 - 0.3 * t, q.distance_to(ed) + 0.05, 0.3 - 0.1 * t)), (q + ed) / 2.0, bet)
				pala.rotation.x = atan2(q.z - ed.z, q.y - ed.y)
				if k > 3:
					for r in 3:
						kellot.append(haara.transform * Transform3D(Basis.IDENTITY, (q + ed) / 2.0 + Vector3((r - 1) * 0.17, -0.02, -0.24)))
			ed = q
	var kello := B.cyl(0.028, 0.062, 0.12, 12)
	Lavaste._monta(n, kello, kellot, vaski)
	S.osa(n, B.cyl(3.2, 3.3, 0.12, 40), Vector3(0, 0.03, 0), B.mat(Color(0.48, 0.47, 0.45)))
	return n


## Kosken vaahto vedenpinnan päälle: koko = (virran suunta, poikki), virta kulkee suuntaan yaw (+X, kun 0).
static func vaahto(isa: Node3D, p: Vector3, koko: Vector2, maara := 0.6, yaw := 0.0, vauhti := 0.9) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = koko
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = p
	mi.rotation.y = yaw
	mi.material_override = B.shader_mat("res://shaders/koskivaahto.gdshader", {"maara": maara, "koko": koko, "vauhti": vauhti, "vaihe": fposmod(p.x * 0.37 + p.z * 0.73, 1.0)})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)
	return mi


## Kosken kivet ja niiden vanavesi: kivet = [[x, z, säde], ...], y = vedenpinta, virta +X:n suuntaan (suunta = 1) tai -X (-1).
static func koskikivet(isa: Node3D, kivet: Array, y: float, suunta := 1.0) -> void:
	for i in kivet.size():
		var k: Array = kivet[i]
		var r: float = k[2]
		RetkiMaasto.kivi(isa, Vector3(k[0], y - r * 0.55, k[1]), Vector3(r * 1.25, r * 0.85, r), i % 3, i * 1.7, Color(0.4, 0.4, 0.4), 0.15)
		vaahto(isa, Vector3(k[0] + suunta * r * 2.0, y + 0.02, k[1]), Vector2(r * 8.0, r * 3.6), 1.0, 0.0 if suunta > 0.0 else PI, 1.3)
		vaahto(isa, Vector3(k[0] - suunta * r * 0.7, y + 0.025, k[1]), Vector2(r * 2.6, r * 3.4), 1.25, 0.0 if suunta > 0.0 else PI, 0.5)


## Kallioseinämä pitkin viivaa pts (xz; vasemmalta oikealle kuljettaessa avoin tila on kameran eli +Z:n puolella): lohkeillut pinta hyllyineen, kaltevuus ylöspäin
## ja sammaleinen kansi, joka jatkuu syvyyden verran sisäänpäin. Pinta kallio.gdshader.
static func kallio(isa: Node3D, pts: PackedVector2Array, h: float, siemen: int, syvyys := 7.0, savy := Color(0.5, 0.49, 0.48), sammal := 0.55) -> MeshInstance3D:
	var k := FastNoiseLite.new()
	k.seed = siemen
	k.frequency = 0.22
	var lohko := FastNoiseLite.new()
	lohko.seed = siemen + 3
	lohko.noise_type = FastNoiseLite.TYPE_CELLULAR
	lohko.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	lohko.frequency = 0.42
	var pit := 0.0
	for i in pts.size() - 1:
		pit += pts[i].distance_to(pts[i + 1])
	var nu := int(pit / 0.24)
	var rivit_h := int(h / 0.24)
	var kansi := 12
	var g := []
	for i in nu + 1:
		var s := pit * i / nu
		var a := pts[0]
		var t := Vector2.RIGHT
		var j := 0
		while j < pts.size() - 1:
			var l := pts[j].distance_to(pts[j + 1])
			t = (pts[j + 1] - pts[j]) / l
			if s <= l or j == pts.size() - 2:
				a = pts[j] + t * minf(s, l)
				break
			s -= l
			j += 1
		var ulos := Vector2(-t.y, t.x)  # avoin tila: kuljettaessa +X:n suuntaan +Z (kamera)
		# Kulmat pyöristyvät: normaali seuraavan pätkän kanssa.
		if j < pts.size() - 2:
			var t2 := (pts[j + 2] - pts[j + 1]).normalized()
			var jaljella := pts[j].distance_to(pts[j + 1]) - s
			ulos = ulos.lerp(Vector2(-t2.y, t2.x), 0.5 * smoothstep(1.4, 0.0, jaljella)).normalized()
		if j > 0:
			var t0 := (pts[j] - pts[j - 1]).normalized()
			ulos = ulos.lerp(Vector2(-t0.y, t0.x), 0.5 * smoothstep(1.4, 0.0, s)).normalized()
		var r := PackedVector3Array()
		for v in rivit_h + 1:
			var y := h * v / rivit_h
			var q3 := Vector3(a.x, y * 1.35, a.y)
			var hylly := floorf(y / 1.15 + k.get_noise_2d(a.x * 0.7, a.y * 0.7) * 1.2)
			var d := lohko.get_noise_3dv(q3) * 0.34 + k.get_noise_3dv(q3 * 2.4) * 0.3 - hylly * 0.17 - y * 0.05 + (0.35 if v == 0 else 0.0)
			d -= 0.4 * smoothstep(h - 0.5, h, y)
			r.append(Vector3(a.x + ulos.x * d, y - (0.3 if v == 0 else 0.0), a.y + ulos.y * d))
		var reuna := r[rivit_h]
		for v in range(1, kansi + 1):
			var e := syvyys * pow(float(v) / kansi, 1.25)
			var p := Vector3(reuna.x - ulos.x * e, 0, reuna.z - ulos.y * e)
			r.append(p + Vector3(0, h + 0.35 * smoothstep(0.0, 3.0, e) * (1.0 + k.get_noise_2d(p.x * 1.6, p.z * 1.6)) - (h + 1.0 if v == kansi else 0.0), 0))
		g.append(r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: int = g[0].size()
	for i in g.size():
		for j in w:
			st.set_uv(Vector2(i, j))
			st.add_vertex(g[i][j])
	for i in g.size() - 1:
		for j in w - 1:
			var q := i * w + j
			for x: int in [q, q + w, q + 1, q + 1, q + w, q + w + 1]:
				st.add_index(x)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kallio"
	mi.mesh = st.commit()
	mi.material_override = RetkiMaasto.kivipinta(savy, sammal)
	isa.add_child(mi)
	return mi


## Harjakatto z-suuntaisella harjalla: c = seinien yläreunan keskikohta, lev ja pit = runko, kulma asteina. Päätykolmiot laudoista.
static func harjakatto(isa: Node3D, c: Vector3, lev: float, pit: float, kulma: float, kate: Color, seina: Color, valk := Color(0.93, 0.92, 0.87)) -> void:
	var n := juuri(isa, "Harjakatto", c)
	var a := deg_to_rad(kulma)
	var nousu := lev / 2.0 * tan(a)
	var lape_l := lev / 2.0 / cos(a) + 0.42
	for s: float in [-1.0, 1.0]:
		var lape := juuri(n, "Lape", Vector3(0, nousu + 0.06, 0))
		lape.rotation.z = -s * a
		S.puu(lape, Vector3(lape_l, 0.05, pit + 0.7), Vector3(s * lape_l / 2.0, 0, 0), PUU.darkened(0.2))
		S.laatikko(lape, Vector3(lape_l + 0.04, 0.02, pit + 0.76), Vector3(s * (lape_l / 2.0 + 0.01), 0.035, 0), K.emali(kate))
		var saumoja := int((pit + 0.7) / 0.45)
		for i in saumoja + 1:
			S.laatikko(lape, Vector3(lape_l + 0.04, 0.03, 0.022), Vector3(s * (lape_l / 2.0 + 0.01), 0.055, -(pit + 0.7) / 2.0 + (pit + 0.7) * i / saumoja), K.emali(kate.lightened(0.06)))
		S.puu(lape, Vector3(0.03, 0.16, pit + 0.74), Vector3(s * lape_l, -0.04, 0), valk)
		for z: float in [-1.0, 1.0]:
			S.puu(lape, Vector3(lape_l, 0.16, 0.03), Vector3(s * lape_l / 2.0, -0.03, z * (pit / 2.0 + 0.36)), valk)
		var k := int(lev / 0.16)
		for i in k:
			var x := -lev / 2.0 + (i + 0.5) * lev / k
			var h := nousu * (1.0 - absf(x) / (lev / 2.0)) - 0.02
			if h > 0.04:
				S.puu(n, Vector3(lev / k - 0.008, h, 0.04), Vector3(x, h / 2.0, s * (pit / 2.0 + 0.005)), seina.darkened(0.05 * (i % 3)))
	S.laatikko(n, Vector3(0.24, 0.03, pit + 0.76), Vector3(0, nousu + 0.11, 0), K.emali(kate.darkened(0.12)))


## Valkoinen säleaita a:sta b:hen: tolpat, kaksi juoksua ja teräväpäiset säleet.
static func saleaita(isa: Node3D, a: Vector3, b: Vector3, h := 0.9, c := Color(0.9, 0.89, 0.83)) -> void:
	var pit := a.distance_to(b)
	var n := juuri(isa, "Saleaita", a)
	n.rotation.y = atan2(-(b - a).z, (b - a).x)
	var saleet: Array[Transform3D] = []
	var karjet: Array[Transform3D] = []
	var k := int(pit / 0.13)
	for i in k + 1:
		var x := pit * i / k
		saleet.append(Transform3D(Basis.from_scale(Vector3(0.065, h - 0.1, 0.02)), Vector3(x, 0.06 + (h - 0.1) / 2.0, 0.035)))
		karjet.append(Transform3D(Basis(Vector3(0, 0, 1), PI / 4.0).scaled_local(Vector3(0.046, 0.046, 0.02)), Vector3(x, h - 0.04, 0.035)))
	var m := K.puu(c, 1, 0.25)
	Lavaste._monta(n, B.boxm(Vector3.ONE), saleet, m)
	Lavaste._monta(n, B.boxm(Vector3.ONE), karjet, m)
	for y: float in [0.28, h - 0.26]:
		S.puu(n, Vector3(pit, 0.07, 0.03), Vector3(pit / 2.0, y, 0.01), c.darkened(0.06))
	for i in int(ceil(pit / 2.0)) + 1:
		S.puu(n, Vector3(0.1, h + 0.06, 0.1), Vector3(minf(i * 2.0, pit), (h + 0.06) / 2.0, -0.05), c.darkened(0.1))


## Hautakivi: kaareva graniittilaatta jalustalla (h = korkeus).
static func hautakivi(isa: Node3D, p: Vector3, yaw: float, h := 0.8, savy := Color(0.4, 0.4, 0.42)) -> Node3D:
	var n := juuri(isa, "Hautakivi", p, yaw)
	var m := Muoto.new()
	var piiri := [Vector2(-0.27, 0.1), Vector2(-0.27, h * 0.72)]
	for i in range(1, 8):
		var a := PI - PI * i / 8.0
		piiri.append(Vector2(cos(a) * 0.27, h * 0.72 + sin(a) * h * 0.24))
	piiri.append_array([Vector2(0.27, h * 0.72), Vector2(0.27, 0.1)])
	m.levy(piiri, 0.07, 0.015, RetkiMaasto.kivipinta(savy, 0.2))
	m.solmu(n, "Laatta").rotation.y = PI / 2.0
	S.laatikko(n, Vector3(0.7, 0.16, 0.3), Vector3(0, 0.06, 0), RetkiMaasto.kivipinta(savy.darkened(0.15), 0.4))
	return n


## Puinen hautaristi, jonka poikkipuussa on nimilauta.
static func puuristi(isa: Node3D, p: Vector3, yaw: float, kallistus: float, c := Color(0.42, 0.36, 0.29), h := 1.1) -> Node3D:
	var n := juuri(isa, "Puuristi", p, yaw)
	n.rotation.z = kallistus
	S.puu(n, Vector3(0.1, h + 0.2, 0.06), Vector3(0, h / 2.0 - 0.1, 0), c)
	S.puu(n, Vector3(h * 0.55, 0.1, 0.05), Vector3(0, h * 0.7, 0.012), c.darkened(0.08))
	S.puu(n, Vector3(0.26, 0.12, 0.015), Vector3(0, h * 0.7, 0.045), c.lightened(0.25))
	return n


## Hautakumpu nurmella (pituus z).
static func hautakumpu(isa: Node3D, p: Vector3) -> void:
	var q := S.osa(isa, B.sphere(1.0, 16), p, B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.22, 0.31, 0.12), "color_b": Color(0.36, 0.42, 0.18), "scale": 1.5, "bump": 0.2}))
	q.scale = Vector3(0.42, 0.13, 0.85)


## Maantien varsi: odottava taksi kuskeineen.
static func taksi(isa: Node3D, p: Vector3) -> void:
	var Autot: GDScript = load("res://scripts/vehicles.gd")
	var t := juuri(isa, "Taksi", p, PI / 2.0)
	Autot.taxi(t)
	Autot.kuski(t, "mercedes", load("res://scripts/looks.gd").TAXI_DRIVER)


## Lumpeita: lehtilauttoja ja valkoisia kukkia vedenpinnalle kohtiin [Vector2, ...].
static func lumpeet(isa: Node3D, kohdat: Array, y: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	var lehdet: Array[Transform3D] = []
	for q: Vector2 in kohdat:
		for i in 9:
			var r := rng.randf_range(0.11, 0.19)
			lehdet.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, 1.0, r)), Vector3(q.x + rng.randfn(0.0, 0.38), y + 0.012 + i * 0.0012, q.y + rng.randfn(0.0, 0.3))))
		for i in 2:
			var kukka := juuri(isa, "Lumme", Vector3(q.x + rng.randf_range(-0.3, 0.3), y + 0.02, q.y + rng.randf_range(-0.25, 0.25)))
			for k in 9:
				var a := TAU * k / 9.0
				var t := S.osa(kukka, B.sphere(0.05, 8), Vector3(cos(a) * 0.045, 0.03, sin(a) * 0.045), B.mat(Color(0.96, 0.95, 0.92)), Vector3(0, -rad_to_deg(a), 38))
				t.scale = Vector3(1.0, 0.22, 0.45)
			S.osa(kukka, B.sphere(0.022, 8), Vector3(0, 0.04, 0), B.mat(Color(0.95, 0.75, 0.15)))
	var st := SurfaceTool.new()  # lehti: pyöreä levy, jossa on kapea lovi
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var a0 := 0.16 + (TAU - 0.32) * i / 20.0
		var a1 := 0.16 + (TAU - 0.32) * (i + 1) / 20.0
		for v: Vector3 in [Vector3.ZERO, Vector3(cos(a0), 0, sin(a0)), Vector3(cos(a1), 0, sin(a1))]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.33, 0.13)
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	Lavaste._monta(isa, st.commit(), lehdet, m)


## Sahattu kanto vuosirenkaineen.
static func kanto(isa: Node3D, p: Vector3, r: float) -> void:
	S.osa(isa, B.cyl(r, r * 1.25, 0.42, 18), p + Vector3(0, 0.2, 0), K.puu(Color(0.33, 0.25, 0.18), 1))
	S.osa(isa, B.cyl(r * 0.92, r * 0.92, 0.012, 18), p + Vector3(0, 0.416, 0), K.puu(Color(0.68, 0.54, 0.36), 0))
	S.osa(isa, B.cyl(r * 0.45, r * 0.45, 0.014, 16), p + Vector3(0, 0.417, 0), K.puu(Color(0.58, 0.43, 0.27), 0))


# --- Lahoava puu ---------------------------------------------------------------------------------------------------------

## Pistevärillinen putkipinta riveistä [pisteet, värit] (j kiertää ympäri).
static func _puupinta(isa: Node3D, rivit: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w: int = (rivit[0][0] as PackedVector3Array).size()
	for r: Array in rivit:
		for j in w:
			st.set_color(r[1][j])
			st.add_vertex(r[0][j])
	for i in rivit.size() - 1:
		for j in w - 1:
			var k := i * w + j
			for t: int in [k, k + w, k + 1, k + 1, k + w, k + w + 1]:
				st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	isa.add_child(mi)
	return mi


## Vanha kanto: juurenniskat, uurteinen kaarna, sammal pohjoiskyljellä ja lahonnut, vuosirenkainen sahauspinta, jonka keskellä on kolo.
static func vanha_kanto(isa: Node3D, p: Vector3, r: float, h: float, siemen := 1) -> MeshInstance3D:
	const N := 72
	var n := FastNoiseLite.new()
	n.seed = siemen
	n.frequency = 1.0
	var rivit := []
	# Kylki alhaalta ylös, sitten sahauspinta reunasta koloon
	var osat := []
	for i in 13:
		osat.append([0, i / 12.0])
	for i in 8:
		osat.append([1, i / 7.0])
	for q: Array in osat:
		var pp := PackedVector3Array()
		var cc := PackedColorArray()
		for j in N + 1:
			var a := (j % N) * TAU / N
			var c := Vector3(cos(a), 0, sin(a))
			var juuri_ := pow(maxf(0.0, cos(a * 2.5 + siemen) * 0.6 + cos(a * 3.0 + siemen * 2.0) * 0.5), 1.4)
			var uurre := absf(n.get_noise_2d(cos(a) * 9.0 + 40.0, sin(a) * 9.0)) * 1.8
			var reuna := h * (1.0 + 0.10 * n.get_noise_2d(cos(a) * 2.0, sin(a) * 2.0 + 9.0))
			if q[0] == 0:
				var t: float = q[1]
				var sade := r * (1.0 + 0.55 * juuri_ * pow(1.0 - t, 2.6) + 0.16 * pow(1.0 - t, 3.0)) * (1.0 - 0.10 * uurre)
				var y := lerpf(-0.06, reuna, t)
				pp.append(p + c * sade + Vector3(0, y, 0))
				var kaarna := Color(0.30, 0.25, 0.20).lerp(Color(0.13, 0.10, 0.08), clampf(uurre * 1.5, 0.0, 1.0))
				var sammal := smoothstep(0.05, 0.5, n.get_noise_3d(c.x * 2.2, y * 5.0, c.z * 2.2) + 0.55 * (1.0 - t) - 0.25 * c.z - 0.12)
				cc.append(kaarna.lerp(Color(0.24, 0.31, 0.09).lerp(Color(0.40, 0.44, 0.15), clampf(uurre, 0.0, 1.0)), sammal))
			else:
				var t: float = q[1]
				var sade := r * (1.0 - 0.10 * uurre) * (1.0 - 0.94 * t)
				var kolo := h * 0.36 * smoothstep(0.42, 0.80, t + 0.10 * n.get_noise_2d(cos(a) * 3.0 + 7.0, sin(a) * 3.0))
				pp.append(p + c * sade + Vector3(0, lerpf(reuna, h, minf(t * 3.0, 1.0)) - kolo + 0.012 * n.get_noise_2d(c.x * t * 20.0, c.z * t * 20.0), 0))
				var rengas := 0.86 + 0.14 * cos(t * 44.0)
				var halk := smoothstep(0.55, 0.9, absf(n.get_noise_2d(cos(a) * 6.0 + 90.0, sin(a) * 6.0)) * 2.4)
				var puu := Color(0.52, 0.44, 0.34) * rengas
				cc.append(puu.lerp(Color(0.20, 0.15, 0.11), clampf(halk * 0.6 + smoothstep(0.45, 0.8, t), 0.0, 1.0)))
		rivit.append([pp, cc])
	return _puupinta(isa, rivit)


## Maassa makaava kelo pisteestä a pisteeseen b: harmaa, kierteiset halkeamat, sammalta päällä ja lahot päät.
static func maapuu(isa: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, siemen := 3) -> MeshInstance3D:
	const N := 40
	const M := 46
	var n := FastNoiseLite.new()
	n.seed = siemen
	n.frequency = 1.0
	var u := (b - a).normalized()
	var s := u.cross(Vector3.UP).normalized()
	var y := s.cross(u)
	var rivit := []
	for i in M + 5:
		var t := clampf((i - 2) / float(M), 0.0, 1.0)
		var paa := 0 if i >= 2 and i <= M + 2 else (2 - i if i < 2 else i - M - 2)  # 1, 2 = päätypinta sisään
		var pp := PackedVector3Array()
		var cc := PackedColorArray()
		var o := a.lerp(b, t) + y * 0.05 * sin(t * 5.0 + siemen) + s * 0.06 * sin(t * 3.4 + 1.0)
		for j in N + 1:
			var k := (j % N) * TAU / N
			var kierre := k + t * 1.6
			var halk := smoothstep(0.62, 0.95, absf(n.get_noise_2d(cos(kierre) * 5.0, sin(kierre) * 5.0 + t * 0.7)) * 2.6)
			var sade := lerpf(r0, r1, t) * (1.0 + 0.10 * n.get_noise_3d(cos(k) * 1.4, sin(k) * 1.4, t * 6.0) - 0.10 * halk)
			var ulos := 0.05 * n.get_noise_2d(cos(k) * 4.0, sin(k) * 4.0 + 20.0 * t)
			if paa > 0:
				sade *= 0.72 if paa == 1 else 0.02
				ulos -= 0.05 * paa
			pp.append(o + (s * cos(k) + y * sin(k)) * sade + u * (ulos if t >= 1.0 else (-ulos if t <= 0.0 else 0.0)))
			var c := Color(0.50, 0.48, 0.44).lerp(Color(0.36, 0.33, 0.29), clampf(0.5 + n.get_noise_2d(kierre * 6.0, t * 3.0), 0.0, 1.0)).lerp(Color(0.13, 0.11, 0.09), halk * 0.85)
			if paa > 0:
				c = Color(0.34, 0.26, 0.18) if paa == 1 else Color(0.16, 0.12, 0.09)
			else:
				c = c.lerp(Color(0.30, 0.36, 0.12), 0.85 * smoothstep(0.12, 0.5, n.get_noise_3d(cos(k) * 1.2, t * 7.0, 3.0) + 0.5 * sin(k) - 0.28))
			cc.append(c)
		rivit.append([pp, cc])
	return _puupinta(isa, rivit)
