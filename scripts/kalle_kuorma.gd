extends Node3D
## Korpi-Kallen kuorma pelaajan kannossa (kalle_keikka.gd, on_foot.gd set_held {"kanto": laji}): säkki taittuneena oikean olan yli, oikea
## käsi pitää sen etupäästä kiinni, tai tynnyri selässä köysiviilekkeissä, joita kädet kiristävät rinnan edessä. Kuorma on hahmon lapsi
## ja seuraa rintarankaa; paikka ja viilekkeiden reitti sovitetaan nostettaessa hahmon paistettuun pintaan (kaljamaha ja takki vaihtelevat).
## Testi: tools/testit/kalle_kuormat.tscn.

const Muoto := preload("res://scripts/muoto.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Vehkeet := preload("res://scripts/pontikkavehkeet.gd")

const KOYSI_R := 0.0085
const HIHNA_X := 0.122  # viilekkeen etäisyys keskilinjasta rinnalla
const VARTALO := ["pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"]  # ei kaulaa: köysi kulkee olalla

var laji := "kalle_sakki"
var _ch: Node3D
var _suhde := Transform3D.IDENTITY  # kuorman paikka rintarangan luun kehyksessä
var _ote := {}  # viilekkeen ote kuorman kehyksessä: "_l"/"_r" -> [kohta, akseli]


static func tee(l: String) -> Node3D:
	var n: Node3D = new()
	n.laji = l
	n.name = "Kuorma"
	return n


## Rintarangan luu hahmon kehyksessä ilman skaalaa.
func _luu() -> Transform3D:
	var sk: Skeleton3D = _ch.skeleton
	return (_ch.model.transform * sk.transform * sk.get_bone_global_pose(sk.find_bone("spine_03"))).orthonormalized()


## Hahmon kannettavaksi (kanto.gd ota): hahmo on puussa.
func ota(ch: Node3D) -> void:
	_ch = ch
	ch.refresh_pose()
	var pinta := Pose.limb_points(ch, ch, VARTALO, 0, null, null, true)
	if laji == "kalle_sakki":
		var p: Vector3 = ch.bone_position("upperarm_r")
		p.x *= 0.92
		var y := Pose.top_y(pinta, p, 0.05)
		position = Vector3(p.x, (y if y > -INF else p.y + 0.065) - 0.004, p.z + 0.005)
		add_child(Vehkeet.sakki_olalla())
	else:
		# Tynnyri nojaa selkään: kallistus yläselän ja ristiselän pinnasta, etäisyys kylkeä lähimmästä pisteestä.
		var y0: float = ch.bone_position("spine_03").y - 0.12
		var yla := 0.0
		var ala := 0.0
		for q in pinta:
			if absf(q.x) < 0.10:
				if absf(q.y - y0 - 0.20) < 0.04:
					yla = maxf(yla, q.z)
				elif absf(q.y - y0 + 0.16) < 0.04:
					ala = maxf(ala, q.z)
		basis = Basis(Vector3.RIGHT, clampf(atan2(yla - ala, 0.36), -0.30, 0.0))
		var n := basis.z
		var keski := Vector3(0, y0, 0)
		var irti := 0.12
		for q in pinta:
			if absf(q.x) < 0.12 and absf((q - keski).dot(basis.y)) < Vehkeet.TYNNYRI_H / 2.0:
				irti = maxf(irti, (q - keski).dot(n) - Vehkeet.TYNNYRI_R + sqrt(Vehkeet.TYNNYRI_R * Vehkeet.TYNNYRI_R - q.x * q.x))
		position = keski + n * (irti + Vehkeet.TYNNYRI_R + 0.014)
		add_child(Vehkeet.tynnyri())
		_viilekkeet(pinta)
	_suhde = _luu().affine_inverse() * transform
	_kadet()


func _process(_dt: float) -> void:
	if _ch == null or not is_instance_valid(_ch):
		return
	transform = _luu() * _suhde
	_kadet()


func _kadet() -> void:
	if laji == "kalle_sakki":
		# Kämmen säkin etupäätä vasten alhaalta: sormet ylös ja keskelle, kyynärpää alhaalla sivulla.
		var olka: Vector3 = _ch.bone_position("upperarm_r")
		var t := 0.5 - 0.215 / Vehkeet.SAKKI_L
		var q: Array = Vehkeet.olkakehys(t)
		var n: Vector3 = (basis * (q[2] as Vector3)).normalized()
		var kohta := transform * ((q[0] as Vector3) + (q[2] as Vector3) + (q[1] as Vector3) * 0.18)
		var sormet := (basis * Vector3(-0.35, 0.90, 0.25)).normalized()
		sormet = (sormet - n * sormet.dot(n)).normalized()
		_ch.set_open_hand("_r", 0.75)
		_ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", kohta + n * 0.030 - sormet * 0.085, olka + Vector3(0.30, -0.42, -0.10))
		_ch.set_ik_orient("arm_r", Pose.palm_basis(_ch, "_r", sormet, -n), 1.0)
		return
	for lr: String in _ote:
		var s := -1.0 if lr == "_l" else 1.0
		var olka: Vector3 = _ch.bone_position("upperarm" + lr)
		Ote.tartu(_ch, lr, KOYSI_R, transform * (_ote[lr][0] as Vector3), (basis * (_ote[lr][1] as Vector3)).normalized(), Vector3(-0.45 * s, 0.0, 0.9).normalized(),
			Vector3(-0.8 * s, 0.35, -0.35).normalized(), Vector3(olka.x + 0.22 * s, olka.y - 0.42, olka.z + 0.02))


## Köysi pingottuu vartalon ympäri kuin kuminauha: sivuleikkauksen kupera kuori tynnyrin yläreunasta olan yli rinnan eteen, missä käsi vetää
## sitä irti rinnasta, ja siitä vaakaleikkauksen kuori kyljen ympäri kainalon alta tynnyrin alavanteeseen.
func _viilekkeet(pinta: PackedVector3Array) -> void:
	var m := Muoto.new()
	var aine := Vehkeet.koysi()
	var inv := transform.affine_inverse()
	var r := Vehkeet.TYNNYRI_R
	for y: float in [-0.205, 0.215]:  # vyöt tynnyrin ympäri
		var keha := []
		for i in 36:
			var a := TAU * i / 36.0
			keha.append(Vector3(cos(a) * (r + KOYSI_R), y, sin(a) * (r + KOYSI_R)))
		m.putki(keha, KOYSI_R, aine, 9, 1, true)
	for s: float in [-1.0, 1.0]:
		var lr := "_l" if s < 0.0 else "_r"
		var olka: Vector3 = _ch.bone_position("upperarm" + lr)
		var yk := olka.y - 0.155  # käden korkeus
		var va := KOYSI_R + 0.004
		var sivu := PackedVector2Array()  # (z, y) viilekkeen kohdalla
		var vaaka := PackedVector2Array()  # (x, z) kainalon alla
		var rinta := -0.11
		for q in pinta:
			if absf(q.x * s - HIHNA_X) < 0.018 and q.y > yk - 0.02:
				sivu.append(Vector2(q.z, q.y))
				if absf(q.y - yk) < 0.03:
					rinta = minf(rinta, q.z)
			if q.x * s > 0.0 and q.y < yk + 0.0 and q.y > yk - 0.16:
				vaaka.append(Vector2(q.x * s, q.z))
		if sivu.is_empty():  # ei paistettua pintaa (headless)
			sivu = PackedVector2Array([Vector2(0.0, olka.y + 0.07), Vector2(-0.06, olka.y + 0.05), Vector2(0.06, olka.y + 0.06)])
			vaaka = PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.15, -0.09), Vector2(0.15, 0.09)])
		var ote := Vector2(rinta - 0.040, yk)
		var ax := HIHNA_X
		var ylos := transform * Vector3(ax * s, 0.215, -sqrt(r * r - ax * ax) - KOYSI_R)
		var alku := Vector2(ylos.z, ylos.y)
		var reitti: Array[Vector3] = []
		for q: Vector2 in _kuori(sivu, alku, ote, Vector2(-0.4, 1.0), va):
			reitti.append(Vector3(ax * s, q.y, q.x))
		var bx := r * 0.86
		var alas := transform * Vector3(bx * s, -0.205, -sqrt(r * r - bx * bx) - KOYSI_R)
		var loppu := Vector2(bx, alas.z)
		var ala := _kuori(vaaka, Vector2(ax, ote.x), loppu, Vector2(1.0, -0.3), va)
		var matka := 0.0
		var koko := 0.0
		for i in range(1, ala.size()):
			koko += ala[i].distance_to(ala[i - 1])
		for i in range(1, ala.size()):
			matka += ala[i].distance_to(ala[i - 1])
			reitti.append(Vector3(ala[i].x * s, lerpf(yk, alas.y, matka / koko), ala[i].y))
		var pts := []
		for q in _tasaa(reitti):
			pts.append(inv * q)
		m.putki(pts, KOYSI_R, aine, 9, 1)
		for q: Vector3 in [reitti[0], reitti[-1]]:  # solmut
			m.sorvi(inv * q - Vector3(0, 0.017, 0), Vector3.UP,
				[Vector2(0, 0), Vector2(0.013, 0.004), Vector2(0.0175, 0.017), Vector2(0.013, 0.030), Vector2(0, 0.034)], aine, 10, 60.0)
		var i0 := 0
		for i in pts.size():
			if (pts[i] as Vector3).distance_to(inv * Vector3(ax * s, ote.y, ote.x)) < (pts[i0] as Vector3).distance_to(inv * Vector3(ax * s, ote.y, ote.x)):
				i0 = i
		_ote[lr] = [pts[i0], ((pts[maxi(i0 - 2, 0)] as Vector3) - (pts[mini(i0 + 2, pts.size() - 1)] as Vector3)).normalized()]
	var mi := MeshInstance3D.new()
	mi.name = "Viilekkeet"
	mi.mesh = m.verkko()
	add_child(mi)


## Pistejoukon kuperan kuoren osuus alusta loppuun siltä puolelta, joka on suunnassa puoli; va = etäisyys pinnasta.
static func _kuori(pisteet: PackedVector2Array, alku: Vector2, loppu: Vector2, puoli: Vector2, va: float) -> PackedVector2Array:
	var p := PackedVector2Array([alku, loppu])
	var keski := (alku + loppu) / 2.0
	for q in pisteet:
		for i in 8:  # pinta paksunnettuna köyden verran
			p.append(q + Vector2.from_angle(TAU * i / 8.0) * va)
	var k := Geometry2D.convex_hull(p)
	k.remove_at(k.size() - 1)  # viimeinen on sama kuin ensimmäinen
	var n := k.size()
	var a := 0
	var b := 0
	for i in n:
		if k[i].distance_to(alku) < k[a].distance_to(alku):
			a = i
		if k[i].distance_to(loppu) < k[b].distance_to(loppu):
			b = i
	var paras := PackedVector2Array()
	var pd := -INF
	for sg: int in [1, -1]:
		var o := PackedVector2Array([alku])
		var i := a
		var d := -INF
		while i != b:
			i = posmod(i + sg, n)
			if i != b:
				o.append(k[i])
			d = maxf(d, (k[i] - keski).dot(puoli.normalized()))
		o.append(loppu)
		if d > pd:
			pd = d
			paras = o
	return paras


## Reitti tasavälein (2 cm) ja kulmat pyöristettyinä.
static func _tasaa(reitti: Array[Vector3]) -> PackedVector3Array:
	var o := PackedVector3Array([reitti[0]])
	for i in range(1, reitti.size()):
		var a := reitti[i - 1]
		var b := reitti[i]
		var n := maxi(1, ceili(a.distance_to(b) / 0.02))
		for k in range(1, n + 1):
			o.append(a.lerp(b, float(k) / n))
	for _j in 3:
		var u := o.duplicate()
		for i in range(1, o.size() - 1):
			u[i] = (o[i - 1] + o[i] * 2.0 + o[i + 1]) / 4.0
		o = u
	return o
