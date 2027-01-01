extends Node
## Valintapyörä (valintapyora.gd): oikeat näppäin- ja hiiritapahtumat. Ajo: aja.sh scene mokkipyora --nopea (kuvat) tai
## aja.sh --headless scene mokkipyora (vain logiikka). Napautus avaa ja sulkee repun, pito avaa pyörän, hidastuu ja palautuu,
## kahdeksan valintaa, peruutukset, rulla, puuttuvat tavarat, kamera paikallaan, mopo, sisätila ja vaihdettu näppäin. Rivit PYORA.

const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0
var py: CanvasLayer


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PYORA OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _ruutua(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _aika(ms: int) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < ms:
		await get_tree().process_frame


func _nappain(koodi: int, alas: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = koodi as Key
	k.keycode = koodi as Key
	k.pressed = alas
	Input.parse_input_event(k)


func _napauta(koodi: int) -> void:
	_nappain(koodi, true)
	await _ruutua(2)
	_nappain(koodi, false)
	await _ruutua(4)


func _hiiri(d: Vector2) -> void:
	for i in 6:
		var m := InputEventMouseMotion.new()
		m.relative = d / 6.0
		m.screen_relative = d / 6.0
		m.position = Vector2(640, 360)
		Input.parse_input_event(m)
		await get_tree().process_frame


func _hiirinappi(nappi: int, alas := true) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = nappi as MouseButton
	b.pressed = alas
	b.position = Vector2(640, 360)
	Input.parse_input_event(b)
	await _ruutua(2)


func _kuva(nimi: String) -> void:
	if shot_dir != "" and DisplayServer.get_name() != "headless":
		await Ruutu.kuva(self, shot_dir.path_join("pyora_%s.png" % nimi))


func _avaa(koodi := KEY_TAB) -> void:
	_nappain(koodi, true)
	await _aika(260)
	await _ruutua(2)
	_ok(py.auki, "pito avaa pyörän%s" % ("" if py.auki else " (%s)" % _ehdot()))


func _suunta(i: int) -> Vector2:
	return Vector2.from_angle(TAU * i / 8.0 - PI / 2.0) * 110.0


## Avaa pyörän, osoittaa kohdan i ja päästää.
func _valitse(i: int, koodi := KEY_TAB) -> void:
	await _avaa(koodi)
	await _hiiri(_suunta(i))
	_ok(py.valittu == i, "hiiri osoittaa kohdan %s (%d)" % [py.KOHDAT[i][1], py.valittu])
	_nappain(koodi, false)
	await _ruutua(5)
	_ok(not py.auki and is_equal_approx(Engine.time_scale, 1.0) and not CamCtl.pyora, "%s: pyörä sulkeutuu ja nopeus palaa (%.2f)" % [py.KOHDAT[i][1], Engine.time_scale])


## Pyörän ehdot (main.gd pyora_ok) luettavassa muodossa, kun pyörä ei aukea.
func _ehdot() -> String:
	return "tila %s, hud %s, tauko %s, välikuva %s, puhe %s, valikko %s, kartta %s, vihko %s, opas %s, päävalikko %s, hiiri %s/%s/%s, kosketus %s, peli %s" % [
		main.state, main._hud.visible, get_tree().paused, main.cutscene.busy, main._talk_box.is_open(), main._item_menu.is_open(),
		main._paper.visible, main._journal.visible, main._matkaopas.visible, main.menu.visible, CamCtl.need_mouse, CamCtl.free_mouse,
		CamCtl.typing, Touch.active, get_tree().get_nodes_in_group("esc_lopettaa")]


func _sulje_kaikki() -> void:
	for n: Control in [main._journal, main._paper, main._matkaopas]:
		if n.visible:
			n.toggle()
	await _ruutua(3)


func run() -> void:
	py = main._pyora
	if DisplayServer.get_name() != "headless":  # kuvissa on väliä vain pyörällä: kevyt 3D, jotta ohjelmistopiirto ehtii
		Settings.values.quality = 0
		Settings.values.view_distance = 0
		Settings.values.render_scale = 0.6
		Settings.apply()
	main._testi_hud = true  # aja.sh antaa --nohud: pyörä aukeaa vain, kun HUD on näkyvissä
	main._hud.visible = true
	# Pihan pingiskentällä on avointa tilaa kävellä; katse mökille päin.
	main.walker_out.global_position = main.mokki.gpos(Mokki.PINGIS_LOCAL + Vector3(-2.0, 0.4, 2.0))
	var mokille: Vector3 = main.mokki.porch_pos(0.9) - main.walker_out.global_position
	main.walker_out.rotation.y = atan2(-mokille.x, -mokille.z)
	main.walker_out.velocity = Vector3.ZERO
	for i in 40:
		await get_tree().physics_frame
	_ok(main.walker_out.is_on_floor() and main._active_walker() == main.walker_out, "hahmo seisoo pihalla %s" % main.walker_out.global_position)
	for i in 600:
		if main.state == "ulkona" and not main.cutscene.busy and main.pyora_ok():
			break
		await get_tree().process_frame
	_ok(main.pyora_ok(), "pyörän saa auki pihalla (%s)" % _ehdot())
	main.tilat.firsts.erase("matkaopas")
	main.phone.found = false
	await _ruutua(5)
	await _kuva("0_piha")

	# Napautus: reppu auki ja kiinni, pyörä ei vilahda. I ja O kuten ennen.
	await _napauta(KEY_TAB)
	_ok(main._journal.visible and main._journal._tab == "reppu" and not py.auki, "napautus avaa repun")
	await _napauta(KEY_TAB)
	_ok(not main._journal.visible and not get_tree().paused, "toinen napautus sulkee repun")
	await _napauta(KEY_I)
	_ok(main._journal.visible, "I avaa repun")
	_nappain(KEY_TAB, true)
	await _aika(260)
	_ok(not main._journal.visible and not py.auki, "repun päällä Tab sulkee repun eikä avaa pyörää")
	_nappain(KEY_TAB, false)
	await _ruutua(4)
	_ok(not main._journal.visible and not py.auki, "Tabin päästö ei tee repun jälkeen mitään")

	# Pito, hidastus ja kamera: hiiri kääntää pyörää eikä kameraa.
	await _hiiri(Vector2(30, 0))
	var yaw: float = CamCtl.yaw
	await _avaa()
	_ok(is_equal_approx(Engine.time_scale, py.HIDASTUS), "peli hidastuu (%.2f)" % Engine.time_scale)
	await _aika(200)
	await _kuva("1_tyhja")
	_ok(py.valittu == -1, "avattaessa mitään ei ole valittu")
	for i in 8:
		py._liike = Vector2.ZERO
		py._osoita(Vector2.ZERO)
		await _hiiri(_suunta(i))
		_ok(py.valittu == i, "suunta %d = %s" % [i, py.KOHDAT[i][1]])
		await _aika(160)
		await _kuva("2_%d" % i)
	_ok(is_equal_approx(CamCtl.yaw, yaw), "kamera pysyy paikallaan pyörän aikana")
	# Peruutus keskeltä
	await _hiiri(-_suunta(7))
	_ok(py.valittu == -1, "takaisin keskelle peruu valinnan (%d)" % py.valittu)
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(not py.auki and not main._item_menu.is_open() and not main._journal.visible and not main._paper.visible, "päästö keskellä ei valitse mitään")
	# Peruutus Esc:llä: ei valintaa eikä taukovalikkoa, ja uusi pito vasta uudesta painalluksesta.
	await _avaa()
	await _hiiri(_suunta(0))
	await _napauta(KEY_ESCAPE)
	_ok(not py.auki and not main.menu.visible and not get_tree().paused, "Esc sulkee pyörän eikä avaa taukovalikkoa")
	await _aika(300)
	_ok(not py.auki, "pyörä ei aukea uudestaan samasta painalluksesta")
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(not main._paper.visible and is_equal_approx(Engine.time_scale, 1.0), "Esc:n jälkeen päästö ei valitse")
	# Ikkunan vaihto
	await _avaa()
	await _hiiri(_suunta(0))
	py.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ruutua(3)
	_ok(not py.auki and not main._paper.visible, "fokuksen menetys sulkee valitsematta")
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(not main._journal.visible, "fokuksen jälkeen päästö ei avaa reppua")
	# Hiiren napit eivät laukaise toimintoja pyörän alla
	await _avaa()
	await _hiirinappi(MOUSE_BUTTON_LEFT)
	_ok(not Input.is_action_pressed("interact"), "hiiren vasen ei laukaise toimintoa pyörän alla")
	await _hiirinappi(MOUSE_BUTTON_LEFT, false)
	_nappain(KEY_TAB, false)
	await _ruutua(5)

	# Klikkaus valitsee heti, ja Tabin päästö sen jälkeen ei tee mitään
	await _avaa()
	await _hiiri(_suunta(0))
	await _hiirinappi(MOUSE_BUTTON_LEFT)
	await _ruutua(4)
	_ok(not py.auki and main._paper.visible and not Input.is_action_pressed("interact"), "klikkaus valitsee kartan")
	await _hiirinappi(MOUSE_BUTTON_LEFT, false)
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main._paper.visible and not main._journal.visible, "päästö klikkauksen jälkeen ei tee mitään")
	await _sulje_kaikki()

	# Kahdeksan valintaa
	await _valitse(0)
	_ok(main._paper.visible, "Kartta aukeaa")
	await _sulje_kaikki()
	await _valitse(1)
	_ok(main._journal.visible and main._journal._tab == "reppu", "Reppu aukeaa")
	await _sulje_kaikki()
	await _valitse(2)
	_ok(main._journal.visible and main._journal._tab != "reppu", "Päiväkirja aukeaa (%s)" % main._journal._tab)
	await _sulje_kaikki()
	main._msg.text = ""
	await _valitse(3)
	_ok(main._msg.text.begins_with("Vinkki"), "Vinkki näkyy: %s" % main._msg.text)
	await _valitse(4)
	_ok(not main._matkaopas.visible, "puuttuvaa matkaopasta ei voi valita")
	main.tilat.firsts.append("matkaopas")
	await _valitse(4)
	_ok(main._matkaopas.visible, "Matkaopas aukeaa, kun sen on saanut")
	await _sulje_kaikki()
	await _valitse(5)
	_ok(not main.phone.on, "puuttuvaa puhelinta ei voi valita")
	main.phone.found = true
	await _valitse(5)
	_ok(main.phone.on, "Puhelin soi")
	await _valitse(5)
	_ok(not main.phone.on, "Puhelin taskuun")
	await _valitse(6)
	_ok(main.headphones.on, "Walkman soi: %s" % main.headphones.title)
	await _valitse(6)
	_ok(not main.headphones.on, "Walkman seis")
	main.food["pulla"] = 1
	await _valitse(7)
	_ok(main._item_menu.is_open() and main._menu_mode == "eat", "Syö avaa eväsvalikon")
	_nappain(KEY_TAB, true)
	await _aika(260)
	_ok(not py.auki, "pyörä ei aukea eväsvalikon päälle")
	_nappain(KEY_TAB, false)
	await _ruutua(4)
	await _sulje_kaikki()
	if main._item_menu.is_open():
		await _napauta(KEY_Q)
	_ok(not main._item_menu.is_open() and main._active_walker().controls_enabled, "eväsvalikon jälkeen hahmo on vapaa")

	# Rulla: kasetti ja voimakkuus
	await _valitse(6)
	var eka: String = main.headphones.title
	await _avaa()
	await _hiiri(_suunta(6))
	await _hiirinappi(MOUSE_BUTTON_WHEEL_DOWN)
	var nimi: String = py._tieto(6).trim_prefix("♫ ")
	_ok(nimi != eka and main.headphones.title == eka, "uusi nimi näkyy heti, biisi vaihtuu vasta rullan pysähdyttyä")
	await _aika(320)
	_ok(main.headphones.title == nimi, "biisi vaihtui näytettyyn")
	var toka: String = main.headphones.title
	_ok(toka != eka and main.headphones.on, "rulla alas vaihtaa kasetin: %s -> %s" % [eka, toka])
	await _aika(150)
	await _kuva("3_walkman_soi")
	await _hiirinappi(MOUSE_BUTTON_WHEEL_UP)
	await _aika(320)
	_ok(main.headphones.title == eka, "rulla ylös palaa edelliseen")
	for i in 3:
		await _hiirinappi(MOUSE_BUTTON_WHEEL_DOWN)
	nimi = py._tieto(6).trim_prefix("♫ ")
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main.headphones.on and main.headphones.title == nimi and nimi != eka, "kolme pykälää ja päästö: kasetti vaihtuu ja jää soimaan (%s)" % nimi)
	await _valitse(6)
	_ok(not main.headphones.on, "ilman rullausta päästö sammuttaa")
	await _valitse(5)
	var v0: int = main.phone.volume
	await _avaa()
	await _hiiri(_suunta(5))
	await _hiirinappi(MOUSE_BUTTON_WHEEL_UP)
	_ok(main.phone.volume == mini(v0 + 1, 3), "rulla ylös: puhelin kovemmalle (%d -> %d)" % [v0, main.phone.volume])
	for i in 5:
		await _hiirinappi(MOUSE_BUTTON_WHEEL_DOWN)
	_ok(main.phone.volume == 0, "rulla alas pysähtyy hiljaisimpaan")
	await _aika(150)
	await _kuva("3_puhelin_soi")
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main.phone.on, "voimakkuuden jälkeen puhelin soi edelleen")
	await _valitse(5)

	# Kävely jatkuu hidastettuna
	var w: Node3D = main._active_walker()
	print("PYORA kävelijä %s paikassa %s, lattialla %s" % [w.name, w.global_position, w.is_on_floor()])
	var mitat := []
	for hidas in [false, true]:
		_nappain(KEY_W, true)
		await _aika(500)
		if hidas:
			await _avaa()
		var p0 := w.global_position
		await _aika(700)
		mitat.append(Vector2(w.global_position.x - p0.x, w.global_position.z - p0.z).length())
		print("PYORA kävely: pudotus %.2f m, nopeus %s" % [p0.y - w.global_position.y, w.velocity])
		if hidas:
			await _kuva("4_kavellessa")
			_nappain(KEY_TAB, false)
		_nappain(KEY_W, false)
		await _ruutua(6)
	print("PYORA kävely 0,7 s: normaali %.2f m, pyörä auki %.2f m" % mitat)
	_ok(mitat[1] < mitat[0] * 0.5, "kävely hidastuu pyörän ajaksi")

	# Mopo
	main._start_mopo(false)
	for i in 400:
		if main._in_vaala and main.pyora_ok() and main.player == main.mopo_trip.mopo:
			break
		await get_tree().process_frame
	_ok(main._in_vaala and main.pyora_ok(), "mopolla pyörän saa auki (%s)" % _ehdot())
	_nappain(KEY_W, true)
	await _aika(2500)
	await _avaa()
	await _hiiri(_suunta(6))
	var nopeus: float = main.player.speed
	await _aika(200)
	await _kuva("5_mopolla")
	_ok(nopeus > 1.0, "mopo on liikkeessä (%.1f m/s)" % nopeus)
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main.headphones.on, "Walkman soimaan ajossa")
	_nappain(KEY_W, false)
	await _valitse(6)

	# Sisätila: kursori on vapaana, pyörä lukitsee hiiren ja palauttaa sen.
	main.mopo_trip.stop()
	main._mopo_end_quiet()
	main.walker_out.global_position = main.mokki.porch_pos(0.4)
	await _ruutua(20)
	main._enter_mokki()
	for i in 600:
		if main.state == "in_mokki" and main.pyora_ok() and main._active_walker().controls_enabled:
			break
		await get_tree().process_frame
	_ok(main.state == "in_mokki" and main.pyora_ok(), "sisällä pyörän saa auki (%s)" % _ehdot())
	await _avaa()
	await _hiiri(_suunta(2))
	await _aika(200)
	if DisplayServer.get_name() != "headless":
		print("PYORA hiiri sisällä pyörän aikana: tila %d, ikkunan fokus %s" % [Input.mouse_mode, DisplayServer.window_is_focused()])
	await _kuva("6_sisalla")
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main._journal.visible and main._journal._tab != "reppu", "päiväkirja aukeaa sisällä")
	await _sulje_kaikki()
	await _ruutua(3)
	_ok(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "kursori on taas vapaana")

	# Näppäimen vaihto ja vanhat tallennetut näppäimet
	var ennen: Dictionary = Settings.values.keys.duplicate(true)
	var rivi := -1
	var reppu := -1
	for r in Settings.KEY_ROWS.size():
		if "wheel" in Settings.KEY_ROWS[r][0]:
			rivi = r
		if "inventory" in Settings.KEY_ROWS[r][0]:
			reppu = r
	Settings.bind_key(rivi, 0, KEY_X)
	await _valitse(0, KEY_X)
	_ok(main._paper.visible, "pyörä toimii vaihdetulla näppäimellä X")
	await _sulje_kaikki()
	await _napauta(KEY_TAB)
	_ok(not py.auki and not main._journal.visible, "Tab ei tee mitään, kun pyörä on siirretty")
	Settings.values.keys = {"inventory": [KEY_I, KEY_TAB, 0], "map": [KEY_M, 0, 0]}
	Settings._siirra_tab()
	Settings.apply_keys()
	_ok(Settings.keys_of(rivi)[0] == KEY_TAB and Settings.keys_of(reppu) == [KEY_I, 0, 0], "vanha tallennus: Tab siirtyy repulta pyörälle (%s, %s)" % [
		Settings.keys_of(rivi), Settings.keys_of(reppu)])
	await _napauta(KEY_TAB)
	_ok(main._journal.visible, "vanhan tallennuksen jälkeen Tab avaa repun")
	await _sulje_kaikki()
	Settings.values.keys = {"inventory": [KEY_I, 0, 0], "map": [KEY_TAB, 0, 0]}
	Settings._siirra_tab()
	Settings.apply_keys()
	_ok(Settings.keys_of(rivi)[0] == 0, "vanha tallennus: muulle annettu Tab jää sille")
	await _napauta(KEY_TAB)
	_ok(main._paper.visible and not py.auki, "itse valittu Tab = kartta toimii")
	await _sulje_kaikki()
	Settings.values.keys = ennen
	Settings.apply_keys()
	Settings.save()
	print("PYORA valmis, vikoja %d" % vikoja)


## Kaisuan traktori ja Kajaani: pyörä aukeaa, hidastaa ja kytkee Walkmanin (`scene mokkipyora_paikat`).
func paikat() -> void:
	py = main._pyora
	main._testi_hud = true
	main._hud.visible = true
	var kk: Node3D = main.mokki.kaisua
	kk.tila.talked = true  # koneisiin pääsee vasta, kun isännälle on juteltu (kaisua.gd)
	main.walker_out.global_position = kk.traktori.to_global(Vector3(-1.3, 0.3, 0.3))
	for i in 900:  # alku ohi, hahmo maassa ja vihje näkyvissä
		if main.pyora_ok() and main.walker_out.controls_enabled and main._hint.text.contains("[F]"):
			break
		await get_tree().process_frame
	print("PYORA traktorin vieressä %.1f m, vihje '%s'" % [main.walker_out.global_position.distance_to(kk.traktori.global_position), main._hint.text.strip_edges()])
	await _napauta(KEY_F)
	await _ruutua(10)
	_ok(main.player == kk.traktori, "Kaisuan traktorin kyytiin F:llä (ohjaa: %s)" % main.player.name)
	_nappain(KEY_W, true)
	await _aika(1500)
	await _paikka("Kaisuan traktorissa")
	_nappain(KEY_W, false)
	for i in 900:  # F pysäyttää pois vasta, kun traktori on pysähtynyt
		if absf(kk.traktori.speed) < 0.3:
			break
		await get_tree().process_frame
	await _napauta(KEY_F)
	await _ruutua(10)
	_ok(main.player == main.walker_out, "traktorista pois (nopeus %.1f)" % kk.traktori.speed)
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	# Heti tulon jälkeen ladataan vielä (sekuntien ruutuja): 30 peräkkäistä nopeaa ruutua, joilla pyörän saa auki.
	var n := 0
	var t := Time.get_ticks_msec()
	for i in 3000:
		await get_tree().process_frame
		var nyt := Time.get_ticks_msec()
		n = n + 1 if nyt - t < 100 and main.state == "in_kajaani" and main.pyora_ok() and main._active_walker().controls_enabled else 0
		t = nyt
		if n >= 30:
			break
	print("PYORA Kajaanissa tasaisia ruutuja %d (%s)" % [n, _ehdot()])
	await _paikka("Kajaanissa")
	print("PYORA valmis, vikoja %d" % vikoja)


func _paikka(missa: String) -> void:
	_ok(main.pyora_ok(), "pyörän saa auki %s (%s)" % [missa, _ehdot()])
	main.headphones.found = true
	var soi: bool = main.headphones.on
	await _avaa()
	_ok(py.auki and is_equal_approx(Engine.time_scale, py.HIDASTUS), "peli hidastuu %s (%.2f)" % [missa, Engine.time_scale])
	await _hiiri(_suunta(6))
	_nappain(KEY_TAB, false)
	await _ruutua(5)
	_ok(main.headphones.on != soi, "Walkman vaihtui pyörästä %s" % missa)
	_ok(not py.auki and is_equal_approx(Engine.time_scale, 1.0), "nopeus palaa %s" % missa)
