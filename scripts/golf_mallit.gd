extends RefCounted
## Golfin esineet (golf_game.gd, golf_rata.gd, golf_lyonti.gd): mailat, pallo, lippu, reikä ja lyöntipaikan merkit.
## Mailan kehys: origo oikean ja vasemman käden välissä otteen keskellä, -Y vartta pitkin lapaan, +X lavan kärkeen (poispäin
## lyöjästä), lapa osuu suuntaan -Z. Mitat metreinä; varren pituus ALA = otteen keskeltä lavan alareunaan.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const PALLO_R := 0.0214
const OTE_R := 0.0125  # kumiotteen säde (Ote.solve)
const MAILAT := {
	"rauta": {"nimi": "Rautaseiska", "ala": 0.80, "loft": 34.0},
	"wedge": {"nimi": "Lyhyt rauta", "ala": 0.76, "loft": 54.0},
	"putti": {"nimi": "Putteri", "ala": 0.74, "loft": 4.0},
}


static func _kiilto(vari: Color, metal := 0.9, karkeus := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	m.metallic = metal
	m.roughness = karkeus
	return m


## Suulakepuristus: ääriviiva (XY-taso) paksuudella d (-Z..+Z), umpinainen, omat pinnat ja normaalit.
static func levy(ab: PackedVector2Array, d: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := Geometry2D.triangulate_polygon(ab)
	for puoli: float in [-1.0, 1.0]:
		st.set_normal(Vector3(0, 0, puoli))
		for t in range(0, tri.size(), 3):
			var a := ab[tri[t]]
			var b := ab[tri[t + 1]]
			var c := ab[tri[t + 2]]
			# Godotin etupinta on myötäpäivään katsojasta: järjestys valitaan normaalin mukaan.
			var k := (b - a).cross(c - a)
			var kolmio := [a, b, c] if k * puoli < 0.0 else [a, c, b]
			for p: Vector2 in kolmio:
				st.add_vertex(Vector3(p.x, p.y, puoli * d / 2.0))
	var kesk := Vector2.ZERO
	for p in ab:
		kesk += p / ab.size()
	for i in ab.size():
		var p := ab[i]
		var q := ab[(i + 1) % ab.size()]
		var n := (q - p).orthogonal().normalized()
		if n.dot((p + q) / 2.0 - kesk) < 0.0:
			n = -n
		var v := [Vector3(p.x, p.y, -d / 2.0), Vector3(q.x, q.y, -d / 2.0), Vector3(q.x, q.y, d / 2.0), Vector3(p.x, p.y, d / 2.0)]
		var nn := Vector3(n.x, n.y, 0)
		var jarj := [0, 1, 2, 0, 2, 3]
		if (v[1] - v[0]).cross(v[2] - v[0]).dot(nn) > 0.0:
			jarj = [0, 2, 1, 0, 3, 2]
		st.set_normal(nn)
		for j: int in jarj:
			st.add_vertex(v[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Maila: musta kumiote, teräsvarsi, kaula ja kromattu lapa uurteineen (rauta, wedge) tai putterin suora lapa.
static func maila(tyyppi: String) -> Node3D:
	var d: Dictionary = MAILAT[tyyppi]
	var ala: float = d.ala
	var n := Node3D.new()
	n.name = "Maila"
	n.set_meta("tyyppi", tyyppi)
	var kumi := _kiilto(Color(0.09, 0.09, 0.1), 0.0, 0.95)
	var teras := _kiilto(Color(0.78, 0.8, 0.83))
	var kromi := _kiilto(Color(0.72, 0.74, 0.77), 0.95, 0.18)
	_putki(n, 0.115, -0.15, 0.0132, 0.0108, kumi)  # ote: nuppi ylhäällä, kapenee alas
	B.mesh(n, B.sphere(0.0135, 10), Vector3(0, 0.115, 0), Color(0.12, 0.12, 0.13))
	for k in 7:  # otteen uurteet
		B.mesh(n, B.cyl(0.0134 - k * 0.0003, 0.0134 - k * 0.0003, 0.0025, 12), Vector3(0, 0.09 - k * 0.032, 0), Color(0.2, 0.2, 0.21))
	var kaula := -(ala - 0.075)
	_putki(n, -0.15, kaula, 0.0066, 0.0048, teras)
	_putki(n, kaula + 0.055, kaula - 0.012, 0.0072, 0.0072, _kiilto(Color(0.12, 0.12, 0.13), 0.0, 0.5))  # holkki
	var lapa := Node3D.new()
	lapa.name = "Lapa"
	n.add_child(lapa)
	lapa.position = Vector3(0, -ala, 0)
	if tyyppi == "putti":
		_putki(n, kaula, -(ala - 0.02), 0.005, 0.005, teras)
		var ab := PackedVector2Array([Vector2(-0.018, 0.0), Vector2(0.092, 0.0), Vector2(0.097, 0.006), Vector2(0.094, 0.024), Vector2(-0.014, 0.024), Vector2(-0.02, 0.014)])
		lapa.add_child(levy(ab, 0.018, kromi))
		var viiva := B.mesh(lapa, B.boxm(Vector3(0.003, 0.001, 0.018)), Vector3(0.038, 0.0245, 0), Color.WHITE)
		viiva.material_override = B.unshaded(Color(0.9, 0.2, 0.15))
		return n
	_putki(n, kaula, -(ala - 0.03), 0.0075, 0.0078, kromi)
	# Lavan ääriviiva kannasta kärkeen: matala kanta, korkea pyöreä kärki. Loft kallistaa lavan taakse (+Z).
	var ab := PackedVector2Array([Vector2(-0.010, 0.012), Vector2(0.0, 0.002), Vector2(0.02, 0.0), Vector2(0.056, 0.001), Vector2(0.072, 0.006),
		Vector2(0.081, 0.018), Vector2(0.082, 0.034), Vector2(0.076, 0.049), Vector2(0.066, 0.055), Vector2(0.05, 0.05), Vector2(0.008, 0.034), Vector2(-0.008, 0.032)])
	var levyt := Node3D.new()
	lapa.add_child(levyt)
	levyt.rotation.x = deg_to_rad(float(d.loft)) * 0.8
	levyt.add_child(levy(ab, 0.008, kromi))
	var pohja := B.mesh(levyt, B.boxm(Vector3(0.062, 0.012, 0.014)), Vector3(0.038, 0.006, 0.004), Color.WHITE)
	pohja.material_override = kromi
	for k in 7:  # uurteet osumapinnassa
		B.mesh(levyt, B.boxm(Vector3(0.036, 0.0009, 0.0006)), Vector3(0.04, 0.008 + k * 0.0048, -0.0043), Color(0.12, 0.12, 0.13))
	return n


static func _putki(n: Node3D, y0: float, y1: float, r0: float, r1: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = absf(y0 - y1)
	c.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	mi.position = Vector3(0, (y0 + y1) / 2.0, 0)
	n.add_child(mi)


## Golfpallo: valkoinen kuoppapintainen (kuopat normaalikartasta).
static func pallo(koko := 1.0) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = PALLO_R * koko
	s.height = PALLO_R * 2.0 * koko
	s.radial_segments = 24
	s.rings = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.97, 0.97, 0.95)
	m.roughness = 0.35
	m.emission_enabled = true  # hämärässä ja pitkällä matkalla pallo erottuu nurmesta
	m.emission = Color(0.9, 0.9, 0.86)
	m.emission_energy_multiplier = 0.18
	m.normal_enabled = true
	m.normal_texture = _kuopat()
	m.normal_scale = 0.8
	m.uv1_scale = Vector3(2, 1, 1)
	var mi := MeshInstance3D.new()
	mi.name = "Pallo"
	mi.mesh = s
	mi.material_override = m
	return mi


static var _kuoppatex: ImageTexture


static func _kuopat() -> ImageTexture:
	if _kuoppatex != null:
		return _kuoppatex
	var w := 128
	var im := Image.create(w, w, false, Image.FORMAT_RGB8)
	for y in w:
		for x in w:
			var gx := x / 16.0 + (0.5 if (y / 16) % 2 == 1 else 0.0)
			var p := Vector2(fposmod(gx, 1.0) - 0.5, fposmod(y / 16.0, 1.0) - 0.5) * 2.0
			var r := p.length()
			var n := Vector3(0, 0, 1)
			if r < 0.8:
				n = Vector3(-p.x * 0.9, -p.y * 0.9, 1.0).normalized()
			im.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	im.generate_mipmaps(true)
	_kuoppatex = ImageTexture.create_from_image(im)
	return _kuoppatex


## Lippu reiällä: valkoinen salko (origo maassa), kangasviiri ja numero. Viiri osoittaa +X:ään (kutsuja kääntää tuuleen).
static func lippu(nro: int, vari := Color(0.85, 0.15, 0.12)) -> Node3D:
	var n := Node3D.new()
	n.name = "Lippu"
	B.mesh(n, B.cyl(0.011, 0.013, 2.2, 10), Vector3(0, 1.1, 0), Color(0.95, 0.95, 0.92))
	for k in 2:
		B.mesh(n, B.cyl(0.0135, 0.0135, 0.18, 10), Vector3(0, 0.7 + k * 0.7, 0), vari)
	var viiri := Node3D.new()
	viiri.name = "Viiri"
	n.add_child(viiri)
	viiri.position.y = 2.0
	var kangas := MeshInstance3D.new()
	kangas.name = "Kangas"
	kangas.mesh = _viiri_mesh()
	var m := StandardMaterial3D.new()
	m.albedo_color = vari
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	kangas.material_override = m
	viiri.add_child(kangas)
	for s: float in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = str(nro)
		l.font = Kyltit.fontti("lihava")
		l.font_size = 64
		l.pixel_size = 0.0028
		l.modulate = Color.WHITE
		l.outline_size = 0
		l.position = Vector3(0.17, -0.005, 0.012 * s)
		l.rotation.y = 0.0 if s > 0.0 else PI
		viiri.add_child(l)
	return n


## Viirin kangas: 0,46 x 0,3 m, aaltoileva, kapenee kärkeen.
static func _viiri_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 10
	for i in nx:
		for k in 6:
			var ij: Array = [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]][k]
			var u: float = (i + ij[0]) / float(nx)
			var v: float = ij[1]
			var korkeus := lerpf(0.3, 0.2, u)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(u * 0.46, (v - 0.5) * korkeus - 0.03 * u, sin(u * 7.0) * 0.02 * u))
	st.generate_normals()
	return st.commit()


## Reiän kuppi: musta aukko ja valkoinen reunus nurmen tasossa.
## Kahvipurkki (peltinen, punainen, "KAHVI"), korkeus 0,14 m, origo pohjassa.
static func purkki() -> Node3D:
	var n := Node3D.new()
	n.name = "Kahvipurkki"
	const PUNA := Color(0.70, 0.10, 0.08)
	B.mesh(n, B.cyl(0.05, 0.05, 0.136, 28), Vector3(0, 0.07, 0), PUNA)
	B.mesh(n, B.cyl(0.0506, 0.0506, 0.05, 28), Vector3(0, 0.07, 0), Color(0.93, 0.87, 0.70))
	for y: float in [0.003, 0.137]:
		var r := B.mesh(n, B.cyl(0.0525, 0.0525, 0.006, 28), Vector3(0, y, 0), Color.WHITE)
		r.material_override = _kiilto(Color(0.80, 0.80, 0.78), 0.8, 0.35)
	B.mesh(n, B.cyl(0.047, 0.047, 0.002, 28), Vector3(0, 0.1405, 0), Color(0.05, 0.05, 0.05))  # suu, sisus pimeä
	# Teksti kiertää purkkia kirjain kerrallaan: yhtenä levynä sen reunat törröttäisivät kaarevan pinnan ulkopuolella.
	var f := ThemeDB.fallback_font
	const PX := 0.00055
	const SADE := 0.0514
	var leveys := f.get_string_size("KAHVI", HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * PX
	for k in 3:
		var x := -leveys / 2.0
		for c in "KAHVI":
			var w := f.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * PX
			var a := k * TAU / 3.0 + (x + w / 2.0) / SADE
			x += w
			var l := Label3D.new()
			l.text = c
			l.font_size = 48
			l.pixel_size = PX
			l.modulate = Color(0.35, 0.12, 0.06)
			l.outline_size = 0
			l.double_sided = false  # takakyljen teksti ei näy purkin reunojen ohi
			l.position = Vector3(sin(a) * SADE, 0.07, cos(a) * SADE)
			l.rotation.y = a
			n.add_child(l)
	return n


## Banderolli lakanasta kahden koivuriu'un välissä: kangas roikkuu keskeltä ja aaltoilee, teksti maalilla (SubViewport). Origo riukujen
## välissä maassa, luetaan -Z-puolelta. h = kankaan yläreuna.
static func banderolli(teksti: String, leveys := 3.6, h := 3.1) -> Node3D:
	var n := Node3D.new()
	n.name = "Banderolli"
	const KORKEUS := 0.62
	for s: float in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.026, 0.036, h + 0.75, 10), Vector3(s * (leveys / 2.0 + 0.12), (h + 0.35) / 2.0 - 0.2, 0), Color(0.90, 0.89, 0.84))
		for k in 7:
			B.mesh(n, B.boxm(Vector3(0.05, 0.016, 0.03)), Vector3(s * (leveys / 2.0 + 0.12), 0.35 + k * 0.42, -0.018), Color(0.13, 0.12, 0.11), Vector3(0, 20.0 * k, 0))
		for y: float in [h - 0.02, h - KORKEUS + 0.03]:
			B.tube(n, Vector3(s * (leveys / 2.0 + 0.12), y + 0.03, 0), Vector3(s * (leveys / 2.0 - 0.02), y, 0), 0.006, Color(0.72, 0.62, 0.42))
	var vp := SubViewport.new()
	vp.size = Vector2i(1152, 208)
	vp.transparent_bg = false
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	n.add_child(vp)
	var tausta := ColorRect.new()
	tausta.color = Color(0.93, 0.91, 0.84)
	tausta.size = Vector2(1152, 208)
	vp.add_child(tausta)
	for y: float in [12.0, 184.0]:
		var r := ColorRect.new()
		r.color = Color(0.12, 0.35, 0.2)
		r.position = Vector2(0, y)
		r.size = Vector2(1152, 12)
		vp.add_child(r)
	var l := Label.new()
	l.text = teksti
	l.size = Vector2(1152, 208)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 116)
	l.add_theme_color_override("font_color", Color(0.12, 0.35, 0.2))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.35, 0.2))
	l.add_theme_constant_override("outline_size", 6)
	vp.add_child(l)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 36
	const NY := 5
	for j in NY + 1:
		for i in NX + 1:
			var u := float(i) / NX
			var v := float(j) / NY
			var roikku := 0.10 * (1.0 - pow(2.0 * u - 1.0, 2.0))
			st.set_uv(Vector2(1.0 - u, v))
			st.add_vertex(Vector3((u - 0.5) * leveys, h - roikku - v * KORKEUS, 0.035 * sin(u * 17.0 + v * 1.3) * (0.4 + 0.6 * v)))
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			for k: int in [a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = vp.get_texture()
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	n.add_child(mi)
	return n


## Neittävän Openin pokaali: kahvipurkki lepän kannosta sahatulla jalalla, korvina kaksi taivutettua lusikkaa ja messinkilaatta
## (nimet kaiverrettu puukolla). Origo jalan pohjassa, korkeus 0,23 m.
static func pokaali() -> Node3D:
	var n := Node3D.new()
	n.name = "Pokaali"
	const JALKA := Color(0.50, 0.33, 0.19)
	B.mesh(n, B.cyl(0.062, 0.068, 0.05, 24), Vector3(0, 0.025, 0), JALKA)
	B.mesh(n, B.cyl(0.0615, 0.0615, 0.003, 24), Vector3(0, 0.0512, 0), Color(0.80, 0.62, 0.40))
	B.mesh(n, B.cyl(0.02, 0.028, 0.035, 16), Vector3(0, 0.068, 0), JALKA.darkened(0.15))
	var pu := purkki()
	pu.position.y = 0.085
	n.add_child(pu)
	var teras := _kiilto(Color(0.86, 0.86, 0.84), 0.95, 0.22)
	for s: float in [-1.0, 1.0]:  # lusikan varsi kaartuu korvaksi, pesä yläpäässä
		var ed := Vector3(s * 0.049, 0.118, 0)
		for k in range(1, 9):
			var a := -PI * 0.42 + k * PI * 0.84 / 8.0
			var q := Vector3(s * (0.049 + 0.036 * cos(a) - 0.036 * cos(PI * 0.42)), 0.155 + 0.042 * sin(a) / sin(PI * 0.42), 0)
			var pala := B.mesh(n, B.cyl(0.0032, 0.0032, ed.distance_to(q) + 0.002, 8), (ed + q) / 2.0, Color.WHITE)
			pala.basis = Basis(Quaternion(Vector3.UP, (q - ed).normalized()))
			pala.material_override = teras
			ed = q
		var pesa := B.mesh(n, B.sphere(0.014, 14), ed + Vector3(s * 0.006, 0.012, 0), Color.WHITE)
		pesa.scale = Vector3(0.45, 1.35, 1.0)
		pesa.material_override = teras
	var la := B.mesh(n, B.boxm(Vector3(0.062, 0.026, 0.003)), Vector3(0, 0.026, 0.066), Color.WHITE)
	la.material_override = _kiilto(Color(0.83, 0.66, 0.30), 0.9, 0.3)
	var l := Label3D.new()
	l.text = "NEITTÄVÄN\nOPEN"
	l.font = Kyltit.fontti("antiikva")
	l.font_size = 40
	l.pixel_size = 0.00024
	l.modulate = Color(0.18, 0.12, 0.05)
	l.outline_size = 0
	l.line_spacing = -8.0
	l.position = Vector3(0, 0.026, 0.07)  # 2,5 mm laatasta: kaukana origosta pinnat pyöristyvät noin millimetriin
	n.add_child(l)
	return n


static func kuppi() -> Node3D:
	var n := Node3D.new()
	n.name = "Reika"
	var musta := B.mesh(n, B.cyl(0.062, 0.062, 0.004, 24), Vector3(0, 0.006, 0), Color.BLACK)
	musta.material_override = B.unshaded(Color(0.02, 0.02, 0.02))
	var rengas := TorusMesh.new()
	rengas.inner_radius = 0.06
	rengas.outer_radius = 0.07
	rengas.rings = 24
	rengas.ring_segments = 6
	var r := MeshInstance3D.new()
	r.mesh = rengas
	r.material_override = _kiilto(Color(0.94, 0.94, 0.9), 0.0, 0.7)
	r.position.y = 0.004
	r.scale.y = 0.4
	n.add_child(r)
	return n
