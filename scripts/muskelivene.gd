extends Node3D
## Muskelivene Oulujärvelle: punavalkoinen nopea moottorivene ja sillä ajo. W/S kaasu, A/D ohjaus, E laiturille
## ja pois. Vene liikkuu vain siellä, missä vaala.boat_free(x, z) on tosi (esilaskettu venemaski), ja y tulee
## vaala.water_y(x, z):stä. Oma kamera kuten fish_game.gd. Vaala-kehyksen lapsi: koordinaatit ovat Vaalan.
## build(parent) rakentaa pelkän veneen (myös parkissa olevaksi): keula -Z, vesiraja y = 0.
## finished(pos): vene on takaisin parkissa (start), pos on parkin paikka.

signal finished(pos: Vector3)

const B := preload("res://scripts/build.gd")
const Malli := preload("res://scripts/muskelivene_malli.gd")
const Moottori := preload("res://scripts/moottori.gd")

const L := 7.0              # rungon pituus
const W := 2.4              # leveys
const MAX_SPEED := 17.0     # n. 60 km/h
const REVERSE_SPEED := 3.0
const ACCEL := 6.0
const DRAG := 2.2
const TURN := 0.75

var vaala: Object
var drunk := 0.0
var _yank := 0.0
var _yank_t := 4.0
var start := Transform3D.IDENTITY
var berths: Array[Transform3D] = []  # kaikki laiturit (myös lähtölaituri): E-laituroituminen mihin tahansa; tyhjä = vain start
var docked := -1                     # finished-hetkellä laiturin indeksi berths-listassa

var _parts := {}
var _boat: Node3D
var _cam: Camera3D
var _cam_p := Vector3.ZERO  # kameran paikka veneen takana ilman hiiren kiertoa
var _fps_ennen := false  # CamCtl.fps ennen venettä
var _pos := Vector3.ZERO
var _yaw := 0.0
var _speed := 0.0
var _turn_v := 0.0
var _pitch := 0.0
var _roll := 0.0
var _t := 0.0
var _shake := 0.0
var _bump_cd := 0.0
var _blocked_t := 0.0
var _hist: Array = []
var _hist_t := 0.0
var _slide_t := 0.0  # alun liuku: paikka on laiturien väliin jäävä tasku, josta ei käännytä ulos
var _state := "drive"       # drive | dock
var _engine: AudioStreamPlayer
var _ui: CanvasLayer
var _hint: Control
var _msg: Label
var _spd_label: Label
var _msg_t := 0.0
var _splash_t := 0.0
var _ratti := 0.0   # ratin kulma (rad)
var _kaasu := 0.0   # kaasuvipu -1…1


func _ready() -> void:
	if berths.is_empty():
		berths = [start]
	_boat = Node3D.new()
	add_child(_boat)
	_parts = build(_boat, true)
	_yaw = start.basis.get_euler().y
	_pos = start.origin
	_pos.y = _wy(_pos.x, _pos.z)
	_hist.append([_pos, _yaw])
	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.far = 1500.0
	add_child(_cam)
	_cam.current = true
	# Starttimoottori ja V8 käyntiin; tyhjäkäynti häivytetään sen alta esiin.
	Sfx.play("muskelivene_kaynnistys", -2.0)
	_engine = Moottori.soitin(self, "vene", -30.0)
	_engine.play()
	create_tween().tween_property(_engine, "volume_db", -4.0, 1.2).set_delay(0.8)
	_build_ui()
	_apply_pose(0.0)
	_cam_p = _cam_target()
	_cam.position = _cam_p
	_fps_ennen = CamCtl.fps
	CamCtl.nollaa()
	_say("Muskelivene. %s kaasu, %s ohjaus. Laiturille palaat %s." % [
		Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.action_key("interact")], 4.0)


# ---------- Vene ----------

## Rakentaa veneen parentin alle (muskelivene_malli.gd). Palauttaa mallin liikkuvat osat sekä {spray_l, spray_r, wake}.
## with_driver: kuski rattiin (ajossa); parkissa pelaajaa ei ole ja lepuuttajat ovat laidalla.
static func build(parent: Node3D, with_driver := false) -> Dictionary:
	var out := Malli.rakenna(parent, with_driver)
	# Kuohu perän takana ja roiskeet keulan sivuilla.
	var wake := CPUParticles3D.new()
	wake.position = Vector3(0, 0.05, L * 0.5 + 0.7)
	wake.amount = 90
	wake.lifetime = 2.6
	wake.local_coords = false
	wake.emitting = false
	wake.direction = Vector3(0, 0.15, 1)
	wake.spread = 28.0
	wake.initial_velocity_min = 0.8
	wake.initial_velocity_max = 2.4
	wake.gravity = Vector3(0, -0.6, 0)
	wake.scale_amount_min = 0.8
	wake.scale_amount_max = 2.2
	wake.mesh = _foam_mesh(0.28, Color(0.95, 0.98, 1.0, 0.55))
	parent.add_child(wake)
	var sp: Array[CPUParticles3D] = []
	for s: float in [-1.0, 1.0]:
		var p := CPUParticles3D.new()
		p.position = Vector3(s * 0.35, 0.3, -L * 0.5 + 1.2)
		p.amount = 36
		p.lifetime = 0.7
		p.local_coords = false
		p.emitting = false
		p.direction = Vector3(s * 1.0, 1.1, 0.1)
		p.spread = 22.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 4.2
		p.gravity = Vector3(0, -9.0, 0)
		p.mesh = _foam_mesh(0.07, Color(0.92, 0.97, 1.0, 0.85))
		parent.add_child(p)
		sp.append(p)
	out.merge({"spray_l": sp[0], "spray_r": sp[1], "wake": wake})
	return out


## Köyden kiinnityskohta (knaapi) oikealla laidalla, laiturin puolella: k = 0 keulassa, 1 perässä.
static func knaapi(k: int) -> Vector3:
	return Malli.knaapi(1.0, k)


static func _foam_mesh(r: float, c: Color) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 6
	m.rings = 3
	m.material = B.unshaded(c)
	return m


# ---------- Ajo ----------

func _wy(x: float, z: float) -> float:
	return vaala.water_y(x, z)


func _fwd() -> Vector3:
	return Vector3(-sin(_yaw), 0, -cos(_yaw))


## Törmäystarkistus viidellä pisteellä: keula, perä ja kyljet.
func _free(p: Vector3, yaw: float) -> bool:
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var s := Vector3(f.z, 0, -f.x)
	for q in [f * (L * 0.5), -f * (L * 0.5), s * (W * 0.5), -s * (W * 0.5), Vector3.ZERO]:
		if not vaala.boat_free(p.x + q.x, p.z + q.z):
			return false
	return true


func _say(text: String, t := 2.5) -> void:
	_msg.text = text
	_msg_t = t


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 15
	add_child(_ui)
	_hint = preload("res://scripts/hint_bar.gd").new()
	_hint.compact = true
	_hint.centered = true
	_ui.add_child(_hint)
	_msg = _mk_label(Vector2(0, 90), 32, HORIZONTAL_ALIGNMENT_CENTER)
	_spd_label = _mk_label(Vector2(0, 640), 36, HORIZONTAL_ALIGNMENT_RIGHT)
	_spd_label.position.x = 440.0  # oikea alakulma, leveys 800


func _mk_label(pos: Vector2, size: int, align: HorizontalAlignment) -> Label:
	return B.ui_label(_ui, pos, size, align)


func _process(delta: float) -> void:
	_t += delta
	_msg_t -= delta
	_bump_cd -= delta
	if _msg_t <= 0.0:
		_msg.text = ""
	if _state == "drive":
		_drive(delta)
	_apply_pose(delta)
	_update_fx(delta)


func _drive(delta: float) -> void:
	if _slide_t < 1.4:
		# Paikasta liu'utaan sivuun avoveteen (T-pää ja sormilaituri rajaavat taskun), sen jälkeen ajo alkaa.
		_slide_t += delta
		_pos += (-start.basis.x * 3.4 + _fwd() * 1.8) / 1.4 * delta
		_pos.y = _wy(_pos.x, _pos.z)
		_hist.clear()
		_hist.append([_pos, _yaw])
		return
	var fwd_in := Input.get_axis("back", "forward")
	var turn_in := clampf(Input.get_axis("right", "left") + CamCtl.vehicle_steer(_speed), -1.0, 1.0)
	# Humala: ohjaus vaeltaa (kaksi aaltoa) ja välillä ratti nykäisee, kuten mopolla (mopo.gd _drunk_steer). Haitta kasvaa
	# täyteen humalaan asti: 1,0:ssa nykäys on hetken vahvempi kuin ratti.
	var dd := clampf(drunk, 0.0, 1.0) * 1.3
	_yank_t -= delta
	if _yank_t <= 0.0:
		_yank_t = randf_range(2.0, 6.0) / (0.4 + dd)
		_yank = randf_range(0.6, 1.1) * (1.0 if randf() < 0.5 else -1.0) * dd if drunk > 0.3 else 0.0
	_yank = move_toward(_yank, 0.0, 1.6 * delta)
	var wob := (sin(_t * 0.8) * 0.6 + sin(_t * 1.9 + 1.1) * 0.4) * 0.6 * dd + _yank
	var target := fwd_in * (MAX_SPEED if fwd_in > 0.0 else REVERSE_SPEED)
	var rate := ACCEL if absf(fwd_in) > 0.1 else DRAG
	if fwd_in > 0.1 and _speed > MAX_SPEED * 0.75:
		rate = ACCEL * 0.5  # huippuvauhdissa kiihtyvyys hiipuu
	var prev := _speed
	_speed = move_toward(_speed, target, rate * delta)
	var accel := (_speed - prev) / maxf(delta, 0.0001)
	# Ohjaus vähenee vauhdin kasvaessa vain hiukan, mutta paikallaan ei käännytä.
	var steer_k := clampf(absf(_speed) / 3.0, 0.0, 1.0) * (1.0 - 0.35 * clampf(_speed / MAX_SPEED, 0.0, 1.0))
	var sgn := 1.0 if _speed >= -0.1 else -1.0
	_turn_v = lerpf(_turn_v, (turn_in + wob) * TURN * steer_k * sgn, 1.0 - exp(-3.5 * delta))
	var new_yaw := _yaw + _turn_v * delta
	var f := Vector3(-sin(new_yaw), 0, -cos(new_yaw))
	var new_pos := _pos + f * _speed * delta
	if _free(new_pos, new_yaw):
		CamCtl.turned(new_yaw - _yaw)
		_yaw = new_yaw
		_pos = new_pos
		_blocked_t = maxf(_blocked_t - delta * 0.5, 0.0)  # pomppiminen rantaa vasten ei nollaa jumia
		_hist_t -= delta
		if _hist_t <= 0.0:
			_hist_t = 0.4
			_hist.append([_pos, _yaw])
			if _hist.size() > 12:
				_hist.pop_front()
	else:
		if absf(_speed) > 1.5 and _bump_cd <= 0.0:
			_bump_cd = 0.6
			_shake = clampf(absf(_speed) / 10.0, 0.2, 1.0)
			Sfx.play("body_fall", -6.0, 0.8)
			var far := Vector2(_pos.x - start.origin.x, _pos.z - start.origin.z).length() > 300.0
			_say("Oulujärvi jatkuu horisonttiin." if far and absf(_speed) > 6.0 else "Kolahti rantaan.", 1.6)
		_speed = -_speed * 0.25
		_turn_v = 0.0
		_blocked_t += delta
		if _blocked_t > 1.5 and _hist.size() > 0:  # jumi: takaisin vanhaan vapaaseen asentoon
			var h: Array = _hist[0]
			_pos = h[0]
			_yaw = h[1]
			_speed = 0.0
			_turn_v = 0.0
			_blocked_t = 0.0
			_hist.clear()
			_hist.append(h)
	_pos.y = _wy(_pos.x, _pos.z)
	# Pitch: kiihdytyksessä keula nousee, liukutasolle päästessä laskee.
	var frac := clampf(absf(_speed) / MAX_SPEED, 0.0, 1.0)
	var plane := clampf((absf(_speed) - 4.0) / 9.0, 0.0, 1.0)
	var tp := clampf(accel * 0.012, -0.06, 0.12) + sin(plane * PI) * 0.1 + frac * 0.03
	_pitch = lerpf(_pitch, tp, 1.0 - exp(-4.0 * delta))
	var troll := clampf(_turn_v * _speed * 0.045, -0.35, 0.35) + sin(_t * 1.3) * 0.015 * drunk
	_roll = lerpf(_roll, troll, 1.0 - exp(-4.0 * delta))
	Moottori.kierrokset(_engine, lerpf(_engine.pitch_scale, 1.0 + 2.1 * frac + 0.45 * absf(fwd_in), 1.0 - exp(-4.0 * delta)))
	_spd_label.text = "%d km/h" % roundi(absf(_speed) * 3.6)
	var near := _near_dock()
	if near and absf(_speed) < 1.5:
		_hint.set_text("%s kaasu   %s ohjaus   %s nouse laiturille" % [
			Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("interact")])
	else:
		_hint.set_text("%s kaasu   %s ohjaus   %s laiturille (aja laiturin viereen)" % [
			Settings.pair("forward", "back"), Settings.pair("left", "right"), Settings.cap("interact")])
	if Input.is_action_just_pressed("interact") and _t > 0.6:
		if near and absf(_speed) < 1.5:
			_dock_out()
		else:
			_say("Aja laiturin viereen ja hidasta.", 1.8)


func _near_dock() -> bool:
	return _nearest_berth() >= 0


const LAITURI_R := 10.5  # N77: myös T-pään kyljessä (8,7 m) ja keula laiturissa (9,8 m) pääsee ylös
## Lähin laituri (alle LAITURI_R paikasta) tai -1.
func _nearest_berth() -> int:
	var best := -1
	var bd := LAITURI_R
	for i in berths.size():
		var d := Vector2(_pos.x - berths[i].origin.x, _pos.z - berths[i].origin.z).length()
		if d < bd:
			bd = d
			best = i
	return best


## Vene liukuu parkkiin ja ajo päättyy.
func _dock_out() -> void:
	_state = "dock"
	_speed = 0.0
	_turn_v = 0.0
	var from_pos := _pos
	var from_yaw := _yaw
	docked = maxi(_nearest_berth(), 0)
	var berth := berths[docked]
	var to_yaw := berth.basis.get_euler().y
	var to_pos := berth.origin
	to_pos.y = _wy(to_pos.x, to_pos.z)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		_pos = from_pos.lerp(to_pos, k)
		_yaw = lerp_angle(from_yaw, to_yaw, k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	_engine.stop()
	CamCtl.nollaa(_fps_ennen)
	finished.emit(berth.origin)


func _apply_pose(delta: float) -> void:
	var bob := sin(_t * 1.6) * 0.025 * (1.0 - clampf(_speed / 8.0, 0.0, 0.8))
	var lift := clampf((absf(_speed) - 4.0) / 9.0, 0.0, 1.0) * 0.18
	_boat.position = _pos + Vector3(0, 0.05 + bob + lift, 0)
	_boat.rotation = Vector3(_pitch + sin(_t * 1.1) * 0.01, _yaw, _roll + sin(_t * 0.9) * 0.012)
	var prop: Node3D = _parts["prop"]
	prop.rotation.z += (6.0 + absf(_speed) * 3.0) * delta * 3.0
	_ratti = lerpf(_ratti, _turn_v * 2.5, 1.0 - exp(-8.0 * maxf(delta, 0.001)))
	_kaasu = lerpf(_kaasu, Input.get_axis("back", "forward") if _state == "drive" else 0.0, 1.0 - exp(-6.0 * maxf(delta, 0.001)))
	Malli.ohjaa(_parts, _ratti, _kaasu, absf(_speed) * 3.6 / 80.0)
	# Kamera veneen takaa, kauempana vauhdissa; tärähdys törmäyksestä.
	var want := _cam_target()
	_cam_p = _cam_p.lerp(want, 1.0 - exp(-4.0 * maxf(delta, 0.001))) if _t > 0.1 else want
	_shake = maxf(0.0, _shake - delta * 2.5)
	var sh := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.25
	_cam.position = _cam_p + sh
	_cam.fov = 66.0 + 12.0 * clampf(absf(_speed) / MAX_SPEED, 0.0, 1.0)
	var fwd := _fwd()
	_cam.look_at(to_global(_pos + fwd * 6.0 + Vector3(0, 0.8, 0)), Vector3.UP)
	# Hiiri kiertää kameraa veneen ympäri ja C katsoo taakse kuten muissa ajoneuvoissa.
	CamCtl.kierra(_cam, to_global(_pos + Vector3(0, 1.0, 0)), absf(_speed) > 1.0, delta, to_global(Vector3(0, _pos.y + 0.7, 0)).y)


func _cam_target() -> Vector3:
	var back := -_fwd()
	var dist := 9.0 + 2.0 * clampf(absf(_speed) / MAX_SPEED, 0.0, 1.0)
	return _pos + back * dist + Vector3(0, 3.8, 0)


func _update_fx(delta: float) -> void:
	var sp := absf(_speed)
	var wake: CPUParticles3D = _parts["wake"]
	wake.emitting = sp > 1.0
	wake.initial_velocity_max = 1.0 + sp * 0.2
	wake.amount = 90
	for k in ["spray_l", "spray_r"]:
		var p: CPUParticles3D = _parts[k]
		p.emitting = sp > 5.0
		p.initial_velocity_min = 1.0 + sp * 0.12
		p.initial_velocity_max = 2.0 + sp * 0.2
	_splash_t -= delta
	if sp > 6.0 and _splash_t <= 0.0:
		_splash_t = lerpf(0.9, 0.35, clampf(sp / MAX_SPEED, 0.0, 1.0))
		Sfx.play("airo_kova", -11.0, randf_range(0.9, 1.15))
