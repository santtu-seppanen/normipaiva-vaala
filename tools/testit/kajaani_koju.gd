extends Node
## Luku 7 Kajaani (#170), harmaa tie: Korpi-Kallen serkun koju Kauppatorilla (rikos/koju.gd, getaway.gd aukiolo).
## Ajo: aja.sh scene kajaani_koju  (kuvat <polku>_kajaani_koju_*.png, lyhenne KK).
## Tarkistaa: Kallen vinkki vain näytöksessä III, Kimmon paljastus kerran ja kolmella ehdolla, kojupäivän ehdot (9–16,
## kerran päivässä), palkka ja kuumuus, pelaaja kojun takana, asiakastapaus molemmilla valinnoilla (ja Esc ei ohita sitä),
## kolmas päivä ja oma pöytä (45 mk), vahvistin Jarnolle illalla (raha, kuumuus, lippu, näkyy kädessä), Kimmon ja Ailin
## aukiolo 9–18, getawayn vanhat ostot, edistymisrivit, tallennus ja lataus.

const Quests := preload("res://scripts/quests.gd")
const Koju := preload("res://scripts/rikos/koju.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kajaani_koju_" + suffix + ".png")
	return "user://kajaani_koju_" + suffix + ".png"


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


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 50.0) -> void:
	var tc := Camera3D.new()
	tc.far = 3000.0
	tc.fov = fov
	main.add_child(tc)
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


func _ko():
	return main.rikos_osa("koju")


func _ga():
	return main.rikos_osa("getaway")


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _opt(who: String, id: String) -> Dictionary:
	for o in main._talk_options(who):
		if o.id == id:
			return o
	return {}


## Odota, kunnes kojupäivän vaihe on v (tai aikaraja s).
func _odota_vaihe(v: String, s := 900.0) -> bool:  # seinäkelloa: hitaalla koneella ruutu kestää sekunteja
	var t0 := Time.get_ticks_msec()
	while _ko()._vaihe != v and Time.get_ticks_msec() - t0 < s * 1000.0:
		await get_tree().process_frame
	return _ko()._vaihe == v


## Kojupäivän häivytys valmis (koju.gd _feidi): kuva ei musta. Seinäkelloa, koska pelikello on hidastettu.
func _odota_valo(s := 60.0) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		var r = _ko()._fade_rect
		if r == null or not is_instance_valid(r) or r.modulate.a < 0.02:
			return
		await get_tree().process_frame


func _walker_kimmolle() -> void:
	var k: Node3D = main.kajaani
	var km: Node3D = _ga().kimmo()
	var kf: Vector3 = -km.global_basis.z
	k.walker.position = km.position + Vector3(kf.x, 0, kf.z) * 1.6 + Vector3(0, 0.3, 0)
	k.walker.velocity = Vector3.ZERO
	await _frames(6)


func _nollaa() -> void:
	var ko = _ko()
	ko.paivat = 0
	ko.koju_day = -1
	ko.osat = 0
	ko.osat_day = -1
	ko.vahvistin = false
	ko.asiakkaat = 0
	ko.palautettu = 0
	for f in ["serkku_vinkki", "serkku_tavattu", "koju_paikka", "pilluralli_osat", "kalle_keikka"]:
		_t().aseta_lippu(f, false)


## Yksi kojupäivä alusta loppuun Kimmon valinnalla: palauttaa {money, kuumuus, clock} ennen.
func _kojupaiva() -> Dictionary:
	var ko = _ko()
	var ennen := {"money": main.money, "kuumuus": _t().arvo("kuumuus"), "clock": main.clock_min, "harmaa": float(_t().tie.get("harmaa", 0.0))}
	await _walker_kimmolle()
	main._talk_open("videokimmo", _ga().kimmo())
	await _frames(2)
	main._talk_choose("koju_pida")
	await _frames(2)
	_ok(main._talk_box._line in [ko.PYYNTO, ko.PYYNTO_OMA], "Kimmon pyyntö ('%s')" % str(main._talk_box._line).left(40))
	main._talk_choose("koju_aloita")
	return ennen


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	var ko = _ko()
	var ga = _ga()
	_ok(ko != null and ga != null, "osat koju ja getaway ladattu")
	if ko == null or ga == null:
		print("KK valmis, vikoja %d" % vikoja)
		return
	_nollaa()

	# --- Kallen vinkki vain näytöksessä III ---
	_t().naytos = 2
	var h2: String = main._talk_hello("kalle")
	_ok(h2 != ko.VINKKI and not _t().lippu("serkku_vinkki"), "Kallen vinkki ei näytöksessä II")
	_t().nosta_naytos(3)
	var h3: String = main._talk_hello("kalle")
	_ok(h3 == ko.VINKKI and _t().lippu("serkku_vinkki"), "Kallen vinkki näytöksessä III ja lippu serkku_vinkki")
	_ok(main._talk_hello("kalle") != ko.VINKKI, "Kallen vinkki vain kerran")
	_ok(main.quest_progress("koju_paivat") == "kojupäiviä 0 / 3", "edistyminen alussa ('%s')" % main.quest_progress("koju_paivat"))

	# --- Kajaaniin ---
	main.money = 200.0
	main.clock_min = 12.0 * 60.0
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(40)
	var k: Node3D = main.kajaani
	var km: Node3D = ga.kimmo()
	_ok(km != null and ga.koju_solmu() != null, "Kimmo ja koju torilla")
	if km == null:
		print("KK valmis, vikoja %d" % vikoja)
		return
	await _walker_kimmolle()

	# --- Kimmon paljastus: ei ilman Kallea, kerran, kolmella ehdolla ---
	_t().aseta_lippu("serkku_vinkki", false)
	var hk: String = main._talk_hello("videokimmo")
	_ok(hk != ko.PALJASTUS and not _t().lippu("serkku_tavattu"), "ei paljastusta ilman Kallen yhteyttä")
	_ok(not "koju_pida" in _ids("videokimmo"), "ei kojupäivää ennen serkun tapaamista")
	for ehto in ["serkku_vinkki", "kalle_keikka", "first:korpikalle"]:
		_t().aseta_lippu("serkku_tavattu", false)
		_t().aseta_lippu("serkku_vinkki", false)
		_t().aseta_lippu("kalle_keikka", false)
		main.tilat.firsts.erase("korpikalle")
		if ehto.begins_with("first:"):
			main.tilat.firsts.append("korpikalle")
		else:
			_t().aseta_lippu(ehto)
		var hp: String = main._talk_hello("videokimmo")
		_ok(hp == ko.PALJASTUS and _t().lippu("serkku_tavattu"), "Kimmon paljastus ehdolla %s" % ehto)
		_ok(main._talk_hello("videokimmo") != ko.PALJASTUS, "paljastus vain kerran (%s)" % ehto)
	main.tilat.firsts.erase("korpikalle")
	km.play("Idle", 0.0)  # suorat _talk_hello-kutsut jättivät puheanimaation päälle
	await _frames(3)
	# Kuva: Kimmo puhuu (paljastus avatussa keskustelussa, Idle_Talking).
	_t().aseta_lippu("serkku_tavattu", false)
	_t().aseta_lippu("serkku_vinkki")
	main._talk_open("videokimmo", km)
	await _frames(20)
	_ok(main._talk_box._line == ko.PALJASTUS and str(km._current) == "Idle_Talking", "Kimmo puhuu paljastuksen Idle_Talkingilla ('%s')" % km._current)
	var kf: Vector3 = -km.global_basis.z
	var side: Vector3 = km.global_basis.x
	await _snap_at("01_kimmo_puhuu", km.global_position + kf * 2.2 - side * 2.4 + Vector3(0, 1.5, 0), km.global_position + Vector3(0, 1.45, 0), 40.0)
	main._talk_box.close()
	await _frames(3)
	_ok(str(km._current) != "Idle_Talking", "Kimmo palaa Idleen keskustelun jälkeen")

	# --- Kojupäivän ehdot: kello ---
	main.clock_min = 8.0 * 60.0 + 30.0
	_ok(_opt("videokimmo", "koju_pida").get("enabled", true) == false, "kojupäivä ei klo 8.30")
	main.clock_min = 16.0 * 60.0 + 30.0
	_ok(_opt("videokimmo", "koju_pida").get("enabled", true) == false, "kojupäivä ei klo 16.30")
	main.clock_min = 12.0 * 60.0
	_ok(_opt("videokimmo", "koju_pida").get("enabled", false) == true, "kojupäivä klo 12")

	# --- Päivä 1: palkka, kuumuus, kello ja pelaaja kojun takana ---
	# Hitaalla ohjelmallisella renderöinnillä ruutu kestää sekunteja, mutta pelin aika etenee ruudussa enintään
	# fysiikka-askelten katon verran (n. 0,13 s): kojulla oloaika (3,2 pelisekuntia, koju.gd aloita) on kymmeniä
	# ruutuja. Siksi odotukset seinäkelloa väljästi, ja kuvat otetaan heti häivytyksen jälkeen (_odota_valo).
	var e1: Dictionary = await _kojupaiva()
	_ok(await _odota_vaihe("kojulla"), "häivytyksen jälkeen kojulla")
	await _odota_valo()
	var mp: Vector3 = ko.myyjan_paikka()
	var wd := Vector2(k.walker.position.x - mp.x, k.walker.position.z - mp.z).length()
	_ok(wd < 0.4 and not km.visible, "pelaaja kojun takana (%.2f m), Kimmo poissa" % wd)
	_ok(not k.walker.controls_enabled, "ohjaus lukittu kojupäivän ajan")
	var kt: Transform3D = ga.koju_solmu().global_transform
	await _snap_at("02_pelaaja_kojun_takana", kt * Vector3(1.4, 1.7, 4.2), kt * Vector3(0, 1.0, 0), 45.0)
	await _snap("03_kojupaiva_viesti")
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	# Kävelijä seisoo Kajaanissa maaston törmäyksellä (asfalttinauha 7 cm yllä, Asento.solids näkee jalat asfaltissa):
	# yleinen kävelijän piirre, ei koju.gd:n vika, joten vain tieto (avoimissa vioissa).
	print("KK kävelijä kojun takana: jalat %.2f, maasto %.2f" % [k.walker.position.y, k.h(k.walker.position.x, k.walker.position.z)])
	_ok(await _odota_vaihe(""), "Kimmo palasi")
	await _frames(5)
	_ok(km.visible and main._talk_box.is_open() and main._talk_box.speaker == main.TALKERS.videokimmo[0], "Kimmo näkyy ja puhuu palattuaan")
	var wf: Vector3 = k.walker.position
	var mp2: Vector3 = ko.myyjan_paikka()
	_ok(Vector2(wf.x - mp2.x, wf.z - mp2.z).length() > 1.2, "pelaaja kojun edessä, ei Kimmon päällä")
	_ok(is_equal_approx(main.money, e1.money + ko.PALKKA), "palkka 30 mk (%.0f -> %.0f)" % [e1.money, main.money])
	_ok(is_equal_approx(float(_t().tie.get("harmaa", 0.0)), e1.harmaa + ko.PALKKA), "palkka harmaan tien laskuriin")
	_ok(is_equal_approx(_t().arvo("kuumuus"), e1.kuumuus + ko.KUUMUUS_PAIVA), "kuumuus +2 (%.0f)" % _t().arvo("kuumuus"))
	_ok(absf(main.clock_min - e1.clock - 120.0) < 10.0, "kello +2 h (%s)" % main._hhmm(main.clock_min))
	_ok(ko.paivat == 1 and ko.koju_day == main.day, "kojupäivä kirjattu")
	main._talk_box.close()
	await _frames(3)
	_ok(k.walker.controls_enabled, "ohjaus takaisin keskustelun jälkeen")
	main.clock_min = 12.0 * 60.0
	var o2: Dictionary = _opt("videokimmo", "koju_pida")
	_ok(not o2.get("enabled", true) and str(o2.get("reason", "")).contains("huomenna"), "kerran päivässä ('%s')" % o2.get("reason", ""))
	_ok(main.quest_progress("koju_paivat") == "kojupäiviä 1 / 3", "edistyminen 1 / 3")

	# --- Päivä 2 ---
	main.day += 1
	main.clock_min = 10.0 * 60.0
	await _kojupaiva()
	_ok(await _odota_vaihe("kojulla") and await _odota_vaihe(""), "päivä 2 läpi")
	main._talk_box.close()
	await _frames(3)
	_ok(ko.paivat == 2 and main.quest_progress("koju_paivat") == "kojupäiviä 2 / 3", "edistyminen 2 / 3")

	# --- Päivä 3: asiakas tunnistaa radion, anna takaisin; sitten oma pöytä ---
	main.day += 1
	main.clock_min = 11.0 * 60.0
	await _kojupaiva()
	_ok(await _odota_vaihe("asiakas"), "päivä 3: asiakastapaus")
	await _frames(10)
	_ok(main._talk_box.is_open() and main._talk_box.speaker == "Asiakas" and main._talk_box._line == ko.ASIAKAS.trim_prefix("Asiakas: "), "asiakkaan repliikki")
	var asiakas: Node3D = ko._asiakas
	_ok(asiakas != null and asiakas.visible and ko._radio != null, "asiakas (3D) ja radio tiskillä")
	if asiakas != null:
		var la: int = Asento.solids(asiakas, k, 2.0)
		_ok(la == 0, "asiakas ilman läpimenoja (%d)" % la)
		await _snap_at("04_asiakas", kt * Vector3(2.6, 1.8, 3.4), kt * Vector3(0, 1.1, 0.6), 50.0)
		await _snap_at("05_asiakas_radio", kt * Vector3(0.9, 1.5, 1.6), kt * Vector3(-0.05, 1.0, 0.35), 40.0)
	# Esc ei ohita tapausta.
	main._talk_box.close()
	await _frames(4)
	_ok(main._talk_box.is_open() and main._talk_box.speaker == "Asiakas", "suljettu asiakastapaus aukeaa uudelleen")
	var m3: float = main.money
	main._talk_choose("koju_radio_anna")
	_ok(is_equal_approx(main.money, m3 - ko.RADIO_HINTA), "radio takaisin −10 mk")
	_ok(await _odota_vaihe(""), "Kimmo palasi asiakkaan jälkeen")
	await _frames(5)
	_ok(main._talk_box.is_open() and main._talk_box._line == ko.KIMMO_RADIO, "Kimmo: 'No voi...' ('%s')" % str(main._talk_box._line).left(30))
	_ok(_t().lippu("koju_paikka") and main.quest_flag("koju_paikka"), "kolmannen päivän jälkeen oma pöytä (koju_paikka)")
	_ok(main._talk_box._pages.has(ko.OMA_POYTA), "oman pöydän tarjous Kimmon seuraavana repliikkinä")
	main._talk_box.close()
	await _frames(5)
	_ok(ko._poyta != null and is_instance_valid(ko._poyta), "oma pöytä rakennettu kojun viereen")
	_ok(main.quest_progress("koju_paivat") == "oma pöytä torilla", "edistyminen: oma pöytä")
	if ko._poyta != null:
		var aili: Node3D = ga._k.aili
		var pd: float = ko._poyta.global_position.distance_to(aili.global_position)
		_ok(pd > 1.5, "oma pöytä ei Ailin päällä (%.1f m)" % pd)
		await _snap_at("06_oma_poyta", kt * Vector3(ko._poyta_x() * 0.5, 2.2, 5.0), kt * Vector3(ko._poyta_x() * 0.5, 0.8, 0.2), 50.0)
		await _snap_at("06b_oman_poydan_tavarat", kt * Vector3(ko._poyta_x() + 0.2, 1.65, 1.55), kt * Vector3(ko._poyta_x(), 0.92, 0.28), 58.0)

	# --- Päivä 4: oma pöytä 45 mk ---
	main.day += 1
	main.clock_min = 12.0 * 60.0
	var e4: Dictionary = await _kojupaiva()
	_ok(await _odota_vaihe("kojulla"), "päivä 4 kojulla")
	await _odota_valo()
	mp = ko.myyjan_paikka()
	wd = Vector2(k.walker.position.x - mp.x, k.walker.position.z - mp.z).length()
	_ok(wd < 0.4, "pelaaja oman pöydän takana (%.2f m)" % wd)
	await _snap_at("07_oma_poyta_myymassa", kt * Vector3(ko._poyta_x(), 1.7, 4.0), kt * Vector3(ko._poyta_x(), 1.0, 0), 45.0)
	_ok(await _odota_vaihe(""), "päivä 4 läpi")
	_ok(is_equal_approx(main.money, e4.money + ko.PALKKA_OMA), "oman pöydän palkka 45 mk (%.0f)" % (main.money - e4.money))
	main._talk_box.close()
	await _frames(3)

	# --- Päivä 6: asiakas, kiistä ---
	ko.paivat = 5
	main.day += 1
	main.clock_min = 12.0 * 60.0
	await _kojupaiva()
	_ok(await _odota_vaihe("asiakas"), "päivä 6: asiakastapaus")
	await _frames(4)
	var k6: float = _t().arvo("kuumuus")
	var m6: float = main.money
	main._talk_choose("koju_radio_kiella")
	_ok(is_equal_approx(_t().arvo("kuumuus"), k6 + ko.KUUMUUS_KIELTO) and is_equal_approx(main.money, m6), "kiisto: kuumuus +5, raha ennallaan")
	_ok(main._talk_box._line == ko.MUTINA and str(main._talk_box._info).contains(ko.KIELTO), "asiakas lähtee mutisten")
	await _snap("08_kiisto")
	main._talk_choose("koju_jatka")
	_ok(await _odota_vaihe(""), "päivä 6 läpi")
	main._talk_box.close()
	await _frames(3)

	# --- Vahvistin: Kimmolta päivällä, Jarnolle illalla ---
	main.day += 1
	main.clock_min = 13.0 * 60.0
	await _walker_kimmolle()
	_ok("koju_osat" in _ids("videokimmo"), "Kimmolla vahvistin tarjolla")
	main._talk_open("videokimmo", km)
	await _frames(2)
	main._talk_choose("koju_osat")
	_ok(ko.vahvistin and main._talk_box._line == ko.VAHVISTIN, "vahvistin reppuun")
	_ok(main.inventory_items().any(func(it: Dictionary) -> bool: return str(it.name) == "Vahvistin (löytynyt)"), "repussa 'Vahvistin (löytynyt)'")
	_ok(not "koju_osat" in _ids("videokimmo"), "vahvistin kerran päivässä")
	main._talk_box.close()
	await _frames(5)
	_ok(ko._amp != null and ko._amp.visible, "vahvistin näkyy kädessä")
	var pk = main.rikos_osa("pilluralli")
	main.clock_min = 19.0 * 60.0
	await _frames(3)
	if k.pilluralli_spot == Vector3.INF:
		_vika("pilluralli-paikkaa ei ole")
	else:
		await pk._siirra(k.to_global(k.pilluralli_spot - k.pilluralli_out * 9.0), k.to_global(k.pilluralli_spot))
		await _frames(10)
		var jarno: Node3D = pk._porukka[0]
		var jp: Vector3 = jarno.global_position
		var to: Vector3 = (k.walker.global_position - jp)
		to.y = 0.0
		k.walker.global_position = jp + to.normalized() * 1.6 + Vector3(0, 0.2, 0)
		k.walker.rotation.y = atan2(to.x, to.z)  # kasvot Jarnoon (B.yaw_to(-to))
		await _frames(20)
		_ok(ko._amp != null and ko._amp.visible, "vahvistin näkyy yhä parkissa (pilluralli set_carrying ei pyyhi)")
		_ok("koju_vahvistin" in _ids("pilluralli"), "Jarnolle valinta 'Anna vahvistin'")
		var wpos: Vector3 = k.walker.global_position
		var mid: Vector3 = (wpos + jp) * 0.5
		await _snap_at("09_jarno_vahvistin", mid + to.normalized().cross(Vector3.UP) * 3.2 + to.normalized() * 1.0 + Vector3(0, 1.5, 0),
			mid + Vector3(0, 0.9, 0), 50.0)
		var m7: float = main.money
		var k7: float = _t().arvo("kuumuus")
		main._talk_open("pilluralli", jarno)
		await _frames(3)
		main._talk_choose("koju_vahvistin")
		await _frames(3)
		_ok(is_equal_approx(main.money, m7 + ko.OSAT_PALKKA) and is_equal_approx(_t().arvo("kuumuus"), k7 + ko.KUUMUUS_OSAT),
			"Jarno: +40 mk ja kuumuus +5")
		_ok(_t().lippu("pilluralli_osat") and not ko.vahvistin and ko.osat == 1 and main._talk_box._line == ko.JARNO_EKA, "lippu pilluralli_osat, vahvistin pois")
		await _snap("10_jarno_kiittaa")
		main._talk_box.close()
		await _frames(5)
		_ok(ko._amp == null or not ko._amp.visible, "vahvistin pois kädestä")

	# --- Aukiolo: Kimmo ja Aili 9–18 ---
	var aili2: Node3D = ga._k.aili
	main.clock_min = 19.0 * 60.0  # pelaaja on parkissa, kaukana torilta
	await _frames(4)
	_ok(not km.visible and not aili2.visible and not ga.myyjat(), "klo 19 myyjät poissa")
	main.clock_min = 8.0 * 60.0
	await _frames(4)
	_ok(not km.visible and not aili2.visible, "klo 8 myyjät poissa")
	main.clock_min = 9.0 * 60.0 + 10.0
	await _frames(4)
	_ok(km.visible and aili2.visible, "klo 9.10 koju auki")
	await _walker_kimmolle()
	main.clock_min = 18.0 * 60.0 + 10.0
	await _frames(4)
	_ok(km.visible, "klo 18.10 Kimmo ei katoa asiakkaan edestä")
	k.walker.position += Vector3(30, 0.5, 0)
	await _frames(6)
	_ok(not km.visible, "klo 18.10 koju kiinni, kun pelaaja lähti")
	await _snap_at("11_koju_kiinni", kt * Vector3(1.4, 2.0, 5.0), kt * Vector3(0, 1.0, 0), 50.0)

	# --- Getawayn vanhat ostot toimivat ---
	main.clock_min = 12.0 * 60.0
	await _frames(3)
	await _walker_kimmolle()
	ga.kamera = false
	ga.teline = false
	ga.valeasu = false
	ga.asennettu = false
	main.money = 200.0
	main._talk_open("videokimmo", km)
	await _frames(2)
	var kids: Array = _ids("videokimmo")
	_ok("ga_kamera" in kids and "koju_pida" in kids, "Kimmolla sekä kamera että kojupäivä")
	main._talk_choose("ga_kamera")
	await _frames(2)
	main._talk_choose("ga_teline")
	await _frames(2)
	main._talk_box.close()
	main._talk_open("kirppisaili", aili2)
	await _frames(2)
	main._talk_choose("ga_valeasu")
	await _frames(2)
	var hatut: bool = _ids("kirppisaili").any(func(i: String) -> bool: return i.begins_with("ga_hattu_"))
	main._talk_box.close()
	_ok(ga.kamera and ga.teline and ga.valeasu and hatut, "getaway: kamera, teline, valeasu ja hatut ostettavissa")

	# --- Tallennus ja lataus ---
	ko.vahvistin = true
	var cfg := ConfigFile.new()
	ko.save_to(cfg)
	var k2 = Koju.new()
	k2.game = main
	k2.load_from(cfg)
	_ok(k2.paivat == ko.paivat and k2.koju_day == ko.koju_day and k2.osat == ko.osat and k2.osat_day == ko.osat_day
		and k2.vahvistin and k2.asiakkaat == ko.asiakkaat and k2.palautettu == ko.palautettu, "tallennus ja lataus (rikos_koju)")
	var k3 = Koju.new()
	k3.game = main
	k3.load_from(ConfigFile.new())
	_ok(k3.paivat == 0 and k3.koju_day == -1 and not k3.vahvistin, "vanha tallennus: oletukset")
	ko.vahvistin = false
	print("KK valmis, vikoja %d" % vikoja)
