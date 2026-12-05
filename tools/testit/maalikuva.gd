extends Node
## Heitinharjoituksen maalikuva (scripts/kranaatinheitin_game.gd `_set_cam("maali")`) ja tähystyksen korjausarvot.
## Ajo: tools/testit/aja.sh scene maalikuva
## Tarkistaa jokaiselle kolmelle tulitehtävälle, että sarjan cutscene-kuva on riittävän kaukaa: kaikki vihollisryhmän
## hahmot ja kaikki sarjan osumat ovat ruudulla, eikä ryhmä ole niin lähellä että se ei mahdu kuvaan. Lisäksi
## tähystyksen havainto ja korjaus ("oikealle 50 m, lyhennä 60 m") lasketaan oikein ja jäävät ruudulle.
## Kuvat: <shot>_maali_<maali>_<tapaus>.png

const G := preload("res://scripts/kranaatinheitin_game.gd")

var main: Node3D
var vikoja := 0
var _shot := ""


func _vika(t: String) -> void:
	print("TESTI VIKA " + t)
	vikoja += 1


func _ok(cond: bool, t: String) -> void:
	print(("OK " if cond else "TESTI VIKA ") + t)
	if not cond:
		vikoja += 1


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_maali_" + suffix + ".png"))


func _wait(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < sec * 1000.0:
		await get_tree().process_frame


func _peli() -> CanvasLayer:
	var g: CanvasLayer = G.new()
	g.auto = true
	main.add_child(g)
	await _frames(10)
	for i in 3:
		g.advance()
	await _frames(4)
	g.choose("johtaja")
	await _wait(4.5)
	return g


## Sarja osumia maalin ympärille: sivu ja etäisyys metreinä heittimen ampumasuunnassa.
func _sarja(g: CanvasLayer, ti: int, sivu: float, pitka: float) -> void:
	var t: Dictionary = G.TARGETS[ti]
	var tp: Vector3 = G.ground_at(t.s, t.r)
	var u := Vector3(tp.x, 0, tp.z).normalized()
	var oikea := u.cross(Vector3.UP)
	g._series.clear()
	for i in 3:
		var hajonta := (i - 1) * 6.0
		var p: Vector3 = tp + oikea * (sivu + hajonta) + u * (pitka + hajonta * 0.5)
		p.y = G._h(p.x, p.z)
		g._series.append([p, tp, true])


## Maamerkin särkyminen: tukit, tynnyrit, maalilakana ja romuauto hajoavat pirstaleiksi osumakohdasta.
func _maamerkit(g: CanvasLayer) -> void:
	for ti in 3:
		g.target_i = ti
		var pr: Dictionary = g._props[ti]
		var palat: Array = pr.get("palat", [])
		_ok(palat.size() > 0, "maali %d (%s): maamerkissä on särkyviä osia (%d)" % [ti + 1, G.TARGETS[ti].id, palat.size()])
		if palat.is_empty():
			continue
		var keski := Vector3.ZERO
		var ehjia := 0
		for pv in palat:
			if not is_instance_valid(pv):
				continue
			keski += (pv as Node3D).global_position
			ehjia += 1
		if ehjia == 0:
			_vika("maali %d: maamerkki oli jo rikki ennen osumaa" % (ti + 1))
			continue
		keski /= ehjia
		# Rajaus koko maamerkistä pelin omalla laskennalla, jotta kuvasta näkee mikä hajosi ja mikä jäi pystyyn.
		var pisteet: Array = []
		for pv in palat:
			if is_instance_valid(pv):
				var n: Node3D = pv
				pisteet.append(n.global_position)
				pisteet.append(n.global_position + Vector3(0, 0.8, 0))
		var suunta: Vector3 = Vector3(keski.x, 0, keski.z).normalized().rotated(Vector3.UP, 0.5) + Vector3(0, 0.45, 0)
		var katso := func(suffix: String) -> void:
			g._fit_tiukka(suunta, keski, pisteet, 0.8, 40.0, 6.0, 90.0)
			await _frames(4)
			await _snap(suffix)
		await katso.call("%d_%s_ehja" % [ti + 1, G.TARGETS[ti].id])
		# Osuma maamerkin toiseen laitaan: lähipuoli pirstaloituu, kaukana oleva osa jää pystyyn.
		var osuma := keski
		var kauimpana := 0.0
		for pv in palat:
			if not is_instance_valid(pv):
				continue
			var e: float = (pv as Node3D).global_position.distance_to(keski)
			if e > kauimpana:
				kauimpana = e
				osuma = (pv as Node3D).global_position
		g._hit_props(osuma, 4.0, 2)
		await _wait(3.0)  # palat lentävät ja putoavat maahan
		var jaljella := 0
		var lahin_ehja := INF
		var kaukaisin_ehja := 0.0
		for pv in palat:
			if not is_instance_valid(pv):
				continue
			jaljella += 1
			var e2: float = (pv as Node3D).global_position.distance_to(osuma)
			lahin_ehja = minf(lahin_ehja, e2)
			kaukaisin_ehja = maxf(kaukaisin_ehja, e2)
		_ok(jaljella < ehjia, "maali %d (%s): osuma pirstaloi osia (%d -> %d)" % [ti + 1, G.TARGETS[ti].id, ehjia, jaljella])
		_ok(jaljella == 0 or lahin_ehja > 2.5, "maali %d (%s): osumakohdan osat hajosivat (lähin ehjä %.1f m osumasta)" % [
			ti + 1, G.TARGETS[ti].id, lahin_ehja])
		if kauimpana > 6.0:  # riittävän laaja maamerkki: kaukana olevan pitää jäädä pystyyn
			_ok(kaukaisin_ehja > 5.0, "maali %d (%s): kaukana osumasta oleva osa jäi pystyyn (%.1f m)" % [
				ti + 1, G.TARGETS[ti].id, kaukaisin_ehja])
		await katso.call("%d_%s_rikki" % [ti + 1, G.TARGETS[ti].id])
	var pyorat: Array = g._props[2].get("pyorat", [])
	_ok(pyorat.size() == 4, "romuautossa on neljä pyörää (%d)" % pyorat.size())
	await _bensa(g)


## Bensaräjähdys: jokaisella maalilla on bensatynnyri, ja auton tankin osuminen sytyttää auton. Roihu kaataa
## hahmoja ja sytyttää viereiset tynnyrit ketjuna.
func _bensa(_vanha: CanvasLayer) -> void:
	# Oma peli: edellinen osa hajotti maamerkit, joten palavat osat laskettaisiin nollaksi.
	var g3 := await _peli()
	for ti in 3:
		var bensat: Array = []
		for pv in g3._props[ti].get("palat", []):
			if is_instance_valid(pv) and (pv as Node3D).has_meta("bensa"):
				bensat.append(pv)
		_ok(bensat.size() > 0, "maali %d (%s): maamerkin vieressä on bensatynnyri (%d palavaa osaa)" % [
			ti + 1, G.TARGETS[ti].id, bensat.size()])
	g3.target_i = 1  # tynnyrimaali
	var tynnyri: Node3D = null
	for pv in g3._props[1].get("palat", []):
		if is_instance_valid(pv) and (pv as Node3D).has_meta("bensa") and (pv as Node3D).get_meta("bensa") == true:
			tynnyri = pv
			break
	if tynnyri == null:
		_vika("bensatynnyriä ei löytynyt tynnyrimaalista")
		g3._finish(false)
		return
	var paikka := tynnyri.global_position
	var pystyssa := 0
	for jk: Array in g3._jokot[1]:
		if not jk[1]:
			pystyssa += 1
	var pisteet: Array = []
	for pv in g3._props[1].get("palat", []):
		if is_instance_valid(pv):
			pisteet.append((pv as Node3D).global_position)
			pisteet.append((pv as Node3D).global_position + Vector3(0, 1.0, 0))
	for jk2: Array in g3._jokot[1]:
		pisteet.append((jk2[0] as Node3D).global_position + Vector3(0, 1.8, 0))
	var suunta := Vector3(paikka.x, 0, paikka.z).normalized().rotated(Vector3.UP, 0.5) + Vector3(0, 0.4, 0)
	g3._fit_tiukka(suunta, paikka, pisteet, 0.75, 45.0, 8.0, 90.0)
	await _frames(4)
	await _snap("5_bensa_ennen")
	var palavia := 0
	for pv in g3._props[1].get("palat", []):
		if is_instance_valid(pv) and (pv as Node3D).has_meta("bensa"):
			palavia += 1
	g3._hit_props(paikka, 2.5, 1)
	await _wait(0.35)
	await _snap("6_bensa_roihu")
	await _wait(2.5)
	var jaljella_palavia := 0
	for pv in g3._props[1].get("palat", []):
		if is_instance_valid(pv) and (pv as Node3D).has_meta("bensa"):
			jaljella_palavia += 1
	var pystyssa2 := 0
	for jk3: Array in g3._jokot[1]:
		if not jk3[1]:
			pystyssa2 += 1
	_ok(jaljella_palavia < palavia, "bensatynnyri syttyi (%d -> %d palavaa)" % [palavia, jaljella_palavia])
	_ok(jaljella_palavia < palavia - 1, "roihu sytytti viereisen tynnyrin ketjuna (%d -> %d)" % [palavia, jaljella_palavia])
	_ok(pystyssa2 < pystyssa, "roihu kaatoi hahmoja (%d -> %d pystyssä)" % [pystyssa, pystyssa2])
	var palavia_maaleja := 0
	for jk4: Array in g3._jokot[1]:
		if (jk4[0] as Node3D).has_meta("palaa"):
			palavia_maaleja += 1
	_ok(palavia_maaleja > 0, "palo levisi viereisiin maaleihin (%d palaa)" % palavia_maaleja)
	_ok(g3._palavat.size() > 0, "palavia kohteita on käynnissä (%d)" % g3._palavat.size())
	await _snap("7_bensa_jalkeen")
	g3._finish(false)
	await _frames(6)


## Kaikki pisteet ruudulla ja ryhmä riittävän isona.
func _tarkista_kuva(g: CanvasLayer, ti: int, nimi: String) -> void:
	await _frames(4)
	var sz := Vector2(g._vp.size)
	var ulkona := 0
	var takana := 0
	var pisteet: Array = []
	for jk: Array in g._jokot[ti]:
		pisteet.append((jk[0] as Node3D).global_position)
		pisteet.append((jk[0] as Node3D).global_position + Vector3(0, 2.0, 0))
	var osumia := 0
	var tp: Vector3 = G.ground_at(G.TARGETS[ti].s, G.TARGETS[ti].r)
	for sr: Array in g._series:
		if Vector2(sr[0].x - tp.x, sr[0].z - tp.z).length() < G.MAALI_KAUKO:
			pisteet.append(sr[0])
			osumia += 1
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector3 in pisteet:
		if g._cam.is_position_behind(p):
			takana += 1
			continue
		var q: Vector2 = g._cam.unproject_position(p)
		lo = lo.min(q)
		hi = hi.max(q)
		if q.x < 0.0 or q.y < 0.0 or q.x > sz.x or q.y > sz.y:
			ulkona += 1
	_ok(takana == 0, "maali %d %s: mikään ei jää kameran taakse (%d)" % [ti + 1, nimi, takana])
	_ok(ulkona == 0, "maali %d %s: kaikki hahmot ja %d osumaa kuvassa (%d pistettä ulkona)" % [ti + 1, nimi, osumia, ulkona])
	var leveys := (hi.x - lo.x) / sz.x
	var korkeus := (hi.y - lo.y) / sz.y
	_ok(maxf(leveys, korkeus) <= 1.0, "maali %d %s: koko joukko mahtuu kuvaan (leveys %.2f, korkeus %.2f ruudusta)" % [ti + 1, nimi, leveys, korkeus])
	# Vihollisryhmän oma koko ruudulla: koko joukon laatikko voi olla iso, vaikka hahmot olisivat pisteitä.
	var glo := Vector2(INF, INF)
	var ghi := -glo
	for jk: Array in g._jokot[ti]:
		var n: Node3D = jk[0]
		for q3: Vector3 in [n.global_position, n.global_position + Vector3(0, 1.8, 0)]:
			var q2: Vector2 = g._cam.unproject_position(q3)
			glo = glo.min(q2)
			ghi = ghi.max(q2)
	var ryhma := (ghi.x - glo.x) / sz.x
	var hahmo := (ghi.y - glo.y) / sz.y / 1.8 * 1.8  # ryhmän korkeus (yksi hahmo n. 1,8 m)
	_ok(ryhma > (0.07 if nimi == "paha_ohi" else 0.15), "maali %d %s: vihollisryhmä näkyy kunnolla (%.0f %% ruudun leveydestä)" % [ti + 1, nimi, ryhma * 100.0])
	_ok(hahmo > 0.04, "maali %d %s: hahmot erottuvat (ryhmän korkeus %.0f %% ruudusta)" % [ti + 1, nimi, hahmo * 100.0])


func run(shot: String) -> void:
	_shot = shot if shot != "" else "user://maalikuva.png"
	main.state = "minigame"
	main._hud.visible = false
	var g := await _peli()
	# Kolme tulitehtävää, kussakin eri poikkeama: lähellä, sivussa ja kaukana pitkänä.
	# Poikkeamat pelin omien karttaarvioiden mukaan: maalin est_s/est_r eroavat oikeista n. 10-60 m, ja kolmas on
	# tahallaan paha ohi, jotta nähdään ettei mikään jää kuvan ulkopuolelle silloinkaan.
	var tapaukset := [[8.0, 15.0, "lahella"], [-12.0, -40.0, "haarukointi"], [25.0, 70.0, "paha_ohi"]]
	for ti in 3:
		var c: Array = tapaukset[ti]
		g.target_i = ti
		_sarja(g, ti, c[0], c[1])
		# Osumat näkyviin (räjähdys, savu ja kaatuvat hahmot), muuten kuvassa olisi tyhjää siellä minne
		# rajaus varaa tilaa, eikä kuvasta voi arvioida rajausta silmällä.
		g._cut_shown = 0
		for i in g._series.size():
			g._reveal(i)
		g._set_cam("maali")
		await _wait(0.6)
		await _tarkista_kuva(g, ti, String(c[2]))
		await _snap("%d_%s" % [ti + 1, c[2]])
	# Tähystys: havainto ja korjaus metreinä, ja laatikko jää ruudulle komennon ajaksi.
	g.target_i = 0
	_sarja(g, 0, -50.0, 60.0)  # 50 m vasemmalle, 60 m pitkä -> oikealle 50 m, lyhennä 60 m
	g._tahysta()
	print("TÄHYSTYS: %s | korjaus: %s" % [g._obs_sarja, g._obs_korjaus])
	_ok(g._obs_korjaus.contains("oikealle"), "korjaus kääntää vasemman oikealle: %s" % g._obs_korjaus)
	_ok(g._obs_korjaus.contains("lyhennä"), "korjaus lyhentää pitkästä: %s" % g._obs_korjaus)
	_ok(g._obs_korjaus.contains("50 m") and g._obs_korjaus.contains("60 m"), "korjaus metreinä: %s" % g._obs_korjaus)
	_ok(g._obs_sarja.contains("vasemmalla") and g._obs_sarja.contains("pitkä"), "havainto kertoo osuman paikan: %s" % g._obs_sarja)
	g.phase = "kasky"
	g._set_cam("johtaja")
	await _frames(6)
	await _snap("4_havainto_komennossa")
	# Havainto säilyy, kunnes uusi sarja lähtee tai maali vaihtuu.
	g._start_target()
	await _frames(4)
	_ok(g._obs_korjaus == "", "uusi maali nollaa havainnon")
	g._finish(false)
	await _frames(6)
	# Maamerkit omassa pelissä: edellinen osa ampui maaliin 1 ja hajotti sen halkopinon jo valmiiksi.
	var g2 := await _peli()
	await _maamerkit(g2)
	print("MAALIKUVA yhteensä vikoja: ", vikoja)
	g2._finish(false)
	await _frames(6)
