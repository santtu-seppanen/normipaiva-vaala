extends Node3D
## Santun keikkakamat ja PA-peli (scripts/keikkakamat.gd, scripts/pa_game.gd) ilman koko pihaa.
## aja.sh tscn tools/testit/pa_peli.tscn -- --osa=malli
##   malli: laitteet, liittimet ja pistokkeet läheltä studiovalossa.

const B := preload("res://scripts/build.gd")
const Kamat := preload("res://scripts/keikkakamat.gd")

var out := "user://pa_peli"
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("KG OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(nimi: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, out.path_join("pa_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var osa := "malli"
	for a in args:
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	match osa:
		"malli":
			await _malli()
	print("KG valmis, vikoja %d, kuvat %s" % [vikoja, out])
	get_tree().quit()


func _valot() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.3, 0.27)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.87, 0.82)
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	for q: Array in [[Vector3(1.2, 2.2, 1.6), 1.6, Color(1.0, 0.92, 0.8)], [Vector3(-1.6, 1.8, 0.6), 0.8, Color(0.8, 0.88, 1.0)], [Vector3(0.4, 1.8, -1.8), 0.8, Color(1, 1, 1)]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_energy = q[1]
		l.light_color = q[2]
		l.omni_range = 6.0
		l.shadow_enabled = q[1] > 1.0
		add_child(l)


func _malli() -> void:
	var t0 := Time.get_ticks_usec()
	for i in 2:
		for f: Callable in [Kamat.mikseri, Kamat.paate, Kamat.kaiutin, Kamat.mikki, Kamat.walkman, Kamat.jatkojohto, Kamat.lappu]:
			var a := Time.get_ticks_usec()
			var n: Node3D = f.call()
			var b := Time.get_ticks_usec()
			var kpl := n.find_children("*", "MeshInstance3D", true, false).size()
			Kamat.tiivista(n)
			print("KG %s: rakennus %d ms, kaikki %d ms, %d -> %d verkkoa, %d tekstiä" % [n.name, (b - a) / 1000, (Time.get_ticks_usec() - a) / 1000, kpl, n.find_children("*", "MeshInstance3D", true, false).size(),
				n.find_children("*", "Label3D", true, false).size()])
			n.free()
	print("KG yhteensä %d ms" % [(Time.get_ticks_usec() - t0) / 1000])
	_valot()
	var cam := Camera3D.new()
	cam.near = 0.01
	add_child(cam)
	cam.current = true
	var kuva := func(nimi: String, a: Vector3, kohde: Vector3, fov := 40.0) -> void:
		cam.fov = fov
		cam.position = a
		cam.look_at(kohde)
		await _frames(4)
		await _snap(nimi)
	var esilla: Array[Node3D] = []
	var esiin := func(n: Node3D, p := Vector3.ZERO) -> Node3D:
		add_child(n)
		n.position = p
		esilla.append(n)
		return n
	var pois := func() -> void:
		for n in esilla:
			n.queue_free()
		esilla.clear()
	B.mesh(self, B.boxm(Vector3(6, 0.02, 6)), Vector3(0, -0.011, 0), Color(0.5, 0.36, 0.22))
	# Mikseri virrassa ja johdot kiinni.
	var mx: Node3D = esiin.call(Kamat.tiivista(Kamat.mikseri()))
	for m: ShaderMaterial in mx.get_meta("mittarit"):
		m.set_shader_parameter("virta", 1.0)
		m.set_shader_parameter("taso", 0.72)
	Kamat.aseta_kytkin(mx.get_meta("kytkin"), 1.0, true)
	for q: Array in [[0, 0.7], [1, 0.62], [6, 0.8]]:
		Kamat.aseta_liuku(mx.get_meta("liuut")[q[0]], q[1])
	await kuva.call("mikseri", Vector3(0.12, 0.62, 0.62), Vector3(0, 0.06, 0.0))
	var portit: Dictionary = mx.get_meta("portit")
	for q: Array in [["ch1", "xlr"], ["li2", "jakki"], ["main_l", "xlr_n"], ["main_r", "xlr_n"], ["virta", "virta"]]:
		var pi := Kamat.pistoke(q[1])
		pi.transform = portit[q[0]]
		mx.add_child(pi)
	await kuva.call("mikseri_liittimet", Vector3(0.16, 0.36, 0.2), Vector3(0.06, 0.11, -0.15))
	await kuva.call("mikseri_liuut", Vector3(-0.02, 0.36, 0.42), Vector3(0.02, 0.06, 0.1))
	await kuva.call("mikseri_takaa", Vector3(-0.5, 0.45, -0.7), Vector3(0, 0.07, 0.0))
	pois.call()
	var pt: Node3D = esiin.call(Kamat.tiivista(Kamat.paate()))
	Kamat.aseta_kytkin(pt.get_meta("kytkin"), 1.0, true)
	for l: String in ["virta", "sig"]:
		(pt.get_meta("ledit")[l] as StandardMaterial3D).emission_energy_multiplier = 2.0
	await kuva.call("paate_takaa", Vector3(0.25, 0.62, 1.05), Vector3(0, 0.22, 0.1))
	portit = pt.get_meta("portit")
	for q: Array in [["in_a", "xlr"], ["out_a", "speakon"], ["virta", "virta"]]:
		var pi := Kamat.pistoke(q[1])
		pi.transform = portit[q[0]]
		pt.add_child(pi)
	await kuva.call("paate_liittimet", Vector3(0.12, 0.44, 0.72), Vector3(0.0, 0.315, 0.17))
	await kuva.call("paate_edesta", Vector3(-0.3, 0.6, -1.05), Vector3(0, 0.22, -0.1))
	pois.call()
	var ka: Node3D = esiin.call(Kamat.tiivista(Kamat.kaiutin()))
	await kuva.call("kaiutin_edesta", Vector3(0.9, 1.7, 2.2), Vector3(0, 1.05, 0), 50.0)
	await kuva.call("kaiutin_elementit", Vector3(0.35, 1.55, 1.25), Vector3(0, 1.52, 0.2), 42.0)
	var ko := Kamat.pistoke("speakon")
	ko.transform = ka.get_meta("portit")["in"]
	ka.get_meta("kotelo").add_child(ko)
	await kuva.call("kaiutin_takaa", Vector3(0.35, 1.6, -0.95), Vector3(0, 1.48, -0.2), 42.0)
	pois.call()
	esiin.call(Kamat.tiivista(Kamat.mikki()))
	await kuva.call("mikki", Vector3(0.7, 1.5, 0.9), Vector3(0, 0.95, 0), 60.0)
	await kuva.call("mikki_lahelta", Vector3(0.2, 1.47, 0.26), Vector3(0, 1.38, 0.02), 40.0)
	pois.call()
	esiin.call(Kamat.tiivista(Kamat.walkman()))
	esiin.call(Kamat.kuulokkeet(), Vector3(0.18, 0, -0.02))
	esiin.call(Kamat.tiivista(Kamat.jatkojohto()), Vector3(0, 0, -0.2))
	await kuva.call("walkman", Vector3(0.03, 0.26, 0.24), Vector3(0.02, 0.02, 0.0), 40.0)
	await kuva.call("jatkojohto", Vector3(0.1, 0.3, 0.08), Vector3(0, 0.02, -0.2), 40.0)
	pois.call()
	esiin.call(Kamat.lappu())
	await kuva.call("lappu", Vector3(0.0, 0.34, 0.1), Vector3(0, 0, 0.0), 40.0)
	pois.call()
	var lajit := ["xlr", "xlr_n", "jakki", "mini", "speakon", "virta", "schuko"]
	for i in lajit.size():
		var pi: Node3D = esiin.call(Kamat.pistoke(lajit[i]), Vector3(-0.15 + i * 0.05, 0.03, 0))
		pi.rotation = Vector3(deg_to_rad(-68.0), 0.4, 0)
	await kuva.call("pistokkeet", Vector3(0.0, 0.17, 0.33), Vector3(0, 0.045, 0), 40.0)
	pois.call()
