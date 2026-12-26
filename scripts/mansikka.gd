extends RefCounted
## Yksi mansikka, jonka voi puraista: tyvi ja kärki ovat umpinaisia paloja, joilla on omat päätypintansa. Kun kärki piilotetaan, tyvessä
## näkyy haukattu pinta (vaalea ydin, punainen reuna, hampaan jäljet). Kermahuppu on oma palansa kärjen päällä.
## Kehys: +Y verhiöön, kärki -Y, origo hartioiden alla. Mitat metreinä, hieman torimansikkaa isompi.
## Käyttö: rasvanappi_kermamansikka.gd (lähikuva) ja rasvanappi_game.gd (mansikat lattialla).

const B := preload("res://scripts/build.gd")
const KERMA := preload("res://shaders/kermavaahto.gdshader")

const R := 0.0185  # hartian säde
const L := 0.043  # pituus verhiöstä kärkeen
const YLA := 0.010  # hartian korkeus origosta
const KARKI_Y := YLA - L  # kärjen korkeus
const OTE_Y := YLA + 0.0085  # sormien ote verhiön kohdalta
const HAUKKU := 0.50  # puraisun kohta (0 = verhiö, 1 = kärki)


static func sade(u: float) -> float:
	var x := maxf(0.0, u - 0.2) / 0.8
	return R * sin(PI / 2.0 * minf(1.0, (u + 0.13) / 0.33)) * pow(maxf(0.0, 1.0 - pow(x, 1.45)), 0.78)


## Puraisun reuna kulmassa a: vino ja hampaiden jäljiltä aaltoileva.
static func _raja(a: float) -> float:
	return HAUKKU + 0.07 * cos(a - 0.6) + 0.022 * cos(5.0 * a)


## Solmu, jossa lapset Tyvi, Karki ja Kerma (piilossa).
static func tee(siemen := 1, kermaa := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Mansikka"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var pun := Color(0.78, 0.05, 0.07).lightened(rng.randf_range(-0.04, 0.05))
	for osa: Array in [["Tyvi", false], ["Karki", true]]:
		var mi := MeshInstance3D.new()
		mi.name = osa[0]
		mi.mesh = _pala(osa[1], pun)
		var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
		m.roughness = 0.32
		mi.material_override = m
		n.add_child(mi)
	var vihrea := Color(0.23, 0.5, 0.15)
	var tyvi: Node3D = n.get_node("Tyvi")
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.25
		var lehti := B.mesh(tyvi, B.sphere(0.5, 8), Vector3(cos(a) * 0.0105, YLA + 0.0012, sin(a) * 0.0105), vihrea.lightened(0.12 * (k % 2)))
		lehti.basis = Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.25 if k % 3 == 0 else -0.22) * Basis.from_scale(Vector3(0.0145, 0.0018, 0.0058))
	B.mesh(tyvi, B.cyl(0.0014, 0.0019, 0.016, 7), Vector3(0, YLA + 0.008, 0), vihrea.darkened(0.15))
	if kermaa:
		var ke := MeshInstance3D.new()
		ke.name = "Kerma"
		ke.mesh = _huppu()
		ke.material_override = kerma_aine(siemen)
		ke.visible = false
		n.add_child(ke)
	return n


static func _pala(karki: bool, pun: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	var n := 14
	var kyl := func(r: int, k: int) -> Vector3:
		var a := TAU * k / seg
		var u := lerpf(_raja(a), 1.0, float(r) / n) if karki else lerpf(0.0, _raja(a), float(r) / n)
		var kuhmu := 1.0 + 0.03 * sin(3.0 * a + 1.0) * (1.0 - u)
		return Vector3(cos(a) * sade(u) * kuhmu, YLA - u * L, sin(a) * sade(u) * kuhmu)
	var iho := func(v: Vector3) -> Color:
		var u := clampf((YLA - v.y) / L, 0.0, 1.0)
		return pun.lightened(0.22 * pow(1.0 - u, 3.0)).darkened(0.18 * u * u)
	st.set_smooth_group(0)
	for r in n:
		for k in seg:
			for v: Vector3 in [kyl.call(r, k), kyl.call(r + 1, k), kyl.call(r, k + 1), kyl.call(r, k + 1), kyl.call(r + 1, k), kyl.call(r + 1, k + 1)]:
				st.set_color(iho.call(v))
				st.add_vertex(v)
	# Päätypinnat: verhiön alla kansi, puraisussa kovera pinta. Tyven haukku osoittaa alas ja kärjen ylös.
	var ydin := Vector3(0, YLA - HAUKKU * L + (0.0035 if not karki else 0.002), 0)
	var kehat := 6
	var haukku := func(q: int, k: int) -> Vector3:
		var w := float(q) / kehat
		var reuna: Vector3 = kyl.call(0 if karki else n, k)
		var v := ydin.lerp(reuna, w)
		v.y += 0.0009 * sin(9.0 * TAU * k / seg + w * 5.0) * w * (1.0 - w) * 4.0
		return v
	var liha := func(w: float) -> Color:
		if w < 0.35:
			return Color(1.0, 0.9, 0.84).lerp(Color(0.98, 0.62, 0.55), w / 0.35)
		return Color(0.98, 0.62, 0.55).lerp(Color(0.86, 0.13, 0.12), pow((w - 0.35) / 0.65, 0.8))
	st.set_smooth_group(1)
	for q in kehat:
		for k in seg:
			var nelja := [[q, k], [q + 1, k], [q, k + 1], [q, k + 1], [q + 1, k], [q + 1, k + 1]]
			if not karki:
				nelja.reverse()
			for e: Array in nelja:
				st.set_color(liha.call(float(e[0]) / kehat))
				st.add_vertex(haukku.call(e[0], e[1]))
	if not karki:
		st.set_smooth_group(2)
		for k in seg:
			for v: Vector3 in [Vector3(0, YLA, 0), kyl.call(0, k), kyl.call(0, k + 1)]:
				st.set_color(pun.lightened(0.3))
				st.add_vertex(v)
	# Siemenet: pienet kellertävät pisarat lomittain, pinnasta hieman koholla.
	st.set_smooth_group(3)
	for r in 9:
		var u := 0.12 + r * 0.095
		var kpl := maxi(4, roundi(sade(u) / R * 11.0))
		for k in kpl:
			var a := TAU * (k + 0.5 * (r % 2)) / kpl
			if (u > _raja(a) + 0.03) != karki or absf(u - _raja(a)) < 0.03:
				continue
			var ulos := Vector3(cos(a), 0.12 - 0.5 * u, sin(a)).normalized()
			var p := Vector3(cos(a) * sade(u), YLA - u * L, sin(a) * sade(u)) + ulos * 0.0001
			var sivu := ulos.cross(Vector3.UP).normalized()
			var alas := ulos.cross(sivu).normalized()
			var nurkat := [p + alas * 0.0013, p + sivu * 0.00075, p - alas * 0.0013, p - sivu * 0.00075]
			for j in 4:
				for v: Vector3 in [p + ulos * 0.0006, nurkat[j], nurkat[(j + 1) % 4]]:
					st.set_color(Color(0.93, 0.76, 0.3))
					st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Kermavaahto, jossa on ruskeita raitoja ja pisteitä. Eri siemen antaa eri kuvion.
static func kerma_aine(siemen: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = KERMA
	m.set_shader_parameter("siirto", Vector3(31.0, 47.0, 13.0) * (1 + posmod(siemen, 40)))
	return m


## Kermahuppu kärjen päällä: sormesta sipaistu, epätasainen reuna ja kippura päässä.
static func _huppu() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var m := 44
	for i in n + 1:
		var w := float(i) / n
		for j in m:
			var a := TAU * j / m
			var alku := 0.60 + 0.07 * sin(2.0 * a + 0.7) + 0.035 * sin(5.0 * a)
			var u := lerpf(alku, 1.0, minf(w / 0.72, 1.0))
			var pyor := sin(minf(w / 0.3, 1.0) * PI * 0.5)
			var r := sade(u) + 0.0058 * pyor * (1.0 + 0.16 * sin(3.0 * a + w * 6.0) + 0.1 * cos(5.0 * a - w * 4.0))
			var paa := maxf(0.0, w - 0.72) / 0.28
			r *= sqrt(maxf(0.0, 1.0 - pow(paa, 1.7)))
			var kippura := Vector3(0.0045, 0, 0.002) * paa * paa
			st.set_smooth_group(0)
			st.add_vertex(Vector3(cos(a) * r, YLA - u * L - 0.0135 * paa, sin(a) * r) + kippura)
	for i in n:
		for j in m:
			var a := i * m + j
			var b := i * m + (j + 1) % m
			for ix: int in [a, a + m, b, b, a + m, b + m]:
				st.add_index(ix)
	st.generate_normals()
	return st.commit()


## Litistynyt mansikka lattiassa (säde n. 5 cm): epätasainen punainen läntti, vaaleampi hedelmäliha, siemenet ja verhiö.
static func lantti(siemen: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Lantti"
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var seg := 44
	var v1 := rng.randf() * TAU
	var v2 := rng.randf() * TAU
	for kerros: Array in [[1.0, 0.0, Color(0.62, 0.03, 0.05)], [0.62, 0.003, Color(0.9, 0.2, 0.18)], [0.3, 0.006, Color(0.98, 0.55, 0.48)]]:
		for k in seg:
			var v: Array = []
			for kk: int in [k, k + 1]:
				var a := TAU * (kk % seg) / seg
				var r: float = 0.036 * kerros[0] * (1.0 + 0.22 * sin(5.0 * a + v1) + 0.16 * sin(9.0 * a + v2) + 0.12 * sin(2.0 * a))
				v.append(Vector3(cos(a) * r, kerros[1], sin(a) * r))
			for q: Vector3 in [Vector3(0, float(kerros[1]) + 0.0025, 0), v[0], v[1]]:
				st.set_color(kerros[2])
				st.add_vertex(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	m.roughness = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	n.add_child(mi)
	for k in 5:  # pisarat ympärillä
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.05, 0.075)
		var pisara := B.mesh(n, B.sphere(rng.randf_range(0.003, 0.007), 8), Vector3(cos(a) * d, 0.0008, sin(a) * d), Color(0.7, 0.04, 0.06))
		pisara.scale = Vector3(1.0, 0.25, 1.0)
	for k in 6:
		var a := TAU * k / 6.0
		var lehti := B.mesh(n, B.sphere(0.5, 8), Vector3(0.012 + cos(a) * 0.009, 0.0095, -0.008 + sin(a) * 0.009), Color(0.23, 0.5, 0.15))
		lehti.basis = Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.0145, 0.0018, 0.0058))
	return n
