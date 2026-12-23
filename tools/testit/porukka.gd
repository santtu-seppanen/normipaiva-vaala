extends Node
## Laavun porukka (rikos/porukka.gd, docs/tarinarunko.md): Joni ja Esa Keskimmäisen laavulla pelin läpi. Ehdot ja päiväkirja,
## leirin rakennus ja istujat (läpimenot), kohtaaminen, löylykisan hylky ja pääsy, porukan illat (makkara, Sandels, juttu),
## laavun oman E-kohteen väistyminen, kellonajat ja tallennus. Kuvat --shot-kansioon.
## Ajo: tools/testit/aja.sh scene porukka [--osa=logiikka|kohtaus|illat]

const Asento := preload("res://tools/testit/asento.gd")
const Quests := preload("res://scripts/quests.gd")

var main: Node
var shot_dir := ""
var _viat := 0
var _p: Object


func _ok(ehto: bool, mika: String) -> void:
	print(("PO OK " if ehto else "TESTI VIKA ") + mika)
	if not ehto:
		_viat += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: ruutu piirretään vain kuvaan
	RenderingServer.render_loop_enabled = true
	var pois := get_viewport().disable_3d
	get_viewport().disable_3d = false
	await _ruudut(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	get_viewport().disable_3d = pois
	RenderingServer.render_loop_enabled = piirto


func _luku() -> Dictionary:
	var b: Dictionary = main.quests.build(main.tilat.firsts, main.quest_flag, [], main.quest_progress, main.day)
	for c: Dictionary in b.chapters:
		if c.title == "Laavun porukka":
			return c
	return {}


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		if ehto.call():
			return true
		await get_tree().process_frame
	return false


func run() -> void:
	var osa := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--osa="):
			osa = a.trim_prefix("--osa=")
	_p = main.rikos_osa("porukka")
	var t: Object = main.quests.tarina
	main.day = 6
	main.clock_min = 19.0 * 60.0
	_ok(not _p.avoinna() and _luku().is_empty(), "ennen saunaa juoni on kiinni eikä luku näy")
	t.nosta_naytos(2)
	t.aseta_lippu("tynnyrisauna_tehty")
	main.quests.done_day["t_loylyt"] = 6
	_ok(not _p.avoinna(), "samana päivänä kuin ensilöylyt juoni ei vielä aukea")
	main.day = 7
	_ok(_p.avoinna() and _p.laavulla(), "seuraavana päivänä porukka on laavulla klo 19")
	_ok(_luku().is_empty() and _p.aamu(true) != "" and not _luku().is_empty(), "aamun savu avaa päiväkirjan luvun")
	_ok(_p.aamu(true) == "", "savusta kerrotaan kerran")
	main.clock_min = 5.0 * 60.0
	_ok(not _p.laavulla(), "klo 5 laavu on tyhjä")
	main.clock_min = 12.0 * 60.0
	_ok(_p.laavulla(), "ennen kisaa porukka on laavulla myös päivällä")
	main.clock_min = 19.0 * 60.0
	await _laavulle()
	await _leiri()
	if osa in ["", "kohtaus"]:
		await _kohtaaminen()
	else:
		t.aseta_lippu("porukka_tavattu")
	if osa in ["", "kohtaus"]:
		await _kisa(true)
	else:
		t.aseta_lippu("porukka_loyly")
	if osa in ["", "illat"]:
		await _illat()
	_tallennus()
	print("PORUKKA %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])


## Pelaaja mopolla laavun metsätien päähän ja siitä jalan 24 m päähän nuotiosta (kohtaaminen alkaa 15 m päästä).
func _laavulle() -> void:
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
	var vl: Node3D = main.mopo_trip.neittava
	main.tilat.add("humala", -1.0)
	main._start_mopo()
	var mp: CharacterBody3D = main.mopo_trip.mopo
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	mp.position = main.mopo_trip.to_local(_piste(Vector3(24.0, 0, 6.0))) + Vector3(0, 0.8, 0)
	mp.speed = 0.0
	mp.velocity = Vector3.ZERO
	await _ruudut(12)
	main._mopo_dismount()
	await _ruudut(6)
	_ok(main.mopo_trip.on_foot != null, "jalan laavun metsässä (tila %s)" % main.state)
	_ok(_p.leirissa(), "leiri on rakennettu 24 m päähän")
	_ok(main.mopo_trip.door_hidden.call("laavu"), "laavun oma E-kohde väistyy porukan ajaksi")
	var _vl := vl


## Leirin kehyksen piste (nuotio origo, +Z järvelle, +X saunalle) maailmassa maan pinnalla.
func _piste(q: Vector3) -> Vector3:
	var vl: Node3D = main.mopo_trip.neittava
	var d := Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y).normalized()
	var l: Vector3 = vl.laavu_fire + Basis(Vector3.UP.cross(d), Vector3.UP, d) * q
	return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))


func _siirry(q: Vector3) -> void:
	main.walker_out.global_position = _piste(q) + Vector3(0, 0.3, 0)
	main.walker_out.velocity = Vector3.ZERO
	await _ruudut(3)


## Istujat penkillä: läpimenot, istumisraportti ja kuvat edestä, päädystä ja ylhäältä (oma testikamera).
func _leiri() -> void:
	if OS.get_cmdline_user_args().has("--maa"):
		await _maakuvat()
	var l: Node3D = _p._leiri
	if l == null:
		_ok(false, "leiri puuttuu")
		return
	await _ruudut(12)
	for c: Node3D in [l.joni, l.esa]:
		var n := Asento.solids(c, l)
		_ok(n == 0, "%s istuu ilman läpimenoja (%d)" % ["Joni" if c == l.joni else "Esa", n])
	var cam := Camera3D.new()
	l.add_child(cam)
	cam.fov = 40.0
	var ennen := get_viewport().get_camera_3d()
	cam.current = true
	var c0 := Vector3(1.2, l.maa(1.8, 0) + 0.75, 0)
	for v: Array in [["leiri_laaja", Vector3(-3.4, 2.4, 6.4)], ["leiri_etu", Vector3(-3.6, 0.5, 0.0)], ["leiri_paaty", Vector3(0.4, 0.4, 3.6)],
			["leiri_yla", Vector3(-0.3, 3.6, 0.0)]]:
		cam.position = c0 + v[1]
		cam.look_at(l.to_global(c0), Vector3.UP if v[0] != "leiri_yla" else l.global_basis.z)
		await _kuva("po_" + str(v[0]))
	l.quiet = false
	l.say("Tuuli kääntyy.", "Esa")
	cam.position = c0 + Vector3(-2.6, 0.5, 1.4)
	cam.look_at(l.to_global(c0 + Vector3(0.6, 0.1, 0)), Vector3.UP)
	await _kuva("po_leiri_lahi")
	l.say("")
	cam.queue_free()
	if ennen != null:
		ennen.current = true


## Kohtaus pelin läpi: käsi testikohdissa, läpimenot, kuplat ja hahmot ruudulla.
func _kohtaaminen() -> void:
	var cs: Node = main.cutscene
	cs.test_pysayta = {"laavu_saapuu": true, "laavu_puhe": true}
	for i in range(1, _p.KOHTAAMINEN.size() - 1):
		cs.test_pysayta["laavu_lahi_%d" % i] = true
	await _siirry(Vector3(13.0, 0, 5.0))
	_ok(await _odota(func() -> bool: return cs.busy, 6.0), "kohtaaminen alkaa 15 m päässä nuotiosta")
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "laavu_saapuu", 150.0), "sankari on nuotiolla")
	await _kuva("po_kohtaus_laaja")
	_hahmot_ruudulla(cs, "laaja")
	cs.test_pysayta.erase("laavu_saapuu")
	await _odota(func() -> bool: return cs.test_odottaa == "", 5.0)
	await _ruudut(6)
	await _kuva("po_kohtaus_puhe1")
	for i in range(1, _p.KOHTAAMINEN.size() - 1):  # puhujien puolikuvat
		var kohta := "laavu_lahi_%d" % i
		_ok(await _odota(func() -> bool: return cs.test_odottaa == kohta, 60.0), "puolikuva %d (%s)" % [i, _p.KOHTAAMINEN[i][0]])
		await _kuva("po_lahi_%d" % i)
		cs.test_pysayta.erase(kohta)
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "laavu_puhe", 90.0), "viimeinen repliikki")
	await _kuva("po_kohtaus_puhe2")
	_hahmot_ruudulla(cs, "puhe")
	for n: String in _p.kohtaus._hahmot:
		var c: Node3D = _p.kohtaus._hahmot[n]
		_ok(Asento.solids(c, _p.kohtaus._st.g) == 0, "%s kohtauksessa ilman läpimenoja" % n)
	cs.test_pysayta.clear()
	_ok(await _odota(func() -> bool: return cs._title.text == "JONI JA ESA", 20.0), "otsikko")
	await _kuva("po_kohtaus_otsikko")
	_ok(await _odota(func() -> bool: return not cs.busy, 30.0), "kohtaus päättyy")
	_ok(main.quests.tarina.lippu("porukka_tavattu"), "lippu porukka_tavattu")
	await _ruudut(4)
	_ok(main._talk_box.is_open(), "puhe aukeaa kohtauksen jälkeen")
	var ids: Array = main._talk_options().map(func(o: Dictionary) -> String: return o.id)
	_ok("porukka_kisa" in ids and not "porukka_olut" in ids, "valinnat ennen kisaa: %s" % [ids])
	await _kuva("po_puhe_ennen")
	main._talk_box.close()
	await _ruudut(3)


func _hahmot_ruudulla(cs: Node, kuva: String) -> void:
	var koko := get_viewport().get_visible_rect().size
	for n: String in _p.kohtaus._hahmot:
		var c: Node3D = _p.kohtaus._hahmot[n]
		var s: Vector2 = cs._cam.unproject_position(c.to_global(c.bone_position("Head"))) / koko
		_ok(s.x > 0.05 and s.x < 0.95 and s.y > 0.1 and s.y < 0.8, "%s: %s ruudulla (%.2f, %.2f)" % [kuva, n, s.x, s.y])


## Ensimmäinen kisa hävitään (ei porukkaan), toinen riittää. Tulos annetaan pelin omalla _finish-reitillä.
func _kisa(kuvat: bool) -> void:
	_p.kisaa()
	await _ruudut(10)
	_ok(main.state == "minigame" and _p.kisa_peli != null, "löylykisa käynnissä (tila %s)" % main.state)
	if kuvat:
		await _kuva("po_kisa")
	var g: Node = _p.kisa_peli
	g._phase = "kisa"
	g._sitters[0].pain = 1.6
	_ok(await _odota(func() -> bool: return g._phase == "loppu" or g._phase == "tulos", 10.0), "pelaaja lähtee ekana (vaihe %s)" % g._phase)
	_ok(not g.paasi(), "ekana lähtenyt ei pääse porukkaan")
	g._finish({"voitto": false, "loyly": 1})
	await _ruudut(6)
	_ok(not _p.mukana() and _p.kisoja == 1 and not main.cutscene.busy, "häviö: ei porukkaan, saa yrittää uudestaan")
	var klo: float = main.clock_min
	_p.kisaa()
	await _ruudut(8)
	g = _p.kisa_peli
	g._phase = "kisa"
	g._sitters[2].pain = 1.6
	await _odota(func() -> bool: return g._sitters[2].out, 10.0)
	g._sitters[0].pain = 1.6
	await _odota(func() -> bool: return g._sitters[0].out, 10.0)
	_ok(g.paasi(), "Esa lähti ennen pelaajaa: porukkaan (järjestys %s)" % [g._order])
	var cs: Node = main.cutscene
	cs.test_pysayta = {"laavu_kalle": true}
	g._finish({"voitto": false, "loyly": 2})
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "laavu_kalle", 60.0), "jälkikohtaus: Kalle kertoo korjaajan")
	if kuvat:
		await _kuva("po_jalkeen")
		_hahmot_ruudulla(cs, "jälkeen")
		for n: String in _p.kohtaus._hahmot:
			_ok(Asento.solids(_p.kohtaus._hahmot[n], _p.kohtaus._st.g) == 0, "%s jälkikohtauksessa ilman läpimenoja" % n)
	cs.test_pysayta.clear()
	_ok(await _odota(func() -> bool: return not cs.busy, 60.0), "jälkikohtaus päättyy")
	var rivit := " | ".join((_luku().get("rows", []) as Array).map(func(r): return String(r[0])))
	_ok(_p.mukana() and rivit.contains("[x] Kestä löylykisassa") and rivit.contains("Joni lyö päivisin"), "porukassa, luku jatkuu golfiin (%s)" % rivit)
	_ok(main.clock_min > klo, "kisa vie aikaa")


func _illat() -> void:
	await _siirry(Vector3(1.2, 0, 2.0))
	await _ruudut(4)
	_ok(main._talk_prompt.visible, "puhevihje nuotiolla")
	await _kuva("po_ilta_vihje")
	main._talk_open("laavun_porukka", _p._leiri)
	await _ruudut(4)
	await _kuva("po_ilta_puhe")
	var o: int = main.beers
	main._talk_choose("porukka_olut")
	_ok(main.beers == o + 1, "Sandels Jonin rinkasta")
	var kylla: Array = main._talk_options().filter(func(x: Dictionary) -> bool: return x.id == "porukka_olut" and x.enabled)
	_ok(kylla.is_empty(), "toinen Sandels vasta huomenna")
	main._talk_choose("porukka_juttu")
	await _kuva("po_ilta_juttu")
	main.has_sausage = false
	var cs: Node = main.cutscene
	cs.test_pysayta = {"paisto": true}
	main._talk_choose("porukka_makkara")
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "paisto", 60.0), "makkaranpaisto Esan makkaralla")
	await _kuva("po_ilta_makkara")
	cs.test_pysayta.clear()
	_ok(await _odota(func() -> bool: return not cs.busy, 60.0), "makkaranpaisto päättyy")
	_ok(_p._leiri.tuli.visible and not main.has_sausage, "leirin tuli palaa taas ja makkara on syöty")
	main.clock_min = 5.0 * 60.0
	_ok(not _p.laavulla(), "aamuviideltä laavulla ei ole ketään")
	main.clock_min = 12.0 * 60.0
	_ok(not _p.laavulla(), "porukassa: päivällä laavu on tyhjä")
	await _siirry(Vector3(-85.0, 0, -30.0))
	await _ruudut(10)
	print("PO matka laavulta %.0f m" % main.walker_out.global_position.distance_to(_piste(Vector3.ZERO)))
	_ok(not _p.leirissa() and not main.mopo_trip.door_hidden.call("laavu"), "leiri katoaa, kun pelaaja on kaukana, ja laavun E palaa")


func _tallennus() -> void:
	_p.kisoja = 3
	_p.voittoja = 2
	var cfg := ConfigFile.new()
	_p.save_to(cfg)
	_p.kisoja = 0
	_p.voittoja = 0
	_p.load_from(cfg)
	_ok(_p.kisoja == 3 and _p.voittoja == 2, "tallennus: kisat ja voitot")
	main.quests.save_to(cfg)
	var q := Quests.new()
	q.load_from(cfg)
	_ok(q.tarina.lippu("porukka_loyly") == _p.mukana(), "tallennus: porukan liput")


## Pihan pinnan kuvat eri valoilla (--maa): mistä pinnan läikät tulevat.
func _maakuvat() -> void:
	var l: Node3D = _p._leiri
	var cam := Camera3D.new()
	l.add_child(cam)
	cam.position = Vector3(2.0, 4.5, 7.0)
	cam.look_at(l.to_global(Vector3(2.0, 0, 3.0)), Vector3.UP)
	cam.current = true
	await _kuva("maa_nyt")
	var aur: Array = main.find_children("*", "DirectionalLight3D", true, false)
	for a: DirectionalLight3D in aur:
		print("MAA valo %s varjo %s bias %.3f normal %.2f max %.0f" % [a.name, a.shadow_enabled, a.shadow_bias, a.shadow_normal_bias, a.directional_shadow_max_distance])
		a.shadow_enabled = false
	await _kuva("maa_ei_varjoa")
	var p := l.to_global(Vector3(2.0, 0, 3.0))
	for m: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree() and m.mesh != null:
			var bb: AABB = m.global_transform * m.get_aabb()
			if bb.grow(0.3).has_point(p) and bb.size.x > 3.0:
				var mat: Material = m.material_override if m.material_override != null else m.mesh.surface_get_material(0)
				print("MAA pinta %s %s koko %s" % [m.get_path(), mat.shader.resource_path if mat is ShaderMaterial else mat, bb.size])
				m.visible = false
				await _kuva("maa_ilman_%s" % m.name.validate_filename().substr(0, 40))
				m.visible = true
	for a: DirectionalLight3D in aur:
		a.shadow_enabled = true
	cam.queue_free()
