extends Node
## Näytös II luku 4 Vaala (#169, docs/tarinarunko.md). Ajo: aja.sh scene tarina_vaala
## Näytöksessä 1 luku ei näy eikä työkkärin virkailija anna Kajaanin korttia. Avaimilla näytös 2: luvun vaiheet näkyvät
## päiväkirjassa Siitarin jälkeen kahdessa osassa (ensin lava, työkkäri ja asema, sitten kiihdytys, Talbot ja turnajaiset,
## joista riittää kaksi), työkkärin ensimmäinen jonotus antaa kortin (lippu tyokkari_kortti, kerran), elokuvapäivien
## esitys antaa uuden pelin idean (lippu uusi_peli) ja luku on tehty ilman elokuvapäiviä.
## Rivit TV, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")

const OSA2 := ["Talbot", "turnajaiset", "elokuvapäivät"]

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TV OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _f() -> Array:
	return main.tilat.firsts


func _first(n: String) -> void:
	if not n in main.tilat.firsts:
		main.tilat.firsts.append(n)


func _luku() -> Dictionary:
	var d: Dictionary = main.quests.build(_f(), main.quest_flag, [], func(_k: String) -> String: return "", main.day)
	for c in d.chapters:
		if String(c.title).begins_with("4. Vaala"):
			return c
	return {}


## Pääpolun avoimet vaiheet.
func _avoimet() -> Array:
	return main.quests.open_steps(_f(), main.quest_flag).map(func(a: Array) -> String: return a[1].id)


func _rivit() -> String:
	var c := _luku()
	return " | ".join((c.get("rows", []) as Array).map(func(r): return ("[x] " if r[1] else "[ ] ") + String(r[0]).left(40)))


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	# Uusi peli: tuore tarina ilman ensikertoja (kuten tarina_paapeli).
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	_ok(_t().naytos == 1, "uusi peli näytöksessä 1 (näytös %d)" % _t().naytos)
	# Näytös 1: työkkäri ei anna korttia.
	main._tyokkari_day = -1
	main._tyokkari_jonota()
	_ok(not _t().lippu("tyokkari_kortti"), "näytöksessä 1 ei korttia")
	print("TV luku 4 näytöksessä 1: %s" % _rivit())
	_ok(not _rivit().contains("Työkkärin"), "näytöksessä 1 luvun vaiheet eivät näy")
	# Avaimet: näytös 2.
	_t().aseta_lippu("mopo_avaimet")
	_t().nosta_naytos(2)
	print("TV luku 4 ennen Siitaria: %s" % _rivit())
	_ok(not _rivit().contains("Työkkärin"), "muut vaiheet näkyvät vasta Siitarin jälkeen")
	_first("siitari")
	print("TV luku 4: %s" % _rivit())
	for k in ["Työkkärin jonoon", "Aseman laiturilla"]:
		_ok(_rivit().contains(k), "osan 1 vaihe näkyy heti: %s" % k)
	for k in OSA2:
		_ok(not _rivit().contains(k), "osan 2 vaihe ei vielä näy: %s" % k)
	_ok(_avoimet() == ["lava", "v_tyokkari", "v_helena"], "osa 1 auki: %s" % [_avoimet()])
	_ok(_luku().get("huomio", "") == "Ensin pitää saada kylä tutuksi.", "osan 1 huomio: '%s'" % _luku().get("huomio", ""))
	_ok(main.quests.hint_for("nuoret", _f(), main.quest_flag) == "", "mopopojat eivät vielä vihjaa kiihdytyksestä")
	# Etuajassa tehty osan 2 vaihe näkyy ja lasketaan, mutta ei avaa osaa.
	_first("turnajaiset")
	_ok(_rivit().contains("[x] Pappa-Tunturi") and _avoimet() == ["lava", "v_tyokkari", "v_helena"], "etuajassa tehdyt turnajaiset: %s" % _rivit())
	_ok(not bool(_luku().get("done", true)), "luku ei ole tehty alussa")
	# Työkkäri: kortti ensimmäisellä kerralla, sitten tavalliset vastaukset.
	main._tyokkari_day = -1
	main._tyokkari_jonota()
	_ok(_t().lippu("tyokkari_kortti"), "työkkäri antoi kortin (lippu tyokkari_kortti)")
	_ok(main.quest_flag.call("tyokkari_kortti"), "quest_flag näkee kortin")
	_ok(_rivit().contains("[x] Työkkärin"), "työkkärin vaihe tehty päiväkirjassa")
	# Elokuvapäivät: esitys loppuun katsottuna antaa uuden pelin idean.
	main._start_vvaala()
	await get_tree().process_frame
	var g: Node = main._vvaala_peli
	_ok(g != null and g.has_signal("finished"), "elokuvapäivien esitys käynnistyi")
	if g != null:
		g.queue_free()
		main._on_vvaala_finished({"quit": false, "osuus": 0.8, "kohtaukset": {}})  # esitys loppuun, säestys osui
	_ok(_t().lippu("uusi_peli"), "elokuvapäivät: lippu uusi_peli")
	_ok(_rivit().contains("[x] Valentin"), "elokuvapäivien vaihe tehty")
	# Osa 1 tehty: osa 2 aukeaa (elokuvapäivät on valinnainen).
	_t().aseta_lippu("uusi_peli", false)
	main.tilat.firsts.erase("turnajaiset")
	for n in ["lava", "helena_tavattu"]:
		_ok(_avoimet().size() <= 3 and not "v_talbot" in _avoimet(), "osa 2 kiinni: %s" % [_avoimet()])
		_first(n)
	_ok(_avoimet() == ["kiihdytys", "v_talbot", "v_turnajaiset", "v_elokuva"], "osa 2 auki: %s" % [_avoimet()])
	print("TV osa 2: %s" % _rivit())
	for k in OSA2:
		_ok(_rivit().contains(k), "osan 2 vaihe näkyy: %s" % k)
	_ok(String(_luku().get("huomio", "")).ends_with("kaksi riittää (0 / 2)."), "osan 2 huomio: '%s'" % _luku().get("huomio", ""))
	_ok(main.quests.seuraava_vinkki(_f(), main.quest_flag, [], 10.0 * 60.0).ends_with("Kiihdytyksestä, Talbotista ja turnajaisista riittää kaksi."),
		"vinkki: '%s'" % main.quests.seuraava_vinkki(_f(), main.quest_flag, [], 10.0 * 60.0))
	_ok(main.quests.hint_for("nuoret", _f(), main.quest_flag) != "", "mopopojat vihjaavat kiihdytyksestä")
	# Mitkä tahansa kaksi kolmesta riittää, yksi ei.
	var osa2 := ["mopokisa_voitto", "talbot_maalattu", "turnajaiset"]
	for ilman: String in osa2:
		var kaksi: Array = osa2.filter(func(x: String) -> bool: return x != ilman)
		_first(kaksi[0])
		_ok(not bool(_luku().get("done", true)) and String(_luku().huomio).ends_with("(1 / 2)."), "vain %s: luku kesken, '%s'" % [kaksi[0], _luku().huomio])
		_first(kaksi[1])
		_ok(bool(_luku().get("done", false)) and _luku().huomio == "", "ilman %s: luku tehty" % ilman)
		_ok(_avoimet() == ["h_laituri"], "ilman %s: seuraavaksi Helena %s" % [ilman, _avoimet()])
		for n in kaksi:
			main.tilat.firsts.erase(n)
	for n in osa2:
		_first(n)
	_ok(bool(_luku().get("done", false)), "kaikki kolme: luku tehty")
	# Vanha tallennus kesken luvun: Talbot on jo kuultu (ennen jakoa kaikki näkyivät kerralla) ja kiihdytys voitettu, lava ei.
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	_t().nosta_naytos(2)
	main.tilat.firsts = ["siitari", "helena_tavattu", "mopokisa_voitto"]
	main.quests.heard.merge({"siitari": true, "lava": true, "kiihdytys": true, "v_talbot": true})
	print("TV vanha tallennus: %s" % _rivit())
	_ok(_rivit().contains("[ ] Amisten Talbot") and _rivit().contains("[x] Voita"), "vanhassa tallennuksessa kuultu vaihe ei katoa")
	_ok(_avoimet() == ["lava", "v_tyokkari"], "vanha tallennus: ensin osa 1 loppuun %s" % [_avoimet()])
	print("TV valmis, vikoja %d" % vikoja)
