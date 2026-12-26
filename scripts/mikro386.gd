extends RefCounted
## 386-mikro kurssipöydällä: 14 tuuman kuvaputkinäyttö, minitorni levykeasemineen, 102-näppäiminen näppäimistö (suomalainen järjestys),
## kaksinappinen hiiri matolla ja 3,5 tuuman levyke. Käyttäjät: kirjasto_interior.gd (ATK-luokka) ja atk_game.gd (peli).
## Kehys: origo pöydän pinnalla näytön jalan kohdalla, +X oikealle, +Y ylös, +Z istujaan päin. Esikuvat: docs/tekijanoikeudet.md.
## Painokuvat (assets/atk/) piirtää tools/atk_taide.gd saman näppäintaulukon mukaan.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")

const RUUTU := Vector2(0.280, 0.210)  # lasin näkyvä ala (4:3)
const RUUTU_K := Vector3(0, 0.1755, 0.120)  # lasin keskikohta näytön kehyksessä (jalan nivel origossa)
const NIVEL := Vector3(0, 0.058, -0.02)  # näytön kallistusnivel
const KALLISTUS := -0.10  # rad: näyttö katsoo hieman ylös
const TORNI := Vector3(-0.335, 0, -0.045)  # minitornin keskikohta (etulevy z +0,175 siitä)
const TORNI_K := Vector3(0.185, 0.350, 0.350)
const VIRTA := Vector3(0.052, 0.105, 0.177)  # virtakytkin tornin kehyksessä
const ASEMA := Vector3(0.0, 0.232, 0.1755)  # 3,5 tuuman aseman rako tornin kehyksessä
const NAPPIS := Vector3(-0.06, 0.0, 0.305)  # näppäimistön keskikohta
const NAPPIS_KALTO := 0.105  # rad: takareuna ylhäällä
const JAKO := 0.01905  # näppäinväli (m)
const NAPPIS_U := Vector2(22.5, 6.5)  # näppäinalue näppäinväleinä
const MATTO := Vector3(0.300, 0, 0.165)
const MATTO_K := Vector2(0.225, 0.190)
const LEVYKE := Vector3(0.090, 0.0033, 0.094)

const BEIGE := Color(0.760, 0.722, 0.615)
const BEIGE_T := Color(0.600, 0.565, 0.475)  # tummemmat osat
const HARMAA := Color(0.33, 0.32, 0.295)  # näytön sisäkehys

static var _aineet := {}
static var _nappisverkko: ArrayMesh


static func _muovi(k: String, c: Color, karheus := 0.58) -> StandardMaterial3D:
	if not _aineet.has(k):
		if not _aineet.has("rae"):
			var kohina := FastNoiseLite.new()
			kohina.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			kohina.frequency = 0.16
			kohina.fractal_octaves = 2
			var t := NoiseTexture2D.new()
			t.width = 256
			t.height = 256
			t.seamless = true
			t.as_normal_map = true
			t.bump_strength = 2.0
			t.noise = kohina
			_aineet.rae = t
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic_specular = 0.42
		m.normal_enabled = true
		m.normal_texture = _aineet.rae
		m.normal_scale = 0.16
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 14.0
		_aineet[k] = m
	return _aineet[k]


static func _maali(c: Color, karheus := 0.5, metalli := 0.0) -> StandardMaterial3D:
	var k := "maali%s%.2f%.2f" % [c.to_html(), karheus, metalli]
	if not _aineet.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = karheus
		m.metallic = metalli
		_aineet[k] = m
	return _aineet[k]


## Merkkivalo: sammuksissa tumma muovi, valo() sytyttää.
static func _led(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.84)
	m.emission = c
	m.roughness = 0.3
	return m


static func beige() -> StandardMaterial3D:
	return _muovi("beige", BEIGE)


static func beige_t() -> StandardMaterial3D:
	return _muovi("beige_t", BEIGE_T)


static func _musta() -> StandardMaterial3D:
	return _maali(Color(0.03, 0.03, 0.032), 0.75)


## Pyöristetty suorakaide renkaana: kesk, puoliakselit x ja y, kulman säde r (m), n pistettä kulmaa kohden.
static func rengas(kesk: Vector3, x: Vector3, y: Vector3, r: float, n := 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	var ex := x.normalized()
	var ey := y.normalized()
	var hx := x.length() - r
	var hy := y.length() - r
	for k in 4:
		var c := Vector2([hx, -hx, -hx, hx][k], [hy, hy, -hy, -hy][k])
		for i in n:
			var a := PI * 0.5 * (k + float(i) / (n - 1))
			out.append(kesk + ex * (c.x + cos(a) * r) + ey * (c.y + sin(a) * r))
	return out


## Laatikko pyöristetyin särmin: keskipiste, koko, särmän säde. Pyöristys z-päissä kolmella renkaalla.
static func _lohko(m: Muoto, c: Vector3, k: Vector3, r: float, aine: Material, n := 4) -> void:
	var g := []
	for q: Array in [[-1.0, 0.0], [-1.0, 1.0], [1.0, 1.0], [1.0, 0.0]]:
		var sis: float = r * (1.0 - float(q[1])) * 0.9
		g.append(rengas(c + Vector3(0, 0, float(q[0]) * (k.z * 0.5 - (0.0 if q[1] == 0.0 else r * 0.7))), Vector3(k.x * 0.5 - sis, 0, 0), Vector3(0, k.y * 0.5 - sis, 0), maxf(r - sis * 0.5, 0.0003), n))
	m.loft(g, aine)


static func _suora(m: Muoto, c: Vector3, k: Vector3, aine: Material) -> void:
	var g := []
	for s: float in [-0.5, 0.5]:
		g.append(PackedVector3Array([c + Vector3(-k.x, -k.y, 0) * 0.5 + Vector3(0, 0, k.z * s), c + Vector3(k.x, -k.y, 0) * 0.5 + Vector3(0, 0, k.z * s),
			c + Vector3(k.x, k.y, 0) * 0.5 + Vector3(0, 0, k.z * s), c + Vector3(-k.x, k.y, 0) * 0.5 + Vector3(0, 0, k.z * s)]))
	m.loft(g, aine)


## Sama verkko kaikille koneille: tee() palauttaa Muodon, lasketaan vain kerran.
static func _solmu(p: Node3D, nimi: String, tee: Callable) -> MeshInstance3D:
	var k := "verkko_" + nimi
	if not _aineet.has(k):
		_aineet[k] = (tee.call() as Muoto).verkko()
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = _aineet[k]
	p.add_child(mi)
	return mi


# --- Näyttö -----------------------------------------------------------------------------------------------------------

## Näytön kehys pöydän kehyksessä.
static func nayton_tf() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, KALLISTUS), NIVEL)


## Kuvapiste (0..1, 0..1; vasen yläkulma = 0) pöydän kehykseen. Sama pullistuma kuin lasin verkossa.
static func kuvapiste(uv: Vector2) -> Vector3:
	return nayton_tf() * _lasi(uv)


static func _lasi(uv: Vector2) -> Vector3:
	var q := (uv - Vector2(0.5, 0.5)) * 2.0
	var pullo := 0.0085 * (1.0 - 0.5 * (q.x * q.x + q.y * q.y))
	return RUUTU_K + Vector3(q.x * RUUTU.x * 0.5, -q.y * RUUTU.y * 0.5, pullo - 0.0085)


static func _lasiverkko() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for j in n + 1:
		for i in n + 1:
			var uv := Vector2(float(i) / n, float(j) / n) * 1.04 - Vector2(0.02, 0.02)
			st.set_uv(uv)
			st.add_vertex(_lasi(uv))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


static func _nayton_kuori() -> Muoto:
	var m := Muoto.new()
	var b := beige()
	# Jalka: pyöreä laatta ja nivel
	m.sorvi(Vector3(0, 0, -0.02), Vector3.UP, [Vector2(0, 0), Vector2(0.112, 0), Vector2(0.116, 0.004), Vector2(0.114, 0.012), Vector2(0.080, 0.019), Vector2(0.074, 0.024), Vector2(0, 0.024)], b, 40)
	m.sorvi(Vector3(0, 0.020, -0.02), Vector3.UP, [Vector2(0.070, 0), Vector2(0.074, 0.010), Vector2(0.070, 0.022), Vector2(0.055, 0.034), Vector2(0, 0.040)], beige_t(), 32)
	m.tf = nayton_tf()
	var k := Muoto.new()
	var y := RUUTU_K.y
	# Kuori: etukehys, olkapää ja kapeneva takaosa
	var kuori := []
	for q: Array in [[0.1215, 0.171, 0.146, 0.012, 0.0], [0.1240, 0.176, 0.151, 0.015, 0.0], [0.1215, 0.180, 0.155, 0.016, 0.0], [0.070, 0.1815, 0.1565, 0.016, 0.0], [0.030, 0.1795, 0.1545, 0.016, 0.0],
			[0.026, 0.1745, 0.1495, 0.016, 0.0], [-0.050, 0.165, 0.141, 0.018, 0.0], [-0.085, 0.140, 0.120, 0.022, 0.004], [-0.175, 0.118, 0.100, 0.022, 0.006], [-0.182, 0.112, 0.094, 0.018, 0.006]]:
		kuori.append(rengas(Vector3(0, y - 0.006 + float(q[4]), q[0]), Vector3(q[1], 0, 0), Vector3(0, q[2], 0), q[3], 7))
	k.hila(kuori, b)
	k.kansi(kuori[kuori.size() - 1], Vector3.FORWARD, b)
	# Etukehyksen pinta sisäänpäin: beige reuna, harmaa kalteva sisäkehys ja lasin reuna
	var reuna := [kuori[0], rengas(Vector3(0, y, 0.1215), Vector3(0.1555, 0, 0), Vector3(0, 0.1205, 0), 0.010, 7)]
	k.hila(reuna, b)
	var huuli := rengas(Vector3(0, y, 0.1185), Vector3(0.1535, 0, 0), Vector3(0, 0.1185, 0), 0.010, 7)
	k.hila([huuli, reuna[1]], b, false, Muoto.TAITE, null, true)
	k.hila([rengas(Vector3(0, y, 0.1045), Vector3(0.1385, 0, 0), Vector3(0, 0.1035, 0), 0.013, 7), huuli], _muovi("harmaa", HARMAA, 0.65), false, Muoto.TAITE, null, true)
	# Säätönapit, virtanappi ja tuuletusraot
	for i in 4:
		_lohko(k, Vector3(0.040 + i * 0.021, y - 0.139, 0.1235), Vector3(0.0135, 0.0060, 0.004), 0.001, beige_t())
	_lohko(k, Vector3(0.140, y - 0.139, 0.1240), Vector3(0.019, 0.0105, 0.005), 0.0016, beige_t())
	for s: float in [-1.0, 1.0]:
		for i in 9:
			_suora(k, Vector3(s * 0.158, y + 0.075 - i * 0.017, -0.045), Vector3(0.006, 0.0042, 0.070), _musta())
	for i in 12:
		_suora(k, Vector3(-0.099 + i * 0.018, y + 0.1335, -0.048), Vector3(0.0042, 0.006, 0.060), _musta())
	m.liita(k, func(p: Vector3, nn: Vector3) -> Array: return [m.tf * p, m.tf.basis * nn])
	return m


## Näyttö. Metat: "lasi" (ShaderMaterial, kuvaputki.gdshader: kuva, paalla, magneetti), "valo" (merkkivalon aine).
static func naytto(kuva: Texture2D) -> Node3D:
	var n := Node3D.new()
	n.name = "Naytto"
	_solmu(n, "Naytonkuori", _nayton_kuori)
	var nn := Node3D.new()
	nn.name = "Kallistettu"
	nn.transform = nayton_tf()
	n.add_child(nn)
	var lasi := MeshInstance3D.new()
	lasi.name = "Lasi"
	if not _aineet.has("lasiverkko"):
		_aineet.lasiverkko = _lasiverkko()
	lasi.mesh = _aineet.lasiverkko
	lasi.position.z = -0.0055
	var la := ShaderMaterial.new()
	la.shader = preload("res://shaders/kuvaputki.gdshader")
	la.set_shader_parameter("kuva", kuva)
	lasi.material_override = la
	nn.add_child(lasi)
	var valo := _led(Color(0.25, 0.95, 0.3))
	var y := RUUTU_K.y
	var led := B.mesh(nn, B.cyl(0.0021, 0.0021, 0.0015, 12), Vector3(0.121, y - 0.139, 0.1220), Color.WHITE, Vector3(90, 0, 0))
	led.material_override = valo
	var merkki := _painokuva(nn, "naytto", Vector2(0.058, 0.0075), Vector3(-0.125, y - 0.139, 0.1219))
	merkki.name = "Merkki"
	n.set_meta("lasi", la)
	n.set_meta("valo", valo)
	return n


# --- Painokuvat ---------------------------------------------------------------------------------------------------------

## Tarrojen paikat kuvassa assets/atk/tarrat.png (1024 x 512): [x, y, leveys, korkeus].
const TARRAT := {"naytto": Rect2(0, 0, 464, 60), "torni": Rect2(0, 64, 464, 76), "levyke": Rect2(0, 160, 420, 330), "asema": Rect2(480, 0, 180, 60), "turbo": Rect2(480, 64, 220, 60),
	"maksu": Rect2(680, 160, 330, 200)}


static func _painokuva(p: Node3D, nimi: String, koko: Vector2, pos: Vector3, kanta := Basis()) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = koko
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.transform = Transform3D(kanta, pos)
	var k := "tarra_" + nimi
	if not _aineet.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/atk/tarrat.png")
		var r: Rect2 = TARRAT[nimi]
		m.uv1_offset = Vector3(r.position.x / 1024.0, r.position.y / 512.0, 0)
		m.uv1_scale = Vector3(r.size.x / 1024.0, r.size.y / 512.0, 1)
		m.roughness = 0.55
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_aineet[k] = m
	mi.material_override = _aineet[k]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi


# --- Minitorni -----------------------------------------------------------------------------------------------------------

static func _tornin_kuori() -> Muoto:
	var m := Muoto.new()
	var b := beige()
	var k := TORNI_K
	var pelti := _maali(Color(0.72, 0.685, 0.59), 0.42, 0.1)
	# Peltikuori ja muovinen etulevy, jossa ylhäällä asemapaikat ja alhaalla kytkinpaneeli
	_lohko(m, Vector3(0, k.y * 0.5 + 0.006, -0.012), Vector3(k.x - 0.006, k.y - 0.012, k.z - 0.024), 0.003, pelti)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_lohko(m, Vector3(sx * 0.070, 0.004, sz * 0.130), Vector3(0.022, 0.010, 0.022), 0.003, _musta())
	var etu := k.z * 0.5 - 0.004
	_lohko(m, Vector3(0, k.y * 0.5 + 0.004, etu - 0.009), Vector3(k.x, k.y - 0.002, 0.026), 0.006, b, 6)
	var pinta := etu + 0.004
	# Kaksi 5,25 tuuman paikkaa: ylempi levykeasema vipuineen, alempi peitelevy
	for i in 2:
		var y := 0.322 - i * 0.044
		_suora(m, Vector3(0, y, pinta + 0.0002), Vector3(0.1525, 0.0425, 0.0006), _musta())
		_lohko(m, Vector3(0, y, pinta + 0.0012), Vector3(0.1495, 0.0400, 0.0036), 0.0012, beige_t() if i == 0 else b)
		if i == 0:
			_suora(m, Vector3(0, y + 0.002, pinta + 0.0031), Vector3(0.134, 0.0036, 0.0008), _musta())
			_lohko(m, Vector3(0, y - 0.0005, pinta + 0.0055), Vector3(0.010, 0.026, 0.008), 0.0022, beige_t())
			_lohko(m, Vector3(-0.060, y - 0.012, pinta + 0.0030), Vector3(0.008, 0.0036, 0.0016), 0.0006, _maali(Color(0.25, 0.03, 0.02), 0.3))
		else:
			for j in 3:
				_suora(m, Vector3(0, y + 0.009 - j * 0.009, pinta + 0.0031), Vector3(0.140, 0.0012, 0.0006), beige_t())
	# 3,5 tuuman asema: kehys, rako ja poistonappi
	var a := ASEMA
	_suora(m, Vector3(0, a.y, pinta + 0.0002), Vector3(0.1055, 0.0290, 0.0006), _musta())
	_lohko(m, Vector3(0, a.y + 0.0085, pinta + 0.0012), Vector3(0.1020, 0.0085, 0.0036), 0.0010, beige_t())
	_lohko(m, Vector3(0, a.y - 0.0085, pinta + 0.0012), Vector3(0.1020, 0.0090, 0.0036), 0.0010, beige_t())
	for s: float in [-1.0, 1.0]:
		_suora(m, Vector3(s * 0.0486, a.y, pinta + 0.0010), Vector3(0.0044, 0.0086, 0.0032), beige_t())
	_suora(m, Vector3(0, a.y, pinta - 0.0035), Vector3(0.094, 0.0080, 0.004), _musta())
	_lohko(m, Vector3(0.036, a.y - 0.0085, pinta + 0.0045), Vector3(0.0130, 0.0052, 0.0060), 0.0010, b)  # poistonappi
	# Kytkinpaneeli: tumma syvennys, avainlukko, turbo ja reset, numeronäyttö, merkkivalot
	_lohko(m, Vector3(0, 0.150, pinta + 0.0006), Vector3(0.150, 0.0560, 0.0030), 0.0018, beige_t(), 5)
	_suora(m, Vector3(-0.046, 0.160, pinta + 0.0022), Vector3(0.036, 0.0190, 0.0006), _maali(Color(0.05, 0.012, 0.012), 0.15))
	for i in 2:
		_lohko(m, Vector3(0.005 + i * 0.024, 0.158, pinta + 0.0035), Vector3(0.0150, 0.0090, 0.0050), 0.0014, b)
	m.sorvi(Vector3(0.056, 0.158, pinta + 0.002), Vector3.BACK, [Vector2(0.0088, 0), Vector2(0.0088, 0.0018), Vector2(0.0072, 0.0026), Vector2(0, 0.0022)], _maali(Color(0.72, 0.72, 0.74), 0.25, 0.95), 20)
	_suora(m, Vector3(0.056, 0.158, pinta + 0.0046), Vector3(0.0016, 0.0075, 0.0006), _musta())
	# Alhaalla tuuletusraot
	for i in 11:
		_suora(m, Vector3(-0.030, 0.090 - i * 0.0066, pinta + 0.0001), Vector3(0.090, 0.0030, 0.0008), _musta())
	_suora(m, Vector3(VIRTA.x, VIRTA.y, pinta + 0.0002), Vector3(0.0300, 0.0300, 0.0006), _musta())
	return m


## Minitorni. Metat: "kytkin" (Node3D, painuu -Z:aan), "virtavalo", "levyvalo", "asemavalo" (aineet), "luukku" (aseman läppä, rotation.x).
static func torni() -> Node3D:
	var n := Node3D.new()
	n.name = "Torni"
	_solmu(n, "Torninkuori", _tornin_kuori)
	var pinta := TORNI_K.z * 0.5
	var a := ASEMA
	var b := beige_t()
	_painokuva(n, "torni", Vector2(0.052, 0.0085), Vector3(-0.044, 0.0128, pinta + 0.0006))
	_painokuva(n, "turbo", Vector2(0.044, 0.0060), Vector3(0.017, 0.1465, pinta + 0.0026))
	var luvut := _led(Color(1.0, 0.16, 0.08))
	var sm := Muoto.new()
	for i in 2:
		_numero(sm, 3, Vector3(-0.053 + i * 0.0140, 0.160, pinta + 0.0027), luvut)
	sm.solmu(n, "Luvut")
	var valot := {}
	for q: Array in [["virtavalo", Vector3(-0.055, 0.1405, pinta + 0.0024), Color(0.25, 0.95, 0.3)], ["levyvalo", Vector3(-0.038, 0.1405, pinta + 0.0024), Color(1.0, 0.45, 0.1)],
			["asemavalo", Vector3(-0.037, a.y - 0.0085, pinta + 0.0034), Color(0.3, 1.0, 0.25)]]:
		var v := _led(q[2])
		var led := B.mesh(n, B.cyl(0.0019, 0.0019, 0.0014, 12) if q[0] != "asemavalo" else B.boxm(Vector3(0.006, 0.0012, 0.0024)), q[1], Color.WHITE, Vector3(90, 0, 0))
		led.material_override = v
		valot[q[0]] = v
	var kyt := Node3D.new()
	kyt.name = "Virtakytkin"
	kyt.position = Vector3(VIRTA.x, VIRTA.y, pinta)
	n.add_child(kyt)
	var km := Muoto.new()
	_lohko(km, Vector3(0, 0, 0.0030), Vector3(0.0265, 0.0265, 0.0100), 0.0022, _muovi("puna", Color(0.60, 0.10, 0.07), 0.45), 5)
	_suora(km, Vector3(0, 0.004, 0.00805), Vector3(0.0014, 0.0080, 0.0003), _maali(Color(0.93, 0.92, 0.88)))
	km.sorvi(Vector3(0, -0.005, 0.0079), Vector3.BACK, [Vector2(0.0046, 0), Vector2(0.0046, 0.0003), Vector2(0.0034, 0.0003), Vector2(0.0034, 0)], _maali(Color(0.93, 0.92, 0.88)), 20)
	km.solmu(kyt)
	var luu := Node3D.new()
	luu.name = "Luukku"
	luu.position = Vector3(0, a.y + 0.0040, pinta + 0.0002)
	n.add_child(luu)
	var lm := Muoto.new()
	_lohko(lm, Vector3(0, -0.0040, 0), Vector3(0.0925, 0.0078, 0.0016), 0.0006, b)
	lm.solmu(luu)
	n.set_meta("kytkin", kyt)
	n.set_meta("luukku", luu)
	n.set_meta("luvut", luvut)
	for v: String in valot:
		n.set_meta(v, valot[v])
	return n


## Seitsensegmenttinumero (korkeus 13 mm).
static func _numero(m: Muoto, nro: int, c: Vector3, aine: Material) -> void:
	var pala: Array = [[0, 1, 2, 4, 5, 6], [2, 5], [0, 2, 3, 4, 6], [0, 2, 3, 5, 6], [1, 2, 3, 5], [0, 1, 3, 5, 6], [0, 1, 3, 4, 5, 6], [0, 2, 5], [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 5, 6]][nro]
	var w := 0.0037
	var h := 0.0031
	for s: int in pala:
		var q: Array = [[0, 2, true], [-1, 1, false], [1, 1, false], [0, 0, true], [-1, -1, false], [1, -1, false], [0, -2, true]][s]
		var p := c + Vector3(float(q[0]) * w, float(q[1]) * h, 0)
		_suora(m, p, Vector3(0.0056, 0.0012, 0.0004) if q[2] else Vector3(0.0012, 0.0050, 0.0004), aine)


# --- Näppäimistö ---------------------------------------------------------------------------------------------------------

## Näppäimet: [nimi, x, y, leveys, korkeus, teksti, yläteksti, laji]. Mitat näppäinväleinä, y alaspäin takareunasta.
## laji 0 = vaalea merkkinäppäin, 1 = harmahtava toimintonäppäin. nimi = merkki isona tai erikoisnimi.
static func nappaimet() -> Array:
	var o := []
	var rivi := func(y: float, x: float, merkit: Array) -> void:
		for q: Array in merkit:
			o.append([q[0], x, y, 1.0, 1.0, q[1], q[2], 0])
			x += 1.0
	o.append(["ESC", 0.0, 0.0, 1.0, 1.0, "Esc", "", 1])
	for i in 12:
		o.append(["F%d" % (i + 1), [2.0, 3.0, 4.0, 5.0, 6.5, 7.5, 8.5, 9.5, 11.0, 12.0, 13.0, 14.0][i], 0.0, 1.0, 1.0, "F%d" % (i + 1), "", 0 if i / 4 != 1 else 1])
	for i in 3:
		o.append([["PRT", "SCR", "PAUSE"][i], 15.25 + i, 0.0, 1.0, 1.0, ["Print\nScrn", "Scroll\nLock", "Pause"][i], "", 1])
	rivi.call(1.5, 0.0, [["§", "§", "½"], ["1", "1", "!"], ["2", "2", "\""], ["3", "3", "#"], ["4", "4", "¤"], ["5", "5", "%"], ["6", "6", "&"], ["7", "7", "/"], ["8", "8", "("], ["9", "9", ")"], ["0", "0", "="], ["+", "+", "?"], ["´", "´", "`"]])
	o.append(["BACK", 13.0, 1.5, 2.0, 1.0, "<——", "", 1])
	o.append(["TAB", 0.0, 2.5, 1.5, 1.0, "Tab", "", 1])
	rivi.call(2.5, 1.5, [["Q", "Q", ""], ["W", "W", ""], ["E", "E", ""], ["R", "R", ""], ["T", "T", ""], ["Y", "Y", ""], ["U", "U", ""], ["I", "I", ""], ["O", "O", ""], ["P", "P", ""], ["Å", "Å", ""], ["¨", "¨", "^"]])
	o.append(["ENTER", 13.5, 2.5, 1.5, 1.0, "", "", 1])
	o.append(["ENTER", 13.75, 3.0, 1.25, 1.5, "Enter", "", 1])
	o.append(["CAPS", 0.0, 3.5, 1.75, 1.0, "Caps Lock", "", 1])
	rivi.call(3.5, 1.75, [["A", "A", ""], ["S", "S", ""], ["D", "D", ""], ["F", "F", ""], ["G", "G", ""], ["H", "H", ""], ["J", "J", ""], ["K", "K", ""], ["L", "L", ""], ["Ö", "Ö", ""], ["Ä", "Ä", ""], ["'", "'", "*"]])
	o.append(["SHIFT", 0.0, 4.5, 1.25, 1.0, "Shift", "", 1])
	rivi.call(4.5, 1.25, [["<", "<", ">"], ["Z", "Z", ""], ["X", "X", ""], ["C", "C", ""], ["V", "V", ""], ["B", "B", ""], ["N", "N", ""], ["M", "M", ""], [",", ",", ";"], [".", ".", ":"], ["-", "-", "_"]])
	o.append(["SHIFT_R", 12.25, 4.5, 2.75, 1.0, "Shift", "", 1])
	o.append(["CTRL", 0.0, 5.5, 1.5, 1.0, "Ctrl", "", 1])
	o.append(["ALT", 2.5, 5.5, 1.5, 1.0, "Alt", "", 1])
	o.append([" ", 4.0, 5.5, 7.0, 1.0, "", "", 0])
	o.append(["ALTGR", 11.0, 5.5, 1.5, 1.0, "Alt Gr", "", 1])
	o.append(["CTRL_R", 13.5, 5.5, 1.5, 1.0, "Ctrl", "", 1])
	for i in 6:
		o.append([["INS", "HOME", "PGUP", "DEL", "END", "PGDN"][i], 15.25 + i % 3, 1.5 + i / 3, 1.0, 1.0, ["Insert", "Home", "Page\nUp", "Delete", "End", "Page\nDown"][i], "", 1])
	for q: Array in [["UP", 16.25, 4.5, "↑"], ["LEFT", 15.25, 5.5, "←"], ["DOWN", 16.25, 5.5, "↓"], ["RIGHT", 17.25, 5.5, "→"]]:
		o.append([q[0], q[1], q[2], 1.0, 1.0, q[3], "", 1])
	for i in 4:
		o.append([["NUM", "N/", "N*", "N-"][i], 18.5 + i, 1.5, 1.0, 1.0, ["Num\nLock", "/", "*", "-"][i], "", 1])
	for i in 9:
		o.append(["N%d" % (i + 1), 18.5 + i % 3, 4.5 - i / 3, 1.0, 1.0, "%d" % (i + 1), "", 0])
	o.append(["N+", 21.5, 2.5, 1.0, 2.0, "+", "", 1])
	o.append(["NENTER", 21.5, 4.5, 1.0, 2.0, "Enter", "", 1])
	o.append(["N0", 18.5, 5.5, 2.0, 1.0, "0", "", 0])
	o.append(["N,", 20.5, 5.5, 1.0, 1.0, ",", "", 0])
	return o


## Näppäinalueen kehys (näppäinten juuri) pöydän kehyksessä: origo alueen takavasen kulma, +X oikealle, +Z istujaan.
static func nappis_tf() -> Transform3D:
	var b := Basis(Vector3.RIGHT, NAPPIS_KALTO)
	return Transform3D(b, NAPPIS + Vector3(0, 0.0205, 0.004) + b * Vector3(-NAPPIS_U.x * JAKO * 0.5, 0, -NAPPIS_U.y * JAKO * 0.5))


const HATTU := 0.0088  # näppäinhatun korkeus


## Näppäimen numero nimen mukaan (-1 = ei ole).
static func nappaimen_nro(nimi: String) -> int:
	var l := nappaimet()
	for i in l.size():
		if l[i][0] == nimi:
			return i
	return -1


## Näppäimen yläpinnan keskikohta pöydän kehyksessä.
static func nappaimen_paikka(nro: int) -> Vector3:
	var q: Array = nappaimet()[nro]
	return nappis_tf() * Vector3((float(q[1]) + float(q[3]) * 0.5) * JAKO, HATTU - 0.0006, (float(q[2]) + float(q[4]) * 0.5) * JAKO)


## Kaikki hatut yhtenä verkkona: UV = paikka painokuvassa, UV2.x = näppäimen numero (varjostin painaa hattua).
static func nappisverkko() -> ArrayMesh:
	if _nappisverkko != null:
		return _nappisverkko
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l := nappaimet()
	for i in l.size():
		var q: Array = l[i]
		var r := Rect2(q[1], q[2], q[3], q[4]).grow(-0.028)
		# Hattu: pohja, kapeneva kylki, pieni pyöristys ja kovera yläpinta
		var renk := []
		for t: Array in [[0.0, 0.0], [0.105, HATTU - 0.0011], [0.135, HATTU - 0.0002]]:
			var rr := r.grow(-float(t[0]))
			var k: float = 0.055 + float(t[0]) * 0.5
			var pts := []
			for c in 4:
				var kul := Vector2(rr.position.x + k if c in [0, 3] else rr.end.x - k, rr.position.y + k if c < 2 else rr.end.y - k)
				for j in 3:
					var a := PI + PI * 0.5 * (c + j / 2.0)
					pts.append([Vector2(kul.x + cos(a) * k, kul.y + sin(a) * k), t[1]])
			renk.append(pts)
		var piste := func(p: Array, n: Vector3) -> void:
			var u: Vector2 = p[0]
			st.set_normal(n.normalized())
			st.set_uv(u / NAPPIS_U)
			st.set_uv2(Vector2(i, 0))
			st.add_vertex(Vector3(u.x * JAKO, p[1], u.y * JAKO))
		var kesk := r.get_center()
		for a in 2:
			for j in 12:
				var p0: Array = renk[a][j]
				var p1: Array = renk[a][(j + 1) % 12]
				var p2: Array = renk[a + 1][j]
				var p3: Array = renk[a + 1][(j + 1) % 12]
				var nl := func(p: Array) -> Vector3:
					var d: Vector2 = (p[0] as Vector2) - Vector2(clampf(p[0].x, r.position.x + 0.2, r.end.x - 0.2), clampf(p[0].y, r.position.y + 0.2, r.end.y - 0.2))
					return Vector3(d.normalized().x, 0.35 if a == 0 else 1.2, d.normalized().y)
				for p: Array in [p0, p1, p2, p1, p3, p2]:
					piste.call(p, nl.call(p))
		# Yläpinta: kolmiot keskipisteestä, jossa pieni kuoppa (leveillä näppäimillä kuoppa on uurre keskellä)
		var kuoppa := HATTU - 0.0009
		for j in 12:
			var p0: Array = renk[2][j]
			var p1: Array = renk[2][(j + 1) % 12]
			var kx := maxf(0.0, float(q[3]) * 0.5 - 0.5)
			var ky := maxf(0.0, float(q[4]) * 0.5 - 0.5)
			var c0 := Vector2(clampf(p0[0].x, kesk.x - kx, kesk.x + kx), clampf(p0[0].y, kesk.y - ky, kesk.y + ky))
			var c1 := Vector2(clampf(p1[0].x, kesk.x - kx, kesk.x + kx), clampf(p1[0].y, kesk.y - ky, kesk.y + ky))
			var nr := func(p: Vector2) -> Vector3: return Vector3((kesk.x - p.x) * 0.25 / float(q[3]), 1.0, (kesk.y - p.y) * 0.25 / float(q[4]))
			for t: Array in [[p0, p1, [c0, kuoppa]], [p1, [c1, kuoppa], [c0, kuoppa]], [[c0, kuoppa], [c1, kuoppa], [kesk, kuoppa]]]:
				for p: Array in t:
					piste.call(p, nr.call(p[0]))
	_nappisverkko = st.commit()
	return _nappisverkko


static func _nappaimiston_kuori() -> Muoto:
	var m := Muoto.new()
	var b := beige()
	var tf := nappis_tf()
	var w := NAPPIS_U.x * JAKO
	var d := NAPPIS_U.y * JAKO
	# Kuori: matala kiila; näppäinalue on syvennyksessä, reunus sen ympärillä
	var hx := w * 0.5 + 0.017
	var kesk := tf * Vector3(w * 0.5, 0, d * 0.5 - 0.004)
	var ex := Vector3.RIGHT
	var ez := tf.basis * Vector3.BACK
	var ey := tf.basis * Vector3.UP
	var hz := d * 0.5 + 0.021
	var ylos := func(h: float, sx: float, sz: float, r: float) -> PackedVector3Array: return rengas(kesk + ey * h, ex * sx, -ez * sz, r, 7)
	var pohja := PackedVector3Array()
	for p: Vector3 in ylos.call(0.0, hx - 0.002, hz - 0.002, 0.012):
		pohja.append(Vector3(p.x, 0.0015, p.z))
	var ala := PackedVector3Array()
	for p: Vector3 in ylos.call(0.0, hx, hz, 0.013):
		ala.append(Vector3(p.x, maxf(0.004, p.y - 0.014), p.z))
	m.hila([pohja, ala, ylos.call(0.0020, hx, hz, 0.013), ylos.call(0.0048, hx - 0.0012, hz - 0.0012, 0.012), ylos.call(0.0058, hx - 0.0036, hz - 0.0036, 0.010)], b, false, 50.0)
	# Yläkuori: reunus näppäinalueeseen asti ja välikannakset lohkojen välissä
	m.hila([ylos.call(0.0058, hx - 0.0036, hz - 0.0036, 0.010), rengas(kesk + ey * 0.0058 + ez * 0.004, ex * (w * 0.5 + 0.0012), -ez * (d * 0.5 + 0.0012), 0.002, 7)], b)
	m.hila([rengas(kesk + ey * 0.0008 + ez * 0.004, ex * (w * 0.5 + 0.0004), -ez * (d * 0.5 + 0.0004), 0.002, 7), rengas(kesk + ey * 0.0058 + ez * 0.004, ex * (w * 0.5 + 0.0012), -ez * (d * 0.5 + 0.0012), 0.002, 7)], beige_t(), false, Muoto.TAITE, null, true)
	var pm := Muoto.new()
	_suora(pm, Vector3(w * 0.5, 0.0002, d * 0.5), Vector3(w, 0.0012, d), _maali(Color(0.10, 0.098, 0.09), 0.8))
	# Kannakset: funktiorivin alla, lohkojen välissä, funktioryhmien väleissä ja nuolinäppäinten ympärillä
	for q: Array in [[0.0, 1.0, 22.5, 0.5], [15.0, 0.0, 0.25, 6.5], [18.25, 0.0, 0.25, 6.5], [1.0, 0.0, 1.0, 1.0], [6.0, 0.0, 0.5, 1.0], [10.5, 0.0, 0.5, 1.0], [15.25, 3.5, 3.0, 1.0], [15.25, 4.5, 1.0, 1.0], [17.25, 4.5, 1.0, 1.0],
			[1.5, 5.5, 1.0, 1.0], [12.5, 5.5, 1.0, 1.0], [18.5, 0.0, 4.0, 1.0]]:
		_lohko(pm, Vector3((float(q[0]) + float(q[2]) * 0.5) * JAKO, 0.0029, (float(q[1]) + float(q[3]) * 0.5) * JAKO), Vector3(float(q[2]) * JAKO - 0.0004, 0.0058, float(q[3]) * JAKO - 0.0004), 0.0006, b)
	m.liita(pm, func(p: Vector3, nn: Vector3) -> Array: return [tf * p, tf.basis * nn])
	return m


## Näppäimistö. Meta "hatut": ShaderMaterial (nappaimet.gdshader), jonka "alhaalla" = (nro, syvyys m, nro, syvyys m).
static func nappaimisto() -> Node3D:
	var n := Node3D.new()
	n.name = "Nappaimisto"
	var tf := nappis_tf()
	_solmu(n, "Nappaimistonkuori", _nappaimiston_kuori)
	var hatut := MeshInstance3D.new()
	hatut.name = "Hatut"
	hatut.mesh = nappisverkko()
	hatut.transform = tf * Transform3D(Basis(), Vector3(0, 0.0004, 0))
	var a := ShaderMaterial.new()
	a.shader = preload("res://shaders/nappaimet.gdshader")
	a.set_shader_parameter("kuva", load("res://assets/atk/nappaimet.png"))
	hatut.material_override = a
	n.add_child(hatut)
	for i in 3:
		var led := B.mesh(n, B.cyl(0.0016, 0.0016, 0.001, 10), tf * Vector3((19.2 + i * 1.1) * JAKO, 0.0061, 0.45 * JAKO), Color.WHITE)
		led.basis = tf.basis
		led.material_override = _maali(Color(0.10, 0.18, 0.09), 0.3)
		if i == 0:
			led.material_override = _led(Color(0.3, 0.95, 0.3))
			n.set_meta("numlock", led.material_override)
	n.set_meta("hatut", a)
	return n


# --- Hiiri, matto ja levyke -------------------------------------------------------------------------------------------------

const HIIRI := Vector3(0.0620, 0.0340, 0.1080)


## Hiiren kuoren korkeus kohdassa z (m, etureuna -Z:n puolella).
static func hiiren_selka(z: float) -> float:
	var u := clampf(z / HIIRI.z + 0.5, 0.0, 1.0)
	return lerpf(0.0185, 0.0340, smoothstep(0.0, 0.62, u)) - 0.0150 * smoothstep(0.62, 1.0, u)


## Kaksinappinen hiiri, johto lähtee edestä (-Z). Metat: "vasen", "oikea" (napit, rotation.x painuu).
static func hiiri() -> Node3D:
	var n := Node3D.new()
	n.name = "Hiiri"
	var b := beige()
	var hx := HIIRI.x * 0.5
	var hz := HIIRI.z * 0.5
	var raja := -0.012  # nappien ja kuoren sauma
	# Kuori: poikkileikkaukset z:n mukaan; alareuna suora, selkä kaareva
	var leik := func(z: float, kutistus := 0.0) -> PackedVector3Array:
		var u := absf(z) / hz
		var lev := hx * (1.0 - 0.10 * u * u) * sqrt(maxf(0.0, 1.0 - pow(u, 9.0))) - kutistus
		var h := hiiren_selka(z) - kutistus
		var r := PackedVector3Array()
		for k in 25:
			var a := PI * k / 24.0
			var c := cos(a)
			r.append(Vector3(signf(c) * pow(absf(c), 0.42) * lev, 0.0035 + (h - 0.0035) * pow(sin(a), 0.42), z))
		r.append(Vector3(-lev * 0.96, 0.0016, z))
		r.append(Vector3(lev * 0.96, 0.0016, z))
		return r
	var m := Muoto.new()
	var taka := []
	for i in 13:
		taka.append(leik.call(lerpf(raja, hz - 0.0006, sin(PI * 0.5 * i / 12.0))))
	m.loft(taka, b)
	# Runko nappien alla hieman pienempänä
	var alla := []
	for i in 9:
		alla.append(leik.call(lerpf(-hz + 0.0010, raja + 0.001, 1.0 - cos(PI * 0.5 * i / 8.0)), 0.0028))
	m.loft(alla, _maali(Color(0.16, 0.15, 0.13), 0.7))
	# Kylkilista ja jalat
	m.tanko(Vector3(0, 0.0100, -hz + 0.004), Vector3(0, 0.0098, -hz - 0.012), 0.0036, beige_t(), 0.0024, 12)
	m.solmu(n, "Kuori")
	for s: float in [-1.0, 1.0]:
		var nm := Muoto.new()
		var g := []
		for i in 9:
			var z := lerpf(-hz + 0.0006, raja - 0.0011, 1.0 - cos(PI * 0.5 * i / 8.0))
			var koko: PackedVector3Array = leik.call(z)
			var r := PackedVector3Array()
			for k in 25:
				var p := koko[k if s > 0.0 else 24 - k]
				if p.x * s < 0.0010:
					var h := hiiren_selka(z)
					p = Vector3(s * 0.0010, h, z)
				p.y = maxf(p.y, 0.0125)
				r.append(p)
			r.append(Vector3(s * 0.0010, 0.0125, z))
			g.append(r)
		nm.loft(g, b)
		var nappi := Node3D.new()
		nappi.name = "Vasen" if s < 0.0 else "Oikea"
		nappi.position = Vector3(0, 0.022, raja)
		n.add_child(nappi)
		nm.solmu(nappi).position = -nappi.position
		n.set_meta("vasen" if s < 0.0 else "oikea", nappi)
	return n


static func matto(vari: Color) -> MeshInstance3D:
	var m := Muoto.new()
	var g := []
	for q: Array in [[0.0, 0.0], [0.0042, 0.0], [0.0052, 0.0012]]:
		g.append(rengas(Vector3(0, q[0], 0), Vector3(MATTO_K.x * 0.5 - float(q[1]), 0, 0), Vector3(0, 0, -MATTO_K.y * 0.5 + float(q[1])), 0.014, 6))
	m.loft(g, _maali(vari, 0.95))
	var mi := MeshInstance3D.new()
	mi.name = "Hiirimatto"
	mi.mesh = m.verkko()
	return mi


## 3,5 tuuman levyke: origo keskellä, suojaluukku -Z:aan (menee ensin asemaan), etiketti ylöspäin.
static func levyke() -> Node3D:
	var n := Node3D.new()
	n.name = "Levyke"
	var m := Muoto.new()
	var musta := _maali(Color(0.055, 0.058, 0.068), 0.5)
	var k := LEVYKE
	var ulko := PackedVector3Array()
	for y: float in [-0.5, 0.5]:
		pass
	var piiri := [Vector2(-0.5, -0.5), Vector2(0.44, -0.5), Vector2(0.5, -0.44), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	var g := []
	for q: Array in [[-0.5, 0.004], [-0.30, 0.0], [0.30, 0.0], [0.5, 0.004]]:
		ulko = PackedVector3Array()
		for p: Vector2 in piiri:
			ulko.append(Vector3(p.x * k.x * (1.0 - float(q[1])), float(q[0]) * k.y, p.y * k.z * (1.0 - float(q[1]))))
		g.append(ulko)
	m.loft(g, musta)
	# Metalliluukku molemmin puolin, kirjoitussuojan aukko ja napa alla
	var teras := _maali(Color(0.74, 0.75, 0.77), 0.28, 0.95)
	_lohko(m, Vector3(-0.004, 0, -k.z * 0.5 + 0.0152), Vector3(0.0470, k.y + 0.0006, 0.0300), 0.0004, teras)
	for s: float in [-1.0, 1.0]:
		_suora(m, Vector3(0.0085, s * (k.y * 0.5 + 0.00032), -k.z * 0.5 + 0.0160), Vector3(0.0120, 0.0001, 0.0230), musta)
	_suora(m, Vector3(0.0385, 0, k.z * 0.5 - 0.0055), Vector3(0.0040, k.y + 0.0002, 0.0045), _maali(Color(0.02, 0.02, 0.02), 0.8))
	m.sorvi(Vector3(0, -k.y * 0.5 + 0.0004, 0.004), Vector3.DOWN, [Vector2(0.0125, 0), Vector2(0.0125, 0.0006), Vector2(0, 0.0006)], teras, 24)
	m.solmu(n, "Kuori")
	_painokuva(n, "levyke", Vector2(0.0700, 0.0550), Vector3(-0.002, k.y * 0.5 + 0.0002, k.z * 0.5 - 0.0290), Basis(Vector3.RIGHT, -PI / 2.0))
	return n


# --- Koko kone pöydällä --------------------------------------------------------------------------------------------------------

const LEVYKKEEN_PAIKKA := Vector3(-0.400, 0.0018, 0.290)


## Kone paikalleen: näyttö, torni, näppäimistö, matto, hiiri, levyke ja johdot. kuva = ruudun kuva. Metat (dict "osat"):
## naytto, torni, nappaimisto, hiiri, levyke. oma = pelaajan kone (omat aineet, osat liikkuvat).
static func kone(p: Node3D, paikka: Vector3, kuva: Texture2D, mattovari: Color, oma := false) -> Dictionary:
	var n := Node3D.new()
	n.name = "Mikro386"
	n.position = paikka
	if oma:
		n.set_meta("liikkuu", true)  # sisustus.gd yhdista ei sulauta
	p.add_child(n)
	var o := {"juuri": n, "naytto": naytto(kuva), "torni": torni(), "nappaimisto": nappaimisto(), "hiiri": hiiri(), "levyke": levyke()}
	n.add_child(o.naytto)
	n.add_child(o.torni)
	(o.torni as Node3D).position = TORNI
	n.add_child(o.nappaimisto)
	var ma := matto(mattovari)
	ma.position = MATTO
	n.add_child(ma)
	n.add_child(o.hiiri)
	(o.hiiri as Node3D).position = MATTO + Vector3(0, 0.0052, 0)
	n.add_child(o.levyke)
	(o.levyke as Node3D).transform = Transform3D(Basis(Vector3.UP, 0.22), LEVYKKEEN_PAIKKA)
	# Johdot: näppäimistön kierrejohto tornin taakse, näytön johdot, hiiren johto
	var jm := Muoto.new()
	var joh := beige_t()
	var kierre := []
	var r := 0.0056
	kierre.append(Vector3(-0.150, 0.016, 0.232))
	kierre.append(Vector3(-0.166, 0.010, 0.205))
	kierre.append(Vector3(-0.150, 0.008, 0.186))
	for i in 16 * 9 + 1:
		var w := TAU * i / 9.0
		kierre.append(Vector3(-0.135 + i * 0.00092, r + 0.0022 + sin(w) * r, 0.176 + cos(w) * r))
	kierre.append(Vector3(0.012, 0.004, 0.170))
	kierre.append(Vector3(0.075, 0.0030, 0.150))
	kierre.append(Vector3(0.150, 0.0030, 0.080))
	kierre.append(Vector3(0.165, 0.0030, -0.100))
	kierre.append(Vector3(0.110, 0.0030, -0.200))
	kierre.append(Vector3(-0.120, 0.0040, -0.208))
	jm.putki(kierre, 0.0021, joh, 6, 1)
	jm.putki([Vector3(0.02, 0.10, -0.215), Vector3(0.05, 0.03, -0.222), Vector3(0.07, -0.05, -0.240), Vector3(0.07, -0.42, -0.245)], 0.0036, _musta(), 6)
	jm.putki([Vector3(-0.02, 0.10, -0.215), Vector3(-0.09, 0.02, -0.222), Vector3(-0.20, 0.03, -0.226), Vector3(-0.30, 0.10, -0.226)], 0.0040, joh, 6)
	jm.solmu(n, "Johdot")
	o["hiirijohto"] = hiirijohto(n, null, MATTO + Vector3(0, 0.0052, 0))
	n.set_meta("osat", o)
	return o


## Hiiren johto hiiren keulasta pöydän takareunan yli. mi = päivitettävä verkko tai null.
static func hiirijohto(p: Node3D, mi: MeshInstance3D, h: Vector3) -> MeshInstance3D:
	return johto(p, mi, [h + Vector3(0, 0.0098, -0.064), h + Vector3(0.001, 0.0090, -0.080), Vector3(lerpf(h.x, 0.385, 0.5), 0.0065, h.z - 0.118), Vector3(0.372, 0.0032, -0.030), Vector3(0.318, 0.0032, -0.105), Vector3(0.290, 0.0032, -0.180), Vector3(0.285, -0.010, -0.232), Vector3(0.280, -0.40, -0.245)])


## Johdon verkko pisteiden kautta (hiiri matolla tai kädessä).
static func johto(p: Node3D, mi: MeshInstance3D, pisteet: Array) -> MeshInstance3D:
	var m := Muoto.new()
	m.putki(pisteet, 0.0019, beige_t(), 6, 4)
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Hiirijohto"
		p.add_child(mi)
	mi.mesh = m.verkko()
	return mi


## Virta päälle tai pois: kuvaruutu ja merkkivalot.
static func virta(o: Dictionary, on: bool) -> void:
	var la: ShaderMaterial = o.naytto.get_meta("lasi")
	la.set_shader_parameter("paalla", 1.0 if on else 0.0)
	valo(o.naytto.get_meta("valo"), on)
	valo(o.torni.get_meta("virtavalo"), on)
	valo(o.torni.get_meta("luvut"), on)
	valo(o.nappaimisto.get_meta("numlock"), on)
	valo(o.torni.get_meta("levyvalo"), false)
	valo(o.torni.get_meta("asemavalo"), false)


static func valo(m: StandardMaterial3D, on: bool, teho := 1.6) -> void:
	m.emission_enabled = on
	m.emission_energy_multiplier = teho
