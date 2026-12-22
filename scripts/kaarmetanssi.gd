extends Node
## Käärmetanssi Titty Twisterin lavalla (kajaani_baari_interior.gd, docs/pelin-sisalto.md, docs/tupsut.md): tanssija
## pitää pyyttonia (pyyttoni.gd) harteillaan ja käsivarsillaan ja tanssii hitaasti: lantio kiertää kahdeksikkoa ja
## yläkroppa kiertyy vastaan, kädet vaihtavat asentoa POSE_T:n välein: (A) käsivarret sivuilla, käärmeen pää nousee oikean
## käden edestä yleisöön päin; (B) vasen käsi pään yllä ja oikea kasvojen edessä, käärmeen pää katsoo tanssijaa. Kädet
## IK:lla, lantio ja selkä ohituksilla. Hahmon avaruus: eteen -Z (B.yaw_to), oikea käsi +X.
## dancing = false (amatööri-illan esitys): tanssija seisoo käärme harteilla.
##
## Esitys (SHOW_T): tanssia strip_at sekuntia, sitten riisuminen (aikataulu R_*): käärmeen kierteet liukuvat
## olkavarsille, kädet selän taakse yläosan solmulle (kämmenet selkää vasten), solmu auki (kankaan ääni), yläosa pois ja
## oikeaan käteen (bikini_rekvisiitta.gd), pyöritys pään yllä ja heitto lavan reunalle yleisöä kohti. Sen jälkeen
## tupsuliike (TASSEL_BLOCKS): hartioiden ja rinnan shimmy ja lantion ympyrät, tupsut (tupsut.gd) pyörivät vuorotellen
## vastakkaisiin suuntiin (propellit) ja samaan suuntaan. Esityksen lopussa (new_show) yläosa takaisin ja alusta.
## Nännit ovat aina peitossa: character.gd set_top_visible ei riisu ilman näkyviä lappuja.

signal vaihe(nimi: String)  # "riisuu", "auki", "heitto", "tupsut", "loppu"

const Pyyttoni := preload("res://scripts/pyyttoni.gd")
const Rekvisiitta := preload("res://scripts/bikini_rekvisiitta.gd")
const Pose := preload("res://scripts/pose.gd")
const POSE_T := 7.0  # s asennosta toiseen
const HIP_T := 3.2  # s lantion kahdeksikko
const SHOW_T := 120.0  # s esitys alusta loppuun (sitten yläosa takaisin ja alusta)
const STRIP_AT := 60.0  # s esityksen alusta riisumiseen (ympäristömuuttuja KAARME_RIISU ohittaa)
# Riisumisen aikataulu sekunteina riisumisen alusta.
const R_SLIDE := 0.8  # kierteet olkavarsille
const R_REACH := [0.3, 1.4]  # kädet selän taakse
const R_KNOT := 2.5  # solmu auki (äänet R_CLOTH)
const R_CLOTH := [1.6, 2.2]
const R_OFF := 3.0  # oikea käsi edessä: yläosa pois
const R_SWING := 4.6  # pyöritys pään yllä loppuu
const R_RELEASE := 4.85  # heitto: irrotus
const R_FLY := 0.75  # s lentoaika
const R_THROW := 5.1  # heittoliike loppuu
const R_BACK := 6.6  # käsi tanssiin, kierteet takaisin: tupsuliike alkaa
## Tupsuliikkeen jaksot [kesto s, tila]: 0 = rauhallinen, 1 = propellit (vastakkaiset suunnat), 2 = samaan suuntaan.
const TASSEL_BLOCKS := [[2.0, 0], [6.0, 1], [2.0, 0], [6.0, 2]]
const SPIN_HZ := 3.0  # kierrosta/s: tupsun silmukka pystytasossa vaatii n. 3 (yläkohdassa v² / r >= g)
const ASSIST := 7.0  # m/s²: tupsujen pumppausavun yläraja (tupsut.gd drive_dir)
const SHIMMY := [0.07, 0.05, 0.07]  # rad: rinnan kierto, sivutaivutus, solisluiden nosto tupsuliikkeessä

var ch: Node3D
var snake: MeshInstance3D
var prop: MeshInstance3D  # bikini_rekvisiitta.gd
var dancing := true
var strip_at := STRIP_AT
## Heiton kohde vanhemman avaruudessa (lavan reuna); INF = 1,15 m tanssijan eteen ja hieman oikealle.
var land_target := Vector3.INF
var _t := 0.0
var _show := 0.0
var _strip := -1.0  # s riisumisen alusta (< 0 = ei alkanut)
var _cloth_i := 0
var _thrown := false
var _sh_l := Vector3.ZERO
var _sh_r := Vector3.ZERO
var _head := Vector3.ZERO
var _side_r := Vector3.RIGHT
var _knot := Vector3.ZERO  # yläosan selkäsolmu lepoasennon verkon avaruudessa (spine_03 kantaa)
var _tassel_mode := -1


func setup(dancer: Node3D) -> void:
	ch = dancer
	process_priority = -10  # IK-kohteet ennen hahmon asennon laskua
	dancer.add_child(self)
	ch.play("Idle", 0.3)
	ch.refresh_pose()
	_sh_l = ch.bone_position("upperarm_l")
	_sh_r = ch.bone_position("upperarm_r")
	_head = ch.bone_position("Head")
	_side_r = Vector3(signf(_sh_r.x - _sh_l.x), 0, 0)
	snake = Pyyttoni.new()
	snake.setup(ch)
	var env := OS.get_environment("KAARME_RIISU")
	if env != "" and env.is_valid_float():
		strip_at = float(env)
	_knot = _find_knot()
	if ch.get("tupsut") != null and ch.tupsut != null:
		ch.tupsut.extra_capsules = _snake_capsules
	prop = Rekvisiitta.new()
	prop.setup(ch.get_parent())


## Esitys alusta: yläosa takaisin, rekvisiitta pois, kierteet kyynärvarsille.
func new_show() -> void:
	_show = 0.0
	_strip = -1.0
	_cloth_i = 0
	_thrown = false
	_tassel_mode = -1
	if ch.has_method("set_top_visible"):
		ch.set_top_visible(true)
	if prop != null:
		prop.hide_prop()
	snake.slide_l = 0.0
	snake.slide_r = 0.0
	_tassels(0, 0.0)


## Riisuminen heti (testit, KAARME_RIISU=0).
func strip_now() -> void:
	if _strip < 0.0:
		_show = maxf(_show, strip_at)
		_start_strip()


func stripping() -> float:
	return _strip


## Tupsuliikkeen tila (0 rauhallinen, 1 propellit, 2 samaan suuntaan), -1 ennen sitä.
func tassel_mode() -> int:
	return _tassel_mode


func _start_strip() -> void:
	if ch.get("tupsut") == null or ch.tupsut == null:
		return  # ei lappuja (Quaternius tai lappujen rakennus epäonnistui): ei riisuta
	_strip = 0.0
	vaihe.emit("riisuu")


## Asennon paino 0 = A, 1 = B (pehmeä siirtymä, asento pysyy hetken). Riisumisesta lähtien A.
func pose_w() -> float:
	if not dancing:
		return 0.0
	var c := fmod(_t, POSE_T * 2.0) / POSE_T  # 0..2
	var b := smoothstep(0.55, 1.0, c) if c < 1.0 else 1.0 - smoothstep(1.55, 2.0, c)
	if _strip >= 0.0:
		b *= 1.0 - smoothstep(0.0, 0.3, _strip)
	return b


func _process(delta: float) -> void:
	if ch == null or ch.skeleton == null:
		return
	_t += delta
	if dancing:
		_show += delta
		if _strip < 0.0 and _show >= strip_at:
			_start_strip()
		if _show >= SHOW_T:
			vaihe.emit("loppu")
			new_show()
	if _strip >= 0.0 and dancing:
		_strip += delta
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sr := _side_r
	var sl := -_side_r
	var k := 1.0 if dancing else 0.25
	var s := _strip if dancing else -1.0
	var tassel := s >= R_BACK
	# Lantio kahdeksikkoa, yläkroppa vastaan, pää seuraa. Tupsuliikkeessä lantio kiertää ympyrää ja rinta shimmyää.
	var w := TAU / HIP_T
	var hx := sin(_t * w)
	var hz := sin(_t * w * 2.0)
	var env := 0.0
	if tassel:
		env = _tassel_update(s - R_BACK)
	var calm := 1.0 - smoothstep(R_BACK, R_BACK + 0.6, s) * 0.6 if s >= 0.0 else 1.0
	var pelvis_axis := (F * 0.12 * hx + sr * 0.06 * hz).normalized()
	var pelvis_ang := (0.14 * absf(hx) + 0.03) * k * calm
	if tassel:
		# Samaan suuntaan pyöritettäessä lantio kiertää ympyrää (ympyräliike auttaa yhteen kiertosuuntaan); propelleissa
		# lantio heiluu vain sivuttain, koska ympyrä jarruttaisi vastakkaiseen suuntaan pyörivää tupsua.
		var wc := TAU / 1.6
		var circ := F * cos(_t * wc) + sr * sin(_t * wc)
		if _tassel_mode == 1:
			circ = F * sin(_t * wc)
		var pv := pelvis_axis * pelvis_ang + circ * 0.09
		pelvis_axis = pv.normalized() if pv.length() > 1e-5 else U
		pelvis_ang = pv.length()
	ch.set_override("pelvis", pelvis_axis, pelvis_ang)
	ch.set_override("spine_02", U, 0.18 * sin(_t * w * 0.5) * k * calm)
	ch.set_override("spine_01", F, -0.08 * hx * k * calm)
	if tassel and env > 0.0:
		var ws := TAU * SPIN_HZ
		var q := Quaternion(U, SHIMMY[0] * env * sin(_t * ws)) * Quaternion(F, SHIMMY[1] * env * cos(_t * ws))
		ch.set_override("spine_03", q.get_axis().normalized() if q.get_angle() > 1e-5 else U, q.get_angle())
		ch.set_override("clavicle_l", F, SHIMMY[2] * env * sin(_t * ws))
		ch.set_override("clavicle_r", F, SHIMMY[2] * env * sin(_t * ws))
	else:
		ch.set_override("spine_03", U, 0.0)
		ch.set_override("clavicle_l", F, 0.0)
		ch.set_override("clavicle_r", F, 0.0)
	var b := pose_w()
	# Kädet: A sivuilla (käärme käsivarsilla), B vasen ylhäällä ja oikea kasvojen edessä.
	var la := _sh_l + sl * 0.46 + F * 0.2 - U * 0.14
	var lb := _head + U * 0.3 + sl * 0.1 + F * 0.06
	var ra := _sh_r + sr * 0.38 + F * 0.28 - U * 0.1
	if tassel:
		# Tupsuliikkeessä kädet peilikuvina (vasemman asento A): oikea kyynärvarsi ei osu oikean tupsun kehään.
		ra = ra.lerp(_sh_r + sr * 0.46 + F * 0.2 - U * 0.14, smoothstep(R_BACK, R_BACK + 1.0, s))
	var rb := _head + F * 0.34 + sr * 0.16 - U * 0.22  # leuan alla sivussa: kasvot jäävät näkyviin
	var sway := Vector3(0.03 * sin(_t * 1.1), 0.02 * sin(_t * 0.7), 0.0) * k
	var lt := la.lerp(lb, b) + sway
	var rt := ra.lerp(rb, b) - sway
	var lpole := lt + sl * 0.5 - U * lerpf(0.4, 0.0, b) + U * lerpf(0.0, 0.2, b) + F * 0.1
	var rpole := rt + sr * 0.4 - U * 0.4 - F * 0.1
	# Käärmeen pää: A yleisöön päin oikean käden yllä, B tanssijan kasvojen edessä.
	var ha := rt + F * 0.22 + U * 0.2 + sr * 0.04
	var hb := _head + F * 0.3 + U * 0.0 + sr * 0.26
	var hp := ha.lerp(hb, b) + Vector3(0.05 * sin(_t * 1.3), 0.03 * sin(_t * 0.9 + 1.0), 0.02 * sin(_t * 0.6))
	var look_a := (F + sr * 0.35 * sin(_t * 0.8)).normalized()
	var look_b := ((_head + F * 0.05) - hp) * Vector3(1, 0, 1)
	var look := look_a.slerp(look_b.normalized() if look_b.length() > 0.01 else F, b)
	var lorient := Basis()
	var rorient := Basis()
	var low := 0.0
	var row := 0.0
	if s >= 0.0 and s < R_BACK:
		var r := _strip_targets(s, lt, rt, lpole, rpole)
		lt = r.lt
		rt = r.rt
		lpole = r.lpole
		rpole = r.rpole
		lorient = r.lorient
		rorient = r.rorient
		low = r.low
		row = r.row
		# Käärmeen pää lepää oikean olan edessä yleisöön päin, kun oikea käsi on muualla.
		var hs := _sh_r + sr * 0.3 + F * 0.26 + U * 0.04 + Vector3(0.03 * sin(_t * 1.3), 0.02 * sin(_t * 0.9), 0.0)
		hp = hp.lerp(hs, r.away)
		look = look.slerp((F + sr * 0.2).normalized(), r.away)
	ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", lt, lpole)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", rt, rpole)
	if low > 0.0:
		ch.set_ik_orient("arm_l", lorient, low)
	if row > 0.0:
		ch.set_ik_orient("arm_r", rorient, row)
	ch.set_open_hand("_l", 0.6)
	ch.set_open_hand("_r", 0.6)
	var to_sk: Transform3D = (ch.model.transform * ch.skeleton.transform).affine_inverse()
	snake.head_target = to_sk * hp
	snake.head_look = (to_sk.basis * look).normalized()
	_update_prop(s)


# --- Riisuminen --------------------------------------------------------------------

## Yläosan selkänauhan keskikohta lepoasennon verkon avaruudessa: alimman selkänauhan pisteiden keskiarvo
## (Shirt_bikini, z < -0,05 ja alimmat 2 cm). Ilman yläosaa arvio selän pinnasta.
func _find_knot() -> Vector3:
	var top: MeshInstance3D = ch.get("_top_mi")
	if top == null or top.mesh == null:
		return Vector3(0, 1.06, -0.085)
	var a := top.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ymin := INF
	for v in vs:
		if v.z < -0.05:
			ymin = minf(ymin, v.y)
	var sum := Vector3.ZERO
	var n := 0
	for v in vs:
		if v.z < -0.05 and v.y < ymin + 0.02 and absf(v.x) < 0.04:
			sum += v
			n += 1
	return sum / float(n) if n > 0 else Vector3(0, 1.06, -0.085)


## Solmu ja selän ulkonormaali hahmon avaruudessa tämän ruudun asennosta (spine_03:n kierto lepoasennosta).
func _knot_now() -> Array:
	var sk: Skeleton3D = ch.skeleton
	var i := sk.find_bone("spine_03")
	var m := sk.get_bone_global_pose(i) * sk.get_bone_global_rest(i).affine_inverse()
	var xf: Transform3D = ch.model.transform * sk.transform
	var p: Vector3 = xf * (m * _knot)
	var n: Vector3 = (xf.basis * (m.basis * Vector3(0, 0, -1))).normalized()
	return [p, n]


## Pehmeä siirtymä 0..1 välillä [a, b].
static func _ss(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Catmull-Rom pisteiden läpi, u 0..1 koko polulle.
static func _path(pts: Array, u: float) -> Vector3:
	var n := pts.size() - 1
	var x := clampf(u, 0.0, 1.0) * n
	var i := mini(int(x), n - 1)
	var f := x - i
	var p0: Vector3 = pts[maxi(i - 1, 0)]
	var p1: Vector3 = pts[i]
	var p2: Vector3 = pts[i + 1]
	var p3: Vector3 = pts[mini(i + 2, n)]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)


## Riisumisen käsien kohteet: kädet tanssiasennosta sivukautta selän taakse solmulle (kämmenet selkää vasten,
## sormet kohti selkärankaa), solmun avaus, oikea käsi sivukautta eteen (yläosa irti), pyöritys pään yllä, heitto eteen
## ja takaisin tanssiin. Vasen käsi palaa tanssiasentoon solmun jälkeen. Hahmon avaruudessa.
func _strip_targets(s: float, lt0: Vector3, rt0: Vector3, lp0: Vector3, rp0: Vector3) -> Dictionary:
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sr := _side_r
	var sl := -_side_r
	snake.slide_l = _ss(0.0, R_SLIDE, s) * (1.0 - _ss(R_THROW + 0.5, R_BACK, s))
	snake.slide_r = snake.slide_l
	var kn: Array = _knot_now()
	var kp: Vector3 = kn[0]
	var bn: Vector3 = kn[1]  # selästä ulos (≈ +Z)
	var lat := U.cross(bn).normalized() * sr.x  # oikealle selän tasossa
	# Solmun avaus: sormet nykivät nauhaa ja lopuksi kädet vetävät päät erilleen.
	var fid := 0.0
	var pull := 0.0
	if s > R_REACH[1]:
		fid = 0.008 * sin((s - R_REACH[1]) * TAU * 3.0) * (1.0 - _ss(R_KNOT - 0.4, R_KNOT, s))
		pull = 0.05 * _ss(2.1, R_KNOT, s)
	var gap := 0.03  # ranne selän pinnasta (kämmenen paksuus ja käden luun syvyys)
	var lback := kp - lat * (0.085 + pull) + bn * gap - U * 0.025 + U * fid
	var rback := kp + lat * (0.085 + pull) + bn * gap - U * 0.025 - U * fid
	var lside := _sh_l + sl * 0.36 - U * 0.3 + bn * 0.05
	var rside := _sh_r + sr * 0.36 - U * 0.3 + bn * 0.05
	var lpole_b := _sh_l + sl * 0.45 + bn * 0.25 - U * 0.15
	var rpole_b := _sh_r + sr * 0.45 + bn * 0.25 - U * 0.15
	var out := {"lt": lt0, "rt": rt0, "lpole": lp0, "rpole": rp0, "lorient": Basis(), "rorient": Basis(), "low": 0.0,
		"row": 0.0, "away": 0.0}
	var lpalm := Pose.palm_basis(ch, "_l", (lat + U * 0.35).normalized(), -bn)
	var rpalm := Pose.palm_basis(ch, "_r", (-lat + U * 0.35).normalized(), -bn)
	# Vasen: tanssi -> sivu -> selkä (R_REACH), pysyy solmulla, selkä -> sivu -> tanssi (R_KNOT..R_OFF + 0.3).
	if s < R_KNOT:
		var u := _ss(R_REACH[0], R_REACH[1], s)
		out.lt = _path([lt0, lside, lback], u)
		out.lpole = lp0.lerp(lpole_b, u) if u <= 0.0 or u >= 1.0 else out.lt + _elbow_out(sl, bn, u)
		out.low = _ss(R_REACH[0] + 0.5, R_REACH[1], s)
		out.lorient = lpalm
	else:
		var u := _ss(R_KNOT, R_OFF + 0.3, s)
		out.lt = _path([lback, lside, lt0], u)
		out.lpole = lpole_b.lerp(lp0, u) if u <= 0.0 or u >= 1.0 else out.lt + _elbow_out(sl, bn, 1.0 - u)
		out.low = 1.0 - _ss(R_KNOT, R_KNOT + 0.25, s)
		out.lorient = lpalm
	# Oikea: kuten vasen solmulle, sitten sivukautta eteen rinnan eteen (yläosa irti), pään yläpuolelle pyörittämään,
	# heitto eteen yläkautta ja takaisin tanssiasentoon.
	# Kohteet olan ympärillä käden ulottuvilla (olka-ranne n. 0,47 m), jotta kyynärpää jää koukkuun eikä IK venytä.
	var front := _sh_r + F * 0.34 - U * 0.2 + sl * 0.05
	var over_c := _sh_r + sr * 0.2 + U * 0.37 + F * 0.08
	var spin_a := (s - R_OFF) * TAU * 1.5
	var over := over_c + (sr * cos(spin_a) + F * sin(spin_a)) * 0.045
	var top_p := _sh_r + sr * 0.1 + U * 0.3 + F * 0.28
	var rel_p := _sh_r + F * 0.4 + U * 0.08
	var low_p := _sh_r + F * 0.36 - U * 0.24 + sr * 0.06
	# Kyynärpää ulos ja alas, pään yllä ulos ja hieman eteen (lasson pyöritys).
	var pole_front := sr * 0.4 - U * 0.3 + F * 0.05
	var pole_over := sr * 0.25 - F * 0.3 - U * 0.05
	if s < R_KNOT:
		var u := _ss(R_REACH[0], R_REACH[1], s)
		out.rt = _path([rt0, rside, rback], u)
		out.rpole = rp0.lerp(rpole_b, u) if u <= 0.0 or u >= 1.0 else out.rt + _elbow_out(sr, bn, u)
		out.row = _ss(R_REACH[0] + 0.5, R_REACH[1], s)
		out.rorient = rpalm
		out.away = u
	elif s < R_OFF:
		var u := _ss(R_KNOT, R_OFF, s)
		out.rt = _path([rback, rside, front], u)
		out.rpole = out.rt + (_elbow_out(sr, bn, 1.0 - u) if u < 0.5 else _elbow_out(sr, bn, 0.5).lerp(pole_front, (u - 0.5) * 2.0))
		out.row = 1.0 - _ss(R_KNOT, R_KNOT + 0.25, s)
		out.rorient = rpalm
		out.away = 1.0
	elif s < R_SWING:
		var u := _ss(R_OFF, R_OFF + 0.45, s)
		out.rt = _path([front, front.lerp(over_c, 0.5) + F * 0.08 + sr * 0.04, over], u)
		out.rpole = out.rt + pole_front.lerp(pole_over, u)
		out.away = 1.0
	elif s < R_THROW:
		var u := _ss(R_SWING, R_THROW, s)
		out.rt = _path([over, top_p, rel_p, low_p], u)
		out.rpole = out.rt + pole_over.lerp(pole_front, _ss(0.3, 1.0, u))
		out.away = 1.0
	else:
		var u := _ss(R_THROW, R_BACK - 0.3, s)
		out.rt = low_p.lerp(rt0, u)
		out.rpole = (low_p + pole_front).lerp(rp0, u)
		out.away = 1.0 - u
	return out


## Kyynärpään suunta (pole kohteesta) käden kulkiessa sivukautta selän taakse: u 0 = tanssiasento (ulos ja alas),
## 1 = selällä (ulos ja taakse). side = hahmon sivu (oikea +X), bn = selästä ulos.
func _elbow_out(side: Vector3, bn: Vector3, u: float) -> Vector3:
	return side * 0.45 + bn * (0.12 + 0.14 * u) - Vector3.UP * lerpf(0.35, 0.08, u)


func _update_prop(s: float) -> void:
	if prop == null:
		return
	if s < 0.0:
		return
	if _cloth_i < R_CLOTH.size() and s >= float(R_CLOTH[_cloth_i]):
		_cloth_i += 1
		_sound("cloth")
	var hand_p: Vector3 = ch.transform * _hand_grip("_r")
	if s >= R_OFF and prop.state == Rekvisiitta.HIDDEN and not _thrown:
		if ch.set_top_visible(false):
			prop.floor_y = ch.position.y
			prop.grab(hand_p)
			vaihe.emit("auki")
			_sound("cloth")
		else:
			_strip = -1.0  # sisältövarmistin esti: ei riisuta
			return
	if prop.state == Rekvisiitta.HELD:
		prop.hand = hand_p
		if s >= R_RELEASE:
			_thrown = true
			prop.release(_land_point(), R_FLY)
			vaihe.emit("heitto")
			_sound("whoosh")
	if s >= R_BACK and _tassel_mode < 0:
		_tassel_mode = 0
		vaihe.emit("tupsut")


## Oikean käden otekohta (kämmenen keskeltä sormien tyveen) hahmon avaruudessa.
func _hand_grip(lr: String) -> Vector3:
	var h: Vector3 = ch.bone_position("hand" + lr)
	var m: Vector3 = ch.bone_position("middle_01" + lr)
	return h.lerp(m, 0.8)


func _land_point() -> Vector3:
	if land_target != Vector3.INF:
		return land_target
	return ch.transform * (Vector3(0, 0, -1) * 1.15 + _side_r * 0.25)


func _sound(nm: String) -> void:
	var sfx := ch.get_node_or_null("/root/Sfx")
	if sfx != null:
		sfx.play_on(ch, nm, -4.0)


# --- Tupsuliike -------------------------------------------------------------------

## Tupsujen tavoitepyöritys ja avun yläraja; palauttaa shimmyn voimakkuuden 0..1.
func _tassel_update(ts: float) -> float:
	var cyc := 0.0
	for bl: Array in TASSEL_BLOCKS:
		cyc += float(bl[0])
	var x := fmod(ts, cyc)
	var mode := 0
	var t_in := 0.0
	var dur := 1.0
	var acc := 0.0
	for bl: Array in TASSEL_BLOCKS:
		if x < acc + float(bl[0]):
			mode = int(bl[1])
			t_in = x - acc
			dur = float(bl[0])
			break
		acc += float(bl[0])
	_tassel_mode = mode
	var env := 0.0
	if mode != 0:
		env = _ss(0.0, 0.6, t_in) * (1.0 - _ss(dur - 0.5, dur, t_in))
	_tassels(mode, env)
	return maxf(env, 0.25)


func _tassels(mode: int, env: float) -> void:
	if ch.get("tupsut") == null or ch.tupsut == null:
		return
	var T = ch.tupsut
	match mode:
		1:
			T.spin_hz = [SPIN_HZ, -SPIN_HZ]
		2:
			T.spin_hz = [SPIN_HZ, SPIN_HZ]
		_:
			T.spin_hz = [0.0, 0.0]
	T.assist_max = ASSIST * env if mode != 0 else 0.0


## Pyyttonin runko tupsujen esteinä: [a, b, säde] luurangon avaruudessa (pyyttoni on luurangon lapsi identiteetillä).
func _snake_capsules() -> Array:
	var out := []
	var p: PackedVector3Array = snake._p
	for i in range(1, p.size()):
		var r: float = snake._radius(float(i) / float(p.size() - 1)).x * snake._k
		out.append([p[i - 1], p[i], r])
	return out
