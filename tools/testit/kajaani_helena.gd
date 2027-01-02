extends Node
## Luku 7 Kajaani, Helenan tie (#170, docs/tarinarunko.md, rikos/helena.gd). Ajo: aja.sh scene kajaani_helena
## (myös NIVEL_LOKI=1). Kuvat <polku>_kh_*.png ja asennon kulmakuvat <polku>_kh_taneli_asento_koottu.png.
## Tarkistaa: Helena näkyy Tanelin visapöydässä vain lupauksen ja Kajaanin jälkeen ja vain illalla 18–23 (ei luvun 5
## Siitari-Helenaa), istuma-asento ilman läpimenoja, puhepiste ja vihje, ensitapaaminen (helena_kajaani), visa ilman
## Helenaa (ei lippua) ja yhdessä (helena_visa, mittari +5/+10 kerran, repliikki ja Runoviikon vihje), Runoviikko ilman
## Helenaa, keskeytetty ja Helenan kuullen (helena_runo, +5/+10 kerran, Helena yleisössä ilman läpimenoja), linnan kutsu
## Runoviikolla ja rikkoutuminen (−10, "Mää ootin tunnin."), uusi kutsu Tanelissa, linna ennen kahdeksaa, välianimaatio
## helena_linna (kaikki vaiheet kuvina, rajaus löytyi, leike ≥ 40 px, ei läpimenoja, done kerran, siivous), ilmoitus
## repussa, huumetie (myynti ja kuriiri −10 kerran päivässä ja repliikit), Valjuksen varapolku (kajaani_ilmoitus),
## edistymisrivit (illat n / 3), tallennus ja lataus (myös vanha tallennus ilman uusia kenttiä). Rivit KH, viat TESTI VIKA.

const Quests := preload("res://scripts/quests.gd")
const Asento := preload("res://tools/testit/asento.gd")
const Helena := preload("res://scripts/rikos/helena.gd")
const Taneli := preload("res://scripts/taneli_interior.gd")

var main
var vikoja := 0
var h  # rikos/helena.gd


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KH OK " + t)
	else:
		_vika(t)


func _t():
	return main.quests.tarina


func _shot_base() -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7)
	return OS.get_user_data_dir().path_join("kajaani_helena.png")


func _path(suffix: String) -> String:
	return _shot_base().replace(".png", "_kh_" + suffix + ".png")


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _snap_at(suffix: String, pos: Vector3, look: Vector3, fov := 50.0) -> void:
	var tc := Camera3D.new()
	tc.far = 3000.0
	tc.fov = fov
	main.add_child(tc)
	tc.look_at_from_position(pos, look, Vector3.UP)
	var prev := get_viewport().get_camera_3d()
	tc.current = true
	await _frames(6)
	await _snap(suffix)
	tc.queue_free()
	if prev != null:
		prev.current = true


func _line() -> String:
	return str(main._talk_box._line)


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


func _opt(who: String, id: String) -> Dictionary:
	for o: Dictionary in main._talk_options(who):
		if o.id == id:
			return o
	return {}


func _close_talk() -> void:
	if main._talk_box.is_open():
		main._talk_box.close()
	await _frames(3)


func _rivit() -> String:
	var d: Dictionary = main.quests.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	for c in d.chapters:
		if String(c.title).begins_with("7. Kajaani"):
			return " | ".join((c.get("rows", []) as Array).map(func(r): return ("[x] " if r[1] else "[ ] ") + String(r[0]).left(48)))
	return "(luku 7 ei näy)"


## Kajaaniin (kadulle) kellonaikaan klo.
func _kajaaniin(klo: float) -> void:
	main.clock_min = klo
	main._ensure_kajaani()
	main.kajaani.ensure_built()
	if main.state != "in_kajaani":
		main._enter_kajaani()
	await _frames(20)


## Kadulta Pitkään Taneliin (sisätila) ja Helenan istutus.
func _taneliin() -> void:
	if main.state == "in_taneli":
		return
	main._on_kajaani_acted("taneli")
	await _frames(20)


func _tanelista() -> void:
	if main.state != "in_taneli":
		return
	await _close_talk()
	main._on_taneli_exited()
	await _frames(15)


## Visa: k oikeaa vastausta kolmesta (vastaukset _quiz_answer:lle).
func _visa(oikein: int) -> void:
	main._taneli.quiz = -1
	main._on_taneli_acted("visa")
	await _frames(3)
	for i in 3:
		var q: Array = main._quiz[main._quiz_i]
		var r: int = (q[1] as Array).find(q[2])
		main._quiz_answer(r if i < oikein else (r + 1) % (q[1] as Array).size())
		await _frames(2)
	await _close_talk()


## Kävelijä Kajaanin kadulla pisteeseen at (maailma), katse kohteeseen.
func _siirra(at: Vector3, katse: Vector3) -> void:
	var k: Node3D = main.kajaani
	var w: Node3D = k.walker
	var l: Vector3 = k.to_local(at)
	w.position = Vector3(l.x, k.h(l.x, l.z) + 0.3, l.z)
	var d := katse - at
	w.rotation.y = atan2(-d.x, -d.z)
	w.velocity = Vector3.ZERO
	for i in 8:
		await get_tree().physics_frame
	await _frames(4)


func run() -> void:
	var t0 := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t0 < 60.0:
		await get_tree().create_timer(0.1).timeout
		t0 += 0.1
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	main.tilat.firsts = []
	main.money = 200.0
	h = main.rikos_osa("helena")
	if h == null:
		_vika("rikos/helena.gd puuttuu RIKOS_OSAT-listasta")
		get_tree().quit()
		return
	h.lahtenyt = false
	h.visa_day = -1
	h.linna_day = -1
	h.linna_klo = -1
	h.linna_ootti = false
	h.linna_ohi_day = -1
	h.kaj_huume_day = -100
	h.huume_kertomatta = ""
	main.day = 1  # maanantai
	main.clock_min = 19.0 * 60.0
	_ok(h.progress("helena_illat") == "illat 0 / 3", "edistyminen alussa (%s)" % h.progress("helena_illat"))
	# --- Näkyvyys: vain lupauksen ja Kajaanin jälkeen ja vain illalla.
	_t().aseta_lippu("kajaani_auki")
	_ok(not h.tanelissa(), "ilman lupausta Helena ei Tanelissa")
	_t().aseta_lippu("kajaani_auki", false)
	_t().aseta_lippu("helena_lupaus")
	_ok(not h.tanelissa(), "lupaus ilman Kajaania: ei Tanelissa")
	_t().aseta_lippu("kajaani_auki")
	_t().nosta_naytos(3)
	_ok(h.tanelissa(), "lupaus ja Kajaani auki: Tanelissa klo 19")
	for klo in [[12.0, false], [17.5, false], [18.0, true], [22.9, true], [23.5, false], [1.0, false]]:
		main.clock_min = klo[0] * 60.0
		_ok(h.tanelissa() == klo[1], "klo %.1f Tanelissa %s" % [klo[0], klo[1]])
	main.clock_min = 19.0 * 60.0
	_ok(not h.siitarissa(), "luvun 5 Siitari-Helena ei palaa")
	# --- Taneli: hahmo visapöydässä, asento ja kuvat.
	await _kajaaniin(19.0 * 60.0)
	await _taneliin()
	var ti = main.taneli_int
	_ok(main.state == "in_taneli", "Tanelissa (%s)" % main.state)
	_ok(ti.helena != null and ti.helena.visible and ti.spots.has("helena"), "Helena visapöydässä ja puhepiste")
	if ti.helena == null:
		get_tree().quit()
		return
	await _frames(10)
	var lapi: int = Asento.solids(ti.helena, ti, 2.0)
	_ok(lapi == 0, "Helenan istuma-asento ilman läpimenoja (%d)" % lapi)
	var tuoli: Vector3 = ti.to_global(Taneli.HELENA_TUOLI)
	var katse: Vector3 = (ti.global_transform.basis * Taneli.HELENA_KATSE).normalized()
	await _snap_at("taneli_lahikuva", tuoli + katse * 1.6 + Vector3(0, 1.3, 0) + katse.cross(Vector3.UP) * 0.5, tuoli + Vector3(0, 0.95, 0), 45.0)
	await _snap_at("taneli_sali", ti.to_global(Vector3(1.5, 2.3, 4.2)), tuoli + Vector3(0, 0.8, 0), 55.0)
	var vc := Camera3D.new()
	vc.far = 200.0
	main.add_child(vc)
	vc.current = true
	await Asento.views(vc, _shot_base().get_base_dir(), _shot_base().get_file().get_basename() + "_kh_taneli_asento",
		tuoli + Vector3(0, 0.7, 0), 1.8, katse)
	vc.queue_free()
	ti.walker.activate()
	# Puhepiste ja vihje.
	ti.walker.position = Taneli.HELENA_SPOT
	ti.walker.rotation.y = atan2(-(Taneli.HELENA_TUOLI - Taneli.HELENA_SPOT).x, -(Taneli.HELENA_TUOLI - Taneli.HELENA_SPOT).z)
	await _frames(12)
	_ok(ti.spot == "helena", "juttelupiste Helenan luona (spot '%s')" % ti.spot)
	_ok(main._talk_prompt.visible, "puhevihje näkyy")
	await _snap("taneli_vihje")
	# Ensitapaaminen.
	main._on_taneli_acted("helena")
	await _frames(4)
	_ok(main._talk_box.is_open() and _line() == Helena.KAJ_EKA, "ensitapaaminen: '%s'" % _line())
	_ok(_t().lippu("helena_kajaani"), "lippu helena_kajaani")
	_ok(ti.helena.current() == "Sitting_Talking", "Helena puhuu istuen (%s)" % ti.helena.current())
	await _snap("taneli_puhe")
	var ids := _ids("helena")
	print("KH Tanelin valinnat %s" % [ids])
	_ok("helena_visa" in ids and "helena_kjuttu" in ids and not "helena_linna" in ids and not "helena_lupaa" in ids, "Tanelin valinnat")
	await _close_talk()
	_ok(ti.helena.current() == "Sitting_Idle", "suljettaessa takaisin istumaan (%s)" % ti.helena.current())
	# Visa ilman Helenaa: ei lippua.
	var m0: float = _t().arvo("helena")
	await _visa(3)
	_ok(not _t().lippu("helena_visa") and is_equal_approx(_t().arvo("helena"), m0), "visa ilman Helenaa ei kerro mitään")
	main._on_taneli_acted("helena")
	await _frames(3)
	var vo := _opt("helena", "helena_visa")
	_ok(not vo.is_empty() and not vo.enabled, "visa jo laskettu: yhteinen visa harmaana")
	await _close_talk()
	await _tanelista()
	# --- Päivä 2: visa yhdessä, yksi oikein (+5).
	main.day = 2
	h.aamu(false)
	await _kajaaniin(19.5 * 60.0)
	await _taneliin()
	main._on_taneli_acted("helena")
	await _frames(3)
	print("KH päivä 2 tervehdys '%s'" % _line())
	main._talk_choose("helena_visa")
	await _frames(3)
	_ok(_line() == Helena.VISA_VASTAUS and h.visa_day == main.day, "visa sovittu: '%s'" % _line())
	await _close_talk()
	await _visa(1)
	await _frames(4)
	_ok(_t().lippu("helena_visa") and is_equal_approx(_t().arvo("helena"), m0 + Helena.H_VISA_HUONO),
		"visa yhdessä 1/3: helena_visa ja mittari %+.0f" % (_t().arvo("helena") - m0))
	# Lähekkäiset kuplat vuorottelevat (bubble.gd): repliikki voi odottaa naapurin repliikin loppuun.
	var kupla := ""
	var raja := Time.get_ticks_msec() + 6000
	while kupla != Helena.VISA_HUONO and Time.get_ticks_msec() < raja:
		await _frames(1)
		kupla = ti._bubbles[ti.helena].text
	_ok(kupla == Helena.VISA_HUONO, "Helenan repliikki visan jälkeen ('%s')" % kupla)
	await _frames(30)
	await _snap("taneli_visa")
	var m1: float = _t().arvo("helena")
	h._visa_ohi(3)
	_ok(is_equal_approx(_t().arvo("helena"), m1), "visa antaa mittarin vain kerran")
	# +10 polku (kaksi oikein): lippu pois hetkeksi.
	_t().aseta_lippu("helena_visa", false)
	_t().muuta("helena", -Helena.H_VISA_HUONO)
	h._visa_ohi(2)
	_ok(is_equal_approx(_t().arvo("helena"), m0 + Helena.H_VISA) and ti._bubbles[ti.helena].text == Helena.VISA_HYVA,
		"visa 2/3: +10 ja '%s'" % ti._bubbles[ti.helena].text)
	main._on_taneli_acted("helena")
	await _frames(3)
	_ok(_line() == Helena.VISA_ODOTTAA or _line() == Helena.RUNO_VIHJE, "visan jälkeen tervehdys ('%s')" % _line())
	await _close_talk()
	await _tanelista()
	_ok(h.progress("helena_illat") == "illat 1 / 3", "edistyminen 1 / 3")
	# --- Torstai (päivä 4): Runoviikko.
	main.day = 4
	h.aamu(false)
	main.clock_min = 18.0 * 60.0
	var rv = main.rikos_osa("runoviikko")
	_ok(rv != null and rv.paikalla(), "Runoviikko torstaina klo 18")
	_ok(h.runoviikossa() and not h.tanelissa(), "Helena Runoviikolla, ei Tanelissa")
	await _kajaaniin(18.0 * 60.0)
	var lr: Node3D = main.kajaani.leino_root
	var c: Vector3 = lr.global_position
	var fz: Vector3 = lr.global_transform.basis.z
	var fx: Vector3 = lr.global_transform.basis.x
	await _siirra(c + fz * 7.0 + fx * 2.0, c + fz * 2.0)
	await _frames(6)
	var hn: Node3D = rv.helena_node()
	_ok(hn != null and hn.is_visible_in_tree(), "Helena yleisössä")
	if hn != null:
		var lp: int = Asento.solids(hn, rv._v.root, 2.0)
		_ok(lp == 0, "yleisön Helena ilman läpimenoja (%d)" % lp)
		var hp := hn.global_position
		var eteen := (c + fz * 1.75 - hp)
		eteen.y = 0.0
		eteen = eteen.normalized()
		await _snap_at("runo_yleiso", c + fz * 9.0 - fx * 2.5 + Vector3(0, 2.2, 0), c + fz * 2.4 + Vector3(0, 1.1, 0), 48.0)
		await _snap_at("runo_helena", hp + eteen * 2.2 + eteen.cross(Vector3.UP) * 0.8 + Vector3(0, 1.5, 0), hp + Vector3(0, 1.2, 0), 40.0)
		await _siirra(hp + eteen * 0.9, hp)
		await _frames(6)
		print("KH Runoviikon vihje '%s'" % main._hint.text)
		main._talk_open("helena", hn)
		await _frames(3)
		_ok(_line() == Helena.RUNO_HELLO, "Runoviikon tervehdys '%s'" % _line())
		_ok("helena_lausu" in _ids("helena"), "valinta lausua Helenalle")
		await _close_talk()
	# Ilman Helenaa (ei visaa): Helena ei yleisössä, lausunta ei kerro mitään.
	_t().aseta_lippu("helena_visa", false)
	await _frames(4)
	_ok(hn == null or not hn.visible, "ilman visaa Helena ei yleisössä")
	var m2: float = _t().arvo("helena")
	rv.lausu([])
	await _frames(4)
	var g: Node = rv._peli
	if g != null:
		g.finished.emit(true, {"oikein": 3, "quit": false})
		g.queue_free()
	await _frames(4)
	_ok(not _t().lippu("helena_runo") and is_equal_approx(_t().arvo("helena"), m2), "lausunta ilman Helenaa ei kerro mitään")
	_t().aseta_lippu("helena_visa")
	await _frames(4)
	# Keskeytetty lausunta Helenan kuullen: ei mitään.
	rv.lausu([])
	await _frames(4)
	g = rv._peli
	_ok(g != null and hn in g.crowd, "Helena lausunnan yleisössä")
	if g != null:
		g.finished.emit(false, {"oikein": 0, "quit": true})
		g.queue_free()
	await _frames(4)
	_ok(not _t().lippu("helena_runo"), "keskeytetty lausunta ei kerro")
	# Lausunta Helenan kuullen, 1/3 (ei ok): +5.
	rv.lausu([])
	await _frames(4)
	g = rv._peli
	if g != null:
		g.finished.emit(false, {"oikein": 1, "quit": false})
		g.queue_free()
	await _frames(4)
	_ok(_t().lippu("helena_runo") and is_equal_approx(_t().arvo("helena"), m2 + Helena.H_RUNO_HUONO),
		"lausunta Helenalle (ei ok): helena_runo ja %+.0f" % (_t().arvo("helena") - m2))
	_ok(str(main._msg.text).contains(Helena.RUNO_HUONO) or main._msg_queue.any(func(q) -> bool: return str(q).contains(Helena.RUNO_HUONO)),
		"Helenan repliikki lausunnan jälkeen")
	h._runo_ohi(true, false)
	_ok(is_equal_approx(_t().arvo("helena"), m2 + Helena.H_RUNO_HUONO), "lausunta antaa mittarin vain kerran")
	_t().aseta_lippu("helena_runo", false)
	_t().muuta("helena", -Helena.H_RUNO_HUONO)
	h._runo_ohi(true, false)
	_ok(is_equal_approx(_t().arvo("helena"), m2 + Helena.H_RUNO), "onnistunut lausunta +10")
	_ok(h.progress("helena_illat") == "illat 2 / 3", "edistyminen 2 / 3")
	# Linnan kutsu Runoviikolla (klo 18:30): sovittu kahdeksaksi.
	main.clock_min = 18.5 * 60.0
	if hn != null:
		main._talk_open("helena", hn)
		await _frames(3)
		_ok(_line() == Helena.LINNA_KYSY, "kutsu linnalle: '%s'" % _line())
		_ok("helena_linna" in _ids("helena"), "valinta lähteä linnalle")
		main._talk_choose("helena_linna")
		await _frames(3)
		_ok(h.linna_day == main.day and h.linna_klo == int(18.5 * 60.0) and _line() == Helena.LINNA_SOVITTU,
			"kutsu muistiin (päivä %d, klo %d): '%s'" % [h.linna_day, h.linna_klo, _line()])
		await _close_talk()
	# Kutsu rikki: päivä vaihtuu ennen linnaa.
	var m3: float = _t().arvo("helena")
	main.day = 5
	h.aamu(false)
	_ok(h.linna_day == -1 and h.linna_ootti and is_equal_approx(_t().arvo("helena"), m3 + Helena.H_RIKOTTU),
		"rikottu kutsu: %+.0f ja muistissa" % (_t().arvo("helena") - m3))
	# Perjantaina Runoviikko jatkuu klo 21 asti (Helena siellä): Taneliin sen jälkeen.
	main.clock_min = 18.5 * 60.0
	_ok(h.runoviikossa() and not h.tanelissa(), "perjantaina 18.30 Helena Runoviikolla")
	await _kajaaniin(21.5 * 60.0)
	await _taneliin()
	main._on_taneli_acted("helena")
	await _frames(3)
	_ok(_line().begins_with("Mää ootin tunnin."), "seuraavalla kerralla: '%s'" % _line())
	await _close_talk()
	await _tanelista()
	# Lauantai (päivä 6): uusi kutsu Tanelissa klo 19.
	main.day = 6
	h.aamu(false)
	await _kajaaniin(19.0 * 60.0)
	await _taneliin()
	main._on_taneli_acted("helena")
	await _frames(3)
	_ok(_line() == Helena.LINNA_KYSY and "helena_linna" in _ids("helena"), "uusi kutsu mahdollinen ('%s')" % _line())
	main._talk_choose("helena_linna")
	await _frames(3)
	_ok(h.linna_kutsuttu(), "uusi kutsu Tanelissa")
	await _close_talk()
	await _tanelista()
	# Linna ennen kahdeksaa: odota.
	main.clock_min = 19.5 * 60.0
	main.kajaani.block_interact()
	main._on_kajaani_acted("linna")
	_ok(main.state == "in_kajaani" and str(main._msg.text).contains("kaheksalta"), "linna ennen kahdeksaa ('%s')" % main._msg.text)
	main.clock_min = 20.5 * 60.0
	_ok(not h.tanelissa() and h.linna_auki(), "kutsuiltana klo 20.30 Helena linnalla, ei Tanelissa")
	# Välianimaatio.
	var cs = main.cutscene
	var kohdat := ["linna_alku", "linna_messenius", "linna_ilmoitus", "linna_suukko", "linna_otsikko"]
	for kk in kohdat:
		cs.test_pysayta[kk] = true
	var m4: float = _t().arvo("helena")
	var rahat0: float = main.money
	main.kajaani.block_interact()
	var kp: Vector3 = main.kajaani.to_global(main.kajaani.spots.linna[0])
	await _siirra(kp, kp + Vector3(0, 0, -1))
	# V-648: Helena odottaa pihalla jo ennen kohtausta E-kohdan vieressä, eikä jää sinne sen jälkeen.
	var ho: Node3D = main.kajaani.get_node_or_null("HelenaLinnalla")
	_ok(ho != null and ho.global_position.distance_to(kp) < 2.6, "Helena näkyy linnan pihalla (%s)" % [ho.global_position.distance_to(kp) if ho != null else -1.0])
	if ho != null:
		var hp := ho.global_position
		await _snap_at("linna_odottaa", (kp + hp) / 2.0 + (hp - kp).cross(Vector3.UP).normalized() * 3.6 + Vector3(0, 1.6, 0), (kp + hp) / 2.0 + Vector3(0, 1.0, 0))
	main._on_kajaani_acted("linna")
	_ok(main.state == "cutscene", "linnan ilta alkoi (%s)" % main.state)
	await _frames(2)
	_ok(main.kajaani.get_node_or_null("HelenaLinnalla") == null, "pihalla odottanut Helena pois kohtauksen alkaessa")
	for kk in kohdat:
		var w0 := 0
		while cs.test_odottaa != kk and w0 < 1200:
			await get_tree().process_frame
			w0 += 1
		_ok(cs.test_odottaa == kk, "välianimaatio kohdassa %s" % kk)
		await _frames(8)
		var cast: Dictionary = cs.helena_linna_cast
		var ku: Dictionary = cast.get("kuvat", {}).get(kk, {})
		print("KH rajaus %s: %s" % [kk, str(ku)])
		_ok(ku.get("ok", false), "rajaus %s löytyi laskemalla (ei peittoa)" % kk)
		if kk == "linna_alku":
			for ch: Node3D in [cast.helena, cast.hero]:
				var ll: int = Asento.solids(ch, cast.st.g, 1.5)
				_ok(ll == 0, "linnalla %s ilman läpimenoja (%d)" % [ch.name, ll])
			_ok(cast.helena.visible and cast.hero.visible, "molemmat hahmot näkyvissä")
		if kk == "linna_ilmoitus":
			_ok(float(ku.get("paperi_px", 0.0)) >= 40.0, "vuokrailmoitus ruudulla %.0f px" % float(ku.get("paperi_px", 0.0)))
			var ll2: int = Asento.solids(cast.helena, cast.st.g, 1.5)
			_ok(ll2 == 0, "Helena leike käsissä ilman läpimenoja (%d)" % ll2)
		await _snap(kk)
		if kk == "linna_ilmoitus":
			var pp: Vector3 = cast.paperi.global_position
			var hh: Vector3 = cast.helena.global_position
			var to_p := (pp - hh)
			to_p.y = 0.0
			await _snap_at("linna_leike", pp + to_p.normalized() * 0.7 + Vector3(0, 0.45, 0), pp, 40.0)
			cs._cam.current = true
		cs.test_pysayta.erase(kk)
	var w1 := 0
	while (cs.busy or main.state == "cutscene") and w1 < 1200:
		await get_tree().process_frame
		w1 += 1
	await _frames(10)
	_ok(main.state == "in_kajaani" and not cs.busy, "välianimaation jälkeen kadulla (%s)" % main.state)
	_ok(_t().lippu("helena_ilmoitus") and is_equal_approx(_t().arvo("helena"), m4 + Helena.H_ILMOITUS),
		"helena_ilmoitus ja mittari %+.0f (kerran)" % (_t().arvo("helena") - m4))
	_ok(is_equal_approx(main.money, rahat0), "ilta ei maksa")
	_ok(h.tavarat().any(func(x: Array) -> bool: return x[1] == "Vuokrailmoitus"), "Vuokrailmoitus repussa")
	var props_ok: bool = not is_instance_valid(cs._props) or (cs._props as Node).is_queued_for_deletion() \
		or cs._props.get_child_count() == 0
	_ok(cs.helena_linna_cast.is_empty() and props_ok, "kohtauksen solmut siivottu")
	_ok(main.kajaani.walker.visible and main.kajaani.walker.controls_enabled, "kävelijä takaisin")
	_ok(h.progress("helena_illat") == "illat 3 / 3" and main.quest_progress("helena_illat") == "illat 3 / 3", "edistyminen 3 / 3")
	_ok(not h.tanelissa(), "linnan illan jälkeen Helena ei samana iltana Tanelissa")
	main.kajaani.block_interact()
	_ok(not h.kajaani_acted("linna"), "linna ilman kutsua: pelin oma viesti")
	print("KH luku 7: %s" % _rivit())
	_ok(_rivit().contains("[x]"), "luvun 7 rivit")
	# --- Huumetie Kajaanissa (päivä 7).
	main.day = 7
	h.aamu(false)
	var m5: float = _t().arvo("helena")
	main._rikos_event("myynti", {})
	main._rikos_event("myynti", {})
	_ok(is_equal_approx(_t().arvo("helena"), m5 + Helena.H_HUUME_KAJ) and h.huume_kertomatta == "myynti", "myynti: %+.0f kerran päivässä" % (_t().arvo("helena") - m5))
	_ok(not h.lahtenyt, "Kajaanissa myynti ei vie Helenaa")
	await _kajaaniin(19.0 * 60.0)
	await _taneliin()
	main._on_taneli_acted("helena")
	await _frames(3)
	_ok(_line() == Helena.HUUME_MYYNTI, "Helena myynnistä: '%s'" % _line())
	await _close_talk()
	main._on_taneli_acted("helena")
	await _frames(3)
	_ok(Helena.ILMOITUS_HELLO.has(_line()), "ilmoituksen jälkeen tervehdys '%s'" % _line())
	await _close_talk()
	await _tanelista()
	main.day = 8
	h.aamu(false)
	var m6: float = _t().arvo("helena")
	main._rikos_event("kuriiri", {"keikka": 1})
	_ok(is_equal_approx(_t().arvo("helena"), m6 + Helena.H_HUUME_KAJ) and h.huume_kertomatta == "kuriiri", "kuriirikeikka: −10")
	main.state = "in_taneli"
	_ok(h._kajaani_hello() == Helena.HUUME_KURIIRI, "Helena kuriirikeikasta")
	main.state = "in_kajaani"
	# --- Valjuksen varapolku (ilman Helenan ilmoitusta).
	_t().aseta_lippu("helena_ilmoitus", false)
	main.kajaani.block_interact()
	main._talk_open("valjus", null)
	await _frames(3)
	var vj := _opt("valjus", "helena_valjus")
	_ok(not vj.is_empty() and not vj.enabled, "Valjus: ilman toimeentuloa harmaana (%s)" % vj.get("why", ""))
	await _close_talk()
	_t().aseta_lippu("tehdas_vuoro")
	main._talk_open("valjus", null)
	await _frames(3)
	vj = _opt("valjus", "helena_valjus")
	_ok(not vj.is_empty() and vj.enabled, "Valjus: toimeentulon jälkeen kysyttävissä")
	main._talk_choose("helena_valjus")
	await _frames(3)
	_ok(_t().lippu("kajaani_ilmoitus") and _line() == Helena.VALJUS_VASTAUS, "Valjus: kajaani_ilmoitus ('%s')" % _line())
	_ok(_opt("valjus", "helena_valjus").is_empty(), "ilmoituksen jälkeen valinta pois")
	await _close_talk()
	_t().aseta_lippu("helena_ilmoitus")
	# --- Tallennus ja lataus.
	h.visa_day = 6
	h.linna_day = 7
	h.linna_klo = 1170
	h.linna_ootti = true
	h.linna_ohi_day = 5
	h.kaj_huume_day = 7
	h.huume_kertomatta = "kuriiri"
	var cfg := ConfigFile.new()
	h.save_to(cfg)
	var h2 = Helena.new()
	h2.load_from(cfg)
	_ok(h2.visa_day == 6 and h2.linna_day == 7 and h2.linna_klo == 1170 and h2.linna_ootti and h2.linna_ohi_day == 5
		and h2.kaj_huume_day == 7 and h2.huume_kertomatta == "kuriiri", "tallennus ja lataus")
	var vanha := ConfigFile.new()
	vanha.set_value("rikos_helena", "tila", {"tavattu": 1, "saunat": 2})
	var h3 = Helena.new()
	h3.load_from(vanha)
	_ok(h3.visa_day == -1 and h3.linna_day == -1 and not h3.linna_ootti and h3.huume_kertomatta == "", "vanha tallennus: oletukset")
	_ok(not h.siitarissa(), "lopussa Siitari-Helena ei palannut")
	print("KH valmis, vikoja %d" % vikoja)
