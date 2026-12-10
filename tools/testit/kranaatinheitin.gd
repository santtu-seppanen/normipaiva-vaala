extends Node
## Kranaatinheittimen kertausharjoitus (scripts/kranaatinheitin_game.gd, main.gd _start_kranaatinheitin): kaikki vaiheet
## kuvina ja mittauksina. Ajo: tools/testit/aja.sh scene kranaatinheitin
## 0 luvut sanoiksi ja suunnan merkintä (12-20 = "kaksitoista-kaksi-nolla", "1220" ilman väliviivaa ei kelpaa, koro 450 =
## "neljäsataaviisikymmentä"), 1 aikaikkuna (viikonloppu, ilta, humala, kerran päivässä), 2 johtaja: varustus, rooli,
## pystytys, väärä järjestys, väärä suunnan toisto ja KORJAA, lataajan väärä panos ja KORJAA, lataus (KERTA / KAKSI / KOLME
## KERTAA LATAA, toisto "Lataan kaksi kertaa nollannella"), haarukointi, tehoammunta, sarjan cutscene (1, 2 ja 3 laukausta),
## tulos ja palkinto, 3 suuntaaja: toisto, ruuvit näppäimillä (hienosäätö hitaampi), kollimaattori (symmetrinen kuva = 100 %,
## epäsymmetria = osuma sivuun), liian aikainen VALMIS (hajonta), tulos, 4 osumalaskenta hyvällä ja huonolla suuntauksella,
## 5 rikkeet (lataus ennen suuntausta, lataus ennen panosta = kysymys, ei kuulosuojaimia, turvakulma), Esc kesken, kyltti kuvissa,
## 6 osuman johdonmukaisuus (K10, panos), lataaja polvillaan, läpimenot (Asento.solids) ja kuvat, ruutuaika.
## Kuvat: <shot>_krh_*.png ja user://kranaatinheitin/*_koottu.png.

const G := preload("res://scripts/kranaatinheitin_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main: Node3D
var vikoja := 0
var out := "user://kranaatinheitin"


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK " + t)
	else:
		_vika(t)


func _shot_path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_krh_" + suffix + ".png")
	return out.path_join(suffix + ".png")


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	var ts := Engine.time_scale
	Engine.time_scale = 1.0
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot_path(suffix))
	print("kuva ", suffix)
	Engine.time_scale = ts


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) * Engine.time_scale < sec * 1000.0:
		await get_tree().process_frame


## Odottaa, kunnes cond on tosi (pelin aikaa enintään sec); palauttaa onnistuiko.
func _until(cond: Callable, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if (Time.get_ticks_msec() - t0) * Engine.time_scale > sec * 1000.0:
			return false
		await get_tree().process_frame
	return true


## Ruotu ja loppuruotu (tulitehtävien välissä ja lopussa) ohitetaan E:llä, jotta tämä testi mittaa itse ammuntaa;
## ruodun oma testi on tools/testit/ruotu.gd (aja.sh scene ruotu).
func _ohita_ruotu(g: CanvasLayer) -> void:
	for i in 4:
		if not g.phase in ["ruotu", "loppuruotu"]:
			return
		g.advance()
		await _frames(3)


func _game() -> CanvasLayer:
	return main._krh_game


func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	if "--krh=hiiri" in OS.get_cmdline_user_args():  # pikaosa: vain hiirellä suuntaaminen
		main.tilat.values["humala"] = 0.0
		main.state = "ulkona"
		main.day = 2
		main.clock_min = 9.0 * 60.0
		await _suuntaaja_hiiri()
		print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))
		return
	if "--krh=rajahdys" in OS.get_cmdline_user_args():
		main.tilat.values["humala"] = 0.0
		main.state = "ulkona"
		await _rajahdys()
		print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))
		return
	if "--krh=asennot" in OS.get_cmdline_user_args():
		await _asennot()  # pikaosa: vain asennot ja kuvat
		print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))
		return
	main.tilat.values["humala"] = 0.0
	main.state = "ulkona"
	main._krh_day = -1  # tallennus (esim. varuskunta-testistä) voi muistaa harjoituksen samalta päivältä
	_sanat()
	# 1 Aikaikkuna.
	main.day = 6  # lauantai
	main.clock_min = 9.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "lauantaina ei harjoitusta")
	main.day = 1
	main.clock_min = 17.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "maanantaina klo 17 ei harjoitusta")
	main.clock_min = 9.0 * 60.0
	main.tilat.values["humala"] = 0.6
	_ok(not main._start_kranaatinheitin(), "humalassa ei päästä sisään")
	main.tilat.values["humala"] = 0.0
	await _johtaja()
	main.clock_min = 9.0 * 60.0
	_ok(not main._start_kranaatinheitin(), "kerran päivässä")
	main.day = 2
	main.clock_min = 9.0 * 60.0
	await _suuntaaja()
	main.day = 4  # torstai (ke on osumalaskennan päivä)
	main.clock_min = 9.0 * 60.0
	await _suuntaaja_hiiri()
	await _osumalaskenta()
	await _rikkeet()
	await _esc()
	_johdonmukaisuus()
	await _asennot()
	print("KRH yhteensä vikoja: ", vikoja, "  kuvat: ", ProjectSettings.globalize_path(out))


# --- 0 Luvut ja merkinnät --------------------------------------------------------------------------------------

func _sanat() -> void:
	for pair in [[0, "nolla"], [12, "kaksitoista"], [20, "kaksikymmentä"], [31, "kolmekymmentäyksi"], [450, "neljäsataaviisikymmentä"],
			[1050, "tuhatviisikymmentä"], [1010, "tuhatkymmenen"], [885, "kahdeksansataakahdeksankymmentäviisi"], [2000, "kaksituhatta"]]:
		_ok(G.num_words(pair[0]) == pair[1], "luku %d sanoina: %s" % [pair[0], G.num_words(pair[0])])
	_ok(G.suunta_text(1220.0) == "12-20" and G.suunta_text(3150.0) == "31-50" and G.suunta_text(2905.0) == "29-05",
		"suunta väliviivalla: %s, %s, %s" % [G.suunta_text(1220.0), G.suunta_text(3150.0), G.suunta_text(2905.0)])
	_ok(G.suunta_words(1220.0) == "kaksitoista-kaksi-nolla", "12-20 sanoina: %s" % G.suunta_words(1220.0))
	_ok(G.suunta_words(3150.0) == "kolmekymmentäyksi-viisi-nolla", "31-50 sanoina: %s" % G.suunta_words(3150.0))
	_ok(G.parse_suunta("12-20") == 1220 and G.parse_suunta("31-50") == 3150, "luku väliviivalla kelpaa (12-20 -> %d)" % G.parse_suunta("12-20"))
	for bad in ["1220", "12-2", "122-0", "12 20", "12-200", "", "-20"]:
		_ok(G.parse_suunta(bad) == -1, "ilman väliviivaa tai väärä muoto ei kelpaa: \"%s\" -> %d" % [bad, G.parse_suunta(bad)])
	_ok(G.koro_line(450.0) == "neljäsataaviisikymmentä", "koro sanoina: %s" % G.koro_line(450.0))
	_ok(G.lataus_words(2, 0) == "Lataan kaksi kertaa nollannella", "lataajan toisto: %s" % G.lataus_words(2, 0))
	_ok(G.lataus_words(1, 1) == "Lataan kerran ykkösellä", "lataajan toisto: %s" % G.lataus_words(1, 2))
	_ok(G.suunta_line(1220.0) == "12-20", "suuntarepliikki: %s" % G.suunta_line(1220.0))


func _bubble(g: CanvasLayer, r: String) -> String:
	for b in g._bubbles:
		if b[0] == r:
			return b[1]
	return ""


# --- 2 Johtaja -----------------------------------------------------------------------------------------------

func _johtaja() -> void:
	var money0: float = main.money
	var maine0: float = main.maine
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ma klo 9")
	var g := _game()
	g.auto = true
	g.rng.seed = 4242
	_ok("kranaatinheitin_ilmoittautui" in main.tilat.firsts, "päiväkirjatehtävä tiedoksi ilmoittautumisesta")
	var jd: Dictionary = main.journal_data()
	_ok(str(jd).contains("Kertausharjoitus"), "päiväkirjassa Kertausharjoitus")
	await _wait(1.0)
	await _snap("01_varustus")
	_kyltti(g)
	g.advance()
	await _wait(1.2)
	_ok(g._people.has("pelaaja") and g._uniform, "varusvarasto: pelaajan hahmo maastopuvussa")
	await _snap("02_varustus_puku")
	g.advance()
	g.advance()
	_ok(g.phase == "rooli", "rooli valittavana (vaihe %s)" % g.phase)
	await _wait(0.6)
	await _snap("03_rooli")
	g.choose("johtaja")
	await _wait(1.2)
	await _snap("03b_johtaja_paikalla")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	await _snap("04_pystytys")
	g.advance()
	_ok(g.phase == "havainto_info", "pystytyksen jälkeen havainto")
	await _wait(1.0)
	await _snap("05_havainto_kiikari")
	g.advance()
	_ok(g.phase == "kasky", "komentovaihe")
	# Väärä järjestys: koro ensin -> Häh?, ei laukausta.
	g.give("korotus")
	await _wait(1.0)
	_ok(g._order_err == 1 and g._cmd.is_empty() and g._shots == 0, "väärä järjestys: kysymys eikä laukausta (virheitä %d)" % g._order_err)
	await _snap("06a_vaara_jarjestys")
	g.toggle_muffs()
	g.force_misread = 1
	g.force_misload = 1
	Engine.time_scale = 2.0
	var shots := {"lataus": false, "laukaus": false, "lento": false, "cut": {}, "korjaus": false, "teho": false}
	for ti in 3:
		await _johtaja_target(g, ti, shots)
		if ti == 0:
			g.force_misread = 0
			g.force_misload = 0
	Engine.time_scale = 1.0
	_ok(await _until(func() -> bool: return g.phase == "tulos", 30.0), "tulos")
	var sizes := {}
	for e: Dictionary in g._series_log:
		sizes[int(e.rounds)] = true
	_ok(sizes.has(1) and sizes.has(2) and sizes.has(3), "cutscene sarjoista 1, 2 ja 3 laukausta (%s)" % str(sizes.keys()))
	await _wait(1.5)
	await _snap("14_tulos_johtaja")
	var grade: String = g.grade()
	print("KRH johtaja: arvosana %s pisteet %.0f tulokset %s" % [grade, g.score(), str(g._results)])
	g.advance()
	await _frames(4)
	_ok(main._krh_game == null and main.state == "ulkona", "palasi peliin (tila %s)" % main.state)
	_ok(main.money > money0, "palkka: %.2f -> %.2f" % [money0, main.money])
	_ok(main.maine >= maine0, "maine: %.1f -> %.1f" % [maine0, main.maine])
	if grade in ["Kiitettävä", "Hyvä", "Tyydyttävä"]:
		_ok("kranaatinheitin_johtaja" in main.tilat.firsts, "tehtävä merkitty tehdyksi (johtaja)")
		main.quests.update_done(main.tilat.firsts, main.quest_flag, main.day)
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "kranaatinheitin", -1)) == main.day, "päiväraja tallentui")


## Ampuma-alueen kyltin levyn kulmat näkyvät kokonaan jokaisen SIGN_CAMS-kameran peruskuvassa (V-40).
func _kyltti(g: CanvasLayer) -> void:
	var size := Vector2(g._vp.size)
	for m: String in G.SIGN_CAMS:
		g._set_cam(m)
		g._cam.fov = g._cam_fov
		g._cam.look_at_from_position(g._cam_eye, g._cam_look)
		var n_in := 0
		for c: Vector3 in g.sign_corners():
			var q: Vector2 = g._cam.unproject_position(c)
			if not (g._cam.is_position_behind(c) or q.x < 0 or q.y < 0 or q.x > size.x or q.y > size.y):
				n_in += 1
		var ok := n_in == 4 or (m in G.SIGN_OPTIONAL and n_in == 0)
		_ok(ok, "kyltti kokonaan kuvassa%s: kamera %s (kulmia kuvassa %d/4)" % [" tai kokonaan ulkona" if m in G.SIGN_OPTIONAL else "", m, n_in])
	g._set_cam("wide")


func _johtaja_target(g: CanvasLayer, ti: int, shots: Dictionary) -> void:
	var t: Dictionary = G.TARGETS[ti]
	var guard := 0
	while g.target_i == ti and guard < 14:
		guard += 1
		await _ohita_ruotu(g)  # tulitehtävien välinen ruotu (kranaatinheitin_game.gd _start_ruotu)
		if g.phase == "havainto_info":
			g.advance()
		if not await _until(func() -> bool: return g.phase == "kasky" or g.target_i != ti or g.phase == "tulos", 60.0):
			_vika("maali %d: komentovaihe ei alkanut (vaihe %s)" % [ti + 1, g.phase])
			return
		if g.target_i != ti or g.phase == "tulos":
			return
		await _wait(0.3)
		var n_rounds := 1
		if g._cmd_new:
			g.give("varoitus")
			await _wait(0.5)
			g.val_p = int(t.p)
			g.give("ammus")
			await _wait(0.5)
			g.val_s = t.est_s
			g.give("suunta")
			await _wait(1.0)
			var sb := _bubble(g, "suuntaaja")
			_ok(G.parse_suunta(sb.replace("!", "")) > 0, "suuntaaja toistaa suunnan lukuna (23-25): %s" % sb)
			if ti == 0:
				_ok(g._misread and g.heard_s != g.ordered_s, "NPC toisti suunnan väärin (%s vs %s)" % [G.suunta_text(g.heard_s), G.suunta_text(g.ordered_s)])
				await _snap("06_komento_vaara_toisto")
				g.give("suunta")  # korjaus samalla rakenteella: sama komento uudelleen
				await _wait(1.0)
				_ok(not g._misread and g.heard_s == g.ordered_s, "korjaus: toisto oikein (%s)" % G.suunta_text(g.heard_s))
				await _snap("07_korjaa")
			g.val_e = roundf(G.e_for(t.est_r, int(t.p)) / 10.0) * 10.0
			g.give("korotus")
			await _wait(1.0)
			_ok(_bubble(g, "suuntaaja").begins_with(G.koro_words(g.val_e)), "koro toistettu sanoin: %s" % _bubble(g, "suuntaaja"))
			g.give("kerta")
			await _wait(1.2)
			var lb := _bubble(g, "lataaja")
			if ti == 0:
				_ok(g._misload and lb.begins_with("Lataan kerran") and not lb.contains(G.PANOS_ORD[int(t.p)]), "lataaja toisti panoksen väärin: %s" % lb)
				await _snap("07b_lataaja_vaara_panos")
				g.give("kerta")  # korjaus samalla rakenteella
				await _wait(1.6)
				lb = _bubble(g, "lataaja")
				_ok(not g._misload and g.heard_p == int(t.p) and lb.contains(G.PANOS_ORD[int(t.p)]), "korjaus: lataaja oikein (%s)" % lb)
			else:
				_ok(lb == G.lataus_words(1, int(t.p)) + "!", "lataaja toistaa: %s" % lb)
			if ti == 1:
				_ok(lb.contains("nollannella"), "panos nolla: %s" % lb)
			g.give("tuli")
		else:
			var lat: float
			var dr: float
			var tp := G.ground_at(t.s, t.r)
			var last: Vector3 = g._impacts[-1]
			lat = g._lateral_mils(last, tp)
			dr = Vector2(last.x, last.z).length() - Vector2(tp.x, tp.z).length()
			var ns := roundf(g.ordered_s - lat)
			g.val_e = clampf(roundf((g.ordered_e + G.de_for(dr, g.ordered_p)) / 5.0) * 5.0, G.E_MIN, G.E_MAX)
			g.give("varoitus")  # tulikomentoja aina ensin
			await _wait(0.5)
			if not g._hit and ti == 1 and not shots.get("panos_sama", false):
				shots.panos_sama = true  # panos saa sanoa uudelleen, vaikka se ei muutu
				g.val_p = g.ordered_p
				g.give("ammus")
				await _wait(0.8)
				_ok(g._cmd.has("ammus") and g.phase == "kasky" and not _bubble(g, "suuntaaja").begins_with("Häh"),
					"jatkokomento: sama panos uudelleen kelpaa (%s)" % _bubble(g, "ammusmies"))
			if not g._hit and absf(ns - g.ordered_s) >= 1.0:
				g.val_s = ns
				g.give("suunta")
				await _wait(0.5)
			if not g._hit and (absf(g.val_e - g.ordered_e) >= 1.0 or absf(ns - g.ordered_s) < 1.0):  # uusi sivu ja/tai uusi koro
				g.give("korotus")
				await _wait(0.5)
			if g._hit:  # tehoammunta vanhoilla arvoilla: TULIKOMENTOJA – N KERTAA LATAA – HUOMIO, TULTA
				_ok(g._expected().has("lataus"), "pelkkä tulikomentoja ja lataus kelpaa (odotetaan %s)" % str(g._expected()))
			n_rounds = int(t.teho) if g._hit else 1
			if g._hit and ti == 0:
				n_rounds = 3
			g.give(["kerta", "kaksi", "kolme"][n_rounds - 1])
			await _wait(1.2)
			var lb := _bubble(g, "lataaja")
			_ok(lb == G.lataus_words(n_rounds, int(t.p)) + "!", "lataaja toistaa (%d kertaa): %s" % [n_rounds, lb])
			if g._hit and not shots.teho:
				shots.teho = true
				await _snap("13_tehoammunta_komento")
			elif not g._hit and not shots.korjaus:
				shots.korjaus = true
				await _snap("12_korjaus_jatkokomento")
			g.give("tuli")
		# Laukaus: lataus (lataaja polvillaan, kranaatti käsissä), pamaus, lento ja cutscene.
		await _until(func() -> bool: return g._held != null or g.phase == "rike", 12.0)
		if not shots.lataus and g._held != null:
			shots.lataus = true
			await _wait(0.3)
			await _snap("08_lataus")
		await _until(func() -> bool: return g._flash_t > 0.0 or g.phase == "rike", 6.0)
		if not shots.laukaus:
			shots.laukaus = true
			await _snap("09_laukaus")
		if not shots.lento:
			await _until(func() -> bool: return g._cam_mode == "lento" and not g._flying.is_empty(), 2.0)
			await _wait(0.4)
			shots.lento = true
			await _snap("10_lento")
		if not await _until(func() -> bool: return g.phase == "cutscene" or g.phase == "rike", 30.0):
			_vika("maali %d: cutscene ei alkanut (vaihe %s)" % [ti + 1, g.phase])
			return
		var nr: int = g._series.size()
		var n_log: int = g._series_log.size()
		if not shots.cut.has(nr):
			shots.cut[nr] = true
			Engine.time_scale = 1.0
			await _until(func() -> bool: return g._cut_shown >= 1, 4.0)
			await _wait(0.5)
			await _snap("11_cutscene_%d_osuma1" % nr)
			await _until(func() -> bool: return g._cut_stats != "", 10.0)
			await _wait(0.3)
			await _snap("11_cutscene_%d_tilasto" % nr)
			Engine.time_scale = 2.0
		elif ti == 2 and nr == 1:
			g.skip_cutscene()  # ohitus
			_ok(g.phase != "cutscene" and g._cut_stats != "", "cutscenen ohitus: tilasto ja jatko (vaihe %s)" % g.phase)
		await _until(func() -> bool: return g._series_log.size() > n_log or g.phase == "rike", 20.0)
		var e: Dictionary = g._series_log[-1] if not g._series_log.is_empty() else {}
		_ok(g._series_log.size() == n_log + 1 and int(e.get("rounds", 0)) == nr, "sarjan tilasto kirjattu (%s)" % str(e))
		await _until(func() -> bool: return g.phase != "cutscene" and g.phase != "havainto", 20.0)
	print("KRH maali %d: laukauksia %d, kaatui %d" % [ti + 1, g._results[-1].shots if not g._results.is_empty() else -1, g.fallen_count(ti)])


# --- 3 Suuntaaja -----------------------------------------------------------------------------------------------

func _suuntaaja() -> void:
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ti")
	var g := _game()
	g.auto = true
	g.rng.seed = 777
	g.advance()
	g.advance()
	g.advance()
	g.choose("suuntaaja")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	g.toggle_muffs()
	g.advance()
	await _wait(0.5)
	g.advance()
	var lays := 0
	var early_done := false
	var snaps := {}
	Engine.time_scale = 2.0
	while g.phase != "tulos" and lays < 16:
		await _ohita_ruotu(g)
		if not await _until(func() -> bool: return g.phase in ["suuntaus", "tulos", "havainto_info", "cutscene"] or not g._pending.is_empty(), 60.0):
			_vika("suuntaaja: jumissa vaiheessa %s" % g.phase)
			break
		if g.phase == "tulos":
			break
		if g.phase == "havainto_info":
			g.advance()
			continue
		if g.phase == "cutscene":
			var nr: int = g._series.size()
			if not snaps.has("cut"):
				snaps["cut"] = true
				Engine.time_scale = 1.0
				await _until(func() -> bool: return g._cut_stats != "", 10.0)
				await _snap("25_cutscene_suuntaaja")
				Engine.time_scale = 2.0
			await _until(func() -> bool: return g.phase != "cutscene", 20.0)
			print("KRH suuntaaja sarja %d laukausta: %s" % [nr, str(g._series_log[-1])])
			continue
		if not g._pending.is_empty():
			await _wait(0.4)
			if lays == 0 and g._pending[0] == "suunta" and not snaps.has("toisto"):
				snaps["toisto"] = true
				_ok(G.parse_suunta(String(g._pending[1]).replace("!", "")) > 0, "NPC-johtajan suunta sanoin: %s" % g._pending[1])
				await _snap("21_komento_toisto")
			g.repeat()
			if g._queue.size() >= 1 and String(g._queue[0][0]) == "laukaisu" and not snaps.has("lataus_toisto"):
				# Lataus oli edellinen: lataaja toisti sen itse.
				await _until(func() -> bool: return _bubble(g, "lataaja").begins_with("Lataan"), 6.0)
				snaps["lataus_toisto"] = true
				var t: Dictionary = G.TARGETS[g.target_i]
				_ok(_bubble(g, "lataaja") == G.lataus_words(g._rounds, int(t.p)) + "!", "lataaja toistaa NPC-johtajan latauksen: %s" % _bubble(g, "lataaja"))
			continue
		# Suuntaus.
		lays += 1
		if lays == 1:
			Engine.time_scale = 1.0
			g.auto = false
			g._lay_step = 1  # suuntausvaihe: ←→ kääntää putkea
			var s0: float = g.tube_s
			Input.action_press("right")
			await _frames(20)
			Input.action_release("right")
			var fast: float = g.tube_s - s0
			s0 = g.tube_s
			Input.action_press("sprint")
			Input.action_press("right")
			await _frames(20)
			Input.action_release("right")
			Input.action_release("sprint")
			var slow: float = g.tube_s - s0
			g.auto = true
			_ok(fast > 0.5 and slow > 0.0 and slow < fast * 0.5, "suuntaruuvi näppäimellä: normaali %.2f, hienosäätö %.2f piirua / 20 ruutua" % [fast, slow])
			g.turn_screws(g.ordered_s - g.tube_s - 12.0, 0.0, 0.0)
			await _wait(0.4)
			var p0: Dictionary = g.sight_picture()
			_ok(absf(p0.asym - (-12.0)) < 0.6 and p0.acc < 60.0, "kollimaattori: 12 piirua sivussa -> epäsymmetria %.1f, tarkkuus %.0f %%" % [p0.asym, p0.acc])
			await _snap("22_suuntaus_ennen")
			Engine.time_scale = 2.0
		var es: float = g.ordered_s - g.tube_s
		var ee: float = g.sight_e - g.tube_e
		var early := lays == 3 and not early_done
		var skew := 8.0 if lays == 2 else 0.0  # toinen suuntaus tahallaan epäsymmetrinen
		g.turn_screws(es + skew, ee, 0.0)
		g.turn_screws(0.0, 0.0, -g.tilt + (3.0 if early else 0.0))
		await _wait(0.3)
		var pic: Dictionary = g.sight_picture()
		if lays == 1:
			_ok(absf(pic.asym) < 0.3 and pic.acc > 98.0 and absf(absf(pic.c_l) - absf(pic.l_a)) < 0.3,
				"kollimaattori symmetrinen: risti–laatta %.1f = laatta–keppi %.1f, tarkkuus %.0f %%" % [absf(pic.c_l), absf(pic.l_a), pic.acc])
			Engine.time_scale = 1.0
			await _snap("22_suuntaus_valmis")
			Engine.time_scale = 2.0
		if lays == 2:
			_ok(absf(pic.asym - 8.0) < 0.6 and pic.acc < 75.0, "epäsymmetrinen suuntaus: %.1f piirua, tarkkuus %.0f %%" % [pic.asym, pic.acc])
			Engine.time_scale = 1.0
			await _snap("22b_suuntaus_vino")
			Engine.time_scale = 2.0
		if early:
			early_done = true
			await _snap("23_hajonta_kupla")
		if early:
			g.tilt = 4.0  # sivukupla asettuu itsekseen: aseta vinoon juuri ennen VALMIS-painallusta
		var n_before: int = g._layings.size()
		g.report_ready()
		if early or lays == 2:  # vino tai kuplat pielessä: johtaja hylkää, suunnataan uudestaan eikä ammuta
			_ok(g._layings.size() == n_before and g.phase == "suuntaus" and g._lay_step == 0 and g._queue_tail.size() > 0,
				"johtaja hylkää virheellisen suuntauksen (suuntaus %d), ei ammuta: %s" % [lays, _bubble(g, "johtaja")])
			g.tilt = 0.0
			g.turn_screws(-skew, 0.0, 0.0)
			g._lay_step = 2
			n_before = g._layings.size()
			g.report_ready()
		_ok(g._layings.size() == n_before + 1, "VALMIS kirjautui (suuntaus %d)" % lays)
		await _toista_loppu(g)  # johtaja sanoo VALMIS-ilmoituksen jälkeen lopun (lataa, huomio tulta); suuntaaja toistaa
		if lays == 1:
			await _until(func() -> bool: return g._flash_t > 0.0, 8.0)
			await _snap("24_laukaus_suuntaaja")
		if lays <= 2:
			await _until(func() -> bool: return g.phase == "cutscene", 20.0)
			await _until(func() -> bool: return g._cut_stats != "", 15.0)
			var e: Dictionary = g._series_log[-1]
			if lays == 1:
				snaps["good_miss"] = e.cmd_miss
	Engine.time_scale = 1.0
	_ok(await _until(func() -> bool: return g.phase == "tulos", 40.0), "suuntaaja: tulos (suuntauksia %d)" % lays)
	await _wait(1.0)
	await _snap("26_tulos_suuntaaja")
	print("KRH suuntaaja: arvosana %s pisteet %.0f suuntaukset %s" % [g.grade(), g.score(), str(g._layings)])
	var grade: String = g.grade()
	g.advance()
	await _frames(4)
	if grade in ["Kiitettävä", "Hyvä", "Tyydyttävä"]:
		_ok("kranaatinheitin_suuntaaja" in main.tilat.firsts, "tehtävä (suuntaaja) läpi")


# --- 4 Osumalaskenta: sama sarja hyvällä ja huonolla suuntauksella ------------------------------------------------------

func _sarja(skew: float) -> Dictionary:
	var g: CanvasLayer = G.new()
	g.auto = true
	g.rng.seed = 99
	main.add_child(g)
	await _frames(3)
	var t: Dictionary = G.TARGETS[0]
	g.target_i = 0
	g.ordered_s = t.s
	g.ordered_p = int(t.p)
	g.heard_p = int(t.p)
	g.ordered_e = G.e_for(t.r, int(t.p))
	g.tube_s = t.s + skew
	g.tube_e = g.ordered_e
	g.tilt = 0.0
	g._rounds = 3
	g.phase = "ammunta"
	g._series.clear()
	for i in 3:
		g._shoot()
	await _until(func() -> bool: return g.phase == "cutscene", 20.0)
	g.skip_cutscene()
	var e: Dictionary = g._series_log[-1] if not g._series_log.is_empty() else {}
	g._finish(true)
	await _frames(3)
	return e


func _osumalaskenta() -> void:
	Engine.time_scale = 3.0
	var good: Dictionary = await _sarja(0.0)
	var bad: Dictionary = await _sarja(25.0)
	Engine.time_scale = 1.0
	print("KRH osumalaskenta: hyvä %s, huono %s" % [str(good), str(bad)])
	_ok(not good.is_empty() and not bad.is_empty(), "osumalaskenta: molemmat sarjat laskettu")
	if not good.is_empty() and not bad.is_empty():
		_ok(int(good.fallen) >= 3 and int(good.fallen) > int(bad.fallen), "hyvä suuntaus kaataa enemmän: %d vs %d / %d" % [good.fallen, bad.fallen, good.of])
		_ok(float(bad.cmd_miss) > float(good.cmd_miss) + 8.0, "huono suuntaus: osumat %.1f m vs %.1f m käskyn pisteestä" % [bad.cmd_miss, good.cmd_miss])


# --- 4 Rikkeet ja Esc ------------------------------------------------------------------------------------------

func _fresh(r: String, muffs: bool) -> CanvasLayer:
	var g: CanvasLayer = G.new()
	g.auto = true
	g.rng.seed = 5
	main.add_child(g)
	await _frames(3)
	g.advance(); g.advance(); g.advance()
	g.choose(r)
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	if muffs:
		g.toggle_muffs()
	g.advance()
	g.advance()
	return g


## Räjähdys ryhmän keskellä kolmella maalilla: kuvat 0,3 / 1,0 / 2,2 s osuman jälkeen (tynnyrit, taulu, puupino, sotilaat, sirpaleet, savu).
func _rajahdys() -> void:
	for ti in 3:
		var g := await _fresh("johtaja", true)
		g.target_i = ti
		var t: Dictionary = G.TARGETS[ti]
		var at: Vector3 = G.ground_at(t.s, t.r) + Vector3(1.5, 0, 2.0)
		g.phase = "ammunta"
		g._series = [[at, at, true]]
		g._start_cutscene()
		await _wait(1.15)
		await _snap("40_rajahdys_%d_a" % ti)
		await _wait(0.7)
		await _snap("40_rajahdys_%d_b" % ti)
		await _wait(1.3)
		await _snap("40_rajahdys_%d_c" % ti)
		_ok(g.fallen_count(ti) > 0, "maali %d: räjähdys kaataa hahmoja (%d)" % [ti + 1, g.fallen_count(ti)])
		g._finish(false)
		await _frames(3)


func _rikkeet() -> void:
	Engine.time_scale = 2.0
	var g := await _fresh("johtaja", true)
	g.give("varoitus")
	await _wait(0.4)
	g.give("kerta")  # ennen panosta: lataaja kysyy, ei rike
	await _wait(1.0)
	_ok(g.phase == "kasky" and g._rike == "" and _bubble(g, "lataaja").begins_with("Millä panoksella"), "lataus ennen panosta: lataaja kysyy (%s)" % _bubble(g, "lataaja"))
	g.give("ammus")
	await _wait(0.4)
	g.give("kerta")  # panos annettu, mutta heitin suuntaamatta
	await _wait(1.0)
	_ok(g.phase == "rike" and g._rike.begins_with("Lataus"), "lataus ennen suuntausta = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _wait(1.0)
	await _snap("31_rike_lataa")
	g._finish(false)
	await _frames(3)
	Engine.time_scale = 2.0
	g = await _fresh("johtaja", true)
	g.give("varoitus")
	await _wait(0.4)
	g.val_p = 2  # toinen panos: menee varoalueen yli, ammunta keskeytetään
	g.give("ammus")
	await _wait(1.5)
	_ok(g.phase == "rike" and g._rike.contains("varoalueen"), "toinen panos = ammunta keskeytetään (%s)" % g._rike)
	g._finish(false)
	await _frames(3)
	g = await _fresh("johtaja", true)
	for id in ["varoitus", "ammus"]:
		g.give(id)
		await _wait(0.4)
	g.val_s = 3400.0
	g.give("suunta")
	await _wait(1.0)
	_ok(g.phase == "rike" and g._rike.begins_with("Suunta"), "suunta turvakulman ulkopuolelle = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _snap("33_rike_turvakulma")
	g._finish(false)
	await _frames(3)
	Engine.time_scale = 2.0
	g = await _fresh("suuntaaja", false)
	while g.phase == "kasky":
		await _until(func() -> bool: return not g._pending.is_empty() or g.phase != "kasky", 10.0)
		if g.phase != "kasky":
			break
		await _wait(0.3)
		g.repeat()
	g.turn_screws(g.ordered_s - g.tube_s, g.sight_e - g.tube_e, 0.0)
	g.turn_screws(0, 0, -g.tilt)
	g.report_ready()
	await _toista_loppu(g)
	_ok(await _until(func() -> bool: return g.phase == "rike", 8.0) and g._rike.contains("kuulosuoj"), "laukaus ilman kuulosuojaimia = rike (%s)" % g._rike)
	Engine.time_scale = 1.0
	await _wait(1.0)
	await _snap("32_rike_suojaimet")
	g._finish(false)
	await _frames(3)


func _esc() -> void:
	main.day = 3
	main.clock_min = 10.0 * 60.0
	var m0: float = main.money
	var f0: float = main.maine
	_ok(main._start_kranaatinheitin(), "harjoitus alkaa ke")
	var g := _game()
	g.auto = true
	await _wait(0.5)
	g._finish(true)
	await _frames(4)
	_ok(main._krh_game == null and main.money == m0 and main.maine == f0, "Esc kesken: ei palkintoa (raha %.2f, maine %.1f)" % [main.money, main.maine])


# --- 5 Osuman johdonmukaisuus ja asennot ------------------------------------------------------------------------

func _johdonmukaisuus() -> void:
	var prev := Vector3.ZERO
	for i in 4:
		var s := 3100.0 + i * 10.0
		var p := G.ground_at(s, G.range_of(1050.0))
		if i > 0:
			_ok(p.x > prev.x, "suunta +10 siirtää osumaa oikealle: %.1f -> %.1f m (x)" % [prev.x, p.x])
		print("K10 suunta %d korotus 1050: osuma x %.1f z %.1f" % [int(s), p.x, p.z])
		prev = p
	var pr := INF
	for i in 4:
		var e := 1000.0 + i * 10.0
		var r := G.range_of(e)
		_ok(r < pr, "korotus +10 lyhentää kantamaa: %.1f m" % r)
		print("K10 korotus %d: kantama %.1f m" % [int(e), r])
		pr = r
	var prp := 0.0
	for p in 4:
		var r := G.range_of(1050.0, p)
		_ok(r > prp, "panos %d pidentää kantamaa: %.1f m" % [p, r])
		prp = r
	for t: Dictionary in G.TARGETS:
		var e := G.e_for(t.r, int(t.p))
		_ok(e >= G.E_MIN and e <= G.E_MAX and absf(G.range_of(e, int(t.p)) - t.r) < 0.5, "maali %s: panos %d, koro %.0f -> %.0f m" % [t.id, t.p, e, G.range_of(e, int(t.p))])


func _asennot() -> void:
	var g: CanvasLayer = G.new()
	g.auto = true
	main.add_child(g)
	await _frames(3)
	g.advance(); g.advance(); g.advance()
	g.choose("suuntaaja")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	g.toggle_muffs()
	g._give_binoculars()
	# Lataaja polvillaan pitää kranaattia putken suulla (kuten latauksessa).
	g._held = g._round()
	g._stage.add_child(g._held)
	var d: Vector3 = g._heitin.global_basis * g._tube_dir()
	g._held.global_basis = Basis(g._perp(d), d, g._perp(d).cross(d)).orthonormalized()
	g._held.global_position = g._muzzle() - d * G.HELD_IN
	await _frames(30)
	var lt: Node3D = g._people.lataaja
	var knee_r: Vector3 = lt.to_global(lt.bone_position("calf_r"))
	var knee_l: Vector3 = lt.to_global(lt.bone_position("calf_l"))
	var hip: Vector3 = lt.to_global(lt.bone_position("pelvis"))
	print("KRH lataaja: anim %s, polvet y %.2f / %.2f, lantio y %.2f" % [lt.current(), knee_r.y, knee_l.y, hip.y])
	_ok(lt.current() == "Fixing_Kneeling" and minf(knee_r.y, knee_l.y) < 0.2 and hip.y < 0.85, "lataaja polvillaan (polvi %.2f m, lantio %.2f m)" % [minf(knee_r.y, knee_l.y), hip.y])
	# Ruutuaika lavastuksessa (K24).
	var t0 := Time.get_ticks_usec()
	await _frames(120)
	var ms := (Time.get_ticks_usec() - t0) / 120000.0
	print("KRH ruutuaika %.2f ms" % ms)
	if ms > 16.7:
		print("KRH ruutuaika yli 16,7 ms (testikone, aja.sh-ikkuna; ei tarkistettu Keski-asetuksella)")
	_kadet(g)
	g._stage.position.y = 300.0  # pois pelimaailman kappaleiden luota (lavastus on omassa maailmassaan samoissa koordinaateissa)
	await _frames(6)
	var n := 0
	for r: String in g._people:
		var ch: Node3D = g._people[r]
		var k: int = Asento.solids(ch, g._stage)
		print("ASENTO KRH %s: %d läpimenoa" % [r, k])
		n += k
	print("ASENTO KRH yhteensä läpimenoja: %d" % n)
	var cam: Camera3D = g._cam
	g.set_process(false)
	var views := [["heitin", g._heitin.global_position + Vector3(0, 0.5, -0.2), 1.6],
		["suuntaaja", g._people.suuntaaja.global_position + Vector3(0.3, 0.6, -0.2), 1.2],
		["suuntaajan_kadet", g._heitin.to_global(g._heitin.get_meta("suuntaruuvi")) + Vector3(0.05, 0, 0), 0.5],
		["lataaja", g._held.global_position + Vector3(0, 0.1, 0), 0.9],
		["johtaja", g._people.johtaja.to_global(g._people.johtaja.bone_position("Head")), 0.7],
		["kranaatti", g._held.global_position + Vector3(0, 0.2, 0), 0.5],
		["laatta", g._laatta.global_position + Vector3(0, g._scope_eye.y, 0), 1.0],
		["apukeppi", g._keppi.global_position + Vector3(0, 1.0, 0), 1.4]]
	for v in views:
		await Asento.views(cam, ProjectSettings.globalize_path(out), "krh_" + v[0], v[1], v[2], Vector3(0, 0, -1), false)
	var jk: Node3D = g._jokot[0][0][0]
	await Asento.views(cam, ProjectSettings.globalize_path(out), "krh_jokko", jk.global_position + Vector3(0, 1.1, 0), 1.3, jk.global_basis.z, false)
	g._finish(true)
	await _frames(3)


## Kädet: ranteen etäisyys tavoitteesta (IK ylsi), sormien suunta tavoitteeseen ja ranteen taite (kyynärvarsi vs. sormet).
func _kadet(g: CanvasLayer) -> void:
	for key: String in g.hand_goal:
		var lr := key.right(2)
		var ch: Node3D = g._people.get(key.left(key.length() - 2))
		if ch == null:
			continue
		var goal: Array = g.hand_goal[key]
		var hand := ch.to_global(ch.bone_position("hand" + lr))
		var elbow := ch.to_global(ch.bone_position("lowerarm" + lr))
		var mid := ch.to_global(ch.bone_position("middle_01" + lr))
		var fdir := (mid - hand).normalized()
		var reach := hand.distance_to(goal[0])
		var aim := rad_to_deg(fdir.angle_to(goal[1]))
		var bend := rad_to_deg((hand - elbow).normalized().angle_to(fdir))
		print("KÄSI %s: ranne %.3f m tavoitteesta, sormet %.0f° tavoitteesta, ranteen taite %.0f°" % [key, reach, aim, bend])
		if key.begins_with("lataaja") and g._held != null:
			var ax: Vector3 = g._held.global_basis.y.normalized()
			var o: Vector3 = g._held.global_position
			var rows: Array = []
			for bn in ["hand", "thumb_02", "thumb_03", "index_01", "index_03", "middle_01", "middle_03", "ring_03", "pinky_03"]:
				var p := ch.to_global(ch.bone_position(bn + lr))
				var t := clampf((p - o).dot(ax), 0.0, 0.43)
				rows.append("%s %.3f@%.2f" % [bn, (p - (o + ax * t)).length(), t])
			print("KRANAATTI %s luut akselista (m @ pituus): %s" % [key, ", ".join(rows)])
		if reach > 0.03 or aim > 30.0 or bend > 40.0:
			_vika("käsi %s: ei ylety tai ranne väännetty (%.3f m, %.0f°, taite %.0f°)" % [key, reach, aim, bend])


# --- 3b Suuntaaja hiirellä --------------------------------------------------------------------------------------
## Ampuma-arvot nuppeihin, kammet ympyräliikkeellä (ui_press/ui_motion/ui_release kuten hiiri), kuplat ja VALMIS-painike.

## Toistaa johtajan komennot (E), kunnes laukaus on lähtenyt (vaihe ammunta).
func _toista_loppu(g: CanvasLayer) -> void:
	for i in 60:
		if g.phase != "kasky":
			break
		if not g._pending.is_empty():
			g.repeat()
		await _wait(0.3)


func _suuntaaja_hiiri() -> void:
	_ok(main._start_kranaatinheitin(), "hiiritesti: harjoitus alkaa")
	var g := _game()
	g.auto = true
	g.manual_dial = true
	g.rng.seed = 4242
	g.force_misread = 0
	g.advance()
	g.advance()
	g.advance()
	g.choose("suuntaaja")
	await _until(func() -> bool: return g._parts_shown >= 5, 8.0)
	g.toggle_muffs()
	g.advance()
	await _wait(0.5)
	g.advance()
	Engine.time_scale = 3.0
	while g.phase != "suuntaus":
		if not await _until(func() -> bool: return g.phase == "suuntaus" or not g._pending.is_empty(), 60.0):
			_vika("hiiritesti: jumissa vaiheessa %s" % g.phase)
			Engine.time_scale = 1.0
			return
		if g.phase == "suuntaus":
			break
		await _wait(0.4)
		g.repeat()
	Engine.time_scale = 1.0
	g._view.queue_redraw()
	await _frames(4)
	_ok(absf(g.dial_s - g.ordered_s) > 5.0, "suuntaimen asteikko ei vielä käskyn mukainen (%s, käsky %s)" % [G.suunta_text(g.dial_s), G.suunta_text(g.ordered_s)])
	await _snap("27_hiiri_alku")
	# Suuntaimen läpi katsominen (FPS): nuolet kääntävät putkea, numeronäppäimet nuppeja.
	g.auto = false
	await _frames(4)
	_ok(g._sight_view(), "suuntainnäkymä päällä suuntausvaiheessa")
	_ok(absf(g._cam.fov - G.SCOPE_FOV) < 0.01 and absf(g._cam.near - 0.3) < 0.01, "pääkamera suuntaimen kuvakulmalla (fov %.1f)" % g._cam.fov)
	_ok(g._cam.global_position.distance_to(g._scope_eye + g._stage.global_position) < 0.01, "kamera suuntaimen silmässä")
	await _snap("27a_suuntain_fps")
	# Vaihe 1: rummun sivu (←→) ja koro (↑↓), E; vaihe 2: tasaus nuolilla, E.
	_ok(g._lay_step == 0, "suuntaus alkaa rumpujen asetuksella")
	var d0: float = g.dial_s
	var e0: float = g.dial_e
	Input.action_press("right")
	Input.action_press("forward")
	await _wait(1.0)  # pito kiihtyy: ensin 1 askel, sitten 14/s
	Input.action_release("right")
	Input.action_release("forward")
	_ok(g.dial_s > d0 + 5.0, "oikea nuoli: rummun sivu kasvaa (%.0f -> %.0f)" % [d0, g.dial_s])
	_ok(g.dial_e > e0 + 5.0, "ylänuoli: rummun koro kasvaa (%.0f -> %.0f)" % [e0, g.dial_e])
	g.dial_s = g.ordered_s
	g.dial_e = g.ordered_e
	g.lay_confirm()
	_ok(g._lay_step == 1, "E: tasaus")
	var ts0: float = g.tube_s
	var te0: float = g.tube_e
	Input.action_press("right")
	Input.action_press("forward")
	await _wait(0.3)
	Input.action_release("right")
	Input.action_release("forward")
	_ok(g.tube_s > ts0 + 3.0, "suuntaus: oikea nuoli kääntää suuntaa (%.1f -> %.1f)" % [ts0, g.tube_s])
	_ok(absf(g.tube_e - te0) < 0.01, "suuntausvaiheessa ylänuoli ei vielä muuta koroa")
	g.lay_confirm()
	_ok(g._lay_step == 2, "E: kuplat")
	var ts1: float = g.tube_s
	Input.action_press("forward")
	Input.action_press("right")
	await _wait(0.3)
	Input.action_release("forward")
	Input.action_release("right")
	_ok(g.tube_e > te0 + 3.0, "kuplat: ylänuoli nostaa koroa (%.1f -> %.1f)" % [te0, g.tube_e])
	_ok(absf(g.tube_s - ts1) < 0.01, "kuplavaiheessa sivu ei muutu")
	g.dial_s = g.ordered_s
	g.dial_e = g.ordered_e
	await _snap("27a_suuntain_fps_siirretty")
	g.auto = true
	# Rummut käskyyn, putki ristikon symmetriaan, kupla keskelle, VALMIS (kolmas E).
	g.dial_s = g.ordered_s
	g.dial_e = g.ordered_e
	g._lay_step = 1
	g.turn_screws(g.dial_s - g.tube_s, 0.0, 0.0)
	g.lay_confirm()
	_ok(g._lay_step == 2, "E: kuplat")
	g.turn_screws(0.0, g.dial_e - g.tube_e, 0.0)
	var pic: Dictionary = g.sight_picture()
	_ok(absf(pic.asym) < 1.0 and pic.acc > 95.0, "kollimaattori symmetrinen: epäsymmetria %.1f, tarkkuus %.0f %%" % [pic.asym, pic.acc])
	await _wait(1.0)  # sivukupla asettuu itsekseen
	_ok(absf(g.tilt) < 2.5, "sivukupla asettunut (%.1f)" % g.tilt)
	g._view.queue_redraw()
	await _snap("27b_kuplat_keskella")
	var n0: int = g._layings.size()
	g.lay_confirm()
	_ok(g._layings.size() == n0 + 1 and g._layings[-1].pts > 85.0, "kolmas E = VALMIS: pisteet %.0f" % (g._layings[-1].pts if not g._layings.is_empty() else -1.0))
	await _until(func() -> bool: return g.phase == "cutscene", 30.0)
	g.skip_cutscene()
	await _wait(0.5)
	g._finish(true)
	await _wait(0.5)
