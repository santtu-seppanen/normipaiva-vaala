extends Node3D
## Minipelien hiiri, rulla, näppäintähtäys ja peliohjain oikeilla tapahtumilla ilman maailmaa (docs/ohjaus.md "Minipelit"): jokainen teko
## painetaan, ja pelin oman muuttujan pitää muuttua. Hiirellä tähtääminen vaatii kaapatun hiiren, joten aja ikkunassa:
## aja.sh --ei-kuvia tscn tools/testit/pelisyote.tscn --nopea [--peli=sotku,hunt]. Ilman --nopea ja --ei-kuvia myös kuvat.

const Vehicles := preload("res://scripts/vehicles.gd")
const Maali := preload("res://scripts/horizon_maali.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const Kone := preload("res://scripts/potti_kone.gd")

const GolfRata := preload("res://scripts/golf_rata.gd")
const GolfPuhe := preload("res://scripts/porukka_golf_puhe.gd")
const Perhotarvikkeet := preload("res://scripts/perhotarvikkeet.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Kamppa := preload("res://scripts/kamppa_interior.gd")

var vikoja := 0
var ikkuna := DisplayServer.get_name() != "headless"
var _nimi := ""
var _ulos := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var vain: PackedStringArray = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			vain = a.trim_prefix("--peli=").split(",")
		elif a == "--nopea":
			RenderingServer.render_loop_enabled = false
		elif not a.begins_with("--") and _ulos == "":
			_ulos = a
	DirAccess.make_dir_recursive_absolute(_ulos)
	Settings.set_v("pause_focus", false)
	for n: String in ["sotku", "kipina", "kirjastoauto", "vaalihuone", "torimyynti", "kajaus", "megamanta", "penkkarit", "spray", "rk_ammunta", "mm_radio",
			"ronttonen", "hunt", "darts", "pingis", "hedelmapeli", "fight", "golf", "turnajaiset", "perhonsidonta", "tuparit", "horizon_maalaus"]:
		if not vain.is_empty() and not n in vain:
			continue
		_nimi = n
		var g: Node = load("res://scripts/%s.gd" % (n if n == "fight" else n + "_game")).new()
		if n == "fight":
			g.ohjeet_testissa = true
		elif n == "hedelmapeli":
			g.kone = Kone.rakenna(self)
			g.money = 50.0
		elif n == "torimyynti":
			g.stock = {"puolukka": 20}
		elif n == "golf":
			g.rata = await _golfrata()
			g.pelaajat = [GolfPuhe.pelaaja("pelaaja")]
			g.kerronta = GolfPuhe.KERRONTA
		elif n == "turnajaiset":
			g.opp = {"nimi": "Testi-Tane", "hattu": "sankko_puuilo", "vari": Color(0.2, 0.45, 0.25), "v": 7.4, "sigma": 0.31, "p_sankko": 0.4, "vaisto": 0.04,
				"look": Mokki.SANTTU_LOOK}
			g.ground = func(_x: float, _z: float) -> float: return 0.0
		elif n == "perhonsidonta":
			var poyta := Node3D.new()
			add_child(poyta)
			g.osat = Perhotarvikkeet.poyta(poyta)
		elif n == "tuparit":
			g.huone = Kamppa.new()
			add_child(g.huone)
			g.huone.ensure_built()
		elif n == "horizon_maalaus":
			g.img = Maali.pohja()
			g.auto = Node3D.new()
			add_child(g.auto)
			g.tex = ImageTexture.create_from_image(g.img)
			Vehicles.horizon(g.auto, Color.WHITE, "MSA-1", Maali.materiaali(g.tex))
		add_child(g)
		await _s(0.6)
		await call("_" + n, g)
		if is_instance_valid(g):
			g.queue_free()
		for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_E, KEY_SPACE, KEY_SHIFT]:
			_nappain(k, false)
		await _ruudut(3)
		CamCtl.need_mouse = false
		CamCtl.free_mouse = false
		Syote.ohjain = false
	print("TESTI %s pelisyote: vikoja %d" % ["OK" if vikoja == 0 else "VIKA", vikoja])
	get_tree().quit(0 if vikoja == 0 else 1)


## Kolme golfreikää tasaisella maalla.
func _golfrata() -> Node3D:
	var r: Node3D = GolfRata.new()
	add_child(r)
	r.setup(GolfRata.NEITTAVA, func(_x: float, _z: float) -> float: return 0.0, func(_x: float, _z: float) -> float: return -50.0,
		func(_p: Vector2) -> bool: return false)
	r.rakenna()
	for k in 5:
		await get_tree().physics_frame
	return r


# --- Apurit -------------------------------------------------------------------------------------------------------------------

func _ok(cond: bool, t: String) -> void:
	print(("PS OK " if cond else "TESTI VIKA ") + _nimi + ": " + t)
	if not cond:
		vikoja += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _s(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func _odota(ehto: Callable, s := 8.0) -> bool:
	var loppu := Time.get_ticks_msec() + int(s * 1000.0)
	while not ehto.call() and Time.get_ticks_msec() < loppu:
		await get_tree().process_frame
	return ehto.call()


## Mittarin arvo ennen tekoa ja sen jälkeen: ok, kun se muuttui.
func _muuttuu(t: String, mitta: Callable, teko: Callable, ruutuja := 4) -> void:
	var ennen: Variant = mitta.call()
	await teko.call()
	await _ruudut(ruutuja)
	var nyt: Variant = mitta.call()
	_ok(nyt != ennen, "%s (%s -> %s)" % [t, ennen, nyt])


func _nappain(k: int, alas: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.keycode = k as Key
	ev.pressed = alas
	Input.parse_input_event(ev)


func _paina(k: int, ruutuja := 2) -> void:
	_nappain(k, true)
	await _ruudut(ruutuja)
	_nappain(k, false)
	await _ruudut(1)


## Näkymän piste ikkunan pikseleiksi (ilman ruutua ikkuna on paljon näkymää pienempi).
func _ikkunaan(p: Vector2) -> Vector2:
	return get_window().get_final_transform() * p


func _hiiri(nappi: int, alas: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = nappi as MouseButton
	ev.pressed = alas
	ev.position = _ikkunaan(Syote.kohta())
	ev.global_position = ev.position
	Input.parse_input_event(ev)


func _klikkaa(nappi := MOUSE_BUTTON_LEFT, ruutuja := 2) -> void:
	_hiiri(nappi, true)
	await _ruudut(ruutuja)
	_hiiri(nappi, false)
	await _ruudut(1)


func _rulla(nappi := MOUSE_BUTTON_WHEEL_UP) -> void:
	_hiiri(nappi, true)
	_hiiri(nappi, false)
	await _ruudut(1)


func _osoita(p: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = _ikkunaan(p)
	ev.global_position = ev.position
	ev.relative = Vector2(1, 1)
	ev.screen_relative = ev.relative
	Input.parse_input_event(ev)
	await _ruudut(2)


func _liikuta(d: Vector2, n := 6) -> void:
	for i in n:
		var ev := InputEventMouseMotion.new()
		ev.relative = d
		ev.screen_relative = d
		ev.position = _ikkunaan(Syote.kohta())
		Input.parse_input_event(ev)
		await _ruudut(1)


func _pad(b: int, alas: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b as JoyButton
	ev.pressed = alas
	ev.device = 0
	Input.parse_input_event(ev)


func _padi(b: int) -> void:
	_pad(b, true)
	await _ruudut(3)
	_pad(b, false)
	await _ruudut(2)


func _tatti(akseli: int, v: float) -> void:
	var ev := InputEventJoypadMotion.new()
	ev.axis = akseli as JoyAxis
	ev.axis_value = v
	ev.device = 0
	Input.parse_input_event(ev)


func _kuva(t: String) -> void:
	if not ikkuna or not RenderingServer.render_loop_enabled:
		return
	await _ruudut(2)
	await Ruutu.piirra(self)
	get_viewport().get_texture().get_image().save_png(_ulos.path_join("ps_%s_%s.png" % [_nimi, t]))
	var oli := Syote.ohjain  # sama hetki ohjaimen ohjeilla
	Syote.ohjain = true
	await _ruudut(3)
	await Ruutu.piirra(self)
	get_viewport().get_texture().get_image().save_png(_ulos.path_join("ps_%s_%s_ohjain.png" % [_nimi, t]))
	Syote.ohjain = oli
	await _ruudut(2)


# --- Pelit -------------------------------------------------------------------------------------------------------------------

func _sotku(g: Node) -> void:
	await _s(0.5)
	var paikka := func(i: int) -> Vector2:
		return g._cam.unproject_position(Vector3(float(g.TUOTTEET[i].x), g.SHOW_Y + 0.04, -0.06))
	await _osoita(paikka.call(3))
	_ok(g._sel == 3, "kursori valitsee tuotteen (%d)" % g._sel)
	await _muuttuu("rulla vaihtaa tuotteen", func() -> Variant: return g._sel, _rulla)
	await _odota(func() -> bool: return not g._me_moving and g._cooldown <= 0.0)
	await _osoita(paikka.call(1))
	await _odota(func() -> bool: return not g._me_moving and g._cooldown <= 0.0)
	await _muuttuu("klikkaus ottaa munkin tarjottimelle", func() -> Variant: return [g._tray_items.size(), g._flying], _klikkaa)
	await _osoita(g._cam.unproject_position(g.CUP_AT + Vector3(0, 0.05, 0)))
	await _odota(func() -> bool: return not g._me_moving and g._cooldown <= 0.0)
	_ok(g._sel == 0, "kursori valitsee kahvin (%d)" % g._sel)
	_hiiri(MOUSE_BUTTON_LEFT, true)
	_ok(await _odota(func() -> bool: return g._fill > 0.25, 6.0), "hiiren nappi pohjassa kaataa kahvia (%.2f)" % g._fill)
	await _kuva("kahvi")
	_hiiri(MOUSE_BUTTON_LEFT, false)
	await _ruudut(3)
	_ok(not g._pouring, "irti: kahvin valuminen loppuu")


func _kipina(g: Node) -> void:
	await _muuttuu("rulla valitsee sytykkeen", func() -> Variant: return g._cursor, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	await _muuttuu("E ottaa sytykkeen", func() -> Variant: return g._sel.size(), _paina.bind(KEY_E))
	await _muuttuu("klikkaus jättää sen", func() -> Variant: return g._sel.size(), _klikkaa)
	g._lit = true  # ilman tulta vuoro palaisi heti sytykkeisiin
	g._fuel = 3.0
	g._flame = 0.6
	g._phase = "tend"
	await _ruudut(2)
	await _muuttuu("rulla säätää venttiiliä", func() -> Variant: return snappedf(g._air, 0.01), func() -> void:
		await _rulla()
		await _s(0.3))


func _kirjastoauto(g: Node) -> void:
	_ok(await _odota(func() -> bool: return g._phase == "palautus" and g._busy <= 0.0), "palautus alkaa")
	for i in 30:
		if g._phase != "palautus":
			break
		await _klikkaa()
		await _s(0.3)
	_ok(g._phase == "varaus", "klikkaus laskee lainat tiskille (%s)" % g._phase)
	await _odota(func() -> bool: return g._busy <= 0.0)
	var selat: Array = g._selat()
	await _osoita(g._cam.unproject_position(selat[3]))
	_ok(g._cur == Vector2i(3, 0), "kursori osoittaa kirjan (%s)" % g._cur)
	await _muuttuu("rulla siirtää kirjaa", func() -> Variant: return g._cur, _rulla)
	await _odota(func() -> bool: return g._busy <= 0.0)
	await _muuttuu("oikea nappi sanoo anteeksi", func() -> Variant: return g._anteeksi_t > 0.0, _klikkaa.bind(MOUSE_BUTTON_RIGHT))
	await _kuva("hylly")
	var t: Vector2i = g._target
	await _osoita(g._cam.unproject_position(selat[t.y * g.COLS + t.x]))
	_ok(g._cur == t, "kursori osoittaa varatun kirjan")
	for i in 20:  # Hilja voi seistä edessä: odota vuoroa
		if g._phase == "oma":
			break
		await _klikkaa()
		await _s(0.4)
	_ok(await _odota(func() -> bool: return g._phase == "oma", 10.0), "klikkaus ottaa varatun kirjan (%s)" % g._phase)


func _vaalihuone(g: Node) -> void:
	for oikein: bool in [true, false]:
		_ok(await _odota(func() -> bool: return not g.current().is_empty() and g._busy <= 0.0, 15.0), "äänestäjä on pöydän luona")
		if g.current().is_empty():
			return
		var ok: bool = g.oikeus(g.current().d)
		var ennen: int = g._oikein
		await _klikkaa(MOUSE_BUTTON_LEFT if ok else MOUSE_BUTTON_RIGHT)
		await _ruudut(3)
		_ok(g._oikein == ennen + 1, "%s nappi: %s (oikein %d)" % ["vasen" if ok else "oikea", "lippu" if ok else "käännytä", g._oikein])
	await _kuva("poyta")


func _torimyynti(g: Node) -> void:
	var poydalla := func() -> bool: return not g._c.is_empty() and g._c.tila == "poydalla" and g._busy <= 0.0
	if not await _odota(poydalla, 20.0):
		_ok(false, "asiakas ei tullut (%s)" % [g._c])
		return
	await _muuttuu("rulla nostaa pyyntöä", func() -> Variant: return g._pyynto, _rulla)
	await _muuttuu("rulla laskee pyyntöä", func() -> Variant: return g._pyynto, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	var sz: Vector2 = g._hud_c.size
	await _osoita(g._rivin_alue(g._paneeli(sz), 36.0).get_center())
	await _kuva("paneeli")
	_ok(g._paneelin_rivi(sz) == "jump", "kursori on tarjouksen rivillä")
	await _muuttuu("rivin klikkaus hyväksyy tarjouksen", func() -> Variant: return g._kaupat, _klikkaa, 10)
	if not await _odota(poydalla, 20.0):
		_ok(false, "toinen asiakas ei tullut")
		return
	await _osoita(Vector2(40, 40))
	await _klikkaa()
	_ok(poydalla.call(), "klikkaus paneelin ohi ei tee mitään")
	await _klikkaa(MOUSE_BUTTON_RIGHT)
	_ok(not poydalla.call(), "oikea nappi: ei kauppaa")


func _kajaus(g: Node) -> void:
	g._ring_at = 0.0
	_ok(await _odota(func() -> bool: return g._ring_t >= 0.0 or g._card_open, 12.0), "puhelin soi")
	for i in 20:
		if g._card_open:
			break
		await _klikkaa()
		await _s(0.4)
	_ok(g._card_open, "klikkaus vastaa ja avaa kortiston")
	if not g._card_open:
		return
	await _s(0.4)
	await _muuttuu("rulla selaa kortteja", func() -> Variant: return g._card_i, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	await _kuva("kortit")
	await _osoita(g._kortin_paikka(1, g._hud_c.size).get_center())
	await _muuttuu("sivukortin klikkaus tuo sen keskelle", func() -> Variant: return [g._card_i, g._card_open], _klikkaa)
	_ok(g._card_open, "kortisto on vielä auki")
	await _osoita(g._kortin_paikka(0, g._hud_c.size).get_center())
	await _klikkaa()
	await _ruudut(3)
	_ok(not g._card_open, "keskimmäisen kortin klikkaus valitsee levyn")


func _megamanta(g: Node) -> void:
	for i in 30:  # tarina ja alku ohi
		if g._bite > 0:
			break
		await _klikkaa()
		await _s(0.25)
	_ok(g._bite > 0, "hiiren vasen haukkaa (%d)" % g._bite)
	await _muuttuu("hiiren oikea juo limua", func() -> Variant: return g._soda_t > 0.0, _klikkaa.bind(MOUSE_BUTTON_RIGHT))
	await _odota(func() -> bool: return g._soda_t <= 0.0 and g._bite > 0, 6.0)
	await _muuttuu("D pureskelee", func() -> Variant: return g._chew, func() -> void:
		await _paina(KEY_D)
		await _paina(KEY_A))


func _penkkarit(g: Node) -> void:
	await _paina(KEY_E)
	_ok(await _odota(func() -> bool: return g._phase == "ajo", 10.0), "matkaan (%s)" % g._phase)
	await _s(0.3)
	await _muuttuu("hiiri tähtää sivulle", func() -> Variant: return snappedf(g._mx, 0.01), _liikuta.bind(Vector2(20, 0)))
	await _muuttuu("hiiri tähtää kauemmas", func() -> Variant: return snappedf(g._ma, 0.01), _liikuta.bind(Vector2(0, -20)))
	await _muuttuu("A tähtää", func() -> Variant: return snappedf(g._mx, 0.01), _paina.bind(KEY_A, 8))
	await _kuva("ajo")


func _spray(g: Node) -> void:
	await _s(0.5)
	_hiiri(MOUSE_BUTTON_LEFT, true)
	_ok(await _odota(g._spraying if g.has_method("_spraying") else func() -> bool: return g._paine < 1.0, 2.0), "hiiren vasen suihkuttaa (paine %.2f)" % g._paine)
	await _s(1.0)
	_hiiri(MOUSE_BUTTON_LEFT, false)
	await _ruudut(3)
	await _muuttuu("hiiren oikea ravistaa", func() -> Variant: return snappedf(g._paine, 0.01), _klikkaa.bind(MOUSE_BUTTON_RIGHT))
	await _muuttuu("WASD siirtää suihkua", func() -> Variant: return g._noz, _paina.bind(KEY_D, 8))


func _horizon_maalaus(g: Node) -> void:
	await _s(1.2)
	_ok(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "kursori näkyy")
	await _osoita(Vector2(640, 360))
	await _muuttuu("klikkaus maalaa yhden vedon", func() -> Variant: return g._vetoja, _klikkaa)
	_ok(g._vetoja == 1 and not g._ohi, "klikkaus ei paina Valmis (vetoja %d)" % g._vetoja)
	await _muuttuu("rulla vaihtaa värin", func() -> Variant: return g._vari, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	await _muuttuu("D vaihtaa näkymän", func() -> Variant: return g._nakyma, _paina.bind(KEY_D))


func _rk_ammunta(g: Node) -> void:
	g.phase = "ammunta"
	await _ruudut(3)
	g.phase = "ammunta"
	await _muuttuu("hiiri tähtää", func() -> Variant: return g.aim.snappedf(0.01), _liikuta.bind(Vector2(25, 10)))
	await _muuttuu("D tähtää", func() -> Variant: return g.aim.snappedf(0.01), _paina.bind(KEY_D, 8))
	_hiiri(MOUSE_BUTTON_RIGHT, true)
	await _ruudut(4)
	_ok(g._hold if "_hold" in g else g.hold, "hiiren oikea pidättää hengitystä")
	_hiiri(MOUSE_BUTTON_RIGHT, false)
	await _ruudut(4)
	await _muuttuu("hiiren vasen laukaisee", func() -> Variant: return [g.phase, g.shots.size() if "shots" in g else 0], _klikkaa, 10)


func _mm_radio(g: Node) -> void:
	await _s(0.5)
	var a: float = g._ant
	for i in 5:
		await _rulla()
		await _ruudut(3)
	var b: float = g._ant
	for i in 10:
		await _rulla(MOUSE_BUTTON_WHEEL_DOWN)
		await _ruudut(3)
	_ok(absf(b - a) > 0.005 and absf(g._ant - b) > 0.005 and signf(b - a) != signf(g._ant - b), "rulla kääntää antennia molempiin suuntiin (%.3f %.3f %.3f)" % [a, b, g._ant])


func _ronttonen(g: Node) -> void:
	await _s(0.5)
	await _osoita(Vector2(640, 400))
	await _muuttuu("WASD siirtää kättä", func() -> Variant: return Syote.kohta().round(), _paina.bind(KEY_D, 10))
	_nappain(KEY_E, true)
	await _ruudut(3)
	_ok(g._lmb, "E on hiiren vasen")
	_nappain(KEY_E, false)
	await _ruudut(3)
	_ok(not g._lmb, "E irti")
	_tatti(JOY_AXIS_RIGHT_X, 1.0)
	var p := Syote.kohta()
	await _ruudut(10)
	_tatti(JOY_AXIS_RIGHT_X, 0.0)
	_ok(Syote.kohta().x > p.x + 5.0, "ohjaimen oikea tatti siirtää kättä (%.0f px)" % (Syote.kohta().x - p.x))
	_pad(JOY_BUTTON_A, true)
	await _ruudut(3)
	_ok(g._lmb, "ohjaimen A on hiiren vasen")
	await _kuva("ohjain")
	_pad(JOY_BUTTON_A, false)
	await _ruudut(3)
	_ok(not g._lmb, "A irti")


func _hunt(g: Node) -> void:
	await _muuttuu("hiiri tähtää", func() -> Variant: return snappedf(g._yaw, 0.001), _liikuta.bind(Vector2(25, 0)))
	await _muuttuu("WASD tähtää", func() -> Variant: return snappedf(g._yaw, 0.001), _paina.bind(KEY_D, 12))
	await _muuttuu("W tähtää ylös", func() -> Variant: return snappedf(g._pitch, 0.001), _paina.bind(KEY_W, 12))
	_hiiri(MOUSE_BUTTON_RIGHT, true)
	_ok(await _odota(func() -> bool: return g._zoom > 0.5, 2.0), "hiiren oikea tarkentaa")
	_hiiri(MOUSE_BUTTON_RIGHT, false)
	await _odota(func() -> bool: return g._zoom < 0.1, 2.0)
	_nappain(KEY_SPACE, true)
	_ok(await _odota(func() -> bool: return g._zoom > 0.5, 2.0), "Välilyönti tarkentaa")
	_nappain(KEY_SPACE, false)
	await _odota(func() -> bool: return g._loaded > 0 and g._recoil < 0.05, 3.0)
	await _muuttuu("hiiren vasen ampuu", func() -> Variant: return g._loaded, _klikkaa)
	await _s(1.0)
	await _odota(func() -> bool: return g._loaded > 0, 4.0)
	_tatti(JOY_AXIS_RIGHT_X, 1.0)
	await _muuttuu("ohjaimen oikea tatti tähtää", func() -> Variant: return snappedf(g._yaw, 0.001), _ruudut.bind(12))
	_tatti(JOY_AXIS_RIGHT_X, 0.0)
	_tatti(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_ok(await _odota(func() -> bool: return g._zoom > 0.5, 2.0), "LT tarkentaa")
	await _kuva("ohjain")
	await _muuttuu("RT ampuu", func() -> Variant: return g._loaded, func() -> void:
		_tatti(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _ruudut(3)
		_tatti(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	_tatti(JOY_AXIS_TRIGGER_LEFT, 0.0)


func _darts(g: Node) -> void:
	g.ilman_hahmoja = true
	for i in 40:  # Santun vuoro ja huikka ohi
		if g._phase == "aim":
			break
		if g._phase == "drink":
			await _klikkaa()
		await _s(0.3)
	_ok(g._phase == "aim", "heittovuoro (%s)" % g._phase)
	await _muuttuu("WASD tähtää", func() -> Variant: return g._aim, _paina.bind(KEY_D, 30))
	await _muuttuu("hiiri tähtää", func() -> Variant: return g._aim.snappedf(0.001), _liikuta.bind(Vector2(-15, 5)))
	await _muuttuu("hiiren vasen heittää", func() -> Variant: return g._phase, _klikkaa)


func _pingis(g: Node) -> void:
	var laskuri := [0]
	_ok(await _odota(func() -> bool: return g._phase == "serve" and g._server == 0 or g._phase in ["intro", "syotto"], 6.0), "peli alkaa (%s)" % g._phase)
	for i in 40:
		if g._phase in ["serve", "syotto", "rally"]:
			break
		await _klikkaa()
		await _s(0.2)
	_ok(g._phase in ["serve", "syotto", "rally"], "klikkaus aloittaa erän (%s)" % g._phase)
	await _odota(func() -> bool: return g._phase == "serve" and g._server == 0, 12.0)
	laskuri[0] = g._rally
	await _muuttuu("hiiren vasen syöttää", func() -> Variant: return g._phase, _klikkaa, 6)
	await _kuva("syotto")


func _hedelmapeli(g: Node) -> void:
	_ok(await _odota(func() -> bool: return g._vaihe == "valmis", 4.0), "kone valmis")
	_ok(CamCtl.free_mouse, "kursori näkyy")
	var nappi := func(n: String) -> Vector2: return g._cam.unproject_position(g.to_global(Kone.napin_tf(n).origin))
	await _osoita(nappi.call("suuri"))
	await _muuttuu("SUURI-napin klikkaus nostaa panosta", func() -> Variant: return g.panos, func() -> void:
		await _klikkaa()
		await _s(1.0))
	await _kuva("napit")
	await _osoita(nappi.call("pelaa"))
	await _klikkaa()
	_ok(await _odota(func() -> bool: return g._vaihe in ["raha", "pyorii"], 3.0), "PELAA-napin klikkaus pelaa (%s)" % g._vaihe)
	_ok(await _odota(func() -> bool: return g._vaihe != "raha", 15.0), "raha koneessa (%s)" % g._vaihe)


func _fight(g: Node) -> void:
	g.visible = true
	g.start(6)
	_ok(await _odota(func() -> bool: return g._phase == "ohjeet" and g._phase_t > 0.5, 8.0), "ohjeet (%s)" % g._phase)
	await _kuva("ohjeet")
	await _klikkaa()
	_ok(await _odota(func() -> bool: return g._phase == "fight", 10.0), "klikkaus aloittaa tappelun (%s)" % g._phase)
	for r: Array in [["hiiren vasen lyö", func() -> void: _hiiri(MOUSE_BUTTON_LEFT, true), func() -> void: _hiiri(MOUSE_BUTTON_LEFT, false)],
			["hiiren oikea potkaisee", func() -> void: _hiiri(MOUSE_BUTTON_RIGHT, true), func() -> void: _hiiri(MOUSE_BUTTON_RIGHT, false)],
			["Q on kassi-isku", func() -> void: _nappain(KEY_Q, true), func() -> void: _nappain(KEY_Q, false)],
			["J lyö", func() -> void: _nappain(KEY_J, true), func() -> void: _nappain(KEY_J, false)],
			["ohjaimen X lyö", func() -> void: _pad(JOY_BUTTON_X, true), func() -> void: _pad(JOY_BUTTON_X, false)],
			["ohjaimen A potkaisee", func() -> void: _pad(JOY_BUTTON_A, true), func() -> void: _pad(JOY_BUTTON_A, false)]]:
		await _odota(func() -> bool: return g._p.state in ["idle", "walk"], 4.0)
		(r[1] as Callable).call()
		await _ruudut(2)
		_ok(not g._p.state in ["idle", "walk"], "%s (%s)" % [r[0], g._p.state])  # "hit": vastustaja ehti ensin
		if r[0].begins_with("ohjaimen"):
			_ok(Input.is_action_pressed("punch" if "X" in r[0] else "kick"), "%s: oikea toiminto" % r[0])
		(r[2] as Callable).call()
		if r[0] == "ohjaimen X lyö":
			await _kuva("ohjain")
		await _s(0.5)


func _golf(g: Node) -> void:
	for i in 60:  # esittely ohi
		if g._vaihe == "tahtays" and g._hiiri_tahtaa:
			break
		await _paina(KEY_E)
		await _s(0.3)
	_ok(g._vaihe == "tahtays", "tähtäys alkaa (%s)" % g._vaihe)
	await _s(0.3)
	await _muuttuu("hiiri kääntää lyönnin suuntaa", func() -> Variant: return g._suunta.snappedf(0.001), _liikuta.bind(Vector2(30, 0)))
	await _muuttuu("rulla vaihtaa mailan", func() -> Variant: return g._maila, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	await _muuttuu("rulla takaisin", func() -> Variant: return g._maila, _rulla)
	await _kuva("tahtays")
	await _klikkaa()
	_ok(g._vaihe == "voima", "klikkaus aloittaa heilahduksen (%s)" % g._vaihe)


func _turnajaiset(g: Node) -> void:
	for i in 60:
		if g._phase == "ajo":
			break
		await _klikkaa()
		await _s(0.3)
	_ok(g._phase == "ajo", "ajo alkaa (%s)" % g._phase)
	await _muuttuu("hiiri tähtää sivulle", func() -> Variant: return snappedf(g._aim_x, 0.001), _liikuta.bind(Vector2(15, 0)))
	await _muuttuu("A tähtää", func() -> Variant: return g._aim_x, func() -> void:
		_nappain(KEY_A, true)
		await _s(0.15)
		_nappain(KEY_A, false))


func _perhonsidonta(g: Node) -> void:
	_ok(await _odota(func() -> bool: return g._vaihe == "valinta", 10.0), "tarvikkeiden valinta (%s)" % g._vaihe)
	await _s(0.3)
	_ok(CamCtl.free_mouse, "kursori näkyy")
	var ohje: Array = g._sel.duplicate()
	await _osoita(g._cam.unproject_position((g.osat.valinnat[1][posmod(ohje[1] + 1, 3)] as Node3D).global_position))
	await _muuttuu("tarvikkeen klikkaus valitsee sen", func() -> Variant: return [g._row, g._sel.duplicate()], _klikkaa)
	await _kuva("valinta")
	await _muuttuu("rulla vaihtaa tarvikkeen", func() -> Variant: return g._sel.duplicate(), _rulla)
	await _osoita(g._cam.unproject_position((g.osat.valinnat[g._row][g._sel[g._row]] as Node3D).global_position))
	await _klikkaa()
	_ok(await _odota(func() -> bool: return g._vaihe != "valinta", 3.0), "valitun klikkaus aloittaa sidonnan (%s)" % g._vaihe)
	_ok(not CamCtl.free_mouse, "sidonnassa kursori on piilossa")


func _tuparit(g: Node) -> void:
	for i in 40:
		if g._vaihe == "ilta":
			break
		await _klikkaa()
		await _s(0.3)
	_ok(g._vaihe == "ilta", "ilta alkaa (%s)" % g._vaihe)
	await _muuttuu("rulla hiljentää radiota", func() -> Variant: return g.nuppi, _rulla.bind(MOUSE_BUTTON_WHEEL_DOWN))
	await _muuttuu("rulla nostaa", func() -> Variant: return g.nuppi, _rulla)
