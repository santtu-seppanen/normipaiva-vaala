extends Node3D
## Rallin ohjaamo (scripts/ralli_ohjaamo.gd) ilman rallia: jokainen auto kuljettajan silmistä, ratti suorassa ja käännettynä, lähikuvat
## mittaristosta, peilistä ja käsistä sekä auto ulkoa. Tulostaa ranteiden etäisyyden kehästä ja kolmioiden määrän.
## Ajo: tools/testit/aja.sh tscn tools/testit/ohjaamo_kuvat.tscn [--vain=lada]

const Vehicles := preload("res://scripts/vehicles.gd")
const Ohjaamo := preload("res://scripts/ralli_ohjaamo.gd")
const Looks := preload("res://scripts/looks.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Ralli := preload("res://scripts/ralli_game.gd")

var _cam: Camera3D
var _out := "user://ohjaamo"


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=")
		elif not a.begins_with("--"):
			_out = a
	DirAccess.make_dir_recursive_absolute(_out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.25, 0.45, 0.75)
	sm.sky_horizon_color = Color(0.72, 0.8, 0.86)
	sm.ground_bottom_color = Color(0.2, 0.24, 0.14)
	sm.ground_horizon_color = Color(0.45, 0.5, 0.36)
	sky.sky_material = sm
	env.environment.sky = sky
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var maa := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	maa.mesh = pm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.3, 0.34, 0.2)
	maa.material_override = mm
	add_child(maa)
	_cam = Camera3D.new()
	add_child(_cam)
	_cam.current = true
	_cam.near = 0.06
	for a: Dictionary in Ralli.AUTOT:
		if vain in ["", a.malli]:
			await _auto(a)
	print("OHJAAMO valmis")
	get_tree().quit()


func _auto(a: Dictionary) -> void:
	var korin := Node3D.new()
	add_child(korin)
	Vehicles.ilman_rattia = true
	Vehicles.henkiloauto(korin, a.malli, a.vari, "TST-1")
	Vehicles.tuunaa(korin, a.malli, 1)
	Vehicles.ilman_rattia = false
	var kuski := Vehicles.kuski(korin, a.malli, Looks.player().duplicate())
	var o := Ohjaamo.new(korin, a.malli)
	o.naytto.text = "KAJAANIN"
	o.nayta(true, kuski)
	for mi: MeshInstance3D in o.hytti.find_children("*", "MeshInstance3D", true, false):
		print("OHJAAMO %s %s pintoja %d" % [a.malli, mi.get_parent().name, mi.mesh.get_surface_count()])
	var ist: Vector3 = Vehicles.ISTUIMET[a.malli].kuski.p
	var m: Dictionary = Vehicles.TUUNAUS_MITAT[a.malli]
	var silma := Vector3(ist.x, minf(maxf(ist.y + 0.79, float(m.belt) + 0.27), float(m.roof) - 0.18), ist.z - 0.02)
	for q: Array in [["suora", 0.0, 27.0, 0.55], ["vasen", 1.3, 12.0, 0.4], ["oikea", -1.3, 12.0, 0.4], ["puoli", -0.6, 40.0, 0.85]]:
		o.paivita(0.1, q[1], q[2], q[3], 0.0, kuski)
		_cam.fov = 66.0
		_cam.transform = Transform3D(Basis(Vector3.RIGHT, -0.035), silma)
		for i in 12:  # kädet siirtyvät ratin mukana muutamassa ruudussa
			o.paivita(0.05, q[1], q[2], q[3], 0.0, kuski)
			await get_tree().process_frame
		await _kuva("%s_%s" % [a.malli, q[0]])
		for lr: String in ["_l", "_r"]:
			var k: Vector3 = kuski.transform * kuski.bone_position("hand" + lr) - o.napa
			print("OHJAAMO %s %s ranne%s navasta %.3f m" % [a.malli, q[0], lr, k.length()])
	o.paivita(0.0, 0.0, 27.0, 0.55, 0.0, kuski)
	for q: Array in [["mittarit", o.napa + Vector3(0.12, 0.17, 0.12), o.napa + Vector3(0.1, -0.02, -0.2), 40.0],
			["soitin", Vector3(-0.1, silma.y, silma.z - 0.05), Vector3(0.02, float(m.belt) + 0.09, o.napa.z - 0.18), 34.0],
			["peili", silma + Vector3(0.1, 0, 0), Vector3(0.02, float(m.roof) - 0.17, float(m.ws1) + 0.08), 40.0],
			["kasi", silma + Vector3(-0.04, 0.03, 0.05), o.napa + Vector3(0.17, 0.05, 0), 32.0],
			["matkustaja", silma, Vector3(0.45, float(m.belt) + 0.05, o.napa.z - 0.15), 50.0],
			["ylha", Vector3(0, 2.6, o.napa.z + 0.9), Vector3(0, 0.9, o.napa.z - 0.1), 40.0]]:
		_cam.fov = q[3]
		_cam.transform = Transform3D(Basis.looking_at((q[2] as Vector3) - (q[1] as Vector3), Vector3.UP), q[1])
		await _kuva("%s_%s" % [a.malli, q[0]])
	o.nayta(false, kuski)
	for q: Array in [["ulkoa", Vector3(-3.4, 1.7, -3.6)], ["ulkoa_etu", Vector3(-0.5, 1.75, -3.6)]]:
		_cam.fov = 34.0
		_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.95, -0.2) - (q[1] as Vector3), Vector3.UP), q[1])
		await _kuva("%s_%s" % [a.malli, q[0]])
	korin.queue_free()
	await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await Ruutu.kuva(self, "%s/%s.png" % [_out, nimi])
