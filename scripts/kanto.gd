extends RefCounted
## Kannettavat ja työnnettävät esineet käsissä (V-635): huussin sanko kyljellä, halkosyli molemmilla käsivarsilla vatsan edessä ja
## leikkurin työntöaisa kahdella kädellä. Esine on hahmon lapsi hahmon avaruudessa (-Z = eteen), ei käden luussa, ja kädet viedään
## siihen IK:lla: näin esine ei heilu animaation käden mukana jalan tai vartalon läpi. Etäisyys vatsaan mitataan paistetusta
## pinnasta (kaljamaha vaihtelee asun mukaan). Käyttö: ota(hahmo, laji, esine), tyonna(hahmo, aisa) joka ruutu, irti(hahmo).
## Testi: tools/testit/kanto_kuvat.tscn. docs/ote.md "Kantaminen".

const B := preload("res://scripts/build.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const Muoto := preload("res://scripts/muoto.gd")
const Lukko := preload("res://scripts/lukko.gd")

const KAHVA_R := 0.013  # sangon puukahva
const KANISTERI_R := 0.0165  # 20 litran kanisterin kahva
const KANISTERI_POHJA := 0.362  # kahvan akselista pohjaan
const AISA_R := 0.018  # leikkurin työntöaisa
const VATSA := -0.30  # vatsan etupinta, kun verkkoa ei ole (headless)
const VARA := 0.06  # esineen väli vatsaan: vartalo keinuu kävellessä
const HALKO := 0.33  # halon pituus (pesän mitta): ranteet mahtuvat halkojen päiden ulkopuolelle


## Emalisanko: origo kahvan keskellä, sanka hahmon etu-takasuunnassa, astia alla.
static func sanko() -> Node3D:
	var n := Node3D.new()
	var pelti := Color(0.62, 0.64, 0.66)
	B.mesh(n, B.cyl(0.14, 0.105, 0.26, 24), Vector3(0, -0.32, 0), pelti)
	B.mesh(n, B.cyl(0.146, 0.146, 0.012, 24), Vector3(0, -0.19, 0), pelti.lightened(0.2))
	B.mesh(n, B.cyl(0.13, 0.13, 0.004, 24), Vector3(0, -0.183, 0), Color(0.24, 0.17, 0.08))
	var rauta := Color(0.36, 0.36, 0.38)
	for s in [-1.0, 1.0]:
		B.mesh(n, B.cyl(0.016, 0.016, 0.02, 10), Vector3(0, -0.215, s * 0.142), rauta, Vector3(90, 0, 0))
		B.tube(n, Vector3(0, -0.215, s * 0.148), Vector3(0, -0.10, s * 0.128), 0.004, rauta)
		B.tube(n, Vector3(0, -0.10, s * 0.128), Vector3(0, -0.02, s * 0.075), 0.004, rauta)
		B.tube(n, Vector3(0, -0.02, s * 0.075), Vector3(0, 0, s * 0.055), 0.004, rauta)
	B.mesh(n, B.cyl(KAHVA_R, KAHVA_R, 0.112, 14), Vector3.ZERO, Color(0.55, 0.38, 0.2), Vector3(90, 0, 0))
	return n


static var _verkot := {}


## Musta 20 litran muovikanisteri (malli: suomalainen Plastex, 39 x 38 x 19 cm): viistot olat, kahva päällä, punainen tähtikorkki
## etuolalla, kylkien painettu kehys, keltainen varoitustarra ja teipinpala, jossa lukee DIESEL. Origo kahvan keskellä, kahva z:n suunnassa.
static func kanisteri() -> Node3D:
	var n := Node3D.new()
	n.name = "Dieselkanisteri"
	var v: ArrayMesh = Lukko.hae(_verkot, "kanisteri")  # Kaisuan pihan voi rakentaa taustasäie
	if v == null:
		v = _tee_kanisteri()
		Lukko.aseta(_verkot, "kanisteri", v)
	var mi := MeshInstance3D.new()
	mi.mesh = v
	n.add_child(mi)
	for s: float in [-1.0, 1.0]:  # tussilla kirjoitettu maalarinteipin palalle
		var t := Label3D.new()
		t.text = "DIESEL"
		t.font_size = 72
		t.outline_size = 0
		t.pixel_size = 0.00062
		t.modulate = Color(0.05, 0.05, 0.09)
		t.shaded = true
		t.double_sided = false
		t.position = Vector3(s * 0.0968, -0.238, 0.0)
		t.rotation = Vector3(0.03 * s, s * PI / 2.0, 0)
		n.add_child(t)
	return n


static func _tee_kanisteri() -> ArrayMesh:
	var m := Muoto.new()
	var musta := _aine(Color(0.050, 0.051, 0.055), 0.52, {"lika": 0.45})
	var pun := _aine(Color(0.68, 0.035, 0.03), 0.42, {"lika": 0.25})
	var kelt := _aine(Color(0.88, 0.76, 0.05), 0.6, {"lika": 0.3})
	var valk := _aine(Color(0.82, 0.82, 0.78), 0.6, {"lika": 0.3})
	var g := []
	for q: Array in [[-0.362, 0.150, 0.066], [-0.358, 0.166, 0.080], [-0.340, 0.181, 0.092], [-0.300, 0.194, 0.095], [-0.150, 0.195, 0.095], [-0.132, 0.191, 0.093],
			[-0.062, 0.118, 0.052], [-0.050, 0.098, 0.036], [-0.047, 0.080, 0.022]]:  # y, puolipituus, puolileveys
		g.append(Muoto.soikio(Vector3(0, q[0], 0), Vector3(q[2], 0, 0), Vector3(0, 0, q[1]), 40, 5.0))
	m.loft(g, musta)
	# Kahva: paksut kaulat rungosta ja pyöreä tanko välissä.
	m.putki([Vector3(0, -0.085, -0.108), Vector3(0, -0.040, -0.090), Vector3(0, -0.008, -0.074), Vector3(0, 0, -0.052), Vector3(0, 0, 0), Vector3(0, 0, 0.052),
		Vector3(0, -0.008, 0.074), Vector3(0, -0.040, 0.090), Vector3(0, -0.085, 0.108)], func(t: float) -> float: return lerpf(KANISTERI_R, 0.032, smoothstep(0.24, 0.46, absf(t - 0.5))), musta, 14, 4)
	for s: float in [-1.0, 1.0]:  # painettu kehys kyljissä
		var k := []
		for q: Vector2 in Muoto.pyorista([Vector2(-0.125, -0.165), Vector2(0.125, -0.165), Vector2(0.135, -0.310), Vector2(-0.135, -0.310)], 0.022, 3):
			k.append(Vector3(s * 0.0945, q.y, q.x))
		m.putki(k, 0.0028, musta, 6, 1, true)
	for s: float in [-1.0, 1.0]:  # teippi, vähän vinossa
		var t := []
		for yy: float in [-0.214, -0.262]:
			t.append(PackedVector3Array([Vector3(s * 0.0962, yy + 0.003, -0.098), Vector3(s * 0.0962, yy - 0.003, 0.094)]))
		m.avoin(t, valk, Vector3(s, 0, 0))
	# Korkki etuolan viisteellä: kaulus ja kahdeksansakarainen tähti.
	var o := Vector3(0, -0.098, -0.152)
	var ak := Vector3(0, 0.80, -0.60).normalized()
	m.sorvi(o - ak * 0.012, ak, [Vector2(0.031, 0), Vector2(0.031, 0.014), Vector2(0.026, 0.017), Vector2(0.024, 0.026), Vector2(0, 0.026)], musta, 20)
	var x := Vector3.RIGHT
	var y := ak.cross(x)
	var kr := []
	for q: Array in [[0.010, 0.0275, 0.0], [0.012, 0.029, 0.6], [0.016, 0.031, 1.0], [0.030, 0.030, 1.0], [0.034, 0.027, 0.7], [0.036, 0.016, 0.0], [0.047, 0.014, 0.0], [0.049, 0.010, 0.0]]:
		var ring := PackedVector3Array()
		for i in 40:
			var a := TAU * i / 40.0
			var sade: float = float(q[1]) + 0.0042 * float(q[2]) * cos(a * 8.0)
			ring.append(o + ak * float(q[0]) + (x * cos(a) + y * sin(a)) * sade)
		kr.append(ring)
	m.loft(kr, pun)
	# Varoitustarra etureunassa: valkoinen pohja, keltainen kenttä ja punainen yläreuna.
	for q: Array in [[0.050, -0.165, -0.300, 0.0008, valk], [0.044, -0.186, -0.255, 0.0016, kelt], [0.050, -0.165, -0.181, 0.0014, pun], [0.018, -0.262, -0.294, 0.0016, pun]]:
		var rivit := []
		for yy: float in [q[1], q[2]]:
			var rivi := PackedVector3Array()
			for i in 9:
				var xx: float = lerpf(-q[0], q[0], i / 8.0)
				var zz := 0.1945 * pow(1.0 - pow(absf(xx) / 0.095, 5.0), 0.2)
				rivi.append(Vector3(xx, yy, -zz - q[3]))
			rivit.append(rivi)
		m.avoin(rivit, q[4], Vector3.FORWARD)
	return m.verkko()


static func _aine(vari: Color, karheus: float, o := {}) -> ShaderMaterial:
	var p := {"vari": vari, "karheus": karheus}
	p.merge(o)
	return B.shader_mat("res://shaders/leikkuri.gdshader", p)


const HALKOSIEMEN := [2, 7, 3, 1, 5]  # koivua, yksi mänty


## Halkosyli: origo pohjan keskellä, halot poikittain (x), kasa kapenee ylöspäin.
static func halot() -> Node3D:
	var n := Node3D.new()
	var k := 0
	# Rivi, z, poikkileikkaus ja kiertymä: puolikkaat lape alaspäin, pyöreä karanka keskellä. Halkaistut pinnat näkyvät ylhäältä ja päistä.
	for q: Array in [[0, -0.057, Halkopino.PUOLIKAS, 0.0], [0, 0.057, Halkopino.PUOLIKAS, 0.0], [1, -0.052, Halkopino.KARANKA, 0.0],
			[1, 0.056, Halkopino.PUOLIKAS, 0.0], [2, 0.004, Halkopino.PUOLIKAS, 0.12]]:
		k += 1
		var h := Halkopino.halko(HALKOSIEMEN[k - 1], 0.11, HALKO, q[2])
		h.position = Vector3(0.012 * (k % 3 - 1), Halkopino.RIVI * q[0], q[1])
		h.basis = Basis(Vector3.UP, PI / 2.0 + 0.03 * (k % 3 - 1)) * Basis(Vector3.BACK, q[3])
		n.add_child(h)
	return n


## Esine kannettavaksi: "sanko", "kanisteri" (vasempaan käteen, oikea jää vapaaksi), "halot", "kalle_sakki" tai "kalle_tynnyri".
## Hahmon pitää olla puussa.
static func ota(ch: Node3D, laji: String, esine: Node3D) -> void:
	ch.add_child(esine)
	if laji.begins_with("kalle_"):  # Korpi-Kallen säkki tai tynnyri (kalle_kuorma.gd)
		esine.ota(ch)
		return
	if laji == "sanko":
		_kyljelle(ch, esine, "_r", KAHVA_R, 0.17)
	elif laji == "kanisteri":
		_kyljelle(ch, esine, "_l", KANISTERI_R, 0.185)
	else:
		var olka: Vector3 = ch.bone_position("upperarm_r")
		var y := olka.y - 0.32
		esine.position = Vector3(0, y, vatsa(ch, y - 0.04, y + 0.3) - VARA - 0.115)
		for lr in ["_l", "_r"]:
			_kammen_alle(ch, lr, esine.position)


## Esine kyljelle yhteen käteen: käsi suorana ja hieman ulkona (ulos = olasta sivulle), jotta esineen kylki on irti reidestä.
static func _kyljelle(ch: Node3D, esine: Node3D, lr: String, sade: float, ulos: float) -> void:
	var s := -1.0 if lr == "_l" else 1.0
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var nyrkki := _mitta(ch) - 0.055  # kyynärpää hieman koukussa: käsi yltää kahvaan myös hartian keinuessa
	var y := olka.y - sqrt(maxf(nyrkki * nyrkki - ulos * ulos, 0.01))
	esine.position = Vector3(olka.x + ulos * s, y, olka.z - 0.04)
	Ote.tartu(ch, lr, sade, esine.position, Vector3.BACK, Vector3.LEFT * s, Vector3.DOWN, Vector3(esine.position.x + 0.1 * s, olka.y - 0.3, olka.z + 0.3))


## Leikkurin aisa kahteen käteen joka ruutu: aisa = kahvan keskikohta ja suunta hahmon avaruudessa (basis.x = aisan akseli).
static func tyonna(ch: Node3D, aisa: Transform3D) -> void:
	for lr in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		Ote.tartu(ch, lr, AISA_R, aisa * Vector3(0.17 * s, 0, 0), aisa.basis.x, Vector3(0, -0.97, -0.25), Vector3.FORWARD,
			Vector3(olka.x + 0.25 * s, olka.y - 0.35, olka.z + 0.15))


## Kädet vapaiksi. Esineen vapauttaa kutsuja.
static func irti(ch: Node3D, kadet := ["_l", "_r"]) -> void:
	for lr: String in kadet:
		ch.clear_ik_chain("arm" + lr)
		ch.clear_grip(lr)
		ch.set_open_hand(lr, 0.0)


## Vartalon etupinta (pienin z) korkeusvälillä hahmon avaruudessa, vaatteet mukaan lukien.
static func vatsa(ch: Node3D, y0: float, y1: float) -> float:
	var z := 0.0
	for q in Pose.limb_points(ch, ch, ["pelvis", "spine_01", "spine_02", "spine_03"], 1, null, null, true):
		if q.y > y0 and q.y < y1:
			z = minf(z, q.z)
	return z if z < 0.0 else VATSA


## Olkapäästä nyrkin keskelle suorana (m).
static func _mitta(ch: Node3D) -> float:
	var a: Vector3 = ch.bone_position("upperarm_r")
	var b: Vector3 = ch.bone_position("lowerarm_r")
	var c: Vector3 = ch.bone_position("hand_r")
	return a.distance_to(b) + b.distance_to(c) + 0.06


## Avoin kämmen halkojen alle: sormet eteen ja hieman sisään, kämmen ylös. Ranteen korkeus korjataan mitatusta käden pinnasta, jotta
## käsi koskee pohjaan eikä mene halkoihin.
static func _kammen_alle(ch: Node3D, lr: String, pohja: Vector3) -> void:
	var s := -1.0 if lr == "_l" else 1.0
	var olka: Vector3 = ch.bone_position("upperarm" + lr)
	var ranne := pohja + Vector3((HALKO / 2.0 + 0.055) * s, -0.035, 0.06)
	var kanta := Pose.palm_basis(ch, lr, Vector3(-0.6 * s, 0, -1), Vector3.UP)
	var vihje := Vector3(olka.x + 0.25 * s, olka.y - 0.4, olka.z + 0.2)
	ch.set_open_hand(lr, 0.8, true)
	for i in 3:
		ch.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, vihje)
		ch.set_ik_orient("arm" + lr, kanta, 1.0)
		ch.refresh_pose()
		var yla := -INF
		for q in Pose.limb_points(ch, ch, _kasi(ch, lr), 1):
			if absf(q.x) < HALKO / 2.0 + 0.01 and absf(q.z - pohja.z) < 0.115:
				yla = maxf(yla, q.y)
		if yla == -INF or absf(pohja.y - yla) < 0.002:
			return
		ranne.y += pohja.y - yla - 0.001


static func _kasi(ch: Node3D, lr: String) -> Array:
	var sk: Skeleton3D = ch.skeleton
	var out := []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.ends_with(lr) and (n.begins_with("hand") or n.begins_with("thumb") or n.begins_with("index") or n.begins_with("middle")
				or n.begins_with("ring") or n.begins_with("pinky") or n.begins_with("lowerarm")):
			out.append(n)
	return out
