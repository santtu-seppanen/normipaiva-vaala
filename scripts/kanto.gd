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

const KAHVA_R := 0.013  # sangon puukahva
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


## Halkosyli: origo pohjan keskellä, halot poikittain (x), kasa kapenee ylöspäin.
static func halot() -> Node3D:
	var n := Node3D.new()
	var k := 0
	for r in [[0.0, [-0.056, 0.056]], [Halkopino.RIVI, [-0.05, 0.06]], [Halkopino.RIVI * 2.0, [0.004]]]:
		for z: float in r[1]:
			k += 1
			var h := Halkopino.halko(k, 0.11, HALKO)
			h.position = Vector3(0.012 * (k % 3 - 1), r[0], z)
			h.rotation.y = PI / 2.0 + 0.03 * (k % 3 - 1)
			n.add_child(h)
	return n


## Esine kannettavaksi: "sanko", "halot", "kalle_sakki" tai "kalle_tynnyri". Hahmon pitää olla puussa.
static func ota(ch: Node3D, laji: String, esine: Node3D) -> void:
	ch.add_child(esine)
	if laji.begins_with("kalle_"):  # Korpi-Kallen säkki tai tynnyri (kalle_kuorma.gd)
		esine.ota(ch)
		return
	if laji == "sanko":
		var olka: Vector3 = ch.bone_position("upperarm_r")
		var nyrkki := _mitta(ch) - 0.055  # kyynärpää hieman koukussa: käsi yltää kahvaan myös hartian keinuessa
		# Käsi hieman ulkona ja suorana: sangon kylki irti reidestä.
		var x := olka.x + 0.17
		var y := olka.y - sqrt(maxf(nyrkki * nyrkki - 0.17 * 0.17, 0.01))
		esine.position = Vector3(x, y, olka.z - 0.04)
		Ote.tartu(ch, "_r", KAHVA_R, esine.position, Vector3.BACK, Vector3.LEFT, Vector3.DOWN, Vector3(x + 0.1, olka.y - 0.3, olka.z + 0.3))
	else:
		var olka: Vector3 = ch.bone_position("upperarm_r")
		var y := olka.y - 0.32
		esine.position = Vector3(0, y, vatsa(ch, y - 0.04, y + 0.3) - VARA - 0.115)
		for lr in ["_l", "_r"]:
			_kammen_alle(ch, lr, esine.position)


## Leikkurin aisa kahteen käteen joka ruutu: aisa = kahvan keskikohta ja suunta hahmon avaruudessa (basis.x = aisan akseli).
static func tyonna(ch: Node3D, aisa: Transform3D) -> void:
	for lr in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var olka: Vector3 = ch.bone_position("upperarm" + lr)
		Ote.tartu(ch, lr, AISA_R, aisa * Vector3(0.17 * s, 0, 0), aisa.basis.x, Vector3(0, -0.97, -0.25), Vector3.FORWARD,
			Vector3(olka.x + 0.25 * s, olka.y - 0.35, olka.z + 0.15))


## Kädet vapaiksi. Esineen vapauttaa kutsuja.
static func irti(ch: Node3D) -> void:
	for lr in ["_l", "_r"]:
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
