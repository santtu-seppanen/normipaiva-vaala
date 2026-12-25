extends Node
## Kajaanin mopo (docs/pelin-sisalto.md "Kajaani"): junalla saapuessa mopo odottaa aseman edessä; kävelijä viereen
## ja selkään (F), autopilotti ajaa katuverkkoa (kajaani.gd street_route) asemalta Kauppatorille ja takaisin, pois
## selästä. Tarkistukset: mopo maan pinnalla parkissa, vihje, ei sivuttaista osumaa taloon tai esteeseen (maasto ei
## lasketa), ei jumia, perillä torilla ja takaisin aseman edessä, jalan pois. Liikenne pysäytetään (mitataan taloja).
## Ruutuaika ajon ajalta (ei vikarajaa: riippuu koneesta). Kuvat _saapuminen, _parkki_lahi, _katu, _tori, _takaisin, _jalan.
## Ajo: tools/testit/aja.sh scene kajaani_mopo

var main: Node3D
var _times: Array = []
var _last := 0


func _shot(suffix: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_" + suffix + ".png"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _press(action: String) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	Input.action_release(action)
	await get_tree().process_frame


func _tick() -> void:
	var now := Time.get_ticks_usec()
	if _last > 0:
		_times.append((now - _last) / 1000.0)
	_last = now


func run() -> void:
	main.clock_min = 11.0 * 60.0
	main._ensure_kajaani()
	var k: Node3D = main.kajaani
	k.ensure_built()
	main._enter_kajaani()
	for car: Node3D in k.cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	await _frames(40)
	var mp: CharacterBody3D = k.mopo
	var w: CharacterBody3D = k.walker
	var gy: float = k.h(mp.position.x, mp.position.z)
	var a: Vector3 = k.spots.asema[0]
	print("KM parkki %s, maa %.2f, mopo y %.2f, ajettava %s, asemalta %.1f m" % [mp.position.round(), gy, mp.position.y,
		k.drivable(mp.position.x, mp.position.z), Vector2(a.x - mp.position.x, a.z - mp.position.z).length()])
	if absf(mp.position.y - gy) > 0.3:
		print("TESTI VIKA mopo ei ole maan pinnalla parkissa (%.2f m)" % (mp.position.y - gy))
	await _shot("saapuminen")
	var cam := Camera3D.new()
	cam.fov = 40.0
	k.add_child(cam)
	var side: Vector3 = mp.transform.basis.x
	cam.look_at_from_position(k.to_global(mp.position + side * 3.2 + Vector3(0, 1.4, 0) - mp.transform.basis.z * 1.0),
		k.to_global(mp.position + Vector3(0, 0.6, 0)), Vector3.UP)
	cam.current = true
	await _frames(3)
	await _shot("parkki_lahi")
	cam.look_at_from_position(k.to_global(mp.position + Vector3(0, 22, 0) + side * 6.0), k.to_global(mp.position), Vector3.FORWARD)
	await _frames(3)
	await _shot("parkki_ylhaalta")
	cam.queue_free()
	w.activate_camera()
	# Kävelijä mopon viereen: vihje ja selkään F:llä.
	w.position = mp.position + side * 1.2 + Vector3(0, 0.3, 0)
	w.velocity = Vector3.ZERO
	for i in 10:
		await get_tree().physics_frame
	await _frames(2)
	print("KM vihje '%s'" % k.hint)
	if not k.hint.contains("Mopon selkään"):
		print("TESTI VIKA mopon viereltä ei vihjettä")
	# Oven vieressä (V-697): vihjeessä ovi ja mopo, ja F nousee selkään.
	k.spots["testiovi"] = [w.position, "[E] Testiovi", 2.0]
	await _frames(3)
	print("KM vihje oven vieressä '%s'" % k.hint)
	if not k.hint.contains("Testiovi") or not k.hint.contains("Mopon selkään"):
		print("TESTI VIKA oven vieressä vihje '%s'" % k.hint)
	await _shot("oven_vieressa")
	await _press("mount")
	await _frames(5)
	k.spots.erase("testiovi")
	if not k.riding:
		print("TESTI VIKA mopon selkään ei päästy")
		return
	get_tree().process_frame.connect(_tick)
	var tori: Vector2 = k.TORI
	var route: PackedVector2Array = k.street_route(Vector2(mp.position.x, mp.position.z), tori)
	# Lopuksi torille: lähimmältä kadulta torin suuntaan niin pitkälle kuin aukio on ajettavaa ja vapaata (kojut ja
	# kioskit ovat esteitä: pallokysely 1,6 m säteellä mopon korkeudella, ei maastokerrosta).
	var space := k.get_world_3d().direct_space_state
	var qp := PhysicsShapeQueryParameters3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.6
	qp.shape = sph
	qp.collision_mask = 1
	qp.exclude = [mp.get_rid()]
	if route.size() > 0:
		var e: Vector2 = route[route.size() - 1]
		var dir := (tori - e).normalized()
		for m in range(2, 24, 2):
			var q := e + dir * m
			qp.transform = Transform3D(Basis(), k.to_global(Vector3(q.x, k.h(q.x, q.y) + 1.0, q.y)))
			if not k.drivable(q.x, q.y) or not space.intersect_shape(qp, 1).is_empty():
				break
			if m % 4 == 0:
				route.append(q)
	print("KM reitti torille %d pistettä" % route.size())
	# Pituusprofiili (maasto 2 m:n ruuduissa): jyrkin kohta reitillä.
	var worst := [0.0, Vector2.ZERO]
	for ri in route.size() - 1:
		var n := int(route[ri].distance_to(route[ri + 1]))
		for j in n:
			var q0: Vector2 = route[ri].lerp(route[ri + 1], float(j) / maxf(n, 1))
			var q1: Vector2 = route[ri].lerp(route[ri + 1], float(j + 1) / maxf(n, 1))
			var g := absf(k.h(q1.x, q1.y) - k.h(q0.x, q0.y)) / maxf(q0.distance_to(q1), 0.01)
			if g > worst[0] and not k.on_bridge(Vector3(q0.x, 0, q0.y)):
				worst = [g, q0]
	print("KM jyrkin kohta reitillä %.2f (%.0f°) kohdassa %s" % [worst[0], rad_to_deg(atan(worst[0])), worst[1].round()])
	var wq: Vector2 = worst[1]
	var prof := []
	for j in range(-6, 7):
		var dd: Vector2 = (route[mini(route.size() - 1, 21)] - route[19]).normalized()
		var q := wq + dd * j
		prof.append("%.1f" % k.h(q.x, q.y))
	print("KM profiili ±6 m: ", ", ".join(prof))
	var r1: Dictionary = await _drive(k, mp, route, "katu")
	var dt := Vector2(mp.position.x, mp.position.z).distance_to(tori)
	print("KM torilla: %.0f s, %.1f km/h huippu, osumia %d, jumi %s, torin keskeltä %.0f m, katu '%s', pinta %d" % [r1.t, r1.peak * 3.6,
		r1.bumps, r1.stuck, dt, k.street_name(mp.global_position), k.drive_code(mp.position)])
	if dt > 45.0 or k.drive_code(mp.position) != k._vc.ROAD:
		print("TESTI VIKA mopo ei päässyt torille (%.0f m torin keskeltä)" % dt)
	await _frames(20)
	await _shot("tori")
	var park := Vector2(k.mopo_park.x, k.mopo_park.z)
	var back: PackedVector2Array = k.street_route(Vector2(mp.position.x, mp.position.z), park)
	back.append(park)
	var r2: Dictionary = await _drive(k, mp, back, "")
	var dp := Vector2(mp.position.x, mp.position.z).distance_to(park)
	print("KM takaisin: %.0f s, huippu %.1f km/h, osumia %d, jumi %s, parkista %.1f m" % [r2.t, r2.peak * 3.6, r2.bumps, r2.stuck, dp])
	if dp > 15.0:
		print("TESTI VIKA mopo ei palannut aseman eteen (%.1f m)" % dp)
	if r1.bumps + r2.bumps > 0:
		print("TESTI VIKA mopo osui taloon tai esteeseen %d kertaa" % (r1.bumps + r2.bumps))
	if r1.stuck or r2.stuck:
		print("TESTI VIKA mopo jäi jumiin")
	get_tree().process_frame.disconnect(_tick)
	var ts: Array = _times.duplicate()
	ts.sort()
	var sum := 0.0
	for x: float in ts:
		sum += x
	if ts.size() > 0:
		print("KM ruutuaika ajossa: %d ruutua, ka %.1f ms, 95 %% %.1f ms, huonoin %.1f ms" % [ts.size(), sum / ts.size(),
			ts[int(ts.size() * 0.95)], ts[ts.size() - 1]])
	await _shot("takaisin")
	await _press("mount")
	await _frames(10)
	print("KM jalan: selässä %s, kävelijä näkyy %s, ohjaus %s, kävelijä %s" % [k.riding, w.visible, w.controls_enabled, w.position.round()])
	if k.riding or not w.visible or not w.controls_enabled:
		print("TESTI VIKA mopon selästä ei päässyt pois")
	await _frames(40)
	print("KM jalan maassa %s, y %.2f, maa %.2f" % [w.is_on_floor(), w.position.y, k.h(w.position.x, w.position.z)])
	if not w.is_on_floor():
		print("TESTI VIKA kävelijä ei laskeutunut maahan mopon vierestä")
	await _shot("jalan")
	await _vihjeet(k, mp, w)
	print("KM valmis")


## Vihjeet (V-623): kaatumisen jälkeen "Mopon selkään" vasta, kun kuski on noussut ja F toimii, ja tehtaan kiinni olevalla
## portilla mopon vihje näkyy portin vihjeen sijasta, kun mopo on vieressä.
func _vihjeet(k: Node3D, mp: CharacterBody3D, w: CharacterBody3D) -> void:
	await _press("mount")
	await _frames(5)
	if not k.riding:
		print("TESTI VIKA mopon selkään ei päästy ennen kaatumista")
		return
	k._mopo_fall("ditch")
	await _frames(3)
	var aikaisin := 0
	var maassa := 0
	for i in 900:
		if not w.is_stunned():
			break
		maassa += 1
		if k.hint.contains("Mopon selkään"):
			aikaisin += 1
		await get_tree().process_frame
	await _frames(6)
	print("KM kaatuminen: maassa %d ruutua, vihje liian aikaisin %d ruudussa, sitten '%s'" % [maassa, aikaisin, k.hint])
	if maassa == 0 or aikaisin > 0 or not k.hint.contains("Mopon selkään"):
		print("TESTI VIKA mopon vihje kaatumisen jälkeen")
	await _press("mount")
	await _frames(5)
	if not k.riding:
		print("TESTI VIKA vihjeen näkyessä F ei vienyt mopon selkään")
	else:
		await _press("mount")
		await _frames(5)
	# Tehtaan portti illalla: työnjohtaja ei ole paikalla.
	main.clock_min = 20.0 * 60.0
	var g: Vector2 = main.rikos_osa("paperitehdas").portti_xz()
	var paikka := g + (Vector2(k.TORI) - g).normalized() * 5.0
	mp.position = Vector3(paikka.x, k.h(paikka.x, paikka.y) + 0.3, paikka.y)
	for r: Array in [[1.2, "Mopon selkään", "portilla mopon vihje jää portin vihjeen alle"], [3.2, "portti on kiinni", "portin vihje puuttuu"]]:
		w.position = mp.position + mp.transform.basis.x * float(r[0]) + Vector3(0, 0.2, 0)
		w.velocity = Vector3.ZERO
		await _frames(20)
		print("KM portilla %.1f m mopolta: '%s'" % [r[0], main._hint.text])
		if not main._hint.text.contains(r[1]):
			print("TESTI VIKA " + r[2])


## Autopilotti reittipisteitä pitkin (5 m:n päästä seuraavaan), enintään 33 km/h suoralla ja 15 km/h mutkassa.
## Sivuttainen osuma (normaali vaakatasossa, ei maaston törmäyskerros 16) lasketaan törmäykseksi.
func _drive(k: Node3D, mp: CharacterBody3D, pts: PackedVector2Array, shot_tag: String) -> Dictionary:
	var i := 0
	var bumps := 0
	var t := 0.0
	var peak := 0.0
	var still := 0.0
	var stuck := false
	var shot_i := pts.size() * 2 / 5
	var shot_done := shot_tag == ""
	var last_bump := -10.0
	while i < pts.size() and t < 300.0:
		var p := Vector2(mp.position.x, mp.position.z)
		if p.distance_to(pts[i]) < 5.0:
			i += 1
			continue
		var d := (pts[i] - p).normalized()
		var err := wrapf(atan2(-d.x, -d.y) - mp.rotation.y, -PI, PI)
		var vmax := 9.0 if absf(err) < 0.35 else 4.0
		var thr := 1.0 if mp.speed < vmax else (-1.0 if mp.speed > vmax + 2.0 else 0.0)
		mp.autopilot = Vector2(thr, clampf(err * 2.5, -1.0, 1.0))
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		peak = maxf(peak, mp.speed)
		for c in mp.get_slide_collision_count():
			var col := mp.get_slide_collision(c)
			var body := col.get_collider() as CollisionObject3D
			if absf(col.get_normal().y) < 0.5 and body != null and (body.collision_layer & 16) == 0 and t - last_bump > 0.5:
				bumps += 1
				last_bump = t
				print("KM osuma %s kohdassa %s (%s)" % [body.name, mp.position.round(), body.get_parent().name if body.get_parent() else ""])
		still = still + dt if absf(mp.speed) < 0.5 else 0.0
		if still > 8.0:
			stuck = true
			print("KM jumi kohdassa %s, piste %d/%d" % [mp.position.round(), i, pts.size()])
			var f := -mp.transform.basis.z
			print("KM   lattialla %s seinä %s normaali %s, sillalla %s, maa %.2f, ajettava edessä %s, autopilotti %s" % [mp.is_on_floor(),
				mp.is_on_wall(), mp.get_floor_normal(), k.on_bridge(mp.position), k.h(mp.position.x, mp.position.z),
				k.drivable(mp.position.x + f.x * 1.5, mp.position.z + f.z * 1.5), mp.autopilot])
			for c in mp.get_slide_collision_count():
				var col := mp.get_slide_collision(c)
				var ob := col.get_collider() as CollisionObject3D
				print("KM   osuma %s kerros %d normaali %s kohta %s" % [ob.name if ob else "?", ob.collision_layer if ob else -1,
					col.get_normal(), col.get_position()])
			break
		if not shot_done and i >= shot_i:
			shot_done = true
			await _shot(shot_tag)
	while absf(mp.speed) > 0.3 and not stuck:
		mp.autopilot = Vector2(-1.0, 0.0)
		await get_tree().physics_frame
	mp.autopilot = Vector2.INF
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	return {"t": t, "bumps": bumps, "peak": peak, "stuck": stuck}
