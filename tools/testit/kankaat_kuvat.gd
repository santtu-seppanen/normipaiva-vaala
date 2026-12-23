extends Node3D
## Kankaan kuosi eri asennoissa (scripts/kangas_lepo.gd): tuulipuvun kolme raitaa, leveä yksittäinen raita, flanellipaita ja
## pikeen kauluksen raidat seisten, istuen, kyykyssä ja kävellen. Kuosin pitää pysyä samassa kohdassa kangasta.
## Ajo: tools/testit/aja.sh tscn tools/testit/kankaat_kuvat.tscn [kansio] [--vain=tuulipuku]

const Looks := preload("res://scripts/looks.gd")
const ASENNOT := ["Idle", "Sitting_Idle", "Crouch_Idle", "Walk"]
const SUUNNAT := {"sivu": Vector3(1, 0.15, -0.1), "vino": Vector3(0.7, 0.35, -0.8), "etu": Vector3(0.05, 0.2, -1)}  # -Z = hahmon etupuoli

var out := "user://kankaat"


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.6, 0.62)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.85, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	cam.current = true
	var asut := {
		"tuulipuku": Looks.PLAYER,
		"raita": {"model": "female", "shirt": Color(0.5, 0.12, 0.16), "pants": Color(0.15, 0.15, 0.2), "stripes": true, "stripe_color": Color(0.9, 0.75, 0.3), "hair": "Hair_Long", "height": 1.7},
		"flanelli": {"shirt": Color(0.2, 0.42, 0.2), "pants": Color(0.16, 0.18, 0.26), "flannel": true, "hair": "Hair_SimpleParted", "height": 1.8},
	}
	for nimi: String in asut:
		if vain != "" and not nimi.contains(vain):
			continue
		var c: Node3D = Looks.make(self, asut[nimi])
		for asento: String in ASENNOT:
			c.play(asento, 0.0)
			c.anim.seek(0.3, true)
			c.anim.pause()
			for f in 3:
				await get_tree().process_frame
			var keski: Vector3 = c.to_global(c.bone_position("pelvis")).lerp(c.to_global(c.bone_position("Head")), 0.25)
			for s: String in SUUNNAT:
				cam.look_at_from_position(keski + (SUUNNAT[s] as Vector3).normalized() * 3.4, keski)
				for f in 2:
					await get_tree().process_frame
				await load("res://tools/testit/ruutu.gd").kuva(self, "%s/%s_%s_%s.png" % [out, nimi, asento.to_lower(), s])
		c.free()
	# Pikeen kauluksen raidat läheltä.
	if vain == "" or "kaulus".contains(vain):
		var c: Node3D = Looks.make(self, {"shirt": Color(0.95, 0.95, 0.95), "pants": Color(0.8, 0.75, 0.6), "mpfb_shirt": "short", "kaulus": true,
			"kaulus_raita": Color(0.05, 0.35, 0.18), "hair": "Hair_SimpleParted", "height": 1.8})
		c.play("Idle", 0.0)
		for f in 3:
			await get_tree().process_frame
		var p: Vector3 = c.to_global(c.bone_position("neck_01")) + Vector3(0, -0.02, 0.03)
		for k: Array in [["etu", Vector3(0, 0.25, -1)], ["vino", Vector3(0.6, 0.45, -0.8)], ["sivu", Vector3(1, 0.3, 0)], ["taka", Vector3(-0.5, 0.5, 0.8)]]:
			cam.look_at_from_position(p + (k[1] as Vector3).normalized() * 0.75, p)
			for f in 2:
				await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").kuva(self, "%s/kaulus_%s.png" % [out, k[0]])
	print("TESTI valmis")
	get_tree().quit()
