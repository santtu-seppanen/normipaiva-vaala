extends RefCounted
## EU-lomakkeen pelin (eu_lomake_game.gd) esineet pirtin pöydällä: puukolla vuoltu kumipäinen lyijykynä, mainoskuulakärkikynä,
## auki oleva ruutuvihko, ruskea kirjekuori, paksu tukiopas ja kahvikattaus. Kynien origo on kärjessä ja runko +Y:hyn.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Ravintola := preload("res://scripts/ravintola.gd")
const Paperit := preload("res://scripts/eu_paperit.gd")
const PINTA := preload("res://shaders/bingopinta.gdshader")

const KYNA_R := 0.0037
const KUULA_R := 0.0052
const KYNA_L := 0.1660  # lyijykynän pituus kärjestä kumiin
const KUORI := Vector2(0.324, 0.229)


static func _rengas(r: float, y: float, n: int, epatasa := 0.0, kulma := 0.0) -> PackedVector3Array:
	var a := PackedVector3Array()
	for i in n:
		var k := kulma + i * TAU / n
		var rr := r * (1.0 + epatasa * sin(i * 2.7 + 1.0))
		a.append(Vector3(cos(k) * rr, y, -sin(k) * rr))
	return a


static func lyijykyna(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Lyijykyna"
	p.add_child(n)
	var m := Muoto.new()
	var grafiitti := K.rosteri(Color(0.20, 0.20, 0.22))
	var puu := B.mat(Color(0.86, 0.68, 0.45))
	var lakka := K.emali(Color(0.66, 0.10, 0.09))
	m.loft([_rengas(0.00035, 0.0, 8), _rengas(0.0008, 0.0025, 8), _rengas(0.0012, 0.0060, 8)], grafiitti)
	m.loft([_rengas(0.0012, 0.0060, 7, 0.10, 0.3), _rengas(0.0026, 0.0145, 7, 0.09, 0.3), _rengas(0.0036, 0.0230, 7, 0.10, 0.3)], puu, true, 15.0)  # puukon lastut: tasaiset sivut
	m.loft([_rengas(KYNA_R, 0.0215, 6), _rengas(KYNA_R, 0.1480, 6)], lakka, true, 20.0)
	# Metalliholkki: kaksi puristettua uraa, sitten käytetty punainen kumi
	var holkki := K.rosteri(Color(0.80, 0.66, 0.34))
	var pr: Array = [Vector2(0.00385, 0.1455)]
	for u: float in [0.1475, 0.1535]:
		pr.append_array([Vector2(0.00390, u), Vector2(0.00355, u + 0.0005), Vector2(0.00355, u + 0.0011), Vector2(0.00390, u + 0.0016)])
	pr.append_array([Vector2(0.00390, 0.1580), Vector2(0.00360, 0.1582)])
	m.sorvi(Vector3.ZERO, Vector3.UP, pr, holkki, 18)
	m.solmu(n, "Runko")
	var k := Muoto.new()
	k.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0035, 0.1576), Vector2(0.0035, 0.1640), Vector2(0.0031, 0.1653)], B.mat(Color(0.78, 0.36, 0.33)), 18)
	k.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0031, 0.1653), Vector2(0.0022, KYNA_L), Vector2(0.0, KYNA_L)], B.mat(Color(0.40, 0.23, 0.23)), 18)  # hangattu pää on nokinen
	k.solmu(n, "Kumi")
	return n


## Mainoskynä: valkoinen runko, sininen kumiote, klipsu ja nappi.
static func kuulakyna(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Kuulakarkikyna"
	p.add_child(n)
	var m := Muoto.new()
	var valko := K.emali(Color(0.93, 0.92, 0.88))
	var sini := K.emali(Color(0.10, 0.24, 0.62))
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0004, 0.0), Vector2(0.0011, 0.003), Vector2(0.0013, 0.006)], K.kromi(), 14)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0016, 0.006), Vector2(0.0048, 0.020)], valko, 18)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0050, 0.020), Vector2(0.0054, 0.024), Vector2(0.0054, 0.046), Vector2(0.0050, 0.050)], B.mat(Color(0.12, 0.28, 0.68)), 18)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0050, 0.050), Vector2(0.0050, 0.118), Vector2(0.0046, 0.122)], valko, 18)
	m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.0052, 0.116), Vector2(0.0052, 0.126), Vector2(0.0034, 0.128), Vector2(0.0034, 0.136), Vector2(0.0, 0.138)], sini, 18)
	m.solmu(n, "Runko")
	S.laatikko(n, Vector3(0.0040, 0.040, 0.0016), Vector3(0, 0.102, 0.0078), sini)
	S.laatikko(n, Vector3(0.0040, 0.0030, 0.0036), Vector3(0, 0.1205, 0.0062), sini)
	return n


## Paperiarkin verkko: jako taivutusta varten, UV:t kuvaan.
static func arkki(koko: Vector2, nx := 24, nz := 2) -> Mesh:
	var q := PlaneMesh.new()
	q.size = koko
	q.subdivide_width = nx
	q.subdivide_depth = nz
	return q


static func paperiaine(t: Texture2D, koko: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PINTA
	m.set_shader_parameter("kuva", t)
	m.set_shader_parameter("paperi", 1.0)
	m.set_shader_parameter("karheus", 0.92)
	m.set_shader_parameter("koko", koko)
	return m


## Ruutuvihkon sivun korkeus selästä x (m): taite, kaari ja reuna.
static func _sivu_y(x: float) -> float:
	var u := absf(x) / (Paperit.MITAT.x / 2.0)
	return 0.0042 + 0.0050 * exp(-pow((u - 0.10) / 0.13, 2.0)) - 0.0034 * exp(-pow(u / 0.035, 2.0)) - 0.0010 * u


## Auki oleva ruutuvihko pöydällä (origo selän kohdalla pöydän pinnassa).
static func vihko(p: Node3D, t: Texture2D) -> Node3D:
	var n := Node3D.new()
	n.name = "Ruutuvihko"
	p.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := Paperit.MITAT.y / 2.0
	var hx := Paperit.MITAT.x / 2.0
	var nx := 60
	for i in nx + 1:
		var x := lerpf(-hx, hx, float(i) / nx)
		var d := (_sivu_y(x + 0.0005) - _sivu_y(x - 0.0005)) / 0.001
		for z: float in [-hz, hz]:
			st.set_normal(Vector3(-d, 1, 0).normalized())
			st.set_uv(Vector2(float(i) / nx, 0.0 if z < 0.0 else 1.0))
			st.add_vertex(Vector3(x, _sivu_y(x), z))
	for i in nx:
		for k: int in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + k)
	var mi := MeshInstance3D.new()
	mi.name = "Sivut"
	mi.mesh = st.commit()
	mi.material_override = paperiaine(t, Paperit.MITAT)
	n.add_child(mi)
	# Sivupino sivujen alla ja kannet: reunoista näkyy lehtien raita ja violetti kansi
	for s: float in [-1.0, 1.0]:
		for k in 4:
			S.laatikko(n, Vector3(hx - 0.0025 - k * 0.0002, 0.0006, hz * 2.0 - 0.0008 - 0.0004 * k), Vector3(s * (hx / 2.0 + 0.0004), 0.0010 + k * 0.00045, 0), B.mat(Color(0.93, 0.92, 0.87).darkened(0.05 * (k % 2))))
		S.laatikko(n, Vector3(hx + 0.0015, 0.0007, hz * 2.0 + 0.003), Vector3(s * (hx / 2.0 + 0.0008), 0.00035, 0), K.emali(Color(0.30, 0.26, 0.58)))
	return n


## Ruskea C4-kuori: origo keskellä pöydän pinnassa, suu +X:ssä. Meta "lappa" = läppä (kiertyy saranasta z:n ympäri).
static func kuori(p: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "Kirjekuori"
	p.add_child(n)
	var c := Color(0.76, 0.58, 0.36)
	S.laatikko(n, Vector3(KUORI.x, 0.0005, KUORI.y), Vector3(0, 0.0004, 0), B.mat(c.darkened(0.08)))
	# Etupuoli pullistuu hieman, jotta lomake mahtuu alle
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 16
	var nz := 8
	for i in nx + 1:
		for j in nz + 1:
			var u := float(i) / nx
			var v := float(j) / nz
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3((u - 0.5) * KUORI.x, 0.0009 + 0.0038 * sin(PI * v) * sqrt(minf(1.0, u * 4.0)), (v - 0.5) * KUORI.y))
	for i in nx:
		for j in nz:
			var a := i * (nz + 1) + j
			for q: int in [a, a + nz + 1, a + 1, a + 1, a + nz + 1, a + nz + 2]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Etupuoli"
	mi.mesh = st.commit()
	var mm := StandardMaterial3D.new()
	mm.albedo_color = c
	mm.roughness = 0.85
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mm
	n.add_child(mi)
	var osoite := S.teksti(n, "Vaalan kunta\nMaaseutusihteeri\n91700 VAALA", Vector3(0.0, 0.0053, 0.012), 3, Color(0.10, 0.18, 0.50), "kasin")
	osoite.rotation = Vector3(-PI / 2.0, 0, 0)
	osoite.pixel_size *= 0.95
	var lappa := Node3D.new()
	lappa.name = "Lappa"
	lappa.position = Vector3(KUORI.x / 2.0, 0.0008, 0)
	n.add_child(lappa)
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := KUORI.y / 2.0
	for v: Vector3 in [Vector3(0, 0, -hz), Vector3(0, 0, hz), Vector3(0.045, 0, hz - 0.022), Vector3(0.045, 0, -hz + 0.022)]:
		ls.set_normal(Vector3.UP)
		ls.add_vertex(v)
	for q: int in [0, 2, 1, 0, 3, 2]:
		ls.add_index(q)
	var lm := MeshInstance3D.new()
	lm.mesh = ls.commit()
	lm.material_override = mm
	lappa.add_child(lm)
	n.set_meta("lappa", lappa)
	return n


## Tukiopas: paksu A4-kirjanen, sinisessä kannessa tähtirengas. Kirjanmerkkejä väliin.
static func opas(p: Node3D, pos: Vector3, ry: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Tukiopas"
	p.add_child(n)
	n.position = pos
	n.rotation.y = ry
	var w := 0.21
	var d := 0.297
	var h := 0.019
	S.laatikko(n, Vector3(w - 0.004, h - 0.002, d - 0.004), Vector3(0.001, h / 2.0, 0), B.mat(Color(0.93, 0.92, 0.87)))
	var kansi := K.emali(Color(0.07, 0.20, 0.55))
	S.laatikko(n, Vector3(w, 0.0008, d), Vector3(0, 0.0004, 0), kansi)
	S.laatikko(n, Vector3(w, 0.0008, d), Vector3(0, h - 0.0004, 0), kansi)
	S.laatikko(n, Vector3(0.0010, h, d), Vector3(-w / 2.0, h / 2.0, 0), kansi)
	var e := S.Era.new()
	for i in 12:
		var a := i * TAU / 12.0
		e.lierio(0.0062, 0.0062, 0.0004, Vector3(cos(a) * 0.052, h + 0.0003, 0.035 + sin(a) * 0.052), Color(1.0, 0.83, 0.12), Vector3(0, 18, 0), 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for i in 6:  # kirjanmerkit: revittyä paperia
		e.laatikko(Vector3(0.030, 0.0003, 0.014), Vector3(w / 2.0 - 0.004 + rng.randf() * 0.010, 0.004 + i * 0.0022, -0.12 + i * 0.043), [Color(0.95, 0.90, 0.45), Color(0.96, 0.95, 0.90), Color(0.92, 0.60, 0.55)][i % 3], Vector3(0, rng.randf_range(-9.0, 9.0), 0))
	e.valmis(n, "Tahdet")
	for t: Array in [["TUKIOPAS", 5, -0.098, 0.62], ["VILJELIJÄLLE 1995", 3, -0.064, 0.50], ["164 sivua + liitteet", 3, 0.118, 0.42]]:
		var l := S.teksti(n, t[0], Vector3(0, h + 0.0006, t[2]), t[1], Color(0.97, 0.96, 0.92), "lihava")
		l.rotation = Vector3(-PI / 2.0, 0, 0)
		l.pixel_size *= t[3]
	return n


## Kahvit: kupit [[paikka, korvan kulma]], sokerikko, pullalautanen ja kermanekka pöydän pinnassa.
static func kahvit(p: Node3D, kupit: Array, sokeri: Vector3, pullat: Vector3) -> void:
	var e := S.Era.new()
	for k: Array in kupit:
		Ravintola.kahvikuppi(e, k[0], k[1])
		for r: Array in [[0.0392, 0.0658, 0.0012], [0.0383, 0.0610, 0.0006], [0.0690, 0.0138, 0.0008]]:  # punaiset raidat kupissa ja lautasella
			var t := TorusMesh.new()
			t.inner_radius = r[0] - r[2]
			t.outer_radius = r[0] + r[2]
			t.rings = 28
			t.ring_segments = 6
			e.b.add(t, Transform3D(Basis.IDENTITY, (k[0] as Vector3) + Vector3(0, r[1], 0)), Color(0.72, 0.16, 0.14))
		var a := deg_to_rad(float(k[1]) + 160.0)
		e.laatikko(Vector3(0.095, 0.0016, 0.006), (k[0] as Vector3) + Vector3(cos(a) * 0.012, 0.0165, sin(a) * 0.012) + Vector3(-sin(a), 0, cos(a)) * 0.053, Color(0.74, 0.75, 0.77), Vector3(0, -rad_to_deg(a), 0))
	e.lierio(0.125, 0.080, 0.014, pullat + Vector3(0, 0.007, 0), Color(0.95, 0.94, 0.9), Vector3.ZERO, 28)
	e.lierio(0.118, 0.118, 0.002, pullat + Vector3(0, 0.0135, 0), Color(0.90, 0.89, 0.85), Vector3.ZERO, 28)
	var posliini := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	posliini.roughness = 0.22
	e.valmis(p, "Posliini", posliini)
	var m := Muoto.new()
	m.sorvi(sokeri, Vector3.UP, [Vector2(0, 0), Vector2(0.030, 0), Vector2(0.046, 0.016), Vector2(0.049, 0.036), Vector2(0.043, 0.050), Vector2(0.040, 0.050), Vector2(0.040, 0.040), Vector2(0, 0.040)], K.emali(Color(0.95, 0.94, 0.90)), 22, 50.0)
	m.solmu(p, "Sokerikko")
	var s := S.Era.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 13:
		s.laatikko(Vector3(0.017, 0.011, 0.012), sokeri + Vector3(rng.randf_range(-0.023, 0.023), 0.045 + (i % 3) * 0.006, rng.randf_range(-0.023, 0.023)), Color(0.98, 0.98, 0.97), Vector3(rng.randf_range(-20, 20), rng.randf() * 180.0, rng.randf_range(-20, 20)))
	# Pitkopullan viipaleet: ruskea kuori, vaalea sisus ja raesokeri
	for i in 5:
		var b := Vector3(0, -20.0 + i * 13.0, 58.0)
		var o := pullat + Vector3(-0.052 + i * 0.024, 0.040, 0.006 * (i % 2))
		s.b.add(B.cyl(0.036, 0.036, 0.015, 18), Transform3D(Basis.from_euler(b * PI / 180.0) * Basis.from_scale(Vector3(1.0, 1.0, 1.25)), o), Color(0.62, 0.34, 0.13))
		s.b.add(B.cyl(0.0325, 0.0325, 0.0156, 18), Transform3D(Basis.from_euler(b * PI / 180.0) * Basis.from_scale(Vector3(1.0, 1.0, 1.25)), o), Color(0.93, 0.80, 0.55))
		for r in 5:
			var q := Basis.from_euler(b * PI / 180.0) * Vector3(cos(r * 0.6 - 1.2) * 0.036, rng.randf_range(-0.005, 0.005), sin(r * 0.6 - 1.2) * 0.045)
			s.laatikko(Vector3(0.004, 0.003, 0.003), o + q, Color(0.99, 0.98, 0.95), Vector3(0, r * 40.0, 20))
	s.valmis(p, "Sokeri ja pulla")
