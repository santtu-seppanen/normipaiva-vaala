extends Node
## Käärmetanssi Titty Twisterin lavalla (kajaani_baari_interior.gd, docs/pelin-sisalto.md): tanssija pitää pyyttonia
## (pyyttoni.gd) harteillaan ja käsivarsillaan ja tanssii hitaasti: lantio kiertää kahdeksikkoa ja yläkroppa kiertyy
## vastaan, kädet vaihtavat asentoa POSE_T:n välein: (A) käsivarret sivuilla, käärmeen pää nousee oikean käden edestä
## yleisöön päin; (B) vasen käsi pään yllä ja oikea kasvojen edessä, käärmeen pää katsoo tanssijaa. Kädet IK:lla,
## lantio ja selkä ohituksilla. Hahmon avaruus: eteen -Z (B.yaw_to), oikea käsi +X.
## dancing = false (amatööri-illan esitys): tanssija seisoo käärme harteilla.

const Pyyttoni := preload("res://scripts/pyyttoni.gd")
const POSE_T := 7.0  # s asennosta toiseen
const HIP_T := 3.2  # s lantion kahdeksikko

var ch: Node3D
var snake: MeshInstance3D
var dancing := true
var _t := 0.0
var _sh_l := Vector3.ZERO
var _sh_r := Vector3.ZERO
var _head := Vector3.ZERO
var _side_r := Vector3.RIGHT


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


## Asennon paino 0 = A, 1 = B (pehmeä siirtymä, asento pysyy hetken).
func pose_w() -> float:
	if not dancing:
		return 0.0
	var c := fmod(_t, POSE_T * 2.0) / POSE_T  # 0..2
	return smoothstep(0.55, 1.0, c) if c < 1.0 else 1.0 - smoothstep(1.55, 2.0, c)


func _process(delta: float) -> void:
	if ch == null or ch.skeleton == null:
		return
	_t += delta
	var F := Vector3(0, 0, -1)
	var U := Vector3.UP
	var sr := _side_r
	var sl := -_side_r
	var k := 1.0 if dancing else 0.25
	# Lantio kahdeksikkoa, yläkroppa vastaan, pää seuraa.
	var w := TAU / HIP_T
	var hx := sin(_t * w)
	var hz := sin(_t * w * 2.0)
	ch.set_override("pelvis", (F * 0.12 * hx + sr * 0.06 * hz).normalized() if k > 0.0 else F, (0.14 * absf(hx) + 0.03) * k)
	ch.set_override("spine_02", U, 0.18 * sin(_t * w * 0.5) * k)
	ch.set_override("spine_01", F, -0.08 * hx * k)
	var b := pose_w()
	# Kädet: A sivuilla (käärme käsivarsilla), B vasen ylhäällä ja oikea kasvojen edessä.
	var la := _sh_l + sl * 0.46 + F * 0.2 - U * 0.14
	var lb := _head + U * 0.3 + sl * 0.1 + F * 0.06
	var ra := _sh_r + sr * 0.38 + F * 0.28 - U * 0.1
	var rb := _head + F * 0.34 + sr * 0.16 - U * 0.22  # leuan alla sivussa: kasvot jäävät näkyviin
	var sway := Vector3(0.03 * sin(_t * 1.1), 0.02 * sin(_t * 0.7), 0.0) * k
	var lt := la.lerp(lb, b) + sway
	var rt := ra.lerp(rb, b) - sway
	var lpole := lt + sl * 0.5 - U * lerpf(0.4, 0.0, b) + U * lerpf(0.0, 0.2, b) + F * 0.1
	var rpole := rt + sr * 0.4 - U * 0.4 - F * 0.1
	ch.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", lt, lpole)
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", rt, rpole)
	ch.set_open_hand("_l", 0.6)
	ch.set_open_hand("_r", 0.6)
	# Käärmeen pää: A yleisöön päin oikean käden yllä, B tanssijan kasvojen edessä.
	var ha := rt + F * 0.22 + U * 0.2 + sr * 0.04
	var hb := _head + F * 0.3 + U * 0.0 + sr * 0.26
	var hp := ha.lerp(hb, b) + Vector3(0.05 * sin(_t * 1.3), 0.03 * sin(_t * 0.9 + 1.0), 0.02 * sin(_t * 0.6))
	# Katse: A yleisöön (heiluen puolelta toiselle), B tanssijan kasvoihin.
	var look_a := (F + sr * 0.35 * sin(_t * 0.8)).normalized()
	var look_b := ((_head + F * 0.05) - hp) * Vector3(1, 0, 1)
	var look := look_a.slerp(look_b.normalized() if look_b.length() > 0.01 else F, b)
	var to_sk: Transform3D = (ch.model.transform * ch.skeleton.transform).affine_inverse()
	snake.head_target = to_sk * hp
	snake.head_look = (to_sk.basis * look).normalized()
