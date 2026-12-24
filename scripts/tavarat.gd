extends RefCounted
## Hyllyjen tavarat: satoja pakkauksia, joilla on oikea muoto ja etiketti, muutamalla piirtokutsulla. Jokainen muoto on yksi
## yksikkökokoinen verkko (-0,5..0,5), jota MultiMesh toistaa, ja etiketti piirretään varjostimessa (shaders/tuote.gdshader) pakkauksen
## väristä ja siemenestä: sama siemen = sama tuote. Käyttö: var t := Tavarat.new(); t.rivi(...); t.valmis(solmu).
## Kuvaus: docs/sisatilat.md.

const B := preload("res://scripts/build.gd")
const VARJOSTIN := preload("res://shaders/tuote.gdshader")

enum { LAATIKKO, TOLKKI, PULLO, PUSSI, PURKKI, KIRJA, HEDELMA }

const PUN := Color(0.78, 0.12, 0.1)
const SIN := Color(0.12, 0.3, 0.68)
const VIH := Color(0.16, 0.5, 0.22)
const KEL := Color(0.95, 0.76, 0.14)
const VAL := Color(0.94, 0.93, 0.9)
const RUS := Color(0.42, 0.24, 0.12)
const ORA := Color(0.93, 0.47, 0.1)
const VIO := Color(0.42, 0.18, 0.5)
const PIN := Color(0.88, 0.42, 0.55)
const SYA := Color(0.3, 0.66, 0.8)

## Osasto -> tuotteet [muoto, leveys, korkeus, syvyys, värit]. Mitat metreinä.
const OSASTOT := {
	"kahvi": [[LAATIKKO, 0.085, 0.165, 0.06, [PUN, SIN, KEL, VIH, RUS]], [LAATIKKO, 0.085, 0.165, 0.06, [PUN, SIN]],
		[PURKKI, 0.085, 0.13, 0.085, [RUS, Color(0.3, 0.16, 0.08)]], [LAATIKKO, 0.13, 0.075, 0.07, [KEL, VIH, PUN]]],
	"murot": [[LAATIKKO, 0.19, 0.27, 0.06, [KEL, PUN, SIN, ORA, VIH]], [PUSSI, 0.16, 0.23, 0.08, [VAL, RUS, KEL]],
		[LAATIKKO, 0.11, 0.18, 0.07, [SIN, KEL, VAL]]],
	"sailykkeet": [[TOLKKI, 0.075, 0.11, 0.075, [PUN, KEL, VIH, SIN, ORA]], [TOLKKI, 0.1, 0.058, 0.1, [SIN, VIH, PUN, KEL]],
		[PURKKI, 0.08, 0.145, 0.08, [VIH, PUN, KEL]], [TOLKKI, 0.1, 0.12, 0.1, [PUN, VIH, VAL]]],
	"mausteet": [[PULLO, 0.06, 0.2, 0.06, [PUN, KEL, RUS]], [PURKKI, 0.07, 0.12, 0.07, [PUN, KEL, VIH]], [LAATIKKO, 0.07, 0.1, 0.045, [VIH, PUN, KEL, SIN]],
		[PUSSI, 0.09, 0.13, 0.03, [KEL, PUN, VIH]]],
	"pasta": [[PUSSI, 0.13, 0.22, 0.07, [KEL, SIN, PUN]], [LAATIKKO, 0.11, 0.19, 0.06, [SIN, VAL, ORA]], [LAATIKKO, 0.09, 0.16, 0.06, [VAL, KEL, SIN]]],
	"keksit": [[LAATIKKO, 0.19, 0.065, 0.06, [SIN, PUN, KEL, RUS]], [PUSSI, 0.17, 0.23, 0.07, [KEL, PUN, VIH, ORA, SIN]], [PUSSI, 0.14, 0.18, 0.06, [PUN, SIN, VIO]]],
	"limsa": [[PULLO, 0.095, 0.31, 0.095, [ORA, KEL, PUN, VIH, RUS]], [PULLO, 0.095, 0.31, 0.095, [ORA, RUS]], [PULLO, 0.075, 0.25, 0.075, [KEL, PUN, SYA]]],
	"pesu": [[PULLO, 0.09, 0.27, 0.075, [SIN, KEL, VIH, PIN]], [LAATIKKO, 0.2, 0.26, 0.1, [VAL, SIN, PUN]], [PULLO, 0.07, 0.21, 0.055, [KEL, VIH, SYA]],
		[LAATIKKO, 0.15, 0.2, 0.06, [SIN, VIH]]],
	"paperi": [[PUSSI, 0.25, 0.22, 0.2, [VAL, SYA, PIN]], [LAATIKKO, 0.23, 0.08, 0.12, [SYA, PIN, KEL]], [PUSSI, 0.24, 0.24, 0.12, [VAL, KEL]]],
	"hygienia": [[PULLO, 0.06, 0.2, 0.045, [PIN, SYA, VIH, VAL]], [LAATIKKO, 0.17, 0.04, 0.035, [PUN, SIN, VIH]], [LAATIKKO, 0.12, 0.09, 0.06, [PIN, SYA, VIO]],
		[TOLKKI, 0.05, 0.17, 0.05, [SIN, VAL, VIO]]],
	"elain": [[TOLKKI, 0.09, 0.115, 0.09, [PUN, KEL, SIN]], [PUSSI, 0.22, 0.3, 0.1, [PUN, KEL, RUS]], [LAATIKKO, 0.14, 0.19, 0.06, [VIO, VIH]]],
	"leipa": [[PUSSI, 0.24, 0.1, 0.14, [RUS, ORA, KEL]], [PUSSI, 0.2, 0.12, 0.12, [RUS, VAL]], [LAATIKKO, 0.13, 0.16, 0.13, [Color(0.5, 0.33, 0.18), PUN]]],
	"maito": [[LAATIKKO, 0.072, 0.235, 0.072, [SIN, PUN, SYA, VAL]], [LAATIKKO, 0.072, 0.235, 0.072, [SIN, SYA]]],
	"jogurtti": [[PURKKI, 0.07, 0.09, 0.07, [PIN, VAL, KEL]], [LAATIKKO, 0.072, 0.2, 0.072, [PIN, ORA, KEL, VIO]], [LAATIKKO, 0.11, 0.06, 0.09, [KEL, VIH, VAL]]],
	"juusto": [[LAATIKKO, 0.15, 0.09, 0.06, [KEL, PUN, VIH]], [LAATIKKO, 0.12, 0.05, 0.08, [KEL, SIN, VIH]], [PUSSI, 0.15, 0.13, 0.03, [PUN, KEL]]],
	"pakaste": [[LAATIKKO, 0.24, 0.04, 0.24, [PUN, SIN, VIH]], [LAATIKKO, 0.18, 0.05, 0.13, [SIN, SYA, ORA]], [PUSSI, 0.2, 0.05, 0.24, [VIH, SIN, ORA]]],
	"makkara": [[LAATIKKO, 0.2, 0.035, 0.14, [Color(0.62, 0.22, 0.14), Color(0.7, 0.3, 0.2)]], [PUSSI, 0.15, 0.04, 0.24, [Color(0.6, 0.2, 0.13), KEL, PUN]]],
	"lehdet": [[LAATIKKO, 0.21, 0.28, 0.004, [PUN, SIN, KEL, PIN, SYA, VIH, VIO]]],
	"tupakka": [[LAATIKKO, 0.056, 0.088, 0.023, [PUN, VAL, SIN, KEL, VIH]]],
	"makeiset": [[LAATIKKO, 0.155, 0.075, 0.012, [SIN, VIO, PUN, KEL]], [PUSSI, 0.12, 0.17, 0.035, [PUN, KEL, VIH, PIN, ORA]], [LAATIKKO, 0.075, 0.05, 0.02, [KEL, PUN, VIH]]],
}

static var _verkot := {}
static var _mat := {}

var _t := {}  # muoto -> [Transform3D]
var _c := {}  # muoto -> [Color]: väri ja siemen


## Yksi tavara: kanta = pohjan keskipiste ja suunta (+Z = etupuoli).
func lisaa(muoto: int, kanta: Transform3D, koko: Vector3, vari: Color, siemen: float) -> void:
	if not _t.has(muoto):
		_t[muoto] = []
		_c[muoto] = []
	_t[muoto].append(Transform3D(kanta.basis * Basis.from_scale(koko), kanta * Vector3(0, koko.y / 2.0, 0)))
	_c[muoto].append(Color(vari.r, vari.g, vari.b, roundf(siemen * 255.0) / 256.0))


## Hyllytaso täyteen: kanta = tason etureunan vasen pää (x oikealle, +Z asiakkaaseen), lev pituus, hmax vapaa korkeus, syv täytettävä
## syvyys. Samaa tuotetta on vierekkäin 2–5 facea, ja joskus rivistä puuttuu etummaisia (o.vajaa, oletus 0,12).
## o.avoin = taso näkyy ylhäältä, joten myös taemmat rivit piirretään.
func rivi(kanta: Transform3D, lev: float, hmax: float, syv: float, osasto: String, rng: RandomNumberGenerator, o := {}) -> void:
	var tuotteet: Array = OSASTOT[osasto].filter(func(q: Array) -> bool: return q[2] <= hmax)
	if tuotteet.is_empty():
		return
	var rako: float = o.get("rako", 0.006)
	var x := 0.01
	while x < lev - 0.04:
		var tu: Array = tuotteet[rng.randi() % tuotteet.size()]
		var koko := Vector3(tu[1], tu[2], tu[3]) * rng.randf_range(0.94, 1.04)
		koko.y = minf(koko.y, hmax)
		var vari: Color = tu[4][rng.randi() % tu[4].size()]
		vari = vari.lerp(Color(rng.randf(), rng.randf(), rng.randf()), 0.08)
		var siemen := rng.randf()
		var pino := clampi(int(hmax / (koko.y + 0.002)), 1, int(o.get("pino", 3 if koko.y < 0.1 else 1)))
		for _k in rng.randi_range(int(o.get("min", 2)), int(o.get("max", 5)) if koko.x < 0.15 else 2):
			if x + koko.x > lev:
				x = lev
				break
			var alku := 1 if rng.randf() < float(o.get("vajaa", 0.12)) else 0
			var syvia := clampi(int(syv / (koko.z + 0.004)), 1, int(o.get("syvia", 2)))
			if tu[0] != LAATIKKO and not o.get("avoin", false):  # ylemmän tason alla vain eturivi näkyy: pyöreät muodot ovat laatikkoa kalliimpia
				syvia = mini(syvia, 1)
				alku = 0
			for s in range(mini(alku, syvia - 1), syvia):
				for p in pino:
					var z := -koko.z / 2.0 - 0.012 - s * (koko.z + 0.004) - rng.randf_range(0.0, 0.006)
					var b := Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
					lisaa(tu[0], kanta * Transform3D(b, Vector3(x + koko.x / 2.0, p * (koko.y + 0.001), z)), koko, vari, siemen)
			x += koko.x + rako
		x += rng.randf_range(0.0, 0.014)


## Altaaseen tai laatikkoon päällekkäin makaavia pakkauksia: kanta = altaan pohjan keskipiste, ala x * z täytetään kerroksittain.
func kasa(kanta: Transform3D, ala: Vector2, kerroksia: int, osasto: String, rng: RandomNumberGenerator) -> void:
	for k in kerroksia:
		var z := -ala.y / 2.0
		while z < ala.y / 2.0 - 0.1:
			var x := -ala.x / 2.0
			var rivin_syv := 0.0
			while x < ala.x / 2.0 - 0.1:
				var tu: Array = OSASTOT[osasto][rng.randi() % OSASTOT[osasto].size()]
				var koko := Vector3(tu[1], tu[2], tu[3])
				# Pakkaus makaa: etupuoli ylöspäin.
				var makaa := Vector3(koko.x, maxf(koko.y, koko.z), minf(koko.y, koko.z))
				if x + makaa.x > ala.x / 2.0 or z + makaa.y > ala.y / 2.0:
					break
				var b := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, -PI / 2.0 + rng.randf_range(-0.05, 0.05))
				var kohta := Vector3(x + makaa.x / 2.0, k * 0.045 + makaa.z / 2.0, z + makaa.y)
				lisaa(tu[0], kanta * Transform3D(b, kohta), makaa, tu[4][rng.randi() % tu[4].size()], rng.randf())
				x += makaa.x + 0.01
				rivin_syv = maxf(rivin_syv, makaa.y)
			z += maxf(rivin_syv, 0.1) + 0.01


## Laatikollinen hedelmiä tai juureksia: pyöreitä kappaleita kerroksina. laji = [väri, väri 2, leveys, korkeus, pituus].
func hedelmat(kanta: Transform3D, ala: Vector2, kerroksia: int, laji: Array, rng: RandomNumberGenerator) -> void:
	var koko := Vector3(laji[2], laji[3], laji[4])
	for k in kerroksia:
		var nx := maxi(1, int(ala.x / (koko.x * 1.02)) - (k % 2))
		var nz := maxi(1, int(ala.y / (koko.z * 1.02)) - (k % 2))
		for i in nx:
			for j in nz:
				if k == kerroksia - 1 and k > 0 and rng.randf() < 0.3:
					continue
				var kohta := Vector3((i - (nx - 1) / 2.0) * ala.x / maxf(nx + (k % 2), 1.0), k * koko.y * 0.72,
					(j - (nz - 1) / 2.0) * ala.y / maxf(nz + (k % 2), 1.0))
				kohta += Vector3(rng.randf_range(-0.1, 0.1) * koko.x, 0, rng.randf_range(-0.1, 0.1) * koko.z)
				var b := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35) if koko.x < koko.z * 0.6 else rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
				lisaa(HEDELMA, kanta * Transform3D(b, kohta), koko, (laji[0] as Color).lerp(laji[1], rng.randf()), rng.randf())


## Tavarat piirtoon solmun p lapsiksi: yksi MultiMeshInstance3D muotoa kohden.
func valmis(p: Node3D, varjo := false) -> void:
	for muoto: int in _t:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = verkko(muoto)
		mm.instance_count = _t[muoto].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _t[muoto][i])
			mm.set_instance_custom_data(i, _c[muoto][i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Tavarat%d" % muoto
		mi.multimesh = mm
		mi.material_override = materiaali(muoto)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if varjo else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)
	_t.clear()
	_c.clear()


static func materiaali(muoto: int) -> ShaderMaterial:
	if not _mat.has(muoto):
		var m := ShaderMaterial.new()
		m.shader = VARJOSTIN
		m.set_shader_parameter("muoto", muoto)
		_mat[muoto] = m
	return _mat[muoto]


## Muodon yksikköverkko: leveys, korkeus ja syvyys 1, keskipiste origossa.
static func verkko(muoto: int) -> Mesh:
	if _verkot.has(muoto):
		return _verkot[muoto]
	var m: Mesh
	match muoto:
		TOLKKI:
			m = _sorvi([[0.0, 0.485], [0.46, 0.485], [0.5, 0.5], [0.5, 0.465], [0.485, 0.455], [0.485, -0.5]], 10)
		PULLO:
			m = _sorvi([[0.0, 0.5], [0.2, 0.5], [0.2, 0.42], [0.155, 0.41], [0.18, 0.3], [0.42, 0.12], [0.5, -0.02], [0.5, -0.5]], 10)
		PURKKI:
			m = _sorvi([[0.0, 0.5], [0.45, 0.49], [0.45, 0.37], [0.42, 0.35], [0.5, 0.22], [0.5, -0.46], [0.45, -0.5]], 10)
		HEDELMA:
			m = _sorvi([[0.0, 0.43], [0.24, 0.47], [0.43, 0.26], [0.5, 0.0], [0.4, -0.32], [0.12, -0.5]], 8)
		PUSSI:
			m = _pussi()
		_:
			var bm := BoxMesh.new()
			bm.size = Vector3.ONE
			m = bm
	_verkot[muoto] = m
	return m


## Pyörähdyskappale profiilista [säde, y] ylhäältä alas; normaalit profiilin mukaan.
static func _sorvi(prof: Array, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in prof.size() - 1:
		var a := Vector2(prof[i][0], prof[i][1])
		var b := Vector2(prof[i + 1][0], prof[i + 1][1])
		var d := (b - a).normalized()
		var nn := Vector2(-d.y, d.x)  # ulospäin, kun profiili kulkee ylhäältä alas säteen ulkoreunaa
		for k in n:
			var f0 := TAU * k / n
			var f1 := TAU * (k + 1) / n
			var kulmat := [[a, f0], [b, f1], [b, f0]]
			if a.x > 0.0:
				kulmat = [[a, f0], [a, f1], [b, f1], [a, f0], [b, f1], [b, f0]]
			for q: Array in kulmat:
				var s := sin(q[1])
				var c := cos(q[1])
				st.set_normal(Vector3(s * nn.x, nn.y, c * nn.x).normalized())
				st.add_vertex(Vector3(s * q[0].x, q[0].y, c * q[0].x))
	return st.commit()


## Pullea pussi: litteät saumat ylhäällä ja alhaalla, keskeltä paksu.
static func _pussi() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 4
	var ny := 5
	var paksuus := func(u: float, v: float) -> float:  # -1..1 molemmat
		return 0.5 * pow(maxf(1.0 - pow(absf(v), 3.0), 0.0), 0.6) * pow(maxf(1.0 - pow(absf(u), 4.0), 0.0), 0.5) + 0.004
	var piste := func(i: int, j: int, s: float) -> Vector3:
		var u := -1.0 + 2.0 * i / nx
		var v := -1.0 + 2.0 * j / ny
		return Vector3(u * 0.5 * (1.0 - 0.06 * (1.0 - v * v)), v * 0.5, s * paksuus.call(u, v))
	for s: float in [1.0, -1.0]:
		for i in nx:
			for j in ny:
				var a: Vector3 = piste.call(i, j, s)
				var b: Vector3 = piste.call(i + 1, j, s)
				var c: Vector3 = piste.call(i + 1, j + 1, s)
				var d: Vector3 = piste.call(i, j + 1, s)
				for q: Vector3 in ([a, d, c, a, c, b] if s > 0.0 else [a, c, d, a, b, c]):
					st.set_smooth_group(0)
					st.add_vertex(q)
	st.generate_normals()
	return st.commit()
