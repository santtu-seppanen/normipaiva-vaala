extends Node
## Ensimmäinen ilta (prologi) ja heippalappu logiikkana (docs/pelin-sisalto.md, Alku; arki.gd). Ajo: aja.sh scene
## alku_logiikka (logiikkakohtaukset.txt: ei kuvia). Rivit AL OK / TESTI VIKA. Tarkistaa pelin omien polkujen kautta
## (puhe, keitin, kerrossänky, sammuminen, häätö, lataus):
##   K1 alun kello (klo 19 vain uudessa pelissä, "Aloita päivä alusta" ja --alku-ilta, päivä 1 prologissa)
##   K2 HUDin tavoiterivit vaiheittain (puhu, askareet ✔, nukkumaan, ei mitään yön jälkeen)
##   K3 ensimmäinen puhe (ilta_auki, ilta_esitelty, ei "Mitä kuuluu?" eikä harmaita, "Mitäs nyt tehtäis?")
##   K4 halot kirjataan nuotiolla, ei poimittaessa; K5 kahvit Santulle (ilta_kahvi, ei tiskejä eikä hommaa)
##   K6 avainvarkaus estetty ensimmäisenä yönä (V-324); K7 kauppa-auto ei tule prologissa; K8 näytöksen 1 vihjeet
##   (V-326); K9 sivutehtävien ideat jonoon prologissa
##   K10 kerrossänky: prologi päättyy, 2 hommaa, heippalappu kerran ("Tänään aletaan rakentaan", enintään 2 "Jos ehit"),
##   luettavissa uudelleen, Santtu poissa klo 12 asti (ei näy, hermot eivät nouse edes suorista lisistä, ei puhetta, ei
##   kahvikuppia, palkkio odottaa paluuta, tervahaudan teksti), paluu klo 12, "Mitäs nyt" ei kuluta vihjettä, huikkaus pysäyttää juttelun,
##   paluu tuvassa ollessa (ei uutta poissaoloa yöllä) ja paluuhuikkaus pihalle tultaessa, ideajono
##   K11 saunakorjaus jatkuu yön yli (V-325), toisena hommapäivänä 3 hommaa ja tavallinen aamulappu
##   K12 sammuminen ensimmäisenä yönä (yo_1, yöt >= 1, V-323; ohitettu puhe avaa luvun 1 rivit); K13 häätö ei aloita prologia uudestaan
##   K14 vanhan tallennuksen siirto (Santtu tavattu / päivä > 1: yo_1 ja heippalappu, ei heippalappua kesken pelin)

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")
const Hommat := preload("res://scripts/santun_hommat.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("AL OK " + t)
	else:
		_vika(t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await _odota(0.1)
		t += 0.1
	return main.state == "ulkona" and not main.cutscene.busy


func _xz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _pos(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO


func _near(kohta: Vector3) -> Callable:
	return func(l: Vector3, _r: float) -> bool: return l == kohta


## Lapun rivit tekstinä (note.gd: otsikko, rivit ja allekirjoitus Labeleina).
func _lappu() -> Array:
	var out: Array = []
	for c in main._note._box.get_children():
		if c is Label and not c.is_queued_for_deletion():
			out.append(c.text)
	return out


## Viesti ruudulla tai jonossa (--nohud-ajossa HUD on piilossa, jolloin viestit odottavat jonossa).
func _viesteissa(osa: String) -> bool:
	return osa in main._msg.text or main._msg_queue.any(func(v: Array) -> bool: return osa in String(v[0]))


func _lappu_piiloon() -> void:
	if main._note._tw != null:
		main._note._tw.kill()
	main._note._holder.modulate.a = 0.0


## Tuore uusi peli prologin alusta (näytös 1), velkalähteet säilyvät. Santtu kannolla, ei vastaankävelyä (vastaan_ok).
func _tuore() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet
	var a = main.arki
	a.heippa_day = -1
	a.palannut = false
	a.paluu_sanottu = false
	a.palkkio = false
	a.heippa_lappu = []
	a.idea_jono = []
	a.ilta_rivit = 0
	a.vastaan_ok = false
	if a.istuu:
		a.nouse()
	var h = main.hommat
	h.stop()
	h.sauna_edistys = {}
	h.progress.clear()
	h.nights = 0
	h.reviews = []
	h.hermo = 0.0
	h.banned_day = -1
	main.mokki.sauna_fixed = false
	h.sauna_fixed = false
	main.tilat.firsts = main.tilat.firsts.filter(func(x): return not x in ["arki_kahvi", "arki_halko", "arki_kalja", "santtu", "korkki"])
	main._set_carry("")
	main.clock_min = main.ALKU_KELLO
	main.mokki.santtu_go_home()


func _santtu_kannolle() -> void:
	var m = main.mokki
	m.santtu_go_home()
	var t := 0.0
	while m.santtu_out() and t < 30.0:
		await _odota(0.25)
		t += 0.25


## Nukkuminen kerrossängyssä kuten E sängyllä: sisälle, sänky, odotus pihalle.
func _nuku() -> void:
	main._enter_mokki("ovi")
	await _odota(0.3)
	main.mokki_int.slept.emit()
	await _odota(1.0)
	await _odota_ulkona(40.0)
	await _odota(1.2)


func run() -> void:
	await _odota_ulkona(60.0)
	main.mokki.ensure_built()
	main.tilat.firsts = main.tilat.firsts.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	var pu: Node = main.mokki.puuhat
	print("AL alku: päivä %d, näytös %d, prologi %s" % [main.day, main.quests.tarina.naytos, main.arki.prologi()])
	_ok(not main.arki.prologi(), "testikohtaus alkaa ilman prologia (main.gd: yo_1 testeissä)")
	_k1()
	_tuore()
	await _santtu_kannolle()
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 3.5))
	_k2()
	_tuore()
	await _k3()
	_k4_k5()
	_tuore()
	_k6()
	_k7()
	_k8()
	_k9()
	await _k10_k11(pu)
	await _k12_k13()
	await _k14()
	main.arki.vastaan_ok = false
	print("AL tulos: %d vikaa" % vikoja if vikoja > 0 else "AL tulos: kaikki kunnossa")


## K1: klo 19 vain uudessa pelissä (_alku_mokki), "Aloita päivä alusta" -pyynnössä ja --alku-ilta-testissä, päivä 1 prologissa.
func _k1() -> void:
	_tuore()
	var d0: int = main.day
	var am0: bool = main._alku_mokki
	main.day = 1
	main._alku_mokki = false
	var testi: bool = main._ilta_alku(false)
	var alusta: bool = main._ilta_alku(true)
	main._alku_mokki = true
	var uusi: bool = main._ilta_alku(false)
	main.day = 2
	var paiva2: bool = main._ilta_alku(false)
	main.day = 1
	main.quests.tarina.aseta_lippu("yo_1")
	var yon_jalkeen: bool = main._ilta_alku(true)
	main.day = d0
	main._alku_mokki = am0
	_ok(main.ALKU_KELLO == 19.0 * 60.0, "K1 ALKU_KELLO klo 19")
	_ok(not testi and alusta and uusi and not paiva2 and not yon_jalkeen,
		"K1 klo 19: testi %s, alusta %s, uusi peli %s, päivä 2 %s, yön jälkeen %s" % [testi, alusta, uusi, paiva2, yon_jalkeen])


## K2: HUDin tavoiterivit vaiheittain.
func _k2() -> void:
	var a = main.arki
	var q = main.quests.tarina
	var t = main.tilat
	main._update_hud()
	var r1: String = main._stats.text
	q.aseta_lippu("ilta_auki")
	main._update_hud()
	var r2: String = main._stats.text
	t.first("arki_halko", 0.0)
	main._update_hud()
	var r3: String = main._stats.text
	q.aseta_lippu("ilta_kahvi")
	main._update_hud()
	var r4: String = main._stats.text
	t.firsts.erase("arki_halko")
	q.aseta_lippu("ilta_kahvi", false)
	main.clock_min = 22.5 * 60.0
	main._update_hud()
	var r5: String = main._stats.text
	main.clock_min = 1.0 * 60.0
	var yo_vaihe: String = a.vaihe()
	main.clock_min = main.ALKU_KELLO
	q.aseta_lippu("yo_1")
	main._update_hud()
	var r6: String = main._stats.text
	var vali := func(s: String) -> String: return s.replace("\n", " | ").left(90)
	_ok(r1.begins_with("Tavoite: Puhu Santulle"), "K2 puhu: '%s'" % vali.call(r1))
	_ok(r2.begins_with("Illan askareet:\n• Kanna halot nuotiolle\n• Keitä iltakahvit ja vie Santulle"), "K2 askareet: '%s'" % vali.call(r2))
	_ok(r3.begins_with("Illan askareet:\n• Kanna halot nuotiolle  ✔\n• Keitä iltakahvit ja vie Santulle") and not "Santulle  ✔" in r3,
		"K2 halot ✔: '%s'" % vali.call(r3))
	_ok(r4.begins_with("Tavoite: Mene nukkumaan (kerrossänky tuvassa)"), "K2 askareet tehty -> nukkumaan: '%s'" % vali.call(r4))
	_ok(r5.begins_with("Tavoite: Mene nukkumaan") and yo_vaihe == "nukkumaan", "K2 klo 22.30 ja klo 1 nukkumaan (%s)" % yo_vaihe)
	_ok(not "Tavoite" in r6 and not "Illan askareet" in r6, "K2 yön jälkeen ei tavoiteriviä: '%s'" % vali.call(r6))


## K3: ensimmäinen puhe puheikkunassa: illan ohjeet, liput, valinnat; toinen puhe ja "Mitäs nyt tehtäis?".
func _k3() -> void:
	var m = main.mokki
	var q = main.quests.tarina
	await _santtu_kannolle()
	_pos(m.santtu.position + Vector3(0, 0, 1.6))
	await _odota(0.3)
	main._talk_open("santtu", m.santtu)
	await _odota(0.3)
	var teksti: String = main._talk_box._text.text
	var opts: Array = main._talk_options("santtu")
	var ids: Array = opts.map(func(o: Dictionary) -> String: return o.id)
	var tekstit: Array = opts.map(func(o: Dictionary) -> String: return o.text)
	print("AL K3 ensimmäinen puhe: '%s' valinnat %s" % [teksti.left(60), ids])
	_ok(teksti.contains(ArkiRepliikit.ILTA_HELLO), "K3 ensimmäinen puhe kertoo illan (ILTA_HELLO)")
	_ok(q.lippu("ilta_auki") and q.lippu("ilta_esitelty") and "santtu" in main.tilat.firsts,
		"K3 liput ilta_auki %s, ilta_esitelty %s, first:santtu %s" % [q.lippu("ilta_auki"), q.lippu("ilta_esitelty"),
		"santtu" in main.tilat.firsts])
	_ok(not "juttu" in ids and not tekstit.any(func(x: String) -> bool: return x.begins_with("Mitä kuuluu")),
		"K3 ei 'Mitä kuuluu?' prologissa %s" % [tekstit])
	_ok(opts.all(func(o: Dictionary) -> bool: return o.enabled), "K3 ei harmaita valintoja")
	_ok("mitas_nyt" in ids, "K3 valinta 'Mitäs nyt tehtäis?'")
	main._talk_box.close()
	await _odota(0.4)
	main._talk_open("santtu", m.santtu)
	await _odota(0.3)
	var toinen: String = main._talk_box._text.text
	main._talk_choose("mitas_nyt")
	await _odota(0.2)
	var mitas: String = main._talk_box._text.text
	main._talk_box.close()
	await _odota(0.3)
	_ok(toinen.contains(ArkiRepliikit.ILTA_ASKAREET) and mitas.contains(ArkiRepliikit.MITAS_ASKAREET),
		"K3 toinen puhe '%s', mitäs nyt '%s'" % [toinen.left(40), mitas.left(40)])


## K4: halot kirjataan nuotiolla (ei poimittaessa). K5: kahvit Santulle keittimeltä (ilta_kahvi, ei tiskejä eikä hommaa).
func _k4_k5() -> void:
	var t = main.tilat
	var q = main.quests.tarina
	var h = main.hommat
	_pos(Mokki.HALKO_LOCAL)
	main._hommat_logic(true, _near(Mokki.HALKO_LOCAL))
	var poimittu: bool = main._carry == "halot" and not "arki_halko" in t.firsts
	_pos(Mokki.NUOTIO_LOCAL + Vector3(0, 0, -1.2))
	main._nuotio_logic(true)
	_ok(poimittu and "arki_halko" in t.firsts and main._carry == "", "K4 halot: poiminta ei kirjaa (%s), nuotio kirjaa" % poimittu)
	var tiskit0: int = main.mokki_int.dishes
	var done0: Array = h.done.duplicate()
	main._enter_mokki("ovi")
	main._on_mokki_acted("kahvi")
	var viesti: String = main._msg.text
	main._on_mokki_exited()
	var kuppi: bool = main._carry == "kahvi"
	_ok("arki_kahvi" in t.firsts and kuppi and viesti.contains("Vie kuppi Santulle"),
		"K5 keitin: arki_kahvi, kuppi kädessä ulos (%s), viesti '%s'" % [kuppi, viesti.left(40)])
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.6))
	var ids: Array = main._talk_options("santtu").map(func(o: Dictionary) -> String: return o.id)
	var r: Array = main._on_santtu_menu("kahvi") if "kahvi" in ids else ["", ""]
	_ok(r[0] == ArkiRepliikit.KAHVI_KIITOS and q.lippu("ilta_kahvi") and main._carry == "",
		"K5 Anna kahvit: '%s', ilta_kahvi %s" % [r[0], q.lippu("ilta_kahvi")])
	_ok(main.mokki_int.dishes == tiskit0 and h.done == done0 and not h.active, "K5 ei tiskejä (%d -> %d) eikä hommaa" % [tiskit0,
		main.mokki_int.dishes])
	_ok(main.arki.askareet_tehty() and main.arki.vaihe() == "nukkumaan", "K5 askareet tehty: vaihe '%s'" % main.arki.vaihe())


## K6: avainvarkaus estetty ensimmäisenä yönä (V-324): vihje kertoo miksi, E ei vie avaimia.
func _k6() -> void:
	var q = main.quests.tarina
	main.clock_min = 23.5 * 60.0
	var kaikki := func(_l: Vector3, _r: float) -> bool: return true
	main._hint.text = ""
	var nayttaa: bool = main._avain_varkaus(true, kaikki)
	var vihje: String = main._hint.text
	var yo_pro: bool = main._yo_avaimet()
	_ok(nayttaa and not yo_pro and vihje.contains("Ensimmäisenä yönä Santtu valvoo") and not main._mopo_auki(),
		"K6 avaimet prologissa: vihje '%s', varkaus mahdollinen %s (V-324)" % [vihje, yo_pro])
	q.aseta_lippu("yo_1")
	var yo_jalkeen: bool = main._yo_avaimet()
	q.aseta_lippu("yo_1", false)
	main.clock_min = main.ALKU_KELLO
	_ok(yo_jalkeen, "K6 ensimmäisen yön jälkeen yöllä avaimet saa (%s)" % yo_jalkeen)


## K7: kauppa-auto ei tule prologissa (ajastin ei kulje), yön jälkeen ajastin kulkee.
func _k7() -> void:
	var ka = main.kauppa_auto
	if ka == null:
		print("AL K7 kauppa-auto ei tarkistettu (ei rakennettu)")
		return
	var q = main.quests.tarina
	var day0: int = main._kauppa_auto_day
	var t0: float = main._kauppa_auto_t
	main._kauppa_auto_day = -1
	main._kauppa_auto_t = main.KAUPPA_AUTO_DELAY + 1.0
	var tila0: String = ka.state
	main._kauppa_auto_logic()
	var ei_tullut: bool = ka.state == tila0 and main._kauppa_auto_day == -1
	q.aseta_lippu("yo_1")
	main._kauppa_auto_t = 0.0
	main._kauppa_auto_logic()
	var kulkee: bool = main._kauppa_auto_t > 0.0 and ka.state == "away"
	q.aseta_lippu("yo_1", false)
	main._kauppa_auto_day = day0
	main._kauppa_auto_t = t0
	_ok(tila0 == "away" and ei_tullut, "K7 kauppa-auto ei tule prologissa (tila %s, ei tullut %s)" % [tila0, ei_tullut])
	_ok(kulkee, "K7 yön jälkeen kauppa-auton ajastin kulkee")


## K8: näytöksen 1 nälkä- ja savustinvihjeet eivät mainitse lukittua Vaalaa (V-326).
func _k8() -> void:
	var t = main.tilat
	var nalka0: bool = "nalka" in t.chosen
	if not nalka0:
		t.chosen.append("nalka")
	var nv0: float = t.value("nalka")
	t.add("nalka", -2.0)
	main._today.erase("nalka_ajatus")
	main._msg_time = 0.0
	main._hunger_thought()
	var nalka: String = main._msg.text
	t.add("nalka", nv0 - t.value("nalka"))
	if not nalka0:
		t.chosen.erase("nalka")
	_ok(nalka.begins_with("Vatsa kurnii") and "huomenna" in nalka
		and not ["Vaala", "Gasthaus", "K-Market"].any(func(x: String) -> bool: return x in nalka),
		"K8 nälkävihje prologissa '%s' (V-326, kauppa-auto vasta huomenna)" % nalka)
	if main._kori_l() > 0:
		print("AL K8 savustinvihje ei tarkistettu (kori ei tyhjä)")
		return
	var saalis0: Array = main.saalis.duplicate()
	var hs0: bool = main.has_sausage
	var sl0: Array = main.smoker_load.duplicate()
	main.saalis.clear()
	main.has_sausage = false
	main.smoker_load.clear()
	main._hint.text = ""
	main._smoker_logic(false)
	var savustin: String = main._hint.text
	main.saalis = saalis0
	main.has_sausage = hs0
	main.smoker_load = sl0
	_ok(savustin.contains("huomenna kauppa-autosta") and not ["Vaala", "Gasthaus", "K-Market"].any(func(x: String) -> bool: return x in savustin),
		"K8 savustinvihje '%s' (V-326)" % savustin)


## K9: sivutehtävän idea jonoon prologissa (ei ruutuviestiä).
func _k9() -> void:
	var a = main.arki
	main._quest_ideas()  # tuore tila: tiedossa olevat kirjataan hiljaa
	main.quests.known.erase("korkit")
	a.idea_jono.clear()
	main._msg.text = ""
	main._msg_time = 0.0
	main.tilat.firsts.append("korkki")
	main._quest_ideas()
	_ok(a.idea_jono == ["korkit"] and not _viesteissa("Korkkikansio"),
		"K9 idea jonossa prologissa %s, ei ruutuviestiä" % [a.idea_jono])


## K10 ja K11: kerrossänky, heippalappu, Santun poissaolo ja paluu, ideajono; seuraava yö (saunakorjaus, tavallinen lappu).
func _k10_k11(pu: Node) -> void:
	var a = main.arki
	var q = main.quests.tarina
	var h = main.hommat
	var m = main.mokki
	_ok(a.prologi(), "K10 ennen sänkyä prologi")
	var day0: int = main.day
	await _nuku()
	var lappu := _lappu()
	print("AL K10 aamu: päivä %d -> %d, hommat %s, lappu %s" % [day0, main.day, h.tasks, lappu])
	_ok(q.lippu("yo_1") and not a.prologi() and h.nights == 1, "K10 sängyn jälkeen yo_1, ei prologia, yöt %d" % h.nights)
	_ok(h.active and h.tasks.size() == 2 and h.tasks[0] == "saunakorjaus" and h.tasks[1] in Hommat.HELPOT,
		"K10 ensimmäinen hommapäivä 2 hommaa (HOMMIA_N %s): %s" % [Hommat.HOMMIA_N, h.tasks])
	var jos := lappu.find("Jos ehit:")
	var loppu := lappu.find(ArkiRepliikit.HEIPPA_LOPPU)
	var koukkuja: int = loppu - jos - 1 if jos >= 0 and loppu > jos else 0  # "Jos ehit:" ja lapun lopun välissä
	_ok(main._note.is_showing() and not lappu.is_empty() and lappu[0] == "Heippa!" and "Tänään aletaan rakentaan:" in lappu,
		"K10 heippalappu aamulla")
	_ok(koukkuja <= 2 and not lappu.any(func(x: String) -> bool: return "Tämän päivän hommat" in x or "hermot" in x),
		"K10 'Jos ehit' -rivejä %d (enintään 2), ei vanhan lapun rivejä" % koukkuja)
	_ok(q.lippu("heippalappu") and a.heippa_day == main.day and main.quests.heard.get("sauna", false), "K10 heippalappu kirjattu")
	_lappu_piiloon()
	main.use_item("santun_lappu")
	await _odota(0.5)
	var uudelleen := _lappu()
	_ok(main._note.is_showing() and uudelleen == lappu, "K10 repun 'Santun lappu' näyttää saman lapun")
	_lappu_piiloon()
	# Santtu asioilla klo 12 asti: ei näy, hermot eivät nouse, ei puhetta, ei juttelua eikä puuhia.
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 1.4))
	main.clock_min = 9.0 * 60.0
	var hermo0: float = h.hermo
	await _odota(2.5)
	var puhe_naky: bool = Engine.get_process_frames() - main._talk_prompt._seen <= 3
	_ok(a.santtu_poissa() and not m.santtu.visible and m._bubble.text == "", "K10 Santtu poissa: ei näy, ei kuplaa")
	_ok(h.hermo == hermo0, "K10 poissa: hermot eivät nouse (%.3f -> %.3f)" % [hermo0, h.hermo])
	_ok(not puhe_naky and not main._talk_box.is_open() and not pu.enabled, "K10 poissa: ei puhetta eikä puuhia")
	_pos(Mokki.PINGIS_LOCAL)
	await _odota(0.3)
	_ok(main._hint.text.contains("Santtua vastaan, kun hän tulee Vaalasta"), "K10 poissa: pihapingis '%s'" % main._hint.text)
	# Poissa: suorat hermolisät (tulva, tiskit, läikkyminen) eivät nouse; keitin ei anna Santun kuppia; ei kahvimerkkiä.
	var hermo_s: float = h.hermo
	h.add_hermo(8.0)
	_ok(h.hermo == hermo_s, "K10 poissa: add_hermo ei nosta hermoja (%.3f -> %.3f)" % [hermo_s, h.hermo])
	var tasks0: Array = h.tasks.duplicate()
	var done0: Array = h.done.duplicate()
	if not "kahvi" in h.tasks:
		h.tasks.append("kahvi")
	var kahvimerkki: bool = a.merkit().any(func(mk: Array) -> bool: return mk[0] == Hommat.TASKS.kahvi.spot)
	main._enter_mokki("ovi")
	main._on_mokki_acted("kahvi")
	main._on_mokki_exited()
	_ok(main._carry == "" and not h.progress.get("kahvi_keitetty", false) and _viesteissa("Vaalassa klo 12") and not kahvimerkki,
		"K10 poissa: kahvikuppi ei käteen (kantamus '%s'), kahvimerkki %s" % [main._carry, kahvimerkki])
	# Kaikki hommat tehty poissa ollessa: palkkio vasta Santun palatessa.
	var raha0: float = main.money
	h.tasks = ["kahvi"]
	h.done = ["kahvi"]
	main._hommat_finished("kahvi", true)
	var raha1: float = main.money
	h.tasks = tasks0
	h.done = done0
	_ok(a.palkkio and raha1 == raha0 and _viesteissa("kun tulee Vaalasta"), "K10 poissa: kaikki tehty, palkkio odottaa paluuta")
	# Tervahauta poissa ollessa: terva Santun tynnyriin lapun hinnalla, ei "Santtu osti" eikä Santun kehua.
	var sc := GDScript.new()
	sc.source_code = "extends Node3D\nvar _lit := true\nvar litres := 35\nvar result := \"ok\"\n"
	sc.reload()
	var hauta := Node3D.new()
	hauta.set_script(sc)
	main.clock_min = 9.0 * 60.0
	var tv: String = main._tervahauta_done(hauta)
	hauta.free()
	main.clock_min = 9.0 * 60.0
	_ok(a.santtu_poissa() and tv.contains("Santun tynnyriin lapun hinnalla") and not "Santtu osti" in tv and not "isoisän" in tv,
		"K10 poissa: tervahauta '%s'" % tv)
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.5, 0, 5.0))
	main.clock_min = 12.0 * 60.0 - 0.2
	var t := 0.0
	while not a.palannut and t < 5.0:
		await _odota(0.1)
		t += 0.1
	await _odota(1.0)
	var hermo1: float = h.hermo
	await _odota(2.0)
	_ok(a.palannut and not a.santtu_poissa() and m.santtu.visible, "K10 Santtu palaa klo 12 (näkyy %s)" % m.santtu.visible)
	_ok(h.hermo > hermo1, "K10 paluun jälkeen hermot alkavat (%.3f -> %.3f)" % [hermo1, h.hermo])
	_ok(not a.palkkio and main.money > raha0, "K10 paluu: odottanut palkkio maksettu (%.1f -> %.1f)" % [raha0, main.money])
	var heard0: Dictionary = main.quests.heard.duplicate()
	var mn: Array = main._on_santtu_menu("mitas_nyt")
	_ok(mn[0] == ArkiRepliikit.MITAS_HEIPPA and main.quests.heard == heard0,
		"K10 heippapäivänä 'Mitäs nyt' = lappu, eikä tarinavihje kulu (%s)" % [main.quests.heard.keys()])
	main._santtu_chat_t = 0.0
	main.santtu_huikkaa("Testihuikkaus.", 4.5)
	_ok(main._santtu_chat_t >= 6.5 and main._huikkaus_kesken(), "K10 huikkaus pysäyttää juttelun (%.1f s)" % main._santtu_chat_t)
	# V-337: homman valmis- tai hermorivi (_santtu_line) huikkauksen aikana jonoon, kuplaan vasta huikkauksen jälkeen.
	main._santtu_line("Testirivi jonosta.")
	_ok(main.mokki._bubble.text == "Testihuikkaus." and main._santtu_jono.size() == 1,
		"K10 rivi ei korvaa huikkausta kesken ('%s', jonossa %d)" % [main.mokki._bubble.text, main._santtu_jono.size()])
	var tj := 0.0
	while main.mokki._bubble.text != "Testirivi jonosta." and tj < 8.0:
		await _odota(0.25)
		tj += 0.25
	_ok(main.mokki._bubble.text == "Testirivi jonosta." and tj >= 4.0 and main._santtu_jono.is_empty(),
		"K10 jonon rivi kuplaan huikkauksen jälkeen (%.2f s)" % tj)
	# Ideajono heippalapun jälkeen porrastetusti.
	t = 0.0
	while not a.idea_jono.is_empty() and t < 30.0:
		await _odota(0.25)
		t += 0.25
	await _odota(0.3)
	_ok(a.idea_jono.is_empty() and _viesteissa("Päiväkirjaan (%s): Korkkikansio" % Settings.action_key("journal")),
		"K9 jonottanut idea heippalapun jälkeen viestinä (%.1f s)" % t)
	# Paluu myös tuvassa ollessa: palannut asetetaan paluuikkunan jälkeen joka ruutu, eikä poissaolo ala yöllä klo 3
	# uudestaan; pihalle tultaessa Santtu huikkaa paluusta kannolta.
	main._enter_mokki("ovi")
	a.palannut = false
	a.paluu_sanottu = false
	main.clock_min = 13.0 * 60.0
	await _odota(0.3)
	var sisalla: bool = a.palannut
	main.clock_min = 3.5 * 60.0
	var yolla: bool = a.santtu_poissa()
	main.clock_min = 13.0 * 60.0
	main._on_mokki_exited()
	await _santtu_kannolle()
	_pos(Mokki.SANTTU_LOCAL + Vector3(1.5, 0, 5.0))
	t = 0.0
	while not a.paluu_sanottu and t < 3.0:
		await _odota(0.1)
		t += 0.1
	await _odota(0.2)
	_ok(sisalla and not yolla, "K10 tuvassa paluuikkunan jälkeen palannut %s, yöllä klo 3.30 poissa %s" % [sisalla, yolla])
	_ok(a.paluu_sanottu and m._bubble.text == ArkiRepliikit.PALUU, "K10 pihalle tultaessa paluuhuikkaus kannolta ('%s')" %
		m._bubble.text.left(30))
	# K11: saunakorjaus kesken yön yli.
	h.progress["kivet"] = true
	h.progress["korjaus"] = {"kiuas": true}
	h.hermo = 0.0
	var paiva_h: int = a.heippa_day
	await _nuku()
	var lappu2 := _lappu()
	print("AL K11 toinen aamu: hommat %s, edistys %s, lappu %s" % [h.tasks, h.progress, lappu2.slice(0, 2)])
	_ok(h.tasks.size() == 3 and h.tasks[0] == "saunakorjaus" and h.progress.get("kivet", false)
		and h.progress.get("korjaus", {}).has("kiuas"), "K11 saunakorjaus jatkuu, 3 hommaa: %s %s (V-325)" % [h.tasks, h.progress])
	main._save_game()
	var cfg := ConfigFile.new()
	var tal: Dictionary = cfg.get_value("mokki", "sauna_edistys", {}) if cfg.load(main.SAVE_PATH) == OK else {}
	_ok(tal.get("korjaus", {}).has("kiuas"), "K11 tallennuksessa sauna_edistys %s" % [tal])
	_ok(not lappu2.is_empty() and lappu2[0] != "Heippa!" and a.heippa_day == paiva_h and not a.santtu_poissa(),
		"K11 toisena hommapäivänä tavallinen aamulappu ('%s'), Santtu kotona" % (lappu2[0] if not lappu2.is_empty() else ""))
	_lappu_piiloon()


## K12: sammuminen ensimmäisenä yönä on yö (V-323). K13: häätö (yöt nollaan) ei aloita prologia uudestaan.
func _k12_k13() -> void:
	await _odota_ulkona(20.0)
	_tuore()
	var a = main.arki
	var q = main.quests.tarina
	var h = main.hommat
	_pos(Mokki.SANTTU_LOCAL + Vector3(2.0, 0, 4.0))
	await _odota(0.3)
	_ok(a.prologi() and h.nights == 0 and not q.lippu("ilta_auki"), "K12 prologissa ennen sammumista, Santulle puhumatta")
	main._pass_out()
	await _odota(1.0)
	await _odota_ulkona(40.0)
	await _odota(1.0)
	print("AL K12: yo_1 %s, yöt %d, hommat %s, heippalappu %s" % [q.lippu("yo_1"), h.nights, h.tasks, q.lippu("heippalappu")])
	_ok(q.lippu("yo_1") and h.nights >= 1 and not a.prologi() and h.active, "K12 sammuminen: yo_1, yöt %d, hommat %s (V-323)" % [
		h.nights, h.tasks])
	_ok(q.lippu("heippalappu") and _lappu().size() > 0 and _lappu()[0] == "Heippa!", "K12 sammumisen jälkeen heippalappu")
	_ok(q.lippu("ilta_auki") and q.lippu("ilta_esitelty") and a.kalja_auki(),
		"K12 ohitettu ensimmäinen puhe: luvun 1 rivit auki (ilta_auki, ilta_esitelty, kanto-kalja)")
	_lappu_piiloon()
	main.clock_min = 12.5 * 60.0
	await _odota(0.5)
	main._hommat_evict()
	await _odota(3.5)
	await _odota_ulkona(30.0)
	await _odota(1.0)
	print("AL K13 häätö: yöt %d, prologi %s, vaihe '%s', tila %s" % [h.nights, a.prologi(), a.vaihe(), main.state])
	main._update_hud()
	_ok(h.nights == 0 and not a.prologi() and a.vaihe() == "" and a.tavoite_rivit().is_empty() and not "Tavoite" in main._stats.text,
		"K13 häätö nollaa yöt (%d), prologi ei ala uudestaan" % h.nights)
	main._kauppa_auto_t = 0.0
	main._kauppa_auto_day = -1
	await _odota(0.2)
	await _nuku()
	var lappu := _lappu()
	_ok(h.active and q.lippu("heippalappu") and (lappu.is_empty() or lappu[0] != "Heippa!"),
		"K13 häädön jälkeinen mökkiyö: hommat, ei uutta heippalappua ('%s')" % (lappu[0] if not lappu.is_empty() else ""))
	_lappu_piiloon()


## K14: vanha tallennus (ennen prologia): Santtu tavattu tai päivä > 1 -> eletty ilta; kesken ensimmäisen illan uusi polku.
func _k14() -> void:
	await _odota_ulkona(20.0)
	main._save_game()
	var pohja := ConfigFile.new()
	if pohja.load(main.SAVE_PATH) != OK:
		_vika("K14 tallennusta ei voi lukea")
		return
	var tapaukset := [
		["Santtu tavattu, päivä 1", 1, 0, ["santtu"], true],
		["päivä 3, Santtua ei tavattu", 3, 0, [], true],
		["päivä 1, yö nukuttu", 1, 1, [], true],
		["kesken ensimmäisen illan", 1, 0, [], false],
	]
	var santtu_tavattu := ""  # 1. tapauksen tallennus (mökkiyö lopuksi)
	for tp in tapaukset:
		var cfg := ConfigFile.new()
		cfg.parse(pohja.encode_to_text())
		var liput: Array = Array(cfg.get_value("tarina_tila", "liput", [])).filter(func(l: String) -> bool:
			return not l in ["prologi_iv", "yo_1", "heippalappu", "ilta_auki", "ilta_esitelty", "santtu_vastassa", "ilta_kahvi",
				"arki_vanha", "hommat_ok"])
		cfg.set_value("tarina_tila", "liput", liput)
		cfg.set_value("peli", "paiva", tp[1])
		cfg.set_value("mokki", "yot", tp[2])
		cfg.set_value("mokki", "hommat", {})
		cfg.set_value("arki", "heippa_day", -1)
		cfg.set_value("arki", "heippa_lappu", [])
		var f: Array = Array(cfg.get_value("tilat", "ensikerrat", [])).filter(func(x: String) -> bool:
			return not x in ["santtu", "arki_kahvi", "arki_halko", "arki_kalja"] and not x.begins_with("homma_"))
		cfg.set_value("tilat", "ensikerrat", f + tp[3])
		cfg.save(main.SAVE_PATH)
		if santtu_tavattu == "":
			santtu_tavattu = cfg.encode_to_text()
		main._load_game()
		var q = main.quests.tarina
		var eletty: bool = q.lippu("yo_1") and q.lippu("heippalappu") and q.lippu("ilta_auki") and q.lippu("ilta_esitelty")
		_ok(q.lippu("prologi_iv") and eletty == tp[4] and main.arki.prologi() == not tp[4],
			"K14 %s: eletty ilta %s (odotus %s), prologi %s" % [tp[0], eletty, tp[4], main.arki.prologi()])
		if tp[4]:
			main.hommat.nights = maxi(main.hommat.nights, 1)
			main.hommat.start_day()
			_ok(not main.arki.heippa_nyt(), "K14 %s: ei heippalappua kesken pelin" % tp[0])
	# Siirretyllä tallennuksella (Santtu tavattu) mökkiyö: hommat ja tavallinen aamulappu, ei heippalappua.
	var c1 := ConfigFile.new()
	c1.parse(santtu_tavattu)
	c1.save(main.SAVE_PATH)
	main._load_game()
	main.hommat.stop()
	main.hommat.nights = 1
	await _nuku()
	var lappu := _lappu()
	_ok(main.hommat.active and not lappu.is_empty() and lappu[0] != "Heippa!" and main.arki.heippa_day != main.day,
		"K14 vanhalla tallennuksella aamulla hommat, ei heippalappua ('%s')" % (lappu[0] if not lappu.is_empty() else ""))
	_lappu_piiloon()
