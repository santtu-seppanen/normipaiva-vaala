extends Node
## Luku 7 Kajaani (#170), rehellinen tie: paperitehtaan sijaisuus (scripts/rikos/paperitehdas.gd).
## Ajo: aja.sh scene kajaani_tehdas  (kuvat <polku>_kajaani_tehdas_*.png).
## Tarkistaa: suositukset jokaisesta lähteestä (Santtu luottamus 70, myös puhelimessa; Kaisuan isäntä luvun 2 jälkeen;
## työkkärin kortti + kertausharjoitus lipuista) ja raja 2, valinnat vain näytöksessä 3; Pitkän Tanelin Teron porttivahti
## (ei voitettu / ei suosituksia / kunnossa) ja kädenvääntö yhä saatavilla (myös näytöksen 3 ulkopuolella vanha polku);
## portti Tehdaskadun päässä (puomi, koppi, kyltti, UPM-nimi päivästä) ja Pöllänen arkisin 6–16 puhevihjeineen; puheet
## ennen ja jälkeen Teron, palkkaus, vuoron ehdot (arkipäivä, kello, humala, kerran päivässä), kello +8 h, raha +60,
## kuumuus −5, edistymisrivit, kirjaston tunnistus kerran ja tallennus. Kuvat: portti ja kyltti, Pöllänen puheessa,
## Tero puheessa, kirjasto.

const Pt := preload("res://scripts/rikos/paperitehdas.gd")
const BarGame := preload("res://scripts/bar_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KT OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kajaani_tehdas_" + suffix + ".png")
	return "user://kajaani_tehdas_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 60.0) -> void:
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


func _pt():
	return main.rikos_osa("paperitehdas")


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _opt(who: String, id: String) -> Dictionary:
	for o in main._talk_options(who):
		if o.id == id:
			return o
	return {}


func _lippu(n: String) -> bool:
	return _t().lippu(n)


func _nollaa() -> void:
	for n in ["suositus_santtu", "suositus_isanta", "tehdas_suositukset", "tehdas_tero", "tehdas_palkattu", "tehdas_vuoro",
			"tyokkari_kortti", "kirjasto_tunnistus", "uusi_peli"]:
		_t().aseta_lippu(n, false)
	for f in ["tero_voitto", "ammunta_lapi"]:
		main.tilat.firsts.erase(f)
	var pt = _pt()
	pt.vuorot = 0
	pt.vuoro_day = -1


func _puhu(who: String, id: String, node: Node3D = null) -> String:
	main._talk_open(who, node)
	await _frames(2)
	main._talk_choose(id)
	await _frames(2)
	var line: String = main._talk_box._line
	if main._talk_box.is_open():
		main._talk_box.close()
	await _frames(2)
	return line


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 900:
		await get_tree().process_frame
		tw += 1
	var pt = _pt()
	_ok(pt != null, "osa paperitehdas ladattu")
	if pt == null:
		print("KT valmis, vikoja %d" % vikoja)
		return
	_nollaa()
	main.day = 8  # maanantai, UPM-nimi (UPM_PAIVA 8)
	main.clock_min = 12.0 * 60.0

	# --- Näytös 2: ei tehdasvalintoja, Teron kädenvääntö vanhaan tapaan.
	_t().naytos = 2
	_t().muuta("luottamus", 100.0)
	_ok(not "paperitehdas_santtu" in _ids("santtu"), "näytös 2: ei suositusvalintaa Santulla")
	_ok(not pt.kajaani_acted("taneli_tero"), "näytös 2: Tero ei siepattu (vanha kädenvääntö)")
	_t().naytos = 3

	# --- Suositukset: Santtu.
	_t().aseta("luottamus", 50.0)
	_ok("paperitehdas_santtu" in _ids("santtu"), "näytös 3: Santulla valinta 'Suosittelisitko mua paperitehtaalle?'")
	var l := await _puhu("santtu", "paperitehdas_santtu")
	_ok(not _lippu("suositus_santtu") and l == Pt.SANTTU_EI, "Santtu luottamus 50: ei suositusta ('%s')" % l)
	_t().aseta("luottamus", 70.0)
	l = await _puhu("santtu", "paperitehdas_santtu")
	_ok(_lippu("suositus_santtu") and l == Pt.SANTTU_OK, "Santtu luottamus 70: suositus ('%s')" % l.left(40))
	_ok(not "paperitehdas_santtu" in _ids("santtu"), "Santun valinta poistui suosituksen jälkeen")
	_ok(not _lippu("tehdas_suositukset"), "yksi suositus ei riitä")
	_ok(main.quest_progress("tehdas_suositukset") == "suosituksia 1 / 2", "edistyminen '%s'" % main.quest_progress("tehdas_suositukset"))
	# Puhelin: sama valinta Santun soitossa.
	_t().aseta_lippu("suositus_santtu", false)
	_ok("paperitehdas_santtu" in _ids("puhelin_santtu"), "Santun puhelussa suositusvalinta")
	main._talk_open("puhelin_santtu", null)
	await _frames(2)
	main._talk_choose("paperitehdas_santtu")
	await _frames(2)
	var tel_ids: Array = main._talk_box._options.map(func(o: Dictionary) -> String: return o.id)
	_ok(_lippu("suositus_santtu") and "lopeta" in tel_ids and not "juttu" in tel_ids, "puhelimessa suositus, valinnat %s" % [tel_ids])
	main._talk_box.close()
	await _frames(2)

	# --- Isäntä: ennen ja jälkeen luvun 2.
	_ok("paperitehdas_isanta" in _ids("isanta_kaisua"), "Kaisuan isännällä suositusvalinta")
	l = await _puhu("isanta_kaisua", "paperitehdas_isanta")
	_ok(not _lippu("suositus_isanta") and l == Pt.ISANTA_EI, "isäntä ennen talkoita: '%s'" % l)
	var luku2 := ["maatila_kaisua_isanta", "maatila_kaisua_niitto", "maatila_kaisua_karhous", "maatila_kaisua_paalaus",
		"maatila_kaisua_latoon", "maatila_kaisua_paalikauppa", "maatila_kaisua_puinti", "maatila_kaisua_kuivuri"]
	var lisatyt: Array = []
	for f in luku2:
		if not f in main.tilat.firsts:
			main.tilat.firsts.append(f)
			lisatyt.append(f)
	_ok(main._luku_tehty("luku7"), "luku 2 (Kaisua) tehty testissä")
	l = await _puhu("isanta_kaisua", "paperitehdas_isanta")
	_ok(_lippu("suositus_isanta") and l == Pt.ISANTA_OK, "isäntä talkoiden jälkeen: suositus")
	await _frames(2)
	_ok(_lippu("tehdas_suositukset"), "kaksi suositusta: lippu tehdas_suositukset")
	_ok(main.quest_flag("tehdas_suositukset"), "quest_flag tehdas_suositukset")
	for f in lisatyt:
		main.tilat.firsts.erase(f)

	# --- Kortti + kertaus ja raja 2 ilman muita.
	_t().aseta_lippu("suositus_santtu", false)
	_t().aseta_lippu("suositus_isanta", false)
	_t().aseta_lippu("tehdas_suositukset", false)
	_t().aseta_lippu("tyokkari_kortti")
	_ok(pt.suositukset().is_empty(), "kortti ilman kertausta ei ole suositus")
	main.tilat.firsts.append("ammunta_lapi")
	_ok(pt.suositukset() == ["kortti"], "kortti + kertaus (ammunta) = yksi suositus")
	pt.tick(false)
	_ok(not _lippu("tehdas_suositukset"), "pelkkä kortti + kertaus ei riitä")
	_t().aseta_lippu("suositus_santtu")
	pt.tick(false)  # Vaalan ruutu (osa tarkistaa suositukset ulkona, Kajaanissa ja aamulla)
	_ok(_lippu("tehdas_suositukset"), "Santtu + kortti: tehdas_suositukset nousee tickissä")
	_t().aseta_lippu("tehdas_suositukset", false)
	_t().aseta_lippu("suositus_santtu", false)

	# --- Kajaani, kirjasto (tunnistus kerran).
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	var maine0: float = main.maine
	main._enter_kirjasto()
	await _frames(20)
	main._talk_open("kirjastonhoitaja", null)
	await _frames(6)
	_ok(main._talk_box._line == Pt.KIRJASTO_TXT, "kirjastonhoitaja tunnistaa: '%s'" % main._talk_box._line.left(50))
	_ok(_lippu("kirjasto_tunnistus") and is_equal_approx(main.maine, minf(maine0 + 1.0, 100.0)), "maine +1 (%.0f -> %.0f)" % [maine0, main.maine])
	await _snap("kirjasto")
	main._talk_box.close()
	await _frames(3)
	main._talk_open("kirjastonhoitaja", null)
	await _frames(3)
	_ok(main._talk_box._line != Pt.KIRJASTO_TXT and is_equal_approx(main.maine, minf(maine0 + 1.0, 100.0)), "toisella kerralla ei tunnistusta")
	main._talk_box.close()
	await _frames(3)
	main._on_kirjasto_exited("")
	await _frames(10)

	# --- Pitkä Taneli: Teron porttivahti.
	main._kajaani_baari()
	await _frames(20)
	_ok(main.state == "in_taneli", "Pitkä Taneli kävellen (tila %s)" % main.state)
	_ok(main.taneli_int.spots.tero[1] == Pt.TERO_VIHJE, "Teron vihje tehtaan aikaan: '%s'" % main.taneli_int.spots.tero[1])
	main.taneli_int.walker.position = main.taneli_int.spots.tero[0]  # Teron pisteelle (keskustelu katkeaa yli 7 m:n päästä)
	await _frames(3)
	main._on_taneli_acted("tero")
	await _frames(6)
	print("KT tero: auki %s, puhuja '%s'" % [main._talk_box.is_open(), main._talk_who])
	_ok(main._talk_box.is_open() and main._talk_who == "tero" and main._talk_box._line == Pt.TERO_HELLO, "Tero: '%s'" % main._talk_box._line)
	var to: Dictionary = _opt("tero", "paperitehdas_tero")
	_ok(not to.is_empty() and not to.enabled and to.reason == "voita Tero ensin", "ei voitettu: valinta harmaana (%s)" % [to])
	_ok("paperitehdas_vaanto" in _ids("tero") and "lopeta" in _ids("tero"), "kädenvääntö ja Lopeta tarjolla: %s" % [_ids("tero")])
	var ti: Node3D = main.taneli_int
	var tero_g: Vector3 = ti._tero.global_position
	await _snap_at("tero", ti.to_global(Vector3(6.7, 1.8, 2.0)), tero_g + Vector3(0, 0.9, 0), 55.0)
	# Kädenvääntö: vanha polku käynnistyy, voitto antaa first:tero_voitto.
	main._talk_choose("paperitehdas_vaanto")
	await _frames(6)
	var bar: Node = null
	for c in main.get_children():
		if c.get_script() == BarGame:
			bar = c
	_ok(bar != null and not main._talk_box.is_open(), "kädenvääntö alkoi")
	if bar != null:
		bar.finished.emit(true)
	await _frames(6)
	_ok("tero_voitto" in main.tilat.firsts, "voitto: first:tero_voitto")
	# Voitettu, mutta ei suosituksia.
	main._on_taneli_acted("tero")
	await _frames(4)
	to = _opt("tero", "paperitehdas_tero")
	_ok(to.get("enabled", false), "voiton jälkeen valinta käytössä")
	main._talk_choose("paperitehdas_tero")
	await _frames(3)
	_ok(main._talk_box._line == Pt.TERO_VAJAA and not _lippu("tehdas_tero"), "alle kaksi suositusta: '%s'" % main._talk_box._line)
	main._talk_box.close()
	await _frames(3)
	# Kunnossa: kaksi suositusta (Santtu + kortti).
	_t().aseta_lippu("suositus_santtu")
	main._on_taneli_acted("tero")
	await _frames(4)
	main._talk_choose("paperitehdas_tero")
	await _frames(3)
	_ok(main._talk_box._line == Pt.TERO_OK and _lippu("tehdas_tero"), "kunnossa: Tero puhuu Pölläselle (lippu tehdas_tero)")
	main._talk_box.close()
	await _frames(3)
	_ok(not pt.kajaani_acted("taneli_tero"), "tehdas_tero jälkeen Tero ei enää sieppaa (kädenvääntö)")
	await _frames(2)
	_ok(main.taneli_int.spots.tero[1] == Pt.TERO_VIHJE_VANHA, "vanha vihje palasi: '%s'" % main.taneli_int.spots.tero[1])
	main._on_taneli_exited()
	await _frames(15)
	_ok(main.state == "in_kajaani", "takaisin Kajaanissa (tila %s)" % main.state)

	# --- Portti Tehdaskadun päässä.
	var k: Node3D = main.kajaani
	var g: Vector2 = Pt.portti_xz()
	var d: Vector2 = Pt.kadun_suunta()
	var pr: Rect2 = k.play_rect()
	_ok(pr.has_point(g), "puomi kävelyalueella (%s, alue %s)" % [g.round(), pr])
	_ok(g.distance_to(Pt.TEHDASKATU_LOPPU) < 10.0, "puomi Tehdaskadun päässä (%.1f m)" % g.distance_to(Pt.TEHDASKATU_LOPPU))
	var appr: Vector2 = g - d * 12.0
	main.clock_min = 9.0 * 60.0
	k.walker.position = Vector3(appr.x, k.h(appr.x, appr.y) + 0.3, appr.y)
	for i in 120:
		if pt._root != null:
			break
		await _frames(1)
	await _frames(5)
	print("KT tila %s, cutscene %s, valikko %s, kajaani built %s" % [main.state, main.cutscene.busy, main._item_menu.is_open(), k.built])
	_ok(pt._root != null and pt._root.visible, "portti rakennettu ja näkyvissä")
	_ok(pt.kyltin_teksti().begins_with("UPM-KYMMENE"), "kyltti päivänä 8: '%s'" % pt.kyltin_teksti().replace("\n", " / "))
	var pol: Node3D = pt.pollanen()
	_ok(pol != null and pol.visible, "Pöllänen paikalla maanantaina klo 9")
	var lapi: int = Asento.solids(pol, pt._root)
	_ok(lapi == 0, "Pöllänen ei mene kopin tai maan läpi (%d)" % lapi)
	var gy: float = k.h(g.x, g.y)
	var gg: Vector3 = k.to_global(Vector3(g.x, gy, g.y))
	var dd := Vector3(d.x, 0, d.y)
	var nn := Vector3(-d.y, 0, d.x)
	await _snap_at("portti", gg - dd * 17.0 + nn * 1.5 + Vector3(0, 2.6, 0), gg + Vector3(0, 1.6, 0), 60.0)
	# Tehdas portin takana (#383): suurennettuna, portilta sivusta (lamppupylväs ja puu eivät peitä) ja ilmasta kaupungin päältä.
	await _snap_at("tehdas", gg - dd * 9.0 - nn * 3.0 + Vector3(0, 2.2, 0), k.to_global(Vector3(k.MILL.x, k.MILL_Y + 70.0, k.MILL.y)), 38.0)
	var ls := Vector2(-700.0, -1010.0)
	await _snap_at("tehdas_joelta", k.to_global(Vector3(ls.x, k.h(ls.x, ls.y) + 34.0, ls.y)), k.to_global(Vector3(k.MILL.x, k.MILL_Y + 60.0, k.MILL.y)), 60.0)
	# Kyltti lähempää.
	var kg: Vector3 = pt._kyltti.global_position
	var kn: Vector3 = pt._kyltti.global_basis.z
	await _snap_at("kyltti", kg + kn * 5.5 + Vector3(0, -0.6, 0), kg, 50.0)
	# Pöllänen poissa viikonloppuna ja illalla.
	main.day = 6  # lauantai (päivä < 8: Kajaani Oy -kyltti)
	await _frames(4)
	print("KT la: tila %s, cutscene %s, valikko %s, talk %s" % [main.state, main.cutscene.busy, main._item_menu.is_open(), main._talk_box.is_open()])
	_ok(not pol.visible, "lauantaina ei Pöllästä")
	_ok(pt.kyltin_teksti().begins_with("KAJAANI OY"), "kyltti päivänä 6: '%s'" % pt.kyltin_teksti().replace("\n", " / "))
	main.day = 8
	main.clock_min = 17.0 * 60.0
	await _frames(4)
	_ok(not pol.visible, "klo 17 ei Pöllästä")
	main.clock_min = 9.0 * 60.0
	await _frames(4)
	# Puhevihje lähellä.
	var plp: Vector3 = k.to_local(pol.global_position)
	var fw: Vector3 = -pol.global_basis.z  # hahmon etusuunta (B.yaw_to kääntää -Z:n katsesuuntaan)
	fw.y = 0.0
	fw = fw.normalized()
	var stand := plp + fw * 1.6
	k.walker.position = Vector3(stand.x, k.h(stand.x, stand.z) + 0.3, stand.z)
	await _frames(10)
	_ok(main._talk_prompt.visible, "puhevihje Pölläsen lähellä")

	# --- Puheet: ennen Teroa (tila palautetaan hetkeksi) ja sen jälkeen, palkkaus.
	_t().aseta_lippu("tehdas_tero", false)
	_ok(pt.hello("tyonjohtaja") == Pt.POLLANEN_ENNEN, "ennen Teroa: '%s'" % Pt.POLLANEN_ENNEN)
	_ok(not "paperitehdas_palkkaus" in _ids("tyonjohtaja"), "ennen Teroa ei palkkausta")
	_t().aseta_lippu("tehdas_tero")
	main._talk_open("tyonjohtaja", pol)
	await _frames(6)
	_ok(main._talk_box._line == Pt.POLLANEN_TERO, "Teron jälkeen: '%s'" % main._talk_box._line)
	_ok("paperitehdas_palkkaus" in _ids("tyonjohtaja"), "palkkausvalinta")
	var cam_p: Vector3 = pol.global_position + fw * 3.2 + Vector3(0, 1.75, 0) + Vector3(-fw.z, 0, fw.x) * 1.9
	await _snap_at("pollanen", cam_p, pol.global_position + Vector3(0, 1.45, 0), 50.0)
	main._talk_choose("paperitehdas_palkkaus")
	await _frames(3)
	var pl: String = main._talk_box._line
	_ok(_lippu("tehdas_palkattu"), "palkattu (lippu tehdas_palkattu)")
	_ok(pl.contains(Pt.POLLANEN_SUOSITUS.santtu) and pl.contains(Pt.POLLANEN_SUOSITUS.kortti) and pl.ends_with(Pt.POLLANEN_PALKKAUS),
		"palkkauspuhe suosittelijoiden mukaan: '%s'" % pl)
	await _snap_at("palkkaus", cam_p, pol.global_position + Vector3(0, 1.45, 0), 50.0)
	_ok(main.quest_progress("tehdas_suositukset") == "vuoroja 0", "edistyminen palkattuna '%s'" % main.quest_progress("tehdas_suositukset"))
	_ok(main.quests.check("flag:tehdas_palkattu", main.tilat.firsts, main.quest_flag), "vaihe k7_tehdas tehty")
	main._talk_box.close()
	await _frames(3)

	# --- Vuoron ehdot.
	print("KT humala ennen vuoroa %.2f (Teron tuopit)" % main.tilat.value("humala"))
	main.tilat.add("humala", -1.0)
	# Ennen kahdeksaa peli on vielä "yötä" (sammuminen): kello asetetaan ja luetaan ilman ruutuja välissä.
	main.clock_min = 6.5 * 60.0
	var vo: Dictionary = _opt("tyonjohtaja", "paperitehdas_vuoro")
	_ok(not vo.is_empty() and not vo.enabled, "klo 6.30 vuoro ei ala (%s)" % vo.get("reason", ""))
	main.clock_min = 7.5 * 60.0
	_ok(_opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "klo 7.30 vuoro käy")
	main.clock_min = 11.5 * 60.0
	_ok(not _opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "klo 11.30 myöhässä")
	main.clock_min = 9.0 * 60.0
	main.day = 7  # sunnuntai
	_ok(not _opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "sunnuntaina ei vuoroa")
	main.day = 8
	main.tilat.add("humala", 0.5)
	_ok(not _opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "humalassa (%.2f) ei vuoroa" % main.tilat.value("humala"))
	main.tilat.add("humala", -1.0)
	_ok(_opt("tyonjohtaja", "paperitehdas_vuoro").get("enabled", false), "arkiaamuna klo 9 selvin päin vuoro käytössä")
	# Vuoro.
	_t().aseta("kuumuus", 20.0)
	var m0: float = main.money
	var c0: float = main.clock_min
	var r0: float = float(_t().tie.get("rehellinen", 0.0))
	main._talk_open("tyonjohtaja", pol)
	await _frames(3)
	main._talk_choose("paperitehdas_vuoro")
	await _frames(3)
	_ok(main._talk_box._line == Pt.VUORO_TXT, "vuoroviesti: '%s'" % main._talk_box._line)
	_ok(is_equal_approx(main.money, m0 + 60.0), "raha +60 (%.0f -> %.0f)" % [m0, main.money])
	_ok(absf(main.clock_min - c0 - 480.0) < 2.0, "kello +8 h (%s -> %s)" % [main._hhmm(c0), main._hhmm(main.clock_min)])
	_ok(is_equal_approx(float(_t().arvo("kuumuus")), 15.0), "kuumuus 20 -> %.0f" % _t().arvo("kuumuus"))
	_ok(is_equal_approx(float(_t().tie.get("rehellinen", 0.0)), r0 + 60.0), "ansio kirjattu rehelliseksi")
	_ok(_lippu("tehdas_vuoro") and pt.vuorot == 1, "lippu tehdas_vuoro, vuoroja %d" % pt.vuorot)
	_ok(main.quest_progress("tehdas_suositukset") == "vuoroja 1", "edistyminen '%s'" % main.quest_progress("tehdas_suositukset"))
	await _snap("vuoro_pimennys")
	await get_tree().create_timer(3.0).timeout
	await _snap("vuoro")
	main._talk_box.close()
	await _frames(3)
	main.clock_min = 8.0 * 60.0
	_ok(not _opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "toinen vuoro samana päivänä ei onnistu")
	main.day = 9
	_ok(_opt("tyonjohtaja", "paperitehdas_vuoro").enabled, "seuraavana arkipäivänä taas")
	main.day = 8

	# --- Tallennus ja lataus.
	var cfg := ConfigFile.new()
	pt.save_to(cfg)
	_ok(cfg.has_section("rikos_paperitehdas"), "tallennusosio rikos_paperitehdas")
	pt.vuorot = 0
	pt.vuoro_day = -1
	pt.load_from(cfg)
	_ok(pt.vuorot == 1 and pt.vuoro_day == 8, "lataus: vuoroja %d, päivä %d" % [pt.vuorot, pt.vuoro_day])
	var tyhja := ConfigFile.new()
	pt.load_from(tyhja)
	_ok(pt.vuorot == 0 and pt.vuoro_day == -1, "vanha tallennus: oletukset")
	pt.load_from(cfg)
	print("KT valmis, vikoja %d" % vikoja)
