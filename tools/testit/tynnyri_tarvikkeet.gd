extends Node
## Luku 3 Tynnyrisauna, tarvikkeet ja kuljetus (#164, tynnyrisauna.gd, quests.gd luku_tynnyri, main.gd _tynnyri_*,
## saw_game.gd lauta-tila, cutscene.gd tynnyri_kuljetus). Ajo: aja.sh scene tynnyri_tarvikkeet.
## Tarkistaa: T1 luku avautuu luvun 2 jälkeen Santun vihjeestä, keräysvaiheet näkyvät rinnakkain, T2 terva saunalle
## 20 l asti (ei rahaa), ylimenevä myydään Santulle, T3 laudat sahapukilla lauta-tilassa (kelvollinen mitta ja suora pää,
## liian lyhyt ei kelpaa), T4 isännän kysymys näkyy, mutta on pois päältä, kunnes tavarat ovat koossa, T5 kuljetus
## välianimaationa (lastaus, laavu, purku) ja lippu, T6 rikkinäinen sauna ei lämpiä ja ehjä näkyy korjattuna, T7 Santun
## repliikit, T8 tallennus ja vanha tallennus. Kuvat shot_dir-kansioon: lauta pukilla ja sahattuna, kuljetuksen kolme
## kohtaa, rikkinäinen sauna tarvikkeineen ja ehjä sauna lähikuvina.

const Quests := preload("res://scripts/quests.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const SawGame := preload("res://scripts/saw_game.gd")
const TervahautaGame := preload("res://scripts/tervahauta_game.gd")

var main
var shot_dir := ""
var vikoja := 0

const ARKI_FIRSTS := ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]
const KAISUA_FIRSTS := ["maatila_kaisua_isanta", "maatila_kaisua_niitto", "maatila_kaisua_karhous", "maatila_kaisua_paalaus",
	"maatila_kaisua_latoon", "maatila_kaisua_puinti", "maatila_kaisua_kuivuri", "maatila_kaisua_paalikauppa"]


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TT OK " + t)
	else:
		_vika(t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _t():
	return main.quests.tarina


func _shot(nimi: String) -> void:
	if shot_dir == "":
		return
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


func _active() -> String:
	var a: Array = main.quests.active_step(main.tilat.firsts, main.quest_flag)
	return a[1].id if not a.is_empty() else "-"


func _open() -> Array:
	return main.quests.open_steps(main.tilat.firsts, main.quest_flag).map(func(x: Array) -> String: return x[1].id)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	main._ensure_mopo_trip()
	main.clock_min = 12.0 * 60.0
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	var tyn0 = main.tynnyri
	main.tynnyri = TynnyriSauna.new()
	var firsts0: Array = main.tilat.firsts.duplicate()
	var money0: float = main.money
	var fixed0: bool = m.sauna_fixed
	m.sauna_fixed = true
	for f in ARKI_FIRSTS + KAISUA_FIRSTS:
		if not main.tilat.firsts.has(f):
			main.tilat.firsts.append(f)
	for l in ["ilta_esitelty", "hommat_ok"]:
		_t().aseta_lippu(l)
	_t().aseta("luottamus", 30.0)

	_t1()
	await _t2()
	await _t3()
	await _t4_t5()
	await _t6()
	_t7()
	_t8()

	main.quests = q0
	main.tynnyri = tyn0
	main.tilat.firsts = firsts0
	main.money = money0
	m.sauna_fixed = fixed0
	main._tynnyri_nakyma()
	print("TT tulos: %s" % ("kaikki kunnossa" if vikoja == 0 else "%d vikaa" % vikoja))


## T1: luku 3 avautuu luvun 2 jälkeen Santun vihjeestä; keräysvaiheet rinnakkain, kuljetus odottaa.
func _t1() -> void:
	var q = main.quests
	var ch: Dictionary = {}
	for c in Quests.CHAPTERS:
		if c.id == "luku_tynnyri":
			ch = c
	_ok(not ch.get("tulossa", false) and ch.steps.size() == 7, "T1 luku 3: vaiheita %d" % ch.steps.size())
	_ok(main._luku_tehty("luku2") and main._luku_tehty("luku7"), "T1 luvut 1 ja 2 tehty")
	_ok(_active() == "t_alku" and not main._tynnyri_auki(), "T1 avoin vaihe ennen vihjettä: %s" % _active())
	var line: String = q.hint_for("santtu", main.tilat.firsts, main.quest_flag)
	_ok(line == TynnyriSauna.SANTTU_VIHJE, "T1 Santun vihje: '%s'" % line.left(50))
	var avoimet := _open()
	_ok(main._tynnyri_auki() and _active() == "t_kuljetus" and "t_terva" in avoimet and "t_laudat" in avoimet
		and "t_vanteet" in avoimet and avoimet[-1] == "t_kuljetus", "T1 vihjeen jälkeen: aktiivinen %s, avoimet %s" % [_active(), avoimet])
	var d: Dictionary = q.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	var rivit: Array = []
	for c in d.chapters:
		if c.title.begins_with("3."):
			rivit = c.rows
	var teksti := str(rivit)
	_ok("0 / 20 l" in teksti and "0 / 12" in teksti, "T1 päiväkirjan edistyminen: %s" % teksti.left(220))


## T2: terva saunalle 20 litraan asti ilman rahaa, ylimenevä Santulle.
func _t2() -> void:
	var g := TervahautaGame.new()
	g._lit = true
	g.result = "ok"
	g.litres = 14
	var raha0: float = main.money
	main._terva_day = -1
	var msg: String = main._tervahauta_done(g)
	_ok(main.tynnyri.terva == 14 and is_equal_approx(main.money, raha0) and "Tynnyrisaunalle 14 l" in msg,
		"T2 ensimmäinen hauta: terva %d, raha %+.2f, '%s'" % [main.tynnyri.terva, main.money - raha0, msg])
	g.litres = 15
	msg = main._tervahauta_done(g)
	var myyty := roundi(9 * main.TERVA_PRICE)
	_ok(main.tynnyri.terva == 20 and is_equal_approx(main.money - raha0, myyty) and "Santulle" in msg and main.quest_flag("tynnyri_terva"),
		"T2 toinen hauta: terva %d, raha %+.2f (odotus %d), '%s'" % [main.tynnyri.terva, main.money - raha0, myyty, msg])
	g.free()


## T3: laudat sahapukilla lauta-tilassa.
func _t3() -> void:
	main.tynnyri.laudat = 10
	main._start_mokki_saw(true)
	await _frames(30)
	var sg: Node = null
	for c in main.mokki.get_children():
		if c.get_script() == SawGame:
			sg = c
	_ok(sg != null and sg.lauta, "T3 sahapeli lauta-tilassa")
	if sg == null:
		return
	# Tähtäys laudalle: kamera merkkaa 50 cm kohtaa.
	sg._pitch = -0.95
	await _frames(10)
	await _shot("tt_lauta_pukilla")
	var leikkaa := func(pituus: float, vino: bool) -> void:
		sg._cut_z = sg._end_z - pituus
		sg._phase = "saw"
		sg._crook = 0.2 if vino else 0.0
		sg._travel = 1.0
		sg._depth = sg._full() * 0.5
		sg._update_task()
		sg._update_saw(0.016)
	leikkaa.call(0.5, false)
	await _frames(6)
	await _shot("tt_lauta_sahaus")
	sg._depth = sg._full()
	sg._cut_through()
	_ok(sg.last_ok and is_equal_approx(sg.last_len, 0.5) and main.tynnyri.laudat == 11, "T3 50 cm lauta kelpaa: laudat %d" % main.tynnyri.laudat)
	await _frames(40)
	await _shot("tt_lauta_katkesi")
	leikkaa.call(0.3, false)
	sg._depth = sg._full()
	sg._cut_through()
	await _frames(40)
	_ok(not sg.last_ok and main.tynnyri.laudat == 11, "T3 30 cm ei kelpaa: laudat %d" % main.tynnyri.laudat)
	leikkaa.call(0.5, true)
	sg._depth = sg._full()
	sg._cut_through()
	await _frames(40)
	_ok(not sg.last_ok and main.tynnyri.laudat == 11, "T3 vino pää ei kelpaa: laudat %d" % main.tynnyri.laudat)
	leikkaa.call(0.48, false)
	sg._depth = sg._full()
	sg._cut_through()
	await _frames(40)
	_ok(main.tynnyri.laudat == 12 and main.quest_flag("tynnyri_laudat"), "T3 kaksitoista lautaa: %d" % main.tynnyri.laudat)
	sg._quit()
	await _frames(10)
	_ok(main.state == "ulkona", "T3 peli loppui: tila %s, viesti '%s'" % [main.state, main._msg.text])


## T4: isännän kysymys pois päältä ilman vanteita, päällä kun koossa. T5: kuljetus.
func _t4_t5() -> void:
	var k: Node3D = main.mokki.kaisua
	main.walker_out.global_position = k.to_global(k.site.isanta[0] + Vector3(2.0, 0.2, 0.0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(6)
	main._talk_open("isanta_kaisua", k.isanta)
	await _frames(2)
	var o: Array = main._talk_options("isanta_kaisua").filter(func(x: Dictionary) -> bool: return x.id == "isanta_tynnyri_vie")
	_ok(k.tynnyri == "kesken" and o.size() == 1 and not o[0].enabled, "T4 ilman vanteita: tila '%s', valinta %s" % [k.tynnyri, o])
	main._talk_box.close()
	main._talk_end()
	_t().aseta_lippu("kaisua_vanteet")
	await _frames(4)
	main._talk_open("isanta_kaisua", k.isanta)
	await _frames(2)
	o = main._talk_options("isanta_kaisua").filter(func(x: Dictionary) -> bool: return x.id == "isanta_tynnyri_vie")
	_ok(k.tynnyri == "koossa" and o.size() == 1 and o[0].enabled, "T4 koossa: valinta päällä")
	await _shot("tt_isanta_kysymys")
	main._talk_choose("isanta_tynnyri_vie")
	await _frames(2)
	_ok(main._tynnyri_odottaa, "T5 kuljetus odottaa keskustelun loppua")
	main._save_game()
	var cf := ConfigFile.new()
	cf.load(main.SAVE_PATH)
	_ok(cf.get_value("peli", "tynnyri_odottaa", false) == true, "T5 odotus tallentuu (V-236)")
	main.cutscene.test_pysayta = {"lastaus": true, "laavu": true, "purku": true}
	main._talk_box.close()
	main._talk_end()
	var tw := 0
	while not main.cutscene.busy and tw < 300:
		await get_tree().process_frame
		tw += 1
	_ok(main.cutscene.busy, "T5 välianimaatio alkoi")
	for kohta in ["lastaus", "laavu", "purku"]:
		tw = 0
		while main.cutscene.test_odottaa != kohta and tw < 3000:
			await get_tree().process_frame
			tw += 1
		_ok(main.cutscene.test_odottaa == kohta, "T5 kohta %s" % kohta)
		await _frames(20)
		await _shot("tt_kuljetus_" + kohta)
		if kohta == "laavu":
			_ok(not main.tynnyri.kuljetettu, "T5 laavulla kuorma vielä kärryssä")
		if kohta != "lastaus":
			var kk: Dictionary = main.cutscene.tynnyri_kamera.get(kohta, {})
			_ok(kk.get("ok", false) and int(kk.get("puita", 0)) > 0, "T5 %s: kamera puiden välissä (V-236) %s" % [kohta, kk])
		main.cutscene.test_pysayta.erase(kohta)
	tw = 0
	while main.cutscene.busy and tw < 2000:
		await get_tree().process_frame
		tw += 1
	await _frames(30)
	var sauna: Node3D = main.mopo_trip.neittava.barrel_body()
	_ok(not main.cutscene.busy and main.state == "ulkona" and main.tynnyri.kuljetettu and main.quest_flag("tynnyri_kuljetettu"),
		"T5 kuljetettu: tila %s" % main.state)
	_ok(_active() == "t_korjaus" and not main._tynnyri_auki() and k.tynnyri == "", "T5 seuraava vaihe %s" % _active())
	_ok(sauna.get_node("TynnyriRikki").visible and not sauna.get_node("TynnyriEhja").visible and sauna.get_node("TynnyriTarvikkeet").visible,
		"T5 laavulla rikkinäinen sauna ja tarvikekasa")
	_ok(main.cutscene.hide_nodes.find(k.isanta) == -1 and k.isanta.visible, "T5 isäntä palasi näkyviin")


## T6: rikkinäinen sauna ei lämpiä; lähikuvat rikkinäisestä ja ehjästä.
func _t6() -> void:
	main._barrel_sauna()
	await _frames(3)
	_ok(not main.cutscene.busy and "lahonnut" in main._msg.text, "T6 rikkinäiseen ei löylyjä: '%s'" % main._msg.text)
	var sauna: Node3D = main.mopo_trip.neittava.barrel_body()
	var cam := Camera3D.new()
	cam.fov = 50.0
	main.add_child(cam)
	var tf: Transform3D = sauna.global_transform
	cam.global_position = tf * Vector3(6.4, 2.4, 6.2)
	cam.look_at(tf * Vector3(0.6, 1.1, 0.2), Vector3.UP)
	cam.current = true
	main._hud.visible = false
	await _frames(10)
	await _shot("tt_sauna_rikki")
	cam.global_position = tf * Vector3(-1.5, 1.6, 6.0)
	cam.look_at(tf * Vector3(0.2, 1.2, 1.4), Vector3.UP)
	await _shot("tt_sauna_rikki_ovi")
	cam.global_position = tf * Vector3(4.6, 1.6, 3.6)
	cam.look_at(tf * Vector3(2.4, 0.3, 0.9), Vector3.UP)
	await _shot("tt_tarvikkeet")
	_t().aseta_lippu("tynnyrisauna_korjattu")
	main._tynnyri_nakyma()
	cam.global_position = tf * Vector3(6.4, 2.4, 6.2)
	cam.look_at(tf * Vector3(0.6, 1.1, 0.2), Vector3.UP)
	await _shot("tt_sauna_ehja")
	_ok(sauna.get_node("TynnyriEhja").visible and not sauna.get_node("TynnyriTarvikkeet").visible, "T6 korjattu: ehjä, ei kasaa")
	_t().aseta_lippu("tynnyrisauna_korjattu", false)
	main._tynnyri_nakyma()
	cam.queue_free()
	main._hud.visible = true
	main.player.activate_camera()


## T7: Santun repliikit seuraavasta tarvikkeesta.
func _t7() -> void:
	var t := TynnyriSauna.new()
	_ok(t.santtu_rivi(false) == TynnyriSauna.SANTTU_KESKEN[0], "T7 ensin terva")
	t.terva = 20
	_ok(t.santtu_rivi(false) == TynnyriSauna.SANTTU_KESKEN[1], "T7 sitten laudat")
	t.laudat = 12
	_ok(t.santtu_rivi(false) == TynnyriSauna.SANTTU_KESKEN[2] and t.santtu_rivi(true) == TynnyriSauna.SANTTU_KOOSSA, "T7 vanteet, koossa")
	t.kuljetettu = true
	_ok(t.santtu_rivi(true) == TynnyriSauna.SANTTU_PERILLA, "T7 perillä")
	_ok(t.lisaa_terva(5) == 0 and t.terva == 20, "T7 terva ei ylity")


## T8: tallennus ja vanha tallennus.
func _t8() -> void:
	var a := TynnyriSauna.new()
	a.terva = 17
	a.laudat = 5
	a.kuljetettu = true
	var cfg := ConfigFile.new()
	a.save_to(cfg)
	var b := TynnyriSauna.new()
	b.load_from(cfg)
	_ok(b.terva == 17 and b.laudat == 5 and b.kuljetettu, "T8 tallennus")
	var c := TynnyriSauna.new()
	c.load_from(ConfigFile.new())
	_ok(c.terva == 0 and c.laudat == 0 and not c.kuljetettu, "T8 vanha tallennus")
	var tt = main.quests.tarina
	_ok(not TynnyriSauna.korjattu(tt, true) and tt.naytos == 1, "T8 näytös 1: rikki")
	tt.nosta_naytos(2)
	_ok(TynnyriSauna.korjattu(tt, true) and not TynnyriSauna.korjattu(tt, false), "T8 näytös 2 väliaikaisesti ehjä")
