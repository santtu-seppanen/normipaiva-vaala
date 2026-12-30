extends Node
## Luku 2 Kaisua (#163, quests.gd luku7, kaisua.gd, main.gd _emanta_*/_kaisua_luku2). Ajo: aja.sh scene kaisua_luku2.
## Tarkistaa: L1 pakolliset (heinäketju ja Raijan paalikauppa; lisäpellot ja muut vapaaehtoisia), L2 luku avautuu
## vasta luvun 1 jälkeen Santun vinkistä, L3 isännän portti ennen vinkkiä (ei töitä, ei koneisiin) ja esittely vinkin
## jälkeen, L4 talkooruoka: emäntä kysyy, totuus = luottamus +3 ja lippu, L5 valhe = 10 mk harmaana ja lippu, ei
## luottamusta, L6 emännän repliikki seuraavalla ruoalla, L7 pimeä keikka: tarjous kerran heinätalkoiden jälkeen,
## otettu = pellon palkat tuplana harmaana, muut pellot rehellisinä, valmis latoon viennistä, L8 kieltäytyminen,
## L9 isännän elämänohje kerran päivässä, L10 vanteet luvun 2 jälkeen, L11 tallennus. Kuvat shot_dir-kansioon.

const Quests := preload("res://scripts/quests.gd")
const KaisuaTila := preload("res://scripts/kaisua_tila.gd")

var main
var shot_dir := ""
var vikoja := 0
var _viestit: Array = []


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KL OK " + t)
	else:
		_vika(t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _t():
	return main.quests.tarina


func _lask(n: String) -> float:
	return float(_t().tie.get(n, 0.0))


func _k() -> Node3D:
	return main.mokki.kaisua


func _ids(who: String) -> Array:
	return main._talk_options(who).map(func(o: Dictionary) -> String: return o.id)


## Luvun 1 tehty -ehto omilla ensikerroilla ja lipuilla (quests.gd luku_tehty, ei pelin tilaa).
const ARKI_FIRSTS := ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]
const HEINA := ["maatila_kaisua_isanta", "maatila_kaisua_niitto", "maatila_kaisua_karhous", "maatila_kaisua_paalaus",
	"maatila_kaisua_latoon"]
const VILJA := ["maatila_kaisua_puinti", "maatila_kaisua_kuivuri"]
const KEVAT := ["maatila_kaisua_kynto", "maatila_kaisua_kivet", "maatila_kaisua_aestys", "maatila_kaisua_kylvo"]


func _arki_flag(n: String) -> bool:
	return n in ["ilta_esitelty", "hommat_3pv", "sauna_fixed"]


func _ch(id: String) -> Dictionary:
	for ch in Quests.CHAPTERS:
		if ch.id == id:
			return ch
	return {}


## Kävelijä isännän viereen ja keskustelu auki (kuten pelaaja: _farm_logic asettaa avoinna-tilan ensin).
func _isanta_auki() -> void:
	var k := _k()
	main.walker_out.global_position = k.to_global(k.site.isanta[0] + Vector3(2.0, 0.2, 0.0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(4)
	main._talk_open("isanta_kaisua", k.isanta)
	await _frames(2)


func _sulje() -> void:
	main._talk_box.close()
	main._talk_end()
	await _frames(3)
	await _kohtaus_ohi()


## Talkooruoan kohtaus (cutscene.gd talkooruoka) loppuun: seuraava vaihe alkaa pihalta.
func _kohtaus_ohi() -> void:
	var s := 0.0
	while (main.cutscene.busy or main.state != "ulkona") and s < 40.0:
		await get_tree().process_frame
		s += get_process_delta_time()
	if s >= 40.0:
		_vika("talkooruoan kohtaus ei päättynyt")
	await _frames(6)  # main.gd _farm_logic päivittää tilan (emanta_vastattu) vasta pihalla


func _shot(nimi: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(4)
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)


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
	var k := _k()
	main.clock_min = 13.0 * 60.0
	# Pouta: päivä tulee jaetusta tallennuksesta, ja sadeikkuna (kaisua_tila.gd rain_window) kello 13 antaisi isännän
	# sadevastauksen tarjousten ja elämänohjeiden sijaan (L7–L10).
	k.rain_force = 0.0
	# Talteen: tarina, tilan tila, ensikerrat ja rahat (palautetaan lopuksi).
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	var tila_cfg := ConfigFile.new()
	main.kaisua_tila.save_to(tila_cfg)
	var firsts0: Array = main.tilat.firsts.duplicate()
	var money0: float = main.money
	k.message.connect(func(t: String, _s: float) -> void: _viestit.append(t))
	_t().aseta("luottamus", 20.0)

	_l1()
	_l2()
	await _l3()
	await _l4_l6()
	await _l7_l8()
	await _l9()
	await _l10()
	await _l11()
	_l12()

	main.quests = q0
	k.rain_force = -1.0
	main.kaisua_tila.load_from(tila_cfg)
	main.tilat.firsts = firsts0
	main.money = money0
	print("KL tulos: %s" % ("kaikki kunnossa" if vikoja == 0 else "%d vikaa" % vikoja))


## L1: luvun 2 pakolliset ehdot.
func _l1() -> void:
	var q = main.quests
	var ch := _ch("luku7")
	var nf := func(_n: String) -> bool: return false
	var pakolliset: Array = ch.steps.filter(func(st: Dictionary) -> bool: return not st.get("optional", false)).map(
		func(st: Dictionary) -> String: return st.id)
	_ok(pakolliset == ["m_kaisua", "m_niitto", "m_karhous", "m_paalaus", "m_latoon", "m_paalikauppa"],
		"L1 pakolliset vaiheet %s" % [pakolliset])
	var pk := ["maatila_kaisua_paalikauppa"]
	var tapaukset := [
		[HEINA + pk + VILJA, true, "heinä, kauppa ja vilja"],
		[HEINA + pk + KEVAT, true, "heinä, kauppa ja kevättyöt"],
		[HEINA + pk, true, "heinä ja kauppa ilman lisäpeltoja"],
		[HEINA + VILJA + KEVAT, false, "ilman paalikauppaa"],
		[HEINA.slice(0, 4) + pk + VILJA, false, "paalit viemättä latoon"],
	]
	for c in tapaukset:
		var tehty: bool = q.luku_tehty(ch, c[0], nf)
		_ok(tehty == c[1], "L1 %s: tehty %s" % [c[2], tehty])


## L2: luku 2 avautuu luvun 1 jälkeen, ja Santun vinkki tulee vasta silloin.
func _l2() -> void:
	var q = Quests.new()
	var a0: Array = q.active_step([], _arki_flag)
	var h0: String = q.hint_for("santtu", [], _arki_flag)
	_ok(not a0.is_empty() and a0[0].id == "luku2" and not h0.contains("Kaisuan"), "L2 luku 1 kesken: aktiivinen %s, vinkki '%s'" % [
		a0[0].id if not a0.is_empty() else "-", h0.left(30)])
	var a1: Array = q.active_step(ARKI_FIRSTS, _arki_flag)
	var h1: String = q.hint_for("santtu", ARKI_FIRSTS, _arki_flag)
	_ok(not a1.is_empty() and a1[0].id == "luku7" and a1[1].id == "m_kaisua" and h1.contains("Kaisuan isäntä")
		and q.heard.has("m_kaisua"), "L2 luku 1 tehty: aktiivinen %s/%s, Santun vinkki '%s'" % [
		a1[0].id if not a1.is_empty() else "-", a1[1].id if not a1.is_empty() else "-", h1.left(40)])
	# Heinäketju tehty: aktiivinen on paalikauppa, ja lisäpellot näkyvät päiväkirjassa vapaaehtoisina.
	var f2: Array = ARKI_FIRSTS + HEINA
	var a2: Array = q.active_step(f2, _arki_flag)
	_ok(not a2.is_empty() and a2[1].id == "m_paalikauppa", "L2 heinäketjun jälkeen aktiivinen %s" % [a2[1].id if not a2.is_empty() else "-"])
	var j: Dictionary = q.build(f2, _arki_flag, [], func(_p: String) -> String: return "", 3)
	var rivit: Array = []
	for c in j.chapters:
		if c.title == "2. Kaisua":
			rivit = c.rows.map(func(r: Array) -> String: return String(r[0]).left(14))
	_ok(rivit.size() >= 12 and rivit.any(func(r: String) -> bool: return r.begins_with("Vie Kaisuan na"))
		and rivit.any(func(r: String) -> bool: return r.begins_with("Kevättyöt")), "L2 päiväkirja: %d riviä %s" % [rivit.size(), rivit])


## L3: isännän portti. Ennen Santun vinkkiä ei esittelyä, ei töitä eikä koneisiin; vinkin jälkeen esittely.
func _l3() -> void:
	var k := _k()
	k.tila.talked = false
	main.tilat.firsts.erase("maatila_kaisua_isanta")
	main.tilat.firsts.erase("maatila_isanta")
	main.quests.heard.erase("m_kaisua")
	await _isanta_auki()
	var ids := _ids("isanta_kaisua")
	_ok(not k.avoinna and ids == ["lopeta"] and not k.tila.talked and not main.tilat.firsts.has("maatila_kaisua_isanta"),
		"L3 portti: avoinna %s, valinnat %s, tavattu %s" % [k.avoinna, ids, k.tila.talked])
	_ok(main._talk_hello("isanta_kaisua") == k.site.texts.portti, "L3 portin repliikki")
	await _shot("kl_portti")
	await _sulje()
	# Traktorin istuimen vieressä: ei nousua, vihje isännästä.
	var seat: Vector3 = k.traktori.to_global(Vector3(-1.3, 0.3, 0.3))
	main.walker_out.global_position = seat
	await _frames(3)
	var vh: String = k._logic_body(main.walker_out, main.walker_out, false, true, false)
	await _frames(2)
	_ok(main.player == main.walker_out and vh.contains("Juttele ensin"), "L3 koneisiin ei pääse: '%s'" % vh)
	# Santun vinkki kuultu: isäntä esittelee.
	main.quests.heard["m_kaisua"] = true
	await _isanta_auki()
	ids = _ids("isanta_kaisua")
	_ok(k.avoinna and k.tila.talked and main.tilat.firsts.has("maatila_kaisua_isanta") and ids.has("isanta_hommat"),
		"L3 vinkin jälkeen: avoinna %s, esitelty %s, valinnat %s" % [k.avoinna, k.tila.talked, ids])
	await _sulje()


## L4–L6: talkooruoka. Emäntä kysyy ensimmäisellä ruoalla; totuus ja valhe; seuraavalla ruoalla emännän repliikki.
func _l4_l6() -> void:
	var k := _k()
	var t = _t()
	for vastaus in ["emanta_totuus", "emanta_valhe"]:
		t.aseta_lippu("emanta_totuus", false)
		t.aseta_lippu("emanta_valhe", false)
		t.aseta_lippu("luottamus_emanta_totuus", false)
		main.walker_out.global_position = k.to_global(k.house_door + Vector3(0, 0.3, 1.2))
		await _frames(3)
		var l0: float = t.arvo("luottamus")
		var m0: float = main.money
		var h0 := _lask("harmaa")
		var r0 := _lask("rehellinen")
		k.tila.food_due = true
		k.tila.food_day = -1
		k._eat()
		await _frames(6)
		var cf := ConfigFile.new()
		cf.load(main.SAVE_PATH)
		_ok(cf.get_value("peli", "emanta_odottaa", false) == true, "L6 kysymyksen odotus tallentui ruoan jälkeen (V-227)")
		var s := 0.0
		while not main._talk_box.is_open() and s < 15.0:  # kysymys tulee pirtin kohtauksessa (V-636)
			await get_tree().process_frame
			s += get_process_delta_time()
		_ok(main.cutscene.busy and is_instance_valid(main._talk_box.puhuja), "L4 kysymys pirtissä, puhuja on emännän hahmo")
		var auki: bool = main._talk_box.is_open() and main._talk_who == "emanta_kaisua"
		var ids := _ids("emanta_kaisua")
		_ok(auki and ids == ["emanta_totuus", "emanta_valhe"] and main._talk_hello("emanta_kaisua") == k.site.texts.emanta_kysyy,
			"L4 emäntä kysyy (%s): auki %s, valinnat %s" % [vastaus, auki, ids])
		if vastaus == "emanta_totuus":
			await _shot("kl_emanta_kysyy")
			if DisplayServer.get_name() != "headless":
				var pirtti: Node3D = main.cutscene._props.find_child("Pirtti", true, false)
				for ch in pirtti.get_children():
					if ch.has_method("bone_position"):
						_ok(load("res://tools/testit/asento.gd").solids(ch, pirtti) == 0, "L4 pirtti: hahmo ei mene kalusteiden sisään (%s)" % ch.position.snapped(Vector3.ONE * 0.1))
		main._talk_choose(vastaus)
		if vastaus == "emanta_valhe":
			await _shot("kl_emanta_valhe")
		await _sulje()
		var dl: float = t.arvo("luottamus") - l0
		if vastaus == "emanta_totuus":
			_ok(t.lippu("emanta_totuus") and not t.lippu("emanta_valhe") and is_equal_approx(dl, 3.0)
				and is_equal_approx(main.money, m0) and is_equal_approx(_lask("harmaa"), h0),
				"L4 totuus: luottamus %+.1f, raha %+.2f, harmaa %+.2f" % [dl, main.money - m0, _lask("harmaa") - h0])
		else:
			_ok(t.lippu("emanta_valhe") and not t.lippu("emanta_totuus") and is_zero_approx(dl)
				and is_equal_approx(main.money - m0, 10.0) and is_equal_approx(_lask("harmaa") - h0, 10.0)
				and is_equal_approx(_lask("rehellinen"), r0),
				"L5 valhe: luottamus %+.1f, raha %+.2f, harmaa %+.2f" % [dl, main.money - m0, _lask("harmaa") - h0])
	# L6: kysymys ei toistu, ja ruoan viestissä on emännän repliikki.
	_viestit.clear()
	k.tila.food_due = true
	k.tila.food_day = -1
	k._eat()
	await _frames(6)
	var ei_kysy: bool = not (main._talk_box.is_open() and main._talk_who == "emanta_kaisua")
	_ok(ei_kysy and _viestit.size() == 1 and String(_viestit[0]).contains("Emäntä: \""), "L6 toinen ruoka: ei kysymystä %s, viesti '%s'" % [
		ei_kysy, String(_viestit[0]).right(70) if not _viestit.is_empty() else "-"])
	_ok(main.cutscene.busy, "L6 ruoka syödään pirtin kohtauksessa")
	if shot_dir != "" and DisplayServer.get_name() != "headless":
		await _frames(260)
		await _shot("kl_pirtti_toinen")
	await _kohtaus_ohi()
	_ok(main.walker_out.controls_enabled, "L6 ohjaus palaa ruoan jälkeen")


## L7–L8: pimeä keikka.
func _l7_l8() -> void:
	var k := _k()
	var t = _t()
	var fi: int = k.pimea_index()
	_ok(fi >= 0, "L7 pimeän keikan pelto %s indeksi %d" % [k.site.pimea_pelto, fi])
	k.tila.pimea = ""
	k.tila.pimea_field = -1
	k.tila.pimea_eur = 0.0
	k.tila.legend_wait.clear()
	k.tila.legend_react = ""
	k.tila.legends.erase(k.site.legends.latoon)
	k.tila.paid.erase(k.tila.defs[fi].id)
	_ok(not k.pimea_tarjolle(), "L7 ei tarjousta ennen heinätalkoita")
	k.tila.legends[k.site.legends.latoon] = 1
	await _isanta_auki()
	var ids := _ids("isanta_kaisua")
	_ok(k.tila.pimea == "tarjottu" and ids.has("isanta_pimea_ota") and ids.has("isanta_pimea_ei"),
		"L7 tarjous heinätalkoiden jälkeen: tila '%s', valinnat %s" % [k.tila.pimea, ids])
	await _shot("kl_pimea_tarjous")
	_ok(_ids("isanta_kaisua").find("isanta_pimea_ota") == 0, "L7 tarjouksen vastaukset ylimpänä")
	main._talk_choose("isanta_hommat")  # puhe siirtyy muuhun: vastaukset loppuun asia nimettynä (V-644)
	var loput: Array = main._talk_options("isanta_kaisua").map(func(o: Dictionary) -> String: return o.text)
	_ok(loput.find("Se Heikkisen pelto: otan. Tuplat käteen.") > loput.find("Miten koneet kytketään?"), "L7 vastaukset lopussa: %s" % [loput])
	await _shot("kl_pimea_muu_puhe")
	main._talk_choose("isanta_pimea_ota")
	await _shot("kl_pimea_otettu")
	await _sulje()
	_ok(k.tila.pimea == "kesken" and k.tila.pimea_field == fi and t.lippu("kaisua_pimea_ota"), "L7 otettu: '%s', lippu %s" % [
		k.tila.pimea, t.lippu("kaisua_pimea_ota")])
	# Apumies ei aja keikan peltoa (V-227): traktori pellon keskellä, työ on pellon seuraava työ.
	var kpe = k._pelto(fi)
	var tr0: Vector3 = k.traktori.global_position
	k.traktori.global_position = k.to_global(Vector3(kpe.center.x, k.to_local(tr0).y, kpe.center.y))
	var kop := String(k._next_job(kpe).get("id", ""))
	_ok(kop == "" or k._helper_field_for(kop) != fi, "L7 apumies ei tarjoudu keikan pellolle (työ '%s')" % kop)
	k.traktori.global_position = tr0
	# Keikan pelto tuplana harmaana, muu pelto rehellisenä.
	var m0: float = main.money
	var h0 := _lask("harmaa")
	var r0 := _lask("rehellinen")
	var maksu: float = k._pay(30.0, "", fi)
	_ok(is_equal_approx(maksu, 60.0) and is_equal_approx(main.money - m0, 60.0) and is_equal_approx(_lask("harmaa") - h0, 60.0)
		and is_equal_approx(_lask("rehellinen"), r0), "L7 keikan pelto: maksu %.2f, harmaa %+.2f, rehellinen %+.2f" % [
		maksu, _lask("harmaa") - h0, _lask("rehellinen") - r0])
	var muu: int = 0 if fi != 0 else 1
	maksu = k._pay(30.0, "", muu)
	_ok(is_equal_approx(maksu, 30.0) and is_equal_approx(_lask("rehellinen") - r0, 30.0) and is_equal_approx(_lask("harmaa") - h0, 60.0),
		"L7 muu pelto: maksu %.2f, rehellinen %+.2f" % [maksu, _lask("rehellinen") - r0])
	# Paalit latossa: keikka tehty.
	_viestit.clear()
	k.tila.set_paid(fi, "niitto")
	k.tila.set_paid(fi, "karhous")
	k.tila.set_paid(fi, "paalaus")
	k._job_done(k._pelto(fi), "latoon", k.tila.book(fi))
	await _frames(3)
	var vt: String = " ".join(PackedStringArray(_viestit))
	_ok(k.tila.pimea == "tehty" and t.lippu("kaisua_pimea_tehty") and vt.contains("ilman kuittia"),
		"L7 valmis: '%s', viesti '%s'" % [k.tila.pimea, vt.right(80)])
	_ok(not k.pimea_tarjolle() and is_equal_approx(k._pay(10.0, "", fi), 10.0), "L7 kerran: ei uutta tarjousta, palkka taas normaali")
	# L8: kieltäytyminen.
	k.tila.pimea = ""
	k.tila.paid.erase(k.tila.defs[fi].id)
	await _isanta_auki()
	main._talk_choose("isanta_pimea_ei")
	await _sulje()
	_ok(k.tila.pimea == "ei" and t.lippu("kaisua_pimea_ei") and not k.pimea_tarjolle() and is_equal_approx(k._pay(10.0, "", fi), 10.0),
		"L8 kieltäytyi: '%s', ei uutta tarjousta, palkka normaali" % k.tila.pimea)


## L9: isännän elämänohje kerran päivässä, järjestyksessä.
func _l9() -> void:
	var k := _k()
	k.tila.elama_i = 0
	k.tila.legend_day = {}
	k.tila.legend_react = ""  # L7:n toistettu heinäketju kommentoitaisiin ensin
	k.tila.legend_wait.clear()
	k._elama_day = -1
	var h1: String = k.talk_hello()
	var h2: String = k.talk_hello()
	_ok(h1 == k.site.texts.elama[0] and h2 != h1 and k.tila.elama_i == 1, "L9 elämänohje: '%s', toinen kerta '%s'" % [h1.left(40), h2.left(30)])


## L10: vanteet tarjolle, kun luku 2 on tehty.
func _l10() -> void:
	var k := _k()
	var t = _t()
	t.aseta_lippu("kaisua_vanteet", false)
	for f in HEINA + VILJA + ["maatila_kaisua_paalikauppa"]:
		if not main.tilat.firsts.has(f):
			main.tilat.firsts.append(f)
	main.quests.heard.erase("t_alku")
	await _isanta_auki()
	_ok(not k.vanteet_tarjolla and not _ids("isanta_kaisua").has("isanta_vanteet"), "L10 ei vanteita, ennen kuin Santtu on kertonut saunasta")
	await _sulje()
	main.quests.heard["t_alku"] = true
	await _isanta_auki()
	var ids := _ids("isanta_kaisua")
	var hello: String = main._talk_hello("isanta_kaisua")
	_ok(k.vanteet_tarjolla and ids.has("isanta_vanteet") and hello == k.site.texts.vanteet, "L10 vanteet tarjolla: %s, valinnat %s" % [
		k.vanteet_tarjolla, ids])
	await _shot("kl_vanteet")
	main._talk_choose("isanta_vanteet")
	await _sulje()
	await _frames(3)
	_ok(t.lippu("kaisua_vanteet") and not k.vanteet_tarjolla and not _ids("isanta_kaisua").has("isanta_vanteet"),
		"L10 vanteet annettu: lippu %s, tarjolla %s" % [t.lippu("kaisua_vanteet"), k.vanteet_tarjolla])


## L11: tilan uudet kentät tallentuvat, ja vanha tallennus ilman niitä latautuu oletuksiin.
func _l11() -> void:
	var a := KaisuaTila.new()
	a.pimea = "kesken"
	a.pimea_field = 3
	a.pimea_eur = 42.0
	a.elama_i = 2
	var cfg := ConfigFile.new()
	a.save_to(cfg)
	var b := KaisuaTila.new()
	b.load_from(cfg)
	_ok(b.pimea == "kesken" and b.pimea_field == 3 and is_equal_approx(b.pimea_eur, 42.0) and b.elama_i == 2, "L11 tallennus")
	cfg.erase_section_key(a.section, "pimea")
	cfg.erase_section_key(a.section, "elama")
	var c := KaisuaTila.new()
	c.load_from(cfg)
	_ok(c.pimea == "" and c.pimea_field == -1 and c.elama_i == 0, "L11 vanha tallennus")
	# Walkmanin kasetti: seis = kasetti jää soittimeen, soi = biisi jatkuu samasta kohdasta.
	var hp: Node = main.headphones
	hp.vaihda(4)
	await _frames(20)
	hp.jatka(4, 30.0)
	await _frames(20)
	var tila: Dictionary = main._tilanne_nyt()
	print("KL Walkman: tilanne %s, tauolla %s" % [tila.get("kuulokkeet", []), hp._player.stream_paused])
	hp.toggle()
	main._save_game()
	var s := ConfigFile.new()
	s.load(main.SAVE_PATH)
	hp._idx = -1
	hp._player.stream = null
	hp.aseta(s.get_value("kuulokkeet", "kasetti", ""))
	_ok(hp._idx == 4 and not hp.on, "L11 kasetti tallentuu soittimeen (%d)" % hp._idx)
	hp._idx = -1
	main._tilanne_palauta({"paiva": main.day, "kuulokkeet": tila.get("kuulokkeet", [])})
	await _frames(20)  # toiston kohta päivittyy vasta seuraavasta miksauksesta
	_ok(hp._idx == 4 and hp.on and hp._player.get_playback_position() > 25.0,
		"L11 soiva kasetti jatkuu kohdasta %.0f s" % hp._player.get_playback_position())
	hp.toggle()
	# Mix tape: nauha ja sen kohta tallentuvat, ja kesken jäänyt biisi jatkuu nauhalta.
	for i: int in [8, 2, 5]:
		hp.aanita(hp.lista[i].path)
	hp.soita_mix(1)
	hp._player.play(40.0)
	await _frames(20)
	await _shot("kl_mix_tape_hud")
	main._journal.open_at("reppu")
	main._inventory.avaa_kotelo(true)
	main._journal._update_keys()
	await _shot("kl_mix_tape")
	main._journal.toggle()
	await _frames(3)
	tila = main._tilanne_nyt()
	main._save_game()
	s.load(main.SAVE_PATH)
	hp.toggle()
	hp.tyhjenna_mix()
	hp.aseta(s.get_value("kuulokkeet", "kasetti", ""))
	hp.aseta_mix(s.get_value("kuulokkeet", "mix", []), int(s.get_value("kuulokkeet", "mix_i", -1)))
	_ok(hp.mix.size() == 3 and hp.mix_i == 1 and hp._idx == 2 and not hp.on, "L11 mix tape tallentuu: %d biisiä, kohta %d" % [hp.mix.size(), hp.mix_i])
	main._tilanne_palauta({"paiva": main.day, "kuulokkeet": tila.get("kuulokkeet", [])})
	await _frames(20)
	_ok(hp.mix_i == 1 and hp.on and hp._player.get_playback_position() > 35.0, "L11 mix tape jatkuu kohdasta %.0f s" % hp._player.get_playback_position())
	hp.tyhjenna_mix()
	hp.toggle()


## L12: paalit latoon kuittautuu samana päivänä, yön yli jääneistä paaleista (nurmi alkaa kasvaa aamulla ja uusi kierros
## alkaa) ja silloin, kun osa myytiin Raijalle (V-692).
func _l12() -> void:
	var k := _k()
	var t = k.tila
	var pe = null
	for p in k.pellot:
		if p.kind() == "heina" and p.index != t.pimea_field:
			pe = p
			break
	var kuitit: Array = []
	var kuuntele := func(id: String) -> void: kuitit.append(id)
	k.progress.connect(kuuntele)
	for tapaus: String in ["samana päivänä", "yön yli", "yön yli, yksi Raijalle", "Raijan tilaus kesken"]:
		kuitit.clear()
		t.bales.clear()
		t.new_cycle(pe.index)
		var f: Dictionary = t.cells_of(pe.index)
		var cells: PackedByteArray = f.cells
		for i in cells.size():
			if cells[i] != t.NONE:
				cells[i] = t.H_SANKI
		f.cells = cells
		pe.recount()
		for j: String in ["niitto", "karhous", "paalaus"]:
			t.set_paid(pe.index, j)
		t.book(pe.index)["baled"] = 3
		for i in 3:
			t.bales.append({"pos": Vector3.ZERO, "yaw": 0.0, "field": pe.index, "lato": false, "kind": "sailo"})
		t.bales[0].lato = true
		k._check_jobs()
		_ok(t.is_paid(pe.index, "paalaus") and not t.book(pe.index).has("vanhat"), "L12 %s: kierros on kesken, paaleja ulkona 2" % tapaus)
		var ennen := kuitit.has("latoon")
		if tapaus.begins_with("yön yli"):
			t.last_day = 10
			t.advance_to(11)
			pe.recount()
			k._check_jobs()  # uusi kierros
			k._check_jobs()
			ennen = ennen or kuitit.has("latoon") or t.is_paid(pe.index, "paalaus") == true
		if tapaus.contains("Raijalle"):
			t.bales[1].sold = true
		if tapaus.contains("tilaus"):
			t.bales[0].lato = false  # ladosta kuormaajan piikkiin Raijaa varten (_bale_from_lato)
			t.bales[0].tilaus = true
		for i in [1, 2]:
			if not t.bales[i].get("sold", false):
				t.bales[i].lato = true
				k._check_jobs()
		k._check_jobs()
		_ok(not ennen and kuitit.count("latoon") == 1, "L12 %s: latoon kuittautuu kerran (%s)" % [tapaus, kuitit])
		k._check_jobs()
		var kuitattu: bool = t.is_paid(pe.index, "latoon")
		_ok(kuitit.count("latoon") == 1 and kuitattu != tapaus.begins_with("yön yli"),
			"L12 %s: ei toista kuittausta, uuden kierroksen lato-työ auki (kuitteja %d, lato kuitattu %s)" % [tapaus, kuitit.count("latoon"), kuitattu])
	k.progress.disconnect(kuuntele)
