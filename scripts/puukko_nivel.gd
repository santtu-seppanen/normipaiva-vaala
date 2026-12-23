extends Node3D
## Vyöstä riippuva puukontuppi (porukan_asu.gd): tuppi riippuu lenkistään painovoiman suuntaan, vaikka lantio kallistuu (nojaa
## eteen). Kun reisi nousee (istuu, kyykkii), penkki ja reisi työntävät tuppea vähän taakse. Kävellessä se heilahtaa hieman.

const ISTUESSA := 0.62  # rad: tupen kallistus taakse pystystä istuessa

var _sk: Skeleton3D
var _reisi := -1
var _lantio := -1
var _lepo := Basis.IDENTITY
var _alku := Basis.IDENTITY
var _akseli := Vector3.RIGHT
var _kulma := 0.0


func alusta(c: Node3D) -> void:
	_sk = c.skeleton
	_reisi = _sk.find_bone("thigh_r")
	_lantio = _sk.find_bone("pelvis")
	_lepo = _sk.get_bone_global_rest(_lantio).basis.inverse() * _sk.get_bone_global_rest(_reisi).basis
	_alku = basis
	# Kiertoakseli on hahmon sivuakseli (rungon verkon X) lantion kehyksessä.
	_akseli = (_sk.get_bone_global_rest(_lantio).basis.inverse() * (c.body_mi as MeshInstance3D).transform.basis * Vector3.RIGHT).normalized()


func _process(delta: float) -> void:
	if _sk == null or not is_visible_in_tree():
		return
	var nyt := _sk.get_bone_global_pose(_lantio).basis.orthonormalized().inverse() * _sk.get_bone_global_pose(_reisi).basis.orthonormalized()
	var ero := (nyt * _lepo.orthonormalized().inverse()).get_rotation_quaternion()
	var nosto := 2.0 * atan2(Vector3(ero.x, ero.y, ero.z).dot(_akseli), ero.w)  # reiden kierto sivuakselin ympäri: eteen = negatiivinen
	nosto = -wrapf(nosto, -PI, PI)
	# Kulma, jolla tuppi on pystyssä maailmassa: tupen ja alasuunnan ero sivuakselin ympäri lantion kehyksessä.
	var alas := (_sk.global_basis.orthonormalized() * _sk.get_bone_global_pose(_lantio).basis.orthonormalized()).inverse() * Vector3.DOWN
	var tuppi := _alku.orthonormalized() * Vector3.DOWN
	var riippuu := (tuppi - _akseli * tuppi.dot(_akseli)).signed_angle_to(alas - _akseli * alas.dot(_akseli), _akseli)
	var tavoite := clampf(riippuu + clampf(nosto * 0.2, -0.1, 0.1) + ISTUESSA * smoothstep(0.75, 1.35, nosto), -0.12, 1.35)
	_kulma = lerpf(_kulma, tavoite, 1.0 - exp(-delta * 9.0))
	basis = Basis(_akseli, _kulma) * _alku
