extends Node
## Luku 3 Tynnyrisauna, ensilöylyt ja mopon avaimet (#166, main.gd _tynnyri_loylyt, _kalle_rosvo, _tynnyri_avaimet,
## _avain_varkaus; cutscene.gd tynnyri_saapuminen, mopon_avaimet). Ajo: aja.sh scene tynnyri_loylyt [--nopea].
## Tarkistaa: L1 Santun valinta korjauksen jälkeen ja luku 3 ei enää väliaikaisesti tehty; L2 ansaittu reitti: saapuminen
## (Santtu ja Korpi-Kalle), löylyt ja Santun suora puhe, lippu tynnyrisauna_tehty ja legendaarinen hetki, Kallen kysymys,
## kieltäytyminen -> avaimet pihalla, näytös 2 ja ilmoitus; L3 Rosvon pullo: luottamus -5, viskikätkö tyhjä, avaimet vasta
## seuraavana päivänä; L4 matala luottamus ei estä avaimia; L5 varastus: päivällä ei, yöllä naulasta, luottamus -20, kuumuus +10,
## avaimet pois naulasta, Santtu muistaa kolmena päivänä. Kuvat shot_dir-kansioon (tl_*).

const Quests := preload("res://scripts/quests.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")
const TynnyriSauna := preload("res://scripts/tynnyrisauna.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Asento := preload("res://tools/testit/asento.gd")

var main
var shot_dir := ""
var vikoja := 0

const ARKI_FIRSTS := ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt", "homma_x"]
const KAISUA_FIRSTS := ["maatila_kaisua_isanta", "maatila_kaisua_niitto", "maatila_kaisua_karhous", "maatila_kaisua_paalaus",
	"maatila_kaisua_latoon", "maatila_kaisua_puinti", "maatila_kaisua_kuivuri", "maatila_kaisua_kynto", "maatila_kaisua_kivet",
	"maatila_kaisua_aestys", "maatila_kaisua_kylvo", "maatila_kaisua_paalikauppa"]


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TL OK " + t)
	else:
		_vika(t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _t():
	return main.quests.tarina


func _shot(nimi: String) -> void:
	if shot_dir == "":
		return
	await _frames(4)
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


## Kuva erillisellä kameralla (from -> at), sitten entinen kamera takaisin.
func _shot_from(nimi: String, from: Vector3, at: Vector3, fov := 40.0) -> void:
	var prev := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = from
	cam.look_at(at, Vector3.UP)
	cam.fov = fov
	cam.current = true
	await _shot(nimi)
	cam.queue_free()
	if prev != null:
		prev.current = true


## Kuvan tarkistus tiedostosta: luminanssin hajonta (tasainen harmaa ruutu = väärä kamera, V-242) ja tummien pikselien
## osuus yläneljänneksessä (musta glow-läikkä saunan katossa, V-242).
func _kuva_luvut(nimi: String) -> Dictionary:
	var im := Image.load_from_file(shot_dir.path_join(nimi + ".png"))
	if im == null:
		return {}
	var n := 0
	var s := 0.0
	var s2 := 0.0
	var tumma := 0
	var yla := 0
	# Välianimaation mustat palkit (0,11 korkeudesta, cutscene.gd _layout_bars) eivät kuulu mittaukseen.
	var palkki := ceili(im.get_height() * 0.115)
	for y in range(palkki, im.get_height() - palkki, 4):
		for x in range(0, im.get_width(), 4):
			var l := im.get_pixel(x, y).get_luminance()
			n += 1
			s += l
			s2 += l * l
			if y < palkki + im.get_height() / 4:
				yla += 1
				if l < 0.05:
					tumma += 1
	var ka := s / n
	return {"hajonta": sqrt(maxf(s2 / n - ka * ka, 0.0)), "tumma_yla": float(tumma) / maxi(yla, 1)}


func _ei_tasainen(nimi: String) -> void:
	if shot_dir == "":
		return
	var k := _kuva_luvut(nimi)
	var cam := get_viewport().get_camera_3d()
	print("TL kamera %s: %s %s, pelaaja %s, hajonta %.3f" % [nimi, cam.get_path() if cam != null else "-",
		cam.global_position if cam != null else Vector3.ZERO, main.walker_out.global_position, k.get("hajonta", -1.0)])
	_ok(k.get("hajonta", 0.0) > 0.04, "kuva %s ei tasainen (hajonta %.3f)" % [nimi, k.get("hajonta", 0.0)])


## V-242 musta läikkä: läpinäkyvät (hiukkaset, Label3D, Sprite3D) kameran lähellä ja syvyystestittömät kaikkialta.
func _lapinakyvat(cam: Camera3D) -> void:
	var out: Array = []
	_keraa(get_tree().root, cam, out)
	for l in out:
		print("TL läpinäkyvä ", l)


func _keraa(n: Node, cam: Camera3D, out: Array) -> void:
	if n is GeometryInstance3D and (n as Node3D).is_visible_in_tree():
		var g := n as GeometryInstance3D
		var d := g.global_position.distance_to(cam.global_position)
		var mats: Array = [g.material_override]
		var mesh: Mesh = null
		if g is MeshInstance3D:
			mesh = (g as MeshInstance3D).mesh
		elif g is CPUParticles3D:
			mesh = (g as CPUParticles3D).mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				mats.append(mesh.surface_get_material(i))
		var syvyydeton := false
		for m in mats:
			if m is BaseMaterial3D and (m as BaseMaterial3D).no_depth_test:
				syvyydeton = true
		var lapi := g is CPUParticles3D or g is GPUParticles3D or g is Label3D or g is Sprite3D
		if syvyydeton or (lapi and d < 10.0):
			out.append("%s %s d %.1f paikka %s%s" % [g.get_class(), g.get_path(), d, g.global_position.round(),
				" ei syvyystestiä" if syvyydeton else ""])
	for c in n.get_children():
		_keraa(c, cam, out)


## Istujat lauteella (V-242/käyttäjä: jalat lauteiden läpi): lantion rako, jalat lattialla, läpimenot.
func _istujat(cs) -> void:
	var cast: Dictionary = cs.sauna_cast
	var st: Dictionary = cast.get("st", {})
	var lay: Dictionary = cs.SAUNA_TYNNYRI
	var frame: Transform3D = main.mopo_trip.neittava.barrel_frame()
	var seat_y: float = (frame * Vector3(0, lay.bench_y, 0)).y
	var floor_y: float = (frame * Vector3(0, lay.floor_y, 0)).y
	var front: Vector3 = frame.basis * (lay.face as Vector3)
	var vika := 0
	var lapi := 0
	for who in ["hero", "santtu"]:
		var ch: Node3D = cast.get("hero") if who == "hero" else st.get("santtu")
		if ch == null:
			_vika("istuja %s puuttuu" % who)
			continue
		print("ISTUMA tynnyri %s:" % who)
		vika += Asento.seat_report(ch, cs._props, seat_y + 0.013, floor_y, front)
		lapi += Asento.solids(ch, cs._props)
		var su: float = Asento.sukuelimet(ch, cs._props)
		_ok(su <= 0.005, "L2 %s: sukuelimet lauteen päällä, eivät sen läpi (%.3f m)" % [who, su])
	_ok(vika == 0, "L2 istuma-asennot lauteella (%d virhettä, ASENTO-rivit)" % vika)
	_ok(lapi == 0, "L2 ei läpimenoja lauteisiin tai seiniin (%d)" % lapi)
	# Kuvat edestä, päädyistä ja ylhäältä ilman kuorta (seinät ja ulkokuori piiloon hetkeksi).
	var piiloon: Array = [cs._props.get_node_or_null("Tynnyrihuone/Kuori")]
	var vl = main.mopo_trip.neittava
	if vl.has_method("barrel_body") and vl.barrel_body() != null:
		piiloon.append(vl.barrel_body().get_node_or_null("TynnyriEhja"))
	# Peli palauttaa ulkokuoren näkyviin (set_barrel_state), joten piilotus joka ruudulla juuri ennen piirtoa
	# (frame_pre_draw tulee kaikkien _process-kutsujen jälkeen; process_frame tuli ennen niitä ja kuori jäi kahteen kuvaan).
	var piilota := func() -> void:
		for n in piiloon:
			if n != null:
				n.visible = false
	piilota.call()
	RenderingServer.frame_pre_draw.connect(piilota)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var c: Vector3 = frame * (lay.views as Vector3)
	await Asento.views(cam, shot_dir, "tl_lauteet", c, 1.4, front, false)
	cam.queue_free()
	RenderingServer.frame_pre_draw.disconnect(piilota)
	for n in piiloon:
		if n != null:
			n.visible = true
	cs._cam.current = true


func _kunnes(f: Callable, max_frames: int, mita: String) -> bool:
	var n := 0
	while not f.call() and n < max_frames:
		await get_tree().process_frame
		n += 1
	if not f.call():
		_vika("aikaraja: " + mita)
		return false
	return true


func _active() -> String:
	var a: Array = main.quests.active_step(main.tilat.firsts, main.quest_flag)
	return a[1].id if not a.is_empty() else "-"


func _viestit() -> String:
	var all: String = main._msg.text
	for m in main._msg_queue:
		all += " | " + str(m[0])
	return all


## Pelin tila luvun 3 korjauksen jälkeen: luvut 1 ja 2 tehty, tarvikkeet laavulla ja sauna korjattu.
func _tila(luottamus: float) -> void:
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	main.tynnyri = TynnyriSauna.new()
	for f in ARKI_FIRSTS + KAISUA_FIRSTS:
		if not main.tilat.firsts.has(f):
			main.tilat.firsts.append(f)
	for l in ["ilta_esitelty", "hommat_ok", "kaisua_vanteet", "tynnyrisauna_korjattu"]:
		_t().aseta_lippu(l)
	_t().aseta("luottamus", luottamus)
	main.quests.heard["t_alku"] = true
	main.tynnyri.terva = TynnyriSauna.TERVA_L
	main.tynnyri.laudat = TynnyriSauna.LAUDAT
	main.tynnyri.kuljetettu = true
	main.tynnyri.tahdet = 2
	main._today.clear()
	main._rosvo_day = -1
	main._tynnyri_nakyma()


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	tw = 0
	while not m.kaisua.built and tw < 3000:
		await get_tree().process_frame
		tw += 1
	main._ensure_mopo_trip()
	main.clock_min = 17.0 * 60.0
	var q0 = main.quests
	var tyn0 = main.tynnyri
	var firsts0: Array = main.tilat.firsts.duplicate()
	var fixed0: bool = m.sauna_fixed
	var viina0: Array = main.viina_found.duplicate()
	m.sauna_fixed = true
	# Pelaaja mökin pihaan Santun viereen, kuten pelissä valinnan hetkellä (muuten kamera jää alkupaikkaan).
	if m.santtu != null:
		main.walker_out.global_position = m.santtu.global_position + m.global_transform.basis * Vector3(0, 0.4, 2.0)
		main.walker_out.velocity = Vector3.ZERO
		await _frames(10)

	_tila(60.0)
	_l1()
	await _l2()
	_tila(60.0)
	await _l3()
	_tila(40.0)
	await _l4()
	_tila(30.0)
	await _l5()

	main.quests = q0
	main.tynnyri = tyn0
	main.tilat.firsts = firsts0
	main.viina_found = viina0
	m.sauna_fixed = fixed0
	main._tynnyri_nakyma()
	print("TL tulos: %s" % ("kaikki kunnossa" if vikoja == 0 else "%d vikaa" % vikoja))


## L1: valinta Santulla korjauksen jälkeen; luku 3 ei ole enää väliaikaisesti tehty.
func _l1() -> void:
	_ok(not Quests.TYNNYRI_VALIAIKAINEN, "L1 TYNNYRI_VALIAIKAINEN = false")
	_ok(_active() == "t_loylyt", "L1 aktiivinen vaihe %s" % _active())
	var ids: Array = main._talk_options("santtu").map(func(x: Dictionary) -> String: return x.id)
	_ok("tynnyri_loylyt" in ids and not "tynnyri_korjaa" in ids, "L1 Santun valinta: %s" % [ids])
	_ok(main.quests.mopo_avaimet_ehto(main.tilat.firsts, main.quest_flag) == "luvut", "L1 avainehto ennen löylyjä: luvut")


## L2: ansaittu reitti, saapuminen, löylyt, Kallen kysymys, kieltäytyminen ja avaimet pihalla.
func _l2() -> void:
	var cs = main.cutscene
	var e0: int = main.endings.counts.get("tynnyrisauna", 0)
	cs.test_pysayta = {"saapuu": true, "puhe": true}
	main._tynnyri_loylyt()
	for kohta in ["saapuu", "puhe"]:
		if not await _kunnes(func() -> bool: return cs.test_odottaa == kohta, 3000, "saapuminen %s" % kohta):
			cs.test_pysayta.clear()
			return
		await _frames(20)
		await _shot("tl_" + kohta)
		cs.test_pysayta.erase(kohta)
	# Löylyissä pysäytyskohdat (cutscene.gd sauna_relax): hidas renderöinti ei saa siirtää kuvia myöhemmiksi.
	cs.test_pysayta = {"sauna_alku": true, "sauna_kauha": true, "sauna_santtu": true}
	if await _kunnes(func() -> bool: return cs.test_odottaa == "sauna_alku", 4000, "löylyjen alku"):
		cs.test_hold = true  # vasta löylyissä: saapumisen _end odottaisi muuten testiä
		await _frames(20)
		await _shot("tl_loyly_alku")
		# Katto ilman otsikkoa: sen musta ääriviiva on samassa kohdassa ja näytti läikältä (0,03).
		cs._title.visible = false
		await _shot("tl_loyly_katto")
		cs._title.visible = true
		var k := _kuva_luvut("tl_loyly_katto")
		_ok(shot_dir == "" or k.get("tumma_yla", 1.0) < 0.02, "L2 ei mustaa läikkää saunan katossa (%.3f)" % k.get("tumma_yla", -1.0))
		cs.test_pysayta.erase("sauna_alku")
	if await _kunnes(func() -> bool: return cs.test_odottaa == "sauna_kauha", 4000, "kauha kiukaan yllä"):
		await _frames(20)
		await _shot("tl_kauha")
		cs.test_pysayta.erase("sauna_kauha")
	if await _kunnes(func() -> bool: return cs.test_odottaa == "sauna_santtu", 6000, "Santtu istuu"):
		await _frames(20)
		await _shot("tl_santtu_istuu")
		_lapinakyvat(cs._cam)
		await _istujat(cs)
		await _frames(5)
		await _shot("tl_santtu_istuu_jalkeen")
		cs.test_pysayta.erase("sauna_santtu")
	var suora: String = TynnyriSauna.LOYLY_JUTTU[2][1]
	if await _kunnes(func() -> bool: return cs._sub.text.contains(suora), 4000, "Santun suora puhe"):
		await _frames(10)
		await _shot("tl_loyly_suora")
		var st: Dictionary = cs.sauna_cast.get("st", {})
		_ok(st.get("santtu") != null, "L2 Santtu istuu löylyissä puheen aikana")
	cs.test_hold = false
	await _kunnes(func() -> bool: return main._tynnyri_vaihe == "kalle" and not cs.busy, 3000, "Kallen kysymys")
	await _frames(30)
	await _shot("tl_kalle")
	_ei_tasainen("tl_kalle")
	_ok(_t().lippu("tynnyrisauna_tehty") and main.endings.counts.get("tynnyrisauna", 0) == e0 + 1,
		"L2 lippu tynnyrisauna_tehty ja legendaarinen hetki (%d)" % main.endings.counts.get("tynnyrisauna", 0))
	_ok(_active() != "t_loylyt" and main.quests.luku_tehty(Quests.CHAPTERS.filter(func(c: Dictionary) -> bool: return c.id == "luku_tynnyri")[0],
		main.tilat.firsts, main.quest_flag), "L2 luku 3 tehty, aktiivinen %s" % _active())
	var kp: Node3D = main._kalle_piha
	_ok(kp != null and kp.visible and kp.global_position.distance_to(main.walker_out.global_position) < 2.6, "L2 Kalle seisoo pelaajan edessä (V-637)")
	var ids: Array = main._talk_options("kalle_rosvo").map(func(x: Dictionary) -> String: return x.id)
	_ok(main._talk_who == "kalle_rosvo" and ids == ["rosvo_lahde", "rosvo_ei"], "L2 Kallen kysymys: %s" % [ids])
	cs.test_pysayta = {"avaimet": true}
	main._talk_choose("rosvo_ei")
	if await _kunnes(func() -> bool: return cs.test_odottaa == "avaimet", 3000, "avainten kohta"):
		await _frames(20)
		await _shot("tl_avaimet")
		cs.test_pysayta.erase("avaimet")
		await get_tree().create_timer(1.2).timeout
		await _shot("tl_avaimet_naytos")
	await _kunnes(func() -> bool: return not cs.busy and main.state == "ulkona", 3000, "avainten loppu")
	await _frames(20)
	_ok(_t().lippu("mopo_avaimet") and _t().naytos == 2 and not _t().lippu("tynnyri_rosvo"), "L2 avaimet: lippu ja näytös %d" % _t().naytos)
	_ok(_viestit().contains("NÄYTÖS II VAALA") and _viestit().contains("Vaala"), "L2 ilmoitus näytöksestä: '%s'" % _viestit().left(160))
	_ok(main.player.controls_enabled and main.walker_out.visible and main.mokki.santtu.visible, "L2 ohjaus palasi, hahmot näkyvissä")
	await _frames(5)
	_ok(not main.mokki.avaimet_node.visible, "L2 naula tyhjä avainten jälkeen")
	await _shot("tl_piha_jalkeen")
	_ei_tasainen("tl_piha_jalkeen")


## L3: Rosvon pullo: luottamus -5, viski juotu, avaimet vasta huomenna.
func _l3() -> void:
	main._tynnyri_loylyt_loppu()
	await _frames(10)
	var lu0: float = _t().arvo("luottamus")
	main._talk_choose("rosvo_lahde")
	await _frames(10)
	_ok(_t().lippu("tynnyri_rosvo") and _t().arvo("luottamus") == lu0 - 5.0 and "viski" in main.viina_found and _t().naytos == 1,
		"L3 Rosvolle: luottamus %.0f -> %.0f, viski %s" % [lu0, _t().arvo("luottamus"), "viski" in main.viina_found])
	_ok(_viestit().contains("Rosvon"), "L3 viesti illasta")
	var cfg := ConfigFile.new()  # V-242(d): lähtöpäivä tallentuu päivän tilanteeseen (main.gd TILANNE_MUUTTUJAT)
	cfg.load(main.SAVE_PATH)
	var tied: Dictionary = cfg.get_value("tilanne", "tiedot", {})
	_ok(int(tied.get("_rosvo_day", -1)) == main.day, "L3 Rosvon päivä tallessa: %s (päivä %d)" % [tied.get("_rosvo_day", "-"), main.day])
	var h1: String = main._santtu_trust_hello()
	_ok(h1.begins_with("Mene nukkumaan") and _t().naytos == 1, "L3 samana päivänä ei avaimia: '%s'" % h1)
	main._rosvo_day = -1  # seuraava päivä
	main._today.clear()
	var h2: String = main._santtu_trust_hello()
	_ok(h2 == main.SANTTU_AVAIMET and _t().naytos == 2, "L3 seuraavana päivänä avaimet: '%s'" % h2.left(40))


## L4: matala luottamus ei estä: löylyjen jälkeen avaimet.
func _l4() -> void:
	main._tynnyri_loylyt_loppu()
	await _frames(10)
	main._talk_choose("rosvo_ei")
	await _frames(10)
	await _kunnes(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 3000, "L4 avainten loppu")
	await _frames(20)
	_ok(_t().lippu("tynnyrisauna_tehty") and _t().lippu("mopo_avaimet") and _t().naytos == 2, "L4 luottamus 40: avaimet tulivat")
	_ok(main.state == "ulkona" and main.player.controls_enabled, "L4 ohjaus palasi")


## L5: varastus kuistin naulasta: päivällä ei, yöllä kyllä.
func _l5() -> void:
	var m = main.mokki
	var keys: Node3D = m.avaimet_node
	await _frames(5)
	_ok(keys.visible, "L5 avaimet naulassa (näytös 1)")
	var deck: float = Mokki.h(Mokki.COTTAGE_LOCAL.x, Mokki.COTTAGE_LOCAL.y) + Mokki.PORCH_DECK_TOP
	main.walker_out.global_position = m.to_global(Vector3(Mokki.AVAIN_NAULA.x, deck + 0.1, Mokki.AVAIN_NAULA.z + 0.55))
	main.walker_out.velocity = Vector3.ZERO
	main.clock_min = 13.0 * 60.0
	await _frames(15)
	_ok(main._hint.text.begins_with("Mopon avaimet naulassa"), "L5 päivällä: '%s'" % main._hint.text)
	var kp: Vector3 = keys.global_position
	var out: Vector3 = (m.global_transform.basis * Vector3(0, 0, 1)).normalized()
	await _shot_from("tl_naula", kp + out * 0.6 + Vector3(0, 0.05, 0) + (m.global_transform.basis * Vector3(0.25, 0, 0)), kp, 30.0)
	main.clock_min = 23.5 * 60.0
	await _frames(15)
	_ok(main._hint.text.contains("Ota mopon avaimet"), "L5 yöllä: '%s'" % main._hint.text)
	var lu0: float = _t().arvo("luottamus")
	var ku0: float = _t().arvo("kuumuus")
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	await _frames(10)
	_ok(_t().lippu("mopo_varastettu") and _t().lippu("mopo_avaimet") and _t().naytos == 2, "L5 varastettu: näytös %d" % _t().naytos)
	_ok(_t().arvo("luottamus") == maxf(0.0, lu0 - 20.0) and _t().arvo("kuumuus") == ku0 + 10.0,
		"L5 luottamus %.0f -> %.0f, kuumuus %.0f -> %.0f" % [lu0, _t().arvo("luottamus"), ku0, _t().arvo("kuumuus")])
	await _frames(5)
	_ok(not keys.visible, "L5 naula tyhjä")
	_ok(_viestit().contains("NÄYTÖS II VAALA"), "L5 ilmoitus näytöksestä")
	await _shot_from("tl_naula_tyhja", kp + out * 0.6 + Vector3(0, 0.05, 0) + (m.global_transform.basis * Vector3(0.25, 0, 0)), kp, 30.0)
	var muistaa: Array = []
	for d in 4:
		main._today.clear()
		muistaa.append(main._santtu_trust_hello())
		muistaa.append(main._santtu_trust_hello())
	print("TL varkaus: ", muistaa)
	_ok(muistaa[0] == TynnyriSauna.SANTTU_VARKAUS[0] and muistaa[1] != TynnyriSauna.SANTTU_VARKAUS[0]
		and muistaa[2] == TynnyriSauna.SANTTU_VARKAUS[1] and muistaa[4] == TynnyriSauna.SANTTU_VARKAUS[2]
		and not muistaa[6] in TynnyriSauna.SANTTU_VARKAUS, "L5 Santtu muistaa kolmena päivänä, sitten ei")
	_l6()
	main.clock_min = 17.0 * 60.0


## L6 (V-242 e): kesken luvun 3 varastetut avaimet: luku jatkuu näytöksessä 2 (päiväkirjassa ei "(ohitettu)", luku 4
## näkyy ja on tarinarivin kesken-luku, pääpolku Siitarissa, Santun löylyvalinta auki). Aloittamaton luku 3 on ohitettu.
func _l6() -> void:
	var q = main.quests
	var f0: Array = main.tilat.firsts
	main.tilat.firsts = f0.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	var d: Dictionary = q.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	var otsikot: Array = d.chapters.map(func(c): return c.title)
	print("TL L6 varastettu kesken luvun 3: luvut %s, rivi '%s', aktiivinen %s" % [otsikot, d.tarina_rivi, _active()])
	_ok(otsikot == ["1. Arki", "2. Kaisua", "3. Tynnyrisauna", "4. Vaala"] and String(d.tarina_rivi).contains("4. Vaala"),
		"L6 luku 3 jatkuu näytöksessä 2: luvut %s, rivi '%s'" % [otsikot, d.tarina_rivi])
	_ok(_active() == "siitari", "L6 pääpolku luvussa 4: aktiivinen %s" % _active())
	var ids: Array = main._talk_options("santtu").map(func(x: Dictionary) -> String: return x.id)
	_ok("tynnyri_loylyt" in ids, "L6 Santun löylyvalinta näytöksessä 2: %s" % [ids])
	q.heard.erase("t_alku")
	var d2: Dictionary = q.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	var otsikot2: Array = d2.chapters.map(func(c): return c.title)
	_ok("3. Tynnyrisauna  (ohitettu)" in otsikot2, "L6 aloittamaton luku 3 ohitettu: %s" % [otsikot2])
	q.heard["t_alku"] = true
	main.tilat.firsts = f0
