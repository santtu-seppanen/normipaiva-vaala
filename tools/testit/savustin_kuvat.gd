extends Node3D
## Kesäkeittiön savustin ja sienipannu (scripts/savustin.gd): malli edestä, sivulta, takaa ja läheltä, pannu tyhjänä ja paiston
## vaiheet kokin käsi varressa. aja.sh tscn tools/testit/savustin_kuvat.tscn

const B := preload("res://scripts/build.gd")
const Savustin := preload("res://scripts/savustin.gd")
const Looks := preload("res://scripts/looks.gd")

var _out := "user://savustin_kuvat"
var _cam: Camera3D
var _s: Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 205, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(20, 0.1, 20)), Vector3(0, -0.05, 0), Color(0.36, 0.4, 0.24))
	_s = Savustin.new()
	add_child(_s)
	var t0 := Time.get_ticks_usec()
	_s.rakenna()
	print("SAVUSTIN rakennettu %.1f ms, kolmioita %d" % [(Time.get_ticks_usec() - t0) / 1000.0, _kolmioita(_s)])
	_cam = Camera3D.new()
	_cam.fov = 45.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.current = true
	_s.lampo(18.0)
	await _kuva("edesta", Vector3(0.1, 1.5, -3.0), Vector3(0.05, 0.95, 0))
	await _kuva("koko", Vector3(-2.2, 1.7, -3.8), Vector3(0.05, 1.35, 0))
	await _kuva("takaa", Vector3(0.9, 1.6, 2.6), Vector3(0.05, 0.9, 0))
	await _kuva("pesapaa", Vector3(-2.4, 1.3, -1.0), Vector3(-0.1, 0.8, 0))
	for i in 60:
		_s.lampo(105.0)
	await _kuva("kuuma", Vector3(-1.1, 1.35, -1.7), Vector3(-0.15, 0.8, 0))
	await _kuva("hiillos", Vector3(-0.52, 1.0, -0.95), Vector3(-0.45, 0.55, 0))
	await _kuva("mittari", Vector3(0.24, 1.55, -0.75), Vector3(0.24, 1.18, -0.15))
	var pp: Vector3 = _s.pannun_paikka()
	await _kuva("pannu_tyhja", pp + Vector3(0.1, 0.42, -0.42), pp)
	# Kokki pannun edessä: paiston vaiheet kahdesta suunnasta.
	var ch: Node3D = Looks.make(self, {"shirt": Color(0.12, 0.3, 0.7), "pants": Color(0.1, 0.1, 0.25), "hair": "Hair_Buzzed", "height": 1.8})
	ch.position = Savustin.KOKKI
	ch.rotation.y = PI
	ch.play("Idle", 0.0)
	RenderingServer.render_loop_enabled = false  # vain kuvat piirretään, välissä paisto etenee ilman piirtoa
	await get_tree().create_timer(0.3).timeout
	for v: Array in [["kantarelli", 3, 0], ["tatti", 0, 3], ["seka", 2, 2]]:
		_s.paista(v[1], v[2], ch)
		var alku: float = _s._t
		for h: float in [0.5, 1.75, 4.2]:
			while _s.paistaa and _s._t < h:
				await get_tree().process_frame
			var pros := _s.process_mode
			_s.process_mode = Node.PROCESS_MODE_DISABLED
			await _kuva("%s_%.0f" % [v[0], h * 10.0], pp + Vector3(0.12, 0.4, -0.34), pp + Vector3(-0.02, 0, -0.03))
			if v[0] == "seka":
				await _kuva("kokki_%.0f" % (h * 10.0), pp + Vector3(-1.25, 0.75, -0.75), pp + Vector3(0.0, 0.05, -0.25))
				var ote: Vector3 = _s.varsi().p
				for k: Array in [["oikealta", Vector3(-0.3, 0.02, 0.02)], ["vasemmalta", Vector3(0.3, 0.05, 0.0)], ["ylhaalta", Vector3(0.0, 0.33, -0.05)],
						["alta", Vector3(-0.1, -0.28, -0.12)], ["pannulta", Vector3(0.03, 0.12, 0.3)], ["kokilta", Vector3(-0.1, 0.1, -0.3)]]:
					if h > 1.0 and h < 2.0:
						await _kuva("ote_" + k[0], ote + k[1], ote)
			_s.process_mode = pros
		while _s.paistaa:
			await get_tree().process_frame
		print("SAVUSTIN %s: paisto %.1f s, paloja %d, käsi irti %s" % [v[0], _s._t - alku, _s._palat.size(), not ch.has_grip("_r")])
	_s._hoyry.restart()
	_s._hoyry.emitting = false
	_s.annokset(1, 0)
	await _kuva("jaljella_1", pp + Vector3(0.12, 0.4, -0.34), pp)
	_s.annokset(0, 0)
	if not _s._palat.is_empty() or _s._voi.visible:
		print("TESTI VIKA savustin: pannu ei tyhjene")
	print("TESTI valmis")
	get_tree().quit()


func _kolmioita(n: Node) -> int:
	var out := 0
	if n is MeshInstance3D and n.mesh != null:
		for i in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(i)
			out += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3
	for c in n.get_children():
		out += _kolmioita(c)
	return out


func _kuva(nimi: String, from: Vector3, at: Vector3) -> void:
	_cam.look_at_from_position(from, at)
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, _out.path_join("savustin_%s.png" % nimi))
