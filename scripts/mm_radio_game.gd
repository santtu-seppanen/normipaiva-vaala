extends Node3D
## Leijonien MM-kulta mökin tuvan radiossa (#111 idea 3): sunnuntai-iltana 7.5.1995 Suomi voitti MM-finaalin Ruotsia
## vastaan Tukholman Globenissa 4–1 (ensimmäinen MM-kulta). Santtu kuuntelee finaalia sohvalta Santun
## transistoriradiosta (mokki_interior.gd _build_radio, lipaston päällä), ja Neittävällä kuuluvuus heittelee:
## pelaaja kääntää teleskooppiantennia (A/D), jotta selostus kuuluu. Paras suunta vaeltaa ja välillä hyppää (katkos).
## Kun maali tulee, kuuluvuuden pitää olla hyvä: muuten Santtu huutaa "mitä tapahtui" ja tilanne selviää vasta myöhemmin.
## Ensimmäisellä erätauolla Santtu pyytää keittämään kahvit (E).
## Maalit (ottelupöytäkirja, IHLC): Peltonen 8.07 (Niinimaa), Peltonen 37.39 (Lehtinen), Peltonen 39.56 (Koivu,
## Strömberg), Jutila 42.52 (Peltonen, Koivu), Ruotsi: Bergqvist 43.58. Maalissa Myllys. Selostus on keksitty.
## Ottelu tiivistetään: erä 50 s, tauko 12 s (yhteensä n. 3 min). Hahmot ja paikka ovat mökin tuvasta (oikea 3D-paikka),
## kamera rajataan laskemalla (radio keskellä ja isona, Santtu ja pelaaja näkyvät).
## Koordinaatit: mökin sisätilan paikallinen kehys (tämä solmu on mokki_interior.gd:n lapsi origossa).
## finished(result: {"heard": kuultujen Suomen maalien määrä, "coffee": bool, "quit": bool}).

signal finished(result: Dictionary)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Riemu := preload("res://scripts/riemu.gd")

const PERIOD_S := 50.0
const BREAK_S := 12.0
const END_S := PERIOD_S * 3.0 + BREAK_S * 2.0
const TURN := 1.3  # antennin kääntönopeus (rad/s)
const HEAR_Q := 0.5  # maali kuuluu, kun kuuluvuus on vähintään tämä
## Maalit: [minuutti, joukkue, rakennus (3 s ennen), maalihuuto, tilanne]
const GOALS := [
	[8.0 + 7.0 / 60.0, "FIN", "Niinimaa kääntää kiekon siniviivalta, Peltonen tulee vapaana...",
		"MAALI! Ville Peltonen! Suomi johtaa 1–0!", [1, 0]],
	[37.0 + 39.0 / 60.0, "FIN", "Lehtinen kuljettaa kulmasta, syöttö maalin eteen, Peltonen...",
		"MAALI! Peltonen toistamiseen! 2–0!", [2, 0]],
	[39.0 + 56.0 / 60.0, "FIN", "Vielä ennen erätaukoa: Koivu, Strömberg, ja Peltonen...",
		"MAALI! Hattutemppu! Ville Peltonen, 3–0!", [3, 0]],
	[42.0 + 52.0 / 60.0, "FIN", "Koivu ja Peltonen pyörittävät, Jutila nousee siniviivalle, laukaus...",
		"MAALI! Timo Jutila! 4–0, Globen on hiljaa!", [4, 0]],
	[43.0 + 58.0 / 60.0, "SWE", "Ruotsi hyökkää, Bergqvist maalin edessä...",
		"Ruotsi kaventaa, Bergqvist. 4–1.", [4, 1]],
]
const FILLER := [
	"Myllys torjuu varmasti, kiekko kulmaan.", "Ruotsi painostaa, mutta Suomen puolustus pitää.",
	"Kiekko kiertää laitaa pitkin, aloitus Ruotsin päädyssä.", "Koivu vie kiekon keskialueen läpi.",
	"Jäähy Ruotsille, Suomi pääsee ylivoimalle.", "Globenissa on kolmetoistatuhatta katsojaa.",
	"Lehtinen karvaa ja voittaa kiekon.", "Kaunis laukaus, mutta Östlund on paikallaan.",
	"Suomen kannattajat laulavat yläkatsomossa.", "Peltonen tänään hurjassa vireessä.",
	"Aitio täynnä, kuningasperhekin seuraa.", "Kiekko lasin yli, katkos.",
]
const SANTTU_MISS := ["MITÄ TAPAHTUI?! Kääntele sitä antennia!", "Mitä se sano? Kuka teki?!", "Ei kuulu mitään! Antenni!"]
const SANTTU_GOAL := ["MAALIII! Peltonen, sää oot kuningas!", "JES! Kuulitko tuon?!", "Nyt se tulee, nyt se tulee! MAALI!"]

var room: Node3D  # mokki_interior.gd
var drunk := 0.0
var bot := false  # testi: ohjaus steer-muuttujasta, ei näppäimiä
var steer := 0.0
var bot_press := false

var _t := 0.0
var _phase := "erä"  # erä | tauko | loppu
var _ant := 0.0  # antennin kierto (rad)
var _q := 1.0  # kuuluvuus 0..1
var _hop := 0.0  # katkos: suunnan hyppäys
var _hop_t := 6.0
var _known := [0, 0]  # tilanne, jonka kuulija tietää
var _goal_i := 0
var _goal_q: Array = []  # kuuluvuus maalin hetkellä (kirjataan)
var _heard := 0
var _missed_recap := false
var _recap_t := -1.0
var _coffee := false
var _asked_coffee := false
var _line := ""
var _line_id := 0
var _line_t := 0.0
var _filler_t := 4.0
var _noise_t := 0.0
var _ended := false
var _end_t := 0.0
var _cheer_t := 0.0

var _santtu: Node3D
var _me: Node3D
var _bubble: Label3D
var _bubble_t := 0.0
var _cup: Node3D
var _cam: Camera3D
var _me_yaw := 0.0
var _santtu_y := 0.0
var _prev_cam: Camera3D
var _hud: CanvasLayer
var _ui: Control
var _keys: Control
var _font: Font

## Santun istuin: vuodesohvan (x -2,3..-0,3, z 2,825..3,675) pehmusteen pinta 0,54; etupuoli -Z (tupaan).
const RADIO_PX := 170.0  # radion leveys ruudulla (Santtu sohvalla 3 m päässä mahtuu kuvaan)
const SEAT := Vector3(-0.5, 0.54, 3.12)  # lantio niin lähellä sohvan etureunaa (z 2,825), että sääret roikkuvat sen edessä
const SEAT_FRONT := Vector3(0, 0, -1)
## Pelaaja seisoo lipaston edessä radioon päin (+X), oikea käsi antennin nivelellä.
const ME_POS := Vector3(0.26, 0, 0.9)  # lipaston etukulman vieressä antennin puolella, käsi ylettyy nivelelle


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_ant = 0.0
	_santtu = Looks.make(self, Mokki.SANTTU_LOOK)
	_seat_santtu()
	_me = Looks.make(self, Looks.player())
	_me.position = ME_POS
	var to_radio := (_ant_base() - ME_POS) * Vector3(1, 0, 1)
	_me_yaw = B.yaw_to(to_radio.normalized())
	_me.rotation.y = _me_yaw
	_me.play("Idle", 0.0)
	_bubble = B.bubble(self, SEAT + Vector3(0, 1.08, 0), Color.WHITE, 0.7)
	_cup = Node3D.new()
	_cup.position = room.RADIO_POS + Vector3(0.0, 0.0, -0.28) if room != null else Vector3.ZERO
	add_child(_cup)
	B.mesh(_cup, B.cyl(0.04, 0.035, 0.09, 12), Vector3(0, 0.045, 0), Color(0.92, 0.9, 0.85))
	B.mesh(_cup, B.cyl(0.035, 0.035, 0.005, 12), Vector3(0, 0.088, 0), Color(0.2, 0.12, 0.06))  # kahvi
	B.mesh(_cup, B.boxm(Vector3(0.01, 0.05, 0.03)), Vector3(0.045, 0.05, 0), Color(0.92, 0.9, 0.85))  # korva
	_cup.visible = false
	_prev_cam = get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.current = true
	_frame_cam()
	if room != null and room.get("portal_extras") != null:
		room.portal_extras.visible = true  # katto ja seinien yläosat: kamera on tuvassa, ei nukkekodin ulkopuolella (V-756)
	_build_hud()
	_say_line("Radio Suomi, Globen, Tukholma. MM-finaali: Suomi–Ruotsi. Kiekko on irti!")
	_santtu_say("Nyt hiljaa! Leijonat finaalissa. Pidä se antenni kohallaan.", 3.0)
	if room != null and room.radio_dial != null:
		(room.radio_dial.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.7, 0.3)


func _seat_santtu() -> void:
	_santtu.play("Sitting_Idle", 0.0)  # ilman sekoitusta: seat mittaa lantion istuma-asennosta
	Pose.seat(_santtu, SEAT_FRONT, SEAT)
	Pose.feet_to_floor(_santtu, 0.0, SEAT_FRONT)


# --- Rajaus ------------------------------------------------------------------------------------------------------

## Kamera lasketaan: radio n. 260 px leveänä ja vähän keskeltä alas, Santun ja pelaajan päät ruudulla; silmä tuvassa
## (kalusteiden yläpuolella, seinien sisällä). Haetaan kulma, etäisyys ja korkeus ruudukosta.
func _frame_cam() -> void:
	var size := Vector2(get_viewport().get_visible_rect().size)
	var rc := _radio_center()
	var right := _radio_right()
	var s_head := SEAT + Vector3(0, 0.75, 0)
	var m_head := ME_POS + Vector3(0, 1.65, 0)
	var best := INF
	var best_eye := rc + Vector3(-1.6, 0.6, 0)
	for ai in 36:
		var a := ai * TAU / 36.0
		var dir := Vector3(cos(a), 0, sin(a))
		for di in 10:
			var d := 1.2 + di * 0.15
			for hi in 5:
				var eye := rc + dir * d + Vector3(0, 0.35 + hi * 0.15, 0)
				if eye.x > 0.4 or eye.x < -6.5 or eye.z < -1.6 or eye.z > 3.5:
					continue
				var look := rc.lerp(s_head, 0.25) + Vector3(0, -0.1, 0)
				_cam.look_at_from_position(to_global(eye), to_global(look))
				if _cam.is_position_behind(to_global(rc)) or _cam.is_position_behind(to_global(s_head)):
					continue
				var a2 := _cam.unproject_position(to_global(rc - right * 0.18))
				var b2 := _cam.unproject_position(to_global(rc + right * 0.18))
				var c2 := (a2 + b2) / 2.0
				var sh := _cam.unproject_position(to_global(s_head))
				var mh := _cam.unproject_position(to_global(m_head))
				var err := absf(a2.distance_to(b2) - RADIO_PX) / RADIO_PX + absf(c2.y / size.y - 0.6) + absf(c2.x / size.x - 0.45) * 0.5
				var inner := Rect2(size * Vector2(0.08, 0.32), size * Vector2(0.84, 0.6))  # HUD ja puhekupla mahtuvat yläpuolelle
				err += 0.0 if inner.has_point(sh) else 3.0
				err += 0.0 if Rect2(Vector2.ZERO, size).has_point(mh) else 1.0
				err += 3.0 * (_me_blocks(eye, rc) + _me_blocks(eye, s_head) + _me_blocks(eye, SEAT + Vector3(0, 0.3, 0)))
				if err < best:
					best = err
					best_eye = eye
	_cam.look_at_from_position(to_global(best_eye), to_global(rc.lerp(s_head, 0.25) + Vector3(0, -0.1, 0)))


## 1, jos pelaajan vartalo (pystylieriö r 0,3) on silmän ja kohteen välissä.
func _me_blocks(eye: Vector3, p: Vector3) -> float:
	var seg := p - eye
	for i in 8:
		var q := ME_POS + Vector3(0, 0.25 + i * 0.2, 0)
		var k := clampf((q - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
		if k < 0.97 and (eye + seg * k).distance_to(q) < 0.3:
			return 1.0
	return 0.0


## Antennin nivel tuvan koordinaateissa.
func _ant_base() -> Vector3:
	if room == null or room.radio_ant == null:
		return Vector3(0.71, 1.0, 0.62)
	return room.radio.transform * room.radio_ant.position


func _radio_center() -> Vector3:
	if room == null:
		return Vector3(0.68, 0.9, 0.45)
	return room.radio.position + Vector3(0, 0.1, 0)


func _radio_right() -> Vector3:
	if room == null:
		return Vector3(0, 0, -1)
	return room.radio.basis.x.normalized()


# --- Kulku -------------------------------------------------------------------------------------------------------

## Pelin aika -> [vaihe, erä (1..3), ottelun minuutti].
static func clock_at(t: float) -> Array:
	for p in 3:
		var s := p * (PERIOD_S + BREAK_S)
		if t < s + PERIOD_S:
			return ["erä", p + 1, p * 20.0 + (t - s) / PERIOD_S * 20.0]
		if t < s + PERIOD_S + BREAK_S and p < 2:
			return ["tauko", p + 1, (p + 1) * 20.0]
	return ["loppu", 3, 60.0]


## Ottelun minuutti -> pelin aika.
static func time_of(minute: float) -> float:
	var p := mini(int(minute / 20.0), 2)
	return p * (PERIOD_S + BREAK_S) + (minute - p * 20.0) / 20.0 * PERIOD_S


## Paras antennin suunta: vaeltaa hitaasti ja hyppää katkoksissa (Neittävän kuuluvuus, arvaus).
func best_dir() -> float:
	return 0.9 * sin(_t * 0.17) + 0.5 * sin(_t * 0.41 + 1.3) + _hop


func signal_q() -> float:
	var c := cos(wrapf(_ant - best_dir(), -PI, PI))
	return clampf(pow(maxf(c, 0.0), 4.0) * 1.08, 0.0, 1.0)


func _process(delta: float) -> void:
	if _ended:
		return
	_t += delta
	_bubble_t -= delta
	if _bubble_t <= 0.0:
		_bubble.text = ""
	var ck := clock_at(_t)
	var input := steer
	if not bot:
		input = clampf(Input.get_axis("left", "right") - Syote.rullan_veto(), -1.0, 1.0)  # rulla alas = oikealle, kuten valinnoissa
		if Lopetus.pyydetty(_phase != "loppu"):
			_finish(_phase != "loppu")  # ottelun jälkeen lopetus ei ole kesken lähtö (V-763)
			return
		if _phase == "loppu" and _end_t < 5.0 and Input.is_action_just_pressed("interact"):
			_finish(false)
			return
	input += sin(_t * 2.7) * drunk * 0.4
	_ant = wrapf(_ant + input * TURN * delta, -PI, PI)
	if room != null and room.radio_ant != null:
		room.radio_ant.rotation.y = _ant
	_hop_t -= delta
	var to_goal := time_of(GOALS[_goal_i][0]) - _t if _goal_i < GOALS.size() else 99.0
	if _hop_t <= 0.0 and to_goal > -1.0 and to_goal < 5.0:
		_hop_t = to_goal + 1.5  # ei katkosta juuri ennen maalia: pelaaja ehtii aina kääntää, jos pitää antennin kohdallaan
	elif _hop_t <= 0.0:
		_hop_t = randf_range(9.0, 16.0)
		_hop = randf_range(0.8, 1.4) * (1.0 if randf() < 0.5 else -1.0) if absf(_hop) < 0.1 else 0.0
	_q = lerpf(_q, signal_q(), minf(delta * 6.0, 1.0))
	_hand_on_antenna(absf(input) > 0.05)
	# Kohina: suhinaa, kun kuuluvuus on huono.
	_noise_t -= delta
	if _noise_t <= 0.0:
		_noise_t = 0.45
		if _q < 0.6:
			Sfx.play("wind", lerpf(-8.0, -22.0, _q / 0.6), randf_range(1.6, 2.2))
	if room != null and room.radio_dial != null:
		(room.radio_dial.material_override as StandardMaterial3D).albedo_color = Color(0.5, 0.35, 0.12).lerp(Color(1.0, 0.75, 0.35), _q)
	match ck[0]:
		"erä":
			_phase = "erä"
			_goals_tick()
			_filler_t -= delta
			if _filler_t <= 0.0 and _line_t <= 0.0:
				_filler_t = randf_range(4.0, 7.0)
				_say_line(FILLER.pick_random())
		"tauko":
			if _phase != "tauko":
				_phase = "tauko"
				var sc := _score_at(ck[2])
				_say_line("%d. erä on päättynyt. Tilanne %d–%d. Erätauon jälkeen jatketaan." % [ck[1], sc[0], sc[1]])
				_known = _score_at(ck[2]) if _q >= HEAR_Q else _known
				if ck[1] == 1:
					_asked_coffee = true
					_santtu_say("Erätauko. Keitä kahvit, mää pidän peukkuja.", 4.0)
				else:
					_santtu_say("Vielä erä. Älä nyt hengitäkään sen antennin suuntaan.", 4.0)
			if _asked_coffee and not _coffee and _phase == "tauko" and ck[1] == 1 and (bot_press or (not bot and Input.is_action_just_pressed("interact"))):
				_coffee = true
				_cup.visible = true
				Sfx.play("kaato", -6.0)
				_santtu_say("Kahvit! Sää oot kultaa, niinku Leijonatkin tänään.", 3.0)
		"loppu":
			if _phase != "loppu":
				_phase = "loppu"
				_end_t = 7.0
				_known = [4, 1]
				_say_line("Ottelu on päättynyt! Suomi on maailmanmestari! Leijonat, 4–1!")
				Sfx.palaute("voitto")
				_cheer(4.0)
				_santtu_say("MAAILMANMESTARIT! Tätä on odotettu koko ikä!", 5.0)
			_end_t -= delta
			if _end_t <= 0.0:
				_finish(false)
				return
	if _recap_t > 0.0:
		_recap_t -= delta
		if _recap_t <= 0.0 and _missed_recap:
			if _q >= HEAR_Q:
				_missed_recap = false
				_known = _score_at(clock_at(_t)[2])
				_say_line("...eli tilanne on nyt %d–%d." % _known)
			else:
				_recap_t = 1.5
	_tick_cheer(delta)
	_line_t -= delta
	bot_press = false
	_update_hud(ck)


func _goals_tick() -> void:
	if _goal_i >= GOALS.size():
		return
	var g: Array = GOALS[_goal_i]
	var tg := time_of(g[0])
	if _t >= tg - 3.0 and _line_id != _goal_i * 10 + 1 and _t < tg:
		_line_id = _goal_i * 10 + 1
		_line = g[2]
		_line_t = 3.0
	if _t >= tg:
		var q := _q
		_goal_q.append(q)
		_say_line(g[3])
		_line_t = 3.0
		if q >= HEAR_Q:
			_known = g[4]
			if g[1] == "FIN":
				_heard += 1
				Sfx.palaute("onnistuminen")
				Sfx.play("yleiso", lerpf(-16.0, -9.0, q))  # halli kuuluu radiosta
				_cheer(1.6)
				_santtu_say(SANTTU_GOAL[_goal_i % SANTTU_GOAL.size()], 2.5)
			else:
				Sfx.palaute("virhe")
				_santtu_say("No niin, ne teki yhen. Ei haittaa.", 2.5)
		else:
			_missed_recap = true
			_recap_t = 3.0
			Sfx.play("wind", -4.0, 1.4)
			_santtu_say(SANTTU_MISS[_goal_i % SANTTU_MISS.size()], 2.5)
		_goal_i += 1


func _last_goal_before(minute: float) -> int:
	var k := -1
	for i in GOALS.size():
		if GOALS[i][0] <= minute:
			k = i
	return k


func _score_at(minute: float) -> Array:
	var k := _last_goal_before(minute)
	return [0, 0] if k < 0 else GOALS[k][4].duplicate()


func _say_line(t: String) -> void:
	_line = t
	_line_id += 1000
	_line_t = 4.0


func _santtu_say(t: String, secs: float) -> void:
	_bubble.text = t
	_bubble_t = secs


func _kupla_kohtaan(p: Vector3) -> void:
	_bubble.rest = p
	_bubble.position = p


## Tuuletus: Santtu nousee sohvalta ja hyppää, pelaaja hyppää radion edessä; sitten takaisin.
func _cheer(secs: float) -> void:
	_cheer_t = secs
	_santtu.position = SEAT + SEAT_FRONT * 0.75 - Vector3(0, SEAT.y, 0)
	_kupla_kohtaan(_santtu.position + Vector3(0, 2.12, 0))  # seisovan pään yllä (istujan korkeus peitti kasvot)
	_santtu_y = _santtu.position.y
	_santtu.rotation.y = B.yaw_to(SEAT_FRONT)
	_santtu.clear_ik()  # istuma-asennon jalkojen IK pois seisomaan noustessa
	_santtu.play("Idle", 0.15)
	_me.play("Idle", 0.2)
	_me.rotation.y = _me_yaw + wrapf(B.yaw_to((to_local(_cam.global_position) - ME_POS) * Vector3(1, 0, 1)) - _me_yaw, -PI, PI) * 0.75  # kasvot kameraan ja Santtuun
	for s: String in ["_l", "_r"]:
		_me.clear_ik_chain("arm" + s)  # käsi irti antennista
	Riemu.juhli(self, [_santtu, _me], 3, secs, false)


func _tick_cheer(delta: float) -> void:
	if _cheer_t <= 0.0:
		return
	_cheer_t -= delta
	# Hyppy: polvet eivät jousta, joten loikka on matala ja nopea; pelaaja hyppää eri tahtiin.
	var hyppy := clampf(_cheer_t * 2.0, 0.0, 1.0)
	_santtu.position.y = _santtu_y + absf(sin(_t * 8.5)) * 0.13 * hyppy
	_me.position.y = ME_POS.y + absf(sin(_t * 7.3 + 1.0)) * 0.07 * hyppy
	if _cheer_t <= 0.0:
		_me.position.y = ME_POS.y
		_me.rotation.y = _me_yaw
	if _cheer_t <= 0.0 and not _ended:
		_seat_santtu()
		_kupla_kohtaan(SEAT + Vector3(0, 1.08, 0))
		_me.play("Idle", 0.3)


## Oikea käsi antennin nivelelle (IK), kun antennia käännetään; muuten käsi alas.
func _hand_on_antenna(turning: bool) -> void:
	if room == null or room.radio_ant == null or _cheer_t > 0.0:
		return
	var inv := _me.global_transform.affine_inverse()
	var tgt: Vector3 = room.radio_ant.global_position + Vector3(0, 0.02, 0)
	if turning or _t < 1.0:
		# Antennin puoleinen käsi (lähempi olkapää).
		var s := "_l" if _me.to_global(_me.bone_position("upperarm_l")).distance_to(tgt) < _me.to_global(_me.bone_position("upperarm_r")).distance_to(tgt) else "_r"
		var elbow: Vector3 = _me.to_global(_me.bone_position("upperarm" + s)) + Vector3(0, -0.35, 0)
		_me.set_ik("arm" + s, "upperarm" + s, "lowerarm" + s, "hand" + s, inv * tgt, inv * elbow)
	else:
		_me.clear_ik()


func _finish(quit: bool) -> void:
	if _ended:
		return
	_ended = true
	if room != null and room.radio_dial != null:
		(room.radio_dial.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.4, 0.15)
	if room != null and room.get("portal_extras") != null:
		room.portal_extras.visible = false
	if _prev_cam != null and is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit({"heard": _heard, "coffee": _coffee, "quit": quit, "goal_q": _goal_q})
	queue_free()


# --- Ruudun päällinen: tilanne ylhäällä, selostus laatikossa, kuuluvuusmittari ja näppäinohje ----------------------

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_hud.add_child(_ui)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)


func _update_hud(ck: Array) -> void:
	var k := "%s tai [Rulla] käännä antennia" % Settings.pair("left", "right")
	if _phase == "tauko" and _asked_coffee and not _coffee and ck[1] == 1:
		k += "   %s keitä kahvit" % Settings.cap("interact")
	if _phase == "loppu":
		k = "%s jatka" % Settings.cap("interact")
	else:
		k += "   %s lopeta" % Lopetus.cap()
	_keys.set_text(k)
	_ui.queue_redraw()


## Selostus kuuluvuuden mukaan: huonolla kuuluvuudella sanoja katoaa suhinaan.
func garbled(text: String, q: float, seed_i: int) -> String:
	if q >= 0.85:
		return text
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	var words := text.split(" ")
	var out: Array = []
	for w in words:
		out.append(w if rng.randf() < q * 1.15 else ["ksshh", "...", "shh", "khrr"][rng.randi() % 4])
	return " ".join(out)


func _draw_ui() -> void:
	var sz := _ui.size
	var ck := clock_at(_t)
	var mins: float = ck[2]
	var clock := "%d. erä %02d:%02d" % [ck[1], int(mins) % 20 if ck[0] == "erä" else 20, int(fmod(mins, 1.0) * 60.0) if ck[0] == "erä" else 0]
	if ck[0] == "tauko":
		clock = "%d. erätauko" % ck[1]
	elif ck[0] == "loppu":
		clock = "Loppu"
	var top := "MM-FINAALI · Globen · SUOMI %d – %d RUOTSI · %s" % [_known[0], _known[1], clock]
	var tw := 760.0
	_ui.draw_rect(Rect2(sz.x / 2.0 - tw / 2.0, 14, tw, 44), Color(0, 0, 0, 0.62))
	_ui.draw_string(_font, Vector2(sz.x / 2.0 - tw / 2.0, 46), top, HORIZONTAL_ALIGNMENT_CENTER, tw, 24, Color.WHITE)
	# Selostus laatikossa.
	var bw := minf(820.0, sz.x * 0.64)  # vasemmalla: Santun puhekupla mahtuu oikealle
	var bp := Vector2(24, sz.y - 150)  # alhaalla: pelaajan pää ja tuuletus jäävät näkyviin, kärki osoittaa radioon
	var ra := _cam.unproject_position(to_global(_radio_center())) + Vector2(0, 34)
	var kx := clampf(ra.x, bp.x + 40, bp.x + bw - 40)
	_ui.draw_colored_polygon(PackedVector2Array([Vector2(kx - 16, bp.y + 1), Vector2(kx + 16, bp.y + 1), Vector2(ra.x, bp.y - 34)]), Color(0.35, 0.25, 0.15))
	_ui.draw_rect(Rect2(bp, Vector2(bw, 64)), Color(0.96, 0.92, 0.8, 0.95))
	_ui.draw_rect(Rect2(bp, Vector2(bw, 64)), Color(0.35, 0.25, 0.15), false, 3.0)
	var shown := garbled(_line, _q, _line_id * 31 + int(_t * 1.5))
	_ui.draw_string(_font, bp + Vector2(16, 26), "RADIO:", HORIZONTAL_ALIGNMENT_LEFT, 90, 18, Color(0.45, 0.3, 0.15))
	_ui.draw_string(_font, bp + Vector2(16, 50), shown, HORIZONTAL_ALIGNMENT_LEFT, bw - 32, 22, Color(0.12, 0.08, 0.05))
	# Kuuluvuusmittari oikealla.
	var mp := Vector2(sz.x - 250, sz.y - 150)
	_ui.draw_rect(Rect2(mp - Vector2(12, 34), Vector2(224, 78)), Color(0, 0, 0, 0.55))
	_ui.draw_string(_font, mp + Vector2(0, -12), "kuuluvuus", HORIZONTAL_ALIGNMENT_LEFT, 200, 18, Color.WHITE)
	for i in 10:
		var on := _q >= (i + 0.5) / 10.0
		var col := Color(0.9, 0.25, 0.2) if i < 3 else (Color(0.95, 0.8, 0.2) if i < 5 else Color(0.3, 0.9, 0.4))
		_ui.draw_rect(Rect2(mp + Vector2(i * 20, 18 - i * 2.4), Vector2(15, 14 + i * 2.4)), col if on else Color(0.25, 0.25, 0.27))


## Testille: tila.
func state() -> Dictionary:
	return {"t": _t, "phase": _phase, "q": _q, "ant": _ant, "heard": _heard, "goal_i": _goal_i, "known": _known, "coffee": _coffee}
