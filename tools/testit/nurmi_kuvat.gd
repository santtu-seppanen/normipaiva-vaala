extends Node
## Santun leikkuri oikealla mökin nurmikolla (V-635): pelaaja työntää sitä kahdeksaan suuntaan nurmikon eri kohdissa. Mittaa aisan
## korkeuden pelaajan jaloista ja käden etäisyyden aisan akselista (ote irti yli 0,14 m) ja kuvaa. Ajo: aja.sh scene nurmi_kuvat.

var main
var shot_dir := ""
var vikoja := 0


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.mokki.ensure_built()
	main.clock_min = 13.0 * 60.0
	main._ensure_mokki_lawn()
	var l: Node3D = main.mokki_lawn
	var w: Node3D = main.walker_out
	main._start_mowing(l)
	w.controls_enabled = false
	main.set_process(false)  # ei leikkuuta eikä pysäytystä: vain asento
	var cam := Camera3D.new()
	cam.fov = 45.0
	main.add_child(cam)
	cam.current = true
	var nahty := [INF, -INF]
	var pahin := 0.0
	var n := 0
	# Ote valmistuu työnnön alussa muutamassa ruudussa (sormien sovitus on jaettu ruuduille): odotetaan se ennen mittausta.
	var alku: Vector2 = l.to_world(Vector2.ZERO)
	w.global_position = Vector3(alku.x, l._gh(alku.x, alku.y) + 0.02, alku.y)
	var ruutuja := 0
	while ruutuja < 60:
		l.push_mower(w)
		await get_tree().process_frame
		ruutuja += 1
		if maxf(_irti(w, l, "_l"), _irti(w, l, "_r")) <= 0.14:
			break
	print("NURMI ote valmis %d ruudussa" % ruutuja)
	if ruutuja > 10:
		vikoja += 1
		print("TESTI VIKA nurmi: ote valmistui vasta %d ruudussa" % ruutuja)
	for u: Vector2 in [Vector2(0, 0), Vector2(-0.35, -0.35), Vector2(0.35, 0.35), Vector2(-0.35, 0.35), Vector2(0.35, -0.35)]:
		var p: Vector2 = l.to_world(u * l.rect.size)
		for k in 8:
			w.global_position = Vector3(p.x, l._gh(p.x, p.y) + 0.02, p.y)
			w.rotation.y = k * TAU / 8.0
			l.push_mower(w)
			for i in 3:
				await get_tree().process_frame
			l.push_mower(w)
			await get_tree().process_frame
			var b: Node3D = w._body
			var aisa: Transform3D = b.global_transform.affine_inverse() * (l._kahva.global_transform)
			nahty = [minf(nahty[0], aisa.origin.y), maxf(nahty[1], aisa.origin.y)]
			for lr: String in ["_l", "_r"]:
				var d := _irti(w, l, lr)
				pahin = maxf(pahin, d)
				if d > 0.14:
					vikoja += 1
					print("TESTI VIKA nurmi %s suunta %d: käsi%s irti aisasta %.2f m (aisa %.2f m)" % [u, k, lr, d, aisa.origin.y])
			if k % 4 == 0 and shot_dir != "":
				var c: Vector3 = w.global_position + Vector3(0, 0.9, 0)
				cam.look_at_from_position(c + w.global_basis * Vector3(2.4, 0.6, -1.6), c + w.global_basis * Vector3(0, -0.1, -0.5), Vector3.UP)
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("nurmi_%d.png" % n))
				n += 1
	print("NURMI aisa %.2f–%.2f m jaloista, käsi enintään %.3f m aisasta" % [nahty[0], nahty[1], pahin])
	main.set_process(true)
	main._stop_mowing()
	await _piha(cam)


## Pihan yksityiskohdat (V-650): savusaunan ovi aukeaa oviaukolle tultaessa, kesäkeittiön tolpat katon alla ja tervahaudan kyltti.
func _piha(cam: Camera3D) -> void:
	var m: Node3D = main.mokki
	var w: Node3D = main.walker_out
	var sauna: Node3D = m._sauna_body
	w.controls_enabled = false
	for koh: Array in [[3.6, "kiinni"], [1.2, "auki"], [-0.3, "sisalla"]]:
		w.global_position = sauna.to_global(Vector3(m.SAUNA_DOOR_X, 0.35, m.SAUNA_SIZE.y / 2.0 + koh[0]))
		w.velocity = Vector3.ZERO
		await get_tree().create_timer(0.9).timeout
		var kulma: float = m._sauna_door.rotation.y
		var auki: bool = kulma > 1.5
		if auki != (koh[1] != "kiinni"):
			vikoja += 1
			print("TESTI VIKA savusaunan ovi %s: kulma %.2f" % [koh[1], kulma])
		cam.current = true
		cam.look_at_from_position(sauna.to_global(Vector3(-2.4, 2.0, 5.2)), sauna.to_global(Vector3(-0.6, 0.9, 1.5)), Vector3.UP)
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("ovi_%s.png" % koh[1]))
	var katos: Vector3 = m.gpos(m.KITCHEN_LOCAL + Vector3(-0.2, 0, 2.0))
	cam.look_at_from_position(katos + m.global_basis * Vector3(3.2, 3.1, 4.6), katos + Vector3(0, 1.6, 0), Vector3.UP)
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("keittio.png"))
	for n: Node in m.find_children("*", "Label3D", true, false):
		if (n as Label3D).text == "TERVAHAUTA":
			var p: Vector3 = (n as Node3D).global_position
			for s: float in [1.0, -1.0]:
				cam.look_at_from_position(p + (n as Node3D).global_basis.z.normalized() * 2.2 * s + Vector3(0.3, 0.3, 0), p - Vector3(0, 0.3, 0), Vector3.UP)
				await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join("kyltti_%s.png" % ("a" if s > 0.0 else "b")))
			break


## Käden etäisyys aisan akselista (m).
func _irti(w: Node3D, l: Node3D, lr: String) -> float:
	var b: Node3D = w._body
	var aisa: Vector3 = b.global_transform.affine_inverse() * (l._kahva as Node3D).global_position
	var kasi: Vector3 = b.bone_position("hand" + lr)
	return Vector2(kasi.y - aisa.y, kasi.z - aisa.z).length()
