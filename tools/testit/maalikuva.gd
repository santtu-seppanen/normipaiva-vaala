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
	print("MAALIKUVA yhteensä vikoja: ", vikoja)
	g._finish(false)
	await _frames(6)
