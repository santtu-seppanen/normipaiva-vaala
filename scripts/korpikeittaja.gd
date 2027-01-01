extends Node3D
## Korpi-Kalle: Neittävän korpikeittäjä mökin metsässä (paikka Mokki.still_position). Vanha maitotonkka pannuna
## kolmijalalla tulella, kuparikierukka puroveden jäähdyttämään saaviin, tisle lasipulloihin, risuista ja
## pressusta tehty suoja ja savu, joka nousee kuusikosta (vehkeet: pontikkavehkeet.gd). Kalle istuu pölkyllä kuksa kädessä ja
## maistelee. Myy pontikkaa (main.gd _kalle_logic); nimismiehen ratsian jälkeen Kalle piiloutuu loppupäiväksi (set_hiding).
## Paikallinen -Z = kohti mökkiä.

const Esineet := preload("res://scripts/retki_esineet.gd")
const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Tupru := preload("res://scripts/tupru.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")
const Vehkeet := preload("res://scripts/pontikkavehkeet.gd")
const Halkopino := preload("res://scripts/halkopino.gd")
const Kiuaskivi := preload("res://scripts/kiuaskivi.gd")
const Varusteet := preload("res://scripts/porukan_varusteet.gd")
const Ote := preload("res://scripts/ote.gd")
const Pose := preload("res://scripts/pose.gd")
const Mokki := preload("res://scripts/mokki.gd")
const SanttuTyo := preload("res://scripts/santtu_tyo.gd")

const POLKKY := Vector3(-1.05, 0, -1.25)  # Kallen istuin, kasvot tulisijaan (origo)
const TYNNYRI := Vector3(0.80, 0, -0.55)  # mäskitynnyri, jota Vili hämmentää (rikos/vilin_pannu.gd)
const KUKSA_R := 0.036
const MAISTELU := 11.0  # kulausten väli (s)

const KALLE := {
	"kuka": "kalle",  # päähahmo: kasvot, joilla on ilmeet ja puhuva suu (character.gd _kasvot, docs/ilmeet.md)
	"shirt": Color(0.3, 0.32, 0.22), "tuck": true, "pants": Color(0.2, 0.2, 0.24), "shoes": Color(0.1, 0.08, 0.06), "shoe": "kumisaapas",
	"hair": "Hair_Long", "iakas": true, "hair_color": Color(0.6, 0.58, 0.55), "beard": true, "parta": "pitka", "height": 1.7,
	"skin": Color(0.95, 0.8, 0.72), "belly": 0.2, "bulk": -0.3, "shoulders": -0.2,
}
const LINES := ["Kuka sut tänne lähetti? Santtu, vai?", "Tonkasta tulee parempaa kuin Alkon hyllystä.",
	"Kahdestoista kesä samalla pannulla. Nimismies ei ole vielä löytänyt.", "Hiljaa! Kuulitko auton?",
	"Puolukasta saa makua, mutta sokeri sen tekee.", "Pelson vangit osti multa aikoinaan. Hyviä asiakkaita."]

var kalle: Node3D
var hiding := false
var mela: Node3D  # tynnyriin nojaava hämmennin: piilossa, kun Vili käyttää sitä
var maski: Node3D  # mäskin pinta, pyörii hämmentäessä
var _bubble: Label3D
var _bubble_t := 0.0
var _kuksa: Node3D
var _reisi := Vector3.INF  # kuksan lepopaikka oikean reiden päällä Kallen kehyksessä
var _pisara: MeshInstance3D
var _t := 0.0
var _maassa: Array[Node3D] = []  # leirin osat, jotka asetetaan näkyvän maan pintaan (maahan)


func _ready() -> void:
	_build_still()
	var etu := -POLKKY.normalized()
	kalle = Looks.make(self, KALLE)
	kalle.position = POLKKY + etu * -Mokki.SANTTU_SEAT.z + Vector3(0, Mokki.SANTTU_SEAT.y, 0)
	kalle.rotation.y = B.yaw_to(etu)
	kalle.play("Sitting_Idle", 0.0)
	_maassa.append(kalle)
	for n in _maassa:
		n.set_meta("y0", n.position.y)
	_kuksa = Varusteet.kuksa()
	Ote.hold(kalle, "_r", _kuksa, KUKSA_R, Vector3(0, 0.035, 0), {"pysty": 1.0})
	_bubble = B.bubble(self, kalle.position + Vector3(0, 1.55, 0))  # katoksen alla


## Leirin osat näkyvän maan pintaan, kun maasto on valmis (mokki.gd _rakennus_loppuun): maa vaihtelee leirin alalla.
func maahan(mokki: Node3D) -> void:
	position.y = mokki.ground_h(position.x, position.z)
	for n in _maassa:
		var p: Vector3 = transform * Vector3(n.position.x, 0, n.position.z)
		n.position.y = float(n.get_meta("y0")) + mokki.ground_h(p.x, p.z) - position.y
	_bubble.position.y = kalle.position.y + 1.55


func say(text: String, seconds := 3.2) -> void:
	if hiding:
		return
	_bubble.text = "Korpi-Kalle: " + text
	_bubble_t = seconds
	kalle.play("Sitting_Talking", 0.3)


func set_hiding(on: bool) -> void:
	hiding = on
	kalle.visible = not on
	_kuksa.visible = not on
	if on:
		_bubble.text = ""


func _process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
			kalle.play("Sitting_Idle", 0.3)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 30.0:
		return
	_t += delta
	_tippuu()
	if kalle.visible:
		# Kulaus vain, kun Kalle ei puhu.
		var u := fposmod(_t, MAISTELU) / 2.8
		_kasi(smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.70, 1.0, u)) if _bubble_t <= 0.0 else 0.0)


## Oikea käsi pitää kuksan reiden päällä (sip 0) tai tuo sen suulle (sip 1), kallistus kasvoja kohti (vrt. tupari_kohtaus.gd _kasi).
func _kasi(sip: float) -> void:
	if _reisi == Vector3.INF:
		var polvi: Vector3 = kalle.bone_position("calf_r")
		var p: Vector3 = polvi.lerp(kalle.bone_position("thigh_r"), 0.30)
		var y := Pose.top_y(Pose.limb_points(kalle, kalle, ["thigh_r"]), p, 0.045)
		_reisi = Vector3(p.x, (y if y > -INF else p.y + 0.075) + 0.004, p.z)
	var tilt: Vector3 = (Vector3.UP * cos(1.0) + kalle.global_basis.z * sin(1.0)).normalized()
	kalle.set_grip_up("_r", Vector3.UP.slerp(tilt, sip))
	kalle.set_override("neck_01", Vector3.RIGHT, sip * 0.22)
	var suu: Vector3 = kalle.bone_position("Head") + Vector3(0, -0.045, -0.125)
	var vihje: Vector3 = kalle.bone_position("upperarm_r") + Vector3(lerpf(0.25, 0.4, sip), -0.45, lerpf(0.15, 0.0, sip))
	var sk: Skeleton3D = kalle.skeleton
	var kehys: Transform3D = kalle.model.transform * sk.transform
	var hi := sk.find_bone("hand_r")
	for _k in 3:
		var hg := kehys * sk.get_bone_global_pose(hi)
		var a := _reisi - hg.basis * (_kuksa.transform * Vector3.ZERO)
		var b := suu - hg.basis * (_kuksa.transform * Vector3(0, 0.0655, 0))
		kalle.set_ik("arm_r", "upperarm_r", "lowerarm_r", "hand_r", a.lerp(b, sip) + Vector3(0, 0, -0.05 * sin(PI * sip)), vihje)
		kalle.refresh_pose()


## Tisle tippuu putken päästä suppiloon: pisara kasvaa ja putoaa.
func _tippuu() -> void:
	var t := fposmod(_t, 0.95)
	var kasvu := clampf(t / 0.8, 0.0, 1.0)
	var putoaa := maxf(t - 0.8, 0.0)
	_pisara.scale = Vector3(1, 1.25, 1) * lerpf(0.25, 1.0, kasvu)
	_pisara.position = Vehkeet.tippa() + Vector3(0, -4.9 * putoaa * putoaa, 0)
	_pisara.visible = putoaa < 0.14


func _maahan_kiinni(n: Node3D, p: Vector3, kierto := Vector3.ZERO) -> Node3D:
	n.position = p
	n.rotation = kierto
	add_child(n)
	_maassa.append(n)
	return n


func _build_still() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var keitin := Vehkeet.keitin()  # tonkka tulella, putki ja saavi
	add_child(keitin)
	add_child(Vehkeet.tulisija(atan2(POLKKY.z, POLKKY.x) + 0.55))  # puut syötetään Kallen puolelta
	_pisara = B.mesh(self, B.sphere(0.0042, 8), Vehkeet.tippa(), Color.WHITE)
	_pisara.material_override = Varusteet.kiilto(Color(0.85, 0.92, 0.95), 0.2, 0.05)
	# Pullo putken alla, suppilo kaulassa; täydet rivissä lankun päällä. Ei etikettiä, puutulppa.
	var alla := Juomat.tee("viina:pontikka", {"seg": 20, "etaisyys": 45.0, "taso": 0.42, "auki": true})
	alla.position = Vector3(Vehkeet.tippa().x, 0, Vehkeet.tippa().z)
	add_child(alla)
	var kivi := Vehkeet.laakakivi()
	kivi.position = alla.position
	kivi.rotation.y = -atan2(Vehkeet.ULOS.z, Vehkeet.ULOS.x) + PI / 2.0  # kapea suunta kantoa kohti
	add_child(kivi)
	var suppilo := Vehkeet.suppilo()
	suppilo.position = alla.position + Vector3(0, 0.166, 0)
	suppilo.rotation.y = 1.9
	add_child(suppilo)
	var hylly := Node3D.new()
	for sx: float in [-1.0, 1.0]:
		var h := Halkopino.halko(20 + int(sx), 0.10, 0.24)
		h.position = Vector3(sx * 0.30, -0.02, 0)
		hylly.add_child(h)
	hylly.add_child(Vehkeet.lankku())
	for k in 5:
		var bt := Juomat.tee("viina:pontikka", {"seg": 20, "etaisyys": 45.0, "taso": [1.0, 0.95, 1.0, 0.9, 0.97][k]})
		bt.position = Vector3(-0.30 + k * 0.135 + 0.015 * sin(k * 5.0), Vehkeet.LANKKU_Y, 0.012 * cos(k * 3.0))
		bt.rotation.y = k * 1.3
		hylly.add_child(bt)
	_maahan_kiinni(hylly, Vector3(1.55, 0, 1.05), Vector3(0, -0.25, 0))
	# Jäähdytysvesi sangossa, mäski tynnyrissä.
	var sanko := Kiuaskivi.sanko()
	var vesi := B.mesh(sanko, B.cyl(Kiuaskivi.SANKO_R - 0.02, Kiuaskivi.SANKO_R - 0.02, 0.002, 24), Vector3(0, Kiuaskivi.SANKO_H * 0.72, 0), Color.WHITE)
	vesi.material_override = Varusteet.kiilto(Color(0.05, 0.09, 0.10), 0.3, 0.05)
	_maahan_kiinni(sanko, Vector3(0.78, 0, 0.72), Vector3(0, 2.2, 0))
	var tynnyri := Vehkeet.maskitynnyri()
	maski = tynnyri.get_node("Maski")
	_maahan_kiinni(tynnyri, TYNNYRI, Vector3(0, -0.35, 0))
	mela = Vehkeet.mela()  # nojaa tynnyrin reunaan
	mela.transform = Transform3D(Basis(Vector3.BACK, -atan2(0.295, 0.565)), Vector3(-0.115, 0.02, 0.01))
	tynnyri.add_child(mela)
	# Sokerisäkit katoksen alla kahden rangan päällä, avattu säkki ja kauha vieressä.
	var sakit := Node3D.new()
	for sz: float in [-1.0, 1.0]:
		var ranka := Halkopino.halko(31 + int(sz), 0.09, 0.62)
		ranka.position = Vector3(0, -0.015, sz * 0.17)
		ranka.rotation.y = PI / 2.0
		sakit.add_child(ranka)
	for k in 3:
		var sakki := Vehkeet.sakki(k % 2)
		sakki.position = Vector3([0.0, 0.02, -0.02][k], Halkopino.RIVI - 0.022 + k * 0.122, [0.0, -0.02, 0.015][k])
		sakki.rotation.y = [0.05, PI - 0.10, 0.16][k]
		sakit.add_child(sakki)
	_maahan_kiinni(sakit, Vector3(-2.02, 0, -1.95), Vector3(0, 0.5, 0))
	_maahan_kiinni(Vehkeet.sakki_auki(), Vector3(-1.55, -0.005, -2.28), Vector3(0, PI + 0.5, 0))
	# Halkopino tulen vieressä ja kirves pilkkomispölkyssä.
	_maahan_kiinni(Halkopino.pino(1.05, 0.52, {"siemen": 5, "syvyys": 0.42, "pelti": false, "kolmio": 0.6}), Vector3(-1.45, -0.01, 0.42), Vector3(0, 0.45, 0))
	var hakkuu := Pihatyokalut.polkky(0.44, 0.19, 0.22, 11, 0.06, 0.6)
	_maahan_kiinni(hakkuu, Vector3(-0.70, -0.06, 1.35))
	var kirves := Pihatyokalut.kirves()
	var ak := Basis(Vector3.UP, -2.2) * SanttuTyo._isku_kanta(deg_to_rad(-28.0))
	kirves.transform = Transform3D(ak, Vector3(0, 0.44 - 0.028, 0) - ak * Vector3(0.131, Pihatyokalut.KIRVES_PAA, 0))
	hakkuu.add_child(kirves)
	# Pressukatos seipäiden varassa: etureuna (-Z, tulijan puoli) 2,5 m ja takareuna 2,1 m, joten Kalle, Vili ja asioiva pelaaja mahtuvat alle seisomaan
	# (matala katos kulki puhujan kasvojen läpi, N21). Kangas painuu keskeltä, päällä kuusenhavuja.
	var pinta := func(u: float, v: float) -> Vector3:  # u, v 0..1: leveys ja syvyys
		return Vector3(lerpf(-2.60, 0.28, u), lerpf(2.5, 2.1, v) - 0.1 * sin(PI * u) * sin(PI * v), lerpf(-2.75, -0.72, v))
	for q: Array in [[0.03, 0.03], [0.97, 0.03], [0.03, 0.97], [0.97, 0.97]]:
		var y: Vector3 = pinta.call(q[0], q[1])
		var seivas := Vehkeet.seivas(y.y + 0.09, int(q[0] * 2.0) + int(q[1] * 2.0) * 2)
		seivas.position = Vector3(y.x, 0, y.z)
		add_child(seivas)
	var g := []
	for i in 9:
		var r := PackedVector3Array()
		for k in 9:
			r.append(pinta.call(k / 8.0, i / 8.0))
		g.append(r)
	Esineet.kangas(self, g, Color(0.3, 0.33, 0.22), func(i: int, k: int) -> float: return 0.86 if (i + k) % 3 == 0 else 1.0)
	for k in 15:  # kuusenhavut lappeellaan kankaan päällä, eivät kauas reunan yli
		var u := 0.16 + 0.68 * fposmod(k * 0.381 + 0.1, 1.0)
		var v := 0.16 + 0.68 * fposmod(k * 0.237, 1.0)
		var p: Vector3 = pinta.call(u, v)
		var kalt := atan2((pinta.call(u, v + 0.05) as Vector3).y - (pinta.call(u, v - 0.05) as Vector3).y, 0.10 * 2.03)
		var h := Vehkeet.havu(1.0, 1 + k % 2)  # kaksi mallia riittää: koko ja kulma vaihtelevat
		h.transform = Transform3D(Basis(Vector3.RIGHT, -kalt) * Basis(Vector3.UP, k * 1.7).scaled(Vector3.ONE * [0.9, 1.1, 1.0][k % 3]), p + Vector3(0, 0.012 + 0.006 * (k % 4), 0))
		(h.get_child(0) as MeshInstance3D).visibility_range_end = 45.0
		add_child(h)
	# Kallen istuin kuten Santun kanto (mokki.gd SEAT_OVER_ROOT), 2 cm matalampi: Kalle on vankempi.
	_maahan_kiinni(Pihatyokalut.polkky(Mokki.SANTTU_SEAT.y + Mokki.SEAT_OVER_ROOT + 0.05 - 0.022, 0.2, 0.23, 4), POLKKY - Vector3(0, 0.05, 0))
	for q: Array in [[Vector3(0.7, 1.2, 0.7), Vector3(0, 0.6, 0)], [Vector3(0.7, 0.9, 0.7), Vehkeet.SAAVI + Vector3(0, 0.45, 0)], [Vector3(0.42, 0.9, 0.42), TYNNYRI + Vector3(0, 0.45, 0)],
			[Vector3(0.8, 0.6, 0.8), Vector3(-1.95, 0.3, -2.0)], [Vector3(0.95, 0.6, 0.6), Vector3(-1.45, 0.3, 0.42)], [Vector3(0.4, 0.5, 0.4), Vector3(-0.70, 0.25, 1.35)]]:
		body.add_child(B.box_shape(q[0], q[1]))
	# Savu nousee kuusikosta: näkyy kauas (ja RC-helikopterilla).
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(0, 1.3, 0)
	smoke.amount = 72
	smoke.lifetime = 7.0
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.16, 0.32, 0)
	smoke.initial_velocity_min = 0.9
	smoke.initial_velocity_max = 1.3
	smoke.angle_min = -180.0
	smoke.angle_max = 180.0
	smoke.angular_velocity_min = -14.0
	smoke.angular_velocity_max = 14.0
	smoke.scale_amount_min = 1.5
	smoke.scale_amount_max = 2.8
	# Ohut pannun suulla ja hälvenevä ylhäällä (V-870).
	var haive := Gradient.new()
	haive.offsets = PackedFloat32Array([0.0, 0.05, 0.3, 0.75, 1.0])
	haive.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0)])
	smoke.color_ramp = haive
	var savyt := Gradient.new()
	savyt.set_color(0, Color(0.72, 0.73, 0.77))
	savyt.set_color(1, Color(1.0, 1.0, 1.0))
	smoke.color_initial_ramp = savyt
	var kasvu := Curve.new()  # pieni pannun suulla, levenee noustessaan
	kasvu.add_point(Vector2(0.0, 0.16))
	kasvu.add_point(Vector2(0.3, 0.52))
	kasvu.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = kasvu
	var sm := QuadMesh.new()  # pehmeä täplä: pallot näyttivät kovareunaisilta kuplilta
	sm.size = Vector2(1.3, 1.3)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.8, 0.8, 0.83, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true  # ilman tätä koko ei vaikuta, ja syntymättömät hiukkaset piirtyvät mustina täysikokoisina alkupisteeseen
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = Tupru.tekstuuri()
	mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA  # kameran läpi kulkeva täplä ei peitä koko kuvaa
	mat.distance_fade_min_distance = 0.6
	mat.distance_fade_max_distance = 2.5
	sm.material = mat
	smoke.mesh = sm
	add_child(smoke)
	Sfx.loop_on(self, "nuotio", -12.0)
