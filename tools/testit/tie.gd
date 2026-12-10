extends Node
## Tien laskurit (scripts/tarina_tila.gd tie, main.ansio, #159). Ajo: aja.sh scene tie
## Tarkistaa: osuuden ja tien nimen rajat, ansio(0/-5/tuntematon), oikeat maksukohdat (pullot, kesäduuni, Kaisua +/−,
## pontikka, kätkö, teini, valeostaja): raha kasvaa täsmälleen maksun verran ja yksi laskuri saman verran, rehellisen
## rahan luottamus kerran päivässä (>= 5 €), Santun tiekommentti kerran, lähdekoodin `money +=` -rivit ja tallennus.

const Quests := preload("res://scripts/quests.gd")
const Luottamus := preload("res://scripts/luottamus.gd")
const TarinaTila := preload("res://scripts/tarina_tila.gd")

var main
var vikoja := 0
var odotus := {"rehellinen": 0.0, "harmaa": 0.0, "huume": 0.0}  # testin oma kirjanpito


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TIE OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _uusi_paiva() -> void:
	main._today.clear()


func _lask(n: String) -> float:
	return float(_t().tie.get(n, 0.0))


## Funktion runko lähteestä (rakennetarkistukset).
func _runko(src: String, nimi: String) -> String:
	var a := src.find("\nfunc " + nimi + "(")
	if a < 0:
		return ""
	var b := src.find("\nfunc ", a + 5)
	return src.substr(a, b - a if b > 0 else -1)


## Ajaa maksun ja tarkistaa: raha +odotettu, laskuri tie +odotettu, muut laskurit ennallaan, luottamus +dl.
func _maksu(nimi: String, tie: String, f: Callable, dl := 0.0) -> float:
	var m0: float = main.money
	var l0: float = _t().arvo("luottamus")
	var ennen := {}
	for k in TarinaTila.TIET:
		ennen[k] = _lask(k)
	f.call()
	var dm: float = main.money - m0
	var muut_ok := true
	for k in TarinaTila.TIET:
		if k != tie:
			muut_ok = muut_ok and _lask(k) == ennen[k]
	var dt: float = _lask(tie) - ennen[tie] if tie != "" else 0.0
	var dlu: float = _t().arvo("luottamus") - l0
	var ok: bool = dm > 0.0 and absf(dt - dm) < 0.001 and muut_ok and absf(dlu - dl) < 0.001
	if tie != "":
		odotus[tie] += dm
	_ok(ok, "%s: raha %+.2f, %s %+.2f, muut ennallaan %s, luottamus %+.0f (odotus %+.0f)" % [nimi, dm, tie, dt, muut_ok, dlu, dl])
	return dm


func _rikos_osa(tiedosto: String):
	for r in main.rikos:
		if r.get_script() != null and r.get_script().resource_path.ends_with(tiedosto):
			return r
	return null


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")

	# K11: osuus ja tien nimi rajoilla (r, h, d).
	var rajat := [[0.0, 0.0, 0.0, 0.0, "puhdas"], [100.0, 0.0, 0.0, 0.0, "puhdas"], [85.0, 15.0, 0.0, 0.15, "harmaa"],
		[50.0, 50.0, 0.0, 0.5, "harmaa"], [49.0, 51.0, 0.0, 0.51, "pimea"], [75.0, 0.0, 25.0, 0.5, "harmaa"],
		[50.0, 0.0, 25.0, 2.0 / 3.0, "pimea"], [0.0, 0.0, 10.0, 2.0, "pimea"], [86.0, 14.0, 0.0, 0.14, "puhdas"]]
	for r in rajat:
		var o: float = TarinaTila.osuus(r[0], r[1], r[2])
		var n: String = TarinaTila.tien_nimi(o)
		_ok(absf(o - r[3]) < 0.0001 and n == r[4], "K11 (%.0f, %.0f, %.0f) -> %.3f %s" % [r[0], r[1], r[2], o, n])

	# Uusi peli: nollat.
	var q0 := Quests.new()
	_ok(q0.tarina.ansaittu() == 0.0 and q0.tarina.tie_osuus() == 0.0 and q0.tarina.tie.is_empty(), "K8 uusi peli: laskurit nollassa")

	# Pelille tuore tila (velkalähde säilyy), ettei testimaailman tallennus vaikuta.
	var vanha_q = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = vanha_q.tarina.lahteet
	_uusi_paiva()

	# K1: nolla, negatiivinen ja tuntematon tie: raha muuttuu kuten ennen (K9), laskurit eivät.
	for c in [[0.0, "rehellinen"], [-5.0, "harmaa"], [7.0, "tuntematon"]]:
		var m0: float = main.money
		main.ansio(c[0], c[1])
		_ok(main.money - m0 == c[0] and _t().ansaittu() == 0.0 and _t().arvo("luottamus") == 0.0,
			"K1 ansio(%.0f, %s): raha %+.0f, ansaittu %.0f" % [c[0], c[1], main.money - m0, _t().ansaittu()])
	_ok(not _t().kirjaa_ansio(5.0, "tuntematon") and _t().ansaittu() == 0.0, "K1 kirjaa_ansio tuntematon -> false")

	# K10, K12: oikeat maksukohdat. Pullot alle 5 € eivät anna luottamusta.
	_maksu("pullot", "rehellinen", func() -> void: main._pullonkeraus())
	_uusi_paiva()
	_maksu("kesäduuni (eka rehellinen >= 5 € päivässä)", "rehellinen", func() -> void: main._kesaduuni(), 2.0)
	_maksu("rehellinen 10 € samana päivänä", "rehellinen", func() -> void: main.ansio(10.0, "rehellinen"))
	_uusi_paiva()
	_maksu("Kaisua +20 (oma luottamussyy)", "rehellinen", func() -> void: main._kaisua_paid(20.0, "", "rehellinen"))
	var m0k: float = main.money
	var a0k: float = _t().ansaittu()
	main._kaisua_paid(-5.0, "", "rehellinen")
	_ok(main.money - m0k == -5.0 and _t().ansaittu() == a0k, "K4 Kaisua −5: raha %+.0f, laskurit ennallaan" % (main.money - m0k))
	_uusi_paiva()
	_maksu("pontikka", "harmaa", func() -> void: main.ansio(main.PONTIKKA_SELL, "harmaa"))
	var lippu_ennen: bool = _t().lippu("tie_kommentti")
	main.asema_katkot["vaala"] = 1
	_maksu("radanvarren kätkö", "harmaa", func() -> void: main._take_cache("vaala"))
	# K13: kommentti kerran, kun ansaittu >= 100 ja osuus >= 0,15 (kätkö ylittää molemmat), luottamus ei muutu.
	var lippu_jalkeen: bool = _t().lippu("tie_kommentti") and _t().lippu("tie_kommentti_kertomatta")
	var lu0: float = _t().arvo("luottamus")
	var e1: String = main._santtu_trust_hello()
	var e2: String = main._santtu_trust_hello()
	_ok(not lippu_ennen and lippu_jalkeen and e1 == Luottamus.LINE_TIE and e2 != Luottamus.LINE_TIE and _t().arvo("luottamus") == lu0,
		"K13 lippu ennen kätköä %s, jälkeen %s, eka '%s', toka '%s'" % [lippu_ennen, lippu_jalkeen, e1.left(30), e2.left(30)])
	main.ansio(50.0, "harmaa")
	odotus.harmaa += 50.0
	_ok(not _t().lippu("tie_kommentti_kertomatta"), "K13 uusi ansio ei nosta lippua uudelleen")
	_maksu("Kaisuan pimeä keikka +40 (#163)", "harmaa", func() -> void: main._kaisua_paid(40.0, "", "harmaa"))
	# Huume: teini (arpa 1.0 = ei paljastu) ja valeostaja (aito ostaja).
	main.laake["opiaatti"] = main.laake.get("opiaatti", 0) + 1
	_maksu("myynti teinille", "huume", func() -> void: main._teini_myy("opiaatti", 1.0))
	var vo = _rikos_osa("valeostaja.gd")
	if vo == null:
		_vika("valeostajaa ei löytynyt main.rikos-listasta")
	elif not "hs" in main:
		# valeostaja._myy kutsuu game.hs.myyty, jota main.gd:ssä ei ole (V-198, ennestään rikki): vain lähdetarkistus alla.
		print("TIE valeostajan maksu ei tarkistettu: main.hs puuttuu (V-198)")
	else:
		var vale0: bool = vo.vale
		vo.vale = false
		main.laake["opiaatti"] = main.laake.get("opiaatti", 0) + 1
		_maksu("valeostaja (aito)", "huume", func() -> void: vo._myy("opiaatti"))
		vo.vale = vale0
	main._talk_box.close()
	var kaikki_ok := true
	for k in TarinaTila.TIET:
		kaikki_ok = kaikki_ok and absf(_lask(k) - odotus[k]) < 0.001
	var o: float = _t().tie_osuus()
	var oo: float = TarinaTila.osuus(odotus.rehellinen, odotus.harmaa, odotus.huume)
	print("TIE r=%.2f h=%.2f d=%.2f osuus=%.3f nimi=%s" % [_lask("rehellinen"), _lask("harmaa"), _lask("huume"), o, TarinaTila.tien_nimi(o)])
	_ok(kaikki_ok and absf(o - oo) < 0.0001, "K10 laskurit vastaavat maksuja (odotus r=%.2f h=%.2f d=%.2f osuus %.3f)" % [odotus.rehellinen, odotus.harmaa, odotus.huume, oo])

	# K2: jokainen `money +=` scripts/-hakemistossa on ansio-funktiossa tai merkitty poikkeukseksi.
	var re := RegEx.create_from_string("\\bmoney\\s*\\+=")
	var ansio_runko := _runko(src, "ansio")
	var luvatut := 0
	var poikkeukset := 0
	var tiedostot := 0
	var hakemistot := ["res://scripts"]
	while not hakemistot.is_empty():
		var hk: String = hakemistot.pop_back()
		for d in DirAccess.get_directories_at(hk):
			hakemistot.append(hk + "/" + d)
		for f in DirAccess.get_files_at(hk):
			if not f.ends_with(".gd"):
				continue
			tiedostot += 1
			var rivit := FileAccess.get_file_as_string(hk + "/" + f).split("\n")
			var funk := ""
			for i in rivit.size():
				var rv: String = rivit[i]
				if rv.begins_with("func "):
					funk = rv.get_slice("(", 0).trim_prefix("func ")
				if re.search(rv) == null:
					continue
				if f == "main.gd" and funk == "ansio":
					luvatut += 1
				elif "ei ansio:" in rv:
					poikkeukset += 1
				else:
					_vika("K2 %s/%s:%d merkitsemätön: %s" % [hk, f, i + 1, rv.strip_edges()])
	_ok(luvatut == 1 and ansio_runko != "", "K2 %d tiedostoa: ansio-funktiossa %d, poikkeuksia %d" % [tiedostot, luvatut, poikkeukset])

	# K4, K5: maksukohdat kutsuvat ansiota oikealla tiellä, kino on poikkeus.
	var kohdat := [["_on_muikku_finished", "\"rehellinen\")"], ["_on_kranaatinheitin_finished", "\"rehellinen\")"],
		["_on_tanko_finished", "\"rehellinen\")"], ["_on_jaahalli_finished", "\"rehellinen\")"], ["_on_kajaus_finished", "\"rehellinen\")"],
		["_on_teatteri_finished", "\"rehellinen\")"], ["_kesaduuni", "\"rehellinen\")"], ["_pullonkeraus", "\"rehellinen\")"],
		["_hommat_reward", "\"rehellinen\", false)"], ["_tervahauta_done", "\"rehellinen\", false)"],
		["_kaisua_paid", "ansio(amount, tie, false)"], ["_pontikka_sell_logic", "ansio(PONTIKKA_SELL, \"harmaa\")"],
		["_take_cache", "ansio(CACHE_MONEY, \"harmaa\")"], ["_teini_myy", "ansio(price, \"huume\")"], ["_kino_liimaus_result", "ei ansio:"]]
	for k in kohdat:
		_ok(k[1] in _runko(src, k[0]), "K4/K5 %s: %s" % [k[0], k[1]])
	var vsrc := FileAccess.get_file_as_string("res://scripts/rikos/valeostaja.gd")
	var tsrc := FileAccess.get_file_as_string("res://scripts/rikos/turnajaiset.gd")
	_ok("game.ansio(price, \"huume\")" in _runko(vsrc, "_myy"), "K5 valeostaja._myy: game.ansio(price, \"huume\")")
	_ok("game.ansio(float(p.raha), \"rehellinen\")" in tsrc, "K4 turnajaiset: game.ansio(float(p.raha), \"rehellinen\")")
	# K12: luottamus rehellisestä rahasta vain ansio-funktiosta.
	_ok(src.count("_luottamus(\"rehellinen_raha\")") == 1 and "_luottamus(\"rehellinen_raha\")" in ansio_runko,
		"K12 rehellinen_raha vain ansiosta (%d kutsua)" % src.count("_luottamus(\"rehellinen_raha\")"))

	# K8: tallennuksen kierros, vanha tallennus ja tuntematon alaavain.
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var q1 := Quests.new()
	q1.load_from(cfg)
	_ok(q1.tarina.tie == _t().tie and q1.tarina.tie_osuus() == o, "K8 kierros: %s" % [q1.tarina.tie])
	var c2 := ConfigFile.new()
	c2.set_value("tarina_tila", "versio", 1)
	c2.set_value("tarina_tila", "naytos", 1)
	c2.set_value("tarina_tila", "tie", {"rehellinen": 10.0, "harmaa": 5.0, "kirppis": 3.0})
	var t2 := TarinaTila.new()
	t2.load_from(c2)
	var c3 := ConfigFile.new()
	t2.save_to(c3)
	var t3 := TarinaTila.new()
	t3.load_from(c3)
	_ok(t3.tie.get("kirppis") == 3.0 and t3.ansaittu() == 15.0 and t3.tie_osuus() == TarinaTila.osuus(10.0, 5.0, 0.0),
		"K8 tuntematon alaavain säilyy: %s, ansaittu %.0f" % [t3.tie, t3.ansaittu()])
	cfg.set_value("tarina_tila", "tie", null)  # null poistaa avaimen
	var q4 := Quests.new()
	q4.load_from(cfg)
	_ok(q4.tarina.tie.is_empty() and q4.tarina.ansaittu() == 0.0, "K8 vanha tallennus ilman avainta: nollat")
	print("TIE valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("TIE OK kaikki tarkistukset")
