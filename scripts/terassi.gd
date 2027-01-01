extends RefCounted
## Baarin kesäterassi (vaala.gd Siitari): lautakansi, lautakaide, valkoiset muovituolit ja -pöydät sekä punaiset aurinkovarjot. Kaikki puu ja
## muovi on yhtä verkkoa (B.Batch, talo.gdshader) ja varjojen kangas toista, joten terassi on kaksi piirtokutsua.
## Muovituolin esikuva: Commons "A plastic chair.jpg" (kaari jatkuu käsinojana ja etujalkana, selässä vaakaraot, istuimessa urat).
## Kehys: origo kannen keskellä kannen pinnassa, X = kannen pituus, +Z = kadulle päin (kaide), -Z = seinä.

const B := preload("res://scripts/build.gd")

const MUOVI := Color(0.80, 0.80, 0.77)
const PUU := Color(0.36, 0.245, 0.155, B.PINTA_LANKKU)
const KANSI := Color(0.47, 0.375, 0.27, B.PINTA_LANKKU)
const KANGAS := Color(0.56, 0.055, 0.05)
const KAIDE_H := 0.95
const AUKKO := 1.25  # kulkuaukko päädyssä seinän vieressä
const POYTIA := 4

static var _tuoli: ArrayMesh
static var _kangas: StandardMaterial3D


## Terassi törmäyksineen. koko = kannen pituus ja syvyys, maa(Vector2) = maan korkeus kannen pinnasta (negatiivinen) terassin kehyksessä,
## puoli = kulkuaukon pääty (1 = +X, -1 = -X).
static func rakenna(koko: Vector2, maa: Callable, puoli := 1.0) -> Node3D:
	var juuri := Node3D.new()
	juuri.name = "Terassi"
	var body := StaticBody3D.new()
	juuri.add_child(body)
	var bt := B.Batch.new()
	var hx := koko.x / 2.0
	var hz := koko.y / 2.0
	# Kansi: laudat pitkittäin, 5 mm raot, ja reunalauta maahan asti.
	var n := roundi(koko.y / 0.125)
	for i in n:
		var z := -hz + (i + 0.5) * koko.y / n
		lauta(bt, Vector3(koko.x, 0.028, koko.y / n - 0.006), Transform3D(Basis(), Vector3(0, -0.014, z)), KANSI.darkened(0.12 * fposmod(i * 0.618, 1.0)))
	var alin := 0.0
	for x: float in [-hx, 0.0, hx]:
		for z: float in [-hz, hz]:
			alin = minf(alin, maa.call(Vector2(x, z)))
	var reuna := -alin + 0.1
	lauta(bt, Vector3(koko.x, reuna, 0.028), Transform3D(Basis(), Vector3(0, -0.03 - reuna / 2.0, hz - 0.014)), PUU)
	for sx: float in [-1.0, 1.0]:
		lauta(bt, Vector3(0.028, reuna, koko.y), Transform3D(Basis(), Vector3(sx * (hx - 0.014), -0.03 - reuna / 2.0, 0)), PUU)
	body.add_child(B.box_shape(Vector3(koko.x, 0.5, koko.y), Vector3(0, -0.25, 0)))
	_kaide(bt, body, Vector3(-hx, 0, hz - 0.06), Vector3(hx, 0, hz - 0.06))
	for sx: float in [-1.0, 1.0]:
		_kaide(bt, body, Vector3(sx * (hx - 0.06), 0, -hz + (AUKKO if sx == puoli else 0.05)), Vector3(sx * (hx - 0.06), 0, hz - 0.12))
	# Askelma kulkuaukossa; törmäyksessä luiska, koska hahmo ei nouse askelmia.
	var m: float = maa.call(Vector2(puoli * (hx + 0.4), -hz + AUKKO / 2.0))
	if m < -0.12:
		lauta(bt, Vector3(0.34, 0.035, AUKKO - 0.1), Transform3D(Basis(), Vector3(puoli * (hx + 0.18), m / 2.0, -hz + AUKKO / 2.0)), KANSI)
		for sz: float in [-1.0, 1.0]:
			lauta(bt, Vector3(0.3, -m / 2.0 + 0.1, 0.04), Transform3D(Basis(), Vector3(puoli * (hx + 0.17), m * 0.75 - 0.06, -hz + AUKKO / 2.0 + sz * (AUKKO / 2.0 - 0.12))), PUU)
	var luiska := B.box_shape(Vector3(Vector2(0.9, m).length(), 0.1, AUKKO), Vector3.ZERO)
	luiska.transform = Transform3D(Basis(Vector3.BACK, puoli * atan2(m, 0.9)), Vector3(puoli * (hx + 0.45), m / 2.0 - 0.05, -hz + AUKKO / 2.0))
	body.add_child(luiska)
	# Pöydät, tuolit ja varjot.
	var kst := SurfaceTool.new()
	kst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in POYTIA:
		var p := poyta_paikka(koko, t)
		_poyta(bt, p)
		_varjo(bt, kst, p, t * 0.31)
		var sy := CylinderShape3D.new()
		sy.radius = 0.42
		sy.height = 0.76
		var sc := CollisionShape3D.new()
		sc.shape = sy
		sc.position = p + Vector3(0, 0.38, 0)
		body.add_child(sc)
		for xf in tuolipaikat(koko, t):
			bt.add_verkko(tuoli(), xf)
	var mi := MeshInstance3D.new()
	mi.mesh = bt.commit()
	mi.material_override = B.talo_mat()
	juuri.add_child(mi)
	kst.generate_normals()
	var ki := MeshInstance3D.new()
	ki.mesh = kst.commit()
	ki.material_override = _kangasaine()
	juuri.add_child(ki)
	return juuri


static func poyta_paikka(koko: Vector2, t: int) -> Vector3:
	return Vector3(-koko.x / 2.0 + koko.x * (t + 0.5) / POYTIA - 0.15, 0, 0.1 - 0.25 * (t % 2))


## Pöydän t kolme tuolia, etureuna (+Z) pöytää kohti; jokainen hieman eri kulmassa ja etäisyydellä.
static func tuolipaikat(koko: Vector2, t: int) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for k: int in ([0, 2, 3] if t % 2 == 0 else [0, 1, 2]):
		var a := k * PI / 2.0 + 0.55 + 0.17 * sin(t * 5.1 + k * 2.3)
		var et := 0.70 + 0.06 * sin(t * 3.7 + k * 4.1)
		out.append(Transform3D(Basis(Vector3.UP, a + PI + 0.12 * sin(k * 7.0 + t)), poyta_paikka(koko, t) + Vector3(sin(a), 0, cos(a)) * et))
	return out


## Lautakaide a -> b: tolpat, ylä- ja alajuoksu sekä pystylaudat ulkopinnassa.
static func _kaide(bt: B.Batch, body: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var l := a.distance_to(b)
	var d := (b - a) / l
	var kierto := Basis(d, Vector3.UP, d.cross(Vector3.UP))
	var ulos := kierto.z if (kierto.z.dot(a) > 0.0) else -kierto.z
	var tolppia := maxi(1, ceili(l / 1.8))
	for i in tolppia + 1:
		lauta(bt, Vector3(0.085, KAIDE_H, 0.085), Transform3D(kierto, a.lerp(b, float(i) / tolppia) + Vector3(0, KAIDE_H / 2.0, 0)), PUU.darkened(0.1))
	var kes := (a + b) / 2.0
	lauta(bt, Vector3(l + 0.1, 0.036, 0.13), Transform3D(kierto, kes + Vector3(0, KAIDE_H + 0.018, 0) + ulos * 0.02), PUU)
	for y: float in [0.14, KAIDE_H - 0.1]:
		lauta(bt, Vector3(l, 0.07, 0.034), Transform3D(kierto, kes + Vector3(0, y, 0)), PUU.darkened(0.05))
	var lautoja := maxi(1, roundi(l / 0.122))
	for i in lautoja:
		var p := a.lerp(b, (i + 0.5) / lautoja) + ulos * 0.054
		lauta(bt, Vector3(0.097, KAIDE_H - 0.09, 0.021), Transform3D(kierto, p + Vector3(0, 0.05 + (KAIDE_H - 0.09) / 2.0, 0)), PUU.lightened(0.05 * fposmod(i * 0.618, 1.0)))
	var cs := B.box_shape(Vector3(l, 1.2, 0.16), Vector3.ZERO)
	cs.transform = Transform3D(kierto, kes + Vector3(0, 0.6, 0))
	body.add_child(cs)


## Lauta: syyt kulkevat pisimmän sivun suuntaan (UV metreinä), ja jokainen lauta on eri kohdasta puuta.
static func lauta(bt: B.Batch, koko: Vector3, xf: Transform3D, c: Color) -> void:
	var pit := koko.max_axis_index()
	var siirto := Vector2(fposmod(xf.origin.dot(Vector3(3.7, 5.3, 7.9)), 1.0), fposmod(xf.origin.dot(Vector3(1.9, 2.3, 4.1)), 1.0)) * 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(B.verteksivari(c))
	for ak in 3:
		var a := (ak + 1) % 3
		var b := (ak + 2) % 3
		for s: float in [1.0, -1.0]:
			var n := Vector3.ZERO
			n[ak] = s
			var q := []
			for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := n
				v[a] = e.x
				v[b] = e.y * s
				q.append(v * koko / 2.0)
			for j: int in [0, 2, 1, 0, 3, 2]:
				var v: Vector3 = q[j]
				var pituus := v[pit] if ak != pit else 0.0
				var lev := v[b if a == pit else a] + koko[ak] * 0.5 * s
				st.set_normal(n)
				st.set_uv(Vector2(lev, pituus) + siirto)
				st.add_vertex(v)
	st.index()
	bt.add_verkko(st.commit(), xf)


## Pyöreä muovipöytä: levy reunuksineen ja neljä harottavaa jalkaa. Varjon tanko kulkee levyn läpi.
static func _poyta(bt: B.Batch, p: Vector3) -> void:
	bt.add(B.cyl(0.445, 0.45, 0.012, 32), Transform3D(Basis(), p + Vector3(0, 0.739, 0)), MUOVI)
	bt.add(B.cyl(0.45, 0.435, 0.035, 32), Transform3D(Basis(), p + Vector3(0, 0.7155, 0)), MUOVI.darkened(0.06))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:
		var u := Vector3.RIGHT.rotated(Vector3.UP, PI / 4.0 + k * PI / 2.0)
		var s := u.cross(Vector3.UP)
		var tie := PackedVector3Array([u * 0.40, u * 0.345 + Vector3(0, 0.4, 0), u * 0.30 + Vector3(0, 0.71, 0)])
		nauha(st, tie, PackedVector3Array([s * 0.02, s * 0.027, s * 0.04]), 0.008, MUOVI)
		nauha(st, tie, PackedVector3Array([u * 0.016, u * 0.022, u * 0.035]), 0.008, MUOVI.darkened(0.04))
	st.index()
	bt.add_verkko(st.commit(), Transform3D(Basis(), p))


## Aurinkovarjo: kahdeksan kaistaa, jotka painuvat ruoteiden välissä, ja aaltoileva helma. Jalka betonia.
static func _varjo(bt: B.Batch, st: SurfaceTool, p: Vector3, kierto: float, kangas := KANGAS) -> void:
	bt.add(B.cyl(0.017, 0.017, 2.5, 10), Transform3D(Basis(), p + Vector3(0, 1.25, 0)), Color(0.78, 0.78, 0.76))
	bt.add(B.cyl(0.19, 0.22, 0.09, 20), Transform3D(Basis(), p + Vector3(0, 0.045, 0)), Color(0.5, 0.5, 0.49, B.PINTA_BETONI))
	bt.add(B.cyl(0.03, 0.03, 0.14, 10), Transform3D(Basis(), p + Vector3(0, 0.16, 0)), Color(0.3, 0.3, 0.31))
	bt.add(B.cyl(0.008, 0.028, 0.06, 10), Transform3D(Basis(), p + Vector3(0, 2.52, 0)), MUOVI)
	const R := 1.32
	const YLA := 2.46
	const ALA := 2.04
	const JAKO := 6
	const KEHIA := 4
	var piste := func(a: float, r: float) -> Vector3:
		var x := fposmod(a / (TAU / 8.0), 1.0)
		var painuma := sin(x * PI) * r * r
		return p + Vector3(sin(a + kierto) * r * R * (1.0 - 0.055 * painuma), lerpf(YLA, ALA, r) + 0.05 * sin(r * PI) - 0.045 * painuma, cos(a + kierto) * r * R * (1.0 - 0.055 * painuma))
	st.set_smooth_group(-1)
	for i in 8 * JAKO:
		var a0 := i * TAU / (8.0 * JAKO)
		var a1 := (i + 0.9999) * TAU / (8.0 * JAKO)
		st.set_color(kangas)
		for k in KEHIA:
			var r0 := maxf(0.02, float(k) / KEHIA)
			var r1 := float(k + 1) / KEHIA
			var q := [piste.call(a0, r0), piste.call(a1, r0), piste.call(a1, r1), piste.call(a0, r1)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(q[j])
		# Helma: 14 cm liuska, jonka alareuna aaltoilee, ja vaalea kantti.
		var e0: Vector3 = piste.call(a0, 1.0)
		var e1: Vector3 = piste.call(a1, 1.0)
		var l0 := 0.115 + 0.03 * absf(sin(i * PI / 3.0))
		var l1 := 0.115 + 0.03 * absf(sin((i + 1) * PI / 3.0))
		for vali: Array in [[0.0, 0.0, l0, l1, kangas.darkened(0.08)], [l0, l1, l0 + 0.014, l1 + 0.014, Color(0.78, 0.76, 0.70)]]:
			st.set_color(vali[4])
			var h := [e0 - Vector3(0, vali[0], 0), e1 - Vector3(0, vali[1], 0), e1 - Vector3(0, vali[3], 0), e0 - Vector3(0, vali[2], 0)]
			for j: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(h[j])
	# Ruoteet kankaan alla ja tuet liukuholkista.
	var holkki := p + Vector3(0, 1.98, 0)
	bt.add(B.cyl(0.028, 0.028, 0.07, 10), Transform3D(Basis(), holkki), MUOVI.darkened(0.1))
	for i in 8:
		var a := i * TAU / 8.0
		_tanko(bt, (piste.call(a, 0.03) as Vector3) - Vector3(0, 0.012, 0), (piste.call(a, 0.5) as Vector3) - Vector3(0, 0.012, 0))
		_tanko(bt, (piste.call(a, 0.5) as Vector3) - Vector3(0, 0.012, 0), (piste.call(a, 0.99) as Vector3) - Vector3(0, 0.012, 0))
		_tanko(bt, holkki, (piste.call(a, 0.5) as Vector3) - Vector3(0, 0.014, 0))


static func _tanko(bt: B.Batch, a: Vector3, b: Vector3) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.UP).normalized()
	bt.add(B.cyl(0.0055, 0.0055, a.distance_to(b), 5), Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0), Color(0.72, 0.72, 0.70))


## Kangas päästää valoa läpi: varjon alta katsottuna kangas hehkuu punaisena eikä ole musta.
static func _kangasaine() -> StandardMaterial3D:
	if _kangas == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.backlight_enabled = true
		m.backlight = Color(0.42, 0.07, 0.05)
		_kangas = m
	return _kangas


## Valkoinen muovituoli, istuja katsoo +Z:aan. Origo lattiassa istuimen keskellä.
static func tuoli() -> ArrayMesh:
	if _tuoli != null:
		return _tuoli
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		# Kaari: etujalka, käsinoja ja selän reuna yhtenä nauhana. Leveyssuunta kääntyy kyljestä käsinojan päälle ja kaaressa säteen suuntaan.
		nauha(st, PackedVector3Array([Vector3(s * 0.272, 0, 0.268), Vector3(s * 0.270, 0.30, 0.247), Vector3(s * 0.276, 0.52, 0.232), Vector3(s * 0.283, 0.615, 0.212),
				Vector3(s * 0.287, 0.645, 0.15), Vector3(s * 0.287, 0.655, 0.0), Vector3(s * 0.276, 0.675, -0.115), Vector3(s * 0.250, 0.735, -0.185),
				Vector3(s * 0.200, 0.805, -0.222), Vector3(s * 0.120, 0.857, -0.243), Vector3(0, 0.878, -0.252)]),
			PackedVector3Array([Vector3(0, 0, 0.022), Vector3(0, 0, 0.030), Vector3(s * 0.008, 0, 0.034), Vector3(s * 0.024, 0.012, 0.026),
				Vector3(s * 0.031, 0, 0.004), Vector3(s * 0.031, 0, 0), Vector3(s * 0.030, 0.006, 0), Vector3(s * 0.027, 0.014, -0.006),
				Vector3(s * 0.021, 0.022, -0.006), Vector3(s * 0.011, 0.029, -0.007), Vector3(0, 0.031, -0.008)]), 0.007, MUOVI)
		# Etujalan toinen laippa ja takajalan L-profiili.
		nauha(st, PackedVector3Array([Vector3(s * 0.256, 0, 0.286), Vector3(s * 0.246, 0.30, 0.273), Vector3(s * 0.236, 0.415, 0.264)]),
			PackedVector3Array([Vector3(s * 0.017, 0, 0), Vector3(s * 0.025, 0, 0), Vector3(s * 0.04, 0, 0)]), 0.007, MUOVI)
		var taka := PackedVector3Array([Vector3(s * 0.250, 0, -0.300), Vector3(s * 0.232, 0.25, -0.243), Vector3(s * 0.214, 0.425, -0.205)])
		nauha(st, taka, PackedVector3Array([Vector3(0, 0, 0.02), Vector3(0, 0, 0.028), Vector3(0, 0, 0.042)]), 0.007, MUOVI)
		nauha(st, _siirra(taka, Vector3(-s * 0.018, 0, -0.018)), PackedVector3Array([Vector3(s * 0.017, 0, 0), Vector3(s * 0.024, 0, 0), Vector3(s * 0.04, 0, 0)]), 0.007, MUOVI)
		# Istuimen helma sivulla ja selkälevyn reuna.
		nauha(st, PackedVector3Array([Vector3(s * 0.236, 0.402, 0.24), Vector3(s * 0.225, 0.398, 0.0), Vector3(s * 0.206, 0.396, -0.2)]),
			PackedVector3Array([Vector3(0, 0.022, 0), Vector3(0, 0.022, 0), Vector3(0, 0.022, 0)]), 0.006, MUOVI)
		nauha(st, PackedVector3Array([Vector3(s * 0.165, 0.405, -0.2), Vector3(s * 0.142, 0.52, -0.222), Vector3(s * 0.146, 0.66, -0.238), Vector3(s * 0.172, 0.80, -0.238)]),
			PackedVector3Array([Vector3(s * 0.026, 0, 0.004), Vector3(s * 0.022, 0, 0.004), Vector3(s * 0.022, 0, 0.004), Vector3(s * 0.026, 0, 0.004)]), 0.006, MUOVI)
	# Istuin: loiva kuoppa ja alas kaartuva etureuna.
	nauha(st, PackedVector3Array([Vector3(0, 0.375, 0.283), Vector3(0, 0.405, 0.276), Vector3(0, 0.424, 0.25), Vector3(0, 0.426, 0.18), Vector3(0, 0.414, 0.05),
			Vector3(0, 0.408, -0.08), Vector3(0, 0.413, -0.17), Vector3(0, 0.432, -0.205)]),
		PackedVector3Array([Vector3(0.225, 0, 0), Vector3(0.234, 0, 0), Vector3(0.238, 0, 0), Vector3(0.236, 0, 0), Vector3(0.230, 0, 0),
			Vector3(0.220, 0, 0), Vector3(0.210, 0, 0), Vector3(0.200, 0, 0)]), 0.007, MUOVI)
	for i in 7:  # urat: hieman tummemmat viirut istuimen pinnassa
		var x := (i - 3) * 0.042
		nauha(st, PackedVector3Array([Vector3(x * 1.12, 0.4297, 0.17), Vector3(x, 0.4177, 0.05), Vector3(x * 0.9, 0.4117, -0.08), Vector3(x * 0.85, 0.4157, -0.155)]),
			PackedVector3Array([Vector3(0.003, 0, 0), Vector3(0.003, 0, 0), Vector3(0.003, 0, 0), Vector3(0.003, 0, 0)]), 0.0006, MUOVI.darkened(0.3))
	# Selkälevy: vaakalaudat, joiden välissä raot; levy kaartuu istujan ympäri.
	for i in 6:
		var y := 0.462 + i * 0.0655
		var w := 0.142 + 0.022 * absf(i - 1.6) / 3.0
		var z := -0.212 - 0.032 * sin(clampf((y - 0.42) / 0.4, 0.0, 1.0) * PI * 0.62)
		var r := PackedVector3Array()
		var lv := PackedVector3Array()
		for k in 7:
			var t := (k - 3) / 3.0
			r.append(Vector3(t * w, y, z - 0.022 * (1.0 - t * t)))
			lv.append(Vector3(0, 0.0265, -0.003))
		nauha(st, r, lv, 0.005, MUOVI)
	st.index()
	_tuoli = st.commit()
	return _tuoli


static func _siirra(p: PackedVector3Array, d: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array()
	for v in p:
		o.append(v + d)
	return o


## Litteä nauha pistejonoa pitkin: leveys[i] = leveyden puolikas suuntineen, paksuus tasan molemmin puolin. Normaalit pehmeät pituussuunnassa.
static func nauha(st: SurfaceTool, p: PackedVector3Array, leveys: PackedVector3Array, paksuus: float, c: Color) -> void:
	var v := B.verteksivari(c)
	var nor := PackedVector3Array()
	for i in p.size():
		var t := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		nor.append(t.cross(leveys[i]).normalized())
	for i in p.size() - 1:
		for s: float in [1.0, -1.0]:
			# Leveä pinta (ylä- ja alapuoli) ja kapea reuna.
			var h0 := nor[i] * s * paksuus / 2.0
			var h1 := nor[i + 1] * s * paksuus / 2.0
			_nelio(st, v, [p[i] - leveys[i] + h0, p[i] + leveys[i] + h0, p[i + 1] + leveys[i + 1] + h1, p[i + 1] - leveys[i + 1] + h1], [nor[i] * s, nor[i] * s, nor[i + 1] * s, nor[i + 1] * s])
			var w0 := leveys[i] * s
			var w1 := leveys[i + 1] * s
			var k0 := nor[i] * paksuus / 2.0
			var k1 := nor[i + 1] * paksuus / 2.0
			_nelio(st, v, [p[i] + w0 - k0, p[i] + w0 + k0, p[i + 1] + w1 + k1, p[i + 1] + w1 - k1], [w0.normalized(), w0.normalized(), w1.normalized(), w1.normalized()])
	for e: int in [0, p.size() - 1]:
		var ulos := (p[0] - p[1] if e == 0 else p[e] - p[e - 1]).normalized()
		var k := nor[e] * paksuus / 2.0
		_nelio(st, v, [p[e] - leveys[e] - k, p[e] + leveys[e] - k, p[e] + leveys[e] + k, p[e] - leveys[e] + k], [ulos, ulos, ulos, ulos])


## Nelikulmio, jonka etupinta tulee normaalin puolelle (Godot: myötäpäivään edestä katsottuna).
static func _nelio(st: SurfaceTool, c: Color, q: Array, n: Array) -> void:
	var ylos: Vector3 = (q[1] - q[0]).cross(q[2] - q[0])
	if ylos.length_squared() < 1e-14:
		ylos = (q[2] - q[0]).cross(q[3] - q[0])
	var jarj := [0, 2, 1, 0, 3, 2] if ylos.dot(n[0]) > 0.0 else [0, 1, 2, 0, 2, 3]
	for j: int in jarj:
		st.set_color(c)
		st.set_normal(n[j])
		st.set_uv(Vector2.ZERO)
		st.add_vertex(q[j])
