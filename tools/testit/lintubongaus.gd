extends Node
## Lintubongaus (#111 idea 7, scripts/lintu_game.gd, vaala.gd _build_lintupaikka, main.gd _start_lintu).
## Ajo: aja.sh scene lintubongaus  (kuvat <polku>_lb_*.png).
## Tarkistaa: paikka luontopolun päässä rannalla (maalla, vesi edessä), kyltti ja vihje, aukiolo (yöllä ei), jokainen laji
## järvellä (vesiruudun päällä, oikealla korkeudella), kiikari ja tarkennus (lintu keskellä, koko ruudulla >= 40 px),
## muistikirjan valinta (oikea ja väärä), loppusivu, tulos (bongauslista, ensikerta, tallennus) ja päiväraja.
## Kuvat: paikka, alku (kiikari kaulalla), jokaisesta lajista paljain silmin, kiikarilla ja muistikirja, loppu.

const Game := preload("res://scripts/lintu_game.gd")
const PITUUS := {"kuikka": 0.64, "telkka": 0.43, "lokki": 1.1, "tiira": 0.8, "saaksi": 1.6}  # mallin oikea pituus tai siipiväli (m)

var main
var vikoja := 0


func _vika(t: String) -> void:
	vikoja += 1
	print("TESTI VIKA " + t)


func _ok(cond: bool, t: String) -> void:
	if cond:
		print("LB OK " + t)
	else:
		_vika(t)


func _path(suffix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			return a.substr(7).replace(".png", "_lb_" + suffix + ".png")
	return "user://lb_" + suffix + ".png"


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _snap(suffix: String) -> void:
	await load("res://tools/testit/ruutu.gd").kuva(self, _path(suffix))
	print("kuva ", suffix)


func _odota(s: float, g = null, lintu := false) -> void:
	var el := 0.0
	while el < s:
		await get_tree().process_frame
		el += get_process_delta_time()
		if g != null and lintu and not g.state().lintu.is_empty():
			g.aim_at((g.state().lintu.node as Node3D).position)


## Liikkeet kiikarilla ilman tarkennusta: telkkäparin lento ja lasku, tiiran ja sääksen syöksy, lokin lyönti. Kuva joka vaiheesta;
## vedenpinnan alle saa mennä vain uivan linnun vatsa.
func _liikkeet(g, vl: Node3D) -> void:
	var vaiheet := {"telkka": [2.0, 4.9, 5.7, 8.0], "lokki": [0.35, 0.6, 3.0], "tiira": [0.4, 0.62, 1.2], "saaksi": [1.5, 4.2, 5.6, 6.5, 8.5, 12.0]}
	for laji: String in vaiheet:
		g.tuo_heti(laji)
		await _frames(2)
		var L: Dictionary = g.state().lintu
		if laji == "saaksi":
			L.seuraava = 0.0
		elif laji == "tiira":
			L.seuraava = 0.0
			L.syoksy = 0.0
			L.pos = L.keski
		g.kiikari_bot = true
		var alin := 1e9
		var k := 0
		var el := 0.0
		while k < vaiheet[laji].size() and el < 20.0:
			g.aim_at((L.node as Node3D).position)
			g._tark = 0.0
			await get_tree().process_frame
			el += get_process_delta_time()
			var t: float = L.syoksy if laji in ["tiira", "saaksi"] else L.t
			alin = minf(alin, (L.node as Node3D).position.y - vl.water_y(L.pos.x, L.pos.z))
			if t >= vaiheet[laji][k]:
				g.aim_at((L.node as Node3D).position)
				g._tark = 0.0
				await _snap("liike_%s_%d" % [laji, k])
				k += 1
		_ok(k == vaiheet[laji].size(), "%s: liikkeen vaiheet %d/%d (%.1f s)" % [laji, k, vaiheet[laji].size(), el])
		_ok(alin > -0.05, "%s: alimmillaan %.2f m vedestä" % [laji, alin])
		if laji == "saaksi":
			_ok(L.parts.kala.visible, "sääksellä kala kynsissä")
		g.kiikari_bot = false
		await _odota(0.6)


func run() -> void:
	var tw := 0
	while (main.cutscene.busy or main.state != "ulkona") and tw < 600:
		await get_tree().process_frame
		tw += 1
	main.tilat.add("humala", -1.0)
	main._test_mopo("vaala")
	await _frames(30)
	var vl: Node3D = main.mopo_trip.vaala
	for car in main.mopo_trip._cars:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		car.visible = false
	var sp: Vector3 = vl.lintu_spot
	_ok(sp != Vector3.ZERO, "lintupaikka rakennettu %s" % sp.round())
	if sp == Vector3.ZERO:
		return
	# Paikka: luontopolun päässä, maalla, vesi edessä 3–10 m.
	var pts: Array = []
	for r in vl.data.side_roads:
		if r.get("name", "") == "Sahanrannan luontopolku":
			pts = r.pts
	var lahin := 1e9
	for e in [pts[0], pts[pts.size() - 1]]:
		lahin = minf(lahin, Vector2(e[0] - sp.x, e[1] - sp.z).length())
	var vesi_edessa := -1.0
	for s in range(1, 15):
		var w: Vector3 = sp + vl.lintu_dir * s
		if vl.code_at(w.x, w.z) == vl.WATER:
			vesi_edessa = s
			break
	print("LB paikka %s, polun päästä %.0f m, vesi edessä %.0f m, suunta %s" % [sp.round(), lahin, vesi_edessa, vl.lintu_dir])
	_ok(lahin < 80.0, "paikka polun päästä %.0f m (alle 80)" % lahin)
	_ok(vl.code_at(sp.x, sp.z) != vl.WATER and vesi_edessa >= 2.0 and vesi_edessa <= 10.0,
		"seisomapaikka maalla, vesi edessä %.0f m" % vesi_edessa)
	# Kyltti ja vihje: kävellen paikalle.
	main.clock_min = 9.0 * 60.0
	main._lintu_day = -1
	if main.mopo_trip.on_foot == null:
		main.mopo_trip.mopo.position = sp - vl.lintu_dir * 8.0 + Vector3(0, 0.8, 0)
		await _frames(4)
		main._mopo_dismount()
	await _frames(10)
	main.walker_out.global_position = vl.to_global(sp - vl.lintu_dir * 0.5 + Vector3(0, 0.6, 0))
	main.walker_out.velocity = Vector3.ZERO
	await _frames(20)
	print("LB vihje '%s'" % main.mopo_trip.hint)
	_ok(main.mopo_trip.hint.contains("Bongaa lintuja"), "vihje paikalla")
	var cam := Camera3D.new()
	main.add_child(cam)
	var gs: Vector3 = vl.to_global(sp)
	var side := Vector3(vl.lintu_dir.z, 0, -vl.lintu_dir.x)
	cam.look_at_from_position(gs - vl.lintu_dir * 6.0 + side * 3.5 + Vector3(0, 2.2, 0), gs + vl.lintu_dir * 4.0 + Vector3(0, 0.8, 0))
	cam.current = true
	await _frames(8)
	await _snap("paikka")
	cam.queue_free()
	await _frames(2)
	main.clock_min = 23.0 * 60.0
	_ok(not main._start_lintu(), "yöllä ei bongata")
	main.clock_min = 9.0 * 60.0
	var lajit0: Array = main.lintu_lajit.duplicate()
	var firsts0: Array = main.tilat.firsts.duplicate()
	main.lintu_lajit = []
	main.tilat.firsts.erase("lintubongaus")
	_ok(main._start_lintu(), "aamulla bongaamaan")
	await _frames(10)
	var g = main._lintu_game
	if g == null:
		return
	g.bot = true
	_ok("lintubongaus" in main.tilat.firsts, "ensikerta lintubongaus")
	await _odota(1.0)
	await _snap("alku")
	var vaarin_laji := "tiira"
	var lajit := ["kuikka", "lokki", "tiira", "telkka", "saaksi"]
	for laji in lajit:
		g.tuo_heti(laji)
		await _frames(3)
		var st: Dictionary = g.state()
		_ok(not st.lintu.is_empty() and st.lintu.laji == laji, "%s järvelle" % laji)
		if st.lintu.is_empty():
			continue
		await _odota(6.0 if laji == "telkka" else 3.0)
		var L: Dictionary = g.state().lintu
		var p: Vector3 = (L.node as Node3D).position
		var wy: float = vl.water_y(p.x, p.z)
		var c: Vector3 = L.keski
		print("LB %s: paikka %s, korkeus vedestä %.1f m, etäisyys %.0f m, ruutu %s" % [laji, p.round(), p.y - wy,
			Vector2(p.x - sp.x, p.z - sp.z).length(), vl.code_at(c.x, c.z)])
		_ok(vl.code_at(c.x, c.z) == vl.WATER, "%s: keskipiste vesiruudun päällä" % laji)
		var odotettu := {"kuikka": [-0.2, 0.3], "telkka": [-0.2, 2.0], "lokki": [4.0, 16.0], "tiira": [0.0, 6.0], "saaksi": [20.0, 40.0]}
		_ok(p.y - wy >= odotettu[laji][0] and p.y - wy <= odotettu[laji][1], "%s: korkeus vedestä %.1f m (%s)" % [laji, p.y - wy, odotettu[laji]])
		# Paljain silmin: katse linnun suuntaan.
		g.aim_at(p)
		await _odota(0.3)
		await _snap(laji + "_paljas")
		# Kiikari silmille ja lintu keskelle.
		g.kiikari_bot = true
		var kuvattu := false
		var el := 0.0
		var px_max := 0.0
		while el < 6.0 and g.state().state == "katse":
			await get_tree().process_frame
			el += get_process_delta_time()
			var LL: Dictionary = g.state().lintu
			if LL.is_empty():
				break
			g.aim_at((LL.node as Node3D).position)
			var k: Vector2 = g._kulma(LL)
			var koko: float = k.y * float(PITUUS[laji]) / float(Game.LAJIT[laji].koko)
			px_max = maxf(px_max, koko / Game.FOV_KIIKARI * get_viewport().get_visible_rect().size.y)
			if not kuvattu and g.state().zoom > 0.99 and g.state().tark > 0.5:
				kuvattu = true
				await _snap(laji + "_kiikari")
		_ok(g.state().state == "kirja", "%s: tarkentui, muistikirja auki (%.1f s)" % [laji, el])
		_ok(px_max >= 40.0, "%s: kiikarissa %.0f px (vähintään 40)" % [laji, px_max])
		g.kiikari_bot = false
		if g.state().state != "kirja":
			continue
		await _odota(0.5)
		await _snap(laji + "_kirja")
		var v: Array = g.state().valinnat
		_ok(v.size() == 3 and laji in v, "%s: valinnat %s" % [laji, v])
		var i: int = v.find(laji)
		if laji == vaarin_laji:
			i = (i + 1) % 3
		g.valitse(i)
		await _odota(0.5)
		await _snap(laji + "_merkitty")
		await _odota(4.5)
	var r: Dictionary = g.state().r
	print("LB tulos %s" % r)
	_ok(r.oikein.size() == 4 and not vaarin_laji in r.oikein and r.vaarin == 1 and r.saaksi, "tulos: 4 oikein, 1 väärin, sääksi")
	await _liikkeet(g, vl)
	# Loppusivu: jono tyhjäksi.
	g._jono = []
	g.tuo_heti()  # liikekuvien viimeinen lintu pois
	var el2 := 0.0
	while el2 < 15.0 and g.state().state != "loppu":
		await get_tree().process_frame
		el2 += get_process_delta_time()
	_ok(g.state().state == "loppu", "loppusivu")
	await _odota(0.6)
	await _snap("loppu")
	el2 = 0.0
	while el2 < 6.0 and main._lintu_game != null:
		await get_tree().process_frame
		el2 += get_process_delta_time()
	_ok(main._lintu_game == null and main.state != "minigame", "peli päättyi, tila %s" % main.state)
	print("LB bongauslista %s" % [main.lintu_lajit])
	_ok(main.lintu_lajit.size() == 4 and "saaksi" in main.lintu_lajit and "kalasaaski" in main.tilat.firsts,
		"bongauslista ja kalasääsken ensikerta")
	var cfg := ConfigFile.new()
	cfg.load(main.SAVE_PATH)
	_ok(Array(cfg.get_value("lintubongaus", "lajit", [])).size() == 4 and cfg.get_value("paivarajat", "lintu", -1) == main.day,
		"tallennus: lajit ja päiväraja")
	_ok(not main._start_lintu(), "toista kertaa samana päivänä ei")
	await _frames(10)
	var wp: Vector3 = vl.to_local(main.walker_out.global_position)
	_ok(Vector2(wp.x - sp.x, wp.z - sp.z).length() < 3.0, "pelaaja jää paikalle (%.1f m)" % Vector2(wp.x - sp.x, wp.z - sp.z).length())
	main.lintu_lajit = lajit0
	main.tilat.firsts = firsts0
	main._lintu_day = -1
	print("LB valmis, vikoja %d" % vikoja)
