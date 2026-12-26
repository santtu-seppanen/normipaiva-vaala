extends Node
## Utajärvisten lennokit Kaisualla (kaisua_lennokit.gd, lennokki_game.gd, lennokkitykki_malli.gd, lennokki_malli.gd).
## Ajo: aja.sh [--kiintea] scene lennokit. Tarkistaa: E1 esittely isännältä, lippu, päiväkirjan rivi ja laite; E2 vihje
## laitteella ja peli; E3 ennakoiva tähtäys pudottaa molemmat (automaattinen pelaaja); E4 palkkio, kerran päivässä,
## ohjaus takaisin; E5 lasku seuraavana päivänä; E6 tallennus; E7 ampumatta molemmat pääsevät Vaalaan, jossa ne tipahtavat K-Marketin pihaan ja levittävät lehtisiä, jotka voi lukea; asento kahvoissa ja läpimenot (Asento.solids).
## --vain=mallit: vain kuvat lennokista, tykistä ja paikasta.

const KaisuaTila := preload("res://scripts/kaisua_tila.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Malli := preload("res://scripts/lennokki_malli.gd")

var main
var shot_dir := ""
var vikoja := 0
var g: Node3D
var cam: Camera3D


func _ok(c: bool, t: String) -> void:
	if c:
		print("LE OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(n: String) -> void:
	if shot_dir != "" and DisplayServer.get_name() != "headless":
		await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(n + ".png"))


func _kamerasta(n: String, a: Vector3, b: Vector3, fov := 50.0) -> void:
	var vanha := get_viewport().get_camera_3d()
	cam.fov = fov
	cam.look_at_from_position(a, b)
	cam.current = true
	await _f(3)
	await _kuva(n)
	if is_instance_valid(vanha):
		vanha.current = true


## Ennakoiva tähtäys: ratkaisee lentoajan iteroimalla ja laukaisee, kun putket osoittavat kohtaan.
func _tahtays() -> Vector2:
	var paras := {}
	var pd := INF
	for k: Dictionary in g._koneet:
		if k.tila == "lento" and absf((k.paikka as Vector3).x) < 135.0 and g._ammukset.is_empty() and absf((k.paikka as Vector3).x) < pd:
			pd = absf((k.paikka as Vector3).x)
			paras = k
	if paras.is_empty() or not g._seuraa.is_empty():
		return Vector2(g._yaw, g._pitch)
	var s: Vector3 = g.suu()
	var tt := 1.0
	var kohta := Vector3.ZERO
	for i in 6:
		kohta = g.reitti(paras, paras.t + tt)
		tt = s.distance_to(kohta) / g.LAHTO
	kohta += Vector3.UP * 0.5 * g.PUTOAMA * tt * tt
	var d := (kohta - s).normalized()
	var tav := Vector2(atan2(-d.x, -d.z), asin(d.y))
	if absf(tav.x - g._yaw) < 0.008 and absf(tav.y - g._pitch) < 0.008 and g._lataus <= 0.0:
		g.laukaise = true
	return tav


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await _f(1)
		tw += 1
	main.mokki.ensure_built()
	tw = 0
	while not main.mokki.kaisua.built and tw < 3000:
		await _f(1)
		tw += 1
	var k: Node3D = main.mokki.kaisua
	var L: Node3D = k.lennokit
	cam = Camera3D.new()
	cam.far = 2000.0
	add_child(cam)
	main.clock_min = 13.0 * 60.0
	k.rain_force = 0.0
	k.tila.lennokki = {}
	k.tila.talked = true
	main.quests.heard["m_kaisua"] = true
	main.walker_out.global_position = k.to_global(k.site.isanta[0] + Vector3(2.0, 0.3, 0.0))
	await _f(20)
	var vain := "--vain=mallit" in OS.get_cmdline_user_args()
	if vain:
		# Lennokki lähikuvina esikuvan kulmasta (vasen kylki, hieman ylhäältä), alta ja edestä.
		var m := Malli.luo(k, 1)
		var c: Vector3 = k.to_global(Vector3(-213, 0, 121)) + Vector3(0, 0, 0)
		c.y = k.to_global(Vector3(0, k._gy(-213, 121), 0)).y + 3.0
		m.root.global_position = c
		m.root.rotation.y = 0.0
		var laat := AABB()
		for mi: MeshInstance3D in m.root.find_children("*", "MeshInstance3D", true, false):
			laat = laat.merge(mi.get_aabb())
		_ok(laat.size.z > 3.9 and laat.size.x > 3.0, "malli: runko ja siivet mukana (%s)" % laat.size)
		await _kamerasta("malli_1_esikuva", c + Vector3(-2.3, 1.3, -2.9), c + Vector3(0, -0.05, 0.1), 52.0)
		await _kamerasta("malli_2_alta", c + Vector3(1.7, -1.7, -2.4), c, 60.0)
		await _kamerasta("malli_3_sivu", c + Vector3(3.2, 0.15, 0.0), c, 66.0)
		await _kamerasta("malli_5_nokka", c + Vector3(-0.9, 0.35, -2.7), c + Vector3(0, 0, -1.3), 50.0)
		await _kamerasta("malli_6_moottori", c + Vector3(-1.3, -0.45, 2.0), c + Vector3(0, -0.15, 1.35), 50.0)
		await _kamerasta("malli_4_perasta", c + Vector3(1.6, 1.0, 3.3), c + Vector3(0, 0, 0.3), 50.0)
		m.root.queue_free()
	# E1: isännän esittely.
	main._talk_open("isanta_kaisua", k.isanta)
	await _f(4)
	var ids: Array = main._talk_options("isanta_kaisua").map(func(o): return o.id)
	_ok("isanta_lennokki_kysy" in ids and not "isanta_lennokki" in ids, "E1 isännältä voi kysyä suhinasta")
	_ok(L._koneet.size() == 2, "E1 kaksi lennokkia taivaalla (%d)" % L._koneet.size())
	main._talk_choose("isanta_lennokki_kysy")
	await _f(3)
	await _kuva("e1_esittely")
	main._talk_box.close()
	main._talk_end()
	await _f(5)
	var tytti: Array = []
	L.talk_options(tytti)
	_ok(tytti.any(func(o): return o[0] == "lennokki_tytti") and "Tytti" in k.talk_choose("lennokki_tytti"), "E1 isäntä kertoo Tytistä")
	_ok(L.auki() and not L.tykki.is_empty() and main.quests.tarina.lippu("kaisua_lennokit"), "E1 laite pellon laidassa ja lippu")
	var rivit := []
	for ch: Dictionary in main.quests.build(main.tilat.firsts, main.quest_flag, [], func(_a): return "", main.day).chapters:
		for r: Array in ch.rows:
			rivit.append(r[0])
	for ch: Dictionary in main.quests.CHAPTERS:  # luku 2 näkyy päiväkirjassa vasta luvun 1 jälkeen: rivit suoraan
		if ch.id == "luku7":
			for r: Array in main.quests._vaiherivit(ch, false, main.tilat.firsts, main.quest_flag, func(_a): return "", main.day):
				rivit.append(r[0])
	_ok(rivit.any(func(t): return "Utajärviset lähettää" in str(t)), "E1 päiväkirjan rivi")
	var tr: Transform3D = (L.tykki.root as Node3D).global_transform
	await _kamerasta("paikka_1", tr * Vector3(3.6, 2.2, 4.2), tr * Vector3(0, 0.9, -0.4))
	await _kamerasta("paikka_2", tr * Vector3(-4.0, 1.6, -3.6), tr * Vector3(0, 0.8, 0))
	await _kamerasta("paikka_3_ylhaalta", tr * Vector3(10, 45, 40), tr * Vector3(0, 0, -30), 60.0)
	await _kamerasta("taivas", tr * Vector3(1.5, 1.7, 5.0), L.to_global(L.rata(0, L._t)), 32.0)
	if vain:
		get_tree().quit()
		return
	# E2: vihje ja E.
	main.walker_out.global_position = tr * Vector3(0.4, 0.4, 2.2)
	await _f(25)
	_ok("Lennokkitykin" in main._hint.text, "E2 vihje '%s'" % main._hint.text.strip_edges())
	Input.action_press("interact")
	await _f(2)
	Input.action_release("interact")
	await _f(12)
	g = main._lennokki_game
	_ok(g != null, "E2 peli alkoi")
	if g == null:
		get_tree().quit()
		return
	await _kuva("p1_alku")
	# Asento: läpimenot ja lähikuvat edestä, sivulta ja ylhäältä.
	var kt: Transform3D = (L.tykki.kierto as Node3D).global_transform
	var lp := Asento.solids(g._me, main, 2.5) if DisplayServer.get_name() != "headless" else 0
	_ok(lp == 0, "asento: %d läpimenoa" % lp)
	await _kamerasta("a1_sivu", kt * Vector3(-2.6, 1.3, 0.3), kt * Vector3(0, 0.9, 0.1), 42.0)
	await _kamerasta("a2_edesta", kt * Vector3(1.3, 1.6, -1.9), kt * Vector3(0, 0.9, 0.3), 45.0)
	await _kamerasta("a3_ylhaalta", kt * Vector3(0.05, 3.6, 0.5), kt * Vector3(0, 0.6, 0.0), 45.0)
	g._cam.current = true
	# E3: automaattinen pelaaja.
	g.autopilot = _tahtays
	var tulos := {}
	g.finished.connect(func(r: Dictionary) -> void: tulos.merge(r))
	var raha0: float = main.money
	var otettu := {}
	var n0 := 0
	tw = 0
	# E3a: lähisytyttimen rajat ensimmäiseen koneeseen: ohi, vaurio, toinen vaurio pudottaa. (Tähtäys odottaa.)
	g.autopilot = Callable()
	while g._koneet.is_empty() or g._koneet[0].t < 5.0:
		await _f(1)
	await _kuva("p2_ylilento")
	var k0: Dictionary = g._koneet[0]
	var linja0: Vector3 = g.reitti(k0, 3.0)
	_ok(is_equal_approx(g.reitti(k0, 9.0).y, linja0.y) and (g.reitti(k0, 9.0) - linja0).cross(g.reitti(k0, 6.0) - linja0).length() < 0.1,
		"E3a suora linja korkeudella %.0f m" % linja0.y)
	g.pamaus(k0.paikka + Vector3(0, g.VAURIO_R + 2.0, 0))
	_ok(k0.tila == "lento" and not k0.vaurio, "E3a liian kaukana ei vaikuta")
	g.pamaus(k0.paikka + Vector3(0, g.TUHO_R + 2.0, 0))
	_ok(k0.tila == "lento" and k0.vaurio, "E3a vaurio")
	await _f(40)
	await _kuva("p2_vaurio")
	g.autopilot = _tahtays
	var laukaus := false
	var seurattu := false
	while is_instance_valid(g) and tulos.is_empty() and tw < 60 * 240:
		await _f(1)
		tw += 1
		if not is_instance_valid(g):
			break
		if not laukaus and not g._ammukset.is_empty() and g._ammukset[0][3] > 0.12:
			laukaus = true
			await _kuva("p3_ammus")
		if g.pudotetut > n0:
			n0 = g.pudotetut
			if n0 == 1:
				await _f(4)
				await _kuva("p4_osuma")
		# Toisen aallon viimeinen: putoaminen ruutu ruudulta pelikamerasta (seuranta) ja kaksi lähikuvaa.
		if not g._seuraa.is_empty() and not seurattu:
			seurattu = true
			var q: Dictionary = g._seuraa
			for n in 5:
				await _kuva("s%d_putoaa" % n)
				if n in [1, 3]:
					var qp: Vector3 = g.to_global(q.paikka)
					await _kamerasta("s%d_lahi" % n, qp + Vector3(9, 3, 11), qp, 55.0)
				await _f(34)
			var od := 0
			while q.tila == "putoaa" and od < 600:
				await _f(1)
				od += 1
			_ok(q.tila == "maassa", "E3b kone maahan %.1f s:ssa" % q.aika)
			for n in 5:
				await _f([3, 7, 14, 30, 50][n])
				if is_instance_valid(g):
					await _kuva("t%d_rajahdys" % n)
			if is_instance_valid(g):
				var pp: Vector3 = g.to_global(q.paikka)
				_ok(Geometry2D.is_point_in_polygon(Vector2(k.to_local(pp).x, k.to_local(pp).z), k.pellot[0].poly), "E3b putosi Kotipellolle")
				await _kamerasta("t5_hylky", pp + tr.basis * Vector3(14, 7, 20), pp + Vector3(0, 2.5, 0), 45.0)
		if is_instance_valid(g) and g._phase == "loppu" and not otettu.has("loppu"):
			otettu["loppu"] = true
			await _f(100)
			await _kuva("p6_loppu")
	print("LE tulos %s, ruutuja %d" % [tulos, tw])
	_ok(int(tulos.get("pudotetut", 0)) == 2 and int(tulos.get("yht", 0)) == 2, "E3 pudotettu %s / %s" % [tulos.get("pudotetut"), tulos.get("yht")])
	await _f(10)
	# E4: palkkio ja paluu.
	var odotettu: float = int(tulos.pudotetut) * L.PALKKA + (L.BONUS if tulos.pudotetut >= tulos.yht else 0.0)
	_ok(is_equal_approx(main.money - raha0, odotettu), "E4 palkkio %.1f mk (odotettu %.1f)" % [main.money - raha0, odotettu])
	_ok(main.tilat.firsts.has("maatila_kaisua_lennokki"), "E4 tehtävä kuittautui")
	_ok(main.player == main.walker_out and main.walker_out.controls_enabled and main.walker_out.visible and k.isanta.visible, "E4 ohjaus ja isäntä takaisin")
	await _f(20)
	_ok("jo torjuttu" in main._hint.text, "E4 kerran päivässä: '%s'" % main._hint.text.strip_edges())
	_ok(L._koneet.is_empty(), "E4 taivas hiljaa torjunnan jälkeen")
	await _kuva("e4_jalkeen")
	var kv: Transform3D = (k._konevaja.root as Node3D).global_transform
	await _kamerasta("e4_konevajan_paaty", kv * Vector3(12.5, 2.4, -3.5), kv * Vector3(7.2, 1.8, 0), 50.0)
	# E5: seuraava päivä.
	k.day += 1
	var h: String = k.talk_hello()
	_ok("lennokkia" in h and str(tulos.pudotetut) in h, "E5 lasku: %s" % h)
	_ok(k.talk_options().any(func(o): return o[0] == "lennokki" and o[2]), "E5 torjunta taas auki")
	# E6: tallennus.
	var cfg := ConfigFile.new()
	k.tila.save_to(cfg)
	var u := KaisuaTila.new()
	u.load_from(cfg)
	_ok(u.lennokki == k.tila.lennokki and int(u.lennokki.yht) == int(tulos.pudotetut), "E6 tallennus")
	cfg.erase_section_key("kaisua", "lennokki")
	u.load_from(cfg)
	_ok(u.lennokki.is_empty(), "E6 vanha tallennus")
	await _vaalaan(k, L, tr)
	print("LE valmis, vikoja %d" % vikoja)


## E7: uusi päivä, ei laukaustakaan: molemmat pääsevät läpi ja lentävät Vaalan keskustan yli.
func _vaalaan(k: Node3D, L: Node3D, tr: Transform3D) -> void:
	main.day += 1
	k.advance_day(main.day)
	main.walker_out.global_position = tr * Vector3(0.6, 0.4, 2.3)
	await _f(20)
	main._lennokki_odottaa = true
	await _f(5)
	g = main._lennokki_game
	if g == null:
		_ok(false, "E7 toinen peli alkoi")
		return
	var loki := {}
	g.finished.connect(func(r: Dictionary) -> void: loki.merge(r))
	var tw := 0
	var kuva := false
	while is_instance_valid(g) and loki.is_empty() and tw < 60 * 60:
		await _f(1)
		tw += 1
		if is_instance_valid(g) and g._phase == "loppu" and not kuva:
			kuva = true
			await _f(40)
			await _kuva("v0_lapi")
	_ok(int(loki.get("pudotetut", -1)) == 0 and int(k.tila.lennokki.vaalassa) == 2, "E7 molemmat läpi (%s)" % k.tila.lennokki)
	_ok("lehtisiä" in L.MOITE and bool(k.tila.lennokki.moite), "E7 isännän moite odottaa")
	main._test_mopo()
	await _f(30)
	var vl: Node3D = main.mopo_trip.vaala
	var c: Vector3 = vl.mummot.position
	var ulos: Vector3 = vl.mummot.basis.z.normalized()  # penkiltä parkkipaikalle
	var si := ulos.cross(Vector3.UP)
	main.mopo_trip.mopo.position = c + ulos * 12.0 + si * 3.0 + Vector3(0, 0.6, 0)
	main.mopo_trip.mopo.rotation.y = atan2(ulos.x, ulos.z)
	main.mopo_trip.mopo.velocity = Vector3.ZERO
	await _f(20)
	var lv: Node3D = main._lennokit_vaalassa
	_ok(lv != null and lv._koneet.size() == 2, "E7 lennokit Vaalan yllä")
	if lv == null:
		return
	var pk: Dictionary = lv._paikat()
	var lg: Vector3 = vl.to_global(pk.c)
	var ylos := Vector3(0, 1, 0)
	tw = 0
	var otettu := {}
	while lv._koneet.any(func(q): return q.tila != "maassa") and tw < 60 * 30:
		await _f(1)
		tw += 1
		var q0: Dictionary = lv._koneet[0]
		for e: Array in [["v1_liuku", q0.tila == "lento" and q0.s < 45.0], ["v2_luisu", q0.tila == "luisu"], ["v3_keula", q0.tila == "auki" and q0.aika > 0.45],
				["v4_lehtiset", q0.tila == "maassa"]]:
			if e[1] and not otettu.has(e[0]):
				otettu[e[0]] = true
				await _kamerasta(e[0], lg + pk.f * 17.0 + pk.a * 4.0 + ylos * 2.4, lg - pk.a * 4.0 + ylos * (7.0 if e[0] == "v1_liuku" else 1.8), 62.0)
	_ok(otettu.size() == 4, "E7 lento, luisu, keula ja lehtiset")
	var mu: Node3D = vl.mummot
	tw = 0
	while not mu.lukee() and tw < 400:
		await _f(1)
		tw += 1
	_ok(mu.lukee(), "E7 mummot lukevat lehtistä")
	await _f(170)
	var mg: Transform3D = mu.global_transform
	await _kamerasta("m1_lukevat", mg * Vector3(0.7, 1.25, 3.0), mg * Vector3(0.6, 0.95, 0), 42.0)
	await _kamerasta("m2_olan_takaa", mg * Vector3(-0.15, 1.75, -0.75), mg * Vector3(-0.5, 0.95, 0.5), 50.0)
	for gi in 2:
		var lp2 := Asento.solids(mu._grans[gi], main, 1.5) if DisplayServer.get_name() != "headless" else 0
		_ok(lp2 == 0, "E7 mummo %d: %d läpimenoa" % [gi, lp2])
	while mu.lukee():
		await _f(1)
	await _f(22)
	await _kamerasta("m3_raivo", mg * Vector3(0.7, 1.25, 3.0), mg * Vector3(0.6, 0.95, 0), 42.0)
	await _f(300)
	_ok(not mu.raivoaa() and mu._laput.is_empty(), "E7 mummot rauhoittuvat")
	_ok(lv._paperit.is_empty() and lv._maassa.size() == lv.LEHTISIA * 2, "E7 lehtiset maassa (%d)" % lv._maassa.size())
	await _kamerasta("v5_piha", lg + pk.f * 12.0 + ylos * 6.0, lg + ylos * 0.3, 60.0)
	main._mopo_dismount()
	await _f(10)
	# Lehtinen ajokaistalta kaukana kaupan ovesta, moposta ja marjapöydästä: niiden vihjeet menevät lehtisen edelle.
	var ovi: Vector3 = vl.to_global(vl.kmarket_door)
	var lahimmat: Array = lv._maassa.duplicate()
	lahimmat.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		return minf(x.global_position.distance_to(ovi), x.global_position.distance_to(main.mopo_trip.mopo.global_position)) \
			> minf(y.global_position.distance_to(ovi), y.global_position.distance_to(main.mopo_trip.mopo.global_position)))
	for ehdokas: Node3D in lahimmat.slice(0, 12):
		main.walker_out.global_position = ehdokas.global_position + Vector3(0.4, 0.4, 0.4)
		await _f(12)
		if "Lue lehtinen" in main._hint.text:
			break
	await _f(20)
	_ok("Lue lehtinen" in main._hint.text, "E7 vihje '%s'" % main._hint.text.strip_edges())
	Input.action_press("interact")
	await _f(2)
	Input.action_release("interact")
	await _f(8)
	_ok(lv._luku != null and main.tilat.firsts.has("lehtinen"), "E7 lehtinen luettavana")
	await _kuva("v6_lehtinen")
	Input.action_press("interact")
	await _f(2)
	Input.action_release("interact")
	await _f(5)
	_ok(lv._luku == null and bool(k.tila.lennokki.get("tipahti", false)), "E7 lehtinen pois")
	main.day += 1
	await _f(10)
	_ok(main._lennokit_vaalassa == null, "E7 seuraavana päivänä Vaala on rauhassa")
