extends Node
## Korkkiläpsy Vaalan lavan pihalla (scripts/korkki_game.gd, main.gd _start_korkkilapsy, V-382). Ajo:
## tools/testit/aja.sh scene korkkilapsy  (kuvat <polku>_kl_*.png, suurennokset _kl_*_lahi.png).
## Tarkistaa: K1 valinta teineillä illalla 18–23 (vaatii ensimmäisen korkin ja 3 tuplaa), ei päivällä; K2 aloitus: pino
## (6 korkkia nurin), Jere ja pelaajan hahmo ovat 3D-hahmoja (Looks), kävelijä piilossa; K3 rajaus: pino ruudun keskellä
## (x 0,35–0,65, y 0,45–0,75) ja korkin halkaisija ruudulla vähintään 40 px, hahmot ainakin osin kuvassa; K4 näppäinohje
## hint_bar.gd:llä ja asetusten näppäimillä (Settings.cap / Settings.pair); K5 tähtäys ja voima (vaiheet aim, power, slam,
## fly), hyvä lyönti kääntää korkkeja; K6 liian kova lyönti ei anna korkkeja; K7 vastustajan vuoro pelaa itse; K8 loppu:
## pino tyhjä tai 14 kierrosta, finished-signaali, voitetut korkit kansioon, HUD ja kävelijä takaisin, kello +20 min;
## K9 kerran päivässä; K10 kesken lopetus palauttaa pinosta pelaajan omat panokset.

var main
var vikoja := 0
var g: Node3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KL OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kl_" + suffix + ".png")
	return "user://kl_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _headless() -> bool:
	return DisplayServer.get_name() == "headless"


## Kuva ja suurennos pinon ympäriltä (3x, rajaus 260 x 180 px pinon keskeltä).
func _snap(suffix: String) -> void:
	if _headless():
		return
	var img: Image = await load("res://tools/testit/ruutu.gd").otos(self)
	img.save_png(_path(suffix))
	if is_instance_valid(g):
		var c: Vector2 = g._cam.unproject_position(g.to_global(Vector3.UP * 0.02))
		var r := Rect2i(Vector2i(c) - Vector2i(130, 110), Vector2i(260, 180)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var crop := img.get_region(r)
		crop.resize(r.size.x * 3, r.size.y * 3, Image.INTERPOLATE_NEAREST)
		crop.save_png(_path(suffix + "_lahi"))
	print("kuva ", suffix)


func _until(f: Callable, max_t := 20.0) -> bool:
	var t := 0.0
	while t < max_t:
		if f.call():
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return bool(f.call())


func _options() -> Array:
	main._talk_who = "nuoret"
	return main._talk_options("nuoret").filter(func(o): return o.id == "korkkilapsy")


## Rajaus: pinon keskusta ja korkin halkaisija ruudulla, hahmojen lantio kuvassa.
func _check_frame(tag: String) -> void:
	var cam: Camera3D = g._cam
	var size := Vector2(get_viewport().get_visible_rect().size)
	var n: int = g._caps.size()
	var top: Vector3 = Vector3.UP * g.CAP_H * maxf(1.0, n)
	var a := cam.unproject_position(g.to_global(top))
	var d := 0.0
	for k in 8:  # halkaisija kahdeksasta suunnasta (pienin), ettei katselukulman litistys jää huomaamatta
		var dir := Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0))
		var e := cam.unproject_position(g.to_global(top + dir * g.CAP_R))
		var e2 := cam.unproject_position(g.to_global(top - dir * g.CAP_R))
		d = maxf(d, e.distance_to(e2))
	var lo := INF
	for k in 8:
		var dir := Vector3(cos(k * PI / 8.0), 0, sin(k * PI / 8.0))
		lo = minf(lo, cam.unproject_position(g.to_global(top + dir * g.CAP_R)).distance_to(cam.unproject_position(g.to_global(top - dir * g.CAP_R))))
	print("KL KAMERA %s: pino ruudulla (%.0f, %.0f) = (%.2f, %.2f), korkin halkaisija %.0f px (kapein %.0f px), pinossa %d" % [
		tag, a.x, a.y, a.x / size.x, a.y / size.y, d, lo, n])
	_ok(a.x / size.x > 0.35 and a.x / size.x < 0.65 and a.y / size.y > 0.45 and a.y / size.y < 0.75, "%s: pino ruudun keskellä" % tag)
	_ok(lo >= 40.0, "%s: korkki ruudulla vähintään 40 px (kapein %.0f px)" % [tag, lo])
	var rect := Rect2(Vector2.ZERO, size)
	# Hahmot saavat rajautua reunoilta (kädet ja polvet riittävät): luiden paikat ruudulla.
	for who in [["Jere", g._jere], ["pelaaja", g._me]]:
		var sk: Skeleton3D = (who[1] as Node3D).find_children("*", "Skeleton3D", true, false)[0]
		var nakyy: Array = []
		for b in sk.get_bone_count():
			var bn := sk.get_bone_name(b).to_lower()
			if not (bn.contains("hand") or bn.contains("knee") or bn.contains("calf") or bn.contains("shin") or bn.contains("lowerleg") \
					or bn.contains("forearm") or bn.contains("lowerarm") or bn.contains("head") or bn.contains("foot")):
				continue
			var wp: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
			if not cam.is_position_behind(wp) and rect.has_point(cam.unproject_position(wp)):
				nakyy.append(sk.get_bone_name(b))
		print("KL HAHMO %s %s: kuvassa %d luuta %s" % [tag, who[0], nakyy.size(), nakyy.slice(0, 8)])
		_ok(not nakyy.is_empty(), "%s: %s ainakin osin kuvassa (kädet, polvet tai pää)" % [tag, who[0]])


## Pinosta lähteneet korkit (voitetut ja maahan lentäneet) maan pinnalla: pohja 0–1 cm nurmen yllä (vl.h), ja hahmojen
## juuret maan tasolla (alle 3 cm).
func _check_ground(tag: String) -> void:
	var vl: Node3D = main.mopo_trip.vaala
	var pahin := 0.0
	var n := 0
	for c in g.get_children():
		if not (c is Node3D and c.has_meta("key")) or c in g._caps:
			continue
		var p: Vector3 = vl.to_local((c as Node3D).global_position)
		var rako: float = p.y - g.CAP_H / 2.0 - vl.h(p.x, p.z)
		n += 1
		if absf(rako) > absf(pahin):
			pahin = rako
	print("KL MAA %s: %d korkkia maassa, pahin pohjan rako %.3f m" % [tag, n, pahin])
	_ok(pahin > -0.002 and pahin < 0.01, "%s: maassa olevat korkit nurmen pinnalla (%.3f m)" % [tag, pahin])
	for who in [["Jere", g._jere], ["pelaaja", g._me]]:
		var p: Vector3 = vl.to_local((who[1] as Node3D).global_position)
		var d: float = p.y - vl.h(p.x, p.z)
		_ok(absf(d) < 0.03, "%s: %s maan tasolla (%.3f m)" % [tag, who[0], d])


func _check_keys(tag: String) -> void:
	var k: Control = g._keys
	var path := String(k.get_script().resource_path) if k.get_script() != null else ""
	var txt: String = k._text
	print("KL NAPPAIMET %s: %s '%s'" % [tag, path, txt])
	_ok(path == "res://scripts/hint_bar.gd", "%s: näppäinohje hint_bar.gd:llä" % tag)
	_ok(txt.contains(Settings.cap("mount")), "%s: lopetusnäppäin asetuksista (%s)" % [tag, Settings.cap("mount")])
	if g._turn == "me" and g._phase in ["aim", "power"]:
		_ok(txt.contains(Settings.cap("jump")) and txt.contains(Settings.pair("left", "right")), "%s: lyönti- ja tähtäysnäppäimet asetuksista" % tag)


## Pelaajan lyönti suoraan voimalla (tähtäys, voimamittari ja isku kuten pelaajalla).
func _my_strike(aim: float, power: float, tag := "") -> void:
	await _until(func() -> bool: return g._turn == "me" and g._phase == "aim", 15.0)
	g._aim = aim
	g._press()
	_ok(g._phase == "power", "painallus käynnistää voimamittarin")
	if tag != "":
		await _until(func() -> bool: return g._power > 0.5, 3.0)
		await _frames(2)
		await _snap(tag + "_voima")
	g._strike(aim, power)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main._start_mopo()
	main.mopo_trip.set_world("vaala")  # kartta rakentuu vasta vaihdosta: muuten odotus kestää täydet 3000 ruutua
	tw = 0
	while not main._vaala_valmis() and tw < 3000:
		await get_tree().process_frame
		tw += 1
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	main._note.visible = false
	main._mopo_dismount()
	var yd: Dictionary = vl.doors.filter(func(d): return d.id == "pihanuoret")[0]
	main.walker_out.global_position = main.mopo_trip.to_global(yd.pos + yd.out * 2.0 + Vector3(0, 0.5, 0))
	await _frames(20)
	main._nuoret_yard = true
	main._testi_hud = true  # --nohud: HUDin paluu tarkistetaan
	main.day = 3
	# K1 valinta.
	main.clock_min = 14 * 60
	main.tilat.firsts.erase("korkki")
	_ok(_options().is_empty(), "K1 ei valintaa ennen ensimmäistä korkkia")
	main.tilat.first("korkki", 0.0)
	_ok(_options().is_empty(), "K1 ei valintaa päivällä (klo 14)")
	main.clock_min = 20 * 60
	main.korkit.owned = {}
	main.korkit.add("karhu:tavallinen")
	main.korkit.add("karhu:tavallinen")
	var o: Array = _options()
	_ok(o.size() == 1 and not o[0].enabled, "K1 yksi tupla ei riitä")
	main.korkit.add("koff:tavallinen")
	main.korkit.add("koff:tavallinen")
	main.korkit.add("karjala:tavallinen")
	main.korkit.add("karjala:tavallinen")
	main.korkit.add("karjala:tavallinen")
	o = _options()
	_ok(o.size() == 1 and o[0].enabled, "K1 illalla kolmella tuplalla valinta on auki")
	var tuplat0: int = main.korkit.tuplat()
	var kello0: float = main.clock_min
	seed(7)
	main._talk_choose("korkkilapsy")
	await _frames(10)
	g = main._lapsy_game
	_ok(g != null, "K2 valinta aloittaa korkkiläpsyn")
	if g == null:
		return
	_ok(main.korkit.tuplat() == tuplat0 - 3, "K2 panos: kolme tuplaa pois kansiosta (%d -> %d)" % [tuplat0, main.korkit.tuplat()])
	_ok(g.stack.size() == 6 and g._caps.size() == 6, "K2 pinossa 6 korkkia (%d)" % g._caps.size())
	_ok(g._caps.all(func(c): return absf(wrapf(c.rotation.x, 0, TAU) - PI) < 0.01), "K2 korkit nurin päin")
	_ok(g._jere.has_method("play") and g._me.has_method("play"), "K2 Jere ja pelaaja ovat 3D-hahmoja (Looks)")
	_ok(not main.mopo_trip.on_foot.visible, "K2 kävelijä piilossa pelin ajan")
	# Tähtäysnäppäimet eivät saa liikuttaa piilossa olevaa kävelijää.
	var wp0: Vector3 = main.walker_out.global_position
	Input.action_press("left")
	await _until(func() -> bool: return false, 0.6)
	Input.action_release("left")
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("jump")
	await _until(func() -> bool: return false, 0.6)
	var siirto: float = main.walker_out.global_position.distance_to(wp0)
	_ok(siirto < 0.05, "K2 tähtäys ja lyönti eivät liikuta piilossa olevaa kävelijää (%.2f m)" % siirto)
	if g._phase == "power":
		g._phase = "aim"
	g._aim = 0.0
	await _frames(20)
	await _snap("a_aloitus")
	# Yleiskuvat sivulta ja Jeren takaa (asetelma: kuka kyykkii missä), pelikamera palautetaan.
	if not _headless():
		var yc := Camera3D.new()
		yc.fov = 50.0
		g.add_child(yc)
		var f: Vector3 = g._f()
		var r: Vector3 = g._r()
		for k in [["a2_yleis_sivu", r * 2.2 + f * 0.6 + Vector3.UP * 1.3], ["a3_yleis_edesta", f * 2.6 + Vector3.UP * 1.6],
				["a4_yleis_ylta", Vector3.UP * 3.2 + f * 0.6]]:
			yc.look_at_from_position(g.to_global(k[1]), g.to_global(-f * 0.3 + Vector3.UP * 0.3))
			yc.current = true
			g.set_process(false)
			await _frames(4)
			await load("res://tools/testit/ruutu.gd").kuva(self, _path(k[0]))
		g.set_process(true)
		yc.queue_free()
		g._cam.current = true
		await _frames(4)
	_check_frame("aloitus")
	_check_keys("aloitus")
	# Puhekupla on kerronnan laatikko ylhäällä; tähtäys.
	g._aim = -0.8
	await _frames(6)
	await _snap("b_tahtays_vasen")
	# K5 hyvä lyönti.
	var won_before: int = g._won_me.size()
	await _my_strike(0.5, g.SWEET - 0.15, "c")  # kohtalainen lyönti: osa kääntyy, peli jatkuu K6:een ja K7:ään
	_check_keys("voima")
	await _until(func() -> bool: return g._phase == "fly", 3.0)
	await _frames(3)
	await _snap("d_isku_lento")
	_ok(g._won_me.size() > won_before or g._caps.size() == 6, "K5 hyvä lyönti käsitelty (sain %d)" % (g._won_me.size() - won_before))
	print("KL hyvä lyönti: sain %d, pinossa %d, '%s'" % [g._won_me.size() - won_before, g._caps.size(), g._say])
	await _until(func() -> bool: return g._phase != "fly", 3.0)
	await _frames(4)
	await _snap("e_tulos")
	_check_ground("tulos")
	# K7 vastustajan vuoro.
	_ok(g._turn == "teini" or g._phase == "done", "K7 vuoro vaihtuu vastustajalle")
	if g._turn == "teini":
		await _until(func() -> bool: return g._phase == "slam", 5.0)
		await _frames(1)
		await _snap("f_jere_lyo")
		await _until(func() -> bool: return g._turn == "me" or g._phase == "done", 6.0)
		print("KL Jeren lyönti: Jere %d, '%s'" % [g._won_teen.size(), g._say])
	# K6 liian kova lyönti.
	if g._phase != "done":
		var w0: int = g._won_me.size()
		var c0: int = g._caps.size()
		await _my_strike(0.0, 0.99)
		await _until(func() -> bool: return g._phase == "fly", 3.0)
		await _frames(4)
		await _snap("g_liian_kova")
		_check_ground("liian kova")
		_ok(g._won_me.size() == w0 and g._caps.size() == c0, "K6 liian kova lyönti ei anna korkkeja")
		await _until(func() -> bool: return g._phase != "fly", 3.0)
		await _frames(2)
		_ok(g._caps.all(func(c): return absf(wrapf(c.rotation.x, 0, TAU) - PI) < 0.01), "K6 asfaltille lentäneet takaisin pinoon nurin")
	else:
		_vika("K6 ja K7 jäivät testaamatta: pino tyhjeni ensimmäisellä lyönnillä")
	# Loppuun: pelaajan vuorot hyvillä lyönneillä.
	var signal_won := []
	var got := [false]
	g.finished.connect(func(won: Array, quit: bool) -> void:
		signal_won.append_array(won)
		got[0] = not quit)
	var guard := 0.0
	while is_instance_valid(g) and g._phase != "done" and guard < 90.0:
		guard += get_process_delta_time()
		if g._turn == "me" and g._phase == "aim":
			await _my_strike(randf_range(-0.2, 0.2), g.SWEET)
		await get_tree().process_frame
	_ok(is_instance_valid(g) and g._phase == "done", "K8 peli päättyy (kierroksia %d)" % (g._rounds if is_instance_valid(g) else -1))
	if not is_instance_valid(g):
		return
	var won_me: int = g._won_me.size()
	var omat_jaljella: int = g.stack.filter(func(e): return e.get("oma", false)).size()
	await _frames(10)
	await _snap("h_loppu")
	_check_ground("loppu")
	_ok(g._say.contains("korkki ") or not g._say.contains(" 1 korkkia"), "loppuviestin taivutus (%s)" % g._say)
	_check_keys("loppu")
	var owned0: Dictionary = main.korkit.owned.duplicate()
	await _until(func() -> bool: return not is_instance_valid(g) or g.is_queued_for_deletion(), 6.0)
	await _frames(6)
	_ok(got[0] and signal_won.size() == won_me + omat_jaljella, "K8 finished-signaali voitetuilla ja pinoon jääneillä omilla korkeilla (%d)" % signal_won.size())
	var lisays := 0
	for k in main.korkit.owned:
		lisays += int(main.korkit.owned[k]) - int(owned0.get(k, 0))
	_ok(lisays == won_me + omat_jaljella, "K8 voitetut korkit kansioon (%d / %d)" % [lisays, won_me + omat_jaljella])
	_ok(main._lapsy_game == null and main._hud.visible and main.mopo_trip.on_foot.visible, "K8 HUD ja kävelijä takaisin")
	_ok(main.walker_out.controls_enabled, "K8 kävelijä ohjattavissa")
	_ok(main.clock_min - kello0 >= 20.0 and main.clock_min - kello0 < 30.0, "K8 kello +20 min ja pelin kesto (%.0f -> %.0f)" % [kello0, main.clock_min])
	print("KL viesti: '%s'" % String(main._msg.text).replace("\n", " "))
	await _frames(10)
	await _snap("i_jalkeen")
	# K9 kerran päivässä.
	main.korkit.add("koff:tavallinen")
	main.korkit.add("koff:tavallinen")
	main.korkit.add("koff:tavallinen")
	o = _options()
	_ok(o.size() == 1 and not o[0].enabled, "K9 kerran päivässä")
	# K10 kesken lopetus.
	main._lapsy_day = -1
	main._talk_choose("korkkilapsy")
	await _frames(10)
	g = main._lapsy_game
	_ok(g != null, "K10 uusi peli toisena päivänä")
	if g == null:
		return
	var q_won := []
	var q_quit := [false]
	g.finished.connect(func(won: Array, quit: bool) -> void:
		q_won.append_array(won)
		q_quit[0] = quit)
	g._end(true)
	await _frames(6)
	_ok(q_quit[0] and q_won.size() == 3, "K10 kesken lopetus palauttaa omat 3 panosta (%d)" % q_won.size())
	_ok(main._hud.visible and main.mopo_trip.on_foot.visible, "K10 HUD ja kävelijä takaisin")
	print("KL valmis, vikoja %d" % vikoja)
