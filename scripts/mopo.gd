extends CharacterBody3D
## Paapelin mopo (Vaalan-matka, mopo_trip.gd): 60 km/h, moottorin pörinä kierrosten mukaan, kallistus kaarteissa
## ja takaa seuraava kamera kuten pyörällä. Pinta ja mäet tulevat Vaalan maailmasta (vaala.gd).
## Malli (build_model) on myös mökin pihalla parkissa.

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Vaala := preload("res://scripts/vaala.gd")
const Vehicles := preload("res://scripts/vehicles.gd")
const Moottori := preload("res://scripts/moottori.gd")

const MAX_SPEED := 16.7  # 60 km/h
const REVERSE_SPEED := 1.5
const ACCEL := 3.4
const BRAKE := 9.0
const DRAG := 0.9
const STEER_SPEED := 1.9
const GRAVITY := 20.0
const SLOPE := 5.0

signal crashed(reason: String)  # kännissä ojaan tai päin estettä

var speed := 0.0
var controls_enabled := true
## Humala (0…1, main.gd:n tilat): mopo vaeltaa, ohjaus laahaa ja ylireagoi, välillä tanko nykäisee. Kännissä
## ojaan tai estettä päin kovaa ajettaessa mopo kaatuu (crashed).
var drunk := 0.0
var boost := 1.0  # pervitiini: huippunopeus (main.gd PERV_MULT)
var surface := "asphalt"  # main.gd:n tilat (lepo luonnossa): mopo on aina tiellä
var fallen := false  # kaatunut: malli kyljellään
var vaala: Node3D  # vaala.gd (paikallinen kehys = mopo_trip.gd:n kehys)
## Testien autopilotti (tools/testit/vaala_ajo.gd): x = kaasu (-1…1), y = ohjaus (+ = vasen) näppäinten sijaan.
var autopilot := Vector2.INF

var _visual: Node3D
var _rider: Node3D
var _cam: Camera3D
var _cam_ready := false
var _lean := 0.0
var _wheels: Array[Node3D] = []
var _engine: AudioStreamPlayer
var _bump_t := 0.0
var _code := Vaala.ROAD
var _sway_t := 0.0
var _steer_lag := 0.0
var _yank := 0.0
var _yank_t := 4.0
var _wobble := 0.0  # horjunta ojassa kännissä; 1 = kaatuu
var blink := 0.0  # silmät kiinni 0..1 kovassa humalassa (main.gd pimentää kuvan, humala_fx.gd)
var _blink_t := 0.0
var _blink_cd := 12.0
var _blink_steer := 0.0
var _throttle_in := 0.0
var _brake_hold := 0.0
## Kaapattu auto (rikos/autovarkaus.gd): sama solmu autotilassa kuten player_bike.gd set_car. Mopo ja kuski piiloon,
## auton malli näkyviin, laatikkomuoto 1,8 × 1,4 × 4,2 ja huippunopeus car_max. Pysyy ajoalueella (_keep_on_road, drivable); mopo ajaa myös maastossa.
const CAR_ACCEL := 6.0
const CAR_HIT := 9.0
signal car_crashed  # autolla kovaa päin estettä
var car := false
var car_max := 25.0
var _car: Node3D
var _car_wheels: Array[Node3D] = []
var _cap_shape: CollisionShape3D
var _box_shape: CollisionShape3D


func _ready() -> void:
	collision_mask |= 16
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	_cap_shape = cs
	_box_shape = B.box_shape(Vector3(1.8, 1.4, 4.2), Vector3(0, 0.85, 0))
	_box_shape.disabled = true
	add_child(_box_shape)
	_visual = Node3D.new()
	add_child(_visual)
	_wheels = build_model(_visual)
	_rider = make_rider(_visual)
	CamCtl.mark_own_body(_rider)
	_cam = Camera3D.new()
	_cam.fov = 72.0
	_cam.far = 1600.0
	_cam.top_level = true
	add_child(_cam)
	_engine = Moottori.soitin(self, "mopo", -12.0)
	_engine.play()


## Samat kutsut kuin pyörällä ja jalan (main.gd:n player-logiikka): kumossa = tainnoksissa, kaljat tarakalla.
func is_stunned() -> bool:
	return fallen


func set_carrying(_on: bool) -> void:
	pass


func activate_camera() -> void:
	_cam.current = true
	_cam_ready = false


## Getaway-video (#77, rikos/getaway.gd): VHS-C-videokamera teipattuna peltitelineeseen ohjaustangon keskelle,
## objektiivi eteen (-Z). Punainen REC-valo palaa, kun rec = true.
var _kamera: Node3D
var _rec_valo: MeshInstance3D
var _valeasu: Array = []


func set_kamera(on: bool, rec := false) -> void:
	if on and _kamera == null:
		_kamera = Node3D.new()
		var black := Color(0.08, 0.08, 0.09)
		var grey := Color(0.42, 0.42, 0.44)
		B.mesh(_kamera, B.boxm(Vector3(0.05, 0.012, 0.16)), Vector3(0, -0.035, 0.0), grey)  # peltiteline
		B.mesh(_kamera, B.boxm(Vector3(0.09, 0.1, 0.17)), Vector3(0, 0.02, 0.0), black)  # runko
		B.mesh(_kamera, B.boxm(Vector3(0.092, 0.03, 0.06)), Vector3(0, 0.02, 0.03), Color(0.6, 0.6, 0.6))  # jeesusteippi
		B.mesh(_kamera, B.cyl(0.032, 0.035, 0.07, 14), Vector3(0, 0.025, -0.11), black, Vector3(90, 0, 0))  # objektiivi
		B.mesh(_kamera, B.cyl(0.024, 0.024, 0.004, 14), Vector3(0, 0.025, -0.147), Color(0.15, 0.2, 0.35), Vector3(90, 0, 0))  # linssi
		B.mesh(_kamera, B.boxm(Vector3(0.03, 0.03, 0.05)), Vector3(0.0, 0.085, 0.04), black)  # etsin
		_rec_valo = B.mesh(_kamera, B.sphere(0.008, 6), Vector3(0.03, 0.06, -0.08), Color(0.3, 0.05, 0.05))
		_kamera.position = Vector3(0, 1.1, -0.47)
		_visual.add_child(_kamera)
	elif not on and _kamera != null:
		_kamera.queue_free()
		_kamera = null
	if _kamera != null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1, 0.1, 0.1) if rec else Color(0.3, 0.05, 0.05)
		if rec:
			m.emission_enabled = true
			m.emission = Color(1, 0.1, 0.1)
			m.emission_energy_multiplier = 3.0
		_rec_valo.material_override = m


func has_kamera() -> bool:
	return _kamera != null


## Kuskille valeasu (Looks.add_valeasu): pilottilasit ja tekoviikset.
func set_valeasu(on: bool) -> void:
	for n: Node in _valeasu:
		if is_instance_valid(n):
			n.queue_free()
	_valeasu.clear()
	if on:
		_valeasu = Looks.add_valeasu(_rider)


## Jalan noustessa kuski pois selästä (mopo jää parkkiin tyhjänä), selkään noustessa takaisin.
func set_rider_visible(v: bool) -> void:
	_rider.visible = v and not car
	if _passenger != null:
		_passenger.visible = v


## Kyytiläinen satulan takaosassa (Santtu lavalle): sama ajoasento, kädet kuskin vyötäröllä. Tyhjä look = pois.
var _passenger: Node3D
var _passenger_look := {}  # kyytiläinen siirtyy kaapatun auton etupenkille (set_car)


## lift/back: istuma-asennon siirto ylös ja taakse (m) isompirintaiselle kyytiläiselle (Helena), oletus ennallaan.
func set_passenger(look: Dictionary, lift := 0.0, back := 0.0) -> void:
	_passenger_look = look
	if _passenger != null:
		_passenger.queue_free()
		_passenger = null
	if look.is_empty():
		return
	_passenger = make_passenger(_visual, look, lift, back)


## Kyytiläinen satulan takaosaan (myös välianimaation mopo).
static func make_passenger(parent: Node3D, look: Dictionary, lift := 0.0, back := 0.0) -> Node3D:
	var ps := Looks.make(parent, look)
	ps.play("Driving", 0.0)
	ps.anim.advance(0.01)
	ps.position = Vector3(0, 0.84 + 0.1 + lift, 0.58 + back) - ps.bone_position("pelvis")
	ps.set_override("spine_01", Vector3.RIGHT, -0.1)
	var inv := ps.transform.affine_inverse()
	for side in [["_l", -1.0], ["_r", 1.0]]:
		var s: float = side[1]
		ps.set_ik("arm" + side[0], "upperarm" + side[0], "lowerarm" + side[0], "hand" + side[0],
			inv * Vector3(0.2 * s, 1.15, 0.3), inv * Vector3(0.5 * s, 1.2, 0.5))
		ps.set_ik("leg" + side[0], "thigh" + side[0], "calf" + side[0], "foot" + side[0],
			inv * Vector3(0.24 * s, 0.4, 0.45), inv * Vector3(0.24 * s, 0.9, -0.1))
	return ps


## Autotila päälle (väri, pakettiauto) tai pois (mopo ja kuski takaisin).
## kilpi: oman auton rekisterikilpi (oma_auto.gd); "" = malli arpoo (kaapattu liikenneauto).
func set_car(on: bool, color := Color.WHITE, van := false, malli := "saab", kilpi := "") -> void:
	car = on
	speed = 0.0
	if _car != null:
		_car.queue_free()
		_car = null
		_car_wheels.clear()
	if on:
		_car = Node3D.new()
		add_child(_car)
		_car_wheels = Vehicles.van(_car, color) if van else Vehicles.henkiloauto(_car, malli, color, kilpi)  # sama malli kuin kaapattu liikenneauto
		var istuin := "hiace" if van else malli
		var kuski := Vehicles.kuski(_car, istuin, Looks.player())  # pelaajan hahmo ratissa
		if kuski != null:
			Looks.add_cap(kuski)
		if not _passenger_look.is_empty() and kuski != null:  # kyytiläinen etupenkille
			var kyyti := Looks.make(_car, _passenger_look)
			kyyti.play("Sitting_Idle", 0.0)
			Vehicles.istuta(kyyti, "volvo" if istuin == "volvo_farmari" else istuin, "etu")
	_visual.visible = not on
	Moottori.vaihda(_engine, "auto" if on else "mopo")
	_cap_shape.disabled = on
	_box_shape.disabled = not on
	fallen = false


func set_engine(on: bool) -> void:
	if on and not _engine.playing:
		_engine.play()
	elif not on:
		_engine.stop()


## 70-luvun mopo: punainen runko ja tankki, musta satula, kromilokasuojat, pyöreä ajovalo, tavarateline.
## Palauttaa pyörien kääntöpisteet (pyörivät ajettaessa).
static func build_model(parent: Node3D) -> Array[Node3D]:
	var red := Color(0.72, 0.08, 0.06)
	var black := Color(0.05, 0.05, 0.05)
	var chrome := Color(0.8, 0.8, 0.82)
	var wheels: Array[Node3D] = []
	for z in [-0.58, 0.6]:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.3, z)
		parent.add_child(pivot)
		var tire := TorusMesh.new()
		tire.inner_radius = 0.2
		tire.outer_radius = 0.3
		tire.rings = 18
		tire.ring_segments = 8
		B.mesh(pivot, tire, Vector3.ZERO, black, Vector3(0, 0, 90))
		B.mesh(pivot, B.cyl(0.19, 0.19, 0.05, 14), Vector3.ZERO, chrome, Vector3(0, 0, 90))
		B.mesh(parent, B.boxm(Vector3(0.12, 0.03, 0.5)), Vector3(0, 0.63, z + (0.05 if z > 0 else -0.05)), chrome)
		wheels.append(pivot)
	# Runko: putki etuhaarukasta satulan alle ja moottori keskellä.
	B.tube(parent, Vector3(0, 1.0, -0.5), Vector3(0, 0.3, -0.58), 0.03, chrome)
	B.tube(parent, Vector3(0, 0.95, -0.46), Vector3(0, 0.45, 0.05), 0.04, red)
	B.tube(parent, Vector3(0, 0.45, 0.05), Vector3(0, 0.3, 0.6), 0.035, red)
	B.mesh(parent, B.boxm(Vector3(0.24, 0.26, 0.36)), Vector3(0, 0.38, 0.05), Color(0.25, 0.25, 0.27))
	B.mesh(parent, B.cyl(0.09, 0.09, 0.24, 10), Vector3(0.0, 0.38, -0.1), Color(0.55, 0.55, 0.57), Vector3(0, 0, 90))
	B.tube(parent, Vector3(0.1, 0.32, 0.1), Vector3(0.12, 0.3, 0.75), 0.035, chrome)  # pakoputki
	B.mesh(parent, B.boxm(Vector3(0.22, 0.2, 0.42)), Vector3(0, 0.78, -0.2), red)  # tankki
	# Satula: pehmuste painuu istujan alla ja reidet kiertävät sen reunat (Asento.solids ohittaa, meta "pehmea").
	B.mesh(parent, B.boxm(Vector3(0.24, 0.1, 0.5)), Vector3(0, 0.84, 0.25), black).set_meta("pehmea", true)
	B.mesh(parent, B.boxm(Vector3(0.3, 0.03, 0.34)), Vector3(0, 0.82, 0.62), chrome)  # tavarateline
	B.mesh(parent, B.boxm(Vector3(0.26, 0.24, 0.1)), Vector3(0, 0.72, 0.52), red)
	# Ohjaustanko, peilit ja ajovalo.
	B.tube(parent, Vector3(-0.32, 1.08, -0.46), Vector3(0.32, 1.08, -0.46), 0.018, chrome)
	for gx in [-0.3, 0.3]:
		B.tube(parent, Vector3(gx - 0.05, 1.08, -0.46), Vector3(gx + 0.05, 1.08, -0.46), 0.028, black)
		B.tube(parent, Vector3(gx * 0.8, 1.08, -0.46), Vector3(gx * 0.9, 1.3, -0.5), 0.01, chrome)
		B.mesh(parent, B.cyl(0.05, 0.05, 0.02, 10), Vector3(gx * 0.9, 1.32, -0.5), chrome, Vector3(90, 0, 0))
	B.mesh(parent, B.cyl(0.09, 0.1, 0.12, 14), Vector3(0, 0.95, -0.6), chrome, Vector3(90, 0, 0))
	B.mesh(parent, B.cyl(0.075, 0.075, 0.02, 14), Vector3(0, 0.95, -0.665), Color(1.0, 0.95, 0.75), Vector3(90, 0, 0))
	B.mesh(parent, B.boxm(Vector3(0.08, 0.05, 0.02)), Vector3(0, 0.72, 0.8), Color(0.8, 0.05, 0.05))  # takavalo
	var plate := B.mesh(parent, B.boxm(Vector3(0.16, 0.1, 0.01)), Vector3(0, 0.6, 0.82), Color(0.95, 0.95, 0.95))
	B.label(plate, "V12", Vector3(0, 0, 0.01), 18, Color.BLACK)
	return wheels


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	var braking := false
	if controls_enabled:
		throttle = Input.get_axis("back", "forward")
		steer = clampf(Input.get_axis("right", "left") + CamCtl.vehicle_steer(speed), -1.0, 1.0)
		braking = Input.is_action_pressed("brake")
		if Input.is_action_just_pressed("bell"):
			if car:
				Sfx.play("torvi", -4.0)
			else:
				Sfx.play("horn", -8.0, 1.8)  # mopon piippari
	if controls_enabled and drunk > 0.0 and autopilot == Vector2.INF:
		var dl := _drunk_inputs(throttle, steer, braking, delta)
		throttle = dl.x
		steer = dl.y
		braking = dl.z > 0.5
	else:
		blink = 0.0
	if autopilot != Vector2.INF:
		throttle = autopilot.x
		steer = autopilot.y
		braking = false
	var surf: Dictionary = {"speed": 1.0, "bump": 0.0}
	if vaala != null:
		_code = vaala.drive_code(position)
		surf = Vaala.SURF.get(_code, surf)
	# Mäet: nousu hidastaa, lasku kiihdyttää. Kaltevuus pinnasta, jolla mopo ajaa (sillan kansi, alikulku), ei
	# maastosta sen alla: sillalla joen pohja nousi rantaan ja mopo valui kannella taaksepäin.
	var fwd := -global_transform.basis.z
	var grade := 0.0
	if is_on_floor():
		var n := get_floor_normal()
		grade = -(n.x * fwd.x + n.z * fwd.z) / maxf(n.y, 0.3)
	elif vaala != null:
		grade = (vaala.h(position.x + fwd.x, position.z + fwd.z) - vaala.h(position.x - fwd.x, position.z - fwd.z)) / 2.0
	var max_s: float = MAX_SPEED * boost * surf.speed * clampf(1.0 - grade * 2.5, 0.6, 1.2)
	if car:
		max_s = car_max * lerpf(1.0, surf.speed, 0.5) * clampf(1.0 - grade * 1.5, 0.7, 1.15)
	if throttle > 0.0:
		speed = move_toward(speed, max_s, (CAR_ACCEL if car else ACCEL) * throttle * delta)
	elif throttle < 0.0:
		speed = move_toward(speed, 0.0 if speed > 0.1 else -REVERSE_SPEED, (BRAKE if speed > 0.1 else ACCEL) * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)
	if braking:
		speed = move_toward(speed, 0.0, BRAKE * delta)
	speed -= SLOPE * grade * delta
	if speed > max_s:
		speed = move_toward(speed, max_s, 4.0 * delta)
	if drunk > 0.0 and controls_enabled:
		steer = _drunk_steer(steer, delta)
	var steer_factor := clampf(absf(speed) / 3.0, 0.0, 1.0) * lerpf(1.0, 0.6, clampf(absf(speed) / MAX_SPEED, 0.0, 1.0))
	if _curb > 0.4 and absf(speed) < 2.0 and throttle != 0.0:
		steer_factor = maxf(steer_factor, 0.5)  # reunaa vasten pysähtynyt mopo kääntyy paikallaan (tanko käsin)
	var heading0 := rotation.y
	rotation.y += steer * STEER_SPEED * steer_factor * (signf(speed) if absf(speed) > 0.05 else signf(throttle)) * delta
	if controls_enabled:
		CamCtl.turned(rotation.y - heading0)
	fwd = -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	_keep_on_road(delta, throttle)
	var was := speed
	move_and_slide()
	speed = Vector2(velocity.x, velocity.z).dot(Vector2(fwd.x, fwd.z))
	if car:
		if absf(was) > CAR_HIT and absf(speed) < absf(was) * 0.5 and is_on_wall():
			Sfx.play("punch_heavy", -2.0, 0.7)
			car_crashed.emit()
	elif drunk > 0.0 and controls_enabled:
		_drunk_crash(was, delta)
	_lean = lerpf(_lean, 0.0 if car else steer * steer_factor * 0.4, 1.0 - exp(-5.0 * delta))
	if fallen:
		_visual.rotation.z = lerpf(_visual.rotation.z, 1.35, 1.0 - exp(-10.0 * delta))  # kyljellään
	else:
		_visual.rotation.z = _lean + sin(_sway_t * 2.3) * 0.1 * clampf(drunk * DRUNK_GAIN, 0.0, 1.0)
	_bump_t += delta * absf(speed)
	var bump: float = surf.bump * clampf(absf(speed) / 5.0, 0.0, 1.0) * sin(_bump_t * 3.3) * sin(_bump_t * 1.9)
	_visual.position.y = lerpf(_visual.position.y, bump, 1.0 - exp(-14.0 * delta))
	for w in _wheels:
		w.rotation.x -= speed * delta / 0.3
	for w in _car_wheels:
		w.rotation.x -= speed * delta / 0.34
	_pose_rider()
	var k := clampf(absf(speed) / (car_max if car else MAX_SPEED), 0.0, 1.0)
	Moottori.aja(_engine, speed, maxf(throttle, 0.0), delta)
	_engine.volume_db = move_toward(_engine.volume_db, lerpf(-14.0, -5.0, maxf(k, 0.6 if throttle > 0.0 else 0.0)), 24.0 * delta)
	var eye: Vector3 = _rider.to_global(_rider.bone_position("Head")) + Vector3.UP * 0.1
	# Kännissä kuva huojuu (katse keinuu hitaasti sivulta toiselle).
	var dd := clampf(drunk * DRUNK_GAIN, 0.0, 1.0)
	var sway := Vector3(sin(_sway_t * 0.9), sin(_sway_t * 0.55 + 0.7) * 0.4, 0.0) * dd * 0.9
	if car:
		eye = global_position + Vector3.UP * 1.6
	CamCtl.update_camera(_cam, self, eye, 8.5 if car else 5.2, 3.4 if car else 2.4, absf(speed) > 1.0, delta, not _cam_ready, sway)
	_cam_ready = true


## Mopo ajaa teillä ja maastossa (vaala.gd maasto_ok: metsä, pelto, suo ja pihat; vauhti pinnan mukaan, SURF), mutta
## ei veteen, rakennuksiin, pieniin esteisiin eikä lavan aidatulle pihalle. Auto pysyy ajoalueella (drivable). Jos
## etupyörän edessä on kielletty kohta, mopo liukuu reunaa pitkin kuin reunakiveä vasten (lähin ajettava suunta,
## vauhti hidastuu kulman mukaan), ja suoraan päin se pysähtyy. Kielletyltä alueelta (esim. pysäköity mopo) pääsee
## pois hitaasti mihin suuntaan tahansa.
const OFFROAD_CREEP := 2.5
const CURB_CREEP := 1.2  # kaasulla reunaa vasten liu'utaan vähintään tätä vauhtia (ei juututa mutkan taskuun)
var _curb := 0.0  # viimeisimmän reunaosuman kulma (rad), kännikaatumiseen


func _ajettava(x: float, z: float) -> bool:
	return vaala.maasto_ok(x, z) if not car and vaala.has_method("maasto_ok") else vaala.drivable(x, z)


func _keep_on_road(delta: float, throttle: float) -> void:
	_curb = 0.0
	if vaala == null or not vaala.has_method("drivable"):
		return
	var v := Vector2(velocity.x, velocity.z)
	var sp := v.length()
	if sp < 0.05:
		if throttle <= 0.0:
			return
		var f := -global_transform.basis.z
		v = Vector2(f.x, f.z) * 0.05  # kaasu pohjassa paikallaan reunaa vasten: haetaan liukusuunta
		sp = 0.05
	var p := Vector2(position.x, position.z)
	if not _ajettava(p.x, p.y):
		if sp > OFFROAD_CREEP:
			velocity.x *= OFFROAD_CREEP / sp
			velocity.z *= OFFROAD_CREEP / sp
			speed = clampf(speed, -OFFROAD_CREEP, OFFROAD_CREEP)
		return
	var dir := v / sp
	var reach := 1.0 + sp * delta
	for a: float in [0.0, 0.2, -0.2, 0.45, -0.45, 0.75, -0.75, 1.1, -1.1, 1.45, -1.45]:
		var d := dir.rotated(a)
		var q := p + d * reach
		if _ajettava(q.x, q.y):
			if a != 0.0:
				var k := sp * cos(a)
				if throttle > 0.0:
					k = maxf(k, CURB_CREEP)
				velocity.x = d.x * k
				velocity.z = d.y * k
				_curb = absf(a)
			return
	velocity.x = 0.0
	velocity.z = 0.0
	_curb = PI / 2.0


## Kännissä ohjaus: tanko vaeltaa itsestään (hidas huojunta), käsi reagoi viiveellä ja liian rajusti, ja
## muutaman sekunnin välein tanko nykäisee sivulle. Mitä kovempi humala ja vauhti, sitä pahempi. Jo parin
## kaljan humala (DRUNK_GAIN) tuntuu selvästi.
const DRUNK_GAIN := 1.45


func _drunk_steer(steer: float, delta: float) -> float:
	_sway_t += delta
	var d := clampf(drunk * DRUNK_GAIN, 0.0, 1.0)
	var fast := clampf(absf(speed) / MAX_SPEED, 0.0, 1.0)
	_steer_lag = lerpf(_steer_lag, steer * (1.0 + 1.0 * d), 1.0 - exp(-lerpf(20.0, 2.0, d) * delta))
	_yank_t -= delta
	if _yank_t <= 0.0:
		_yank_t = randf_range(1.6, 5.0) / (0.4 + d)
		_yank = randf_range(0.7, 1.35) * (1.0 if randf() < 0.5 else -1.0) * d
	_yank = move_toward(_yank, 0.0, 2.2 * delta)
	var drift := (sin(_sway_t * 0.63) * 0.6 + sin(_sway_t * 1.71 + 1.3) * 0.4) * d * (0.5 + 0.75 * fast)
	# Kaasukäsi lipsuu: vauhti nykii hieman.
	speed += sin(_sway_t * 2.9) * d * 0.8 * delta * fast
	return clampf(_steer_lag + drift + _yank, -1.6, 1.6)


## Kännissä kaasu ja jarru reagoivat viiveellä (jarru vasta hetken painettuna), ja yli BLINK_FROM humalassa
## silmät painuvat välillä hetkeksi kiinni: kuva pimenee (blink) ja tanko jää siihen asentoon, jossa se oli.
## Palauttaa (kaasu, ohjaus, jarru 0/1).
const BLINK_FROM := 0.6


func _drunk_inputs(throttle: float, steer: float, braking: bool, delta: float) -> Vector3:
	var d := clampf(drunk * DRUNK_GAIN, 0.0, 1.0)
	_throttle_in = lerpf(_throttle_in, throttle, 1.0 - exp(-lerpf(20.0, 2.5, d) * delta))
	_brake_hold = _brake_hold + delta if braking else 0.0
	braking = braking and _brake_hold >= 0.45 * d
	blink = 0.0
	if drunk > BLINK_FROM:
		_blink_cd -= delta * drunk
		if _blink_cd <= 0.0 and _blink_t <= 0.0 and absf(speed) > 3.0:
			_blink_cd = randf_range(6.0, 14.0)
			_blink_t = randf_range(0.8, 1.4)
			_blink_steer = steer
		if _blink_t > 0.0:
			_blink_t -= delta
			blink = clampf(minf(_blink_t, 0.25) / 0.25, 0.0, 1.0) * 0.92
			steer = _blink_steer
	return Vector3(_throttle_in, steer, 1.0 if braking else 0.0)


## Kännissä kaatuminen: tien reunaan jyrkässä kulmassa tai päin estettä (kaide, talo, puomi) kovaa ajettaessa
## mopo kaatuu heti, ja pehmeällä (metsä, pelto, suo, vesi) horjunta kasvaa vauhdin mukaan.
func _drunk_crash(was: float, delta: float) -> void:
	# Kovassa humalassa (yli 0,8) kaatuu herkemmin: hiljempaa päin estettä ja reunaan, ja oja horjuttaa tuplasti.
	var hard := drunk > 0.8
	if absf(was) > (3.5 if hard else 5.0) and absf(speed) < absf(was) * 0.4 and is_on_wall():
		crashed.emit("wall")
		return
	# Reunaan kovaa ja jyrkässä kulmassa: ojaan.
	if _curb > 0.6 and absf(was) > (4.5 if hard else 6.0):
		crashed.emit("ditch")
		return
	var soft := _code in [Vaala.FOREST, Vaala.FIELD, Vaala.BOG, Vaala.WATER]
	if soft and absf(speed) > 3.0:
		_wobble += delta * clampf(drunk * DRUNK_GAIN, 0.0, 1.0) * absf(speed) / 3.5 * (2.0 if hard else 1.0)
	else:
		_wobble = move_toward(_wobble, 0.0, delta)
	if _wobble >= 1.0:
		_wobble = 0.0
		crashed.emit("ditch")


func reset_drunk() -> void:
	fallen = false
	blink = 0.0
	_blink_t = 0.0
	_wobble = 0.0
	_yank = 0.0
	_steer_lag = 0.0


## Kuski satulaan (pelaajan hahmo ja lippis, ajoasento); myös välianimaatioiden mopo (cutscene.gd mopo_ride).
static func make_rider(parent: Node3D, look := {}) -> Node3D:
	var rider := Looks.make(parent, Looks.player() if look.is_empty() else look)
	Looks.add_cap(rider)
	rider.play("Driving", 0.0)
	rider.anim.advance(0.01)
	var seat := Vector3(0, 0.82, 0.25)
	rider.position = seat + Vector3(0, 0.1, 0.0) - rider.bone_position("pelvis")
	rider.set_override("spine_01", Vector3.RIGHT, -0.15)
	return rider


func _pose_rider() -> void:
	pose_rider(_rider)


## Kädet tangolle ja jalat jalkatapeille (IK kuten pyörällä).
static func pose_rider(_rider: Node3D) -> void:
	var inv := _rider.transform.affine_inverse()
	for side in [["_l", -1.0], ["_r", 1.0]]:
		var s: float = side[1]
		_rider.set_ik("arm" + side[0], "upperarm" + side[0], "lowerarm" + side[0], "hand" + side[0],
			inv * Vector3(0.3 * s, 1.1, -0.44), inv * Vector3(0.55 * s, 1.2, 0.0))
		_rider.set_ik("leg" + side[0], "thigh" + side[0], "calf" + side[0], "foot" + side[0],
			inv * Vector3(0.2 * s, 0.35, -0.05), inv * Vector3(0.42 * s, 0.9, -0.6))  # polvet ulos tankin sivuille (V-23)
