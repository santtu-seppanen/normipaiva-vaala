extends Node
## Vaalan reitin vyöhyke (vaala.gd VAALA_RAJA_M = 150 m): rakennusten karsinta, route_dist (oikea vs raaka silmukka),
## suojatut talot, pehmeä seinä (reach_clamp) jalan ja mopolla, ilmoituksen toistuminen (8 s) ja kuvat.
## tools/testit/aja.sh tscn tools/testit/vaala_raja.tscn
var out := "user://vaala_raja"
var main: Node3D
var vl: Node3D
var mt: Node3D
var cam: Camera3D
var _blocked := 0
var _edges: Array = []
const RAJA := 150.05
var _bfs_n := 0  # _dry_path: viimeisen epäonnistuneen haun solut


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	load("res://scripts/main.gd").skip_menu = true
	main = load("res://main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _vika(t: String) -> void:
	print("TESTI VIKA " + t)


func _shot(tag: String, from: Vector3, to: Vector3, ui := false) -> void:
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = ui
	cam.look_at_from_position(vl.to_global(from), vl.to_global(to), Vector3.UP)
	cam.current = true
	for i in 6:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out + "/%s.png" % tag)


func _g(c: Vector2, up := 0.0) -> Vector3:
	return Vector3(c.x, vl.h(c.x, c.y) + up, c.y)


## Raaka etäisyys kaikkiin jänteisiin (vertailu route_dist:lle).
func _brute(p: Vector2) -> float:
	var best := INF
	for k: Vector2i in vl._route_grid:
		var sg: Array = vl._route_grid[k]
		for i in range(0, sg.size(), 2):
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, sg[i], sg[i + 1])))
	return best


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	while main.get("mokki") == null and Time.get_ticks_msec() - t0 < 400000:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	main.clock_min = 12 * 60
	# Häiriöt pois: päivä seisoo, ei kiinnijääntiä.
	main.set_process_unhandled_input(false)
	var tl := Time.get_ticks_msec()
	main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	print("LATAUS Vaala %d ms" % (Time.get_ticks_msec() - tl))
	mt = main.mopo_trip
	vl = mt.vaala
	mt.set_world("vaala")  # kaksi karttaa: reitin vyöhyke koskee Vaalan karttaa (Neittävällä raja on oikean alueen reuna)
	mt.reach_blocked.connect(func() -> void: _blocked += 1)
	for car in mt._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	cam = Camera3D.new()
	cam.far = 3000.0
	cam.fov = 60.0
	vl.add_child(cam)
	_buildings()
	_dist_check()
	await _walk()
	await _mopo()
	await _shots()
	print("TESTI valmis")
	get_tree().quit()


func _buildings() -> void:
	var cs: Dictionary = vl.cull_stats
	print("KARSINTA %s" % cs)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(vl.TIE))
	var named := 0
	var named_left := 0
	var left_ids := {}
	for bd in vl.data.buildings:
		left_ids[int(bd.id)] = true
	for bd in raw.buildings:
		if str(bd.name) != "":
			named += 1
			if left_ids.has(int(bd.id)):
				named_left += 1
	print("NIMETYT talot %d, jäljellä %d" % [named, named_left])
	if left_ids.size() != cs.jalkeen:
		_vika("data.buildings %d != karsinnan jälkeen %d" % [left_ids.size(), cs.jalkeen])
	if not left_ids.has(vl.KATJA_ID):
		_vika("Katjan talo poistui")
	var far := 0
	for bd in vl.data.buildings:
		var pts := PackedVector2Array()
		for q in bd.pts:
			pts.append(Vector2(q[0], q[1]))
		var dmin := INF
		var c := Vector2.ZERO
		for q in pts:
			c += q
			dmin = minf(dmin, vl.route_dist(q, true))
		dmin = minf(dmin, vl.route_dist(c / maxi(pts.size(), 1), true))
		if dmin > RAJA and not vl._cull_protected(bd, int(bd.id), pts):
			far += 1
	print("EI-SUOJATTUJA yli rajan: %d" % far)
	if far > 0:
		_vika("ei-suojattuja taloja yli %.0f m ydinreitistä: %d" % [vl.VAALA_RAJA_M, far])
	print("RAKENNETUT talot (törmäyspohjat): %d" % vl._bld_polys.size())


func _dist_check() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := 0
	for i in 40:
		var m: Array = vl.road[rng.randi_range(0, vl.road.size() - 1)]
		var p := Vector2(m[0], m[2]) + Vector2(rng.randf_range(-400, 400), rng.randf_range(-400, 400))
		var a: float = vl.route_dist(p)
		var b := _brute(p)
		if absf(a - b) > 0.01:
			bad += 1
		for m2: float in [5.0, 60.0, 150.0]:  # rajattu haku antaa saman vastauksen kuin täysi
			if vl.route_lahella(p, m2) != (a < m2):
				bad += 1
	print("ROUTE_DIST vs raaka: eroja %d / 40" % bad)
	if bad > 0:
		_vika("route_dist poikkeaa raa'asta silmukasta %d/40" % bad)
	var dbad := 0
	for d: Dictionary in vl.doors:
		if vl.route_dist(Vector2(d.pos.x, d.pos.z)) > RAJA:
			dbad += 1
			print("  ovi reitin ulkopuolella: %s %s %.1f m" % [d.id, d.pos, vl.route_dist(Vector2(d.pos.x, d.pos.z))])
	print("OVET yli rajan reitistä: %d / %d" % [dbad, vl.doors.size()])
	if dbad > 0:
		_vika("ovia reitin ulkopuolella %d" % dbad)
	var q: Vector2 = vl._mokki_c()
	if vl.route_dist(q) > 1.0:
		_vika("mökki ei reitillä")
	var t := Time.get_ticks_usec()
	for i in 200:
		vl.reach_clamp(Vector3(rng.randf_range(0, 1000), 130, rng.randf_range(-1000, 0)))
	print("reach_clamp %.3f ms/kutsu (satunnainen)" % ((Time.get_ticks_usec() - t) / 200000.0))


func _walk() -> void:
	main._mopo_dismount()
	var w: CharacterBody3D = mt.on_foot
	if w == null:
		_vika("ei jalkaa")
		return
	var starts: Array = []
	var paths := {}  # 1:1: lähtö -> polku (PackedVector2Array) kuivaa maata pitkin vyöhykkeen ulkopuolelle (_dry_path)
	var n: int = vl.road.size()
	# Vaalan kartan alueelta (lavan risteyksestä itään; mökki ja Neittävä ovat toisella kartalla).
	if not vl.yksi:
		for k in [0.64, 0.7, 0.8]:
			var m: Array = vl.road[int(n * k)]
			starts.append(Vector2(m[0], m[2]))
	else:
		# 1:1-Vaalassa päätien varrella on jokea, järveä ja tiheä katuverkko: suoraa kuivaa linjaa vyöhykkeen yli ei
		# päätieltä löydy (V-10). Lähdöt päätieltä (joka 10. näyte, eri puolilta taajamaa) ja yksi sivutien päästä;
		# kävelijä kulkee 10 m ruudukon lyhintä kuivaa polkua (_dry_path) ulos ja jatkaa sen suuntaan rajalle asti.
		var main_c: Array[Vector2] = []
		for i in range(0, n, 10):
			main_c.append(Vector2(vl.road[i][0], vl.road[i][2]))
		var side_c: Array[Vector2] = []
		for r in vl.data.side_roads:
			if r.kind != "rail" and r.pts.size() >= 2:
				side_c.append(Vector2(r.pts[0][0], r.pts[0][1]))
				side_c.append(Vector2(r.pts[-1][0], r.pts[-1][1]))
		var grid_r := Rect2(vl._x0, vl._z0, vl._nx * vl._cell, vl._nz * vl._cell).grow(-300.0)
		var main_n := 0
		var tried: Array[Vector2] = []
		for pass_i in 2:
			var cands: Array[Vector2] = main_c if pass_i == 0 else side_c
			var want := 3 if pass_i == 0 else 1
			var found := 0
			var tries := 0
			for s0 in cands:
				if found >= want or tries >= 16:
					break
				if s0.distance_to(mt.raja_point()) < 150.0 or (s0 - mt.raja_point()).dot(mt.raja_dir()) > -20.0:
					continue  # paluuviivan takana (Neittävän puolelle vie mopolla välianimaatio, jalan raja_esto)
				if vl.route_dist(s0) > 5.0 or vl.wet(s0.x, s0.y, 0.3) or not grid_r.has_point(s0):
					continue
				if tried.any(func(o: Vector2) -> bool: return o.distance_to(s0) < 400.0):
					continue  # eri puolilta taajamaa
				tries += 1
				tried.append(s0)
				var pl := _dry_path(s0)
				print("JALAN ehdokas %s %s: %s" % ["päätie" if pass_i == 0 else "sivutie", s0.round(),
					"polku %d m" % roundi(_pl_len(pl)) if not pl.is_empty() else "ei kuivaa polkua ulos (%d solua)" % _bfs_n])
				if pl.is_empty():
					continue
				starts.append(s0)
				paths[s0] = pl
				found += 1
			if pass_i == 0:
				main_n = found
		print("JALAN lähdöt päätieltä %d, sivutien päistä %d" % [main_n, starts.size() - main_n])
		if main_n < 2:
			_vika("päätieltä löytyi kävelylähtöjä %d (odotus vähintään 2)" % main_n)
	starts.append(Vector2(vl.data.lava.x, vl.data.lava.z))
	var ang := 0.3
	for s: Vector2 in starts:
		var pl: PackedVector2Array = paths.get(s, PackedVector2Array())
		if pl.is_empty():
			# suunta, jossa 260 m päässä ollaan selvästi vyöhykkeen ulkopuolella (ja kuivalla)
			for k in 24:
				ang = 0.3 + k * TAU / 24.0 + s.x * 0.001
				var far := s + Vector2.from_angle(ang) * 260.0
				# ei paluuviivan yli (Neittävän puolelle vie mopolla välianimaatio, jalan raja_esto)
				var west: bool = (far - mt.raja_point()).dot(mt.raja_dir()) > -20.0
				# Koko linja kuivaa (1:1-Vaalassa joki ja järvi ovat lähellä: vesi pysäyttää kävelijän ennen vyöhykkeen rajaa).
				var dry := true
				for t in range(10, 261, 10):
					var q := s + Vector2.from_angle(ang) * float(t)
					if vl.wet(q.x, q.y, 0.3):
						dry = false
						break
				if vl.route_dist(far) > 170.0 and dry and not west:
					break
			pl = PackedVector2Array([s, s + Vector2.from_angle(ang) * 260.0])
		# Kävelyreitti 0,7 m askelin; polun jälkeen samaan suuntaan rajalle asti.
		var walk := _resample(pl, 0.7)
		var dir: Vector2 = (pl[-1] - pl[-2]).normalized()
		ang = dir.angle()
		var maxd := 0.0
		mt._reach_msg_t = 0.0
		_blocked = 0
		var dt := 0.1
		var steps := 0
		var pos := s
		# ulos asti
		while steps < 1500:
			pos = walk[steps] if steps < walk.size() else pos + dir * 0.7
			w.global_position = mt.to_global(_g(pos))
			mt._process(dt)
			var lp: Vector3 = mt.to_local(w.global_position)
			maxd = maxf(maxd, vl.route_dist(Vector2(lp.x, lp.z)))
			steps += 1
			if _blocked > 0:
				break
		if _blocked == 0:
			_vika("lähtö %s: raja ei tullut vastaan %d askeleella" % [s.round(), steps])
		var lp0: Vector3 = mt.to_local(w.global_position)
		var edge := Vector2(lp0.x, lp0.z)
		var blocked_at := steps
		_edges.append([edge, dir])
		# liuku: työnnetään koko ajan ulos + sivulle, 20 s
		var o: Vector2 = (edge - vl.route_nearest(edge)).normalized()
		var tvec := Vector2(-o.y, o.x)
		var moved := 0.0
		var tried := 0.0
		_blocked = 0
		mt._reach_msg_t = 0.0
		for i in 200:
			var before := Vector2(mt.to_local(w.global_position).x, mt.to_local(w.global_position).z)
			var np: Vector2 = before + o * 0.3 + tvec * 0.6
			w.global_position = mt.to_global(_g(np))
			mt._process(dt)
			var lp: Vector3 = mt.to_local(w.global_position)
			var after := Vector2(lp.x, lp.z)
			maxd = maxf(maxd, vl.route_dist(after))
			moved += (after - before).length()
			tried += 0.6
			o = (after - vl.route_nearest(after)).normalized() if after != vl.route_nearest(after) else o
			tvec = Vector2(-o.y, o.x)
		print("JALAN lähtö %s %s suunta %.0f°: raja saavutettu %d askeleella, suurin etäisyys %.2f, liuku %.0f / %.0f m, ilmoituksia 20 s: %d" % [
			s.round(), "polku %d m" % roundi(_pl_len(pl)) if paths.has(s) else "suora", rad_to_deg(ang), blocked_at, maxd, moved,
			tried, _blocked])
		if maxd > RAJA:
			_vika("jalan yli rajan: %.2f" % maxd)
		if moved < 0.5 * tried:
			_vika("liuku jumittaa: %.0f / %.0f" % [moved, tried])
		if _blocked < 2 or _blocked > 3:
			_vika("ilmoituksia 20 s aikana %d (odotus 2-3)" % _blocked)
	print("ILMOITUS main: teksti '%s' aika %.1f" % [main._msg.text, main._msg_time])


## 1:1: lyhin polku kuivaa maata pitkin (10 m ruudukko, 8 naapuria, enintään 800 m lähdöstä) lähimpään soluun, jonka
## reitin etäisyys on yli 170 m. Ei paluuviivan taakse eikä maastoruudukon reunalle. Tyhjä, jos ei löydy.
func _dry_path(s0: Vector2) -> PackedVector2Array:
	const C := 10.0
	const R := 80
	var rect := Rect2(vl._x0, vl._z0, vl._nx * vl._cell, vl._nz * vl._cell).grow(-100.0)
	var prev := {Vector2i.ZERO: Vector2i.ZERO}
	var q: Array[Vector2i] = [Vector2i.ZERO]
	var head := 0
	var nb := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
	while head < q.size():
		var c: Vector2i = q[head]
		head += 1
		for d: Vector2i in nb:
			var k: Vector2i = c + d
			if prev.has(k) or absi(k.x) > R or absi(k.y) > R:
				continue
			prev[k] = c
			var p := s0 + Vector2(k) * C
			var mid := s0 + (Vector2(k) + Vector2(c)) * 0.5 * C
			if not rect.has_point(p) or vl.wet(p.x, p.y, 0.3) or vl.wet(mid.x, mid.y, 0.3) \
					or (p - mt.raja_point()).dot(mt.raja_dir()) > -20.0:
				prev[k] = Vector2i(9999, 9999)  # este: ei laajenneta
				continue
			if vl.route_dist(p) > 170.0:
				var out := PackedVector2Array()
				var t := k
				while t != Vector2i.ZERO:
					out.append(s0 + Vector2(t) * C)
					t = prev[t]
				out.append(s0)
				out.reverse()
				return out
			q.append(k)
	_bfs_n = prev.size()
	return PackedVector2Array()


## Polku tasavälein (askel m), alku mukaan.
func _resample(pl: PackedVector2Array, step: float) -> PackedVector2Array:
	var out := PackedVector2Array([pl[0]])
	var carry := 0.0
	for i in range(1, pl.size()):
		var a := pl[i - 1]
		var seg := a.distance_to(pl[i])
		var t := step - carry
		while t <= seg:
			out.append(a.lerp(pl[i], t / seg))
			t += step
		carry = seg - (t - step)
	return out


func _pl_len(pl: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, pl.size()):
		l += pl[i - 1].distance_to(pl[i])
	return l


func _mopo() -> void:
	main._mopo_remount()
	var m: CharacterBody3D = mt.mopo
	var base: Array = vl.road[int(vl.road.size() * 0.75)]
	var p := Vector2(base[0], base[2])
	var bad := 0
	var tried := 0
	for a in [0.4, 1.9, 3.3, 5.0]:
		var q := p + Vector2.from_angle(a) * 420.0
		while vl.route_dist(q) < 170.0 and tried < 400:
			q = p + Vector2.from_angle(a + tried * 0.37) * (250.0 + tried * 5.0)
			tried += 1
		m.position = _g(q, 0.5)
		m.speed = 8.0
		mt._process(0.1)
		var d: float = vl.route_dist(Vector2(m.position.x, m.position.z))
		if d > RAJA:
			bad += 1
		print("MOPO spawn ulos -> etäisyys %.2f, nopeus %.1f" % [d, m.speed])
	if bad > 0:
		_vika("mopo jäi rajan ulkopuolelle %d" % bad)


func _fog(on: bool) -> void:
	var we := main.get_node_or_null("WorldEnvironment")
	if we != null:
		we.environment.fog_enabled = on


func _shots() -> void:
	if _edges.is_empty():
		_vika("ei reunapistettä kuviin")
		return
	var edge: Vector2 = _edges[0][0]
	var o: Vector2 = _edges[0][1]
	print("REUNAPISTE %s suunta %s" % [edge, o])
	var e := edge - o * 1.0
	var s := Vector2(vl.siitari.x, vl.siitari.y)
	_fog(false)
	await _shot("a_yla", _g(e - o * 150.0, 450.0), _g(e + o * 60.0))
	await _shot("d_reuna_yla", _g(e - o * 300.0, 140.0), _g(e + o * 100.0, 0.0))
	_fog(true)
	await _shot("b_reuna_ulos", _g(e, 1.7), _g(e + o * 100.0, 4.0))
	await _shot("c_reuna_sisaan", _g(e, 1.7), _g(e - o * 100.0, 4.0))
	# horisontti reunalta, korkeammalta (ei tyhjää näkyvissä?)
	await _shot("f_horisontti", _g(e, 30.0), _g(e + o * 400.0, 10.0))
	# ilmoitus ruudulla pelikameralla: jalan reunalla, viimeinen työntö ilmoituksen jälkeen
	main._mopo_remount()
	main._mopo_dismount()
	var w: CharacterBody3D = mt.on_foot
	mt._reach_msg_t = 0.0
	main._msg_time = 0.0
	main._msg.text = ""
	w.global_position = mt.to_global(_g(e + o * 6.0))
	mt._process(0.1)
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = true
	cam.current = false
	for i in 3:
		await get_tree().process_frame
	await load("res://tools/testit/ruutu.gd").kuva(self, out + "/e_ilmoitus.png")
	print("ILMOITUS ruudulla: '%s' %.1f s" % [main._msg.text, main._msg_time])
	if main._msg.text == "":
		_vika("ilmoitusta ei näy ruudulla")
