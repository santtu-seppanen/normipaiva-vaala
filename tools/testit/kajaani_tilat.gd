extends Node
## Päivän tilat Kajaanissa (V-622, #377; main.gd _stats_tick, _tila_kulkija) ja mopo nurmella (V-623 kohta 1). Ajo: aja.sh scene
## kajaani_tilat. T1 kipu hellittää ja nälkä kuluu jalan, T2 sama mopolla, T3 päivän tilojen haitat ja humala tulevat Kajaanin
## kävelijälle ja lähtevät pois, T4 paikka ulkona ei anna Vaalan "mukavan paikan" rauhaa, T5 mopo ajaa nurmelle hiljentäen, mutta
## ei jokeen eikä taloon. Rivit KT, viat TESTI VIKA.

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KT OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func run() -> void:
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _odota(1.0)
	var k: Node3D = main.kajaani
	var t = main.tilat
	_ok(main.state == "in_kajaani", "tila in_kajaani")
	t.chosen = ["kipu", "nalka", "humala"]
	t.values.kipu = -0.9
	t.values.nalka = 0.2
	t.values.humala = 0.0
	await _odota(4.0)
	print("KT jalan 4 s: kipu %.4f, nälkä %.4f" % [t.value("kipu"), t.value("nalka")])
	_ok(t.value("kipu") > -0.9 + 0.006 and t.value("kipu") < -0.9 + 0.03, "T1 kipu hellittää jalan")
	_ok(t.value("nalka") < 0.2 - 0.004 and t.value("nalka") > 0.2 - 0.03, "T1 nälkä kuluu jalan")
	_ok(is_equal_approx(k.walker.run_mult, 0.85) and is_equal_approx(k.walker.jump_mult, 0.75), "T3 kipeä ontuu Kajaanissa")
	t.values.humala = 0.7
	await _odota(0.2)
	_ok(k.walker.drunk > 0.6, "T3 humala tulee kävelijälle (%.2f)" % k.walker.drunk)
	t.values.humala = 0.0
	t.values.kipu = 0.0
	await _odota(0.2)
	_ok(is_equal_approx(k.walker.run_mult, 1.0) and k.walker.drunk < 0.01, "T3 haitat lähtevät")
	_ok(not main._pleasant_spot(), "T4 ei Vaalan mukavaa paikkaa Kajaanissa")
	k._mopo_on()
	t.values.kipu = -0.9
	var n0: float = t.value("nalka")
	await _odota(3.0)
	_ok(main._tila_kulkija() == k.mopo and t.value("kipu") > -0.896 and t.value("nalka") < n0 - 0.003, "T2 tilat kulkevat mopolla")
	# T5: ajettava maasto. Nurmen reuna läpipeluun jumikohdasta, joki ja talo kielletty.
	var nurmi := 0
	var vesi := 0
	var talo := 0
	var r: Rect2 = k.play_rect()
	for j in range(int(r.position.y) + 5, int(r.end.y) - 5, 9):
		for i in range(int(r.position.x) + 5, int(r.end.x) - 5, 9):
			if k.maasto_ok(i, j) and not k.drivable(i, j):
				nurmi += 1
				if not k._no_building(Vector2(i, j), 0.0):
					talo += 1
				if k.is_water(i, j):
					vesi += 1
	_ok(nurmi > 1000 and vesi == 0 and talo == 0, "T5 nurmea ajettavaksi %d kohtaa, vettä %d, taloja %d" % [nurmi, vesi, talo])
	var at := Vector2(-677, -792)
	if shot_dir != "":
		var ns: Array = k.nearest_street(at, true)
		var q: Vector2 = ns[0]
		var suunta := (at - q).normalized() if at.distance_to(q) > 0.5 else Vector2(1, 0)
		k.mopo.position = Vector3(q.x, k.h(q.x, q.y) + 0.3, q.y)
		k.mopo.rotation = Vector3(0, atan2(-suunta.x, -suunta.y), 0)
		k.mopo.speed = 0.0
		await _odota(0.5)
		var p0: Vector3 = k.mopo.position
		Input.action_press("forward")
		await _odota(4.0)
		Input.action_release("forward")
		var m := Vector2(k.mopo.position.x - p0.x, k.mopo.position.z - p0.z).length()
		print("KT mopo nurmelle: matka %.1f m, ajettava katu lopussa %s" % [m, k.drivable(k.mopo.position.x, k.mopo.position.z)])
		_ok(m > 8.0, "T5 mopo ei pysähdy nurmikon reunaan (%.1f m / 4 s)" % m)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shot_dir.path_join("kajaani_tilat_nurmi.png"))
	print("KT valmis, vikoja %d" % vikoja)
