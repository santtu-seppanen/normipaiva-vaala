extends Node
## Tarinan tavoitteen paikka ja kellonaika (docs/tarinan-ohjaus.md, tavoite_paikka.gd, quests.gd AUKI).
## Ajo: aja.sh scene tavoitteen_merkki. Tarkistaa: jokaisella pakollisella vaiheella on paikka omalla kartallaan ja matkan
## seuraava askel muilla, merkki on oikean oven luona, tavoite vaihtuu kellon mukaan, ja kompassi, tutka ja
## paperikartta näyttävät saman paikan. Kuvat: _tm_<nimi>.

const Paikka := preload("res://scripts/tavoite_paikka.gd")
const Mokki := preload("res://scripts/mokki.gd")
const EI_PAIKKAA := ["hommat", "m8_raha", "m8_aamu"]  # hommien paikat antaa arki.gd; rahalla ja aamulla ei ole paikkaa

var main
var vikoja := 0
var paikattu := {}


func _ok(cond: bool, t: String) -> void:
	if not cond:
		vikoja += 1
	print(("TM OK " if cond else "TESTI VIKA ") + t)


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_tm_" + nimi + ".png"))


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _hiljaisuus() -> void:
	main._msg_queue.clear()
	main._msg.text = ""
	main._msg_time = 0.0
	main._note.visible = false


func _vaiheet() -> Array:
	var out: Array = []
	for ch in main.quests.CHAPTERS:
		if not ch.get("parallel", false):
			for st in ch.steps:
				if not st.get("optional", false):
					out.append(st.id)
	return out


## Vaiheet, joiden paikka on tällä kartalla.
func _kartalla(kartta: String) -> void:
	var puuttuu: Array = []
	var n := 0
	for id: String in _vaiheet() + ["puhu:santtu", "puhu:siitari", "puhu:nuoret", "avaimet"]:
		if id in EI_PAIKKAA:
			continue
		var p: Array = Paikka.hae(main, id, kartta)
		var k: Array = Paikka.kohde(main, id)
		if k.is_empty() or k[0] != _oma_kartta(id):
			_ok(false, "vaiheen %s kartta %s (odotus %s)" % [id, k, _oma_kartta(id)])
		if p.is_empty() or not (p[0] as Vector2).is_finite():
			puuttuu.append(id)
			continue
		n += 1
		if k[0] == kartta:
			paikattu[id] = p
			print("TM paikka %s %s %s" % [kartta, id, p])
	_ok(puuttuu.is_empty(), "kartalla %s paikka %d vaiheella, puuttuu %s" % [kartta, n, puuttuu])


func _oma_kartta(id: String) -> String:
	if id in ["puhu:siitari", "puhu:nuoret"]:
		return "vaala"
	for ch in main.quests.CHAPTERS:
		for st in ch.steps:
			if st.id == id:
				return ["neittava", "vaala", "kajaani"][int(ch.naytos) - 1] if id != "k_avain" else str(Paikka.kohde(main, id)[0])
	return "neittava"


func _lahella(id: String, p: Vector3, r: float) -> void:
	var d: float = (paikattu[id][0] as Vector2).distance_to(Vector2(p.x, p.z)) if paikattu.has(id) else INF
	_ok(d <= r, "%s on kohteensa luona (%.1f m)" % [id, d])


func _kello() -> void:
	var q = main.quests
	var firsts: Array = []
	var flags := {}
	var flag := func(n: String) -> bool: return flags.has(n)
	q.tarina.naytos = 2
	for l in ["hommat_3pv", "sauna_fixed", "yo_1", "ilta_esitelty"]:
		flags[l] = true
	firsts.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja", "savusauna_loylyt"])
	for ch in q.CHAPTERS:
		if int(ch.get("naytos", 1)) == 1 and not ch.get("parallel", false):
			for st in ch.steps:
				var e: String = st.done.get_slice("|", 0).get_slice("&", 0)
				if e.begins_with("flag:"):
					flags[e.trim_prefix("flag:")] = true
				else:
					firsts.append(e.get_slice(":", 1))
	for id in _vaiheet():
		q.heard[id] = true
	var v := func(h: float) -> String: return q.tavoite_vaihe(firsts, flag, [false, 0, 0], h * 60.0)
	var r := func(h: float) -> String: return q.tavoite(firsts, flag, [false, 0, 0], h * 60.0)
	_ok(v.call(14.0) == "siitari" and r.call(14.0) == "Aja mopolla Siitariin Vaalaan", "klo 14 Siitari: '%s'" % r.call(14.0))
	_ok(r.call(8.0) == "Aja mopolla Siitariin Vaalaan (klo 11)", "klo 8 Siitari on kiinni: '%s'" % r.call(8.0))
	firsts.append("siitari")
	for o: Array in [[8.0, "v_tyokkari"], [14.0, "v_tyokkari"], [16.5, "v_helena"], [17.2, "v_helena"], [19.0, "v_helena"],
			[20.7, "lava"], [0.2, "lava"], [3.0, "v_tyokkari"]]:
		_ok(v.call(o[0]) == o[1], "klo %.1f: %s (odotus %s) '%s'" % [o[0], v.call(o[0]), o[1], r.call(o[0])])
	_ok(r.call(17.2) == "Käy Vaalan aseman laiturilla (klo 18)", "aukeamisaika näkyy etukäteen: '%s'" % r.call(17.2))
	_ok(r.call(19.0) == "Käy Vaalan aseman laiturilla", "auki oleva ilman aikaa: '%s'" % r.call(19.0))
	_ok(q.tavoite_vaihe(firsts, flag) == "lava", "ilman kelloa luettelon järjestys")
	q.heard.erase("lava")
	_ok(r.call(22.5) == "Puhu Siitarin väelle", "kuulematon vihje illalla: '%s'" % r.call(22.5))
	q.heard["lava"] = true
	flags.merge({"tyokkari_kortti": true})
	firsts.append_array(["lava", "helena_tavattu"])
	for o: Array in [[8.0, "kiihdytys"], [11.5, "v_turnajaiset"], [20.0, "v_turnajaiset"], [22.0, "kiihdytys"], [3.0, "kiihdytys"]]:
		_ok(v.call(o[0]) == o[1], "luku 4 osa 2 klo %.1f: %s (odotus %s) '%s'" % [o[0], v.call(o[0]), o[1], r.call(o[0])])
	firsts.append("mopokisa_voitto")
	_ok(v.call(8.0) == "v_talbot", "voiton jälkeen Talbot: %s" % v.call(8.0))
	firsts.append("turnajaiset")
	_ok(v.call(8.0) == "h_laituri", "kaksi kolmesta: luku 5 (%s)" % v.call(8.0))
	_ok(v.call(10.0) == "h_laituri" and r.call(10.0).ends_with("(klo 18)"), "luku 5 aamulla: '%s'" % r.call(10.0))
	flags["helena_laituri"] = true
	_ok(v.call(19.0) == "h_duetto", "luku 5 järjestyksessä: %s" % v.call(19.0))
	flags.merge({"helena_duetto": true, "helena_valssi": true, "helena_paapeli": true})
	_ok(v.call(19.0) == "h_lupaus", "lupaus vasta muiden jälkeen: %s" % v.call(19.0))
	flags.merge({"helena_lupaus": true, "kamppa_avain": true, "kamppa_muutto": true, "kajaani_auki": true})
	q.tarina.naytos = 3
	_ok(v.call(9.0) == "k7_toimeentulo" and v.call(19.0) == "k7_asunto" and v.call(3.0) == "k7_toimeentulo",
		"luku 7: päivällä toimeentulo, illalla asunto (%s, %s, %s)" % [v.call(9.0), v.call(19.0), v.call(3.0)])
	flags["koju_paikka"] = true
	_ok(r.call(3.0) == "Etsi asunto Kajaanista", "asunto ilman kelloa: '%s'" % r.call(3.0))


## Kompassi ja tutka samaan paikkaan kuin tavoite.
func _nayttaa(id: String, nimi: String) -> void:
	main._tav_merkki_ms = 0
	main._update_hud()
	_ok(main._tav_vaihe == id and main._tav_merkit.size() > 0, "%s: tavoite %s, merkkejä %d" % [nimi, main._tav_vaihe, main._tav_merkit.size()])
	_ok(main._compass.visible and not main._compass.lahin_tavoite().is_empty(), "%s: merkki kompassissa %s" % [nimi, main._compass.lahin_tavoite()])
	await _odota(0.6)
	await _kuva(nimi)


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 900:
		await get_tree().process_frame
		n += 1
	main._testi_hud = true
	main._hud.visible = true
	main.mokki.ensure_built()
	n = 0
	while (main.mokki.kaisua == null or not main.mokki.kaisua.built) and n < 3000:
		await get_tree().process_frame
		n += 1
	main._place_on_foot(main.mokki.porch_pos(3.0))
	main.walker_out.activate_camera()
	var q = main.quests
	var t = q.tarina
	print("TM ilta: prologi %s, liput %s, näytös %d" % [main.arki.prologi(), t.liput, t.naytos])
	for l in ["yo_1", "arki_vanha"]:
		t.liput.erase(l)
	# Ensimmäinen ilta: kompassissa on sama merkki kuin tutkassa.
	main._tav_merkki_ms = 0
	main._update_hud()
	_ok(main._tav_merkit.size() > 0 and not main._compass.lahin_tavoite().is_empty(), "ensimmäisenä iltana merkki kompassissa (vaihe %s, kartta '%s', %s, %s)" % [main.arki.vaihe(), main._paper._map_now(), main.arki.merkit(), main._compass.lahin_tavoite()])
	_kello()
	t.naytos = 1
	main._ensure_mopo_trip()
	await _odota(1.0)
	# Luku 2: Kaisuan isäntä ja työt.
	for l in ["yo_1", "ilta_auki", "ilta_esitelty", "heippalappu", "hommat_ok", "hommat_3pv", "loylyt_juttu"]:
		t.aseta_lippu(l)
	main.hommat.active = false
	main.tilat.firsts.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja", "savusauna_loylyt"])
	main.mokki.sauna_fixed = true
	main.hommat.sauna_fixed = true
	q.newly_known(main.tilat.firsts, main.quest_flag, main.day)
	main.clock_min = 13.0 * 60.0
	await _odota(1.0)
	_hiljaisuus()
	print("TM avoimet %s" % [q.open_steps(main.tilat.firsts, main.quest_flag).map(func(a): return a[1].id)])
	await _nayttaa("m_kaisua" if main.quests.heard.has("m_kaisua") else "puhu:santtu", "piha")
	var ka = main.mokki.kaisua
	var tr: Vector3 = ka.traktori.position
	_ok(ka.tavoite_paikka("niitto").is_equal_approx(tr), "niitto alkaa traktorilta")
	ka.traktori.driven = true
	_ok(ka.tavoite_paikka("niitto").is_equal_approx(ka.koneet.niittokone.root.position), "sitten niittokone")
	ka.tila.hitched = "niittokone"
	var pelto: Vector3 = ka.tavoite_paikka("niitto")
	_ok(ka.pellot.any(func(pe): return pe.kind() == "heina" and Geometry2D.is_point_in_polygon(Vector2(pelto.x, pelto.z), pe.poly)), "sitten heinäpelto %s" % pelto)
	ka.tila.hitched = ""
	ka.traktori.driven = false
	# Luku 4: mopo, raja ja Vaala.
	t.naytos = 2
	_kartalla("neittava")
	await _nayttaa("siitari" if q.heard.has("siitari") else "puhu:santtu", "mopolle")
	_lahella("t_terva", Vector3(Mokki.to_map2(Vector2(Mokki.TERVA_LOCAL.x, Mokki.TERVA_LOCAL.z)).x, 0, Mokki.to_map2(Vector2(Mokki.TERVA_LOCAL.x, Mokki.TERVA_LOCAL.z)).y), 1.0)
	main._start_mopo(false)
	var mt = main.mopo_trip
	await _odota(2.0)
	_hiljaisuus()
	await _nayttaa("siitari", "neittava")
	_ok(main._tav_merkit[0] == mt.raja_point(), "mopolla Siitariin: merkki kunnan rajalla")
	mt.vaala_viimeistele()
	mt.mopo.position = mt.vaala.station_board
	mt.set_world("vaala")
	main.tilat.firsts.append("siitari")
	main.clock_min = 19.0 * 60.0
	await _odota(2.0)
	_hiljaisuus()
	t.aseta_lippu("kamppa_avain")
	main.rikos_osa("kamppa").kamppa = "kiertotie"
	_kartalla("vaala")
	var vl = mt.vaala
	_lahella("lava", vl.lava_door, 1.0)
	_lahella("v_tyokkari", vl.tyokkari_door, 6.0)
	var he: Dictionary = main.rikos_osa("helena")._v
	_ok(not he.is_empty() and he.root.visible, "Helena on laiturilla")
	if not he.is_empty():
		_lahella("v_helena", he.root.position, 3.0)
	_lahella("v_turnajaiset", Vector3(vl._tori_c.x, 0, vl._tori_c.y), 90.0)
	_lahella("k_muutto", vl.door_pos("kamppa_kiertotie"), 1.0)
	await _nayttaa("v_helena", "vaala_ilta")
	main._paper.toggle()
	await _odota(1.0)
	await _kuva("kartta")
	main._paper.toggle()
	# Luvun 4 osat päiväkirjassa.
	t.liput.erase("kamppa_avain")
	main.rikos_osa("kamppa").kamppa = ""
	for id in ["kiihdytys", "v_talbot", "v_turnajaiset"]:
		q.heard.erase(id)  # uusi peli: osaa 2 ei ole vielä kuultu
	await _paivakirja("osa1")
	q.heard["kiihdytys"] = true
	main.tilat.firsts.append_array(["lava", "helena_tavattu", "turnajaiset"])
	t.aseta_lippu("tyokkari_kortti")
	await _paivakirja("osa2")
	# Luku 7: Kajaani.
	if Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot=")):
		t.naytos = 3
		for l in ["helena_laituri", "helena_duetto", "helena_valssi", "helena_paapeli", "helena_lupaus", "kamppa_avain", "kamppa_muutto", "kajaani_auki", "tyokkari_kortti"]:
			t.aseta_lippu(l)
		main.tilat.firsts.append_array(["lava", "mopokisa_voitto", "helena_tavattu", "talbot_maalattu", "turnajaiset"])
		main.clock_min = 9.0 * 60.0
		main._ensure_kajaani()
		main._enter_kajaani()
		n = 0
		while (main.state != "in_kajaani" or main.kajaani == null or not main.kajaani.valmis) and n < 6000:
			await get_tree().process_frame
			n += 1
		await _odota(2.0)
		_hiljaisuus()
		_kartalla_kajaani()
		await _nayttaa("k7_toimeentulo", "kajaani")
		main._paper.toggle()
		await _odota(1.0)
		await _kuva("kajaanin_kartta")
		main._paper.toggle()
	print("TM valmis, vikoja %d" % vikoja)


func _paivakirja(nimi: String) -> void:
	main._journal.open_at("tarina")
	await _odota(0.6)
	await _kuva("paivakirja_" + nimi)
	main._journal.toggle()
	await _odota(0.3)


func _kartalla_kajaani() -> void:
	var puuttuu: Array = []
	for id: String in _vaiheet():
		if id in EI_PAIKKAA or id == "m8_muutto":  # kämpän ovi tulee vasta, kun asunto on löytynyt
			continue
		var p: Array = Paikka.hae(main, id, "kajaani")
		if p.is_empty():
			puuttuu.append(id)
		elif id.begins_with("k7_"):
			print("TM paikka kajaani %s %s" % [id, p])
	_ok(puuttuu.is_empty(), "kartalla kajaani puuttuu %s" % [puuttuu])
