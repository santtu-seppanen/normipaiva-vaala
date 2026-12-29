extends RefCounted
## Mökin rannan bensapumppu (mokki.gd _build_pump): 90-luvun 2 tuuman vesipumppu. Esikuva: Honda WB20X:n tuotekuva
## (docs/tekijanoikeudet.md): yhtenäinen musta putkikehikko, kumityynyt, punainen tuuletinkoppa ja vetokäynnistin, valkoinen tankki,
## musta ilmansuodatin ja äänenvaimennin sekä harmaa valettu pesä, jonka lähtöyhteen päällä on täyttötulppa.
## Kehys: kampiakseli z:n suunnassa, vetokäynnistin -Z ja imuaukko +Z, lähtöyhde -X, sylinteri ja pakoputki +X. Maa y = 0.
## Verkot ovat välimuistissa.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Lukko := preload("res://scripts/lukko.gd")

const PUTKI_R := 0.0125
const KEHIKKO := Vector3(0.17, 0.4075, 0.2325)  # putken keskilinja: puolileveys, yläputken korkeus, puolipituus
const AKSELI := Vector2(-0.045, 0.158)  # kampiakseli (x, y)
const IMU := Vector3(-0.045, 0.158, 0.206)  # imuyhteen suu, suunta +Z
const LAHTO := Vector3(-0.123, 0.326, 0.125)  # lähtöyhteen suu, suunta -X
const PAKO := Vector3(0.166, 0.302, 0.050)  # pakoaukko, suunta +X
const SYL := Vector3(0.0, 0.175, -0.004)  # sylinterin juuri
const SYL_D := Vector3(0.9063, 0.4226, 0)  # sylinterin suunta (25° ylös)
const PULTTI := Vector3(0.1590, 0.302, 0.009)  # äänenvaimentimen suojan pultti (akseli +X), jota Santtu kiristää (santtu_puuhat.gd)
const LETKU_R := 0.029

## Tankin poikkileikkaukset: korkeus, puolileveys x ja z.
const TANKKI := [[0.228, 0.062, 0.050], [0.236, 0.080, 0.066], [0.250, 0.0895, 0.0755], [0.262, 0.0925, 0.0785], [0.2625, 0.0985, 0.0845], [0.2665, 0.0985, 0.0845],
	[0.2675, 0.0930, 0.0790], [0.300, 0.0905, 0.0765], [0.316, 0.0870, 0.0730], [0.325, 0.0800, 0.0660], [0.330, 0.0680, 0.0540], [0.332, 0.050, 0.038]]
const TANKKI_C := Vector3(-0.045, 0, -0.012)
## Vetokäynnistimen kuvun profiili (säde, matka kopan etupinnasta).
const KUPU := [Vector2(0.086, 0.0), Vector2(0.086, 0.006), Vector2(0.082, 0.013), Vector2(0.070, 0.021), Vector2(0.050, 0.026), Vector2(0.036, 0.027)]
const KUPU_Z := -0.131

static var _verkot := {}
static var _aineet := {}


static func _aine(nimi: String) -> ShaderMaterial:
	var m: ShaderMaterial = Lukko.hae(_aineet, nimi)
	if m == null:
		var o: Dictionary = {
			"kehikko": {"vari": Color(0.035, 0.035, 0.037), "karheus": 0.38, "lika": 0.45, "lohkeama": 0.22, "pohja": Color(0.17, 0.09, 0.05)},
			"puna": {"vari": Color(0.50, 0.020, 0.040), "karheus": 0.36, "lika": 0.4},
			"kerma": {"vari": Color(0.76, 0.73, 0.64), "karheus": 0.32, "lika": 0.4},
			"muovi": {"vari": Color(0.062, 0.062, 0.066), "karheus": 0.45, "lika": 0.35},
			"tumma": {"vari": Color(0.012, 0.011, 0.011), "karheus": 0.8, "lika": 0.0},
			"kone": {"vari": Color(0.33, 0.36, 0.38), "karheus": 0.5, "metalli": 0.25, "lika": 0.75},
			"pesa": {"vari": Color(0.21, 0.22, 0.23), "karheus": 0.52, "metalli": 0.2, "lika": 0.5},
			"alu": {"vari": Color(0.44, 0.44, 0.43), "karheus": 0.45, "metalli": 0.5, "lika": 0.55},
			"teras": {"vari": Color(0.52, 0.53, 0.53), "karheus": 0.36, "metalli": 0.65, "lika": 0.35, "ruoste": 0.10},
			"pako": {"vari": Color(0.20, 0.13, 0.09), "karheus": 0.8, "lika": 0.4, "ruoste": 0.5},
			"kumi": {"vari": Color(0.05, 0.05, 0.05), "karheus": 0.8, "lika": 0.5},
			"imuletku": {"vari": Color(0.045, 0.15, 0.075), "karheus": 0.42, "lika": 0.55},
			"painejohto": {"vari": Color(0.05, 0.13, 0.31), "karheus": 0.62, "lika": 0.6},
			"tarra": {"vari": Color(0.60, 0.02, 0.03), "karheus": 0.4, "lika": 0.0},
			"valko": {"vari": Color(0.80, 0.80, 0.78), "karheus": 0.4, "lika": 0.0},
			"keltainen": {"vari": Color(0.70, 0.42, 0.03), "karheus": 0.5, "lika": 0.3},
		}[nimi]
		m = B.shader_mat("res://shaders/leikkuri.gdshader", o)
		Lukko.aseta(_aineet, nimi, m)
	return m


static func _osa(p: Node3D, nimi: String, tee: Callable, kantama := 0.0) -> MeshInstance3D:
	var v: ArrayMesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var mi := MeshInstance3D.new()
	mi.name = nimi
	mi.mesh = v
	mi.visibility_range_end = kantama
	p.add_child(mi)
	return mi


## Pumppu solmuun p. Palauttaa liikkuvat osat: kehikko ja runko (moottori ja pesä kumityynyillä, tärisee käydessä) ja savu.
static func rakenna(p: Node3D) -> Dictionary:
	var kehikko := _osa(p, "Kehikko", _kehikko)
	var runko := Node3D.new()
	runko.name = "Runko"
	p.add_child(runko)
	_osa(runko, "Moottori", _moottori)
	_osa(runko, "Pesa", _pesa)
	_osa(runko, "Pikkuosat", _pikkuosat, 14.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return {"kehikko": kehikko, "runko": runko, "savu": _savu(runko)}


## Käynti: moottori ja pesä tärisevät kumityynyillään ja kehikko vähän. kay = 0 (sammunut) .. 1.
static func tarina(d: Dictionary, t: float, kay: float) -> void:
	var a := sin(t * 171.0) * 0.6 + sin(t * 263.0 + 1.0) * 0.4
	var b := sin(t * 193.0 + 2.0)
	(d.runko as Node3D).position = Vector3(a * 0.0011, b * 0.0008, 0) * kay
	(d.runko as Node3D).rotation = Vector3(0, 0, a * 0.0035 * kay)
	(d.kehikko as Node3D).position = Vector3(b * 0.0003, 0, 0) * kay


static func _savu(p: Node3D) -> CPUParticles3D:
	var fx := CPUParticles3D.new()
	fx.name = "Savu"
	fx.position = PAKO
	fx.emitting = false
	fx.amount = 22
	fx.lifetime = 1.4
	fx.direction = Vector3(1, 0.25, 0)
	fx.spread = 14.0
	fx.gravity = Vector3(0, 0.35, 0)
	fx.initial_velocity_min = 0.35
	fx.initial_velocity_max = 0.75
	fx.damping_min = 0.3
	fx.damping_max = 0.6
	var pallo := SphereMesh.new()
	pallo.radius = 0.05
	pallo.height = 0.10
	pallo.radial_segments = 10
	pallo.rings = 5
	var mat := B.unshaded(Color(1, 1, 1, 1))
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	pallo.material = mat
	fx.mesh = pallo
	var koko := Curve.new()
	koko.add_point(Vector2(0, 0.25))
	koko.add_point(Vector2(1, 1.8))
	fx.scale_amount_curve = koko
	var vari := Gradient.new()
	vari.set_color(0, Color(0.62, 0.64, 0.68, 0.16))
	vari.set_color(1, Color(0.62, 0.64, 0.68, 0.0))
	fx.color_ramp = vari
	p.add_child(fx)
	return fx


# --- Apurit ---------------------------------------------------------------------------------------------------------------

## Murtoviiva pyöristetyin nurkin (taivutettu putki). r = taivutussäde, umpi = sulkeutuva.
static func _taivutettu(pts: Array, r: float, umpi := false, askel := 6) -> Array:
	var out := []
	var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i]
		if not umpi and (i == 0 or i == n - 1):
			out.append(p)
			continue
		var u: Vector3 = ((pts[(i - 1 + n) % n] as Vector3) - p).normalized()
		var v: Vector3 = ((pts[(i + 1) % n] as Vector3) - p).normalized()
		var puoli := u.angle_to(v) / 2.0
		var kesk := p + (u + v).normalized() * (r / sin(puoli))
		var a := p + u * (r / tan(puoli)) - kesk
		var b := p + v * (r / tan(puoli)) - kesk
		for k in askel + 1:
			out.append(kesk + a.slerp(b, float(k) / askel))
	return out


## Kuusiopultti ja aluslevy pinnassa c, suunta d.
static func _pultti(m: Muoto, c: Vector3, d: Vector3, r: float, mat: Material) -> void:
	m.sorvi(c, d, [Vector2(r * 1.45, 0.0), Vector2(r * 1.45, r * 0.25), Vector2(r, r * 0.25)], mat, 12)
	m.sorvi(c, d, [Vector2(r, r * 0.2), Vector2(r, r * 0.95), Vector2(r * 0.8, r * 1.1), Vector2(0, r * 1.1)], mat, 6, 20.0)


## Teksti pintaan: tf = rivin keskikohta (x lukusuunta, y ylös, z ulos), kork = kirjaimen korkeus.
static func _teksti(m: Muoto, t: String, kork: float, tf: Transform3D, mat: Material, leveys := 1.0) -> void:
	var tm := TextMesh.new()
	tm.text = t
	tm.font = Kyltit.fontti("virallinen")
	tm.font_size = 48
	tm.pixel_size = kork / 35.0
	tm.depth = 0.0006
	tm.curve_step = 3.0
	var o := m._pinta(mat)
	for si in tm.get_surface_count():
		var ar := tm.surface_get_arrays(si)
		var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
		for i: int in ar[Mesh.ARRAY_INDEX]:
			o[0].append(tf * Vector3(v[i].x * leveys, v[i].y, v[i].z))
			o[1].append((tf.basis * n[i]).normalized())


## Pyöristetty laatikko pystyakselin ympäri: renkaat [y, puolileveys x, puolileveys z] keskipisteen c ympärillä.
static func _pysty(m: Muoto, c: Vector3, renkaat: Array, mat: Material, eks := 7.0, n := 32, taite := 32.0) -> void:
	var g := []
	for s: Array in renkaat:
		g.append(Muoto.soikio(Vector3(c.x, s[0], c.z), Vector3(s[1], 0, 0), Vector3(0, 0, s[2]), n, eks))
	m.loft(g, mat, true, taite)


# --- Kehikko --------------------------------------------------------------------------------------------------------------

## Yksi taivutettu putki: kaaret päissä ja jalakset kyljissä. Yläputki kaarien välissä, alhaalla kaksi poikkilevyä ja kumityynyt.
static func _kehikko(m: Muoto) -> void:
	var musta := _aine("kehikko")
	var k := KEHIKKO
	var r := PUTKI_R
	m.putki(_taivutettu([Vector3(-k.x, r, -k.z), Vector3(-k.x, k.y, -k.z), Vector3(k.x, k.y, -k.z), Vector3(k.x, r, -k.z),
		Vector3(k.x, r, k.z), Vector3(k.x, k.y, k.z), Vector3(-k.x, k.y, k.z), Vector3(-k.x, r, k.z)], 0.062, true, 7), r, musta, 12, 1, true)
	m.putki([Vector3(0.012, k.y, -k.z), Vector3(0.012, k.y, k.z)], r * 0.94, musta, 12, 1)
	for z: float in [-k.z, k.z]:  # hitsisaumat yläputken päissä
		m.sorvi(Vector3(0.012, k.y, z - signf(z) * r), Vector3(0, 0, -signf(z)), [Vector2(r * 1.25, -0.002), Vector2(r * 1.2, 0.002), Vector2(r * 0.9, 0.005)], musta, 12)
	for z: float in [-0.040, 0.118]:
		m.loft([-1.0, 1.0].map(func(s: float) -> PackedVector3Array:
			return Muoto.soikio(Vector3(s * (k.x - 0.004), 0.0215, z), Vector3(0, 0, -s * 0.026), Vector3(0, 0.0055, 0), 16, 8.0)), musta)
	for q: Vector3 in [Vector3(-0.112, 0, -0.040), Vector3(0.022, 0, -0.040), Vector3(-0.045, 0, 0.118)]:
		m.sorvi(Vector3(q.x, 0.027, q.z), Vector3.UP, [Vector2(0.015, 0.0), Vector2(0.0165, 0.004), Vector2(0.0140, 0.009), Vector2(0.0165, 0.014), Vector2(0.015, 0.019)], _aine("kumi"), 16)


# --- Moottori -------------------------------------------------------------------------------------------------------------

## Tuuletinkopan reunaviiva kampiakselista (x, y): ympyrä ja kulma sylinterin puolella.
static func _kopan_piiri() -> PackedVector2Array:
	var p := PackedVector2Array()
	for c: Array in [[Vector2.ZERO, 0.093, 48], [Vector2(0.088, 0.018), 0.014, 12], [Vector2(0.088, 0.068), 0.014, 12], [Vector2(0.026, 0.082), 0.014, 12]]:
		for i in int(c[2]):
			p.append((c[0] as Vector2) + Vector2.from_angle(TAU * i / float(c[2])) * float(c[1]))
	var h := Geometry2D.convex_hull(p)
	h.remove_at(h.size() - 1)
	return h


static func _koppa(piiri: PackedVector2Array, z: float, s: float) -> PackedVector3Array:
	var q := PackedVector3Array()
	for v in piiri:
		q.append(Vector3(AKSELI.x + v.x * s, AKSELI.y + v.y * s, z))
	return q


static func _kuvun_z(r: float) -> float:
	for i in range(1, KUPU.size()):
		if r >= KUPU[i].x:
			return KUPU_Z - lerpf(KUPU[i].y, KUPU[i - 1].y, clampf((r - KUPU[i].x) / maxf(KUPU[i - 1].x - KUPU[i].x, 0.0001), 0.0, 1.0))
	return KUPU_Z - KUPU[-1].y


static func _moottori(m: Muoto) -> void:
	var kone := _aine("kone")
	var puna := _aine("puna")
	var muovi := _aine("muovi")
	var c := Vector3(AKSELI.x, 0, 0)
	# Kampikammio, sivukansi, pohjalaippa ja jalat kumityynyille.
	var lohko := func(z: float, hx: float, hy: float) -> PackedVector3Array:
		return Muoto.soikio(Vector3(AKSELI.x, 0.140, z), Vector3(hx, 0, 0), Vector3(0, hy, 0), 36, 5.0)
	m.loft([lohko.call(-0.068, 0.076, 0.082), lohko.call(0.040, 0.078, 0.084), lohko.call(0.041, 0.083, 0.089), lohko.call(0.050, 0.083, 0.089), lohko.call(0.051, 0.078, 0.084),
		lohko.call(0.060, 0.074, 0.080), lohko.call(0.066, 0.066, 0.072)], kone, true, 32.0)
	_pysty(m, c + Vector3(0, 0, -0.010), [[0.046, 0.088, 0.064], [0.048, 0.090, 0.066], [0.058, 0.090, 0.066], [0.061, 0.082, 0.060]], kone, 8.0)
	for x: float in [-0.112, 0.022]:
		_pysty(m, Vector3(x, 0, -0.040), [[0.046, 0.024, 0.018], [0.055, 0.024, 0.018], [0.057, 0.022, 0.016]], kone, 6.0, 20)
		_pultti(m, Vector3(x - signf(x + 0.045) * -0.008, 0.057, -0.040), Vector3.UP, 0.0055, _aine("teras"))
	# Punainen tuuletinkoppa ja vetokäynnistimen kupu.
	var piiri := _kopan_piiri()
	m.loft([_koppa(piiri, -0.064, 0.985), _koppa(piiri, -0.068, 1.0), _koppa(piiri, -0.122, 1.0), _koppa(piiri, -0.128, 0.985), _koppa(piiri, KUPU_Z - 0.0005, 0.95)], puna, true, 34.0)
	var kesk := Vector3(AKSELI.x, AKSELI.y, KUPU_Z)
	m.sorvi(kesk, Vector3.FORWARD, KUPU + [Vector2(0.0355, 0.0290), Vector2(0.0340, 0.0296)], puna, 56)
	m.sorvi(kesk, Vector3.FORWARD, [Vector2(0.0340, 0.0294), Vector2(0.0, 0.0294)], _aine("tumma"), 40)
	# Sylinteri rivoituksineen vinosti ylös (+X) ja kansi.
	var ylos := Vector3(-SYL_D.y, SYL_D.x, 0)
	var levy := func(t: float, a: float, b: float) -> PackedVector3Array:
		return Muoto.soikio(SYL + SYL_D * t, ylos * a, Vector3(0, 0, b), 28, 6.0)
	m.loft([levy.call(0.0, 0.040, 0.046), levy.call(0.112, 0.040, 0.046)], kone, true, 32.0)
	for i in 8:
		var t := 0.036 + i * 0.0092
		m.loft([levy.call(t, 0.052, 0.058), levy.call(t + 0.0028, 0.052, 0.058)], kone, true, 32.0)
	m.loft([levy.call(0.110, 0.046, 0.052), levy.call(0.126, 0.046, 0.052), levy.call(0.131, 0.042, 0.048), levy.call(0.133, 0.036, 0.042)], kone, true, 32.0)
	# Tankki, sauma ja korkki.
	var kerma := _aine("kerma")
	_pysty(m, TANKKI_C, TANKKI, kerma, 5.5, 44, 36.0)
	var kor := TANKKI_C + Vector3(-0.004, 0.331, 0.004)
	m.sorvi(kor, Vector3.UP, [Vector2(0.037, -0.002), Vector2(0.034, 0.003), Vector2(0.028, 0.004), Vector2(0.028, 0.006)], kerma, 32)
	var kr := []
	for s: Array in [[0.005, 0.0290, 0.0], [0.006, 0.0318, 1.0], [0.016, 0.0312, 1.0], [0.0195, 0.0285, 0.4], [0.0205, 0.0250, 0.0], [0.0195, 0.0220, 0.0], [0.0200, 0.0040, 0.0]]:
		var q := PackedVector3Array()
		for i in 60:
			var a := TAU * i / 60.0
			q.append(kor + Vector3(cos(a), 0, sin(a)) * (float(s[1]) - (0.0024 if i % 5 >= 3 else 0.0) * float(s[2])) + Vector3(0, s[0], 0))
		kr.append(q)
	m.loft(kr, _aine("teras"), true, 36.0)
	# Ilmansuodatin: kotelo, kannen sauma, imukaula ja kaasutin.
	var ilma := Vector3(0.106, 0, -0.064)
	_pysty(m, ilma, [[0.256, 0.034, 0.036], [0.262, 0.041, 0.044], [0.300, 0.043, 0.046], [0.301, 0.046, 0.049], [0.306, 0.046, 0.049], [0.307, 0.044, 0.047], [0.340, 0.042, 0.045],
		[0.349, 0.037, 0.040], [0.352, 0.028, 0.031]], muovi, 6.0, 36)
	m.putki([Vector3(0.106, 0.262, -0.062), Vector3(0.103, 0.236, -0.060), Vector3(0.090, 0.214, -0.058), Vector3(0.070, 0.204, -0.050)], 0.015, _aine("alu"), 12, 4)
	# Äänenvaimennin suojalevynsä alla sylinterin yläpuolella pesän puolella.
	var vaim := Vector3(0.106, 0, 0.034)
	_pysty(m, vaim, [[0.254, 0.036, 0.032], [0.258, 0.040, 0.036], [0.330, 0.040, 0.036], [0.336, 0.036, 0.032]], _aine("pako"), 4.0, 28)
	_pysty(m, vaim, [[0.268, 0.046, 0.042], [0.2685, 0.0475, 0.0435], [0.336, 0.0475, 0.0435], [0.344, 0.0445, 0.0405], [0.346, 0.038, 0.034]], muovi, 6.0, 32)
	m.putki([Vector3(0.086, 0.258, 0.034), Vector3(0.084, 0.236, 0.032), Vector3(0.076, 0.216, 0.026)], 0.013, _aine("pako"), 12, 4)
	m.sorvi(Vector3(0.150, PAKO.y, PAKO.z), Vector3.RIGHT, [Vector2(0.0150, 0.0), Vector2(0.0150, 0.0030), Vector2(0.0105, 0.0035), Vector2(0.0105, 0.0160), Vector2(0.0088, 0.0160), Vector2(0.0085, 0.004), Vector2(0.0, 0.004)], _aine("pako"), 18)


# --- Pumppupesä -----------------------------------------------------------------------------------------------------------

const PESA_Z := 0.066

static func _pesa(m: Muoto) -> void:
	var pesa := _aine("pesa")
	var teras := _aine("teras")
	var c := Vector3(AKSELI.x, AKSELI.y, PESA_Z)
	m.sorvi(c, Vector3.BACK, [Vector2(0.060, -0.002), Vector2(0.094, 0.000), Vector2(0.100, 0.007), Vector2(0.100, 0.022), Vector2(0.109, 0.024), Vector2(0.109, 0.0320),
		Vector2(0.1065, 0.0323), Vector2(0.1065, 0.0338), Vector2(0.109, 0.0341), Vector2(0.109, 0.0430), Vector2(0.100, 0.045), Vector2(0.0985, 0.064), Vector2(0.094, 0.076),
		Vector2(0.082, 0.086), Vector2(0.060, 0.092), Vector2(0.047, 0.094), Vector2(0.041, 0.098), Vector2(0.036, 0.103), Vector2(0.035, 0.116), Vector2(0.0385, 0.117),
		Vector2(0.0385, 0.121), Vector2(0.0360, 0.122), Vector2(0.0360, 0.140), Vector2(0.0300, 0.140), Vector2(0.0290, 0.105), Vector2(0.0, 0.105)], pesa, 48, 30.0)
	# Kierukka: virtauskanava paksunee kehää pitkin lähtöyhteeseen asti.
	var kier := []
	for i in 22:
		var a := lerpf(-2.35, 1.35, i / 21.0)
		kier.append(Vector3(AKSELI.x + cos(a) * 0.080, AKSELI.y + sin(a) * 0.080, PESA_Z + 0.070))
	m.putki(kier, func(t: float) -> float: return lerpf(0.010, 0.0285, t), pesa, 14, 2)
	# Kaula, laippa ja lähtöyhteen kulmakappale.
	var ylos := func(y: float, hx: float, hz: float, eks: float) -> PackedVector3Array:
		return Muoto.soikio(Vector3(AKSELI.x, y, LAHTO.z), Vector3(hx, 0, 0), Vector3(0, 0, hz), 32, eks)
	m.loft([ylos.call(0.215, 0.046, 0.036, 3.5), ylos.call(0.262, 0.037, 0.033, 3.0), ylos.call(0.282, 0.036, 0.032, 2.6), ylos.call(0.2835, 0.046, 0.041, 4.5), ylos.call(0.2925, 0.046, 0.041, 4.5)], pesa, true, 32.0)
	m.loft([ylos.call(0.2933, 0.046, 0.041, 4.5), ylos.call(0.3010, 0.046, 0.041, 4.5), ylos.call(0.3025, 0.040, 0.037, 2.4), ylos.call(0.312, 0.0375, 0.0365, 2.0), ylos.call(0.328, 0.0375, 0.0365, 2.0),
		ylos.call(0.342, 0.0350, 0.0345, 2.0), ylos.call(0.350, 0.0310, 0.0310, 2.0), ylos.call(0.356, 0.0310, 0.0310, 2.0)], pesa, true, 32.0)
	for q: Vector2 in [Vector2(-0.037, -0.033), Vector2(0.037, -0.033), Vector2(-0.037, 0.033), Vector2(0.037, 0.033)]:
		_pultti(m, Vector3(AKSELI.x + q.x, 0.3012, LAHTO.z + q.y), Vector3.UP, 0.0048, teras)
	var suu := Vector3(AKSELI.x, LAHTO.y, LAHTO.z)
	var pr := [Vector2(0.0315, 0.0), Vector2(0.0315, 0.043), Vector2(0.0365, 0.044), Vector2(0.0365, 0.050)]
	for i in 5:  # kierre letkuliittimelle
		pr.append_array([Vector2(0.0335, 0.0515 + i * 0.0050), Vector2(0.0350, 0.0540 + i * 0.0050)])
	pr.append_array([Vector2(0.0335, 0.078), Vector2(0.0290, 0.078), Vector2(0.0280, 0.040), Vector2(0.0, 0.040)])
	m.sorvi(suu, Vector3.LEFT, pr, pesa, 32, 30.0)
	# Täyttötulppa kulmakappaleen päällä: uurrettu kaulus ja neliönuppi.
	var tk := []
	for s: Array in [[0.356, 0.034, 0.0], [0.357, 0.0365, 1.0], [0.3655, 0.0365, 1.0], [0.3670, 0.034, 0.0], [0.3670, 0.014, 0.0]]:
		var q := PackedVector3Array()
		for i in 48:
			var a := TAU * i / 48.0
			q.append(Vector3(AKSELI.x + cos(a) * (float(s[1]) - (0.0022 if i % 6 >= 4 else 0.0) * float(s[2])), s[0], LAHTO.z + sin(a) * (float(s[1]) - (0.0022 if i % 6 >= 4 else 0.0) * float(s[2]))))
		tk.append(q)
	m.loft(tk, pesa, true, 34.0)
	_pysty(m, Vector3(AKSELI.x, 0, LAHTO.z), [[0.366, 0.0115, 0.0115], [0.378, 0.0105, 0.0105], [0.380, 0.008, 0.008]], _aine("muovi"), 8.0, 20)
	# Laipan korvat ja pultit, jalka kumityynylle ja tyhjennystulppa.
	for i in 6:
		var a := TAU * (i + 0.5) / 6.0
		var q := c + Vector3(cos(a) * 0.108, sin(a) * 0.108, 0.0)
		m.sorvi(q, Vector3.BACK, [Vector2(0.0, 0.0225), Vector2(0.0125, 0.0225), Vector2(0.0125, 0.0445), Vector2(0.0, 0.0445)], pesa, 16)
		_pultti(m, q + Vector3(0, 0, 0.0445), Vector3.BACK, 0.0055, teras)
	_pysty(m, Vector3(AKSELI.x, 0, 0.118), [[0.046, 0.026, 0.017], [0.052, 0.026, 0.017], [0.060, 0.018, 0.014], [0.078, 0.016, 0.014]], pesa, 5.0, 20)
	m.sorvi(c + Vector3(0, -0.076, 0.082), Vector3(0, -0.45, 0.9).normalized(), [Vector2(0.0135, 0.0), Vector2(0.0135, 0.007), Vector2(0.0, 0.007)], pesa, 16)
	_pultti(m, c + Vector3(0, -0.0792, 0.0883), Vector3(0, -0.45, 0.9).normalized(), 0.0085, teras)


# --- Pienet osat, jotka piirretään vain läheltä ---------------------------------------------------------------------------

static func _pikkuosat(m: Muoto) -> void:
	var tumma := _aine("tumma")
	var teras := _aine("teras")
	var muovi := _aine("muovi")
	# Käynnistimen kuvun säteittäiset raot, kopan raot ja keskitarra.
	for i in 28:
		var a := TAU * i / 28.0
		var u := Vector3(cos(a), sin(a), 0)
		var siv := Vector3(-sin(a), cos(a), 0)
		var renkaat := []
		for k in 5:
			var r := lerpf(0.0425, 0.0765, k / 4.0)
			renkaat.append(Muoto.soikio(Vector3(AKSELI.x, AKSELI.y, _kuvun_z(r)) + u * r, siv * (0.0030 if k > 0 and k < 4 else 0.0018), Vector3(0, 0, 0.0008), 8))
		m.loft(renkaat, tumma)
	for i in 3:
		for k in 2:
			var q := Vector3(AKSELI.x + 0.058 + i * 0.0135, AKSELI.y + 0.050 + k * 0.021, -0.1290)
			m.tanko(q + Vector3(0, -0.0065, 0), q + Vector3(0, 0.0065, 0), 0.0026, tumma, -1.0, 6)
	var eteen := Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD)  # luettavissa vetokäynnistimen puolelta
	var ek := Vector3(AKSELI.x, AKSELI.y, KUPU_Z - 0.0296)
	_teksti(m, "GX120", 0.0070, Transform3D(eteen, ek + Vector3(0, 0.0165, 0)), _aine("valko"))
	_teksti(m, "HONDA", 0.0082, Transform3D(eteen, ek + Vector3(0, 0.0040, 0)), _aine("valko"))
	_teksti(m, "4.0", 0.0150, Transform3D(eteen, ek + Vector3(0, -0.0145, 0)), _aine("tarra"))
	# Tankin kyljen merkki ja mallikyltti (-X), varoitustarra käynnistimen puolella.
	var kylki := Vector3(TANKKI_C.x - 0.0905, 0.300, TANKKI_C.z)
	var kalt := Vector3(-0.0325, 0.0025, 0).normalized()  # tankin kylki kallistuu hieman sisään
	var kb := Basis(Vector3.BACK, kalt.cross(Vector3.BACK), kalt)
	_teksti(m, "HONDA", 0.0165, Transform3D(kb, kylki + kalt * 0.0003 + Vector3(0, 0.0015, 0)), _aine("tarra"), 1.12)
	m.loft([0.0, 0.0008].map(func(s: float) -> PackedVector3Array:
		return Muoto.soikio(kylki + kalt * (s - 0.0002) + kb.y * -0.0205, kb.x * 0.044, kb.y * 0.0058, 24, 14.0)), tumma)
	_teksti(m, "WB20X", 0.0080, Transform3D(kb, kylki + kalt * 0.0007 + kb.y * -0.0205), _aine("valko"))
	var paaty := Vector3(TANKKI_C.x + 0.030, 0.291, TANKKI_C.z - 0.0772)
	for i in 6:
		var y := paaty.y + 0.0105 - i * 0.0042
		m.tanko(Vector3(paaty.x - 0.026, y, paaty.z), Vector3(paaty.x + (0.026 if i % 3 != 2 else 0.008), y, paaty.z), 0.0007, tumma, -1.0, 4)
	# Vetokäynnistimen kahva ja naru.
	var lahto := Vector3(AKSELI.x + 0.078, AKSELI.y + 0.028, -0.133)
	var nd := Vector3(0.86, 0.30, -0.42).normalized()
	m.sorvi(lahto, nd, [Vector2(0.0125, -0.008), Vector2(0.0125, 0.004), Vector2(0.009, 0.007), Vector2(0.004, 0.007), Vector2(0.0, 0.007)], muovi, 16)
	var kahva_c := lahto + nd * 0.024
	m.sorvi(lahto, nd, [Vector2(0.0065, 0.006), Vector2(0.0075, 0.018), Vector2(0.0, 0.024)], muovi, 12)
	var ks := nd.cross(Vector3(0.2, 0.3, 1.0)).normalized()
	var kx := ks.cross(nd).normalized()
	var kahva := []
	for s: Array in [[-0.036, 0.004], [-0.034, 0.0080], [-0.026, 0.0105], [-0.010, 0.0092], [0.0, 0.0096], [0.010, 0.0092], [0.026, 0.0105], [0.034, 0.0080], [0.036, 0.004]]:
		kahva.append(Muoto.soikio(kahva_c + ks * float(s[0]) + nd * absf(float(s[0])) * -0.10, kx * float(s[1]), nd * float(s[1]), 14, 2.6))
	m.loft(kahva, muovi)
	# Punainen pysäytyskytkin, sytytysyksikkö ja johdot kampikammion kyljessä (-X).
	var kyt := Vector3(AKSELI.x - 0.082, AKSELI.y + 0.034, -0.086)
	m.sorvi(kyt, Vector3.LEFT, [Vector2(0.0155, 0.0), Vector2(0.0155, 0.010), Vector2(0.0130, 0.0125), Vector2(0.0, 0.0125)], muovi, 20)
	m.sorvi(kyt + Vector3(-0.012, 0, 0), Vector3.LEFT, [Vector2(0.0110, 0.0), Vector2(0.0105, 0.010), Vector2(0.0085, 0.0125), Vector2(0.0, 0.0130)], _aine("tarra"), 18)
	var ker := AKSELI.x - 0.078
	m.levy(Muoto.pyorista([Vector2(-0.040, 0.135), Vector2(-0.012, 0.135), Vector2(-0.012, 0.182), Vector2(-0.040, 0.182)], 0.004, 3), 0.009, 0.002, muovi, ker - 0.006, 2)
	for i in 3:
		m.tanko(Vector3(ker - 0.0155, 0.146 + i * 0.012, -0.036), Vector3(ker - 0.0155, 0.146 + i * 0.012, -0.016), 0.0014, _aine("kone"), -1.0, 5)
	m.putki([kyt + Vector3(-0.006, -0.012, 0.004), Vector3(ker - 0.020, 0.150, -0.068), Vector3(ker - 0.018, 0.122, -0.052), Vector3(ker - 0.012, 0.126, -0.030), Vector3(ker - 0.008, 0.138, -0.026)], 0.0022, muovi, 6, 6)
	m.putki([Vector3(ker - 0.010, 0.180, -0.020), Vector3(ker - 0.018, 0.196, -0.006), Vector3(ker - 0.016, 0.190, 0.012), Vector3(ker - 0.006, 0.176, 0.020)], 0.0018, _aine("keltainen"), 6, 6)
	m.levy(Muoto.pyorista([Vector2(0.004, 0.150), Vector2(0.030, 0.150), Vector2(0.034, 0.186), Vector2(0.008, 0.190)], 0.004, 3), 0.004, 0.001, _aine("kone"), ker - 0.003, 2)
	_pultti(m, Vector3(ker - 0.007, 0.168, 0.018), Vector3.LEFT, 0.0042, teras)
	# Öljytulppa siipineen, kannen pultit ja sytytystulppa johtoineen.
	var od := Vector3(-0.95, 0.31, 0).normalized()
	m.sorvi(Vector3(ker + 0.001, 0.092, 0.024), od, [Vector2(0.0155, -0.004), Vector2(0.0150, 0.008), Vector2(0.0125, 0.0085), Vector2(0.0125, 0.013), Vector2(0.0, 0.014)], muovi, 18)
	m.levy(Muoto.pyorista([Vector2(0.012, 0.094), Vector2(0.036, 0.094), Vector2(0.036, 0.100), Vector2(0.012, 0.100)], 0.002, 2), 0.008, 0.001, muovi, ker - 0.017, 1)
	var ylos := Vector3(-SYL_D.y, SYL_D.x, 0)
	var kansi := SYL + SYL_D * 0.1315
	for sy: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_pultti(m, kansi - SYL_D * 0.003 + ylos * 0.034 * sy + Vector3(0, 0, 0.040 * sz), SYL_D, 0.0046, teras)
	var tulppa := SYL + SYL_D * 0.118 + Vector3(0, 0, -0.052)
	m.sorvi(tulppa, Vector3.FORWARD, [Vector2(0.0085, 0.0), Vector2(0.0085, 0.004), Vector2(0.0060, 0.005), Vector2(0.0055, 0.010)], _aine("valko"), 12)
	m.sorvi(tulppa + Vector3(0, 0, -0.008), Vector3.FORWARD, [Vector2(0.0085, 0.0), Vector2(0.0085, 0.020), Vector2(0.0055, 0.024), Vector2(0.0, 0.025)], muovi, 12)
	m.putki([tulppa + Vector3(0, 0, -0.030), tulppa + Vector3(0.004, -0.010, -0.046), tulppa + Vector3(-0.012, -0.034, -0.052), Vector3(AKSELI.x + 0.098, 0.170, -0.108)], 0.0032, muovi, 8, 6)
	# Ilmansuodattimen siipimutteri ja kotelon jäähdytysrivat.
	var im := Vector3(0.106, 0.352, -0.064)
	m.sorvi(im, Vector3.UP, [Vector2(0.0075, 0.0), Vector2(0.0070, 0.0025), Vector2(0.0032, 0.0025), Vector2(0.0032, 0.020), Vector2(0.0, 0.021)], teras, 12)
	m.levy(Muoto.pyorista([Vector2(-0.078, 0.3575), Vector2(-0.050, 0.3575), Vector2(-0.053, 0.367), Vector2(-0.062, 0.361), Vector2(-0.066, 0.361), Vector2(-0.075, 0.367)], 0.0012, 2), 0.0014, 0.0004, teras, 0.106, 1)
	for i in 8:
		var z := -0.098 + i * 0.0095
		m.tanko(Vector3(0.1487, 0.268, z), Vector3(0.1495, 0.294, z), 0.0013, muovi, -1.0, 5)
	# Äänenvaimentimen suojan raot kyljessä ja päällä.
	for i in 5:
		var z := 0.004 + i * 0.0125
		if i > 1 and absf(z - PAKO.z) > 0.017:
			m.loft([Muoto.soikio(Vector3(0.1536, 0.282, z), Vector3(0, 0, 0.0028), Vector3(0.0006, 0, 0), 8), Muoto.soikio(Vector3(0.1536, 0.328, z), Vector3(0, 0, 0.0028), Vector3(0.0006, 0, 0), 8)], tumma)
	_pultti(m, PULTTI - Vector3(0.0056, 0, 0), Vector3.RIGHT, 0.0062, teras)
	for i in 5:
		var x := 0.082 + i * 0.012
		m.loft([Muoto.soikio(Vector3(x, 0.3462, 0.010), Vector3(0.0028, 0, 0), Vector3(0, 0.0005, 0), 8), Muoto.soikio(Vector3(x, 0.3462, 0.058), Vector3(0.0028, 0, 0), Vector3(0, 0.0005, 0), 8)], tumma)
	# Pesän kylkeen valettu virtausnuoli ja kokomerkintä.
	_teksti(m, "50", 0.013, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(AKSELI.x - 0.0374, 0.272, LAHTO.z)), _aine("alu"))


# --- Letkut ---------------------------------------------------------------------------------------------------------------

## Letkuliitin yhteen suulla: mutteri, sakarat ja letkunkiristin ruuveineen. a = suu, d = suunta ulos.
static func _liitin(m: Muoto, a: Vector3, d: Vector3, letku: float) -> void:
	var alu := _aine("alu")
	m.sorvi(a, d, [Vector2(0.0385, -0.018), Vector2(0.0425, -0.017), Vector2(0.0425, 0.004), Vector2(0.0370, 0.007), Vector2(0.0300, 0.008)], alu, 28, 30.0)
	var x := d.cross(Vector3.UP).normalized()
	var y := x.cross(d).normalized()
	for i in 3:
		var an := TAU * i / 3.0 + 0.5
		var u := x * cos(an) + y * sin(an)
		m.loft([-0.013, 0.000].map(func(s: float) -> PackedVector3Array: return Muoto.soikio(a + d * s + u * 0.046, u * 0.008, u.cross(d) * 0.006, 12, 4.0)), alu)
	m.sorvi(a + d * 0.030, d, [Vector2(letku + 0.0005, 0.0), Vector2(letku + 0.0030, 0.0005), Vector2(letku + 0.0030, 0.0115), Vector2(letku + 0.0005, 0.012)], _aine("teras"), 28, 30.0)
	var kr := a + d * 0.036 + (x * 0.5 + y * 0.87) * (letku + 0.006)
	m.tanko(kr - x * 0.010, kr + x * 0.012, 0.0048, _aine("teras"), -1.0, 8)


## Rivoitettu imuletku pisteitä pitkin: suu (pumpun imuyhde), sitten maan ja veden kautta siivilään. Rivat vain pinnan päällä (y > vesi).
static func imuletku(pts: Array, vesi := -INF) -> ArrayMesh:
	var m := Muoto.new()
	var a: Vector3 = pts[0]
	_liitin(m, a, ((pts[1] as Vector3) - a).normalized(), LETKU_R)
	var p := _tasavali(pts, 0.009)
	var pinta := p.size()
	while pinta > 40 and (p[pinta - 1] as Vector3).y < vesi - 0.1:
		pinta -= 1
	var veden_alla := []
	for i in range(pinta - 1, p.size(), 12):
		veden_alla.append(p[i])
	veden_alla.append(p[-1])
	m.loft(_renkaat(p.slice(0, pinta), func(i: int) -> float: return LETKU_R + (0.0034 if i % 2 == 0 else 0.0), 16), _aine("imuletku"), true, 30.0)
	if veden_alla.size() > 2:
		m.loft(_renkaat(veden_alla, func(_i: int) -> float: return LETKU_R + 0.002, 10), _aine("imuletku"), true, 60.0)
	# Siivilä: reikäinen kori letkun päässä.
	var e: Vector3 = p[-1]
	var ed := (e - (p[-4] as Vector3)).normalized()
	m.sorvi(e, ed, [Vector2(0.034, -0.03), Vector2(0.036, 0.0), Vector2(0.056, 0.012), Vector2(0.058, 0.02), Vector2(0.058, 0.115), Vector2(0.050, 0.125), Vector2(0.0, 0.127)], _aine("muovi"), 24, 30.0)
	var x := ed.cross(Vector3.UP).normalized()
	var y := x.cross(ed).normalized()
	for i in 16:
		for k in 5:
			var an := TAU * (i + 0.5 * (k % 2)) / 16.0
			var u := x * cos(an) + y * sin(an)
			m.sorvi(e + ed * (0.030 + k * 0.018) + u * 0.0578, u, [Vector2(0.0050, 0.0), Vector2(0.0045, 0.0006), Vector2(0.0, 0.0006)], _aine("kone"), 6)
	return m.verkko()


## Letkun poikkileikkaukset pisteissä p: kiertymätön kehys kulkee letkun mukana. sade(i) = säde pisteessä i.
static func _renkaat(p: Array, sade: Callable, seg: int) -> Array:
	var g := []
	var nrm := Vector3.UP
	for i in p.size():
		var tan := ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
		if i == 0 and absf(tan.y) > 0.9:
			nrm = Vector3.RIGHT
		nrm = (nrm - tan * nrm.dot(tan)).normalized()
		var r: float = sade.call(i)
		g.append(Muoto.soikio(p[i], nrm * r, tan.cross(nrm) * r, seg))
	return g


## Litteä täyttöletku pisteitä pitkin: pullea pumpulla ja paljun laidalla, maassa oman painonsa litistämä. litteys(piste) = 0..1.
static func painejohto(pts: Array, litteys: Callable) -> ArrayMesh:
	var m := Muoto.new()
	var a: Vector3 = pts[0]
	_liitin(m, a, ((pts[1] as Vector3) - a).normalized(), 0.027)
	var tih := _tasavali(pts, 0.03)
	var p := [tih[0]]  # tiheästi vain mutkissa: suora osa pitkin pihaa harvoin renkain
	for i in range(1, tih.size() - 1):
		var v0: Vector3 = (tih[i] as Vector3) - (p[-1] as Vector3)
		if v0.length() > 0.45 or v0.angle_to((tih[i + 1] as Vector3) - (tih[i] as Vector3)) > 0.055:
			p.append(tih[i])
	p.append(tih[-1])
	var g := []
	for i in p.size():
		var tan := ((p[mini(i + 1, p.size() - 1)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
		var siv := tan.cross(Vector3.UP)
		siv = siv.normalized() if siv.length() > 0.05 else Vector3.RIGHT
		var l: float = litteys.call(p[i])
		g.append(Muoto.soikio(p[i], siv * lerpf(0.027, 0.036, l), siv.cross(tan) * lerpf(0.027, 0.015, l), 12, 2.2))
	m.loft(g, _aine("painejohto"), true, 60.0)
	return m.verkko()


## Catmull-Rom-käyrä tasavälein (m).
static func _tasavali(pts: Array, vali: float) -> Array:
	var k := Muoto.kaari(pts, 24)
	var out := [k[0]]
	var jaa := vali
	for i in range(1, k.size()):
		var a := k[i - 1]
		var l := a.distance_to(k[i])
		var s := jaa
		while s <= l:
			out.append(a.lerp(k[i], s / l))
			s += vali
		jaa = s - l
	if (out[-1] as Vector3).distance_to(k[k.size() - 1]) > vali * 0.3:
		out.append(k[k.size() - 1])
	return out
