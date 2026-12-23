extends Node3D
## Vanhat hahmot (docs/vanhat.md): kasvot läheltä edestä ja viistosta sekä koko vartalo edestä ja sivulta. Lookit luetaan
## pelin vakioista. Ajo: tools/testit/aja.sh tscn tools/testit/vanhat.tscn [--ennen] [--kaikki]
## --ennen: samat lookit ilman vanhuutta ("old": false), vertailuun.
const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const VALI := 1.1
var out := "user://vanhat"
var ennen := false
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	ennen = "--ennen" in args
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 150, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.near = 0.02
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(nimi: String, kohde: Vector3, suunta: Vector3, matka: float, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(kohde + suunta.normalized() * matka, kohde)
	await get_tree().process_frame
	await Ruutu.kuva(self, out.path_join(nimi + ".png"))


func _run() -> void:
	var lista := [["vaari0", Looks.GRANDPAS[0]], ["vaari1", Looks.GRANDPAS[1]], ["raimo", Looks.RAIMO],
		["mummo0", Looks.MUMMOT[0]], ["mummo1", Looks.MUMMOT[1]], ["mummo2", Looks.MUMMOT[2]]]
	var hahmot := []
	for i in lista.size():
		var look: Dictionary = (lista[i][1] as Dictionary).duplicate()
		look["old"] = not ennen
		var c: Node3D = Looks.make(self, look)
		c.position.x = float(i) * VALI
		c.play("Idle")
		hahmot.append(c)
	await get_tree().create_timer(0.8).timeout
	var n := hahmot.size()
	await _shot("rivi_edesta", Vector3((n - 1) * VALI * 0.5, 0.85, 0), Vector3(0, 0.05, -1), 5.4, 42.0)
	for i in n:
		var c: Node3D = hahmot[i]
		var paa: Vector3 = c.global_position + c.bone_position("Head") + Vector3(0, 0.07, 0)
		for m in n:
			hahmot[m].visible = m == i
		await _shot("%s_kasvot" % lista[i][0], paa, Vector3(0.35, 0.03, -1), 0.75, 26.0)
		await _shot("%s_sivu" % lista[i][0], c.global_position + Vector3(0, 0.86, 0), Vector3(1, 0.05, 0), 4.0, 28.0)
	print("VANHAT kuvattu ", n)
	get_tree().quit()
