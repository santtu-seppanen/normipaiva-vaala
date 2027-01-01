extends Node
## Luku 1 Arki (#161, docs/tarinarunko.md) ja ensimmäinen ilta (prologi, arki.gd). Ajo: aja.sh scene tarina_arki
## (logiikka; kuvat --shot-kansioon ta_*-nimillä, kun ikkuna on). Tarkistaa: K5 hommapäivät ja K6 laskuri, K3 uudet rivit
## vasta ensimmäisen puheen (ilta_auki) jälkeen, K13 luku tehty ilman kuistia, K15 vanhat tallennukset (Arki ja prologi:
## kertasiirrot), P1 prologin logiikka (vaiheet, HUD-rivit, tutkan merkit, "Mitäs nyt tehtäis?", heippalapun rivit,
## Santun poissaolo, HOMMIA_N, saunakorjauksen edistys yön yli, ideajono), P2 prologi pelissä (Santtu vastaan, ensimmäinen
## puhe, halot nuotiolle, iltakahvit Santulle, kannolle kehotus ja lappujuttu, nukkumaan, heippalappu ja Santtu Vaalassa
## klo 12 asti, paluu), K4 kanto (kalja kannolla, V-231), K11 kuistin ilta, K8 löylyjuttu ja viimeisenä K7 häätö.
## Luvut TA-riveinä.

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TA OK " + t)
	else:
		_vika(t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return main.state == "ulkona" and not main.cutscene.busy


## Pelille tuore tarinan tila (näytös 1, arki_161), velkalähteet säilyvät.
func _tuore() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet


## Ehto-callable ilman peliä: tarinan liput + annetut arvot.
func _flag(q, arvot: Dictionary) -> Callable:
	return func(n: String) -> bool:
		if arvot.has(n):
			return arvot[n]
		if n == "hommat_3pv":
			return q.tarina.lippu("hommat_ok")
		return q.tarina.lippu(n)


func _luku2_rivit(q, firsts: Array, flag: Callable) -> Array:
	var b: Dictionary = q.build(firsts, flag, [], func(_k: String) -> String: return "päivät 0/3, hyviä (≥ 3★) 0/2", 1)
	for ch in b.chapters:
		if ch.title.begins_with("1. Arki"):
			return ch.rows.map(func(r): return r[0])
	return []


func _rev(stars: Array) -> Array:
	var out: Array = []
	for i in stars.size():
		out.append({"day": i + 1, "stars": stars[i], "text": ""})
	return out


func _pos(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO


func run() -> void:
	await _odota_ulkona(60.0)
	main.mokki.ensure_built()
	var firsts0: Array = main.tilat.firsts.duplicate()
	var sauna0: bool = main.mokki.sauna_fixed
	var rev0: Array = main.hommat.reviews.duplicate()
	var food0: Dictionary = main.food.duplicate()
	var beers0: int = main.beers
	var clock0: float = main.clock_min
	# Testimaailman Vaala- ja Kajaani-käynnit pois, ettei näytös nouse kesken (kuten tarina_mopo).
	main.tilat.firsts = firsts0.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	_k5()
	_k3_k13()
	_k15()
	_p1()
	await _p2()
	await _k4()
	await _k11()
	await _k8()
	await _k7()  # viimeisenä: häätö vaihtaa päivän ja vie pelaajan latoon
	main.tilat.firsts = firsts0
	main.mokki.sauna_fixed = sauna0
	main.hommat.sauna_fixed = sauna0
	main.hommat.reviews = rev0
	main.food = food0
	main.beers = beers0
	main.clock_min = clock0
	main.arki.vastaan_ok = false
	print("TA tulos: %d vikaa" % vikoja if vikoja > 0 else "TA tulos: kaikki kunnossa")


## K5 ja K6: päivä = eri r.day (viimeisin arvio), ok = 3 päivää ja 2 hyvää.
func _k5() -> void:
	var tap := [[[3, 3, 1], true], [[3, 2, 2], false], [[5, 5], false], [[3, 2, 2, 4], true]]
	for t in tap:
		var r: Dictionary = Quests.hommat_ehto(_rev(t[0]))
		_ok(r.ok == t[1], "K5 %s -> päivät %d, hyviä %d, ok %s (odotus %s)" % [t[0], r.paivat, r.hyvat, r.ok, t[1]])
	var sama: Array = [{"day": 1, "stars": 1, "text": ""}, {"day": 1, "stars": 4, "text": ""}, {"day": 2, "stars": 3, "text": ""}]
	var rs: Dictionary = Quests.hommat_ehto(sama)
	_ok(rs.paivat == 2 and rs.hyvat == 2, "K5 sama päivä kahdesti: päivät %d, hyviä %d (viimeisin arvio)" % [rs.paivat, rs.hyvat])
	var h = main.hommat
	# Tähdet tehtyjen osuudesta (V-251): 4 hommaa -> 0/1/2/3/4 tehty = 1/2/3/4/5 tähteä, 3 hommaa -> 2/3 = 3.
	var t0: Array = h.tasks.duplicate()
	var d0: Array = h.done.duplicate()
	var a0: bool = h.active
	h.active = true
	var got := []
	h.tasks = ["a", "b", "c", "d"]
	for n in 5:
		h.done = h.tasks.slice(0, n)
		got.append(h.stars_now())
	h.tasks = ["a", "b", "c"]
	h.done = ["a", "b"]
	got.append(h.stars_now())
	h.tasks = t0
	h.done = d0
	h.active = a0
	_ok(got == [1, 2, 3, 4, 5, 3], "K5 tähdet tehtyjen osuudesta %s (odotus [1, 2, 3, 4, 5, 3])" % [got])
	h.reviews = _rev([3, 2])
	var p: String = main.quest_progress("hommat_3pv")
	_ok(p == "päivät 2/3, hyviä (≥ 3★) 1/2", "K6 laskuri '%s'" % p)
	_ok(not main.quest_flag("hommat_3pv"), "K5 quest_flag hommat_3pv 3/2: ei")
	h.reviews = _rev([3, 2, 1, 4])
	_ok(main.quest_flag("hommat_3pv"), "K5 quest_flag hommat_3pv 3/2/1/4: kyllä")
	h.reviews = []


## K3 ja K13: illan rivit näkyvät vasta ensimmäisen puheen (ilta_auki) jälkeen; kuisti ei estä lukua.
func _k3_k13() -> void:
	var q = Quests.new()
	var f := _flag(q, {"sauna_fixed": false})
	var nakyy := func(rivit: Array, alku: String) -> bool: return rivit.any(func(r): return String(r).begins_with(alku))
	var alku := _luku2_rivit(q, [], f)
	_ok(nakyy.call(alku, "Puhu Santulle pihalla"), "K3 uusi peli: rivi 'Puhu Santulle pihalla' (%s)" % [alku])
	var firsts: Array = ["santtu"]
	var ennen := _luku2_rivit(q, firsts, f)
	var uudet := ["Keitä iltakahvit", "Kanna halot", "Istu vieraan kannolle", "Nuku yö mökillä"]
	for u in uudet:
		_ok(not nakyy.call(ennen, u), "K3 ennen ensimmäistä puhetta ei riviä '%s'" % u)
	_ok(nakyy.call(ennen, "Kuuntele Santun ohjeet"), "K3 ohjerivi näkyy auki (%s)" % [ennen])
	# Tehty ensikerta ennen lippua ei näy sekään.
	var ennen_tehty := _luku2_rivit(q, firsts + ["arki_kahvi"], f)
	_ok(not nakyy.call(ennen_tehty, "Keitä iltakahvit"), "K3 tehty kahvi ei näy ennen ensimmäistä puhetta")
	q.tarina.aseta_lippu("ilta_auki")  # Santun ensimmäinen puhe (arki.gd hello) asettaa molemmat
	q.tarina.aseta_lippu("ilta_esitelty")
	q.heard["hommat"] = true  # hommavihje (heippalappu/aamun lappu)
	var jalkeen := _luku2_rivit(q, firsts, f)
	for u in uudet:
		_ok(nakyy.call(jalkeen, u), "K3 ensimmäisen puheen jälkeen rivi '%s'" % u)
	var hr: Array = jalkeen.filter(func(r): return String(r).begins_with("Tee Santun"))
	_ok(not hr.is_empty() and "päivät 0/3" in hr[0], "K6 hommarivi laskurilla: %s" % [hr])
	# Avoimet vaiheet: illan askareet ja yö, sitten hommat ennen saunaa (ei_esta).
	var os: Array = q.open_steps(firsts, f).map(func(a): return a[1].id)
	_ok(os.slice(0, 4) == ["halko", "kahvi", "kalja", "yo"] and os.find("hommat") >= 0 and os.find("hommat") < os.find("sauna"),
		"K3 open_steps järjestys %s" % [os])
	var a: Array = q.active_step(firsts, f)
	_ok(not a.is_empty() and a[1].id == "sauna", "aktiivinen vaihe ensimmäisen puheen jälkeen: %s" % [a[1].id if not a.is_empty() else "-"])
	# Ensimmäinen yö (yo_1) kuittaa Santun ja ohjeet, vaikka pelaaja ohitti ne (prologin voi ohittaa).
	var qy = Quests.new()
	qy.tarina.aseta_lippu("yo_1")
	var fy := _flag(qy, {})
	var kuitatut: Array = Quests.CHAPTERS[0].steps.filter(func(st): return st.id in ["santtu", "esittely", "yo"]).map(
		func(st): return Quests.check(st.done, [], fy))
	_ok(kuitatut == [true, true, true], "K3 yo_1 kuittaa santtu, esittely ja yo: %s" % [kuitatut])
	# K13: kaikki pakolliset tehty, kuisti ei -> luku tehty; ilman yhtä ensikertaa ei.
	var kaikki: Array = ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]
	var f13 := _flag(q, {"sauna_fixed": true, "hommat_3pv": true})
	var ch: Dictionary = Quests.CHAPTERS[0]
	_ok(q.luku_tehty(ch, kaikki, f13), "K13 luku2 tehty ilman kuistia")
	_ok(not q.luku_tehty(ch, kaikki.filter(func(x): return x != "arki_halko"), f13), "K13 ilman halkoa luku2 kesken")
	_ok(not q.luku_tehty(ch, kaikki, _flag(q, {"sauna_fixed": true, "hommat_3pv": false})), "K13 ilman hommapäiviä luku2 kesken")
	q.tarina.aseta_lippu("yo_1")  # yö nukuttu: avoin vaihe on hommat, ei yö
	var a2: Array = q.active_step(kaikki, _flag(q, {"sauna_fixed": true, "hommat_3pv": false}))
	_ok(not a2.is_empty() and a2[1].id == "hommat", "K14 hommat kesken: aktiivinen hommat, ei Kaisua (%s)" % [a2[1].id if not a2.is_empty() else "-"])
	var a3: Array = q.active_step(kaikki, f13)
	_ok(not a3.is_empty() and a3[0].id == "luku7", "K14 luku2 tehty: Kaisua aukeaa (%s)" % [a3[0].id if not a3.is_empty() else "-"])
	_ok(q.mopo_avaimet_ehto(kaikki, f13) != "luvut" or not q.luku_tehty(Quests.CHAPTERS[1], kaikki, f13), "K13 mopo_avaimet_ehto: %s" % q.mopo_avaimet_ehto(kaikki, f13))


## K15: vanha tallennus siirretään kerran sync:ssä (lippu arki_161 puuttuu) ja prologi siirra_prologi:ssa (prologi_iv).
func _k15() -> void:
	# Vanha tehty luku: Santtu, homma, sauna korjattu ja löylyt.
	var q = Quests.new()
	q.tarina.aseta_lippu("arki_161", false)
	q.tarina.aseta_lippu("prologi_iv", false)
	var firsts: Array = ["santtu", "homma_halot", "savusauna_loylyt"]
	var f := _flag(q, {"sauna_fixed": true})
	q.sync(firsts, f)
	_ok(q.tarina.lippu("arki_vanha") and q.tarina.lippu("hommat_ok") and q.tarina.lippu("loylyt_juttu") and q.tarina.lippu("ilta_esitelty"),
		"K15 vanha tehty: liput %s" % [q.tarina.liput.keys()])
	_ok(q.tarina.lippu("yo_1") and q.tarina.lippu("heippalappu") and q.tarina.lippu("prologi_iv"),
		"K15 vanha tehty: prologi eletty (yo_1, heippalappu, prologi_iv) %s" % [q.tarina.liput.keys()])
	_ok(q.luku_tehty(Quests.CHAPTERS[0], firsts, f), "K15 vanha tehty luku pysyy tehtynä")
	var rivit := _luku2_rivit(q, firsts, f)
	_ok(rivit.size() == 4, "K15 vanha tehty: 4 riviä (%d: %s)" % [rivit.size(), rivit])
	# Vanha kesken: Santtu tavattu, ei hommia.
	var q2 = Quests.new()
	q2.tarina.aseta_lippu("arki_161", false)
	q2.tarina.aseta_lippu("prologi_iv", false)
	var f2 := _flag(q2, {"sauna_fixed": false})
	q2.sync(["santtu"], f2)
	_ok(q2.tarina.lippu("arki_vanha") and not q2.tarina.lippu("hommat_ok") and not q2.tarina.lippu("loylyt_juttu"),
		"K15 vanha kesken: liput %s" % [q2.tarina.liput.keys()])
	for id in ["esittely", "kahvi", "halko", "kalja", "yo"]:
		var st: Dictionary = Quests.CHAPTERS[0].steps.filter(func(s): return s.id == id)[0]
		_ok(Quests.check(st.done, ["santtu"], f2), "K15 vanha kesken: %s ei lukitse" % id)
	var r2 := _luku2_rivit(q2, ["santtu"], f2)
	_ok(not r2.any(func(r): return String(r).begins_with("Keitä iltakahvit") or String(r).begins_with("Kuuntele Santun")),
		"K15 vanha kesken: ei uusia rivejä (%s)" % [r2])
	# Uusi peli: ei siirtoa, prologi edessä.
	var q3 = Quests.new()
	q3.sync(["santtu"], _flag(q3, {}))
	_ok(not q3.tarina.lippu("arki_vanha") and not q3.tarina.lippu("yo_1"), "K15 uusi peli: ei arki_vanha eikä yo_1")
	# Prologin siirto ilman Santun tapaamista: myöhempi päivä tai nukuttu yö = eletty ilta; muuten uusi polku.
	var q4 = Quests.new()
	q4.tarina.aseta_lippu("prologi_iv", false)
	q4.sync([], _flag(q4, {}))
	var ennen_lopullista: bool = q4.tarina.lippu("prologi_iv")
	q4.siirra_prologi([], true)
	_ok(not ennen_lopullista and q4.tarina.lippu("yo_1") and q4.tarina.lippu("heippalappu") and q4.tarina.lippu("ilta_auki")
		and q4.tarina.lippu("ilta_esitelty") and q4.tarina.lippu("prologi_iv"),
		"K15 vanha päivä 2 ilman Santtua: siirretty kerran latauksessa (%s)" % [q4.tarina.liput.keys()])
	var q5 = Quests.new()
	q5.tarina.aseta_lippu("prologi_iv", false)
	q5.siirra_prologi([], false)
	_ok(q5.tarina.lippu("prologi_iv") and not q5.tarina.lippu("yo_1"),
		"K15 kesken ensimmäisen illan (päivä 1, ei öitä): uusi polku (%s)" % [q5.tarina.liput.keys()])
	q5.siirra_prologi(["santtu"], true)
	_ok(not q5.tarina.lippu("yo_1"), "K15 siirto vain kerran (prologi_iv)")


## Mökin kohta tutkan merkin lähellä (vaakaetäisyys).
func _merkki(merkit: Array, kohta: Vector3, r := 1.0) -> bool:
	return merkit.any(func(mk: Array) -> bool:
		var p: Vector3 = mk[0]
		return Vector2(p.x - kohta.x, p.z - kohta.z).length() < r)


## Kuva ruudusta --shot-kansioon (ikkunalla), nimi ta_<nimi>.png. HUD (tavoiterivit, tutka, lappu) näkyy kuvassa myös
## --nohud-ajossa (main.gd _testi_hud).
func _kuva(nimi: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			main._testi_hud = true
			main._hud.visible = true
			await get_tree().process_frame
			await get_tree().process_frame
			await load("res://tools/testit/ruutu.gd").piirra(self)
			var polku: String = arg.substr(7).get_base_dir().path_join("ta_%s.png" % nimi)
			(await load("res://tools/testit/ruutu.gd").otos(self)).save_png(polku)
			main._testi_hud = false
			print("TA kuva ", polku)


## P1: prologin logiikka ilman odotuksia (arki.gd vaihe, tavoite_rivit, merkit, mitas_nyt, heippalappu, poissaolo).
func _p1() -> void:
	_tuore()
	var a = main.arki
	var h = main.hommat
	var m = main.mokki
	var t = main.tilat
	var q = main.quests.tarina
	var c0: float = main.clock_min
	var day0: int = main.day
	h.reviews = []
	h.active = false
	t.firsts = t.firsts.filter(func(x): return not x in ["arki_kahvi", "arki_halko", "arki_kalja"])
	main._set_carry("")
	main.clock_min = main.ALKU_KELLO
	_ok(a.prologi() and a.vaihe() == "puhu" and a.tavoite_rivit() == ["Tavoite: Puhu Santulle"],
		"P1 tahti 1: prologi %s, vaihe '%s', HUD %s" % [a.prologi(), a.vaihe(), a.tavoite_rivit()])
	var mk: Array = a.merkit()
	_ok(mk.size() == 1 and _merkki(mk, m.santtu.position, 0.1) and mk[0][2] == "!" and mk[0][1] != Color(0.95, 0.7, 0.15),
		"P1 tutkassa merkki Santun kohdalla, ei rajan keltainen (%s)" % [mk])
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Puhu Santulle"), "P1 HUD-rivi '%s'" % main._stats.text.left(40))
	_ok(main._talk_options("santtu").all(func(o: Dictionary) -> bool: return o.id != "juttu"), "P1 prologissa ei 'Mitä kuuluu?'")
	q.aseta_lippu("ilta_auki")
	q.aseta_lippu("ilta_esitelty")
	var rivit: Array = a.tavoite_rivit()
	_ok(a.vaihe() == "askareet" and rivit == ["Tavoite: Kanna halot nuotiolle"],
		"P1 tahti 2: %s" % [rivit])
	mk = a.merkit()
	_ok(mk.size() == 2 and _merkki(mk, Mokki.HALKO_LOCAL) and _merkki(mk, Mokki.DOOR_LOCAL), "P1 merkit halkopino ja tuvan ovi")
	main._set_carry("halot")
	mk = a.merkit()
	_ok(_merkki(mk, Mokki.NUOTIO_LOCAL) and not _merkki(mk, Mokki.HALKO_LOCAL), "P1 halot sylissä: merkki nuotiolla")
	main._set_carry("")
	_ok(a.mitas_nyt("") == ArkiRepliikit.MITAS_ASKAREET, "P1 mitäs nyt: askareet")
	t.first("arki_halko", 0.0)
	rivit = a.tavoite_rivit()
	_ok(rivit == ["Tavoite: Keitä iltakahvit ja vie Santulle"] and a.mitas_nyt("") == ArkiRepliikit.MITAS_KAHVI,
		"P1 halot tehty: tavoite ja mitäs nyt kahvi (%s)" % [rivit])
	q.aseta_lippu("ilta_kahvi")
	_ok(a.vaihe() == "nukkumaan" and a.tavoite_rivit() == ["Tavoite: Mene nukkumaan (kerrossänky tuvassa)"]
		and _merkki(a.merkit(), Mokki.DOOR_LOCAL) and a.mitas_nyt("") == ArkiRepliikit.MITAS_NUKKUMAAN,
		"P1 tahti 3: %s" % [a.tavoite_rivit()])
	# Myöhään (klo 22) nukkumaan, vaikka askareet ovat kesken.
	q.aseta_lippu("ilta_kahvi", false)
	t.firsts.erase("arki_halko")
	main.clock_min = 22.5 * 60.0
	_ok(a.vaihe() == "nukkumaan", "P1 klo 22.30 askareet kesken: vaihe '%s'" % a.vaihe())
	main.clock_min = main.ALKU_KELLO
	# Rauhoitus: avaimet ja kauppa-auto.
	main.clock_min = 23.5 * 60.0
	_ok(not main._yo_avaimet(), "P1 avainvarkaus estetty ensimmäisenä yönä (V-324)")
	main.clock_min = main.ALKU_KELLO
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_ok("cutscene.busy or arki.prologi():" in src, "P1 kauppa-auto ei tule prologissa (lähde)")
	_ok(not "Korkkikansio alkaa tästä" in src, "P1 korkin kaksoisviesti pois (lähde)")
	_ok("nurmi_kivet" in src, "P1 nurmen kivet eivät jaa saunakorjauksen kivet-avainta (lähde)")
	# V-326: näytöksen 1 nälkävihje ei osoita lukittuun Vaalaan (savustimen vihje samalla ehdolla, lähde).
	var nalka0: bool = "nalka" in t.chosen
	if not nalka0:
		t.chosen.append("nalka")
	var nv0: float = t.value("nalka")
	t.add("nalka", -2.0)
	main._today.erase("nalka_ajatus")
	main._msg_time = 0.0
	main._hunger_thought()
	var nalkaviesti: String = main._msg.text
	t.add("nalka", nv0 - t.value("nalka"))
	if not nalka0:
		t.chosen.erase("nalka")
	# Prologissa kauppa-auto ei tule: vihjeet sanovat "huomenna".
	_ok(nalkaviesti.begins_with("Vatsa kurnii") and "huomenna käy kauppa-auto" in nalkaviesti and not "Gasthaus" in nalkaviesti,
		"P1 nälkävihje prologissa: '%s' (V-326)" % nalkaviesti)
	_ok('"K-Marketista" if _mopo_auki() else ("huomenna kauppa-autosta" if arki.prologi() else "kauppa-autosta")' in src,
		"P1 savustimen vihje kauppa-autoon näytöksessä 1, prologissa huomenna (lähde, V-326)")
	# Ideaviestit jonoon heippalappuun asti (päivinä 1–2), sitten porrastetusti.
	main._quest_ideas()  # tuore tila: tiedossa olevat kirjataan hiljaa
	main.quests.known.erase("korkit")
	var korkki0: bool = "korkki" in t.firsts
	if not korkki0:
		t.firsts.append("korkki")
	a.idea_jono.clear()
	main._quest_ideas()
	if main.day < 3:
		_ok(a.idea_jono == ["korkit"], "P1 idea jonossa prologissa: %s" % [a.idea_jono])
	else:
		print("TA P1 ideajono ei tarkistettu (päivä %d >= 3)" % main.day)
	if not korkki0:
		t.firsts.erase("korkki")
	a.idea_jono.clear()
	# Ensimmäinen yö: prologi päättyy.
	q.aseta_lippu("yo_1")
	_ok(not a.prologi() and a.vaihe() == "" and a.tavoite_rivit().is_empty() and a.merkit().is_empty(),
		"P1 yö nukuttu: ei tavoiteriviä eikä merkkejä")
	# Heippalappu: ensimmäinen hommapäivä.
	_ok(Hommat.HOMMIA_N == [2, 3, 4], "P1 HOMMIA_N %s" % [Hommat.HOMMIA_N])
	var fixed0: bool = h.sauna_fixed
	h.sauna_fixed = false
	var n0: int = h.nights
	h.nights = 1
	h.sauna_edistys = {}
	h.start_day()
	_ok(h.active and h.tasks.size() == 2 and h.tasks[0] == "saunakorjaus" and h.tasks[1] in Hommat.HELPOT,
		"P1 ensimmäinen hommapäivä: %s (sauna + helppo)" % [h.tasks])
	_ok(a.heippa_nyt(), "P1 heippalappu näytetään")
	var hr: Array = a.heippa_rivit()
	var tekstit: Array = hr.map(func(r) -> String: return String(r[0]) if r is Array else String(r))
	var kyna: Array = hr.filter(func(r) -> bool: return r is Array)
	var koukut: Array = tekstit.filter(func(x: String) -> bool: return x.begins_with("  – "))
	print("TA P1 heippalappu: ", tekstit)
	_ok(tekstit.slice(0, 3) == ArkiRepliikit.HEIPPA_ALKU and tekstit.back() == ArkiRepliikit.HEIPPA_LOPPU,
		"P1 lapun alku ja loppu")
	_ok(kyna.size() == 2 and String(kyna[0][0]).contains(ArkiRepliikit.HEIPPA_SAUNA) and kyna[0][1] == a.KYNA,
		"P1 lapussa ruskeat hommarivit (sauna ensin): %s" % [kyna])
	_ok(koukut.size() <= 2 and (koukut.is_empty() or "Jos ehit:" in tekstit), "P1 enintään 2 koukkua: %s" % [koukut])
	_ok(not tekstit.any(func(x: String) -> bool: return "Tämän päivän hommat" in x or "hermot" in x), "P1 ei vanhan lapun rivejä")
	main.quests.heard.erase("sauna")
	var s5: Dictionary = Quests.SIDE.filter(func(x): return x.id == "santtu5")[0]
	var ennen5: bool = Quests.check(s5.known, [], main.quest_flag)
	a.heippa_naytetty()
	a.heippa_lappu = hr  # main.gd _new_day tallentaa rivit (repun "Santun lappu")
	_ok(q.lippu("heippalappu") and a.heippa_day == main.day and main.quests.heard.get("sauna", false) and not a.heippa_nyt(),
		"P1 heippalappu kirjattu (lippu, päivä %d, saunavihje kuultu)" % a.heippa_day)
	_ok(not ennen5 and Quests.check(s5.known, [], main.quest_flag), "P1 Viisi tähteä tiedoksi vasta heippalapun jälkeen")
	_ok(a.mitas_nyt("vihje") == ArkiRepliikit.MITAS_HEIPPA, "P1 mitäs nyt heippapäivänä: lappu")
	# Santtu Vaalassa klo 12 asti.
	main.clock_min = 8.0 * 60.0
	var p8: bool = a.santtu_poissa()
	main.clock_min = 12.5 * 60.0
	var p12: bool = a.santtu_poissa()
	main.clock_min = 8.0 * 60.0
	main.day += 1
	var huomenna: bool = a.santtu_poissa()
	main.day = day0
	_ok(p8 and not p12 and not huomenna, "P1 Santtu poissa klo 8 %s, klo 12.30 %s, huomenna %s" % [p8, p12, huomenna])
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 3.0))
	main._update_hud()
	_ok("Tavoite: Santun pihahommat 0 / 2" in main._stats.text, "P1 HUD poissa: '%s'" % main._stats.text.replace("\n", " | "))
	mk = a.merkit()
	# Kahvihomman merkki on piilossa poissaolon ajan (kuppia ei voi viedä), joten arvonta voi jättää yhden merkin.
	var mk_n: int = 1 if "kahvi" in main.hommat.tasks else 2
	_ok(mk.size() == mk_n and mk.all(func(x: Array) -> bool: return x[2] == "H" and x[1] == a.HOMMA_MERKKI)
		and _merkki(mk, Mokki.KIVI_LOCAL), "P1 hommamerkit ruskeina, saunakorjaus kivikasalla: %s" % [mk])
	_ok(main.inventory_items().any(func(it: Dictionary) -> bool: return it.get("use", "") == "santun_lappu"),
		"P1 repussa Santun lappu heippapäivänä")
	# Saunakorjauksen edistys säilyy yön yli (V-325), kunnes sauna on kunnossa.
	h.progress["korjaus"] = {"kiuas": true}
	h.progress["kivet"] = true
	h.nights = 2
	h.start_day()
	var sailyi: bool = h.progress.get("kivet", false) and h.progress.get("korjaus", {}).has("kiuas")
	h.sauna_talteen()
	var cfg := ConfigFile.new()
	cfg.set_value("mokki", "sauna_edistys", h.sauna_edistys)
	var luettu: Dictionary = cfg.get_value("mokki", "sauna_edistys", {})
	_ok(sailyi and h.tasks.size() == 3 and luettu.get("korjaus", {}).has("kiuas"),
		"P1 saunakorjaus jatkuu seuraavana päivänä (%s, hommia %d)" % [h.progress, h.tasks.size()])
	main._save_game()  # oma tallennusavain (V-325): pelin tallennus kirjoittaa edistyksen
	var tal := ConfigFile.new()
	var tal_ok: bool = tal.load(main.SAVE_PATH) == OK
	var tal_e: Dictionary = tal.get_value("mokki", "sauna_edistys", {}) if tal_ok else {}
	_ok(tal_e.get("kivet", false) and tal_e.get("korjaus", {}).has("kiuas"), "P1 tallennuksessa sauna_edistys %s (V-325)" % [tal_e])
	h.sauna_fixed = true
	h.start_day()
	_ok(not h.progress.has("korjaus") and h.sauna_edistys.is_empty(), "P1 korjattu sauna: edistys pois")
	# Palautus.
	h.sauna_fixed = fixed0
	h.nights = n0
	h.stop()
	h.sauna_edistys = {}
	a.heippa_day = -1
	a.palannut = false
	a.heippa_lappu = []
	main.clock_min = c0


## P2: prologi pelissä uudesta pelistä klo 19: Santtu vastaan, ensimmäinen puhe, halot, kahvit, kanto, uni ja heippalappu.
func _p2() -> void:
	await _odota_ulkona(30.0)
	_tuore()
	var a = main.arki
	# Uusi peli: illan rivit nollaan. Ne tallentuvat (arki.gd save_to), ja testin HOME on ajojen yhteinen, joten
	# edellisen ajon yö toi kehotuksen ja lappujutun valmiiksi sanotuiksi (P2 punaisella toisesta ajosta alkaen).
	a.ilta_rivit = 0
	var h = main.hommat
	var m = main.mokki
	var t = main.tilat
	var q = main.quests.tarina
	h.reviews = []
	h.stop()
	h.nights = 0
	h.sauna_edistys = {}
	m.sauna_fixed = false  # ensimmäisen hommapäivän lapussa savusauna ensin
	h.sauna_fixed = false
	t.firsts = t.firsts.filter(func(x): return not x in ["arki_kahvi", "arki_halko", "arki_kalja", "santtu"])
	main._set_carry("")
	main.clock_min = main.ALKU_KELLO
	m.santtu_go_home()
	var kt := 0.0
	while m.santtu_out() and kt < 30.0:
		await _odota(0.25)
		kt += 0.25
	# Tahti 1: alun paikka pihatien päässä (main.gd _resume_at_mokki), Santtu tulee vastaan.
	main.walker_out.global_position = m.gpos(Mokki.RIDE_LOCAL + Vector3(0, 0.3, 2.2))
	main.walker_out.rotation.y = main.alku_suunta()
	main.walker_out.velocity = Vector3.ZERO
	main.walker_out.activate_camera()
	a.vastaan_ok = true
	var tt := 0.0
	var huikka := 0.0
	while tt < 25.0 and huikka == 0.0:
		await _odota(0.1)
		tt += 0.1
		main.clock_min = main.ALKU_KELLO
		if m._bubble.text == ArkiRepliikit.VASTAAN:
			huikka = tt
	_ok(huikka > 0.0 and q.lippu("santtu_vastassa"), "P2 Santtu vastaan ja huikkaa (%.1f s)" % huikka)
	await _odota(1.0)
	await _kuva("vastaan")
	# Ensimmäinen puhe: pelaaja kävelee Santun luo (1,5 m) ja puhuu; puheikkuna, illan askareet auki.
	var sp: Vector3 = m.santtu.position
	_pos(sp + Vector3(0, 0, -1.5))
	var kohti: Vector3 = m.santtu.global_position - main.walker_out.global_position
	main.walker_out.rotation.y = atan2(-kohti.x, -kohti.z)
	main.walker_out.activate_camera()
	await _odota(0.5)
	main._talk_open("santtu", m.santtu)
	await _odota(0.3)
	var ids: Array = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	# Puheikkuna (dialogue_box): --nohud-ajossa ikkuna voi olla piilossa, joten tarkistetaan puhuja ja liput.
	_ok(main._talk_box.speaker == main.TALKERS.santtu[0] and q.lippu("ilta_auki") and q.lippu("ilta_esitelty") and "santtu" in t.firsts,
		"P2 ensimmäinen puhe avaa illan (puhuja %s, ilta_auki %s, ilta_esitelty %s, santtu %s)" % [main._talk_box.speaker,
		q.lippu("ilta_auki"), q.lippu("ilta_esitelty"), "santtu" in t.firsts])
	_ok("mitas_nyt" in ids and not "juttu" in ids, "P2 valinnat prologissa %s" % [ids])
	await _kuva("puhe")
	main._talk_box.close()  # sulkeminen kutsuu main._talk_end (closed-signaali)
	await _odota(0.5)
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Kanna halot nuotiolle"), "P2 HUD illan askareet: '%s'" % main._stats.text.left(60).replace("\n", " | "))
	var paluu := 0.0
	while (m.santtu_out() or not m.santtu.current().begins_with("Sitting")) and paluu < 40.0:
		await _odota(0.25)
		paluu += 0.25
	_ok(not m.santtu_out(), "P2 Santtu palasi kannolle puheen jälkeen (%.1f s)" % paluu)
	# Halot: poiminta ei kirjaa, nuotioon latominen kirjaa.
	_pos(Mokki.HALKO_LOCAL + Vector3(0, 0, 1.0))
	await _odota(0.5)
	main._hommat_logic(true, func(l: Vector3, _r: float) -> bool: return l == Mokki.HALKO_LOCAL)
	_ok(main._carry == "halot" and not "arki_halko" in t.firsts, "P2 halot syliin, ei vielä kirjattu (kanto %s)" % main._carry)
	main._update_hud()
	await _kuva("halot")
	_pos(Mokki.NUOTIO_LOCAL + Vector3(0, 0, 1.2))
	await _odota(0.3)
	main._nuotio_logic(true)
	_ok("arki_halko" in t.firsts and main._carry == "", "P2 halot nuotioon kirjaa arki_halko")
	# Kahvi: keitin tuvassa (kuppi käteen ulos mennessä), sitten Santulle.
	main._on_mokki_acted("kahvi")
	_ok("arki_kahvi" in t.firsts and h.progress.get("kahvi_keitetty", false), "P2 iltakahvit keitetty (arki_kahvi, kuppi)")
	_ok(h.progress.get("kahvi_keitetty", false) and not h.progress.get("kahvi_vietu", false), "P2 kuppi lähtee käteen ulos mennessä")
	main._set_carry("kahvi")  # main.gd _on_mokki_exited antaa kupin samalla ehdolla
	var mk: Array = a.merkit()
	_ok(_merkki(mk, m.santtu.position, 0.1), "P2 kuppi kädessä: merkki Santun kohdalla")
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.6))
	await _odota(0.3)
	ids = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	var vastaus: Array = main._on_santtu_menu("kahvi") if "kahvi" in ids else ["", ""]
	_ok(vastaus[0] == ArkiRepliikit.KAHVI_KIITOS and q.lippu("ilta_kahvi") and main._carry == "",
		"P2 Anna kahvit: '%s', ilta_kahvi %s" % [vastaus[0], q.lippu("ilta_kahvi")])
	_ok(a.askareet_tehty() and a.vaihe() == "nukkumaan", "P2 askareet tehty, vaihe '%s'" % a.vaihe())
	# Kehotus kannolle ja lappujuttu istuessa.
	var it := 0.0
	while (a.ilta_rivit & 1) == 0 and it < 5.0:
		await _odota(0.1)
		it += 0.1
	_ok((a.ilta_rivit & 1) != 0 and m._bubble.text == ArkiRepliikit.ISTU, "P2 Santtu: istu kannolle ('%s')" % m._bubble.text.left(30))
	main.beers = 1
	a.istu(true)
	# Aika mitataan samoin kuin peli (arki.gd _istu_t): ruutujen deltojen summana. Ajastinsilmukka (0,2 s kierros)
	# jäi kuormitetulla koneella lyhyeksi, kun ruutu on yli 0,2 s (V-346). Sallittu ero on yksi ruutu, koska testi
	# ja peli aloittavat laskun eri ruuduissa.
	var lt := 0.0
	var pisin := 0.0
	while (a.ilta_rivit & 2) == 0 and lt < 10.0:
		await get_tree().process_frame
		var d := get_process_delta_time()
		lt += d
		pisin = maxf(pisin, d)
	_ok((a.ilta_rivit & 2) != 0 and lt >= a.ISTU_JUTTU_S - maxf(0.5, pisin) and m._bubble.text == ArkiRepliikit.LAPPU_JUTTU,
		"P2 lappujuttu istuessa (%.1f s, pisin ruutu %.2f s)" % [lt, pisin])
	await _kuva("kanto")
	a.nouse()
	main._update_hud()
	_ok(main._stats.text.begins_with("Tavoite: Mene nukkumaan"), "P2 HUD nukkumaan: '%s'" % main._stats.text.left(50))
	await _kuva("nukkumaan")
	# Nukkumaan: yö, aamulla heippalappu ja Santtu Vaalassa.
	var day0: int = main.day
	main._on_mokki_slept()
	await _odota(2.0)
	await _odota_ulkona(40.0)
	await _odota(1.0)
	print("TA P2 aamu: päivä %d -> %d, kello %.0f, hommat %s, heippa_day %d, lappu näkyy %s" % [day0, main.day,
		main.clock_min, h.tasks, a.heippa_day, main._note.is_showing()])
	_ok(q.lippu("yo_1") and not a.prologi() and main.day == day0 + 1, "P2 yö nukuttu: yo_1, päivä +%d" % (main.day - day0))
	_ok(q.lippu("heippalappu") and a.heippa_day == main.day and main._note.is_showing() and not a.heippa_lappu.is_empty(),
		"P2 heippalappu aamulla (näkyy %s)" % main._note.is_showing())
	_ok(h.active and h.tasks.size() == 2 and h.tasks[0] == "saunakorjaus", "P2 ensimmäinen hommapäivä %s" % [h.tasks])
	_ok(a.santtu_poissa() and not m.santtu.visible, "P2 Santtu Vaalassa (näkyvissä %s)" % m.santtu.visible)
	# Illan repliikit (kehotus kannolle, lappujuttu) eivät tule ruutuviestinä aamulla jonosta.
	await _odota(4.0)
	var aamuviesti: String = main._msg.text
	_ok(not "Santtu: " in aamuviesti, "P2 aamulla ei illan repliikkiä ruudulla ('%s')" % aamuviesti.left(60))
	await _kuva("heippalappu")
	main._update_hud()
	_ok("Tavoite: Santun pihahommat 0 / 2" in main._stats.text, "P2 HUD: '%s'" % main._stats.text.replace("\n", " | "))
	var hermo0: float = h.hermo
	await _odota(2.0)
	_ok(h.hermo == hermo0 and not m.santtu.visible, "P2 poissa: hermot eivät nouse (%.2f -> %.2f), Santtu piilossa" % [hermo0, h.hermo])
	main._msg.text = ""
	main.use_item("santun_lappu")
	_ok(main._note.is_showing(), "P2 repun lappu näyttää heippalapun uudelleen")
	# Paluu klo 12: Santtu kävelee pihatien päästä kannolle ja huikkaa.
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.0, 0, 6.0))
	main.clock_min = 12.0 * 60.0 + 1.0
	var pt := 0.0
	while not a.palannut and pt < 3.0:
		await _odota(0.1)
		pt += 0.1
	await _odota(0.5)
	_ok(a.palannut and not a.santtu_poissa() and m.santtu.visible and m._bubble.text == ArkiRepliikit.PALUU,
		"P2 paluu klo 12 (näkyvissä %s, kupla '%s')" % [m.santtu.visible, m._bubble.text.left(30)])
	await _kuva("paluu")
	main._update_hud()
	_ok("Santun pihahommat" in main._stats.text and not "hermot" in main._stats.text, "P2 paluun jälkeen tavoite ilman hermoja")
	a.vastaan_ok = false
	h.stop()
	m.santtu_go_home()


## K4: kahvi kirjautuu keitettäessä ja halot nuotioon latoessa (ei sidontaa lippuun); kalja kannolla.
func _k4() -> void:
	var t = main.tilat
	var q = main.quests.tarina
	t.firsts = t.firsts.filter(func(x): return not x in ["arki_kahvi", "arki_halko", "arki_kalja"])
	q.aseta_lippu("ilta_esitelty", false)
	main._on_mokki_acted("kahvi")
	_ok("arki_kahvi" in t.firsts, "K4 kahvi kirjaa arki_kahvi myös ennen ohjeita")
	q.aseta_lippu("ilta_esitelty")
	main._set_carry("")
	main._hommat_logic(true, func(l: Vector3, _r: float) -> bool: return l == Mokki.HALKO_LOCAL)
	_ok(not "arki_halko" in t.firsts and main._carry == "halot", "K4 halko pinosta ei kirjaa (kanto %s)" % main._carry)
	main._nuotio_logic(true)
	_ok("arki_halko" in t.firsts and main._carry == "", "K4 halot nuotioon kirjaa arki_halko")
	main._set_carry("")
	# Kanto: vihje, istuminen kalja kädessä ja nousu.
	_pos(Mokki.GUEST_LOCAL + Vector3(0, 0, -0.6))
	await _odota(0.3)
	main.beers = 2
	var near := func(l: Vector3, r: float) -> bool:
		var lp: Vector3 = main.mokki.to_local(main.player.global_position)
		return Vector2(lp.x - l.x, lp.z - l.z).length() < r
	main._hint.text = ""
	_ok(main.arki.kanto(false, near) and "Istu kannolle" in main._hint.text, "K4 kannon vihje '%s'" % main._hint.text)
	main.arki.kanto(true, near)
	await _odota(0.5)
	var w = main.walker_out
	_ok(main.arki.istuu and w.seated and main.beers == 1, "K4 istuu kannolla, kalja auki (oluita %d)" % main.beers)
	_ok("arki_kalja" in t.firsts, "K4 kalja kannolla kirjaa arki_kalja")
	var root: Vector3 = main.mokki.to_global(main.mokki.guest_seat())
	var bodyp: Vector3 = w._body.global_position
	_ok(bodyp.distance_to(root) < 0.05, "K4 hahmon juuri kannolla (%.3f m)" % bodyp.distance_to(root))
	var etu: Vector3 = -w.global_transform.basis.z
	var nuotiolle: Vector3 = (main.mokki.to_global(Mokki.kanto_etu(Mokki.GUEST_LOCAL)) - main.mokki.to_global(Vector3.ZERO)).normalized()
	_ok(etu.dot(nuotiolle) > 0.95, "K4 kasvot nuotiolle (%.2f)" % etu.dot(nuotiolle))
	var setu: Vector3 = -main.mokki.santtu.global_transform.basis.z
	var snuotiolle: Vector3 = (main.mokki.to_global(Mokki.kanto_etu(Mokki.SANTTU_LOCAL)) - main.mokki.to_global(Vector3.ZERO)).normalized()
	_ok(not main.mokki.santtu.current().begins_with("Sitting") or setu.dot(snuotiolle) > 0.95, "K4 Santtu kasvot nuotiolle (%.2f)" % setu.dot(snuotiolle))
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok("Nouse" in main._hint.text, "K4 istuessa vihje '%s'" % main._hint.text)
	main.arki.kanto(true, near)
	await _odota(0.3)
	_ok(not main.arki.istuu and not w.seated, "K4 nousi kannolta")
	# Automaattinen nousu tilan vaihtuessa.
	main.arki.istu(false)
	main.state = "cutscene"
	main.arki.tick(0.016)
	main.state = "ulkona"
	_ok(not main.arki.istuu and not w.seated, "K4 nousee tilan vaihtuessa")
	# V-231: ilman kaljaa Santtu tarjoaa ensimmäisen, vain kerran; Santun ollessa poissa vihje kauppa-autosta.
	var sv: bool = main.mokki.santtu.visible
	var pu: Node = main.mokki.puuhat
	var pm := pu.process_mode
	pu.process_mode = Node.PROCESS_MODE_DISABLED  # puuhastelu ei vie Santtua kannolta kesken tarkistuksen
	main.mokki.santtu.visible = true
	main.mokki.santtu_go_home()
	var st := 0.0
	while main.mokki.santtu_out() and st < 30.0:
		await _odota(0.25)
		st += 0.25
	t.firsts.erase("arki_kalja")
	main.beers = 0
	_pos(Mokki.GUEST_LOCAL + Vector3(0, 0, -0.6))
	await _odota(0.3)
	main._hint.text = ""
	_ok(main.arki.kanto(false, near) and "Santtu tarjoaa" in main._hint.text,
		"V-231 Santtu tarjoaa kaljan kannolla ('%s', Santtu %.1f m kannosta)" % [main._hint.text,
		main.arki._xz(main.mokki.santtu.position, Mokki.GUEST_LOCAL)])
	main.arki.kanto(true, near)
	await _odota(0.5)
	# Avatun pullon korkki voi voittaa uuden kaljan (main.gd _korkki, satunnainen): voittopullo ei ole vika.
	var voitto: bool = "VOITIT PULLON" in main._msg.text or main._msg_queue.any(func(x: Array) -> bool:
		return "VOITIT PULLON" in str(x[0]))
	if voitto:
		main.beers = 0
	_ok(main.arki.istuu and "arki_kalja" in t.firsts and main.beers == 0,
		"V-231 Santun kalja kannolla kirjaa arki_kalja (istuu %s, oluita %d)" % [main.arki.istuu, main.beers])
	main.arki.nouse()
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok(not "Santtu tarjoaa" in main._hint.text, "V-231 tarjous vain kerran ('%s')" % main._hint.text)
	t.firsts.erase("arki_kalja")
	main.mokki.santtu.visible = false
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok("kauppa-auto" in main._hint.text, "V-231 Santtu poissa: vihje kauppa-autosta ('%s')" % main._hint.text)
	main.mokki.santtu.visible = sv
	pu.process_mode = pm
	if not "arki_kalja" in t.firsts:
		t.firsts.append("arki_kalja")


## K11: kuistin ilta. Aamulla syöty ei kuluta lippua, illalla laukeaa kerran, Santun kala ei ole oma.
func _k11() -> void:
	var a = main.arki
	var q = main.quests.tarina
	q.aseta_lippu("ilta_kuisti", false)
	_pos(Vector3(0, 0, 8.0))
	main.mokki.santtu_go_home()
	await _odota(0.5)
	main.clock_min = 10.0 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not q.lippu("ilta_kuisti") and not main.cutscene.busy and a.oma_kala == 0, "K11 aamun kala ei laukaise (oma %d)" % a.oma_kala)
	main.clock_min = 19.0 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 0
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not q.lippu("ilta_kuisti") and not main.cutscene.busy, "K11 Santun antama kala ei laukaise")
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	_ok(q.lippu("ilta_kuisti"), "K11 illan oma kala asettaa lipun")
	var t := 0.0
	while not main.cutscene.busy and t < 5.0:
		await _odota(0.1)
		t += 0.1
	_ok(main.cutscene.busy, "K11 kuistin välikohtaus alkaa (%.1f s)" % t)
	print("TA K11 tila: state %s at_mokki %s kuisti_t %.1f" % [main.state, main._at_mokki(), a._kuisti_t])
	var vapaa := await _odota_ulkona(90.0)
	_ok(vapaa and main.player.controls_enabled, "K11 välikohtaus päättyy pihalle (tila %s)" % main.state)
	main.clock_min = 19.5 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not main.cutscene.busy, "K11 toinen oma kala ei toista")
	q.aseta_lippu("ilta_kuisti", false)
	a.syoty("makkara")
	_ok(q.lippu("ilta_kuisti"), "K11 makkara illalla laukaisee myös")
	await _odota(1.5)
	await _odota_ulkona(90.0)


## K8: löylyjuttu ensimmäisillä korjatun savusaunan löylyillä, ei toisilla.
func _k8() -> void:
	var t = main.tilat
	var q = main.quests.tarina
	main.mokki.sauna_fixed = true
	t.firsts = t.firsts.filter(func(x): return x != "savusauna_loylyt")
	q.aseta_lippu("loylyt_juttu", false)
	var r1 := await _sauna()
	var odotus: Array = ArkiRepliikit.LOYLY_JUTTU.map(func(l): return l[1])
	var nahty: Array = odotus.filter(func(x): return r1.any(func(s): return x in s))
	_ok(nahty == odotus, "K8 ensimmäiset löylyt: repliikit järjestyksessä (%d/%d)" % [nahty.size(), odotus.size()])
	var viim: String = r1.filter(func(s): return odotus.any(func(x): return x in s)).back() if not nahty.is_empty() else ""
	_ok("Ei se peli sitä tehny. Kyllä sää sen tiiät." in viim, "K8 viimeinen repliikki '%s'" % viim)
	_ok(q.lippu("loylyt_juttu") and "savusauna_loylyt" in t.firsts, "K8 lippu loylyt_juttu ja ensikerta")
	var r2 := await _sauna()
	_ok(not r2.any(func(s): return odotus.any(func(x): return x in s)), "K8 toiset löylyt: ei juttua (%s)" % [r2])


## Ajaa pihan savusaunan löylyt ja palauttaa tekstitykset (_sub) järjestyksessä.
func _sauna() -> Array:
	await _odota_ulkona(30.0)
	# V-239 a: löylyt saunan sisältä: katto piiloon pelaajan ollessa sisällä, välianimaatiossa näkyvissä.
	var wo: Node3D = main.walker_out
	var w0: Vector3 = wo.global_position
	wo.global_position = main.mokki._sauna_body.global_position + Vector3(0, 0.4, 0)
	await _odota(0.3)
	var leikattu: bool = main.mokki._sauna_cut
	main._sauna_cutscene()
	var subs: Array = []
	var t := 0.0
	await _odota(0.2)
	var katto: bool = main.cutscene.busy and main.mokki._sauna_roof.all(func(m: MeshInstance3D) -> bool: return m.visible)
	_ok(leikattu and katto, "K10b savusaunan katto välianimaatiossa (sisällä leikattu %s, välianimaatiossa näkyvissä %s) (V-239 a)" % [leikattu, katto])
	wo.global_position = w0
	while main.cutscene.busy and t < 120.0:
		var s: String = main.cutscene._sub.text
		if s != "" and (subs.is_empty() or subs[-1] != s):
			subs.append(s)
		await _odota(0.1)
		t += 0.1
	_ok(not main.cutscene.busy and main.state == "ulkona", "K10 löylyt päättyvät pihalle (%.0f s, tila %s)" % [t, main.state])
	return subs


## K7: häätö näytöksessä 1 (latoon). Aiemmat arvostelut säilyvät, häätö kirjaa päivälle 1★ ja laskuri jatkaa niistä.
func _k7() -> void:
	await _odota_ulkona(30.0)
	_tuore()
	var h = main.hommat
	var day0: int = main.day
	h.reviews = [{"day": day0 - 2, "stars": 4, "text": ""}, {"day": day0 - 1, "stars": 3, "text": ""}]
	_ok(main.quest_progress("hommat_3pv") == "päivät 2/3, hyviä (≥ 3★) 2/2", "K7 ennen häätöä '%s'" % main.quest_progress("hommat_3pv"))
	main._today.clear()
	h.active = true
	h.tasks = ["nurmi"]
	h.done = []
	main._hommat_evict()
	await _odota(3.0)
	await _odota_ulkona(20.0)
	await _odota(0.5)
	var rv: Array = h.reviews.map(func(r): return [int(r.day), int(r.stars)])
	print("TA K7: päivä %d -> %d, arvostelut %s, laskuri '%s', tila %s" % [day0, main.day, rv, main.quest_progress("hommat_3pv"), main.state])
	_ok(main.day == day0 + 1, "K7 häätö vaihtoi päivän (+%d)" % (main.day - day0))
	_ok(rv.size() == 3 and rv[0] == [day0 - 2, 4] and rv[1] == [day0 - 1, 3] and rv[2] == [day0, 1],
		"K7 arvostelut säilyvät ja häätöpäivä 1★: %s" % [rv])
	_ok(main.quest_progress("hommat_3pv") == "päivät 3/3, hyviä (≥ 3★) 2/2", "K7 laskuri häädön jälkeen '%s'" % main.quest_progress("hommat_3pv"))
	_ok(main.quest_flag("hommat_3pv"), "K7 hommat_3pv täyttyy häätöpäivän kanssa (3 päivää, 2 hyvää)")
	var cfg := ConfigFile.new()
	main._save_game()
	var tal: Array = cfg.get_value("mokki", "arvostelut", []) if cfg.load(main.SAVE_PATH) == OK else []
	_ok(tal.size() == 3, "K7 tallennuksessa %d arvostelua" % tal.size())
