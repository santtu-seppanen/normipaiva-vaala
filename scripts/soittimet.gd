extends RefCounted
## Soittimet ja vahvistimet: sähkökitara, sähköbasso ja vahvistin. Kitaran juuri on rungon keskellä, etupinta +Z ja kaula +Y:n suuntaan
## (lattialle selälleen: rotation.x = -90°). Kuvaus: docs/sisatilat.md.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")

## Rungon ääriviivat (x, y) metreinä vastapäivään edestä katsottuna: 0 kaksisarvinen, 1 yksilovinen, 2 kulmikas nuoli.
const RUNGOT := [
	[Vector2(0.0, -0.2), Vector2(0.1, -0.19), Vector2(0.155, -0.12), Vector2(0.15, -0.04), Vector2(0.112, 0.03), Vector2(0.125, 0.1), Vector2(0.13, 0.165),
		Vector2(0.1, 0.17), Vector2(0.062, 0.115), Vector2(0.03, 0.1), Vector2(-0.03, 0.105), Vector2(-0.055, 0.15), Vector2(-0.1, 0.215), Vector2(-0.135, 0.205),
		Vector2(-0.135, 0.12), Vector2(-0.112, 0.03), Vector2(-0.15, -0.04), Vector2(-0.165, -0.12), Vector2(-0.11, -0.19)],
	[Vector2(0.0, -0.2), Vector2(0.11, -0.185), Vector2(0.165, -0.1), Vector2(0.14, -0.01), Vector2(0.1, 0.045), Vector2(0.125, 0.1), Vector2(0.115, 0.155),
		Vector2(0.07, 0.13), Vector2(0.032, 0.11), Vector2(-0.03, 0.15), Vector2(-0.075, 0.175), Vector2(-0.12, 0.14), Vector2(-0.12, 0.07), Vector2(-0.105, 0.03),
		Vector2(-0.14, -0.02), Vector2(-0.165, -0.1), Vector2(-0.11, -0.185)],
]


## Levy ääriviivasta (vastapäivään, +Z edestä katsottuna): etu- ja takapinta, viistetyt reunat.
static func levy(pts: PackedVector2Array, paksuus: float, viiste := 0.006) -> ArrayMesh:
	var n := pts.size()
	var nor := PackedVector2Array()
	for i in n:
		var d := (pts[(i + 1) % n] - pts[(i + n - 1) % n]).normalized()
		nor.append(Vector2(d.y, -d.x))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tasot := [[-viiste, paksuus / 2.0, 0.7], [0.0, paksuus / 2.0 - viiste, 0.25], [0.0, -paksuus / 2.0 + viiste, -0.25], [-viiste, -paksuus / 2.0, -0.7]]
	for k in 3:
		for i in n:
			var j := (i + 1) % n
			var o: Array = []
			for q: Array in [[i, k], [j, k], [j, k + 1], [i, k + 1]]:
				var t: Array = tasot[q[1]]
				var p := pts[q[0]] + nor[q[0]] * float(t[0])
				var nz: float = t[2]
				o.append([Vector3(p.x, p.y, t[1]), Vector3(nor[q[0]].x, nor[q[0]].y, nz).normalized()])
			for m: int in [0, 1, 2, 0, 2, 3]:  # etupuoli myötäpäivään ulkoa katsottuna (ääriviiva vastapäivään)
				st.set_normal(o[m][1])
				st.add_vertex(o[m][0])
	var sisa := PackedVector2Array()
	for i in n:
		sisa.append(pts[i] - nor[i] * viiste)
	var kolmiot := Geometry2D.triangulate_polygon(sisa)
	for sz: float in [1.0, -1.0]:
		for i in range(0, kolmiot.size(), 3):
			var a := sisa[kolmiot[i]]
			var b := sisa[kolmiot[i + 1]]
			var c := sisa[kolmiot[i + 2]]
			if ((b - a).cross(c - a) > 0.0) == (sz > 0.0):
				var v := b
				b = c
				c = v
			for p: Vector2 in [a, b, c]:
				st.set_normal(Vector3(0, 0, sz))
				st.add_vertex(Vector3(p.x, p.y, sz * paksuus / 2.0))
	return st.commit()


## Suljettu Catmull-Rom-käyrä kulmapisteistä.
static func _sulava(pts: Array, sub := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p0: Vector2 = pts[(i + n - 1) % n]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n]
		for s in sub:
			out.append(p1.cubic_interpolate(p2, p0, p3, float(s) / sub))
	return out


## Sähkökitara: runko laji 0 kaksisarvinen, 1 yksilovinen. basso: pidempi kaula ja neljä kieltä. Pituus n. 1,0 m (basso 1,17 m).
static func sahkokitara(laji := 0, c := Color(0.75, 0.08, 0.08), basso := false, suojalevy := Color(0.95, 0.93, 0.88)) -> Node3D:
	var n := Node3D.new()
	n.name = "Sahkobasso" if basso else "Sahkokitara"
	var t := 0.042
	S.osa(n, levy(_sulava(RUNGOT[laji]), t), Vector3.ZERO, K.emali(c))
	var z := t / 2.0
	var sl := _sulava([Vector2(0.05, -0.12), Vector2(0.11, -0.06), Vector2(0.075, 0.02), Vector2(0.085, 0.09), Vector2(0.04, 0.085), Vector2(-0.04, 0.09), Vector2(-0.08, 0.11),
		Vector2(-0.075, 0.03), Vector2(-0.06, -0.03), Vector2(0.0, -0.05)], 4)
	if laji == 0:
		S.osa(n, levy(sl, 0.003, 0.001), Vector3(0, 0, z + 0.0015), K.emali(suojalevy))
	var musta := K.emali(Color(0.05, 0.05, 0.055))
	for i in (1 if basso else 3 if laji == 0 else 2):  # mikrofonit
		var y := 0.06 - i * (0.052 if laji == 0 else 0.1) - (0.05 if basso else 0.0)
		S.laatikko(n, Vector3(0.075, 0.018 if laji == 0 else 0.036, 0.009), Vector3(0, y, z + 0.006), musta if suojalevy.get_luminance() > 0.5 else K.kromi(), Vector3(0, 0, 8 if i == 2 else 0))
		for k in (4 if basso else 6):
			S.osa(n, B.cyl(0.0025, 0.0025, 0.002, 6), Vector3(-0.026 + k * (0.0173 if basso else 0.0104), y, z + 0.011), K.kromi(), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.085, 0.03, 0.012), Vector3(0, -0.1, z + 0.006), K.kromi())  # talla
	for i in 3:  # nupit
		S.osa(n, B.cyl(0.01, 0.0115, 0.013, 14), Vector3(0.07 + i * 0.018, -0.075 - i * 0.03, z + 0.008), K.emali(Color(0.95, 0.93, 0.88)) if laji == 0 else musta, Vector3(90, 0, 0))
	S.osa(n, B.cyl(0.009, 0.009, 0.006, 12), Vector3(0.105, -0.155, z + 0.002), K.kromi(), Vector3(90, 0, 0))
	# Kaula, otelauta nauhoineen ja lapa virittimineen.
	var kp := 0.66 if basso else 0.47
	var y0 := 0.075
	S.puu(n, Vector3(0.046, kp, 0.02), Vector3(0, y0 + kp / 2.0, z + 0.002), Color(0.72, 0.5, 0.28))
	S.puu(n, Vector3(0.048, kp, 0.006), Vector3(0, y0 + kp / 2.0, z + 0.015), Color(0.2, 0.11, 0.07))
	var menee := 0.62 if not basso else 0.86
	for i in range(1, 21):
		var fy := y0 + kp - (1.0 - pow(2.0, -i / 12.0)) * menee
		if fy > y0 + 0.01:
			S.laatikko(n, Vector3(0.047, 0.0018, 0.0015), Vector3(0, fy, z + 0.0187), K.kromi())
			if i in [3, 5, 7, 9, 12, 15, 17]:
				S.osa(n, B.cyl(0.0035, 0.0035, 0.0006, 8), Vector3(0, fy + 0.012 * pow(2.0, -i / 12.0) * 1.3, z + 0.0182), B.mat(Color(0.93, 0.92, 0.88)), Vector3(90, 0, 0))
	var ly := y0 + kp
	var lapa := _sulava([Vector2(-0.024, 0.0), Vector2(0.024, 0.0), Vector2(0.028, 0.04), Vector2(0.05, 0.075), Vector2(0.045, 0.155), Vector2(0.01, 0.175), Vector2(-0.025, 0.15), Vector2(-0.034, 0.05)], 4)
	S.osa(n, levy(lapa, 0.015, 0.002), Vector3(0, ly, z - 0.002), K.emali(c) if laji == 1 else K.puu(Color(0.72, 0.5, 0.28), 1))
	S.laatikko(n, Vector3(0.046, 0.005, 0.01), Vector3(0, ly, z + 0.0155), B.mat(Color(0.93, 0.92, 0.88)))
	var kielia := 4 if basso else 6
	for k in kielia:
		var x := -0.018 + k * 0.036 / (kielia - 1)
		var vy := ly + 0.03 + k * (0.032 if basso else 0.02)
		S.osa(n, B.cyl(0.0035, 0.0035, 0.016, 8), Vector3(-0.016 + k * 0.002, vy, z + 0.009), K.kromi(), Vector3(90, 0, 0))
		S.osa(n, B.cyl(0.006, 0.006, 0.02, 8), Vector3(-0.045, vy, z - 0.002), K.kromi(), Vector3(0, 0, 90))
		K.putki(n, Vector3(x * 1.4, -0.1, z + 0.014), Vector3(x, ly, z + 0.021), 0.0009 if basso else 0.0006, K.kromi(), 4)
		K.putki(n, Vector3(x, ly, z + 0.021), Vector3(-0.016 + k * 0.002, vy, z + 0.013), 0.0009 if basso else 0.0006, K.kromi(), 4)
	return n


## Kitaravahvistin: nuppi (kontrollipaneeli, nupit, merkkivalo) kaapin päällä. Juuri lattialla, etu +Z. koko = kaapin mitat.
static func vahvistin(koko := Vector3(0.7, 0.72, 0.36), merkki := "", tormays := true) -> Node3D:
	var n := Node3D.new()
	n.name = "Vahvistin"
	var nahka := B.mat(Color(0.06, 0.06, 0.065))
	var verkko := K.kangas(Color(0.13, 0.12, 0.12), 0, Color(0.2, 0.19, 0.18), Color(0.05, 0.05, 0.05), 0.02)
	var z := koko.z / 2.0
	S.laatikko(n, Vector3(koko.x, koko.y - 0.03, koko.z), Vector3(0, (koko.y + 0.03) / 2.0, 0), nahka)
	S.laatikko(n, Vector3(koko.x - 0.06, koko.y - 0.1, 0.01), Vector3(0, (koko.y + 0.03) / 2.0, z), verkko)
	for sy: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(koko.x - 0.04, 0.012, 0.014), Vector3(0, (koko.y + 0.03) / 2.0 + sy * (koko.y / 2.0 - 0.045), z + 0.002), B.mat(Color(0.88, 0.86, 0.78)))
	for sx: float in [-1.0, 1.0]:
		S.laatikko(n, Vector3(0.012, koko.y - 0.09, 0.014), Vector3(sx * (koko.x / 2.0 - 0.026), (koko.y + 0.03) / 2.0, z + 0.002), B.mat(Color(0.88, 0.86, 0.78)))
		for sz: float in [-1.0, 1.0]:
			S.osa(n, B.cyl(0.02, 0.024, 0.03, 12), Vector3(sx * (koko.x / 2.0 - 0.06), 0.015, sz * (z - 0.05)), B.mat(Color(0.1, 0.1, 0.1)))
			for y: float in [0.05, koko.y - 0.02]:
				S.laatikko(n, Vector3(0.045, 0.045, 0.045), Vector3(sx * (koko.x / 2.0 - 0.02), y, sz * (z - 0.02)), K.rosteri(Color(0.4, 0.41, 0.43)))
		S.laatikko(n, Vector3(0.01, 0.05, 0.15), Vector3(sx * (koko.x / 2.0 + 0.002), koko.y * 0.6, 0), musta_muovi())
	# Nuppiosa.
	var ny := koko.y + 0.005
	S.laatikko(n, Vector3(koko.x - 0.04, 0.23, koko.z * 0.68), Vector3(0, ny + 0.115, 0), nahka)
	var nz := koko.z * 0.34
	S.laatikko(n, Vector3(koko.x - 0.1, 0.07, 0.008), Vector3(0, ny + 0.055, nz + 0.002), K.rosteri(Color(0.78, 0.62, 0.32)))
	S.laatikko(n, Vector3(koko.x - 0.1, 0.1, 0.008), Vector3(0, ny + 0.155, nz + 0.001), verkko)
	for i in 7:
		var x := -koko.x / 2.0 + 0.11 + i * (koko.x - 0.32) / 6.0
		S.osa(n, B.cyl(0.011, 0.013, 0.016, 14), Vector3(x, ny + 0.055, nz + 0.012), musta_muovi(), Vector3(90, 0, 0))
		S.laatikko(n, Vector3(0.002, 0.009, 0.001), Vector3(x, ny + 0.059, nz + 0.0205), B.mat(Color(0.95, 0.95, 0.92)))
	S.osa(n, B.cyl(0.008, 0.008, 0.008, 12), Vector3(koko.x / 2.0 - 0.1, ny + 0.055, nz + 0.008), K.hehku(Color(1.0, 0.12, 0.05), 2.5), Vector3(90, 0, 0))
	S.laatikko(n, Vector3(0.2, 0.018, 0.03), Vector3(0, ny + 0.24, 0), musta_muovi())
	if merkki != "":
		S.laatikko(n, Vector3(0.05 + merkki.length() * 0.04, 0.07, 0.006), Vector3(0, ny + 0.157, nz + 0.006), K.emali(Color(0.05, 0.05, 0.05)))
		S.teksti(n, merkki, Vector3(0, ny + 0.157, nz + 0.0105), 9, Color(0.95, 0.85, 0.35))
	if tormays:
		S.este(n, Vector3(koko.x, koko.y + 0.2, koko.z), Vector3(0, (koko.y + 0.2) / 2.0, 0))
	return n


static func musta_muovi() -> StandardMaterial3D:
	return K.emali(Color(0.045, 0.045, 0.05))
