extends RefCounted
## Torien myyntitavarat ja kalusteet (V-942): marjat, herneet, perunat, kalat jäissä, vihannekset, leivät, käsityöt, ruukkukukat,
## vaaterekki, raitakatos, kukkaruukku ja penkki. Jokainen astia on yksi verkko, ja tavarat toistetaan MultiMeshillä: pöydällinen
## mansikoita on muutama piirtokutsu. Verkot ja kasat lasketaan kerran ja jaetaan. Lähellä näkyvät yksittäiset marjat häipyvät 30 m:ssä,
## jolloin alle jäävä kumpare riittää. Kuvat: tools/testit/mallikuvat.tscn --malli=tori_mansikka,... Kuvaus: docs/kehitys.md.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Pikku := preload("res://scripts/pikkuesineet.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Kala := preload("res://scripts/kala3d.gd")

const LAAT := Vector3(0.58, 0.11, 0.37)  # myyntilaatikko
const LAHELLE := 30.0

static var _kasat := {}
static var _aineet := {}


## Materiaali, jonka väri tulee MultiMeshin esiintymästä.
static func _vari_mat(karheus: float, kaksi := false) -> StandardMaterial3D:
	var avain := "%.2f/%s" % [karheus, kaksi]
	var m: StandardMaterial3D = Lukko.hae(_aineet, avain)
	if m == null:
		m = StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = karheus
		m.metallic_specular = 0.4
		if kaksi:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		Lukko.aseta(_aineet, avain, m)
	return m


static func _verkko(nimi: String, tee: Callable) -> Mesh:
	var v: Mesh = Lukko.hae(Pikku._verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(Pikku._verkot, nimi, v)
	return v


## Kasa: sama verkko monessa paikassa. tee(rng) palauttaa [[Transform3D, Color], ...] ja lasketaan kerran nimeä kohden.
static func _kasa(n: Node3D, nimi: String, verkko: Mesh, tee: Callable, nakyy := 0.0) -> MultiMeshInstance3D:
	var mm: MultiMesh = Lukko.hae(_kasat, nimi)
	if mm == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(nimi)
		var t: Array = tee.call(rng)
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = verkko
		mm.instance_count = t.size()
		for i in t.size():
			mm.set_instance_transform(i, t[i][0])
			mm.set_instance_color(i, t[i][1])
		Lukko.aseta(_kasat, nimi, mm)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if nakyy > 0.0:
		mi.visibility_range_end = nakyy
		mi.visibility_range_end_margin = 3.0
	n.add_child(mi)
	return mi


static func _kulma(rng: RandomNumberGenerator, kallistus := 1.0) -> Basis:
	return Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-1.0, 1.0) * kallistus) * Basis(Vector3.BACK, rng.randf_range(-1.0, 1.0) * kallistus)


# --- Astiat ----------------------------------------------------------------------------------------------------------------

## Rimalaatikko: pohja, kulmatolpat ja kaksi rimaa joka sivulla.
static func _rimalaatikko(n: Node3D, k := LAAT) -> void:
	Pikku._osa(n, "rimalaatikko%s" % k, func(m: Muoto) -> void:
		var px := Pikku._puu(Color(0.66, 0.50, 0.31), Vector3.RIGHT, 1.0, 0.85)
		var pz := Pikku._puu(Color(0.66, 0.50, 0.31), Vector3.BACK, 2.0, 0.85)
		var py := Pikku._puu(Color(0.55, 0.41, 0.25), Vector3.UP, 3.0, 0.85)
		_pala(m, Vector3(0, 0.005, 0), Vector3(k.x - 0.01, 0.008, k.z - 0.01), px)
		for s: float in [-1.0, 1.0]:
			for y: float in [0.24, 0.76]:
				_pala(m, Vector3(0, k.y * y, s * (k.z / 2.0 - 0.004)), Vector3(k.x, k.y * 0.40, 0.007), px)
				_pala(m, Vector3(s * (k.x / 2.0 - 0.004), k.y * y, 0), Vector3(0.007, k.y * 0.40, k.z - 0.014), pz)
			for sz: float in [-1.0, 1.0]:
				_pala(m, Vector3(s * (k.x / 2.0 - 0.018), k.y * 0.54, sz * (k.z / 2.0 - 0.018)), Vector3(0.020, k.y * 1.08, 0.020), py))


static func _pala(m: Muoto, p: Vector3, k: Vector3, mat: Material) -> void:
	var r := []
	for y: float in [-0.5, 0.5]:
		r.append(PackedVector3Array([p + k * Vector3(0.5, y, -0.5), p + k * Vector3(-0.5, y, -0.5), p + k * Vector3(-0.5, y, 0.5), p + k * Vector3(0.5, y, 0.5)]))
	m.loft(r, mat, true, 30.0)


## Kumpare laatikon sisään: korkeus reunalla y0 ja keskellä y0 + h, pinnassa karkeutta r.
static func _kumpu(m: Muoto, mat: Material, lev: float, syv: float, y0: float, h: float, r := 0.0, nx := 18, nz := 12, kesk := Vector3.ZERO) -> void:
	var g := []
	for j in nz + 1:
		var rivi := PackedVector3Array()
		for i in nx + 1:
			var u := 2.0 * i / nx - 1.0
			var v := 2.0 * j / nz - 1.0
			var y := y0 + h * (1.0 - pow(absf(u), 2.4)) * (1.0 - pow(absf(v), 2.4)) + r * sin(i * 12.9 + j * 78.2) * cos(i * 39.3 - j * 11.1)
			rivi.append(kesk + Vector3(u * lev / 2.0, y, v * syv / 2.0))
		g.append(rivi)
	m.avoin(g, mat, Vector3.UP, 80.0)


# --- Marjat ja herneet -----------------------------------------------------------------------------------------------------

static func _mansikka() -> Mesh:
	return _verkko("tori_mansikka", func(m: Muoto) -> void:
		m.sorvi(Vector3.ZERO, Vector3.DOWN, [Vector2(0, -0.0135), Vector2(0.0090, -0.0145), Vector2(0.0142, -0.0100), Vector2(0.0150, -0.0040), Vector2(0.0128, 0.0060), Vector2(0.0086, 0.0160), Vector2(0.0036, 0.0232), Vector2(0, 0.0245)], _vari_mat(0.30), 9, 80.0)
		var vih := Pikku._kaksipuolinen(Color(0.16, 0.34, 0.09), 0.6)
		var o := m._pinta(vih)
		for k in 6:
			var a := k * TAU / 6.0
			var d := Vector3(cos(a), 0, sin(a))
			var s := Vector3(-sin(a), 0, cos(a)) * 0.0024
			var kk := Vector3(0, 0.0145, 0)
			var kt := kk + d * 0.0055 + Vector3(0, 0.0014, 0)
			Muoto._kolmio(o, kk, kt + s, kt - s, Vector3.UP, Vector3.UP, Vector3.UP)
			Muoto._kolmio(o, kt + s, kt + d * 0.0058 + Vector3(0, -0.003 if k % 2 == 0 else 0.004, 0), kt - s, Vector3.UP, Vector3.UP, Vector3.UP)
		m.tanko(Vector3(0, 0.012, 0), Vector3(0.002, 0.024, 0.001), 0.0011, vih, -1.0, 4))


## Kahdeksan pahvirasiaa mansikoita matalassa pahvilaatikossa.
static func _mansikat(n: Node3D) -> void:
	var paikat := []
	for i in 4:
		for j in 2:
			paikat.append(Vector3((i - 1.5) * 0.139, 0.008, (j - 0.5) * 0.176))
	Pikku._osa(n, "tori_rasiat", func(m: Muoto) -> void:
		var pahvi := Pikku._maali(Color(0.66, 0.55, 0.39), 0.95)
		var valko := Pikku._maali(Color(0.83, 0.81, 0.75), 0.85)
		var puna := Pikku._maali(Color(0.30, 0.012, 0.015), 0.6)
		_pala(m, Vector3(0, 0.004, 0), Vector3(0.575, 0.007, 0.372), pahvi)
		for s: float in [-1.0, 1.0]:
			_pala(m, Vector3(0, 0.034, s * 0.184), Vector3(0.575, 0.062, 0.005), pahvi)
			_pala(m, Vector3(s * 0.285, 0.034, 0), Vector3(0.005, 0.062, 0.365), pahvi)
		for p: Vector3 in paikat:
			for s: float in [-1.0, 1.0]:
				_pala(m, p + Vector3(0, 0.040, s * 0.083), Vector3(0.130, 0.080, 0.0025), valko)
				_pala(m, p + Vector3(s * 0.064, 0.040, 0), Vector3(0.0025, 0.080, 0.164), valko)
			_kumpu(m, puna, 0.126, 0.162, 0.066, 0.020, 0.004, 8, 9, p))
	_kasa(n, "tori_mansikat", _mansikka(), func(rng: RandomNumberGenerator) -> Array:
		var t := []
		for p: Vector3 in paikat:
			for k in 17:
				var u := ((k % 4) - 1.5) / 1.5 if k < 12 else rng.randf_range(-0.5, 0.5)
				var v := (floorf(k / 4.0) - 1.0) if k < 12 else rng.randf_range(-0.6, 0.6)
				var q := p + Vector3(u * 0.046 + rng.randf_range(-0.004, 0.004), 0.077 + (0.020 if k >= 12 else 0.0) + 0.008 * (1.0 - u * u), v * 0.054 + rng.randf_range(-0.006, 0.006))
				# Suurin osa makaa kyljellään tai kärki ylöspäin, joten punainen kartio näkyy verhiötä enemmän.
				var kaato := rng.randf_range(1.25, 2.9)
				t.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, kaato) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.88, 1.18)), q), Color(0.80, 0.05, 0.07).lerp(Color(0.62, 0.02, 0.05), rng.randf())])
		return t, LAHELLE)


static func _marjat(n: Node3D, laji: String) -> void:
	_rimalaatikko(n)
	Pikku._osa(n, "tori_" + laji, func(m: Muoto) -> void:
		var pa: Dictionary = {"mustikka": {"vari": Color(0.115, 0.125, 0.27), "toinen": Color(0.33, 0.39, 0.60), "koko": 0.0120, "karheus": 0.6, "napa": 1.0},
			"puolukka": {"vari": Color(0.72, 0.03, 0.06), "toinen": Color(0.90, 0.20, 0.16), "koko": 0.0098, "karheus": 0.22, "napa": 0.35}}[laji]
		var kasa := B.shader_mat("res://shaders/marjakasa.gdshader", pa)
		var liina := Pikku._maali(Color(0.80, 0.80, 0.76), 0.95)
		_kumpu(m, liina, LAAT.x - 0.016, LAAT.z - 0.016, 0.092, 0.0, 0.0015, 26, 18)
		_kumpu(m, kasa, LAAT.x - 0.045, LAAT.z - 0.045, 0.080, 0.072, 0.0, 26, 18)
		# Litran mitta kasan päällä: peltinen kauha marjoja täynnä.
		var pelti := Pikku._metalli(Color(0.70, 0.71, 0.73), 0.3)
		m.tf = Transform3D(Basis(Vector3.BACK, 0.10), Vector3(0.13, 0.128, 0.02))
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.050, 0), Vector2(0.052, 0.004), Vector2(0.052, 0.112), Vector2(0.054, 0.114), Vector2(0.052, 0.116), Vector2(0.050, 0.114), Vector2(0.050, 0.104), Vector2(0, 0.104)], pelti, 24, 30.0)
		m.putki([Vector3(0.050, 0.095, 0), Vector3(0.082, 0.088, 0), Vector3(0.084, 0.045, 0), Vector3(0.051, 0.030, 0)], 0.004, pelti, 8, 4)
		_kumpu(m, kasa, 0.082, 0.082, 0.103, 0.022, 0.0, 10, 10)
		m.tf = Transform3D.IDENTITY)


static func _herneet(n: Node3D) -> void:
	_rimalaatikko(n)
	var palko := _verkko("tori_palko", func(m: Muoto) -> void:
		var r := []
		for i in 9:
			var t := i / 8.0
			var x := (t - 0.5) * 0.082
			var w := 0.0066 * pow(sin(PI * clampf(t, 0.03, 0.97)), 0.5)
			r.append(Muoto.soikio(Vector3(x, -0.006 * sin(PI * t), 0), Vector3(0, w * (1.0 + 0.10 * sin(t * 38.0)), 0), Vector3(0, 0, w * 0.72), 6))
		m.loft(r, _vari_mat(0.45), true, 70.0)
		m.tanko(Vector3(-0.041, 0, 0), Vector3(-0.049, 0.004, 0), 0.0012, _vari_mat(0.45), 0.0008, 4))
	Pikku._osa(n, "tori_hernekumpu", func(m: Muoto) -> void: _kumpu(m, Pikku._maali(Color(0.17, 0.32, 0.075), 0.8), LAAT.x - 0.02, LAAT.z - 0.02, 0.085, 0.045, 0.006))
	_kasa(n, "tori_herneet", palko, func(rng: RandomNumberGenerator) -> Array:
		var t := []
		for k in 260:
			var u := rng.randf_range(-1.0, 1.0)
			var v := rng.randf_range(-1.0, 1.0)
			var y := 0.092 + 0.050 * (1.0 - u * u) * (1.0 - v * v) + rng.randf_range(0.0, 0.012)
			t.append([Transform3D(_kulma(rng, 0.25), Vector3(u * 0.245, y, v * 0.145)), Color(0.34, 0.60, 0.17).lerp(Color(0.52, 0.72, 0.27), rng.randf())])
		return t, LAHELLE)


# --- Perunat, kalat ja vihannekset -------------------------------------------------------------------------------------------

static func _peruna() -> Mesh:
	return _verkko("tori_peruna", func(m: Muoto) -> void:
		var r := []
		for i in 8:
			var t := i / 7.0
			var x := -cos(t * PI) * 0.036
			var w := maxf(sin(t * PI), 0.10)
			r.append(Muoto.soikio(Vector3(x, 0.003 * sin(t * 5.0), 0.002 * cos(t * 7.0)), Vector3(0, 0.0235 * w * (1.0 + 0.07 * sin(t * 9.0)), 0), Vector3(0, 0, 0.0265 * w), 9))
		m.loft(r, _vari_mat(0.85), true, 80.0))


static func _perunavari(rng: RandomNumberGenerator) -> Color:
	return Color(0.70, 0.55, 0.33).lerp(Color(0.50, 0.35, 0.19), rng.randf())


## Pärekori uusia perunoita: pyöreä suu, punottu kylki, vanne ja kaksi sankaa.
static func _perunakori(n: Node3D) -> void:
	Pikku._osa(n, "tori_perunakori", func(m: Muoto) -> void:
		var punos := B.shader_mat("res://shaders/punos.gdshader", {"sade": 0.185, "pare": 0.030})
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0.0), Vector2(0.140, 0.0), Vector2(0.158, 0.012), Vector2(0.182, 0.17), Vector2(0.176, 0.17), Vector2(0.153, 0.016), Vector2(0, 0.012)], punos, 28, 35.0)
		var vanne := Pikku._puu(Color(0.50, 0.35, 0.19), Vector3.RIGHT, 1.0, 0.7)
		var ring := []
		for k in 24:
			var a := k * TAU / 24.0
			ring.append(Vector3(cos(a) * 0.181, 0.172, sin(a) * 0.181))
		m.putki(ring, 0.008, vanne, 7, 1, true)
		for s: float in [-1.0, 1.0]:
			m.putki([Vector3(s * 0.176, 0.150, -0.045), Vector3(s * 0.196, 0.205, -0.036), Vector3(s * 0.200, 0.222, 0), Vector3(s * 0.196, 0.205, 0.036), Vector3(s * 0.176, 0.150, 0.045)], 0.0065, vanne, 7, 4)
		m.sorvi(Vector3(0, 0.12, 0), Vector3.UP, [Vector2(0.172, 0.0), Vector2(0.13, 0.055), Vector2(0.06, 0.085), Vector2(0, 0.09)], Pikku._maali(Color(0.20, 0.13, 0.07), 0.95), 16, 80.0))
	_kasa(n, "tori_perunat", _peruna(), func(rng: RandomNumberGenerator) -> Array:
		var t := []
		for k in 62:
			var r := sqrt((k + 0.5) / 62.0)
			var a := k * 2.39996
			t.append([Transform3D(_kulma(rng, 0.7) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.75, 1.1)), Vector3(cos(a) * r * 0.150, 0.168 + 0.070 * (1.0 - r * r) + rng.randf_range(-0.006, 0.006), sin(a) * r * 0.150)), _perunavari(rng)])
		return t, LAHELLE)


## Juuttisäkki maassa, suu käärittynä auki ja perunat näkyvissä. Juuri maassa, 62 cm.
static func perunasakki() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_sakki", func(m: Muoto) -> void:
		var juutti := B.shader_mat("res://shaders/punos.gdshader", {"sade": 0.22, "pare": 0.007, "vari": Color(0.60, 0.47, 0.29)})
		var renkaat := []
		for q: Array in [[0.0, 0.17], [0.012, 0.205], [0.08, 0.232], [0.22, 0.240], [0.36, 0.225], [0.46, 0.205], [0.545, 0.196], [0.575, 0.205], [0.590, 0.216], [0.580, 0.228], [0.545, 0.230], [0.500, 0.222]]:
			var rr := PackedVector3Array()
			for k in 30:
				var a := -k * TAU / 30.0
				var w := 1.0 + 0.030 * sin(a * 5.0 + float(q[0]) * 9.0) + 0.018 * sin(a * 11.0 - float(q[0]) * 21.0)
				rr.append(Vector3(cos(a) * float(q[1]) * w, float(q[0]) + 0.010 * sin(a * 4.0) * smoothstep(0.4, 0.6, float(q[0])), sin(a) * float(q[1]) * w * 0.92))
			renkaat.append(rr)
		m.hila(renkaat, juutti, false, 70.0)
		m.sorvi(Vector3(0, 0.48, 0), Vector3.UP, [Vector2(0.200, 0.0), Vector2(0.12, 0.040), Vector2(0, 0.05)], Pikku._maali(Color(0.20, 0.13, 0.07), 0.95), 16, 80.0))
	_kasa(n, "tori_sakkiperunat", _peruna(), func(rng: RandomNumberGenerator) -> Array:
		var t := []
		for k in 44:
			var r := sqrt((k + 0.5) / 44.0)
			var a := k * 2.39996
			t.append([Transform3D(_kulma(rng, 0.7), Vector3(cos(a) * r * 0.165, 0.530 + 0.030 * (1.0 - r * r) + rng.randf_range(-0.008, 0.008), sin(a) * r * 0.150)), _perunavari(rng)])
		return t, LAHELLE)
	return n


## Styroksilaatikko jäämurskaa, päällä kaloja: 0 = muikkuja riveissä, 1 = ahvenia, 2 = haukia ja lahna.
static func _kalat(n: Node3D, k: int) -> void:
	Pikku._osa(n, "tori_styroksi", func(m: Muoto) -> void:
		var styroksi := Pikku._maali(Color(0.88, 0.89, 0.90), 0.9)
		_pala(m, Vector3(0, 0.012, 0), Vector3(LAAT.x, 0.024, LAAT.z), styroksi)
		for s: float in [-1.0, 1.0]:
			_pala(m, Vector3(0, 0.062, s * (LAAT.z / 2.0 - 0.012)), Vector3(LAAT.x, 0.10, 0.024), styroksi)
			_pala(m, Vector3(s * (LAAT.x / 2.0 - 0.012), 0.062, 0), Vector3(0.024, 0.10, LAAT.z - 0.046), styroksi)
		_kumpu(m, Pikku._maali(Color(0.44, 0.58, 0.67), 0.12), LAAT.x - 0.046, LAAT.z - 0.046, 0.068, 0.010, 0.006, 44, 28))
	var jaa := _verkko("tori_jaa", func(m: Muoto) -> void:
		m.loft([Muoto.soikio(Vector3(0, -0.006, 0), Vector3(0.008, 0, 0), Vector3(0, 0, -0.006), 5), Muoto.soikio(Vector3(0.001, 0.005, 0), Vector3(0.006, 0, 0.001), Vector3(0, 0, -0.008), 5)], _vari_mat(0.06), true, 10.0))
	_kasa(n, "tori_jaat", jaa, func(rng: RandomNumberGenerator) -> Array:
		var t := []
		for i in 210:
			t.append([Transform3D(_kulma(rng, 3.0) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.5)), Vector3(rng.randf_range(-0.255, 0.255), 0.079 + rng.randf_range(-0.003, 0.006), rng.randf_range(-0.150, 0.150))), Color(0.80, 0.89, 0.94).lerp(Color(0.50, 0.66, 0.76), rng.randf())])
		return t, LAHELLE)
	for q: Array in [[["muikku", 0.165, 2, 9]], [["ahven", 0.25, 1, 5]], [["hauki", 0.44, 1, 2], ["lahna", 0.33, 1, 1]]][k % 3]:
		var laji: String = q[0]
		var pit: float = q[1]
		var malli: MeshInstance3D = Kala.kevyt(laji, pit)
		var ainoa := malli.material_override
		var mi := _kasa(n, "tori_%s" % laji, malli.mesh, func(rng: RandomNumberGenerator) -> Array:
			var t := []
			for r in int(q[2]):
				for i in int(q[3]):
					var kylki := Basis(Vector3.BACK, PI / 2.0 + rng.randf_range(-0.12, 0.12))  # kyljellään jäiden päällä
					var p := Vector3((i - (int(q[3]) - 1) / 2.0) * (0.50 / int(q[3])), 0.089, (r - (int(q[2]) - 1) / 2.0) * 0.160)
					var suunta := Basis(Vector3.UP, rng.randf_range(-0.10, 0.10) + 0.12)
					if laji in ["hauki", "lahna"]:  # pitkät kalat laatikon suuntaan
						suunta = Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.08, 0.08))
						p = Vector3(0.012 - 0.03 * i, 0.098, -0.105 + i * 0.080) if laji == "hauki" else Vector3(0.02, 0.096, 0.085)
					t.append([Transform3D(suunta * kylki * Basis.from_scale(Vector3.ONE * rng.randf_range(0.93, 1.05)), p), Color.WHITE])
			return t)
		if ainoa != null:
			mi.material_override = ainoa
		malli.free()


static func _vihannekset(n: Node3D, k: int) -> void:
	_rimalaatikko(n)
	match k % 3:
		0:  # porkkananippuja naatteineen
			var porkkana := _verkko("tori_porkkana", func(m: Muoto) -> void:
				m.sorvi(Vector3(-0.075, 0, 0), Vector3.RIGHT, [Vector2(0, 0), Vector2(0.0025, 0.002), Vector2(0.0085, 0.050), Vector2(0.0125, 0.110), Vector2(0.0138, 0.140), Vector2(0.0105, 0.149), Vector2(0, 0.150)], _vari_mat(0.55), 8, 70.0))
			var naatti := _verkko("tori_naatti", func(m: Muoto) -> void:
				var v := Pikku._kaksipuolinen(Color(0.24, 0.46, 0.13), 0.7)
				for j in 5:
					var d := Vector3(1.0, 0.25 + 0.12 * (j % 3), (j - 2) * 0.22).normalized()
					Pikku._lehti(m, Vector3(0.0, 0, 0), d, 0.13 + 0.02 * (j % 2), 0.011, v))
			_kasa(n, "tori_porkkanat", porkkana, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for i in 54:
					var nippu := i / 9
					var b := Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.10, 0.10)) * Basis(Vector3.BACK, 0.10)
					t.append([Transform3D(b, Vector3(-0.225 + nippu * 0.09 + ((i % 3) - 1) * 0.024, 0.055 + ((i % 9) / 3) * 0.024, 0.055 + rng.randf_range(-0.008, 0.008))), Color(0.95, 0.47, 0.09).lerp(Color(0.83, 0.34, 0.05), rng.randf())])
				return t)
			_kasa(n, "tori_naatit", naatti, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for i in 30:
					t.append([Transform3D(Basis(Vector3.UP, PI / 2.0 + rng.randf_range(-0.35, 0.35)) * Basis(Vector3.BACK, rng.randf_range(0.0, 0.5)), Vector3(-0.225 + (i / 5) * 0.09 + rng.randf_range(-0.02, 0.02), 0.085 + rng.randf_range(0.0, 0.03), -0.020)), Color.WHITE])
				return t)
		1:  # salaatinkeriä
			var kera := _verkko("tori_kera", func(m: Muoto) -> void:
				for kerros: Array in [[8, 0.078, 0.052, 0.30, Color(0.20, 0.42, 0.09)], [7, 0.060, 0.072, 0.62, Color(0.33, 0.54, 0.15)], [5, 0.040, 0.082, 0.95, Color(0.50, 0.66, 0.26)]]:
					var mat := Pikku._kaksipuolinen(kerros[4], 0.6)
					for j in int(kerros[0]):
						var a := j * TAU / float(kerros[0]) + float(kerros[3])
						var g := []
						for iv in 6:
							var v := iv / 5.0
							var rivi := PackedVector3Array()
							for iu in 7:
								var u := iu / 3.0 - 1.0
								var aa := a + u * 0.62 * (0.5 + 0.5 * sin(v * PI * 0.72))
								var rad := lerpf(0.012, kerros[1], pow(v, 0.62)) - 0.012 * v * v * float(kerros[3]) * 2.0 + 0.0045 * sin(u * 7.0 + j) * v * v
								rivi.append(Vector3(cos(aa) * rad, float(kerros[2]) * pow(v, 1.35) + 0.005 * cos(u * 9.0 + j) * v * v, sin(aa) * rad))
							g.append(rivi)
						m.avoin(g, mat, Vector3(cos(a), 0.2, sin(a)), 80.0)
				m.sorvi(Vector3(0, 0.0, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.030, 0.008), Vector2(0.042, 0.04), Vector2(0.030, 0.070), Vector2(0, 0.082)], Pikku._maali(Color(0.52, 0.68, 0.30), 0.6), 14, 80.0))
			_kasa(n, "tori_kerat", kera, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for i in 6:
					t.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), Vector3((i % 3 - 1) * 0.175, 0.045, (i / 3 - 0.5) * 0.165)), Color.WHITE])
				return t)
		2:  # tomaatteja
			var tomaatti := _verkko("tori_tomaatti", func(m: Muoto) -> void:
				m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, -0.026), Vector2(0.018, -0.024), Vector2(0.031, -0.010), Vector2(0.033, 0.004), Vector2(0.026, 0.019), Vector2(0.012, 0.025), Vector2(0, 0.021)], _vari_mat(0.18), 12, 80.0)
				var v := Pikku._kaksipuolinen(Color(0.12, 0.29, 0.07), 0.6)
				for j in 5:
					var a := j * TAU / 5.0
					Pikku._lehti(m, Vector3(0, 0.0225, 0), Vector3(cos(a), 0.12, sin(a)).normalized(), 0.021, 0.0030, v)
				m.tanko(Vector3(0, 0.021, 0), Vector3(0.002, 0.032, 0), 0.0016, v, -1.0, 5))
			_kasa(n, "tori_tomaatit", tomaatti, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for kerros in 2:
					for i in 8 - kerros:
						for j in 5 - kerros:
							t.append([Transform3D(_kulma(rng, 0.45), Vector3((i - (7 - kerros) / 2.0) * 0.068, 0.062 + kerros * 0.046, (j - (4 - kerros) / 2.0) * 0.068) + Vector3(rng.randf_range(-0.003, 0.003), 0, rng.randf_range(-0.003, 0.003))), Color(0.84, 0.10, 0.05).lerp(Color(0.90, 0.27, 0.08), rng.randf())])
				return t)


# --- Leivät ja käsityöt ----------------------------------------------------------------------------------------------------

## Leipiä liinan päällä tarjottimella: 0 = ruisreikäleipiä pinoissa, 1 = limppuja, 2 = karjalanpiirakoita.
static func _leivat(n: Node3D, k: int) -> void:
	Pikku._osa(n, "tori_leipaliina", func(m: Muoto) -> void:
		_pala(m, Vector3(0, 0.006, 0), Vector3(LAAT.x, 0.012, LAAT.z), Pikku._puu(Color(0.62, 0.45, 0.26), Vector3.RIGHT, 4.0, 0.8))
		_kumpu(m, Pikku._maali(Color(0.86, 0.85, 0.80), 0.95), LAAT.x - 0.03, LAAT.z - 0.03, 0.0135, 0.0, 0.0010, 24, 16)
		for s: float in [-1.0, 1.0]:
			_pala(m, Vector3(0, 0.0152, s * 0.150), Vector3(LAAT.x - 0.036, 0.0010, 0.009), Pikku._maali(Color(0.60, 0.08, 0.07), 0.95)))
	match k % 3:
		0:
			var reika := _verkko("tori_reikaleipa", func(m: Muoto) -> void:
				var kuori := Pikku._maali(Color(0.25, 0.135, 0.065), 0.9)
				var jauho := Pikku._maali(Color(0.40, 0.27, 0.165), 0.98)
				m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.024, 0.002), Vector2(0.060, 0.0), Vector2(0.122, 0.003), Vector2(0.131, 0.012), Vector2(0.126, 0.021)], kuori, 32, 60.0)
				m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.126, 0.021), Vector2(0.095, 0.0265), Vector2(0.050, 0.026), Vector2(0.027, 0.021)], jauho, 32, 60.0)
				m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0.027, 0.021), Vector2(0.023, 0.012), Vector2(0.024, 0.002)], kuori, 32, 60.0)
				var tumma := Pikku._maali(Color(0.10, 0.055, 0.03), 0.95)
				for i in 34:  # haarukan pistot
					var a := i * 2.39996
					var r := 0.040 + 0.076 * sqrt((i + 0.5) / 34.0)
					m.sorvi(Vector3(cos(a) * r, 0.0215 + 0.0052 * (1.0 - pow(absf(r - 0.075) / 0.052, 2.0)), sin(a) * r), Vector3.UP, [Vector2(0, 0), Vector2(0.0024, 0.0004), Vector2(0, 0.0007)], tumma, 6))
			_kasa(n, "tori_reikaleivat", reika, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for i in 11:
					var pino := i % 2
					t.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3((pino - 0.5) * 0.285 + rng.randf_range(-0.008, 0.008), 0.015 + (i / 2) * 0.0255, rng.randf_range(-0.012, 0.012))), Color.WHITE])
				return t)
		1:
			var limppu := _verkko("tori_limppu", func(m: Muoto) -> void:
				var kuori := Pikku._maali(Color(0.32, 0.155, 0.055), 0.55)
				var viilto := Pikku._maali(Color(0.62, 0.42, 0.22), 0.9)
				m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.072, 0.0), Vector2(0.086, 0.014), Vector2(0.084, 0.034), Vector2(0.066, 0.056), Vector2(0.036, 0.069), Vector2(0, 0.073)], kuori, 24, 80.0)
				for j in 3:
					var x := (j - 1) * 0.034
					var p := []
					for i in 7:
						var z := (i / 6.0 - 0.5) * 0.098 * (1.0 if j == 1 else 0.82)
						var r := Vector2(x, z).length()
						var y := 0.073 * sqrt(maxf(1.0 - pow(r / 0.0885, 2.2), 0.0)) + 0.0006
						p.append(Muoto.soikio(Vector3(x, y, z), Vector3(0.0048 * sin(PI * (i + 0.4) / 6.8) + 0.0005, 0, 0), Vector3(0, 0.0014, 0), 8))
					m.loft(p, viilto, true, 80.0))
			_kasa(n, "tori_limput", limppu, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for i in 6:
					t.append([Transform3D(Basis(Vector3.UP, 0.5 + rng.randf_range(-0.3, 0.3)), Vector3((i % 3 - 1) * 0.180, 0.014, (i / 3 - 0.5) * 0.172)), Color.WHITE])
				return t)
		2:
			var piirakka := _verkko("tori_piirakka", func(m: Muoto) -> void:
				var ruis := Pikku._maali(Color(0.36, 0.21, 0.10), 0.85)
				var riisi := Pikku._maali(Color(0.86, 0.72, 0.42), 0.6)
				var n2 := 40
				var ulko := PackedVector3Array()
				var harja := PackedVector3Array()
				var sisa := PackedVector3Array()
				var pohja := PackedVector3Array()
				for i in n2:
					var a := -i * TAU / n2
					var ryp := 0.5 + 0.5 * sin(a * 20.0)
					var s := Vector3(cos(a) * 0.056, 0, sin(a) * 0.036)
					pohja.append(s * 0.90)
					ulko.append(s * (1.0 + 0.04 * ryp) + Vector3(0, 0.007, 0))
					harja.append(s * (0.86 + 0.05 * ryp) + Vector3(0, 0.0165 + 0.0025 * ryp, 0))
					sisa.append(s * (0.70 + 0.05 * ryp) + Vector3(0, 0.0125, 0))
				m.loft([pohja, ulko, harja, sisa], ruis, false, 60.0)
				m.kansi(pohja, Vector3.DOWN, ruis)
				_soikea_kumpu(m, riisi, 0.043, 0.028, 0.0115, 0.0055))
			_kasa(n, "tori_piirakat", piirakka, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				for kerros in 2:
					for i in 4 - kerros:
						for j in 4 - kerros:
							t.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.14, 0.14)) * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3((i - (3 - kerros) / 2.0) * 0.126, 0.0145 + kerros * 0.018, (j - (3 - kerros) / 2.0) * 0.083)), Color.WHITE])
				return t)


static func _soikea_kumpu(m: Muoto, mat: Material, a: float, b: float, y0: float, h: float) -> void:
	var r := []
	for i in 5:
		var t := 1.0 - i / 4.0
		var q := PackedVector3Array()
		for k in 20:
			var an := -k * TAU / 20.0
			q.append(Vector3(cos(an) * a * t, y0 + h * (1.0 - t * t) + 0.0006 * sin(k * 2.7 + i * 4.0) * (1.0 if i > 0 else 0.0), sin(an) * b * t))
		r.append(q)
	m.loft(r, mat, false, 80.0)


## Käsitöitä: 0 = villasukkapareja, 1 = lapasia, 2 = räsymattorullia.
static func _kasityot(n: Node3D, k: int) -> void:
	match k % 3:
		0, 1:
			var sukka := k % 3 == 0
			# Siluetti levynä makuulla: [piiri, väri (null = esiintymän väri)].
			var tee := func(m: Muoto) -> void:
				m.tf = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)  # levyn paksuus (x) ylös
				var oma := _vari_mat(0.98)
				var valko := Pikku._maali(Color(0.80, 0.78, 0.72), 0.98)
				if sukka:
					m.levy(Muoto.pyorista([[Vector2(-0.045, -0.15), 0.01], [Vector2(0.045, -0.15), 0.01], [Vector2(0.044, 0.02), 0.03], [Vector2(0.125, 0.075), 0.045], [Vector2(0.105, 0.150), 0.040], [Vector2(-0.040, 0.105), 0.055]], 0.02, 4), 0.0085, 0.007, oma, 0.0095)
					for r in 3:  # varren raidat
						m.levy(Muoto.pyorista([Vector2(-0.0462, -0.105 + r * 0.030), Vector2(0.0462, -0.105 + r * 0.030), Vector2(0.0458, -0.092 + r * 0.030), Vector2(-0.0458, -0.092 + r * 0.030)], 0.002, 2), 0.0094, 0.0010, valko, 0.0095)
					m.levy(Muoto.pyorista([[Vector2(0.090, 0.0545), 0.004], [Vector2(0.127, 0.077), 0.045], [Vector2(0.106, 0.152), 0.040], [Vector2(0.062, 0.139), 0.004]], 0.01, 4), 0.0094, 0.0012, valko, 0.0095)  # kärki
				else:
					m.levy(Muoto.pyorista([[Vector2(-0.040, -0.12), 0.008], [Vector2(0.040, -0.12), 0.008], [Vector2(0.043, -0.03), 0.02], [Vector2(0.044, 0.075), 0.04], [Vector2(0.0, 0.130), 0.030], [Vector2(-0.044, 0.075), 0.04], [Vector2(-0.043, -0.03), 0.02]], 0.02, 4), 0.0085, 0.007, oma, 0.0095)
					m.levy(Muoto.pyorista([[Vector2(0.030, -0.045), 0.01], [Vector2(0.066, -0.010), 0.012], [Vector2(0.076, 0.040), 0.013], [Vector2(0.054, 0.044), 0.011], [Vector2(0.034, 0.010), 0.01]], 0.01, 4), 0.0070, 0.006, oma, 0.0085)
					for r in 4:
						m.levy(Muoto.pyorista([Vector2(-0.0425, -0.112 + r * 0.018), Vector2(0.0425, -0.112 + r * 0.018), Vector2(0.0425, -0.105 + r * 0.018), Vector2(-0.0425, -0.105 + r * 0.018)], 0.002, 2), 0.0094, 0.0010, valko, 0.0095)
					for r in 5:  # neulottu tähtikuvio kämmenselässä
						for s in 3:
							var c := Vector2((s - 1) * 0.022 + (0.011 if r % 2 == 1 else 0.0), -0.005 + r * 0.019)
							if absf(c.x) < 0.030:
								m.levy(PackedVector2Array([c + Vector2(0, -0.007), c + Vector2(0.006, 0), c + Vector2(0, 0.007), c + Vector2(-0.006, 0)]), 0.0090, 0.001, valko, 0.0098, 2)
				m.tf = Transform3D.IDENTITY
			var v := _verkko("tori_sukka" if sukka else "tori_lapanen", tee)
			_kasa(n, "tori_sukat" if sukka else "tori_lapaset", v, func(rng: RandomNumberGenerator) -> Array:
				var t := []
				var varit := [Color(0.62, 0.11, 0.10), Color(0.17, 0.25, 0.45), Color(0.42, 0.41, 0.39), Color(0.13, 0.33, 0.22), Color(0.60, 0.40, 0.16)]
				# Varsi asiakkaaseen päin, parit vierekkäin niin, etteivät ne osu toisiinsa; toinen kerros ensimmäisen päällä.
				var maara := 3 if sukka else 4
				for kerros in 2:
					for i in maara - kerros:
						var c: Color = varit[(i + kerros * 3 + (0 if sukka else 2)) % 5]
						var p := Vector3((i - (maara - 1 - kerros) / 2.0) * (0.186 if sukka else 0.140) - (0.038 if sukka else 0.012), kerros * 0.0385, 0.0)
						for h in 2:  # pari päällekkäin, päällimmäinen hieman sivussa
							t.append([Transform3D(Basis(Vector3.UP, -PI / 2.0 + rng.randf_range(-0.03, 0.03) + 0.05 * h), p + Vector3(0.004 * h, h * 0.0190, 0.006 * h)), c])
				return t)
		2:
			Pikku._osa(n, "tori_rasymatot", func(m: Muoto) -> void:
				var raidat := [Color(0.20, 0.28, 0.45), Color(0.62, 0.56, 0.44), Color(0.52, 0.12, 0.11), Color(0.62, 0.56, 0.44), Color(0.15, 0.30, 0.20), Color(0.70, 0.47, 0.16)]
				for q: Array in [[Vector3(0, 0.055, -0.095), 0.055, 0], [Vector3(0, 0.055, 0.035), 0.055, 2], [Vector3(0.01, 0.146, -0.030), 0.052, 4]]:
					var c: Vector3 = q[0]
					var x := -0.27
					var i := int(q[2])
					while x < 0.27:
						var w := minf([0.035, 0.018, 0.026, 0.050, 0.014][i % 5], 0.27 - x)
						var r: float = q[1] * (1.0 + 0.02 * sin(i * 3.1))
						m.loft([Muoto.soikio(c + Vector3(x, 0, 0), Vector3(0, r * 0.97, 0), Vector3(0, 0, r), 20), Muoto.soikio(c + Vector3(x + w * 0.5, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r * 1.02), 20), Muoto.soikio(c + Vector3(x + w, 0, 0), Vector3(0, r * 0.97, 0), Vector3(0, 0, r), 20)], Pikku._maali(raidat[i % 6], 0.98), false, 60.0)
						x += w
						i += 1
					for s: float in [-1.0, 1.0]:  # päissä rullan kierre
						m.kansi(Muoto.soikio(c + Vector3(s * 0.27, 0, 0), Vector3(0, float(q[1]) * 0.97, 0), Vector3(0, 0, q[1]), 20), Vector3(s, 0, 0), Pikku._maali(Color(0.40, 0.35, 0.27), 0.98))
						var kierre := []
						for j in 40:
							var a := j * 0.42
							var r := 0.005 + float(q[1]) * 0.90 * j / 39.0
							kierre.append(c + Vector3(s * 0.2712, cos(a) * r, sin(a) * r))
						m.putki(kierre, 0.0016, Pikku._maali(Color(0.12, 0.10, 0.08), 0.98), 4, 1)
					for s: float in [-0.13, 0.13]:  # naru rullan ympärillä
						var naru := []
						for j in 16:
							var a := j * TAU / 16.0
							naru.append(c + Vector3(s, cos(a) * float(q[1]) * 1.03, sin(a) * float(q[1]) * 1.05))
						m.putki(naru, 0.0022, Pikku._maali(Color(0.75, 0.68, 0.52), 0.95), 5, 1, true))


## Yksi myyntipaikka pöydällä: laji ja järjestysnumero k. Juuri pöydän pinnassa, noin 58 x 37 cm.
static func tavara(laji: String, k: int) -> Node3D:
	var n := Node3D.new()
	match laji:
		"mansikka":
			_mansikat(n)
		"mustikka", "puolukka":
			_marjat(n, laji)
		"herne":
			_herneet(n)
		"peruna":
			_perunakori(n)
		"kala":
			_kalat(n, k)
		"vihannes":
			_vihannekset(n, k)
		"leipa":
			_leivat(n, k)
		_:
			_kasityot(n, k)
	return n


# --- Kukat --------------------------------------------------------------------------------------------------------------------

static func _kukka() -> Mesh:
	return _verkko("tori_kukka", func(m: Muoto) -> void:
		var o := _vari_mat(0.7, true)
		for k in 5:
			var a := k * TAU / 5.0
			var g := []
			for iv in 4:
				var v := iv / 3.0
				var rivi := PackedVector3Array()
				for iu in 4:
					var u := iu / 1.5 - 1.0
					var aa := a + u * 0.66 * sqrt(v + 0.05)
					var r := 0.003 + 0.0235 * v * (1.0 - 0.13 * u * u)
					rivi.append(Vector3(cos(aa) * r, 0.010 * sqrt(v) + 0.002 * sin(u * 4.0) * v - 0.004 * v * v, sin(aa) * r))
				g.append(rivi)
			m.avoin(g, o, Vector3.UP, 80.0)
		m.sorvi(Vector3(0, 0.002, 0), Vector3.UP, [Vector2(0.0042, 0), Vector2(0.0036, 0.005), Vector2(0, 0.0062)], Pikku._maali(Color(0.86, 0.72, 0.18), 0.7), 7))


static func _lehti() -> Mesh:
	return _verkko("tori_lehti", func(m: Muoto) -> void: Pikku._lehti(m, Vector3.ZERO, Vector3(0.75, 0.66, 0).normalized(), 0.062, 0.0165, _vari_mat(0.6, true)))


const KUKAT := [Color(0.86, 0.08, 0.14), Color(0.95, 0.80, 0.14), Color(0.78, 0.28, 0.66), Color(0.94, 0.93, 0.92), Color(0.42, 0.20, 0.62)]


## Lehvästö ja kukat kupuna: paikat lisätään listoihin lehdet ja kukat.
static func _pensas(p: Vector3, r: float, h: float, lehtia: int, kukkia: int, c: Color, rng: RandomNumberGenerator, lehdet: Array, kukat: Array) -> void:
	for i in lehtia:
		var a := i * 2.39996 + rng.randf_range(-0.3, 0.3)
		var u := sqrt((i + 0.5) / lehtia)
		var d := Vector3(cos(a) * u, 0, sin(a) * u)
		lehdet.append([Transform3D(Basis(Vector3.UP, -a + rng.randf_range(-0.6, 0.6)) * Basis(Vector3.BACK, rng.randf_range(-0.5, 0.35) - u * 0.4) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.0, 1.55)), p + d * r * 0.72 + Vector3(0, h * (1.0 - u * u) * rng.randf_range(0.35, 0.95), 0)), Color(0.14, 0.32, 0.10).lerp(Color(0.32, 0.50, 0.17), rng.randf())])
	for i in kukkia:
		var a := i * 2.39996 + 0.8
		var u := sqrt((i + 0.5) / kukkia) * 0.95
		var d := Vector3(cos(a) * u, 0, sin(a) * u)
		kukat.append([Transform3D(Basis(Quaternion(Vector3.UP, (Vector3.UP + d * 0.9).normalized())) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.85, 1.25)), p + d * r + Vector3(0, h * (1.0 - u * u * 0.7) + 0.022, 0)), c.lightened(rng.randf_range(0.0, 0.12))])


## Kaupungin betoninen kukkaruukku (110 cm) kesäkukkineen. Juuri maassa.
static func kukkaruukku(siemen := 0) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_betoniruukku", func(m: Muoto) -> void:
		var betoni := Pikku._maali(Color(0.50, 0.485, 0.455), 0.95)
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.40, 0), Vector2(0.415, 0.02), Vector2(0.43, 0.10), Vector2(0.50, 0.36), Vector2(0.51, 0.385), Vector2(0.545, 0.395), Vector2(0.55, 0.41), Vector2(0.55, 0.485), Vector2(0.54, 0.50), Vector2(0.485, 0.50), Vector2(0.475, 0.49), Vector2(0.47, 0.44), Vector2(0, 0.44)], betoni, 40, 28.0)
		for k in 20:  # pystyurat kyljessä
			var a := k * TAU / 20.0
			var d := Vector3(cos(a), 0, sin(a))
			m.tanko(d * 0.432 + Vector3(0, 0.09, 0), d * 0.500 + Vector3(0, 0.345, 0), 0.010, betoni, -1.0, 6)
		m.sorvi(Vector3(0, 0.44, 0), Vector3.UP, [Vector2(0.472, 0), Vector2(0.3, 0.035), Vector2(0, 0.045)], Pikku._maali(Color(0.085, 0.055, 0.035), 0.98), 24, 80.0))
	var laji := siemen % 3
	var tee := func(rng: RandomNumberGenerator) -> Array:
		var lehdet := []
		var kukat := []
		_pensas(Vector3(0, 0.46, 0), 0.22, 0.24, 110, 24, KUKAT[[0, 2, 3][laji]], rng, lehdet, kukat)
		for k in 8:
			var a := k * TAU / 8.0
			_pensas(Vector3(cos(a) * 0.34, 0.46, sin(a) * 0.34), 0.165, 0.13, 64, 14, KUKAT[[[3, 0, 4][laji], [0, 3, 1][laji]][k % 2]], rng, lehdet, kukat)
		return [lehdet, kukat]
	_kasa(n, "tori_ruukkulehdet%d" % laji, _lehti(), func(rng: RandomNumberGenerator) -> Array: return tee.call(rng)[0], 70.0)
	_kasa(n, "tori_ruukkukukat%d" % laji, _kukka(), func(rng: RandomNumberGenerator) -> Array: return tee.call(rng)[1], 70.0)
	return n


## Puiston kukkapenkki: multa ja kesäkukat riveissä (koko x × z, juuri maassa, multa 0,10). laji: "puna", "oranssi" tai "begonia"
## (punaiset kukat tummassa lehvästössä, hopeinen reunus etureunassa).
static func kukkapenkki(koko: Vector2, laji: String) -> Node3D:
	var n := Node3D.new()
	var avain := "%s_%.1f_%.1f" % [laji, koko.x, koko.y]
	Pikku._osa(n, "tori_penkkimulta_" + avain, func(m: Muoto) -> void:
		_pala(m, Vector3(0, -0.15, 0), Vector3(koko.x, 0.5, koko.y), Pikku._maali(Color(0.105, 0.068, 0.045), 0.98)))
	var tee := func(rng: RandomNumberGenerator) -> Array:
		var lehdet := []
		var kukat := []
		var nx := maxi(2, roundi(koko.x / 0.3))
		var nz := maxi(1, roundi(koko.y / 0.28))
		for iz in nz:
			for ix in nx:
				var q := Vector3((ix + 0.5 + (0.25 if iz % 2 == 1 else -0.25)) / nx * (koko.x - 0.1) - (koko.x - 0.1) / 2.0, 0.1, (iz + 0.5) / nz * koko.y - koko.y / 2.0)
				q += Vector3(rng.randf_range(-0.03, 0.03), 0, rng.randf_range(-0.03, 0.03))
				var c: Color = KUKAT[0]
				if laji == "oranssi":
					c = [Color(0.93, 0.42, 0.06), Color(0.95, 0.74, 0.12)][iz % 2]
				var hopea := laji == "begonia" and iz == nz - 1
				var ennen := lehdet.size()
				_pensas(q, 0.155, 0.12 if hopea else rng.randf_range(0.18, 0.25), 34, 0 if hopea else 9, c, rng, lehdet, kukat)
				if hopea or laji == "begonia":
					for k in range(ennen, lehdet.size()):
						lehdet[k][1] = Color(0.62, 0.68, 0.62).darkened(rng.randf() * 0.25) if hopea else Color(0.16, 0.24, 0.09).lerp(Color(0.36, 0.12, 0.08), rng.randf())
		return [lehdet, kukat]
	_kasa(n, "tori_penkkilehdet_" + avain, _lehti(), func(rng: RandomNumberGenerator) -> Array: return tee.call(rng)[0], 90.0)
	_kasa(n, "tori_penkkikukat_" + avain, _kukka(), func(rng: RandomNumberGenerator) -> Array: return tee.call(rng)[1], 90.0)
	return n


## Ruukkukukkia riveissä porrastelineellä (kukkateltta). lev = telttakatoksen leveys.
static func kukkateline(lev: float) -> Node3D:
	var n := Node3D.new()
	var ruukut := []
	var lehdet := []
	var kukat := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for row in 3:
		var y := 0.42 + row * 0.3
		var z := 0.6 - row * 0.5
		var x := -lev / 2.0 + 0.72
		var k := 0
		while x < lev / 2.0 - 0.6:
			for sz: float in [-0.105, 0.105]:
				var p := Vector3(x + (0.0 if sz > 0.0 else 0.11), y, z + sz)
				ruukut.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p), Color(0.62, 0.29, 0.16).lightened(rng.randf_range(0.0, 0.08))])
				_pensas(p + Vector3(0, 0.105, 0), 0.085, 0.10, 20, 0 if (k + row) % 6 == 5 else 6, KUKAT[(k / 2 + row) % 5], rng, lehdet, kukat)
			x += 0.22
			k += 1
	Pikku._osa(n, "tori_kukkateline%.2f" % lev, func(m: Muoto) -> void:
		var pelti := Pikku._metalli(Color(0.46, 0.48, 0.50), 0.5)
		var multa := Pikku._maali(Color(0.10, 0.065, 0.04), 0.98)
		for row in 3:
			var y := 0.40 + row * 0.3
			var z := 0.6 - row * 0.5
			for s in 5:
				_pala(m, Vector3(0, y, z - 0.19 + s * 0.095), Vector3(lev - 1.0, 0.016, 0.055), pelti)
			for s: float in [-1.0, 1.0]:
				_pala(m, Vector3(0, y - 0.010, z + s * 0.225), Vector3(lev - 1.0, 0.040, 0.008), pelti)
			for sx: float in [-lev / 2.0 + 0.52, 0.0, lev / 2.0 - 0.52]:
				for s: float in [-1.0, 1.0]:
					m.tanko(Vector3(sx, 0, z + s * 0.20), Vector3(sx, y, z + s * 0.20), 0.013, pelti, -1.0, 8)
		for r: Array in ruukut:
			var p: Vector3 = (r[0] as Transform3D).origin
			m.kansi(Muoto.soikio(p + Vector3(0, 0.098, 0), Vector3(0.056, 0, 0), Vector3(0, 0, -0.056), 10), Vector3.UP, multa))
	var ruukku := _verkko("tori_saviruukku", func(m: Muoto) -> void:
		m.sorvi(Vector3.ZERO, Vector3.UP, [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.057, 0.080), Vector2(0.063, 0.081), Vector2(0.065, 0.107), Vector2(0.058, 0.107), Vector2(0.056, 0.092)], _vari_mat(0.9), 14, 35.0))
	_kasa(n, "tori_teltta_ruukut%.2f" % lev, ruukku, func(_r: RandomNumberGenerator) -> Array: return ruukut)
	_kasa(n, "tori_teltta_lehdet%.2f" % lev, _lehti(), func(_r: RandomNumberGenerator) -> Array: return lehdet, 60.0)
	_kasa(n, "tori_teltta_kukat%.2f" % lev, _kukka(), func(_r: RandomNumberGenerator) -> Array: return kukat, 60.0)
	return n


# --- Vaaterekki ----------------------------------------------------------------------------------------------------------------

const VAATEVARIT := [Color(0.13, 0.26, 0.62), Color(0.72, 0.13, 0.30), Color(0.12, 0.46, 0.38), Color(0.07, 0.07, 0.085), Color(0.82, 0.70, 0.12), Color(0.42, 0.16, 0.45)]


## Vaate henkarissa: tangon (y = 0) alla roikkuva siluetti yz-tasossa, paksuus x:n suunnassa. 0 = verkkatakki, 1 = college, 2 = farkkutakki.
static func _vaate(laji: int) -> Mesh:
	return _verkko("tori_vaate%d" % laji, func(m: Muoto) -> void:
		var oma := _vari_mat(0.9)
		var valko := Pikku._maali(Color(0.82, 0.82, 0.80), 0.85)
		var teras := Pikku._metalli(Color(0.68, 0.69, 0.71), 0.3)
		m.putki([Vector3(0, 0.004, 0.014), Vector3(0, 0.020, 0.0), Vector3(0, 0.006, -0.015), Vector3(0, -0.030, 0.0), Vector3(0, -0.075, 0.0)], 0.0022, teras, 6, 4)
		m.tanko(Vector3(0, -0.075, 0), Vector3(0, -0.13, 0.17), 0.006, Pikku._puu(Color(0.55, 0.36, 0.18), Vector3.BACK, 1.0, 0.6), -1.0, 6)
		m.tanko(Vector3(0, -0.075, 0), Vector3(0, -0.13, -0.17), 0.006, Pikku._puu(Color(0.55, 0.36, 0.18), Vector3.BACK, 1.0, 0.6), -1.0, 6)
		var helma := -0.76 if laji != 2 else -0.70
		var puolet := func(p: Vector2) -> float: return 0.026 + 0.016 * smoothstep(-0.15, -0.55, p.y) + 0.004 * sin(p.x * 60.0)
		# Vartalo ja hihat erikseen: hiha roikkuu vartalon vieressä.
		m.levy(Muoto.pyorista([[Vector2(-0.070, -0.078), 0.02], [Vector2(0.070, -0.078), 0.02], [Vector2(0.200, -0.135), 0.03], [Vector2(0.215, -0.32), 0.03], [Vector2(0.222, helma), 0.02], [Vector2(-0.222, helma), 0.02], [Vector2(-0.215, -0.32), 0.03], [Vector2(-0.200, -0.135), 0.03]], 0.02, 3), puolet, 0.018, oma, 0.0, 3)
		for s: float in [-1.0, 1.0]:
			var hiha := [[Vector2(s * 0.165, -0.115), 0.02], [Vector2(s * 0.225, -0.145), 0.03], [Vector2(s * 0.285, -0.42), 0.05], [Vector2(s * 0.292, -0.70), 0.02], [Vector2(s * 0.218, -0.705), 0.02], [Vector2(s * 0.195, -0.42), 0.05]]
			m.levy(Muoto.pyorista(hiha, 0.02, 3), 0.030, 0.014, oma, 0.012 * s, 3)  # pyöristys enintään kulman säde, muuten pääty jää auki
			m.levy(Muoto.pyorista([Vector2(s * 0.216, -0.690), Vector2(s * 0.294, -0.685), Vector2(s * 0.288, -0.745), Vector2(s * 0.222, -0.745)], 0.008, 2), 0.027, 0.008, oma if laji == 1 else valko, 0.012 * s, 2)
			if laji == 0:  # kolme raitaa hihassa
				for r in 3:
					var u := (r - 1) * 0.013
					m.levy(PackedVector2Array([Vector2(s * (0.205 + u), -0.15), Vector2(s * (0.211 + u), -0.15), Vector2(s * (0.247 + u), -0.42), Vector2(s * (0.260 + u), -0.68), Vector2(s * (0.253 + u), -0.68), Vector2(s * (0.240 + u), -0.42)]), 0.0312, 0.001, valko, 0.012 * s, 1)
		# Kaulus ja helman resori.
		m.levy(Muoto.pyorista([Vector2(-0.078, -0.105), Vector2(0.078, -0.105), Vector2(0.068, -0.055), Vector2(-0.068, -0.055)], 0.012, 3), 0.032, 0.008, valko if laji == 0 else oma, 0.0, 2)
		m.levy(Muoto.pyorista([Vector2(-0.215, helma - 0.035), Vector2(0.215, helma - 0.035), Vector2(0.224, helma + 0.030), Vector2(-0.224, helma + 0.030)], 0.010, 2), 0.036, 0.012, oma, 0.0, 2)
		for puoli: float in [-1.0, 1.0]:  # vetoketju tai napit ja rintataskut etupuolella
			if laji == 0:
				m.levy(PackedVector2Array([Vector2(-0.004, -0.07), Vector2(0.004, -0.07), Vector2(0.004, helma), Vector2(-0.004, helma)]), 0.0445, 0.001, teras, 0.0, 1)
				break
			if laji == 2:
				for t in 6:
					m.tanko(Vector3(0.028, -0.13 - t * 0.095, 0), Vector3(0.046, -0.13 - t * 0.095, 0), 0.008, teras, -1.0, 8)
				m.levy(Muoto.pyorista([Vector2(puoli * 0.050, -0.25), Vector2(puoli * 0.150, -0.25), Vector2(puoli * 0.150, -0.36), Vector2(puoli * 0.100, -0.385), Vector2(puoli * 0.050, -0.36)], 0.006, 2), 0.010, 0.003, oma, 0.032, 2)
			if laji == 1:
				m.levy(Muoto.pyorista([Vector2(-0.10, -0.24), Vector2(0.10, -0.24), Vector2(0.10, -0.34), Vector2(-0.10, -0.34)], 0.012, 2), 0.036, 0.002, valko, 0.0, 1)
				break)


## Vaaterekki: putkiteline pyörillä ja vaatteet henkareissa. lev = tangon pituus, tanko y = 1.75.
static func vaaterekki(lev: float, siemen := 0) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_rekki%.2f" % lev, func(m: Muoto) -> void:
		var kromi := Pikku._metalli(Color(0.74, 0.75, 0.77), 0.2)
		var musta := Pikku._maali(Color(0.03, 0.03, 0.03), 0.6)
		m.tanko(Vector3(-lev / 2.0, 1.75, 0), Vector3(lev / 2.0, 1.75, 0), 0.014, kromi, -1.0, 12)
		for s: float in [-1.0, 1.0]:
			var x := s * (lev / 2.0 - 0.02)
			m.tanko(Vector3(x, 0.09, 0), Vector3(x, 1.77, 0), 0.016, kromi, -1.0, 12)
			m.tanko(Vector3(x, 0.09, -0.27), Vector3(x, 0.09, 0.27), 0.016, kromi, -1.0, 12)
			for sz: float in [-1.0, 1.0]:
				m.tanko(Vector3(x - 0.012, 0.035, sz * 0.25), Vector3(x + 0.012, 0.035, sz * 0.25), 0.035, musta, -1.0, 16)
				m.tanko(Vector3(x, 0.04, sz * 0.25), Vector3(x, 0.09, sz * 0.25), 0.007, kromi, -1.0, 8))
	for laji in 3:
		_kasa(n, "tori_vaatteet%d/%.2f/%d" % [laji, lev, siemen], _vaate(laji), func(rng: RandomNumberGenerator) -> Array:
			var t := []
			var x := -lev / 2.0 + 0.16
			var k := 0
			while x < lev / 2.0 - 0.12:
				if (k / 4 + siemen) % 3 == laji:
					var c: Color = Color(0.20, 0.30, 0.46).lightened(rng.randf_range(0.0, 0.18)) if laji == 2 else VAATEVARIT[(k * 5 + k / 4 + siemen) % 6]
					t.append([Transform3D(Basis(Vector3.UP, rng.randf_range(-0.10, 0.10)) * Basis.from_scale(Vector3(0.9, rng.randf_range(0.94, 1.03), 1.0)), Vector3(x, 1.758, 0)), c])
				x += 0.108
				k += 1
			return t)
	return n


# --- Katos ja penkki -----------------------------------------------------------------------------------------------------------

## Torikojun raitakatos: loiva harja, edestä ja takaa aaltoreunainen helma. Origo katon räystään tasossa keskellä.
static func raitakatos(lev: float, syv: float, vari: Color) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_katos%.2f/%.2f/%s" % [lev, syv, vari.to_html()], func(m: Muoto) -> void:
		var raidat := [Pikku._kaksipuolinen(vari, 0.85), Pikku._kaksipuolinen(Color(0.90, 0.88, 0.82), 0.85)]
		var maara := int(roundf(lev / 0.26))
		var w := lev / maara
		var o := [m._pinta(raidat[0]), m._pinta(raidat[1])]
		for k in maara:
			var x0 := -lev / 2.0 + k * w
			var g := []
			for i in 13:
				var t := i / 6.0 - 1.0
				var y := 0.34 * (1.0 - absf(t)) - 0.022 * sin(PI * absf(t))  # kangas roikkuu hieman harjan ja räystään välissä
				g.append(PackedVector3Array([Vector3(x0, y, t * syv / 2.0), Vector3(x0 + w, y, t * syv / 2.0)]))
			m.avoin(g, raidat[k % 2], Vector3.UP, 60.0)
			for s: float in [-1.0, 1.0]:
				var z := s * syv / 2.0
				var nrm := Vector3(0, 0, s)
				var ed := Vector3(x0, -0.13, z)
				for i in 9:
					var u := i / 8.0
					var q := Vector3(x0 + w * u, -0.13 - 0.07 * sin(PI * u), z + s * 0.006 * sin(u * PI * 2.0))
					if i > 0:
						var yla := Vector3(ed.x, 0, z)
						var ylb := Vector3(q.x, 0, z)
						Muoto._kolmio(o[k % 2], yla, ylb, q, nrm, nrm, nrm)
						Muoto._kolmio(o[k % 2], yla, q, ed, nrm, nrm, nrm)
					ed = q
		for s: float in [-1.0, 1.0]:  # päätykolmiot
			var c: Array = o[0]
			Muoto._kolmio(c, Vector3(s * lev / 2.0, 0, -syv / 2.0), Vector3(s * lev / 2.0, 0.34, 0), Vector3(s * lev / 2.0, 0, syv / 2.0), Vector3(s, 0, 0), Vector3(s, 0, 0), Vector3(s, 0, 0))
		var puu := Pikku._puu(Color(0.60, 0.47, 0.30), Vector3.RIGHT, 6.0, 0.8)
		for z: float in [-syv / 2.0 + 0.02, 0.0, syv / 2.0 - 0.02]:
			_pala(m, Vector3(0, -0.028 if z != 0.0 else 0.295, z), Vector3(lev - 0.04, 0.045, 0.030), puu)
		for sx: float in [-1.0, 1.0]:
			m.tanko(Vector3(sx * (lev / 2.0 - 0.05), -0.02, -syv / 2.0 + 0.03), Vector3(sx * (lev / 2.0 - 0.05), 0.29, 0), 0.016, puu, -1.0, 6)
			m.tanko(Vector3(sx * (lev / 2.0 - 0.05), -0.02, syv / 2.0 - 0.03), Vector3(sx * (lev / 2.0 - 0.05), 0.29, 0), 0.016, puu, -1.0, 6))
	return n


## Puistonpenkki 1,8 m: valurautajalat käsinojineen ja maalatut rimat. Istuja katsoo +Z:aan, juuri maassa.
static func penkki(vari := Color(0.72, 0.52, 0.09)) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_penkki%s" % vari.to_html(), func(m: Muoto) -> void:
		var rauta := Pikku._maali(Color(0.045, 0.047, 0.050), 0.5)
		var maali := Pikku._maali(vari, 0.45)
		var pultti := Pikku._metalli(Color(0.50, 0.51, 0.53), 0.4)
		# Rimojen paikat sivukuvassa: [z, y, kallistus].
		var rimat := [[0.190, 0.442, 0.10], [0.105, 0.436, 0.02], [0.020, 0.432, -0.03], [-0.065, 0.436, -0.10], [-0.205, 0.560, 1.32], [-0.232, 0.660, 1.32], [-0.258, 0.760, 1.32], [-0.283, 0.858, 1.32]]
		for q: Array in rimat:
			var b := Basis(Vector3.RIGHT, q[2])
			var p := Vector3(0, q[1], q[0])
			var r := []
			for x: float in [-0.900, -0.896, 0.896, 0.900]:
				var s := 1.0 if absf(x) < 0.899 else 0.80
				r.append(Muoto.soikio(p + Vector3(x, 0, 0), b * Vector3(0, 0.0165 * s, 0), b * Vector3(0, 0, 0.036 * s), 16, 5.0))
			m.loft(r, maali, true, 40.0)
			for sx: float in [-0.68, 0.68]:
				var ylos := b * Vector3.UP
				m.sorvi(p + Vector3(sx, 0, 0) + ylos * 0.0155, ylos, [Vector2(0.0085, 0), Vector2(0.007, 0.0028), Vector2(0, 0.004)], pultti, 10)
		for sx: float in [-0.68, 0.68]:
			var osa := func(pts: Array, r0: float) -> void:
				var p2 := pts.map(func(v: Vector2) -> Vector3: return Vector3(sx, v.y, v.x))
				var kaari := Muoto.kaari(p2, 5)
				var re := []
				for i in kaari.size():
					var t := (kaari[mini(i + 1, kaari.size() - 1)] - kaari[maxi(i - 1, 0)]).normalized()
					re.append(Muoto.soikio(kaari[i], Vector3(0.022, 0, 0), t.cross(Vector3.RIGHT) * r0, 12, 4.0))
				m.loft(re, rauta, true, 50.0)
			osa.call([Vector2(0.215, 0.0), Vector2(0.205, 0.10), Vector2(0.165, 0.24), Vector2(0.185, 0.36), Vector2(0.200, 0.414)], 0.013)  # etujalka
			osa.call([Vector2(-0.245, 0.0), Vector2(-0.205, 0.12), Vector2(-0.120, 0.27), Vector2(-0.115, 0.40)], 0.013)  # takajalka
			osa.call([Vector2(0.215, 0.418), Vector2(0.10, 0.409), Vector2(0.0, 0.405), Vector2(-0.10, 0.415), Vector2(-0.170, 0.455), Vector2(-0.222, 0.555), Vector2(-0.262, 0.70), Vector2(-0.312, 0.90)], 0.012)  # istuin ja selkä
			osa.call([Vector2(-0.258, 0.655), Vector2(-0.10, 0.672), Vector2(0.10, 0.662), Vector2(0.215, 0.640), Vector2(0.232, 0.600), Vector2(0.205, 0.575)], 0.011)  # käsinoja
			osa.call([Vector2(0.200, 0.640), Vector2(0.175, 0.54), Vector2(0.195, 0.42)], 0.010)
			osa.call([Vector2(0.172, 0.24), Vector2(0.06, 0.30), Vector2(-0.05, 0.29), Vector2(-0.132, 0.26)], 0.009)
			for z: float in [0.215, -0.245]:
				m.sorvi(Vector3(sx, 0, z), Vector3.UP, [Vector2(0, 0), Vector2(0.036, 0), Vector2(0.034, 0.010), Vector2(0.018, 0.018), Vector2(0, 0.018)], rauta, 14))
	return n


## Myyntipöytä: harmaantuneet lankut ja ristijalat vinotukineen. Kannen yläpinta y = kork, etupuoli +Z; etulevy = laudoitus edessä.
static func myyntipoyta(lev: float, syv: float, kork: float, etulevy := false) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_poyta%.2f/%.2f/%.2f/%s" % [lev, syv, kork, etulevy], func(m: Muoto) -> void:
		var savyt := [Color(0.50, 0.46, 0.39), Color(0.44, 0.40, 0.34), Color(0.54, 0.49, 0.41)]
		var kansi := savyt.map(func(c: Color) -> Material: return Pikku._puu(c, Vector3.RIGHT, 3.0, 0.9))
		var pysty := Pikku._puu(Color(0.42, 0.37, 0.30), Vector3.UP, 5.0, 0.9)
		var poikki := Pikku._puu(Color(0.42, 0.37, 0.30), Vector3.BACK, 5.0, 0.9)
		var lautoja := int(roundf(syv / 0.19))
		var w := syv / lautoja
		for k in lautoja:
			_pala(m, Vector3(0.006 * sin(k * 5.1), kork - 0.0165 - 0.0012 * (k % 2), -syv / 2.0 + (k + 0.5) * w), Vector3(lev, 0.030, w - 0.007), kansi[k * 2 % 3])
		for sx: float in [-1.0, 1.0]:
			var x := sx * (lev / 2.0 - 0.34)
			_pala(m, Vector3(x, kork - 0.070, 0), Vector3(0.045, 0.072, syv - 0.10), poikki)
			for sz: float in [-1.0, 1.0]:  # jalat levenevät alaspäin
				var ala := Vector3(x, 0, sz * (syv / 2.0 - 0.06))
				var yla := Vector3(x, kork - 0.036, sz * (syv / 2.0 - 0.20))
				var r := []
				for p: Vector3 in [ala, yla]:
					r.append(PackedVector3Array([p + Vector3(0.050, 0, -0.030), p + Vector3(0.024, 0, -0.030), p + Vector3(0.024, 0, 0.030), p + Vector3(0.050, 0, 0.030)]))
				m.loft(r, pysty, true, 30.0)
			_pala(m, Vector3(x + 0.037, 0.20, 0), Vector3(0.024, 0.060, syv - 0.18), poikki)
			m.loft(_vino(Vector3(x, 0.21, 0), Vector3(x - sx * 0.40, kork - 0.040, 0), 0.020, 0.036), pysty, true, 30.0)
		if etulevy:
			for k in 4:
				_pala(m, Vector3(0, kork - 0.12 - k * 0.185, syv / 2.0 - 0.014), Vector3(lev - 0.02, 0.176, 0.020), kansi[(k + 1) % 3]))
	return n


static func _vino(a: Vector3, b: Vector3, px: float, pz: float) -> Array:
	var r := []
	for p: Vector3 in [a, b]:
		r.append(PackedVector3Array([p + Vector3(px, 0, -pz), p + Vector3(-px, 0, -pz), p + Vector3(-px, 0, pz), p + Vector3(px, 0, pz)]))
	return r


## Kojun kulmatolppa: hieman kulunut valkoinen puutolppa.
static func tolppa(kork: float) -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_tolppa%.2f" % kork, func(m: Muoto) -> void: _pala(m, Vector3(0, kork / 2.0, 0), Vector3(0.065, kork, 0.065), Pikku._puu(Color(0.70, 0.67, 0.60), Vector3.UP, 5.0, 0.85)))
	return n


## Pieni Suomen lippu kyltin pinnassa (paperia, 24 x 15 cm). Etupuoli +Z.
static func lippulappu() -> Node3D:
	var n := Node3D.new()
	Pikku._osa(n, "tori_lippu", func(m: Muoto) -> void:
		var valko := Pikku._maali(Color(0.90, 0.90, 0.89), 0.9)
		var sini := Pikku._maali(Color(0.03, 0.13, 0.42), 0.9)
		_pala(m, Vector3(0, 0, 0.0006), Vector3(0.248, 0.154, 0.0012), Pikku._maali(Color(0.42, 0.43, 0.45), 0.9))
		_pala(m, Vector3(0, 0, 0.001), Vector3(0.242, 0.148, 0.002), valko)
		_pala(m, Vector3(0, 0, 0.0014), Vector3(0.2424, 0.0404, 0.0024), sini)
		_pala(m, Vector3(-0.0403, 0, 0.0014), Vector3(0.0404, 0.1484, 0.0024), sini))
	return n
