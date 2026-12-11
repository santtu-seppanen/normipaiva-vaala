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
	# 1. Päävalikko ja "Aloita peli".
	if not await _odota(func() -> bool: return main.get("menu") != null and main.menu.visible, 30, "valikko näkyy"):
		quit(1)
		return
	await _s(1.0)
	await _kuva("valikko")
	(main.menu._num_cbs[0] as Callable).call()
	vaihe = "lataus"
	await _odota(func() -> bool: return not is_instance_valid(main) or current_scene != main, 300, "uusi peli: kohtaus vaihtuu")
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
	# 3. Santun esittely (pelaaja seuraa perässä teleportilla kohteelle).
	# Pelaaja kävelee Santun luo (alle 6 m), jolloin tulee sääntökupla ja esittely alkaa.
	var sp: Vector3 = main.mokki.santtu.global_position
	var suunta: Vector3 = (main.walker_out.global_position - sp)
	suunta.y = 0
	main.walker_out.global_position = sp + suunta.normalized() * 4.0 + Vector3(0, 0.4, 0)
	await _s(1.0)
	await _kuva("santun_luo")
	await _odota(func() -> bool: return main.quests.tarina.lippu("santtu_saanto"), 15, "sääntökupla")
	await _s(1.0)
	await _kuva("saanto")
	await _odota(func() -> bool: return main.arki.esittely_kay() and main.arki._alku_t <= 0.0, 30, "esittely alkaa")
	t = Time.get_ticks_msec()
	k = 1
	while main.arki.esittely_kay():
		if Time.get_ticks_msec() - t > 90000:
			print("TESTI VIKA esittely ei pääty 90 s:ssa (kohde %d)" % main.arki.esittely)
			break
		var s = main.mokki.santtu
		if s != null and is_instance_valid(s):
			var p: Vector3 = s.global_position + (main.walker_out.global_position - s.global_position).normalized() * 3.0
			if main.walker_out.global_position.distance_to(s.global_position) > 6.0:
				main.walker_out.global_position = Vector3(p.x, s.global_position.y + 0.4, p.z)
		await _s(4.0)
		await _kuva("esittely_%d" % k)
		k += 1
	print("LP esittely tehty: %s" % main.quests.tarina.lippu("ilta_esitelty"))
	_paivakirja()
	# 4. Santun puheille.
	vaihe = "santtu"
	await _mene(Mokki.SANTTU_LOCAL + Vector3(0, 0, -1.6))
	await _kuva("santun_luona")
	await _paina("interact")
	await _s(1.5)
	await _kuva("santtu_puhe")
	await _nappi(KEY_2)
	await _s(1.5)
	await _kuva("santtu_kuuluu")
	for i in 3:
		await _paina("interact")
		await _s(1.0)
	await _kuva("santtu_puhe_2")
	await _paina("ui_cancel")
	await _s(1.0)
	await _kuva("santtu_lopetettu")
	# 5. Halko pinosta.
	vaihe = "halko"
	await _mene(Mokki.HALKO_LOCAL)
	await _kuva("halkopino")
	await _paina("interact")
	await _s(1.0)
	await _kuva("halko_sylissa")
	await _paina("interact")
	await _s(0.5)
	# 6. Kannolle kalja kädessä.
	vaihe = "kanto"
	print("LP kaljoja %d, rahaa %.2f" % [main.beers, main.money])
	await _mene(Mokki.GUEST_LOCAL)
	await _kuva("kannon_luona")
	await _paina("interact")
	await _s(2.0)
	await _kuva("kannolla")
	await _paina("interact")
	await _s(1.0)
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
	await _s(5.0)
	await _kuva("kahvi_2")
	_paivakirja()
	vaihe = "yo"
	await _sisalla(mi.SPOTS.sanky[0])
	print("LP sänky vihje: %s" % mi.hint)
	var paiva0: int = main.day
	await _paina("interact")
	await _s(2.0)
	await _kuva("nukkumaan")
	await _odota(func() -> bool: return main.state == "ulkona" and not main.cutscene.busy, 60, "aamu")
	await _s(2.0)
	await _kuva("aamu")
	print("LP päivä %s -> %s" % [paiva0, main.day if "day" in main else -1])
	_paivakirja()
	print("LP firsts: %s" % str(main.quests.tarina.liput if "liput" in main.quests.tarina else ""))
	# 7. Päiväkirja.
	vaihe = "paivakirja"
	await _paina("journal")
	await _s(1.0)
	await _kuva("paivakirja")
	await _paina("journal")
	print("LP valmis %.0f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	if main.has_method("lopeta_peli"):
		main.lopeta_peli()
	else:
		quit()
