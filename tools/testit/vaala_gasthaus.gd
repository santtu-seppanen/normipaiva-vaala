extends Node
## Vaalan Gasthaus (OSM 508285446): julkisivukuvat, oven edusta ja ajoyhteys pihalta tielle (ajomaskin tulva).
## tools/testit/aja.sh tscn tools/testit/vaala_gasthaus.tscn
var out := "user://vaala_gasthaus"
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
	var door: Vector3 = vl.door_pos("gasthaus")
	var out := Vector3.FORWARD
	for d in vl.doors:
		if d.id == "gasthaus":
			out = d.out
	var wake: Vector3 = door + out * 1.5
	# Ajoyhteys: tulva mopon heräämispaikasta, tien keskiviiva (lähin näyte) pitää tavoittaa.
	var seen: PackedByteArray = vl._drive_flood(Vector2(wake.x, wake.z))
	var ni: Array = vl.nearest(wake)
	var rp: Vector3 = vl.road_pos(ni[0])
	var ci: int = vl._dcell(Vector2(rp.x, rp.z))
	var reach := ci >= 0 and seen[ci] == 1
	print("GASTHAUS herääminen %s, tie %.1f m, ajoyhteys tielle %s" % [wake, Vector2(rp.x - wake.x, rp.z - wake.z).length(), reach])
	if not reach:
		print("TESTI VIKA Gasthausin pihalta ei pääse ajamaan tielle")
	var c: Vector3 = door - out * 4.0
	var side := out.cross(Vector3.UP)
	await _shot("julkisivu", door + out * 16.0 + Vector3(0, 3.0, 0), c + Vector3(0, 3.5, 0))
	await _shot("sivusta", door + out * 14.0 + side * 14.0 + Vector3(0, 4.0, 0), c + Vector3(0, 3.0, 0))
	await _shot("ovi", door + out * 5.0 + Vector3(0, 1.8, 0), door + Vector3(0, 1.6, 0))
	await _shot("ylhaalta", door + out * 12.0 + Vector3(0, 40.0, 0), door + out * 6.0)
	await _shot("pihalta_tielle", wake + Vector3(0, 1.8, 0), rp + Vector3(0, 1.0, 0))
	print("GASTHAUS valmis")
	get_tree().quit()
