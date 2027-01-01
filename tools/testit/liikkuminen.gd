extends Node
## Liikkuminen kuten GTA V:ssä ja Red Dead Redemption 2:ssa (cam_ctl.gd, on_foot.gd, mopo.gd, muskelivene.gd) oikeilla
## näppäin- ja hiiritapahtumilla. Ajo: aja.sh --headless scene mokkiliikkuminen (logiikka; hiiri käännetään CamCtl.touch_look:lla,
## koska ilman ikkunaa hiirtä ei voi lukita) tai aja.sh scene mokkiliikkuminen (myös hiiri lukittuna ja kuvat).
## mokkiliikkuminen_vene: muskelivene. Rivit LIIKE.

const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0
var w: CharacterBody3D
var ikkuna := DisplayServer.get_name() != "headless"


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LIIKE OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
	if ikkuna:  # hitaassa piirrossa ruutuun mahtuu monta askelta: veneen ja rallin kamera päivittyy vasta uudessa ruudussa
		await get_tree().process_frame
		await get_tree().process_frame


func _nappain(koodi: int, alas: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = koodi as Key
	k.keycode = koodi as Key
	k.pressed = alas
	Input.parse_input_event(k)
	Input.flush_buffered_events()  # heti voimaan: kuvia piirrettäessä yhteen ruutuun mahtuu monta fysiikka-askelta


## Näppäimet pohjassa n fysiikkaruutua.
func _pida(koodit: Array, n: int) -> void:
	for k: int in koodit:
		_nappain(k, true)
	await _fys(n)
	for k: int in koodit:
		_nappain(k, false)


func _hiirinappi(nappi: int, alas: bool) -> void:
	var b := InputEventMouseButton.new()
	b.button_index = nappi as MouseButton
	b.pressed = alas
	b.position = Vector2(640, 360)
	Input.parse_input_event(b)
	Input.flush_buffered_events()
	await get_tree().physics_frame


## Hiiren liike näytön pikseleinä: ikkunassa oikea tapahtuma, muuten suoraan kameralle.
func _hiiri(d: Vector2) -> void:
	for i in 6:
		if ikkuna and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			var m := InputEventMouseMotion.new()
			m.relative = d / 6.0
			m.screen_relative = d / 6.0
			m.position = Vector2(640, 360)
			Input.parse_input_event(m)
			Input.flush_buffered_events()
		else:
			CamCtl.touch_look(d / 6.0 * CamCtl.HIIRI)
		await get_tree().physics_frame


func _kuva(nimi: String) -> void:
	if shot_dir != "" and ikkuna:
		await Ruutu.kuva(self, shot_dir.path_join("liike_%s.png" % nimi))


func _ero(a: float, b: float) -> float:
	return absf(angle_difference(a, b))


func _suunta(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## Kameran suunta maailmassa (oikea kamera, ei laskettu).
func _kam() -> float:
	var f: Vector3 = -w._cam.global_transform.basis.z
	return _suunta(f)


func _paikalle() -> void:
	w.global_position = main.mokki.gpos(Mokki.PINGIS_LOCAL + Vector3(-2.0, 0.4, 2.0))
	w.rotation.y = 0.0
	w.velocity = Vector3.ZERO
	w.speed = 0.0
	CamCtl.nollaa()
	await _fys(50)


func _asetus(nimi: String, v: Variant) -> void:
	Settings.values[nimi] = v


func _valmistele() -> void:
	if ikkuna:  # kevyt 3D, jotta ohjelmistopiirto ehtii
		Settings.values.quality = 0
		Settings.values.view_distance = 0
		Settings.values.render_scale = 0.6
		Settings.apply()
		Engine.max_physics_steps_per_frame = 40  # hidas piirto ei hidasta peliaikaa
		if "--ei3d" in OS.get_cmdline_user_args():  # oikea hiiri ilman 3D-kuvaa: nopea ohjelmistopiirrollakin
			get_viewport().disable_3d = true
			shot_dir = ""
	for k: Array in [["walk_mode", 0], ["run_toggle", false], ["mouse_drive", false], ["auto_recenter", true], ["auto_recenter_walk", true],
			["mouse_look", true], ["mouse_sens", 1.0], ["mouse_sens_fps", 1.0], ["invert_y", false]]:
		_asetus(k[0], k[1])
	main._testi_hud = true
	main._hud.visible = true
	w = main.walker_out


func run() -> void:
	await _valmistele()
	_siirrot()
	for i in 600:
		if main.state == "ulkona" and not main.cutscene.busy:
			break
		await get_tree().process_frame
	await _paikalle()
	_ok(w.is_on_floor() and w.controls_enabled, "hahmo seisoo pihalla (hiiri %s)" % ("lukittu" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else "ei lukittu"))
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.substr(6)
	if ikkuna:
		await _herkkyys()
	if osa in ["", "kavely"]:
		await _kameran_suuntaan()
		await _paluu()
		await _kuorma()
	if osa == "asetukset":  # vain herkkyys ja asetusten kuvat
		await _asetuskuva()
		print("LIIKE valmis, vikoja %d" % vikoja)
		return
	if osa != "mopo":  # osa "hiiri": vain ikkunaa ja lukittua hiirtä vaativat kohdat ja kuvat
		await _fps()
		await _vanhat_tavat()
		await _juoksu_ja_hyppy()
		await _taakse()
	if osa != "kavely":
		await _mopo()
	if ikkuna:
		await _asetuskuva()
	print("LIIKE valmis, vikoja %d" % vikoja)


## Kameran suuntaan kulkeminen: hiiri kiertää kameraa hahmon ympäri, WASD vie kameran suuntiin ja hahmo kääntyy itse.
func _kameran_suuntaan() -> void:
	var r0 := w.rotation.y
	await _hiiri(Vector2(-500, 0))
	await _fys(70)
	var k := _kam()
	_ok(_ero(w.rotation.y, r0) < 0.01 and _ero(k, r0) > 0.9, "paikallaan hiiri kiertää kameraa %.0f° ja hahmo pysyy" % rad_to_deg(_ero(k, r0)))
	await _kuva("1_paikallaan_kamera_sivulla")
	for koe: Array in [["W", [KEY_W], 0.0], ["D", [KEY_D], -PI / 2], ["S", [KEY_S], PI], ["A", [KEY_A], PI / 2], ["W+D", [KEY_W, KEY_D], -PI / 4]]:
		await _paikalle()
		await _hiiri(Vector2(-500, 0))
		await _fys(70)
		k = _kam()
		var p0 := w.global_position
		for n: int in koe[1]:
			_nappain(n, true)
		var ruutuja := 0
		while _ero(w.rotation.y, k + float(koe[2])) > 0.15 and ruutuja < 90:
			await _fys(1)
			ruutuja += 1
		await _fys(70 - mini(ruutuja, 60))
		if koe[0] in ["D", "S"]:
			await _kuva("2_kulkee_" + koe[0])
		for n: int in koe[1]:
			_nappain(n, false)
		var d := w.global_position - p0
		_ok(_ero(_suunta(d), k + float(koe[2])) < 0.25 and Vector2(d.x, d.z).length() > 1.0, "%s vie %.1f m suuntaan %.0f° kamerasta (pitää olla %.0f°)" % [
			koe[0], Vector2(d.x, d.z).length(), rad_to_deg(angle_difference(k, _suunta(d))), rad_to_deg(koe[2])])
		_ok(_ero(w.rotation.y, k + float(koe[2])) < 0.1, "%s: hahmo katsoo kulkusuuntaan" % koe[0])
		_ok(ruutuja < 30, "%s: kääntyi %.2f s:ssa" % [koe[0], ruutuja / 60.0])
		_ok(_ero(_kam(), k) < 0.12, "%s: kamera ei kääntynyt (%.1f°)" % [koe[0], rad_to_deg(_ero(_kam(), k))])


## Kamera palaa taakse, kun hiiri lepää: sivulle kävellessä kaartaen, kohti kameraa käveltäessä ei.
func _paluu() -> void:
	await _paikalle()
	var k := _kam()
	await _pida([KEY_D], 300)
	var kaarsi := _ero(_kam(), k)
	_ok(kaarsi > 0.5, "D pohjassa 5 s: kamera kaartaa hahmon taakse (%.0f°)" % rad_to_deg(kaarsi))
	await _paikalle()
	k = _kam()
	await _pida([KEY_S], 240)
	_ok(_ero(_kam(), k) < 0.12, "S pohjassa 4 s: kamera ei käänny (%.0f°)" % rad_to_deg(_ero(_kam(), k)))
	_asetus("auto_recenter_walk", false)
	await _paikalle()
	k = _kam()
	await _pida([KEY_D], 300)
	_ok(_ero(_kam(), k) < 0.12, "paluu pois asetuksista: kamera pysyy (%.0f°)" % rad_to_deg(_ero(_kam(), k)))
	_asetus("auto_recenter_walk", true)


var _jaettu := 0.0  # hiiren liike, kun ikkunan venytys on jaettu pois (event.relative)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_jaettu += absf(ev.relative.x)


## Sama hiiren liike näytön pikseleinä kääntää kameraa saman verran kaikilla ikkunan ko'oilla (V-1010). Ikkunan koko ei
## vaihdu testinäytöllä, joten venytys vaihdetaan suoraan: 1 = 720p, 1,5 = 1080p, 2 = 1440p.
func _herkkyys() -> void:
	var ik := get_window()
	var vanha := ik.content_scale_factor
	var kulmat: Array[float] = []
	var jaetut: Array[float] = []
	for k: float in [1.0, 1.5, 2.0]:
		ik.content_scale_factor = k
		await get_tree().process_frame
		CamCtl.nollaa()
		_jaettu = 0.0
		await _hiiri(Vector2(-240, 0))
		kulmat.append(snappedf(rad_to_deg(CamCtl.yaw), 0.1))
		jaetut.append(snappedf(_jaettu, 1.0))
	ik.content_scale_factor = vanha
	await get_tree().process_frame
	_ok(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and jaetut[0] > jaetut[2] * 1.9 and kulmat.max() - kulmat.min() < 0.5 and kulmat[0] > 20.0,
		"hiiri kääntää saman verran ikkunan ko'osta riippumatta: %s° (venytyksellä jaettu liike %s)" % [kulmat, jaetut])
	CamCtl.nollaa()


## V: FPS-näkymä. Hiiri kääntää hahmoa ja A/D astuu sivulle.
func _fps() -> void:
	await _paikalle()
	_nappain(KEY_V, true)
	await _fys(2)
	_nappain(KEY_V, false)
	await _fys(4)
	_ok(CamCtl.fps, "V vaihtaa FPS-näkymään")
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var r0 := w.rotation.y
		await _hiiri(Vector2(-300, 0))
		await _fys(4)
		_ok(_ero(w.rotation.y, r0) > 0.5, "FPS: hiiri kääntää hahmoa (%.0f°)" % rad_to_deg(_ero(w.rotation.y, r0)))
		await _kuva("3_fps")
	var k := _kam()
	var p0 := w.global_position
	await _pida([KEY_D], 50)
	var d := w.global_position - p0
	_ok(_ero(_suunta(d), k - PI / 2) < 0.25 and Vector2(d.x, d.z).length() > 0.6, "FPS: D astuu oikealle %.1f m" % Vector2(d.x, d.z).length())
	_ok(_ero(_kam(), k) < 0.05, "FPS: näkymä ei käänny D:stä")
	_nappain(KEY_V, true)
	await _fys(2)
	_nappain(KEY_V, false)
	await _fys(4)
	_ok(not CamCtl.fps, "V takaisin")


func _vanhat_tavat() -> void:
	_asetus("walk_mode", 1)
	await _paikalle()
	var r0 := w.rotation.y
	var p0 := w.global_position
	await _pida([KEY_D], 30)
	_ok(angle_difference(r0, w.rotation.y) < -0.8 and w.global_position.distance_to(p0) < 0.2, "hahmon suuntaan: D kääntää paikallaan (%.0f°)" % rad_to_deg(w.rotation.y - r0))
	p0 = w.global_position
	await _hiiri(Vector2(-400, 0))
	await _pida([KEY_W], 50)
	var d := w.global_position - p0
	_ok(_ero(_suunta(d), w.rotation.y) < 0.15 and d.length() > 1.0, "hahmon suuntaan: W vie hahmon nenän suuntaan, kamera sivulla")
	_asetus("walk_mode", 2)
	await _paikalle()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		r0 = w.rotation.y
		await _hiiri(Vector2(-300, 0))
		await _fys(4)
		_ok(_ero(w.rotation.y, r0) > 0.5, "hiiri kääntää hahmoa: 3. persoonassakin (%.0f°)" % rad_to_deg(_ero(w.rotation.y, r0)))
	_asetus("walk_mode", 0)
	# Hiiren kamera pois: kamera pysyy selän takana, joten A/D kääntää.
	_asetus("mouse_look", false)
	await _paikalle()
	r0 = w.rotation.y
	await _pida([KEY_A], 30)
	_ok(angle_difference(r0, w.rotation.y) > 0.8, "hiiren kamera pois: A kääntää hahmoa (%.0f°)" % rad_to_deg(w.rotation.y - r0))
	_asetus("mouse_look", true)


func _juoksu_ja_hyppy() -> void:
	await _paikalle()
	w.stamina = 100.0
	_nappain(KEY_SHIFT, true)
	await _pida([KEY_S], 60)
	_ok(w.speed > 4.0, "Shift pohjassa juoksee myös kohti kameraa (%.1f m/s)" % w.speed)
	_nappain(KEY_SHIFT, false)
	await _fys(40)
	_asetus("run_toggle", true)
	await _paikalle()
	_nappain(KEY_W, true)
	await _pida([KEY_SHIFT], 3)
	await _fys(50)
	_ok(w.speed > 4.0, "yksi painallus: juoksu jää päälle (%.1f m/s)" % w.speed)
	await _pida([KEY_SHIFT], 3)
	await _fys(40)
	_ok(w.speed < 3.0, "toinen painallus: kävelee (%.1f m/s)" % w.speed)
	await _pida([KEY_SHIFT], 3)
	_nappain(KEY_W, false)
	await _fys(30)
	await _pida([KEY_W], 40)
	_ok(w.speed < 3.0, "pysähtyminen lopettaa juoksun (%.1f m/s)" % w.speed)
	_asetus("run_toggle", false)
	await _paikalle()
	var y0 := w.global_position.y
	_nappain(KEY_SPACE, true)
	await _fys(3)
	_nappain(KEY_SPACE, false)
	var korkein := 0.0
	for i in 30:
		await _fys(1)
		korkein = maxf(korkein, w.global_position.y - y0)
	_ok(korkein > 0.5, "Välilyönti hyppää (%.2f m)" % korkein)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		await _paikalle()
		y0 = w.global_position.y
		await _hiirinappi(MOUSE_BUTTON_RIGHT, true)
		korkein = 0.0
		for i in 20:
			await _fys(1)
			korkein = maxf(korkein, w.global_position.y - y0)
		await _hiirinappi(MOUSE_BUTTON_RIGHT, false)
		_ok(korkein < 0.1, "hiiren oikea ei hyppää (%.2f m)" % korkein)


func _taakse() -> void:
	await _paikalle()
	var k := _kam()
	_nappain(KEY_C, true)
	await _fys(6)
	_ok(_ero(_kam(), k + PI) < 0.1 and _ero(w.rotation.y, k) < 0.1, "C katsoo taakse, hahmo ei käänny")
	await _kuva("4_taakse")
	var p0 := w.global_position
	await _pida([KEY_W], 40)
	_ok(_ero(_suunta(w.global_position - p0), k) < 0.2, "C pohjassa W vie yhä eteenpäin")
	_nappain(KEY_C, false)
	await _fys(6)
	_ok(_ero(_kam(), k) < 0.1, "C ylös: näkymä palaa")


## Ruohonleikkurin työntö: kääntyy rauhassa.
func _kuorma() -> void:
	await _paikalle()
	w.no_run = true
	_nappain(KEY_S, true)
	var ruutuja := 0
	while _ero(w.rotation.y, PI) > 0.15 and ruutuja < 200:
		await _fys(1)
		ruutuja += 1
	_nappain(KEY_S, false)
	w.no_run = false
	_ok(ruutuja > 50 and ruutuja < 130, "kuorma käsissä täyskäännös vie %.1f s" % (ruutuja / 60.0))


var _lahto := Transform3D.IDENTITY  # mopon lähtöpaikka tiellä


## Mopo takaisin lähtöpaikkaan ja vauhtiin (kaasu pohjassa), ettei se ehdi ajaa metsään kesken mittauksen.
func _tielle(mp: CharacterBody3D, ruutuja := 70) -> void:
	mp.transform = _lahto
	mp.velocity = Vector3.ZERO
	mp.speed = 0.0
	CamCtl.nollaa()
	await _fys(ruutuja)


func _mopo() -> void:
	main._start_mopo(false)
	for i in 900:
		if main._in_vaala and main.player == main.mopo_trip.mopo and main.mopo_trip.mopo.controls_enabled:
			break
		await get_tree().process_frame
	var mp: CharacterBody3D = main.mopo_trip.mopo
	_ok(mp.controls_enabled, "mopon selässä")
	_lahto = mp.transform
	_nappain(KEY_W, true)
	await _tielle(mp, 150)
	_ok(mp.speed > 3.0, "mopo kulkee (%.1f m/s)" % mp.speed)
	# Pehmeä ohjaus: näpäytys kääntää vähän, pohjassa täysi kääntö noin 0,4 s:ssa.
	var r0 := mp.rotation.y
	await _pida([KEY_A], 5)
	await _fys(25)
	var napautus := _ero(mp.rotation.y, r0)
	_nappain(KEY_A, true)
	var ruutuja := 0
	while mp._nappi_kaanto < 0.99 and ruutuja < 60:
		await _fys(1)
		ruutuja += 1
	_nappain(KEY_A, false)
	await _fys(16)
	_ok(ruutuja >= 20 and ruutuja <= 28, "täysi kääntö %.2f s:ssa" % (ruutuja / 60.0))
	_ok(napautus < 0.06 and napautus > 0.0, "lyhyt näpäytys kääntää %.1f°" % rad_to_deg(napautus))
	_ok(absf(mp._nappi_kaanto) < 0.01, "ohjaus palaa keskelle")
	# Hiiri kiertää vain kameraa.
	await _tielle(mp)
	r0 = mp.rotation.y
	await _hiiri(Vector2(-400, 0))
	var katse0: float = absf(CamCtl.yaw)
	await _fys(40)
	_ok(katse0 > 0.7 and _ero(mp.rotation.y, r0) < 0.05, "hiiri kiertää kameraa %.0f° eikä ohjaa mopoa (%.1f°)" % [rad_to_deg(katse0), rad_to_deg(_ero(mp.rotation.y, r0))])
	await _kuva("5_mopo_kamera_sivulla")
	await _fys(200)
	_ok(absf(CamCtl.yaw) < 0.15, "kamera palaa taakse, kun hiiri lepää (%.0f°, vauhti %.1f m/s)" % [rad_to_deg(absf(CamCtl.yaw)), mp.speed])
	await _tielle(mp)
	_nappain(KEY_C, true)
	await _fys(6)
	_ok(_ero(_mopokam(mp), mp.rotation.y + PI) < 0.35, "C katsoo taakse ajossa")
	await _kuva("6_mopo_taakse")
	_nappain(KEY_C, false)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# X pohjassa hiiri ohjaa; asetus "Ohjaa ajoneuvoa" samoin ilman nappia, ja X vapauttaa silloin kameran.
		await _tielle(mp)
		r0 = mp.rotation.y
		_nappain(KEY_X, true)
		await _hiiri(Vector2(-150, 0))
		await _fys(60)
		_ok(angle_difference(r0, mp.rotation.y) > 0.15, "X pohjassa hiiri ohjaa mopoa (%.0f°)" % rad_to_deg(angle_difference(r0, mp.rotation.y)))
		_nappain(KEY_X, false)
		_asetus("mouse_drive", true)
		await _tielle(mp)
		r0 = mp.rotation.y
		await _hiiri(Vector2(150, 0))
		await _fys(60)
		_ok(angle_difference(r0, mp.rotation.y) < -0.15, "asetus Ohjaa ajoneuvoa: hiiri ohjaa (%.0f°)" % rad_to_deg(angle_difference(r0, mp.rotation.y)))
		await _tielle(mp)
		r0 = mp.rotation.y
		_nappain(KEY_X, true)
		await _hiiri(Vector2(-400, 0))
		await _fys(30)
		_nappain(KEY_X, false)
		await _fys(60)
		_ok(_ero(mp.rotation.y, r0) < 0.08 and absf(CamCtl.yaw) < 0.1, "X pohjassa vapaa katse, ja kamera palaa kääntämättä mopoa (%.1f°)" % rad_to_deg(_ero(mp.rotation.y, r0)))
		_asetus("mouse_drive", false)
	_nappain(KEY_W, false)


func _mopokam(mp: Node3D) -> float:
	return _suunta(-(mp._cam as Camera3D).global_transform.basis.z)


## Vanhat tallennetut asetukset ja vaihdetut näppäimet.
func _siirrot() -> void:
	var talteen: Dictionary = Settings.values.duplicate(true)
	var cfg := ConfigFile.new()
	cfg.set_value("settings", "mouse_steer", true)
	Settings.values.mouse_sens = 1.7
	Settings.values.auto_recenter = false
	Settings._siirra_liikkuminen(cfg)
	_ok(int(Settings.values.walk_mode) == 2 and Settings.values.mouse_drive and is_equal_approx(Settings.values.mouse_sens_fps, 1.7)
		and not Settings.values.auto_recenter_walk, "vanha FPS-tyyli, herkkyys ja kameran paluu siirtyvät")
	Settings.values = talteen.duplicate(true)
	Settings._siirra_liikkuminen(ConfigFile.new())
	_ok(int(Settings.values.walk_mode) == 0 and not Settings.values.mouse_drive, "muuten oletuksena kameran suuntaan")
	Settings.values.keys = {"jump": [KEY_ENTER, 0, Settings.MOUSE_BASE + MOUSE_BUTTON_RIGHT], "eat": [KEY_C, 0, 0], "wheel": [KEY_TAB, 0, 0]}
	Settings._siirra_uudet()
	var k: Dictionary = Settings.values.keys
	_ok(k.hop == [KEY_ENTER, 0, 0] and int(k.jump[2]) == Settings.MOUSE_BASE + MOUSE_BUTTON_RIGHT and k.look_behind[0] == 0 and k.steer_hold[0] == KEY_X
		and k.eat[0] == KEY_C, "vaihdetut näppäimet säilyvät: hyppy Enterissä, C syömisellä, taakse tyhjä")
	# Sama näppäin hyppyyn ja jarruun, ei muuhun.
	Settings.values.keys = {}
	var rivi := {}
	for r in Settings.KEY_ROWS.size():
		rivi[Settings.KEY_ROWS[r][0][0]] = r
	Settings.bind_key(rivi.hop, 0, KEY_Z)
	Settings.bind_key(rivi.hop, 0, KEY_SPACE)
	_ok(Settings.keys_of(rivi.jump)[0] == KEY_SPACE and Settings.keys_of(rivi.hop)[0] == KEY_SPACE, "Välilyönti käy sekä hyppyyn että jarruun")
	Settings.bind_key(rivi.phone, 0, KEY_P)
	_ok(Settings.keys_of(rivi.drone_photo)[0] == KEY_P, "P jää myös kopterin kuvalle (V-1005)")
	Settings.bind_key(rivi.eat, 0, KEY_SPACE)
	_ok(Settings.keys_of(rivi.jump)[0] == 0 and Settings.keys_of(rivi.hop)[0] == 0, "muu toiminto ottaa näppäimen pois molemmilta")
	Settings.values = talteen
	Settings.apply_keys()
	Settings.save()


func _asetuskuva() -> void:
	main.menu._settings("")
	main.menu.visible = true
	await _fys(5)
	for t: Node in main.menu.find_children("*", "TabContainer", true, false):
		(t as TabContainer).current_tab = 2
	await _fys(5)
	await _kuva("7_asetukset")
	for s: Node in main.menu.find_children("*", "ScrollContainer", true, false):
		(s as ScrollContainer).scroll_vertical = 1000
	await _fys(5)
	await _kuva("8_asetukset_alas")
	main.menu.visible = false


## X pohjassa keula kääntyy hiiren suuntaan (vasemmalle). Vaatii lukitun hiiren eli ikkunan.
func _x_ohjaus(kaantyi: Callable, mita: String) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_nappain(KEY_X, true)
	await _hiiri(Vector2(-150, 0))
	await _fys(50)
	var k: float = kaantyi.call()
	_ok(k > 0.1, "X pohjassa hiiri ohjaa %s (%.0f°)" % [mita, rad_to_deg(k)])
	_nappain(KEY_X, false)
	await _fys(10)


## Muskelivene: hiiri kiertää kameraa veneen ympäri, C katsoo taakse ja kamera palaa.
func vene() -> void:
	await _valmistele()
	main._start_mopo()
	for i in 10:
		await get_tree().process_frame
	main.mopo_trip.set_world("vaala")
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 30:
		await get_tree().process_frame
	main._start_boat_vaala("satama")
	await _fys(30)
	var v: Node3D = main._muskelivene
	_ok(v != null, "veneessä (hiiri %s)" % ("lukittu" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else "ei lukittu"))
	await _fys(100)
	_nappain(KEY_W, true)
	await _fys(200)
	_ok(v._speed > 3.0, "vene kulkee (%.1f m/s)" % v._speed)
	var k := func() -> float: return _suunta(-(v._cam as Camera3D).global_transform.basis.z)
	var s0: float = k.call()
	var y0: float = v._yaw
	var lahto: Vector3 = v._pos
	await _kuva("v1_suoraan")
	await _hiiri(Vector2(-500, 0))
	await _fys(20)
	_ok(_ero(k.call(), s0) > 0.8 and _ero(v._yaw, y0) < 0.1, "hiiri kiertää kameraa %.0f° eikä ohjaa venettä" % rad_to_deg(_ero(k.call(), s0)))
	await _kuva("v2_sivulta")
	await _fys(260)
	_ok(absf(CamCtl.yaw) < 0.15, "kamera palaa veneen taakse")
	s0 = k.call()
	_nappain(KEY_C, true)
	await _fys(5)
	_ok(_ero(k.call(), s0 + PI) < 0.3, "C katsoo taakse veneessä")
	await _kuva("v3_taakse")
	_nappain(KEY_C, false)
	v._pos = lahto  # takaisin selälle: suoraan ajettu vene on jo järven reunalla, jossa se ei käänny
	v._yaw = y0
	v._hist.clear()
	v._hist.append([v._pos, v._yaw])
	CamCtl.nollaa()
	await _fys(60)
	_ok(v._speed > 3.0, "vene kulkee ennen hiiriohjausta (%.1f m/s)" % v._speed)
	y0 = v._yaw
	await _x_ohjaus(func() -> float: return angle_difference(y0, v._yaw), "venettä")
	_nappain(KEY_W, false)
	print("LIIKE vene valmis, vikoja %d" % vikoja)


## Vaala–Jaalanka-ralli: hiiri kääntää katsetta ohjaamossa ja kiertää takakameraa, C katsoo taakse, V vaihtaa kameran eikä
## jätä kävelijää FPS-näkymään.
func ralli() -> void:
	await _valmistele()
	main._start_mopo()
	for i in 10:
		await get_tree().process_frame
	main.mopo_trip.set_world("vaala")
	main.mopo_trip.mopo.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	main.money = 100.0
	main.clock_min = 12.0 * 60.0
	for i in 30:
		await get_tree().process_frame
	main._on_vaala_door("ralli")
	var g: Node3D = main._ralli
	var ms := Time.get_ticks_msec()
	while g._vaihe == "lataus" and Time.get_ticks_msec() - ms < 120000:
		await get_tree().process_frame
	await _fys(40)
	await _pida([KEY_E], 4)
	_ok(g._vaihe == "lahto", "ralli lähtee (hiiri %s)" % ("lukittu" if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else "ei lukittu"))
	while g._vaihe == "lahto" and Time.get_ticks_msec() - ms < 160000:
		await get_tree().process_frame
	_nappain(KEY_W, true)
	await _fys(150)
	var k := func() -> float: return _suunta(-(g._cam as Camera3D).global_transform.basis.z)
	var s0: float = k.call()
	var y0: float = g.yaw
	_ok(absf(g.u) > 3.0 and g._kam == 0, "auto kulkee ohjaamosta ajettuna (%.0f km/h)" % (g.u * 3.6))
	await _hiiri(Vector2(-400, 0))
	await _fys(5)
	_ok(_ero(k.call(), s0) > 0.6 and _ero(g.yaw, y0) < 0.15, "ohjaamo: hiiri kääntää katsetta %.0f° eikä ohjaa" % rad_to_deg(_ero(k.call(), s0)))
	await _kuva("r1_ohjaamo_sivulle")
	await _fys(230)
	_ok(absf(CamCtl.yaw) < 0.15, "ohjaamo: katse palaa eteen")
	y0 = g.yaw
	await _x_ohjaus(func() -> float: return angle_difference(y0, g.yaw), "ralliautoa")
	await _pida([KEY_V], 3)
	await _pida([KEY_V], 3)
	await _fys(10)
	_ok(g._kam == 2 and not CamCtl.fps, "V: takakamera")
	s0 = k.call()
	_nappain(KEY_C, true)
	await _fys(5)
	_ok(_ero(k.call(), s0 + PI) < 0.35, "takakamera: C katsoo taakse (%.0f°)" % rad_to_deg(_ero(k.call(), s0)))
	await _kuva("r2_takaa_taakse")
	_nappain(KEY_C, false)
	_nappain(KEY_W, false)
	await _pida([KEY_V], 3)
	await _fys(5)
	await _pida([KEY_F], 3)
	await _fys(30)
	_ok(main._ralli == null or not is_instance_valid(main._ralli), "ralli keskeytyy F:llä")
	_ok(not CamCtl.fps, "kävelijä ei jää FPS-näkymään")
	print("LIIKE ralli valmis, vikoja %d" % vikoja)
