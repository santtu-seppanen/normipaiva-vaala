extends Node
## Näytös II luku 4 Vaala (#169, docs/tarinarunko.md). Ajo: aja.sh scene tarina_vaala
## Näytöksessä 1 luku ei näy eikä työkkärin virkailija anna Kajaanin korttia. Avaimilla näytös 2: luvun vaiheet näkyvät
## päiväkirjassa Siitarin jälkeen (sitten järjestys vapaa), työkkärin ensimmäinen jonotus antaa kortin (lippu
## tyokkari_kortti, kerran), elokuvapäivien esitys antaa uuden pelin idean (lippu uusi_peli) ja luku on tehty
## pakollisilla ensikerroilla ilman elokuvapäiviä.
## Rivit TV, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")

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
	for k in ["Työkkärin jonoon", "Aseman laiturilla", "Talbot", "turnajaiset", "elokuvapäivät"]:
		_ok(_rivit().contains(k), "vaihe näkyy heti: %s" % k)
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
	# Pakolliset ensikerrat: luku tehty (elokuvapäivät on valinnainen).
	_t().aseta_lippu("uusi_peli", false)
	for n in ["lava", "mopokisa_voitto", "helena_tavattu", "talbot_maalattu"]:
		_first(n)
	_ok(not bool(_luku().get("done", true)), "luku kesken ilman turnajaisia")
	_first("turnajaiset")
	print("TV luku 4 lopussa: %s" % _rivit())
	_ok(bool(_luku().get("done", false)), "luku tehty pakollisilla vaiheilla (elokuvapäivät valinnainen)")
	print("TV valmis, vikoja %d" % vikoja)
