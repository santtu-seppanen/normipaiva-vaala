extends Node
## Päiväkirjan etusivu "Tilanne" (tilanne.gd, tilanne_sivu.gd, docs/tarinan-ohjaus.md). Ajo: aja.sh scene paivakirjan_tilanne.
## Tarkistaa: joka luvulla on päämäärä ja joka syyllä teksti, tekstit mahtuvat kahdelle riville, sanojen rajat ovat samat
## kuin loppujen ehdot, ketkä näkyvät missäkin vaiheessa, muutoksen syy, tallennus ja vihkon merkki. Kuvat: _pt_<nimi>.

const Tilanne := preload("res://scripts/tilanne.gd")
const TilanneSivu := preload("res://scripts/tilanne_sivu.gd")
const Muutto := preload("res://scripts/rikos/muutto_kajaani.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const TarinaTila := preload("res://scripts/tarina_tila.gd")

var main
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if not cond:
		vikoja += 1
	print(("PT OK " if cond else "TESTI VIKA ") + t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ruutu(nimi: String) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await load("res://tools/testit/ruutu.gd").kuva(self, a.substr(7).replace(".png", "_pt_" + nimi + ".png"))


func _kuva(nimi: String) -> void:
	var j = main._journal
	j.open_at("tilanne")
	await _odota(0.5)
	await _ruutu(nimi)
	j.toggle()
	await _odota(0.2)


func _nyt() -> Dictionary:
	return main.journal_data().tilanne


func _nakyy() -> Array:
	return _nyt().ihmiset.map(func(h: Dictionary) -> String: return h.kuka + ":" + h.id)


func _tekstit() -> void:
	var puuttuu: Array = main.quests.CHAPTERS.filter(func(ch: Dictionary) -> bool:
		return not ch.get("parallel", false) and not Tilanne.PAAMAARA.has(ch.id)).map(func(ch: Dictionary) -> String: return ch.id)
	_ok(puuttuu.is_empty(), "joka luvulla on päämäärä, puuttuu %s" % [puuttuu])
	var ilman: Array = Luottamus.SYYT.keys().filter(func(k: String) -> bool: return Luottamus.SYYT[k].get("teksti", "") == "")
	_ok(ilman.is_empty(), "joka luottamuksen syyllä on teksti, puuttuu %s" % [ilman])
	var j = main._journal
	j.size = j.get_viewport_rect().size
	j._book = load("res://scripts/mg_draw.gd").notebook_rect(j.size)
	var lev: float = j._page(true).size.x - 54.0 - 98.0 - 16.0
	var rivit: Array = []
	for v in range(0, 101, 5):
		rivit.append_array([Tilanne.santtu(v), Tilanne.helena(v), Tilanne.roivainen(v), Tilanne.rahat(v / 100.0, 0)])
	rivit.append_array([Tilanne.helena(50, "lahtenyt"), Tilanne.helena(5, "varoitettu"), Tilanne.rahat(0.0, 888)])
	var pitkat := {}
	for d: Dictionary in rivit:
		if d.teksti.length() > Tilanne.RIVI_MAX or j._wrap(d.teksti, 17, lev, j._hand).size() > 2:
			pitkat[d.teksti] = true
	_ok(pitkat.is_empty(), "suhtautuminen mahtuu kahdelle riville, liian pitkät %s" % [pitkat.keys()])
	var vasen: Array = Tilanne.PAAMAARA.values() + Tilanne.ENNE.values()
	_ok(vasen.all(func(s: String) -> bool: return j._wrap("…" + s, 19, j._page(false).size.x - 100.0, j._hand).size() <= 2),
		"päämäärät ja enteet mahtuvat kahdelle riville")
	# Windowsin käsialafontti (Segoe Print) on noin 1,4 kertaa näin leveä: teksti pienenee, mutta mahtuu ja on luettava.
	var levea := FontVariation.new()
	levea.base_font = j._hand
	levea.spacing_glyph = 3
	var pienin := 99
	var ohi: Array = []
	for d: Dictionary in rivit:
		for so: Array in [TilanneSivu.sovita(j, d.teksti, 17, lev, 2, levea), TilanneSivu.sovita(j, d.sana, 21, lev - 90.0, 1, levea)]:
			pienin = mini(pienin, so[0])
			if so[1].size() > 2:
				ohi.append(d.teksti)
	var ero: float = levea.get_string_size(rivit[0].teksti, 0, -1, 17).x / j._hand.get_string_size(rivit[0].teksti, 0, -1, 17).x
	_ok(ero > 1.3 and ohi.is_empty() and pienin >= 12, "leveä fontti (× %.2f): mahtuu, pienin kirjain %d px" % [ero, pienin])


## Etusivun paras sana tarkoittaa, että lopun ehto täyttyy, ja huonoin, ettei täyty.
func _rajat() -> void:
	var vaarin: Array = []
	for l in range(0, 100, 5):
		for h in range(0, 100, 5):
			for k: float in [0.0, 29.0, 49.0, 50.0, 70.0, 89.0, 90.0, 100.0]:
				for o: float in [0.0, 0.14, 0.15, 0.5, 0.51, 2.0]:
					for velka: int in [0, 50]:
						var loppu: int = Muutto.valitse({"kuumuus": k, "ratsattu": false, "velka": velka, "tie": TarinaTila.tien_nimi(o), "helena": h, "luottamus": l})
						var hyva: bool = Tilanne.santtu(l).id == "oma" and Tilanne.helena(h).id == "yhdessa" and Tilanne.rahat(o, velka).id == "puhdas" \
							and Tilanne.roivainen(k).id != "tulikuuma"
						if hyva != (loppu == 6):
							vaarin.append([l, h, k, o, velka, loppu])
						if (Tilanne.roivainen(k).id == "tulikuuma") != (loppu == 1):
							vaarin.append(["kuuma", k, loppu])
	_ok(vaarin.is_empty(), "sanat ja paras loppu samoilla rajoilla, väärin %d %s" % [vaarin.size(), vaarin.slice(0, 3)])
	_ok(range(1, 8).all(func(n: int) -> bool: return Tilanne.ENNE.has(n)), "joka lopulla on enne")


func _merkki() -> bool:
	return main._vihko_hud.visible


func run() -> void:
	var n := 0
	while (main.cutscene.busy or main.state != "ulkona") and n < 900:
		await get_tree().process_frame
		n += 1
	main._testi_hud = true
	main._hud.visible = true
	main.mokki.ensure_built()
	main._place_on_foot(main.mokki.santtu.global_position + Vector3(4.0, 0.3, 3.0))
	main.walker_out.activate_camera()
	var t = main.quests.tarina
	var f: Array = main.tilat.firsts
	_tekstit()
	_rajat()
	_ok(main._journal._last_tab == "tilanne" and main._journal.TABS[0][0] == "tilanne", "O avaa etusivun ensimmäisenä")
	# Ensimmäinen ilta: vain Santtu, päämääränä yösija.
	for l in ["yo_1", "arki_vanha"]:
		t.liput.erase(l)
	var d := _nyt()
	_ok(main.arki.prologi() and d.paamaara == Tilanne.PAAMAARA.prologi and d.tavoite != "", "ensimmäinen ilta: '%s' / '%s'" % [d.paamaara, d.tavoite])
	_ok(_nakyy() == ["santtu:epaluuloinen"], "ensimmäisenä iltana vain Santtu: %s" % [_nakyy()])
	_ok(d.enne == "", "ei ennettä ennen näytöstä III")
	await _naytos1(t, f)
	await _naytos2(t, f)
	await _naytos3(t, f)
	if Touch.active:
		await _kosketus()
	print("PT valmis, vikoja %d" % vikoja)


func _naytos1(t, f: Array) -> void:
	for l in ["yo_1", "ilta_auki", "ilta_esitelty", "heippalappu", "hommat_ok", "hommat_3pv", "loylyt_juttu"]:
		t.aseta_lippu(l)
	main.hommat.active = false
	f.append_array(["santtu", "arki_halko", "arki_kahvi", "arki_kalja"])
	main.clock_min = 13.0 * 60.0
	main.day = 4
	await _odota(1.2)
	# Syy ja merkki: taso muuttuu kerran, ja seuraava O avaa etusivun.
	t.aseta("luottamus", 20.0)
	await _odota(0.8)
	main._journal.open_at("tarina")
	main._journal.toggle()
	_ok(main._journal._last_tab == "tarina" and not _merkki(), "etusivu luettu, merkkiä ei ole")
	main._luottamus("tahti_3")
	_ok(t.syyt.luottamus == ["hommat tuli tehtyä", 1.0], "muutoksen syy muistissa: %s" % [t.syyt.luottamus])
	await _odota(0.8)
	_ok(main._journal._last_tab == "tarina" and not _merkki(), "sama taso (23): ei merkkiä")
	main._luottamus("tahti_4")
	await _odota(0.8)
	_ok(main._journal._last_tab == "tilanne" and _merkki(), "taso vaihtui (28): merkki, ja O avaa etusivun")
	t.aseta("luottamus", 0.0)
	t.syyt.clear()
	t.muuta("luottamus", -4.0, "ei muutu")
	_ok(t.syyt.is_empty(), "syytä ei kirjata, jos arvo ei muutu")
	t.aseta("luottamus", 30.0)
	main._luottamus("korpikalle")
	_ok(t.syyt.luottamus[1] == -1.0, "lasku kirjataan alaspäin: %s" % [t.syyt.luottamus])
	var cfg := ConfigFile.new()
	t.save_to(cfg)
	var b = TarinaTila.new()
	b.load_from(cfg)
	_ok(b.syyt == t.syyt and b._muut.is_empty(), "syyt säilyvät tallennuksessa")
	main.ansio(40.0, "rehellinen")
	main._tav_merkki_ms = 0
	main._tavoite_merkit()
	_ok(_nakyy() == ["santtu:lampeneva", "rahat:puhdas"], "näytös I: %s" % [_nakyy()])
	_ok(_nyt().paamaara == Tilanne.PAAMAARA.luku2, "luku 1: '%s', tavoite '%s'" % [_nyt().paamaara, _nyt().tavoite])
	await _kuva("naytos1")


func _napauta(p: Vector2) -> void:
	for alas: bool in [true, false]:
		var e := InputEventScreenTouch.new()
		e.index = 3
		e.position = p
		e.pressed = alas
		Input.parse_input_event(e)
		for i in 4:
			await get_tree().process_frame


func _nappi(nimi: String) -> Dictionary:
	for b: Dictionary in Touch._buttons:
		if b.label == nimi and Touch._visible_btn(b):
			return b
	return {}


## Puhelin: Vihko-nappi avaa etusivun, napit eivät ole välilehtien päällä, välilehteä voi napauttaa ja Sulje sulkee.
func _kosketus() -> void:
	var j = main._journal
	j._last_tab = "tilanne"
	await get_tree().process_frame
	_ok(not _nappi("Vihko").is_empty(), "kosketus: Vihko-nappi ruudulla")
	await _ruutu("kosketus")
	await _napauta(_nappi("Vihko").pos)
	await _odota(0.4)
	_ok(j.visible and j._tab == "tilanne", "kosketus: Vihko avaa etusivun (%s)" % j._tab)
	var paalla: Array = []
	for b: Dictionary in Touch._buttons:
		for i in j.TABS.size():
			if j._tab_rect(i).grow(b.r * 1.2).has_point(b.pos):
				paalla.append([b.label, j.TABS[i][1]])
	_ok(paalla.is_empty() and Touch._buttons.size() == 1, "kosketus: napit eivät peitä välilehtiä %s" % [paalla])
	await _napauta(j._tab_rect(1).get_center())
	_ok(j._tab == "tarina", "kosketus: välilehden napautus vaihtaa sivun (%s)" % j._tab)
	await _napauta(_nappi("Sulje").pos)
	_ok(not j.visible and not get_tree().paused and not main.menu.visible, "kosketus: Sulje sulkee vihkon eikä avaa valikkoa")
	_ok(not _nappi("Kartta").is_empty(), "kosketus: pelin napit takaisin")


## Näytöksen I kaikki vaiheet tehdyiksi.
func _tee(naytos: int, t, f: Array) -> void:
	for ch in main.quests.CHAPTERS:
		if int(ch.get("naytos", 1)) == naytos and not ch.get("parallel", false):
			for st in ch.steps:
				var e: String = st.done.get_slice("|", 0).get_slice("&", 0)
				if e.begins_with("flag:"):
					t.aseta_lippu(e.trim_prefix("flag:"))
				elif not e.get_slice(":", 1) in f:
					f.append(e.get_slice(":", 1))


func _naytos2(t, f: Array) -> void:
	main.mokki.sauna_fixed = true
	main.hommat.sauna_fixed = true
	_tee(1, t, f)
	main.quests.heard["t_alku"] = true
	main.tynnyri.terva = main.TynnyriSauna.TERVA_L
	main.tynnyri.laudat = main.TynnyriSauna.LAUDAT
	main.tynnyri.kuljetettu = true
	_ok(_nyt().paamaara == Tilanne.PAAMAARA.avaimet and _nyt().matka == 1.0, "kaikki tehty, avaimet puuttuu: '%s' (%.2f)" % [_nyt().paamaara, _nyt().matka])
	t.naytos = 2
	f.append_array(["siitari", "lava", "helena_tavattu", "turnajaiset", "mopokisa_voitto"])
	t.aseta_lippu("tyokkari_kortti")
	t.aseta_lippu("helena_laituri")
	t.aseta("luottamus", 55.0)
	t.muuta("helena", 15.0, "kyyti laiturilta saunalle")
	t.muuta("helena", 15.0, "valssi lavalla")
	t.muuta("kuumuus", 35.0, "Pertzan löytyny akku")
	main.ansio(30.0, "harmaa")
	main.clock_min = 17.0 * 60.0
	main.day = 11
	main._tav_merkki_ms = 0
	main._tavoite_merkit()
	_ok(_nakyy() == ["santtu:luottaa", "helena:tykkaa", "roivainen:peraan", "rahat:harmaa"], "näytös II: %s" % [_nakyy()])
	_ok(_nyt().paamaara == Tilanne.PAAMAARA.luku_helena, "luku 5: '%s', '%s'" % [_nyt().paamaara, _nyt().tavoite])
	var he = main.rikos_osa("helena")
	he.varoitukset = 1
	_ok("helena:varoitettu" in _nakyy(), "varoitus näkyy")
	he.lahtenyt = true
	_ok("helena:lahtenyt" in _nakyy(), "Helenan lähtö näkyy")
	he.varoitukset = 0
	he.lahtenyt = false
	await _kuva("naytos2")


func _naytos3(t, f: Array) -> void:
	_tee(2, t, f)
	t.naytos = 3
	t.aseta_lippu("tehdas_vuoro")
	main.day = 19
	t.aseta("luottamus", 72.0)
	t.syyt["luottamus"] = ["kävin lauantaisaunassa", 1.0]
	t.aseta("helena", 62.0)
	t.syyt["helena"] = ["pubivisa yhessä", 1.0]
	t.aseta("kuumuus", 0.0)
	t.syyt["kuumuus"] = ["hiljanen päivä", -1.0]
	t.tie = {"rehellinen": 400.0, "harmaa": 20.0}
	_ok(_nyt().enne == Tilanne.ENNE[6], "kaikki kunnossa: '%s'" % _nyt().enne)
	await _kuva("naytos3_hyva")
	t.aseta("luottamus", 60.0)
	_ok(_nyt().enne == Tilanne.ENNE[5] and "santtu:luottaa" in _nakyy(), "Santun luottamus ei riitä: '%s'" % _nyt().enne)
	t.tie = {"rehellinen": 100.0, "huume": 200.0}
	_ok(_nyt().enne == Tilanne.ENNE[3] and "rahat:pimea" in _nakyy(), "pimeä raha: '%s'" % _nyt().enne)
	main.rikos_osa("velka").velka = 120
	_ok(_nyt().enne == Tilanne.ENNE[2] and "rahat:velka" in _nakyy(), "velka: '%s'" % _nyt().enne)
	t.aseta("kuumuus", 92.0)
	t.syyt["kuumuus"] = ["vein paketin", 1.0]
	t.aseta("helena", 35.0)
	t.syyt["helena"] = ["haisin apteekille", -1.0]
	_ok(_nyt().enne == Tilanne.ENNE[1] and "roivainen:tulikuuma" in _nakyy(), "kuumuus: '%s'" % _nyt().enne)
	await _kuva("naytos3_huono")
	main._journal.open_at("tarina")
	_ok(main._journal._tab == "tarina", "Tarina-sivu on toinen välilehti")
	main._journal.toggle()
	t.aseta_lippu("loppu_nahty")
	_ok(_nyt().enne == "", "lopun jälkeen ei ennettä")
