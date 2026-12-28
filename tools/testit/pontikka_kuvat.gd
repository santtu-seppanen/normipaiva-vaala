extends Node
## Korpi-Kallen leiri oikealla paikallaan metsässä (korpikeittaja.gd, pontikkavehkeet.gd): osat näkyvän maan pinnassa, ei puita leirin sisällä,
## Kalle istuu pölkyllä ja maistelee, Vili hämmentää mäskiä kädet melassa, ja kantokeikan pino tien varressa. Kuva jokaisesta kohdasta.
## Ajo: aja.sh scene pontikka_kuvat [-- --vain=leiri,kalle,vili,pino]

const Asento := preload("res://tools/testit/asento.gd")
const Vehkeet := preload("res://scripts/pontikkavehkeet.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0
var _cam: Camera3D


func _ok(ehto: bool, t: String) -> void:
	print(("PONTIKKA OK " if ehto else "TESTI VIKA pontikka: ") + t)
	if not ehto:
		vikoja += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String, mista: Vector3, minne: Vector3, fov := 45.0) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(mista, minne)
	await _frames(3)
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png") if shot_dir != "" else "user://%s.png" % nimi)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		if a.begins_with("--vain="):
			vain = a.trim_prefix("--vain=").split(",")
	var m: Node3D = main.mokki
	m.ensure_built()
	main._ensure_mopo_trip()
	main.clock_min = 13.0 * 60.0
	main.walker_out.controls_enabled = false
	await _frames(20)
	_cam = Camera3D.new()
	_cam.near = 0.02
	main.add_child(_cam)
	_cam.current = true
	var k: Node3D = main.kalle
	var g := func(p: Vector3) -> Vector3: return k.to_global(p)
	main.walker_out.global_position = g.call(Vector3(0.6, 0.3, -5.5))
	await _frames(20)
	if vain.is_empty() or "leiri" in vain:
		var ala := INF
		var yla := -INF
		for n: Node3D in k._maassa:
			var l: Vector3 = m.to_local(n.global_position)
			var maa: float = m.ground_h(l.x, l.z)
			ala = minf(ala, maa)
			yla = maxf(yla, maa)
			if absf(l.y - maa - float(n.get_meta("y0"))) > 0.004:
				_ok(false, "%s on %.3f m irti maasta" % [n.name, l.y - maa - float(n.get_meta("y0"))])
		print("PONTIKKA maa vaihtelee leirissä %.3f m" % (yla - ala))
		var tippa := Vehkeet.tippa()
		for q: Array in [["tulisija", Vector3.ZERO], ["saavi", Vehkeet.SAAVI], ["pullo", Vector3(tippa.x, 0, tippa.z)]]:
			var l: Vector3 = m.to_local(g.call(q[1]))
			print("PONTIKKA %s: maa %+.3f m keittimen pohjasta" % [q[0], m.ground_h(l.x, l.z) - l.y])
		await _kuva("leiri_a", g.call(Vector3(0.7, 1.7, -4.6)), g.call(Vector3(-0.1, 0.6, -0.5)), 52.0)
		await _kuva("leiri_b", g.call(Vector3(3.6, 1.7, 2.2)), g.call(Vector3(0.2, 0.6, -0.2)), 50.0)
		await _kuva("leiri_c", g.call(Vector3(-3.4, 1.8, 2.6)), g.call(Vector3(-0.2, 0.5, -0.3)), 50.0)
		await _kuva("leiri_ylha", g.call(Vector3(0.3, 6.0, 1.6)), g.call(Vector3(-0.1, 0.0, -0.1)), 50.0)
		await _kuva("pannu", g.call(Vector3(-0.75, 1.15, 1.35)), g.call(Vector3(0.0, 0.62, 0.0)))
		await _kuva("tuli", g.call(Vector3(-1.0, 0.75, -0.75)), g.call(Vector3(0.0, 0.25, 0.0)))
		await _kuva("saavi", g.call(Vector3(2.3, 1.35, -0.6)), g.call(Vehkeet.SAAVI + Vector3(0, 0.6, 0)))
		await _kuva("tisle", g.call(tippa + Vector3(0.75, 0.25, 0.55)), g.call(tippa + Vector3(-0.05, -0.12, 0)), 40.0)
		await _kuva("pullot", g.call(Vector3(1.75, 0.75, 2.25)), g.call(Vector3(1.55, 0.2, 1.05)), 40.0)
		await _kuva("sakit", g.call(Vector3(-0.75, 1.25, -3.2)), g.call(Vector3(-1.9, 0.25, -2.0)))
		await _kuva("pino", g.call(Vector3(-0.9, 1.2, 2.9)), g.call(Vector3(-1.1, 0.3, 0.7)))
	if vain.is_empty() or "kalle" in vain:
		var c: Node3D = k.kalle
		await _frames(10)
		for q: Array in [["lepo", 5.0], ["kulaus", 1.3]]:
			k._t = q[1]
			_cam.global_position = c.to_global(Vector3(0.9, 1.2, -1.5))
			await _frames(1)
			k.set_process(false)
			for i in 4:
				k._kasi(smoothstep(0.0, 0.32, float(q[1]) / 2.8) if q[0] == "kulaus" else 0.0)
				await get_tree().process_frame
			var pohja: Vector3 = k._kuksa.global_position
			var suu: Vector3 = c.to_global(c.bone_position("Head") + Vector3(0, -0.045, -0.125))
			var reuna: Vector3 = k._kuksa.global_transform * Vector3(0, 0.0655, 0)
			var osuu: float = reuna.distance_to(suu) if q[0] == "kulaus" else pohja.distance_to(c.to_global(k._reisi))
			_ok(osuu < 0.05, "Kalle %s: kuksa %.3f m kohteesta" % [q[0], osuu])
			_ok(Asento.solids(c, k) == 0, "Kalle %s: ei läpimenoja" % q[0])
			await _kuva("kalle_%s_a" % q[0], c.to_global(Vector3(0.9, 1.15, -1.5)), c.to_global(Vector3(0, 0.75, 0.1)))
			await _kuva("kalle_%s_b" % q[0], c.to_global(Vector3(-1.5, 1.0, -0.6)), c.to_global(Vector3(0, 0.7, 0.1)))
			k.set_process(true)
		var maailma := Node3D.new()  # suunnat ja korkeudet maailman kehyksessä
		main.add_child(maailma)
		var istuin: float = c.global_position.y + preload("res://scripts/mokki.gd").SEAT_OVER_ROOT - 0.022
		_ok(Asento.seat_report(c, maailma, istuin, c.global_position.y, -c.global_basis.z) == 0, "Kallen istuma-asento")
		maailma.queue_free()
	if vain.is_empty() or "vili" in vain:
		var o = main.rikos_osa("vilin_pannu")
		main.quests.tarina.aseta("kuumuus", 0.0)
		main.clock_min = 16.0 * 60.0
		main.walker_out.global_position = m.gpos(Vector3(-2.0, 0.4, -14.0))
		await _frames(40)
		_ok(o.paikalla(), "Vili pannulla klo 16")
		if o.paikalla():
			main.walker_out.global_position = g.call(Vector3(0.6, 0.3, -5.5))
			var v: Node3D = o._mies
			_cam.global_position = v.to_global(Vector3(1.0, 1.4, 1.5))
			await _frames(50)
			_ok(o._tyo != null and not k.mela.visible, "Vili hämmentää, tynnyrin oma mela piilossa")
			main.set_process(false)
			v.get_node("Liike").set_process(false)  # muuten pelin oma vaihe ja testin vaihe vuorottelevat, ja kädet jäävät niiden väliin
			var t := 3.0
			for u: float in [0.0, 0.25, 0.5, 0.75]:
				for i in 6:
					t += 0.05
					o._tyo.paivita(u, t)
					await get_tree().process_frame
				var d := maxf(o._tyo.irti("_l"), o._tyo.irti("_r"))
				_ok(d < 0.03, "Vili vaihe %.2f: kädet enintään %.3f m melasta" % [u, d])
				_ok(Asento.solids(v, k) == 0, "Vili vaihe %.2f: ei läpimenoja" % u)
				var mela: Node3D = o._tyo.esine
				var akseli: Vector3 = mela.global_basis.y.normalized()
				var reuna_y: float = g.call(Vector3.ZERO).y + 0.0
				var ty: Vector3 = k.maski.global_position
				var s := (ty.y + 0.588 - mela.global_position.y) / akseli.y
				var kohta := mela.global_position + akseli * s - ty
				_ok(Vector2(kohta.x, kohta.z).length() < 0.18 - Vehkeet.MELA_R, "mela %.3f m tynnyrin suun keskeltä" % Vector2(kohta.x, kohta.z).length())
				await _kuva("vili_%02d_a" % roundi(u * 100), v.to_global(Vector3(1.5, 1.6, -1.3)), v.to_global(Vector3(0, 0.95, -0.25)))
				await _kuva("vili_%02d_b" % roundi(u * 100), v.to_global(Vector3(-1.9, 1.3, 0.2)), v.to_global(Vector3(0, 0.95, -0.25)))
			main.set_process(true)
	if vain.is_empty() or "pino" in vain:
		var kk = main.kalle_keikka
		kk.kesken = true
		kk._paivita_pino()
		var p: Vector3 = kk.pino.global_position
		main.walker_out.global_position = p + Vector3(4.0, 0.5, 4.0)
		await _frames(30)
		var l: Vector3 = m.to_local(p)
		_ok(absf(m.ground_h(l.x, l.z) - l.y) < 0.01, "pino maan pinnassa (%.3f m)" % (l.y - m.ground_h(l.x, l.z)))
		for left in [3, 2, 1]:
			kk.toimitettu = 3 - left
			kk._paivita_pino()
			await _kuva("keikka_%d" % left, p + Vector3(1.3, 1.2, 1.7), p + Vector3(0.05, 0.25, 0))
		kk.kesken = false
		kk.toimitettu = 0
		kk._paivita_pino()
	print("TESTI %s pontikka_kuvat: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
