extends RefCounted
## Vaalan ammattikoulun auto-osaston piha (#104, rikos/amikset.gd): Teollisuustien länsipuolen pihapiiri heti Vaalantien
## eteläpuolella (peruskartassa 1980 "Ammattikoulu"; talot samoilla paikoilla 1996 kartalla). Talot A, B ja C tulevat
## kartan aineistosta (tie.json: MTK-pohjat, laser 2011 -korkeudet); tässä lisätään Teollisuustien pätkä Vaalantieltä
## pihan ohi (OSM way 125555562), sorakenttä talon B ja kadun väliin (ortokuva 2010), pajan nosto-ovi ja kyltti B:n
## itäseinään sekä pihan tavarat. Seinien väri, ovet ja kyltit eivät ole aineistosta (kuvia ei löytynyt): ne ovat keksittyjä.
## Lähteet tools/kartta/LUEMINUT.md, lisenssit docs/tekijanoikeudet.md.
## Pihan kehys (juuri): origo nosto-oven keskellä maassa, +Z = ovesta ulos pihalle (kohti Teollisuustietä), +X = seinän
## suuntaan oikealle ovesta ulos katsottaessa.

const B := preload("res://scripts/build.gd")
const Kyltit := preload("res://scripts/kyltit.gd")

const TALO_B := -101058  # tie.json: pieni talo pihan keskellä (paja)
const PIHA := Vector2(8763.0, -6229.0)  # pihan keskus kartan kehyksessä: ydinreitin piste (talot säilyvät, pelaaja pääsee)
const KATU := Vector2(0.913, -0.407)  # B:n itäseinän ulkonormaali = suunta Teollisuustielle
## Teollisuustie Vaalantien risteyksestä pihan ohi Yrittäjäntien haaraan (OSM way 125555562, kartan kehys).
const TEOLLISUUSTIE := [Vector2(8752, -6311), Vector2(8756, -6300), Vector2(8793, -6215), Vector2(8798, -6205),
	Vector2(8807, -6183), Vector2(8812, -6171)]
const PIHA_X := 13.0  # sorakentän puolileveys seinän suunnassa
const PIHA_Z := 32.6  # ja syvyys seinästä kadun reunaan
const AUTO_AT := Vector3(0, 0, 7.6)  # Horizonin paikka pihan kehyksessä
const AUTO_YAW := PI / 2.0  # auton keula (-Z) pihan -X:ään: vasen kylki kadulle, oikea kylki pajan oveen päin

## Amisten paikat pihan kehyksessä: [paikka, katseen suunta]. Auto on x -2…2, z 6,8…8,4; moottori keulassa x -1,4.
const PAIKAT := {
	"masa": [Vector3(-1.35, 0, 6.05), Vector3(0, 0, 1)],  # konepellin ääressä pajan puolella
	"pertza": [Vector3(-3.2, 0, 7.9), Vector3(1, 0, -0.1)],  # keulan edessä
	"make": [Vector3(1.9, 0, 9.9), Vector3(-0.3, 0, -1)],  # takakulmalla kadun puolella
	"jipe": [Vector3(3.3, 0, 1.75), Vector3(-0.4, 0, 1)],  # työpöydän luona
}
## Katsojapaikat maalauksen ajaksi: auton perän takana, pois kameran ja maalarin tieltä.
const KATSOJAT := [Vector3(7.4, 0, 5.6), Vector3(8.3, 0, 7.0), Vector3(7.7, 0, 8.5), Vector3(8.6, 0, 9.9)]


## Teollisuustie kartan sivuteihin (ennen rakennusta, vaala.gd _init): 2 m näytevälein kuten muut tiet.
static func lisaa_tie(data: Dictionary) -> void:
	var pts: Array = []
	for i in TEOLLISUUSTIE.size() - 1:
		var a: Vector2 = TEOLLISUUSTIE[i]
		var b: Vector2 = TEOLLISUUSTIE[i + 1]
		var n := maxi(1, int(round(a.distance_to(b) / 2.0)))
		for k in n:
			var q := a.lerp(b, float(k) / n)
			pts.append([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
	var e: Vector2 = TEOLLISUUSTIE[-1]
	pts.append([e.x, e.y])
	data.side_roads.append({"kind": "road", "hw": "residential", "name": "Teollisuustie", "surface": "asphalt", "street": 1, "pts": pts})


## Oven keskipiste ja ulkonormaali kartan kehyksessä talon B pohjasta: se seinä, joka katsoo eniten kadulle päin.
static func ovi(data: Dictionary) -> Array:
	for bd in data.buildings:
		if int(bd.id) != TALO_B:
			continue
		var c := Vector2.ZERO
		for q in bd.pts:
			c += Vector2(q[0], q[1])
		c /= bd.pts.size()
		var best := -INF
		var out: Array = []
		for i in bd.pts.size():
			var a := Vector2(bd.pts[i][0], bd.pts[i][1])
			var b := Vector2(bd.pts[(i + 1) % bd.pts.size()][0], bd.pts[(i + 1) % bd.pts.size()][1])
			var n := (b - a).orthogonal().normalized()
			if n.dot((a + b) / 2.0 - c) < 0.0:
				n = -n
			if n.dot(KATU) > best and a.distance_to(b) > 6.0:
				best = n.dot(KATU)
				out = [(a + b) / 2.0, n, a.distance_to(b)]
		return out
	return [Vector2(8750.84, -6223.76), KATU, 17.3]


## Sorakentän monikulmio kartan kehyksessä (vaala.gd: data.parkings ja _sora_parkit).
static func piha_poly(data: Dictionary) -> Array:
	var o := ovi(data)
	var c: Vector2 = o[0]
	var n: Vector2 = o[1]
	var ax := Vector2(n.y, -n.x)  # pihan +X kartassa (Basis(UP, yaw) * RIGHT, yaw = atan2(n.x, n.y))
	var out: Array = []
	for q: Vector2 in [Vector2(-PIHA_X, 0.25), Vector2(PIHA_X, 0.25), Vector2(PIHA_X, PIHA_Z), Vector2(-PIHA_X, PIHA_Z)]:
		var w := c + ax * q.x + n * q.y
		out.append([snappedf(w.x, 0.01), snappedf(w.y, 0.01)])
	return out


## Rakentaa pihan v:n (vaala.gd) lapseksi. Palauttaa {root, gy} (gy(x, z) = maan korkeus pihan kehyksessä, soran pinta).
static func build(v: Node3D) -> Dictionary:
	var o := ovi(v.data)
	var c: Vector2 = o[0]
	var n: Vector2 = o[1]
	var root := Node3D.new()
	root.name = "Amis"
	v.add_child(root)
	var y0: float = v.h(c.x, c.y)
	root.transform = Transform3D(Basis(Vector3.UP, atan2(n.x, n.y)), Vector3(c.x, y0, c.y))
	var gy := func(x: float, z: float) -> float:
		var q := root.transform * Vector3(x, 0, z)
		return float(v.h(q.x, q.z)) + v.LIFT_GRAVEL - y0
	var poly := PackedVector2Array()
	for q in piha_poly(v.data):
		poly.append(Vector2(q[0], q[1]))
	v.clear_trees_poly(poly)
	# Nosto-ovi B:n itäseinässä: vaalea lamelliovi, jossa ikkunarivi, tumma karmi ja betoninen kynnysluiska.
	var ovi_w := 3.4
	var ovi_h := 2.9
	var karmi := Color(0.2, 0.22, 0.25)
	B.mesh(root, B.boxm(Vector3(ovi_w + 0.3, ovi_h + 0.15, 0.1)), Vector3(0, ovi_h / 2.0 + 0.05, 0.03), karmi)
	B.mesh(root, B.boxm(Vector3(ovi_w, ovi_h, 0.1)), Vector3(0, ovi_h / 2.0, 0.06), Color(0.82, 0.83, 0.8))
	for k in 7:
		B.mesh(root, B.boxm(Vector3(ovi_w, 0.025, 0.02)), Vector3(0, 0.36 + k * 0.4, 0.12), Color(0.6, 0.61, 0.6))
	for k in 4:
		B.mesh(root, B.boxm(Vector3(0.6, 0.28, 0.02)), Vector3(-1.2 + k * 0.8, 1.76, 0.125), Color(0.2, 0.27, 0.33))
	B.mesh(root, B.boxm(Vector3(ovi_w + 0.6, 0.12, 1.2)), Vector3(0, float(gy.call(0.0, 0.6)) + 0.02, 0.6), Color(0.62, 0.62, 0.6))
	# Käyntiovi nosto-oven vieressä ja lamppu oven yllä.
	B.mesh(root, B.boxm(Vector3(1.0, 2.1, 0.08)), Vector3(-3.3, 1.05, 0.05), Color(0.25, 0.33, 0.42))
	B.mesh(root, B.boxm(Vector3(0.06, 0.12, 0.05)), Vector3(-2.95, 1.05, 0.1), Color(0.75, 0.75, 0.72))
	B.mesh(root, B.boxm(Vector3(0.5, 0.12, 0.25)), Vector3(0, ovi_h + 0.32, 0.16), Color(0.85, 0.85, 0.8))
	var kyltti := B.sign_plate(root, "VAALAN AMMATTIKOULU\nAUTO-OSASTO", Color(0.1, 0.25, 0.5), Color.WHITE, 0.3, 44, Color.WHITE, "virallinen", {"laji": Kyltit.EMALI, "otsikko": true})
	Kyltit.skaalaa(kyltti, 2.6 / float(kyltti.get_meta("width")))  # nosto-oven karmin (1,85 m) ja seinän pään (4,7 m) väliin
	kyltti.position = Vector3(3.25, 2.5, -0.06)  # seinä on tässä 8 cm nosto-oven tason takana
	# Pihan tavarat: rengaspino, öljytynnyrit, työpöytä ruuvipenkkeineen, työkalupakki, kompressori ja pukit.
	var kumi := Color(0.06, 0.06, 0.06)
	for k in 4:
		var r := TorusMesh.new()
		r.inner_radius = 0.17
		r.outer_radius = 0.31
		r.rings = 20
		r.ring_segments = 10
		var px := -5.6 + (0.03 if k % 2 == 0 else -0.03)
		B.mesh(root, r, Vector3(px, float(gy.call(-5.6, 1.4)) + 0.1 + k * 0.2, 1.4), kumi)
	var nojaava := TorusMesh.new()
	nojaava.inner_radius = 0.17
	nojaava.outer_radius = 0.31
	B.mesh(root, nojaava, Vector3(-6.5, float(gy.call(-6.5, 0.5)) + 0.3, 0.42), kumi, Vector3(deg_to_rad(72.0), 0, 0))
	for t: Array in [[5.3, 0.9, Color(0.1, 0.25, 0.55)], [6.05, 1.15, Color(0.6, 0.12, 0.08)]]:
		var ty: float = float(gy.call(t[0], t[1]))
		B.mesh(root, B.cyl(0.29, 0.29, 0.88, 18), Vector3(t[0], ty + 0.44, t[1]), t[2])
		for k in 3:
			B.mesh(root, B.cyl(0.3, 0.3, 0.03, 18), Vector3(t[0], ty + 0.02 + k * 0.42, t[1]), (t[2] as Color).darkened(0.25))
	var py: float = float(gy.call(3.3, 0.65))
	var puu := Color(0.55, 0.4, 0.24)
	B.mesh(root, B.boxm(Vector3(1.8, 0.06, 0.7)), Vector3(3.3, py + 0.9, 0.65), puu)
	for sx in [-0.82, 0.82]:
		for sz in [-0.28, 0.28]:
			B.mesh(root, B.boxm(Vector3(0.07, 0.87, 0.07)), Vector3(3.3 + sx, py + 0.435, 0.65 + sz), puu.darkened(0.2))
	B.mesh(root, B.boxm(Vector3(1.7, 0.04, 0.6)), Vector3(3.3, py + 0.3, 0.65), puu.darkened(0.15))
	B.mesh(root, B.boxm(Vector3(0.14, 0.12, 0.2)), Vector3(4.0, py + 0.99, 0.75), Color(0.2, 0.3, 0.5))  # ruuvipenkki
	B.mesh(root, B.boxm(Vector3(0.16, 0.05, 0.3)), Vector3(4.0, py + 1.07, 0.8), Color(0.45, 0.46, 0.48))
	B.mesh(root, B.boxm(Vector3(0.5, 0.2, 0.22)), Vector3(2.9, py + 1.03, 0.6), Color(0.7, 0.1, 0.08))  # työkalupakki
	B.mesh(root, B.boxm(Vector3(0.3, 0.025, 0.04)), Vector3(2.9, py + 1.145, 0.6), Color(0.15, 0.15, 0.16))
	var ky: float = float(gy.call(-2.2, 0.9))
	B.mesh(root, B.cyl(0.2, 0.2, 0.8, 14), Vector3(-2.2, ky + 0.36, 0.9), Color(0.75, 0.45, 0.1), Vector3(0, 0, PI / 2.0))  # kompressorin säiliö
	B.mesh(root, B.boxm(Vector3(0.3, 0.26, 0.3)), Vector3(-2.2, ky + 0.69, 0.9), Color(0.25, 0.26, 0.28))
	for sx in [-0.3, 0.3]:
		B.mesh(root, B.cyl(0.07, 0.07, 0.05, 10), Vector3(-2.2 + sx, ky + 0.08, 1.08), kumi, Vector3(PI / 2.0, 0, 0))
	# Teline maalipurkeille työpöydän vieressä (maalausminipelin värit).
	B.mesh(root, B.boxm(Vector3(0.9, 0.04, 0.3)), Vector3(1.7, py + 0.5, 0.5), puu)
	for sx in [-0.4, 0.4]:
		B.mesh(root, B.boxm(Vector3(0.05, 0.5, 0.28)), Vector3(1.7 + sx, py + 0.25, 0.5), puu.darkened(0.2))
	var purkit := [Color(0.85, 0.08, 0.06), Color(0.98, 0.8, 0.05), Color(0.05, 0.3, 0.8), Color(0.1, 0.6, 0.2), Color(0.95, 0.95, 0.93)]
	for k in purkit.size():
		B.mesh(root, B.cyl(0.035, 0.035, 0.2, 10), Vector3(1.36 + k * 0.17, py + 0.62, 0.5), purkit[k])
		B.mesh(root, B.cyl(0.015, 0.015, 0.03, 8), Vector3(1.36 + k * 0.17, py + 0.735, 0.5), Color(0.9, 0.9, 0.88))
	# Törmäykset pihan tavaroille (V-154): pelaaja ei kävele pöydän, tynnyrien, rengaspinon eikä kompressorin läpi.
	var este := StaticBody3D.new()
	este.name = "Tavarat"
	root.add_child(este)
	for e: Array in [[Vector3(2.9, 1.1, 0.75), Vector3(2.85, py + 0.55, 0.62)], [Vector3(0.62, 0.9, 0.62), Vector3(5.3, py + 0.45, 0.9)],
			[Vector3(0.62, 0.9, 0.62), Vector3(6.05, py + 0.45, 1.15)], [Vector3(0.64, 0.9, 0.64), Vector3(-5.6, py + 0.45, 1.4)],
			[Vector3(0.9, 0.85, 0.45), Vector3(-2.2, ky + 0.42, 0.95)]]:
		este.add_child(B.box_shape(e[0], e[1]))
	return {"root": root, "gy": gy}
