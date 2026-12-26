extends Node
## Pidätys ei ole kolari (V-760): konstaapeli ja kädet ylhäällä oleva pelaaja kuvassa, yö putkassa ja aamu poliisiaseman
## pihasta. Kuvat torilta, mopon selästä ja kämpästä sekä kolari Neittävältä. Ajo: aja.sh scene pidatys

const Asento := preload("res://tools/testit/asento.gd")
const Ruutu := preload("res://tools/testit/ruutu.gd")

var main
var shot_dir := ""
var vikoja := 0


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("PIDATYS OK " + t)
	else:
		vikoja += 1
		print("TESTI VIKA " + t)


func _fys(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _odota(ehto: Callable, s: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not ehto.call():
		if Time.get_ticks_msec() - t0 > s * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _kuva(nimi: String) -> void:
	await Ruutu.kuva(self, shot_dir.path_join(nimi + ".png"))


func run() -> void:
	await _odota(func() -> bool: return not main.cutscene.busy and main.state == "ulkona", 20.0)
	main.mokki.ensure_built()
	main.clock_min = 14.0 * 60.0
	main._start_mopo()
	var mt: Node3D = main.mopo_trip
	var vl: Node3D = mt.vaala
	mt.set_world("vaala")
	# 1) Torilla jalan: siviilipoliisi.
	mt.mopo.position = vl.siitari_door + Vector3(0, 0.6, 0)
	await _fys(20)
	main._mopo_dismount()
	await _fys(5)
	var ovi := {}
	for d: Dictionary in vl.doors:
		if d.id == "zabuki":
			ovi = d
	main.walker_out.global_position = mt.to_global(ovi.pos + ovi.out * 1.6 + Vector3(0, 0.3, 0))
	await _fys(30)
	await _pidata("tori", "Myit siviilipukuiselle poliisille Vaalan torilla.")
	var mp: Vector3 = mt.mopo.position
	# Aamu alkaa jalan oven edestä ja mopo on vinosti edessä 3,2 m ovesta (main.gd _gasthaus_morning, V-884).
	_ok(main.state != "cutscene" and mt.on_foot == main.walker_out and mp.distance_to(vl.poliisi_front) < 3.5,
		"aamu alkaa poliisiaseman pihasta (%.1f m ovesta, tila %s)" % [
		mp.distance_to(vl.poliisi_front), main.state])
	_ok(mp.distance_to(vl.poliisi_yard) > 2.0, "mopo ei ole Roivaisen päällä (%.1f m)" % mp.distance_to(vl.poliisi_yard))
	await _fys(30)
	await _kuva("tori_4_aamu")
	# 2) Mopon selässä tiellä: ratsian paketti.
	main._note.visible = false
	var i: int = vl.nearest(vl.poliisi_front)[0]
	mt.mopo.position = vl.road_pos(i) + Vector3(0, 0.6, 0)
	await _fys(30)
	await _pidata("mopo", "Roivaisen ratsia Vaalassa: paketti tarakalla, ja naama oli jo tuttu.")
	# 3) Kämpässä: aseman yläkerran ratsia.
	main._note.visible = false
	main.rikos_osa("kamppa").kamppa = "asema"
	main._enter_kamppa()
	await _fys(20)
	main.rikos_osa("kamppa").kamppa = ""
	await _pidata("kamppa", main.rikos_osa("kamppa").RATSIA)
	# 4) Auto osuu Neittävällä: kolari näkyy ennen aamua (N135).
	main._note.visible = false
	if main.state == "ulkona":
		main._start_mopo()
	mt.set_world("neittava")
	await _fys(30)
	mt._on_hit()
	await _odota(func() -> bool: return main.cutscene._title.text != "", 6.0)
	await get_tree().create_timer(0.3).timeout
	_ok(main.cutscene._title.text == "WASTED" and main.cutscene._fade.color.a < 0.05, "kolari näkyy ennen aamua (otsikko '%s')" % main.cutscene._title.text)
	await _kuva("kolari_1")
	print("PIDATYS valmis, vikoja %d" % vikoja)


func _pidata(nimi: String, syy: String) -> void:
	var cs: Node = main.cutscene
	cs.test_pysayta["pidatys"] = true
	main.money = 40.0
	var maa: Vector3 = main._active_walker().global_position if main._active_walker() != null else main.mopo_trip.mopo.global_position
	main._rikos_loppu("pidatys", syy)
	var tuli: bool = await _odota(func() -> bool: return cs.test_odottaa == "pidatys", 12.0)
	_ok(tuli, nimi + ": pidätyskohtaus tulee")
	if not tuli:
		cs.test_pysayta.clear()
		return
	var hero: Node3D = cs.pidatys_kuva.hero
	var poliisi: Node3D = cs.pidatys_kuva.poliisi
	await _kuva(nimi + "_1_pidatys")
	var lapi: int = Asento.solids(hero, hero.get_parent(), 2.0) + Asento.solids(poliisi, hero.get_parent(), 2.0)
	_ok(lapi == 0, "%s: hahmot eivät mene toisiinsa (%d)" % [nimi, lapi])
	for lr: String in ["_r", "_l"]:
		var ero: float = hero.bone_position("hand" + lr).y - hero.bone_position("upperarm" + lr).y
		_ok(ero > 0.15, "%s: käsi%s ylhäällä (%.2f m olkapäästä)" % [nimi, lr, ero])
	_ok(hero.global_position.distance_to(maa) < 3.5, "%s: kohtaus on pelaajan luona (%.1f m)" % [nimi, hero.global_position.distance_to(maa)])
	_ok(cs._cam.global_position.distance_to(hero.global_position) > 1.8, "%s: kamera %.1f m päässä" % [nimi,
		cs._cam.global_position.distance_to(hero.global_position)])
	cs.test_pysayta.erase("pidatys")
	await _odota(func() -> bool: return cs._sub.text.begins_with("Santtu puhelimessa"), 20.0)
	_ok("asti" not in cs._sub.text, nimi + ": puhelu alkaa '%s'" % cs._sub.text)
	await get_tree().create_timer(0.8).timeout
	await _kuva(nimi + "_2_puhelu")
	if nimi == "kamppa":
		_ok(main.mokki.is_visible_in_tree(), "kamppa: Paapelin kuisti näkyy puhelun takana")
	await _odota(func() -> bool: return cs._sub.text.contains("Roivainen") or cs._sub.text.contains("poliisi sano"), 10.0)
	print("PIDATYS %s syy puhelimessa: %s" % [nimi, cs._sub.text])
	cs.pikakelaus = 5.0
	await _odota(func() -> bool: return not cs.busy and main.state != "cutscene", 40.0)
	cs.pikakelaus = 1.0
	await _fys(10)
	print("PIDATYS %s aamu: tila %s, viesti '%s', jono %s" % [nimi, main.state, main._msg.text, main._msg_queue])
