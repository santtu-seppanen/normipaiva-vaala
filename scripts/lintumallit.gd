extends RefCounted
## Lintubongauksen linnut (lintu_game.gd): kuikka, kalalokki, kalatiira, telkkäpari ja kalasääski valokuvien mukaan
## (docs/tekijanoikeudet.md). Vartalo, pää ja siivet ovat poikkileikkauksista laskettuja verkkoja, värit pisteväreinä ja terävät
## kuviot (kuikan ruudut, telkän poskilaikku, silmät) omina paloina pinnan päällä. Siivessä on kaksi niveltä: olka ja ranne.
## Katse +Z, Y ylös; uivilla origo on vesirajassa, lentävillä vartalon keskellä. luo() rakentaa, siivet() kääntää.
## Verkot lasketaan kerran (static) ja jaetaan.

const Muoto := preload("res://scripts/muoto.gd")

static var _verkot := {}
static var _mat: StandardMaterial3D

const MUSTA := Color(0.035, 0.035, 0.04)
const VALKO := Color(0.95, 0.95, 0.93)


## Kappale avainrenkaista [keskipiste (z, y), leveys, ylös, alas]; rengastaso pystyssä (vartalo) tai polkua vasten (kaula).
class Kpl:
	var g: Array[PackedVector3Array] = []
	var n: Array[PackedVector3Array] = []
	var seg := 28

	func _init(av: Array, sub := 6, seg_ := 28, kaula := false) -> void:
		seg = seg_
		var c := Muoto.kaari(av.map(func(q: Array) -> Vector3: return Vector3(0, q[1], q[0])), sub)
		var r := Muoto.kaari(av.map(func(q: Array) -> Vector3: return Vector3(q[2], q[3], q[4])), sub)
		for i in c.size():
			var tan := (c[mini(i + 1, c.size() - 1)] - c[maxi(i - 1, 0)]).normalized() if kaula else Vector3.BACK
			var ylos := tan.cross(Vector3.RIGHT).normalized()
			var q := PackedVector3Array()
			for k in seg:
				var a := TAU * k / seg
				var s := sin(a)
				q.append(c[i] + Vector3(maxf(r[i].x, 0.0005) * cos(a), 0, 0) + ylos * s * maxf(r[i].y if s > 0.0 else r[i].z, 0.0005))
			g.append(q)
		for i in g.size():
			var q := PackedVector3Array()
			var kesk := c[i]
			for k in seg:
				var du := g[mini(i + 1, g.size() - 1)][k] - g[maxi(i - 1, 0)][k]
				var dv := g[i][(k + 1) % seg] - g[i][(k - 1 + seg) % seg]
				var m := du.cross(dv).normalized()
				q.append(m if m.dot(g[i][k] - kesk) >= 0.0 else -m)
			n.append(q)

	## Piste ja normaali: u 0..1 pituussuunnassa, a kulma (0 = +X kylki, PI/2 = selkä, -PI/2 = vatsa).
	func kohta(u: float, a: float) -> Array:
		var fi := clampf(u, 0.0, 1.0) * (g.size() - 1)
		var i := mini(int(fi), g.size() - 2)
		var fk := fposmod(a, TAU) / TAU * seg
		var k := int(fk) % seg
		var k2 := (k + 1) % seg
		var ti := fi - i
		var tk := fk - int(fk)
		return [g[i][k].lerp(g[i][k2], tk).lerp(g[i + 1][k].lerp(g[i + 1][k2], tk), ti),
			n[i][k].lerp(n[i][k2], tk).lerp(n[i + 1][k].lerp(n[i + 1][k2], tk), ti).normalized()]

	func lisaa(st: SurfaceTool, vari: Callable) -> void:
		var v: Array[PackedColorArray] = []
		for i in g.size():
			var q := PackedColorArray()
			for k in seg:
				q.append(vari.call(float(i) / (g.size() - 1), wrapf(TAU * k / seg, -PI, PI), g[i][k]))
			v.append(q)
		for i in g.size() - 1:
			for k in seg:
				var k2 := (k + 1) % seg
				for t: Array in [[i, k], [i + 1, k], [i + 1, k2], [i, k], [i + 1, k2], [i, k2]]:
					st.set_color(v[t[0]][t[1]])
					st.set_normal(n[t[0]][t[1]])
					st.add_vertex(g[t[0]][t[1]])

	## Terävärajainen nelikulmio pinnan päällä (molemmat kyljet).
	func laikku(st: SurfaceTool, u0: float, u1: float, a0: float, a1: float, vari: Color, vino := 0.0, m := 3) -> void:
		for sx in 2:
			for j in m:
				var s0 := float(j) / m
				var s1 := float(j + 1) / m
				var q := []
				for e: Array in [[0.0, s0], [1.0, s0], [1.0, s1], [0.0, s1]]:
					var a := lerpf(a0, a1, e[1])
					var o := kohta(lerpf(u0, u1, e[0]) + vino * e[1], a if sx == 0 else PI - a)
					q.append([o[0] + o[1] * 0.0009, o[1]])
				for t: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(vari)
					st.set_normal(q[t][1])
					st.add_vertex(q[t][0])

	## Pyöreä laikku tai silmä (säde metreinä), hieman kupera.
	func piste(st: SurfaceTool, u: float, a: float, r: float, vari: Color, irti := 0.0008, soikeus := 1.0) -> void:
		for sx in 2:
			var o := kohta(u, a if sx == 0 else PI - a)
			var nr: Vector3 = o[1]
			var x := nr.cross(Vector3.UP).normalized() * r
			var y := x.cross(nr).normalized() * r * soikeus
			var p: Vector3 = o[0] + nr * irti
			for k in 14:
				var e0 := TAU * k / 14.0
				var e1 := TAU * (k + 1) / 14.0
				for t: Array in [[p + nr * r * 0.35, nr], [p + x * cos(e0) + y * sin(e0), (nr + x / r * cos(e0) * 0.6).normalized()],
						[p + x * cos(e1) + y * sin(e1), (nr + x / r * cos(e1) * 0.6).normalized()]]:
					st.set_color(vari)
					st.set_normal(t[1])
					st.add_vertex(t[0])


static func _st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _materiaali() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.75
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat


## Siiven osa: leikkaukset [x, etureuna z, takareuna z, paksuus], väri(x 0..1, jänne 0 edessä..1 takana, yläpinta).
static func _siipi(st: SurfaceTool, leik: Array, s: float, vari: Callable, sub := 6, nc := 10) -> void:
	var pk := Muoto.kaari(leik.map(func(q: Array) -> Vector3: return Vector3(q[0], q[1], q[2])), sub)
	var tk := Muoto.kaari(leik.map(func(q: Array) -> Vector3: return Vector3(q[3], 0, 0)), sub)
	var ala: Array = []
	for i in pk.size():
		var rivi := []
		for k in nc + 1:
			var c := float(k) / nc
			var z := lerpf(pk[i].y, pk[i].z, c)
			var kaari := (pk[i].y - pk[i].z) * 0.07 * sin(PI * pow(c, 0.7))  # siiven kuperuus
			var pak := tk[i].x * sqrt(c) * (1.0 - c) * 1.6
			rivi.append([Vector3(s * pk[i].x, kaari + pak, z), Vector3(s * pk[i].x, kaari - pak * 0.3 - 0.0006, z)])
		ala.append(rivi)
	for i in ala.size() - 1:
		for k in nc:
			for puoli in 2:
				var q := []
				for e: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					q.append([ala[e[0]][e[1]][puoli], vari.call(float(e[0]) / (ala.size() - 1), float(e[1]) / nc, puoli == 0)])
				var nr: Vector3 = ((q[2][0] - q[0][0]) as Vector3).cross(q[3][0] - q[1][0]).normalized()
				if (nr.y > 0.0) != (puoli == 0):
					nr = -nr
				for t: int in [0, 1, 2, 0, 2, 3]:
					st.set_color(q[t][1])
					st.set_normal(nr)
					st.add_vertex(q[t][0])


## Yksittäinen sulka: juuri a -> kärki b (xz-tasossa), leveys, raidat vuorotellen alapinnalla.
static func _sulka(st: SurfaceTool, a: Vector3, b: Vector3, lev: float, yla: Color, alav: Color, raita := Color(0, 0, 0, 0), raitoja := 0) -> void:
	var d := b - a
	var sivu := Vector3(d.z, 0, -d.x).normalized() * lev
	var m := 10
	for i in m:
		var t0 := float(i) / m
		var t1 := float(i + 1) / m
		var w0 := (1.0 if t0 < 0.8 else sqrt(maxf(1.0 - pow((t0 - 0.8) / 0.2, 2.0), 0.0))) * lerpf(0.8, 1.0, minf(t0 * 3.0, 1.0))
		var w1 := (1.0 if t1 < 0.8 else sqrt(maxf(1.0 - pow((t1 - 0.8) / 0.2, 2.0), 0.0))) * lerpf(0.8, 1.0, minf(t1 * 3.0, 1.0))
		var q := [a + d * t0 - sivu * w0, a + d * t0 + sivu * w0, a + d * t1 + sivu * w1, a + d * t1 - sivu * w1]
		var tumma := raitoja > 0 and int(t0 * raitoja * 2.0) % 2 == 1
		for puoli in 2:
			for t: int in [0, 1, 2, 0, 2, 3]:
				st.set_color((yla.lerp(raita, 0.12) if tumma else yla) if puoli == 0 else (raita if tumma else alav))
				st.set_normal(Vector3.UP if puoli == 0 else Vector3.DOWN)
				st.add_vertex(q[t] + Vector3(0, 0.0 if puoli == 0 else -0.0012, 0))


## Nokka: kartiomainen kappale, kärki eri värillä.
static func _nokka(st: SurfaceTool, av: Array, vari: Color, karki: Color, raja := 2.0) -> void:
	Kpl.new(av, 4, 12).lisaa(st, func(u: float, _a: float, _p: Vector3) -> Color: return vari if u < raja else karki)


static func _verkko(avain: String, tee: Callable) -> Mesh:
	if not _verkot.has(avain):
		var st := _st()
		tee.call(st)
		_verkot[avain] = st.commit()
	return _verkot[avain]


static func _osa(p: Node3D, avain: String, tee: Callable) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _verkko(avain, tee)
	mi.material_override = _materiaali()
	p.add_child(mi)
	return mi


# ---------- Lajit ----------

static func _kuikka(st: SurfaceTool) -> void:
	var runko := Kpl.new([[-0.345, 0.02, 0.012, 0.006, 0.008], [-0.3, 0.024, 0.045, 0.022, 0.03], [-0.21, 0.02, 0.09, 0.062, 0.075],
		[-0.09, 0.018, 0.114, 0.094, 0.1], [0.03, 0.016, 0.112, 0.092, 0.1], [0.12, 0.018, 0.088, 0.072, 0.085],
		[0.178, 0.022, 0.05, 0.045, 0.055], [0.197, 0.022, 0.006, 0.006, 0.006]], 6, 36)
	runko.lisaa(st, func(u: float, a: float, p: Vector3) -> Color:
		if p.z > 0.12 and sin(a) < 0.8:  # rinta: hienot juovat (kaulassa) sulautuvat harmaaksi
			return VALKO.lerp(MUSTA, 0.4 * clampf(absf(p.x) / 0.05, 0.0, 1.0))
		if p.y < (0.022 if p.z < -0.16 and p.z > -0.27 else -0.012):
			return VALKO
		return MUSTA.lerp(Color(0.12, 0.11, 0.1), smoothstep(0.6, 1.0, u) * 0.4))
	# Selän valkoiset ruudut: kaksi tikasmaista riviä kummallakin puolella, takana ja kyljissä pieniä pisteitä.
	for i in 11:
		var u := 0.47 + i * 0.0255
		var k := 1.0 - absf(i - 5.0) / 9.0
		runko.laikku(st, u, u + 0.0155, 0.72 - 0.16 * k, 0.76 + 0.13 * k, VALKO, 0.004)
		if i < 9:
			runko.laikku(st, u + 0.02, u + 0.033, 1.02, 1.02 + 0.2 * k, VALKO, 0.003)
	for i in 34:
		var h := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var h2 := fposmod(sin(i * 78.233) * 12543.123, 1.0)
		runko.piste(st, 0.2 + h * 0.25 if i < 22 else 0.45 + h * 0.25, 0.25 + h2 * (0.95 if i < 22 else 0.22), 0.0026, VALKO, 0.0004)
	var kaula := Kpl.new([[0.1, 0.03, 0.062, 0.05, 0.06], [0.137, 0.075, 0.05, 0.045, 0.047], [0.148, 0.125, 0.0375, 0.036, 0.036],
		[0.146, 0.175, 0.0335, 0.034, 0.034], [0.15, 0.225, 0.034, 0.034, 0.034]], 7, 60, true)
	var harmaa := Color(0.45, 0.42, 0.385)
	kaula.lisaa(st, func(u: float, a: float, p: Vector3) -> Color:
		var edesta := absf(wrapf(a + PI / 2.0, -PI, PI))  # 0 = kurkku, PI = niska
		if u < 0.42 and edesta < 1.9:  # rinnan hienot juovat, keskellä valkoinen
			return VALKO if edesta < 0.3 else (MUSTA if fmod(edesta * 2.4, 1.0) < 0.45 else VALKO)
		if edesta < 0.78:
			return MUSTA if u < 0.86 or edesta > 0.7 else MUSTA.lerp(harmaa, 0.3)
		if edesta < 1.62:
			return VALKO if fmod((edesta - 0.78) * 2.39, 1.0) < 0.45 else MUSTA
		return harmaa if u > 0.35 else harmaa.lerp(MUSTA, 0.75))
	var paa := Kpl.new([[0.103, 0.228, 0.003, 0.003, 0.003], [0.113, 0.229, 0.02, 0.021, 0.021], [0.138, 0.234, 0.034, 0.034, 0.034],
		[0.165, 0.236, 0.037, 0.034, 0.036], [0.19, 0.232, 0.031, 0.027, 0.031], [0.212, 0.226, 0.02, 0.018, 0.021], [0.23, 0.221, 0.011, 0.01, 0.012]], 5, 28)
	paa.lisaa(st, func(u: float, a: float, _p: Vector3) -> Color:
		return Color(0.13, 0.1, 0.085).lerp(harmaa, clampf((1.0 - u) * 1.45 + maxf(sin(a), 0.0) * 0.2 - 0.12, 0.0, 1.0)) if sin(a) > -0.88 or u < 0.45 else MUSTA)
	paa.piste(st, 0.68, 0.34, 0.0058, Color(0.55, 0.1, 0.07), 0.0004)
	paa.piste(st, 0.68, 0.34, 0.0032, MUSTA, 0.0018)
	_nokka(st, [[0.222, 0.2215, 0.0105, 0.01, 0.0115], [0.25, 0.2195, 0.0065, 0.0075, 0.008], [0.285, 0.2165, 0.0035, 0.004, 0.0045], [0.302, 0.2145, 0.0008, 0.0008, 0.0008]],
		Color(0.09, 0.09, 0.1), MUSTA)


static func _telkka_ui(st: SurfaceTool, koiras: bool) -> void:
	var kylki := VALKO if koiras else Color(0.4, 0.4, 0.415)
	var selka := MUSTA if koiras else Color(0.27, 0.26, 0.26)
	var paavari := Color(0.02, 0.09, 0.055) if koiras else Color(0.22, 0.115, 0.06)
	var runko := Kpl.new([[-0.232, 0.052, 0.004, 0.003, 0.003], [-0.21, 0.046, 0.026, 0.009, 0.012], [-0.17, 0.034, 0.05, 0.026, 0.04], [-0.1, 0.02, 0.083, 0.06, 0.07],
		[-0.01, 0.016, 0.096, 0.078, 0.08], [0.07, 0.016, 0.088, 0.07, 0.08], [0.122, 0.022, 0.06, 0.05, 0.065], [0.148, 0.026, 0.028, 0.027, 0.035], [0.156, 0.026, 0.004, 0.004, 0.004]], 6, 36)
	runko.lisaa(st, func(u: float, a: float, p: Vector3) -> Color:
		if u < 0.27 + 0.05 * maxf(-sin(a), 0.0):
			return selka if koiras else selka.lerp(kylki, 0.3)
		if p.z > 0.075 and a < 1.15:
			return VALKO if koiras else Color(0.72, 0.72, 0.71)
		return selka if absf(wrapf(a - PI / 2.0, -PI, PI)) < 0.72 else kylki)
	if koiras:  # hartiahöyhenten mustat viirut valkoisella
		for i in 7:
			runko.laikku(st, 0.44 + i * 0.043, 0.451 + i * 0.043, 0.5, 0.86, MUSTA, 0.035)
	else:
		runko.laikku(st, 0.36, 0.47, 0.42, 0.66, VALKO, 0.02)
	# Siivenkärjet pyrstön päällä.
	for s: float in [-1.0, 1.0]:
		_sulka(st, Vector3(s * 0.035, 0.074, -0.1), Vector3(s * 0.014, 0.062, -0.225), 0.016, selka, selka)
	Kpl.new([[0.062, 0.06, 0.05, 0.04, 0.05], [0.082, 0.1, 0.041, 0.036, 0.04], [0.092, 0.135, 0.036, 0.034, 0.036]], 5, 28, true).lisaa(st,
		func(u: float, _a: float, _p: Vector3) -> Color: return VALKO if u < 0.62 else paavari)
	_telkan_paa(st, koiras, paavari, Vector2.ZERO, 1.0)


## Telkän pää: iso ja kolmiomainen, lyhyt nokka, keltainen silmä ja koiraalla pyöreä valkoinen poskilaikku.
static func _telkan_paa(st: SurfaceTool, koiras: bool, vari: Color, s: Vector2, korkeus: float) -> void:
	var av := [[0.043, 0.143, 0.003, 0.003, 0.003], [0.052, 0.146, 0.024, 0.026, 0.028], [0.075, 0.154, 0.037, 0.045, 0.041], [0.1, 0.156, 0.0375, 0.047, 0.043],
		[0.123, 0.148, 0.031, 0.034, 0.036], [0.142, 0.138, 0.02, 0.019, 0.023], [0.155, 0.132, 0.013, 0.011, 0.014]]
	for q: Array in av:
		q[0] += s.x
		q[1] = 0.146 + (float(q[1]) - 0.146) * korkeus + s.y
		q[3] *= korkeus
	var paa := Kpl.new(av, 5, 28)
	paa.lisaa(st, func(u: float, a: float, _p: Vector3) -> Color: return vari.lerp(MUSTA, 0.45 + 0.4 * u if sin(a) < 0.2 else 0.1))
	paa.piste(st, 0.69, 0.42, 0.005, Color(0.98, 0.8, 0.08), 0.0004)
	paa.piste(st, 0.69, 0.42, 0.0024, MUSTA, 0.0016)
	if koiras:
		paa.piste(st, 0.77, -0.32, 0.0112, VALKO, 0.0007, 1.15)
	var n := [[0.148, 0.132, 0.0135, 0.0115, 0.0135], [0.168, 0.1265, 0.0115, 0.0065, 0.0095], [0.19, 0.1205, 0.009, 0.0035, 0.0055], [0.198, 0.119, 0.002, 0.0015, 0.0015]]
	for q: Array in n:
		q[0] += s.x
		q[1] += s.y
	_nokka(st, n, Color(0.07, 0.07, 0.08), Color(0.07, 0.07, 0.08) if koiras else Color(0.85, 0.55, 0.12), 0.72)


static func _telkka_lento(st: SurfaceTool, koiras: bool) -> void:
	var paavari := Color(0.02, 0.09, 0.055) if koiras else Color(0.22, 0.115, 0.06)
	Kpl.new([[-0.25, 0.004, 0.02, 0.002, 0.002], [-0.235, 0.004, 0.036, 0.003, 0.003], [-0.17, 0.002, 0.04, 0.02, 0.026], [-0.08, 0.0, 0.07, 0.05, 0.062], [0.02, 0.0, 0.076, 0.056, 0.07],
		[0.09, 0.004, 0.055, 0.044, 0.053], [0.135, 0.01, 0.036, 0.034, 0.036], [0.165, 0.014, 0.032, 0.032, 0.032]], 6, 32).lisaa(st, func(u: float, a: float, p: Vector3) -> Color:
			if p.z > 0.045 + 0.02 * sin(a):
				return VALKO if p.z < 0.15 else paavari
			if a > 0.55 and a < PI - 0.55 or u < 0.2:
				return MUSTA if koiras else Color(0.28, 0.27, 0.27)
			return VALKO if koiras else Color(0.5, 0.5, 0.51))
	_telkan_paa(st, koiras, paavari, Vector2(0.1, -0.13), 0.82)


static func _lokki(st: SurfaceTool) -> void:
	Kpl.new([[-0.17, 0.004, 0.03, 0.006, 0.008], [-0.11, 0.0, 0.046, 0.026, 0.034], [-0.03, 0.0, 0.063, 0.044, 0.056], [0.05, 0.0, 0.063, 0.046, 0.057],
		[0.105, 0.008, 0.046, 0.039, 0.044], [0.138, 0.014, 0.035, 0.034, 0.034], [0.166, 0.014, 0.033, 0.031, 0.033], [0.19, 0.008, 0.022, 0.019, 0.022],
		[0.206, 0.003, 0.012, 0.009, 0.011]], 6, 28).lisaa(st, func(_u: float, a: float, p: Vector3) -> Color:
			return Color(0.43, 0.47, 0.53) if a > 0.7 and a < PI - 0.7 and p.z < 0.07 and p.z > -0.09 else VALKO)
	_silma(st, Vector3(0.026, 0.023, 0.176), 0.0042)
	_nokka(st, [[0.2, 0.0035, 0.0085, 0.008, 0.0095], [0.222, 0.0, 0.005, 0.0055, 0.0065], [0.238, -0.005, 0.0025, 0.0025, 0.0025], [0.241, -0.009, 0.0008, 0.0008, 0.0008]],
		Color(0.88, 0.76, 0.16), Color(0.88, 0.76, 0.16))
	for k in 9:  # viuhkapyrstö
		var t := (k - 4) / 4.0
		_sulka(st, Vector3(t * 0.024, 0.002 - absf(t) * 0.002, -0.12), Vector3(t * 0.075, 0.002 - absf(t) * 0.002, -0.268 + absf(t) * 0.014), 0.014, VALKO, VALKO)
	for s: float in [-1.0, 1.0]:  # jalat pyrstön alla
		_sulka(st, Vector3(s * 0.016, -0.03, -0.08), Vector3(s * 0.014, -0.012, -0.19), 0.006, Color(0.62, 0.62, 0.35), Color(0.62, 0.62, 0.35))


static func _silma(st: SurfaceTool, p: Vector3, r: float, iiris := Color(0.1, 0.06, 0.05)) -> void:
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * p.x, p.y, p.z)
		var nr := Vector3(s, 0.15, 0.25).normalized()
		var x := nr.cross(Vector3.UP).normalized()
		var y := x.cross(nr)
		for kerros in 2:
			var rr := r if kerros == 0 else r * 0.55
			for k in 12:
				for t: Vector3 in [c + nr * (rr * 0.5 + 0.001 * kerros), c + (x * cos(TAU * k / 12.0) + y * sin(TAU * k / 12.0)) * rr + nr * 0.001 * kerros,
						c + (x * cos(TAU * (k + 1) / 12.0) + y * sin(TAU * (k + 1) / 12.0)) * rr + nr * 0.001 * kerros]:
					st.set_color(iiris if kerros == 0 else MUSTA)
					st.set_normal(nr)
					st.add_vertex(t)


static func _tiira(st: SurfaceTool) -> void:
	Kpl.new([[-0.13, 0.003, 0.02, 0.005, 0.006], [-0.08, 0.0, 0.031, 0.02, 0.024], [-0.01, 0.0, 0.042, 0.032, 0.038], [0.05, 0.0, 0.04, 0.032, 0.037],
		[0.09, 0.005, 0.029, 0.026, 0.028], [0.113, 0.008, 0.0245, 0.023, 0.024], [0.133, 0.007, 0.022, 0.02, 0.022], [0.15, 0.003, 0.015, 0.012, 0.014], [0.161, 0.0, 0.008, 0.006, 0.007]],
		7, 28).lisaa(st, func(_u: float, a: float, p: Vector3) -> Color:
			if p.z > 0.078 and p.y > 0.0085 - (p.z - 0.12) * 0.12:
				return MUSTA
			return Color(0.59, 0.625, 0.67) if a > 0.5 and a < PI - 0.5 and p.z < 0.075 and p.z > -0.1 else VALKO)
	_nokka(st, [[0.156, 0.0, 0.0065, 0.0055, 0.0065], [0.178, -0.002, 0.0038, 0.004, 0.0045], [0.2, -0.006, 0.0006, 0.0006, 0.0006]], Color(0.82, 0.1, 0.06), MUSTA, 0.75)
	for s: float in [-1.0, 1.0]:  # haarapyrstö
		_sulka(st, Vector3(s * 0.01, 0.002, -0.1), Vector3(s * 0.058, 0.002, -0.268), 0.0065, VALKO, VALKO)
		for k in 4:
			_sulka(st, Vector3(s * 0.008, 0.001, -0.1), Vector3(s * (0.008 + k * 0.012), 0.001, -0.168 - k * 0.014), 0.01, VALKO, VALKO)


static func _saaksi(st: SurfaceTool) -> void:
	var ruskea := Color(0.2, 0.135, 0.085)
	Kpl.new([[-0.2, 0.004, 0.04, 0.01, 0.012], [-0.13, 0.0, 0.062, 0.036, 0.046], [-0.03, 0.0, 0.088, 0.062, 0.078], [0.07, 0.002, 0.09, 0.064, 0.078],
		[0.135, 0.012, 0.066, 0.053, 0.058], [0.175, 0.02, 0.048, 0.044, 0.046], [0.21, 0.022, 0.045, 0.04, 0.044], [0.238, 0.014, 0.031, 0.027, 0.031], [0.254, 0.008, 0.017, 0.014, 0.017]],
		7, 32).lisaa(st, func(_u: float, a: float, p: Vector3) -> Color:
			if p.z > 0.13:  # valkoinen pää, tumma juova silmän läpi niskaan
				return ruskea if absf(a if p.x > 0.0 else wrapf(PI - a, -PI, PI)) < 0.33 and p.z < 0.243 else VALKO
			if a > 0.12 and a < PI - 0.12:
				return ruskea
			return VALKO.lerp(Color(0.62, 0.48, 0.34), 0.45) if p.z > 0.075 and p.z < 0.115 else VALKO)
	_silma(st, Vector3(0.037, 0.028, 0.222), 0.0068, Color(0.95, 0.75, 0.1))
	_nokka(st, [[0.246, 0.009, 0.0145, 0.013, 0.015], [0.264, 0.003, 0.009, 0.01, 0.011], [0.277, -0.008, 0.005, 0.005, 0.007], [0.279, -0.023, 0.0012, 0.0012, 0.0012]], Color(0.12, 0.12, 0.13), MUSTA)
	for k in 10:
		var t := (k - 4.5) / 4.5
		_sulka(st, Vector3(t * 0.032, 0.003 - absf(t) * 0.003, -0.14), Vector3(t * 0.105, 0.003 - absf(t) * 0.003, -0.36 + absf(t) * 0.02), 0.0185, ruskea.lightened(0.12), VALKO, Color(0.3, 0.21, 0.14), 6)


## Siiven sisä- tai ulko-osa. Leikkaukset olan tai ranteen kehyksessä, s = puoli.
static func _siiven_osa(st: SurfaceTool, laji: String, ulko: bool, s: float) -> void:
	match laji:
		"lokki":
			var harmaa := Color(0.43, 0.47, 0.53)
			if not ulko:
				_siipi(st, [[0.0, 0.07, -0.07, 0.014], [0.09, 0.083, -0.072, 0.013], [0.2, 0.098, -0.05, 0.011]], s,
					func(_x: float, c: float, yla: bool) -> Color: return (harmaa if c < 0.84 else VALKO) if yla else VALKO)
			else:
				_siipi(st, [[-0.018, 0.095, -0.049, 0.007], [0.0, 0.098, -0.05, 0.0105], [0.08, 0.095, -0.05, 0.009], [0.18, 0.05, -0.066, 0.007], [0.27, -0.02, -0.085, 0.005], [0.335, -0.09, -0.108, 0.002]], s,
					func(x: float, c: float, yla: bool) -> Color:
						if x > 0.93 or (x > 0.77 and x < 0.86 and c > 0.2 and c < 0.85):
							return VALKO  # kärki ja peili
						if x > 0.62 or (x > 0.45 and c < 0.3 + (x - 0.45) * 3.0):
							return MUSTA
						return (harmaa if c < 0.86 else VALKO) if yla else VALKO, 8, 12)
		"tiira":
			var vaalea := Color(0.6, 0.635, 0.68)
			if not ulko:
				_siipi(st, [[0.0, 0.045, -0.045, 0.009], [0.06, 0.056, -0.042, 0.008], [0.12, 0.066, -0.025, 0.007]], s,
					func(_x: float, c: float, yla: bool) -> Color: return (vaalea if c < 0.86 else VALKO) if yla else VALKO)
			else:
				_siipi(st, [[-0.012, 0.064, -0.026, 0.005], [0.0, 0.066, -0.025, 0.0067], [0.06, 0.058, -0.027, 0.006], [0.14, 0.012, -0.05, 0.004], [0.21, -0.052, -0.088, 0.003], [0.268, -0.125, -0.134, 0.001]], s,
					func(x: float, c: float, yla: bool) -> Color:
						if x > 0.4 and c > 0.8 or x > 0.93:
							return Color(0.2, 0.2, 0.22)
						return vaalea if yla else VALKO, 8, 10)
		"telkka_k", "telkka_n":
			var tumma := MUSTA if laji == "telkka_k" else Color(0.2, 0.19, 0.19)
			if not ulko:
				_siipi(st, [[0.0, 0.055, -0.055, 0.012], [0.06, 0.062, -0.055, 0.011], [0.13, 0.068, -0.042, 0.009]], s,
					func(x: float, c: float, yla: bool) -> Color: return VALKO if yla and x < 0.85 and c > (0.22 if laji == "telkka_k" else 0.5) else tumma)
			else:
				_siipi(st, [[-0.012, 0.067, -0.043, 0.006], [0.0, 0.068, -0.042, 0.0086], [0.07, 0.055, -0.042, 0.007], [0.14, 0.01, -0.052, 0.005], [0.2, -0.045, -0.066, 0.002]], s,
					func(_x: float, _c: float, yla: bool) -> Color: return tumma if yla else tumma.lightened(0.15), 6, 8)
		"saaksi":
			var ruskea := Color(0.2, 0.135, 0.085)
			var raita := func(x: float, c: float, n: float) -> Color:
				return Color(0.47, 0.37, 0.27) if fmod(c * n, 1.0) > 0.5 else VALKO
			if not ulko:
				_siipi(st, [[0.0, 0.1, -0.1, 0.02], [0.13, 0.13, -0.1, 0.018], [0.3, 0.165, -0.06, 0.014]], s, func(x: float, c: float, yla: bool) -> Color:
					if yla:
						return ruskea.lightened(0.08 * sin(c * 26.0) + 0.05)
					if c > 0.5:
						return raita.call(x, c, 5.5) if c < 0.93 else Color(0.25, 0.18, 0.12)
					return Color(0.24, 0.17, 0.11) if x > 0.86 or (c > 0.42 and x > 0.2) else VALKO, 8, 22)
			else:
				_siipi(st, [[-0.03, 0.158, -0.064, 0.009], [0.0, 0.165, -0.06, 0.0135], [0.09, 0.158, -0.066, 0.011], [0.2, 0.1, -0.095, 0.007], [0.24, 0.072, -0.098, 0.004]], s, func(x: float, c: float, yla: bool) -> Color:
					if yla:
						return ruskea.lightened(0.05 * sin(c * 26.0) + 0.03)
					if x < 0.42 and c < 0.45:
						return Color(0.2, 0.14, 0.09)  # tumma rannelaikku
					return raita.call(x, c, 5.5) if c > 0.45 else VALKO.lerp(Color(0.42, 0.31, 0.21), x * 0.5), 6, 22)
				for k in 5:  # sormimaiset kärkisulat
					var t := k / 4.0
					_sulka(st, Vector3(s * 0.205, 0.004 - k * 0.0012, lerpf(0.082, -0.075, t)), Vector3(s * lerpf(0.5, 0.36, t * t), 0.004 - k * 0.0012, lerpf(-0.02, -0.172, t)),
						0.0185, ruskea.darkened(0.25), Color(0.32, 0.25, 0.19), MUSTA, 5)


const OLKA := {"lokki": [Vector3(0.042, 0.022, 0.02), 0.2], "tiira": [Vector3(0.028, 0.016, 0.012), 0.12], "telkka_k": [Vector3(0.05, 0.03, 0.02), 0.13],
	"telkka_n": [Vector3(0.05, 0.03, 0.02), 0.13], "saaksi": [Vector3(0.06, 0.028, 0.03), 0.3]}


static func _siivet_kiinni(p: Node3D, laji: String, parts: Dictionary) -> void:
	for s: float in [-1.0, 1.0]:
		var o: Vector3 = OLKA[laji][0]
		var olka := Node3D.new()
		olka.position = Vector3(s * o.x, o.y, o.z)
		p.add_child(olka)
		_osa(olka, "%s_sisa_%d" % [laji, int(s)], func(st: SurfaceTool) -> void: _siiven_osa(st, laji, false, s))
		var ranne := Node3D.new()
		ranne.position = Vector3(s * float(OLKA[laji][1]), 0, 0)
		olka.add_child(ranne)
		_osa(ranne, "%s_ulko_%d" % [laji, int(s)], func(st: SurfaceTool) -> void: _siiven_osa(st, laji, true, s))
		parts.siivet.append([olka, ranne, s])


## Lintu solmun lapseksi. Palauttaa osat: siivet [[olka, ranne, puoli], ...], uinti ja lento (näkyvät asennon mukaan), jalat ja kala.
static func luo(root: Node3D, laji: String) -> Dictionary:
	var parts := {"siivet": [], "uinti": [], "lento": [], "kala": null}
	match laji:
		"kuikka":
			_osa(root, "kuikka", _kuikka)
		"lokki":
			_osa(root, "lokki", _lokki)
			_siivet_kiinni(root, "lokki", parts)
		"tiira":
			_osa(root, "tiira", _tiira)
			_siivet_kiinni(root, "tiira", parts)
		"telkka":
			for i in 2:  # koiras edellä, naaras vierellä
				var b := Node3D.new()
				b.position = Vector3(0.36 * (i * 2 - 1), 0, -0.4 * i + 0.2)
				root.add_child(b)
				var k := "telkka_k" if i == 0 else "telkka_n"
				parts.uinti.append(_osa(b, k + "_ui", func(st: SurfaceTool) -> void: _telkka_ui(st, i == 0)))
				var l := Node3D.new()
				b.add_child(l)
				_osa(l, k + "_lento", func(st: SurfaceTool) -> void: _telkka_lento(st, i == 0))
				_siivet_kiinni(l, k, parts)
				parts.lento.append(l)
			uimaan(parts, false)
		"saaksi":
			_osa(root, "saaksi", _saaksi)
			_siivet_kiinni(root, "saaksi", parts)
			for s: float in [-1.0, 1.0]:  # vaaleat jalat ja kynnet
				_osa(root, "saaksi_jalka_%d" % int(s), func(st: SurfaceTool) -> void:
					Kpl.new([[-0.12, -0.03, 0.02, 0.02, 0.02], [-0.13, -0.065, 0.011, 0.011, 0.011], [-0.105, -0.1, 0.008, 0.008, 0.008]], 5, 12, true).lisaa(st,
						func(u: float, _a: float, p: Vector3) -> Color: return VALKO if u < 0.4 else Color(0.72, 0.77, 0.8))
					for k in 3:
						_sulka(st, Vector3(0, -0.1, -0.105), Vector3((k - 1) * 0.022, -0.112, -0.062 if k < 3 else -0.13), 0.004, Color(0.6, 0.65, 0.68), MUSTA)).position.x = s * 0.028
			var kala := Node3D.new()
			kala.position = Vector3(0, -0.125, -0.07)
			root.add_child(kala)
			_osa(kala, "saaksen_kala", func(st: SurfaceTool) -> void:
				Kpl.new([[-0.15, 0.0, 0.002, 0.03, 0.03], [-0.115, 0.0, 0.005, 0.01, 0.01], [-0.05, 0.0, 0.016, 0.026, 0.028], [0.03, 0.0, 0.02, 0.032, 0.034], [0.09, 0.0, 0.015, 0.021, 0.022],
					[0.125, -0.002, 0.003, 0.004, 0.004]], 5, 20).lisaa(st, func(_u: float, a: float, _p: Vector3) -> Color:
						return Color(0.3, 0.36, 0.36).lerp(Color(0.85, 0.87, 0.88), clampf(0.55 - sin(a) * 0.9, 0.0, 1.0))))
			kala.visible = false
			parts.kala = kala
	return parts


## Olan ja ranteen kulma (rad, + = ylös) ja siipien veto taakse (syöksy).
static func siivet(parts: Dictionary, olka: float, ranne: float, taakse := 0.0) -> void:
	for w: Array in parts.siivet:
		var s: float = w[2]
		(w[0] as Node3D).basis = Basis(Vector3.UP, s * taakse * 0.35) * Basis(Vector3.BACK, s * olka)
		(w[1] as Node3D).basis = Basis(Vector3.UP, s * taakse) * Basis(Vector3.BACK, s * ranne)


## Uinti- tai lentoasento (telkkä).
static func uimaan(parts: Dictionary, ui: bool) -> void:
	for n: Node3D in parts.uinti:
		n.visible = ui
	for n: Node3D in parts.lento:
		n.visible = not ui
