extends Node
## Kamera ei jää seinän, penkereen tai kokon taakse (V-750): mopo sataman rannassa, traktori Kaisuan ladossa ja kokko.
## Ajo: aja.sh scene kamerat. Kuvat jokaisesta; mitataan kameran etäisyys ja vapaa näköyhteys ajoneuvoon.

const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KAMERAT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png"))


func run() -> void:
	while main.cutscene.busy or main.state != "ulkona":
		await get_tree().process_frame
	main.mokki.ensure_built()
	main.clock_min = 12.0 * 60.0
	main._start_mopo()
	var mt: Node3D = main.mopo_trip
	mt.set_world("vaala")
	var vl: Node3D = mt.vaala
	await _satama(mt, vl)
	await _kokko(mt, vl)
	await _traktori(mt)
	print("KAMERAT valmis, vikoja %d" % vikoja)


func _satama(mt: Node3D, vl: Node3D) -> void:
	var mp: CharacterBody3D = mt.mopo
	var i := 0
	for p: Vector3 in [vl.satama_door - Vector3(vl.satama_dir.x, 0, vl.satama_dir.y) * 3.0, vl.satama_park]:
		for k in 2:
			mp.position = Vector3(p.x, vl.h(p.x, p.z) + 0.6, p.z)
			mp.rotation.y = atan2(-vl.satama_dir.x, -vl.satama_dir.y) + PI * k
			mp.speed = 0.0
			mp.velocity = Vector3.ZERO
			CamCtl.yaw = 0.0
			CamCtl.pitch = -0.12
			mp._cam_ready = false
			await _ruudut(40)
			var c: Vector3 = mp._cam.global_position
			var maa: float = vl.h(vl.to_local(c).x, vl.to_local(c).z)
			var lc: Vector3 = vl.to_local(c)
			print("KAMERAT satama %d: mopo %s, kamera %.1f m, kameran korkeus maasta %.2f m" % [i, mp.position, c.distance_to(mp.global_position), lc.y - maa])
			_ok(lc.y - maa > 0.4 and c.distance_to(mp.global_position) > 2.5, "satama %d: kamera maan päällä ja mopo näkyy" % i)
			await _kuva("satama_%d" % i)
			i += 1


func _kokko(mt: Node3D, vl: Node3D) -> void:
	main._mopo_dismount()
	while not main._juhannus():
		main.day += 1
	main.clock_min = main.KOKKO_AIKA.x + 20.0
	var w: CharacterBody3D = main.walker_out
	var alin := INF
	var ylin := -INF
	for k in 16:
		var u := Vector2.from_angle(TAU * k / 16.0) * 1.6
		var y: float = vl.h(vl.kokko_pos.x + u.x, vl.kokko_pos.z + u.y)
		alin = minf(alin, y)
		ylin = maxf(ylin, y)
	var puita: int = vl.forest.trunks_near(vl.to_global(vl.kokko_pos), 2.5).size()
	print("KAMERAT kokko %s, maan ero tolppien alla %.2f m, puita alle 2,5 m %d" % [vl.kokko_pos.round(), ylin - alin, puita])
	_ok(ylin - alin < 0.6 and puita == 0, "kokko on tasaisella maalla eikä puiden sisällä")
	w.global_position = mt.to_global(vl.kokko_pos + Vector3(2.4, 1.0, 1.6))
	await _ruudut(60)
	var ck := Camera3D.new()
	ck.fov = 60.0
	main.add_child(ck)
	for k in 2:
		var kk: Vector3 = vl.to_global(vl.kokko_pos)
		ck.look_at_from_position(kk + [Vector3(8.5, 3.0, 5.5), Vector3(-7.0, 9.0, 9.0)][k], kk + Vector3(0, 1.2, 0))
		ck.current = true
		await _kuva("kokko_yleis_%d" % k)
	ck.queue_free()
	for k in 3:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 3.0 + 0.4)
		var p: Vector3 = vl.kokko_pos + d * 3.0
		p.y = vl.h(p.x, p.z) + 0.3
		w.global_position = mt.to_global(p)
		w.rotation.y = atan2(-d.x, -d.z)  # selkä kokkoon: kamera on kokon puolella
		CamCtl.yaw = 0.0
		CamCtl.pitch = -0.12
		w._cam_ready = false
		await _ruudut(60)
		var c: Vector3 = vl.to_local(w._cam.global_position)
		var r := Vector2(c.x - vl.kokko_pos.x, c.z - vl.kokko_pos.z).length()
		_ok(r > 1.45, "kokko %d: kamera kokon ulkopuolella (%.1f m keskeltä)" % [k, r])
		await _kuva("kokko_%d" % k)


func _traktori(mt: Node3D) -> void:
	mt.set_world("neittava")
	var ks: Node3D = main.mokki.kaisua
	var n := 0
	while not ks.built and n < 900:
		main.player.global_position = ks.global_position + Vector3(0, 200, 0) if n == 0 else main.player.global_position
		await get_tree().process_frame
		n += 1
	_ok(ks.built, "Kaisuan tila on rakennettu")
	if not ks.built:
		return
	var lr: Node3D = ks._lato.root
	var ovi: Vector3 = ks._lato.door
	main._kaisua_mount(ks.traktori)
	ks.traktori.set_driven(true)
	for k: Array in [[-7.5, PI], [2.6, 0.0], [2.6, PI]]:  # pihalla ovea kohti, ladossa keula ulos ja keula sisään
		var z: float = k[0]
		var p: Vector3 = lr.transform * (ovi + Vector3(0, 0, z))
		p.y = ks._gy(p.x, p.z) + 0.05
		ks.traktori.position = p
		ks.traktori.rotation.y = lr.rotation.y + float(k[1])
		ks.traktori.speed = 0.0
		ks.traktori.velocity = Vector3.ZERO
		CamCtl.yaw = 0.0
		CamCtl.pitch = -0.12
		ks.traktori._cam_ready = false
		await _ruudut(50)
		var c: Vector3 = ks.traktori._cam.global_position
		var d: float = c.distance_to(ks.traktori.global_position)
		_ok(d > 3.6, "traktori ovesta %.1f m: kamera %.1f m päässä" % [z, d])
		await _kuva("traktori_%d_%d" % [roundi(z), roundi(float(k[1]))])
