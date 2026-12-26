extends CharacterBody3D
## Pelaaja jalan sisätiloissa. Kamera ylhäältä takaviistosta, liike maailman akseleilla; hiiriohjauksella (asetus)
## hiiri kääntää hahmoa ja liike on hahmon suuntaan.

const B := preload("res://scripts/build.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Looks := preload("res://scripts/looks.gd")
const Alusta := preload("res://scripts/alusta.gd")
const Pose := preload("res://scripts/pose.gd")

const SPEED := 4.5
const CAM_OFFSET := Vector3(0, 10, 5.5)

signal nousi  # nousi istumasta (istu)

var controls_enabled := false
var kamera := CAM_OFFSET  # kameran paikka pelaajasta; retkipaikoissa matalampi (retki_maasto.gd kamera)
var katse := 0.8  # kohta, johon kamera katsoo: korkeus pelaajan jaloista
var liike := ""  # paikallaan tehtävä liike ohjauksen ollessa poissa (tanssi); tyhjä = seisoo
var istuu := false  # istuu kalusteessa (istu); liike tai E nostaa
var _istu_t := 0.0
var _istu_alku: Array = []  # [kävelijän kiertymä, hahmon asento] ennen istumista
var _istu_kam: Array = []  # [paikka, katse] vanhemman avaruudessa: kamera laskeutuu lähelle istumisen ajaksi
var _kam_w := 0.0
var _istu_tarkka := Callable()  # asennon tarkennus, kun istuma-animaatio on ollut ruudulla (verkko paistuu)
var _istu_ruutu := 0

var _body: Node3D
var _cam: Camera3D
var _bag: Node3D
var _anim_t := 0.0
## Lattia tai maa askelten ääneen (alusta.gd AANET); sisätila asettaa.
var alusta := "wood"
const ASKELVALI := 1.3  # hölkän askel (m)
var _matka := 0.0


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	add_child(B.capsule_shape(0.3, 1.8))
	_body = Looks.make(self, Looks.player())
	Looks.add_cap(_body)
	# Kuutonen K-Marketin kassissa oikeassa kädessä (Looks.hang_bag joka ruutu).
	_bag = Looks.beer_bag()
	_bag.top_level = true
	_body.add_child(_bag)
	_bag.visible = false
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.top_level = true
	add_child(_cam)


func activate() -> void:
	controls_enabled = true
	activate_camera()


## Oma kamera takaisin (puhekameran jälkeen, main.gd _puhekamera_pois).
func activate_camera() -> void:
	_cam.current = true
	_update_camera()


func _process(delta: float) -> void:
	if _bag.visible:
		Looks.hang_bag(_body, _bag, delta)
	if istuu:
		_istu_t += delta
		if Engine.get_process_frames() >= _istu_ruutu and _istu_tarkka.is_valid():
			_istu_tarkka.call(_body)
			_istu_tarkka = Callable()
		if _istu_t > 0.8 and (Input.get_vector("left", "right", "forward", "back").length() > 0.4 or Input.is_action_just_pressed("interact")):
			nouse()


## Istuutuu kalusteeseen (V-755): istuin = istuimen pinta ja etu = kasvojen suunta huoneen avaruudessa. Kävelijä itse
## jää paikalleen, hahmo siirtyy istuimelle. tarkka(hahmo) sovittaa asennon kalusteeseen muutaman ruudun päästä (esim.
## Pose.sit); ilman sitä pakarat pintaan ja kädet reisille. kamera = [paikka, katse] huoneen avaruudessa tai tyhjä
## (yläkamera jää). Nousu: nouse(), pelaajan liike tai E.
func istu(istuin: Vector3, etu: Vector3, kamera := [], tarkka := Callable()) -> void:
	if istuu:
		return
	istuu = true
	controls_enabled = false
	velocity = Vector3.ZERO
	_istu_t = 0.0
	_istu_alku = [rotation.y, _body.transform]
	_istu_kam = kamera
	rotation.y = 0.0
	_body.play("Sitting_Idle", 0.0)
	var pinta := istuin - position
	Pose.seat(_body, etu, pinta)
	Pose.feet_to_floor(_body, -position.y, etu)
	_istu_ruutu = Engine.get_process_frames() + 4
	_istu_tarkka = tarkka if tarkka.is_valid() else func(ch: Node3D) -> void:
		Pose.pakarat_pintaan(ch, self, pinta.y)
		Pose.feet_to_floor(ch, -position.y, etu)
		Pose.hands_on_thighs(ch, self)


func nouse() -> void:
	if not istuu:
		return
	istuu = false
	_istu_tarkka = Callable()
	_body.clear_ik()
	_body.clear_overrides()
	_body.transform = _istu_alku[1]
	rotation.y = _istu_alku[0]
	_body.play("Idle", 0.25)
	controls_enabled = true
	nousi.emit()


func set_carrying(carrying: bool) -> void:
	_bag.visible = carrying


## Sisätilan lattia (Rect2:t xz-tasossa, sisätilan kehyksessä): hahmo pysyy niiden sisällä, ettei oviaukoista
## pääse kävelemään tyhjyyteen. Tyhjä = ei rajaa (ulkona).
var bounds: Array = []
const BOUND_MARGIN := 0.35  # hahmon säde


func _keep_in_bounds() -> void:
	if bounds.is_empty():
		return
	var p := Vector2(position.x, position.z)
	var best := p
	var bd := INF
	for r: Rect2 in bounds:
		var g := r.grow(-BOUND_MARGIN)
		var q := Vector2(clampf(p.x, g.position.x, g.end.x), clampf(p.y, g.position.y, g.end.y))
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			best = q
	if bd > 0.0:
		position.x = best.x
		position.z = best.y


func _physics_process(delta: float) -> void:
	_kam_w = move_toward(_kam_w, 1.0 if istuu and not _istu_kam.is_empty() else 0.0, delta * 1.1)
	if istuu:
		_update_camera()
		return
	var v := Vector2.ZERO
	if controls_enabled:
		v = Input.get_vector("left", "right", "forward", "back")
	var dir := Vector3(v.x, 0, v.y)
	var steer := controls_enabled and CamCtl.steering()
	if steer:
		# Hiiriohjaus (asetus): hiiri kääntää hahmoa, W/S eteen ja taakse katseen suuntaan, A/D sivuttain.
		rotation.y += CamCtl.yaw
		CamCtl.yaw = 0.0
		dir = (global_transform.basis * Vector3(v.x, 0, v.y)).normalized() * minf(v.length(), 1.0)
	velocity = dir * SPEED
	var ennen := position
	move_and_slide()
	_keep_in_bounds()
	_matka += Vector2(position.x - ennen.x, position.z - ennen.z).length()
	if _matka > ASKELVALI:
		_matka = 0.0
		Alusta.askel(alusta)
	global_position.y = Terrain.h(global_position.x, global_position.z)  # maaston pinnalla (sisätiloissa 0)
	if dir.length() > 0.1:
		if not steer:
			rotation.y = lerp_angle(rotation.y, B.yaw_to(dir), 1.0 - exp(-12.0 * delta))
		_body.play("Jog_Fwd", 0.15, 1.1 if v.y <= 0.0 else -0.8)
	else:
		_body.play("Idle" if liike == "" or controls_enabled else liike, 0.2)
	_update_camera()


func _update_camera() -> void:
	var p := global_position + kamera
	var k := global_position + Vector3.UP * katse
	if _kam_w > 0.0:
		var w := smoothstep(0.0, 1.0, _kam_w)
		var huone := get_parent() as Node3D
		p = p.lerp(huone.to_global(_istu_kam[0]), w)
		k = k.lerp(huone.to_global(_istu_kam[1]), w)
	_cam.global_position = p
	_cam.look_at(k, Vector3.UP)
