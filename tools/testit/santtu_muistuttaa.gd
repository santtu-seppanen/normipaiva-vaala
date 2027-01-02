extends Node
## Santtu muistuttaa seisovasta tarinasta (santtu_muistutus.gd, main.gd _santtu_muistuttaa, docs/tarinan-ohjaus.md).
## Ajo: aja.sh scene santtu_muistuttaa. Tarkistaa: joka vaiheella on syyn kertova rivi, lasku (vuorokausi, kaksi kertaa, ei
## yöllä, edistys nollaa), huikkaus pihalla, puhelu Vaalassa, väärät hetket ja tallennus. Kuvat: _sm_<nimi>.

const Muistutus := preload("res://scripts/santtu_muistutus.gd")
const ILMAN := ["santtu", "esittely", "halko", "kahvi", "kalja", "yo", "hommat", "m8_aamu"]  # lappu tai ruudun tavoite kertoo
const MERKKEJA := 110

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if not cond:
		vikoja += 1
	print(("SM OK " if cond else "TESTI VIKA ") + t)


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_sm_" + nimi + ".png"))


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _hiljaisuus() -> void:
	main._msg_queue.clear()
	main._msg.text = ""
	main._msg_time = 0.0
	main._note.visible = false


func _rivit() -> void:
	var puuttuu: Array = []
	for ch in main.quests.CHAPTERS:
		if ch.get("parallel", false):
			continue
		for st in ch.steps:
			if not st.get("optional", false) and not st.id in ILMAN and not Muistutus.RIVIT.has(st.id):
				puuttuu.append(st.id)
	_ok(puuttuu.is_empty(), "joka vaiheella on rivi, puuttuu %s" % [puuttuu])
	var pitkat: Array = Muistutus.RIVIT.keys().filter(func(k: String) -> bool: return Muistutus.RIVIT[k].length() > MERKKEJA)
	_ok(pitkat.is_empty(), "rivit mahtuvat kuplaan (%d merkkiä), liian pitkät %s" % [MERKKEJA, pitkat])


func _lasku() -> void:
	var m = Muistutus.new()
	var klo := 14.0 * 60.0
	m.paivita("3", 5000.0)
	_ok(not m.aika("lava", 5000.0 + 1439.0, klo), "alle vuorokausi: hiljaa")
	_ok(m.aika("lava", 5000.0 + 1440.0, klo), "vuorokausi: muistutus")
	_ok(not m.aika("lava", 6500.0, 23.0 * 60.0) and not m.aika("lava", 6500.0, 4.0 * 60.0), "yöllä ei soitella")
	_ok(not m.aika("hommat", 6500.0, klo) and not m.aika("", 6500.0, klo), "hommat ja tyhjä tavoite: hiljaa")
	m.sanottu("lava", 6500.0)
	m.paivita("3", 7000.0)
	_ok(not m.aika("lava", 7000.0, klo), "sanomisen jälkeen hiljaista")
	_ok(m.aika("lava", 6500.0 + 1440.0, klo), "toinen kerta vuorokauden päästä")
	m.sanottu("lava", 7940.0)
	_ok(not m.aika("lava", 20000.0, klo), "samasta vaiheesta enintään kaksi kertaa")
	_ok(m.aika("v_tyokkari", 20000.0, klo), "toinen vaihe muistuttaa taas")
	m.paivita("4", 20000.0)
	_ok(not m.aika("v_tyokkari", 20000.0, klo), "edistyminen aloittaa laskun alusta")
	m.paalla = false
	_ok(not m.aika("v_tyokkari", 90000.0, klo), "testiajossa pois")
	var cfg := ConfigFile.new()
	m.save_to(cfg)
	var b = Muistutus.new()
	b.load_from(cfg)
	_ok(b.merkki == "4" and b.alkoi == 20000.0 and b.kerrat == {"lava": 2}, "tallennus säilyttää laskun")
	b.load_from(ConfigFile.new())
	b.paivita("4", 30000.0)
	_ok(not b.aika("lava", 30000.0, klo), "vanha tallennus: lasku alkaa latauksesta")


func _edistys() -> void:
	var q = main.quests
	var e := func() -> String: return q.edistys(main.tilat.firsts, main.quest_flag, main.quest_progress)
	var alku: String = e.call()
	main.money += 50.0
	_ok(e.call() == alku, "rahan määrä ei ole edistystä (%s)" % alku)
	main.money -= 50.0
	main.tilat.firsts.append("savusauna_loylyt")
	_ok(e.call() != alku, "tehty vaihe on edistystä (%s)" % e.call())
	main.tilat.firsts.erase("savusauna_loylyt")


func _nyt() -> float:
	return main.day * 1440.0 + main._awake_min()


## Tarina on seissyt vuorokauden: lasku taaksepäin ja odotus, kunnes main.gd ehtii katsoa (2 s).
func _seiso() -> void:
	main.santtu_muistutus.paivita(main.quests.edistys(main.tilat.firsts, main.quest_flag, main.quest_progress), _nyt())
	main.santtu_muistutus.alkoi = _nyt() - 1500.0


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 900:
		await get_tree().process_frame
		n += 1
	main._testi_hud = true
	main._hud.visible = true
	main.mokki.ensure_built()
	_rivit()
	_lasku()
	_edistys()
	_ok(not main.santtu_muistutus.paalla, "muissa testeissä ei muistuteta")
	main.santtu_muistutus.paalla = true
	var t = main.quests.tarina
	for l in ["yo_1", "ilta_auki", "ilta_esitelty", "heippalappu", "hommat_ok", "hommat_3pv", "loylyt_juttu"]:
		t.aseta_lippu(l)
	main.hommat.active = false
	main.tilat.firsts.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja", "savusauna_loylyt"])
	main.mokki.sauna_fixed = true
	main.hommat.sauna_fixed = true
	main.quests.heard["m_kaisua"] = true
	main.clock_min = 14.0 * 60.0
	await _piha()
	await _vaala()
	print("SM valmis, vikoja %d" % vikoja)


func _piha() -> void:
	var sa: Node3D = main.mokki.santtu
	main._place_on_foot(sa.global_position + Vector3(4.0, 0.3, 3.0))
	main.walker_out.activate_camera()
	await _odota(1.5)
	_hiljaisuus()
	var ero: Vector3 = sa.global_position - main.player.global_position
	CamCtl.yaw = atan2(-ero.x, -ero.z)
	CamCtl.pitch = -0.1
	await _odota(0.5)
	var rivi: String = Muistutus.RIVIT["m_kaisua"]
	_ok(main._tav_vaihe == "m_kaisua", "tavoite pihalla: %s" % main._tav_vaihe)
	# Ruudulla on jo viesti: Santtu odottaa.
	main._show_message("Muuta luettavaa", 4.0)
	_seiso()
	await _odota(2.6)
	_ok(main.mokki._bubble.text != rivi, "viestin aikana ei huikata")
	_hiljaisuus()
	await _odota(2.6)
	_ok(main.mokki._bubble.text == rivi, "pihalla Santtu huikkaa: '%s'" % main.mokki._bubble.text)
	_ok(main.phone.soittaja == "", "pihalla puhelin ei soi")
	_ok(main.santtu_muistutus.kerrat == {"m_kaisua": 1}, "kirjattu: %s" % [main.santtu_muistutus.kerrat])
	await _kuva("piha")
	# Kaukana Santusta pihan laidalla odotetaan, eikä näytöksessä 1 soiteta.
	main.santtu_muistutus.kerrat = {}
	main.mokki.say("", 0.1)
	await _odota(0.3)
	main._place_on_foot(main.mokki.to_global(Vector3(0, 0, 0)) + (main.mokki.porch_pos(3.0) - sa.global_position).normalized() * 45.0 + Vector3(0, 1.0, 0))
	_seiso()
	await _odota(2.6)
	_ok(main.santtu_muistutus.kerrat.is_empty() and main.phone.soittaja == "", "kaukana (%.0f m) Santusta ei huikata eikä soiteta näytöksessä 1"
		% main.player.global_position.distance_to(sa.global_position))


func _vaala() -> void:
	var t = main.quests.tarina
	t.naytos = 2
	main._ensure_mopo_trip()
	main._start_mopo(false)
	var mt = main.mopo_trip
	mt.vaala_viimeistele()
	mt.mopo.position = mt.vaala.station_board
	mt.set_world("vaala")
	main.tilat.firsts.append("siitari")
	main.clock_min = 11.0 * 60.0
	await _odota(2.0)
	_hiljaisuus()
	main._tav_merkki_ms = 0
	await _odota(0.6)
	_ok(main._tav_vaihe == "v_tyokkari", "tavoite Vaalassa: %s" % main._tav_vaihe)
	mt.mopo.speed = 6.0
	_ok(not main._voi_muistuttaa(), "ajossa puhelin ei soi")
	mt.mopo.speed = 0.0
	await _odota(0.5)
	main._talk_box.visible = false
	_hiljaisuus()
	_seiso()
	n_odota = 0
	while main.phone.soittaja == "" and n_odota < 40:
		await _odota(0.1)
		n_odota += 1
	_ok(main.phone.soittaja == "SANTTU", "Vaalassa puhelin soi (%.1f s)" % (n_odota * 0.1))
	_ok(not main.phone.found, "puhelu ei vaadi musiikkipuhelinta")
	await _odota(1.1)
	await _kuva("soi")
	_ok(main._msg.text == "", "soidessa ei vielä tekstiä")
	n_odota = 0
	while main._msg.text == "" and n_odota < 60:
		await _odota(0.1)
		n_odota += 1
	_ok(main._msg.text == "Santtu: \"%s\"" % Muistutus.RIVIT["v_tyokkari"], "vastattuna Santun rivi: '%s'" % main._msg.text)
	await _odota(1.2)
	await _kuva("puhelu")
	n_odota = 0
	while main.phone.soittaja != "" and n_odota < 120:
		await _odota(0.1)
		n_odota += 1
	_ok(main.phone.soittaja == "", "puhelu loppuu itsestään")
	await _odota(0.8)
	_ok(main.phone._show <= 0.01, "puhelin takaisin taskuun")
	_ok(main.santtu_muistutus.kerrat.get("v_tyokkari", 0) == 1, "kirjattu: %s" % [main.santtu_muistutus.kerrat])
	# Siitarin jälkeen kuulematon Santun vihje kerrotaan puhelimessa.
	main.tilat.firsts.erase("siitari")
	main.quests.heard.erase("siitari")
	main._tav_merkki_ms = 0
	await _odota(0.6)
	_ok(main._tav_vaihe == "puhu:santtu", "kuulematon vihje: %s" % main._tav_vaihe)
	_hiljaisuus()
	_seiso()
	n_odota = 0
	while not main._msg.text.begins_with("Santtu:") and n_odota < 90:
		await _odota(0.1)
		n_odota += 1
	_ok("Siitarissa on karaoke" in main._msg.text and main.quests.heard.has("siitari"), "puhelussa vihje kuullaan: '%s'" % main._msg.text)
	# Uusi puhelu ei ala kesken edellisen.
	_ok(not main.phone.soita_tanne("X", 1.0), "yksi puhelu kerrallaan")


var n_odota := 0
