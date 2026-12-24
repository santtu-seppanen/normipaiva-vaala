extends Node
## Penkkarit Kauppakadulla (#111 idea 11): scripts/penkkarit_game.gd, kajaani.gd _build_penkkarit_spot,
## main.gd _start_penkkarit, endings.gd "penkkarit". Ajo: aja.sh scene penkkarit (kuvat <polku>_penkkarit_*.png).
## Tarkistaa: lyseon kyltti ja E-paikka, humalassa ei, peli alkaa (säkki 50, pisteiden yläraja 102), tähtäin, heiton
## kaari ja jäähy, pisteet (lapsi, mummo kerran, lehtori ensin plus sitten miinus, pää, ajorata, poliisin pilli, koira,
## kauppias, näyteikkuna, hanki), botti ajaa koko reitin (vähintään hyvä, ei päähän eikä ajoradalle), pysähdys
## Raatihuoneentorille, tulos, vaikutukset (legendaarinen hetki, mielihyvä kerran, kello) ja kesken lopettaminen.

var main
var vikoja := 0
var _judge_miss: Array = []
var g: CanvasLayer
var fc: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_penkkarit_" + suffix + ".png")
	return "user://penkkarit_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: piirto päällä vain kuvan ajan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	if not piirto:
		await _frames(2)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(_path(suffix))
	RenderingServer.render_loop_enabled = piirto
	get_viewport().disable_3d = not piirto
	print("kuva ", suffix)


func _until(f: Callable, max_frames := 240) -> bool:
	for i in max_frames:
		if f.call():
			return true
		await get_tree().process_frame
	return bool(f.call())


func _shot(suffix: String, pos: Vector3, target: Vector3, hud := false, up := Vector3.UP) -> void:
	g.set_hud(hud)
	g.set_cam(pos, target, up)
	await _frames(5)
	await _snap(suffix)
	g.free_cam()
	g.set_hud(true)


func _find(kind: String, pred := Callable()) -> Dictionary:
	for q: Dictionary in g.targets():
		if q.kind == kind and (not pred.is_valid() or pred.call(q)):
			return q
	return {}


## Rekka paikalleen niin, että kohta on pelaajan edessä a metrin päässä, ja heitto suoraan kohtaan (laskeutuu heti).
func _throw_at(p: Vector3, a := 6.0) -> Dictionary:
	g.set_drive(-p.z - a, 0.0)
	await _frames(2)
	var before: Dictionary = g.state()
	var ok: bool = g.throw_to(p)
	var j: int = g._judge(g.state().marker)  # renkaan väri ennen heittoa
	g.settle()
	await _frames(2)
	var after: Dictionary = g.state()
	var d := int(after.points) - int(before.points)
	if signi(d) != j:
		_judge_miss.append("%s: rengas %+d, pisteet %+d" % [p, j, d])
	return {"ok": ok, "d": d, "before": before, "after": after}


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["penkkarit", "penkkarit_kiitettava", "penkkarit_taulu"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var K = main.kajaani
	fc = Camera3D.new()
	fc.far = 2000.0
	fc.fov = 55.0
	main.add_child(fc)
	_ok(K.spots.has("penkkarit"), "E-paikka Kajaanin lyseon kyltillä")
	if not K.spots.has("penkkarit"):
		return
	var at: Vector3 = K.spots.penkkarit[0]
	var bi: int = K._bld_ids.find(-191)
	var dist_b := INF
	if bi >= 0:
		var poly: PackedVector2Array = K._bld_polys[bi]
		for i in poly.size():
			var c := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), poly[i], poly[(i + 1) % poly.size()])
			dist_b = minf(dist_b, c.distance_to(Vector2(at.x, at.z)))
	_ok(dist_b > 3.0 and dist_b < 9.0, "E-paikka lyseon koillisseinän edessä (%.1f m seinästä)" % dist_b)
	K.enter_at(at, K.penkkarit_yaw)
	await _frames(25)
	print("PK paikka %s, vihje '%s', katu '%s'" % [at.round(), K.hint, K.street_name(K.to_global(at))])
	_ok(String(K.hint).contains("lyseo"), "kyltin vihje")
	_ok(absf(K.walker.position.y - at.y) < 0.6, "kävelijä seisoo maassa kyltin edessä")
	var fw := Vector3(-sin(K.penkkarit_yaw), 0, -cos(K.penkkarit_yaw))  # kävelijän katsesuunta = kylttiin ja kouluun päin
	main._hud.visible = false
	fc.look_at_from_position(K.to_global(at - fw * 1.4 + Vector3(0, 1.6, 0) + fw.cross(Vector3.UP) * 0.8), K.to_global(at + fw * 1.8 + Vector3(0, 1.7, 0)), Vector3.UP)
	fc.current = true
	await _frames(10)
	await _snap("taulu")
	fc.current = false
	K.walker.activate_camera()
	await _frames(10)
	await _snap("taulu_kavelija")
	fc.current = true
	fc.look_at_from_position(K.to_global(at - fw * 20.0 + Vector3(0, 5.0, 0) + fw.cross(Vector3.UP) * 8.0), K.to_global(at + fw * 6.0 + Vector3(0, 5.0, 0)), Vector3.UP)
	await _frames(10)
	await _snap("lyseo")
	fc.look_at_from_position(K.to_global(at + Vector3(0, 30.0, 0.01)), K.to_global(at), Vector3(fw.x, 0, fw.z))
	await _frames(10)
	await _snap("taulu_ylta")
	fc.current = false
	K.walker.activate_camera()
	main._hud.visible = true
	K.block_interact()
	# Humalassa ei.
	main.tilat.add("humala", 0.6)
	main._on_kajaani_acted("penkkarit")
	_ok(main._penkka_game == null and String(main._msg.text).contains("selvin päin"), "humalassa penkkareita ei kuvitella")
	main.tilat.add("humala", -1.0)
	var kello0: float = main.clock_min
	var mieli0: float = main.mielihyva
	var tila0: String = main.state
	main._on_kajaani_acted("penkkarit")
	g = main._penkka_game
	_ok(g != null and main.state == "minigame", "kyltiltä alkavat penkkarit")
	if g == null:
		return
	g.auto = true
	await _frames(20)
	var st: Dictionary = g.state()
	_ok(st.phase == "alku" and int(st.stock) == 50 and int(st.max) == 102, "alussa säkissä 50 ja pisteiden yläraja 102 (%d, %d)" % [int(st.stock), int(st.max)])
	print("PK kamera ", g._cam_off, " katse ", g._cam_look)
	await _snap("alku")
	var rp: Vector3 = g.truck().position
	await _shot("rekka_sivu", rp + Vector3(9.0, 3.0, -2.5), rp + Vector3(0, 2.0, -2.5))
	await _shot("rekka_ylta", rp + Vector3(0, 18.0, -2.5), rp + Vector3(0, 0, -2.5), false, Vector3(0, 0, -1))
	await _shot("rekka_taka", rp + Vector3(-2.0, 3.6, 7.0), rp + Vector3(0, 2.2, -2.0))
	await _shot("abit", rp + Vector3(3.6, 3.4, 1.0), rp + Vector3(0, 2.3, -2.6))
	await _shot("pelaaja", rp + Vector3(1.2, 3.2, -2.4), rp + Vector3(0, 2.4, 0.2))
	# Katu talvella: kummatkin julkisivurivit ja hanki.
	await _shot("katu_vasen", Vector3(2.0, 3.0, -60.0), Vector3(-9.0, 4.0, -80.0))
	await _shot("katu_oikea", Vector3(-2.0, 3.0, -150.0), Vector3(8.0, 5.0, -175.0))
	await _shot("hanki", Vector3(0.5, 1.6, -70.0), Vector3(-4.2, 0.6, -78.0))
	await _shot("risteys", Vector3(1.0, 6.0, -105.0), Vector3(0.0, 2.0, -130.0))
	await _shot("raatihuone", Vector3(4.0, 4.0, -320.0), Vector3(-26.0, 6.0, -352.0))
	# Yleisön lähikuvat.
	var kid := _find("lapsi")
	var gran := _find("mummo")
	var teach := _find("lehtori")
	var cop := _find("poliisi")
	var dog := _find("koira")
	var shop := _find("kauppias")
	for pair: Array in [["lapset", kid], ["mummo", gran], ["lehtori", teach], ["poliisi", cop], ["koira", dog], ["kauppias", shop]]:
		var q: Dictionary = pair[1]
		if q.is_empty():
			_vika("yleisöstä puuttuu " + String(pair[0]))
			continue
		var qp: Vector3 = q.pos
		var sd := float(q.side)
		await _shot(String(pair[0]), qp + Vector3(-sd * 3.2, 1.8, 2.2), qp + Vector3(0, 0.9 if q.kind != "koira" else 0.3, 0))
	# Tähtäin liikkuu ja pysyy rajoissa.
	g.test_aim = Vector2(1, 1)
	await _frames(90)
	g.test_aim = Vector2.ZERO
	var m: Vector3 = g.state().marker
	_ok(m.x <= 10.01 and m.x > 6.0 and (-m.z - float(g.state().s)) <= 16.01, "tähtäin liikkuu ja pysyy rajoissa (%.1f, %.1f)" % [m.x, -m.z - float(g.state().s)])
	# Pisteet: lapsi (+2 kahdesti, kolmas 0), pää, mummo, lehtori, ajorata, poliisi, koira, kauppias, ikkuna, hanki.
	var kp: Vector3 = kid.pos
	var spot := kp + Vector3(-float(kid.side) * 0.7, 0, 0)
	var r := await _throw_at(spot)
	_ok(r.ok and r.d == 2 and int(kid.got) == 1 and int(r.after.stock) == 49, "karkki lapsen eteen: +2 ja säkistä yksi pois (%+d)" % r.d)
	var huikkaus := String(kid.bubble.text)  # ennen kuvaa: kupla sammuu itsestään, ja kuva voi kestää hitaalla koneella pidempään
	await _frames(8)
	await _shot("kiinni", kp + Vector3(-float(kid.side) * 2.6, 1.5, 2.0), kp + Vector3(0, 0.8, 0))
	_ok(huikkaus != "", "lapsi huikkaa saadessaan (%s)" % huikkaus)
	r = await _throw_at(spot)
	_ok(r.d == 2 and int(kid.got) == 2, "toinen lapselle: +2 (%+d)" % r.d)
	g.set_points(50)  # pisteet eivät mene alle nollan: miinukset näkyvät vain plussalla
	var head_q := _find("aikuinen")
	r = await _throw_at(head_q.pos)
	_ok(r.d == -3 and int(r.after.stats.paahan) == 1 and head_q.st == "hit", "suoraan päähän: -3 (%+d)" % r.d)
	await _frames(6)
	await _shot("paahan", head_q.pos + Vector3(-float(head_q.side) * 2.6, 1.6, 2.0), head_q.pos + Vector3(0, 1.1, 0))
	var g2 := _find("mummo", func(q: Dictionary) -> bool: return int(q.got) == 0)
	var gp: Vector3 = g2.pos + Vector3(-float(g2.side) * 0.6, 0, -0.2)
	r = await _throw_at(gp)
	_ok(r.d == 3 and int(g2.got) == 1, "mummolle +3 (%+d)" % r.d)
	await _frames(10)
	await _shot("mummo_kiitos", g2.pos + Vector3(-float(g2.side) * 2.6, 1.6, 2.0), g2.pos + Vector3(0, 1.0, 0))
	var tp: Vector3 = teach.pos + Vector3(-float(teach.side) * 0.7, 0, 0.3)
	r = await _throw_at(tp)
	_ok(r.d == 4 and r.after.teacher == "kiitti", "lehtorille ensimmäinen: +4 (%+d)" % r.d)
	var tk := _find("lapsi", func(q: Dictionary) -> bool: return absf(float(q.pos.z) - float(teach.pos.z)) < 3.0 and int(q.got) < 2)
	r = await _throw_at(tp)
	_ok(tk.is_empty() or (r.d == 2 and r.after.teacher == "kiitti"), "kiitetty lehtori väistää vieressä odottavaa lasta: +2 (%+d)" % r.d)
	if not tk.is_empty():
		tk.got = 2
	r = await _throw_at(tp)
	_ok(r.d == -2 and r.after.teacher == "lahjonta", "lehtorille toinen on lahjontaa: -2 (%+d)" % r.d)
	var cp: Vector3 = cop.pos
	r = await _throw_at(Vector3(1.6, 0.02, cp.z + 3.0), 7.0)
	_ok(r.d == -4 and int(r.after.stats.ajoradalle) == 1 and String(cop.bubble.text) != "", "ajoradalle poliisin lähellä: -4 ja pilli (%+d)" % r.d)
	await _frames(6)
	await _shot("poliisi_pilli", cp + Vector3(-float(cop.side) * 4.0, 1.8, 3.0), cp + Vector3(-float(cop.side) * 1.0, 1.0, 0))
	r = await _throw_at(Vector3(-1.0, 0.02, -60.0))
	_ok(r.d == -2, "ajoradalle muualla: -2 (%+d)" % r.d)
	var dp: Vector3 = dog.pos
	r = await _throw_at(dp + Vector3(0, 0, -0.3))
	_ok(r.d == -3 and dog.st == "syo", "koiralle: -3 ja koira syö (%+d)" % r.d)
	await _frames(50)
	await _shot("koira_syo", dp + Vector3(-float(dog.side) * 2.5, 1.2, 1.6), dp + Vector3(0, 0.2, 0))
	var shp: Vector3 = shop.pos + Vector3(-float(shop.side) * 0.5, 0, 0.6)
	r = await _throw_at(shp)
	_ok(r.d == -1 and int(r.after.stats.kauppiaat) == 1, "kauppiaan rappuun: -1 (%+d)" % r.d)
	r = await _throw_at(Vector3(-9.9, 0.12, -100.0), 14.0)
	_ok(r.d == -1 and int(r.after.stats.ikkunaan) == 1, "näyteikkunaan: -1 (%+d)" % r.d)
	r = await _throw_at(Vector3(-4.1, 0.6, -57.0))
	_ok(r.d == 0 and int(r.after.stats.hankeen) == 1, "hankeen: 0 (%+d)" % r.d)
	_ok(_judge_miss.is_empty(), "renkaan väri vastaa pisteitä jokaisessa heitossa %s" % [_judge_miss])
	# Jäähy: kaksi heittoa peräkkäin, jälkimmäinen ei lähde.
	g.set_drive(40.0, 0.0)
	var a1: bool = g.throw_to(Vector3(5.5, 0.1, -50.0))
	var a2: bool = g.throw()
	_ok(a1 and not a2, "heittojen välillä jäähy")
	await _frames(6)
	await _snap("heitto")
	await _shot("heitto_lahi", g.truck().position + Vector3(2.8, 3.4, 2.6), g.truck().position + Vector3(0.2, 2.4, -0.5))
	await _frames(60)
	g.settle()
	# Botti ajaa koko reitin uudessa pelissä.
	g.quit()
	await _frames(5)
	var kello1: float = main.clock_min
	main.clock_min = kello0
	main._start_penkkarit(true)
	g = main._penkka_game
	g.bot = true
	await _frames(10)
	var shots := {"ajo": 40.0, "risteys_poliisi": 112.0, "kirkkokatu": 236.0}
	var t0 := Time.get_ticks_msec()
	var heitto_kuva := false
	while g != null and is_instance_valid(g) and g.state().phase != "loppu" and Time.get_ticks_msec() - t0 < 480000:
		var s := float(g.state().s)
		for k: String in shots.keys():
			if s > float(shots[k]):
				shots.erase(k)
				await _snap(k)
				break
		if not heitto_kuva and float(g.state().swing) > 0.3 and s > 60.0:
			heitto_kuva = true
			await _snap("ajo_heitto")
		if g.state().phase == "perilla" and not shots.has("perilla_otettu"):
			shots["perilla_otettu"] = 99999.0
			await _frames(60)
			await _snap("perilla")
		# Lisäaskelia: hitaalla koneella ruudun aika on rajattu, ja ajo (noin 130 s) ei muuten ehdi perille aikarajassa.
		for i in 6:
			if g.state().phase != "ajo":
				break
			g.tick(1.0 / 60.0)
		await get_tree().process_frame
	st = g.state()
	print("PK botti: %s" % str(st))
	_ok(st.phase == "loppu" and float(st.s) >= 329.0, "rekka pysähtyy Raatihuoneentorille (s %.1f)" % float(st.s))
	_ok(int(st.stats.paahan) == 0 and int(st.stats.ajoradalle) == 0 and int(st.stats.koiralle) == 0, "botti ei heitä päähän, ajoradalle eikä koiralle")
	_ok(int(st.kids) >= 18 and int(st.grans) >= 5, "botti antaa karkkia lapsille ja mummoille (%d / 20, %d / 6)" % [int(st.kids), int(st.grans)])
	var arvosana := String(st.grade)
	var pisteet := int(st.points)
	_ok(arvosana == "Kiitettävä" or arvosana == "Hyvä", "botin penkkarit vähintään hyvä (%s, %d)" % [arvosana, pisteet])
	_ok(float(st.time) > 80.0 and float(st.time) < 180.0, "ajo kestää 80–180 s (%.0f s)" % float(st.time))
	await _snap("loppu")
	var hetket0: int = int(main.endings.counts.get("penkkarit", 0))
	g.press_end()
	await _frames(5)
	_ok(main._penkka_game == null and main.state == tila0, "pelin jälkeen takaisin lyseolle (tila %s)" % main.state)
	# Kello kulkee pelin aikana (CLOCK_RATE); pelin jälkeen vähintään +20 min.
	var kulunut: float = main.clock_min - kello0
	_ok(kulunut >= 19.9 and kulunut <= maxf(20.0, (float(st.time) + 14.0) * main.CLOCK_RATE) + 3.0, "kello vähintään +20 min, ajon pituus mukaan (%.1f)" % kulunut)
	_ok(String(main._msg.text).contains(arvosana.to_lower()) and String(main._msg.text).contains(str(pisteet)), "viesti kertoo arvosanan (%s)" % main._msg.text)
	if arvosana != "Heikko":
		_ok(int(main.endings.counts.get("penkkarit", 0)) == hetket0 + 1 and main.mielihyva == minf(100.0, mieli0 + 5.0), "legendaarinen hetki kirjattu ja mielihyvä +5")
	await _frames(40)
	await _snap("jalkeen")
	# Toinen kerta ei tuo mielihyvää uudelleen.
	var mieli1: float = main.mielihyva
	main._start_penkkarit(true)
	g = main._penkka_game
	g.auto = true
	await _frames(5)
	g.set_points(70)
	g._phase = "loppu"
	g.press_end()
	await _frames(5)
	_ok(main.mielihyva == mieli1 and int(main.endings.counts.get("penkkarit", 0)) == hetket0 + 2, "uusinta kirjaa hetken, mutta mielihyvä vain kerran")
	# Kesken lopettaminen.
	main._start_penkkarit(true)
	g = main._penkka_game
	g.auto = true
	await _frames(10)
	g.quit()
	await _frames(5)
	_ok(main._penkka_game == null and main.state == tila0 and String(main._msg.text).contains("katkesi"), "lopetus kesken palauttaa lyseolle")
	print("PK valmis, vikoja ", vikoja)
