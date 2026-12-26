extends Node
## Bingoilta City Bingossa (#111 idea 16): scripts/bingo_game.gd salissa scripts/bingohalli.gd, kajaani.gd spot "bingo", main.gd _start_bingo.
## Ajo: aja.sh scene bingo  (kuvat <polku>_bingo_*.png). Pelin vaiheet lähikuvina: tools/testit/bingo_kuvat.tscn.
## Tarkistaa: oven E-paikka ja vihje, kiinni päivällä, rahat eivät riitä, aloitus (vihkon hinta), rajaus (lippu ja numerotaulu
## ruudulla, ruutu vähintään 40 px), tussin askel ja kierto reunan yli, leima ja väärä leima, väärä huuto, leimaamaton rivi, rivi täyteen ja
## BINGO, toinen kierros salin pelaajalle, palkinnot, kello, päiväraja tallessa, toinen ilta samana päivänä estetty, kahden rivin
## bingo, keskeytys ja voittojen osuus simuloituna.

const Arvonta := preload("res://scripts/bingo_arvonta.gd")
const Lippu := preload("res://scripts/bingo_lippu.gd")
const Ajo := preload("res://tools/testit/bingo_ajo.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("BG OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_bingo_" + suffix + ".png")
	return "user://bingo_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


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


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["bingo", "bingo_voitto"]:
		main.tilat.firsts.erase(k)
	main.clock_min = 12.0 * 60.0
	main.money = 20.0
	main.has_sausage = false
	main._bingo_day = -1
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	main._enter_kajaani()
	await _frames(30)
	_ok(main.kajaani.spots.has("bingo"), "City Bingon E-paikka kartalla")
	if not main.kajaani.spots.has("bingo"):
		return
	var door: Vector3 = main.kajaani.spots.bingo[0]
	main.kajaani.enter_at(door, 0.0)
	await _frames(20)
	print("BG ovi %s, vihje '%s'" % [door.round(), main.kajaani.hint])
	_ok(main.kajaani.hint.contains("City Bingo"), "oven vihje")
	main._on_kajaani_acted("bingo")
	_ok(main.state == "in_kajaani" and main._msg.text.contains("kiinni"), "kiinni klo 12 ('%s')" % main._msg.text)
	# Talo ja ovi ulkoa vapaalla kameralla (BINGO-kyltti oven pielessä).
	var fc := Camera3D.new()
	fc.far = 2000.0
	main.add_child(fc)
	var dg: Vector3 = main.kajaani.to_global(door)
	var ko: Vector3 = main.kajaani.get_meta("spot_out_bingo", Vector3(0, 0, 1))
	fc.look_at_from_position(dg + ko * 9.0 + ko.cross(Vector3.UP) * 3.0 + Vector3(0, 2.2, 0), dg - ko * 2.0 + Vector3(0, 2.6, 0))
	fc.current = true
	await _frames(4)
	await _snap("ovi")
	# Koko julkisivu kadun yli (vertailu: Yhdyspankki_Kajaani_1989.jpg, sama suunta Yhdyspankki oikealla).
	var sivu: Vector3 = ko.cross(Vector3.UP)
	fc.look_at_from_position(dg + ko * 15.0 - sivu * 1.0 + Vector3(0, 2.0, 0), dg - sivu * 3.0 + Vector3(0, 4.2, 0))
	await _frames(4)
	await _snap("talo")
	fc.look_at_from_position(dg + ko * 7.5 - sivu * 2.5 + Vector3(0, 1.7, 0), dg - sivu * 2.5 + Vector3(0, 1.9, 0))
	await _frames(4)
	await _snap("katutaso")
	fc.queue_free()
	main.kajaani.walker.activate_camera()
	main.kajaani.block_interact()
	await _frames(3)

	# --- Rahat eivät riitä.
	main.clock_min = 18.0 * 60.0
	main.money = 1.0
	main._on_kajaani_acted("bingo")
	await _frames(4)
	_ok(main._bingo_game == null and main._bingo_day != main.day, "ilman rahaa ei vihkoa ('%s')" % main._msg.text)

	# --- Ilta pääohjelman kautta.
	main.money = 20.0
	var maine0: float = main.maine
	main.kajaani.block_interact()
	var t0 := Time.get_ticks_msec()
	main._on_kajaani_acted("bingo")
	print("BG sali ja peli %d ms" % (Time.get_ticks_msec() - t0))
	await _frames(6)
	var g = main._bingo_game
	_ok(main.state == "minigame" and g != null, "peli alkoi (tila %s)" % main.state)
	if g == null:
		return
	var ajo: RefCounted = Ajo.new(g)
	_ok(is_equal_approx(main.money, 20.0 - main.BINGO_PRICE), "vihko maksoi %.0f mk" % main.BINGO_PRICE)
	_ok(main.tilat.firsts.has("bingo"), "ensikerta kirjattu")
	await ajo.vaihe("alku", 0.8)
	await _snap("alku")
	var vs := Vector2(main.get_viewport().get_visible_rect().size)
	var scr := Rect2(Vector2.ZERO, vs)
	_ok(g._tilanne().contains("Kierros 1") and g._tilanne().contains("yksi rivi"), "kierroksen kuvio ('%s')" % g._tilanne())
	_ok(g._cam.current, "pelin kamera käytössä")
	# Kortit: joka sarakkeessa viisi eri numeroa sarakkeen alueelta.
	var card_ok := true
	for card: Array in g.a.kortit:
		for c in 5:
			var seen := {}
			for r in 5:
				var v: int = card[r * 5 + c]
				if v < c * 15 + 1 or v > c * 15 + 15 or seen.has(v):
					card_ok = false
				seen[v] = true
	_ok(card_ok and g.a.kortit.size() == 3, "kolme korttia, numerot sarakkeittain B 1–15 ... O 61–75")
	# Arvonta: pelaajan ensimmäisen kortin ylin rivi tulee ensin.
	var row: Array = g.a.kortit[0].slice(0, 5)
	g.a.rig(row)
	g.press()
	_ok(g.phase() == "peli", "kierros alkoi")
	await ajo.hetki(80)
	var a: Vector2 = g._ruudulla(Lippu.metreina(Vector2.ZERO))
	var b: Vector2 = g._ruudulla(Lippu.metreina(Lippu.KOKO))
	_ok(scr.has_point(a) and scr.has_point(b), "lippu ruudulla (%s–%s / %s)" % [a.round(), b.round(), vs])
	_ok(g.cell_px() >= 40.0, "ruutu vähintään 40 px (%.0f)" % g.cell_px())
	# Tussin askeleet: ruutu kerrallaan, kortista toiseen ja reunan yli.
	g.kohdista(0, 0, 0)
	g.askella(Vector2i(1, 1))
	_ok(Lippu.osuma(g._kohta, 0.0) == [0, 1, 1], "tussi askeltaa ruudun (%s)" % [Lippu.osuma(g._kohta, 0.0)])
	g.kohdista(0, 2, 4)
	g.askella(Vector2i(1, 0))
	_ok(Lippu.osuma(g._kohta, 0.0) == [1, 2, 0], "seuraavalle kortille (%s)" % [Lippu.osuma(g._kohta, 0.0)])
	g.kohdista(0, 0, 0)
	g.askella(Vector2i(-1, 0))
	_ok(Lippu.osuma(g._kohta, 0.0) == [2, 0, 4], "reunan yli toiselle puolelle (%s)" % [Lippu.osuma(g._kohta, 0.0)])
	await ajo.numeroita(1)
	_ok(g.called() == [row[0]] and main._bingo_halli.taulu.huudetut.has(row[0]), "ensimmäinen numero huudettiin ja syttyi tauluun")
	# Katse tauluun: taulu, kuuluttaja ja pallokone ruudulla.
	g.katso = true
	await ajo.hetki(50)
	var H = main._bingo_halli
	for q: Array in [["taulun vasen yläkulma", H.TAULU_PAIKKA + Vector3(-1.6, 0.6, 0)], ["taulun oikea alakulma", H.TAULU_PAIKKA + Vector3(1.6, -0.6, 0)], ["kuuluttaja", H.KUULUTTAJA + Vector3(0, 1.5, 0)]]:
		_ok(scr.has_point(g._cam.unproject_position(H.to_global(q[1]))), "%s ruudulla" % q[0])
	await _snap("taulu")
	g.katso = false
	await ajo.hetki(40)
	await ajo.leimaa(0, 0)
	_ok(g.a.leimat[0][0], "leima huudettuun numeroon")
	await _snap("leima")
	# Väärä leima: huutamaton numero. Muste jää, mutta rivi ei kelpaa.
	await ajo.leimaa(1, 24)
	_ok(g.a.leimat[1][24] and g.story().contains("ei ole huudettu"), "väärä leima jää korttiin ('%s')" % g.story())
	g.huuda_bingo()
	_ok(g._vaarat == 1 and g.phase() == "peli" and g.story().contains("Ei ole bingoa"), "väärä huuto ('%s')" % g.story())
	await ajo.hetki(40)
	await _snap("vaara_huuto")
	# Rivi huudettu, mutta leimat puuttuvat: ei kelpaa.
	await ajo.numeroita(5)
	g.huuda_bingo()
	_ok(g._vaarat == 2 and g.story().contains("leimat puuttuvat"), "leimaamaton rivi ei kelpaa ('%s')" % g.story())
	await ajo.hetki(4)
	_ok(g.a.unohtunut().size() == 4, "leimaamaton numero tiedossa vihjettä varten (%s)" % [g.a.unohtunut()])
	await ajo.leimaa_huudetut(0)
	_ok(g.a.bingo_card() == 0 and g.phase() == "peli", "rivi leimattu kortilla 1")
	await _snap("rivi")
	g.huuda_bingo()
	_ok(g.phase() == "tarkistus" and g._voittaja == "", "BINGO: rivi luetaan")
	await ajo.kunnes(func() -> bool: return g._luettu >= 3)
	await _snap("bingo")
	_ok(await ajo.vaihe("tulos", 0.8), "emäntä toi palkinnon")
	_ok(g.story().contains("Voitit"), "voitto kerrotaan ('%s')" % g.story())
	await _snap("voitto")

	# --- Kierros 2: Eilan kortin kaksi ylintä riviä tulevat ensin, pelaaja ei ehdi.
	g.press()
	_ok(await ajo.vaihe("alku", 0.8) and g.round_i() == 1, "toinen kierros")
	g.a.rig(g.a.salin_kortti("Eila")[0].slice(0, 10))
	g.press()
	await ajo.numeroita(6)
	await ajo.hetki(20)
	await _snap("kierros2")
	_ok(await ajo.vaihe("tarkistus", 0.6, 4000), "salista huudetaan")
	_ok(g._voittaja == "Eila" and g.called().size() == 10, "Eila huusi kymmenennen numeron jälkeen (%s, %d)" % [g._voittaja, g.called().size()])
	await _snap("havio")
	_ok(await ajo.vaihe("tulos", 0.8), "häviön tulos")
	_ok(g.story().contains("Eila voitti") and g.story().contains("vaille"), "häviö kerrotaan ('%s')" % g.story())
	g.press()
	_ok(await ajo.vaihe("loppu", 1.0), "illan loppu")
	await _snap("loppu")
	var c0: float = main.clock_min
	var tulos: Dictionary = g.tulos()
	_ok(not tulos.quit and tulos.voitot == [true, false] and int(tulos.vaarat) == 2, "ilta päättyi (%s)" % [tulos])
	g.press()
	await _frames(10)
	_ok(ajo.viat.is_empty(), "peli ei jäänyt jumiin %s" % [ajo.viat])
	_ok(main._bingo_game == null and main.state == "in_kajaani", "takaisin Kajaaniin (%s)" % main.state)
	_ok(main.kajaani.walker.visible and not H.visible and get_viewport().get_camera_3d() != null and not H.is_ancestor_of(get_viewport().get_camera_3d()), "kävelijän kamera palasi, sali piilossa")
	_ok(main.has_sausage and main.tilat.firsts.has("bingo_voitto"), "palkinto: lenkkimakkara mukana")
	_ok(is_equal_approx(main.money, 20.0 - main.BINGO_PRICE), "ei rahaa kierroksesta 1 (%.2f)" % main.money)
	_ok(is_equal_approx(main.maine, minf(maine0 + 1.0, 100.0)), "maine +1")
	_ok(main.clock_min - c0 >= main.BINGO_GAME_MIN - 0.5 or main.clock_min < c0, "kello eteni (%.0f -> %.0f)" % [c0, main.clock_min])
	print("BG viesti '%s'" % main._msg.text)
	_ok(main._msg.text.contains("lenkkimakkara"), "loppuviesti kertoo palkinnon")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(int(cfg.get_value("paivarajat", "bingo", -1)) == main.day, "päiväraja tallessa")
	# Toinen ilta samana päivänä.
	main.clock_min = 18.0 * 60.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("bingo")
	await _frames(4)
	_ok(main._bingo_game == null, "toinen ilta samana päivänä estetty ('%s')" % main._msg.text)

	# --- Pääpalkinto: kaksi riviä pelaajalle (pakotettu ilta, sama sali).
	t0 = Time.get_ticks_msec()
	main._start_bingo(true)
	print("BG toinen ilta alkoi %d ms" % (Time.get_ticks_msec() - t0))
	await _frames(6)
	var g2 = main._bingo_game
	_ok(g2 != null and main._bingo_halli == H and H.visible, "pakotettu ilta alkaa samassa salissa")
	if g2 != null:
		var m0: float = main.money
		var ajo2: RefCounted = Ajo.new(g2)
		ajo2.askelia = 6
		await ajo2.pelaa([false, true], false)
		_ok(ajo2.viat.is_empty() and ajo2.loppu, "toinen ilta loppuun %s" % [ajo2.viat])
		await _frames(6)
		_ok(is_equal_approx(main.money, m0 + main.BINGO_KORTTI), "ostokortti %.0f mk (%.2f -> %.2f)" % [main.BINGO_KORTTI, m0, main.money])
	# --- Keskeytys.
	main._start_bingo(true)
	await _frames(6)
	var g3 = main._bingo_game
	if g3 != null:
		var c1: float = main.clock_min
		g3.bot = true
		g3.press()
		await _frames(20)
		g3._quit()
		await _frames(6)
		_ok(main._bingo_game == null and main._msg.text.contains("kesken"), "keskeytys ('%s')" % main._msg.text)
		_ok(main.clock_min - c1 < 30.0, "keskeytys ei vie koko iltaa")

	# --- Tasapaino: täydellisen pelaajan voitto-osuus ja kierroksen pituus simuloituna.
	var sim := Arvonta.new(1234)
	for ri in 2:
		var wins := 0
		var calls := 0
		for i in 300:
			var r: Array = sim.simulate_round(ri)
			wins += 1 if r[0] else 0
			calls += int(r[1])
		var osuus := wins / 300.0
		var pituus := calls / 300.0
		var vali: float = Arvonta.ROUNDS[ri].vali
		print("BG simulaatio kierros %d: voitto-osuus %.2f, numeroita keskimäärin %.1f (%.0f s)" % [ri + 1, osuus, pituus, pituus * vali])
		_ok(osuus > 0.2 and osuus < 0.5, "kierros %d: täydellinen pelaaja voittaa noin joka kolmannen (%.2f)" % [ri + 1, osuus])
		_ok(pituus * vali < 150.0, "kierros %d kestää alle 2,5 min (%.0f s)" % [ri + 1, pituus * vali])
	print("BG valmis, vikoja %d" % vikoja)
