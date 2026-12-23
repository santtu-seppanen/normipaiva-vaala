extends Node3D
## Kajaanin baari: kädenvääntö paperitehtaan Teron kanssa. A ja D vuorotellen tasaiseen tahtiin vääntää
## kättä omalle puolelle, Tero vääntää vastaan kasvavin aalloin. Liian hätäinen räpellys ja väärä nappi
## eivät auta. Voittaja on se, jonka puolelle käsi kaatuu (tai joka johtaa ajan loppuessa).
## Häviäjä tarjoaa kierroksen. finished(won) lopuksi; kutsuja poistaa solmun.

signal finished(won: bool)

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const MG := preload("res://scripts/mg_draw.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const HintBar := preload("res://scripts/hint_bar.gd")
const Tupari := preload("res://scripts/tupari_kohtaus.gd")  # tuoppi

const TIME := 20.0  # s
const PUSH := 0.07  # oikea painallus oikeaan tahtiin
const SLIP := 0.03  # väärä nappi
const TOO_FAST := 0.09  # s: nopeampi näpyttely on räpellystä
const TERO_FORCE := 0.2  # Teron perusvääntö (/s), kasvaa loppua kohti
const TABLE_Y := 0.77  # kannen keskikorkeus: olkapäät n. 18 cm kannen yläpuolella
const KANSI_Y := TABLE_Y + 0.03  # kannen yläpinta
const POYTA := Vector2(1.03, 0.56)  # kannen leveys ja syvyys: kapea vääntöpöytä, vartalot mahtuvat reunan taakse
const SEAT_Z := 0.6  # lantion etäisyys pöydän keskeltä (polvet pöydän alla)
const KYYNAR_UP := 0.05  # kyynärnivel kannen yläpuolella (kyynärpää painuu pehmeään tyynyyn)
const FOREARM_UP := 0.222  # ranteen korkeus kyynärnivelestä: kyynärvarsi n. 33° vastustajaa kohti
# Ote oikeasta kädenväännöstä (docs/minipelien-grafiikka.md): ranne suorana kämmen jatkaa kyynärvartta, joten kädet kohtaavat
# suorassa kulmassa. Peukalohangat ovat vastakkain, neljä sormea kiertää rivinä toisen peukalon tyven yli kämmenselälle ja
# peukalo painuu yläkautta samalle puolelle.
const OTE_SUUNTA := PI / 4.0  # rad: sormien suunta pystystä vastustajaa kohti
const OTE_VINO := {"index": 0.12, "middle": 0.24, "ring": 0.32, "pinky": 0.36}  # rad: taivutusakselin vinous; nyrkkiin taipuvat sormet kääntyvät peukalon tyveä kohti
const OTE_RANNE := Vector3(0.027, -0.067, 0.04)  # ranne otteen keskeltä (x kämmenselän puolelle, z omalle puolelle)
const OTE_RULLA := 0.2  # rad täydessä kulmassa: voittajan ranne kääntyy päälle, häviäjän taipuu taakse
const OTE_SORMET := {"index": [1.35, 0.3, 0.35], "middle": [1.1, 0.6, 0.55], "ring": [1.02, 0.35, 0.55], "pinky": [0.8, 0.35, 0.3]}  # koukistus (rad)
const OTE_PEUKALO := [Vector3(0.84, 0.345, 0.415), Vector3(0.84, 0.47, 0.265), Vector3(0.26, 0.67, -0.695)]  # jänteiden suunnat (sormiin, kämmenestä ulos, etusormen puolelle)
const TAPPI := Vector3(0.44, 0.0, 0.03)  # vasemman käden tappi pöydän laidassa kosketustyynyn takana
const TAPPI_R := 0.015
const TAPPI_H := 0.125
const TAPPI_KAMMEN := Vector2(0.084, 0.031)  # tapin akseli käden luusta (sormien suuntaan, kämmenestä ulos): rystysten tyvessä
const TAPPI_SORMET := {"index": [1.08, 0.85, 0.35], "middle": [1.17, 0.87, 0.6], "ring": [1.08, 0.87, 0.5], "pinky": [0.75, 0.73, 0.45]}  # koukistus (rad)
const TAPPI_VINO := {"index": 0.0, "middle": 0.06, "ring": 0.12, "pinky": 0.18}
const TAPPI_PEUKALO := [Vector3(0.41, 0.8, 0.43), Vector3(0.69, 0.7, 0.2), Vector3(0.97, 0.18, 0.12)]  # tapin yli etusormen pään viereen
const LEPO_KYYNAR := 0.072  # lepäävän käden kyynärnivel kannen yläpuolella (kyynärvarren ja hihan paksuus)
const LEPO := Vector3(0.27, 0.056, 0.2)  # lepäävän oikean käden ranne: sivulle, kannen yläpuolelle ja omalle puolelle
const SIDE := 0.15  # hahmo oman kätensä vasemmalla puolella: olkapää kyynärpään linjassa, päät ohi toistensa
const IRTI_S := 0.75  # s tuloksesta: ote irtoaa
const SORMET_S := 0.22  # s: sormet aukeavat otteesta
const LEAN := 0.2  # kumarrus pöydän yli (rad, jaetaan kahdelle selkänikamalle)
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
var _kulho := Vector3.ZERO  # pähkinäkulhon paikka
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
	_cam.look_at_from_position(to_global(Vector3(1.55, 1.36, 0.75)), to_global(Vector3(0, TABLE_Y + 0.28, -0.05)), Vector3.UP)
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
	if _phase == "result" and _t > IRTI_S and not _irti:
		_ote_irti()
	if not _irti:
		_update_arms()
		_fist(_me)
		_fist(_tero)
	else:
		_tulos_kadet(_t - IRTI_S)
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


## Ote irti: voittaja tuulettaa, häviäjä nyökkää, ja baarin väki taputtaa.
func _ote_irti() -> void:
	_irti = true
	for ch: Node3D in [_me, _tero]:
		_fist(ch)  # lähtöasento on ote, ei animaation käsi
		ch.set_meta("alku_z", ch.position.z)
		for lr: String in ["_r", "_l"]:
			ch.set_meta("alku" + lr, ch.bone_position("hand" + lr))
			var keski: Vector3 = ((ch.bone_position("hand" + lr) as Vector3) + (ch.bone_position("upperarm" + lr) as Vector3)) / 2.0
			ch.set_meta("alkunapa" + lr, keski + ((ch.bone_position("lowerarm" + lr) as Vector3) - keski) * 3.0)
			var sk: Skeleton3D = ch.skeleton
			ch.set_meta("alkukanta" + lr, ((ch.model.transform * sk.transform).basis * sk.get_bone_global_pose(sk.find_bone("hand" + lr)).basis).get_rotation_quaternion())
	var won := _angle > 0.0
	Riemu.juhli(self, [_me if won else _tero], 3, 2.3, false)  # kädet omalla IK:lla: riemu antaa vain ilmeen
	Riemu.juhli(self, [_tero if won else _me], 0, 1.3, false)
	Riemu.juhli(self, _katsojat, 2, 2.4)


## Kädet otteen jälkeen (u = s irtoamisesta): voittaja nostaa molemmat ylös ja laskee oikean pöydälle ja vasemman tappiin,
## häviäjän oikea käsi jää pöydälle ja vasen tappiin. Molemmat lähtevät kannen yläpuolelta eivätkä käy sen alla
## (animaation kädet kulkisivat pöydän läpi).
func _tulos_kadet(u: float) -> void:
	for ch: Node3D in [_me, _tero]:
		var voittaja := (ch == _me) == (_angle > 0.0)
		var k := 1.0 - smoothstep(0.0, 0.5, u)
		var noja := float(ch.get_meta("noja")) * 0.5 * k  # siitä, mihin vääntö jäi: ei hyppyä irtoamisessa
		ch.set_override("spine_01", Vector3.RIGHT, -noja)
		ch.set_override("spine_03", Vector3.RIGHT, -noja)
		ch.position.z = lerpf(float(ch.get_meta("seat_z")), float(ch.get_meta("alku_z")), k)
		var yla := (smoothstep(0.0, 0.4, u) * (1.0 - smoothstep(1.9, 2.5, u))) if voittaja else 0.0
		var irti := smoothstep(0.0, 0.4 if voittaja else 0.6, u)
		for lr: String in ["_r", "_l"]:
			var puoli := 1.0 if lr == "_r" else -1.0
			var olka: Vector3 = ch.bone_position("upperarm" + lr)
			var l: float = float(ch.get_meta("olkavarsi")) + float(ch.get_meta("kyynarvarsi"))
			var ylos := olka + Vector3(puoli * 0.3, 0.84 + 0.07 * sin(u * 13.0), -0.16) * l
			var lepo := _lepo(ch, lr)
			var kaari := 0.07 * sin(irti * PI) if lr == "_r" or voittaja else 0.0  # kaari kannen yli
			var kohde: Vector3 = (ch.get_meta("alku" + lr) as Vector3).lerp(lepo.origin.lerp(ylos, yla), irti) + Vector3(0, kaari, 0)
			var napa := _kyynarnapa(ch, lr, kohde).lerp(olka + Vector3(puoli * 0.6, 0.1, -0.1), yla)
			napa = (ch.get_meta("alkunapa" + lr) as Vector3).lerp(napa, irti)
			napa = _kyynarnapa(ch, lr, kohde, napa)
			var kanta := lepo.basis.get_rotation_quaternion().slerp(Quaternion(Pose.palm_basis(ch, lr, Vector3(puoli * 0.15, 1.0, -0.1), Vector3(-puoli, 0.0, -1.0))), yla)
			kanta = (ch.get_meta("alkukanta" + lr) as Quaternion).slerp(kanta, irti)  # ote aukeaa liukuen, ei yhdessä ruudussa
			_kasi(ch, lr, Transform3D(Basis(kanta), kohde), napa)
			if lr == "_r":
				_sormet(ch, lr, lerpf(1.0, 0.25, smoothstep(0.0, SORMET_S, u)) if yla < 0.99 else 0.15)
			else:
				_sormet(ch, lr, 1.0 - 0.85 * smoothstep(0.0, 0.25, yla))


## Käden lepopaikka hahmon avaruudessa (käden luu): oikea pöydällä kyljellään, vasen tapissa.
func _lepo(ch: Node3D, lr: String) -> Transform3D:
	var inv := ch.transform.affine_inverse()
	var s := signf(ch.position.z)
	if lr == "_l":
		var p := Vector3(-TAPPI.x * s, KANSI_Y + 0.062, TAPPI.z * s)
		return Ote.kasi(ch.get_meta("ote_l"), inv * p, Vector3.UP, Vector3(0.8, 0.0, -0.6), Vector3(0.0, 0.0, -1.0))
	return Transform3D(_lepokanta(ch), inv * Vector3(LEPO.x * s, KANSI_Y + LEPO.y, LEPO.z * s))


## Kyynärpään suunta (IK:n napa): kyynärpää kiertää olkapään ja ranteen välistä akselia ympyrällä. Siitä otetaan toiveen
## suuntainen piste (oletus: suoraan ulkosivulle), mutta vähintään LEPO_KYYNAR kannen yläpuolelta: arvattu suunta veisi
## kyynärpään kannen sisään.
func _kyynarnapa(ch: Node3D, lr: String, ranne: Vector3, toive := Vector3.INF) -> Vector3:
	var olka: Vector3 = ch.transform * (ch.bone_position("upperarm" + lr) as Vector3)
	var w := ch.transform * ranne
	var u := float(ch.get_meta("olkavarsi"))
	var l := float(ch.get_meta("kyynarvarsi"))
	var d := clampf(olka.distance_to(w), 0.05, u + l - 0.002)
	var akseli := (w - olka).normalized()
	var pitkin := (u * u - l * l + d * d) / (2.0 * d)
	var keski := olka + akseli * pitkin
	var sade := sqrt(maxf(u * u - pitkin * pitkin, 0.0001))
	var ulos := akseli.cross(Vector3.UP).normalized()  # vaakasuora
	if ulos.x * signf(olka.x) < 0.0:
		ulos = -ulos
	var ylos := (Vector3.UP - akseli * akseli.y).normalized()
	var alin := clampf((KANSI_Y + LEPO_KYYNAR - keski.y) / (sade * maxf(ylos.y, 0.05)), -1.0, 1.0)
	var c := alin
	var puoli := 1.0
	if toive != Vector3.INF:
		var v := ch.transform * toive - keski
		var k := Vector2(v.dot(ylos), v.dot(ulos)).normalized()
		c = maxf(k.x, alin)
		puoli = 1.0 if k.y >= 0.0 else -1.0
	return ch.transform.affine_inverse() * (keski + (ylos * c + ulos * puoli * sqrt(maxf(1.0 - c * c, 0.0))) * 0.6)


## Lepäävä oikea käsi kyljellään (pikkusormen puoli pöytää vasten, peukalo ylhäällä, kämmen itseen päin): kämmen alaspäin
## peukalo roikkuisi 4 cm ranteen alla kannen sisässä.
func _lepokanta(ch: Node3D) -> Basis:
	return Pose.palm_basis(ch, "_r", Vector3(-0.95, 0.27, -0.3), Vector3(-0.3, 0.0, 0.95))


func _kasi(ch: Node3D, lr: String, kasi: Transform3D, napa: Vector3) -> void:
	var k := "arm" + lr
	ch.set_ik(k, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, kasi.origin, napa)
	ch.set_ik_orient(k, kasi.basis, 1.0)


## Kädet: kyynärpäät tyynyillä omalla puolellaan, kyynärvarret otteeseen. Kulma kaataa otetta kyynärpäiden kautta kulkevan
## akselin ympäri voittajan vasemmalle. Vasen käsi puristaa tappia.
func _update_arms() -> void:
	_reach(_tero, -1.0, LEAN + maxf(0.0, -_angle) * 0.15)
	_reach(_me, 1.0, LEAN - clampf(_angle, 0.0, 0.3) * 0.24)  # voitolla selkä suoristuu: lakin lippa jäisi muuten kaatuvien kourien tielle
	for ch: Node3D in [_me, _tero]:
		var t := _lepo(ch, "_l")
		_kasi(ch, "_l", t, _kyynarnapa(ch, "_l", t.origin))


## Oikean käden luun asento otteessa pelin avaruudessa (s = 1 pelaaja +z, -1 Tero). Kädet ovat yksi jäykkä pari, jota
## kulma kääntää: toisen käsi on toisen 180° kierros otteen keskilinjan ympäri, joten sormet pysyvät toisen pinnalla.
func _ote(ch: Node3D, s: float) -> Transform3D:
	var a := _angle * 1.2
	var keski := Vector3(0, KANSI_Y + KYYNAR_UP, 0) + Basis(Vector3.BACK, a) * Vector3(0, FOREARM_UP - OTE_RANNE.y, 0)
	var g := Basis(Vector3.BACK, a + clampf(_angle, -1.0, 1.0) * OTE_RULLA)
	var inv := ch.transform.basis.inverse()
	var kanta := Pose.palm_basis(ch, "_r", inv * (g * Vector3(0, cos(OTE_SUUNTA), -sin(OTE_SUUNTA) * s)), inv * (g * Vector3(-s, 0, 0)))
	return Transform3D(ch.transform.basis * kanta, keski + g * Vector3(OTE_RANNE.x * s, OTE_RANNE.y, OTE_RANNE.z * s))


## Oikea käsi otteeseen. Kyynärpää on tyynyllä akselilla x = 0, ja sen etäisyys lasketaan kyynärvarren mitasta. Hahmo liukuu
## jakkarallaan niin, että olkapää on tarkalleen olkavarren mitan päässä kyynärpäästä: muuten kyynärpää painuisi kannen läpi
## tai nousisi ilmaan.
func _reach(ch: Node3D, s: float, lean: float) -> void:
	var kasi := _ote(ch, s)
	var y := KANSI_Y + KYYNAR_UP
	var w := kasi.origin
	var elbow := Vector3(0, y, w.z + s * sqrt(maxf(pow(float(ch.get_meta("kyynarvarsi")), 2.0) - w.x * w.x - (w.y - y) * (w.y - y), 0.0)))
	var shoulder := to_local(ch.to_global(ch.bone_position("upperarm_r")))
	var d := shoulder - elbow
	var vaaka := sqrt(maxf(pow(float(ch.get_meta("olkavarsi")), 2.0) - d.y * d.y - d.x * d.x, 0.0))
	var paikka: float = ch.position.z + clampf(elbow.z + s * vaaka - shoulder.z, -0.05, 0.05) * 0.5
	ch.position.z = clampf(paikka, float(ch.get_meta("seat_z")) - 0.15, float(ch.get_meta("seat_z")) + 0.15)
	var inv := ch.transform.affine_inverse()
	var keski := (shoulder + w) / 2.0
	_kasi(ch, "_r", inv * kasi, inv * (keski + (elbow - keski) * 3.0))
	ch.set_meta("noja", lean)
	ch.set_override("spine_01", Vector3.RIGHT, -lean * 0.5)  # negatiivinen = eteen
	ch.set_override("spine_03", Vector3.RIGHT, -lean * 0.5)


## Käsi tarkasti otteen asentoon IK:n ja nivelrajojen jälkeen: kädet ovat pari, joten asteenkin ero veisi sormet toisen
## käden sisään. Ajetaan joka ruutu.
func _fist(ch: Node3D) -> void:
	var sk: Skeleton3D = ch.skeleton
	var to_char: Basis = (ch.model.transform * sk.transform).basis
	ch._set_global_rot(sk.find_bone("hand_r"), to_char.inverse() * ch.transform.basis.inverse() * _ote(ch, signf(ch.position.z)).basis)
	_sormet(ch, "_r", 1.0)
	_sormet(ch, "_l", 1.0)


## Oikean käden sormien paikalliset kierrot otteessa (luu -> Quaternion, kuten Ote.solve). Sormen kaikki nivelet taipuvat saman,
## kämmenen poikki kulkevan akselin ympäri. (Nivel kerrallaan jänteen suunnasta laskettu akseli kääntyi, kun jänne osoitti
## kämmenen normaalin suuntaan, ja etusormi jäi törröttämään.) Peukalon jänteet suunnataan OTE_PEUKALOn suuntiin.
static func ote_kierrot(ch: Node3D, lr: String, sormet: Dictionary, vino: Dictionary, peukalo := []) -> Dictionary:
	var sk: Skeleton3D = ch.skeleton
	var h: Dictionary = Ote.hand_frame(sk, lr)
	var out := {}
	if h.is_empty():
		return out
	var inv: Transform3D = h.inv
	var poikki := (h.f as Vector3).cross(h.n).normalized()  # + = sormet kohti kämmentä
	for f: String in sormet:
		var akseli := poikki * cos(float(vino[f])) + (h.f as Vector3) * sin(float(vino[f])) * signf(poikki.dot(h.a))
		var edellinen := Basis()  # emon kierto käden avaruudessa taivutuksen jälkeen
		var emo_lepo := Basis()
		var summa := 0.0
		# Sormet yhteen: lepoasennon harotus pois kääntämällä sormi kämmenen tasossa muiden suuntaiseksi.
		var tyvi := (inv * sk.get_bone_global_rest(sk.find_bone(f + "_01" + lr))).origin
		var d := (inv * sk.get_bone_global_rest(sk.find_bone(f + "_03" + lr))).origin - tyvi
		d = (d - (h.n as Vector3) * d.dot(h.n)).normalized()
		var yhteen := Basis(Quaternion(d, h.f))
		for k in 3:
			var i := sk.find_bone("%s_0%d%s" % [f, k + 1, lr])
			summa += float(sormet[f][k])
			var lepo := (inv * sk.get_bone_global_rest(i)).basis.orthonormalized()
			if k == 0:
				emo_lepo = (inv * sk.get_bone_global_rest(sk.get_bone_parent(i))).basis.orthonormalized()
				edellinen = emo_lepo
			var nyt := Basis(akseli, summa) * yhteen * lepo
			out[i] = (edellinen.inverse() * nyt).get_rotation_quaternion()
			edellinen = nyt
	var kierto := Basis()
	for k in peukalo.size():
		var i := sk.find_bone("thumb_0%d%s" % [k + 1, lr])
		var seur := sk.find_bone(("thumb_0%d" % (k + 2) if k < 2 else "thumb_04_leaf") + lr)
		var g := inv * sk.get_bone_global_rest(i)
		var emo := (inv * sk.get_bone_global_rest(sk.get_bone_parent(i))).basis.orthonormalized()
		var suunta := (kierto * ((inv * sk.get_bone_global_rest(seur)).origin - g.origin)).normalized()
		var d: Vector3 = peukalo[k]
		var halu := ((h.f as Vector3) * d.x + (h.n as Vector3) * d.y + (h.a as Vector3) * d.z).normalized()
		var uusi := Basis(Quaternion(suunta, halu)) * kierto
		out[i] = ((kierto * emo).inverse() * (uusi * g.basis.orthonormalized())).get_rotation_quaternion()
		kierto = uusi
	return out


## Sormet otteen painolla w (1 = puristaa, 0 = suorat).
func _sormet(ch: Node3D, lr: String, w: float) -> void:
	if absf(float(ch.get_meta("sormet" + lr, -1.0)) - w) < 0.001:
		return
	ch.set_meta("sormet" + lr, w)
	ch.set_grip(lr, Ote.osittain(ch, (ch.get_meta("ote" + lr) as Dictionary).rots, w))


## Pöydän kansi reunalistoineen (testin läpimenotarkistus ja vasemman käden paikka).
func kansi() -> AABB:
	return AABB(Vector3(-POYTA.x / 2.0, TABLE_Y - 0.03, -POYTA.y / 2.0), Vector3(POYTA.x, 0.06, POYTA.y))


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
	# Vääntöpöytä: paksu kansi, vaalea reuna, kyynärpää- ja kosketustyynyt, valurautajalka ja olutaluset.
	B.mesh(h, B.boxm(Vector3(POYTA.x - 0.03, 0.045, POYTA.y - 0.03)), Vector3(0, TABLE_Y + 0.0075, 0), wood.lightened(0.1))
	for k in 5:
		B.mesh(h, B.boxm(Vector3(POYTA.x - 0.03, 0.0012, 0.004)), Vector3(0, TABLE_Y + 0.0305, (k - 2) * 0.1), wood.darkened(0.3))
	for sz: float in [-1.0, 1.0]:
		B.mesh(h, B.boxm(Vector3(POYTA.x - 0.01, 0.06, 0.02)), Vector3(0, TABLE_Y, sz * (POYTA.y / 2.0 - 0.01)), wood.darkened(0.15))
	for sx: float in [-1.0, 1.0]:
		B.mesh(h, B.boxm(Vector3(0.02, 0.06, POYTA.y)), Vector3(sx * (POYTA.x / 2.0 - 0.01), TABLE_Y, 0), wood.darkened(0.15))
	var nahka := Color(0.36, 0.07, 0.06)
	for s: float in [-1.0, 1.0]:  # pehmeät tyynyt: kyynärpää ja kaatuva käsi saavat painua niihin
		for v: Array in [[Vector3(0.16, 0.022, 0.15), Vector3(0, KANSI_Y + 0.011, s * 0.19)], [Vector3(0.09, 0.07, 0.22), Vector3(s * 0.305, KANSI_Y + 0.035, 0)]]:
			var koko: Vector3 = v[0]
			var pohja: Vector3 = (v[1] as Vector3) - Vector3(0, koko.y / 2.0, 0)
			B.mesh(h, B.boxm(Vector3(koko.x + 0.012, 0.006, koko.z + 0.012)), pohja + Vector3(0, 0.003, 0), wood.darkened(0.45))  # pohjalevy
			# Nahkatyyny: pyöristyvä yläreuna kahdessa portaassa ja kaksi nappia.
			for k in 3:
				var kav := [0.0, 0.006, 0.016][k] as float
				var kor := koko.y * ([0.8, 0.92, 1.0][k] as float)
				B.mesh(h, B.boxm(Vector3(koko.x - kav, kor, koko.z - kav)), pohja + Vector3(0, kor / 2.0, 0), nahka.lightened(0.05 * k)).set_meta("pehmea", true)
			for z: float in [-0.25, 0.25]:
				B.mesh(h, B.cyl(0.004, 0.005, 0.003, 10), pohja + Vector3(0, koko.y + 0.0005, z * koko.z), nahka.darkened(0.4))
		# Tappi vasemmalle kädelle: laippa, teräsvarsi ja nuppi.
		var tp0 := Vector3(-TAPPI.x * s, KANSI_Y, TAPPI.z * s)
		var teras := Color(0.72, 0.73, 0.76)
		B.mesh(h, B.cyl(0.026, 0.028, 0.006, 20), tp0 + Vector3(0, 0.003, 0), teras.darkened(0.25))
		B.mesh(h, B.cyl(TAPPI_R, TAPPI_R, TAPPI_H, 18), tp0 + Vector3(0, TAPPI_H / 2.0, 0), teras)
		B.mesh(h, B.sphere(TAPPI_R * 1.25, 16), tp0 + Vector3(0, TAPPI_H, 0), teras.lightened(0.15))
	var rauta := Color(0.12, 0.12, 0.13)
	B.mesh(h, B.cyl(0.035, 0.045, TABLE_Y - 0.05, 14), Vector3(0, TABLE_Y / 2.0, 0), rauta)
	for k in 4:
		B.mesh(h, B.boxm(Vector3(0.36, 0.035, 0.06)), Vector3(0, 0.02, 0), rauta, Vector3(0, 45.0 * k, 0))
	for tk: Vector2 in [Vector2(-0.45, -0.1), Vector2(0.45, 0.1)]:  # tuopit pöydän päässä, ei kameran, otteen eikä käsien tiellä
		B.mesh(h, B.cyl(0.05, 0.05, 0.004, 20), Vector3(tk.x, TABLE_Y + 0.033, tk.y), Color(0.9, 0.87, 0.75))
		var tp: Node3D = Tupari.tuoppi()
		tp.position = Vector3(tk.x, TABLE_Y + 0.035, tk.y)
		add_child(tp)
		_tuopit.append(tp)
	var kulho := Vector3(0.2, TABLE_Y + 0.05, -0.21)  # sivussa käsien ja kaatuvan otteen reiteiltä
	_kulho = kulho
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
	_bubble = B.bubble(self, Vector3(0.35, 1.5, -SEAT_Z), Color.WHITE)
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
	c.set_meta("olkavarsi", (c.bone_position("upperarm_r") as Vector3).distance_to(c.bone_position("lowerarm_r")))
	c.set_meta("kyynarvarsi", (c.bone_position("lowerarm_r") as Vector3).distance_to(c.bone_position("hand_r")))
	c.set_meta("ote_r", {"rots": ote_kierrot(c, "_r", OTE_SORMET, OTE_VINO, OTE_PEUKALO)})
	var tappi: Dictionary = Ote.solve(c, "_l", TAPPI_R, {"oblique": 0.12}, {"palm": -0.001})
	var kk: Dictionary = Ote.hand_frame(c.skeleton, "_l")
	tappi.center = (kk.f as Vector3) * TAPPI_KAMMEN.x + (kk.n as Vector3) * TAPPI_KAMMEN.y + (kk.a as Vector3) * (tappi.center as Vector3).dot(kk.a)
	(tappi.rots as Dictionary).merge(ote_kierrot(c, "_l", TAPPI_SORMET, TAPPI_VINO, TAPPI_PEUKALO), true)
	c.set_meta("ote_l", tappi)
	for lr: String in ["_r", "_l"]:
		_sormet(c, lr, 1.0)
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
