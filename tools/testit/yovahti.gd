extends Node
## Esan yövahti (rikos/porukka_yo.gd, yovahti_game.gd, docs/tarinarunko.md "Laavun porukka", vaihe 3): valinta illalla, alkukohtaus,
## tulosuunnat, eläimet ja silmien kiilto, oikeat ja väärät teot, tuli, voitto, aamukohtaus, aamu laavulla ja tallennus.
## Ajo: tools/testit/aja.sh scene yovahti [--osa=peli|kuvat|tarina]. Kuvat --shot-kansioon.

const Asento := preload("res://tools/testit/asento.gd")
const Peli := preload("res://scripts/yovahti_game.gd")

var main: Node
var shot_dir := ""
var _viat := 0
var _p: Object
var _yo: Object


func _ok(ehto: bool, mika: String) -> void:
	print(("YO OK " if ehto else "TESTI VIKA ") + mika)
	if not ehto:
		_viat += 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## 3D piirretään vain kuviin: ohjelmistopiirrolla maiseman ruutu kestää sekunteja.
func _kuva(nimi: String, ruutuja := 3) -> void:
	var piirto := RenderingServer.render_loop_enabled  # --nopea: ruutu piirretään vain kuvaan
	RenderingServer.render_loop_enabled = true
	get_viewport().disable_3d = false
	await _ruudut(ruutuja)
	await load("res://tools/testit/ruutu.gd").piirra(self)
	get_viewport().get_texture().get_image().save_png(shot_dir.path_join(nimi + ".png"))
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	RenderingServer.render_loop_enabled = piirto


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
	get_viewport().disable_3d = not OS.has_feature("movie")  # videossa 3D näkyy
	_p = main.rikos_osa("porukka")
	_yo = main.rikos_osa("porukka_yo")
	var t: Object = main.quests.tarina
	main.day = 9
	main.clock_min = 19.0 * 60.0
	t.nosta_naytos(2)
	for l: String in ["tynnyrisauna_tehty", "porukka_savu", "porukka_tavattu", "porukka_loyly"]:
		t.aseta_lippu(l)
	main.quests.done_day["t_loylyt"] = 6
	await _laavulle()
	var o: Array = []
	_yo.options("laavun_porukka", o)
	_ok(o.is_empty(), "ennen golfkierrosta yövahtia ei ole")
	t.aseta_lippu("golf_kierros")
	_yo.options("laavun_porukka", o)
	_ok(o.size() == 1 and not o[0].get("enabled", true), "klo 19 yövahti on puheessa, mutta alkaa klo 20 (%s)" % [o])
	main.clock_min = 20.5 * 60.0
	o.clear()
	_yo.options("laavun_porukka", o)
	_ok(o.size() == 1 and o[0].get("enabled", false), "klo 20.30 yövahdin voi aloittaa")
	if osa in ["", "peli", "kuvat"]:
		await _peli(osa != "peli", osa in ["", "peli"])
	if osa in ["", "tarina"]:
		await _tarina()
	print("YOVAHTI %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])


## Pelaaja mopolla laavun metsätien päähän ja siitä jalan nuotion lähelle.
func _laavulle() -> void:
	main.mokki.ensure_built()
	main.mopo_trip.ensure_built()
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
	_ok(_p.leirissa(), "leiri on rakennettu")


func _piste(q: Vector3) -> Vector3:
	var vl: Node3D = main.mopo_trip.neittava
	var d := Vector3(vl.laavu_lake.x, 0, vl.laavu_lake.y).normalized()
	var l: Vector3 = vl.laavu_fire + Basis(Vector3.UP.cross(d), Vector3.UP, d) * q
	return vl.to_global(Vector3(l.x, vl.h(l.x, l.z), l.z))


# --- Peli suoraan -----------------------------------------------------------------------------------------------------

func _uusi(siemen: int, uusinta := false) -> Node3D:
	var vl: Node3D = main.mopo_trip.neittava
	_p._leiri.visible = false
	_p._leiri.process_mode = Node.PROCESS_MODE_DISABLED
	main._act_begin("minigame")
	var g := Peli.new()
	g.vl = vl
	g.metsat = main.mokki._forests + [vl.forest]
	g.ymparisto = (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	g.aurinko = main._sun
	g.siemen = siemen
	g.uusinta = uusinta
	main.add_child(g)
	return g


## Katse eläimen silmiin (yaw ja pitch suoraan) ja n ruutua.
func _katso(g: Node3D, e: Dictionary, n := 12) -> void:
	for i in n:
		if not e in g.elaimet:
			return
		g.yaw = lerp_angle(g.yaw, e.suunta, 0.5)
		g.pitch = lerpf(g.pitch, g._kohdekulma(e), 0.5)
		await get_tree().process_frame


func _peli(kuvat: bool, kulku: bool) -> void:
	main.clock_min = 22.5 * 60.0
	var g := _uusi(11)
	await _ruudut(8)
	print("YO suunnat ", g.suunnat.map(func(s: Dictionary) -> String: return "%d°/%.0f m" % [roundi(rad_to_deg(s.yaw)), s.vapaa]))
	_ok(g.suunnat.size() >= 5, "avoimia tulosuuntia vähintään viisi (%d)" % g.suunnat.size())
	if kuvat:
		await _kuvat(g)
	g.queue_free()
	await _ruudut(3)
	if kulku:
		await _kulku()


func _kuvat(g: Node3D) -> void:
	g._jono.clear()
	g.uusinta = true
	await _ruudut(10)
	_ok(Asento.solids(g._leiri.esa, g._leiri) == 0, "Esa penkillä ilman läpimenoja")
	# Yleiskuva leiristä yöllä, Esa ja Joni.
	g._t = 60.0
	g.yaw = -PI / 2.0
	g.pitch = -0.08
	await _ruudut(6)
	await _kuva("yo_esa")
	g.yaw = -0.35
	g.pitch = -0.12
	await _ruudut(4)
	await _kuva("yo_joni")
	for laji: String in ["susi", "karhu", "hirvi", "janis", "kettu", "kalle"]:
		var e: Dictionary = g.tuo(laji)
		_ok(laji == "kalle" or e.silmat.size() == 2, "%s: silmäpari" % laji)
		for etaisyys: float in [20.0, 10.0]:
			e.r = minf(etaisyys, float(e.r0))
			await _katso(g, e, 26)
			if not e in g.elaimet:
				break
			e.rapsy = 3.0
			e.r = minf(etaisyys, float(e.r0))
			var h: float = 0.0
			if not e.silmat.is_empty():
				h = g.to_local((e.silmat[0] as Node3D).global_position).y - (e.solmu as Node3D).position.y
			print("YO %s r %.1f silmät %.2f m, valossa %.2f" % [laji, e.r, h, e.valossa])
			await _kuva("yo_%s_%d" % [laji, roundi(etaisyys)])
			e.rapsy = 3.0
		e.solmu.queue_free()
		g.elaimet.erase(e)
	# Huuto, halko ja hiipuva tuli.
	var s: Dictionary = g.tuo("susi")
	s.r = 12.0
	await _katso(g, s, 20)
	g.huuda()
	g._kolina_t = 0.75
	await _kuva("yo_huuto")
	g.tuli = 0.12
	g.yaw = -PI / 2.0
	g.pitch = -0.2
	await _ruudut(30)
	await _kuva("yo_hiillos")
	g.lisaa_halko()
	await _ruudut(6)
	await _kuva("yo_halko")
	g._t = 203.0
	g.yaw = PI + 0.25
	g.pitch = 0.0
	await _ruudut(3)
	await _kuva("yo_aamu")


## Kaksi yötä nopeutettuna: osaava vahti voittaa, ja kaikille huutava herättää leirin.
func _kulku() -> void:
	for tapa: String in ["osaava", "huutaja", "nukkuja"]:
		var g := _uusi(21)
		var tulos := {}
		g.finished.connect(func(r: Dictionary) -> void: tulos.merge(r))
		g.nopeus = 5.0
		var t0 := Time.get_ticks_msec()
		while tulos.is_empty() and Time.get_ticks_msec() - t0 < 100000:
			await get_tree().process_frame
			if not is_instance_valid(g) or g._vaihe != "vahti":
				continue
			if tapa == "nukkuja":
				continue
			var paras: Dictionary = {}
			for e: Dictionary in g.elaimet:
				if e.tila in ["tulee", "katsoo"] and (paras.is_empty() or e.r < paras.r) and (tapa == "huutaja" or e.laji in ["susi", "karhu", "kettu"]):
					paras = e
			if not paras.is_empty():
				g.yaw = paras.suunta
				g.pitch = g._kohdekulma(paras)
				if paras.t > 3.0:
					if tapa == "huutaja" or paras.laji in ["susi", "kettu"]:
						g.huuda()
					else:
						g.puhu_rauhassa()
			if g.tuli < 0.45:
				g.lisaa_halko()
		print("YO kulku %s: %s (%.0f s)" % [tapa, tulos, (Time.get_ticks_msec() - t0) / 1000.0])
		if tapa == "osaava":
			_ok(tulos.get("voitto", false) and int(tulos.get("virheet", 9)) == 0, "osaava vahti kestää yön ilman virheitä")
		elif tapa == "huutaja":
			_ok(not tulos.is_empty() and int(tulos.get("virheet", 0)) >= 3, "kaikille huutaminen tekee virheitä")
		else:
			_ok(not tulos.is_empty() and not tulos.get("voitto", true), "nukkuva vahti häviää")
		if is_instance_valid(g):
			g.queue_free()
		await _ruudut(3)
	main._act_end()


# --- Tarina -----------------------------------------------------------------------------------------------------------

func _tarina() -> void:
	var cs: Node = main.cutscene
	var t: Object = main.quests.tarina
	_p._leiri.visible = true
	_p._leiri.process_mode = Node.PROCESS_MODE_INHERIT
	main.clock_min = 21.0 * 60.0
	cs.test_pysayta = {"yo_puhe": true, "yo_aamu": true, "yo_ei": true}
	_ok(_yo.choose("yovahti"), "yövahti alkaa puheesta")
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "yo_puhe", 90.0), "alkukohtaus")
	await _kuva("yo_alku_kohtaus")
	for n: String in ["Sinä", "Esa", "Joni"]:
		_ok(Asento.solids(_yo.kohtaus._hahmot[n], _yo.kohtaus._st.g) == 0, "alku: %s ilman läpimenoja" % n)
	cs.test_pysayta.erase("yo_puhe")
	cs.test_odottaa = ""
	_ok(await _odota(func() -> bool: return _yo.peli != null, 120.0), "peli alkaa kohtauksen jälkeen")
	await _ruudut(6)
	var g: Node3D = _yo.peli
	g._t = Peli.KESTO - 1.0
	g._jono.clear()
	var paiva: int = main.day
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "yo_aamu", 120.0), "aamukohtaus")
	await _kuva("yo_aamu_kohtaus")
	cs.test_pysayta.erase("yo_aamu")
	cs.test_odottaa = ""
	_ok(await _odota(func() -> bool: return cs.test_odottaa == "yo_ei", 60.0), "Esan vastaus")
	await _kuva("yo_ei_kohtaus")
	cs.test_pysayta.erase("yo_ei")
	cs.test_odottaa = ""
	_ok(await _odota(func() -> bool: return main.day == paiva + 1 and not cs.busy, 120.0), "uusi päivä")
	await _ruudut(20)
	_ok(t.lippu("yovahti_tehty"), "yövahti on tehty")
	var d: float = main.walker_out.global_position.distance_to(_piste(Vector3.ZERO))
	_ok(d < 6.0, "aamu laavulla nuotion vieressä (%.1f m)" % d)
	_ok(main.clock_min > 8.5 * 60.0 and main.clock_min < 9.5 * 60.0, "kello on noin 9 (%.0f)" % main.clock_min)
	_ok(main._in_vaala and main.mopo_trip.on_foot != null and main.walker_out.controls_enabled, "pelaaja jalan ja ohjattavissa")
	var nimet: Array = main.inventory_items().map(func(r: Variant) -> String: return str(r))
	_ok(nimet.any(func(s: String) -> bool: return s.contains("petokartta")), "petokartta repussa")
	await _kuva("yo_aamu_laavulla")
	var cfg := ConfigFile.new()
	_yo.save_to(cfg)
	_yo.vahteja = 0
	_yo.load_from(cfg)
	_ok(_yo.vahteja == 1 and _yo.onnistui == 1, "tallennus ja lataus")
	# Metsän karhu: Esan opit.
	var b := preload("res://scripts/beast.gd").new()
	b.kind = "karhu"
	add_child(b)
	b.phase = "standoff"
	_ok(b.puhu() and b.puhu() and b._calm > 5.0, "karhu rauhoittuu puheesta")
	b.queue_free()
