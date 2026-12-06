extends Node3D
## Hyundai Pony liikenteen mallina (vehicles.gd MALLIT, henkiloauto "pony"): kuski ratissa ja matkustaja etupenkillä
## (Vehicles.kuski, Vehicles.istuta). Kuvat edestä, sivusta, takaa, ylhäältä ja ohjaamosta.
## Ajo: tools/testit/aja.sh tscn tools/testit/pony_kuvat.tscn

const Vehicles := preload("res://scripts/vehicles.gd")
const Looks := preload("res://scripts/looks.gd")
const B := preload("res://scripts/build.gd")

var out := "user://pony"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.88)
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	B.mesh(self, B.boxm(Vector3(40, 0.1, 40)), Vector3(0, -0.05, 0), Color(0.4, 0.41, 0.43))
	if not "pony" in Vehicles.MALLIT:
		print("TESTI VIKA pony puuttuu MALLIT-listasta")
	var auto := Node3D.new()
	add_child(auto)
	var wheels: Array[Node3D] = Vehicles.henkiloauto(auto, "pony", Color(0.7, 0.06, 0.08), "PÄI-196")
	if wheels.size() != 4:
		print("TESTI VIKA ponyn pyöriä %d" % wheels.size())
	Vehicles.kuski(auto, "pony")
	var kyyti := Looks.make(auto, Looks.player())
	kyyti.play("Sitting_Idle", 0.0)
	Vehicles.istuta(kyyti, "pony", "etu")
	var toinen := Node3D.new()  # pysäköity auto rakennetaan samalla funktiolla (B.car)
	toinen.position = Vector3(3.0, 0, 0)
	add_child(toinen)
	B.car(toinen, Color(0.15, 0.35, 0.75), "pony")
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 40.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to, Vector3.UP if absf((to - from).normalized().y) < 0.95 else Vector3.FORWARD)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + name + ".png")
	print("PONY_KUVAT kuva " + out + "/" + name + ".png")


func _run() -> void:
	for i in 10:
		await get_tree().process_frame
	await _shot("edesta", Vector3(1.5, 1.2, -8.0), Vector3(1.5, 0.75, 0), 32.0)
	await _shot("sivusta", Vector3(-8.5, 1.0, 0), Vector3(0, 0.7, 0), 30.0)
	await _shot("kolmeneljannes", Vector3(-4.2, 1.6, -5.2), Vector3(0, 0.7, 0), 32.0)
	await _shot("takaa", Vector3(1.5, 1.2, 8.0), Vector3(1.5, 0.75, 0), 32.0)
	await _shot("ylhaalta", Vector3(0, 7.5, 0.0), Vector3(0, 0.5, 0), 36.0)
	await _shot("ohjaamo", Vector3(-2.4, 1.5, -0.4), Vector3(0, 1.0, 0.0), 40.0)
	print("PONY_KUVAT valmis")
	get_tree().quit()
