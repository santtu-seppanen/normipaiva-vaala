extends Node
## Santun neuvot ja huudot seuraavat edistymistä (V-625, #380; arki.gd mitas_nyt, main.gd _santtu_huuto, _ajan_rivit).
## Ajo: aja.sh scene santun_neuvot. N1 jokaisella näytöksen 1 pakollisella vaiheella on Santun neuvo, N2 "Mitäs nyt tehtäis?"
## neuvoo avoimen tarinavaiheen eikä sano "Tee mitä huvittaa", N3 heippapäivänä lappu vain saunan korjaukseen asti, N4 huudot
## vain tekemättömästä osasta, N5 huuto kuuluu vain pihalla, N6 ilta- ja paljujutut ajallaan, N7 aamulapussa ei "Kahvit on
## keitetty", kun kahvi on listalla. Rivit SN, viat TESTI VIKA.

const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Quests := preload("res://scripts/quests.gd")
const LUVUT_1_3 := ["luku2", "luku7", "luku_tynnyri"]

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("SN OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _paiva(tasks: Array) -> void:
	var h = main.hommat
	main.arki.heippa_day = -1
	main.clock_min = 10.0 * 60.0
	h.active = true
	h.tasks = tasks.duplicate()
	h.done = []
	h.progress.clear()
	h.hermo = 0.0
	main._set_carry("")
	main._hommat_prepare()


func _huudot() -> Array:
	var out := []
	for i in 60:
		var r: String = main._santtu_huuto()
		if not r in out:
			out.append(r)
	return out


func run() -> void:
	main.mokki.ensure_built()
	for i in 30:
		await get_tree().process_frame
	var a = main.arki
	var h = main.hommat
	var q = main.quests
	# N1: staattinen kattavuus.
	var puuttuu := []
	for ch: Dictionary in Quests.CHAPTERS:
		if not ch.id in LUVUT_1_3 or ch.id == "luku2":
			continue
		for st: Dictionary in ch.steps:
			if st.get("optional", false) or String(st.get("hint", "")).begins_with("santtu"):
				continue
			if not ArkiRepliikit.MITAS_VAIHE.has(st.id) and not st.id in ["t_terva", "t_laudat", "t_vanteet", "t_kuljetus", "t_korjaus"]:
				puuttuu.append(st.id)
	_ok(puuttuu.is_empty(), "N1 jokaisella pakollisella vaiheella on neuvo %s" % [puuttuu])
	# N2: luku 2 vaihe vaiheelta (luku 1 tehdyksi oikeilla lipuilla ja ensikerroilla).
	var t = q.tarina
	var liput0: Dictionary = t.liput.duplicate()
	var f0: Array = main.tilat.firsts.duplicate()
	var korjattu0: bool = main.mokki.sauna_fixed
	for f in ["heippalappu", "ilta_auki", "ilta_esitelty", "yo_1", "arki_vanha", "hommat_ok"]:
		t.liput[f] = true
	var naytos0: int = t.naytos
	t.naytos = 1  # testin alku voi olla myöhemmässä näytöksessä
	main.mokki.sauna_fixed = true
	main.tilat.firsts = ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt", "maatila_kaisua_isanta"]
	_paiva(["puut", "nurmi"])
	for id: String in ["m_niitto", "m_karhous", "m_paalaus", "m_latoon", "m_paalikauppa", "m_ketju"]:
		h.done = h.tasks.duplicate()
		var auki: Array = q.open_steps(main.tilat.firsts, main.quest_flag).map(func(o: Array) -> String: return o[1].id)
		var r: String = a.mitas_nyt("")
		_ok(id in auki and r == ArkiRepliikit.MITAS_VAIHE[id], "N2 %s (auki %s): '%s'" % [id, auki, r])
		h.done = []
		var r2: String = a.mitas_nyt("")
		_ok(r2.ends_with(ArkiRepliikit.MITAS_LISTA), "N2 %s, lista kesken: '%s'" % [id, r2])
		main.tilat.firsts.append("maatila_kaisua_" + id.trim_prefix("m_"))
	main.tilat.firsts = f0
	main.mokki.sauna_fixed = korjattu0
	t.naytos = naytos0
	t.liput = liput0
	# N3: heippapäivä.
	_paiva(["saunakorjaus", "puut"])
	a.heippa_day = main.day
	_ok(a.mitas_nyt("") == ArkiRepliikit.MITAS_HEIPPA, "N3 heippapäivä, sauna rikki: lappu")
	h.done = ["saunakorjaus"]
	var r3: String = a.mitas_nyt("")
	_ok(r3 != ArkiRepliikit.MITAS_HEIPPA and r3 != ArkiRepliikit.MITAS_VAPAA, "N3 sauna korjattu: '%s'" % r3)
	# N4: huudot.
	_paiva(["kahvi"])
	_ok(_huudot().size() == (Hommat.LINES.kahvi.huuto as Array).size(), "N4 kahvi tekemättä: %s" % [_huudot()])
	h.progress.kahvi_keitetty = true
	_ok(not "Kahvit on vielä keittämättä!" in _huudot(), "N4 kahvi keitetty: %s" % [_huudot()])
	main.mokki_int.set_dishes(0)
	_ok(not "Tiskit odottaa!" in _huudot(), "N4 tiskit tehty: %s" % [_huudot()])
	_paiva(["savusauna"])
	main.mokki.sauna_fire_on = true
	_ok(_huudot() == [""], "N4 saunan tuli palaa: ei huutoa %s" % [_huudot()])
	main.mokki.sauna_fire_on = false
	main.mokki.sauna_heated = true
	_ok(h.kommentit("savusauna", main._homman_tila("savusauna")).all(func(l: String) -> bool: return not "puuta" in l),
		"N4 kuuma kiuas: ei 'Lisää puuta'")
	main.mokki.sauna_heated = false
	_paiva(["saunakorjaus"])
	h.progress.kivet = true
	_ok(not "Kiuaskivet on rannan kivikasassa!" in _huudot(), "N4 kivet haettu: %s" % [_huudot()])
	# N5: kuuluvuus.
	_ok(main.HUUTO_M <= 60.0, "N5 huuto kuuluu %.0f m" % main.HUUTO_M)
	# N6: kellon, sään ja paljun mukaan.
	main.clock_min = 10.0 * 60.0
	main.mokki.tub_fire_on = false
	var aamu: Array = main._ajan_rivit(Mokki.SANTTU_AMBIENT)
	_ok(not aamu.any(func(l: String) -> bool: return l.begins_with("Ilta on") or l.begins_with("Palju lämpiää")), "N6 aamupäivä: %s" % [aamu])
	main.clock_min = 20.0 * 60.0
	var sade0: float = main.mokki.kaisua.rain_amount
	main.mokki.kaisua.rain_amount = 0.0
	_ok("Ilta on kaunis järvellä." in main._ajan_rivit(Mokki.SANTTU_AMBIENT), "N6 poutailta")
	main.mokki.kaisua.rain_amount = 1.0
	_ok(not "Ilta on kaunis järvellä." in main._ajan_rivit(Mokki.SANTTU_AMBIENT), "N6 sadeilta")
	main.mokki.kaisua.rain_amount = sade0
	# V-641: kahvia tarjotaan päivällä, ei illalla klo 22.43.
	var kahvi := func(l: String) -> bool: return "kahvia" in l.to_lower()
	main.clock_min = 12.0 * 60.0
	_ok(main._ajan_rivit(Mokki.SANTTU_LINES).any(kahvi) and main._ajan_rivit(Mokki.SANTTU_AMBIENT).any(kahvi), "N6 kahvia päivällä")
	main.clock_min = 22.0 * 60.0 + 43.0
	_ok(not main._ajan_rivit(Mokki.SANTTU_LINES).any(kahvi) and not main._ajan_rivit(Mokki.SANTTU_AMBIENT).any(kahvi), "N6 ei kahvia illalla")
	# N7: aamulappu.
	_paiva(["kahvi"])
	var lappu: Array = main._aamun_otsikot()
	_ok(not lappu.is_empty() and not lappu.any(func(l: String) -> bool: return "Kahvit" in l), "N7 kahvi hommana: %s" % [lappu])
	print("SN valmis, vikoja %d" % vikoja)
