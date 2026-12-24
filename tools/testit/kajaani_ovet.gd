extends Node
## Kajaanin kohteille pääsee kävellen (pelitesti 24.12.2026: Pitkän Tanelin terassin 18 cm:n reuna pysäytti kävelijän, eikä
## ovelle päässyt kadulta mistään suunnasta). Ajo: aja.sh scene kajaani_ovet. Jokaiseen kohteeseen (kajaani.gd spots, "[E]")
## kävellään suoraan 24 suunnasta maan pinnalta samalla kapselilla kuin pelaaja (on_foot.gd); yhden suunnan pitää osua
## vihjesäteelle. Lähtö korokkeelta ei kelpaa (maan pinta kajaani.gd h ± 6 cm). Rivit KO, viat TESTI VIKA. Kuvat kajaani_ovet_taneli.png ja _kajaus.png.

const SUUNTIA := 24
const LAHDOT := [6.0, 9.0, 4.0]  # m kohteesta
const VAUHTI := 2.0

var main
var shot_dir := ""
var vikoja := 0


func _maa(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 2.5, main.kajaani.walker.collision_mask)
	q.exclude = [main.kajaani.walker.get_rid()]
	var r := space.intersect_ray(q)
	return NAN if r.is_empty() else float(r.position.y)


## Kävely suoraan kohti kohdetta: palauttaa jäljelle jääneen etäisyyden (m).
func _kavely(b: CharacterBody3D, alku: Vector3, kohde: Vector3, sade: float) -> float:
	b.global_position = alku
	b.velocity = Vector3.ZERO
	var paras := INF
	for i in 420:
		var d := Vector3(kohde.x - b.global_position.x, 0, kohde.z - b.global_position.z)
		var l := d.length()
		if l < sade - 0.05:
			return l
		paras = minf(paras, l)
		if i > 90 and l > paras + 1.0:
			break
		var v := d / l * VAUHTI
		b.velocity = Vector3(v.x, 0.0 if b.is_on_floor() else b.velocity.y - 9.8 / 60.0, v.z)
		b.move_and_slide()
	return paras


func run() -> void:
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	for i in 30:
		await get_tree().physics_frame
	var k: Node3D = main.kajaani
	var w: CharacterBody3D = k.walker
	var b := CharacterBody3D.new()  # pelaajan kapseli ilman hahmoa
	b.collision_layer = 0
	b.collision_mask = w.collision_mask
	b.floor_max_angle = w.floor_max_angle
	b.floor_snap_length = w.floor_snap_length
	for c in w.find_children("*", "CollisionShape3D", true, false):
		var c2 := CollisionShape3D.new()
		c2.shape = c.shape
		c2.position = c.position
		b.add_child(c2)
	k.add_child(b)
	b.add_collision_exception_with(w)
	await get_tree().physics_frame
	var space := b.get_world_3d().direct_space_state
	for id: String in k.spots:
		var sp: Array = k.spots[id]
		if not String(sp[1]).begins_with("[E]"):
			continue
		var kohde: Vector3 = k.to_global(sp[0])
		var ok := false
		var lahin := INF
		var lahtoja := 0
		for r: float in LAHDOT:
			for s in SUUNTIA:
				var a := TAU * s / SUUNTIA
				var l: Vector3 = (sp[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * r
				if not k._no_building(Vector2(l.x, l.z), 0.5) or k.is_water(l.x, l.z):
					continue
				var hy: float = k.h(l.x, l.z)
				var g := _maa(space, k.to_global(Vector3(l.x, hy, l.z)))
				if is_nan(g) or absf(g - k.to_global(Vector3(0, hy, 0)).y) > 0.06:
					continue  # koroke, katos tai puuttuva maa
				var p := Vector3(k.to_global(l).x, g + 0.05, k.to_global(l).z)
				if b.test_move(Transform3D(Basis.IDENTITY, p), Vector3(0, 0.02, 0)):
					continue  # aita, auto tai puu lähtöpaikassa
				lahtoja += 1
				var d := _kavely(b, p, kohde, float(sp[2]))
				lahin = minf(lahin, d)
				if d < float(sp[2]):
					ok = true
					break
			if ok:
				break
		await get_tree().process_frame
		var t := "%s (%s): lähin %.2f m, vihjesäde %.1f m, lähtöjä %d" % [id, String(sp[1]).trim_prefix("[E] ").left(40), lahin, float(sp[2]), lahtoja]
		if ok:
			print("KO OK " + t)
		else:
			vikoja += 1
			print("TESTI VIKA ovelle ei pääse kävellen: " + t)
	b.queue_free()
	if shot_dir != "":
		var cam := Camera3D.new()
		k.add_child(cam)
		for kuva: Array in [["taneli", Vector3(-6.5, 2.6, -3.5)], ["kajaus", Vector3.INF]]:
			var o: Vector3 = k.spots[kuva[0]][0]
			var mista: Vector3 = kuva[1]
			if mista == Vector3.INF:  # seinästä ulos ja hieman sivulta
				var ul: Vector3 = k.get_meta("spot_out_" + str(kuva[0]))
				mista = ul * 7.0 + ul.cross(Vector3.UP) * 3.0 + Vector3.UP * 2.4
			cam.look_at_from_position(k.to_global(o + mista), k.to_global(o + Vector3(0, 0.9, 0)))
			cam.make_current()
			for i in 20:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shot_dir.path_join("kajaani_ovet_%s.png" % kuva[0]))
		cam.queue_free()
	print("KO valmis, vikoja %d" % vikoja)
