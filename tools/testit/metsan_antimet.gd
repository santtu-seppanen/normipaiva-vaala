extends Node3D
## Metsän ja suon antimet (scripts/metsan_antimet.gd) ilman koko peliä: poimintapaikat, lähikuvan tatit, marjapoimuri
## kahdesta suunnasta ja kädessä. aja.sh tscn tools/testit/metsan_antimet.tscn

const B := preload("res://scripts/build.gd")
const Looks := preload("res://scripts/looks.gd")
const Ote := preload("res://scripts/ote.gd")
const MetsanAntimet := preload("res://scripts/metsan_antimet.gd")

var out := "user://metsan_antimet"
var cam: Camera3D


func _kuva(nimi: String, silma: Vector3, kohde: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(silma, kohde)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("ma_%s.png" % nimi))


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and not args[0].begins_with("--"):
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.84)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.make_current()
	var paikat := ["puolukka", "mustikka", "kantarelli", "herkkutatti", "sappi", "hilla"]
	for i in paikat.size():
		var x := i * 9.0 + (30.0 if paikat[i] == "hilla" else 0.0)
		B.mesh(self, B.boxm(Vector3(40 if paikat[i] == "hilla" else 9, 0.2, 40 if paikat[i] == "hilla" else 9)), Vector3(x, -0.1, 0), Color(0.4, 0.38, 0.22) if paikat[i] == "hilla" else Color(0.3, 0.33, 0.18))
		var root := Node3D.new()
		root.position.x = x
		add_child(root)
		var rng := RandomNumberGenerator.new()
		rng.seed = 40 + (3 if paikat[i] == "sappi" else i)
		var t0 := Time.get_ticks_usec()
		MetsanAntimet.paikka(root, "herkkutatti" if paikat[i] == "sappi" else paikat[i], rng, func(_x: float, _z: float) -> float: return 0.0)
		var kolmiot := 0
		for n in root.find_children("*", "GeometryInstance3D", true, false):
			if n is MeshInstance3D:
				kolmiot += n.mesh.surface_get_array_len(0) / 3
			else:
				kolmiot += n.multimesh.mesh.surface_get_array_len(0) / 3 * n.multimesh.instance_count
		print("MA %s: %d kolmiota, %.0f ms" % [paikat[i], kolmiot, (Time.get_ticks_usec() - t0) / 1000.0])
		if root.get_node("sato").visible:  # marjat: kuva poimitusta paikasta
			root.get_node("sato").visible = false
		await _kuva(paikat[i] + "_piilossa", Vector3(x, 1.7, 2.6), Vector3(x, 0, 0))
		for mi in root.get_children():
			mi.visible = not (mi.name in ["sato", "sappi"]) or mi.name == ("sappi" if paikat[i] == "sappi" else "sato")
		await _kuva(paikat[i], Vector3(x, 1.7, 2.6), Vector3(x, 0, 0))
		if paikat[i] == "hilla":
			await _kuva("suo", Vector3(x + 3.0, 1.9, 9.0), Vector3(x, 0.4, 0))
		await _kuva(paikat[i] + "_lahi", Vector3(x + 0.3, 0.55, 1.1), Vector3(x, 0.08, 0.1), 45.0)
	for sappi: bool in [false, true]:
		var l := MetsanAntimet.lahikuva(sappi, 7)
		l.position = Vector3(0, 0, 20)
		add_child(l)
		await _kuva("lahikuva_" + ("sappi" if sappi else "herkku"), l.position + Vector3(0.02, 0.3, 0.52), l.position + Vector3(0.02, 0.05, 0.0), 40.0)
		l.free()
	var p := MetsanAntimet.poimuri()
	p.position = Vector3(20, 1, 20)
	p.rotation = Vector3(-PI / 2.0, 0, -PI / 2.0)
	add_child(p)
	await _kuva("poimuri1", p.position + Vector3(0.35, 0.25, -0.35), p.position, 40.0)
	await _kuva("poimuri2", p.position + Vector3(-0.4, 0.05, 0.3), p.position, 40.0)
	B.mesh(self, B.boxm(Vector3(6, 0.2, 6)), Vector3(-40, -0.1, 0), Color(0.3, 0.33, 0.18))
	var ch := Looks.make(self, Looks.player())
	ch.position = Vector3(-40, 0, 0)
	Ote.hold(ch, "_r", MetsanAntimet.poimuri(), MetsanAntimet.POIMURI_KAHVA_R, Vector3.ZERO)
	for anim: String in ["Idle", "Crouch_Idle"]:
		ch.play(anim, 0.0)
		for i in 12:
			await get_tree().process_frame
		await _kuva("kadessa_%s_sivu" % anim, ch.position + Vector3(2.4, 1.0, -0.6), ch.position + Vector3(0, 0.7, -0.1))
		await _kuva("kadessa_%s_edesta" % anim, ch.position + Vector3(0.7, 1.0, -2.2), ch.position + Vector3(0, 0.7, 0))
	# Hyttysparvi pelikameran etäisyydeltä (on_foot.gd: 4,2 m takana, 2,6 m ylhäällä).
	var parvi := MetsanAntimet.hyttyset()
	ch.add_child(parvi)
	parvi.position = Vector3(0, 1.15, 0)
	for i in 30:
		await get_tree().process_frame
	await _kuva("hyttyset", ch.position + Vector3(0, 2.6, 4.2), ch.position + Vector3(0, 0.9, 0), 65.0)
	print("MA valmis, kuvat: ", out)
	get_tree().quit()
