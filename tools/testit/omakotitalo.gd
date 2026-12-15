extends Node
## Kajaanin omakotitalo (#130): Hakakatu 14 (rikos/omakotitalo.gd), myynti luvun 7 jälkeen, välittäjä, pankin ehdot,
## kauppa lainalla, avainten välianimaatio, ensimmäinen ilta, sisätila (kamppa_interior.gd "talo"), aamu talosta, kulut,
## pankin takaisinotto, huumerahalla ostettu talo ja takavarikko, sammuminen Kajaanissa ja tallennus.
## Ajo: aja.sh scene omakotitalo  (kuvat <polku>_omakotitalo_*.png, lyhenne OT).

const Talo := preload("res://scripts/rikos/omakotitalo.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OT OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_omakotitalo_" + suffix + ".png")
	return "user://omakotitalo_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_path(suffix))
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


func _ot():
	return main.rikos_osa("omakotitalo")


func _opt(who: String, id: String) -> Dictionary:
	for o in main._talk_options(who):
		if o.id == id:
			return o
	return {}


func _kunnes(f: Callable, s := 300.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < s * 1000.0:
		await get_tree().process_frame
	return f.call()


## Maanpinta (Kajaanin kehys) solmun alla: ero solmun y:hyn (cm).
func _maasta(n: Node3D) -> float:
	var k: Node3D = main.kajaani
	return (n.position.y - k.h(n.position.x, n.position.z)) * 100.0


func run() -> void:
	main._kajaani_testi = true
	var ot = _ot()
	_ok(ot != null, "osa omakotitalo ladattu")
	if ot == null:
		print("OT valmis, vikoja %d" % vikoja)
		return
	var Asento: GDScript = load("res://tools/testit/asento.gd")
	var cs = main.cutscene
	var t = _t()

	# Alkutila tallennuksesta riippumatta (aja.sh:n HOME on ajokansiossa yhteinen: aiempi ajo, esim. tarina_muutto tai
	# tämä testi, jättää tallennukseen luvun 7 liput, ostetun talon tai muuton).
	ot.load_from(ConfigFile.new())
	var mk = main.rikos_osa("muutto_kajaani")
	if mk != null:
		mk.load_from(ConfigFile.new())
	for l in ["tehdas_vuoro", "tehdas_palkattu", "koju_paikka", "kajaani_ilmoitus", "helena_ilmoitus", "kuriiri_kamppa", "talo_ostettu"]:
		t.aseta_lippu(l, false)

	# --- Ennen lukua 7: ei kylttiä eikä ovea ---
	main.money = 3000.0
	main.clock_min = 13.0 * 60.0
	main._test_mopo("vaala")
	await _frames(30)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(40)
	var k: Node3D = main.kajaani
	_ok(not ot.myynnissa() and not k.spots.has("talo_ovi"), "ennen lukua 7 talo ei ole myynnissä")

	# --- Luku 7 tehty: talo myyntiin ---
	t.aseta_lippu("tehdas_vuoro")
	t.aseta_lippu("kajaani_ilmoitus")
	await _frames(6)
	_ok(ot.myynnissa() and k.spots.has("talo_ovi"), "luvun 7 jälkeen talo myynnissä ja ovi kohtana")
	var kk: Dictionary = ot._k
	_ok(kk.has("ovi") and kk.has("valittaja") and kk.has("myytava") and kk.has("posti"), "ovi, välittäjä, kyltti ja postilaatikko")
	if not kk.has("valittaja"):
		print("OT valmis, vikoja %d" % vikoja)
		return
	var va: Node3D = kk.valittaja
	var myy: Node3D = kk.myytava
	_ok(va.visible and myy.visible, "näytön aikaan välittäjä pihalla ja MYYTÄVÄNÄ-kyltti")
	_ok(absf(_maasta(va)) < 6.0 and absf(_maasta(myy)) < 6.0 and absf(_maasta(kk.posti)) < 6.0,
		"välittäjä, kyltti ja postilaatikko maassa (%.1f, %.1f, %.1f cm)" % [_maasta(va), _maasta(myy), _maasta(kk.posti)])
	var ovi: Node3D = kk.ovi
	var bd: Dictionary = k._bld(Talo.TALO)
	_ok(not bd.is_empty() and Geometry2D.is_point_in_polygon(Vector2(ovi.position.x, ovi.position.z) - Vector2(
		(kk.out as Vector3).x, (kk.out as Vector3).z) * 0.3, k._pts(bd.pts)), "ovi talon seinässä (Hakakatu 14)")
	var lv: int = Asento.solids(va, k, 2.0)
	_ok(lv == 0, "välittäjä ei minkään sisällä (%d läpimenoa)" % lv)
	var og: Vector3 = k.to_global(kk.ovi_p)
	var out: Vector3 = (k.global_basis * (kk.out as Vector3)).normalized()
	var sivu := out.cross(Vector3.UP)
	await _snap_at("01_talo", og + out * 16.0 - sivu * 5.0 + Vector3(0, 3.2, 0), og + Vector3(0, 2.4, 0) - out * 2.0, 55.0)
	await _snap_at("02_piha", og + out * 7.0 + sivu * 3.0 + Vector3(0, 1.7, 0), k.to_global(va.position) + Vector3(0, 1.2, 0)
		+ out * 1.0, 50.0)
	main.clock_min = 20.0 * 60.0
	await _frames(4)
	_ok(not va.visible and myy.visible, "illalla välittäjä poissa, kyltti jää")
	main.clock_min = 13.0 * 60.0
	await _frames(4)

	# --- Pankin ehdot ---
	# Pelaaja välittäjän eteen: puhe sulkeutuu, jos puhuja on yli 7 m päässä (main.gd _talk_tick).
	k.walker.global_position = va.global_position + out * 1.3 + Vector3(0, 0.3, 0)
	await _frames(3)
	main._talk_open("talon_valittaja", va)
	await _frames(3)
	_ok(main._talk_box.is_open() and main._talk_who == "talon_valittaja", "välittäjän puhe auki")
	_ok(not _opt("talon_valittaja", "talo_laina").get("enabled", true) and str(_opt("talon_valittaja", "talo_laina").get("reason", "")).contains("työ"),
		"ilman vakituista työtä ei lainaa ('%s')" % _opt("talon_valittaja", "talo_laina").get("reason", ""))
	t.aseta_lippu("tehdas_palkattu")
	t.aseta("kuumuus", 40.0)
	_ok(not _opt("talon_valittaja", "talo_laina").get("enabled", true), "kuumuus 40: ei lainaa ('%s')" % _opt("talon_valittaja", "talo_laina").get("reason", ""))
	t.aseta("kuumuus", 0.0)
	var ve = main.rikos_osa("velka")
	if ve != null:
		ve.velka = 100
		_ok(not _opt("talon_valittaja", "talo_laina").get("enabled", true), "velkaa: ei lainaa ('%s')" % _opt("talon_valittaja", "talo_laina").get("reason", ""))
		ve.velka = 0
	_ok(_opt("talon_valittaja", "talo_laina").get("enabled", false), "työ, ei velkaa, viileä: laina käy")
	_ok(not _opt("talon_valittaja", "talo_kateinen").get("enabled", true), "käteiseen ei riitä (3000 mk)")
	main._talk_choose("talo_tiedot")
	await _frames(3)
	_ok(str(main._talk_box._line).contains("yhdeksäntuhatta"), "hinta kerrotaan")
	# Siirretyn kävelijän pelikamera katsoi kadulle päin (kävelijä ei käänny siirrossa): kuva kävelijän takaa välittäjää kohti.
	await _snap_at("03_puhe", va.global_position + out * 4.0 + sivu * 1.2 + Vector3(0, 1.6, 0), va.global_position + Vector3(0, 1.2, 0) - sivu * 2.0, 50.0)  # välittäjä puhelaatikon vasemmalle puolelle

	# --- Kauppa lainalla ja avaimet ---
	t.aseta("helena", 70.0)
	cs.test_pysayta = {"talo_avaimet": true, "talo_avaimet_lahi": true, "talo_otsikko": true}
	main._talk_choose("talo_laina")
	await _frames(2)
	_ok(ot.omistaja and is_equal_approx(ot.laina, float(Talo.HINTA - Talo.KASIRAHA)) and is_equal_approx(main.money, 3000.0 - Talo.KASIRAHA),
		"kaupat: käsiraha pois, laina %s" % ot.laina)
	_ok(await _kunnes(func() -> bool: return cs.test_odottaa == "talo_avaimet", 120.0), "avainten välianimaatio")
	await _frames(4)
	await _snap("04_avaimet")
	cs.test_pysayta.erase("talo_avaimet")
	_ok(await _kunnes(func() -> bool: return cs.test_odottaa == "talo_avaimet_lahi", 60.0), "avaimet lähikuvassa")
	await _frames(4)
	var tc: Dictionary = cs.get("talo_cast") if cs.get("talo_cast") != null else {}
	if tc.has("avain") and is_instance_valid(tc.avain):
		var cam: Camera3D = get_viewport().get_camera_3d()
		var ap: Vector3 = (tc.avain as Node3D).global_position
		var a0 := cam.unproject_position(ap)
		var a1 := cam.unproject_position(ap + cam.global_basis.x * 0.08)
		_ok(not cam.is_position_behind(ap) and a0.distance_to(a1) * 1.6 >= 20.0 and Rect2(Vector2.ZERO,
			get_viewport().get_visible_rect().size).has_point(a0), "avaimet näkyvät (%.0f px)" % (a0.distance_to(a1) * 1.6))
	await _snap("05_avaimet_lahi")
	cs.test_pysayta.erase("talo_avaimet_lahi")
	_ok(await _kunnes(func() -> bool: return cs.test_odottaa == "talo_otsikko", 60.0), "otsikkokuva")
	var otk: Dictionary = (tc.get("kuvat", {}) as Dictionary).get("talo_otsikko", {})
	_ok(otk.get("ok", false), "otsikkokuvan rajaus löytyi (d %.1f)" % float(otk.get("d", 0.0)))
	await _frames(4)
	await _snap("05b_otsikko")
	cs.test_pysayta.erase("talo_otsikko")
	_ok(await _kunnes(func() -> bool: return not cs.busy and main.state == "in_talo", 120.0), "ensimmäinen ilta talossa (tila %s)" % main.state)
	await _frames(20)
	var ti: Node3D = main.talo_int
	_ok(main.clock_min >= 20.0 * 60.0 and "oma_talo" in main.endings.counts, "kello vähintään 20 ja legendaarinen hetki oma_talo")
	_ok(ti != null and ti.variant == "talo" and ti.active, "talon sisätila (variantti talo)")
	if ti == null:
		print("OT valmis, vikoja %d" % vikoja)
		return
	for id: String in ["ovi", "sanky", "puhelin", "nojatuoli", "jaakaappi", "sauna", "tv"]:
		_ok(ti.spots.has(id), "kohta %s" % id)
	var hel: Node3D = ti.guest_at("nojatuoli")
	_ok(hel != null, "Helena nojatuolissa ensimmäisenä iltana")
	await _frames(30)
	if hel != null:
		var lh: int = Asento.solids(hel, ti, 1.5)
		_ok(lh == 0, "Helena ei nojatuolin läpi (%d läpimenoa)" % lh)
	await _snap("06_ilta")
	var r: Rect2 = ti.walker.bounds[0]
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	await _snap_at("07_sisa", ti.to_global(c + Vector3(0, 8.2, 5.4)), ti.to_global(c + Vector3(0, 0.25, -0.35)), 55.0)
	if hel != null:
		await _snap_at("08_helena", ti.to_global((ti.osat.nojatuoli as Node3D).position + Vector3(1.6, 1.5, 0.6)),
			hel.global_position + Vector3(0, 0.8, 0), 45.0)

	# --- Toiminnot ---
	var c0: float = main.clock_min
	main._on_talo_acted("sauna")
	await _frames(3)
	_ok(main.clock_min - c0 >= 40.0, "sauna vie ajan (%.0f min)" % (main.clock_min - c0))
	main._on_talo_acted("tv")
	await _frames(3)
	_ok(main.state == "in_talo", "telkkari: tila pysyy")

	# --- Aamu talosta: kulut ja erä ---
	var d0: int = main.day
	main.money = 100.0
	main._on_talo_acted("sanky")
	_ok(await _kunnes(func() -> bool: return main.day == d0 + 1 and main.state == "in_talo" and not cs.busy, 60.0),
		"aamu talosta (päivä %d, tila %s)" % [main.day, main.state])
	await _frames(20)
	_ok(is_equal_approx(main.money, 100.0 - Talo.LAMMITYS - Talo.ERA) and is_equal_approx(ot.laina, float(Talo.HINTA - Talo.KASIRAHA) - Talo.ERA),
		"aamulla lämmitys ja lainaerä (rahat %.2f, laina %.0f)" % [main.money, ot.laina])
	_ok(Vector2(ti.walker.position.x - ti.spots.sanky[0].x, ti.walker.position.z - ti.spots.sanky[0].z).length() < 0.1,
		"herätys sängyn vierestä")
	await _snap("09_aamu")

	# --- Ulos ovesta ---
	main._on_talo_exited()
	await _frames(10)
	_ok(main.state == "in_kajaani" and k.walker.position.distance_to(kk.ovi_p) < 1.0 and not ti.active,
		"ulos Hakakadulle oven eteen (%.1f m)" % k.walker.position.distance_to(kk.ovi_p))
	_ok(str(k.spots.talo_ovi[1]).contains("koti") and not myy.visible and not va.visible, "ovella koti, kyltti ja välittäjä poissa")
	k.walker.position = kk.ovi_p
	await _frames(3)
	main._on_kajaani_acted("talo_ovi")
	await _frames(6)
	_ok(main.state == "in_talo", "ovesta sisään")
	main._on_talo_exited()
	await _frames(6)

	# --- Riskit ja tallennus ---
	var rk: Dictionary = ot.riskit()
	_ok(not rk.is_empty() and str(rk.rivit).contains("Talolainaa"), "Riskit: talolaina")
	var cfg := ConfigFile.new()
	ot.save_to(cfg)
	var laina0: float = ot.laina
	ot.omistaja = false
	ot.laina = 0.0
	ot.load_from(cfg)
	_ok(ot.omistaja and is_equal_approx(ot.laina, laina0), "tallennus ja lataus")
	var vanha := ConfigFile.new()
	ot.load_from(vanha)
	_ok(not ot.omistaja and ot.laina == 0.0, "vanha tallennus: ei taloa")
	ot.load_from(cfg)

	# --- Sammuminen Kajaanissa: herätys talosta ---
	var d1: int = main.day
	main._pass_out_kajaani(true)
	_ok(await _kunnes(func() -> bool: return main.day == d1 + 1 and main.state == "in_talo" and not cs.busy, 60.0),
		"sammuminen kadulla: herätys talosta (tila %s)" % main.state)
	await _frames(10)
	main._on_talo_exited()
	await _frames(6)

	# Ulos talosta Hakakadulle (sammumisen jälkeen herättiin sisältä): välittäjä ja kauppa ovat pihalla.
	main._on_talo_exited()
	await _frames(10)

	# --- Lainaerät jäävät maksamatta: pankki ottaa talon ---
	main.money = 0.0
	for i in Talo.RASTIT_MAX:
		var rivi: String = ot.aamu(false)
		if i == Talo.RASTIT_MAX - 1:
			_ok(rivi.contains("Pankki otti talon") and not ot.omistaja, "%d rästiä: pankki otti talon ('%s')" % [Talo.RASTIT_MAX, rivi])
		elif i == 0:
			_ok(rivi.contains("jäi maksamatta (1 /") and rivi.contains("sähkö ja lämmitys jäi maksamatta"), "rästi 1 ('%s')" % rivi)
	await _frames(6)
	_ok(ot.myynnissa() and str(k.spots.talo_ovi[1]).contains("myytävänä"), "talo taas myynnissä")

	# --- Huumerahalla käteisellä: takavarikko pidätyksessä ---
	main.money = 9500.0
	t.aseta("kuumuus", 60.0)
	main.clock_min = 13.0 * 60.0  # näytön aika: välittäjä pihalla
	k.walker.global_position = va.global_position + out * 1.3 + Vector3(0, 0.3, 0)
	await _frames(4)
	_ok(main.state == "in_kajaani" and va.visible, "Hakakadulla välittäjän luona (tila %s)" % main.state)
	main._talk_open("talon_valittaja", va)
	await _frames(3)
	_ok(_opt("talon_valittaja", "talo_kateinen").get("enabled", false), "käteinen riittää")
	cs.test_pysayta = {}
	main._talk_choose("talo_kateinen")
	await _frames(3)
	_ok(ot.omistaja and ot.likainen and t.arvo("kuumuus") >= 60.0 + Talo.LIKAINEN_LISA - 0.01 and str(main._talk_box._line).contains("muovipussissa"),
		"huumerahalla: talo likainen, kuumuus +%d" % int(Talo.LIKAINEN_LISA))
	_ok(await _kunnes(func() -> bool: return not cs.busy and main.state == "in_talo", 300.0), "toinen kauppa: illaksi taloon (tila %s)" % main.state)  # ohjelmistopiirto: välianimaatio yli 2 min
	await _frames(10)
	_ok(not ot.riskit().is_empty() and str(ot.riskit().rivit).contains("huumerahalla"), "Riskit: huumerahalla maksettu")
	main._on_talo_exited()
	await _frames(6)
	ot.on_event("pidatys", {})
	_ok(not ot.omistaja and ot.aamu(false).contains("takavarikoi"), "pidätys: talo takavarikkoon, aamun lapussa")
	t.aseta("kuumuus", 0.0)
	print("OT valmis, vikoja %d" % vikoja)
