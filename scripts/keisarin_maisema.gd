extends Node3D
## Keisarin kyydin maisema (keisarin_kyyti_game.gd): vuoden 1819 kärrytie metsän halki Oulujärven rantaan. Maasto on yksi verkko
## (tien urat ja keskinurmi, ojat, kumpuileva metsänpohja, purot ja ranta), puut pelin omia (forest.gd), heinä, varvut, kukat
## ja kivet MultiMesheinä. Tie on tasainen (y = 0) ja kulkee -Z-suuntaan: s = matka lähdöstä, z = -s, x = sivu (oikea +).

const B := preload("res://scripts/build.gd")
const Forest := preload("res://scripts/forest.gd")
const Matka := preload("res://scripts/matkamaisema.gd")
const Muoto := preload("res://scripts/muoto.gd")

const TAKA := 45.0             # maisemaa lähtöpaikan takana (m)
const VESI_Y := -0.07          # järven pinta
const PURO_Y := -0.3
const OJA_X := 2.9
const AUKIO := Vector2(230.0, 270.0)   # niitty tien vasemmalla puolella (lato, pisteaita ja kyläläiset)
const LATO := Vector3(-13.0, 0, -252.0)
const SARAKKEET := [0.0, 0.2, 0.42, 0.65, 0.88, 1.25, 1.75, 2.1, 2.35, 2.6, 2.9, 3.2, 3.55, 4.2, 5.4, 7.2, 9.5, 12.5, 16.0, 20.5, 26.0, 33.0, 43.0, 58.0, 80.0, 115.0]

var pituus := 420.0
var tie := 2.3
var vyohykkeet: Array = []     # {kind: "kura" / "silta", z0, z1}
var _rng := RandomNumberGenerator.new()
var _kohina := FastNoiseLite.new()


static func luo(isa: Node3D, pituus_: float, tie_: float, vyohykkeet_: Array) -> Node3D:
	var m: Node3D = load("res://scripts/keisarin_maisema.gd").new()
	m.name = "Maisema"
	m.pituus = pituus_
	m.tie = tie_
	m.vyohykkeet = vyohykkeet_
	isa.add_child(m)
	m._rakenna()
	return m


func _rakenna() -> void:
	_rng.seed = 1819
	_kohina.seed = 1819
	_kohina.frequency = 0.02
	_maa()
	for v: Dictionary in vyohykkeet:
		if v.kind == "silta":
			_puro(v)
		else:
			_kura(v)
	_vesi()
	_metsa()
	_kasvit()
	_kivet()
	_rakennelmat()


# --- Maasto -----------------------------------------------------------------------------------------------------------

func _k(x: float, s: float, tiheys := 1.0) -> float:
	return _kohina.get_noise_2d(x * tiheys, s * tiheys)


## Vyöhyke, jonka alueella s on, tai tyhjä. vara laajentaa aluetta (m).
func _vyohyke(kind: String, s: float, vara := 0.0) -> Dictionary:
	for v: Dictionary in vyohykkeet:
		if v.kind == kind and s >= float(v.z0) - vara and s <= float(v.z1) + vara:
			return v
	return {}


## Puron keskikohta: tien kohdalla suorassa, sivuilla mutkitellen.
func _puron_s(v: Dictionary, x: float) -> float:
	return (float(v.z0) + float(v.z1)) / 2.0 + _k(x * 1.7, float(v.z0) * 3.0) * 11.0 * smoothstep(3.0, 16.0, absf(x))


## 1 = puron pohjalla, 0 = penkereen päällä.
func _purossa(x: float, s: float) -> float:
	var v := _vyohyke("silta", s, 14.0)
	if v.is_empty():
		return 0.0
	var puoli := (float(v.z1) - float(v.z0)) / 2.0
	return 1.0 - smoothstep(puoli - 1.9, puoli - 0.15, absf(s - _puron_s(v, x)))


func _rannalla(x: float, s: float) -> float:
	if s < pituus - 16.0:
		return 0.0
	# Tien päässä pieni hiekkaniemi: laiturin luiska lähtee kuivalta.
	var raja := pituus + 4.8 - 1.8 * smoothstep(1.7, 6.0, absf(x)) + _k(x * 1.4, 900.0) * 9.0 * smoothstep(5.0, 18.0, absf(x))
	return smoothstep(raja - 9.0, raja + 16.0, s)


func korkeus(x: float, s: float) -> float:
	var a := absf(x)
	var y := 0.0
	if a < tie:
		# Urat ja keskiharjanne loivenevat rantahiekkaan, muuten vesiraja kulkisi uria pitkin tielle.
		y = (0.02 * exp(-pow(a / 0.24, 2.0)) - 0.022 * exp(-pow((a - 0.65) / 0.17, 2.0))) * (1.0 - smoothstep(pituus - 12.0, pituus - 6.0, s)) - 0.012
	else:
		# Oja: loiva luiska tien reunasta, pohja ja metsän puolen reuna. Sammuu rannan aukealla.
		var oja := smoothstep(tie - 0.05, OJA_X, a) * (1.0 - smoothstep(OJA_X + 0.05, 3.7, a)) * (1.0 - smoothstep(pituus - 34.0, pituus - 22.0, s))
		y = -0.012 - 0.3 * oja * (0.85 + 0.35 * _k(x, s, 3.0))
		var maasto := _k(x + 200.0, s, 1.1) * 2.1 + _k(x, s + 500.0, 5.0) * 0.3
		if x < 0.0 and s > AUKIO.x - 6.0 and s < AUKIO.y + 6.0:
			maasto *= 0.2
		y += (maasto + 0.35) * smoothstep(3.6, 15.0, a) * (1.0 - smoothstep(pituus - 46.0, pituus - 14.0, s))
	y = lerpf(y, -0.8, _purossa(x, s))
	return lerpf(y, -1.5, _rannalla(x, s))


## Maalaji: [väri a, väri b, sorapintaisuus].
func _maalaji(x: float, s: float, y: float) -> Array:
	var a := absf(x)
	var ranta := _rannalla(x, s)
	if ranta > 0.0 and a > 1.4 or s > pituus - 1.0:
		return [Color(0.62, 0.55, 0.42), Color(0.76, 0.69, 0.55), 0.7]
	if _purossa(x, s) > 0.45:
		return [Color(0.13, 0.11, 0.08), Color(0.24, 0.21, 0.15), 0.5]
	if a < tie - 0.1:
		if a < 0.3 and s < pituus - 9.0 and _k(3.0, s, 9.0) > -0.12:  # keskinurmi katkeilee
			return [Color(0.31, 0.35, 0.16), Color(0.47, 0.44, 0.26), 0.4]
		if absf(a - 0.65) < 0.2:
			return [Color(0.4, 0.33, 0.23), Color(0.52, 0.44, 0.31), 1.0]
		return [Color(0.49, 0.41, 0.28), Color(0.64, 0.55, 0.4), 1.0]
	if a < 2.75:
		return [Color(0.34, 0.36, 0.17), Color(0.5, 0.46, 0.27), 0.3]
	if a < 3.3 and y < -0.1:
		return [Color(0.17, 0.2, 0.09), Color(0.27, 0.27, 0.13), 0.0]
	if x < 0.0 and x > -24.0 and s > AUKIO.x and s < AUKIO.y:  # niitty
		return [Color(0.36, 0.45, 0.16), Color(0.56, 0.56, 0.25), 0.0]
	if a < 7.5:
		return [Color(0.27, 0.36, 0.14), Color(0.39, 0.44, 0.19), 0.0]
	if _k(x, s, 4.0) > 0.12:  # sammalta ja varvikkoa, muuten neulaskariketta
		return [Color(0.2, 0.28, 0.1), Color(0.33, 0.38, 0.15), 0.0]
	return [Color(0.23, 0.23, 0.12), Color(0.36, 0.3, 0.18), 0.1]


func _maa() -> void:
	var rivit: Array[float] = []
	var s := -TAKA
	while s < pituus + 42.0:
		rivit.append(s)
		s += 0.42 if not _vyohyke("silta", s, 7.0).is_empty() or absf(s - pituus + 2.0) < 5.0 else 1.15
	var sar: Array[float] = []
	for i in range(SARAKKEET.size() - 1, 0, -1):
		sar.append(-float(SARAKKEET[i]))
	for x: float in SARAKKEET:
		sar.append(x)
	# Rivit lasketaan rinnakkain (22 000 pistettä yhdessä säikeessä vie yli sekunnin).
	var w := sar.size()
	var tulos: Array = []
	tulos.resize(rivit.size())
	var laske := func(j: int) -> void:
		var pisteet := PackedVector3Array()
		var varit := PackedColorArray()
		var toiset := PackedFloat32Array()
		for x in sar:
			var y := korkeus(x, rivit[j])
			var m := _maalaji(x, rivit[j], y)
			var cb: Color = (m[1] as Color).srgb_to_linear()
			pisteet.append(Vector3(x, y, -rivit[j]))
			varit.append((m[0] as Color).srgb_to_linear())
			toiset.append_array([cb.r, cb.g, cb.b, m[2]])
		tulos[j] = [pisteet, varit, toiset]
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(laske, rivit.size(), -1, true, "kyydin maasto"))
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var c0 := PackedFloat32Array()
	for t: Array in tulos:
		v.append_array(t[0])
		c.append_array(t[1])
		c0.append_array(t[2])
	var n := PackedVector3Array()
	n.resize(v.size())
	var idx := PackedInt32Array()
	for j in rivit.size():
		for i in w:
			var k := j * w + i
			var dx := v[k + (1 if i < w - 1 else 0)] - v[k - (1 if i > 0 else 0)]
			var dz := v[k - (w if j > 0 else 0)] - v[k + (w if j < rivit.size() - 1 else 0)]
			n[k] = dz.cross(dx).normalized()
			if j < rivit.size() - 1 and i < w - 1:
				idx.append_array([k, k + w, k + 1, k + 1, k + w, k + w + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_CUSTOM0] = c0
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = "Maa"
	mi.mesh = am
	mi.material_override = B.shader_mat("res://shaders/ground_blend.gdshader", {"bump": 0.4})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Puron vesi uoman mukaan.
func _puro(v: Dictionary) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var puoli := (float(v.z1) - float(v.z0)) / 2.0 - 0.4
	var n := 90
	for i in n + 1:
		var x := lerpf(-90.0, 90.0, float(i) / n)
		var c := _puron_s(v, x)
		for sg: float in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, PURO_Y, -(c + sg * puoli)))
	for i in n:
		for k: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/mini_vesi.gdshader", {"syva": Color(0.07, 0.08, 0.05), "taivas": Color(0.4, 0.5, 0.52), "lapi": 0.35,
		"aalto": 0.8, "korkeus": 0.5})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Kura: märkä, möykkyinen savi tien leveydeltä, syvät urat ja niiden reunoille puristunut lieju. Lätäköt painanteissa.
func _kura(v: Dictionary) -> void:
	var z0 := float(v.z0)
	var z1 := float(v.z1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 40
	var ns := int((z1 - z0) / 0.16)
	for j in ns + 1:
		var s := lerpf(z0, z1, float(j) / ns)
		for i in nx + 1:
			var x := lerpf(-tie - 0.25, tie + 0.25, float(i) / nx)
			var a := absf(x)
			var reuna := minf(smoothstep(0.0, 1.1, minf(s - z0, z1 - s) + _k(x, s, 22.0) * 0.8), 1.0 - smoothstep(tie - 0.85, tie - 0.1, a + _k(x, s, 26.0) * 0.5))
			var ura := exp(-pow((a - 0.66) / 0.15, 2.0))
			var valli := exp(-pow((a - 0.94) / 0.1, 2.0)) + exp(-pow((a - 0.4) / 0.09, 2.0))
			var moykky := _k(x, s, 75.0) * 0.03 + _k(x, s, 170.0) * 0.012
			var y := korkeus(x, s) + maxf(0.018, lerpf(0.018, 0.055 + moykky - 0.035 * ura + 0.028 * valli * (0.7 + _k(x, s, 60.0)), reuna))
			var c := Color(0.25, 0.165, 0.08).lerp(Color(0.45, 0.33, 0.18), clampf(0.45 + _k(x, s, 40.0) * 0.9 + 0.35 * valli - 0.5 * ura, 0.0, 1.0))
			c.a = smoothstep(0.04, 0.5, reuna)  # reuna häipyy tiehen
			st.set_color(c)
			st.add_vertex(Vector3(x, y, -s))
	var w := nx + 1
	for j in ns:
		for i in nx:
			var a := j * w + i
			for k: int in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _haipyva()
	mat.roughness = 0.6  # kiiltävämpi kura heijastaisi taivaan sinen
	mat.metallic_specular = 0.3
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	for k in 9:
		var s := lerpf(z0 + 1.2, z1 - 1.2, (k + _rng.randf()) / 9.0)
		var urassa := k % 3 != 2
		var x := (0.66 if k % 2 == 0 else -0.66) if urassa else (1.0 if k % 2 == 0 else -1.0) * _rng.randf_range(1.15, 1.7)
		latakko(self, Vector3(x, 0.004 if urassa else 0.046, -s), _rng.randf_range(0.14, 0.2) if k % 3 != 2 else _rng.randf_range(0.2, 0.34), 3.2 if k % 3 != 2 else 1.3, k)


## Pistevärit läpikuultavina: kura ja kuopan reuna häipyvät tien pintaan. Piirtyy ennen lätäköitä.
static func _haipyva() -> StandardMaterial3D:
	var mat := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = -1
	return mat


## Vesilätäkkö: epäsäännöllinen pinta, joka peilaa taivasta. pitka = pituus tien suunnassa leveyteen nähden.
static func latakko(isa: Node3D, p: Vector3, r: float, pitka: float, k: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	var reuna: Array[Vector3] = []
	for i in n:
		var a := TAU * i / n
		var rr := r * (1.0 + 0.16 * sin(a * 2.0 + k) + 0.11 * sin(a * 3.0 + k * 2.3) + 0.06 * sin(a * 5.0 + k * 1.1))
		reuna.append(Vector3(cos(a) * rr, 0, sin(a) * rr * pitka))
	for i in n:
		for q: Vector3 in [Vector3.ZERO, reuna[i], reuna[(i + 1) % n]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = p
	mi.material_override = B.shader_mat("res://shaders/mini_vesi.gdshader", {"syva": Color(0.13, 0.1, 0.07), "taivas": Color(0.62, 0.72, 0.8), "lapi": 0.25,
		"aalto": 1.6, "korkeus": 0.22})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)
	return mi


## Järvi: vesi rannasta taivaanrantaan ja vaahtoreuna rantaviivassa.
func _vesi() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, 700.0)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(0, VESI_Y, -(pituus - 4.0 + 350.0))
	mi.material_override = B.shader_mat("res://shaders/mini_vesi.gdshader", {"syva": Color(0.06, 0.19, 0.28), "taivas": Color(0.5, 0.67, 0.8), "lapi": 0.3,
		"aalto": 0.3})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# --- Kasvit -----------------------------------------------------------------------------------------------------------

## Paikka, johon puu tai pensas ei sovi: tie, puro, niitty, lato ja rannan aukea.
func _vapaa(x: float, s: float, vara: float) -> bool:
	if _purossa(x, s) > 0.0 and vara > 0.0:
		return false
	if x < 0.0 and x > -25.0 and s > AUKIO.x - 1.0 and s < AUKIO.y + 1.0:
		return false
	return not (s > pituus - 30.0 and absf(x) < 17.0) and s < pituus - 3.0


func _metsa() -> void:
	var puut: Array = []
	for i in 1500:
		var s := _rng.randf_range(-TAKA + 2.0, pituus)
		var sx := 1.0 if i % 2 == 0 else -1.0
		var a := 7.4 + pow(_rng.randf(), 1.35) * 62.0  # latvus ei ulotu tien ja kameran väliin
		var x := sx * a
		if not _vapaa(x, s, 1.0):
			continue
		var reuna := a < 11.0
		var r := _rng.randf()
		var sp: int = Forest.PINE if r < 0.42 else (Forest.SPRUCE if r < 0.8 else (Forest.BIRCH if r < 0.96 else Forest.ASPEN))
		var h := _rng.randf_range(8.0, 14.0) if reuna else _rng.randf_range(11.0, 20.0)
		if reuna and sp == Forest.SPRUCE:
			h = _rng.randf_range(5.0, 9.5)
		if s > pituus - 40.0 and r > 0.3:  # rannan koivikko
			sp = Forest.BIRCH
			h = _rng.randf_range(7.0, 12.0)
		puut.append(_puu(x, s, h, sp))
	for i in 420:  # taimikkoa ja pajukkoa metsän reunassa
		var s := _rng.randf_range(-TAKA + 2.0, pituus - 6.0)
		var x := (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(5.0, 13.0)
		if _vapaa(x, s, 1.0):
			var taimi := _rng.randf() < 0.4
			puut.append(_puu(x, s, _rng.randf_range(1.2, 3.2) if taimi else _rng.randf_range(1.0, 2.1), Forest.SPRUCE if taimi else Forest.BUSH))
	for sa: Array in [[-95.0, 150.0, 17.0], [70.0, 235.0, 24.0], [-30.0, 330.0, 20.0]]:
		puut.append_array(_saari(float(sa[0]), pituus + float(sa[1]), float(sa[2])))
	var f := Forest.new()
	f.name = "Metsa"
	f.lahi_kerroin = 1.4
	add_child(f)
	f.load_list(puut, 1819)


func _puu(x: float, s: float, h: float, sp: int) -> Dictionary:
	# Pajupensas upotetaan, jotta lehvistö alkaa maasta eikä rungon päästä.
	return {"pos": Vector3(x, korkeus(x, s) - (h * 0.32 if sp == Forest.BUSH else 0.05), -s), "h": h, "sp": sp}


## Metsäinen saari järvellä. Palauttaa puut.
func _saari(x: float, s: float, r: float) -> Array:
	var kumpu := B.mesh(self, B.sphere(1.0, 20), Vector3(x, VESI_Y - 0.4, -s), Color.WHITE)
	kumpu.scale = Vector3(r * 1.5, 2.2, r * 0.7)
	kumpu.material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.27, 0.3, 0.17), "color_b": Color(0.5, 0.47, 0.4),
		"scale": 0.12, "fine_scale": 0.9})
	var out: Array = []
	for k in int(r * 5.0):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 0.85
		out.append({"pos": Vector3(x + cos(a) * r * 1.5 * d, VESI_Y - 0.5 + 2.2 * sqrt(1.0 - d * d), -s + sin(a) * r * 0.7 * d),
			"h": _rng.randf_range(8.0, 15.0), "sp": Forest.PINE if _rng.randf() < 0.7 else Forest.SPRUCE})
	return out


## MultiMesh 60 m:n lohkoina tietä pitkin: kameran takana ja kaukana olevat lohkot jäävät piirtämättä.
func _monta(mesh: Mesh, kohdat: Array[Transform3D], mat: Material, nakyy := 130.0, varjo := false) -> void:
	var lohkot := {}
	for t in kohdat:
		var k := floori(-t.origin.z / 60.0)
		if not lohkot.has(k):
			lohkot[k] = []
		(lohkot[k] as Array).append(t)
	for k: int in lohkot:
		var lista: Array = lohkot[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = lista.size()
		var keski := Vector3(0, 0, -(k + 0.5) * 60.0)
		for i in lista.size():
			var t: Transform3D = lista[i]
			t.origin -= keski
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = keski
		mi.material_override = mat
		mi.visibility_range_end = nakyy
		mi.visibility_range_end_margin = 10.0
		if not varjo:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _tupas(x: float, s: float, koko: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(koko), Vector3(x, korkeus(x, s) - 0.02, -s))


func _kasvit() -> void:
	var m: Node3D = Matka.new()  # heinätupas ja kukat samat kuin matkamaisemassa
	var tupas: ArrayMesh = m._tupas_mesh()
	var heina: Array[Transform3D] = []
	for i in 9000:
		var s := _rng.randf_range(-TAKA + 3.0, pituus - 1.0)
		var niitty := i % 6 == 0
		if niitty:
			s = _rng.randf_range(AUKIO.x, AUKIO.y)
		var x := (1.0 if _rng.randf() < 0.5 else -1.0) * (tie + 0.05 + pow(_rng.randf(), 1.5) * 6.0)
		if niitty:
			x = -_rng.randf_range(3.4, 24.0)
			if Vector2(x - LATO.x, -s - LATO.z).length() < 3.6:
				continue
		if _purossa(x, s) > 0.6 or _rannalla(x, s) > 0.0:
			continue
		var h := _rng.randf_range(0.28, 0.6) * (0.5 + 0.5 * smoothstep(tie, tie + 1.0, absf(x)))
		if s > pituus - 24.0:
			h *= 0.5
		heina.append(_tupas(x, s, Vector3(0.75, h, 0.75)))
	_monta(tupas, heina, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.13, 0.22, 0.07), "karki": Color(0.53, 0.58, 0.26)}))
	# Keskinurmi: matalaa ja kärryjen harventamaa.
	var matala: Array[Transform3D] = []
	for i in 2600:
		var s := _rng.randf_range(-TAKA + 3.0, pituus - 6.0)
		var x := _rng.randfn(0.0, 0.11)
		if _k(3.0, s, 9.0) < -0.12 or not _vyohyke("silta", s, 0.3).is_empty() or not _vyohyke("kura", s, 0.2).is_empty():
			continue
		matala.append(_tupas(x, s, Vector3(0.36, _rng.randf_range(0.07, 0.16), 0.36)))
	_monta(tupas, matala, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.2, 0.25, 0.1), "karki": Color(0.55, 0.55, 0.3), "tuuli": 0.03}), 70.0)
	# Varvikko (mustikka ja puolukka) metsän puolella laikkuina.
	var varvut: Array[Transform3D] = []
	for i in 8500:
		var s := _rng.randf_range(-TAKA + 3.0, pituus - 32.0)
		var x := (1.0 if i % 2 == 0 else -1.0) * _rng.randf_range(5.0, 22.0)
		if _k(x, s, 4.0) < 0.02 or not _vapaa(x, s, 1.0):
			continue
		var k := _rng.randf_range(0.8, 1.25)
		varvut.append(_tupas(x, s, Vector3(k, k * _rng.randf_range(0.8, 1.1), k)))
	_monta(_varpu_mesh(), varvut, B.vcol_srgb_mat(), 75.0)
	for laji: String in ["horsma", "koiranputki", "kakkara"]:
		var kohdat: Array[Transform3D] = []
		for l in 26:
			var s0 := _rng.randf_range(0.0, pituus - 30.0) if l > 7 else _rng.randf_range(AUKIO.x, AUKIO.y)
			var x0 := (1.0 if _rng.randf() < 0.5 and l > 7 else -1.0) * _rng.randf_range(3.6, 6.0)
			for k in _rng.randi_range(7, 18):
				var x := x0 + _rng.randfn(0.0, 0.6)
				var s := s0 + _rng.randfn(0.0, 1.6)
				if absf(x) < 3.3 or _purossa(x, s) > 0.2:
					continue
				kohdat.append(_tupas(x, s, Vector3.ONE * _rng.randf_range(0.7, 1.1)))
		_monta(m._kukka_mesh(laji), kohdat, B.vcol_srgb_mat(), 90.0)
	m.free()


## Mustikanvarpu: haarovia oksia ja pieniä lehtiä, 25 cm.
func _varpu_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 26:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.2
		var p := Vector3(cos(a) * r, _rng.randf_range(0.05, 0.25) * (1.0 - r * 1.6), sin(a) * r)
		var u := Vector3(cos(a + _rng.randf_range(-1.0, 1.0)), _rng.randf_range(-0.1, 0.5), sin(a + _rng.randf_range(-1.0, 1.0))).normalized() * _rng.randf_range(0.035, 0.055)
		var sv := u.cross(Vector3.UP).normalized() * u.length() * 0.5
		var c := Color(0.14, 0.25, 0.08).lerp(Color(0.3, 0.42, 0.14), clampf(p.y * 4.0, 0.0, 1.0) * _rng.randf_range(0.6, 1.0))
		for q: Vector3 in [p, p + u * 0.5 + sv, p + u, p, p + u, p + u * 0.5 - sv, p, p + u, p + u * 0.5 + sv, p, p + u * 0.5 - sv, p + u]:
			st.set_normal(Vector3.UP)
			st.set_color(c)
			st.add_vertex(q)
	return st.commit()


# --- Kivet ja rakennelmat ---------------------------------------------------------------------------------------------

func _kivet() -> void:
	for laji in 3:
		var kohdat: Array[Transform3D] = []
		for i in 46:
			var s := _rng.randf_range(-20.0, pituus + 8.0)
			var x := (1.0 if i % 2 == 0 else -1.0) * (3.1 + pow(_rng.randf(), 1.4) * 15.0)
			var r := _rng.randf_range(0.12, 0.45) * (1.6 if absf(x) > 6.0 and _rng.randf() < 0.3 else 1.0)
			if Vector2(x - LATO.x, -s - LATO.z).length() < 4.5:
				continue
			kohdat.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(r, r * _rng.randf_range(0.6, 0.9), r)), Vector3(x, korkeus(x, s) + r * 0.12, -s)))
		_monta(B.kivi_mesh(laji, 1.0), kohdat, B.shader_mat("res://shaders/kallio.gdshader", {"savy": Color(0.5, 0.49, 0.47), "sammal": 0.55}), 160.0, true)


## Virstanpylväät, pisteaita ja hirsilato yhtenä verkkona pisteväreillä.
func _rakennelmat() -> void:
	var bt := B.Batch.new()
	var laatikko := B.boxm(Vector3.ONE)
	var lierio := B.cyl(1.0, 1.0, 1.0, 9)
	var huippu := B.cyl(0.0, 1.0, 1.0, 4)
	var puu := func(a: Vector3, b: Vector3, r: float, c: Color) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		bt.add(lierio, Transform3D(Basis(x * r, (b - a), x.cross(y) * r), (a + b) / 2.0), c.lightened(_rng.randf_range(-0.05, 0.07)))
	# Virstanpylväät (punamullattu tolppa, valkea virstalauta ja terävä pää) 100 m:n välein tien oikealla puolella.
	for m in 4:
		var s := 20.0 + m * 100.0
		var p := Vector3(3.9, korkeus(3.9, s), -s)
		bt.add(laatikko, Transform3D(Basis.from_scale(Vector3(0.17, 1.9, 0.17)), p + Vector3(0, 0.85, 0)), Color(0.5, 0.15, 0.1))
		bt.add(huippu, Transform3D(Basis(Vector3.UP, PI / 4.0) * Basis.from_scale(Vector3(0.14, 0.16, 0.14)), p + Vector3(0, 1.88, 0)), Color(0.42, 0.12, 0.08))
		bt.add(laatikko, Transform3D(Basis.from_scale(Vector3(0.36, 0.26, 0.03)), p + Vector3(0, 1.5, 0.1)), Color(0.2, 0.17, 0.15))
		bt.add(laatikko, Transform3D(Basis.from_scale(Vector3(0.32, 0.22, 0.03)), p + Vector3(0, 1.5, 0.106)), Color(0.9, 0.88, 0.8))
	# Pisteaita niityn reunassa: seiväsparit ja niiden väliin vinoon ladotut riu'ut.
	var harmaa := Color(0.47, 0.45, 0.41)
	var ax := -4.9
	for k in 19:
		var s := AUKIO.x + 1.0 + k * 2.0
		if k > 0 and k % 9 == 0:
			continue  # veräjän aukko
		var y := korkeus(ax, s)
		for sd: float in [-0.09, 0.09]:
			puu.call(Vector3(ax + sd, y - 0.2, -s), Vector3(ax + sd * 0.7, y + _rng.randf_range(1.35, 1.6), -s), 0.026, harmaa)
		for r in 5:
			var p0 := Vector3(ax + _rng.randf_range(-0.03, 0.03), y + 0.08 + r * 0.24, -s + 0.9)
			puu.call(p0, p0 + Vector3(_rng.randf_range(-0.03, 0.03), 0.85 + _rng.randf_range(-0.05, 0.05), -3.5), 0.03 - r * 0.001, harmaa.lerp(Color(0.56, 0.53, 0.46), _rng.randf()))
	# Hirsilato: pyöröhirret risteävät nurkissa, seinät leviävät ylöspäin, malkakatto ja oviaukko tielle.
	var o := LATO + Vector3(0, korkeus(LATO.x, -LATO.z) + 0.1, 0)
	var hr := 0.13
	for r in 10:
		var lev := 2.1 + r * 0.035
		var syv := 1.75 + r * 0.03
		var y := 0.1 + r * hr * 1.85
		for sg: float in [-1.0, 1.0]:
			var c := harmaa.darkened(_rng.randf_range(0.0, 0.18))
			puu.call(o + Vector3(-lev - 0.3, y, sg * syv), o + Vector3(lev + 0.3, y, sg * syv), hr, c)
			if sg > 0.0 and r > 0 and r < 8:  # tien puolella oviaukko
				for e: float in [-1.0, 1.0]:
					puu.call(o + Vector3(sg * lev, y + hr * 0.9, e * 0.55), o + Vector3(sg * lev, y + hr * 0.9, e * (syv + 0.3)), hr, c)
			else:
				puu.call(o + Vector3(sg * lev, y + hr * 0.9, -syv - 0.3), o + Vector3(sg * lev, y + hr * 0.9, syv + 0.3), hr, c)
	var ylin := 0.1 + 10 * hr * 1.85
	bt.add(laatikko, Transform3D(Basis.from_scale(Vector3(3.9, 1.1, 3.2)), o + Vector3(-0.15, 0.6, 0)), Color(0.55, 0.5, 0.28))  # heinää sisällä
	for r in 5:  # päätykolmiot
		for sg: float in [-1.0, 1.0]:
			var pu := 2.3 * (1.0 - (r + 0.6) / 5.4)
			puu.call(o + Vector3(-pu, ylin + r * hr * 1.8, sg * 1.95), o + Vector3(pu, ylin + r * hr * 1.8, sg * 1.95), hr, harmaa.darkened(0.12))
	var harja := ylin + 5 * hr * 1.8 + 0.12
	for sg: float in [-1.0, 1.0]:
		for k in 15:
			var z := lerpf(-2.45, 2.45, k / 14.0)
			puu.call(o + Vector3(0, harja, z), o + Vector3(sg * 2.95, ylin - 0.32, z), 0.175, Color(0.42, 0.4, 0.36).darkened(_rng.randf_range(0.0, 0.2)))
		for k in 3:  # painoriu'ut katteen päällä
			var t := 0.2 + k * 0.33
			var q := Vector3(sg * 2.95 * t, lerpf(harja, ylin - 0.32, t) + 0.21, 0)
			puu.call(o + q + Vector3(0, 0, -2.6), o + q + Vector3(0, 0, 2.6), 0.05, harmaa)
	puu.call(o + Vector3(0, harja + 0.18, -2.65), o + Vector3(0, harja + 0.18, 2.65), 0.11, harmaa)
	var mi := MeshInstance3D.new()
	mi.name = "Rakennelmat"
	mi.mesh = bt.commit()
	mi.material_override = B.vcol_srgb_mat()
	add_child(mi)


# --- Esteiden mallit --------------------------------------------------------------------------------------------------

## Kuoppa: ajettu monttu, jonka reunalle on noussut maavalli. Pohjalla lätäkkö. r = osumasäde.
static func kuoppa(isa: Node3D, r: float, k: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 30
	# [säde, korkeus, väri]: maan taso, vallin harja, sisäluiska ja pohja.
	var kehat := [[1.62, 0.01, Color(0.57, 0.48, 0.34, 0.0)], [1.38, 0.018, Color(0.59, 0.5, 0.35, 0.35)], [1.16, 0.046, Color(0.55, 0.45, 0.31)], [1.0, 0.04, Color(0.4, 0.31, 0.2)],
		[0.86, 0.016, Color(0.25, 0.18, 0.11)], [0.6, 0.006, Color(0.18, 0.13, 0.08)], [0.0, 0.004, Color(0.16, 0.11, 0.07)]]
	for q: Array in kehat:
		for i in n:
			var a := TAU * i / n
			var m := 1.0 + 0.1 * sin(a * 2.0 + k * 1.7) + 0.07 * sin(a * 3.0 + k) + 0.04 * sin(a * 7.0 + k * 2.1)
			var y: float = float(q[1]) * (1.0 + 0.45 * sin(a * 4.0 + k) * sin(a * 3.0 + k * 0.7)) if float(q[1]) > 0.03 else float(q[1])
			st.set_color(q[2])
			st.add_vertex(Vector3(cos(a) * r * float(q[0]) * m, y, sin(a) * r * float(q[0]) * m * 0.9))
	for j in kehat.size() - 1:
		for i in n:
			var a := j * n + i
			var b := j * n + (i + 1) % n
			for q: int in [a, a + n, b, b, a + n, b + n]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _haipyva()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	isa.add_child(mi)
	latakko(isa, Vector3(0, 0.019, 0), r * 0.74, 0.88, k)


## Kanto: kaarnainen tyvi levenee juuriksi, sahattu pinta vuosirenkaineen. r = tyven säde, 42 cm korkea.
static func kanto(isa: Node3D, r: float, k: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var tasot := [-0.05, 0.0, 0.03, 0.07, 0.12, 0.19, 0.28, 0.36, 0.415]
	for y: float in tasot:
		for i in n:
			var a := TAU * i / n
			var juuri := pow(0.5 + 0.5 * cos(a * 5.0 + k + 0.5 * sin(a * 2.0)), 2.0)
			var lev := r * (0.84 + 1.05 * exp(-maxf(y, 0.0) / 0.055) * juuri + 0.16 * exp(-maxf(y, 0.0) / 0.12))
			var uurre := 0.5 + 0.5 * sin(a * 23.0 + 1.7 * sin(y * 17.0 + a * 3.0 + k))
			lev *= 1.0 - 0.05 * uurre
			st.set_color(Color(0.23, 0.17, 0.12).lerp(Color(0.44, 0.34, 0.25), uurre).lerp(Color(0.24, 0.3, 0.13), 0.55 * smoothstep(0.1, -0.02, y)))
			st.add_vertex(Vector3(cos(a) * lev, y + (0.02 * cos(a) if y > 0.4 else 0.0), sin(a) * lev))
	for j in tasot.size() - 1:
		for i in n:
			var a := j * n + i
			var b := j * n + (i + 1) % n
			for q: int in [a, b, a + n, b, b + n, a + n]:
				st.add_index(q)
	# Sahauspinta omina pisteinään: kaarnan reuna, pintapuu ja sydänpuun lustot.
	var alku := tasot.size() * n
	var kehia := 14
	for j in kehia:
		var t := 1.0 - float(j) / (kehia - 1)
		for i in n:
			var a := TAU * i / n
			var lev := r * 0.84 * t * (1.0 + 0.03 * sin(a * 3.0 + k)) * (0.975 - 0.02 * sin(a * 23.0))
			var c := Color(0.3, 0.22, 0.15) if j == 0 else (Color(0.8, 0.67, 0.45) if j % 2 == 1 else Color(0.66, 0.5, 0.31))
			if t < 0.55:
				c = c.lerp(Color(0.62, 0.4, 0.24), 0.45)
			st.set_color(c)
			st.add_vertex(Vector3(cos(a) * lev, 0.4165 + 0.02 * cos(a) * t, sin(a) * lev))
	for j in kehia - 1:
		for i in n:
			var a := alku + j * n + i
			var b := alku + j * n + (i + 1) % n
			for q: int in [a, b, a + n, b, b + n, a + n]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	isa.add_child(mi)


## Kivi: sammaloitunut luonnonkivi ja pienempi kylkeen.
static func kivi(isa: Node3D, r: float, k: int) -> void:
	for q: Array in [[Vector3(0, r * 0.3, 0), Vector3(1.0, 0.78, 0.92), r, k], [Vector3(r * 0.95, r * 0.08, r * 0.35), Vector3(1.0, 0.7, 0.9), r * 0.42, k + 1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = B.kivi_mesh(q[3], q[2])
		mi.position = q[0]
		mi.scale = q[1]
		mi.rotation.y = k * 1.3
		mi.material_override = B.shader_mat("res://shaders/kallio.gdshader", {"savy": Color(0.62, 0.6, 0.57), "sammal": 0.35})
		isa.add_child(mi)


## Tervavene laiturin vieressä: yhdeksän metriä pitkä, kapea ja limisaumainen, korkea keula ja perä, tuhdot, airot ja
## tervatynnyrit lastina. p = vesilinjan keskikohta, pituus z:n suunnassa.
static func tervavene(isa: Node3D, p: Vector3) -> Node3D:
	var vene := Node3D.new()
	vene.name = "Tervavene"
	vene.position = p
	isa.add_child(vene)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 40
	var laudat := 6
	# Kylki kohdassa t (-1 perä .. 1 keula) ja korkeudella u (0 köli .. 1 laita).
	var kylki := func(t: float, u: float) -> Vector3:
		var lev := 0.66 * pow(maxf(1.0 - pow(absf(t), 2.4), 0.0), 0.75)
		var laita := 0.36 + 0.62 * pow(absf(t), 4.0)
		var koli := -0.17 + 0.5 * pow(absf(t), 9.0)
		return Vector3(lev * pow(sin(u * PI / 2.0), 0.72), lerpf(koli, laita, pow(u, 1.35)), -4.6 * t - 0.22 * signf(t) * pow(absf(t), 6.0) * u)
	for sg: float in [-1.0, 1.0]:
		for kuori in 2:
			for l in laudat:
				for i in n:
					var t0 := lerpf(-1.0, 1.0, float(i) / n)
					var t1 := lerpf(-1.0, 1.0, float(i + 1) / n)
					var u0 := float(l) / laudat
					var u1 := float(l + 1) / laudat
					var ulos := 0.014 if kuori == 0 else -0.012  # laudan alareuna lepää edellisen päällä
					var q: Array[Vector3] = [kylki.call(t0, u0), kylki.call(t1, u0), kylki.call(t1, u1), kylki.call(t0, u1)]
					q[0].x += ulos * minf(q[0].x * 8.0, 1.0)
					q[1].x += ulos * minf(q[1].x * 8.0, 1.0)
					if kuori == 1:
						q[2].x -= 0.012 * minf(q[2].x * 8.0, 1.0)
						q[3].x -= 0.012 * minf(q[3].x * 8.0, 1.0)
					for k in 4:
						q[k].x = maxf(q[k].x, 0.0) * sg
					var nrm := (q[1] - q[0]).cross(q[3] - q[0]).normalized()
					if nrm.x * sg * (1.0 if kuori == 0 else -1.0) < 0.0:
						nrm = -nrm
					var c := (Color(0.13, 0.085, 0.055) if kuori == 0 else Color(0.27, 0.185, 0.11)).lightened(0.035 * float((l * 7 + 3) % 4))
					for k: int in [0, 1, 2, 0, 2, 3]:
						st.set_normal(nrm)
						st.set_color(c)
						st.add_vertex(q[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := B.vcol_srgb_mat().duplicate() as StandardMaterial3D
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.6
	mi.material_override = mat
	vene.add_child(mi)
	var puu := func(vari: Color, akseli: Vector3) -> ShaderMaterial: return B.shader_mat("res://shaders/lauta.gdshader", {"vari": vari, "akseli": akseli, "karheus": 0.7})
	var m := Muoto.new()
	var terva: Material = puu.call(Color(0.2, 0.13, 0.08), Vector3(0, 0, 1))
	var tuhto: Material = puu.call(Color(0.46, 0.35, 0.22), Vector3.RIGHT)
	var airo: Material = puu.call(Color(0.56, 0.46, 0.32), Vector3(0, 0, 1))
	for sg: float in [-1.0, 1.0]:
		var laita := []
		for i in 21:
			var q: Vector3 = kylki.call(lerpf(-0.985, 0.985, i / 20.0), 1.0)
			laita.append(Vector3(q.x * sg, q.y, q.z))
		m.putki(laita, 0.021, terva, 8, 2)
		m.putki([Vector3(0, -0.12, sg * -4.35), Vector3(0, 0.3, sg * -4.68), Vector3(0, 0.72, sg * -4.8), Vector3(0, 1.08, sg * -4.86)], 0.038, terva, 8, 4)  # vannas
	for k in 6:  # tuhdot
		var t := -0.72 + k * 0.26
		var q: Vector3 = kylki.call(t, 0.78)
		m.tf = Transform3D(Basis.IDENTITY, Vector3(0, q.y, q.z))
		m.loft([Muoto.soikio(Vector3(-q.x, 0, 0), Vector3(0, 0, 0.11), Vector3(0, 0.017, 0), 12, 5.0), Muoto.soikio(Vector3(q.x, 0, 0), Vector3(0, 0, 0.11), Vector3(0, 0.017, 0), 12, 5.0)], tuhto)
		m.tf = Transform3D.IDENTITY
	for sg: float in [-1.0, 1.0]:  # airot tuhtojen päällä
		m.putki([Vector3(sg * 0.24, 0.26, 2.0), Vector3(sg * 0.2, 0.27, -1.2)], 0.021, airo, 8, 1)
		m.loft([Muoto.soikio(Vector3(sg * 0.2, 0.27, -1.2), Vector3(0.02, 0, 0), Vector3(0, 0.014, 0), 10), Muoto.soikio(Vector3(sg * 0.195, 0.272, -1.5), Vector3(0.062, 0, 0), Vector3(0, 0.009, 0), 10),
			Muoto.soikio(Vector3(sg * 0.185, 0.276, -2.05), Vector3(0.068, 0, 0), Vector3(0, 0.007, 0), 10)], airo)
	# Tervatynnyrit pohjalla vanteineen.
	var tynnyri: Material = puu.call(Color(0.24, 0.16, 0.1), Vector3.RIGHT)
	var vanne: Material = puu.call(Color(0.42, 0.33, 0.2), Vector3.UP)
	for k in 4:
		var z := -2.55 + k * 1.2 + (0.6 if k > 1 else 0.0)
		m.sorvi(Vector3(-0.36, 0.13, z), Vector3.RIGHT, [Vector2(0, 0.02), Vector2(0.2, 0.02), Vector2(0.21, 0.0), Vector2(0.225, 0.04), Vector2(0.255, 0.2), Vector2(0.265, 0.36), Vector2(0.255, 0.52), Vector2(0.225, 0.68), Vector2(0.21, 0.72), Vector2(0.2, 0.7), Vector2(0, 0.7)], tynnyri, 20)
		for x: float in [0.05, 0.15, 0.57, 0.67]:
			var r: float = 0.232 if x < 0.1 or x > 0.6 else 0.25
			m.sorvi(Vector3(-0.36 + x - 0.012, 0.13, z), Vector3.RIGHT, [Vector2(r - 0.02, 0), Vector2(r + 0.006, 0.0), Vector2(r + 0.006, 0.024), Vector2(r - 0.02, 0.024)], vanne, 20)
	m.solmu(vene, "Varusteet")
	return vene
