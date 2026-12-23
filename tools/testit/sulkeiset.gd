extends Node
## Sulkeisharjoitus (scripts/sulkeiset_game.gd, main.gd _start_sulkeiset) varuskunnan takakentällä. Ajo:
## tools/testit/aja.sh scene sulkeiset. Tarkistaa: S1 aikaikkuna, S2 kulku oikeilla vastauksilla (kaikki komennot, ansat,
## marssi ja seis), S3 ennakointi ja väärä liike ovat virheitä, S4 rivi palaa lopussa kasvot kouluttajaan ja suunnilleen
## paikalleen, S5 lepoasento ilman läpimenoja (kädet sivuilla, vasen jalka sivulla), S6 palkinto (lippu sulkeiset_lapi),
## S7 rivi pysyy koossa (välit ja suunnat marssin ja käännösten jälkeen). Sitten muut ohjelmat (OHJELMAT 1–4: ojennus ja lakki,
## aseotteet, kaarto ja tahtijuoksu, muodonmuutokset): O1 kulku loppuun oikeilla vastauksilla, O2 sotilaat eivät mene toistensa
## läpi, O3 muoto on lopussa oikea ja O4 osasto pysyy kentällä. Vain yksi ohjelma: --ohjelma=<0..4>. Kuvat: <shot>_su_*.png.
## --nyky: satunnaisia 110 ms:n nykäyksiä (hidas kone), joiden pitää jättää osasto silti kokoon. --ei-kuvia: ei kuvakaappauksia
## eikä lähikuvia, kuten oikeassa pelissä; ruutuajat ja kameran nykiminen (O5) ovat silloin pelin omat.
## --pelkonen: Pelkonen kääntyy joka kerta ensin väärään suuntaan, ja hänen pitää silti palata paikalleen (O3).

const Asento := preload("res://tools/testit/asento.gd")

const JUMI_RUUTUJA := 1800  # ruutua samassa komennossa = jumi (30 s pelin aikaa)
const RUUTUJA_YHT := 15000

var main: Node3D
var vikoja := 0
var _nyky: RandomNumberGenerator = null
var _ei_kuvia := false
var _peli: Node3D = null  # ajettava ohjelma: kameran seuranta
var _kam: Array[Vector3] = []  # kameran paikka kahdessa edellisessä ruudussa
var _kam_hyppy := 0.0
var _kam_hyppyja := 0
var _kam_t := ""
var _ruudut: PackedFloat32Array = []
var _ruutu_ed := 0
var _tasaisia := 0


func _process(delta: float) -> void:
	if _peli == null or not is_instance_valid(_peli):
		return
	if _nyky != null and _nyky.randf() < 0.06:
		OS.delay_msec(110)
	var nyt := Time.get_ticks_usec()  # oikea kello: --fixed-fps antaa aina saman deltan
	if _ruutu_ed > 0:
		_ruudut.append((nyt - _ruutu_ed) / 1000.0)
	_ruutu_ed = nyt
	# Kameran nykiminen: paljonko ruudun aikana kuljettu matka muuttuu edellisestä ruudusta. Kuvakaappaus venyttää ruudun, ja
	# kamera kulkee sen aikana pidemmän matkan: vain tasaiset ruudut mitataan.
	_tasaisia = _tasaisia + 1 if delta < 0.02 else 0
	var p: Vector3 = _peli._cam.global_position
	if _kam.size() == 2 and _peli._shake <= 0.0 and _tasaisia >= 4:
		var h := ((p - _kam[1]) - (_kam[1] - _kam[0])).length()
		if h > 0.03:
			_kam_hyppyja += 1
		if h > _kam_hyppy:
			_kam_hyppy = h
			_kam_t = _peli._current
	_kam.append(p)
	if _kam.size() > 2:
		_kam.remove_at(0)


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("OK " + t)
	else:
		_vika(t)


func _shot_path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_su_" + suffix + ".png")
	return "user://su_" + suffix + ".png"


func _kiinni() -> void:
	if main._journal.visible:
		main._journal.toggle()


func _frames(n := 4) -> void:
	for i in n:
		_kiinni()
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	if _ei_kuvia:
		return
	await _frames(3)
	await load("res://tools/testit/ruutu.gd").kuva(self, _shot_path(suffix))
	print("kuva ", suffix)


func run() -> void:
	main.tilat.values["humala"] = 0.0
	main.day = 1
	main.clock_min = 9.0 * 60.0
	main._open_varuskunta()
	await _frames(30)
	if "--naiset" in OS.get_cmdline_user_args():  # video: pelin naiset sulkeisissa (naiset_sulkeiset.gd)
		var ns: Node3D = load("res://tools/testit/naiset_sulkeiset.gd").new()
		ns.main = main
		add_child(ns)
		await ns.run()
		return
	var vain := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ohjelma="):
			vain = int(a.substr(10))
		elif a == "--nyky":
			_nyky = RandomNumberGenerator.new()
			_nyky.seed = 7
		elif a == "--ei-kuvia":
			_ei_kuvia = true
	if vain <= 0:
		await _perusliikkeet()
	for k in range(1, 5):
		if vain < 0 or vain == k:
			await _ohjelma(k)
	print("SULKEISET yhteensä vikoja: ", vikoja)


## Ohjelma k oikeilla vastauksilla; kuva jokaisen komennon jälkeen ja aseotteista, lakista ja ojennuksesta lähikuvat.
## Oikea vastaus 0,25 s toimeenpano-osasta.
func _vastaa(g: Node3D) -> void:
	if g.phase == "toimeenpano" and not g._answered and g._t - g._exe_t > 0.25:
		g.press(String(g.KOMENNOT[g._current][2]))


## Odotus, jonka aikana komentoihin vastataan (muuten kuvien välissä annettu komento myöhästyisi).
func _odota_vastaten(g: Node3D, sek: float) -> void:
	var t: float = g._t + sek
	while is_instance_valid(g) and g._t < t and g.phase != "loppu":
		_kiinni()
		_vastaa(g)
		await get_tree().process_frame


## Jokaisen sotilaan poikkeama paikastaan suuntamieheen nähden (mm: oikealle, taakse).
func _poikkeamat(g: Node3D) -> Array[Vector2]:
	var os: RefCounted = g._os
	var c0: Node3D = g._people[0]
	var kehys := Transform3D(Basis(Vector3.UP, c0.rotation.y), c0.position)
	var ulos: Array[Vector2] = []
	for i in range(1, g.N):
		var d: Vector3 = kehys.affine_inverse() * (g._people[i] as Node3D).position - (os.paikka(i) as Vector3)
		ulos.append((Vector2(d.x, d.z) * 1000.0).round())
	return ulos


func _ohjelma(k: int) -> void:
	main._sulkeiset_kerta = k
	main.day = 1
	main.clock_min = 9.0 * 60.0
	for i in 600:  # varuskunnan rakennus voi kestää hitaalla koneella
		if main._sulkeiset_game == null and main.retki_int != null and "sulkeis_root" in main.retki_int and main.retki_int.sulkeis_root != null:
			break
		await get_tree().process_frame
	_ok(main._start_sulkeiset(true), "O1 ohjelma %d alkaa" % k)
	var g: Node3D = main._sulkeiset_game
	g.auto = true
	if "--pelkonen" in OS.get_cmdline_user_args():
		g.pelkonen_vaarin = 1.0
	var nimi := "o%d" % k
	await _frames(30)
	_peli = g
	_kam.clear()
	_kam_hyppy = 0.0
	_kam_hyppyja = 0
	_ruudut.clear()
	_ruutu_ed = 0
	await _snap(nimi + "_00_alku")
	var ed := -1
	var lahin := INF
	var lahin_t := ""
	var ulkona := 0.0
	var t0 := Time.get_ticks_msec()
	# Komento, aika ja ruutu, jolloin siihen päästiin: jumi löytyy 30 sekunnissa eikä vasta aikarajalla. Kuormitetulla koneella
	# ruutu voi kestää sekunteja (peli etenee silloinkin enintään ruudun verran), joten jumiin vaaditaan myös JUMI_RUUTUJA.
	var f0 := Engine.get_process_frames()
	var edennyt := [-1, t0, f0]
	while is_instance_valid(g) and g.phase != "loppu" and (Time.get_ticks_msec() - t0 < 260000 or Engine.get_process_frames() - f0 < RUUTUJA_YHT):
		if g.komento_i != int(edennyt[0]):
			if g._os.levossa():
				print("PAIKAT ennen komentoa %d: %s" % [g.komento_i, _poikkeamat(g)])
			edennyt = [g.komento_i, Time.get_ticks_msec(), Engine.get_process_frames()]
		elif Time.get_ticks_msec() - int(edennyt[1]) > 30000 and Engine.get_process_frames() - int(edennyt[2]) > JUMI_RUUTUJA:
			print("ohjelma %d jumissa komennossa %d (%s, vaihe %s), tauko %s, valikko %s, vihko %s, aika %.1f" % [k, g.komento_i, g._current, g.phase,
				get_tree().paused, main.menu != null and is_instance_valid(main.menu) and main.menu.visible, main._journal.visible, g._t])
			break
		_kiinni()
		_vastaa(g)
		for i in g.N:
			var a: Vector3 = (g._people[i] as Node3D).position
			ulkona = maxf(ulkona, maxf(absf(a.x) - 11.0, maxf(a.z - 11.0, -5.0 - a.z)))
			for j in range(i + 1, g.N):
				var d := Vector2(a.x - g._people[j].position.x, a.z - g._people[j].position.z).length()
				if d < lahin:
					lahin = d
					lahin_t = "%d ja %d komennossa %s" % [i, j, g._current]
		if g._answered and g.komento_i != ed and g._t - g._exe_t > 0.9:
			ed = g.komento_i
			var id: String = g._current
			await _snap("%s_%02d_%s" % [nimi, ed, id])
			if id in ["ojennus", "lakki_pois", "rukous", "katse_oik", "v_eteen", "kaks", "eteen", "selkaan", "olalle", "lakki_paahan"]:
				await _odota_vastaten(g, 0.7)
				var c: Node3D = g._people[3]
				await _kuva(g, c, "%s_%02d_%s_lahi" % [nimi, ed, id], Vector3(-1.6, 1.5, -2.9), Vector3(0, 1.1, 0))
			elif id in ["kaarto_o", "juoksuun", "paririviin", "riviin", "jonoon", "parijonoon", "poistu", "jarjesty", "eteenpain"]:
				for q in 3:
					await _odota_vastaten(g, 0.8)
					if g.phase == "loppu":
						break
					if g.phase != "toimeenpano" and g.komento_i == ed:
						await _snap("%s_%02d_%s_%d" % [nimi, ed, id, q])
		await get_tree().process_frame
	_ok(g.phase == "loppu" and g.virheet.is_empty(), "O1 ohjelma %d (%s) loppuun: vaihe %s, komento %d/%d, oikein %d/%d, virheet %s" % [k, g._ohj.nimi, g.phase, g.komento_i,
		g._kulku.size(), g.oikein, g.komentoja, g.virheet])
	_ok(lahin > 0.3, "O2 ohjelma %d: sotilaiden lähin väli %.2f m (%s)" % [k, lahin, lahin_t])
	var pahin := 0.0
	var poikkeamat := _poikkeamat(g)
	for v: Vector2 in poikkeamat:
		pahin = maxf(pahin, v.length() / 1000.0)
	print("PAIKAT lopussa: ", poikkeamat)
	_ok(pahin < 0.12, "O3 ohjelma %d: muoto %s%s, suurin poikkeama paikasta %.0f mm" % [k, g._os.muoto, " (nurin)" if g._os.nurin else "", pahin * 1000.0])
	_ok(ulkona < 1.5, "O4 ohjelma %d: kentän reunan yli enintään %.1f m" % [k, ulkona])
	_peli = null
	_ruudut.sort()
	var m := _ruudut.size()
	if m > 0:
		print("RUUDUT ohjelma %d: mediaani %.1f ms, 99 %% alle %.1f ms, pisin %.0f ms, yli 50 ms %d / %d" % [k, _ruudut[m / 2], _ruudut[int(m * 0.99)], _ruudut[m - 1],
		m - _ruudut.bsearch(50.0), m])
	if _nyky == null:
		_ok(_kam_hyppy < 0.05, "O5 ohjelma %d: kameran nykäys enintään %.0f mm ruudussa (%s), yli 30 mm %d kertaa" % [k, _kam_hyppy * 1000.0, _kam_t, _kam_hyppyja])
	await _snap(nimi + "_99_loppu")
	g._finish(false)
	await _frames(20)
	_ok(main._sulkeiset_game == null and main.state == "in_retki", "O1 ohjelma %d: takaisin varuskuntaan" % k)
	main.state = "in_retki"


func _perusliikkeet() -> void:
	var vk: Node3D = main.retki_int
	main.day = 6
	_ok(not main._start_sulkeiset(), "S1 lauantaina ei sulkeisia")
	main.day = 1
	main.clock_min = 9.0 * 60.0
	_ok(main._start_sulkeiset(), "S1 maanantaina klo 9 sulkeiset alkavat")
	var g: Node3D = main._sulkeiset_game
	g.auto = true
	await _frames(30)
	await _snap("alku")
	# S5 lepo: läpimenot ja kuva takaa.
	var me: Node3D = g._people[g.ME]
	var n := Asento.solids(me, g, 1.5)
	_ok(n == 0, "S5 lepoasennossa läpimenoja %d" % n)
	await _kuva(g, me, "lepo_takaa", Vector3(0.3, 1.3, 2.2), Vector3(0, 1.0, 0))
	await _kuva(g, me, "lepo_edesta", Vector3(0.3, 1.3, -2.2), Vector3(0, 1.0, 0))
	var kuvat := {0: "asento", 1: "kaannos", 3: "kaanto", 9: "marssi", 10: "seis", 12: "marssi2", 17: "toinen_kaanto"}
	var vaara_tehty := false
	var ennakoitu := false
	var t0 := Time.get_ticks_msec()
	while g.phase != "loppu" and is_instance_valid(g) and Time.get_ticks_msec() - t0 < 240000:
		_kiinni()
		if g.phase == "valmistava" and not ennakoitu and g.komento_i == 5:
			ennakoitu = true
			g.press("right")  # S3 ennakointi
			print("SULKEISET ennakointi komennossa %d" % g.komento_i)
		elif g.phase == "toimeenpano" and not g._answered and g._t - g._exe_t > 0.25:
			var oikea: String = String(g.KOMENNOT[g._current][2])
			if not vaara_tehty and g.komento_i == 2:
				vaara_tehty = true
				g.press("right" if oikea == "left" else "left")  # S3 väärä liike
				print("SULKEISET väärä liike komennossa %d" % g.komento_i)
			else:
				g.press(oikea)
			if kuvat.has(g.komento_i):
				await get_tree().create_timer(0.5).timeout
				await _snap(kuvat[g.komento_i])
		await get_tree().process_frame
	_ok(g.phase == "loppu", "S2 harjoitus loppuun (vaihe %s, komento %d/%d)" % [g.phase, g.komento_i, g.KULKU.size()])
	var syyt: Array = []
	for v: Array in g.virheet:
		syyt.append(v[1])
	_ok("ennakointi" in syyt and "väärä liike" in syyt, "S3 virheet kirjattu: %s" % [syyt])
	_ok(g.virheet.size() == 2, "S2 muut komennot oikein (virheitä %d, oikein %d/%d)" % [g.virheet.size(), g.oikein, g.komentoja])
	var suunta_ok := true
	for i in g.N:
		if absf(wrapf(float(g._yaw[i]) - PI, -PI, PI)) > 0.01:
			suunta_ok = false
	_ok(suunta_ok, "S4 rivi lopussa kasvot kouluttajaan")
	var mep: Vector3 = (g._people[g.ME] as Node3D).position
	_ok(absf(mep.z) < 0.3 and absf(mep.x - g._x(g.ME)) < 1.6, "S4 rivi palasi paikalleen (z %.2f, x %.2f lähtöpaikasta)" % [mep.z, mep.x - g._x(g.ME)])
	var vali_min := INF
	var vali_max := 0.0
	var suunta_max := 0.0
	for i in g.N - 1:
		var d: float = ((g._people[i + 1] as Node3D).position - (g._people[i] as Node3D).position).length()
		vali_min = minf(vali_min, d)
		vali_max = maxf(vali_max, d)
	for i in g.N:
		suunta_max = maxf(suunta_max, absf(wrapf((g._people[i] as Node3D).rotation.y - PI, -PI, PI)))
	_ok(vali_min > g.DX - 0.12 and vali_max < g.DX + 0.12, "S7 rivin välit lopussa %.2f … %.2f m (alussa %.2f)" % [vali_min, vali_max, g.DX])
	_ok(suunta_max < 0.02, "S7 hahmojen suunta lopussa kouluttajaan (suurin poikkeama %.1f°)" % rad_to_deg(suunta_max))
	await _snap("loppu")
	var grade: String = g.grade()
	g._finish(false)
	await _frames(20)
	_ok(main._sulkeiset_game == null and main.state == "in_retki", "S6 takaisin varuskuntaan (tila %s)" % main.state)
	_ok(("sulkeiset_lapi" in main.tilat.firsts) == (grade != "Uusinta"), "S6 lippu sulkeiset_lapi (%s)" % grade)
	_ok(vk.walker.visible and vk.walker.controls_enabled, "S6 kävelijä ohjattavissa")


func _kuva(g: Node3D, ch: Node3D, nimi: String, off: Vector3, look: Vector3) -> void:
	var cam := Camera3D.new()
	g.add_child(cam)
	cam.fov = 40.0
	var b := ch.global_basis
	cam.look_at_from_position(ch.global_position + b * off, ch.global_position + b * look)
	cam.current = true
	await _snap(nimi)
	g._cam.current = true
	cam.queue_free()
