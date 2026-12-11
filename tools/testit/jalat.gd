extends Node3D
## Paljaat jalkaterät (Feet-lisäosa, luo_hahmot.py make_bare_parts): rivi saunahahmoja (Santtu, Helena ja eri MPFB-tyyppejä
## ja ihonsävyjä) lähikuvina edestä, sivulta, ylhäältä ja takaa (jalat_<suunta>.png), sauman kohta magentana
## (jalat_sauma.png) ja nilkka suurennettuna. Tulostaa JALAT-rivit (tyyppi, iho, osan pisteet).
## Ajo: tools/testit/aja.sh tscn tools/testit/jalat.tscn

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

var out := "user://jalat"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var santtu: Dictionary = load("res://scripts/mokki.gd").SANTTU_LOOK
	var looks: Array = [
		Cutscene.sauna_look(santtu),
		Cutscene.sauna_look(Cutscene.HELENA),
		Cutscene.sauna_look(santtu.merged({"mpfb_kind": "m_heavy", "skin": Color(0.72, 0.52, 0.4)}, true)),
		Cutscene.sauna_look(Cutscene.HELENA.merged({"mpfb_kind": "f_slim", "skin": Color(1.0, 0.86, 0.78)}, true)),
	]
	var chars: Array = []
	for i in looks.size():
		var ch: Node3D = Looks.make(self, looks[i])
		ch.position = Vector3((i - 1.5) * 0.45, 0, 0)
		chars.append(ch)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.62)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(4, 4)
	floor.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.62, 0.5, 0.36)
	floor.material_override = fm
	add_child(floor)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	for k in 8:
		await get_tree().process_frame
	for i in chars.size():
		var ch: Node3D = chars[i]
		var feet: MeshInstance3D = ch.skeleton.get_node_or_null("Feet")
		if feet == null:
			print("TESTI VIKA: Feet-osa puuttuu hahmolta %d" % i)
			continue
		print("JALAT %d %s iho %s pisteitä %d" % [i, looks[i].get("mpfb_kind", "?"), looks[i].get("skin", "oletus"),
			feet.mesh.surface_get_array_len(0)])
	# Hahmot katsovat -Z:aan.
	var mid := Vector3(0, 0.08, 0)
	var views := [["edesta", Vector3(0, 0.25, -1.6)], ["sivulta", Vector3(1.7, 0.2, -0.3)], ["ylhaalta", Vector3(0, 1.3, -0.6)],
		["takaa", Vector3(0, 0.3, 1.6)]]
	for v in views:
		cam.look_at_from_position(mid + v[1], mid, Vector3.UP)
		await _kuva("jalat_" + v[0])
	# Lähikuva: ensimmäinen ja toinen hahmo, oikea jalka viistosti edestä (nilkan sauma).
	for i in 2:
		var ch: Node3D = chars[i]
		var ank: Vector3 = ch.to_global(ch.bone_position("foot_r"))
		cam.look_at_from_position(ank + Vector3(-0.25, 0.05, -0.35), ank + Vector3(0, -0.03, -0.05), Vector3.UP)
		await _kuva("jalat_lahi_%d" % i)
	# Sauma: jalkaterät magentana.
	for ch in chars:
		var feet: MeshInstance3D = ch.skeleton.get_node_or_null("Feet")
		if feet != null:
			var mg := StandardMaterial3D.new()
			mg.albedo_color = Color(1, 0, 1)
			feet.material_override = mg
	cam.look_at_from_position(mid + Vector3(0, 0.3, -1.6), mid, Vector3.UP)
	await _kuva("jalat_sauma")
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
