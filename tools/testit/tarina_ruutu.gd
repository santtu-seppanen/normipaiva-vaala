extends Node
## Ruudun tavoiterivi (quests.gd tavoite) ja vapaat pihahommat luvun 1 jälkeen (santun_hommat.gd vapaa).
## Ajo: aja.sh scene tarina_ruutu. Tarkistaa: jokaisella pääpolun pakollisella vaiheella on lyhyt teksti, tarina kulkee
## luvusta 1 lukuun 8 yksi askel kerrallaan, hommat vapautuvat Kaisuan auetessa (ei listaa, hermoja, tähtiä eikä luottamusta,
## vaan 5 mk ja maine +1), ja mopon avaimet eivät vaadi luottamusta. Kuvat: _arki, _vapaa.

const Hommat := preload("res://scripts/santun_hommat.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TR OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_" + nimi + ".png"))


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 900:
		await get_tree().process_frame
		tw += 1
	main._testi_hud = true
	main._hud.visible = true
	main.mokki.ensure_built()
	main._place_on_foot(main.mokki.porch_pos(3.0))
	main.walker_out.activate_camera()
	await _frames(60)
	_tekstit()
	await _vapaus()
	_polku()
	print("TR valmis, vikoja %d" % vikoja)


func _tekstit() -> void:
	var q = main.quests
	var n := 0
	for ch in q.CHAPTERS:
		if ch.get("parallel", false):
			continue
		for st in ch.steps:
			if st.get("optional", false):
				continue
			n += 1
			if not q.TAVOITE.has(st.id) or str(q.TAVOITE.get(st.id, "")).length() > 48:
				_ok(false, "vaiheen %s tavoiteteksti puuttuu tai on pitkä" % st.id)
	_ok(n > 30, "tavoiteteksti %d vaiheella" % n)


func _hud() -> String:
	main._update_hud()
	return main._stats.text


func _vapaus() -> void:
	var q = main.quests
	var t = q.tarina
	var h = main.hommat
	# Luku 1: hommapäivä kesken.
	for l in ["yo_1", "ilta_auki", "ilta_esitelty", "heippalappu"]:
		t.aseta_lippu(l)
	main.tilat.firsts.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja"])
	h.nights = 2
	main._hommat_morning()
	await _frames(5)
	_ok(h.active and not h.vapaa and h.tasks.size() == 3, "luvussa 1 on päivän lista (%s)" % [h.tasks])
	var hud := _hud()
	_ok(hud.begins_with("Tavoite: Santun pihahommat 0 / 3") and not "hermot" in hud and hud.count("Tavoite") == 1, "luvun 1 ruutu: '%s'" % hud.replace("\n", " | "))
	_ok(not "Viinakätkö" in hud and main._compass.has_viina, "viinakätkö on kompassissa, ei tekstinä")
	await _kuva("arki")
	h.done = h.tasks.duplicate()
	_ok(_hud().begins_with("Tavoite: Puhu Santulle") or _hud().begins_with("Tavoite: Korjaa"), "lista tehty: '%s'" % _hud().get_slice("\n", 0))
	h.done.clear()
	# Luku 1 tehdyksi kesken listan: hommat vapautuvat.
	h.hermo = 90.0
	main.mokki.sauna_fixed = true
	h.sauna_fixed = true
	t.aseta_lippu("hommat_ok")
	t.aseta_lippu("loylyt_juttu")
	main.tilat.firsts.append("savusauna_loylyt")
	_ok(q.luku_tehty(q.CHAPTERS[0], main.tilat.firsts, main.quest_flag), "luku 1 tehty")
	main._quest_ideas()
	_ok(h.vapaa and h.undone().is_empty() and h.hermo == 0.0, "hommat vapautuivat: lista ja hermot pois")
	h.add_hermo(50.0)
	h.tick(600.0)
	_ok(h.hermo == 0.0 and not h.furious(), "hermot eivät nouse eikä häätöä tule")
	hud = _hud()
	_ok(hud.begins_with("Tavoite: Puhu Santulle") and not "hommat" in hud, "ruutu Kaisuan auettua: '%s'" % hud.replace("\n", " | "))
	var vihje: String = main._talk_hello("santtu")
	_ok("Kaisua" in vihje, "Santtu vinkkaa Kaisuasta: '%s'" % vihje.left(60))
	_ok(_hud().begins_with("Tavoite: Käy Kaisuan isännän puheilla"), "vihjeen jälkeen '%s'" % _hud().get_slice("\n", 0))
	await _frames(5)
	await _kuva("vapaa")
	var id: String = h.lisa_avoimet(main.day)[0]
	var m0: float = main.money
	var ma0: float = main.maine
	var l0: float = t.arvo("luottamus")
	main._hommat_complete(id)
	_ok(is_equal_approx(main.money - m0, Hommat.VAPAA_PALKKA) and is_equal_approx(main.maine - ma0, Hommat.VAPAA_MAINE) and t.arvo("luottamus") == l0,
		"%s: raha %+.2f, maine %+.0f, luottamus %+.0f" % [id, main.money - m0, main.maine - ma0, t.arvo("luottamus") - l0])
	main._hommat_complete(id)
	_ok(is_equal_approx(main.money - m0, Hommat.VAPAA_PALKKA), "samasta hommasta ei makseta heti uudelleen")
	var n0: int = h.reviews.size()
	main.day += 1
	var rivit: Array = main._hommat_morning()
	_ok(h.active and h.undone().is_empty() and rivit.size() == 1, "aamulapussa ei listaa: %s" % [rivit])
	h.stop()
	main._quest_ideas()
	_ok(h.active and not h.lisa_avoimet(main.day).is_empty() and h.reviews.size() == n0, "hommat auki myös muualla nukutun yön jälkeen, ei arvosteluja")
	var txt: Array = main._talk_options().map(func(o): return o.text) if main._talk_who == "santtu" else []
	print("TR valikko %s" % [txt])


## Tarina alusta loppuun: tavoite vaihtuu vaihe kerrallaan eikä jää tyhjäksi näytöksen sisällä.
func _polku() -> void:
	var q = main.quests
	var firsts: Array = []
	var flags := {}
	var flag := func(n: String) -> bool: return flags.has(n) or q.tarina.lippu(n) and n == "tynnyrisauna_tehty"
	q.tarina.naytos = 1
	q.tarina.muuta("luottamus", -100.0)
	q.heard.clear()
	var tyhjia := 0
	for askel in 120:
		var rivi: String = q.tavoite(firsts, flag)
		var a: Array = []
		for c in q.open_steps(firsts, flag):
			if not c[0].get("parallel", false) and not c[1].get("optional", false):
				a = c
				break
		if a.is_empty():
			print("TR   näytös %d lopussa: '%s'" % [q.tarina.naytos, rivi])
			if q.tarina.naytos == 1:
				q.tarina.aseta_lippu("tynnyrisauna_tehty")
				_ok(q.mopo_avaimet_ehto(firsts, flag) == "ok" and q.tarina.arvo("luottamus") == 0.0 and q.tavoite(firsts, flag) == "Kysy Santulta mopon avaimia",
					"avaimet saa ilman luottamusta: '%s'" % q.tavoite(firsts, flag))
			if q.tarina.naytos >= 3:
				break
			q.tarina.naytos += 1
			continue
		tyhjia += int(rivi == "")
		print("TR   %s %s: %s" % [a[0].id, a[1].id, rivi])
		if not q.heard.has(a[1].id) and "|" in str(a[1].hint) and not str(a[1].hint).begins_with("flag:"):
			q.heard[a[1].id] = true
			continue
		q.heard[a[1].id] = true
		for osa in str(a[1].done).get_slice("|", 0).split("&"):
			if osa.begins_with("flag:"):
				flags[osa.trim_prefix("flag:")] = true
			else:
				firsts.append(osa.trim_prefix("firstp:").trim_prefix("first:"))
	_ok(tyhjia == 0 and q.tarina.naytos == 3, "tarina kulkee loppuun ilman tyhjää tavoitetta")
