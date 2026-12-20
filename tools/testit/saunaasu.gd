extends Node3D
## Saunan asu (cutscene.sauna_look): pelaaja ja Santtu (MPFB-miehet), Helena ja Quaterniuksen mies saunassa: alasti ja
## paljain jaloin. Kuvat edestä, sivulta ja takaa (saunaasu_<suunta>.png) ja istuen (saunaasu_istuu.png).
## Tulostaa näkyvät verkot (ASU-rivit): ei housuja, paitaa eikä kenkiä. Vika: "TESTI VIKA".
## Ajo: tools/testit/aja.sh tscn tools/testit/saunaasu.tscn

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")
const Mokki := preload("res://scripts/mokki.gd")

var out := "user://saunaasu"
var vika := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var hahmot := [["pelaaja", Cutscene.sauna_look(Looks.player())], ["santtu", Cutscene.sauna_look(Mokki.SANTTU_LOOK)],
		["quaternius", Cutscene.sauna_look({"mpfb": false})], ["helena", Cutscene.sauna_look(Cutscene.HELENA)]]
	var chars := []
	for i in hahmot.size():
		var ch: Node3D = Looks.make(self, hahmot[i][1])
		ch.position = Vector3((i - 1) * 0.9, 0, 0) if i < 3 else Vector3(0.9 * 2, 0, 0)
		ch.play("Idle", 0.0)
		chars.append(ch)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	for k in 6:
		await get_tree().process_frame
	for i in hahmot.size():
		var ch: Node3D = chars[i]
		var naky := []
		for mi in ch.skeleton.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).is_visible_in_tree():
				naky.append(String(mi.name))
		print("ASU %s: näkyvät verkot %s, kenkä %s" % [hahmot[i][0], naky, ch.shoe_type])
		for nm: String in naky:
			if nm.begins_with("Pants_") or nm.begins_with("Shirt_") or nm.begins_with("shoes"):
				vika += 1
				print("TESTI VIKA %s: saunassa %s" % [hahmot[i][0], nm])
		# Pelaajan rannekello ja -koru jäävät saunassa pois (sauna_look "kello": false, V-234 f).
		var ranne := []
		for rn: String in ["Rannekello", "Rannekoru"]:
			if ch.skeleton.get_node_or_null(rn) != null:
				ranne.append(rn)
		print("ASU %s: ranneasusteet %s" % [hahmot[i][0], ranne])
		if not ranne.is_empty():
			vika += 1
			print("TESTI VIKA %s: saunassa %s" % [hahmot[i][0], ranne])
	for v in [["edesta", Vector3(0, 1.0, -4.2)], ["sivulta", Vector3(4.2, 1.0, 0)], ["takaa", Vector3(0, 1.0, 4.2)]]:
		cam.look_at_from_position(v[1], Vector3(0, 0.9, 0), Vector3.UP)
		await _kuva("saunaasu_" + v[0])
	# Lähikuvat karvoituksesta edestä (Santtu m_norm, pelaaja m_heavy): rinnasta sukuelinten alle, jotta häpykarvojen
	# paikka sukuelinten tyveen ja napaan nähden näkyy.
	cam.look_at_from_position(Vector3(0, 1.1, -1.25), Vector3(0, 1.05, 0), Vector3.UP)
	await _kuva("saunaasu_lahi")
	cam.look_at_from_position(Vector3(-0.9, 1.1, -1.25), Vector3(-0.9, 1.05, 0), Vector3.UP)
	await _kuva("saunaasu_lahi_pelaaja")
	cam.look_at_from_position(Vector3(1.8, 0.98, -1.15), Vector3(1.8, 0.93, 0), Vector3.UP)
	await _kuva("saunaasu_lahi_helena")
	cam.look_at_from_position(Vector3(1.8, 0.86, -0.75), Vector3(1.8, 0.8, 0), Vector3.UP)  # häpy ja häpykarvat
	await _kuva("saunaasu_lahi_helena_hapy")
	for ch: Node3D in chars:
		ch.play("Sitting_Idle", 0.0)
	for k in 4:
		await get_tree().process_frame
	cam.look_at_from_position(Vector3(0.6, 1.1, -2.6), Vector3(0, 0.55, 0), Vector3.UP)
	await _kuva("saunaasu_istuu")
	print("TESTI valmis" if vika == 0 else "TESTI VIKA saunan asussa %d vikaa" % vika)
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
