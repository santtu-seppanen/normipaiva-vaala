extends Node
## Neittävä Golf pelin läpi (rikos/porukka_golf.gd, docs/tarinarunko.md "Laavun porukka", vaihe 2): Joni ja Esa päivällä Kotipellolla,
## isännän niittokone, pallojen keruu, kesanto, kahvipurkit, talkookohtaus, rata, klubitalo, kierros, harjoituslyönnit ja tallennus.
## Ajo: tools/testit/aja.sh scene porukka_golf [--osa=pelto|kohtaus|kentta]. Kuvat --shot-kansioon.

const Asento := preload("res://tools/testit/asento.gd")
const Mokki := preload("res://scripts/mokki.gd")
const Rata := preload("res://scripts/golf_rata.gd")
const Quests := preload("res://scripts/quests.gd")

var main: Node
var shot_dir := ""
var _viat := 0
var _p: Object
var _cam: Camera3D


func _ok(ehto: bool, mika: String) -> void:
	print(("PG OK " if ehto else "TESTI VIKA ") + mika)
	if not ehto:
		_viat += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## 3D piirretään vain kuviin: ohjelmistopiirrolla mökin maiseman ruutu kestää sekunteja.
func _kuva(nimi: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: ruutu piirretään vain kuvaan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _ruudut(3)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	RenderingServer.render_loop_enabled = piirto


## Kuva omalla kameralla mökin kehyksestä.
func _kuvaa(nimi: String, silma: Vector3, katse: Vector3, fov := 50.0) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		add_child(_cam)
	var vanha := get_viewport().get_camera_3d()
	_cam.fov = fov
	_cam.global_position = main.mokki.to_global(silma)
	_cam.look_at(main.mokki.to_global(katse), Vector3.UP)
	_cam.current = true
	main._hud.visible = false
	await _kuva(nimi)
	main._hud.visible = true
	if vanha != null:
		vanha.current = true


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if ehto.call():
			return true
		await get_tree().process_frame
	return false


func _pos(p: Vector2) -> void:
	main.walker_out.global_position = main.mokki.to_global(Vector3(p.x, Mokki.h(p.x, p.y) + 0.4, p.y))
	main.walker_out.velocity = Vector3.ZERO


func _luku() -> Dictionary:
	for c: Dictionary in main.quests.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day).chapters:
		if c.title == "Laavun porukka":
			return c
	return {}


func _optio(id: String) -> Dictionary:
	for o: Dictionary in main._talk_options():
		if o.id == id:
			return o
	return {}


## Puhu ja valitse; palauttaa vastauksen.
func _valitse(who: String, node: Node3D, id: String) -> bool:
	main._talk_open(who, node)
	var o := _optio(id)
	if o.is_empty() or not o.enabled:
		main._talk_box.close()
		return false
	main._talk_choose(id)
	return true


func _maa(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, Mokki.mesh_h(p.x, p.y) + y, p.y)


func run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	await _odota(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 60.0)
	main.mokki.ensure_built()
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	_p = main.rikos_osa("porukka_golf")
	var t: Object = main.quests.tarina
	main.day = 9
	main.clock_min = 11.0 * 60.0
	_ok(not _p.auki() and not _p.tick_mokki(), "ennen laavun porukkaa golfia ei ole")
	t.nosta_naytos(2)
	for l: String in ["tynnyrisauna_tehty", "porukka_savu", "porukka_tavattu", "porukka_loyly"]:
		t.aseta_lippu(l)
	main.quests.done_day["t_loylyt"] = 6
	_ok(_p.auki() and _p.paivalla(), "löylykisan jälkeen pojat ovat päivällä pellolla")
	if osa in ["", "pelto"]:
		await _pelto()
	else:
		for l: String in ["golf_haave", "golf_isanta", "golf_pallot", "golf_kesanto", "golf_purkit"]:
			t.aseta_lippu(l)
	if osa in ["", "kohtaus"]:
		await _kohtaus()
	else:
		t.aseta_lippu("golf_rata")
	if osa in ["", "kentta"]:
		await _kentta()
	_tallennus()
	get_viewport().disable_3d = false
	print("PORUKKA_GOLF %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])


func _pelto() -> void:
	var t: Object = main.quests.tarina
	_pos(Vector2(0, 40))
	await _odota(func() -> bool: return _p.paikat != null, 6.0)
	_ok(_p.paikat != null, "päiväpaikat syntyvät, kun pelaaja on näkymän ulkopuolella")
	if _p.paikat == null:
		_p.luo_paikat("pelto")
	await _ruudut(12)
	var j: Vector3 = _p.paikat.joni.position
	var e: Vector3 = _p.paikat.esa.position
	print("PG Joni %s Esa %s" % [j, e])
	_pos(Vector2(j.x + 3.0, j.z + 1.0))
	await _ruudut(6)
	_ok(main._talk_prompt.visible, "puhevihje Jonin luona")
	for vaihe: Array in [["tahtays", 0.5], ["ylos", 2.95], ["osuma", 3.3], ["loppu", 5.2]]:
		_p.paikat._t = vaihe[1]
		_p.paikat.set_process(false)
		_p.paikat._lyonti(0.0)
		_p.paikat.joni.refresh_pose()
		await _ruudut(3)
		await _kuvaa("pelto_joni_%s" % vaihe[0], j + Vector3(1.9, 1.35, 2.7), j + Vector3(0.2, 0.95, 0), 48.0)
	_p.paikat.set_process(true)
	await _kuvaa("pelto_yleis", j + Vector3(-5.0, 2.3, 3.0), j + Vector3(8.0, 0.4, 0.5), 60.0)
	_pos(Vector2(e.x + 1.0, e.z + 3.0))
	await _ruudut(8)
	_ok(Asento.solids(_p.paikat.esa, _p.paikat) == 0, "Esa pöllin päällä ilman läpimenoja")
	await _kuvaa("pelto_esa_edesta", e + Vector3(-0.8, 1.2, 2.9), e + Vector3(0, 0.75, 0), 42.0)
	await _kuvaa("pelto_esa_sivulta", e + Vector3(2.9, 1.1, 0.4), e + Vector3(0, 0.75, 0), 42.0)
	# Keskustelut.
	_ok(_luku().get("title", "") != "", "päiväkirjan luku näkyy")
	_ok(_p.merkit().size() == 1, "tutkassa Joni (G)")
	_ok(_valitse("golf_joni", _p.paikat.joni, "golf_haave") and t.lippu("golf_haave"), "Jonin haave")
	await _kuva("pelto_puhe")
	main._talk_box.close()
	await _ruudut(2)
	_ok(_p.hello("isanta_kaisua") == _p.ISANTA_VIHAINEN, "isäntä on vihainen pallosta")
	main._talk_open("isanta_kaisua", null)
	_ok(not _optio("golf_lupaa").is_empty(), "isännälle voi luvata pallojen keruun")
	main._talk_choose("golf_lupaa")
	main._talk_box.close()
	_ok(t.lippu("golf_isanta"), "keruu alkaa")
	_pos(Vector2(-120, 55))
	await _odota(func() -> bool: return _p.pallot != null, 5.0)
	_ok(_p.pallot != null and _p.pallot.pallot.size() == _p.PALLOJA, "%d merkkiä pellolla" % _p.PALLOJA)
	_ok(_p.merkit().size() == _p.PALLOJA, "pallot tutkassa")
	var m: Node3D = _p.pallot.pallot[0][0]
	print("PG LYO alueella %.1f, Esa %.1f" % [Mokki.zone_sd(Mokki.to_map2(_p.LYO)), Mokki.zone_sd(Mokki.to_map2(_p.ESA_P))])
	await _kuvaa("pallo_lahi", m.position + Vector3(0.9, 0.9, 1.7), m.position + Vector3(0.05, 0.55, 0), 48.0)
	await _kuvaa("pallot_kaukaa", _maa(Vector2(-150, 36), 1.75), _maa(Vector2(-90, 48), 0.5), 60.0)
	for i in _p.PALLOJA:
		var q: Vector3 = _p.pallot.pallot[0][0].position
		_pos(Vector2(q.x + 0.8, q.z))
		await _ruudut(2)
		if i == 0:
			_ok(main._hint.text.contains("Poimi pallo"), "vihje '%s'" % main._hint.text)
		_p.poimi(_p.pallot.lahin_pallo(main.mokki.to_local(main.walker_out.global_position), 1.9))
	_ok(t.lippu("golf_pallot") and _p.tavarat().size() == 1, "kaikki pallot kerätty, repussa %s" % [_p.tavarat()])
	await _ruudut(2)
	_ok(_p.pallot == null, "merkit poistuvat")
	main._talk_open("isanta_kaisua", null)
	main._talk_choose("golf_tuo")
	main._talk_box.close()
	_ok(t.lippu("golf_kesanto"), "isäntä antaa kesannon")
	main._talk_open("santtu", null)
	_ok(not _optio("golf_purkit").is_empty(), "Santulta voi kysyä purkkeja")
	main._talk_choose("golf_purkit")
	main._talk_box.close()
	_ok(t.lippu("golf_purkit"), "kolme kahvipurkkia")
	# Harjoituslyönnit pellolla.
	_p.harjoittele()
	_p.peli.automaatti = true
	await _ruudut(10)
	_ok(_p.peli != null and main.state == "minigame" and not _p.paikat.visible, "harjoituslyönnit alkavat")
	await _kuva("harjoitus")
	_p.peli.nopeus = 12.0
	_ok(await _odota(func() -> bool: return _p.peli == null, 90.0), "viisi palloa lyöty, pisin %d m" % _p.pisin)
	_ok(main.state == "ulkona" and main._hud.visible and _p.pisin > 30, "harjoituksesta palataan pellolle")


func _kohtaus() -> void:
	var cs: Node = main.cutscene
	var t: Object = main.quests.tarina
	var kohdat := ["golf_kartta", "golf_kartta2", "golf_niitto", "golf_purkki0", "golf_purkki", "golf_purkki2", "golf_klubi"]
	for k: String in kohdat:
		cs.test_pysayta[k] = true
	_p.talkoot()
	for k: String in kohdat:
		if not await _odota(func() -> bool: return cs.test_odottaa == k, 60.0):
			_ok(false, "talkoiden kohta %s ei tullut" % k)
			break
		await _ruudut(4)
		await _kuva("talkoot_" + k.trim_prefix("golf_"))
		if k != "golf_niitto":
			for id: String in _p.kohtaus.hahmot:
				var c: Node3D = _p.kohtaus.hahmot[id]
				_ok(Asento.solids(c, c.get_parent()) == 0, "%s: %s ilman läpimenoja" % [k, id])
		cs.test_pysayta[k] = false
	for k: String in kohdat:
		cs.test_pysayta[k] = false
	_ok(await _odota(func() -> bool: return t.lippu("golf_rata") and not cs.busy, 60.0), "talkoot päättyvät ja rata on valmis")
	await _ruudut(5)
	_ok(main.state == "ulkona", "tila talkoiden jälkeen %s" % main.state)
	await _kuva("talkoiden_jalkeen")


func _kentta() -> void:
	main.clock_min = 12.0 * 60.0
	_pos(Vector2(-460, 392))
	_ok(await _odota(func() -> bool: return _p.rata != null, 30.0), "rata rakentuu, kun pelaaja on lähellä")
	if _p.paikat == null or _p._paikat_tyyppi != "kentta":
		_p.luo_paikat("kentta")
	for v: Dictionary in Rata.NEITTAVA.vaylat:
		for k: String in ["tii", "kuppi"]:
			_ok(Mokki.zone_sd(Mokki.to_map2(v[k])) < -2.0, "%s %s on kävelyalueella (%.1f)" % [v.nimi, k, Mokki.zone_sd(Mokki.to_map2(v[k]))])
	await _ruudut(14)
	_ok(Asento.solids(_p.paikat.esa, _p.paikat) == 0, "Esa klubitalon penkillä ilman läpimenoja")
	var k := _maa(_p.KLUBI)
	_p.paikat._t = 0.5
	await _kuvaa("klubi_edesta", k + Vector3(-6.2, 1.7, -1.4), k + Vector3(0, 1.05, 0), 48.0)
	await _kuvaa("klubi_sivulta", k + Vector3(-3.6, 1.7, 5.4), k + Vector3(0, 1.05, 0), 48.0)
	await _kuvaa("klubi_takaa", k + Vector3(6.0, 3.0, 3.5), k + Vector3(-6, 0.3, -2), 55.0)
	await _kuvaa("klubi_esa", k + Vector3(-2.6, 1.3, -0.9), k + Vector3(0, 0.9, -0.5), 46.0)
	_pos(Vector2(-424.0, 398.6))
	main.walker_out.rotation.y = 0.0
	await _ruudut(20)
	await _kuva("klubi_pelissa")
	# Kävely griinillä: jalat pinnalla.
	var ku: Vector2 = Rata.NEITTAVA.vaylat[0].kuppi
	_pos(ku + Vector2(2.0, 1.0))
	await _ruudut(40)
	var l: Vector3 = main.mokki.to_local(main.walker_out.global_position)
	print("PG kävelijä griinillä y %.3f, griini %.3f, maasto %.3f" % [l.y, _p.rata.maa(l.x, l.z), Mokki.mesh_h(l.x, l.z)])
	await _kuva("griinilla")
	# Kierros automaatilla.
	_p.kierros()
	_p.peli.automaatti = true
	await _ruudut(10)
	_ok(_p.peli != null and main.state == "minigame", "kierros alkaa")
	await _kuva("kierros_alku")
	_p.peli.nopeus = 14.0
	_ok(await _odota(func() -> bool: return _p.peli == null, 200.0), "kierros pelattu, paras %d" % _p.paras)
	_ok(_p.kierroksia == 1 and main.quests.tarina.lippu("golf_kierros"), "kierros kirjattu")
	await _ruudut(6)
	_ok(main.state == "ulkona", "kierroksen jälkeen ulkona")
	await _kuva("kierroksen_jalkeen")
	main._talk_open("golf_esa", _p.paikat.esa)
	main._talk_choose("golf_kortti")
	await _kuva("esa_kortti")
	main._talk_box.close()


func _tallennus() -> void:
	_p.kierroksia = 5
	_p.paras = 9
	_p.keratty = {3: true, 7: true}
	var cfg := ConfigFile.new()
	_p.save_to(cfg)
	_p.kierroksia = 0
	_p.paras = 0
	_p.keratty = {}
	_p.load_from(cfg)
	_ok(_p.kierroksia == 5 and _p.paras == 9 and _p.keratty.size() == 2, "tallennus: kierrokset ja pallot")
	main.quests.save_to(cfg)
	var q := Quests.new()
	q.load_from(cfg)
	_ok(q.tarina.lippu("golf_rata"), "tallennus: golfin liput")
