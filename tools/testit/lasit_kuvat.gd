extends Node3D
## Aurinkolasit ja silmälasit on poistettu pelistä: hahmot, joilla niitä ennen oli (pelaaja kaikissa asuissa, Sinikka
## pihalla ja seuraintalolla, Pentti, kaupan mummot, Kolmion mummo), kasvokuvina edestä ja vinosti. Tarkistus: yhdelläkään
## hahmolla ei ole solmua, jonka nimessä on "lasit". tools/testit/aja.sh tscn tools/testit/lasit_kuvat.tscn
const Looks := preload("res://scripts/looks.gd")
const Kolmio := preload("res://scripts/kolmio_kohtaus.gd")
var out := "user://lasit"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.7, 0.76, 0.84)
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var names: Array = []
	var looks: Array = []
	for o in Looks.OUTFITS:
		names.append("pelaaja_" + str(o))
		looks.append(Looks.player(str(o)))
	names.append_array(["sinikka", "sinikka_seura", "pentti", "mummo1", "mummo2", "mummo3", "kolmio_mummo"])
	looks.append_array([Looks.SINIKKA, Looks.sinikka_seura(), Looks.PENTTI, Looks.MUMMOT[0], Looks.MUMMOT[1], Looks.MUMMOT[2],
		Kolmio.RESIDENTS["Mummo kepin kanssa"]])
	var chars: Array = []
	for i in names.size():
		var c := Looks.make(self, looks[i])
		c.position = Vector3(i * 1.2, 0, 0)
		c.rotation.y = PI  # kasvot +Z:aan kameraa kohti (hahmon etu -Z)
		if looks[i].has("perm"):
			Looks.add_perm(c, looks[i].perm, float(looks[i].get("height", 1.8)) / 1.8, looks[i].has("hat"))
		c.play("Idle", 0.0)
		chars.append(c)
	for i in 6:
		await get_tree().process_frame
	var bad := 0
	for i in chars.size():
		var hits := (chars[i] as Node).find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
			return String(n.name).to_lower().contains("lasit"))
		if not hits.is_empty():
			bad += 1
			print("TESTI VIKA %s: lasisolmu %s" % [names[i], hits[0].name])
	print("LASIT hahmoja %d, laseja %d %s" % [chars.size(), bad, "OK" if bad == 0 else ""])
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 28.0
	for i in chars.size():
		var ch: Node3D = chars[i]
		var hd: Vector3 = ch.to_global(ch.bone_position("Head")) + Vector3(0, 0.08, 0)
		for v in [["edesta", Vector3(0, 0.02, 0.75)], ["vino", Vector3(0.45, 0.05, 0.6)]]:
			cam.look_at_from_position(hd + v[1], hd)
			for k in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s.png" % [names[i], v[0]]))
	print("kuvat: ", out)
	get_tree().quit()
