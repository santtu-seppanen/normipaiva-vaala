extends Node
## Muikunverkot (scripts/muikku_game.gd, vaala.gd satama: Aarne ja ovi "muikku", main.gd _start_muikku).
## Ajo: aja.sh scene muikku  (kuvat <polku>_mu_*.png).
## Tarkistaa: Aarne laiturilla ja vihje, illalla kiinni, verkot (3 kpl, vapaassa vedessä, kohot ja liput), soutu
## ohjelmoidulla soutajalla verkolle, noston rajaus (laidan kohta ja kala ruudulla isona, pää ruudulla), vuorokäsi
## (sama käsi lipsauttaa), irrotus laatikkoon, ohi vedetty muikku putoaa, pohjaan takertuminen (löysäys ja repeämä),
## kaikki verkot, paluu laituriin, maksu Aarnelta, päiväraja ja tallennus.

const Game := preload("res://scripts/muikku_game.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("MU OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_mu_" + suffix + ".png")
	return "user://mu_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	print("kuva ", suffix)


## Soutaa ohjelmoidusti pisteeseen reittiä pitkin (enintään t s).
func _row_to(g, p: Vector3, near := 3.0, t := 120.0) -> bool:
	var pts: Array = g.route(g.state().pos, p)
	var el := 0.0
	for wi in pts.size():
		var w: Vector3 = pts[wi]
		var last: bool = wi == pts.size() - 1
		g.row_to(w)
		while el < t:
			await get_tree().process_frame
			el += get_process_delta_time()
			var qp: Vector3 = g.state().pos
			if Vector2(qp.x - w.x, qp.z - w.z).length() < (near if last else 3.0):
				break
		if el >= t:
			break
	g.row_to(Vector3.INF)
	var e: Vector3 = g.state().pos
	return Vector2(e.x - p.x, e.z - p.z).length() < near + 0.5


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.tilat.add("humala", -1.0)
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	_ok(vl.aarne != null and vl.satama_rowboat != null and vl.muikku_door != Vector3.ZERO, "Aarne, vene ja ovi satamassa")
	if vl.aarne == null:
		get_tree().quit()
		return
	# Aarne ja ovi: kävellen laiturille illalla (kiinni), sitten aamulla.
	main.clock_min = 20.0 * 60.0
	main._muikku_day = -1
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = vl.satama_door + Vector3(0, 0.8, 0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(vl.muikku_door + Vector3(0, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(20)
	print("MU vihje '%s'" % main.mopo_trip.hint)
	_ok(main.mopo_trip.hint.contains("muikkuverkoille"), "vihje Aarnen kohdalla")
	var cam := Camera3D.new()
	main.add_child(cam)
	var ap: Vector3 = vl.aarne.global_position
	var bp: Vector3 = vl.to_global(vl.satama_rowboat_tf.origin)
	cam.look_at_from_position(ap + (ap - bp).normalized() * 3.0 + Vector3(0, 1.6, 0) + vl.to_global(vl.satama_dock).direction_to(ap) * -2.0, (ap + bp) / 2.0 + Vector3(0, 0.6, 0))
	cam.current = true
	await _frames(6)
	await _snap("aarne")
	cam.queue_free()
	await _frames(2)
	_ok(not main._start_muikku(), "illalla ei verkoille")
	main.clock_min = 9.0 * 60.0
	_ok(main._start_muikku(), "aamulla verkoille")
	await _frames(10)
	var g = main._muikku_game
	if g == null:
		get_tree().quit()
		return
	g.bot = true
	var st: Dictionary = g.state()
	_ok(st.nets.size() == 3, "kolme verkkoa (%d)" % st.nets.size())
	for n in st.nets:
		print("MU verkko %s -> %s, kaloja %d, pohjakivi %.1f" % [n.a.round(), n.b.round(), n.fish.size(), n.snag])
	await _frames(60)
	await _snap("lahto")
	var money0: float = main.money
	var lost_test := false
	var snag_test := false
	# Ulos venepaikan taskusta: sivulle pääsillasta ja T-pään ohi (vene on pääsillan -X-kyljellä).
	var d3 := Vector3(vl.satama_dir.x, 0, vl.satama_dir.y)
	var side3 := Vector3(vl.satama_dir.y, 0, -vl.satama_dir.x)
	var wp_a: Vector3 = g.start.origin - side3 * 5.5
	var wp_b: Vector3 = vl.satama_dock - side3 * 5.5 + d3 * 10.0
	print("MU tila ennen: %s, jalan %s, kävelijä näkyy %s" % [main.state, main.mopo_trip.on_foot != null, main.walker_out.visible])
	_ok(await _row_to(g, wp_a, 2.0, 30.0) and await _row_to(g, wp_b, 3.0, 60.0), "soudettu ulos satamasta")
	for ni in st.nets.size():
		var n: Dictionary = st.nets[ni]
		var ok: bool = await _row_to(g, n.a, 3.2)
		_ok(ok, "soudettu verkolle %d" % ni)
		if not ok:
			print("MU jumissa %s" % g.state().pos)
			break
		if ni == 0:
			await _frames(20)
			await _snap("poiju")
		g.start_lift(ni)
		await _frames(10)
		if ni == 0:
			# Rajaus: laidan kohta ja kalan pituus, pää.
			var vs := Vector2(main.get_viewport().get_visible_rect().size)
			var c: Camera3D = g._cam
			var gp: Vector3 = g._boat.to_global(g._path(Game.U_GUN))
			var p1: Vector2 = c.unproject_position(gp)
			var fl: float = p1.distance_to(c.unproject_position(g._boat.to_global(g._path(Game.U_GUN) + Vector3(0, 0, 0.2))))
			var hp: Vector2 = c.unproject_position(g._me.global_position + Vector3(0, 1.0, 0))
			print("MU rajaus: laita %s, kala %.0f px, pää %s / %s" % [p1.round(), fl, hp.round(), vs])
			_ok(Rect2(vs * 0.2, vs * 0.6).has_point(p1), "laita kuvan keskellä")
			_ok(fl >= 40.0, "kala vähintään 40 px (%.0f)" % fl)
			_ok(Rect2(Vector2.ZERO, vs).has_point(hp), "pelaajan pää ruudulla")
			await _snap("nosto")
			# Sama käsi kahdesti: ei etene.
			g.pull(1)
			await _frames(10)
			var s1: float = g.state().s
			g.pull(1)
			await _frames(10)
			_ok(g.state().s <= s1, "sama käsi lipsauttaa")
		var hand := -1
		var guard := 0
		var shot_fish := false
		while g.state().state == "lift" and guard < 600:
			guard += 1
			var s: Dictionary = g.state()
			if s.snagged:
				if not snag_test:
					snag_test = true
					await _snap("pohjassa")
					for k in 3:  # väkisin: repeää
						g.pull(hand)
						hand = -hand
						print("MU kireys %.2f, kiinni %s" % [g._tension, g.state().snagged])
						await get_tree().create_timer(0.16).timeout
					_ok(g.state().r.torn == 1 and not g.state().snagged, "väkisin vetäen verkko repesi")
				else:
					g.loosen()
					await _frames(70)
					_ok(not g.state().snagged, "löysäys irrotti verkon")
				continue
			if s.at != null:
				if not shot_fish and ni == 0:
					shot_fish = true
					await _frames(4)
					await _snap("muikku_laidalla")
				if not lost_test:
					lost_test = true
					var l0: int = s.r.lost
					g.pull(hand)
					hand = -hand
					await _frames(10)
					_ok(g.state().r.lost == l0 + 1, "ohi vedetty muikku putosi")
					continue
				var m0: int = s.r.muikut + s.r.ahvenet + s.r.kiisket
				g.pick()
				await _frames(12)
				var m1: int = g.state().r.muikut + g.state().r.ahvenet + g.state().r.kiisket
				if m1 != m0 + 1:
					_vika("irrotus ei lisännyt kalaa (%d -> %d)" % [m0, m1])
				continue
			g.pull(hand)
			hand = -hand
			await _frames(9)
		print("MU verkko %d nostettu: %s" % [ni, g.state().r])
		if ni == 0:
			await _frames(30)
			await _snap("laatikko")
	var r: Dictionary = g.state().r
	_ok(r.nets == 3, "kaikki verkot nostettu (%d)" % r.nets)
	_ok(r.muikut > 15, "muikkuja laatikossa (%d)" % r.muikut)
	if not snag_test:
		print("MU huom: yhdessäkään verkossa ei ollut pohjakiveä tällä siemenellä")
	# Takaisin laituriin.
	var leg1: bool = await _row_to(g, wp_b, 4.0, 300.0)
	var leg2: bool = leg1 and await _row_to(g, wp_a, 2.5, 60.0)
	var home: bool = leg2 and await _row_to(g, g.dock, 7.4, 60.0)  # pelissä laituriin pääsee 8 m:n päästä
	print("MU paluu: T-pään edusta %s, tasku %s, laituri %s, paikka %s, laituri %s" % [leg1, leg2, home, g.state().pos.round(), g.dock.round()])
	_ok(home, "soudettu laituriin")
	await _snap("paluu")
	g.dock_in()
	var w := 0
	while main._muikku_game != null and w < 300:
		await get_tree().process_frame
		w += 1
	await _frames(4)
	print("MU loppu: rahaa %.2f -> %.2f, viesti '%s', tila %s" % [money0, main.money, main._msg.text, main.state])
	print("MU kävelijä %s (ovi %s), näkyy %s, jalan %s, pelaaja %s, mökillä %s" % [main.walker_out.global_position.round(),
		vl.to_global(vl.muikku_door).round(), main.walker_out.visible, main.mopo_trip.on_foot != null, main.player.name, main._at_mokki()])
	var pay := snappedf(r.kg * Game.PRICE_KG, 0.01)
	_ok(main._muikku_game == null and absf(main.money - money0 - pay) < 0.011 and main._msg.text.contains("Aarne punnitsee"), "Aarne maksoi %.2f mk" % pay)
	_ok(main.walker_out.visible and main.walker_out.global_position.distance_to(vl.to_global(vl.muikku_door)) < 2.0, "pelaaja laiturilla")
	await _frames(20)
	await _snap("lopussa")
	_ok(not main._start_muikku(), "samana päivänä ei uudestaan")
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "muikku", -1)) == main.day, "päiväraja tallessa")
	print("MU valmis, vikoja %d" % vikoja)
