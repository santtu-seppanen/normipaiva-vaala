extends RefCounted
## Taustapeilistä roikkuvat koristeet: pehmonopat täplineen ja tuoksukuusi. Samat verkot tuunattuihin liikenneautoihin (vehicles.gd
## tuunaa, pentin_auto) ja rallin ohjaamoon (ralli_ohjaamo.gd), jossa ne heiluvat. Verkot tehdään kerran ja jaetaan.

const B := preload("res://scripts/build.gd")
const Verkot := preload("res://scripts/verkot.gd")

## Täplien paikat nopan sivulla (osuus sivusta) silmäluvun mukaan.
const TAPLAT := [[Vector2(0, 0)], [Vector2(-1, -1), Vector2(1, 1)], [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
	[Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)], [Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(0, 0)],
	[Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)]]
## Tuoksukuusen ääriviiva (m, origo nauhan reiässä, y ylös), oikea puoli latvasta alas; vasen on peilikuva.
const KUUSI := [Vector2(0.0, 0.004), Vector2(0.006, 0.0), Vector2(0.018, -0.022), Vector2(0.011, -0.022), Vector2(0.027, -0.046), Vector2(0.017, -0.046),
	Vector2(0.037, -0.076), Vector2(0.0085, -0.076), Vector2(0.0085, -0.086), Vector2(0.024, -0.086), Vector2(0.024, -0.101)]

static var _muisti := {}


## Kolmio, jonka kiertosuunta valitaan normaalien mukaan (etupinta myötäpäivään).
static func kolmio(st: SurfaceTool, p: Array, n: Array, uv: Array) -> void:
	var jarj := [0, 1, 2]
	if (p[1] - p[0] as Vector3).cross(p[2] - p[0]).dot(n[0] + n[1] + n[2]) > 0.0:
		jarj = [0, 2, 1]
	for i: int in jarj:
		st.set_normal(n[i])
		st.set_uv(uv[i])
		st.add_vertex(p[i])


static func valmis(st: SurfaceTool) -> ArrayMesh:
	st.index()
	st.generate_tangents()
	return Verkot.valmis(st)


## Pehmeä kuutio: särmät pyöristetty säteellä r, sivut hieman pulleat.
static func pehmokuutio(koko: float, r: float, pullea := 0.0015) -> ArrayMesh:
	var avain := "k%.4f/%.4f" % [koko, r]
	if _muisti.has(avain):
		return _muisti[avain]
	var h := koko / 2.0
	var jako: Array[float] = [-h, -h + r * 0.3, -h + r, h - r, h - r * 0.3, h]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for akseli in 3:
		for s: float in [-1.0, 1.0]:
			var z := Vector3.ZERO
			z[akseli] = s
			var x := Vector3.ZERO
			x[(akseli + 1) % 3] = 1.0
			var y := Vector3.ZERO
			y[(akseli + 2) % 3] = 1.0
			var kohta := func(a: float, b: float) -> Array:
				var q := x * a + y * b + z * h
				var ydin := q.clamp(Vector3.ONE * (r - h), Vector3.ONE * (h - r))
				var n := (q - ydin).normalized()
				return [ydin + n * r + z * pullea * (1.0 - pow(a / h, 2.0)) * (1.0 - pow(b / h, 2.0)), n, Vector2(a, b)]
			for i in 5:
				for j in 5:
					var q: Array = [kohta.call(jako[i], jako[j]), kohta.call(jako[i + 1], jako[j]), kohta.call(jako[i + 1], jako[j + 1]), kohta.call(jako[i], jako[j + 1])]
					for t: Array in [[0, 1, 2], [0, 2, 3]]:
						kolmio(st, [q[t[0]][0], q[t[1]][0], q[t[2]][0]], [q[t[0]][1], q[t[1]][1], q[t[2]][1]], [q[t[0]][2], q[t[1]][2], q[t[2]][2]])
	_muisti[avain] = valmis(st)
	return _muisti[avain]


## Litteä levy ääriviivasta (x, y): etupinta +Z, paksuus taaksepäin. rajat = kuvan alue (Rect2 osina kuvasta), johon ääriviivan
## suorakaide venytetään (kuvallinen etupinta); muuten UV on metreinä.
static func levy(pts: PackedVector2Array, paksu: float, rajat := Rect2()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ala := pts[0]
	var yla := pts[0]
	for p in pts:
		ala = ala.min(p)
		yla = yla.max(p)
	var uv := func(p: Vector2) -> Vector2:
		if rajat.size == Vector2.ZERO:
			return p
		var o := (p - ala) / (yla - ala)
		return rajat.position + Vector2(o.x, 1.0 - o.y) * rajat.size
	var idx := Geometry2D.triangulate_polygon(pts)
	for k in range(0, idx.size(), 3):
		for s: float in [1.0, -1.0]:
			var p: Array = []
			var u: Array = []
			for m in 3:
				var q := pts[idx[k + m]]
				p.append(Vector3(q.x, q.y, 0.0 if s > 0.0 else -paksu))
				u.append(uv.call(q))
			kolmio(st, p, [Vector3(0, 0, s), Vector3(0, 0, s), Vector3(0, 0, s)], u)
	var ulos := 1.0 if Geometry2D.is_polygon_clockwise(pts) else -1.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var e := (b - a).normalized()
		var n := Vector3(-e.y, e.x, 0.0) * ulos
		var q: Array = [Vector3(a.x, a.y, 0), Vector3(b.x, b.y, 0), Vector3(b.x, b.y, -paksu), Vector3(a.x, a.y, -paksu)]
		var ua: Vector2 = uv.call(a)
		var ub: Vector2 = uv.call(b)
		kolmio(st, [q[0], q[1], q[2]], [n, n, n], [ua, ub, ub])
		kolmio(st, [q[0], q[2], q[3]], [n, n, n], [ua, ub, ua])
	return valmis(st)


static func _osa(parent: Node3D, m: Mesh, aine: Material, xf: Transform3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = aine
	mi.transform = xf
	parent.add_child(mi)


## Pehmonoppa keskipisteeseen xf: vastakkaisten sivujen summa on 7.
static func noppa(parent: Node3D, xf: Transform3D, koko: float, kangas: Material, tapla: Material) -> void:
	_osa(parent, pehmokuutio(koko, koko * 0.17), kangas, xf)
	var piste := B.cyl(koko * 0.098, koko * 0.098, 0.0016, 10)
	for i in 6:
		var akseli: int = i % 3
		var s := 1.0 if i < 3 else -1.0
		var z := Vector3.ZERO
		z[akseli] = s
		var x := Vector3.ZERO
		x[(akseli + 1) % 3] = 1.0
		var luku: int = i if i < 3 else 5 - akseli  # 1–6, 2–5, 3–4
		for t: Vector2 in TAPLAT[luku]:
			var y := z.cross(x)
			var k := (x * t.x + y * t.y) * koko * 0.24 + z * (koko / 2.0 + 0.0011)
			_osa(parent, piste, tapla, xf * Transform3D(Basis(x, z, x.cross(z)), k))


## Ohut naru pisteestä a pisteeseen b.
static func naru(parent: Node3D, a: Vector3, b: Vector3, r: float, aine: Material) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	_osa(parent, B.cyl(r, r, 1.0, 5), aine, Transform3D(Basis(x, y * a.distance_to(b), x.cross(y)), (a + b) / 2.0))


## Tuoksukuusi roikkuu pisteestä xf (nauhan reikä). kuva = painatuksen materiaali ja alue kuvassa; ilman sitä vihreä kartonki ja
## vaalea jalusta.
static func kuusi(parent: Node3D, xf: Transform3D, vihrea: Material, vaalea: Material, alue := Rect2()) -> void:
	var avain := "kuusi" + str(alue)
	if not _muisti.has(avain):
		var pts := PackedVector2Array(KUUSI)
		for i in range(KUUSI.size() - 1, 0, -1):
			pts.append(Vector2(-KUUSI[i].x, KUUSI[i].y))
		_muisti[avain] = levy(pts, 0.0018, alue)
	_osa(parent, _muisti[avain], vihrea, xf)
	if alue.size == Vector2.ZERO:
		for z: float in [0.0006, -0.0024]:
			_osa(parent, B.boxm(Vector3(0.049, 0.0155, 0.0012)), vaalea, xf * Transform3D(Basis(), Vector3(0, -0.0935, z)))
