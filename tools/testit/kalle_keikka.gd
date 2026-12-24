extends Node
## Korpi-Kallen kantokeikka (#162, scripts/kalle_keikka.gd). Ajo: aja.sh scene kalle_keikka (logiikka ja kuvat).
## Tarkistaa: K1 tarjous Kallen valikossa (5 mk), K2 keikka alkaa (pino näkyy, tutkassa Ta), K3 kolme kuormaa pinosta
## pannulle oikeassa järjestyksessä (säkki, säkki, tynnyri; kantaessa hitaampi, tutkassa Pa), K4 maksu vasta
## viimeisestä: raha +5 ja harmaa +5, muut laskurit ennallaan, lippu kalle_keikka, ei luottamusta, K5 kerran päivässä,
## K6 Santtu haistaa savun: tarinarungon repliikki ja luottamus −2 kerran päivässä, K7 seuraava päivä: palkka 7 mk,
## näkösäde ja hajun kesto kasvavat, K8 Santtu näkee kantamisen: kovempi repliikki ja −2, K9 kuorma takaisin pinoon,
## K10 uinti pesee hajun, K11 tallennus ja lataus, K12 toinen maksu 7 mk (harmaa yhteensä 12), K13 kuorma ei mökkiin.
## Kuvat shot_dir-kansioon: pino tienvarressa, säkki ja tynnyri olalla (sivu ja edestä), Santun huomautus.

const Quests := preload("res://scripts/quests.gd")
const Mokki := preload("res://scripts/mokki.gd")
const KK := preload("res://scripts/kalle_keikka.gd")
const B := preload("res://scripts/build.gd")

var main
var shot_dir := ""
var vikoja := 0
var cam: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KK OK " + t)
	else:
		_vika(t)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _k():
	return main.kalle_keikka


func _t():
	return main.quests.tarina


func _lask(n: String) -> float:
	return float(_t().tie.get(n, 0.0))


func _pos(local: Vector3) -> void:
	var m = main.mokki
	main.walker_out.global_position = m.to_global(Vector3(local.x, Mokki.h(local.x, local.z) + 0.4, local.z))
	main.walker_out.velocity = Vector3.ZERO


func _pannu() -> Vector3:
	var s := Mokki.still_position()
	return Vector3(s.x, 0, s.y)


## Pannun ja mökin välissä 2,4 m pannusta (Kallen kyykky ja pannun törmäyslaatikot sivussa).
func _pannun_eteen() -> Vector3:
	var p := _pannu()
	var c := Vector3(Mokki.COTTAGE_LOCAL.x, 0, Mokki.COTTAGE_LOCAL.y)
	return p + (c - p).normalized() * 2.4 + (c - p).normalized().cross(Vector3.UP) * 0.8


## E painettuna pelaajan kohdalla (keikan tick kuten _kalle_logic).
func _e() -> bool:
	main._hint.text = ""
	return _k().tick(true)


func _optio(id: String) -> Dictionary:
	for o in main._talk_options("kalle"):
		if o.id == id:
			return o
	return {}


func _santtu_local() -> Vector3:
	return main.mokki.santtu.position


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	var m = main.mokki
	m.ensure_built()
	main.clock_min = 13.0 * 60.0
	# Tuore tarina (velkalähteet säilyvät) ja keikan tila; talteen palautusta varten.
	var q0 = main.quests
	main.quests = Quests.new()
	main.quests.tarina.lahteet = q0.tarina.lahteet
	var money0: float = main.money
	var k = _k()
	k.keikat = 0
	k.kesken = false
	k.toimitettu = 0
	k.tehty_paiva = -1
	k.haju_asti = -1.0
	k.huomattu = 0
	main._today.clear()
	main._set_carry("")
	_t().aseta("luottamus", 20.0)  # alle nollan ei näy
	m.santtu_go_home()
	await _frames(5)

	# K1: tarjous valikossa.
	_pos(_pannun_eteen())
	await _frames(3)
	var o1 := _optio("keikka")
	_ok(not o1.is_empty() and o1.enabled and String(o1.text).contains(main._eur(5.0) + " mk"), "K1 tarjous '%s' käytössä %s" % [o1.get("text", "-"), o1.get("enabled", false)])

	# K2: keikka alkaa Kallen puheesta.
	main._talk_open("kalle", main.kalle)
	main._talk_choose("keikka")
	var o_missa := _optio("keikka_missa")
	main._talk_box.close()
	await _frames(3)
	var merkit: Array = k.merkit()
	_ok(k.kesken and k.toimitettu == 0 and k.pino.visible and k.pinossa() == 3 and not o_missa.is_empty()
		and merkit.size() == 1 and merkit[0][2] == "Ta", "K2 keikka alkoi: kesken %s, pinossa %d, pino näkyy %s, merkki %s" % [
		k.kesken, k.pinossa(), k.pino.visible, merkit])

	if shot_dir != "":
		await _kuvat_pino()

	# K3 ja K4: kolme kuormaa.
	var m0: float = main.money
	var h0 := _lask("harmaa")
	var r0 := _lask("rehellinen")
	var d0 := _lask("huume")
	var l0: float = _t().arvo("luottamus")
	var jarjestys := []
	for i in KK.KUORMAT.size():
		_pos(KK.PINO_LOCAL + Vector3(0.6, 0, -0.6))
		await _frames(2)
		var otti := _e()
		jarjestys.append(main._carry)
		main._stat_effects()
		var hidas: float = main.walker_out.speed_mult
		var mk: Array = k.merkit()
		_ok(otti and main._carry == KK.KUORMAT[i] and k.pinossa() == 2 - i and mk.size() == 1 and mk[0][2] == "Pa",
			"K3 kuorma %d: kädessä %s, pinossa %d, merkki %s" % [i + 1, main._carry, k.pinossa(), mk])
		if i == 0:
			main._set_carry("")
			main._stat_effects()
			var vapaa: float = main.walker_out.speed_mult
			main._set_carry(KK.KUORMAT[0])
			_ok(absf(hidas - vapaa * KK.HIDASTUS) < 0.001, "K3 kantaessa hitaampi: %.2f vs ilman %.2f" % [hidas, vapaa])
			if shot_dir != "":
				await _kuvat_olalla("sakki")
		if i == 2 and shot_dir != "":
			await _kuvat_olalla("tynnyri")
		_pos(_pannun_eteen())
		await _frames(2)
		var ennen_maksua: float = main.money
		var laski := _e()
		_ok(laski and main._carry == "" and k.toimitettu == (i + 1) % 3 and k.haisee(),
			"K3 kuorma %d pannulla: toimitettu %d, haisee %s" % [i + 1, k.toimitettu, k.haisee()])
		if i < 2:
			_ok(main.money == ennen_maksua and _lask("harmaa") == h0, "K4 ei maksua ennen viimeistä (kuorma %d)" % (i + 1))
	_ok(jarjestys == KK.KUORMAT, "K3 järjestys %s" % [jarjestys])
	_ok(absf(main.money - m0 - 5.0) < 0.001 and absf(_lask("harmaa") - h0 - 5.0) < 0.001 and _lask("rehellinen") == r0
		and _lask("huume") == d0, "K4 maksu: raha %+.2f, harmaa %+.2f, rehellinen %+.2f, huume %+.2f" % [
		main.money - m0, _lask("harmaa") - h0, _lask("rehellinen") - r0, _lask("huume") - d0])
	_ok(k.keikat == 1 and not k.kesken and k.tehty_paiva == main.day and _t().lippu("kalle_keikka") and not k.pino.visible
		and k.merkit().is_empty(), "K4 keikka tehty: keikat %d, lippu %s, pino piilossa %s" % [k.keikat, _t().lippu("kalle_keikka"), not k.pino.visible])
	_ok(_t().arvo("luottamus") == l0, "K4 maksu ei muuta luottamusta (%.0f)" % _t().arvo("luottamus"))

	# K5: kerran päivässä.
	var o5 := _optio("keikka")
	_ok(not o5.is_empty() and not o5.enabled and o5.reason == "tänään tehty", "K5 toinen keikka samana päivänä: %s, '%s'" % [o5.get("enabled"), o5.get("reason")])

	# K6: Santtu haistaa savun (pelin oma ruutusilmukka, ei suoraa kutsua).
	m.santtu_go_home()
	await _frames(3)
	var sl := _santtu_local()
	var l6: float = _t().arvo("luottamus")
	_pos(sl + Vector3(1.6, 0, 1.6))
	await _frames(6)
	var kupla: String = m._bubble.text
	_ok(_t().arvo("luottamus") == l6 - 2.0 and kupla == KK.SANTTU_HUOMAA[0][0] and k.huomattu == 1,
		"K6 Santtu haistoi: luottamus %.0f -> %.0f, kupla '%s'" % [l6, _t().arvo("luottamus"), kupla])
	if shot_dir != "":
		await _kuva_santtu("santtu_haistaa", sl)
	_pos(sl + Vector3(30.0, 0, 30.0))
	await _frames(3)
	_pos(sl + Vector3(1.6, 0, 1.6))
	await _frames(6)
	_ok(_t().arvo("luottamus") == l6 - 2.0 and k.huomattu == 1, "K6 sama päivä uudelleen: ei muutosta (%.0f)" % _t().arvo("luottamus"))

	# K7: seuraava päivä (päivän kertarajat nollaan, keikka eilen).
	_pos(_pannun_eteen())
	main._today.clear()
	k.tehty_paiva = main.day - 1
	k.haju_asti = -1.0
	var o7 := _optio("keikka")
	_ok(not o7.is_empty() and o7.enabled and String(o7.text).contains(main._eur(7.0) + " mk") and k.palkka() == 7.0
		and k.nako_r() > KK.NAKO_R and k.haju_kesto() > KK.HAJU_MIN,
		"K7 uusi päivä: '%s', näkösäde %.0f m (alku %.0f), haju %.0f min (alku %.0f)" % [o7.get("text", "-"), k.nako_r(), KK.NAKO_R, k.haju_kesto(), KK.HAJU_MIN])
	main._talk_open("kalle", main.kalle)
	main._talk_choose("keikka")
	main._talk_box.close()
	await _frames(2)

	# K9: kuorma takaisin pinoon.
	_pos(KK.PINO_LOCAL + Vector3(0.6, 0, -0.6))
	await _frames(2)
	_e()
	var p_ota: int = k.pinossa()
	_e()
	_ok(p_ota == 2 and main._carry == "" and k.pinossa() == 3, "K9 takaisin pinoon: %d -> %d, kädessä '%s'" % [p_ota, k.pinossa(), main._carry])

	# K8: Santtu näkee kantamisen näkösäteen sisällä (haju ei ole päällä).
	_e()
	m.santtu_go_home()
	await _frames(3)
	sl = _santtu_local()
	var l8: float = _t().arvo("luottamus")
	var r8: float = k.nako_r() - 4.0
	_pos(sl + Vector3(r8 * 0.7071, 0, r8 * 0.7071))
	await _frames(6)
	kupla = m._bubble.text
	_ok(not k.haisee() and _t().arvo("luottamus") == l8 - 2.0 and kupla == KK.SANTTU_HUOMAA[1][1] and k.huomattu == 2,
		"K8 Santtu näki %.0f m päästä: luottamus %.0f -> %.0f, kupla '%s'" % [r8, l8, _t().arvo("luottamus"), kupla])
	if shot_dir != "":
		await _kuva_santtu("santtu_nakee", sl)

	# K12: toinen keikka loppuun (tämä kuorma ja loput).
	var m12: float = main.money
	var h12 := _lask("harmaa")
	for i in KK.KUORMAT.size():
		if main._carry == "":
			_pos(KK.PINO_LOCAL + Vector3(0.6, 0, -0.6))
			await _frames(2)
			_e()
		_pos(_pannun_eteen())
		await _frames(2)
		_e()
	_ok(absf(main.money - m12 - 7.0) < 0.001 and absf(_lask("harmaa") - h12 - 7.0) < 0.001 and k.keikat == 2
		and absf(_lask("harmaa") - h0 - 12.0) < 0.001, "K12 toinen maksu: raha %+.2f, harmaa yhteensä %+.2f, keikat %d" % [
		main.money - m12, _lask("harmaa") - h0, k.keikat])

	# K10: uinti pesee hajun.
	var haisi: bool = k.haisee()
	k.pese("uinti")
	_ok(haisi and not k.haisee(), "K10 uinti: haisi %s, nyt %s" % [haisi, k.haisee()])

	# K11: tallennus ja lataus (kesken oleva keikka säilyy).
	k.kesken = true
	k.toimitettu = 1
	k.haju_asti = k.nyt() + 30.0
	var cfg := ConfigFile.new()
	k.save_to(cfg)
	var k2 = KK.new()
	k2.game = main
	k2.load_from(cfg)
	_ok(k2.keikat == 2 and k2.kesken and k2.toimitettu == 1 and k2.tehty_paiva == k.tehty_paiva and k2.huomattu == 2
		and absf(k2.haju_asti - k.haju_asti) < 0.01, "K11 lataus: keikat %d, kesken %s, toimitettu %d, huomattu %d" % [
		k2.keikat, k2.kesken, k2.toimitettu, k2.huomattu])
	var vanha := ConfigFile.new()
	k2.load_from(vanha)
	_ok(k2.keikat == 0 and not k2.kesken and k2.tehty_paiva == -1 and not k2.haisee(), "K11 vanha tallennus ilman osiota: oletukset")

	# K14 (V-226 d): Kallen ja Santun kuplilla on näkyvyysetäisyys, joten kaukainen kupla ei näy puiden läpi.
	var kuplat := 0
	var rajatta := 0
	for kl: Node in main.find_children("*", "Label3D", true, false):
		if kl.get_script() == preload("res://scripts/bubble.gd") and kl.guard \
				and not (main.mokki.kaisua != null and kl == main.mokki.kaisua._bubble):  # isäntä huutaa pellon yli: tarkoituksella ilman rajaa
			kuplat += 1
			if absf((kl as Label3D).visibility_range_end - B.BUBBLE_RANGE) > 0.01:
				rajatta += 1
	_ok(kuplat > 0 and rajatta == 0, "K14 kuplien näkyvyysetäisyys %.0f m: kuplia %d, ilman rajaa %d" % [B.BUBBLE_RANGE, kuplat, rajatta])

	# K13: kuorman kanssa ei mennä mökkiin (V-226): ovella vihje, E ei avaa ovea (lopussa: Santun näkö ei sotke muita).
	main._set_carry(KK.KUORMAT[0])
	_pos(Mokki.DOOR_LOCAL + Vector3(0, 0, 0.6))
	await _frames(3)
	Input.action_press("interact")
	await _frames(2)
	Input.action_release("interact")
	await _frames(2)
	_ok(main.state != "in_mokki" and String(main._hint.text).begins_with("Kuorma olalla"),
		"K13 kuorma %s ovella: tila %s, vihje '%s'" % [main._carry, main.state, main._hint.text])

	# Palautus.
	k.kesken = false
	k.toimitettu = 0
	k.keikat = 0
	k.tehty_paiva = -1
	k.haju_asti = -1.0
	k.huomattu = 0
	k._paivita_pino()
	main._set_carry("")
	main.money = money0
	main.quests = q0
	print("KK tulos: %d vikaa" % vikoja if vikoja > 0 else "KK tulos: kaikki kunnossa")


# --- Kuvat -----------------------------------------------------------------------------------

func _kamera() -> void:
	if cam != null:
		return
	DirAccess.make_dir_recursive_absolute(shot_dir)
	cam = Camera3D.new()
	main.add_child(cam)
	cam.fov = 50.0


func _shot(nimi: String, from_local: Vector3, at_local: Vector3) -> void:
	_kamera()
	var m = main.mokki
	var prev := get_viewport().get_camera_3d()
	cam.current = true
	cam.look_at_from_position(m.to_global(from_local), m.to_global(at_local), Vector3.UP)
	await _frames(4)
	await load("res://tools/testit/ruutu.gd").kuva(self, shot_dir.path_join(nimi + ".png"))
	print("kuva ", nimi)
	if prev != null:
		prev.current = true


func _maa(l: Vector3, dy: float) -> Vector3:
	return Vector3(l.x, Mokki.h(l.x, l.z) + dy, l.z)


func _kuvat_pino() -> void:
	var p := KK.PINO_LOCAL
	_pos(p + Vector3(-12.0, 0, -6.0))  # pelaaja pois kuvasta
	await _frames(6)
	await _shot("pino_tielta", _maa(p + Vector3(-1.0, 0, -5.0), 1.7), _maa(p, 0.3))
	await _shot("pino_lahelta", _maa(p + Vector3(1.2, 0, -1.8), 1.2), _maa(p, 0.25))


## Pelaaja seisoo pinon vieressä kuorma olalla: kuvat sivulta, edestä ja takaviistosta.
func _kuvat_olalla(nimi: String) -> void:
	var w = main.walker_out
	var m = main.mokki
	var p := KK.PINO_LOCAL + Vector3(-3.0, 0, -2.0)  # tien penkalla, puut sivussa
	_pos(p)
	await _frames(10)
	var etu: Vector3 = m.to_local(w.global_position - w.global_basis.z) - m.to_local(w.global_position)
	etu.y = 0.0
	etu = etu.normalized()
	var oik := etu.cross(Vector3.UP)
	var c: Vector3 = m.to_local(w.global_position)
	var korkeus: float = c.y + 1.3
	await _shot(nimi + "_olalla_sivu", Vector3(c.x, korkeus, c.z) + oik * 2.4, Vector3(c.x, korkeus, c.z))
	await _shot(nimi + "_olalla_edesta", Vector3(c.x, korkeus + 0.1, c.z) + etu * 2.6, Vector3(c.x, korkeus, c.z))
	await _shot(nimi + "_olalla_takaa", Vector3(c.x, korkeus + 0.4, c.z) - etu * 2.2 + oik * 1.2, Vector3(c.x, korkeus, c.z))


func _kuva_santtu(nimi: String, sl: Vector3) -> void:
	var m = main.mokki
	var w: Vector3 = m.to_local(main.walker_out.global_position)
	var mid: Vector3 = (sl + w) * 0.5
	var sivu: Vector3 = (w - sl).cross(Vector3.UP).normalized()
	var etaisyys: float = maxf(4.0, (w - sl).length() * 0.9)
	await _shot(nimi, Vector3(mid.x, mid.y + 2.2, mid.z) + sivu * etaisyys, Vector3(mid.x, mid.y + 1.0, mid.z))
