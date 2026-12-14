extends Node
## Näytös III luku 7 Kajaani (#170, docs/tarinarunko.md). Ajo: aja.sh scene tarina_kajaani
## Luvun runko ja tiet yhdessä: luku näkyy vasta Helenan soiton jälkeen (näytös 3), koju- ja kuriirivaihe vasta
## vinkistä, luku on tehty toimeentulolla (tehtaan vuoro, oma pöytä torilla tai pomon keikat) ja asunnolla (Helenan
## vuokrailmoitus, Valjuksen ilmoitustaulu tai pomon kämppä), tehtaan palkkaus ilman vuoroa ei riitä. Edistymisrivit
## tulevat osilta (quest_progress), osat ja puhujat ovat paikallaan, kuumuuden yleinen tapahtuma ja tallennus.
## Rivit TKA, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TKA OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _f() -> Array:
	return main.tilat.firsts


func _uusi() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []


func _ch() -> Dictionary:
	for ch in Quests.CHAPTERS:
		if ch.id == "luku_kajaani":
			return ch
	return {}


func _build() -> Dictionary:
	return main.quests.build(_f(), main.quest_flag, [], main.quest_progress, main.day)


func _luku() -> Dictionary:
	for c in _build().chapters:
		if String(c.title).begins_with("7. Kajaani"):
			return c
	return {}


func _rivit() -> String:
	var c := _luku()
	return " | ".join((c.get("rows", []) as Array).map(func(r): return ("[x] " if r[1] else "[ ] ") + String(r[0]).left(60)))


func _rivit_koko() -> String:
	return " | ".join((_luku().get("rows", []) as Array).map(func(r): return String(r[0])))


func _liput(l: Array) -> void:
	for n in ["tehdas_palkattu", "tehdas_vuoro", "koju_paikka", "kuriiri_kamppa", "helena_ilmoitus", "kajaani_ilmoitus"]:
		_t().aseta_lippu(n, n in l)


func _tehty() -> bool:
	return main.quests.luku_tehty(_ch(), _f(), main.quest_flag)


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var q0 = main.quests
	var f0: Array = main.tilat.firsts.duplicate()
	_rakenne()
	_nakyvyys()
	_ehdot()
	_edistyminen()
	_osat()
	_kuumuus()
	_tallennus()
	main.quests = q0
	main.tilat.firsts = f0
	print("TKA valmis, vikoja %d" % vikoja)


## Luvun paikka ja pakolliset vaiheet.
func _rakenne() -> void:
	var ids: Array = Quests.CHAPTERS.map(func(c: Dictionary) -> String: return c.id)
	var i := ids.find("luku_kajaani")
	_ok(i > 0 and ids[i - 1] == "luku_kamppa", "luku 7 heti luvun 6 jälkeen (%s)" % [ids.slice(maxi(i - 1, 0), i + 1)])
	var ch := _ch()
	_ok(int(ch.get("naytos", 0)) == 3 and String(ch.get("title", "")) == "7. Kajaani", "näytös 3, otsikko '%s'" % ch.get("title", ""))
	var pakolliset: Array = (ch.steps as Array).filter(func(st: Dictionary) -> bool: return not st.get("optional", false)).map(
		func(st: Dictionary) -> String: return st.id)
	_ok(pakolliset == ["k7_toimeentulo", "k7_asunto"], "pakolliset vaiheet %s" % [pakolliset])


## Näkyvyys: näytös 2 ilman soittoa ei näytä lukua; soiton jälkeen näkyvät tehdas, Helena, toimeentulo ja asunto,
## koju ja kuriiri vasta vinkistä.
func _nakyvyys() -> void:
	_uusi()
	_t().aseta_lippu("mopo_avaimet")
	_t().nosta_naytos(2)
	_ok(_luku().is_empty(), "näytöksessä 2 luku 7 ei näy (%s)" % _rivit())
	_t().aseta_lippu("kajaani_auki")
	var r := _rivit()
	print("TKA luku 7 soiton jälkeen: %s" % r)
	_ok(_t().naytos == 3, "Helenan soitto nostaa näytökseen 3 (näytös %d)" % _t().naytos)
	_ok(not _luku().is_empty(), "luku 7 näkyy soiton jälkeen")
	for k in ["Paperitehdas", "Helena Kajaanissa", "Toimeentulo", "Asunto"]:
		_ok(r.contains(k), "vaihe näkyy heti: %s" % k)
	_ok(not r.contains("serkku") and not r.contains("Pomon keikat"), "koju ja kuriiri piilossa ennen vinkkiä")
	_t().aseta_lippu("serkku_vinkki")
	_ok(_rivit().contains("serkku"), "Kallen vinkki näyttää kojun")
	_t().aseta_lippu("kuriiri_kuultu")
	_ok(_rivit().contains("Pomon keikat"), "mopopoikien tarjous näyttää kuriirikeikat")
	_ok(not bool(_luku().get("done", true)), "luku ei ole tehty alussa")
	var rivi: String = _build().tarina_rivi
	_ok(rivi.contains("7. Kajaani"), "tarinarivi: %s" % rivi)


## Tehty: toimeentulo ja asunto, mikä tahansa yhdistelmä; palkkaus ilman vuoroa ei ole toimeentulo.
func _ehdot() -> void:
	var tapaukset := [
		[[], false, "ei mitään"],
		[["tehdas_vuoro"], false, "vain toimeentulo"],
		[["helena_ilmoitus"], false, "vain asunto"],
		[["tehdas_palkattu", "helena_ilmoitus"], false, "palkattu ilman vuoroa"],
		[["tehdas_palkattu", "tehdas_vuoro", "helena_ilmoitus"], true, "tehdas ja Helena"],
		[["koju_paikka", "kajaani_ilmoitus"], true, "koju ja Valjus"],
		[["kuriiri_kamppa"], true, "pomon kämppä yksin (toimeentulo ja asunto)"],
		[["koju_paikka", "helena_ilmoitus"], true, "koju ja Helena"],
	]
	for c in tapaukset:
		_liput(c[0])
		_ok(_tehty() == c[1], "luku tehty %s: %s (%s)" % [c[1], _tehty(), c[2]])
	_liput(["tehdas_palkattu", "tehdas_vuoro", "helena_ilmoitus"])
	var b := _build()
	var r := _rivit()
	print("TKA luku 7 tehty: %s" % r)
	_ok(bool(_luku().get("done", false)) and r.contains("[x] Toimeentulo") and r.contains("[x] Asunto"), "päiväkirjassa tehty")
	# Luvun 7 jälkeen tarina jatkuu luvulla 8 Muutto (rikos/muutto_kajaani.gd): ei "jatkuu myöhemmin".
	var l8: Array = b.chapters.filter(func(c: Dictionary) -> bool: return String(c.title).begins_with("8."))
	_ok(not bool(b.get("more", true)) and l8.size() == 1 and not bool(l8[0].done),
		"luku 7 tehty: seuraavana luku 8 kesken (more %s, luku 8 %s)" % [b.get("more"), l8.map(func(c: Dictionary) -> String: return c.title)])
	_liput([])


## Edistymisrivit tulevat osilta: ei tyhjiä sulkeita päiväkirjassa.
func _edistyminen() -> void:
	for k in ["tehdas_suositukset", "koju_paivat", "kuriiri", "helena_illat"]:
		var p: String = main.quest_progress(k)
		_ok(p != "", "edistyminen %s: '%s'" % [k, p])
	var koko := _rivit_koko()
	print("TKA edistyminen päiväkirjassa: %s" % koko)
	_ok(not koko.contains("()"), "ei tyhjiä sulkeita päiväkirjassa")


## Osat ja puhujat paikallaan.
func _osat() -> void:
	for n in ["paperitehdas", "koju", "kuriiri", "helena", "kuumuus"]:
		_ok(main.rikos_osa(n) != null, "osa %s ladattu" % n)
	for w in ["tero", "tyonjohtaja", "pomo", "lokeromies"]:
		_ok(main.TALKERS.has(w), "puhuja %s" % w)
	var omistaja := {}
	for r in main.rikos:
		for w in r.talkers:
			omistaja[w] = omistaja.get(w, []) + [r.get_script().resource_path.get_file()]
	var tuplat := []
	for w in omistaja:
		if (omistaja[w] as Array).size() > 1:
			tuplat.append("%s %s" % [w, omistaja[w]])
	_ok(tuplat.is_empty(), "jokaisella puhujalla yksi osa %s" % [tuplat])


## Kuumuuden yleinen tapahtuma: nousu ja lasku, nousu estää hiljaisen päivän laskun.
func _kuumuus() -> void:
	var k0: float = float(_t().arvo("kuumuus"))
	main._rikos_event("kuumuus", {"d": 6.0})
	var k1: float = float(_t().arvo("kuumuus"))
	main._rikos_event("kuumuus", {"d": -5.0})
	var k2: float = float(_t().arvo("kuumuus"))
	var ku = main.rikos_osa("kuumuus")
	_ok(is_equal_approx(k1 - k0, 6.0) and is_equal_approx(k2 - k1, -5.0) and ku.kuuma_day == main.day,
		"kuumuus +6 ja -5 (%.0f -> %.0f -> %.0f), päivä muistiin" % [k0, k1, k2])


## Luvun liput säilyvät tallennuksessa.
func _tallennus() -> void:
	_liput(["koju_paikka", "kajaani_ilmoitus"])
	var cfg := ConfigFile.new()
	main.quests.save_to(cfg)
	_uusi()
	main.quests.load_from(cfg)
	_build()  # vanha tallennus: näytös johdetaan sync:ssä
	_ok(_t().naytos == 3 and _tehty(), "tallennus: näytös %d, luku tehty %s" % [_t().naytos, _tehty()])
