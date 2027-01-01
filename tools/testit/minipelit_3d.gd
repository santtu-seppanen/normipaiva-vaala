extends Node3D
## 2D-peleistä 3D-lavastuksiksi muutetut minipelit (minilavastus.gd) ilman koko peliä: kuva jokaisesta vaiheesta ja tarkistus,
## että pelin kulku toimii.
## Hiidenportin kiipeily: main.gd:n kohtaus hiidenportti. Uintikilpailu: kohtaus uintikisa. Räkäleima: kohtaus mokkirakaleima. Vessa ja huussi: vessa.tscn, pajatso: pajatso_kuvat.tscn, karhunkuvaus: karhukatko_kuvat.tscn, hedelmäpeli: hedelma_kuvat.tscn. Tiski: puhdas astia välähtää ja siirtyy kaappiin.
## Ajo: tools/testit/aja.sh tscn tools/testit/minipelit_3d.tscn [--peli=tiski]

const Pelit := {
	"tiski": preload("res://scripts/tiski_game.gd"),
}

var out := "user://minipelit_3d"
var vikoja := 0
var g: Node


func _ready() -> void:
	var pelit := Pelit.keys()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--peli="):
			pelit = Array(a.trim_prefix("--peli=").split(","))
		elif not a.begins_with("--"):
			out = a
	DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	for p: String in pelit:
		g = Pelit[p].new()
		add_child(g)
		await _wait(0.5)
		await call("_" + p)
		if is_instance_valid(g):
			g.queue_free()
		await _wait(0.2)
	print("MINIPELIT3D %d vikaa" % vikoja)
	get_tree().quit()


func _tiski() -> void:
	g.drunk = 0.0
	var n: int = g.dishes_left
	var loppu := []
	g.finished.connect(func(pesty: int, rikki: int) -> void: loppu.append_array([pesty, rikki]))
	_ok(n > 0, "tiski: ei astioita")
	# Jokaisen astian alin kohta on juuri vedessä: muki ja lasi leijuivat 2–4 cm pinnan yllä (V-855).
	for k in n:
		g.dishes_left = n - k
		g._new_dish()
		var alin := INF
		for mi: MeshInstance3D in g._dish.find_children("*", "MeshInstance3D", true, false):
			if mi.material_override in g._spots:
				continue
			for v: Vector3 in mi.mesh.get_faces():
				alin = minf(alin, g._dish.get_parent().to_local(mi.to_global(v)).y)
		var laji: String = g._cur()[0]
		print("TISKI %s: alin kohta %.1f mm veden pinnasta" % [laji, (alin - g.WATER_Y) * 1000.0])
		_ok(alin <= g.WATER_Y and alin > g.WATER_Y - 0.01, "tiski: %s ei ole vedessä" % laji)
		# Kädet: harja pysyy oikeassa ja astia vasemmassa kädessä koko vedon ajan (V-857).
		for suunta: int in [1, -1]:
			g._scrub(suunta)
			await _wait(0.06)
			_tiski_kadet(laji)
		await _kuva("tiski_vesi_%d_%s" % [k, laji.split(" ")[0]])
	g.dishes_left = n
	g._new_dish()
	await _kuva("tiski_0_likainen")
	var suunta := 1
	for i in 60:
		if g._dirt <= 0.0:
			break
		g._scrub(suunta)
		suunta = -suunta
	await _wait(0.14)
	_ok(g._kiilsi, "tiski: puhdas astia ei välähtänyt")
	await _kuva("tiski_1_kiilto")
	await _wait(0.5)
	seed(3)
	g._lift()
	# Huuhtelu hanan alla, nosto kaappiin ja seuraavan haku pinosta: kädet pysyvät otteissaan joka astialla (V-857).
	for k in n:
		var laji: String = g._cur()[0].split(" ")[0]
		_ok(await _kunnes(func() -> bool: return g._suihku.visible), "tiski: hana ei auennut (%s)" % laji)
		await _wait(0.1)
		_tiski_kadet("huuhtelu " + laji)
		await _kuva("tiski_2_huuhtelu_%d_%s" % [k, laji])
		if k == 0:
			await _kunnes(func() -> bool: return g._look_up > 0.4)
			_tiski_kadet("nousee")
			await _kuva("tiski_2_nousee")
			await _kunnes(func() -> bool: return g._look_up >= 1.0)
			await _wait(0.1)
			_tiski_kadet("kaapissa")
			await _kuva("tiski_3_kaapissa")
		await _kunnes(func() -> bool: return not is_instance_valid(g) or g._done or g._look_pino > 0.97)
		if not is_instance_valid(g) or g._done:
			break
		laji = g._cur()[0].split(" ")[0]
		await get_tree().process_frame
		_tiski_kadet("pinossa " + laji)
		await _kuva("tiski_4_pinosta_%d_%s" % [k + 1, laji])
		await _kunnes(func() -> bool: return g._look_pino < 0.5)
		_tiski_kadet("matkalla " + laji)
		await _kuva("tiski_5_matkalla_%d_%s" % [k + 1, laji])
		_ok(await _kunnes(func() -> bool: return g._busy_t < 0.0), "tiski: seuraava astia ei tullut altaaseen (%s)" % laji)
		_ok(g._dish.transform.is_equal_approx(g._lepo_tf), "tiski: %s ei ole paikallaan altaassa" % laji)
		_ok(g.washed + g.broken == k + 1 and g.dishes_left == n - k - 1, "tiski: pesty %d, rikki %d, jäljellä %d / %d" % [g.washed, g.broken, g.dishes_left, n])
		g._dirt = 0.0
		seed(3)
		g._lift()
	_ok(loppu == [n, 0], "tiski: ei päättynyt (pesty ja rikki %s, astioita %d)" % [loppu, n])


func _kunnes(ehto: Callable, raja := 6.0) -> bool:
	var t := 0.0
	while not ehto.call() and t < raja:
		await get_tree().process_frame
		t += get_process_delta_time()
	return ehto.call()


func _tiski_kadet(vaihe: String) -> void:
	for lr: String in g._omat._tyokalut:
		var mm: float = 1000.0 * g._omat.virhe(lr, g._omat._tyokalut[lr])
		print("TISKI käsi%s %s: %.1f mm otteesta" % [lr, vaihe, mm])
		_ok(mm <= 25.0, "tiski: käsi%s on %.0f mm otteesta (%s)" % [lr, mm, vaihe])


func _ok(ehto: bool, selitys: String) -> void:
	if not ehto:
		vikoja += 1
		print("TESTI VIKA %s" % selitys)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kuva(nimi: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(nimi + ".png"))
