extends Node
## Selaimen kokeiluversio (#526, kokeilu.gd). Ajo: aja.sh scene kokeilu -- --kokeilu
## Tarkistaa: jokainen lähtöreitti (kävelyalueen reuna mopolla, Neittäväntien raja, retki, taksi, juna, bussi) avaa
## lähtöikkunan eikä muuta rahoja, kelloa tai paikkaa, huijauskoodit eivät vie mihinkään, häätö jää latoon, Vaala ei
## rakennu, tallennuksen luokittelu (Paapeli vai muualla) ja tuodun tallennuksen hylkäykset. Rivit KOKEILU OK.

const Kokeilu := preload("res://scripts/kokeilu.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var kansio := ""


func _ok(cond: bool, t: String) -> void:
	print(("KOKEILU OK " if cond else "TESTI VIKA ") + t)


func _ruutuja(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ikkuna() -> bool:
	return main.menu != null and main.menu.visible and main.menu._mode == "lahto"


func _napit() -> Array:
	return main.menu._box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.text)


func _reitti(nimi: String, cb: Callable) -> void:
	var ennen := [main.money, main.clock_min, main.state]
	cb.call()
	_ok(_ikkuna() and get_tree().paused, "%s: lähtöikkuna auki" % nimi)
	_ok([main.money, main.clock_min, main.state] == ennen, "%s: rahat, kello ja tila ennallaan" % nimi)
	main.menu.close()
	_ok(not get_tree().paused and not main.menu.visible, "%s: Jää Paapeliin jatkaa peliä" % nimi)


func _nappaile(koodi: String) -> void:
	for c in koodi:
		var ev := InputEventKey.new()
		ev.pressed = true
		ev.unicode = c.unicode_at(0)
		main._input(ev)
	await _ruutuja(5)


func run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			kansio = a.substr(7).get_base_dir()
	if not Kokeilu.paalla():
		print("TESTI VIKA aja lipulla -- --kokeilu")
		return
	while main.state != "ulkona" or main.cutscene.busy:
		await get_tree().process_frame
	main.mokki.ensure_built()
	var t = main.quests.tarina
	# Näytös I: ei ikkunaa, vaan tavallinen este (mopo on Santun).
	main._taxi_retki("manamansalo")
	_ok(not _ikkuna() and "Ilman mopoa" in main._msg.text, "näytös I: retki estyy kuten ladatussa pelissä")
	t.aseta_lippu("mopo_avaimet")
	t.nosta_naytos(3)  # myös Kajaanin reitit auki: vain kokeiluversion rajaus estää
	_reitti("retki", func() -> void: main._taxi_retki("manamansalo"))
	_reitti("Pitkä Taneli", func() -> void: main._on_taxi_choice("taneli"))
	_reitti("juna", func() -> void: main._juna_laituri("kajaani"))
	_reitti("bussi", func() -> void: main._bussi_pysakki("kajaani"))
	t.naytos = 2
	for koodi in ["vaala", "kajaani"]:
		await _nappaile(koodi)
		_ok(main.state == "ulkona" and not main.cutscene.busy and t.naytos == 2, "koodi %s ei tee mitään" % koodi)
	# Mopolla kävelyalueen reunan yli.
	main._mopo_board()
	await _ruutuja(5)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	_ok(main.player == mp, "mopon selkään pääsee")
	var sisalla := mp.global_position
	var z: Array = Mokki.WALK_ZONES[0]
	var ulos := Vector2.INF
	for i in 36:  # suunta, jossa kävelyalue oikeasti loppuu
		var q: Vector2 = z[0] + Vector2.from_angle(TAU * i / 36.0) * (float(z[1]) + 60.0)
		var ql := Mokki.to_local2(q)
		if not main._at_mokki_pos(main.mokki.to_global(Vector3(ql.x, Mokki.h(ql.x, ql.y), ql.y))):
			ulos = ql
			break
	mp.global_position = main.mokki.to_global(Vector3(ulos.x, Mokki.h(ulos.x, ulos.y) + 0.5, ulos.y))
	for i in 10:
		await get_tree().process_frame
		if _ikkuna():
			break
	_ok(_ikkuna(), "mopo reunan yli: lähtöikkuna auki")
	_ok(not main._in_vaala and mp.global_position.distance_to(sisalla) < 3.0 and main.player == mp,
		"mopo takaisin alueelle (%.1f m lähdöstä)" % mp.global_position.distance_to(sisalla))
	var nimet := _napit()
	print("KOKEILU napit: ", nimet)
	_ok(nimet.size() == 5 and nimet[0] == "Lataa: " + Kokeilu.paketit()[0][1] and "Lataa tallennus" in nimet and nimet[-1] == "Jää Paapeliin",
		"lähtöikkunan painikkeet")
	await Ruutu.kuva(self, kansio + "/kuva_lahto.png")
	main.menu.close()
	await _ruutuja(30)
	_ok(not _ikkuna() and main._at_mokki(), "ikkuna ei aukea heti uudelleen")
	await Ruutu.kuva(self, kansio + "/kuva_piha.png")
	# Neittäväntien raja (kisoista laavulta ajettaessa ollaan jo matkalla).
	_ok(main.mopo_trip.raja_kielto.call() != "", "raja kiinni mopolla")
	_reitti("Neittäväntien raja", func() -> void: main.mopo_trip.raja_esto.emit())
	_ok(not main._vaalaan_paasee(), "häätö ja sammuminen eivät vie Vaalaan")
	_ok(main.mopo_trip.vaala != null and not main._vaala_valmis(), "Vaala ei rakennu kyselystä")
	_tallennukset()
	main.menu.open_main()
	await _ruutuja(3)
	await Ruutu.kuva(self, kansio + "/kuva_menu.png")
	main.menu._vanha_tallennus(main.SAVE_PATH)
	await _ruutuja(3)
	await Ruutu.kuva(self, kansio + "/kuva_vanha.png")
	main.menu.tuo_tiedosto("res://project.godot")
	await _ruutuja(3)
	_ok(_napit() == ["Takaisin"] and FileAccess.file_exists(main.SAVE_PATH), "väärä tiedosto hylätään, tallennus tallella")
	await Ruutu.kuva(self, kansio + "/kuva_tuonti.png")
	main.menu.close()


func _tallennukset() -> void:
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(not Kokeilu.ulkona(cfg), "Paapelin tallennus jatkuu selaimessa")
	for p: Array in [[{"maailma": "mokki"}, false], [{"maailma": "vaala", "alue": "neittava"}, false],
			[{"maailma": "vaala", "alue": "neittava", "vaala_rakennettu": true}, true], [{"maailma": "vaala", "alue": "vaala"}, true],
			[{"maailma": "kajaani"}, true], [{"maailma": "retki"}, true], [{"maailma": "taneli"}, true]]:
		var c := ConfigFile.new()
		c.set_value("paikka", "tiedot", p[0])
		_ok(Kokeilu.ulkona(c) == p[1], "tallennus %s: muualla %s" % [p[0], p[1]])
	for k: Array in [["tarina_tila", "naytos", 3], ["rikos_kamppa", "kamppa", "yksio"]]:
		var c := ConfigFile.new()
		c.set_value(k[0], k[1], k[2])
		_ok(Kokeilu.ulkona(c), "tallennus %s=%s: muualla" % [k[1], k[2]])
	var hyva := FileAccess.get_file_as_bytes(main.SAVE_PATH)
	_ok(Kokeilu.tuonti_vika(hyva) == "", "pelin oma tallennus kelpaa tuotavaksi: '%s'" % Kokeilu.tuonti_vika(hyva))
	var txt := hyva.get_string_from_utf8()
	for v: Array in [["tyhjä", ""], ["muu teksti", "moi"], ["katkennut", txt.substr(0, txt.find("[peli]") + 9) + "\"rahat"],
			["ilman päivää", "[peli]\n\nrahat=1.0\nkello=2.0\n"],
			["olio", txt + "\n[x]\n\ny=Object(Node,\"name\":\"a\")\n"], ["resurssi", txt + "\n[x]\n\ny=Resource(\"res://a.gd\")\n"],
			["aamu rikki", "[peli]\n\npaiva=1\nrahat=1.0\nkello=2.0\n\n[aamu]\n\nkoko=10\ndata=5\n"]]:
		_ok(Kokeilu.tuonti_vika((v[1] as String).to_utf8_buffer()) != "", "hylätään: %s" % v[0])
