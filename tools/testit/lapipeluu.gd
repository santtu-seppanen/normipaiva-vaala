extends SceneTree
## Tarinan läpipeluu uudesta pelistä (ei tallennusta): päävalikko -> "Aloita peli" -> alkuvideo -> avauskohtaus ->
## luku 1 Arki oikeilla näppäinpainalluksilla (siirrot kohteelle teleporttina). Kirjaa vihjeet, viestit ja virheet ja
## ottaa kuvat KUVA-kansioon. Ajo (tyhjä HOME = uusi peli):
## HOME=$(mktemp -d) KUVA=/tmp/lp godot --path . --script tools/testit/lapipeluu.gd
var Mokki: GDScript

var main: Node
var kuva := ""
var _n := 0
var _hint_prev := ""
var _msg_prev := ""
var vaihe := "alku"
var t0 := 0


func _initialize() -> void:
	Mokki = load("res://scripts/mokki.gd")
	kuva = OS.get_environment("KUVA")
	if kuva != "":
		DirAccess.make_dir_recursive_absolute(kuva)
	print("LP tallennus on: %s" % FileAccess.file_exists("user://normipaiva.cfg"))
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	t0 = Time.get_ticks_msec()
	_aja.call_deferred()


func _process(_d: float) -> bool:
	var m: Node = current_scene
	if m == null or m.get("_hint") == null:
		return false
	var h: String = m._hint.text if is_instance_valid(m._hint) else ""
	if h != _hint_prev and h.strip_edges() != "":
		print("LP [%s] vihje: %s" % [vaihe, h.replace("\n", " | ")])
	_hint_prev = h
	var g: String = m._msg.text if is_instance_valid(m._msg) and m._msg.visible else ""
	if g != _msg_prev and g.strip_edges() != "":
		print("LP [%s] viesti: %s" % [vaihe, g.replace("\n", " | ")])
	_msg_prev = g
	return false


func _f(n := 1) -> void:
	for i in n:
		await process_frame


func _s(sek: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sek * 1000.0:
		await process_frame


func _kuva(nimi: String) -> void:
	await _f(2)
	_n += 1
	if kuva != "":
		root.get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [kuva, _n, nimi])
	print("LP kuva %02d_%s (%.0f s)" % [_n, nimi, (Time.get_ticks_msec() - t0) / 1000.0])


## Oikea syöte: tapahtuma (keskusteluikkunat lukevat _input:ssa) ja toiminnon tila (pelilogiikka lukee Inputista).
func _paina(a: String) -> void:
	var e := InputEventAction.new()
	e.action = a
	e.pressed = true
	Input.parse_input_event(e)
	await _f(2)
	var r := InputEventAction.new()
	r.action = a
	r.pressed = false
	Input.parse_input_event(r)
	await _f(3)


func _nappi(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await _f(2)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _f(3)


## Keskustelun rivi i nuolilla ja Enterillä (rivejä ei numeroida).
func _puhevalinta(i: int) -> void:
	var box = main._talk_box
	for k in 40:
		if box._sel == i:
			break
		await _nappi(KEY_DOWN)
	await _nappi(KEY_ENTER)


func _sisalla(local: Vector3) -> void:
	main.mokki_int.walker.position = Vector3(local.x, main.mokki_int.walker.position.y, local.z)
	main.mokki_int.walker.velocity = Vector3.ZERO
	await _f(10)


## Odottaa, kunnes ehto täyttyy tai aika loppuu; false = jumi.
func _odota(ehto: Callable, max_s: float, mita: String) -> bool:
	var t := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t > max_s * 1000.0:
			print("TESTI VIKA jumi: %s (%.0f s)" % [mita, max_s])
			return false
		await process_frame
	print("LP %s %.1f s" % [mita, (Time.get_ticks_msec() - t) / 1000.0])
	return true


func _mene(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO
	await _f(10)


func _paivakirja() -> void:
	print("LP liput: %s" % str(main.quests.tarina.liput.keys()))


func _aja() -> void:
	# 1. Päävalikko ja "Aloita peli" (JATKA=1: "Jatka peliä" tallennuksesta ja suoraan osaan 2).
	if not await _odota(func() -> bool: return main.get("menu") != null and main.menu.visible, 30, "valikko näkyy"):
		quit(1)
		return
	await _s(1.0)
	await _kuva("valikko")
	if OS.get_environment("JATKA") != "":
		(main.menu._box.find_children("*", "Button", false, false)[0] as Button).pressed.emit()
		await _odota(func() -> bool: return main.ladattu and not main.menu.visible, 300, "jatka: lataus")
		await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 60, "jatka: pihalla")
		await _s(2.0)
		await _kuva("jatka")
		print("LP jatka: hommat %s, yöt %d, viesti '%s'" % [main.hommat.tasks, main.hommat.nights, main._msg.text])
		if main.hommat.nights >= 1 and main.hommat.tasks.is_empty():
			print("TESTI VIKA jatka: päivän hommat katosivat")
		await _osa2()
		print("LP valmis %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
		main.lopeta_peli()
		return
	var t_uusi := Time.get_ticks_msec()
	(main.menu._box.find_children("*", "Button", false, false)[0] as Button).pressed.emit()
	vaihe = "lataus"
	await _odota(func() -> bool: return not is_instance_valid(main) or current_scene != main, 300, "uusi peli: kohtaus vaihtuu")
	if Time.get_ticks_msec() - t_uusi > 5000:  # ilman tallennusta valikko ei rakenna maailmaa, joten lataus alkaa heti
		print("TESTI VIKA uusi peli odotti päävalikon taustalatausta %.0f s (V-229)" % ((Time.get_ticks_msec() - t_uusi) / 1000.0))
	await _f(2)
	main = current_scene
	await _s(3.0)
	await _kuva("alkuvideo")
	# 2. Lataus ja alkuvideo: ohitetaan, kun lataus on valmis.
	await _odota(func() -> bool: return main.ladattu, 300, "lataus valmis")
	await _kuva("ladattu")
	if is_instance_valid(main._alkuvideo):
		await _paina("interact")
		await _odota(func() -> bool: return not is_instance_valid(main._alkuvideo), 10, "alkuvideo ohi")
	vaihe = "avaus"
	await _s(1.5)
	await _kuva("avaus_1")
	await _s(4.0)
	await _kuva("avaus_2")
	# Avauskohtaus: odotetaan ilman ohitusta (pelaaja katsoo), kuvia välillä.
	var t := Time.get_ticks_msec()
	var k := 3
	while (main.cutscene.busy or main.state != "ulkona") and Time.get_ticks_msec() - t < 120000:
		await _s(6.0)
		await _kuva("avaus_%d" % k)
		k += 1
	print("LP avauksen jälkeen tila %s, cutscene %s, %.0f s" % [main.state, main.cutscene.busy, (Time.get_ticks_msec() - t) / 1000.0])
	vaihe = "esittely"
	await _kuva("pihalla")
	# 3. Ensimmäinen ilta (prologi, arki.gd): klo 19, Santtu tulee vastaan takapihalle ja huikkaa.
	print("LP alku: kello %.0f (odotus %.0f), HUD '%s'" % [main.clock_min, main.ALKU_KELLO, main._stats.text.replace("\n", " | ")])
	if absf(main.clock_min - main.ALKU_KELLO) > 30.0:
		print("TESTI VIKA uusi peli ei alkanut illalla (kello %.0f)" % main.clock_min)
	await _odota(func() -> bool: return main.quests.tarina.lippu("santtu_vastassa"), 20, "Santtu lähtee vastaan")
	await _odota(func() -> bool: return main.mokki._bubble.text == main.ArkiRepliikit.VASTAAN, 30, "Santun huikkaus")
	await _s(1.0)
	await _kuva("santtu_vastaan")
	# 4. Santun puheille: ensimmäinen puhe avaa illan askareet (ilta_auki), "Mitäs nyt tehtäis?" kertoo ne uudelleen.
	vaihe = "santtu"
	await _mene(main.mokki.santtu.position + Vector3(0, 0, 1.4))
	await _kuva("santun_luona")
	await _paina("interact")
	await _s(1.5)
	await _kuva("santtu_puhe")
	print("LP ensimmäinen puhe: ilta_auki %s" % main.quests.tarina.lippu("ilta_auki"))
	if not main.quests.tarina.lippu("ilta_auki"):
		print("TESTI VIKA ensimmäinen puhe ei avannut iltaa")
	await _puhevalinta(0)  # Mitäs nyt tehtäis?
	await _s(1.5)
	await _kuva("santtu_mitas_nyt")
	await _paina("ui_cancel")
	await _s(1.0)
	_paivakirja()
	# 5. Halot pinosta nuotiolle.
	vaihe = "halko"
	await _mene(Mokki.HALKO_LOCAL)
	await _kuva("halkopino")
	await _paina("interact")
	await _s(1.0)
	await _kuva("halko_sylissa")
	await _mene(Mokki.NUOTIO_LOCAL + Vector3(0, 0, 1.2))
	await _paina("interact")
	await _s(1.0)
	await _kuva("nuotio")
	print("LP halot: arki_halko %s" % ("arki_halko" in main.tilat.firsts))
	# 6. Iltakahvit tuvan keittimellä ja kuppi Santulle.
	vaihe = "tupa"
	await _mene(Mokki.DOOR_LOCAL)
	await _paina("interact")
	await _odota(func() -> bool: return main.state != "ulkona", 10, "tupaan")
	await _s(1.5)
	await _kuva("tupa")
	var mi = main.mokki_int
	await _sisalla(mi.SPOTS.kahvi[0])
	print("LP tupa vihje: %s" % mi.hint)
	await _paina("interact")
	await _s(3.0)
	await _kuva("kahvi")
	await _sisalla(mi.SPOTS.ovi[0])
	await _paina("interact")
	await _odota(func() -> bool: return main.state == "ulkona", 10, "ulos kupin kanssa")
	print("LP kuppi kädessä: %s" % main._carry)
	await _mene(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.6))
	await _paina("interact")
	await _s(1.0)
	await _puhevalinta(0)  # Anna kahvit
	await _s(1.5)
	await _kuva("kahvit_santulle")
	await _paina("ui_cancel")
	await _s(1.0)
	print("LP kahvit: ilta_kahvi %s, vaihe '%s'" % [main.quests.tarina.lippu("ilta_kahvi"), main.arki.vaihe()])
	# 7. Kannolle (Santun ensimmäinen kalja, V-231) ja lappujuttu.
	vaihe = "kanto"
	await _mene(Mokki.GUEST_LOCAL + Vector3(0, 0, -0.6))
	await _paina("interact")
	await _s(8.0)
	await _kuva("kannolla")
	print("LP kanto: arki_kalja %s, lappujuttu %s" % ["arki_kalja" in main.tilat.firsts, (main.arki.ilta_rivit & 2) != 0])
	await _paina("interact")
	await _s(1.0)
	# 8. Nukkumaan kerrossänkyyn; aamulla heippalappu ja Santtu Vaalassa klo 12 asti.
	vaihe = "yo"
	await _mene(Mokki.DOOR_LOCAL)
	await _paina("interact")
	await _odota(func() -> bool: return main.state != "ulkona", 10, "tupaan")
	await _sisalla(mi.SPOTS.sanky[0])
	print("LP sänky vihje: %s" % mi.hint)
	var paiva0: int = main.day
	await _paina("interact")
	await _s(2.0)
	await _kuva("nukkumaan")
	await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 60, "aamu")
	await _s(2.0)
	await _kuva("aamu_heippalappu")
	print("LP päivä %s -> %s, heippalappu %s, Santtu poissa %s" % [paiva0, main.day, main.quests.tarina.lippu("heippalappu"),
		main.arki.santtu_poissa()])
	if not main.quests.tarina.lippu("heippalappu"):
		print("TESTI VIKA heippalappu ei tullut aamulla")
	_paivakirja()
	print("LP liput: %s" % str(main.quests.tarina.liput.keys()))
	# 9. Päiväkirja.
	vaihe = "paivakirja"
	await _paina("journal")
	await _s(1.0)
	await _kuva("paivakirja")
	await _paina("journal")
	await _osa2()
	print("LP valmis %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if main.has_method("lopeta_peli"):
		main.lopeta_peli()
	else:
		quit()


# --- Osa 2: hommapäivät ----------------------------------------------------------------------------------------------

func _hiiri(pos: Vector2, mask := 0) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_mask = mask
	Input.parse_input_event(ev)
	await process_frame


func _nappain(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.position = pos
	ev.global_position = pos
	ev.button_index = button
	ev.pressed = pressed
	Input.parse_input_event(ev)
	await process_frame


func _klikkaa(pos: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	await _hiiri(pos)
	await _nappain(pos, true, button)
	await _nappain(pos, false, button)


func _korjauspeli() -> Node:
	for c in main.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("saunakorjaus_game.gd"):
			return c
	return null


## Lauteiden lankut: 3D-peli saunan sisällä (lauteet_game.gd, mökin lapsi) pelin omilla toiminnoilla loppuun ja F.
func _lauteet() -> void:
	var g: Node3D = null
	for c in main.mokki.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("lauteet_game.gd"):
			g = c
	if g == null:
		print("TESTI VIKA korjaus lauteet: peli ei auennut (vihje '%s')" % main._hint.text)
		await _kuva("korjaus_lauteet_ei")
		return
	await _s(0.5)
	await _kuva("korjaus_lauteet")
	var auto: GDScript = load("res://tools/testit/laituri_auto.gd")
	var iskut: int = await auto.pelaa(g)
	if iskut < 0:
		print("TESTI VIKA korjaus lauteet: peli ei valmistunut")
	print("LP korjaus lauteet: iskuja %d, peukaloon %d" % [iskut, g.thumbs if is_instance_valid(g) else -1])
	if is_instance_valid(g):
		await _s(1.0)
		await _kuva("korjaus_lauteet_lopussa")
		await _paina("mount")
		await _s(1.0)
		if is_instance_valid(g) and not g._done:
			print("TESTI VIKA korjaus lauteet: peli jäi auki")
			g._quit()
			await _s(1.0)


## Kiuaskivien keruu (kivet_game.gd) tai vaihto (kiuas_game.gd): 3D-peli mökin lapsena, pelin omilla toiminnoilla loppuun.
func _kivipeli(step: String) -> void:
	var g: Node3D = null
	for c in main.mokki.get_children():
		if c.get_script() != null and c.get_script().resource_path.ends_with("kivet_game.gd" if step == "kivet" else "kiuas_game.gd"):
			g = c
	if g == null:
		print("TESTI VIKA korjaus %s: peli ei auennut (vihje '%s')" % [step, main._hint.text])
		await _kuva("korjaus_%s_ei" % step)
		return
	await _s(0.5)
	await _kuva("korjaus_%s" % step)
	var valmis := false
	if step == "kivet":
		valmis = await load("res://tools/testit/kivet_auto.gd").pelaa(g) >= 0
	else:
		valmis = await load("res://tools/testit/kiuas_auto.gd").pelaa(g)
	if not valmis:
		print("TESTI VIKA korjaus %s: peli ei valmistunut" % step)
	if is_instance_valid(g):
		await _kuva("korjaus_%s_lopussa" % step)
	for i in 600:  # peli sulkeutuu itse, kun työ on valmis
		if not is_instance_valid(g) or g._done:
			break
		await process_frame
	if is_instance_valid(g) and not g._done:
		print("TESTI VIKA korjaus %s: peli jäi auki" % step)
		g._quit()
	await _s(1.0)
	print("LP korjaus %s: kädessä '%s', kiuas %s" % [step, main._carry, main.mokki.kiuas])


## Savusaunan korjaus pelaten (sama tapa kuin main.gd saunakorjaus_pelaa): paikalle, E ja minipeli hiirellä.
func _saunakorjaus() -> void:
	var paikat := {"kivet": Mokki.KIVI_LOCAL, "kiuas": Mokki.KORJAUS_IN_LOCAL, "lauteet": Mokki.KORJAUS_IN_LOCAL,
		"terva": Mokki.KORJAUS_TERVA_LOCAL, "luukku": Mokki.KORJAUS_OVI_LOCAL}
	for step in ["kivet", "kiuas", "lauteet", "terva", "luukku"]:
		# Edistys säilyy yön yli (V-325): tehty vaihe ohitetaan seuraavana päivänä.
		var tehty: Dictionary = main.hommat.progress.get("korjaus", {})
		if (step == "kivet" and (main.hommat.progress.get("kivet", false) or tehty.has("kiuas"))) or tehty.has(step):
			print("LP korjaus %s: tehty jo aiemmin" % step)
			continue
		if step == "luukku" and main.hommat.avoin("ampiaiset", main.day):
			# Pesä on savuluukun päällä (listalla tai lisähommana, vapaat pihahommat): pelaaja hävittää sen ensin, kuten
			# vihje "Hävitä ampiaispesä ensin" neuvoo.
			print("LP korjaus luukku: ampiaispesä ensin")
			await _homma_avaa("ampiaiset")
		if step == "kiuas" and main._carry != "kivet" and main.mokki.kiuas.size() != 6:
			# Kivisanko jäi rantaan (yön yli tai kädet tyhjenivät välillä): pelaaja hakee sen ensin, kuten vihje neuvoo.
			await _mene(Mokki.KIVI_LOCAL)
			await _s(0.5)
			print("LP korjaus kiuas: sanko rannasta, vihje '%s'" % main._hint.text)
			await _paina("interact")
			await _f(5)
			print("LP korjaus kiuas: kädessä '%s'" % main._carry)
		await _mene(paikat[step])
		await _s(0.5)
		print("LP korjaus %s: vihje '%s'" % [step, main._hint.text])
		await _paina("interact")
		await _f(5)
		if step == "lauteet":
			await _lauteet()
			continue
		if step in ["kivet", "kiuas"]:
			await _kivipeli(step)
			continue
		var g: Node = _korjauspeli()
		if g == null:
			print("TESTI VIKA korjaus %s: peli ei auennut (vihje '%s')" % [step, main._hint.text])
			await _kuva("korjaus_%s_ei" % step)
			continue
		await _s(0.5)
		await _kuva("korjaus_%s" % step)
		match step:
			"terva":
				var w: Rect2 = g._wall()
				var lh: float = w.size.y / g.TH
				for row in g.TH * 2:  # toinen kierros paikkaa ohueksi jääneet kohdat (peitto 92 %)
					if not is_instance_valid(g) or g._done:
						break
					var y: float = w.position.y + (row % g.TH + 0.5) * lh
					var x: float = w.position.x + 2.0
					await _nappain(Vector2(x, y), true)
					while x < w.end.x - 2.0 and is_instance_valid(g) and not g._done:
						await _hiiri(Vector2(x, y), MOUSE_BUTTON_MASK_LEFT)
						x += 5.0  # ~300 px/s
					await _nappain(Vector2(x, y), false)
					await _f(2)
					if is_instance_valid(g):
						for dr in g._drips.duplicate():
							await _klikkaa(dr.p + Vector2(0, 6), MOUSE_BUTTON_RIGHT)
				if is_instance_valid(g):
					for dr in g._drips.duplicate():
						await _klikkaa(dr.p + Vector2(0, 6), MOUSE_BUTTON_RIGHT)
			"luukku":
				for i in 16:
					await _paina("left" if i % 2 == 0 else "right")
				Input.action_press("forward")
				for i in 300:
					await process_frame
					if g._lift > 0.68:
						break
				await _paina("interact")
				Input.action_release("forward")
				await _f(3)
				var c: Vector2 = g._area.position + Vector2(g._area.size.x / 2.0, 260)
				var a := -PI / 2.0
				for i in 400:
					if not is_instance_valid(g) or g._done:
						break
					a += 0.25
					await _hiiri(c + Vector2(cos(a), sin(a)) * 90.0)
		if is_instance_valid(g):
			await _kuva("korjaus_%s_lopussa" % step)
		await _s(1.5)
		var auki: Node = _korjauspeli()
		if is_instance_valid(auki):
			print("TESTI VIKA korjaus %s: peli jäi auki" % step)
			auki._finish(false)  # peli sulkeutuu vain F:llä tai Esc-näppäimellä (is_key_pressed), ei ui_cancel-toiminnolla
			await _s(1.0)
	print("LP korjaus: tehty %s, sauna korjattu %s" % ["saunakorjaus" in main.hommat.done, main.mokki.sauna_fixed])


## Homma, jolle ei ole bottia: paikalle, E (minipeli tai toiminto auki, kuva) ja kuittaus suoraan. Kirjaa, että
## minipeliä ei pelattu.
func _homma_avaa(id: String) -> void:
	var spot: Vector3 = main.hommat.TASKS[id].spot
	await _mene(spot)
	await _s(0.8)
	print("LP homma %s: vihje '%s'" % [id, main._hint.text])
	await _kuva("homma_%s_paikalla" % id)
	await _paina("interact")
	await _s(2.5)
	await _kuva("homma_%s_auki" % id)
	print("LP homma %s: tila %s (minipeliä ei pelattu, kuitataan)" % [id, main.state])
	await _sulje_valikko()
	await _sulje_minipeli()
	main._hommat_complete(id)
	await _s(2.0)


## Santtu kävelee puuhissa: viereen useasta suunnasta, kunnes puhekehote näkyy (muuten E osuu esim. laiturin
## korjaukseen, jonka vieressä hän seisoo, ja minipeli jää auki).
func _santun_viereen(sn: Node3D) -> void:
	for yritys in 8:
		await _mene(sn.position + Vector3(0, 0, -1.4).rotated(Vector3.UP, yritys * PI / 4.0))
		await _s(0.6)
		var hv: String = main._hint.text
		# "Haasta Santtu pihapingikseen" (pingismailat kannolla Santun vieressä) ei ole puhekehote: E aloittaisi pingiksen.
		if ("Santt" in hv or "Santu" in hv) and not "pingis" in hv:
			return


## Auki jäänyt valintavalikko (huussin "Kumpi on, pissa vai kakka?", saappaat) kiinni Q:lla kuin pelaaja: muuten
## seuraava E valitsee siitä rivin (oven tai sängyn E meni valikolle, ja yöt jumittuivat).
func _sulje_valikko() -> void:
	if main._item_menu.is_open():
		print("LP valikko auki ('%s'), Q" % main._item_menu._title.text)
		await _paina("bell")
		await _s(0.5)


## Minipeli kiinni: ensin Esc kuin pelaaja, sitten pelin oma lopetus (_quit), jos Esc ei riitä.
func _sulje_minipeli() -> void:
	for i in 2:
		if main.state != "minigame":
			return
		await _paina("ui_cancel")
		await _s(0.6)
	for n in main.find_children("*", "", true, false):
		if main.state != "minigame":
			break
		if n.has_method("_quit") and n.get_script() != null and n.get_script().resource_path.ends_with("_game.gd"):
			print("LP minipeli %s ei sulkeutunut Escillä, _quit()" % n.get_script().resource_path.get_file())
			n._quit()
			await _s(1.0)
	if main.state == "minigame":
		print("TESTI VIKA minipeli jäi auki (tila minigame)")


## Saunan hahmot välianimaation aikana: näkyvät verkot, sukuelinten paikka lantioon nähden ja lähikuvat haarasta.
func _saunatarkistus() -> void:
	await _s(12.0)  # Santtu ehtii istua
	var props: Node = main.cutscene._props
	var cam: Camera3D = main.get_viewport().get_camera_3d()
	var hahmot := props.find_children("*", "Node3D", true, false).filter(func(n): return n.has_method("bone_position"))
	var k := 0
	print("LP sauna: pelaajan kävelijä näkyy %s, paikka %s" % [main.walker_out.is_visible_in_tree(), main.walker_out.global_position])
	var wv: bool = main.walker_out.visible
	main.walker_out.visible = false
	for c in hahmot:
		var vis := []
		for m in c.find_children("*", "MeshInstance3D", true, false):
			if m.is_visible_in_tree() and not str(m.name).begins_with("@"):
				vis.append(str(m.name))
		var g: Array = c.find_children("Genitals", "", true, false)
		var pel: Vector3 = c.to_global(c.bone_position("pelvis"))
		print("LP sauna hahmo %d: verkot %s" % [k, vis])
		if not g.is_empty():
			var gm: MeshInstance3D = g[0]
			if OS.get_environment("SAUNATARKISTUS") == "magenta":  # tunnistus: missä osa on pelin kuvassa
				var mm := StandardMaterial3D.new()
				mm.albedo_color = Color.MAGENTA
				mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				gm.material_override = mm
			print("LP sauna hahmo %d: Genitals näkyy %s, aabb-keskus %s, lantio %s, materiaali %s" % [k, gm.is_visible_in_tree(),
				gm.global_transform * gm.get_aabb().get_center(), pel, gm.material_override])
		for sp in [1.0, -1.0]:
			var cc := Camera3D.new()
			main.add_child(cc)
			cc.fov = 30.0
			cc.look_at_from_position(pel + c.global_basis.z * sp + Vector3(0, 0.25, 0), pel, Vector3.UP)
			cc.current = true
			await _s(0.2)
			await _kuva("sauna_haara_%d_%s" % [k, "plus" if sp > 0 else "miinus"])
			cc.queue_free()
		cam.current = true
		k += 1
	main.walker_out.visible = wv


func _loylyt() -> void:
	# Lämmitys: halot pinosta pesään ja odotus (aika nopeammin), sitten löylyihin.
	vaihe = "loylyt"
	var alku := Time.get_ticks_msec()
	var syleja := 0
	Engine.time_scale = 4.0
	while Time.get_ticks_msec() - alku < 240000:
		await _mene(Mokki.SAUNA_LOCAL + Vector3(-1.2, 0, 0))
		await _s(0.3)
		var h: String = main._hint.text
		if h.contains("Käy löylyssä"):
			break
		if h.contains("Mene silti") or (h.contains("lämpiää") and not h.contains("Lisää")):
			await _s(2.0)
			continue
		await _mene(Mokki.HALKO_LOCAL)
		await _s(0.3)
		if main._carry != "halot":
			await _paina("interact")
		if main._carry != "halot":
			print("TESTI VIKA halkopino ei anna halkoja (vihje '%s', kannossa '%s')" % [main._hint.text, main._carry])
			await _kuva("halkopino_ei")
			break
		await _mene(Mokki.SAUNA_LOCAL + Vector3(-1.2, 0, 0))
		await _s(0.3)
		await _paina("interact")
		syleja += 1
		if syleja == 1:
			await _kuva("sauna_lammitys")
		await _s(1.0)
	Engine.time_scale = 1.0
	print("LP sauna: %d sylillistä, %.0f s, vihje '%s'" % [syleja, (Time.get_ticks_msec() - alku) / 1000.0, main._hint.text])
	print("LP sauna: vihje '%s'" % main._hint.text)
	await _paina("interact")
	await _s(3.0)
	await _kuva("loylyt_1")
	if OS.get_environment("SAUNATARKISTUS") != "":
		await _saunatarkistus()
	var t := Time.get_ticks_msec()
	while (main.cutscene.busy or main.state != "ulkona") and Time.get_ticks_msec() - t < 120000:
		await _s(8.0)
		await _kuva("loylyt")
	print("LP löylyt: juttu %s" % main.quests.tarina.lippu("loylyt_juttu"))


## Kauppa-autosta kuutonen (kalja kannolla, luku 1) ja makkara, jos auto on pihatien päässä.
func _kauppa_auto() -> void:
	var ka = main.kauppa_auto
	var t := Time.get_ticks_msec()
	main._kauppa_auto_t = 49.0  # ei odoteta 50 s (KAUPPA_AUTO_DELAY)
	while ka.state != "parked" and Time.get_ticks_msec() - t < 60000:
		await _s(1.0)
	if ka.state != "parked":
		print("LP kauppa-auto ei tullut (tila %s, päivä %d)" % [ka.state, main._kauppa_auto_day])
		return
	vaihe = "kauppa-auto"
	var hp: Vector3 = ka.hatch_pos()
	main.walker_out.global_position = main.mokki.to_global(hp) + Vector3(0, 0.4, 0) + (main.mokki.to_global(Vector3(0, 0, 0)) - main.mokki.to_global(hp)).normalized() * 1.2
	await _f(10)
	print("LP kauppa-auto: vihje '%s'" % main._hint.text)
	await _paina("interact")
	await _s(1.0)
	await _kuva("kauppa_auto")
	for tuote in ["kalja", "makkara"]:
		var opts: Array = main._talk_options("kauppa_auto")
		var i := -1
		for k in opts.size():
			if opts[k].id == "auto_" + tuote:
				i = k
		print("LP kauppa-auto: %s vaihtoehto %d / %s" % [tuote, i + 1, opts.map(func(o): return o.id)])
		if i >= 0:
			await _puhevalinta(i)
			await _s(1.0)
	await _kuva("kauppa_auto_ostettu")
	await _paina("ui_cancel")
	await _s(0.5)
	print("LP kauppa-auto: kaljoja %d, makkara %s, rahaa %.2f" % [main.beers, main.has_sausage, main.money])


func _kalja_kannolla() -> void:
	if main.beers <= 0:
		return
	vaihe = "kanto"
	await _mene(Mokki.GUEST_LOCAL)
	await _paina("interact")
	await _s(2.0)
	await _kuva("kalja_kannolla")
	await _paina("interact")
	await _s(1.0)
	print("LP kalja kannolla: %s" % ("arki_kalja" in main.tilat.firsts))


func _paiva() -> void:
	vaihe = "päivä %d" % main.day
	main._note.visible = false
	if not "arki_kalja" in main.tilat.firsts:
		await _kauppa_auto()
		await _kalja_kannolla()
	var tasks: Array = main.hommat.tasks.duplicate()
	print("LP päivä %d hommat: %s, tähdet nyt %d" % [main.day, tasks, main.hommat.stars_now()])
	if "saunakorjaus" in tasks:
		vaihe = "korjaus"
		await _saunakorjaus()
	var muut := tasks.filter(func(x: String) -> bool: return x != "saunakorjaus")
	# Kaksi tehdään (vähintään puolet = 3 tähteä), viimeinen jätetään: näin nähdään myös vajaa päivä.
	for id in muut.slice(0, maxi(1, muut.size() - 1)):
		vaihe = "homma %s" % id
		await _homma_avaa(id)
	print("LP päivä %d tehty %s / %s, tähdet %d, hermot %s" % [main.day, main.hommat.done, tasks, main.hommat.stars_now(), main.hommat.bar()])
	if main.mokki.sauna_fixed and not main.quests.tarina.lippu("loylyt_juttu"):
		await _loylyt()
	await _nuku()


func _nuku() -> void:
	vaihe = "yö"
	await _sulje_valikko()
	await _sulje_minipeli()
	if main.state == "ulkona":
		await _mene(Mokki.DOOR_LOCAL)
		await _paina("interact")
		await _odota(func() -> bool: return main.state != "ulkona", 10, "tupaan")
		await _s(1.0)
	await _sisalla(main.mokki_int.SPOTS.sanky[0])
	await _sulje_valikko()
	var p0: int = main.day
	await _paina("interact")
	await _odota(func() -> bool: return main.day != p0 and main.state == "ulkona" and not main.cutscene.busy, 90, "aamu")
	await _s(2.0)
	await _kuva("aamu_pv%d" % main.day)
	var r: Array = main.hommat.reviews
	print("LP arvostelu: %s" % (str(r[-1]) if not r.is_empty() else "-"))
	print("LP luottamus %s, liput %s" % [main.quests.tarina.arvo("luottamus"), main.quests.tarina.liput.keys()])


## Isännän legendakohtaus (heina/sato/kylvo): valinta isännältä ja kohtaus loppuun.
func _legenda(kind: String) -> void:
	vaihe = "legenda " + kind
	await _isanta_auki()
	await _kuva("isanta_" + kind)
	if not await _valitse("isanta_kaisua", "isanta_" + kind):
		await _nappi(KEY_ESCAPE)
		return
	var t0 := Time.get_ticks_msec()
	var kuvattu := false
	while (main.cutscene.busy or main._talk_box.is_open() or not main.walker_out.controls_enabled) and Time.get_ticks_msec() - t0 < 120000:
		if main.cutscene.busy and not kuvattu and Time.get_ticks_msec() - t0 > 4000:
			kuvattu = true
			await _kuva("kohtaus_" + kind)
		await _s(1.0)
		if main._talk_box.is_open():
			await _nappi(KEY_ESCAPE)
		elif main.cutscene.busy:
			await _paina("interact")
	print("LP legenda %s: %.0f s, legends %s" % [kind, (Time.get_ticks_msec() - t0) / 1000.0, main.mokki.kaisua.tila.legends])


## Luku 2 Kaisua: Santun vinkki ja isännän puheille (KAISUA-kyltti mökiltä länteen).
func _kaisua() -> void:
	vaihe = "kaisua"
	var k = main.mokki.kaisua
	print("LP kaisua: rakennettu %s, Santun vinkki kuultu %s" % [k.built, main.quests.heard.has("m_kaisua")])
	if not main.quests.heard.has("m_kaisua"):
		var sn: Node3D = main.mokki.santtu  # Santtu liikkuu pihalla: hänen luokseen, ei kiinteään paikkaan
		print("LP santtu: näkyy %s, paikka %s" % [sn.visible, sn.position])
		await _santun_viereen(sn)
		await _paina("interact")
		await _s(2.0)
		await _kuva("santtu_vinkki")
		for i in 4:
			await _paina("interact")
			await _s(1.0)
		await _nappi(KEY_ESCAPE)
		await _s(0.5)
		print("LP kaisua: vinkki kuultu %s" % main.quests.heard.has("m_kaisua"))
	var ip: Vector3 = k.to_global(k.isanta.position)
	var suunta := Vector3(1, 0, 0)
	main.walker_out.global_position = ip + suunta * 1.8 + Vector3(0, 0.5, 0)
	await _s(1.5)
	print("LP kaisua: isäntä lähellä %s, vihje '%s'" % [k.isanta_near(main.walker_out), main._hint.text])
	await _kuva("isanta")
	await _paina("interact")
	await _s(2.0)
	await _kuva("isanta_puhe")
	for i in 5:
		await _paina("interact")
		await _s(1.2)
	await _kuva("isanta_puhe_2")
	await _nappi(KEY_ESCAPE)  # keskusteluikkuna (dialogue_box.gd) sulkeutuu Escillä tai Q:lla, ei ui_cancel-toiminnolla
	await _s(1.0)
	print("LP kaisua: isäntä tavattu %s" % ("maatila_kaisua_isanta" in main.tilat.firsts))
	await _paina("journal")
	await _s(1.0)
	await _kuva("paivakirja_kaisua")
	await _paina("journal")


## Keskustelun vaihtoehto id:n mukaan nuolilla (kuten pelaaja); false, jos ei ole.
func _valitse(who: String, id: String) -> bool:
	var opts: Array = main._talk_options(who)
	for k in opts.size():
		if opts[k].id == id:
			await _puhevalinta(k)
			await _s(1.2)
			return true
	print("LP valinta %s/%s puuttuu: %s" % [who, id, opts.map(func(o): return o.id)])
	return false


func _isanta_auki() -> void:
	var k = main.mokki.kaisua
	main.walker_out.global_position = k.to_global(k.isanta.position) + Vector3(1.8, 0.5, 0)
	await _s(1.0)
	await _paina("interact")
	await _s(1.5)


## Luku 2 Kaisua: isännän työt, traktori, ketjut, talkooruoka, pimeä keikka, Raija, vanteet.
func _luku2() -> void:
	vaihe = "luku 2"
	var k = main.mokki.kaisua
	await _isanta_auki()
	await _valitse("isanta_kaisua", "isanta_hommat")
	await _kuva("isanta_hommat")
	await _nappi(KEY_ESCAPE)
	await _s(0.8)
	# Traktori oikeasti: viereen, F, ajoa eteen, jarru ja alas.
	var tr = k.traktori
	main.walker_out.global_position = tr.to_global(Vector3(-1.3, 0.3, 0.3))
	await _s(0.8)
	await _paina("mount")
	await _s(1.0)
	print("LP traktori: kyydissä %s, tila '%s'" % [main.player == tr, k.status])
	await _kuva("traktori")
	var p0: Vector3 = tr.global_position
	Input.action_press("forward")
	await _s(4.0)
	Input.action_release("forward")
	await _kuva("traktori_ajo")
	Input.action_press("brake")
	await _s(3.0)
	Input.action_release("brake")
	await _s(1.0)
	print("LP traktori: ajettu %.1f m, nopeus %.2f" % [tr.global_position.distance_to(p0), tr.speed])
	await _paina("mount")
	await _s(1.0)
	print("LP traktori: alhaalla %s" % (main.player == main.walker_out))
	# Heinäketju Kotipellolla (pelto 0) kuitataan (traktorin pelto-ohjausta ei ajurissa ole).
	for job in ["niitto", "karhous", "paalaus", "latoon"]:
		k._job_done(k._pelto(0), job, k.tila.book(0))
		k.tila.set_paid(0, job)
		await _s(2.5)
		print("LP heinä %s: kuitattu, first %s" % [job, ("maatila_kaisua_" + job) in main.tilat.firsts])
	await _kuva("heina_valmis")
	# Heinätalkoiden kohtaus isännän kautta (kaisua.gd legend_wait -> cutscene maatila_heina), talkooruoka siinä.
	await _legenda("heina")
	# Pimeä keikka: isäntä tarjoaa heinätalkoiden jälkeen, otetaan.
	vaihe = "pimeä keikka"
	await _isanta_auki()
	await _kuva("isanta_pimea")
	var otettu := await _valitse("isanta_kaisua", "isanta_pimea_ota")
	await _nappi(KEY_ESCAPE)
	await _s(0.8)
	var fi: int = k.pimea_index()
	if otettu and fi >= 0:
		for job in ["niitto", "karhous", "paalaus", "latoon"]:
			k._job_done(k._pelto(fi), job, k.tila.book(fi))
			k.tila.set_paid(fi, job)
			await _s(2.0)
	print("LP pimeä keikka: otettu %s, tila '%s', tiet %s" % [otettu, k.tila.pimea, main.quests.tarina.tie])
	# Raijan paalikauppa ja viljaketju (Tienvarsipelto 1) kuitataan; sadon kohtaus isännän kautta.
	main.tilat.first("maatila_kaisua_paalikauppa")
	for job in ["puinti", "kuivuri"]:
		k._job_done(k._pelto(1), job, k.tila.book(1))
		k.tila.set_paid(1, job)
		await _s(2.5)
	await _legenda("sato")
	var kf: Array = main.tilat.firsts.filter(func(f): return f.begins_with("maatila_kaisua"))
	print("LP luku 2: firsts %s" % [kf])
	# Vanteet isännältä.
	await _isanta_auki()
	await _kuva("isanta_vanteet")
	print("LP vanteet: valinnat %s" % [main._talk_options("isanta_kaisua").map(func(o): return o.id)])
	for o in main._talk_options("isanta_kaisua"):
		if "vante" in o.id:
			await _valitse("isanta_kaisua", o.id)
	await _nappi(KEY_ESCAPE)
	await _s(1.0)
	print("LP vanteet: lippu %s" % main.quests.tarina.lippu("kaisua_vanteet"))
	await _paina("journal")
	await _s(1.0)
	await _kuva("paivakirja_luku2")
	await _paina("journal")


## Talkooruoka pirtissä (kerran päivässä; heinätalkoiden päivänä syötiin jo kohtauksessa): ensimmäisellä kerralla
## emäntä kysyy perheestä, vastataan totuus.
func _talkooruoka() -> void:
	vaihe = "talkooruoka"
	var k = main.mokki.kaisua
	print("LP talkooruoka: food_due %s, food_day %d, päivä %d" % [k.tila.food_due, k.tila.food_day, main.day])
	main.walker_out.global_position = k.to_global(k.house_door + Vector3(0, 0.3, 1.2))
	await _s(1.0)
	print("LP talkooruoka: vihje '%s'" % main._hint.text)
	await _paina("interact")
	await _s(2.0)
	await _kuva("talkooruoka")
	if main._talk_box.is_open() and main._talk_who == "emanta_kaisua":
		await _valitse("emanta_kaisua", "emanta_totuus")
		await _kuva("emanta_totuus")
		await _nappi(KEY_ESCAPE)
	await _s(1.0)
	print("LP talkooruoka: totuus %s, luottamus %s" % [main.quests.tarina.lippu("emanta_totuus"), main.quests.tarina.arvo("luottamus")])


## Mopo Vaalan kartalla ovelle (vaala.gd doors id): matka on ajettu kerran oikeasti, loput siirrot hyppäyksinä.
func _ovelle(id: String) -> bool:
	var mt = main.mopo_trip
	for d in mt.vaala.doors:
		if d.id == id:
			var p: Vector3 = d.pos + (d.out as Vector3) * 1.5 + Vector3(0, 0.6, 0)
			if mt.on_foot != null:
				main.walker_out.global_position = mt.to_global(p)
			else:
				mt.mopo.velocity = Vector3.ZERO
				mt.mopo.position = p
			mt.set_world("vaala")
			await _s(1.5)
			await _jalan()
			return true
	print("TESTI VIKA ovea %s ei löydy" % id)
	return false


## Mopolta alas (F) ja kävelijä ovelle, kuten vihje neuvoo; E:tä painaa kutsuja.
func _jalan() -> void:
	var mt = main.mopo_trip
	if mt.on_foot != null:
		return
	await _paina("mount")
	await _s(1.0)
	if mt.on_foot == null:
		print("TESTI VIKA mopolta ei päässyt alas (vihje '%s')" % main._hint.text)
	await _s(0.5)


## Kiihdytys kuten pelaaja: kaasu pohjassa valoissa, vaihto kun kierrosmittari on ylhäällä (vihreä alue).
func _kisa() -> void:
	var r = main._race
	if r == null:
		print("TESTI VIKA kisa ei alkanut")
		return
	Input.action_press("forward")
	var t0 := Time.get_ticks_msec()
	var kuva := false
	while is_instance_valid(r) and r._phase != "done" and Time.get_ticks_msec() - t0 < 40000:
		await process_frame
		if r._phase == "race" and r._me.shift <= 0.0 and r._rpm(r._me) > 0.86 and r._me.gear < 3:
			await _paina("jump")
		if r._phase == "race" and not kuva and Time.get_ticks_msec() - t0 > 6000:
			kuva = true
			await _kuva("kisa")
	Input.action_release("forward")
	await _kuva("kisa_loppu")
	await _s(2.0)


## Näytös 2, luku 4 Vaala: mopon selkään, Siitari, lava ja kiihdytys.
func _naytos2() -> void:
	vaihe = "mopo"
	await _mene(Mokki.MOPO_LOCAL + Vector3(0.8, 0, 0))
	await _s(1.0)
	print("LP mopo: vihje '%s'" % main._hint.text)
	await _paina("mount")
	await _s(2.0)
	print("LP mopo: kyydissä %s, tila %s" % [main.player == main.mopo_trip.mopo if main.mopo_trip else false, main.state])
	await _kuva("mopo")
	if main.mopo_trip == null or main.player != main.mopo_trip.mopo:
		print("TESTI VIKA mopoon ei päästy")
		return
	Input.action_press("forward")
	await _s(6.0)
	Input.action_release("forward")
	await _kuva("mopo_ajo")
	var mt = main.mopo_trip
	print("LP mopo: tie '%s', matka %.0f m" % [mt.road_name if "road_name" in mt else "?", mt.real_left()])
	# Siitari (auki 11–02): kello iltapäivään, mopo ovelle.
	vaihe = "siitari"
	main.clock_min = 17 * 60
	mt.mopo.velocity = Vector3.ZERO
	mt.mopo.position = mt.vaala.siitari_door + Vector3(0, 0.6, 0)
	mt.set_world("vaala")
	await _s(1.5)
	await _jalan()
	await _paina("interact")
	await _odota(func() -> bool: return main.state == "in_siitari", 30, "siitari: perillä")
	await _s(2.0)
	await _kuva("siitari")
	main._on_siitari_acted("tiski")
	await _s(1.5)
	await _kuva("siitari_tiski")
	await _nappi(KEY_ESCAPE)
	await _s(0.8)
	print("LP siitari: kuullut lava %s" % main.quests.heard.has("lava"))
	main._on_siitari_exited()  # sama kuin E ulko-ovella ("Ulos ja mopolla takaisin Paapeliin")
	await _s(2.0)
	print("LP siitari: ulkona, tila %s" % main.state)
	# Lava (auki 20–01): portti, lippu ja ovi.
	vaihe = "lava"
	main.clock_min = 20 * 60 + 30
	main.money = maxf(main.money, 40.0)
	await _ovelle("portti")
	await _paina("interact")
	await _s(1.5)
	await _kuva("lava_portti")
	print("LP lava: lippu '%s'" % main._lava_pass_now())
	main.walker_out.global_position = mt.to_global(mt.vaala.lava_door) + Vector3(0, 0.5, 0) if mt.on_foot != null else main.walker_out.global_position
	await _s(1.5)
	print("LP lava: vihje '%s'" % main._hint.text)
	await _paina("interact")
	await _s(4.0)
	await _kuva("lava")
	print("LP lava: tila %s, first %s" % [main.state, "lava" in main.tilat.firsts])
	if main._lava_game != null:
		await _s(6.0)
		await _kuva("lava_2")
		main._lava_game.finished.emit(0.0)
		await _s(3.0)
	print("LP lava: ulos, tila %s" % main.state)
	# Kiihdytys Zabukin pihalla.
	vaihe = "kiihdytys"
	main.clock_min = 18 * 60
	await _ovelle("kiihdytys")
	await _paina("interact")
	await _s(1.5)
	await _kuva("mopopojat")
	if await _valitse("mopopojat", "kisa"):
		await _kisa()
	print("LP kiihdytys: voitto %s, rahat %.2f" % ["mopokisa_voitto" in main.tilat.firsts, main.money])
	await _paina("journal")
	await _s(1.0)
	await _kuva("paivakirja_vaala")
	await _paina("journal")


## Luottamus mopoon asti: hommat tehdään (kuitataan) ja nukutaan, kunnes Santtu antaa avaimet tai päiviä on 10.
func _mopoon() -> void:
	for d in 10:
		var syy: String = main.quests.mopo_avaimet_ehto(main.tilat.firsts, Callable(main, "quest_flag"))
		print("LP päivä %d: luottamus %s, avainehto %s, näytös %d" % [main.day, main.quests.tarina.arvo("luottamus"), syy, main.quests.tarina.naytos])
		if d == 1:
			await _talkooruoka()
		vaihe = "santtu päivä %d" % main.day
		var sn: Node3D = main.mokki.santtu  # Santtu liikkuu pihalla: hänen luokseen, ei kiinteään paikkaan
		print("LP santtu: näkyy %s, paikka %s" % [sn.visible, sn.position])
		await _santun_viereen(sn)
		await _paina("interact")
		await _s(2.0)
		await _kuva("santtu_pv%d" % main.day)
		# Esc vain auki olevaan puheeseen: jos E osui muuhun (Santtu kävelee puuhissa), Esc avaisi taukovalikon ja
		# pysäyttäisi loput päivät.
		if main._talk_box.visible:
			await _nappi(KEY_ESCAPE)
		else:
			print("LP santtu: puhe ei auennut (vihje '%s', tila %s)" % [main._hint.text, main.state])
			await _sulje_valikko()
			await _sulje_minipeli()
			for n in main.get_children():  # auki jäänyt pingis: pelin oma lopetus (finished), kuten _quit muille (Esc toimii myös, V-345)
				if n.get_script() == main.PingisGame:
					print("LP pingis auki, lopetetaan finished-signaalilla")
					n.finished.emit(false, 0, 0)
					await _s(1.0)
		await _s(0.8)
		if main.quests.tarina.naytos >= 2:
			print("LP mopon avaimet saatu päivänä %d" % main.day)
			break
		await _luku3()
		if main.quests.tarina.naytos >= 2:
			print("LP mopon avaimet saatu luvun 3 jälkeen päivänä %d" % main.day)
			break
		main._note.visible = false
		for id in main.hommat.undone():
			main._hommat_complete(id)
		await _s(2.0)
		await _nuku()
	# Mopon selkään.
	vaihe = "mopo"
	await _s(1.0)
	print("LP näytös %d, liput %s" % [main.quests.tarina.naytos, main.quests.tarina.liput.keys()])


## Luku 3 Tynnyrisauna oikoteitse (V-242 f): tarvikkeet, kuljetus ja korjaus suoraan tilaan, ensilöylyjen loppu ja
## Kallen kysymys pelin omilla funktioilla (kohtaukset testaa scene tynnyri_loylyt). Vasta kun Santun vihje on kuultu.
func _luku3() -> void:
	var t = main.quests.tarina
	if t.lippu("tynnyrisauna_tehty") or not main.quests.heard.has("t_alku"):
		return
	vaihe = "luku 3"
	main.tynnyri.terva = main.TynnyriSauna.TERVA_L
	main.tynnyri.laudat = main.TynnyriSauna.LAUDAT
	t.aseta_lippu("kaisua_vanteet")
	main.tynnyri.kuljetettu = true
	t.aseta_lippu("tynnyrisauna_korjattu")
	main._tynnyri_nakyma()
	main._tynnyri_loylyt_loppu()
	await _s(1.0)
	main._talk_choose("rosvo_ei")
	await _odota(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 60, "avainten välianimaatio")
	await _s(1.0)
	print("LP luku 3 oikoteitse: tehty %s, avainehto %s, näytös %d" % [t.lippu("tynnyrisauna_tehty"),
		main.quests.mopo_avaimet_ehto(main.tilat.firsts, Callable(main, "quest_flag")), t.naytos])


func _osa2() -> void:
	if OS.get_environment("OSA") == "vaala":  # tallennus mopon avainten jälkeen: näytös 2
		await _naytos2()
		return
	if OS.get_environment("OSA") == "tila":  # tallennuksen tarinatila
		var q = main.quests
		print("LP tila: näytös %d, kuullut %s" % [q.tarina.naytos, q.heard.keys()])
		print("LP tila: avoimet %s" % [q.open_steps(main.tilat.firsts, Callable(main, "quest_flag")).map(func(a): return a[1].id)])
		print("LP tila: tynnyri auki %s, Santun vihje '%s'" % [main._tynnyri_auki(), q.hint_for("santtu", main.tilat.firsts, Callable(main, "quest_flag"))])
		print("LP tila: tynnyri auki vihjeen jälkeen %s" % main._tynnyri_auki())
		return
	if OS.get_environment("OSA") == "kaisua":  # tallennus luvun 1 jälkeen: suoraan Kaisualle
		await _kaisua()
		await _luku2()
		await _mopoon()
		return
	for d in 3:
		await _paiva()
		await _paina("journal")
		await _s(1.0)
		await _kuva("paivakirja_pv%d" % main.day)
		await _paina("journal")
		if main.quests.tarina.lippu("hommat_ok") or main.quests.has_method("luku_tehty") and false:
			break
	print("LP luku 1: hommat_ok %s, liput %s" % [main.quests.tarina.lippu("hommat_ok"), main.quests.tarina.liput.keys()])
	await _kaisua()
	await _luku2()
	await _mopoon()
