extends Node3D
## Naisen häpy (luo_hahmot.py make_vulva, Genitals-osa): Helena saunassa lepoasennossa (seisoo, jalat suorana) ja
## istuen. Kuvat edestä, viistosti, alhaalta ja istuen (hapy_<suunta>.png) sekä samat osa magentana (hapy_<suunta>_osa.png),
## jotta osan rajat ja keskiviiva näkyvät, ja osa yksinään (hapy_osa_yksin.png). Tulostaa osan ja rungon keskiviivan x:n (HAPY-rivit).
## Ajo: tools/testit/aja.sh tscn tools/testit/hapy.tscn [tyyppi, oletus Helena f_bust]

const Looks := preload("res://scripts/looks.gd")
const Cutscene := preload("res://scripts/cutscene.gd")

var out := "user://hapy"


func _ready() -> void:
	var kind := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("f_"):
			kind = a
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var look: Dictionary = Cutscene.sauna_look(Cutscene.HELENA)
	if kind != "":
		look["mpfb_kind"] = kind
	var ch: Node3D = Looks.make(self, look)
	# Hahmo katsoo -Z:aan (character.gd: malli käännetty, +Z = selkä), kamera sen puolella.
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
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
	cam.fov = 30.0
	add_child(cam)
	cam.current = true
	for k in 6:
		await get_tree().process_frame
	var gen: MeshInstance3D = ch.skeleton.get_node_or_null("Genitals")
	if gen == null:
		print("TESTI VIKA: Genitals-osa puuttuu")
		get_tree().quit()
		return
	var hip: Vector3 = ch.to_global(((ch.bone_position("thigh_l") as Vector3) + ch.bone_position("thigh_r")) * 0.5)
	var aabb := gen.get_aabb()
	print("HAPY lonkkien keskikohta x %.4f, osan aabb %s" % [hip.x, aabb])
	# Haara n. 9 cm lonkkanivelten alla ja 4 cm niiden edessä (-Z = etu).
	var crotch := hip + Vector3(0, -0.09, -0.04)
	var views := [["edesta", Vector3(0, 0.05, -0.6)], ["viisto", Vector3(0.35, -0.05, -0.5)], ["alhaalta", Vector3(0, -0.45, -0.3)]]
	for v in views:
		var at := crotch
		cam.look_at_from_position(at + v[1], at, Vector3.UP)
		await _kuva("hapy_" + v[0])
		var keep := gen.material_override
		var mg := StandardMaterial3D.new()
		mg.albedo_color = Color(1, 0, 1)
		gen.material_override = mg
		await _kuva("hapy_%s_osa" % v[0])
		gen.material_override = keep
	# Osa yksin (runko piiloon): näkyykö osan oma muoto ehjänä.
	var shown: Array = []
	for c in ch.skeleton.get_children():
		if c is MeshInstance3D and c != gen and c.visible:
			shown.append(c)
			c.visible = false
	cam.look_at_from_position(crotch + Vector3(0.12, 0.0, -0.3), crotch, Vector3.UP)
	await _kuva("hapy_osa_yksin")
	for c in shown:
		c.visible = true
	ch.play("Sitting_Idle", 0.0)
	for k in 4:
		await get_tree().process_frame
	hip = ch.to_global(((ch.bone_position("thigh_l") as Vector3) + ch.bone_position("thigh_r")) * 0.5)
	cam.look_at_from_position(hip + Vector3(0, 0.25, -1.1), hip + Vector3(0, -0.05, -0.15), Vector3.UP)
	await _kuva("hapy_istuu")
	print("TESTI valmis")
	get_tree().quit()


func _kuva(nimi: String) -> void:
	for k in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return  # ilman ikkunaa frame_post_draw ei laukea eikä kuvaa ole (V-373); mittaukset tulostuvat silti
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
	print("kuva ", nimi)
