extends Node3D
## Kajaanin baari: kädenvääntö paperitehtaan Teron kanssa. A ja D vuorotellen tasaiseen tahtiin vääntää
## kättä omalle puolelle, Tero vääntää vastaan kasvavin aalloin. Liian hätäinen räpellys ja väärä nappi
## eivät auta. Voittaja on se, jonka puolelle käsi kaatuu (tai joka johtaa ajan loppuessa).
## Häviäjä tarjoaa kierroksen. finished(won) lopuksi; kutsuja poistaa solmun.

signal finished(won: bool)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Tupari := preload("res://scripts/tupari_kohtaus.gd")  # tuoppi

const TIME := 20.0  # s
const PUSH := 0.07  # oikea painallus oikeaan tahtiin
const SLIP := 0.03  # väärä nappi
const TOO_FAST := 0.09  # s: nopeampi näpyttely on räpellystä
const TERO_FORCE := 0.2  # Teron perusvääntö (/s), kasvaa loppua kohti
const TABLE_Y := 0.86  # korkea vääntöpöytä: olkapäät ylettyvät kyynärpäihin pöydällä
const SEAT_Z := 0.55  # lantion etäisyys pöydän keskeltä (polvet pöydän alla)
const UPPERARM := 0.245  # olkavarsi (hahmon luut)
const ELBOW_Z := 0.12  # kyynärpää pöydällä keskeltä omalle puolelle
const FOREARM_UP := 0.218  # ranteen korkeus kyynärpäästä (kyynärvarsi 0.24, kallellaan keskelle)
const FOREARM_IN := 0.07  # ranne kyynärpäätä lähempänä keskeä: kämmenet kohtaavat keskellä
const SIDE := 0.15  # hahmo oman kätensä vasemmalla puolella: olkapää kyynärpään linjassa, päät ohi toistensa
const LEAN := 0.2  # kumarrus pöydän yli (rad, jaetaan kahdelle selkänikamalle)
const CURL := 1.4  # sormien taivutus nivelessä (rad)
const CURL_JOINT := [1.0, 0.9, 0.45]  # tyvi-, keski- ja kärkinivelen osuus taivutuksesta
const HAND_TILT := 0.87  # kämmenen kallistus vastustajaa kohti (50°)
const THUMB_CURL := 0.9  # peukalon taivutus vastustajan peukalon yli
const TERO_LINES := ["Hnnngh!", "Vaalasta vai? Heh.", "Paperikoneella nostellaan isompia!", "Nyt se lähtee!"]

var _phase := "intro"  # intro | count | wrestle | result
var _t := 0.0
var _angle := 0.0  # -1 Tero voittaa ... +1 pelaaja voittaa
var _next := "left"
var _idle := 1.0
var _talk_t := 2.0

var _cam: Camera3D
var _prev_cam: Camera3D
var _me: Node3D  # pelaaja tuulipuvussa pöydän tällä puolella (kamera sivulta pelaajan takaviistosta)
var _tero: Node3D
var _bubble: Label3D
var _layer: CanvasLayer
var _title: Label
var _info: Label
var _meter: Control
var _keys: Node
var _katsojat: Array[Node3D] = []  # baarimikko ja kaksi asiakasta: taputtavat voittajalle
var _tuopit: Array[Node3D] = []
var _irti := false  # tulos: ote on irronnut
var _tarina := 0.0  # s vääntöä jäljellä (mittarin kello)


func _ready() -> void:
	process_priority = 10  # hahmojen animaation ja IK:n jälkeen (sormet nyrkkiin)
	_build_room()
	_prev_cam = get_viewport().get_camera_3d()
	# Kamera sivulta pelaajan takaviistosta: kummankin koko vartalo, ote keskellä.
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_cam.look_at_from_position(to_global(Vector3(1.55, 1.4, 0.75)), to_global(Vector3(0, TABLE_Y + 0.25, -0.05)), Vector3.UP)
	_cam.current = true
	_build_hud()
	_title.text = "PITKÄ TANELI"
	_kerro("Paperitehtaan Tero haastaa kädenvääntöön. Häviäjä tarjoaa kierroksen.\nVuorottele %s ja %s tasaiseen tahtiin. Räpellys ei auta." % [
			Settings.action_key("left"), Settings.action_key("right")])
	_keys.set_text("%s tartu Teron käteen" % Settings.cap("interact"))
	_update_arms()


func _process(delta: float) -> void:
	_t += delta
	match _phase:
		"intro":
			if Input.is_action_just_pressed("interact"):
				_phase = "count"
				_t = 0.0
				_kerro("")
				_keys.set_text("")
				Sfx.play("punch", -10.0, 0.8)
		"count":
			_title.text = ["3", "2", "1"][mini(int(_t), 2)] if _t < 3.0 else "VÄÄNNÄ!"
			if _t >= 3.0:
				_phase = "wrestle"
				_t = 0.0
				for ch: Node3D in [_me, _tero]:  # irvistys koko väännön ajan
					var ilm := ch.get_node_or_null("Ilmeet")
					if ilm != null:
						ilm.hetki("vihainen", TIME + 1.0, 0.8)
				_meter.visible = true
		"wrestle":
			Sfx.aika(TIME - _t)
			_wrestle(delta)
		"result":
			if _t > 3.6:
				_phase = "done"
				if _prev_cam != null and is_instance_valid(_prev_cam):
					_prev_cam.current = true
				finished.emit(_angle > 0.0)
	if _phase == "result" and _t > 0.75 and not _irti:
		_ote_irti()
	if not _irti:
		_update_arms()
		_fist(_me, CURL)
		_fist(_tero, CURL)
	_meter.queue_redraw()


func _wrestle(delta: float) -> void:
	if _t > 0.6:
		_title.text = ""
	_idle += delta
	var other := "right" if _next == "left" else "left"
	if Input.is_action_just_pressed(_next):
		if _idle >= TOO_FAST:
			_angle += PUSH
			if randf() < 0.2:
				Sfx.play("grunt", -8.0, randf_range(0.95, 1.1))
		_next = other
		_idle = 0.0
	elif Input.is_action_just_pressed(other):
		_angle -= SLIP
		_idle = 0.0
	# Tero vääntää aaltoina, ja voimaa tulee lisää loppua kohti.
	var wave := 1.0 + 0.6 * sin(_t * 1.3) + 0.35 * sin(_t * 3.1 + 1.0)
	_angle -= TERO_FORCE * wave * (1.0 + _t / TIME * 0.8) * delta
	_angle = clampf(_angle, -1.0, 1.0)
	_tarina = TIME - _t
	_talk_t -= delta
	if _talk_t <= 0.0:
		_talk_t = randf_range(2.5, 4.0)
		_bubble.text = "Tero: " + (TERO_LINES.pick_random())
	elif _talk_t < 1.2:
		_bubble.text = ""
	if absf(_angle) >= 1.0 or _t >= TIME:
		_finish()


func _finish() -> void:
	_phase = "result"
	_t = 0.0
	var won := _angle > 0.0
	Sfx.play("punch_heavy", -4.0)
	Sfx.palaute("onnistuminen" if won else "havio")
	_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2) if won else Color(0.85, 0.08, 0.08))
	_title.text = "VOITIT!" if won else "HÄVISIT!"
	_meter.visible = false
	_kerro("Tero tarjoaa kierroksen." if won else "Sinä tarjoat kierroksen.")
	# Käsi paukahtaa pöytään: tuopit hyppäävät ja olut läikkyy.
	for i in _tuopit.size():
		var tp := _tuopit[i]
		var y := tp.position.y
		var tw := tp.create_tween()
		tw.tween_property(tp, "position:y", y + 0.05, 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(tp, "position:y", y, 0.1).set_ease(Tween.EASE_IN)
		Roiskeet.polly3d(self, tp.position + Vector3(0, 0.15, 0), Color(0.97, 0.86, 0.55, 0.9), 14, 1.3, 0.02, false, -7.0, 0.55)
	_bubble.text = "Tero: " + ("Perkele, sää oot vahva! Mää tarjoan." if won else "Heh. Sää tarjoot.")
	_tero.play("Sitting_Talking", 0.2)


## Ote irti: voittaja tuulettaa, häviäjä nyökkää, ja baarin väki taputtaa.
func _ote_irti() -> void:
	_irti = true
	for ch: Node3D in [_me, _tero]:
		ch.clear_ik_chain("arm_r")
		ch.set_override("spine_01", Vector3.RIGHT, 0.0)
		ch.set_override("spine_03", Vector3.RIGHT, 0.0)
	var won := _angle > 0.0
	Riemu.juhli(self, [_me if won else _tero], 3, 2.3, false)
	Riemu.juhli(self, [_tero if won else _me], 0, 1.3, false)
	Riemu.juhli(self, _katsojat, 2, 2.4)


## Kädet: kyynärpäät pöydällä omalla puolellaan, kyynärvarret pystyssä otteeseen; kulma kaataa otetta
## kyynärpäiden kautta kulkevan akselin ympäri voittajan vasemmalle.
func _update_arms() -> void:
	var a := _angle * 1.2
	_reach(_tero, -1.0, a, LEAN + maxf(0.0, -_angle) * 0.15)
	_reach(_me, 1.0, a, LEAN + maxf(0.0, _angle) * 0.15)


## Oikea käsi otteeseen (s = 1 pelaaja +z, -1 Tero): kyynärpää pöydällä ELBOW_Z:n kohdalla, ranne kyynärvarren
## mitan päässä sen yläpuolella (kämmenet vastakkain kuin kättelyssä). Hahmo liukuu jakkarallaan niin, että
## olkapää on olkavarren mitan päässä kyynärpäästä: muuten käsi ei ylety tai kyynärpää nousee ilmaan.
func _reach(ch: Node3D, s: float, a: float, lean: float) -> void:
	var elbow := Vector3(0.025 * s, TABLE_Y + 0.07, ELBOW_Z * s)
	var wrist := Vector3(0, elbow.y, 0) + Basis(Vector3.BACK, a) * Vector3(0.022 * s, FOREARM_UP, 0) \
		+ Vector3(0, 0, (ELBOW_Z - FOREARM_IN) * s)
	var shoulder := to_local(ch.to_global(ch.bone_position("upperarm_r")))
	var dy := shoulder.y - elbow.y
	var reach := sqrt(maxf(UPPERARM * UPPERARM - dy * dy, 0.0)) * 0.95
	var h := Vector2(shoulder.x - elbow.x, shoulder.z - elbow.z).length()
	ch.position.z = clampf(ch.position.z - s * (h - reach) * 0.3, ch.get_meta("seat_z") - 0.2, ch.get_meta("seat_z") + 0.1)
	var inv := ch.transform.affine_inverse()
	ch.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", inv * wrist, inv * (elbow + Vector3(0, -0.3, 0.05 * s)))
	ch.set_override("spine_01", Vector3.RIGHT, -lean * 0.5)  # negatiivinen = eteen
	ch.set_override("spine_03", Vector3.RIGHT, -lean * 0.5)


## Sormet nyrkkiin toisen kouran ympäri: jokainen nivel lepoasennosta (suorat sormet) taivutetaan kämmenen
## puolelle (jokainen nivel jänteen ja kämmenen normaalin mukaan). Ajetaan IK:n jälkeen joka ruutu.
func _fist(ch: Node3D, curl: float) -> void:
	var sk: Skeleton3D = ch.skeleton
	# Kämmen kyynärvarren jatkona mutta kallistettuna vastustajaa kohti (HAND_TILT): sormet osoittavat vinosti
	# eteen, etusormi ylimpänä, ja kiertyvät vaakasuoraan vastustajan kämmenselän ympäri kuten oikeassa otteessa.
	# Kämmen vasemmalle vastustajan kämmentä vasten. Lepoasennon T-asennossa sormet oikealle, kämmen alas.
	var to_char: Basis = (ch.model.transform * sk.transform).basis
	var hi := sk.find_bone("hand_r")
	var fore := (to_char * (sk.get_bone_global_pose(hi).origin
		- sk.get_bone_global_pose(sk.find_bone("lowerarm_r")).origin)).normalized()
	var toward := (Vector3.FORWARD - fore * Vector3.FORWARD.dot(fore)).normalized()  # vastustajaa kohti
	var fingers := fore * cos(HAND_TILT) + toward * sin(HAND_TILT)
	var palm := (Vector3.LEFT - fingers * Vector3.LEFT.dot(fingers)).normalized()  # kämmenen normaali
	var hand_b := Basis(fingers, -palm, fingers.cross(-palm))  # T-asennon akselit (sormet, kämmenselkä, ...) -> nyt
	ch._set_global_rot(hi, to_char.inverse() * hand_b * to_char * sk.get_bone_global_rest(hi).basis)
	# Jokainen nivel taipuu kämmenen puolelle: akseli = jänteen suunta x kämmenen normaali, jolloin positiivinen
	# kierto vie jänteen kärjen kohti kämmentä. Tyvi- ja keskinivel paljon, kärkinivel vähemmän, jotta sormet
	# kiertävät toisen kämmenselän ympäri eivätkä puristu nyrkiksi sen läpi.
	var palm_skel := (to_char.inverse() * palm).normalized()  # kämmenen puoli luurangon avaruudessa
	for f in ["index", "middle", "ring", "pinky"]:
		for k in [1, 2, 3]:
			var i := sk.find_bone("%s_0%d_r" % [f, k])
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
			var nxt := sk.find_bone("%s_0%d_r" % [f, k + 1] if k < 3 else "%s_04_leaf_r" % f)
			var seg := (sk.get_bone_global_pose(nxt).origin - sk.get_bone_global_pose(i).origin).normalized()
			ch._set_global_rot(i, Basis(seg.cross(palm_skel).normalized(), curl * CURL_JOINT[k - 1])
				* sk.get_bone_global_pose(i).basis)
	# Peukalo lukitsee vastustajan peukalon (kädenväännön ote "peukaloista", yläknoa näkyvissä): kärki taipuu
	# kämmenen puolelle vastustajan käden yli samalla tavalla.
	for k in ["02", "03"]:
		var i := sk.find_bone("thumb_%s_r" % k)
		sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
		var tip := sk.get_bone_global_pose(sk.find_bone("thumb_03_r" if k == "02" else "thumb_04_leaf_r")).origin
		var t_dir := (tip - sk.get_bone_global_pose(i).origin).normalized()
		var t_axis := t_dir.cross(palm_skel).normalized()
		ch._set_global_rot(i, Basis(t_axis, THUMB_CURL) * sk.get_bone_global_pose(i).basis)


## Kajaanilainen kulmabaari iltavalossa: puupaneeli ja punainen tapetti, tiski, pullohylly peilin edessä, vääntöpöytä
## vihreän lampun alla ja kolme katsojaa.
func _build_room() -> void:
	var wood := Color(0.38, 0.23, 0.12)
	var h := Node3D.new()  # paikallaan pysyvä sisustus: yhdistetään lopuksi
	add_child(h)
	for k in 27:  # lattialankut
		B.mesh(h, B.boxm(Vector3(0.292, 0.1, 8.0)), Vector3(-3.9 + k * 0.3, -0.05, 0), Color(0.27, 0.18, 0.11).lightened(0.03 * (k * 7 % 4)))
	# Myös kameran takana on seinä: ilman sitä ulkomaailman aurinko paistoi sisään ja piirsi takaseinään kovan viivan.
	for s: Array in [[Vector3(8, 3, 0.2), Vector3(0, 1.5, -3.5)], [Vector3(8, 3, 0.2), Vector3(0, 1.5, 3.5)], [Vector3(0.2, 3, 8), Vector3(-3.5, 1.5, 0)], [Vector3(0.2, 3, 8), Vector3(3.5, 1.5, 0)]]:
		B.mesh(h, B.boxm(s[0]), s[1], Color(0.42, 0.16, 0.12))
	B.mesh(h, B.boxm(Vector3(8, 0.2, 8)), Vector3(0, 3.0, 0), Color(0.16, 0.12, 0.09))
	for k in 4:
		B.mesh(h, B.boxm(Vector3(7.0, 0.16, 0.14)), Vector3(0, 2.84, -2.7 + k * 1.6), wood.darkened(0.35))
	for k in 36:  # paneeli rintakorkeuteen, tapetin raidat ja listat
		var v := wood.lightened(0.03 * (k * 5 % 3))
		var u := -3.4 + k * 0.194
		B.mesh(h, B.boxm(Vector3(0.186, 1.05, 0.03)), Vector3(u, 0.52, -3.385), v)
		B.mesh(h, B.boxm(Vector3(0.03, 1.05, 0.186)), Vector3(-3.385, 0.52, u), v)
		if k % 2 == 0:
			B.mesh(h, B.boxm(Vector3(0.03, 1.75, 0.012)), Vector3(-3.392, 1.98, u), Color(0.5, 0.21, 0.15))
			B.mesh(h, B.boxm(Vector3(0.03, 1.75, 0.012)), Vector3(u, 1.98, -3.392), Color(0.5, 0.21, 0.15), Vector3(0, 90, 0))
	B.mesh(h, B.boxm(Vector3(7.0, 0.07, 0.07)), Vector3(0, 1.08, -3.37), wood.lightened(0.12))
	B.mesh(h, B.boxm(Vector3(0.07, 0.07, 7.0)), Vector3(-3.37, 1.08, 0), wood.lightened(0.12))
	_tiski(h, wood)
	# Seinän kuvat ja kyltit.
	for s: Array in [["VÄÄNTÖKISA\nLA KLO 20", Color(0.95, 0.85, 0.3), Color(0.2, 0.08, 0.05), Vector3(-3.36, 1.95, -2.35)],
			["TAPPARA–HOKKI\nTV:STÄ PE", Color(0.93, 0.92, 0.86), Color(0.1, 0.2, 0.5), Vector3(-3.36, 1.8, 0.75)]]:
		var k := B.sign_plate(self, s[0], s[1], s[2], 0.4, 56)
		k.scale = Vector3.ONE * 0.4
		k.position = s[3]
		k.rotation.y = PI / 2.0
	# Vääntöpöytä: paksu kansi, vaalea reuna, valurautajalka ja olutaluset.
	B.mesh(h, B.boxm(Vector3(1.0, 0.045, 0.7)), Vector3(0, TABLE_Y + 0.0075, 0), wood.lightened(0.1))
	for k in 6:
		B.mesh(h, B.boxm(Vector3(1.0, 0.0012, 0.004)), Vector3(0, TABLE_Y + 0.0305, -0.29 + k * 0.116), wood.darkened(0.3))
	for sz: float in [-1.0, 1.0]:
		B.mesh(h, B.boxm(Vector3(1.02, 0.06, 0.02)), Vector3(0, TABLE_Y, sz * 0.355), wood.darkened(0.15))
	for sx: float in [-1.0, 1.0]:
		B.mesh(h, B.boxm(Vector3(0.02, 0.06, 0.73)), Vector3(sx * 0.505, TABLE_Y, 0), wood.darkened(0.15))
	var rauta := Color(0.12, 0.12, 0.13)
	B.mesh(h, B.cyl(0.035, 0.045, TABLE_Y - 0.05, 14), Vector3(0, TABLE_Y / 2.0, 0), rauta)
	for k in 4:
		B.mesh(h, B.boxm(Vector3(0.36, 0.035, 0.06)), Vector3(0, 0.02, 0), rauta, Vector3(0, 45.0 * k, 0))
	for z: float in [-0.2, 0.2]:  # tuopit pöydän päässä, ei kameran ja otteen välissä
		B.mesh(h, B.cyl(0.05, 0.05, 0.004, 20), Vector3(-0.4, TABLE_Y + 0.033, z), Color(0.9, 0.87, 0.75))
		var tp: Node3D = Tupari.tuoppi()
		tp.position = Vector3(-0.4, TABLE_Y + 0.035, z)
		add_child(tp)
		_tuopit.append(tp)
	var kulho := Vector3(-0.42, TABLE_Y + 0.05, 0.0)
	B.mesh(h, B.cyl(0.055, 0.035, 0.035, 18), kulho, Color(0.85, 0.83, 0.78))
	for k in 16:  # suolapähkinät
		var a := k * 2.4
		B.mesh(h, B.sphere(0.0075, 6), kulho + Vector3(cos(a) * 0.012 * sqrt(k), 0.018, sin(a) * 0.012 * sqrt(k)), Color(0.86, 0.66, 0.36))
	# Tero ja pelaaja jakkaroillaan vastakkain; istuma-animaatio vie lantion origon taakse, joten hahmo
	# asetetaan lantion mukaan (kuten bingossa).
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0, 0, s * (SEAT_Z + 0.05))
		B.mesh(h, B.boxm(Vector3(0.44, 0.06, 0.4)), o + Vector3(0, 0.42, 0), wood.lightened(0.05))
		for dx: float in [-0.17, 0.17]:
			for dz: float in [-0.15, 0.15]:
				B.mesh(h, B.boxm(Vector3(0.045, 0.4, 0.045)), o + Vector3(dx, 0.2, dz), wood.darkened(0.2))
			B.mesh(h, B.boxm(Vector3(0.03, 0.03, 0.3)), o + Vector3(dx, 0.14, 0), wood.darkened(0.2))
	_tero = _seat(Looks.TERO, -1.0)
	_bubble = B.bubble(self, Vector3(0.35, 1.6, -SEAT_Z), Color.WHITE)
	_me = _seat(Looks.player(), 1.0)
	Looks.add_cap(_me)
	for s: Array in [[{"shirt": Color(0.92, 0.92, 0.9), "pants": Color(0.1, 0.1, 0.12), "shoes": Color(0.08, 0.08, 0.08), "hair": "Hair_SimpleParted",
				"hair_color": Color(0.35, 0.3, 0.27), "height": 1.78, "belly": 0.5}, Vector3(-0.35, 0, -3.02), Vector3(0.1, 0, 1)],
			[{"shirt": Color(0.23, 0.3, 0.24), "pants": Color(0.16, 0.2, 0.32), "shoes": Color(0.2, 0.14, 0.1), "shoe": "tyokenka", "hair": "Hair_Buzzed",
				"hair_color": Color(0.5, 0.42, 0.3), "beard": true, "height": 1.8, "belly": 0.7}, Vector3(-1.75, 0, -0.95), Vector3(1.75, 0, 0.9)],
			[{"model": "female", "shirt": Color(0.42, 0.26, 0.42), "pants": Color(0.13, 0.13, 0.17), "shoes": Color(0.1, 0.1, 0.1), "hair": "Hair_Long",
				"hair_color": Color(0.62, 0.42, 0.24), "height": 1.67}, Vector3(-1.9, 0, 0.05), Vector3(1.9, 0, -0.1)]]:
		var c := Looks.make(self, s[0])
		c.position = s[1]
		c.rotation.y = B.yaw_to(s[2])
		c.play("Idle", 0.0)
		c.anim.advance(_katsojat.size() * 0.7)
		_katsojat.append(c)
	_valot(h)
	B.merge_static(h, 0.0)


## Tiski hanoineen ja takahylly: peili, kaksi riviä pulloja ja lasit.
func _tiski(h: Node3D, wood: Color) -> void:
	B.mesh(h, B.boxm(Vector3(4.5, 1.08, 0.5)), Vector3(-0.8, 0.54, -2.55), wood.darkened(0.1))
	for k in 6:
		B.mesh(h, B.boxm(Vector3(0.62, 0.72, 0.02)), Vector3(-2.65 + k * 0.74, 0.56, -2.295), wood.lightened(0.06))
		B.mesh(h, B.boxm(Vector3(0.5, 0.6, 0.012)), Vector3(-2.65 + k * 0.74, 0.56, -2.282), wood.darkened(0.05))
	B.mesh(h, B.boxm(Vector3(4.6, 0.06, 0.66)), Vector3(-0.8, 1.11, -2.55), Color(0.24, 0.13, 0.07))
	B.mesh(h, B.cyl(0.02, 0.02, 4.5, 10), Vector3(-0.8, 0.2, -2.2), Color(0.8, 0.62, 0.28), Vector3(0, 0, 90))  # jalkatanko
	var kromi := Color(0.82, 0.83, 0.86)
	B.mesh(h, B.cyl(0.03, 0.035, 0.3, 14), Vector3(0.55, 1.29, -2.55), kromi)  # hana
	B.mesh(h, B.cyl(0.028, 0.028, 0.34, 12), Vector3(0.55, 1.45, -2.55), kromi, Vector3(0, 0, 90))
	for sx: float in [-0.1, 0.1]:
		B.mesh(h, B.cyl(0.009, 0.007, 0.08, 8), Vector3(0.55 + sx, 1.4, -2.49), kromi)
		B.mesh(h, B.cyl(0.013, 0.009, 0.13, 10), Vector3(0.55 + sx, 1.54, -2.55), Color(0.1, 0.1, 0.12) if sx < 0.0 else Color(0.7, 0.12, 0.1))
	B.mesh(h, B.boxm(Vector3(4.3, 1.0, 0.02)), Vector3(-0.8, 1.95, -3.385), wood.darkened(0.3))
	var peili := StandardMaterial3D.new()
	peili.albedo_color = Color(0.5, 0.46, 0.42)
	peili.metallic = 0.85
	peili.roughness = 0.18
	B.mesh(self, B.boxm(Vector3(4.1, 0.82, 0.012)), Vector3(-0.8, 1.97, -3.37), Color.WHITE).material_override = peili
	var lajit := [[Color(0.16, 0.36, 0.16), Color(0.92, 0.88, 0.7)], [Color(0.45, 0.24, 0.07), Color(0.85, 0.2, 0.14)], [Color(0.78, 0.82, 0.86), Color(0.2, 0.35, 0.7)],
		[Color(0.62, 0.36, 0.1), Color(0.95, 0.93, 0.85)], [Color(0.3, 0.08, 0.08), Color(0.85, 0.7, 0.3)]]
	for rivi in 2:
		var y := 1.56 + rivi * 0.42
		B.mesh(h, B.boxm(Vector3(4.2, 0.03, 0.2)), Vector3(-0.8, y, -3.27), wood.lightened(0.08))
		for k in 22:
			if rivi == 1 and k % 7 == 6:
				continue
			var l: Array = lajit[(k * 3 + rivi * 2) % 5]
			_pullo(h, Vector3(-2.75 + k * 0.186, y + 0.015, -3.27), l[0], l[1], 0.88 + 0.06 * (k * 5 % 4))
	for k in 6:  # puhtaat tuopit tiskillä nurin
		var g := StandardMaterial3D.new()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.albedo_color = Color(0.85, 0.92, 0.95, 0.28)
		g.roughness = 0.05
		B.mesh(self, B.cyl(0.031, 0.036, 0.15, 14), Vector3(-1.9 + (k % 3) * 0.085, 1.215, -2.62 + (k / 3) * 0.09), Color.WHITE).material_override = g


func _pullo(h: Node3D, p: Vector3, lasi: Color, etiketti: Color, k: float) -> void:
	B.mesh(h, B.cyl(0.036, 0.036, 0.17 * k, 12), p + Vector3(0, 0.085 * k, 0), lasi)
	B.mesh(h, B.cyl(0.014, 0.036, 0.05 * k, 12), p + Vector3(0, 0.195 * k, 0), lasi)
	B.mesh(h, B.cyl(0.013, 0.014, 0.07 * k, 10), p + Vector3(0, 0.255 * k, 0), lasi)
	B.mesh(h, B.cyl(0.0155, 0.0155, 0.02 * k, 10), p + Vector3(0, 0.295 * k, 0), etiketti.darkened(0.25))
	B.mesh(h, B.cyl(0.0368, 0.0368, 0.075 * k, 12), p + Vector3(0, 0.08 * k, 0), etiketti)


## Vihreä emalilamppu pöydän yllä (varjot), hyllyn hehku ja huoneen himmeä täyte.
func _valot(h: Node3D) -> void:
	var y := 2.2
	B.mesh(h, B.cyl(0.006, 0.006, 0.75, 6), Vector3(0, y + 0.45, 0), Color(0.08, 0.08, 0.08))
	B.mesh(h, B.cyl(0.045, 0.2, 0.13, 24), Vector3(0, y + 0.03, 0), Color(0.08, 0.3, 0.18))
	B.mesh(self, B.cyl(0.19, 0.19, 0.006, 24), Vector3(0, y - 0.034, 0), Color.WHITE).material_override = B.unshaded(Color(1.0, 0.93, 0.74))
	var sp := SpotLight3D.new()
	sp.position = Vector3(0, y - 0.06, 0)
	sp.rotation_degrees.x = -90.0
	sp.spot_angle = 68.0
	sp.spot_angle_attenuation = 1.8
	sp.spot_range = 4.0
	sp.light_color = Color(1.0, 0.86, 0.62)
	sp.light_energy = 4.0
	sp.shadow_enabled = true
	add_child(sp)
	for v: Array in [[Vector3(-0.8, 2.3, -2.9), Color(1.0, 0.72, 0.4), 1.5, 3.2], [Vector3(1.6, 2.2, 1.6), Color(1.0, 0.78, 0.55), 1.1, 5.0],
			[Vector3(-2.4, 2.3, 0.4), Color(1.0, 0.7, 0.45), 0.8, 4.0]]:
		var l := OmniLight3D.new()
		l.position = v[0]
		l.light_color = v[1]
		l.light_energy = v[2]
		l.omni_range = v[3]
		add_child(l)


## Hahmo istumaan pöydän puolelle s (1 = +z, kasvot pöytään päin).
func _seat(look: Dictionary, s: float) -> Node3D:
	var c := Looks.make(self, look)
	c.rotation.y = 0.0 if s > 0.0 else PI
	c.play("Sitting_Idle", 0.0)
	c.anim.advance(0.01)
	var pel: Vector3 = c.basis * c.bone_position("pelvis")
	c.position = Vector3(-pel.x - SIDE * s, 0.0, SEAT_Z * s - pel.z)
	c.set_meta("seat_z", c.position.z)  # _reach liu'uttaa tästä
	return c


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 12
	add_child(_layer)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_title.offset_top = 40
	_title.anchor_right = 0.72  # Teron kupla on oikealla ylhäällä
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", Color(1.0, 0.8, 0.2))
	_title.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.add_theme_constant_override("outline_size", 12)
	_layer.add_child(_title)
	_info = Label.new()
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_theme_font_size_override("font_size", 20)
	_info.add_theme_color_override("font_color", Color(0.16, 0.11, 0.07))
	var levy := StyleBoxFlat.new()
	levy.bg_color = Color(0.97, 0.94, 0.85, 0.96)
	levy.border_color = Color(0.35, 0.22, 0.12)
	levy.set_border_width_all(2)
	levy.set_corner_radius_all(9)
	levy.set_content_margin_all(12)
	_info.add_theme_stylebox_override("normal", levy)
	_info.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.offset_bottom = -78
	_layer.add_child(_info)
	_meter = Control.new()
	_meter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_meter.visible = false  # näkyviin väännön alkaessa
	_meter.draw.connect(_draw_meter)
	_layer.add_child(_meter)
	_keys = HintBar.new()
	_keys.compact = true
	_keys.centered = true
	_layer.add_child(_keys)


func _kerro(t: String) -> void:
	_info.text = t
	_info.visible = t != ""


## Vääntömittari: oma puoli oikealla, Teron vasemmalla; vuorossa oleva näppäin on koholla ja kirkas.
func _draw_meter() -> void:
	var ci := _meter
	var f := ThemeDB.fallback_font
	var c := Vector2(ci.size.x / 2.0, ci.size.y - 62.0)
	var w := 440.0
	MG.box(ci, Rect2(c.x - w / 2.0 - 6, c.y - 17, w + 12, 34), Color(0.12, 0.08, 0.06, 0.9), 9, 4, Color(0.75, 0.55, 0.28), 2)
	var x := c.x - w / 2.0 + w * (1.0 - _angle) / 2.0  # raja siirtyy voittajan vastapuolelle
	for v: Array in [[c.x - w / 2.0, x, Color(0.85, 0.42, 0.1)], [x, c.x + w / 2.0, Color(0.18, 0.42, 0.85)]]:
		if v[1] - v[0] > 1.0:
			ci.draw_rect(Rect2(v[0], c.y - 11, v[1] - v[0], 22), v[2])
			ci.draw_rect(Rect2(v[0], c.y - 11, v[1] - v[0], 7), Color(1, 1, 1, 0.22))
	ci.draw_line(Vector2(c.x, c.y - 15), Vector2(c.x, c.y + 15), Color(1, 1, 1, 0.55), 2.0)
	ci.draw_line(Vector2(x, c.y - 14), Vector2(x, c.y + 14), Color(1.0, 0.93, 0.6), 4.0)
	ci.draw_string(f, Vector2(c.x - w / 2.0 + 8, c.y + 6), "Tero", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
	ci.draw_string(f, Vector2(c.x + w / 2.0 - 68, c.y + 6), "sinä", HORIZONTAL_ALIGNMENT_RIGHT, 60, 15, Color.WHITE)
	ci.draw_string_outline(f, Vector2(c.x - 40, c.y - 26), "%d s" % ceili(_tarina), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, 6, Color(0, 0, 0, 0.8))
	ci.draw_string(f, Vector2(c.x - 40, c.y - 26), "%d s" % ceili(_tarina), HORIZONTAL_ALIGNMENT_CENTER, 80, 20, Color(1, 0.95, 0.8))
	for v: Array in [["left", -1.0], ["right", 1.0]]:
		var on: bool = _next == v[0]
		var o := c + Vector2(float(v[1]) * (w / 2.0 + 44.0), -4.0 if on else 0.0)
		MG.box(ci, Rect2(o.x - 23, o.y - 22, 46, 44), Color(1.0, 0.97, 0.88) if on else Color(0.62, 0.6, 0.56), 8, 7 if on else 2,
			Color(0.95, 0.7, 0.2) if on else Color(0.35, 0.33, 0.3), 3)
		ci.draw_string(f, Vector2(o.x - 23, o.y + 9), Settings.action_key(v[0]), HORIZONTAL_ALIGNMENT_CENTER, 46, 24, Color(0.15, 0.1, 0.06))
