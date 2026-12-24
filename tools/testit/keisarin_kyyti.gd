extends Node
## Keisarin kyyti Keisarintiellä (#111 idea 1): scripts/keisarin_kyyti_game.gd, vaala.gd _build_keisarintie, main.gd
## _start_keisarin_kyyti, endings.gd "keisarin_kyyti". Ajo: aja.sh scene keisarin_kyyti (kuvat <polku>_kyyti_*.png).
## Tarkistaa: muistotaulu ja ovi Neittävässä Keisarintien varressa, humalassa ei, esittely ja lähtö, pyörän osuma
## kuoppaan (kallistus ja mukavuus), väistö, hevonen pysähtyy kantoon, ojan reuna kallistaa ja kaataa, kura hidastaa,
## kapulasilta kovaa ja hiljaa, liian hidas vauhti, hevosen oma kiihdytys, kaatuneen kyydin loppu (ei legendaarista
## hetkeä), tekoälyn koko matka perille (vähintään hyvä), vaikutukset (hetki, mielihyvä kerran, kello) ja lopetus kesken.

const Game := preload("res://scripts/keisarin_kyyti_game.gd")

var main
var vikoja := 0
var g: CanvasLayer
var fc: Camera3D


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("KK OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_kyyti_" + suffix + ".png")
	return "user://kyyti_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _until(f: Callable, max_frames := 240) -> bool:
	for i in max_frames:
		if f.call():
			return true
		await get_tree().process_frame
	return bool(f.call())


## Kuva vapaalla kameralla kärryn suhteen (rel = paikka ja kohde kärryn kehyksessä) tai maailman pisteestä.
func _shot(suffix: String, pos: Vector3, target: Vector3, rel := true, hud := false) -> void:
	var base: Vector3 = g.rig().position if rel else Vector3.ZERO
	g.set_hud(hud)
	g.set_cam(base + pos, base + target)
	await _frames(3)
	await _snap(suffix)
	g.free_cam()
	g.set_hud(true)


## Tyhjä tienpätkä (ei esteitä eikä vyöhykkeitä) vähintään len metriä alkaen kohdasta from.
func _clear(from: float, need := 14.0) -> float:
	var s := from
	while s < Game.LEN - 60.0:
		var okk := true
		for o: Dictionary in g.obstacles():
			if float(o.z) > s - 4.0 and float(o.z) < s + need + Game.HORSE_Z:
				okk = false
		for zn: Dictionary in g.zones():
			if float(zn.z1) > s - 2.0 and float(zn.z0) < s + need + Game.HORSE_Z + 26.0:
				okk = false
		if okk:
			return s
		s += 1.0
	return -1.0


func _first(kind: String, after := 0.0) -> Dictionary:
	for o: Dictionary in g.obstacles():
		if o.kind == kind and float(o.z) > after and not bool(o.hit):
			return o
	return {}


func _zone(kind: String) -> Dictionary:
	for zn: Dictionary in g.zones():
		if zn.kind == kind:
			return zn
	return {}


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	for k in ["keisarin_kyyti", "keisarin_kyyti_kiitettava", "keisarintie_taulu"]:
		main.tilat.firsts.erase(k)
	main.tilat.add("humala", -1.0)
	main._test_mopo("neittava")
	await _frames(40)
	var vl: Node3D = main.mopo_trip.neittava
	var sp: Vector3 = vl.keisari_spot
	_ok(sp != Vector3.ZERO, "muistotaulun paikka rakennettu %s (alue '%s')" % [sp.round(), vl.alue])
	if sp == Vector3.ZERO:
		return
	var ovi := false
	for d: Dictionary in vl.doors:
		if String(d.get("id", "")) == "keisarintie":
			ovi = true
	_ok(ovi, "ovi 'keisarintie' Neittävän kartalla")
	var lahin := 1e9
	var M: GDScript = load("res://scripts/mokki.gd")
	for r in M.map_data().roads:
		if String(r.get("name", "")) == "Keisarintie":
			for k in r.pts.size() - 1:
				var sp2 := Vector2(sp.x, sp.z)
				lahin = minf(lahin, Geometry2D.get_closest_point_to_segment(sp2, M.to_map2(r.pts[k]), M.to_map2(r.pts[k + 1])).distance_to(sp2))
	_ok(lahin < 6.0 and Vector2(sp.x + 66.0, sp.z + 422.0).length() < 30.0 and vl.code_at(sp.x, sp.z) != vl.WATER,
		"taulu Keisarintien varressa risteyksen lähellä (polulle %.1f m, risteykseen %.1f m)" % [lahin, Vector2(sp.x + 66.0, sp.z + 422.0).length()])
	fc = Camera3D.new()
	fc.far = 2000.0
	fc.fov = 55.0
	main.add_child(fc)
	main._hud.visible = false
	var fw: Vector3 = vl.keisari_dir
	fc.look_at_from_position(vl.to_global(sp - fw * 1.6 + Vector3(0, 1.6, 0)), vl.to_global(sp + fw * 1.9 + Vector3(0, 1.75, 0)), Vector3.UP)
	fc.current = true
	await _frames(12)
	await _snap("taulu")
	fc.look_at_from_position(vl.to_global(sp - fw * 9.0 + Vector3(0, 3.0, 0) + fw.cross(Vector3.UP) * 5.0), vl.to_global(sp + fw * 2.0 + Vector3(0, 1.2, 0)), Vector3.UP)
	await _frames(8)
	await _snap("taulu_kauempaa")
	fc.look_at_from_position(vl.to_global(sp + Vector3(0.5, 45.0, 0.01) - fw * 6.0), vl.to_global(sp - fw * 6.0), Vector3(0, 0, -1))
	await _frames(8)
	await _snap("taulu_kartta")
	# Risteyksestä kärrytietä pitkin: urat ja taulu.
	fc.look_at_from_position(vl.to_global(Vector3(-67.0, vl.h(-67.0, -422.0) + 2.2, -422.0)), vl.to_global(sp + Vector3(0, 0.8, 0)), Vector3.UP)
	await _frames(8)
	await _snap("taulu_risteyksesta")
	if OS.get_environment("KK_VAIN_TAULU") == "1":
		return
	fc.current = false
	main._hud.visible = true
	# Humalassa ei.
	main.tilat.add("humala", 0.6)
	main._on_vaala_door("keisarintie")
	_ok(main._kyyti_game == null and String(main._msg.text).contains("selvin päin"), "humalassa kyytiä ei kuvitella")
	main.tilat.add("humala", -1.0)
	var tila0: String = main.state
	var hetket0: int = int(main.endings.counts.get("keisarin_kyyti", 0))
	main._on_vaala_door("keisarintie")
	g = main._kyyti_game
	_ok(g != null and main.state == "minigame", "muistotaululta alkaa kyyti")
	if g == null:
		return
	g.auto = true
	await _frames(40)
	_ok(g.state().phase == "alku", "alussa esittely")
	await _snap("alku")
	await _shot("lahi_hevonen_sivu", Vector3(-4.6, 1.5, -3.3), Vector3(0, 1.1, -3.3))
	await _shot("lahi_hevonen_etu", Vector3(-1.6, 1.7, -7.2), Vector3(0, 1.3, -3.6))
	await _shot("lahi_hevonen_paa", Vector3(-1.5, 2.0, -5.3), Vector3(0, 1.7, -4.5))
	await _shot("lahi_kiesit_sivu", Vector3(3.6, 1.6, 0.2), Vector3(0, 1.0, -0.2))
	await _shot("lahi_matkustajat", Vector3(-1.2, 1.9, -2.3), Vector3(0, 1.5, 0.3))
	await _shot("lahi_keisari", Vector3(1.3, 1.9, -1.2), Vector3(0.28, 1.6, 0.3))
	await _shot("lahi_takaa", Vector3(0.5, 2.3, 3.2), Vector3(0, 1.3, -1.0))
	await _shot("lahi_ylta", Vector3(0, 9.0, -1.5), Vector3(0, 0, -1.6))
	g.start_drive()
	await _frames(40)
	_ok(g.state().phase == "ajo" and float(g.state().s) > 0.5, "kyyti lähtee liikkeelle")
	await _snap("ajo")
	await _shot("lahi_ravi_sivu", Vector3(-4.6, 1.4, -3.3), Vector3(0, 1.1, -3.0))
	# Rata: jokaisesta esterivistä pääsee ohi vähintään 0,15 m pelivaralla (pyörät ja hevonen), ojaan menemättä.
	var umpi := 0
	var rivit := 0
	var obs: Array = g.obstacles()
	var oi := 0
	while oi < obs.size():
		var row: Array = [obs[oi]]
		while oi + 1 < obs.size() and absf(float(obs[oi + 1].z) - float(row[0].z)) < 3.0:
			oi += 1
			row.append(obs[oi])
		oi += 1
		rivit += 1
		var paasee := false
		for xi in 69:
			var cx := -1.7 + xi * 0.05
			var vapaa := true
			for ob: Dictionary in row:
				for sd: float in [-1.0, 1.0]:
					if absf(cx + sd * Game.WHEEL_X - float(ob.x)) < float(ob.r) + 0.15:
						vapaa = false
				if ob.kind != "kuoppa" and absf(cx - float(ob.x)) < float(ob.r) + 0.3:
					vapaa = false
			if vapaa:
				paasee = true
		if not paasee:
			umpi += 1
			print("KK umpirivi z=%.0f %s" % [float(row[0].z), row])
	_ok(umpi == 0 and rivit >= 20, "kaikista %d esterivistä pääsee ohi osumatta" % rivit)
	# Hevonen kiihdyttää itsestään.
	var cl := _clear(10.0)
	g.set_drive(cl, 0.0, 4.0)
	await _frames(60)
	_ok(float(g.state().v) > 4.05 and int(g.state().hits) == 0, "hevonen kiihdyttää itsestään (%.2f m/s)" % float(g.state().v))
	# Liian hidas: keisari hoputtaa ja mukavuus laskee.
	g.set_drive(cl, 0.0, 1.5)
	g.test_gas = -1.0
	var c0: float = g.state().comfort
	# Repliikki voi olla jäljellä jo edellisestä vaiheesta, joten odotetaan myös mukavuuden laskua.
	await _until(func() -> bool: return String(g.state().narr).contains("Keisari") and float(g.state().comfort) < c0, 500)
	g.test_gas = 0.0
	_ok(float(g.state().comfort) < c0 and String(g.state().narr).contains("Keisari"), "käyntivauhti kyllästyttää keisarin ('%s')" % g.state().narr)
	# Kuoppa oikean pyörän alle.
	var o := _first("kuoppa")
	g.set_drive(float(o.z) - 6.0, float(o.x) - Game.WHEEL_X, 4.4)
	await _frames(30)
	await _snap("kuoppa_edessa")
	var h0: int = g.state().hits
	c0 = g.state().comfort
	_ok(await _until(func() -> bool: return int(g.state().hits) > h0, 240), "oikea pyörä osuu kuoppaan")
	_ok(float(g.state().tilt) > 0.2 and float(g.state().comfort) < c0 and String(g.state().narr).contains("Oikea"), "osuma kallistaa oikealle ja vie mukavuutta (kallistus %.2f)" % float(g.state().tilt))
	await _frames(4)
	await _snap("osuma")
	await _shot("lahi_kallistus", Vector3(0.0, 1.6, 4.2), Vector3(0, 1.0, 0))
	# Väistö: seuraava este ohitetaan ilman osumaa.
	o = _first("kuoppa", float(g.state().s) + 8.0)
	var vx := float(o.x) + (1.45 if float(o.x) < 0.0 else -1.45)
	vx = clampf(vx, -1.5, 1.5)
	var muita := false
	for o2: Dictionary in g.obstacles():
		if o2 != o and absf(float(o2.z) - float(o.z)) < 3.0:
			muita = true
	g.set_drive(float(o.z) - 3.0, vx if not muita else float(o.x), 4.4)
	h0 = g.state().hits
	await _until(func() -> bool: return float(g.state().s) > float(o.z) + 1.5, 240)
	_ok(int(g.state().hits) == h0, "este pyörien välistä tai sivusta ohi ilman osumaa")
	# Hevonen ei astu kannon päälle.
	o = _first("kanto", float(g.state().s))
	g.set_drive(float(o.z) - Game.HORSE_Z - 3.0, float(o.x), 4.4)
	await _frames(20)
	await _snap("kanto_edessa")
	_ok(await _until(func() -> bool: return float(g.state().v) <= 1.3, 240) and String(g.state().narr).contains("kanto"), "hevonen pysähtyy kannon eteen ('%s')" % g.state().narr)
	# Kura hidastaa.
	var zn := _zone("kura")
	g.set_drive(float(zn.z0) - 12.0, 0.0, 4.4)
	await _frames(20)
	await _snap("kura_edessa")
	g.set_drive(float(zn.z0) + 0.5, 0.0, 4.4)
	await _frames(60)
	_ok(float(g.state().v) < 3.6, "kura hidastaa (%.2f m/s)" % float(g.state().v))
	# Kapulasilta: kovaa tärisee, hiljaa ei.
	zn = _zone("silta")
	g.set_drive(float(zn.z0) - 12.0, 0.0, 3.2)
	await _frames(20)
	await _snap("silta_edessa")
	g.set_drive(float(zn.z0) - 2.5, 0.0, 3.3)
	c0 = g.state().comfort
	await _until(func() -> bool: return float(g.state().s) > float(zn.z0) + 2.5, 240)
	await _snap("sillalla")
	await _shot("lahi_silta", Vector3(-5.5, 2.2, 3.0), Vector3(0, 0.6, -2.0))
	await _until(func() -> bool: return float(g.state().s) > float(zn.z1) + 0.5, 300)
	_ok(absf(float(g.state().comfort) - c0) < 0.005, "hiljaa sillan yli: mukavuus säilyy (%.3f -> %.3f, vauhti %.2f)" % [c0, float(g.state().comfort), float(g.state().v)])
	g.set_drive(float(zn.z0) - 2.5, 0.0, 6.0)
	g.test_gas = 1.0
	c0 = g.state().comfort
	await _until(func() -> bool: return float(g.state().s) > float(zn.z1) + 0.5, 240)
	g.test_gas = 0.0
	_ok(float(g.state().comfort) < c0 - 0.03 and float(g.state().comfort) > c0 - 0.4, "kovaa sillan yli: kapulat hakkaavat (mukavuus %.2f -> %.2f)" % [c0, float(g.state().comfort)])
	# Kyläläiset aukealla.
	g.set_drive(232.0, 0.0, 4.0)
	await _frames(10)
	await _snap("aukea")
	await _shot("lahi_kansa", Vector3(0.5, 1.6, -238.0), Vector3(-3.6, 1.0, -243.6), false)
	# Ojan reuna kallistaa ja kaataa.
	cl = _clear(float(g.state().s) + 30.0, 30.0)
	if cl < 0.0:
		cl = _clear(10.0, 30.0)
	g.set_drive(cl, 2.2, 4.4)
	g.test_steer = 1.0
	_ok(await _until(func() -> bool: return bool(g.state().tipped), 400), "ojan reunalla ajaminen kaataa kyydin")
	g.test_steer = 0.0
	_ok(g.state().phase == "kaatui", "kaatumisen jälkeen ajo loppuu")
	await _frames(50)
	await _snap("kaatui")
	await _shot("lahi_kaatui", Vector3(0.0, 1.8, 4.6), Vector3(0, 0.9, 0))
	await _shot("lahi_kaatui_etu", Vector3(-2.5, 1.8, -7.0), Vector3(0, 1.0, -1.5))
	g.press_end()
	await _frames(10)
	await _snap("loppu_kaatui")
	g.press_end()
	await _frames(5)
	_ok(main._kyyti_game == null and main.state == tila0 and String(main._msg.text).contains("kaatui"), "kaatunut kyyti palauttaa taululle ('%s')" % main._msg.text)
	_ok(int(main.endings.counts.get("keisarin_kyyti", 0)) == hetket0, "kaatuneesta kyydistä ei legendaarista hetkeä")
	# Tekoäly ajaa koko matkan (nopeutettuna), välillä kuvia.
	var kello0: float = main.clock_min
	var mieli0: float = main.mielihyva
	main._start_keisarin_kyyti(true)
	g = main._kyyti_game
	g.auto = true
	await _frames(5)
	g.start_drive()
	g.bot = true
	var guard := 0
	var kuvat := {90.0: "ajo_b", 200.0: "ajo_c", 330.0: "ajo_d"}
	while g.state().phase == "ajo" and guard < 6000:
		guard += 1
		for i in 4:
			if g.state().phase == "ajo":
				g.tick(1.0 / 60.0)
		await get_tree().process_frame
		for ks: float in kuvat.keys():
			if float(g.state().s) > ks:
				await _frames(2)
				await _snap(kuvat[ks])
				kuvat.erase(ks)
	var st: Dictionary = g.state()
	print("KK tekoäly: s %.0f, osumia %d, mukavuus %.2f, arvosana %s, aika %.0f s, kaatui %s, menetykset %s" % [float(st.s), int(st.hits), float(st.comfort), st.grade, float(st.time), st.tipped, st.loss])
	print("KK kello: alku %.1f, pelin alku %.1f, nyt %.1f" % [kello0, main._kyyti_kello, main.clock_min])
	_ok(st.phase == "perilla" and not bool(st.tipped), "tekoäly pääsee perille kaatumatta")
	_ok(float(st.comfort) >= 0.55 and int(st.hits) <= 5, "tekoälyn kyyti vähintään hyvä (mukavuus %.2f, osumia %d)" % [float(st.comfort), int(st.hits)])
	_ok(float(st.time) > 60.0 and float(st.time) < 150.0, "matka kestää 1–2,5 min (%.0f s)" % float(st.time))
	await _until(func() -> bool: return float(g.state().v) < 0.05, 400)
	await _snap("perilla")
	await _shot("lahi_ranta", Vector3(-7.0, 3.0, 6.0), Vector3(1.0, 0.8, -8.0))
	await _shot("lahi_vene", Vector3(-3.0, 2.4, -(Game.LEN + 2.0)), Vector3(2.9, 0.2, -(Game.LEN + 10.5)), false)
	g.press_end()
	await _frames(15)
	_ok(g.state().phase == "loppu", "perillä tulos")
	await _snap("loppu")
	var arvosana: String = g.state().grade
	g.press_end()
	await _frames(5)
	_ok(main._kyyti_game == null and main.state == tila0, "kyydin jälkeen takaisin taululle (tila %s)" % main.state)
	print("KK kello lopussa %.1f" % main.clock_min)
	_ok(main.clock_min >= kello0 + 19.9 and main.clock_min < kello0 + 22.0, "kello +20 min (%.1f)" % (main.clock_min - kello0))
	_ok(String(main._msg.text).contains(arvosana.to_lower()), "viesti kertoo arvosanan ('%s')" % main._msg.text)
	_ok(int(main.endings.counts.get("keisarin_kyyti", 0)) == hetket0 + 1 and main.mielihyva == minf(100.0, mieli0 + 5.0), "legendaarinen hetki kirjattu ja mielihyvä +5")
	await _frames(40)
	await _snap("jalkeen")
	# Toinen kerta: hetki kirjataan, mielihyvä vain kerran.
	var mieli1: float = main.mielihyva
	main._start_keisarin_kyyti(true)
	g = main._kyyti_game
	g.auto = true
	await _frames(5)
	g.start_drive()
	g.set_drive(Game.LEN - 23.0, 0.0, 3.0)
	await _until(func() -> bool: return g.state().phase == "perilla", 120)
	g.press_end()
	g.press_end()
	await _frames(5)
	_ok(main.mielihyva == mieli1 and int(main.endings.counts.get("keisarin_kyyti", 0)) == hetket0 + 2, "uusinta kirjaa hetken, mutta mielihyvä vain kerran")
	# Lopetus kesken.
	main._start_keisarin_kyyti(true)
	g = main._kyyti_game
	g.auto = true
	await _frames(10)
	g.quit()
	await _frames(5)
	_ok(main._kyyti_game == null and main.state == tila0 and String(main._msg.text).contains("katkesi"), "lopetus kesken palauttaa taululle")
	print("KK valmis, vikoja ", vikoja)
