extends Node3D
## Korpi-Kalle: Neittävän korpikeittäjä mökin metsässä (paikka Mokki.still_position). Vanha maitotonkka pannuna
## kivien päällä tulella, kuparikierukka puroveden jäähdyttämään saaviin, tisle lasipulloihin, risuista ja
## pressusta tehty suoja ja savu, joka nousee kuusikosta. Myy pontikkaa (main.gd _kalle_logic); nimismiehen
## ratsian jälkeen Kalle piiloutuu loppupäiväksi (set_hiding). Paikallinen -Z = kohti mökkiä.

const Esineet := preload("res://scripts/retki_esineet.gd")
const B := preload("res://scripts/build.gd")
const Juomat := preload("res://scripts/juomat.gd")
const Looks := preload("res://scripts/looks.gd")
const Tupru := preload("res://scripts/tupru.gd")
const Pihatyokalut := preload("res://scripts/pihatyokalut.gd")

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
var _bubble: Label3D
var _bubble_t := 0.0


func _ready() -> void:
	_build_still()
	kalle = Looks.make(self, KALLE)
	kalle.position = Vector3(-0.9, 0, -0.9)
	kalle.rotation.y = PI * 0.85
	kalle.play("Crouch_Idle", 0.0)
	_bubble = B.bubble(self, Vector3(-0.9, 2.1, -1.0))  # katoksen alla


func say(text: String, seconds := 3.2) -> void:
	if hiding:
		return
	_bubble.text = "Korpi-Kalle: " + text
	_bubble_t = seconds
	kalle.play("Idle_Talking", 0.3)


func set_hiding(on: bool) -> void:
	hiding = on
	kalle.visible = not on
	if on:
		_bubble.text = ""


func _process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble.text = ""
			kalle.play("Crouch_Idle", 0.3)


func _build_still() -> void:
	var stone := Color(0.45, 0.44, 0.42)
	var steel := Color(0.72, 0.73, 0.75)
	var copper := Color(0.72, 0.4, 0.2)
	var body := StaticBody3D.new()
	add_child(body)
	for k in 8:  # tulisija kivistä
		var a := TAU * k / 8.0
		B.mesh(self, B.sphere(0.14, 8), Vector3(cos(a) * 0.45, 0.1, sin(a) * 0.45), stone.lightened(0.08 * sin(k * 2.3)))
	var glow := B.unshaded(Color(1.0, 0.45, 0.08))
	for k in 3:
		var f := MeshInstance3D.new()
		f.mesh = B.boxm(Vector3(0.3, 0.18, 0.06))
		f.material_override = glow
		f.position = Vector3(0, 0.2, 0)
		f.rotation.y = k * PI / 3.0
		add_child(f)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.2)
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.position = Vector3(0, 0.4, 0)
	add_child(light)
	# Maitotonkka pannuna: runko, olka, kaula ja kansi, kansi tiivistetty taikinalla.
	B.mesh(self, B.cyl(0.24, 0.26, 0.55, 16), Vector3(0, 0.62, 0), steel)
	B.mesh(self, B.cyl(0.12, 0.24, 0.16, 16), Vector3(0, 0.97, 0), steel)
	B.mesh(self, B.cyl(0.12, 0.12, 0.12, 14), Vector3(0, 1.11, 0), steel)
	B.mesh(self, B.cyl(0.14, 0.14, 0.03, 14), Vector3(0, 1.18, 0), Color(0.85, 0.8, 0.65))  # taikinatiiviste
	# Kuparikierukka jäähdytyssaaviin ja tisle pulloon.
	B.tube(self, Vector3(0, 1.2, 0), Vector3(0.7, 1.25, 0.1), 0.02, copper)
	B.tube(self, Vector3(0.7, 1.25, 0.1), Vector3(1.2, 0.85, 0.15), 0.02, copper)
	B.mesh(self, B.cyl(0.32, 0.28, 0.6, 14), Vector3(1.35, 0.3, 0.15), Color(0.48, 0.32, 0.18))  # puusaavi
	B.mesh(self, B.cyl(0.3, 0.3, 0.02, 14), Vector3(1.35, 0.58, 0.15), Color(0.35, 0.45, 0.5))  # vesi
	for k in 4:
		B.mesh(self, B.cyl(0.1, 0.1, 0.02, 10), Vector3(1.35, 0.35 + k * 0.06, 0.15), copper)  # kierukka
	B.tube(self, Vector3(1.6, 0.15, 0.2), Vector3(1.85, 0.14, 0.35), 0.012, copper)
	for k in 5:  # pontikkapullot: ei etikettiä, puutulppa
		var bt := Juomat.tee("viina:pontikka", {"seg": 20, "etaisyys": 45.0, "taso": [1.0, 0.95, 1.0, 0.9, 0.55][k]})
		bt.position = Vector3(1.75 + (k % 3) * 0.12, 0, 0.55 + (k / 3) * 0.12)
		add_child(bt)
	# Sokerisäkit, puupino ja risu-pressu-suoja.
	for k in 3:
		B.mesh(self, B.boxm(Vector3(0.45, 0.2, 0.3)), Vector3(-1.5, 0.1 + k * 0.2, 0.5), Color(0.93, 0.92, 0.86))
	for k in 6:
		B.mesh(self, B.cyl(0.07, 0.07, 0.7, 8), Vector3(-1.4, 0.07 + (k % 3) * 0.14, -0.2 + (k / 3) * 0.15),
			Color(0.55, 0.4, 0.25), Vector3(0, 0, 90))
	# Pressukatos seipäiden varassa: etureuna (-Z, tulijan puoli) 2,5 m ja takareuna 2,1 m, joten Kalle, Vili ja asioiva pelaaja mahtuvat alle seisomaan
	# (matala katos kulki puhujan kasvojen läpi, N21). Kangas painuu keskeltä, päällä kuusenhavuja.
	var pinta := func(u: float, v: float) -> Vector3:  # u, v 0..1: leveys ja syvyys
		return Vector3(lerpf(-2.45, 0.05, u), lerpf(2.5, 2.1, v) - 0.1 * sin(PI * u) * sin(PI * v), lerpf(-2.3, -0.3, v))
	for q: Array in [[0.03, 0.03], [0.97, 0.03], [0.03, 0.97], [0.97, 0.97]]:
		var y: Vector3 = pinta.call(q[0], q[1])
		B.tube(self, Vector3(y.x, -0.1, y.z), y + Vector3(0, 0.1, 0), 0.04, Color(0.35, 0.26, 0.17))
	var g := []
	for i in 9:
		var r := PackedVector3Array()
		for k in 9:
			r.append(pinta.call(k / 8.0, i / 8.0))
		g.append(r)
	Esineet.kangas(self, g, Color(0.3, 0.33, 0.22), func(i: int, k: int) -> float: return 0.86 if (i + k) % 3 == 0 else 1.0)
	var mm: Node3D = Esineet.Lavaste.Maisema.new()
	mm._rng.seed = 6
	var havut: Array[Transform3D] = []
	for k in 90:  # oksat lappeellaan kankaan päällä, eivät kauas reunan yli
		var p: Vector3 = pinta.call(0.08 + 0.84 * fposmod(k * 0.381, 1.0), 0.08 + 0.84 * fposmod(k * 0.237, 1.0))
		havut.append(Transform3D(Basis(Vector3.UP, k * 1.7) * Basis(Vector3.RIGHT, 1.3).scaled(Vector3(1.2, 0.4, 0.5)), p + Vector3(0, 0.03, 0)))
	Esineet.Lavaste._monta(self, mm._tupas_mesh(), havut, B.shader_mat("res://shaders/mini_ruoho.gdshader", {"tyvi": Color(0.06, 0.13, 0.05), "karki": Color(0.15, 0.27, 0.1), "tuuli": 0.0}))
	mm.free()
	var polkky := Pihatyokalut.polkky(0.47, 0.2, 0.22, 4)  # istumapölkky
	polkky.position = Vector3(-0.9, -0.05, -0.4)
	add_child(polkky)
	body.add_child(B.box_shape(Vector3(0.7, 1.2, 0.7), Vector3(0, 0.6, 0)))
	body.add_child(B.box_shape(Vector3(0.7, 0.6, 0.7), Vector3(1.35, 0.3, 0.15)))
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
