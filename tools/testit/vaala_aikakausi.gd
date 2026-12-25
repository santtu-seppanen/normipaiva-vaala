extends "res://tools/testit/vaala_katot.gd"
## Vaalan ja Neittävän talot pelin aikaan (noin 1990–2010, V-99): rekisterin ja kuvien mukaan palautetut talot rakentuvat
## eivätkä osu tiehen, toiseen taloon tai puihin, ja liian uudet talot puuttuvat. Kuvat muuttuneista paikoista ylhäältä.
## Ajo: tools/testit/aja.sh tscn tools/testit/vaala_aikakausi.tscn [--kartta=neittava] [--ei-kuvia]

## Ennen turhaan pudotetut (1996 kartalta puuttuvat, rekisterissä 1970–1998 tai kuvissa 2010–2012).
const PALAUTETUT := [534430533, -101534, -101506, -101539, -101518, -101722, 827476057, -101689, -101787, -101789, -101691, -101690,
	-101788, -101687, -101576, -101519]
const KUVAT := [["kerrostalo", 8122, -6010, 75], ["ylaasteen_vieri", 8010, -6276, 70], ["amis", 8780, -6142, 60],
	["uitto", 7585, -5525, 60], ["vaalantien_pohjoispuoli", 7835, -5400, 110], ["matala_halli", 8148, -6218, 65]]


func _aja() -> void:
	while _main.get("mokki") == null:
		await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	_main.clock_min = 13 * 60
	_main.set_process_unhandled_input(false)
	_main._start_mopo(false)
	for n in 5:
		await get_tree().process_frame
	_mt = _main.mopo_trip
	_vl = _mt.vaala if _kartta == "vaala" else _mt.neittava
	RenderingServer.render_loop_enabled = false  # ruutu piirretään vain kuvia varten
	get_viewport().disable_3d = true
	if _kartta == "vaala":
		await _mt.vaala_rakenna(func(_f: float) -> void: pass)
	_mt.set_world(_kartta)
	_puut_taloissa()
	var data_ids := {}
	for b: Dictionary in _vl.data.buildings:
		data_ids[int(b.id)] = b
	for id: int in _vl.MYOHEMMAT_IDS[_kartta]:
		if data_ids.has(id):
			_vika("liian uusi talo %d on kartalla" % id)
	if _kartta == "vaala":
		for id: int in PALAUTETUT + _vl.PURETUT.map(func(b: Dictionary) -> int: return int(b.id)) + [_vl.TALO_101]:
			_tarkista(id, data_ids)
		if not OS.get_cmdline_user_args().has("--ei-kuvia"):
			_cam = Camera3D.new()
			_cam.far = 3000.0
			_cam.fov = 45.0
			_main.add_child(_cam)
			for k: Array in KUVAT:
				var o := Vector3(k[1], _vl.h(k[1], k[2]), k[2])
				await _kuva(k[0], o + Vector3(0.35, 0.95, 0.65) * float(k[3]), o)
	else:
		# Mökin oma kartta ei saa tuoda samoja taloja takaisin (mokki.gd _build_neighbors).
		var M: GDScript = load("res://scripts/mokki.gd")
		for bd: Dictionary in M.map_data().buildings:
			if bd.id in M.MYOHEMMAT:
				var c := Vector2.ZERO
				for q: Vector2 in bd.poly:
					c += q / bd.poly.size()
				for n: Node in _main.mokki.get_children():
					if n is StaticBody3D and Vector2(n.position.x, n.position.z).distance_to(c) < 4.0:
						_vika("mökin kartta rakentaa liian uuden talon %s" % bd.id)
	print("AIKAKAUSI %s: %d taloa datassa, pois %d" % [_kartta, data_ids.size(), _vl.MYOHEMMAT_IDS[_kartta].size()])
	print("TESTI valmis, vikoja %d" % _vikoja)
	get_tree().quit(1 if _vikoja > 0 else 0)


## Kuten vaala_katot.gd, mutta mopo seisoo pysäytettynä lähimmällä tiellä: siirretty mopo kaatui joskus, jolloin peli
## vaihtoi kameran putoavaan kuljettajaan. Väärästä kamerasta otettu kuva otetaan uudelleen.
func _kuva(tag: String, mista: Vector3, minne: Vector3) -> void:
	for n in _main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var tie := minne
	var lahin := 1e9
	for r: Dictionary in _vl.data.side_roads:
		if str(r.get("hw", "")) in ["residential", "tertiary", "secondary", "unclassified", "service"]:
			for q: Array in r.pts:
				var d := Vector2(q[0], q[1]).distance_to(Vector2(minne.x, minne.z))
				if d < lahin and d > 20.0:
					lahin = d
					tie = Vector3(q[0], 0, q[1])
	_mt.mopo.global_position = _vl.to_global(Vector3(tie.x, _vl.h(tie.x, tie.z) + 0.6, tie.z))
	_mt.mopo.speed = 0.0
	_mt.mopo.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 20:
		await get_tree().physics_frame
	_mt._raja_kesken = true
	_mt.set_world(_kartta)
	_main._env.fog_enabled = false
	_cam.look_at_from_position(_vl.to_global(mista), _vl.to_global(minne), Vector3.UP)
	for yritys in 4:
		_cam.current = true
		await Ruutu.kuva(self, "%s/%s.png" % [_out, tag])
		if get_viewport().get_camera_3d() == _cam:
			break
		print("AIKAKAUSI %s: peli vaihtoi kameran %s, uusi kuva" % [tag, get_viewport().get_camera_3d().get_path()])
	print("AIKAKAUSI kuva %s" % tag)
	if get_viewport().get_camera_3d() != _cam:
		_vika("%s: kuva väärästä kamerasta" % tag)
	if not _vl.is_visible_in_tree():
		_vika("%s: kartta on piilossa" % tag)


func _vika(t: String) -> void:
	_vikoja += 1
	print("TESTI VIKA " + t)


func _tarkista(id: int, data_ids: Dictionary) -> void:
	if not data_ids.has(id):
		_vika("talo %d puuttuu datasta (rajattu pois reitiltä?)" % id)
		return
	var b: Dictionary = data_ids[id]
	var poly := PackedVector2Array()
	var c := Vector2.ZERO
	for q: Array in b.pts:
		poly.append(Vector2(q[0], q[1]))
		c += Vector2(q[0], q[1]) / b.pts.size()
	var omat: Array = _vl.fill_log.filter(func(e: Dictionary) -> bool: return int(e.id) == id)
	var ala := 0.0
	var muut := 0.0
	for p: PackedVector2Array in _vl._bld_polys:
		if p.size() < 3 or p[0].distance_to(c) > 90.0:
			continue
		var y := 0.0
		for s: PackedVector2Array in Geometry2D.intersect_polygons(p, poly):
			y += absf(_vl._poly_area(s))
		var oma := absf(_vl._poly_area(p))
		if y > oma * 0.6:
			ala += y
		elif y > 1.0:
			muut += y
	var kr := 1e9
	for r: Dictionary in _vl.data.side_roads:
		for k in r.pts.size() - 1:
			var a := Vector2(r.pts[k][0], r.pts[k][1])
			var e := Vector2(r.pts[k + 1][0], r.pts[k + 1][1])
			if a.distance_to(c) < 120.0 or e.distance_to(c) < 120.0:
				for i in 11:
					var q := a.lerp(e, i / 10.0)
					kr = minf(kr, 0.0 if Geometry2D.is_point_in_polygon(q, poly) else q.distance_to(c))
	print("AIKAKAUSI talo %d (%s %s) %d,%d: pohja %.0f m2, rakennettu %.0f m2, malli %s, muiden talojen kanssa %.0f m2, tie %.0f m keskeltä" % [id,
		b.kind, b.type, c.x, c.y, _ala(b), ala, omat.map(func(e: Dictionary) -> String: return str(e.get("tyyppi", "?"))), muut, kr])
	if ala < 4.0:
		_vika("talo %d ei rakentunut" % id)
	if kr == 0.0:
		_vika("tie tai polku kulkee talon %d läpi" % id)
	if muut > 3.0 and not id in [-900104, -900105]:  # koulun siivet limittyvät tarkoituksella
		_vika("talo %d on toisen talon sisällä %.0f m2" % [id, muut])
