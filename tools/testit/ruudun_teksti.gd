extends Node
## Ruudun tekstin määrä (docs/tarinan-ohjaus.md). Ajo: aja.sh scene ruudun_teksti. Laskee HUD:n näkyvien tekstien merkit,
## rivit ja alan viidessä tilanteessa: ensimmäinen ilta, mökin piha lukujen välissä, mopolla Neittävällä ja Vaalassa ja idea sivutehtävästä.
## Tulosta rivit "RT mitta ..."; tarkistaa, että tekstit väistyvät ja vinkkinäppäin tuo tavoitteen takaisin. Kuvat: _rt_<nimi>.

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if not cond:
		vikoja += 1
	print(("RT OK " if cond else "TESTI VIKA ") + t)


func _kuva(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_rt_" + nimi + ".png"))


## Näkyvät Labelit HUD:n alla: [merkit, tekstirivit, osuus ruudusta %, tekstit].
func _laske() -> Array:
	var merkit := 0
	var rivit := 0
	var ala := 0.0
	var tekstit: Array[String] = []
	var jono: Array = [[main._hud, 1.0]]
	while not jono.is_empty():
		var j: Array = jono.pop_back()
		var n: Node = j[0]
		var a: float = j[1]
		if n is CanvasItem:
			if not (n as CanvasItem).visible:
				continue
			a *= (n as CanvasItem).modulate.a
		for c in n.get_children():
			jono.append([c, a])
		if n is Label and a * (n as Label).self_modulate.a > 0.05 and (n as Label).text.strip_edges() != "":
			var l := n as Label
			var f := l.get_theme_font("font")
			var koko := l.get_theme_font_size("font_size")
			var lev := 0.0
			for r in l.text.split("\n"):
				lev = maxf(lev, f.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, koko).x)
			lev = minf(lev, maxf(l.size.x, 1.0)) if l.autowrap_mode != TextServer.AUTOWRAP_OFF else lev
			merkit += l.text.replace("\n", "").length()
			rivit += l.get_line_count()
			ala += lev * l.get_line_count() * l.get_line_height()
			tekstit.append(l.text.replace("\n", " / "))
	var vp := get_viewport().get_visible_rect().size
	return [merkit, rivit, ala / (vp.x * vp.y) * 100.0, tekstit]


func _mittaa(nimi: String) -> Array:
	var m := _laske()
	print("RT mitta %s: merkkejä %d, rivejä %d, ruudusta %.2f %%  %s" % [nimi, m[0], m[1], m[2], m[3]])
	await _kuva(nimi)
	return m


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _hiljaisuus() -> void:
	main._msg_queue.clear()
	main._msg.text = ""
	main._msg_time = 0.0
	main._note.visible = false


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 900:
		await get_tree().process_frame
		n += 1
	main._testi_hud = true
	main._hud.visible = true
	main.mokki.ensure_built()
	main._place_on_foot(main.mokki.porch_pos(3.0))
	main.walker_out.activate_camera()
	await _odota(2.0)
	_hiljaisuus()
	await _odota(1.0)
	await _mittaa("ilta")
	# Mökin piha luvun 1 jälkeen.
	var t = main.quests.tarina
	for l in ["yo_1", "ilta_auki", "ilta_esitelty", "heippalappu", "hommat_ok", "loylyt_juttu"]:
		t.aseta_lippu(l)
	main.tilat.firsts.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja", "savusauna_loylyt"])
	main.mokki.sauna_fixed = true
	main.hommat.sauna_fixed = true
	main.quests.newly_known(main.tilat.firsts, main.quest_flag, main.day)  # ideat tiedoksi hiljaa
	main.clock_min = 13.0 * 60.0
	await _odota(1.5)
	_hiljaisuus()
	await _odota(1.0)
	await _mittaa("piha_uusi_tavoite")
	await _odota(13.0)
	_hiljaisuus()
	await _odota(0.5)
	var piha: Array = await _mittaa("piha")
	_ok(not "Tavoite" in str(piha[3]) and not "Viinakätkö" in str(piha[3]), "tavoite ja kätkörivi väistyvät pihalla")
	if main.get("_tav_aika") != null:
		await get_tree().process_frame  # painallus ennen pelin _process-vaihetta: ajastimen jälkeen se vanhenisi lukematta
		Input.action_press("advice")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("advice")
		await _odota(0.5)
		var v: Array = await _mittaa("vinkki")
		_ok("Vinkki: " in str(v[3]), "vinkkinäppäin kertoo tavoitteen")
		# Pelaaja, joka on käyttänyt näppäimiä kolme kertaa: näppäinrivi on häipynyt.
		_hiljaisuus()
		for a: String in ["sprint", "wheel", "eat", "inventory", "map", "journal", "advice"]:
			for i in Settings.OSAA_KERTAA:
				Settings.opi(a)
		await _odota(1.0)
		var o: Array = await _mittaa("piha_osaava")
		_ok(o[0] == 0, "osaavan pelaajan pihalla ei ole tekstiä: %s" % [o[3]])
		Settings.values.opittu = {}
		Settings.save()
	_hiljaisuus()
	# Mopolla Vaalassa (näytös 2).
	t.naytos = 2
	main._ensure_mopo_trip()
	main._start_mopo(false)
	var mt = main.mopo_trip
	await _odota(2.0)
	_hiljaisuus()
	await _mittaa("neittava")
	_ok(not main._compass.lahin_tavoite().is_empty() and main._compass.has_viina, "kompassissa tavoite ja viinakätkö yhtä aikaa")
	mt.vaala_viimeistele()
	mt.mopo.position = mt.vaala.station_board
	mt.set_world("vaala")
	mt.target = "siitari"
	await _odota(13.0)
	_hiljaisuus()
	await _odota(0.5)
	await _mittaa("vaala")
	# Idea sivutehtävästä.
	for q in main.quests.SIDE:
		if q.id == "korkit" or q == main.quests.SIDE[-1]:
			main._idea_viesti(q)
			break
	await _odota(1.0)
	await _mittaa("idea")
	print("RT valmis, vikoja %d" % vikoja)
