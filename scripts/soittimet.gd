extends RefCounted
## Soittimet ja vahvistimet: sähkökitara, sähköbasso, vahvistin, vaskipuhaltimet, klarinetti, saksofoni, pianoharmonikka ja rummut
## (puhaltimet, harmonikka ja rummut muoto.gd:llä: yksi verkko, lasketaan kerran). Puhaltimien origo on huulilla ja kello -Z:aan.
## Esikuvat docs/tekijanoikeudet.md, kuvat tools/testit/mallikuvat.tscn ja soittajat_kuvat.tscn. Kitaran juuri on rungon keskellä, etupinta +Z ja kaula +Y:n suuntaan
## (lattialle selälleen: rotation.x = -90°). Kuvaus: docs/sisatilat.md.

const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kalusteet.gd")
const S := preload("res://scripts/sisustus.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Pose := preload("res://scripts/pose.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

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


## Olkahihna kireänä: vartalon leikkaus tasossa, joka kulkee soittimen sarven, olan ja hihnatapin kautta (paikat soittimen g
## avaruudessa), ja leikkauksen kupera peite sarvesta olan yli selän takaa tappiin.
static func hihna(c: Node3D, g: Node3D, sarvi := Vector3(-0.205, 0.115, 0), tappi := Vector3(0.2, 0, 0), olkaluu := "upperarm_l", kerroin := 0.55) -> void:
	var inv := c.global_transform.affine_inverse()
	var pts := Pose.limb_points(c, c, ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"], 1, null, null, true)
	if pts.is_empty():
		return
	var k := inv * g.global_transform
	var a := k * sarvi
	var b := k * tappi
	var ola: Vector3 = c.bone_position(olkaluu)
	var o := Vector3(ola.x * kerroin, ola.y + 0.06, ola.z)
	var n := (o - a).cross(b - a).normalized()
	var u := (o - (a + b) * 0.5).normalized()
	var v := n.cross(u)
	var taso := PackedVector2Array([Vector2.ZERO, Vector2((b - a).dot(u), (b - a).dot(v))])
	for q in pts:
		var d := q - a
		if absf(d.dot(n)) < 0.028:
			taso.append(Vector2(d.dot(u), d.dot(v)))
	var peite := Geometry2D.convex_hull(taso)
	peite.resize(peite.size() - 1)  # viimeinen piste toistaa ensimmäisen
	var ia := 0
	var ib := 0
	for i in peite.size():
		if peite[i].distance_to(taso[0]) < peite[ia].distance_to(taso[0]):
			ia = i
		if peite[i].distance_to(taso[1]) < peite[ib].distance_to(taso[1]):
			ib = i
	var olka := Vector2((o - a).dot(u), (o - a).dot(v))
	var polku := PackedVector2Array()
	for suunta: int in [1, -1]:  # se kierto, joka kulkee olan kautta
		polku = PackedVector2Array([peite[ia]])
		var lahin := INF
		var i := ia
		while i != ib and polku.size() <= peite.size():
			i = posmod(i + suunta, peite.size())
			lahin = minf(lahin, Geometry2D.get_closest_point_to_segment(olka, polku[-1], peite[i]).distance_to(olka))
			polku.append(peite[i])
		if lahin < 0.08:
			break
	var kesk := Vector2.ZERO
	for q in peite:
		kesk += q / peite.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ed := []
	for i in polku.size():
		var d := (polku[mini(i + 1, polku.size() - 1)] - polku[maxi(i - 1, 0)]).normalized()
		var ulos := Vector2(-d.y, d.x)
		if ulos.dot(polku[i] - kesk) < 0.0:
			ulos = -ulos
		var q := polku[i] + ulos * 0.005
		var p := a + u * q.x + v * q.y
		var nn := u * ulos.x + v * ulos.y
		var nyt := [p - n * 0.024, p + n * 0.024, nn]
		if i > 0:
			for t: Array in [[ed[0], ed[2]], [ed[1], ed[2]], [nyt[0], nn], [nyt[0], nn], [ed[1], ed[2]], [nyt[1], nn]]:
				st.set_normal(t[1])
				st.add_vertex(t[0])
		ed = nyt
	var mi := MeshInstance3D.new()
	mi.name = "Hihna"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.06, 0.06)
	mat.roughness = 0.7
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	var kiinni := BoneAttachment3D.new()
	kiinni.bone_name = "spine_03"
	c.skeleton.add_child(kiinni)
	kiinni.add_child(mi)
	mi.global_transform = c.global_transform


# --- Laskettujen soittimien apurit --------------------------------------------------------------------------------------------

static var _verkot := {}


static func _osa(p: Node3D, nimi: String, tee: Callable) -> MeshInstance3D:
	var v: Mesh = Lukko.hae(_verkot, nimi)
	if v == null:
		var m := Muoto.new()
		tee.call(m)
		v = m.verkko()
		Lukko.aseta(_verkot, nimi, v)
	var mi := MeshInstance3D.new()
	mi.mesh = v
	p.add_child(mi)
	return mi


static func _messinki() -> StandardMaterial3D:
	return Varusteet.kiilto(Color(0.93, 0.72, 0.32), 0.7, 0.24)


static func _hopea() -> StandardMaterial3D:
	return Varusteet.kiilto(Color(0.80, 0.81, 0.83), 0.8, 0.24)


static func _muovi(c: Color, karheus := 0.35) -> StandardMaterial3D:
	return Varusteet.kiilto(c, 0.0, karheus)


## Teksti litteänä: tf:n origo on tekstin keskellä, +X lukusuunta, +Y ylös ja +Z katsojaan.
static func _teksti(m: Muoto, t: String, kork: float, tf: Transform3D, mat: Material, fontti := "virallinen") -> void:
	var tm := TextMesh.new()
	tm.text = t
	tm.font = Kyltit.fontti(fontti)
	tm.font_size = 48
	tm.pixel_size = kork / 35.0
	tm.depth = 0.0
	tm.curve_step = 3.0
	var o := m._pinta(mat)
	for si in tm.get_surface_count():
		var ar := tm.surface_get_arrays(si)
		for i: int in ar[Mesh.ARRAY_INDEX]:
			o[0].append(m.tf * (tf * (ar[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i]))
			o[1].append((m.tf.basis * tf.basis.z).normalized())


## Kellosuppilo: ulko- ja sisäpinta. a = kaulan pää, d = suunta, l = pituus, r0 -> r1, jyrkkyys (iso = avautuu vasta lopussa).
static func _kello(m: Muoto, a: Vector3, d: Vector3, l: float, r0: float, r1: float, jyrkkyys: float, mat: Material, seg := 28) -> void:
	var ulko := []
	var sisa := []
	for i in 19:
		var t := i / 18.0
		var r := r0 + (r1 - r0) * (0.22 * t + 0.78 * (exp(jyrkkyys * t) - 1.0) / (exp(jyrkkyys) - 1.0))
		ulko.append(Vector2(r, l * t))
		if i >= 6:
			sisa.append(Vector2(r - 0.0012, l * t))
	ulko.append_array([Vector2(r1 + 0.0022, l + 0.0008), Vector2(r1 + 0.0024, l + 0.0030), Vector2(r1 + 0.0004, l + 0.0040), Vector2(r1 - 0.0014, l + 0.0025)])
	sisa.reverse()
	m.sorvi(a, d, ulko + sisa + [Vector2(0, l * 6.0 / 18.0)], mat, seg, 60.0)


## Suukappale: kuppi huulilla (origo), varsi suuntaan d.
static func _suukappale(m: Muoto, a: Vector3, d: Vector3, k := 1.0) -> void:
	m.sorvi(a, d, [Vector2(0.0050 * k, 0.006 * k), Vector2(0.0085 * k, 0.0008 * k), Vector2(0.0110 * k, 0.0), Vector2(0.0132 * k, 0.0014 * k), Vector2(0.0130 * k, 0.0040 * k), Vector2(0.0105 * k, 0.0100 * k), Vector2(0.0070 * k, 0.0200 * k),
		Vector2(0.0046 * k, 0.0270 * k), Vector2(0.0048 * k, 0.0500 * k), Vector2(0.0060 * k, 0.0720 * k)], _hopea(), 18)


## Männän pesä: pohjakorkki, pesä, yläkorkki, varsi ja helmiäisnappi. a = pesän alapää, suunta d.
static func _mannan_pesa(m: Muoto, a: Vector3, d: Vector3, l: float, r: float, varsi := 0.020) -> void:
	var met := _messinki()
	m.sorvi(a, d, [Vector2(0, -0.004), Vector2(r * 0.55, -0.004), Vector2(r * 0.8, -0.001), Vector2(r * 1.10, 0.0), Vector2(r * 1.10, l * 0.10), Vector2(r, l * 0.11), Vector2(r, l * 0.88), Vector2(r * 1.12, l * 0.885), Vector2(r * 1.12, l * 0.975),
		Vector2(r * 0.80, l), Vector2(r * 0.42, l + 0.0015)], met, 14)
	m.sorvi(a, d, [Vector2(r * 0.28, l), Vector2(r * 0.28, l + varsi), Vector2(r * 0.70, l + varsi + 0.0008), Vector2(r * 0.80, l + varsi + 0.0035), Vector2(r * 0.72, l + varsi + 0.0052)], _hopea(), 12)
	m.sorvi(a, d, [Vector2(r * 0.72, l + varsi + 0.0052), Vector2(r * 0.4, l + varsi + 0.0047), Vector2(0, l + varsi + 0.0045)], _muovi(Color(0.93, 0.92, 0.88), 0.15), 12)


# --- Vaskipuhaltimet ----------------------------------------------------------------------------------------------------------

## B-trumpetti, 0,48 m. Vasen käsi mäntien pesien ympärillä (TRUMPETTI_VASEN, pystyakseli), oikean sormet napeilla (TRUMPETTI_OIKEA).
const TRUMPETTI_VASEN := Vector3(-0.017, -0.030, -0.208)
const TRUMPETTI_OIKEA := Vector3(-0.017, 0.052, -0.208)

static func trumpetti() -> Node3D:
	var n := Node3D.new()
	_osa(n, "trumpetti", func(m: Muoto) -> void:
		var met := _messinki()
		var hop := _hopea()
		_suukappale(m, Vector3.ZERO, Vector3.FORWARD)
		m.sorvi(Vector3(0, 0, -0.058), Vector3.FORWARD, [Vector2(0.0060, 0), Vector2(0.0072, 0.001), Vector2(0.0072, 0.024), Vector2(0.0056, 0.026)], met, 14)
		var r := 0.0056
		# Suuputki eteen, viritysluisti ja paluu 3. männälle.
		m.putki([Vector3(0, 0, -0.07), Vector3(0, 0, -0.345), Vector3(0, -0.006, -0.362), Vector3(0, -0.028, -0.374), Vector3(0, -0.050, -0.362), Vector3(0, -0.056, -0.345), Vector3(0, -0.056, -0.235)], r, met, 12, 4)
		for y: float in [0.0, -0.056]:
			m.sorvi(Vector3(0, y, -0.318), Vector3.FORWARD, [Vector2(r, 0), Vector2(r + 0.0014, 0.0005), Vector2(r + 0.0014, 0.0060), Vector2(r, 0.0065)], hop, 14)
		# Männät ja niiden luistit.
		for k in 3:
			_mannan_pesa(m, Vector3(-0.017, -0.088, -0.185 - k * 0.023), Vector3.UP, 0.112, 0.0094)
			m.tanko(Vector3(0, -0.056, -0.2 - k * 0.018), Vector3(-0.034, -0.052 + k * 0.012, -0.19 - k * 0.018), 0.0052, met)
		m.putki([Vector3(-0.026, -0.020, -0.231), Vector3(-0.042, -0.020, -0.240), Vector3(-0.045, -0.020, -0.300), Vector3(-0.045, -0.032, -0.316), Vector3(-0.045, -0.044, -0.300), Vector3(-0.042, -0.044, -0.240), Vector3(-0.026, -0.044, -0.231)], 0.0050, met, 10, 4)
		m.putki([Vector3(-0.017, -0.016, -0.176), Vector3(-0.017, -0.016, -0.140), Vector3(-0.017, -0.027, -0.128), Vector3(-0.017, -0.038, -0.140), Vector3(-0.017, -0.038, -0.176)], 0.0050, met, 10, 4)
		# Kelloputki 1. männältä taakse, mutka ja eteen.
		m.putki([Vector3(-0.024, -0.056, -0.180), Vector3(-0.034, -0.056, -0.150), Vector3(-0.036, -0.054, -0.112), Vector3(-0.036, -0.028, -0.090), Vector3(-0.036, -0.004, -0.108), Vector3(-0.036, 0.0, -0.135), Vector3(-0.036, 0.0, -0.215)], func(t: float) -> float: return lerpf(0.0056, 0.0072, t), met, 12, 4)
		_kello(m, Vector3(-0.036, 0, -0.21), Vector3.FORWARD, 0.275, 0.0072, 0.0600, 5.2, met)
		# Tuet, sormikoukku ja vesiläppä.
		for z: float in [-0.150, -0.300]:
			m.tanko(Vector3(0, 0, z), Vector3(-0.036, 0, z), 0.0022, met, -1.0, 8)
		m.putki([Vector3(0.0, 0.004, -0.262), Vector3(0.004, 0.018, -0.262), Vector3(0.010, 0.022, -0.272), Vector3(0.012, 0.012, -0.284)], 0.0022, met, 6, 4)
		m.tanko(Vector3(0, -0.028, -0.376), Vector3(0, -0.028, -0.384), 0.0045, hop, 0.0035, 10)
		m.tanko(Vector3(0.004, -0.030, -0.381), Vector3(0.004, -0.056, -0.352), 0.0016, met, -1.0, 6))
	return n


## Tenoripasuuna: kello vasemman olan yli. Lapsi "luisti" liukuu -Z:aan (position.z = -ulosveto). Oikea käsi luistin tuella
## (PASUUNA_OIKEA + luistin siirto), vasen sisäluistin tuella (PASUUNA_VASEN).
const PASUUNA_VASEN := Vector3(-0.074, -0.062, -0.062)  # kellon ja luistin liitos, pystyakseli
const PASUUNA_OIKEA := Vector3(-0.036, -0.022, -0.270)
const PASUUNA_ALA := Vector3(-0.072, -0.044, 0)  # luistin toinen putki ensimmäiseen nähden

static func pasuuna() -> Node3D:
	var n := Node3D.new()
	var b := PASUUNA_ALA
	_osa(n, "pasuuna", func(m: Muoto) -> void:
		var met := _messinki()
		var hop := _hopea()
		_suukappale(m, Vector3.ZERO, Vector3.FORWARD, 1.35)
		# Sisäluisti (hopeinen) ja sen tuet.
		m.tanko(Vector3(0, 0, -0.085), Vector3(0, 0, -0.30), 0.0062, hop, -1.0, 14)
		m.tanko(b + Vector3(0, 0, -0.060), b + Vector3(0, 0, -0.30), 0.0062, hop, -1.0, 14)
		for q: Vector3 in [Vector3(0, 0, -0.078), b + Vector3(0, 0, -0.050)]:
			m.sorvi(q, Vector3.FORWARD, [Vector2(0.0062, 0), Vector2(0.0092, 0.001), Vector2(0.0092, 0.034), Vector2(0.0062, 0.036)], met, 14)
		m.tanko(Vector3(0, 0, -0.100), b + Vector3(0, 0, -0.100), 0.0042, hop, -1.0, 10)
		# Kello-osa: liitos, putki taakse vasemman olan yli, viritysluisti ja kello eteen.
		m.sorvi(b + Vector3(0, 0, -0.052), Vector3.BACK, [Vector2(0.0070, 0), Vector2(0.0115, 0.002), Vector2(0.0115, 0.020), Vector2(0.0074, 0.024)], met, 16)
		var y := Vector3(-0.122, 0.092, 0)
		var a := Vector3(-0.112, -0.042, 0)
		m.putki([b + Vector3(0, 0, -0.035), Vector3(-0.088, -0.046, 0.02), a + Vector3(0, 0, 0.10), a + Vector3(0, 0, 0.255), a + Vector3(-0.002, 0.012, 0.300), (a + y) * 0.5 + Vector3(0, 0, 0.330), y + Vector3(0.002, -0.012, 0.300), y + Vector3(0, 0, 0.255), y + Vector3(0, 0, 0.0)],
			func(t: float) -> float: return lerpf(0.0072, 0.0105, t), met, 14, 5)
		for q: Vector3 in [a, y]:
			m.sorvi(q + Vector3(0, 0, 0.225), Vector3.BACK, [Vector2(0.0085, 0), Vector2(0.0118, 0.001), Vector2(0.0118, 0.012), Vector2(0.0085, 0.013)], hop, 14)
		for z: float in [0.200, 0.02]:
			m.tanko(a + Vector3(0, 0, z), y + Vector3(0, 0, z), 0.0036, met, -1.0, 8)
		_kello(m, y + Vector3(0, 0, 0.01), Vector3.FORWARD, 0.58, 0.0105, 0.1000, 5.6, met, 36)
		# Vastapaino viritysluistin mutkassa.
		m.sorvi((a + y) * 0.5 + Vector3(0, 0, 0.318), Vector3.BACK, [Vector2(0, 0), Vector2(0.020, 0.002), Vector2(0.022, 0.010), Vector2(0.018, 0.020), Vector2(0, 0.023)], met, 16))
	var luisti := Node3D.new()
	luisti.name = "luisti"
	n.add_child(luisti)
	_osa(luisti, "pasuunan_luisti", func(m: Muoto) -> void:
		var met := _messinki()
		var hop := _hopea()
		var kaari := []
		for i in 9:
			var a := PI * i / 8.0
			kaari.append(b * (0.5 - 0.5 * cos(a)) + Vector3(0, 0, -0.745 - 0.042 * sin(a)))
		m.putki([Vector3(0, 0, -0.262)] + kaari + [b + Vector3(0, 0, -0.262)], 0.0078, met, 14, 2)
		for q: Vector3 in [Vector3.ZERO, b]:
			m.sorvi(q + Vector3(0, 0, -0.250), Vector3.FORWARD, [Vector2(0.0066, 0), Vector2(0.0104, 0.001), Vector2(0.0104, 0.046), Vector2(0.0078, 0.049)], hop, 14)
			m.sorvi(q + Vector3(0, 0, -0.700), Vector3.FORWARD, [Vector2(0.0078, 0), Vector2(0.0096, 0.001), Vector2(0.0096, 0.030), Vector2(0.0078, 0.031)], hop, 14)
		m.tanko(Vector3(0, 0, -0.270), b + Vector3(0, 0, -0.270), 0.0044, hop, -1.0, 10)
		m.tanko(b * 0.5 + Vector3(0, 0, -0.785), b * 0.5 + Vector3(0, 0, -0.800), 0.0055, met, 0.0040, 10))
	return n


## Baritonitorvi (iso = false) tai tuuba (iso = true). Kehys: kello ylös, origo runkotason keskellä; suu = huulten paikka samassa
## kehyksessä. Vasen käsi rungon ympäri (meta "vasen", pystyakseli), oikea männillä (meta "oikea").
static func baritoni(iso: bool, suu: Vector3) -> Node3D:
	var n := Node3D.new()
	var k := 1.3 if iso else 1.0
	var rb := 0.167 if iso else 0.118
	var bx := -(0.155 + rb)
	var rx := 0.075 * k
	var yla := (1.74 if iso else 1.66) - 1.13
	var ala := -0.075 * k
	n.set_meta("vasen", Vector3(bx, 0.03 * k, 0))
	n.set_meta("oikea", Vector3(-0.012, 0.125 * k, -0.058))
	n.set_meta("runko_r", 0.036 * k)
	_osa(n, "baritoni%d" % int(iso), func(m: Muoto) -> void:
		var met := _messinki()
		var hop := _hopea()
		var kl := 0.40 * k
		_kello(m, Vector3(bx, yla - kl, 0), Vector3.UP, kl, 0.044 * k, rb, 3.6, met, 40)
		# Runko: kellosta alas, iso kaari, oikeaa kylkeä ylös, yläkaari ja alas männille.
		var reitti := [Vector3(bx, yla - kl + 0.004, 0), Vector3(bx, lerpf(yla - kl, ala, 0.5), 0), Vector3(bx, ala, 0)]
		var c := Vector3((bx + rx) / 2.0, ala, 0)
		var rr := (rx - bx) / 2.0
		for i in range(1, 8):
			var a := PI * i / 8.0
			reitti.append(c + Vector3(-cos(a) * rr, -sin(a) * rr * 0.92, 0))
		var y1 := yla - 0.21 * k
		reitti.append_array([Vector3(rx, ala, 0), Vector3(rx, 0.12 * k, 0), Vector3(rx, y1, 0)])
		var r2 := 0.050 * k
		for i in range(1, 6):
			var a := PI * i / 6.0
			reitti.append(Vector3(rx - r2 + cos(a) * r2, y1 + sin(a) * r2, 0))
		reitti.append_array([Vector3(rx - r2 * 2.0, y1, 0), Vector3(rx - r2 * 2.0, 0.11 * k, -0.01)])
		m.putki(reitti, func(t: float) -> float: return lerpf(0.0440, 0.0290, clampf(t / 0.55, 0.0, 1.0)) * k if t < 0.55 else lerpf(0.0290, 0.0125, (t - 0.55) / 0.45) * k, met, 18, 3)
		for q: Array in [[Vector3(bx, ala + 0.012, 0), 0.0418], [Vector3(rx, ala + 0.012, 0), 0.0325], [Vector3(rx, y1 - 0.02, 0), 0.0235]]:  # liitosholkit
			m.sorvi(q[0], Vector3.UP, [Vector2(float(q[1]) * k * 0.94, -0.013), Vector2(float(q[1]) * k * 1.07, -0.012), Vector2(float(q[1]) * k * 1.07, 0.012), Vector2(float(q[1]) * k * 0.94, 0.013)], hop, 22)
		# Männät vinosti edessä ja luistit niiden alla.
		for v in 3:
			var x := (-0.048 + v * 0.036) * k
			_mannan_pesa(m, Vector3(x, -0.050 * k, -0.052 * k), Vector3.UP, 0.150 * k, 0.0140 * k, 0.026)
			var l: float = [0.085, 0.045, 0.115][v] * k
			m.putki([Vector3(x - 0.007 * k, -0.02 * k, -0.062 * k), Vector3(x - 0.012 * k, -0.045 * k, -0.074 * k), Vector3(x - 0.012 * k, -0.05 * k - l, -0.074 * k), Vector3(x, -0.066 * k - l, -0.074 * k), Vector3(x + 0.012 * k, -0.05 * k - l, -0.074 * k),
				Vector3(x + 0.012 * k, -0.045 * k, -0.074 * k), Vector3(x + 0.007 * k, -0.02 * k, -0.062 * k)], 0.0074 * k, met, 10, 4)
		m.putki([Vector3(rx - r2 * 2.0, 0.11 * k, -0.01), Vector3(-0.040 * k, 0.075 * k, -0.034 * k), Vector3(-0.030 * k, 0.055 * k, -0.048 * k)], 0.0110 * k, met, 12, 4)
		m.putki([Vector3(0.024 * k, 0.02 * k, -0.050 * k), Vector3(0.055 * k, 0.02 * k, -0.045 * k), Vector3(rx - 0.006 * k, 0.0, -0.030 * k), Vector3(rx, -0.03 * k, -0.010 * k)], 0.0110 * k, met, 12, 4)
		# Suuputki: männiltä rungon editse suulle.
		var h := (suu - Vector3(suu.x, suu.y - 0.10, suu.z - 0.12)).normalized()
		m.putki([Vector3(-0.055 * k, 0.03 * k, -0.050 * k), Vector3(-0.095 * k, 0.05 * k, -0.048 * k), Vector3(-0.115 * k, 0.12 * k, -0.045 * k), Vector3(-0.100 * k, lerpf(0.12 * k, suu.y, 0.55), -0.035), suu - h * 0.14, suu - h * 0.06],
			func(t: float) -> float: return lerpf(0.0090 * k, 0.0062, t), met, 12, 5)
		_suukappale(m, suu, -h, 1.45 if iso else 1.3)
		# Tuet rungon ja kellon väliin.
		for y: float in [0.16 * k, 0.02 * k]:
			m.tanko(Vector3(bx, y, 0), Vector3(-0.055 * k, y, -0.045 * k), 0.0042, met, -1.0, 8))
	return n


## Klarinetti suusta b:hen: suukappale siteineen, eebenpuinen runko, hopeiset holkit, rengasläpät, vipuakselit ja kello.
static func klarinetti(a: Vector3, b: Vector3) -> Node3D:
	var n := Node3D.new()
	var d := (b - a).normalized()
	var ylos := (Vector3.UP - d * d.y).normalized()  # läppien puoli: poispäin soittajasta
	var eteen := -ylos if ylos.z > 0.0 else ylos
	n.transform = Transform3D(Basis(d.cross(eteen), -d, eteen), a)  # +Z = läpät, -Y = kohti kelloa
	_osa(n, "klarinetti%.2f" % a.distance_to(b), func(m: Muoto) -> void:
		var musta := _muovi(Color(0.035, 0.030, 0.030), 0.28)
		var hop := _hopea()
		var al := Vector3.DOWN
		var l := a.distance_to(b)
		m.sorvi(Vector3.ZERO, al, [Vector2(0, -0.012), Vector2(0.0040, -0.011), Vector2(0.0085, 0.010), Vector2(0.0122, 0.040), Vector2(0.0128, 0.062), Vector2(0.0132, 0.064), Vector2(0.0132, 0.070)], musta, 18)
		m.sorvi(Vector3.ZERO, al, [Vector2(0.0110, 0.022), Vector2(0.0128, 0.024), Vector2(0.0138, 0.046), Vector2(0.0124, 0.047)], hop, 18)
		m.sorvi(Vector3.ZERO, al, [Vector2(0.0132, 0.070), Vector2(0.0142, 0.085), Vector2(0.0128, 0.108), Vector2(0.0125, 0.114), Vector2(0.0125, l * 0.52), Vector2(0.0136, l * 0.53), Vector2(0.0136, l * 0.56), Vector2(0.0130, l * 0.57), Vector2(0.0135, l - 0.085)], musta, 18)
		m.sorvi(Vector3(0, -(l - 0.085), 0), al, [Vector2(0.0135, 0), Vector2(0.0150, 0.010), Vector2(0.0190, 0.045), Vector2(0.0260, 0.072), Vector2(0.0330, 0.085), Vector2(0.0315, 0.0865), Vector2(0.0240, 0.070), Vector2(0.0, 0.050)], musta, 24)
		for y: float in [0.070, 0.112, l * 0.525, l * 0.565, l - 0.087]:
			m.sorvi(Vector3(0, -y, 0), al, [Vector2(0.0130, -0.0035), Vector2(0.0152, -0.0030), Vector2(0.0152, 0.0030), Vector2(0.0130, 0.0035)], hop, 18)
		m.sorvi(Vector3(0, -(l - 0.003), 0), al, [Vector2(0.0325, 0), Vector2(0.0342, 0.001), Vector2(0.0342, 0.005), Vector2(0.0325, 0.006)], hop, 24)
		for i in 7:  # rengasläpät
			var y := -(0.150 + i * (l - 0.29) / 6.0)
			var ren := []
			for j in 12:
				ren.append(Vector3(cos(TAU * j / 12.0) * 0.0070, y + sin(TAU * j / 12.0) * 0.0070, 0.0142))
			m.putki(ren, 0.0014, hop, 5, 1, true)
			m.tanko(Vector3(0.0070, y, 0.0140), Vector3(0.0125, y, 0.0110), 0.0014, hop, -1.0, 6)
		for s: Array in [[0.0128, 0.0108, 0.13, 0.50], [-0.0135, 0.0095, 0.20, 0.50], [0.0136, 0.0100, 0.58, 0.88], [-0.0145, 0.0085, 0.56, 0.90]]:  # vipuakselit
			m.tanko(Vector3(s[0], -l * float(s[2]), s[1]), Vector3(s[0], -l * float(s[3]), s[1]), 0.0017, hop, -1.0, 8)
		for q: Array in [[0.0100, 0.24, 0.0075], [-0.0115, 0.36, 0.0070], [-0.0110, 0.62, 0.0085], [0.0100, 0.72, 0.0095], [-0.0090, 0.79, 0.0100], [0.0060, 0.85, 0.0105]]:  # peittoläpät
			var x: float = q[0]
			var ulos := Vector3(x, 0, 0.0095).normalized()
			m.sorvi(Vector3(0, -l * float(q[1]), 0) + ulos * 0.0145, ulos, [Vector2(float(q[2]), 0), Vector2(float(q[2]), 0.0014), Vector2(float(q[2]) * 0.8, 0.0024), Vector2(0, 0.0028)], hop, 12))
	return n


## Alttosaksofoni: origo huulilla, runko alas ja hieman eteen, kello ylös eteen.
const SAKSOFONI_VASEN := Vector3(0.010, -0.235, -0.168)
const SAKSOFONI_OIKEA := Vector3(0.030, -0.455, -0.205)

static func saksofoni() -> Node3D:
	var n := Node3D.new()
	_osa(n, "saksofoni", func(m: Muoto) -> void:
		var met := _messinki()
		var musta := _muovi(Color(0.035, 0.030, 0.030), 0.25)
		var korkki := _muovi(Color(0.62, 0.44, 0.27), 0.85)
		var helmi := _muovi(Color(0.95, 0.94, 0.90), 0.15)
		var kd := Vector3(0, -0.12, -1.0).normalized()
		m.sorvi(Vector3(0, 0, 0.008), kd, [Vector2(0, 0), Vector2(0.0050, 0.001), Vector2(0.0110, 0.030), Vector2(0.0128, 0.058), Vector2(0.0128, 0.082), Vector2(0.0098, 0.083)], musta, 16)
		m.sorvi(Vector3(0, 0, 0.008), kd, [Vector2(0.0105, 0.028), Vector2(0.0128, 0.030), Vector2(0.0142, 0.052), Vector2(0.0128, 0.053)], met, 16)
		m.tanko(Vector3(0, -0.009, -0.070), Vector3(0, -0.012, -0.092), 0.0092, korkki, -1.0, 14)
		# Kaula, runko, polvi ja kellon varsi samana kartiona.
		m.putki([Vector3(0, -0.011, -0.088), Vector3(0.001, -0.017, -0.118), Vector3(0.003, -0.040, -0.140), Vector3(0.006, -0.072, -0.148)], func(t: float) -> float: return lerpf(0.0088, 0.0120, t), met, 14, 5)
		var a := Vector3(0.007, -0.080, -0.149)
		var b := Vector3(0.036, -0.560, -0.222)
		m.sorvi(a, (b - a).normalized(), [Vector2(0.0125, -0.012), Vector2(0.0158, -0.011), Vector2(0.0158, 0.010), Vector2(0.0130, 0.012)], met, 16)
		m.putki([a, a.lerp(b, 0.33), a.lerp(b, 0.66), b, Vector3(0.039, -0.608, -0.238), Vector3(0.043, -0.632, -0.268), Vector3(0.047, -0.612, -0.302), Vector3(0.050, -0.560, -0.316)], func(t: float) -> float: return lerpf(0.0130, 0.0410, t), met, 20, 5)
		_kello(m, Vector3(0.050, -0.565, -0.3155), Vector3(0.02, 0.985, -0.17).normalized(), 0.235, 0.0410, 0.0620, 4.6, met, 32)
		m.sorvi(b, (b - a).normalized(), [Vector2(0.0290, -0.004), Vector2(0.0325, -0.003), Vector2(0.0325, 0.004), Vector2(0.0290, 0.005)], met, 24)
		# Läpät rungon etupuolella ja kyljissä, helmiäisnapit sormille ja vipuakselit.
		var d := (b - a).normalized()
		var etu := (Vector3.FORWARD - d * d.dot(Vector3.FORWARD)).normalized()
		var sivu := d.cross(etu).normalized()
		for i in 9:
			var t := 0.10 + i * 0.098
			var rr := lerpf(0.0135, 0.0275, t)
			var lr := lerpf(0.0085, 0.0170, t)
			var ul := (etu + sivu * (0.55 if i % 2 == 0 else -0.45)).normalized()
			m.sorvi(a.lerp(b, t) + ul * (rr + 0.002), ul, [Vector2(lr * 0.86, -0.004), Vector2(lr, 0.0), Vector2(lr, 0.0025), Vector2(lr * 0.7, 0.0040), Vector2(0, 0.0036)], met, 16)
			if i % 3 != 2:
				m.sorvi(a.lerp(b, t) + ul * (rr + 0.0060), ul, [Vector2(0.0058, 0.0), Vector2(0.0058, 0.0012), Vector2(0, 0.0006)], helmi, 12)
		for s: float in [-1.0, 1.0]:
			m.tanko(a.lerp(b, 0.06) + sivu * s * 0.0195 + etu * 0.008, a.lerp(b, 0.95) + sivu * s * 0.0330 + etu * 0.010, 0.0020, met, -1.0, 8)
			m.tanko(a.lerp(b, 0.30) + sivu * s * 0.0235 + etu * 0.016, a.lerp(b, 0.92) + sivu * s * 0.0345 + etu * 0.019, 0.0017, met, -1.0, 8)
			for i in 6:
				var t := 0.12 + i * 0.155
				var rr := lerpf(0.0135, 0.0280, t)
				m.tanko(a.lerp(b, t) + sivu * s * rr * 0.9, a.lerp(b, t) + sivu * s * (rr + 0.0070) + etu * 0.009, 0.0020, met, 0.0026, 6)
		for q: Array in [[Vector3(0.047, -0.500, -0.326), 0.0215], [Vector3(0.049, -0.440, -0.336), 0.0205]]:  # kellon isot läpät suojakehineen
			var ul := Vector3(-0.90, 0.05, 0.30).normalized()
			m.sorvi((q[0] as Vector3) + ul * 0.045, ul, [Vector2(float(q[1]) * 0.9, -0.004), Vector2(q[1], 0), Vector2(q[1], 0.003), Vector2(float(q[1]) * 0.6, 0.005), Vector2(0, 0.0045)], met, 18)
		m.tanko(b + Vector3(0.004, 0.010, -0.028), Vector3(0.049, -0.545, -0.278), 0.0040, met, -1.0, 8))  # rungon ja kellon tuki
	return n


# --- Pianoharmonikka ----------------------------------------------------------------------------------------------------------

## Pianoharmonikka (120-bassoinen, punainen helmiäinen): lapset "diskantti" (paikallaan), "palje" (skaalataan x:ssä, pituus HAITARI_PALJE)
## ja "basso" (siirtyy palkeen mukana). Yleisö -Z, soittajan oikea +X (koskettimet), origo kotelon keskellä.
const HAITARI_PALJE := 0.306

static func haitari(merkki := "HOHMERI") -> Node3D:
	var n := Node3D.new()
	var pun := Color(0.62, 0.030, 0.045)
	# Pyöristetty kotelo x-akselin suuntaan.
	var kotelo := func(m: Muoto, x0: float, x1: float, h: float, z0: float, z1: float, mat: Material) -> void:
		var ren := []
		for q: Array in [[0.0, 0.012], [0.004, 0.004], [0.012, 0.0], [x1 - x0 - 0.012, 0.0], [x1 - x0 - 0.004, 0.004], [x1 - x0, 0.012]]:
			ren.append(Muoto.soikio(Vector3(x0 + float(q[0]), 0, (z0 + z1) / 2.0), Vector3(0, h / 2.0 - float(q[1]), 0), Vector3(0, 0, (z1 - z0) / 2.0 - float(q[1])), 36, 7.0))
		m.loft(ren, mat)
	var dis := Node3D.new()
	dis.name = "diskantti"
	n.add_child(dis)
	dis.position = Vector3(0.2, 0, 0)
	_osa(dis, "haitari_diskantti", func(m: Muoto) -> void:
		var hel := Varusteet.kiilto(pun, 0.15, 0.12)
		var kro := _hopea()
		var must := _muovi(Color(0.025, 0.025, 0.028), 0.3)
		kotelo.call(m, -0.055, 0.055, 0.440, -0.105, 0.100, hel)
		# Säleikkö: musta kangas ja kromisäleet kotelon etupinnassa.
		var z := -0.1062
		m.loft([Muoto.soikio(Vector3(0.012, 0, z + 0.004), Vector3(0.032, 0, 0), Vector3(0, 0.196, 0), 32, 5.0), Muoto.soikio(Vector3(0.012, 0, z), Vector3(0.032, 0, 0), Vector3(0, 0.196, 0), 32, 5.0)], must)
		var keh := []
		for q: Vector3 in Muoto.soikio(Vector3(0.012, 0, z - 0.001), Vector3(0.032, 0, 0), Vector3(0, 0.196, 0), 32, 5.0):
			keh.append(q)
		m.putki(keh, 0.0028, kro, 6, 1, true)
		for i in 23:
			var y := -0.176 + i * 0.016
			m.tanko(Vector3(-0.018, y, z - 0.001), Vector3(0.042, y, z - 0.001), 0.0017, kro, -1.0, 5)
		_teksti(m, merkki, 0.022, Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(-0.037, 0, -0.1058)), kro)
		for i in 7:  # äänikertakytkimet
			m.loft([Muoto.soikio(Vector3(0.052, -0.066 + i * 0.022, z + 0.012), Vector3(0.0065, 0, 0), Vector3(0, 0.0095, 0), 12, 5.0), Muoto.soikio(Vector3(0.054, -0.066 + i * 0.022, z - 0.004), Vector3(0.0055, 0, 0), Vector3(0, 0.0085, 0), 12, 5.0)], _muovi(Color(0.93, 0.92, 0.88), 0.25))
		# Koskettimisto: pohjalauta, 24 valkoista ja mustat.
		kotelo.call(m, 0.050, 0.168, 0.452, -0.040, -0.002, hel)
		var valk := _muovi(Color(0.94, 0.935, 0.90), 0.16)
		var lev := 0.436 / 24.0
		for i in 24:
			var y := -0.218 + (i + 0.5) * lev
			m.loft([Muoto.soikio(Vector3(0.064, y, -0.046), Vector3(0, lev / 2.0 - 0.0007, 0), Vector3(0, 0, 0.0085), 12, 6.0), Muoto.soikio(Vector3(0.163, y, -0.046), Vector3(0, lev / 2.0 - 0.0007, 0), Vector3(0, 0, 0.0085), 12, 6.0), Muoto.soikio(Vector3(0.167, y, -0.045), Vector3(0, lev / 2.0 - 0.0025, 0), Vector3(0, 0, 0.0065), 12, 4.0)], valk)
			if i % 7 in [0, 1, 3, 4, 5] and i < 23:
				var yb := y + lev / 2.0
				m.loft([Muoto.soikio(Vector3(0.063, yb, -0.058), Vector3(0, 0.0048, 0), Vector3(0, 0, 0.0075), 10, 5.0), Muoto.soikio(Vector3(0.122, yb, -0.058), Vector3(0, 0.0048, 0), Vector3(0, 0, 0.0075), 10, 5.0), Muoto.soikio(Vector3(0.127, yb, -0.054), Vector3(0, 0.0040, 0), Vector3(0, 0, 0.0040), 10, 4.0)], must))
	var pal := Node3D.new()
	pal.name = "palje"
	n.add_child(pal)
	pal.position = Vector3(0.145, 0, 0)
	_osa(pal, "haitari_palje", func(m: Muoto) -> void:
		var must := _muovi(Color(0.030, 0.028, 0.030), 0.6)
		var kan := _muovi(Color(0.50, 0.020, 0.035), 0.75)
		var kro := _hopea()
		var ren := []
		var tait := 17
		for i in tait * 2 + 1:
			var ulko := i % 2 == 0
			ren.append(Muoto.soikio(Vector3(-HAITARI_PALJE * i / (tait * 2.0), 0, 0), Vector3(0, 0.213 if ulko else 0.190, 0), Vector3(0, 0, 0.102 if ulko else 0.080), 32, 8.0))
		m.loft(ren, kan, false, 10.0)
		for i in range(0, tait * 2 + 1, 2):
			var x := -HAITARI_PALJE * i / (tait * 2.0)
			m.putki(Array(Muoto.soikio(Vector3(x, 0, 0), Vector3(0, 0.2135, 0), Vector3(0, 0, 0.1025), 28, 8.0)), 0.0024, must, 5, 1, true)
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					m.putki([Vector3(x, sy * 0.180, sz * 0.1030), Vector3(x, sy * 0.203, sz * 0.1025), Vector3(x, sy * 0.2125, sz * 0.094), Vector3(x, sy * 0.2140, sz * 0.075)], 0.0031, kro, 5, 2))
	var bas := Node3D.new()
	bas.name = "basso"
	n.add_child(bas)
	_osa(bas, "haitari_basso", func(m: Muoto) -> void:
		var hel := Varusteet.kiilto(pun, 0.15, 0.12)
		var must := _muovi(Color(0.025, 0.025, 0.028), 0.3)
		var kro := _hopea()
		var valk := _muovi(Color(0.94, 0.935, 0.90), 0.16)
		kotelo.call(m, -0.050, 0.050, 0.436, -0.104, 0.104, hel)
		# Nappitaulu ulkokyljessä vinossa: 6 riviä × 14 nappia.
		m.loft([Muoto.soikio(Vector3(-0.049, 0, -0.030), Vector3(0, 0.180, 0), Vector3(0, 0, 0.058), 28, 5.0), Muoto.soikio(Vector3(-0.054, 0, -0.030), Vector3(0, 0.177, 0), Vector3(0, 0, 0.055), 28, 5.0)], must)
		for r in 6:
			for c in 14:
				m.sorvi(Vector3(-0.053, -0.158 + c * 0.0225 + r * 0.0042, -0.073 + r * 0.0165), Vector3.LEFT, [Vector2(0.0056, 0), Vector2(0.0056, 0.0065), Vector2(0.0042, 0.0085), Vector2(0, 0.0090)], valk, 8)
		_teksti(m, merkki, 0.017, Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(0.0, 0, -0.1052)), kro)
		for sy: float in [-1.0, 1.0]:  # kromiset kulmaraudat ja kumijalat
			m.loft([Muoto.soikio(Vector3(-0.030, sy * 0.2185, 0), Vector3(0.012, 0, 0), Vector3(0, 0, 0.092), 16, 5.0), Muoto.soikio(Vector3(-0.030, sy * 0.2205, 0), Vector3(0.010, 0, 0), Vector3(0, 0, 0.090), 16, 5.0)], kro)
		# Käsihihna kaarella kyljen päällä.
		var nah := _muovi(Color(0.10, 0.060, 0.035), 0.6)
		var hih := []
		for i in 13:
			var t := i / 12.0
			hih.append(Muoto.soikio(Vector3(-0.052 - 0.046 * pow(sin(PI * t), 0.6), lerpf(-0.205, 0.205, t), 0.066), Vector3(0, 0, 0.026), Vector3(0.0018, 0, 0) if t > 0.1 and t < 0.9 else Vector3(0.0018, 0.0010, 0), 12, 4.0))
		m.loft(hih, nah))
	return n


# --- Rummut -------------------------------------------------------------------------------------------------------------------

## Rumpu Muotoon: c = kannen keskikohta, y-akseli ylös (m.tf kallistaa). Kuori, vanteet, kiristystangot, ruuvit ja kalvot.
static func rumpu(m: Muoto, c: Vector3, r: float, syv: float, kuori: Material, vanne: Material = null, tangot := 8) -> void:
	var kro := _hopea()
	if vanne == null:
		vanne = kro
	var kalvo := _muovi(Color(0.92, 0.91, 0.86), 0.55)
	var al := Vector3.DOWN
	m.sorvi(c, al, [Vector2(r, 0.004), Vector2(r, syv - 0.004)], kuori, 36)
	m.sorvi(c, al, [Vector2(0, 0.0012), Vector2(r * 0.45, 0.0012), Vector2(r - 0.004, 0.0012), Vector2(r + 0.001, 0.005)], kalvo, 36)
	m.sorvi(c, al, [Vector2(r + 0.001, syv - 0.005), Vector2(r - 0.004, syv - 0.001), Vector2(0, syv - 0.001)], kalvo, 36)
	for y: float in [0.0, syv]:
		var s := 1.0 if y == 0.0 else -1.0
		m.sorvi(c + al * y, al * s, [Vector2(r - 0.001, -0.006), Vector2(r + 0.004, -0.0075), Vector2(r + 0.009, -0.005), Vector2(r + 0.009, 0.010), Vector2(r + 0.004, 0.012), Vector2(r, 0.011)], vanne, 36)
	for i in tangot:
		var a := TAU * i / tangot
		var u := Vector3(cos(a), 0, sin(a))
		var p := c + u * (r + 0.0135)
		m.tanko(p + Vector3(0, 0.010, 0), p + al * (syv + 0.008), 0.0026, kro, -1.0, 6)
		for s: float in [0.0, 1.0]:
			var y := c.y - syv * s
			m.tanko(Vector3(p.x, y + (0.012 if s == 0.0 else -0.010), p.z), Vector3(p.x, y + (0.004 if s == 0.0 else -0.003), p.z), 0.0052, kro, -1.0, 6)
		if syv > 0.10:
			var q := c + u * (r + 0.006) + al * syv * 0.5
			var h := minf(syv * 0.22, 0.032)
			m.loft([Muoto.soikio(q + al * h, u * 0.0085, u.cross(Vector3.UP) * 0.0085, 10, 4.0), Muoto.soikio(q - al * h, u * 0.0085, u.cross(Vector3.UP) * 0.0085, 10, 4.0)], kro)


## Lautanen: kupu, sorvausurat, huopa ja siipimutteri. Origo lautasen keskellä.
static func lautanen(r: float) -> Node3D:
	var n := Node3D.new()
	_osa(n, "lautanen%.2f" % r, func(m: Muoto) -> void:
		var pr := Varusteet.kiilto(Color(0.80, 0.60, 0.25), 0.8, 0.28)
		var pr2 := Varusteet.kiilto(Color(0.77, 0.575, 0.235), 0.8, 0.31)
		var pinta := func(t: float) -> Vector2:
			return Vector2(r * t, 0.016 * exp(-pow(t / 0.15, 4.0)) + 0.010 * (1.0 - t * t))
		var ala := []
		for i in 13:  # kapeita renkaita vuorotellen: sorvauksen jälki
			var t0 := 0.04 + 0.96 * i / 13.0
			var t1 := 0.04 + 0.96 * (i + 1) / 13.0
			m.sorvi(Vector3.ZERO, Vector3.UP, [pinta.call(t1), pinta.call((t0 + t1) / 2.0), pinta.call(t0)], pr if i % 2 == 0 else pr2, 40, 60.0)
			ala.append((pinta.call(t0) as Vector2) - Vector2(0, 0.0014))
		ala.append((pinta.call(1.0) as Vector2) - Vector2(0, 0.0014))
		ala.append(pinta.call(1.0))
		m.sorvi(Vector3.ZERO, Vector3.UP, ala, pr2, 40, 60.0)
		m.sorvi(Vector3(0, 0.024, 0), Vector3.UP, [Vector2(0.0, 0.0), Vector2(0.013, 0.0), Vector2(0.013, 0.009), Vector2(0, 0.009)], _muovi(Color(0.12, 0.11, 0.11), 0.95), 14)
		m.tanko(Vector3(0, -0.03, 0), Vector3(0, 0.052, 0), 0.0036, _hopea(), -1.0, 8)
		m.loft([Muoto.soikio(Vector3(-0.015, 0.042, 0), Vector3(0, 0.0045, 0), Vector3(0, 0, 0.0022), 8), Muoto.soikio(Vector3(0, 0.038, 0), Vector3(0, 0.0065, 0), Vector3(0, 0, 0.0055), 8), Muoto.soikio(Vector3(0.015, 0.042, 0), Vector3(0, 0.0045, 0), Vector3(0, 0, 0.0022), 8)], _hopea()))
	return n


## Kolmijalka: putki korkeuteen h, jalat hajallaan, kumitulpat ja kiristin.
static func jalusta(m: Muoto, at: Vector3, h: float, sade := 0.26, r := 0.0105) -> void:
	var kro := _hopea()
	m.tanko(at + Vector3(0, 0.05, 0), at + Vector3(0, h * 0.6, 0), r, kro, -1.0, 12)
	m.tanko(at + Vector3(0, h * 0.6, 0), at + Vector3(0, h, 0), r * 0.68, kro, -1.0, 10)
	m.sorvi(at + Vector3(0, h * 0.6 - 0.02, 0), Vector3.UP, [Vector2(r, 0), Vector2(r * 1.6, 0.002), Vector2(r * 1.6, 0.034), Vector2(r * 0.7, 0.038)], kro, 12)
	m.tanko(at + Vector3(r, h * 0.6, 0), at + Vector3(r + 0.026, h * 0.6, 0), 0.0045, kro, 0.0075, 8)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var u := Vector3(cos(a), 0, sin(a))
		var jalka := at + u * sade + Vector3(0, 0.012, 0)
		m.tanko(at + u * r * 1.2 + Vector3(0, minf(0.30, h * 0.5), 0), jalka, 0.0062, kro, -1.0, 8)
		m.tanko(at + u * r * 1.2 + Vector3(0, 0.075, 0), at.lerp(jalka, 0.55) + Vector3(0, minf(0.30, h * 0.5) * 0.45, 0), 0.0046, kro, -1.0, 6)
		m.sorvi(jalka + Vector3(0, -0.012, 0), Vector3.UP, [Vector2(0, 0), Vector2(0.0115, 0.0), Vector2(0.0125, 0.010), Vector2(0.0085, 0.030), Vector2(0, 0.031)], _muovi(Color(0.04, 0.04, 0.045), 0.8), 10)


## Humppabändin rumpusetti: yleisö -Z. Paikat annetaan (kick, virveli, tomi, lattiatomi, hi-hat), lautaset kutsuja lisää itse.
static func rumpusetti(p: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = "Rumpusetti"
	_osa(n, "rumpusetti", func(m: Muoto) -> void:
		var kuori := Varusteet.kiilto(Color(0.58, 0.030, 0.045), 0.35, 0.18)
		var kro := _hopea()
		var puu := _muovi(Color(0.35, 0.035, 0.04), 0.3)
		var musta := _muovi(Color(0.045, 0.045, 0.05), 0.55)
		var kick: Vector3 = p.kick
		m.tf = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), kick + Vector3(0, 0, -0.2))  # kansi yleisöön (-Z)
		rumpu(m, Vector3.ZERO, 0.28, 0.4, kuori, puu, 10)
		m.tf = Transform3D.IDENTITY
		for s: float in [-1.0, 1.0]:  # bassorummun kannukset
			m.tanko(kick + Vector3(s * 0.23, -0.14, -0.10), Vector3(kick.x + s * 0.37, 0.012, kick.z - 0.20), 0.0075, kro, -1.0, 8)
			m.sorvi(Vector3(kick.x + s * 0.37, 0.0, kick.z - 0.20), Vector3.UP, [Vector2(0, 0), Vector2(0.011, 0), Vector2(0.012, 0.012), Vector2(0.008, 0.024)], musta, 10)
		# Poljin ja nuija.
		var pz := kick.z + 0.255
		m.loft([Muoto.soikio(Vector3(kick.x, 0.018, pz + 0.02), Vector3(0.045, 0, 0), Vector3(0, 0.005, 0), 12, 5.0), Muoto.soikio(Vector3(kick.x, 0.018, pz + 0.30), Vector3(0.045, 0, 0), Vector3(0, 0.005, 0), 12, 5.0)], kro)
		m.loft([Muoto.soikio(Vector3(kick.x, 0.095, pz + 0.03), Vector3(0.038, 0, 0), Vector3(0, 0.004, 0), 12, 5.0), Muoto.soikio(Vector3(kick.x, 0.034, pz + 0.285), Vector3(0.044, 0, 0), Vector3(0, 0.004, 0), 12, 5.0)], kro)
		for s: float in [-1.0, 1.0]:
			m.tanko(Vector3(kick.x + s * 0.055, 0.015, pz), Vector3(kick.x + s * 0.055, 0.175, pz), 0.0075, kro, -1.0, 8)
		m.tanko(Vector3(kick.x - 0.065, 0.170, pz), Vector3(kick.x + 0.065, 0.170, pz), 0.0060, kro, -1.0, 8)
		m.tanko(Vector3(kick.x, 0.170, pz), Vector3(kick.x, 0.315, pz - 0.015), 0.0038, kro, -1.0, 6)
		m.sorvi(Vector3(kick.x, 0.318, pz + 0.010), Vector3.FORWARD, [Vector2(0, 0), Vector2(0.020, 0.002), Vector2(0.025, 0.012), Vector2(0.025, 0.036), Vector2(0.018, 0.045), Vector2(0, 0.046)], _muovi(Color(0.86, 0.83, 0.75), 0.95), 14)
		# Virveli korissaan, tomi bassorummun päällä, lattiatomi jaloillaan.
		var sn: Vector3 = p.virveli
		m.tf = Transform3D(Basis.from_euler(Vector3(deg_to_rad(8.0), 0, deg_to_rad(-6.0))), sn + Vector3(0, 0.07, 0))
		rumpu(m, Vector3.ZERO, 0.178, 0.14, Varusteet.kiilto(Color(0.82, 0.83, 0.85), 0.9, 0.22), null, 10)
		m.tf = Transform3D.IDENTITY
		jalusta(m, Vector3(sn.x, 0, sn.z), sn.y - 0.13, 0.22)
		for i in 3:
			var a := TAU * i / 3.0 + 0.3
			var u := Vector3(cos(a), 0, sin(a))
			m.putki([Vector3(sn.x, sn.y - 0.15, sn.z), sn + u * 0.13 + Vector3(0, -0.120, 0), sn + u * 0.200 + Vector3(0, -0.085, 0), sn + u * 0.202 + Vector3(0, -0.045, 0)], 0.0052, kro, 6, 3)
		var to: Vector3 = p.tomi
		m.tf = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(20.0)), to + Vector3(0, 0.08, 0))
		rumpu(m, Vector3.ZERO, 0.130, 0.16, kuori, null, 6)
		m.tf = Transform3D.IDENTITY
		m.putki([kick + Vector3(0.02, 0.27, 0.02), kick + Vector3(0.02, 0.40, 0.03), Vector3(lerpf(kick.x, to.x, 0.4), to.y - 0.05, to.z + 0.03), to + Vector3(-0.125, -0.02, 0.0)], 0.0095, kro, 10, 4)
		var la: Vector3 = p.lattiatomi
		rumpu(m, la + Vector3(0, 0.16, 0), 0.200, 0.32, kuori, null, 8)
		for i in 3:
			var a := TAU * (i + 0.5) / 8.0 * 2.667
			var u := Vector3(cos(a), 0, sin(a))
			m.putki([la + u * 0.224 + Vector3(0, 0.04, 0), la + u * 0.226 + Vector3(0, -0.20, 0), Vector3(la.x, 0.03, la.z) + u * 0.236, Vector3(la.x, 0.012, la.z) + u * 0.250], 0.0065, kro, 8, 3)
			m.sorvi(Vector3(la.x, 0.0, la.z) + u * 0.250, Vector3.UP, [Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.018), Vector2(0.007, 0.030)], musta, 10)
			m.loft([Muoto.soikio(la + u * 0.214 + Vector3(0, -0.055, 0), u * 0.014, u.cross(Vector3.UP) * 0.014, 10, 4.0), Muoto.soikio(la + u * 0.214 + Vector3(0, -0.005, 0), u * 0.014, u.cross(Vector3.UP) * 0.014, 10, 4.0)], kro)
		# Hi-hatin jalusta polkimineen, muiden lautasten jalustat.
		var hh: Vector3 = p.hihat
		jalusta(m, Vector3(hh.x, 0, hh.z), hh.y + 0.05, 0.24)
		m.loft([Muoto.soikio(Vector3(hh.x, 0.085, hh.z + 0.03), Vector3(0.036, 0, 0), Vector3(0, 0.004, 0), 12, 5.0), Muoto.soikio(Vector3(hh.x, 0.030, hh.z + 0.27), Vector3(0.042, 0, 0), Vector3(0, 0.004, 0), 12, 5.0)], kro)
		for q: Vector3 in p.lautaset:
			jalusta(m, Vector3(q.x, 0, q.z), q.y - 0.02, 0.27)
		# Jakkara.
		var ja: Vector3 = p.jakkara
		m.sorvi(Vector3(ja.x, ja.y - 0.085, ja.z), Vector3.UP, [Vector2(0, 0), Vector2(0.150, 0.0), Vector2(0.168, 0.012), Vector2(0.172, 0.040), Vector2(0.165, 0.066), Vector2(0.140, 0.080), Vector2(0, 0.085)], _muovi(Color(0.05, 0.05, 0.055), 0.5), 28)
		jalusta(m, Vector3(ja.x, 0, ja.z), ja.y - 0.08, 0.23, 0.013))
	return n
