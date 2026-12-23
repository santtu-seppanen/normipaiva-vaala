extends Node3D
## Parran (mpfb_parta.gd) ja flanellin (mpfb_cloth.gdshader) lähikuvat: Esa, Kalle, Hevari-Tero ja Kaisuan isäntä edestä,
## viistosta ja sivulta, suu kiinni ja puhuessa. Ajo: tools/testit/aja.sh tscn tools/testit/parta_kuvat.tscn

const Looks := preload("res://scripts/looks.gd")
const Korpikeittaja := preload("res://scripts/korpikeittaja.gd")
const Paikka := preload("res://scripts/maatila_paikka.gd")

var out := "user://parta_kuvat"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.74, 0.82)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, PI + 0.6, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26.0
	add_child(cam)
	cam.current = true
	var x := 0.0
	for e: Array in [["esa", Looks.ESA], ["kalle", Korpikeittaja.KALLE], ["tero", Looks.HEVARI_TERO], ["isanta", Paikka.kaisua().isanta_look], ["joni", Looks.JONI]]:
		var ch := Looks.make(self, e[1])
		ch.position.x = x
		x += 3.0
		for k in 5:
			await get_tree().process_frame
		var paa: Vector3 = ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.06, 0)
		print("PARTA %s: tyyppi %s, parta %s" % [e[0], ch._mpfb_kind, ch.skeleton.has_node("Parta")])
		if bool((e[1] as Dictionary).get("beard", false)) and ch._mpfb_kind != "" and not ch.skeleton.has_node("Parta"):
			print("TESTI VIKA %s ilman partaa" % e[0])
		for v: Array in [["etu", Vector3(0, 0.02, -1.0)], ["viisto", Vector3(0.7, 0.0, -0.75)], ["sivu", Vector3(1.0, 0.0, 0.0)]]:
			cam.look_at_from_position(paa + v[1], paa + Vector3(0, -0.04, 0), Vector3.UP)
			await _kuva("p_%s_%s" % [e[0], v[0]])
		# Puhe ja nauru: parran on seurattava suuta (ihon muotoavaimet, ilmeet.gd _parran_verkko).
		if ch.ilmeet != null and ch.skeleton.has_node("Parta"):
			var pm: Mesh = ch.skeleton.get_node("Parta").mesh
			print("PARTA %s: muotoavaimia %d" % [e[0], pm.get_blend_shape_count()])
			if pm.get_blend_shape_count() < 3:
				print("TESTI VIKA %s: parta ei seuraa suuta" % e[0])
			cam.look_at_from_position(paa + Vector3(0.35, 0.0, -0.75), paa + Vector3(0, -0.05, 0), Vector3.UP)
			ch.ilmeet.rapsytys = false
			for il: String in ["puhe", "nauru"]:
				ch.ilmeet.aseta({"suu_auki": 1.0} if il == "puhe" else "nauru", 1.0, true)
				await _kuva("p_%s_%s" % [e[0], il])
			ch.ilmeet.aseta({}, 0.0, true)
		cam.look_at_from_position(ch.position + Vector3(0.9, 1.35, -2.6), ch.position + Vector3(0, 1.2, 0), Vector3.UP)
		await _kuva("p_%s_paita" % e[0])
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
