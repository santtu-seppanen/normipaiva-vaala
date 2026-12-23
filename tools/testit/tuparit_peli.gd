extends Node3D
## Tuparit-peli (tuparit_game.gd) joka kämpässä ilman koko peliä: tasapaino tekoälyllä (taitava saa tunnelman kattoon, kovaa soittava
## häädetään, hiljainen ei saa tunnelmaa), läpimenot ja kuva joka vaiheesta.
## Ajo: tools/testit/aja.sh tscn tools/testit/tuparit_peli.tscn [-- <kämppä>|logiikka]

const Kamppa := preload("res://scripts/kamppa_interior.gd")
const Peli := preload("res://scripts/tuparit_game.gd")
const Asento := preload("res://tools/testit/asento.gd")

var out := "user://tuparit"
var _viat := 0
var _huone: Node3D


func _ok(e: bool, m: String) -> void:
	print(("TUPA OK " if e else "TESTI VIKA ") + m)
	_viat += 0 if e else 1


func _ruudut(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kuva(nimi: String) -> void:
	await _ruudut(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))


func _ready() -> void:
	var vain := ""
	for a in OS.get_cmdline_user_args():
		if a in Peli.PAIKAT or a == "logiikka":
			vain = a
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.72, 0.68)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	_huone = Kamppa.new()
	add_child(_huone)
	_huone.ensure_built()
	_huone.leave()
	if vain in ["", "logiikka"]:
		await _logiikka()
	for v: String in Peli.PAIKAT:
		if vain in ["", v]:
			await _kuvat(v)
	print("TUPARIT %s: %d vikaa" % ["OK" if _viat == 0 else "TESTI VIKA", _viat])
	get_tree().quit()


func _uusi(v: String, siemen: int) -> Node3D:
	_huone.set_variant(v)
	_huone.set_kalusteet({"sanky": true, "poyta": true, "jaakaappi": true, "nojatuoli": true})
	var g := Peli.new()
	g.huone = _huone
	g.variantti = v
	g.siemen = siemen
	_huone.add_child(g)
	return g


func _logiikka() -> void:
	get_viewport().disable_3d = true
	for ai: String in ["taitava", "kova", "hiljainen"]:
		var t: Array = []
		for s in 3:
			var g := _uusi("kiertotie", 11 + s)
			g.automaatti = ai
			g.set_process(false)
			var r := {}
			g.finished.connect(func(x: Dictionary) -> void: r.merge(x))
			while r.is_empty():
				for k in 40:
					if r.is_empty():
						g._process(0.05)
				await get_tree().process_frame
			t.append([r.miten, snappedf(r.tunnelma, 0.01), r.varoitukset, r.rikki, roundi(g._t)])
			g.queue_free()
			await _ruudut(2)
		print("TUPA %s %s" % [ai, t])
		var tavat: Array = t.map(func(x: Array) -> String: return x[0])
		match ai:
			"taitava": _ok(tavat.count("tunnelma") >= 2 and tavat.count("ulos") == 0, "taitava isäntä saa tunnelman kattoon")
			"kova": _ok(tavat.count("ulos") == 3, "täydellä volyymilla lähtö tulee")
			"hiljainen": _ok(tavat.count("tunnelma") == 0, "hiljaa ja mitään tekemättä tunnelma ei nouse kattoon")
	get_viewport().disable_3d = false


func _kuvat(v: String) -> void:
	var g := _uusi(v, 5)
	await _ruudut(25)
	await _kuva("%s_1_alku" % v)
	for a: Array in [["Joni", g._joni], ["Sinä", g._sina], ["Esa", g._esa]] + g._muut.map(func(c: Node3D) -> Array: return ["mopopoika", c]):
		_ok(Asento.solids(a[1], g) == 0 and Asento.solids(a[1], _huone._furn) == 0, "%s: %s ilman läpimenoja" % [v, a[0]])
	g._vaihe = "ilta"
	g.volyymi(4)
	g._chip = {"tila": "", "t": 0.0, "seuraava": 0.0}
	while g._chip.get("t", 0.0) < 1.5:
		await get_tree().process_frame
	await _kuva("%s_2_aikoo" % v)
	while g._pallo_t < 3.0:
		await get_tree().process_frame
	await _kuva("%s_3_pallo" % v)
	while g._chip.tila != "":
		await get_tree().process_frame
	g.volyymi(-10)
	g._kuulija_tila("tulossa", 2.4)
	while g.kuulija.t < 1.3:
		await get_tree().process_frame
	await _kuva("%s_4_tulossa" % v)
	while g.kuulija.tila != "ovella":
		await get_tree().process_frame
	g.hys()
	await _ruudut(12)
	await _kuva("%s_5_ovella" % v)
	g._kiinni()
	await _ruudut(12)
	await _kuva("%s_6_kiinni" % v)
	g._paata("tunnelma")
	await _ruudut(14)
	await _kuva("%s_7_loppu" % v)
	g.queue_free()
	await _ruudut(3)
