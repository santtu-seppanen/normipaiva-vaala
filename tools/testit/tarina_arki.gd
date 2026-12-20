extends Node
## Luku 1 Arki (#161, docs/tarinarunko.md). Ajo: aja.sh scene tarina_arki (logiikka, ei kuvia).
## Tarkistaa: K5 hommapäivät (neljä esimerkkiä) ja K6 laskuri, K3 uudet rivit vasta esittelyn jälkeen, K13 luku tehty
## ilman kuistia, K15 vanha tallennus (tehty: 4 riviä; kesken: ensikerrat eivät lukitse; löylyjuttua ei), esittely
## pelissä (kuplat patja -> sauna -> huussi, lippu, ei toistu, pelaaja 40 m päässä), K4 koukut (kahvi, halko, kalja
## kannolla), K11 kuistin ilta (aamu ei kuluta, ilta laukaisee, ei toistu), K8 löylyjuttu ensimmäisellä kerralla ja
## viimeisenä K7 häätö (arvostelut säilyvät, häätöpäivä on 1★ päivä, laskuri ei nollaudu).
## Luvut TA-riveinä.

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const ArkiRepliikit := preload("res://scripts/arki_repliikit.gd")

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("TA OK " + t)
	else:
		_vika(t)


func _odota(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _odota_ulkona(max_s: float) -> bool:
	var t := 0.0
	while (main.state != "ulkona" or main.cutscene.busy) and t < max_s:
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return main.state == "ulkona" and not main.cutscene.busy


## Pelille tuore tarinan tila (näytös 1, arki_161), velkalähteet säilyvät.
func _tuore() -> void:
	var lahteet = main.quests.tarina.lahteet
	main.quests = Quests.new()
	main.quests.tarina.lahteet = lahteet


## Ehto-callable ilman peliä: tarinan liput + annetut arvot.
func _flag(q, arvot: Dictionary) -> Callable:
	return func(n: String) -> bool:
		if arvot.has(n):
			return arvot[n]
		if n == "hommat_3pv":
			return q.tarina.lippu("hommat_ok")
		return q.tarina.lippu(n)


func _luku2_rivit(q, firsts: Array, flag: Callable) -> Array:
	var b: Dictionary = q.build(firsts, flag, [], func(_k: String) -> String: return "päivät 0/3, hyviä (≥ 3★) 0/2", 1)
	for ch in b.chapters:
		if ch.title.begins_with("1. Arki"):
			return ch.rows.map(func(r): return r[0])
	return []


func _rev(stars: Array) -> Array:
	var out: Array = []
	for i in stars.size():
		out.append({"day": i + 1, "stars": stars[i], "text": ""})
	return out


func _pos(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, m.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO


func run() -> void:
	await _odota_ulkona(60.0)
	main.mokki.ensure_built()
	var firsts0: Array = main.tilat.firsts.duplicate()
	var sauna0: bool = main.mokki.sauna_fixed
	var rev0: Array = main.hommat.reviews.duplicate()
	var food0: Dictionary = main.food.duplicate()
	var beers0: int = main.beers
	# Testimaailman Vaala- ja Kajaani-käynnit pois, ettei näytös nouse kesken (kuten tarina_mopo).
	main.tilat.firsts = firsts0.filter(func(x): return not x in ["siitari", "lava", "mopokisa_voitto", "kajaani"])
	_k5()
	_k3_k13()
	_k15()
	await _esittely()
	await _k4()
	await _k11()
	await _k8()
	await _k7()  # viimeisenä: häätö vaihtaa päivän ja vie pelaajan latoon
	main.tilat.firsts = firsts0
	main.mokki.sauna_fixed = sauna0
	main.hommat.reviews = rev0
	main.food = food0
	main.beers = beers0
	print("TA tulos: %d vikaa" % vikoja if vikoja > 0 else "TA tulos: kaikki kunnossa")


## K5 ja K6: päivä = eri r.day (viimeisin arvio), ok = 3 päivää ja 2 hyvää.
func _k5() -> void:
	var tap := [[[3, 3, 1], true], [[3, 2, 2], false], [[5, 5], false], [[3, 2, 2, 4], true]]
	for t in tap:
		var r: Dictionary = Quests.hommat_ehto(_rev(t[0]))
		_ok(r.ok == t[1], "K5 %s -> päivät %d, hyviä %d, ok %s (odotus %s)" % [t[0], r.paivat, r.hyvat, r.ok, t[1]])
	var sama: Array = [{"day": 1, "stars": 1, "text": ""}, {"day": 1, "stars": 4, "text": ""}, {"day": 2, "stars": 3, "text": ""}]
	var rs: Dictionary = Quests.hommat_ehto(sama)
	_ok(rs.paivat == 2 and rs.hyvat == 2, "K5 sama päivä kahdesti: päivät %d, hyviä %d (viimeisin arvio)" % [rs.paivat, rs.hyvat])
	var h = main.hommat
	# Tähdet tehtyjen osuudesta (V-251): 4 hommaa -> 0/1/2/3/4 tehty = 1/2/3/4/5 tähteä, 3 hommaa -> 2/3 = 3.
	var t0: Array = h.tasks.duplicate()
	var d0: Array = h.done.duplicate()
	var a0: bool = h.active
	h.active = true
	var got := []
	h.tasks = ["a", "b", "c", "d"]
	for n in 5:
		h.done = h.tasks.slice(0, n)
		got.append(h.stars_now())
	h.tasks = ["a", "b", "c"]
	h.done = ["a", "b"]
	got.append(h.stars_now())
	h.tasks = t0
	h.done = d0
	h.active = a0
	_ok(got == [1, 2, 3, 4, 5, 3], "K5 tähdet tehtyjen osuudesta %s (odotus [1, 2, 3, 4, 5, 3])" % [got])
	h.reviews = _rev([3, 2])
	var p: String = main.quest_progress("hommat_3pv")
	_ok(p == "päivät 2/3, hyviä (≥ 3★) 1/2", "K6 laskuri '%s'" % p)
	_ok(not main.quest_flag("hommat_3pv"), "K5 quest_flag hommat_3pv 3/2: ei")
	h.reviews = _rev([3, 2, 1, 4])
	_ok(main.quest_flag("hommat_3pv"), "K5 quest_flag hommat_3pv 3/2/1/4: kyllä")
	h.reviews = []


## K3 ja K13: uudet vaiheet näkyvät vasta lipun ilta_esitelty jälkeen; kuisti ei estä lukua.
func _k3_k13() -> void:
	var q = Quests.new()
	var f := _flag(q, {"sauna_fixed": false})
	var firsts: Array = ["santtu"]
	var ennen := _luku2_rivit(q, firsts, f)
	var uudet := ["Ota kahvia", "Ota halko", "Istu kannolle", "Syö oma ruoka"]
	var nakyy := func(rivit: Array, alku: String) -> bool: return rivit.any(func(r): return String(r).begins_with(alku))
	for u in uudet:
		_ok(not nakyy.call(ennen, u), "K3 ennen esittelyä ei riviä '%s'" % u)
	_ok(nakyy.call(ennen, "Santtu näyttää paikat"), "K3 esittelyrivi näkyy auki (%s)" % [ennen])
	# Tehty ensikerta ennen lippua ei näy sekään.
	var ennen_tehty := _luku2_rivit(q, firsts + ["arki_kahvi"], f)
	_ok(not nakyy.call(ennen_tehty, "Ota kahvia"), "K3 tehty kahvi ei näy ennen lippua")
	q.tarina.aseta_lippu("ilta_esitelty")
	q.heard["hommat"] = true  # hommavihje kuultu Santulta
	var jalkeen := _luku2_rivit(q, firsts, f)
	for u in uudet:
		_ok(nakyy.call(jalkeen, u), "K3 esittelyn jälkeen rivi '%s'" % u)
	var hr: Array = jalkeen.filter(func(r): return String(r).begins_with("Tee Santun"))
	_ok(not hr.is_empty() and "päivät 0/3" in hr[0], "K6 hommarivi laskurilla: %s" % [hr])
	# Avoimet vaiheet: hommat ennen saunaa (ei_esta), kun hommavihje on auki.
	var os: Array = q.open_steps(firsts, f).map(func(a): return a[1].id)
	_ok(os.find("hommat") >= 0 and os.find("hommat") < os.find("sauna"), "K3 open_steps järjestys %s" % [os])
	var a: Array = q.active_step(firsts, f)
	_ok(not a.is_empty() and a[1].id == "sauna", "aktiivinen vaihe esittelyn jälkeen: %s" % [a[1].id if not a.is_empty() else "-"])
	# K13: kaikki pakolliset tehty, kuisti ei -> luku tehty; ilman yhtä ensikertaa ei.
	var kaikki: Array = ["santtu", "arki_kahvi", "arki_halko", "arki_kalja", "savusauna_loylyt"]
	var f13 := _flag(q, {"sauna_fixed": true, "hommat_3pv": true})
	var ch: Dictionary = Quests.CHAPTERS[0]
	_ok(q.luku_tehty(ch, kaikki, f13), "K13 luku2 tehty ilman kuistia")
	_ok(not q.luku_tehty(ch, kaikki.filter(func(x): return x != "arki_halko"), f13), "K13 ilman halkoa luku2 kesken")
	_ok(not q.luku_tehty(ch, kaikki, _flag(q, {"sauna_fixed": true, "hommat_3pv": false})), "K13 ilman hommapäiviä luku2 kesken")
	var a2: Array = q.active_step(kaikki, _flag(q, {"sauna_fixed": true, "hommat_3pv": false}))
	_ok(not a2.is_empty() and a2[1].id == "hommat", "K14 hommat kesken: aktiivinen hommat, ei Kaisua (%s)" % [a2[1].id if not a2.is_empty() else "-"])
	var a3: Array = q.active_step(kaikki, f13)
	_ok(not a3.is_empty() and a3[0].id == "luku7", "K14 luku2 tehty: Kaisua aukeaa (%s)" % [a3[0].id if not a3.is_empty() else "-"])
	_ok(q.mopo_avaimet_ehto(kaikki, f13) != "luvut" or not q.luku_tehty(Quests.CHAPTERS[1], kaikki, f13), "K13 mopo_avaimet_ehto: %s" % q.mopo_avaimet_ehto(kaikki, f13))


## K15: vanha tallennus siirretään kerran sync:ssä (lippu arki_161 puuttuu).
func _k15() -> void:
	# Vanha tehty luku: Santtu, homma, sauna korjattu ja löylyt.
	var q = Quests.new()
	q.tarina.aseta_lippu("arki_161", false)
	var firsts: Array = ["santtu", "homma_halot", "savusauna_loylyt"]
	var f := _flag(q, {"sauna_fixed": true})
	q.sync(firsts, f)
	_ok(q.tarina.lippu("arki_vanha") and q.tarina.lippu("hommat_ok") and q.tarina.lippu("loylyt_juttu") and q.tarina.lippu("ilta_esitelty"),
		"K15 vanha tehty: liput %s" % [q.tarina.liput.keys()])
	_ok(q.luku_tehty(Quests.CHAPTERS[0], firsts, f), "K15 vanha tehty luku pysyy tehtynä")
	var rivit := _luku2_rivit(q, firsts, f)
	_ok(rivit.size() == 4, "K15 vanha tehty: 4 riviä (%d: %s)" % [rivit.size(), rivit])
	# Vanha kesken: Santtu tavattu, ei hommia.
	var q2 = Quests.new()
	q2.tarina.aseta_lippu("arki_161", false)
	var f2 := _flag(q2, {"sauna_fixed": false})
	q2.sync(["santtu"], f2)
	_ok(q2.tarina.lippu("arki_vanha") and not q2.tarina.lippu("hommat_ok") and not q2.tarina.lippu("loylyt_juttu"),
		"K15 vanha kesken: liput %s" % [q2.tarina.liput.keys()])
	for id in ["esittely", "kahvi", "halko", "kalja"]:
		var st: Dictionary = Quests.CHAPTERS[0].steps.filter(func(s): return s.id == id)[0]
		_ok(Quests.check(st.done, ["santtu"], f2), "K15 vanha kesken: %s ei lukitse" % id)
	var r2 := _luku2_rivit(q2, ["santtu"], f2)
	_ok(not r2.any(func(r): return String(r).begins_with("Ota kahvia") or String(r).begins_with("Santtu näyttää")),
		"K15 vanha kesken: ei uusia rivejä (%s)" % [r2])
	# Uusi peli: ei siirtoa.
	var q3 = Quests.new()
	q3.sync(["santtu"], _flag(q3, {}))
	_ok(not q3.tarina.lippu("arki_vanha"), "K15 uusi peli: ei arki_vanha")


## K1, K2: esittely pelissä. Pelaaja 40 m päässä: Santtu kiertää kohteet aikarajoilla.
func _esittely() -> void:
	_tuore()
	var m = main.mokki
	var a = main.arki
	main.clock_min = 19.0 * 60.0
	m.santtu_go_home()
	_pos(Vector3(-1.5, 0, 46.0))  # rannan suuntaan 40 m
	await _odota(1.0)
	a.esittely_alku(0.5)
	_ok(a.esittely_kay(), "K1 esittely alkaa")
	var nahdyt: Array = []
	var t := 0.0
	var paikat: Array = []
	var tauko := 0.0  # muu välikohtaus tai tila (esittely odottaa sen ajan, ei lasketa rajaan)
	var tila0 := ""
	while a.esittely_kay() and t < 120.0 and tauko < 180.0:
		await _odota(0.25)
		var tila: String = "%s%s" % [main.state, " busy" if main.cutscene.busy else ""]
		if tila != tila0:
			print("TA esittelyn aikana tila '%s' (%.1f s, kohde %d)" % [tila, t, a.esittely])
			tila0 = tila
		if tila != "ulkona":
			tauko += 0.25
			continue
		t += 0.25
		main.clock_min = 19.0 * 60.0
		var b: String = m._bubble.text
		if fmod(t, 5.0) < 0.01:
			print("TA tila %.0f s: esittely %d perillä %.1f matka %.1f santtu %s out %s" % [t,
				a.esittely, a._perilla_t, a._matka_t, m.santtu.position, m.santtu_out()])
		if b != "" and (nahdyt.is_empty() or nahdyt[-1] != b):
			nahdyt.append(b)
			paikat.append(m.santtu.position)
	print("TA esittely %.1f s (tauko %.1f s), kuplat %s" % [t, tauko, nahdyt])
	var odotus: Array = ArkiRepliikit.ESITTELY
	var es: Array = nahdyt.filter(func(x): return x in odotus)
	_ok(es == odotus, "K1 kuplat järjestyksessä patja, sauna, huussi (%s)" % [es])
	for i in mini(es.size(), 3):
		var k: Vector3 = preload("res://scripts/arki.gd").KOHTEET[i][0]
		var p: Vector3 = paikat[nahdyt.find(es[i])]
		_ok(Vector2(p.x - k.x, p.z - k.z).length() < 0.6, "K1 kupla %d kohteella (%.2f m)" % [i, Vector2(p.x - k.x, p.z - k.z).length()])
	_ok(main.quests.tarina.lippu("ilta_esitelty"), "K2 lippu ilta_esitelty (%.0f s, raja 120 s)" % t)
	a.esittely_alku(0.0)
	_ok(not a.esittely_kay(), "K2 esittely ei toistu lipun jälkeen")
	# Sääntökuplan polku latauksen jälkeen: lippu on, joten ei aloita.
	_pos(Mokki.SANTTU_LOCAL + Vector3(0, 0, 2.0))
	main.quests.tarina.aseta_lippu("santtu_saanto")
	await _odota(1.0)
	_ok(not a.esittely_kay(), "K2 ei toistu latauksen jälkeen Santun luona")
	# Kesken ladattu (lippu santtu_saanto, ei ilta_esitelty): alkaa, kun pelaaja on Santun luona.
	main.quests.tarina.aseta_lippu("ilta_esitelty", false)
	m.santtu_go_home()
	var kt := 0.0
	while m.santtu_out() and kt < 30.0:  # Santtu kannolle, pelaaja hänen vieressään
		await _odota(0.25)
		kt += 0.25
	await _odota(1.0)
	_ok(a.esittely_kay(), "K1 esittely jatkuu latauksen jälkeen Santun luona")
	a.esittely = -1
	main.quests.tarina.aseta_lippu("ilta_esitelty")
	m.santtu_go_home()


## K4: kahvi, halko ja kalja kannolla kirjataan vain lipun jälkeen.
func _k4() -> void:
	var t = main.tilat
	var q = main.quests.tarina
	t.firsts = t.firsts.filter(func(x): return not x in ["arki_kahvi", "arki_halko", "arki_kalja"])
	q.aseta_lippu("ilta_esitelty", false)
	main._on_mokki_acted("kahvi")
	_ok(not "arki_kahvi" in t.firsts, "K4 kahvi ennen esittelyä ei kirjaa")
	q.aseta_lippu("ilta_esitelty")
	main._on_mokki_acted("kahvi")
	_ok("arki_kahvi" in t.firsts, "K4 kahvi kirjaa arki_kahvi")
	main._set_carry("")
	main._hommat_logic(true, func(l: Vector3, _r: float) -> bool: return l == Mokki.HALKO_LOCAL)
	_ok("arki_halko" in t.firsts and main._carry == "halot", "K4 halko pinosta kirjaa arki_halko (kanto %s)" % main._carry)
	main._set_carry("")
	# Kanto: vihje, istuminen kalja kädessä ja nousu.
	_pos(Mokki.GUEST_LOCAL + Vector3(0, 0, -0.6))
	await _odota(0.3)
	main.beers = 2
	var near := func(l: Vector3, r: float) -> bool:
		var lp: Vector3 = main.mokki.to_local(main.player.global_position)
		return Vector2(lp.x - l.x, lp.z - l.z).length() < r
	main._hint.text = ""
	_ok(main.arki.kanto(false, near) and "Istu kannolle" in main._hint.text, "K4 kannon vihje '%s'" % main._hint.text)
	main.arki.kanto(true, near)
	await _odota(0.5)
	var w = main.walker_out
	_ok(main.arki.istuu and w.seated and main.beers == 1, "K4 istuu kannolla, kalja auki (oluita %d)" % main.beers)
	_ok("arki_kalja" in t.firsts, "K4 kalja kannolla kirjaa arki_kalja")
	var root: Vector3 = main.mokki.to_global(main.mokki.guest_seat())
	var bodyp: Vector3 = w._body.global_position
	_ok(bodyp.distance_to(root) < 0.05, "K4 hahmon juuri kannolla (%.3f m)" % bodyp.distance_to(root))
	var etu: Vector3 = -w.global_transform.basis.z
	var nuotiolle: Vector3 = (main.mokki.to_global(Mokki.kanto_etu(Mokki.GUEST_LOCAL)) - main.mokki.to_global(Vector3.ZERO)).normalized()
	_ok(etu.dot(nuotiolle) > 0.95, "K4 kasvot nuotiolle (%.2f)" % etu.dot(nuotiolle))
	var setu: Vector3 = -main.mokki.santtu.global_transform.basis.z
	var snuotiolle: Vector3 = (main.mokki.to_global(Mokki.kanto_etu(Mokki.SANTTU_LOCAL)) - main.mokki.to_global(Vector3.ZERO)).normalized()
	_ok(not main.mokki.santtu.current().begins_with("Sitting") or setu.dot(snuotiolle) > 0.95, "K4 Santtu kasvot nuotiolle (%.2f)" % setu.dot(snuotiolle))
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok("Nouse" in main._hint.text, "K4 istuessa vihje '%s'" % main._hint.text)
	main.arki.kanto(true, near)
	await _odota(0.3)
	_ok(not main.arki.istuu and not w.seated, "K4 nousi kannolta")
	# Automaattinen nousu tilan vaihtuessa.
	main.arki.istu(false)
	main.state = "cutscene"
	main.arki.tick(0.016)
	main.state = "ulkona"
	_ok(not main.arki.istuu and not w.seated, "K4 nousee tilan vaihtuessa")
	# V-231: ilman kaljaa Santtu tarjoaa ensimmäisen, vain kerran; Santun ollessa poissa vihje kauppa-autosta.
	var sv: bool = main.mokki.santtu.visible
	var pu: Node = main.mokki.puuhat
	var pm := pu.process_mode
	pu.process_mode = Node.PROCESS_MODE_DISABLED  # puuhastelu ei vie Santtua kannolta kesken tarkistuksen
	main.mokki.santtu.visible = true
	main.mokki.santtu_go_home()
	var st := 0.0
	while main.mokki.santtu_out() and st < 30.0:
		await _odota(0.25)
		st += 0.25
	t.firsts.erase("arki_kalja")
	main.beers = 0
	_pos(Mokki.GUEST_LOCAL + Vector3(0, 0, -0.6))
	await _odota(0.3)
	main._hint.text = ""
	_ok(main.arki.kanto(false, near) and "Santtu tarjoaa" in main._hint.text,
		"V-231 Santtu tarjoaa kaljan kannolla ('%s', Santtu %.1f m kannosta)" % [main._hint.text,
		main.arki._xz(main.mokki.santtu.position, Mokki.GUEST_LOCAL)])
	main.arki.kanto(true, near)
	await _odota(0.5)
	_ok(main.arki.istuu and "arki_kalja" in t.firsts and main.beers == 0,
		"V-231 Santun kalja kannolla kirjaa arki_kalja (istuu %s, oluita %d)" % [main.arki.istuu, main.beers])
	main.arki.nouse()
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok(not "Santtu tarjoaa" in main._hint.text, "V-231 tarjous vain kerran ('%s')" % main._hint.text)
	t.firsts.erase("arki_kalja")
	main.mokki.santtu.visible = false
	main._hint.text = ""
	main.arki.kanto(false, near)
	_ok("kauppa-auto" in main._hint.text, "V-231 Santtu poissa: vihje kauppa-autosta ('%s')" % main._hint.text)
	main.mokki.santtu.visible = sv
	pu.process_mode = pm
	if not "arki_kalja" in t.firsts:
		t.firsts.append("arki_kalja")


## K11: kuistin ilta. Aamulla syöty ei kuluta lippua, illalla laukeaa kerran, Santun kala ei ole oma.
func _k11() -> void:
	var a = main.arki
	var q = main.quests.tarina
	q.aseta_lippu("ilta_kuisti", false)
	_pos(Vector3(0, 0, 8.0))
	main.mokki.santtu_go_home()
	await _odota(0.5)
	main.clock_min = 10.0 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not q.lippu("ilta_kuisti") and not main.cutscene.busy and a.oma_kala == 0, "K11 aamun kala ei laukaise (oma %d)" % a.oma_kala)
	main.clock_min = 19.0 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 0
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not q.lippu("ilta_kuisti") and not main.cutscene.busy, "K11 Santun antama kala ei laukaise")
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	_ok(q.lippu("ilta_kuisti"), "K11 illan oma kala asettaa lipun")
	var t := 0.0
	while not main.cutscene.busy and t < 5.0:
		await _odota(0.1)
		t += 0.1
	_ok(main.cutscene.busy, "K11 kuistin välikohtaus alkaa (%.1f s)" % t)
	print("TA K11 tila: state %s at_mokki %s kuisti_t %.1f" % [main.state, main._at_mokki(), a._kuisti_t])
	var vapaa := await _odota_ulkona(90.0)
	_ok(vapaa and main.player.controls_enabled, "K11 välikohtaus päättyy pihalle (tila %s)" % main.state)
	main.clock_min = 19.5 * 60.0
	main.food["savukala"] = 1
	a.oma_kala = 1
	main._on_eat("savukala")
	await _odota(1.5)
	_ok(not main.cutscene.busy, "K11 toinen oma kala ei toista")
	q.aseta_lippu("ilta_kuisti", false)
	a.syoty("makkara")
	_ok(q.lippu("ilta_kuisti"), "K11 makkara illalla laukaisee myös")
	await _odota(1.5)
	await _odota_ulkona(90.0)


## K8: löylyjuttu ensimmäisillä korjatun savusaunan löylyillä, ei toisilla.
func _k8() -> void:
	var t = main.tilat
	var q = main.quests.tarina
	main.mokki.sauna_fixed = true
	t.firsts = t.firsts.filter(func(x): return x != "savusauna_loylyt")
	q.aseta_lippu("loylyt_juttu", false)
	var r1 := await _sauna()
	var odotus: Array = ArkiRepliikit.LOYLY_JUTTU.map(func(l): return l[1])
	var nahty: Array = odotus.filter(func(x): return r1.any(func(s): return x in s))
	_ok(nahty == odotus, "K8 ensimmäiset löylyt: repliikit järjestyksessä (%d/%d)" % [nahty.size(), odotus.size()])
	var viim: String = r1.filter(func(s): return odotus.any(func(x): return x in s)).back() if not nahty.is_empty() else ""
	_ok("Ei se peli sitä tehny. Kyllä sää sen tiiät." in viim, "K8 viimeinen repliikki '%s'" % viim)
	_ok(q.lippu("loylyt_juttu") and "savusauna_loylyt" in t.firsts, "K8 lippu loylyt_juttu ja ensikerta")
	var r2 := await _sauna()
	_ok(not r2.any(func(s): return odotus.any(func(x): return x in s)), "K8 toiset löylyt: ei juttua (%s)" % [r2])


## Ajaa pihan savusaunan löylyt ja palauttaa tekstitykset (_sub) järjestyksessä.
func _sauna() -> Array:
	await _odota_ulkona(30.0)
	# V-239 a: löylyt saunan sisältä: katto piiloon pelaajan ollessa sisällä, välianimaatiossa näkyvissä.
	var wo: Node3D = main.walker_out
	var w0: Vector3 = wo.global_position
	wo.global_position = main.mokki._sauna_body.global_position + Vector3(0, 0.4, 0)
	await _odota(0.3)
	var leikattu: bool = main.mokki._sauna_cut
	main._sauna_cutscene()
	var subs: Array = []
	var t := 0.0
	await _odota(0.2)
	var katto: bool = main.cutscene.busy and main.mokki._sauna_roof.all(func(m: MeshInstance3D) -> bool: return m.visible)
	_ok(leikattu and katto, "K10b savusaunan katto välianimaatiossa (sisällä leikattu %s, välianimaatiossa näkyvissä %s) (V-239 a)" % [leikattu, katto])
	wo.global_position = w0
	while main.cutscene.busy and t < 120.0:
		var s: String = main.cutscene._sub.text
		if s != "" and (subs.is_empty() or subs[-1] != s):
			subs.append(s)
		await _odota(0.1)
		t += 0.1
	_ok(not main.cutscene.busy and main.state == "ulkona", "K10 löylyt päättyvät pihalle (%.0f s, tila %s)" % [t, main.state])
	return subs


## K7: häätö näytöksessä 1 (latoon). Aiemmat arvostelut säilyvät, häätö kirjaa päivälle 1★ ja laskuri jatkaa niistä.
func _k7() -> void:
	await _odota_ulkona(30.0)
	_tuore()
	var h = main.hommat
	var day0: int = main.day
	h.reviews = [{"day": day0 - 2, "stars": 4, "text": ""}, {"day": day0 - 1, "stars": 3, "text": ""}]
	_ok(main.quest_progress("hommat_3pv") == "päivät 2/3, hyviä (≥ 3★) 2/2", "K7 ennen häätöä '%s'" % main.quest_progress("hommat_3pv"))
	main._today.clear()
	h.active = true
	h.tasks = ["nurmi"]
	h.done = []
	main._hommat_evict()
	await _odota(3.0)
	await _odota_ulkona(20.0)
	await _odota(0.5)
	var rv: Array = h.reviews.map(func(r): return [int(r.day), int(r.stars)])
	print("TA K7: päivä %d -> %d, arvostelut %s, laskuri '%s', tila %s" % [day0, main.day, rv, main.quest_progress("hommat_3pv"), main.state])
	_ok(main.day == day0 + 1, "K7 häätö vaihtoi päivän (+%d)" % (main.day - day0))
	_ok(rv.size() == 3 and rv[0] == [day0 - 2, 4] and rv[1] == [day0 - 1, 3] and rv[2] == [day0, 1],
		"K7 arvostelut säilyvät ja häätöpäivä 1★: %s" % [rv])
	_ok(main.quest_progress("hommat_3pv") == "päivät 3/3, hyviä (≥ 3★) 2/2", "K7 laskuri häädön jälkeen '%s'" % main.quest_progress("hommat_3pv"))
	_ok(main.quest_flag("hommat_3pv"), "K7 hommat_3pv täyttyy häätöpäivän kanssa (3 päivää, 2 hyvää)")
	var cfg := ConfigFile.new()
	main._save_game()
	var tal: Array = cfg.get_value("mokki", "arvostelut", []) if cfg.load(main.SAVE_PATH) == OK else []
	_ok(tal.size() == 3, "K7 tallennuksessa %d arvostelua" % tal.size())
