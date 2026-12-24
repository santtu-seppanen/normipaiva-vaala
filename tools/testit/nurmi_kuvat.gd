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
				var kasi: Vector3 = b.bone_position("hand" + lr)
				var d := Vector2(kasi.y - aisa.origin.y, kasi.z - aisa.origin.z).length()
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
