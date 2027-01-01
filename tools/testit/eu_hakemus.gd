extends Node
## EU-tukihakemus Kaisuan tilalla (#111 idea 2): scripts/eu_mittaus.gd, eu_lomake_game.gd, kaisua.gd (talk, _eu_kirje),
## main.gd _eu_lomake. Ajo: aja.sh scene eu_hakemus  (kuvat <polku>_eu_hakemus_*.png).
## Tarkistaa: isännän valinta avaa mittauksen, lomaketta ei saa ennen mittausta, paalu vain pellon reunalla, paalut
## kulmiin ja sulkeminen ensimmäisellä (ala = pellon ala), kesken olevan lohkon ohje, viimeisimmän paalun poisto,
## suljetun lohkon uusinta, oikaistu mittaus antaa pienemmän alan, pelaajan oma E-painallus pellon reunalla (main.gd
## _farm_logic), käyttöliittymä, lomake (ruudut, arvot, kesken oleva rivi estää allekirjoituksen, vahvistus,
## allekirjoitus), jätetty hakemus lukitsee mittauksen, kirje vasta seuraavana päivänä, tulos lohkoittain (hyväksytty,
## kasvi väärin, hylätty, puuttuu), palkkio ansiona, tuloksen kaikki luokat ja lisä, tallennus ja kaikki oikein -polku.

const Tila := preload("res://scripts/kaisua_tila.gd")
const Eu := preload("res://scripts/eu_mittaus.gd")

var main
var vikoja := 0
var fc: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("EU OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_eu_hakemus_" + suffix + ".png")
	return "user://eu_hakemus_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _k() -> Node3D:
	return main.mokki.kaisua


func _l3(p2: Vector2) -> Vector3:
	return Vector3(p2.x, _k()._gy(p2.x, p2.y), p2.y)


## Kävelijä pisteeseen (tilan paikallinen kehys) ja kasvot kohti toista pistettä.
func _put(p2: Vector2, face := Vector2.INF) -> void:
	var k := _k()
	var W = main.walker_out
	W.global_position = k.to_global(_l3(p2) + Vector3(0, 0.25, 0))
	W.velocity = Vector3.ZERO
	if face != Vector2.INF:
		var d := face - p2
		W.rotation.y = atan2(-d.x, -d.y) + k.global_rotation.y


func _free(suffix: String, pos: Vector3, target: Vector3, hud := false) -> void:
	var k := _k()
	k.eu.hud_on = hud
	main._hud.visible = hud
	fc.look_at_from_position(k.to_global(pos), k.to_global(target), Vector3.UP if absf((target - pos).normalized().y) < 0.95 else Vector3.FORWARD)
	fc.current = true
	await _frames(5)
	await _snap(suffix)
	main.walker_out.activate_camera()
	k.eu.hud_on = true
	main._hud.visible = true


## Paalut pisteisiin ja lohko kiinni (eu_mittaus.gd logic suoraan, kävelijä siirretään).
func _mittaa(fi: int, pts: Array) -> void:
	var k := _k()
	var W = main.walker_out
	for p: Vector2 in pts:
		_put(p)
		k.eu.logic(W, _l3(p), true, false)
	_put(pts[0])
	k.eu.logic(W, _l3(pts[0]), true, false)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	var k := _k()
	var W = main.walker_out
	fc = Camera3D.new()
	fc.far = 3000.0
	fc.fov = 55.0
	main.add_child(fc)
	main.clock_min = 13.0 * 60.0
	k.rain_force = 0.0
	var tila_cfg := ConfigFile.new()
	main.kaisua_tila.save_to(tila_cfg)
	var raha_alku: float = main.money
	k.tila.talked = true
	k.avoinna = true
	k.tila.eu = {}
	_ok(k.eu != null and k.eu.state() == "", "mittaus on rakennettu, hakemus aloittamatta")
	if k.eu == null:
		return
	var eu = k.eu
	var ids := func() -> Array: return k.talk_options().map(func(o: Array) -> String: return String(o[0]))
	_ok("eu" in ids.call() and not "eu_lomake" in ids.call(), "isännällä on valinta lomakkeesta")
	_put(Vector2(k.site.yard.x, k.site.yard.z))
	await _frames(10)
	_ok(eu.logic(W, _l3(Vector2(-141, 14)), true, false) == "" and (k.tila.eu as Dictionary).is_empty(), "ennen isännän lupaa paaluja ei lyödä")
	var vastaus: String = k.talk_choose("eu")
	_ok(eu.state() == "mittaus" and vastaus.contains("Isopelto") and vastaus.contains("merkkipaaluja"), "isäntä selittää ja mittaus alkaa")
	var lom: Array = k.talk_options().filter(func(o: Array) -> bool: return String(o[0]) == "eu_lomake")
	_ok(lom.size() == 1 and not bool(lom[0][2]), "lomaketta ei täytetä ennen mittausta (%s)" % (String(lom[0][3]) if lom.size() == 1 else "?"))
	var fl: Array = eu.fields()
	_ok(fl.size() == 4, "neljä lohkoa")
	var nimi := {}
	for fi: int in fl:
		nimi[String(eu._pelto(fi).field_name())] = fi
		print("EU lohko %d %s: %.0f m2, %s, kulmia %d" % [fi, eu._pelto(fi).field_name(), eu.true_area(fi), eu.true_crop(fi), (eu._pelto(fi).poly as PackedVector2Array).size()])
	var koti: int = nimi["Kotipelto"]
	var tien: int = nimi["Tienvarsipelto"]
	var iso: int = nimi["Isopelto"]
	var ojan: int = nimi["Ojanvarsi"]
	_ok(eu.true_crop(koti) == "nurmi" and eu.true_crop(iso) == "ohra", "kasvit: Kotipelto nurmi, Isopelto ohra")

	# --- Paalut: vain reunalla, kulmiin, sulkeminen.
	var kp: PackedVector2Array = eu._pelto(koti).poly
	var keskus := Vector2.ZERO
	for p in kp:
		keskus += p
	keskus /= kp.size()
	_put(keskus)
	_ok(eu.logic(W, _l3(keskus), true, false) in ["", Eu.MUISTUTUS] and eu.stakes(koti).is_empty(), "keskellä peltoa ei lyödä paalua")
	_put(kp[0])
	var ohje: String = eu.logic(W, _l3(kp[0]), false, false)
	_ok(ohje.contains("ensimmäinen paalu") and ohje.contains("Kotipelto"), "reunalla ohje ('%s')" % ohje)
	eu.logic(W, _l3(kp[0]), true, false)
	_ok(eu.open_field() == koti and eu.stakes(koti).size() == 1, "ensimmäinen paalu avaa lohkon")
	_put(keskus)
	ohje = eu.logic(W, _l3(keskus), true, false)
	_ok(ohje.contains("kesken") and eu.stakes(koti).size() == 1, "kesken olevan lohkon ohje, ei paalua keskelle ('%s')" % ohje)
	var tp: PackedVector2Array = eu._pelto(tien).poly
	_put(tp[0])
	eu.logic(W, _l3(tp[0]), true, false)
	_ok(eu.stakes(tien).is_empty() and eu.stakes(koti).size() == 1, "toista lohkoa ei aloiteta kesken")
	for i in range(1, kp.size()):
		_put(kp[i])
		eu.logic(W, _l3(kp[i]), true, false)
	_ok(eu.stakes(koti).size() == kp.size(), "paalu joka kulmaan (%d)" % eu.stakes(koti).size())
	_put(kp[kp.size() - 1])
	eu.logic(W, _l3(kp[kp.size() - 1]), false, true)
	_ok(eu.stakes(koti).size() == kp.size() - 1, "soittokello poistaa viimeisimmän paalun")
	eu.logic(W, _l3(kp[kp.size() - 1]), true, false)
	_put(kp[0])
	ohje = eu.logic(W, _l3(kp[0]), false, false)
	_ok(ohje.contains("Sulje lohko"), "ensimmäisellä paalulla sulkemisohje ('%s')" % ohje)
	eu.logic(W, _l3(kp[0]), true, false)
	var mk: Dictionary = eu.measured()
	_ok(eu.closed(koti) and eu.open_field() == -1 and mk.has(koti) and absf(float(mk[koti].m2) / eu.true_area(koti) - 1.0) < 0.002,
		"lohko suljettu, ala %.0f m2 = pellon ala %.0f m2" % [float(mk[koti].m2) if mk.has(koti) else 0.0, eu.true_area(koti)])
	await _frames(6)
	# Kuvat: kävelijä paalun vieressä, lähikuva ja koko lohko ylhäältä.
	var a0: Vector2 = kp[0]
	var ulos: Vector2 = (a0 - keskus).normalized()
	_put(a0 + ulos * 1.6 + ulos.orthogonal() * 1.2, a0)
	await _frames(90)
	eu.logic(W, k.to_local(W.global_position), false, false)
	await _snap("mittaus")
	await _free("lahi_paalu", _l3(a0 + ulos * 3.4 + ulos.orthogonal() * 2.6) + Vector3(0, 1.5, 0), _l3(a0) + Vector3(0, 0.9, 0))
	await _free("lahi_nippu", _l3(a0 + ulos * 4.4 - ulos.orthogonal() * 0.6) + Vector3(0, 1.5, 0), _l3(a0 + ulos * 1.6 + ulos.orthogonal() * 1.2) + Vector3(0, 1.1, 0))
	await _free("ylta_kotipelto", _l3(keskus) + Vector3(0, 150.0, 0), _l3(keskus))
	await _free("viisto_kotipelto", _l3(a0 + ulos * 16.0) + Vector3(0, 9.0, 0), _l3(keskus))
	ohje = eu.logic(W, _l3(a0), false, false)
	_ok(ohje.contains("mitattu") and ohje.contains("0,7"), "suljetun lohkon ohje ('%s')" % ohje)

	# --- Oikaistu mittaus: neljä paalua antaa pienemmän alan; uusinta soittokellolla.
	var karkea: Array = [tp[0], tp[3], tp[6], tp[9]]
	_mittaa(tien, karkea)
	var mt: Dictionary = eu.measured()
	_ok(mt.has(tien) and float(mt[tien].m2) < eu.true_area(tien) * 0.97, "oikaistu mittaus on liian pieni (%.0f / %.0f m2)" % [float(mt[tien].m2) if mt.has(tien) else 0.0, eu.true_area(tien)])
	_put(tp[0])
	eu.logic(W, _l3(tp[0]), false, true)
	_ok(not eu.closed(tien) and eu.stakes(tien).is_empty(), "suljettu lohko avataan uusittavaksi")
	_mittaa(tien, Array(tp))
	_mittaa(iso, Array(eu._pelto(iso).poly))
	_ok(eu.measured().size() == 3, "kolme lohkoa mitattu, Ojanvarsi unohtui")
	await _free("ylta_isopelto", _l3(eu._pelto(iso).center) + Vector3(0, 330.0, 0), _l3(eu._pelto(iso).center))

	# --- Pelaajan oma painallus: main.gd _farm_logic antaa ohjeen ja E lyö paalun.
	var op: PackedVector2Array = eu._pelto(ojan).poly
	_put(op[0])
	await _frames(12)
	_ok(main._hint.text.contains("ensimmäinen paalu"), "pelin ohjerivi pellon reunalla ('%s')" % main._hint.text)
	Input.action_press("interact")
	await _frames(3)
	Input.action_release("interact")
	await _frames(3)
	_ok(eu.stakes(ojan).size() == 1 and eu.open_field() == ojan, "E lyö paalun pelissä")
	_ok(eu._hud.visible, "mittauksen käyttöliittymä näkyy")
	lom = k.talk_options().filter(func(o: Array) -> bool: return String(o[0]) == "eu_lomake")
	_ok(lom.size() == 1 and not bool(lom[0][2]) and String(lom[0][3]).contains("kesken"), "lomaketta ei täytetä, kun lohko on kesken")
	Input.action_press("bell")
	await _frames(3)
	Input.action_release("bell")
	await _frames(3)
	_ok(eu.stakes(ojan).is_empty() and eu.open_field() == -1, "soittokello poistaa paalun pelissä")

	# --- Lomake.
	lom = k.talk_options().filter(func(o: Array) -> bool: return String(o[0]) == "eu_lomake")
	_ok(lom.size() == 1 and bool(lom[0][2]), "lomake on valittavissa")
	if OS.has_environment("EU_KELLO"):  # pirtin valo muuhun aikaan (tunteina, esim. 21.5)
		main.clock_min = OS.get_environment("EU_KELLO").to_float() * 60.0
		await _frames(30)
	k.talk_choose("eu_lomake")
	_ok(main._eu_odottaa, "lomake odottaa keskustelun sulkemista")
	_put(Vector2(k.site.yard.x, k.site.yard.z) + Vector2(6, 6))
	tw = 0
	while main._eu_game == null and tw < 120:
		await get_tree().process_frame
		tw += 1
	var g = main._eu_game
	_ok(g != null and not W.controls_enabled, "lomake aukesi (ruutuja %d)" % tw)
	if g == null:
		return
	_ok((g.rivit as Array).size() == 3 and (g.puuttuu as Array).size() == 1, "lomakkeella vain mitatut lohkot (3), Ojanvarsi puuttuu %s" % [g.puuttuu])
	_ok(not main._hud.visible and not main._compass.visible, "ulkomaailman käyttöliittymä piilossa")
	var ajo: RefCounted = load("res://tools/testit/eu_ajo.gd").new(g)
	ajo.askelia = 3
	ajo.kuva = func(n: String) -> void: await _snap("lomake_" + n)
	await _frames(30)
	await ajo.vaihe("alku", 0.9)
	await _snap("lomake_alku")
	g.press()
	await ajo.vaihe("taytto", 1.0)
	# Keskeytys: täytetty rivi säilyy lomakkeella, kun se avataan uudelleen.
	await ajo.rivi(0, "nurmi", 0.17)
	g._quit()
	await _frames(4)
	_ok(main._eu_game == null and eu.state() == "mittaus" and W.controls_enabled and main._msg.text.contains("jäi pöydälle"), "keskeytys jättää lomakkeen pöydälle ('%s')" % main._msg.text)
	k.talk_choose("eu_lomake")
	tw = 0
	while main._eu_game == null and tw < 120:
		await get_tree().process_frame
		tw += 1
	g = main._eu_game
	_ok(g != null and is_equal_approx(g.ha(0), 0.17) and g._paperi_arvo(Vector2i(0, 0)) == 1 and g._paperi_arvo(Vector2i(0, 6)) == 7 and not g.rivi_valmis(1),
		"keskeytetyn lomakkeen rivi 1 on yhä paperilla")
	if g == null:
		return
	ajo = load("res://tools/testit/eu_ajo.gd").new(g)
	ajo.askelia = 3
	await ajo.vaihe("alku", 0.9)
	g.press()
	await ajo.vaihe("taytto", 1.0)
	# Rivi 1 näppäimillä: kasvi nurmi ja 0,71 ha.
	g.set_row(0, "ohra", 0.0)
	await ajo.kirjoitettu()
	var rk: int = (g.rivit as Array).map(func(r: Dictionary) -> int: return int(r.fi)).find(koti)
	await ajo.rivi(0, "nurmi", 0.71)
	_ok(rk == 0 and is_equal_approx(g.ha(0), 0.71) and String(g.ilmoitus()[koti].kasvi) == "nurmi", "rivi 1 numeronäppäimillä: nurmi 0,71 ha")
	await ajo.numero_q(Vector2i(0, 6), 9)
	await ajo.kirjoitettu()
	_ok(is_equal_approx(g.ha(0), 0.79), "numero vaihtuu kumittamalla (0,79)")
	await ajo.numero_q(Vector2i(0, 6), 1)
	await ajo.kirjoitettu()
	await _snap("lomake_taytto")
	g._anna()
	await ajo.hetki(10)
	_ok(g.phase() == "taytto" and String(g.story()).to_lower().contains("kesken"), "kesken oleva rivi estää antamisen ('%s')" % g.story())
	var rt: int = (g.rivit as Array).map(func(r: Dictionary) -> int: return int(r.fi)).find(tien)
	var ri: int = (g.rivit as Array).map(func(r: Dictionary) -> int: return int(r.fi)).find(iso)
	await ajo.rivi(rt, "kaura", snappedf(eu.true_area(tien) / 10000.0, 0.01))   # kasvi väärin
	await ajo.rivi(ri, "ohra", 2.41)                                            # ala 13 % yli
	await ajo.hetki(20)
	await _snap("lomake_valmis")
	g._anna()
	_ok(await ajo.vaihe("varmistus", 0.7, 2400), "isäntä lukee ja kysyy vahvistuksen")
	await _snap("lomake_vahvistus")
	g.peru()
	_ok(await ajo.vaihe("taytto", 0.5, 600) and eu.state() == "mittaus", "lomakkeen saa takaisin")
	g._anna()
	_ok(await ajo.vaihe("varmistus", 0.7, 2400), "toinen anto kysyy uudelleen")
	g.press()
	_ok(await ajo.vaihe("kuori", 1.2, 1200), "isäntä allekirjoittaa ja panee lomakkeen kuoreen")
	await _snap("lomake_allekirjoitettu")
	await ajo.vaihe("loppu", 0.9)
	var kello0: float = main.clock_min  # kello käy myös lomaketta täytettäessä: mitataan vain lopun +30 min
	g.press()
	for v: String in ajo.viat:
		_vika("ajo: " + v)
	tw = 0
	while main._eu_game != null and tw < 400:
		await get_tree().process_frame
		tw += 1
	await _frames(3)
	_ok(main._eu_game == null and eu.state() == "jatetty" and W.controls_enabled and W.visible, "hakemus jätetty (tila %s)" % eu.state())
	_ok(get_viewport().get_camera_3d() != null and get_viewport().get_camera_3d().global_position.distance_to(W.global_position) < 12.0, "kamera palasi kävelijälle")
	_ok(main.clock_min >= kello0 + 30.0 and main.clock_min < kello0 + 36.0, "kello +30 min (%.1f)" % (main.clock_min - kello0))
	print("EU viesti: ", main._msg.text)
	_ok(main._msg.text.contains("3 lohkoa") and main._msg.text.contains("1 jäi pois"), "viesti kertoo lohkot")
	_put(op[0])
	_ok(eu.logic(W, _l3(op[0]), true, false) == "" and eu.stakes(ojan).is_empty(), "jätetyn hakemuksen jälkeen ei enää mitata")
	_ok(not "eu_lomake" in ids.call() and not "eu" in ids.call(), "valinnat poistuvat")
	_ok(k.talk_info().contains("päätös tulee postissa"), "isännän tietorivi")

	# --- Kirje vasta seuraavana päivänä.
	var raha0: float = main.money
	var tervehdys: String = k.talk_hello()
	_ok(not tervehdys.contains("Maaseutusihteeri") and eu.state() == "jatetty", "samana päivänä ei kirjettä")
	main.day += 1
	k.advance_day(main.day)
	k.rain_force = 0.0
	var t: Dictionary = eu.tulos()
	var tulokset := {}
	for row: Dictionary in t.rivit:
		tulokset[String(row.nimi)] = String(row.tulos)
	print("EU tulos: ", tulokset, " palkka ", t.palkka)
	_ok(tulokset == {"Kotipelto": "ok", "Tienvarsipelto": "kasvi", "Isopelto": "hylatty", "Ojanvarsi": "puuttuu"} and is_equal_approx(float(t.palkka), 20.0),
		"tulos: hyväksytty, kasvi väärin, hylätty, puuttuu; palkka 20 mk")
	_put(Vector2(k.site.isanta[0].x, k.site.isanta[0].z) + Vector2(2.0, 0.0), Vector2(k.site.isanta[0].x, k.site.isanta[0].z))
	await _frames(6)
	main._talk_open("isanta_kaisua", k.isanta)
	await _frames(12)
	_ok(eu.state() == "valmis" and is_equal_approx(main.money, raha0 + 20.0), "kirje luettu ja palkkio 20 mk (%.2f -> %.2f)" % [raha0, main.money])
	await _snap("kirje")
	main._talk_box.close()
	main._talk_end()
	await _frames(4)
	_ok(not k.talk_hello().contains("Maaseutusihteeri"), "kirje kerrotaan kerran")

	# --- Tuloksen luokat ja lisä.
	var oik := {}
	for fi: int in fl:
		oik[fi] = {"kasvi": eu.true_crop(fi), "ha": snappedf(eu.true_area(fi) / 10000.0, 0.01)}
	k.tila.eu.ilmoitus = oik.duplicate(true)
	t = eu.tulos()
	_ok(bool(t.kaikki) and is_equal_approx(float(t.palkka), 80.0), "kaikki oikein: 4 x 15 + 20 = 80 mk")
	var luokat := {}
	for ero: float in [-0.15, -0.06, -0.02, 0.02, 0.06, 0.15]:
		var il: Dictionary = oik.duplicate(true)
		il[iso].ha = eu.true_area(iso) / 10000.0 * (1.0 + ero)
		k.tila.eu.ilmoitus = il
		for row: Dictionary in eu.tulos().rivit:
			if int(row.fi) == iso:
				luokat[ero] = String(row.tulos)
	print("EU luokat: ", luokat)
	_ok(luokat == {-0.15: "ali_iso", -0.06: "ali", -0.02: "ok", 0.02: "ok", 0.06: "yli", 0.15: "hylatty"}, "poikkeaman luokat")

	# --- Tallennus: paalut ja ilmoitus säilyvät.
	var cfg := ConfigFile.new()
	k.tila.save_to(cfg)
	var cfg2 := ConfigFile.new()
	cfg2.parse(cfg.encode_to_text())
	var t2 := Tila.new()
	t2.section = k.tila.section
	t2.load_from(cfg2)
	var p_alku: Array = (k.tila.eu.paalut as Dictionary).get(koti, [])
	var p_lad: Array = (t2.eu.get("paalut", {}) as Dictionary).get(koti, [])
	_ok(String(t2.eu.get("tila", "")) == "valmis" and p_lad.size() == p_alku.size() and p_lad.size() > 3 and (p_lad[2] as Vector2).is_equal_approx(p_alku[2])
		and (t2.eu.suljettu as Dictionary).has(koti), "tallennus säilyttää tilan, paalut ja suljetut lohkot (%d paalua)" % p_lad.size())

	# --- Kaikki oikein -polku: kirje, 80 mk ja luottamus.
	k.tila.eu.ilmoitus = oik.duplicate(true)
	k.tila.eu.tila = "jatetty"
	k.tila.eu.paiva = main.day - 1
	raha0 = main.money
	var kirje: String = k.talk_hello()
	print("EU kirje: ", kirje)
	_ok(kirje.contains("Joka lohko") and is_equal_approx(main.money, raha0 + 80.0) and eu.state() == "valmis", "kaikki oikein: isäntä kehuu ja maksaa 80 mk")

	# Palautus.
	main.kaisua_tila.load_from(tila_cfg)
	for fi: int in fl:
		eu._rebuild(fi)
	main.money = raha_alku
	k.rain_force = -1.0
	fc.queue_free()
	await _frames(6)
	print("EU VALMIS vikoja=%d" % vikoja)
