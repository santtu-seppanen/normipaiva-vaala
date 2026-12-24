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
const Contact := preload("res://scripts/contact.gd")
const Pose := preload("res://scripts/pose.gd")
const Tanssikeho := preload("res://scripts/tanssikeho.gd")
const Looks := preload("res://scripts/looks.gd")
const AmatooriAsu := preload("res://scripts/amatoori_asu.gd")
const MG := preload("res://scripts/mg_draw.gd")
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
## Vahinkotemppu (_temppu): ensimmäinen ohi mennyt painallus ilmaliikkeeseen (Tuulimylly, Kiipeäminen, Palomiehen liuku)
## ei vie otetta. Tuulimyllyn potku jatkuu liian pitkälle: kädet lipsahtavat, jalat kiertävät kärrynpyöränä yli ja reidet
## puristavat tangon väliinsä. Hahmo roikkuu ylösalaisin ristissä (inverted crucifix: tanko reisien ja nilkkojen välissä,
## jalat tankoa pitkin, vartalo kaartuu tangosta poispäin, kädet sivuille) ja pyörii tangon ympäri hidastuen, kunnes on
## tangon takana kasvot yleisöön. Sitten reidet irtoavat, toinen kärrynpyörä laskee jaloille tangon viereen ja kädet
## nousevat poseeraukseen. Vaiheiden kestot (s): TEMPPU_T = potku, kääntö ylösalaisin, risti, alas, poseeraus.
const TEMPPU_T := [0.45, 0.55, 3.0, 0.6, 1.7]
const RISTI_H := 1.42  # haaran korkeus ristissä (pää n. 0,6 m lavasta, jalkaterät n. 2,4 m)
const RISTI_LONKKA := 0.3  # rad: lantio kallistuu tangosta poispäin (lonkan ojennus jalkojen ja vartalon välillä)
const RISTI_SELKA := [0.09, 0.11, 0.08]  # rad: selän kaari spine_01..03 (lisää kallistusta ylävartaloon)
const RISTI_VALI := 0.17  # m: tangon akseli haaran edessä (tanko stringin pussin edessä reisien välissä)
const RISTI_NILKAT := 0.085  # m: nilkkojen akselit tangon akselista sivuille (tanko nilkkojen välissä)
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
var _temppu_tehty := false
var _jalat_w := 0.0  # ilmaliikkeen saksiotteen IK:n aika 0..1 (0,5 s)
var _lasso_w := 0.0  # lasson paino pehmennettynä (_lasso_paino)
var _tv := -1  # vahinkotempun vaihe, jonka kerronta on jo annettu
var _skaala := Vector3.ONE
var _haara := Vector3.ZERO  # haaran kohta hahmon avaruudessa (reisiluiden välissä)
var _t_alku := Transform3D()  # hahmo käännön alussa
var _th0 := 0.0  # tangon kulma ristin alussa
var _th_risti := 0.0  # ... ja lopussa (tangon takana, kasvot yleisöön)
var _kasi0 := {}  # lr -> ranne hahmon avaruudessa, kun ote lipsahti (kädet liukuvat siitä huitomaan)
var _kyyn0 := {}  # lr -> kyynärpää samalla hetkellä (taivutuksen taso jatkuu siitä)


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
		# Vapaa vasen käsi: lantiolla, ja välillä amatööri pyörittää sillä lassoa pään yllä (cowboy-asu: lakki ja liivi).
		var lasso := _lasso_w
		var alas := _me.position + radial * 0.05 + Vector3.UP * (h + 0.9) + _side(-1.0) * 0.35
		var fwd := Basis(Vector3.UP, _me.rotation.y) * Vector3(0, 0, -1)
		var a := _t * 8.0
		# Ranne kiertää pientä ympyrää pään vasemmalla puolella edessä, kyynärpää ulos ja eteen olkapään yläpuolelle.
		var ylos := _me.position + Vector3.UP * (h + 1.78) + _side(-1.0) * 0.22 + fwd * 0.14 \
			+ (_side(-1.0) * cos(a) + fwd * sin(a)) * 0.07
		var vihje := (_me.position + Vector3.UP * (h + 1.0) + _side(-1.0) * 0.8).lerp(
			_me.position + Vector3.UP * (h + 1.62) + _side(-1.0) * 0.75 + fwd * 0.2, lasso)  # kyynärpää ulos ja ylös
		# Nosto kaarena sivun kautta (Bézier): suora liuku lantiolta pään yläpuolelle kulkisi olkapään vierestä.
		var sivu := _me.position + Vector3.UP * (h + 1.3) + _side(-1.0) * 0.62 + fwd * 0.1
		var kohde := alas * (1.0 - lasso) * (1.0 - lasso) + sivu * 2.0 * (1.0 - lasso) * lasso + ylos * lasso * lasso
		_me.set_ik("arm_l", "upperarm_l", "lowerarm_l", "hand_l", inv * kohde, inv * vihje)
		if lasso > 0.01:  # nyrkki kyynärvarren jatkeena (edellisen ruudun kyynärvarsi), kämmen päätä kohti
			var sormet: Vector3 = (_me.bone_position("hand_l") - _me.bone_position("lowerarm_l")).normalized()
			_me.set_ik_orient("arm_l", Pose.palm_basis(_me, "_l", sormet, Vector3.RIGHT), 0.8 * lasso)
	# Ilmassa jalat saksiotteeseen tangon ympäri: oikea jalkaterä tangon oikealla puolella ylempänä, vasen vasemmalla
	# alempana (tanko jää sääriä vasten niiden väliin), polvet ulos ja eteen. Lavalla jalat animaation mukaan.
	if hands == 2 and h > 0.2:
		# Jalat IK:hon sitä mukaa kuin animaatio vaihtuu (play 0,25 s): kävelyn askeleen kesken reiden kierto ja
		# vihje veivät polven sivuttaismutkaan (calf_r sivu −18°, kun kiipeäminen alkoi heti kävelyn jälkeen).
		_jalat_w = move_toward(_jalat_w, 1.0, get_process_delta_time() / 0.5)
		for sd: float in [1.0, -1.0]:
			var lr := "_r" if sd > 0.0 else "_l"
			var foot := Vector3.UP * (h + (0.42 if sd > 0.0 else 0.22)) + _side(sd) * (POLE_R + 0.06) + radial * 0.04
			var kh := KNEE_HINT_R if sd > 0.0 else KNEE_HINT_L
			var knee := foot + kh.x * _side(sd) + kh.y * Vector3.UP + kh.z * radial
			_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, inv * foot, inv * knee)
			_me.set_ik_weight("leg" + lr, smoothstep(0.4, 1.0, _jalat_w))  # 0,2 s animaation varassa, täysi 0,5 s:ssa
	else:
		_jalat_w = 0.0
		_me._ik.erase("leg_r")
		_me._ik.erase("leg_l")


## Lasson paino 0..1 kävelyssä: 4,4 s:n jaksossa käsi nousee 1,6 s:ksi pään yläpuolelle (ei loppuposeerauksessa).
func _lasso_paino() -> float:
	if _cur.get("yleisoon", false) or int(_cur.hands) != 1 or _phase not in ["wait", "move", "intro"]:
		return 0.0  # vain yhden käden otteessa (kahden käden otteessa vasen käsi on tangossa)
	var j := fmod(_t + 1.3, 4.4)
	return smoothstep(0.8, 1.2, j) * (1.0 - smoothstep(2.4, 2.8, j))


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
	if not _temppu_tehty and _i >= 2:
		_temppu_alku()
		return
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
	var lp := _lasso_paino()
	_lasso_w = 0.0 if int(_cur.hands) != 1 else move_toward(_lasso_w, lp, delta * 3.0)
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
		"temppu":
			if _temppu(delta):
				_temppu_loppu()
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


func _temppu_alku() -> void:
	_temppu_tehty = true
	var nimi: String = MOVES[_i].nimi
	# Potku lähtee siitä otteesta, jossa hahmo odotti (kävely tai edellisen liikkeen ote): ei käsien vaihtoa.
	_phase = "temppu"
	_pt = 0.0
	_tv = -1
	_shake = 0.4
	_say_q.clear()
	_skaala = _me.scale
	_me.play("Jump", 0.12)
	_ilme("yllattynyt")
	Sfx.play("grunt", -4.0)
	Sfx.play("whoosh", -4.0, 0.8)
	_say = "%s... ote lipsahti!" % nimi
	_say_t = 1.4


func _ilme(nimi: String) -> void:
	if _me.get("ilmeet") != null:
		_me.ilmeet.aseta(nimi)


## Hahmon asento: kierto (ilman mittakaavaa) ja haaran paikka pelin avaruudessa.
func _aseta_haarasta(b: Basis, haara: Vector3) -> void:
	var bs := b.orthonormalized() * Basis.from_scale(_skaala)
	_me.transform = Transform3D(bs, haara - bs * _haara)


## Ristin kierto tangon kulmassa th: lantion "ylös" (pää) alas ja tangosta poispäin RISTI_LONKKA, selkä tankoon päin
## (vatsa tankoa kohti), oikea käsi kulkusuunnan mukaan. Looks katsoo -Z:aan, joten +Z = selkä.
func _risti_kanta(th: float) -> Basis:
	var radial := Vector3(cos(th), 0, sin(th))
	var y := -cos(RISTI_LONKKA) * Vector3.UP + sin(RISTI_LONKKA) * radial
	var z := cos(RISTI_LONKKA) * radial + sin(RISTI_LONKKA) * Vector3.UP
	return Basis(y.cross(z), y, z)


func _pystyssa(th: float) -> Basis:
	var radial := Vector3(cos(th), 0, sin(th))
	return Basis(Vector3.UP, atan2(radial.x, radial.z))  # kasvot tankoon


## Vahinkotemppu vaiheittain (TEMPPU_T); palauttaa true, kun se on ohi.
func _temppu(delta: float) -> bool:
	var u := _pt
	var t0: float = TEMPPU_T[0]
	var t1: float = t0 + TEMPPU_T[1]
	var t2: float = t1 + TEMPPU_T[2]
	var t3: float = t2 + TEMPPU_T[3]
	var t4: float = t3 + TEMPPU_T[4]
	if u < t0:  # potku tuulimyllyyn: hyppy ja vauhti odotuksen otteesta, kädet liukuvat tankoa ylös
		_theta += delta * float(MOVES[2].spin) * smoothstep(0.0, t0, u)
		_place(0.3 * smoothstep(0.0, t0, u))
		return false
	if _tv < 0:  # kädet irti: haara, lähtöasento ja ristin kulmat
		_tv = 0
		for lr: String in ["_l", "_r"]:
			_kasi0[lr] = _me.bone_position("hand" + lr)
			_kyyn0[lr] = _me.bone_position("lowerarm" + lr)
		_me.clear_grip("_r")
		_me.clear_grip("_l")
		_me.clear_ik()
		_haara = (_me.bone_position("thigh_l") + _me.bone_position("thigh_r")) * 0.5 + Vector3(0, -0.075, -0.01)
		_t_alku = _me.transform
		_th0 = _theta + float(MOVES[2].spin) * TEMPPU_T[1]
		_me.play("Idle", 0.2)
		var taakse := atan2(-_f().z, -_f().x)  # tangon takana: kasvot yleisöön tangon läpi
		_th_risti = _th0 + fposmod(taakse - _th0, TAU) + TAU * 0.5
		if _th_risti - _th0 < PI * 1.2:
			_th_risti += TAU
	var sc := _me.scale
	if u < t1:  # kärrynpyörä ylösalaisin, kädet huitovat
		var k := smoothstep(t0, t1, u)
		_theta += delta * float(MOVES[2].spin)
		var radial := Vector3(cos(_theta), 0, sin(_theta))
		var b0 := _pystyssa(_theta)
		var bk := Basis(radial, PI * k) * b0  # kierto selän akselin ympäri: jalat yli sivulta
		var loppu := Basis(radial, PI) * b0
		var korj := Quaternion(_risti_kanta(_theta) * loppu.inverse())
		var b := Basis(Quaternion.IDENTITY.slerp(korj, k)) * bk
		var h_alku: Vector3 = _t_alku * _haara
		var h_alku_r := Vector3(h_alku.x, 0, h_alku.z).length()
		# Vartalo kaartaa tangosta ulos (kädet ja jalat ohittavat tangon) ja tulee ristiin vasta lopussa.
		var r := lerpf(h_alku_r, RISTI_VALI, k) + sin(PI * k) * 0.22
		var haara := radial * r + Vector3.UP * (lerpf(h_alku.y, RISTI_H, k) + sin(PI * k) * 0.15)
		_aseta_haarasta(b, haara)
		_risti_jalat(smoothstep(0.7, 1.0, k))
		_huitovat_kadet(u, 1.0, 0.0, clampf((u - t0) / 0.3, 0.0, 1.0))
		_risti_selka(k)
		return false
	if u < t2:  # risti: pyörii tangon ympäri hidastuen, kädet huitomisesta sivuille
		if _tv < 1:
			_tv = 1
			_ilme("yllattynyt")
			_say = "...ja reidet nappasivat tangon! Ylösalainen risti!"
			_say_t = 2.2
			Sfx.play("aplodit", -6.0)
			for n in 4:
				_throw_bill()
		var x := (u - t1) / TEMPPU_T[2]
		_theta = lerpf(_th0, _th_risti, 1.0 - pow(1.0 - x, 2.2))
		var radial := Vector3(cos(_theta), 0, sin(_theta))
		_aseta_haarasta(_risti_kanta(_theta), radial * RISTI_VALI + Vector3.UP * RISTI_H)
		_risti_jalat(1.0)
		var auki := smoothstep(0.15, 0.4, x)
		_huitovat_kadet(u, 1.0 - auki)
		_risti_selka(1.0)
		if x > 0.45 and _tv < 2:
			_tv = 2
			_ilme("nauru")
			_say = "Ilman käsiä! Yleisö villiintyy, eikä kukaan usko, että se oli vahinko."
			_say_t = 2.4
			tips += 3.0
			Sfx.palaute("onnistuminen", -3.0)
			Sfx.play("aplodit", -2.0)
			for n in 6:
				_throw_bill()
		return false
	var th_a := _audience_theta()
	if u < t3:  # alas: reidet irti, toinen kärrynpyörä jaloille tangon viereen
		var k := smoothstep(t2, t3, u)
		var radial := Vector3(cos(_th_risti), 0, sin(_th_risti))
		var b0 := _risti_kanta(_th_risti)
		var bk := Basis(radial, PI * k) * b0
		var loppu := Basis(radial, PI) * b0
		var korj := Quaternion(_kavely_kanta(th_a) * loppu.inverse())
		var b := Basis(Quaternion.IDENTITY.slerp(korj, k)) * bk
		var ra := Vector3(cos(th_a), 0, sin(th_a))
		var seisoo := ra * 0.5 + Vector3.UP * (_haara.y * sc.y)
		var haara := (radial * RISTI_VALI + Vector3.UP * RISTI_H).lerp(seisoo, k) + Vector3.UP * sin(PI * k) * 0.12
		haara += radial * 0.3 * sin(PI * minf(k / 0.8, 1.0))  # ensin irti tangosta, ettei jalka pyyhkäise sen läpi
		_aseta_haarasta(b, haara)
		_risti_jalat(1.0 - smoothstep(0.2, 0.6, k))
		_huitovat_kadet(u, 0.0, k)
		_risti_selka(1.0 - k)
		return false
	if _tv < 3:  # poseeraus yleisölle
		_tv = 3
		_theta = th_a
		_me.clear_overrides()
		_me.clear_ik_chain("leg_l")
		_me.clear_ik_chain("leg_r")
		var ra := Vector3(cos(th_a), 0, sin(th_a))
		_me.transform = Transform3D(_kavely_kanta(th_a) * Basis.from_scale(_skaala), ra * 0.5)
		_say = "Alas kuin kissa, kädet ilmaan! Vaalan poika kumartaa kuin olisi treenannut tätä vuosia."
		_say_t = 2.6
		tips += 3.5
		Sfx.play("aplodit", -1.0)
		for n in 6:
			_throw_bill()
	_huitovat_kadet(u, 0.0, 1.0, 1.0, 1.0 - smoothstep(t4 - 0.6, t4, u))  # kädet laskeutuvat animaatioon
	return u >= t4


## Yhden käden kävelyn kierto kulmassa th (kuten _place): tanko oikealla, vartalo ONE_HAND_YAW tankoa kohti.
func _kavely_kanta(th: float) -> Basis:
	var tangent := Vector3(-sin(th), 0, cos(th))
	return Basis(Vector3.UP, atan2(-tangent.x, -tangent.z) - ONE_HAND_YAW)


## Jalat ristissä: suorina tankoa pitkin (tanko reisien ja nilkkojen välissä), polvet hieman koukussa eteen ja varpaat
## ojennettuina tankoa pitkin. Kohteet hahmon avaruudessa ristin kierrosta (vakio lantion suhteen); w = IK:n paino.
func _risti_jalat(w: float) -> void:
	if w <= 0.001:
		for lr: String in ["_l", "_r"]:
			_me.clear_ik_chain("leg" + lr)
			_me.ik_sarana.erase("leg" + lr)
		return
	# Risti tangon kulmassa 0: tangon akseli ja suunta hahmon avaruuteen (mittakaava mukana).
	var bs := _risti_kanta(0.0) * Basis.from_scale(_skaala)
	var haara := Vector3(RISTI_VALI, RISTI_H, 0.0)
	var inv := Transform3D(bs, haara - bs * _haara).affine_inverse()
	var sivu := Vector3.RIGHT
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var lonkka: Vector3 = _me.bone_position("thigh" + lr)
		var polvi: Vector3 = _me.bone_position("calf" + lr)
		var nilkka: Vector3 = _me.bone_position("foot" + lr)
		var pituus := lonkka.distance_to(polvi) + polvi.distance_to(nilkka)
		var tanko_n: Vector3 = inv * Vector3(0, RISTI_H + 0.85, 0)  # tangon kohta nilkkojen korkeudella
		var kohde := tanko_n + sivu * sx * RISTI_NILKAT
		var suunta := (kohde - lonkka).normalized()
		var nilkka_k := lonkka + suunta * pituus * 0.97
		var vihje := (lonkka + nilkka_k) * 0.5 + Vector3(0, 0, -0.5)
		_me.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka_k, vihje)
		# Varpaat ojennettuina: jalkaterä kääntyy lepoasennosta (varpaat eteen) säären suuntaan.
		var lepo: Basis = Contact.foot_basis(_me, lr, true)
		var ojennus := Basis(Quaternion(Vector3(0, 0, -1), suunta)).slerp(Basis(), 0.25)
		_me.set_ik_orient("leg" + lr, ojennus * lepo, 1.0)
		_me.set_ik_weight("leg" + lr, w)
		_me.ik_sarana["leg" + lr] = 1.0  # polvi saranan tasoon (suora jalka ei taivu sivulle)


## Selkä kaartuu taaksepäin ja leuka painuu rintaan (katse yleisöön ylösalaisin), painolla w.
func _risti_selka(w: float) -> void:
	for i in 3:
		_me.set_override("spine_0%d" % (i + 1), Vector3.RIGHT, float(RISTI_SELKA[i]) * w)
	_me.set_override("neck_01", Vector3.RIGHT, -0.22 * w)
	_me.set_override("Head", Vector3.RIGHT, -0.12 * w)


## Kädet: huitominen (paino h: paniikissa ylös ja alas räpyttäen), ristin T (sivuille, kämmenet eteen) ja poseeraus
## (yla: kädet V:nä ylös). Kohteet olkapäästä hahmon avaruudessa.
func _huitovat_kadet(u: float, h: float, yla := 0.0, irti := 1.0, paino := 1.0) -> void:
	for lr: String in ["_l", "_r"]:
		var sx := -1.0 if lr == "_l" else 1.0
		var olka: Vector3 = _me.bone_position("upperarm" + lr)
		var kyyn: Vector3 = _me.bone_position("lowerarm" + lr)
		var kasi: Vector3 = _me.bone_position("hand" + lr)
		var pituus := (olka.distance_to(kyyn) + kyyn.distance_to(kasi)) * 0.93
		var a := 0.5 * sin(u * 12.0 + (0.0 if lr == "_r" else 1.3)) + 0.25
		var huitoo := Vector3(sx * cos(a), sin(a), 0.2).normalized()  # sivuille ja hieman taakse, tangosta poispäin
		var t_kasi := Vector3(sx, -0.05, -0.12).normalized()
		var v_kasi := Vector3(sx * 0.55, 0.8, -0.2).normalized()
		var d := t_kasi.slerp(huitoo, clampf(h, 0.0, 1.0)).slerp(v_kasi, clampf(yla, 0.0, 1.0)).normalized()
		var p := olka + d * pituus
		var vihje := olka + Vector3(sx * 0.12, -0.35, 0.18)  # kyynärpää alas ja taakse (kädet sivuilla tai ylhäällä)
		var sarana := 1.0
		if irti < 1.0 and _kasi0.has(lr):
			# Otteesta huitomaan (pallokaari kääntyisi jyrkästi lähes vastakkaisten suuntien välillä). Kyynärpää jatkaa
			# otteen tasosta.
			var e := irti * irti * irti * (irti * (irti * 6.0 - 15.0) + 10.0)
			# Kaari sivun ja alaviiston kautta (Bézier): suora liuku veisi ranteen olkapään viereen ja kyynärpää taittuisi.
			var w := olka + Vector3(sx * 0.45, -0.3, -0.05)
			var p0: Vector3 = _kasi0[lr]
			p = p0 * (1.0 - e) * (1.0 - e) + w * 2.0 * (1.0 - e) * e + p * e * e
			vihje = (_kyyn0[lr] as Vector3).lerp(vihje, e)
			sarana = e
		# Ulottuman pehmeä raja: kaari kulkee osin käsivarren ulottumattomissa, ja kova raja (IK ojentaa käden suoraksi)
		# pysäytti ranteen yhdessä ruudussa (430 m/s² 30 ruudun videossa).
		p = olka + Tanssikeho._pehmea_raja(p - olka, pituus * 1.04)
		_me.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, p, vihje)
		_me.ik_sarana["arm" + lr] = sarana
		var sormet := d
		var kammen := Vector3(0, 0, -1).slerp(Vector3(0, 0.3, -1).normalized(), yla)
		_me.set_ik_orient("arm" + lr, Pose.palm_basis(_me, lr, sormet, kammen), 0.7 * (1.0 - h))
		_me.set_ik_weight("arm" + lr, paino)
		_me.set_open_hand(lr, paino)


func _temppu_loppu() -> void:
	_me.clear_ik()
	_me.clear_overrides()
	for ketju: String in ["arm_l", "arm_r", "leg_l", "leg_r"]:
		_me.ik_sarana.erase(ketju)
	_i += 1
	_pt = 0.0
	if _i >= MOVES.size():
		_phase = "final"
		_me.play("Dance", 0.3)
		Sfx.palaute("voitto")
		return
	_phase = "wait"
	_cur = MOVES[0]
	_me.play("Walk_Formal", 0.3)
	_ilme("hymy")
