extends Node
## Mopon avaimet ja näytös I jalan (#160, docs/tarinarunko.md). Ajo: aja.sh scene tarina_mopo
## Tarkistaa: näytöksessä 1 mopoon ei nouse eikä Santun lavakyyti, taksi ja juna eivät lähde (raha ja kello ennallaan),
## avainten ehto (luvut, luottamus 49/50, tynnyrisaunan väliaikainen vakio), Santun avaimet kerran ja "Melekein",
## tallennus ja vanha tallennus (V-193: Vaalassa käyneen luvut ohitetuiksi, mopo auki), Santtu vastaan kerran (prologi),
## sammuminen ja _lose kuistille sekä häätö latoon (näytös 1) viimeisenä. Luvut TM-riveinä.

const Quests := preload("res://scripts/quests.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TM OK " + t)
	else:
		_vika(t)


func _kuvapolku(nimi: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_" + nimi + ".png")
	return "user://tarina_mopo_" + nimi + ".png"


func _t():
	return main.quests.tarina


## Funktion runko main.gd:stä (rakennetarkistukset).
func _runko(src: String, nimi: String) -> String:
	var a := src.find("\nfunc " + nimi + "(")
	if a < 0:
		return ""
	var b := src.find("\nfunc ", a + 5)
	return src.substr(a, b - a if b > 0 else -1)


## Pelille tuore tarinan tila (näytös 1), velkalähteet säilyvät.
func _tuore() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return main.state == "ulkona"


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func run() -> void:
	await _odota_ulkona(60.0)
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	main.mokki.ensure_built()  # mökki rakentuu laiskasti: mopo_parked ja Santun kupla tarvitaan
	var firsts0: Array = main.tilat.firsts.duplicate()
	# Odotusten aikana main._quest_ideas synkkaa näytöksen tilat.firsts-ensikerroista: testimaailman Vaala- ja
	# Kajaani-käynnit pois koko testin ajaksi (palautetaan lopuksi), ettei näytös nouse kesken.
	var ilman_vaalaa: Array = firsts0.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	main.tilat.firsts = ilman_vaalaa.duplicate()
	var sauna0: bool = main.mokki.sauna_fixed
	var h = main.hommat
	_tuore()
	_ok(_t().naytos == 1 and not main._mopo_auki(), "uusi peli: näytös %d, mopo auki %s" % [_t().naytos, main._mopo_auki()])
	# 1) K1, K2, K13: mopo näkyy pihassa, mutta siihen ei nouse; Santun lavakyyti ei käynnisty.
	var parked = main.mokki.mopo_parked
	_ok(parked != null and parked.visible, "K13 näytös 1: mopo pihassa näkyvissä %s" % [parked != null and parked.visible])
	for f in ["_mount_mopo", "_mopo_board"]:
		main._msg.text = ""
		main.call(f)
		var m: String = main._msg.text
		print("TM %s: player %s, viesti '%s'" % [f, main.player.name, m])
		_ok(main.player == main.walker_out and "Ansaitse se" in m, "K1 %s: pelaaja jalan, viesti '%s'" % [f, m])
		_ok("_naytos1_esto(MOPO_LUKOSSA)" in _runko(src, f), "K2 %s: este lähteessä" % f)
	h.active = true
	h.tasks = ["nurmi"]
	h.done = ["nurmi"]
	_ok(not main._santtu_offers_lava(), "K1 hommat tehty, näytös 1: lavakyyti %s" % main._santtu_offers_lava())
	h.done = []
	# 2) K3: taksi ja juna eivät lähde.
	for k in [["_taxi_retki", "manamansalo"], ["_juna_laituri", "kajaani"]]:
		var m0: float = main.money
		var c0: float = main.clock_min
		main._msg.text = ""
		main.call(k[0], k[1])
		var m: String = main._msg.text
		print("TM %s(%s): raha %.2f -> %.2f, kello %.1f -> %.1f, tila %s, menu %s, viesti '%s'" % [
			k[0], k[1], m0, main.money, c0, main.clock_min, main.state, main._menu_mode, m])
		_ok(main.money == m0 and main.clock_min == c0 and main.state == "ulkona" and main._menu_mode != "juna"
			and "Ilman mopoa" in m, "K3 %s: raha ja kello ennallaan, viesti '%s'" % [k[0], m])
	_ok("nosta_naytos(2)" in _runko(src, "_cheat_vaala"), "K3 huijauskoodi vaala nostaa näytöksen")
	# 3) K7, K8: avainten ehto (väliaikainen = true: luku 3 tehdyksi, kuten ennen #166; viimeiset kaksi ilman).
	# Luku 1 Arki (#161): ensikerrat, esittely ja hommapäivät mukaan.
	var arki := ["santtu", "homma_x", "savusauna_loylyt", "arki_kahvi", "arki_halko", "arki_kalja"]
	# Luku 2 Kaisua (#163): kaikki tilan työt; viimeinen (paalikauppa) on pakollinen, joten "ilman luku7" jättää sen pois.
	var kaisua: Array = []
	for tyo in ["isanta", "niitto", "karhous", "paalaus", "latoon", "puinti", "kuivuri", "kynto", "kivet", "aestys", "kylvo",
			"paalikauppa"]:
		kaisua.append("maatila_kaisua_" + tyo)
	var sauna := func(n: String) -> bool: return n in ["sauna_fixed", "ilta_esitelty", "hommat_3pv"]
	var q := Quests.new()
	var tulos := {}
	q.tarina.aseta("luottamus", 80.0)
	tulos["ei lukuja, 80"] = q.mopo_avaimet_ehto(arki, sauna, true)
	q.tarina.aseta("luottamus", 49.0)
	tulos["luvut, 49"] = q.mopo_avaimet_ehto(arki + kaisua, sauna, true)
	q.tarina.aseta("luottamus", 50.0)
	tulos["luvut, 50"] = q.mopo_avaimet_ehto(arki + kaisua, sauna, true)
	tulos["ilman luku7, 50"] = q.mopo_avaimet_ehto(arki + kaisua.slice(0, kaisua.size() - 1), sauna, true)
	tulos["ilman saunaa, 50"] = q.mopo_avaimet_ehto(arki + kaisua, func(_n: String) -> bool: return false, true)
	tulos["ei väliaik., 50"] = q.mopo_avaimet_ehto(arki + kaisua, sauna, false)
	q.tarina.aseta_lippu("tynnyrisauna_tehty")
	tulos["ei väliaik. + lippu, 50"] = q.mopo_avaimet_ehto(arki + kaisua, sauna, false)
	print("TM ehto: ", tulos, " TYNNYRI_VALIAIKAINEN=", Quests.TYNNYRI_VALIAIKAINEN)
	_ok(tulos.values() == ["luvut", "luottamus", "ok", "luvut", "luvut", "luvut", "ok"] and Luottamus.RAJA_MOPO == 50.0,
		"K7/K8 ehto %s" % [tulos.values()])
	# 4) K9, K13: Santun avaimet kerran ja Melekein. Pelin tila täyteen (palautetaan lopuksi).
	for x in arki + kaisua:
		if not x in main.tilat.firsts:
			main.tilat.firsts.append(x)
	main.mokki.sauna_fixed = true
	_t().aseta_lippu("ilta_esitelty")  # luku 1 Arki (#161): esittely tehty ja hommapäivät täynnä
	_t().aseta_lippu("hommat_ok")
	_t().aseta_lippu("tynnyrisauna_tehty")  # luku 3 Tynnyrisauna (#166): ensilöylyt käyty
	main._today.clear()
	var rikos_voittaa := false
	for r in main.rikos:
		if r.hello("santtu") != "":
			rikos_voittaa = true
	var hello := func() -> String: return main._santtu_trust_hello() if rikos_voittaa else main._talk_hello("santtu")
	_t().aseta("luottamus", 49.0)
	var h1: String = hello.call()
	var h2: String = hello.call()
	var naytos49: int = _t().naytos
	_t().aseta("luottamus", 50.0)
	var h3: String = hello.call()
	var h4: String = hello.call()
	print("TM avaimet: 49 '%s' / '%s', 50 '%s' / '%s', lippu %s, näytös %d (49: %d)" % [
		h1, h2.left(30), h3.left(40), h4.left(30), _t().lippu("mopo_avaimet"), _t().naytos, naytos49])
	_ok(h1 == main.SANTTU_MELEKEIN and h2 != main.SANTTU_MELEKEIN and naytos49 == 1, "K9 luottamus 49: Melekein kerran päivässä")
	_ok(h3 == main.SANTTU_AVAIMET and h4 != main.SANTTU_AVAIMET and _t().lippu("mopo_avaimet") and _t().naytos == 2,
		"K9 luottamus 50: avaimet kerran, lippu ja näytös 2")
	main._mount_mopo()
	var mp = main.mopo_trip.mopo if main.mopo_trip != null else null
	_ok(mp != null and main.player == mp, "K13 avainten jälkeen samassa istunnossa mopon selkään: player %s" % main.player.name)
	if mp != null and main.player == mp:
		await _odota(2.0)
		var kam := get_viewport().get_camera_3d()
		var vali: float = kam.global_position.distance_to(mp.global_position)
		_ok(vali > 3.0, "V-647 kamera mahtuu mopon taakse mökin takana: %.1f m" % vali)
		await Ruutu.kuva(self, _kuvapolku("mopon_selassa"))
		main._mopo_dismount()
		main._mopo_home()
	await _odota(0.3)
	# 5) K10, K11: tallennuksen kierros ja vanha tallennus (V-193).
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var q1 := Quests.new()
	q1.load_from(cfg)
	q1.sync([], func(_n: String) -> bool: return false)
	_ok(q1.tarina.lippu("mopo_avaimet") and q1.tarina.naytos == 2,
		"K10 kierros: lippu %s, näytös %d (ei laske)" % [q1.tarina.lippu("mopo_avaimet"), q1.tarina.naytos])
	var vanha := ConfigFile.new()
	Quests.new().save_to(vanha)
	vanha.erase_section("tarina_tila")
	for paikat in [["siitari"], ["lava"], ["mopokisa_voitto"]]:
		var qv := Quests.new()
		qv.load_from(vanha)
		qv.sync(paikat, func(_n: String) -> bool: return false)
		var d: Dictionary = qv.build(paikat, func(_n: String) -> bool: return false, [], func(_k: String) -> String: return "", 1)
		var otsikot: Array = d.chapters.map(func(c): return c.title)
		print("TM vanha %s: näytös %d, luvut %s" % [paikat, qv.tarina.naytos, otsikot])
		_ok(qv.tarina.naytos == 2 and otsikot.size() == 4 and "(ohitettu)" in otsikot[0] and "(ohitettu)" in otsikot[1]
			and otsikot[3] == "4. Vaala", "K11 vanha %s: näytös %d, luvut %s" % [paikat, qv.tarina.naytos, otsikot])
		if paikat == ["siitari"]:
			main.quests = qv
			_ok(main._mopo_auki(), "K11 vanha tallennus: mopo auki")
			main._mount_mopo()
			var mp2 = main.mopo_trip.mopo
			_ok(main.player == mp2, "K11 vanha tallennus: mopon selkään")
			if main.player == mp2:
				main._mopo_dismount()
				main._mopo_home()
			await _odota(0.3)
	# 6) K12: ensimmäinen ilta (prologi, arki.gd): sääntökupla on poistettu (V-203, V-210). Santtu tulee kerran vastaan
	# takapihalle ja huikkaa, ja ensimmäisenä yönä avaimet eivät lähde naulasta (V-324).
	_tuore()
	main.tilat.firsts = ilman_vaalaa.duplicate()
	main.mokki.sauna_fixed = sauna0
	h.active = false
	h.reviews = []
	await _odota_ulkona(20.0)
	var m = main.mokki
	main.clock_min = main.ALKU_KELLO
	m.santtu_go_home()
	var kt := 0.0
	while m.santtu_out() and kt < 30.0:
		await _odota(0.25)
		kt += 0.25
	# Alun paikka pihatien päässä (main.gd _resume_at_mokki), katse kuten uudessa pelissä.
	main.walker_out.global_position = m.gpos(main.Mokki.RIDE_LOCAL + Vector3(0, 0.3, 2.2))
	main.walker_out.rotation.y = main.alku_suunta()
	main.walker_out.velocity = Vector3.ZERO
	main.walker_out.activate_camera()
	main.arki.vastaan_ok = true  # testikohtauksissa vastaankävely vain pyydettäessä (arki.gd testi_ilman_prologia)
	var t := 0.0
	var huikka := 0.0
	while t < 25.0 and huikka == 0.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if m._bubble.text == main.ArkiRepliikit.VASTAAN:
			huikka = t
	t = 0.0
	while not m.santtu_arrived() and t < 10.0:  # huikka voi tulla kävellessä (pelaaja lähellä tai aikaraja)
		await get_tree().process_frame
		t += get_process_delta_time()
	var sp: Vector3 = m.santtu.position
	var perilla := _xz(sp, main.Arki.VASTAAN_LOCAL)
	print("TM K12 vastaan: huikka %.1f s, Santtu %.2f m vastaanpaikasta, lippu %s" % [huikka, perilla, _t().lippu("santtu_vastassa")])
	_ok(huikka > 0.0 and _t().lippu("santtu_vastassa") and perilla < 1.5,
		"K12 Santtu tulee vastaan ja huikkaa (%.1f s, %.2f m perillä)" % [huikka, perilla])
	# Näkyykö Santtu alun kamerasta: pää kuvan sisällä eikä mökin takana (säde kamerasta päähän).
	var cam: Camera3D = get_viewport().get_camera_3d()
	var paa: Vector3 = m.santtu.global_position + Vector3(0, 1.6, 0)
	var kuvassa := false
	var esteeton := false
	if cam != null:
		var vr: Rect2 = get_viewport().get_visible_rect()
		kuvassa = not cam.is_position_behind(paa) and vr.has_point(cam.unproject_position(paa))
		var sade := PhysicsRayQueryParameters3D.create(cam.global_position, paa)
		sade.exclude = [main.walker_out.get_rid()]
		var osuma: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(sade)
		esteeton = osuma.is_empty() or osuma.position.distance_to(paa) < 1.0
	print("TM K12 näkyvyys: kuvassa %s, esteetön %s" % [kuvassa, esteeton])
	_ok(kuvassa and esteeton, "K12 Santtu näkyy alun kamerasta (kuvassa %s, esteetön %s)" % [kuvassa, esteeton])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot=") and DisplayServer.get_name() != "headless":
			await load("res://tools/testit/ruutu.gd").kuva(self, arg.substr(7).replace(".png", "_vastaan.png"))
	m._bubble.text = ""
	var toinen := false
	t = 0.0
	while t < 6.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		toinen = toinen or m._bubble.text == main.ArkiRepliikit.VASTAAN
	_ok(not toinen, "K12 huikka ei toistu")
	# Avaimet: prologissa ei yöllä, ensimmäisen yön jälkeen kyllä (näytös 1, 22–05).
	main.clock_min = 23.5 * 60.0
	var yo_pro: bool = main._yo_avaimet()
	_t().aseta_lippu("yo_1")
	var yo_jalkeen: bool = main._yo_avaimet()
	_t().aseta_lippu("yo_1", false)
	main.clock_min = main.ALKU_KELLO
	_ok(not yo_pro and yo_jalkeen, "K12 avainvarkaus: prologissa %s, ensimmäisen yön jälkeen %s (V-324)" % [yo_pro, yo_jalkeen])
	_ok(not "_santtu_saanto_tick" in src, "K12 sääntökupla poistettu lähteestä")
	main.arki.vastaan_ok = false
	m.santtu_go_home()
	# 7) K6: sammuminen Kaisuan pihalla ja _lose -> kuisti (näytös 1).
	var lh: Dictionary = main.mokki.kaisua.lato_herays()
	main.walker_out.global_position = lh.pos + Vector3(4.0, 0.5, 0.0)
	await _odota(0.3)
	h.nights = 0
	_t().aseta_lippu("yo_1", false)  # K12 nukkui jo ensimmäisen yön: takaisin prologiin
	var yo_ennen: bool = _t().lippu("yo_1")
	main._pass_out()
	await _odota_ulkona(20.0)
	await _odota(0.5)
	# V-323: sammuminen näytöksessä 1 on ensimmäinen yö (yo_1) ja kasvattaa öitä, joten hommat alkavat aamulla.
	print("TM K6 yö: yo_1 %s -> %s, yöt %d, hommat %s" % [yo_ennen, _t().lippu("yo_1"), h.nights, h.tasks])
	_ok(not yo_ennen and _t().lippu("yo_1") and h.nights >= 1 and h.active,
		"K6 sammuminen prologissa: yo_1 ja yöt %d, hommat aamulla %s (V-323)" % [h.nights, h.active])
	var ks: Vector3 = main._koti_spawn()
	var e1 := _xz(main.walker_out.global_position, ks)
	main._lose("testi")
	await _odota(0.5)
	await _odota_ulkona(40.0)
	await _odota(0.5)
	var e2 := _xz(main.walker_out.global_position, ks)
	print("TM K6: sammuminen %.2f m, _lose %.2f m kuistilta, tila %s" % [e1, e2, main.state])
	_ok(e1 < 3.0 and e2 < 3.0, "K6 herätys kuistilta: sammuminen %.2f m, _lose %.2f m" % [e1, e2])
	# 8) K4 viimeisenä: häätö näytöksessä 1 latoon; K5 lähteestä.
	var ev := _runko(src, "_hommat_evict")
	var gm := ev.find("_gasthaus_morning(")
	var ma := ev.find("if not _vaalaan_paasee():")
	var lt := ev.find("_lato_yo", ma)
	var ret := ev.find("return", lt)  # näytöksen 1 haara palaa ennen Gasthausia
	_ok(ma > 0 and lt > ma and ret > lt and gm > ret, "K5 lähde: näytös 1 -> _lato_yo ja return, muuten _gasthaus_morning")
	_tuore()
	main._today.clear()
	h.active = true
	h.tasks = ["nurmi"]
	h.done = []
	_t().aseta("luottamus", 50.0)
	var day0: int = main.day
	main._hommat_evict()
	await _odota(3.0)
	await _odota_ulkona(20.0)
	await _odota(0.5)
	lh = main.mokki.kaisua.lato_herays()
	var el := _xz(main.walker_out.global_position, lh.pos)
	var dl: float = _t().arvo("luottamus") - 50.0
	print("TM K4: päivä %d -> %d, ladolta %.2f m, luottamus %+.0f, banned_day %d, tila %s, naytos %d" % [
		day0, main.day, el, dl, h.banned_day, main.state, _t().naytos])
	_ok(main.day == day0 + 1 and el < 3.0 and dl == -8.0 and h.banned_day == day0 and _t().naytos == 1,
		"K4 häätö latoon: päivä +%d, %.2f m ladolta, luottamus %+.0f" % [main.day - day0, el, dl])
	main.tilat.firsts = firsts0
	print("TM valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("TM OK kaikki tarkistukset")
