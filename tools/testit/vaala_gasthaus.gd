extends Node
## Vaalan Gasthaus (matkustajakodin takasiipi, vaala_raitti.gd _gasthaus) ja torin laidan keltainen talo (534430535): julkisivukuvat, oven edusta ja ajoyhteys pihalta
## tielle (ajomaskin tulva), sekä Antiikki Kirppis (Vaalantie 13, 508285446) edestä, läheltä, vinosti ja ylhäältä.
## tools/testit/aja.sh tscn tools/testit/vaala_gasthaus.tscn
var out := "user://vaala_gasthaus"
var main: Node3D
var vl: Node3D
var cam: Camera3D
var mt: Node3D
var out_dir := Vector3.FORWARD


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
	var mp := to + out_dir * 3.0
	mp.y = vl.h(mp.x, mp.z) + 0.6
	mt.mopo.position = mp  # mopo ja ovi Vaalan kehyksessä (kuten vaalan_patsaat), maan pinnalla
	var w: Node3D = main._active_walker()
	if w != mt.mopo:
		w.global_position = vl.to_global(mp + out_dir * 3.0)  # jalan: pelaaja oven eteen (lataus seuraa pelaajaa)
	mt.mopo.speed = 0.0
	for i in 20:
		await get_tree().physics_frame
	cam.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)  # kamera globaalisti Vaalan kehyksestä
	cam.current = true
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/%s.png" % tag)


## Kirppiksen suunnattu rajaus vaala.gd:n omalla _obb:llä (pohja data.buildings:sta).
func _kobb(c: Vector2) -> Dictionary:
	for bd in vl.data.buildings:
		if int(bd.id) == vl.KIRPPIS_ID:
			var pts := PackedVector2Array()
			for q in bd.pts:
				pts.append(Vector2(q[0], q[1]))
			return vl._obb(pts)
	return {}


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
	out_dir = out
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
	await _shot("lammittely", door + out * 16.0 + Vector3(0, 3.0, 0), c + Vector3(0, 3.5, 0))  # ensimmäinen kuva tulee vanhalla kameralla
	await _shot("julkisivu", door + out * 16.0 + Vector3(0, 3.0, 0), c + Vector3(0, 3.5, 0))
	await _shot("sivusta", door + out * 14.0 + side * 14.0 + Vector3(0, 4.0, 0), c + Vector3(0, 3.0, 0))
	await _shot("ovi", door + out * 5.0 + Vector3(0, 1.8, 0), door + Vector3(0, 1.6, 0))
	await _shot("ylhaalta", door + out * 12.0 + Vector3(0, 40.0, 0), door + out * 6.0)
	await _shot("pihalta_tielle", wake + Vector3(0, 1.8, 0), rp + Vector3(0, 1.0, 0))
	# Torin laidan keltainen talo (534430535, katukuva 2009).
	var tb := Vector2(8225, -6055)
	for bd in vl.data.buildings:
		if int(bd.id) == vl.GASTHAUS_ID:
			var pts := PackedVector2Array()
			for q in bd.pts:
				pts.append(Vector2(q[0], q[1]))
			var ob: Dictionary = vl._obb(pts)
			tb = ob.center
			var ts: Vector2 = vl._gasthaus_side(ob)
			var tc := Vector3(tb.x, vl.h(tb.x, tb.y), tb.y)
			var tf := Vector3(ts.x, 0, ts.y)
			out_dir = tf
			await _shot("tori_edesta", tc + tf * 30.0 + Vector3(0, 2.0, 0), tc + Vector3(0, 3.0, 0))
			await _shot("tori_kuisti", tc + tf * 13.0 + tf.cross(Vector3.UP) * -4.0 + Vector3(0, 1.8, 0), tc + tf * 7.0 + Vector3(0, 1.8, 0))
	# Antiikki Kirppis (Vaalantie 13, OSM 508285446, katukuva 2009): edestä tieltä, läheltä ja ylhäältä.
	var kb := Vector2(8025, -5881)
	for bd in vl.data.buildings:
		if int(bd.id) == vl.KIRPPIS_ID:
			var cc := Vector2.ZERO
			for q in bd.pts:
				cc += Vector2(q[0], q[1])
			kb = cc / bd.pts.size()
	var kd: Vector2 = vl._kirppis_door(_kobb(kb))
	var ks: Vector2 = (kd - kb).normalized()
	var kc := Vector3(kb.x, vl.h(kb.x, kb.y), kb.y)
	var kf := Vector3(ks.x, 0, ks.y)
	out_dir = kf
	await _shot("kirppis_edesta", kc + kf * 26.0 + Vector3(0, 2.5, 0), kc + Vector3(0, 3.0, 0))
	await _shot("kirppis_lahelta", kc + kf * 15.0 + kf.cross(Vector3.UP) * 3.0 + Vector3(0, 1.8, 0), kc + kf * 8.0 + Vector3(0, 2.0, 0))
	await _shot("kirppis_vino", kc + kf * 18.0 + kf.cross(Vector3.UP) * 16.0 + Vector3(0, 4.0, 0), kc + Vector3(0, 3.0, 0))
	await _shot("kirppis_ylhaalta", kc + kf * 14.0 + Vector3(0, 45, 0), kc + kf * 6.0)
	# Raitin liiketalot katukuvien 2009 mukaan: Vaalan Tekstiili ja Kalevan liiketalo.
	for pair in [["tekstiili", vl.TEKSTIILI_ID], ["kaleva", vl.KALEVA_ID]]:
		for bd in vl.data.buildings:
			if int(bd.id) != int(pair[1]):
				continue
			var pts := PackedVector2Array()
			for q in bd.pts:
				pts.append(Vector2(q[0], q[1]))
			var ob: Dictionary = vl._obb(pts)
			var rs: Vector2 = vl._raitti_axes(ob)[0]
			var rc := Vector3(ob.center.x, vl.h(ob.center.x, ob.center.y), ob.center.y)
			var rf := Vector3(rs.x, 0, rs.y)
			out_dir = rf
			print("RAITTI %s keskus %s koko %s tielle %s" % [pair[0], ob.center, ob.size, rs])
			var dist: float = maxf(ob.size.x, 20.0) * 0.95
			await _shot(pair[0] + "_edesta", rc + rf * dist + Vector3(0, 2.2, 0), rc + Vector3(0, 3.5, 0))
			await _shot(pair[0] + "_lahelta", rc + rf * 22.0 + Vector3(0, 4.0, 0), rc + rf * 6.0 + Vector3(0, 4.0, 0))
			await _shot(pair[0] + "_ylhaalta", rc + rf * 8.0 + Vector3(0, 70, 0), rc + rf * 6.0)
			await _shot(pair[0] + "_vino", rc + rf * (dist * 0.6) + rf.cross(Vector3.UP) * (dist * 0.6) + Vector3(0, 2.5, 0), rc + Vector3(0, 3.0, 0))
	# Matkustajakodin länsipiha kuten katukuvassa "21 Vaalantie" (tieltä luoteesta) ja itäinen ajoväylä.
	var Raitti := preload("res://scripts/vaala_raitti.gd")
	var mf: Array = Raitti._mk_frame()
	var mloc := func(x: float, z: float, y: float) -> Vector3:
		var q: Vector2 = (mf[0] as Vector2) + (mf[1] as Vector2) * x + (mf[2] as Vector2) * z
		return Vector3(q.x, vl.h(q.x, q.y) + y, q.y)
	out_dir = Vector3(-(mf[2] as Vector2).x, 0, -(mf[2] as Vector2).y)
	await _shot("mk_lansipiha", mloc.call(-22.0, -13.0, 1.7), mloc.call(-6.0, 10.0, 2.5))
	await _shot("mk_itapiha", mloc.call(24.0, -14.0, 1.7), mloc.call(15.0, 12.0, 2.5))
	await _shot("mk_ylhaalta", mloc.call(2.0, 5.0, 75.0), mloc.call(2.0, 6.0, 0.0))
	print("GASTHAUS valmis")
	get_tree().quit()
