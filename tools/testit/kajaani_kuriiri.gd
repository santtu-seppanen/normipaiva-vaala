extends Node
## Luku 7 Kajaani (#170), huumetie: pomon kuriirikeikat (scripts/rikos/kuriiri.gd, linja_autoasema_interior.gd lokerot,
## main.gd _apteekki_taka, _ratsia_kuriiri, _lose_kajaani). Ajo: aja.sh scene kajaani_kuriiri (kuvat <polku>_ku_*.png).
## Tarkistaa: mopopoikien tarjous kerran ja vain näytöksessä 3, pomon luukku (ehdot, aukiolo, kerran päivässä), paketti
## repussa ja Riskit-rivi, toimitus lokeroon 14 junalla Kajaaniin (raha, kuumuus, liput, edistyminen), toisen keikan ratsia
## Vaalantiellä apteekin ja aseman välissä (kuumuus >= 50 = pidätys ja velka aamulla, ohiajo +10, muuten päästö +5),
## kolmannen keikan lokeromies (paketti hänelle = pidätys Kajaanissa ilman jäänteitä, "Sää oot kyttä." = toimitus ja
## kämppätarjous), toimittamaton paketti aamulla = velka 300 mk ja tallennus.

const Kuriiri := preload("res://scripts/rikos/kuriiri.gd")
const Linja := preload("res://scripts/linja_autoasema_interior.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KU OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_ku_" + suffix + ".png")
	return "user://ku_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 60.0) -> void:
	var tc := Camera3D.new()
	main.add_child(tc)
	tc.fov = fov
	tc.global_position = pos
	tc.look_at(look, Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(8)
	await _snap(suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _t():
	return main.quests.tarina


func _ku():
	return main.rikos_osa("kuriiri")


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _kuumuus_arvoon(v: float) -> void:
	_t().muuta("kuumuus", v - float(_t().arvo("kuumuus")))


func _odota_kohtaus(kuva := "", kuva_ruutu := 0, max_ruudut := 6000) -> int:
	var n := 0
	while (main.state == "cutscene" or main.cutscene.busy) and n < max_ruudut:
		await _frames(1)
		n += 1
		if kuva != "" and n == kuva_ruutu:
			await _snap(kuva)
	await _frames(10)
	return n


func _odota_aika(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ovi(id: String) -> Dictionary:
	for d in main.mopo_trip.vaala.doors:
		if d.id == id:
			return d
	return {}


## Vaalaan mopon selkään (keikan nouto alkaa Vaalasta).
func _vaalaan() -> void:
	if not (main._in_vaala and main.mopo_trip != null and main.mopo_trip.active and main.state == "ulkona"):
		main._test_mopo("vaala")
		await _frames(30)
	if main.mopo_trip.on_foot != null:
		main._mopo_remount()
		await _frames(5)


## Pomon luukku: keikka reppuun.
func _nouda(kuva := "") -> bool:
	main.clock_min = 12.0 * 60.0
	main._apteekki_taka()
	await _frames(5)
	if main._talk_who != "pomo":
		_vika("luukulla ei pomo (puhuja '%s')" % main._talk_who)
		return false
	if kuva != "":
		var vl: Node3D = main.mopo_trip.vaala
		var d := _ovi("apteekki_taka")
		if not d.is_empty():
			var dg: Vector3 = vl.to_global(d.pos)
			var og: Vector3 = (vl.global_transform.basis * (d.out as Vector3)).normalized()
			await _odota_aika(0.5)  # luukku auki
			await _snap_at(kuva, dg + og * 2.4 + og.cross(Vector3.UP) * 0.8 + Vector3(0, 1.6, 0), dg + Vector3(0, 1.35, 0))
	main._talk_choose("kuriiri_ota")
	await _frames(3)
	main._talk_box.close()
	await _frames(5)
	return _ku().paketti


## Vaalan asemalta junalla Kajaaniin ja linja-autoaseman halliin (Kajaanin kadulla käydään, jolloin tick_kajaani ajaa).
func _kajaaniin_halliin() -> void:
	if main.mopo_trip.on_foot == null:
		main._mopo_dismount()
		await _frames(5)
	main._juna_kajaaniin()
	await _odota_kohtaus()
	_ok(main.state == "in_kajaani", "junalla Kajaaniin (tila %s)" % main.state)
	await _frames(20)
	main.clock_min = maxf(main.clock_min, 7.0 * 60.0)
	main._enter_linja(0)
	await _frames(10)
	_ok(main.state == "in_linja", "linja-autoaseman halliin (tila %s)" % main.state)


func _takaisin_vaalaan() -> void:
	if main.state == "in_linja":
		main._on_linja_exited("ovi0")
		await _frames(10)
	main._juna_vaalaan()
	await _odota_kohtaus()
	_ok(main.state == "ulkona" and main._in_vaala, "junalla takaisin Vaalaan (tila %s)" % main.state)


func _lokerolla() -> void:
	main.linja_int.walker.position = Vector3(Linja.HALF.x - 1.4, 0.0, -2.3)
	main._on_linja_acted("lokero")
	await _frames(5)


## Ratsian pysähdys: mopo pysähtymiskohtaan, kunnes Roivainen avaa puheen.
func _ratsiaan() -> bool:
	var mp: CharacterBody3D = main.mopo_trip.mopo
	for i in 240:
		if main._talk_who == "poliisi":
			return true
		if main._ratsia != null and is_instance_valid(main._ratsia):
			mp.position = main._ratsia.stop_pos + Vector3(0, 0.6, 0)
			mp.speed = 0.0
			mp.velocity = Vector3.ZERO
		await get_tree().physics_frame
	return main._talk_who == "poliisi"


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var ku = _ku()
	_ok(ku != null, "kuriiri-osa ladattu")
	if ku == null:
		print("KU valmis, vikoja %d" % vikoja)
		return
	main.money = 200.0
	_kuumuus_arvoon(10.0)

	# --- 1. Tarjous: vain näytöksessä 3 ja kerran ---
	_t().naytos = 2
	_ok(ku.hello("mopopojat") == "" and not _t().lippu("kuriiri_kuultu"), "ei tarjousta näytöksessä 2")
	main.clock_min = 12.0 * 60.0
	_ok(not ku.luukulla(), "ilman tarjousta pomoa ei ole luukulla")
	_t().naytos = 3
	var h1: String = main._talk_hello("mopopojat")
	_ok(h1 == Kuriiri.TARJOUS and _t().lippu("kuriiri_kuultu"), "tarjous näytöksessä 3 ('%s')" % h1)
	var h2: String = main._talk_hello("mopopojat")
	_ok(h2 != Kuriiri.TARJOUS, "tarjous vain kerran (toinen: '%s')" % h2)
	print("KU edistyminen alussa: '%s'" % main.quest_progress("kuriiri"))
	_ok(main.quest_progress("kuriiri") == "keikat 0 / 3", "edistyminen 0 / 3")

	# --- 2. Nouto: aukiolo, puhe ja paketti ---
	main.clock_min = 6.0 * 60.0
	_ok(not ku.luukulla(), "klo 6 pomo ei ole luukulla")
	main.clock_min = 21.0 * 60.0
	_ok(not ku.luukulla(), "klo 21 pomo ei ole luukulla")
	main.clock_min = 12.0 * 60.0
	_ok(ku.luukulla(), "klo 12 pomo on luukulla")
	await _vaalaan()
	main._apteekki_taka()
	await _frames(5)
	_ok(main._talk_who == "pomo" and main._talk_box._line == Kuriiri.POMO_HELLO, "luukulla pomo: '%s'" % main._talk_box._line)
	_ok("kuriiri_ota" in _ids("pomo") and "lopeta" in _ids("pomo") and not "juttu" in _ids("pomo"), "pomon valinnat %s" % [_ids("pomo")])
	main._talk_box.close()
	await _frames(5)
	var raha0: float = main.money
	var ok_n := await _nouda("pomon_luukku")
	_ok(ok_n and ku.keikka_day == main.day, "paketti reppuun")
	var inv: Array = main.inventory_items().filter(func(it: Dictionary) -> bool: return it.icon == "paketti")
	_ok(inv.size() == 1, "paketti repussa (%d)" % inv.size())
	_ok(not ku.riskit().is_empty() and str(ku.riskit().rivit).contains("lokero 14"), "Riskit-rivi: %s" % [ku.riskit()])
	_ok(not ku.luukulla(), "paketti repussa: ei toista")
	main._apteekki_taka()
	await _frames(3)
	_ok(main._talk_who == "apteekki_taka", "toisella koputuksella apteekin oma luukku (%s)" % main._talk_who)
	main._talk_box.close()
	await _frames(3)

	# --- 4. Toimitus lokeroon 14 ---
	await _kajaaniin_halliin()
	var kuum0: float = _t().arvo("kuumuus")
	raha0 = main.money
	main.linja_int.lokero_nayta(false, true, false)
	var lc := Vector3(Linja.LOKERO_X, 1.1, Linja.LOKERO_Z0 + 1.5 * Linja.LOKERO_W)
	await _snap_at("lokerot", main.linja_int.to_global(lc + Vector3(-3.2, 0.5, 1.2)), main.linja_int.to_global(lc))
	main.linja_int.lokero_nayta(true, true, false)
	var l14 := Vector3(Linja.LOKERO_X, 0.05 + 2.5 * Linja.LOKERO_H, Linja.LOKERO_Z0 + Linja.LOKERO_14.x * Linja.LOKERO_W)
	await _snap_at("lokero14_auki", main.linja_int.to_global(l14 + Vector3(-1.3, 0.25, 0.25)), main.linja_int.to_global(l14 + Vector3(0.1, -0.05, 0)), 50.0)
	main.linja_int.lokero_nayta(false, false, false)
	_ok(main.linja_int.spots.has("lokero"), "hallissa kohta lokero (%s)" % main.linja_int.spots.get("lokero", [Vector3.ZERO, ""])[1])
	await _lokerolla()
	print("KU toimitus: raha %.0f -> %.0f, kuumuus %.1f -> %.1f, viesti '%s'" % [raha0, main.money, kuum0, _t().arvo("kuumuus"), main._msg.text])
	_ok(ku.keikat == 1 and not ku.paketti and main.money == raha0 + Kuriiri.PALKKIO, "toimitus: +150 mk ja keikka 1")
	_ok(absf(_t().arvo("kuumuus") - kuum0 - Kuriiri.KUUMUUS_TOIMITUS) < 0.01, "toimitus: kuumuus +6")
	_ok(_t().lippu("kuriiri_1") and not _t().lippu("kuriiri_kamppa"), "lippu kuriiri_1")
	_ok(main.quest_progress("kuriiri") == "keikat 1 / 3", "edistyminen 1 / 3")
	await _odota_aika(1.25)
	await _snap_at("lokero14_toimitus", main.linja_int.to_global(l14 + Vector3(-1.3, 0.25, 0.25)), main.linja_int.to_global(l14 + Vector3(0.1, -0.05, 0)), 50.0)
	await _odota_aika(1.5)
	await _lokerolla()
	_ok(ku.keikat == 1 and main._msg.text.contains("lukossa"), "tyhjin käsin lokerolla: '%s'" % main._msg.text)
	await _takaisin_vaalaan()

	# --- 3. Toinen keikka: ratsia, kuumuus >= 50 = pidätys ja velka ---
	var velka = main.rikos_osa("velka")
	var velka0: int = velka.velka
	ku.keikka_day = main.day - 1  # eilinen keikka (seuraava päivä)
	_kuumuus_arvoon(60.0)
	await _vaalaan()
	await _nouda()
	await _frames(10)
	var rat_ok: bool = main._ratsia != null and is_instance_valid(main._ratsia) and main._ratsia.has_meta("kuriiri")
	_ok(rat_ok, "toisen keikan ratsia paikallaan")
	if rat_ok:
		var vl: Node3D = main.mopo_trip.vaala
		var sp: Vector3 = main._ratsia.stop_pos
		var da: float = sp.distance_to(vl.door_pos("apteekki_taka"))
		var ds: float = sp.distance_to(vl.station_door)
		print("KU ratsia: %.0f m apteekilta, %.0f m asemalta, %.0f m bussipysäkiltä" % [da, ds, sp.distance_to(vl.bus_stop)])
		_ok(ds < da and ds < 460.0, "ratsia apteekin ja aseman välissä")
	var paiva0: int = main.day
	_ok(await _ratsiaan(), "ratsia pysäytti (puhuja '%s')" % main._talk_who)
	# Tervehdys vaihtuu kellon mukaan (Iltaa, Päivää, Huomenta), muu repliikki on sama.
	_ok(main._talk_box._line.get_slice(". ", 1) == "Roivainen" and main._talk_box._line.ends_with(Kuriiri.RATSIA_HELLO.trim_prefix("Iltaa")),
		"Roivainen: '%s'" % main._talk_box._line)
	if rat_ok:
		var cop: Node3D = main._ratsia._cop_wave
		var mpg: Vector3 = main.mopo_trip.mopo.global_position
		var dv := (cop.global_position - mpg)
		dv.y = 0.0
		var sd := dv.normalized().cross(Vector3.UP)
		await _snap_at("ratsia_roivainen", mpg - dv.normalized() * 2.5 + sd * 1.6 + Vector3(0, 1.8, 0), cop.global_position + Vector3(0, 1.2, 0))
	main._talk_choose("puhalla")
	await _frames(5)
	_ok(main._ratsia_stage == "done" and not main._talk_box.is_open(), "kuumuus 60: pidätys alkaa (vaihe %s)" % main._ratsia_stage)
	await _odota_aika(2.2)
	await _odota_kohtaus("pidatys_ratsia", 40)
	print("KU ratsiapidätys: päivä %d -> %d, tila %s, velka %d -> %d, aamu %s" % [paiva0, main.day, main.state, velka0, velka.velka, main._morning_info])
	_ok(main.day == paiva0 + 1 and not ku.paketti, "ratsiapidätys: uusi päivä, paketti meni")
	_ok(velka.velka == velka0 + Kuriiri.VELKA, "ratsiapidätys: velka +300 aamulla (%d)" % velka.velka)
	_ok(ku.keikat == 1, "pidätetty keikka ei laske")

	# --- 3b. Ohiajo: kuumuus +10 ---
	_kuumuus_arvoon(20.0)
	await _vaalaan()
	await _nouda()
	await _frames(10)
	rat_ok = main._ratsia != null and is_instance_valid(main._ratsia) and main._ratsia.has_meta("kuriiri")
	var cfg_ratsia := ConfigFile.new()
	ku.save_to(cfg_ratsia)
	var kuum_ohi0: float = _t().arvo("kuumuus")
	if rat_ok:
		var mp: CharacterBody3D = main.mopo_trip.mopo
		var sp2: Vector3 = main._ratsia.stop_pos
		main._ratsia_stage = "warned"
		main._ratsia_min_d = 5.0
		mp.position = sp2 + Vector3(40.0, 0.6, 0.0)
		for i in 10:
			await get_tree().physics_frame
		print("KU ohiajo: vaihe %s, kuumuus %.1f -> %.1f" % [main._ratsia_stage, kuum_ohi0, _t().arvo("kuumuus")])
		_ok(ku.ratsia_tehty and absf(_t().arvo("kuumuus") - kuum_ohi0 - Kuriiri.KUUMUUS_OHI) < 0.01, "ohiajo: kuumuus +10")
	# --- 3c. Päästö: kuumuus < 50, puhallus ja +5 ---
	ku.load_from(cfg_ratsia)
	_kuumuus_arvoon(20.0)
	if main._ratsia != null and is_instance_valid(main._ratsia):
		main._ratsia.queue_free()
	main._ratsia = null
	main._ratsia_stage = ""
	await _odota_aika(2.4)  # kuriiri.tick pakottaa ratsian uudelleen
	_ok(main._ratsia != null and is_instance_valid(main._ratsia) and main._ratsia.has_meta("kuriiri"), "ratsia pakotettiin uudelleen")
	var kuum_p0: float = _t().arvo("kuumuus")
	_ok(await _ratsiaan(), "ratsia pysäytti (päästö)")
	main._talk_choose("puhalla")
	await _frames(5)
	print("KU päästö: '%s' | %s" % [main._talk_box._line, main._talk_box._info])
	_ok(main._talk_box._line.contains("Synttärilahja") and absf(_t().arvo("kuumuus") - kuum_p0 - Kuriiri.KUUMUUS_PAASTO) < 0.01,
		"kuumuus 20: päästö ja kuumuus +5")
	await _snap("ratsia_paasto")
	main._talk_choose("jatka")
	await _frames(5)
	_ok(main.mopo_trip.mopo.controls_enabled and ku.paketti, "matka jatkuu paketin kanssa")
	await _kajaaniin_halliin()
	await _lokerolla()
	_ok(ku.keikat == 2 and not _t().lippu("kuriiri_kamppa"), "toinen keikka toimitettu")
	await _takaisin_vaalaan()

	# --- 5. Kolmas keikka: lokeromies. Paketti hänelle = pidätys Kajaanissa ---
	ku.keikka_day = main.day - 1
	await _vaalaan()
	await _nouda()
	var cfg3 := ConfigFile.new()
	ku.save_to(cfg3)
	await _kajaaniin_halliin()
	_ok(ku.mies_paikalla(), "lokeromies hallissa")
	if ku.mies_paikalla():
		var mg: Vector3 = ku._mies.global_position
		await _snap_at("lokeromies", main.linja_int.to_global(Vector3(Linja.LOKERO_X - 4.2, 1.7, 1.2)), mg + Vector3(0, 1.2, -0.6))
		await _snap_at("lokeromies_lahi", mg + (main.linja_int.global_transform.basis * Kuriiri.MIES_KATSE).normalized() * 1.6 + Vector3(0, 1.65, 0),
			mg + Vector3(0, 1.6, 0), 45.0)
	await _lokerolla()
	_ok(main._talk_who == "lokeromies" and main._talk_box._line == Kuriiri.MIES_HELLO, "lokeromies puhuu: '%s'" % main._talk_box._line)
	_ok("kuriiri_anna" in _ids("lokeromies") and "kuriiri_kytta" in _ids("lokeromies"), "valinnat %s" % [_ids("lokeromies")])
	var paiva3: int = main.day
	velka0 = velka.velka
	main._talk_choose("kuriiri_anna")
	await _odota_aika(2.2)
	await _odota_kohtaus("pidatys_kajaani", 50)
	print("KU pidätys Kajaanissa: tila %s, päivä %d -> %d, Kajaani näkyy %s, prosessi %d, halli aktiivinen %s, mies %s" % [main.state,
		paiva3, main.day, main.kajaani.visible, main.kajaani.process_mode, main.linja_int.active, ku._mies])
	_ok(main.day == paiva3 + 1 and not main.state in main.KAJAANI_STATES and main.state != "cutscene", "pidätys Kajaanissa: herätys kotona (tila %s)" % main.state)
	_ok(not main.kajaani.visible and main.kajaani.process_mode == Node.PROCESS_MODE_DISABLED and not main.linja_int.active,
		"Kajaanin kartta ja halli pois päältä")
	# Vanhaan velkaan (ratsiapidätyksen 300 mk) tulee yön korko ennen uutta kirjausta (velka.gd on listassa ennen kuriiria).
	_ok(ku._mies == null and not ku.paketti and velka.velka >= velka0 + Kuriiri.VELKA, "mies pois, paketti meni, velka +300 (%d -> %d)" % [velka0, velka.velka])
	_ok(main.player.controls_enabled or main.walker_out.controls_enabled or main._active_walker().controls_enabled, "ohjaus takaisin")
	await _snap("kotona_pidatyksen_jalkeen")

	# --- 5b. Kieltäytyminen: "Sää oot kyttä." ja kämppätarjous ---
	ku.load_from(cfg3)
	ku.keikka_day = main.day
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	main._enter_kajaani()
	await _frames(30)
	main._enter_linja(0)
	await _frames(10)
	_ok(ku.mies_paikalla(), "lokeromies taas hallissa")
	var maine0: float = main.maine
	raha0 = main.money
	await _lokerolla()
	main._talk_choose("kuriiri_kytta")
	await _frames(5)
	_ok(ku.torjuttu and main.maine == minf(maine0 + Kuriiri.MAINE_TUNNISTUS, 100.0) and main._talk_box._line.contains(Kuriiri.MIES_LAHTEE),
		"kyttä tunnistettu: maine +2 ('%s')" % main._talk_box._line)
	_ok("kuriiri_lokeroon" in _ids("lokeromies"), "paketti lokeroon -valinta")
	await _odota_aika(1.0)
	await _snap("lokeromies_lahtee")
	main._talk_choose("kuriiri_lokeroon")
	await _frames(5)
	print("KU kolmas toimitus: '%s'" % main._msg.text)
	_ok(ku.keikat == 3 and _t().lippu("kuriiri_kamppa") and main._msg.text.contains("–P"), "kolmas keikka: kämppätarjous")
	_ok(main.money == raha0 + Kuriiri.PALKKIO, "kolmas keikka: +150 mk")
	_ok(main.quest_progress("kuriiri") == "keikat 3 / 3", "edistyminen 3 / 3")
	await _odota_aika(6.0)
	_ok(ku._mies == null, "lokeromies lähti hallista")
	_ok(not ku.luukulla(), "kolmen keikan jälkeen ei uusia")

	# --- 6. Toimittamaton paketti seuraavana aamuna ---
	velka0 = velka.velka
	ku.paketti = true
	ku.keikka_day = main.day - 1
	var aamu: String = ku.aamu(true)
	_ok(aamu == Kuriiri.VELKA_AAMU and not ku.paketti and velka.velka == velka0 + Kuriiri.VELKA, "viemättä jäänyt paketti: velka +300 ('%s')" % aamu)
	_ok(ku.aamu(true) == "", "velka kirjataan kerran")

	# --- 9. Tallennus ---
	ku.paketti = true
	ku.keikka_day = 7
	ku.ratsia_tehty = true
	var cfg := ConfigFile.new()
	ku.save_to(cfg)
	var k2 = Kuriiri.new()
	k2.game = main
	k2.load_from(cfg)
	_ok(k2.keikat == 3 and k2.paketti and k2.keikka_day == 7 and k2.ratsia_tehty and k2.torjuttu, "tallennus ja lataus")
	ku.paketti = false
	print("KU valmis, vikoja %d" % vikoja)
