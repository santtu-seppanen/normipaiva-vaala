extends Node
## Santun luottamus (scripts/luottamus.gd, main._luottamus, #158). Ajo: aja.sh scene luottamus
## Tarkistaa: uuden pelin tarinarivi (sävy sanoin, ei lukua), tähtien määrät ja rajaus, päiväarvostelu yhdestä kohdasta,
## kertarajat (päivä, peli, ketju), sävyrajat 24/25 ja 49/50 tervehdyksissä ja rivillä, lavatervehdyksen etusija,
## rajan 50 repliikki kerran, tallennuksen kierros, vanha tallennus ja häätö (-8 kerran) viimeisenä.

const Quests := preload("res://scripts/quests.gd")
const Luottamus := preload("res://scripts/luottamus.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LT OK " + t)
	else:
		_vika(t)


func _rivi(q) -> String:
	return q.build([], func(_n: String) -> bool: return false, [], func(_k: String) -> String: return "", 1).tarina_rivi


func _t():
	return main.quests.tarina


func _arvo() -> float:
	return _t().arvo("luottamus")


## Päivän vaihto testissä: kertabonukset nollaan.
func _uusi_paiva() -> void:
	main._today.clear()


## Funktion runko main.gd:stä (rakennetarkistukset).
func _runko(src: String, nimi: String) -> String:
	var a := src.find("\nfunc " + nimi + "(")
	if a < 0:
		return ""
	var b := src.find("\nfunc ", a + 5)
	return src.substr(a, b - a if b > 0 else -1)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	# K1: uusi peli.
	var q0 := Quests.new()
	var r0 := _rivi(q0)
	var osat := r0.split(" · ")
	var numero := false
	for c in osat[osat.size() - 1]:
		numero = numero or c.is_valid_int()
	_ok(q0.tarina.arvo("luottamus") == 0.0 and osat[osat.size() - 1] == "Santtu: epäluuloinen" and not numero,
		"K1 uusi peli: luottamus %.0f, rivi '%s'" % [q0.tarina.arvo("luottamus"), r0])
	# Pelille tuore tila (velkalähde säilyy), ettei testimaailman tallennus vaikuta. Kaikki ilman odotusta.
	var vanha_q = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = vanha_q.tarina.lahteet
	# Mopo auki (#160): Santun avaimet tai "Melekein" eivät saa voittaa tervehdyksiä, ja lavapäivä vaatii mopon (K11).
	# Näytöksen 1 avaimet ja häätö latoon testaa tarina_mopo.
	_t().nosta_naytos(2)
	_uusi_paiva()
	# K2: tähdet alusta 50.
	var odotus := {1: -4.0, 2: -2.0, 3: 3.0, 4: 5.0, 5: 8.0}
	for n in [1, 2, 3, 4, 5]:
		_t().aseta("luottamus", 50.0)
		var d: float = main._luottamus("tahti_%d" % n)
		print("LT tahti %d: 50 -> %.0f (%+.0f)" % [n, _arvo(), d])
		_ok(d == odotus[n] and _arvo() == 50.0 + odotus[n], "K2 tahti %d: %+.0f" % [n, d])
	# K3: rajaus.
	_t().aseta("luottamus", 70.0)
	for i in 5:
		main._luottamus("tahti_5")
	var yla := _arvo()
	_t().aseta("luottamus", 30.0)
	for i in 10:
		main._luottamus("tahti_1")
	_ok(yla == 100.0 and _arvo() == 0.0, "K3 rajaus: 70 + 5×(+8) = %.0f, 30 + 10×(-4) = %.0f" % [yla, _arvo()])
	# K4: päiväarvostelu ja luottamus yhdestä kohdasta.
	for st in [5, 3, 1]:
		_t().aseta("luottamus", 50.0)
		var nr: int = main.hommat.reviews.size()
		main._santtu_arvio(st)
		print("LT arvio %d tähteä: arvosteluja +%d, luottamus 50 -> %.0f" % [st, main.hommat.reviews.size() - nr, _arvo()])
		_ok(main.hommat.reviews.size() == nr + 1 and _arvo() == 50.0 + odotus[st], "K4 arvio %d tähteä" % st)
	_ok(src.count("hommat.add_review(") == 1 and "_santtu_arvio(st)" in _runko(src, "_on_mokki_slept")
		and "_santtu_arvio(1)" in _runko(src, "_hommat_evict"),
		"K4 lähde: add_review-kutsuja %d, yöuni ja häätö kutsuvat _santtu_arviota" % src.count("hommat.add_review("))
	# K6: savusaunan korjaus kerran pelissä.
	_t().aseta("luottamus", 10.0)
	var s1: float = main._luottamus("saunakorjaus")
	_uusi_paiva()
	var s2: float = main._luottamus("saunakorjaus")
	_ok(s1 == 5.0 and s2 == 0.0 and "_luottamus(\"saunakorjaus\")" in _runko(src, "_hommat_finished"),
		"K6 saunakorjaus: %+.0f, toinen %+.0f" % [s1, s2])
	# K7: tervahauta kerran päivässä; paloi ja sammui eivät kutsu.
	var t1: float = main._luottamus("tervahauta") + main._luottamus("tervahauta_mestari")
	var t2: float = main._luottamus("tervahauta") + main._luottamus("tervahauta_mestari")
	_uusi_paiva()
	var t3: float = main._luottamus("tervahauta") + main._luottamus("tervahauta_mestari")
	var th := _runko(src, "_tervahauta_done")
	var haarat := th.substr(th.find("\"paloi\":"))
	_ok(t1 == 3.0 and t2 == 0.0 and t3 == 3.0 and th.count("_luottamus(") == 2 and not "_luottamus(" in haarat,
		"K7 tervahauta + mestari %+.0f, sama päivä %+.0f, uusi päivä %+.0f" % [t1, t2, t3])
	# K8: Kaisuan ketjut ja Korpi-Kalle.
	var k1: float = main._luottamus("kaisua", "testiketju_a")
	_uusi_paiva()
	var k2: float = main._luottamus("kaisua", "testiketju_a")
	var k3: float = main._luottamus("kaisua", "testiketju_b")
	var p1: float = main._luottamus("korpikalle")
	var p2: float = main._luottamus("korpikalle")
	_uusi_paiva()
	var p3: float = main._luottamus("korpikalle")
	_ok(k1 == 3.0 and k2 == 0.0 and k3 == 3.0, "K8 kaisua a %+.0f, a uudelleen %+.0f, b %+.0f" % [k1, k2, k3])
	_ok(p1 == -2.0 and p2 == 0.0 and p3 == -2.0 and "_luottamus(\"kaisua\", id)" in src,
		"K8 korpikalle %+.0f, sama päivä %+.0f, uusi päivä %+.0f" % [p1, p2, p3])
	# K9: huumekaupan loppu.
	_t().aseta("luottamus", 50.0)
	var y1: float = main._luottamus("yliannos")
	var y2: float = main._luottamus("yliannos")
	var v1: float = main._luottamus("pidatys")
	var v2: float = main._luottamus("pidatys")
	_ok(y1 == -8.0 and y2 == 0.0 and v1 == -10.0 and v2 == 0.0 and "_luottamus(cause)" in _runko(src, "_rikos_loppu"),
		"K9 yliannos %+.0f/%+.0f, pidätys %+.0f/%+.0f" % [y1, y2, v1, v2])
	# K10, K12: sävyt, rivit ja tervehdykset. Hommapäivä kesken, ettei ensipäivä- tai lavarivi voita.
	var h = main.hommat
	h.active = true
	h.tasks = ["nurmi"]
	h.done = []
	var rikos_voittaa := false
	for r in main.rikos:
		if r.hello("santtu") != "":
			rikos_voittaa = true
	if rikos_voittaa:
		print("LT rikoksen tervehdys voittaa testimaailmassa: K10 testataan Luottamus.hello:lla")
	var odotetut := {10.0: "epaluuloinen", 24.0: "epaluuloinen", 25.0: "lampeneva", 30.0: "lampeneva", 49.0: "lampeneva",
		50.0: "luottaa", 60.0: "luottaa"}
	var ryhmat_erilliset := true
	for a in Luottamus.HELLO:
		for b in Luottamus.HELLO:
			if a != b:
				for x in Luottamus.HELLO[a]:
					ryhmat_erilliset = ryhmat_erilliset and not x in Luottamus.HELLO[b]
	_ok(ryhmat_erilliset, "K10 riviryhmät eivät jaa rivejä")
	for v in odotetut:
		_t().aseta("luottamus", v)
		# Tuore tarinavihje voittaa tervehdyksen kerran (main.gd _talk_hello, quests.gd hint_for): kuullaan se ensin.
		main._story_hint("santtu", true)
		var sv: String = odotetut[v]
		var kaikki := true
		var esim := ""
		for i in 20:
			var hl: String = Luottamus.hello(v) if rikos_voittaa else main._talk_hello("santtu")
			kaikki = kaikki and hl in Luottamus.HELLO[sv]
			esim = hl
		var rv := _rivi(main.quests)
		var viimeinen: String = rv.split(" · ")[rv.split(" · ").size() - 1]
		var nro := false
		for c in viimeinen:
			nro = nro or c.is_valid_int()
		print("LT %.0f: %s | '%s' | '%s'" % [v, sv, viimeinen, esim])
		_ok(Luottamus.savy(v) == sv and kaikki and viimeinen == Luottamus.RIVI[sv] and not nro,
			"K10/K12 arvo %.0f: sävy %s, 20 tervehdystä ryhmästä, rivi '%s'" % [v, Luottamus.savy(v), viimeinen])
	# K13: rajan 50 ylitys kerran.
	_t().aseta("luottamus", 45.0)
	main._luottamus_muuta(8.0)
	var liput_ok: bool = _t().lippu("luottamus_50") and _t().lippu("luottamus_50_kertomatta")
	# K11: lavapäivä voittaa sävyrivin ja 50-repliikin (lippu jää odottamaan).
	h.done = ["nurmi"]
	var lava: String = main._talk_hello("santtu")
	_ok(rikos_voittaa or (lava == main.SANTTU_LAVA_HELLO and _t().lippu("luottamus_50_kertomatta")),
		"K11 lavapäivä: '%s', 50-lippu odottaa %s" % [lava.left(30), _t().lippu("luottamus_50_kertomatta")])
	h.done = []
	var e1: String = main._talk_hello("santtu")
	var e2: String = main._talk_hello("santtu")
	_t().aseta("luottamus", 55.0)
	main._luottamus_muuta(-15.0)
	main._luottamus_muuta(18.0)
	var uusi_lippu: bool = _t().lippu("luottamus_50_kertomatta")
	_ok(liput_ok and (rikos_voittaa or (e1 == Luottamus.LINE_50 and e2 != Luottamus.LINE_50)) and not uusi_lippu,
		"K13 raja 50: liput %s, eka '%s', toka '%s', toinen ylitys (55->40->58) uusi lippu %s" % [liput_ok, e1.left(25), e2.left(25), uusi_lippu])
	# K14: tallennuksen kierros.
	_t().aseta("luottamus", 63.0)
	_t().aseta_lippu("luottamus_50_kertomatta")
	main._save_game()
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	var q1 := Quests.new()
	q1.load_from(cfg)
	_ok(q1.tarina.arvo("luottamus") == 63.0 and q1.tarina.liput == _t().liput,
		"K14 kierros: luottamus %.1f, liput %s" % [q1.tarina.arvo("luottamus"), q1.tarina.liput.keys()])
	# K14b (V-258): tallennus jatkuu aina (myös Kajaanissa tallennettu): ei alkutekstiä eikä päivän hommien nollausta.
	_ok(cfg.get_value("mokki", "jatka_mokilta", false) == true,
		"K14b jatka_mokilta tallennettu (mökillä %s, tila %s)" % [main._at_mokki(), main.state])
	# K15: vanha tallennus ilman osiota.
	cfg.erase_section("tarina_tila")
	var q2 := Quests.new()
	q2.load_from(cfg)
	_ok(q2.tarina.arvo("luottamus") == 0.0 and _rivi(q2).ends_with("Santtu: epäluuloinen"), "K15 vanha tallennus: luottamus %.0f" % q2.tarina.arvo("luottamus"))
	# K5 viimeisenä: häätö kahdesti (toinen ei tee mitään, hommat.stop()).
	_t().aseta("luottamus", 50.0)
	h.done = []
	main._hommat_evict()
	var ha1 := _arvo() - 50.0
	main._hommat_evict()
	var ha2 := _arvo() - 50.0 - ha1
	_ok(ha1 == -8.0 and ha2 == 0.0, "K5 häätö %+.0f, toinen %+.0f" % [ha1, ha2])
	print("LT valmis, vikoja %d" % vikoja)
	if vikoja == 0:
		print("LT OK kaikki tarkistukset")
