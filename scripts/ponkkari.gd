extends RefCounted
## Nuorten ponkkarilaituri Oulujoen niskalla, lavan niemen itärannassa (vaala.gd _build_ponkkari, uinti_game.gd).
## Esikuvina vanhat uimarantakuvat (Finna: Kolijärven ja Raution uimarannat): lankkulaituri ristituilla, teräsputkinen
## hyppytorni ja kaarevat putkitikkaat. Kolme matalaa ponnistuslautaa eli ponkkaria on kisojen lähtöpaikat.
##
## Kehys: origo pelaajan radan lähtöreunassa vedenpinnan tasossa, +X uintisuunta (myötävirtaan), +Z joelle, rata i on
## kohdassa z = -i * RATA. Ranta on -Z-puolella.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const LAUTA := "res://shaders/lauta.gdshader"
const RATA := 1.8
const KANSI := 0.72  # kansi vedestä
const PONKKARI_Y := 1.13  # ponnistuslaudan pää vedestä
const TASO := Rect2(-4.3, -5.0, 3.75, 7.1)  # leveä pää: x, z, leveys, syvyys
const KULKU := Vector2(-3.3, -1.5)  # kulkusillan reunat (x)
const TORNI := Vector3(-3.35, 2.75, 1.25)  # hyppytornin tason keskikohta
const TORNI_K := 0.62  # tason puolikas
const HARMAA := Color(0.56, 0.52, 0.45)
const TUMMA := Color(0.3, 0.26, 0.21)
const TERAS := Color(0.74, 0.77, 0.79)
const VARIT := [Color(0.86, 0.17, 0.14), Color(0.13, 0.36, 0.74), Color(0.96, 0.78, 0.16)]


## pohja(x, z) = maanpinnan tai joen pohjan korkeus kehyksessä. Palauttaa {"rappu": rappusten yläpää}.
static func rakenna(isa: Node3D, xf: Transform3D, pohja: Callable) -> Dictionary:
	var r := StaticBody3D.new()
	r.name = "Ponkkari"
	r.set_meta("ground", true)
	r.transform = xf
	isa.add_child(r)
	var kx := (KULKU.x + KULKU.y) / 2.0
	# Törmä: mistä kohtaa ranta tasaantuu kulkusillan linjalla.
	var z1 := TASO.position.y
	while z1 > -30.0 and pohja.call(kx, z1) < 0.4:
		z1 -= 0.25
	while z1 > -30.0 and pohja.call(kx, z1 - 0.5) - pohja.call(kx, z1) > 0.14:
		z1 -= 0.25
	var yla: float = pohja.call(kx, z1) + 0.03
	var nousu := yla - KANSI
	var z0 := z1 + maxf(0.6, nousu * 1.45)  # rappusten alapää = kulkusillan alku
	_kansi(r, z0)
	_pukit(r, z0, pohja)
	_raput(r, kx, z0, z1, yla)
	for i in 3:
		_ponkkari(r, i)
	_torni(r)
	_tikkaat(r)
	_rengas(r)
	var plate := B.sign_plate(r, "UIMAPAIKKA\nUiminen omalla vastuulla", Color(0.96, 0.95, 0.9), Color(0.1, 0.22, 0.45), 0.3, 44, Color(0.1, 0.22, 0.45), "virallinen",
		{"laji": Kyltit.PUU, "otsikko": true, "kuluma": 0.5})
	var py: float = pohja.call(KULKU.y + 1.4, z1 - 0.6)
	plate.position = Vector3(KULKU.y + 1.4, py + 1.75, z1 - 0.6)
	plate.rotation.y = PI  # tekstit pihalle päin
	var pl: float = plate.get_meta("width")
	for s: float in [-1.0, 1.0]:
		B.mesh(r, B.cyl(0.045, 0.05, 2.5, 8), Vector3(KULKU.y + 1.4 + s * (pl / 2.0 + 0.05), py + 0.85, z1 - 0.6), Color(0.42, 0.33, 0.24))
	return {"rappu": Vector3(kx, yla, z1), "alku": z0}


static func _puu(c: Color, akseli: Vector3, siemen := 0.0) -> ShaderMaterial:
	return B.shader_mat(LAUTA, {"vari": c, "akseli": akseli, "karheus": 0.88, "siemen": siemen, "monta": 1.0})


static func _lankut(r: Node3D, koko: Vector3, kohdat: Array[Transform3D], c: Color, akseli: Vector3) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = koko
	mm.mesh = bm
	mm.instance_count = kohdat.size()
	for i in kohdat.size():
		mm.set_instance_transform(i, kohdat[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _puu(c, akseli)
	mi.visibility_range_end = 160.0
	r.add_child(mi)


static func _kansi(r: StaticBody3D, z0: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	var a: Array[Transform3D] = []
	var z := z0 + 0.07
	while z < TASO.position.y - 0.05:  # kulkusilta: lankut poikittain
		a.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.008, 0.008)), Vector3((KULKU.x + KULKU.y) / 2.0 + rng.randf_range(-0.02, 0.02), KANSI - 0.022 + rng.randf_range(-0.003, 0.003), z)))
		z += 0.152
	_lankut(r, Vector3(KULKU.y - KULKU.x, 0.044, 0.14), a, HARMAA, Vector3.RIGHT)
	var b: Array[Transform3D] = []
	var x := TASO.position.x + 0.07
	while x < TASO.end.x - 0.05:  # leveä pää: lankut joelle päin
		b.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.003, 0.003)), Vector3(x, KANSI - 0.022 + rng.randf_range(-0.003, 0.003), TASO.get_center().y + rng.randf_range(-0.02, 0.02))))
		x += 0.152
	_lankut(r, Vector3(0.14, 0.044, TASO.size.y), b, HARMAA, Vector3.BACK)
	r.add_child(B.box_shape(Vector3(KULKU.y - KULKU.x, 0.3, TASO.position.y - z0), Vector3((KULKU.x + KULKU.y) / 2.0, KANSI - 0.15, (TASO.position.y + z0) / 2.0)))
	r.add_child(B.box_shape(Vector3(TASO.size.x, 0.3, TASO.size.y), Vector3(TASO.get_center().x, KANSI - 0.15, TASO.get_center().y)))


## Paaluparit, niskapalkit ja ristituet vedenpinnan ja kannen välissä.
static func _pukit(r: StaticBody3D, z0: float, pohja: Callable) -> void:
	for s: float in [KULKU.x + 0.12, KULKU.y - 0.12]:
		B.mesh(r, B.boxm(Vector3(0.09, 0.17, TASO.position.y - z0)), Vector3(s, KANSI - 0.13, (TASO.position.y + z0) / 2.0), TUMMA)
	for x: float in [TASO.position.x + 0.12, TASO.get_center().x, TASO.end.x - 0.12]:
		B.mesh(r, B.boxm(Vector3(0.1, 0.18, TASO.size.y - 0.04)), Vector3(x, KANSI - 0.135, TASO.get_center().y), TUMMA)
	for z: float in [TASO.position.y + 0.03, TASO.end.y - 0.03]:
		B.mesh(r, B.boxm(Vector3(TASO.size.x, 0.18, 0.05)), Vector3(TASO.get_center().x, KANSI - 0.135, z), TUMMA.lightened(0.1))
	var parit: Array = []  # [x0, x1, z]
	var z := z0 + 1.3
	while z < TASO.position.y - 0.6:
		parit.append([KULKU.x + 0.12, KULKU.y - 0.12, z])
		z += 2.1
	for k in 4:
		parit.append([TASO.position.x + 0.12, TASO.end.x - 0.12, lerpf(TASO.position.y + 0.25, TASO.end.y - 0.25, k / 3.0)])
	for p: Array in parit:
		var ala := INF
		for x: float in [p[0], p[1]]:
			var g: float = pohja.call(x, p[2])
			ala = minf(ala, g)
			if g < KANSI - 0.3:
				var hh := KANSI - 0.2 - g + 0.35
				B.mesh(r, B.cyl(0.085, 0.1, hh, 10), Vector3(x, KANSI - 0.2 - hh / 2.0, p[2]), TUMMA.darkened(0.12))
		if ala < -0.6:
			for s: float in [-1.0, 1.0]:
				var x0: float = p[0] if s < 0.0 else p[1]
				var x1: float = p[1] if s < 0.0 else p[0]
				var a := Vector3(x0, KANSI - 0.24, p[2] + s * 0.07)
				var b := Vector3(x1, -0.35, p[2] + s * 0.07)
				var m := B.mesh(r, B.boxm(Vector3(0.05, a.distance_to(b), 0.1)), (a + b) / 2.0, TUMMA.lightened(0.06))
				m.basis = Basis(Quaternion(Vector3.UP, (a - b).normalized()))


static func _raput(r: StaticBody3D, kx: float, z0: float, z1: float, yla: float) -> void:
	var n := maxi(3, roundi((yla - KANSI) / 0.2))
	var lev := KULKU.y - KULKU.x
	var a: Array[Transform3D] = []
	for k in range(1, n + 1):
		a.append(Transform3D(Basis(), Vector3(kx, lerpf(KANSI, yla, k / float(n)) - 0.022, lerpf(z0, z1, (k - 0.5) / n))))
	_lankut(r, Vector3(lev, 0.044, (z0 - z1) / n + 0.04), a, HARMAA.lightened(0.04), Vector3.RIGHT)
	var pit := Vector2(z0 - z1, yla - KANSI)
	var kulma := atan2(pit.y, pit.x)
	for s: float in [-1.0, 1.0]:
		var reisi := B.mesh(r, B.boxm(Vector3(0.05, 0.24, pit.length() + 0.1)), Vector3(kx + s * (lev / 2.0 - 0.04), (KANSI + yla) / 2.0 - 0.13, (z0 + z1) / 2.0), TUMMA)
		reisi.rotation.x = kulma
	# Käsijohde alavirran puolella rappusilta kulkusillalle.
	var kx1 := kx - lev / 2.0 + 0.05
	var kaide: Array[Vector3] = [Vector3(kx1, yla + 0.9, z1 + 0.05), Vector3(kx1, KANSI + 0.92, z0 + 0.1), Vector3(kx1, KANSI + 0.92, TASO.position.y - 0.1)]
	for k in 2:
		B.tube(r, kaide[k], kaide[k + 1], 0.035, Color(0.6, 0.55, 0.46))
	for p: Vector3 in [kaide[0], kaide[1], (kaide[1] + kaide[2]) / 2.0, kaide[2]]:
		var alas := 0.95
		B.mesh(r, B.boxm(Vector3(0.07, alas, 0.07)), p - Vector3(0, alas / 2.0, 0), Color(0.5, 0.45, 0.37))
	var luiska := B.box_shape(Vector3(lev, 0.1, pit.length()), Vector3.ZERO)
	luiska.transform = Transform3D(Basis(Vector3.RIGHT, kulma), Vector3(kx, (KANSI + yla) / 2.0 - 0.05, (z0 + z1) / 2.0))
	r.add_child(luiska)


## Ponkkari: kiilamainen pukki ja jäykkä ponnistuslauta, jonka maalattu pää on veden päällä. Rata numerolaatassa.
static func _ponkkari(r: StaticBody3D, i: int) -> void:
	var z := -i * RATA
	var c: Color = VARIT[i]
	var a := Vector3(-2.0, KANSI + 0.2, z)
	var b := Vector3(0.0, PONKKARI_Y, z)
	var kulma := atan2(b.y - a.y, b.x - a.x)
	var lauta := Node3D.new()
	lauta.position = a
	lauta.rotation.z = kulma
	r.add_child(lauta)
	var pit := a.distance_to(b)
	for s in 3:  # kolme rinnakkaista lautaa, päissä poikkirimat
		var l := B.mesh(lauta, B.boxm(Vector3(pit, 0.05, 0.145)), Vector3(pit / 2.0, -0.025, (s - 1) * 0.152), Color.WHITE)
		l.material_override = B.shader_mat(LAUTA, {"vari": Color(0.7, 0.58, 0.42), "akseli": Vector3.RIGHT, "siemen": i * 3.0 + s})
		var m := B.mesh(lauta, B.boxm(Vector3(0.34, 0.0515, 0.1465)), Vector3(pit - 0.171, -0.025, (s - 1) * 0.152), Color.WHITE)
		m.material_override = B.shader_mat(LAUTA, {"vari": c, "akseli": Vector3.RIGHT, "maali": 1.0, "karheus": 0.55, "siemen": i + s * 0.7})
	for u: float in [0.12, 0.62]:
		B.mesh(lauta, B.boxm(Vector3(0.09, 0.05, 0.46)), Vector3(pit * u, -0.075, 0), TUMMA)
	# Pukki: kaksi vinoa jalkaparia kannelta laudan alle.
	for s: float in [-1.0, 1.0]:
		for q: Array in [[-1.85, 0.16], [-0.72, 0.38]]:
			B.mesh(r, B.boxm(Vector3(0.09, q[1] - 0.045, 0.07)), Vector3(q[0], KANSI + (q[1] - 0.045) / 2.0 - 0.005, z + s * 0.17), TUMMA.lightened(0.08))
	B.mesh(r, B.boxm(Vector3(0.05, 0.1, 0.42)), Vector3(-0.66, KANSI + 0.16, z), TUMMA.lightened(0.12))
	var l2 := B.sign_plate(r, str(i + 1), Color(0.97, 0.97, 0.95), Color(0.08, 0.06, 0.05), 0.24, 46, c, "lihava", {"laji": Kyltit.EMALI})
	l2.position = Vector3(TASO.end.x + 0.03, KANSI - 0.13, z)
	l2.rotation.y = PI / 2.0
	r.add_child(B.box_shape(Vector3(1.5, 0.35, 0.46), Vector3(-1.3, KANSI + 0.17, z)))


## Teräsputkinen hyppytorni: harittavat jalat, kaidetaso kahden metrin korkeudella kannesta ja lauta joelle.
static func _torni(r: StaticBody3D) -> void:
	var c := TORNI
	var k := TORNI_K
	var ala := KANSI
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var jalka := Vector3(c.x + sx * (k + 0.13), ala, c.z + sz * (k + 0.1))
			var yla := Vector3(c.x + sx * k, c.y, c.z + sz * k)
			B.tube(r, jalka, yla, 0.028, TERAS)
			B.mesh(r, B.cyl(0.07, 0.07, 0.015, 12), jalka + Vector3(0, 0.008, 0), TERAS.darkened(0.25))
			if not (sz > 0.0):
				B.tube(r, yla, yla + Vector3(0, 0.95, 0), 0.024, TERAS)
			else:
				B.tube(r, yla, yla + Vector3(0, 0.95, -0.12), 0.024, TERAS)
		# Sivukaide ja vinotuki.
		B.tube(r, Vector3(c.x + sx * k, c.y + 0.95, c.z - k), Vector3(c.x + sx * k, c.y + 0.95, c.z + k - 0.12), 0.024, TERAS)
		B.tube(r, Vector3(c.x + sx * k, c.y + 0.5, c.z - k), Vector3(c.x + sx * k, c.y + 0.5, c.z + k - 0.06), 0.018, TERAS)
		B.tube(r, Vector3(c.x + sx * (k + 0.1), ala + 0.5, c.z - k - 0.07), Vector3(c.x + sx * (k + 0.03), c.y - 0.15, c.z + k), 0.018, TERAS)
	for z: float in [-k, k]:
		B.tube(r, Vector3(c.x - k, c.y - 0.03, c.z + z), Vector3(c.x + k, c.y - 0.03, c.z + z), 0.028, TERAS)
	for m in 8:  # tason lankut
		var l := B.mesh(r, B.boxm(Vector3(0.148, 0.04, k * 2.0 + 0.1)), Vector3(c.x - k + 0.08 + m * 0.156, c.y + 0.02, c.z), Color.WHITE)
		l.material_override = B.shader_mat(LAUTA, {"vari": Color(0.6, 0.5, 0.38), "akseli": Vector3.BACK, "siemen": m * 1.3})
	# Hyppylauta tason etureunan yli.
	var h := B.mesh(r, B.boxm(Vector3(0.44, 0.045, 2.1)), Vector3(c.x, c.y + 0.065, c.z + 0.75), Color.WHITE)
	h.material_override = B.shader_mat(LAUTA, {"vari": Color(0.72, 0.62, 0.46), "akseli": Vector3.BACK, "siemen": 5.0})
	var h2 := B.mesh(r, B.boxm(Vector3(0.445, 0.047, 0.3)), Vector3(c.x, c.y + 0.065, c.z + 1.66), Color.WHITE)
	h2.material_override = B.shader_mat(LAUTA, {"vari": Color(0.93, 0.92, 0.88), "akseli": Vector3.BACK, "maali": 1.0})
	# Tikkaat takana (rannan puolella).
	for sx: float in [-0.2, 0.2]:
		B.tube(r, Vector3(c.x + sx, ala, c.z - k - 0.5), Vector3(c.x + sx, c.y + 0.02, c.z - k - 0.03), 0.022, TERAS)
	for m in 7:
		var u := (m + 1) / 8.0
		var p := Vector3(c.x, lerpf(ala, c.y, u), lerpf(c.z - k - 0.5, c.z - k - 0.03, u))
		B.tube(r, p - Vector3(0.2, 0, 0), p + Vector3(0.2, 0, 0), 0.016, TERAS)
	r.add_child(B.box_shape(Vector3(k * 2.0 + 0.2, 2.0, k * 2.0 + 0.2), Vector3(c.x, KANSI + 1.0, c.z)))


## Uimatikkaat leveän pään joenpuoleisessa reunassa: kaarevat käsijohteet ja askelmat veden alle.
static func _tikkaat(r: StaticBody3D) -> void:
	var x := -1.35
	var z := TASO.end.y
	for s: float in [-0.23, 0.23]:
		var kaari: Array[Vector3] = [Vector3(x + s, KANSI, z - 0.42), Vector3(x + s, KANSI + 0.62, z - 0.4)]
		for k in 7:
			var a := PI - k / 6.0 * PI
			kaari.append(Vector3(x + s, KANSI + 0.62 + sin(a) * 0.24, z - 0.16 + cos(a) * 0.24))
		kaari.append(Vector3(x + s, -1.0, z + 0.1))
		for k in kaari.size() - 1:
			if kaari[k].distance_to(kaari[k + 1]) > 0.01:
				B.tube(r, kaari[k], kaari[k + 1], 0.021, TERAS.lightened(0.1))
	for k in 5:
		var y := KANSI - 0.25 - k * 0.29
		B.mesh(r, B.boxm(Vector3(0.46, 0.025, 0.07)), Vector3(x, y, z + 0.1), TERAS)


## Pelastusrengas tolpassa köysineen.
static func _rengas(r: StaticBody3D) -> void:
	var p := Vector3(TASO.position.x + 0.14, KANSI, -4.6)
	B.mesh(r, B.boxm(Vector3(0.09, 1.7, 0.09)), p + Vector3(0, 0.85, 0), Color(0.93, 0.92, 0.88))
	B.mesh(r, B.boxm(Vector3(0.03, 0.5, 0.62)), p + Vector3(0.06, 1.3, 0), Color(0.93, 0.92, 0.88))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.2
	ring.outer_radius = 0.34
	ring.rings = 28
	ring.ring_segments = 12
	B.mesh(r, ring, p + Vector3(0.14, 1.28, 0), Color(0.95, 0.38, 0.1), Vector3(0, 0, 90))
	for k in 4:
		var a := k * PI / 2.0 + PI / 4.0
		var nauha := B.mesh(r, B.cyl(0.076, 0.076, 0.1, 12), p + Vector3(0.14, 1.28 + sin(a) * 0.27, cos(a) * 0.27), Color(0.97, 0.97, 0.95))
		nauha.basis = Basis(Quaternion(Vector3.UP, Vector3(0, cos(a), -sin(a))))
	B.mesh(r, B.cyl(0.012, 0.012, 0.1, 6), p + Vector3(0.1, 1.52, 0), TUMMA, Vector3(0, 0, 90))
