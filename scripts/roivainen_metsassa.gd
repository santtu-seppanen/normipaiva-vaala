extends CharacterBody3D
## Roivainen metsässä (rikos/vilin_pannu.gd): kävelee polkua kohti pontikkapannua. Pelaaja huutelee hänet peräänsä ja johdattaa
## muualle: seuraa pelaajaa, kunnes kadottaa näkyvistä. Kaukana pannusta kadottanut luovuttaa, lähellä kadottanut palaa polulle.

const B := preload("res://scripts/build.gd")
const Ratsia := preload("res://scripts/ratsia.gd")

signal loysi  # pääsi pannulle
signal luovutti  # eksytetty tarpeeksi kauas
signal kiinni  # sai pelaajan kiinni

const HAKU_V := 1.45  # polkua haistellen
const SEURAA_V := 3.3  # pelaajan perässä: kävelyä (2,3) nopeampi, juoksua (5,4) hitaampi
const NAKO := 24.0  # tätä kauempaa pelaaja katoaa
const KIINNI_R := 1.5
const PERILLA_R := 7.0
const EKSYNYT_R := 75.0  # näin kaukana pannusta kadottanut ei enää löydä takaisin

var pannu := Vector3.ZERO  # maailman paikka
var pelaaja: Node3D
var vaihe := "haku"  # haku, seuraa, etsii, juttelee, lahtee
var _t := 0.0
var _body: Node3D
var _kupla: Label3D
var _kupla_t := 0.0
var _anim := ""
var _jumi_t := 0.0
var _sivu := 1.0


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1  # puut ja kivet, kuten nimismies.gd
	var cs := CollisionShape3D.new()
	var m := CapsuleShape3D.new()
	m.radius = 0.3
	m.height = 1.2
	cs.shape = m
	cs.position.y = 1.1
	add_child(cs)
	_body = Ratsia.konstaapeli(self)
	_soita("Walk")
	_kupla = B.bubble(self, Vector3(0, 2.3, 0))
	sano("Kumma haju. Rankkia ja kaksitahtista.")


func hahmo() -> Node3D:
	return _body


func sano(t: String, s := 3.5) -> void:
	_kupla.text = "Roivainen: " + t
	_kupla_t = s


func _soita(a: String) -> void:
	if a != _anim:
		_anim = a
		_body.play(a, 0.25)


static func _vaaka(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(b.x - a.x, 0, b.z - a.z)


## Pelaaja huutelee: Roivainen lähtee perään.
func houkuta() -> void:
	vaihe = "seuraa"
	_t = 0.0
	sano(["Hei! Seis siinä! Mitä sää täällä hiihtelet?", "Kuka siellä? Tuu tänne, niin jutellaan!", "Jaa, siellähän on joku. Oottakaapa!"].pick_random())
	Sfx.play("whoosh", -14.0)


func _physics_process(delta: float) -> void:
	_t += delta
	_kupla_t -= delta
	if _kupla_t <= 0.0:
		_kupla.text = ""
	var dp := _vaaka(global_position, pelaaja.global_position) if is_instance_valid(pelaaja) else Vector3(999, 0, 0)
	var dn := _vaaka(global_position, pannu)
	match vaihe:
		"haku":
			_kulje(dn, HAKU_V, delta)
			if dn.length() < PERILLA_R:
				vaihe = "lahtee"
				_soita("Idle_Talking")
				sano("No niin. Täällähän se on. Tonkka ja kaikki.", 6.0)
				loysi.emit()
			elif dp.length() < 3.0 and _t > 1.0:
				houkuta()  # käveli suoraan syliin
		"seuraa":
			if dp.length() < KIINNI_R:
				vaihe = "juttelee"
				_t = 0.0
				_soita("Idle_Talking")
				kiinni.emit()
				return
			if dp.length() > NAKO:
				vaihe = "etsii"
				_t = 0.0
				_soita("Idle")
				sano("Mihin se hävis?" if dn.length() < EKSYNYT_R else "Perkele. Mökkejä ja mäntyjä, joka suunta samanlaista.")
				return
			_kulje(dp, SEURAA_V, delta)
			if _t > 5.0 and _kupla_t < -3.0:
				sano(["Ootappa nyt!", "Mulla on lenkkarit autossa!", "Mää vaan kysysin yhtä asiaa!", "Tiiän, että sää kuulet!"].pick_random(), 2.5)
		"etsii":
			if dp.length() < NAKO * 0.6:
				vaihe = "seuraa"
				_t = 0.0
			elif _t > 4.0:
				if dn.length() >= EKSYNYT_R:
					vaihe = "lahtee"
					sano("Ei täällä mitään oo. Lähen kahville.", 5.0)
					luovutti.emit()
				else:
					vaihe = "haku"
					_t = 0.0
					sano("No, haju tuli tuolta.")
		"juttelee":
			if _t > 6.0:
				vaihe = "haku"
				_t = 0.0
		"lahtee":
			if _t > 6.0 and _anim != "Walk":
				_soita("Walk")
			if _anim == "Walk":
				_kulje(-dn, HAKU_V, delta)


func _kulje(suunta: Vector3, v: float, delta: float) -> void:
	_soita("Walk" if v < 2.5 else "Jog_Fwd")
	var d := suunta.normalized()
	# Puu tai kivi edessä: kierretään samalta puolelta, kunnes matka taas jatkuu.
	if _jumi_t > 0.0:
		_jumi_t -= delta
		d = d.rotated(Vector3.UP, 1.15 * _sivu)
	var ennen := global_position
	velocity = d * v
	move_and_slide()
	if _jumi_t <= 0.0 and _vaaka(ennen, global_position).length() < v * delta * 0.35:
		_jumi_t = 0.7
		_sivu = -_sivu
	rotation.y = lerp_angle(rotation.y, B.yaw_to(d), 1.0 - exp(-8.0 * delta))
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 3.0, global_position + Vector3.DOWN * 8.0)
	if pelaaja is CollisionObject3D:
		q.exclude = [(pelaaja as CollisionObject3D).get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = hit.position.y


## Karttojen kehys siirtyi kesken etsinnän (main.gd _on_kehys_siirtyi): muistettu pannun paikka mukana.
func kehys_siirto(siirto: Vector3) -> void:
	pannu += siirto
