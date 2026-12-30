extends RefCounted
## Laulupelin (scripts/laulu_game.gd) testi kaikissa karaokepaikoissa. main.gd kohtaukset:
##   aja.sh scene karaokeaito --paikka=siitari|taneli|olohuone   valikko, jokainen kappale botilla, kuvat ja mittaukset
##   aja.sh scene karaokesim                                      vaikeus: ihmismäinen botti kolmella taitotasolla (ei kuvia)
## Tuparien karaoke: scene tuparit, Helenan duetto: scene tarina_helena.

const Ruutu := preload("res://tools/testit/ruutu.gd")


static func _paikalle(m: Node3D, paikka: String) -> void:
	if paikka == "taneli":
		m._enter_taneli()
	else:
		m._start_mopo()
		m.mopo_trip.mopo.position = m.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
		for i in 10:
			await m.get_tree().physics_frame
		m.mopo_trip.stop()
		m._on_mopo_arrived()
	m._note.visible = false
	m.clock_min = 19.0 * 60.0  # valomerkki ei keskeytä
	for i in 5:
		await m.get_tree().process_frame


static func _valikko(m: Node3D, paikka: String) -> CanvasLayer:
	m.money = 50.0
	if paikka == "taneli":
		m._on_taneli_acted("karaoke")
	else:
		m._on_siitari_acted("karaoke")
	return m._karaoke_game()


## Botti laulaa kappaleen loppuun. o: virhe (puolisävelaskelia), humala, nopeus, viive ja huti (ihmismäinen botti),
## kuvat {nimi: aika s} ja polku. Palauttaa mittaukset.
static func laula(m: Node3D, kg: CanvasLayer, o: Dictionary) -> Dictionary:
	var lg: CanvasLayer = kg.laulu
	var sali: Node3D = lg.lava
	var kuvat: Dictionary = o.get("kuvat", {}).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var tulos := {"s": -1.0, "sakeet": {}, "kasi": INF, "laulaa": -200.0, "tauko": -200.0, "kierto": 1.0, "ilma": 1.0, "suu": [1.0, 0.0]}  # suu = avauksen pienin ja suurin arvo laulaessa
	var sakeet: Array = lg._sakeet  # lg vapautuu heti lopetettuaan
	lg.finished.connect(func(s: float) -> void: tulos.s = s)
	lg.botti = true
	lg.drunk = o.get("humala", 0.0)
	var nopeus: float = o.get("nopeus", 1.0)
	if nopeus > 1.0:
		if not lg._synt:
			lg._saestys.stop()  # raita ei seuraa nopeutettua kelloa
		Engine.time_scale = nopeus
	var viive: float = o.get("viive", 0.0)
	var heitto := {}
	var hiljaa_t := 0.0
	lg.botti_ohjaus = func() -> void:
		var t: float = lg._t - viive
		var ni: int = lg.nuotti(t)
		if ni >= 0:
			if not heitto.has(ni):
				heitto[ni] = rng.randfn(0.0, o.get("hajonta", 0.0)) + (3.0 if rng.randf() < o.get("huti", 0.0) else 0.0)
			lg.botti_savel = lg.savel(lg._n[ni], t) + o.get("virhe", 0.0) + float(heitto[ni])
		lg.botti_laulaa = ni >= 0
	while is_instance_valid(lg) and not lg._done:
		await m.get_tree().process_frame
		if not is_instance_valid(lg) or lg._done:
			break
		tulos.ilma = minf(tulos.ilma, lg._ilma)
		var suu: Node = lg._laulavat()[0].get("ilmeet")
		if lg._laulaa and suu != null:
			var auki: float = suu.arvo("suu_auki")
			tulos.suu = [minf(tulos.suu[0], auki), maxf(tulos.suu[1], auki)]
		if sali != null:
			var c: Node3D = sali.walker._body
			var mk: Vector3 = lg.paikka.mikki
			for luu: String in ["hand_l", "hand_r", "middle_03_l", "middle_03_r", "index_03_l", "index_03_r"]:
				if c.skeleton.find_bone(luu) >= 0:
					var p: Vector3 = sali.to_local(c.to_global(c.bone_position(luu)))
					tulos.kasi = minf(tulos.kasi, Vector2(p.x - mk.x, p.z - mk.z).length() - 0.02)
		if not lg._synt and nopeus == 1.0:
			var tb := AudioServer.get_bus_index("Laulu")
			hiljaa_t = 0.0 if lg._laulaa else hiljaa_t + m.get_process_delta_time()
			if lg._laulaa:
				tulos.laulaa = maxf(tulos.laulaa, AudioServer.get_bus_peak_volume_left_db(tb, 0))
				tulos.kierto = maxf(tulos.kierto, lg._fx.pitch_scale)
			elif hiljaa_t > 0.4:
				tulos.tauko = maxf(tulos.tauko, AudioServer.get_bus_peak_volume_left_db(tb, 0))
		for kn: String in kuvat.keys():
			if (kn == "hurma" and lg._sali_t > 0.0 and lg._sali_t < 1.6) or (kn != "hurma" and lg._t >= float(kuvat[kn])):
				kuvat.erase(kn)
				await Ruutu.kuva(m, String(o.polku).replace(".png", "_%s_%s.png" % [o.nimi, kn]))
				break
	Engine.time_scale = 1.0
	for sk: Dictionary in sakeet:
		tulos.sakeet[sk.arvio] = tulos.sakeet.get(sk.arvio, 0) + 1
	await m.get_tree().create_timer(0.6).timeout
	return tulos


static func aja(m: Node3D, polku: String) -> void:
	var paikka := "siitari"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--paikka="):
			paikka = arg.substr(9)
	if paikka == "olohuone":
		await _olohuone(m, polku)
		return
	await _paikalle(m, paikka)
	var kg := _valikko(m, paikka)
	print("KARAOKE valikko: %s, rahaa %.2f" % [str(kg.menu_titles.map(func(e: Array) -> String: return e[1])), m.money])
	for i in 4:
		await m.get_tree().process_frame
	await Ruutu.kuva(m, polku.replace(".png", "_valikko.png"))
	var ajot := [
		[0, {"nimi": "oma", "kuvat": {"alku": 0.8, "sae": 6.5, "hurma": 0.0}}],
		[1, {"nimi": "seppo", "kuvat": {"sae": 8.2, "kerto": 36.0}, "nopeus": 4.0}],
		[2, {"nimi": "kaduilla", "kuvat": {"sae": 9.0, "kerto": 42.0}}],
		[2, {"nimi": "ohi", "virhe": 2.6, "nopeus": 4.0}],
		[0, {"nimi": "kanni", "humala": 0.8, "nopeus": 4.0}],
	]
	for a: Array in ajot:
		if kg == null:
			kg = _valikko(m, paikka)
		kg._choose(a[0])
		var o: Dictionary = a[1]
		o.polku = polku
		var r: Dictionary = await laula(m, kg, o)
		kg = null
		print("LAULU %s %s: tulos %.2f, säkeet %s, ilma alimmillaan %.2f, käsi telineestä %.3f m, väylä %.0f / tauolla %.0f dB, vääntö %.3f" % [
			paikka, o.nimi, r.s, r.sakeet, r.ilma, r.kasi, r.laulaa, r.tauko, r.kierto])
		print("SUU %s %s: avaus laulaessa %.2f–%.2f" % [paikka, o.nimi, r.suu[0], r.suu[1]])
		if r.suu[1] < 0.3 or r.suu[1] - r.suu[0] < 0.2:
			print("TESTI VIKA %s %s: laulajan suu ei liiku" % [paikka, o.nimi])
		var puhdas: bool = not o.nimi in ["ohi", "kanni"]
		if puhdas != (r.s >= m.KARAOKE_RAIKUU):
			print("TESTI VIKA %s %s: tulos %.2f" % [paikka, o.nimi, r.s])
		if r.kasi < 0.03:
			print("TESTI VIKA %s: laulaja koskee mikkitelineeseen (%.3f m)" % [paikka, r.kasi])
		if o.nimi == "kaduilla" and (r.laulaa < -40.0 or r.tauko > -45.0 or r.kierto > 1.12):
			print("TESTI VIKA %s: lauluraita ei seuraa laulamista" % paikka)
		var sali: Node3D = m.taneli_int if paikka == "taneli" else m.siitari_int
		if sali.hurma != 0.0 or not sali.walker._cam.current or CamCtl.free_mouse or not sali.walker.is_physics_processing():
			print("TESTI VIKA %s laulun jälkeen: hurma %.1f, kamera %s, hiiri %s" % [paikka, sali.hurma, sali.walker._cam.current, CamCtl.free_mouse])
	print("KARAOKE lopuksi: viesti '%s', tila %s" % [m._msg.text.replace("\n", " "), m.state])


## Karaokeilta naisen olohuoneessa (ilta_karaoke.gd): kolme vuoroa, tekoäly laulaa kaikki.
static func _olohuone(m: Node3D, polku: String) -> void:
	m._start_mopo()
	m._note.visible = false
	for i in 10:
		await m.get_tree().process_frame
	m._act_begin()  # kuten oven koputus (main.gd _kolmio_knock): mopon kamera ei vie kuvaa
	for n: Node3D in [m.mopo_trip, m.mopo_trip.vaala]:
		n.visible = true  # pelissä ollaan Vaalassa; testi alkaa Neittävältä, jolloin Vaala (ja halli sen lapsena) on piilossa
	m._kolmio_kiva("vaala", "karaoke")
	var g: CanvasLayer = m._rasva_game
	g.auto = true
	g._rng.seed = 42
	var otettu := {}
	Engine.time_scale = 3.0
	var alku := Time.get_ticks_msec()
	while is_instance_valid(g) and g._phase != "loppu" and Time.get_ticks_msec() - alku < 120000:
		await m.get_tree().process_frame
		if g._phase == "laulu" and g._kg != null and g._kg.laulu._t > 6.0 and not otettu.has(g._turn):
			otettu[g._turn] = true
			await Ruutu.kuva(m, polku.replace(".png", "_olohuone_vuoro%d.png" % g._turn))
	Engine.time_scale = 1.0
	print("OLOHUONE kamera %s, nykyinen %s, tila %s" % [g._cam.current, m.get_viewport().get_camera_3d(), m.state])
	if not g._cam.current:
		print("TESTI VIKA olohuoneen kamera ei ole käytössä")
	print("LAULU olohuone: pisteet %s, vaihe %s, kuvia %d" % [g._scores.map(func(s: float) -> int: return roundi(s * 100.0)), g._phase, otettu.size()])
	if g._phase != "loppu" or otettu.size() != 3 or g._scores[0] < 0.7 or g._scores.any(func(s: float) -> bool: return s < 0.3):
		print("TESTI VIKA olohuoneen karaoke")


static func sim(m: Node3D) -> void:
	await _paikalle(m, "siitari")
	for i in 3:
		for lv: Array in [["hyvä", 0.05, 0.5, 0.02], ["keskiverto", 0.1, 1.0, 0.12], ["rento", 0.16, 1.5, 0.3]]:
			var kg := _valikko(m, "siitari")
			kg._choose(i)
			var r: Dictionary = await laula(m, kg, {"nopeus": 8.0, "viive": lv[1], "hajonta": lv[2], "huti": lv[3]})
			print("KARAOKESIM %-20s %-11s: pisteet %3d %%, säkeet %s" % [kg._title if is_instance_valid(kg) else str(i), lv[0], roundi(r.s * 100.0), r.sakeet])
