extends Node3D
## Telkkari hotellin ikkunasta (V-755): pelaaja ja bändin jäsen nostavat telkkarin kaksin, heiluttavat sitä kahdesti ja
## heittävät sen kumossa olevan sängyn yli rikki menneestä ikkunasta pihalle. Oma kamera viistosti takaa; kädet
## pysyvät telkkarin kyljissä IK:lla irrotukseen asti. Ennen telkkari lensi yksin talon toisella puolella kuvan ulkopuolella.
## Käyttö (siitari_interior.gd throw_tv): var h := Heitto.new(); add_child(h); await h.heita(tv, pelaaja, kaveri, ikkuna).

const B := preload("res://scripts/build.gd")
const Pose := preload("res://scripts/pose.gd")
const K := preload("res://scripts/kalusteet.gd")
const Contact := preload("res://scripts/contact.gd")

const LEVEYS := 0.7  # telkkarin leveys (siitari_interior.gd _telkkari)
const KORKEUS := 0.55
const SIVU := 0.62  # heittäjän etäisyys telkkarin keskeltä
const KULMA := 1.05  # heittäjät kääntyneinä telkkariin päin ikkunan suunnasta (rad)
const SYLI := 1.24  # telkkarin keskikohta kannettaessa (m)
const VAUHTI := 0.72  # heilahduksen kesto (s)
const HUUDOT := ["Yks...", "Kaks...", "KOLME!"]
const KOHDAT := {"nosto": 0.75, "heilahdus": 2.1, "irti": 2.62, "ikkuna": 3.0}  # testin pysäytyskohdat (s)

var test_pysayta := {}  # testi: kohta -> true pysäyttää kellon siihen
var test_odottaa := ""

var _tv: Node3D
var _heittajat: Array[Node3D] = []
var _cam: Camera3D
var _paikat: Array[Transform3D] = []  # heittäjien lähtöpaikat (maailma)
var _jalat: Array = []  # jalkaterien paikat ja asennot (maailma): pysyvät lattiassa, kun vartalo keinuu


## tv nostetaan paikaltaan, pelaaja ja kaveri ovat hahmoja (Character) tämän solmun vanhemman alla missä tahansa.
## ikkuna = aukon keskikohta huoneen avaruudessa (vanhempi); heitto suuntaan -Z. huuto(teksti) näyttää laskun.
func heita(tv: Node3D, pelaaja: Node3D, kaveri: Node3D, ikkuna: Vector3, huuto: Callable) -> void:
	_tv = tv
	_heittajat = [pelaaja, kaveri]
	_paikat.clear()
	_jalat.clear()
	var ennen_kamera := get_viewport().get_camera_3d()
	var alut := _heittajat.map(func(h: Node3D) -> Transform3D: return h.global_transform)
	var keski := Vector3(ikkuna.x + 0.15, 0.0, ikkuna.z + 2.45)  # telkkari heittäjien välissä, sängyn tällä puolella
	for i in 2:
		var h := _heittajat[i]
		var s := -1.0 if i == 0 else 1.0
		h.global_transform = global_transform * Transform3D(Basis(Vector3.UP, s * KULMA), keski + Vector3(s * SIVU, 0, 0.16))
		h.play("Idle", 0.0)
		_paikat.append(h.global_transform)
	await get_tree().process_frame
	for h in _heittajat:  # hieman leveämpi haara-asento
		var j := {}
		for lr: String in ["_l", "_r"]:
			var sivu := Vector3(0.09 if lr == "_r" else -0.09, 0, 0)
			j[lr] = Transform3D(h.global_basis.orthonormalized() * Contact.foot_basis(h, lr, false), h.to_global(h.bone_position("foot" + lr) + sivu))
		_jalat.append(j)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.position = keski + Vector3(0.35, 1.9, 2.95)  # heittäjien välistä: telkkari, kädet ja ikkuna kuvassa
	_cam.look_at(to_global(Vector3(ikkuna.x + 0.12, 1.2, ikkuna.z + 1.2)))
	_cam.current = true
	var lahto := Vector3(keski.x, 0.7, keski.z)
	var t := 0.0
	var luku := 0
	var irti := false
	var rikki := false
	var irti_p := Vector3.ZERO
	var loppu := ikkuna + Vector3(0.05, -2.6, -4.2)
	while t < 4.3:
		var dt := get_process_delta_time()
		var seis := false
		for k: String in KOHDAT:
			if test_pysayta.get(k, false) and t >= float(KOHDAT[k]):
				test_odottaa = k
				seis = true
				break
		if not seis:
			test_odottaa = ""
			t += dt
		# 0-0,9 s nosto syliin, sitten kaksi heilahdusta taakse ja eteen, irrotus toisen edessä.
		var nosto := smoothstep(0.0, 0.9, t)
		var vaihe := clampf((t - 0.9) / VAUHTI, 0.0, 2.4)
		if not irti:
			var heilu := -sin(vaihe * TAU) * (0.55 + 0.45 * clampf(vaihe, 0.0, 1.0)) * float(vaihe > 0.0)  # + = ikkunaan päin
			_tv.global_position = to_global(lahto.lerp(Vector3(keski.x, SYLI, keski.z), nosto)
				+ Vector3(0, 0.06 * heilu * heilu + 0.1 * maxf(heilu, 0.0), -0.36 * heilu))
			_tv.global_rotation = global_rotation + Vector3(-0.3 * heilu, 0, 0)
			_kasille(nosto, heilu)
			var n := 0 if t < 0.95 else 1 if vaihe < 0.75 else 2 if vaihe < 1.6 else 3
			if n > luku:
				luku = n
				huuto.call(HUUDOT[n - 1])
				Sfx.play("whoosh", -12.0 + n * 3.0, 0.7)
			if vaihe >= 2.4 - 0.001 or t >= 0.9 + VAUHTI * 1.78:
				irti = true
				irti_p = to_local(_tv.global_position)
				Sfx.play("grunt", -6.0)
				for k in 2:
					var h := _heittajat[k]
					h.global_transform = _paikat[k]
					h.clear_ik()
					h.clear_overrides()
					h.play("Jump" if h == kaveri else "Idle", 0.15)
		else:
			var u := (t - (0.9 + VAUHTI * 1.78)) / 0.42  # 1 = ikkunan kohdalla
			var p := irti_p.lerp(ikkuna, minf(u, 1.0)) + Vector3(0, sin(minf(u, 1.0) * PI) * 0.35, 0)
			if u > 1.0:
				var w := u - 1.0
				p = ikkuna + (loppu - ikkuna) * Vector3(w, w * w, w) * 0.9
			_tv.global_position = to_global(p)
			_tv.global_rotation = global_rotation + Vector3(-0.6 - u * 2.2, u * 0.5, u * 0.3)
			if u >= 1.0 and not rikki:
				rikki = true
				Sfx.play("glass", -1.0, 0.85)
				_sirut(ikkuna)
			if t > 3.75 and _tv.visible:
				_tv.visible = false
				Sfx.play("rattle_hard", -4.0, 0.7)
				Sfx.play("glass", -8.0, 0.6)
		await get_tree().process_frame
		if not is_instance_valid(_tv):
			return
	_tv.visible = false
	for i in 2:
		_heittajat[i].global_transform = alut[i]
		_heittajat[i].play("Idle", 0.2)
	if is_instance_valid(ennen_kamera) and ennen_kamera.is_inside_tree():
		ennen_kamera.current = true
	queue_free()


## Kädet telkkarin pohjan reunan alla kämmen ylöspäin, sormet keskelle päin. Vartalo keinuu heilahduksen mukana ja on
## nostossa kyykyssä; jalkaterät pysyvät paikoillaan IK:lla.
func _kasille(nosto: float, heilu: float) -> void:
	for i in 2:
		var h := _heittajat[i]
		var s := -1.0 if i == 0 else 1.0
		h.global_transform = _paikat[i].translated(global_basis * Vector3(0, -0.3 * (1.0 - nosto) - 0.03 * absf(heilu), -0.2 * heilu))
		h.set_override("spine_01", Vector3.RIGHT, -0.5 * (1.0 - nosto) - 0.1)
		h.set_override("spine_02", Vector3.RIGHT, -0.3 * (1.0 - nosto) - 0.04)
		var inv := h.global_transform.affine_inverse()
		for lr: String in ["_l", "_r"]:
			var j: Transform3D = _jalat[i][lr]
			var nilkka := inv * j.origin
			var lonkka: Vector3 = h.bone_position("thigh" + lr)
			h.set_ik("leg" + lr, "thigh" + lr, "calf" + lr, "foot" + lr, nilkka, (nilkka + lonkka) * 0.5 + Vector3(0, 0, -0.5))
			h.set_ik_orient("leg" + lr, inv.basis.orthonormalized() * j.basis, 1.0)
			var edessa := (lr == "_l") == (i == 1)  # telkkariin päin kääntyneenä: kumpi käsi on ikkunan puolella
			var ranne: Vector3 = _tv.global_transform * Vector3(s * (LEVEYS * 0.5 + 0.03), -KORKEUS * 0.5 - 0.035, -0.05 if edessa else 0.19)
			var sormet: Vector3 = _tv.global_basis * Vector3(-s, 0, 0)
			var ylos: Vector3 = _tv.global_basis * Vector3(0, 1, 0)
			var olka: Vector3 = h.bone_position("upperarm" + lr)
			h.set_ik("arm" + lr, "upperarm" + lr, "lowerarm" + lr, "hand" + lr, inv * ranne,
				olka + Vector3(0.12 if lr == "_r" else -0.12, -0.45, 0.2))
			h.set_ik_orient("arm" + lr, Pose.palm_on(inv.basis * sormet, inv.basis * ylos, lr == "_l"), 1.0)
			h.set_open_hand(lr, 0.75)


## Ikkunan loput sirut lentävät pihalle päin.
func _sirut(ikkuna: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 46
	p.lifetime = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.9, 0.55, 0.04)
	p.direction = Vector3(0, 0.25, -1)
	p.spread = 48.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.6
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.gravity = Vector3(0, -7.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.particle_flag_rotate_y = true
	var m := PrismMesh.new()
	m.size = Vector3(0.07, 0.1, 0.004)
	m.material = K.lasi(Color(0.8, 0.92, 0.96), 0.7)
	p.mesh = m
	add_child(p)
	p.position = ikkuna
	p.emitting = true
