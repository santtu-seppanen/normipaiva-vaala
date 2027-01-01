extends Node
## Näytös II luku 5 Helena (#169, docs/tarinarunko.md, rikos/helena.gd). Ajo: aja.sh scene tarina_helena
## Tarkistaa: luku 5 näkyy luvun 4 jälkeen, saunan jälkeen lippu helena_laituri ja mittari +15, Helena ei enää asemalla
## vaan Siitarissa illalla (hahmo tuolilla, puhepiste ja vihje), Siitarin keskustelun valinnat, duetto (Helena lavalla,
## tulos mittariin kerran), huumemyynnin varoitus (−20, Helena sanoo sen) ja lähtö toisesta, kirje velattomana kahden
## viikon jälkeen, lupaus vaiheiden 1–4 ja mittarin 60 jälkeen (luku tehty, Helena pois Siitarista) ja tallennus.
## Kuvat _siitari (Helena pöydässä), _lahella, _duetto (lavalla). Rivit TH, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TH OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _first(n: String) -> void:
	if not n in main.tilat.firsts:
		main.tilat.firsts.append(n)


func _luku(nimi: String) -> Dictionary:
	var d: Dictionary = main.quests.build(main.tilat.firsts, main.quest_flag, [], func(_k: String) -> String: return "", main.day)
	for c in d.chapters:
		if String(c.title).begins_with(nimi):
			return c
	return {}


func _rivit() -> String:
	var c := _luku("5. Helena")
	return " | ".join((c.get("rows", []) as Array).map(func(r): return ("[x] " if r[1] else "[ ] ") + String(r[0]).left(36)))


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_tarina_helena_" + suffix + ".png")
	return "user://tarina_helena_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String, eye: Vector3, at: Vector3) -> void:
	var si = main.siitari_int
	var tc := Camera3D.new()
	si.add_child(tc)
	tc.position = eye
	tc.look_at(si.to_global(at), Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(4)
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _snap_mopo(suffix: String) -> void:
	var mp: Node3D = main.mopo_trip.mopo
	var tc := Camera3D.new()
	mp.add_child(tc)
	tc.position = Vector3(2.4, 1.5, 1.6)
	tc.look_at(mp.to_global(Vector3(0, 0.9, 0.2)), Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(4)
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _to_siitari() -> void:
	main._start_mopo()
	await _frames(10)
	var mp: CharacterBody3D = main.mopo_trip.mopo
	mp.position = main.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await get_tree().physics_frame
	main.mopo_trip.stop()
	main._on_mopo_arrived()
	await _frames(20)


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	_t().aseta_lippu("mopo_avaimet")
	_t().nosta_naytos(2)
	for n in ["siitari", "lava", "mopokisa_voitto", "helena_tavattu", "talbot_maalattu", "turnajaiset"]:
		_first(n)
	_t().aseta_lippu("tyokkari_kortti")
	_ok(bool(_luku("4. Vaala").get("done", false)), "luku 4 tehty")
	print("TH luku 5 alussa: %s" % _rivit())
	_ok(_rivit().contains("[ ] Helena asemalaiturilla"), "luku 5 näkyy, laituri tekemättä")
	var h = main.rikos_osa("helena")
	h.saunat = 0
	h.varoitukset = 0
	h.lahtenyt = false
	h.varoitus_kertomatta = false
	h.huume_day = -100
	# Vaihe 1: sauna.
	main.clock_min = 20.0 * 60.0
	_ok(h.paikalla(), "ennen saunaa Helena asemalla")
	h.sauna_ohi()
	_ok(_t().lippu("helena_laituri") and is_equal_approx(_t().arvo("helena"), 15.0), "sauna: laituri ja mittari %.0f" % _t().arvo("helena"))
	_ok(_rivit().contains("[x] Helena asemalaiturilla"), "laituri tehty päiväkirjassa")
	_ok(not h.siitarissa(), "saunapäivänä Helena ei Siitarissa")
	main.day += 1
	main.clock_min = 19.0 * 60.0
	_ok(not h.paikalla(), "saunan jälkeen ei enää asemalla")
	_ok(h.siitarissa(), "seuraavana iltana Siitarissa")
	main.clock_min = 12.0 * 60.0
	_ok(not h.siitarissa(), "päivällä ei Siitarissa")
	main.clock_min = 19.0 * 60.0
	# Siitari: hahmo, piste ja vihje.
	await _to_siitari()
	var si = main.siitari_int
	_ok(main.state == "in_siitari", "Siitarissa (%s)" % main.state)
	await _frames(6)
	_ok(si.helena != null and si.helena.visible and si.spots.has("helena"), "Helena tuolilla ja puhepiste")
	await _snap("siitari", Vector3(2.6, 2.2, 3.2), Vector3(0.6, 0.7, 0.2))
	await _snap("lahella", Vector3(1.6, 1.3, 1.9), Vector3(0.6, 0.85, 0.5))
	si.walker.position = si.spots.helena[0]
	await _frames(8)
	print("TH vihje '%s'" % si.hint)
	_ok(si.hint.contains("Helena"), "Helenan vihje")
	main._on_siitari_acted("helena")
	await _frames(4)
	var ids: Array = main._talk_options().map(func(o: Dictionary) -> String: return o.id)
	print("TH valinnat %s, tervehdys '%s'" % [ids, main._talk_box.get("_text") if main._talk_box.get("_text") != null else ""])
	_ok("helena_duetto" in ids and "helena_sjuttu" in ids and not "helena_lupaa" in ids, "Siitarin valinnat")
	# Duetto.
	main.money = maxf(main.money, 50.0)
	h.choose("helena_duetto")
	await _frames(20)
	var kg: Node = null
	for c in main.get_children():
		if c.has_signal("finished") and c.get_script() != null and c.get_script().resource_path.ends_with("karaoke_game.gd"):
			kg = c
	_ok(kg != null and si._helena_lavalla, "duetto alkoi, Helena lavalla")
	if kg != null:
		kg._choose(0)  # kappale valittu: laulu alkaa
	await _frames(90)
	if kg != null and kg.laulu != null:
		var hs: Node = si.helena.get("ilmeet")
		if hs != null:
			hs.puhe_t = 0.0
		kg.laulu._laulaa = true
		kg.laulu._nayta(0.0)
		_ok(hs != null and hs.puhe_t > 0.0, "Helenan suu liikkuu duetossa (#384)")
	var uis: Array = []
	if kg != null:
		uis = kg.find_children("*", "CanvasLayer", true, false)
		if kg is CanvasLayer:
			uis.append(kg)
		for u: CanvasLayer in uis:
			u.visible = false  # kuvassa lavan asettelu, ei karaoken käyttöliittymää
	await _snap("duetto", Vector3(-3.9, 1.65, 4.9), Vector3(-6.0, 1.1, 3.45))
	for u: CanvasLayer in uis:
		u.visible = true
	if kg != null:
		kg.finished.emit(0.7)
	await _frames(6)
	_ok(_t().lippu("helena_duetto") and is_equal_approx(_t().arvo("helena"), 25.0) and not si._helena_lavalla,
		"duetto: lippu ja mittari %.0f, Helena tuolille" % _t().arvo("helena"))
	h.duetto_ohi(0.9)
	_ok(is_equal_approx(_t().arvo("helena"), 25.0), "duetto antaa mittarin vain kerran")
	print("TH viesti '%s'" % main._msg.text)
	# Valssi: kyyti lavalle Siitarista.
	main._on_siitari_acted("helena")
	await _frames(4)
	var ids2: Array = main._talk_options("helena").map(func(o: Dictionary) -> String: return o.id)
	_ok("helena_lavalle" in ids2 and "helena_paapeliin" in ids2, "kyytivalinnat (%s)" % [ids2])
	h.choose("helena_lavalle")
	main._talk_box.close()
	await _frames(4)
	main._on_siitari("lahde")
	await _frames(30)
	print("TH lähtö: tila %s, kyydissä %s, kohde '%s', matkustaja %s" % [main.state, h.kyydissa, h.kyyti_kohde,
		main.mopo_trip.mopo._passenger_look == h.Cut.HELENA])
	_ok(h.kyydissa_kohde("lava") and main.mopo_trip.mopo._passenger_look == h.Cut.HELENA, "Helena mopon takana lavalle")
	await _frames(10)
	await _snap_mopo("kyyti")
	main._lava_pass = "lippu"
	main._lava_pass_day = main.day
	main._lava_start()
	await _frames(40)
	var lg = main._lava_game
	_ok(lg != null and lg.partner_look == h.Cut.HELENA, "lavalla Helena parina")
	if lg != null:
		var As = load("res://tools/testit/asento.gd")
		lg._start_dance("humppa")
		var nmax := 0
		for k in 6:
			await _frames(10)
			nmax = maxi(nmax, As.solids(lg._me, lg, 1.5) + As.solids(lg._partner, lg, 1.5))
		_ok(nmax == 0 and is_equal_approx(lg._me.position.distance_to(lg._partner.position), lg.pari_vali),
			"valssi: pari %.2f m päässä, läpimenoja %d (V-257)" % [lg._me.position.distance_to(lg._partner.position), nmax])
		await load("res://tools/testit/ruutu.gd").kuva(self, _path("valssi"))
		print("kuva valssi")
		lg.finished.emit(0.7)
	await _frames(10)
	_ok(_t().lippu("helena_valssi") and is_equal_approx(_t().arvo("helena"), 40.0) and not h.kyydissa,
		"valssi: lippu ja mittari %.0f" % _t().arvo("helena"))
	print("TH viesti '%s'" % main._msg.text)
	# Paapeli: vierailu (kyyti Neittävään ohitetaan: suoraan perille).
	h.kyydissa = true
	# Kunnan raja päästää Paapeliin kutsutun Helenan läpi, muilla kohteilla ei (pelitesti 24.12.2026: raja pysäytti luvun 5).
	for kohde: String in ["", "lava", "kamppa"]:
		h.kyyti_kohde = kohde
		_ok(main.mopo_trip.raja_kielto.call() != "", "raja: Helena kyydissä, kohde '%s' ei ylitä rajaa" % kohde)
	h.kyyti_kohde = "paapeli"
	_ok(main.mopo_trip.raja_kielto.call() == "", "raja: Paapeliin kutsuttu Helena pääsee yli")
	main._mopo_end()
	await _frames(20)
	_t().aseta_lippu("tynnyrisauna_tehty")
	main._helena_paapeli()
	# Aika sekunteina: nopealla koneella 6000 ruutua kului loppuun kesken kohtauksen.
	var odotus := 0
	var kulunut := 0.0
	var kuvattu := false
	var kuvattu2 := false
	while (main.state == "cutscene" or main.cutscene.busy) and kulunut < 150.0:
		await _frames(1)
		odotus += 1
		kulunut += get_process_delta_time()
		if not kuvattu and kulunut > 15.0:
			kuvattu = true
			await load("res://tools/testit/ruutu.gd").kuva(self, _path("paapeli"))
			print("kuva paapeli")
		if not kuvattu2 and kulunut > 40.0:
			kuvattu2 = true
			await load("res://tools/testit/ruutu.gd").kuva(self, _path("paapeli_sauna"))
			print("kuva paapeli_sauna")
	await _frames(10)
	_ok(_t().lippu("helena_paapeli") and is_equal_approx(_t().arvo("helena"), 50.0), "Paapeli: lippu ja mittari %.0f" % _t().arvo("helena"))
	print("TH viesti '%s', ruutuja %d" % [main._msg.text, odotus])
	main.day += 1
	main.clock_min = 19.0 * 60.0
	await _to_siitari()
	_ok(main.state == "in_siitari", "takaisin Siitarissa (%s)" % main.state)
	# Huumetie: varoitus, sitten lähtö.
	main._rikos_event("myynti", {"key": "testi", "paikka": "vaala"})
	_ok(h.varoitukset == 1 and is_equal_approx(_t().arvo("helena"), 30.0) and h.siitarissa(), "varoitus: mittari %.0f" % _t().arvo("helena"))
	_ok(h.hello("helena") == h.VAROITUS, "Helena sanoo varoituksen")
	main._rikos_event("myynti", {"key": "testi", "paikka": "vaala"})
	_ok(h.lahtenyt and not h.siitarissa(), "toisesta myynnistä Helena lähti")
	await _frames(4)
	_ok(not si.spots.has("helena"), "lähteneen Helenan puhepiste pois")
	main.day += 5
	_ok(h.aamu(false) == "" and h.lahtenyt, "ei kirjettä viidessä päivässä")
	main.day += 10
	var kirje: String = h.aamu(false) if _t().arvo("velka") <= 0.0 else ""
	print("TH velka %.0f, kirje '%s'" % [_t().arvo("velka"), kirje.left(50)])
	_ok(kirje == h.KIRJE and not h.lahtenyt and _t().lippu("helena_lupaus"), "kirje velattomana kahden viikon jälkeen")
	# Lupaus suoraan: vaiheet 1–4 ja mittari >= 60.
	_t().aseta_lippu("helena_lupaus", false)
	_t().aseta("helena", h.LUPAUS_RAJA - 1.0)
	_ok(not h.lupaus_valmis(), "lupaus ei alle rajan %.0f (%.0f)" % [h.LUPAUS_RAJA, _t().arvo("helena")])
	_t().aseta("helena", h.LUPAUS_RAJA)
	_ok(h.lupaus_valmis() and h.hello("helena") == h.LUPAUS_HELLO, "lupaus tarjolla")
	ids = main._talk_options("helena").map(func(o: Dictionary) -> String: return o.id)
	_ok("helena_lupaa" in ids, "lupausvalinta (%s, tila %s)" % [ids, main.state])
	# Lupaus keskustelussa: vastaus jää luettavaksi (pelitesti 24.12.2026: Helena piilotettiin heti ja puhe katkesi).
	main._talk_box.close()
	await _frames(4)
	main.clock_min = 19.0 * 60.0
	if main.state != "in_siitari":
		await _to_siitari()
	si.walker.position = si.spots.helena[0]
	await _frames(8)
	main._on_siitari_acted("helena")
	await _frames(4)
	main._talk_choose("helena_lupaa")
	await _frames(60)
	_ok(main._talk_box.is_open() and main._talk_box._text.text.contains("Asunto, työ") and si.helena.visible,
		"lupauksen vastaus jää näkyviin (auki %s, '%s')" % [main._talk_box.is_open(), main._talk_box._text.text])
	main._talk_box.close()
	await _frames(4)
	_ok(not si.helena.visible, "lupauksen jälkeen Helena lähti Siitarista")
	_ok(main.state == "cutscene", "lupauksen halaus alkaa (%s)" % main.state)
	var th := Time.get_ticks_msec()
	while main.state == "cutscene" and Time.get_ticks_msec() - th < 40000:
		await get_tree().process_frame
	_ok(main.state == "in_siitari" and not si.helena.visible, "halauksen jälkeen Siitarissa ilman Helenaa (%s)" % main.state)
	print("TH luku 5 lopussa: %s" % _rivit())
	_ok(bool(_luku("5. Helena").get("done", false)) and not h.siitarissa(), "luku 5 tehty, Helena Kajaanissa")
	# Tallennus.
	var cfg := ConfigFile.new()
	h.varoitukset = 1
	h.varoitus_kertomatta = true
	h.save_to(cfg)
	h.varoitukset = 0
	h.varoitus_kertomatta = false
	h.load_from(cfg)
	_ok(h.varoitukset == 1 and h.varoitus_kertomatta, "tallennus")
	main._talk_box.close()
	# V-621: mopo jäi alle, kun Helena oli kyydissä: aamulla kerrotaan hänestä kerran, ilman kyytiläistä ei mitään.
	h.kyydissa = true
	h.kolari()
	var kolari1: String = h.aamu(false)
	h.kolari()
	var kolari2: String = h.aamu(false)
	_ok(kolari1 == h.KOLARI and not h.kyydissa and kolari2 != h.KOLARI, "kolarin jälkeen aamulla viesti Helenasta ('%s' / '%s')" % [kolari1, kolari2])
	print("TH valmis, vikoja %d" % vikoja)
