extends Node3D
## Matkojen maisema välianimaatioihin (cutscene.gd: mopo, taksi, bussi, oma auto ja juna): mutkitteleva tie tai rata metsän,
## peltojen ja järven välissä. Puut ovat pelin omia (forest.gd load_list), vesi ja maa pelin varjostimilla. Kuvaus: docs/kehitys.md
## (Matkojen välianimaatiot).
##
## Käyttö: `var m := Matkamaisema.luo(_props, paikka, {...})`. Matka kulkee suuntaan -Z; `m.tf(s, kaista)` = ajoneuvon kehys, kun
## matkaa on kuljettu s metriä (-Z eteen, kaista = sivusiirtymä oikealle). Kaikki paikat annetaan (sivu, z): sivu = matka keskiviivasta.
##
## Valinnat v: laji ("tie" | "rata"), jarvi (-1 vasemmalla, 1 oikealla, 0 ei järveä), pellot ([[sivun etumerkki, z0, z1]]),
## pituus (m eteenpäin), ilta (katuvalot palavat), valot (katuvalot), piiput (Kajaanin paperitehdas pienenä taivaanrannassa),
## kaupunki (kerrostaloja ja vesitorni edessä: taksimatka illalla), kyltti ([teksti, z]),
## lato (z tai null), siemen, aukot ([[sivun etumerkki, z0, z1]]: ei puita 30 metriin, kameran paikka tai reitti),
## ohiajo ([s, sivu]: ohiajokameran paikka, jonka edestä pientare raivataan), sora (soratie: ei maalauksia eikä reunapaaluja).

const B := preload("res://scripts/build.gd")
const Forest := preload("res://scripts/forest.gd")

const TAKA := 110.0  # maisemaa lähtöpisteen takana
const VESI_Y := -2.3
const NURMI := [Color(0.31, 0.44, 0.17), Color(0.4, 0.51, 0.21), 0.0]
const METSANPOHJA := [Color(0.24, 0.29, 0.13), Color(0.34, 0.34, 0.18), 0.0]
const PELTO := [Color(0.62, 0.55, 0.24), Color(0.8, 0.7, 0.36), 0.0]
const SORA := [Color(0.4, 0.37, 0.32), Color(0.58, 0.54, 0.47), 1.0]
const HIEKKA := [Color(0.62, 0.55, 0.42), Color(0.74, 0.67, 0.53), 0.6]
const SEPELI := [Color(0.3, 0.28, 0.27), Color(0.48, 0.45, 0.43), 1.0]
## Poikkileikkauksen pisteet keskiviivasta sivulle (m): tiheässä tien vieressä, harvassa kaukana.
const SIVUT := [0.0, 2.0, 3.3, 4.0, 4.7, 5.6, 6.5, 7.4, 8.6, 10.5, 13.0, 16.0, 20.0, 25.0, 31.0, 40.0, 54.0, 74.0, 100.0, 135.0, 180.0]

var v := {}
var rata := false
var jarvi := 0.0
var pituus := 330.0
var mutka := 9.0   # keskiviivan heilahdus (m) ja jakso (m / radiaani)
var jakso := 72.0
var maki := 1.3
var _rng := RandomNumberGenerator.new()
var _kohina := FastNoiseLite.new()


static func luo(isa: Node3D, paikka: Vector3, valinnat: Dictionary) -> Node3D:
	var m: Node3D = load("res://scripts/matkamaisema.gd").new()
	m.v = valinnat
	m.position = paikka
	isa.add_child(m)
	m._rakenna()
	return m


func _rakenna() -> void:
	rata = v.get("laji", "tie") == "rata"
	jarvi = float(v.get("jarvi", 0.0))
	pituus = float(v.get("pituus", pituus))
	if rata:  # radalla loivat mutkat ja tasaista
		mutka = 16.0
		jakso = 105.0
		maki = 0.0
	_rng.seed = int(v.get("siemen", 7))
	_kohina.seed = _rng.seed
	_kohina.frequency = 0.018
	_maa()
	if rata:
		_rata_pinta()
	else:
		_tie_pinta()
	_vesi()
	_metsa()
	_piennar()
	_linja()
	_vaarat()
	if v.get("lato") != null:
		_lato(float(v.lato))
	if v.get("kyltti") != null:
		_kyltti(v.kyltti[0], float(v.kyltti[1]))
	if v.get("valot", false):
		_katuvalot(v.get("ilta", false))
	if v.get("piiput", false):
		_piiput()
	if v.get("kaupunki", false):
		_kaupunki(v.get("ilta", false))


# --- Linja ja korkeus -------------------------------------------------------------------------------------------------

## Keskiviiva kohdassa z (solmun kehys).
func kaari(z: float) -> Vector3:
	return Vector3(mutka * sin(z / jakso), maki * sin(z / 58.0 + 0.7), z)


func _oikea(z: float) -> Vector3:
	var d := kaari(z - 1.0) - kaari(z + 1.0)
	return d.cross(Vector3.UP).normalized()


## Ajoneuvon kehys (solmun kehys): s metriä kuljettu, kaista m oikealle. -Z = kulkusuunta, kallistuu mäen mukaan.
func tf(s: float, kaista := 0.0) -> Transform3D:
	var z := -s
	var d := (kaari(z - 1.5) - kaari(z + 1.5)).normalized()
	var b := Basis.looking_at(d, Vector3.UP)
	return Transform3D(b, kaari(z) + b.x * kaista)


## Piste maan pinnalla: sivu m keskiviivasta oikealle, z eteenpäin negatiivinen.
func maassa(sivu: float, z: float, ylos := 0.0) -> Vector3:
	var p := kaari(z) + _oikea(z) * sivu
	p.y = korkeus(sivu, z) + ylos
	return p


func _pellolla(sivu: float, z: float) -> bool:
	if absf(sivu) < 11.0:
		return false
	for p: Array in v.get("pellot", []):
		if signf(sivu) == float(p[0]) and z > float(p[1]) and z < float(p[2]) and absf(sivu) < 95.0:
			return true
	return false


func korkeus(sivu: float, z: float) -> float:
	var y0 := kaari(z).y
	var a := absf(sivu)
	var y := -0.06
	if rata:  # sepelipenger ja ojat
		y = lerpf(0.0, -1.1, smoothstep(2.0, 5.0, a))
		y = lerpf(y, -0.55, smoothstep(6.5, 10.0, a))
	else:
		y = lerpf(y, -0.75, smoothstep(4.7, 6.5, a))  # oja
		y = lerpf(y, 0.05, smoothstep(7.4, 10.5, a))
	var maasto := _kohina.get_noise_2d(sivu * 0.9 + 300.0, z) * 5.0 + _kohina.get_noise_2d(sivu * 3.0, z * 3.0 + 90.0) * 0.8
	if _pellolla(sivu, z):
		maasto *= 0.12
	y += maasto * smoothstep(9.0, 45.0, a)
	if jarvi != 0.0 and signf(sivu) == jarvi:  # ranta viettää järveen
		var ranta := 21.0 + _kohina.get_noise_2d(z * 1.6, 700.0) * 9.0
		y = lerpf(y, VESI_Y - 1.6 - y0, smoothstep(ranta - 8.0, ranta + 7.0, a))
	# Mäen korkeus häviää kaukana sivulla, ettei horisontti aaltoile.
	return y + y0 * (1.0 - smoothstep(40.0, 120.0, a))


func _maalaji(sivu: float, z: float, y: float) -> Array:
	var a := absf(sivu)
	if rata and a < 4.4:
		return SEPELI
	if not rata and a < 5.0:
		return SORA
	if jarvi != 0.0 and signf(sivu) == jarvi and y < VESI_Y + 0.75:
		return HIEKKA
	if _pellolla(sivu, z):
		return PELTO
	return NURMI if a < 12.0 or (jarvi != 0.0 and signf(sivu) == jarvi) else METSANPOHJA


func _maa() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var sivut: Array = []
	for i in range(SIVUT.size() - 1, 0, -1):
		sivut.append(-float(SIVUT[i]))
	sivut.append_array(SIVUT)
	var askel := 4.0
	var rivit := int((pituus + TAKA + 160.0) / askel) + 1
	for j in rivit:
		var z := TAKA - j * askel
		for s: float in sivut:
			var p := maassa(s, z)
			var m := _maalaji(s, z, p.y)
			var ca: Color = (m[0] as Color).srgb_to_linear()
			var cb: Color = (m[1] as Color).srgb_to_linear()
			st.set_color(ca)
			st.set_custom(0, Color(cb.r, cb.g, cb.b, m[2]))
			st.add_vertex(p)
	var w := sivut.size()
	for j in rivit - 1:
		for i in w - 1:
			var a := j * w + i
			for k: int in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.shader_mat("res://shaders/ground_blend.gdshader")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Nauha keskiviivan suuntaan sivujen s0–s1 välissä, y tienpinnasta ylös. jaksot: [viivan pituus, väli] tai tyhjä = yhtenäinen.
func _nauha(s0: float, s1: float, y: float, mat: Material, jaksot := []) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := TAKA - 2.0
	var loppu := -(pituus + 150.0)
	while z > loppu:
		var pit: float = jaksot[0] if not jaksot.is_empty() else 4.0
		var osia := maxi(1, int(pit / 2.0)) if not jaksot.is_empty() else 1
		for o in osia:
			var za := z - pit * o / osia
			var zb := z - pit * (o + 1) / osia
			var pa := kaari(za) + Vector3.UP * y
			var pb := kaari(zb) + Vector3.UP * y
			var ra := _oikea(za)
			var rb := _oikea(zb)
			for q: Vector3 in [pa + ra * s0, pb + rb * s0, pa + ra * s1, pa + ra * s1, pb + rb * s0, pb + rb * s1]:
				st.set_normal(Vector3.UP)
				st.add_vertex(q)
		z -= pit + (float(jaksot[1]) if not jaksot.is_empty() else 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _tie_pinta() -> void:
	if v.get("sora", false):
		_sora_pinta()
		return
	var asfaltti := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.17, 0.17, 0.18), "color_b": Color(0.27, 0.265, 0.26),
		"scale": 0.09, "fine_scale": 1.6, "bump": 0.12, "roughness_v": 0.86})
	_nauha(-3.6, 3.6, 0.0, asfaltti)
	# Ajourat: renkaiden kiillottamat hieman vaaleammat kaistat.
	var ura := StandardMaterial3D.new()
	ura.albedo_color = Color(0.36, 0.35, 0.34, 0.16)
	ura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ura.roughness = 0.6
	for s: float in [-2.45, -1.0, 1.0, 2.45]:
		_nauha(s - 0.24, s + 0.24, 0.006, ura)
	var valkea := B.mat(Color(0.86, 0.86, 0.82))
	for s: float in [-3.3, 3.3]:
		_nauha(s - 0.05, s + 0.05, 0.012, valkea)
	_nauha(-0.05, 0.05, 0.012, valkea, [3.0, 9.0])


## Soratie: vaalea sora, kaksi kovaksi ajettua ajouraa ja irtosoran harjanteet niiden välissä ja reunoilla.
func _sora_pinta() -> void:
	_nauha(-3.4, 3.4, 0.0, B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.45, 0.4, 0.33), "color_b": Color(0.62, 0.57, 0.48),
		"scale": 0.12, "fine_scale": 2.2, "bump": 0.3}))
	var ura := B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.42, 0.375, 0.315), "color_b": Color(0.56, 0.51, 0.43), "scale": 0.2, "fine_scale": 0.9, "bump": 0.1})
	for s: float in [-2.4, -1.0, 1.0, 2.4]:
		_nauha(s - 0.24, s + 0.24, 0.006, ura)
	var kivet: Array[Transform3D] = []
	for i in int((pituus + TAKA) * 14.0):
		var kohta: float = [-3.2, -1.7, 0.0, 1.7, 3.2][_rng.randi() % 5]
		var z := TAKA - _rng.randf() * (pituus + TAKA)
		var p := kaari(z) + _oikea(z) * (kohta + _rng.randfn(0.0, 0.16)) + Vector3.UP * 0.008
		kivet.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(1.0, 0.6, 0.8) * _rng.randf_range(0.012, 0.035)), p))
	_monta(B.sphere(1.0, 6), kivet, B.mat(Color(0.56, 0.53, 0.48)))


func _rata_pinta() -> void:
	for s: float in [-0.76, 0.76]:
		_kisko(s)
	var mm := MultiMesh.new()  # ratapölkyt
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = B.boxm(Vector3(2.6, 0.16, 0.24))
	var n := int((pituus + TAKA + 140.0) / 0.65)
	mm.instance_count = n
	for i in n:
		var t := tf(-TAKA + 2.0 + i * 0.65)
		t.origin.y += 0.02
		t.basis = t.basis.rotated(Vector3.UP, _rng.randf_range(-0.02, 0.02))
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = B.mat(Color(0.27, 0.21, 0.17))
	add_child(mi)


## Kisko: ruosteinen kylki ja ajosta kiiltävä selkä.
func _kisko(s: float) -> void:
	var kylki := B.mat(Color(0.35, 0.22, 0.15))
	var selka := StandardMaterial3D.new()
	selka.albedo_color = Color(0.72, 0.73, 0.75)
	selka.metallic = 0.85
	selka.roughness = 0.28
	_nauha(s - 0.035, s + 0.035, 0.27, selka)
	for sx: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var z := TAKA - 2.0
		while z > -(pituus + 150.0):
			var a := kaari(z) + _oikea(z) * (s + sx * 0.035)
			var b := kaari(z - 4.0) + _oikea(z - 4.0) * (s + sx * 0.035)
			var q := [a + Vector3.UP * 0.1, b + Vector3.UP * 0.1, a + Vector3.UP * 0.27, a + Vector3.UP * 0.27, b + Vector3.UP * 0.1, b + Vector3.UP * 0.27]
			if sx < 0.0:
				q.reverse()
			for p: Vector3 in q:
				st.set_normal(_oikea(z) * sx)
				st.add_vertex(p)
			z -= 4.0
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = kylki
		add_child(mi)


# --- Vesi, metsä ja kasvit ---------------------------------------------------------------------------------------------

func _vesi() -> void:
	if jarvi == 0.0:
		return
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, pituus + 700.0)
	mi.mesh = pm
	mi.position = Vector3(jarvi * 465.0, VESI_Y, -pituus / 2.0)
	mi.material_override = B.shader_mat("res://shaders/water.gdshader")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _puu(sivu: float, z: float, h: float, sp: int) -> Dictionary:
	return {"pos": maassa(sivu, z, -0.1), "h": h, "sp": sp}


func _metsa() -> void:
	var puut: Array = []
	for i in int((pituus + TAKA + 120.0) * 2.1):
		var sx := -1.0 if i % 2 == 0 else 1.0
		var z := TAKA - _rng.randf() * (pituus + TAKA + 130.0)
		var a := 11.0 + pow(_rng.randf(), 1.7) * 85.0
		if jarvi != 0.0 and sx == jarvi:
			if _rng.randf() > 0.2:
				continue
			a = _rng.randf_range(10.5, 15.5)  # rannalla harva koivurivi, järvi näkyy
		if _pellolla(sx * (a + 3.0), z) or _pellolla(sx * a, z):
			continue
		if korkeus(sx * a, z) < VESI_Y + 0.5 and jarvi != 0.0:
			continue
		if a < 30.0 and _aukossa(sx, z):
			continue
		var r := _rng.randf()
		var reuna := a < 16.0
		var sp: int = Forest.PINE if r < 0.38 else (Forest.SPRUCE if r < 0.72 else (Forest.BIRCH if r < 0.93 else Forest.ASPEN))
		if jarvi != 0.0 and sx == jarvi:
			sp = Forest.BIRCH if r < 0.7 else Forest.PINE
		elif reuna and r < 0.3:
			sp = Forest.BIRCH
		puut.append(_puu(sx * a, z, _rng.randf_range(7.0, 13.0) if reuna else _rng.randf_range(11.0, 20.0), sp))
		if reuna and _rng.randf() < 0.45:  # pajukko metsän reunassa
			puut.append(_puu(sx * (a - _rng.randf_range(0.5, 1.5)), z + _rng.randf_range(-2.0, 2.0), _rng.randf_range(1.0, 2.4), Forest.BUSH))
	if jarvi != 0.0:
		for sa: Array in [[74.0, -60.0, 9.0], [118.0, -170.0, 16.0], [95.0, -275.0, 11.0]]:
			puut.append_array(_saari(jarvi * float(sa[0]), float(sa[1]), float(sa[2])))
	var f := Forest.new()
	f.name = "Metsa"
	f.lahi_kerroin = 1.8
	add_child(f)
	f.load_list(puut, _rng.seed)


func _aukossa(sx: float, z: float) -> bool:
	for p: Array in v.get("aukot", []):
		if sx == float(p[0]) and z > float(p[1]) and z < float(p[2]):
			return true
	return false


## Kalliosaari järvellä: matala kumpare, kiviä vesirajassa ja mäntyjä. Palauttaa puut.
func _saari(x: float, z: float, r: float) -> Array:
	var kumpu := B.mesh(self, B.sphere(1.0, 20), Vector3(x, VESI_Y - 0.4, z), Color.WHITE)
	kumpu.scale = Vector3(r, 2.0, r * 0.7)
	kumpu.material_override = B.shader_mat("res://shaders/ground.gdshader", {"color_a": Color(0.27, 0.3, 0.17), "color_b": Color(0.47, 0.45, 0.4),
		"scale": 0.12, "fine_scale": 0.9})
	for k in 9:
		var a := TAU * k / 9.0 + _rng.randf()
		var kivi := B.mesh(self, B.sphere(1.0, 8), Vector3(x + cos(a) * r * 0.98, VESI_Y + 0.05, z + sin(a) * r * 0.7), Color(0.45, 0.44, 0.42))
		kivi.scale = Vector3(_rng.randf_range(0.5, 1.4), _rng.randf_range(0.3, 0.7), _rng.randf_range(0.5, 1.2))
	var out: Array = []
	for k in int(r * 1.3):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * 0.75
		var y := VESI_Y - 0.4 + 2.0 * sqrt(1.0 - d * d) - 0.1
		out.append({"pos": Vector3(x + cos(a) * r * d, y, z + sin(a) * r * 0.7 * d), "h": _rng.randf_range(6.0, 13.0),
			"sp": Forest.PINE if _rng.randf() < 0.75 else Forest.BIRCH})
	return out


## Pientareen heinä, kukat ja tien reunapaalut. Heinä vain lähellä tietä: kauempana maan pinta riittää.
func _piennar() -> void:
	var sisa := 4.6 if rata else 4.8
	var tupas := _tupas_mesh()
	var heina: Array[Transform3D] = []
	for i in int((pituus + TAKA) * 11.0):
		var sx := -1.0 if _rng.randf() < 0.5 else 1.0
		var z := TAKA - _rng.randf() * (pituus + TAKA + 20.0)
		var a := sisa + pow(_rng.randf(), 1.4) * 7.5
		var h := _rng.randf_range(0.35, 0.8) * (0.55 + 0.45 * smoothstep(sisa, sisa + 1.5, a))
		var p := maassa(sx * a, z, -0.03)
		if p.y < VESI_Y + 0.3:
			continue
		var nako := _nakolinjalla(sx * a, z)
		if nako > 0.75:
			continue
		h *= 1.0 - nako
		heina.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(0.8, h, 0.8)), p))
	_monta(tupas, heina, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.14, 0.25, 0.08), "karki": Color(0.55, 0.62, 0.27)}))
	# Kukat laikkuina: lupiini, horsma, koiranputki ja päivänkakkara.
	for laji: String in ["lupiini", "horsma", "koiranputki", "kakkara"]:
		var kohdat: Array[Transform3D] = []
		for l in int(pituus / 14.0):
			var sx := -1.0 if _rng.randf() < 0.5 else 1.0
			var z0 := TAKA * 0.5 - _rng.randf() * (pituus + TAKA * 0.5)
			var a0 := _rng.randf_range(sisa + 0.8, sisa + 4.5)
			for k in _rng.randi_range(9, 22):
				var a := maxf(sisa + 0.2, a0 + _rng.randfn(0.0, 0.7))
				var z := z0 + _rng.randfn(0.0, 2.2)
				var p := maassa(sx * a, z, -0.02)
				if p.y < VESI_Y + 0.4 or _nakolinjalla(sx * a, z) > 0.0:
					continue
				var koko := _rng.randf_range(0.75, 1.2)
				kohdat.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).rotated(Vector3.RIGHT, _rng.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * koko), p))
		_monta(_kukka_mesh(laji), kohdat, B.vcol_srgb_mat())
	if rata or v.get("sora", false):
		return
	# Reunapaalut: valkoinen paalu, musta yläosa ja heijastin.
	for i in int((pituus + TAKA) / 40.0):
		for sx: float in [-1.0, 1.0]:
			var z := TAKA - 20.0 - i * 40.0
			if _nakolinjalla(sx * 4.75, z) > 0.0:
				continue
			var n := Node3D.new()
			n.position = maassa(sx * 4.75, z)
			n.basis = tf(-z).basis
			add_child(n)
			B.mesh(n, B.boxm(Vector3(0.1, 0.85, 0.04)), Vector3(0, 0.42, 0), Color(0.9, 0.9, 0.88))
			B.mesh(n, B.boxm(Vector3(0.104, 0.2, 0.044)), Vector3(0, 0.72, 0), Color(0.08, 0.08, 0.08))
			B.mesh(n, B.boxm(Vector3(0.05, 0.1, 0.05)), Vector3(0, 0.72, 0), Color(0.95, 0.6, 0.15) if sx > 0.0 else Color(0.95, 0.95, 0.9))


## Ohiajokameran (valinta "ohiajo": [s, sivu]) näkölinja pientareella: 0 = ei tiellä, 1 = aivan linssin edessä. Siinä ei kasva
## kukkia eikä seiso reunapaaluja, ja heinä on matalaa.
func _nakolinjalla(sivu: float, z: float) -> float:
	var k: Array = v.get("ohiajo", [])
	if k.is_empty() or signf(sivu) != signf(k[1]):
		return 0.0
	var eteen: float = z + k[0]  # m kamerasta tulosuuntaan
	if eteen < -1.5 or eteen > 34.0 or absf(sivu) > absf(k[1]) + 0.5 + eteen * 0.04:
		return 0.0
	return clampf(1.0 - eteen / 9.0, 0.35, 1.0)


func _monta(mesh: Mesh, kohdat: Array[Transform3D], mat: Material) -> void:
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
	add_child(mi)


func _tupas_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a := TAU * k / 6.0 + _rng.randf() * 0.5
		var u := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-u.z, 0, u.x) * 0.022
		var juuri := u * _rng.randf_range(0.03, 0.16)
		var yla := juuri + u * _rng.randf_range(0.06, 0.24) + Vector3.UP * _rng.randf_range(0.65, 1.05)
		var vali := juuri.lerp(yla, 0.55) - u * 0.03
		for t: Array in [[juuri - s, 0.0], [juuri + s, 0.0], [vali + s * 0.8, 0.55], [juuri - s, 0.0], [vali + s * 0.8, 0.55],
				[vali - s * 0.8, 0.55], [vali - s * 0.8, 0.55], [vali + s * 0.8, 0.55], [yla, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, t[1]))
			st.add_vertex(t[0])
	return st.commit()


## Kukka pistevärein: varsi, lehdet ja kukinto (pieniä kahdeksantahokkaita).
func _kukka_mesh(laji: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vihrea := Color(0.24, 0.42, 0.16)
	var h: float = {"lupiini": 0.75, "horsma": 1.05, "koiranputki": 0.9, "kakkara": 0.45}[laji]
	for k in 2:  # varsi ristikkäisinä nauhoina
		var s := (Vector3.RIGHT if k == 0 else Vector3.BACK) * 0.008
		_kolmio(st, -s, s, Vector3(0, h, 0), vihrea)
	for k in 5:  # lehdet
		var a := TAU * k / 5.0 + _rng.randf()
		var u := Vector3(cos(a), 0, sin(a))
		var y := h * _rng.randf_range(0.12, 0.5)
		_kolmio(st, Vector3(0, y, 0) + Vector3(-u.z, 0, u.x) * 0.03, Vector3(0, y, 0) - Vector3(-u.z, 0, u.x) * 0.03,
			Vector3(0, y + 0.06, 0) + u * 0.17, vihrea.lightened(0.12))
	match laji:
		"lupiini", "horsma":
			var tyvi := Color(0.36, 0.22, 0.62) if laji == "lupiini" else Color(0.78, 0.22, 0.5)
			var latva := Color(0.62, 0.5, 0.85) if laji == "lupiini" else Color(0.55, 0.16, 0.32)
			for k in 9:
				var f := k / 8.0
				var y := lerpf(h * 0.5, h * 1.08, f)
				var r := lerpf(0.055, 0.014, f)
				for q in 3:
					var a := TAU * q / 3.0 + k * 1.1
					_nuppu(st, Vector3(cos(a) * r * 0.8, y, sin(a) * r * 0.8), r * 0.75, tyvi.lerp(latva, f))
		"koiranputki":
			for k in 9:
				var a := TAU * k / 9.0
				var r := 0.05 + 0.09 * float(k % 3) / 2.0
				_nuppu(st, Vector3(cos(a) * r, h + 0.02 - r * 0.25, sin(a) * r), 0.032, Color(0.93, 0.94, 0.88))
		"kakkara":
			for k in 8:
				var a := TAU * k / 8.0
				var u := Vector3(cos(a), 0, sin(a))
				_kolmio(st, Vector3(0, h, 0) + Vector3(-u.z, 0, u.x) * 0.012, Vector3(0, h, 0) - Vector3(-u.z, 0, u.x) * 0.012,
					Vector3(0, h + 0.004, 0) + u * 0.05, Color(0.96, 0.96, 0.93))
			_nuppu(st, Vector3(0, h + 0.006, 0), 0.016, Color(0.95, 0.75, 0.12))
	return st.commit()


func _kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	for q: Vector3 in [a, b, c, a, c, b]:
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.add_vertex(q)


func _nuppu(st: SurfaceTool, p: Vector3, r: float, col: Color) -> void:
	for sy: float in [1.0, -1.0]:
		for k in 4:
			var a := Vector3(cos(TAU * k / 4.0), 0, sin(TAU * k / 4.0)) * r
			var b := Vector3(cos(TAU * (k + 1) / 4.0), 0, sin(TAU * (k + 1) / 4.0)) * r
			var q := [p + a, p + Vector3.UP * r * sy, p + b] if sy > 0.0 else [p + a, p + b, p + Vector3.UP * r * sy]
			for x: Vector3 in q:
				st.set_normal((x - p).normalized().lerp(Vector3.UP, 0.4))
				st.set_color(col.darkened(0.18) if sy < 0.0 else col)
				st.add_vertex(x)


# --- Rakenteet -------------------------------------------------------------------------------------------------------

## Sähkö- tai puhelinlinja: pylväät, orret, eristimet ja riippuvat johdot (järven vastakkaisella puolella).
func _linja() -> void:
	var sx := -jarvi if jarvi != 0.0 else -1.0
	var a := 9.6
	var vali := 42.0
	var edell: Array = []
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	for i in int((pituus + TAKA + 80.0) / vali):
		var z := TAKA - i * vali
		var p := maassa(sx * a, z)
		var t := tf(-z)
		var n := Node3D.new()
		n.transform = Transform3D(t.basis, p)
		add_child(n)
		B.mesh(n, B.cyl(0.09, 0.14, 8.6, 8), Vector3(0, 4.2, 0), Color(0.33, 0.26, 0.19))
		B.mesh(n, B.boxm(Vector3(1.7, 0.1, 0.1)), Vector3(0, 7.9, 0), Color(0.3, 0.24, 0.18))
		var nyt: Array = []
		for x: float in [-0.75, 0.0, 0.75]:
			var y := 8.05 if x != 0.0 else 8.6
			B.mesh(n, B.cyl(0.035, 0.05, 0.16, 6), Vector3(x, y, 0), Color(0.86, 0.88, 0.86))
			nyt.append(n.transform * Vector3(x, y + 0.08, 0))
		if not edell.is_empty():
			for k in 3:
				for o in 10:
					for e: int in [0, 1]:
						var u := (o + e) / 10.0
						st.add_vertex((edell[k] as Vector3).lerp(nyt[k], u) + Vector3.DOWN * sin(u * PI) * 0.75)
		edell = nyt
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = B.unshaded(Color(0.1, 0.1, 0.11))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Vaarat taivaanrannassa: metsäinen harjanne kahdessa kerroksessa (usva sinertää kauemman).
func _vaarat() -> void:
	for kerros: Array in [[250.0, 15.0, Color(0.13, 0.22, 0.14)], [390.0, 34.0, Color(0.2, 0.29, 0.27)]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r: float = kerros[0]
		var keski := Vector3(0, 0, -pituus * 0.45)
		var n := 150
		for i in n:
			var q: Array = []
			for e: int in [0, 1]:
				var a := TAU * (i + e) / n
				var u := Vector3(cos(a), 0, sin(a) * (1.0 + pituus / 700.0))
				var k := _kohina.get_noise_2d(cos(a) * r * 0.5 + r, sin(a) * r * 0.5) * 0.5 + 0.5
				var piikki := _kohina.get_noise_2d((i + e) * 37.0, r) * 1.6  # latvojen hampaat
				q.append(keski + u * r + Vector3(0, VESI_Y - 1.0, 0))
				q.append(keski + u * r + Vector3(0, float(kerros[1]) * (0.3 + 0.9 * k) + piikki, 0))
			for x: int in [0, 1, 2, 2, 1, 3]:
				st.set_color((kerros[2] as Color).lightened(0.06 if x % 2 == 1 else 0.0))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[x])
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 1.0
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Harmaa hirsilato pellolla ja heinäseipäät sen edessä.
func _lato(z: float) -> void:
	var sx := 0.0
	for p: Array in v.get("pellot", []):
		if z > float(p[1]) and z < float(p[2]):
			sx = float(p[0])
	if sx == 0.0:
		return
	var n := Node3D.new()
	n.position = maassa(sx * 34.0, z, -0.1)
	n.rotation.y = 0.5
	add_child(n)
	var hirsi := Color(0.42, 0.39, 0.35)
	for k in 9:  # hirsikerrat raoin
		for e: Array in [[Vector3(6.4, 0.24, 0.2), Vector3(0, 0, 2.3)], [Vector3(6.4, 0.24, 0.2), Vector3(0, 0, -2.3)],
				[Vector3(0.2, 0.24, 5.0), Vector3(3.0, 0.13, 0)], [Vector3(0.2, 0.24, 5.0), Vector3(-3.0, 0.13, 0)]]:
			B.mesh(n, B.boxm(e[0]), (e[1] as Vector3) + Vector3(0, 0.3 + k * 0.29, 0), hirsi.darkened(_rng.randf_range(0.0, 0.2)))
	B.mesh(n, B.boxm(Vector3(1.5, 2.0, 0.1)), Vector3(0, 1.2, -2.42), Color(0.12, 0.1, 0.09))  # oviaukko
	for s: float in [-1.0, 1.0]:  # pärekatto
		B.mesh(n, B.boxm(Vector3(7.4, 0.12, 3.3)), Vector3(0, 3.4, s * 1.38), Color(0.36, 0.34, 0.31), Vector3(s * 27.0, 0, 0))
		B.mesh(n, B.boxm(Vector3(0.14, 1.1, 2.6)), Vector3(s * 3.0, 3.05, 0), hirsi)
	for i in 14:  # heinäseipäät: seiväs ja harteille roikkuva heinä
		var p := maassa(sx * (17.0 + (i % 2) * 7.0), z + 26.0 - i * 5.5)
		B.mesh(self, B.cyl(0.03, 0.03, 2.3, 5), p + Vector3(0, 1.1, 0), Color(0.45, 0.38, 0.28))
		for k: Array in [[0.34, 0.62, 1.3, 0.75], [0.12, 0.42, 0.7, 1.6]]:
			var h := B.mesh(self, B.cyl(k[0], k[1], k[2], 9), p + Vector3(0, k[3], 0), Color(0.62, 0.58, 0.3).darkened(_rng.randf_range(0.0, 0.15)))
			h.rotation = Vector3(_rng.randf_range(-0.08, 0.08), _rng.randf() * TAU, _rng.randf_range(-0.08, 0.08))


func _kyltti(teksti: String, z: float) -> void:
	var n := Node3D.new()
	n.position = maassa(6.2, z)
	n.basis = tf(-z).basis * Basis(Vector3.UP, deg_to_rad(-8.0))  # hieman tielle päin
	add_child(n)
	var levy := B.sign_plate(n, teksti, Color(0.04, 0.25, 0.6), Color.WHITE, 0.36, 72, Color(0.95, 0.95, 0.95), "virallinen")
	levy.position = Vector3(0, 3.0, 0.06)
	for sx: float in [-0.7, 0.7]:
		B.mesh(n, B.cyl(0.04, 0.04, 3.6, 8), Vector3(sx, 1.7, 0), Color(0.62, 0.63, 0.65))


## Katuvalot tien oikealla puolella. Illalla lampuissa hehku ja maassa valokeila; oikea valo vain joka toisella (halpa).
func _katuvalot(palaa: bool) -> void:
	for i in int(pituus / 30.0):
		var z := 20.0 - i * 30.0
		if _nakolinjalla(5.6, z) > 0.0:
			continue
		var n := Node3D.new()
		n.position = maassa(5.6, z)
		n.basis = tf(-z).basis
		add_child(n)
		B.mesh(n, B.cyl(0.06, 0.1, 8.0, 8), Vector3(0, 4.0, 0), Color(0.55, 0.56, 0.58))
		B.tube(n, Vector3(0, 7.9, 0), Vector3(-1.7, 8.3, 0), 0.045, Color(0.55, 0.56, 0.58))
		B.mesh(n, B.boxm(Vector3(0.7, 0.12, 0.26)), Vector3(-1.95, 8.32, 0), Color(0.5, 0.51, 0.53))
		var lasi := B.mesh(n, B.boxm(Vector3(0.56, 0.05, 0.2)), Vector3(-1.95, 8.24, 0), Color(0.9, 0.88, 0.8))
		if palaa:
			lasi.material_override = B.unshaded(Color(1.0, 0.8, 0.45))
			if i % 2 == 0:
				var l := SpotLight3D.new()
				l.position = Vector3(-1.95, 8.1, 0)
				l.rotation_degrees.x = -90.0
				l.spot_range = 15.0
				l.spot_angle = 58.0
				l.light_color = Color(1.0, 0.76, 0.42)
				l.light_energy = 5.0
				n.add_child(l)


## Kajaanin paperitehdas taivaanrannassa vaarojen kahden harjanteen välissä: korkea betonipiippu, kaksi matalampaa ja voimalan
## katto puiden yllä, väri lähes usvan sävyinen. Juna ja bussi eivät tule tehtaalle vaan kaupunkiin (matkakohtaus.gd saapuminen).
func _piiput() -> void:
	var z := -(pituus * 0.45 + 325.0 * (1.0 + pituus / 700.0))
	var n := Node3D.new()
	n.name = "Piiput"
	n.position = Vector3(kaari(-pituus).x + (105.0 if rata else 190.0) * jarvi, 0, z)  # järven puolella, missä taivaanranta on auki
	add_child(n)
	# Usva peittäisi näin kaukaisen kokonaan: usva pois materiaalista ja sen väri sekoitetaan sävyyn (seuraa vuorokautta).
	var env := get_world_3d().environment
	var utu := env.fog_light_color.darkened(0.08) if env != null else Color(0.66, 0.72, 0.78)
	var osa := func(mesh: Mesh, p: Vector3, vari: Color, u: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = (vari * (0.35 + 0.65 * utu.get_luminance())).lerp(utu, u)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_fog = true
		mi.material_override = m
		mi.position = p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	for p: Array in [[0.0, 52.0, 1.5], [-20.0, 39.0, 1.15], [-28.0, 36.0, 1.15]]:
		var h: float = p[1]
		osa.call(B.cyl(p[2], float(p[2]) * 1.6, h, 10), Vector3(p[0], h / 2.0, 0), Color(0.66, 0.62, 0.58), 0.4)
		osa.call(B.cyl(float(p[2]) * 1.06, float(p[2]) * 1.08, 1.6, 10), Vector3(p[0], h - 1.2, 0), Color(0.5, 0.24, 0.2), 0.55)
	osa.call(B.boxm(Vector3(16, 26, 8)), Vector3(-11, 13, 1), Color(0.3, 0.32, 0.36), 0.5)
	var s := _savu(Vector3(0, 52.0, 0), 3.0, Color(0.95, 0.95, 0.96, 0.3))
	((s.mesh as QuadMesh).material as StandardMaterial3D).disable_fog = true
	n.add_child(s)


## Kaupungin reuna edessä: kerrostaloja ja vesitorni. Illalla ikkunoissa valot.
func _kaupunki(ilta: bool) -> void:
	var z0 := -(pituus + 70.0)
	var n := Node3D.new()
	n.position = kaari(z0) * Vector3(1, 0, 1)
	add_child(n)
	var ikkuna := B.unshaded(Color(1.0, 0.82, 0.5)) if ilta else B.mat(Color(0.25, 0.3, 0.36))
	for t: Array in [[-46.0, 26.0, 14.0, 20.0, Color(0.62, 0.5, 0.42)], [-22.0, 18.0, 22.0, 16.0, Color(0.72, 0.7, 0.66)],
			[8.0, 30.0, 12.0, 22.0, Color(0.55, 0.42, 0.36)], [36.0, 14.0, 19.0, 12.0, Color(0.8, 0.77, 0.68)], [56.0, 16.0, 15.0, 12.0, Color(0.7, 0.62, 0.5)],
			[-72.0, 15.0, 17.0, 12.0, Color(0.78, 0.74, 0.66)], [-92.0, 16.0, 12.0, 12.0, Color(0.66, 0.6, 0.55)]]:
		var w: float = t[1]
		var h: float = t[2]
		var d: float = t[3]
		B.mesh(n, B.boxm(Vector3(w, h, d)), Vector3(t[0], h / 2.0, 0), t[4])
		B.mesh(n, B.boxm(Vector3(w + 0.6, 0.5, d + 0.6)), Vector3(t[0], h + 0.2, 0), (t[4] as Color).darkened(0.4))
		for ky in int(h / 3.2):
			for kx in int(w / 3.0):
				if ilta and _rng.randf() < 0.45:
					continue
				B.mesh(n, B.boxm(Vector3(1.5, 1.5, 0.1)), Vector3(float(t[0]) - w / 2.0 + 1.5 + kx * 3.0, 2.0 + ky * 3.2, d / 2.0 + 0.05), Color.WHITE).material_override = ikkuna
	B.mesh(n, B.cyl(2.0, 2.6, 26.0, 14), Vector3(84.0, 13.0, -10), Color(0.8, 0.79, 0.75))  # vesitorni
	B.mesh(n, B.cyl(8.0, 3.2, 7.0, 18), Vector3(84.0, 29.0, -10), Color(0.86, 0.85, 0.8))


func _savu(p: Vector3, koko: float, vari: Color) -> CPUParticles3D:
	var s := CPUParticles3D.new()
	s.position = p
	s.amount = 26
	s.lifetime = 9.0
	s.preprocess = 9.0
	s.direction = Vector3(0.5, 1, 0)
	s.spread = 9.0
	s.initial_velocity_min = 2.0
	s.initial_velocity_max = 3.2
	s.gravity = Vector3(0.5, 0.05, 0)
	s.scale_amount_min = koko * 0.6
	s.scale_amount_max = koko * 1.2
	var kasvu := Curve.new()
	kasvu.add_point(Vector2(0, 0.35))
	kasvu.add_point(Vector2(1, 1.0))
	s.scale_amount_curve = kasvu
	var haipyy := Gradient.new()
	haipyy.set_color(0, Color.WHITE)
	haipyy.set_color(1, Color(1, 1, 1, 0))
	s.color_ramp = haipyy
	var q := _pilvi_quad(vari)
	(q.material as StandardMaterial3D).billboard_keep_scale = true  # vain hiukkasille: matkakohtaus.gd käyttää neliötä myös yksinään
	s.mesh = q
	return s


## Pehmeäreunainen pallosavu yhtenä kameraan kääntyvänä neliönä.
static func _pilvi_quad(vari: Color) -> QuadMesh:
	var g := Gradient.new()
	g.set_color(0, vari)
	g.set_color(1, Color(vari.r, vari.g, vari.b, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = t
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.material = m
	return q
