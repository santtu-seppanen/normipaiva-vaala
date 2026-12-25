extends RefCounted
## Kaivonrengasnuotio (mokki.gd _build_nuotio): tavallinen 800 mm:n betoninen kaivonrengas osaksi maahan upotettuna, ympärillä
## harmaa sorakenttä ja vieressä teräsputki, jonka varassa kääntyy pyöreä grilliritilä. Yläreunassa on renkaan uurreliitos
## (ulkoreuna korkeampi, sisällä porras). Kuumuus on lohkonut reunaa ja halkaissut kylkeä, ja sisäpinta on noessa.
## Origo: renkaan keskellä maan pinnalla.

const B := preload("res://scripts/build.gd")
const Halkopino := preload("res://scripts/halkopino.gd")

const SISA := 0.40     # sisäsäde (800 mm:n rengas)
const ULKO := 0.49     # ulkosäde: seinämä 90 mm
const REUNA := 0.38    # yläreuna maasta (500 mm:n renkaasta 120 mm on maassa)
const PORRAS := 0.03   # uurreliitoksen sisäportaan syvyys
const TUHKA := 0.10    # tuhkan pinta renkaan sisällä
const SORA := 1.45     # sorakentän säde (kivet harvenevat reunassa)
const RITILA_Y := 0.66  # grilliritilän korkeus: 28 cm reunan yllä, halot ja liekit mahtuvat alle
const RITILA_R := 0.27
const PUTKI := 0.58    # ritilän putken etäisyys keskeltä
const OSAT := 192  # lohkeamien särö vaatii tiheän jaon (96:lla särö näytti sahalaidalta)

## Lohkeamat yläreunassa: [kulma rad, puolileveys rad, syvyys m].
const LOHKEAMAT := [[0.95, 0.17, 0.05], [3.75, 0.10, 0.03], [5.35, 0.07, 0.022]]


## Betonirengas. suunta = ritilän putken suunta (vaakataso). Palauttaa juuren, jossa on myös törmäys.
static func rakenna(parent: Node3D, suunta: Vector3) -> StaticBody3D:
	var runko := StaticBody3D.new()
	runko.name = "Kaivonrengas"
	parent.add_child(runko)
	var cs := CollisionShape3D.new()
	var sy := CylinderShape3D.new()
	sy.radius = ULKO
	sy.height = REUNA
	cs.shape = sy
	cs.position.y = REUNA / 2.0
	runko.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.name = "Rengas"
	mi.mesh = _rengas()
	mi.material_override = B.shader_mat("res://shaders/betonirengas.gdshader", {"ymparys": TAU * ULKO})
	runko.add_child(mi)
	_tuhka(runko)
	_ritila(runko, suunta.normalized())
	return runko


## Profiili ulkoa yli reunan sisään: [säde, korkeus, noki]. Peräkkäiset pisteet ovat omia pintojaan (terävät särmät).
static func _profiili() -> Array:
	return [[ULKO, -0.12, 0.0], [ULKO, 0.1, 0.0], [ULKO, REUNA - 0.13, 0.0], [ULKO, REUNA - 0.012, 0.6], [ULKO - 0.012, REUNA, 0.8],
		[SISA + 0.045, REUNA, 1.0], [SISA + 0.038, REUNA - PORRAS, 1.1], [SISA + 0.01, REUNA - PORRAS, 1.2],
		[SISA, REUNA - PORRAS - 0.01, 1.2], [SISA, 0.2, 1.3], [SISA, 0.02, 1.3]]


static func _rengas() -> ArrayMesh:
	var prof := _profiili()
	var matka: Array[float] = [prof[0][1]]  # kuvion pystykoordinaatti kulkee profiilia pitkin: reunan yli ilman säteittäisiä raitoja
	for k in range(1, prof.size()):
		matka.append(matka[k - 1] + Vector2(prof[k][0], prof[k][1]).distance_to(Vector2(prof[k - 1][0], prof[k - 1][1])))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var piste := func(k: int, i: int) -> Dictionary:
		var a := TAU * i / OSAT
		var r: float = prof[k][0]
		var y: float = prof[k][1]
		var murto := 0.0
		for l in LOHKEAMAT:  # ulkoreunasta puuttuu pala: yläpinta painuu ja kylki vetäytyy
			var d := absf(angle_difference(a, l[0])) / float(l[1])
			if d < 1.0 and k >= 2 and k <= 5:
				var s: float = float(l[2]) * pow(1.0 - d * d, 0.7) * (1.0 + 0.16 * sin(a * 27.0 + float(l[0])) + 0.07 * sin(a * 53.0))
				if k == 2:
					y -= s * 0.5
				elif k == 3:
					r -= s * 0.5
					y -= s * 0.9
				else:
					y -= s * (0.9 if k == 4 else 0.35)
				murto = 1.0 if k in [3, 4] else 0.0
		r += 0.0025 * sin(a * 3.0 + 0.7) + 0.0015 * sin(a * 11.0)  # käsin valettu: ei aivan pyöreä
		return {"p": Vector3(cos(a) * r, y, sin(a) * r), "uv": Vector2(float(i) / OSAT, matka[k]),
			"c": Color(clampf(prof[k][2] / 1.3, 0, 1), murto, clampf(y / 0.6, 0, 1))}
	for k in prof.size() - 1:
		st.set_smooth_group(k + 1)
		for i in OSAT:
			var a: Dictionary = piste.call(k, i)
			var b: Dictionary = piste.call(k, i + 1)
			var c: Dictionary = piste.call(k + 1, i + 1)
			var d: Dictionary = piste.call(k + 1, i)
			for v in [a, b, c, a, c, d]:
				st.set_uv(v.uv)
				st.set_color(v.c)
				st.add_vertex(v.p)
	st.generate_normals()
	return st.commit()


## Tuhka, hiilenpalat ja kaksi loppuun palanutta kekälettä: sammunutkin tulisija näyttää käytetyltä.
static func _tuhka(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rengas := [0.0, 0.12, 0.25, SISA + 0.004]
	var piste := func(k: int, i: int) -> Vector3:
		var a := TAU * i / 24.0
		var r: float = rengas[k]
		return Vector3(cos(a) * r, TUHKA + 0.014 * sin(a * 3.0 + k * 1.9) * (1.0 if k in [1, 2] else 0.0) + 0.02 * (1.0 - r / SISA), sin(a) * r)
	st.set_smooth_group(0)
	for k in 3:
		for i in 24:
			for v in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:  # normaalit ylös
				st.add_vertex(piste.call(v[0], v[1]))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Tuhka"
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/ground.gdshader", {
		"color_a": Color(0.2, 0.19, 0.18), "color_b": Color(0.5, 0.485, 0.46), "scale": 1.3,
		"fine_scale": 5.0, "bump": 0.5, "roughness_v": 1.0, "stripes": 0.0})
	parent.add_child(mi)
	for k in 9:
		var a := k * 2.4 + 0.5
		var r := 0.13 + 0.022 * k
		var pala := B.mesh(parent, B.boxm(Vector3(0.05, 0.03, 0.035)), Vector3(cos(a) * r, TUHKA + 0.016, sin(a) * r), Color(0.05, 0.045, 0.045))
		pala.rotation = Vector3(0.3 * sin(k * 2.0), k * 1.3, 0.25 * cos(k * 3.0))
	for v in [[-0.25, 0.27, 0.4, 0.3], [0.22, 0.24, 2.3, 0.24]]:  # [x, z, suunta, pituus]
		B.mesh(parent, B.cyl(0.018, 0.034, v[3], 9), Vector3(v[0], TUHKA + 0.036, v[1]), Color(0.06, 0.055, 0.05)).rotation = Vector3(PI / 2.0 - 0.05, v[2], 0)


## Kääntöritilä: putki maassa, holkki ja varsi, pyöreä ritilä renkaan päällä ja puinen kahva vastakkaisella puolella.
static func _ritila(parent: Node3D, d: Vector3) -> void:
	var teras := StandardMaterial3D.new()
	teras.albedo_color = Color(0.13, 0.12, 0.115)
	teras.metallic = 0.55
	teras.roughness = 0.62
	var putki := func(a: Vector3, b: Vector3, r: float) -> void:
		B.tube(parent, a, b, r, Color.WHITE).material_override = teras
	var p := d * PUTKI
	putki.call(p + Vector3(0, -0.1, 0), p + Vector3(0, 1.05, 0), 0.017)
	putki.call(p + Vector3(0, RITILA_Y - 0.06, 0), p + Vector3(0, RITILA_Y + 0.06, 0), 0.025)  # holkki
	var sivu := Vector3(-d.z, 0, d.x)
	var c := d * (PUTKI - RITILA_R - 0.05) + Vector3(0, RITILA_Y, 0)
	putki.call(p + Vector3(0, RITILA_Y, 0), c + d * RITILA_R, 0.011)
	putki.call(p + Vector3(0, RITILA_Y + 0.3, 0), c + d * (RITILA_R - 0.02), 0.006)  # vinotuki
	var keha := MeshInstance3D.new()
	var to := TorusMesh.new()
	to.inner_radius = RITILA_R - 0.008
	to.outer_radius = RITILA_R + 0.008
	to.rings = 48
	to.ring_segments = 8
	keha.mesh = to
	keha.material_override = teras
	keha.position = c
	parent.add_child(keha)
	for k in range(-5, 6):
		var x := RITILA_R * k / 5.8
		var l := sqrt(RITILA_R * RITILA_R - x * x)
		putki.call(c + sivu * x - d * l, c + sivu * x + d * l, 0.0042)
	putki.call(c - sivu * RITILA_R + Vector3(0, -0.009, 0), c + sivu * RITILA_R + Vector3(0, -0.009, 0), 0.006)
	putki.call(c - d * RITILA_R, c - d * (RITILA_R + 0.09), 0.007)
	B.tube(parent, c - d * (RITILA_R + 0.08), c - d * (RITILA_R + 0.2), 0.015, Color(0.45, 0.3, 0.17))


## Sorakenttä: harmaa murske maan muotojen mukaan. maa(x, z) = pinnan korkeus juureen nähden.
static func sora(parent: Node3D, maa: Callable) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sateet := [ULKO - 0.05, 0.75, 1.0, SORA]
	var piste := func(k: int, i: int) -> Vector3:
		var a := TAU * i / 48.0
		var x: float = cos(a) * sateet[k]
		var z: float = sin(a) * sateet[k]
		return Vector3(x, float(maa.call(x, z)) + [0.03, 0.03, 0.026, 0.016][k], z)
	st.set_smooth_group(0)
	for k in 3:
		for i in 48:
			for v in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:  # etupuoli ylös
				st.set_uv(Vector2(sateet[v[0]] / SORA, 0))
				st.add_vertex(piste.call(v[0], v[1]))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Sora"
	mi.mesh = st.commit()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = B.shader_mat("res://shaders/nuotiosora.gdshader")
	parent.add_child(mi)


## Halot kotana tuhkan päällä (latvat keskellä, ylettyvät reunan yli). Palauttaa halot latomisjärjestyksessä.
static func halot(parent: Node3D, maara := 5) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for k in maara:
		var a := TAU * k / maara + 0.3
		var u := Vector3(cos(a), 0, sin(a))
		var ala := u * 0.27 + Vector3(0, TUHKA + 0.05, 0)
		var yla := u * 0.095 + Vector3(0, TUHKA + 0.45, 0)
		var halko := Halkopino.halko(40 + k, 0.1, ala.distance_to(yla))
		var z := (yla - ala).normalized()
		var x := Vector3.UP.cross(z).normalized()
		var y := z.cross(x)
		halko.basis = Basis(x, y, z)
		halko.position = (ala + yla) / 2.0 - y * 0.05
		halko.visible = false
		parent.add_child(halko)
		out.append(halko)
	return out
