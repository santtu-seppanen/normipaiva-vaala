extends RefCounted
## Vaala–Jaalanka-ralli: aja.sh scene ralli [--osa=kuvat|ajo] [--auto=0..2] (main.gd). ajo: botti ajaa koko matkan nopeutettuna (tulos,
## sakot, osumat, pinta tien yläpuolella). kuvat: auton valinta, ohjaamo, takakuva ja maisemat kiinteistä kohdista, maali.

const Ruutu := preload("res://tools/testit/ruutu.gd")


static func _arvo(nimi: String, oletus: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % nimi):
			return a.substr(nimi.length() + 3)
	return oletus


static func aja(m: Node3D, polku: String) -> void:
	var osa := _arvo("osa", "kuvat")
	var t := m.get_tree()
	m._note.visible = false
	m._start_mopo()
	for i in 10:
		await t.process_frame
	m.mopo_trip.set_world("vaala")
	m.mopo_trip.mopo.position = m.mopo_trip.vaala.siitari_park + Vector3(0, 0.5, 0)
	for i in 10:
		await t.process_frame
	m.money = 100.0
	m.clock_min = 12.0 * 60.0
	for i in 20:
		await t.process_frame
	print("RALLI alue '%s', ovi %s" % [m.mopo_trip.alue, m.mopo_trip.vaala.doors.any(func(d: Dictionary) -> bool: return d.id == "ralli")])
	var ms := Time.get_ticks_msec()
	m._on_vaala_door("ralli")
	var g: Node3D = m._ralli
	if g == null:
		print("TESTI VIKA ralli ei alkanut: %s" % m._msg.text)
		return
	while is_instance_valid(g) and g._vaihe == "lataus" and Time.get_ticks_msec() - ms < 120000:
		await t.process_frame
	print("RALLI rakennettu %d ms, reitti %.0f m, hidasteita %d, nuotteja %d, paaleja %d, tavoite %.0f s" % [Time.get_ticks_msec() - ms, g.maailma.r.size() * g.maailma.step,
		g.hidasteet.size(), g.nuotit.size(), g._paalit.size(), g._tavoite[-26]])
	for n: Dictionary in g.nuotit:
		if n.laji in ["vasen", "oikea"]:
			print("NUOTTI %5.0f m %s" % [n.i * 4.0, n.teksti])
	_tarkista_pinta(g)
	g._vaihda_auto(int(_arvo("auto", "0")))
	if osa == "ajo":
		await _ajo(m, g)
	elif osa == "paikat":
		await _paikat(m, g, polku)
	else:
		await _kuvat(m, g, polku)


## Maasto ei saa nousta tien läpi: verkon korkeus tien kohdalla alle ajopinnan.
static func _tarkista_pinta(g: Node3D) -> void:
	var mw: Node3D = g.maailma
	var pahin := -INF
	var kohta := 0
	for i in range(mw.oma_alku + 4, mw.r.size() - 4, 3):
		for s: float in [-0.95, 0.0, 0.95]:
			var p: Vector3 = mw.kohta(i) + mw.sivu(i) * s * float(mw.r[i][3])
			var e: float = mw._oma_h(p.x, p.z) - float(mw.r[i][1])
			if e > pahin:
				pahin = e
				kohta = i
	print("RALLI maasto tien pintaan nähden enintään %.2f m (näyte %d)" % [pahin, kohta])
	if pahin > -0.02:
		print("TESTI VIKA maasto nousee tien läpi")


static func _ajo(m: Node3D, g: Node3D) -> void:
	var t := m.get_tree()
	g.autopilotti = true
	g.botti_taso = float(_arvo("taso", "1.0"))
	var ms := Time.get_ticks_msec()
	var tulos := {}
	g.finished.connect(func(r: Dictionary) -> void: tulos.merge(r, true))
	Engine.time_scale = 6.0
	var ed := -1
	var lyhyt := _arvo("lyhyt", "") != ""
	var lt := -1.0
	while is_instance_valid(g) and tulos.is_empty() and Time.get_ticks_msec() - ms < 150000:
		await t.process_frame
		if not is_instance_valid(g):
			break
		if lyhyt and g._vaihe == "ajo" and g.rk[0] < 62.0 and g.aika > lt + 0.5:
			lt = g.aika
			print("MUTKA %.1f s i %.0f sivu %.1f u %.1f w %.1f kn %.2f ohj %.2f laji %d osumia %d" % [g.aika, g.rk[0], g.rk[1], g.u, g.w, g.kn, g.ohjaus, g.laji, g.osumat])
		if lyhyt and g.rk[0] > 62.0:
			print("RALLI risteyksestä ulos %.1f s (tavoite %.1f)" % [g.aika, g._tavoite[62]])
			Engine.time_scale = 1.0
			return
		var km := int(g.rk[0] * 4.0 / 1000.0) if g.rk[0] > 250.0 else -int(g.rk[0] * 4.0 / 100.0)
		if km != ed and g._vaihe == "ajo":
			ed = km
			print("RALLI %2d km: %.0f s (tavoite %.0f), %.0f km/h, sivu %.1f, osumia %d, palautuksia %d, vauriot %.2f, Civic %+.0f m" % [km, g.aika, g._tavoite[int(g.rk[0])], g.u * 3.6, g.rk[1], g.osumat, g.palautuksia, g.vauriot, (g.vastus.s - g.rk[0]) * 4.0])
	Engine.time_scale = 1.0
	print("RALLI tulos: %s" % [{"aika": tulos.get("aika"), "sija": tulos.get("sija"), "sakko": tulos.get("sakko"), "paalit": tulos.get("paalit"), "palautuksia": tulos.get("palautuksia"), "huippu": tulos.get("huippu")}])
	if tulos.get("aika", 0.0) <= 0.0:
		print("TESTI VIKA botti ei päässyt maaliin")
	for i in 10:
		await t.process_frame
	print("RALLI jälkeen: tila %s, viesti '%s', Vaala näkyy %s" % [m.state, m._msg.text.replace("\n", " "), m.mopo_trip.vaala.visible])
	if m._ralli != null or m.state == "ralli":
		print("TESTI VIKA ralli ei purkautunut")


## --osa=paikat "--kohdat=nimi:x:z:korkeus:kohde_x:kohde_z:kohde_korkeus:fov;...": kuvat vapaista kohdista (korkeudet maasta).
static func _paikat(m: Node3D, g: Node3D, polku: String) -> void:
	g.set_process(false)
	g._ui.visible = false
	var mw: Node3D = g.maailma
	for k in _arvo("kohdat", "").split(";", false):
		var o := k.split(":")
		var f := func(i: int) -> float: return o[i].to_float()
		var p := Vector3(f.call(1), mw._oma_h(f.call(1), f.call(2)) + f.call(3), f.call(2))
		var a := Vector3(f.call(4), mw._oma_h(f.call(4), f.call(5)) + f.call(6), f.call(5))
		g._cam.transform = Transform3D(Basis.looking_at(a - p, Vector3.UP), p)
		g._cam.fov = f.call(7)
		for i in 10:
			await m.get_tree().process_frame
		await Ruutu.kuva(m, polku.replace(".png", "_%s.png" % o[0]))


static func _kuvat(m: Node3D, g: Node3D, polku: String) -> void:
	var t := m.get_tree()
	var ota := func(nimi: String) -> void:
		for i in 8:
			await t.process_frame
		await Ruutu.kuva(m, polku.replace(".png", "_%s.png" % nimi))
	await ota.call("valinta")
	# Lähtöviiva: molemmat autot, Civic edestä, sivulta ja takaa.
	g.set_process(false)
	var c: Node3D = g.vastus
	for q: Array in [["civic_edesta", Vector3(-2.4, 1.3, -4.6)], ["civic_kylki", Vector3(-4.6, 1.2, -0.4)], ["civic_takaa", Vector3(-1.8, 1.6, 4.4)], ["lahtoviiva", Vector3(1.8, 2.6, -8.5)]]:
		var cp: Vector3 = c.transform * (q[1] as Vector3)
		g._cam.transform = Transform3D(Basis.looking_at(c.transform * Vector3(0.0 if q[0] != "lahtoviiva" else 1.7, 0.7, 0) - cp, Vector3.UP), cp)
		g._cam.fov = 50.0
		await ota.call(q[0])
	g.set_process(true)
	print("RALLI biisi '%s', soi %s, Civicissä soi %s" % [g._biisi_nimi(), g._soitin.playing, c.musiikki.playing])
	if not g._soitin.playing or not c.musiikki.playing:
		print("TESTI VIKA automankka ei soi")
	g._vaihe = "ajo"
	g._t = 0.0
	g.autopilotti = true
	g.aika = 61.3
	var mw: Node3D = g.maailma
	var hd: Dictionary = g.hidasteet[1]
	for k: Array in [["lahto", 3, 0], ["kyla", 260, 2], ["sauma", mw.oma_alku - 12, 2], ["risteys", 505, 0], ["hidaste", int(hd.i) - 16, 0], ["hidaste_taka", int(hd.i) - 10, 2],
			["pelto", 1500, 1], ["puolivali", 2100, 0], ["loppu", mw.r.size() - 70, 0], ["maali", mw.r.size() - 48, 2]]:
		g._paikoilleen(k[1], 1.2)
		c.s = float(k[1]) + 3.5
		c.siv = -1.6
		c.v = 24.0
		g._kam = k[2]
		g.u = 24.0
		while g._nuotti_i > 0 and g.nuotit[g._nuotti_i - 1].i > k[1]:
			g._nuotti_i -= 1
		g._viesti_t = 0.0
		await ota.call(k[0])
	for k: int in [1, 2]:  # muiden autojen ohjaamot
		g._vaihda_auto(k)
		g._paikoilleen(1500)
		g._kam = 0
		g.u = 30.0
		g._viesti_t = 0.0
		await ota.call("hytti%d" % k)
	g._vaihda_auto(0)
	g._paikoilleen(int(hd.i) - 5)
	g._kam = 2
	g.u = 9.0
	g._viesti_t = 0.0
	await ota.call("paalit")
	if not g._elaimet.is_empty():
		var e: Dictionary = g._elaimet[0]
		g._paikoilleen(int(e.i) - 5)
		g._kam = 1
		g.u = 6.0
		g._viesti_t = 0.0
		e.x = float(e.sg) * 5.0
		await ota.call("hirvi")
	g.set_process(false)
	var pi: Vector3 = Vector3(8359.5, 0, -5974.0) + Vector3(0.912, 0, -0.41) * 1.0
	pi.y = mw.h(pi.x, pi.z) + 1.7
	var pk: Node3D = m.mopo_trip.vaala.get_node("Ralli")
	g._cam.transform = Transform3D(Basis.looking_at(pk.position + Vector3(0, 1.3, 0) - pi, Vector3.UP), pi)
	g._cam.fov = 60.0
	await ota.call("piste")
	g.set_process(true)
	g.aika = 455.0
	g._paikoilleen(mw.r.size() - 27)
	g.u = 20.0
	var ms := Time.get_ticks_msec()
	while g._maali_kuva < 0.3 and Time.get_ticks_msec() - ms < 20000:
		await t.process_frame
	g.set_process(false)  # hitaalla koneella ruutu voi kestää sekunnin: peli ehti loppua ja vapautua kesken kuvauksen
	await ota.call("ihme")
	g._vaihe = "valmis"
	g._ui.queue_redraw()
	var ih: Node3D = mw.ihme_solmu
	for q: Array in [["ihme_edesta", Vector3(-9, 4.5, 47), Vector3(-9.5, 3.0, 16)], ["ihme_vasen", Vector3(-34, 5, 38), Vector3(-12, 2.5, 18)], ["ihme_ylha", Vector3(-10, 60, 60), Vector3(-10, 0, 12)]]:
		var p: Vector3 = ih.position + ih.basis * (q[1] as Vector3)
		var a: Vector3 = ih.position + ih.basis * (q[2] as Vector3)
		g._cam.transform = Transform3D(Basis.looking_at(a - p, Vector3.UP), p)
		g._cam.fov = 50.0
		await ota.call(q[0])
