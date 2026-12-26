extends Node3D
## Kaisuan tilan hahmot (isäntä, emäntä, Raija) Santun vieressä edestä, sivusta ja takaa: ulkonäön tarkistus.
## Ajo: tools/testit/aja.sh tscn tools/testit/kaisua_hahmot.tscn
const Looks := preload("res://scripts/looks.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Paikka := preload("res://scripts/maatila_paikka.gd")
var out := "user://kaisua_hahmot"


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
	sun.rotation_degrees = Vector3(-40, -20, 0)
	add_child(sun)
	var s: RefCounted = Paikka.kaisua()
	var cast := [["Santtu", Mokki.SANTTU_LOOK], ["Isäntä", s.isanta_look], ["Emäntä", s.emanta_look], ["Raija", s.naapuri.look], ["Santtu apumiehenä", s.helper.look]]
	var holder := Node3D.new()
	add_child(holder)
	for i in cast.size():
		var n := Node3D.new()
		n.position.x = (i - (cast.size() - 1) / 2.0) * 1.0
		holder.add_child(n)
		Looks.make(n, cast[i][1])
		var l := Label3D.new()
		l.text = cast[i][0]
		l.pixel_size = 0.0035
		l.position = Vector3(0, -0.12, 0.3)
		l.no_depth_test = true
		n.add_child(l)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 30
	for k in 5:
		await get_tree().process_frame
	cam.position = Vector3(0, 0.95, 7.5)
	cam.look_at(Vector3(0, 0.9, 0))
	for v in [["etu", PI], ["sivu", PI / 2.0], ["taka", 0.0]]:  # hahmon etu on -Z
		holder.rotation.y = v[1]
		for k in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	get_tree().quit()
