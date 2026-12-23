extends Node3D
## Tankotanssi Titty Twisterin amatööri-illassa (kajaani_baari_interior.gd "titty_twister", main.gd _start_tanko):
## pelimaailmassa 3D:nä baarin omalla lavalla, valot ja yleisö tulevat sisätilasta. Pelaaja on oma hahmonsa (Looks,
## animaatiot Walk, Jump, Hit_Chest, Death, Dance) ja tarttuu tankoon käsien IK:lla. Rytmipalkki:
## paina hyppyä (tai E:tä), kun merkki on vihreällä, niin seuraava liike onnistuu ja yleisö heittää seteleitä lavalle.
## Ohi: ote lipsuu (kolme lipsahdusta = putoat lavalle). Ruudun päällä vain tilanne, rytmipalkki ja näppäinohje.
## Akselit: solmun origo = tangon juuri lavan pinnalla, face = lavalta yleisöön (kamera tällä puolella).
## Esiintymisasu tulee talon puolesta (amatoori_asu.gd): nahkaliivi, munakuppistringi, koppalakki ja pilottilasit vain
## tämän hahmon päällä, pelaajan oma ulkonäkö ja tallennus eivät muutu.
## finished(tips: float, result: String): juomarahat markkoina, result "valmis", "putosi" tai "lopetti".

signal finished(tips: float, result: String)

const Ote := preload("res://scripts/ote.gd")
const Looks := preload("res://scripts/looks.gd")
const AmatooriAsu := preload("res://scripts/amatoori_asu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Riemu := preload("res://scripts/riemu.gd")
const POLE_R := 0.025
## Liikkeet: nimi, animaatio, korkeus lavasta (alku, loppu), kiertonopeus (rad/s), etäisyys tangosta, kädet (1 = oikea
## kylki tankoon päin kävellen, 2 = kasvot tankoon), vihreän alueen leveys. yleisoon: hahmo liukuu tangon ympäri
## kohtaan, jossa tanko on sen oikealla puolella ja kasvot yleisöön (face), ja pysyy siinä (loppuposeeraus).
const MOVES := [
	{"nimi": "Kävely tangon ympäri", "anim": "Walk_Formal", "h": [0.0, 0.0], "spin": 0.9, "r": 0.5, "hands": 1, "zone": 0.2},
	{"nimi": "Keinahdus", "anim": "Idle", "h": [0.0, 0.0], "spin": 1.6, "r": 0.25, "hands": 2, "zone": 0.18},
	{"nimi": "Tuulimylly", "anim": "Idle", "h": [0.25, 0.35], "spin": 3.2, "r": 0.25, "hands": 2, "zone": 0.16},
	{"nimi": "Kiipeäminen", "anim": "Idle", "h": [0.3, 1.0], "spin": 0.6, "r": 0.25, "hands": 2, "zone": 0.14},
	{"nimi": "Palomiehen liuku", "anim": "Idle", "h": [1.0, 0.05], "spin": 2.6, "r": 0.25, "hands": 2, "zone": 0.13},
	{"nimi": "Loppuposeeraus", "anim": "Dance", "h": [0.0, 0.0], "spin": 0.0, "r": 0.55, "hands": 1, "zone": 0.12, "yleisoon": true},
]
const MOVE_T := 2.6
## Kahden käden otteet (Keinahdus, Tuulimylly, Kiipeäminen, Palomiehen liuku): ylempi käsi HAND_H tangon
## korkeudesta, alempi HAND_GAP sen alla ja kyynärpää IK:n vihjeenä sivulle, hieman alas ja tangosta poispäin
## (ELBOW_HINT = sivu, ylös, säteittäin). Aiemmin kädet olivat 1,62 m:ssä ja kyynärpään vihje osoitti eteen ja
## keskelle: olkavarsi kulki rinnan yli, upposi olkapäähän (25–37 mm) ja peitti liivin olkahihnan (V-347).
## Polvien vihjeet (sivu, ylös, säteittäin; −säteittäin = eteen). IK kääntää reiden lyhintä kaarta, joten polven
## mutkan taso on sitä, mitä reiden asento antaa, ja vihje valitaan niin, että mutka osuu polven saranaan.
## Vasen (alempi jalka, KNEE_HINT_L): eteen ja vähän ulos (n. 27°): sivu −13…−23°, lonkan kierto n. −18°. Suoraan
## sivulle (kuten oikea) se vaati lonkan kierron −64° ja taivutti polvea sivulle yli rajan (NIVELRAJA calf_l sivu −31,
## V-349). Oikea (ylempi jalka, KNEE_HINT_R): suoraan sivulle ja hieman eteen (sammakko-ote): polvi koukussa 91°, jolloin
## saranan sivuraja on ±43° ja mutka mahtuu siihen; eteen osoittava oikea polvi vei reiden pussin päälle (11 mm).
## Sitä vanhempi vihje taivutti polven taakse ja sisään, ja reisi peitti pussin (27–31 mm). Mitattu 2026-12-22.
## Ilmaliikkeiden (Tuulimylly, Kiipeäminen, Palomiehen liuku) animaatio on Idle: Jumpin kumara selkä ja pää painoivat
## kasvot tangon käsien sekaan (käsi lasien läpi 21 mm), ja jalat tulevat ilmassa IK:sta joka tapauksessa. Arvot on
## haettu mittaamalla asun, lakin ja lasien läpimenot jokaisessa liikkeessä (amatoori_asu-testit).
const HAND_H := 1.53
const HAND_GAP := 0.3
const ELBOW_HINT := Vector3(0.6, -0.2, 0.1)
const KNEE_HINT_L := Vector3(0.3, 0.0, -0.6)
const KNEE_HINT_R := Vector3(0.6, 0.0, -0.1)
## Yhden käden ote (kävely ja loppuposeeraus): käsi 1,62 m:ssä, vartalo käännetty ONE_HAND_YAW kulkusuunnasta tankoa
## kohti ja kyynärpään vihje suoraan taakse. Näin olkavarren lyhin kaari jättää kyynärpään saranan mutkan tasoon
## (kyynärpää 90–108°, sivu 21–31°, kierto −3…19°, Walk_Formal neljästä kohdasta, mitattu 2026-12-22). Edellinen
## asento (kylki suoraan tankoon, vihje alas ja sivulle) taittoi kyynärpään 150°:een ja sivulle (NIVELRAJA lowerarm_r
## sivu +7…+26, V-349).
const ONE_HAND_YAW := PI / 6.0  # 30°
const ASU_REPLIIKKI := "Esiintymisasu tulee talon puolesta."
const CROWD := ["Pyöri!", "Hyvä Vaalan poika!", "Vielä yks kierros!", "Nyt lähti!", "Ei oo totta!", "Bravo!"]
const BOOS := ["Hups!", "Ote lipsuu!", "Varovasti!", "Hahaa!"]

var face := Vector3(1, 0, 0)
var pole_h := 2.6
var drunk := 0.0
var tips := 0.0
var _me: Node3D
var _cam: Camera3D
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _phase := "intro"  # intro, wait, move, slip, fall, final
var _pt := 0.0
var _t := 0.0
var _i := 0  # seuraava liike
var _cur: Dictionary = MOVES[0]
var _theta := 0.0
var _grip := 3
var _mark := 0.0
var _hit := 0.0  # viimeisen painalluksen tarkkuus 0..1
var _say := ""
var _say_t := 0.0
var _say_q: Array = []  # seuraavat kerronnat (intro)
var _shake := 0.0
var _bills: Array = []  # [node, from, to, t, kierto]
var _cam_base := Transform3D()


func _f() -> Vector3:
	return Vector3(face.x, 0, face.z).normalized()


func _r() -> Vector3:
	return _f().cross(Vector3.UP).normalized()


func _ready() -> void:
	add_to_group("esc_lopettaa")
	_prev_cam = get_viewport().get_camera_3d()
	_me = Looks.make(self, AmatooriAsu.look(Looks.player()))
	AmatooriAsu.pue(_me)
	_theta = atan2(_f().z, _f().x) + 0.6
	_place(0.0)
	_me.play.call_deferred("Walk_Formal", 0.0)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.current = true
	_frame_cam.call_deferred()
	_build_hud()
	_say = "Baarimikko ojensi kassin: \"%s\" Nahkaliivi, nahkastringit, koppalakki ja pilotit." % ASU_REPLIIKKI
	_say_t = 3.0
	_say_q = ["Amatööri-ilta! Juonto: \"Seuraavana lavalle... Vaalan poika!\""]


## Kamera yleisön puolelle: etäisyys haetaan niin, että tanko (lavalta kattoon) ja hahmo täyttävät noin 80 %
## ruudun korkeudesta, tangon juuri 88 %:n ja latva 10 %:n korkeudella (unproject_position), ei arvata.
func _frame_cam() -> void:
	var vp := get_viewport().get_visible_rect().size
	var look := Vector3.UP * pole_h * 0.5
	var d := 1.5
	while d < 8.0:
		var pos := _f() * d + _r() * d * 0.25 + Vector3.UP * (pole_h * 0.62)  # yleisön päiden yli
		_cam.look_at_from_position(to_global(pos), to_global(look))
		var top := _cam.unproject_position(to_global(Vector3.UP * pole_h)).y / vp.y
		var bot := _cam.unproject_position(to_global(Vector3.ZERO)).y / vp.y
		if top > 0.08 and bot < 0.74:
			break
		d += 0.05
	_cam_base = _cam.transform


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_STOP
	_hud_c.draw.connect(_draw_hud)
	_hud_c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_press())
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Hahmo tangon ympärille kulmaan _theta, korkeudelle h; kädet tankoon (IK hahmon avaruudessa).
func _place(h: float) -> void:
	var r: float = _cur.r
	var radial := Vector3(cos(_theta), 0, sin(_theta))
	_me.position = radial * r + Vector3.UP * h
	var hands: int = _cur.hands
	if _phase in ["fall", "final"] or (_phase == "slip" and _pt > 0.5):
		_irrota()
		return
	if hands == 1:
		var tangent := Vector3(-sin(_theta), 0, cos(_theta))  # kulkusuunta: tanko oikealla kyljellä
		_me.rotation.y = atan2(-tangent.x, -tangent.z) - ONE_HAND_YAW  # vartalo ONE_HAND_YAW tankoa kohti
	else:
		_me.rotation.y = atan2(radial.x, radial.z)  # kasvot tankoon (Looks katsoo -Z:aan)
	var inv := _me.transform.affine_inverse()
	var hh := (HAND_H if hands == 2 else 1.62) + h
	var hr := Vector3.UP * hh  # tangon akselilla
	if hands == 2:
		_tartu("_r", hr, hr + ELBOW_HINT.x * _side(1.0) + ELBOW_HINT.y * Vector3.UP + ELBOW_HINT.z * radial)
		var hl := Vector3.UP * (hh - HAND_GAP)
		_tartu("_l", hl, hl + ELBOW_HINT.x * _side(-1.0) + ELBOW_HINT.y * Vector3.UP + ELBOW_HINT.z * radial)
	else:
		var back := Basis(Vector3.UP, _me.rotation.y) * Vector3(0, 0, 1)  # hahmon takasuunta (Looks katsoo -Z:aan)
		_tartu("_r", hr, hr + back * 0.5)
		_me.clear_grip("_l")
		_me.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * (_me.position + radial * 0.05 + Vector3.UP * (h + 0.9) + _side(-1.0) * 0.35),
			inv * (_me.position + Vector3.UP * (h + 1.0) + _side(-1.0) * 0.8))
	# Ilmassa jalat saksiotteeseen tangon ympäri: oikea jalkaterä tangon oikealla puolella ylempänä, vasen vasemmalla
	# alempana (tanko jää sääriä vasten niiden väliin), polvet ulos ja eteen. Lavalla jalat animaation mukaan.
	if hands == 2 and h > 0.2:
		for sd: float in [1.0, -1.0]:
			var lr := "_r" if sd > 0.0 else "_l"
			var foot := Vector3.UP * (h + (0.42 if sd > 0.0 else 0.22)) + _side(sd) * (POLE_R + 0.06) + radial * 0.04
			var kh := KNEE_HINT_R if sd > 0.0 else KNEE_HINT_L
			var knee := foot + kh.x * _side(sd) + kh.y * Vector3.UP + kh.z * radial
			_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * foot, inv * knee)
	else:
		_me._ik.erase("leg_r")
		_me._ik.erase("leg_l")


## Käsi tangon ympäri peukalo ylöspäin (Ote.tartu): p = kohta tangon akselilla, vihje = kyynärpää. Otteen suunta tangon
## ympäri on vapaa, joten sormet osoittavat kyynärvarren jatkeena (edellisen ruudun kyynärpäästä) ja kämmen painaa sivulta:
## ranne pysyy suorana. Kiinteä suunta taivutti ranteen yli rajan, ja kämmen jäi 23 mm tangon sisään.
func _tartu(lr: String, p: Vector3, vihje: Vector3) -> void:
	var inv := _me.transform.affine_inverse()
	var q := inv * p
	var kyyn: Vector3 = q - _me.bone_position("lowerarm" + lr)
	var f := Vector3(kyyn.x, 0, kyyn.z).normalized()
	Ote.tartu(_me, lr, POLE_R, q, Vector3.UP, Vector3.UP.cross(f) * (1.0 if lr == "_r" else -1.0), f, inv * vihje)


func _irrota() -> void:
	_me.clear_ik()
	_me.clear_grip("_r")
	_me.clear_grip("_l")


## Kulma _theta, jossa yhden käden otteen hahmo katsoo yleisöön (face) ja tanko jää sen oikealle puolelle: kasvojen
## suunta on kulkusuunta (-sin, cos) eli kulma _theta + 90°, käännettynä ONE_HAND_YAW tankoa kohti (xz-kulmassa +).
func _audience_theta() -> float:
	return atan2(_f().z, _f().x) - PI * 0.5 - ONE_HAND_YAW


## Hahmon oikea (+1) tai vasen (-1) sivu pelin avaruudessa.
func _side(s: float) -> Vector3:
	var b := Basis(Vector3.UP, _me.rotation.y)
	return b * Vector3(s, 0, 0)


func _press() -> void:
	if _phase != "wait":
		return
	var half: float = MOVES[_i].zone * 0.5
	var off := absf(_mark - 0.5)
	if off <= half:
		_hit = 1.0 - off / maxf(half, 0.001)
		_start_move()
	else:
		_slip()


func _start_move() -> void:
	_cur = MOVES[_i]
	_phase = "move"
	_pt = 0.0
	_me.play(_cur.anim, 0.25)
	var earn: float = 0.8 + _i * 0.5 + _hit * 1.2
	tips += earn
	_say = "%s! %s" % [_cur.nimi, CROWD.pick_random()]
	_say_t = 2.0
	_say_q.clear()  # intron juonto ei tule enää liikkeen jälkeen
	Sfx.play("whoosh", -6.0, randf_range(0.9, 1.1))
	if _hit > 0.6:
		Sfx.palaute("onnistuminen", -3.0)
	else:
		Sfx.play("coin", -8.0)
	for k in 1 + int(_hit * 3.0) + _i / 2:
		_throw_bill()


func _slip() -> void:
	_grip -= 1
	_phase = "slip" if _grip > 0 else "fall"
	_pt = 0.0
	_shake = 0.6
	_say_q.clear()
	Sfx.play("grunt", -4.0)
	if _phase == "fall":
		_irrota()
		_me.play("Death", 0.15)
		_say = "Ote petti! Tömähdys lavalle, ja yleisö ulvoo."
		_say_t = 3.0
		Sfx.play("body_fall", -2.0)
	else:
		_me.play("Hit_Chest", 0.1)
		_say = "%s Ote lipsuu (%d jäljellä)." % [BOOS.pick_random(), _grip]
		_say_t = 1.8


## Seteli lentää yleisöstä lavalle tangon juurelle (markan setelit: 20, 50 ja 100 mk).
func _throw_bill() -> void:
	var col: Color = [Color(0.55, 0.7, 0.85), Color(0.75, 0.6, 0.85), Color(0.55, 0.75, 0.5)].pick_random()
	var bill := MeshInstance3D.new()
	bill.mesh = BoxMesh.new()
	(bill.mesh as BoxMesh).size = Vector3(0.15, 0.004, 0.075)
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col * 0.25
	bill.material_override = m
	add_child(bill)
	var from := _f() * randf_range(2.2, 3.2) + _r() * randf_range(-1.5, 1.5) + Vector3.UP * 1.1
	var a := randf() * TAU
	var to := Vector3(cos(a), 0, sin(a)) * randf_range(0.35, 0.9) + Vector3.UP * 0.005
	bill.position = from
	_bills.append([bill, from, to, 0.0, randf_range(-6.0, 6.0)])


func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_say_t -= delta
	if _say_t <= 0.0 and not _say_q.is_empty():
		_say = _say_q.pop_front()
		_say_t = 2.6
	_shake = maxf(0.0, _shake - delta * 2.5)
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_end("lopetti")
		return
	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact"):
		_press()
	var speed := 1.1 + _i * 0.18 + drunk * 0.4
	_mark = clampf(absf(fmod(_t * speed, 2.0) - 1.0) + sin(_t * 6.3) * 0.07 * drunk, 0.0, 1.0)
	match _phase:
		"intro":
			_theta += delta * MOVES[0].spin
			_place(0.0)
			if _pt > 2.0:
				_phase = "wait"
				_pt = 0.0
		"wait":
			_theta += delta * 0.7
			_place(_cur.h[1] if _cur.h[1] < 0.2 else 0.0)
		"move":
			var k := clampf(_pt / MOVE_T, 0.0, 1.0)
			var h: float = lerpf(_cur.h[0], _cur.h[1], k)
			if _cur.anim == "Jump" and _cur.h[0] < 0.5:
				h += sin(k * PI) * 0.1
			_theta += delta * float(_cur.spin)
			if _cur.get("yleisoon", false):
				_theta = lerp_angle(_theta, _audience_theta(), 1.0 - exp(-4.0 * delta))
			_place(h)
			if _pt > MOVE_T:
				_i += 1
				_pt = 0.0
				if _i >= MOVES.size():
					_phase = "final"
					_irrota()
					_me.play("Dance", 0.3)
					_me.rotation.y = atan2(_f().x, _f().z) + PI  # -Z (Looksin etu) kohti face:a eli yleisöön päin
					_say = "Kumarrus! Yleisö taputtaa, ja lavalle sataa seteleitä."
					_say_t = 3.0
					_say_q.clear()
					Sfx.palaute("voitto")
					Sfx.play("aplodit", -2.0)
					var baari := get_parent()  # yleisö pöydissä ja portsari
					if baari != null and baari.get("_seated") != null:
						Riemu.juhli(self, baari._seated, 3, 4.5, false)
						Riemu.juhli(self, [baari.get("bouncer")], 2, 3.0, false)
					for n in 6:
						_throw_bill()
				else:
					_phase = "wait"
					_cur = MOVES[_i - 1] if MOVES[_i - 1].h[1] < 0.2 else MOVES[0]
					_me.play(_cur.anim if _cur.anim != "Dance" else "Idle", 0.3)
		"slip":
			_place(0.0)
			if _pt > 1.2:
				_phase = "wait"
				_pt = 0.0
				_cur = MOVES[0]
				_me.play("Walk_Formal", 0.3)
		"fall":
			_me.position = Vector3(cos(_theta), 0, sin(_theta)) * 0.75
			if _pt > 3.0:
				_end("putosi")
				return
		"final":
			if _pt > 3.0:
				_end("valmis")
				return
	for b in _bills:
		b[3] = minf(1.0, b[3] + delta * 1.4)
		var n: Node3D = b[0]
		var q: float = b[3]
		n.position = (b[1] as Vector3).lerp(b[2], q) + Vector3.UP * sin(q * PI) * 0.8
		n.rotation = Vector3(0, b[4] * q, (1.0 - q) * b[4] * 0.5)
	_cam.transform = _cam_base
	if _shake > 0.0:
		_cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.04
	_keys.set_text("%s %s   %s lopeta" % [Settings.cap("jump"), "liike nyt!" if _phase == "wait" else "odota", Settings.cap("mount")])
	_hud_c.queue_redraw()


func _end(result: String) -> void:
	if is_queued_for_deletion():
		return
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit(snappedf(tips, 0.1) if result != "lopetti" else snappedf(tips * 0.5, 0.1), result)
	queue_free()


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var font := ThemeDB.fallback_font
	var dots := "%d/3" % _grip
	var nm: String = MOVES[mini(_i, MOVES.size() - 1)].nimi
	var otsikko := "AMATÖÖRI-ILTA · liike %d/%d: %s · juomarahat %.2f mk · ote %s" % [mini(_i + 1, MOVES.size()),
		MOVES.size(), nm, tips, dots]
	var w1 := maxf(660.0, font.get_string_size(otsikko, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 40.0)  # teksti ei katkea
	MG.box(ci, Rect2(20, 14, w1, 44), Color(0.1, 0.03, 0.07, 0.85), 8, 0, Color(1.0, 0.3, 0.5), 2)
	ci.draw_string(font, Vector2(20, 44), otsikko, HORIZONTAL_ALIGNMENT_CENTER, w1, 18, Color(1, 0.93, 0.95))
	if _phase == "wait":
		var w := 460.0
		var r := Rect2((s.x - w) / 2.0, s.y - 88, w, 22)
		MG.box(ci, r.grow(6), Color(0.08, 0.04, 0.06, 0.85), 8)
		ci.draw_rect(r, Color(0.35, 0.1, 0.18))
		var zw: float = MOVES[_i].zone * w
		ci.draw_rect(Rect2(r.position.x + (w - zw) / 2.0, r.position.y, zw, r.size.y), Color(0.3, 0.85, 0.4))
		for bt in 9:  # tahtiviivat
			ci.draw_line(Vector2(r.position.x + w * bt / 8.0, r.position.y), Vector2(r.position.x + w * bt / 8.0, r.end.y), Color(1, 1, 1, 0.15), 1.0)
		var mx := r.position.x + _mark * w
		ci.draw_rect(Rect2(mx - 4, r.position.y - 8, 8, r.size.y + 16), Color(1, 1, 1))
		ci.draw_string(font, Vector2(r.position.x, r.position.y - 14), "RYTMI: seuraava liike %s" % MOVES[_i].nimi,
			HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(1, 0.93, 0.95))
	if _say_t > 0.0:
		var w2 := clampf(font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 48.0, 620.0, s.x - 40.0)
		MG.box(ci, Rect2((s.x - w2) / 2.0, 72, w2, 46), Color(0.98, 0.93, 0.9, 0.95), 10, 4, Color(0.45, 0.1, 0.2), 2)
		ci.draw_string(font, Vector2((s.x - w2) / 2.0, 102), _say, HORIZONTAL_ALIGNMENT_CENTER, w2, 19, Color(0.25, 0.06, 0.12))
