extends Node
## Vili Neittävän teillä (scripts/vili.gd, rikos/vili.gd). Ajo: aja.sh scene vili
## Tarkistaa: tieverkko, ajo pysyy tiellä ja maan pinnassa, pysähtyminen pelaajan kohdalle, puhe ja muiden hahmojen jutut.
## Kuvat: sivulta, takaa, keulii, puhe.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	print(("VILI OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _kuva(suffix: String, pos: Vector3, look: Vector3, fov := 45.0) -> void:
	var tc := Camera3D.new()
	main.add_child(tc)
	tc.global_position = pos
	tc.look_at(look, Vector3.UP)
	tc.fov = fov
	tc.current = true
	await get_tree().process_frame
	await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_vili_" + suffix + ".png"))
	tc.queue_free()


## Lyhin matka tieverkon väliin (vaaka).
func _tielta(v: Node3D) -> float:
	var p := Vector2(v.global_position.x, v.global_position.z)
	var paras := INF
	for i in v._nodes.size():
		var a := Vector2(v._nodes[i].x, v._nodes[i].z)
		if a.distance_to(p) > 40.0:
			continue
		for j: int in v._adj[i]:
			var b := Vector2(v._nodes[j].x, v._nodes[j].z)
			paras = minf(paras, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return paras


func run() -> void:
	main._hud.visible = false
	main.clock_min = 14.0 * 60.0
	main.mokki.ensure_built()  # piirtää Neittävän sivutiet (mokki.gd _build_shared_roads)
	main._start_mopo()
	await _frames(20)
	var o = main.rikos_osa("vili")
	_ok(o.mies != null, "Vili on Neittävällä")
	if o.mies == null:
		return
	var v: Node3D = o.mies
	o._cd = 9999.0
	var pit := 0.0
	for i in v._nodes.size():
		for j: int in v._adj[i]:
			pit += v._nodes[i].distance_to(v._nodes[j]) / 2.0
	print("VILI tieverkko %d solmua, %.1f km, risteyksiä %d" % [v._nodes.size(), pit / 1000.0,
		v._adj.filter(func(a: Array) -> bool: return a.size() > 2).size()])
	_ok(pit > 3000.0, "tieverkko yli 3 km")
	# Kulku 40 s: matka, etäisyys tieltä ja maan pinta.
	var pahin := 0.0
	var pahin_y := 0.0
	var matka := 0.0
	var ed := v.global_position
	var nv: Node3D = main.mopo_trip.neittava
	var maks := 0.0
	for i in 40 * 60:
		await get_tree().physics_frame
		matka += v.global_position.distance_to(ed)
		ed = v.global_position
		if i % 10 == 0:
			pahin = maxf(pahin, _tielta(v))
			var l := nv.to_local(v.global_position)
			pahin_y = maxf(pahin_y, absf(l.y - nv.h(l.x, l.z)))
		maks = maxf(maks, v.vauhti())
	print("VILI 40 s: matka %.0f m, tieltä enintään %.1f m, pinnasta %.2f m, huippu %.1f m/s" % [matka, pahin, pahin_y, maks])
	_ok(matka > 250.0, "Vili liikkuu")
	var ohi: Array = v._nodes.filter(func(p: Vector3) -> bool: return not nv.drivable(nv.to_local(p).x, nv.to_local(p).z))
	_ok(ohi.size() < v._nodes.size() / 50, "solmut ajettavalla tiellä (%d ohi)" % ohi.size())
	_ok(pahin < 5.5, "Vili pysyy tiellä")
	_ok(pahin_y < 0.3, "Vili maan pinnassa")
	var lp := nv.to_local(v.global_position)
	print("VILI paikka (%.0f, %.1f, %.0f) koodi %d, tien nimi '%s', päätie %s" % [lp.x, lp.y, lp.z, nv.drive_code(lp), nv.north_road_name(lp), nv.nearest(lp)])
	await _kuva("ylhaalta", v.global_position + Vector3(0, 45, 12), v.global_position, 60.0)
	# Lähikuvat vauhdissa: kamera Vilin vieressä.
	var kam := func(p: Vector3) -> Vector3: return v.global_transform * p
	v._keula_cd = 99.0
	for k: Array in [["sivulta", Vector3(3.4, 1.2, 0.2)], ["edesta", Vector3(1.6, 1.4, -3.2)], ["takaa", Vector3(-1.6, 1.6, 3.4)]]:
		var c := Camera3D.new()
		v._malli_n.add_child(c)
		c.position = k[1]
		c.look_at(v.global_transform * Vector3(0, 0.95, 0), Vector3.UP)
		c.current = true
		await _frames(50)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--shot="):
				await Ruutu.kuva(self, a.substr(7).replace(".png", "_vili_%s.png" % k[0]))
		c.queue_free()
	v.keuli(3.0)
	await _kuva("0", kam.call(Vector3(4.0, 1.3, -6.0)), v.global_position)
	await _frames(20)
	await _kuva("keulii", kam.call(Vector3(5.0, 1.3, -14.0)), kam.call(Vector3(0, 0.9, -8.0)), 60.0)
	# Pysähtyy pelaajan kohdalle: mopo tien reunaan 30 m Vilin eteen.
	var mp: Node3D = main.mopo_trip.mopo
	mp.speed = 0.0
	var s: int = v._cur
	var kohta: Vector3 = v._nodes[s]
	v.setup_graph(v._nodes, v._adj, s, v._fast)
	var eteen: Vector3 = (v._nodes[v._cur] - v._nodes[s]).normalized()
	v.global_position = kohta
	v.look_at(kohta + eteen, Vector3.UP)
	mp.global_position = kohta + eteen * 30.0 + eteen.cross(Vector3.UP) * 3.4 + Vector3(0, 0.4, 0)
	o._cd = 0.0
	var pysahtyi := false
	for i in 8 * 60:
		await get_tree().physics_frame
		mp.speed = 0.0
		if v.seis and i > 30 and v.vauhti() < 0.1:
			pysahtyi = true
			break
	var d := v.global_position.distance_to(mp.global_position)
	print("VILI pysähdys: tila %s, alue %s, aktiivinen %s, pelaaja mopo %s, cd %.1f, seis %s, v %.1f" % [main.state, main.mopo_trip.alue,
		main.mopo_trip.active, main.player == mp, o._cd, v.seis, v.vauhti()])
	_ok(pysahtyi and d < 7.0, "pysähtyi pelaajan lähelle (%.1f m)" % d)
	main._hud.visible = true
	mp.activate_camera()
	main._talk_open("vili", v.kuski)
	await _frames(20)
	_ok(main._talk_who == "vili" and main._talk_box.is_open(), "puhe aukeaa")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await Ruutu.kuva(self, a.substr(7).replace(".png", "_vili_puhe.png"))
	main._talk_choose("vili_santtu")
	_ok("isoveli" in main._talk_box._line, "Santtu on isoveli")
	main._talk_choose("vili_keuli")
	await _frames(5)
	_ok(not v.seis and not main._talk_box.is_open(), "jatkaa matkaa keulien")
	# Muut hahmot: jokaisella MUUT-avaimella on puhuja.
	var puuttuu: Array = o.MUUT.keys().filter(func(w: String) -> bool: return not main.TALKERS.has(w))
	_ok(puuttuu.is_empty(), "juttujen puhujat ovat olemassa %s" % [puuttuu])
	var op := []
	o.options("isanta_kaisua", op)
	_ok(op.size() == 1 and op[0].id == "vili_kuka", "isäntä kertoo pojastaan")
	print("VILI %d vikaa" % vikoja if vikoja > 0 else "VILI kaikki kunnossa")
