extends Node
## Kirjastoauto Neittävän pihatien päässä (#111 idea 4): scripts/kirjastoauto.gd, kirjastoauto_game.gd,
## main.gd _kirjastoauto_logic ja _start_kirjastoauto. Ajo: aja.sh scene kirjastoauto --nopea (kuvat <polku>_kirjastoauto_*.png).
## Tarkistaa: auto ei tule muuna päivänä eikä ennen kauppa-autoa, tulo keskiviikkona (kuljettaja ratissa), pysäkki (ovi
## auki, Maire oven vieressä, vihje), puhevalikko, hyllypelin vaiheet (palautus, varaus vihjeineen, Hilja edessä ja
## "anteeksi", väärä kirja, oikea kirja, oma laina, loppu), selän leveys ruudulla, palkinnot, repun laina ja lukeminen,
## toinen asiointi samana päivänä estetty, auton lähtö, aika loppuu, keskeytys ja botin läpipeluu.

const Game := preload("res://scripts/kirjastoauto_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KA OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kirjastoauto_" + suffix + ".png")
	return "user://kirjastoauto_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


## Leimaus hetki kerrallaan (peli pysäytettynä): käsi kahvalla ja Maire irti tiskistä ja sen tavaroista.
func _leimaus(g: Node) -> void:
	await _wait(g, func(): return g.leima_t() < 0.0, 600)
	g.set_process(false)
	for t: float in [0.28, 0.5, 0.79, 0.94]:
		g._leima_t = t
		g._tick_leima(0.0)
		await _frames(6)
		var m: Node3D = g._maire
		var o: Dictionary = m.get_meta("tanko_ote_r_%d" % roundi(Game.LEIMA_KAHVA_R * 10000.0))
		var kasi: Transform3D = m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone("hand_r"))
		var mm: float = 1000.0 * (kasi * (o.center as Vector3)).distance_to(g._stamp.global_transform * Game.LEIMA_KAHVA)
		_ok(mm <= 15.0, "leimaus %.2f s: käsi %.0f mm leimasimen kahvasta" % [t, mm])
		var n := Asento.solids(m, g._stage, 1.2)
		_ok(n == 0, "leimaus %.2f s: %d läpimenoa" % [t, n])
		await _snap("leima_%d" % roundi(t * 100.0))
	g.set_process(true)
	await _wait(g, func(): return g.leima_t() < 0.0, 600)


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


func _wait(g, cond: Callable, max_frames := 3000) -> bool:
	var n := 0
	while is_instance_valid(g) and not cond.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	return is_instance_valid(g) and cond.call()


func _has_item(id: String) -> bool:
	for it in main.inventory_items():
		if it.icon == id:
			return true
	return false


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main._note.visible = false
	main.tilat.firsts.erase("kirjastoauto")
	main.mokki.ensure_built()  # testi menee mökille ilman taksia (maan törmäys ja Santtu vasta rakennetulla mökillä)
	await _frames(5)
	var Mokki = main.Mokki
	var mokki: Node3D = main.mokki
	var ka: Node3D = main.kirjastoauto
	_ok(ka != null and ka.state == "away" and not ka.visible, "auto on poissa aluksi")
	var w0: Vector3 = mokki.to_global(Mokki.RIDE_LOCAL + Vector3(6.0, 0, 3.0))
	main.walker_out.global_position = Vector3(w0.x, mokki.global_position.y + Mokki.h(Mokki.RIDE_LOCAL.x + 6.0, Mokki.RIDE_LOCAL.z + 3.0) + 0.5, w0.z)
	main.clock_min = 12.0 * 60.0
	main._kirjastoauto_day = -1
	main._kirjastoauto_asiointi_day = -1
	main._kirjastoauto_laina = ""

	# --- V-286: Santtu kertoo autosta ennalta (tiistaina huomisesta, keskiviikkona ennen autoa), kerran päivässä.
	main.day = 2  # tiistai
	main._today.clear()
	var v_ti: String = main._kirjastoauto_vihje()
	var v_toisto: String = main._kirjastoauto_vihje()
	main.day = 3  # keskiviikko
	main._today.clear()
	var v_ke: String = main._kirjastoauto_vihje() if main.mokki.puuhat.working() else main._santtu_chat_line()
	main._today.clear()
	main.clock_min = 20.0 * 60.0  # keskiviikkoiltana auto ei enää tule: ei ennakkotietoa
	var v_ilta: String = main._kirjastoauto_vihje()
	main.clock_min = 12.0 * 60.0
	main._kirjastoauto_day = main.day  # auto jo tullut tänään: ei enää ennakkotietoa
	main._today.clear()
	var v_kayty: String = main._kirjastoauto_vihje()
	main._kirjastoauto_day = -1
	main.day = 4  # torstai
	main._today.clear()
	var v_to: String = main._kirjastoauto_vihje()
	main._today.clear()
	print("KA Santun ennakkotieto: ti '%s', ke '%s'" % [v_ti, v_ke])
	_ok(v_ti == main.Kirjastoauto.SANTTU_HUOMENNA and v_toisto == "" and v_ke == main.Kirjastoauto.SANTTU_TANAAN
		and v_ilta == "" and v_kayty == "" and v_to == "",
		"Santtu kertoo kirjastoautosta ti ja ke kerran päivässä (toisto '%s', ke-ilta '%s', auto käynyt '%s', to '%s')" % [
		v_toisto, v_ilta, v_kayty, v_to])

	# --- Väärä päivä ja kauppa-auto käymättä: ei tule.
	main.day = 2  # tiistai
	main._kauppa_auto_day = main.day
	main._kirjastoauto_t = main.KIRJASTOAUTO_DELAY
	await _frames(10)
	_ok(ka.state == "away", "tiistaina auto ei tule")
	main.day = 3  # keskiviikko
	_ok(main._weekday() == main.KIRJASTOAUTO_PAIVA, "päivä 3 on keskiviikko")
	main._kauppa_auto_day = main.day - 1
	main._kauppa_auto_t = 0.0
	main._kirjastoauto_t = main.KIRJASTOAUTO_DELAY
	await _frames(10)
	_ok(ka.state == "away", "ei tule ennen kauppa-autoa")
	main._kauppa_auto_day = main.day
	main.clock_min = 21.0 * 60.0
	await _frames(10)
	_ok(ka.state == "away", "ei tule illalla klo 21")
	main.clock_min = 12.0 * 60.0
	await _frames(10)
	_ok(ka.state == "coming", "keskiviikkona kauppa-auton jälkeen auto lähtee tulemaan (%s)" % ka.state)

	# --- Tulo: lähikuva ajossa (Maire ratissa, ovi kiinni).
	var t0 := Time.get_ticks_msec()
	var tuli_kuva := false
	Engine.time_scale = 4.0
	# Raja on vain jumin varalta: kuormitetulla koneella ilman näytönohjainta matka ja kaksi kuvaa vievät yli 90 s.
	while ka.state != "parked" and Time.get_ticks_msec() - t0 < 300000:
		await get_tree().process_frame
		if not tuli_kuva and ka.state == "coming" and ka._i == ka._path.size() - 1 and ka.position.distance_to(ka._path[-1]) < 16.0:
			tuli_kuva = true
			ka.set_process(false)
			_ok(ka._driver.visible and not ka.seller.visible and ka._door.visible, "ajossa kuljettaja ratissa ja ovi kiinni")
			var tc := Camera3D.new()
			main.add_child(tc)
			var kb: Basis = ka.global_basis
			tc.look_at_from_position(ka.global_position - kb.z * 9.0 - kb.x * 2.6 + Vector3(0, 2.3, 0), ka.global_position + Vector3(0, 1.6, 0) - kb.z * 2.0)
			tc.current = true
			await _snap("tulee")
			tc.look_at_from_position(ka.global_position - kb.z * 6.2 - kb.x * 0.3 + Vector3(0, 2.0, 0), ka.global_position + Vector3(0, 1.75, 0) - kb.z * 3.0 - kb.x * 0.5)
			await _frames(2)
			await _snap("kuski")
			tc.queue_free()
			ka.set_process(true)
	Engine.time_scale = 1.0
	_ok(tuli_kuva, "tulokuva otettu")
	_ok(ka.state == "parked", "auto pysäkillä (%s, %.0f s)" % [ka.state, (Time.get_ticks_msec() - t0) / 1000.0])
	if ka.state != "parked":
		return
	_ok(main._msg.text.contains("Kirjastoauto") and main._msg.text.contains("Santtu:"), "saapumisviesti ('%s')" % main._msg.text)
	# V-286 (7): pysäkillä tallennettu tilanne päästää auton jatkossa uudelleen (auton tila ei tallennu).
	var tila_ka: Dictionary = main._tilanne_nyt()
	_ok(int(tila_ka.get("_kirjastoauto_day", main.day)) != main.day and main._kirjastoauto_day == main.day,
		"pysäkillä tallennettu: auto saa tulla jatkossa uudelleen (tallennettu päivä %s, peli %d) (V-286 7)" % [tila_ka.get("_kirjastoauto_day"), main._kirjastoauto_day])
	_ok(ka.seller.visible and not ka._driver.visible and not ka._door.visible and ka._aukko.visible, "pysäkillä ovi auki, Maire oven vieressä, ratti tyhjä")
	# V-226 (d): kaukaa huudettu repliikki tulee viestinä, kun puhujan kupla on kamerasta näkyvyysetäisyyden takana.
	var vanha_cam := get_viewport().get_camera_3d()
	var hc := Camera3D.new()
	main.add_child(hc)
	hc.global_position = mokki.to_global(Mokki.DOCK_LOCAL + Vector3(0, 3, 0))
	hc.current = true
	main._huuto_kaukaa(ka, "Kirjastoauton Maire", "Testihuuto kaukaa")
	var kaukaa_ok: bool = main._msg.text.contains("Testihuuto kaukaa") or str(main._msg_queue).contains("Testihuuto kaukaa")
	hc.global_position = mokki.to_global(ka.door_pos() + Vector3(0, 2, 3))
	main._huuto_kaukaa(ka, "Kirjastoauton Maire", "Testihuuto lahelta")
	var lahelta: bool = main._msg.text.contains("Testihuuto lahelta") or str(main._msg_queue).contains("Testihuuto lahelta")
	_ok(kaukaa_ok and not lahelta, "kaukaa huuto viestinä (laiturilta %s), lähellä ei (%s) (V-226 d)" % [kaukaa_ok, lahelta])
	main._msg_queue = main._msg_queue.filter(func(q) -> bool: return not str(q).contains("Testihuuto"))
	if vanha_cam != null:
		vanha_cam.current = true
	hc.queue_free()
	var dp: Vector3 = mokki.to_global(ka.door_pos())
	var kg: Vector3 = mokki.to_global(ka.position)
	main.walker_out.global_position = dp + Vector3(0, 0.5, 0)
	main.walker_out.rotation.y = main.B.yaw_to(kg - dp)
	var cam := Camera3D.new()
	main.add_child(cam)
	var kx: Vector3 = ka.global_basis.x
	var kz: Vector3 = ka.global_basis.z
	cam.look_at_from_position(kg + kx * 11.0 - kz * 1.0 + Vector3(0, 2.4, 0), kg + Vector3(0, 1.5, 0))
	cam.current = true
	await _frames(20)
	print("KA vihje '%s', matka ovelle %.2f" % [main._hint.text, main.walker_out.global_position.distance_to(dp)])
	_ok(main._hint.text != "", "puhevihje oven edessä")
	await _snap("pysakki")
	cam.look_at_from_position(kg + kx * 6.5 - kz * 0.2 + Vector3(0, 1.8, 0), kg - kz * 2.4 + kx * 1.2 + Vector3(0, 1.4, 0))
	await _frames(4)
	await _snap("ovi")
	cam.look_at_from_position(kg - kz * 10.0 + kx * 3.5 + Vector3(0, 2.2, 0), kg + Vector3(0, 1.5, 0))
	await _frames(4)
	await _snap("edesta")
	cam.look_at_from_position(kg + kz * 10.0 - kx * 4.0 + Vector3(0, 2.6, 0), kg + Vector3(0, 1.5, 0))
	await _frames(4)
	await _snap("takaa")
	cam.queue_free()
	await _frames(3)

	# --- Puhevalikko ja autoon nousu.
	main._talk_open("kirjastoauto", ka.seller)
	var opts: Array = main._talk_options()
	print("KA valikko: %s" % str(opts.map(func(o): return o.text + ("" if o.enabled else " [" + o.reason + "]"))))
	_ok(opts.any(func(o): return o.id == "kirjastoauto_sisaan" and o.enabled), "valikossa: nouse autoon")
	await _frames(10)
	await _snap("valikko")
	var c0: float = main.clock_min
	main._talk_choose("kirjastoauto_sisaan")
	await _frames(20)
	var g: Node = main._kirjastoauto_game
	_ok(is_instance_valid(g), "hyllypeli käynnistyi")
	if not is_instance_valid(g):
		return
	_ok(not main.walker_out.controls_enabled, "ohjaus pois pelin ajaksi")  # HUD on testiajossa aina piilossa (kuvat)
	var res := {}
	g.finished.connect(func(r: Dictionary) -> void: res.merge(r))
	_ok(g.phase() == "palautus", "alkaa palautuksella")
	print("KA selän leveys %.0f px, varaus '%s' paikassa %s" % [g.book_px(), g.varaus_nimi, g.target()])
	_ok(g.book_px() >= 40.0, "kirjan selkä vähintään 40 px (%.0f)" % g.book_px())
	await _snap("palautus")
	var wt: float = ka.wait_t
	await _frames(30)
	_ok(is_equal_approx(ka.wait_t, wt), "auton odotus ei kulu pelin aikana")
	g.press("interact")
	await _frames(40)
	await _snap("leima")
	_ok(g.leima_t() > 0.0, "leimaus käynnissä")
	_ok(await _wait(g, func(): return g.phase() == "varaus", 2000), "palautuksen jälkeen varauksen haku")
	_ok(g.hints() == 1 and g.bubble().contains(g.varaus_nimi), "ensimmäinen vihje: nimi ja hylly ('%s')" % g.bubble())
	await _frames(10)
	await _snap("varaus")
	await _leimaus(g)

	# --- Hilja edessä: kirjaa ei saa, "anteeksi" siirtää.
	g.hilja_to(1)
	await _wait(g, g.hilja_still, 600)
	var bc := -1
	for c in Game.COLS:
		if g.blocked(c, 2) and Vector2i(c, 2) != g.target():
			bc = c
			break
	_ok(bc >= 0, "Hilja peittää osan hyllystä")
	_ok(not g.blocked(maxi(bc, 0), 0), "ylin rivi näkyy Hiljan yli")
	g.set_cursor(bc, 2)
	await _frames(20)
	var tl: float = g.time_left()
	g.press("interact")
	await _frames(5)
	_ok(g.wrongs() == 0 and g.phase() == "varaus" and g.bubble().contains("Hetki"), "peitettyä kirjaa ei saa ('%s')" % g.bubble())
	_ok(tl - g.time_left() < 1.0, "peitetty kirja ei vie aikaa")
	await _snap("edessa")
	g.press("bell")
	await _frames(5)
	_ok(g.bubble().contains("anteeksi"), "Hilja vastaa ('%s')" % g.bubble())
	await _wait(g, g.hilja_still, 600)
	_ok(not g.blocked(bc, 2), "anteeksi: Hilja siirtyi pois edestä")
	await _frames(10)
	await _snap("vaisti")

	# --- Väärä kirja: aikaa pois ja seuraava vihje.
	var wc := Vector2i(0, 0) if g.target() != Vector2i(0, 0) else Vector2i(1, 0)
	g.set_cursor(wc.x, wc.y)
	await _frames(30)
	tl = g.time_left()
	# Toinen vihje tulee myös ajan mukaan (Game.HINT_AT, 14 s): Hiljan odotukset voivat ehtiä viedä sen, joten väärä
	# kirja antaa seuraavan vihjeen siitä, mihin oli päästy.
	var h0: int = g.hints()
	g.press("interact")
	await _frames(3)
	_ok(g.wrongs() == 1 and g.hints() == mini(h0 + 1, 3), "väärä kirja: virhe ja seuraava vihje (%d, vihjeet %d -> %d)" % [g.wrongs(), h0, g.hints()])
	_ok(tl - g.time_left() >= Game.WRONG_COST - 0.1, "väärä kirja vie %.0f s (%.1f)" % [Game.WRONG_COST, tl - g.time_left()])
	_ok(g.bubble().contains(g._hint_text(mini(h0, 2))), "väärän kirjan jälkeen Maire antaa vihjeen ('%s')" % g.bubble())
	_ok(g._hint_text(1).contains("selkä"), "toinen vihje kertoo selän värin ('%s')" % g._hint_text(1))
	await _frames(10)
	await _snap("vaara")

	# --- Oikea kirja.
	g.hilja_to(4)
	await _wait(g, g.hilja_still, 900)
	var tg: Vector2i = g.target()
	_ok(not g.blocked(tg.x, tg.y), "hyllyn päässä Hilja ei peitä varausta")
	g.set_cursor(tg.x, tg.y)
	await _frames(25)
	await _snap("kohdalla")
	g.press("interact")
	await _wait(g, func(): return not g.busy(), 2000)
	await _snap("loytyi")
	_ok(await _wait(g, func(): return g.phase() == "oma", 2000), "varaus löytyi: oma laina seuraavaksi")
	await _frames(15)
	await _snap("oma")
	g.set_cursor(13, 0)
	await _frames(25)
	await _snap("oma_valinta")
	g.press("interact")
	_ok(await _wait(g, func(): return g.phase() == "loppu", 2000), "oma laina: loppu")
	await _wait(g, func(): return not g.busy(), 2000)
	await _frames(10)
	await _snap("loppu")
	g.press("interact")
	await _frames(10)
	_ok(not is_instance_valid(g) or g.is_queued_for_deletion(), "peli sulkeutui")
	print("KA tulos %s" % str(res))
	_ok(bool(res.get("varaus", false)) and String(res.get("oma", "")) == "Seitsemän veljestä" and int(res.get("vaarat", 0)) == 1, "tulos: varaus, oma laina, 1 väärä")
	_ok(main.walker_out.controls_enabled, "ohjaus takaisin")
	_ok(main._kirjastoauto_asiointi_day == main.day, "asiointi kirjattu päivälle")
	var tl2: Dictionary = main._tilanne_nyt()
	_ok(int(tl2.get("_kirjastoauto_day", -1)) == main.day, "asioinnin jälkeen tallennettu: auto ei tule uudelleen (%s) (V-286 7)" % tl2.get("_kirjastoauto_day"))
	# Sama kauppa-autolle: pysäkillä tallennettu kauppa-auto saa tulla jatkossa uudelleen (tila käsin, palautetaan heti).
	var kst: String = main.kauppa_auto.state
	main.kauppa_auto.state = "parked"
	var tl3: Dictionary = main._tilanne_nyt()
	main.kauppa_auto.state = kst
	_ok(int(tl3.get("_kauppa_auto_day", main.day)) == -1, "pysäkillä tallennettu kauppa-auto saa tulla uudelleen (%s) (V-286 7)" % tl3.get("_kauppa_auto_day"))
	_ok(main.clock_min - c0 >= main.KIRJASTOAUTO_MIN and main.clock_min - c0 < main.KIRJASTOAUTO_MIN + 20.0, "kello +%d min (%.0f)" % [int(main.KIRJASTOAUTO_MIN), main.clock_min - c0])
	_ok(main._kirjastoauto_laina.contains("Seitsemän veljestä") and _has_item("kirjastokirja"), "oma laina repussa ('%s')" % main._kirjastoauto_laina)
	_ok("kirjastoauto" in main.tilat.firsts, "ensimmäinen kerta kirjattu")
	_ok(main._msg.text.contains("Santun varaus mukana"), "tulosviesti ('%s')" % main._msg.text)
	_ok(ka.state == "leaving", "auto lähtee asioinnin jälkeen (%s)" % ka.state)
	await _frames(30)
	await _snap("lahtee")
	_ok(not main._start_kirjastoauto(), "toinen asiointi samana päivänä estetty")

	# --- Lainan lukeminen repusta: kerran päivässä.
	var c1: float = main.clock_min
	main.tilat.add("stressi", -0.3 - main.tilat.value("stressi"))  # keskelle, jotta muutos näkyy kumpaankin suuntaan
	main.use_item("kirjastokirja")
	_ok(main.tilat.value("stressi") > -0.3, "lukeminen rauhoittaa (stressi %.2f, suurempi on parempi)" % main.tilat.value("stressi"))
	_ok(is_equal_approx(main.clock_min - c1, 30.0) and main._msg.text.contains("Luit puoli tuntia"), "lukeminen: puoli tuntia ('%s')" % main._msg.text)
	main.use_item("kirjastokirja")
	_ok(is_equal_approx(main.clock_min - c1, 30.0) and main._msg.text.contains("luit jo tänään"), "toinen lukukerta samana päivänä ei kulu ('%s')" % main._msg.text)

	# --- Auto ajaa pois.
	Engine.time_scale = 4.0
	t0 = Time.get_ticks_msec()
	while ka.state != "away" and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	Engine.time_scale = 1.0
	_ok(ka.state == "away" and not ka.visible, "auto poistui (%s)" % ka.state)
	await _frames(10)
	_ok(ka.state == "away", "ei tule samana päivänä uudestaan")

	# --- Aika loppuu varausta etsiessä: varaus jää, edellinen oma laina palautuu.
	_ok(main._start_kirjastoauto(true), "pakotettu aloitus (testi)")
	g = main._kirjastoauto_game
	var res2 := {}
	g.finished.connect(func(r: Dictionary) -> void: res2.merge(r))
	await _frames(10)
	g.press("interact")
	await _wait(g, func(): return g.phase() == "varaus", 2000)
	g.set_time(0.4)
	_ok(await _wait(g, func(): return g.phase() == "loppu", 2000), "aika loppui: loppu")
	await _wait(g, func(): return not g.busy(), 2000)
	await _frames(10)
	await _snap("aika_loppui")
	g.press("interact")
	await _frames(10)
	_ok(not bool(res2.get("varaus", true)) and String(res2.get("oma", "x")) == "", "aika loppui: ei varausta, ei lainaa (%s)" % str(res2))
	_ok(main._kirjastoauto_laina == "" and not _has_item("kirjastokirja"), "edellinen oma laina palautui")
	_ok(main._msg.text.contains("jäi autoon"), "viesti: varaus jäi ('%s')" % main._msg.text)

	# --- Keskeytys.
	main._start_kirjastoauto(true)
	g = main._kirjastoauto_game
	await _frames(10)
	main._kirjastoauto_asiointi_day = -1
	g.quit()
	await _frames(5)
	_ok(main.walker_out.controls_enabled and main._kirjastoauto_asiointi_day == -1, "keskeytys: ohjaus takaisin, asiointia ei kirjattu")

	# --- Botti pelaa läpi (koko kulku ilman testin ohjausta).
	main._start_kirjastoauto(true)
	g = main._kirjastoauto_game
	g.bot = true
	var res3 := {}
	g.finished.connect(func(r: Dictionary) -> void: res3.merge(r))
	var n := 0
	while is_instance_valid(g) and res3.is_empty() and n < 6000:
		await get_tree().process_frame
		n += 1
	print("KA botti %d ruutua: %s" % [n, str(res3)])
	_ok(bool(res3.get("varaus", false)) and String(res3.get("oma", "")) != "" and float(res3.get("aikaa", 0.0)) > 20.0, "botti ehtii: varaus ja oma laina, aikaa jäi yli 20 s")
	print("KA valmis, vikoja %d" % vikoja)
