extends Node
## Yhteinen syötekerros (scripts/syote.gd) oikeilla tapahtumilla: vaihdettavat näppäimet, rulla näppäimillä ja ohjauslevyllä, tauko ikkunan
## vaihtuessa ja peliohjain. Ajo: aja.sh scene mokkisyote [--osa=asetukset|ohjain]. Ikkunassa (ilman --headless) myös kuvat.
## Ohjain on synteettinen: InputEventJoypadButton ja InputEventJoypadMotion kuten oikeasta laitteesta.

const HintBar := preload("res://scripts/hint_bar.gd")
const Nappain := preload("res://scripts/nappain.gd")
const Ohjerivi := preload("res://tools/testit/ohjerivi.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Mokki := preload("res://scripts/mokki.gd")

var main: Node
var shot_dir := ""
var vikoja := 0
var ikkuna := DisplayServer.get_name() != "headless"
var _tapahtumat: Array = []


func _ok(cond: bool, t: String) -> void:
	print(("SY OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_tapahtumat.append(event.button_index)


func _nappain(k: Key, alas: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.pressed = alas
	Input.parse_input_event(ev)


func _painallus(k: Key) -> void:
	_nappain(k, true)
	await _ruudut(2)
	_nappain(k, false)
	await _ruudut(2)


func _ohjain(b: int, alas: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b as JoyButton
	ev.pressed = alas
	ev.device = 0
	Input.parse_input_event(ev)


func _ohjain_painallus(b: int) -> void:
	_ohjain(b, true)
	await _ruudut(2)
	_ohjain(b, false)
	await _ruudut(2)


func _akseli(a: int, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = a as JoyAxis
	ev.axis_value = v
	ev.device = 0
	Input.parse_input_event(ev)


func _sekunti(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _kuva(nimi: String) -> void:
	if ikkuna and shot_dir != "":
		await Ruutu.kuva(self, shot_dir.path_join("syote_%s.png" % nimi))


func _rivi(a: String) -> int:
	return Settings.rivi(a)


func run(osa := "") -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # tapahtumat luetaan myös tauolla (vihko, valikko)
	main._testi_hud = true
	main._hud.visible = true
	for i in 600:
		if main.state == "ulkona" and not main.cutscene.busy:
			break
		await get_tree().process_frame
	var vanhat: Dictionary = Settings.values.duplicate(true)
	Settings.values.keys = {}
	Settings.values.pad = {}
	Settings.apply()
	Settings.apply_keys()
	if osa in ["", "asetukset"]:
		await _asetukset()
	if osa in ["", "ohjain"]:
		await _peliohjain()
	Settings.values = vanhat
	Settings.apply()
	Settings.apply_keys()
	Settings.save()
	print("TESTI %s syöte: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])


# --- Näppäimet, rulla ja tauko -------------------------------------------------------------------------------------------------

func _asetukset() -> void:
	# Tauko omasta näppäimestä
	await _painallus(KEY_ESCAPE)
	_ok(main.menu.visible and main.menu._mode == "pause", "Esc avaa tauon")
	await _painallus(KEY_ESCAPE)
	_ok(not main.menu.visible, "Esc sulkee tauon")
	Settings.bind_key(_rivi("pause"), 0, KEY_F10)
	await _painallus(KEY_ESCAPE)
	_ok(not main.menu.visible, "vaihdettu: Esc ei enää avaa")
	await _painallus(KEY_F10)
	_ok(main.menu.visible, "vaihdettu: F10 avaa tauon")
	await _painallus(KEY_ESCAPE)
	_ok(not main.menu.visible, "valikon Esc sulkee aina")
	Settings.bind_key(_rivi("pause"), 0, 0)
	_ok(Settings.action_key("pause") == "Esc", "tyhjennetty tauko näkyy Escinä")
	await _painallus(KEY_ESCAPE)
	_ok(main.menu.visible, "tyhjennetty: Esc avaa silti")
	await _painallus(KEY_ESCAPE)
	# Ikkunat sulkeutuvat vaihdetulla näppäimellä
	Settings.bind_key(_rivi("pause"), 0, KEY_F10)
	for kohta: Array in [["_paper", KEY_M, "kartta"], ["_journal", KEY_O, "vihko"]]:
		await _painallus(kohta[1])
		var auki: bool = main.get(kohta[0]).visible
		await _ruudut(3)
		await _painallus(KEY_F10)
		_ok(auki and not main.get(kohta[0]).visible and not main.menu.visible, "%s: F10 sulkee eikä avaa taukoa" % kohta[2])
	Settings.bind_key(_rivi("pause"), 0, KEY_ESCAPE)
	# Vihkon sivut vaihdettavilla numeroilla
	Settings.bind_key(_rivi("num1"), 0, KEY_7)
	await _painallus(KEY_O)
	main._journal._set_tab(main._journal.TABS[1][0])
	await _ruudut(2)
	await _painallus(KEY_1)
	var i1: int = main._journal._tab_index()
	await _painallus(KEY_7)
	_ok(i1 == 1 and main._journal._tab_index() == 0, "vihkon sivu 1 omasta näppäimestä (7), 1 ei enää tee mitään")
	# Rulla näppäimillä: tapahtumina ja laskurina
	_tapahtumat.clear()
	_nappain(KEY_X, true)
	await _ruudut(1)
	_nappain(KEY_X, false)
	await _ruudut(3)
	_ok(_tapahtumat == [MOUSE_BUTTON_WHEEL_UP], "X = rulla ylös kerran %s" % [_tapahtumat])
	_tapahtumat.clear()
	_nappain(KEY_Z, true)
	await _sekunti(0.85)
	_nappain(KEY_Z, false)
	await _ruudut(3)
	_ok(_tapahtumat.size() >= 3 and _tapahtumat.size() <= 7 and _tapahtumat.all(func(b: int) -> bool: return b == MOUSE_BUTTON_WHEEL_DOWN),
		"Z pohjassa 0,85 s = rulla alas toistuvasti (%d)" % _tapahtumat.size())
	# Ohjauslevyn vieritys: pienet siirrot kertyvät pykäläksi
	_tapahtumat.clear()
	main._journal.toggle()
	await _ruudut(3)
	for i in 5:
		var p := InputEventPanGesture.new()
		p.delta = Vector2(0, 0.45)
		p.position = get_viewport().get_visible_rect().size / 2.0
		Input.parse_input_event(p)
	await _ruudut(4)
	_ok(_tapahtumat == [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN], "ohjauslevy: 5 × 0,45 = 2 pykälää alas %s" % [_tapahtumat])
	_tapahtumat.clear()
	await _painallus(KEY_X)
	_ok(_tapahtumat.is_empty(), "kävellessä X ei pyöritä rullaa")
	# Ikkunan vaihto
	Syote.testi_fokus = true
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ruudut(2)
	_ok(main.menu.visible and get_tree().paused, "ikkunan vaihto: peli tauolle")
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	await _ruudut(2)
	_ok(main.menu.visible, "paluu: tauko pysyy, kunnes pelaaja jatkaa")
	await _painallus(KEY_ESCAPE)
	Settings.values.pause_focus = false
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ruudut(2)
	_ok(not main.menu.visible, "asetus pois: ikkunan vaihto ei pysäytä")
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	Settings.values.pause_focus = true
	Syote.testi_fokus = false
	# Vanha tallennus: uudet rivit saavat oletuksen vain vapaaseen näppäimeen
	var k := {}
	for r in Settings.KEY_ROWS.size():
		if not Settings.KEY_ROWS[r][0][0] in ["scroll_up", "scroll_down", "pause", "num1", "num2", "num3", "num4", "num5", "num6", "num7"]:
			k[Settings.KEY_ROWS[r][0][0]] = Settings.keys_of(r)
	k["eat"] = [KEY_Z, 0, 0]
	k["phone"] = [KEY_1, 0, 0]
	Settings.values.keys = k
	Settings._siirra_lisarivit()
	_ok(Settings.keys_of(_rivi("scroll_up"))[0] == KEY_X and Settings.keys_of(_rivi("scroll_down"))[0] == 0 and Settings.keys_of(_rivi("num1"))[0] == 0 \
		and Settings.keys_of(_rivi("num2"))[0] == KEY_2 and Settings.keys_of(_rivi("pause"))[0] == KEY_ESCAPE \
		and Settings.keys_of(_rivi("eat"))[0] == KEY_Z, "vanha tallennus: pelaajan Z ja 1 säilyvät, muut saavat oletuksen")
	Settings.values.keys = {}
	Settings.apply_keys()
	# Hiiren napit vaihdettavissa myös peleissä, jotka lukevat ne itse
	_ok(Settings.hiiren("interact") == MOUSE_BUTTON_LEFT and Settings.hiiren("jump") == MOUSE_BUTTON_RIGHT, "hiiren oletusnapit")
	Settings.bind_key(_rivi("interact"), 2, Settings.MOUSE_BASE + MOUSE_BUTTON_RIGHT)
	Settings.bind_key(_rivi("jump"), 2, Settings.MOUSE_BASE + MOUSE_BUTTON_LEFT)
	_ok(Settings.hiiren("interact") == MOUSE_BUTTON_RIGHT and Settings.hiiren("jump") == MOUSE_BUTTON_LEFT \
		and Settings.cap("interact", "Hiiri vasen") == "[Hiiri oikea / E]", "vaihdetut napit peleissä ja ohjeissa: %s" % Settings.cap("interact", "Hiiri vasen"))
	Settings.reset_keys()
	# Asetusten kuvat
	main.menu.open_pause()
	main.menu._settings("sub_pause")
	await _ruudut(3)
	for i in main.menu._tabs.get_tab_count():
		if main.menu._tabs.get_tab_title(i) in ["Ohjaus", "Näppäimet", "Peliohjain"]:
			main.menu._tabs.current_tab = i
			await _ruudut(4)
			await _kuva("asetukset_%s" % main.menu._tabs.get_tab_title(i).to_lower().replace("ä", "a"))
	main.menu.close()
	await _ruudut(3)


# --- Peliohjain ----------------------------------------------------------------------------------------------------------------

func _peliohjain() -> void:
	var w: Node3D = main._active_walker()
	w.global_position = main.mokki.gpos(Mokki.PINGIS_LOCAL + Vector3(-2.0, 0.4, 2.0))  # avoin piha
	await _sekunti(0.8)
	var k := HintBar.new()
	k.compact = true
	k.centered = true
	add_child(k)
	_ok(not Syote.ohjain, "alussa näppäimistö")
	k.set_text("%s ammu   %s lopeta   %s kartta   [A/D] sivulle" % [Settings.cap("interact", "Hiiri vasen"), Lopetus.cap(), Settings.cap("map")])
	await _ruudut(3)
	_ok("<Hiiri vasen>" in Ohjerivi.osat(k._rows), "näppäimistöllä hiiren kuva")
	# Kävely: tatti on analoginen ja kamera kääntyy oikeasta tatista
	var alku := w.global_position
	_akseli(JOY_AXIS_LEFT_Y, -1.0)
	await _sekunti(0.8)
	var v := Input.get_action_strength("forward")
	_akseli(JOY_AXIS_LEFT_Y, -0.5)
	await _ruudut(3)
	var puoli := Input.get_action_strength("forward")
	_akseli(JOY_AXIS_LEFT_Y, 0.0)
	await _ruudut(3)
	_ok(w.global_position.distance_to(alku) > 0.5, "vasen tatti kävelee (%.2f m)" % w.global_position.distance_to(alku))
	_ok(v > 0.95 and puoli > 0.2 and puoli < 0.6 and not Input.is_action_pressed("forward"), "tatti on analoginen: %.2f ja %.2f, vapautuu" % [v, puoli])
	_ok(Syote.ohjain, "ohjain tunnistettu")
	await _ruudut(3)
	var o := Ohjerivi.osat(k._rows)
	_ok("<(A)>" in o and "<(+↑)>" in o and "<(LS↔)>" in o and not "<Hiiri vasen>" in o, "ohjeissa ohjaimen napit %s" % [o])
	var yaw := CamCtl.yaw
	_akseli(JOY_AXIS_RIGHT_X, 1.0)
	await _sekunti(0.3)
	_akseli(JOY_AXIS_RIGHT_X, 0.0)
	_ok(not ikkuna or absf(CamCtl.yaw - yaw) > 0.2, "oikea tatti kääntää kameraa (%.2f rad, vain ikkunassa)" % absf(CamCtl.yaw - yaw))
	# Juoksu päällä, kunnes tatti päästetään
	_akseli(JOY_AXIS_LEFT_Y, -1.0)
	await _ohjain_painallus(JOY_BUTTON_LEFT_STICK)
	await _ruudut(3)
	var juoksi := Input.is_action_pressed("sprint")
	_akseli(JOY_AXIS_LEFT_Y, 0.0)
	await _ruudut(4)
	_ok(juoksi and not Input.is_action_pressed("sprint"), "L3: juoksu päälle, pysähdys lopettaa")
	# Menu, lista ja B
	await _ohjain_painallus(JOY_BUTTON_START)
	_ok(main.menu.visible and Syote.tila() == "lista", "Menu avaa tauon")
	await _ruudut(3)
	await _kuva("ohjain_tauko")
	var nyt: Control = get_viewport().gui_get_focus_owner()
	await _ohjain_painallus(JOY_BUTTON_DPAD_DOWN)
	var uusi: Control = get_viewport().gui_get_focus_owner()
	_ok(uusi != null and uusi != nyt, "ristiohjain siirtää valintaa")
	_akseli(JOY_AXIS_LEFT_Y, 1.0)
	await _ruudut(3)
	_akseli(JOY_AXIS_LEFT_Y, 0.0)
	await _ruudut(3)
	_ok(get_viewport().gui_get_focus_owner() != uusi, "tatti siirtää valintaa")
	await _ohjain_painallus(JOY_BUTTON_B)
	_ok(not main.menu.visible, "B sulkee tauon")
	# Kartta ja vihko
	await _ohjain_painallus(JOY_BUTTON_DPAD_UP)
	_ok(main._paper.visible, "ristiohjain ylös avaa kartan")
	await _ruudut(3)
	var z: float = main._paper._vzoom
	_akseli(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _sekunti(0.3)
	_akseli(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _ruudut(2)
	_ok(main._paper._vzoom > z, "RT suurentaa karttaa (%.2f -> %.2f)" % [z, main._paper._vzoom])
	await _kuva("ohjain_kartta")
	await _ohjain_painallus(JOY_BUTTON_B)
	_ok(not main._paper.visible and not main.menu.visible, "B sulkee kartan")
	# Valintapyörä: napautus = reppu, pito ja tatti = valinta
	if Engine.get_frames_per_second() < 15.0:  # kuva-ajo ilman näytönohjainta: kaksi ruutua on jo pidempi kuin napautus (0,18 s)
		print("SY ohitettu: LB napautus (%d kuvaa/s)" % Engine.get_frames_per_second())
		Input.action_press("inventory")
		await _ruudut(2)
		Input.action_release("inventory")
	else:
		await _ohjain_painallus(JOY_BUTTON_LEFT_SHOULDER)
	await _ruudut(4)
	_ok(main._journal.visible, "LB napautus avaa repun")
	var valilehti: int = main._journal._tab_index()
	await _ohjain_painallus(JOY_BUTTON_LEFT_SHOULDER if valilehti > 0 else JOY_BUTTON_RIGHT_SHOULDER)
	_ok(main._journal._tab_index() != valilehti, "LB/RB vaihtaa vihkon välilehteä")
	await _ohjain_painallus(JOY_BUTTON_B)
	_ok(not main._journal.visible, "B sulkee vihkon")
	_ohjain(JOY_BUTTON_LEFT_SHOULDER, true)
	await _sekunti(0.4)
	_ok(main._pyora.auki, "LB pohjassa: valintapyörä")
	_akseli(JOY_AXIS_RIGHT_Y, -1.0)
	await _ruudut(4)
	_ok(main._pyora.valittu == 0, "oikea tatti ylös osoittaa kartan (%d)" % main._pyora.valittu)
	await _kuva("ohjain_pyora")
	_akseli(JOY_AXIS_RIGHT_Y, 0.0)
	_ohjain(JOY_BUTTON_LEFT_SHOULDER, false)
	await _ruudut(6)
	_ok(main._paper.visible, "LB ylös valitsee kartan")
	await _ohjain_painallus(JOY_BUTTON_B)
	# Roolin vaihto vaihtaa kaksi keskenään
	var oli := Syote.aseta("paa", JOY_BUTTON_B)
	_ok(oli != "" and Syote.nappi("paa") == JOY_BUTTON_B and Syote.nappi("takaisin") == JOY_BUTTON_A, "A ja B vaihtavat paikkaa")
	Settings.set_v("pad", {})
	# Hyppy jalan
	await _sekunti(0.4)
	var y0 := w.global_position.y
	var huippu := y0
	_ohjain(JOY_BUTTON_RIGHT_SHOULDER, true)
	for i in 30:
		await get_tree().process_frame
		huippu = maxf(huippu, w.global_position.y)
	_ohjain(JOY_BUTTON_RIGHT_SHOULDER, false)
	_ok(huippu > y0 + 0.1, "RB hyppää (%.2f m)" % (huippu - y0))
	# Lopetus: B pohjassa minipelissä
	add_to_group("minipeli")
	await _ruudut(2)
	_ohjain(JOY_BUTTON_B, true)
	var loppui := false
	for i in 120:
		await get_tree().process_frame
		loppui = loppui or Lopetus.pyydetty(true)
	_ohjain(JOY_BUTTON_B, false)
	_ok(loppui, "minipelissä B pohjassa lopettaa")
	_ok("<(B)>" in Ohjerivi.osat(k._rows), "lopetuksen ohje on B %s" % [Ohjerivi.osat(k._rows)])
	_akseli(JOY_AXIS_LEFT_X, 0.3)
	await _ruudut(2)
	var pieni := Input.is_action_pressed("right")
	_akseli(JOY_AXIS_LEFT_X, 0.9)
	await _ruudut(1)
	_akseli(JOY_AXIS_LEFT_Y, 0.3)
	await _ruudut(2)
	_ok(not pieni and Input.is_action_pressed("right") and not Input.is_action_pressed("back"), "minipelissä tatti on suuntanäppäin: pieni liike ei paina")
	_akseli(JOY_AXIS_LEFT_X, 0.0)
	_akseli(JOY_AXIS_LEFT_Y, 0.0)
	await _ruudut(2)
	remove_from_group("minipeli")
	# Liipaisin on hiiren nappi, ja napit vapautuvat ikkunan vaihtuessa
	await _ruudut(2)
	_akseli(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _ruudut(2)
	var hiiri := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _ruudut(2)
	_ok(hiiri and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), "RT = hiiren vasen, ikkunan vaihto vapauttaa sen")
	Syote._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	_akseli(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	# PlayStation- ja Nintendo-merkit, kuvagalleria
	Syote.merkki = "ps"
	_ok(Syote.toiminnon_nappi("interact") == "(Risti)", "PlayStation: Risti")
	Syote.merkki = "nintendo"
	_ok(Syote.toiminnon_nappi("interact") == "(B)", "Nintendo: alin nappi on B")
	Syote.merkki = "xbox"
	if ikkuna:
		await _galleria()
	# Takaisin näppäimistölle
	await _painallus(KEY_F9)
	_ok(not Syote.ohjain, "näppäimen painallus palauttaa näppäinohjeet")
	await _ruudut(3)
	_ok("<Hiiri vasen>" in Ohjerivi.osat(k._rows) or "E" in Ohjerivi.osat(k._rows), "ohjeet takaisin %s" % [Ohjerivi.osat(k._rows)])
	k.queue_free()


func _galleria() -> void:
	var v := VBoxContainer.new()
	v.position = Vector2(60, 130)
	v.add_theme_constant_override("separation", 14)
	var tausta := ColorRect.new()
	tausta.color = Color(0.07, 0.07, 0.09)
	tausta.position = Vector2(40, 110)
	tausta.size = Vector2(1150, 330)
	add_child(tausta)
	add_child(v)
	for rivi: Array in [["A", "B", "X", "Y", "LB", "RB", "LT", "RT", "L3", "R3", "View", "Menu"], ["Risti", "Ympyrä", "Neliö", "Kolmio", "L1", "R2", "Create", "Options"],
			["LS", "LS↔", "LS↕", "RS", "RS↔", "RS↕", "+↑", "+↓", "+←", "+→", "+↔", "+↕"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		for n: String in rivi:
			h.add_child(Nappain.ohjaimen_nappi("(%s)" % n, 64.0))
		v.add_child(h)
	await _ruudut(3)
	await _kuva("ohjain_napit")
	tausta.queue_free()
	v.queue_free()
