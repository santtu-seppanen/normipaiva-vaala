extends Node
## Vinkkinappi (quests.gd seuraava_vinkki) ja niiton helpotus: neljäsosa yhdestä heinäpellosta kuittaa niiton, ja
## karhous, paalaus ja latoon vienti valmistuvat pelkällä niitetyllä heinällä. Ajo:
##   tools/testit/aja.sh --headless scene vinkki

var main
var vikoja := 0
var shot_dir := ""


func _ok(cond: bool, t: String) -> void:
	if not cond:
		vikoja += 1
	print(("VI OK " if cond else "TESTI VIKA ") + t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Työstää pellon kaistoittain, kunnes työ on maksettu. Palauttaa työstettyjen kaistojen määrän.
func _tyosta(k, pe, op: String, hw: float) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in pe.poly:
		lo = lo.min(p)
		hi = hi.max(p)
	k.tila.book(pe.index)[op] = true  # pelissä koneen työ merkitsee tämän (kaisua.gd)
	var x := lo.x + hw
	while x < hi.x + hw:
		var z := lo.y
		while z < hi.y:
			pe.work(op, Vector2(x, z), Vector2(0, 1), hw, 0.6)
			z += 1.0
		pe.recount()
		k._check_jobs()
		if k.tila.is_paid(pe.index, op):
			return
		x += hw * 1.6


func run() -> void:
	await _frames(30)
	var q = main.quests
	var f: Callable = main.quest_flag
	var v: String = q.seuraava_vinkki(main.tilat.firsts, f)
	print("VI alku: " + v)
	_ok(v != "" and not v.begins_with("Päätarinassa"), "alussa on vinkki")
	main.mokki.ensure_built()
	var tw := 0
	while (main.mokki.kaisua == null or not main.mokki.kaisua.built) and tw < 3000:
		await get_tree().process_frame
		tw += 1
	if DisplayServer.get_name() != "headless":  # kuva: vinkki, näppäinrivi ja (--touch) Vinkki-nappi
		var w := 0
		while (main.cutscene.busy or main.state != "ulkona") and w < 900:
			await get_tree().process_frame
			w += 1
		main.mokki.ensure_built()
		main._testi_hud = true
		main._hud.visible = true
		var m = main.mokki
		main.walker_out.global_position = m.to_global(Vector3(0, m.h(0.0, 6.0) + 0.4, 6.0))
		main.walker_out.activate_camera()
		for i in 400:
			await get_tree().process_frame
		Input.action_press("advice")
		await _frames(2)
		Input.action_release("advice")
		await _frames(30)
		_ok(main._msg.text.begins_with("Vinkki: "), "näppäin näyttää vinkin: " + main._msg.text)
		await load("res://tools/testit/ruutu.gd").kuva(main, shot_dir + "/vinkki.png")
	var k = main.mokki.kaisua
	main._farm_logic(k)  # signaalit kytketään ensimmäisellä vuorolla
	var pe = null
	for p in k.pellot:
		if p.field_name() == "Kotipelto":
			pe = p
	pe.recount()
	k._check_jobs()
	_tyosta(k, pe, "niitto", 1.2)
	var niitetty: float = pe.share([4])
	_ok(k.tila.is_paid(pe.index, "niitto") and niitetty > 0.2 and niitetty < 0.35, "niitto kuittautui, niitetty %d %%" % roundi(niitetty * 100.0))
	for i in 8:  # karhotin kokoaa karholle: useampi kierros eri kohdista
		if k.tila.is_paid(pe.index, "karhous"):
			break
		_tyosta(k, pe, "karhous", 1.5 + 0.2 * i)
	_ok(k.tila.is_paid(pe.index, "karhous"), "karhous kuittautui")
	for i in 6:
		if k.tila.is_paid(pe.index, "paalaus"):
			break
		k.tila.book(pe.index).paalaus = true
		var lo: Vector2 = pe.poly[0]
		var hi := lo
		for p: Vector2 in pe.poly:
			lo = lo.min(p)
			hi = hi.max(p)
		var x := lo.x
		while x < hi.x:
			var z := lo.y
			while z < hi.y:
				k.tila.baler_hay += pe.work("paalaus", Vector2(x, z), Vector2(0, 1), 0.6, 0.6).hay
				if k.tila.baler_hay >= k.tila.BALE_HAY:
					k.tila.baler_hay -= k.tila.BALE_HAY
					k._eject_bale(pe.index)
				z += 1.0
			x += 1.0
		pe.recount()
		k._check_jobs()
	_ok(k.tila.is_paid(pe.index, "paalaus"), "paalaus kuittautui")
	var paaleja: int = k._paaleja_ulkona(pe.index)
	_ok(paaleja >= 1, "paaleja %d" % paaleja)
	for b in k.tila.bales:
		b.lato = true
	k._check_jobs()
	_ok(k.tila.is_paid(pe.index, "latoon"), "latoon kuittautui")
	_ok(k._order_possible(), "Raijan tilaus onnistuu näillä paaleilla")
	# Lisäpelto: toisen pellon niitosta lisäpalkka ja maine, talkoopellon työstä ei.
	_ok(k.tila.talkoopelto == pe.index, "talkoopelto on Kotipelto")
	for p in k.pellot:
		if p.field_name() == "Ojanvarsi":
			p.recount()
			var m0: float = main.maine
			var r0: float = k.tila.earned
			_tyosta(k, p, "niitto", 1.2)
			# Ojanvarsi on myös pimeän keikan pelto, mutta keikkaa ei ole otettu.
			var odotus: float = 30.0 * p.area / 10000.0 * 1.5
			_ok(is_equal_approx(main.maine - m0, 3.0) and is_equal_approx(k.tila.earned - r0, odotus),
				"lisäpelto: maine +%.0f, palkka %.2f (odotus %.2f)" % [main.maine - m0, k.tila.earned - r0, odotus])
	# Vinkit pääpolkua pitkin: jokainen pakollinen vaihe vuorollaan, lippu kerrallaan.
	for who: String in q.NEUVOT:
		_ok(q.CHAPTERS.any(func(c: Dictionary) -> bool: return c.get("steps", []).any(func(s: Dictionary) -> bool: return s.id == who)),
			"neuvolla on vaihe: " + who)
	var firsts: Array = []
	var flags := {}
	var flag := func(n: String) -> bool: return flags.has(n)
	q.tarina.naytos = 1
	q.heard.clear()
	for askel in 80:
		var rivi: String = q.seuraava_vinkki(firsts, flag)
		var a: Array = []
		for c in q.open_steps(firsts, flag):
			if not c[0].get("parallel", false) and not c[1].get("optional", false):
				a = c
				break
		if a.is_empty():
			print("VI loppu (näytös %d): %s" % [q.tarina.naytos, rivi])
			if q.tarina.naytos >= 3:
				break
			q.tarina.naytos += 1
			continue
		print("VI %s: %s" % [a[1].id, rivi])
		q.heard[a[1].id] = true
		var ehto: String = a[1].done.get_slice("|", 0)
		for osa in ehto.split("&"):
			if osa.begins_with("flag:"):
				flags[osa.trim_prefix("flag:")] = true
			else:
				firsts.append(osa.trim_prefix("firstp:").trim_prefix("first:"))
	print("VI valmis, vikoja %d" % vikoja)
