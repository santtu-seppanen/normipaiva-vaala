extends Node
## Tarinan tila (scripts/tarina_tila.gd, quests.gd, #157). Ajo: aja.sh scene tarina_tila
## Tarkistaa: uusi peli (näytös 1, vain lippu arki_161 (#161), luottamus 0, vain Arki, tarinarivillä ei myöhempiä nimiä), mittarien rajaus
## ja näytöksen nousu vain ylöspäin, tallennuksen kierros (main._save_game -> uusi Quests.load_from, arvot täsmälleen samat)
## sekä vanhat tallennukset ilman [tarina_tila]-osiota: lukujen järjestys, ohitetut luvut ja johdettu näytös. Näytöksessä 1
## Vaala on lukossa (#160): lukkorivi, ei Vaala-vihjettä.

const Quests := preload("res://scripts/quests.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TT OK " + t)
	else:
		_vika(t)


func _titles(d: Dictionary) -> Array:
	return d.chapters.map(func(c): return c.title)


func _build(q, firsts: Array, flags: Array) -> Dictionary:
	return q.build(firsts, _lipuin(q, flags), [], func(_k: String) -> String: return "", 1)


## Ehto kuten main.gd quest_flag: annetut liput, tarinan liput ja hommapäivät (#161: vanhan tehdyn luvun hommat_ok).
func _lipuin(q, flags: Array) -> Callable:
	return func(n: String) -> bool:
		return n in flags or q.tarina.lippu(n) or (n == "hommat_3pv" and q.tarina.lippu("hommat_ok"))


## Vanha tallennus: Quests, jonka tallennuksesta [tarina_tila] on poistettu, ladataan ja synkataan.
func _vanha(firsts: Array, flags: Array) -> Array:
	var cfg := ConfigFile.new()
	Quests.new().save_to(cfg)
	cfg.erase_section("tarina_tila")
	var q := Quests.new()
	var uusi: bool = q.tarina.load_from(cfg)
	q.load_from(cfg)
	q.sync(firsts, _lipuin(q, flags))
	return [q, _build(q, firsts, flags), uusi]


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	# 1) Uusi peli (K4, K10).
	var q0 := Quests.new()
	var d0 := _build(q0, [], [])
	# Uusi peli asettaa kertasiirtojen liput heti (arki_161 luku 1 Arki, prologi_iv ensimmäinen ilta): ei siirtoa.
	_ok(q0.tarina.naytos == 1 and q0.tarina.liput.keys() == ["arki_161", "prologi_iv"] and q0.tarina.arvo("luottamus") == 0.0,
		"uusi peli: näytös %d, liput %s, luottamus %.0f" % [q0.tarina.naytos, q0.tarina.liput.keys(), q0.tarina.arvo("luottamus")])
	_ok(_titles(d0) == ["1. Arki"], "uusi peli luvut %s" % [_titles(d0)])
	var r0: String = d0.get("tarina_rivi", "")
	_ok(r0 != "" and not "Vaala" in r0 and not "Kajaani" in r0, "uusi peli tarinarivi '%s'" % r0)
	print("TT uusi peli rivi: ", r0)
	# Luku 3 ohitettu vanhassa tallennuksessa (V-565): tynnyrisauna on korjattu, joten Santtu tarjoaa ensilöylyjä ja laavun
	# porukka pääsee mukaan. Ei näytöksessä 1 eikä varastetulla mopolla, jolloin luku jatkuu.
	_ok(_vanha(["siitari"], [])[0].tarina.lippu("tynnyrisauna_korjattu"), "vanha tallennus Vaalassa: tynnyrisauna korjattu")
	_ok(not _vanha(["santtu"], [])[0].tarina.lippu("tynnyrisauna_korjattu"), "vanha tallennus Paapelissa: tynnyrisauna rikki")
	var qr := Quests.new()
	qr.tarina.aseta_lippu("mopo_varastettu")
	qr.tarina.nosta_naytos(2)
	qr.sync([], func(_n: String) -> bool: return false)
	_ok(not qr.tarina.lippu("tynnyrisauna_korjattu"), "varastettu mopo: tynnyrisauna yhä rikki")
	# 2) Mittarit ja näytös (K1, K2) pelin omaan tilaan. Testimaailmassa voi olla käyty Kajaanissa (näytös 3), joten pelille
	# vaihdetaan tuore tila velkalähteineen; kohdat 2-3 ajetaan ilman odotusta, ettei _quest_ideas ehdi synkata väliin.
	var vanha_q = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = vanha_q.tarina.lahteet
	var t = main.quests.tarina
	t.aseta("luottamus", 150)
	t.muuta("kuumuus", -5)
	t.aseta("helena", 42)
	t.aseta_lippu("testi")
	t.nosta_naytos(2)
	t.nosta_naytos(1)
	_ok(t.arvo("luottamus") == 100.0 and t.arvo("kuumuus") == 0.0 and t.arvo("helena") == 42.0,
		"rajaus: luottamus %.1f kuumuus %.1f helena %.1f" % [t.arvo("luottamus"), t.arvo("kuumuus"), t.arvo("helena")])
	_ok(t.naytos == 2 and t.lippu("testi"), "näytös %d (ei laske), lippu testi %s" % [t.naytos, t.lippu("testi")])
	# 3) Tallennuksen kierros (K3, K11).
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var q1 := Quests.new()
	q1.load_from(cfg)
	var t1 = q1.tarina
	var sama: bool = t1.naytos == t.naytos and t1.liput == t.liput and t1.mittarit == t.mittarit
	_ok(sama, "kierros: ennen %d %s %s, jälkeen %d %s %s" % [t.naytos, t.liput.keys(), t.mittarit, t1.naytos, t1.liput.keys(), t1.mittarit])
	var r1: String = _build(q1, [], []).tarina_rivi
	var luku: String = r1.split(" · ")[1] if r1.split(" · ").size() > 2 else "-"
	var l1: Array = t1.liput.keys()
	l1.sort()
	print("TT kierros: näytös %d %s | luku %s | luottamus %.0f kuumuus %.0f helena %.0f velka %.0f | liput %s | sama=%s" % [
		t1.naytos, t1.NAYTOKSET[t1.naytos - 1].nimi, luku, t1.arvo("luottamus"), t1.arvo("kuumuus"), t1.arvo("helena"),
		t.arvo("velka"), l1, sama])
	# 4) Vanhat tallennukset (K5-K9).
	var arki := ["santtu", "homma_x", "savusauna_loylyt"]
	var sauna := ["sauna_fixed"]
	var kaisua: Array = []
	for st in Quests.CHAPTERS[1].steps:
		kaisua.append(String(st.done).get_slice(":", 1))
	var r := _vanha([], [])
	_ok(not r[2] and r[0].tarina.naytos == 1 and _titles(r[1]) == ["1. Arki"], "vanha alku: näytös %d, luvut %s" % [r[0].tarina.naytos, _titles(r[1])])
	r = _vanha(arki + ["maatila_kaisua_isanta", "maatila_kaisua_niitto"], sauna)
	var chs: Array = r[1].chapters
	_ok(_titles(r[1]) == ["1. Arki", "2. Kaisua"] and chs[0].done and not chs[1].done and r[0].tarina.naytos == 1,
		"vanha luku2 tehty: luvut %s" % [_titles(r[1])])
	var tehdyt := 0
	for row in chs[1].rows if chs.size() > 1 else []:
		tehdyt += 1 if row[1] else 0
	_ok(chs[0].rows.size() == 4 and chs[0].rows.all(func(x): return x[1]) and tehdyt == 2,
		"vanha luku2: Arki %d riviä tehty, Kaisuassa tehtyjä %d" % [chs[0].rows.size(), tehdyt])
	var a: Array = r[0].active_step(arki + ["maatila_kaisua_isanta", "maatila_kaisua_niitto"], _lipuin(r[0], sauna))
	_ok(not a.is_empty() and a[0].id == "luku7", "vanha luku2: avoin vaihe %s" % [a[1].id if not a.is_empty() else "-"])
	r = _vanha(arki + kaisua, sauna)
	chs = r[1].chapters
	# Luku 3 (#166): ensimmäinen rivi näkyy vasta Santun vihjeestä (hint santtu|...), ja Vaalan lukkorivi vasta, kun
	# luku 3 on tehty (build: myöhempiä lukuja ei näytetä keskeneräisen jälkeen).
	_ok(_titles(r[1]) == ["1. Arki", "2. Kaisua", "3. Tynnyrisauna"] and chs[1].done and not chs[2].done and chs[2].rows.is_empty(),
		"vanha luku2+luku7: luvut %s, luku 3 %s" % [_titles(r[1]), chs[2].rows if chs.size() > 2 else "-"])
	r[0].heard["t_alku"] = true
	var dh := _build(r[0], arki + kaisua, sauna)
	_ok(dh.chapters.size() == 3 and dh.chapters[2].rows.size() >= 1 and String(dh.chapters[2].rows[0][0]).begins_with("Keskimmäisen laavun tynnyrisauna"),
		"vanha luku2+luku7 vihje kuultu: luku 3 %s" % [dh.chapters[2].rows if dh.chapters.size() > 2 else "-"])
	r[0].heard.erase("t_alku")
	# Näytös 1: mopo lukossa (#160), Vaala ei näy ennen lukua 3 eikä Santtu vihjaa mopolla Vaalaan (lukkorivi: tarina_paapeli).
	_ok(not r[1].more, "vanha luku2+luku7 näytös 1: ei lisää-merkkiä")
	a = r[0].active_step(arki + kaisua, _lipuin(r[0], sauna))
	_ok(not a.is_empty() and a[1].id == "t_alku", "vanha luku2+luku7 näytös 1: avoin vaihe %s (luku 3 Santun vihjeestä, ei Vaala-vihjettä)" % [
		a[1].id if not a.is_empty() else "-"])
	# Näytös 2 (avaimet saatu): Vaalan ensimmäinen vaihe auki ja Santun Vaala-vihje.
	r[0].tarina.nosta_naytos(2)
	a = r[0].active_step(arki + kaisua, _lipuin(r[0], sauna))
	_ok(not a.is_empty() and a[1].id == "siitari", "vanha luku2+luku7 näytös 2: avoin vaihe %s (Santun Vaala-vihje)" % [a[1].id if not a.is_empty() else "-"])
	var d2 := _build(r[0], arki + kaisua, sauna)
	_ok(_titles(d2) == ["1. Arki", "2. Kaisua", "3. Tynnyrisauna  (ohitettu)", "4. Vaala"],
		"vanha luku2+luku7 näytös 2: luvut %s" % [_titles(d2)])
	var vaala := ["siitari", "lava", "mopokisa_voitto"]
	r = _vanha(arki + vaala, sauna)
	chs = r[1].chapters
	_ok(r[0].tarina.naytos == 2 and _titles(r[1]) == ["1. Arki", "2. Kaisua  (ohitettu)", "3. Tynnyrisauna  (ohitettu)", "4. Vaala"]
		and not chs[3].done and chs[3].rows.size() == 5,  # #169: luku 4 laajeni, vanhan tallennuksen luku jatkuu osan 1 uusilla vaiheilla
		"vanha luku3 (3 vanhaa vaihetta) jatkuu: näytös %d, luvut %s, rivejä %d" % [r[0].tarina.naytos, _titles(r[1]), chs[3].rows.size()])
	print("TT luku3 rivi: ", r[1].tarina_rivi)
	r = _vanha(vaala + ["kajaani"], [])
	_ok(r[0].tarina.naytos == 3 and r[0].tarina.naytos_nimi() == "III Kajaani", "vanha kajaani: näytös %d" % r[0].tarina.naytos)
	print("TT valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("TT OK kaikki tarkistukset")
