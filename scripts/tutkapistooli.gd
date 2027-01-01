extends RefCounted
## Poliisin tutkapistooli: 80- ja 90-luvun "ihmetutka" (Kustom HR-12). Muoto ja mitat Tampereen Poliisimuseon kappaleen kuvasta
## (docs/tekijanoikeudet.md); kyljen nimi on muutettu. Auton kojelaudan magneettijalka puuttuu, koska tutkaa pidetään kädessä,
## ja virtajohto menee vyöllä olevaan akkukoteloon (akku on keksitty: oikea laite sai virran autosta).
## Kehys: origo kahvan keskellä, −Z tutkan suunta, +Y ylös. luo() tekee mallin, ote() antaa sen poliisin käsiin.

const B := preload("res://scripts/build.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Ote := preload("res://scripts/ote.gd")

const S := 0.000288  # kuvan pikseli metreinä (runko 33 cm)
const KAHVA_R := 0.0215
const KAHVA_AK := Vector3(0, 0.98, -0.195)  # kahva nojaa taaksepäin alaspäin mentäessä
const LEV := 0.047  # rungon puolileveys
const TORVI_R := 0.0478
const TORVI := Vector3(0, 0.1224, -0.16)  # antennin keskikohta, vasen käsi tukee sen alta
const JOHTO := Vector3(0, -0.074, 0.026)  # vedonpoiston pää
const MAALI := Color(0.4, 0.375, 0.335)
const SEG := [[0, 1, 0], [-1, 0.5, 1], [1, 0.5, 1], [0, 0, 0], [-1, -0.5, 1], [1, -0.5, 1], [0, -1, 0]]  # x, y, pysty
const NUMEROT := ["1110111", "0010010", "1011101", "1011011", "0111010", "1101011", "1101111", "1010010", "1111111", "1111011"]


## Kuvan piste sivukuvaksi (z, y).
static func _p(x: float, y: float) -> Vector2:
	return Vector2(x - 815.0, 700.0 - y) * S


static func _piiri(pts: Array, r: float) -> PackedVector2Array:
	return Muoto.pyorista(pts.map(func(q: Array) -> Vector2: return _p(q[0], q[1])), r)


## Yläkansi poikkileikkauksista: suorat kyljet, pyöristetyt yläsärmät, takapää viisto. z0, z1y ja z1a kuvan pikseleinä
## (etureuna, takareuna ylhäällä ja alhaalla), irti = pinnan yli (saumat).
static func _kansi(m: Muoto, z0: float, z1y: float, z1a: float, irti: float, mat: Material) -> void:
	var yla := _p(0, 72).y + irti
	var ala := _p(0, 243).y
	var w := LEV + 0.001 + irti
	var renkaat := []
	for v: Array in [[z0, z0, 0.0015], [z0 + 5.0, z0 + 5.0, 0.0], [z1y - 5.0, z1a - 5.0, 0.0], [z1y, z1a, 0.0015]] if irti == 0.0 else [[z0, z0, 0.0], [z1y, z1a, 0.0]]:
		var q := PackedVector3Array()
		var d: float = v[2]
		for p in Muoto.pyorista([[Vector2(-w + d, ala + d), 0.0005], [Vector2(w - d, ala + d), 0.0005], [Vector2(w - d, yla - d), 0.009], [Vector2(-w + d, yla - d), 0.009]]):
			q.append(Vector3(p.x, p.y, (lerpf(v[1], v[0], (p.y - ala) / (yla - ala)) - 815.0) * S))
		renkaat.append(q)
	m.loft(renkaat, mat)


static func luo(vanhempi: Node3D) -> Node3D:
	var n := Node3D.new()
	n.name = "tutka"
	vanhempi.add_child(n)
	var m := Muoto.new()
	var maali: StandardMaterial3D = B.mat(MAALI).duplicate()
	maali.roughness = 0.55
	var tumma := B.mat(MAALI.darkened(0.3))
	var musta := B.mat(Color(0.04, 0.04, 0.045))
	var kromi: StandardMaterial3D = B.mat(Color(0.75, 0.75, 0.77)).duplicate()
	kromi.metallic = 0.8
	kromi.roughness = 0.3
	# Yläkansi, alarunko ja niiden väliin tumma sauma; edessä torvi, joka sulautuu runkoon viistolla.
	_kansi(m, 60.0, 1164.0, 1208.0, 0.0, maali)
	m.levy(_piiri([[225, 249], [240, 300], [345, 415], [430, 441], [520, 512], [1030, 512], [1170, 402], [1206, 249]], 0.0042), LEV, 0.004, maali)
	m.levy(_piiri([[64, 238], [1200, 238], [1202, 256], [64, 256]], 0.0), LEV - 0.003, 0.0005, musta)
	var e := _p(60, 0).x
	m.sorvi(Vector3(0, TORVI.y, _p(400, 0).x), Vector3.FORWARD, [Vector2(0, 0), Vector2(TORVI_R * 0.9, 0), Vector2(TORVI_R, 0.05), Vector2(TORVI_R, 0.092),
		Vector2(TORVI_R - 0.004, _p(400, 0).x - e), Vector2(0, _p(400, 0).x - e)], maali, 32)
	# Antennin suojalevy edessä.
	m.sorvi(Vector3(0, TORVI.y, e - 0.0002), Vector3.FORWARD, [Vector2(0.0425, -0.003), Vector2(0.0425, 0.0012), Vector2(0.0395, 0.0022), Vector2(0, 0.003)], tumma, 32)
	for x: float in [132.0, 1127.0]:  # päätykappaleiden saumat
		_kansi(m, x - 2.0, x + 2.0, x + 2.0, 0.0004, musta)
	# Kahva: kapenee alas, kyljissä ruudutettu kumilevy ja ruuvit.
	m.levy(_piiri([[688, 500], [872, 500], [872, 560], [905, 770], [938, 918], [765, 915], [780, 846], [735, 700]], 0.0062), 0.017, 0.006, maali)
	var levy := _piiri([[706, 528], [818, 528], [912, 905], [803, 905]], 0.002)
	m.levy(levy, 0.0185, 0.0012, tumma)
	for k in 24:
		for sg: float in [-1.0, 1.0]:
			var c := _p(810, 717).x + (k - 11.5) * 0.0098
			var viiva := PackedVector2Array([Vector2(c - sg * 0.07, -0.075), Vector2(c + sg * 0.07, 0.065)])
			for pala: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(viiva, levy):
				if pala.size() > 1 and pala[0].distance_to(pala[-1]) > 0.004:
					for sx: float in [-1.0, 1.0]:
						m.tanko(Vector3(sx * 0.0184, pala[0].y, pala[0].x), Vector3(sx * 0.0184, pala[-1].y, pala[-1].x), 0.0007, maali, -1.0, 4)
	# Liipaisin kahvan etureunassa.
	m.levy(_piiri([[668, 528], [700, 528], [706, 610], [682, 618], [674, 580]], 0.002), 0.005, 0.002, musta)
	# Ruuvit, kumitulppa ja tyyppikilvet kyljissä, kytkin takana.
	for sx: float in [-1.0, 1.0]:
		for q: Array in [[155, 222, LEV + 0.001], [1103, 213, LEV + 0.001], [1138, 275, LEV], [1040, 466, LEV], [770, 556, 0.0185], [853, 863, 0.0185]]:
			var a := _p(q[0], q[1])
			m.sorvi(Vector3(sx * (float(q[2]) - 0.001), a.y, a.x), Vector3(sx, 0, 0), [Vector2(0.0043, 0), Vector2(0.0042, 0.0016), Vector2(0.0028, 0.0024), Vector2(0, 0.0025)], kromi, 12)
			m.levy(_piiri([[q[0] - 9, q[1] - 2], [q[0] + 9, q[1] - 2], [q[0] + 9, q[1] + 2], [q[0] - 9, q[1] + 2]], 0.0), 0.0004, 0.0001, musta, sx * (float(q[2]) + 0.0014))
		var t := _p(745, 288)
		m.sorvi(Vector3(sx * (LEV - 0.001), t.y, t.x), Vector3(sx, 0, 0), [Vector2(0.0098, 0), Vector2(0.0096, 0.0018), Vector2(0.003, 0.0022), Vector2(0, 0.0012)], tumma, 20)
		m.levy(_piiri([[834, 267], [1078, 267], [1078, 304], [834, 304]], 0.001), 0.0006, 0.0002, B.mat(Color(0.86, 0.86, 0.84)), sx * LEV)
		m.levy(_piiri([[752, 446], [1000, 446], [1000, 498], [752, 498]], 0.002), 0.0006, 0.0002, musta, sx * LEV)
		for r: Array in [[846, 280, 60], [846, 291, 200]]:
			m.levy(_piiri([[r[0], r[1] - 3], [r[0] + r[2], r[1] - 3], [r[0] + r[2], r[1] + 3], [r[0], r[1] + 3]], 0.0), 0.0004, 0.0001, musta, sx * (LEV + 0.0005))
		for k in 3:
			m.levy(_piiri([[775, 457 + k * 14], [975 - k * 45, 457 + k * 14], [975 - k * 45, 462 + k * 14], [775, 462 + k * 14]], 0.0), 0.0004, 0.0001,
				B.mat(Color(0.8, 0.8, 0.78)), sx * (LEV + 0.0005))
	m.tanko(Vector3(0.02, _p(0, 350).y, _p(1180, 0).x), Vector3(0.02, _p(0, 350).y, _p(1212, 0).x), 0.0032, kromi)
	m.tanko(Vector3(-0.018, _p(0, 350).y, _p(1180, 0).x), Vector3(-0.018, _p(0, 350).y, _p(1198, 0).x), 0.006, musta, -1.0, 14)
	# Vedonpoisto kahvan alla renkaineen.
	var ak := _p(895, 1000) - _p(885, 910)
	var suunta := Vector3(0, ak.y, ak.x).normalized()
	var ylh := Vector3(0, _p(0, 910).y, _p(885, 0).x)
	m.sorvi(ylh, suunta, [Vector2(0.0075, 0), Vector2(0.0075, 0.004), Vector2(0.0055, 0.0045), Vector2(0.0055, 0.0068), Vector2(0.0068, 0.0072), Vector2(0.0068, 0.0095),
		Vector2(0.005, 0.01), Vector2(0.005, 0.0122), Vector2(0.0062, 0.0126), Vector2(0.0062, 0.015), Vector2(0.0036, 0.0155), Vector2(0, 0.0155)], musta, 14)
	m.solmu(n, "Runko")
	# Näyttö takapäässä: musta ikkuna ja kolme punaista numeroa (nayta).
	var nay := Node3D.new()
	nay.name = "Naytto"
	n.add_child(nay)
	var yl := _p(1166, 90)
	var al := _p(1206, 232)
	var ylos := Vector3(0, yl.y - al.y, yl.x - al.x).normalized()
	nay.transform = Transform3D(Basis(Vector3.RIGHT, ylos, Vector3.RIGHT.cross(ylos)), Vector3(0, (yl.y + al.y) / 2.0 + 0.001, (yl.x + al.x) / 2.0 + 0.0008))
	B.mesh(nay, B.boxm(Vector3(0.066, 0.027, 0.002)), Vector3.ZERO, Color(0.02, 0.015, 0.015))
	var puna := B.unshaded(Color(1.0, 0.13, 0.08))
	for d in 3:
		for k in 7:
			var s: Array = SEG[k]
			var o := B.mesh(nay, B.boxm(Vector3(0.0014, 0.0068, 0.0006) if s[2] == 1 else Vector3(0.0066, 0.0014, 0.0006)),
				Vector3((d - 1) * 0.018 + float(s[0]) * 0.0042, float(s[1]) * 0.0082, 0.0012), Color.WHITE)
			o.material_override = puna
			o.name = "S%d%d" % [d, k]
	for sx: float in [-1.0, 1.0]:
		var c := _p(516, 177)
		var l := B.label(n, "HIRVI-TUTKA 12", Vector3(sx * (LEV + 0.0016), c.y, c.x), 64, Color(0.92, 0.92, 0.9))
		l.pixel_size = 0.00034
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.outline_size = 14
		l.outline_modulate = Color(0.92, 0.92, 0.9)
		l.rotation.y = sx * PI / 2.0
		l.shaded = true
	nayta(n, -1)
	return n


## Lukema näyttöön (km/h); negatiivinen = pelkät viivat (mittaa).
static func nayta(n: Node3D, kmh: int) -> void:
	var t := ("%3d" % clampi(kmh, 0, 999)) if kmh >= 0 else "---"
	for d in 3:
		for k in 7:
			var paalla: bool = k == 3 if t[d] == "-" else (t[d] != " " and NUMEROT[int(t[d])][k] == "1")
			(n.get_node("Naytto/S%d%d" % [d, k]) as Node3D).visible = paalla


## Tutka poliisin käsiin. tahtaa = molemmin käsin silmien alla tielle päin; muuten oikeassa kädessä kupeella, vasen vapaa.
## Kutsu, kun hahmo on puussa; uusi kutsu vaihtaa asennon. poly = poliisi (character.gd).
static func ota(ch: Node3D, n: Node3D, tahtaa: bool) -> void:
	if n.get_parent() != ch:
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		ch.add_child(n)
	var sh: Vector3 = ch.bone_position("upperarm_r")
	var sl: Vector3 = ch.bone_position("upperarm_l")
	if tahtaa:
		n.transform = Transform3D(Basis.IDENTITY, Vector3(sh.x * 0.42, sh.y - 0.1, sh.z - 0.4))
	else:
		n.transform = Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(sh.x + 0.1, sh.y - 0.44, sh.z - 0.22))
	var b := n.transform.basis
	Ote.tartu(ch, "_r", KAHVA_R, n.position, b * KAHVA_AK, b * Vector3(-0.8, 0, -0.6), b * Vector3(-0.2, 0, -1), sh + Vector3(0.22, -0.4, 0.05))
	if tahtaa:
		Ote.tartu(ch, "_l", TORVI_R + 0.001, n.transform * TORVI, b * Vector3.FORWARD, b * Vector3(0.62, 0.78, 0), b * Vector3(0.78, -0.62, -0.5), sl + Vector3(-0.12, -0.45, -0.1), {"oblique": 0.5})
	elif ch._ik.has("arm_l"):
		ch._ik.erase("arm_l")
		ch.clear_grip("_l")
	_johto(ch, n)


## Akkukotelo vyölle ja johto siitä kahvaan.
static func _johto(ch: Node3D, n: Node3D) -> void:
	var vanha := ch.get_node_or_null("TutkanJohto")
	if vanha != null:
		vanha.name = "TutkanJohtoPois"
		vanha.queue_free()
	var m := Muoto.new()
	var musta := B.mat(Color(0.05, 0.05, 0.055))
	var pel: Vector3 = ch.bone_position("pelvis")
	var a := n.transform * JOHTO
	var v := pel + Vector3(0.19, 0.075, 0.05)
	var ulos := (n.transform.basis * Vector3(0, -1, 0.1)).normalized()
	m.putki([a, a + ulos * 0.05, a.lerp(v, 0.5) + Vector3(0.05, -0.13, 0.02), v + Vector3(0.02, 0.09, 0.0), v + Vector3(0.0, 0.05, 0)], 0.0034, musta, 8, 6)
	m.tf = Transform3D(Basis(Vector3.UP, PI / 2.0), v)
	m.levy(Muoto.pyorista([Vector2(-0.02, -0.05), Vector2(0.02, -0.05), Vector2(0.02, 0.05), Vector2(-0.02, 0.05)], 0.006), 0.036, 0.005, musta)
	m.solmu(ch, "TutkanJohto")


## Pois käsistä ja näkyvistä.
static func pois(ch: Node3D, n: Node3D) -> void:
	n.visible = false
	var j := ch.get_node_or_null("TutkanJohto")
	if j != null:
		j.queue_free()
	for lr: String in ["_l", "_r"]:
		if ch._ik.has("arm" + lr):
			ch._ik.erase("arm" + lr)
			ch.clear_grip(lr)
