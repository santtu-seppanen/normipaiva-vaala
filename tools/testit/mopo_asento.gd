extends Node3D
## Mopon kuljettajan asento (scripts/mopo.gd build_model, make_rider, pose_rider): läpimenotarkistus (Asento.solids) ja jalkojen
## etäisyys tankoon. Ajo: tools/testit/aja.sh tscn tools/testit/mopo_asento.tscn [kansio]

const Mopo := preload("res://scripts/mopo.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Pose := preload("res://scripts/pose.gd")


func _ready() -> void:
	var out := "user://mopo_asento"
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var bike := Node3D.new()
	add_child(bike)
	Mopo.build_model(bike)
	var rider: Node3D = Mopo.make_rider(bike)
	for i in 3:
		await get_tree().process_frame
	Mopo.pose_rider(rider)
	for i in 4:
		await get_tree().process_frame
	var bad := Asento.solids(rider, self, 2.0)
	if bad > 0:
		print("TESTI VIKA mopon kuljettaja menee kappaleiden läpi (%d)" % bad)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	for v in [["sivu", Vector3(3.2, 1.2, 0.0)], ["edesta", Vector3(0.4, 1.3, -3.2)], ["ylhaalta", Vector3(0.1, 4.0, 0.3)]]:
		cam.look_at_from_position(bike.global_position + v[1], bike.global_position + Vector3(0, 0.7, -0.1))
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "/mopo_" + v[0] + ".png")
	print("TESTI valmis")
	get_tree().quit()
