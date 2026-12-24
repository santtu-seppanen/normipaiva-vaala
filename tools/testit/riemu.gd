extends Node3D
## Hahmojen riemu (scripts/riemu.gd): nyökkäys, taputus, kädet ylös ja nyrkki edestä, sivulta ja istuen. Mittaa paistetusta
## verkosta, etteivät kämmenet mene toistensa sisään tai jää irti toisistaan taputuksessa ja että kädet palaavat lepoon.
## Ajo: tools/testit/aja.sh tscn tools/testit/riemu.tscn

const Looks := preload("res://scripts/looks.gd")
const Pose := preload("res://scripts/pose.gd")
const Riemu := preload("res://scripts/riemu.gd")

var out := "user://riemu"
var vikoja := 0
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.72, 0.8)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.5
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 150, 0)
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.fov = 34.0
	add_child(cam)
	var ukot: Array[Node3D] = []
	var ilmeet := [Looks.player(), {"model": "female", "shirt": Color(0.7, 0.2, 0.3), "hair": "Hair_Long", "hair_color": Color(0.5, 0.3, 0.15)},
		{"shirt": Color(0.2, 0.45, 0.3), "belly": 0.6, "height": 1.84}, {"shirt": Color(0.85, 0.85, 0.8), "height": 1.3, "belly": 0.0}]
	for i in 4:
		var c: Node3D = Looks.make(self, ilmeet[i])
		c.position = Vector3(-1.5 + i * 1.0, 0, 0)
		if i == 2:
			c.play("Sitting_Idle", 0.0)
			Pose.seat(c, Vector3(0, 0, -1), Vector3(c.position.x, 0.475, 0))
		else:
			c.play("Idle", 0.0)
		ukot.append(c)
	await _odota(0.5)
	var lepo: Array[Vector3] = []
	for c in ukot:
		lepo.append(c.bone_position("hand_r"))
	for taso in [1, 2, 3]:
		var r: Node = Riemu.juhli(self, ukot, taso, 3.4, false)
		await _odota(0.75)
		await _kuvat("taso%d" % taso)
		if taso == 3:
			await _odota(1.4)
			await _kuvat("taso3_loppu")
		if taso == 2:
			_mittaa(ukot, r)
			await _mittaa_rako(ukot)
		await _odota(3.6)
	await _odota(0.4)
	for i in ukot.size():
		var ero: float = lepo[i].distance_to(ukot[i].bone_position("hand_r"))
		_ok(ero < 0.12 and not ukot[i]._ik.has("riemu_r"), "hahmo %d: käsi ei palannut lepoon (%.2f m)" % [i, ero])
	print("RIEMU %d vikaa" % vikoja)
	get_tree().quit()


func _mittaa(ukot: Array[Node3D], _r: Node) -> void:
	for i in ukot.size():
		print("RIEMU hahmo %d ranteet %.3f m, nivelkorjauksia %d" % [i, (ukot[i].bone_position("hand_r") as Vector3).distance_to(ukot[i].bone_position("hand_l")),
			ukot[i].nivel_korjaukset])


## Pienin kämmenten väli taputuksen aikana: verkon pisteet x-suunnassa (hahmon avaruus). Kämmenet ovat yhdessä vain
## hetken, ja mittaus hidastaa ruutuja: ilman hidastusta mikään ruutu ei aina osunut siihen ja rako näytti jopa 6 cm:ltä.
func _mittaa_rako(ukot: Array[Node3D]) -> void:
	var pienin: Array[float] = [9.0, 9.0, 9.0, 9.0]
	Engine.time_scale = 0.2
	for k in 100:
		await get_tree().process_frame
		for i in ukot.size():
			var ch := ukot[i]
			var o := Pose.limb_points(ch, ch, ["hand_r", "index_01_r", "middle_01_r", "ring_01_r"], 1)
			var v := Pose.limb_points(ch, ch, ["hand_l", "index_01_l", "middle_01_l", "ring_01_l"], 1)
			var puoli := signf((ch.bone_position("upperarm_r") as Vector3).x)
			var a := INF
			var b := -INF
			for p in o:
				a = minf(a, p.x * puoli)
			for p in v:
				b = maxf(b, p.x * puoli)
			pienin[i] = minf(pienin[i], a - b)
	Engine.time_scale = 1.0
	for i in ukot.size():
		print("RIEMU hahmo %d kämmenten rako pienimmillään %.1f cm" % [i, pienin[i] * 100.0])
		_ok(pienin[i] > -0.02 and pienin[i] < 0.03, "hahmo %d: kämmenten rako %.1f cm" % [i, pienin[i] * 100.0])


func _kuvat(nimi: String) -> void:
	for v: Array in [["edesta", Vector3(0, 1.35, -6.2), Vector3(0, 1.1, 0)], ["sivusta", Vector3(-5.2, 1.6, -3.4), Vector3(0, 1.1, 0)], ["lahi", Vector3(-1.0, 1.5, -2.6), Vector3(-1.0, 1.3, 0)]]:
		cam.position = v[1]
		cam.look_at(v[2])
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/riemu_%s_%s.png" % [out, nimi, v[0]])


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ok(ehto: bool, selitys: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA %s" % selitys)
