extends RefCounted
## Kaisuan isännän lennokkitykki (lennokki_game.gd, kaisua_lennokit.gd): isävainaan ladon alta löytynyt kaksiputkinen tykki
## maatilan romuista kyhätyllä alustalla. Osat: ratapölkyt ja lautakansi, kuorma-auton vanne kääntöpöytänä, traktorin
## peltiistuin, kaksi tummaa putkea suppiloineen, maitotonkka palautinsäiliönä, lypsykoneen sininen kompressori ja letku,
## mopon tanko kahvoina ja polkupyörän vanne tähtäimenä. Vieressä laatikollinen ammuksia. Kokonaan keksitty.
##
## -Z = suu. Palauttaa solmut: "root" (paikallaan), "kierto" (Y), "korotus" (X, kohta NIVEL), "suu" (putkien pää),
## "istuin" (Seat.spot), "mittari" (paineen neula).

const V := preload("res://scripts/vehicles.gd")
const B := preload("res://scripts/build.gd")
const K := preload("res://scripts/kaisua_koneet.gd")
const Kyltit := preload("res://scripts/kyltit.gd")
const Seat := preload("res://scripts/seat.gd")

const KANSI := 0.23  # lautakannen yläpinta
const KIERTO_Y := 0.36
const NIVEL := Vector3(0, 1.12, -0.85)  # kierron kehyksessä
const PUTKI := 1.95  # putken pituus nivelestä suulle
const ISTUIN := Vector3(0, 0.5, 0.62)
const KAHVA := Vector3(0.27, 0.93, 0.06)  # kahvan keskikohta (oikea), akseli X
const KAHVA_R := 0.016


static func luo(isa: Node3D) -> Dictionary:
	var root := Node3D.new()
	root.name = "Lennokkitykki"
	isa.add_child(root)
	var polkky := K._m(Color(0.23, 0.17, 0.12), 0.95)
	var lauta := K._m(Color(0.6, 0.47, 0.31), 0.85)
	var lauta2 := K._m(Color(0.53, 0.41, 0.27), 0.88)
	var ruoste := K._m(Color(0.42, 0.24, 0.14), 0.85, 0.3)
	var vihrea := K._m(Color(0.16, 0.36, 0.2), 0.5, 0.2)
	var sinkki := K._m(Color(0.62, 0.66, 0.68), 0.38, 0.65)
	var alu := K._m(Color(0.76, 0.77, 0.78), 0.3, 0.75)
	var musta := K._m(Color(0.07, 0.07, 0.075), 0.65)
	var sininen := K._m(Color(0.12, 0.3, 0.6), 0.45, 0.2)
	var puna := K._m(Color(0.72, 0.1, 0.06), 0.45, 0.2)
	var oranssi := K._m(Color(0.95, 0.45, 0.08), 0.6)
	# Alusta.
	for z: float in [-0.75, 0.75]:
		K._p(root, B.boxm(Vector3(2.3, 0.19, 0.25)), Vector3(0, 0.095, z), polkky)
	for i in 9:
		K._p(root, B.boxm(Vector3(0.215, 0.036, 2.05)), Vector3(-0.92 + i * 0.23, 0.208, 0), lauta if i % 2 == 0 else lauta2)
	K._p(root, B.cyl(0.44, 0.47, 0.06, 28), Vector3(0, KANSI + 0.03, 0), ruoste)
	K._p(root, B.cyl(0.3, 0.3, 0.07, 24), Vector3(0, KANSI + 0.09, 0), ruoste)
	for k in 8:
		var a := TAU * k / 8.0
		K._p(root, B.cyl(0.022, 0.022, 0.03, 6), Vector3(cos(a) * 0.37, KANSI + 0.07, sin(a) * 0.37), sinkki)
	# Kompressori lavan vasemmassa takakulmassa: säiliö, sähkömoottori, hihnapyörät ja hihna.
	var ko := Vector3(-1.62, 0, 0.55)
	K._p(root, B.cyl(0.2, 0.2, 0.78, 18), ko + Vector3(0, 0.36, 0), sininen, Vector3(PI / 2.0, 0, 0))
	for sz: float in [-1.0, 1.0]:
		K._p(root, B.sphere(0.2, 14), ko + Vector3(0, 0.36, sz * 0.39), sininen).scale = Vector3(1, 1, 0.45)
		for sx: float in [-1.0, 1.0]:
			K._beam(root, ko + Vector3(sx * 0.17, 0.0, sz * 0.26), ko + Vector3(sx * 0.13, 0.24, sz * 0.26), 0.04, 0.04, musta)
	K._p(root, B.boxm(Vector3(0.24, 0.03, 0.66)), ko + Vector3(0, 0.57, 0), musta)
	K._p(root, B.cyl(0.1, 0.1, 0.26, 16), ko + Vector3(0.0, 0.69, 0.18), vihrea, Vector3(0, 0, PI / 2.0))
	K._p(root, B.boxm(Vector3(0.14, 0.2, 0.16)), ko + Vector3(0, 0.68, -0.2), alu)
	for k in 4:
		K._p(root, B.boxm(Vector3(0.18, 0.012, 0.2)), ko + Vector3(0, 0.7 + k * 0.03, -0.2), alu)
	for q: Array in [[0.18, 0.06], [-0.2, 0.13]]:
		K._p(root, B.cyl(q[1], q[1], 0.03, 18), ko + Vector3(0.16, 0.69, q[0]), musta, Vector3(0, 0, PI / 2.0))
	K._beam(root, ko + Vector3(0.16, 0.75, 0.18), ko + Vector3(0.16, 0.82, -0.2), 0.02, 0.008, musta)
	K._beam(root, ko + Vector3(0.16, 0.63, 0.18), ko + Vector3(0.16, 0.56, -0.2), 0.02, 0.008, musta)
	# Letku maata pitkin kannelle ja kääntöpöydän alle.
	var letku: Array = [ko + Vector3(0.1, 0.5, -0.4), ko + Vector3(0.22, 0.2, -0.62), ko + Vector3(0.4, 0.1, -0.7), Vector3(-1.02, KANSI + 0.03, -0.3),
		Vector3(-0.7, KANSI + 0.025, -0.38), Vector3(-0.42, KANSI + 0.025, -0.2)]
	for i in letku.size() - 1:
		K._tube(root, letku[i], letku[i + 1], 0.021, oranssi, 8)
		K._p(root, B.sphere(0.021, 8), letku[i + 1], oranssi)
	# Ammuslaatikko oikealla.
	var la := Vector3(1.62, 0, 0.1)
	K._p(root, B.boxm(Vector3(0.6, 0.03, 0.85)), la + Vector3(0, 0.05, 0), lauta2)
	for y: float in [0.12, 0.25, 0.38]:
		for s: float in [-1.0, 1.0]:
			K._p(root, B.boxm(Vector3(0.6, 0.1, 0.022)), la + Vector3(0, y, s * 0.42), lauta)
			K._p(root, B.boxm(Vector3(0.022, 0.1, 0.82)), la + Vector3(s * 0.29, y, 0), lauta)
	# Ammukset kärki ylös: messinkihylsy, harmaa kranaatti ja punainen sytytin.
	var messinki := K._m(Color(0.78, 0.6, 0.25), 0.35, 0.7)
	var kranaatti := K._m(Color(0.33, 0.36, 0.33), 0.5, 0.3)
	for i in 3:
		for j in 5:
			var p := la + Vector3((i - 1) * 0.17, 0.065, (j - 2) * 0.155)
			K._p(root, B.cyl(0.052, 0.056, 0.3, 14), p + Vector3(0, 0.15, 0), messinki)
			K._p(root, B.cyl(0.04, 0.047, 0.13, 14), p + Vector3(0, 0.365, 0), kranaatti)
			K._p(root, B.cyl(0.008, 0.04, 0.09, 14), p + Vector3(0, 0.475, 0), puna)
	# Kyltti kannen etureunassa.
	for sx: float in [-0.75, 0.75]:
		K._p(root, B.boxm(Vector3(0.05, 0.42, 0.05)), Vector3(sx, 0.36, 1.08), lauta2)
	V._merge_parts(root, 0, "lennokkitykki/alusta")
	var kyltti := B.sign_plate(root, "KAISUAN ILMATILA", Color(0.95, 0.82, 0.15), Color(0.08, 0.08, 0.08), 0.24, 48, Color(0.1, 0.1, 0.1), "sapluuna",
		{"laji": Kyltit.PELTI, "kuluma": 0.6})
	kyltti.position = Vector3(0, 0.45, 1.105 + Kyltit.seinasta(kyltti))  # tolppien takapintaan, teksti +Z eli pihalta tultaessa

	# --- Kiertyvä osa: jalkalauta, istuin, haarukka ja mopon tanko.
	var kierto := Node3D.new()
	kierto.position.y = KIERTO_Y
	root.add_child(kierto)
	K._p(kierto, B.boxm(Vector3(0.74, 0.04, 1.5)), Vector3(0, 0.0, 0.12), lauta)  # jalkalauta, yläpinta 0,02
	K._p(kierto, B.boxm(Vector3(0.07, 0.07, 2.1)), Vector3(0, -0.05, -0.05), vihrea)
	K._p(kierto, B.cyl(0.035, 0.045, 0.44, 12), Vector3(0, 0.225, 0.66), ruoste)  # istuimen jalka
	K._p(kierto, B.boxm(Vector3(0.42, 0.035, 0.44)), ISTUIN + Vector3(0, -0.0475, 0.03), puna)
	K._p(kierto, B.boxm(Vector3(0.42, 0.16, 0.03)), ISTUIN + Vector3(0, 0.07, 0.265), puna)  # peltiistuimen reuna
	for sx: float in [-1.0, 1.0]:
		K._beam(kierto, Vector3(sx * 0.31, 0.0, -0.6), NIVEL + Vector3(sx * 0.31, 0, 0), 0.06, 0.06, vihrea)
		K._beam(kierto, Vector3(sx * 0.31, 0.0, -1.05), NIVEL + Vector3(sx * 0.31, -0.05, 0), 0.045, 0.045, vihrea)
		K._p(kierto, B.cyl(0.05, 0.05, 0.05, 14), NIVEL + Vector3(sx * 0.36, 0, 0), sinkki, Vector3(0, 0, PI / 2.0))
	K._p(kierto, B.boxm(Vector3(0.7, 0.06, 0.6)), Vector3(0, 0.0, -0.83), vihrea)
	# Mopon tanko: varsi haarukan juuresta, tanko ja kumikahvat.
	K._tube(kierto, Vector3(0, 0.02, -0.5), Vector3(0, KAHVA.y - 0.02, -0.12), 0.022, musta, 10)
	K._tube(kierto, Vector3(0, KAHVA.y - 0.02, -0.12), Vector3(0, KAHVA.y, KAHVA.z - 0.02), 0.018, alu, 10)
	K._tube(kierto, Vector3(-0.19, KAHVA.y, KAHVA.z), Vector3(0.19, KAHVA.y, KAHVA.z), 0.0125, alu, 10)
	V._merge_parts(kierto, 0, "lennokkitykki/kierto")
	# Säkkikankainen istuintyyny (yläpinta ISTUIN): pehmeä, pelaaja painuu siihen pari senttiä (asentotarkistus ohittaa).
	var tyyny := K._p(kierto, B.boxm(Vector3(0.39, 0.03, 0.4)), ISTUIN + Vector3(0, -0.015, 0.02), K._m(Color(0.62, 0.52, 0.36), 0.98))
	tyyny.set_meta("pehmea", true)
	for sx: float in [-1.0, 1.0]:
		var kahva := K._tube(kierto, Vector3(sx * 0.19, KAHVA.y, KAHVA.z), Vector3(sx * 0.35, KAHVA.y, KAHVA.z), KAHVA_R, musta, 12)
		kahva.set_meta("pehmea", true)  # kumikahva: sormet puristuvat ympärille (ote, asentotarkistus ohittaa)
	Seat.spot(kierto, {"seat": ISTUIN, "front": Vector3(0, 0, -1), "ground": 0.02, "width": 0.42, "depth": 0.38,
		"solids": [[Transform3D(Basis(), ISTUIN + Vector3(0, -0.0175, 0.03)), "box", Vector3(0.42, 0.035, 0.44)],
			[Transform3D(Basis(), Vector3(0, 0.0, 0.12)), "box", Vector3(0.74, 0.04, 1.5)]]})

	# --- Korotettava osa: putket, tonkka, mittari ja vannetähtäin.
	var putki := K._m(Color(0.2, 0.23, 0.2), 0.42, 0.55)
	var korotus := Node3D.new()
	korotus.position = NIVEL
	kierto.add_child(korotus)
	for sx: float in [-1.0, 1.0]:
		var x := sx * 0.105
		K._tube(korotus, Vector3(x, 0, 0.14), Vector3(x, 0, -0.75), 0.078, putki, 20)
		K._tube(korotus, Vector3(x, 0, -0.75), Vector3(x, 0, -PUTKI + 0.2), 0.056, putki, 20)
		K._p(korotus, B.cyl(0.092, 0.056, 0.24, 20), Vector3(x, 0, -PUTKI + 0.12), putki, Vector3(-PI / 2.0, 0, 0))  # suuliekin suppilo
		K._p(korotus, B.cyl(0.078, 0.078, 0.012, 20), Vector3(x, 0, -PUTKI - 0.001), K._m(Color(0.01, 0.01, 0.01), 1.0), Vector3(PI / 2.0, 0, 0))
		for z: float in [-0.35, -0.95, -1.5]:
			K._tube(korotus, Vector3(x, 0, z), Vector3(x, 0, z - 0.035), 0.084 if z > -0.7 else 0.062, oranssi, 20)  # kuormaliinat
	K._p(korotus, B.boxm(Vector3(0.6, 0.05, 0.12)), Vector3(0, -0.1, 0), vihrea)
	K._tube(korotus, Vector3(-0.35, 0, 0), Vector3(0.35, 0, 0), 0.024, sinkki, 12)
	# Maitotonkka putkien takana (makaa, kaula eteen).
	K._tube(korotus, Vector3(0, 0.0, 0.14), Vector3(0, 0.0, 0.42), 0.165, alu, 24)
	K._p(korotus, B.cyl(0.165, 0.11, 0.07, 24), Vector3(0, 0, 0.11), alu, Vector3(PI / 2.0, 0, 0))
	for z: float in [0.17, 0.39]:
		K._tube(korotus, Vector3(0, 0, z), Vector3(0, 0, z + 0.015), 0.172, alu, 24)
	K._tube(korotus, Vector3(0.0, 0.17, 0.3), Vector3(0.0, 0.23, 0.3), 0.012, alu, 8)
	V._merge_parts(korotus, 0, "lennokkitykki/korotus")
	var taulu := K._p(korotus, B.cyl(0.055, 0.055, 0.025, 20), Vector3(0, 0.27, 0.3), K._m(Color(0.95, 0.94, 0.88), 0.4), Vector3(PI / 2.0, 0, 0))
	taulu.name = "Painemittari"
	var mittari := Node3D.new()
	mittari.position = Vector3(0, 0.27, 0.315)
	korotus.add_child(mittari)
	K._p(mittari, B.boxm(Vector3(0.007, 0.042, 0.003)), Vector3(0, 0.017, 0), puna)
	# Polkupyörän vanne tähtäimenä: kehä, pinnat ja jyvä.
	var vanne := Node3D.new()
	vanne.position = Vector3(0, 0.42, -0.75)
	korotus.add_child(vanne)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.205
	tor.outer_radius = 0.225
	tor.rings = 32
	tor.ring_segments = 8
	K._p(vanne, tor, Vector3.ZERO, alu, Vector3(PI / 2.0, 0, 0))
	for k in 6:
		var a := TAU * k / 6.0
		K._tube(vanne, Vector3(cos(a), sin(a), 0) * 0.05, Vector3(cos(a), sin(a), 0) * 0.208, 0.0025, alu, 6)
	var napa := TorusMesh.new()
	napa.inner_radius = 0.042
	napa.outer_radius = 0.052
	napa.rings = 20
	napa.ring_segments = 6
	K._p(vanne, napa, Vector3.ZERO, puna, Vector3(PI / 2.0, 0, 0))
	K._tube(vanne, Vector3(0, -0.22, 0), Vector3(0, -0.34, 0), 0.014, vihrea, 8)
	var suu := Node3D.new()
	suu.position = Vector3(0, 0, -PUTKI)
	korotus.add_child(suu)
	return {"root": root, "kierto": kierto, "korotus": korotus, "suu": suu, "mittari": mittari}
