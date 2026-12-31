extends RefCounted
## Alkukohtauksen (alkukohtaus.gd) ulkolavasteet: nurmi ja heinä, tuija-aita, naapuritalot (rakennukset.gd), puut (forest.gd),
## katulamput, kodin ikkunat ja puhelinkoppi kylänraitilla. Kaikki funktiot lisäävät osat annettuun solmuun, y = 0 on maa.
## Puhelinkopin esikuva: Commons File:Hervanta_telephone_booth_2.JPG (alumiinirunko, sininen otsalauta ja alakentät).

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Kal := preload("res://scripts/kalusteet.gd")
const Forest := preload("res://scripts/forest.gd")
const Foliage := preload("res://scripts/foliage.gd")
const Rakennukset := preload("res://scripts/rakennukset.gd")
const Maisema := preload("res://scripts/matkamaisema.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Vehicles := preload("res://scripts/vehicles.gd")

const LAMPPU := Color(1.0, 0.78, 0.45)


# --- Maa ja kasvit -----------------------------------------------------------------------------------------------------

static func pinta(r: Node3D, koko: Vector2, p: Vector3, a: Color, b: Color, o := {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = koko
	mi.mesh = pm
	mi.position = p
	var par := {"color_a": a, "color_b": b, "scale": 0.06, "fine_scale": 0.8, "bump": 0.3}
	par.merge(o, true)
	mi.material_override = B.shader_mat("res://shaders/ground.gdshader", par)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


static func asfaltti(r: Node3D, koko: Vector2, p: Vector3) -> MeshInstance3D:
	return pinta(r, koko, p, Color(0.15, 0.15, 0.16), Color(0.25, 0.245, 0.24), {"scale": 0.09, "fine_scale": 1.7, "bump": 0.12, "roughness_v": 0.88})


static func _monta(r: Node3D, mesh: Mesh, kohdat: Array[Transform3D], mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = kohdat.size()
	for i in kohdat.size():
		mm.set_instance_transform(i, kohdat[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.add_child(mi)
	return mi


## Ruohoa suorakaiteisiin (xz): tiheys tupasta / m², h = korren pituus metreinä.
static func ruoho(r: Node3D, alueet: Array, tiheys: float, h: float, siemen := 5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var mm: Node3D = Maisema.new()
	mm._rng.seed = siemen
	var kohdat: Array[Transform3D] = []
	for a: Rect2 in alueet:
		for i in int(a.get_area() * tiheys):
			var p := Vector3(rng.randf_range(a.position.x, a.end.x), 0, rng.randf_range(a.position.y, a.end.y))
			var k := rng.randf_range(0.6, 1.35)
			kohdat.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * 1.6, h * k, h * 1.6)), p))
	_monta(r, mm._tupas_mesh(), kohdat, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.12, 0.23, 0.07), "karki": Color(0.42, 0.55, 0.22), "tuuli": 0.05}))
	mm.free()


## Kukkia suorakaiteeseen: laji = matkamaisema.gd _kukka_mesh, koko = kerroin.
static func kukat(r: Node3D, laji: String, alue: Rect2, y: float, n: int, koko: float, siemen := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var mm: Node3D = Maisema.new()
	mm._rng.seed = siemen
	var kohdat: Array[Transform3D] = []
	for i in n:
		var p := Vector3(rng.randf_range(alue.position.x, alue.end.x), y, rng.randf_range(alue.position.y, alue.end.y))
		kohdat.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * koko * rng.randf_range(0.8, 1.2)), p))
	_monta(r, mm._kukka_mesh(laji), kohdat, B.vcol_srgb_mat())
	mm.free()


## Kukkalaatikko ikkunan alla: tumma laatikko, multa, lehdet ja pelargonian kukinnot. p = laatikon yläreunan keskikohta.
static func kukkalaatikko(r: Node3D, p: Vector3, leveys: float, vari: Color, siemen: int) -> void:
	B.box(r, Vector3(leveys, 0.18, 0.2), p - Vector3(0, 0.09, 0), Color(0.2, 0.15, 0.11), false)
	B.box(r, Vector3(leveys - 0.04, 0.01, 0.16), p + Vector3(0, 0.003, 0), Color(0.1, 0.07, 0.05), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var mm: Node3D = Maisema.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in int(leveys / 0.045):
		var a := Vector3(rng.randf_range(-leveys / 2.0 + 0.05, leveys / 2.0 - 0.05), rng.randf_range(0.02, 0.1), rng.randf_range(-0.06, 0.09))
		var u := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.1, 0.8), rng.randf_range(-0.3, 1)).normalized() * 0.07
		var s := u.cross(Vector3.UP).normalized() * 0.035
		mm._kolmio(st, a - s, a + s, a + u, Color(0.2, 0.36, 0.14).lerp(Color(0.33, 0.5, 0.2), rng.randf()))
		mm._kolmio(st, a - s, a + s, a - u * 0.5, Color(0.18, 0.32, 0.12))
	for i in int(leveys / 0.16):
		var c := Vector3(-leveys / 2.0 + 0.1 + i * 0.16, rng.randf_range(0.14, 0.2), rng.randf_range(-0.02, 0.07))
		mm._kolmio(st, c - Vector3(0.005, 0.12, 0), c - Vector3(-0.005, 0.12, 0), c, Color(0.25, 0.4, 0.16))
		for k in 7:
			var o := Vector3(rng.randfn(0, 0.022), rng.randfn(0, 0.014), rng.randfn(0, 0.02))
			mm._nuppu(st, c + o, 0.02, vari.lerp(Color.WHITE, rng.randf() * 0.25))
	mm.free()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.vcol_srgb_mat()
	mi.position = p
	r.add_child(mi)


## Tuija-aita pisteestä a pisteeseen b: vierekkäiset pyöreät tuijat kasvaneet yhteen (lehtitekstuuri hedge.gdshader).
static func aita(r: Node3D, a: Vector3, b: Vector3, h: float, syvyys := 0.95, siemen := 2) -> void:
	var pit := a.distance_to(b)
	var u := (b - a) / pit
	var n := u.cross(Vector3.UP).normalized()
	var k := FastNoiseLite.new()
	k.seed = siemen
	k.frequency = 0.9
	var nx := maxi(6, int(pit / 0.14))
	const NY := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vari := Color(0.16, 0.27, 0.1)
	for i in nx + 1:
		var s := pit * i / nx
		var puu := s / 0.8
		var kumpu := absf(cos(puu * PI))  # 1 tuijan keskellä, 0 välissä
		var hh := h * (0.86 + 0.12 * kumpu + 0.06 * sin(floorf(puu + 0.5) * 2.4))
		var paaty := minf(1.0, minf(s, pit - s) / 0.25)
		for j in NY + 1:
			var v := float(j) / NY  # 0 = maa edessä, 0,5 = latva, 1 = maa takana
			var kulma := PI * v
			var y := hh * pow(sin(kulma), 0.42)
			var z := syvyys / 2.0 * (0.72 + 0.28 * kumpu) * signf(cos(kulma)) * pow(absf(cos(kulma)), 0.45) * (0.25 + 0.75 * paaty)
			var p := a + u * s + n * z + Vector3.UP * y
			var e := k.get_noise_3dv(p * 1.0) * 0.1 + k.get_noise_3dv(p * 4.0) * 0.07
			p += (n * signf(z) * 0.8 + Vector3.UP * 0.6 * v * (1.0 - v) * 4.0) * e
			st.set_color(vari * (0.55 + 0.45 * clampf(y / h, 0.0, 1.0)) * (0.85 + 0.25 * kumpu))
			st.add_vertex(p)
	for i in nx:
		for j in NY:
			var q := i * (NY + 1) + j
			for t: int in [q, q + 1, q + NY + 1, q + 1, q + NY + 2, q + NY + 1]:
				st.add_index(t)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := B.shader_mat("res://shaders/hedge.gdshader", {"leaf_tex": Foliage.hedge_texture(), "scale": 1.5})
	mi.material_override = m
	r.add_child(mi)


## Puut listasta [[x, z, korkeus, laji]] (forest.gd: samat puut kuin pelin metsissä).
static func puut(r: Node3D, lista: Array, siemen := 4, lahi := 1.6) -> void:
	var out: Array = []
	for t: Array in lista:
		out.append({"pos": Vector3(t[0], -0.06, t[1]), "h": float(t[2]), "sp": int(t[3])})
	var f := Forest.new()
	f.name = "Puut"
	f.lahi_kerroin = lahi
	r.add_child(f)
	f.load_list(out, siemen)


## Satunnainen metsikkö suorakaiteeseen; osuudet: mänty, kuusi, koivu.
static func metsikko(alue: Rect2, n: int, h: Vector2, osuudet: Vector3, siemen: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var out: Array = []
	for i in n:
		var a := rng.randf()
		var sp: int = Forest.PINE if a < osuudet.x else (Forest.SPRUCE if a < osuudet.x + osuudet.y else Forest.BIRCH)
		out.append([rng.randf_range(alue.position.x, alue.end.x), rng.randf_range(alue.position.y, alue.end.y), rng.randf_range(h.x, h.y), sp])
	return out


# --- Talot ja katu -----------------------------------------------------------------------------------------------------

## Täytetalot (rakennukset.gd): lista [[tyyppi, Vector3 paikka, kierto (rad, 0 = julkisivu -Z), {l, d, wall, roof, trim, ...}]].
## valaistut = osuus ikkunoista, joissa palaa valo. Näyteikkunoihin (yli 2 x 2 m) tulee kaupan tai kahvilan kuva.
static func talot(r: Node3D, lista: Array, valaistut := 0.0, siemen := 8) -> void:
	var runko := B.Batch.new()
	var pienet := B.Batch.new()
	var lasit: Array = []  # ikkunoiden lasit [koko, paikka] (rakennukset.gd _window)
	runko.set_meta("lasit", lasit)
	for t: Array in lista:
		var p: Dictionary = {"seed": siemen + int(absf(t[1].x)), "drop": 0.3}
		p.merge(t[3], true)
		Rakennukset.build(t[0], p, runko, pienet, Transform3D(Basis(Vector3.UP, t[2]), t[1]))
	var rng := RandomNumberGenerator.new()
	rng.seed = siemen
	var nayteikkunoita := 0
	for op: Array in runko._ops:  # hallien ja kauppojen lasit ovat laatikoita ilman kiertoa: ulospäin on -Z
		if op[2] == Rakennukset.GLASS:
			lasit.append([(op[0] as Mesh).get_aabb().size, (op[1] as Transform3D) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)])
	for lasi: Array in lasit:
		var koko: Vector3 = lasi[0]
		var paikka: Transform3D = lasi[1]
		if koko.x > 2.0 and koko.y > 2.0:
			var nm := StandardMaterial3D.new()
			nm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			nm.albedo_texture = nayteikkuna("kauppa" if nayteikkunoita != 0 else "kahvila")
			nayteikkunoita += 1
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(koko.x - 0.1, koko.y - 0.08)
			q.mesh = qm
			q.material_override = nm
			q.transform = paikka * Transform3D(Basis(), Vector3(0, 0, koko.z / 2.0 + 0.012))
			r.add_child(q)
			for x: float in [-koko.x / 6.0, koko.x / 6.0]:  # välipuitteet
				var pu := B.mesh(q, B.boxm(Vector3(0.06, koko.y, 0.05)), Vector3(x, 0, 0.01), Color(0.88, 0.88, 0.86))
				pu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		if rng.randf() >= valaistut:
			continue
		var g := MeshInstance3D.new()
		g.mesh = B.boxm(koko)
		g.transform = paikka
		g.material_override = B.unshaded(Color(1.0, 0.74, 0.4).lerp(Color(1.0, 0.86, 0.62), rng.randf()).darkened(rng.randf() * 0.25))
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.add_child(g)
	for bt: B.Batch in [runko, pienet]:
		if bt.is_empty():
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = bt.commit()
		mi.material_override = B.talo_mat()
		r.add_child(mi)


## Katulamppu: pylväs, varsi suuntaan (xz) ja lamppu; palaa = hehku ja valokeila maahan.
static func katulamppu(r: Node3D, p: Vector3, suunta: Vector3, palaa: bool, h := 6.2) -> void:
	var harmaa := Color(0.42, 0.44, 0.45)
	B.mesh(r, B.cyl(0.05, 0.085, h, 10), p + Vector3(0, h / 2.0, 0), harmaa)
	B.mesh(r, B.cyl(0.11, 0.12, 0.7, 10), p + Vector3(0, 0.35, 0), harmaa.darkened(0.15))
	var paa := p + Vector3(0, h + 0.28, 0) + suunta * 1.35
	B.tube(r, p + Vector3(0, h - 0.05, 0), paa - suunta * 0.3, 0.035, harmaa)
	var n := Node3D.new()
	n.position = paa
	n.rotation.y = atan2(suunta.x, suunta.z)
	r.add_child(n)
	B.mesh(n, B.boxm(Vector3(0.24, 0.12, 0.62)), Vector3.ZERO, harmaa.darkened(0.2))
	var lasi := B.mesh(n, B.boxm(Vector3(0.2, 0.05, 0.5)), Vector3(0, -0.075, 0), Color(0.9, 0.88, 0.8))
	if not palaa:
		return
	lasi.material_override = B.unshaded(Color(1.0, 0.86, 0.6))
	var hehku := Roiskeet.tahra(Color(1.0, 0.78, 0.42, 0.5))
	var hm: StandardMaterial3D = (hehku.mesh as QuadMesh).material
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	(hehku.mesh as QuadMesh).size = Vector2.ONE * 1.5
	hehku.position = Vector3(0, -0.1, 0)
	n.add_child(hehku)
	var l := SpotLight3D.new()
	l.position = Vector3(0, -0.12, 0)
	l.rotation_degrees.x = -90.0
	l.spot_range = h + 7.0
	l.spot_angle = 62.0
	l.spot_angle_attenuation = 0.7
	l.light_color = LAMPPU
	l.light_energy = 14.0
	l.shadow_enabled = true
	n.add_child(l)


## Rivi postilaatikoita telineessä (etu +Z).
static func postilaatikot(r: Node3D, p: Vector3, varit: Array) -> void:
	for x: float in [-0.5, 0.5]:
		B.box(r, Vector3(0.08, 1.15, 0.08), p + Vector3(x, 0.57, 0), Color(0.42, 0.36, 0.28), false)
	B.box(r, Vector3(1.4, 0.05, 0.3), p + Vector3(0, 1.1, 0), Color(0.45, 0.38, 0.3), false)
	for i in varit.size():
		var q := p + Vector3((i - (varit.size() - 1) / 2.0) * 0.44, 1.28, 0.02)
		B.box(r, Vector3(0.36, 0.3, 0.24), q, varit[i], false)
		B.mesh(r, B.boxm(Vector3(0.38, 0.03, 0.29)), q + Vector3(0, 0.165, 0.015), (varit[i] as Color).darkened(0.2), Vector3(12, 0, 0))
		B.box(r, Vector3(0.24, 0.02, 0.01), q + Vector3(0, 0.09, 0.122), Color(0.08, 0.08, 0.08), false)
		B.box(r, Vector3(0.16, 0.06, 0.005), q + Vector3(0, -0.04, 0.123), Color(0.92, 0.91, 0.86), false)


# --- Kodin ikkunat -----------------------------------------------------------------------------------------------------

static var _kuvat := {}

## Näyteikkuna kuvana (3 ruutua leveä): "kauppa" = hyllyt tavaroineen ja kassa, "kahvila" = riippuvalaisimet, tiski ja pöydät.
static func nayteikkuna(laji: String) -> ImageTexture:
	if _kuvat.has(laji):
		return _kuvat[laji]
	const W := 480
	const H := 200
	var im := Image.create(W, H, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if laji == "kauppa" else 19
	var laatikko := func(x: int, y: int, w: int, h: int, c: Color) -> void: im.fill_rect(Rect2i(x, y, w, h), c)
	if laji == "kauppa":
		laatikko.call(0, 0, W, H, Color(0.72, 0.66, 0.5))
		laatikko.call(0, 0, W, 22, Color(0.84, 0.8, 0.68))
		for i in 4:  # loisteputket
			laatikko.call(20 + i * 120, 8, 80, 5, Color(1.0, 0.99, 0.92))
		for y in range(38, 130, 30):  # hyllyt takana
			laatikko.call(8, y + 26, W - 16, 4, Color(0.4, 0.3, 0.2))
			var x := 12
			while x < W - 26:
				var w := rng.randi_range(7, 17)
				var h := rng.randi_range(13, 25)
				var c := Color.from_hsv(rng.randf(), rng.randf_range(0.35, 0.8), rng.randf_range(0.5, 0.85))
				for k in rng.randi_range(1, 4):
					if x > W - 26:
						break
					laatikko.call(x, y + 26 - h, w - 1, h, c)
					laatikko.call(x + 1, y + 26 - h / 2 - 3, w - 3, 5, c.lightened(0.55))
					x += w
				x += rng.randi_range(0, 5)
		laatikko.call(0, 150, W, 50, Color(0.45, 0.33, 0.22))
		for i in 7:  # hedelmälaatikot ikkunan edessä
			var x := 14 + i * 67
			laatikko.call(x, 158, 58, 34, Color(0.62, 0.46, 0.28))
			laatikko.call(x, 172, 58, 2, Color(0.4, 0.28, 0.16))
			var hc: Color = [Color(0.85, 0.15, 0.1), Color(0.95, 0.6, 0.1), Color(0.4, 0.65, 0.15), Color(0.95, 0.85, 0.2)][i % 4]
			for k in 34:
				var p := Vector2i(x + rng.randi_range(4, 52), 157 - rng.randi_range(0, 7))
				laatikko.call(p.x - 2, p.y - 2, 5, 5, hc.darkened(rng.randf() * 0.3))
	else:
		for y in H:
			laatikko.call(0, y, W, 1, Color(0.44, 0.25, 0.13).lerp(Color(0.3, 0.16, 0.08), y / float(H)))
		laatikko.call(300, 84, 180, 70, Color(0.5, 0.33, 0.18))  # tiski ja vitriini
		laatikko.call(300, 80, 180, 6, Color(0.75, 0.6, 0.42))
		laatikko.call(318, 96, 100, 34, Color(0.95, 0.86, 0.62))
		for i in 9:
			laatikko.call(324 + i * 10, 116 if i % 2 == 0 else 104, 8, 8, Color(0.75, 0.45, 0.2).lerp(Color(0.95, 0.75, 0.6), rng.randf()))
		laatikko.call(436, 52, 22, 28, Color(0.75, 0.75, 0.76))  # kahvinkeitin
		for i in 4:  # riippuvalaisimet hehkuineen
			var cx := 50 + i * 125
			for yy in range(0, 90):
				for xx in range(-46, 47):
					var d := Vector2(xx, (yy - 34) * 1.1).length() / 46.0
					if d < 1.0 and cx + xx >= 0 and cx + xx < W:
						var e := im.get_pixel(cx + xx, yy)
						im.set_pixel(cx + xx, yy, e.lerp(Color(1.0, 0.78, 0.42), pow(1.0 - d, 1.6) * 0.8))
			laatikko.call(cx, 0, 2, 26, Color(0.1, 0.07, 0.05))
			for k in 10:
				laatikko.call(cx - 3 - k, 24 + k, 8 + k * 2, 1, Color(0.8, 0.35, 0.12))
			laatikko.call(cx - 9, 34, 20, 4, Color(1.0, 0.95, 0.75))
		for i in 3:  # pöydät ja tuolit varjokuvina, pöydällä kuppi ja kukka
			var x := 24 + i * 96
			laatikko.call(x, 138, 62, 5, Color(0.7, 0.5, 0.3))
			laatikko.call(x + 28, 143, 6, 50, Color(0.14, 0.08, 0.05))
			for sx: int in [-14, 68]:
				laatikko.call(x + sx, 118, 5, 74, Color(0.17, 0.1, 0.06))
				laatikko.call(x + sx + (0 if sx < 0 else -16), 156, 20, 5, Color(0.2, 0.12, 0.07))
			laatikko.call(x + 12, 131, 9, 7, Color(0.93, 0.92, 0.88))
			laatikko.call(x + 42, 126, 5, 12, Color(0.8, 0.85, 0.9))
			laatikko.call(x + 40, 118, 9, 9, Color(0.9, 0.3, 0.35))
		for x in W:  # kappaverho
			var c := Color(0.75, 0.22, 0.18) if (x / 9) % 2 == 0 else Color(0.9, 0.86, 0.76)
			laatikko.call(x, 0, 1, 14 + int(3.0 * absf(sin(x * 0.17))), c * (0.75 + 0.25 * absf(sin(x * 0.35))))
	im.generate_mipmaps()
	_kuvat[laji] = ImageTexture.create_from_image(im)
	return _kuvat[laji]


## Huone ikkunan takana kuvana: "lampo" (lamppu, verhot, viherkasvi), "nortti" (näytön sininen hehku ja sankarin varjokuva) tai
## "pimea" (verhot hämärässä) tai "paiva" (valoverhot päivällä).
static func ikkunakuva(laji: String) -> ImageTexture:
	if _kuvat.has(laji):
		return _kuvat[laji]
	const W := 232
	const H := 184
	var im := Image.create(W, H, false, Image.FORMAT_RGB8)
	for py in H:
		for px in W:
			var u := (px + 0.5) / W
			var v := (py + 0.5) / H
			var valo := 0.0
			var c: Color
			match laji:
				"lampo":
					valo = exp(-(pow((u - 0.66) * 2.3, 2.0) + pow((v - 0.34) * 2.0, 2.0)))
					c = Color(0.4, 0.21, 0.09).lerp(Color(1.0, 0.76, 0.42), valo)
				"nortti":
					valo = exp(-(pow((u - 0.36) * 2.6, 2.0) + pow((v - 0.56) * 2.4, 2.0)))
					c = Color(0.03, 0.05, 0.14).lerp(Color(0.62, 0.84, 1.0), valo)
				"paiva":
					valo = 0.62
					c = Color(0.07, 0.08, 0.09).lerp(Color(0.2, 0.2, 0.19), v)
				_:
					valo = 0.12 + 0.1 * v
					c = Color(0.05, 0.055, 0.075).lerp(Color(0.13, 0.14, 0.18), v)
			# Esineet huoneessa varjokuvina
			if laji == "nortti":
				var tumma := Color(0.025, 0.035, 0.08)
				if v > 0.84:  # pöytä
					c = tumma.lerp(Color(0.12, 0.2, 0.36), valo * 0.6)
				if u > 0.13 and u < 0.33 and v > 0.5 and v < 0.84:  # näytön kylki
					c = tumma if u < 0.315 else Color(0.85, 0.95, 1.0)
				var paa := pow((u - 0.63) / 0.068, 2.0) + pow((v - 0.45) / 0.115, 2.0)
				var selka := pow((u - 0.7) / 0.15, 2.0) + pow((v - 0.92) / 0.36, 2.0)
				var lippa := u > 0.52 and u < 0.62 and absf(v - 0.4 - (0.62 - u) * 0.12) < 0.013
				if paa < 1.0 or selka < 1.0 or lippa:
					var reuna := clampf((0.64 - u) * 7.0, 0.0, 1.0) if paa < 1.0 else clampf((0.62 - u) * 9.0, 0.0, 1.0)
					c = tumma.lerp(Color(0.3, 0.52, 0.85), reuna * 0.7)
					if paa < 1.0 and v < 0.41:  # lippis
						c = c.darkened(0.45)
			elif laji == "lampo":
				var varjostin := v > 0.2 and v < 0.36 and absf(u - 0.66) < 0.05 + (v - 0.2) * 0.45
				if varjostin:
					c = Color(1.0, 0.9, 0.62)
				if absf(u - 0.66) < 0.008 and v >= 0.36 and v < 0.9:
					c = Color(0.3, 0.15, 0.07)
				if v > 0.8 and v < 0.97 and absf(u - 0.36) < 0.05 - (v - 0.8) * 0.08:  # ruukku ikkunalaudalla
					c = Color(0.36, 0.14, 0.07)
				for k in 9:  # viherkasvin lehdet
					var kulma := -2.7 + k * 0.29
					var l := Vector2(u - 0.36, (v - 0.8) * 0.8).rotated(-kulma)
					if l.x > 0.0 and l.x < 0.2 and absf(l.y) < 0.022 * sin(l.x / 0.2 * PI):
						c = Color(0.16, 0.16, 0.05)
			# Verhot: sivuilla laskokset, ylhäällä kappa
			var reuna_u := minf(u, 1.0 - u)
			var verho := 0.17 + 0.035 * sin(v * 3.0)
			if reuna_u < verho or v < 0.13 + 0.012 * sin(u * 60.0):
				var laskos := 0.72 + 0.28 * sin(u * 95.0 + v * 2.0)
				var kangas := {"lampo": Color(0.86, 0.5, 0.22), "nortti": Color(0.22, 0.3, 0.55), "paiva": Color(1.0, 0.97, 0.9)}.get(laji, Color(0.3, 0.3, 0.34)) as Color
				c = kangas * laskos * (0.3 + 0.75 * valo)
			c = c.darkened(0.25 * smoothstep(0.42, 0.5, maxf(absf(u - 0.5), absf(v - 0.5))))
			im.set_pixel(px, py, Color(c.r, c.g, c.b))
	im.generate_mipmaps()
	_kuvat[laji] = ImageTexture.create_from_image(im)
	return _kuvat[laji]


## Kodin ikkuna seinään (etu +Z): karmit, välipuu ja vesipelti. palaa = hehkuu, muuten päivänvalossa peilaava lasi.
## Palauttaa lasin materiaalin.
static func ikkuna(r: Node3D, p: Vector3, koko: Vector2, laji: String, palaa: bool) -> StandardMaterial3D:
	var valk := B.mat(Color(0.94, 0.94, 0.92))
	var hx := koko.x / 2.0
	var hy := koko.y / 2.0
	var osa := func(k: Vector3, q: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = B.boxm(k)
		mi.material_override = m
		mi.position = p + q
		r.add_child(mi)
	for s: float in [-1.0, 1.0]:
		osa.call(Vector3(0.13, koko.y + 0.26, 0.11), Vector3(s * (hx + 0.065), 0, 0.02), valk)
		osa.call(Vector3(koko.x + 0.02, 0.13, 0.11), Vector3(0, s * (hy + 0.065), 0.02), valk)
		osa.call(Vector3(0.045, koko.y, 0.05), Vector3(s * (hx - 0.022), 0, 0.0), valk)  # puite
		osa.call(Vector3(koko.x, 0.045, 0.05), Vector3(0, s * (hy - 0.022), 0.0), valk)
	osa.call(Vector3(0.075, koko.y, 0.07), Vector3(-0.3, 0, 0.005), valk)
	osa.call(Vector3(0.035, 0.09, 0.09), Vector3(-0.3, -0.1, 0.03), B.mat(Color(0.7, 0.7, 0.72)))  # tuuletusikkunan salpa
	osa.call(Vector3(koko.x + 0.34, 0.025, 0.2), Vector3(0, -hy - 0.14, 0.09), B.mat(Color(0.2, 0.2, 0.21)))  # vesipelti
	var m := StandardMaterial3D.new()
	m.albedo_texture = ikkunakuva(laji)
	if palaa:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.roughness = 0.06
		m.metallic = 0.35
		m.albedo_color = Color(0.8, 0.8, 0.8)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = koko
	q.mesh = qm
	q.material_override = m
	q.position = p + Vector3(0, 0, -0.012)
	r.add_child(q)
	return m


# --- Puhelinkoppi ja kylänraitti -----------------------------------------------------------------------------------------

## Puhelinkoppi (Hervannan esikuva): betonijalusta, alumiinirunko, kolme lasikenttää, siniset alakentät ja otsalauta, oven
## saranat ja kahva sekä kortti- ja kolikkopuhelin +X-seinällä. Lattia y = 0,12. Palauttaa {"laite": puhelimen keskikohta}.
static func koppi(r: Node3D) -> Dictionary:
	var alu := StandardMaterial3D.new()
	alu.albedo_color = Color(0.8, 0.82, 0.84)
	alu.metallic = 0.45
	alu.roughness = 0.38
	var sini := Kal.emali(Color(0.13, 0.36, 0.78))
	var pala := func(k: Vector3, q: Vector3, m: Material) -> MeshInstance3D: return Kal._laatikko(r, k, q, m)
	const H := 0.5  # sivun puolikas
	const Y0 := 0.12
	const Y1 := 2.3
	pala.call(Vector3(1.28, 0.12, 1.28), Vector3(0, 0.06, 0), B.mat(Color(0.5, 0.49, 0.47)))
	pala.call(Vector3(1.0, 0.012, 1.0), Vector3(0, Y0 + 0.002, 0), B.mat(Color(0.24, 0.24, 0.25)))
	for i in 9:  # lattian ritilä
		pala.call(Vector3(0.9, 0.006, 0.02), Vector3(0, Y0 + 0.01, -0.4 + i * 0.1), B.mat(Color(0.15, 0.15, 0.16)))
	for x: float in [-H, H]:
		for z: float in [-H, H]:
			pala.call(Vector3(0.075, Y1 - Y0, 0.075), Vector3(x, (Y0 + Y1) / 2.0, z), alu)
	var lasi := StandardMaterial3D.new()
	lasi.albedo_color = Color(0.78, 0.88, 0.95, 0.1)
	lasi.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lasi.roughness = 0.04
	lasi.metallic = 0.1
	lasi.cull_mode = BaseMaterial3D.CULL_DISABLED
	var pisarat: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for s in 4:  # sivut: 0 = +Z (ovi), 1 = +X, 2 = -Z, 3 = -X
		var n := Node3D.new()
		n.rotation.y = s * PI / 2.0
		r.add_child(n)
		for y: float in [Y0 + 0.035, 0.42, 1.0, 1.2, Y1 - 0.04]:
			Kal._laatikko(n, Vector3(0.93, 0.05 if y > 0.2 else 0.07, 0.05), Vector3(0, y, H), alu)
		Kal._laatikko(n, Vector3(0.92, 0.25, 0.02), Vector3(0, 0.28, H), sini)
		var g := Kal._laatikko(n, Vector3(0.92, Y1 - 0.45, 0.006), Vector3(0, (Y1 + 0.45) / 2.0, H), lasi)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Otsalauta: sininen, molemmin puolin valkoinen teksti kylttinä
		Kal._laatikko(n, Vector3(1.2, 0.2, 0.05), Vector3(0, Y1 + 0.1, H + 0.075), sini)
		var t := Label3D.new()
		t.text = "PUHELIN"
		t.font = Kyltit.fontti("lihava")
		t.font_size = 44
		t.pixel_size = 0.0036
		t.outline_size = 0
		t.modulate = Color(0.96, 0.97, 1.0)
		t.double_sided = false
		t.position = Vector3(0, Y1 + 0.1, H + 0.102)
		n.add_child(t)
		for k in 90:
			var q := Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.46, Y1 - 0.08), H + 0.004)
			var koko := rng.randf_range(0.0025, 0.006)
			pisarat.append(n.transform * Transform3D(Basis.from_scale(Vector3(koko, koko * rng.randf_range(1.0, 1.9), koko * 0.5)), q))
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.85, 0.92, 1.0, 0.55)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 0.05
	pm.metallic_specular = 1.0
	_monta(r, B.sphere(1.0, 8), pisarat, pm)
	# Ovi (+Z): kahva vasemmalla, saranat oikealla, tarra
	pala.call(Vector3(0.03, 0.34, 0.05), Vector3(-0.4, 1.1, H + 0.045), alu)
	for y: float in [0.55, 1.35, 2.05]:
		pala.call(Vector3(0.018, 0.09, 0.014), Vector3(0.475, y, H + 0.044), alu)
	pala.call(Vector3(0.2, 0.08, 0.004), Vector3(0.2, 1.1, H + 0.006), B.mat(Color(0.95, 0.95, 0.97)))
	pala.call(Vector3(0.18, 0.02, 0.005), Vector3(0.2, 1.118, H + 0.007), sini)
	# Katto ja loisteputki
	pala.call(Vector3(1.24, 0.03, 1.24), Vector3(0, Y1 + 0.215, 0), B.mat(Color(0.62, 0.64, 0.66)))
	pala.call(Vector3(1.0, 0.02, 1.0), Vector3(0, Y1 + 0.0, 0), B.mat(Color(0.9, 0.9, 0.88)))
	pala.call(Vector3(0.62, 0.03, 0.14), Vector3(0, Y1 - 0.02, 0), B.unshaded(Color(1.0, 0.97, 0.88)))
	# Puhelin: taustalevy, teräskuori, näyttö, näppäimet, korttiaukko, haarukka ja luettelohylly
	var c := Vector3(0.4, 1.5, -0.08)
	pala.call(Vector3(0.012, 0.62, 0.42), Vector3(0.468, 1.44, -0.02), Kal.emali(Color(0.82, 0.86, 0.2)))
	pala.call(Vector3(0.1, 0.4, 0.25), c + Vector3(0.012, 0, 0), Kal.rosteri(Color(0.42, 0.44, 0.47)))
	pala.call(Vector3(0.02, 0.38, 0.23), c + Vector3(-0.045, 0, 0), Kal.rosteri(Color(0.66, 0.68, 0.7)))
	pala.call(Vector3(0.006, 0.05, 0.13), c + Vector3(-0.057, 0.13, -0.02), B.unshaded(Color(0.45, 0.62, 0.3)))
	for iy in 4:
		for iz in 3:
			pala.call(Vector3(0.008, 0.022, 0.024), c + Vector3(-0.058, 0.055 - iy * 0.034, -0.055 + iz * 0.034), Kal.rosteri(Color(0.86, 0.87, 0.88)))
	pala.call(Vector3(0.006, 0.008, 0.07), c + Vector3(-0.057, -0.12, -0.03), B.mat(Color(0.03, 0.03, 0.03)))
	pala.call(Vector3(0.05, 0.03, 0.06), c + Vector3(-0.06, 0.12, 0.1), B.mat(Color(0.08, 0.08, 0.09)))
	pala.call(Vector3(0.22, 0.02, 0.62), Vector3(0.36, 1.13, 0.0), alu)
	pala.call(Vector3(0.19, 0.05, 0.26), Vector3(0.36, 1.165, 0.17), B.mat(Color(0.85, 0.72, 0.16)))  # puhelinluettelo
	pala.call(Vector3(0.18, 0.035, 0.25), Vector3(0.365, 1.165, 0.17), B.mat(Color(0.93, 0.92, 0.88)))
	return {"laite": c}


## Kylänraitti sateella kopin takana: märkä katu ja jalkakäytävä, kauppa, kerrostalo ja puutalo valoineen, puita, penkki ja autoja.
static func kylanraitti(r: Node3D) -> void:
	var katu := pinta(r, Vector2(150, 90), Vector3(0, -0.12, -10), Color.WHITE, Color.WHITE)
	katu.material_override = B.shader_mat("res://shaders/marka_katu.gdshader")
	# Kopin puolen jalkakäytävä laattoina, reunakivi ja nurmikaista takana
	var kaista := MeshInstance3D.new()
	kaista.mesh = B.boxm(Vector3(150, 0.12, 6.0))
	kaista.position = Vector3(0, -0.06, 0.6)
	kaista.material_override = B.shader_mat("res://shaders/marka_katu.gdshader", {"kuiva": Color(0.36, 0.355, 0.34), "marka": Color(0.17, 0.17, 0.17), "latakko": 0.585})
	r.add_child(kaista)
	for i in 46:  # laattojen saumat
		B.box(r, Vector3(0.018, 0.004, 6.0), Vector3(-26.0 + i * 0.75, 0.001, 0.6), Color(0.12, 0.12, 0.12), false)
	for i in 9:
		B.box(r, Vector3(36, 0.004, 0.018), Vector3(-9.0, 0.001, -2.35 + i * 0.75), Color(0.12, 0.12, 0.12), false)
	B.box(r, Vector3(150, 0.15, 0.16), Vector3(0, -0.055, -2.48), Color(0.4, 0.4, 0.4), false)
	var maali := Color(0.72, 0.72, 0.7)
	for k in 6:  # suojatie ja keskiviiva
		B.box(r, Vector3(0.5, 0.008, 5.6), Vector3(-10.5 + k * 1.0, -0.117, -5.6), maali, false)
		B.box(r, Vector3(2.4, 0.008, 0.12), Vector3(-1.0 + k * 6.0, -0.117, -5.8), maali, false)
	B.box(r, Vector3(150, 0.15, 3.2), Vector3(0, -0.055, -10.2), Color(0.3, 0.3, 0.3), false)  # vastapuolen jalkakäytävä
	pinta(r, Vector2(150, 40), Vector3(0, 0.0, -31.8), Color(0.15, 0.2, 0.1), Color(0.25, 0.3, 0.15))
	# Talot kadun toisella puolella (julkisivu +Z = kiertokulma PI)
	talot(r, [
		["K8", Vector3(-6.5, 0, -18.2), PI, {"l": 20.0, "d": 12.0, "v": "liike", "wall": Color(0.56, 0.33, 0.25), "roof": Color(0.2, 0.2, 0.21), "trim": Color(0.86, 0.85, 0.8)}],
		["K7", Vector3(-32.0, 0, -21.0), PI, {"l": 24.0, "d": 12.0, "n": 2, "krs": 3, "liike": true, "wall": Color(0.78, 0.74, 0.62), "roof": Color(0.22, 0.2, 0.2), "trim": Color(0.45, 0.32, 0.22)}],
		["K1", Vector3(13.5, 0, -19.5), PI, {"l": 10.0, "d": 9.0, "wall": Color(0.75, 0.62, 0.3), "roof": Color(0.35, 0.16, 0.13), "trim": Color(0.92, 0.91, 0.86)}],
		["K1", Vector3(-54.0, 0, -20.0), PI, {"l": 10.0, "d": 9.0, "wall": Color(0.5, 0.18, 0.14), "roof": Color(0.17, 0.17, 0.18), "trim": Color(0.92, 0.91, 0.86)}],
	], 0.55, 21)
	var kyltti := Kyltit.valolaatikko(r, "RAITTIKAUPPA", Color(0.75, 0.1, 0.1), Color(0.98, 0.95, 0.85), {"font": 126, "fontti": "lihava"})
	kyltti.position = Vector3(-12.8, 4.75, -12.02)
	var k2 := Kyltit.valolaatikko(r, "KAHVILA", Color(0.16, 0.28, 0.2), Color(0.95, 0.86, 0.55), {"font": 100, "fontti": "cooper"})
	k2.position = Vector3(1.0, 4.72, -12.02)
	for x: float in [-13.2, 0.2]:  # näyteikkunan valo jalkakäytävälle
		var l := OmniLight3D.new()
		l.position = Vector3(x, 2.4, -10.6)
		l.light_color = Color(1.0, 0.8, 0.5)
		l.light_energy = 1.6
		l.omni_range = 7.0
		r.add_child(l)
	var pt: Array = metsikko(Rect2(-75, -52, 150, 22), 70, Vector2(9, 17), Vector3(0.35, 0.35, 0.3), 14)
	pt.append_array([[-19.0, -13.0, 9.0, Forest.BIRCH], [5.6, -14.0, 10.0, Forest.BIRCH], [20.5, -13.0, 8.5, Forest.BIRCH], [-44.5, -13.0, 9.5, Forest.BIRCH],
		[7.4, -15.6, 2.2, Forest.BUSH], [18.0, -15.0, 2.0, Forest.BUSH]])
	puut(r, pt, 6)
	katulamppu(r, Vector3(-4.2, -0.02, -1.9), Vector3(0, 0, -1), true)
	katulamppu(r, Vector3(-27.0, -0.02, -1.9), Vector3(0, 0, -1), true)
	# Penkki ja roskakori kopin vieressä, pysäköity auto kaupan edessä
	var lauta := Color(0.42, 0.26, 0.15)
	for x: float in [-3.1, -1.9]:
		B.box(r, Vector3(0.07, 0.42, 0.42), Vector3(x, 0.21, -1.2), Color(0.3, 0.3, 0.3), false)
		B.box(r, Vector3(0.05, 0.45, 0.05), Vector3(x, 0.65, -1.4), Color(0.3, 0.3, 0.3), false)
	for i in 3:
		B.box(r, Vector3(1.6, 0.035, 0.12), Vector3(-2.5, 0.44, -1.34 + i * 0.14), lauta, false)
	for i in 2:
		B.box(r, Vector3(1.6, 0.1, 0.03), Vector3(-2.5, 0.65 + i * 0.16, -1.36), lauta, false)
	B.mesh(r, B.cyl(0.2, 0.17, 0.6, 14), Vector3(-1.25, 0.5, -1.25), Color(0.16, 0.34, 0.2))
	B.mesh(r, B.cyl(0.03, 0.03, 0.4, 8), Vector3(-1.25, 0.1, -1.25), Color(0.3, 0.3, 0.3))
	B.parked_car(r, Vector3(-6.4, -0.12, -8.1), 90.0, Color(0.72, 0.68, 0.5), "lada")
