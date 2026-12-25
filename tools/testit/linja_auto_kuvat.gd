extends Node3D
## Linja-auton malli (scripts/linja_auto.gd) lähikuvina ja läpimenotarkistus: kuljettaja ja ikkunapaikalla istuva
## matkustaja yhdistämättömässä bussissa (Asento.solids), ovet kiinni ja auki, keula (kohdekyltti ja peilit), perä ja
## kylki, sekä istujat edestä, sivulta ja ylhäältä (Asento.views, kori piilossa).
## Ajo: tools/testit/aja.sh tscn tools/testit/linja_auto_kuvat.tscn [kansio]

const LinjaAuto := preload("res://scripts/linja_auto.gd")
const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://linja_auto"
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.72, 0.85)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 60)
	ground.material_override = load("res://scripts/build.gd").mat(Color(0.3, 0.3, 0.32))
	add_child(ground)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	_run.call_deferred()


func _shot(name: String, from: Vector3, to: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out + "/" + name + ".png")


func _run() -> void:
	var lv: Array = LinjaAuto.LIVERIES[0]
	var bus := LinjaAuto.build(self, lv[0], lv[1], lv[2], "KAJAANI", "KAJ-412", true, false)
	var me := Looks.make(bus, Looks.player())
	me.name = "Matkustaja"
	me.play("Sitting_Idle", 0.0)
	Pose.seat(me, Vector3(0, 0, -1), Vector3(LinjaAuto.ISTUIN_X[0], LinjaAuto.FLOOR + 0.48, -1.98))
	Pose.feet_to_floor(me, LinjaAuto.FLOOR, Vector3(0, 0, -1))
	for i in 3:
		await get_tree().process_frame
	var bad := 0
	for ch: Node3D in [bus.get_meta("driver"), me]:
		bad += Asento.solids(ch, self, 2.0)
	if bad > 0:
		print("TESTI VIKA bussin istujat menevät kappaleiden läpi (%d)" % bad)
	await _shot("keula", Vector3(4.5, 2.2, -13.0), Vector3(0, 1.8, -5.0))
	await _shot("keula_lahella", Vector3(1.6, 2.4, -9.0), Vector3(0, 2.3, -6.0), 40.0)
	await _shot("ovikylki", Vector3(9.0, 2.0, -2.0), Vector3(0, 1.5, -1.0))
	LinjaAuto.set_doors(bus, 1.0)
	await _shot("ovet_auki", Vector3(5.0, 1.8, -7.5), Vector3(1.0, 1.2, -4.0))
	await _shot("kuljettaja", Vector3(-3.2, 2.2, -7.0), Vector3(-0.7, 1.7, -4.8), 40.0)
	await _shot("pera", Vector3(-4.0, 2.5, 12.0), Vector3(0, 1.5, 5.0))
	# Matkustamo: käytävältä taakse ja eteen, sankari ikkunapaikalla ja penkit läheltä.
	var valo := OmniLight3D.new()
	valo.position = Vector3(0, LinjaAuto.FLOOR + 1.6, -1.0)
	valo.omni_range = 7.0
	valo.light_energy = 0.5
	bus.add_child(valo)
	await _shot("sisalla_taakse", Vector3(0.0, LinjaAuto.FLOOR + 1.62, -4.0), Vector3(0, LinjaAuto.FLOOR + 0.9, 1.0), 68.0)
	await _shot("sisalla_eteen", Vector3(0.0, LinjaAuto.FLOOR + 1.62, 3.6), Vector3(0, LinjaAuto.FLOOR + 1.0, -3.0), 60.0)
	await _shot("sisalla_istuja", Vector3(-0.2, LinjaAuto.FLOOR + 1.3, -3.0), Vector3(0.92, LinjaAuto.FLOOR + 1.0, -1.9), 58.0)
	await _shot("sisalla_penkki", Vector3(0.05, LinjaAuto.FLOOR + 1.25, 2.7), Vector3(-0.75, LinjaAuto.FLOOR + 0.6, 3.9), 55.0)
	await _shot("vasen_kylki", Vector3(-9.0, 2.0, -1.0), Vector3(0, 1.6, 0.0))
	# Istujat ilman koria: edestä, päädystä ja ylhäältä.
	for c in bus.get_children():
		if c is MeshInstance3D:
			c.visible = false
	await Asento.views(cam, out, "istujat", Vector3(0, 1.6, -3.3), 3.5, Vector3(0, 0, -1), false)
	get_tree().quit()
