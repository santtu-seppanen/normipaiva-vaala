extends RefCounted
## Vaalan venesataman kaksi aallonmurtajaa kiviharjanteina (V-999). Maaston 4 m:n ruudukossa 1–2 ruudun levyinen murtaja oli
## helminauha (kapeni ja leveni ruudun välein), joten ruudukosta se poistetaan (maasto_pois) ja tilalle tehdään oma verkko: tasainen
## soraharja, luiskat ja niiden päällä isot kivet kuten venesatamien louhemurtajissa. Linjat on mitattu maaston ruudukosta
## (leivottu MML:n maastotietokannasta, sama muoto kuin ilmakuvassa 2010), alkupiste rannassa ja loppupiste murtajan kärjessä.

const B := preload("res://scripts/build.gd")

const LINJAT := [
	[Vector2(8188, -5090), Vector2(8186.5, -5076), Vector2(8186, -5060), Vector2(8183.5, -5046), Vector2(8178.5, -5032), Vector2(8170, -5021),
		Vector2(8158, -5012.5), Vector2(8146, -5009), Vector2(8133, -5008)],
	[Vector2(8074, -5068), Vector2(8082, -5058.5), Vector2(8088, -5050), Vector2(8096, -5043.5), Vector2(8105, -5041.5), Vector2(8115, -5041)]]
const HARJA := 1.3  # harjan puolileveys (m)
const KORKEUS := 0.72  # harja vedenpinnasta (rannan maa on 0,6 m pinnan yläpuolella)
const POHJA := -1.35
## Poikkileikkaus keskeltä ulos (matka, korkeus vedenpinnasta): näkyvä luiska ja törmäys, joka ulottuu kivien ulkoreunaan (vene ja kävelijä).
const LUISKA := [Vector2(HARJA, KORKEUS), Vector2(3.7, POHJA)]
const TORMAYS := [Vector2(HARJA, KORKEUS), Vector2(2.9, 0.12), Vector2(3.2, POHJA)]


## Murtajien ruudut vedeksi: kuiva ruutu, joka ei kuulu mihinkään 3 x 3 ruudun maa-alueeseen ja on lähellä linjaa.
static func maasto_pois(vl: Node3D, vesi: int) -> void:
	var nx: int = vl._nx
	var pois := PackedInt32Array()
	for linja: Array in LINJAT:
		for j in range(int((_raja(linja, 1, false) - 12.0 - vl._z0) / vl._cell), int((_raja(linja, 1, true) + 12.0 - vl._z0) / vl._cell) + 1):
			for i in range(int((_raja(linja, 0, false) - 12.0 - vl._x0) / vl._cell), int((_raja(linja, 0, true) + 12.0 - vl._x0) / vl._cell) + 1):
				if vl._codes[j * nx + i] != vesi and not _leveaa(vl, i, j, vesi) and _matka(linja, Vector2(vl._x0 + i * vl._cell, vl._z0 + j * vl._cell)) < 9.0:
					pois.append(j * nx + i)
	for k in pois:
		vl._murtaja_ruudut[k] = vl._codes[k]
		vl._codes[k] = vesi
		vl._h[k] = vl.water_level - 1.2
		vl._ranta_nosto.erase(k)


## Veneiden este (vaala.gd _boat_mask): ruudut, joiden keskipiste on alle 6 m:n päässä linjasta. Veneen kohta pyöristyy lähimpään
## ruutuun (enintään 2,8 m), joten runko pysähtyy viimeistään kivien ulkoreunaan (3,2 m). Murtajien väliin jää noin 25 m:n väylä.
static func venelta_pois(este: Callable) -> void:
	for linja: Array in LINJAT:
		for k in linja.size() - 1:
			var n := ceili((linja[k] as Vector2).distance_to(linja[k + 1]) / 2.0)
			for s in n + 1:
				este.call((linja[k] as Vector2).lerp(linja[k + 1], float(s) / n), 6.0)


static func _leveaa(vl: Node3D, i: int, j: int, vesi: int) -> bool:
	for cj in range(j - 1, j + 2):
		for ci in range(i - 1, i + 2):
			var maata := true
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					maata = maata and vl._codes[(cj + dj) * vl._nx + ci + di] != vesi
			if maata:
				return true
	return false


static func _raja(linja: Array, akseli: int, suurin: bool) -> float:
	var v := -INF if suurin else INF
	for p: Vector2 in linja:
		v = maxf(v, p[akseli]) if suurin else minf(v, p[akseli])
	return v


static func _matka(linja: Array, p: Vector2) -> float:
	var d := INF
	for k in linja.size() - 1:
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, linja[k], linja[k + 1])))
	return d


static func rakenna(vl: Node3D) -> void:
	var wy: float = vl.water_level
	var kivet := [[] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D], [] as Array[Transform3D]]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1996
	for linja: Array in LINJAT:
		var c := Curve2D.new()
		for k in linja.size():
			var t: Vector2 = ((linja[mini(k + 1, linja.size() - 1)] as Vector2) - (linja[maxi(k - 1, 0)] as Vector2)) / 6.0
			c.add_point(linja[k], -t, t)
		var n := int(c.get_baked_length() / 1.5)
		var pts := PackedVector2Array()
		for k in n + 1:
			pts.append(c.sample_baked(c.get_baked_length() * k / n))
		var sora := _harjanne(pts, wy, LUISKA)
		B.mesh(vl, sora, Vector3.ZERO, Color.WHITE).material_override = B.maa_mat("res://shaders/sora.gdshader",
			{"color_a": Color(0.47, 0.46, 0.43), "color_b": Color(0.56, 0.55, 0.51)})
		var runko := StaticBody3D.new()
		runko.name = "Aallonmurtaja"
		var muoto := CollisionShape3D.new()
		muoto.shape = _harjanne(pts, wy, TORMAYS).create_trimesh_shape()
		runko.add_child(muoto)
		vl.add_child(runko)
		_kivet(pts, wy, rng, kivet)
	for k in kivet.size():
		vl._multimesh_mat(B.kivi_mesh(k * 3 + 1, 1.0, 12), kivet[k], B.shader_mat("res://shaders/kallio.gdshader",
			{"savy": Color(0.47, 0.46, 0.44) if k < 3 else Color(0.45, 0.39, 0.34), "sammal": -0.6}))


## Harjanne pisteiden pts kautta: poikkileikkaus molemmin puolin ja pyöreä kärki viimeisen pisteen ympäri. Alkupää jää rannan sisään.
static func _harjanne(pts: PackedVector2Array, wy: float, leikkaus: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(9.0, 0.0, 0.0))  # sora.gdshader: kaukana reunasta, ei rosoista reunaa
	var viiva := [[], []]  # vasen ja oikea puoli: poikkileikkausten pistejonot
	for k in pts.size():
		var s := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		for puoli in 2:
			viiva[puoli].append(_jono(pts[k], Vector2(-s.y, s.x) * (1.0 if puoli == 0 else -1.0), wy, leikkaus))
	for k in pts.size() - 1:
		_nelio(st, viiva[0][k][0], viiva[1][k][0], viiva[0][k + 1][0], viiva[1][k + 1][0])
		for puoli in 2:
			_kaista(st, viiva[puoli][k], viiva[puoli][k + 1])
	var suunta := (pts[-1] - pts[-2]).normalized()
	var ed: Array = viiva[0][-1]
	var keski := Vector3(pts[-1].x, wy + KORKEUS, pts[-1].y)
	for k in range(1, 9):
		var jono := _jono(pts[-1], Vector2(-suunta.y, suunta.x).rotated(-PI * k / 8.0), wy, leikkaus)
		_kolmio(st, keski, ed[0], jono[0])
		_kaista(st, ed, jono)
		ed = jono
	st.generate_normals()
	return st.commit()


static func _jono(p: Vector2, ulos: Vector2, wy: float, leikkaus: Array) -> Array:
	return leikkaus.map(func(l: Vector2) -> Vector3: return Vector3(p.x + ulos.x * l.x, wy + l.y, p.y + ulos.y * l.x))


static func _kaista(st: SurfaceTool, a: Array, b: Array) -> void:
	for m in a.size() - 1:
		_nelio(st, a[m], a[m + 1], b[m], b[m + 1])


static func _nelio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_kolmio(st, a, b, c)
	_kolmio(st, b, d, c)


## Kolmio yläpinta ulospäin (kiertosuunta valitaan normaalin mukaan).
static func _kolmio(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var ylos := (c - a).cross(b - a).y >= 0.0
	for p: Vector3 in ([a, b, c] if ylos else [a, c, b]):
		st.add_vertex(p)


## Louhekivet luiskille kahteen riviin ja kärjen ympäri: isot vesirajaan, pienemmät harjan reunaan.
static func _kivet(pts: PackedVector2Array, wy: float, rng: RandomNumberGenerator, kivet: Array) -> void:
	var suunta := (pts[-1] - pts[-2]).normalized()
	for rivi: Array in [[1.75, 0.34, 0.42, 0.62, 1.05], [2.65, -0.18, 0.6, 0.92, 1.35]]:  # matka keskeltä, korkeus, säde enintään ja vähintään, väli
		for puoli in [1.0, -1.0]:
			var s := 0.0
			var k := 0
			while k < pts.size() - 1:
				var t := (pts[k + 1] - pts[k]).normalized()
				_kivi(pts[k] + t * s + Vector2(-t.y, t.x) * puoli * rivi[0], wy, rivi, rng, kivet)
				s += rivi[4] * rng.randf_range(0.85, 1.15)
				while k < pts.size() - 1 and s > pts[k].distance_to(pts[k + 1]):
					s -= pts[k].distance_to(pts[k + 1])
					k += 1
		var m := int(PI * rivi[0] / rivi[4]) + 1
		for k in m + 1:
			_kivi(pts[-1] + Vector2(-suunta.y, suunta.x).rotated(-PI * k / m) * rivi[0], wy, rivi, rng, kivet)


static func _kivi(p: Vector2, wy: float, rivi: Array, rng: RandomNumberGenerator, kivet: Array) -> void:
	var r := rng.randf_range(rivi[2], rivi[3])
	var bs := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35))) * \
		Basis.from_scale(Vector3(r * rng.randf_range(0.95, 1.35), r * rng.randf_range(0.6, 0.85), r))
	(kivet[rng.randi() % kivet.size()] as Array[Transform3D]).append(Transform3D(bs,
		Vector3(p.x + rng.randf_range(-0.18, 0.18), wy + rivi[1] + rng.randf_range(-0.1, 0.1), p.y + rng.randf_range(-0.18, 0.18))))
