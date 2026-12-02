extends Node
## Vaalan Oulujoen silta: kannen ja tien korkeudet (päät ja keskikohta) sekä kuvat sivulta ja kannelta.
## tools/testit/aja.sh tscn tools/testit/vaala_silta.tscn
var out := "user://vaala_silta"
var main: Node3D
var vl: Node3D
var cam: Camera3D
var mt: Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/main.gd").skip_menu = true
	main = load("res://main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _shot(tag: String, from: Vector3, to: Vector3) -> void:
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	mt.mopo.position = to + Vector3(0, 0.6, 0)
	mt.mopo.speed = 0.0
	for i in 20:
		await get_tree().physics_frame
	cam.look_at_from_position(mt.to_global(from), mt.to_global(to), Vector3.UP)
	cam.current = true
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/%s.png" % tag)


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	while main.get("mokki") == null and Time.get_ticks_msec() - t0 < 400000:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	main.clock_min = 12 * 60
	main.set_process_unhandled_input(false)
	main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	mt = main.mopo_trip
	vl = mt.vaala
	await mt.vaala_rakenna(func(_f: float) -> void: pass)
	for i in 10:
		await get_tree().process_frame
	mt.set_world("vaala")
	for car in mt._cars:
		car.visible = false
	cam = Camera3D.new()
	cam.far = 3000.0
	main.add_child(cam)
	print("SILTA vl pos %s vis %s mt vis %s valmis %s lapsia %d" % [vl.global_position, vl.is_visible_in_tree(), mt.is_visible_in_tree(), mt.vaala_valmis(), vl.get_child_count()])
	var br: Array = vl.data.bridges[1]
	var i0 := int(br[0])
	var i1 := int(br[1])
	for i in range(i0 - 6, i1 + 30, 2):
		var p: Vector3 = vl.road_pos(i)
		print("SILTA %d y tie %.2f maasto %.2f" % [i, p.y, vl.h(p.x, p.z)])
	var ya: float = vl.road_pos(i0).y
	for q in range(i0, i1 + 1):
		if absf(vl.road_pos(q).y - ya) > 0.05:
			print("TESTI VIKA sillan kansi ei tasainen: näyte %d y %.2f vs %.2f" % [q, vl.road_pos(q).y, ya])
			break
	for q in [i0 - 1, i1 + 1]:
		if absf(vl.road_pos(q).y - ya) > 1.0:
			print("TESTI VIKA sillan pää ei ole tien tasossa: näyte %d y %.2f, kansi %.2f" % [q, vl.road_pos(q).y, ya])
	var a: Vector3 = vl.road_pos(i0)
	var b: Vector3 = vl.road_pos(i1)
	var m: Vector3 = (a + b) / 2.0
	var d: Vector3 = vl.road_dir((i0 + i1) / 2)
	var side := d.cross(Vector3.UP)
	var e: Vector3 = vl.road_pos(i1 - 12)
	var w: Vector3 = vl.road_pos(i0 + 12)
	await _shot("ita_tielta", e + Vector3(0, 1.8, 0) + side * 1.5, vl.road_pos(i1 + 20) + Vector3(0, 1, 0))
	await _shot("ita_sivusta", b + side * 14.0 + Vector3(0, 1.5, 0) - d * 10.0, b + d * 6.0)
	await _shot("lansi_tielta", w + Vector3(0, 1.8, 0) + side * 1.5, vl.road_pos(i0 - 20) + Vector3(0, 1, 0))
	await _shot("lansi_sivusta", a + side * 14.0 + Vector3(0, 1.5, 0) + d * 10.0, a - d * 6.0)
	print("SILTA valmis")
	get_tree().quit()
