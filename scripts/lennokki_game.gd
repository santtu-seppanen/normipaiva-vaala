extends Node3D
## Lennokintorjunta Kaisualla (kaisua_lennokit.gd, main.gd _lennokki_peli): Utajärven rakkarit lennättävät kerhon lennokkeja
## tilan yli korkealla suoraa linjaa, ja isännällä on tykki (lennokkitykki_malli.gd). Pelimaailmassa 3D:nä Kotipellon
## laidassa. Pelaaja istuu tykin istuimella: hiiri tai A/D kiertää, W/S nostaa, toiminto, hyppy tai hiiren vasen laukaisee.
## Ammuksessa on lähisytytin: se räjähtää lähimmässä kohdassa lennokkia (SYTYTIN), jos se lentää tarpeeksi läheltä.
## Alle TUHO_R: kone hajoaa; alle VAURIO_R: vaurio ja savuvana, toinen vaurio pudottaa. Osumasta oikea siipi irtoaa, moottori
## palaa, kone kiertyy syöksyyn ja räjähtää maahan (rajahdys.gd). Viimeisen koneen putoamista kamera seuraa.
## Aina kaksi konetta, ja vähintään toinen pitää saada alas. Läpi päässeet lentävät Vaalan keskustaan kiusaamaan
## (lennokit_vaalassa.gd). Ammuksia 14. Ääni tulee perille matkan mukaan (343 m/s).
##
## Kehys: solmu on tykin paikalla maassa, -Z = pellolle. ground (x, z) -> y vanhemman kehyksessä (kaisua.gd _gy).
## finished({"pudotetut", "yht", "quit"}).

signal finished(res: Dictionary)

const Malli := preload("res://scripts/lennokki_malli.gd")
const Tykki := preload("res://scripts/lennokkitykki_malli.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Ote := preload("res://scripts/ote.gd")
const Roiskeet := preload("res://scripts/roiskeet.gd")
const Rajahdys := preload("res://scripts/rajahdys.gd")
const Riemu := preload("res://scripts/riemu.gd")
const MG := preload("res://scripts/mg_draw.gd")
const B := preload("res://scripts/build.gd")

## Kaksi konetta joka kerralla: [korkeus maasta, etäisyys tykistä linjan keskellä, nopeus m/s, linjan vinous rad, lähtöviive s].
## Päivä valitsee linjat (siemen): eri korkeudet ja suunta eri päivinä.
const LINJAT := [[[100.0, 96.0, 25.0, 0.06, 0.0], [116.0, 108.0, 26.0, 0.02, 2.6]],
	[[118.0, 104.0, 27.0, -0.08, 0.0], [104.0, 94.0, 27.0, -0.08, 2.0]],
	[[108.0, 98.0, 29.0, 0.1, 0.0], [130.0, 112.0, 28.0, 0.04, 3.0]],
	[[126.0, 110.0, 30.0, -0.04, 0.0], [110.0, 98.0, 30.0, -0.1, 1.6]]]
const LINJA := 215.0  # m: linjan puolikas (näkyviin ja pois)
const AMMUKSIA := 14
const LATAUS := 0.75  # s laukausten väli
const LAHTO := 150.0  # m/s
const PUTOAMA := 9.8
const TUHO_R := 6.0  # m räjähdyksestä lennokkiin: kone hajoaa
const VAURIO_R := 12.0  # m: vaurio (toinen vaurio pudottaa)
const SYTYTIN := 15.0  # m: lähisytytin laukeaa, kun ammus ohittaa lennokin näin läheltä
const ITSETUHO := 1.9  # s: ohi mennyt ammus räjähtää taivaalla
const AANI := 343.0
const FOV := 50.0
const KULMA_MAX := 1.15  # rad kierto kummallekin puolelle
const NOUSU := Vector2(0.0, 1.3)
const KOKO := 2.6  # lennokin mittakaava pelissä (näkyy 170 m:n päästä)
const ISANTA := Vector3(3.35, 0, -1.3)  # tykin kehyksessä kierron mukana: ruudun oikeassa reunassa, ei tähtäyksen edessä
const RAKKARIT := [
	{"shirt": Color(0.95, 0.75, 0.1), "pants": Color(0.2, 0.25, 0.4), "shoes": Color(0.9, 0.9, 0.9), "shoe": "lenkkari",
		"hair": "Hair_SimpleParted", "hair_color": Color(0.35, 0.22, 0.12), "height": 1.8, "belly": 0.4},
	{"shirt": Color(0.95, 0.75, 0.1), "pants": Color(0.35, 0.33, 0.28), "shoes": Color(0.15, 0.13, 0.12), "shoe": "lenkkari",
		"hair": "Hair_Buzzed", "hair_color": Color(0.6, 0.5, 0.35), "beard": true, "height": 1.74, "belly": 0.1}]
const HARMI := ["Ei! Kolme kuukautta liimattu!", "Se oli uus servo!", "Siipi! Siipi irtos!", "Vetäkää ylös! Ei oo siipeä!",
	"Tästä tulee kerhossa kokous!", "Kuka siellä ampuu?!", "Utajärvellä ei ikinä tehä näin!"]
const KEHU := ["Osu! Siipi lähti!", "Siinä se tullee, nokka eellä!", "Alas tuli! Isävainaa ois tykänny.",
	"Pellolle meni! Nyt on kaskettu.", "Hä hä! Ei suhise enää."]

var tykki: Dictionary  # kaisua_lennokit.gd antaa pihan tykin (tyhjä = oma)
var ground := Callable()
var pelto := PackedVector2Array()  # pellon reuna vanhemman kehyksessä (tyhjä = kone putoaa mihin sattuu)
var isanta_look := {}
var player_look := {}
var drunk := 0.0
var siemen := 0  # päivä: linjojen valinta
var autopilot := Callable()  # testi: palauttaa Vector2(kierto, nousu) ja asettaa laukaise-lipun
var laukaise := false

var _cam: Camera3D
var _prev_cam: Camera3D
var _me: Node3D
var _isanta: Node3D
var _kupla: Label3D
var _kupla_t := 0.0
var _puhe := ""
var _rakkarit: Array = []  # [hahmo, kupla]
var _rk_t := 0.0
var _rk_jono: Array = []  # [hetki, rakkari, repliikki]: vastaus vasta isännän repliikin jälkeen (kuplat eivät mene päällekkäin)
var _isanta_kavelee := false
var _yaw := 0.0
var _pitch := 0.25
var _t := 0.0
var _phase := "alku"  # alku, peli, loppu
var _pt := 0.0
var _aalto := -1
var _tauko := 0.0
var _koneet: Array = []  # lennokit (Dictionary)
var _ammukset: Array = []  # [solmu, paikka, nopeus, ikä]
var _palat: Array = []  # irronneet osat [solmu, nopeus, kiertoakseli, kulmanopeus]
var _renkaat: Array = []  # vierivät pyörät [solmu, nopeus]
var _aanet: Array = []  # [aika, paikka, nimi, dB, pitch] matkalla olevat äänet
var _seuraa := {}  # putoava kone, jota kamera seuraa
var _seuraa_t := 0.0
var _tarina := 0.0  # kameran tärinä
var _jaljella := AMMUKSIA
var _lataus := 0.0
var _rekyyli := 0.0
var _putki := 0  # vuorottelevat putket
var pudotetut := 0
var yht := 0
var _karkasi := 0
var _hud: CanvasLayer
var _hud_c: Control
var _keys: Control
var _say := ""
var _say_t := 0.0
var _neuvo_t := 0.0


func _gy(x: float, z: float) -> float:
	if not ground.is_valid():
		return 0.0
	var p := transform * Vector3(x, 0, z)
	return float(ground.call(p.x, p.z)) - position.y


func _ready() -> void:
	add_to_group("esc_lopettaa")
	yht = LINJAT[0].size()
	_prev_cam = get_viewport().get_camera_3d()
	if tykki.is_empty():
		tykki = Tykki.luo(self)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.far = 1500.0
	add_child(_cam)
	_cam.current = true
	_me = Looks.make(tykki.kierto, player_look if not player_look.is_empty() else Looks.player())
	Looks.add_cap(_me)
	_me.play("Sitting_Idle", 0.0)
	_isanta = Looks.make(self, isanta_look) if not isanta_look.is_empty() else Looks.make(self, RAKKARIT[0])
	_isanta.position = ISANTA
	_isanta.position.y = _gy(_isanta.position.x, _isanta.position.z)
	_isanta.rotation.y = 0.35  # katsoo pellolle ja hieman tykkiin päin
	_isanta.play("Idle", 0.0)
	_kupla = B.bubble(self, _isanta.position + Vector3(0, 2.1, 0), Color.WHITE, 0.8)
	for i in 2:
		var r := Looks.make(self, RAKKARIT[i])
		var p := Vector3(-15.0 + i * 1.7, 0, -27.0 - i * 0.6)
		p.y = _gy(p.x, p.z)
		r.position = p
		r.rotation.y = PI + 0.5 - i * 0.25  # kasvot tykille päin
		r.play("Idle", 0.0)
		_ohjain(r)
		_rakkarit.append([r, B.bubble(self, p + Vector3(0, 2.3, 0), Color(1.0, 0.93, 0.6), 0.95)])
	Rajahdys.lammita()
	_build_hud()
	_istuta()
	_sano("Tuolta ne tullee! Ammu nokan ETTEEN!", 3.6)
	_kamera(1.0)


## Pelaaja istuimelle ja kädet kahvoille, kun hahmo on ollut puussa muutaman ruudun (paistettu verkko).
func _istuta() -> void:
	for i in 4:
		await get_tree().process_frame
	if not is_instance_valid(_me):
		return
	Pose.sit(_me, tykki.kierto, Pose.SUORA)
	_me.set_override("spine_01", Vector3.RIGHT, -0.16)  # hieman eteen kahvoille
	_me.set_override("Head", Vector3.RIGHT, 0.12)
	_me.refresh_pose()
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var inv := _me.transform.affine_inverse()
		Ote.tartu(_me, lr, Tykki.KAHVA_R, inv * (Tykki.KAHVA * Vector3(s, 1, 1)), inv.basis * Vector3.RIGHT,
			inv.basis * Vector3(0, -0.8, -0.6), inv.basis * Vector3(0, -0.35, -0.94).normalized(), inv * Vector3(0.55 * s, 0.62, 0.55))


## Kauko-ohjain rintakehän edessä hihnassa, kädet kotelon kyljissä.
func _ohjain(r: Node3D) -> void:
	var n := Node3D.new()
	r.add_child(n)
	n.position = Vector3(0, 1.08, -0.3)
	n.rotation.x = 0.5
	var V := Tykki.V
	V.part(n, B.boxm(Vector3(0.21, 0.05, 0.17)), Vector3.ZERO, V._mat("rk_ohjain", Color(0.13, 0.13, 0.15), 0.1, 0.5))
	V.part(n, B.boxm(Vector3(0.18, 0.004, 0.06)), Vector3(0, 0.027, 0.045), V._mat("rk_levy", Color(0.75, 0.76, 0.78), 0.5, 0.4))
	for sx: float in [-0.055, 0.055]:
		V.part(n, B.cyl(0.004, 0.006, 0.035, 8), Vector3(sx, 0.04, -0.025), V._mat("rk_tikku", Color(0.8, 0.8, 0.82), 0.7, 0.3))
	V.part(n, B.cyl(0.003, 0.004, 0.75, 6), Vector3(0.0, 0.2, -0.33), V._mat("rk_antenni", Color(0.8, 0.8, 0.82), 0.7, 0.3), Vector3(-1.05, 0, 0))
	for lr: String in ["_l", "_r"]:
		var s := -1.0 if lr == "_l" else 1.0
		var ranne := n.position + Vector3(0.125 * s, -0.015, 0.09)
		r.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, ranne, ranne + Vector3(0.3 * s, -0.4, 0.35))
		r.set_ik_orient("arm" + lr, Pose.palm_on(Vector3(-0.12 * s, 0.25, -0.95).normalized(), Vector3(-s, 0, 0), lr == "_l"), 1.0)


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 6
	add_child(_hud)
	_hud_c = Control.new()
	_hud_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_c.draw.connect(_draw_hud)
	_hud.add_child(_hud_c)
	_keys = preload("res://scripts/hint_bar.gd").new()
	_keys.compact = true
	_keys.centered = true
	_hud.add_child(_keys)
	CamCtl.need_mouse = true


func _input(ev: InputEvent) -> void:
	if get_tree().paused or _phase == "loppu" or Touch.active:
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0022 * Settings.get_v("mouse_sens")
		_tahtaa(-ev.relative.x * s, -ev.relative.y * s * (-1.0 if Settings.get_v("invert_y") else 1.0))
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT \
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_ammu()


func _tahtaa(dy: float, dp: float) -> void:
	_yaw = clampf(_yaw + dy, -KULMA_MAX, KULMA_MAX)
	_pitch = clampf(_pitch + dp, NOUSU.x, NOUSU.y)


func _process(delta: float) -> void:
	_t += delta
	_pt += delta
	_say_t -= delta
	_neuvo_t -= delta
	_lataus = maxf(0.0, _lataus - delta)
	_rekyyli = move_toward(_rekyyli, 0.0, delta * 3.2)
	_kupla_t -= delta
	if _kupla_t <= 0.0:
		_kupla.text = ""
	if not _rk_jono.is_empty() and _t >= float(_rk_jono[0][0]):
		var j: Array = _rk_jono.pop_front()
		for r: Array in _rakkarit:
			(r[1] as Label3D).text = ""
		(_rakkarit[j[1]][1] as Label3D).text = j[2]
		_rk_t = 2.6
	_rk_t -= delta
	if _rk_t <= 0.0:
		for r: Array in _rakkarit:
			(r[1] as Label3D).text = ""
	if Input.is_action_just_pressed("mount") or Input.is_key_pressed(KEY_ESCAPE):
		_lopeta(_phase != "loppu")
		return
	if _phase != "loppu":
		if autopilot.is_valid():
			var kohti: Vector2 = autopilot.call()
			_yaw = move_toward(_yaw, clampf(kohti.x, -KULMA_MAX, KULMA_MAX), delta * 2.5)
			_pitch = move_toward(_pitch, clampf(kohti.y, NOUSU.x, NOUSU.y), delta * 2.0)
			if laukaise:
				laukaise = false
				_ammu()
		_tahtaa(-Input.get_axis("left", "right") * delta * 0.95 + sin(_t * 1.3) * drunk * delta * 0.25,
			Input.get_axis("back", "forward") * delta * 0.6 + sin(_t * 1.9) * drunk * delta * 0.15)
		if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump"):
			_ammu()
	if _phase == "alku" and _pt > 2.4:
		_phase = "peli"
	if _phase == "peli":
		_aallot(delta)
	elif _phase == "loppu":  # katse taivaalta pellolle, jossa hylyt savuavat
		_pitch = move_toward(_pitch, 0.16, delta * 0.7)
		_yaw = move_toward(_yaw, 0.0, delta * 0.6)
	_lenna(delta)
	_ammukset_tick(delta)
	_palat_tick(delta)
	_renkaat_tick(delta)
	_aanet_tick()
	_tarina = maxf(0.0, _tarina - delta * 1.6)
	tykki.kierto.rotation.y = _yaw
	tykki.korotus.rotation.x = _pitch
	tykki.korotus.position = Tykki.NIVEL + Basis(Vector3.RIGHT, _pitch) * Vector3(0, 0, 0.2 * _rekyyli)
	tykki.mittari.rotation.z = lerpf(-1.9, 1.9, _lataus / LATAUS)
	_isanta_tick(delta)
	_kamera(1.0 - exp(-14.0 * delta))
	if _phase == "loppu":
		_keys.set_text("%s jatka" % Settings.cap("mount"))
	else:
		_keys.set_text("[Hiiri] %s %s tähtää   %s ammu   %s lopeta" % [Settings.pair("left", "right"), Settings.pair("forward", "back"),
			Settings.cap("interact"), Settings.cap("mount")])
	_hud_c.queue_redraw()


## Isäntä kiertää tykkiä suun mukana (kävelee, kun tykki kääntyy), jotta hän pysyy kuvan reunassa eikä jää tähtäyksen eteen.
func _isanta_tick(delta: float) -> void:
	var kohde := Basis(Vector3.UP, _yaw) * ISANTA
	var p := _isanta.position
	var ero := Vector2(kohde.x - p.x, kohde.z - p.z)
	var kavelee: bool = _phase != "loppu" and ero.length() > (0.12 if _isanta_kavelee else 0.6)
	if kavelee:
		var askel := ero.normalized() * minf(ero.length(), 2.6 * delta)
		p.x += askel.x
		p.z += askel.y
		p.y = _gy(p.x, p.z)
		_isanta.position = p
		_isanta.rotation.y = lerp_angle(_isanta.rotation.y, atan2(-ero.x, -ero.y), 1.0 - exp(-9.0 * delta))
	elif _phase != "loppu":
		_isanta.rotation.y = lerp_angle(_isanta.rotation.y, _yaw + 0.35, 1.0 - exp(-6.0 * delta))
	if kavelee != _isanta_kavelee:
		_isanta_kavelee = kavelee
		_isanta.play("Walk" if kavelee else "Idle", 0.2, 1.7 if kavelee else 1.0)
	_kupla.rest = p + Vector3(0, 2.1, 0) + Basis(Vector3.UP, _yaw) * Vector3(-1.75 if _phase != "loppu" else -3.2, 0, 0)  # ruudun sisään, ei reunan yli


# --- Kamera ----------------------------------------------------------------------------------------------------------

## Kamera pelaajan oikean olan takana: putket ja vannetähtäin alhaalla, taivas ja pelto ylhäällä. Katse on tähtäystä hieman
## alempana, jotta laite pysyy kuvassa korkealle ammuttaessakin.
func _kamera(w: float) -> void:
	var b := Basis(Vector3.UP, _yaw)
	var tr := Transform3D(b * Basis(Vector3.RIGHT, _pitch * 0.9 - 0.04), b * Vector3(0.62, 2.12, 2.3))
	var fov := FOV
	_seuraa_t -= get_process_delta_time()
	if not _seuraa.is_empty():
		# Aallon viimeinen kone: katse seuraa putoamista ja kuva tiukentuu, räjähdyksen jälkeen palataan tykille.
		var kohde: Vector3 = _seuraa.paikka
		if _seuraa.tila == "maassa":
			kohde += Vector3(0, 6.0, 0)
		tr.basis = Basis.looking_at((kohde - tr.origin).normalized(), Vector3.UP)
		fov = clampf(rad_to_deg(2.0 * atan((24.0 if _seuraa.tila == "putoaa" else 17.0) / tr.origin.distance_to(kohde))), 14.0, 40.0)
		w = minf(w, 0.13)
		if _seuraa_t <= 0.0:
			_seuraa = {}
	_cam.transform = _cam.transform.interpolate_with(tr, w) if w < 0.999 else tr
	_cam.fov = lerpf(_cam.fov, fov, 0.07 if w < 0.999 else 1.0)
	if _rekyyli > 0.0 and _seuraa.is_empty():
		_cam.rotate_object_local(Vector3.RIGHT, 0.014 * _rekyyli)
	if _tarina > 0.0:
		_cam.rotate_object_local(Vector3.RIGHT, sin(_t * 61.0) * 0.005 * _tarina)
		_cam.rotate_object_local(Vector3.UP, sin(_t * 53.0 + 1.0) * 0.005 * _tarina)


# --- Ammunta ---------------------------------------------------------------------------------------------------------

func _suunta() -> Vector3:
	return Basis(Vector3.UP, _yaw) * (Basis(Vector3.RIGHT, _pitch) * Vector3.FORWARD)


func suu() -> Vector3:
	return to_local((tykki.suu as Node3D).global_position)


func _ammu() -> void:
	if _phase == "loppu" or _lataus > 0.0:
		return
	if _jaljella <= 0:
		if _say_t <= 0.0:
			_say = "Ammukset loppu!"
			_say_t = 1.6
			Sfx.play("rattle", -8.0)
		return
	_seuraa = {}
	_jaljella -= 1
	_lataus = LATAUS
	_rekyyli = 1.0
	_tarina = maxf(_tarina, 0.35)
	_putki = 1 - _putki
	var d := _suunta()
	var p := suu() + Basis(Vector3.UP, _yaw) * Vector3(0.105 if _putki == 1 else -0.105, 0, 0)
	var n := Node3D.new()
	add_child(n)
	n.position = p
	# Valojuova: hehkuva ydin ja häipyvä häntä.
	for e: Array in [[0.09, 1.3, Color(4.0, 2.6, 1.0, 1.0), 0.0], [0.05, 5.0, Color(2.2, 0.9, 0.25, 0.5), 2.8]]:
		var mi := MeshInstance3D.new()
		mi.mesh = B.cyl(e[0], e[0] * 0.35, e[1], 8)
		mi.rotation.x = -PI / 2.0
		mi.position.z = e[3]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = e[2]
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.disable_fog = true
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
	_suunnassa(n, d)
	_ammukset.append([n, p, d * LAHTO, 0.0])
	# Suuliekki, savu ja pöly.
	Roiskeet.polly3d(self, p + d * 0.4, Color(1.0, 0.75, 0.35, 1.0), 16, 7.0, 0.5, true, 0.0, 0.12)
	Roiskeet.polly3d(self, p + d * 0.5, Color(0.75, 0.73, 0.7, 0.55), 18, 3.2, 0.5, false, 0.5, 1.1)
	Roiskeet.polly3d(self, Vector3(0, 0.3, -1.6), Color(0.6, 0.53, 0.4, 0.35), 12, 2.6, 0.55, false, 0.1, 0.9)
	Sfx.play("haulikko", -4.0, 0.62)
	Sfx.play("rajahdys_ilma", -9.0, 1.25)


static func _suunnassa(n: Node3D, d: Vector3) -> void:
	n.basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)


## Ammukset: kaari, ja lähisytytin. Suhteellinen liike ruudun aikana, joten nopea ammus ei hyppää lennokin yli: kun lähin
## kohta on tässä ruudussa ja alle SYTYTIN metriä, ammus räjähtää siinä.
func _ammukset_tick(delta: float) -> void:
	for i in range(_ammukset.size() - 1, -1, -1):
		var v: Array = _ammukset[i]
		var a: Vector3 = v[1]
		v[2] += Vector3.DOWN * PUTOAMA * delta
		var b: Vector3 = a + v[2] * delta
		v[1] = b
		v[3] += delta
		(v[0] as Node3D).position = b
		_suunnassa(v[0], v[2])
		var kohta := Vector3.INF
		var lahin := SYTYTIN
		for k: Dictionary in _koneet:
			if k.tila != "lento":
				continue
			var r0: Vector3 = a - ((k.paikka as Vector3) - (k.nopeus as Vector3) * delta)
			var r1: Vector3 = b - (k.paikka as Vector3)
			var u := -r0.dot(r1 - r0) / maxf(1e-6, (r1 - r0).length_squared())
			if u > 1.0 or u < 0.0:
				continue  # lähin kohta ei ole vielä (tai enää) tässä ruudussa
			var et := r0.lerp(r1, u).length()
			if et < lahin:
				lahin = et
				kohta = a.lerp(b, u)
		if kohta == Vector3.INF and v[3] > ITSETUHO:
			kohta = b
		if kohta != Vector3.INF:
			pamaus(kohta)
		if kohta != Vector3.INF or b.y < _gy(b.x, b.z):
			if kohta == Vector3.INF:
				pamaus(b)
			(v[0] as Node3D).queue_free()
			_ammukset.remove_at(i)


## Ammus räjähtää kohdassa p: jokainen lennokki etäisyyden mukaan. Ohi mennyt: isännän neuvo.
func pamaus(p: Vector3) -> void:
	Rajahdys.ilmassa(self, to_global(p), 2.0)
	_aani(p, "rajahdys_ilma", 6.0, randf_range(0.85, 1.0))
	var osui := false
	var lahin := {}
	var ld := INF
	for k: Dictionary in _koneet:
		if k.tila != "lento":
			continue
		var et := (k.paikka as Vector3).distance_to(p)
		if et < ld:
			ld = et
			lahin = k
		if et <= TUHO_R or (et <= VAURIO_R and k.vaurio):
			_tuho(k, p)
			osui = true
		elif et <= VAURIO_R:
			_vaurio(k, p)
			osui = true
	if not osui and not lahin.is_empty() and ld < 70.0:
		_neuvo(lahin, p)


func _neuvo(k: Dictionary, p: Vector3) -> void:
	if _neuvo_t > 0.0 or _phase != "peli":
		return
	_neuvo_t = 1.8
	var et: Vector3 = p - (k.paikka as Vector3)
	var eteen := et.dot((k.nopeus as Vector3).normalized())
	var ylos := et.y - eteen * (k.nopeus as Vector3).normalized().y
	if absf(eteen) > absf(ylos):
		_sano("Jäi taakse! Enemmän ennakkoa!" if eteen < 0.0 else "Meni etteen! Vähemmän ennakkoa.", 1.8)
	else:
		_sano("Räjähti alla! Nosta putkia." if ylos < 0.0 else "Meni yli! Laske vähän.", 1.8)


## Sirpaleita: moottori savuaa, kone vaappuu mutta pysyy linjallaan.
func _vaurio(k: Dictionary, p: Vector3) -> void:
	k.vaurio = true
	k.sysays = 1.0
	k.vana = Rajahdys.vana(k.root, Vector3(0, 0.05, 1.7), 0.55)
	_irtopaloja(k.paikka, k.nopeus, 5)
	Sfx.palaute("mittari_ylos", -6.0)
	_sano("Savuaa! Vielä yks lähemmäs!", 2.0)


## Kone hajoaa: oikea siipi irti, moottori tuleen ja syöksyyn räjähdyksestä poispäin.
func _tuho(k: Dictionary, p: Vector3) -> void:
	pudotetut += 1
	var vanha: Node3D = k.root
	var m := Malli.luo(self, k.nro, true, false)
	m.root.transform = vanha.transform
	vanha.queue_free()
	k.root = m.root
	Malli.nokea(k.root, 0.35)
	k.aani = _kone_aani(k.root, k.i)
	k.vana = Rajahdys.vana(k.root, Vector3(0.0, 0.05, 1.55), 1.0)
	k.vana2 = Rajahdys.vana(k.root, Vector3(0.28, -0.13, 0.05), 0.55)  # siiven tynkä
	k.tila = "putoaa"
	k.aika = 0.0
	k.akseli = (k.nopeus as Vector3).normalized()
	var pois: Vector3 = ((k.paikka as Vector3) - p).normalized() if (k.paikka as Vector3).distance_to(p) > 0.1 else Vector3.UP
	k.nopeus = (k.nopeus as Vector3) * 0.86 + pois * 3.5
	k.kiert = 0.0
	k.kohde = _putoamispaikka(k.paikka + Vector3(k.nopeus.x, 0, k.nopeus.z) * 2.6)
	Rajahdys.ilmassa(self, to_global(k.paikka), 1.5)
	# Irronnut siipi lepattaa omaa rataansa, ja pieniä paloja lentää joka suuntaan.
	var w := Malli.irtosiipi(self)
	w.transform = vanha.transform * Transform3D(Basis(), Malli.SIIPI)
	_palat.append([w, (k.nopeus as Vector3) * 0.55 + Vector3(0, 7.0, 0) + (k.root as Node3D).basis.x.normalized() * 5.0,
		Vector3(0.25, 0.3, 1.0).normalized(), 7.5, 0.55])
	_irtopaloja(k.paikka, k.nopeus, 14)
	_tarina = maxf(_tarina, 0.5)
	_sano(KEHU[(pudotetut - 1) % KEHU.size()], 1.7)
	Sfx.palaute("onnistuminen", -4.0)
	if not _rakkarit.is_empty():
		_rk_jono = [[_t + 1.9, pudotetut % 2, HARMI[(pudotetut - 1) % HARMI.size()]]]
	if not _koneet.any(func(q: Dictionary) -> bool: return q.tila == "lento"):
		_seuraa = k
		_seuraa_t = 14.0


## Pellon kohta lähinnä luontaista putoamispaikkaa p (peli kehyksessä): pellon sisällä 9 m reunasta ja 45–95 m tykistä, jotta
## räjähdys näkyy tykille eikä jää metsän taakse. INF = ei peltoa.
func _putoamispaikka(p: Vector3) -> Vector3:
	var paras := Vector3.INF
	var pd := INF
	for alue: PackedVector2Array in Geometry2D.offset_polygon(pelto, -9.0):
		for x in range(-90, 91, 6):
			for z in range(-95, -44, 5):
				var q := Vector3(x, 0, z)
				var w := transform * q
				if q.length() > 95.0 or not Geometry2D.is_point_in_polygon(Vector2(w.x, w.z), alue):
					continue
				var d := Vector2(q.x - p.x, q.z - p.z).length()
				for k: Dictionary in _koneet:  # ei toisen hylyn päälle
					if k.tila == "maassa" and Vector2(k.paikka.x - q.x, k.paikka.z - q.z).length() < 13.0:
						d += 40.0
				if d < pd:
					pd = d
					paras = q
	return paras


func _irtopaloja(p: Vector3, v: Vector3, n: int) -> void:
	var V := Tykki.V
	for i in n:
		var mi := V.part(self, B.boxm(Vector3(randf_range(0.15, 0.7), 0.03, randf_range(0.12, 0.45))), p,
			V._mat("lennokki_harmaa", Color(0.62, 0.65, 0.68), 0.05, 0.62))
		_palat.append([mi, v * randf_range(0.3, 0.9) + Vector3(randf_range(-9, 9), randf_range(-3, 10), randf_range(-9, 9)),
			Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf_range(6, 16), 0.9])


## Irronneet osat: painovoima, ilmanvastus (kevyt levy leijuu) ja jäävät peltoon.
func _palat_tick(delta: float) -> void:
	for i in range(_palat.size() - 1, -1, -1):
		var q: Array = _palat[i]
		var n: Node3D = q[0]
		var v: Vector3 = q[1]
		v += Vector3.DOWN * PUTOAMA * delta - v * float(q[4]) * delta
		q[1] = v
		n.position += v * delta
		n.rotate((q[2] as Vector3), float(q[3]) * delta)
		var maa := _gy(n.position.x, n.position.z)
		if n.position.y < maa + 0.08:
			n.position.y = maa + 0.08
			_palat.remove_at(i)


## Ääni kohdasta p perille matkan mukaan.
func _aani(p: Vector3, nimi: String, db: float, pitch := 1.0) -> void:
	_aanet.append([_t + p.length() / AANI, p, nimi, db, pitch])


func _aanet_tick() -> void:
	for i in range(_aanet.size() - 1, -1, -1):
		var q: Array = _aanet[i]
		if _t < float(q[0]):
			continue
		var a: AudioStreamPlayer3D = Sfx.soitin3d(Sfx.stream(q[2]), q[3], q[4])
		a.unit_size = 45.0
		a.max_distance = 900.0
		a.position = q[1]
		add_child(a)
		a.finished.connect(a.queue_free)
		a.play()
		if q[2] == "rajahdys":
			_tarina = maxf(_tarina, 1.3)  # paineaalto tulee äänen mukana
		_aanet.remove_at(i)


func _sano(t: String, s: float) -> void:
	_kupla.text = "Isäntä: " + t
	_puhe = "Isäntä: " + t
	_kupla_t = s


# --- Lennokit --------------------------------------------------------------------------------------------------------

func _aallot(delta: float) -> void:
	var elossa := _koneet.any(func(k: Dictionary) -> bool: return k.tila in ["lento", "putoaa"])
	if elossa or not _seuraa.is_empty():
		_tauko = 1.2
		return
	_tauko -= delta
	if _tauko > 0.0:
		return
	_aalto += 1
	if _aalto >= 1:
		_loppu()
		return
	var linjat: Array = LINJAT[posmod(siemen, LINJAT.size())]
	for i in linjat.size():
		_uusi(linjat[i], i)
	_tauko = 1.6


func _uusi(l: Array, i: int) -> void:
	var nro := _koneet.size() + 1
	var m := Malli.luo(self, nro)
	(m.root as Node3D).scale = Vector3.ONE * KOKO
	var puoli := -1.0 if posmod(siemen, 2) == 0 else 1.0
	var k := {"root": m.root, "nro": nro, "i": i, "linja": l, "puoli": puoli, "t": -float(l[4]),
		"tila": "lento", "paikka": Vector3.ZERO, "nopeus": Vector3.ZERO, "vaurio": false, "sysays": 0.0, "aika": 0.0}
	k.paikka = reitti(k, k.t)
	k.nopeus = reitti(k, k.t + 1.0) - k.paikka
	k.aani = _kone_aani(m.root, i)
	_koneet.append(k)


func _kone_aani(n: Node3D, i: int) -> AudioStreamPlayer3D:
	var a: AudioStreamPlayer3D = Sfx.loop_on(n, "suihku", 3.0)
	a.pitch_scale = 1.0 + 0.06 * i
	a.unit_size = 48.0
	a.max_distance = 650.0
	return a


## Lennokin paikka ajassa t: suora linja vakiokorkeudella puolelta toiselle (LINJAT).
func reitti(k: Dictionary, t: float) -> Vector3:
	var l: Array = k.linja
	var suunta := Vector3(float(k.puoli) * -1.0, 0, 0).rotated(Vector3.UP, l[3])
	return Vector3(0, l[0], -float(l[1])) + suunta * (-LINJA + float(l[2]) * t)


func kesto(k: Dictionary) -> float:
	return LINJA * 2.0 / float(k.linja[2])


func _lenna(delta: float) -> void:
	for k: Dictionary in _koneet:
		var r: Node3D = k.root
		match k.tila:
			"lento":
				k.t += delta
				if k.t > kesto(k):
					k.tila = "karkasi"
					_karkasi += 1
					r.visible = false
					k.aani.stop()
					continue
				k.paikka = reitti(k, k.t)
				k.sysays = maxf(0.0, k.sysays - delta * 0.7)
				var vaapu: float = sin(_t * 1.1 + k.i * 2.0) * 0.03 + sin(_t * 9.0) * 0.35 * k.sysays + (sin(_t * 2.7) * 0.09 if k.vaurio else 0.0)
				r.position = k.paikka
				r.basis = (Basis.looking_at((k.nopeus as Vector3).normalized(), Vector3.UP) * Basis(Vector3.FORWARD, vaapu)).scaled(Vector3.ONE * KOKO)
			"putoaa":
				_putoa(k, delta)


## Syöksy: nokka painuu lentosuunnan mukana, siivetön puoli vetää kierteeseen, joka kiihtyy; moottori ulvoo ja kuolee.
func _putoa(k: Dictionary, delta: float) -> void:
	k.aika += delta
	var a: float = k.aika
	var v: Vector3 = k.nopeus
	v += Vector3.DOWN * PUTOAMA * 0.95 * delta
	v -= Vector3(v.x, 0, v.z) * 0.13 * delta
	var kohde: Vector3 = k.kohde
	if kohde == Vector3.INF:
		v = v.rotated(Vector3.UP, -0.32 * delta * minf(1.0, a))  # kaartuu puuttuvan siiven puolelle
	else:
		# Kaarto peltoon: tasainen kiihtyvyys, jolla jäljellä oleva putoamisaika riittää.
		var h: float = maxf(0.5, k.paikka.y - _gy(kohde.x, kohde.z))
		var g1 := PUTOAMA * 0.95
		var aika := maxf(0.25, (v.y + sqrt(v.y * v.y + 2.0 * g1 * h)) / g1)
		var acc := (Vector3(kohde.x - k.paikka.x, 0, kohde.z - k.paikka.z) - Vector3(v.x, 0, v.z) * aika) * 2.0 / (aika * aika)
		v += acc.limit_length(15.0) * delta
	k.nopeus = v
	k.paikka += v * delta
	k.kiert += delta * minf(6.5, 0.8 + a * 2.4)
	var r: Node3D = k.root
	r.position = k.paikka
	var suunta: Vector3 = (k.akseli as Vector3).slerp(v.normalized(), smoothstep(0.0, 1.6, a)).normalized()
	var b := Basis.looking_at(suunta, Vector3.UP if absf(suunta.y) < 0.98 else Vector3.RIGHT)
	r.basis = (b * Basis(Vector3.FORWARD, k.kiert) * Basis(Vector3.RIGHT, sin(a * 5.0) * 0.12)).scaled(Vector3.ONE * KOKO)
	k.aani.pitch_scale = clampf(1.0 + a * 0.16, 0.4, 1.9)
	if k.paikka.y <= _gy(k.paikka.x, k.paikka.z) + 0.8:
		_maahan(k)


## Isku peltoon: iso räjähdys, multaa, palanut kraatteri, hylyn osat pystyssä, liekki ja savupatsas, moottori vierii.
func _maahan(k: Dictionary) -> void:
	k.tila = "maassa"
	k.aani.stop()
	for av: String in ["vana", "vana2"]:
		if k.has(av) and is_instance_valid(k[av]):
			var vn: Node3D = k[av]
			var tr := vn.global_transform
			vn.get_parent().remove_child(vn)
			add_child(vn)
			vn.global_position = tr.origin
			vn.sammuta()
	var p: Vector3 = k.paikka
	p.y = _gy(p.x, p.z)
	k.paikka = p
	var kulku := Vector3(k.nopeus.x, 0, k.nopeus.z).normalized()
	Rajahdys.rajayta(self, to_global(p + Vector3(0, 0.8, 0)), 3.0)
	get_tree().create_timer(0.22).timeout.connect(func() -> void:  # polttoaine syttyy hetkeä myöhemmin
		if is_inside_tree():
			Rajahdys.rajayta(self, to_global(p + kulku * 3.5 + Vector3(0, 0.6, 0)), 1.8))
	_aani(p, "rajahdys", 10.0, randf_range(0.92, 1.04))
	Roiskeet.palat3d(self, p + Vector3(0, 0.4, 0), Color(0.27, 0.19, 0.12), 60, 15.0, Vector3(0.5, 0.25, 0.4))
	Roiskeet.palat3d(self, p + Vector3(0, 0.4, 0), Color(0.5, 0.52, 0.2), 40, 11.0, Vector3(0.6, 0.02, 0.05))
	# Kraatteri: mustunut maa ja multavalli.
	var V := Tykki.V
	var noki := V.part(self, B.cyl(4.2, 4.2, 0.02, 28), p + Vector3(0, 0.05, 0), V._mat("lennokki_noki", Color(0.06, 0.05, 0.045), 0.0, 1.0))
	noki.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 16:
		var a := TAU * i / 16.0 + randf() * 0.25
		var q := p + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 4.0)
		q.y = _gy(q.x, q.z) + 0.1
		var koko := randf_range(0.45, 0.95)
		var mk := V.part(self, B.sphere(1.0, 7), q, V._mat("lennokki_multa", Color(0.2, 0.14, 0.09), 0.0, 1.0), Vector3(randf(), randf() * TAU, 0))
		mk.scale = Vector3(koko * 1.3, koko * 0.6, koko)
	# Hylky: runko vinossa nokka maassa, nokinen.
	var r: Node3D = k.root
	r.position = p + Vector3(0, 1.05 * KOKO, 0) - kulku * 0.8
	r.basis = (Basis(Vector3.UP, atan2(-kulku.x, -kulku.z)) * Basis(Vector3.RIGHT, -1.0) * Basis(Vector3.FORWARD, 0.5)).scaled(Vector3.ONE * KOKO)
	Malli.nokea(r, 0.86)
	Rajahdys.savuta(self, to_global(p + Vector3(0, 1.6, 0)), 1.0)
	var tuli: Node3D = Rajahdys.vana(self, p + Vector3(0, 1.0, 0), 1.7)
	k.tuli = tuli
	for i in 1:  # irronnut moottori vierii savusta
		var n := Node3D.new()
		add_child(n)
		Malli.moottori(n)
		Rajahdys.vana(n, Vector3.ZERO, 0.3)
		n.scale = Vector3.ONE * KOKO
		n.position = p + kulku * 2.0
		_renkaat.append([n, (kulku.rotated(Vector3.UP, 0.5 - i * 1.1) * (13.0 - i * 3.0))])
	if is_same(_seuraa, k):
		_seuraa_t = 2.6


func _renkaat_tick(delta: float) -> void:
	for i in range(_renkaat.size() - 1, -1, -1):
		var n: Node3D = _renkaat[i][0]
		var v: Vector3 = _renkaat[i][1]
		if v.length() < 0.3:
			_renkaat.remove_at(i)
			continue
		n.position += v * delta
		n.position.y = _gy(n.position.x, n.position.z) + 0.14 * KOKO
		n.rotation = Vector3(n.rotation.x - v.length() * delta / (0.14 * KOKO), atan2(-v.x, -v.z), 0.0)
		_renkaat[i][1] = v * exp(-0.8 * delta)


# --- Loppu -----------------------------------------------------------------------------------------------------------

static func arvosana(n: int, kaikki: int) -> String:
	if n >= kaikki:
		return "täydellinen"
	return "onnistui" if n >= 1 else ""


func _loppu() -> void:
	_phase = "loppu"
	_pt = 0.0
	if pudotetut >= 1:
		Sfx.palaute("voitto" if pudotetut >= yht else "onnistuminen")
		Riemu.juhli(self, [_isanta], 3 if pudotetut >= yht else 2, 4.0)
		_sano("Molemmat alhaalla! Nyt on taas taivas hiljaa." if pudotetut >= yht else "Yks alhaalla! Toinen karkas Vaalaan päin.", 3.2)
		if not _rakkarit.is_empty():
			_rk_jono = [[_t + 3.4, 0, "Me tullaan vielä takasin!"]]
	else:
		Sfx.palaute("havio" if pudotetut == 0 else "virhe")
		_sano("Voi hyvänen aika, ne vie ne lehtiset Vaalaan!", 6.0)
	get_tree().create_timer(7.0).timeout.connect(func() -> void:
		if is_inside_tree():
			_lopeta(false))


func _lopeta(quit: bool) -> void:
	if is_queued_for_deletion():
		return
	CamCtl.need_mouse = false
	if is_instance_valid(_me):
		_me.queue_free()
	tykki.kierto.rotation.y = 0.0
	tykki.korotus.rotation.x = 0.25
	tykki.korotus.position = Tykki.NIVEL
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	finished.emit({"pudotetut": pudotetut, "yht": yht, "quit": quit, "ohi": _karkasi > 0})
	queue_free()


# --- Käyttöliittymä --------------------------------------------------------------------------------------------------

## Isäntä jää kuvan alle, kun tähdätään korkealle: silloin repliikki näkyy laatikossa oikeassa alakulmassa, nokka häneen päin.
func _puhe_ruutuun(ci: Control, s: Vector2, f: Font) -> void:
	var p := _kupla.global_position
	var c := _cam.unproject_position(p) * s / Vector2(get_viewport().get_visible_rect().size)
	var kuvassa := not _cam.is_position_behind(p) and Rect2(150.0, 90.0, s.x - 300.0, s.y - 175.0).has_point(c)
	_kupla.visible = kuvassa
	if kuvassa or _kupla_t <= 0.0:
		return
	var w := f.get_string_size(_puhe, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 44.0
	var r := Rect2(s.x - w - 30.0, s.y - 122.0, w, 46.0)
	var x := r.end.x - 60.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 12, r.end.y - 2), Vector2(x + 12, r.end.y - 2), Vector2(x + 10, r.end.y + 20)]), Color(0.98, 0.94, 0.82, 0.96))
	MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.96), 10, 4, Color(0.35, 0.25, 0.15), 2)
	ci.draw_string(f, r.position + Vector2(0, 30), _puhe, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.2, 0.14, 0.08))


## Kuvan ulkopuolella lentävät koneet: nuoli ruudun reunassa.
func _reunanuolet(ci: Control, s: Vector2) -> void:
	for k: Dictionary in _koneet:
		if k.tila != "lento" or k.t < 0.0:
			continue
		var l: Vector3 = _cam.to_local(to_global(k.paikka))
		var c := _cam.unproject_position(to_global(k.paikka)) * s / Vector2(get_viewport().get_visible_rect().size)
		if l.z < 0.0 and Rect2(Vector2.ZERO, s).grow(-20.0).has_point(c):
			continue
		var d := Vector2(l.x, -l.y).normalized()
		var kesk := s / 2.0
		var m := minf((s.x / 2.0 - 46.0) / maxf(0.001, absf(d.x)), (s.y / 2.0 - 90.0) / maxf(0.001, absf(d.y)))
		var p := kesk + d * m
		var n := d.orthogonal()
		var kolmio := PackedVector2Array([p + d * 20.0, p - d * 12.0 + n * 15.0, p - d * 5.0, p - d * 12.0 - n * 15.0])
		ci.draw_colored_polygon(kolmio, Color(1.0, 0.72, 0.2, 0.95))
		kolmio.append(kolmio[0])
		ci.draw_polyline(kolmio, Color(0.12, 0.08, 0.03, 0.9), 2.5, true)


func _draw_hud() -> void:
	var ci := _hud_c
	var s := ci.size
	var f := ThemeDB.fallback_font
	MG.box(ci, Rect2(20, 14, 520, 44), Color(0.08, 0.07, 0.06, 0.8), 8)
	ci.draw_string(f, Vector2(36, 43), "LENNOKINTORJUNTA · alhaalla %d / %d · ammuksia %d" % [pudotetut, yht, _jaljella],
		HORIZONTAL_ALIGNMENT_LEFT, 490, 18, Color(1, 0.97, 0.9))
	if _phase == "loppu":
		var w := 560.0
		var r := Rect2((s.x - w) / 2.0, s.y - 196.0, w, 128)
		MG.box(ci, r, Color(0.98, 0.94, 0.82, 0.96), 10, 5, Color(0.35, 0.25, 0.15), 2)
		var a := arvosana(pudotetut, yht)
		ci.draw_string(f, r.position + Vector2(0, 44), "%d / %d lennokkia alhaalla" % [pudotetut, yht], HORIZONTAL_ALIGNMENT_CENTER, w, 28, Color(0.2, 0.14, 0.08))
		ci.draw_string(f, r.position + Vector2(0, 78), "Torjunta: %s" % a if a != "" else "Lennokit pääsi Vaalaan.", HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color(0.35, 0.22, 0.1))
		ci.draw_string(f, r.position + Vector2(0, 106), ("Ammuksia jäi %d" % _jaljella) if pudotetut >= yht else ("Vaalan keskustaan pääsi %d" % (yht - pudotetut)), HORIZONTAL_ALIGNMENT_CENTER, w, 16, Color(0.4, 0.32, 0.22))
		return
	# Tähtäin: ammuksen paikka 155 m:n päässä (kaari mukana); rengas näyttää latauksen.
	_puhe_ruutuun(ci, s, f)
	if not _seuraa.is_empty():
		return
	_reunanuolet(ci, s)
	var lentoaika := 155.0 / LAHTO
	var kohta := to_global(suu() + _suunta() * 155.0 + Vector3.DOWN * 0.5 * PUTOAMA * lentoaika * lentoaika)
	if not _cam.is_position_behind(kohta):
		var c := _cam.unproject_position(kohta) * s / Vector2(get_viewport().get_visible_rect().size)
		var vari := Color(1, 1, 1, 0.9) if _lataus <= 0.0 else Color(1.0, 0.7, 0.25, 0.9)
		for e: Array in [[3.0, Color(0, 0, 0, 0.45)], [0.0, vari]]:
			ci.draw_arc(c, 23.0, 0, TAU, 40, e[1], 2.0 + e[0], true)
			for k in 4:
				var d := Vector2.RIGHT.rotated(k * PI / 2.0)
				ci.draw_line(c + d * 13.0, c + d * 23.0, e[1], 2.0 + e[0], true)
			ci.draw_circle(c, 2.2 + e[0] * 0.4, e[1])
		if _lataus > 0.0:
			ci.draw_arc(c, 31.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - _lataus / LATAUS), 40, Color(1.0, 0.7, 0.25), 4.0, true)
	if _say_t > 0.0:
		MG.box(ci, Rect2((s.x - 300) / 2.0, 76, 300, 42), Color(0.98, 0.94, 0.82, 0.95), 10, 4, Color(0.35, 0.25, 0.15), 2)
		ci.draw_string(f, Vector2((s.x - 300) / 2.0, 104), _say, HORIZONTAL_ALIGNMENT_CENTER, 300, 20, Color(0.2, 0.14, 0.08))
