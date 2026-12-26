extends Node
## Neittävän Open (rikos/porukka_open.gd, docs/tarinarunko.md "Laavun porukka", vaihe 3): kutsu, juhlapaikka klubitalolla, avajaiset,
## kisa tulostauluineen, uusintaväylä, palkintojenjako jokaiselle voittajalle, iltasauna, nuotio, legendaarinen hetki ja tallennus.
## Ajo: tools/testit/aja.sh scene neittavan_open [--osa=alku|kisa|palkinto|ilta|jalan|bileet]. Kuvat --shot-kansioon.

const Asento := preload("res://tools/testit/asento.gd")
const Kohtaus := preload("res://scripts/open_kohtaus.gd")
const Puhe := preload("res://scripts/porukka_golf_puhe.gd")
const Mallit := preload("res://scripts/golf_mallit.gd")

var main: Node
var shot_dir := ""
var _viat := 0
var _o: Object
var _g: Object


func _ok(ehto: bool, mika: String) -> void:
	print(("NO OK " if ehto else "TESTI VIKA ") + mika)
	if not ehto:
		_viat += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## 3D piirretään vain kuviin: ohjelmistopiirrolla maiseman ruutu kestää sekunteja.
func _kuva(nimi: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: ruutu piirretään vain kuvaan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _ruudut(3)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	RenderingServer.render_loop_enabled = piirto


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if ehto.call():
			return true
		await get_tree().process_frame
	return false


func _kohta(nimi: String, s := 90.0) -> bool:
	return await _odota(func() -> bool: return main.cutscene.test_odottaa == nimi, s)


func _jatka(nimi: String) -> void:
	main.cutscene.test_pysayta.erase(nimi)
	main.cutscene.test_odottaa = ""


func run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	_o = main.rikos_osa("porukka_open")
	_g = main.rikos_osa("porukka_golf")
	var t: Object = main.quests.tarina
	main.day = 12
	main.clock_min = 11.0 * 60.0
	t.nosta_naytos(2)
	for l: String in ["tynnyrisauna_tehty", "porukka_savu", "porukka_tavattu", "porukka_loyly", "golf_haave", "golf_isanta", "golf_pallot", "golf_kesanto",
			"golf_purkit", "golf_rata", "golf_kierros"]:
		t.aseta_lippu(l)
	main.quests.done_day["t_loylyt"] = 6
	main.rikos_osa("porukka_yo")._yo_day = 10
	_ok(not _o.auki() and _o.aamu(true) == "", "ennen yövahtia kisoja ei ole")
	t.aseta_lippu("yovahti_tehty")
	if osa in ["", "alku"]:
		var o: Array = []
		_o.options("golf_joni", o)
		_ok(o.size() == 1 and o[0].id == "open_kysy", "kisoista voi kysyä Jonilta ennen kutsua")
		main.day = 11
		_ok(_o.aamu(true) == "", "yövahdin jälkeisenä aamuna kutsu ei tule vielä")
		main.day = 12
	_ok(_o.aamu(true) != "" and _o.kutsuttu() and _o.kisapaiva(), "kutsu ovessa ja kisapäivä")
	if osa == "jalan":
		await _jalan()
	elif osa != "bileet":
		await _kentalle()
	match osa:
		"alku":
			await _alku()
		"kisa":
			await _kisa()
		"palkinto":
			await _palkinnot()
		"ilta":
			await _ilta()
		"bileet":
			await _bileet()
		"":
			await _alku()
			await _kisa()
			await _palkinnot()
			await _ilta()
	print("NEITTAVANOPEN %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])


## Mopolla klubitalolle ja siitä jalan; rata rakennetaan valmiiksi.
func _kentalle() -> void:
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
	main.tilat.add("humala", -1.0)
	main._start_mopo()
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.global_position = main.mokki.to_global(Vector3(-404.0, _g.maa(-404.0, 408.0) + 0.8, 408.0))
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	await _ruudut(10)
	main._mopo_dismount()
	_g._tiille()
	if _g.rata == null:
		await _g.tee_rata()
	await _ruudut(10)
	if _g.paikat == null:  # paikka on pelaajan silmissä, joten se ei synny itsestään
		_g.luo_paikat("kentta")
	_ok(_g.paikat != null and _g._paikat_tyyppi == "kentta", "Joni ja Esa ovat klubitalolla")


func _alku() -> void:
	var k: Node3D = _g.paikat.get_node_or_null("Klubitalo")
	_ok(k != null and k.has_node("Banderolli") and k.has_node("Pokaali"), "banderolli ja pokaali klubitalolla kisapäivänä")
	var o: Array = []
	_o.options("golf_joni", o)
	_ok(o.size() == 1 and o[0].id == "open_pelaa" and o[0].get("enabled", true), "ilmoittautuminen auki klo 11")
	main.clock_min = 17.0 * 60.0
	o.clear()
	_o.options("golf_joni", o)
	_ok(o.size() == 1 and not o[0].get("enabled", true), "klo 17 kisa ei enää ala")
	main.clock_min = 11.0 * 60.0
	# Pokaali suurennettuna: edestä ja sivulta.
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 30.0
	var p: Node3D = k.get_node("Pokaali")
	var q := p.global_position + Vector3(0, 0.12, 0)
	cam.global_position = q + p.global_basis.z * 0.62 + Vector3(0, 0.12, 0)
	cam.look_at(q)
	cam.current = true
	main._hud.visible = false
	await _kuva("no_pokaali")
	cam.fov = 52.0
	cam.global_position = k.to_global(Vector3(3.6, 1.9, -7.4))
	cam.look_at(k.to_global(Vector3(-0.2, 1.4, -0.5)))
	await _kuva("no_klubi")
	main._hud.visible = true
	cam.queue_free()
	var cs: Node = main.cutscene
	cs.test_pysayta = {"open_avaus": true, "open_pokaali": true, "open_ryhma": true}
	_ok(_o.choose("open_pelaa"), "kisa alkaa puheesta")
	_ok(await _kohta("open_avaus"), "avajaiset")
	await _kuva("no_avaus")
	for id: String in _o.kohtaus.hahmot:
		_ok(Asento.solids(_o.kohtaus.hahmot[id], cs._props) == 0, "avaus: %s ilman läpimenoja" % id)
	_jatka("open_avaus")
	_ok(await _kohta("open_pokaali"), "pokaali lähikuvassa")
	await _kuva("no_avaus_pokaali")
	_jatka("open_pokaali")
	_ok(await _kohta("open_ryhma"), "isännän repliikki")
	await _kuva("no_ryhma")
	_jatka("open_ryhma")
	_ok(await _odota(func() -> bool: return _g.peli != null and not cs.busy, 90.0), "peli alkaa avajaisten jälkeen")
	if _g.peli != null:
		_ok(_g.peli.kilpailijat.size() == 3 and _g.peli.pelaajat.size() == 3, "kuusi kilpailijaa kahdessa ryhmässä")
		_g.peli._lopeta(true)
	await _ruudut(5)
	_ok(_o.pelattu == 0 and not _o._kesken and main.state != "minigame", "keskeytetty kisa ei kirjaudu")


## Kisa tekoälyllä, tasatulos pakotettuna: taulut väylittäin ja uusintaväylä.
func _kisa() -> void:
	_o._pelaa()
	var g: Node3D = _g.peli
	g.automaatti = true
	g.nopeus = 8.0
	g.siemen = 5
	var tulos := {}
	g.finished.disconnect(_o._pelattu)
	g.finished.connect(func(r: Dictionary) -> void:
		tulos.merge(r)
		_g._loppuu())
	var nahty := {}
	var t0 := Time.get_ticks_msec()
	while tulos.is_empty() and Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
		if not is_instance_valid(g):
			break
		if g._taulu > 0 and not nahty.has(g._taulu):
			nahty[g._taulu] = true
			await _ruudut(4)  # taulu ehtii piirtyä
			g.set_process(false)
			await _kuva("no_taulu_%d" % g._taulu)
			g.set_process(true)
			if g._taulu == 3:  # pakota tasatulos Esan kanssa: kärki ja ihminen samassa summassa
				var oma: Dictionary = g.pelaajat.filter(func(p: Dictionary) -> bool: return p.id == "pelaaja")[0]
				oma.tulos = [3, 3, 3]
				for p: Dictionary in g.kilpailijat:
					p.valmiit = [3, 3, 3] if p.id == "esa" else [5, 5, 5]
				for p: Dictionary in g.pelaajat:
					if p.id != "pelaaja":
						p.tulos = [5, 5, 5]
	print("NO kisa %s (%.0f s), taulut %s" % [tulos, (Time.get_ticks_msec() - t0) / 1000.0, nahty.keys()])
	_ok(nahty.size() == 3, "tulostaulu jokaisen väylän jälkeen")
	_ok(not tulos.is_empty() and tulos.uusinta in ["pelaaja", "esa"], "tasatulos ratkaistaan uusintaväylällä")
	_ok(not tulos.is_empty() and tulos.kisa.size() == 6 and tulos.kisa[0].id == tulos.uusinta, "uusinnan voittaja on taulun kärjessä")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var summat := {"esa": 0.0, "kalle": 0.0, "santtu": 0.0}
	for n in 400:
		for p: Dictionary in _o.esan_ryhma(rng, [3, 4, 4]):
			for x: int in p.valmiit:
				summat[p.id] += x / 400.0
	print("NO keskitulokset ", summat)
	_ok(summat.esa < summat.santtu and summat.santtu < summat.kalle, "Esa on ryhmän paras, Kalle arpoo")


func _palkinnot() -> void:
	var cs: Node = main.cutscene
	for id: String in ["pelaaja", "joni", "esa", "kalle", "isanta", "santtu"]:
		_g._alkaa()
		main.state = "cutscene"
		main.clock_min = 17.0 * 60.0
		main._day_rhythm()
		var k := Kohtaus.new(cs, main.mokki, _g.rata)
		cs.test_pysayta = {"open_palkinto": true, "open_nosto": true} if id in ["pelaaja", "joni"] else {"open_nosto": true}
		var valmis := [false]
		k.palkinto(id, func() -> void: valmis[0] = true)
		if id in ["pelaaja", "joni"]:
			_ok(await _kohta("open_palkinto"), "palkinto: %s korokkeella" % id)
			await _kuva("no_palkinto_" + id)
			_jatka("open_palkinto")
		_ok(await _kohta("open_nosto"), "palkinto: %s nostaa pokaalin" % id)
		await _ruudut(6)
		await _kuva("no_nosto_" + id)
		_ok(Asento.solids(k.hahmot[id], cs._props) == 0, "palkinto: %s ilman läpimenoja" % id)
		_jatka("open_nosto")
		_ok(await _odota(func() -> bool: return valmis[0], 60.0), "palkintojenjako loppuu")
		_g._loppuu()
		await _ruudut(3)


func _ilta() -> void:
	var cs: Node = main.cutscene
	main.clock_min = 17.0 * 60.0
	_o._kesken = true
	_o.pelattu = 1
	_o.voittajat = ["Sinä"]
	_o._saunaan("pelaaja", 1, 10, true)
	var g: Node = _o.sauna_peli
	_ok(g != null, "sauna alkaa")
	for i in 4:
		await _odota(func() -> bool: return g._i >= [0, 1, 2, 9][i], 60.0)
		await _ruudut(14)
		await _kuva("no_sauna_%d" % i)
	for i in 4:
		_ok(Asento.solids(g._chars[i], g._room) == 0, "sauna: istuja %d ilman läpimenoja" % i)
	cs.test_pysayta = {"open_ilta": true}
	_ok(await _kohta("open_ilta", 120.0), "nuotiolla saunan jälkeen")
	await _ruudut(6)
	await _kuva("no_ilta")
	for n: String in ["Sinä", "Esa", "Joni", "Kalle"]:
		_ok(Asento.solids(_o.kohtaus._hahmot[n], _o.kohtaus._st.g) == 0, "ilta: %s ilman läpimenoja" % n)
	cs.pikakelaus = 1.0 if OS.has_feature("movie") else 5.0  # repliikit kelataan (videossa kuuluvat kokonaan)
	_jatka("open_ilta")
	_ok(await _odota(func() -> bool: return main.quests.tarina.lippu("open_pelattu") and not cs.busy, 150.0), "Open on pelattu")
	cs.pikakelaus = 1.0
	_ok(main.endings.counts.has("neittavan_open"), "legendaarinen hetki kirjattu")
	var d: float = main.walker_out.global_position.distance_to(main.rikos_osa("porukka").piste(Vector3.ZERO))
	_ok(d < 6.0 and main.walker_out.controls_enabled, "pelaaja nuotiolla ja ohjattavissa (%.1f m)" % d)
	var cfg := ConfigFile.new()
	_o.save_to(cfg)
	_o.voittajat = []
	_o.load_from(cfg)
	_ok(_o.pelattu == 1 and _o.voittajat == ["Sinä"] and not _o.tavarat().is_empty(), "tallennus, voittajat ja pokaali repussa")


## Kentälle käveltiin mökin pihasta (ei mopomatkaa): illan jälkeen pelaaja jää laavulle, mopo on vieressä ja sen selkään
## pääsee (V-688: pelaaja palautettiin mökille ja mopo jäi laavulle).
func _jalan() -> void:
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
	main.tilat.add("humala", -1.0)
	main.state = "ulkona"
	main.walker_out.global_position = main.mokki.porch_pos(6.0)
	main.walker_out.controls_enabled = true
	await _ruudut(20)
	_ok(not main._in_vaala, "kentälle tultiin jalan, mopomatkaa ei ole")
	await _ilta()
	await _ruudut(120)
	var laavu: Vector3 = main.rikos_osa("porukka").piste(Vector3.ZERO)
	_ok(main.walker_out.global_position.distance_to(laavu) < 8.0, "pelaaja pysyy laavulla (%.1f m)" % main.walker_out.global_position.distance_to(laavu))
	var mp: CharacterBody3D = main.mopo_trip.mopo
	_ok(mp.global_position.distance_to(laavu) < 40.0, "mopo on laavun lähellä (%.1f m)" % mp.global_position.distance_to(laavu))
	main.walker_out.global_position = mp.global_position + mp.global_basis.x * 1.5 + Vector3(0, 0.3, 0)
	await _ruudut(30)
	Input.action_press("mount")
	await _ruudut(3)
	Input.action_release("mount")
	await _ruudut(10)
	_ok(main.mopo_trip.on_foot == null and mp.controls_enabled, "laavulta pääsee mopon selkään")


## Mökkibileet, kun porukka on mukana.
func _bileet() -> void:
	var cs: Node = main.cutscene
	main.mokki.ensure_built()
	cs.test_pysayta = {"bileet": true}
	cs.mokki_party(main.mokki.porch_pos(6.0), main.mokki.global_rotation.y, "testi", func() -> void: pass, true)
	_ok(await _kohta("bileet"), "mökkibileet")
	await _kuva("no_bileet")
	_ok(cs._party.has("joni") and cs._party.has("esa"), "Joni ja Esa ovat bileissä")
